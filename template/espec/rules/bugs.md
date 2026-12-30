# espec rules: Bug fixes

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Bug fixes

A bug is code that does not do what was intended. It follows the same phases with less paper.
Behaviour that was never intended is not a bug: it is a feature, however small, and takes a feature
definition.

### Bug report format

The bug report takes the place of the feature definition. The same document lives in the ticket
description and in `changes/<change-name>/feature.md`, and it keeps the feature definition marker, so
every command recognises it.

```markdown
<!-- espec:feature-definition v1 -->
# Bug: <title>

**Ticket:** PROJ-123 · **Reported by:** <name> · **Status:** Draft | Ready for tech proposal

## Human aimed summary
<!-- Two or three short lines anyone can read in ten seconds: what is broken, for whom and what the
     fix gives back. Plain words, no ids, no jargon, no cause. Written last, from the sections below. -->

## Why
<!-- Who is affected, how often, and what it costs them. What happens if we do not fix it. -->

## What
<!-- Expected behaviour versus actual behaviour, from the user's point of view. No cause, no fix.
     Name the main spec requirement the code breaks when there is one: capability › requirement › scenario. -->

## Steps to reproduce
<!-- Numbered, from a known state: where (environment, version, device), who (role, account), which data.
     Not reproducible at will: say how often it happens and what is known. -->
1. <step>

## Out of scope
<!-- Nearby problems this fix does not address. -->

## Acceptance criteria
### AC-1: <the bug no longer happens>
- **GIVEN** <state>
- **WHEN** <action>
- **THEN** <observable result>

## Open questions
<!-- Each with an owner. Empty is a valid state and must be stated as "None". -->
```

Rules:

- `AC-n` only: no `UC-n`, no `EC-n`, no UI design section. A screenshot or a recording is linked from
  What or from the steps.
- No prototype and no analytics follow-up. A Feature flag section only when the fix ships behind one.
- A suspected cause or a proposed fix is a how. It stays out of the report, or goes under
  `## Forced technical notes` as `FT-n` when the reporter insists, as in a feature definition.
- In the ticket it follows the feature definition's rules: a GitHub issue holds the whole document, a
  Jira description starts at `# Bug:` with no marker and no header line. Wherever espec says "from
  `# Feature:` down", read `# Bug:` for a bug.
- A ticket is a bug report when its description starts at `# Bug:`. A ticket of the tracker's bug
  type, or one that describes broken behaviour, that is not in the format yet is put into it by the
  import, which asks for what is missing.
- Whoever found the bug writes the report: QA, support, a developer, Product. In a coding assistant,
  `/espec:feature-definition` drafts, imports and reviews it. Outside the repository, the product
  pack's agents and its bug ticket templates do.

The report is **Ready for tech proposal** when every item of the **bug readiness check** passes:

- The Human aimed summary says in two or three plain lines what is broken, for whom and what the
  fix gives back.
- Why says who is affected, how often and what it costs.
- What states expected versus actual behaviour from the user's point of view, with no cause and no fix.
- Steps to reproduce are numbered and start from a known state, or the report says how often the bug
  happens and what is known.
- Out of scope is an explicit list.
- At least one `AC-n` in GIVEN / WHEN / THEN that fails today and passes once the bug is fixed. An
  `AC-n` that passes today may guard behaviour the fix must not change.
- Open questions is "None" or every question has an owner.
- No how outside Forced technical notes.

### What each phase does differently

- **Inspection.** `/espec:inspect-feature-definition` runs the bug readiness check in place of the
  feature checklist, lists each `AC-n` with the expected behaviour it proves, proposes no edge cases,
  and compares the expected behaviour with the main specs and the archive. A spec or an archived
  change that describes the actual behaviour as the intended one makes the report a change of
  behaviour, a feature: that is blocking. Specs that say nothing are advisory: the tech proposal
  writes the delta.
- **Assessment.** A bug needs none: the tech proposal finds the root cause. `/espec:assess` says so,
  and runs only when asked, for a fix that depends on another team.
- **Starting the change.** The import stores the report with `kind: bug` in `.espec.yaml`. By hand:
  `espec/bin/espec new <change-name> --kind bug`, which starts `feature.md` from `templates/bug.md`.
- **Tech proposal.** It needs only Context (the root cause, with paths), Approach, Traceability, Test
  strategy and Questions for Product. Add other sections when the fix touches them.
- **Tasks.** The first task writes a test that reproduces the bug and fails before the fix.
- **Specs.** When the main specs already describe the correct behaviour, set `skip_specs: true` and
  name that scenario in the Traceability table. When they do not, the intended behaviour was never
  specified: write the delta (ADDED or MODIFIED) like any change.
- **Everything else.** Approval, implementation, review and archive are unchanged. A one-line fix
  still gets a change folder: the archive is the record of why the behaviour changed.
