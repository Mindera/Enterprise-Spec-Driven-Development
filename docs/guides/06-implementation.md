# Step 6: Implementation

The code is written from the approved tech proposal and the delta specs, one task at a time, with
each task checked off only after its named verification passed. It ends with a pull request
description a reviewer can read without opening the code: what was built, where it differs from the
proposal and why, and how it was verified.

| | |
|---|---|
| Command | `/espec-implementation <change-name>` |
| Who | A developer. QA, in verification-only mode, for the `## QA verification` group. |
| Input | An approved change folder on `main`, re-read from disk on every run |
| Output | Application code and tests. `tasks.md` with tasks checked. `pull-request.md`. On a mobile app with findings, `security-report.md`. `.espec.yaml` at `in-progress`, then `implemented`. |
| Time | The feature's size. The prompt pauses often on purpose; budget time for the pauses. |
| Rules | [espec/rules/pull-request.md, Pull request description format](../../template/espec/rules/pull-request.md#pull-request-description-format-pull-requestmd) and [Guardrails for AI assistants](../../template/espec/AGENTS.md#guardrails-for-ai-assistants) |

## Before you start

- The proposal pull request is merged and the status line in `tech-proposal.md` reads **Approved**.
  The command stops on Draft or In review and points to the reviewer. The exception is the
  [small lane](lanes.md#the-small-lane): there the command starts on In review, in the proposal's own
  branch, and the reviewer approves the proposal and the code in one pull request.
- No blocking Question for Product is open. The command stops on one and asks whether product has
  answered.
- `main` is green and you are on a fresh branch from it.
- You are in a new chat or session. Do not run the command in the conversation that wrote or
  inspected the proposal: what was said there, and not written down, would steer the code. The
  command stops and asks for a new session when it sees earlier work on the change.

```bash
git checkout main && git pull
git checkout -b espec/bill-142-implementation
```

- You know how to run the tests the tasks name. The command runs them; you read the results.

## Run it

```text
/espec-implementation bill-142-invoice-csv-export
```

### The gate and the plan

The command checks `.espec.yaml` (`proposed` or `in-progress`) and that `tech-proposal.md` and
`tasks.md` exist, reads `feature.md`, the proposal, every delta spec and `tasks.md` from disk, and
prints progress: `N/M tasks complete`, the next pending tasks and their group. The files are its only
input, so you can stop and restart at any time in a new session, and it picks up from `tasks.md`.

On every run, when Copilot can reach the ticket, the gate also compares its description with
`feature.md`. Identical: it says so and goes on. Different: it shows the difference and stops. If
product changed the scope after approval, that is a tech proposal update: run
`/espec-tech-proposal <change-name>`, which takes the ticket's text, revises the proposal and sets it
back to In review. If the ticket is stale or was edited by mistake, put the text of `feature.md` back
on the ticket and tell the command that `feature.md` stands. Without a connection it says the ticket
was not reachable and continues: compare once by eye before a long session.

### One task at a time

For each pending task it says which task it is on, makes the smallest change that satisfies the task
and the scenarios it cites, runs the verification the task names, and only then changes `- [ ]` to
`- [x]` on that exact line. After the first checked task it sets `status: in-progress`. Before the
first task it has already moved the ticket to **In progress**.

Work with it in groups. Let it finish a group, read the diff, run the group's tests yourself, commit:

```bash
git commit -am "BILL-142: group 2, export service and CSV writer (tasks 2.1 to 2.6)"
```

Small commits per group keep the review tractable and give you a place to go back to when a later
group goes wrong.

### The pauses

The command stops and asks, with options, when:

- a task is unclear or two tasks contradict each other;
- the task needs work the proposal or specs do not describe;
- it is tempted to narrow, defer or simplify specified behaviour;
- implementation reveals a design problem;
- a test fails for a reason outside the task.

Answer the pause, do not route around it. The two answers that keep the artifacts true:

| The pause says | Answer |
|---|---|
| "This needs X, which the proposal does not describe" | Decide. If X is small and changes no observable behaviour, "add it as a new task N.M in this group". If it changes behaviour, "propose the delta spec change", review the proposed text, and tell the reviewer in the pull request. The main specs are never edited here. |
| "The design does not work because Y" | Stop coding. The fix is a tech proposal update: the decision changes and the status line goes back to **In review**, which stops the command. The reviewer approves the new version (a short follow-up pull request on the proposal is enough), then implementation continues. Improvising around a design problem is how specs and code drift. |
| "This is a bug: write the failing test first" | For `kind: bug`, the first task reproduces the bug in a test and runs it to see it fail. Do not let it skip to the fix: the failing test is the proof the fix fixes the reported problem. |

### QA verification

When every implementation group is checked, QA runs the same command and says "verification only".
The command skips to the `Q.n` tasks, touches no application code, runs each scenario, records the
observed result on the task line, and checks the task only when it passes. A checked line ends with
who verified it: `(verified by <name>, YYYY-MM-DD, <environment>)`, and `espec validate` warns on one
that does not. The developer's session never checks a `Q.n` line on its own: it leaves them open for
QA, unless the person running it is QA or asks for it, and the name on the line is theirs. A
failing scenario is a finding for the developer, surfaced as a pause, never a workaround. The worked
example [tasks.md](../../examples/changes/bill-142-invoice-csv-export/tasks.md) shows what the
recorded lines look like.

### Security validation (mobile apps)

With `security.tool: mobile-security-assessment` in `config.yaml`, the default, the command runs
[AI Mobile Security Assessment](https://github.com/Mindera/AI-Mobile-Security-Assessment) on the
repository before it writes the pull request description. The tool's repository is private, so the
command first checks that your signed-in GitHub user can read it (`gh repo view`); without access it
prints "Security validation skipped: no access" and moves on. A repository with no Android, iOS or
Kotlin Multiplatform code is skipped the same way. The tool needs Python 3.11, `gitleaks`,
`osv-scanner` and LibreOffice; when `msa doctor` reports one missing, the command pauses and asks
whether to install it or skip. Skipping is recorded as skipped, never as passed.

Every finding cites a file and line. A finding in a file your change touches is yours: the command
adds it as `S.n` under a `## Security` group in `tasks.md`, fixes it, runs the assessment again and
checks the task when the finding is gone. A finding in a file the change did not touch is pre-existing
and is reported, not fixed; it is work for another change. What is left goes on the pull request:

| Outcome | What `pull-request.md` says | Attached |
|---|---|---|
| No findings | "Security validation passed: android, msa 1.0.0, 2026-11-05" | Nothing |
| A finding left in a file the change touches | "⚠️ Security findings: fix before merge", the scorecard, one row per finding (row, weakness, `File:LINE`, standard, in this change or pre-existing) | `security-report.md` in the change folder, the tool's full report |
| Only pre-existing findings left | "⚠️ Security findings: pre-existing, not from this change", the scorecard, one row per finding | `security-report.md` in the change folder |
| Skipped | "Security validation skipped: <reason>" | Nothing |

The report maps the app's weaknesses and its API, so commit it only in a repository private to the
team. The command never probes the app's backend and never copies a secret value anywhere: the tool
cites where a secret is, not what it is.

### The pull request description

When every task is checked (or when you stop early and ask for one anyway), the command re-reads
`tech-proposal.md` from disk, compares it with what was built, and writes `pull-request.md`:

- **Summary** a product manager can read.
- **Proposal versus implementation:** one row per decision, endpoint, data model element, rollout
  step and forced note. "As proposed", or the difference and why. Read every "differs" row; each one
  is a conversation with the reviewer that has already happened.
- **Behaviour delivered:** one row per acceptance criterion with the file a reviewer opens first and
  the test and `Q.n` that verify it.
- **Deviations and deferred work**, **How to review**, **Verification**, **Security validation**
  (passed, skipped with the reason, or the alert), **Rollout** as implemented, and a **Release note**
  that archive reuses.

Then it sets `status: implemented`, prints the file, and prints the command to use it:

```bash
gh pr create --body-file espec/changes/bill-142-invoice-csv-export/pull-request.md
```

With `review.tool: diffcompass`, it also prints `/espec:review <change-name>` for the reviewer, which starts the DiffCompass tour. Run
`espec/bin/espec validate` before you open the pull request; it checks that `pull-request.md` has
every section once the status is `implemented`.

### The coverage report

Every session ends with a coverage report, whether every task is checked or you stopped early. One
row per acceptance criterion: the file, the test and whether it passed in this session, the `Q.n`
line and whether it is checked, and a status of Delivered, Partial or Not delivered. One row per item
of the proposal: As proposed, Differs with a reason, or Differs without one. A match figure, such as
`11 of 13 acceptance criteria delivered (85%)`, and a short judgement. The report is computed from
the files and the test runs, not from memory: a criterion whose test did not run in the session is
Partial however finished the code looks. Before printing, the command closes what it can (a
difference without a row in `pull-request.md` gets its row, a test that did not run runs now) and
lists what remains with the reason. Read the Partial rows before you commit; each one is either a
test to run or a task that is not really done.

## What good looks like

- Every task checked, and each check happened after its verification ran, not before.
- The diff contains only what the tasks describe. Refactors outside a task were proposed as new tasks
  or left for another change.
- `espec/specs/` is untouched. Behaviour changes found on the way are in the change's delta specs,
  with a note in Deviations.
- `pull-request.md` has no "see code" and no "self-explanatory". A reviewer could decide where to
  look first from the Behaviour delivered table alone.
- The Verification section names commands and results, and the QA table names environments.
- On a mobile app, Security validation says passed after a run on every platform, or carries the
  "pre-existing, not from this change" alert, with no finding left in a file the change touches.
  "Skipped" names the reason.
- The coverage report says Delivered on every acceptance criterion and gives a reason for every
  proposal item that differs. A Partial at the end of the change is a finding for you, not a note.

See the worked example
[pull-request.md](../../examples/changes/bill-142-invoice-csv-export/pull-request.md).

## Hand-off

Open the pull request with `pull-request.md` as its body and go to [code review](07-code-review.md).

The command also prints an **acceptance request** for the ticket: where to try the change and, one
row per acceptance criterion, what product should see and the QA line that verified it, then the
deviations and the deferred work. Post it once product can use the behaviour: before the merge when
you have a preview, staging or a flag, right after it otherwise. Product replies "Accepted", or says
which criterion is not as defined. Code that does not do what `feature.md` says means the change is
not done. Something product now wants that `feature.md` does not say is new scope: a proposal update
or a ticket of its own, never a quiet extra commit. [The archive](08-archive.md) waits for the
acceptance. An example: [examples/acceptance-request.md](../../examples/acceptance-request.md).

## Common problems

| Symptom | Cause | Fix |
|---|---|---|
| No security step ran on a web or backend repository | `security.commands` is empty | List the checks the project already trusts under `security.commands` in `config.yaml`. The command runs them before the pull request description, fixes what the change caused as `S.n` tasks and reports the rest |
| QA cannot verify before the merge | Staging deploys from the main branch | Merge with the `Q.n` lines open, behind a flag or ahead of the release. The command writes `pull-request.md` with those lines under Deviations and deferred work and leaves the status at `in-progress`. QA runs the group after the deploy, the status moves to `implemented`, and the archive waits until then |
| The command stops: the ticket differs from `feature.md` | Product edited the description after approval, or someone changed it by mistake | Read the difference. A real scope change goes through `/espec-tech-proposal` and a new approval; a mistake is corrected on the ticket. Do not build from the new text directly |
| A task is checked but the test it names does not exist | The AI checked early | Uncheck it, say "run the verification named in task N.M before checking it". Audit the group |
| The AI keeps "simplifying" an acceptance criterion | Scope pressure | Say no. The criterion is product's; a change to it is a Question for Product on the ticket |
| Long session, quality drops | Context drift | Stop. Commit. Start a new chat and run the command again; it re-reads from disk |
| Two developers on one change | Both editing `tasks.md` | Split by group, each on their own branch, merge `tasks.md` by hand. One task is one owner |
| Tests fail for a reason outside the task | Flaky suite or an unrelated break | The pause is right. Fix the cause as its own commit, or record it in Deviations |
| `pull-request.md` was edited by hand and drifted from the code | Manual edits after more commits | Re-run the command and ask for the pull request description again; it recompares with the proposal |
| The change shipped in two pull requests | Normal for big features | Keep one `##` block per pull request in `pull-request.md`, newest first |
| Security validation says skipped on a mobile app | The GitHub user cannot read the tool's private repository, or a scanner is missing | Ask for access to the repository, or run `msa doctor` and install what it names. Until then the pull request says skipped, which the reviewer sees |
| The security run reports findings your change did not cause | Pre-existing weaknesses | They are listed as pre-existing in the alert. Open a change for them; do not fold them into this one |
