# Urgent fix pull request · BILL-180

What the developer on call opened on 2026-11-19, two hours after the emergency was declared, from the template
`.github/PULL_REQUEST_TEMPLATE/espec-urgent-fix.md`. The fix ships first and the paper follows: the record
written four days later is in
[changes/bill-180-fix-export-timeout/](changes/bill-180-fix-export-timeout/tech-proposal.md). Rules:
[espec/rules/lanes.md, Lanes](../template/espec/rules/lanes.md#lanes).

The pull request carried the fix and one espec file, `espec/changes/bill-180-fix-export-timeout/.espec.yaml`,
as `espec new` wrote it. Nothing else existed in the change folder that day.

```bash
espec/bin/espec new bill-180-fix-export-timeout --kind bug --lane urgent --declared-by "Priya Raghavan" --ticket BILL-180
```

```yaml
ticket: BILL-180
title: Large exports fail since release 2026.11.4
kind: bug
lane: urgent
status: in-progress
created: 2026-11-19
declared_by: Priya Raghavan
catch_up_by: 2026-11-26
```

Its description:

```markdown
## Urgent

- **Declared by:** Priya Raghavan, engineering manager on call, 2026-11-19 09:40
- **Incident or ticket:** INC-204, BILL-180
- **Change folder:** `espec/changes/bill-180-fix-export-timeout/` (holds `.espec.yaml` with `lane: urgent`)
- **Paper due:** 2026-11-26

## What is broken

Since release 2026.11.4 (yesterday, 18:10) every invoice export that takes longer than about 30 seconds to
prepare is marked as failed after two retries. That is every export above roughly 9,000 invoices. 31 failed
exports from 12 organisations so far, six support tickets this morning, and the failure rate alert has been
firing since 08:55.

## What this changes

`BlobStore` gets its own HTTP client back, with a response timeout of five minutes
(`ledgerly.storage.response-timeout`). Since #612 it shared the API client, whose 30-second response timeout
cuts an upload that lasts as long as the export.

It does not add a test, and it does not change the single long upload that made a timeout fatal. Both are owed.

## How to roll back

Deploy release 2026.11.3. Reverting this pull request alone brings the failure back, because #612 stays in.

## Checklist

- [x] `.espec.yaml` is in this pull request, with `declared_by` and `catch_up_by`
- [x] Reviewed by someone other than the author before merge: Inês Carvalho
- [ ] A test reproduces the problem, or it is the first task of the catch-up: first task of the catch-up
- [x] Verified in production after the merge: 12:05, a 12,400-row export ready in 44 s, confirmed on INC-204
```

The numbers in the description are those known at 11:00. The bug report written afterwards has the final
count: 37 exports from 14 organisations.
