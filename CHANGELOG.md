# Changelog

## 0.7.0 (29 Dec, 2026)

- Breaking: `listMedicines()`, `medicines()` and `search()` give a short record, `MedicineCard`, for each medicine. `listManufacturers()` and `manufacturers()` give a `ManufacturerCard`.
- Breaking: `Manufacturer.names` is `null`, not empty, when the API sent only the manufacturer's `id` and `name`.
- Added `listMedicinesFull()`, `medicinesFull()`, `searchFull()`, `listManufacturersFull()` and `manufacturersFull()`: the same calls with whole records (`view=full`), on a paid plan.
- `expand: 'manufacturer'` on the medicine lists, `search()`, `getMedicine()` and `lookupMedicines()`, on a paid plan.
- `getMedicine()`, `lookupMedicines()` and `searchByBarcode()` still give whole records on every plan.
- Docs: `daily_search_limit`: a free or test key reached its searches for the day. It is not retried.
- Docs: the barcode call is in the list of methods, and the README says manufacturers.

How to upgrade: `brand`, `strength`, `dosageForm`, `price`, `pricePer`, `productImage` and the IDs are on the card.
For more, call `getMedicine(uuid)`, or the `Full` call on a paid plan.

## 0.6.0 (22 Dec, 2026)

- Fixed: `names`, `dgdaListed`, `medicines` and `updatedAt` threw on a medicine's manufacturer. The API sends only its
  `id` and `name` there, unless the request asks for `expand: 'manufacturer'`.
- Breaking: `Manufacturer.dgdaListed`, `medicines` and `updatedAt` can be `null`.

## 0.5.0 (21 Dec, 2026)

- `search()` takes `offset` to page through the matches, and the filters `form`, `manufacturer`, `type` and `dgdaListed`.
- `listMedicines()` and `medicines()` take `type` and `dgdaListed`.
- Added `Medicine.displayBrand`: the brand to show people. The API never sends null.
- Docs and comments match the API: free plan 300 requests a month, pages and lookups of at most 10, `403 app_limit`, no Agency plan.
- Document every API error code. `daily_page_limit`, `sweep_paused` and `daily_limit` are not retried, like `quota_exceeded`.
- Add `searchByBarcode` for exact GTIN lookup with paging and manufacturer expansion.

## 0.4.0 (2 Dec, 2026)

- Breaking: `Medicine.manufacturer` is now the `Manufacturer` object, or `null` when a medicine has none, not a `String`. Read `medicine.manufacturer?.name`.
- Breaking: removed `Medicine.manufacturerId`. Read `medicine.manufacturer?.id`.

## 0.3.0 (2 Dec, 2026)

- Added `Medicine.manufacturerId`, the ID for `getManufacturer()`.
- `listMedicines()` and `medicines()` take `generic`, `form` and `manufacturer` filters. Each is sent only when set.
- Added `lookupMedicines(refs)`: up to 100 medicines by ID in one call, with a `LookupResult` of `LookupItem`s in the order sent. Each ref counts as one request.
- Added `listManufacturers()`, `manufacturers()` (a `Stream` that pages to the end) and `getManufacturer(id)`, with the models `Manufacturer`, `ManufacturerName`, `ManufacturerAbout` and `ManufacturerPage`.
- The API no longer has the error code `plan_limit`. A 403 still throws `PlanException`, and any code the SDK does not know is still passed through in `code`.

## 0.2.0 (29 Nov, 2026)

- Removed `Medicine.sourceUrl`. The API no longer sends `source_url`, the page a record was read from.
- Every picture in `product_image` and `images` is one Oushodh keeps, at `/v1/images/<sha256>.<jpg|png|webp>`: a picture can now be PNG or WebP as well as JPEG. The address of a picture at its source is never given.
- `price_source` and each price's and monograph's `source` are `dgda` or `other`.

## 0.1.0 (12 Nov, 2026)

- First version of the SDK for the Oushodh API `/v1`.
- `Oushodh` client: `meta()`, `listMedicines()`, `medicines()` (a `Stream` that pages to the end), `search()`, `getMedicine()`, `imageUrl()` and `getImage()`.
- Models for every schema in the OpenAPI spec: `Medicine`, `MedicineDetail`, `Monograph`, `Page`, `SearchResult` and `Meta`. Each keeps its JSON, unknown fields included.
- One exception class per family, all extending `OushodhException`.
- Retries on `429 rate_limited` (after `Retry-After`), on `5xx` and on network errors.
- Runs on the Dart VM, in Flutter and on the web. `OUSHODH_API_KEY` is read where the platform has an environment.
