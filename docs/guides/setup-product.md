# Product setup

How to give Product Managers and Designers the espec Feature Definition and UI Design agents in
the tool they already have, Atlassian Rovo or Microsoft 365 Copilot, and the ticket template that
engineering's tools recognise. Nothing here touches a code repository.

Product people who have GitHub Copilot can skip the agents: they run one command,
`/espec-feature-definition`, in a local copy of the repository instead. See
[GitHub Copilot for Product Managers and Designers](../roles-and-tools.md#github-copilot-product-managers-designers).
The ticket template (step 4 onwards) still applies, because the ticket is the hand-off either way.

| | |
|---|---|
| Who | A Rovo or M365 Copilot admin to create and share the agents (fifteen minutes). A Jira, GitHub or Azure Boards admin for the ticket template (ten minutes). Then every PM and Designer. |
| Needs | Rovo with agent creation enabled, or Microsoft 365 Copilot with agent builder. A Jira project, a GitHub repository or an Azure Boards project for tickets. |
| Result | Two shared agents, a ticket template, and a product team that can produce a definition engineering accepts without a rewrite: the feature flag question answered, the feature tried on designs or on a prototype, and, when the project asks for it, the Analytics team's answer on what to measure. |

Everything to paste lives in [product-ai/](../../product-ai/README.md).

## Step 1: pick the tool

| You have | Use | Notes |
|---|---|---|
| Atlassian Rovo | [rovo/](../../product-ai/rovo/feature-definition-agent.md) | The agent can read and, when asked, write the Jira description through Jira actions |
| Microsoft 365 Copilot | [m365-copilot/](../../product-ai/m365-copilot/feature-definition-agent.md) | The agent writes the document; the PM pastes it into the ticket. The Instructions field takes 8,000 characters; the text fits |
| GitHub Copilot and read access to the repository | [`/espec-feature-definition`](../roles-and-tools.md#github-copilot-product-managers-designers) | No agents to create. One command covers the definition and its UI design, in a local copy of the repository; Product commits nothing and writes the ticket |
| Neither, or no permission to create agents | [prompts/](../../product-ai/prompts/feature-definition.prompt.md) | Paste the prompt at the start of any chat. Same output, no setup |

## Step 2: create the Feature Definition agent

In Rovo: Rovo, then Agents, then Create agent. In M365 Copilot: Copilot, then Create agent, then
Configure. In both:

1. **Name:** `espec Feature Definition`. Short, so it is easy to @-mention.
2. **Description:** copy it from the agent file.
3. **Instructions:** paste the whole `Instructions` block from the agent file, unchanged. Do not
   summarise it: the readiness check and the product boundary rules are the point. One line is
   yours to set in both tools: `Analytics follow-up: OFF`. Change it to `ON` when engineering's
   `espec/config.yaml` says `analytics.follow_up: enabled` ([step 7](#step-7-the-analytics-follow-up-optional)).
   The agent cannot read that file, so this line is how it knows. In Rovo, the last lines of the
   instructions carry three more settings from that file ([step 4](#step-4-add-the-ticket-template)).
4. **Conversation starters:** the ones in the agent file.
5. **Knowledge:** in M365 Copilot, upload
   [knowledge/espec-success-metrics.md](../../product-ai/m365-copilot/knowledge/espec-success-metrics.md),
   [knowledge/espec-edge-cases.md](../../product-ai/m365-copilot/knowledge/espec-edge-cases.md),
   [knowledge/espec-epics.md](../../product-ai/m365-copilot/knowledge/espec-epics.md)
   and [knowledge/espec-review.md](../../product-ai/m365-copilot/knowledge/espec-review.md): the
   Instructions field is full, so the format of the success metrics, the edge case sweep, the epic
   rules and the review of a definition live there. Rovo carries all four in its instructions. Optional in both: the Confluence space or SharePoint site with product
   strategy, personas and the glossary. This is what makes the agent use your words.
6. **Actions (Rovo, optional):** Jira "Create work item" and "Update work item description", and
   the action that transitions a work item. The agent creates a work item or writes a description
   only when asked. With ticket moves on (`Ticket status: ON`,
   [step 4](#step-4-add-the-ticket-template)), it then moves the ticket it wrote to its status
   without a question.
7. **Capabilities (M365):** none. Leave code interpreter and image generation off.
8. **Share** with the product and design groups.

## Step 3: create the UI Design agent

Same steps with [rovo/ui-design-agent.md](../../product-ai/rovo/ui-design-agent.md) or
[m365-copilot/ui-design-agent.md](../../product-ai/m365-copilot/ui-design-agent.md). Name it
`espec UI Design`. Knowledge: design principles, content guidelines, accessibility standards.
Share with the design group, and with the product group too: when a feature has screens and no
designs, a PM says "Prototype this feature" to this agent and gets one page to open in a browser and
validate with a user. In M365 Copilot leave the capabilities off here as well: the agent prints the
page as text.

## Step 4: add the ticket template

**Jira.** Save
[ticket-templates/jira-feature-definition.md](../../product-ai/ticket-templates/jira-feature-definition.md)
as the description template of the issue type that carries features (set the same type in the
repository's `espec/config.yaml` under `tickets.jira.feature_issue_type`). Add the workflow statuses
from that file, or keep the columns you have: engineering writes their names in `espec/config.yaml`
under `tickets.columns`, per command, and names the board under `tickets.board`. Two espec statuses
can share one of your columns, and a status your board has no place for is left empty.

Once engineering sets `tickets.move: enabled` in the same file, the engineering commands move the
ticket themselves, through the Jira connection of the developer who runs them, and so does the Rovo
agent once it has written the ticket. "Who moves it" below is whose step it is. A new project
starts with `tickets.move: disabled`: each command then says which move to make, and a person
makes it.

The Rovo agent cannot read that file. The last lines of its instructions hold the same three
things, and an admin keeps them in step: `Ticket status: ON` or `OFF`, the board's names for Draft,
Waiting for analytics and Ready for tech proposal, and the project analytics tickets are created
in. Give the agent the Jira action that transitions a work item. An M365 Copilot agent has no way
to reach Jira: it says which status the definition has, and the PM moves the ticket.

| Status | Who moves it | Meaning |
|---|---|---|
| Draft | Product | Definition in progress |
| Waiting for analytics | Product | Only with the analytics follow-up on. Every other readiness line passes, the analytics ticket is open, and the definition waits for its answer |
| Ready for tech proposal | Product | The readiness check passed; engineering can investigate |
| In technical assessment | Engineering | A developer is assessing the ticket against the code with `/espec:assess` |
| Further discovery required | Engineering | The assessment raised blocking items: a product decision, a confirmation from another team, a spike. Each is in the assessment comment with an owner. Product answers and updates the description; engineering re-assesses |
| Assessed, ready for tech proposal | Engineering | The assessment outcome is Ready for tech proposal and the description holds the agreed scope |
| Tech proposal in review | Engineering | The proposal pull request exists; Questions for Product may be in a comment |
| In progress | Engineering | Implementation started |
| Ready for acceptance | Engineering | Implementation is done and verified by QA; the acceptance request is a comment |
| Accepted / Ready for release | Product | The product owner has seen it work and replied "Accepted" on the ticket. Accepted work can be released |
| Done / Released | Engineering | Archived: the work is merged and in the release. The release note is the last comment, with who accepted, where it is live, the ticket that removes its feature flag and the success metrics to check after release |

The same statuses as a board, one column each, with the espec step behind every move:

![The espec steps as a Jira board with one column per status: Draft, Waiting for analytics, Ready for tech proposal, In technical assessment, Further discovery required, Assessed and ready for tech proposal, Tech proposal in review, In progress, Ready for acceptance, Accepted / Ready for release and Done / Released. The ticket BILL-142 moves from column to column, and each column shows who moves the ticket there and the espec command behind the move](../../assets/espec-jira-board.gif)

For bugs, save
[ticket-templates/jira-bug-report.md](../../product-ai/ticket-templates/jira-bug-report.md) as the
description template of the Bug issue type. A bug uses the same statuses without the three assessment
ones. For epics, save [ticket-templates/epic.md](../../product-ai/ticket-templates/epic.md) as the
description template of the Epic issue type. An epic is never moved by the commands: its tickets are.

**GitHub Issues.** Nothing to do: the repository initialised by engineering carries
`.github/ISSUE_TEMPLATE/feature-definition.md`, so "New issue, Feature definition" opens the skeleton
with the `feature-definition` label applied, and `bug-report.md`, so "New issue, Bug report" opens a
bug report with the `bug` label. `espec update` does not refresh these two files: it reports the ones
that differ from the toolkit, and engineering copies them again by hand. An epic is a parent issue
whose body is the block in [ticket-templates/epic.md](../../product-ai/ticket-templates/epic.md).

**Azure Boards.** A project administrator saves the same blocks as work item templates: the feature
definition from
[ticket-templates/jira-feature-definition.md](../../product-ai/ticket-templates/jira-feature-definition.md)
for the User Story type (or the type engineering sets under
`tickets.azure_devops.feature_work_item_type`), the bug report from
[ticket-templates/jira-bug-report.md](../../product-ai/ticket-templates/jira-bug-report.md) for the
Bug type, and the epic from [ticket-templates/epic.md](../../product-ai/ticket-templates/epic.md) for
the Epic or Feature type. The whole definition goes in Description. The states and tags that carry
the espec statuses are in
[ticket-templates/azure-boards.md](../../product-ai/ticket-templates/azure-boards.md).

In a GitHub issue, keep the first line of the template, `<!-- espec:feature-definition v1 -->`. It is
how engineering's tools recognise a feature definition there. A Jira description or an Azure Boards
Description has no such line: both drop HTML comments and already hold the key, the reporter and the
status in fields, so the description starts at `# Feature:`. Engineering's tools recognise it by the issue type and the
`## Why`, `## What` and `## Acceptance criteria` headings, and the import adds the marker and the
header line to `feature.md`.

## Step 5: run one definition together

Book thirty minutes with the PMs and Designers and define a real, small feature with the agent on
screen. Five things to show:

- **The interview.** The agent asks in rounds of at most four questions and insists on a second and
  third use case and on edge cases. Answer with specifics (numbers, names, dates). Vague answers
  produce vague definitions.
- **The product boundary.** Say a how on purpose ("use the nightly batch job") and watch the agent
  quote it, offer an outcome instead, and ask once whether to force it. Show what a forced technical
  note looks like and explain that engineering must answer it in the tech proposal.
- **The feature flag question.** The agent always asks whether the feature, or its epic, must be
  merged before users may see it, and behind which flag. Show that "No" is a full answer when it has
  a reason, and that an epic released together shares one flag.
- **The prototype.** Pick a feature with a screen and no designs, say "Prototype this feature" to
  the UI Design agent, save the page and click through it. Explain that the definition is not ready
  until someone who will use the feature has done the same, and that nobody builds from that page.
- **The readiness check.** One line per rule, each ✅ or ❌ with a fix. The definition is Ready for
  tech proposal only when every line passes.

Then show the hand-off: paste into the ticket, set the status, and what engineering sends back:
a comment from `/espec:inspect-feature-definition`, then the technical assessment from
`/espec:assess` (what exists, dependencies on other teams, alternatives for product to decide), and
later Questions for Product. "Further discovery required" is not a rejection: it is a list of
decisions and confirmations, each with an owner, after which engineering assesses again.

## Step 6: give reviewers the review prompt

Anyone can check a ticket before engineering sees it with
[prompts/review-feature-definition.prompt.md](../../product-ai/prompts/review-feature-definition.prompt.md).
It runs the same checks as engineering's inspect command, so both sides reach the same verdict. QA
and product leads use it most. The Feature Definition agent runs the same review when someone says
"Review my feature definition" and pastes one.

## Step 7: the analytics follow-up (optional)

Skip this unless the project wants the Analytics team to say what must be measured before
engineering starts. It is a project decision, made once, and engineering records it in
`espec/config.yaml` as `analytics.follow_up: enabled`.

1. Set `Analytics follow-up: ON` in the Feature Definition agent's instructions (step 2). The agent
   then ends a definition that passes every other line with **Waiting for analytics**, not Ready.
2. Give PMs the [analytics follow-up prompt](../../product-ai/prompts/analytics-follow-up.prompt.md).
   Run once with the definition, it writes the ticket for the Analytics team and the Analytics
   section with status Requested. Run again with the team's answer, it fills the section and sets it
   to Complete.
3. Agree with the Analytics team where their tickets go, and have engineering write it in
   `espec/config.yaml`: the board as `analytics.board`, its project as `analytics.project`, the type
   of ticket they work from as `analytics.issue_type`. To ask them something else than the standard
   four questions (what must be measured, where the numbers are read, how the groups of an
   experiment are told apart, whether a baseline is needed before release), engineering points
   `analytics.template` at a text of yours. Then add the
   **Waiting for analytics** status, label or tag from
   [ticket-templates/analytics-follow-up.md](../../product-ai/ticket-templates/analytics-follow-up.md).
4. Tell PMs the two ways out for one ticket: **Not needed**, with the reason, and **In parallel**,
   with who decided and why. Both are written in the Analytics section, and neither is the agent's
   to choose.

With the follow-up off, a PM can still ask for it on one feature: the prompt works the same, and a
definition that carries an Analytics section is held to it.

## Verify the setup

- A PM can open the agent, say "Define a new feature with me", and reach a definition with every
  readiness line ✅ in one sitting, feature flag included.
- A Designer can paste that definition into the UI Design agent and get an UI design
  section plus new `EC-n` and `AC-n` entries numbered after the existing ones.
- "Prototype this feature" in the UI Design agent returns one page that opens in a browser.
- With the analytics follow-up on, the Feature Definition agent ends on Waiting for analytics.
- The pasted ticket starts with the marker line (GitHub) or with `# Feature:` (Jira, Azure Boards).
- Engineering runs `/espec-inspect-feature-definition` on that ticket and gets zero blocking findings.

## Common problems

| Symptom | Cause | Fix |
|---|---|---|
| The agent writes the document after the first answer | Instructions were shortened or paraphrased | Paste the Instructions block unchanged |
| The agent accepts "use service X" without comment | Same | Same. The product boundary rules are in the block |
| M365 agent builder rejects the instructions | Over 8,000 characters after edits | Use the file as is; it fits |
| A Jira description starts with `<!-- espec:feature-definition v1 -->` or a `**Ticket:**` line | The agent or template is older than v1.0.22 | Delete both lines; the description starts at `# Feature:`. Update the agent's instructions |
| Engineering's inspect finds hows the agent missed | The readiness check is the agent's own opinion | Run the review prompt before handing over; trust the inspect verdict |
| The agent says Ready and engineering's inspection says the definition waits for analytics | The project turned the follow-up on and the agent still says `Analytics follow-up: OFF` | Set it to `ON` in the instructions and share the agent again |
| The prototype comes back as a description of screens, not a page | The UI Design agent has old instructions | Paste the current Instructions block |
| Ids restart at 1 after the Designer's pass | The Designer pasted an old version | Always paste the current ticket description; the agent numbers after the highest existing id |
