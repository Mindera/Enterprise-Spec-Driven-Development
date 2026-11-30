# Say how many invoices the export button exports (BILL-176)

**Change:** `espec/changes/bill-176-rename-export-button/` · **Ticket:** BILL-176 · **Tech proposal:** [tech-proposal.md](tech-proposal.md) (Approved) · **Tasks:** 7/7

## Summary

Small lane: this pull request carries the change folder and the code, and one approval covers the definition,
the proposal and the diff. The export button on the invoice list now reads "Export 1,284 invoices as CSV" where
it read "Export CSV (1,284)", with a singular form for one invoice, in English, German, French and Portuguese.
The More actions menu on narrow screens shows the same text. Nothing else changes: the export, its file, its
other messages and the Exports indicator are as they were, and operators have nothing to do.

## Proposal versus implementation

| Item | Tech proposal | Implementation | Why it differs |
|------|---------------|----------------|----------------|
| Message forms | `invoices.export.action_one` and `invoices.export.action_other` in en, de, fr and pt, with the texts of `feature.md` | As proposed | |
| Zero | Plural form in English, German and Portuguese, singular in French | As proposed | |
| `ExportButton.tsx` | Unchanged: it keeps passing `count` | As proposed | |
| Rollout | No flag; ships with the next frontend deploy | As proposed | |

## Behaviour delivered

| AC | Scenario | Where it lives | Verified by |
|----|----------|----------------|-------------|
| AC-1 | invoice-list › List actions › Export action says how many invoices | `web/src/locales/en/invoices.json` (`invoices.export.action_other`), rendered by `web/src/features/invoices/ExportButton.tsx` | `ExportButton.test.tsx`, `web/e2e/invoice-export.spec.ts`, Q.1 |
| AC-2 | invoice-list › List actions › Export action with one invoice or none | `web/src/locales/en/invoices.json` (`invoices.export.action_one`) | `ExportButton.test.tsx`, Q.2 |
| AC-3 | invoice-list › List actions › Actions on narrow screens | `web/src/features/invoices/MoreActionsMenu.tsx`, which renders `ExportButton.tsx` | `InvoiceList.test.tsx` at 800 px, Q.3 |

## Deviations and deferred work

None. All three implementation tasks and the four QA verification tasks in `tasks.md` are checked, and nothing
was deferred.

## How to review

1. [feature.md](feature.md): the old text, the new text and the table for the four languages. It is the same
   text as the description of BILL-176.
2. [tech-proposal.md](tech-proposal.md), Context: the four conditions of the small lane. If one does not hold,
   set `lane: standard` in `.espec.yaml` instead of approving.
3. [specs/invoice-list/spec.md](specs/invoice-list/spec.md): the one requirement that changes, with one scenario
   rewritten and one added.
4. `web/src/locales/en/invoices.json`, then `de`, `fr` and `pt`: the two forms against the table.
5. `web/src/features/invoices/ExportButton.test.tsx`, `InvoiceList.test.tsx` and
   `web/e2e/invoice-export.spec.ts`: the new text, nothing else.

Approved by Priya Raghavan on 2026-11-17 in this pull request, by setting the status line of
`tech-proposal.md` to Approved. Until then `espec validate` failed the pull request, as it should.

## Verification

Automated, all green in CI on the final commit:

- `cd web && npm test`: 431 tests, 0 failures. 9 new in `ExportButton.test.tsx`, 2 changed in
  `InvoiceList.test.tsx`.
- `cd web && npm run i18n:check`: en, de, fr and pt complete, the old key gone from all four.
- `cd web && npx playwright test e2e/invoice-export.spec.ts`: 3 scenarios pass on Chromium and WebKit.
- `espec/bin/espec validate bill-176-rename-export-button`: passes once the status line reads Approved.

QA verification by Daniel Okafor on staging, 2026-11-17, all Pass. The observations are on the Q lines in
`tasks.md`.

| Q | AC | Environment | Result |
|---|----|-------------|--------|
| Q.1 | AC-1 | Chrome 131, fin.controller | "Export 1,284 invoices as CSV", number follows the filters |
| Q.2 | AC-2 | Chrome 131 | "Export 1 invoice as CSV"; "Export 0 invoices as CSV", still available |
| Q.3 | AC-3 | iPad Safari 18, portrait | Same text in More actions, one line, 44 px |
| Q.4 | Exploratory | Four languages, VoiceOver, 900 px | Texts as defined, read aloud as written, toolbar on one line |

## Security validation

Security validation skipped: not a mobile app, and `security.commands` in `config.yaml` lists no check.

## Rollout

- **Flag:** none. The text is not a behaviour worth staging.
- **Deploy:** frontend only, with the next regular deploy. No migration, no configuration, no backend change.
- **Backward compatibility:** nothing reads the label. The help centre article quotes the old text; support
  updates it on the day of the deploy (noted on BILL-176).
- **Rollback:** revert this pull request. The archive, if already done, is reverted with it.

## Release note

- **Shipped:** the export button on the invoice list says what it exports: "Export 1,284 invoices as CSV" where
  it read "Export CSV (1,284)", in all four languages, on the toolbar and in the More actions menu. Live for
  everyone with the frontend deploy of 2026-11-18.
- **Capabilities:** `invoice-list` modified (List actions: the text of the export action, and what it reads for
  one invoice and for none).
- **Deferred:** nothing.
