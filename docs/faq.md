# FAQ

Short answers. The rules behind them are in
[template/espec/AGENTS.md](../template/espec/AGENTS.md) and the topic files under
[template/espec/rules/](../template/espec/rules/).

## Do Product Managers need GitHub Copilot?

No. In many enterprises GitHub Copilot is licensed per developer seat and tied to membership of the
GitHub organisation, so Product Managers and Designers get Microsoft 365 Copilot or Atlassian Rovo and
work in Jira, Confluence and Teams. Others do give product a Copilot seat. espec supports both:
without Copilot, phase 1 runs in the Rovo or M365 agents; with Copilot, it runs as one command,
`/espec-feature-definition`, which covers the definition and its UI design in a local copy of the
repository that product never commits. Either way the result is the ticket, and both streams join when a developer
runs the readiness check on it. The format is the same, so engineering cannot tell, and does not need
to know, which tool product used.

## Do we need GitHub Copilot at all?

No. GitHub Copilot is the example the docs use, not a requirement. Claude Code and GitHub Copilot CLI
load the same commands from `.claude/commands/`. Codex, Cursor, Gemini CLI or any other coding agent
runs a command when you ask it to follow its prompt file under `.github/prompts/`. Product can use
Gemini, ChatGPT, Claude or any other chat with the prompts in
[product-ai/prompts/](../product-ai/prompts/). See
[Any other AI assistant](roles-and-tools.md#any-other-ai-assistant).

## Can a project limit which AI assistants are used?

Yes. List them under `ai.allowed` in `espec/config.yaml`, for example
`allowed: [github-copilot, claude-code, m365-copilot]`. A command run in an assistant the list does not
name says so, names the allowed ones and stops. The espec block that `init` and `update` keep in
the root `AGENTS.md`, `CLAUDE.md` and `GEMINI.md` asks the same of an assistant working outside a
command. Empty, the default, means any assistant the organisation approved. It is a project rule the assistants follow, not access control: which tools
people can use at all is still the organisation's to decide.

## What if the PM insists on a technical solution?

The AI says the sentence looks like a how, offers to rephrase it as an outcome, and asks once whether
to force it. On a clear yes, it is recorded under `## Forced technical notes` as `FT-n` with the ⚠️
marker and the reason. Every other section stays clean. The tech proposal must mark each `FT-n`
Accepted or Overridden with a reason. Nothing is lost, nothing is hidden, and engineering keeps the
last word on how. See [conventions.md](conventions.md#product-boundary-and-forced-technical-notes).

## The designs are not ready. Can the feature go to engineering?

Not on words alone. A feature with screens is validated on something people can click first. When
there are no design frames, phase 1 builds a prototype: one page that opens in a browser, written by
`/espec-feature-definition` or printed by the UI Design agent. The product owner walks every use case
in it with someone who will use or support the feature, and the UI design section records who. A
prototype nobody validated keeps the definition a Draft. It shows flow and states, not the final
look, and its code is never reused; when the designs arrive, `/espec-design-context` replaces what it
described. A feature with no screens marks UI design "not needed" and skips this. See
[workflow.md](workflow.md#prototype-when-there-are-no-designs).

## Does every feature need a feature flag?

No. Every feature needs the answer. The definition says "Required: No" with the reason, or "Yes"
with the flag, what else is released behind it, what users see while it is off, and who turns it on.
An epic released together shares one flag, so its tickets name the same one. The readiness check
verifies the answer is there, and `/espec:assess` checks it against the code: that a named flag
exists, and that "new", "shared" or "not required" holds. Product decides whether and when; the tech
proposal decides how. See [workflow.md](workflow.md#feature-flag).

## Who removes a feature flag once the feature is live?

Whoever picks up the ticket `/espec:archive` leaves behind. When it archives a change that created a
feature flag, it creates a ticket for deleting that flag, linked to the feature, and records it in
`.espec.yaml` as `flag_removal`. The ticket says when the flag can go: once it is on for everyone
and for every ticket released behind it. A flag that stays for good gets no ticket, and the tech
proposal says why. `feature_flags.removal_ticket: disabled` in `espec/config.yaml` turns the ticket
off. See [the archive guide](guides/08-archive.md#the-feature-flag).

## Who decides what gets measured?

In a project that sets `analytics.follow_up: enabled`, the Analytics team does, before engineering
starts. After the definition, phase 1 writes them a ticket with the success metrics and the use
cases. The feature reads **Waiting for analytics** until their answer is in its Analytics section,
and the readiness check does not return Ready before that. One ticket can say otherwise: "Not
needed", with the reason, or "In parallel", with who decided and why, when the feature cannot wait.
With the setting off, nothing changes, and a single feature can still ask for the follow-up. See
[workflow.md](workflow.md#analytics-follow-up).

## Our board has other columns. Do we have to rename them?

No. The commands move a ticket to the name your board uses. Engineering writes those names once in
`espec/config.yaml`, under `tickets.columns`, per command, and names the board under
`tickets.board`. Two espec statuses can share one of your columns: give both the same name. A status
your board has no place for gets an empty name, and that move is skipped. Documents and reports
keep the espec names, so "Ready for tech proposal" means the same thing in every team.
See [On the ticket board](workflow.md#on-the-ticket-board).

## We do not want a command moving our tickets.

That is how a project starts: `tickets.move` is `disabled` in a new `espec/config.yaml`, so every
command ends with the move it would have made, and a person makes it. Set it to `enabled` once the
columns of your board are under `tickets.columns` and the team wants the commands to move tickets.
When the moves are on, a command changes the status and nothing
else, never picks a column the board does not have, and never pulls a ticket back past another
command's work. A description or a comment still goes to a ticket only on a yes.

## Can a developer start a feature?

Yes. Run `/espec-feature-definition` in the repository with a one-line idea. The same
interview and the same format apply, and the result is stored in
`espec/changes/<change-name>/feature.md`. Paste it into a ticket so product can review and own it.
A definition nobody from product has read is still a draft.

## What if there is no ticket yet?

Use a verb-first change name such as `add-invoice-csv-export`. When the ticket exists, put its key or
URL in `.espec.yaml` under `ticket` and rename the folder to the key-based name before the tech
proposal goes to review. The AI never creates or updates a ticket without being asked.

## What about pure refactors, tooling and docs changes?

They need no change folder. The pull request description says so on a line of its own,
`espec: no behaviour change`, with the reason, and the reviewer confirms it by approving. CI warns
about a pull request that changes code with neither a change nor that line.

When you want the plan of a large refactor reviewed, give it a change with `skip_specs: true` in
`.espec.yaml` and no `specs/` folder. Archive moves the folder without touching the main specs. Do not
invent a requirement to fill a folder. If the refactor does change observable behaviour, it is not a
pure refactor: write the delta.

## Does a one-line change need all four phases?

No. A change that touches one capability, adds no API, data model or screen, needs nothing from
another team and can be judged whole by one reviewer takes the **small lane**: a short definition, a
short proposal, and one pull request that carries the change folder and the code. The reviewer
approves both at once. See [Small and urgent changes](guides/lanes.md).

## Production is down. Do we write a tech proposal first?

No. Declare the **urgent lane**: `espec/bin/espec new <name> --kind bug --lane urgent --declared-by
"<name>"` writes one file that records who declared it and when the paper is due, a week later. Fix,
get the fix reviewed, merge. Then write the record of what shipped with `/espec:tech-proposal` before
that date; `espec validate` fails once it has passed. A tight delivery date is not an emergency. See
[Small and urgent changes](guides/lanes.md).

## What about bug fixes?

Same phases, less paper. Whoever found the bug writes a bug report in place of the feature definition
(who is affected, expected versus actual behaviour, steps to reproduce, acceptance criteria): with the
Feature Definition agent, with `/espec:feature-definition`, or by hand from the bug ticket template.
There is no technical assessment. Engineering gives the ticket to `/espec:tech-proposal`, or starts
the change with `espec/bin/espec new <name> --kind bug`. The tech proposal needs only Context with the
root cause, Approach, Traceability, Test strategy and Questions for Product. The first task reproduces the bug in a failing
test. When the main specs already describe the correct behaviour, set `skip_specs: true` and name that
scenario in the Traceability table; the code was wrong, not the spec. When they do not, the intended
behaviour was never written down: write the delta like any change. Asking for behaviour the product
never had is a feature, not a bug: the inspection says so when a main spec describes the current
behaviour as the intended one. See [Bug fixes](../template/espec/rules/bugs.md#bug-fixes).

## Who says a change is done?

The person who asked for it. When implementation is finished and QA has verified it,
`/espec:implementation` prints an acceptance request for the ticket: where to try the change and what
to look for, criterion by criterion. The product owner, or the reporter of a bug, replies "Accepted"
or says which criterion is not as defined. `/espec:archive` looks for that answer and pauses without
it; archiving anyway needs a recorded reason. A merged pull request is not an acceptance.

## Does anyone check the success metrics afterwards?

Yes, and a script can. The definition writes each success metric (`SM-n`) and each guardrail (`GM-n`)
in a fixed shape: what is counted, where the number is read, today's value, the target or the limit,
and the date or the window, counted from the release. At archive each gets its date, listed in the
release note under "To check after release". `espec/bin/espec metrics <change-name>` prints them as
JSON, with the release date, so a scheduled job can read the numbers, compare them with the targets
and post the result. Without one, `/espec:archive-clean` lists the change once its date has passed
and asks for the numbers. Either way the outcome is recorded in the archived change, one result per
id, and a comment goes to the ticket. A metric that was not met, or a guardrail that was breached, is
product's call: nothing, a new ticket, or a rollback. See
[espec/rules/feature-definition.md, Measuring success](../template/espec/rules/feature-definition.md#measuring-success).

## The feature is merged but still behind a flag. Do the specs lie?

No. The main specs describe what the code on the main branch does, not what a given user sees today.
A rollout flag is not behaviour and stays out of the requirements. Where the change is live is
recorded with the change: `rollout` in `.espec.yaml` says pending, partial or live, the release note
says it in words, and `/espec:archive-clean` lists the changes that are not live yet. The same holds
for a mobile release waiting in store review.

## We reverted a feature. What happens to its specs?

It depends on what was undone, and it is never a hand edit of `espec/specs/`. A flag switched off
leaves the specs alone and sets `rollout: withdrawn`. Code reverted before the archive puts the change
back to `proposed`. Code reverted after the archive reverts the archive commit too, or, when later
changes built on it, gets a new change whose delta removes the requirements. The four cases are in
[When a change is rolled back](guides/08-archive.md#when-a-change-is-rolled-back).

## Why was it built this way? Nobody remembers.

`espec/decisions.md` does. At archive, every technology decision of the change (`D-n`), and every
forced note the proposal overrode, becomes one row: what was chosen, what was rejected and why, for
which capability. The next tech proposal reads those rows before it decides, and either follows an
Active decision or supersedes it by name, with its reason. The full reasoning stays in the archived
`tech-proposal.md`. A project that already has an archive fills the log by running
`/espec:archive-clean`, which lists the decisions that are missing.

## How big can a change be?

Small enough to be read in one sitting and accepted by trying it. More than three capabilities, more
than about thirty tasks, acceptance criteria that could ship on their own, or work for more than one
team are signals to split. Split by what a user can do, never by layer, and split the ticket: the
assessment proposes the slices, product decides, and each slice gets its own definition and change.

## This change needs another one that is not merged yet. What now?

Name it: `depends_on: [proj-12-export-core]` in `.espec.yaml`, on one line. The tech proposal says
what it needs from that change, implementation waits until it is implemented, and archive runs after
it. `espec validate` fails a name that is neither an active nor an archived change. Two changes that
edit the same requirement cannot both validate: the second writes its delta once the first is
archived.

## Something is off with our setup. Where do I look?

Run `espec/bin/espec doctor`. It checks that the files espec needs are there, that every command has
its wrapper, that the validate workflow is in place, that `project.md` and `config.yaml` are filled
in, and that a CODEOWNERS file names real approvers for the espec paths, not placeholders. With the
GitHub CLI signed in it also reports the errors GitHub finds in that file. After an update,
`espec update` also reports files the toolkit no longer ships as orphaned, so you can remove them.

## Two changes edit the same requirement at the same time?

Both deltas copy the requirement as it was when each proposal was written, so the second archive
would overwrite the first one's edit. The base stamp prevents that: `espec stamp` records under each
MODIFIED and REMOVED heading which version of the main spec the delta was written against, and
`espec validate` fails the second change's pull request as soon as the first is archived. Merge the
newer text into the delta, run `espec/bin/espec stamp <change-name> --rebase`, and have the reviewer
look at the merged requirement. See [Base stamps](conventions.md#base-stamps).

## The design changed during implementation. Is the old approval still valid?

No. When a decision, the scope or observable behaviour changes, the tech proposal goes back to
**Status: In review**, the implementation command stops, and the reviewer approves again. A short
follow-up pull request on the proposal is enough. Wording fixes and checked tasks need no
re-approval.

## What if a change is abandoned?

Run `/espec-archive <change-name>` and say it will not ship. It asks for the reason, sets
`status: cancelled` with the date and reason in `.espec.yaml`, moves the folder under
`espec/changes/archive/` without applying its delta specs, and writes a note for the ticket. The folder
stays as a record. A cancelled change never counts as evidence in archive-clean, and it no longer
protects requirements through its traceability table. Deleting the folder instead loses the record of
why the work stopped.

## One feature, several repositories?

One change per repository, same ticket key, same `feature.md` in each. Each repository writes its own
tech proposal, delta specs and tasks for its part. Questions for Product from every repository go to
the same ticket. Each change is archived on its own, and each release note names the repository.
The ticket is closed when the last one ships.

When features span the same repositories all the time and product wants one definition and one
approval per ticket, a [spec hub](guides/setup-spec-hub.md) keeps one change folder for all of them.

## Can the feature definition see code in other repositories?

Yes, read-only. List them under `related_repos:` in `config.yaml`, each with a line on what it holds,
and run `espec repos` to clone them under `repos/`. In a coding assistant, `/espec:feature-definition`
then reads the code of this repository and of those, where the feature touches the product, and
proposes today's behaviour for product to confirm: the limits, roles, states and messages users meet
now. It stays in product language: no repository, file, endpoint or library name reaches the
definition. `/espec:assess` and `/espec:tech-proposal` read the same repositories for dependencies.
No command changes them; when the changes also change their code, use a spec hub (next answer). In a
spec hub the feature definition already reads the repositories under `repos:`, so list each one there
only.

## Can the specs live in a separate repository from the code?

Yes, as an opt-in **spec hub**, but we recommend specs next to the code whenever you can. With
`espec/` beside the code, the tech proposal reads the code to write Context, the implementation edits
code and checks tasks in the same commit, the review tour reads the change folder from the pull
request diff, and archive-clean looks for evidence in the code and tests beside the specs.

When that is not possible, a [spec hub](guides/setup-spec-hub.md) holds `espec/` and lists the code
repositories under `repos:` in `config.yaml`; `espec repos` clones them beside it. The commands read
and change code under `repos/<name>`. The costs: two pull requests per step (specs in the hub, code
in its repository) kept in step by hand, a spec repository that can claim behaviour no code in it
proves, and cloud agents that cannot see both. When the repositories rarely share a feature, run
espec in each one instead, as in the previous answer. Decide this before the rollout: moving specs
between repositories later means rebuilding their history.

## Who approves the tech proposal?

The reviewer the team names, usually the Engineering Manager or Architect, in the pull request that
adds the change folder (or wherever `espec/project.md` says tech proposals are reviewed). Approval
means setting the status line in `tech-proposal.md` to `Approved by <name>, YYYY-MM-DD`, with the
reviewer's own name. Conditions: no blocking Question for
Product is open, every `FT-n` has a verdict, the traceability table is complete, and QA has accepted
the test strategy. Product does not approve the how. Product answers the questions.

The status line is text anyone can type. Make it binding in the repository: name the approvers in
`CODEOWNERS` for `espec/changes/**/tech-proposal.md` and turn on "Require review from Code Owners" for
the default branch, so the line cannot reach `main` without their review. See
[Engineering setup](guides/setup-engineering.md#step-5-protect-approval-and-the-main-specs).

## How does QA use this?

QA has a seat in every phase. In phase 1, QA reviews edge cases and acceptance criteria. In phase 2,
QA writes or reviews the test strategy and checks that the `## QA verification` group has one `Q.n`
task per acceptance criterion. In phase 3, QA runs `/espec-implementation <change-name>` and says
"verification only": the AI skips to the `Q.n` tasks, touches no application code, records the
environment and result on each task line, and checks a task only when it passes. The traceability
table is QA's map from acceptance criterion to scenario to task.

## Can we run archive-clean on a schedule?

The report, yes. Applying it, no. Archive-clean writes `cleanup.md` with verdicts and evidence, then
stops and waits for confirmation. A monthly or per-release run that produces the report, for example
as a pull request opened by the Copilot coding agent, is a good habit. A human reads it and confirms
what to apply. Limit a run to one capability to keep it reviewable. Set
`archive.clean.prune_archived_changes_older_than_days` above zero to have old archive folders listed
for pruning too.

## What if a scenario has three hashes?

It is not parsed. `### Scenario:` looks like a requirement heading to the tools, and the real
requirement above it appears to have no scenario, which fails validation and blocks archive. Use
`#### Scenario:` with exactly four `#`. `espec/bin/espec validate` catches this, in CI too, and so does the review
step of the tech proposal.

## Does this need a CLI?

Not to follow the workflow: a repository set up by copying `template/` by hand behaves the same, and
an assistant that cannot run commands does the same work by hand and says so. But the commands hand
the mechanical work to the CLI when they can, because a script does it the same way every time:
checking formats (`validate`), recording what a delta was written against (`stamp`), applying the
deltas at the archive (`sync`), comparing the ticket with `feature.md` (`ticket-diff`) and counting
process health (`health`). CI runs `validate` and `pr-check`. The CLI ships inside the project, in
`espec/bin/`, as a bash script and a PowerShell script.

## How do we migrate an existing codebase?

Do not try to spec everything at once. Pick the capability the next change will touch and run
`/espec:baseline <capability>`. It reads the code and the tests, drafts one requirement per behaviour
with the code and the test behind every scenario, sets aside what looks unintended as questions for
an owner, and writes a report with the full proposed spec. On your confirmation it creates
`espec/specs/<capability>/spec.md`. The pull request carries the spec and the report, so the rule
"never edit `espec/specs/` by hand" still holds, and the next change writes MODIFIED and ADDED against
a spec that exists.

Repeat capability by capability, as changes arrive. A capability with no main spec can also be
created by the first tech proposal that touches it; the baseline is what lets that proposal say what
it modifies. See [Baseline an existing capability](guides/baseline.md).

## Jira or GitHub Issues?

Either, or Azure Boards. Set `tickets.system` in `espec/config.yaml`. Jira pairs well with Rovo, which can write the
description through Jira actions. GitHub Issues pairs well with M365 Copilot plus the issue template
and label, and with the Copilot coding agent, which reads `.github/copilot-instructions.md` and opens
a tech proposal pull request first. Pick whatever product already uses. The format of the feature
definition and everything from phase 2 onward is identical. See
[workflow.md](workflow.md#when-the-ticket-system-is-github-issues). Azure Boards work items behave
like Jira issues, and code in Azure Repos runs the same checks in a pipeline: see
[Azure DevOps](guides/setup-engineering.md#azure-devops).

## We are not a mobile app. Is there a security step?

Yes, two. The tech proposal opens its non-functional requirements with security and privacy: who may
do what, which data is involved and where it goes, what could be abused, or why there is no impact.
The inspection treats a missing answer as blocking when the change touches authentication, personal
data, payments, file transfer or another system. And the implementation step runs the checks you list
under `security.commands` in `config.yaml` (a dependency audit, a static analysis, a secret scan)
before the pull request description: it fixes what the change caused and reports the rest.

## What are the rules for using AI here?

A person answers for every artifact and gives every approval. Nothing sensitive goes into a prompt, a
ticket, a spec or a test: no secrets, no personal data, no production data. Only the assistants the
organisation approved are used, and `espec/project.md` names them. A claim an assistant makes is
checked before anyone relies on it, and a dependency it suggests is reviewed like any other. The
full list is in [AGENTS.md, Working with AI](../template/espec/AGENTS.md#working-with-ai).

## How do we know the process is working?

`/espec:archive-clean` ends its report with a Process health table, which `espec health` prints at
any time, counted from the `.espec.yaml` files: changes archived by kind and lane, the median time
from start to archive and to each step on the way, urgent changes that
missed their date, changes archived without acceptance, how the success metrics turned out, and
changes that are not live or have not moved. Compare one report with the next, with the team. They
are signals about the process, never a ranking of people.

## What happens when the ticket and feature.md differ?

The AI shows the difference and asks which one wins. The comparison runs wherever a command starts
from `feature.md` and a tool can reach the ticket: the tech proposal, its inspection, the start of
every implementation run, the code review and the archive. Usually the ticket wins, because product
edits there. After approval that is a scope change: implementation stops and the proposal goes back
to In review. The losing copy is overwritten so the two are identical again. Never let them drift silently:
a tech proposal written against a stale `feature.md` traces to acceptance criteria that no longer
exist.
