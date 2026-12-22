import 'package:dox_orm/dox_orm.dart';
import 'package:test/test.dart';

import 'connection.dart';

/// one query object, used again after get(). Postgres takes only the
/// values that the sql uses.
void main() async {
  await initQueryBuilder();

  setUp(() async {
    await Schema().dropIfExists('reuse_rows');
    await Schema().create('reuse_rows', (Table table) {
      table.id();
      table.integer('views');
    });
    for (int views in <int>[1, 2, 3]) {
      await QueryBuilder.table('reuse_rows')
          .insert(<String, dynamic>{'views': views});
    }
  });

  tearDown(() => Schema().dropIfExists('reuse_rows'));

  test('all() after get() with limit() and offset()', () async {
    QueryBuilder<Map<String, dynamic>> query = QueryBuilder.table('reuse_rows')
        .orderBy('id')
        .limit(1)
        .offset(1);
    expect((await query.get()).length, 1);
    expect((await query.all()).length, 3);
    expect((await query.get()).single['views'], 2);
  });

  test('a where that uses the value name of selectRaw()', () async {
    QueryBuilder<Map<String, dynamic>> query = QueryBuilder.table('reuse_rows')
        .selectRaw('views * @rate as score', <String, dynamic>{'rate': 2});
    await query.get();
    query.whereRaw('NOT (views <= @rate)', <String, dynamic>{'rate': 2});
    expect(await query.pluck('views'), <int>[3]);
    expect(await query.delete(), 1);
    expect(await QueryBuilder.table('reuse_rows').count(), 2);
  });

  test('a write that throws before its sql leaves no values', () async {
    QueryBuilder<Map<String, dynamic>> query = QueryBuilder.table('reuse_rows')
        .where('views', '>', 1);
    await expectLater(
      () => query.increment('views', 1, <String, dynamic>{'a->b': 1}),
      throwsArgumentError,
    );
    expect(await query.count(), 2);
  });

  test('pluck(), update() and delete() after selectRaw() values', () async {
    QueryBuilder<Map<String, dynamic>> second() =>
        QueryBuilder.table('reuse_rows')
            .selectRaw('views * @rate as score', <String, dynamic>{'rate': 2})
            .where('views', 2);
    QueryBuilder<Map<String, dynamic>> query = second();
    await query.get();
    expect(await query.pluck('views'), <int>[2]);

    query = second();
    await query.get();
    await query.update(<String, dynamic>{'views': 2});
    expect((await query.get()).single['score'], 4);
    await query.update(<String, dynamic>{'views': 2});
    await query.increment('views', 0);
    expect(await query.count(), 1);

    query = second();
    await query.get();
    expect(await query.delete(), 1);
    expect(await QueryBuilder.table('reuse_rows').count(), 2);
  });

  /// the count, or a new select part, may not take the value from the
  /// where. On MySQL a lost value gives no error, only wrong rows.
  test('count() and select() keep a value that the where uses', () async {
    Map<String, dynamic> two = <String, dynamic>{'x': 2};
    Future<QueryBuilder<Map<String, dynamic>>> shared() async {
      QueryBuilder<Map<String, dynamic>> query = QueryBuilder.table(
        'reuse_rows',
      ).selectRaw('views * @x as s', two);
      await query.get();
      return query.whereRaw('NOT (views <= @x)', two);
    }

    QueryBuilder<Map<String, dynamic>> query = await shared();
    expect(await query.count(), 1);
    expect(await query.hasRows(), true);
    expect(await query.sum('views'), 3);
    expect((await query.paginate(currentPage: 1, perPage: 5)).total, 1);
    expect((await query.get()).single['s'], 6);

    query = (await shared()).select('views');
    expect((await query.get()).single['views'], 3);
    query = (await shared()).selectRaw('views as v');
    expect((await query.get()).single['v'], 3);
    expect(await query.count(), 1);
    query.selectRaw('views + @x as v', two);
    expect((await query.get()).single['v'], 5);
    expect(await query.delete(), 1);
    expect(await QueryBuilder.table('reuse_rows').count(), 2);
  });

  test('a selectRaw() that comes after the where', () async {
    QueryBuilder<Map<String, dynamic>> query = QueryBuilder.table('reuse_rows')
        .selectRaw('views * @x as s', <String, dynamic>{'x': 1});
    await query.get();
    query.whereRaw('NOT (views <= @y)', <String, dynamic>{'y': 2}).selectRaw(
      'views * @y as z',
      <String, dynamic>{'y': 2},
    );
    expect((await query.get()).single['z'], 6);
    query.select('views');
    expect(await query.delete(), 1);
    expect(await QueryBuilder.table('reuse_rows').count(), 2);
  });

  test('strings with a quote in them before a value', () async {
    bool postgres = SqlQueryBuilder().dbDriver.getName() == Driver.postgres;
    if (!postgres) return;
    for (String sql in <String>[
      r"E'it\'s' || CAST(@x AS text) as s",
      r"$$it's$$ || CAST(@x AS text) as s",
      r"$t$it's$t$ || CAST(@x AS text) as s",
    ]) {
      QueryBuilder<Map<String, dynamic>> query() =>
          QueryBuilder.table('reuse_rows')
              .selectRaw(sql, <String, dynamic>{'x': 'a'})
              .where('views', 1);
      expect((await query().get()).single['s'], "it'sa");
      List<Map<String, dynamic>> rows = await QueryBuilder.table('t')
          .fromSub(query(), 't')
          .get();
      expect(rows.single['s'], "it'sa");
    }
  });
}
