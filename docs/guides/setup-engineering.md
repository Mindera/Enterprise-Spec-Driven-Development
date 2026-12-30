# Engineering setup

How to put espec into a code repository so that every developer, QA engineer and reviewer gets the
espec commands in the AI assistant they use, the formats and the validation, with nothing installed on
their machines.

| | |
|---|---|
| Who | One developer with write access to the repository. Thirty minutes, once. |
| Needs | A coding assistant that works in the repository: GitHub Copilot with agent mode, Claude Code, Codex, Cursor, Gemini CLI or another. A `bash` shell (macOS, Linux, Git Bash) or PowerShell. Python is not needed. |
| Result | `espec/` and `.github/` in the repository. The `/espec-` commands in Copilot Chat, Copilot CLI and Claude Code, and the same prompt files in any other assistant, for the whole team. `espec validate` on every pull request. |

## What you get

| Path | What it is | Who maintains it |
|---|---|---|
| `espec/AGENTS.md` | The rules every prompt reads first, and the index of the topic files | The toolkit. `espec update` overwrites it. |
| `espec/rules/` | One file per topic: the formats, lanes, ticket status, archive and reports. A command reads the ones its prompt names | The toolkit. `espec update` overwrites them. |
| `espec/project.md` | Your product, stack, teams and traps | You. Never overwritten. |
| `espec/config.yaml` | Ticket system, review tool, rules per phase | You. Never overwritten. |
| `espec/specs/` | The system as it is today, one folder per capability | The archive step only |
| `espec/changes/` | Work in flight, one folder per change | The commands |
| `espec/templates/` | Blank files the commands start from | The toolkit |
| `espec/bin/` | The validator and helpers, no toolkit needed | The toolkit |
| `espec/.gitattributes` | Keeps the bash CLI on LF line endings on every platform, so bash can run it | The toolkit |
| `espec/LICENSE.md` | The toolkit's licence, which must travel with its files | The toolkit. `espec update` refreshes it. |
| `espec/.toolkit-version` | The toolkit version the repository runs; `espec/bin/espec version` prints it | The toolkit. `espec update` refreshes it. |
| `.github/prompts/espec-*.prompt.md` | The espec commands, one prompt file each. Copilot Chat loads them; any other assistant is told to follow one | The toolkit |
| `.claude/commands/espec-*.md` | Thin wrappers that run the prompt files in GitHub Copilot CLI and Claude Code, which do not load prompt files | The toolkit |
| `.github/instructions/espec.instructions.md` | Format rules applied whenever Copilot edits `espec/**` | The toolkit |
| `.github/copilot-instructions.md` | Repository-wide rules, including for the Copilot coding agent | You, after init. Never overwritten. |
| `AGENTS.md`, `CLAUDE.md`, `GEMINI.md` | The files Codex, Cursor, Windsurf, Claude Code and Gemini CLI read on their own. Each holds an espec block that points to `espec/AGENTS.md` and `ai.allowed` | You, except the espec block, which `espec update` keeps current. A file that exists gets the block appended. |
| `.github/workflows/espec-validate.yml` | CI: validation on every pull request, `config.yaml` syntax, and main specs changed only by archive | The toolkit |
| `.github/ISSUE_TEMPLATE/feature-definition.md` | New issue skeleton for GitHub Issues projects | You |
| `.github/ISSUE_TEMPLATE/bug-report.md` | New issue skeleton for bug reports in GitHub Issues projects | You |
| `.github/PULL_REQUEST_TEMPLATE/espec-spec-change.md` | Pull request body for a tech proposal, an archive, an archive-clean or a baseline | You |
| `.github/PULL_REQUEST_TEMPLATE/espec-urgent-fix.md` | Pull request body for an urgent fix: who declared it, what is broken, how to roll back | You |
| `.diffcompass.json` | Code review tour settings for DiffCompass | You, after init |
| `.markdownlint-cli2.yaml` | A markdownlint starting point that leaves the espec managed files out | You, after init. Never overwritten. |

## Step 1: clone the toolkit and run init

```bash
git clone https://github.com/Mindera/Enterprise-Spec-Driven-Development.git ~/espec
```

```bash
~/espec/bin/espec init /path/to/your/repo
```

On Windows:

```powershell
~\espec\bin\espec.ps1 init C:\path\to\your\repo
```

`init` copies [template/](../../template/) into the repository and never overwrites a file that
exists. It prints what it created and what it skipped, and commits nothing: the new files go on a
branch in [step 4](#step-4-commit-and-open-a-pull-request).

## Step 2: fill in project.md

[`espec/project.md`](../../template/espec/project.md) is read by every command before it writes
anything. Keep it factual and short. The sections that change the quality of tech proposals most:

- **Stack and conventions: Tests.** Where tests live, how to run them, what counts as enough. The
  implementation step checks tasks only after running the verification they name, so it must know
  the commands.
- **Ticketing.** The ticket system and the type that carries a feature (a Jira Story, a GitHub
  issue, an Azure Boards User Story), and where tech proposals are reviewed. Write the
  pull request rhythm you chose (see [the guides index](README.md#pull-requests-along-the-way)).
- **Feature flags.** Where flags live, how one is turned on and by whom. Every feature definition
  says whether it ships behind a flag, and the assessment checks that answer against the code: it
  needs to know where to look.
- **Things engineers always get wrong here.** Legacy corners, naming oddities, modules that look
  reusable and are not. Every line here saves a Question for Product or a wrong decision later.

Ask your coding assistant to draft it: "Read the repository and draft `espec/project.md` following its section
headings. Cite paths." Then correct it. A wrong `project.md` is worse than an empty one.

## Step 3: fill in config.yaml

[`espec/config.yaml`](../../template/espec/config.yaml):

| Key | Set it to |
|---|---|
| `ai.allowed` | The AI assistants allowed on this project, such as `github-copilot`, `claude-code`, `codex` or `m365-copilot`. Empty, the default: any assistant the organisation approved. Listed: a command run in any other assistant says so and stops. See [Allowed AI assistants](../../template/espec/AGENTS.md#allowed-ai-assistants-aiallowed-in-configyaml). |
| `tickets.system` | `jira`, `github` or `azure-devops` |
| `tickets.jira.*` | Base URL, project key, the issue type that carries feature definitions |
| `tickets.github.*` | `owner/repo` and the label the issue template applies |
| `tickets.azure_devops.*` | The organisation URL, the project, and the work item type that carries feature definitions. See [Azure DevOps](#azure-devops) |
| `tickets.board` | The board the flow is mapped on: its name or its URL. A Jira board, a GitHub project or an Azure Boards team board. |
| `tickets.move` | `disabled`, what a new project starts with: the commands print each move and a person makes it. `enabled`: every command moves the ticket to its column, on its own, through the connection of [step 7](#step-7-let-the-assistant-reach-the-ticket-system-optional-recommended). Turn it on once `tickets.columns` carries the names of your board. |
| `tickets.columns` | The name each espec status has on that board, per command. Leave the defaults when the board uses the espec names. Two statuses can share a column, an empty name skips that move, and a key left out keeps the espec name. |
| `review.tool` | `diffcompass`, the default, once the team has [DiffCompass](https://mindera.github.io/diffcompass/) installed; the implementation step then prints the review commands. `none` until then, or to turn that off. |
| `review.version` | The DiffCompass release the team runs, such as `v2.8.1`. `/espec:review` installs that release and no other. Empty: it installs the latest, and says which. |
| `review.base` | The branch DiffCompass compares against before a pull request exists, usually `origin/main`. The security validation uses it too, to tell the files the change touches from the rest. |
| `security.tool` | `mobile-security-assessment`, the default: the implementation step runs [AI Mobile Security Assessment](https://github.com/Mindera/AI-Mobile-Security-Assessment) on Android, iOS and Kotlin Multiplatform repositories, when the signed-in GitHub user can read its private repository. `none` to turn it off. A non-mobile repository is skipped on its own. |
| `security.repo` | The tool's repository, `Mindera/AI-Mobile-Security-Assessment`. Change it only for a fork. |
| `security.ref` | The tag or commit of that repository the assessment runs from. Empty: its default branch. Either way the pull request records the commit that ran. Pin it once the team trusts a release: the step follows that repository's instructions to run the assessment, and only for that. |
| `security.platforms` | `[android]`, `[ios]`, `[kmp]` or several. Empty: detected from the repository. |
| `security.commands` | The security checks the project already trusts, each with a `name` and a `run` line: a dependency audit, a static analysis, a secret scan. The implementation step runs them on any repository before the pull request description, fixes what the change caused and reports the rest. Empty: none. |
| `analytics.follow_up` | `disabled`, the default: nothing changes. `enabled`: after the feature definition, a ticket goes to the Analytics team, and the definition waits for the answer before the readiness check returns Ready. One ticket can skip it or go on without it. Decide it with product, and tell them: their agent has a matching `Analytics follow-up: ON` line. See [Analytics follow-up](../workflow.md#analytics-follow-up). |
| `analytics.team` | Who receives the analytics ticket, as the ticket should name them. |
| `analytics.board` | The Analytics team's board, where that ticket is created: its name or its URL. |
| `analytics.project` | The project behind that board: a Jira project key, an `owner/repo`, an area path. Empty: next to the feature. |
| `analytics.issue_type` | The type of ticket the Analytics team works from. `Task` by default. |
| `analytics.template` | The text of the analytics ticket: `espec/templates/analytics-ticket.md` by default. To ask your Analytics team something else, copy it outside `espec/templates/` (which `espec update` rewrites) and point this at your copy. |
| `feature_flags.removal_ticket` | `enabled`, the default: archiving a change that created a feature flag creates a ticket for removing that flag later. `disabled`: no ticket. |
| `feature_flags.board`, `feature_flags.project`, `feature_flags.issue_type` | Where that ticket is created and as what. Empty: next to the feature, as a `Task`. |
| `feature_flags.template` | The text of that ticket: `espec/templates/flag-removal-ticket.md` by default. For a text of your own, copy it outside `espec/templates/` (which `espec update` rewrites) and point this at the copy. |
| `lanes.untracked_changes` | What CI does with a pull request that changes code, touches no change folder and does not say `espec: no behaviour change`. `warn`, the default, annotates it. `require` fails it: move there once the team is used to the line. `off` skips the check. See [Small and urgent changes](lanes.md). |
| `related_repos` | The other repositories the features defined here touch, each with a `name`, a `url`, the `branch` read and an `about` line in product words: the backend behind the app, a shared library, the other platform. The feature definition reads their code, with this repository's (in a spec hub, with the `repos:` repositories'), to learn how the product behaves today and asks product to confirm it, without writing any of the how into the definition. The assessment and the tech proposal read them for dependencies. They are read-only: a repository the changes also change belongs in a [spec hub](setup-spec-hub.md). `espec/bin/espec repos` clones them under `repos/`; add `/repos/` to `.gitignore`. Empty: this repository only. |
| `archive.clean.prune_archived_changes_older_than_days` | `0` to keep every archived change. A number of days to have old archive folders listed for pruning. |
| `context` | Two sentences on the product, the stack, how to run tests. The prompts apply it; they do not paste it. |
| `rules.*` | One line each. The place for house rules: API versioning policy, mandatory security review for changes touching authentication, test coverage per group. |

## Step 4: commit and open a pull request

```bash
git checkout -b espec/init
git add espec .github .claude .diffcompass.json .markdownlint-cli2.yaml AGENTS.md CLAUDE.md GEMINI.md
git commit -m "Add espec"
```

The `espec validate` workflow runs on it, as on every pull request. With no changes and no main specs yet it
reports "Main specs: none yet" and passes. Merge it. Prompt files are read from the repository, so
everyone gets the commands on their next pull.

## Step 5: protect approval and the main specs

The status line `**Status:** Approved by <name>, YYYY-MM-DD` in `tech-proposal.md` is what the
implementation command checks, and anyone can type it, with any name. Two GitHub settings make it mean what it says. Ask a repository admin.

1. **CODEOWNERS.** Add these lines to the repository's CODEOWNERS file, with your teams. GitHub reads
   the first of `.github/CODEOWNERS`, `CODEOWNERS` and `docs/CODEOWNERS` it finds, so extend the one
   you have rather than adding a second; `init` does not create one for that reason.

```text
# espec: who approves tech proposals, and who reviews main spec changes and the conventions
/espec/changes/**/tech-proposal.md   @your-org/tech-leads
/espec/specs/                        @your-org/tech-leads
/espec/AGENTS.md                     @your-org/tech-leads
/espec/rules/                        @your-org/tech-leads
/.github/prompts/espec-*.prompt.md   @your-org/tech-leads
```

   Replace `@your-org/tech-leads` with real teams or users that have write access to the repository.
   GitHub treats a placeholder (`@your-org/...`, a `TODO` team, `<tech-leads>`) as an unknown owner and
   requests no review from it, so the Approved line stays a claim. `espec doctor` warns on one and,
   with the GitHub CLI signed in, reports the errors GitHub finds in the file.

2. **Branch protection** (or a ruleset) on the default branch: require a pull request, require review
   from Code Owners, and require the status check `Validate espec changes and specs`. That is the job
   of the `espec validate` workflow, and GitHub lists a required check by its job name. Without
   "Require review from Code Owners" the CODEOWNERS file only suggests reviewers.

That check also fails a pull request that changes `espec/specs/` without archiving a
change in it, so a hand edit to the main specs cannot pass review unnoticed.

Write the approvers' names in `espec/project.md` under Ticketing too, so the commands can name them.

## Step 6: check the commands in your assistant

In GitHub Copilot:

1. Pull `main` and restart the IDE.
2. Open Copilot Chat, switch to **Agent** mode, and type `/espec-`. The eleven commands appear:
   `/espec-feature-definition`, `/espec-tech-proposal`, `/espec-implementation`, `/espec-archive`,
   `/espec-archive-clean`, `/espec-inspect-feature-definition`, `/espec-assess`,
   `/espec-inspect-tech-proposal`, `/espec-review`, `/espec-design-context`, `/espec-baseline`.
3. If they do not appear, check that prompt files are enabled in your IDE's or Terminal's Copilot
   settings and that `.github/prompts/` is in the prompt file locations. The Copilot documentation
   for your IDE or Terminal covers prompt file support; the prompt files are plain Markdown and can be
   pasted into the chat when they cannot be loaded.
   GitHub Copilot CLI does not load prompt files at all: in `copilot` (and in Claude Code) the same
   `/espec-` commands come from the wrappers in `.claude/commands/`, which read and follow the prompt
   file. They run only when typed.
4. Run `/espec-inspect-feature-definition` on the worked example to see a command end to end: paste
   the contents of
   [examples/changes/bill-142-invoice-csv-export/feature.md](../../examples/changes/bill-142-invoice-csv-export/feature.md).

The prompts run in agent mode because they read files, search the code and, during implementation,
run tests. In ask mode they can only talk.

In Codex, Cursor, Gemini CLI, Windsurf or any other coding assistant, name the prompt file:
`Follow .github/prompts/espec-inspect-feature-definition.prompt.md` and paste the same example.
Several of them can save that sentence as a command of their own; their documentation says where.
They read the root `AGENTS.md` (Codex, Cursor, Windsurf) or `GEMINI.md` (Gemini CLI) on their own,
and its espec block sends them to `espec/AGENTS.md` and `ai.allowed` even outside a command. Check
that `init` or `update` left that block in each of the three files.

## Step 7: let the assistant reach the ticket system (optional, recommended)

Without a connection, every command that takes a ticket key asks you to paste the description. With
one, `/espec-tech-proposal BILL-142` fetches it, and the inspect commands compare the live ticket with
`feature.md`.

- **Jira:** the Atlassian Remote MCP Server, enabled by an Atlassian admin and added to the MCP
  configuration of your IDE or Terminal. Each developer signs in once.
- **GitHub Issues:** the GitHub MCP server, or the `gh` CLI signed in on the machine. The prompts
  accept either.

The same connection moves the ticket, once you set `tickets.move: enabled`: each command then moves
the ticket to its column when it changes where the work stands, and says so on its last line. A new
project starts with `disabled`, so nothing writes to your board before you decide. For the moves to
work:

- The server offers the tools that list and make transitions (in the Atlassian server,
  `getTransitionsForJiraIssue` and `transitionJiraIssue`), and the signed-in developer may
  transition issues in the project.
- The IDE asks before a tool that writes runs. Allow the transition tool for the workspace, or each
  move waits for a click.
- The board's columns are in `tickets.columns` when they are not the espec names: one line per
  status, under the command that moves the ticket there. `espec doctor` warns on a key it does not
  know. Where the workflow has no transition between two columns, the command says which ones the
  ticket offers and leaves it: add the transition, or move that one by hand.
- To keep the moves with people, leave `tickets.move: disabled`. Every command then prints the move
  it would have made.

- **Figma** (for the design step of `/espec-feature-definition`, which `/espec-design-context` also
  runs on its own): the Figma MCP server. The remote server needs a Figma
  seat with Dev Mode access; the desktop app's local server is an alternative when the remote one is
  not allowed. The tech proposal may read the same linked frames for components and tokens.

An example `.github/mcp.json` for VS Code and the Copilot CLI:

```json
{
  "servers": {
    "atlassian": { "type": "http", "url": "https://mcp.atlassian.com/v2/mcp" },
    "figma": { "type": "http", "url": "https://mcp.figma.com/mcp" }
  }
}
```

Other assistants keep the same two servers in their own file:

| Assistant | File | Shape |
|---|---|---|
| Claude Code | `.mcp.json` at the repository root | `{ "mcpServers": { "atlassian": { "type": "http", "url": "..." } } }` |
| Cursor | `.cursor/mcp.json` | `{ "mcpServers": { "atlassian": { "url": "..." } } }` |
| Gemini CLI | `.gemini/settings.json` | `{ "mcpServers": { "atlassian": { "httpUrl": "..." } } }` |
| Codex | `~/.codex/config.toml`, per developer | `[mcp_servers.atlassian]` then `url = "..."` |

For the Figma desktop server, use `"url": "http://127.0.0.1:3845/mcp"` with the desktop app open and
its MCP server enabled. A setup that differs per developer goes in that developer's own user-level
configuration instead of the shared file.

Commit the MCP configuration file only if your organisation allows it; the server URL is not a secret, the
sign-in is per user. Check the current server URLs in the Atlassian, GitHub and Figma documentation,
and the file formats in each assistant's; they change more often than this toolkit.

## Step 8: the Copilot coding agent (GitHub Issues projects)

When issues are assigned to the Copilot coding agent, it reads
[`.github/copilot-instructions.md`](../../template/.github/copilot-instructions.md). The rule there
is: an issue whose body starts with `<!-- espec:feature-definition v1 -->` gets a tech proposal pull
request first, never an implementation. The coding agent does not load prompt files, so the same file
tells it to open and follow `.github/prompts/espec-tech-proposal.prompt.md` for such issues and
`.github/prompts/espec-implementation.prompt.md` once a change is approved. The file is yours after
init and `update` never touches it, so a repository initialised with an older toolkit adds those lines
by hand.

Other agents that pick up work on their own, such as Codex in the cloud, Cursor's background agents or
Claude Code in GitHub Actions, read the root `AGENTS.md` or `CLAUDE.md`. Its espec block sends them to
`espec/AGENTS.md`; to hold them to the same rule for marked issues, copy that rule into the root
`AGENTS.md`, outside the block.

## Step 9: DiffCompass (optional)

[DiffCompass](https://mindera.github.io/diffcompass/) gives reviewers a guided tour of the diff.
Install it from a named release, reading the installer before it runs rather than piping it into a
shell. Pinned with `--version`, the installer downloads that release only and checks it against the
release's `checksums.txt`:

```bash
tag=v2.8.1   # the release you install: https://github.com/Mindera/diffcompass/releases
f=$(mktemp) && curl -fsSL -o "$f" "https://github.com/Mindera/diffcompass/releases/download/$tag/install.sh"
less "$f"    # read it
bash "$f" --version "$tag"
```

On Windows, download `install.ps1` from the same release, read it, and run it with
`powershell -NoProfile -ExecutionPolicy Bypass -File <file> -Version <tag>`. Check with
`diffcompass doctor`, and keep `review.tool: diffcompass`.
A reviewer who does not have it yet is offered the same install by `/espec-review`.
[`.diffcompass.json`](../../template/.diffcompass.json) already tells its agent to read the change
folder first and to flag drift from the tech proposal. Add project rules under
`analysis.instructions`. Without DiffCompass, set `review.tool: none` and follow
[the code review guide](07-code-review.md) by hand.

## Step 10: mobile security validation (optional)

On a mobile app, the implementation step runs
[AI Mobile Security Assessment](https://github.com/Mindera/AI-Mobile-Security-Assessment) before it
writes the pull request description, and fixes the findings the change caused. The tool's repository
is private: ask for access for each developer who runs implementation. Check with
`gh repo view Mindera/AI-Mobile-Security-Assessment`. The run also needs Python 3.11,
[`gitleaks`](https://github.com/gitleaks/gitleaks), [`osv-scanner`](https://github.com/google/osv-scanner)
and LibreOffice on the developer's machine; the command asks before installing anything. Without
access the step is skipped and the pull request says so. The report it saves, `security-report.md`,
maps the app's weaknesses, so keep `security.tool: mobile-security-assessment` only in a repository
private to the team, and `none` elsewhere.

On any repository, mobile or not, list the security checks the project already trusts under
`security.commands` in `config.yaml`. The implementation step runs them before the pull request
description, fixes the findings the change caused as `S.n` tasks, and reports the rest. A command that
is not installed is recorded as skipped, never as passed.

## Step 11: tell product

Send the product and design leads to [the product setup guide](setup-product.md). Their agents and
your repository share one format; neither side needs the other's tool. Four settings are kept in both
places by hand, because their agents cannot read `config.yaml`. One in Rovo and in M365 Copilot: when
`analytics.follow_up` is `enabled` here, their Feature Definition agent says
`Analytics follow-up: ON`. Three more in Rovo, in the last lines of its instructions: when
`tickets.move` is `disabled` here, it says `Ticket status: OFF`, and the names under
`tickets.columns.feature-definition` and the project in `analytics.project` are written there.

## Azure DevOps

**Azure Boards as the ticket system.** Set `tickets.system: azure-devops` and fill
`tickets.azure_devops`. Work items behave like Jira issues: the description starts at `# Feature:` or
`# Bug:`, with no marker. Templates and the state mapping are in
[product-ai/ticket-templates/azure-boards.md](../../product-ai/ticket-templates/azure-boards.md).
Copilot reaches work items through an Azure DevOps MCP server or the `az boards` command line when
your organisation allows one; otherwise paste the description. Write the ticket as `AB#<id>`.

**Code in Azure Repos.** The prompt files stay in `.github/prompts/`: GitHub Copilot reads them from
the repository whatever hosts it. The pull request templates move to `.azuredevops/`. The validate
workflow is a GitHub Actions file, so run the same two commands, `espec validate` and
`espec pr-check`, in Azure Pipelines as a build validation policy on the default branch. The
pipeline, and the ones for GitLab and Bitbucket, are in [Code on GitLab, Bitbucket or Azure Repos](other-code-hosts.md).

## AI use

Fill the **AI use** section of `espec/project.md`: the assistants your organisation approved and the
accounts to use, the data that must never be given to one, and who to ask before using a new tool.
Then list the assistants allowed on this repository under `ai.allowed` in `config.yaml` ([step 3](#step-3-fill-in-configyaml)),
or leave it empty to allow any approved one. Each command checks the list before it reads a ticket,
and the espec block in the root `AGENTS.md`, `CLAUDE.md` and `GEMINI.md` asks the same of an
assistant working outside a command. It is a rule the assistants follow, not a security control: the
organisation's own policies decide what can run.
The rules every command follows are in
[AGENTS.md, Working with AI](../../template/espec/AGENTS.md#working-with-ai): a person answers for
every artifact and gives every approval, nothing sensitive goes into a prompt, a ticket, a spec or a
test, and a claim an assistant makes is checked before it is relied on.

## Updating later

New toolkit releases change the prompts, the rules (`AGENTS.md` and `rules/`), the templates and the CLI. Every version
is tagged `vX.Y.Z` and described in the [changelog](../../CHANGELOG.md); entries marked **Action**
need something done in your repository. Check which version you run, then move to a tagged one:

```bash
espec/bin/espec version
```

```bash
git -C ~/espec fetch --tags && git -C ~/espec checkout v1.0.58
```

```bash
~/espec/bin/espec update /path/to/your/repo
```

`update` refreshes the managed files only, reports each one as created, updated or unchanged, and
prints the version it moves from and to, which `espec/.toolkit-version` records. It also refreshes the
espec block in the root `AGENTS.md`, `CLAUDE.md` and `GEMINI.md`, creating a file that is missing and
changing nothing outside the block. It never touches `copilot-instructions.md`, `CODEOWNERS`,
`project.md`, `config.yaml`, `specs/` or `changes/`. Commit
the result as its own pull request, with the version in the title, so the team can see which prompts
changed. Pin a tag rather than following `main`, so every repository you support runs a version you
can name.

Customisations do not go into `AGENTS.md`, `rules/` or the prompt files, because `update` overwrites them. They
go into `config.yaml` (rules and context), `project.md`, `copilot-instructions.md`, and the root
`AGENTS.md`, `CLAUDE.md` and `GEMINI.md` outside the espec block. A team that
does change a toolkit file must mark it as modified, as the [licence](../../LICENSE.md) requires, and
re-apply the change after every update.

A file the toolkit renamed or dropped stays in your repository. `update` reports each one as
`orphaned` and never deletes it: remove it yourself, unless it is a prompt or a template your team
added.

`update` also never brings new lines into the files that are yours after init. It reports as
`differs` each issue and pull request template under `.github/` that is no longer the toolkit's.
After an update, compare `config.yaml`, `copilot-instructions.md` and those templates with the same
files in `~/espec/template/` and copy in what is new by hand; the changelog's **Action** entries say
when.

## Rolling it out to a team

1. Pilot with one change and one developer who has read [the guides](README.md). Pick a feature that
   is real but not urgent.
2. Walk the team through the worked example in [examples/](../../examples/README.md) in one session:
   the feature definition, the tech proposal, the inspection reports, the pull request description.
3. Make `/espec-inspect-feature-definition` the first thing a developer runs on any ticket. It costs
   a minute and sets the expectation on both sides.
4. Name who approves tech proposals and who confirms archive-clean verdicts. Put it in `project.md`
   and in CODEOWNERS ([step 5](#step-5-protect-approval-and-the-main-specs)).
5. Keep `project.md` alive. Every "the AI did not know that X" is a line for the traps section.

## Verify the setup

```bash
espec/bin/espec doctor
```

```bash
espec/bin/espec validate
```

- `doctor` reports every file espec needs as present, and warns about what is still to fill in:
  `project.md`, `config.yaml`, a CODEOWNERS file whose espec owners are real teams rather than
  placeholders, and any error GitHub reports in it.

- Prints "Main specs: none yet" (or your specs) and `0 failures`.
- `/espec-` shows eleven commands in Copilot Chat in agent mode, and in Claude Code or Copilot CLI.
- The root `AGENTS.md`, `CLAUDE.md` and `GEMINI.md` each hold the espec block.
- The `espec validate` workflow ran on the init pull request and its check,
  `Validate espec changes and specs`, passed.
- `espec/project.md` has no placeholder text left and the Tests line names a command that works.
- `espec/bin/espec version` prints the toolkit version you installed.
- CODEOWNERS covers `tech-proposal.md` and `espec/specs/`, and the default branch requires code owner
  review.

## Common problems

| Symptom | Cause | Fix |
|---|---|---|
| `init and update run from the toolkit checkout` | You ran `espec/bin/espec init` from inside a project | Run `~/espec/bin/espec init <dir>` from the toolkit clone |
| `/espec-` shows nothing | Prompt files disabled, wrong location, or the IDE was not restarted | Enable prompt files, confirm `.github/prompts/` exists on the branch, restart |
| `/espec-` shows nothing in GitHub Copilot CLI | Copilot CLI does not load prompt files, and the wrappers in `.claude/commands/` are missing (a project set up before v1.0.22) | Run `espec update` from the toolkit and commit `.claude/commands/` |
| Every reply ends with `Usage: not available to the agent` | The assistant's host does not expose a usable usage figure | Check usage in the assistant's settings, or set `usage.report` in `espec/config.yaml` to `when-available` or `none` |
| A command says the project does not allow this assistant, and stops | `ai.allowed` in `espec/config.yaml` lists other assistants | Use one the list names, or ask whoever owns the project's AI rules to add this one |
| A command only talks and never edits a file | Ask mode | Switch Copilot Chat to Agent mode |
| Codex, Cursor or Gemini CLI ignores the espec rules outside a command | No espec block in the root `AGENTS.md` or `GEMINI.md` (a project set up before v1.0.50) | Run `espec update` from the toolkit and commit the three root files |
| `update` says `skipped` for `AGENTS.md`, `CLAUDE.md` or `GEMINI.md` | The file has `<!-- espec:start` without `<!-- espec:end` | Put the end marker back, or delete the start marker so the block is appended again |
| `espec validate` fails on a fresh change | Template placeholders are still in `feature.md` | Expected. Fill the definition in, or keep the draft on a branch |
| `doctor` warns that a CODEOWNERS owner is a placeholder, or that GitHub finds an unknown owner | The sample lines went in with `@your-org/...` or a `TODO` team, or the team has no write access | Name real teams or users with write access. GitHub requests no review from an unknown owner, so the Approved line is not binding until then |
| The coding agent implemented an issue directly | `copilot-instructions.md` was replaced, or the issue body lacks the marker | Restore the rule; use the issue template so the marker is the first line |
| A command ends with `Ticket: move BILL-142 to ...` and the ticket did not move | Moves are off, no tool reaches the ticket, or the ticket offers no transition to that column | Check `tickets.move` and the connection (step 7). When the board calls the column something else, write its name under `tickets.columns`. When the workflow has no such transition, add it or move the ticket by hand |
| A command moved a ticket nobody wanted moved | Moves are on (`tickets.move: enabled`) | Set `tickets.move: disabled`. To skip one column only, give it an empty name under `tickets.columns` |
| An MCP server does not start, or its tools never appear | Organisation policy blocks MCP servers, or the folder is not trusted | Ask an admin to allow the server; trust the workspace folder; restart the IDE |
| The design step reads the whole Figma file or the wrong screen | The Figma link has no `node-id` | Ask the designer for a link to the frame (right click, Copy link to selection) |
| Figma calls fail or are rate limited | No Dev Mode seat, or a large page read in one call | Get a seat with Dev Mode, or use the desktop server; read one frame at a time |
| A command cites old code in a spec hub | `repos/<name>` is stale | Run `espec/bin/espec repos` |
| A search from the hub root finds no code | `repos/` is gitignored, so search tools skip it | Search with an explicit `repos/<name>/` path |
| `update` reports every file as updated right after `init` | Line endings changed on checkout (Windows) | Add `* text=auto eol=lf` for `espec/**` and `.github/prompts/**` in `.gitattributes` |
