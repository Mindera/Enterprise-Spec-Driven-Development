# espec rules: The technical assessment

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Technical assessment report

```markdown
# Technical assessment · <title> (<ticket>)

**Source:** <ticket key, fetched YYYY-MM-DD | pasted text | espec/changes/<change-name>/feature.md> · **Repository:** <branch or commit read, YYYY-MM-DD> · **Outcome:** Ready for tech proposal | Further discovery required (<n> blocking, <m> advisory)

## What exists today
<!-- One row per AC-n, per item under Constraints and per row of Analytics. Evidence is a file path. "Nothing found" is a valid value. -->
| Id | Exists today | Missing or must change | Evidence |
|----|--------------|------------------------|----------|
| AC-1 | <what the code already does> | <what does not exist yet> | src/... |

## Capabilities touched
| Capability | Spec | Requirements | Touch |
|------------|------|--------------|-------|
| invoice-list | espec/specs/invoice-list/spec.md | List actions | Modified |

## Feature flag
<!-- The definition's answer, checked against the code and the other changes. One row. -->
| The definition says | In the code | Also behind it | Finding |
|---------------------|-------------|----------------|---------|
| Required: `invoice-csv-export`, new, shared with nothing | No flag of that name. Flags live in `FeatureFlagService.java` | Nothing | |

## Dependencies outside the repository
<!-- Services, contracts, infrastructure, dashboards, release slots, approvals this repository does not control. -->
| Dependency | Needed for | Status | Owner to ask |
|------------|------------|--------|--------------|
| <what> | AC-n, <constraint> | Unconfirmed | <team or person> |

## Alternatives for product
<!-- Each option and its consequence. No choice is made here. "None" when the definition leaves no room. -->
| Alternative | Instead of | What product gains | What product gives up |
|-------------|------------|--------------------|-----------------------|

## Criteria that cannot be met as written
<!-- Each with an outcome rephrasing product can accept, or the scope decision it needs. "None" when clean. -->
| Id | Why not | Outcome rephrasing |
|----|---------|--------------------|

## Spikes
<!-- Only questions that reading the code cannot answer. "None" is a valid value. -->
| Spike | Proves | Criteria waiting on it |
|-------|--------|------------------------|

## Findings
| # | Severity | Finding | Where | Suggested fix |
|---|----------|---------|-------|---------------|

## Comment for the ticket
<!-- Pasteable: the outcome, blocking findings as decisions for product or confirmations to obtain, advisory ones as assumptions that stay visible. -->
```

The outcome is **Ready for tech proposal** only with zero blocking findings. A criterion that cannot
be met as written and has no agreed rephrasing, a forced technical note that conflicts with an outcome
in the definition, and a spike a credible proposal cannot be written without are always blocking. An
unconfirmed dependency is blocking when scope depends on the answer and advisory when only the how
does; either way it stays listed with its owner until confirmed. A feature flag answer the code or
another change contradicts is blocking when it changes what is released, or when: a flag said to
exist that does not, a shared flag whose other work would be released too early or too late, a "not
required" on work that cannot merge without being seen. A definition with no answer is blocking, and
it goes back to the readiness check. The report makes no design decision and turns no alternative
into a requirement: the ticket description stays the agreed scope.
