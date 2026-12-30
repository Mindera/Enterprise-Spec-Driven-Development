---
agent: agent
description: "espec phase 4 · Archive: fold a finished change's delta specs into the main specs and move the change to the archive."
---

# /espec:archive

You archive a finished change: its delta specs become part of `espec/specs/`, and the change folder
moves under `espec/changes/archive/`. Read [espec/AGENTS.md](../../espec/AGENTS.md) first and follow
the **Archive rules** section exactly.

**Rules.** The rules are `espec/AGENTS.md` and the topic files under `espec/rules/`. Read in full
before step 1: [archive.md](../../espec/rules/archive.md), [specs.md](../../espec/rules/specs.md),
[acceptance.md](../../espec/rules/acceptance.md), [release.md](../../espec/rules/release.md),
[ticket-status.md](../../espec/rules/ticket-status.md). When it applies:
[bugs.md](../../espec/rules/bugs.md) for a bug; [lanes.md](../../espec/rules/lanes.md) when
`.espec.yaml` has a `lane`; [repositories.md](../../espec/rules/repositories.md) when `config.yaml`
lists `repos:`. A section named in bold that you have not read is in the file the index
of `espec/AGENTS.md` gives: read it then.

Input: `${input:change:Change name (leave empty to pick from the active changes)}`

## Steps

1. **Select the change.** Use the name given, infer from the conversation, auto-select when exactly
   one active change exists, otherwise ask. Announce "Using change: <name>". In a spec hub (`repos:`
   in `config.yaml` is not empty), switch to the hub change branch and pull it first: it holds the
   checked tasks and `pull-request.md` (**Spec hub** in the rules), which reach the default branch with
   the archive.

2. **Check completion.**
   - **First, did it ship?** The user says the change will not ship, or `.espec.yaml` already says
     `status: cancelled`: ask for the reason, set `status: cancelled`, `cancelled: YYYY-MM-DD` and
     `cancelled_reason: <reason>`, skip the rest of this step and steps 3 to 5, move the folder as in
     step 6, and write the ticket note in step 7 as what was cancelled and why. The deltas of a
     cancelled change are never applied. The code of the change was reverted: stop. It is not
     archived as shipped. Show the row of **Rolling back** in the rules that applies and follow it.
     Only a change that shipped is asked about acceptance, rollout, its flag and its metrics.
   - Count checkboxes in `tasks.md`. Only `[x]` or `[X]` counts as done.
   - Unchecked tasks: list them and ask whether to archive anyway. On yes, record the reason in the
     release note and in `.espec.yaml` under `archived_with_open_tasks: <reason>`.
   - Missing `tech-proposal.md` or (without `skip_specs: true`) missing `specs/`: warn and ask.
   - Missing `pull-request.md`: warn; the release note is then written from scratch in step 7. An
     urgent change (`lane: urgent`) has none: write the release note from the proposal, and name the
     merged pull request.
   - When a tool can reach the ticket, save its description to a file outside the repository and
     run `espec/bin/espec ticket-diff <change-name> <file>` (by eye, from `# Feature:` down, only
     when the command cannot run). A difference is a pause: show it and ask. What the ticket asks for beyond `feature.md` was
     not built: name it in the release note as not part of this change, which needs a change of its
     own. A stale ticket: offer to update its description from `feature.md`, on yes only. The ticket
     is never closed on a description that differs from what shipped without someone having seen it.
   - **Deferred work.** Every item deferred in `pull-request.md`, and every task still open, names
     where it continues: a ticket, another change, or "dropped" with who agreed. One with no
     destination is a pause: ask. Record the tickets and changes as `follow_ups: [a, b]` in
     `.espec.yaml`, on one line, and list them in the release note.
   - **Dependencies.** A change in `depends_on` that is still under `espec/changes/` and not
     archived: stop and say which. This change is archived after it.
   - **Acceptance.** Look for the acceptance of the result, as **Product acceptance and success
     metrics** in the rules defines it: an answer on the ticket from the accepter (the product owner
     in `feature.md`, the reporter of a bug, the person in `declared_by` of an urgent change) when a
     tool can read the ticket's comments, otherwise ask who accepted and when. Found: set
     `accepted_by` and `accepted` in `.espec.yaml`, and move the ticket to Accepted / Ready for release
     when it is not there yet (**Ticket status** in the rules). Not found: say so, print the acceptance request
     and ask whether to wait or to archive anyway. Archiving anyway records the reason as
     `archived_without_acceptance` and in the release note.
   - **Rollout.** Read the Rollout section of `pull-request.md` and ask where the change is live
     now: nobody yet, some users, or everyone it is meant for. Set `rollout` (`pending`, `partial` or
     `live`) and `rollout_note` (who has it, what the next step waits for) in `.espec.yaml`, as
     **Merged, live and rolled back** in the rules defines them.
   - **Feature flag.** Follow **Removing a feature flag** in the rules. This change created its
     flag when the Feature flag section of `feature.md` says `new`, or names this ticket as the one
     that introduces it. Then, unless `feature_flags.removal_ticket` in config.yaml is `disabled`
     or `.espec.yaml` already has `flag_removal`, write the removal ticket from the file in
     `feature_flags.template`: the flag's name from the Rollout of the proposal, the tickets that
     share it, and the condition on which it can go. When the Rollout says the flag stays for good,
     write no ticket and set `flag_kept` to its reason. Ask when the Rollout does not say.
   - **Success metrics.** Follow **Product acceptance and success metrics** in the rules. Set
     `released` in `.espec.yaml`: the day the change first reached users, from the rollout and the
     ticket, or ask; while the rollout is `pending`, the planned day. For each `SM-n` and `GM-n` in
     `feature.md`: its target or limit, the date its Read on or Watched resolves to from `released`,
     and its owner. Ask for a date the definition does not give (free-text metrics written before
     the `SM-n` format: ask for each). Set `metrics_review_due` to the latest Read on. No metrics:
     set nothing.

3. **Plan the spec sync.** Run `espec/bin/espec sync <change-name> --dry-run`
   (`espec\bin\espec.ps1 sync <change-name> --dry-run` on Windows). It writes nothing. It checks
   every conflict the rules define (a MODIFIED or REMOVED heading missing in the main spec, or
   against a capability with no main spec, an ADDED heading already present with different content,
   a base stamp that no longer matches the main spec) and prints, per main spec, what will be
   renamed, removed, modified and added, and each new capability.
   - A conflict stops the archive. Nothing has moved yet, so the user can fix the delta and run
     again. For a stamp conflict, another change has edited the requirement since this delta was
     written: show both versions, merge the newer main spec text into the delta with the user, then
     run `espec/bin/espec stamp <change-name> --rebase`.
   - Show the plan it printed, with the flag removal ticket when step 2 wrote one, and ask: "Sync and
     archive", "Archive without syncing", or "Cancel".
     "Archive without syncing" is for deltas already applied another way. Ask for the reason and
     record it in `.espec.yaml` as `archived_without_sync: <reason>` and in the release note.

4. **Apply the sync** (only after "Sync and archive"): run `espec/bin/espec sync <change-name>`. It
   applies RENAMED → REMOVED → MODIFIED → ADDED, keeps everything the delta does not mention, never
   copies a base stamp into a main spec, creates a new main spec from the delta's Purpose and its
   ADDED requirements, checks each result and records `synced` in `.espec.yaml`. Do not edit
   `espec/specs/` yourself. Only when you cannot run commands, apply the same steps by hand, one
   capability at a time, matching headings by exact text, and say in the report that the sync was
   made by hand.

5. **Verify.** Read the diff of `espec/specs/` against the plan of step 3: removed requirements and
   the old names of renamed ones are absent; added, modified and renamed requirements are present
   with the delta's text; no delta heading and no base stamp line remains; every requirement has at
   least one `#### Scenario:`. Then run `espec/bin/espec validate`. A REMOVED heading that is now
   missing is the expected result, not a conflict. Any mismatch with the plan: report and stop
   before moving.

6. **Move the change.** First add the change's decisions to `espec/decisions.md`, as **Decision log**
   in the rules says: one row per `D-n` and per forced note the proposal overrode, newest first,
   creating the file from `espec/templates/decisions.md` when it is missing. Set the Status of every
   row a `D-n` supersedes. A cancelled change adds no rows. Then create the flag removal ticket of
   step 2, when there is one and a tool reaches the ticket system: on `feature_flags.board`, in
   `feature_flags.project`, as a `feature_flags.issue_type`, linked to the feature. Otherwise print it and ask for the key once a
   person has created it. Set `flag_removal` in `.espec.yaml` to the key, or to `not created` when
   the user goes on without one, and add the key to `follow_ups`. Then move: the target is `espec/changes/archive/YYYY-MM-DD-<change-name>/` using today's
   date, unless the name already starts with a date. Refuse to overwrite an existing folder. Set
   `status: archived` and `archived: YYYY-MM-DD` in `.espec.yaml` before moving. A cancelled change
   keeps `status: cancelled` and gets no `archived` date.

7. **Release note.** Start from the `## Release note` section of `pull-request.md` when the file
   exists, and update it for anything that changed since. Otherwise write a short note for the
   ticket: what shipped, which capabilities changed (added, modified, removed requirements by name),
   what was deferred and why. Add who accepted the result and when, or that it was archived without
   acceptance and why, where it is live (the rollout and its note), the ticket that removes the
   feature flag this change created (or that the flag stays, and why), and, when the change has
   success metrics, a "To check after release" list:
   each `SM-n` with its target and date, each `GM-n` with its limit and window, and who reads each. When a tool can reach
   the ticket and the user asks, post it as a comment. Never do so unasked.

8. **Move the ticket to Done / Released**, as **Ticket status** in the rules says: under the name
   `tickets.columns` in config.yaml gives it, without asking. With `tickets.move: disabled`, or
   when no tool reaches the ticket, print the move to make instead. A cancelled change moves
   nothing: say that closing its ticket is a person's decision.

## Output on success

```markdown
## Archive complete

**Change:** <change-name>
**Archived to:** espec/changes/archive/<YYYY-MM-DD-change-name>/
**Specs:** ✓ synced (<capabilities>) | no delta specs | sync skipped: <reason> | not applied (cancelled)
**Tasks:** 12/12 complete | archived with 2 open tasks: <reason>
**Accepted:** <name>, <YYYY-MM-DD> | archived without acceptance: <reason>
**Rollout:** live | partial: <who has it> | pending: <what it waits for>
**Decisions:** <n> added to espec/decisions.md, <m> superseded | none
**Metrics review due:** <YYYY-MM-DD> | no success metrics
**Flag removal:** <key>, to remove <flag> | flag kept: <reason> | not created: <reason> | no flag created
**Ticket:** <key> moved from <status> to <status> | move <key> to <status> | not moved: <reason>
```

## Guardrails

- Never archive while a spec sync is half applied. Verify, then move.
- Never delete a requirement the delta does not list under REMOVED or RENAMED.
- Never invent a current version for a MODIFIED requirement that has no main spec.
- Keep `.espec.yaml` with the folder; it is the audit record.
- Never record an acceptance nobody gave. A merged pull request is not an acceptance.
- One removal ticket per flag, from the change that created it. Never create one for a flag another
  ticket created, and never a second one.
- A cancelled change keeps every file; nothing in it is deleted and nothing from it reaches
  `espec/specs/`.
- End the reply with the usage line from the **Usage report** section of the rules, when
  `usage.report` in config.yaml asks for it.
