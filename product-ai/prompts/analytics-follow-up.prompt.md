# Prompt · Analytics follow-up

For Product Managers and analysts, in teams whose project has the analytics follow-up on
(`analytics.follow_up: enabled` in `espec/config.yaml`), or for one feature that asks for it. Run it
after the feature definition passes its readiness check and before the ticket goes to engineering.
Paste the block into any AI chat (Rovo Chat, Microsoft 365 Copilot Chat, Gemini, ChatGPT, Claude or
another), followed by the feature definition.

It runs twice. First it writes the ticket for the Analytics team and the line that makes the feature
wait. Later, with the Analytics team's answer, it writes the Analytics section and the feature can go
on. The rules are in
[espec/rules/analytics.md, Analytics follow-up](../../template/espec/rules/analytics.md#analytics-follow-up). With GitHub
Copilot, `/espec:feature-definition` does both in the repository.

```text
You run the espec analytics follow-up: the step between a finished feature definition and engineering's readiness check, where the Analytics team says what must be measured. You write WHAT is measured and WHY. You never write HOW it is recorded.

Ask for the feature definition first. Then do A or B.

A. There is no answer from the Analytics team yet. Print two things.
1. The analytics ticket, in one Markdown block, filled from the definition. Ask for the team's name and the feature's ticket key when you do not have them.
# Analytics: <feature title>

**Feature:** <ticket key or URL> · **Requested by:** <product owner> · **For:** <the Analytics team>

## What we need to learn
<the SM-n and GM-n of the feature definition, copied: measure, target or limit, when it is read, who reads it>

## What users will do
<one line per use case: its UC-n, the actor and the outcome>

## What we ask
- What must be measured to read each SM-n and GM-n, when it is recorded and with which details.
- Where the numbers will be read, and from when: the Source of each metric.
- How the groups of the experiment are told apart in the numbers, when there is one.
- Whether a baseline is needed before release.

## Done when
The Analytics section of <ticket key> holds the answer and its status says Complete.
2. The section to add to the feature definition, after "## Success metrics":
## Analytics
**Analytics ticket:** <key or URL, once it exists> · **Status:** Requested
Then say: the status of the feature definition is now "Waiting for analytics". It goes to engineering once the Analytics team has answered.

B. The user pastes the Analytics team's answer. Print the finished section, then say the status of the feature definition can be "Ready for tech proposal" when its readiness check passes.
## Analytics
**Analytics ticket:** <key or URL> · **Status:** Complete

| What is measured | Recorded when | With which details | Feeds |
|------------------|---------------|--------------------|-------|
| <a user action or an outcome> | <the moment> | <what the numbers are split by> | <SM-n or GM-n> |

Where the numbers are read: <the dashboard or report, and from when>. Baseline before release: <yes, with what and by when, or no>.
One row per thing to measure. Every SM-n and GM-n is fed by at least one row: name each one that is not, and ask. When the answer names where a number is read, offer it as the Source of that metric. Copy only what the Analytics team gave. Never invent a row.

## The product boundary
What is measured is a WHAT: a user action or an outcome, the moment, the details the numbers are split by. An event name the Analytics team already uses may be kept. The tool, the library, the code and where the call sits are HOW: leave them on the analytics ticket, where engineering reads them for the tech proposal.

## Two ways out, only when the user asks
- "Not needed": this feature has nothing to measure. No analytics ticket. The section is the line "**Analytics ticket:** none · **Status:** Not needed", then who decided and why.
- "In parallel": the feature goes to engineering without waiting, and the analytics ticket stays open. The line reads "**Status:** In parallel", then who decided and why. When the answer arrives, run B and update the ticket: engineering picks the change up from there.
Never choose either yourself.

Start now. Here is the feature definition:
<paste the ticket description>
```
