<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/espec-dark.svg">
    <img src="assets/espec-light.svg" alt="espec, Enterprise Spec Driven Development" width="560">
  </picture>
</p>

<p align="center">
  <strong>Spec-driven development for enterprises where different functions have different AI access.</strong>
</p>

<p align="center">
  <a href="https://mindera.github.io/Enterprise-Spec-Driven-Development/"><strong>Website</strong></a>: install, step by step use, and why espec
</p>

<p align="center">
  <a href="./VERSION"><img alt="Version: v1.0.56" src="https://img.shields.io/badge/version-v1.0.56-orange.svg?style=flat-square"></a>
  <a href="./LICENSE.md"><img alt="License: Sustainable Use 1.0" src="https://img.shields.io/badge/License-Sustainable%20Use%201.0-blue.svg?style=flat-square"></a>
  <img alt="Developers: GitHub Copilot, Claude Code, Codex or any coding agent" src="https://img.shields.io/badge/Developers-Copilot%20%C2%B7%20Claude%20%C2%B7%20Codex%20%C2%B7%20any%20agent-24292f?style=flat-square">
  <img alt="Rovo" src="https://img.shields.io/badge/Product-Rovo-0052cc?style=flat-square">
  <img alt="M365 Copilot" src="https://img.shields.io/badge/Product-M365%20Copilot-5b5fc7?style=flat-square">
  <img alt="Product: Gemini or any AI chat" src="https://img.shields.io/badge/Product-Gemini%20%C2%B7%20any%20chat-4285f4?style=flat-square">
  <img alt="Plain Markdown" src="https://img.shields.io/badge/Specs-plain%20Markdown-2ea44f?style=flat-square">
</p>

```text
→ what and why before how
→ product owns the problem, engineering owns the solution
→ the ticket is the hand-off
→ one spec, any AI
→ plain Markdown, living in the repo
```

<p align="center">
  <img src="assets/espec-workflow.gif" alt="The espec workflow: Product defines the feature in Rovo or M365 Copilot, or with one command in GitHub Copilot, answers the feature flag question and validates a prototype when there are no designs. The ticket is the hand-off where both streams join, with an optional analytics follow-up before the readiness check. Engineering checks, assesses, proposes, implements, reviews and archives in GitHub Copilot" width="800">
</p>

## Built for the enterprise

In a large organisation AI access is not uniform. Developers and QA get a coding assistant: GitHub
Copilot, Claude Code, Codex or another. Product Managers and Designers often get Atlassian Rovo,
Microsoft 365 Copilot or Gemini instead, and sometimes a coding assistant too. Nobody has one
assistant that spans Confluence, Jira and the codebase.

espec is not tied to any of them. The examples on this page use GitHub Copilot, Rovo and M365
Copilot, but every prompt is plain Markdown: Claude, Codex, Gemini, Cursor or any other assistant
runs the same flow and writes the same ticket ([other assistants](docs/roles-and-tools.md#any-other-ai-assistant)).

**Enterprise Spec Driven Development**, `espec` for short, accepts that. Each function uses the AI it has, and the work moves
between them as a **ticket** written in a fixed format any assistant can read. Product starts in
either tool; both streams join on the ticket, where engineering takes over. Product writes the
*what* and the *why*. Engineering writes the *how*, builds it, and folds the result into a living set
of specs that the next feature starts from.

| Role | AI tool | What they produce |
|------|---------|-------------------|
| Product Manager | Rovo, M365 Copilot, Gemini, any AI chat or a coding assistant | Feature definition in a Jira, GitHub or Azure Boards ticket |
| Designer | Rovo, M365 Copilot, Gemini, any AI chat or a coding assistant | UI design section of that ticket, from Figma |
| Developer | GitHub Copilot, Claude Code, Codex or any coding agent | Tech proposal, specs, tasks, code |
| QA | GitHub Copilot, Claude Code, Codex or any coding agent | Test strategy input, verified scenarios |

## See it in action

```text
PM, in Rovo:    @espec Feature Definition  Define a new feature with me
Agent:          What problem are we solving, and for whom? What happens if we do nothing?
PM:             Finance can't get invoices out of the app. Use the nightly batch job for it.
Agent:          "Use the nightly batch job" looks like implementation detail. Could we say
                "the export must be ready within 10 seconds" instead? Or force it in?
PM:             Force it. Finance monitors that job already.
Agent:          Noted as ⚠️ FT-1 with your reason. Now, the second use case...
                ...
                Edge cases. UC-2 promises the file in two minutes: what does the user see
                if it is still preparing at minute ten? And if an invoice is paid while
                the file is prepared, which version goes in it?
                ...
                Must this be merged before users may see it? Behind which flag?
PM:             Yes, a new one. Design partners first, and support can turn it off.
Agent:          Readiness check: all ✅. Status: Ready for tech proposal.
                Paste this into BILL-142.

Or, with GitHub Copilot, one command in a local clone for the definition and its design:
PM:               /espec-feature-definition BILL-142
Copilot:          ...the same interview, then: the definition links 3 Figma frames. Read them.
                  The export dialog shows progress, but no frame shows a failed export.
                  What does the user see? Proposed EC-9 and AC-13. Confirm?
                  ...
                  Write the description to BILL-142? The local change folder is not committed.

Dev:              /espec-inspect-feature-definition BILL-142
Copilot:          Readiness: every line ✅. No how outside the forced notes. Every UC and EC has
                  an AC. Feature flag answered: new, shared with nothing.
                  Verdict: Ready for tech proposal (0 blocking, 6 advisory).
                  Among them: can a running export be cancelled? What if access is revoked
                  mid-export?
                  Comment ready to post on BILL-142.

Dev:              /espec-assess BILL-142
Copilot:          Read 13 ACs and 7 constraints against main. Exists today: filters, entity
                  access, saved views, a job queue, an EU bucket, pre-signed URLs, an audit
                  log. Nothing writes CSV. No export flag exists yet and nothing else would
                  sit behind it. FT-1 (nightly batch, 02:00 UTC) cannot meet the
                  10-second outcome: keep it and rephrase AC-1, or override it with exports
                  on the same Ops dashboard. 4 dependencies to confirm: platform, finance
                  ops, audit owner, release manager. 1 spike: 50,000-row stream in close week.
                  Outcome: Further discovery required (1 blocking, 4 advisory).
                  Comment ready to post on BILL-142.
                  Ticket: BILL-142 moved from In technical assessment to Further
                  discovery required.

Team:             Refinement. Product accepts overriding FT-1 with exports on the Ops
                  dashboard; the owners confirm the dependencies; the spike runs.
Dev:              /espec-assess BILL-142
Copilot:          Supersedes the earlier assessment: FT-1 decided by product, dependencies
                  confirmed, spike passed. Outcome: Ready for tech proposal.

Dev:              /espec-tech-proposal BILL-142
Copilot:          Imported BILL-142 → espec/changes/bill-142-invoice-csv-export/feature.md
                  Builds on the assessment: FT-1 decided, 4 dependencies confirmed by name.
                  ✓ tech-proposal.md   architecture, APIs, data model, 3 decisions
                  ✓ specs/invoice-export/spec.md   7 requirements, 23 scenarios
                  ✓ tasks.md           40 tasks in 6 groups
                  FT-1 overridden: nightly batch misses the 10 second outcome; async job
                  with status in the same ops dashboard. 1 question for product (not blocking).

QA:               /espec-inspect-tech-proposal bill-142-invoice-csv-export
Copilot:          Ticket and feature.md identical. 25 product ids traced to scenarios, tasks
                  and QA lines. FT-1 reviewed. 3 decisions with alternatives.
                  Verdict: Not yet (2 blocking). The exports list only shows 24 h, so the
                  Expired state can never appear. The Q4 code freeze has no home in Rollout.
Dev:              /espec-tech-proposal bill-142-invoice-csv-export
Copilot:          Updated: 48 h list window, Timing bullet under Rollout.
QA:               /espec-inspect-tech-proposal
Copilot:          Verdict: Approve (0 blocking, 5 advisory).

Dev:              /espec-implementation
Copilot:          Working on task 1.1: export job entity and migration ... ✓
                  ... 40/40 tasks complete.
                  ✓ pull-request.md   summary, proposal vs implementation, every AC → file and test
                  gh pr create --body-file espec/changes/bill-142-invoice-csv-export/pull-request.md

Dev:              /espec-archive
Copilot:          Synced invoice-export (new) and invoice-list (1 modified).
                  Archived to espec/changes/archive/2026-10-24-bill-142-invoice-csv-export/
                  Release note ready to post on BILL-142.
```

## The four phases

| # | Phase | Command | Who | Output |
|---|-------|---------|-----|--------|
| 1 | **AI Assisted Feature Definition** | `/espec:feature-definition`, then `/espec:assess` | Product, Design, then a developer | Ticket: why, what, use cases, edge cases, out of scope, acceptance criteria, the feature flag. A prototype when there are no designs. An assessment comment: Ready for tech proposal or Further discovery required |
| 2 | **Tech Proposal** | `/espec:tech-proposal` | Developers, QA | `tech-proposal.md`, delta specs, `tasks.md` |
| 3 | **Implementation** | `/espec:implementation` | Developers, QA | Code and tests, tasks checked off, PR description |
| 4 | **Archive** | `/espec:archive` · `/espec:archive-clean` | Developers | Main specs updated; a ticket to remove the feature flag; outdated specs purged or corrected |

**Phase 1** starts in product language only. It asks for every use case and an explicit out of
scope, and it hunts for edge cases instead of waiting for them: what the user sees at every step
while it loads, fails, times out, is interrupted or is repeated, then a list from empty data to
undo. What it rules out is written down with why, so nothing is skipped silently. In a coding assistant the same command then reads the Figma frames and asks how
the design behaves, so the definition and its UI design come out of one run. When a *how* slips in, it asks you to rephrase it as an outcome. If you insist,
it is recorded as a ⚠️ **forced technical note** that engineering must accept or override, with a
reason, in the tech proposal. It ends with a developer's technical assessment of the ticket against
the code, so product decides scope with the facts before anyone designs.

Three things are settled before a definition leaves phase 1:

- **The feature flag.** Every definition says whether the feature ships behind a flag, which one,
  and what else is released behind it. The readiness check and the assessment both verify it. When
  the change is archived, a ticket for removing the flag it created is opened.
- **A prototype, when there are no designs.** Phase 1 builds one page to click through, and the
  product owner validates the feature on it with a user before it moves on.
- **The analytics follow-up, when the project turns it on.** `analytics.follow_up: enabled` sends a
  ticket to the Analytics team after the definition, and the feature waits for their answer before
  the readiness check. One ticket can skip it, or go on without it, by saying so.

**Phase 2** is the deep dive: architecture, APIs, data model, technology decisions with alternatives,
a traceability table from every product id to a spec scenario and a task, a test strategy for QA, and
questions for product that go back on the ticket. Bugs take the same path with less paper: a bug
report in place of the definition, written by whoever found the bug, no assessment, and a shorter
proposal that names the root cause.

Two lanes keep the process honest when the full path is too much. A **small** change (a label, a
default, a limit) takes a short definition and proposal and one pull request, approved once. An
**urgent** fix ships first and writes its record within a week: `espec validate` fails after that
date. A pull request that changes no behaviour says so in one line. See
[Small and urgent changes](docs/guides/lanes.md).

**Phase 3** generates the code from the tech proposal and specs, one task at a time, and never
narrows scope silently. It ends with a pull request description a reviewer can read without opening
the code: what was built, where it differs from the proposal and why, and how it was verified. On a
mobile app it first runs a security validation against OWASP MASVS, fixes what the change introduced
and puts the rest on the pull request as an alert. On any repository it runs the security checks the
project lists in `config.yaml`, and every proposal states its security and privacy impact first. The reviewer then runs `/espec:review`, which walks
the diff with [DiffCompass](https://mindera.github.io/diffcompass/): it reads the change folder and
flags code that drifts from the proposal.

**Phase 4** folds the change into the main specs, which describe the code on the main branch. Merged
is not live, so each archived change records where it is live (a flag still off, a staged rollout, a
store release in review), and a change that is switched off or reverted has a recipe that never edits
the specs by hand. It closes the loop with product first: phase 3
ends with an acceptance request on the ticket, the archive waits for product's "Accepted", and every
success metric in the definition gets a date on which someone reads the number. The definition states
them so a script can read them: objective and KPI, ROI, each success metric (`SM-n`) with its source,
baseline, target and date, the guardrails that must not get worse (`GM-n`), and the A/B test or
staged rollout that tells the effect apart. `espec metrics` prints them as JSON for that automation. `archive-clean` goes
further: it searches the specs for anything the code no longer does, proposes keep, update or purge
with evidence, applies what you confirm, and lists the changes whose metrics are due for review. The technology
decisions of every archived change go into one decision log, so the next proposal builds on them
instead of deciding again.

Three read-only commands check the work inside the phases, two at the end of phase 1 and one at the
end of phase 2: they write no text, and the first two move the ticket to the status of their
result. `/espec:inspect-feature-definition` checks a ticket
for missing information before engineering starts: hows outside the forced notes, use cases and edge
cases with no acceptance criterion, edge cases nobody thought of, criteria that cannot be tested, a
feature flag question left open, a prototype nobody validated, an analytics answer still awaited.
`/espec:assess` reads the ticket against the code before the tech proposal: what exists today, with
file paths, which specs the feature touches, whether the feature flag answer holds, dependencies on
other teams listed as unconfirmed with an owner to ask, alternatives with their consequences for product, criteria that cannot be met as
written, and the spikes worth running. It ends with Ready for tech proposal or Further discovery
required. `/espec:inspect-tech-proposal` checks a proposal against its ticket before approval: every
product id traced to a scenario, a task and a QA line, every forced note answered, every constraint
with a home, everything the assessment raised followed up, no blocking question open. All three end with a verdict and a comment ready to paste on
the ticket.

In GitHub Copilot and Claude Code the commands are typed with a dash (`/espec-tech-proposal`),
because prompt file names cannot contain a colon. In Codex, Cursor or any other coding agent, ask it to
follow the prompt file: `Follow .github/prompts/espec-tech-proposal.prompt.md for BILL-142`. In Rovo
and M365 Copilot, phase 1 is an agent you @-mention; in Gemini or any other chat, a prompt you paste.

## On the board

The same steps, seen from the ticket system: one column per status and the espec step behind each
move. Once you turn the moves on, the commands make them themselves, through the ticket system's
MCP server, and say so on the last line of their reply. Until then each command says which move to
make. Three lines of `espec/config.yaml` fit it to your board:

```yaml
tickets:
  board: Billing delivery        # the board the flow is mapped on
  move: enabled                  # disabled, as a new project starts: the commands print the move
  columns:                       # your column names, per command. Two statuses can share one
    assess:
      started: Refinement
      further_discovery: Refinement
      ready: Ready for dev
```

The statuses, what each means and how the moves are guarded: [On the ticket board](docs/workflow.md#on-the-ticket-board).

<p align="center">
  <img src="assets/espec-jira-board.gif" alt="The espec steps as a Jira board with one column per status: Draft, Waiting for analytics, Ready for tech proposal, In technical assessment, Further discovery required, Assessed and ready for tech proposal, Tech proposal in review, In progress, Ready for acceptance, Accepted / Ready for release and Done / Released. The ticket BILL-142 moves from column to column, and each column shows who moves the ticket there and the espec command behind the move" width="800">
</p>

## Code review

Code review is integrated with [DiffCompass](https://mindera.github.io/diffcompass/), a local,
agent-led walkthrough of a pull request in the browser. The reviewer runs `/espec:review` and gets a
guided tour of the diff that already knows the change folder: the tech proposal, the delta specs, the
tasks and `pull-request.md`. When DiffCompass is not installed yet, the command offers to install it.

<p align="center">
  <a href="docs/guides/07-code-review.md"><img src="assets/diffcompass-demo.gif" alt="DiffCompass tour of a pull request: Briefing, guided tour, diagrams, dry runs and findings" width="800"></a>
</p>

```text
Reviewer:         /espec-review 1234
Copilot:          Reviewing: pull request 1234. Change: bill-142-invoice-csv-export.
                  pull-request.md complete and matches the pull request body. 40/40 tasks checked.
                  Running: diffcompass pr 1234 --open
```

- **Primed with the change folder.** `espec init` adds `.diffcompass.json` at the repository root. It
  tells the tour agent to read the change folder before explaining code and to order the tour by
  **How to review** in `pull-request.md`: entry points, then the core, then tests.
- **Flags spec drift.** Findings include a `spec-drift` category: code that differs from the tech
  proposal or the delta specs without a row in **Proposal versus implementation**, behaviour no
  acceptance criterion or scenario describes, a named test missing from the diff, and any edit to
  `espec/specs/` outside an archive.
- **Feedback lands on the pull request.** Ask the tour questions as you go and leave line comments.
  Approval still happens in the pull request.
- **Optional.** `review.tool: diffcompass` in `espec/config.yaml` turns it on. Set `none` to review
  by hand from `pull-request.md`.

See [Step 7: Code review](docs/guides/07-code-review.md) for the two-pass review and what to decide on
each finding.

## Security validation

Mobile apps get a security validation before the pull request description is written. The
implementation step runs
[AI Mobile Security Assessment](https://github.com/Mindera/AI-Mobile-Security-Assessment), a static,
evidence-backed assessment of Android, iOS and Kotlin Multiplatform code against OWASP MASVS, where
every finding cites a file and line.

```text
Copilot:          Security validation: android detected. Running msa assess on the repository.
                  2 findings in files this change touches: D01 SessionStore.kt:10, D06 HttpClient.kt:36.
                  Added S.1 and S.2 to tasks.md. Fixing S.1...
                  Second run: 0 findings in this change, 3 pre-existing.
                  ⚠️ Security findings: pre-existing, not from this change. Report saved as
                  security-report.md.
```

- **Optional, by access.** The tool's repository is private. The step runs only when the signed-in
  GitHub user can read it; otherwise the pull request says "Security validation skipped" and nothing
  is attached. Set `security.tool: none` in `espec/config.yaml` to turn it off.
- **Fixes what the change caused.** A finding in a file the diff touches becomes a task in a
  `## Security` group of `tasks.md`, is fixed, and is checked when a second run no longer reports it.
  Pre-existing findings are reported, not fixed in the change.
- **Alert on the pull request.** Findings left: `pull-request.md` carries an alert, one row per
  finding and the report, saved as `security-report.md` in the change folder. The alert reads
  "⚠️ Security findings: fix before merge" while a finding sits in a file the change touches: the
  reviewer treats it as a change request, and the DiffCompass tour flags it. When only pre-existing
  findings are left it reads "⚠️ Security findings: pre-existing, not from this change". No findings:
  one line, "Security validation passed".

## How it flows

```mermaid
flowchart LR
  subgraph productA [Product · Rovo or M365 Copilot]
    PMA[Product Manager] -->|defines what and why| FDA[Feature definition agent]
    DSA[Designer] -->|adds experience from Figma| FDA
  end
  subgraph productB [Product · GitHub Copilot, nothing committed]
    PMB[Product Manager, Designer] -->|/espec:feature-definition, definition and UI design| FDB[Local feature.md]
  end
  FDA -->|ticket| T[(Jira / GitHub issue)]
  FDB -->|ticket| T
  T -.->|analytics follow-up, when enabled| AN[Analytics team]
  AN -.->|what to measure| T
  subgraph eng [Engineering · GitHub Copilot]
    T -->|/espec:inspect-feature-definition| RC[Readiness check, streams join]
    RC -->|/espec:assess| AS[Technical assessment]
    AS -->|/espec:tech-proposal| TP[Tech proposal + specs + tasks]
    TP -->|/espec:implementation| CODE[Code and tests]
    CODE -->|/espec:archive| SPECS[(espec/specs)]
    SPECS -.->|read by next proposal| TP
    SPECS -->|/espec:archive-clean| SPECS
  end
  AS -.->|assessment comment| T
  TP -.->|questions for product| T
  CODE -.->|release note| T
```

## Quick start

### Engineering

```bash
git clone https://github.com/Mindera/Enterprise-Spec-Driven-Development.git ~/espec
```

```bash
~/espec/bin/espec init /path/to/your/repo
```

Then fill in `espec/project.md` and `espec/config.yaml`, commit, and restart your IDE so GitHub
Copilot picks up the prompt files. Type `/espec-` in Copilot Chat to see the commands. GitHub
Copilot CLI and Claude Code get the same commands from the wrappers in `.claude/commands/`. Codex,
Cursor, Gemini CLI or any other coding agent runs a prompt file under `.github/prompts/` when you ask
it to follow one, and finds the espec rules on its own through the root `AGENTS.md`, `CLAUDE.md` and
`GEMINI.md`, which `init` and `update` keep an espec block in. To limit which assistants a project
uses, list them under `ai.allowed` in `espec/config.yaml`; empty allows any your organisation
approved. Windows users run `bin\espec.ps1` with the same arguments.

Your repo also gets its own copy of the validator in `espec/bin` and a GitHub Actions workflow that
runs it on every pull request, so format rules are checked without any dependency
on this toolkit. Then name your tech proposal approvers in CODEOWNERS
([engineering setup, step 5](docs/guides/setup-engineering.md#step-5-protect-approval-and-the-main-specs)).
To pin a version, check out its tag (`git -C ~/espec checkout v1.0.56`) before `init` or `update`.

### Product and design

Three ways to start, one ticket at the end:

- **Rovo or M365 Copilot.** Open [`product-ai/`](product-ai/), pick `rovo/` or `m365-copilot/`, and
  create the two agents from the files there. Each file holds the name, description, starters and the
  instructions to paste.
- **Gemini, ChatGPT, Claude or any other chat.** No agent builder? Paste a prompt from
  [`product-ai/prompts/`](product-ai/prompts/) into the chat you have. It ends with the same
  definition.
- **A coding assistant.** With GitHub Copilot, Claude Code or another coding agent, clone the
  repository engineering set up and run `/espec-feature-definition`:
  one command interviews for the definition, then reads the Figma frames into its UI design. Commit
  nothing: the ticket is the hand-off
  ([setup](docs/roles-and-tools.md#github-copilot-product-managers-designers)).

Whichever way, add the ticket templates (feature definition, bug report and epic) from
`product-ai/ticket-templates/` to Jira or Azure Boards. A GitHub repository has its issue templates
from `espec init`. Done.

<details>
<summary><strong>What do the specs look like?</strong></summary>

Plain Markdown. Requirements with concrete scenarios, no syntax to learn.

```markdown
## ADDED Requirements

### Requirement: Export current filter
The system SHALL export the invoices matching the active list filters as a CSV file.

#### Scenario: Successful export
- **GIVEN** a finance user with 1,200 invoices matching the current filter
- **WHEN** they choose Export
- **THEN** a CSV with 1,200 rows is available for download within 10 seconds
- **AND** the file name includes the filter summary and the export date
```

At archive time the delta is merged into `espec/specs/invoice-export/spec.md`, which the next tech
proposal reads. Browse the [worked example](examples/) for a full change, phase by phase.

</details>

## What gets created

```text
your-repo/
├── .diffcompass.json                      # Code review tour settings: read the change folder first
├── .markdownlint-cli2.yaml                # Optional markdownlint settings that skip the managed files
├── .claude/commands/espec-*.md            # The same commands for GitHub Copilot CLI and Claude Code
├── .github/
│   ├── copilot-instructions.md            # Repo-wide rules for Copilot
│   ├── prompts/espec-*.prompt.md          # The five commands, the assessment, two inspections, review, the design step, baseline
│   ├── instructions/espec.instructions.md # Format rules applied to espec/**
│   ├── workflows/espec-validate.yml       # CI: validates changes and specs on every pull request
│   ├── ISSUE_TEMPLATE/feature-definition.md
│   ├── ISSUE_TEMPLATE/bug-report.md
│   ├── PULL_REQUEST_TEMPLATE/espec-spec-change.md # For tech proposal and archive pull requests
│   └── PULL_REQUEST_TEMPLATE/espec-urgent-fix.md  # For an urgent fix: who declared it, how to roll back
└── espec/
    ├── AGENTS.md                          # The rules every command reads, and the index of the rest
    ├── rules/                             # One file per topic: formats, lanes, ticket status, archive, reports
    ├── LICENSE.md, .toolkit-version       # The toolkit's licence and the version you run
    ├── project.md                         # Your stack, teams, traps
    ├── config.yaml                        # Ticket system, review and security tools, rules, archive settings
    ├── specs/<capability>/spec.md         # The system as it is today
    ├── decisions.md                       # Technology decisions, one row each, written at archive
    ├── changes/<change-name>/             # feature.md · tech-proposal.md · specs/ · tasks.md · pull-request.md
    │   ├── prototype/                     # Phase 1, only without designs: a page to validate the definition
    │   ├── security-report.md             # Mobile apps: the security findings, only when there are some
    │   └── inspections/                   # The assessment the proposal builds on; other reports on request
    ├── changes/archive/                   # Finished changes and clean-up reports
    ├── templates/                         # Blank files the commands start from
    └── bin/                               # The espec CLI: validate · sync · health · pr-check and more, no toolkit needed
```

## Docs

- [Step-by-step guides](docs/guides/README.md) · setup for engineering and product, then one walkthrough per step
- [Workflow](docs/workflow.md) · the end-to-end flow and hand-offs
- [Commands](docs/commands.md) · every command, input and output
- [Conventions](docs/conventions.md) · formats, delta operations, archive rules
- [Roles and tools](docs/roles-and-tools.md) · setup per role
- [Spec hub](docs/guides/setup-spec-hub.md) · specs in one repository, code in several, when they cannot live together
- [FAQ](docs/faq.md)
- [Worked example](examples/) · an invoice export, from ticket to archived spec, then a bug, a small change and an urgent fix
- [Changelog](CHANGELOG.md) · what changed in each version, and what to do when you update

## Support and contributing

Questions, bugs and ideas go to [GitHub Issues](https://github.com/Mindera/Enterprise-Spec-Driven-Development/issues).
Pull requests are welcome. Keep the README simple and the prompts shorter than the documents they
produce.

The current version is **v1.0.56**, kept in [`VERSION`](VERSION). Every change bumps the last number
(`vX.Y.Z` → `vX.Y.Z+1`) and adds an entry to the [changelog](CHANGELOG.md); every version merged to
`main` is tagged and released. See [`AGENTS.md`](AGENTS.md) for the rules every contributor and every
AI assistant follows.

## License

[Sustainable Use License 1.0](LICENSE.md). Free to use and modify for your own internal business,
non-commercial or personal purposes, and to share free of charge for non-commercial purposes. You may
not sell it or offer it as a paid service, and modified copies must say they were modified. `init`
copies the licence into every repository it sets up, at `espec/LICENSE.md`.

---

<sub>GitHub Copilot is a trademark of GitHub, Inc. and Microsoft Corporation. Microsoft 365 Copilot is a trademark of Microsoft Corporation. Rovo is a trademark of Atlassian Pty Ltd. Claude is a trademark of Anthropic, PBC. Codex and ChatGPT are trademarks of OpenAI. Gemini is a trademark of Google LLC. Cursor is a trademark of Anysphere, Inc. Enterprise Spec Driven Development is an independent project and is not affiliated with, sponsored by, or endorsed by GitHub, Microsoft, Atlassian, Anthropic, OpenAI, Google or Anysphere.</sub>
