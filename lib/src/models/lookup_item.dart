import 'medicine.dart';

/// One ref of a [LookupResult] and what it names.
class LookupItem {
  LookupItem(this.json);

  final Map<String, dynamic> json;

  /// The ref as sent.
  String get ref => json['ref'] as String;

  /// The medicine, or `null` when the ref names none. It has no monograph.
  Medicine? get medicine {
    final value = json['medicine'] as Map<String, dynamic>?;

    return value == null ? null : Medicine(value);
  }

  /// Only when [medicine] is `null`: why. `not_found` or `ambiguous`.
  String? get errorCode => (json['error'] as Map<String, dynamic>?)?['code'] as String?;

  /// Only when [medicine] is `null`: the reason in words for people.
  String? get errorMessage => (json['error'] as Map<String, dynamic>?)?['message'] as String?;
}
