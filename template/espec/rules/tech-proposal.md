# espec rules: Tech proposals and tasks

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Tech proposal format (`tech-proposal.md`)

`tech-proposal.md` is the technical design: architecture, decisions, contracts. On its own, "design"
means this document. What people see and do is the **UI design** section of `feature.md`; there is no
separate `design.md` or `ui-design.md`.

```markdown
# Tech Proposal: <title>

**Feature:** [feature.md](feature.md) · **Ticket:** PROJ-123 · **Author:** <name> · **Status:** Draft | In review | Approved by <name>, YYYY-MM-DD

## Context
<!-- Opens with the technical assessment this builds on: date, outcome, where it is, what resolved each
     blocking finding. Then the current state of the code that this change touches. Observed, with
     file references. Not the why. -->

## Approach
<!-- The chosen solution in one or two paragraphs. -->

## Architecture
<!-- Components, responsibilities, data flow. A Mermaid diagram is welcome. -->

## APIs and contracts
<!-- Endpoints, events, messages, payloads, errors, versioning. -->

## Data model and migrations
<!-- Entities, fields, indexes, migrations, backfills, data retention. -->

## Technology decisions
### D-1: <decision>
- **Choice:** <what>
- **Why:** <reason>
- **Alternatives considered:** <what else and why not>
- **Supersedes:** <change-name, D-n: only when this replaces a decision in espec/decisions.md, with why>

## Forced technical notes review
<!-- One row per FT-n in feature.md. Omit the section when there are none. -->
| Note | Verdict | Reason |
|------|---------|--------|
| FT-1 | Accepted / Overridden | <why> |

## Traceability
<!-- Every UC, EC and AC must appear. Gaps are findings, not omissions. -->
| Product id | Spec requirement / scenario | Tasks |
|------------|-----------------------------|-------|
| UC-1, AC-1 | invoice-export › Export current filter › Successful export | 2.1, 2.2, 4.1 |

## Non-functional requirements
<!-- Security and privacy first: who may do what, which data and where it goes, what could be abused,
     or why there is no impact. Then performance targets, observability, accessibility, i18n,
     resilience. -->

## Rollout and migration
<!-- Starts from the Feature flag section of feature.md: the flag, its name, what shares it, who turns
     it on, and whether it is removed once it is on for everyone or stays for good, with the reason.
     Then backward compatibility, deployment order, rollback, data migration steps. -->

## Test strategy
<!-- For QA: how each scenario is verified, test levels, test data, environments, non-functional tests. -->

## Risks and trade-offs
- [<risk>] → <mitigation>

## Questions for Product
<!-- Anything that blocks or changes scope. Written so it can be pasted as a ticket comment. -->

## Open engineering questions
<!-- Unknowns that can safely be answered during implementation without changing specs or tasks. -->
```

Rules:

- Ground the Context section in the real code. Read before writing. Cite paths.
- Context opens by naming the technical assessment the proposal builds on: its date, its outcome and
  where it is (`inspections/YYYY-MM-DD-assess.md`, which the tech proposal files from the ticket
  comment when it is not there yet), or says that none was run and why. A bug needs none.
- What the assessment raised does not stop at the ticket. A blocking finding is named with what
  resolved it. Every dependency outside the repository appears where the proposal relies on it, as
  confirmed and by whom, or stays under **Risks and trade-offs** with its owner, and is a blocking
  Question for Product when scope depends on it. A spike's result is cited, or the spike is a task.
  The assumptions it left visible stay visible.
- Rollout and migration starts from the definition's **Feature flag** section. It names the flag
  (a `new` one gets its name here), what else is released behind it, and what turning it on
  releases. A proposal that differs from the definition's answer says why, as a Question for Product.
- Every row of the definition's **Analytics** section has a home: where it is recorded, a task and a
  check. An Analytics section still `In parallel` is named under Risks and trade-offs.
- Every `SM-n` and `GM-n` can be read on its date: its Source exists or a task produces it, a
  baseline marked "to measure before release" has a task that reads it before the flag turns on, and
  an Experiment's groups are named in Rollout and migration (how users are put into them and how each
  group shows in the numbers). A guardrail whose If breached says "turn the flag off" needs a flag
  that can be turned off without a release.
- Decisions list alternatives. "We always do it this way" is an alternative, not a reason.
- The traceability table is complete: every `UC-n`, `EC-n` and `AC-n` from `feature.md` appears.
  When something cannot be traced, say so in **Questions for Product**.
- Questions for Product go back to the ticket. The tech proposal is not approved while a blocking
  question is open.
- Approval holds for the proposal as approved. Any later change to `tech-proposal.md`, the delta
  specs or `tasks.md` that alters a decision, scope or observable behaviour sets the status line back
  to **In review**, during the proposal or the implementation, and the reviewer approves again.
  Wording fixes and checked tasks do not.
- The Approved line names who approved and when: `**Status:** Approved by <name>, YYYY-MM-DD`. The
  approver writes it, or the author copies it from the approving review, with the reviewer's name.
  An assistant never writes it on its own. `espec validate` warns about an Approved line that names
  nobody.

## Tasks format (`tasks.md`)

```markdown
# Tasks

## 1. <Group>
- [ ] 1.1 <task> and verify <how>
- [ ] 1.2 <task> and verify <how>

## 2. <Group>
- [ ] 2.1 <task> (covers AC-1, AC-2) and verify <test name or command>
```

Rules:

- Every tracked task is a checkbox: `- [ ] N.M description`. A box holding `x` or `X` is done.
  Any other marker is not done. A line without a checkbox is not tracked.
- Each task says how it is verified: a test, a command, an observable behaviour or a delivered artifact.
- Each group lands its own tests and documentation. Never collect all testing into a final group.
- Tasks reference the product ids they satisfy (`AC-n`, `EC-n`) so QA can trace them.
- A final `## QA verification` group lists the scenario checks QA performs, one per acceptance
  criterion, plus exploratory and non-functional checks from the test strategy.
- A `Q.n` line is checked by whoever ran the check, and says so at its end:
  `(verified by <name>, YYYY-MM-DD, <environment>)`. The name is the person who ran it, or the person
  in whose session an assistant ran it because they asked for the QA verification. An assistant never
  checks a `Q.n` line nobody asked it to verify, and never writes a name nobody gave. `espec validate`
  warns about a checked `Q.n` line that names nobody.
- Order by dependency. Keep tasks small enough to finish in one session.
