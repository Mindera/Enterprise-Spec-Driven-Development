# espec · Success metrics format

Knowledge file for the Microsoft 365 Copilot espec Feature Definition agent. Upload it under
Knowledge when you create the agent. The agent's instructions are full, so the format of the
Success metrics section lives here. The rules are the same as
[espec/rules/feature-definition.md, Measuring success](../../../template/espec/rules/feature-definition.md#measuring-success).

## Rules

A script reads the section after release. Keep the ids, the `###` headings and one
`- **Key:** value` line per key, in the order below.

- The first line holds `**Objective:**` (the business outcome) and `**KPI:**` (the KPI it feeds).
- `### ROI`: Value (per month or year, and the SM-n that shows it), Cost (to build and run, as far as
  known), Payback (when, or "not estimated" and why).
- `### SM-n: <name>`, one per number that proves it worked: Role (one Primary, the rest Secondary),
  Measure (what is counted, over whom), Source (dashboard, report or analytics event), Baseline
  (value and when read, "none, new behaviour" or "to measure before release"), Target, Read on,
  Owner.
- `### GM-n: <name>`, a guardrail, one per number that must not get worse (conversion, revenue,
  speed, errors, support contacts): Measure, Source, Baseline, Must stay, Watched, If breached (turn
  the flag off, roll back, stop the experiment or tell the owner), Owner. None: `**Guardrails:** none, <why>`.
- `### Experiment`: Design (A/B test, Staged rollout, Before and after, or None with why; the first
  two need a feature flag), Unit, Groups, Decides on (the Primary SM-n), Minimum effect, Confidence,
  Runs, Ship when.
- Target and Must stay are comparisons: `>= 60%`, `<= 1.5s`, `>= baseline - 1pt`.
- Dates are `YYYY-MM-DD` or `release + 60d`; a window is `release to release + 30d`.
- Ask for every number, never invent one. The analytics tool, queries and how users are put in
  groups are HOW.

## Example

```markdown
## Success metrics
**Objective:** Finance teams close the month without asking support for invoice extracts · **KPI:** Support contacts per 100 active organisations

### ROI
- **Value:** about 30 support requests a month saved (SM-2) and two enterprise renewals that named the export (EUR 410,000 a year)
- **Cost:** after the assessment
- **Payback:** within the first quarter, if the two renewals sign

### SM-1: Export adoption
- **Role:** Primary
- **Measure:** active finance users who export at least once, divided by all active finance users
- **Source:** the "Invoices" product dashboard, event invoice.export.created
- **Baseline:** none, new behaviour
- **Target:** >= 60%
- **Read on:** release + 60d
- **Owner:** Mariana Costa

### SM-2: Support requests for extracts
- **Role:** Secondary
- **Measure:** support tickets tagged "invoice extract" per month
- **Source:** the support "Billing" report
- **Baseline:** 35 a month, read 2026-10-01
- **Target:** < 5
- **Read on:** release + 90d
- **Owner:** Mariana Costa

### GM-1: Invoice list speed in close week
- **Measure:** time for the invoice list to load, 95th percentile, first five working days of the month
- **Source:** the "Invoices" performance dashboard
- **Baseline:** 1.2s, read 2026-10-03
- **Must stay:** <= 1.5s
- **Watched:** release to release + 60d
- **If breached:** turn the flag off
- **Owner:** Mariana Costa

### Experiment
- **Design:** Staged rollout
- **Unit:** organisation
- **Groups:** internal organisation, then three design partners, then everyone
- **Decides on:** SM-1
- **Minimum effect:** +10pt
- **Confidence:** 90%
- **Runs:** release to release + 14d
- **Ship when:** no GM-n is breached and the partners' exports run without errors
```
