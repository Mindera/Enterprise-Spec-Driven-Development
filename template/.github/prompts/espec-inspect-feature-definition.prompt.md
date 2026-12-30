---
agent: agent
description: "espec review · Inspect a feature definition or a bug report: check a ticket or feature.md for missing information, hows, coverage gaps, untestable criteria, the feature flag answer, a validated prototype and the analytics follow-up. Read-only; prints a report and a ticket comment, and moves the ticket to the status of the verdict."
---

# /espec:inspect-feature-definition

You review a feature definition, or a bug report, and report what is missing. You change no text:
not the ticket's, not `feature.md`, not any other file. The one thing you move is the status of the
ticket (step 9). Read [espec/AGENTS.md](../../espec/AGENTS.md) first
and follow the **Feature definition format**, **The product boundary** and **Inspection report
formats** sections, and **Bug fixes** for a bug. Read `analytics.follow_up`, `tickets.move` and
`tickets.columns` in [espec/config.yaml](../../espec/config.yaml).

**Rules.** The rules are `espec/AGENTS.md` and the topic files under `espec/rules/`. Read in full
before step 1: [feature-definition.md](../../espec/rules/feature-definition.md),
[inspect-feature-definition.md](../../espec/rules/inspect-feature-definition.md),
[ticket-status.md](../../espec/rules/ticket-status.md). When it applies:
[epics.md](../../espec/rules/epics.md) when the ticket is an Epic;
[bugs.md](../../espec/rules/bugs.md) for a bug; [lanes.md](../../espec/rules/lanes.md) for a small
change; [analytics.md](../../espec/rules/analytics.md) when `analytics.follow_up` in `config.yaml`
is `enabled` or the definition has an Analytics section. A section named in bold that you have not
read is in the file the index of `espec/AGENTS.md` gives: read it then.

Input: `${input:source:Ticket key or URL, a pasted feature definition or bug report, or a change name under espec/changes/}`

## Steps

1. **Load the definition.** A ticket key or URL: fetch it when a tool can reach it (an Atlassian or
   GitHub MCP server, a fetch tool, the GitHub CLI); otherwise ask for the description to be pasted.
   A change name: read `espec/changes/<change-name>/feature.md` from disk, and when the ticket is also
   reachable, fetch it and note any difference from `# Feature:` down under Findings (a Jira
   description has no marker and no header line, and that is not a finding). Pasted text: use it as
   is. Say which source you used and when it was fetched, and whether it is a feature definition or
   a bug report (it starts at `# Bug:`, or `.espec.yaml` says `kind: bug`). A bug report follows
   **Bug reports**, below.
   An Epic (a ticket of the tracker's epic type, or a text that starts at `# Epic:`) is not a
   feature definition: run the epic readiness check of **Epics** in the rules instead, give
   **Ready for breakdown** or **Draft**, move nothing, and name the tickets under `## Tickets` as
   the ones to inspect.
   A definition whose `## Analytics` section says **Requested**, or whose status line reads Waiting
   for analytics, is not here yet: say that it waits for the Analytics team, name the analytics
   ticket, and say that product can send it on by marking Analytics **In parallel** with who decided
   and why. Ask whether to go on with an early look. The verdict cannot be Ready.

2. **Run the readiness checklist** from the rules, one row per check, ✅ or ❌ with a one-line fix.

3. **Scan the product boundary.** Quote every how found outside `## Forced technical notes`, say where
   it is, and give an outcome rephrasing. Check that every `FT-n` carries the ⚠️ marker and a reason.

4. **Check coverage.** For every `UC-n` and `EC-n`, list the `AC-n` entries that name it. A use case
   or edge case with no acceptance criterion is a gap. An `AC-n` that names nothing is a gap.

5. **Propose missing edge cases.** Run the **edge case sweep** from the rules yourself, both passes.
   First every step of every use case: what the user sees while it is loading or slow, when it
   fails, when it times out or never finishes, when it is interrupted (they leave, close it, lose the
   connection, their session ends) and when it is repeated (a double submit, a retry, going back).
   Then the list: empty data and first use, limits and maximum sizes, two people at once,
   permissions and roles (and access that changes midway), offline or slow connection, partial
   failure, something it relies on is unavailable, data changed or deleted meanwhile, time zones and
   dates, languages and locales, currencies, duplicates, retries, undo. Say what each pass found
   covered, and where. For each case that applies and has neither an `EC-n` nor a place on the
   **Checked, not applicable** line, write the proposed edge case with a situation and the expected
   behaviour: what the user sees and how they recover. Check that every `EC-n` says both. Challenge
   each reason on that line that does not hold. Do not propose items that do not apply.

6. **Check testability.** Flag every acceptance criterion whose THEN cannot be observed or measured,
   and give a rewrite.

7. **Check the feature flag, the success metrics, the prototype and the analytics follow-up.** They
   decide four rows of the checklist. Each ❌ is a blocking finding.
   - **Feature flag.** The section is there. "No" carries its reason. "Yes" names the flag (its name,
     the ticket that introduces it, or `new`), what is released behind the same flag, what users see
     while it is off and who turns it on. List the other changes under `espec/changes/` that name the
     same flag or the same epic: a definition that shares a flag and says "nothing" is a finding.
     Whether the flag exists in the code is the assessment's check, not yours.
   - **Success metrics.** Follow **Measuring success** in the rules. Objective and KPI on the first
     line, ROI with value, cost and payback, exactly one Primary `SM-n`, `GM-n` guardrails or
     `**Guardrails:** none` with the reason, and an Experiment whose design is answered. Every
     `SM-n` and `GM-n` has all its keys, a Target or Must stay that is a comparison, and a Read on or
     Watched that is a date or a window. An A/B test or a staged rollout with **Feature flag:
     Required: No** fails. Run `espec/bin/espec metrics <change-name>` when you can run commands: it
     names what an automation could not read. Judge the numbers too, as advisory findings: a target
     with no baseline, a guardrail missing on a flow the use cases change (checkout, sign-up, search,
     page speed), a Source that names a table or a query (a how), an ROI with no `SM-n` behind it.
   - **Prototype.** A feature with screens links its designs, or its UI design opens with the
     prototype line: where the prototype is, who validated it, when and with whom. Screens with
     neither, or a prototype nobody validated, fails the UI design row. Do not judge how it looks.
   - **Analytics.** The row applies when the setting is `enabled` or the definition has the section;
     otherwise it reads "Does not apply". Requested fails. Not needed and In parallel need who
     decided and why. Complete needs rows: a success metric that no row feeds is an advisory finding.

8. **Report.** Print the report in the Feature definition inspection format. Number the findings,
   mark each Blocking or Advisory as the rules define, set the verdict, and end with the comment for
   the ticket. When the user asks, save the report to
   `espec/changes/<change-name>/inspections/YYYY-MM-DD-inspect-feature-definition.md`.

9. **Move the ticket**, as **Ticket status** in the rules says, when the source was a ticket or the
   change names one. Verdict Ready for tech proposal: move it there. Verdict Draft: move it back to
   Draft, or to Waiting for analytics when Analytics is the only ❌, but only when the ticket says
   Ready for tech proposal. Anywhere else, leave it. Use the names in `tickets.columns`, do not
   ask, and report the move on the last line. With `tickets.move: disabled`, or when no tool
   reaches the ticket, print the move to make instead.

## Bug reports

The same steps, with these differences:

- Step 2 runs the bug readiness check from **Bug fixes** in the rules.
- Step 4 lists each `AC-n` with the expected behaviour it proves, and says whether it fails today or
  guards behaviour the fix must not change. No `AC-n` that fails today, or expected behaviour that no
  `AC-n` proves, is a gap.
- Step 5 is skipped: a bug has no edge cases to propose. Check instead that the steps can be followed
  by someone who was not there: the starting state, the role, the data.
- Step 7 is skipped: a bug has no prototype and no analytics follow-up. A Feature flag section, when
  the report has one, is checked as in step 7.
- Before the report, compare the expected behaviour with the main specs under `espec/specs/` and the
  changes under `espec/changes/archive/`. Name the scenario that describes it. When none does, say so
  as an advisory finding: the tech proposal writes the delta. When a spec or an archived change
  describes the actual behaviour as the intended one, the report asks for a change of behaviour, a
  feature: a blocking finding, and the comment for the ticket says a feature definition is needed.

## Small lane

A short definition (`lane: small` in `.espec.yaml`, or no Use cases and Edge cases sections and the
user says it is a small change) is checked on Human aimed summary, Why, What, Out of scope,
Acceptance criteria, Open questions and the product boundary only. Steps 5 and 7 are skipped; a Feature flag section, when it
has one, is checked as in step 7. Report as a finding any condition of the small lane in **Lanes** in
the rules that the definition shows it does not meet.

## Guardrails

- Read-only. Do not fix the definition, do not edit or comment on the ticket, do not create a change
  folder. The status of the ticket is the only thing you move. To fix it, point to `/espec:feature-definition` (Review mode) or to the product pack.
- Quote; do not paraphrase. A finding names the section and the words that triggered it.
- Do not invent product facts. A missing use case is a question for product, not a guess.
- One verdict. Ready for tech proposal only with zero blocking findings.
- End the reply with the usage line from the **Usage report** section of the rules, when
  `usage.report` in config.yaml asks for it.
