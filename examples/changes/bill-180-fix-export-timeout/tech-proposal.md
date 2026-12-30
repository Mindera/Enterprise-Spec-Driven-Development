# Tech Proposal: Large exports fail since release 2026.11.4

**Feature:** [feature.md](feature.md) · **Ticket:** BILL-180 · **Author:** Kofi Mensah · **Status:** Approved by Inês Carvalho, 2026-11-24

## Context

Urgent lane: this is the record of a fix that already shipped, written on 2026-11-23. Priya Raghavan, the
engineering manager on call, declared the emergency on 2026-11-19 at 09:40 (incident INC-204). The fix merged
as pull request #618 (`a7d3e90`) at 11:36, reviewed by Inês Carvalho, and reached production as release
2026.11.5 at 11:52. No technical assessment was run: a bug needs none.

Root cause, observed in the diff of #618 and in the repository on 2026-11-23 (main at `e2b81c4`).

- **The upload lasts as long as the export.** `src/main/java/com/ledgerly/invoices/export/InvoiceExportWorker.java`
  streams the rows into `BlobStore.write`: one upload request that stays open until the last row is written
  (BILL-142, task 2.5).
- **The storage client got a response timeout.** Pull request #612, "Upgrade the HTTP client to 5.4.1", shipped
  in release 2026.11.4. It moved `BlobStore` from a client of its own to the shared
  `src/main/java/com/ledgerly/http/HttpClientFactory.java`, whose response timeout is 30 seconds
  (`ledgerly.http.response-timeout`). That is right for API calls. An upload that is still sending rows has no
  response to give within that time.
- **The retries turned it into a failed export.** The upload fails after 30 seconds, `JobTypeRegistry` retries
  the `invoice-export` job twice with a 30-second backoff, and the third failure marks the export FAILED, about
  two and a half minutes after the request. `ledgerly_job_failures_total{type="invoice-export"}` rose from 18:10
  on 2026-11-18, and the alert in `ops/alerts/invoice-export.yaml` fired at 08:55 the next morning, when
  customers in Europe started exporting.
- **Why no test caught it.** `InvoiceExportWorkerIT` writes to an in-memory `BlobStore`, and the largest export
  in the suite takes under two seconds, so nothing exercised the timeouts of the real client. #612 travelled
  with the line `espec: no behaviour change`, which was true of its intent and not of its effect.

## Approach

What #618 changed, and nothing more:

- `src/main/java/com/ledgerly/storage/StorageConfig.java` builds `BlobStore` on a client of its own again, with
  a response timeout read from a new setting, `ledgerly.storage.response-timeout`.
- `src/main/resources/application.yaml` sets it to `5m`. The slowest export measured is 1 min 38 s for 50,000
  rows (BILL-142, task 5.3), so five minutes leaves room without waiting forever on a dead connection.

The fix restores the behaviour the main specs already describe, so no spec changes and the change carries no
delta (`skip_specs: true`).

It left three things owed, which are the open tasks of this record. A test that reproduces the failure (2.1)
and a test that keeps the storage client's timeout apart from the shared one (2.2) were written during the
catch-up. The proper fix is to upload the file in parts, so that no request lasts as long as the export and
the long timeout can go (2.3). That is a design change to the export, not part of an emergency: it continues
in BILL-184.

Security and privacy: no impact. Same bucket, same credentials, same access checks. Only the time the service
waits for the storage to answer changes.

Rolling back: reverting #618 brings the failure back. The way back from the fix is release 2026.11.3, which
predates #612.

## Traceability

| Product id | Spec requirement / scenario | Tasks |
|------------|-----------------------------|-------|
| AC-1 | invoice-export › Background export › Large export continues while the user works (main spec, unchanged) | 1.1, 2.1, Q.1 |
| AC-2 | invoice-export › Export size limit › Filter at the limit (main spec, unchanged) | 1.1, 2.1, 2.2, Q.2 |

## Test strategy

- **Reproduce.** `InvoiceExportWorkerIT#completesWhenTheUploadOutlastsTheSharedTimeout` runs the worker against
  the object storage container of the integration suite, with the shared timeout set to one second and a row
  source slowed down so that the export takes three. It fails on the 2026.11.4 tag with the timeout of the
  incident and passes on main.
- **Guard.** `StorageConfigTest#blobStoreUsesItsOwnResponseTimeout` fails when `BlobStore` is built on the
  shared client again, whatever the reason.
- **Production.** The 12,400-row export of the steps to reproduce, run on production right after the deploy
  and confirmed on INC-204 by the person who declared the emergency.
- **Staging.** A 50,000-row export, the size the incident made impossible.

## Questions for Product

None. Mariana Costa followed INC-204 and agreed on 2026-11-24 that the upload in parts is planned as BILL-184.
