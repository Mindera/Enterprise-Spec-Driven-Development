# Analytics follow-up · Ticket template

For projects that turn the analytics follow-up on (`analytics.follow_up: enabled` in
`espec/config.yaml`), and for any single feature that asks for it. After the feature definition
passes its readiness check, a ticket goes to the Analytics team, and the feature waits for the answer
before engineering picks it up. The rules:
[espec/rules/analytics.md, Analytics follow-up](../../template/espec/rules/analytics.md#analytics-follow-up).

The [analytics follow-up prompt](../prompts/analytics-follow-up.prompt.md) writes this ticket from
the feature definition. In a coding assistant, `/espec:feature-definition` prints it from the file named
under `analytics.template` (`espec/templates/analytics-ticket.md` unless the project wrote its own)
and creates it on a yes, on the board named under `analytics.board`. By hand, paste the block below
into a new ticket for the Analytics team: a Jira work item, a
GitHub issue or an Azure Boards work item, in the project named under `analytics.project` when one is
set. Link it to the feature's ticket.

```markdown
# Analytics: <feature title>

**Feature:** <ticket key or URL> · **Requested by:** <product owner> · **For:** <the Analytics team>

## What we need to learn
<!-- The success metrics (SM-n) and guardrail metrics (GM-n) of the feature definition, copied: measure, target or limit, when it is read, who reads it. -->

## What users will do
<!-- One line per use case: its UC-n, the actor and the outcome. -->

## What we ask
- What must be measured to read each SM-n and GM-n, when it is recorded and with which details.
- Where the numbers will be read, and from when: the Source of each metric.
- How the groups of the experiment are told apart in the numbers, when there is one.
- Whether a baseline is needed before release.

## Done when
The Analytics section of <ticket key> holds the answer and its status says Complete.
```

## In the feature definition

While the feature waits, its description carries this section after Success metrics, and its status
reads **Waiting for analytics**:

```markdown
## Analytics
**Analytics ticket:** ANA-45 · **Status:** Requested
```

When the Analytics team has answered, product copies the answer in and sets the status to Complete:

```markdown
## Analytics
**Analytics ticket:** ANA-45 · **Status:** Complete

| What is measured | Recorded when | With which details | Feeds |
|------------------|---------------|--------------------|-------|
| An export is requested | The user chooses Export CSV | Number of invoices, saved view or not, role | SM-1 |

Where the numbers are read: the "Invoices" product dashboard, from the release date. Baseline before
release: no.
```

What is measured is a what. The tool, the library and where the call sits stay on the analytics
ticket, where engineering reads them for the tech proposal.

## One ticket can say otherwise

| Status | Means | The feature |
|--------|-------|-------------|
| Requested | The analytics ticket is open | Waits. The readiness check does not return Ready |
| Complete | The section holds what to measure | Goes to the readiness check |
| Not needed | Nothing to measure, with who decided and why. No analytics ticket | Goes to the readiness check |
| In parallel | The analytics ticket stays open, with who decided and why | Goes to the readiness check now. The answer arrives later as an update to the description |

With the follow-up off for the project, a feature that carries the section follows the same table.

## Workflow

| Ticket system | While it waits |
|---------------|----------------|
| Jira | A status **Waiting for analytics** between Draft and Ready for tech proposal, or the column the project names under `tickets.columns.feature-definition.waiting_for_analytics`. The command or the Rovo agent that wrote the ticket moves it there. Link the analytics work item with "is blocked by" |
| GitHub Issues | The Status **Waiting for analytics** of the project in `tickets.board`, or without a project the label `Waiting for analytics`, on the feature's issue, and a link to the analytics issue in the Analytics section |
| Azure Boards | New, with the tag `Waiting for analytics` (the name under `tickets.columns` is a tag when it is not a State of the work item type), and a Predecessor link to the analytics work item |
