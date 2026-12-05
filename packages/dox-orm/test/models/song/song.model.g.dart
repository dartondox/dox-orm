// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'song.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class SongGenerator extends Model<Song> implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': 'created_at',
    'updated_at': 'updated_at',
  };

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Song query() => Song();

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
    'artists': getArtists,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'artists': queryArtists,
  };

  static Future<void> getArtists(List<Model<Song>> list) async {
    var result = await getManyToMany<Song, Artist>(queryArtists(list), list);
    for (dynamic i in list) {
      i.artists = result[i.tempIdValue.toString()] ?? <Artist>[];
    }
  }

  static Artist? queryArtists(List<Model<Song>> list) {
    return manyToMany<Song, Artist>(list, () => Artist());
  }

  @override
  Song fromMap(Map<String, dynamic> m) => Song()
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
    Song instance = this as Song;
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
    Song instance = this as Song;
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
    Song instance = i as Song;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('artists')) {
      map['artists'] = toMap(instance.artists);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Song instance = this as Song;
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
  bool $copyColumnsFrom(Model<Song> other) {
    Song o = other as Song;
    (this as Song)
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
    if (hide == null || runtimeType != Song) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Song instance = this as Song;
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
    if (preload.contains('artists') && (all || !hide.contains('artists'))) {
      w.key('artists');
      w.value(instance.artists);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Song || hide.contains(key)) {
      return missing;
    }
    Song instance = this as Song;
    switch (key) {
      case 'id':
        return instance.id;
      case 'title':
        return instance.title;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
      case 'artists':
        return getPreload().contains('artists')
            ? toMap(instance.artists)
            : missing;
    }
    return missing;
  }
}
