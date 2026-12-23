// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'priced_item.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class PricedItemGenerator extends Model<PricedItem>
    implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'priced_item';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  PricedItem query() => PricedItem();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'name',
    'price',
    'amount',
    'label',
    'cost',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher =>
      const <String, Function>{};

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{};

  @override
  PricedItem fromMap(Map<String, dynamic> m) => PricedItem()
    ..id = m['id'] as int?
    ..name = switch (m['name']) {
      String v => v,
      null => null,
      num v => '$v',
      Object? v => v as String?,
    }
    ..price = switch (m['price']) {
      double v => v,
      null => null,
      num v => v.toDouble(),
      String v => double.parse(v),
      Object? v => v as double?,
    }
    ..amount = switch (m['amount']) {
      num v => v,
      null => null,
      String v => num.parse(v),
      Object? v => v as num?,
    }
    ..label = switch (m['label']) {
      String v => v,
      null => null,
      num v => '$v',
      Object? v => v as String?,
    }
    ..cost = switch (m['cost']) {
      double v => v,
      num v => v.toDouble(),
      String v => double.parse(v),
      Object? v => v as double,
    };
  @override
  Map<String, dynamic> columnsToMap() {
    PricedItem instance = this as PricedItem;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'price': instance.price,
      'amount': instance.amount,
      'label': instance.label,
      'cost': instance.cost,
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    PricedItem instance = this as PricedItem;
    switch (column) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'price':
        return instance.price;
      case 'amount':
        return instance.amount;
      case 'label':
        return instance.label;
      case 'cost':
        return instance.cost;
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    PricedItem instance = i as PricedItem;
    Map<String, dynamic> map = instance.columnsToMap();

    return map;
  }

  @override
  Map<String, Type> get $decimalColumns => const <String, Type>{
    'name': String,
    'price': double,
    'amount': num,
    'label': String,
    'cost': double,
  };

  @override
  bool setColumnValue(String column, dynamic value) {
    PricedItem instance = this as PricedItem;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'name':
        if (value is num) value = '$value';
        if (value is! String?) return false;
        instance.name = value;
        return true;
      case 'price':
        if (value is String) {
          value = double.tryParse(value) ?? value;
        } else if (value is num) {
          value = value.toDouble();
        }
        if (value is! double?) return false;
        instance.price = value;
        return true;
      case 'amount':
        if (value is String) value = num.tryParse(value) ?? value;
        if (value is! num?) return false;
        instance.amount = value;
        return true;
      case 'label':
        if (value is num) value = '$value';
        if (value is! String?) return false;
        instance.label = value;
        return true;
      case 'cost':
        if (value is String) {
          value = double.tryParse(value) ?? value;
        } else if (value is num) {
          value = value.toDouble();
        }
        if (value is! double) return false;
        instance.cost = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<PricedItem> other) {
    PricedItem o = other as PricedItem;
    (this as PricedItem)
      ..id = o.id
      ..name = o.name
      ..price = o.price
      ..amount = o.amount
      ..label = o.label
      ..cost = o.cost;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != PricedItem) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    PricedItem instance = this as PricedItem;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('name')) {
      w.key('name');
      w.string(instance.name);
    }
    if (all || !hide.contains('price')) {
      w.key('price');
      w.value(instance.price);
    }
    if (all || !hide.contains('amount')) {
      w.key('amount');
      w.value(instance.amount);
    }
    if (all || !hide.contains('label')) {
      w.key('label');
      w.string(instance.label);
    }
    if (all || !hide.contains('cost')) {
      w.key('cost');
      w.value(instance.cost);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != PricedItem || hide.contains(key)) {
      return missing;
    }
    PricedItem instance = this as PricedItem;
    switch (key) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'price':
        return instance.price;
      case 'amount':
        return instance.amount;
      case 'label':
        return instance.label;
      case 'cost':
        return instance.cost;
    }
    return missing;
  }
}
