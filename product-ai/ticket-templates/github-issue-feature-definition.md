# GitHub Issues · Feature definition template

Repositories initialised with espec carry `.github/ISSUE_TEMPLATE/feature-definition.md`, so
"New issue → Feature definition" gives you this structure with the `feature-definition` label.
Paste the output of the espec Feature Definition agent over it, keeping the first line. Keep the ids,
headings and bold keys of **Success metrics** as they are: an automation reads them after release
([espec/rules/feature-definition.md, Measuring success](../../template/espec/rules/feature-definition.md#measuring-success)).

```markdown
<!-- espec:feature-definition v1 -->
# Feature: <title>

**Ticket:** this issue · **Product owner:** <name> · **UI design:** <name or none> · **Status:** Draft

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

## Workflow in GitHub

The espec commands make the status visible on their own (`tickets.move` in `espec/config.yaml`, on
by default): they set the Status of the project named in `tickets.board`, and without a project a
label with the name `tickets.columns` gives that status, replacing the label of the status before.
Done / Released also closes the issue.

- Product opens the issue from the template and sets the status line to **Ready for tech proposal**
  when the readiness check passes. **Feature flag** is always answered: with "No", the first line
  and its reason are the whole section. A feature with screens and no designs gets a prototype
  first, and **UI design** opens with who validated it and when.
- With the analytics follow-up, the status line reads **Waiting for analytics** while the Analytics
  team's issue is open, and the body carries an **Analytics** section: see
  [analytics-follow-up.md](analytics-follow-up.md).
- Engineering runs `/espec-inspect-feature-definition <issue URL>` first: it checks the definition
  against the readiness check and the product boundary, and its verdict, Ready for tech proposal or
  Draft, goes back as an issue comment.
- Engineering then runs `/espec-assess <issue URL>` and posts the technical assessment as an issue
  comment. When its outcome is **Further discovery required**, product decides on what it raises and
  updates the issue body, and engineering re-assesses. The command sets that status on the project,
  or without a project as the label `Further discovery required`.
- When the outcome is **Ready for tech proposal**, engineering runs `/espec-tech-proposal <issue URL>` in GitHub Copilot, which imports the issue body
  as `feature.md` and opens a pull request with the tech proposal. Questions for Product go back as
  an issue comment.
- When the repository uses the Copilot coding agent, assigning the issue to Copilot produces the tech
  proposal pull request first, not an implementation, because `.github/copilot-instructions.md` says so.
- When implementation is done and verified by QA, engineering posts the acceptance request as a
  comment: where to try it and what to look for, criterion by criterion. Product replies "Accepted",
  or says which criterion is not as defined. The command sets the status on the project, or
  without a project as the label `Ready for acceptance`.
- On archive, engineering posts the release note as a comment, with who accepted and the success
  metrics to check after release, and closes the issue.
