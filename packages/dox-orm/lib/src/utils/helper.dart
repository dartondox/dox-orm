import 'dart:async';

import 'package:dox_convert/dox_convert.dart';
import 'package:dox_orm/dox_orm.dart';

import '../drivers/db_driver.dart' show SqlParam, findSqlParams;
import '../drivers/model_rows.dart';
import '../embed.dart' show SearchText;
import '../get.dart' show selectSql;
import '../limit.dart';
import '../order_by.dart' show dropOrderValues;
import '../relationships/keys.dart';
import 'cast_reads.dart';

final RegExp _notWord = RegExp(r'[^\w]');

/// compare operators allowed in where() and join()
const Set<String> _operators = <String>{
  '=',
  '!=',
  '<>',
  '<',
  '>',
  '<=',
  '>=',
  'like',
  'not like',
  'ilike',
};

/// column name without the non word characters, made once
final Map<String, String> _keyNames = <String, String>{};

/// snake case table name of each model type, made once
final Map<Type, String> _snakeNames = <Type, String>{};

class QueryBuilderHelper<T> {
  final QueryBuilder<T> queryBuilder;
  QueryBuilderHelper(this.queryBuilder);

  /// number of param keys made by this query
  int _paramCount = 0;

  /// put before each param key. a subquery uses it, so its keys do not
  /// clash with the keys of the main query.
  String keyPrefix = '';

  /// a param key that is unique in this query. the same query gives the
  /// same keys every time, so the sql text is the same and the drivers can
  /// reuse their prepared statements.
  String parseColumnKey(String column) {
    String? name = _keyNames[column];
    if (name == null) {
      /// ponytail: cleared when full, column names are a small set
      if (_keyNames.length >= 1000) _keyNames.clear();
      name = _keyNames[column] = column.replaceAll(_notWord, '');
    }
    return '@$keyPrefix${name}_p${_paramCount++}';
  }

  /// number of sub queries added by subQuery()
  int _subCount = 0;

  /// the select sql of [sub], to put in this query as a sub query.
  /// its param keys get a new prefix, so they can not clash with the keys
  /// of this query. its values are added to this query.
  String subQuery(QueryBuilder<dynamic> sub) {
    String sql = selectSql(sub);
    Map<String, dynamic> values = sub.substitutionValues;
    if (sub.$stateOrNull?.hasSearch == true) {
      queryBuilder.$state.hasSearch = true;
    }
    String prefix = '${keyPrefix}dox_sub${_subCount++}_';
    return renameParams(sql, values, (String name) {
      queryBuilder.addSubstitutionValues('$prefix$name', values[name]);
      return '$prefix$name';
    });
  }

  /// [sql] with a new name for each `@name` that has a value in [values].
  /// [rename] gives the new name.
  String renameParams(
    String sql,
    Map<String, dynamic> values,
    String Function(String name) rename,
  ) {
    StringBuffer out = StringBuffer();
    int copied = 0;
    for (SqlParam p in _params(sql)) {
      if (!values.containsKey(p.name)) continue;
      out
        ..write(sql.substring(copied, p.start))
        ..write('@${rename(p.name)}');
      copied = p.end;
    }
    out.write(sql.substring(copied));
    return out.toString();
  }

  /// every `@name` of [sql], with the string and comment rules of the driver
  List<SqlParam> _params(String sql) {
    Driver driver = queryBuilder.dbDriver.getName();
    return findSqlParams(
      sql,
      mysql: driver == Driver.mysql,
      postgres: driver == Driver.postgres,
    );
  }

  /// the sql of the [distance] of [column] to [vector], with the name and
  /// the value of its param. the param has no cast: Postgres takes the
  /// type of the column.
  (String, String, String) vectorDistance(
    String column,
    List<double> vector,
    VectorDistance distance,
  ) {
    if (queryBuilder.dbDriver.getName() != Driver.postgres) {
      throw UnsupportedError('vector queries need Postgres with pgvector');
    }
    String key = parseColumnKey(column);
    return (
      '${wrap(column)} ${distance.operator} $key',
      key.substring(1),
      jsonEncode(vector),
    );
  }

  /// quote a table or column name for the current driver
  String wrap(String value) => queryBuilder.dbDriver.wrap(value);

  /// [wrap] for a column that is written (insert, update, upsert). a json
  /// path (`meta->a`) can only be read, so it throws an [ArgumentError].
  String wrapWrite(String value) {
    if (value.contains('->')) {
      throw ArgumentError.value(
        value.trim(),
        'name',
        'is not a plain column name',
      );
    }
    return wrap(value);
  }

  /// [op] when it is a known compare operator, else it throws an
  /// [ArgumentError], so user input can not add sql to a where or join
  String operator(dynamic op) {
    String value = op.toString().trim();
    if (!_operators.contains(value.toLowerCase())) {
      throw ArgumentError.value(op, 'operator', 'is not allowed');
    }
    return value;
  }

  /// count query do not need order by, limit and offset
  String getCommonQuery({bool isCountQuery = false}) {
    String query = "";
    query += queryBuilder.getJoinQuery();
    query += queryBuilder.getWhereQuery();
    query += queryBuilder.getGroupByQuery();
    if (!isCountQuery) {
      /// orderBy and limit come after the unions: they sort and cut the
      /// whole result
      query += queryBuilder.getUnionQuery();
      query += queryBuilder.getOrderByQuery();
      query += queryBuilder.getLimitQuery();
    } else {
      /// a count has no LIMIT, so it must not send its values. [valuesOf]
      /// leaves out the values of the select part.
      dropOrderAndLimitValues();
    }
    return query;
  }

  /// the values of this query for [sql]. A get() before may have added
  /// the values of the select part (selectRaw(), withCount()), and [sql]
  /// may not have that part: Postgres does not take a value that the sql
  /// does not use. Such a value is left out only when [sql] does not use
  /// its name, because a where can use the same name.
  Map<String, dynamic> valuesOf(String sql) {
    Map<String, dynamic> values = queryBuilder.substitutionValues;
    Iterable<String>? select = queryBuilder.$state.selectValues?.keys;
    Set<String>? aggregates = queryBuilder.$state.aggregateValues;
    if (select == null && aggregates == null) return values;
    Set<String> unused = <String>{...?select, ...?aggregates};
    for (SqlParam p in _params(sql)) {
      unused.remove(p.name);
    }
    if (unused.isEmpty) return values;
    return <String, dynamic>{
      for (MapEntry<String, dynamic> e in values.entries)
        if (!unused.contains(e.key)) e.key: e.value,
    };
  }

  /// removes the ORDER BY, LIMIT and OFFSET values that an earlier run of
  /// this query added, for sql without these parts
  void dropOrderAndLimitValues() {
    queryBuilder.substitutionValues
      ..remove(Limit.limitKey)
      ..remove(Limit.offsetKey);
    dropOrderValues(queryBuilder);
  }

  /// the part after `UPDATE t SET ...` or `DELETE FROM t`.
  ///
  /// Postgres and SQLite do not take JOIN, ORDER BY or LIMIT in an UPDATE
  /// or DELETE. When the query has one of them, the rows are picked by
  /// their primary key in a sub query, so the table needs that column. The
  /// sub query is wrapped once more, so MySQL can also read the table it
  /// changes and use LIMIT. MySQL keeps its own `ORDER BY ... LIMIT` when
  /// there is no JOIN and no OFFSET, so a table with no primary key works
  /// there as before.
  ///
  /// GROUP BY and HAVING mean nothing in an UPDATE or DELETE, so they throw
  /// an [ArgumentError].
  ///
  /// A union() query throws a [StateError]: the write would change only
  /// the rows of the first query (or fail on Postgres).
  String getWriteQuery() {
    if (queryBuilder.hasUnion) {
      throw StateError(
        'update() and delete() can not be used on a union() query. '
        'Write to each query on its own.',
      );
    }
    if (queryBuilder.getGroupByQuery().isNotEmpty) {
      throw ArgumentError(
        'groupBy() and having() can not be used with update() or delete()',
      );
    }

    String join = queryBuilder.getJoinQuery();
    String orderBy = queryBuilder.getOrderByQuery();
    String limit = queryBuilder.getLimitQuery();
    String where = queryBuilder.getWhereQuery(write: true);
    if (join.isEmpty && orderBy.isEmpty && limit.isEmpty) {
      return where;
    }
    if (join.isEmpty &&
        !limit.contains('OFFSET') &&
        queryBuilder.dbDriver.getName() == Driver.mysql) {
      return '$where$orderBy$limit';
    }
    String table = queryBuilder.tableName;
    String key = wrap(queryBuilder.primaryKey);
    String rows =
        'SELECT ${wrap('$table.${queryBuilder.primaryKey}')} AS $key '
        'FROM ${wrap(table)}$join$where$orderBy$limit';
    return ' WHERE $key IN (SELECT $key FROM ($rows) AS dox_rows)';
  }

  /// run [query] with [values], or with the values of this query
  Future<List<Map<String, dynamic>>> runQuery(
    String query, [
    Map<String, dynamic>? values,
  ]) => _run(query, values, false);

  /// [runQuery] for rows that go to [formatResult] and nowhere else. When
  /// it makes models of them, the driver can give rows of a class of its
  /// own, see [ModelRows].
  Future<List<Map<String, dynamic>>> runRowsQuery(String query) =>
      _run(query, null, readsModels);

  /// true when [formatResult] makes models of the rows. false: the rows
  /// go to the app as maps.
  bool get readsModels =>
      queryBuilder.self is Model &&
      queryBuilder.getRawQuery().isEmpty &&
      queryBuilder.getGroupByQuery().isEmpty;

  Future<List<Map<String, dynamic>>> _run(
    String query,
    Map<String, dynamic>? given,
    bool driverRows,
  ) {
    Map<String, dynamic> values = given ?? valuesOf(query);
    Future<Map<String, dynamic>>? ready = SearchText.resolve(
      queryBuilder,
      values,
    );
    if (ready != null) return _runLater(query, ready, driverRows);
    String? connection = queryBuilder.connection;
    if (queryBuilder.shouldDebug) {
      queryBuilder.logger.log(query, values, connection);
    }
    SqlQueryBuilder sql = SqlQueryBuilder();
    Stopwatch? watch = sql.startQueryWatch(connection);
    QueryCancelToken? token = queryBuilder.cancelToken;
    return sql.timeQuery(
      // no closure for the common case: a query with no token
      token == null
          ? _send(query, values, driverRows)
          : DBDriver.withCancelToken(
              token,
              () => _send(query, values, driverRows),
            ),
      watch,
      query,
      values,
      connection,
    );
  }

  /// [_run] when the text of a `search()` has its vector
  Future<List<Map<String, dynamic>>> _runLater(
    String query,
    Future<Map<String, dynamic>> values,
    bool driverRows,
  ) async => _run(query, await values, driverRows);

  Future<List<Map<String, dynamic>>> _send(
    String query,
    Map<String, dynamic> values,
    bool driverRows,
  ) {
    DBDriver driver = queryBuilder.dbDriver;
    return driverRows
        ? ModelRows.query(
            driver,
            query,
            substitutionValues: values,
            primaryKey: queryBuilder.primaryKey,
          )
        : driver.query(
            query,
            substitutionValues: values,
            primaryKey: queryBuilder.primaryKey,
          );
  }

  /// dates become iso strings (models read them as strings).
  /// the rows are new maps from the driver, so they are changed in place.
  List<Map<String, dynamic>> getMapResult(
    List<Map<String, dynamic>> queryResult,
  ) {
    for (Map<String, dynamic> data in queryResult) {
      for (MapEntry<String, dynamic> e in data.entries) {
        if (e.value is DateTime) {
          data[e.key] = (e.value as DateTime).toIso8601String();
        }
      }
    }
    return queryResult;
  }

  /// rows to models. It is sync when there are no relations to load,
  /// so the caller does not wait one more microtask.
  // ignore: always_specify_types
  FutureOr<List> formatResult(List<Map<String, dynamic>> queryResult) {
    if (!readsModels) return getMapResult(_plainRows(queryResult));
    Model<dynamic> self = queryBuilder.self as Model<dynamic>;

    /// a generated fromMap() reads the dates of the driver as they are
    List<Map<String, dynamic>> result = self.readsRowDates
        ? queryResult
        : getMapResult(queryResult);
    List<String> preloads = self.customPreloadList;
    List<String> aggregateKeys = queryBuilder.aggregateKeys;
    Set<String> existsKeys = aggregateKeys.isEmpty
        ? const <String>{}
        : queryBuilder.existsKeys;
    List<T> ret = <T>[];

    /// a many to many query: each row keeps the pivot settings
    Object? pivot = manyToManyQuery[queryBuilder];
    bool onWrite = queryBuilder.usesWriteConnection;

    /// the class of the last model, and if it keeps the row of the driver
    Type? rowType;
    bool? keepsRow;
    for (Map<String, dynamic> e in result) {
      Model<dynamic> res = CastReads.read(self, e);
      Type type = res.runtimeType;
      if (type != rowType) {
        rowType = type;
        keepsRow = QueryBuilder.$keepsRow(type);
      }
      keepsRow = res.$setRow(e, keepsRow);
      if (pivot != null) {
        manyToManyRow[res] = pivot;
        manyToManyRowMade = true;
      }

      /// so save() and delete() on this model use the same connection
      res.connection = queryBuilder.connection;

      /// so its relations read from the same database
      if (onWrite) res.onWriteConnection();
      if (preloads.isNotEmpty) res.$copyPreloads(self);
      for (String key in aggregateKeys) {
        dynamic value = e[key];

        /// mysql and sqlite give 1 or 0 for EXISTS
        if (existsKeys.contains(key)) {
          value = value == true || value == 1 || value == '1';
        }
        res.setAggregate(key, value);
      }
      ret.add(res as T);
    }

    /// no relations to load: skip the preload work
    if (ret.isNotEmpty) {
      if (queryBuilder.getPreload().isNotEmpty) return _preload(ret);
    } else if (SqlQueryBuilder().flags.preloadUnknownThrows &&
        queryBuilder.getPreload().isNotEmpty) {
      return _checkPreloadNames(ret);
    }
    return ret;
  }

  /// [rows] as plain maps for the app. They are plain already, but for a
  /// query that got a groupBy() or rawQuery() while it ran: [runRowsQuery]
  /// asked for the rows of a model then, and [formatResult] gives maps.
  List<Map<String, dynamic>> _plainRows(List<Map<String, dynamic>> rows) {
    for (Map<String, dynamic> row in rows) {
      if (!ModelRows.isDriverRow(row)) continue;
      return <Map<String, dynamic>>[
        for (Map<String, dynamic> row in rows)
          ModelRows.isDriverRow(row) ? Map<String, dynamic>.of(row) : row,
      ];
    }
    return rows;
  }

  /// no rows: initPreload() only checks the preload() names, so an
  /// unknown name throws with no rows too
  Future<List<T>> _checkPreloadNames(List<T> ret) async {
    await queryBuilder.initPreload(<Model<T>>[]);
    return ret;
  }

  Future<List<T>> _preload(List<T> ret) async {
    List<Model<T>> models = ret as List<Model<T>>;
    QueryCancelToken? token = queryBuilder.cancelToken;
    if (token == null) {
      await queryBuilder.initPreload(models);
      return ret;
    }

    /// the relation queries take the token from the models. only while
    /// they are made: a later save() of a model does not use it.
    for (Model<T> m in models) {
      m.cancelToken = token;
    }
    try {
      await queryBuilder.initPreload(models);
    } finally {
      for (Model<T> m in models) {
        m.cancelToken = null;
      }
    }
    return ret;
  }

  /// snake case name of the model type, eg. `BlogInfo` is `blog_info`
  String tableNameOf(Type type) => tableNameOfType(type);

  String toSnakeCase(String input) => snakeCase(input);
}

/// the column name that the database sees for [key]. The SQL builder
/// trims the name, a table prefix points to the same column, and
/// SQLite and MySQL match names without case. So `' IS_ADMIN'` and
/// `'users.is_admin'` set `is_admin`.
String plainColumnName(String key) {
  String name = key.trim();
  return name.substring(name.lastIndexOf('.') + 1).toLowerCase();
}

/// snake case name of the model type, eg. `BlogInfo` is `blog_info`. A
/// function, so a model row does not need a [QueryBuilderHelper].
String tableNameOfType(Type type) {
  return _snakeNames[type] ??= snakeCase(type.toString());
}

/// [input] in snake case, eg. `BlogInfo` is `blog_info`
String snakeCase(String input) {
  String snakeCase = '';
  for (int i = 0; i < input.length; i++) {
    String char = input[i];
    // only letters have an upper case: digits and `_` stay as they are
    if (char != char.toLowerCase() && i > 0) {
      snakeCase += '_'; // Add an underscore if it's uppercase and not the first character
    }
    snakeCase += char.toLowerCase(); // Convert the character to lowercase and add it to the result
  }
  return snakeCase.replaceAll(RegExp(r'_+'), '_');
}
