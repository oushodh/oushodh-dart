import 'json.dart';
import 'manufacturer.dart';

/// One page of manufacturers from [Oushodh.listManufacturers].
class ManufacturerPage {
  ManufacturerPage(this.json);

  final Map<String, dynamic> json;

  /// The manufacturers on this page.
  List<Manufacturer> get items => mapList(json['items']).map(Manufacturer.new).toList();

  /// Pass it back as `cursor` for the next page. `null` on the last page.
  String? get next => json['next'] as String?;

  /// How many manufacturers match, across all pages.
  int get total => json['total'] as int;
}
