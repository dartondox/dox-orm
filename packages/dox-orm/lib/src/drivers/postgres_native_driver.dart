import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dox_convert/dox_convert.dart';
import 'package:dox_orm/dox_orm.dart';
import 'package:dox_postgres_native/dox_postgres_native.dart';

/// zone key to find the open transaction of a pool
const Symbol _txKey = #doxPostgresNativeTransaction;

bool _tlsWarned = false;

/// Prints one warning to stderr, once per isolate, when [sslMode] is
/// `require`. In `require` mode the data is encrypted, but the server
/// certificate is not checked. So a fake server in the middle can read the
/// data. Returns true when it printed the warning. Set `extra['sslWarning']`
/// to false (or `sslWarning=false` in the database url) to turn it off, eg.
/// when `require` is on purpose.
/// ponytail: once per isolate, not per process. Isolates share no memory,
/// so an app with one isolate per core prints it once per isolate.
bool warnUnverifiedPostgresTls(String sslMode, {bool enabled = true}) {
  if (!enabled || sslMode != 'require' || _tlsWarned) return false;
  _tlsWarned = true;
  stderr.writeln(
    '[db] warning: Postgres TLS uses sslMode "require". The data is '
    'encrypted, but the server certificate is not checked. To check it, '
    "set extra['sslMode'] = 'verify-full' (or sslmode=verify-full in the "
    "database url). To hide this warning, set extra['sslWarning'] = false.",
  );
  return true;
}

/// The Dox ORM driver for Postgres, on [PgNativePool]
/// (dox_postgres_native). Errors from the server are [PgServerException],
/// other errors are [PgException].
class PostgresNativeDriver extends DBDriver {
  PostgresNativeDriver(this.pool);

  /// Makes the pool from a Dox [ConnectionConfig]. A host that starts with
  /// `/` is a Unix socket folder. The TLS mode is
  /// [ConnectionConfig.postgresSslMode]. The CA file for `verify-full` is
  /// [ConnectionConfig.postgresSslRootCert]. Reads `maxConnectionCount`
  /// (default 10), `timeZone` (default UTC), `applicationName`,
  /// `threads` (default 1) and the pool times from `extra`. Isolates with
  /// the same settings share one pool, so `maxConnectionCount` is for the
  /// whole process.
  ///
  /// The pool times are a `Duration`, or an int of seconds (eg. from a
  /// database url):
  /// - `requestTimeout` (default 300 s): the longest wait for one request.
  /// - `maxConnectionAge` (default: no limit): close a connection older
  ///   than this when it is free.
  /// - `idleTimeout` (default: kept): close a connection that is not used
  ///   for this long.
  /// Throws an [UnsupportedError] on an operating system where the driver
  /// can not run (see [NativeDrivers.ensureAvailable]).
  factory PostgresNativeDriver.fromConfig(ConnectionConfig config) {
    NativeDrivers.ensureAvailable(Driver.postgres);
    warnUnverifiedPostgresTls(
      config.postgresSslMode,
      enabled: config.extra['sslWarning'] as bool? ?? true,
    );
    Map<String, dynamic> extra = config.extra;
    return PostgresNativeDriver(
      PgNativePool.open(
        // a Unix socket is a folder, like libpq. Drop the file name when
        // it is given, eg. `/cloudsql/p:r:i/.s.PGSQL.5432`.
        host: config.host.replaceFirst(RegExp(r'/\.s\.PGSQL\.\d+$'), ''),
        port: config.port == 0 ? 5432 : config.port,
        user: config.user,
        password: config.password,
        database: config.database,
        sslMode: config.postgresSslMode,
        sslRootCert: config.postgresSslRootCert,
        maxConnections: extra['maxConnectionCount'] as int? ?? 10,
        timeZone: extra['timeZone'] as String? ?? 'UTC',
        applicationName: extra['applicationName'] as String?,
        threads: extra['threads'] as int? ?? 1,
        requestTimeout:
            config.extraDuration('requestTimeout') ??
            const Duration(seconds: 300),
        maxConnectionAge: config.extraDuration('maxConnectionAge'),
        idleTimeout: config.extraDuration('idleTimeout'),
      ),
    );
  }

  final PgNativePool pool;

  @override
  Driver getName() => Driver.postgres;

  @override
  bool get supportsReturning => true;

  /// a list goes into a json column, so it is sent as json text. bytes
  /// (Uint8List) stay bytes. where-in lists do not come here, they are
  /// arrays.
  @override
  Object? columnValue(dynamic value) =>
      value is List && value is! Uint8List ? jsonEncode(value) : value;

  int get _tx => (Zone.current[_txKey] as Map<PgNativePool, int>?)?[pool] ?? 0;

  /// the token of [QueryBuilder.cancelWith], or null
  static PgCancelToken? get _cancelToken =>
      DBDriver.currentCancelToken?.postgresToken;

  bool _closed = false;

  /// let go of the pool. isolates with the same settings share one pool,
  /// and it closes when the last one lets go. running queries finish.
  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    pool.close();
  }

  @override
  Future<List<Map<String, dynamic>>> query(
    String query, {
    String? primaryKey,
    Map<String, dynamic>? substitutionValues,
  }) {
    // no async/await here: one `then` is less work per query
    return pool
        .query(
          query,
          parameters: substitutionValues,
          transaction: _tx,
          cancelToken: _cancelToken,
        )
        .then(_rows);
  }

  static List<Map<String, dynamic>> _rows(PgNativeResult result) => result.rows;

  /// the rows from a server-side portal, see [PgNativePool.stream]
  @override
  Stream<List<Map<String, dynamic>>> stream(
    String query, {
    Map<String, dynamic>? substitutionValues,
    int chunkSize = 1000,
  }) {
    return pool
        .stream(
          query,
          parameters: substitutionValues,
          transaction: _tx,
          chunkSize: chunkSize,
          cancelToken: _cancelToken,
        )
        .map(_rows);
  }

  @override
  Future<void> execute(
    String query, {
    Map<String, dynamic>? substitutionValues,
  }) {
    return pool.query(
      query,
      parameters: substitutionValues,
      transaction: _tx,
      cancelToken: _cancelToken,
    );
  }

  /// ponytail: the native result has no row count, so the query runs in
  /// a CTE with `RETURNING 1` and the rows are counted. [query] must not
  /// have its own RETURNING.
  @override
  Future<int> affectingStatement(
    String query, {
    Map<String, dynamic>? substitutionValues,
  }) async {
    PgNativeResult result = await pool.query(
      'WITH dox_affected AS ($query RETURNING 1) '
      'SELECT count(*) AS count FROM dox_affected',
      parameters: substitutionValues,
      transaction: _tx,
      cancelToken: _cancelToken,
    );
    dynamic count = result.rows.first['count'];
    return count is int ? count : int.parse('$count');
  }

  @override
  Future<R> transaction<R>(Future<R> Function() callback) async {
    Map<PgNativePool, int>? open =
        Zone.current[_txKey] as Map<PgNativePool, int>?;

    /// a nested transaction uses a savepoint on the same connection
    if (open?[pool] != null) {
      return savepoint(callback);
    }
    int tx = await pool.begin();
    AfterCommitCallbacks callbacks = AfterCommitCallbacks();
    R result;
    try {
      result = await runZoned(
        callback,
        zoneValues: <Symbol, dynamic>{
          _txKey: <PgNativePool, int>{...?open, pool: tx},
          ...afterCommitZone(callbacks),
        },
      );
    } catch (_) {
      try {
        await pool.rollback(tx);
      } catch (_) {
        // keep the first error: it tells what went wrong
      }
      rethrow;
    }
    await pool.commit(tx);
    await runAfterCommit(callbacks);
    return result;
  }
}

/// For the ORM only (not exported by the package):
/// [PostgresNativeDriver.query] of [driver] with `PgNativeRow`s, for rows
/// that become models. See `ModelRows`.
Future<List<Map<String, dynamic>>> postgresModelRows(
  PostgresNativeDriver driver,
  String query,
  Map<String, dynamic>? substitutionValues,
) {
  return driver.pool
      .queryRows(
        query,
        parameters: substitutionValues,
        transaction: driver._tx,
        cancelToken: PostgresNativeDriver._cancelToken,
      )
      .then(PostgresNativeDriver._rows);
}

/// For the ORM only (not exported by the package):
/// [PostgresNativeDriver.stream] of [driver] with `PgNativeRow`s.
Stream<List<Map<String, dynamic>>> postgresModelStream(
  PostgresNativeDriver driver,
  String query,
  Map<String, dynamic>? substitutionValues,
  int chunkSize,
) {
  return driver.pool
      .streamRows(
        query,
        parameters: substitutionValues,
        transaction: driver._tx,
        chunkSize: chunkSize,
        cancelToken: PostgresNativeDriver._cancelToken,
      )
      .map(PostgresNativeDriver._rows);
}
