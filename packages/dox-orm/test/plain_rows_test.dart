import 'dart:collection';
import 'dart:io';
import 'dart:isolate';

import 'package:dox_mysql_native/dox_mysql_native.dart';
import 'package:dox_orm/dox_orm.dart';
import 'package:dox_orm/src/drivers/model_rows.dart';
import 'package:dox_postgres_native/dox_postgres_native.dart';
import 'package:test/test.dart';

import 'connection.dart';
import 'models/artist/artist.model.dart';

/// Every map that the ORM gives to the app is a plain map (a
/// `LinkedHashMap`), so Dart can send it to any isolate, also one of
/// another isolate group (`Isolate.spawnUri`, `CoreFlags.isolateGroups`).
/// Only the ORM itself reads the faster rows of the native drivers, see [ModelRows].
void main() async {
  await initQueryBuilder();
  String driverName = Platform.environment['DRIVER'] ?? 'mysql';
  bool driverRows = driverName == 'mysql' || driverName == 'postgres';

  // no timestamps: a row with a DateTime can not go to another group
  setUp(() async {
    await Schema().dropIfExists('artist');
    await Schema().create('artist', (Table table) {
      table.id();
      table.string('name');
    });
    await QueryBuilder.query("INSERT INTO artist (name) VALUES ('a')");
  });

  tearDown(() => Schema().dropIfExists('artist'));

  /// the table with timestamps, for a save()
  Future<void> withTimestamps() async {
    await Schema().dropIfExists('artist');
    await Schema().create('artist', (Table table) {
      table.id();
      table.string('name');
      table.timestamps();
    });
    await Artist().create(<String, dynamic>{'name': 'a'});
  }

  /// the maps of each way to read rows, by the name of the way
  Future<Map<String, Map<String, dynamic>>> userRows() async {
    const String sql = 'SELECT id, name FROM artist';
    DBDriver driver = SqlQueryBuilder().dbDriver;
    Artist one = (await Artist().get()).single;
    Artist found = (await Artist().find(1))!;
    Artist first = (await Artist().first())!;
    Artist all = (await Artist().all()).single;
    Artist page = (await Artist().paginate(
      currentPage: 1,
      perPage: 5,
    )).data.single;
    Artist lazy = await Artist().lazy().single;
    Artist cursor = await Artist().cursor().single;
    Artist refreshed = await (await Artist().find(1))!.refresh();
    return <String, Map<String, dynamic>>{
      'table().get()': (await QueryBuilder.table('artist').get()).single,
      'table().rawQuery().get()': (await QueryBuilder.table(
        'artist',
      ).rawQuery(sql).get()).single,
      'table().first()': (await QueryBuilder.table('artist').first())!,
      'table().cursor()': await QueryBuilder.table('artist').cursor().single,
      'table().lazy()': await QueryBuilder.table('artist').lazy().single,
      'QueryBuilder.query()': (await QueryBuilder.query(sql)).single,
      'DBDriver.query()': (await driver.query(sql)).single,
      'DBDriver.stream()': (await driver.stream(sql).single).single,
      'get() originalMap': one.originalMap,
      'get() toMap(original: true)': (await Artist().get()).single.toMap(
        original: true,
      ),
      'get() getOriginal()':
          (await Artist().get()).single.getOriginal() as Map<String, dynamic>,
      'find() originalMap': found.originalMap,
      'first() originalMap': first.originalMap,
      'all() originalMap': all.originalMap,
      'paginate() originalMap': page.originalMap,
      'lazy() originalMap': lazy.originalMap,
      'cursor() originalMap': cursor.originalMap,
      'refresh() originalMap': refreshed.originalMap,
    };
  }

  for (bool groups in <bool>[true, false]) {
    test(
      'rows are plain maps and go to an isolate, other group: $groups',
      () async {
        Map<String, Map<String, dynamic>> rows = await userRows();
        for (MapEntry<String, Map<String, dynamic>> e in rows.entries) {
          expect(e.value, isA<LinkedHashMap<String, dynamic>>(), reason: e.key);
          SendPort worker = await _echoIsolate(groups);
          ReceivePort got = ReceivePort();
          addTearDown(got.close);
          worker.send(<Object>[got.sendPort, e.value]);
          expect(await got.first, <String, dynamic>{
            'id': 1,
            'name': 'a',
          }, reason: e.key);
        }
      },
    );
  }

  // Postgres and SQLite read these rows with RETURNING, MySQL reads the
  // new row again
  for (bool groups in <bool>[true, false]) {
    test('rows of an insert are plain maps, other group: $groups', () async {
      Map<String, dynamic> one = await QueryBuilder.table('artist')
          .insert(<String, dynamic>{'name': 'b'});
      List<Map<String, dynamic>> many = await QueryBuilder.table('artist')
          .insertMultiple(<Map<String, dynamic>>[
            <String, dynamic>{'name': 'c'},
            <String, dynamic>{'name': 'd'},
          ]);
      expect(one['name'], 'b');
      expect(many, isNotEmpty);
      for (Map<String, dynamic> row in <Map<String, dynamic>>[one, ...many]) {
        expect(row, isA<LinkedHashMap<String, dynamic>>());
        SendPort worker = await _echoIsolate(groups);
        ReceivePort got = ReceivePort();
        addTearDown(got.close);
        worker.send(<Object>[got.sendPort, row]);
        expect(await got.first, row);
      }

      // the row of a new model has dates, so it can not go to another
      // group. It is a plain map too.
      await withTimestamps();
      Artist model = await Artist().create(<String, dynamic>{'name': 'e'});
      expect(model.originalMap, isA<LinkedHashMap<String, dynamic>>());
      expect(model.originalMap['name'], 'e');
    });
  }

  test('originalMap is one map: a change stays, and the ORM sees it', () async {
    await withTimestamps();
    Artist artist = (await Artist().get()).single;
    Map<String, dynamic> row = artist.originalMap;
    expect(identical(artist.originalMap, row), isTrue);
    row['extra'] = 1;
    expect(artist.originalMap['extra'], 1);
    expect(artist.toMap(original: true)['extra'], 1);
    expect(artist.exists, isTrue);
    expect(artist.isDirty(), isFalse);
    artist.name = 'b';
    expect(artist.getDirty(), <String, dynamic>{'name': 'b'});
    await artist.save();
    expect((await Artist().find(1))!.name, 'b');
  });

  test('a model works when originalMap is never read', () async {
    await withTimestamps();
    Artist artist = (await Artist().get()).single;
    expect(artist.exists, isTrue);
    expect(artist.getOriginal('name'), 'a');
    artist.name = 'b';
    expect(artist.getDirty(), <String, dynamic>{'name': 'b'});
    await artist.save();
    expect(artist.getOriginal('name'), 'b');
    expect((await Artist().find(1))!.name, 'b');
  });

  // the models of MySQL and Postgres are made from the rows of
  // queryRows(): this is what keeps them fast. SQLite gives plain maps
  // there too.
  test('only the rows for models are driver rows', () async {
    DBDriver driver = SqlQueryBuilder().dbDriver;
    const String sql = 'SELECT id, name FROM artist';
    await Artist().get(); // the class is known after its first row
    for (Map<String, dynamic> row in <Map<String, dynamic>>[
      (await ModelRows.query(driver, sql)).single,
      (await ModelRows.stream(driver, sql).single).single,
      (await Artist().get()).single.$row,
      (await Artist().find(1))!.$row,
      (await Artist().cursor().single).$row,
    ]) {
      expect(row is LinkedHashMap, !driverRows);
      expect(ModelRows.isDriverRow(row), driverRows);
      expect(row, <String, dynamic>{'id': 1, 'name': 'a'});
    }
  });

  // the ORM learns from the first row of a model class that the class has
  // no originalMap of its own. That row is a plain map. The class keeps
  // the rows of the driver from its second row on.
  test('a new model class keeps driver rows after its first row', () async {
    await QueryBuilder.query("INSERT INTO artist (name) VALUES ('b')");
    List<Artist> first = await _FreshArtist().orderBy('id').get();
    expect(first, hasLength(2));
    expect(ModelRows.isDriverRow(first[0].$row), isFalse);
    expect(ModelRows.isDriverRow(first[1].$row), driverRows);
    for (int i = 0; i < 3; i++) {
      for (Artist model in <Artist>[
        ...await _FreshArtist().orderBy('id').get(),
        (await _FreshArtist().find(2))!,
        await _FreshArtist().orderBy('id').cursor().first,
      ]) {
        expect(model, isA<_FreshArtist>());
        expect(ModelRows.isDriverRow(model.$row), driverRows);
        expect(model.originalMap, isA<LinkedHashMap<String, dynamic>>());
        expect(model.originalMap['id'], model.id);
      }
    }
  });

  /// the models of the reads come from query() and stream() of [driver],
  /// which count in [counts], and their rows are plain maps
  Future<void> readsThrough(DBDriver driver, _Counts counts) async {
    DBDriver real = SqlQueryBuilder().dbDriver;
    SqlQueryBuilder().dbDriver = driver;
    addTearDown(() => SqlQueryBuilder().dbDriver = real);
    List<Artist> models = <Artist>[
      (await Artist().get()).single,
      (await Artist().first())!,
      (await Artist().find(1))!,
      (await Artist().all()).single,
    ];
    expect(counts.queries, 4);
    expect(counts.streams, 0);
    models.add(await Artist().cursor().single);
    expect(counts.queries, 4);
    expect(counts.streams, 1);
    for (Artist model in models) {
      expect(model.name, 'a');
      expect(model.$row, isA<LinkedHashMap<String, dynamic>>());
      expect(model.originalMap, <String, dynamic>{'id': 1, 'name': 'a'});
    }
  }

  // a subclass can change the sql in query() and stream() (eg. for a
  // tenant), so the rows for models must come from them too
  group('a driver or pool of another class reads through query()', () {
    DBDriver real = SqlQueryBuilder().dbDriver;

    test('a subclass of the built-in driver', () async {
      _Counts counts = _Counts();
      DBDriver driver = switch (real) {
        MysqlNativeDriver d => _CountingMysql(d.pool, counts),
        PostgresNativeDriver d => _CountingPg(d.pool, counts),
        _ => _CountingReplica(real, counts),
      };
      await readsThrough(driver, counts);
    });

    test('a subclass of the pool', () async {
      _Counts counts = _Counts();
      DBDriver driver = switch (real) {
        MysqlNativeDriver d => MysqlNativeDriver(
          _CountingMysqlPool(d.pool.handle, counts),
        ),
        PostgresNativeDriver d => PostgresNativeDriver(
          _CountingPgPool(d.pool.handle, counts),
        ),
        _ => _CountingReplica(real, counts),
      };
      await readsThrough(driver, counts);
    }, skip: driverRows ? null : 'SQLite has no pool');

    test('a pool that only implements the pool class', () async {
      _Counts counts = _Counts();
      DBDriver driver = switch (real) {
        MysqlNativeDriver d => MysqlNativeDriver(
          _FakeMysqlPool(d.pool, counts),
        ),
        PostgresNativeDriver d => PostgresNativeDriver(
          _FakePgPool(d.pool, counts),
        ),
        _ => _CountingReplica(real, counts),
      };
      await readsThrough(driver, counts);
    }, skip: driverRows ? null : 'SQLite has no pool');

    test('a class that implements DBDriver', () async {
      _Counts counts = _Counts();
      await readsThrough(_ReleasedDriver(real, counts), counts);
    });

    test('a subclass of ReplicaDriver', () async {
      _Counts counts = _Counts();
      await readsThrough(_CountingReplica(real, counts), counts);
    });

    test('a replica with a reader of a subclass', () async {
      _Counts counts = _Counts();
      DBDriver reader = switch (real) {
        MysqlNativeDriver d => _CountingMysql(d.pool, counts),
        PostgresNativeDriver d => _CountingPg(d.pool, counts),
        _ => _ReleasedDriver(real, counts),
      };
      await readsThrough(
        ReplicaDriver(writer: real, readers: <DBDriver>[reader]),
        counts,
      );
    });

    // the fast rows are still in use behind a plain ReplicaDriver
    test('a replica with built-in readers gives driver rows', () async {
      SqlQueryBuilder().dbDriver = ReplicaDriver(
        writer: real,
        readers: <DBDriver>[real],
      );
      addTearDown(() => SqlQueryBuilder().dbDriver = real);
      for (Artist model in <Artist>[
        (await Artist().get()).single,
        await Artist().cursor().single,
      ]) {
        expect(model.$row is LinkedHashMap, !driverRows);
        expect(model.originalMap, isA<LinkedHashMap<String, dynamic>>());
      }
    });
  });

  // a model can have its own originalMap. It must get the row, or the ORM
  // thinks the model is new and inserts it again.
  group('a model with its own originalMap', () {
    Future<int> count() async =>
        (await QueryBuilder.table('artist').get()).length;

    for (Artist Function() make in <Artist Function()>[
      _FieldArtist.new,
      _AccessorArtist.new,
    ]) {
      String name = make().runtimeType.toString();

      for (bool groups in <bool>[true, false]) {
        test('$name gets a plain row, other group: $groups', () async {
          for (Artist model in <Artist>[
            (await make().get()).single,
            (await make().find(1))!,
            await make().cursor().single,
          ]) {
            expect(model.runtimeType, make().runtimeType);
            expect(model.exists, isTrue);
            Map<String, dynamic> row = model.originalMap;
            expect(row, isA<LinkedHashMap<String, dynamic>>());
            expect(model.$row, same(row));
            expect(model.toMap(original: true), row);
            SendPort worker = await _echoIsolate(groups);
            ReceivePort got = ReceivePort();
            addTearDown(got.close);
            worker.send(<Object>[got.sendPort, row]);
            expect(await got.first, <String, dynamic>{'id': 1, 'name': 'a'});
          }
        });
      }

      test('$name: save(), refresh() and updateOrCreate() update', () async {
        await withTimestamps();
        Artist model = (await make().get()).single;
        expect(model.exists, isTrue);
        expect(model.isDirty(), isFalse);
        model.name = 'b';
        expect(model.getDirty(), <String, dynamic>{'name': 'b'});
        await model.save();
        expect(await count(), 1);
        expect((await Artist().find(1))!.name, 'b');

        Artist again = (await make().find(1))!;
        await QueryBuilder.table('artist')
            .where('id', 1)
            .update(<String, dynamic>{'name': 'c'});
        await again.refresh();
        expect(again.name, 'c');
        expect(again.originalMap['name'], 'c');
        expect(again.exists, isTrue);

        Artist updated = await make().updateOrCreate(
          <String, dynamic>{'id': 1},
          <String, dynamic>{'name': 'd'},
        );
        expect(updated.name, 'd');
        expect(await count(), 1);
        expect((await Artist().find(1))!.name, 'd');
      });
    }
  });

  // the driver classes have no new member: a class that implements one,
  // or a subclass with a method of the same name, compiles and works
  group('a class of the app on a built-in driver class', () {
    DBDriver real = SqlQueryBuilder().dbDriver;

    test('implements MysqlNativeDriver', () async {
      _Counts counts = _Counts();
      await readsThrough(_ReleasedMysql(real, counts), counts);
    });

    test('implements PostgresNativeDriver', () async {
      _Counts counts = _Counts();
      await readsThrough(_ReleasedPg(real, counts), counts);
    });

    test('a subclass with its own queryRows()', () async {
      DBDriver driver = switch (real) {
        MysqlNativeDriver d => _OwnRowsMysql(d.pool),
        PostgresNativeDriver d => _OwnRowsPg(d.pool),
        _ => _OwnRowsReplica(writer: real, readers: <DBDriver>[real]),
      };
      expect((driver as dynamic).queryRows(1), 2);
      expect((driver as dynamic).streamRows(), 'own');
      SqlQueryBuilder().dbDriver = driver;
      addTearDown(() => SqlQueryBuilder().dbDriver = real);
      Artist model = (await Artist().get()).single;
      expect(model.name, 'a');
      expect(await Artist().cursor().length, 1);
    });
  });

  // a driver of the app can give rows of a Map class of its own. The app
  // gets these same objects, as in 3.2.5: the ORM makes no copy of them.
  test('a row of a Map class of the app stays the same object', () async {
    DBDriver real = SqlQueryBuilder().dbDriver;
    _OwnMapDriver driver = _OwnMapDriver(real, _Counts());
    SqlQueryBuilder().dbDriver = driver;
    addTearDown(() => SqlQueryBuilder().dbDriver = real);

    Map<String, dynamic> row = (await QueryBuilder.table(
      'artist',
    ).get()).single;
    expect(row, same(driver.given.single));
    row = (await QueryBuilder.table(
      'artist',
    ).rawQuery('SELECT id, name FROM artist').get()).single;
    expect(row, same(driver.given.single));
    row = (await QueryBuilder.table('artist').first())!;
    expect(row, same(driver.given.single));

    // the first model of a class, and later ones
    for (Artist Function() make in <Artist Function()>[
      _OwnMapArtist.new,
      _OwnMapArtist.new,
      Artist.new,
    ]) {
      Artist model = (await make().get()).single;
      Map<String, dynamic> given = driver.given.single;
      expect(given, isA<_OwnMap>());
      expect(model.$row, same(given));
      expect(model.originalMap, same(given));
      expect(model.originalMap, same(given));
      expect(model.toMap(original: true), same(given));
      expect(model.exists, isTrue);
    }
  });

  // as in 3.2.5: the ORM reads the row of a model through its originalMap
  // getter, also when only the getter is the model's own
  test('a model with its own originalMap getter only', () async {
    await QueryBuilder.query("INSERT INTO artist (name) VALUES ('b')");
    for (int i = 0; i < 2; i++) {
      // the first models of the class (i is 0), and later ones
      for (Artist model in <Artist>[
        ...await _GetterArtist().orderBy('id').get(),
        (await _GetterArtist().find(1))!,
        await _GetterArtist().orderBy('id').cursor().first,
      ]) {
        Map<String, dynamic> dirty = <String, dynamic>{'name': model.name};
        expect(model, isA<_GetterArtist>());
        expect(model.exists, isTrue);
        expect(model.getDirty(), dirty);
        expect(model.getOriginal('name'), 'from the getter');
        expect(model.originalMap['name'], 'from the getter');
        expect(model.getDirty(), dirty);
        expect(model.isDirty('name'), isTrue);
        expect(model.toMap(original: true)['name'], 'from the getter');
      }
    }
  });

  test('an originalMap getter that throws does not stop the read', () async {
    for (int i = 0; i < 2; i++) {
      Artist model = (await _ThrowArtist().get()).single;
      expect(model.name, 'a');
      expect(() => model.originalMap, throwsStateError);
    }
  });

  test('the originalMap setter of a model runs once for each row', () async {
    await QueryBuilder.query("INSERT INTO artist (name) VALUES ('b')");
    int rows = 0;
    for (int i = 0; i < 2; i++) {
      // the first models of the class (i is 0), and later ones
      rows += (await _SetCountArtist().get()).length;
      expect(_SetCountArtist.sets, rows);
      await _SetCountArtist().find(1);
      expect(_SetCountArtist.sets, ++rows);
      rows += await _SetCountArtist().cursor(chunkSize: 1).length;
      expect(_SetCountArtist.sets, rows);
    }
    expect(rows, 10);
    for (Artist model in await _SetCountArtist().get()) {
      expect(model.originalMap, isA<LinkedHashMap<String, dynamic>>());
      expect(model.originalMap['id'], model.id);
    }
  });

  // the query got a groupBy() while it ran: the rows were asked for a
  // model, and go to the app as maps
  group('a query that changes while it runs gives plain maps', () {
    QueryBuilder<dynamic> modelQuery() => QueryBuilder<dynamic>()
      ..tableName = 'artist'
      ..self = Artist()
      ..primaryKey = 'id';

    for (bool groups in <bool>[true, false]) {
      test('get() and cursor(), other group: $groups', () async {
        await QueryBuilder.query("INSERT INTO artist (name) VALUES ('b')");
        QueryBuilder<dynamic> q = modelQuery();
        Future<List<dynamic>> rows = q.orderBy('id').get();
        q.groupBy('name');
        Object? fromGet = (await rows).first;

        QueryBuilder<dynamic> c = modelQuery();
        List<dynamic> chunks = <dynamic>[];
        await for (dynamic row in c.orderBy('id').cursor(chunkSize: 1)) {
          chunks.add(row);
          c.groupBy('name');
        }
        expect(chunks.first, isA<Artist>());
        expect(chunks, hasLength(2));

        for (Object? row in <Object?>[fromGet, chunks.last]) {
          expect(row, isA<LinkedHashMap<String, dynamic>>());
          SendPort worker = await _echoIsolate(groups);
          ReceivePort got = ReceivePort();
          addTearDown(got.close);
          worker.send(<Object?>[got.sendPort, row]);
          expect(await got.first, row);
        }
        expect(fromGet, <String, dynamic>{'id': 1, 'name': 'a'});
        expect(chunks.last, <String, dynamic>{'id': 2, 'name': 'b'});
      });
    }
  });
}

/// an isolate that sends one message back: of another isolate group
/// ([groups], `Isolate.spawnUri`) or of this one
Future<SendPort> _echoIsolate(bool groups) async {
  ReceivePort hello = ReceivePort();
  addTearDown(hello.close);
  if (groups) {
    await Isolate.spawnUri(
      Uri.dataFromString(
        "import 'dart:isolate';"
        'void main(List<String> a, SendPort out) {'
        ' ReceivePort port = ReceivePort(); out.send(port.sendPort);'
        ' port.listen((dynamic m) {'
        ' (m[0] as SendPort).send(m[1]); port.close(); }); }',
        mimeType: 'application/dart',
      ),
      <String>[],
      hello.sendPort,
    );
  } else {
    await Isolate.spawn(_echo, hello.sendPort);
  }
  return await hello.first as SendPort;
}

/// sends one message back to the port in it
void _echo(SendPort out) {
  ReceivePort port = ReceivePort();
  out.send(port.sendPort);
  port.listen((dynamic m) {
    List<Object?> message = m as List<Object?>;
    (message[0] as SendPort).send(message[1]);
    port.close();
  });
}

/// how often a driver or pool of a test ran query() and stream()
class _Counts {
  int queries = 0;
  int streams = 0;
}

class _CountingMysql extends MysqlNativeDriver {
  _CountingMysql(super.pool, this.counts);

  final _Counts counts;

  @override
  Future<List<Map<String, dynamic>>> query(
    String query, {
    String? primaryKey,
    Map<String, dynamic>? substitutionValues,
  }) {
    counts.queries++;
    return super.query(
      query,
      primaryKey: primaryKey,
      substitutionValues: substitutionValues,
    );
  }

  @override
  Stream<List<Map<String, dynamic>>> stream(
    String query, {
    Map<String, dynamic>? substitutionValues,
    int chunkSize = 1000,
  }) {
    counts.streams++;
    return super.stream(
      query,
      substitutionValues: substitutionValues,
      chunkSize: chunkSize,
    );
  }
}

class _CountingPg extends PostgresNativeDriver {
  _CountingPg(super.pool, this.counts);

  final _Counts counts;

  @override
  Future<List<Map<String, dynamic>>> query(
    String query, {
    String? primaryKey,
    Map<String, dynamic>? substitutionValues,
  }) {
    counts.queries++;
    return super.query(
      query,
      primaryKey: primaryKey,
      substitutionValues: substitutionValues,
    );
  }

  @override
  Stream<List<Map<String, dynamic>>> stream(
    String query, {
    Map<String, dynamic>? substitutionValues,
    int chunkSize = 1000,
  }) {
    counts.streams++;
    return super.stream(
      query,
      substitutionValues: substitutionValues,
      chunkSize: chunkSize,
    );
  }
}

/// one reader, and it is also the writer
class _CountingReplica extends ReplicaDriver {
  _CountingReplica(DBDriver driver, this.counts)
    : super(writer: driver, readers: <DBDriver>[driver]);

  final _Counts counts;

  @override
  Future<List<Map<String, dynamic>>> query(
    String query, {
    String? primaryKey,
    Map<String, dynamic>? substitutionValues,
  }) {
    counts.queries++;
    return super.query(
      query,
      primaryKey: primaryKey,
      substitutionValues: substitutionValues,
    );
  }

  @override
  Stream<List<Map<String, dynamic>>> stream(
    String query, {
    Map<String, dynamic>? substitutionValues,
    int chunkSize = 1000,
  }) {
    counts.streams++;
    return super.stream(
      query,
      substitutionValues: substitutionValues,
      chunkSize: chunkSize,
    );
  }
}

class _CountingMysqlPool extends MysqlNativePool {
  _CountingMysqlPool(super.handle, this.counts) : super.fromHandle();

  final _Counts counts;

  @override
  Future<MysqlNativeResult> query(
    String sql, {
    Object? parameters,
    int transaction = 0,
    MysqlCancelToken? cancelToken,
  }) {
    counts.queries++;
    return super.query(
      sql,
      parameters: parameters,
      transaction: transaction,
      cancelToken: cancelToken,
    );
  }

  @override
  Stream<MysqlNativeResult> stream(
    String sql, {
    Object? parameters,
    int transaction = 0,
    int chunkSize = 1000,
    MysqlCancelToken? cancelToken,
  }) {
    counts.streams++;
    return super.stream(
      sql,
      parameters: parameters,
      transaction: transaction,
      chunkSize: chunkSize,
      cancelToken: cancelToken,
    );
  }
}

class _CountingPgPool extends PgNativePool {
  _CountingPgPool(super.handle, this.counts) : super.fromHandle();

  final _Counts counts;

  @override
  Future<PgNativeResult> query(
    String sql, {
    Object? parameters,
    int transaction = 0,
    PgCancelToken? cancelToken,
  }) {
    counts.queries++;
    return super.query(
      sql,
      parameters: parameters,
      transaction: transaction,
      cancelToken: cancelToken,
    );
  }

  @override
  Stream<PgNativeResult> stream(
    String sql, {
    Object? parameters,
    int transaction = 0,
    int chunkSize = 1000,
    PgCancelToken? cancelToken,
  }) {
    counts.streams++;
    return super.stream(
      sql,
      parameters: parameters,
      transaction: transaction,
      chunkSize: chunkSize,
      cancelToken: cancelToken,
    );
  }
}

/// a pool of a test, like a mock: it only has the members of the class
class _FakeMysqlPool implements MysqlNativePool {
  _FakeMysqlPool(this.inner, this.counts);

  final MysqlNativePool inner;
  final _Counts counts;

  @override
  Future<MysqlNativeResult> query(
    String sql, {
    Object? parameters,
    int transaction = 0,
    MysqlCancelToken? cancelToken,
  }) {
    counts.queries++;
    return inner.query(sql, parameters: parameters, transaction: transaction);
  }

  @override
  Stream<MysqlNativeResult> stream(
    String sql, {
    Object? parameters,
    int transaction = 0,
    int chunkSize = 1000,
    MysqlCancelToken? cancelToken,
  }) {
    counts.streams++;
    return inner.stream(sql, parameters: parameters, chunkSize: chunkSize);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// a pool of a test, like a mock: it only has the members of the class
class _FakePgPool implements PgNativePool {
  _FakePgPool(this.inner, this.counts);

  final PgNativePool inner;
  final _Counts counts;

  @override
  Future<PgNativeResult> query(
    String sql, {
    Object? parameters,
    int transaction = 0,
    PgCancelToken? cancelToken,
  }) {
    counts.queries++;
    return inner.query(sql, parameters: parameters, transaction: transaction);
  }

  @override
  Stream<PgNativeResult> stream(
    String sql, {
    Object? parameters,
    int transaction = 0,
    int chunkSize = 1000,
    PgCancelToken? cancelToken,
  }) {
    counts.streams++;
    return inner.stream(sql, parameters: parameters, chunkSize: chunkSize);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A driver that implements [DBDriver] with the members of dox_orm 3.2.5
/// and no `noSuchMethod`. A new member of [DBDriver] is a compile error
/// here, as in an app that has such a class.
class _ReleasedDriver implements DBDriver {
  _ReleasedDriver(this.inner, this.counts);

  final DBDriver inner;
  final _Counts counts;

  @override
  Driver getName() => inner.getName();

  @override
  bool get supportsReturning => inner.supportsReturning;

  @override
  Object? columnValue(dynamic value) => inner.columnValue(value);

  @override
  Future<List<Map<String, dynamic>>> query(
    String query, {
    String? primaryKey,
    Map<String, dynamic>? substitutionValues,
  }) {
    counts.queries++;
    return inner.query(
      query,
      primaryKey: primaryKey,
      substitutionValues: substitutionValues,
    );
  }

  @override
  Stream<List<Map<String, dynamic>>> stream(
    String query, {
    Map<String, dynamic>? substitutionValues,
    int chunkSize = 1000,
  }) {
    counts.streams++;
    return inner.stream(
      query,
      substitutionValues: substitutionValues,
      chunkSize: chunkSize,
    );
  }

  @override
  Future<void> execute(
    String query, {
    Map<String, dynamic>? substitutionValues,
  }) => inner.execute(query, substitutionValues: substitutionValues);

  @override
  Future<int> affectingStatement(
    String query, {
    Map<String, dynamic>? substitutionValues,
  }) => inner.affectingStatement(query, substitutionValues: substitutionValues);

  @override
  Future<R> transaction<R>(Future<R> Function() callback) =>
      inner.transaction(callback);

  @override
  Future<R> savepoint<R>(Future<R> Function() callback) =>
      inner.savepoint(callback);

  @override
  bool get hasOpenTransaction => inner.hasOpenTransaction;

  @override
  void trackForeignKeyChecks({required bool off}) =>
      inner.trackForeignKeyChecks(off: off);

  @override
  Future<void> afterCommit(AfterCommitCallback callback) =>
      inner.afterCommit(callback);

  @override
  Map<Symbol, dynamic> afterCommitZone(AfterCommitCallbacks callbacks) =>
      inner.afterCommitZone(callbacks);

  @override
  Future<void> runAfterCommit(AfterCommitCallbacks callbacks) =>
      inner.runAfterCommit(callbacks);

  @override
  Future<void> close() => inner.close();

  @override
  String wrap(String value) => inner.wrap(value);
}

/// the values of [row] in a model of class [made]
Artist _filled(Artist made, Artist row) => made
  ..id = row.id
  ..name = row.name
  ..createdAt = row.createdAt
  ..updatedAt = row.updatedAt;

/// a model that keeps its row in a field of its own
class _FieldArtist extends Artist {
  @override
  Map<String, dynamic> originalMap = <String, dynamic>{};

  @override
  String get tableName => 'artist';

  @override
  Artist fromMap(Map<String, dynamic> m) =>
      _filled(_FieldArtist(), super.fromMap(m));
}

/// a model that keeps its row with a getter and a setter of its own
class _AccessorArtist extends Artist {
  Map<String, dynamic> kept = <String, dynamic>{};

  @override
  Map<String, dynamic> get originalMap => kept;

  @override
  set originalMap(Map<String, dynamic> value) => kept = value;

  @override
  String get tableName => 'artist';

  @override
  Artist fromMap(Map<String, dynamic> m) =>
      _filled(_AccessorArtist(), super.fromMap(m));
}

/// a class of an app that implements [MysqlNativeDriver] with the members
/// of dox_orm 3.2.5 and no `noSuchMethod`. A new member of the driver
/// class is a compile error here.
class _ReleasedMysql extends _ReleasedDriver implements MysqlNativeDriver {
  _ReleasedMysql(super.inner, super.counts);

  @override
  MysqlNativePool get pool => (inner as MysqlNativeDriver).pool;
}

/// like [_ReleasedMysql], for [PostgresNativeDriver]
class _ReleasedPg extends _ReleasedDriver implements PostgresNativeDriver {
  _ReleasedPg(super.inner, super.counts);

  @override
  PgNativePool get pool => (inner as PostgresNativeDriver).pool;
}

/// a subclass that has methods with the names the ORM could want
class _OwnRowsMysql extends MysqlNativeDriver {
  _OwnRowsMysql(super.pool);

  int queryRows(int value) => value + 1;

  String streamRows() => 'own';
}

class _OwnRowsPg extends PostgresNativeDriver {
  _OwnRowsPg(super.pool);

  int queryRows(int value) => value + 1;

  String streamRows() => 'own';
}

class _OwnRowsReplica extends ReplicaDriver {
  _OwnRowsReplica({required super.writer, required super.readers});

  int queryRows(int value) => value + 1;

  String streamRows() => 'own';
}

/// a Map class of an app, eg. for rows with keys in any case
class _OwnMap extends MapView<String, dynamic> {
  _OwnMap(super.map);
}

/// a driver of an app that gives its rows as [_OwnMap]s
class _OwnMapDriver extends _ReleasedDriver {
  _OwnMapDriver(super.inner, super.counts);

  /// the rows of the last query
  List<Map<String, dynamic>> given = <Map<String, dynamic>>[];

  @override
  Future<List<Map<String, dynamic>>> query(
    String query, {
    String? primaryKey,
    Map<String, dynamic>? substitutionValues,
  }) async {
    List<Map<String, dynamic>> rows = await inner.query(
      query,
      primaryKey: primaryKey,
      substitutionValues: substitutionValues,
    );
    return given = <Map<String, dynamic>>[
      for (Map<String, dynamic> row in rows) _OwnMap(row),
    ];
  }
}

/// a model class that no other test reads, with nothing of its own
class _FreshArtist extends Artist {
  @override
  String get tableName => 'artist';

  @override
  Artist fromMap(Map<String, dynamic> m) =>
      _filled(_FreshArtist(), super.fromMap(m));
}

/// like [_FreshArtist], for the test with [_OwnMapDriver]
class _OwnMapArtist extends Artist {
  @override
  String get tableName => 'artist';

  @override
  Artist fromMap(Map<String, dynamic> m) =>
      _filled(_OwnMapArtist(), super.fromMap(m));
}

/// a model with its own getter, and the setter of the ORM
class _GetterArtist extends Artist {
  @override
  Map<String, dynamic> get originalMap => <String, dynamic>{
    'id': id,
    'name': 'from the getter',
  };

  @override
  String get tableName => 'artist';

  @override
  Artist fromMap(Map<String, dynamic> m) =>
      _filled(_GetterArtist(), super.fromMap(m));
}

/// a model with an originalMap getter that throws
class _ThrowArtist extends Artist {
  @override
  Map<String, dynamic> get originalMap => throw StateError('no row');

  @override
  String get tableName => 'artist';

  @override
  Artist fromMap(Map<String, dynamic> m) =>
      _filled(_ThrowArtist(), super.fromMap(m));
}

/// a model that counts the calls of its originalMap setter
class _SetCountArtist extends Artist {
  static int sets = 0;

  Map<String, dynamic> kept = <String, dynamic>{};

  @override
  Map<String, dynamic> get originalMap => kept;

  @override
  set originalMap(Map<String, dynamic> value) {
    sets++;
    kept = value;
  }

  @override
  String get tableName => 'artist';

  @override
  Artist fromMap(Map<String, dynamic> m) =>
      _filled(_SetCountArtist(), super.fromMap(m));
}
