<!-- espec:feature-definition v1 -->
# Bug: Large exports fail since release 2026.11.4

**Ticket:** BILL-180 · **Reported by:** Sofia Almeida · **Status:** Ready for tech proposal

## Human aimed summary

Since release 2026.11.4, every large invoice export failed, so the biggest customers could not take their
invoices out of Ledgerly at all. The fix lets large exports finish in the background again, as before.

## Why

Since release 2026.11.4 reached production on 2026-11-18 at 18:10, every invoice export that takes longer than
about half a minute to prepare fails. In practice that is every export of more than roughly 9,000 invoices, the
ones the larger customers run. 37 exports from 14 organisations failed before the fix reached production at
11:52 the next day, and support received six tickets that morning (SUP-2388 to SUP-2393). Those finance teams
could not take their invoices out of Ledgerly at all: there is no other way to get a file that size. It was
handled as an emergency (incident INC-204), and this report was written after the fix, as the urgent lane asks.

## What

**Expected.** A large export is prepared in the background and offered for download when it is ready. This is
what the main spec says: invoice-export › Background export › Large export continues while the user works. An
export of exactly 50,000 invoices proceeds: invoice-export › Export size limit › Filter at the limit.

**Actual.** The export is shown as being prepared, its row count climbs, falls back to zero twice, and after
about two and a half minutes the export is marked as failed with "We couldn't prepare your export. Nothing was
downloaded." Try again fails the same way. Exports that are ready in under half a minute are not affected.

## Steps to reproduce

1. On staging, release 2026.11.4, sign in as a finance manager of the internal organisation.
2. Open the invoice list and set Issue date = 2026-01-01 to 2026-09-30. The list shows 12,400 invoices.
3. Request an export and stay on the list.
4. Watch the export in the Exports indicator: the row count reaches about 9,000, returns to zero twice, and the
   export is marked as failed about two and a half minutes after the request.

It happens every time for an export of this size. An export of 2,000 invoices succeeds.

## Out of scope

- The 37 exports that failed during the incident. They are not run again automatically: support told the 14
  organisations on 2026-11-19 that they can request them again.
- How long a large export takes. The times in the main spec stay as they are.
- Every other screen and background job. None was affected.

## Acceptance criteria

### AC-1: A large export completes
- **GIVEN** the applied filters match 12,400 invoices
- **WHEN** the user requests an export
- **THEN** within 2 minutes the user is told the file is ready
- **AND** the file holds 12,400 rows

### AC-2: An export at the limit completes
- **GIVEN** the applied filters match exactly 50,000 invoices
- **WHEN** the user requests an export
- **THEN** the export finishes and the file holds 50,000 rows
- **AND** the export is at no point shown as failed

## Open questions

None.
