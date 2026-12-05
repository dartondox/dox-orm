// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'country.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class CountryGenerator extends Model<Country>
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

  Country query() => Country();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'name',
    'code',
    'created_at',
    'updated_at',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'letters': getLetters,
    'latestLetter': getLatestLetter,
    'lettersByCode': getLettersByCode,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'letters': queryLetters,
    'latestLetter': queryLatestLetter,
    'lettersByCode': queryLettersByCode,
  };

  static Future<void> getLetters(List<Model<Country>> list) async {
    var result = await getHasManyThrough<Country, Letter>(
      queryLetters(list),
      list,
    );
    for (dynamic i in list) {
      i.letters = result[i.tempIdValue.toString()] ?? <Letter>[];
    }
  }

  static Letter? queryLetters(List<Model<Country>> list) {
    return hasManyThrough<Country, Letter>(
      list,
      () => Letter(),
      through: () => Citizen(),
    );
  }

  static Future<void> getLatestLetter(List<Model<Country>> list) async {
    var result = await getHasOneThrough<Country, Letter>(
      queryLatestLetter(list),
      list,
    );
    for (dynamic i in list) {
      i.latestLetter = result[i.tempIdValue.toString()];
    }
  }

  static Letter? queryLatestLetter(List<Model<Country>> list) {
    return hasOneThrough<Country, Letter>(
      list,
      () => Letter(),
      through: () => Citizen(),
      onQuery: Country.newest,
    );
  }

  static Future<void> getLettersByCode(List<Model<Country>> list) async {
    var result = await getHasManyThrough<Country, Letter>(
      queryLettersByCode(list),
      list,
    );
    for (dynamic i in list) {
      i.lettersByCode = result[i.tempIdValue.toString()] ?? <Letter>[];
    }
  }

  static Letter? queryLettersByCode(List<Model<Country>> list) {
    return hasManyThrough<Country, Letter>(
      list,
      () => Letter(),
      through: () => Citizen(),
      foreignKey: 'home_code',
      localKey: 'code',
      throughForeignKey: 'writer_ref',
      throughLocalKey: 'ref',
    );
  }

  @override
  Country fromMap(Map<String, dynamic> m) => Country()
    ..id = m['id'] as int?
    ..name = m['name'] as String?
    ..code = m['code'] as String?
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
    Country instance = this as Country;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'code': instance.code,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Country instance = this as Country;
    switch (column) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'code':
        return instance.code;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Country instance = i as Country;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('letters')) {
      map['letters'] = toMap(instance.letters);
    }
    if (preload.contains('latestLetter')) {
      map['latest_letter'] = toMap(instance.latestLetter);
    }
    if (preload.contains('lettersByCode')) {
      map['letters_by_code'] = toMap(instance.lettersByCode);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Country instance = this as Country;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'name':
        if (value is! String?) return false;
        instance.name = value;
        return true;
      case 'code':
        if (value is! String?) return false;
        instance.code = value;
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
  bool $copyColumnsFrom(Model<Country> other) {
    Country o = other as Country;
    (this as Country)
      ..id = o.id
      ..name = o.name
      ..code = o.code
      ..createdAt = o.createdAt
      ..updatedAt = o.updatedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Country) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Country instance = this as Country;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('name')) {
      w.key('name');
      w.string(instance.name);
    }
    if (all || !hide.contains('code')) {
      w.key('code');
      w.string(instance.code);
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
    if (preload.contains('letters') && (all || !hide.contains('letters'))) {
      w.key('letters');
      w.value(instance.letters);
    }
    if (preload.contains('latestLetter') &&
        (all || !hide.contains('latest_letter'))) {
      w.key('latest_letter');
      w.value(instance.latestLetter);
    }
    if (preload.contains('lettersByCode') &&
        (all || !hide.contains('letters_by_code'))) {
      w.key('letters_by_code');
      w.value(instance.lettersByCode);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Country || hide.contains(key)) {
      return missing;
    }
    Country instance = this as Country;
    switch (key) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'code':
        return instance.code;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
      case 'letters':
        return getPreload().contains('letters')
            ? toMap(instance.letters)
            : missing;
      case 'latest_letter':
        return getPreload().contains('latestLetter')
            ? toMap(instance.latestLetter)
            : missing;
      case 'letters_by_code':
        return getPreload().contains('lettersByCode')
            ? toMap(instance.lettersByCode)
            : missing;
    }
    return missing;
  }
}
