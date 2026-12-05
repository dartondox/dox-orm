// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'artist.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class ArtistGenerator extends Model<Artist>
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

  Artist query() => Artist();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'name',
    'created_at',
    'updated_at',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'songs': getSongs,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'songs': querySongs,
  };

  static Future<void> getSongs(List<Model<Artist>> list) async {
    var result = await getManyToMany<Artist, Song>(querySongs(list), list);
    for (dynamic i in list) {
      i.songs = result[i.tempIdValue.toString()] ?? <Song>[];
    }
  }

  static Song? querySongs(List<Model<Artist>> list) {
    return manyToMany<Artist, Song>(
      list,
      () => Song(),
      localKey: 'id',
      relatedKey: 'id',
      pivotForeignKey: 'artist_id',
      pivotRelatedForeignKey: 'song_id',
      pivotTable: 'artist_song',
      withPivot: const <String>['role'],
      withTimestamps: true,
      onQuery: Artist.onQuery,
    );
  }

  @override
  Artist fromMap(Map<String, dynamic> m) => Artist()
    ..id = m['id'] as int?
    ..name = m['name'] as String?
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
    Artist instance = this as Artist;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Artist instance = this as Artist;
    switch (column) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Artist instance = i as Artist;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('songs')) {
      map['songs'] = toMap(instance.songs);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Artist instance = this as Artist;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'name':
        if (value is! String?) return false;
        instance.name = value;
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
  bool $copyColumnsFrom(Model<Artist> other) {
    Artist o = other as Artist;
    (this as Artist)
      ..id = o.id
      ..name = o.name
      ..createdAt = o.createdAt
      ..updatedAt = o.updatedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Artist) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Artist instance = this as Artist;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('name')) {
      w.key('name');
      w.string(instance.name);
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
    if (preload.contains('songs') && (all || !hide.contains('songs'))) {
      w.key('songs');
      w.value(instance.songs);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Artist || hide.contains(key)) {
      return missing;
    }
    Artist instance = this as Artist;
    switch (key) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'created_at':
        return instance.createdAt?.toIso8601String();
      case 'updated_at':
        return instance.updatedAt?.toIso8601String();
      case 'songs':
        return getPreload().contains('songs') ? toMap(instance.songs) : missing;
    }
    return missing;
  }
}
