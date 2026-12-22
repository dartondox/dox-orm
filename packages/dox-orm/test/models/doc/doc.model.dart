import 'package:dox_orm/dox_orm.dart';

part 'doc.model.g.dart';

@DoxModel(table: 'vector_docs', timestamps: false)
class Doc extends DocGenerator {
  @Column()
  String? title;

  @Column(cast: VectorCast())
  List<double>? embedding;
}
