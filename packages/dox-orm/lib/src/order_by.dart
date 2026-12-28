import 'drivers/db_driver.dart';
import 'embed.dart';
import 'query_builder.dart';
import 'shared_mixin.dart';
import 'types/vector_distance.dart';

/// the orderBy() columns of [qb] as (column, desc), or null when it has
/// an orderByRaw() or inRandomOrder(). cursorPaginate() uses it. it is a
/// function, not a query method, so it can not clash with a model field.
List<(String, bool)>? orderColumnsOf(QueryBuilder<dynamic> qb) {
  return qb._rawOrder ? null : (qb._orderColumns ?? const <(String, bool)>[]);
}

/// sets the order of [qb] to [columns], (column, desc), in place of the
/// order it had
void setOrderOf(QueryBuilder<dynamic> qb, List<(String, bool)> columns) {
  dropOrderValues(qb);
  qb._orderValues = null;
  qb._orderBy = null;
  qb._orderColumns = null;
  for ((String, bool) c in columns) {
    qb.orderBy(c.$1, c.$2 ? 'desc' : 'asc');
  }
}

/// removes the orderByVectorDistance() values of [qb] from its values.
/// count() and the other queries with no order call it, so Postgres does
/// not get values that the sql does not use.
void dropOrderValues(QueryBuilder<dynamic> qb) {
  qb._orderValues?.keys.forEach(qb.substitutionValues.remove);
}

/// true when [qb] has an orderByVectorDistance()
bool hasVectorOrder(QueryBuilder<dynamic> qb) => qb._orderValues != null;

mixin OrderBy<T> implements SharedMixin<T> {
  /// made on the first orderBy(), most rows never need it
  List<String>? get _orderBy => $stateOrNull?.orderBy;
  set _orderBy(List<String>? value) => $state.orderBy = value;

  /// the orderBy() columns as (column, desc), for cursorPaginate()
  List<(String, bool)>? get _orderColumns => $stateOrNull?.orderColumns;
  set _orderColumns(List<(String, bool)>? value) => $state.orderColumns = value;

  /// true after orderByRaw()
  bool get _rawOrder => $stateOrNull?.rawOrder ?? false;
  set _rawOrder(bool value) => $state.rawOrder = value;

  /// the values of orderByVectorDistance(). they are added when the order
  /// part is used, see [dropOrderValues].
  Map<String, dynamic>? get _orderValues => $stateOrNull?.orderValues;
  set _orderValues(Map<String, dynamic>? value) => $state.orderValues = value;

  String getOrderByQuery() {
    List<String>? orderBy = _orderBy;
    if (orderBy != null) {
      Map<String, dynamic>? values = _orderValues;
      if (values != null) substitutionValues.addAll(values);
      return " ORDER BY ${orderBy.join(',')}";
    }
    return "";
  }

  /// order by query
  ///
  /// ```
  /// List blogs = await Blog().orderBy('id').get()
  /// List blogs = await Blog().orderBy('id', 'desc').get()
  /// ```
  QueryBuilder<T> orderBy(dynamic column, [dynamic type]) {
    /// only allow asc or desc, to block sql injection from user input
    if (type != null &&
        !<String>['asc', 'desc'].contains(type.toString().toLowerCase())) {
      throw ArgumentError.value(type, 'type', 'must be asc or desc');
    }
    String name = helper.wrap(column.toString());
    (_orderBy ??= <String>[]).add(type == null ? name : '$name $type');
    (_orderColumns ??= <(String, bool)>[]).add((
      column.toString(),
      type.toString().toLowerCase() == 'desc',
    ));
    return queryBuilder;
  }

  /// order by [column] desc, the same as `orderBy(column, 'desc')`
  ///
  /// ```
  /// List blogs = await Blog().orderByDesc('id').get()
  /// ```
  QueryBuilder<T> orderByDesc(String column) {
    return orderBy(column, 'desc');
  }

  /// remove the order of this query (orderBy(), orderByRaw(), latest()
  /// and the others). with a [column] it then orders by it, like
  /// orderBy().
  ///
  /// ```
  /// List blogs = await Blog().latest().reorder().get()
  /// List blogs = await Blog().latest().reorder('title').get()
  /// List blogs = await Blog().latest().reorder('title', 'desc').get()
  /// ```
  QueryBuilder<T> reorder([String? column, String? type]) {
    if (_orderValues != null) {
      dropOrderValues(queryBuilder);
      _orderValues = null;
    }
    _orderBy = null;
    _orderColumns = null;
    _rawOrder = false;
    if (column != null) orderBy(column, type);
    return queryBuilder;
  }

  /// order by raw query, nothing is quoted. never put user input in it.
  ///
  /// ```
  /// List blogs = await Blog().orderByRaw('count(*) desc').get()
  /// ```
  QueryBuilder<T> orderByRaw(String query) {
    (_orderBy ??= <String>[]).add(query);
    _rawOrder = true;
    return queryBuilder;
  }

  /// the most similar rows first: order by the distance of the pgvector
  /// [column] to [vector]. Postgres only. Rows with a null vector come
  /// last, or are left out when Postgres uses the index. Add a limit(): an index (`table.vectorIndex()`) is used only
  /// with a limit, and only when it has the same [distance].
  ///
  /// An HNSW index is approximate. With a big limit() or offset(), or with
  /// where conditions, it can give fewer rows than match. Then raise
  /// `hnsw.max_scan_tuples` and `hnsw.scan_mem_multiplier` in Postgres.
  /// With pgvector 0.8, also set `hnsw.iterative_scan` to
  /// `strict_order`. The same is true for a high page of paginate().
  /// chunk() and lazy() throw a [StateError]: they would stop at the first
  /// short page and skip rows.
  ///
  /// With distinct(), add selectVectorDistance() and use
  /// `orderBy('distance')` in place of this method.
  ///
  /// ```
  /// List<Doc> similar = await Doc()
  ///     .orderByVectorDistance('embedding', queryEmbedding)
  ///     .limit(5)
  ///     .get();
  /// ```
  QueryBuilder<T> orderByVectorDistance(
    String column,
    List<double> vector, {
    VectorDistance distance = VectorDistance.cosine,
  }) {
    var (String sql, String key, String value) = helper.vectorDistance(
      column,
      vector,
      distance,
    );
    (_orderValues ??= <String, dynamic>{})[key] = value;
    return orderByRaw(sql);
  }

  /// For the generated `search()` of a model with an `@Embed()` field: the
  /// rows whose vector [column] is nearest to the meaning of [text] first. A
  /// row with no vector yet is left out. The text gets its vector when the
  /// query runs.
  QueryBuilder<T> $search(String column, String text) {
    String name = queryBuilder.hasUnion
        ? column
        : '${tableAlias ?? tableName}.$column';
    var (String sql, String key, _) = helper.vectorDistance(
      name,
      const <double>[],
      VectorDistance.cosine,
    );
    SearchText value = SearchText(text);

    /// one bracket around the conditions so far, so an OR in them can not
    /// skip this one
    queryBuilder.groupWheres(0);
    queryBuilder.whereNotNull(name);
    (_orderValues ??= <String, dynamic>{})[key] = value;
    $state.hasSearch = true;
    return orderByRaw(sql);
  }

  /// newest first: order by [column] desc, `created_at` by default
  ///
  /// ```
  /// Blog? blog = await Blog().latest().getFirst();
  /// List<Blog> blogs = await Blog().latest('updated_at').get();
  /// ```
  QueryBuilder<T> latest([String column = 'created_at']) {
    return orderBy(column, 'desc');
  }

  /// oldest first: order by [column] asc, `created_at` by default
  ///
  /// ```
  /// Blog? blog = await Blog().oldest().getFirst();
  /// ```
  QueryBuilder<T> oldest([String column = 'created_at']) {
    return orderBy(column, 'asc');
  }

  /// random order, `RANDOM()` on postgres and sqlite, `RAND()` on mysql
  ///
  /// ```
  /// Blog? blog = await Blog().inRandomOrder().getFirst();
  /// ```
  /// ponytail: it sorts the whole table, slow on big tables
  QueryBuilder<T> inRandomOrder() {
    return orderByRaw(
      dbDriver.getName() == Driver.mysql ? 'RAND()' : 'RANDOM()',
    );
  }
}
