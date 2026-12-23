// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'loose_item.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class LooseItemGenerator extends Model<LooseItem> {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'loose_item';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  LooseItem query() => LooseItem();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'code',
    'other',
    'total',
    'digits',
    'title',
    'ratio',
    'amount',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher =>
      const <String, Function>{};

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{};

  static const _totalCast = TextNumberCast();

  @override
  LooseItem fromMap(Map<String, dynamic> m) => LooseItem()
    ..id = m['id'] as int?
    ..code = m['code'] as dynamic
    ..other = m['other'] as Object?
    ..total = _totalCast.get(m['total'])
    ..digits = switch (m['digits']) {
      String v => v,
      null => null,
      num v => '$v',
      Object? v => v as String?,
    }
    ..title = switch (m['title']) {
      String v => v,
      null => null,
      num v => '$v',
      Object? v => v as String?,
    }
    ..ratio = switch (m['ratio']) {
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
    };
  @override
  Map<String, dynamic> columnsToMap() {
    LooseItem instance = this as LooseItem;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'code': instance.code,
      'other': instance.other,
      'total': _totalCast.set(instance.total),
      'digits': instance.digits,
      'title': instance.title,
      'ratio': instance.ratio,
      'amount': instance.amount,
    };
    map['digits'] = LooseItem.toNumber(map);

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    LooseItem instance = this as LooseItem;
    switch (column) {
      case 'id':
        return instance.id;
      case 'code':
        return instance.code;
      case 'other':
        return instance.other;
      case 'total':
        return _totalCast.set(instance.total);
      case 'title':
        return instance.title;
      case 'ratio':
        return instance.ratio;
      case 'amount':
        return instance.amount;
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    LooseItem instance = i as LooseItem;
    Map<String, dynamic> map = instance.columnsToMap();

    return map;
  }

  @override
  Map<String, Type> get $decimalColumns => const <String, Type>{
    'digits': String,
    'title': String,
    'ratio': double,
    'amount': num,
  };

  @override
  bool setColumnValue(String column, dynamic value) {
    LooseItem instance = this as LooseItem;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'code':
        instance.code = value;
        return true;
      case 'other':
        instance.other = value;
        return true;
      case 'total':
        if (value is! num?) return false;
        instance.total = value;
        return true;
      case 'digits':
        if (value is num) value = '$value';
        if (value is! String?) return false;
        instance.digits = value;
        return true;
      case 'title':
        if (value is num) value = '$value';
        if (value is! String?) return false;
        instance.title = value;
        return true;
      case 'ratio':
        if (value is String) {
          value = double.tryParse(value) ?? value;
        } else if (value is num) {
          value = value.toDouble();
        }
        if (value is! double?) return false;
        instance.ratio = value;
        return true;
      case 'amount':
        if (value is String) value = num.tryParse(value) ?? value;
        if (value is! num?) return false;
        instance.amount = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<LooseItem> other) {
    LooseItem o = other as LooseItem;
    (this as LooseItem)
      ..id = o.id
      ..code = o.code
      ..other = o.other
      ..total = o.total
      ..digits = o.digits
      ..title = o.title
      ..ratio = o.ratio
      ..amount = o.amount;
    return true;
  }
}
