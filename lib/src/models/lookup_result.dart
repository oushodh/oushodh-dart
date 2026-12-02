import 'json.dart';
import 'lookup_item.dart';

/// The answer of [Oushodh.lookupMedicines].
class LookupResult {
  LookupResult(this.json);

  final Map<String, dynamic> json;

  /// One entry per ref, in the order sent.
  List<LookupItem> get items => mapList(json['items']).map(LookupItem.new).toList();
}
