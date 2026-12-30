# espec conventions

This folder holds the product and technical specifications of this repository, in plain Markdown.
Read this file before creating, editing, archiving or cleaning anything under `espec/`. It holds the
rules every command needs. The rest is in the topic files under `rules/`: **Where the rules are**
says which one to read for what you are about to do.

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

## Where the rules are

The rules are this file and the topic files under `espec/rules/`. A command reads this file, then
the topic files its prompt names, before its first step. A section named in bold anywhere in espec
(**Ticket status**, **Lanes**) that is not in this file is in the file this table gives. Read that
file before you act on the section, in a command or outside one. Never act on a rule from memory of
another project: the files are the rules.

| File, under `espec/` | Sections | Read it when |
|----------------------|----------|--------------|
| `rules/feature-definition.md` | Feature definition format, Feature flag, Prototype, Measuring success | Writing, importing, inspecting or assessing a feature definition |
| `rules/epics.md` | Epics | The work is an Epic, or the ticket is one |
| `rules/analytics.md` | Analytics follow-up | `analytics.follow_up` in `config.yaml` is `enabled`, or a definition has an Analytics section |
| `rules/bugs.md` | Bug fixes, Bug report format, What each phase does differently | The ticket or the change is a bug |
| `rules/tech-proposal.md` | Tech proposal format, Tasks format | Writing, inspecting or implementing a tech proposal and its tasks |
| `rules/splitting.md` | Size, splitting and dependencies | A change may be too large, or names `depends_on` |
| `rules/specs.md` | Spec format, Delta spec format | Reading or writing a main spec or a delta |
| `rules/pull-request.md` | Pull request description format, Reviewing the code | Writing `pull-request.md`, or reviewing the code |
| `rules/security.md` | Security validation | Implementing in a repository with a mobile platform |
| `rules/inspect-feature-definition.md` | Feature definition inspection | Running `/espec:inspect-feature-definition` |
| `rules/assessment.md` | Technical assessment report | Running `/espec:assess`, or building a proposal on an assessment |
| `rules/inspect-tech-proposal.md` | Tech proposal inspection | Running `/espec:inspect-tech-proposal` |
| `rules/coverage.md` | Coverage report, Tech proposal coverage, Implementation coverage | Ending `/espec:tech-proposal` or `/espec:implementation` |
| `rules/lanes.md` | Lanes, Small lane, Urgent lane, Code that travels with no change | `.espec.yaml` has a `lane`, someone asks for one, or a pull request carries no change |
| `rules/ticket-status.md` | Ticket status | A command moves a ticket, or prints the move for a person |
| `rules/acceptance.md` | Product acceptance and success metrics, Acceptance, Success metrics, Deferred work and spikes | The last task is checked, and at the archive |
| `rules/release.md` | Merged, live and rolled back, Removing a feature flag, Rolling back | Archiving, rolling out, removing a flag, rolling back |
| `rules/archive.md` | Decision log, Archive rules | Running `/espec:archive` |
| `rules/archive-clean.md` | Archive clean rules, Measuring the process | Running `/espec:archive-clean` |
| `rules/baseline.md` | Baseline rules | Running `/espec:baseline` |
| `rules/repositories.md` | Spec hub, Related repositories | `config.yaml` lists `repos:` or `related_repos:` |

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

Three read-only commands check the work as it moves on. The first two close phase 1: the readiness
check, then the developer's assessment of the definition against the repository. The third runs
before a tech proposal is approved. They write nothing: they print a report and a comment for the
ticket. The status of the ticket is the one thing they move (**Ticket status**).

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
├── AGENTS.md                     # This file: the rules every command needs, and the index of the rest
├── rules/                        # One file per topic: formats, lanes, ticket status, archive, reports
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
└── bin/                          # The espec CLI (copied by init, refreshed by update): validate, new, list, doctor,
                                  # stamp, sync, health, ticket-diff, pr-check, metrics, repos, version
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

## Inspection report formats

Inspect commands and the technical assessment print a report in the chat and never edit anything:
the status of the ticket is the one thing two of them move (**Ticket status**). On
request they save it to `espec/changes/<change-name>/inspections/YYYY-MM-DD-<command>.md`. The tech
proposal files the assessment it builds on there without being asked, so the proposal is reviewed
next to its evidence. A finding is
**Blocking** when it would change scope or observable behaviour, leaves a product id without a
scenario, task or test, or leaves a question open that product must answer. Everything else is
**Advisory**.

## Change lifecycle (`.espec.yaml`)

```yaml
ticket: PROJ-123                 # Jira key or GitHub issue URL
title: Export invoices as CSV
kind: feature                    # feature | bug
lane: standard                   # standard | small | urgent (see Lanes)
status: defined                  # draft | defined | proposed | in-progress | implemented | archived | cancelled
created: 2026-10-20
defined: 2026-10-21              # the day the definition became Ready for tech proposal
proposed: 2026-10-24             # set by /espec:tech-proposal: the day the proposal was written
approved: 2026-10-27             # set by /espec:implementation, from the Approved line of the proposal
implemented: 2026-11-01          # set by /espec:implementation: the day the last task was checked
ticket_hash: 3f9a1c0b7d2e        # set by espec ticket-diff --record: the definition the ticket and feature.md both held
owners:
  product: <name>
  engineering: <name>
  qa: <name>
skip_specs: false                # true only when the main specs need no change
depends_on: []                   # changes this one builds on, on one line: [proj-12-a, proj-15-b]
declared_by: <name>              # urgent lane only: who declared the emergency
catch_up_by: 2026-10-31          # urgent lane only: the date the paper is due
synced: 2026-11-02               # set by espec sync: the day the deltas were applied to the main specs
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
- The dates `defined`, `proposed`, `approved`, `implemented` and `archived` are each written once,
  the first time the change gets there, and are not moved when a change goes back a step. They are
  what `espec health` reads to say where changes wait. A date nobody can vouch for is left out.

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
- **The CLI does the mechanical work.** Formats are checked with `espec validate`, deltas are stamped
  with `espec stamp` and applied with `espec sync`, the ticket is compared with `espec ticket-diff`,
  the process is counted with `espec health`. An assistant runs the command and reports what it
  printed. It does the same work by hand only when the command cannot run, and says so.
- **A dependency an assistant suggests is reviewed like any other**: that it exists under that name,
  who maintains it, its licence. Code is not pasted from a source whose licence is unknown.
- **Access is read-only unless asked.** An assistant reads a ticket, a design or a repository it can
  reach. It writes to one only when a person asks for that write. The status of a ticket is the one
  standing exception: the project asks for it once, with `tickets.move`, and **Ticket status** says
  exactly which move each command makes. The flag removal ticket is no exception: it is shown with
  the archive plan and created by the user's choice to archive.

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
