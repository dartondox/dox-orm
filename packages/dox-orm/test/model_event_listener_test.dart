import 'package:dox_orm/dox_orm.dart';
import 'package:test/test.dart';

import 'connection.dart';
import 'models/user/user.model.dart';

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
