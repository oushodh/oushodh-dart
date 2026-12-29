import 'json.dart';
import 'manufacturer.dart';

/// A medicine as lists and name search give it. Read [Oushodh.getMedicine] for the rest.
///
/// A value no source gives is `null`, never a blank, a zero or an estimate.
class MedicineCard {
  MedicineCard(this.json);

  /// The JSON object as the API sent it, unknown fields included.
  final Map<String, dynamic> json;

  /// The medicine's ID in your account's ID profile. It never changes and is never reused.
  String get id => json['id'] as String;

  /// The key that never changes. Store it to match a medicine across syncs.
  String get uuid => json['uuid'] as String;

  /// Brand, strength and dosage form together.
  String get productName => json['product_name'] as String;

  String get brand => json['brand'] as String;

  String? get strength => json['strength'] as String?;

  String? get dosageForm => json['dosage_form'] as String?;

  String? get genericName => json['generic_name'] as String?;

  /// The manufacturer under its DGDA register name, or `null` when the medicine has none. Only its `id` and `name`
  /// are there, unless the request asks for `expand: 'manufacturer'`.
  Manufacturer? get manufacturer {
    final value = json['manufacturer'] as Map<String, dynamic>?;
    return value == null ? null : Manufacturer(value);
  }

  /// MRP in BDT of what [pricePer] names. Both are `null` when the medicine has a price for each size.
  double? get price => doubleOrNull(json['price']);

  /// What [price] buys, such as `unit` or `strip`.
  String? get pricePer => json['price_per'] as String?;

  /// The address of the medicine's picture, or `null` when there is none.
  String? get productImage => json['product_image'] as String?;

  /// When any field of this record last changed. Sync uses it.
  DateTime get lastUpdated => DateTime.parse(json['last_updated'] as String);
}
