# Workflow

espec takes a feature from an idea to a living specification in four phases. Product owns phase 1.
Engineering owns phases 2 to 4. The two sides may use different AI tools, so the hand-off between
them is a ticket written in a fixed format that any assistant can read and any human can review.

Product starts in one of three ways. Without a coding assistant, Product Managers and Designers use
the agents in Rovo or M365 Copilot, or paste the same prompts into any other AI chat. With one, such
as GitHub Copilot, they run `/espec:feature-definition`, one command for the definition and its UI
design, in a local copy of the repository and commit nothing. Both streams end with the definition on
the ticket and join at the readiness check, which a developer runs. From there the flow is the same.

Three things are settled before a definition leaves phase 1: whether the feature ships behind a
feature flag and which one, that someone has tried it (on the designs, or on a prototype when there
are none), and, in projects that turn it on, what the Analytics team says must be measured.

The formats and rules live in [template/espec/AGENTS.md](../template/espec/AGENTS.md) and the topic files under
[template/espec/rules/](../template/espec/rules/). This page
explains how the phases connect across roles and tools. For the commands see
[commands.md](commands.md). For the formats see [conventions.md](conventions.md). For a walkthrough of
each step, with setup and common problems, see [guides/README.md](guides/README.md).

## The flow

```mermaid
flowchart TB
  subgraph Product["Product · two streams"]
  subgraph ProductA["Without GitHub Copilot · Rovo or M365"]
    direction TB
    PMA["Product Manager<br/>@espec Feature Definition<br/>what and why, never how, the feature flag"]
    DSA["Designer<br/>@espec UI Design, from the Figma frames,<br/>or a prototype to validate when there are none"]
    PMA --> DSA
  end

  subgraph ProductB["With GitHub Copilot · nothing committed"]
    direction TB
    PMB["Product Manager and Designer<br/>/espec:feature-definition<br/>what and why, never how, the feature flag,<br/>then the Figma frames and a design interview,<br/>or a prototype to validate when there are none"]
  end
  end

  subgraph Ticket["Ticket · Jira or GitHub Issue"]
    direction TB
    TK["Description = feature definition<br/>Status: Ready for tech proposal"]
    AN["Analytics ticket, for the Analytics team<br/>only when analytics.follow_up is enabled"]
    TA["Comment: Technical assessment"]
    TQ["Comment: Questions for Product"]
    TR["Comment: Release note"]
  end

  subgraph Eng["Engineering · GitHub Copilot"]
    direction TB
    RC["Readiness check: /espec:inspect-feature-definition<br/>both streams join here"]
    AS["Phase 1, developer assessment: /espec:assess<br/>what exists, the feature flag, dependencies,<br/>alternatives, spikes"]
    TP["Phase 2: Tech Proposal<br/>tech-proposal.md, delta specs, tasks.md"]
    IM["Phase 3: Implementation<br/>code and tests, tasks checked off"]
    AR["Phase 4: Archive<br/>deltas folded into main specs"]
    MS[("espec/specs/<br/>the system as it is today")]
    AC["archive-clean<br/>keep / update / purge with evidence"]
    RC --> AS --> TP --> IM --> AR
    AR -->|"RENAMED, REMOVED,<br/>MODIFIED, ADDED"| MS
    MS -->|"read before writing deltas"| TP
    MS <--> AC
  end

  DSA -->|"paste as description"| TK
  PMB -->|"write or paste the description"| TK
  TK -.->|"Waiting for analytics"| AN
  AN -.->|"what to measure: Analytics, Complete"| TK
  TK -->|"check, then assess against the code"| RC
  AS -.->|"Ready, or Further discovery required"| TA
  TA -.->|"scope decisions, confirmations"| Product
  TK -->|"import as feature.md"| TP
  TP -.->|"blocking questions"| TQ
  TQ -.->|"answers, description updated"| Product
  AR -.->|"what shipped, what was deferred"| TR
```

Four things to notice:

- The ticket description and `feature.md` are the same text. Product edits the ticket. Engineering
  imports it. When they differ, the AI shows the diff and asks which one wins. The comparison runs at
  the tech proposal, its inspection, the start of every implementation run, the code review and the
  archive, so a ticket edited after approval is seen before it is built on or closed.
- Engineering never edits `espec/specs/` by hand. Main specs change only when a change is archived,
  when archive-clean runs and the user confirms its verdicts, or when `/espec:baseline` writes the
  first spec of a capability that already exists in the code, with evidence and on confirmation.
- The next tech proposal starts by reading the main specs. That loop is what keeps the specs true.
- The analytics loop is optional and sits before the readiness check. While it is open the ticket
  reads Waiting for analytics, and the readiness check does not return Ready. One ticket can skip it
  or go on without the answer, by saying so in its Analytics section.

## Phase 1: AI Assisted Feature Definition

Product owns this phase. It has two steps: product writes the feature definition, then a developer
checks and assesses it against the repository before the tech proposal starts.

### Product writes the feature definition

| | |
|---|---|
| Command | `/espec:feature-definition` |
| Who | The Product Manager writes, and answers the feature flag question. The Designer fills the UI design section from the Figma frames, or from a prototype when there are none. QA reviews edge cases and acceptance criteria. The Analytics team answers the analytics ticket, when the follow-up is on. |
| Tool | Without GitHub Copilot: Rovo or M365 Copilot, with the agents in [product-ai/](../product-ai/README.md). With GitHub Copilot: `/espec-feature-definition` in a local copy of the repository, one command for the definition and its UI design (see below). A developer who starts a feature uses the same command. |
| Inputs | The idea, the research, the available UI designs, the business why, known uncertainties. |
| Outputs | The ticket description in the feature definition format, with the readiness checklist all ✅ and the status set to Ready for tech proposal (the status line in a GitHub issue, the status of the ticket in Jira or Azure Boards). Without designs, a prototype attached to the ticket, validated. With the analytics follow-up on, the analytics ticket and its answer in the Analytics section. In a coding assistant, also a local `espec/changes/<change-name>/feature.md` that Product does not commit. |
| Exit criteria | **Ready for tech proposal** on the ticket: Human aimed summary, Why, What, at least one UC, edge cases, out of scope and acceptance criteria are present, every UC and EC maps to an AC, open questions are answered or accepted as deferred, and no how sits outside the forced notes. The feature flag question is answered, a feature with screens and no designs has a validated prototype, and the analytics follow-up, where it applies, is not waiting. `/espec:inspect-feature-definition` returns Ready for tech proposal. |
| Hand-off | The ticket. Product hands it to engineering when it is sufficiently specified for technical assessment, or when they cannot progress further without engineering input, for example because the desired behaviour depends on capabilities or constraints they cannot assess. |

#### The two streams

| | Without GitHub Copilot | With GitHub Copilot |
|---|---|---|
| Define | `@espec Feature Definition` agent in Rovo or M365 Copilot | `/espec-feature-definition` (Draft, or Import from the ticket) in a local copy of the repository |
| Design | `@espec UI Design` agent, from the Figma frames | The same command, in the same run: it reads the Figma frames, then interviews Product or Design on how the design behaves and which use cases and edge cases each screen serves. `/espec-design-context <change-name>` runs that step alone when the frames arrive later |
| Feature flag | The Feature Definition agent asks, every time | The same command asks, every time |
| Prototype, without designs | The `@espec UI Design` agent prints one page to save, open and attach to the ticket | The same command writes `espec/changes/<change-name>/prototype/index.html` |
| Analytics follow-up | The [analytics follow-up prompt](../product-ai/prompts/analytics-follow-up.prompt.md) writes the analytics ticket, then the Analytics section from the answer | The same command prints the analytics ticket and creates it on a yes |
| Ticket | Pasted, or written by the Rovo agent through Jira actions | Written through the Atlassian or GitHub MCP server on a yes, or pasted |
| Ticket status | Moved by the Rovo agent once it has written the ticket. By hand from M365 Copilot | Moved by the command, on its own, once the ticket holds the definition and `tickets.move` is `enabled` |
| Repository | Untouched | Untouched: the change folder is a local working copy, deleted once the ticket holds the final text |
| Join | A developer runs `/espec-inspect-feature-definition` on the ticket, then `/espec-assess` | The same |

The streams join at the readiness check because both hand over the same thing: the ticket. Engineering
imports from the ticket in either case, so nothing downstream depends on which tool Product used.

This hand-off means **ready for technical investigation**, not necessarily ready for estimation or
implementation. The Product Owner is not expected to establish technical feasibility or identify every
dependency beforehand. That is what the assessment is for.

#### Feature flag

Every feature definition says whether the feature must be merged before users may see it: it ships in
parts, it waits for other tickets of its epic, for a date, a market or an approval, or it needs a
gradual rollout or a way to turn it off. The answer sits under `## Feature flag`: required or not,
with the reason, which flag (an epic released together shares one, and a flag nobody has yet is
`new`), what else is released behind it, what users see while it is off, and who turns it on. "No" is
an answer. A missing section is not.

The readiness check verifies that the answer is there and complete, and lists the other changes that
name the same flag. The assessment checks it against the code: that a named flag exists, what else is
behind it, and whether "new", "shared" or "not required" holds. The tech proposal's Rollout and
migration starts from it, and says whether a new flag is removed later or stays. When the change that
created a flag is archived, a ticket for removing it is created (see
[Phase 4](#phase-4-archive)). Rules: [Feature flag](../template/espec/rules/feature-definition.md#feature-flag).

#### Prototype, when there are no designs

A feature with screens is validated on something people can click before it moves on. With designs,
that is the designs. Without them, phase 1 builds a prototype: one self-contained page that opens in
a browser, a screen per step of each use case, the states the edge cases call for, invented data. The
product owner walks every use case in it with at least one person who will use or support the
feature. What they find changes the definition first, then the prototype. UI design then opens with
who validated it, when and with whom.

A definition whose prototype nobody validated is not Ready for tech proposal. The prototype shows
flow and states, not the final look, and its code is never reused. When the designs arrive,
`/espec:design-context` replaces what the prototype described and keeps the record of the validation.
Rules: [Prototype](../template/espec/rules/feature-definition.md#prototype).

#### Analytics follow-up

Off by default. A project turns it on with `analytics.follow_up: enabled` in `espec/config.yaml`.
Then, once the definition passes every other item of the readiness check:

1. Phase 1 writes a ticket for the Analytics team: the success metrics, the use cases, and what is
   asked (what must be measured, where the numbers are read, how the groups of an experiment are
   told apart, whether a baseline is needed). The feature's ticket reads **Waiting for analytics**.
2. The Analytics team answers on its ticket.
3. Product copies the answer into the `## Analytics` section of the definition and sets it to
   Complete. Only then does the ticket go to the readiness check.

One ticket can say otherwise, and the ticket wins over the setting:

| Status in `## Analytics` | Means | The readiness check |
|---|---|---|
| Requested | The analytics ticket is open | Waits |
| Complete | The section holds what to measure | Goes on |
| Not needed | Nothing to measure, with the reason | Goes on |
| In parallel | The analytics ticket stays open and the definition goes on without it, with who decided and why | Goes on |

With the setting off, a ticket that carries the section follows the same table: that is how one
feature asks for the follow-up. `espec validate` fails a change that left draft while its definition
still says Requested. The tech proposal gives every row of the section a task and a check. Rules and
the ticket format: [Analytics follow-up](../template/espec/rules/analytics.md#analytics-follow-up) and
[the ticket template](../product-ai/ticket-templates/analytics-follow-up.md).

### Developer assessment: `/espec:assess`

| | |
|---|---|
| Command | `/espec:assess` |
| Who | A developer leads the investigation, involving Product, Design, QA and other teams as needed. |
| Tool | GitHub Copilot, with access to the repository: `/espec-assess <ticket key, URL or change name>`. |
| Inputs | The ticket, available UI designs and research, known questions, the code and its tests, the main specs in `espec/specs/`, API contracts, `espec/project.md` and `espec/config.yaml`. |
| Activity | Investigate feasibility with Copilot: what the code already does for each acceptance criterion and constraint, with file paths; which capabilities in `espec/specs/` the feature touches; whether the feature flag answer holds (a named flag exists, what else is behind it, whether "new", "shared" or "not required" is true); dependencies outside the repository, listed as unconfirmed with an owner to ask; alternatives with their consequences for product; criteria that cannot be met as written, with an outcome rephrasing; spikes where reading the code cannot answer a question. Seek clarification or confirmation from the appropriate people. |
| Outputs | The Technical assessment report, printed in the chat and pasted as a developer-authored comment on the ticket: findings, evidence, alternatives and trade-offs, questions, dependencies, and links to any spikes or related work. On request, saved to `espec/changes/<change-name>/inspections/YYYY-MM-DD-assess.md`. The PO updates the ticket description after scope decisions are agreed. |
| Completion outcome | Either **Ready for tech proposal**, or **Further discovery required**, with the outstanding questions, dependencies or spikes recorded and their next actions identified. |
| Hand-off | Findings return to Product/Design for clarification or scope decisions, to external teams for confirmation, or to a spike for further investigation. Once sufficiently resolved, the ticket proceeds to the tech proposal phase. |

The developer and Copilot investigate together rather than merely checking whether the ticket contains
every required heading (that check is `/espec:inspect-feature-definition`). They distinguish what the
system already supports from what requires additional requests, service changes or other work. Where
meaningful alternatives exist, they explain the consequences so Product can make informed scope
decisions.

Code evidence does not, by itself, confirm another team's capability or delivery commitment. Those
dependencies require confirmation from the relevant owners.

The assessment comment preserves the investigation and its rationale. **The PO-maintained ticket
description remains the agreed delivery scope**; alternatives and recommendations do not become
requirements unless explicitly accepted.

**Readiness rule:** proceed to the tech proposal when the agreed scope and available technical
evidence are sufficient to develop a credible proposal. Material feasibility blockers must be resolved
or removed from scope through an explicit decision; remaining non-blocking assumptions must stay
visible. After further discovery, the developer re-runs `/espec:assess`; the new comment supersedes
the old one and says which blocking findings were resolved and how.

## Phase 2: Tech Proposal

| | |
|---|---|
| Command | `/espec:tech-proposal` |
| Who | Developer writes. QA contributes the test strategy. Engineering Manager or Architect reviews. |
| Tool | GitHub Copilot: `/espec-tech-proposal <ticket key, URL or change name>`. |
| Inputs | The ticket (fetched through an Atlassian or GitHub MCP server, or pasted), the technical assessment (its saved report, or the comment on the ticket), `espec/project.md`, `espec/config.yaml`, the main specs in `espec/specs/`, the decision log `espec/decisions.md`, and the code. |
| Outputs | `espec/changes/<change-name>/` holding `feature.md` (imported), `tech-proposal.md`, delta specs under `specs/<capability>/spec.md`, `tasks.md`, the assessment it builds on under `inspections/`, and `.espec.yaml` with `status: proposed`. In the chat, a coverage report: how much of the feature definition the proposal covers, id by id. |
| Exit criteria | **Approved**: the reviewer sets the status line in `tech-proposal.md` to `Approved by <name>, YYYY-MM-DD`, with their own name. Every `FT-n` is marked Accepted or Overridden. The traceability table covers every UC, EC and AC. Every blocking finding of the technical assessment is resolved and every dependency it listed has a home in the proposal. No blocking Question for Product is open. Every MODIFIED and REMOVED requirement carries a base stamp (`espec stamp`). `/espec:inspect-tech-proposal` returns Approve. |
| Hand-off | **Questions for Product** are pasted as a ticket comment. Product answers in the ticket and updates the description. Engineering re-imports and revises. |

The proposal is reviewed where the project says, usually a pull request that adds the change
folder. Record the place in `espec/project.md` under Ticketing, and name the approvers in CODEOWNERS
so the Approved line cannot reach `main` without them. Nothing outside
`espec/changes/<change-name>/` changes in this phase.

Approval covers the proposal as approved. A later change to a decision, the scope or observable
behaviour, in this phase or the next, sets the status line back to **In review** and the reviewer
approves again.

A bug runs through the same phases with less paper: see [Bugs](#bugs).

## Phase 3: Implementation

| | |
|---|---|
| Command | `/espec:implementation` |
| Who | Developer implements. QA runs the `## QA verification` group. |
| Tool | GitHub Copilot: `/espec-implementation <change-name>`. |
| Inputs | The approved change folder, re-read from disk every time, in a new chat or session so the proposal conversation does not steer the code. The ticket, compared with `feature.md` before any task starts. |
| Outputs | Code and tests. `tasks.md` with a task checked off only after its verification passed. `pull-request.md`: the pull request description, readable without the code, with a proposal-versus-implementation table. `.espec.yaml` moves to `in-progress` after the first check and `implemented` after the last. In the chat, a coverage report: how much of the proposal and the feature definition the code delivers, criterion by criterion. |
| Security | On a mobile app, before the pull request description: [AI Mobile Security Assessment](https://github.com/Mindera/AI-Mobile-Security-Assessment) against OWASP MASVS, run only when the signed-in GitHub user can read its private repository. Findings in files the change touches are fixed as `S.n` tasks; the rest go on the pull request with `security-report.md`, under "⚠️ Security findings: pre-existing, not from this change", or under "⚠️ Security findings: fix before merge" while a finding remains in a touched file. No findings: "Security validation passed". No access: skipped, and the pull request says so. |
| Exit criteria | **All tasks complete**: every checkbox in `tasks.md` is `[x]`, including the QA verification group. |
| Hand-off | The pull request, whose description is `pull-request.md`. It links to the ticket, and its Release note section becomes the ticket comment at archive. An **acceptance request** for the ticket, printed at the end: where to try the change and, per acceptance criterion, what product should see and what QA verified. Product replies "Accepted" on the ticket, or says which criterion is not as defined. |
| Code review | The reviewer reads `pull-request.md`, then runs `/espec:review <number>` to walk the diff with [DiffCompass](https://mindera.github.io/diffcompass/). `.diffcompass.json` points its agent at the change folder, so the tour follows **How to review** and flags drift from the tech proposal and the delta specs. |

Every run starts by comparing the ticket with `feature.md`, when a tool can reach it. A difference
stops the run: scope that product changed after approval goes back through the tech proposal, and a
stale ticket is corrected, before any more code is written.

The AI pauses when a task is unclear, needs work the specs do not describe, or would reduce specified
behaviour. It never narrows scope silently. A design problem found here becomes a tech proposal
update, not a workaround: the proposal goes back to In review and implementation waits for the new
approval.

## Phase 4: Archive

| | |
|---|---|
| Commands | `/espec:archive` and `/espec:archive-clean` |
| Who | Developer. |
| Tool | GitHub Copilot: `/espec-archive <change-name>` and `/espec-archive-clean [capability]`. |
| Inputs | An implemented change, merged and accepted by product on the ticket. For clean: every main spec, the archive, the code and the tests. |
| Outputs | Archive: main specs updated from the deltas, the change folder moved to `espec/changes/archive/YYYY-MM-DD-<change-name>/`, the change's technology decisions added to `espec/decisions.md`, a release note. Clean: `cleanup.md` with keep / update / purge verdicts and evidence, applied only on confirmation. |
| Exit criteria | **Archived**: `.espec.yaml` says `archived`, names who accepted the result and when (or why it was archived without acceptance), says where the change is live (`rollout`), and holds the date the success metrics are due. No delta headings remain in the main specs, every requirement still has a scenario. |
| Hand-off | The release note is pasted as a ticket comment: what shipped, which specs changed, what was deferred, who accepted, and the success metrics to check after release with their dates. The ticket is closed, and a new one carries the removal of the feature flag the change created. |

Archive runs after the implementation pull request is merged, either as its own short pull request
or as the last commit of the implementation pull request (see
[the guides](guides/README.md#pull-requests-along-the-way)). Archive stops on any conflict before
moving anything, including a base stamp that shows another change edited the same requirement first.
Before the release note, archive compares the ticket with `feature.md` once more, so a ticket is not
closed on a description that differs from what shipped. It then looks for product's acceptance and
pauses without one: a merged pull request is not an acceptance. Each success metric of the definition
gets a review date, and archive-clean, on its rhythm, lists the archived changes whose date has
passed and asks for the numbers, so the definition's "how we will know it worked" gets an answer.
Archive-clean never deletes without evidence and a confirmed verdict.

Merging is not releasing. The main specs describe the code on the main branch; whether users have it
yet (a flag still off, a staged rollout, a store release in review) is recorded with the change as
`rollout`: pending, partial or live. Archive-clean lists the changes that are not live yet and asks
where they stand. A flag is created to be deleted: archiving the change that created one creates a
ticket for removing it, linked to the feature and recorded as `flag_removal`, unless
`feature_flags.removal_ticket` says `disabled` (see
[The feature flag](guides/08-archive.md#the-feature-flag)). A change that is turned off or reverted has a recipe, and it is never a hand edit
of the specs: see [When a change is rolled back](guides/08-archive.md#when-a-change-is-rolled-back). In CI, a pull request that
changes `espec/specs/` without archiving a change fails. See
[conventions.md](conventions.md#archive-merge-order-and-conflicts).

## Bugs

A bug is code that does not do what was intended. It runs through the same four phases with less
paper. Behaviour that was never intended is a feature, however small, and takes a feature definition.

| Step | What is different for a bug |
|---|---|
| Phase 1 | Whoever found it writes a **bug report** in place of the feature definition: who is affected and how often, expected versus actual behaviour, steps to reproduce, out of scope, acceptance criteria. No use cases, no edge cases, no UI design, no prototype and no analytics follow-up. A Feature flag section only when the fix ships behind one. The same tools write it: the Feature Definition agent in Rovo or M365 Copilot, or `/espec:feature-definition` in GitHub Copilot. A suspected cause or a proposed fix is a how and stays out. |
| Inspection | `/espec:inspect-feature-definition` runs the bug readiness check and compares the expected behaviour with the main specs. When a spec describes the current behaviour as the intended one, the report asks for a feature, and that is blocking. |
| Assessment | None. The tech proposal finds the root cause. |
| Phase 2 | A shorter proposal: Context with the root cause, Approach, Traceability, Test strategy, Questions for Product. No delta when the main specs already describe the correct behaviour (`skip_specs: true`). |
| Phase 3 | The first task writes a test that reproduces the bug and fails before the fix. |
| Phase 4 | Unchanged. The archive is the record of why the behaviour changed. |

Format and rules: [Bug fixes](../template/espec/rules/bugs.md#bug-fixes). Ticket templates:
[Jira](../product-ai/ticket-templates/jira-bug-report.md) and
[GitHub Issues](../product-ai/ticket-templates/github-issue-bug-report.md). A worked report:
[examples/changes/bill-171-fix-jpy-amounts-in-export/feature.md](../examples/changes/bill-171-fix-jpy-amounts-in-export/feature.md).

## Epics

Product work starts with one question: an Epic or a ticket? A ticket is one feature or one bug and
runs through the four phases. An Epic is a larger outcome that several tickets deliver, and it stays
on the product side.

| Step | What happens for an Epic |
|---|---|
| Definition | The same agent, prompt or command interviews at the level of the whole outcome: why, what, use cases, out of scope, constraints, success metrics, one feature flag for the epic or none with the reason. No edge cases, acceptance criteria or UI design: each ticket gets its own. |
| Readiness | The epic readiness check gives **Ready for breakdown**, otherwise **Draft**. |
| Breakdown | The assistant proposes the tickets, each a slice a user can see or use, and every use case of the epic is delivered by at least one. Product merges, splits, drops or adds; the list goes under `## Tickets`. |
| Tickets | Each ticket is then defined as a feature definition of its own, starting from the epic's answers: it shares the epic's flag and names the epic `SM-n` it moves. From there it runs through phases 1 to 4 like any ticket. |
| Tracker | A Jira Epic, a GitHub parent issue, an Azure Boards Epic or Feature, with the tickets as its children. The commands move the tickets across the board, never the epic. |
| Repository | Nothing. An Epic is not a change: no folder under `espec/changes/`, no tech proposal, no archive. |

Format and rules: [Epics](../template/espec/rules/epics.md#epics). Ticket template:
[epic.md](../product-ai/ticket-templates/epic.md). Step by step:
[Writing an Epic](guides/01-feature-definition.md#writing-an-epic).

## Size and dependencies

A change is the unit of approval, review, acceptance and archive, so it has to stay readable. More
than three capabilities, more than about thirty tasks, acceptance criteria that could ship on their
own, or work for more than one team are signals to split. A split is by what a user can do, never by
layer, and it happens on the ticket: the assessment proposes slices, product splits the ticket, and
each slice gets its own definition and its own change. A change that builds on another active change
names it in `.espec.yaml` as `depends_on`; it is implemented and archived after it. See
[Size, splitting and dependencies](../template/espec/rules/splitting.md#size-splitting-and-dependencies).

## Lanes

The four phases are the standard lane. Two shorter lanes exist for changes that should not wait for
them. Each is declared as `lane:` in `.espec.yaml`, and neither removes the review of the code, the
tests or the record in the specs.

| Lane | For | What it changes |
|---|---|---|
| Small | A change one reviewer can judge whole in one sitting: one capability, no new API, data model or screen, nothing needed from another team | A short definition and a short proposal. One pull request carries the change folder and the code, and the reviewer approves both by setting the proposal's status line to Approved |
| Urgent | Production is broken or at risk now, declared by a named person | The fix ships first, reviewed, with an `.espec.yaml` that says who declared it and when the paper is due. The record of what shipped is written within a week. `espec validate` fails once the date has passed |

A pull request that changes no behaviour (a refactor, a dependency update, tooling, tests) needs no
change: its description says `espec: no behaviour change` and why. CI warns about a pull request that
changes code with neither a change nor that line, and can be set to fail it.

Step by step: [Small and urgent changes](guides/lanes.md). Rules:
[Lanes](../template/espec/rules/lanes.md#lanes).

## On the ticket board

The ticket's status follows the steps, and the commands keep it there: with `tickets.move: enabled`
each one moves the ticket to its column when it changes where the work stands, on its own, through
the tool that reaches the ticket system (for Jira, the Atlassian MCP server). On a board with one column per status the
ticket crosses eleven of them. Waiting for analytics is used only with the analytics follow-up on,
and Further discovery required only when the assessment raises something blocking.

![The espec steps as a Jira board with one column per status: Draft, Waiting for analytics, Ready for tech proposal, In technical assessment, Further discovery required, Assessed and ready for tech proposal, Tech proposal in review, In progress, Ready for acceptance, Accepted / Ready for release and Done / Released. The ticket BILL-142 moves from column to column, and each column shows who moves the ticket there and the espec command behind the move](../assets/espec-jira-board.gif)

| Command | When | The ticket moves to |
|---|---|---|
| `/espec:feature-definition` | The ticket holds the definition | Draft, Waiting for analytics or Ready for tech proposal: whichever the readiness check gave |
| `/espec:inspect-feature-definition` | Its verdict | Ready for tech proposal. Back to Draft when the verdict is Draft and the ticket said Ready |
| `/espec:assess` | It starts, then its outcome | In technical assessment, then Further discovery required or Assessed, ready for tech proposal |
| `/espec:tech-proposal` | The proposal, the specs and the tasks are written | Tech proposal in review |
| `/espec:implementation` | The first task starts, then the result can be tried | In progress, then Ready for acceptance |
| `/espec:archive` | It records the acceptance, then archives | Accepted / Ready for release, then Done / Released |

A command makes one move and says so on the last line of its reply, for example
`Ticket: BILL-142 moved from Draft to Ready for tech proposal`. It never picks a column the board
does not have, never pulls a ticket back past another command's work, and changes nothing else on
the ticket. Accepting stays with the accepter, who may move the ticket to
Accepted / Ready for release by hand.

Three settings in `espec/config.yaml` fit this to a team:

- `tickets.board` names the board the flow is mapped on.
- `tickets.move` is `disabled` in a new project: no command moves a ticket, each prints the move for
  a person to make, as it does when no tool reaches the ticket. Set it to `enabled` once the columns
  below carry the names of your board, and the commands make the moves.
- `tickets.columns` holds the name each status has on that board, per command. Two statuses can
  share a column, and an empty name skips the move.

```yaml
tickets:
  board: Billing delivery
  move: enabled
  columns:
    assess:
      started: Refinement
      further_discovery: Refinement      # two statuses, one column
      ready: Ready for dev
    archive:
      accepted: ""                       # no such column: the ticket goes straight to the last one
```

Rules: [Ticket status](../template/espec/rules/ticket-status.md#ticket-status). The statuses and what each
means: [product setup, step 4](guides/setup-product.md#step-4-add-the-ticket-template). Connecting
the ticket system:
[engineering setup, step 7](guides/setup-engineering.md#step-7-let-the-assistant-reach-the-ticket-system-optional-recommended).
GitHub Issues uses the project's Status or labels for the same thing, and Azure Boards its states.

## Where things live

| Artifact | Ticket | Repository |
|---|---|---|
| Feature definition | Description. Product edits here. | `espec/changes/<change-name>/feature.md`, an identical copy from `# Feature:` down, plus the marker and header line on Jira |
| UI design | **UI design** section of the description | Same section of `feature.md` |
| Prototype | Attached to the ticket or linked from it. UI design says who validated it | `espec/changes/<change-name>/prototype/index.html` when GitHub Copilot wrote it. Never reused as code |
| Feature flag | `## Feature flag` in the description | Same section of `feature.md`. How it is built: Rollout and migration in `tech-proposal.md` |
| Analytics | `## Analytics` in the description, and the analytics ticket it links | Same section of `feature.md`. Each row gets a task in `tasks.md` |
| Forced technical notes | `## Forced technical notes` in the description | Same section of `feature.md`, reviewed in `tech-proposal.md` |
| Technical assessment | Comment from engineering, with the outcome | Printed by `/espec:assess`. Filed by the tech proposal as `espec/changes/<change-name>/inspections/YYYY-MM-DD-assess.md`, or saved there on request |
| Questions for Product | Comment from engineering | `## Questions for Product` in `tech-proposal.md` |
| Answers from product | Comment, then the description is updated | `feature.md` updated to match |
| Tech proposal | Optional link to the pull request | `tech-proposal.md` |
| Delta specs | Not in the ticket | `espec/changes/<change-name>/specs/<capability>/spec.md` |
| Tasks and progress | Not in the ticket | `tasks.md`, and `status` in `.espec.yaml` |
| Pull request description | Link to the pull request | `pull-request.md`, also used as the pull request body |
| Status | The status of the ticket, one of the eleven listed under [On the ticket board](#on-the-ticket-board) | `status` in `.espec.yaml` |
| Release note | Comment from engineering | Printed by archive. The archived folder is the record. |
| Main specs | Not in the ticket | `espec/specs/<capability>/spec.md` |
| Clean-up audit trail | Not in the ticket | `espec/changes/archive/YYYY-MM-DD-archive-clean/cleanup.md` |

Rule of thumb: product reads and writes the ticket, engineering reads and writes the repo, and the
feature definition is the one text that lives in both.

## When the ticket system is GitHub Issues

The phases do not change. The hand-off does.

1. Set `tickets.system: github` in `espec/config.yaml`, with the repo and the label.
2. The issue template at
   [template/.github/ISSUE_TEMPLATE/feature-definition.md](../template/.github/ISSUE_TEMPLATE/feature-definition.md)
   opens a new issue with the feature definition skeleton and the `feature-definition` label
   already applied. Product writes the definition with M365 Copilot, Rovo or GitHub Copilot and
   pastes the result into the body, or lets GitHub Copilot write it on a yes. A second template,
   [bug-report.md](../template/.github/ISSUE_TEMPLATE/bug-report.md), opens a bug report with the
   `bug` label.
   With the analytics follow-up on, the analytics ticket is a second issue, and the feature's issue
   has the Status **Waiting for analytics** on the project, or without a project the label
   `Waiting for analytics`, until its Analytics section says Complete (see
   [the ticket template](../product-ai/ticket-templates/analytics-follow-up.md)).
3. The body starts with `<!-- espec:feature-definition v1 -->`.
   [template/.github/copilot-instructions.md](../template/.github/copilot-instructions.md) tells
   GitHub Copilot that an issue with this marker is a feature definition and must not be
   implemented directly.
4. A developer runs `/espec-inspect-feature-definition <issue URL>`, then
   `/espec-assess <issue URL>` in their coding assistant, and posts the assessment as an issue comment. Product decides on what it raises; the issue body stays the agreed scope.
5. When the outcome is Ready for tech proposal, a developer runs `/espec-tech-proposal <issue URL>`
   in their coding assistant, or the issue is assigned to the Copilot coding agent. Either way the first output
   is a pull request that adds `espec/changes/<change-name>/` with the tech proposal, delta specs and
   tasks. Nothing else changes in that PR.
6. Questions for Product go in an issue comment. The reviewer approves the tech proposal PR.
7. Implementation follows as a second pull request: a developer runs `/espec-implementation`, or
   the coding agent is assigned again now that an approved change exists in the repo.
8. Archive runs after the merge. The release note is the closing comment on the issue.

The change name uses the issue number as its key, for example `gh-142-invoice-csv-export`, and
`.espec.yaml` stores the issue URL under `ticket`.

## When the ticket system is Azure Boards

The phases do not change. A work item behaves like a Jira issue: the definition lives in its
Description and starts at `# Feature:` (or `# Bug:`), with no marker, and the tools recognise it by
the work item type in `tickets.azure_devops.feature_work_item_type` and its headings. The ticket is
written `AB#<id>`, which links commits and pull requests to the work item, and the change name starts
with the id, for example `4127-invoice-csv-export`. Templates and the state mapping:
[product-ai/ticket-templates/azure-boards.md](../product-ai/ticket-templates/azure-boards.md). For
code in Azure Repos and the checks in Azure Pipelines, see
[Azure DevOps](guides/setup-engineering.md#azure-devops).
