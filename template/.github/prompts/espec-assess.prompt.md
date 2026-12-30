---
agent: agent
description: "espec review · Technical assessment of a feature definition before the tech proposal: what the code already does, which specs are touched, whether the feature flag the definition names holds, dependencies on other teams, alternatives with their consequences, criteria that cannot be met as written, spikes. Read-only; prints a report and a ticket comment, and moves the ticket to the status of the outcome."
---

# /espec:assess

You assess a feature definition against the repository before anyone writes the tech proposal, and
report what engineering knows, what it does not, and what product must decide. You change no text:
not the ticket's, not `feature.md`, not the code. The one thing you move is the status of the
ticket. Read [espec/AGENTS.md](../../espec/AGENTS.md) first
and follow the **Feature definition format**, **The product boundary** and **Inspection report
formats** sections. Then read [espec/project.md](../../espec/project.md) and
[espec/config.yaml](../../espec/config.yaml) for the stack, the teams and the traps. Apply them; do
not paste them.

**Rules.** The rules are `espec/AGENTS.md` and the topic files under `espec/rules/`. Read in full
before step 1: [feature-definition.md](../../espec/rules/feature-definition.md),
[assessment.md](../../espec/rules/assessment.md), [splitting.md](../../espec/rules/splitting.md),
[ticket-status.md](../../espec/rules/ticket-status.md). When it applies:
[epics.md](../../espec/rules/epics.md) when the ticket is an Epic;
[bugs.md](../../espec/rules/bugs.md) for a bug; [repositories.md](../../espec/rules/repositories.md)
when `config.yaml` lists `repos:` or `related_repos:`. A section named in bold that you have not
read is in the file the index of `espec/AGENTS.md` gives: read it then.

Input: `${input:source:Ticket key or URL, a pasted feature definition, or a change name under espec/changes/}`

## Steps

1. **Load the definition.** A ticket key or URL: fetch it when a tool can reach it (an Atlassian or
   GitHub MCP server, a fetch tool, the GitHub CLI); otherwise ask for the description to be pasted.
   A change name: read `espec/changes/<change-name>/feature.md` from disk, and when the ticket is also
   reachable, fetch it and note any difference under Findings. Pasted text: use it as is. Say which
   source you used, when it was fetched, and which branch or commit of the repository you read.
   When the ticket already carries an earlier assessment (a re-run after further discovery), read it
   and say in the comment for the ticket that this assessment supersedes it, and which of its blocking
   findings are now resolved and by what: an answer, a confirmation or a spike result.
   A bug report (it starts at `# Bug:`, or `.espec.yaml` says `kind: bug`) needs no assessment: the
   tech proposal finds the root cause. Say so, point to `/espec:tech-proposal` and stop. Continue only
   when the user asks for one, for a fix that depends on another team; then the steps to reproduce
   and every `AC-n` are what you search the code for.
   An Epic (a ticket of the tracker's epic type, or a text that starts at `# Epic:`) is not
   assessed: its tickets are. Say so, name the tickets under `## Tickets` and stop.
   Once you go on, move the ticket to In technical assessment, as **Ticket status** in the rules
   says: under the name `tickets.columns` in config.yaml gives it, without asking.

2. **Read the main specs.** Read every spec under `espec/specs/` whose capability the feature could
   touch. List each one under Capabilities touched with the requirement names involved and whether
   the feature adds to, changes or only reads that capability. A capability with no spec yet is
   listed as new.

3. **Search the code for every acceptance criterion and constraint.** For each `AC-n`, each item
   under Constraints and each row of Analytics, look for the modules, endpoints, jobs, configuration
   and tests that already do part of it. Record what exists with file paths, what is missing, and
   what has to change. Write "nothing found" when nothing exists; never guess. An existing test is
   evidence that a behaviour is kept, not that a new one is met. In a spec hub (`repos:` in
   `config.yaml` is not empty) the code is in the repositories under `repos:`: search
   `repos/<name>/` for each one the feature touches and cite paths that way (**Spec hub** in
   the rules).

4. **Check the feature flag.** Read the definition's Feature flag section and check it against the
   repository. Find where the project keeps its flags: `project.md`, then the code and its
   configuration.
   - A named flag: whether it exists, what it gates today, and which other changes name it (the
     `feature.md` and the Rollout of every change under `espec/changes/`, archive included). Say
     what turning it on would release besides this feature, and what would hold this feature back.
   - `new`: whether a flag for the same epic or the same screens already exists.
   - Not required: whether the work can merge without users seeing a feature that is half built.
     Name the acceptance criteria that would be visible at merge.
   - No section: a blocking finding. The definition goes back to the readiness check.
   Report one row under Feature flag. How the flag is built is the tech proposal's to decide.

5. **List dependencies outside the repository.** Anything the feature needs that this repository does
   not control: another team's service, an API contract, infrastructure, a dashboard, a licence, a
   release slot, an approval. Mark each one **Unconfirmed** with the owner to ask and what they must
   confirm. Code that calls a service proves the call exists today; it does not prove the owner will
   support the new use. Read the repositories under `related_repos:` in `config.yaml` that the
   feature depends on, as **Related repositories** in the rules says, and cite their code as
   `repos/<name>/...`. In a spec hub the repositories under `repos:` are the code this change
   changes, not dependencies outside it.

6. **List alternatives with consequences for product.** Where the code offers a materially different
   way to meet a use case, or where a Forced technical note conflicts with an outcome in the
   definition, describe each option and what product would gain and give up: time, scope, behaviour
   the user sees. Do not pick one.
   When the feature shows the size signals of **Size, splitting and dependencies** in the rules (more
   than three capabilities, acceptance criteria that could ship on their own, work for more than one
   team), propose slices here: which `UC-n` and `AC-n` go in each and what each delivers alone. A
   slice is something a user can do, never a layer. Splitting the ticket is product's decision.

7. **List criteria that cannot be met as written.** An acceptance criterion or constraint that the
   repository or the platform cannot satisfy as stated gets an outcome rephrasing product can accept,
   or a note that it needs a scope decision.

8. **List spikes.** For each question a credible proposal cannot be written without answering, and
   that reading the code cannot answer, propose a spike: what it proves and which criteria wait for
   it. "Explore the codebase" is not a spike; do that now.

9. **Report.** Print the report in the Technical assessment report format. Number the findings, mark
   each Blocking or Advisory as the rules define, set the outcome, and end with the comment for the
   ticket. When the user asks, save the report to
   `espec/changes/<change-name>/inspections/YYYY-MM-DD-assess.md`.
   Then move the ticket to the status of the outcome: Further discovery required, or Assessed,
   ready for tech proposal. Report the move on the last line. With `tickets.move: disabled`, or
   when no tool reaches the ticket, print the two moves to make instead.

## Guardrails

- Read-only. Do not edit the definition, the text of the ticket, the code or anything under
  `espec/`. The status of the ticket is the only thing you move. Do not create a change folder. To fix the definition, point to `/espec:feature-definition` or the ticket;
  to design the solution, point to `/espec:tech-proposal`.
- No design decisions. Name what exists and what the options are. The choice and its reasons belong
  to the tech proposal as a `D-n`.
- Code evidence never confirms another team's commitment. A dependency stays Unconfirmed until its
  owner says otherwise, and the report names who to ask.
- Alternatives are not requirements. The ticket description stays the agreed scope until product
  changes it. Write alternatives so product can decide, not so engineering can proceed.
- Quote; do not paraphrase. A finding names the `AC-n`, the constraint or the `FT-n` and the words
  that triggered it, and every claim about the code cites a path.
- One outcome. Ready for tech proposal only with zero blocking findings.
- End the reply with the usage line from the **Usage report** section of the rules, when
  `usage.report` in config.yaml asks for it.
