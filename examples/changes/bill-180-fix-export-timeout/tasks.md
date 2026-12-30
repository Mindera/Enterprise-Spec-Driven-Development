# Tasks

## 1. The fix (pull request #618, merged 2026-11-19)

- [x] 1.1 Build `BlobStore` on an HTTP client of its own in `StorageConfig.java`, with the response timeout read from `ledgerly.storage.response-timeout`, set to `5m` in `application.yaml` (covers AC-1, AC-2) and verify a 12,400-row export completes on production with release 2026.11.5

## 2. Owed after the fix

- [x] 2.1 Add `InvoiceExportWorkerIT#completesWhenTheUploadOutlastsTheSharedTimeout`: the worker against the object storage container, the shared timeout at one second, an export that takes three (covers AC-1, AC-2) and verify it fails on the 2026.11.4 tag and passes on main
- [x] 2.2 Add `StorageConfigTest#blobStoreUsesItsOwnResponseTimeout` so that building `BlobStore` on the shared client fails the build (covers AC-2) and verify `./mvnw verify`
- [ ] 2.3 Upload the export in parts so that no request lasts as long as the export, then remove `ledgerly.storage.response-timeout`, and verify a 50,000-row export completes with the shared 30-second timeout. Continues in BILL-184, agreed with Priya Raghavan and Mariana Costa on 2026-11-24

## QA verification

- [x] Q.1 Verify AC-1 A large export completes on production. 2026-11-19 12:05, release 2026.11.5, internal organisation, fin.manager: 12,400 rows ready in 44 s, file complete, no failure on the "Invoice exports" panel since 11:52. Confirmed on INC-204 by Priya Raghavan. Pass. (verified by Priya Raghavan, 2026-11-19, production)
- [x] Q.2 Verify AC-2 An export at the limit completes on staging. 2026-11-23, seeded 50,000-row filter: ready in 1 min 41 s, 50,000 rows, never shown as failed. Pass. (verified by Daniel Okafor, 2026-11-23, staging)
