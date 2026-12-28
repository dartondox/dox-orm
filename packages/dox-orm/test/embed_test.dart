import 'dart:async';

import 'package:dox_orm/dox_orm.dart';
import 'package:test/test.dart';

import 'connection.dart';
import 'models/article/article.model.dart';

/// one item for each of three topics, so the nearest text is known
class FakeEmbedder implements Embedder {
  final List<List<String>> calls = <List<String>>[];

  /// the next call fails with it
  Object? error;

  /// a call waits for it before it answers
  Completer<void>? gate;

  @override
  Future<List<List<double>>> embed(List<String> texts) async {
    calls.add(texts);
    await gate?.future;
    Object? fail = error;
    if (fail != null) throw fail;
    return <List<double>>[for (String text in texts) vectorOf(text)];
  }

  static List<double> vectorOf(String text) => <double>[
    for (String topic in const <String>['food', 'car', 'sea'])
      0.1 + topic.allMatches(text).length,
  ];
}

Future<Article> _article(String title, String? body) async {
  Article article = Article()
    ..title = title
    ..body = body;
  await article.save();
  return article;
}

Future<List<double>?> _vectorOf(Article article) async {
  List<Map<String, dynamic>> rows = await QueryBuilder.table('embed_articles')
      .where('id', article.id)
      .get();
  return const VectorCast().get(rows.single['body_vector']);
}

Matcher _isVectorOf(String text) => pairwiseCompare<double, double>(
  FakeEmbedder.vectorOf(text),
  (double a, double b) => (a - b).abs() < 1e-5,
  'the vector of "$text"',
);

List<String?> _titles(List<Article> articles) => <String?>[
  for (Article article in articles) article.title,
];

void main() async {
  await initQueryBuilder();
  SqlQueryBuilder sql = SqlQueryBuilder();
  bool postgres = sql.dbDriver.getName() == Driver.postgres;
  late FakeEmbedder embedder;

  setUp(() {
    embedder = FakeEmbedder();
    sql.embed = EmbedConfig(embedder: embedder);
  });

  test('schema sql', () {
    expect(
      (Table('posts')..embedding('v', 3)).toSql(const PostgresGrammar()),
      <String>[
        'ALTER TABLE "posts" ADD COLUMN "v" vector(3)',
        'CREATE INDEX "posts_v_index" ON "posts" '
            'USING hnsw ("v" vector_cosine_ops)',
      ],
    );
    expect(
      (Table('posts')..embedding('v', 3072)).toSql(const PostgresGrammar()),
      <String>['ALTER TABLE "posts" ADD COLUMN "v" vector(3072)'],
    );
  });

  test('limits must be 1 or more', () {
    expect(
      () => EmbedConfig(embedder: embedder, batchSize: 0),
      throwsRangeError,
    );
    expect(
      () => EmbedConfig(embedder: embedder, maxTextLength: 0),
      throwsRangeError,
    );
  });

  if (!postgres) {
    test(
      'no vectors: the save works, and search() has a clear error',
      () async {
        await Schema().dropIfExists('embed_articles');
        await Schema().create('embed_articles', (Table table) {
          table.id();
          table.string('title').nullable();
          table.text('body').nullable();
          table.timestamps();
        });
        addTearDown(() => Schema().dropIfExists('embed_articles'));
        Article article = await _article('a', 'food');
        article.body = 'car';
        await article.save();
        await EmbedJob.idle();
        expect((await Article().find(article.id))?.body, 'car');
        expect(embedder.calls, isEmpty);
        Matcher clear = throwsA(
          isA<UnsupportedError>().having(
            (UnsupportedError e) => e.message,
            'message',
            contains('Postgres with pgvector'),
          ),
        );
        expect(() => Article().search('food'), clear);
        await expectLater(Article().embedMissing(), clear);
      },
    );
    return;
  }

  /// CI has pgvector (ci/start-services.sh), a plain local Postgres not
  bool installed = (await QueryBuilder.query(
    "SELECT 1 FROM pg_available_extensions WHERE name = 'vector'",
  )).isNotEmpty;

  group('pgvector |', () {
    setUp(() async {
      await Schema().ensureVectorExtension();
      await Schema().dropIfExists('embed_articles');
      await Schema().create('embed_articles', (Table table) {
        table.id();
        table.string('title').nullable().unique();
        table.string('body', 20000).nullable();
        table.timestamps();
      });

      /// on a table that is there already, like a migration does it
      await Schema().table('embed_articles', (Table table) {
        table.embedding('body_vector', 3);
      });
    });

    tearDown(() async {
      await EmbedJob.idle();
      await Schema().dropIfExists('embed_articles');
    });

    test('save(), create() and update() make the vector', () async {
      Article saved = await _article('saved', 'food');
      Article created = await Article().create(<String, dynamic>{
        'title': 'created',
        'body': 'car',
      });
      Article updated = await _article('updated', 'food');
      await updated.update(<String, dynamic>{'body': 'sea'});
      await EmbedJob.idle();
      expect(await _vectorOf(saved), _isVectorOf('food'));
      expect(await _vectorOf(created), _isVectorOf('car'));
      expect(await _vectorOf(updated), _isVectorOf('sea'));
    });

    test('the save does not wait, and waiting rows go in one call', () async {
      Completer<void> gate = embedder.gate = Completer<void>();
      Article first = await _article('0', 'food');
      for (int i = 1; i <= 40; i++) {
        await _article('$i', 'car $i');
      }
      expect(await _vectorOf(first), isNull);
      gate.complete();
      await EmbedJob.idle();
      expect(
        <int>[for (List<String> texts in embedder.calls) texts.length],
        <int>[1, 32, 8],
      );
      expect(
        await QueryBuilder.table('embed_articles')
            .whereNull('body_vector')
            .count(),
        0,
      );
    });

    test('no work when the text did not change, or is empty', () async {
      Article article = await _article('a', 'food');
      await _article('blank', '  ');
      await _article('null', null);
      await EmbedJob.idle();
      expect(embedder.calls.length, 1);

      article.title = 'renamed';
      await article.save();
      await article.update(<String, dynamic>{'body': 'food'});
      await EmbedJob.idle();
      expect(embedder.calls.length, 1);
      expect(await _vectorOf(article), _isVectorOf('food'));
    });

    test(
      'an error, a bad answer or a timeout does not fail the save',
      () async {
        embedder.error = StateError('provider is down');
        Article article = await _article('a', 'food');
        await EmbedJob.idle();
        expect(article.id, isNotNull);
        expect(await _vectorOf(article), isNull);

        embedder.error = null;
        article.body = 'car';
        await article.save();
        await EmbedJob.idle();
        expect(await _vectorOf(article), _isVectorOf('car'));

        /// the vector of the old text is gone, also when the new one fails
        embedder.error = StateError('provider is down');
        article.body = 'sea';
        await article.save();
        await EmbedJob.idle();
        expect(await _vectorOf(article), isNull);

        sql.embed = EmbedConfig(
          embedder: _WrongEmbedder(),
          timeout: const Duration(milliseconds: 50),
        );
        for (String body in <String>['size', 'count', 'hang']) {
          article.body = body;
          await article.save();
          await EmbedJob.idle();
          expect(await _vectorOf(article), isNull, reason: body);
        }
        expect((await Article().find(article.id))?.body, 'hang');
      },
    );

    test('an old result does not replace the vector of a new text', () async {
      Completer<void> gate = embedder.gate = Completer<void>();
      Article article = await _article('a', 'food');
      while (embedder.calls.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      /// the embedder has "food" now, and the text changes
      article.body = 'car';
      await article.save();
      gate.complete();
      await EmbedJob.idle();
      expect(embedder.calls, <List<String>>[
        <String>['food'],
        <String>['car'],
      ]);
      expect(await _vectorOf(article), _isVectorOf('car'));
    });

    test('an old result is dropped, with no newer result after it', () async {
      Article article = await _article('a', 'food');
      await EmbedJob.idle();
      await QueryBuilder.table('embed_articles')
          .update(<String, dynamic>{'body_vector': null});
      EmbedJob job = EmbedJob(
        table: 'embed_articles',
        primaryKey: 'id',
        textColumn: 'body',
        vectorColumn: 'body_vector',
        keys: <Object>[article.id!],
      );
      Completer<void> gate = embedder.gate = Completer<void>();
      Future<int> done = job.run();
      while (embedder.calls.length < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await QueryBuilder.table('embed_articles')
          .update(<String, dynamic>{'body': 'car'});
      gate.complete();
      expect(await done, 0);
      expect(await _vectorOf(article), isNull);
    });

    test('a transaction: after the commit, never after a rollback', () async {
      late Article article;
      await QueryBuilder.transaction(() async {
        article = await _article('a', 'food');
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(embedder.calls, isEmpty);
      });
      await EmbedJob.idle();
      expect(await _vectorOf(article), _isVectorOf('food'));

      await expectLater(
        QueryBuilder.transaction(() async {
          await _article('b', 'car');
          throw StateError('roll back');
        }),
        throwsStateError,
      );
      await EmbedJob.idle();
      expect(embedder.calls.length, 1);
    });

    test(
      'a runner gets the job, and its error does not fail the save',
      () async {
        List<EmbedJob> jobs = <EmbedJob>[];
        sql.embed = EmbedConfig(embedder: embedder, runner: jobs.add);
        Article article = await _article('a', 'food');
        expect(embedder.calls, isEmpty);

        /// the job goes to a worker as JSON
        EmbedJob job = EmbedJob.fromJson(jobs.single.toJson());
        expect(await job.run(), 1);
        expect(await job.run(), 0);
        expect(await _vectorOf(article), _isVectorOf('food'));

        sql.embed = EmbedConfig(
          embedder: embedder,
          runner: (EmbedJob job) => throw StateError('queue is down'),
        );
        article.body = 'car';
        expect(await article.save(), true);
        await EmbedJob.idle();
      },
    );

    test('a long text is cut, with no half emoji', () async {
      sql.embed = EmbedConfig(embedder: embedder, maxTextLength: 5);
      await _article('a', 'food\u{1F600} and more');
      await EmbedJob.idle();
      expect(embedder.calls.single, <String>['food']);
    });

    test('writes on many rows remove old vectors, embedMissing() makes '
        'the new ones', () async {
      Article a = await _article('a', 'food');
      Article b = await _article('b', 'car');
      Article c = await _article('c', 'sea');
      await _article('blank', '');
      await EmbedJob.idle();

      await Article().where('title', 'a').update(<String, dynamic>{
        'body': 'sea',
      });
      await Article().upsert(
        <Map<String, dynamic>>[
          <String, dynamic>{'title': 'b', 'body': 'food'},
          <String, dynamic>{'title': 'c', 'body': 'sea'},
        ],
        <String>['title'],
      );
      await EmbedJob.idle();
      expect(await _vectorOf(a), isNull);
      expect(await _vectorOf(b), isNull);
      expect(await _vectorOf(c), _isVectorOf('sea'));

      expect(await Article().embedMissing(), 2);
      expect(await _vectorOf(a), _isVectorOf('sea'));
      expect(await _vectorOf(b), _isVectorOf('food'));
      expect(await Article().embedMissing(), 0);
    });

    test('with no embedder the save works, and search() says why', () async {
      sql.embed = null;
      Article article = await _article('a', 'food');
      expect(await _vectorOf(article), isNull);
      expect(() => Article().search('food'), throwsStateError);
      await expectLater(Article().embedMissing(), throwsStateError);
    });

    group('search |', () {
      setUp(() async {
        await _article('lunch', 'food food');
        await _article('road', 'car');
        await _article('beach', 'sea sea sea');
        await _article('drive in', 'food car');
        await EmbedJob.idle();

        /// a row from before the @Embed()
        await QueryBuilder.table('embed_articles')
            .insert(<String, dynamic>{'title': 'old', 'body': 'food'});
        embedder.calls.clear();
      });

      test('nearest rows first, a row with no vector is left out', () async {
        expect(_titles(await Article.search('food').get()), <String>[
          'lunch',
          'drive in',
          'road',
          'beach',
        ]);
        expect((await Article().search('sea').getFirst())?.title, 'beach');
        expect(() => Article().search(' '), throwsArgumentError);
      });

      test('where, limit, count and paginate', () async {
        expect(
          _titles(
            await Article()
                .where('title', 'road')
                .orWhere('title', 'old')
                .search('food')
                .get(),
          ),
          <String>['road'],
        );
        expect(
          _titles(
            await Article()
                .search('food')
                .where('title', '!=', 'lunch')
                .limit(2)
                .get(),
          ),
          <String>['drive in', 'road'],
        );
        embedder.calls.clear();
        expect(await Article().search('food').count(), 4);
        expect(embedder.calls, isEmpty);
        Pagination<Article> page = await Article()
            .search('food')
            .paginate(currentPage: 2, perPage: 3);
        expect(page.total, 4);
        expect(_titles(page.data), <String>['beach']);
      });

      test('one query object embeds its text one time', () async {
        QueryBuilder<Article> query = Article().search('food').limit(1);
        await query.get();
        await query.get();
        expect(await query.pluck('title'), <String>['lunch']);
        expect(embedder.calls.length, 1);
      });

      test('cursor, sub query, union, delete, reorder and toSql', () async {
        QueryBuilder<Article> near() => Article().search('food').limit(2);
        expect(
          <String?>[await for (Article a in near().cursor()) a.title],
          <String>['lunch', 'drive in'],
        );
        expect(
          await QueryBuilder.table('s')
              .fromSub(near(), 's')
              .orderBy('title')
              .pluck('title'),
          <String>['drive in', 'lunch'],
        );
        expect(
          (await Article().where('title', 'old').union(near()).get()).length,
          3,
        );
        expect(near().toRawSql(), contains("<=> 'food'"));
        embedder.calls.clear();
        expect((await near().reorder('title').get()).first.title, 'beach');
        expect(embedder.calls, isEmpty);
        expect(await near().delete(), 2);
        expect(_titles(await Article().orderBy('title').get()), <String>[
          'beach',
          'old',
          'road',
        ]);
        await expectLater(near().lazy().toList(), throwsStateError);
      });

      test('an error of the embedder goes to the caller', () async {
        embedder.error = StateError('provider is down');
        QueryBuilder<Article> query = Article().search('food');
        await expectLater(query.get(), throwsStateError);
        embedder.error = null;
        expect((await query.get()).length, 4);
      });
    });
  }, skip: installed ? false : 'the server has no pgvector');
}

/// answers that the ORM must not save
class _WrongEmbedder implements Embedder {
  @override
  Future<List<List<double>>> embed(List<String> texts) async {
    return switch (texts.first) {
      'size' => <List<double>>[
        <double>[1],
      ],
      'count' => <List<double>>[],
      _ => await Completer<List<List<double>>>().future,
    };
  }
}
