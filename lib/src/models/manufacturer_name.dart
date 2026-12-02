/// A division or another spelling linked to a [Manufacturer].
class ManufacturerName {
  ManufacturerName(this.json);

  final Map<String, dynamic> json;

  String get name => json['name'] as String;

  /// `division`: a division or unit. `name`: another spelling.
  String get role => json['role'] as String;
}
