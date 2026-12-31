# Changelog

Every version of the toolkit, newest first. Each pull request adds its entry under the version it
bumps to (see [AGENTS.md](AGENTS.md)). When a version is merged to `main`, the release workflow tags it
`vX.Y.Z` and publishes this section as the release notes.

To move a project to a version, check it out in the toolkit clone and run `espec update`:

```bash
git -C ~/espec fetch --tags && git -C ~/espec checkout v1.0.59
~/espec/bin/espec update /path/to/your/repo
```

Entries marked **Action** need something done in projects that update.

## v1.0.59 (2026-12-30)

Three findings left open by the review of v1.0.56 and v1.0.58. Bash and PowerShell.

- **`espec doctor` no longer waits on GitHub without end.** Its check of the CODEOWNERS file of the
  default branch made two calls with the GitHub CLI and waited for each as long as the network let
  it, which off a VPN or behind a firewall stalled the command. It now makes one call, stops
  waiting after 10 seconds, says that GitHub did not answer and goes on. `ESPEC_GH_TIMEOUT` sets
  another number of seconds.
- **`espec doctor` accepts an owner of every file.** A CODEOWNERS file whose only entry was
  `* @acme/tech-leads` was reported as naming no owner for espec paths, though GitHub requests that
  team's review on every file. An entry whose pattern covers every file (`*`, `**`, `/**`, `**/*`,
  `/**/*`) now counts, and a placeholder owner on it is reported like any other. `/*` owns the files
  of the root only, so it does not count.
- **In a spec hub, `espec validate` reads a code block as text.** A `### Repo:` heading quoted inside
  a code block of the tech proposal counted as a repository the change touches, and a `## ` heading
  inside one ended the section, so a proposal that showed an example could fail for a repository it
  never names or for a sub-section that is there. Both are now text, as in the delta specs.

**Action:** run `espec update`.

## v1.0.58 (2026-12-30)

- **A spec hub can give each repository a short label.** A repository's name doubled as its name in
  task groups (`[some-long-repo-name]`), in tech proposal sub-sections
  (`### Repo: some-long-repo-name`) and in scenario names, while teams think in platforms such as
  iOS, Android or shared. An entry under `repos:` in `config.yaml` can now have an optional `label:`
  (`label: ios`), which those use instead; the `name` stays the folder under `repos/`.
  **Action:** run `espec update`. To use labels, add them under `repos:` and rename the `[<name>]`
  prefixes and `### Repo:` headings of active changes to match.
- **`espec validate` checks the spec hub conventions.** With `repos:` in `config.yaml`, from the tech
  proposal on, it fails a task group other than QA verification and Security that does not start with
  the `[<repository>]` of a repository under `repos:` (its label, or its name without one), and a
  Context, Approach, Architecture (full form) or Test strategy section without a
  `### Repo: <repository>` sub-section for each repository the change touches. Task groups out of the
  order of `repos:`, which now lists the repositories others consume first, are a warning, and two
  repositories with the same label or name fail. Changes in the archive and projects without `repos:`
  are checked as before. Bash and PowerShell.
  **Action:** in a spec hub, run `espec update`, list `repos:` with the repositories others consume
  first, and run `espec/bin/espec validate`: an active change whose task groups or proposal sections
  do not name their repositories now fails until they do.
- **`espec validate` reads a long Forced technical notes review to the end.** v1.0.54 made the bash
  CLI read long sections whole, and left two readers that stop at the row they need: the verdict of
  an `FT-n` in the Forced technical notes review, and the renames of a delta. Under `pipefail`, a
  review table too long for one write stopped `espec validate` halfway with no message. Both now
  take their text without a pipe. The PowerShell CLI was not affected.
  **Action:** run `espec update`.
- **A label is read from a list in flow style too.** `repos: [{name: a, url: b, label: ios}]` gives
  the same label as the block form. Bash and PowerShell, with two spec hub steps in `parity.sh`.

## v1.0.57 (2026-12-30)

- **In a spec hub, the feature definition reads the code the feature changes.**
  `/espec:feature-definition` read this repository's own code and the `related_repos:` only. A spec
  hub has no code of its own, and a repository cannot be listed under both `repos:` and
  `related_repos:`, so in a hub the definition never read the code the feature changes; listing the
  code repositories under `related_repos:` instead made them read-only, against the hub rules. In a
  hub it now reads the repositories under `repos:` the same way, under the same product boundary.
  `/espec:assess` and `/espec:tech-proposal` now say that a hub's code is under `repos/<name>`, and
  the assessment no longer counts those repositories as dependencies outside the change.
  **Action:** run `espec update`. A hub that also listed its code repositories under `related_repos:`
  removes them from there.
- **In a spec hub, the review sees what the implementation did.** `tasks.md` was checked off and
  `pull-request.md` written in the implementer's local hub checkout, usually pushed only with the
  archive, so `/espec:review` reported unchecked tasks and a missing `pull-request.md` on every code
  pull request. The implementation now does both on a hub branch named after the ticket key, the hub
  change branch, and pushes it when a repository's task groups are done, before asking for review.
  The review reads the change folder from that branch when it is ahead of the default branch, and
  takes the repository's block of `pull-request.md` from the code pull request's description when the
  hub has none yet. The archive runs on the same branch.
  **Action:** run `espec update`.
- **Links from code pull requests survive the archive.** A code pull request linked the hub change
  folder on the default branch, a link that breaks once `/espec:archive` moves the folder to
  `espec/changes/archive/`. It now links the spec pull request and the change folder at a fixed
  commit. The implementation, the review check, the pull request template and the DiffCompass
  instructions for code repositories (`code-repo.diffcompass.json`) say so.
  **Action:** run `espec update`, then copy `espec/templates/code-repo.diffcompass.json` again to
  `.diffcompass.json` in each code repository.
- **`espec repos` brings submodules and Git LFS files.** It cloned and fast-forwarded with plain git,
  so a code repository that uses submodules or Git LFS was incomplete: builds failed and large files
  stayed pointer files. After a clone or a fast-forward it now runs
  `git submodule update --init --recursive` when the repository has a `.gitmodules`, and
  `git lfs pull` when its `.gitattributes` use LFS, warning when git-lfs is not installed. Bash and
  PowerShell.
  **Action:** run `espec update`, then `espec/bin/espec repos`.

## v1.0.56 (2026-12-30)

- **`/espec:review` installs DiffCompass from a release it names.** v1.0.54 stopped piping the
  installer into a shell and added `review.version`, but with no version pinned it still downloaded
  whatever `latest` pointed at when it ran. The command now names a release tag first
  (`review.version`, or the tag of the latest release), downloads that release's `install.sh`
  (`install.ps1` on Windows) to a temporary file and says where it is, so the reviewer can read it
  before anything runs. Only on a yes does it run that file with `--version <tag>` (`-Version <tag>`
  on Windows), which installs that release only and checks it against the release's `checksums.txt`.
  The PATH and `diffcompass doctor` follow-ups are unchanged. The engineering setup shows the same
  install by hand, and the guides that sent people to the one-line install of the DiffCompass README
  now point to it.
  **Action:** run `espec update`.
- **`espec doctor` catches a CODEOWNERS file that requests no review.** Doctor passed any CODEOWNERS
  file that mentioned espec, even when every owner was a placeholder such as
  `@org/TODO-spec-maintainers`. GitHub reports such an owner as unknown and requests no code owner
  review, so the Approved line of a tech proposal is not binding. Doctor now warns on each placeholder
  owner (`TODO`, `TBD`, `FIXME`, `<...>`, `your-org`) and on an espec path with no owner, and passes
  only when every espec entry names real owners. When the GitHub CLI is installed and signed in and
  `origin` is a GitHub repository, it also reports each error GitHub finds in the CODEOWNERS file of
  the default branch (`gh api repos/{owner}/{repo}/codeowners/errors`), such as an unknown owner or a
  team without write access; offline or without `gh` it skips that part quietly. With several
  CODEOWNERS files it now reads the one GitHub uses: `.github/`, then the root, then `docs/`. Bash and
  PowerShell.
  **Action:** run `espec update`, then `espec/bin/espec doctor`, and replace any owner it names with a
  real team or user that has write access.
- **The eval fixture asks for a patched `i18next`.** The sample project the prompt evaluations run
  on (`scripts/evals/fixtures/ledgerly/web/package.json`) asked for `i18next` 23, which GitHub
  reports as vulnerable (GHSA-6jcc-5g8w-32mx, fixed in 26.3.4). It now asks for `^26.3.4`, and for
  the `react-i18next` 17 that goes with it. Nothing a project gets from `espec init` or
  `espec update` changes.

## v1.0.55 (2026-12-30)

Seven fixes to the CLI, in bash and PowerShell, that were left out of v1.0.54. They change how the
CLI reads and writes `.espec.yaml` and `config.yaml`, and no document. Two of them can stop a
command that ran before: `espec update` refuses to discard an edit, and `espec validate` now checks
a `depends_on` list it used to skip.

- **`espec update` keeps an edit that is not committed.** It used to replace every managed file,
  so a local edit to `espec/AGENTS.md` or a prompt that was never committed was gone for good. It
  now stops before it writes anything and names the files. An edit that is committed is replaced as
  before, because it is in the history. The check runs in a git repository that has a commit.
  **Action:** when `update` stops, commit or discard the files it names, or run
  `espec update --force` to replace them.
- **Commands run from a subfolder.** Every command but `init` and `update` now finds the project
  the current folder is in: the nearest folder above it that holds `espec/config.yaml`. Before,
  `espec validate` run in `src/` answered that `.` is not a espec project.
- **`espec new` writes a title YAML reads back whole.** `--title 'Fix #12: export "CSV"'` was
  written as it was typed, so every command read the title as `Fix`. A title, ticket or
  `--declared-by` name that holds ` #`, `: `, or starts with a quote or a bracket is now written in
  quotes. Every command reads a quoted value whole (`"..."` with `\"`, `'...'` with `''`), and a
  comment after it is a comment.
- **`depends_on` written as a list is read.** With one change per line under the key, the list was
  skipped without a word: `espec validate` checked no dependency and `espec list` showed none. Both
  forms are read now. The templates keep the one-line form. A name in such a list that is no change
  now fails `espec validate`, as it does on one line.
- **`espec validate` tells HTML and code from a placeholder.** `<kbd>`, `<br>`, `<details>` and the
  other HTML tags Markdown is written with, inline code and code blocks in `feature.md` are no
  longer reported as a `<placeholder>` the template left. `tech-proposal.md` already skipped code,
  and now skips the tags too.
- **`repos` and `related_repos` in flow style are read.** `- {name: api, url: ..., branch: main}`,
  or the whole list on one line, answered that no repository is listed.
- **A `config.yaml` that starts with a byte order mark keeps its first key.** Some Windows editors
  save one. The bash CLI then missed the first key of the file, so `ai.allowed` read as empty. The
  PowerShell CLI already read it.

## v1.0.54 (2026-12-30)

The fixes and changes that came out of an end-to-end review of the toolkit. Nothing here changes a
change folder that already exists, and the new conventions warn, they do not fail. One fix can fail
a delta that passed before: `espec validate` now reads a code block as text and refuses a delta that
applies nothing (see Fixed).

- **The rules are on a budget.** `espec/AGENTS.md` was 129 KB, which every command read in full
  before it did anything. It is now 29 KB: what every command needs, plus an index. The rest moved,
  word for word, into 21 topic files under `espec/rules/` (feature definition, tech proposal, specs,
  lanes, ticket status, archive and so on), and each prompt names the ones it reads. The largest
  command now loads about half of what it did. `espec doctor` checks that every file the index names
  is there.
  **Action:** run `espec update`: it creates `espec/rules/`, replaces `espec/AGENTS.md` and updates
  the espec block in the root `AGENTS.md`, `CLAUDE.md` and `GEMINI.md`, which now sends an assistant
  to the index. Add `/espec/rules/` to CODEOWNERS next to `/espec/AGENTS.md`. A link of your own to
  a section of `espec/AGENTS.md` may need the file the index now gives. One such line is in
  `.github/copilot-instructions.md`, which is yours: the coverage report is now defined in
  `espec/rules/coverage.md`.
- **The CLI does the mechanical work.** Four new commands, in bash and PowerShell, so a script does
  what an assistant used to do by reading:
  - `espec sync <change> [--dry-run]` applies the delta specs to the main specs at the archive. It
    checks every conflict first, writes nothing when there is one, leaves every line the delta does
    not touch as it was, and records `synced` in `.espec.yaml`. `/espec:archive` shows the dry run
    as its plan and runs the sync on a yes.
  - `espec ticket-diff <change> <file> [--record]` compares a ticket description with `feature.md`,
    ignoring what a ticket system changes on the way (wrapping, list markers, table padding, escapes,
    entities, curly quotes). With a recorded hash it says which side changed. The commands that compared the
    two by eye now run it.
  - `espec health [--since DATE]` prints the Process health table of the archive-clean report.
  - `espec pr-check --base <ref> [--body-file <file>]` runs the pull request checks in any CI system:
    main specs change only through an archive, an archive-clean or a baseline, and code travels with
    a change. The validate workflow now calls it.
  `/espec:tech-proposal` and `/espec:implementation` end by running `espec validate` on what they
  wrote.
  **Action:** `espec update` replaces `.github/workflows/espec-validate.yml` with the one that calls
  `pr-check`. A pipeline of your own on another host can run the same two lines: see
  [Code on GitLab, Bitbucket or Azure Repos](docs/guides/other-code-hosts.md), which is new.
- **Fixed.**
  - `espec update` deleted a project's own text in the root `AGENTS.md`, `CLAUDE.md` or `GEMINI.md`
    when an `espec:end` marker sat above `espec:start`. It now skips such a file and says to fix the
    markers.
  - `lanes.untracked_changes: require` stayed `warn` when the value was quoted, capitalised or
    indented differently. The value is now read like every other setting, and `doctor` prints it.
  - `espec init` on a project that was already set up recorded the new toolkit version without
    updating anything. It now adds what is missing, keeps the recorded version and says to run
    `update`.
  - The "specs change only through archive" check passed when a file was moved with `git mv` or added
    by hand under `changes/archive/`. It now wants a change that was archived, a reverted archive,
    a baseline or a clean-up report.
  - A `config.yaml` saved with Windows line endings lost keys. Both CLIs now read it either way, and
    `espec/.gitattributes` keeps the bash CLI on LF so it runs after a Windows checkout.
  - `espec validate` reported ids as missing from the Traceability table of a large tech proposal
    (above about 64 KB).
  - `espec validate` and `espec stamp` cut a requirement short at a line starting with `#` inside a
    code block, and reported a requirement whose name holds a backslash or a `|` as missing from
    the main spec. A code block is now text, and a name is matched as written. `validate` also
    fails on a delta that applies nothing: a requirement under no ADDED, MODIFIED or REMOVED
    section, or a RENAMED section with no `- FROM:` and `- TO:` pair.
  - `espec metrics csv-export` could print another archived change whose name ended the same way. It
    now matches the whole name.
  - `espec update` never managed the GitHub issue and pull request templates, though v1.0.53 said to
    run it for them. It now reports one that differs from the toolkit's and still never writes it.
  - The release workflow could tag a commit that was not on `main` when started by hand from a
    branch. It now runs on `main` only and runs the checks on the commit it tags.
  **Action:** if you want the new text of `.github/ISSUE_TEMPLATE/feature-definition.md` or
  `.github/PULL_REQUEST_TEMPLATE/espec-spec-change.md`, copy it by hand: `update` names the ones
  that differ. When `validate` now says that a MODIFIED or REMOVED requirement holding a code block
  changed in the main spec, its stamp was taken from the text cut short: check the delta against
  the main spec and run `espec stamp <change-name> --rebase`.
- **Ticket moves start off.** A new project's `config.yaml` says `tickets.move: disabled`: the
  commands print each move and a person makes it, until the team has put its column names under
  `tickets.columns` and sets `enabled`. A `config.yaml` you already have is not touched, and one
  with no `move:` line keeps its moves on, so nothing changes for an existing project.
- **Who approved, who verified, and when.** The status line of a tech proposal reads
  `**Status:** Approved by <name>, YYYY-MM-DD`, a checked `Q.n` line ends with
  `(verified by <name>, YYYY-MM-DD, <environment>)`, and the acceptance request shows who verified
  each one. The assistant leaves `Q.n` lines for QA unless the person running it is QA or asks.
  `.espec.yaml` gains the dates `defined`, `proposed`, `approved` and `implemented`, written by the
  step that reaches them, and `espec health` reports the median days to each.
  **Action:** none for what is already archived. On an active change, `espec validate` warns on an
  Approved line with no name and on a checked `Q.n` line with no verifier: add them when you next
  touch the file.
- **Tools that run on a developer's machine are pinned and never piped into a shell.** New keys in
  `config.yaml`: `review.version` (the DiffCompass release `/espec:review` installs) and
  `security.ref` (the tag or commit of the security assessment tool). The install script is saved to
  a file and run from it after a yes. The security step checks that the repository is a mobile app
  before it asks for access to the tool, records the commit it ran, and follows that repository's
  instructions only to run the assessment.
  **Action:** optional. `update` never writes `config.yaml`: add `version: ""` under `review:` and
  `ref: ""` under `security:` and fill them once the team trusts a release.
- **Archive asks first whether the change shipped**, so a cancelled or reverted change is recorded as
  that before anything is synced.
- **Stricter and clearer product rules.** A definition is ready only when every step of every use
  case has its answer for slow, failing, interrupted and repeated. An Epic is never a change: the
  four commands that can be handed one say so and stop. The thirty places where the docs, the
  examples, the product agents, the ticket templates and the site disagreed with the rules now agree
  with them. New in the product pack: an [epic ticket template](product-ai/ticket-templates/epic.md)
  and an M365 Copilot knowledge file for the review,
  [`espec-review.md`](product-ai/m365-copilot/knowledge/espec-review.md). On GitHub Issues and Azure
  Boards the label or tag of a status is now the status name itself.
  **Action:** product admins paste the Instructions of the Rovo and M365 Copilot agents again and, in
  M365 Copilot, upload `espec-review.md`. Teams using the prompts as a Gem, custom GPT or Claude
  Project paste them again. Jira and Azure Boards admins who saved a description template save it
  again, and may add the epic one. Rename labels or tags such as `ready-for-tech-proposal` to the
  status name, `Ready for tech proposal`.
- **For contributors to the toolkit.** `check-docs.py` now also checks the size of the rules and of
  what each prompt loads, that every section a prompt cites exists in a file it reads, heading
  anchors in links, the files `README.md` and the site point at, that both CLIs and
  `docs/commands.md` list the same commands, and the sizes the product pack states.
  `check-version.py` also checks every `checkout vX.Y.Z` line and the date of the changelog entry.
  [`scripts/ci/parity.sh`](scripts/ci/parity.sh) runs both CLIs through the same steps and compares
  output, exit code and files, as a new CI job. [`scripts/evals/`](scripts/evals/README.md) runs a
  prompt on a real assistant in a throwaway project and checks what it wrote, on demand.

## v1.0.53 (2026-12-21)

- **Every Epic and ticket opens with a Human aimed summary.** Feature definitions, bug reports and
  epics now start, right under the title, with `## Human aimed summary`: two or three plain lines that
  tell anyone passing by what we are building, for whom and why it matters, with no ids, jargon or
  how. The assistant writes it last, from the sections below. It is a new item of every readiness
  check (feature, bug, epic, small lane) and of the inspection report. Added to the `feature.md`,
  `small.md` and `bug.md` templates, the GitHub issue templates, the Jira and GitHub ticket templates,
  the Rovo and M365 Copilot agents, the M365 epic knowledge file, the copy-paste and review prompts,
  `/espec:feature-definition`, `/espec:inspect-feature-definition`, the docs and the examples.
  `espec validate` does not require it, so existing changes stay valid.
  **Action:** run `espec update`. It does not touch the GitHub issue templates, which a project owns:
  copy the new heading into `.github/ISSUE_TEMPLATE/feature-definition.md` and `bug-report.md` by
  hand (corrected in v1.0.54, which also makes `update` say when they differ). Product admins paste the new Instructions into the Rovo and M365
  Copilot Feature Definition agents and, in M365 Copilot, upload the new
  [`espec-epics.md`](product-ai/m365-copilot/knowledge/espec-epics.md). Jira admins who saved a
  description template add the new heading. Teams using the prompts as a Gem, custom GPT or Claude
  Project paste them again.

## v1.0.52 (2026-12-21)

- **Copilot usage reporting:** when the host exposes session usage history, report a clearly labelled
  partial input and output token measurement from comparable command-boundary snapshots. Keep the
  existing fallback when snapshots are unavailable and the existing instructions for other assistants.
  **Action:** run `espec update` to receive the updated usage instructions.

## v1.0.51 (2026-12-21)

- **Product work starts with "an Epic or a ticket?"** The Feature Definition agents (Rovo, M365
  Copilot), the copy-paste prompt and `/espec:feature-definition` now ask first whether you are
  writing an Epic or a ticket. A ticket (one feature or one bug) runs as before. An Epic is
  interviewed at the level of the whole outcome, with no edge cases, acceptance criteria or UI design,
  passes its own readiness check to **Ready for breakdown**, and is then broken into tickets: the
  assistant proposes slices a user can see or use that cover every epic use case, product confirms the
  list, and each ticket is defined in turn as a feature definition of its own that shares the epic's
  flag. An epic is never a change and never gets a tech proposal. The format and rules are the new
  **Epics** section of `espec/AGENTS.md`; the M365 Copilot agent reads them from a new knowledge
  file, `espec-epics.md`, since its instructions are full. New conversation starter "Define an epic
  and break it into tickets".
  **Action:** run `espec update`. Product admins paste the new Instructions into the Rovo and M365
  Copilot Feature Definition agents, add the new starter, and in M365 Copilot upload
  [`product-ai/m365-copilot/knowledge/espec-epics.md`](product-ai/m365-copilot/knowledge/espec-epics.md).
  Teams using the prompt as a Gem, custom GPT or Claude Project paste it again.

## v1.0.50 (2026-12-21)

- **Every coding assistant finds espec on its own.** `espec init` and `espec update` now keep a short
  espec block in the root `AGENTS.md` (read by Codex, Cursor, Windsurf and GitHub Copilot's coding
  agent), `CLAUDE.md` (Claude Code) and `GEMINI.md` (Gemini CLI). It sends the assistant to
  `espec/AGENTS.md`, to the `ai.allowed` check and to the prompt files, so the espec rules hold outside
  a command too. A missing file is created; in a file that exists only the text between
  `<!-- espec:start` and `<!-- espec:end -->` changes, and without those markers the block is
  appended. The block's text is `espec/templates/agent-entry.md`. Both CLIs, with smoke tests.
  **Action:** run `espec update` and commit `AGENTS.md`, `CLAUDE.md` and `GEMINI.md`. Check the block
  sits where you want it in a file you already had.
- **Engineering setup for any assistant.** The setup guide no longer assumes GitHub Copilot: step 6
  covers running the commands in Codex, Cursor, Gemini CLI and others, step 7 ("let the assistant
  reach the ticket system") shows where Claude Code, Cursor, Gemini CLI and Codex keep their MCP
  servers, and the AI use section explains `ai.allowed`. The `project.md` AI use line points to it.
  The step guides, `docs/commands.md` and `docs/workflow.md` say "a coding assistant" where any one
  works.
- **`ai.allowed` in the README and on the website**, and a row for it in the comparison table.
- **Product pack in Gemini, ChatGPT and Claude.** `product-ai/README.md` explains how to save the
  prompts as a Gem, a custom GPT or a Claude Project, so those chats get a reusable agent like Rovo
  and M365 Copilot.

## v1.0.49 (2026-12-19)

- **Allowed AI assistants.** `espec/AGENTS.md` no longer names GitHub Copilot as the tool of every
  phase: any coding assistant runs the commands, and Codex, Cursor, Gemini CLI or another agent runs
  one when asked to follow its prompt file. A project decides which assistants it allows with the new
  `ai.allowed` list in `espec/config.yaml`: empty means any assistant the organisation approved;
  listed means only those, and a command run in any other one says so and stops before it reads or
  writes anything. `espec doctor` prints the list and warns on a name it does not know.
  **Action:** `espec update` refreshes `espec/AGENTS.md` but not `config.yaml`. To limit the
  assistants, add to `espec/config.yaml`:

  ```yaml
  ai:
    allowed: [github-copilot, claude-code]
  ```

  New projects also get one line in `.github/copilot-instructions.md` that stops GitHub Copilot when
  the list leaves it out; existing projects can copy it from the toolkit's template.

## v1.0.48 (2026-12-19)

- **DiffCompass links go to its website.** The website, the README and the docs now link DiffCompass to
  <https://mindera.github.io/diffcompass/> instead of its GitHub repository. Links that need GitHub
  stay: the release downloads and the review prompt's pointer to the DiffCompass README for install
  steps.

## v1.0.47 (2026-12-19)

- **DiffCompass website.** The website links to the DiffCompass site at
  <https://mindera.github.io/diffcompass/> from the code review demo, the Review section and the
  DiffCompass card in the ecosystem.

## v1.0.46 (2026-12-19)

- **Code review, case by case.** The website has a new Review section after "How to use it". It walks
  four illustrative pull requests (a feature, a bug fix, a refactor and an API change) through what
  `/espec:review` and DiffCompass show: the captured comparison, the briefing, a diagram, a tour stop,
  and a question that ends in a finding. The nav and the code review demo link to it.

## v1.0.45 (2026-12-19)

- **Any AI assistant.** The website, the README and the docs now say plainly that espec is not tied to
  GitHub Copilot, Rovo or Microsoft 365 Copilot. Engineering can work in Claude Code, Codex, Cursor,
  Gemini CLI or any other coding agent: Claude Code and GitHub Copilot CLI load the `/espec-` commands,
  and any other agent runs a command when asked to follow its prompt file under `.github/prompts/`.
  Product can use Gemini, ChatGPT, Claude or any other chat with the prompts in
  `product-ai/prompts/`. A new section, [Any other AI assistant](docs/roles-and-tools.md#any-other-ai-assistant),
  and a FAQ entry say how. Nothing changes for projects.

## v1.0.44 (2026-12-19)

- **Website.** The GIFs on the page keep their proportions: they were stretched to their full pixel
  height whenever the page was narrower than the GIF. Nothing changes for projects.

## v1.0.43 (2026-12-19)

- **Website.** espec has a page on GitHub Pages,
  [mindera.github.io/Enterprise-Spec-Driven-Development](https://mindera.github.io/Enterprise-Spec-Driven-Development/):
  how to install it, how to use it step by step with the README GIFs, why espec over a generic spec
  framework, and the Mindera tools it plugs into. Its source is `site/index.html`; the new `pages`
  workflow publishes it with the GIFs and the version from `VERSION` whenever they change on `main`.
  Nothing changes for projects.

## v1.0.42 (2026-12-19)

- **Edge case sweep.** Drafting a feature definition now hunts for edge cases instead of waiting for
  product to list them. The new **edge case sweep** in `espec/AGENTS.md` makes two passes: every step
  of every use case (what the user sees while it is loading or slow, when it fails, when it times out
  or never finishes, when it is interrupted, when it is repeated), then a longer list that adds first
  use, access that changes midway, something it relies on being unavailable and data changed or
  deleted meanwhile. Every `EC-n` says what the user sees and how they recover, and what the sweep
  rules out goes on a new **Checked, not applicable** line under the edge cases, each with why.
  `/espec:feature-definition` runs the sweep in the interview and again on the finished text: a step
  with no answer for loading, failure, timeout, interruption or repeat fails the readiness check.
  `/espec:inspect-feature-definition`, the Rovo agent and the product prompts run it too, and the M365
  agent reads it from a new knowledge file, `espec-edge-cases.md`, since its instructions are full.
  `scripts/ci/check-docs.py` keeps the seven copies in step. The worked inspection of BILL-142 shows
  two cases the old list missed: an export that never finishes and invoices that change while the
  file is prepared.
- **Action:** product teams re-paste the instructions of the Rovo and M365 Copilot Feature Definition
  agents, and upload
  [`product-ai/m365-copilot/knowledge/espec-edge-cases.md`](product-ai/m365-copilot/knowledge/espec-edge-cases.md)
  to the M365 agent. Projects that copied `.github/ISSUE_TEMPLATE/feature-definition.md` or the Jira
  template copy them again for the new line; `espec update` brings the prompts and `feature.md`
  template. Definitions already Ready are not re-checked; a review or inspection of one asks for the
  Checked, not applicable line.

## v1.0.41 (2026-12-18)

- **Related repositories.** `config.yaml` has a new `related_repos:` list: the other repositories the
  features defined here touch (the backend behind an app, a shared library, the other platform), each
  with a `name`, a `url`, the `branch` read and an `about` line in product words. They are read-only
  context: no command changes them. The rules are the new **Related repositories** section of
  `espec/AGENTS.md`.
- **`/espec:feature-definition` reads the code.** In GitHub Copilot it reads this repository's code
  and each related repository's, where the feature touches the product, before the interview. It
  proposes what users see and can do there today for the person to confirm or correct, proposes edge
  cases and out-of-scope items from it, and says where the definition contradicts today's behaviour.
  The product boundary holds: what it found is said in product language, and no repository, file,
  endpoint, table or library name, and nothing about how today's behaviour is built, reaches the
  definition.
- **`/espec:assess` and `/espec:tech-proposal`** read the related repositories a change depends on and
  cite their code as `repos/<name>/...`.
- **`espec repos`** (bash and PowerShell) clones and fast-forwards the related repositories under
  `repos/` too, beside a spec hub's, and fails when a name is listed twice.
- **Action:** to use it, list the repositories under `related_repos:` in `espec/config.yaml`, run
  `espec/bin/espec repos` and add `/repos/` to `.gitignore`. `espec update` does not change
  `config.yaml`: copy the `related_repos:` block from the toolkit's template.

## v1.0.40 (2026-12-18)

- **`/espec:feature-definition` asks for a source first.** Run without input, it no longer asks for a
  ticket. It asks whether a ticket, a Confluence page or another document already describes the
  feature, or whether to go straight to the questions. A ticket is imported as before. A Confluence
  page, a document, slides or meeting notes start Draft mode: the command reads the source when a
  tool can reach it (or asks for it pasted) and turns the interview into confirmations: each question
  shows what the source says, for the person to confirm or correct, and only what the source does
  not cover is asked blank. The same goes for a ticket that is not a full definition yet. A how in
  the source is guarded like any other. The Rovo and
  Microsoft 365 Copilot agents and the pasted prompt ask the same first question.

## v1.0.39 (2026-12-17)

- **Success metrics an automation can read.** The Success metrics section of a feature definition is
  now structured, so a script can check the feature after release without anyone rewording it. It
  holds the **Objective** and the **KPI** it feeds, the **ROI** (value, cost, payback), one
  `### SM-n` per number that proves the feature worked (one of them Primary), one `### GM-n` per
  guardrail, the number that must not get worse while it rolls out, and an **Experiment**: A/B test,
  staged rollout, before and after, or none with the reason. Each metric says what is counted
  (Measure), where it is read (Source), today's value (Baseline), the target or the limit as a
  comparison (`>= 60%`, `<= 1.5s`, `>= baseline - 1pt`), when to read it or the window it is watched
  in (`release + 60d`, `release to release + 30d`), what happens on a breach, and who owns it. The
  rules are the new **Measuring success** section of `espec/AGENTS.md`; the worked example BILL-142
  shows a filled one.
- **`espec metrics <change-name>`** (bash and PowerShell) prints that section as JSON, with the
  ticket, the release date and the review fields of `.espec.yaml`, for an active change or an archived
  one by its name without the date. It exits 1 and names each problem when the section cannot be
  read. This is the interface for a scheduled job that reads each Source, compares it with its target
  and posts the outcome on the ticket.
- **`espec validate`** checks the format for a feature in the standard lane: a missing key, a target
  that is not a comparison, a date it cannot read, no single Primary, no guardrail and no reason, or
  an A/B test or staged rollout with **Feature flag: Required: No** fails. Free-text metrics written
  before this version are a warning.
- **Every step follows.** The feature definition interview asks for all of it and never invents a
  number; the readiness check and `/espec:inspect-feature-definition` have a Success metrics row; the
  analytics ticket asks how to read each `SM-n` and `GM-n`; the tech proposal makes every metric
  readable on its date (a Source, a baseline read before release, experiment groups in the rollout);
  `/espec:archive` records `released` and resolves `release + <n>d` to dates in the release note;
  `/espec:archive-clean` records `metrics_outcome` one result per id (`SM-1 met (64%), GM-1 held`).
- **Product pack.** The Rovo agent, the pasted prompt, the review prompt and the Jira and GitHub
  ticket templates carry the new section. The Microsoft 365 Copilot agent's Instructions field was
  full, so the format lives in a knowledge file,
  `product-ai/m365-copilot/knowledge/espec-success-metrics.md`, and the instructions were tightened
  to stay under 8,000 characters.
- **Action:** after `espec update`, copy the new Success metrics section of
  `template/.github/ISSUE_TEMPLATE/feature-definition.md` into your repository's issue template (it is
  not managed). Paste the new instructions into your Rovo and Microsoft 365 Copilot Feature Definition
  agents, and upload `espec-success-metrics.md` as Knowledge of the Microsoft 365 Copilot one. Update
  the Jira description template if your admins saved one. Definitions already in flight keep working:
  rewrite their success metrics in the new format when you next touch them, to clear the warning.

## v1.0.38 (2026-12-10)

- **`/espec:review` offers to install DiffCompass.** When `review.tool` is `diffcompass` and the
  command is not on the machine, the review used to point to the DiffCompass README and stop. It now
  shows the install command for the machine (macOS and Linux, or Windows PowerShell), asks, and on a
  yes runs it, checks it with `diffcompass doctor` and carries on with the review. When the new
  command is not on the PATH yet, it uses `~/.local/bin/diffcompass` for that review on macOS and
  Linux, and asks for a new terminal on Windows.
- **Nothing is installed without a yes.** On a no, or in a chat that cannot run commands, the review
  leaves the command with the reviewer and points to the manual review. A `diffcompass doctor` that
  fails on an installed DiffCompass still shows its output and stops.

## v1.0.37 (2026-12-10)

- **The commands move the ticket.** Each command that changes where the work stands now moves the
  ticket to its status on the board, on its own, through the tool that reaches the ticket system
  (for Jira, the Atlassian MCP server): `/espec:feature-definition`,
  `/espec:inspect-feature-definition`, `/espec:assess`, `/espec:tech-proposal`,
  `/espec:implementation` and `/espec:archive`. The move is the last line of the reply, for example
  `Ticket: BILL-142 moved from Draft to Ready for tech proposal`. The rules are the new **Ticket
  status** section of `espec/AGENTS.md`: one move, forward or among the command's own statuses,
  never to a column the board does not have, and nothing else on the ticket changes. A description
  or a comment still goes to a ticket only on a yes, and accepting stays with the accepter.
- **`tickets.move`** in `espec/config.yaml`, `enabled` by default. With `disabled`, no command moves
  a ticket: each prints the move for a person to make, as it does when no tool reaches the ticket.
- **`tickets.board` and `tickets.columns`.** The board the flow is mapped on, and the name each
  status has on it, per command. A board with other column names keeps them. Two statuses can share
  a column, an empty name skips that move, and a key left out keeps the espec name.
- **The last two statuses say what they mean for the release.** Accepted is now **Accepted / Ready
  for release**, and Done is now **Done / Released**. The keys under `tickets.columns`
  (`archive.accepted`, `archive.done`) are the same.
- **A ticket to remove the feature flag.** When `/espec:archive` archives a change that created a
  feature flag (the definition says the flag is `new`), it creates a ticket for deleting that flag
  later, linked to the feature, and records the key in `.espec.yaml` as `flag_removal` and in the
  release note. The text is the new `espec/templates/flag-removal-ticket.md`: the flag, the tickets
  released behind it, and the condition on which it can go. A flag the tech proposal says stays for
  good gets no ticket (`flag_kept`), and neither does a change that only uses a flag another ticket
  created. The new `feature_flags` block in `espec/config.yaml` says where the ticket is created
  and holds `removal_ticket`, `enabled` by default. The rules are **Removing a feature flag** in
  `espec/AGENTS.md`.
- The tech proposal's Rollout and migration says whether a flag the change creates is removed once
  it is on for everyone or stays for good. `/espec:archive-clean` names the removal ticket when it
  records that the change went live.
- **The analytics ticket has a board and a template.** `analytics.board`, `analytics.issue_type` and
  `analytics.template` join `analytics.project`. The text of the ticket is the new
  `espec/templates/analytics-ticket.md`; a project that asks its Analytics team something else
  points `analytics.template` at a file of its own.
- The inspection and the assessment stay read-only in everything but the status: they write no
  description and no comment.
- The Rovo Feature Definition agent moves a ticket it has written to the status of the definition.
  Its instructions end with a `Ticket status: ON` line and the board's names for its three statuses.
- `espec doctor` prints whether ticket moves are on, warns on a key under `tickets.columns` that is
  not an espec status and, with the analytics follow-up on, checks that the file in
  `analytics.template` exists. It prints the `feature_flags.removal_ticket` setting and checks that
  the file in `feature_flags.template` exists. Bash and PowerShell.
- The Jira board GIF shows the command behind every move. The docs check keeps the status names and
  the keys under `tickets.columns` the same in the rules, the config template, the ticket template
  and both CLIs.
- **Action:** after `espec update` the commands move tickets. A project that wants to keep the
  moves with people adds `move: disabled` under `tickets:` in `espec/config.yaml`.
- **Action:** a board whose columns are not named as espec names them adds `board:` and `columns:`
  under `tickets:`, from [template/espec/config.yaml](template/espec/config.yaml), and writes its
  own names. Until then a command that finds no column of the espec name says so and moves nothing.
- **Action (Jira):** the workflow needs a transition for every move: see **Workflow in Jira** in
  [the Jira template](product-ai/ticket-templates/jira-feature-definition.md). The MCP server must
  offer the tools that list and make transitions, and developers need the permission to transition
  issues.
- **Action (Rovo):** paste the Feature Definition agent's instructions again, give the agent the
  action that transitions a work item, and write the board's names in its last lines. Write
  `Ticket status: OFF` when the project turned the moves off.
- **Action:** with the analytics follow-up on, add `board:`, `issue_type:` and `template:` under
  `analytics:`, from the same file.
- **Action:** rename the last two columns of the board to Accepted / Ready for release and Done /
  Released, or keep your names and write them under `tickets.columns.archive`.
- **Action:** after `espec update`, archiving a change that created a feature flag creates a
  removal ticket. Add the `feature_flags:` block from the same file to say where, or to set
  `removal_ticket: disabled`.

## v1.0.36 (2026-12-10)

Three things are now settled before a feature definition leaves phase 1.

- **Feature flag.** Every feature definition says whether a feature flag is required, which flag, and
  what else is released behind it (`## Feature flag`). The readiness check
  (`/espec:inspect-feature-definition`) verifies the answer, `/espec:assess` checks it against the
  code and the other changes, and Rollout and migration in the tech proposal starts from it.
- **Prototype.** A feature with screens and no designs gets a prototype in phase 1: one page that
  opens in a browser, written by `/espec:feature-definition` or printed by the UI Design agent. The
  product owner validates it with someone who will use the feature, and UI design records who. A
  definition whose prototype nobody validated is not Ready for tech proposal.
- **Analytics follow-up.** New setting `analytics.follow_up` in `espec/config.yaml`, `disabled` by
  default. When `enabled`, phase 1 writes a ticket for the Analytics team, the definition reads
  **Waiting for analytics**, and the readiness check does not return Ready until its `## Analytics`
  section says Complete. One ticket can say otherwise: `Not needed` or `In parallel`, with who decided
  and why. New [prompt](product-ai/prompts/analytics-follow-up.prompt.md) and
  [ticket template](product-ai/ticket-templates/analytics-follow-up.md).
- `espec validate`, in bash and PowerShell, warns when a standard feature does not answer the feature
  flag question, and fails a change that left draft while its Analytics section still says Requested.
  `espec doctor` prints the `analytics.follow_up` setting.
- The readiness checklist has two more rows (Feature flag, Analytics) and a reworded UI design row.
  The technical assessment report has a `## Feature flag` section.
- The workflow GIF in the README shows the three additions, with a frame for the analytics follow-up.
  A second GIF, [assets/espec-jira-board.gif](assets/espec-jira-board.gif), shows the same steps as a
  Jira board with one column per status. It is generated by `scripts/assets/jira-board-gif.py`.
- `espec/project.md` has a **Feature flags** section: where flags live and who turns one on.
- The docs check now fails when the instructions of a Microsoft 365 Copilot agent pass the 8,000
  characters its field takes, and when a copy of the readiness check loses the new rows.

**Action** after `espec update`:

- To turn the analytics follow-up on, add the `analytics:` block from
  [template/espec/config.yaml](template/espec/config.yaml) to `espec/config.yaml`
  (`espec update` does not touch that file), and change `Analytics follow-up: OFF` to `ON` in the
  Feature Definition agent instructions.
- Paste the new instructions into the Feature Definition and UI Design agents in Rovo or M365 Copilot.
- Add the `## Feature flag` section to `.github/ISSUE_TEMPLATE/feature-definition.md` and to the Jira
  or Azure Boards description template.
- Standard features already in flight get a warning from `espec validate` until their definition
  answers the feature flag question. Nothing fails.
- With the analytics follow-up on, add the status **Waiting for analytics** to the Jira workflow
  (a label or a tag in GitHub Issues and Azure Boards), between Draft and Ready for tech proposal.
- Optional: add a **Feature flags** section to `espec/project.md`, from
  [template/espec/project.md](template/espec/project.md). `/espec:assess` reads it to check the
  feature flag answer against the code.

## v1.0.35 (2026-11-30)

Worked examples for the two shorter lanes, on the same fictional product as the main example:

- **A small change**, `examples/changes/bill-176-rename-export-button/`: a wording change shown as the
  one pull request looked when it merged. The short definition, the short proposal with the four
  conditions of the lane in Context, a stamped delta for the one requirement that quotes the label,
  the tasks and the pull request description.
- **An urgent fix**, at its two moments. `examples/urgent-fix-pull-request.md` is the pull request
  that fixed production, from the urgent template, with the `.espec.yaml` that `espec new` wrote.
  `examples/changes/bill-180-fix-export-timeout/` is the record written four days later: a bug report,
  the short proposal with the root cause and the merged pull request, and the tasks, with the proper
  fix left open and naming the ticket where it continues.
- `examples/README.md` walks through both, and the [lanes guide](docs/guides/lanes.md) links them. The
  guide's urgent command now names the ticket that holds the bug report, with the incident named in
  the pull request.
- **`espec validate` says what is late on an overdue urgent change.** When the record is already
  written it now points to the approval and `/espec:archive`. Before, it always said to write the
  record. Nothing else about the deadline changes: it fails until the change is archived. Bash and
  PowerShell.
- Both smoke tests validate the two examples, check that the small one fails until its proposal is
  Approved, and check that the urgent one fails on its date alone.
- **Action:** run `espec update` to get the clearer message. Nothing else to do.

## v1.0.34 (2026-11-30)

The smaller items left from the review:

- **`draft` status.** `espec new` starts a change at `status: draft`, and `espec validate` checks only
  `.espec.yaml` on a draft, so a definition in progress can be committed. A change at `defined` is
  checked as before. `/espec:feature-definition` writes `draft` until the definition is ready.
- **`espec doctor`** checks that a project is set up: the files espec needs, a wrapper for every prompt
  file, the validate workflow, `project.md` and `config.yaml` filled in, a valid `tickets.system`, and
  a CODEOWNERS file that names owners for espec paths. A missing file fails; the rest are warnings.
- **`espec update`** reports as `orphaned` a file in the project that matches a managed pattern and
  that the toolkit no longer ships. It never deletes one.
- **`espec list`** shows what each change depends on, and names the archived changes that are not
  live for everyone yet, with their rollout and note.
- **Deferred work keeps an address.** Every item deferred in `pull-request.md`, and every task still
  open, names where it continues: a ticket, another change, or "dropped" with who agreed.
  `/espec:archive` pauses on one that does not, and records the destinations as `follow_ups` in
  `.espec.yaml` and in the release note. `/espec:review` reports an item with no destination.
- **Checks on the toolkit itself**, in `scripts/ci/check-docs.py`: every copy of the product boundary,
  the readiness check and the bug readiness check in the product pack still holds the terms of the
  rule in `AGENTS.md`; every section of `AGENTS.md` a prompt points to exists; every `/espec` command
  named in the docs is a prompt file; each prompt has its front matter, input, guardrails and
  consecutive steps; each wrapper shows its prompt's input hint. These are static checks: they catch
  drift, not what an assistant does with a prompt.
- CLI, bash and PowerShell, for the first four items. Both smoke tests cover them.
- **Action:** run `espec update`. A change created from now on starts at `draft`: set
  `status: defined` when its definition is ready, or let `/espec:feature-definition` do it. Existing
  changes are unaffected.

## v1.0.33 (2026-11-30)

Security on any repository, rules for working with AI, a process health report, and Azure DevOps:

- **Security beyond mobile.** The tech proposal opens its non-functional requirements with security
  and privacy: who may do what, which data and where it goes, what could be abused, or why there is no
  impact. `/espec:inspect-tech-proposal` reports a missing answer as blocking when the change touches
  authentication, authorisation, personal data, payments, file transfer or another system.
  `/espec:implementation` runs the checks listed under the new `security.commands` in `config.yaml`
  on any repository, fixes what the change caused as `S.n` tasks and reports the rest. A command that
  cannot run is recorded as skipped, never as passed.
- **Working with AI.** `espec/AGENTS.md` has a new section with the rules every command follows: a
  person answers for every artifact and gives every approval, nothing sensitive goes into a prompt, a
  ticket, a spec or a test, only approved assistants are used, a claim is checked before it is relied
  on, and a suggested dependency is reviewed like any other. `project.md` gains an **AI use** section.
- **Measuring the process.** `/espec:archive-clean` ends its report with a Process health table
  counted from the `.espec.yaml` files: changes archived by kind and lane, median days to archive,
  urgent changes past their date, archives without acceptance, metric outcomes, changes not live and
  changes that have not moved. Signals about the process, never a ranking of people.
- **Azure DevOps.** `tickets.system` takes `azure-devops`, with `tickets.azure_devops` for the
  organisation, the project and the work item type. A work item behaves like a Jira issue; the ticket
  is written `AB#<id>`. New `product-ai/ticket-templates/azure-boards.md` with the state mapping. The
  engineering setup guide has an Azure DevOps section with a starting point for the same checks in
  Azure Pipelines; the toolkit's CI does not exercise that pipeline.
- Docs: the setup guide, the workflow, guides 06 and 09, the command reference, the README and four
  FAQ entries.
- No CLI or validator change.
- **Action:** run `espec update`. `config.yaml` and `project.md` are yours and are not touched: to use
  the security checks, add `commands:` under `security:` as in `template/espec/config.yaml`; add the
  **AI use** section from `template/espec/project.md` and fill it.
- **Action:** a tech proposal still in review needs the security and privacy line under
  Non-functional requirements, or the inspection reports it.

## v1.0.32 (2026-11-30)

A command to baseline a capability that is older than its specs:

- **`/espec:baseline <capability>`** writes the first main spec of a capability that exists in the
  code and has none. It lists the entry points, reads the code and the tests, and drafts one
  requirement per behaviour. Every scenario cites the code that implements it and the test that
  exercises it, and is marked Observed or Inferred. Behaviour that looks unintended, or that nothing
  confirms, becomes a question for an owner, never a requirement.
- It writes a report to `espec/changes/archive/YYYY-MM-DD-baseline-<capability>/baseline.md` with the
  evidence, the questions, what was not read and the full proposed spec, and creates
  `espec/specs/<capability>/spec.md` only on confirmation. The pull request carries both, so the CI
  rule that main specs are never edited by hand still holds.
- New files: the prompt `espec-baseline.prompt.md`, its command wrapper for GitHub Copilot CLI and
  Claude Code, and `templates/baseline.md`. `espec/AGENTS.md` has a **Baseline rules** section. There
  are now eleven commands.
- `/espec:tech-proposal` suggests a baseline when it meets a capability that has behaviour in the code
  and no main spec.
- Docs: a new guide, `docs/guides/baseline.md`, the command reference, the setup guide, and the FAQ
  entry on migrating an existing codebase, which now uses the command.
- No CLI change. The smoke tests expect eleven prompt files and wrappers.
- **Action:** run `espec update`, then restart the IDE: `/espec-baseline` appears with the other
  commands.

## v1.0.31 (2026-11-30)

How big a change may be, how to split it, and how changes depend on each other:

- `espec/AGENTS.md` has a new section, **Size, splitting and dependencies**. Signals that a change is
  too big: more than three capabilities, more than about thirty tasks, acceptance criteria that could
  ship on their own, work for more than one team. A split is by what a user can do, never by layer,
  and it happens on the ticket: one ticket, one definition, one change.
- `/espec:assess` proposes slices under Alternatives for product when it sees the signals.
  `/espec:tech-proposal` says so when the proposal it is writing shows them and asks whether to
  continue or go back for a split; it never splits or trims on its own.
  `/espec:inspect-tech-proposal` reports a signal as an advisory finding.
- `.espec.yaml` takes `depends_on: [change-a, change-b]`, on one line: the active changes this one
  builds on. The tech proposal names each in Context, `/espec:implementation` pauses on a dependency
  that is not implemented, and `/espec:archive` refuses to archive a change before its dependencies.
- CLI, bash and PowerShell: `espec validate` fails a `depends_on` entry that is neither an active nor
  an archived change, and a change that depends on itself. Both smoke tests cover it.
- Docs: the workflow, guides 03 and 04, the command reference, the conventions page and two FAQ
  entries.
- **Action:** run `espec update`. Nothing new fails `espec validate` for changes without a
  `depends_on` line.

## v1.0.30 (2026-11-30)

Technology decisions survive the archive:

- **Decision log.** `espec/decisions.md` holds one row per technology decision (`D-n`) and per forced
  note a proposal overrode: what was chosen, what was rejected and why, the capabilities, the source
  change and a status. `espec/AGENTS.md` has a new section, **Decision log**, with the rules.
- `/espec:archive` writes the rows before it moves the folder, and creates the file from the new
  `templates/decisions.md` on the first archive.
- `/espec:tech-proposal` reads the rows for the capabilities it touches before it decides. It follows
  an Active decision or supersedes it in the open: the new `D-n` carries a **Supersedes** line naming
  the earlier change and id, and why. At archive the earlier row becomes Superseded.
- `/espec:inspect-tech-proposal` reports a `D-n` that contradicts an Active decision without
  superseding it as a blocking finding.
- `/espec:archive-clean` lists the archived changes whose decisions are missing from the log and adds
  them on confirmation, marks the rows of a purged capability Retired and of a reverted change
  Reverted, and keeps the rows when a change folder is pruned. No row is ever deleted.
- Worked example: `examples/decisions.md`.
- Docs: the workflow, guides 04, 08 and 09, the command reference, the conventions page, the README
  and a FAQ entry.
- No CLI or validator change.
- **Action:** run `espec update`. To fill the log from changes already archived, run
  `/espec:archive-clean` and confirm the rows it lists. Until then the log starts with the next
  archive.

## v1.0.29 (2026-11-27)

Merged is not live, and a rolled back change has a recipe:

- **Specs follow the code, the change records the rollout.** `espec/AGENTS.md` has a new section,
  **Merged, live and rolled back**: the main specs describe the code on the main branch, a rollout
  flag stays out of requirements, and where a change is live is recorded in its `.espec.yaml` as
  `rollout` (`pending`, `partial`, `live`, `withdrawn` or `reverted`) with a `rollout_note`.
- `/espec:archive` asks where the change is live and records it, and says it in the release note. It
  no longer archives as shipped a change whose code was reverted.
- `/espec:archive-clean` lists the archived changes that are not live for everyone yet and records
  where each stands now. Code behind a flag that is off still counts as evidence for Keep. A
  requirement whose change was reverted and whose code is gone is a Purge.
- `/espec:tech-proposal` names in Context any archived change on the same capability that is not live
  yet: its behaviour is in the specs and on the main branch, and not in front of users.
- **Rolling back** has four recipes, by what was undone: turned off with the code in place, code
  reverted before the archive, code reverted after the archive with nothing built on it, and code
  reverted after later changes built on it. None is a hand edit of `espec/specs/`. They are in
  `AGENTS.md` and in the archive guide.
- **Fix, validate workflow:** the step "Main specs change only through archive or archive-clean"
  failed a pull request that reverted an archive commit, which is what the archive guide tells you to
  do after a bad archive. It now accepts a pull request that adds or removes files under
  `espec/changes/archive/`, and still fails a hand edit.
- Where QA can only verify after the merge, the pull request merges with those `Q.n` lines open and
  named under Deviations and deferred work, the change stays `in-progress`, and the archive waits.
- Docs: the workflow, guides 06, 08 and 09, the command reference, the conventions page, the README
  and two FAQ entries. The worked acceptance request shows the rollout recorded at archive.
- No CLI or validator change.
- **Action:** run `espec update`: it replaces the validate workflow. Changes archived before this
  version have no `rollout` line. Nothing lists them; add `rollout: live`, or the state they are in,
  to the ones still rolling out.

## v1.0.28 (2026-11-27)

A change ends with product: acceptance before archive, and success metrics read after release:

- **Acceptance request.** When the last task is checked, `/espec:implementation` prints a comment for
  the ticket: where to try the change and, one row per acceptance criterion, what product should see
  and the `Q.n` line that verified it, then the deviations and the deferred work. The product owner
  replies "Accepted", or says which criterion is not as defined. For a bug the reporter accepts; for
  an urgent change, the person who declared it.
- **The archive waits for it.** `/espec:archive` looks for the acceptance on the ticket, or asks who
  accepted and when, and records `accepted_by` and `accepted` in `.espec.yaml`. Without one it pauses.
  Archiving anyway needs a reason, recorded as `archived_without_acceptance` and in the release note.
  A merged pull request is not an acceptance.
- **Success metrics get a date.** At archive every item under Success metrics in `feature.md` gets the
  date it can be read, listed in the release note under "To check after release". The latest date is
  recorded as `metrics_review_due`.
- **And an answer.** `/espec:archive-clean` lists the archived changes whose date has passed, asks for
  each metric's number, records `metrics_reviewed` and `metrics_outcome` in the archived change and
  prints a comment for the ticket. It never fills in a number, and a change waiting for its review is
  never listed for pruning. A metric that was not met is a product decision.
- `espec/AGENTS.md` has a new section, **Product acceptance and success metrics**, with the format of
  the acceptance request. The feature definition asks each metric for its number and its date.
- Ticket templates and the product setup guide gain two statuses, **Ready for acceptance** and
  **Accepted**. The product pack README says what product does at each.
- Worked example: `examples/acceptance-request.md`.
- Docs: the workflow, the role tables, guides 06, 08 and 09, the command reference, the conventions
  page, the README and two FAQ entries.
- No CLI or validator change: the new `.espec.yaml` lines are written by the commands and nothing
  new fails `espec validate`.
- **Action:** run `espec update`. A change already implemented has no acceptance on its ticket: when
  you archive it, the command asks. Answer who accepted, or archive anyway with the reason.
- **Action (Jira):** add the statuses **Ready for acceptance** and **Accepted** to the workflow, or map
  them onto statuses you have.
- **Action (Rovo and M365 Copilot):** paste the Instructions block of the Feature Definition agent
  again; only the success metrics placeholder changed.

## v1.0.27 (2026-11-27)

Two shorter lanes, and a CI check for code that travels with no change:

- `.espec.yaml` takes `lane: standard | small | urgent`. A change without the line is in the standard
  lane, so nothing changes for existing changes. **Lanes** in `espec/AGENTS.md` holds the rules.
- **Small lane**, for a change one reviewer can judge whole in one sitting: one capability, no new
  API, data model or screen, nothing needed from another team. It takes a short definition (Why, What,
  Out of scope, Acceptance criteria, from the new `templates/small.md`), the short proposal, no
  required inspection or assessment, and one pull request for the change folder and the code.
  `/espec:implementation` starts on a proposal In review, and the reviewer approves both by setting
  the status line to Approved, which `espec validate` waits for.
- **Urgent lane**, for production that is broken or at risk now. `espec new <name> --lane urgent
  --declared-by "<name>"` writes `.espec.yaml` only, with `declared_by` and `catch_up_by` one week
  ahead. The fix ships first, reviewed before merge. `/espec:tech-proposal` then writes the record of
  what shipped from the merged pull request. `espec validate` fails an urgent change whose date has
  passed, and `espec list` shows the lane and the date. No `pull-request.md` is needed.
- CLI, bash and PowerShell: `espec new` takes `--lane` and `--declared-by`, `espec list` has a LANE
  column, and `espec validate` checks the lane, the short forms and the urgent deadline. Both smoke
  tests cover the three.
- A pull request that changes no behaviour needs no change folder: its description says
  `espec: no behaviour change` and why. The validate workflow has a new step, "Code changes travel
  with a change", for a pull request that changes code with neither a change nor that line.
  `lanes.untracked_changes` in `config.yaml` sets it to `warn` (the default), `require` or `off`. The
  workflow now also runs when a pull request description is edited.
- New pull request template for an urgent fix: `.github/PULL_REQUEST_TEMPLATE/espec-urgent-fix.md`.
- The prompts read the lane: the tech proposal checks the small lane's conditions and never picks a
  lane, the inspections apply the short forms, the review says what approving a small-lane pull
  request means, and the archive takes an urgent change without `pull-request.md`. The product
  agents write the short definition when asked for a small change.
- Docs: a new guide, `docs/guides/lanes.md`, a Lanes section in `docs/workflow.md`, three FAQ
  entries, the README, the command reference, the conventions page and the setup guide.
- **Action:** run `espec update`. Nothing new fails `espec validate`. Every pull request that changes
  code and touches no change folder now gets a warning annotation: add a line that starts with
  `espec: no behaviour change` to its description, or set `lanes.untracked_changes: off` in
  `espec/config.yaml`.
- **Action:** `espec update` does not touch `config.yaml` or pull request templates. To change the
  default, add the `lanes:` block from `template/espec/config.yaml`. For the urgent fix template, copy
  `template/.github/PULL_REQUEST_TEMPLATE/espec-urgent-fix.md` into `.github/PULL_REQUEST_TEMPLATE/`.
- **Action (Rovo and M365 Copilot):** paste the Instructions block of the Feature Definition agent
  again to get the short form for small changes.

## v1.0.26 (2026-11-27)

Bugs get a first step: a bug report, with the tools and the checks to write it:

- **Bug fixes** in `espec/AGENTS.md` holds the bug report format (`# Bug:`, Why, What as expected
  versus actual behaviour, Steps to reproduce, Out of scope, Acceptance criteria, Open questions), how
  it reads in Jira and in a GitHub issue, and a seven-line bug readiness check. A suspected cause or a
  proposed fix is a how. Behaviour the product never had is a feature, not a bug.
- `/espec:feature-definition` writes, imports and reviews bug reports with the same three modes: a
  shorter interview, the main spec scenario that describes the expected behaviour named in What, the
  bug readiness check, no design step, and `kind: bug` in `.espec.yaml`. `/espec:tech-proposal` imports
  a bug ticket through it.
- `/espec:inspect-feature-definition` inspects a bug report with a bug's rules, where it used to ask
  for use cases and edge cases. It compares the expected behaviour with the main specs and the
  archive: a spec that describes the current behaviour as the intended one is blocking, because the
  report then asks for a feature. Specs that say nothing are advisory.
- `/espec:assess` says that a bug needs no assessment and points to `/espec:tech-proposal`. It runs on
  a bug only when asked, for a fix that depends on another team.
- Product pack: the Feature Definition agents for Rovo and M365 Copilot, and the copy-paste prompt,
  write a bug report when the person describes something broken ("Report a bug with me"). The review
  prompt checks one. New ticket templates, each with the bug's shorter ticket workflow:
  `product-ai/ticket-templates/jira-bug-report.md` and `github-issue-bug-report.md`.
- `espec init` adds `.github/ISSUE_TEMPLATE/bug-report.md`: "New issue, Bug report", with the `bug`
  label.
- Worked example: `examples/changes/bill-171-fix-jpy-amounts-in-export/`, a bug report against the
  invoice export. Both smoke tests validate it as a bug and check that the same text fails as a
  feature definition.
- Docs: a Bugs section in `docs/workflow.md`, guides 01 to 04, both setup guides, the FAQ, the
  conventions page and the command reference.
- **Action:** run `espec update`. Nothing new fails `espec validate`: the CLI and the validator are
  unchanged.
- **Action (GitHub Issues):** `espec update` does not manage issue templates. Copy
  `template/.github/ISSUE_TEMPLATE/bug-report.md` from the toolkit into `.github/ISSUE_TEMPLATE/`.
- **Action (Jira):** save `product-ai/ticket-templates/jira-bug-report.md` as the description
  template of the Bug issue type.
- **Action (Rovo and M365 Copilot):** paste the Instructions block of the Feature Definition agent
  again, update its description and add the "Report a bug with me" starter. The UI Design agent is
  unchanged.

## v1.0.25 (2026-11-27)

The assessment reaches the proposal, and the ticket is read again after approval:

- `/espec:tech-proposal` reads the technical assessment before it explores the code: the report under
  `inspections/`, otherwise the comment on the ticket, otherwise a paste. Without one it asks whether
  to run `/espec:assess` first. When the outcome was Further discovery required it asks what resolved
  each blocking finding, and one that nothing resolved becomes a blocking Question for Product. It
  files the assessment it used as `inspections/YYYY-MM-DD-assess.md`, so the proposal is reviewed next
  to its evidence. A bug needs no assessment.
- `tech-proposal.md`: **Context** opens with the assessment the proposal builds on: date, outcome,
  where it is, what resolved each blocking finding. Every dependency the assessment listed appears as
  confirmed, with a name, or stays under Risks and trade-offs with its owner.
- `/espec:inspect-tech-proposal` has a **Technical assessment** part: one row per blocking finding,
  dependency, unmet criterion and spike, with what the proposal did about it. A blocking finding
  nothing resolved, and a dependency scope depends on that is still unconfirmed, are blocking. No
  assessment on record is an advisory finding.
- `/espec:implementation` compares the ticket with `feature.md` on every run and stops on a
  difference: scope product changed after approval goes back through `/espec:tech-proposal` and a new
  approval, and a stale ticket is corrected. `/espec:tech-proposal` run with a change name,
  `/espec:review` and `/espec:archive` make the same comparison. Archive names what the ticket asks
  for beyond `feature.md` in the release note as not part of the change. Without a tool that reaches
  the ticket, each command says so and continues.
- The worked example shows both: its proposal names the assessment and who confirmed each dependency,
  and its inspection report has the new part.
- **Action:** run `espec update`. Nothing new fails `espec validate`. For a proposal still in review,
  add the opening lines to **Context** naming its assessment, or the inspection reports "none on
  record" as an advisory finding.

## v1.0.24 (2026-11-27)

One command for Product in GitHub Copilot, and consistency fixes:

- `/espec:feature-definition` covers the definition and its UI design in one run. The interview asks
  for the links to the Figma frames. With `feature.md` written, the command reads the frames, asks how
  the design behaves, writes the **UI design** section and the `EC-n` and `AC-n` Product confirms, and
  only then runs the readiness check. On an imported or existing definition it asks once whether to
  read frames the section does not map yet. Without frames or a Figma MCP server it says so and
  finishes the definition.
- `/espec:design-context` stays as that design step on its own: for frames that arrive or change after
  the definition, or after importing a ticket written in Rovo or M365 Copilot.
  `/espec:feature-definition` no longer hands over to it.
- The README, its diagram and GIF, the workflow, roles and tools, the commands page, the FAQ, the
  setup guides, the feature definition guide and `AGENTS.md` show one command on the GitHub Copilot
  stream.
- `espec validate` requires the `## Security validation` section in `pull-request.md`, in the bash and
  the PowerShell CLI. `AGENTS.md` already said the section is never empty; v1.0.14 had left it out of
  the check so that older changes kept validating.
- The security alert has two headlines. "⚠️ Security findings: fix before merge" is written only
  while a finding remains in a file the change touches. When every finding left is pre-existing, the
  alert reads "⚠️ Security findings: pre-existing, not from this change": those findings do not block
  the pull request and get a change of their own.
- The engineering setup guide commits `.claude/commands/` and `.markdownlint-cli2.yaml` with the rest
  and lists all ten commands, the README tree shows the command wrappers, and the template
  `copilot-instructions.md` names `/espec-design-context`.
- The product pack's review prompt lists "file formats chosen for internal reasons" among the hows, as
  the agents do. The last "Design Notes" names now say UI design: the paste prompt's title, the UI
  Design agents' first conversation starter and the product pack README.
- **Action:** run `espec update`. A change at `implemented` whose `pull-request.md` was written before
  v1.0.14 has no `## Security validation` section and now fails `espec validate`: add the section with
  one line, for example "Security validation skipped: written before the validation existed".
- **Action:** a repository set up from the earlier guide may never have committed `.claude/commands/`.
  Check with `git ls-files .claude/commands`; when it prints nothing, `git add .claude` and commit, so
  GitHub Copilot CLI and Claude Code get the commands.
- **Action (optional):** `copilot-instructions.md` is yours after init: copy the new command list from
  [template/.github/copilot-instructions.md](template/.github/copilot-instructions.md). In Rovo and
  M365 Copilot, the UI Design agent's first conversation starter is now "Add the UI design to this
  feature definition"; the Instructions blocks did not change.

## v1.0.23 (2026-11-27)

Product can start in GitHub Copilot:

- Phase 1 has two ways to start. Product Managers and Designers without GitHub Copilot keep the Rovo
  and M365 Copilot agents. Those with GitHub Copilot run `/espec-feature-definition` and
  `/espec-design-context` in a local copy of the repository and commit nothing: the ticket stays the
  hand-off. Both streams join when a developer runs the readiness check
  (`/espec:inspect-feature-definition`) on the ticket; engineering is unchanged from there.
- `/espec:design-context` interviews whoever runs it, Product or Design, after reading the Figma
  frames: what each action does, what the user sees when something is empty, slow or fails, and which
  use case or edge case each screen serves. Behaviour the design shows but the definition lacks becomes
  a proposed `EC-n` and `AC-n`, added only when Product confirms; otherwise it stays an open question.
- `/espec:feature-definition` tells a Product Manager or Designer that the change folder is a local
  working copy, not to be committed, and suggests `/espec:design-context` when the definition links
  Figma frames.
- The README diagram, the workflow, roles and tools, the product setup, the feature definition guide,
  the commands page, the FAQ and `AGENTS.md` describe both streams. The README GIF shows the two
  Product lanes joining at the readiness check.
- **Action:** run `espec update` to get the new prompts. Product teams with GitHub Copilot follow
  [GitHub Copilot for Product Managers and Designers](docs/roles-and-tools.md#github-copilot-product-managers-designers).

## v1.0.22 (2026-11-09)

Commands:

- The espec commands work in GitHub Copilot CLI, which does not load prompt files
  ([#22](https://github.com/Mindera/Enterprise-Spec-Driven-Development/issues/22)). Every prompt file
  has a thin wrapper at `.claude/commands/espec-<name>.md` that reads and follows it, so the prompt
  stays the single source of each command. Type them as in Copilot Chat: `/espec-assess PROJ-123`.
  Claude Code reads the same folder. The wrappers set `disable-model-invocation: true`, so they run
  only when typed. The JetBrains Copilot plugin still lists each command once, because it does not
  load `.claude/commands/` (not yet tested in VS Code). `espec update` (bash and PowerShell) creates and refreshes them, and toolkit CI
  fails when a prompt file and its wrapper do not come in pairs.
- **Action:** run `espec update` and commit `.claude/commands/`. If you wrote your own wrappers in
  `.github/skills/` or `.claude/commands/`, delete them so each command is listed once.
- The usage line is optional
  ([#27](https://github.com/Mindera/Enterprise-Spec-Driven-Development/issues/27)). `usage.report` in
  `config.yaml` is `always` (the default, also when the setting is absent), `when-available` (only
  when the tool shows a figure, so nothing in GitHub Copilot) or `none`. The **Usage report** section
  of `AGENTS.md`, every prompt and `copilot-instructions.md` read it.
- **Action (optional):** to turn the line off, copy the `usage:` block from
  `template/espec/config.yaml` into your `config.yaml`, since `update` leaves that file alone, and set
  `report`. Remove any workaround rule from `.github/copilot-instructions.md`. That file is yours, so
  also apply the new usage and Jira rules from `template/.github/copilot-instructions.md` by hand.

Feature definitions in Jira
([#26](https://github.com/Mindera/Enterprise-Spec-Driven-Development/issues/26)):

- Jira stores descriptions in Atlassian Document Format, which drops the
  `<!-- espec:feature-definition v1 -->` marker, and it already holds the key, the reporter and the
  status in fields. A Jira description now starts at `# Feature:`, with no marker and no header line.
  `feature.md` and GitHub issues keep both, and `espec validate` still requires the marker in
  `feature.md`.
- A Jira issue is recognised as a feature definition by the issue type in
  `tickets.jira.feature_issue_type` and its `## Why`, `## What` and `## Acceptance criteria` headings.
- `/espec:feature-definition` import writes the marker and builds the header line from the ticket
  (key, reporter as product owner, the designer named in UI design, the readiness check). Writing back
  to Jira leaves both lines out. Every comparison between the ticket and `feature.md` runs from
  `# Feature:` down.
- The Jira ticket template and the Rovo agent no longer ask for the first line. The M365 Copilot agent
  and the product prompts keep it for GitHub issues and leave it out for Jira.
- **Action (optional):** paste the new Instructions block into your Rovo and M365 Copilot agents, and
  delete the marker and `**Ticket:**` lines from your Jira description template.

## v1.0.21 (2026-11-09)

Docs:

- The README workflow diagram shows the readiness check (`/espec:inspect-feature-definition`) in the
  Engineering lane, as its own step after the ticket hand-off and before the assessment, because a
  developer runs it in GitHub Copilot. The Product lane keeps only Product & Design and Feature
  definition. The Engineering lane now has six steps.

## v1.0.20 (2026-11-09)

Docs:

- The README workflow diagram no longer shows the readiness check in the Product lane. It is run by a
  developer in GitHub Copilot (`/espec-inspect-feature-definition`), so the diagram shows it as the
  first step of the engineering assessment, after the ticket hand-off.

## v1.0.19 (2026-11-09)

Docs:

- The README workflow diagram matches the current flow: the assessment is shown as the end of phase 1
  and the tech proposal as phase 2, the security check as mobile only, the product readiness check as
  the agent's review mode (Rovo and M365 Copilot have no slash commands), and the archive card says
  the release note is ready, not posted.

## v1.0.17 (2026-11-09)

Docs:

- The README workflow diagram is an animated GIF instead of a static WebP.

## v1.0.16 (2026-11-09)

Docs:

- The README shows the espec workflow as a diagram (Product, the ticket, Engineering) above "Built for
  the enterprise".

## v1.0.15 (2026-11-05)

Fixes:

- `/espec:archive` step 5 no longer reports a false conflict after applying a REMOVED or RENAMED
  delta. It now checks the synced main spec against the plan from step 3 instead of re-running the
  conflict checks, where a missing REMOVED heading is the expected result. `AGENTS.md` and the
  archive guide say the same.

CI:

- `espec-validate.yml` runs on every pull request, not only those touching `espec/**`, so it can be a
  required status check. It also checks that `espec/config.yaml` parses as YAML.
- **Action:** run `espec update`, then make `espec validate` a required check on the default branch.

Spec hub (opt-in):

- `repos:` in `config.yaml` lists code repositories for a spec hub: specs in one repository, code in
  several. `espec repos [--no-pull]` (bash and PowerShell) clones them into `repos/<name>` or fetches
  and fast-forwards clean clones on the configured branch, and warns when `repos/` is not gitignored.
- `AGENTS.md` has a **Spec hub** section: `### Repo: <name>` sub-sections in the tech proposal,
  `[<name>]` task group prefixes, one code pull request per repository, review and archive rules.
- `/espec:review` accepts a code pull request URL and a change name, finds the change in the hub and
  runs the tour from `repos/<name>`. `espec/templates/code-repo.diffcompass.json` is the
  `.diffcompass.json` for the code repositories.
- New guide: [Spec hub setup](docs/guides/setup-spec-hub.md). The FAQ now presents the hub as the
  fallback when specs cannot live next to the code.
- **Action (optional):** to use a hub, copy the `repos:` block from `template/espec/config.yaml` into
  your `config.yaml`, since `update` leaves that file alone.

Commands:

- New `/espec:design-context`: reads the Figma frames linked from a feature through the Figma MCP
  server and writes the **UI design** section of `feature.md` (screens and states mapped to `UC-n`
  and `EC-n`, interactions, copy, accessibility). Asks before writing and before updating the ticket.
- **Action:** run `espec update` to get the new prompt; connect the Figma MCP server to use it.

Templates (init only, copy them by hand into existing projects):

- `.markdownlint-cli2.yaml`: markdownlint settings that skip the managed espec files.
- `.github/PULL_REQUEST_TEMPLATE/espec-spec-change.md`: for tech proposal and archive pull requests.

Docs:

- Engineering setup: an example `.github/mcp.json` (Atlassian, Figma), more Common problems rows
  (MCP policy, Figma links and limits, stale `repos/`), and how to bring new lines into the files that
  are yours after init.

## v1.0.14 (2026-11-05)

Implementation:

- `/espec:implementation` runs a security validation on mobile apps before it writes `pull-request.md`,
  with [AI Mobile Security Assessment](https://github.com/Mindera/AI-Mobile-Security-Assessment): a
  static assessment of Android, iOS and Kotlin Multiplatform code against OWASP MASVS. The tool's
  repository is private, so the step runs only when the signed-in GitHub user can read it, and is
  skipped with a note otherwise. A finding in a file the change touches becomes a task in a
  `## Security` group of `tasks.md` and is fixed before the pull request; pre-existing findings are
  reported. Findings left put "⚠️ Security findings: fix before merge" on the pull request with one row
  per finding and the report saved as `security-report.md` in the change folder. No findings: one line,
  "Security validation passed". `/espec:review` names the findings the diff does not fix, and
  `.diffcompass.json` tells the tour to flag them.
- New `security` block in `config.yaml`: `tool` (`mobile-security-assessment` or `none`), `repo` and
  `platforms` (empty means detected from the repository).
- `pull-request.md` has a **Security validation** section: passed, skipped with the reason, or the
  alert. `espec validate` does not require it, so existing changes keep validating.
- **Action:** after `espec update`, add the `security` block from
  [template/espec/config.yaml](template/espec/config.yaml) to your `espec/config.yaml` (`update` never
  touches it) and the new instruction from [template/.diffcompass.json](template/.diffcompass.json) to
  yours. Without the block the implementation step skips the validation.

## v1.0.13 (2026-11-05)

Docs:

- The README has a **Code review** section with a demo of the DiffCompass tour: `/espec:review`
  launches it primed with the change folder through `.diffcompass.json`, findings flag spec drift,
  and approval stays in the pull request. No change to the toolkit or to projects that update.

## v1.0.12 (2026-10-30)

CLI:

- `espec validate` now checks the verdict on each forced technical note, not just that it is named. Every
  `FT-n` in `feature.md` needs a row in the tech proposal's Forced technical notes review whose Verdict is
  **Accepted** or **Overridden**, and an Overridden row needs a Reason. A missing row, a missing verdict
  and an override without a reason each fail with the `FT-n` named. Same behaviour in bash and
  PowerShell, covered by both smoke tests.
- **Action:** run `espec update`, then `espec validate`. A proposal that mentions an `FT-n` outside the
  review table, or leaves its verdict or override reason empty, now fails until the row is completed.

## v1.0.11 (2026-10-30)

Formats:

- "Design" on its own now means the technical design in `tech-proposal.md`. The UI side is named UI
  design everywhere: the feature definition section **Experience and design** is now **UI design**, the
  header field **Design:** is **UI design:**, and coverage reports say "UI design item".
- The Design Notes agent and prompt are now **espec UI Design**: `product-ai/rovo/ui-design-agent.md`,
  `product-ai/m365-copilot/ui-design-agent.md` and `product-ai/prompts/ui-design.prompt.md`.
- **Action:** rename the `## Experience and design` heading to `## UI design` in the ticket template
  in Jira or GitHub and in open `feature.md` files. Rovo and M365 admins paste the new instructions
  into both agents and rename the Design Notes agent to `espec UI Design`.

## v1.0.10 (2026-10-30)

Flows:

- Implementation starts in a new chat or session. `/espec:tech-proposal` ends by telling the developer
  to open one, and `/espec:implementation` stops when the conversation already holds earlier work on
  the change (a proposal, an inspection, a design discussion) and asks for a new session, continuing
  only when the user insists. The approved files are the only input, so nothing said and not written
  down steers the code.

## v1.0.9 (2026-10-29)

Flows:

- Bug fixes have a path: `espec new <name> --kind bug` starts from a bug template (why, expected versus
  actual, steps to reproduce, acceptance criteria). The tech proposal for a bug is short, its first task
  reproduces the bug in a failing test, and it needs no delta when the main specs already describe the
  correct behaviour.
- Re-approval: changing an Approved tech proposal, during the proposal or the implementation, sets its
  status line back to In review, so the implementation gate stops until the reviewer approves again.
- Technical assessment: re-run `/espec:assess` after further discovery; the new comment supersedes the
  old one and records the move to Ready for tech proposal.
- Archive without syncing asks for a reason and records it in `.espec.yaml` as `archived_without_sync`.
- FAQ: why the specs live in the code repository, and how to run espec when they cannot.

Validator and CLI (bash and PowerShell):

- Delta base stamps. Every MODIFIED and REMOVED requirement records the version of the main spec it
  was written against, `<!-- espec:base <hash> -->`, written by the new `espec stamp <change>` command.
  `espec validate` fails when that requirement has changed in the main spec since, so two changes
  editing the same requirement can no longer overwrite each other at archive. **Action:** run
  `espec/bin/espec stamp <change>` once for every active change with MODIFIED or REMOVED requirements.
- `espec validate` checks every delta against the main spec as it is today: MODIFIED, REMOVED and
  RENAMED headings must exist, an ADDED heading must not exist with different content.
- Main specs nested more than one folder deep are validated.
- `init` and `update` copy the licence to `espec/LICENSE.md` and the toolkit version to
  `espec/.toolkit-version`; `espec version` prints it and `update` shows the version it moves from and to.
- `.espec.yaml` takes `kind: feature | bug`.

CI:

- The `espec-validate` workflow fails a pull request that changes `espec/specs/` without archiving a
  change or adding a clean-up report in the same pull request.
- The toolkit repository tags and releases every version merged to `main`, from this file.
- `check-version.py` requires a changelog entry for the version in `VERSION`.

Docs:

- The technical assessment guide and the guides index use `/espec:assess`.
- Product side: the ticket templates and the product setup guide include the assessment statuses.
- README transcript and tagline fixed; the phase table shows the assessment.
- Setup guide: CODEOWNERS for tech proposal approval and main specs, and branch protection.
- Prompt files use `agent: agent` front matter in place of the old `mode: agent`.

## v1.0.8 (2026-10-28)

- `/espec:tech-proposal` and `/espec:implementation` end with a coverage report: how much of the feature
  definition the proposal covers, and how much of the proposal the implementation delivers.

## v1.0.7 (2026-10-28)

- Every `/espec:*` command ends with a usage line showing what the run cost, when the tool reports it.

## v1.0.6 (2026-10-28)

- `/espec:review` starts a DiffCompass tour of an implementation pull request or branch, primed with
  its change folder.

## v1.0.5 (2026-10-28)

- Docs refer to "your IDE or Terminal" instead of naming specific IDEs.

## v1.0.4 (2026-10-28)

- Licence changed from GPL-3.0 to the Sustainable Use License 1.0.

## v1.0.3 (2026-10-28)

- `/espec:assess`: a read-only technical assessment of the feature definition against the code before
  the tech proposal.
- Step-by-step guides in `docs/guides/`.
- `/espec:implementation` requires an Approved tech proposal; `espec validate` checks tech proposals.
- A `cancelled` status for changes that will not ship.

## v1.0.2 (2026-10-27)

- CI fixes: no em dashes, checkout on Node 24, pinned Ubuntu runner.

## v1.0.1 (2026-10-27)

- DiffCompass as the code review tool for implementation pull requests.

## v1.0.0 (2026-10-27)

- First versioned release: the four phases, the inspect commands, the product pack, the CLI and
  validator, the worked example.
