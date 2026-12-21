<!-- espec:feature-definition v1 -->
# Feature: Say how many invoices the export button exports

**Ticket:** BILL-176 · **Product owner:** Mariana Costa · **UI design:** Tomasz Nowak · **Status:** Ready for tech proposal

## Human aimed summary

The export button will say in words how many invoices it exports, so finance users stop reading the number as
exports waiting and click it with confidence.

## Why

The export button on the invoice list reads "Export CSV (1,284)". Finance users read the number as exports that
are waiting, not as invoices about to be exported: the Exports indicator in the top bar shows a number in the
same style. Support answered nine tickets about it in the three weeks since the export shipped, and in the two
usability sessions of 2026-11-10 both finance controllers hesitated to click for that reason. If nothing
changes, the question keeps reaching support and some users keep avoiding the button.

## What

The label says in words what will be exported.

- Old text: `Export CSV (1,284)`
- New text: `Export 1,284 invoices as CSV`

The same text is used where the action sits in the More actions menu on narrow screens. The number is written
the way the list already writes its total in each language.

| Language | One invoice | More than one |
|----------|-------------|---------------|
| English | Export 1 invoice as CSV | Export 1,284 invoices as CSV |
| German | 1 Rechnung als CSV exportieren | 1.284 Rechnungen als CSV exportieren |
| French | Exporter 1 facture en CSV | Exporter 1 284 factures en CSV |
| Portuguese | Exportar 1 fatura em CSV | Exportar 1284 faturas em CSV |

When the filters match no invoice the action stays available, as it does today, and reads "Export 0 invoices as
CSV" in English.

## Out of scope

- What the export does: the file, its columns, its name, its limits.
- The Exports indicator in the top bar and the number it shows.
- Every other message of the export: preparing, ready, failed, expired.
- The position, the icon and the style of the button.

## Acceptance criteria

### AC-1: The label says how many invoices
- **GIVEN** the applied filters match 1,284 invoices
- **WHEN** the invoice list is shown
- **THEN** the export action reads "Export 1,284 invoices as CSV"
- **AND** the number follows the filters as they change

### AC-2: One invoice and none
- **GIVEN** the applied filters match exactly one invoice
- **WHEN** the invoice list is shown
- **THEN** the export action reads "Export 1 invoice as CSV"
- **AND** with filters that match no invoice it reads "Export 0 invoices as CSV" and stays available

### AC-3: Same text in the More actions menu
- **GIVEN** a screen narrower than 900 px
- **WHEN** the user opens More actions
- **THEN** the export item carries the same text as the button on a wide screen

## Open questions

None.
