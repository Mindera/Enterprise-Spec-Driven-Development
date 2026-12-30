# Step 1: Feature definition

Product writes the **what** and the **why** of a feature with an AI agent that refuses to write the
**how**. The result is a ticket description in a fixed format that engineering imports unchanged.

| | |
|---|---|
| Command | `/espec:feature-definition`. In Rovo or M365 Copilot, the `espec Feature Definition` agent. In a coding assistant, `/espec-feature-definition`, one command for the definition and its UI design. |
| Who | The Product Manager. Then the Designer for the UI design section, or for the prototype when there are no designs. The Analytics team, when the analytics follow-up is on. A developer when the work has no product owner. |
| Three ways to start | The agents in Rovo or M365 Copilot. A [prompt](../../product-ai/prompts/) pasted into any other AI chat. With a coding assistant, one command in a local copy of the repository, never committed ([below](#in-a-coding-assistant)). All end on the ticket and join at [the inspection](02-inspect-feature-definition.md). |
| Input | An idea, a problem, a draft, or an existing ticket |
| Output | The feature definition, pasted as the ticket description, at the status **Ready for tech proposal**: the status line in a GitHub issue, the status of the ticket in Jira or Azure Boards, where the description has no header line. Without designs, a validated prototype attached to the ticket. With the analytics follow-up on, the analytics ticket and its answer |
| Time | Thirty to ninety minutes for a feature of normal size, in one or two sittings |
| Rules | [espec/rules/feature-definition.md, Feature definition format](../../template/espec/rules/feature-definition.md#feature-definition-format-featuremd) and [The product boundary](../../template/espec/AGENTS.md#the-product-boundary) |

## Before you start

- You can say who has the problem, what it costs them today, and what changes if it is solved.
  If you cannot, the interview will stall at the first question. Talk to the users first.
- The ticket exists, or you know which project it will go in. The ticket key goes into the
  definition.
- The agent is set up and shared ([product setup](setup-product.md)), or you have GitHub Copilot and
  a local copy of the repository with the Figma and ticket MCP servers connected
  ([setup](../roles-and-tools.md#github-copilot-product-managers-designers)).
- You have thirty minutes without interruptions. The agent asks in rounds and the answers build on
  each other.

## Run it

### The interview

Open the agent and say "Define a new feature with me", then describe the feature in one or two
sentences. It first asks whether you are writing an Epic or a ticket (one feature or one bug): see
[Writing an Epic](#writing-an-epic). For a ticket, the agent interviews you in rounds of at most four questions, in this order:

1. Why now, who has the problem, what happens if nothing changes.
2. What the user can do afterwards that they cannot do today.
3. Use cases: actor, trigger, main flow, outcome. It asks for a second and a third.
4. Edge cases. It runs the edge case sweep instead of waiting for you to remember them. First every
   step of every use case: what the user sees while it is loading or slow, when it fails, times out,
   is interrupted (they leave, lose the connection, their session ends) or is repeated (a double
   submit, a retry). Then a list: empty data and first use, limits, two people at once, permissions
   and access that changes midway, offline, partial failure, something it relies on being down, data
   changed or deleted meanwhile, time zones, locales, currencies, duplicates, retries, undo. It
   proposes each case that applies, and you confirm or reject it. "Show an error" is not an answer:
   say which message, what is kept and what the user can do next. What it rules out goes on a
   **Checked, not applicable** line with why, so a reviewer can tell skipped from forgotten.
5. Out of scope. It proposes nearby work that is probably excluded and asks.
6. Constraints and success metrics: the objective and the KPI it feeds, the ROI, each number that
   proves it worked (`SM-n`, one of them Primary), each number that must not get worse (`GM-n`, the
   guardrails), and whether it runs as an A/B test, a staged rollout or a before and after
   comparison. It never invents a number: bring today's values, or say "to measure before release".
7. The feature flag: must this be merged before users may see it, and behind which flag.
8. Screens, and where the designs are.
9. Open questions, each with an owner.

Answer with specifics: real numbers, real role names, real dates, the actual wording of the
customer request. "Finance wants exports" becomes a weak definition. "35 support requests a month
for database extracts, each taking two days, most of them in close week" becomes a strong one. The
worked example [feature.md](../../examples/changes/bill-142-invoice-csv-export/feature.md) shows the
level of detail that lets engineering start without a meeting.

### When you state a how

Sooner or later you will say "use the nightly batch job" or "add a column to the invoices table".
The agent quotes it, says it looks like implementation detail, and offers an outcome instead: "the
export must be ready within 10 seconds". Take the outcome whenever you can. Engineering reads
outcomes as constraints and has the freedom to meet them well.

When you have a real reason to insist (a contract, an operational constraint, a dependency nobody
else knows about), say yes when the agent asks "Are you sure you want to force this?". It is recorded
under **Forced technical notes** as `FT-n` with the ⚠️ marker and your reason, and nowhere else.
Engineering must accept or override every `FT-n` in the tech proposal, with a reason. Nothing forced
is lost; nothing forced leaks into the requirements.

### The document and the readiness check

When every section can be filled, the agent writes the whole document at once, then prints the
readiness check: one line per rule, each ✅ or ❌ with a one-line fix. Fix the ❌ lines with the agent
until every line passes. The status then reads **Ready for tech proposal**. If you stop earlier,
it reads **Draft**, and that is an honest state: engineering can still inspect a draft, it just will
not start a proposal on it. A third state, **Waiting for analytics**, exists for projects that turn
the analytics follow-up on ([below](#the-analytics-follow-up)).

The document opens with a **Human aimed summary**: two or three plain lines, right under the title,
that tell anyone passing by (a stakeholder, a reviewer, a new joiner) what we are building, for whom
and why it matters. The agent writes it last, from the sections below, with no ids and no jargon. A
bug report and an epic open the same way.

Read the document yourself before you paste it. The agent's check tests the form. You test the
truth: are those the real use cases, is the out-of-scope list what you mean, would you sign the
acceptance criteria?

### The feature flag question

The agent always asks whether the feature, or the epic it belongs to, must be merged before users may
see it. Say yes when it ships in parts, waits for other tickets, a date, a market or an approval, or
needs a gradual rollout or a way to turn it off. The answer goes under **Feature flag**:

- **Required:** Yes or No, and why. "No" is a complete answer, with its reason.
- **Flag:** its name when it exists, the ticket that introduces it, or `new` when nobody has it yet
  (engineering names it in the tech proposal).
- **Shared with:** the epic or the tickets released behind the same flag. An epic released together
  shares one flag: ask the owner of the epic before you write `new`.
- **While it is off:** what users see.
- **Turned on:** by whom, and when or on what condition.

You decide whether and when users get the feature. How the flag is built is engineering's. The agent
never answers this question for you, and the inspection and the assessment both check the answer.

### Without designs: the prototype

A feature with screens and no design frames gets a prototype, so that someone tries the feature
before engineering plans it. In Rovo or M365 Copilot, open the `espec UI Design` agent, paste the
definition and say "Prototype this feature". It prints one self-contained page: save it as
`prototype.html` and open it in a browser. In a coding assistant the same command writes it to
`espec/changes/<change-name>/prototype/index.html`.

1. Walk every use case in it with at least one person who will use or support the feature.
2. Change the definition first for whatever they find (a use case, an edge case, an acceptance
   criterion), then ask the agent to update the prototype.
3. Tell the agent who validated it, when and with whom. It writes the **UI design** section from the
   prototype, opening with `**Prototype:** <where it is> · **Validated by:** <name>, <date>, with
   <who tried it>`.
4. Attach the page to the ticket, or link it.

Until somebody has validated it, the UI design line of the readiness check fails. The prototype shows
flow and states, not the final look, and nobody builds from its code. When the designs arrive, the
[Designer's pass](#the-designers-pass) replaces what the prototype described.

### The analytics follow-up

Only in projects that turn it on (`analytics.follow_up: enabled` in `espec/config.yaml`), or for one
feature when you ask for it. Once every other readiness line passes:

1. Run the [analytics follow-up prompt](../../product-ai/prompts/analytics-follow-up.prompt.md) with
   the definition (in GitHub Copilot the command does this step itself). It writes the ticket for the
   Analytics team and adds an **Analytics** section to the definition with **Status: Requested**. The
   feature's status reads **Waiting for analytics**.
2. Open the analytics ticket and link it. The Analytics team answers four things there: what must be
   measured to read each success metric, where the numbers are read, how the groups of an experiment
   are told apart in the numbers, and whether a baseline is needed before release.
3. Run the prompt again with the answer. It fills the Analytics section and sets it to **Complete**.
   Update the ticket description. The feature goes to the readiness check.

The ticket can say otherwise. **Not needed**, with the reason, when there is nothing to measure.
**In parallel**, with who decided and why, when the feature cannot wait: it goes on, the analytics
ticket stays open, and the answer arrives later as an update to the description. The agent sets
neither on its own. The format: [analytics follow-up](../../product-ai/ticket-templates/analytics-follow-up.md).

### Paste into the ticket

Paste the document as the ticket description. In a GitHub issue it starts with the marker line. In
Jira the agent prints it from `# Feature:` down, because Jira drops the marker and holds the key, the
reporter and the status in fields. Set the ticket status to match the readiness check. With Rovo and Jira actions enabled you can ask the agent to write the
description: it writes only when asked, then moves the ticket to its status without a question when
ticket moves are on (`Ticket status: ON` in its instructions).

### The Designer's pass

When the designs exist, the Designer opens the `espec UI Design` agent, pastes the current ticket
description, and answers its questions about flows, screens and states, content, accessibility and
devices. The agent returns
the **UI design** section and proposes new `EC-n` and `AC-n` entries numbered after the
highest existing ones. The Designer pastes the section into the ticket and adds the new entries to
their sections. The PM re-reads the acceptance criteria: a new state is a new thing to test.

### In a coding assistant

A Product Manager or Designer with GitHub Copilot, Claude Code or another coding assistant runs the
same steps as one command, in a local copy of the repository:

```text
/espec-feature-definition BILL-142
```

1. It runs the same interview (Draft mode), or imports the ticket when it already has a draft (Import
   mode), and writes `espec/changes/<change-name>/feature.md` locally. The interview also asks for the
   links to the Figma frames. Before it asks, it reads the code of this repository (in a spec hub, of
   the repositories under `repos:`) and of the related repositories engineering listed under
   `related_repos:` in `config.yaml`, where the feature touches
   the product, and shows you what users see and can do there today for you to confirm or correct.
   It says what it found in product words, and none of the code reaches the definition.
2. In the same run it reads the Figma frames, then interviews you, the PM or the Designer, on what the
   frames cannot show: what each action does, what the user sees when something is empty, slow or
   fails, and which use case or edge case each screen serves. It writes the **UI design** section and
   proposes new `EC-n` and `AC-n` entries for behaviour the design shows but the definition lacks. The
   PM confirms or rejects each one. With no frames and a feature that has screens, it writes the
   prototype instead and waits for your validation. Then it runs the readiness check on the whole
   document, and with the analytics follow-up on it prints the analytics ticket.
3. Let Copilot write the ticket description when it asks (an Atlassian or GitHub MCP server must be
   connected), or paste the printed text yourself. Once the ticket holds the text, Copilot moves it
   to the status the readiness check gave, without asking. When you pasted the text yourself, or
   the project turned the moves off, it prints the move and you make it.
4. Delete the local change folder. Do not commit it: the ticket is the hand-off, and engineering
   imports from it exactly as it does from the Rovo or M365 stream.

When the frames are not ready yet, or no Figma MCP server is connected, the command says so and
finishes the definition without them. Run the design step alone once the frames exist, before the
ticket goes to engineering:

```text
/espec-design-context bill-142-invoice-csv-export
```

### A developer starting in the repository

A developer with an idea and no product owner yet runs, in their coding assistant:

```text
/espec-feature-definition add-invoice-csv-export
```

Draft mode runs the same interview. The result is stored at
`espec/changes/<change-name>/feature.md` with a `.espec.yaml`. Until the definition is ready the
change is at `status: draft`, which `espec validate` accepts, so work in progress can be committed. Paste it into a ticket so product can
own it. A definition nobody from product has read is still a draft, whatever the status line says.

The same command with a ticket key or URL runs Import mode: it fetches the ticket (or asks for a
paste), reviews it and stores it. The tech proposal step does this on its own, so developers rarely
need Import mode directly.

### Reporting a bug

Something broken is not a feature. Whoever found it (QA, support, a developer, you) says "Report a
bug with me" to the same agent, or runs `/espec-feature-definition` with a description of what is
broken. The interview is shorter: who is affected and how often, what you expected and what happened
instead, the steps to reproduce from a known state, what this fix leaves out, and what must be true
once it is fixed. There are no use cases, no edge cases, no Designer's pass, no prototype and no
analytics follow-up, and the feature flag section appears only when the fix ships behind a flag.

Two things to hold on to. A suspected cause or a proposed fix is a how: leave it out, engineering
finds the root cause in the tech proposal. And expected behaviour the product never had is a feature,
however small: define it as one. In a coding assistant the command looks for the main spec scenario that
describes the expected behaviour and names it in the report.

The result goes on the ticket like a feature definition, with its own eight-line readiness check. A
bug skips the technical assessment: after [the inspection](02-inspect-feature-definition.md) it goes
straight to [the tech proposal](04-tech-proposal.md). Format and rules:
[espec/rules/bugs.md, Bug fixes](../../template/espec/rules/bugs.md#bug-fixes). A worked report:
[examples/changes/bill-171-fix-jpy-amounts-in-export/feature.md](../../examples/changes/bill-171-fix-jpy-amounts-in-export/feature.md).

### Writing an Epic

An Epic is a larger outcome that several tickets deliver. Answer "Epic" to the first question and the
interview stays at the level of the whole outcome: why, what, the use cases (actor, trigger, outcome),
out of scope, constraints, success metrics, one feature flag for the epic or none with the reason, and
open questions. Edge cases, acceptance criteria and the UI design wait for the tickets. The epic has
its own readiness check and ends **Ready for breakdown**.

Then the agent breaks it into tickets. It proposes each ticket as a slice a user can see or use, small
enough to ship on its own or behind the epic's flag, so that every use case of the epic is delivered by
at least one ticket. Merge, split, drop or add, and the final list goes under `## Tickets`. The agent
then defines each ticket as a feature definition of its own, one at a time, starting from what the
epic already says: each ticket shares the epic's flag and names the epic metric it moves.

The epic goes on the tracker's epic (a Jira Epic, a GitHub parent issue, an Azure Boards Epic or
Feature) and each ticket under it. Only the tickets move across the board and reach engineering: an
epic is never a change and never gets a tech proposal. Format and rules:
[espec/rules/epics.md, Epics](../../template/espec/rules/epics.md#epics). Ticket template:
[epic.md](../../product-ai/ticket-templates/epic.md).

## What good looks like

- Every readiness line passes, and you agree with them.
- Someone who reads only the Human aimed summary could tell a colleague what we are building and why.
- Every use case has a named actor and a concrete trigger, not "the user" and "when needed".
- Edge cases came from the sweep and from the Designer's states. Each one says what the user sees
  and how they recover, and has an acceptance criterion. Every step of every use case says what
  happens when it is slow, fails or times out, and the Checked, not applicable line gives a reason
  you would defend.
- Out of scope is a list a stakeholder could argue with. "Nothing" is not an answer.
- Constraints are outcomes with numbers and dates (within 10 seconds, EU only, before the December
  freeze).
- Feature flag says Yes or No with a reason a release manager would accept, and a shared flag names
  what it is shared with.
- Someone who will use the feature has clicked through it, on the designs or on the prototype, and
  the UI design section says who.
- Open questions is "None", or every question has a name next to it.
- No how outside Forced technical notes, and every forced note has the reason you gave.
- A QA engineer could write the test plan from the acceptance criteria alone.

## Hand-off

The ticket description is the source of truth from here on, whichever tool product used. Both
streams join here: engineering runs [the inspection](02-inspect-feature-definition.md), then
[the technical assessment](03-technical-assessment.md), and imports the description into the
repository. When engineering's Questions for Product arrive as a
comment, answer in the ticket and **update the description**, then say so in a comment. Engineering
re-imports from the description. A change that only lives in a comment is lost.

## Common problems

| Symptom | Cause | Fix |
|---|---|---|
| The agent writes the document too early | You gave it a long draft; it skipped the interview | Ask it to review the draft against the readiness check and to ask what is missing |
| Every edge case proposed gets a yes | Confirming is easier than thinking | For each one, say what the user should see. If you cannot, it is a question for product, not an edge case |
| The definition describes the solution | Hows slipped in before the agent could catch them | Run the [review prompt](../../product-ai/prompts/review-feature-definition.prompt.md); it quotes every how and offers rephrasings |
| Acceptance criteria repeat the use cases | No measurable THEN | Add the number, the state or the message the user sees. "Within 10 seconds", "the file name includes the view name" |
| Engineering comes back with fifteen questions | The why was clear, the what was thin | Add the use cases engineering asked about, re-run the readiness check, update the description |
| The feature is really three features | One definition cannot hold them | Split. One ticket, one definition, one change folder |
| The readiness check fails on UI design and there are no designs | A feature with screens needs designs or a validated prototype | Ask the UI Design agent to prototype it, walk the use cases with a user, record who validated it |
| The ticket has read Waiting for analytics for a week | The analytics ticket has no answer | Chase the Analytics team, or decide **In parallel** with a name and a reason. Do not delete the section to get past the check |
| Two tickets of one epic name different flags | Each definition was written alone | Agree on one flag with the owner of the epic, and write it under **Shared with** in both |
