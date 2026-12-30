# Jira · Feature definition description template

Paste this into the description of the Story (or the issue type set in `espec/config.yaml`) when
you start a feature by hand. The espec Feature Definition agent produces the same structure.

The description starts at `# Feature:`. There is no marker line and no header line: Jira stores
descriptions in Atlassian Document Format, which drops HTML comments, and it already holds the key,
the reporter and the status in fields. Engineering's tools recognise a feature definition by the issue
type and the `## Why`, `## What` and `## Acceptance criteria` headings, so keep those headings as they
are. The import adds the marker and builds the header line in `feature.md` from the ticket.

Tip: Jira admins can save this as a description template for the issue type so every new Story
starts from it.

**Human aimed summary** comes first: two or three plain lines anyone can read in ten seconds, what
we are building, for whom and why it matters, with no ids or jargon.

**Feature flag** is always answered: with "No", keep the first line and its reason and delete the
others. A feature with screens and no designs gets a prototype, and **UI design** then opens with
`**Prototype:** <where it is> · **Validated by:** <name>, <date>, with <who tried it>`. When the
analytics follow-up applies, an **Analytics** section goes after Success metrics: see
[analytics-follow-up.md](analytics-follow-up.md).

**Success metrics** are read after release, by a person or by an automation, so keep their ids, their
`###` headings and their bold keys exactly as below. Add one `SM-n` per number that proves the feature
worked and one `GM-n` per number that must not get worse; with no guardrail, replace the `GM-1` block
with `**Guardrails:** none, <why>`. Targets and limits are comparisons (`>= 60%`, `<= 1.5s`,
`>= baseline - 1pt`) and dates are `YYYY-MM-DD` or `release + 60d`. The rules:
[espec/rules/feature-definition.md, Measuring success](../../template/espec/rules/feature-definition.md#measuring-success).

```markdown
# Feature: <title>

## Human aimed summary
<two or three plain lines: what we are building, for whom, and why it matters>

## Why

## What

## Users and personas

## Use cases
### UC-1: <name>
- **Actor:**
- **Trigger:**
- **Preconditions:**
- **Main flow:**
  1.
- **Outcome:**
- **Alternative flows:**

## Edge cases
### EC-1: <name>
- **Situation:**
- **Expected behaviour:**

**Checked, not applicable:** <item of the edge case sweep> (<why>)

## Out of scope
-

## Acceptance criteria
### AC-1: <name> (covers UC-1)
- **GIVEN**
- **WHEN**
- **THEN**

## UI design

## Constraints

## Feature flag
- **Required:** <Yes or No, and why>
- **Flag:** <its name, the ticket that introduces it, or new>
- **Shared with:** <the epic or the tickets released behind the same flag, or nothing>
- **While it is off:** <what users see>
- **Turned on:** <by whom, and when or on what condition>

## Success metrics
**Objective:** <business outcome> · **KPI:** <the KPI it feeds>

### ROI
- **Value:** <per month or year, and the SM-n that shows it>
- **Cost:** <to build and run, as far as product knows>
- **Payback:** <when, or not estimated and why>

### SM-1: <name>
- **Role:** Primary
- **Measure:** <what is counted, over whom>
- **Source:** <dashboard, report or analytics event>
- **Baseline:** <value and when it was read>
- **Target:** <comparison, such as >= 60%>
- **Read on:** <release + 60d or a date>
- **Owner:** <who reads it>

### GM-1: <name>
- **Measure:** <what must not get worse>
- **Source:** <dashboard, report or analytics event>
- **Baseline:** <value and when it was read>
- **Must stay:** <comparison, such as <= 1.5s>
- **Watched:** <release to release + 30d>
- **If breached:** <turn the flag off, roll back, stop the experiment or tell the owner>
- **Owner:** <who watches it>

### Experiment
- **Design:** <A/B test, Staged rollout, Before and after, or None and why>
- **Unit:** <user, organisation or account>
- **Groups:** <control 50%, treatment 50%>
- **Decides on:** SM-1
- **Minimum effect:** <the smallest change worth detecting>
- **Confidence:** 95%
- **Runs:** <release to release + 28d>
- **Ship when:** SM-1 meets its target and no GM-n is breached

## Open questions
- None
```

## Workflow in Jira

The espec commands move the ticket through these statuses on their own, through the Jira connection
of whoever runs them (`tickets.move` in `espec/config.yaml`, on by default), and the Rovo agent
moves a ticket it has written. "Who moves it" is whose step it is. A workflow that names its
statuses differently, or has fewer of them, keeps them: the project writes its own names under
`tickets.columns`, per command, and two rows of this table can share one column.

| Status | Meaning | Who moves it |
|--------|---------|--------------|
| Draft | Definition in progress | Product |
| Waiting for analytics | Only with the analytics follow-up: the definition is complete and the Analytics team's ticket is open | Product |
| Ready for tech proposal | Readiness check passed; engineering can investigate | Product |
| In technical assessment | A developer is assessing the ticket against the code (`/espec:assess`) | Engineering |
| Further discovery required | The assessment comment lists decisions, confirmations or spikes, each with an owner. Product answers and updates the description; engineering re-assesses | Engineering |
| Assessed, ready for tech proposal | The assessment outcome is Ready and the description holds the agreed scope | Engineering |
| Tech proposal in review | Engineering posted the tech proposal pull request and any Questions for Product as a comment | Engineering |
| In progress | Implementation started | Engineering |
| Ready for acceptance | Implementation is done and verified by QA. The acceptance request is a comment: where to try it and what to look for, criterion by criterion | Engineering |
| Accepted / Ready for release | The product owner has seen it work and replied "Accepted", or said which criterion is not as defined. Accepted work can be released | Product, by hand. `/espec:archive` moves it there only after recording who accepted |
| Done / Released | Archived: the work is merged and in the release. The release note is a comment, with who accepted, where it is live, the ticket that removes its feature flag and the success metrics to check after release | Engineering |

Every command needs a transition from where the ticket is to where it moves it. The simplest
workflow lets any status move to any other. In a stricter one, allow at least each row to move to
the next, Further discovery required and In technical assessment to move to each other, and
Ready for tech proposal and In progress to move back to the row before.

The feature definition and `espec/changes/<change-name>/feature.md` in the repository stay identical
from `# Feature:` down.
When product edits the ticket after engineering imported it, say so in a comment so the change can be
re-imported.
