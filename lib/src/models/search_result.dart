import 'json.dart';
import 'medicine_card.dart';

/// The answer of [Oushodh.search], [Oushodh.searchFull] or [Oushodh.searchByBarcode].
class SearchResult<T extends MedicineCard> {
  SearchResult(this.json, this._make);

  final Map<String, dynamic> json;
  final T Function(Map<String, dynamic>) _make;

  /// The best matches first, at most `limit`.
  List<T> get items => mapList(json['items']).map(_make).toList();

  /// How many medicines match, including those past `limit`.
  int get total => json['total'] as int;
}
