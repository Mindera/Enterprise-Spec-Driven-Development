---
description: "espec phase 1 · AI Assisted Feature Definition: write, import or review a feature definition, a bug report or an epic broken into tickets (what and why, never how), read a feature's Figma frames into the UI design section in the same run, and store it as feature.md. Runs .github/prompts/espec-feature-definition.prompt.md (for GitHub Copilot CLI and Claude Code)."
argument-hint: "<Ticket key or URL, a Confluence page or another document, a pasted feature definition or bug report, a one-line description of the feature or the bug, or nothing to start with questions>"
disable-model-invocation: true
---

# /espec-feature-definition

GitHub Copilot CLI does not load prompt files, so this command runs the repository's prompt file
instead of copying it. The prompt file is the single source of the command.

This command is already loaded: do not call a `skill` tool for it. Read and follow the prompt file
directly.

1. Read `.github/prompts/espec-feature-definition.prompt.md` from the repository root and follow it exactly as written.
   Its links are relative to `.github/prompts/`, so `../../espec/AGENTS.md` means `espec/AGENTS.md`.
   If the file is missing, say so and stop: run `espec update` from the toolkit to restore it.
2. The prompt's input is `source`. Its value is everything typed after `/espec-feature-definition`, exactly as typed.
3. If nothing was typed, do not ask for a ticket: follow the prompt's **Start** sections, which ask
   whether this is an Epic or a ticket, then whether a ticket, a Confluence page or another document
   holds it, or whether to go straight to the questions.
4. When the prompt names another command, written `/espec:<name>` or `/espec-<name>`, its file is
   `.github/prompts/espec-<name>.prompt.md` and the user types it as `/espec-<name>`.
