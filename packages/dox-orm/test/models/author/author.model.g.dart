// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'author.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class AuthorGenerator extends Model<Author>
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

  Author query() => Author();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'code',
    'created_at',
    'updated_at',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'books': getBooks,
    'firstBook': getFirstBook,
    'tags': getTags,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'books': queryBooks,
    'firstBook': queryFirstBook,
    'tags': queryTags,
  };

  static Future<void> getBooks(List<Model<Author>> list) async {
    var result = await getHasMany<Author, Book>(queryBooks(list), list);
    for (dynamic i in list) {
      i.books = result[i.tempIdValue.toString()] ?? <Book>[];
    }
  }

  static Book? queryBooks(List<Model<Author>> list) {
    return hasMany<Author, Book>(
      list,
      () => Book(),
      foreignKey: 'author_code',
      localKey: 'code',
    );
  }

  static Future<void> getFirstBook(List<Model<Author>> list) async {
    var result = await getHasOne<Author, Book>(queryFirstBook(list), list);
    for (dynamic i in list) {
      i.firstBook = result[i.tempIdValue.toString()];
    }
  }

  static Book? queryFirstBook(List<Model<Author>> list) {
    return hasOne<Author, Book>(
      list,
      () => Book(),
      foreignKey: 'author_code',
      localKey: 'code',
    );
  }

  static Future<void> getTags(List<Model<Author>> list) async {
    var result = await getManyToMany<Author, Tag>(queryTags(list), list);
    for (dynamic i in list) {
      i.tags = result[i.tempIdValue.toString()] ?? <Tag>[];
    }
  }

  static Tag? queryTags(List<Model<Author>> list) {
    return manyToMany<Author, Tag>(
      list,
      () => Tag(),
      localKey: 'code',
      pivotForeignKey: 'author_code',
      pivotTable: 'author_tag',
    );
  }

  @override
  Author fromMap(Map<String, dynamic> m) => Author()
    ..id = m['id'] as int?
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
    Author instance = this as Author;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'code': instance.code,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Author instance = this as Author;
    switch (column) {
      case 'id':
        return instance.id;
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
    Author instance = i as Author;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('books')) {
      map['books'] = toMap(instance.books);
    }
    if (preload.contains('firstBook')) {
      map['first_book'] = toMap(instance.firstBook);
    }
    if (preload.contains('tags')) {
      map['tags'] = toMap(instance.tags);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Author instance = this as Author;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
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
  bool $copyColumnsFrom(Model<Author> other) {
    Author o = other as Author;
    (this as Author)
      ..id = o.id
      ..code = o.code
      ..createdAt = o.createdAt
      ..updatedAt = o.updatedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Author) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Author instance = this as Author;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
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
    if (preload.contains('books') && (all || !hide.contains('books'))) {
      w.key('books');
      w.value(instance.books);
    }
    if (preload.contains('firstBook') &&
        (all || !hide.contains('first_book'))) {
      w.key('first_book');
      w.value(instance.firstBook);
    }
    if (preload.contains('tags') && (all || !hide.contains('tags'))) {
      w.key('tags');
      w.value(instance.tags);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Author || hide.contains(key)) {
      return missing;
    }
    Author instance = this as Author;
    switch (key) {
      case 'id':
        return instance.id;
      case 'code':
        return instance.code;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
      case 'books':
        return getPreload().contains('books') ? toMap(instance.books) : missing;
      case 'first_book':
        return getPreload().contains('firstBook')
            ? toMap(instance.firstBook)
            : missing;
      case 'tags':
        return getPreload().contains('tags') ? toMap(instance.tags) : missing;
    }
    return missing;
  }
}
