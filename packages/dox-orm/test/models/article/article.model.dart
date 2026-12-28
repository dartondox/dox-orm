import 'package:dox_orm/dox_orm.dart';

part 'article.model.g.dart';

@DoxModel(table: 'embed_articles')
class Article extends ArticleGenerator {
  @override
  List<String> get guarded => const <String>[];

  @Column()
  String? title;

  @Column()
  @Embed()
  String? body;

  static QueryBuilder<Article> search(String text) => Article().search(text);
}
