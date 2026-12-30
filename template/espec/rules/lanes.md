# espec rules: Lanes

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Lanes

Every behaviour change travels in one of three lanes. The lane is the `lane:` line in `.espec.yaml`;
a change without it is in the standard lane. A lane changes how much paper a change carries and when
it is written. It never removes the human review of the code, the tests, or the record in the specs.

| Lane | For | What it changes |
|------|-----|-----------------|
| `standard` | Everything else | Nothing: the four phases as described |
| `small` | A change one reviewer can judge whole in one sitting | Short definition and proposal, one pull request, one approval |
| `urgent` | Production is broken or at risk now | The fix ships first; the paper is written after, by a date |

A pull request that changes no observable behaviour (a refactor, a dependency update, tooling,
tests, documentation) needs no change and no lane. Its description says so in a line that starts
with `espec: no behaviour change`, followed by the reason, and the reviewer confirms it by approving.
A refactor whose plan deserves review can still take a change with `skip_specs: true`.

### Small lane

A change qualifies when all of this holds:

- It touches one capability and adds no screen or flow.
- It adds or changes no API, contract, data model or migration.
- It needs nothing from another team.
- One reviewer can judge the definition, the plan and the code together in one sitting.

Typical: wording, a label, a default, a limit or threshold, a validation message, an ordering, a
configuration value. When in doubt it is not small. The author proposes the lane and the reviewer
accepts it by approving. Either can send the change to the standard lane at any time by setting
`lane: standard`, and the full forms then apply.

What is different:

- **Definition.** `feature.md` needs only the Human aimed summary, Why, What, Out of scope, Acceptance criteria (`AC-n`) and
  Open questions (`templates/small.md`): no use cases, edge cases or UI design section, no prototype
  and no analytics follow-up. It says so when it ships behind a feature flag. A bug keeps its bug
  report. The product boundary applies as always, and Product still owns the what: the ticket holds
  the same text.
- **No inspection and no assessment are required.** Both commands still run when asked.
- **Proposal.** `tech-proposal.md` needs only Context, Approach, Traceability, Test strategy and
  Questions for Product. Delta specs follow the usual rule: behaviour the main specs describe, or
  should describe, gets a delta.
- **One pull request, one approval.** The change folder and the code travel together.
  `/espec:implementation` may start while the status line reads In review. The reviewer approves the
  definition, the proposal and the code at once, by setting the status line to Approved in that pull
  request. `espec validate` fails the pull request until they do.
- **Archive** is unchanged.

### Urgent lane

For an emergency only: production is broken or at risk now (an incident, a vulnerability being
exploited, data being lost or corrupted, a legal deadline that cannot move). A tight delivery date is
not an emergency. A named person accountable for production declares it.

The fix comes first:

1. `espec/bin/espec new <change-name> --kind bug --lane urgent --declared-by "<name>"` writes
   `.espec.yaml` and nothing else: `lane: urgent`, `declared_by`, and `catch_up_by`, one week ahead.
2. The fix pull request carries that file. Its description says that it is urgent, who declared it,
   what is broken, what the fix changes and how to roll it back
   (`.github/PULL_REQUEST_TEMPLATE/espec-urgent-fix.md`). A person other than the author reviews it
   before merge. A test that reproduces the problem ships with the fix, or is the first task of the
   catch-up.

The paper comes after, before `catch_up_by`:

3. `/espec:tech-proposal <change-name>` writes the record of what shipped: the bug report (or the
   short definition), the proposal in its short form with the root cause and the merged pull request
   named in Context, the delta when the fix changed behaviour the main specs describe, and `tasks.md`
   with what was done checked and what is still owed open: the missing test, the workaround to
   remove, the proper fix.
4. A reviewer approves the record, the open tasks are done or moved to a change of their own, and
   `/espec:archive` closes it. No `pull-request.md` is needed: the fix already merged.

The debt stays visible until then. `espec list` shows the lane and the date, and `espec validate`
fails an urgent change whose date has passed, on every pull request. Moving `catch_up_by` is an edit
to `.espec.yaml` in a reviewed pull request, with the reason in its description.

### Code that travels with no change

`lanes.untracked_changes` in `config.yaml` sets what CI does with a pull request that changes code,
touches no folder under `espec/changes/` and does not say `espec: no behaviour change`: `warn` (the
default) annotates it, `require` fails it, `off` skips the check. Files under `espec/`, `.github/`
and `.claude/`, Markdown files, and `.gitignore`, `.gitattributes`, `.editorconfig` and `CODEOWNERS`
are not code for this check.

CI makes this check, and the one that keeps the main specs behind the archive, with
`espec/bin/espec pr-check --base <ref> --body-file <file>`. It reads git and `config.yaml` only: the
workflow `espec init` installs runs it on GitHub, and any other CI system runs the same line.
