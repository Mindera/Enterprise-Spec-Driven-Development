# espec rules: Acceptance and success metrics

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Product acceptance and success metrics

A change is not finished when it merges. It is finished when the person who asked for it has seen it
work, and when someone has looked at whether it did what it was for.

### Acceptance

When `pull-request.md` is written, `/espec:implementation` prints an **acceptance request** for the
ticket. The developer posts it once the behaviour is somewhere the accepter can use it: before the
merge when there is a preview, a staging environment or a flag, right after it otherwise. The ticket
moves to Ready for acceptance with it (**Ticket status**).

```markdown
**Acceptance request · <title> (<ticket>)**

Try it: <the environment, build or flag, and how to get there>

| Criterion | What you should see | Verified by |
|-----------|---------------------|-------------|
| AC-1: <name> | <the THEN of the criterion, in one line> | Q.1: <name>, <date>, <environment> |

Differs from the definition: <each deviation in one line, or "Nothing">
Not in this change: <deferred work, or "Nothing">

Reply "Accepted", or say which criterion is not as defined.
```

- The accepter is the product owner named in `feature.md`. For a bug it is the reporter. For an urgent
  change it is the person in `declared_by`, who confirms the fix in production.
- Accepting is a look at the working behaviour against the definition, not a second QA pass. The
  answer goes on the ticket.
- The Verified by column copies the end of each `Q.n` line: who verified the criterion, when and
  where. A criterion whose `Q.n` line is unchecked reads "Not verified yet". The request never says
  QA verified something a developer's own run checked.
- "Not as defined" has two outcomes. The code does not do what `feature.md` says: the change is not
  done, and its tasks are reopened. The accepter wants something `feature.md` does not say: that is
  new scope, a tech proposal update or a change of its own.
- `/espec:archive` records the acceptance in `.espec.yaml` as `accepted_by` and `accepted`, from the
  ticket when a tool can read it and from the user otherwise. Without one it pauses. Archiving anyway
  needs a reason, recorded as `archived_without_acceptance` and in the release note.

### Success metrics

- Every `SM-n` and `GM-n` in `feature.md` says what is read, where, against what and when, in the
  format of **Measuring success**. Its owner reads it.
- `/espec:archive` records `released` in `.espec.yaml`: the day the change first reached users, or
  the planned day while the rollout is `pending`. It lists every `SM-n` and `GM-n` in the release
  note under "To check after release", with its target or limit and the date `release + <n>d`
  resolves to, asks for a date the definition does not give, and writes the latest Read on to
  `metrics_review_due`. A change with no metrics gets neither. A definition whose metrics are free
  text, written before this format, is read as it is: archive asks for each date.
- `/espec:archive-clean`, or an automation reading `espec metrics`, lists the archived changes whose
  `metrics_review_due` has passed and that have no `metrics_reviewed`, and gets the outcome of each
  metric: the number read, and met, not met or not measured for an `SM-n`, held or breached for a
  `GM-n`, per group when there was an experiment. The answer is recorded in the archived
  `.espec.yaml` as `metrics_reviewed` and `metrics_outcome`, one result per id, and printed as a
  comment for the ticket. A change still waiting for its review is never listed for pruning.
- A metric that was not met is a product decision, not a defect. The comment asks product what
  follows: nothing, a new ticket, or a rollback.

### Deferred work and spikes

Work a change leaves undone does not disappear at archive.

- Every item deferred in `pull-request.md`, and every task still open, names where it continues: a
  ticket, another change, or "dropped", with who agreed. `/espec:implementation` asks for it when it
  writes the description, and `/espec:review` reports an item that has none.
- `/espec:archive` pauses on a deferred item with no destination. It records the destinations in
  `.espec.yaml` as `follow_ups`, on one line, and lists them in the release note.
- A spike the proposal runs as a task records its result in the task line. A result that changes a
  decision sets the proposal back to In review, like any change to an approved design.
