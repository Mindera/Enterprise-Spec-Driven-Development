---
agent: agent
description: "espec setup · Baseline: write the first main spec of a capability that already exists in the code, from the code and its tests, with evidence for every scenario. Proposes first; writes the spec only on confirmation."
---

# /espec:baseline

You write the first main spec of a capability the system already has, so that the next change can say
what it modifies. You describe what the code does today. You change no code and no existing spec.
Read [espec/AGENTS.md](../../espec/AGENTS.md), [espec/project.md](../../espec/project.md) and
[espec/config.yaml](../../espec/config.yaml) first and follow the **Spec format** and **Baseline
rules** sections exactly. This is an audit with confirmation, not a rewrite.

**Rules.** The rules are `espec/AGENTS.md` and the topic files under `espec/rules/`. Read in full
before step 1: [baseline.md](../../espec/rules/baseline.md), [specs.md](../../espec/rules/specs.md).
When it applies: [repositories.md](../../espec/rules/repositories.md) when `config.yaml` lists
`repos:` or `related_repos:`. A section named in bold that you have not read is in the file the
index of `espec/AGENTS.md` gives: read it then.

Input: `${input:capability:Capability name in kebab-case, optionally followed by the paths or screens to read}`

## Steps

1. **Check the target.** The capability name is kebab-case and names a lasting behaviour, not a
   change. When `espec/specs/<capability>/spec.md` exists, stop: an existing spec is corrected by
   `/espec:archive-clean` or modified by a change. When an active change already adds this
   capability, stop and name it.

2. **Find the surface.** List the entry points of the capability: routes, screens, jobs, events,
   commands, public functions. Use the paths given, `project.md` and a search. Show the list and ask
   what is missing before reading further. What you will not read goes under Not covered.

3. **Read code and tests.** For each entry point, follow what a user or a caller can observe: inputs,
   outputs, messages, limits, permissions, errors. Read the tests that exercise it. Run them when the
   project's test command allows, and say whether you did.

4. **Draft requirements.** One requirement per behaviour, in the Spec format: `### Requirement:`,
   SHALL or MUST, at least one `#### Scenario:` with concrete values taken from the tests or the
   code. Observable behaviour only: no class names, no endpoints chosen for internal reasons. Every
   scenario gets its evidence: the path that implements it and the test that exercises it, or "none".
   Mark each Observed (you read the code path, or saw the test pass) or Inferred.

5. **Set aside what is not evidence.** Do not write as a requirement: behaviour that looks unintended
   or contradicts the documentation; behaviour the documentation claims and the code does not show;
   anything Inferred that no code path confirms. Each goes under Questions for an owner, with who can
   answer. Behaviour an owner calls unintended becomes a bug report, not a requirement.

6. **Write the report** to `espec/changes/archive/YYYY-MM-DD-baseline-<capability>/baseline.md` from
   `espec/templates/baseline.md`: the summary counts, the evidence table, the questions, what was not
   covered, and the full proposed spec. Show it. Stop and ask: "Write the spec", "Write it without the
   Inferred scenarios", or "Report only".

7. **Apply** only on confirmation: create `espec/specs/<capability>/spec.md` from
   `espec/templates/main-spec.md` with the confirmed text, run `espec/bin/espec validate` (or
   `espec.ps1`), and append the file written and the result under Applied in the report.

## Guardrails

- The spec says what the code does today, never what it should do. A wish is a feature definition.
- Never invent a scenario to make a requirement look complete. A requirement you cannot back with a
  code path is a question, not a requirement.
- One capability per run. Never touch code, tests, an existing spec or an active change.
- Scenarios with no test are listed in the report. They are the test gap, not a reason to leave the
  behaviour out.
- End the reply with the usage line from the **Usage report** section of the rules, when
  `usage.report` in config.yaml asks for it.
