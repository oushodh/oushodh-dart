/// A manufacturer as lists give it. Read [Oushodh.getManufacturer] for the rest.
class ManufacturerCard {
  ManufacturerCard(this.json);

  /// The JSON object as the API sent it, unknown fields included.
  final Map<String, dynamic> json;

  /// The manufacturer's ID. It stays the same from one data update to the next.
  int get id => json['id'] as int;

  /// The name as the DGDA register spells it.
  String get name => json['name'] as String;

  /// The register that lists it, such as `allopathic` or `herbal`.
  String? get medicineType => json['medicine_type'] as String?;

  /// How many medicines it makes, divisions included.
  int get medicines => json['medicines'] as int;

  /// When this record last changed.
  DateTime get updatedAt => DateTime.parse(json['updated_at'] as String);
}
