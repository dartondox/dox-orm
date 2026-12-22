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
}
