import 'json.dart';
import 'medicine_card.dart';

/// One page of medicines from [Oushodh.listMedicines] or [Oushodh.listMedicinesFull].
class Page<T extends MedicineCard> {
  Page(this.json, this._make);

  final Map<String, dynamic> json;
  final T Function(Map<String, dynamic>) _make;

  /// The medicines on this page.
  List<T> get items => mapList(json['items']).map(_make).toList();

  /// Pass it back as `cursor` for the next page. `null` on the last page.
  String? get next => json['next'] as String?;

  /// How many medicines match, across all pages.
  int get total => json['total'] as int;
}
