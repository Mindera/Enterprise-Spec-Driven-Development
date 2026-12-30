# Product AI pack

Everything Product Managers and Designers need to run **Phase 1 · AI Assisted Feature Definition**
with the tools they have: Atlassian Rovo, Microsoft 365 Copilot, Gemini or any other AI chat. Rovo
and M365 Copilot get ready-made agents; any other chat gets the same flow from the copy-paste prompts
in `prompts/`. Nothing here goes into a code repository. It lives wherever your product team keeps its working material (Confluence, SharePoint,
a shared drive).

Product Managers and Designers who have a coding assistant (GitHub Copilot, Claude Code, Codex or
another) do not need this pack: they run `/espec-feature-definition` in a local copy of the repository, one command for the definition and its
UI design, commit nothing, and write the result to the ticket. See
[GitHub Copilot for Product Managers and Designers](../docs/roles-and-tools.md#github-copilot-product-managers-designers).
Both ways end on the same ticket. The ticket templates here apply to both.

| Folder | What is in it | Who uses it |
|--------|---------------|-------------|
| `rovo/` | Two Rovo Agent definitions: Feature Definition, which also writes bug reports, and UI Design. Name, description, starters and the full instructions to paste. | Rovo admins, then PMs and Designers |
| `m365-copilot/` | The same two agents for Microsoft 365 Copilot agent builder. | M365 admins, then PMs and Designers |
| `prompts/` | Copy-paste prompts for any AI chat (Gemini, ChatGPT, Claude, or Rovo and M365 Copilot when creating an agent is not possible): define a feature or report a bug, add the UI design or build a prototype, review a definition or a bug report. Also the analytics follow-up, which has no agent: it writes the ticket for the Analytics team and, with their answer, the Analytics section. | PMs, Designers, analysts, reviewers |
| `ticket-templates/` | The feature definition and the bug report, each as a Jira description template and as a GitHub issue template, plus the ticket workflow. Azure Boards uses the Jira blocks, with its own state mapping. The epic ([epic.md](ticket-templates/epic.md)) and the analytics follow-up ticket, each one template for any of the three. | PMs, Jira, GitHub and Azure Boards admins |

## The one rule

A feature definition says **what** and **why**. It never says **how**. The agents enforce this: when
you state a solution they ask you to rephrase it as an outcome, and if you insist they record it as a
⚠️ forced technical note that engineering reviews in the tech proposal.

## Setup in five minutes

1. Pick your tool: `rovo/` or `m365-copilot/`. With Gemini or any other chat, skip the agents and paste
   a prompt from `prompts/` instead; step 5 still applies.
2. Create the Feature Definition agent from the file. Paste the Instructions block as is.
3. Create the UI Design agent the same way.
4. Share both agents with the product and design teams. When the project sets
   `analytics.follow_up: enabled` in `espec/config.yaml`, change `Analytics follow-up: OFF` to `ON`
   in the Feature Definition agent's instructions before you paste them. In Rovo, the last lines of
   the instructions carry three more things from that file: `Ticket status: ON` (write `OFF` when it
   says `tickets.move: disabled`), the board's own names for Draft, Waiting for analytics and Ready
   for tech proposal (`tickets.columns.feature-definition`), and the project analytics tickets are
   created in (`analytics.project`).
5. Add the ticket templates from `ticket-templates/` to Jira or Azure Boards so every feature, bug
   and epic starts with the same structure. A GitHub repository needs nothing: `espec init` copies
   the issue templates to `.github/ISSUE_TEMPLATE/`. `espec update` does not refresh them (it
   reports the ones that differ from the toolkit), so engineering copies them again by hand when
   they change.

### Length limits

The Instructions field of Microsoft 365 Copilot agent builder takes 8,000 characters, which is why
that agent keeps the success metrics format, the edge case sweep, the epic rules and the review
procedure in knowledge files. The paste blocks today (the docs check keeps these numbers true):

| Paste block | Characters |
|-------------|------------|
| Rovo, Feature Definition instructions | 16,270 |
| M365 Copilot, Feature Definition instructions | 7,995 |
| `prompts/feature-definition.prompt.md` | 14,235 |

A tool whose instructions field is smaller than a block takes the M365 layout: the short
instructions, with the knowledge files uploaded next to them.

### Gemini, ChatGPT and Claude

A pasted prompt works in any chat. To skip the paste, save each prompt once as a reusable assistant
the team shares: a Gem in Gemini, a custom GPT in ChatGPT, or a Project in Claude. Paste the text
inside the prompt's `text` block as its instructions, set `Analytics follow-up` as step 4 says, and
share it the way the tool allows. It then works like the Rovo and M365 Copilot agents: open it and say
"Define a new feature with me". When a prompt changes in a new toolkit version, paste it again.

Use a tool your organisation approved. When the project lists assistants under `ai.allowed` in
`espec/config.yaml`, check that yours is on it (`gemini`, `chatgpt` or `claude`): the product pack
cannot read that file, so the team keeps to it.

## Using it

1. Open the agent and say "Define a new feature with me". It first asks whether you are writing an
   Epic or a ticket. An Epic is a larger outcome several tickets deliver: the agent writes it, then
   proposes the tickets, and once you agree the list it defines each ticket in turn, as below. Answer the questions. Expect it to
   push on edge cases: what the user sees at every step when it is slow, fails or times out.
   It always asks whether the feature, or the epic it belongs to, is released behind a feature flag,
   and which one. Answer it: "No" is fine, with the reason. It also asks how you will know it
   worked: the business outcome and the KPI it feeds, the expected return, each number that proves
   it (`SM-n`) with its baseline, target and date, each number that must not get worse (`GM-n`,
   the guardrails), and whether it runs as an A/B test or a staged rollout. Bring today's numbers:
   it never invents one. The section is written so an automation can read it after release.
2. Ask a Designer to run the UI Design agent on the ticket and paste the UI design section back.
   Screens and no designs yet: say "Prototype this feature" to the same agent. It builds a page you
   open in a browser. Walk every use case in it with at least one person who will use or support the
   feature, tell the agent who validated it and what must change, and attach the page to the ticket.
3. When the readiness check is all ✅, paste the result into the ticket and set its status to
   **Ready for tech proposal**: the status line in a GitHub issue, the status of the ticket in Jira
   or Azure Boards, where the description has no header line. The Rovo agent, when it writes the
   ticket for you, moves it to that column on the board as well; from M365 Copilot or a pasted prompt, you move it. When your project has the analytics follow-up on, the agent says
   **Waiting for analytics** instead: run the
   [analytics follow-up prompt](prompts/analytics-follow-up.prompt.md), send its ticket to the
   Analytics team, and run it again with their answer. The feature goes to engineering after that,
   unless you mark it "Not needed" or "In parallel" with who decided and why.
4. From here the ticket moves on its own, once engineering has turned ticket moves on
   (`tickets.move: enabled`): each engineering command moves it to the next column of the board
   when it runs, so the board shows where your feature is without anyone remembering to drag it.
   Until then each command says which move to make.
   A developer checks the ticket with `/espec:inspect-feature-definition`, then assesses it against
   the code with `/espec:assess` and posts the result as a
   ticket comment: what exists today, what depends on other teams, alternatives with their
   consequences, anything that cannot be met as written. Decide on what it raises; the ticket
   description stays the agreed scope until you change it.
   When the outcome is **Further discovery required**, answer what is yours, update the description,
   and engineering re-assesses; the new comment says what was resolved.
5. Once the assessment outcome is **Ready for tech proposal**, engineering picks the ticket up with
   `/espec:tech-proposal`. Their questions come back as a ticket comment. Answer them in the ticket;
   they re-import the definition.
6. When the work is built and verified, engineering posts an **acceptance request** on the ticket:
   where to try it and, criterion by criterion, what you should see. Try it and reply "Accepted", or
   say which criterion is not as defined. Moving the ticket to **Accepted / Ready for release** is yours to do, and
   nobody does it for you. This is a look at the working result, not a second test pass. Something you now want that the definition does not say is new scope: update the
   description and engineering picks it up as a proposal update or a ticket of its own.
7. The release note that closes the ticket lists your success metrics and guardrails under "To
   check after release", each with its date. On that date the numbers are read from the Source each
   metric names, by engineering or by an automation, and compared with the target: met, not met or
   not measured, and for a guardrail held or breached. A guardrail is watched from release, and a
   breach comes to its owner at once. A metric that was not met is your call: nothing, a new ticket, or a rollback.

## Bugs

A bug is something that does not do what was intended. Whoever found it (QA, support, a developer, a
Product Manager) opens the Feature Definition agent and says "Report a bug with me". It asks who is
affected and how often, what was expected and what happened instead, and the steps to reproduce, then
prints a bug report with its own, shorter readiness check. Paste it into the ticket and set the status
to **Ready for tech proposal**.

A bug has no UI design pass and no technical assessment: engineering picks the ticket up with
`/espec:tech-proposal`, finds the root cause, and starts the fix with a test that reproduces the bug.
A suspected cause or a proposed fix is a how and stays out of the report. Asking for behaviour the
product never had is a feature: define it as one.

---

<sub>GitHub Copilot is a trademark of GitHub, Inc. and Microsoft Corporation. Microsoft 365 Copilot is a trademark of Microsoft Corporation. Rovo is a trademark of Atlassian Pty Ltd. Claude is a trademark of Anthropic, PBC. Codex and ChatGPT are trademarks of OpenAI. Gemini is a trademark of Google LLC. Enterprise Spec Driven Development is an independent project and is not affiliated with, sponsored by, or endorsed by GitHub, Microsoft, Atlassian, Anthropic, OpenAI or Google.</sub>
