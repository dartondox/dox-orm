import 'package:dox_orm/dox_orm.dart';

import 'embed.dart';
import 'shared_mixin.dart';

/// run [query] of [qb] with [given], or with the values of [qb], and
/// return the number of rows it changed
Future<int> runAffectingQuery(
  QueryBuilder<dynamic> qb,
  String query, [
  Map<String, dynamic>? given,
]) {
  Map<String, dynamic> values = given ?? qb.helper.valuesOf(query);
  Future<Map<String, dynamic>>? ready = SearchText.resolve(qb, values);
  if (ready != null) return _runLater(qb, query, ready);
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

/// [runAffectingQuery] when the text of a `search()` has its vector
Future<int> _runLater(
  QueryBuilder<dynamic> qb,
  String query,
  Future<Map<String, dynamic>> values,
) async => runAffectingQuery(qb, query, await values);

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
    return _update(data, <String>[], <String, dynamic>{});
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
    return _update(
      extra,
      <String>['$wrapped = $wrapped $sign $key'],
      <String, dynamic>{key.substring(1): amount},
    );
  }

  /// UPDATE with the [sets] that are ready, then the [data] columns.
  /// [setValues] are the values of [sets]. The SET values are never added
  /// to the values of this query, so the query object can be used again.
  Future<int> _update(
    Map<String, dynamic> data,
    List<String> sets,
    Map<String, dynamic> setValues,
  ) async {
    List<String> columnToUpdate = <String>[...sets];
    data.forEach((String column, dynamic value) {
      String columnKey = helper.parseColumnKey(column);
      columnToUpdate.add("${helper.wrapWrite(column)} = $columnKey");
      setValues[columnKey.substring(1)] = queryBuilder.dbDriver.columnValue(
        value,
      );
    });

    String? resetVector = resetVectorSql(
      queryBuilder,
      data.keys,
      newText: (String column) {
        /// a second param: Postgres gives a param one type, and the compare
        /// of a varchar column is done as text
        String key = helper.parseColumnKey(column);
        setValues[key.substring(1)] = queryBuilder.dbDriver.columnValue(
          data[column],
        );
        return key;
      },
    );
    if (resetVector != null) columnToUpdate.add(resetVector);

    /// `UPDATE t SET` with nothing to set is not valid sql
    if (columnToUpdate.isEmpty) return 0;
    String q =
        "UPDATE ${helper.wrap(tableName)} SET ${columnToUpdate.join(',')}";
    q += helper.getWriteQuery();
    return await runAffectingQuery(queryBuilder, q, <String, dynamic>{
      ...helper.valuesOf(q),
      ...setValues,
    });
  }
}
