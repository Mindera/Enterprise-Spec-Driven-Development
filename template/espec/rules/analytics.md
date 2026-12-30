# espec rules: The analytics follow-up

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Analytics follow-up

`analytics.follow_up` in `config.yaml` puts a follow-up with the Analytics team between the feature
definition and the readiness check. `disabled`, or absent, changes nothing.

When it is `enabled`:

1. Once every other item of the readiness check passes, phase 1 adds `## Analytics` to the definition
   with **Status: Requested**, sets the definition's status line to **Waiting for analytics**, and
   prints the analytics ticket for the team named in `analytics.team`, written from the file in
   `analytics.template`. It creates that ticket only when a tool can and the person says yes: on
   the board in `analytics.board` (the project in `analytics.project`, as an
   `analytics.issue_type`), linked to the feature it blocks.
2. The Analytics team answers on its ticket: what must be measured to read each `SM-n` and `GM-n`,
   when it is recorded and with which details, where the numbers are read (the Source of each
   metric), and whether a baseline is needed before release.
3. Product copies the answer into `## Analytics`, one row per thing to measure, and sets it to
   **Complete**. The definition is checked again and becomes Ready for tech proposal.
4. `/espec:inspect-feature-definition` never returns Ready while Analytics is Requested.

The analytics ticket, as `espec/templates/analytics-ticket.md` holds it. A project that asks its
Analytics team something else points `analytics.template` at a file of its own; the header line and
**Done when** stay, so the answer finds its way back.

```markdown
# Analytics: <feature title>

**Feature:** PROJ-123 · **Requested by:** <product owner> · **For:** <the Analytics team>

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
The Analytics section of PROJ-123 holds the answer and its status says Complete.
```

A ticket can say otherwise, whatever the setting, and the ticket wins:

| Status in `## Analytics` | Means | The readiness check |
|--------------------------|-------|---------------------|
| `Requested` | The analytics ticket is open | Waits |
| `Complete` | The section holds what to measure | Goes on |
| `Not needed` | Nothing to measure, with the reason. No analytics ticket | Goes on |
| `In parallel` | The analytics ticket stays open and the definition goes on without it, with who decided and why | Goes on |

- With the setting `disabled`, a definition that carries `## Analytics` follows the same table. That
  is how one ticket asks for the follow-up.
- An answer that arrives after an `In parallel` is a change to the ticket: product updates the
  section, and engineering picks it up like any change to the description.
- What is measured is a what: a user action or an outcome, the moment, the details the numbers are
  split by. The tool, the library and where the call sits are hows.
- The tech proposal gives every row a home: a task and a check, like a constraint.
- A bug report and a small change have no follow-up unless the ticket asks for one.
