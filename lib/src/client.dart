import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'env.dart' if (dart.library.io) 'env_io.dart';
import 'errors/oushodh_exception.dart';
import 'http/transport.dart';
import 'models/lookup_result.dart';
import 'models/manufacturer.dart';
import 'models/manufacturer_page.dart';
import 'models/medicine.dart';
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

  /// One page of medicines, in the order of their permanent number.
  ///
  /// [limit] is 1 to 10 (the API's default is 10; a bigger number returns 10). [cursor] is the `next`
  /// value from the page before. [updatedSince] keeps only medicines changed
  /// at or after that time, oldest change first. [q] keeps only medicines
  /// whose brand, generic or manufacturer starts with these words, or whose ID matches.
  /// [generic] keeps only medicines with that generic name, [form] only that
  /// dosage form, and [manufacturer] only those of the manufacturer with that ID.
  /// [type] keeps only medicines of that medicine system (`allopathic`, `homoeopathic`, `herbal`, `ayurvedic`
  /// or `unani`). [dgdaListed] `true` keeps only medicines on the DGDA register, `false` only those not on it.
  Future<Page> listMedicines({
    int? limit,
    String? cursor,
    DateTime? updatedSince,
    String? q,
    String? generic,
    String? form,
    int? manufacturer,
    String? type,
    bool? dgdaListed,
  }) async {
    final query = {
      'limit': ?limit?.toString(),
      'cursor': ?cursor,
      'updated_since': ?(updatedSince == null ? null : _formatTime(updatedSince)),
      'q': ?q,
      'generic': ?generic,
      'form': ?form,
      'manufacturer': ?manufacturer?.toString(),
      'type': ?type,
      'dgda_listed': ?dgdaListed?.toString(),
    };

    return Page(await _json('/v1/medicines', query));
  }

  /// Every medicine, page after page, following `next` to the end.
  Stream<Medicine> medicines({
    int? limit,
    String? cursor,
    DateTime? updatedSince,
    String? q,
    String? generic,
    String? form,
    int? manufacturer,
    String? type,
    bool? dgdaListed,
  }) async* {
    var next = cursor;

    while (true) {
      final page = await listMedicines(
        limit: limit,
        cursor: next,
        updatedSince: updatedSince,
        q: q,
        generic: generic,
        form: form,
        manufacturer: manufacturer,
        type: type,
        dgdaListed: dgdaListed,
      );

      for (final medicine in page.items) {
        yield medicine;
      }

      if (page.next == null) {
        return;
      }

      next = page.next;
    }
  }

  /// The best matches for a person typing a name, best match first. [limit] is 1 to 10; a bigger number returns 10.
  ///
  /// [offset] skips that many of the best matches, to show the next page. [form] keeps only medicines in that dosage
  /// form, [manufacturer] only those of the manufacturer with that ID, and [type] only those of that medicine system
  /// (`allopathic`, `homoeopathic`, `herbal`, `ayurvedic` or `unani`). [dgdaListed] `true` keeps only medicines on the
  /// DGDA register, `false` only those not on it.
  Future<SearchResult> search(
    String q, {
    int? limit,
    int? offset,
    String? form,
    int? manufacturer,
    String? type,
    bool? dgdaListed,
  }) async {
    return SearchResult(
      await _json('/v1/medicines/search', {
        'q': q,
        'limit': ?limit?.toString(),
        'offset': ?offset?.toString(),
        'form': ?form,
        'manufacturer': ?manufacturer?.toString(),
        'type': ?type,
        'dgda_listed': ?dgdaListed?.toString(),
      }),
    );
  }

  /// Find exact GTIN matches. The API validates the check digit and returns reviewed package matches only.
  /// [limit] is 1 to 10. [expand] needs a paid plan: a free key gets `403 plan_required`.
  Future<SearchResult> searchByBarcode(String code, {int? limit, int? offset, String? expand}) async {
    return SearchResult(
      await _json('/v1/medicines/barcode', {
        'code': code,
        'limit': ?limit?.toString(),
        'offset': ?offset?.toString(),
        'expand': ?expand,
      }),
    );
  }

  /// One medicine by its ID in any profile, an old ID, or its UUID.
  Future<MedicineDetail> getMedicine(String ref) async {
    return MedicineDetail(await _json('/v1/medicines/${Uri.encodeComponent(ref)}', {}));
  }

  /// Up to 10 medicines by ID in one call, as [LookupResult.items] in the order of [refs].
  ///
  /// A ref is an ID in any profile, an old ID or a UUID. A ref that names no
  /// medicine comes back with a null `medicine` and an `error`, not as an
  /// exception. Each ref counts as one request against the minute and the
  /// month, so a batch fits in what is left or is refused whole. The answer
  /// leaves out the monograph: use [getMedicine] for that.
  Future<LookupResult> lookupMedicines(List<String> refs) async {
    final response = await _transport.postJson(Uri.parse('$baseUrl/v1/medicines/lookup'), {'refs': refs});

    return LookupResult(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
  }

  /// One page of manufacturers that make at least one medicine, in ID order.
  ///
  /// [limit] is 1 to 10 (the API's default is 10; a bigger number returns 10). [cursor] is the `next`
  /// value from the page before. [updatedSince] keeps only manufacturers
  /// changed at or after that time, oldest change first.
  Future<ManufacturerPage> listManufacturers({int? limit, String? cursor, DateTime? updatedSince}) async {
    final query = {
      'limit': ?limit?.toString(),
      'cursor': ?cursor,
      'updated_since': ?(updatedSince == null ? null : _formatTime(updatedSince)),
    };

    return ManufacturerPage(await _json('/v1/manufacturers', query));
  }

  /// Every manufacturer, page after page, following `next` to the end.
  Stream<Manufacturer> manufacturers({int? limit, String? cursor, DateTime? updatedSince}) async* {
    var next = cursor;

    while (true) {
      final page = await listManufacturers(limit: limit, cursor: next, updatedSince: updatedSince);

      for (final manufacturer in page.items) {
        yield manufacturer;
      }

      if (page.next == null) {
        return;
      }

      next = page.next;
    }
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
    final uri = Uri.parse('$baseUrl$path');
    final response = await _transport.get(query.isEmpty ? uri : uri.replace(queryParameters: query), auth: true);

    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }
}

String _formatTime(DateTime time) {
  final utc = time.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');

  return '${utc.year.toString().padLeft(4, '0')}-${two(utc.month)}-${two(utc.day)}'
      'T${two(utc.hour)}:${two(utc.minute)}:${two(utc.second)}Z';
}
