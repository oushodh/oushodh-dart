import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'env.dart' if (dart.library.io) 'env_io.dart';
import 'errors/oushodh_exception.dart';
import 'http/transport.dart';
import 'models/json.dart';
import 'models/lookup_result.dart';
import 'models/manufacturer.dart';
import 'models/manufacturer_card.dart';
import 'models/manufacturer_page.dart';
import 'models/medicine.dart';
import 'models/medicine_card.dart';
import 'models/medicine_detail.dart';
import 'models/meta.dart';
import 'models/page.dart';
import 'models/search_result.dart';

/// A client for the Oushodh API `/v1`.
class Oushodh {
  /// Builds a client from an API key.
  ///
  /// With no [apiKey], it reads the `OUSHODH_API_KEY` environment variable
  /// where the platform has one (not on the web). With no key at all, it
  /// throws an [OushodhException].
  ///
  /// [timeout] applies to each attempt. [maxRetries] counts the retries after
  /// a `429 rate_limited`, a `5xx` or a network error. Pass [httpClient] to
  /// use your own `http.Client`, for tests or a proxy; [close] then leaves it open.
  Oushodh({
    String? apiKey,
    String baseUrl = 'https://api.oushodh.dev',
    this.timeout = const Duration(seconds: 30),
    this.maxRetries = 2,
    http.Client? httpClient,
  }) : baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), ''),
       _ownsHttp = httpClient == null {
    final key = apiKey ?? environmentKey() ?? '';

    if (key.isEmpty) {
      throw OushodhException('No API key. Pass apiKey or set the OUSHODH_API_KEY environment variable.');
    }

    _transport = Transport(
      apiKey: key,
      timeout: timeout,
      maxRetries: maxRetries,
      httpClient: httpClient ?? http.Client(),
    );
  }

  final String baseUrl;
  final Duration timeout;
  final int maxRetries;
  final bool _ownsHttp;
  late final Transport _transport;

  /// The account the key belongs to. Use it to check that a key works.
  Future<Meta> meta() async {
    return Meta(await _json('/v1/meta', {}));
  }

  /// One page of medicines, as short records, in the order of their permanent number.
  ///
  /// [limit] is 1 to 10 (the API's default is 10; a bigger number returns 10). [cursor] is the `next`
  /// value from the page before. [updatedSince] keeps only medicines changed
  /// at or after that time, oldest change first. [q] keeps only medicines
  /// whose brand, generic or manufacturer starts with these words, or whose ID matches.
  /// [generic] keeps only medicines with that generic name, [form] only that
  /// dosage form, and [manufacturer] only those of the manufacturer with that ID.
  /// [type] keeps only medicines of that medicine system (`allopathic`, `homoeopathic`, `herbal`, `ayurvedic`
  /// or `unani`). [dgdaListed] `true` keeps only medicines on the DGDA register, `false` only those not on it.
  /// [expand] `manufacturer` puts each medicine's whole manufacturer in it, on a paid plan.
  Future<Page<MedicineCard>> listMedicines({
    int? limit,
    String? cursor,
    DateTime? updatedSince,
    String? q,
    String? generic,
    String? form,
    int? manufacturer,
    String? type,
    bool? dgdaListed,
    String? expand,
  }) async {
    final query = _query(
      limit: limit,
      cursor: cursor,
      updatedSince: updatedSince,
      q: q,
      generic: generic,
      form: form,
      manufacturer: manufacturer,
      type: type,
      dgdaListed: dgdaListed,
      expand: expand,
    );

    return Page(await _json('/v1/medicines', query), MedicineCard.new);
  }

  /// Like [listMedicines], with whole records. It needs a paid plan: a free key gets `403 plan_required`.
  Future<Page<Medicine>> listMedicinesFull({
    int? limit,
    String? cursor,
    DateTime? updatedSince,
    String? q,
    String? generic,
    String? form,
    int? manufacturer,
    String? type,
    bool? dgdaListed,
    String? expand,
  }) async {
    final query = _query(
      limit: limit,
      cursor: cursor,
      updatedSince: updatedSince,
      q: q,
      generic: generic,
      form: form,
      manufacturer: manufacturer,
      type: type,
      dgdaListed: dgdaListed,
      expand: expand,
      view: 'full',
    );

    return Page(await _json('/v1/medicines', query), Medicine.new);
  }

  /// Every medicine, as a short record, page after page, following `next` to the end.
  Stream<MedicineCard> medicines({
    int? limit,
    String? cursor,
    DateTime? updatedSince,
    String? q,
    String? generic,
    String? form,
    int? manufacturer,
    String? type,
    bool? dgdaListed,
    String? expand,
  }) {
    final query = _query(
      limit: limit,
      cursor: cursor,
      updatedSince: updatedSince,
      q: q,
      generic: generic,
      form: form,
      manufacturer: manufacturer,
      type: type,
      dgdaListed: dgdaListed,
      expand: expand,
    );

    return _all('/v1/medicines', query, MedicineCard.new);
  }

  /// Like [medicines], with whole records. It needs a paid plan: a free key gets `403 plan_required`.
  Stream<Medicine> medicinesFull({
    int? limit,
    String? cursor,
    DateTime? updatedSince,
    String? q,
    String? generic,
    String? form,
    int? manufacturer,
    String? type,
    bool? dgdaListed,
    String? expand,
  }) {
    final query = _query(
      limit: limit,
      cursor: cursor,
      updatedSince: updatedSince,
      q: q,
      generic: generic,
      form: form,
      manufacturer: manufacturer,
      type: type,
      dgdaListed: dgdaListed,
      expand: expand,
      view: 'full',
    );

    return _all('/v1/medicines', query, Medicine.new);
  }

  /// The best matches for a person typing a name, as short records, best match first. [limit] is 1 to 10; a bigger number returns 10.
  ///
  /// [offset] skips that many of the best matches, to show the next page. [form] keeps only medicines in that dosage
  /// form, [manufacturer] only those of the manufacturer with that ID, and [type] only those of that medicine system
  /// (`allopathic`, `homoeopathic`, `herbal`, `ayurvedic` or `unani`). [dgdaListed] `true` keeps only medicines on the
  /// DGDA register, `false` only those not on it. [expand] `manufacturer` puts each medicine's whole manufacturer in it, on a
  /// paid plan.
  Future<SearchResult<MedicineCard>> search(
    String q, {
    int? limit,
    int? offset,
    String? form,
    int? manufacturer,
    String? type,
    bool? dgdaListed,
    String? expand,
  }) async {
    final query = _query(
      q: q,
      limit: limit,
      offset: offset,
      form: form,
      manufacturer: manufacturer,
      type: type,
      dgdaListed: dgdaListed,
      expand: expand,
    );

    return SearchResult(await _json('/v1/medicines/search', query), MedicineCard.new);
  }

  /// Like [search], with whole records. It needs a paid plan: a free key gets `403 plan_required`.
  Future<SearchResult<Medicine>> searchFull(
    String q, {
    int? limit,
    int? offset,
    String? form,
    int? manufacturer,
    String? type,
    bool? dgdaListed,
    String? expand,
  }) async {
    final query = _query(
      q: q,
      limit: limit,
      offset: offset,
      form: form,
      manufacturer: manufacturer,
      type: type,
      dgdaListed: dgdaListed,
      expand: expand,
      view: 'full',
    );

    return SearchResult(await _json('/v1/medicines/search', query), Medicine.new);
  }

  /// Find exact GTIN matches. The API validates the check digit and returns reviewed package matches only,
  /// as whole records.
  /// [limit] is 1 to 10. [expand] needs a paid plan: a free key gets `403 plan_required`.
  Future<SearchResult<Medicine>> searchByBarcode(String code, {int? limit, int? offset, String? expand}) async {
    return SearchResult(
      await _json('/v1/medicines/barcode', {
        'code': code,
        'limit': ?limit?.toString(),
        'offset': ?offset?.toString(),
        'expand': ?expand,
      }),
      Medicine.new,
    );
  }

  /// One medicine by its ID in any profile, an old ID, or its UUID.
  ///
  /// [expand] `manufacturer` puts its whole manufacturer in it, on a paid plan.
  Future<MedicineDetail> getMedicine(String ref, {String? expand}) async {
    return MedicineDetail(await _json('/v1/medicines/${Uri.encodeComponent(ref)}', {'expand': ?expand}));
  }

  /// Up to 10 medicines by ID in one call, as [LookupResult.items] in the order of [refs].
  ///
  /// A ref is an ID in any profile, an old ID or a UUID. A ref that names no
  /// medicine comes back with a null `medicine` and an `error`, not as an
  /// exception. Each ref counts as one request against the minute and the
  /// month, so a batch fits in what is left or is refused whole. The answer
  /// leaves out the monograph: use [getMedicine] for that. [expand]
  /// `manufacturer` puts each medicine's whole manufacturer in it, on a paid plan.
  Future<LookupResult> lookupMedicines(List<String> refs, {String? expand}) async {
    final response = await _transport.postJson(_uri('/v1/medicines/lookup', {'expand': ?expand}), {'refs': refs});

    return LookupResult(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
  }

  /// One page of manufacturers, as short records, that make at least one medicine, in ID order.
  ///
  /// [limit] is 1 to 10 (the API's default is 10; a bigger number returns 10). [cursor] is the `next`
  /// value from the page before. [updatedSince] keeps only manufacturers
  /// changed at or after that time, oldest change first.
  Future<ManufacturerPage<ManufacturerCard>> listManufacturers({
    int? limit,
    String? cursor,
    DateTime? updatedSince,
  }) async {
    final query = _query(limit: limit, cursor: cursor, updatedSince: updatedSince);

    return ManufacturerPage(await _json('/v1/manufacturers', query), ManufacturerCard.new);
  }

  /// Like [listManufacturers], with whole records. It needs a paid plan: a free key gets `403 plan_required`.
  Future<ManufacturerPage<Manufacturer>> listManufacturersFull({
    int? limit,
    String? cursor,
    DateTime? updatedSince,
  }) async {
    final query = _query(limit: limit, cursor: cursor, updatedSince: updatedSince, view: 'full');

    return ManufacturerPage(await _json('/v1/manufacturers', query), Manufacturer.new);
  }

  /// Every manufacturer, as a short record, page after page, following `next` to the end.
  Stream<ManufacturerCard> manufacturers({int? limit, String? cursor, DateTime? updatedSince}) {
    final query = _query(limit: limit, cursor: cursor, updatedSince: updatedSince);

    return _all('/v1/manufacturers', query, ManufacturerCard.new);
  }

  /// Like [manufacturers], with whole records. It needs a paid plan: a free key gets `403 plan_required`.
  Stream<Manufacturer> manufacturersFull({int? limit, String? cursor, DateTime? updatedSince}) {
    final query = _query(limit: limit, cursor: cursor, updatedSince: updatedSince, view: 'full');

    return _all('/v1/manufacturers', query, Manufacturer.new);
  }

  /// One manufacturer by its ID, such as a medicine's `manufacturer?.id`.
  Future<Manufacturer> getManufacturer(int id) async {
    return Manufacturer(await _json('/v1/manufacturers/$id', {}));
  }

  /// The address of a picture, from its file name. It needs no key.
  String imageUrl(String file) {
    return '$baseUrl/v1/images/${Uri.encodeComponent(file)}';
  }

  /// The bytes of a picture, from its file name. The request carries no key.
  Future<Uint8List> getImage(String file) async {
    final response = await _transport.get(Uri.parse(imageUrl(file)), auth: false);

    return response.bodyBytes;
  }

  /// Closes the HTTP client the SDK made. A client you passed in stays open.
  void close() {
    if (_ownsHttp) {
      _transport.httpClient.close();
    }
  }

  Future<Map<String, dynamic>> _json(String path, Map<String, String> query) async {
    final response = await _transport.get(_uri(path, query), auth: true);

    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Uri _uri(String path, Map<String, String> query) {
    final uri = Uri.parse('$baseUrl$path');

    return query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  Stream<T> _all<T>(String path, Map<String, String> query, T Function(Map<String, dynamic>) make) async* {
    while (true) {
      final page = await _json(path, query);

      for (final item in mapList(page['items'])) {
        yield make(item);
      }

      final next = page['next'] as String?;

      if (next == null) {
        return;
      }

      query = {...query, 'cursor': next};
    }
  }
}

Map<String, String> _query({
  String? q,
  int? limit,
  String? cursor,
  int? offset,
  DateTime? updatedSince,
  String? generic,
  String? form,
  int? manufacturer,
  String? type,
  bool? dgdaListed,
  String? view,
  String? expand,
}) {
  return {
    'q': ?q,
    'limit': ?limit?.toString(),
    'cursor': ?cursor,
    'offset': ?offset?.toString(),
    'updated_since': ?(updatedSince == null ? null : _formatTime(updatedSince)),
    'generic': ?generic,
    'form': ?form,
    'manufacturer': ?manufacturer?.toString(),
    'type': ?type,
    'dgda_listed': ?dgdaListed?.toString(),
    'view': ?view,
    'expand': ?expand,
  };
}

String _formatTime(DateTime time) {
  final utc = time.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');

  return '${utc.year.toString().padLeft(4, '0')}-${two(utc.month)}-${two(utc.day)}'
      'T${two(utc.hour)}:${two(utc.minute)}:${two(utc.second)}Z';
}
