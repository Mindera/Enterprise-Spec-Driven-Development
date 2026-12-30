# espec conventions

This folder holds the product and technical specifications of this repository, in plain Markdown.
Read this file before creating, editing, archiving or cleaning anything under `espec/`.

## The idea

Product defines **what** and **why**. Engineering defines **how**. Code follows the specs.
Finished changes are folded into a living set of specs that describes the system as it is today.

Different roles may use different AI tools, so the hand-off between them is a **ticket** (Jira or
GitHub Issue) written in a fixed format that any AI assistant can read and any human can review.
espec is not tied to one assistant: every command is a plain Markdown prompt, and the project decides
which assistants may run them (**Allowed AI assistants**). Product starts in one of two ways: with the
product pack, as agents in Rovo or M365 Copilot or as prompts pasted into any other AI chat, or with
`/espec:feature-definition` in a coding assistant, in a local copy of the repository that Product
never commits. Both end with the definition on the ticket, and engineering starts from the ticket
either way.

## Phases and commands

| # | Phase | Command | Who | Tool | Produces |
|---|-------|---------|-----|------|----------|
| 1 | AI Assisted Feature Definition | `/espec:feature-definition` | Product Managers, Designers | The product pack in Rovo, M365 Copilot or any AI chat, or a coding assistant | A ticket holding `feature.md` |
| 2 | Tech Proposal | `/espec:tech-proposal` | Developers, QA | A coding assistant | `tech-proposal.md`, `specs/`, `tasks.md` |
| 3 | Implementation | `/espec:implementation` | Developers, QA | A coding assistant | Code and tests, tasks checked off, `pull-request.md` |
| 4 | Archive | `/espec:archive`, `/espec:archive-clean` | Developers | A coding assistant | Main specs updated, change archived |

A coding assistant is GitHub Copilot, Claude Code, Codex, Cursor, Gemini CLI or any other agent that
works in the repository, as long as `ai.allowed` in `config.yaml` allows it.

The root `AGENTS.md`, `CLAUDE.md` and `GEMINI.md` hold a short espec block that points here, so an
assistant that loads one of them on its own knows these rules outside a command too. `espec init` and
`espec update` keep that block current; the rest of each file belongs to the project.

A small change and an urgent fix take a shorter path through the same phases: see **Lanes**.

Three read-only commands sit between the phases. They write nothing: they print a report and a
comment for the ticket. The status of the ticket is the one thing they move (**Ticket status**).

| Command | Checks | Who | When |
|---------|--------|-----|------|
| `/espec:inspect-feature-definition` | A ticket, a pasted definition or `feature.md` against the feature definition rules, or against the bug report rules when it is a bug | Developers, QA, reviewers. Product runs the same checks through the review prompt in the product pack | Before a tech proposal starts |
| `/espec:assess` | The feature definition against the code, the tests and the main specs: what exists today, dependencies on other teams, alternatives for product, criteria that cannot be met as written, spikes | Developers, with Product, Design, QA and the owning teams answering what it raises | After the definition is Ready for tech proposal, before a tech proposal starts |
| `/espec:inspect-tech-proposal` | `tech-proposal.md`, `specs/` and `tasks.md` against `feature.md` and the live ticket | QA, Engineering Managers, Architects | Before a tech proposal is approved |

`/espec:review` starts the code review of an implemented change: it checks `pull-request.md` and
launches the DiffCompass tour of the pull request or branch. It writes nothing either.

In a coding assistant, `/espec:feature-definition` covers the definition and its design in one run. When
the feature links design frames, it reads them through a Figma MCP server, interviews Product or
Design on how the design behaves and which use cases and edge cases each screen serves, and writes the
**UI design** section of `feature.md`, adding only the edge cases and acceptance criteria Product
confirms. `/espec:design-context` is that design step on its own: for frames that arrive or change
after the definition, or after a ticket written in Rovo or M365 Copilot is imported. It writes nothing
else.

Three things are settled before a definition leaves phase 1: whether the feature is released behind a
feature flag, and which one (**Feature flag**); a validated prototype, when the feature has screens
and no designs yet (**Prototype**); and, where the project turns it on, the Analytics team's answer
(**Analytics follow-up**).

Every command that changes where the work stands also moves the ticket to its status on the board,
on its own (**Ticket status**). A project names its own columns, or turns the moves off, in
`config.yaml`.

`/espec:baseline` is for a codebase that is older than its specs: it writes the first main spec of
one capability from the code and its tests, with evidence, and only on confirmation (see **Baseline
rules**).

GitHub Copilot prompt files cannot contain `:` in their name, so in Copilot Chat the commands are typed
with a dash: `/espec-feature-definition`, `/espec-tech-proposal`, `/espec-implementation`,
`/espec-archive`, `/espec-archive-clean`, `/espec-inspect-feature-definition`, `/espec-assess`,
`/espec-inspect-tech-proposal`, `/espec-review`, `/espec-design-context`, `/espec-baseline`. The colon
form is the canonical name used in documentation.

GitHub Copilot CLI does not load prompt files. For it, and for Claude Code, every prompt file has a thin
command wrapper at `.claude/commands/espec-<name>.md`, typed the same way (`/espec-assess PROJ-123`).
The wrapper reads and follows the prompt file, so the prompt stays the single source of each command.
Wrappers run only when typed: the agent never loads one on its own.

Any other coding agent (Codex, Cursor, Gemini CLI, Windsurf) runs a command when asked to follow its
prompt file, with what would be typed after the command: `Follow
.github/prompts/espec-assess.prompt.md for PROJ-123`. The prompt file's links are relative to
`.github/prompts/`, so `../../espec/AGENTS.md` means `espec/AGENTS.md`. The command and its result are
the same in every assistant.

## Allowed AI assistants (`ai.allowed` in `config.yaml`)

The project decides which AI assistants may work on it. `ai.allowed` in `config.yaml` lists them.

- **Empty or absent:** any assistant the organisation approved, as `project.md` names them under AI
  use.
- **Listed:** only those. Before an `/espec:*` command reads a ticket, the code or a design, or writes
  anything, the assistant running it checks that it is on the list. When it is not, it says so in one
  line, names the assistants the project allows, and stops: no ticket read, no file written, no status
  moved, no usage line. The same holds for any edit under `espec/` made without a command.
- **Names.** In the repository: `github-copilot` (Copilot Chat in the IDE and the Copilot coding
  agent), `copilot-cli`, `claude-code`, `codex`, `cursor`, `gemini-cli`, `windsurf`. Outside it, for
  the product pack: `rovo`, `m365-copilot`, `gemini`, `chatgpt`, `claude`. Match the name of the
  product you are running in, not of the model behind it: Claude Code is `claude-code` whatever model
  it runs. When you cannot tell which product you are running in, say so and ask; never assume you are
  allowed.
- **The product pack.** Rovo, M365 Copilot and a pasted prompt run outside the repository and never
  read `config.yaml`. The list still binds them: Product uses only the assistants it names.
- The list is a project rule, not a security control. Access to the tools themselves is the
  organisation's to grant, and `espec/bin/espec doctor` prints the list so the team can see it.

## Directory layout

```
espec/
├── AGENTS.md                     # This file: conventions for humans and AI
├── LICENSE.md                    # The toolkit's licence, copied by init and update
├── .toolkit-version              # The toolkit version, written by init and update
├── project.md                    # Project context: stack, conventions, ticketing, teams
├── config.yaml                   # Ticket system, rules, archive settings
├── decisions.md                  # Technology decisions, one row each, written at archive
├── specs/                        # The system as it is today (one folder per capability)
│   └── <capability>/
│       └── spec.md
├── changes/                      # Work in flight (one folder per change)
│   ├── <change-name>/
│   │   ├── .espec.yaml           # Ticket link, kind, lane, status, owners
│   │   ├── feature.md            # Phase 1: what and why (imported from the ticket)
│   │   ├── prototype/            # Phase 1, only without designs: a page to validate the definition
│   │   ├── tech-proposal.md      # Phase 2: how
│   │   ├── specs/                # Phase 2: deltas against espec/specs/
│   │   │   └── <capability>/
│   │   │       └── spec.md
│   │   ├── tasks.md              # Phase 2 output, tracked in Phase 3
│   │   ├── inspections/          # The assessment the proposal builds on; other reports on request
│   │   └── pull-request.md       # Phase 3: PR description, proposal versus implementation
│   └── archive/                  # Finished changes and clean-up logs
│       ├── YYYY-MM-DD-<change-name>/
│       └── YYYY-MM-DD-archive-clean/
│           └── cleanup.md
├── templates/                    # Blank files the commands start from
└── bin/                          # espec validate, new, list, doctor, stamp, repos, version (copied by init, refreshed by update)
```

`<capability>` is a kebab-case name for a durable system behaviour (`invoice-export`, `user-auth`),
never the name of a change (`add-login-endpoint`). Nested paths are allowed (`billing/invoice-export`)
when the project already organises specs that way.

`<change-name>` is kebab-case, verb-first, and describes the change (`add-invoice-csv-export`).
When a ticket exists, the change name is the ticket key in lower case followed by a short slug
(`proj-123-invoice-csv-export`).

## The product boundary

A **feature definition** describes the problem, the people affected, the behaviour they need and the
boundaries of the work. It never prescribes the solution.

Treat the following as **how** and keep it out of a feature definition: APIs, endpoints, databases,
tables, schemas, queues, caches, cron jobs, microservices, libraries, frameworks, programming languages,
cloud services, infrastructure, architecture, design patterns, component names, CSS, file formats chosen
for internal reasons, performance mechanisms (as opposed to performance outcomes), and any sentence that
starts with "implement", "build it with", "store it in", "call the", or "use the".

Product may still state **outcomes** that constrain engineering: "the export must be available within
10 seconds", "data must stay in the EU", "must work on the mobile app". Those belong in the feature
definition under constraints.

Two release decisions are product's as well and have their own section: whether the feature is
released behind a feature flag, and which one (**Feature flag**), and what must be measured once it
is live (**Analytics follow-up**). Naming a flag or a measurement is not a how. Saying how either is
built is.

When an author insists on a **how**, the AI:

1. Says it looks like implementation detail and explains why it belongs in the tech proposal.
2. Offers to rephrase it as an outcome.
3. Asks once: "Are you sure you want to force this into the feature definition?"
4. On a clear yes, records it under `## Forced technical notes` with an `FT-n` id, the author's reason,
   and the ⚠️ marker, and keeps every other section free of it.

The tech proposal must review every `FT-n` and mark it **Accepted** or **Overridden** with a reason.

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
  answered or explicitly accepted as deferred by product. Four more things hold: the feature flag
  question is answered, a feature with screens and no designs has a validated prototype, the success
  metrics can be read by an automation (see **Measuring success**), and the analytics follow-up,
  where it applies, is not waiting.

### Feature flag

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

### Epics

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

### Prototype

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

### Analytics follow-up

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

### Measuring success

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

## Tech proposal format (`tech-proposal.md`)

`tech-proposal.md` is the technical design: architecture, decisions, contracts. On its own, "design"
means this document. What people see and do is the **UI design** section of `feature.md`; there is no
separate `design.md` or `ui-design.md`.

```markdown
# Tech Proposal: <title>

**Feature:** [feature.md](feature.md) · **Ticket:** PROJ-123 · **Author:** <name> · **Status:** Draft | In review | Approved

## Context
<!-- Opens with the technical assessment this builds on: date, outcome, where it is, what resolved each
     blocking finding. Then the current state of the code that this change touches. Observed, with
     file references. Not the why. -->

## Approach
<!-- The chosen solution in one or two paragraphs. -->

## Architecture
<!-- Components, responsibilities, data flow. A Mermaid diagram is welcome. -->

## APIs and contracts
<!-- Endpoints, events, messages, payloads, errors, versioning. -->

## Data model and migrations
<!-- Entities, fields, indexes, migrations, backfills, data retention. -->

## Technology decisions
### D-1: <decision>
- **Choice:** <what>
- **Why:** <reason>
- **Alternatives considered:** <what else and why not>
- **Supersedes:** <change-name, D-n: only when this replaces a decision in espec/decisions.md, with why>

## Forced technical notes review
<!-- One row per FT-n in feature.md. Omit the section when there are none. -->
| Note | Verdict | Reason |
|------|---------|--------|
| FT-1 | Accepted / Overridden | <why> |

## Traceability
<!-- Every UC, EC and AC must appear. Gaps are findings, not omissions. -->
| Product id | Spec requirement / scenario | Tasks |
|------------|-----------------------------|-------|
| UC-1, AC-1 | invoice-export › Export current filter › Successful export | 2.1, 2.2, 4.1 |

## Non-functional requirements
<!-- Security and privacy first: who may do what, which data and where it goes, what could be abused,
     or why there is no impact. Then performance targets, observability, accessibility, i18n,
     resilience. -->

## Rollout and migration
<!-- Starts from the Feature flag section of feature.md: the flag, its name, what shares it, who turns
     it on, and whether it is removed once it is on for everyone or stays for good, with the reason.
     Then backward compatibility, deployment order, rollback, data migration steps. -->

## Test strategy
<!-- For QA: how each scenario is verified, test levels, test data, environments, non-functional tests. -->

## Risks and trade-offs
- [<risk>] → <mitigation>

## Questions for Product
<!-- Anything that blocks or changes scope. Written so it can be pasted as a ticket comment. -->

## Open engineering questions
<!-- Unknowns that can safely be answered during implementation without changing specs or tasks. -->
```

Rules:

- Ground the Context section in the real code. Read before writing. Cite paths.
- Context opens by naming the technical assessment the proposal builds on: its date, its outcome and
  where it is (`inspections/YYYY-MM-DD-assess.md`, which the tech proposal files from the ticket
  comment when it is not there yet), or says that none was run and why. A bug needs none.
- What the assessment raised does not stop at the ticket. A blocking finding is named with what
  resolved it. Every dependency outside the repository appears where the proposal relies on it, as
  confirmed and by whom, or stays under **Risks and trade-offs** with its owner, and is a blocking
  Question for Product when scope depends on it. A spike's result is cited, or the spike is a task.
  The assumptions it left visible stay visible.
- Rollout and migration starts from the definition's **Feature flag** section. It names the flag
  (a `new` one gets its name here), what else is released behind it, and what turning it on
  releases. A proposal that differs from the definition's answer says why, as a Question for Product.
- Every row of the definition's **Analytics** section has a home: where it is recorded, a task and a
  check. An Analytics section still `In parallel` is named under Risks and trade-offs.
- Every `SM-n` and `GM-n` can be read on its date: its Source exists or a task produces it, a
  baseline marked "to measure before release" has a task that reads it before the flag turns on, and
  an Experiment's groups are named in Rollout and migration (how users are put into them and how each
  group shows in the numbers). A guardrail whose If breached says "turn the flag off" needs a flag
  that can be turned off without a release.
- Decisions list alternatives. "We always do it this way" is an alternative, not a reason.
- The traceability table is complete: every `UC-n`, `EC-n` and `AC-n` from `feature.md` appears.
  When something cannot be traced, say so in **Questions for Product**.
- Questions for Product go back to the ticket. The tech proposal is not approved while a blocking
  question is open.
- Approval holds for the proposal as approved. Any later change to `tech-proposal.md`, the delta
  specs or `tasks.md` that alters a decision, scope or observable behaviour sets the status line back
  to **In review**, during the proposal or the implementation, and the reviewer approves again.
  Wording fixes and checked tasks do not.

## Spec format (main specs in `espec/specs/`)

```markdown
# <Capability name> Specification

## Purpose
<!-- One or two sentences: what this capability is for. -->

## Requirements

### Requirement: <name>
The system SHALL <behaviour>.

#### Scenario: <name>
- **GIVEN** <optional initial state>
- **WHEN** <condition or action>
- **THEN** <observable outcome>
- **AND** <additional outcome>
```

Rules:

- Requirements use `### Requirement:` headings and SHALL or MUST. Avoid should and may.
- Scenarios use exactly four `#` characters: `#### Scenario:`. Three hashes or bullets are not parsed.
- Every requirement has at least one scenario. Scenarios are testable.
- Requirement names are unique within a spec and under 50 characters. They are the identifiers that
  deltas and the archive step match on.
- Specs describe observable behaviour, inputs, outputs, errors and constraints. Class names, libraries,
  endpoints chosen for internal reasons and execution details belong in the tech proposal.
- Specs describe the code on the main branch, not what a given user sees today. A rollout flag stays
  out of a requirement; a lasting condition such as a plan, a role or a market goes in. Where a
  change is live is recorded with the change (see **Merged, live and rolled back**).
- Keep a requirement's description (text between the heading and its first scenario) short. One
  behaviour per requirement; put examples and edge cases in scenarios.

## Delta spec format (in `changes/<change-name>/specs/`)

A delta states only what changes in a capability. It is applied to the main spec at archive time.

```markdown
# <capability> Delta Specification

## Purpose
<!-- New capabilities only. Delete this section when the main spec already exists. -->

## ADDED Requirements
### Requirement: <name>
...full requirement with scenarios...

## MODIFIED Requirements
### Requirement: <existing name>
<!-- espec:base <hash> -->
...the FULL updated requirement, every scenario included, not a diff...

## REMOVED Requirements
### Requirement: <existing name>
<!-- espec:base <hash> -->
**Reason:** <why>
**Migration:** <what replaces it, if anything>

## RENAMED Requirements
- FROM: `### Requirement: <old name>`
- TO: `### Requirement: <new name>`
```

Rules:

- Use one delta file per capability: `specs/<capability>/spec.md`. Use the exact existing path for a
  capability that already has a main spec.
- MODIFIED must carry the whole requirement block. Partial content loses detail at archive time.
  If you only add new concerns to an existing capability, use ADDED instead.
- REMOVED needs a reason and a migration note.
- Every MODIFIED and REMOVED requirement carries a **base stamp**, `<!-- espec:base <hash> -->`, right
  under its heading: the hash of the main spec requirement it was written against. Never write it by
  hand: `espec/bin/espec stamp <change-name>` writes it. `espec validate` fails when the requirement
  has changed in the main spec since, which is how two changes editing the same requirement are kept
  from overwriting each other. Then re-read the main spec, merge its new text into the delta, and run
  `espec/bin/espec stamp <change-name> --rebase`. A MODIFIED requirement that follows a RENAMED entry
  is stamped against the old name.
- `skip_specs: true` in `.espec.yaml` means the main specs need no change, and the change has no
  `specs/` folder: a pure refactor, tooling or docs change, or a bug fix that restores behaviour the
  main specs already describe. Do not invent a requirement to fill the folder.

## Tasks format (`tasks.md`)

```markdown
# Tasks

## 1. <Group>
- [ ] 1.1 <task> and verify <how>
- [ ] 1.2 <task> and verify <how>

## 2. <Group>
- [ ] 2.1 <task> (covers AC-1, AC-2) and verify <test name or command>
```

Rules:

- Every tracked task is a checkbox: `- [ ] N.M description`. A box holding `x` or `X` is done.
  Any other marker is not done. A line without a checkbox is not tracked.
- Each task says how it is verified: a test, a command, an observable behaviour or a delivered artifact.
- Each group lands its own tests and documentation. Never collect all testing into a final group.
- Tasks reference the product ids they satisfy (`AC-n`, `EC-n`) so QA can trace them.
- A final `## QA verification` group lists the scenario checks QA performs, one per acceptance
  criterion, plus exploratory and non-functional checks from the test strategy.
- Order by dependency. Keep tasks small enough to finish in one session.

## Pull request description format (`pull-request.md`)

Written at the end of implementation. A reviewer or a product manager must be able to understand the
change from this file alone, without opening the code, and must see exactly where the implementation
differs from the tech proposal.

```markdown
# <PR title: verb-first, ending with the ticket key in parentheses>

**Change:** `espec/changes/<change-name>/` · **Ticket:** PROJ-123 · **Tech proposal:** [tech-proposal.md](tech-proposal.md) (Approved) · **Tasks:** 14/14

## Summary
<!-- 3 to 6 sentences: what users can do now, what changed for operators, what did not change. -->

## Proposal versus implementation
| Item | Tech proposal | Implementation | Why it differs |
|------|---------------|----------------|----------------|
| D-1 Async export job | Job queue with 3 retries | As proposed | |
| POST /api/v1/invoices/exports | Returns 202 with job id | Returns 202 with job id and a status URL | Avoids a second round trip; agreed in review |

## Behaviour delivered
| AC | Scenario | Where it lives | Verified by |
|----|----------|----------------|-------------|
| AC-1 | invoice-export › Export current filter › Successful export | src/.../ExportController.java | ExportControllerTest, Q.1 |

## Deviations and deferred work
## How to review
## Verification
## Security validation
## Rollout
## Release note
```

Rules:

- **Proposal versus implementation** has one row per decision (`D-n`), endpoint, data model element,
  rollout step and forced note (`FT-n`) in the tech proposal. "As proposed" when identical. Every
  difference states why. A difference that changes observable behaviour also updates the delta specs.
- **Behaviour delivered** has one row per acceptance criterion. "Where it lives" is a file path, the
  entry point a reviewer opens first. "Verified by" names a test and the `Q.n` task.
- **Deviations and deferred work** lists unchecked tasks with reasons and scope surfaced during
  implementation. "None" is a valid value and must be written.
- **Security validation** is one of three lines: passed, skipped with the reason, or an alert
  followed by one row per finding and a link to `security-report.md` in the change folder. The alert
  reads "⚠️ Security findings: fix before merge" while a finding sits in a file the change touches,
  and "⚠️ Security findings: pre-existing, not from this change" when none does. See
  **Security validation** below.
- **Rollout** describes what was implemented, not what was proposed.
- Never write "see code" or "self-explanatory". Every claim points to a file, a test or a result.
- The `## Release note` section is reused by `/espec:archive` as the ticket comment.
- When a change ships in several pull requests, keep one `##` block per pull request in the same
  file, newest first, each with the sections above.

### Reviewing the code

When `review.tool` in `config.yaml` is `diffcompass`, the reviewer walks the diff with
[DiffCompass](https://github.com/Mindera/diffcompass): `diffcompass pr <number> --open` for a pull
request, `diffcompass --base <review.base> --open` for a branch. `/espec:review` resolves the target,
checks `pull-request.md` and runs the right one. When DiffCompass is not installed, it downloads the
installer of a named release to a temporary file and says where it is, so the reviewer can read it.
It runs it, pinned to that release, only on a yes, never pipes a script into a shell, and installs
nothing else.
`.diffcompass.json` at the repository root tells its agent to read the change folder first, follow
**How to review**, and flag code that differs from the tech proposal or the delta specs without a row
in **Proposal versus implementation**.
The tour helps the reviewer; it does not replace approval in the pull request.

### Security validation

Security starts in the proposal. Non-functional requirements opens with security and privacy: who
may do what, which data is involved and where it goes, what could be abused, or why the change has no
security or privacy impact. In the short forms that line sits in Approach.

On any repository, `/espec:implementation` runs the checks listed under `security.commands` in
`config.yaml` before it writes `pull-request.md`: the dependency audit, the static analysis or the
secret scan the project already trusts. A finding in a file or a dependency the change touched is the
change's to fix, as an `S.n` task. Anything else is pre-existing and is reported. A command that is
not installed or cannot run is recorded as skipped, with the reason, never as passed.

When `security.tool` in `config.yaml` is `mobile-security-assessment`, `/espec:implementation` runs
[AI Mobile Security Assessment](https://github.com/Mindera/AI-Mobile-Security-Assessment) on the
repository before it writes `pull-request.md`: a static, evidence-backed assessment of Android, iOS
and Kotlin Multiplatform code against OWASP MASVS, where every finding cites a file and line. The
tool's repository is private, so the step is optional: it runs only when `gh repo view <security.repo>`
succeeds for the signed-in GitHub user and is skipped, with a note, otherwise. It also skips a
repository with no mobile platform. `security.platforms` names the platforms; empty means detected.

- A finding whose cited file is in the diff of the change is the change's to fix: it becomes a task in
  a `## Security` group of `tasks.md`, is fixed, and is checked when a second run no longer reports it.
- A finding in a file the change did not touch is pre-existing. It is not fixed in this change; it is
  reported.
- Findings left: the tool's `report.md` is saved as `security-report.md` in the change folder and the
  **Security validation** section of `pull-request.md` carries an alert, the scorecard, one row per
  finding and the link. While a finding remains in a file the change touches, the alert reads
  "⚠️ Security findings: fix before merge" and the reviewer treats that finding as a change request.
  When every finding left is pre-existing, it reads
  "⚠️ Security findings: pre-existing, not from this change": they do not block this pull request and
  get a change of their own.
- No findings: the section says "Security validation passed", with the platforms, the tool's rubric
  version and the date. Nothing is attached.
- Skipped: the section says so and why. A run that did not happen never reads as passed.
- The assessment is static. Nobody probes the app's backend or a host the report names, and secret
  values never reach the report, the tasks or the chat: the tool cites where a secret is, not what it
  is. The report maps the app's weaknesses, so it belongs only in a repository private to the team.

## Inspection report formats

Inspect commands and the technical assessment print a report in the chat and never edit anything:
the status of the ticket is the one thing two of them move (**Ticket status**). On
request they save it to `espec/changes/<change-name>/inspections/YYYY-MM-DD-<command>.md`. The tech
proposal files the assessment it builds on there without being asked, so the proposal is reviewed
next to its evidence. A finding is
**Blocking** when it would change scope or observable behaviour, leaves a product id without a
scenario, task or test, or leaves a question open that product must answer. Everything else is
**Advisory**.

### Feature definition inspection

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
| At least one EC-n, or a stated reason why none apply, and a Checked, not applicable line | ✅ | |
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

### Technical assessment report

```markdown
# Technical assessment · <title> (<ticket>)

**Source:** <ticket key, fetched YYYY-MM-DD | pasted text | espec/changes/<change-name>/feature.md> · **Repository:** <branch or commit read, YYYY-MM-DD> · **Outcome:** Ready for tech proposal | Further discovery required (<n> blocking, <m> advisory)

## What exists today
<!-- One row per AC-n, per item under Constraints and per row of Analytics. Evidence is a file path. "Nothing found" is a valid value. -->
| Id | Exists today | Missing or must change | Evidence |
|----|--------------|------------------------|----------|
| AC-1 | <what the code already does> | <what does not exist yet> | src/... |

## Capabilities touched
| Capability | Spec | Requirements | Touch |
|------------|------|--------------|-------|
| invoice-list | espec/specs/invoice-list/spec.md | List actions | Modified |

## Feature flag
<!-- The definition's answer, checked against the code and the other changes. One row. -->
| The definition says | In the code | Also behind it | Finding |
|---------------------|-------------|----------------|---------|
| Required: `invoice-csv-export`, new, shared with nothing | No flag of that name. Flags live in `FeatureFlagService.java` | Nothing | |

## Dependencies outside the repository
<!-- Services, contracts, infrastructure, dashboards, release slots, approvals this repository does not control. -->
| Dependency | Needed for | Status | Owner to ask |
|------------|------------|--------|--------------|
| <what> | AC-n, <constraint> | Unconfirmed | <team or person> |

## Alternatives for product
<!-- Each option and its consequence. No choice is made here. "None" when the definition leaves no room. -->
| Alternative | Instead of | What product gains | What product gives up |
|-------------|------------|--------------------|-----------------------|

## Criteria that cannot be met as written
<!-- Each with an outcome rephrasing product can accept, or the scope decision it needs. "None" when clean. -->
| Id | Why not | Outcome rephrasing |
|----|---------|--------------------|

## Spikes
<!-- Only questions that reading the code cannot answer. "None" is a valid value. -->
| Spike | Proves | Criteria waiting on it |
|-------|--------|------------------------|

## Findings
| # | Severity | Finding | Where | Suggested fix |
|---|----------|---------|-------|---------------|

## Comment for the ticket
<!-- Pasteable: the outcome, blocking findings as decisions for product or confirmations to obtain, advisory ones as assumptions that stay visible. -->
```

The outcome is **Ready for tech proposal** only with zero blocking findings. A criterion that cannot
be met as written and has no agreed rephrasing, a forced technical note that conflicts with an outcome
in the definition, and a spike a credible proposal cannot be written without are always blocking. An
unconfirmed dependency is blocking when scope depends on the answer and advisory when only the how
does; either way it stays listed with its owner until confirmed. A feature flag answer the code or
another change contradicts is blocking when it changes what is released, or when: a flag said to
exist that does not, a shared flag whose other work would be released too early or too late, a "not
required" on work that cannot merge without being seen. A definition with no answer is blocking, and
it goes back to the readiness check. The report makes no design decision and turns no alternative
into a requirement: the ticket description stays the agreed scope.

### Tech proposal inspection

```markdown
# Inspection: tech proposal · <title> (<ticket>)

**Change:** `espec/changes/<change-name>/` · **Proposal status:** Draft | In review | Approved · **Verdict:** Approve | Not yet (<n> blocking, <m> advisory)

## Ticket versus feature.md
<!-- "Identical (ticket fetched YYYY-MM-DD)", "Ticket not reachable, feature.md taken as is", or the differences section by section. An unresolved difference is blocking. -->

## Technical assessment
<!-- The assessment the proposal's Context names: date, outcome, where it was read. One row per blocking finding, dependency outside the repository, criterion that could not be met and spike. "None on record" and "Not readable" are advisory findings. A bug needs none. -->
| Item in the assessment | Then | In the proposal | Finding |
|------------------------|------|-----------------|---------|
| Dependency 4: a slot in the release train | Unconfirmed | Confirmed by the release manager (Context). Rollout and migration | |

## Traceability
| Id | Scenario | Tasks | QA line | Gap |
|----|----------|-------|---------|-----|
| UC-1 | invoice-export › Export current filter › Successful export | 2.1, 2.2 | Q.1 | |

## Forced technical notes
| Note | Verdict in proposal | Finding |
|------|---------------------|---------|

## Decisions
| Decision | Alternatives listed | Finding |
|----------|---------------------|---------|

## Constraints and non-functional requirements
<!-- Also one row for the Feature flag section and one per row of Analytics. -->
| Constraint or metric in feature.md | Addressed in | Finding |
|------------------------------------|--------------|---------|

## Specs
<!-- Every AC has a scenario; scenarios use four hashes and are testable; MODIFIED blocks are whole; existing capability paths are reused; new capabilities carry a Purpose. -->

## Test strategy
<!-- Every EC has a test at a named level; one Q.n per AC; non-functional checks present; test data and environments named. -->

## Open questions
<!-- Blocking questions for product still open; engineering questions that would change specs or tasks. -->

## Findings
| # | Severity | Finding | Where | Suggested fix |
|---|----------|---------|-------|---------------|

## Comment for the ticket
<!-- Pasteable: the verdict and the blocking findings as questions for product or engineering. -->
```

The verdict is **Approve** only with zero blocking findings. An untraced `UC-n`, `EC-n` or `AC-n`, an
`FT-n` without a verdict, an acceptance criterion without a scenario, an unresolved ticket difference,
an open blocking Question for Product, a constraint with no home, a blocking finding of the technical
assessment that nothing resolved and a dependency scope depends on that is still unconfirmed are
always blocking.

## Bug fixes

A bug is code that does not do what was intended. It follows the same phases with less paper.
Behaviour that was never intended is not a bug: it is a feature, however small, and takes a feature
definition.

### Bug report format

The bug report takes the place of the feature definition. The same document lives in the ticket
description and in `changes/<change-name>/feature.md`, and it keeps the feature definition marker, so
every command recognises it.

```markdown
<!-- espec:feature-definition v1 -->
# Bug: <title>

**Ticket:** PROJ-123 · **Reported by:** <name> · **Status:** Draft | Ready for tech proposal

## Human aimed summary
<!-- Two or three short lines anyone can read in ten seconds: what is broken, for whom and what the
     fix gives back. Plain words, no ids, no jargon, no cause. Written last, from the sections below. -->

## Why
<!-- Who is affected, how often, and what it costs them. What happens if we do not fix it. -->

## What
<!-- Expected behaviour versus actual behaviour, from the user's point of view. No cause, no fix.
     Name the main spec requirement the code breaks when there is one: capability › requirement › scenario. -->

## Steps to reproduce
<!-- Numbered, from a known state: where (environment, version, device), who (role, account), which data.
     Not reproducible at will: say how often it happens and what is known. -->
1. <step>

## Out of scope
<!-- Nearby problems this fix does not address. -->

## Acceptance criteria
### AC-1: <the bug no longer happens>
- **GIVEN** <state>
- **WHEN** <action>
- **THEN** <observable result>

## Open questions
<!-- Each with an owner. Empty is a valid state and must be stated as "None". -->
```

Rules:

- `AC-n` only: no `UC-n`, no `EC-n`, no UI design section. A screenshot or a recording is linked from
  What or from the steps.
- No prototype and no analytics follow-up. A Feature flag section only when the fix ships behind one.
- A suspected cause or a proposed fix is a how. It stays out of the report, or goes under
  `## Forced technical notes` as `FT-n` when the reporter insists, as in a feature definition.
- In the ticket it follows the feature definition's rules: a GitHub issue holds the whole document, a
  Jira description starts at `# Bug:` with no marker and no header line. Wherever espec says "from
  `# Feature:` down", read `# Bug:` for a bug.
- A ticket is a bug report when its description starts at `# Bug:`. A ticket of the tracker's bug
  type, or one that describes broken behaviour, that is not in the format yet is put into it by the
  import, which asks for what is missing.
- Whoever found the bug writes the report: QA, support, a developer, Product. In a coding assistant,
  `/espec:feature-definition` drafts, imports and reviews it. Outside the repository, the product
  pack's agents and its bug ticket templates do.

The report is **Ready for tech proposal** when every item of the **bug readiness check** passes:

- The Human aimed summary says in two or three plain lines what is broken, for whom and what the
  fix gives back.
- Why says who is affected, how often and what it costs.
- What states expected versus actual behaviour from the user's point of view, with no cause and no fix.
- Steps to reproduce are numbered and start from a known state, or the report says how often the bug
  happens and what is known.
- Out of scope is an explicit list.
- At least one `AC-n` in GIVEN / WHEN / THEN that fails today and passes once the bug is fixed. An
  `AC-n` that passes today may guard behaviour the fix must not change.
- Open questions is "None" or every question has an owner.
- No how outside Forced technical notes.

### What each phase does differently

- **Inspection.** `/espec:inspect-feature-definition` runs the bug readiness check in place of the
  feature checklist, lists each `AC-n` with the expected behaviour it proves, proposes no edge cases,
  and compares the expected behaviour with the main specs and the archive. A spec or an archived
  change that describes the actual behaviour as the intended one makes the report a change of
  behaviour, a feature: that is blocking. Specs that say nothing are advisory: the tech proposal
  writes the delta.
- **Assessment.** A bug needs none: the tech proposal finds the root cause. `/espec:assess` says so,
  and runs only when asked, for a fix that depends on another team.
- **Starting the change.** The import stores the report with `kind: bug` in `.espec.yaml`. By hand:
  `espec/bin/espec new <change-name> --kind bug`, which starts `feature.md` from `templates/bug.md`.
- **Tech proposal.** It needs only Context (the root cause, with paths), Approach, Traceability, Test
  strategy and Questions for Product. Add other sections when the fix touches them.
- **Tasks.** The first task writes a test that reproduces the bug and fails before the fix.
- **Specs.** When the main specs already describe the correct behaviour, set `skip_specs: true` and
  name that scenario in the Traceability table. When they do not, the intended behaviour was never
  specified: write the delta (ADDED or MODIFIED) like any change.
- **Everything else.** Approval, implementation, review and archive are unchanged. A one-line fix
  still gets a change folder: the archive is the record of why the behaviour changed.

## Lanes

Every behaviour change travels in one of three lanes. The lane is the `lane:` line in `.espec.yaml`;
a change without it is in the standard lane. A lane changes how much paper a change carries and when
it is written. It never removes the human review of the code, the tests, or the record in the specs.

| Lane | For | What it changes |
|------|-----|-----------------|
| `standard` | Everything else | Nothing: the four phases as described |
| `small` | A change one reviewer can judge whole in one sitting | Short definition and proposal, one pull request, one approval |
| `urgent` | Production is broken or at risk now | The fix ships first; the paper is written after, by a date |

A pull request that changes no observable behaviour (a refactor, a dependency update, tooling,
tests, documentation) needs no change and no lane. Its description says so in a line that starts
with `espec: no behaviour change`, followed by the reason, and the reviewer confirms it by approving.
A refactor whose plan deserves review can still take a change with `skip_specs: true`.

### Small lane

A change qualifies when all of this holds:

- It touches one capability and adds no screen or flow.
- It adds or changes no API, contract, data model or migration.
- It needs nothing from another team.
- One reviewer can judge the definition, the plan and the code together in one sitting.

Typical: wording, a label, a default, a limit or threshold, a validation message, an ordering, a
configuration value. When in doubt it is not small. The author proposes the lane and the reviewer
accepts it by approving. Either can send the change to the standard lane at any time by setting
`lane: standard`, and the full forms then apply.

What is different:

- **Definition.** `feature.md` needs only the Human aimed summary, Why, What, Out of scope, Acceptance criteria (`AC-n`) and
  Open questions (`templates/small.md`): no use cases, edge cases or UI design section, no prototype
  and no analytics follow-up. It says so when it ships behind a feature flag. A bug keeps its bug
  report. The product boundary applies as always, and Product still owns the what: the ticket holds
  the same text.
- **No inspection and no assessment are required.** Both commands still run when asked.
- **Proposal.** `tech-proposal.md` needs only Context, Approach, Traceability, Test strategy and
  Questions for Product. Delta specs follow the usual rule: behaviour the main specs describe, or
  should describe, gets a delta.
- **One pull request, one approval.** The change folder and the code travel together.
  `/espec:implementation` may start while the status line reads In review. The reviewer approves the
  definition, the proposal and the code at once, by setting the status line to Approved in that pull
  request. `espec validate` fails the pull request until they do.
- **Archive** is unchanged.

### Urgent lane

For an emergency only: production is broken or at risk now (an incident, a vulnerability being
exploited, data being lost or corrupted, a legal deadline that cannot move). A tight delivery date is
not an emergency. A named person accountable for production declares it.

The fix comes first:

1. `espec/bin/espec new <change-name> --kind bug --lane urgent --declared-by "<name>"` writes
   `.espec.yaml` and nothing else: `lane: urgent`, `declared_by`, and `catch_up_by`, one week ahead.
2. The fix pull request carries that file. Its description says that it is urgent, who declared it,
   what is broken, what the fix changes and how to roll it back
   (`.github/PULL_REQUEST_TEMPLATE/espec-urgent-fix.md`). A person other than the author reviews it
   before merge. A test that reproduces the problem ships with the fix, or is the first task of the
   catch-up.

The paper comes after, before `catch_up_by`:

3. `/espec:tech-proposal <change-name>` writes the record of what shipped: the bug report (or the
   short definition), the proposal in its short form with the root cause and the merged pull request
   named in Context, the delta when the fix changed behaviour the main specs describe, and `tasks.md`
   with what was done checked and what is still owed open: the missing test, the workaround to
   remove, the proper fix.
4. A reviewer approves the record, the open tasks are done or moved to a change of their own, and
   `/espec:archive` closes it. No `pull-request.md` is needed: the fix already merged.

The debt stays visible until then. `espec list` shows the lane and the date, and `espec validate`
fails an urgent change whose date has passed, on every pull request. Moving `catch_up_by` is an edit
to `.espec.yaml` in a reviewed pull request, with the reason in its description.

### Code that travels with no change

`lanes.untracked_changes` in `config.yaml` sets what CI does with a pull request that changes code,
touches no folder under `espec/changes/` and does not say `espec: no behaviour change`: `warn` (the
default) annotates it, `require` fails it, `off` skips the check. Files under `espec/`, `.github/`
and `.claude/`, and Markdown files, are not code for this check.

## Size, splitting and dependencies

A change is the unit of approval, review, acceptance and archive. One that is too big is approved
without being read and accepted without being tried.

**Signals that a change is too big.** Any one is a reason to stop and ask:

- It touches more than three capabilities.
- Its `tasks.md` holds more than about thirty tasks, the QA group not counted.
- A reviewer cannot read the proposal in one sitting.
- Some of its acceptance criteria could ship and be accepted on their own.
- More than one team has to build it.

**Split by what a user can do, never by layer.** A slice has its own use cases and acceptance
criteria and can be accepted on its own. "Backend first, then frontend" is not a split: nothing in
the first half can be accepted.

**Where the split happens.** One ticket holds one definition and gets one change, so splitting a
feature means splitting the ticket, and that is product's decision.

- `/espec:assess` proposes slices under Alternatives for product when it sees the signals: which use
  cases and acceptance criteria go in each, and what each delivers on its own.
- Product splits the ticket. Each slice is a ticket with its own definition; the original stays as
  the parent and lists them.
- `/espec:tech-proposal` says so when the proposal it is writing shows the signals, and asks whether
  to continue or to go back for a split. It never splits on its own.

**Dependencies.** A change that builds on another change that is still active says so in
`.espec.yaml`, on one line: `depends_on: [proj-12-export-core]`.

- The tech proposal names each dependency in Context, and what it needs from it.
- Implementation starts once every dependency is implemented; otherwise the command says which one
  is not and asks.
- A change is archived after the changes it depends on. `/espec:archive` refuses otherwise.
- `espec validate` fails a `depends_on` entry that is neither an active nor an archived change, and a
  change that depends on itself.
- A delta that modifies a requirement another active change adds or modifies cannot validate until
  that change is archived: the main spec does not hold the requirement yet. Write that delta once
  the dependency is archived, or keep the two changes to different requirements.

## Change lifecycle (`.espec.yaml`)

```yaml
ticket: PROJ-123                 # Jira key or GitHub issue URL
title: Export invoices as CSV
kind: feature                    # feature | bug
lane: standard                   # standard | small | urgent (see Lanes)
status: defined                  # draft | defined | proposed | in-progress | implemented | archived | cancelled
created: 2026-10-24
owners:
  product: <name>
  engineering: <name>
  qa: <name>
skip_specs: false                # true only when the main specs need no change
depends_on: []                   # changes this one builds on, on one line: [proj-12-a, proj-15-b]
declared_by: <name>              # urgent lane only: who declared the emergency
catch_up_by: 2026-10-31          # urgent lane only: the date the paper is due
archived: 2026-11-02             # set by /espec:archive
archived_with_open_tasks: ""     # set by /espec:archive when the user chose to archive early, with the reason
archived_without_sync: ""        # set by /espec:archive when the deltas were not applied, with the reason
follow_ups: []                   # set by /espec:archive: the tickets or changes that carry the deferred work
flag_removal: PROJ-190           # set by /espec:archive: the ticket that removes the feature flag this change created
flag_kept: ""                    # set by /espec:archive instead, when that flag stays for good, with the reason
accepted_by: <name>              # set by /espec:archive: who accepted the result
accepted: 2026-11-01             # the date of the acceptance
archived_without_acceptance: ""  # set by /espec:archive when nobody accepted, with the reason
rollout: partial                 # set by /espec:archive: pending | partial | live | withdrawn | reverted
rollout_note: ""                 # who has it, and what the next step waits for
released: 2026-12-01             # set by /espec:archive: the day users first had it; release + <n>d counts from here
metrics_review_due: 2027-01-31   # set by /espec:archive: the latest Read on of the SM-n
metrics_reviewed: 2027-02-03     # set by /espec:archive-clean, or the automation, when the outcome is recorded
metrics_outcome: ""              # one result per id: "SM-1 met (64%), SM-2 not met (9 a month), GM-1 held"
cancelled: 2026-11-02            # set by /espec:archive when the change will not ship
cancelled_reason: ""             # why, set together with cancelled
```

- `draft`: the change folder exists and the definition is still being written, or is Waiting for
  analytics. `espec new` starts here. `espec validate` checks `.espec.yaml` and nothing else, so a
  draft can be committed.
- `defined`: `feature.md` exists and is marked Ready for tech proposal.
- `proposed`: `tech-proposal.md`, `specs/` (or `skip_specs`) and `tasks.md` exist. Approval is the
  **Status: Approved** line in `tech-proposal.md`, set by the reviewer. Implementation does not start
  without it, and `espec validate` fails a change that is `in-progress` on an unapproved proposal.
  A change to an approved proposal that alters a decision, scope or behaviour sets the line back to
  In review (see the Tech proposal rules). The line is a claim anyone can type: the repository makes
  it binding by requiring the named approvers' review on `tech-proposal.md` (CODEOWNERS and branch
  protection, set up once per repository).
- `in-progress`: at least one task is checked. An urgent change starts here, with only `.espec.yaml`.
- `implemented`: every task is checked and `pull-request.md` exists (the urgent lane needs none).
- `archived`: folder moved under `changes/archive/`.
- `cancelled`: the change will not ship. The folder is moved under `changes/archive/` without applying
  its deltas, with `cancelled` and `cancelled_reason` set. A cancelled change is a record, never
  evidence of behaviour.

## Ticket status

`.espec.yaml` says where a change stands in the repository. The status of the ticket says it on the
board, and the commands keep it there: each one moves the ticket when it changes where the work
stands. It makes the move on its own, with no question asked, through the tool that reaches the
ticket system (the Atlassian MCP server for Jira, a GitHub or Azure DevOps MCP server, the `gh` or
`az boards` command line), unless `tickets.move` in `config.yaml` says `disabled`. Absent means
`enabled`.

| Command | When | The ticket moves to | Its name is under `tickets.columns` |
|---------|------|---------------------|----------------------------|
| `/espec:feature-definition` | The ticket holds the definition and a readiness line still fails | Draft | `feature-definition.draft` |
| | Analytics is the only line that fails | Waiting for analytics | `feature-definition.waiting_for_analytics` |
| | Every readiness line passes | Ready for tech proposal | `feature-definition.ready` |
| `/espec:inspect-feature-definition` | Its verdict is Ready for tech proposal | Ready for tech proposal | `feature-definition.ready` |
| | Its verdict is Draft and the ticket says Ready for tech proposal | Draft, or Waiting for analytics when Analytics is the only line that fails | The two above |
| `/espec:assess` | It starts | In technical assessment | `assess.started` |
| | Its outcome is Further discovery required | Further discovery required | `assess.further_discovery` |
| | Its outcome is Ready for tech proposal | Assessed, ready for tech proposal | `assess.ready` |
| `/espec:tech-proposal` | The proposal, the specs and the tasks are written | Tech proposal in review | `tech-proposal.written` |
| `/espec:implementation` | The gate passes and the first task starts | In progress | `implementation.started` |
| | Every task is checked and the acceptance request says where the result can be tried today | Ready for acceptance | `implementation.done` |
| `/espec:archive` | It records an acceptance and the ticket is not there yet | Accepted / Ready for release | `archive.accepted` |
| | The change is archived | Done / Released | `archive.done` |

`/espec:inspect-tech-proposal`, `/espec:review`, `/espec:design-context`, `/espec:baseline` and
`/espec:archive-clean` move nothing. Accepting is the accepter's decision: they may move the ticket
to Accepted / Ready for release themselves when they answer, and `/espec:archive` moves it only after it has
recorded who accepted. The ticket of the Analytics team is theirs: no command moves it. A flag
removal ticket is created and left where the board puts a new ticket.

- **Your board, your columns.** `tickets.board` in `config.yaml` names the board the flow is mapped
  on. The table shows the names espec uses. A board that calls a column something else says so
  under `tickets.columns`, per command: keep the keys, change the names. Two statuses can share a
  column: give both the same name, and the second move finds the ticket already there. A key left
  out keeps the espec name. An empty name means the board has no place for that status, and that
  move is skipped. Only the board is renamed: documents, reports and `.espec.yaml` keep the espec names.
- **What a move is.** In Jira, a transition of the issue to the workflow status of that name: on
  most boards a column and its status share one. A name that is no status of the issue is looked
  up as a column of `tickets.board`, when the tool can read the board, and the ticket moves to the
  status in it; a column that holds several statuses is never guessed between, so write the status.
  In GitHub Issues, the Status of the project in `tickets.board`, and without a project a label of
  that name, which replaces the label of the status before; Done / Released also closes the issue. In Azure
  Boards, the State, and a tag when the name is not a State of the work item type.
- **One move, said out loud.** Read the status of the ticket first. Make the one move the table
  names for what just happened, and report it on the last line before the usage line:
  `Ticket: BILL-142 moved from Draft to Ready for tech proposal`. A ticket that is already there is
  left alone, and the line says so.
- **The status follows the text.** `/espec:feature-definition` moves a ticket only once its
  description holds the definition the command checked: it was imported from there unchanged, or
  written there on the user's yes. `/espec:implementation` moves to Ready for acceptance only when
  the acceptance request names somewhere the accepter can try the result today. When that is after
  the merge, the ticket stays In progress and the move is printed with the request.
- **Forward, or among its own.** A command moves a ticket forward along the table, or between the
  statuses of its own rows. It never pulls a ticket back from a status a later command set, and it
  never moves a ticket out of a status the table does not name (Blocked, On hold, Won't do): it
  says where the ticket is and leaves it. One move goes back on purpose: whichever command sets an
  approved proposal back to In review takes the ticket back to Tech proposal in review.
- **No route, no guess.** When the ticket offers no transition to that status from where it is, or
  the transition asks for a field nobody gave, name the transitions it does offer and stop. Never
  pick the nearest column, never go through statuses the work has not been through, never create a
  status, a column or a label that is not in `tickets.columns`.
- **Nothing else changes.** A move changes the status and nothing more: not the description, not
  the assignee, not a comment. The read-only commands stay read-only in everything else, and a
  description or a comment is still written to a ticket only on the user's yes.
- **When it cannot.** `tickets.move: disabled`, no tool that reaches the ticket, a pasted text with
  no ticket, a change whose `.espec.yaml` names none: the command prints the move for a person to
  make, `Ticket: move BILL-142 to Ready for tech proposal`. A move that fails never fails the
  command: the files, the report and the outcome stand, and the last line says why the ticket did
  not move.
- **Bugs, lanes and cancelled changes.** A bug and the small lane use the same rows: a row whose
  command does not run is skipped. In the urgent lane the fix is merged before the paper: the record
  `/espec:tech-proposal` writes moves nothing, and `/espec:archive` closes the ticket as above. A
  cancelled change moves nothing: closing a ticket as not done is a person's decision.

## Product acceptance and success metrics

A change is not finished when it merges. It is finished when the person who asked for it has seen it
work, and when someone has looked at whether it did what it was for.

### Acceptance

When `pull-request.md` is written, `/espec:implementation` prints an **acceptance request** for the
ticket. The developer posts it once the behaviour is somewhere the accepter can use it: before the
merge when there is a preview, a staging environment or a flag, right after it otherwise. The ticket
moves to Ready for acceptance with it (**Ticket status**).

```markdown
**Acceptance request · <title> (<ticket>)**

Try it: <the environment, build or flag, and how to get there>

| Criterion | What you should see | Verified by QA |
|-----------|---------------------|----------------|
| AC-1: <name> | <the THEN of the criterion, in one line> | Q.1, <date>, <environment> |

Differs from the definition: <each deviation in one line, or "Nothing">
Not in this change: <deferred work, or "Nothing">

Reply "Accepted", or say which criterion is not as defined.
```

- The accepter is the product owner named in `feature.md`. For a bug it is the reporter. For an urgent
  change it is the person in `declared_by`, who confirms the fix in production.
- Accepting is a look at the working behaviour against the definition, not a second QA pass. The
  answer goes on the ticket.
- "Not as defined" has two outcomes. The code does not do what `feature.md` says: the change is not
  done, and its tasks are reopened. The accepter wants something `feature.md` does not say: that is
  new scope, a tech proposal update or a change of its own.
- `/espec:archive` records the acceptance in `.espec.yaml` as `accepted_by` and `accepted`, from the
  ticket when a tool can read it and from the user otherwise. Without one it pauses. Archiving anyway
  needs a reason, recorded as `archived_without_acceptance` and in the release note.

### Success metrics

- Every `SM-n` and `GM-n` in `feature.md` says what is read, where, against what and when, in the
  format of **Measuring success**. Its owner reads it.
- `/espec:archive` records `released` in `.espec.yaml`: the day the change first reached users, or
  the planned day while the rollout is `pending`. It lists every `SM-n` and `GM-n` in the release
  note under "To check after release", with its target or limit and the date `release + <n>d`
  resolves to, asks for a date the definition does not give, and writes the latest Read on to
  `metrics_review_due`. A change with no metrics gets neither. A definition whose metrics are free
  text, written before this format, is read as it is: archive asks for each date.
- `/espec:archive-clean`, or an automation reading `espec metrics`, lists the archived changes whose
  `metrics_review_due` has passed and that have no `metrics_reviewed`, and gets the outcome of each
  metric: the number read, and met, not met or not measured for an `SM-n`, held or breached for a
  `GM-n`, per group when there was an experiment. The answer is recorded in the archived
  `.espec.yaml` as `metrics_reviewed` and `metrics_outcome`, one result per id, and printed as a
  comment for the ticket. A change still waiting for its review is never listed for pruning.
- A metric that was not met is a product decision, not a defect. The comment asks product what
  follows: nothing, a new ticket, or a rollback.

### Deferred work and spikes

Work a change leaves undone does not disappear at archive.

- Every item deferred in `pull-request.md`, and every task still open, names where it continues: a
  ticket, another change, or "dropped", with who agreed. `/espec:implementation` asks for it when it
  writes the description, and `/espec:review` reports an item that has none.
- `/espec:archive` pauses on a deferred item with no destination. It records the destinations in
  `.espec.yaml` as `follow_ups`, on one line, and lists them in the release note.
- A spike the proposal runs as a task records its result in the task line. A result that changes a
  decision sets the proposal back to In review, like any change to an approved design.

## Merged, live and rolled back

Merging is not releasing. The main specs describe what the code on the main branch does. Whether
users have it yet is a fact about the rollout, and it is recorded with the change, not in the specs.

- A rollout flag, a staged percentage or a pending store release is not behaviour: keep it out of
  requirements. A lasting condition (a plan, a role, a market, a platform) is behaviour: the
  requirement states it.
- `/espec:archive` runs once the code is merged, so the specs follow the code. It records where the
  change is live in `.espec.yaml` as `rollout`, with `rollout_note` saying who has it and what the
  next step waits for:

  | `rollout` | Means |
  |-----------|-------|
  | `pending` | Merged, available to nobody yet: the flag is off, the store release is in review, the release train has not left |
  | `partial` | Available to some: a staged rollout, some markets, some app versions |
  | `live` | Available to everyone it is meant for |
  | `withdrawn` | Turned off after it was available. The code is still on the main branch |
  | `reverted` | The code was removed again. The note names the commit or the change that removed it |

- The release note says the same in words. `/espec:archive-clean` lists every archived change that is
  `pending`, `partial` or `withdrawn`, asks where it stands now and records the answer.
- A tech proposal that touches a capability reads the archived changes on it that are not `live`:
  their behaviour is in the specs and on the main branch, and not yet in front of users.
- Where QA can only verify after the merge, because staging deploys from the main branch, the pull
  request merges with the `Q.n` lines it could not run still open, named under Deviations and
  deferred work, behind a flag or ahead of the release. The change stays `in-progress` until QA
  checks them, and the archive waits.

### Removing a feature flag

A flag is created to be deleted. The change that created it leaves the ticket for that behind, so
that nobody has to remember it.

- **When.** `/espec:archive` archives a change whose definition says the flag is `new`, or names
  this ticket as the one that introduces it. A change that only uses a flag another ticket created
  leaves nothing: that ticket carries the removal.
- **What happens.** The archive writes the removal ticket from the file in
  `feature_flags.template`, shows it with its plan, and once the user has chosen to archive creates
  it through the tool that reaches the ticket system: on `feature_flags.board`, in
  `feature_flags.project` (empty: next to the feature), as a `feature_flags.issue_type`, linked to
  the feature. It records the key in
  `.espec.yaml` as `flag_removal` and under `follow_ups`, and names it in the release note. With no
  tool, it prints the ticket and asks for the key once a person has created it; archiving without
  one is recorded as `flag_removal: not created` and said in the release note. A change that
  already has `flag_removal` gets no second ticket.
- **When not.** `feature_flags.removal_ticket: disabled` in `config.yaml` (absent means `enabled`):
  no ticket, and the release note says the flag is still in the code. A flag that stays for good, a
  switch operations keep, is no debt: Rollout and migration in the tech proposal says so with the
  reason, and the archive records that reason as `flag_kept`. A cancelled change leaves no ticket.
- **The removal itself** waits until the flag is on for everyone it is meant for (`rollout: live`)
  and for every ticket that shares it. `/espec:archive-clean` says so when it records that such a
  change went live, and names the ticket. Removing the flag changes nothing a user sees: its pull
  request says `espec: no behaviour change`.

The flag removal ticket, as `espec/templates/flag-removal-ticket.md` holds it. A project that wants
another text points `feature_flags.template` at a file of its own.

```markdown
# Remove feature flag: <flag name>

**Introduced by:** PROJ-123 · **Flag:** <name> · **Turned on by:** <who, from the feature definition>

## Why
<!-- One line: what the flag was created to release. A flag that outlives its release is a second
     path to test and a switch that can turn a shipped feature off. -->

## Remove when
<!-- The flag is on for everyone it is meant for, and has stayed on: the condition and the date, from
     "Turned on" in the feature definition and the Rollout of the tech proposal. -->

## Also released behind it
<!-- Every ticket that shares the flag. The removal waits for all of them. "Nothing" when it gates
     this feature only. -->

## Done when
- The flag, and everything that exists only while it is off, is gone from the code, the
  configuration and the flag system.
- Users see what they see today with the flag on.
- The pull request says `espec: no behaviour change`: a flag is not behaviour, so no spec changes.
```

### Rolling back

What to do depends on what was undone.

| What happened | The specs | The change |
|---------------|-----------|------------|
| Turned off, code stays: a flag switched off, a rollout halted, a store release pulled | Unchanged. They describe the code | `rollout: withdrawn`, with the reason in `rollout_note` and a comment on the ticket. Back on: `partial` or `live` again. Never coming back: remove the code with a change of its own, whose delta holds the REMOVED requirements |
| Code reverted before the archive | Unchanged. The delta was never applied | Uncheck the tasks the revert undid and set `status: proposed`. The approval stands unless the cause changes the design, which sets the proposal back to In review. Not coming back: cancel it with `/espec:archive` |
| Code reverted after the archive, and no later change touched the same requirements | Revert the archive commit in the same pull request as the code. The specs return to what they were and the folder returns to `espec/changes/` | As the row above: back to `proposed`, or cancelled |
| Code reverted after the archive, and later changes built on it | A new change restores the truth: its delta removes or modifies the requirements, like any change. Urgent lane when production is the reason | The archived change gets `rollout: reverted`, and its note names the new change |

A rollback is never a hand edit of `espec/specs/`. The change that was rolled back keeps its folder:
it is the record of what was tried. Its success metrics are recorded as not measured, with the
reason.

## Decision log (`espec/decisions.md`)

A tech proposal explains why the system is built the way it is. Once archived, that reasoning sits in
one folder among many, and the next proposal decides again without it. The decision log keeps it in
reach: one line per technology decision, written at archive.

```markdown
| Date | Decision | Chosen | Rejected, and why | Capabilities | Source | Status |
|------|----------|--------|-------------------|--------------|--------|--------|
| 2026-10-24 | Where invoice exports run | The existing PostgreSQL job queue | Synchronous streaming (blocks for minutes); a message broker (a new surface for one job type) | invoice-export | bill-142-invoice-csv-export, D-1 | Active |
```

- `/espec:archive` adds one row per `D-n` of the change, and one per forced note the proposal
  overrode, newest first. It creates the file from `templates/decisions.md` when it does not exist.
  Source names the change and the id; the archived `tech-proposal.md` holds the full reasoning.
- `/espec:tech-proposal` reads the rows for the capabilities it touches before it decides anything. It
  follows an Active decision, or replaces it in the open: the new `D-n` says "Supersedes <change>,
  D-n" and why the earlier reasoning no longer holds. At archive the earlier row's Status becomes
  "Superseded by <change>, D-n".
- `/espec:inspect-tech-proposal` reports a `D-n` that contradicts an Active decision without
  superseding it as a blocking finding.
- Status is Active, Superseded by a named change and id, Reverted (the change was rolled back) or
  Retired (the capability is gone). A row is never deleted, also when its change folder is pruned.
- A cancelled change adds no rows. `/espec:archive-clean` lists the archived changes whose decisions
  are missing from the log and adds them on confirmation. That is also how a project that adopts the
  log later fills it.

## Archive rules (`/espec:archive`)

1. Refuse to archive with unchecked tasks unless the user confirms and the reason is recorded.
2. For each delta file, locate the main spec at `espec/specs/<capability>/spec.md`. Apply in this order:
   RENAMED, REMOVED, MODIFIED, ADDED. Match requirements by exact heading text, whitespace trimmed.
3. A new capability is created from the delta's `## Purpose` and its ADDED requirements. A delta that
   only MODIFIES or REMOVES requirements of a capability that has no main spec is a conflict: stop.
4. A MODIFIED or REMOVED heading that does not exist in the main spec is a conflict: stop and report.
   A base stamp that no longer matches the main spec is a conflict: another change edited the
   requirement after this delta was written. An ADDED heading that already exists with identical
   content is already synced; with different content it is a conflict. `espec validate` reports all
   of these.
5. After applying, the main spec must contain no delta section headings (`## ADDED Requirements`
   and friends) and no base stamp lines, and every requirement must still have at least one scenario.
   Verify the result against the plan, not by re-running the conflict checks of rule 4: once synced,
   a REMOVED heading is expected to be missing.
6. Move `changes/<change-name>/` to `changes/archive/YYYY-MM-DD-<change-name>/` and set
   `status: archived`. Never overwrite an existing archive folder.
7. Produce a short release note for the ticket: what shipped, which specs changed, what was deferred.
   Archiving without syncing the deltas (they were applied another way) needs a reason, recorded as
   `archived_without_sync` in `.espec.yaml` and in the release note.
8. A change that will not ship is cancelled instead of archived: set `status: cancelled`, `cancelled`
   and `cancelled_reason` in `.espec.yaml`, skip the spec sync, move the folder as in rule 6, and
   write a note for the ticket saying what was cancelled and why. Its deltas are never applied.
9. Before moving the folder, record the acceptance of the result, the release date and the date its
   success metrics are due, as **Product acceptance and success metrics** says. Never record an acceptance nobody gave.
10. Record where the change is live as `rollout` and `rollout_note`, as **Merged, live and rolled
    back** says. A change whose code was reverted is not archived as shipped: follow **Rolling back**.
11. Add the change's decisions to `espec/decisions.md`, as **Decision log** says.
12. A change that created a feature flag leaves a ticket for removing it, as **Removing a feature
    flag** says. Never create that ticket twice, and never for a flag another ticket created.

## Archive clean rules (`/espec:archive-clean`)

The goal is a `espec/specs/` folder that describes only what the system does today.

1. Inventory every requirement in `espec/specs/`.
2. For each requirement, gather evidence: code and tests that implement it, archived changes that
   added or last modified it, and archived changes or open changes that contradict it. A change under
   `archive/` with `status: cancelled` never counts: its deltas were not applied.
3. Classify each requirement as **Keep** (evidence found, still true), **Update** (still true in part;
   propose the corrected text), or **Purge** (no code, no tests, superseded, duplicated, or marked
   deprecated past its sunset). Record the evidence next to the verdict.
4. Also flag: capabilities with a `TBD` purpose, duplicate requirement names across capabilities,
   requirements without scenarios, and archived change folders older than
   `archive.clean.prune_archived_changes_older_than_days` when that setting is greater than zero.
5. Write the report to `changes/archive/YYYY-MM-DD-archive-clean/cleanup.md` and show it.
6. Apply nothing until the user confirms. Apply only the confirmed verdicts, one capability at a time.
   Purging the last requirement of a capability deletes its folder.
7. Append the applied actions to the same `cleanup.md`. The report is the audit trail.
8. List the archived changes whose success metrics are due for review, ask for each outcome, and
   record only what the user answers. Never invent a number.
9. List the archived changes whose `rollout` is `pending`, `partial` or `withdrawn`, ask where each
   stands now, and record only what the user answers. Code behind a flag that is off is still
   evidence for Keep. A requirement whose change is `rollout: reverted` and whose code is gone is a
   Purge, with that change as the evidence.
10. Keep `espec/decisions.md` true: list the archived changes whose decisions it lacks and add them on
    confirmation, mark the rows of a purged capability Retired, and never delete a row, also when its
    change folder is pruned.

## Baseline rules (`/espec:baseline`)

A capability that exists in the code and has no main spec gets its first spec from a baseline: what
the code does today, with evidence. It is how a project that adopts espec on an existing codebase
gets its specs, one capability at a time, starting with the one the next change will touch.

1. One capability per run. A capability that already has a main spec is never baselined again:
   archive-clean corrects it and changes modify it.
2. Every scenario cites the code that implements it and the test that exercises it, or says there is
   none, and is marked Observed or Inferred.
3. The spec says what the code does, not what it should do. Behaviour that looks unintended, that the
   documentation claims and the code does not show, or that nothing confirms is not written as a
   requirement: it is a question for an owner in the report.
4. The report goes to `changes/archive/YYYY-MM-DD-baseline-<capability>/baseline.md` and holds the
   evidence, the questions, what was not read and the full proposed spec. Nothing is written to
   `espec/specs/` until the user confirms.
5. On confirmation the spec is created and `espec validate` runs; the report records both. The pull
   request carries the spec and the report, and the reviewer reads one against the other.
6. A baseline changes no code, no tests and no existing spec.

## Coverage report

`/espec:tech-proposal` and `/espec:implementation` end their reply with a **coverage report**: how much
of the feature definition the proposal covers, and how much of the proposal and the feature definition
the implementation delivers. It is a self-check the command computes from the files it just wrote,
re-read from disk, so the developer sees the gaps before a reviewer does. It is not an approval:
`/espec:inspect-tech-proposal` and the code review verify the same claims independently.

Rules:

- Count from the files, not from intent. An id is **Covered** or **Delivered** only when every piece the
  row names exists under that name and, for the implementation, the test ran and passed in this
  session. Otherwise it is **Partial** (say what is missing) or **Missing** / **Not delivered**.
- Close what you can before printing. A missing scenario, task or `Q.n` line is written now; a
  criterion that cannot be traced becomes a Question for Product; a constraint with no home gets one;
  a difference from the proposal without a row in `pull-request.md` gets its row. The report lists
  what remains and why.
- The match figure never reads 100% while a blocking Question for Product is open, a task is
  unchecked or a difference from the proposal has no reason.
- The report goes in the chat, before the usage line. On request, save it to
  `espec/changes/<change-name>/inspections/YYYY-MM-DD-<command>-coverage.md`. Never paste it into
  the artifacts, the ticket or the pull request: `pull-request.md` already carries the Behaviour
  delivered table.

### Tech proposal coverage

```markdown
## Coverage: tech proposal versus feature definition

**Change:** `espec/changes/<change-name>/` · **Match:** <n> of <m> product ids covered (<p>%), <k> partial, <j> missing · Constraints, metrics, UI design, flag, analytics and forced notes: <a> of <b> addressed

| Id | Scenario | Tasks | QA line | Status | Gap |
|----|----------|-------|---------|--------|-----|
| UC-1, AC-1 | invoice-export › Export current filter › Successful export | 2.1, 3.1 | Q.1 | Covered | |
| EC-6, AC-9 | | | | Missing | Question for Product 2: which time zone the dates follow |

| Constraint, metric, UI design item, flag, analytics row or FT-n | Addressed in | Status |
|-----------------------------------------|--------------|--------|
| Constraint: data residency | Non-functional requirements; task 5.4 | Addressed |
| Feature flag: `invoice-csv-export`, new | Rollout and migration; task 1.3 | Addressed |
| FT-1 | Forced technical notes review: Overridden | Addressed |

**Judgement:** <two or three sentences: what the proposal captures faithfully, where it interprets the definition and a reviewer should look first, what waits on product.>
```

- Product ids are every `UC-n`, `EC-n` and `AC-n` in `feature.md`. **Covered**: a scenario under
  `specs/` (or `skip_specs: true` with the reason), at least one task and a `Q.n` line exist, and the
  scenario's THEN states the observable result the criterion asks for. **Partial**: one of those is
  missing, or the scenario narrows the criterion. **Missing**: none exists.
- The second table has one row per item under Constraints, Success metrics and UI design, one for
  the Feature flag section, one per row of Analytics and one per `FT-n`. **Addressed** names the
  section or task; otherwise **No home**.
- `p` is `n` divided by `m`, rounded to a whole number.

### Implementation coverage

```markdown
## Coverage: implementation versus tech proposal and feature definition

**Change:** `espec/changes/<change-name>/` · **Tasks:** <done>/<total> · **Match:** <n> of <m> acceptance criteria delivered (<p>%), <k> partial, <j> not delivered · Proposal: <a> items as proposed, <b> differ with a reason, <c> differ without a reason or not implemented

| AC | Scenario | Where it lives | Test | Q.n | Status | Gap |
|----|----------|----------------|------|-----|--------|-----|
| AC-1 | invoice-export › Export current filter › Successful export | src/.../ExportController.java | ExportControllerTest, passed | Q.1 checked | Delivered | |
| AC-11 | invoice-export › Export retention › Download after 24 hours | src/.../CleanupJob.java | CleanupJobTest, passed | Q.11 unchecked | Partial | QA line not run yet |

| Proposal item | Status | Note |
|---------------|--------|------|
| D-1 Async export job | As proposed | |
| POST /api/v1/invoices/exports | Differs, reason in pull-request.md | Retry-After 60 instead of 30 |
| FT-1 | As proposed (Overridden) | |

**Judgement:** <two or three sentences: what the code delivers as specified, where it differs and whether the delta specs follow, what is not done and why.>
```

- One row per `AC-n` in `feature.md`. **Delivered**: the code at the path exists, the named test
  exists and passed in this session, the `Q.n` line is checked, and the behaviour matches the
  scenario's THEN. **Partial**: implemented but a test or `Q.n` is missing or unchecked, or part of
  the scenario is not met; say which. **Not delivered**: its tasks are unchecked.
- One row per decision (`D-n`), endpoint, data model element, rollout step and `FT-n` in the
  proposal, the same items as **Proposal versus implementation** in `pull-request.md`. A difference
  without a reason, or one that changes observable behaviour without a delta spec update, is a gap.
- Print it whenever the session ends: after the pull request description, and also when the user
  stops early, with the open tasks counted as not delivered.

## Usage report

Every `/espec:*` command ends its reply with one line that tells the developer what the run cost, so
teams can see where their AI credits go:

```text
Usage: <amount> <unit> (<tool>)
```

`usage.report` in `config.yaml` decides when the line is printed. Read it before ending the reply:

- `always` (the default, also when the setting is absent): print the line on every run.
- `when-available`: print it only when the tool shows you a figure. Print nothing in its place.
- `none`: never print it, and add no other note about usage.

For GitHub Copilot only, unless `usage.report` is `none`, check whether the host exposes a session
usage history tool to the agent (for example `session_store_sql` where available). If it can identify
the current session, read its recorded input and output token totals at the start of the command and
again before the reply. Report the difference, separately labelled, only when both snapshots are
available and comparable. For example:
`Usage: 1,000 input tokens, 200 output tokens (GitHub Copilot; partial, final reply excluded)`.
The measurement excludes usage outside the snapshot boundaries and may omit records not yet
available. Do not treat a whole-session total as a command total or convert tokens into premium
requests. If the host or snapshots are unavailable, follow the existing fallback below. This
Copilot-specific path does not change how other assistants report the usage figures their tools show.

When the line is printed:

- Report a figure only when the tool shows it to you, in the unit the tool uses: credits, premium
  requests, tokens or cost. For example `Usage: 3 premium requests (GitHub Copilot)`.
- When the tool does not show usage to the agent, write `Usage: not available to the agent` and name
  where the developer can see it, for example the premium requests view in GitHub Copilot settings or
  `/cost` in Claude Code.
- Never estimate or invent a figure. A guess shown as a number misleads budget decisions.
- The line goes in the chat only, never in an artifact, a ticket comment or a pull request.

## Spec hub (`repos:` in `config.yaml`)

By default the specs live next to the code. When a feature spans several repositories that cannot
share one, a **spec hub** holds the specs and the code stays in its own repositories. The hub lists
them under `repos:` in `config.yaml`; `espec/bin/espec repos` clones or fast-forwards each into
`repos/<name>`, which is gitignored, with its submodules and Git LFS files. Everything in this
section applies only when `repos:` is not empty.

- The hub holds specs only. Never add application code to it. When `repos/<name>` is missing or
  stale, ask the user to run `espec/bin/espec repos` instead of guessing.
- The hub has no code of its own: wherever a command reads this repository's code, it reads the
  repositories under `repos:`. `/espec:feature-definition` reads those the feature touches to learn
  how the product behaves today, under **The product boundary**, as **Related repositories** says
  below; `/espec:assess` and `/espec:tech-proposal` read them and cite their paths. A repository is
  listed once: under `repos:` when the changes change its code, under `related_repos:` when they only
  read it.
- `repos/` is gitignored, so a search from the hub root may skip it. Search and read code with an
  explicit path (`repos/<name>/...`) and cite paths that way in the Context section and the
  assessment.
- Artifacts name a repository by its `label` in `config.yaml` when it has one, a short name such as
  `ios`, `android` or `shared`, and by its `name` otherwise; below, `<repository>` is that label or
  name. The `name` stays the folder under `repos/`.
- `feature.md` and the delta specs are shared and repository-agnostic. When behaviour differs per
  repository, add a scenario whose name ends with `(<repository>)`.
- `tech-proposal.md` adds `### Repo: <repository>` sub-sections inside **Context**, **Approach**,
  **Architecture** and **Test strategy** for each repository touched. **Approach** names the
  repositories affected. When one repository consumes another's change (a shared library, an API),
  **APIs and contracts** states the versioning and the release order.
- `tasks.md` groups start with `[<repository>]` (`## 1. [web] Export button`), except the
  `## QA verification` and `## Security` groups. They follow the order of `repos:`, which lists the
  repositories others consume first. `espec validate` fails a group without a known `[<repository>]`
  and a proposal section without the `### Repo:` sub-section of a repository the change touches, and
  warns on groups out of that order.
- Implementation happens in `repos/<name>`, on a branch named after the ticket key, with one pull
  request per repository. In the hub, `tasks.md`, `.espec.yaml` and `pull-request.md` change on a
  branch of the same name, the **hub change branch**. When the task groups of a repository are done,
  implementation commits them there and pushes the branch before asking for review: a reviewer reads
  only what was pushed. `pull-request.md` keeps one `##` block per code pull request, naming the
  repository; that block is the code pull request's description.
- Every code pull request links the change where it will not move: the spec pull request (the hub
  pull request that approved the tech proposal) and the change folder at a fixed commit of the
  default branch, such as the one that merged the spec pull request:
  `<hub URL>/tree/<commit>/espec/changes/<change-name>`. Never `tree/main/...`: `/espec:archive`
  moves the folder to `espec/changes/archive/YYYY-MM-DD-<change-name>/` and that link breaks.
- Review runs `/espec:review <code pull request URL> <change-name>`. It reads the change folder from
  the hub change branch when that branch is ahead of the default branch, otherwise from the default
  branch, and takes the repository's block of `pull-request.md` from the code pull request's
  description when the hub has none yet. The tour runs from `repos/<name>` against
  `origin/<branch>`. Each code repository keeps a `.diffcompass.json` copied from
  `espec/templates/code-repo.diffcompass.json`.
- Archive runs on the hub change branch after every code pull request of the change is merged, so
  the checked tasks and `pull-request.md` reach the default branch with the archive.
- Cloud coding agents and pull request reviewers that run inside one repository cannot see the
  hub or `repos/`. Run the espec commands from a local hub checkout.

## Related repositories (`related_repos:` in `config.yaml`)

The code a feature touches does not always live in this repository: the backend behind an app, a
shared library, the other platform. `related_repos:` lists those repositories, each with a line on
what it holds. They are read-only context: no command changes them, opens a pull request in them or
plans tasks for them. A repository whose code the changes defined here also change belongs in a spec
hub instead (above). `espec/bin/espec repos` clones or fast-forwards each into `repos/<name>`, which
is gitignored, beside the spec hub's.

- **Where the code is read.** This repository's own code (in a spec hub, the repositories under
  `repos:`), and `repos/<name>` for each related repository. When a clone is missing, read the code
  through a tool that reaches the code host (a GitHub MCP server, the `gh` CLI), read-only, or ask the
  user to run `espec/bin/espec repos`. Say which repositories you could not read. Never guess what
  code you did not read.
- **Feature definition.** In a coding assistant, `/espec:feature-definition` reads the code to learn how
  the product behaves today, where the feature touches it: the screens and flows, the rules, limits,
  roles, states and messages that already exist. It uses what it finds to propose answers for the
  person to confirm, to propose edge cases and out-of-scope items, and to point out where the
  definition contradicts today's behaviour. **The product boundary** holds for all of it: the
  definition says what the product does, never how. It never names a repository, a file, a class, a
  function, an endpoint, a table, a service or a library, and never describes how today's behaviour
  is built. "An export over 10,000 rows fails today", not "ExportService throws above MAX_ROWS".
  What the code does today is a fact to confirm, not a decision: product decides what the feature
  does, and the code read is said in the chat, not written in the definition.
- **Assessment and tech proposal.** `/espec:assess` and `/espec:tech-proposal` read the related
  repositories the change depends on, cite their code as `repos/<name>/...`, and name each
  dependency on one of them among the dependencies outside the repository, with its owner.

## Working with AI

espec runs on AI assistants. These rules hold whichever one is used.

- **A person answers for every artifact.** The author of a pull request answers for code and text an
  assistant wrote as for their own. Approvals are given by named people: the Approved line of a
  proposal, a code review, an acceptance, the declaration of an urgent change. An assistant never
  gives one and never records one nobody gave.
- **Nothing sensitive goes in.** No secret, credential, personal data or production data in a prompt,
  a ticket, a spec, a test or an example. Scenarios and tests use invented data. An assistant that
  finds a secret says where it is, never what it is.
- **Only the tools the organisation approved**, with the accounts it provides. `project.md` names them
  under AI use, with the data that must never be given to an assistant and who to ask. `ai.allowed`
  in `config.yaml` narrows them for this project (**Allowed AI assistants**).
- **A claim is not evidence.** "Tests pass", "nothing else uses it" and "the dependency exists" are
  checked: the test ran in this session, the search was made, the package was looked up. Coverage
  reports are computed from the files.
- **A dependency an assistant suggests is reviewed like any other**: that it exists under that name,
  who maintains it, its licence. Code is not pasted from a source whose licence is unknown.
- **Access is read-only unless asked.** An assistant reads a ticket, a design or a repository it can
  reach. It writes to one only when a person asks for that write. The status of a ticket is the one
  standing exception: the project asks for it once, with `tickets.move`, and **Ticket status** says
  exactly which move each command makes. The flag removal ticket is no exception: it is shown with
  the archive plan and created by the user's choice to archive.

## Measuring the process

`/espec:archive-clean` ends its report with a **Process health** section, computed from the
`.espec.yaml` files of the changes archived since the previous report and of the active ones. It
counts; it does not judge.

- Changes archived, by kind and by lane, and the median number of days from `created` to `archived`.
- Urgent changes, and how many passed their `catch_up_by` before the paper was written.
- Changes archived without acceptance, with open tasks, or without syncing their deltas.
- Success metrics: met, partly met, not met, not measured, and reviews that are overdue.
- Changes not live for everyone yet, with the oldest.
- Changes cancelled, and active changes that have not moved for more than thirty days, by status.

Read the trend from one report to the next, with the team. These are signals about the process, never
a ranking of people, and none of them is a target: a lane used more or a median that drops is a
question to ask, not a result to reward.

## Guardrails for AI assistants

- Before any command or edit under `espec/`, read `ai.allowed` in `config.yaml`. When it lists
  assistants and the one you are running in is not among them, say so, name the allowed ones and stop
  (**Allowed AI assistants**).
- Phase 1 writes product language only. Push back on how. Record forced hows under `FT-n`.
- Phase 1 always asks the feature flag question and never answers it for product. It builds a
  prototype when the feature has screens and no designs, and never records a validation nobody did.
  It never marks Analytics Complete, Not needed or In parallel on its own: a named person does.
- A bug report is not a shortcut around a feature definition, and a feature definition is not the
  form for a bug. Say which one the input is, and ask once when it is not clear.
- Phase 2 writes planning artifacts only. Never edit application code during a tech proposal.
- Phase 2 builds on the technical assessment. Read it before writing, carry what it raised into the
  proposal, and never treat a dependency as confirmed because the code calls it.
- Phase 3 implements what the specs and tasks say. When a task needs more than the spec describes,
  or you are tempted to narrow, defer or simplify specified behaviour, stop and surface it. Never
  silently reduce scope. Only check a task when its behaviour is fully implemented and verified.
  An accepted change to the design sets the proposal back to In review and waits for approval.
  Security validation runs only with access to the tool; without it the pull request says skipped,
  never passed.
- Phase 4 never deletes a spec without evidence and confirmation, and never records an acceptance or
  a metric outcome that a person did not give.
- Never pick a lane. The small lane is proposed by the author and accepted by the reviewer; the
  urgent lane is declared by a named person. Say when a change does not meet its lane's conditions,
  and never present a tight date as an emergency.
- Inspect commands and the technical assessment are read-only. They never edit the text of the
  ticket, `feature.md`, the proposal, specs, tasks or code, and they save a report only when asked. The
  assessment names what exists and what the options are; it decides nothing, and code evidence never
  confirms another team's commitment.
- The status of a ticket is moved as **Ticket status** says and no other way: one move, to the
  name the project gave that status, reported on the last line. Never guess a status the board does
  not have, never move a ticket backwards past another command's work, and never move anything when
  `tickets.move` is `disabled`. A description or a comment still goes to a ticket only on a yes.
- Always read `project.md` and `config.yaml` for project context and rules before writing. Apply them;
  do not paste them into artifacts.
- Re-read artifacts from disk before building on them. Humans edit them between steps.
- Implementation starts in a new chat or session, never in the one that wrote or discussed the
  proposal. The approved files are its only input; leftover conversation biases the code.
- When a ticket system is reachable (an MCP server, a browser tool, or a pasted body), prefer the ticket
  as the source of truth for `feature.md`. Keep the ticket and `feature.md` identical from `# Feature:`
  down; when they differ, show the diff and ask which one wins. The comparison runs wherever a command
  starts from `feature.md`: the tech proposal, its inspection, the start of every implementation run,
  the code review and the archive. Scope that changed on the ticket after approval is a tech proposal
  update, reviewed again, never something to build from a comment.
