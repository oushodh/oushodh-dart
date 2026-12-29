import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:oushodh/oushodh.dart';
import 'package:test/test.dart';

const key = 'oush_test_123';

Map<String, dynamic> medicine(String id) {
  return {
    'id': id,
    'uuid': '01a1ba6f-f4d6-7143-ac84-9376f520eef8',
    'brand': 'Napa',
    'display_brand': 'Napa',
    'category': null,
    'product_name': 'Napa 500 mg Tablet',
    'product_image': null,
    'images': <String>[],
    'unit': 'Strip',
    'size': '10 Tablets',
    'price': 1.2,
    'price_per': 'unit',
    'price_source': 'dgda_price',
    'unit_prices': [
      {'size': null, 'price': 1},
    ],
    'prices': {
      'currency': 'BDT',
      'unit': {'amount': 1.2, 'source': 'dgda_price'},
      'sizes': <Object>[],
      'strip': {'amount': 12, 'units': 10, 'source': 'dgda_price'},
      'packs': [
        {'amount': 360, 'units': null, 'label': "30's pack", 'source': 'dgda_price'},
      ],
    },
    'description_en': null,
    'description_bn': null,
    'dosage_form': 'Tablet',
    'strength': '500 mg',
    'generic_name': 'Paracetamol',
    'manufacturer': manufacturer(7),
    'last_updated': '2026-11-09T15:27:34Z',
    'dgda_listed': true,
    'medicine_type': 'allopathic',
    'new_field': 'kept',
  };
}

Map<String, dynamic> manufacturer(int id) {
  return {
    'id': id,
    'name': 'Beximco Pharmaceuticals PLC.',
    'names': [
      {'name': 'Beximco Pharma', 'role': 'division'},
    ],
    'dgda_listed': true,
    'address': null,
    'licence': 'L-1',
    'licence_bio': null,
    'licence_non_bio': 'N-1',
    'licence_valid_until': '2027-01-01',
    'dgda_status': 'Active',
    'medicine_type': 'allopathic',
    'website': 'https://www.example.com',
    'about': {
      'paragraphs': ['A maker.'],
      'reviewed': false,
    },
    'medicines': 120,
    'updated_at': '2026-11-09T15:27:34Z',
  };
}

http.Response json(Object body, {int status = 200, Map<String, String> headers = const {}}) {
  return http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json', ...headers});
}

http.Response error(int status, String code, {Map<String, String> headers = const {}}) {
  return json(
    {
      'error': {'code': code, 'message': 'Message for people'},
    },
    status: status,
    headers: headers,
  );
}

/// A client whose every request goes to [handler], with the requests kept in [requests].
(Oushodh, List<http.Request>) client(Future<http.Response> Function(http.Request) handler, {int maxRetries = 2}) {
  final requests = <http.Request>[];
  final mock = MockClient((request) {
    requests.add(request);

    return handler(request);
  });

  return (Oushodh(apiKey: key, baseUrl: 'http://api.test/', maxRetries: maxRetries, httpClient: mock), requests);
}

void main() {
  group('routes', () {
    test('meta sends the key and the user agent', () async {
      final (oushodh, requests) = client(
        (_) async => json({'client': 'Test', 'id_profile': 'default', 'medicines': 3, 'last_import': null}),
      );
      final meta = await oushodh.meta();

      expect(requests.single.url.toString(), 'http://api.test/v1/meta');
      expect(requests.single.method, 'GET');
      expect(requests.single.headers['Authorization'], 'Bearer $key');
      expect(requests.single.headers['User-Agent'], 'oushodh-dart/$version');
      expect(meta.client, 'Test');
      expect(meta.idProfile, 'default');
      expect(meta.medicines, 3);
      expect(meta.lastImport, isNull);
    });

    test('listMedicines sends every parameter and reads the page', () async {
      final (oushodh, requests) = client(
        (_) async => json({
          'items': [medicine('MED-000001')],
          'next': 'abc',
          'total': 9,
        }),
      );
      final page = await oushodh.listMedicinesFull(
        limit: 10,
        cursor: 'xyz',
        updatedSince: DateTime.utc(2026, 11, 8, 9, 30, 0, 123),
        q: 'napa 500',
      );

      expect(requests.single.url.path, '/v1/medicines');
      expect(requests.single.url.queryParameters, {
        'limit': '10',
        'cursor': 'xyz',
        'updated_since': '2026-11-08T09:30:00Z',
        'q': 'napa 500',
        'view': 'full',
      });
      expect(page.total, 9);
      expect(page.next, 'abc');

      final napa = page.items.single;

      expect(napa.id, 'MED-000001');
      expect(napa.productName, 'Napa 500 mg Tablet');
      expect(napa.price, 1.2);
      expect(napa.unitPrices.single.price, 1.0);
      expect(napa.prices.unit?.amount, 1.2);
      expect(napa.prices.strip?.units, 10);
      expect(napa.prices.packs.single.units, isNull);
      expect(napa.prices.sizes, isEmpty);
      expect(napa.lastUpdated, DateTime.utc(2026, 11, 9, 15, 27, 34));
      expect(napa.dgdaListed, isTrue);
      expect(napa.medicineType, 'allopathic');
      expect(napa.json['new_field'], 'kept');
    });

    test('listMedicines sends generic, form and manufacturer only when set', () async {
      final (oushodh, requests) = client((_) async => json({'items': <Object>[], 'next': null, 'total': 0}));

      await oushodh.listMedicines();
      await oushodh.listMedicines(generic: 'Paracetamol', form: 'Tablet', manufacturer: 7);

      expect(requests[0].url.queryParameters, isEmpty);
      expect(requests[1].url.queryParameters, {'generic': 'Paracetamol', 'form': 'Tablet', 'manufacturer': '7'});
    });

    test('medicines passes the filters on every page', () async {
      final (oushodh, requests) = client(
        (r) async =>
            json({'items': <Object>[], 'next': r.url.queryParameters.containsKey('cursor') ? null : 'c2', 'total': 0}),
      );

      await oushodh.medicines(manufacturer: 7, form: 'Tablet').toList();

      expect(requests, hasLength(2));
      expect(requests.every((r) => r.url.queryParameters['manufacturer'] == '7'), isTrue);
      expect(requests.every((r) => r.url.queryParameters['form'] == 'Tablet'), isTrue);
    });

    test('lists and search give cards', () async {
      final card = {
        'id': 'MED-012933',
        'uuid': '01a1ba6f-f4d6-7143-ac84-9376f520eef8',
        'product_name': 'Napa 500 mg Tablet',
        'brand': 'Napa',
        'strength': '500 mg',
        'dosage_form': 'Tablet',
        'generic_name': 'Paracetamol',
        'manufacturer': {'id': 7, 'name': 'Beximco Pharmaceuticals PLC.'},
        'price': 1.2,
        'price_per': 'unit',
        'product_image': null,
        'last_updated': '2026-11-09T15:27:34Z',
      };
      final (oushodh, requests) = client(
        (_) async => json({
          'items': [card, medicine('MED-000001')],
          'next': null,
          'total': 2,
        }),
      );
      final listed = await oushodh.medicines().toList();
      final found = (await oushodh.search('napa')).items.first;

      expect(listed.map((m) => m.id), ['MED-012933', 'MED-000001']);
      expect((found.productName, found.brand, found.strength), ('Napa 500 mg Tablet', 'Napa', '500 mg'));
      expect((found.dosageForm, found.genericName), ('Tablet', 'Paracetamol'));
      expect((found.price, found.pricePer, found.productImage), (1.2, 'unit', null));
      expect(found.lastUpdated, DateTime.utc(2026, 11, 9, 15, 27, 34));
      expect(found.manufacturer?.dgdaListed, isNull);
      expect(requests.first.url.query, isEmpty);
    });

    test('manufacturer lists give cards', () async {
      final card = {
        'id': 7,
        'name': 'Beximco Pharmaceuticals PLC.',
        'medicine_type': null,
        'medicines': 120,
        'updated_at': '2026-11-09T15:27:34Z',
      };
      final (oushodh, _) = client(
        (_) async => json({
          'items': [card, manufacturer(8)],
          'next': null,
          'total': 2,
        }),
      );
      final items = (await oushodh.listManufacturers()).items;

      expect(items.map((m) => (m.id, m.medicines)), [(7, 120), (8, 120)]);
      expect(items.first.medicineType, isNull);
      expect(items.first.updatedAt, DateTime.utc(2026, 11, 9, 15, 27, 34));
    });

    test('the full calls send view and give whole records', () async {
      final (oushodh, requests) = client((r) async {
        final item = r.url.path.contains('manufacturers') ? manufacturer(7) : medicine('MED-000001');

        return json({
          'items': [item],
          'next': null,
          'total': 1,
        });
      });

      expect((await oushodh.medicinesFull(expand: 'manufacturer').single).prices.currency, 'BDT');
      expect((await oushodh.searchFull('napa', expand: 'manufacturer')).items.single.dgdaListed, isTrue);
      expect((await oushodh.listManufacturersFull()).items.single.licence, 'L-1');
      expect((await oushodh.manufacturersFull().single).names, hasLength(1));
      expect(requests.map((r) => r.url.query), [
        'view=full&expand=manufacturer',
        'q=napa&view=full&expand=manufacturer',
        'view=full',
        'view=full',
      ]);
    });

    test('getMedicine and lookupMedicines send expand', () async {
      final (oushodh, requests) = client((_) async => json({'items': <Object>[]}));

      await oushodh.getMedicine('MED-000001', expand: 'manufacturer');
      await oushodh.lookupMedicines(['MED-000001'], expand: 'manufacturer');

      expect(requests.map((r) => r.url.query), ['expand=manufacturer', 'expand=manufacturer']);
      expect(requests.last.url.path, '/v1/medicines/lookup');
    });

    test('manufacturer can be the short object the API sends by default', () {
      final maker = Medicine({
        ...medicine('MED-000001'),
        'manufacturer': {'id': 7, 'name': 'Beximco Pharmaceuticals PLC.'},
      }).manufacturer!;

      expect((maker.id, maker.name), (7, 'Beximco Pharmaceuticals PLC.'));
      expect(maker.names, isNull);
      expect(maker.dgdaListed, isNull);
      expect(maker.medicines, isNull);
      expect(maker.updatedAt, isNull);
    });

    test('manufacturer is the manufacturer object, or null', () async {
      final maker = Medicine(medicine('MED-000001')).manufacturer!;
      expect(maker.id, 7);
      expect(maker.name, 'Beximco Pharmaceuticals PLC.');
      expect(maker.names?.single.name, 'Beximco Pharma');
      expect(maker.about?.paragraphs, ['A maker.']);
      expect(Medicine({...medicine('MED-000001'), 'manufacturer': null}).manufacturer, isNull);
    });

    test('lookupMedicines posts the refs as JSON and reads found and missing items', () async {
      final (oushodh, requests) = client(
        (_) async => json({
          'items': [
            {'ref': 'MED-000001', 'medicine': medicine('MED-000001')},
            {
              'ref': 'MED-999999',
              'medicine': null,
              'error': {'code': 'not_found', 'message': 'No medicine has this ID.'},
            },
          ],
        }),
      );
      final result = await oushodh.lookupMedicines(['MED-000001', 'MED-999999']);

      expect(requests.single.method, 'POST');
      expect(requests.single.url.path, '/v1/medicines/lookup');
      expect(requests.single.headers['Content-Type'], startsWith('application/json'));
      expect(requests.single.headers['Authorization'], 'Bearer $key');
      expect(jsonDecode(requests.single.body), {
        'refs': ['MED-000001', 'MED-999999'],
      });
      expect(result.items.map((i) => i.ref), ['MED-000001', 'MED-999999']);
      expect(result.items[0].medicine?.productName, 'Napa 500 mg Tablet');
      expect(result.items[0].errorCode, isNull);
      expect(result.items[1].medicine, isNull);
      expect(result.items[1].errorCode, 'not_found');
      expect(result.items[1].errorMessage, 'No medicine has this ID.');
    });

    test('lookupMedicines retries a 5xx and throws BadRequestException on 400', () async {
      var calls = 0;
      final (oushodh, requests) = client((_) async {
        calls++;

        return calls == 1 ? error(500, 'internal') : json({'items': <Object>[]});
      });

      expect((await oushodh.lookupMedicines(['a'])).items, isEmpty);
      expect(requests, hasLength(2));

      final (bad, _) = client((_) async => error(400, 'bad_request'));

      await expectLater(bad.lookupMedicines([]), throwsA(isA<BadRequestException>()));
    });

    test('listManufacturers sends its parameters and reads the page', () async {
      final (oushodh, requests) = client(
        (_) async => json({
          'items': [manufacturer(7)],
          'next': 'n',
          'total': 1,
        }),
      );
      final page = await oushodh.listManufacturers(
        limit: 10,
        cursor: 'xyz',
        updatedSince: DateTime.utc(2026, 11, 8, 9, 30),
      );

      expect(requests.single.url.path, '/v1/manufacturers');
      expect(requests.single.url.queryParameters, {
        'limit': '10',
        'cursor': 'xyz',
        'updated_since': '2026-11-08T09:30:00Z',
      });
      expect(page.total, 1);
      expect(page.next, 'n');
      expect(page.items.single.name, 'Beximco Pharmaceuticals PLC.');
    });

    test('manufacturers pages to the end', () async {
      final (oushodh, requests) = client(
        (r) async => json({
          'items': [manufacturer(r.url.queryParameters.containsKey('cursor') ? 8 : 7)],
          'next': r.url.queryParameters.containsKey('cursor') ? null : 'c2',
          'total': 2,
        }),
      );

      expect((await oushodh.manufacturers().toList()).map((m) => m.id), [7, 8]);
      expect(requests, hasLength(2));
    });

    test('getManufacturer reads every field', () async {
      final (oushodh, requests) = client((_) async => json(manufacturer(7)));
      final maker = await oushodh.getManufacturer(7);

      expect(requests.single.url.path, '/v1/manufacturers/7');
      expect(maker.id, 7);
      expect(maker.names?.single.name, 'Beximco Pharma');
      expect(maker.names?.single.role, 'division');
      expect(maker.dgdaListed, isTrue);
      expect(maker.address, isNull);
      expect(maker.licence, 'L-1');
      expect(maker.licenceBio, isNull);
      expect(maker.licenceNonBio, 'N-1');
      expect(maker.licenceValidUntil, '2027-01-01');
      expect(maker.dgdaStatus, 'Active');
      expect(maker.medicineType, 'allopathic');
      expect(maker.website, 'https://www.example.com');
      expect(maker.about?.paragraphs, ['A maker.']);
      expect(maker.about?.reviewed, isFalse);
      expect(maker.medicines, 120);
      expect(maker.updatedAt, DateTime.utc(2026, 11, 9, 15, 27, 34));
    });

    test('getManufacturer reads a null about and 404 throws NotFoundException', () async {
      final (oushodh, _) = client((_) async => json({...manufacturer(7), 'about': null}));

      expect((await oushodh.getManufacturer(7)).about, isNull);

      final (missing, _) = client((_) async => error(404, 'not_found'));

      await expectLater(missing.getManufacturer(1), throwsA(isA<NotFoundException>()));
    });

    test('updatedSince is sent in UTC', () async {
      final (oushodh, requests) = client((_) async => json({'items': <Object>[], 'next': null, 'total': 0}));

      await oushodh.listMedicines(updatedSince: DateTime.parse('2026-11-08T15:30:00+06:00'));

      expect(requests.single.url.queryParameters['updated_since'], '2026-11-08T09:30:00Z');
    });

    test('listMedicines with no parameters sends no query', () async {
      final (oushodh, requests) = client((_) async => json({'items': <Object>[], 'next': null, 'total': 0}));

      await oushodh.listMedicines();

      expect(requests.single.url.toString(), 'http://api.test/v1/medicines');
    });

    test('search sends q and limit', () async {
      final (oushodh, requests) = client(
        (_) async => json({
          'items': [medicine('MED-000001')],
          'total': 40,
        }),
      );
      final hits = await oushodh.search('napa', limit: 10);

      expect(requests.single.url.path, '/v1/medicines/search');
      expect(requests.single.url.queryParameters, {'q': 'napa', 'limit': '10'});
      expect(hits.total, 40);
      expect(hits.items.single.brand, 'Napa');
    });

    test('search sends offset and the filters only when set', () async {
      final (oushodh, requests) = client((_) async => json({'items': <Object>[], 'total': 0}));

      await oushodh.search(
        'napa',
        limit: 10,
        offset: 20,
        form: 'Tablet',
        manufacturer: 42,
        type: 'allopathic',
        dgdaListed: false,
      );
      await oushodh.search('napa');

      expect(requests.first.url.queryParameters, {
        'q': 'napa',
        'limit': '10',
        'offset': '20',
        'form': 'Tablet',
        'manufacturer': '42',
        'type': 'allopathic',
        'dgda_listed': 'false',
      });
      expect(requests.last.url.query, 'q=napa');
    });

    test('listMedicines sends type and dgda_listed', () async {
      final (oushodh, requests) = client((_) async => json({'items': <Object>[], 'next': null, 'total': 0}));

      await oushodh.listMedicines(type: 'herbal', dgdaListed: true);

      expect(requests.single.url.queryParameters, {'type': 'herbal', 'dgda_listed': 'true'});
    });

    test('displayBrand reads present, null and absent', () {
      final present = Medicine({...medicine('MED-1'), 'display_brand': 'Priga', 'brand': 'Priga 25 Capsule'});
      final nulled = Medicine({...medicine('MED-2'), 'display_brand': null});
      final absent = Medicine(medicine('MED-3')..remove('display_brand'));

      expect(present.displayBrand, 'Priga');
      expect(nulled.displayBrand, 'Napa');
      expect(absent.displayBrand, 'Napa');
    });

    test('searchByBarcode sends the code and options', () async {
      final (oushodh, requests) = client(
        (_) async => json({
          'items': [medicine('MED-000001')],
          'total': 1,
        }),
      );
      final result = await oushodh.searchByBarcode('036000291452', limit: 5, offset: 10, expand: 'manufacturer');

      expect(requests.single.url.path, '/v1/medicines/barcode');
      expect(requests.single.url.queryParameters, {
        'code': '036000291452',
        'limit': '5',
        'offset': '10',
        'expand': 'manufacturer',
      });
      expect(result.total, 1);
    });

    test('getMedicine escapes the ref and reads the monograph', () async {
      final (oushodh, requests) = client(
        (_) async => json({
          ...medicine('MED-012933'),
          'monograph': {
            'source': 'label',
            'indications': 'Fever',
            'composition': null,
            'pharmacology': null,
            'dosage': null,
            'interactions': null,
            'contraindications': null,
            'side_effects': null,
            'pregnancy_lactation': null,
            'precautions': null,
            'overdose': null,
            'storage': null,
          },
        }),
      );
      final detail = await oushodh.getMedicine('MED/1 ?');

      expect(requests.single.url.toString(), 'http://api.test/v1/medicines/MED%2F1%20%3F');
      expect(detail.monograph?.indications, 'Fever');
      expect(detail.monograph?.sideEffects, isNull);
    });

    test('a medicine with no monograph', () async {
      final (oushodh, _) = client((_) async => json({...medicine('MED-000001'), 'monograph': null}));

      expect((await oushodh.getMedicine('MED-000001')).monograph, isNull);
    });
  });

  test('medicines pages to the end', () async {
    final (oushodh, requests) = client((request) async {
      final cursor = request.url.queryParameters['cursor'];

      if (cursor == null) {
        return json({
          'items': [medicine('MED-000001'), medicine('MED-000002')],
          'next': 'page2',
          'total': 3,
        });
      }

      return json({
        'items': [medicine('MED-000003')],
        'next': null,
        'total': 3,
      });
    });
    final ids = await oushodh.medicines(limit: 2, q: 'napa').map((m) => m.id).toList();

    expect(ids, ['MED-000001', 'MED-000002', 'MED-000003']);
    expect(requests.map((r) => r.url.queryParameters['cursor']), [null, 'page2']);
    expect(
      requests.every((r) => r.url.queryParameters['limit'] == '2' && r.url.queryParameters['q'] == 'napa'),
      isTrue,
    );
  });

  group('images', () {
    const file = '50d858e0985ecc7f60418aaf0cc5ab587f42c2570a884095a9e8ccacd0f6545c.jpg';

    test('imageUrl builds the address', () {
      final (oushodh, _) = client((_) async => http.Response('', 200));

      expect(oushodh.imageUrl(file), 'http://api.test/v1/images/$file');
      expect(oushodh.imageUrl('a/b.jpg'), 'http://api.test/v1/images/a%2Fb.jpg');
    });

    test('getImage returns the bytes and sends no key', () async {
      final (oushodh, requests) = client((_) async => http.Response.bytes([1, 2, 3], 200));
      final bytes = await oushodh.getImage(file);

      expect(bytes, [1, 2, 3]);
      expect(requests.single.url.path, '/v1/images/$file');
      expect(requests.single.headers.containsKey('Authorization'), isFalse);
    });

    test('a missing picture throws NotFoundException', () async {
      final (oushodh, _) = client((_) async => error(404, 'not_found'));

      await expectLater(oushodh.getImage(file), throwsA(isA<NotFoundException>()));
    });
  });

  group('errors', () {
    final families = {
      400: ('bad_request', isA<BadRequestException>()),
      401: ('unauthorized', isA<AuthenticationException>()),
      403: ('plan_expired', isA<PlanException>()),
      404: ('not_found', isA<NotFoundException>()),
      429: ('quota_exceeded', isA<RateLimitException>()),
      500: ('internal', isA<ServerException>()),
    };

    for (final MapEntry(key: status, value: (code, matcher)) in families.entries) {
      test('$status throws its family with status, code and message', () async {
        final (oushodh, _) = client((_) async => error(status, code), maxRetries: 0);

        await expectLater(
          oushodh.meta(),
          throwsA(
            allOf(
              matcher,
              isA<OushodhException>()
                  .having((e) => e.status, 'status', status)
                  .having((e) => e.code, 'code', code)
                  .having((e) => e.message, 'message', 'Message for people'),
            ),
          ),
        );
      });
    }

    test('403 plan_expired is a PlanException', () async {
      final (oushodh, _) = client((_) async => error(403, 'plan_expired'));

      await expectLater(oushodh.meta(), throwsA(isA<PlanException>().having((e) => e.code, 'code', 'plan_expired')));
    });

    test('a body that is not JSON gives no code and HTTP <status>', () async {
      final (oushodh, _) = client((_) async => http.Response('<html>bad gateway</html>', 502), maxRetries: 0);

      await expectLater(
        oushodh.meta(),
        throwsA(
          isA<ServerException>()
              .having((e) => e.status, 'status', 502)
              .having((e) => e.code, 'code', isNull)
              .having((e) => e.message, 'message', 'HTTP 502'),
        ),
      );
    });

    test('a network failure throws ConnectionException', () async {
      final (oushodh, _) = client((_) async => throw http.ClientException('refused'), maxRetries: 0);

      await expectLater(oushodh.meta(), throwsA(isA<ConnectionException>().having((e) => e.status, 'status', isNull)));
    });

    test('a slow answer throws OushodhTimeoutException', () async {
      final mock = MockClient((_) => Future.delayed(const Duration(milliseconds: 200), () => http.Response('{}', 200)));
      final oushodh = Oushodh(apiKey: key, timeout: const Duration(milliseconds: 20), maxRetries: 0, httpClient: mock);

      await expectLater(oushodh.meta(), throwsA(isA<OushodhTimeoutException>()));
    });

    test('the key never appears in an error', () async {
      for (final status in [400, 401, 403, 404, 429, 500]) {
        final (oushodh, _) = client((_) async => error(status, 'x'), maxRetries: 0);

        try {
          await oushodh.meta();
          fail('expected an error');
        } on OushodhException catch (e) {
          expect(e.toString(), isNot(contains(key)));
          expect(e.message, isNot(contains(key)));
        }
      }

      final (oushodh, _) = client((_) async => throw http.ClientException('refused'), maxRetries: 0);

      await expectLater(oushodh.meta(), throwsA(predicate((Object e) => !e.toString().contains(key))));
    });

    test('no key at all throws at construction', () {
      expect(() => Oushodh(apiKey: ''), throwsA(isA<OushodhException>()));
    });
  });

  group('retries', () {
    test('429 rate_limited waits Retry-After, then retries', () async {
      var calls = 0;
      final (oushodh, requests) = client((_) async {
        calls++;

        return calls == 1
            ? error(429, 'rate_limited', headers: {'retry-after': '1'})
            : json({'client': 'Test', 'id_profile': 'default', 'medicines': 0, 'last_import': null});
      });
      final watch = Stopwatch()..start();
      final meta = await oushodh.meta();

      expect(meta.client, 'Test');
      expect(requests, hasLength(2));
      expect(watch.elapsed, greaterThanOrEqualTo(const Duration(milliseconds: 950)));
    });

    for (final code in ['quota_exceeded', 'daily_page_limit', 'sweep_paused', 'daily_limit']) {
      test('429 $code throws at once with retryAfter', () async {
        final (oushodh, requests) = client((_) async => error(429, code, headers: {'retry-after': '86400'}));

        await expectLater(
          oushodh.meta(),
          throwsA(isA<RateLimitException>().having((e) => e.retryAfter, 'retryAfter', 86400)),
        );
        expect(requests, hasLength(1));
      });
    }

    test('a 5xx is retried, then succeeds', () async {
      var calls = 0;
      final (oushodh, requests) = client((_) async {
        calls++;

        return calls == 1
            ? error(503, 'internal')
            : json({'client': 'Test', 'id_profile': 'default', 'medicines': 0, 'last_import': null});
      });

      expect((await oushodh.meta()).client, 'Test');
      expect(requests, hasLength(2));
    });

    test('a network error is retried', () async {
      var calls = 0;
      final (oushodh, requests) = client((_) async {
        calls++;

        if (calls == 1) {
          throw http.ClientException('reset');
        }

        return json({'client': 'Test', 'id_profile': 'default', 'medicines': 0, 'last_import': null});
      });

      expect((await oushodh.meta()).client, 'Test');
      expect(requests, hasLength(2));
    });

    test('retries stop after maxRetries', () async {
      final (oushodh, requests) = client((_) async => error(500, 'internal'), maxRetries: 1);

      await expectLater(oushodh.meta(), throwsA(isA<ServerException>()));
      expect(requests, hasLength(2));
    });

    test('404 is never retried', () async {
      final (oushodh, requests) = client((_) async => error(404, 'not_found'));

      await expectLater(oushodh.getMedicine('MED-999999'), throwsA(isA<NotFoundException>()));
      expect(requests, hasLength(1));
    });
  });
}
