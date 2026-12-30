# espec rules: Merged, live and rolled back

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Merged, live and rolled back

Merging is not releasing. The main specs describe what the code on the main branch does. Whether
users have it yet is a fact about the rollout, and it is recorded with the change, not in the specs.

- A rollout flag, a staged percentage or a pending store release is not behaviour: keep it out of
  requirements. A lasting condition (a plan, a role, a market, a platform) is behaviour: the
  requirement states it.
- `/espec:archive` runs once the code is merged, so the specs follow the code. It records where the
  change is live in `.espec.yaml` as `rollout`, with `rollout_note` saying who has it and what the
  next step waits for:

  | `rollout` | Means |
  |-----------|-------|
  | `pending` | Merged, available to nobody yet: the flag is off, the store release is in review, the release train has not left |
  | `partial` | Available to some: a staged rollout, some markets, some app versions |
  | `live` | Available to everyone it is meant for |
  | `withdrawn` | Turned off after it was available. The code is still on the main branch |
  | `reverted` | The code was removed again. The note names the commit or the change that removed it |

- The release note says the same in words. `/espec:archive-clean` lists every archived change that is
  `pending`, `partial` or `withdrawn`, asks where it stands now and records the answer.
- A tech proposal that touches a capability reads the archived changes on it that are not `live`:
  their behaviour is in the specs and on the main branch, and not yet in front of users.
- Where QA can only verify after the merge, because staging deploys from the main branch, the pull
  request merges with the `Q.n` lines it could not run still open, named under Deviations and
  deferred work, behind a flag or ahead of the release. The change stays `in-progress` until QA
  checks them, and the archive waits.

### Removing a feature flag

A flag is created to be deleted. The change that created it leaves the ticket for that behind, so
that nobody has to remember it.

- **When.** `/espec:archive` archives a change whose definition says the flag is `new`, or names
  this ticket as the one that introduces it. A change that only uses a flag another ticket created
  leaves nothing: that ticket carries the removal.
- **What happens.** The archive writes the removal ticket from the file in
  `feature_flags.template`, shows it with its plan, and once the user has chosen to archive creates
  it through the tool that reaches the ticket system: on `feature_flags.board`, in
  `feature_flags.project` (empty: next to the feature), as a `feature_flags.issue_type`, linked to
  the feature. It records the key in
  `.espec.yaml` as `flag_removal` and under `follow_ups`, and names it in the release note. With no
  tool, it prints the ticket and asks for the key once a person has created it; archiving without
  one is recorded as `flag_removal: not created` and said in the release note. A change that
  already has `flag_removal` gets no second ticket.
- **When not.** `feature_flags.removal_ticket: disabled` in `config.yaml` (absent means `enabled`):
  no ticket, and the release note says the flag is still in the code. A flag that stays for good, a
  switch operations keep, is no debt: Rollout and migration in the tech proposal says so with the
  reason, and the archive records that reason as `flag_kept`. A cancelled change leaves no ticket.
- **The removal itself** waits until the flag is on for everyone it is meant for (`rollout: live`)
  and for every ticket that shares it. `/espec:archive-clean` says so when it records that such a
  change went live, and names the ticket. Removing the flag changes nothing a user sees: its pull
  request says `espec: no behaviour change`.

The flag removal ticket, as `espec/templates/flag-removal-ticket.md` holds it. A project that wants
another text points `feature_flags.template` at a file of its own.

```markdown
# Remove feature flag: <flag name>

**Introduced by:** PROJ-123 · **Flag:** <name> · **Turned on by:** <who, from the feature definition>

## Why
<!-- One line: what the flag was created to release. A flag that outlives its release is a second
     path to test and a switch that can turn a shipped feature off. -->

## Remove when
<!-- The flag is on for everyone it is meant for, and has stayed on: the condition and the date, from
     "Turned on" in the feature definition and the Rollout of the tech proposal. -->

## Also released behind it
<!-- Every ticket that shares the flag. The removal waits for all of them. "Nothing" when it gates
     this feature only. -->

## Done when
- The flag, and everything that exists only while it is off, is gone from the code, the
  configuration and the flag system.
- Users see what they see today with the flag on.
- The pull request says `espec: no behaviour change`: a flag is not behaviour, so no spec changes.
```

### Rolling back

What to do depends on what was undone.

| What happened | The specs | The change |
|---------------|-----------|------------|
| Turned off, code stays: a flag switched off, a rollout halted, a store release pulled | Unchanged. They describe the code | `rollout: withdrawn`, with the reason in `rollout_note` and a comment on the ticket. Back on: `partial` or `live` again. Never coming back: remove the code with a change of its own, whose delta holds the REMOVED requirements |
| Code reverted before the archive | Unchanged. The delta was never applied | Uncheck the tasks the revert undid and set `status: proposed`. The approval stands unless the cause changes the design, which sets the proposal back to In review. Not coming back: cancel it with `/espec:archive` |
| Code reverted after the archive, and no later change touched the same requirements | Revert the archive commit in the same pull request as the code. The specs return to what they were and the folder returns to `espec/changes/` | As the row above: back to `proposed`, or cancelled |
| Code reverted after the archive, and later changes built on it | A new change restores the truth: its delta removes or modifies the requirements, like any change. Urgent lane when production is the reason | The archived change gets `rollout: reverted`, and its note names the new change |

A rollback is never a hand edit of `espec/specs/`. The change that was rolled back keeps its folder:
it is the record of what was tried. Its success metrics are recorded as not measured, with the
reason.
