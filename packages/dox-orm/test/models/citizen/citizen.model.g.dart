// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'citizen.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class CitizenGenerator extends Model<Citizen>
    with SoftDeletes<Citizen>
    implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': 'created_at',
    'updated_at': 'updated_at',
  };

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Citizen query() => Citizen();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'name',
    'country_id',
    'home_code',
    'ref',
    'manager_id',
    'deleted_at',
    'created_at',
    'updated_at',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'teamLetters': getTeamLetters,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'teamLetters': queryTeamLetters,
  };

  static Future<void> getTeamLetters(List<Model<Citizen>> list) async {
    var result = await getHasManyThrough<Citizen, Letter>(
      queryTeamLetters(list),
      list,
    );
    for (dynamic i in list) {
      i.teamLetters = result[i.tempIdValue.toString()] ?? <Letter>[];
    }
  }

  static Letter? queryTeamLetters(List<Model<Citizen>> list) {
    return hasManyThrough<Citizen, Letter>(
      list,
      () => Letter(),
      through: () => Citizen(),
      foreignKey: 'manager_id',
    );
  }

  @override
  Citizen fromMap(Map<String, dynamic> m) => Citizen()
    ..id = m['id'] as int?
    ..name = m['name'] as String?
    ..countryId = m['country_id'] as int?
    ..homeCode = m['home_code'] as String?
    ..ref = m['ref'] as String?
    ..managerId = m['manager_id'] as int?
    ..deletedAt = switch (m['deleted_at']) {
      DateTime? v => v,
      Object? v => DateTime.parse(v as String),
    }
    ..createdAt = switch (m['created_at']) {
      DateTime? v => v,
      Object? v => DateTime.parse(v as String),
    }
    ..updatedAt = switch (m['updated_at']) {
      DateTime? v => v,
      Object? v => DateTime.parse(v as String),
    };
  @override
  Map<String, dynamic> columnsToMap() {
    Citizen instance = this as Citizen;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'country_id': instance.countryId,
      'home_code': instance.homeCode,
      'ref': instance.ref,
      'manager_id': instance.managerId,
      'deleted_at': instance.deletedAt?.toIso8601String(),
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Citizen instance = this as Citizen;
    switch (column) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'country_id':
        return instance.countryId;
      case 'home_code':
        return instance.homeCode;
      case 'ref':
        return instance.ref;
      case 'manager_id':
        return instance.managerId;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Citizen instance = i as Citizen;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('teamLetters')) {
      map['team_letters'] = toMap(instance.teamLetters);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Citizen instance = this as Citizen;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'name':
        if (value is! String?) return false;
        instance.name = value;
        return true;
      case 'country_id':
        if (value is! int?) return false;
        instance.countryId = value;
        return true;
      case 'home_code':
        if (value is! String?) return false;
        instance.homeCode = value;
        return true;
      case 'ref':
        if (value is! String?) return false;
        instance.ref = value;
        return true;
      case 'manager_id':
        if (value is! int?) return false;
        instance.managerId = value;
        return true;
      case 'deleted_at':
        if (value is! DateTime?) return false;
        instance.deletedAt = value;
        return true;
      case 'created_at':
        if (value is! DateTime?) return false;
        instance.createdAt = value;
        return true;
      case 'updated_at':
        if (value is! DateTime?) return false;
        instance.updatedAt = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<Citizen> other) {
    Citizen o = other as Citizen;
    (this as Citizen)
      ..id = o.id
      ..name = o.name
      ..countryId = o.countryId
      ..homeCode = o.homeCode
      ..ref = o.ref
      ..managerId = o.managerId
      ..deletedAt = o.deletedAt
      ..createdAt = o.createdAt
      ..updatedAt = o.updatedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Citizen) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Citizen instance = this as Citizen;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('name')) {
      w.key('name');
      w.string(instance.name);
    }
    if (all || !hide.contains('country_id')) {
      w.key('country_id');
      w.integer(instance.countryId);
    }
    if (all || !hide.contains('home_code')) {
      w.key('home_code');
      w.string(instance.homeCode);
    }
    if (all || !hide.contains('ref')) {
      w.key('ref');
      w.string(instance.ref);
    }
    if (all || !hide.contains('manager_id')) {
      w.key('manager_id');
      w.integer(instance.managerId);
    }
    if (all || !hide.contains('deleted_at')) {
      w.key('deleted_at');
      w.dateTime(instance.deletedAt);
    }
    if (all || !hide.contains('created_at')) {
      w.key('created_at');
      w.dateTime(instance.createdAt);
    }
    if (all || !hide.contains('updated_at')) {
      w.key('updated_at');
      w.dateTime(instance.updatedAt);
    }
    List<String> preload = getPreload();
    if (preload.contains('teamLetters') &&
        (all || !hide.contains('team_letters'))) {
      w.key('team_letters');
      w.value(instance.teamLetters);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Citizen || hide.contains(key)) {
      return missing;
    }
    Citizen instance = this as Citizen;
    switch (key) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'country_id':
        return instance.countryId;
      case 'home_code':
        return instance.homeCode;
      case 'ref':
        return instance.ref;
      case 'manager_id':
        return instance.managerId;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
      case 'team_letters':
        return getPreload().contains('teamLetters')
            ? toMap(instance.teamLetters)
            : missing;
    }
    return missing;
  }
}
