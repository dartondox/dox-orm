import 'dart:async';

import 'package:dox_convert/dox_convert.dart';

import 'drivers/db_driver.dart';
import 'main.dart';
import 'model.dart';
import 'query_builder.dart';
import 'utils/helper.dart' show plainColumnName;
import 'utils/logger.dart';

/// Makes vectors from texts, for `@Embed()` fields and `search()`. The ORM
/// calls no model provider itself, so the app gives one of these in
/// [EmbedConfig].
///
/// ```
/// class OpenAiEmbedder implements Embedder {
///   @override
///   Future<List<List<double>>> embed(List<String> texts) async {
///     // one request to the provider, with all the texts
///   }
/// }
/// ```
abstract interface class Embedder {
  /// one vector for each text of [texts], in the same order. All vectors
  /// must have the size of the vector column.
  Future<List<List<double>>> embed(List<String> texts);
}

/// Starts [job] in the background, see [EmbedConfig.runner].
typedef EmbedRunner = FutureOr<void> Function(EmbedJob job);

/// The settings of `@Embed()` fields, for `DatabaseConfig(embed: ...)`.
///
/// ```
/// DatabaseConfig(
///   connection: 'postgres',
///   connections: connections,
///   embed: EmbedConfig(embedder: OpenAiEmbedder()),
/// );
/// ```
class EmbedConfig {
  final Embedder embedder;

  /// Starts the work of one saved row, for example by adding a job to a
  /// queue. That job then calls [EmbedJob.run]. The save does not wait for
  /// it, and an error in it is only logged.
  ///
  /// With no runner, this isolate does the work after the save. Rows that
  /// are saved while the embedder is busy go together in the next call.
  final EmbedRunner? runner;

  /// A longer text is cut to this many characters before it is sent.
  ///
  /// Set it for your provider and your language. A provider has a limit in
  /// tokens, and the ORM does not count tokens. In English a token is some
  /// characters. In other scripts, like Burmese or Thai, one character can
  /// be some tokens, so the default can be too long there.
  final int maxTextLength;

  /// The most texts in one [Embedder.embed] call.
  final int batchSize;

  /// The longest time that one [Embedder.embed] call can take.
  final Duration timeout;

  EmbedConfig({
    required this.embedder,
    this.runner,
    this.maxTextLength = 8000,
    this.batchSize = 32,
    this.timeout = const Duration(seconds: 30),
  }) {
    RangeError.checkNotNegative(maxTextLength - 1, 'maxTextLength');
    RangeError.checkNotNegative(batchSize - 1, 'batchSize');
  }

  /// the vectors of [texts]. It throws when the embedder gives another
  /// number of vectors, so a vector never goes to the wrong row.
  Future<List<List<double>>> _embed(List<String> texts) async {
    List<List<double>> vectors = await embedder
        .embed(<String>[for (String text in texts) _cut(text)])
        .timeout(timeout);
    if (vectors.length != texts.length) {
      throw StateError(
        'The embedder gave ${vectors.length} vectors for '
        '${texts.length} texts.',
      );
    }
    return vectors;
  }

  /// true when the embedder can make the vector of a short plain text. It
  /// tells a bad text from a provider that is down.
  Future<bool> _works() async {
    try {
      await _embed(const <String>['hello']);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// [text] with at most [maxTextLength] characters, and no half of a
  /// character (like an emoji) at the end
  String _cut(String text) {
    if (text.length <= maxTextLength) return text;
    int end = maxTextLength;
    if ((text.codeUnitAt(end - 1) & 0xFC00) == 0xD800) end--;
    return text.substring(0, end);
  }

  /// the config of this isolate, or a [StateError] that says what to add
  static EmbedConfig get _current =>
      SqlQueryBuilder().embed ??
      (throw StateError(
        '@Embed() needs an embedder. Set DatabaseConfig(embed: '
        'EmbedConfig(embedder: ...)).',
      ));
}

/// Makes the vectors of some rows. It has only names and keys, no text, so
/// it is small in a queue. [run] reads the text from the table, so it always
/// uses the newest one.
class EmbedJob {
  /// the connection name, null is the default connection
  final String? connection;
  final String table;
  final String primaryKey;
  final String textColumn;
  final String vectorColumn;

  /// the primary keys of the rows, each an int or a text
  final List<Object> keys;

  const EmbedJob({
    this.connection,
    required this.table,
    required this.primaryKey,
    required this.textColumn,
    required this.vectorColumn,
    required this.keys,
  });

  factory EmbedJob.fromJson(Map<String, dynamic> json) {
    return EmbedJob(
      connection: json['connection'] as String?,
      table: json['table'] as String,
      primaryKey: json['primary_key'] as String,
      textColumn: json['text_column'] as String,
      vectorColumn: json['vector_column'] as String,
      keys: <Object>[...json['keys'] as List<dynamic>],
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'connection': connection,
    'table': table,
    'primary_key': primaryKey,
    'text_column': textColumn,
    'vector_column': vectorColumn,
    'keys': keys,
  };

  /// Makes and saves the vectors, and returns how many rows got one. It is
  /// safe to run it two times: a row that has a vector is skipped.
  ///
  /// When a batch fails, its rows run one by one, so one text that the
  /// embedder refuses does not stop the others. Each failed row is logged.
  /// Then it throws an [EmbedException] at the end, so a queue can try again.
  /// It stops early when the embedder fails for every text.
  Future<int> run() async {
    EmbedRun run = EmbedRun();
    await _runWith(run);
    return run.finish();
  }

  Future<void> _runWith(EmbedRun run) async {
    EmbedConfig config = EmbedConfig._current;
    for (int i = 0; i < keys.length && !run.stopped; i += config.batchSize) {
      await _runBatch(
        config,
        keys.skip(i).take(config.batchSize).toList(),
        run,
      );
    }
  }

  Future<void> _runBatch(
    EmbedConfig config,
    List<Object> batch,
    EmbedRun run,
  ) async {
    /// the write database: a read replica may not have the text yet
    List<Map<String, dynamic>> rows = await _query()
        .onWriteConnection()
        .select(<String>[primaryKey, textColumn])
        .whereIn(primaryKey, batch)
        .whereNull(vectorColumn)
        .whereNotNull(textColumn)
        .get();

    /// a provider refuses an empty text, and it has no meaning to search
    rows.removeWhere(_isBlank);
    if (rows.isEmpty) return;
    List<List<double>>? vectors;
    if (rows.length > 1) {
      try {
        vectors = await config._embed(<String>[
          for (Map<String, dynamic> row in rows) row[textColumn] as String,
        ]);
      } catch (_) {
        // one text can be the cause: the rows run one by one below
      }
    }

    /// true when a row got its vector from its own call, after the last call
    /// that failed: the provider is up
    bool up = false;
    for (int i = 0; i < rows.length && !run.stopped; i++) {
      List<double> vector;
      try {
        if (vectors != null) {
          vector = vectors[i];
        } else {
          vector = (await config._embed(<String>[
            rows[i][textColumn] as String,
          ])).single;
          up = true;
        }
      } catch (e, s) {
        _failed(run, rows[i], e, s);

        /// is it this text, or is the provider down? With one row there is
        /// nothing more to try, so no need to know.
        bool wasUp = up;
        up = false;
        if (keys.length > 1 &&
            !wasUp &&
            !run.stopped &&
            !await config._works()) {
          run.stopped = true;
          Logger.danger(
            '@Embed(): the embedder fails for every text, so the work on '
            '$_name stopped. Run embedMissing() later.',
          );
          return;
        }
        continue;
      }
      try {
        int written = await _write(rows[i], vector);
        run.done += written;
        if (written > 0) run.failedInRow = 0;
      } catch (e, s) {
        _failed(run, rows[i], e, s);
      }
    }
  }

  /// writes [vector], and gives 0 when the text changed while the embedder
  /// worked. Then the job of the newer save writes the vector.
  Future<int> _write(Map<String, dynamic> row, List<double> vector) {
    Future<int> write() => _query()
        .where(primaryKey, row[primaryKey])
        .where(textColumn, row[textColumn])
        .whereNull(vectorColumn)
        .update(<String, dynamic>{vectorColumn: vector});

    /// in a transaction of the app, a savepoint: a vector that Postgres
    /// refuses must not break the transaction
    return DBDriver.inTransaction
        ? QueryBuilder.transaction(write, connection: connection)
        : write();
  }

  void _failed(
    EmbedRun run,
    Map<String, dynamic> row,
    Object error,
    StackTrace stack,
  ) {
    run.failed++;
    if (++run.failedInRow >= EmbedRun.maxFailedInRow) run.stopped = true;
    Logger.danger(
      '@Embed() failed for $table.$textColumn '
      '($primaryKey ${row[primaryKey]}): $error',
    );
    run.error ??= error;
    run.stack ??= stack;
  }

  bool _isBlank(Map<String, dynamic> row) =>
      (row[textColumn] as String).trim().isEmpty;

  QueryBuilder<Map<String, dynamic>> _query() =>
      QueryBuilder.table(table)..connection = connection;

  /// Completes when this isolate has no embedding work left, also when some
  /// of it failed. For tests and scripts. `SqlQueryBuilder.close()` waits
  /// for it too, at most `beforeCloseTimeout`.
  static Future<void> idle() async {
    while (EmbedQueue._running.isNotEmpty) {
      await Future.wait(EmbedQueue._running.toList());
    }
  }
}

/// Some rows got no vector. The ORM logged each of them, and wrote the
/// vectors of the other rows.
class EmbedException implements Exception {
  /// how many rows got a vector
  final int done;

  /// how many rows failed
  final int failed;

  /// true when the work stopped before all rows were tried, because the
  /// embedder or the database refused everything
  final bool stopped;

  /// the error of the first row that failed
  final Object error;

  const EmbedException({
    required this.done,
    required this.failed,
    required this.stopped,
    required this.error,
  });

  @override
  String toString() =>
      'EmbedException: $failed rows failed and $done rows got a vector'
      '${stopped ? ', then the work stopped early' : ''}. '
      'The first error: $error';
}

/// What one `run()` or `embedMissing()` did so far. It is not exported.
class EmbedRun {
  /// stop after this many failed rows with no good row between them, for
  /// example when each vector has the wrong size: do not pay for the vectors
  /// of the whole table. It counts rows, not batches, because a batch can
  /// have only one row.
  static const int maxFailedInRow = 96;

  int done = 0;
  int failed = 0;

  /// the failed rows since the last row that got its vector
  int failedInRow = 0;
  bool stopped = false;
  Object? error;
  StackTrace? stack;

  /// [done], or an [EmbedException] when a row failed
  int finish() {
    Object? first = error;
    if (first == null) return done;
    Error.throwWithStackTrace(
      EmbedException(
        done: done,
        failed: failed,
        stopped: stopped,
        error: first,
      ),
      stack!,
    );
  }
}

/// `embedMissing()`: each row of the table of [target] that has a text and no
/// vector. The keys of [target] are not used.
Future<int> embedMissingRows(EmbedJob target) async {
  EmbedRun run = EmbedRun();
  Object? last;
  while (!run.stopped) {
    QueryBuilder<Map<String, dynamic>> query = target
        ._query()
        .onWriteConnection()
        .select(<String>[target.primaryKey])
        .whereNotNull(target.textColumn)
        .whereNull(target.vectorColumn)
        .orderBy(target.primaryKey)
        .limit(500);

    /// after the last key, not from the start: a row that failed and a row
    /// with an empty text still match
    if (last != null) query.where(target.primaryKey, '>', last);
    List<Object> keys = <Object>[
      for (Map<String, dynamic> row in await query.get())
        row[target.primaryKey] as Object,
    ];
    if (keys.isEmpty) break;
    last = keys.last;
    await EmbedJob(
      connection: target.connection,
      table: target.table,
      primaryKey: target.primaryKey,
      textColumn: target.textColumn,
      vectorColumn: target.vectorColumn,
      keys: keys,
    )._runWith(run);
  }
  return run.finish();
}

/// The background work of the saves of this isolate. It is not exported.
class EmbedQueue {
  /// the rows that wait, by a job with no keys
  static final Map<_Target, Set<Object>> _waiting = <_Target, Set<Object>>{};
  static int _waitingCount = 0;

  /// the work that runs now: the loop of this queue, or the runner calls.
  /// These futures never fail.
  static final Set<Future<void>> _running = <Future<void>>{};
  static bool _draining = false;

  /// the most rows that wait in memory, when the embedder is slower than the
  /// saves. More rows keep a null vector, and `embedMissing()` finds them.
  /// Only a test changes it.
  static int maxWaiting = 10000;

  /// true after the log line of a full queue, until the queue is empty. Not
  /// until it has room: each batch makes some room, so a big import would
  /// log the line for each batch.
  static bool _fullLogged = false;

  /// starts [job] after a save. It never throws and never waits.
  static void add(EmbedJob job) {
    EmbedConfig? config = SqlQueryBuilder().embed;
    if (config == null) return;
    SqlQueryBuilder.beforeClose(EmbedJob.idle);
    EmbedRunner? runner = config.runner;
    if (runner != null) {
      _track(_runSafe(job, runner));
      return;
    }
    if (_waitingCount >= maxWaiting) {
      if (!_fullLogged) {
        _fullLogged = true;
        Logger.danger(
          '@Embed(): $maxWaiting rows wait already, so ${job._name} and the '
          'rows after it can get no vector now. Run embedMissing() later: it '
          'makes the vectors of these rows.',
        );
      }
      return;
    }
    Set<Object> keys = _waiting[_targetOf(job)] ??= <Object>{};
    for (Object key in job.keys) {
      if (keys.add(key)) _waitingCount++;
    }
    if (_draining) return;
    _draining = true;

    /// the root zone: the loop also does the work of later saves, so it must
    /// not keep the transaction or the request of this one
    _track(Zone.root.run(_drain));
  }

  static void _track(Future<void> work) {
    _running.add(work);
    work.whenComplete(() => _running.remove(work));
  }

  /// one batch after the other until no row waits
  static Future<void> _drain() async {
    while (_waiting.isNotEmpty) {
      _Target target = _waiting.keys.first;
      Set<Object> keys = _waiting[target]!;
      int size = SqlQueryBuilder().embed?.batchSize ?? keys.length;
      List<Object> batch = keys.take(size).toList();
      keys.removeAll(batch);
      if (keys.isEmpty) _waiting.remove(target);
      _waitingCount -= batch.length;
      await _runSafe(
        EmbedJob(
          connection: target.connection,
          table: target.table,
          primaryKey: target.primaryKey,
          textColumn: target.textColumn,
          vectorColumn: target.vectorColumn,
          keys: batch,
        ),
        _runJob,
      );
    }
    _draining = false;
    _fullLogged = false;
  }

  static Future<void> _runJob(EmbedJob job) => job.run();

  /// an error is only logged: the row is saved already, and it keeps a null
  /// vector until the next save of the text or `embedMissing()`
  static Future<void> _runSafe(EmbedJob job, EmbedRunner runner) async {
    try {
      await runner(job);
    } on EmbedException {
      // run() logged each row
    } catch (e, s) {
      Logger.danger('@Embed() failed for ${job._name}: $e\n$s');
    }
  }

  static _Target _targetOf(EmbedJob job) => (
    connection: job.connection,
    table: job.table,
    primaryKey: job.primaryKey,
    textColumn: job.textColumn,
    vectorColumn: job.vectorColumn,
  );
}

/// an [EmbedJob] without its keys. A record, so two equal ones are one key.
typedef _Target = ({
  String? connection,
  String table,
  String primaryKey,
  String textColumn,
  String vectorColumn,
});

extension on EmbedJob {
  /// for the log: `posts.body (id 1, 2, 3)`, with a few keys only
  String get _name =>
      '$table.$textColumn ($primaryKey ${keys.take(5).join(', ')}'
      '${keys.length > 5 ? ' and ${keys.length - 5} more' : ''})';
}

/// The text of a `search()`, in the values of the query in place of its
/// vector. The query embeds it just before it runs, so `search()` is a plain
/// query method with no `await`. It is not exported.
class SearchText {
  final String text;
  SearchText(this.text) {
    if (text.trim().isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be empty');
    }

    /// a clear error at the search() call, not when the query runs
    EmbedConfig._current;
  }

  /// kept, so a query that runs two times embeds the text one time
  String? _vector;

  Future<String> _embed() async => _vector ??= jsonEncode(
    (await EmbedConfig._current._embed(<String>[text])).single,
  );

  /// [values] with the vector of each [SearchText], or null when there is
  /// none and the query can run as it is
  static Future<Map<String, dynamic>>? resolve(
    QueryBuilder<dynamic> query,
    Map<String, dynamic> values,
  ) {
    if (query.$stateOrNull?.hasSearch != true) return null;
    if (!values.values.any((dynamic value) => value is SearchText)) return null;
    return _resolve(values);
  }

  static Future<Map<String, dynamic>> _resolve(
    Map<String, dynamic> values,
  ) async {
    return <String, dynamic>{
      for (MapEntry<String, dynamic> e in values.entries)
        e.key: e.value is SearchText
            ? await (e.value as SearchText)._embed()
            : e.value,
    };
  }

  /// for toSql() and toRawSql(): they show the text, not its vector
  @override
  String toString() => text;
}

/// the sql that keeps the vector of an `@Embed()` field when its text stays
/// the same, else sets it to null, for an UPDATE that writes the text. A null
/// vector means "to do", so a search never uses the vector of an old text,
/// also when the embedder fails. It is null when [columns] do not have the
/// text of [query], or have the vector too.
///
/// [table] is the start of the old columns (`"posts".`), and [newText] gives
/// the sql of the new text from its column name.
String? resetVectorSql(
  QueryBuilder<dynamic> query,
  Iterable<String> columns, {
  String table = '',
  required String Function(String column) newText,
}) {
  dynamic self = query.self;
  if (self is! Model<dynamic>) return null;
  ({String text, String vector})? embed = self.$embed;
  if (embed == null || query.dbDriver.getName() != Driver.postgres) return null;
  String? text;
  for (String column in columns) {
    String name = plainColumnName(column);
    if (name == embed.vector.toLowerCase()) return null;
    if (name == embed.text.toLowerCase()) text = column;
  }
  if (text == null) return null;
  String vector = query.helper.wrap(embed.vector);
  return '$vector = CASE WHEN $table${query.helper.wrap(embed.text)} '
      'IS NOT DISTINCT FROM ${newText(text)} THEN $table$vector END';
}
