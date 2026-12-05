// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'owner.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class OwnerGenerator extends Model<Owner>
    implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'owners';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Owner query() => Owner();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>['id', 'name'];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'pets': getPets,
    'firstPet': getFirstPet,
    'clubs': getClubs,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'pets': queryPets,
    'firstPet': queryFirstPet,
    'clubs': queryClubs,
  };

  static Future<void> getPets(List<Model<Owner>> list) async {
    var result = await getHasMany<Owner, Pet>(queryPets(list), list);
    for (dynamic i in list) {
      i.pets = result[i.tempIdValue.toString()] ?? <Pet>[];
    }
  }

  static Pet? queryPets(List<Model<Owner>> list) {
    return hasMany<Owner, Pet>(list, () => Pet());
  }

  static Future<void> getFirstPet(List<Model<Owner>> list) async {
    var result = await getHasOne<Owner, Pet>(queryFirstPet(list), list);
    for (dynamic i in list) {
      i.firstPet = result[i.tempIdValue.toString()];
    }
  }

  static Pet? queryFirstPet(List<Model<Owner>> list) {
    return hasOne<Owner, Pet>(list, () => Pet());
  }

  static Future<void> getClubs(List<Model<Owner>> list) async {
    var result = await getManyToMany<Owner, Club>(queryClubs(list), list);
    for (dynamic i in list) {
      i.clubs = result[i.tempIdValue.toString()] ?? <Club>[];
    }
  }

  static Club? queryClubs(List<Model<Owner>> list) {
    return manyToMany<Owner, Club>(list, () => Club());
  }

  @override
  Owner fromMap(Map<String, dynamic> m) => Owner()
    ..id = m['id'] as int?
    ..name = m['name'] as String?;
  @override
  Map<String, dynamic> columnsToMap() {
    Owner instance = this as Owner;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Owner instance = this as Owner;
    switch (column) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Owner instance = i as Owner;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('pets')) {
      map['pets'] = toMap(instance.pets);
    }
    if (preload.contains('firstPet')) {
      map['first_pet'] = toMap(instance.firstPet);
    }
    if (preload.contains('clubs')) {
      map['clubs'] = toMap(instance.clubs);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Owner instance = this as Owner;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'name':
        if (value is! String?) return false;
        instance.name = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<Owner> other) {
    Owner o = other as Owner;
    (this as Owner)
      ..id = o.id
      ..name = o.name;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Owner) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Owner instance = this as Owner;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('name')) {
      w.key('name');
      w.string(instance.name);
    }
    List<String> preload = getPreload();
    if (preload.contains('pets') && (all || !hide.contains('pets'))) {
      w.key('pets');
      w.value(instance.pets);
    }
    if (preload.contains('firstPet') && (all || !hide.contains('first_pet'))) {
      w.key('first_pet');
      w.value(instance.firstPet);
    }
    if (preload.contains('clubs') && (all || !hide.contains('clubs'))) {
      w.key('clubs');
      w.value(instance.clubs);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Owner || hide.contains(key)) {
      return missing;
    }
    Owner instance = this as Owner;
    switch (key) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'pets':
        return getPreload().contains('pets') ? toMap(instance.pets) : missing;
      case 'first_pet':
        return getPreload().contains('firstPet')
            ? toMap(instance.firstPet)
            : missing;
      case 'clubs':
        return getPreload().contains('clubs') ? toMap(instance.clubs) : missing;
    }
    return missing;
  }
}

// ignore_for_file: always_specify_types

class PetGenerator extends Model<Pet> implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'pets';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Pet query() => Pet();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>['id', 'name', 'owner_id'];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'owner': getOwner,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'owner': queryOwner,
  };

  static Future<void> getOwner(List<Model<Pet>> list) async {
    var result = await getBelongsTo<Pet, Owner>(queryOwner(list), list);
    for (dynamic i in list) {
      i.owner = result[i.tempIdValue.toString()];
    }
  }

  static Owner? queryOwner(List<Model<Pet>> list) {
    return belongsTo<Pet, Owner>(list, () => Owner(), relation: 'owner');
  }

  @override
  Pet fromMap(Map<String, dynamic> m) => Pet()
    ..id = m['id'] as int?
    ..name = m['name'] as String?
    ..ownerId = m['owner_id'] as int?;
  @override
  Map<String, dynamic> columnsToMap() {
    Pet instance = this as Pet;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'owner_id': instance.ownerId,
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Pet instance = this as Pet;
    switch (column) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'owner_id':
        return instance.ownerId;
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Pet instance = i as Pet;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('owner')) {
      map['owner'] = toMap(instance.owner);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Pet instance = this as Pet;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'name':
        if (value is! String?) return false;
        instance.name = value;
        return true;
      case 'owner_id':
        if (value is! int?) return false;
        instance.ownerId = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<Pet> other) {
    Pet o = other as Pet;
    (this as Pet)
      ..id = o.id
      ..name = o.name
      ..ownerId = o.ownerId;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Pet) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Pet instance = this as Pet;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('name')) {
      w.key('name');
      w.string(instance.name);
    }
    if (all || !hide.contains('owner_id')) {
      w.key('owner_id');
      w.integer(instance.ownerId);
    }
    List<String> preload = getPreload();
    if (preload.contains('owner') && (all || !hide.contains('owner'))) {
      w.key('owner');
      w.value(instance.owner);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Pet || hide.contains(key)) {
      return missing;
    }
    Pet instance = this as Pet;
    switch (key) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'owner_id':
        return instance.ownerId;
      case 'owner':
        return getPreload().contains('owner') ? toMap(instance.owner) : missing;
    }
    return missing;
  }
}

// ignore_for_file: always_specify_types

class ClubGenerator extends Model<Club> implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'clubs';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Club query() => Club();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>['id', 'name'];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher =>
      const <String, Function>{};

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{};

  @override
  Club fromMap(Map<String, dynamic> m) => Club()
    ..id = m['id'] as int?
    ..name = m['name'] as String?;
  @override
  Map<String, dynamic> columnsToMap() {
    Club instance = this as Club;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Club instance = this as Club;
    switch (column) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Club instance = i as Club;
    Map<String, dynamic> map = instance.columnsToMap();

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Club instance = this as Club;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'name':
        if (value is! String?) return false;
        instance.name = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<Club> other) {
    Club o = other as Club;
    (this as Club)
      ..id = o.id
      ..name = o.name;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Club) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Club instance = this as Club;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('name')) {
      w.key('name');
      w.string(instance.name);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Club || hide.contains(key)) {
      return missing;
    }
    Club instance = this as Club;
    switch (key) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
    }
    return missing;
  }
}
