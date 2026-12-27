import 'package:dox_convert/dox_convert.dart';

import 'drivers/db_driver.dart';
import 'query_builder.dart';
import 'query_state.dart';
import 'shared_mixin.dart';
import 'types/vector_distance.dart';

/// the default of the optional where() args. It tells a missing arg
/// from a null value, so `where('a', '!=', null)` is the 3 args form.
class _Missing {
  const _Missing();
}

const _Missing _missing = _Missing();

/// [_missing] for the other query files, like having() and find(). it is
/// not exported by the package.
const Object missingArg = _missing;

/// `IS NULL` for `=` and `IS NOT NULL` for `!=` and `<>`, see where().
/// It is a function, not a query method, so it can not clash with a
/// model field.
String nullCheck(String operator) => Where._nullCheck(operator);

/// removes the last where condition of [qb]. cursorPaginate() uses it to
/// drop its cursor condition. it is a function, not a query method, so
/// it can not clash with a model field.
void dropLastWhere(QueryBuilder<dynamic> qb) {
  List<String>? wheres = qb._wheres;
  if (wheres == null) return;
  wheres.removeLast();
  if (wheres.isEmpty) qb._wheres = null;
}

mixin Where<T> implements SharedMixin<T> {
  /// made on the first where, most rows never need it
  List<String>? get _wheres => $stateOrNull?.wheres;
  set _wheres(List<String>? value) => $state.wheres = value;

  /// number of whereExists() subqueries so far, for their param keys
  int get _subqueryCount => $stateOrNull?.subqueryCount ?? 0;
  set _subqueryCount(int value) => $state.subqueryCount = value;

  /// true when a where condition was added
  bool get hasWhere => _wheres != null;

  /// number of where conditions so far
  int get whereCount => _wheres?.length ?? 0;

  /// puts the conditions from index [from] to the end in one bracket,
  /// joined to the ones before with AND
  void groupWheres(int from) => _wrapFrom(from, 'AND', '');

  /// puts the conditions from index [from] to the end in one bracket,
  /// with [prefix] (eg. `NOT `) before it, joined to the ones before
  /// with [type]. nothing happens when no condition was added.
  void _wrapFrom(int from, String type, String prefix) {
    List<String>? wheres = _wheres;
    if (wheres == null || wheres.length <= from) return;
    List<String> added = wheres.sublist(from);
    if (from > 0) added[0] = added[0].replaceFirst(_leadingType, '');
    wheres.removeRange(from, wheres.length);
    String group = '$prefix(${added.join(' ')})';
    wheres.add(from == 0 ? group : '$type $group');
  }

  static final RegExp _leadingType = RegExp(r'^(AND|OR) ');

  /// the WHERE part. [write] is true for an UPDATE or DELETE: they run
  /// on the real table, so the soft delete check uses the table name,
  /// not the alias of fromSub().
  String getWhereQuery({bool write = false}) {
    queryBuilder.applyGlobalScopes();
    List<String>? wheres = _wheres;
    String table = write ? tableName : tableAlias ?? tableName;

    /// wrap user conditions in brackets so an OR can not skip the
    /// soft delete check. onlyTrashed() keeps its check also when
    /// forceDelete() turns on withTrashed.
    if (isSoftDeletes && (trashedOnly || !withTrashed)) {
      String softDelete =
          "${helper.wrap('$table.deleted_at')} "
          "${trashedOnly ? 'IS NOT NULL' : 'IS NULL'}";
      if (wheres == null) {
        return " WHERE $softDelete";
      }
      return " WHERE (${wheres.join(' ')}) AND $softDelete";
    }
    if (wheres != null) {
      return " WHERE ${wheres.join(' ')}";
    }
    return '';
  }

  /// where condition. With 2 args it is `column = value`, with 3 args the
  /// middle one is the operator. A null value becomes `IS NULL` with `=`
  /// (or 2 args) and `IS NOT NULL` with `!=` or `<>`. Other operators
  /// with null throw an [ArgumentError].
  ///
  /// ```
  /// List blogs = await where('id', 1).get();
  /// List blogs = await where('views', '>', 10).get();
  /// List blogs = await where('slug', '!=', null).get();
  /// ```
  QueryBuilder<T> where(
    String arg1, [
    dynamic arg2 = _missing,
    dynamic arg3 = _missing,
  ]) {
    return _query('AND', arg1, arg2, arg3);
  }

  /// or where condition, see [where]
  ///
  /// ```
  /// List blogs = await where('id', 1).orWhere('id', 2).get();
  /// List blogs = await where('id', 1).orWhere('slug', '!=', null).get();
  /// ```
  QueryBuilder<T> orWhere(
    String arg1, [
    dynamic arg2 = _missing,
    dynamic arg3 = _missing,
  ]) {
    return _query('OR', arg1, arg2, arg3);
  }

  /// where conditions in one bracket. [callback] gets this query and
  /// adds where conditions to it. Groups can nest. An empty group adds
  /// nothing.
  ///
  /// ```
  /// // WHERE "status" = @status_p0 AND ("views" > @views_p1 OR "pinned" = @pinned_p2)
  /// List blogs = await Blog()
  ///     .where('status', 'active')
  ///     .whereGroup((QueryBuilder<Blog> q) {
  ///       q.where('views', '>', 100).orWhere('pinned', true);
  ///     })
  ///     .get();
  /// ```
  /// ponytail: [callback] gets the same query, so only add where
  /// conditions in it. eg. an orderBy() in it is on the whole query.
  QueryBuilder<T> whereGroup(void Function(QueryBuilder<T> query) callback) {
    return _group('AND', '', callback);
  }

  /// or where conditions in one bracket, see [whereGroup]
  ///
  /// ```
  /// // WHERE "id" = @id_p0 OR ("status" = @status_p1 AND "views" > @views_p2)
  /// List blogs = await Blog()
  ///     .where('id', 1)
  ///     .orWhereGroup((QueryBuilder<Blog> q) {
  ///       q.where('status', 'active').where('views', '>', 100);
  ///     })
  ///     .get();
  /// ```
  QueryBuilder<T> orWhereGroup(void Function(QueryBuilder<T> query) callback) {
    return _group('OR', '', callback);
  }

  /// where the conditions in the bracket are not true, see [whereGroup]
  ///
  /// ```
  /// // WHERE NOT ("status" = @status_p0 OR "views" < @views_p1)
  /// List blogs = await Blog()
  ///     .whereNot((QueryBuilder<Blog> q) {
  ///       q.where('status', 'draft').orWhere('views', '<', 10);
  ///     })
  ///     .get();
  /// ```
  /// A row where a column in the bracket is null can match neither the
  /// bracket nor NOT of it (sql null rules).
  ///
  /// It also takes the args of [where]:
  ///
  /// ```
  /// // WHERE NOT ("status" = @status_p0)
  /// List blogs = await Blog().whereNot('status', 'draft').get();
  /// List blogs = await Blog().whereNot('views', '<', 10).get();
  /// ```
  ///
  /// ponytail: [arg1] is an `Object` so it takes a callback or a column.
  /// A callback with no type on its arg gets a `dynamic` query, so give
  /// the type: `(QueryBuilder<Blog> q) {...}`.
  QueryBuilder<T> whereNot(
    Object arg1, [
    dynamic arg2 = _missing,
    dynamic arg3 = _missing,
  ]) {
    return _not('AND', arg1, arg2, arg3);
  }

  /// or where the conditions in the bracket are not true, see [whereNot]
  ///
  /// ```
  /// List blogs = await Blog()
  ///     .where('id', 1)
  ///     .orWhereNot((QueryBuilder<Blog> q) => q.where('status', 'draft'))
  ///     .get();
  /// List blogs = await Blog().where('id', 1).orWhereNot('status', 'draft').get();
  /// ```
  QueryBuilder<T> orWhereNot(
    Object arg1, [
    dynamic arg2 = _missing,
    dynamic arg3 = _missing,
  ]) {
    return _not('OR', arg1, arg2, arg3);
  }

  /// where any of [columns] matches. it takes the args of [where] after
  /// the columns, and puts the conditions in one bracket, joined by OR.
  ///
  /// ```
  /// // WHERE ("title" like @title_p0 OR "body" like @body_p1)
  /// List blogs = await Blog()
  ///     .whereAny(['title', 'body'], 'like', '%dart%')
  ///     .get();
  /// ```
  QueryBuilder<T> whereAny(
    List<String> columns,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _columns('AND', 'OR', columns, arg2, arg3);
  }

  /// or where any of [columns] matches, see [whereAny]
  QueryBuilder<T> orWhereAny(
    List<String> columns,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _columns('OR', 'OR', columns, arg2, arg3);
  }

  /// where all of [columns] match, see [whereAny]. the conditions are
  /// joined by AND.
  ///
  /// ```
  /// // WHERE ("title" like @title_p0 AND "body" like @body_p1)
  /// List blogs = await Blog()
  ///     .whereAll(['title', 'body'], 'like', '%dart%')
  ///     .get();
  /// ```
  QueryBuilder<T> whereAll(
    List<String> columns,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _columns('AND', 'AND', columns, arg2, arg3);
  }

  /// or where all of [columns] match, see [whereAll]
  QueryBuilder<T> orWhereAll(
    List<String> columns,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _columns('OR', 'AND', columns, arg2, arg3);
  }

  /// one [where] condition for each of [columns], in one bracket, joined
  /// by [join]. no columns adds nothing.
  QueryBuilder<T> _columns(
    String type,
    String join,
    List<String> columns,
    dynamic arg2,
    dynamic arg3,
  ) {
    int from = whereCount;
    for (String column in columns) {
      _query(join, column, arg2, arg3);
    }
    _wrapFrom(from, type, '');
    return queryBuilder;
  }

  /// NOT of a callback group, or of one [where] condition
  QueryBuilder<T> _not(String type, Object arg1, dynamic arg2, dynamic arg3) {
    if (arg1 is String) {
      return _group(
        type,
        'NOT ',
        (QueryBuilder<T> q) => q._query('AND', arg1, arg2, arg3),
      );
    }
    if (arg1 is void Function(QueryBuilder<T> query)) {
      return _group(type, 'NOT ', arg1);
    }
    throw ArgumentError.value(
      arg1,
      'arg1',
      'must be a column name or a void Function(QueryBuilder<$T>)',
    );
  }

  /// where column is between [values] (from and to, both included)
  ///
  /// ```
  /// List blogs = await Blog().whereBetween('views', [10, 100]).get();
  /// ```
  QueryBuilder<T> whereBetween(String column, List<dynamic> values) {
    return _between('AND', column, values, false);
  }

  /// or where column is between [values], see [whereBetween]
  ///
  /// ```
  /// List blogs = await Blog()
  ///     .where('id', 1)
  ///     .orWhereBetween('views', [10, 100])
  ///     .get();
  /// ```
  QueryBuilder<T> orWhereBetween(String column, List<dynamic> values) {
    return _between('OR', column, values, false);
  }

  /// where column is not between [values] (from and to)
  ///
  /// ```
  /// List blogs = await Blog().whereNotBetween('views', [10, 100]).get();
  /// ```
  QueryBuilder<T> whereNotBetween(String column, List<dynamic> values) {
    return _between('AND', column, values, true);
  }

  /// or where column is not between [values], see [whereNotBetween]
  ///
  /// ```
  /// List blogs = await Blog()
  ///     .where('id', 1)
  ///     .orWhereNotBetween('views', [10, 100])
  ///     .get();
  /// ```
  QueryBuilder<T> orWhereNotBetween(String column, List<dynamic> values) {
    return _between('OR', column, values, true);
  }

  /// compare two columns. With 2 args it is `first = second`, with 3 args
  /// the middle one is the operator. Both are column names, not values.
  ///
  /// ```
  /// List blogs = await Blog().whereColumn('created_at', 'updated_at').get();
  /// List blogs = await Blog().whereColumn('updated_at', '>', 'created_at').get();
  /// ```
  QueryBuilder<T> whereColumn(String first, String arg2, [String? arg3]) {
    return _column('AND', first, arg2, arg3);
  }

  /// or compare two columns, see [whereColumn]
  ///
  /// ```
  /// List blogs = await Blog()
  ///     .where('id', 1)
  ///     .orWhereColumn('updated_at', '>', 'created_at')
  ///     .get();
  /// ```
  QueryBuilder<T> orWhereColumn(String first, String arg2, [String? arg3]) {
    return _column('OR', first, arg2, arg3);
  }

  /// where the subquery on [table] has a row. [callback] gets a new
  /// query on [table] and adds where conditions (and joins) to it.
  ///
  /// ```
  /// // WHERE EXISTS (SELECT 1 FROM "post" WHERE "post"."user_id" = "user"."id")
  /// List users = await User()
  ///     .whereExists('post', (QueryBuilder<Map<String, dynamic>> q) {
  ///       q.whereColumn('post.user_id', 'user.id');
  ///     })
  ///     .get();
  /// ```
  /// ponytail: the subquery has no global scopes and no soft deletes,
  /// add those conditions in [callback], eg. `q.whereNull('deleted_at')`.
  QueryBuilder<T> whereExists(
    String table,
    void Function(QueryBuilder<Map<String, dynamic>> query) callback,
  ) {
    return _exists('AND', table, callback, false);
  }

  /// or where the subquery has a row, see [whereExists]
  ///
  /// ```
  /// List users = await User()
  ///     .where('admin', true)
  ///     .orWhereExists('post', (QueryBuilder<Map<String, dynamic>> q) {
  ///       q.whereColumn('post.user_id', 'user.id');
  ///     })
  ///     .get();
  /// ```
  QueryBuilder<T> orWhereExists(
    String table,
    void Function(QueryBuilder<Map<String, dynamic>> query) callback,
  ) {
    return _exists('OR', table, callback, false);
  }

  /// where the subquery has no row, see [whereExists]
  ///
  /// ```
  /// List users = await User()
  ///     .whereNotExists('post', (QueryBuilder<Map<String, dynamic>> q) {
  ///       q.whereColumn('post.user_id', 'user.id');
  ///     })
  ///     .get();
  /// ```
  QueryBuilder<T> whereNotExists(
    String table,
    void Function(QueryBuilder<Map<String, dynamic>> query) callback,
  ) {
    return _exists('AND', table, callback, true);
  }

  /// or where the subquery has no row, see [whereExists]
  ///
  /// ```
  /// List users = await User()
  ///     .where('admin', true)
  ///     .orWhereNotExists('post', (QueryBuilder<Map<String, dynamic>> q) {
  ///       q.whereColumn('post.user_id', 'user.id');
  ///     })
  ///     .get();
  /// ```
  QueryBuilder<T> orWhereNotExists(
    String table,
    void Function(QueryBuilder<Map<String, dynamic>> query) callback,
  ) {
    return _exists('OR', table, callback, true);
  }

  /// where column matches the like pattern [value] (`%` is any text,
  /// `_` is one character). It does not care about case, unless
  /// [caseSensitive] is true:
  /// - postgres: `ILIKE`, or `LIKE` when case sensitive.
  /// - mysql: `LIKE`, it follows the column collation (the default ones
  ///   do not care about case), or `LIKE BINARY` when case sensitive.
  /// - sqlite: `LIKE` (does not care about case for ASCII letters only),
  ///   or `GLOB` when case sensitive (the pattern is changed to glob).
  ///
  /// ```
  /// List blogs = await Blog().whereLike('title', '%dart%').get();
  /// List blogs = await Blog()
  ///     .whereLike('title', 'Dart%', caseSensitive: true)
  ///     .get();
  /// ```
  QueryBuilder<T> whereLike(
    String column,
    String value, {
    bool caseSensitive = false,
  }) {
    return _like('AND', column, value, caseSensitive, false);
  }

  /// or where column matches the like pattern, see [whereLike]
  ///
  /// ```
  /// List blogs = await Blog()
  ///     .where('id', 1)
  ///     .orWhereLike('title', '%dart%')
  ///     .get();
  /// ```
  QueryBuilder<T> orWhereLike(
    String column,
    String value, {
    bool caseSensitive = false,
  }) {
    return _like('OR', column, value, caseSensitive, false);
  }

  /// where column does not match the like pattern, see [whereLike]
  ///
  /// ```
  /// List blogs = await Blog().whereNotLike('title', '%draft%').get();
  /// ```
  QueryBuilder<T> whereNotLike(
    String column,
    String value, {
    bool caseSensitive = false,
  }) {
    return _like('AND', column, value, caseSensitive, true);
  }

  /// or where column does not match the like pattern, see [whereLike]
  ///
  /// ```
  /// List blogs = await Blog()
  ///     .where('id', 1)
  ///     .orWhereNotLike('title', '%draft%')
  ///     .get();
  /// ```
  QueryBuilder<T> orWhereNotLike(
    String column,
    String value, {
    bool caseSensitive = false,
  }) {
    return _like('OR', column, value, caseSensitive, true);
  }

  /// where in condition. [values] is a list (or any other Iterable, like
  /// a Set), or a sub query that selects one column. an empty list match
  /// no rows.
  /// the sub query is built when it is added: a change to it after this
  /// call is not used. MySQL and MariaDB do not allow LIMIT in it.
  ///
  /// ```
  /// List blogs = await whereIn('id', [1, 2, 3]).get();
  /// // WHERE "id" IN (SELECT "blog_id" FROM "comment" WHERE ...)
  /// List blogs = await Blog()
  ///     .whereIn('id', QueryBuilder.table('comment').select('blog_id'))
  ///     .get();
  /// ```
  QueryBuilder<T> whereIn(String column, Object values) {
    return _whereIn('AND', column, values, false);
  }

  /// or where in condition, see [whereIn]. an empty list match no rows.
  ///
  /// ```
  /// List blogs = await where('id', 1).orWhereIn('id', [2, 3]).get();
  /// ```
  QueryBuilder<T> orWhereIn(String column, Object values) {
    return _whereIn('OR', column, values, false);
  }

  /// where not in condition, see [whereIn]. an empty list match all rows.
  ///
  /// ```
  /// List blogs = await whereNotIn('id', [1, 2, 3]).get();
  /// ```
  QueryBuilder<T> whereNotIn(String column, Object values) {
    return _whereIn('AND', column, values, true);
  }

  /// or where not in condition, see [whereIn]. an empty list match all
  /// rows.
  ///
  /// ```
  /// List blogs = await where('id', 1).orWhereNotIn('id', [2, 3]).get();
  /// ```
  QueryBuilder<T> orWhereNotIn(String column, Object values) {
    return _whereIn('OR', column, values, true);
  }

  /// where the date part of a date or datetime column matches [arg2]
  /// (or [arg3] with [arg2] as the operator). the value is a `DateTime`
  /// or a `yyyy-mm-dd` string.
  ///
  /// ```
  /// List blogs = await Blog().whereDate('created_at', '2024-05-01').get();
  /// List blogs = await Blog()
  ///     .whereDate('created_at', '>=', DateTime(2024, 5, 1))
  ///     .get();
  /// ```
  /// the column is read as it is stored. a `DateTime` value is read the
  /// same way the driver binds it in where(): in UTC on SQLite and
  /// Postgres (Dox stores dates in UTC there, and Postgres reads a
  /// `timestamptz` in the session time zone, UTC by default), and as the
  /// wall clock on MySQL and MariaDB. a Postgres connection with another
  /// session `timeZone` reads a `timestamptz` in that zone, so a
  /// `DateTime` value does not match there.
  QueryBuilder<T> whereDate(
    String column,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _datePart('AND', _DatePart.date, column, arg2, arg3);
  }

  /// or where the date part matches, see [whereDate]
  QueryBuilder<T> orWhereDate(
    String column,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _datePart('OR', _DatePart.date, column, arg2, arg3);
  }

  /// where the time part (`hh:mm:ss`) of a datetime column matches,
  /// see [whereDate]. the value is a `DateTime` or a `hh:mm:ss` string.
  ///
  /// ```
  /// List blogs = await Blog().whereTime('created_at', '>', '18:00:00').get();
  /// ```
  /// on Postgres a column with fractions of a second (eg. `10:00:00.5`)
  /// is not equal to `10:00:00`.
  QueryBuilder<T> whereTime(
    String column,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _datePart('AND', _DatePart.time, column, arg2, arg3);
  }

  /// or where the time part matches, see [whereTime]
  QueryBuilder<T> orWhereTime(
    String column,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _datePart('OR', _DatePart.time, column, arg2, arg3);
  }

  /// where the year of a date column matches, see [whereDate]. the value
  /// is an int, a number string or a `DateTime`.
  ///
  /// ```
  /// List blogs = await Blog().whereYear('created_at', 2024).get();
  /// ```
  QueryBuilder<T> whereYear(
    String column,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _datePart('AND', _DatePart.year, column, arg2, arg3);
  }

  /// or where the year matches, see [whereYear]
  QueryBuilder<T> orWhereYear(
    String column,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _datePart('OR', _DatePart.year, column, arg2, arg3);
  }

  /// where the month (1 to 12) of a date column matches, see [whereYear]
  ///
  /// ```
  /// List blogs = await Blog().whereMonth('created_at', 5).get();
  /// ```
  QueryBuilder<T> whereMonth(
    String column,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _datePart('AND', _DatePart.month, column, arg2, arg3);
  }

  /// or where the month matches, see [whereMonth]
  QueryBuilder<T> orWhereMonth(
    String column,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _datePart('OR', _DatePart.month, column, arg2, arg3);
  }

  /// where the day of the month (1 to 31) of a date column matches, see
  /// [whereYear]
  ///
  /// ```
  /// List blogs = await Blog().whereDay('created_at', 15).get();
  /// ```
  QueryBuilder<T> whereDay(
    String column,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _datePart('AND', _DatePart.day, column, arg2, arg3);
  }

  /// or where the day matches, see [whereDay]
  QueryBuilder<T> orWhereDay(
    String column,
    dynamic arg2, [
    dynamic arg3 = _missing,
  ]) {
    return _datePart('OR', _DatePart.day, column, arg2, arg3);
  }

  /// where the json column has [value]: an item of a json array, or the
  /// same json value. a list [value] must have all its items in the
  /// array. `column->key` reads a key inside the json, keys are letters,
  /// digits and `_`.
  ///
  /// ```
  /// List users = await User().whereJsonContains('tags', 'dart').get();
  /// List users = await User()
  ///     .whereJsonContains('options->languages', ['en', 'de'])
  ///     .get();
  /// ```
  /// - Postgres: `@>` on `jsonb`.
  /// - MySQL and MariaDB: `JSON_CONTAINS()`.
  /// - SQLite: `json_each()`. [value] must be a string, a number, a bool
  ///   or a list of them, else it throws an [ArgumentError]. SQLite
  ///   stores `true` as `1`, so `true`, `1` and `1.0` match each other.
  ///
  /// ponytail: whereJsonDoesntContain() on a row without the
  /// key differs per database: SQLite and MariaDB match the row, Postgres
  /// and MySQL do not (the check is NULL there).
  QueryBuilder<T> whereJsonContains(String column, Object? value) {
    return _jsonContains('AND', column, value, false);
  }

  /// or where the json column has [value], see [whereJsonContains]
  QueryBuilder<T> orWhereJsonContains(String column, Object? value) {
    return _jsonContains('OR', column, value, false);
  }

  /// where the json column does not have [value], see [whereJsonContains]
  ///
  /// ```
  /// List users = await User().whereJsonDoesntContain('tags', 'php').get();
  /// ```
  QueryBuilder<T> whereJsonDoesntContain(String column, Object? value) {
    return _jsonContains('AND', column, value, true);
  }

  /// or where the json column does not have [value], see
  /// [whereJsonContains]
  QueryBuilder<T> orWhereJsonDoesntContain(String column, Object? value) {
    return _jsonContains('OR', column, value, true);
  }

  /// where column is null
  ///
  /// ```
  /// List blogs = await whereNull('deleted_at').get();
  /// ```
  QueryBuilder<T> whereNull(String column) {
    return _rawQuery('AND', '${helper.wrap(column)} IS NULL');
  }

  /// or where column is null
  ///
  /// ```
  /// List blogs = await where('id', 1).orWhereNull('slug').get();
  /// ```
  QueryBuilder<T> orWhereNull(String column) {
    return _rawQuery('OR', '${helper.wrap(column)} IS NULL');
  }

  /// where column is not null
  ///
  /// ```
  /// List blogs = await whereNotNull('slug').get();
  /// ```
  QueryBuilder<T> whereNotNull(String column) {
    return _rawQuery('AND', '${helper.wrap(column)} IS NOT NULL');
  }

  /// or where column is not null
  ///
  /// ```
  /// List blogs = await where('id', 1).orWhereNotNull('slug').get();
  /// ```
  QueryBuilder<T> orWhereNotNull(String column) {
    return _rawQuery('OR', '${helper.wrap(column)} IS NOT NULL');
  }

  /// where raw condition, nothing is quoted. never put user input in
  /// [rawQuery]. pass user values in [params] as `@name`, they are bound
  /// safely.
  ///
  /// ```
  /// List blogs = await whereRaw('id = @id', {"id" : 1}).get();
  /// ```
  QueryBuilder<T> whereRaw(String rawQuery, [dynamic params]) {
    return _rawQuery('AND', rawQuery, params);
  }

  /// where raw condition, nothing is quoted. never put user input in
  /// [rawQuery]. pass user values in [params] as `@name`, they are bound
  /// safely.
  ///
  /// ```
  /// List blogs = await orWhereRaw('id = @id', {"id" : 1}).get();
  /// ```
  QueryBuilder<T> orWhereRaw(String rawQuery, [dynamic params]) {
    return _rawQuery('OR', rawQuery, params);
  }

  /// only rows where the distance of the pgvector [column] to [vector] is
  /// at most [max]. Postgres only. A row with a null vector never matches.
  ///
  /// ```
  /// List<Doc> similar = await Doc()
  ///     .whereVectorDistance('embedding', query, max: 0.4)
  ///     .orderByVectorDistance('embedding', query)
  ///     .limit(5)
  ///     .get();
  /// ```
  QueryBuilder<T> whereVectorDistance(
    String column,
    List<double> vector, {
    required double max,
    VectorDistance distance = VectorDistance.cosine,
  }) {
    var (String sql, String key, String value) = helper.vectorDistance(
      column,
      vector,
      distance,
    );
    String maxKey = helper.parseColumnKey('${column}_max');
    return _rawQuery('AND', '$sql <= $maxKey', <String, dynamic>{
      key: value,
      maxKey.substring(1): max,
    });
  }

  QueryBuilder<T> _whereIn(
    String type,
    String column,
    Object values,
    bool not,
  ) {
    if (values is QueryBuilder) {
      return _rawQuery(
        type,
        "${helper.wrap(column)} ${not ? 'NOT IN' : 'IN'} "
        "(${helper.subQuery(values)})",
      );
    }
    if (values is! Iterable) {
      throw ArgumentError.value(
        values,
        'values',
        'must be a List, another Iterable or a query',
      );
    }
    if (values is! List) values = values.toList();

    /// `in ()` is not valid sql, so an empty list becomes
    /// "no rows" for IN and "all rows" for NOT IN
    if (values.isEmpty) {
      return _rawQuery(type, not ? '1 = 1' : '1 = 0');
    }

    /// postgres: one array param, so every list size gives the same sql
    if (dbDriver.getName() == Driver.postgres && _sameType(values)) {
      String columnKey = helper.parseColumnKey(column);
      addSubstitutionValues(columnKey, values.toList());
      return _rawQuery(
        type,
        "${helper.wrap(column)} ${not ? '<> ALL' : '= ANY'}($columnKey)",
      );
    }
    List<String> keys = <String>[];
    for (dynamic value in values) {
      String columnKey = helper.parseColumnKey(column);
      keys.add(columnKey);
      addSubstitutionValues(columnKey, value);
    }
    String operator = not ? 'NOT IN' : 'IN';
    return _rawQuery(
      type,
      "${helper.wrap(column)} $operator (${keys.join(',')})",
    );
  }

  /// true when every value is an int, or every value is a String.
  /// postgres reads these as an array of the column type. other lists
  /// (mixed types, nulls) keep one param per value.
  static bool _sameType(List<dynamic> values) {
    return values.every(_isInt) || values.every(_isString);
  }

  static bool _isInt(dynamic value) => value is int;

  static bool _isString(dynamic value) => value is String;

  QueryBuilder<T> _query(
    String type,
    String column,
    dynamic arg2,
    dynamic arg3,
  ) {
    if (identical(arg2, _missing)) {
      throw ArgumentError.value(column, 'where', 'needs a value');
    }
    String condition = '=';
    dynamic value = arg2;
    if (!identical(arg3, _missing)) {
      condition = helper.operator(arg2);
      value = arg3;
    }

    /// `= null` never match in sql, use IS NULL
    if (value == null) {
      return _rawQuery(type, '${helper.wrap(column)} ${_nullCheck(condition)}');
    }
    String columnKey = helper.parseColumnKey(column);
    String left = helper.wrap(column);
    String right = columnKey;
    if ((value is bool || value is num) && column.contains('->')) {
      switch (dbDriver.getName()) {
        /// `->>` gives text, so a number or a bool is compared as jsonb:
        /// `10` > `9`, and `true` matches the json `true`
        case Driver.postgres when !condition.toLowerCase().contains('like'):
          left = left.replaceFirst('->>', '->');
          right = 'CAST($columnKey AS jsonb)';
          value = jsonEncode(value);

        /// json_unquote() gives a json `true` as the text `true`
        case Driver.mysql when value is bool:
          value = value ? 'true' : 'false';
        default:
          break;
      }
    }
    addSubstitutionValues(columnKey, value);
    bool first = _wheres == null;
    _rawQuery(type, "$left $condition $right");

    /// the first where is a plain `column = value`: first() can then use
    /// the sql that find() keeps, see getFirst()
    if (first && condition == '=' && !column.contains('->')) {
      QueryState<T> state = $state;
      state.firstWhere = state.wheres!.first;
      state.firstWhereColumn = column;
      state.firstWhereKey = columnKey.substring(1);
    }
    return queryBuilder;
  }

  /// `IS NULL` for `=` and `IS NOT NULL` for `!=` and `<>`
  static String _nullCheck(String operator) {
    switch (operator) {
      case '=':
        return 'IS NULL';
      case '!=':
      case '<>':
        return 'IS NOT NULL';
    }
    throw ArgumentError.value(
      operator,
      'operator',
      'can not compare with null, use =, != or <>',
    );
  }

  QueryBuilder<T> _group(
    String type,
    String prefix,
    void Function(QueryBuilder<T> query) callback,
  ) {
    int from = whereCount;
    callback(queryBuilder);
    _wrapFrom(from, type, prefix);
    return queryBuilder;
  }

  QueryBuilder<T> _between(
    String type,
    String column,
    List<dynamic> values,
    bool not,
  ) {
    if (values.length != 2 || values[0] == null || values[1] == null) {
      throw ArgumentError.value(
        values,
        'values',
        'needs two values that are not null',
      );
    }
    String fromKey = helper.parseColumnKey(column);
    addSubstitutionValues(fromKey, values[0]);
    String toKey = helper.parseColumnKey(column);
    addSubstitutionValues(toKey, values[1]);
    String operator = not ? 'NOT BETWEEN' : 'BETWEEN';
    return _rawQuery(
      type,
      '${helper.wrap(column)} $operator $fromKey AND $toKey',
    );
  }

  QueryBuilder<T> _column(
    String type,
    String first,
    String arg2,
    String? arg3,
  ) {
    String operator = arg3 == null ? '=' : helper.operator(arg2);
    String second = arg3 ?? arg2;
    return _rawQuery(
      type,
      '${helper.wrap(first)} $operator ${helper.wrap(second)}',
    );
  }

  QueryBuilder<T> _exists(
    String type,
    String table,
    void Function(QueryBuilder<Map<String, dynamic>> query) callback,
    bool not,
  ) {
    QueryBuilder<Map<String, dynamic>> q = QueryBuilder.table(table);
    q.connection = connection;

    /// the prefix of this query goes first, so a subquery in a subquery
    /// has its own keys too. the count keeps the sql the same each time.
    q.helper.keyPrefix = '${helper.keyPrefix}dox_ex${_subqueryCount++}_';
    callback(q);
    String sql =
        'SELECT 1 FROM ${q.helper.wrap(q.tableName)}'
        '${q.helper.getCommonQuery(isCountQuery: true)}';
    q.helper.valuesOf(sql).forEach(addSubstitutionValues);
    return _rawQuery(type, "${not ? 'NOT EXISTS' : 'EXISTS'} ($sql)");
  }

  QueryBuilder<T> _like(
    String type,
    String column,
    String value,
    bool caseSensitive,
    bool not,
  ) {
    String operator = 'LIKE';
    dynamic param = value;
    Driver driver = dbDriver.getName();
    if (driver == Driver.postgres && !caseSensitive) {
      operator = 'ILIKE';
    } else if (driver == Driver.mysql && caseSensitive) {
      operator = 'LIKE BINARY';
    } else if (driver == Driver.sqlite && caseSensitive) {
      operator = 'GLOB';
      param = _likeToGlob(value);
    }
    String columnKey = helper.parseColumnKey(column);
    addSubstitutionValues(columnKey, param);
    return _rawQuery(
      type,
      "${helper.wrap(column)} ${not ? 'NOT ' : ''}$operator $columnKey",
    );
  }

  /// a like pattern as a sqlite glob pattern: the glob characters
  /// `*`, `?` and `[` are made plain, then `%` is `*` and `_` is `?`
  static String _likeToGlob(String value) {
    StringBuffer out = StringBuffer();
    for (int i = 0; i < value.length; i++) {
      String char = value[i];
      switch (char) {
        case '*':
        case '?':
        case '[':
          out.write('[$char]');
        case '%':
          out.write('*');
        case '_':
          out.write('?');
        default:
          out.write(char);
      }
    }
    return out.toString();
  }

  QueryBuilder<T> _datePart(
    String type,
    _DatePart part,
    String column,
    dynamic arg2,
    dynamic arg3,
  ) {
    String operator = '=';
    dynamic value = arg2;
    if (!identical(arg3, _missing)) {
      operator = helper.operator(arg2);
      value = arg3;
    }
    if (value == null) {
      throw ArgumentError.value(value, column, 'needs a value');
    }
    String col = helper.wrap(column);
    String key = helper.parseColumnKey(column);
    Driver driver = dbDriver.getName();

    /// the SQLite and Postgres drivers bind a DateTime in UTC, so its
    /// parts are taken in UTC too. MySQL binds the wall clock as it is.
    if (value is DateTime && driver != Driver.mysql) value = value.toUtc();
    String left;
    String right = key;
    switch (part) {
      case _DatePart.date:
      case _DatePart.time:
        bool date = part == _DatePart.date;
        if (value is DateTime) value = date ? _ymd(value) : _hms(value);
        String sqlType = date ? 'date' : 'time';

        /// both sides go through the same function, so `2024-5-1` or
        /// `9:00` match too
        switch (driver) {
          case Driver.postgres:
            left = 'CAST($col AS $sqlType)';
            right = 'CAST($key AS $sqlType)';

          /// MySQL 8.4 reads a bound `03:00:00` in
          /// `CAST(? AS time)` as a date, so the value is not cast
          case Driver.mysql:
            left = '${sqlType.toUpperCase()}($col)';
          case Driver.sqlite:
            left = '$sqlType($col)';
            right = '$sqlType($key)';
        }
      case _DatePart.year:
      case _DatePart.month:
      case _DatePart.day:
        if (value is DateTime) {
          value = part == _DatePart.year
              ? value.year
              : part == _DatePart.month
              ? value.month
              : value.day;
        }
        if (value is! int) value = int.parse('$value');
        String name = part.name;
        switch (driver) {
          case Driver.postgres:
            left = 'CAST(EXTRACT($name FROM $col) AS integer)';
          case Driver.mysql:
            left = '${name.toUpperCase()}($col)';
          case Driver.sqlite:
            String format = const <_DatePart, String>{
              _DatePart.year: '%Y',
              _DatePart.month: '%m',
              _DatePart.day: '%d',
            }[part]!;
            left = "CAST(strftime('$format', $col) AS INTEGER)";
        }
    }
    addSubstitutionValues(key, value);
    return _rawQuery(type, '$left $operator $right');
  }

  /// `yyyy-mm-dd` of [d]
  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

  /// `hh:mm:ss` of [d]
  static String _hms(DateTime d) =>
      '${_two(d.hour)}:${_two(d.minute)}:${_two(d.second)}';

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// a json path key: letters, digits and `_` only, so it is safe in sql
  static final RegExp _jsonKey = RegExp(r'^\w+$');

  QueryBuilder<T> _jsonContains(
    String type,
    String column,
    Object? value,
    bool not,
  ) {
    List<String> parts = column.split('->');
    List<String> keys = parts.sublist(1);
    for (String k in keys) {
      if (!_jsonKey.hasMatch(k)) {
        throw ArgumentError.value(column, 'column', 'has a bad json key: $k');
      }
    }
    String col = helper.wrap(parts.first);
    String path = '\$${keys.map(_jsonPathKey).join()}';
    String sql;
    switch (dbDriver.getName()) {
      case Driver.postgres:
        String key = helper.parseColumnKey(parts.first);
        addSubstitutionValues(key, jsonEncode(value));
        String arrows = keys.map(_pgArrow).join();
        sql = '(CAST($col AS jsonb)$arrows) @> CAST($key AS jsonb)';
      case Driver.mysql:
        String key = helper.parseColumnKey(parts.first);
        addSubstitutionValues(key, jsonEncode(value));
        sql = keys.isEmpty
            ? 'JSON_CONTAINS($col, $key)'
            : "JSON_CONTAINS($col, $key, '$path')";
      case Driver.sqlite:

        /// ponytail: scalars and lists of scalars only. json_each() gives
        /// the items of an array, or the value itself.
        List<Object?> items = value is List ? value : <Object?>[value];
        List<String> checks = <String>[];
        for (Object? item in items) {
          if (item is! String && item is! num && item is! bool) {
            throw ArgumentError.value(
              value,
              'value',
              'on SQLite must be a string, a number, a bool or a list of them',
            );
          }
          String key = helper.parseColumnKey(parts.first);
          addSubstitutionValues(key, item);
          checks.add(
            "EXISTS (SELECT 1 FROM json_each($col, '$path') "
            'WHERE json_each.value = $key)',
          );
        }
        sql = checks.isEmpty ? '1 = 1' : '(${checks.join(' AND ')})';
    }
    return _rawQuery(type, not ? 'NOT $sql' : sql);
  }

  static String _jsonPathKey(String key) => '."$key"';

  static String _pgArrow(String key) => "->'$key'";

  QueryBuilder<T> _rawQuery(String type, String rawQuery, [dynamic params]) {
    List<String>? wheres = _wheres;
    if (wheres == null) {
      _wheres = <String>[rawQuery];
    } else {
      wheres.add("$type $rawQuery");
    }
    if (params is Map<String, dynamic>) {
      params.forEach((String key, dynamic value) {
        addSubstitutionValues(key, value);
      });
    }
    return queryBuilder;
  }
}

/// the part of a date that whereDate() and the others compare
enum _DatePart { date, time, year, month, day }
