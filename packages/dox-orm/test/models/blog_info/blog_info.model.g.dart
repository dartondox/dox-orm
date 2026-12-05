// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'blog_info.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class BlogInfoGenerator extends Model<BlogInfo>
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

  BlogInfo query() => BlogInfo();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'info',
    'blog_id',
    'created_at',
    'updated_at',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'blog': getBlog,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'blog': queryBlog,
  };

  static Future<void> getBlog(List<Model<BlogInfo>> list) async {
    var result = await getBelongsTo<BlogInfo, Blog>(queryBlog(list), list);
    for (dynamic i in list) {
      i.blog = result[i.tempIdValue.toString()];
    }
  }

  static Blog? queryBlog(List<Model<BlogInfo>> list) {
    return belongsTo<BlogInfo, Blog>(
      list,
      () => Blog(),
      relation: 'blog',
      onQuery: BlogInfo.onQuery,
    );
  }

  @override
  BlogInfo fromMap(Map<String, dynamic> m) => BlogInfo()
    ..id = m['id'] as int?
    ..info = m['info'] as Map<String, dynamic>?
    ..blogId = m['blog_id'] as int?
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
    BlogInfo instance = this as BlogInfo;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'info': instance.info,
      'blog_id': instance.blogId,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    BlogInfo instance = this as BlogInfo;
    switch (column) {
      case 'id':
        return instance.id;
      case 'info':
        return instance.info;
      case 'blog_id':
        return instance.blogId;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    BlogInfo instance = i as BlogInfo;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('blog')) {
      map['blog'] = toMap(instance.blog);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    BlogInfo instance = this as BlogInfo;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'info':
        if (value is! Map<String, dynamic>?) return false;
        instance.info = value;
        return true;
      case 'blog_id':
        if (value is! int?) return false;
        instance.blogId = value;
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
  bool $copyColumnsFrom(Model<BlogInfo> other) {
    BlogInfo o = other as BlogInfo;
    (this as BlogInfo)
      ..id = o.id
      ..info = o.info
      ..blogId = o.blogId
      ..createdAt = o.createdAt
      ..updatedAt = o.updatedAt;
    return true;
  }

  @override
  void setComputedValues(Map<String, dynamic> map) {
    BlogInfo instance = this as BlogInfo;
    map['has_info'] = instance.hasInfo;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != BlogInfo) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    BlogInfo instance = this as BlogInfo;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('info')) {
      w.key('info');
      w.value(instance.info);
    }
    if (all || !hide.contains('blog_id')) {
      w.key('blog_id');
      w.integer(instance.blogId);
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
    if (preload.contains('blog') && (all || !hide.contains('blog'))) {
      w.key('blog');
      w.value(instance.blog);
    }
    if (all || !hide.contains('has_info')) {
      w.key('has_info');
      w.value(instance.hasInfo);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != BlogInfo || hide.contains(key)) {
      return missing;
    }
    BlogInfo instance = this as BlogInfo;
    switch (key) {
      case 'id':
        return instance.id;
      case 'info':
        return instance.info;
      case 'blog_id':
        return instance.blogId;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
      case 'blog':
        return getPreload().contains('blog') ? toMap(instance.blog) : missing;
      case 'has_info':
        return instance.hasInfo;
    }
    return missing;
  }
}
