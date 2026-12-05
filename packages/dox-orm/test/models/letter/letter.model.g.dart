// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'letter.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class LetterGenerator extends Model<Letter>
    with SoftDeletes<Letter>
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

  Letter query() => Letter();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'title',
    'citizen_id',
    'writer_ref',
    'deleted_at',
    'created_at',
    'updated_at',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher =>
      const <String, Function>{};

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{};

  @override
  Letter fromMap(Map<String, dynamic> m) => Letter()
    ..id = m['id'] as int?
    ..title = m['title'] as String?
    ..citizenId = m['citizen_id'] as int?
    ..writerRef = m['writer_ref'] as String?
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
    Letter instance = this as Letter;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'citizen_id': instance.citizenId,
      'writer_ref': instance.writerRef,
      'deleted_at': instance.deletedAt?.toIso8601String(),
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Letter instance = this as Letter;
    switch (column) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'citizen_id':
        return instance.citizenId;
      case 'writer_ref':
        return instance.writerRef;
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
    Letter instance = i as Letter;
    Map<String, dynamic> map = instance.columnsToMap();

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Letter instance = this as Letter;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'title':
        if (value is! String?) return false;
        instance.title = value;
        return true;
      case 'citizen_id':
        if (value is! int?) return false;
        instance.citizenId = value;
        return true;
      case 'writer_ref':
        if (value is! String?) return false;
        instance.writerRef = value;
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
  bool $copyColumnsFrom(Model<Letter> other) {
    Letter o = other as Letter;
    (this as Letter)
      ..id = o.id
      ..title = o.title
      ..citizenId = o.citizenId
      ..writerRef = o.writerRef
      ..deletedAt = o.deletedAt
      ..createdAt = o.createdAt
      ..updatedAt = o.updatedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Letter) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Letter instance = this as Letter;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('title')) {
      w.key('title');
      w.string(instance.title);
    }
    if (all || !hide.contains('citizen_id')) {
      w.key('citizen_id');
      w.integer(instance.citizenId);
    }
    if (all || !hide.contains('writer_ref')) {
      w.key('writer_ref');
      w.string(instance.writerRef);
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
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Letter || hide.contains(key)) {
      return missing;
    }
    Letter instance = this as Letter;
    switch (key) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'citizen_id':
        return instance.citizenId;
      case 'writer_ref':
        return instance.writerRef;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
    }
    return missing;
  }
}
