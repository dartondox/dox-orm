import 'dart:convert';

import 'package:dox_orm/dox_orm.dart';
import 'package:test/test.dart';

import 'connection.dart';
import 'models/doc/doc.model.dart';

const List<double> _query = <double>[1, 0, 0];

Future<Doc> _doc(String title, List<double>? embedding) async {
  Doc doc = Doc()
    ..title = title
    ..embedding = embedding;
  await doc.save();
  return doc;
}

List<String?> _titles(List<Doc> docs) => <String?>[
  for (Doc doc in docs) doc.title,
];

void main() async {
  await initQueryBuilder();
  bool postgres = SqlQueryBuilder().dbDriver.getName() == Driver.postgres;

  test('VectorCast reads text and lists', () {
    expect(const VectorCast().get(null), isNull);
    expect(const VectorCast().get('[1,2.5]'), <double>[1, 2.5]);
    expect(const VectorCast().get(<dynamic>[1, 2.5]), <double>[1, 2.5]);
  });

  test('schema sql', () {
    Table table = Table('docs')
      ..vector('embedding', 3)
      ..vectorIndex('embedding', distance: VectorDistance.l2);
    expect(table.toSql(const PostgresGrammar()), <String>[
      'ALTER TABLE "docs" ADD COLUMN "embedding" vector(3) NOT NULL',
      'CREATE INDEX "docs_embedding_index" ON "docs" '
          'USING hnsw ("embedding" vector_l2_ops)',
    ]);
    for (SchemaGrammar grammar in const <SchemaGrammar>[
      MysqlGrammar(),
      SqliteGrammar(),
    ]) {
      expect(() => table.toSql(grammar), throwsUnsupportedError);
      expect(
        () => (Table('docs')..vectorIndex('embedding')).toSql(grammar),
        throwsUnsupportedError,
      );
    }
  });

  if (!postgres) {
    test('only Postgres has vectors', () {
      expect(() => Schema().ensureVectorExtension(), throwsUnsupportedError);
      expect(
        () => Doc().orderByVectorDistance('embedding', _query),
        throwsUnsupportedError,
      );
    });
    return;
  }

  /// CI has pgvector (ci/start-services.sh), a plain local Postgres not
  bool installed = (await QueryBuilder.query(
    "SELECT 1 FROM pg_available_extensions WHERE name = 'vector'",
  )).isNotEmpty;

  group('pgvector |', () {
    setUp(() async {
      await Schema().ensureVectorExtension();
      await Schema().dropIfExists('vector_docs');
      await Schema().create('vector_docs', (Table table) {
        table.id();
        table.string('title').nullable();
        table.vector('embedding', 3).nullable();
        table.vectorIndex('embedding');
      });
      await _doc('far', <double>[-1, 0, 0]);
      await _doc('near', <double>[5, 1, 0]);
      await _doc('none', null);
      await _doc('same', <double>[2, 0, 0]);
      await _doc('side', <double>[0, 1, 0]);
    });

    tearDown(() => Schema().dropIfExists('vector_docs'));

    test('save, read and update', () async {
      Doc doc = await _doc('new', <double>[0.5, -2, 3]);
      Doc? found = await Doc().find(doc.id);
      expect(found?.embedding, <double>[0.5, -2, 3]);
      expect(jsonEncode(found), contains('"embedding":[0.5,-2.0,3.0]'));
      expect(found!.isDirty(), false);

      found.embedding = <double>[1, 2, 3];
      await found.save();
      expect((await Doc().find(doc.id))?.embedding, <double>[1, 2, 3]);

      List<int> ids = <int>[
        for (Map<String, dynamic> row in await QueryBuilder.table(
          'vector_docs',
        ).where('title', 'new').get())
          row['id'] as int,
      ];
      expect(ids, <int?>[doc.id]);
    });

    test('save() sends the vector only when it changed', () async {
      Doc doc = await _doc('new', <double>[0.1, 0.2, 0.3]);
      Doc found = (await Doc().find(doc.id))!;
      List<String> queries = <String>[];
      void listener(QueryEvent event) => queries.add(event.sql);
      SqlQueryBuilder().listen(listener);
      addTearDown(() => SqlQueryBuilder().removeListener(listener));

      found.title = 'renamed';
      await found.save();
      expect(queries.single, isNot(contains('embedding')));

      /// the same 32 bit values, given as 64 bit doubles
      Doc again = (await Doc().find(doc.id))!
        ..embedding = <double>[0.1, 0.2, 0.3];
      expect(again.isDirty('embedding'), false);
      again.embedding = <double>[0.1, 0.2, 0.4];
      expect(again.isDirty('embedding'), true);

      /// after a save, the saved value is the list of the model
      again.embedding = (await Doc().find(doc.id))!.embedding!..[0] = 0.7;
      await again.save();
      again.embedding = <double>[0.7, 0.2, 0.3];
      expect(again.isDirty('embedding'), false);
      again.embedding = <double>[0.7, 0.2, 0.9];
      expect(again.isDirty('embedding'), true);
    });

    test('a vector of the wrong size fails', () {
      expect(_doc('bad', <double>[1]), throwsA(isA<PgServerException>()));
    });

    test('a change of one item is dirty', () async {
      Doc doc = (await Doc().where('title', 'near').getFirst())!;
      doc.embedding![0] = 9;
      await doc.save();
      expect((await Doc().find(doc.id))?.embedding, <double>[9, 1, 0]);
    });

    test('nearest rows first, a null vector last', () async {
      expect(
        _titles(await Doc().orderByVectorDistance('embedding', _query).get()),
        <String>['same', 'near', 'side', 'far', 'none'],
      );
      expect(
        _titles(
          await Doc()
              .orderByVectorDistance(
                'vector_docs.embedding',
                _query,
                distance: VectorDistance.l2,
              )
              .limit(2)
              .get(),
        ),
        <String>['same', 'side'],
      );
      expect(
        (await Doc()
                .orderByVectorDistance(
                  'embedding',
                  _query,
                  distance: VectorDistance.innerProduct,
                )
                .getFirst())
            ?.title,
        'near',
      );
    });

    test('max distance, with the distance in the row', () async {
      List<Doc> docs = await Doc()
          .where('title', '!=', 'other')
          .selectVectorDistance('embedding', _query)
          .whereVectorDistance('embedding', _query, max: 0.5)
          .orderByVectorDistance('embedding', _query)
          .limit(5)
          .get();
      expect(_titles(docs), <String>['same', 'near']);
      expect(docs.first.embedding, <double>[2, 0, 0]);
      expect(docs.first.originalMap['distance'], closeTo(0, 1e-6));
      expect(docs.last.originalMap['distance'], closeTo(0.0194, 1e-4));
    });

    test('count, paginate, chunk, distinct, reorder and sub query', () async {
      QueryBuilder<Doc> similar() => Doc()
          .selectVectorDistance('embedding', _query)
          .whereNotNull('embedding')
          .orderByVectorDistance('embedding', _query);
      QueryBuilder<Doc> query = similar();
      expect(await query.count(), 4);
      expect((await query.get()).length, 4);
      expect(await query.count(), 4);
      expect(await similar().hasRows(), true);

      Pagination<Doc> page = await similar().paginate(
        currentPage: 2,
        perPage: 3,
      );
      expect(page.total, 4);
      expect(_titles(page.data), <String>['far']);

      /// an index gives only the nearest rows: they would skip rows
      expect(similar().chunk(3, (List<Doc> docs) => true), throwsStateError);
      expect(similar().lazy().toList(), throwsStateError);
      expect((await similar().reorder().lazy(chunkSize: 3).toList()).length, 4);
      expect(
        (await Doc()
                .select('title')
                .selectVectorDistance('embedding', _query)
                .distinct()
                .orderBy('distance')
                .limit(2)
                .get())
            .map((Doc doc) => doc.title),
        <String>['same', 'near'],
      );

      expect(_titles(await similar().reorder('title').get()), <String>[
        'far',
        'near',
        'same',
        'side',
      ]);
      List<Map<String, dynamic>> rows = await QueryBuilder.table('s')
          .fromSub(similar().limit(2), 's')
          .where('title', 'near')
          .get();
      expect(rows.length, 1);
      expect(await similar().limit(1).delete(), 1);
      expect(await Doc().where('title', 'same').count(), 0);
    });

    test('one query object, used again after get()', () async {
      QueryBuilder<Doc> similar = Doc()
          .orderByVectorDistance('embedding', _query)
          .limit(2);
      expect((await similar.get()).length, 2);
      expect((await similar.all()).length, 5);
      expect((await similar.get()).length, 2);

      QueryBuilder<Map<String, dynamic>> near() =>
          QueryBuilder.table('vector_docs')
              .selectVectorDistance('embedding', _query)
              .where('title', 'near');
      QueryBuilder<Map<String, dynamic>> query = near();
      await query.get();
      expect(await query.pluck('title'), <String>['near']);
      await query.get();
      await query.update(<String, dynamic>{'title': 'near'});
      query = near();
      await query.get();
      expect(await query.delete(), 1);
    });

    test('the index is used', () async {
      String plan = await SqlQueryBuilder().dbDriver.transaction(() async {
        await QueryBuilder.query('SET LOCAL enable_seqscan = off');
        return jsonEncode(
          await QueryBuilder.query(
            'EXPLAIN ${Doc().orderByVectorDistance('embedding', _query).limit(2).toRawSql()}',
          ),
        );
      });
      expect(plan, contains('vector_docs_embedding_index'));
    });
  }, skip: installed ? false : 'the server has no pgvector');
}
