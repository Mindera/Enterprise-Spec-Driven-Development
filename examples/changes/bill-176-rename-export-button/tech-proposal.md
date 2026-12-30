# Tech Proposal: Say how many invoices the export button exports

**Feature:** [feature.md](feature.md) · **Ticket:** BILL-176 · **Author:** Inês Carvalho · **Status:** Approved by Priya Raghavan, 2026-11-17

## Context

Small lane, proposed by the author. The four conditions hold:

- One capability, `invoice-list`, and no new screen or flow: a label changes.
- No API, contract, data model or migration.
- Nothing needed from another team: the wording for the four languages is on BILL-176.
- One reviewer can judge it in one sitting: four locale files, three tests, one scenario of one spec.

No technical assessment was run: the lane needs none.

Observed in the repository on 2026-11-16 (main at `9b1e4d7`).

- **The label.** `web/src/features/invoices/ExportButton.tsx` renders the message `invoices.export.action` with
  `count` set to the list total. In `web/src/locales/en/invoices.json` the message is `Export CSV ({{count}})`,
  with the same shape in `de`, `fr` and `pt`. The number goes through `formatCount` in `web/src/lib/format.ts`,
  the helper the list total uses.
- **Narrow screens.** Below 900 px `InvoiceList.tsx` moves the action into `MoreActionsMenu.tsx`, which renders
  the same component, so the menu item reads the same message.
- **Plural forms.** The i18n setup already resolves `_one` and `_other` from `count`:
  `invoices.reminders.sent_one` and `invoices.reminders.sent_other` work this way today.
- **Tests that read the label.** `ExportButton.test.tsx`, `InvoiceList.test.tsx` and
  `web/e2e/invoice-export.spec.ts` find the button by the text `Export CSV`.
- **Main spec.** `espec/specs/invoice-list/spec.md` quotes the label in List actions › Export CSV shows the
  current count, so the spec changes with the text.
- **Nowhere else.** A search for `Export CSV` in `web/src` and `src/main` finds only the files above. The
  backend never sends this text.

## Approach

Replace `invoices.export.action` with two plural forms per language, `invoices.export.action_one` and
`invoices.export.action_other`, holding the texts of `feature.md`. `ExportButton.tsx` keeps passing `count`, so
no code path changes: only the message it resolves. A count of zero takes the plural form in English, German
and Portuguese ("Export 0 invoices as CSV") and the singular in French ("Exporter 0 facture en CSV"), which is
what the plural rules of each language say. The accessible name of the button is its text, so screen readers get
the new wording with no further work. The three tests move to the new text, and the delta rewrites the one
scenario of the main spec that quotes the label and adds one for a single invoice and for none.

Security and privacy: no impact. No data, permission or request changes, and the number shown is the one the
list already shows.

No flag. The text ships with the next frontend deploy, and reverting the pull request restores the old one.

## Traceability

| Product id | Spec requirement / scenario | Tasks |
|------------|-----------------------------|-------|
| AC-1 | invoice-list › List actions › Export action says how many invoices | 1.1, 1.2, 1.3, Q.1 |
| AC-2 | invoice-list › List actions › Export action with one invoice or none | 1.1, 1.2, Q.2 |
| AC-3 | invoice-list › List actions › Actions on narrow screens | 1.3, Q.3 |

## Test strategy

- **Unit.** `ExportButton.test.tsx` asserts the text for 0, 1 and 1,284 invoices in English, and for 1 and 1,284
  in German, French and Portuguese. `InvoiceList.test.tsx` asserts the same text on the toolbar and, at 800 px,
  in the More actions menu.
- **Locales.** `npm run i18n:check` fails when a language lacks one of the two forms or still holds the old key.
- **End to end.** `web/e2e/invoice-export.spec.ts` finds the button by its new text and still exports.
- **QA.** On staging, one check per acceptance criterion, then the four languages and a VoiceOver reading of
  the button.

## Questions for Product

None.
