import 'dart:async';

import 'package:dox_orm/dox_orm.dart';
import 'package:dox_orm/src/embed.dart' show EmbedQueue;
import 'package:test/test.dart';

import 'connection.dart';
import 'models/article/article.model.dart';
import 'replica_test.dart' show CountingDriver;

/// one item for each of three topics, so the nearest text is known
class FakeEmbedder implements Embedder {
  final List<List<String>> calls = <List<String>>[];

  /// the next call fails with it
  Object? error;

  /// a call with one of these texts fails
  Set<String> refused = <String>{};

  /// the text with this gets a vector that is not a number
  String? notANumber;

  /// the text with this gets a vector that is too short
  String? tooShort;

  /// the answer to more than one text has one vector too few
  bool oneTooFew = false;

  /// a call waits for it before it answers
  Completer<void>? gate;

  @override
  Future<List<List<double>>> embed(List<String> texts) async {
    calls.add(texts);
    await gate?.future;
    Object? fail = error;
    if (fail != null) throw fail;
    if (texts.any(refused.contains)) throw StateError('refused');
    List<List<double>> vectors = <List<double>>[
      for (String text in texts)
        text == notANumber
            ? <double>[double.nan, 0, 0]
            : text == tooShort
            ? <double>[1]
            : vectorOf(text),
    ];
    if (oneTooFew && texts.length > 1) vectors.removeLast();
    return vectors;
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

    group('bad rows |', () {
      /// [count] rows with no vector, `food 0`, `food 1` and so on
      Future<void> insert(int count) =>
          Article().insertMany(<Map<String, dynamic>>[
            for (int i = 0; i < count; i++)
              <String, dynamic>{'title': '$i', 'body': 'food $i'},
          ]);

      Future<List<dynamic>> missing() =>
          QueryBuilder.table('embed_articles')
              .whereNull('body_vector')
              .orderBy('id')
              .pluck('title');

      Matcher fails({required int done, required int failed, bool? stopped}) =>
          throwsA(
            isA<EmbedException>()
                .having((EmbedException e) => e.done, 'done', done)
                .having((EmbedException e) => e.failed, 'failed', failed)
                .having(
                  (EmbedException e) => e.stopped,
                  'stopped',
                  stopped ?? false,
                ),
          );

      /// the log lines of [work]
      Future<List<String>> logOf(Future<void> Function() work) async {
        List<String> lines = <String>[];
        await runZoned(
          work,
          zoneSpecification: ZoneSpecification(
            print: (_, _, _, String line) => lines.add(line),
          ),
        );
        return lines;
      }

      test('embedMissing(): a refused text leaves only its row', () async {
        await insert(100);
        embedder.refused = <String>{'food 4'};
        List<String> log = await logOf(
          () =>
              expectLater(Article().embedMissing(), fails(done: 99, failed: 1)),
        );
        expect(await missing(), <String>['4']);
        expect(log.single, contains('(id 5): Bad state: refused'));

        embedder.refused = <String>{};
        expect(await Article().embedMissing(), 1);
      });

      test('a refused text in saved rows leaves only its row', () async {
        embedder.refused = <String>{'food 4'};
        await QueryBuilder.transaction(() async {
          for (int i = 0; i < 20; i++) {
            await _article('$i', 'food $i');
          }
        });
        await EmbedJob.idle();
        expect(await missing(), <String>['4']);
      });

      test('a bad vector fails only its row', () async {
        await insert(10);
        embedder.notANumber = 'food 2';
        await expectLater(Article().embedMissing(), fails(done: 9, failed: 1));
        expect(await missing(), <String>['2']);

        /// Postgres refuses this one, and the transaction stays usable
        embedder
          ..notANumber = null
          ..tooShort = 'food 7';
        await QueryBuilder.table('embed_articles')
            .update(<String, dynamic>{'body_vector': null});
        await QueryBuilder.transaction(() async {
          await expectLater(
            Article().embedMissing(),
            fails(done: 9, failed: 1),
          );
        });
        expect(await missing(), <String>['7']);
      });

      test('one vector too few: no row gets a wrong vector', () async {
        await insert(3);
        embedder.oneTooFew = true;
        expect(await Article().embedMissing(), 3);
        expect(
          <int>[for (List<String> texts in embedder.calls) texts.length],
          <int>[3, 1, 1, 1],
        );
      });

      test('a provider that is down stops early', () async {
        await insert(200);
        embedder.error = StateError('provider is down');
        List<String> log = await logOf(
          () => expectLater(
            Article().embedMissing(),
            fails(done: 0, failed: 1, stopped: true),
          ),
        );

        /// the batch, its first row, and the check with a plain text
        expect(embedder.calls.length, 3);
        expect(log.length, 2);
        expect((await missing()).length, 200);
      });

      test('vectors of a wrong size for every row stop early', () async {
        await insert(200);
        _ShortEmbedder short = _ShortEmbedder();
        sql.embed = EmbedConfig(embedder: short);
        await logOf(
          () => expectLater(
            Article().embedMissing(),
            fails(done: 0, failed: 96, stopped: true),
          ),
        );
        expect(short.calls, 3);
      });

      test(
        'it stops after 96 bad rows, also in the middle of a batch',
        () async {
          await insert(200);
          sql.embed = EmbedConfig(embedder: _ShortEmbedder(), batchSize: 64);
          await logOf(
            () => expectLater(
              Article().embedMissing(),
              fails(done: 0, failed: 96, stopped: true),
            ),
          );
        },
      );

      test('the exception has the first of two errors', () async {
        await insert(10);
        embedder
          ..refused = <String>{'food 2'}
          ..tooShort = 'food 5';
        await logOf(
          () => expectLater(
            Article().embedMissing(),
            throwsA(
              isA<EmbedException>()
                  .having((EmbedException e) => e.failed, 'failed', 2)
                  .having(
                    (EmbedException e) => e.error,
                    'error',
                    isA<StateError>(),
                  ),
            ),
          ),
        );
      });

      test('bad rows at the start do not block the rows after them', () async {
        await insert(20);
        sql.embed = EmbedConfig(embedder: embedder, batchSize: 1);
        embedder.refused = <String>{'food 0', 'food 1', 'food 2'};
        await logOf(
          () =>
              expectLater(Article().embedMissing(), fails(done: 17, failed: 3)),
        );
        expect(await missing(), <String>['0', '1', '2']);
      });

      test('it stops after 96 bad rows, a good row starts the count '
          'again', () async {
        await insert(200);

        /// 95 bad rows, a good one, 95 bad rows, then good ones
        embedder.refused = <String>{
          for (int i = 0; i < 191; i++)
            if (i != 95) 'food $i',
        };
        await logOf(
          () => expectLater(
            Article().embedMissing(),
            fails(done: 10, failed: 190),
          ),
        );

        await QueryBuilder.table('embed_articles')
            .update(<String, dynamic>{'body_vector': null});
        embedder.refused.add('food 95');
        await logOf(
          () => expectLater(
            Article().embedMissing(),
            fails(done: 0, failed: 96, stopped: true),
          ),
        );
      });

      test('no check of the provider after a row that worked', () async {
        await insert(10);
        embedder.refused = <String>{'food 2', 'food 5', 'food 6'};
        await logOf(
          () =>
              expectLater(Article().embedMissing(), fails(done: 7, failed: 3)),
        );

        /// the batch, 10 rows, and one check: row 6 fails just after row 5
        expect(embedder.calls.length, 12);
        expect(
          embedder.calls.where((List<String> t) => t.first == 'hello').length,
          1,
        );
      });

      test('a vector that another job wrote stays', () async {
        await insert(1);
        Completer<void> gate = embedder.gate = Completer<void>();
        Future<int> done = Article().embedMissing();
        while (embedder.calls.isEmpty) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        await QueryBuilder.table('embed_articles').update(<String, dynamic>{
          'body_vector': <double>[7, 8, 9],
        });
        gate.complete();
        expect(await done, 0);
        Article article = (await Article().getFirst())!;
        expect(await _vectorOf(article), <double>[7, 8, 9]);
      });

      test('embedMissing() reads more than one page of 500 rows', () async {
        await insert(620);
        embedder.refused = <String>{'food 3'};
        await logOf(
          () => expectLater(
            Article().embedMissing(),
            fails(done: 619, failed: 1),
          ),
        );
        expect(await missing(), <String>['3']);
      });

      test(
        'a full queue logs one line, embedMissing() does the rest',
        () async {
          int max = EmbedQueue.maxWaiting;
          EmbedQueue.maxWaiting = 5;
          addTearDown(() => EmbedQueue.maxWaiting = max);
          Completer<void> gate = embedder.gate = Completer<void>();
          List<String> log = await logOf(() async {
            for (int i = 0; i < 20; i++) {
              await _article('$i', 'food $i');
            }
          });
          expect(log.single, contains('Run embedMissing() later'));
          gate.complete();
          await EmbedJob.idle();

          /// one row is with the embedder, and 5 wait
          expect((await missing()).length, 14);
          expect(await Article().embedMissing(), 14);
        },
      );

      test('a full queue logs again only after it was empty', () async {
        int max = EmbedQueue.maxWaiting;
        EmbedQueue.maxWaiting = 5;
        addTearDown(() => EmbedQueue.maxWaiting = max);
        sql.embed = EmbedConfig(embedder: embedder, batchSize: 2);
        int title = 0;
        Future<void> saveTen() async {
          for (int i = 0; i < 10; i++) {
            await _article('${title++}', 'food');
          }
        }

        Completer<void> gate = embedder.gate = Completer<void>();
        List<String> log = await logOf(() async {
          await saveTen();
          for (int call = 2; call <= 4; call++) {
            /// one batch ends and the next one starts, so there is room
            Completer<void> next = embedder.gate = Completer<void>();
            gate.complete();
            gate = next;
            while (embedder.calls.length < call) {
              await Future<void>.delayed(const Duration(milliseconds: 5));
            }
            await saveTen();
          }
        });
        expect(log.length, 1);
        gate.complete();
        await EmbedJob.idle();

        gate = embedder.gate = Completer<void>();
        expect((await logOf(saveTen)).length, 1);
        gate.complete();
      });
    });

    test('the loop does not keep the transaction of the save that '
        'started it', () async {
      databaseConfig.connections['b'] = databaseConfig.connections['postgres']!;
      addTearDown(() => databaseConfig.connections.remove('b'));
      Completer<void> gate = embedder.gate = Completer<void>();
      Article first = Article()
        ..withConnection('b')
        ..body = 'food';

      /// the transaction is on the default connection, so the work of the
      /// row on `b` starts inside it
      await QueryBuilder.transaction(() async {
        await first.save();
        while (embedder.calls.isEmpty) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
      });
      Article second = await _article('second', 'car');
      gate.complete();
      await EmbedJob.idle();
      expect(await _vectorOf(first), _isVectorOf('food'));
      expect(await _vectorOf(second), _isVectorOf('car'));
    });

    test('with read replicas, the work reads the write database', () async {
      DBDriver real = sql.dbDriver;
      CountingDriver reader = CountingDriver(real);
      sql.dbDriver = ReplicaDriver(writer: real, readers: <DBDriver>[reader]);
      addTearDown(() => sql.dbDriver = real);
      Article article = await _article('a', 'food');
      await EmbedJob.idle();
      await Article().insertMany(<Map<String, dynamic>>[
        <String, dynamic>{'body': 'car'},
      ]);
      expect(await Article().embedMissing(), 1);
      expect(reader.sqls, isEmpty);
      expect(await _vectorOf(article), _isVectorOf('food'));
    });

    test('a named connection does all the work of its rows', () async {
      databaseConfig.connections['second'] =
          databaseConfig.connections['postgres']!;
      addTearDown(() => databaseConfig.connections.remove('second'));
      Set<String> used = <String>{};
      void listener(QueryEvent event) => used.add(event.connection);
      sql.listen(listener);
      addTearDown(() => sql.removeListener(listener));

      Article article = Article()
        ..withConnection('second')
        ..body = 'food';
      await article.save();
      await EmbedJob.idle();
      await Article().withConnection('second').insertMany(
        <Map<String, dynamic>>[
          <String, dynamic>{'body': 'car'},
        ],
      );
      Article query = Article()..withConnection('second');
      expect(await query.embedMissing(), 1);
      expect(used, <String>{'second'});
      expect(await _vectorOf(article), _isVectorOf('food'));
    });

    test('close() waits for the work, but not for ever', () async {
      Completer<void> gate = embedder.gate = Completer<void>();
      Article article = await _article('a', 'food');
      Timer(const Duration(milliseconds: 100), gate.complete);
      await SqlQueryBuilder.close();
      await initQueryBuilder();
      expect(await _vectorOf(article), _isVectorOf('food'));

      Duration limit = SqlQueryBuilder.beforeCloseTimeout;
      SqlQueryBuilder.beforeCloseTimeout = const Duration(milliseconds: 100);
      addTearDown(() => SqlQueryBuilder.beforeCloseTimeout = limit);
      sql.embed = EmbedConfig(
        embedder: _WrongEmbedder(),
        timeout: const Duration(seconds: 3),
      );
      await _article('b', 'hang');
      Stopwatch watch = Stopwatch()..start();
      await SqlQueryBuilder.close();
      expect(watch.elapsedMilliseconds, inInclusiveRange(90, 2000));
      await initQueryBuilder();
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
                .where('title', 'old')
                .orWhere('title', 'road')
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

/// vectors that do not fit the column
class _ShortEmbedder implements Embedder {
  int calls = 0;

  @override
  Future<List<List<double>>> embed(List<String> texts) async {
    calls++;
    return <List<double>>[
      for (int i = 0; i < texts.length; i++) <double>[1],
    ];
  }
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
