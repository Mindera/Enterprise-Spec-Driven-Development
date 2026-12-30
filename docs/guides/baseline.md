# Baseline an existing capability

espec assumes the main specs describe the system as it is. A codebase that is older than its specs
has none, and the first change to an unspecified capability can only add requirements: it cannot say
what it modifies. A baseline writes the first spec of one capability from the code and its tests,
with evidence for every scenario, and only on your confirmation.

| | |
|---|---|
| Command | `/espec-baseline <capability> [paths or screens]` |
| Who | A developer who knows the capability. An owner answers the questions. A reviewer reads the pull request. |
| Input | A capability name in kebab-case, and optionally where to look |
| Output | A report with the evidence and the proposed spec. On confirmation, `espec/specs/<capability>/spec.md` |
| Time | An hour or two per capability, most of it on the questions |
| Rules | [espec/rules/baseline.md, Baseline rules](../../template/espec/rules/baseline.md#baseline-rules-especbaseline) |

## When to run it

- Before the first change that modifies a capability that has code and no spec.
  `/espec-tech-proposal` says so when it meets one.
- One capability at a time, starting with the one the next change touches. Do not try to baseline
  the whole system: specs nobody needs yet go stale before anyone reads them.
- Never on a capability that already has a spec. [Archive clean](09-archive-clean.md) corrects an
  existing spec; a change modifies it.

## Run it

```text
/espec-baseline payment-reminders src/reminders
```

1. **The surface.** The command lists the entry points it found: routes, screens, jobs, events.
   Add what is missing. What it will not read is listed under Not covered, so the limits of the
   baseline are known.
2. **Evidence.** It reads the code and the tests, runs the tests when it can, and drafts one
   requirement per behaviour. Every scenario cites the code that implements it and the test that
   exercises it, or "none", and is marked Observed or Inferred.
3. **Questions.** Behaviour that looks unintended, that the documentation claims and the code does
   not show, or that nothing confirms is not written as a requirement. It is a question for an
   owner. Answer them: "intended" puts the behaviour in the spec, "a bug" starts a
   [bug report](01-feature-definition.md#reporting-a-bug).
4. **The report** is written to `espec/changes/archive/YYYY-MM-DD-baseline-<capability>/baseline.md`
   and shown, with the full proposed spec. Then the command stops and asks: write the spec, write it
   without the Inferred scenarios, or report only.
5. **Apply.** On confirmation it creates the spec, runs `espec validate` and records both in the
   report.

Open a pull request with the spec and the report. The reviewer reads one against the other: every
requirement should be something they recognise the system doing.

## What good looks like

- Every scenario has a code path, and most have a test. The ones without are the test gap, listed.
- The spec reads as behaviour a user or a caller can observe. No class names, no internals.
- Nothing in it is a wish. What the system should do and does not is a feature definition or a bug.
- The questions were answered by someone who owns the behaviour, not guessed.

## Common problems

| Symptom | Cause | Fix |
|---|---|---|
| The spec describes how the code is built | The draft followed the code's structure | Ask for requirements a user could verify without reading the code. Internals belong nowhere in a spec |
| Half the scenarios are Inferred | Thin tests, or the command did not find the right paths | Give it the paths. Write the spec without the Inferred scenarios and let the next change add them with tests |
| The baseline records a bug as a requirement | Nobody answered the question | Unintended behaviour stays out of the spec. Raise a bug report; its fix adds the requirement |
| The capability is too big to baseline in one run | It is several capabilities | Split it by what users do. One spec per capability, as for changes |
| CI: "espec/specs/ changed, but no change was archived" | The report was not committed with the spec | Commit `baseline.md` under `espec/changes/archive/` in the same pull request |
