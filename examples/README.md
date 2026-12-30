# Worked example: Export invoices as CSV

This folder shows one complete espec change for a fictional product, from the product ticket to the archived
spec. The product is **Ledgerly**, a B2B invoicing web app (Java and Spring backend, React frontend,
PostgreSQL, Jira project `BILL`). The feature is ticket **BILL-142, Export invoices as CSV**: finance users
export the invoices that match the current list filters.

Every file here is in the exact format the rules describe (`template/espec/AGENTS.md` and `template/espec/rules/`), so you can use it as a
reference for what each phase produces and how the pieces reference each other.

Three smaller changes to the same product follow it: [a bug report](#a-bug-report),
[a small change](#a-small-change) in the small lane and [an urgent fix](#an-urgent-fix) in the urgent lane.

## How to read it

Follow the phases in order.

1. **Phase 1, feature definition.**
   [`changes/bill-142-invoice-csv-export/feature.md`](changes/bill-142-invoice-csv-export/feature.md) is what
   the product manager and the designer produced with `/espec:feature-definition` and pasted into
   the Jira ticket. It says what and why, never how: use cases `UC-n`, edge cases `EC-n`, acceptance criteria
   `AC-n`, the designer's states and copy, constraints as outcomes. Its **Feature flag** section says the
   export ships behind a new flag, shared with nothing, and who turns it on; the designs existed, so no
   prototype was needed, and this project leaves the analytics follow-up off. Note the one place where
   product insisted on a how: it is quarantined under **Forced technical notes** as `FT-1` instead of
   leaking into the rest.
   [`.espec.yaml`](changes/bill-142-invoice-csv-export/.espec.yaml) links the folder to the ticket and tracks
   its status.

2. **Phase 1, technical assessment.**
   [`inspections/assess.md`](inspections/assess.md) is what a developer produced with `/espec:assess`
   before writing anything: for every acceptance criterion and constraint, what the code already did and
   where, the main spec the feature touches, four dependencies on other teams listed as unconfirmed with
   an owner to ask, the two ways to resolve `FT-1` with what product gains and gives up under each, one
   spike, and the outcome. It decides nothing; the tech proposal does. In a repository the tech
   proposal files this report in the change folder, as `inspections/2026-10-21-assess.md`; here it sits
   with the other reports.

3. **Phase 2, tech proposal.**
   [`tech-proposal.md`](changes/bill-142-invoice-csv-export/tech-proposal.md) is what engineering produced
   with `/espec:tech-proposal`: the assessment it builds on, with what resolved its blocking finding
   and who confirmed each dependency, the observed code context, the approach, a sequence diagram, the API and data
   model, three decisions with the alternatives that lost, and the review of `FT-1` (overridden, with the
   reason and how the underlying need is still met). The **Traceability** table is the heart of it: every
   `UC`, `EC` and `AC` maps to spec scenarios and task numbers.

4. **Phase 2, delta specs.**
   [`specs/invoice-export/spec.md`](changes/bill-142-invoice-csv-export/specs/invoice-export/spec.md) adds a
   new capability, so it carries a `## Purpose` and only `ADDED` requirements.
   [`specs/invoice-list/spec.md`](changes/bill-142-invoice-csv-export/specs/invoice-list/spec.md) changes an
   existing capability: it carries one `MODIFIED` requirement, the full block, and the base stamp
   `<!-- espec:base ... -->` that `espec stamp` wrote under its heading: the hash of the requirement as it
   stood in [`specs-before/invoice-list/spec.md`](specs-before/invoice-list/spec.md) when the proposal was
   written.

5. **Phase 2 and 3, tasks.**
   [`tasks.md`](changes/bill-142-invoice-csv-export/tasks.md) was written in the tech proposal and checked off
   during `/espec:implementation`. Each task names its verification and the `AC`/`EC` it satisfies, each group
   lands its own tests, and the final **QA verification** group holds one line per acceptance criterion with
   the result QA recorded.

6. **Phase 3, pull request description.**
   [`pull-request.md`](changes/bill-142-invoice-csv-export/pull-request.md) is what `/espec:implementation`
   wrote when the last task was checked: the pull request body. Read it without opening any code: the summary,
   the **Proposal versus implementation** table (most rows "As proposed", three small differences with their
   reasons), one row per acceptance criterion with the file to open first and the test that proves it, the
   review order, the verification results, the rollout as built, and the release note that archive reuses.

7. **Phase 3, acceptance.**
   [`acceptance-request.md`](acceptance-request.md) is the comment `/espec:implementation` printed for
   the ticket at the end: where to try the export and, one row per acceptance criterion, what product
   should see and the QA line that verified it, then what differs from the definition and what is not
   in the change. Product answered "Accepted" on the ticket, and the archive recorded who and when.

8. **Phase 4, archive.**
   [`specs/invoice-export/spec.md`](specs/invoice-export/spec.md) and
   [`specs/invoice-list/spec.md`](specs/invoice-list/spec.md) show the main specs under `espec/specs/` after
   `/espec:archive` folded the deltas in: the new capability created from the delta's purpose and added
   requirements, and the existing capability with its modified requirement replaced in place.
   [`decisions.md`](decisions.md) shows `espec/decisions.md` after the same archive: one row for each
   of the proposal's three decisions and one for the forced note it overrode. BILL-142 created its flag,
   `invoice-csv-export`, so the same archive creates a ticket for removing it and records the key as
   `flag_removal`.

9. **Phase 4, archive clean.**
   [`archive-clean/cleanup.md`](archive-clean/cleanup.md) is a sample report from `/espec:archive-clean` run
   later over four capabilities, showing a Keep, an Update with the corrected text, a Purge with evidence, the
   process health table, and the applied actions appended after confirmation.

## Inspections

[`inspections/feature-definition.md`](inspections/feature-definition.md),
[`inspections/assess.md`](inspections/assess.md) and
[`inspections/tech-proposal.md`](inspections/tech-proposal.md) are the reports of
`/espec:inspect-feature-definition`, `/espec:assess` and `/espec:inspect-tech-proposal` run over this
change, in that order. They show what a reviewer gets: the checklist and tables, the numbered findings
marked Blocking or Advisory, the verdict or outcome, and the comment to paste on the ticket.

All three reports are honest snapshots, taken before approval. The feature definition came back **Ready
for tech proposal** with six advisory findings, which product chose to leave as they were. The technical
assessment came back **Further discovery required** with one blocking finding: the forced note `FT-1`
asks for the nightly batch, which runs once at 02:00 UTC and cannot meet the 10-second outcome in AC-1.
Product chose the same day to let engineering override it as long as exports show on the same Ops
dashboard, which is the agreement the tech proposal's forced-note review records. The assessment also
listed four dependencies to confirm with other teams, one of them the Q4 2026 release train. The tech
proposal came back **Not yet** with two blocking findings: the list of exports only showed the last 24
hours, so the Expired state that the UI design and the spec promise could never appear, and the Q4 2026 code
freeze from the Constraints, which the assessment had flagged, still had no home in the proposal. The
`tech-proposal.md` in this folder is the version after both were fixed (a 48-hour list window, and a
Timing bullet under Rollout), which is why its status line says Approved. Its Technical assessment
section shows the freeze from the other side: the release manager had confirmed the slot, and Rollout
still carried no date. Each report still quotes the
text it inspected, so you can see what the command caught.

## A bug report

[`changes/bill-171-fix-jpy-amounts-in-export/feature.md`](changes/bill-171-fix-jpy-amounts-in-export/feature.md)
is a second, much smaller change at its first step: a **bug report**, written by support two weeks after
the export shipped. For a bug it takes the place of the feature definition: who is affected and how often,
expected versus actual behaviour, steps to reproduce from a known state, and acceptance criteria, with no
use cases, no edge cases and no UI design. Three things worth noticing:

- **What** names the main spec scenario the code breaks, `invoice-export › Export file contents › Amounts
  stay in the invoice currency`. The spec was right and the code was wrong, so the tech proposal will need
  no delta.
- It says nothing about the cause. Finding it is the tech proposal's first job, and the first task will
  reproduce the bug in a failing test.
- `AC-1` fails today. `AC-2` passes today and guards what the fix must not change. The open question has
  an owner, which is what lets the report be Ready.

Its [`.espec.yaml`](changes/bill-171-fix-jpy-amounts-in-export/.espec.yaml) says `kind: bug` and
`status: defined`. No assessment follows: `/espec:tech-proposal` picks it up from here. The CI smoke test
validates it as a bug, and checks that the same text fails as a feature definition.

## A small change

[`changes/bill-176-rename-export-button/`](changes/bill-176-rename-export-button/pull-request.md) is a
change in the **small lane**: three weeks after the export shipped, users read the number on the button
as exports waiting, so the label changes from "Export CSV (1,284)" to "Export 1,284 invoices as CSV". It
is shown as the one pull request looked when it merged. Rules:
[espec/rules/lanes.md, Lanes](../template/espec/rules/lanes.md#lanes).

- [`feature.md`](changes/bill-176-rename-export-button/feature.md) is the short definition: Human aimed summary,
  Why, What, Out of scope, three acceptance criteria and Open questions. No use cases, no edge cases, no UI design
  section. For a wording change, What holds the old text and the new one.
- [`tech-proposal.md`](changes/bill-176-rename-export-button/tech-proposal.md) has five sections. Context
  opens with the four conditions of the lane, each with the reason it holds, which is the first thing
  the reviewer checks. The security line sits in Approach.
- [`specs/invoice-list/spec.md`](changes/bill-176-rename-export-button/specs/invoice-list/spec.md) is a
  delta like any other. The main spec quotes the label, so a small change still changes the spec: one
  scenario rewritten, one added, the whole requirement carried and stamped.
- [`tasks.md`](changes/bill-176-rename-export-button/tasks.md) and
  [`pull-request.md`](changes/bill-176-rename-export-button/pull-request.md) are the usual ones, short.
  How to review tells the reviewer what approving means here: setting the status line of the proposal
  to Approved in the same pull request approves the definition, the plan and the code at once.

[`.espec.yaml`](changes/bill-176-rename-export-button/.espec.yaml) says `lane: small` and
`status: implemented`. The CI smoke test validates the folder against the specs in `examples/specs/`, and
checks that it fails while the status line still reads In review: that failure is the gate.

## An urgent fix

Two files show a change in the **urgent lane**, at its two moments. A release cut every large export
off after 30 seconds, and the person on call declared an emergency.

1. **The day of the fix.** [`urgent-fix-pull-request.md`](urgent-fix-pull-request.md) is the pull request
   that fixed production: the command that recorded the debt, the `.espec.yaml` it wrote, and the
   description from the urgent template, with who declared it, what was broken, what the fix does not
   fix and how to roll back. The change folder held nothing else that day.
2. **The paper, four days later.**
   [`changes/bill-180-fix-export-timeout/`](changes/bill-180-fix-export-timeout/tech-proposal.md) is the
   record `/espec:tech-proposal` wrote from the merged pull request, as approved and before archive.
   [`feature.md`](changes/bill-180-fix-export-timeout/feature.md) is a bug report with no cause in it.
   [`tech-proposal.md`](changes/bill-180-fix-export-timeout/tech-proposal.md) is the short proposal as a
   record: Context names the merged pull request and the root cause, Approach says what was changed and
   what is owed. [`tasks.md`](changes/bill-180-fix-export-timeout/tasks.md) has the fix checked, the two
   tests owed and written during the catch-up checked, and the proper fix open with where it continues.

Things worth noticing:

- There is no delta and no `pull-request.md`. The fix restored behaviour the main specs already
  describe, so [`.espec.yaml`](changes/bill-180-fix-export-timeout/.espec.yaml) says `skip_specs: true`
  and the Traceability table names the scenarios. The fix had already merged, so Context names it.
- Task 2.3 stays open on purpose. It names its destination, BILL-184, and who agreed. The archive asks
  about it, then records `archived_with_open_tasks` and `follow_ups: [BILL-184]`.
- The date in `catch_up_by` has passed, so `espec validate` fails this folder today, and says that the
  record is written and waits to be closed. That is the deadline doing its job: in the story the change
  was archived on 2026-11-24, two days early. The CI smoke test checks that failure, then moves the
  date ahead and validates the rest.

## Coverage reports

[`coverage/tech-proposal.md`](coverage/tech-proposal.md) and
[`coverage/implementation.md`](coverage/implementation.md) are the self-checks that `/espec:tech-proposal`
and `/espec:implementation` printed at the end of their runs over this change. The first says how much of
the feature definition the proposal covers: every `UC`, `EC` and `AC` with the scenario, tasks and `Q.n`
found on disk, every constraint, metric, UI design item and forced note with where the proposal addresses it,
a match figure and a short judgement. The second says how much of the proposal and the definition the
code delivers: every acceptance criterion with its file, the test that passed in the session and the QA
line, and every proposal item as proposed or differing with a reason.

The proposal report shown is from the re-run after the two fixes the inspection asked for, so it matches
the Approved `tech-proposal.md` in this folder. The first run's report had marked `EC-8` as Covered,
because the scenarios it named existed, while the inspection read what those scenarios promised and found
the Expired state could never appear. That is the difference between the two: a coverage report is a claim
the command makes about its own output, the inspection verifies it. The implementation report counts
tests that ran and QA lines that were checked, so its 100% is backed by `tasks.md` and the test output.

## Where in time the snapshot is taken

The change folder is shown **as it looks after implementation and before archive**: `.espec.yaml` says
`status: implemented` and every task in `tasks.md` is checked. In a real repository this folder would live at
`espec/changes/bill-142-invoice-csv-export/` and, once archived, at
`espec/changes/archive/2026-10-24-bill-142-invoice-csv-export/`.

`examples/specs/` shows `espec/specs/` **after archive**. The requirement blocks there are identical to the ones
in the delta files, without the base stamp; only the title and the section headings differ.
`examples/specs-before/` shows the `invoice-list` main spec **before the change**, the version the delta was
written and stamped against. The CI smoke test validates the change against both.

## Layout

```
examples/
├── README.md
├── changes/
│   ├── bill-142-invoice-csv-export/      # the change, implemented, not yet archived
│   │   ├── .espec.yaml
│   │   ├── feature.md                    # phase 1
│   │   ├── tech-proposal.md              # phase 2
│   │   ├── specs/
│   │   │   ├── invoice-export/spec.md    # delta: new capability
│   │   │   └── invoice-list/spec.md      # delta: one modified requirement of an existing capability
│   │   ├── tasks.md                      # phase 2, tracked through phase 3
│   │   └── pull-request.md               # phase 3: the PR body, proposal versus implementation
│   ├── bill-171-fix-jpy-amounts-in-export/ # a bug, reported and ready for its tech proposal
│   │   ├── .espec.yaml                   # kind: bug
│   │   └── feature.md                    # the bug report
│   ├── bill-176-rename-export-button/    # small lane: one pull request, as merged
│   │   ├── .espec.yaml                   # lane: small
│   │   ├── feature.md                    # the short definition
│   │   ├── tech-proposal.md              # the short proposal, with the four conditions
│   │   ├── specs/invoice-list/spec.md    # delta: one modified requirement
│   │   ├── tasks.md
│   │   └── pull-request.md
│   └── bill-180-fix-export-timeout/      # urgent lane: the record written after the fix
│       ├── .espec.yaml                   # lane: urgent, declared_by, catch_up_by
│       ├── feature.md                    # the bug report, written after
│       ├── tech-proposal.md              # the short proposal as a record: root cause, merged fix
│       └── tasks.md                      # what shipped checked, what is owed open
├── specs/                                # espec/specs/ after /espec:archive
│   ├── invoice-export/spec.md
│   └── invoice-list/spec.md
├── specs-before/                         # espec/specs/ before the change
│   └── invoice-list/spec.md
├── inspections/
│   ├── feature-definition.md             # /espec:inspect-feature-definition report
│   ├── assess.md                         # /espec:assess report
│   └── tech-proposal.md                  # /espec:inspect-tech-proposal report
├── coverage/
│   ├── tech-proposal.md                  # coverage report printed by /espec:tech-proposal
│   └── implementation.md                 # coverage report printed by /espec:implementation
├── acceptance-request.md                 # the ticket comment product answers before archive
├── urgent-fix-pull-request.md            # urgent lane: the pull request that fixed production
├── decisions.md                          # espec/decisions.md after /espec:archive
└── archive-clean/
    └── cleanup.md                        # sample /espec:archive-clean report
```

## Things worth noticing

- Ids are the glue. `AC-5` in `feature.md` is the row `EC-2, AC-5` in the traceability table, the scenarios
  `Export size limit › Filter exceeds the limit` and `Filter at the limit` in the spec, tasks `2.1`, `3.1` and
  `4.3`, and the line `Q.5` in QA verification.
- The feature definition contains no endpoint, table, job or library. The tech proposal contains all of them.
- The MODIFIED block in the `invoice-list` delta is the whole requirement, including the scenarios that did not
  change. That is what lets the archive step replace it safely. Its base stamp is what would stop the archive
  if another change had edited `List actions` in the meantime.
- The pull request description is where proposal meets reality. Every difference from the tech proposal is
  on one table with its reason, so reviewers do not have to diff the code against the design in their heads.
- Product's forced note was not ignored and not silently followed. It was reviewed, overridden with a reason,
  and the need behind it was met another way.
