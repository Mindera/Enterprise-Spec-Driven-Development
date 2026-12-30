# Roles and tools

espec assumes that product and engineering may have different AI tools, and designs the hand-off
around that. Product Managers and Designers work in Rovo or M365 Copilot, in Gemini or any other AI
chat, or in a coding assistant when they have one; either way the hand-off is the ticket. Engineering
works in GitHub Copilot, Claude Code, Codex or any other coding agent. The examples name GitHub
Copilot, but nothing depends on it: see [Any other AI assistant](#any-other-ai-assistant). This page says what each role does in each phase, which tool they use, what they never do, and
how to set each tool up. The underlying rules are in
[template/espec/AGENTS.md](../template/espec/AGENTS.md) and the topic files under
[template/espec/rules/](../template/espec/rules/).

## At a glance

| Phase | Product Manager | Designer | Developer | QA | Eng Manager / Architect |
|---|---|---|---|---|---|
| 1 Feature definition | Writes, answers the feature flag question, validates the prototype | Fills UI design, or builds the prototype when there are no designs | Runs the technical assessment | Reviews edge cases and ACs | Reads the assessment |
| 2 Tech proposal | Answers Questions for Product | Answers UI design questions | Writes | Writes the test strategy | Reviews and approves |
| 3 Implementation | Available for questions. Accepts the result | Reviews built screens | Implements, checks tasks, posts the acceptance request | Runs QA verification | Decides on design pauses |
| 4 Archive | Reads the release note, closes the ticket, reads the success metrics on their date | | Runs archive and archive-clean | Confirms the note matches what was verified | Confirms clean verdicts |
| Tool | Rovo, M365 Copilot, any AI chat or a coding assistant | Rovo, M365 Copilot, any AI chat or a coding assistant | Any coding assistant, AI Mobile Security Assessment | Any coding assistant | Any coding assistant, the PR review, DiffCompass |

## Product Manager

| Phase | Does | Tool |
|---|---|---|
| 1 | Describes the problem to the feature definition agent. Answers the interview in short rounds. Confirms or rejects the proposed edge cases. Lists what is out of scope. Says whether the feature ships behind a feature flag, and which one. Without designs, walks every use case in the prototype with someone who will use the feature. With the analytics follow-up on, sends the analytics ticket to the Analytics team and copies their answer into the definition. Sets the status to Ready for tech proposal and pastes the document as the ticket description. | Rovo Agent or M365 Copilot agent from [product-ai/](../product-ai/README.md) |
| 1, with GitHub Copilot | The same interview with `/espec-feature-definition` in a local copy of the repository. When the frames are in Figma, the same run reads them and asks how the design behaves; the PM answers with the Designer. Writes the ticket description on a yes, or pastes it. Commits nothing and deletes the local change folder once the ticket holds the final text. | `/espec-feature-definition`, the Figma MCP server, an Atlassian or GitHub MCP server for the ticket |
| 2 | Answers the Questions for Product that engineering posts as a ticket comment. Updates the ticket description when an answer changes the definition. | The ticket. The review prompt in [product-ai/prompts/review-feature-definition.prompt.md](../product-ai/prompts/review-feature-definition.prompt.md) to check the result |
| 3 | Stays reachable. A scope question during implementation comes back as a ticket comment. When the work is built and verified, tries it where the acceptance request says and replies "Accepted" on the ticket, or says which criterion is not as defined. | The ticket, and the environment the request names |
| 4 | Reads the release note comment. Closes the ticket. On the date the release note gives, reads each success metric and tells engineering the number: met, not met or not measured. Decides what follows a metric that was not met. | The ticket |

Never:

- Hands over a feature nobody has tried. A feature with screens is validated on the designs or on a
  prototype first.
- Writes how. No endpoints, tables, services, libraries or architecture. A how the PM insists on
  goes under `## Forced technical notes` as `FT-n`, where engineering reviews it.
- Commits to the repository. The ticket is the product's copy, also when Product works in GitHub
  Copilot.
- Approves the tech proposal. Product answers the questions; engineering approves the how.
- Changes scope mid-implementation without updating the ticket description. Engineering re-imports
  from the ticket, so a silent change is lost.

## Designer

| Phase | Does | Tool |
|---|---|---|
| 1 | Fills the **UI design** section: flows, screens, the empty / loading / error / success states, content and tone, accessibility needs, links to design files. Proposes edge cases that come from the UI (what the user sees when something fails). When the designs do not exist yet, asks the same agent for a prototype ("Prototype this feature"), so the PM can validate the feature with a user before engineering plans it. | The UI design agent: [product-ai/rovo/ui-design-agent.md](../product-ai/rovo/ui-design-agent.md) or [product-ai/m365-copilot/ui-design-agent.md](../product-ai/m365-copilot/ui-design-agent.md), or the prompt in [product-ai/prompts/ui-design.prompt.md](../product-ai/prompts/ui-design.prompt.md) |
| 1, with GitHub Copilot | Joins the design step of the PM's `/espec-feature-definition` run: it reads the Figma frames, then interviews the Designer or the PM on how each screen behaves and which use cases and edge cases it serves. When the frames are ready after the definition, runs that step alone with `/espec-design-context` on the local change folder. Confirms the edge cases it proposes with the PM. Commits nothing; the PM writes the result to the ticket. | GitHub Copilot with the Figma MCP server |
| 1, engineering side | When the frames are in Figma and the definition came from Rovo or M365, the import offers to read them, or a developer runs `/espec-design-context` afterwards. Answers the questions it lists. | The ticket |
| 2 | Answers UI design questions from the tech proposal. | The ticket |
| 3 | Reviews the built screens against the states listed in phase 1. A `Q.n` task can name this review. | The ticket, the staging environment |
| 4 | Nothing. | |

Never:

- Specifies components, CSS, animation libraries or front-end frameworks. The UI design section is
  still what, not how.
- Writes outside the UI design section of the definition without the PM.

## Developer

| Phase | Does | Tool |
|---|---|---|
| 1 | Runs `/espec-inspect-feature-definition` on the ticket, then `/espec-assess`: what the code already does for each acceptance criterion and constraint, which specs the feature touches, dependencies on other teams (unconfirmed until their owner confirms), alternatives with their consequences for product, criteria that cannot be met as written, spikes. Pastes the assessment as a ticket comment and takes the findings to product, the owning teams or a spike. Optional: runs the feature definition in-repo when the work has no product owner, or imports a ticket, and pastes the result into a ticket so product can own it. | `/espec-inspect-feature-definition`, `/espec-assess`, `/espec-feature-definition` |
| 2 | Starts when the assessment outcome is Ready for tech proposal. Runs the tech proposal. Explores the code before writing. Writes `tech-proposal.md`, the delta specs and `tasks.md`. Pastes Questions for Product as a ticket comment. Opens the pull request that adds the change folder. | `/espec-tech-proposal`, an Atlassian or GitHub MCP server to fetch the ticket |
| 3 | Runs the implementation task by task. Lets the AI pause and decides on each pause. Keeps `tasks.md` as the progress record. Opens the pull request with `pull-request.md` as its body, so reviewers read what was built and how it differs from the proposal without opening the code first. Posts the acceptance request on the ticket once product can try the change. | `/espec-implementation` |
| 4 | Runs archive after the implementation pull request is merged and product has accepted. Posts the release note. Runs archive-clean on the agreed rhythm, brings the report to the reviewer, and takes the list of success metrics due for review to product. | `/espec-archive`, `/espec-archive-clean`, `bin/espec validate` |

Never:

- Edits `espec/specs/` by hand. Main specs change through archive and archive-clean only. A
  behaviour change found during implementation goes into the change's delta specs.
- Implements a ticket that has no approved tech proposal. A ticket that holds a feature definition
  (the marker in a GitHub issue, the feature issue type and headings in Jira) gets a tech proposal
  first.
- Writes application code during the tech proposal phase.
- Treats code evidence as another team's commitment. A dependency outside the repository stays
  unconfirmed until its owner confirms it.
- Turns an alternative from the assessment into a requirement. The ticket description is the scope
  until product changes it.
- Checks a task that is partially done, or narrows a task to make it pass.
- Updates a ticket or posts a comment through a tool without being asked.

## QA

| Phase | Does | Tool |
|---|---|---|
| 1 | Reviews the definition for missing edge cases and untestable acceptance criteria. Proposes `EC-n` entries. In the repository, `/espec-inspect-feature-definition` produces the same report. | The review prompt in [product-ai/prompts/review-feature-definition.prompt.md](../product-ai/prompts/review-feature-definition.prompt.md), or `/espec-feature-definition` in Review mode |
| 2 | Writes or reviews the **Test strategy**: how each scenario is verified, at which level, with what data, in which environment. Runs `/espec-inspect-tech-proposal` and checks that the traceability table covers every AC and that the `## QA verification` group has one `Q.n` line per AC. | `/espec-tech-proposal`, the pull request review |
| 3 | Runs the `Q.n` tasks in verification-only mode. Records environment and result in the task line. Checks a task only when it passes. Reports a failing scenario as a pause, not a workaround. | `/espec-implementation <change-name>` with "verification only" |
| 4 | Confirms the release note matches what was verified and what was deferred. | The ticket |

Never:

- Edits application code or specs. A failing scenario is a finding for the developer.
- Checks a `Q.n` task that did not pass.

## Engineering Manager or Architect (reviewer)

| Phase | Does | Tool |
|---|---|---|
| 1 | Reads the ticket and the assessment comment. Flags a definition that is really several features. When the assessment outcome is Further discovery required, agrees with product which blockers are resolved and which are cut from scope before the tech proposal starts. | The ticket |
| 2 | Runs `/espec-inspect-tech-proposal`, then reviews the tech proposal: each `D-n` lists real alternatives, each `FT-n` has a verdict, the traceability table is complete, non-functional requirements and rollout are covered. Sets the status line to **Approved**. | The pull request that adds the change folder |
| 3 | Decides on pauses that change the design. A design change is a tech proposal update, reviewed again. Reviews the pull request starting from its description: the proposal-versus-implementation table says where to look. Walks the diff with `/espec-review <number>`, the DiffCompass tour, which follows **How to review** and flags drift from the proposal. | The pull request, [DiffCompass](#diffcompass-reviewers-developers) |
| 4 | Confirms archive-clean verdicts. Owns the requirements that have no owner. | `/espec-archive-clean` report, `cleanup.md` |

Never:

- Approves a tech proposal while a blocking Question for Product is open.
- Edits main specs by hand to "fix" them. That is an archive-clean run with evidence.

## Setting up the tools

### Atlassian Rovo (Product Managers, Designers)

1. In Rovo, create a new agent. Paste the instructions from
   [product-ai/rovo/feature-definition-agent.md](../product-ai/rovo/feature-definition-agent.md).
   Name it `espec Feature Definition`, the name the guides @-mention.
2. Create a second agent from
   [product-ai/rovo/ui-design-agent.md](../product-ai/rovo/ui-design-agent.md) for designers.
3. Optional: add knowledge sources, such as the Confluence space that holds product context and the
   glossary.
4. Optional: give the agent Jira actions (create a work item, update its description, transition
   it) so it can write the description itself. Without actions, the PM pastes the output into the
   ticket. The agent writes a description only when asked. With ticket moves on (`Ticket status: ON`
   in its instructions) it then moves the ticket it wrote to its status without a question.
5. When the project sets `analytics.follow_up: enabled`, change `Analytics follow-up: OFF` to `ON`
   in the Feature Definition instructions before pasting them.
6. Share the agents with the product team. Use the Jira issue type named in
   `espec/config.yaml` under `tickets.jira.feature_issue_type`. A description template is in
   [product-ai/ticket-templates/jira-feature-definition.md](../product-ai/ticket-templates/jira-feature-definition.md),
   and the one for bug reports in
   [product-ai/ticket-templates/jira-bug-report.md](../product-ai/ticket-templates/jira-bug-report.md).

### Microsoft 365 Copilot (Product Managers, Designers)

1. Open Copilot agent builder and create an agent. Paste the instructions from
   [product-ai/m365-copilot/feature-definition-agent.md](../product-ai/m365-copilot/feature-definition-agent.md).
2. Create a second agent from
   [product-ai/m365-copilot/ui-design-agent.md](../product-ai/m365-copilot/ui-design-agent.md).
3. Under Knowledge, upload the four files in
   [product-ai/m365-copilot/knowledge/](../product-ai/m365-copilot/knowledge/) to the Feature
   Definition agent: `espec-success-metrics.md`, `espec-edge-cases.md`, `espec-epics.md` and
   `espec-review.md`. Its instructions are full, so the format of the success metrics, the edge
   case sweep, the epic rules and the review procedure live there. Optional: add a SharePoint site
   or document library with product context.
4. Share the agents with the product team. The `Analytics follow-up: OFF` line in the Feature
   Definition instructions becomes `ON` when the project sets `analytics.follow_up: enabled`.
5. No agent builder available? Paste
   [product-ai/prompts/feature-definition.prompt.md](../product-ai/prompts/feature-definition.prompt.md)
   at the start of a Copilot chat, then describe the feature. The output is the same document.

The result is pasted into the ticket. For GitHub Issues, use the issue template that ships with the
repository, or the body in
[product-ai/ticket-templates/github-issue-feature-definition.md](../product-ai/ticket-templates/github-issue-feature-definition.md).
A bug report has its own:
[product-ai/ticket-templates/github-issue-bug-report.md](../product-ai/ticket-templates/github-issue-bug-report.md).

### GitHub Copilot (Product Managers, Designers)

For product people who have a GitHub Copilot seat and read access to the repository. They need no
agents in Rovo or M365.

1. Clone the repository that already has espec (an engineer ran `espec init`) and open it in an IDE
   with Copilot Chat, or in GitHub Copilot CLI. Type `/espec-` to see the commands.
2. Connect the Figma MCP server for the design step, and the Atlassian or GitHub MCP server so
   Copilot can read the ticket and write its description on a yes. The settings are in
   [engineering setup, step 7](guides/setup-engineering.md#step-7-let-the-assistant-reach-the-ticket-system-optional-recommended).
   Without a ticket server, paste the description by hand.
3. Run `/espec-feature-definition`. One command covers the definition and its design: it interviews
   for the what and the why, then reads the Figma frames and asks how the design behaves. When the
   frames are not ready yet, `/espec-design-context` runs that design step alone later. A feature
   with screens and no frames at all gets a prototype under `prototype/` to validate. The change
   folder it writes is a local working copy: do not commit it, and delete it once the ticket holds the
   final text. Engineering starts from the ticket with `/espec-inspect-feature-definition`.

### GitHub Copilot (Developers, QA, reviewers)

1. From a checkout of this repository, run `bash bin/espec init path/to/your-repo`
   (or `pwsh bin/espec.ps1 init path/to/your-repo`). It copies `template/`, never overwrites, and
   prints the next steps. Copying `template/` by hand works too.
2. Fill in `espec/project.md` and `espec/config.yaml`: ticket system, project key or repo, stack,
   where tests live, where tech proposals are reviewed.
3. Commit. Prompt files are read from the repository, so the whole team gets the commands on their
   next pull. The `espec validate` workflow now checks `espec/` on every pull request.
4. Restart the IDE so the prompt files under `.github/prompts/` are picked up. In Copilot Chat the
   eleven commands then appear: `/espec-feature-definition`, `/espec-tech-proposal`,
   `/espec-implementation`, `/espec-archive`, `/espec-archive-clean`, the read-only
   `/espec-inspect-feature-definition`, `/espec-assess` and `/espec-inspect-tech-proposal`,
   `/espec-review`, `/espec-design-context` and `/espec-baseline`. If they do not appear, check that prompt files are enabled in the IDE's Copilot
   settings.
5. Enable an MCP server when the organisation allows it: the Atlassian MCP server for Jira, or the
   GitHub MCP server for GitHub Issues. With one of them the tech proposal fetches the ticket by key
   or URL, and with `tickets.move: enabled` every command moves the ticket to its column on the board. Without one, the developer
   pastes the ticket description and moves the ticket by hand.
6. For GitHub Issues with the Copilot coding agent: nothing more to set up.
   `.github/copilot-instructions.md` is read automatically and tells the agent to produce a tech
   proposal pull request before any implementation.

The instructions in `.github/instructions/espec.instructions.md` apply whenever Copilot edits a file
under `espec/`, with or without a command.

### Any other AI assistant

espec does not depend on GitHub Copilot, Rovo or M365 Copilot. Every command and every agent is a
plain Markdown prompt, so any assistant can run it and the result is the same ticket and the same
files.

- **Claude Code and GitHub Copilot CLI** load the commands from `.claude/commands/`: type `/espec-`.
- **Codex, Cursor, Gemini CLI, Windsurf or any other coding agent.** Ask it to follow the prompt file
  for the step, with the ticket: `Follow .github/prompts/espec-assess.prompt.md for BILL-142`. Each
  prompt reads `espec/AGENTS.md`, the topic files under `espec/rules/` it names, `espec/project.md` and `espec/config.yaml` itself. Outside a
  command the agent learns the espec rules from the root `AGENTS.md` (Codex, Cursor, Windsurf),
  `CLAUDE.md` (Claude Code) or `GEMINI.md` (Gemini CLI), which hold an espec block. Give the agent
  an Atlassian or GitHub MCP server, or its CLI, to read and move the ticket; without one, paste the
  ticket and move it by hand.
- **Which ones a project allows.** `ai.allowed` in `espec/config.yaml` lists the assistants allowed on
  the project, for example `[github-copilot, claude-code, m365-copilot]`. Empty, the default, means
  any assistant the organisation approved. A command run in an assistant the list does not name says
  so and stops before it reads or writes anything. See
  [Allowed AI assistants](../template/espec/AGENTS.md#allowed-ai-assistants-aiallowed-in-configyaml).
- **Gemini, ChatGPT, Claude or any other chat (Product Managers, Designers).** Paste a prompt from
  [product-ai/prompts/](../product-ai/prompts/) and answer its questions. It ends with the definition
  ready to paste into the ticket. Move the ticket yourself.

### AI Mobile Security Assessment (developers of mobile apps)

[AI Mobile Security Assessment](https://github.com/Mindera/AI-Mobile-Security-Assessment) is the
security validation `/espec-implementation` runs on an Android, iOS or Kotlin Multiplatform
repository before it writes the pull request description: a static assessment against OWASP MASVS
where every finding cites a file and line.

1. The repository is private. Ask for read access for your GitHub user and check it with
   `gh repo view Mindera/AI-Mobile-Security-Assessment`. Without access the step is skipped and the
   pull request says so; the command never asks for credentials.
2. Install the scanners it needs once: Python 3.11, `gitleaks`, `osv-scanner` and LibreOffice. The
   command runs `msa doctor` and asks before installing anything.
3. `security.tool: mobile-security-assessment` in `espec/config.yaml`, the template default, turns it
   on; `none` turns it off. The command clones the tool outside your repository and runs it on the
   provider you already use, with the same keys or signed-in CLI.
4. Findings in files your change touches become `S.n` tasks and are fixed before the pull request.
   The rest go on the pull request as an alert with `security-report.md`. Nothing is attached when
   the run is clean.

### DiffCompass (reviewers, developers)

[DiffCompass](https://mindera.github.io/diffcompass/) is the code review tool for implementation pull
requests: an agent-led tour of the diff in a local browser, where the reviewer asks questions and
leaves line feedback. It works with Codex, Claude Code, Gemini CLI and GitHub Copilot CLI.

1. Install it from a named release, as in
   [the engineering setup](guides/setup-engineering.md#step-9-diffcompass-optional), or run
   `/espec-review` without it: the command downloads the installer of a named release for you to read
   and runs it only on your yes. The repository is public; the installer needs Git
   and falls back to a plain download when the GitHub CLI is not signed in. Check with
   `diffcompass doctor`.
2. `espec init` adds `.diffcompass.json` at the repository root. It tells the DiffCompass agent to
   read the change folder before explaining code, order the tour by **How to review** in
   `pull-request.md`, and flag code that differs from the tech proposal or the delta specs, behaviour
   no acceptance criterion describes, and direct edits to `espec/specs/`. Add project rules under
   `analysis.instructions`; init never overwrites the file.
3. `review.tool: diffcompass` in `espec/config.yaml`, the template default, makes
   `/espec-implementation` print the review commands when it finishes. Set it to `none` to turn
   that off.
4. Review with `/espec-review`: give it a pull request number, a branch or a change name. It checks
   `pull-request.md` and runs `diffcompass pr <number> --open`, or `diffcompass --base origin/main --open`
   for a branch before it has a pull request. The commands also work on their own. The tour helps the review; approval still happens in the
   pull request.
