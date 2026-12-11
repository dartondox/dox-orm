import 'dart:async';

import 'package:dox_orm/dox_orm.dart';
import 'package:test/test.dart';

import 'connection.dart';
import 'models/user/user.model.dart';

class _Nothing extends ModelObserver<User> {}

void main() async {
  await initQueryBuilder();

  List<String> seen = <String>[];
  void onEvent(ModelEvent e, Model<dynamic> m) =>
      seen.add('${e.name} ${m.runtimeType} ${m.getChanges().keys}');

  setUp(() async {
    seen.clear();
    await Schema().create('users', (Table table) {
      table.id();
      table.string('name').nullable();
      table.softDeletes();
      table.timestamps();
    });
  });

  tearDown(() async {
    Model.removeEventListener(onEvent);
    await Schema().dropIfExists('users');
  });

  test('listenEvents sees the events of every model', () async {
    Model.listenEvents(onEvent);
    User user = User()..name = 'a';
    await user.save();
    user.name = 'b';
    await user.save();
    await Model.withoutEvents(() => user.save());
    expect(seen, contains(startsWith('created User')));
    expect(seen, contains('updated User (name, updated_at)'));
    expect(seen.where((String s) => s.startsWith('saved')), hasLength(2));
  });

  test('a listener does not change the queries of create', () async {
    List<String> sql = <String>[];
    void onQuery(QueryEvent e) => sql.add(e.sql);
    SqlQueryBuilder().listen(onQuery);
    addTearDown(() => SqlQueryBuilder().removeListener(onQuery));
    // the queries with no listener: one INSERT with RETURNING on
    // Postgres and SQLite, INSERT then SELECT on MySQL
    await User().create(<String, dynamic>{'name': 'one'});
    List<String> without = List<String>.of(sql);
    sql.clear();
    Model.listenEvents(onEvent);
    await User().create(<String, dynamic>{'name': 'two'});
    expect(sql, without);
    expect(sql.first, startsWith('INSERT'));
    expect(seen.map((String s) => s.split(' ').first), <String>[
      'saving',
      'creating',
      'created',
      'saved',
    ]);
  });

  test('the fast path sends the same events as the hook path', () async {
    Future<List<String>> run() async {
      seen.clear();
      User user = User()..name = 'a';
      await user.save();
      await user.save(); // clean
      user.name = 'b';
      await user.save();
      await user.delete();
      return seen.map((String s) => s.split(' ').first).toList();
    }

    Model.listenEvents(onEvent);
    SqlQueryBuilder().flags = const OrmFlags(skipCleanUpdateEvents: true);
    addTearDown(() => SqlQueryBuilder().flags = const OrmFlags());
    List<String> fast = await run();
    Model.observe<User>(_Nothing());
    addTearDown(Model.forgetObservers);
    List<String> hooked = await run();
    expect(fast, hooked);
    expect(fast, <String>[
      'saving',
      'creating',
      'created',
      'saved',
      'saving',
      'saved',
      'saving',
      'updating',
      'updated',
      'saved',
      'deleting',
      'deleted',
    ]);
  });

  test('visibleOnly keeps the keys that toJson() shows', () async {
    User user = User()..name = 'a';
    Map<String, dynamic> data = <String, dynamic>{
      'name': 'b',
      'secret': 's',
      'id': 1,
    };
    user.hidden = <String>['secret'];
    expect(user.visibleOnly(data).keys, <String>['name', 'id']);
    user.makeHidden(<String>['id']);
    expect(user.visibleOnly(data).keys, <String>['name']);
    expect(data, hasLength(3));
  });

  test('a beforeClose that never ends does not block close', () async {
    Future<void> never() => Completer<void>().future;
    SqlQueryBuilder.beforeClose(never);
    Duration old = SqlQueryBuilder.beforeCloseTimeout;
    SqlQueryBuilder.beforeCloseTimeout = const Duration(milliseconds: 50);
    addTearDown(() {
      SqlQueryBuilder.beforeCloseTimeout = old;
      SqlQueryBuilder.removeBeforeClose(never);
    });
    await SqlQueryBuilder.close().timeout(const Duration(seconds: 5));
    expect(SqlQueryBuilder.removeBeforeClose(never), isTrue);
    await initQueryBuilder();
  });

  test('beforeClose runs before the pools close', () async {
    List<String> steps = <String>[];
    Future<void> last() async {
      await QueryBuilder.query('SELECT 1');
      steps.add('ran');
    }

    SqlQueryBuilder.beforeClose(last);
    SqlQueryBuilder.beforeClose(last);
    await SqlQueryBuilder.close();
    expect(steps, <String>['ran']);
    await initQueryBuilder();
  });

  test('a throwing listener does not fail the save', () async {
    void bad(ModelEvent e, Model<dynamic> m) => throw StateError('x');
    Model.listenEvents(bad);
    addTearDown(() => Model.removeEventListener(bad));
    User user = User()..name = 'a';
    expect(await user.save(), isTrue);
  });

  test('no listener: nothing is told', () async {
    await (User()..name = 'a').save();
    expect(seen, isEmpty);
  });
}
