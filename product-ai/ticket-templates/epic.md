# Epic · Description template

Paste this into the description of an epic when you write one by hand: a Jira Epic, a GitHub parent
issue, an Azure Boards Epic or Feature. The espec Feature Definition agent produces the same
structure when you answer "an Epic" to its first question, then breaks the epic into tickets and
defines each one.

The description starts at `# Epic:` in every ticket system, with no marker line and no header line.
An epic is not a feature definition: it has no edge cases, acceptance criteria or UI design, because
each of its tickets gets its own. Engineering never imports it and it never gets a tech proposal:
its tickets do.

Tip: Jira admins can save this as a description template for the Epic issue type.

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
-

## Constraints

## Feature flag

## Success metrics

## Tickets
- <title>: <what a user can do once it ships> (delivers UC-1) · <key, or to create>

## Open questions
- None
```

What goes where:

- **Why**, **What**, **Out of scope**, **Constraints** and **Success metrics**: as in a
  [feature definition](jira-feature-definition.md), at the level of the whole outcome.
- **Use cases**: actor, trigger and outcome on one line. The flows belong to the tickets.
- **Feature flag**: one flag for the whole epic, or not required with the reason. Each ticket then
  names the same flag under **Shared with**.
- **Tickets**: one line per ticket of the breakdown. Each is a slice a user can see or use, every
  `UC-n` is delivered by at least one ticket, and no ticket goes outside the epic's What.
- **Forced technical notes**: add the section only when product insists on a how, as in a feature
  definition.

## Status and tickets

An epic reads **Ready for breakdown** when its readiness check passes, otherwise **Draft**. Neither
is a status of the espec board: the commands move the tickets of an epic, never the epic.

In the tracker the tickets are the children of the epic: work items under the Epic in Jira and Azure
Boards, sub-issues of the parent issue in GitHub. Each one is a feature definition of its own, from
the [Jira](jira-feature-definition.md) or [GitHub](github-issue-feature-definition.md) template. Its
feature flag is shared with the epic and its success metrics name the epic `SM-n` it moves.

Format and rules: [espec/rules/epics.md, Epics](../../template/espec/rules/epics.md#epics).
