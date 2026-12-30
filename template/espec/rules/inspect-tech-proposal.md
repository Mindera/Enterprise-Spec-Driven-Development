# espec rules: The tech proposal inspection

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Tech proposal inspection

```markdown
# Inspection: tech proposal · <title> (<ticket>)

**Change:** `espec/changes/<change-name>/` · **Proposal status:** Draft | In review | Approved · **Verdict:** Approve | Not yet (<n> blocking, <m> advisory)

## Ticket versus feature.md
<!-- "Identical (ticket fetched YYYY-MM-DD)", "Ticket not reachable, feature.md taken as is", or the differences section by section. An unresolved difference is blocking. -->

## Technical assessment
<!-- The assessment the proposal's Context names: date, outcome, where it was read. One row per blocking finding, dependency outside the repository, criterion that could not be met and spike. "None on record" and "Not readable" are advisory findings. A bug needs none. -->
| Item in the assessment | Then | In the proposal | Finding |
|------------------------|------|-----------------|---------|
| Dependency 4: a slot in the release train | Unconfirmed | Confirmed by the release manager (Context). Rollout and migration | |

## Traceability
| Id | Scenario | Tasks | QA line | Gap |
|----|----------|-------|---------|-----|
| UC-1 | invoice-export › Export current filter › Successful export | 2.1, 2.2 | Q.1 | |

## Forced technical notes
| Note | Verdict in proposal | Finding |
|------|---------------------|---------|

## Decisions
| Decision | Alternatives listed | Finding |
|----------|---------------------|---------|

## Constraints and non-functional requirements
<!-- Also one row for the Feature flag section and one per row of Analytics. -->
| Constraint or metric in feature.md | Addressed in | Finding |
|------------------------------------|--------------|---------|

## Specs
<!-- Every AC has a scenario; scenarios use four hashes and are testable; MODIFIED blocks are whole; existing capability paths are reused; new capabilities carry a Purpose. -->

## Test strategy
<!-- Every EC has a test at a named level; one Q.n per AC; non-functional checks present; test data and environments named. -->

## Open questions
<!-- Blocking questions for product still open; engineering questions that would change specs or tasks. -->

## Findings
| # | Severity | Finding | Where | Suggested fix |
|---|----------|---------|-------|---------------|

## Comment for the ticket
<!-- Pasteable: the verdict and the blocking findings as questions for product or engineering. -->
```

The verdict is **Approve** only with zero blocking findings. An untraced `UC-n`, `EC-n` or `AC-n`, an
`FT-n` without a verdict, an acceptance criterion without a scenario, an unresolved ticket difference,
an open blocking Question for Product, a constraint with no home, a blocking finding of the technical
assessment that nothing resolved and a dependency scope depends on that is still unconfirmed are
always blocking.
