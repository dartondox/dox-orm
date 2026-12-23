import 'package:dox_orm/dox_orm.dart';
import 'package:test/test.dart';

import 'connection.dart';
import 'models/priced_item/loose_item.model.dart';
import 'models/priced_item/priced_item.model.dart';

/// A decimal column is a String on Postgres, a double on MySQL and MariaDB,
/// and an int or a double on SQLite. A `double`, `num` or `String` field
/// reads all of them.
void main() async {
  await initQueryBuilder();
  Driver driver = SqlQueryBuilder().dbDriver.getName();

  setUp(() async {
    await Schema().dropIfExists('priced_item');
    await Schema().create('priced_item', (Table table) {
      table.id();
      table.string('name').nullable();
      table.decimal('price', 30, 10).nullable();
      table.decimal('amount').nullable();
      table.decimal('label').nullable();
      table.decimal('cost');
    });
  });

  tearDown(() => Schema().dropIfExists('priced_item'));

  Future<PricedItem> saved({
    double? price = 9.99,
    num? amount = 9.5,
    String? label = '9.5',
    double cost = 0.25,
  }) async {
    PricedItem item = PricedItem()
      ..name = 'pen'
      ..price = price
      ..amount = amount
      ..label = label
      ..cost = cost;
    await item.save();
    return (await PricedItem().find(item.id))!;
  }

  test('double, num and String fields read a decimal column', () async {
    PricedItem item = await saved();
    expect(item.name, 'pen');
    expect(item.price, 9.99);
    expect(item.amount, 9.5);
    // Postgres gives all the digits of the scale
    expect(item.label, driver == Driver.postgres ? '9.50' : '9.5');
    expect(item.cost, 0.25);
  });

  test('a whole number reads as a double', () async {
    // SQLite keeps a whole number as an integer
    PricedItem item = await saved(price: 10, amount: 10, label: '10', cost: 3);
    expect(item.price, 10.0);
    expect(item.cost, 3.0);
    expect(item.amount, 10);
    expect(double.parse(item.label!), 10.0);
    expect(item.toJson()['cost'], isA<double>());
  });

  test('null stays null', () async {
    PricedItem item = await saved(price: null, amount: null, label: null);
    expect(item.price, isNull);
    expect(item.amount, isNull);
    expect(item.label, isNull);
  });

  test('a negative and a small value', () async {
    PricedItem item = await saved(price: 0.0000001, cost: -0.05);
    expect(item.price, 0.0000001);
    expect(item.cost, -0.05);
  });

  test('create() takes a number or a text', () async {
    PricedItem item = await PricedItem().create(<String, dynamic>{
      'price': 10,
      'amount': '7.5',
      'label': 7,
      'cost': '1.5',
    });
    item = (await PricedItem().find(item.id))!;
    expect(item.price, 10.0);
    expect(item.amount, 7.5);
    expect(double.parse(item.label!), 7.0);
    expect(item.cost, 1.5);
  });

  test('where, sum and avg take the same values', () async {
    await saved();
    await saved(price: 20.01);
    expect(await PricedItem().where('price', 9.99).get(), hasLength(1));
    expect(await PricedItem().where('price', '9.99').get(), hasLength(1));
    expect(await PricedItem().where('price', '>', 9.99).get(), hasLength(1));
    expect(await PricedItem().whereIn('price', <double>[9.99]).count(), 1);
    expect(await PricedItem().sum('price'), closeTo(30, 0.000001));
    expect(await PricedItem().avg('price'), closeTo(15, 0.000001));
  });

  test('a read model is clean, and save() sends no decimal', () async {
    PricedItem item = await saved();
    expect(item.getDirty(), isEmpty);
    item.name = 'pencil';
    await item.save();
    expect(item.getChanges(), <String, dynamic>{'name': 'pencil'});

    item = (await PricedItem().find(item.id))!..price = 10;
    expect(item.getDirty(), <String, dynamic>{'price': 10.0});
    await item.save();
    expect((await item.fresh())!.price, 10.0);
  });

  test('save() keeps the digits that a double can not hold', () async {
    String digits = '12345678901234567890.1234567891';
    await QueryBuilder.table('priced_item')
        .insert(<String, dynamic>{'price': digits, 'cost': 1});
    PricedItem item = (await PricedItem().getFirst())!;
    expect(item.price, 12345678901234567890.0);
    item.name = 'gold';
    await item.save();
    dynamic stored = (await QueryBuilder.table(
      'priced_item',
    ).get()).first['price'];
    expect(stored, driver == Driver.postgres ? digits : 12345678901234567890.0);
  });

  test('a String field gives the text of the driver', () async {
    await QueryBuilder.table('priced_item').insert(<String, dynamic>{
      'price': '0.0000001',
      'label': '10.00',
      'cost': 1,
    });
    String whole = switch (driver) {
      Driver.postgres => '10.00',
      Driver.sqlite => '10',
      _ => '10.0',
    };
    PricedItem item = (await PricedItem().getFirst())!;
    expect(item.label, whole);

    Map<String, dynamic> row = (await QueryBuilder.table(
      'priced_item',
    ).get()).first;
    item = PricedItem().fromMap(<String, dynamic>{
      'label': row['price'],
      'cost': 1.0,
    });
    expect(item.label, driver == Driver.postgres ? '0.0000001000' : '1e-7');
  });

  test("a String field: '9.50' to '9.5' is a change", () async {
    PricedItem item = await saved(label: '9.50');
    String other = driver == Driver.postgres ? '9.5' : '9.50';
    expect(item.label, isNot(other));
    item.label = other;
    expect(item.getDirty(), <String, dynamic>{'label': other});
    await item.save();
    expect(item.getChanges(), <String, dynamic>{'label': other});
  });

  test('NaN of Postgres is not a change', () async {
    await QueryBuilder.table('priced_item')
        .insert(<String, dynamic>{'price': 'NaN', 'amount': 'NaN', 'cost': 1});
    PricedItem item = (await PricedItem().getFirst())!;
    expect(item.price, isNaN);
    expect(item.amount, isNaN);
    expect(item.getDirty(), isEmpty);
    item.price = 1;
    expect(item.getDirty().keys, <String>['price']);
    await item.save();
    item.price = double.nan;
    expect(item.getDirty().keys, <String>['price']);
    await item.save();
    expect(item.getDirty(), isEmpty);
  }, skip: driver != Driver.postgres);

  test('update(), increment() and forceFill() set the fields', () async {
    PricedItem item = await saved();
    await item.update(<String, dynamic>{
      'price': '9.50',
      'amount': '7',
      'label': 8.25,
      'cost': 5,
    });
    expect(item.price, 9.5);
    expect(item.amount, 7);
    expect(item.label, '8.25');
    expect(item.cost, 5.0);
    expect(item.wasChanged(<String>['price']), isTrue);
    expect(item.getDirty(), isEmpty);

    // the same value again is not a change
    await item.update(<String, dynamic>{
      'name': 'pencil',
      'price': '9.50',
      'label': 8.25,
    });
    expect(item.getChanges(), <String, dynamic>{'name': 'pencil'});

    await item.increment('price');
    expect(item.price, 10.5);
    expect(item.getDirty(), isEmpty);

    item.forceFill(<String, dynamic>{'price': 10, 'amount': '1.5'});
    expect(item.price, 10.0);
    expect(item.amount, 1.5);
    expect(
      () => item.forceFill(<String, dynamic>{'price': 'abc'}),
      throwsArgumentError,
    );
    expect(
      () => item.forceFill(<String, dynamic>{'label': true}),
      throwsArgumentError,
    );
  });

  test('a value that is no number and no text throws', () {
    for (Object bad in <Object>[true, DateTime(2026)]) {
      for (String column in <String>['name', 'price', 'amount']) {
        expect(
          () =>
              PricedItem().fromMap(<String, dynamic>{'cost': 1.0, column: bad}),
          throwsA(isA<TypeError>()),
          reason: '$column: $bad',
        );
      }
    }
    for (String column in <String>['price', 'amount']) {
      expect(
        () =>
            PricedItem().fromMap(<String, dynamic>{'cost': 1.0, column: 'abc'}),
        throwsFormatException,
      );
    }
    expect(
      () => PricedItem().fromMap(<String, dynamic>{}),
      throwsA(isA<TypeError>()),
    );
  });

  group('a text column |', () {
    setUp(() async {
      await Schema().dropIfExists('loose_item');
      await Schema().create('loose_item', (Table table) {
        table.id();
        for (String name in <String>[
          'code',
          'other',
          'total',
          'digits',
          'title',
          'ratio',
          'amount',
        ]) {
          table.string(name).nullable();
        }
      });
    });

    tearDown(() => Schema().dropIfExists('loose_item'));

    Future<LooseItem> read(Map<String, dynamic> row) async {
      await QueryBuilder.table('loose_item').insert(row);
      return (await LooseItem().getFirst())!;
    }

    Future<Map<String, dynamic>> stored() async =>
        (await QueryBuilder.table('loose_item').get()).first;

    test('a dynamic or Object field: a number over a text', () async {
      for (String text in <String>['007', '0x10', '5']) {
        await QueryBuilder.table('loose_item').whereRaw('1 = 1').delete();
        LooseItem item = await read(<String, dynamic>{
          'code': text,
          'other': text,
        });
        expect(item.getDirty(), isEmpty);
        num value = num.parse(text);
        item
          ..code = value
          ..other = value;
        expect(item.getDirty(), <String, dynamic>{
          'code': value,
          'other': value,
        });
        await item.save();
        expect((await stored())['code'], '$value');
        expect((await stored())['other'], '$value');
      }
    });

    test('a cast and a beforeSave are written as before', () async {
      LooseItem item = await read(<String, dynamic>{
        'total': '007',
        'digits': '007',
      });
      expect(item.total, 7);
      expect(item.digits, '007');
      expect(item.getDirty(), containsPair('total', 7));
      item.title = 'a';
      await item.save();
      expect((await stored())['total'], '7');
      expect((await stored())['digits'], '7');
    });

    test('only a plain number text is the same as a number', () async {
      LooseItem item = await read(<String, dynamic>{
        'ratio': '1.50',
        'amount': '9007199254740993',
      });
      expect(item.ratio, 1.5);
      expect(item.amount, 9007199254740993);
      expect(item.getDirty(), isEmpty);

      await QueryBuilder.table('loose_item').whereRaw('1 = 1').delete();
      item = await read(<String, dynamic>{'ratio': ' 1.5 ', 'amount': '0x10'});
      expect(item.getDirty(), <String, dynamic>{'ratio': 1.5, 'amount': 16});
    });
  });
}
