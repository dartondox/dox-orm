// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'doc.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class DocGenerator extends Model<Doc> implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'vector_docs';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Doc query() => Doc();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>['id', 'title', 'embedding'];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher =>
      const <String, Function>{};

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{};

  static const _embeddingCast = VectorCast();

  @override
  Doc fromMap(Map<String, dynamic> m) => Doc()
    ..id = m['id'] as int?
    ..title = m['title'] as String?
    ..embedding = _embeddingCast.get(m['embedding']);
  @override
  Map<String, dynamic> columnsToMap() {
    Doc instance = this as Doc;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'embedding': _embeddingCast.set(instance.embedding),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Doc instance = this as Doc;
    switch (column) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'embedding':
        return _embeddingCast.set(instance.embedding);
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Doc instance = i as Doc;
    Map<String, dynamic> map = instance.columnsToMap();

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Doc instance = this as Doc;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'title':
        if (value is! String?) return false;
        instance.title = value;
        return true;
      case 'embedding':
        if (value is! List<double>?) return false;
        instance.embedding = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<Doc> other) {
    Doc o = other as Doc;
    (this as Doc)
      ..id = o.id
      ..title = o.title
      ..embedding = o.embedding;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Doc) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Doc instance = this as Doc;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('title')) {
      w.key('title');
      w.string(instance.title);
    }
    if (all || !hide.contains('embedding')) {
      w.key('embedding');
      w.value(_embeddingCast.set(instance.embedding));
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Doc || hide.contains(key)) {
      return missing;
    }
    Doc instance = this as Doc;
    switch (key) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'embedding':
        return _embeddingCast.set(instance.embedding);
    }
    return missing;
  }
}
