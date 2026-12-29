# Oushodh for Dart and Flutter

The official Dart SDK for the [Oushodh API](https://oushodh.dev/docs): medicine data for Bangladesh, checked against the DGDA register.

- Pure Dart. It runs in Flutter apps (Android, iOS, desktop and web) and on Dart servers.
- One runtime dependency: [`package:http`](https://pub.dev/packages/http).
- Async throughout: every call returns a `Future`, and paging is a `Stream`.
- Typed models that keep the JSON they came from, so new API fields are never lost.
- Retries on rate limits, server errors and network errors.

Full API reference: <https://oushodh.dev/docs>.

## Install

Install it from [pub.dev](https://pub.dev/packages/oushodh):

```sh
dart pub add oushodh
```

In a Flutter app, run `flutter pub add oushodh`.

The SDK needs Dart 3.11 or newer.

## Quick start

Sign up at <https://app.oushodh.dev/sign-up> with your email or Google. A new account starts free: one key on a test app, 300 requests a month and 10 a minute. On the API keys page, add a test app, then make a key for it. A key starts with `oush_` and is shown once. A production app needs a plan; plans start at $5 a month (<https://oushodh.dev/pricing>).

```dart
import 'package:oushodh/oushodh.dart';

Future<void> main() async {
  final oushodh = Oushodh(apiKey: 'YOUR_API_KEY');

  final napa = await oushodh.getMedicine('MED-012933');

  print('${napa.productName} ${napa.prices.unit?.amount}');

  oushodh.close();
}
```

With no `apiKey`, the client reads the `OUSHODH_API_KEY` environment variable. That works where the platform has an environment: the Dart VM, servers and command-line tools. On the web there is none, so pass the key. With no key at all, the constructor throws an `OushodhException`.

## Configuration

| Option       | Default                   | What it does                                                   |
| ------------ | ------------------------- | -------------------------------------------------------------- |
| `apiKey`     | `OUSHODH_API_KEY`         | Your API key                                                   |
| `baseUrl`    | `https://api.oushodh.dev` | Where the API lives                                            |
| `timeout`    | 30 seconds                | How long one attempt may take                                  |
| `maxRetries` | `2`                       | Retries after a `429 rate_limited`, a `5xx` or a network error |
| `httpClient` | a new `http.Client`       | Another `http.Client` to use, for tests or a proxy             |

```dart
final oushodh = Oushodh(
  apiKey: 'YOUR_API_KEY',
  timeout: const Duration(seconds: 10),
  maxRetries: 4,
);
```

Call `close()` when you are done. It closes the `http.Client` the SDK made, and leaves one you passed in open.

## Methods

### `meta()`

The account the key belongs to. Use it to check that a key works.

```dart
final meta = await oushodh.meta();

print('${meta.client} ${meta.idProfile} ${meta.medicines} ${meta.lastImport}');
```

### `listMedicines()`

One page of medicines, in the order of their permanent number. It returns a `Page` with `items`, `next` and `total`. Each item is a [short record](#short-and-whole-records).

```dart
final page = await oushodh.listMedicines(limit: 10, q: 'napa');

print('${page.total} ${page.items.length} ${page.next}');
```

| Argument       | What it does                                                                                       |
| -------------- | -------------------------------------------------------------------------------------------------- |
| `limit`        | 1 to 10. The API's default is 10. A bigger number returns 10.                                      |
| `cursor`       | The `next` value from the page before.                                                             |
| `updatedSince` | A `DateTime`. Keeps only medicines changed at or after it, oldest change first.                    |
| `q`            | Keeps medicines whose brand, generic or manufacturer starts with these words, or whose ID matches. |
| `generic`      | Keeps only medicines with this generic name.                                                       |
| `form`         | Keeps only medicines in this dosage form, such as `Tablet`.                                        |
| `manufacturer` | An `int`: a manufacturer ID. Keeps only that manufacturer's medicines.                             |
| `type`         | `allopathic`, `homoeopathic`, `herbal`, `ayurvedic` or `unani`. Keeps only that medicine system.   |
| `dgdaListed`   | A `bool`. `true` keeps medicines on the DGDA register, `false` those not on it.                    |
| `expand`       | `manufacturer` puts each medicine's whole manufacturer in it, on a paid plan.                      |

Each filter is sent only when you set it.

### `medicines()`

Every medicine, page after page, as a `Stream<MedicineCard>`. It takes the same arguments as `listMedicines()`. See [Paging](#paging).

```dart
await for (final medicine in oushodh.medicines(limit: 10)) {
  print(medicine.productName);
}
```

### `search()`

The best matches for a person typing a name, best match first. `limit` is 1 to 10, and a bigger number returns 10. Search has no cursor: page on with `offset`.

```dart
final hits = await oushodh.search('napa 500', limit: 10);

print('${hits.total} ${hits.items.firstOrNull?.productName}');
```

`search()` also takes `offset`, `expand` and the filters `form`, `manufacturer`, `type` and `dgdaListed`. They mean the same as in `listMedicines()`. Each is sent only when you set it. Add `limit` to `offset` for the next page.

```dart
final next = await oushodh.search('napa', limit: 10, offset: 10, type: 'allopathic', dgdaListed: true);
```

### Short and whole records

Lists and name search give a short record for each medicine, a `MedicineCard`: `id`, `uuid`, `productName`, `brand`, `strength`, `dosageForm`, `genericName`, `manufacturer`, `price`, `pricePer`, `productImage` and `lastUpdated`. Manufacturer lists give a `ManufacturerCard`: `id`, `name`, `medicineType`, `medicines` and `updatedAt`.

`getMedicine()`, `lookupMedicines()`, `searchByBarcode()` and `getManufacturer()` give the whole record. On a paid plan, `listMedicinesFull()`, `medicinesFull()`, `searchFull()`, `listManufacturersFull()` and `manufacturersFull()` take the same arguments and give whole records too:

```dart
final page = await oushodh.listMedicinesFull(limit: 10);

print(page.items.firstOrNull?.prices.unit?.amount);
```

A medicine's `manufacturer` holds its `id` and `name`, or is `null` when the medicine has none on record. On a paid plan, `expand: 'manufacturer'` puts the whole manufacturer there. Without it, the other fields are `null`.

`Medicine.displayBrand`, on a whole record, is the brand to show people. It is `brand` when nothing needed a change.

### `getMedicine()`

One medicine by its ID in any profile, an old ID or its UUID. It returns a `MedicineDetail`: the medicine with its current ID in your profile, and its `monograph`.

```dart
final napa = await oushodh.getMedicine('MED-012933');

print('${napa.id} ${napa.genericName} ${napa.monograph?.indications}');
```

### `lookupMedicines()`

Up to 10 medicines by ID in one call. Refs are IDs in any profile, old IDs or UUIDs. It returns a `LookupResult` whose `items` keep the order of the refs. A ref that names no medicine is not an exception: its item has a null `medicine` and an `errorCode`, `not_found` or `ambiguous` (a display ID in more than one profile: send the UUID). The medicines have no monograph; use `getMedicine()` for that.

```dart
final result = await oushodh.lookupMedicines(['MED-012933', '01a1ba6f-f4d6-7143-ac84-9376f520eef8', 'MED-999999']);

for (final item in result.items) {
  print('${item.ref} ${item.medicine?.productName ?? item.errorCode}');
}
```

Each ref counts as one request against the minute and the month, so a batch fits in what is left or is refused whole. A test app's key takes at most as many refs as its requests a minute. An empty list or more than 10 refs throws `BadRequestException`.

### `listManufacturers()`

One page of manufacturers that make at least one medicine, in ID order. It returns a `ManufacturerPage` with `items`, `next` and `total`.

```dart
final page = await oushodh.listManufacturers(limit: 10);

print('${page.total} ${page.items.firstOrNull?.name}');
```

| Argument       | What it does                                                                        |
| -------------- | ----------------------------------------------------------------------------------- |
| `limit`        | 1 to 10. The API's default is 10. A bigger number returns 10.                       |
| `cursor`       | The `next` value from the page before.                                              |
| `updatedSince` | A `DateTime`. Keeps only manufacturers changed at or after it, oldest change first. |

### `manufacturers()`

Every manufacturer, page after page, as a `Stream<ManufacturerCard>`. It takes the same arguments as `listManufacturers()`.

```dart
await for (final manufacturer in oushodh.manufacturers()) {
  print('${manufacturer.name} ${manufacturer.medicines}');
}
```

### `getManufacturer()`

One manufacturer by its ID, such as `medicine.manufacturer?.id`. An ID that names none throws `NotFoundException`.

```dart
final manufacturer = await oushodh.getManufacturer(7);

print('${manufacturer.name} ${manufacturer.names?.length} ${manufacturer.about?.paragraphs.firstOrNull}');
```

`about.reviewed` is `false` while no person has checked the profile.

### `imageUrl()` and `getImage()`

The address of a picture, and the picture's bytes, from its file name. See [Images](#images).

```dart
final url = oushodh.imageUrl(file);
final bytes = await oushodh.getImage(file);
```

### Models

Every value no source gives is `null`, never a blank, a zero or an estimate. Field names are the API's names in camelCase: `product_name` is `productName`.

The API only gains fields in `/v1`. Every model keeps the JSON it came from in `json`, so a field the SDK does not know yet is still there: `medicine.json['new_field']`.

## Search by barcode

Use `searchByBarcode` for exact GTIN lookup. Pass the digits as a string to preserve leading zeroes. The API validates the check digit and returns reviewed package matches only. `limit` is 1 to 10 (default 10), `offset` defaults to 0, and `expand` may be `manufacturer`. `expand` needs a paid plan: a free key gets `403 plan_required`, so leave it out.

```dart
final result = await oushodh.searchByBarcode('036000291452');
```

The result uses the same `items` and `total` shape as medicine search. A match identifies a product/package; it does not verify a particular pack's authenticity, batch, or expiry.

## Paging

`listMedicines()` returns one page. Pass its `next` back as `cursor` to get the page after it. `next` is `null` on the last page.

```dart
String? cursor;

do {
  final page = await oushodh.listMedicines(limit: 10, cursor: cursor);

  for (final medicine in page.items) {
    print(medicine.id);
  }

  cursor = page.next;
} while (cursor != null);
```

`medicines()` does this for you and follows `next` to the end. `listManufacturers()` and `manufacturers()` page the same way.

## Sync

Copy the whole database once, then fetch only what changed.

1. The first sync pages through every medicine and keeps the `lastUpdated` of the newest one.
2. Each later sync passes that time as `updatedSince` and pages to the end.

```dart
DateTime? since = await loadLastSync();

await for (final medicine in oushodh.medicines(limit: 10, updatedSince: since)) {
  await save(medicine.uuid, medicine.json);

  if (since == null || medicine.lastUpdated.isAfter(since)) {
    since = medicine.lastUpdated;
  }
}

await storeLastSync(since);
```

- The loop saves short records. To keep whole ones, use `medicinesFull()` on a paid plan.
- `updatedSince` takes a `DateTime`. The SDK sends it in UTC to the whole second, like `2026-11-08T09:30:00Z`.
- "At or after" means a change in the same second is never missed. The medicine that set the time comes back once more.
- Store the `uuid` as the key: it never changes. Show the `id` to people.
- Medicines are never deleted, and IDs are never reused.

## Errors

Every error extends `OushodhException`. It carries `status` (the HTTP status), `code` (from the API) and `message`.

Match on the class or on `code`, never on `message`. The message is for people and may change.

| Class                     | Status | `code`                                                                                                    |
| ------------------------- | ------ | --------------------------------------------------------------------------------------------------------- |
| `BadRequestException`     | 400    | `bad_request`, `invalid_cursor`                                                                           |
| `AuthenticationException` | 401    | `unauthorized`                                                                                            |
| `PlanException`           | 403    | `plan_required`, `plan_expired`                                                                           |
| `NotFoundException`       | 404    | `not_found`                                                                                               |
| `OushodhException`        | 413    | `body_too_large`                                                                                          |
| `RateLimitException`      | 429    | `rate_limited`, `quota_exceeded`, `daily_page_limit`, `daily_search_limit`, `sweep_paused`, `daily_limit` |
| `ServerException`         | 5xx    | `internal`, `busy` (503)                                                                                  |
| `ConnectionException`     | none   | none: the network failed                                                                                  |
| `OushodhTimeoutException` | none   | none: the attempt timed out                                                                               |

`OushodhTimeoutException` extends `ConnectionException`. Both have `status` and `code` set to `null`. An answer whose body is not JSON has `code` set to `null` and the message `HTTP <status>`.

```dart
try {
  await oushodh.getMedicine('MED-999999');
} on NotFoundException {
  print('No medicine has that ID');
} on PlanException catch (e) {
  if (e.code == 'plan_expired') {
    print('Renew your plan to read medicines');
  }
} on RateLimitException catch (e) {
  print('Try again in ${e.retryAfter} seconds');
}
```

The SDK never puts your key in an error message or a URL.

## Retries and rate limits

Your plan sets how many requests each key may make in a minute (60 a minute on Developer). It also sets how many your account may make in a month.

An account with no plan is on the free tier: test apps only, one key, 10 requests a minute and 300 a month for the whole account. On a plan, a test app's keys run at 10 a minute and share the plan's monthly requests.

- Over the minute's limit, the API answers `429 rate_limited`. The `Retry-After` header says how many seconds to wait. The SDK waits that long and tries again.
- `429 quota_exceeded` means the month's requests are used up. `Retry-After` runs to the start of next month.
- `429 daily_page_limit`, `daily_search_limit`, `sweep_paused` and `daily_limit` mean a daily cap. `Retry-After` runs to
  midnight in Bangladesh (Asia/Dhaka).
- For those five codes the SDK never waits. It throws at once, and `RateLimitException.retryAfter` holds the seconds.
- After a `5xx` or a network error, the SDK waits a short, growing time with jitter and tries again.
- It never retries a `400`, `401`, `403` or `404`: the same request gets the same answer.
- It retries at most `maxRetries` times. Set `maxRetries: 0` to turn retries off.

Every route reads data (`lookupMedicines()` is a POST, but only a read), so a retry is always safe.

## Plans

Every plan reads the same medicines: lists, search, lookups by ID, images and `updated_since` sync. Plans differ in requests a month, requests a minute per key, the number of API keys, and how many production apps the account may have (Developer 1, Team up to 5, Custom as agreed in writing). The portal enforces the limit and answers `403 app_limit`.

`PlanException` with `code` `plan_required` means the call needs a paid plan: the manufacturer endpoints, the `Full` calls and `expand: 'manufacturer'`. With `code` `plan_expired` it means the account's plan has ended, or a production app's key has no plan: the free tier runs test apps only.

## Images

`productImage` is the address of a medicine's picture. On a whole record, `images` lists every picture. Every picture is one Oushodh keeps, at `/v1/images/<sha256>.<jpg|png|webp>`.

```dart
const file = '50d858e0985ecc7f60418aaf0cc5ab587f42c2570a884095a9e8ccacd0f6545c.jpg';

final url = oushodh.imageUrl(file);
final bytes = await oushodh.getImage(file);
```

Both take the file name, not a URL. Pictures need no key, so `getImage()` sends none and returns the bytes as a `Uint8List`. A picture never changes, so you can cache it for a year.

## Flutter

The library uses `dart:io` only to read `OUSHODH_API_KEY`, through a conditional import, so the same code runs on mobile, desktop and the web.

Anyone who has your app can read a key that ships inside it. For an app you give to the public, keep the key on your server and let the app ask your server. Put the key in the app only when you control every copy of it, such as an internal tool.

Pictures need no key. Show one with `Image.network(oushodh.imageUrl(file))`.

## Testing your code

Pass a `MockClient` from `package:http/testing.dart` to answer requests without the network:

```dart
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final oushodh = Oushodh(
  apiKey: 'oush_test_123',
  httpClient: MockClient(
    (request) async => http.Response('{"client":"test","id_profile":"default","medicines":0,"last_import":null}', 200),
  ),
);
```

## Development

The client lives in `lib/src/client.dart`. Models are in `lib/src/models/`, exceptions in `lib/src/errors/`, and the HTTP transport and retries in `lib/src/http/`. `lib/oushodh.dart` exports the public names.

```sh
dart pub get
dart format --set-exit-if-changed .
dart analyze --fatal-infos
dart test
dart test -p chrome
```

## Release

For maintainers. Set the version in `pubspec.yaml` and `lib/src/version.dart`, and move the CHANGELOG entry under it. Pushing a `v*` tag runs the Release workflow, which publishes to pub.dev with trusted publishing (OIDC).

## Links

- API docs: <https://oushodh.dev/docs>
- API keys: <https://app.oushodh.dev>

## License

MIT. See [LICENSE](LICENSE).
