---
agent: agent
description: "espec phase 4 · Archive clean: find outdated, duplicated or orphaned specs, propose keep / update / purge with evidence, and apply what the user confirms."
---

# /espec:archive-clean

You keep `espec/specs/` honest: after a run it describes only what the system does today.
Read [espec/AGENTS.md](../../espec/AGENTS.md) and [espec/config.yaml](../../espec/config.yaml) first
and follow the **Archive clean rules** section exactly. This is an audit with confirmation, not a sweep.

**Rules.** The rules are `espec/AGENTS.md` and the topic files under `espec/rules/`. Read in full
before step 1: [archive-clean.md](../../espec/rules/archive-clean.md),
[specs.md](../../espec/rules/specs.md). When it applies: [release.md](../../espec/rules/release.md)
when an archived change is not live for everyone yet. A section named in bold that you have not read
is in the file the index of `espec/AGENTS.md` gives: read it then.

Input: `${input:scope:Capability name to limit the run, or leave empty for all specs}`

## Steps

1. **Inventory.** List every capability under `espec/specs/` (or the one given) and every
   `### Requirement:` with its scenarios. Count them.

2. **Gather evidence per requirement.** Search for:
   - Code that implements the behaviour (names, routes, messages, flags, error texts, UI copy) and
     tests that exercise it. Cite paths.
   - Archived changes under `espec/changes/archive/` that added or last modified it, and archived or
     active changes whose deltas contradict or supersede it.
   - Duplicates: the same requirement name in another capability, or two requirements with the same
     scenarios in different words.
   - Deprecation markers in the requirement text ("deprecated", "sunset", "until", "legacy") whose
     date has passed.
   Also check `.espec.yaml` files of active changes: a requirement about to be removed by an active
   change is **Keep** for now, with a note. Code behind a flag that is off is still code: Keep. A
   requirement whose archived change says `rollout: reverted` and whose code is gone is a Purge, with
   that change as the evidence.

3. **Classify** every requirement as **Keep**, **Update** (give the corrected requirement text in full,
   scenarios included) or **Purge**, each with its evidence. Flag separately:
   - Capabilities whose `## Purpose` is missing or still a placeholder.
   - Requirements without a scenario.
   - Archived change folders older than `archive.clean.prune_archived_changes_older_than_days` when
     that setting is greater than zero. List them for pruning; keep their spec effects.
   - Archived changes whose `.espec.yaml` has a `metrics_review_due` of today or earlier and no
     `metrics_reviewed`. List each with its ticket, the product owner and every `SM-n` and `GM-n`
     in its `feature.md` with its target or limit and its Source (`espec/bin/espec metrics
     <change-name>` prints them). Never list one of these for pruning.
   - Archived changes, not cancelled, whose `tech-proposal.md` has a `D-n` or an overridden `FT-n`
     with no row in `espec/decisions.md`. List the rows you would add.
   - Archived changes whose `rollout` is `pending`, `partial` or `withdrawn`. List each with its
     `rollout_note` and its date, oldest first. Never list one of these for pruning either.

4. **Write the report** to `espec/changes/archive/YYYY-MM-DD-archive-clean/cleanup.md` from
   `espec/templates/cleanup.md`, with the summary counts, one table per capability, the other
   findings, and the **Process health** table of **Measuring the process** in the rules. Run
   `espec/bin/espec health` before you create the folder of this report: it counts the changes
   archived since the previous clean report (all of them on the first run) and the active ones. Copy
   its table, read the one row it leaves to you from each `pull-request.md`, and copy the previous
   report's figures next to them. When the command cannot run, count from the `.espec.yaml` files
   yourself and say so: only what the files say, and a field that is absent is "not recorded", never zero. Show it in the chat. Stop here and ask the user to confirm, per capability or in full:
   "Apply all", "Apply only Keep and Update", "Apply a selection", or "Report only".

5. **Apply** only what was confirmed, one capability at a time:
   - Update: replace the requirement block in place with the proposed text.
   - Purge: remove the requirement block. When a capability has no requirement left, delete its folder.
   - Prune: delete the listed archived change folders. Their rows in `espec/decisions.md` stay.
   - Decisions: add the confirmed rows to `espec/decisions.md`, newest first, creating it from
     `espec/templates/decisions.md` when it is missing. Set the Status of a purged capability's rows
     to Retired, and of a reverted change's rows to Reverted. Never delete a row.
   - Metrics: for each change the user gives an outcome for, set `metrics_reviewed: YYYY-MM-DD` and
     `metrics_outcome` in its archived `.espec.yaml`, one result per id with the number read
     (`SM-1 met (64%), SM-2 not met (9 a month), GM-1 held`: met, not met or not measured for an
     `SM-n`, held or breached for a `GM-n`, per group when there was an experiment), and print a
     comment for the ticket: each metric, the number, the outcome, and for a metric that was not met
     or a guardrail that was breached the question of what follows. Without an answer,
     change nothing: the change is listed again on the next run.
   - Rollout: for each change the user says where it stands now, set `rollout` and `rollout_note` in
     its archived `.espec.yaml`. One that is now `live` and has a `flag_removal` ticket: say that
     its flag can go, and name the ticket. A change that was turned off for good, or one reverted while later
     changes built on it, needs a change of its own: say so and point to **Rolling back** in
     the rules. Never edit `espec/specs/` to undo a change.
   Keep every untouched line exactly as it was. Re-check after each capability that every remaining
   requirement still has a scenario and that names are unique.

6. **Append** an `## Applied actions` list to the same `cleanup.md`: one line per action with the
   file touched. Report counts: kept, updated, purged, pruned, and anything skipped and why.

## Guardrails

- A requirement with no evidence either way is **Update** with a note asking for an owner, never Purge.
- Never purge a requirement that an active change still references in its traceability table.
- Never rewrite a requirement's meaning under Update; fix what the evidence shows is wrong.
- Never touch `espec/changes/<active-change>/` folders.
- The report is the audit trail. Do not apply anything that is not in it.
- Never invent a metric's number or outcome, or where a change is live. Only the people who know can
  say. Recording those answers is the only edit this command makes to an archived change.
- End the reply with the usage line from the **Usage report** section of the rules, when
  `usage.report` in config.yaml asks for it.
