# Tasks

## 1. Label

- [x] 1.1 Replace `invoices.export.action` with the plural forms `invoices.export.action_one` and `invoices.export.action_other` in `web/src/locales/en/invoices.json` and in `de`, `fr` and `pt`, with the texts of `feature.md` (covers AC-1, AC-2) and verify `cd web && npm run i18n:check`
- [x] 1.2 Assert the label for 0, 1 and 1,284 invoices in English, and for 1 and 1,284 in German, French and Portuguese (covers AC-1, AC-2) and verify `ExportButton.test.tsx`
- [x] 1.3 Move the tests that find the button by its text to the new label, on the toolbar and in the More actions menu at 800 px (covers AC-1, AC-3) and verify `InvoiceList.test.tsx` and `npx playwright test e2e/invoice-export.spec.ts`

## QA verification

- [x] Q.1 Verify AC-1 The label says how many invoices on staging. 2026-11-17, Chrome 131, fin.controller: "Export 1,284 invoices as CSV" with Status = Sent, Overdue and the Q3 dates; "Export 96 invoices as CSV" as soon as a customer filter was added, without a reload. Pass. (verified by Daniel Okafor, 2026-11-17, staging)
- [x] Q.2 Verify AC-2 One invoice and none on staging. 2026-11-17, Chrome 131: "Export 1 invoice as CSV" with a search for one invoice number; "Export 0 invoices as CSV" for a customer with no invoices, button enabled, headings-only file as before. Pass. (verified by Daniel Okafor, 2026-11-17, staging)
- [x] Q.3 Verify AC-3 Same text in the More actions menu on staging. 2026-11-17, iPad Safari 18 in portrait: the menu item reads "Export 1,284 invoices as CSV" on one line and is 44 px tall. Pass. (verified by Daniel Okafor, 2026-11-17, staging)
- [x] Q.4 Exploratory pass on staging. 2026-11-17: German, French and Portuguese read as in `feature.md` for 1 and 1,284 invoices; VoiceOver reads the button as its text; at 900 px the toolbar keeps the three actions on one line. Pass. (verified by Daniel Okafor, 2026-11-17, staging)
