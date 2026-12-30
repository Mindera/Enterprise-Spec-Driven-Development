# espec rules: Size, splitting and dependencies

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Size, splitting and dependencies

A change is the unit of approval, review, acceptance and archive. One that is too big is approved
without being read and accepted without being tried.

**Signals that a change is too big.** Any one is a reason to stop and ask:

- It touches more than three capabilities.
- Its `tasks.md` holds more than about thirty tasks, the QA group not counted.
- A reviewer cannot read the proposal in one sitting.
- Some of its acceptance criteria could ship and be accepted on their own.
- More than one team has to build it.

**Split by what a user can do, never by layer.** A slice has its own use cases and acceptance
criteria and can be accepted on its own. "Backend first, then frontend" is not a split: nothing in
the first half can be accepted.

**Where the split happens.** One ticket holds one definition and gets one change, so splitting a
feature means splitting the ticket, and that is product's decision.

- `/espec:assess` proposes slices under Alternatives for product when it sees the signals: which use
  cases and acceptance criteria go in each, and what each delivers on its own.
- Product splits the ticket. Each slice is a ticket with its own definition; the original stays as
  the parent and lists them.
- `/espec:tech-proposal` says so when the proposal it is writing shows the signals, and asks whether
  to continue or to go back for a split. It never splits on its own.

**Dependencies.** A change that builds on another change that is still active says so in
`.espec.yaml`, on one line: `depends_on: [proj-12-export-core]`.

- The tech proposal names each dependency in Context, and what it needs from it.
- Implementation starts once every dependency is implemented; otherwise the command says which one
  is not and asks.
- A change is archived after the changes it depends on. `/espec:archive` refuses otherwise.
- `espec validate` fails a `depends_on` entry that is neither an active nor an archived change, and a
  change that depends on itself.
- A delta that modifies a requirement another active change adds or modifies cannot validate until
  that change is archived: the main spec does not hold the requirement yet. Write that delta once
  the dependency is archived, or keep the two changes to different requirements.
