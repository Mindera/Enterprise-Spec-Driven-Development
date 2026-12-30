# espec rules: Spec hub and related repositories

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Spec hub (`repos:` in `config.yaml`)

By default the specs live next to the code. When a feature spans several repositories that cannot
share one, a **spec hub** holds the specs and the code stays in its own repositories. The hub lists
them under `repos:` in `config.yaml`; `espec/bin/espec repos` clones or fast-forwards each into
`repos/<name>`, which is gitignored. Everything in this section applies only when `repos:` is not
empty.

- The hub holds specs only. Never add application code to it. When `repos/<name>` is missing or
  stale, ask the user to run `espec/bin/espec repos` instead of guessing.
- `repos/` is gitignored, so a search from the hub root may skip it. Search and read code with an
  explicit path (`repos/<name>/...`) and cite paths that way in the Context section and the
  assessment.
- `feature.md` and the delta specs are shared and repository-agnostic. When behaviour differs per
  repository, add a scenario whose name ends with `(<name>)`.
- `tech-proposal.md` adds `### Repo: <name>` sub-sections inside **Context**, **Approach**,
  **Architecture** and **Test strategy** for each repository touched. **Approach** names the
  repositories affected. When one repository consumes another's change (a shared library, an API),
  **APIs and contracts** states the versioning and the release order.
- `tasks.md` groups start with `[<name>]` (`## 1. [web-app] Export button`). Groups for a repository
  others consume come first.
- Implementation happens in `repos/<name>`, on a branch named after the ticket key, with one pull
  request per repository. `tasks.md` is checked off in the hub. Every code pull request links the
  hub change folder. `pull-request.md` keeps one `##` block per code pull request, naming the
  repository.
- Review runs `/espec:review <code pull request URL> <change-name>`: the tour runs from
  `repos/<name>` against `origin/<branch>`. Each code repository keeps a `.diffcompass.json`
  copied from `espec/templates/code-repo.diffcompass.json`.
- Archive runs after every code pull request of the change is merged.
- Cloud coding agents and pull request reviewers that run inside one repository cannot see the
  hub or `repos/`. Run the espec commands from a local hub checkout.

## Related repositories (`related_repos:` in `config.yaml`)

The code a feature touches does not always live in this repository: the backend behind an app, a
shared library, the other platform. `related_repos:` lists those repositories, each with a line on
what it holds. They are read-only context: no command changes them, opens a pull request in them or
plans tasks for them. A repository whose code the changes defined here also change belongs in a spec
hub instead (above). `espec/bin/espec repos` clones or fast-forwards each into `repos/<name>`, which
is gitignored, beside the spec hub's.

- **Where the code is read.** This repository's own code, and `repos/<name>` for each related
  repository. When a clone is missing, read the code through a tool that reaches the code host (a
  GitHub MCP server, the `gh` CLI), read-only, or ask the user to run `espec/bin/espec repos`. Say
  which repositories you could not read. Never guess what code you did not read.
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
