# espec rules: Epics

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Epics

Product work starts with one question: **are we writing an Epic or a ticket?** A ticket is one
feature or one bug, defined as above. An Epic is a larger outcome that several tickets deliver.

- An Epic is interviewed at the level of the whole outcome. It has no edge cases, acceptance
  criteria or UI design: each of its tickets gets its own. It is not a change: nothing goes under
  `espec/changes/` for it, and it never goes to a tech proposal.
- Its readiness check: a Human aimed summary of two or three plain lines, Why with the cost of
  doing nothing, What from the user's point of view, at least one `UC-n` with actor, trigger and
  outcome, an explicit Out of scope, the feature flag answered (one flag for the epic, or not
  required with a reason), success metrics as for a feature, open questions owned, and no how outside Forced technical notes. It then reads **Ready for
  breakdown**, otherwise **Draft**.
- Once it is ready, it is broken into tickets. The assistant proposes the list: each ticket a slice
  a user can see or use, small enough to ship on its own or behind the epic's flag, every epic
  `UC-n` delivered by at least one ticket, nothing outside the epic's What. Product merges, splits,
  drops or adds, and the final list goes under `## Tickets`. Each confirmed ticket is then defined
  as a feature definition of its own, one at a time, starting from what the epic says as
  confirmations: its Feature flag is shared with the epic, and its success metrics name the epic
  `SM-n` it moves.
- In the tracker the Epic is an epic (Jira Epic, a GitHub parent issue, an Azure Boards Epic or
  Feature) and its tickets are its children. The board moves the tickets, not the epic.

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
