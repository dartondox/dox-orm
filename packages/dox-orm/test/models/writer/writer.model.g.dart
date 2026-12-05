// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'writer.model.dart';

// **************************************************************************
// Generator: DoxModelBuilder
// **************************************************************************

// ignore_for_file: always_specify_types

class WriterGenerator extends Model<Writer>
    with SoftDeletes<Writer>
    implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'writers';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Writer query() => Writer();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>['id', 'name', 'deleted_at'];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'articles': getArticles,
    'firstArticle': getFirstArticle,
    'publishedArticles': getPublishedArticles,
    'topics': getTopics,
    'remarkedArticles': getRemarkedArticles,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'articles': queryArticles,
    'firstArticle': queryFirstArticle,
    'publishedArticles': queryPublishedArticles,
    'topics': queryTopics,
    'remarkedArticles': queryRemarkedArticles,
  };

  static Future<void> getArticles(List<Model<Writer>> list) async {
    var result = await getHasMany<Writer, Article>(queryArticles(list), list);
    for (dynamic i in list) {
      i.articles = result[i.tempIdValue.toString()] ?? <Article>[];
    }
  }

  static Article? queryArticles(List<Model<Writer>> list) {
    return hasMany<Writer, Article>(list, () => Article());
  }

  static Future<void> getFirstArticle(List<Model<Writer>> list) async {
    var result = await getHasOne<Writer, Article>(
      queryFirstArticle(list),
      list,
    );
    for (dynamic i in list) {
      i.firstArticle = result[i.tempIdValue.toString()];
    }
  }

  static Article? queryFirstArticle(List<Model<Writer>> list) {
    return hasOne<Writer, Article>(list, () => Article());
  }

  static Future<void> getPublishedArticles(List<Model<Writer>> list) async {
    var result = await getHasMany<Writer, Article>(
      queryPublishedArticles(list),
      list,
    );
    for (dynamic i in list) {
      i.publishedArticles = result[i.tempIdValue.toString()] ?? <Article>[];
    }
  }

  static Article? queryPublishedArticles(List<Model<Writer>> list) {
    return hasMany<Writer, Article>(
      list,
      () => Article(),
      onQuery: Writer.onlyPublished,
    );
  }

  static Future<void> getTopics(List<Model<Writer>> list) async {
    var result = await getManyToMany<Writer, Topic>(queryTopics(list), list);
    for (dynamic i in list) {
      i.topics = result[i.tempIdValue.toString()] ?? <Topic>[];
    }
  }

  static Topic? queryTopics(List<Model<Writer>> list) {
    return manyToMany<Writer, Topic>(list, () => Topic());
  }

  static Future<void> getRemarkedArticles(List<Model<Writer>> list) async {
    var result = await getHasMany<Writer, Article>(
      queryRemarkedArticles(list),
      list,
    );
    for (dynamic i in list) {
      i.remarkedArticles = result[i.tempIdValue.toString()] ?? <Article>[];
    }
  }

  static Article? queryRemarkedArticles(List<Model<Writer>> list) {
    return hasMany<Writer, Article>(
      list,
      () => Article(),
      onQuery: Writer.withRemarks,
    );
  }

  @override
  Writer fromMap(Map<String, dynamic> m) => Writer()
    ..id = m['id'] as int?
    ..name = m['name'] as String?
    ..deletedAt = switch (m['deleted_at']) {
      DateTime? v => v,
      Object? v => DateTime.parse(v as String),
    };
  @override
  Map<String, dynamic> columnsToMap() {
    Writer instance = this as Writer;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'deleted_at': instance.deletedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Writer instance = this as Writer;
    switch (column) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Writer instance = i as Writer;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('articles')) {
      map['articles'] = toMap(instance.articles);
    }
    if (preload.contains('firstArticle')) {
      map['first_article'] = toMap(instance.firstArticle);
    }
    if (preload.contains('publishedArticles')) {
      map['published_articles'] = toMap(instance.publishedArticles);
    }
    if (preload.contains('topics')) {
      map['topics'] = toMap(instance.topics);
    }
    if (preload.contains('remarkedArticles')) {
      map['remarked_articles'] = toMap(instance.remarkedArticles);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Writer instance = this as Writer;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'name':
        if (value is! String?) return false;
        instance.name = value;
        return true;
      case 'deleted_at':
        if (value is! DateTime?) return false;
        instance.deletedAt = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<Writer> other) {
    Writer o = other as Writer;
    (this as Writer)
      ..id = o.id
      ..name = o.name
      ..deletedAt = o.deletedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Writer) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Writer instance = this as Writer;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('name')) {
      w.key('name');
      w.string(instance.name);
    }
    if (all || !hide.contains('deleted_at')) {
      w.key('deleted_at');
      w.dateTime(instance.deletedAt);
    }
    List<String> preload = getPreload();
    if (preload.contains('articles') && (all || !hide.contains('articles'))) {
      w.key('articles');
      w.value(instance.articles);
    }
    if (preload.contains('firstArticle') &&
        (all || !hide.contains('first_article'))) {
      w.key('first_article');
      w.value(instance.firstArticle);
    }
    if (preload.contains('publishedArticles') &&
        (all || !hide.contains('published_articles'))) {
      w.key('published_articles');
      w.value(instance.publishedArticles);
    }
    if (preload.contains('topics') && (all || !hide.contains('topics'))) {
      w.key('topics');
      w.value(instance.topics);
    }
    if (preload.contains('remarkedArticles') &&
        (all || !hide.contains('remarked_articles'))) {
      w.key('remarked_articles');
      w.value(instance.remarkedArticles);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Writer || hide.contains(key)) {
      return missing;
    }
    Writer instance = this as Writer;
    switch (key) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
      case 'articles':
        return getPreload().contains('articles')
            ? toMap(instance.articles)
            : missing;
      case 'first_article':
        return getPreload().contains('firstArticle')
            ? toMap(instance.firstArticle)
            : missing;
      case 'published_articles':
        return getPreload().contains('publishedArticles')
            ? toMap(instance.publishedArticles)
            : missing;
      case 'topics':
        return getPreload().contains('topics')
            ? toMap(instance.topics)
            : missing;
      case 'remarked_articles':
        return getPreload().contains('remarkedArticles')
            ? toMap(instance.remarkedArticles)
            : missing;
    }
    return missing;
  }
}

// ignore_for_file: always_specify_types

class ArticleGenerator extends Model<Article>
    with SoftDeletes<Article>
    implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'articles';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Article query() => Article();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'title',
    'published',
    'writer_id',
    'deleted_at',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'writer': getWriter,
    'remarks': getRemarks,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'writer': queryWriter,
    'remarks': queryRemarks,
  };

  static Future<void> getWriter(List<Model<Article>> list) async {
    var result = await getBelongsTo<Article, Writer>(queryWriter(list), list);
    for (dynamic i in list) {
      i.writer = result[i.tempIdValue.toString()];
    }
  }

  static Writer? queryWriter(List<Model<Article>> list) {
    return belongsTo<Article, Writer>(list, () => Writer(), relation: 'writer');
  }

  static Future<void> getRemarks(List<Model<Article>> list) async {
    var result = await getHasMany<Article, Remark>(queryRemarks(list), list);
    for (dynamic i in list) {
      i.remarks = result[i.tempIdValue.toString()] ?? <Remark>[];
    }
  }

  static Remark? queryRemarks(List<Model<Article>> list) {
    return hasMany<Article, Remark>(list, () => Remark());
  }

  static const _publishedCast = BoolCast();

  @override
  Article fromMap(Map<String, dynamic> m) => Article()
    ..id = m['id'] as int?
    ..title = m['title'] as String?
    ..published = _publishedCast.get(m['published'])
    ..writerId = m['writer_id'] as int?
    ..deletedAt = switch (m['deleted_at']) {
      DateTime? v => v,
      Object? v => DateTime.parse(v as String),
    };
  @override
  Map<String, dynamic> columnsToMap() {
    Article instance = this as Article;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'published': _publishedCast.set(instance.published),
      'writer_id': instance.writerId,
      'deleted_at': instance.deletedAt?.toIso8601String(),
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
      case 'published':
        return _publishedCast.set(instance.published);
      case 'writer_id':
        return instance.writerId;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Article instance = i as Article;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('writer')) {
      map['writer'] = toMap(instance.writer);
    }
    if (preload.contains('remarks')) {
      map['remarks'] = toMap(instance.remarks);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Article instance = this as Article;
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
      case 'writer_id':
        if (value is! int?) return false;
        instance.writerId = value;
        return true;
      case 'deleted_at':
        if (value is! DateTime?) return false;
        instance.deletedAt = value;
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
      ..published = o.published
      ..writerId = o.writerId
      ..deletedAt = o.deletedAt;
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
    if (all || !hide.contains('published')) {
      w.key('published');
      w.value(_publishedCast.set(instance.published));
    }
    if (all || !hide.contains('writer_id')) {
      w.key('writer_id');
      w.integer(instance.writerId);
    }
    if (all || !hide.contains('deleted_at')) {
      w.key('deleted_at');
      w.dateTime(instance.deletedAt);
    }
    List<String> preload = getPreload();
    if (preload.contains('writer') && (all || !hide.contains('writer'))) {
      w.key('writer');
      w.value(instance.writer);
    }
    if (preload.contains('remarks') && (all || !hide.contains('remarks'))) {
      w.key('remarks');
      w.value(instance.remarks);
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
      case 'published':
        return _publishedCast.set(instance.published);
      case 'writer_id':
        return instance.writerId;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
      case 'writer':
        return getPreload().contains('writer')
            ? toMap(instance.writer)
            : missing;
      case 'remarks':
        return getPreload().contains('remarks')
            ? toMap(instance.remarks)
            : missing;
    }
    return missing;
  }
}

// ignore_for_file: always_specify_types

class TopicGenerator extends Model<Topic>
    with SoftDeletes<Topic>
    implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'topics';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Topic query() => Topic();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>['id', 'name', 'deleted_at'];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher =>
      const <String, Function>{};

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{};

  @override
  Topic fromMap(Map<String, dynamic> m) => Topic()
    ..id = m['id'] as int?
    ..name = m['name'] as String?
    ..deletedAt = switch (m['deleted_at']) {
      DateTime? v => v,
      Object? v => DateTime.parse(v as String),
    };
  @override
  Map<String, dynamic> columnsToMap() {
    Topic instance = this as Topic;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'deleted_at': instance.deletedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Topic instance = this as Topic;
    switch (column) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Topic instance = i as Topic;
    Map<String, dynamic> map = instance.columnsToMap();

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Topic instance = this as Topic;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'name':
        if (value is! String?) return false;
        instance.name = value;
        return true;
      case 'deleted_at':
        if (value is! DateTime?) return false;
        instance.deletedAt = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<Topic> other) {
    Topic o = other as Topic;
    (this as Topic)
      ..id = o.id
      ..name = o.name
      ..deletedAt = o.deletedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Topic) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Topic instance = this as Topic;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('name')) {
      w.key('name');
      w.string(instance.name);
    }
    if (all || !hide.contains('deleted_at')) {
      w.key('deleted_at');
      w.dateTime(instance.deletedAt);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Topic || hide.contains(key)) {
      return missing;
    }
    Topic instance = this as Topic;
    switch (key) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
    }
    return missing;
  }
}

// ignore_for_file: always_specify_types

class RemarkGenerator extends Model<Remark>
    implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'remarks';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Remark query() => Remark();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>['id', 'body', 'article_id'];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher =>
      const <String, Function>{};

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{};

  @override
  Remark fromMap(Map<String, dynamic> m) => Remark()
    ..id = m['id'] as int?
    ..body = m['body'] as String?
    ..articleId = m['article_id'] as int?;
  @override
  Map<String, dynamic> columnsToMap() {
    Remark instance = this as Remark;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'body': instance.body,
      'article_id': instance.articleId,
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Remark instance = this as Remark;
    switch (column) {
      case 'id':
        return instance.id;
      case 'body':
        return instance.body;
      case 'article_id':
        return instance.articleId;
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Remark instance = i as Remark;
    Map<String, dynamic> map = instance.columnsToMap();

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Remark instance = this as Remark;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'body':
        if (value is! String?) return false;
        instance.body = value;
        return true;
      case 'article_id':
        if (value is! int?) return false;
        instance.articleId = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<Remark> other) {
    Remark o = other as Remark;
    (this as Remark)
      ..id = o.id
      ..body = o.body
      ..articleId = o.articleId;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Remark) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Remark instance = this as Remark;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('body')) {
      w.key('body');
      w.string(instance.body);
    }
    if (all || !hide.contains('article_id')) {
      w.key('article_id');
      w.integer(instance.articleId);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Remark || hide.contains(key)) {
      return missing;
    }
    Remark instance = this as Remark;
    switch (key) {
      case 'id':
        return instance.id;
      case 'body':
        return instance.body;
      case 'article_id':
        return instance.articleId;
    }
    return missing;
  }
}

// ignore_for_file: always_specify_types

class SectionGenerator extends Model<Section>
    with SoftDeletes<Section>
    implements JsonWritable, JsonReadable {
  @override
  String get primaryKey => 'id';

  @override
  Map<String, dynamic> get timestampsColumn => const <String, dynamic>{
    'created_at': null,
    'updated_at': null,
  };

  @override
  String get tableName => 'sections';

  int? get id => tempIdValue as int?;

  set id(int? val) => tempIdValue = val;

  Section query() => Section();

  @override
  bool get readsRowDates => true;

  @override
  List<String> get tableColumns => const <String>[
    'id',
    'name',
    'parent_id',
    'deleted_at',
  ];

  @override
  List<String> get preloadList => const <String>[];

  @override
  Map<String, Function> get relationsResultMatcher => const <String, Function>{
    'parent': getParent,
    'children': getChildren,
  };

  @override
  Map<String, Function> get relationsQueryMatcher => const <String, Function>{
    'parent': queryParent,
    'children': queryChildren,
  };

  static Future<void> getParent(List<Model<Section>> list) async {
    var result = await getBelongsTo<Section, Section>(queryParent(list), list);
    for (dynamic i in list) {
      i.parent = result[i.tempIdValue.toString()];
    }
  }

  static Section? queryParent(List<Model<Section>> list) {
    return belongsTo<Section, Section>(
      list,
      () => Section(),
      foreignKey: 'parent_id',
      relation: 'parent',
    );
  }

  static Future<void> getChildren(List<Model<Section>> list) async {
    var result = await getHasMany<Section, Section>(queryChildren(list), list);
    for (dynamic i in list) {
      i.children = result[i.tempIdValue.toString()] ?? <Section>[];
    }
  }

  static Section? queryChildren(List<Model<Section>> list) {
    return hasMany<Section, Section>(
      list,
      () => Section(),
      foreignKey: 'parent_id',
    );
  }

  @override
  Section fromMap(Map<String, dynamic> m) => Section()
    ..id = m['id'] as int?
    ..name = m['name'] as String?
    ..parentId = m['parent_id'] as int?
    ..deletedAt = switch (m['deleted_at']) {
      DateTime? v => v,
      Object? v => DateTime.parse(v as String),
    };
  @override
  Map<String, dynamic> columnsToMap() {
    Section instance = this as Section;
    Map<String, dynamic> map = <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'parent_id': instance.parentId,
      'deleted_at': instance.deletedAt?.toIso8601String(),
    };

    return map;
  }

  @override
  dynamic $columnValue(String column) {
    Section instance = this as Section;
    switch (column) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'parent_id':
        return instance.parentId;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
    }
    return super.$columnValue(column);
  }

  @override
  Map<String, dynamic> convertToMap(dynamic i) {
    Section instance = i as Section;
    Map<String, dynamic> map = instance.columnsToMap();

    List<String> preload = getPreload();
    if (preload.contains('parent')) {
      map['parent'] = toMap(instance.parent);
    }
    if (preload.contains('children')) {
      map['children'] = toMap(instance.children);
    }

    return map;
  }

  @override
  bool setColumnValue(String column, dynamic value) {
    Section instance = this as Section;
    switch (column) {
      case 'id':
        if (value is! int?) return false;
        instance.id = value;
        return true;
      case 'name':
        if (value is! String?) return false;
        instance.name = value;
        return true;
      case 'parent_id':
        if (value is! int?) return false;
        instance.parentId = value;
        return true;
      case 'deleted_at':
        if (value is! DateTime?) return false;
        instance.deletedAt = value;
        return true;
    }
    return false;
  }

  @override
  bool $copyColumnsFrom(Model<Section> other) {
    Section o = other as Section;
    (this as Section)
      ..id = o.id
      ..name = o.name
      ..parentId = o.parentId
      ..deletedAt = o.deletedAt;
    return true;
  }

  @override
  void writeJson(JsonWriter w) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Section) {
      w.value(toJson());
      return;
    }
    bool all = hide.isEmpty;
    Section instance = this as Section;
    w.startObject();
    if (all || !hide.contains('id')) {
      w.key('id');
      w.integer(instance.id);
    }
    if (all || !hide.contains('name')) {
      w.key('name');
      w.string(instance.name);
    }
    if (all || !hide.contains('parent_id')) {
      w.key('parent_id');
      w.integer(instance.parentId);
    }
    if (all || !hide.contains('deleted_at')) {
      w.key('deleted_at');
      w.dateTime(instance.deletedAt);
    }
    List<String> preload = getPreload();
    if (preload.contains('parent') && (all || !hide.contains('parent'))) {
      w.key('parent');
      w.value(instance.parent);
    }
    if (preload.contains('children') && (all || !hide.contains('children'))) {
      w.key('children');
      w.value(instance.children);
    }
    w.endObject();
  }

  @override
  Object? readJson(String key, Object? missing) {
    List<String>? hide = $jsonHidden;
    // a class that extends the model can have its own toJson()
    if (hide == null || runtimeType != Section || hide.contains(key)) {
      return missing;
    }
    Section instance = this as Section;
    switch (key) {
      case 'id':
        return instance.id;
      case 'name':
        return instance.name;
      case 'parent_id':
        return instance.parentId;
      case 'deleted_at':
        return instance.deletedAt?.toIso8601String();
      case 'parent':
        return getPreload().contains('parent')
            ? toMap(instance.parent)
            : missing;
      case 'children':
        return getPreload().contains('children')
            ? toMap(instance.children)
            : missing;
    }
    return missing;
  }
}
