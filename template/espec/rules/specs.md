# espec rules: Main specs and delta specs

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Spec format (main specs in `espec/specs/`)

```markdown
# <Capability name> Specification

## Purpose
<!-- One or two sentences: what this capability is for. -->

## Requirements

### Requirement: <name>
The system SHALL <behaviour>.

#### Scenario: <name>
- **GIVEN** <optional initial state>
- **WHEN** <condition or action>
- **THEN** <observable outcome>
- **AND** <additional outcome>
```

Rules:

- Requirements use `### Requirement:` headings and SHALL or MUST. Avoid should and may.
- Scenarios use exactly four `#` characters: `#### Scenario:`. Three hashes or bullets are not parsed.
- Every requirement has at least one scenario. Scenarios are testable.
- Requirement names are unique within a spec and under 50 characters. They are the identifiers that
  deltas and the archive step match on.
- Specs describe observable behaviour, inputs, outputs, errors and constraints. Class names, libraries,
  endpoints chosen for internal reasons and execution details belong in the tech proposal.
- Specs describe the code on the main branch, not what a given user sees today. A rollout flag stays
  out of a requirement; a lasting condition such as a plan, a role or a market goes in. Where a
  change is live is recorded with the change (see **Merged, live and rolled back**).
- Keep a requirement's description (text between the heading and its first scenario) short. One
  behaviour per requirement; put examples and edge cases in scenarios.

## Delta spec format (in `changes/<change-name>/specs/`)

A delta states only what changes in a capability. It is applied to the main spec at archive time.

```markdown
# <capability> Delta Specification

## Purpose
<!-- New capabilities only. Delete this section when the main spec already exists. -->

## ADDED Requirements
### Requirement: <name>
...full requirement with scenarios...

## MODIFIED Requirements
### Requirement: <existing name>
<!-- espec:base <hash> -->
...the FULL updated requirement, every scenario included, not a diff...

## REMOVED Requirements
### Requirement: <existing name>
<!-- espec:base <hash> -->
**Reason:** <why>
**Migration:** <what replaces it, if anything>

## RENAMED Requirements
- FROM: `### Requirement: <old name>`
- TO: `### Requirement: <new name>`
```

Rules:

- Use one delta file per capability: `specs/<capability>/spec.md`. Use the exact existing path for a
  capability that already has a main spec.
- MODIFIED must carry the whole requirement block. Partial content loses detail at archive time.
  If you only add new concerns to an existing capability, use ADDED instead.
- REMOVED needs a reason and a migration note.
- Every MODIFIED and REMOVED requirement carries a **base stamp**, `<!-- espec:base <hash> -->`, right
  under its heading: the hash of the main spec requirement it was written against. Never write it by
  hand: `espec/bin/espec stamp <change-name>` writes it. `espec validate` fails when the requirement
  has changed in the main spec since, which is how two changes editing the same requirement are kept
  from overwriting each other. Then re-read the main spec, merge its new text into the delta, and run
  `espec/bin/espec stamp <change-name> --rebase`. A MODIFIED requirement that follows a RENAMED entry
  is stamped against the old name.
- `skip_specs: true` in `.espec.yaml` means the main specs need no change, and the change has no
  `specs/` folder: a pure refactor, tooling or docs change, or a bug fix that restores behaviour the
  main specs already describe. Do not invent a requirement to fill the folder.
