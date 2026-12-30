# Step 8: Archive

The finished change is folded into the main specs: its delta specs are applied to `espec/specs/` in
a fixed order, the change folder moves under `espec/changes/archive/` with a date prefix, and a
release note goes to the ticket. After this step `espec/specs/` describes the system as it is today,
and the next tech proposal reads it.

| | |
|---|---|
| Command | `/espec-archive <change-name>` |
| Who | The developer who implemented the change, after the pull request is merged |
| Input | A change at `implemented` with every task checked and `pull-request.md` present |
| Output | `espec/specs/<capability>/spec.md` updated for every capability the deltas touch. The folder at `espec/changes/archive/YYYY-MM-DD-<change-name>/` with `.espec.yaml` at `archived`. A release note. |
| Time | Ten minutes, plus a short pull request |
| Rules | [espec/rules/archive.md, Archive rules](../../template/espec/rules/archive.md#archive-rules-especarchive) and [conventions.md, Archive merge order and conflicts](../conventions.md#archive-merge-order-and-conflicts) |

## Before you start

- Product has accepted the result on the ticket (for a bug, the reporter). The command looks for
  that answer and pauses without it.
- The implementation pull request is merged. Archiving before the merge puts spec changes on `main`
  that the code does not back yet. An [urgent change](lanes.md#the-urgent-lane) is archived once its
  record is approved: it has no `pull-request.md`, and the release note comes from the proposal.
- You are on `main`, pulled, on a fresh branch:

```bash
git checkout main && git pull
git checkout -b espec/bill-142-archive
```

- `espec/bin/espec validate <change-name>` passes.

## Run it

```text
/espec-archive bill-142-invoice-csv-export
```

### Completion check

It counts the checkboxes in `tasks.md`. With unchecked tasks it lists them and asks whether to
archive anyway; a yes records the reason in the release note and in `.espec.yaml` under
`archived_with_open_tasks`. Archiving early is allowed and visible, never silent. A missing
`tech-proposal.md`, or missing `specs/` without `skip_specs: true`, is a warning and a question.

When Copilot can reach the ticket, it compares the description with `feature.md` before going on. A
difference is a pause. What the ticket now asks for beyond `feature.md` was not built: the release
note names it as not part of this change, and it needs a change of its own. A ticket that is simply
stale is updated from `feature.md`, when you say yes. Either way the ticket is not closed on a
description that differs from what shipped without someone having seen it.

When the change will not ship, say so here. The command asks for the reason, records
`status: cancelled` with the date and reason, skips the sync, moves the folder and writes a ticket
note saying what was cancelled and why. The deltas of a cancelled change are never applied, and the
folder stays as the record of why the work stopped.

### The sync plan

The plan is the output of `espec sync <change-name> --dry-run`, which the command runs for you (an
assistant that cannot run commands builds the same plan by reading, and says so). For every
`specs/<capability>/spec.md` in the change it locates the main spec and lists what will happen: requirements renamed, removed, modified, added, or a new main spec created from the delta's
Purpose and ADDED requirements. It also lists conflicts:

| Situation | Result |
|---|---|
| A MODIFIED or REMOVED heading is not in the main spec | Conflict. Stop. |
| A MODIFIED or REMOVED base stamp no longer matches the main spec | Conflict. Stop. Another change edited the requirement after this delta was written |
| The delta only MODIFIES or REMOVES, and the capability has no main spec | Conflict. Stop. |
| An ADDED heading is already present with identical content | Already synced. Skip it. |
| An ADDED heading is already present with different content | Conflict. Stop. |

A conflict stops the archive before anything moves. Nothing is half applied. Fix the delta (usually
a heading that drifted by a word, or a capability that was renamed by another change since the
proposal) and run again. For a stamp conflict, merge the main spec's newer text into the delta so
neither change's edit is lost, run `espec/bin/espec stamp <change-name> --rebase`, and have the
reviewer read the merged requirement. `espec validate` reports all of these in CI as soon as the
other change is archived, so they rarely first appear here.

**Read the plan.** It is the last moment to catch a delta that would overwrite a requirement with a
partial block. Then answer: "Sync and archive", "Archive without syncing" (for a change whose specs
were already applied another way; it asks why and records the reason as `archived_without_sync` in
`.espec.yaml` and in the release note) or "Cancel".

### Apply, verify, move

`espec sync <change-name>` applies the deltas, so the edit is the same every time and no requirement
is retyped by a model. They are applied one capability at a time in the order RENAMED, REMOVED,
MODIFIED, ADDED, matching headings by exact text. Everything the delta does not mention stays as it was, Purpose
included. Base stamp lines stay in the archived delta; they never reach a main spec. Each touched
main spec is then verified: no delta headings remain, every requirement has a
scenario, names are unique, and the result matches the plan: removed and old renamed headings are
gone, added, modified and new renamed ones hold the delta's text. The conflict checks are not run
again on the synced spec, where a removed requirement is meant to be missing. The CLI writes nothing when a check fails, and records `synced` with the date in `.espec.yaml`
when it is done. Only then does the folder
move to `espec/changes/archive/YYYY-MM-DD-<change-name>/`, with `status: archived` and the date in
`.espec.yaml`. An existing archive folder is never overwritten.

### Acceptance and success metrics

Before it moves anything, the command looks for the acceptance of the result: an answer on the ticket
from the product owner, or from the reporter of a bug. When it cannot read the ticket it asks who
accepted and when. It writes `accepted_by` and `accepted` to `.espec.yaml`. With no acceptance it
prints the acceptance request again and asks whether to wait or to archive anyway; "anyway" needs a
reason, recorded as `archived_without_acceptance` and in the release note. A merged pull request is
not an acceptance.

It then records `released`, the day the change first reached users (the planned day while the
rollout is pending), and reads the `SM-n` and `GM-n` of `feature.md`: a Read on of `release + 60d`
becomes a date. It asks for a date wherever the definition gives none. The latest Read on goes to
`.espec.yaml` as `metrics_review_due`, and `espec/bin/espec metrics <change-name>` prints the lot as
JSON for an automation that reads the numbers on those dates.
[Archive clean](09-archive-clean.md) lists the change when that date has passed.

### Deferred work

Every item the pull request description lists as deferred, and every task still open, has to say
where it continues: a ticket, another change, or "dropped" with who agreed. The command pauses on one
that does not, records the destinations as `follow_ups` in `.espec.yaml`, and lists them in the
release note. Work that was left undone stays findable after the change is closed.

### Where it is live

Merged is not live. The command reads the Rollout section of `pull-request.md` and asks where the
change stands now, then writes `rollout` and `rollout_note` to `.espec.yaml`:

| `rollout` | Means |
|---|---|
| `pending` | Merged, available to nobody yet: the flag is off, the store release is in review, the release train has not left |
| `partial` | Available to some: a staged rollout, some markets, some app versions |
| `live` | Available to everyone it is meant for |

The main specs are updated either way: they describe the code on the main branch, not what a given
user sees today. A rollout flag is not behaviour and stays out of the specs. A lasting condition (a
plan, a role, a market) is behaviour and belongs in the requirement.
[Archive clean](09-archive-clean.md) lists the changes that are not `live` yet and asks where they
stand.

### The feature flag

A flag is created to be deleted, and the change that created it is the one that remembers. When the
definition's **Feature flag** section says the flag is `new` (or names this ticket as the one that
introduces it), the command writes a ticket for removing it from
`espec/templates/flag-removal-ticket.md`: the flag, the tickets released behind it, and the
condition on which it can go. It shows the ticket with the plan and, once you choose to archive,
creates it through the tool that reaches your ticket system, linked to the feature, in
`feature_flags.project` as a `feature_flags.issue_type`. Without such a tool it prints the ticket and
asks for the key once you have created it.

The key goes to `.espec.yaml` as `flag_removal`, under `follow_ups`, and into the release note. A
flag the tech proposal says stays for good (a switch operations keep) gets no ticket: the reason is
recorded as `flag_kept`. A change that only uses a flag another ticket created leaves nothing, and
`feature_flags.removal_ticket: disabled` turns the ticket off for the project.

The removal waits until the flag is on for everyone and for every ticket that shares it.
[Archive clean](09-archive-clean.md) names the ticket when it records that the change went live.

### The decision log

Before the folder moves, the command copies the change's technology decisions to
`espec/decisions.md`: one row per `D-n`, and one per forced note the proposal overrode, with what was
chosen, what was rejected and why, and the capabilities concerned. It creates the file on the first
archive. A `D-n` that superseded an earlier decision marks that row Superseded. The full reasoning
stays in the archived `tech-proposal.md`; the log is what the next proposal reads. See
[examples/decisions.md](../../examples/decisions.md).

### The release note

It starts from the `## Release note` section of `pull-request.md` and updates it for anything that
changed since: what shipped, which capabilities changed (added, modified, removed requirements by
name), what was deferred and why, who accepted the result, where it is live, the ticket that removes the
feature flag, and a "To check after release" list with
each success metric, its date and who reads it. Paste it as the closing comment on the ticket. When
Copilot can reach the ticket and you ask, it posts the comment; it never does so unasked. The move
to **Done / Released** it makes on its own, after a move to **Accepted / Ready for release** when it
recorded the acceptance and the ticket was not there yet. With `tickets.move: disabled`, which is how a new project starts, it prints the move and you make it.

### Commit

```bash
espec/bin/espec validate
git add espec
git commit -m "Archive bill-142-invoice-csv-export"
```

Open a short pull request. The reviewer reads the diff of `espec/specs/`: it should read like the
delta did, nothing more. Merge.

## What good looks like

- The "Archive complete" block names the archive path, the capabilities synced and the task count.
- `git diff main -- espec/specs/` shows exactly the delta's requirements, in place, and no delta
  headings.
- The archived folder still holds everything: `feature.md`, the proposal, the deltas, `tasks.md` with
  QA's recorded results, `pull-request.md`, any saved inspection reports, and `.espec.yaml` as the
  audit record.
- `.espec.yaml` names who accepted the result and when, where the change is live, the date its
  success metrics are due, and the ticket that removes the flag the change created.
- The ticket's last comment is the release note, and its status is Done / Released.

See the main specs after archive in [examples/specs/](../../examples/README.md).

## Hand-off

Nothing per feature. The next tech proposal that touches these capabilities reads the updated main
specs. On a rhythm, [archive clean](09-archive-clean.md).

## When a change is rolled back

What to do depends on what was undone. In no case is `espec/specs/` edited by hand.

| What happened | Do |
|---|---|
| **Turned off, code stays.** A flag switched off, a rollout halted, a store release pulled | Nothing in the specs: they still describe the code. In the archived change's `.espec.yaml`, set `rollout: withdrawn` and say why in `rollout_note`. Comment on the ticket. Back on later: `partial` or `live` again. Never coming back: remove the code with a change of its own, whose delta holds the REMOVED requirements |
| **Code reverted before the archive.** The implementation pull request was reverted and the change folder is still active | The delta was never applied, so the specs are right. Uncheck the tasks the revert undid and set `status: proposed`. The approval stands, unless the cause changes the design: then the proposal goes back to In review. Not coming back: run `/espec-archive` and cancel it |
| **Code reverted after the archive, nothing built on it.** No later change touched the same requirements | Revert the archive commit in the same pull request as the code. The specs return to what they were and the folder returns to `espec/changes/`. CI accepts it: a reverted archive is a change to `espec/specs/` it recognises. Then treat the change as in the row above |
| **Code reverted after the archive, later changes built on it** | A plain revert would undo their spec edits too. Write a new change whose delta removes or modifies the requirements, like any change; use the [urgent lane](lanes.md#the-urgent-lane) when production is the reason. In the archived change, set `rollout: reverted` and name the new change in `rollout_note` |

The change that was rolled back keeps its folder: it is the record of what was tried. When its
success metrics come up for review, record them as not measured, with the reason.

## Common problems

| Symptom | Cause | Fix |
|---|---|---|
| Conflict: MODIFIED heading not found | Another change renamed or removed the requirement since the proposal, or the heading differs by a character | Open the main spec, fix the heading in the delta (or add a RENAMED entry), run again |
| Conflict: ADDED heading exists with different content | Two changes added the same requirement with different wording | Decide which text is right; make the delta MODIFIED with the full block, or drop it |
| The main spec lost scenarios after the sync | A MODIFIED block was partial | Revert the archive commit. Fix the delta to carry the whole requirement. Archive again |
| Two changes touch the same capability | Normal | Archive in merge order. The second archive reads the main spec as the first left it. When both edited the same requirement, the second change's base stamp no longer matches: merge, then `stamp --rebase` |
| CI: "espec/specs/ changed, but no change was archived in this pull request" | A main spec was edited by hand | Revert the edit. Put the change in a delta and archive it, or run archive-clean for corrections |
| A bad archive reached `main` | Wrong delta, or the wrong change | Revert the archive commit (it holds both the spec edits and the folder move), fix the delta, archive again |
| The folder already exists under archive with today's date | A previous run moved it | Nothing to do, unless the sync did not happen: check the main spec, then move on |
| Archive ran before the implementation merged | Order mistake | Revert the archive commit on `main`; run again after the merge |
| Archive pauses: the ticket differs from `feature.md` | The description was edited after approval | Decide with product. New scope becomes a new change and a line in the release note; a mistake is corrected on the ticket |
| The feature was switched off, or its code was reverted | Production problem, or a decision | See [When a change is rolled back](#when-a-change-is-rolled-back) |
| The change will not ship | Scope dropped or superseded | Run `/espec-archive` and say so: it cancels the change with the reason and touches no spec. Do not delete the folder |
