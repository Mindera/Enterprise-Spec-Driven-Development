# espec rules: Feature definitions

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Feature definition format (`feature.md`)

The same document lives in the ticket description and in `changes/<change-name>/feature.md`.
`feature.md` begins with an HTML comment marker, so tools and prompts can recognise it, and a header
line:

```markdown
<!-- espec:feature-definition v1 -->
# Feature: <title>

**Ticket:** PROJ-123 · **Product owner:** <name> · **UI design:** <name or none> · **Status:** Draft | Waiting for analytics | Ready for tech proposal

## Human aimed summary
<!-- Two or three short lines anyone can read in ten seconds: what we are building, for whom and why
     it matters. Plain words, no ids, no jargon, no how. Written last, from the sections below. -->

## Why
<!-- The problem or opportunity, who has it, what happens if we do nothing. 3 to 6 sentences. -->

## What
<!-- The change in plain words, from the user's point of view. No solution. -->

## Users and personas
<!-- Who is affected, and how their day changes. -->

## Use cases
### UC-1: <name>
- **Actor:** <who>
- **Trigger:** <what starts it>
- **Preconditions:** <what must be true>
- **Main flow:**
  1. <step>
  2. <step>
- **Outcome:** <what is true at the end>
- **Alternative flows:** <optional>

## Edge cases
### EC-1: <name>
- **Situation:** <the unusual condition>
- **Expected behaviour:** <what the user sees or gets, and how they recover>

**Checked, not applicable:** <item of the edge case sweep> (<why>); <item> (<why>)

## Out of scope
<!-- Explicit list. "Nothing" is not an answer; state at least what nearby work is excluded. -->

## Acceptance criteria
### AC-1: <name> (covers UC-1)
- **GIVEN** <state>
- **WHEN** <action>
- **THEN** <observable result>

## UI design
<!-- Filled by the Designer: flows, screens and states (empty, loading, error, success), content and tone,
     accessibility needs, links to design files. Still what, not how. The design step of
     /espec:feature-definition (alone: /espec:design-context) fills it from Figma frame links: screens
     and states mapped to UC-n and EC-n, interactions, copy verbatim, accessibility. The tech proposal
     may read the linked frames for components and tokens. With screens and no designs yet, it opens
     with the prototype line and describes the screens as validated (see Prototype). -->

## Constraints
<!-- Business, legal, compliance, brand, timing, markets, devices. Outcomes, not mechanisms. -->

## Feature flag
<!-- Always answered: is this feature, or the epic it belongs to, released behind a feature flag?
     With "No", the first line and its reason are the whole section. -->
- **Required:** Yes | No, <why>
- **Flag:** <its name when it exists, "the flag of PROJ-120", or "new">
- **Shared with:** <the epic or the tickets released behind the same flag, or "nothing">
- **While it is off:** <what users see>
- **Turned on:** <by whom, and when or on what condition>

## Success metrics
<!-- How we will know it worked, written so an automation can read it after release (see Measuring
     success). One SM-n per number that says it worked, one GM-n per number that must not get worse. -->
**Objective:** <the business outcome this feature moves> · **KPI:** <the team or company KPI it feeds>

### ROI
- **Value:** <what the business gains, per month or per year, and the SM-n that shows it>
- **Cost:** <what it costs to build and run, as far as product knows; or "after the assessment">
- **Payback:** <when the value covers the cost, or "not estimated", and why>

### SM-1: <name>
- **Role:** Primary | Secondary
- **Measure:** <what is counted, over whom: for a rate, the numerator and the denominator>
- **Source:** <the dashboard, report or analytics event the number is read from>
- **Baseline:** <today's value and when it was read | none, new behaviour | to measure before release>
- **Target:** <a comparison: >= 60%>
- **Read on:** <release + 60d | YYYY-MM-DD>
- **Owner:** <who reads it>

### GM-1: <name>
- **Measure:** <what is counted, over whom>
- **Source:** <where the number is read>
- **Baseline:** <today's value and when it was read>
- **Must stay:** <a comparison: <= 1.5s, or >= baseline - 1pt>
- **Watched:** <release to release + 30d | release to YYYY-MM-DD>
- **If breached:** <turn the flag off | roll back | stop the experiment | tell the owner>
- **Owner:** <who watches it>

### Experiment
- **Design:** A/B test | Staged rollout | Before and after | None, <why>
- **Unit:** <who is assigned to a group: user, organisation, account>
- **Groups:** <control 50%, treatment 50%>
- **Decides on:** <the primary SM-n>
- **Minimum effect:** <the smallest change worth detecting: +5pt>
- **Confidence:** <95%>
- **Runs:** <release to release + 28d, or until each group has 2,000 users>
- **Ship when:** <SM-1 meets its target and no GM-n is breached>

## Analytics
<!-- Only when the analytics follow-up applies (see Analytics follow-up). Rows once it is Complete;
     who decided and why for Not needed and In parallel. -->
**Analytics ticket:** <key or URL, or none> · **Status:** Requested | Complete | Not needed | In parallel

| What is measured | Recorded when | With which details | Feeds |
|------------------|---------------|--------------------|-------|
| <a user action or an outcome> | <the moment> | <what the numbers are split by> | <SM-n or GM-n> |

Where the numbers are read: <the dashboard or report, and from when>. Baseline before release: <yes, with what and by when, or no>.

## Open questions
<!-- Each with an owner. Empty is a valid state and must be stated as "None". -->

## Forced technical notes
<!-- Only present when product insisted on a how. Otherwise omit this section entirely. -->
> ⚠️ **Forced by product.** These notes describe *how*, which is outside the product boundary.
> Engineering reviews them in the tech proposal and may override them with a documented reason.
- **FT-1:** <the note>. _Reason given: <why product insisted>_
```

In the ticket:

- **GitHub Issues** keep HTML comments, so the issue body is the whole document, marker and header line
  included. An issue whose body starts with the marker is a feature definition.
- **Jira** stores descriptions in Atlassian Document Format, which drops HTML comments, and already
  holds the key, the reporter and the status in fields. The description starts at `# Feature:`, with
  no marker and no header line. A Jira issue is a feature definition when it has the issue type set in
  `tickets.jira.feature_issue_type` and its description has the `## Why`, `## What` and
  `## Acceptance criteria` headings.
- **Azure Boards** work items behave like Jira issues: the Description field drops HTML comments and
  the id, the creator and the state live in fields. The description starts at `# Feature:`, and a work
  item is a feature definition when it has the type set in
  `tickets.azure_devops.feature_work_item_type` and the same three headings. The whole definition
  stays in Description, acceptance criteria included, so tools read one field. `.espec.yaml` stores
  the ticket as `AB#<id>`, and the change name starts with the id: `4127-invoice-csv-export`.
- The import writes the marker and builds the header line from the ticket: the key, the reporter as
  product owner unless the description names another, the designer named in **UI design** (or `none`
  when it is marked not needed) and the status the readiness check gives. It asks for what it cannot
  find. Writing back to a Jira ticket leaves both lines out.
- Wherever espec compares the ticket and `feature.md`, or asks to keep them identical, it compares
  from `# Feature:` down. On Jira the marker and the header line belong to `feature.md` alone.
  What a ticket system changes on the way in and out is not a difference: a paragraph on one line or
  wrapped over several, the marker of a list item, the padding of a table, blank lines, comments, a
  backslash before punctuation, an entity such as `&amp;`, a curly quote. A code block is compared
  as it stands, and the same lines in another order are a difference.
  `espec/bin/espec ticket-diff <change-name> <file>` makes that comparison: save the description as
  the tool returned it in a file outside the repository and run it. It prints `same`, or the lines
  only one side holds. When an import or a write leaves both the same, `--record` stores the hash of
  that text as `ticket_hash` in `.espec.yaml`, and a later run says which side changed since: the
  ticket, `feature.md` or both. Never judge the two by eye when the command can run.

Rules:

- Every feature definition, bug report and epic opens with a **Human aimed summary**, right under
  the title (and the header line, where there is one): two or three short lines that tell anyone
  passing by, a stakeholder, a reviewer, a new joiner, what we are building, for whom and why it
  matters. Plain words: no ids, no jargon and no how. It is written last, from the sections below it,
  and it says nothing they do not say. A small change keeps it to one line.
- Use `UC-n`, `EC-n`, `AC-n`, `FT-n`, `SM-n` and `GM-n` ids. They are referenced by the tech
  proposal, specs, tasks and the reading of the metrics after release.
- Every use case and every edge case must be covered by at least one acceptance criterion.
- Edge cases are mandatory, and they are looked for, not waited for: nobody lists them unprompted.
  The **edge case sweep** makes two passes, in product language:
  1. **Every step of every use case:** what the user sees while it is loading or slow, when it fails,
     when it times out or never finishes, when it is interrupted (they leave, close it, lose the
     connection, their session ends) and when it is repeated (a double submit, a retry, going back).
  2. **The list:** empty data and first use, limits and maximum sizes, two people at once,
     permissions and roles (and access that changes midway), offline or slow connection, partial
     failure, something it relies on is unavailable (another product, a provider, an email), data
     changed or deleted meanwhile, time zones and dates, languages and locales, currencies,
     duplicates, retries, undo.
  Every `EC-n` says what the user sees and how they recover when something went wrong: the message,
  what is kept, what they can do next. The sweep proposes the cases nobody mentioned, and product confirms or rejects each. What
  it rules out goes on the **Checked, not applicable** line under the edge cases, each with why, so a
  reader can tell a case left out from a case forgotten. If no edge case applies at all, write why.
- Out of scope is mandatory and explicit.
- The definition is **Ready for tech proposal** when the Human aimed summary, Why, What, at least one
  UC, edge cases, out of scope and acceptance criteria are present, every UC and EC maps to an AC, and open questions are either
  answered or explicitly accepted as deferred by product. Every step of every use case has its answer
  for loading or slow, failing, timing out, being interrupted and being repeated: an `EC-n`, an
  `AC-n`, a state under **UI design** or an entry on the **Checked, not applicable** line. A step
  with none is not ready. Four more things hold: the feature flag
  question is answered, a feature with screens and no designs has a validated prototype, the success
  metrics can be read by an automation (see **Measuring success**), and the analytics follow-up,
  where it applies, is not waiting.

## Feature flag

Whether a feature reaches users the moment it merges is a release decision. Product makes it with the
definition, not after the code is written.

- Every feature definition answers it under `## Feature flag`. **Required: Yes** when the feature
  must be merged before it may be seen: it ships in parts, it waits for other tickets of its epic,
  for a date, a market or an approval, or it needs a gradual rollout or a way to turn it off.
  **No**, with the reason, otherwise. "No" is an answer. A missing section is not.
- **Which flag.** A feature that belongs to an epic uses the epic's flag when the parts are released
  together. The section names the flag when it exists, or the ticket that introduces it, and says
  what else is released behind it. A flag nobody has yet is `new`: the tech proposal names it.
- The section says what users see while the flag is off, and who turns it on, when or on what
  condition. It never says how the flag is built: that is Rollout and migration in the tech proposal,
  which starts from this section.
- A flag is not behaviour. It stays out of use cases, acceptance criteria and specs (see **Merged,
  live and rolled back**).
- A flag is created to be removed. The change that creates one leaves a ticket behind for deleting
  it, written when the change is archived (see **Removing a feature flag**).
- `/espec:inspect-feature-definition` checks that the answer is there and complete. `/espec:assess`
  checks it against the code and the other changes: that a named flag exists, what else is behind
  it, and whether "new", "shared" or "not required" holds.
- A bug report and a small change carry the section only when they ship behind a flag.

## Prototype

A feature with screens is validated on something people can click before it moves on. When the
designs exist, that is the designs. When they do not, phase 1 builds a prototype.

- **When.** The feature has screens or flows and the definition links no design frames. A feature
  with no screens marks UI design "not needed" with the reason, and needs no prototype.
- **What.** One self-contained page that opens in a browser: a screen per step of each use case, the
  states the edge cases call for, invented data, and on each screen the `UC-n` or `EC-n` it serves.
  `/espec:feature-definition` writes it to `espec/changes/<change-name>/prototype/index.html`. The
  UI Design agent of the product pack prints the same page, to save and open.
- **Validation.** The product owner walks every use case in it with at least one person who will use
  or support the feature. What they find changes the definition first (a use case, an edge case, an
  acceptance criterion), then the prototype.
- **Record.** UI design opens with one line,
  `**Prototype:** <where it is> · **Validated by:** <name>, <date>, with <who tried it>`, followed by
  the screens and states as validated and what the validation changed. The page is attached to the
  ticket or linked from it.
- **Gate.** A definition whose prototype nobody validated is not Ready for tech proposal.
- A prototype shows flow and states, not the final look, and its code is never reused: it is neither
  a design nor an implementation. When the designs arrive, `/espec:design-context` replaces what the
  prototype described, and the prototype line stays as the record of the validation.

## Measuring success

The success metrics say how product will know the feature worked, what it is worth, and what must
not get worse while finding out. They are written so that a script can read them after release
without anyone rewording them: the definition is the contract the reading is built against.

- **Objective and KPI.** One line: the business outcome the feature moves, and the KPI it feeds.
- **ROI.** The value expected, per month or per year, with the `SM-n` that shows it; the cost as far
  as product knows it; and when the value covers the cost. An estimate is enough. "Not estimated"
  needs its reason.
- **`SM-n`, success metrics.** What is counted (Measure), where the number comes from (Source),
  today's value (Baseline), the value that means it worked (Target), when to read it (Read on) and who
  reads it (Owner). One is **Primary**: the one the experiment decides on and the ROI rests on.
- **`GM-n`, guardrail metrics.** What must not go down, or up, while the feature rolls out:
  conversion, revenue, speed, errors, support contacts, on the flows the feature touches. Each says
  the limit (Must stay), the window it is watched in (Watched) and what happens when it is crossed
  (If breached). A definition with none says so on one line, `**Guardrails:** none, <why>`.
- **Experiment.** How the effect is told apart from everything else that changes at the same time:
  an A/B test, a staged rollout, a before and after comparison, or none with the reason. An A/B test
  or a staged rollout needs **Feature flag: Required: Yes**: the flag carries the groups.

Measure, Source, the groups and the decision rule are what. The analytics tool, the query, the event
code and how users are put into groups are how: the Analytics section and the tech proposal. A Source
names a dashboard, a report or an analytics event the Analytics team already uses, never a table.

**The format**, so a script can read it:

- Each metric is a `### SM-n: <name>` or `### GM-n: <name>` heading under `## Success metrics`,
  followed by one `- **Key:** value` line per field, the keys spelled as in the template. ROI and
  Experiment are `### ROI` and `### Experiment` with lines of the same shape. The first line of the
  section holds `**Objective:**` and `**KPI:**`.
- A **Target** or a **Must stay** is a comparison: `>=`, `<=`, `>`, `<` or `=`, then a number with
  its unit (`60%`, `1.5s`, `5`, `120 EUR`) or `baseline`, plus or minus a number with its unit:
  `>= 60%`, `< 5`, `<= 1.5s`, `>= baseline - 1pt`. `pt` is percentage points.
- A date is `YYYY-MM-DD` or `release + <n>d` (`w` for weeks). A window is `<date> to <date>`.
  `release` is the day the change first reaches users outside the team: the first rollout step or the
  start of the experiment. `/espec:archive` records it in `.espec.yaml` as `released`.
- A **Baseline** starts with its number when there is one (`35 a month, read 2026-10-01`), or says
  `none, new behaviour` or `to measure before release`. The last one is owed by the Analytics section
  or the tech proposal, before the release.
- `espec/bin/espec metrics <change-name>` prints the section as JSON, with the ticket and the
  `released` and metrics fields of `.espec.yaml`, for an active or an archived change.
  `espec validate` checks the format.

**Reading them after release:**

1. `/espec:archive` records `released`, sets `metrics_review_due` to the latest Read on, and lists
   every `SM-n` and `GM-n` in the release note under "To check after release".
2. Each guardrail is watched from release to the end of its window. A breach goes to its owner at
   once, with its If breached line. Turning the flag off or rolling back is a person's decision.
3. On each Read on, the number is read from its Source and compared with its Target. With an
   experiment it is read per group: the result is the difference between the groups and its
   confidence, judged by Ship when.
4. The outcome is recorded once per change, as **Product acceptance and success metrics** says, one
   result per id: `SM-1 met (64%), SM-2 not met (9 a month), GM-1 held`.

An automation can do steps 2 to 4: a scheduled job that runs `espec metrics` on each archived change,
maps every Source to a query of its own, and posts the comment for the ticket. The mapping from
Source to query belongs to the job, not to the definition. What follows a metric that was not met
stays product's decision.

A bug report and a small change carry the section only when product asks for it.
