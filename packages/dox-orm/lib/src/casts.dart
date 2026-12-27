import 'dart:typed_data';

import 'package:dox_convert/dox_convert.dart';

import 'utils/cast_reads.dart' show CastReads;

/// Changes a column value between the database and Dart.
/// Use it with `@Column(cast: ...)`. The class needs a const constructor.
///
/// ```
/// class MoneyCast extends Cast<Money> {
///   const MoneyCast();
///
///   @override
///   Money? get(dynamic value) => value == null ? null : Money(value as int);
///
///   @override
///   dynamic set(Money? value) => value?.cents;
/// }
///
/// @Column(cast: MoneyCast())
/// Money? price;
/// ```
abstract class Cast<T> {
  const Cast();

  /// the value from the database to the Dart value
  T? get(dynamic value);

  /// the Dart value to the value for the database (and toJson)
  dynamic set(T? value);
}

/// A json column (or json text) to a map or list.
/// The drivers save a map or list as json text.
class JsonCast extends Cast<dynamic> {
  const JsonCast();

  @override
  dynamic get(dynamic value) => value is String ? jsonDecode(value) : value;

  @override
  dynamic set(dynamic value) => value;
}

/// A json column (or json text) to a typed list, like `List<String>`.
class ListCast<E> extends Cast<List<E>> {
  const ListCast();

  @override
  List<E>? get(dynamic value) {
    dynamic list = value is String ? jsonDecode(value) : value;
    return list == null ? null : List<E>.from(list as List<dynamic>);
  }

  @override
  dynamic set(List<E>? value) => value;
}

/// A pgvector `vector` column (Postgres), see `Table.vector`.
///
/// ```
/// @Column(cast: VectorCast())
/// List<double>? embedding;
/// ```
///
/// pgvector stores 32 bit floats, so `0.1` reads back as
/// `0.10000000149011612`.
class VectorCast extends Cast<List<double>> {
  const VectorCast();

  /// [value] is the binary form that the Postgres driver gives (u16 size,
  /// u16 unused, then big endian float4 items), a text like `[1,2]`, or a
  /// list
  @override
  List<double>? get(dynamic value) {
    if (value == null) return null;
    if (value is Uint8List) {
      ByteData data = ByteData.sublistView(value);
      Float32List items = Float32List(data.getUint16(0));
      for (int i = 0; i < items.length; i++) {
        items[i] = data.getFloat32(4 + i * 4);
      }
      return items;
    }
    if (value is List<double>) return value;
    dynamic list = value is String ? jsonDecode(value) : value;
    return <double>[
      for (dynamic item in list as List<dynamic>) (item as num).toDouble(),
    ];
  }

  @override
  dynamic set(List<double>? value) => value;

  /// true when [value] is stored as [bytes], the binary form of [get]
  static bool isStoredAs(List<double> value, Uint8List bytes) {
    if (bytes.length != 4 + value.length * 4) return false;
    ByteData data = ByteData.sublistView(bytes);
    if (data.getUint16(0) != value.length) return false;

    /// the same rounding to 32 bits as in the database
    Float32List items = Float32List.fromList(value);
    for (int i = 0; i < items.length; i++) {
      if (items[i] != data.getFloat32(4 + i * 4)) return false;
    }
    return true;
  }
}

/// A bool from a bool, a number (like tinyint 0 and 1) or a text
/// (`1`, `0`, `true`, `false`, `t`, `f`).
/// A `bool` field gets it without `cast`.
class BoolCast extends Cast<bool> {
  const BoolCast();

  @override
  bool? get(dynamic value) {
    if (value == null || value is bool) return value as bool?;
    if (value is num) return value != 0;
    String text = value.toString().toLowerCase();
    return text == '1' || text == 'true' || text == 't';
  }

  @override
  dynamic set(bool? value) => value;
}

/// An enum, saved by its name, or by its index with `byIndex: true`.
/// An enum field gets `EnumCast(values)` (by name) without `cast`.
///
/// ```
/// @Column(cast: EnumCast(Status.values, byIndex: true))
/// Status? status;
/// ```
///
/// A stored value that the enum does not have (an old name, or an index
/// out of range) does not fail the query. The field gets [unknown], or
/// null, and the ORM logs one warning for each table, column and value.
/// A field that can not be null and has no [unknown] throws a
/// [StateError] that names the column and the value. Saving the model
/// does not overwrite the stored value. Setting the field back to the
/// value it read (null, or [unknown]) does not change it either. To
/// replace a bad stored value, set a real enum value.
///
/// This is only for rows from the database. A value that the app gives
/// in `create()`, `firstOrNew()` or `updateOrCreate()` must be a name
/// (or an index) of the enum, or it throws an [ArgumentError].
///
/// ```
/// @Column(cast: EnumCast(Status.values, unknown: Status.other))
/// Status? status;
/// ```
class EnumCast<E extends Enum> extends Cast<E> {
  final List<E> values;
  final bool byIndex;

  /// the value for a stored value that the enum does not have
  final E? unknown;

  const EnumCast(this.values, {this.byIndex = false, this.unknown});

  @override
  E? get(dynamic value) {
    if (value == null) return null;
    E? found = byIndex ? _byIndex(value) : _byName(value.toString());
    if (found != null) return found;
    CastReads.unknown(value as Object, unknown, '$E');
    return unknown;
  }

  E? _byIndex(dynamic value) {
    int? index = int.tryParse(value.toString());
    if (index == null || index < 0 || index >= values.length) return null;
    return values[index];
  }

  E? _byName(String name) {
    for (E value in values) {
      if (value.name == name) return value;
    }
    return null;
  }

  @override
  dynamic set(E? value) => byIndex ? value?.index : value?.name;
}
