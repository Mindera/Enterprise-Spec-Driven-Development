---
description: "espec setup · Baseline: write the first main spec of a capability that already exists in the code, from the code and its tests, with evidence for every scenario. Proposes first; writes the spec only on confirmation. Runs .github/prompts/espec-baseline.prompt.md (for GitHub Copilot CLI and Claude Code)."
argument-hint: "<Capability name in kebab-case, optionally followed by the paths or screens to read>"
disable-model-invocation: true
---

# /espec-baseline

GitHub Copilot CLI does not load prompt files, so this command runs the repository's prompt file
instead of copying it. The prompt file is the single source of the command.

This command is already loaded: do not call a `skill` tool for it. Read and follow the prompt file
directly.

1. Read `.github/prompts/espec-baseline.prompt.md` from the repository root and follow it exactly as written.
   Its links are relative to `.github/prompts/`, so `../../espec/AGENTS.md` means `espec/AGENTS.md`.
   If the file is missing, say so and stop: run `espec update` from the toolkit to restore it.
2. The prompt's input is `capability`. Its value is everything typed after `/espec-baseline`, exactly as typed.
3. If nothing was typed, ask for `capability` with the hint from the prompt's `Input:` line before you
   start its steps, as the IDE does.
4. When the prompt names another command, written `/espec:<name>` or `/espec-<name>`, its file is
   `.github/prompts/espec-<name>.prompt.md` and the user types it as `/espec-<name>`.
