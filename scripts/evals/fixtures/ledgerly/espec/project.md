# Project context

## Product

Ledgerly is an invoicing product for finance teams of mid-sized companies. Finance controllers and
accountants list, filter and export invoices. This repository is the web client.

## Architecture in one paragraph

A React single-page application under `web/`, written in TypeScript. Screens live under
`web/src/<area>/`, one folder per area: the invoice list and its toolbar are in `web/src/invoices/`.
The client talks to the Ledgerly API over HTTPS and holds no business rules of its own.

## Stack and conventions

- TypeScript, React 18, i18next for every text the user reads. No text is written in a component.
- Texts live in `web/src/locales/<language>/<area>.json`. English, German, French and Portuguese
  ship together: a key added to one file is added to all four.
- Tests: Vitest and Testing Library, next to the component, as `<Component>.test.tsx`.
- Run the tests with `npm test` in `web/`.

## Teams and ownership

- Billing team: `web/src/invoices/`. Reviewer of tech proposals: Priya Raghavan.
- QA: Daniel Okafor.

## Feature flags

LaunchDarkly, read through `useFlag(name)`. A text change needs no flag.

## Ticketing

Jira, project BILL. Nothing in this repository can reach Jira.

## AI use

Any coding assistant. No customer data in a prompt.

## Things engineers always get wrong here

- A plural is two keys, `<key>_one` and `<key>_other`, never a text built with `+`.
- Numbers are formatted by i18next with the language of the user, never by hand.
