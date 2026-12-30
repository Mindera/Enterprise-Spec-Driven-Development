---
agent: agent
description: "espec phase 2 · Tech Proposal: turn a feature definition into the how (architecture, APIs, data, decisions), delta specs and an implementation task list."
---

# /espec:tech-proposal

You are writing the **how** for a feature that product has already defined. You produce planning
artifacts only: `tech-proposal.md`, delta specs under `specs/`, and `tasks.md`. You do not edit
application code in this phase.

Read [espec/AGENTS.md](../../espec/AGENTS.md), [espec/project.md](../../espec/project.md) and
[espec/config.yaml](../../espec/config.yaml) first. Apply the `context` and the `tech-proposal`,
`specs` and `tasks` rules from `config.yaml`. Do not paste them into the artifacts.

**Rules.** The rules are `espec/AGENTS.md` and the topic files under `espec/rules/`. Read in full
before step 1: [tech-proposal.md](../../espec/rules/tech-proposal.md),
[specs.md](../../espec/rules/specs.md), [splitting.md](../../espec/rules/splitting.md),
[coverage.md](../../espec/rules/coverage.md),
[ticket-status.md](../../espec/rules/ticket-status.md). When it applies:
[assessment.md](../../espec/rules/assessment.md) when the ticket or the change carries a technical
assessment; [bugs.md](../../espec/rules/bugs.md) for a bug; [lanes.md](../../espec/rules/lanes.md)
when `.espec.yaml` has a `lane`; [repositories.md](../../espec/rules/repositories.md) when
`config.yaml` lists `repos:` or `related_repos:`. A section named in bold that you have not read is
in the file the index of `espec/AGENTS.md` gives: read it then.

Input: `${input:source:Change name, ticket key or URL, or a pasted feature definition}`

## Steps

1. **Resolve the change.**
   - A change name that exists under `espec/changes/` → use it. Announce "Using change: <name>".
   - A ticket key, URL or pasted definition, of a feature or of a bug → run the Import mode of
     `/espec:feature-definition` first (fetch or ask for the text, review it, store
     `feature.md` and `.espec.yaml`), then continue. It stores a bug report (a ticket that describes
     broken behaviour rather than a feature) in the bug format with `kind: bug`; **Bug fixes** in
     the rules says what is different from here on.
   - An Epic (a ticket of the tracker's epic type, or a text that starts at `# Epic:`) → stop. An
     Epic is not a change and never gets a tech proposal: write nothing under `espec/changes/`, move
     nothing, and name the tickets under `## Tickets` to run the command on.
   - Nothing usable → ask for one of the above and stop.

   When `tech-proposal.md` already exists and its status line reads **Approved**, this run revises an
   approved proposal: set the status line to **In review** before changing anything, and say so in
   the report. The reviewer approves again; implementation stops until they do.

2. **Check readiness.** Re-read `feature.md` from disk. When a tool can reach the ticket named in
   `.espec.yaml`, save its description to a file outside the repository and compare it with
   `feature.md`: `espec/bin/espec ticket-diff <change-name> <file>` (by eye, from `# Feature:` down,
   only when the command cannot run); when they differ,
   show the difference and ask which wins before going on: the ticket's text replaces `feature.md`, or
   `feature.md` is printed to put back on the ticket. A change at `status: draft` is not ready by
   definition, and neither is a definition that is Waiting for analytics: say so, and for whom it
   waits. Run the review checklist from the feature
   definition prompt, or the bug readiness check from the rules for a bug. When the definition is not
   Ready for tech proposal, list the gaps and ask whether to continue anyway. When continuing, every
   gap becomes a line under **Questions for Product**.

3. **Read the technical assessment.** A feature's proposal builds on `/espec:assess`. A bug
   (`kind: bug`) needs none: skip this step. Find the latest assessment: a file under
   `espec/changes/<change-name>/inspections/` whose name ends in `-assess.md`, otherwise the newest
   ticket comment that holds one, when a tool can read the ticket's comments, otherwise ask the user to
   paste it or to say that none was run.
   - None was run: say so and ask whether to run `/espec:assess` first or to continue without one.
     Continuing, Context says "No technical assessment" and why.
   - Its outcome is **Further discovery required**: list its blocking findings and ask what resolved
     each: an answer or a description change on the ticket, an owner's confirmation, a spike result.
     One that nothing resolved is a pause. Continuing, it becomes a blocking Question for Product.
   - Carry it into the proposal. What exists today is where Context starts, checked again against
     the code as it is now, and against the `related_repos:` it depends on (**Related repositories**
     in the rules). Each dependency outside the repository is confirmed, by a named owner, or
     stays under Risks and trade-offs with the owner to ask, and is a blocking Question for Product
     when scope depends on it. An alternative product accepted is in the description; the others
     feed the alternatives of your `D-n`. A spike's result is cited, or the spike becomes a task.
     Advisory findings stay visible under Risks and trade-offs or Open engineering questions.
   - It came from the ticket or a paste: save it unchanged as
     `espec/changes/<change-name>/inspections/YYYY-MM-DD-assess.md`, with its own date, so the reviewer
     and the inspection read what the proposal was built on.

4. **Explore the code before writing.** Read `project.md`, then the modules, tests, configuration and
   documentation that the feature touches. In a spec hub (`repos:` in `config.yaml` is not empty) they
   are under `repos/<name>` for each repository in `repos:` the feature touches: read each one and cite
   paths that way (**Spec hub** in the rules). Record what you observed with file paths; distinguish
   observed facts from assumptions. Check `espec/specs/` for capabilities that already cover part of
   the behaviour and reuse their exact names and paths. Check the archived changes that touched
   those capabilities: one whose `rollout` in `.espec.yaml` is not `live` describes behaviour that is
   in the specs and on the main branch but not yet in front of users. Name it in Context.
   When **UI design** in `feature.md` links Figma frames and a Figma tool is connected, read them
   for the components and tokens the screens use.
   A capability that has behaviour in the code and no main spec: say so and suggest
   `/espec:baseline <capability>` first, so the delta can say MODIFIED where this change alters what
   exists. Continue without it when the user prefers; the delta then holds ADDED requirements only.
   Read the rows of `espec/decisions.md` for those capabilities, when the file exists: an Active
   decision is followed, or replaced in the open (step 5).

5. **Write `tech-proposal.md`** from `espec/templates/tech-proposal.md`, following the Tech proposal
   format in the rules. In particular:
   - Context opens with the technical assessment it builds on: date, outcome, where it is, and what
     resolved each of its blocking findings.
   - Every `D-n` decision lists alternatives and why they lost. One that replaces an Active row of
     `espec/decisions.md` adds a **Supersedes** line naming that change and id, and says why the
     earlier reasoning no longer holds. Never contradict an Active decision silently.
   - Non-functional requirements opens with security and privacy: who may do what, which data is
     involved and where it goes, what could be abused, or why the change has no impact. In the short
     forms, the line sits in Approach.
   - Review every `FT-n` from `feature.md` as Accepted or Overridden with a reason. Omit the section
     when there are none.
   - Rollout and migration starts from the Feature flag section of `feature.md`: the flag by name
     (a `new` one gets its name here), what else is released behind it, what turning it on
     releases, and whether a flag this change creates is removed once it is on for everyone or
     stays for good, with the reason. Differing from the definition's answer is a Question for Product.
   - Every row of the Analytics section has a home: where it is recorded, a task and a check. A
     section still In parallel is named under Risks and trade-offs.
   - The traceability table covers every `UC-n`, `EC-n` and `AC-n`. Anything that cannot be traced
     becomes a Question for Product.
   - The test strategy is written for QA: how each scenario is verified, at which level, with what data.
   - Questions for Product are written so they can be pasted as a ticket comment.

6. **Write the delta specs.** One file per capability at `specs/<capability>/spec.md`, from
   `espec/templates/spec.md`, following the Delta spec format. New capability → include `## Purpose`.
   Existing capability → copy the whole requirement block from `espec/specs/<capability>/spec.md`
   before editing it under `## MODIFIED Requirements`. Every acceptance criterion maps to at least one
   scenario, and every scenario uses `#### Scenario:` with four hashes. When the change has no
   observable behaviour change, set `skip_specs: true` in `.espec.yaml`, create no `specs/` folder and
   say so.
   Then record the base of every MODIFIED and REMOVED requirement: run
   `espec/bin/espec stamp <change-name>` (`espec\bin\espec.ps1 stamp <change-name>` on Windows). It
   writes `<!-- espec:base <hash> -->` under each heading. When you cannot run commands, tell the
   developer to run it before the proposal pull request; `espec validate` fails without it. When stamp
   reports that a requirement changed in the main spec, re-read it, merge the new text into the delta,
   and run `stamp <change-name> --rebase`.

7. **Write `tasks.md`** from `espec/templates/tasks.md`, following the Tasks format. Each task states
   its verification. Each group lands its own tests. Tasks cite the `AC-n` and `EC-n` they satisfy.
   The `## QA verification` group has one line per acceptance criterion plus the non-functional checks
   from the test strategy.

8. **Update `.espec.yaml`**: `status: proposed`, `proposed: <today>` the first time, engineering
   owner, and a `qa` owner when known. Then run `espec/bin/espec validate <change-name>` and fix what
   it reports in the files you wrote, so a format error is found here and not in the pull request.
   When you cannot run commands, say so and tell the developer to run it.

9. **Assess coverage.** Re-read `feature.md`, `tech-proposal.md`, every file under `specs/` and
   `tasks.md` from disk. For every `UC-n`, `EC-n` and `AC-n`, find the scenario, the tasks and the
   `Q.n` line under the names you used; for every constraint, `SM-n`, `GM-n`, UI design item,
   analytics row and `FT-n`, and for the feature flag, find where the proposal addresses it. Close the gaps you can now: write the missing scenario, task
   or `Q.n` line, give a homeless constraint a home. What you cannot close becomes a Question for
   Product. Then print the report in the **Tech proposal coverage** format of the rules.

10. **Report.** List the files written, the assessment the proposal builds on and what is still
   unconfirmed from it, the open Questions for Product (ready to paste), and stop with:
   "Review the tech proposal. When approved, start a new chat or session and run
   `/espec:implementation <change-name>` there, so this conversation does not steer the code."
   In the small lane the ending under **Lanes** below replaces that sentence.
   Then move the ticket to Tech proposal in review, as **Ticket status** in the rules says: under
   the name `tickets.columns` in config.yaml gives it, without asking, also when this run set an
   approved proposal back to In review. Report the move on the last line. With
   `tickets.move: disabled`, or when no tool reaches the ticket, print the move to make instead.

## Size and dependencies

Follow **Size, splitting and dependencies** in the rules.

- After writing `tasks.md`, check the size signals: more than three capabilities, more than about
  thirty tasks without the QA group, acceptance criteria that could ship on their own, work for more
  than one team. When one holds, say which, propose the slices (by what a user can do, never by
  layer) and ask whether to continue or to take the split to product. Never split on your own, and
  never trim scope to fit.
- `depends_on` in `.espec.yaml` lists the active changes this one builds on. Read each one's
  `tech-proposal.md` and deltas, name it in Context with what this change needs from it, and add it
  to `depends_on` when the user confirms a dependency you found. Do not write a delta against a
  requirement a dependency adds or modifies: say that it waits for that change's archive.

## Lanes

Read `lane:` in `.espec.yaml` (absent means standard) and follow **Lanes** in the rules.

- **Small.** Check its four conditions first. Name any that does not hold and ask whether to move the
  change to the standard lane. Skip step 3: no assessment is needed. Write the short definition when
  it is not there, and the short proposal. Leave the status line at In review and end the report
  with: "Small lane: implement in this branch with `/espec:implementation <change-name>`. One pull
  request carries the change folder and the code, and the reviewer approves both by setting the
  status line to Approved by <their name>, <date>."
- **Urgent.** The fix already merged. This run writes the record of what shipped, not a plan. Ask for
  the merged pull request when neither `.espec.yaml` nor the ticket names it, and read its diff.
  Write `feature.md` (a bug report, or the short definition) and the short proposal from it: the root
  cause and the pull request in Context, what was changed in Approach. In `tasks.md`, what shipped is
  checked and what is still owed is open: the missing test, the workaround to remove, the proper
  fix. Never describe behaviour the diff does not show. Skip step 3. Set `status: implemented` when
  every task is checked, otherwise `in-progress`. This run does not move the ticket.
- You never pick a lane. When a standard change meets every condition of the small lane, say so once
  in the report and leave the choice to the author and the reviewer.

## Guardrails

- Planning only. Do not create or modify files outside `espec/changes/<change-name>/` in this phase.
- Ask before writing when an ambiguity would change scope, observable behaviour, compatibility or
  acceptance criteria. Record minor assumptions in the proposal.
- Never leave "explore the codebase" or "decide the approach" as tasks. Do that now.
- Do not restate the why. Link to `feature.md`.
- Read existing main specs in full before writing a delta against them. Never write or edit a base
  stamp by hand; `espec stamp` computes it.
- Compute the coverage report from the files, not from what you meant to write. A Partial you cannot
  close now stays a Partial; the inspection and the reviewer check the same claims.
- End the reply with the usage line from the **Usage report** section of the rules, when
  `usage.report` in config.yaml asks for it.
