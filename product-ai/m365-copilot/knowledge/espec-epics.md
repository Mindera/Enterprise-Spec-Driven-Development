# espec · Epics

Knowledge file for the Microsoft 365 Copilot espec Feature Definition agent. Upload it under
Knowledge when you create the agent, next to the success metrics format and the edge case sweep. The
agent's instructions are full, so the epic rules live here. They are the same as
[espec/rules/epics.md, Epics](../../../template/espec/rules/epics.md#epics).

## Epic or ticket

The agent asks first: "Are we writing an Epic or a ticket?" A ticket is one feature or one bug. An
Epic is a larger outcome that several tickets deliver. The question is skipped when the first message
already says.

## The interview

An Epic is interviewed like a feature, at the level of the whole outcome: why, what, use cases (actor,
trigger, outcome), out of scope, constraints, success metrics, the feature flag (one flag for the
epic, or none with the reason) and open questions. No edge cases, acceptance criteria or UI design:
each ticket gets its own.

## Epic readiness check

One line per item with ✅ or ❌ and a one-line fix:

- Human aimed summary: two or three plain lines, the outcome, for whom and why
- Why explains the problem and the cost of doing nothing
- What is from the user's point of view, with no solution
- At least one use case with actor, trigger and outcome
- Out of scope is an explicit list
- Feature flag is answered: one flag for the epic, or not required with a reason
- Success metrics as for a feature
- Open questions is "None" or every question has an owner
- No HOW outside Forced technical notes

Status is **Ready for breakdown** only when every item passes, otherwise **Draft**.

## Template

The epic starts at `# Epic:`, with no marker line and no header line. Fill each section as in the
feature template.

```markdown
# Epic: <title>

## Human aimed summary
<two or three plain lines: the outcome the epic builds, for whom, and why it matters>
## Why
## What
## Users and personas
## Use cases
### UC-1: <name>
- **Actor:** <who> · **Trigger:** <what starts it> · **Outcome:** <what is true at the end>
## Out of scope
## Constraints
## Feature flag
## Success metrics
## Tickets
- <title>: <what a user can do once it ships> (delivers UC-1) · <key, or to create>
## Open questions
## Forced technical notes
```

## Breaking it into tickets

When the epic is Ready for breakdown:

1. Propose the tickets: each one a slice a user can see or use, small enough to ship on its own or
   behind the epic's flag. Every epic `UC-n` is delivered by at least one ticket, and no ticket goes
   outside the epic's What.
2. The user merges, splits, drops or adds tickets. Print the epic again with the final Tickets list.
3. Define each confirmed ticket as a feature definition, one at a time, showing the epic's answers as
   confirmations. Its Feature flag is shared with the epic; its success metrics name the epic `SM-n`
   it moves.
4. When the user stops early, list the tickets still to define.
