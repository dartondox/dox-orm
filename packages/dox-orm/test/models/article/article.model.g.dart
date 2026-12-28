// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'article.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class ArticleGenerator extends Model<Article>
    implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': 'created_at',
    'updated_at': 'updated_at',
  };

  @override
  String get tableName => 'embed_articles';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Article query() => Article();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'title',
    'body',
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
  ({String text, String vector})? get $embed =>
      const (text: 'body', vector: 'body_vector');

  /// makes the vector of each row that has a text and no vector yet, and
  /// returns how many rows got one
  Future<int> embedMissing() => $embedMissing();

  @override
  Article fromMap(Map<String, dynamic> m) => Article()
    ..id = m['id'] as int?
    ..title = switch (m['title']) {
      String v => v,
      null => null,
      num v => '$v',
      Object? v => v as String?,
    }
    ..body = switch (m['body']) {
      String v => v,
      null => null,
      num v => '$v',
      Object? v => v as String?,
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
    Article instance = this as Article;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'body': instance.body,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Article instance = this as Article;
    switch (column) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'body':
        return instance.body;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Article instance = i as Article;
    Map<String, dynamic> map = instance.columnsToMap();

    return map;
  }

  @override
  Map<String, Type> get $decimalColumns => const <String, Type>{
    'title': String,
    'body': String,
  };

  @override
  bool setColumnValue(String column, dynamic value) {
    Article instance = this as Article;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'title':
        if (value is num) value = '$value';
        if (value is! String?) return false;
        instance.title = value;
        return true;
      case 'body':
        if (value is num) value = '$value';
        if (value is! String?) return false;
        instance.body = value;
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
  bool $copyColumnsFrom(Model<Article> other) {
    Article o = other as Article;
    (this as Article)
      ..id = o.id
      ..title = o.title
      ..body = o.body
      ..createdAt = o.createdAt
      ..updatedAt = o.updatedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Article) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Article instance = this as Article;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('title')) {
      w.key('title');
      w.string(instance.title);
    }
    if (all || !hide.contains('body')) {
      w.key('body');
      w.string(instance.body);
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
    if (hide == null || runtimeType != Article || hide.contains(key)) {
      return missing;
    }
    Article instance = this as Article;
    switch (key) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'body':
        return instance.body;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
    }
    return missing;
  }
}

extension ArticleScopes on QueryBuilder<Article> {
  /// the rows with the nearest meaning to [text] first. Add a limit().
  QueryBuilder<Article> search(String text) => $search('body_vector', text);
}
