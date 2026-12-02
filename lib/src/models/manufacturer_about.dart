/// A short profile of a [Manufacturer] in plain words.
class ManufacturerAbout {
  ManufacturerAbout(this.json);

  final Map<String, dynamic> json;

  List<String> get paragraphs => (json['paragraphs'] as List).cast<String>();

  /// `false` while no person has checked the text. A model writes it from the manufacturer's public pages.
  bool get reviewed => json['reviewed'] as bool;
}
