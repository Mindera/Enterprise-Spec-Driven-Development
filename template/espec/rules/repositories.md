# espec rules: Spec hub and related repositories

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Spec hub (`repos:` in `config.yaml`)

By default the specs live next to the code. When a feature spans several repositories that cannot
share one, a **spec hub** holds the specs and the code stays in its own repositories. The hub lists
them under `repos:` in `config.yaml`; `espec/bin/espec repos` clones or fast-forwards each into
`repos/<name>`, which is gitignored, with its submodules and Git LFS files. Everything in this
section applies only when `repos:` is not empty.

- The hub holds specs only. Never add application code to it. When `repos/<name>` is missing or
  stale, ask the user to run `espec/bin/espec repos` instead of guessing.
- The hub has no code of its own: wherever a command reads this repository's code, it reads the
  repositories under `repos:`. `/espec:feature-definition` reads those the feature touches to learn
  how the product behaves today, under **The product boundary**, as **Related repositories** says
  below; `/espec:assess` and `/espec:tech-proposal` read them and cite their paths. A repository is
  listed once: under `repos:` when the changes change its code, under `related_repos:` when they only
  read it.
- `repos/` is gitignored, so a search from the hub root may skip it. Search and read code with an
  explicit path (`repos/<name>/...`) and cite paths that way in the Context section and the
  assessment.
- Artifacts name a repository by its `label` in `config.yaml` when it has one, a short name such as
  `ios`, `android` or `shared`, and by its `name` otherwise; below, `<repository>` is that label or
  name. The `name` stays the folder under `repos/`.
- `feature.md` and the delta specs are shared and repository-agnostic. When behaviour differs per
  repository, add a scenario whose name ends with `(<repository>)`.
- `tech-proposal.md` adds `### Repo: <repository>` sub-sections inside **Context**, **Approach**,
  **Architecture** and **Test strategy** for each repository touched. **Approach** names the
  repositories affected. When one repository consumes another's change (a shared library, an API),
  **APIs and contracts** states the versioning and the release order.
- `tasks.md` groups start with `[<repository>]` (`## 1. [web] Export button`), except the
  `## QA verification` and `## Security` groups. They follow the order of `repos:`, which lists the
  repositories others consume first. `espec validate` fails a group without a known `[<repository>]`
  and a proposal section without the `### Repo:` sub-section of a repository the change touches, and
  warns on groups out of that order.
- Implementation happens in `repos/<name>`, on a branch named after the ticket key, with one pull
  request per repository. In the hub, `tasks.md`, `.espec.yaml` and `pull-request.md` change on a
  branch of the same name, the **hub change branch**. When the task groups of a repository are done,
  implementation commits them there and pushes the branch before asking for review: a reviewer reads
  only what was pushed. `pull-request.md` keeps one `##` block per code pull request, naming the
  repository; that block is the code pull request's description.
- Every code pull request links the change where it will not move: the spec pull request (the hub
  pull request that approved the tech proposal) and the change folder at a fixed commit of the
  default branch, such as the one that merged the spec pull request:
  `<hub URL>/tree/<commit>/espec/changes/<change-name>`. Never `tree/main/...`: `/espec:archive`
  moves the folder to `espec/changes/archive/YYYY-MM-DD-<change-name>/` and that link breaks.
- Review runs `/espec:review <code pull request URL> <change-name>`. It reads the change folder from
  the hub change branch when that branch is ahead of the default branch, otherwise from the default
  branch, and takes the repository's block of `pull-request.md` from the code pull request's
  description when the hub has none yet. The tour runs from `repos/<name>` against
  `origin/<branch>`. Each code repository keeps a `.diffcompass.json` copied from
  `espec/templates/code-repo.diffcompass.json`.
- Archive runs on the hub change branch after every code pull request of the change is merged, so
  the checked tasks and `pull-request.md` reach the default branch with the archive.
- Cloud coding agents and pull request reviewers that run inside one repository cannot see the
  hub or `repos/`. Run the espec commands from a local hub checkout.

## Related repositories (`related_repos:` in `config.yaml`)

The code a feature touches does not always live in this repository: the backend behind an app, a
shared library, the other platform. `related_repos:` lists those repositories, each with a line on
what it holds. They are read-only context: no command changes them, opens a pull request in them or
plans tasks for them. A repository whose code the changes defined here also change belongs in a spec
hub instead (above). `espec/bin/espec repos` clones or fast-forwards each into `repos/<name>`, which
is gitignored, beside the spec hub's.

- **Where the code is read.** This repository's own code (in a spec hub, the repositories under
  `repos:`), and `repos/<name>` for each related repository. When a clone is missing, read the code
  through a tool that reaches the code host (a GitHub MCP server, the `gh` CLI), read-only, or ask the
  user to run `espec/bin/espec repos`. Say which repositories you could not read. Never guess what
  code you did not read.
- **Feature definition.** In a coding assistant, `/espec:feature-definition` reads the code to learn how
  the product behaves today, where the feature touches it: the screens and flows, the rules, limits,
  roles, states and messages that already exist. It uses what it finds to propose answers for the
  person to confirm, to propose edge cases and out-of-scope items, and to point out where the
  definition contradicts today's behaviour. **The product boundary** holds for all of it: the
  definition says what the product does, never how. It never names a repository, a file, a class, a
  function, an endpoint, a table, a service or a library, and never describes how today's behaviour
  is built. "An export over 10,000 rows fails today", not "ExportService throws above MAX_ROWS".
  What the code does today is a fact to confirm, not a decision: product decides what the feature
  does, and the code read is said in the chat, not written in the definition.
- **Assessment and tech proposal.** `/espec:assess` and `/espec:tech-proposal` read the related
  repositories the change depends on, cite their code as `repos/<name>/...`, and name each
  dependency on one of them among the dependencies outside the repository, with its owner.
