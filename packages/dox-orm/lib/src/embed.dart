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

  /// A longer text is cut to this many characters before it is sent. Most
  /// models take about 8000 tokens, and a token is rarely less than one
  /// character.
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

  /// Makes and saves the vectors, and returns how many rows got one. It
  /// throws when the embedder or the database fails, so a queue can try
  /// again. It is safe to run it two times: a row that has a vector is
  /// skipped.
  Future<int> run() async {
    EmbedConfig config = EmbedConfig._current;
    int done = 0;
    for (int i = 0; i < keys.length; i += config.batchSize) {
      done += await _runBatch(
        config,
        keys.skip(i).take(config.batchSize).toList(),
      );
    }
    return done;
  }

  Future<int> _runBatch(EmbedConfig config, List<Object> batch) async {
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
    if (rows.isEmpty) return 0;
    List<List<double>> vectors = await config._embed(<String>[
      for (Map<String, dynamic> row in rows) row[textColumn] as String,
    ]);
    int done = 0;
    for (int i = 0; i < rows.length; i++) {
      /// the text can change while the embedder works. Then no row matches,
      /// and the job of the newer save writes the vector.
      done += await _query()
          .where(primaryKey, rows[i][primaryKey])
          .where(textColumn, rows[i][textColumn])
          .whereNull(vectorColumn)
          .update(<String, dynamic>{vectorColumn: vectors[i]});
    }
    return done;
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
  static const int maxWaiting = 10000;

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
      Logger.danger(
        '@Embed(): $maxWaiting rows wait already, so ${job._name} gets no '
        'vector now. Run embedMissing() later.',
      );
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
  }

  static Future<void> _runJob(EmbedJob job) => job.run();

  /// an error is only logged: the row is saved already, and it keeps a null
  /// vector until the next save of the text or `embedMissing()`
  static Future<void> _runSafe(EmbedJob job, EmbedRunner runner) async {
    try {
      await runner(job);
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
