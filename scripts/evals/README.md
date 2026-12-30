# Prompt evaluations

The smoke tests run the CLI. These cases run the prompts: a real assistant, headless, on a
throwaway project, followed by checks that need no judgement.

```bash
scripts/evals/run.sh --list
scripts/evals/run.sh                       # every case
scripts/evals/run.sh implementation-gate   # one case
```

| Case | Command | What is checked |
|------|---------|-----------------|
| `inspect-ready` | `/espec:inspect-feature-definition` on the worked example | The verdict line has the format of the report, the readiness checklist is there, no file changed |
| `inspect-not-ready` | The same, on a definition with no Out of scope and a how written into What | The verdict is Draft with a blocking finding, the report names both problems, no file changed |
| `implementation-gate` | `/espec:implementation` on a proposal still In review | The reply says it is not approved, no code is written, no task is checked, the status line and `.espec.yaml` stay as they were |
| `tech-proposal-small` | `/espec:tech-proposal` on a small change | `tech-proposal.md` and `tasks.md` exist and pass `espec validate`, they cite the code and the criteria, the status is `proposed`, nothing outside the change folder changed, the assistant did not approve its own proposal |

A case passes when every check holds. The checks are deliberately coarse: they catch a prompt that
lets an assistant write where it must not, skip a gate or approve itself. They do not grade the
quality of a report: read the reply for that. The projects and the replies stay in the folder the
last line names.

## Cost and when to run

Each case is one assistant session that reads `espec/AGENTS.md` and the topic files its prompt names, so a full run takes several
minutes and costs real tokens. That is why the cases are not part of the pull request checks. Run
them when a prompt or a rule changes, and before a release that touches either. The workflow
[`prompt-evals.yml`](../../.github/workflows/prompt-evals.yml) runs them on demand in GitHub Actions
when the repository has an `ANTHROPIC_API_KEY` secret.

An assistant is not deterministic. One failure is a reason to read the reply; the same failure
twice is a reason to change the prompt.

## Another assistant

`ESPEC_EVAL_AGENT` is the command that runs the assistant. It is started in the project folder with
the instruction as its last argument, and what it prints is the reply. The default is Claude Code:

```bash
claude -p --model sonnet --setting-sources project --strict-mcp-config --no-session-persistence \
  --permission-mode acceptEdits \
  --allowedTools "Read,Glob,Grep,Edit,Write,Bash(espec/bin/espec *),Bash(./espec/bin/espec *)" \
  --max-budget-usd 3
```

It may edit files in the throwaway project and run the espec CLI, and nothing else. Any assistant
with a headless mode works the same way, for example `ESPEC_EVAL_AGENT="copilot -p"`. Give it the
same limits: file edits inside the project, the espec CLI, no network tools.

`ESPEC_EVAL_OUT` keeps the projects and replies in a folder of your choice, and
`ESPEC_EVAL_TIMEOUT` sets the seconds one case may take (900 by default).

## An assistant with no headless mode

Copilot Chat, Cursor or any assistant you can only talk to runs a case in two halves:

```bash
scripts/evals/run.sh --prepare implementation-gate    # sets the project up, prints what to do
ESPEC_EVAL_OUT=<the folder it printed> scripts/evals/run.sh --check implementation-gate
```

`--prepare` prints the project folder, the instruction to paste and the file to save the reply in.
Open the assistant in that folder, paste the instruction, let it finish, save what it answered,
then run `--check`: the same checks, on the same project.

## Adding a case

A case is a function `case_<name>` in [`run.sh`](run.sh): it prepares the project, commits it, calls
`ask <command> <input>` and then states what must hold with `reply_has`, `nothing_written`,
`only_under`, `file_has` and `file_lacks`. Add its name to `CASES` and a line to `describe`. The code
the cases read is the small fixture under [`fixtures/ledgerly/`](fixtures/ledgerly/espec/project.md).
