// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'comment.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class CommentGenerator extends Model<Comment>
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

  Comment query() => Comment();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'body',
    'commentable_id',
    'commentable_type',
    'created_at',
    'updated_at',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'commentable': getCommentable,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'commentable': queryCommentable,
  };

  static Future<void> getCommentable(List<Model<Comment>> list) async {
    var result = await getMorphTo<Comment, Model<dynamic>>(
      queryCommentable(list),
      list,
    );
    for (dynamic i in list) {
      i.commentable = result[i.tempIdValue.toString()];
    }
  }

  static Model<dynamic>? queryCommentable(List<Model<Comment>> list) {
    return morphTo<Comment, Model<dynamic>>(list, name: 'commentable');
  }

  @override
  Comment fromMap(Map<String, dynamic> m) => Comment()
    ..id = m['id'] as int?
    ..body = m['body'] as String?
    ..commentableId = m['commentable_id'] as int?
    ..commentableType = m['commentable_type'] as String?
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
    Comment instance = this as Comment;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'body': instance.body,
      'commentable_id': instance.commentableId,
      'commentable_type': instance.commentableType,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Comment instance = this as Comment;
    switch (column) {
      case 'id':
        return instance.id;
      case 'body':
        return instance.body;
      case 'commentable_id':
        return instance.commentableId;
      case 'commentable_type':
        return instance.commentableType;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Comment instance = i as Comment;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('commentable')) {
      map['commentable'] = toMap(instance.commentable);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Comment instance = this as Comment;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'body':
        if (value is! String?) return false;
        instance.body = value;
        return true;
      case 'commentable_id':
        if (value is! int?) return false;
        instance.commentableId = value;
        return true;
      case 'commentable_type':
        if (value is! String?) return false;
        instance.commentableType = value;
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
  bool $copyColumnsFrom(Model<Comment> other) {
    Comment o = other as Comment;
    (this as Comment)
      ..id = o.id
      ..body = o.body
      ..commentableId = o.commentableId
      ..commentableType = o.commentableType
      ..createdAt = o.createdAt
      ..updatedAt = o.updatedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Comment) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Comment instance = this as Comment;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('body')) {
      w.key('body');
      w.string(instance.body);
    }
    if (all || !hide.contains('commentable_id')) {
      w.key('commentable_id');
      w.integer(instance.commentableId);
    }
    if (all || !hide.contains('commentable_type')) {
      w.key('commentable_type');
      w.string(instance.commentableType);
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
    if (preload.contains('commentable') &&
        (all || !hide.contains('commentable'))) {
      w.key('commentable');
      w.value(instance.commentable);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Comment || hide.contains(key)) {
      return missing;
    }
    Comment instance = this as Comment;
    switch (key) {
      case 'id':
        return instance.id;
      case 'body':
        return instance.body;
      case 'commentable_id':
        return instance.commentableId;
      case 'commentable_type':
        return instance.commentableType;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
      case 'commentable':
        return getPreload().contains('commentable')
            ? toMap(instance.commentable)
            : missing;
    }
    return missing;
  }
}
