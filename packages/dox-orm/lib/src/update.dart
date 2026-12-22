import 'package:dox_orm/dox_orm.dart';

import 'shared_mixin.dart';

/// run [query] of [qb] with [given], or with the values of [qb], and
/// return the number of rows it changed
Future<int> runAffectingQuery(
  QueryBuilder<dynamic> qb,
  String query, [
  Map<String, dynamic>? given,
]) {
  Map<String, dynamic> values = given ?? qb.substitutionValues;
  String? connection = qb.connection;
  if (qb.shouldDebug) qb.logger.log(query, values, connection);
  SqlQueryBuilder sql = SqlQueryBuilder();
  Stopwatch? watch = sql.startQueryWatch(connection);
  return sql.timeQuery(
    DBDriver.withCancelToken(
      qb.cancelToken,
      () => qb.dbDriver.affectingStatement(query, substitutionValues: values),
    ),
    watch,
    query,
    values,
    connection,
  );
}

mixin Update<T> implements SharedMixin<T> {
  /// update the rows of this query and return how many rows changed.
  /// an empty [data] runs no query and returns 0.
  ///
  /// ```
  /// int count = await Blog().where('id', 1).update({
  ///   "title" : "new title",
  /// });
  /// ```
  ///
  /// Postgres and SQLite count the rows the where matched. MySQL and
  /// MariaDB count only the rows that really changed: a row that already
  /// has the new values counts 0.
  ///
  /// With join(), orderBy() or limit(), the rows are picked by the primary
  /// key, so the table needs that column (MySQL with no join and no offset
  /// does not). groupBy() and having() throw an [ArgumentError].
  Future<int> update(Map<String, dynamic> data) {
    return _update(data, <String>[], <String>[]);
  }

  /// [update] that ignores the `fillable` and `guarded` of a model.
  /// On `QueryBuilder.table()` it is the same as [update]. Do not pass
  /// user input to it.
  ///
  /// ```
  /// await User().where('id', 1).forceUpdate({'is_admin': true});
  /// ```
  Future<int> forceUpdate(Map<String, dynamic> data) => update(data);

  /// add [amount] to [column] in one query, and set the [extra] columns
  /// too. It returns how many rows changed.
  ///
  /// ```
  /// await Blog().where('id', 1).increment('views');
  /// await Blog().where('id', 1).increment('views', 5, {'status': 'hot'});
  /// ```
  ///
  /// A null column stays null, like in SQL.
  Future<int> increment(
    String column, [
    num amount = 1,
    Map<String, dynamic> extra = const <String, dynamic>{},
  ]) {
    return _step(column, amount, extra, '+');
  }

  /// take [amount] from [column] in one query, and set the [extra]
  /// columns too. It returns how many rows changed.
  ///
  /// ```
  /// await Product().where('id', 1).decrement('stock');
  /// await Product().where('id', 1).decrement('stock', 2);
  /// ```
  Future<int> decrement(
    String column, [
    num amount = 1,
    Map<String, dynamic> extra = const <String, dynamic>{},
  ]) {
    return _step(column, amount, extra, '-');
  }

  /// `column = column + @amount` (or `-`), plus [extra]
  Future<int> _step(
    String column,
    num amount,
    Map<String, dynamic> extra,
    String sign,
  ) {
    String wrapped = helper.wrapWrite(column);
    String key = helper.parseColumnKey(column);
    addSubstitutionValues(key, amount);
    return _update(
      extra,
      <String>['$wrapped = $wrapped $sign $key'],
      <String>[key],
    );
  }

  /// UPDATE with the [sets] that are ready, then the [data] columns.
  /// [keys] are the param keys of [sets].
  Future<int> _update(
    Map<String, dynamic> data,
    List<String> sets,
    List<String> keys,
  ) async {
    List<String> columnToUpdate = <String>[...sets];
    data.forEach((String column, dynamic value) {
      String columnKey = helper.parseColumnKey(column);
      columnToUpdate.add("${helper.wrapWrite(column)} = $columnKey");
      keys.add(columnKey);
      addSubstitutionValues(
        columnKey,
        queryBuilder.dbDriver.columnValue(value),
      );
    });

    /// `UPDATE t SET` with nothing to set is not valid sql
    if (columnToUpdate.isEmpty) return 0;
    String q =
        "UPDATE ${helper.wrap(tableName)} SET ${columnToUpdate.join(',')}";
    q += helper.getWriteQuery();

    /// the SET values are for this query only, so the query object can be
    /// used again
    Map<String, dynamic> values = Map<String, dynamic>.of(substitutionValues);
    for (String key in keys) {
      substitutionValues.remove(key.substring(1));
    }
    return await runAffectingQuery(queryBuilder, q, values);
  }
}
