<!-- espec:start (espec init and update keep this block current: write your own rules outside it) -->
## espec

This repository uses espec for spec-driven development. Before you work on a ticket, a spec or any
file under `espec/`, read `espec/AGENTS.md` and follow it. Its index names the file under
`espec/rules/` that holds the rules for the work at hand: read that one too.

- **Allowed assistants.** `ai.allowed` in `espec/config.yaml` lists the AI assistants allowed on
  this project. When the list is not empty and you are not on it, say so and stop.
- **Commands.** Each espec command is a prompt file, `.github/prompts/espec-<command>.prompt.md`.
  When asked to run one (for example "espec-assess BILL-142"), read that file and follow it.
- **Specs.** Never edit `espec/specs/` by hand during a change: edit the change's delta under
  `espec/changes/`.
<!-- espec:end -->
