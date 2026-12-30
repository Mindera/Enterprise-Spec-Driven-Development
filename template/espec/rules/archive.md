# espec rules: Archiving a change

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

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
   `espec/bin/espec sync <change-name>` does this: it stops on every conflict of rule 4, plans each
   main spec, checks the result as rule 5 says, and only then writes. Run it with `--dry-run` first
   and show the plan. Apply a delta by hand only when the command cannot run, and say so.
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
   a REMOVED heading is expected to be missing. `espec sync` records the day as `synced` in
   `.espec.yaml`, and from then on `espec validate` no longer compares the deltas with the main specs.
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
