# espec rules: The feature definition inspection

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Feature definition inspection

```markdown
# Inspection: feature definition · <title> (<ticket>)

**Source:** <ticket key, fetched YYYY-MM-DD | pasted text | espec/changes/<change-name>/feature.md> · **Verdict:** Ready for tech proposal | Draft (<n> blocking, <m> advisory)

## Readiness checklist
| Check | Result | Fix |
|-------|--------|-----|
| Human aimed summary is two or three plain lines: what we build, for whom and why | ✅ | |
| Why explains the problem and the cost of doing nothing | ✅ | |
| What is from the user's point of view, with no solution | ✅ | |
| At least one UC-n with actor, trigger, main flow and outcome | ✅ | |
| At least one EC-n, or a stated reason why none apply, a Checked, not applicable line, and no use case step without an answer for loading or slow, fails, times out or never finishes, interrupted and repeated | ✅ | |
| Out of scope is an explicit list | ✅ | |
| Every UC-n and EC-n is covered by an AC-n, and every AC-n says what it covers | ✅ | |
| UI design is filled from the designs or from a validated prototype, or marked "not needed" with a reason | ✅ | |
| Feature flag is answered: not required with a reason, or required with the flag and what it is shared with | ✅ | |
| Success metrics can be read by an automation: objective, ROI, one Primary SM-n, GM-n guardrails (or "none" with why), an experiment design, each metric in the format of Measuring success | ✅ | |
| Analytics is Complete, or "Not needed" or "In parallel" with a reason (only when the follow-up applies) | ✅ | |
| Open questions is "None" or every question has an owner | ✅ | |
| No how outside Forced technical notes | ✅ | |

## Product boundary
<!-- Every how found outside Forced technical notes: the quote, where it is, an outcome rephrasing. "None" when clean. -->

## Coverage
| Id | Covered by | Gap |
|----|------------|-----|
| UC-1 | AC-1, AC-2 | |

## Edge cases to consider
<!-- The edge case sweep: what it covered, each case it finds absent as a proposed EC-n, and each reason on the Checked, not applicable line that does not hold. "None" when complete. -->

## Testability
<!-- Acceptance criteria whose THEN is not observable or measurable, each with a rewrite. "None" when clean. -->

## Findings
| # | Severity | Finding | Where | Suggested fix |
|---|----------|---------|-------|---------------|

## Comment for the ticket
<!-- Pasteable: the verdict, blocking findings as questions for product, advisory ones as suggestions. -->
```

The verdict is **Ready for tech proposal** only with zero blocking findings. A ❌ in the checklist and
a how outside the forced notes are always blocking. So are a prototype nobody validated and an
Analytics section that is still Requested: the report says the definition is waiting, and for whom.
The Analytics row reads "Does not apply" when `analytics.follow_up` is not `enabled` and the
definition has no `## Analytics` section.

For a bug report the title reads `# Inspection: bug report · <title> (<ticket>)`, and the checklist
holds the bug readiness check from **Bug fixes** plus one row only the repository can answer:
"Expected behaviour is the intended behaviour", with the main spec scenario that describes it, "no
spec describes it" (advisory) or the spec or archived change that says otherwise (❌, blocking).
Coverage has one row per `AC-n` with the expected behaviour it proves and whether it fails today or
guards behaviour that must not change; a report in which no `AC-n` fails today has a gap. Edge cases
to consider reads "Not applicable: bug report".
