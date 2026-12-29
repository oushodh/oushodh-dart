import 'json.dart';
import 'manufacturer_about.dart';
import 'manufacturer_name.dart';

/// One manufacturer, under the name the DGDA register spells.
///
/// On a medicine the API sends only [id] and [name] unless the request asks for `expand: 'manufacturer'`: every other
/// field is then `null`.
class Manufacturer {
  Manufacturer(this.json);

  /// The JSON object as the API sent it, unknown fields included.
  final Map<String, dynamic> json;

  /// The manufacturer's ID. It stays the same from one data update to the next.
  int get id => json['id'] as int;

  /// The name as the DGDA register spells it.
  String get name => json['name'] as String;

  /// Divisions and other spellings linked to this company. A medicine's `manufacturer` can be one of them.
  List<ManufacturerName>? get names {
    final value = json['names'];

    return value == null ? null : mapList(value).map(ManufacturerName.new).toList();
  }

  /// `true` when the DGDA company list names it.
  bool? get dgdaListed => json['dgda_listed'] as bool?;

  /// The address the DGDA company list gives.
  String? get address => json['address'] as String?;

  /// The licence number, from the DGDA list; traditional registers give one.
  String? get licence => json['licence'] as String?;

  /// The licence number for biological products, from the DGDA list.
  String? get licenceBio => json['licence_bio'] as String?;

  /// The licence number for other products, from the DGDA list.
  String? get licenceNonBio => json['licence_non_bio'] as String?;

  /// Until when the licence is valid, as the DGDA list writes it.
  String? get licenceValidUntil => json['licence_valid_until'] as String?;

  /// The status the DGDA list gives.
  String? get dgdaStatus => json['dgda_status'] as String?;

  /// The register that lists it, such as `allopathic` or `herbal`.
  String? get medicineType => json['medicine_type'] as String?;

  /// The manufacturer's own website.
  String? get website => json['website'] as String?;

  /// A short profile in plain words, or `null` when there is none yet.
  ManufacturerAbout? get about {
    final value = json['about'] as Map<String, dynamic>?;

    return value == null ? null : ManufacturerAbout(value);
  }

  /// How many medicines it makes, divisions included.
  int? get medicines => json['medicines'] as int?;

  /// When this record last changed.
  DateTime? get updatedAt {
    final value = json['updated_at'] as String?;

    return value == null ? null : DateTime.parse(value);
  }
}
