# Decisions

Technology decisions taken in tech proposals, recorded when a change is archived. One row per `D-n`
and per forced note the proposal overrode, newest first. The archived `tech-proposal.md` named under
Source holds the full reasoning. A row is never deleted: a decision that no longer holds is marked
Superseded, Reverted or Retired.

| Date | Decision | Chosen | Rejected, and why | Capabilities | Source | Status |
|------|----------|--------|-------------------|--------------|--------|--------|
| 2026-10-24 | How export files are downloaded | A 5-minute pre-signed URL on the EU bucket, after an ownership check on every call | Streaming through the API (a web thread per download in close week); a long-lived pre-signed URL (outlives the ownership check) | invoice-export | bill-142-invoice-csv-export, D-3 | Active |
| 2026-10-24 | How CSV files are written | Apache Commons CSV with our own formatting layer, UTF-8 with a byte order mark | A hand-rolled writer (re-implements RFC 4180 quoting); OpenCSV (a second CSV library); Jackson CSV (ties columns to a Java bean) | invoice-export | bill-142-invoice-csv-export, D-2 | Active |
| 2026-10-24 | Where invoice exports run | The existing PostgreSQL job queue, as a new job type | Synchronous streaming (blocks for minutes, dies with the tab); a new message broker (a new operational surface for one job type) | invoice-export | bill-142-invoice-csv-export, D-1 | Active |
| 2026-10-24 | Product asked for the nightly batch job to run exports | Overridden: exports run on the job queue and show on the same Ops dashboard | The nightly batch (runs once at 02:00 UTC, so it cannot meet the 10-second and 2-minute outcomes) | invoice-export | bill-142-invoice-csv-export, FT-1 | Active |
