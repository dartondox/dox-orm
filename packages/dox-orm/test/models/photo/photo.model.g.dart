// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'photo.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class PhotoGenerator extends Model<Photo>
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

  Photo query() => Photo();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'title',
    'created_at',
    'updated_at',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'comments': getComments,
    'latestComment': getLatestComment,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'comments': queryComments,
    'latestComment': queryLatestComment,
  };

  static Future<void> getComments(List<Model<Photo>> list) async {
    var result = await getMorphMany<Photo, Comment>(queryComments(list), list);
    for (dynamic i in list) {
      i.comments = result[i.tempIdValue.toString()] ?? <Comment>[];
    }
  }

  static Comment? queryComments(List<Model<Photo>> list) {
    return morphMany<Photo, Comment>(
      list,
      () => Comment(),
      name: 'commentable',
    );
  }

  static Future<void> getLatestComment(List<Model<Photo>> list) async {
    var result = await getMorphOne<Photo, Comment>(
      queryLatestComment(list),
      list,
    );
    for (dynamic i in list) {
      i.latestComment = result[i.tempIdValue.toString()];
    }
  }

  static Comment? queryLatestComment(List<Model<Photo>> list) {
    return morphOne<Photo, Comment>(
      list,
      () => Comment(),
      name: 'commentable',
      onQuery: Photo.newest,
    );
  }

  @override
  Photo fromMap(Map<String, dynamic> m) => Photo()
    ..id = m['id'] as int?
    ..title = m['title'] as String?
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
    Photo instance = this as Photo;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Photo instance = this as Photo;
    switch (column) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Photo instance = i as Photo;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('comments')) {
      map['comments'] = toMap(instance.comments);
    }
    if (preload.contains('latestComment')) {
      map['latest_comment'] = toMap(instance.latestComment);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Photo instance = this as Photo;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'title':
        if (value is! String?) return false;
        instance.title = value;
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
  bool $copyColumnsFrom(Model<Photo> other) {
    Photo o = other as Photo;
    (this as Photo)
      ..id = o.id
      ..title = o.title
      ..createdAt = o.createdAt
      ..updatedAt = o.updatedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Photo) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Photo instance = this as Photo;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('title')) {
      w.key('title');
      w.string(instance.title);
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
    if (preload.contains('comments') && (all || !hide.contains('comments'))) {
      w.key('comments');
      w.value(instance.comments);
    }
    if (preload.contains('latestComment') &&
        (all || !hide.contains('latest_comment'))) {
      w.key('latest_comment');
      w.value(instance.latestComment);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Photo || hide.contains(key)) {
      return missing;
    }
    Photo instance = this as Photo;
    switch (key) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
      case 'comments':
        return getPreload().contains('comments')
            ? toMap(instance.comments)
            : missing;
      case 'latest_comment':
        return getPreload().contains('latestComment')
            ? toMap(instance.latestComment)
            : missing;
    }
    return missing;
  }
}
