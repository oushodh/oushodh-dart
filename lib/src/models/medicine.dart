import 'json.dart';
import 'medicine_card.dart';
import 'prices.dart';
import 'unit_price.dart';

/// One medicine: one brand in one strength and dosage form, with every field.
class Medicine extends MedicineCard {
  Medicine(super.json);

  /// The brand to show people, such as `Priga` for the brand `Priga 25 Capsule`. The API never sends `null`: it is
  /// [brand] when nothing changed. An answer that leaves it out, or sends `null`, reads as [brand].
  String get displayBrand => (json['display_brand'] as String?) ?? brand;

  /// Reserved for a symptom category. `null` for every medicine today.
  String? get category => json['category'] as String?;

  /// Every picture of the medicine, [productImage] first.
  List<String> get images => (json['images'] as List).cast<String>();

  /// The pack's unit, such as `Strip` or `Bottle`.
  String? get unit => json['unit'] as String?;

  /// The pack's size, such as `10 Tablets` or `200 ml`.
  String? get size => json['size'] as String?;

  /// Where the price comes from.
  String? get priceSource => json['price_source'] as String?;

  /// The unit price in each pack size. Kept for older clients: read [Prices.sizes].
  List<UnitPrice> get unitPrices => mapList(json['unit_prices']).map(UnitPrice.new).toList();

  /// Every MRP the sources state for the medicine.
  Prices get prices => Prices(json['prices'] as Map<String, dynamic>);

  String? get descriptionEn => json['description_en'] as String?;

  String? get descriptionBn => json['description_bn'] as String?;

  /// `true` when a DGDA registration (DAR number) links to the medicine.
  bool get dgdaListed => json['dgda_listed'] as bool;

  /// The DGDA register that lists it: `allopathic`, `homoeopathic`, `herbal`,
  /// `ayurvedic` or `unani`. `null` when no register lists it.
  String? get medicineType => json['medicine_type'] as String?;
}
