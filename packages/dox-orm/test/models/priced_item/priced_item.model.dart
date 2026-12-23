import 'package:dox_orm/dox_orm.dart';

part 'priced_item.model.g.dart';

/// The columns `price`, `amount`, `label` and `cost` are decimals. Each
/// field reads them as another Dart type.
@DoxModel(table: 'priced_item', timestamps: false)
class PricedItem extends PricedItemGenerator {
  /// test model: takes every key of a map
  @override
  List<String> get guarded => const <String>[];

  @Column()
  String? name;

  @Column()
  double? price;

  @Column()
  num? amount;

  @Column()
  String? label;

  @Column()
  double cost = 0;
}
