// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class VideoGenerator extends Model<Video>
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

  Video query() => Video();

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
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'comments': queryComments,
  };

  static Future<void> getComments(List<Model<Video>> list) async {
    var result = await getMorphMany<Video, Comment>(queryComments(list), list);
    for (dynamic i in list) {
      i.comments = result[i.tempIdValue.toString()] ?? <Comment>[];
    }
  }

  static Comment? queryComments(List<Model<Video>> list) {
    return morphMany<Video, Comment>(
      list,
      () => Comment(),
      name: 'commentable',
      typeColumn: 'commentable_type',
      idColumn: 'commentable_id',
    );
  }

  @override
  Video fromMap(Map<String, dynamic> m) => Video()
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
    Video instance = this as Video;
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
    Video instance = this as Video;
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
    Video instance = i as Video;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('comments')) {
      map['comments'] = toMap(instance.comments);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Video instance = this as Video;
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
  bool $copyColumnsFrom(Model<Video> other) {
    Video o = other as Video;
    (this as Video)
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
    if (hide == null || runtimeType != Video) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Video instance = this as Video;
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
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Video || hide.contains(key)) {
      return missing;
    }
    Video instance = this as Video;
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
    }
    return missing;
  }
}
