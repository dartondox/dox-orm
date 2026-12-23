import 'package:dox_orm/dox_orm.dart';
import 'package:test/test.dart';

import 'connection.dart';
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
}
