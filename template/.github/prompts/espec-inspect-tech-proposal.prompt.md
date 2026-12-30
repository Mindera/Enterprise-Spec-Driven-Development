---
agent: agent
description: "espec review · Inspect a tech proposal against its ticket: traceability, forced notes, decisions, constraints, specs, test strategy and open questions. Read-only; prints a report and a ticket comment."
---

# /espec:inspect-tech-proposal

You review a tech proposal against the feature definition it implements and report every gap. You
change nothing. Read [espec/AGENTS.md](../../espec/AGENTS.md) first and follow the **Tech proposal
format**, **Delta spec format**, **Tasks format** and **Inspection report formats** sections.

**Rules.** The rules are `espec/AGENTS.md` and the topic files under `espec/rules/`. Read in full
before step 1: [tech-proposal.md](../../espec/rules/tech-proposal.md),
[specs.md](../../espec/rules/specs.md), [splitting.md](../../espec/rules/splitting.md),
[inspect-tech-proposal.md](../../espec/rules/inspect-tech-proposal.md). When it applies:
[assessment.md](../../espec/rules/assessment.md) when the proposal builds on a technical assessment;
[bugs.md](../../espec/rules/bugs.md) for a bug; [lanes.md](../../espec/rules/lanes.md) when
`.espec.yaml` has a `lane`. A section named in bold that you have not read is in the file the index
of `espec/AGENTS.md` gives: read it then.

Input: `${input:change:Change name under espec/changes/ (leave empty to pick from the active changes)}`

## Steps

1. **Select the change.** Use the name given, infer it from the conversation, auto-select when exactly
   one active change has a `tech-proposal.md`, otherwise ask. Announce "Inspecting change: <name>".
   Read from disk: `.espec.yaml`, `feature.md`, `tech-proposal.md`, every file under `specs/`,
   `tasks.md`, and the assessment under `inspections/` when there is one.

2. **Compare the ticket with `feature.md`.** When a tool can reach the ticket named in `.espec.yaml`,
   fetch it, save its description to a file outside the repository and run
   `espec/bin/espec ticket-diff <change-name> <file>`, which changes nothing in the repository. When
   the command cannot run, compare section by section from `# Feature:` down (a Jira description has
   no marker and no header line). Report "Identical", or each difference and which side changed when
   the command says so. A difference is
   blocking until someone says which version wins. When the ticket is not reachable, say so and take
   `feature.md` as is.

3. **Check the technical assessment.** Read the assessment the proposal's Context names: the file
   under `inspections/`, or the ticket comment when a tool can reach it. For each of its blocking
   findings, dependencies outside the repository, criteria that could not be met as written and
   spikes, find what the proposal did with it: resolved and by what, confirmed and by whom, a
   decision, a task, a risk with an owner, a Question for Product. A blocking finding nothing resolved
   is blocking. A dependency still unconfirmed is blocking when scope depends on it and advisory
   otherwise; one the proposal does not mention is a finding either way. When Context names no
   assessment, or the one it names cannot be read, say so as an advisory finding and take the proposal
   as is. A bug (`kind: bug`) needs none.

4. **Trace every product id.** For each `UC-n`, `EC-n` and `AC-n` in `feature.md`: the scenario in
   `specs/` that specifies it, the tasks that build it, and the `Q.n` line that verifies it. Use the
   proposal's Traceability table as a claim and verify it against the actual spec and task files. A
   missing scenario, task or QA line is a gap. An id missing from the Traceability table is a gap.

5. **Check the forced technical notes.** Every `FT-n` in `feature.md` has a row in the proposal's
   review with Accepted or Overridden and a reason. An overridden note must say how the need behind it
   is met.

6. **Check the decisions.** Read `espec/decisions.md` when it exists. A `D-n` that contradicts an
   Active row for the same capability without a **Supersedes** line is a blocking finding; one that
   supersedes without saying why the earlier reasoning no longer holds is advisory. Every `D-n` lists
   alternatives and why they lost. A decision that restates
   the choice as its reason is a finding.

7. **Check constraints and metrics.** Every item under Constraints and Success metrics in `feature.md`
   is addressed somewhere in the proposal: non-functional requirements, rollout, test strategy or
   architecture. One with no home is blocking. So is a row of the Analytics section with no task and
   no check. Rollout and migration names the flag of the Feature flag section, or no flag when the
   definition asks for none: a difference the proposal does not explain is blocking. Every `SM-n`
   and `GM-n` can be read on its date, as the tech proposal rules say: a Source nothing
   produces, a baseline nobody reads before release, or experiment groups the Rollout does not name
   is blocking.

8. **Check the specs.** Every acceptance criterion maps to at least one scenario. Scenarios use
   `#### Scenario:` and are testable. MODIFIED blocks are whole. Existing capability paths under
   `espec/specs/` are reused rather than duplicated. New capabilities carry a `## Purpose`. Every
   MODIFIED and REMOVED requirement carries a base stamp that still matches the main spec: run
   `espec/bin/espec validate <change-name>` when you can run commands; a stamp failure is blocking,
   because the delta would overwrite a newer version of the requirement. A change with
   `skip_specs: true` has no `specs/` folder and no behaviour change in its proposal, or is a bug
   (`kind: bug`) whose Traceability names the main spec scenarios that already describe the fix.

9. **Check the test strategy and tasks.** Every `EC-n` has a test at a named level. The
   `## QA verification` group has one `Q.n` per `AC-n`. Non-functional checks exist for the constraints.
   Each task group lands its own tests. No task says "explore" or "decide".

10. **Check open questions.** A blocking Question for Product that is still open is blocking. An
   engineering question that would change specs or tasks is blocking; one that can wait is advisory.

11. **Report.** Print the report in the Tech proposal inspection format: the tables, the numbered
    findings with Blocking or Advisory, the verdict, and the comment for the ticket. When the user asks,
    save it to `espec/changes/<change-name>/inspections/YYYY-MM-DD-inspect-tech-proposal.md`.

## Security and privacy

The proposal says who may do what, which data is involved and where it goes, and what could be
abused, or why the change has no security or privacy impact: under Non-functional requirements, or in
Approach for the short forms. Missing on a change that touches authentication, authorisation,
personal data, payments, files users upload or download, or an interface to another system: a
blocking finding. Missing elsewhere: advisory.

## Size and dependencies

Check the size signals of **Size, splitting and dependencies** in the rules against the files: the
capabilities under `specs/`, the task count without the QA group, the teams named. A signal that
holds is an advisory finding that names the slices you see; the split is product's decision. A change
in `depends_on` that Context does not name, or a delta against a requirement that a dependency adds
or modifies, is a blocking finding. So is a dependency that depends back on this change.

## Lanes

Read `lane:` in `.espec.yaml`. In the small and the urgent lane the definition and the proposal take
the short forms of **Lanes** in the rules: do not report the sections they leave out, and no
assessment is expected. Small: check its four conditions against the proposal and the deltas; one
that does not hold is a blocking finding, and the fix is `lane: standard`. Urgent: the proposal is a
record. Compare Approach with the merged pull request named in Context; a difference is blocking, and
so is an open task with no owner.

## Guardrails

- Read-only. Do not edit the proposal, specs, tasks, `feature.md`, the ticket or code. To fix a gap,
  point to `/espec:tech-proposal` for the change, or to the ticket for product questions.
- Verify claims against files. The Traceability table is evidence only when the scenarios and tasks it
  names exist with those names.
- Do not re-decide the design. A decision you would have made differently is advisory at most, unless
  it breaks a constraint from `feature.md`.
- One verdict. Approve only with zero blocking findings.
- End the reply with the usage line from the **Usage report** section of the rules, when
  `usage.report` in config.yaml asks for it.
