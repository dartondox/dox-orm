// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scoped_post.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class ScopedPostGenerator extends Model<ScopedPost>
    implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  ScopedPost query() => ScopedPost();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'title',
    'published',
    'archived',
    'views',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher =>
      const <String, Function>{};

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{};

  static const _publishedCast = BoolCast();
  static const _archivedCast = BoolCast();

  @override
  Map<String, QueryBuilder<ScopedPost> Function(QueryBuilder<ScopedPost>)>
  get globalScopes => const {'visible': ScopedPost.visible};

  @override
  ScopedPost fromMap(Map<String, dynamic> m) => ScopedPost()
    ..id = m['id'] as int?
    ..title = m['title'] as String?
    ..published = _publishedCast.get(m['published'])
    ..archived = _archivedCast.get(m['archived'])
    ..views = m['views'] as int?;
  @override
  Map<String, dynamic> columnsToMap() {
    ScopedPost instance = this as ScopedPost;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'published': _publishedCast.set(instance.published),
      'archived': _archivedCast.set(instance.archived),
      'views': instance.views,
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    ScopedPost instance = this as ScopedPost;
    switch (column) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'published':
        return _publishedCast.set(instance.published);
      case 'archived':
        return _archivedCast.set(instance.archived);
      case 'views':
        return instance.views;
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    ScopedPost instance = i as ScopedPost;
    Map<String, dynamic> map = instance.columnsToMap();

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    ScopedPost instance = this as ScopedPost;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'title':
        if (value is! String?) return false;
        instance.title = value;
        return true;
      case 'published':
        if (value is! bool?) return false;
        instance.published = value;
        return true;
      case 'archived':
        if (value is! bool?) return false;
        instance.archived = value;
        return true;
      case 'views':
        if (value is! int?) return false;
        instance.views = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<ScopedPost> other) {
    ScopedPost o = other as ScopedPost;
    (this as ScopedPost)
      ..id = o.id
      ..title = o.title
      ..published = o.published
      ..archived = o.archived
      ..views = o.views;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != ScopedPost) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    ScopedPost instance = this as ScopedPost;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('title')) {
      w.key('title');
      w.string(instance.title);
    }
    if (all || !hide.contains('published')) {
      w.key('published');
      w.value(_publishedCast.set(instance.published));
    }
    if (all || !hide.contains('archived')) {
      w.key('archived');
      w.value(_archivedCast.set(instance.archived));
    }
    if (all || !hide.contains('views')) {
      w.key('views');
      w.integer(instance.views);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != ScopedPost || hide.contains(key)) {
      return missing;
    }
    ScopedPost instance = this as ScopedPost;
    switch (key) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'published':
        return _publishedCast.set(instance.published);
      case 'archived':
        return _archivedCast.set(instance.archived);
      case 'views':
        return instance.views;
    }
    return missing;
  }
}

extension ScopedPostScopes on QueryBuilder<ScopedPost> {
  QueryBuilder<ScopedPost> isPublished() => ScopedPost.isPublished(this);
  QueryBuilder<ScopedPost> minViews(int views, [String op = '>=']) =>
      ScopedPost.minViews(this, views, op);
  QueryBuilder<ScopedPost> titled({required String title, bool exact = true}) =>
      ScopedPost.titled(this, title: title, exact: exact);
}
