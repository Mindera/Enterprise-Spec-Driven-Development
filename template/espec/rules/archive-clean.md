# espec rules: Archive clean

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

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

## Measuring the process

`/espec:archive-clean` ends its report with a **Process health** section, computed from the
`.espec.yaml` files of the changes archived since the previous report and of the active ones. It
counts; it does not judge. `espec/bin/espec health` does the counting: copy its table, and read from
each `pull-request.md` the one row it cannot count, deferred work with no follow-up.

- Changes archived, by kind and by lane, and the median number of days from `created` to `archived`.
- The median days to each step, from the dates in `.espec.yaml`: defined, proposed, approved,
  implemented, archived. It shows where changes wait.
- Urgent changes, and how many passed their `catch_up_by` before the paper was written.
- Changes archived without acceptance, with open tasks, or without syncing their deltas.
- Success metrics: met, partly met, not met, not measured, and reviews that are overdue.
- Changes not live for everyone yet, with the oldest.
- Changes cancelled, and active changes that have not moved for more than thirty days, by status.

Read the trend from one report to the next, with the team. These are signals about the process, never
a ranking of people, and none of them is a target: a lane used more or a median that drops is a
question to ask, not a result to reward.
