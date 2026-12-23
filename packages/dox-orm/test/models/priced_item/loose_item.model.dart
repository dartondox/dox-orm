import 'package:dox_orm/dox_orm.dart';

part 'loose_item.model.g.dart';

/// A cast of an app: a text column to a number.
class TextNumberCast extends Cast<num> {
  const TextNumberCast();

  @override
  num? get(dynamic value) => value == null ? null : num.parse('$value');

  @override
  dynamic set(num? value) => value;
}

/// Every column is a text. No field but `ratio` and `amount` is a number
/// field, so save() must write a number over an equal text.
@DoxModel(table: 'loose_item', timestamps: false)
class LooseItem extends LooseItemGenerator {
  /// test model: takes every key of a map
  @override
  List<String> get guarded => const <String>[];

  @Column()
  dynamic code;

  @Column()
  Object? other;

  @Column(cast: TextNumberCast())
  num? total;

  @Column(beforeSave: toNumber)
  String? digits;

  @Column()
  String? title;

  @Column()
  double? ratio;

  @Column()
  num? amount;

  static num? toNumber(Map<String, dynamic> map) =>
      num.tryParse('${map['digits']}');
}
