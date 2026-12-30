# espec rules: Baselines

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Baseline rules (`/espec:baseline`)

A capability that exists in the code and has no main spec gets its first spec from a baseline: what
the code does today, with evidence. It is how a project that adopts espec on an existing codebase
gets its specs, one capability at a time, starting with the one the next change will touch.

1. One capability per run. A capability that already has a main spec is never baselined again:
   archive-clean corrects it and changes modify it.
2. Every scenario cites the code that implements it and the test that exercises it, or says there is
   none, and is marked Observed or Inferred.
3. The spec says what the code does, not what it should do. Behaviour that looks unintended, that the
   documentation claims and the code does not show, or that nothing confirms is not written as a
   requirement: it is a question for an owner in the report.
4. The report goes to `changes/archive/YYYY-MM-DD-baseline-<capability>/baseline.md` and holds the
   evidence, the questions, what was not read and the full proposed spec. Nothing is written to
   `espec/specs/` until the user confirms.
5. On confirmation the spec is created and `espec validate` runs; the report records both. The pull
   request carries the spec and the report, and the reviewer reads one against the other.
6. A baseline changes no code, no tests and no existing spec.
