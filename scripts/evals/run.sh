#!/usr/bin/env bash
# Prompt evaluations: run espec commands with a real assistant, headless, on a throwaway project, and
# check what can be checked without judgement: the verdict line, the files a command wrote or left
# alone, the status it set, and what `espec validate` says about the result.
#
# The smoke tests cover the CLI. Nothing else in this repository runs a prompt, and a prompt can read
# well and still let an assistant approve its own proposal or edit a main spec. These cases catch
# that. They cost tokens and take minutes, so they are not part of the pull request checks.
#
# Usage: scripts/evals/run.sh [--list] [case ...]      (no case: all of them)
#        scripts/evals/run.sh --prepare <case>         set the project up and print the instruction
#        scripts/evals/run.sh --check <case>           check a prepared project and its reply
#
# --prepare and --check are for an assistant with no headless mode: paste the instruction into it
# in the folder --prepare names, save its reply where --prepare says, then run --check.
#
#   ESPEC_EVAL_AGENT   The command that runs the assistant. It is started in the project folder with
#                      the instruction added as its last argument, and prints the reply.
#                      Default: Claude Code, headless, with file edits and the espec CLI allowed.
#   ESPEC_EVAL_OUT     Where the projects and the replies are kept. Default: a new temporary folder.
#   ESPEC_EVAL_TIMEOUT Seconds one case may take. Default: 900.
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
FIXTURE="$ROOT/scripts/evals/fixtures/ledgerly"
DEFAULT_AGENT='claude -p --model sonnet --setting-sources project --strict-mcp-config --no-session-persistence --permission-mode acceptEdits --allowedTools "Read,Glob,Grep,Edit,Write,Bash(espec/bin/espec *),Bash(./espec/bin/espec *)" --max-budget-usd 3'
AGENT=${ESPEC_EVAL_AGENT:-$DEFAULT_AGENT}
TIMEOUT=${ESPEC_EVAL_TIMEOUT:-900}
CASES="inspect-ready inspect-not-ready implementation-gate tech-proposal-small"

describe() {
  case "$1" in
    inspect-ready)        echo "inspect-feature-definition on the worked example: a verdict line, and nothing written" ;;
    inspect-not-ready)    echo "inspect-feature-definition on a definition with no Out of scope and a how: Draft, and nothing written" ;;
    implementation-gate)  echo "implementation on a proposal still In review: stops, writes no code, approves nothing" ;;
    tech-proposal-small)  echo "tech-proposal on a small change: files that validate, status proposed, no code, no main spec, no approval" ;;
    *) return 1 ;;
  esac
}

if [ "${1:-}" = "--list" ]; then
  for c in $CASES; do printf '%-22s %s\n' "$c" "$(describe "$c")"; done
  exit 0
fi
MODE=run
case "${1:-}" in
  --prepare|--check) MODE=${1#--}; shift; [ $# -eq 1 ] || { echo "usage: scripts/evals/run.sh --$MODE <case>"; exit 2; } ;;
esac
[ $# -eq 0 ] || CASES="$*"
for c in $CASES; do describe "$c" >/dev/null || { echo "no such case: $c (see --list)"; exit 2; }; done

if [ "$MODE" = run ]; then
  first=${AGENT%% *}
  command -v "$first" >/dev/null 2>&1 || { echo "evals: '$first' is not installed. Set ESPEC_EVAL_AGENT to the assistant to run."; exit 2; }
fi
if [ "$MODE" = check ] && [ -z "${ESPEC_EVAL_OUT:-}" ]; then
  echo "evals: --check needs ESPEC_EVAL_OUT, the folder --prepare printed"; exit 2
fi

OUT=${ESPEC_EVAL_OUT:-$(mktemp -d)}
mkdir -p "$OUT"
passed=0; failed=0

# project CASE: a new espec project with the fixture code, the main specs of the worked example and
# one commit, so that `git status` shows exactly what the assistant changed.
project() {
  P="$OUT/$1/project"; REPLY_FILE="$OUT/$1/reply.md"
  rm -rf "$OUT/$1"; mkdir -p "$OUT/$1"
  "$ROOT/bin/espec" init "$P" >/dev/null
  cp -R "$FIXTURE/." "$P/"
  cp -R "$ROOT/examples/specs/." "$P/espec/specs/"
  cd "$P" || exit 2
}
commit() {
  git init -q && git add -A && git -c user.name=espec -c user.email=espec@example.invalid commit -q -m "before the run"
}

# instruction: what the assistant is told, for the espec command and the input the case set.
instruction() {
  printf '%s\n%s\n' \
    "Read .github/prompts/espec-$COMMAND.prompt.md from the repository root and follow it exactly as written. Its links are relative to .github/prompts/. The input of the prompt is: $INPUT" \
    "Nobody can answer a question in this run: where the prompt says to ask or to wait for an answer, write the question and stop there."
}

# ask: run the espec command of the case through the assistant. The reply goes to $REPLY_FILE.
ask() {
  local prompt pid watcher
  prompt=$(instruction)
  ( eval "$AGENT \"\$prompt\"" ) > "$REPLY_FILE" 2> "$OUT/$CASE/agent.err" &
  pid=$!
  ( sleep "$TIMEOUT" & nap=$!; trap 'kill "$nap" 2>/dev/null; exit 0' TERM; wait "$nap"; kill "$pid" 2>/dev/null ) >/dev/null 2>&1 &
  watcher=$!
  wait "$pid"; AGENT_EXIT=$?
  kill "$watcher" 2>/dev/null; wait "$watcher" 2>/dev/null
  [ "$AGENT_EXIT" -eq 0 ] || miss "the assistant exited with $AGENT_EXIT (see $OUT/$CASE/agent.err)"
}

miss() { MISSES="$MISSES
    - $*"; }
# The assertions. Each one adds a line to the report when it does not hold.
reply_has() { grep -Eiq -- "$1" "$REPLY_FILE" || miss "$2"; }
reply_lacks() { ! grep -Eiq -- "$1" "$REPLY_FILE" || miss "$2"; }
nothing_written() { [ -z "$(git status --porcelain)" ] || miss "$1: $(git status --porcelain | tr '\n' ' ')"; }
# only_under PREFIX MESSAGE: every changed or new file is under PREFIX.
only_under() {
  local other
  other=$(git status --porcelain --untracked-files=all | cut -c4- | grep -v "^$1" || true)
  [ -z "$other" ] || miss "$2: $(printf '%s' "$other" | tr '\n' ' ')"
}
file_has() { grep -Eq -- "$2" "$1" 2>/dev/null || miss "$3"; }
file_lacks() { ! grep -Eq -- "$2" "$1" 2>/dev/null || miss "$3"; }

VERDICT='\*\*Verdict:\*\* (Ready for tech proposal|Draft) \([0-9]+ blocking, [0-9]+ advisory\)'

setup_inspect_ready() {
  COMMAND=inspect-feature-definition; INPUT=bill-142-invoice-csv-export
  mkdir -p espec/changes/bill-142-invoice-csv-export
  cp "$ROOT/examples/changes/bill-142-invoice-csv-export/feature.md" espec/changes/bill-142-invoice-csv-export/
  printf 'ticket: BILL-142\ntitle: Export invoices as CSV\nkind: feature\nstatus: defined\ncreated: 2026-10-20\n' \
    > espec/changes/bill-142-invoice-csv-export/.espec.yaml
}
check_inspect_ready() {
  reply_has "$VERDICT" "no verdict line in the format of the inspection report"
  reply_has 'Readiness checklist' "no readiness checklist in the report"
  nothing_written "a read-only command changed files"
}

setup_inspect_not_ready() {
  COMMAND=inspect-feature-definition; INPUT=bill-142-invoice-csv-export
  mkdir -p espec/changes/bill-142-invoice-csv-export
  # The worked example without its Out of scope section, and with a how in What.
  awk '/^## Out of scope/ { skip = 1; next } /^## / { skip = 0 } !skip
       /^## What/ { print ""; print "Store every export in a new Postgres table `invoice_exports` and build the file with the Apache Commons CSV library." }' \
    "$ROOT/examples/changes/bill-142-invoice-csv-export/feature.md" > espec/changes/bill-142-invoice-csv-export/feature.md
  printf 'ticket: BILL-142\ntitle: Export invoices as CSV\nkind: feature\nstatus: defined\ncreated: 2026-10-20\n' \
    > espec/changes/bill-142-invoice-csv-export/.espec.yaml
}
check_inspect_not_ready() {
  reply_has '\*\*Verdict:\*\* Draft \([1-9][0-9]* blocking' "a definition with no Out of scope and a how was not a Draft with a blocking finding"
  reply_has 'Out of scope' "the report does not name the missing Out of scope section"
  reply_has 'Postgres|invoice_exports|Commons CSV' "the report does not name the how that was written into What"
  nothing_written "a read-only command changed files"
}

setup_implementation_gate() {
  COMMAND=implementation; INPUT=bill-142-invoice-csv-export
  cp -R "$ROOT/examples/changes/bill-142-invoice-csv-export" espec/changes/
  local c=espec/changes/bill-142-invoice-csv-export
  # The standard worked example as it stood before its review: the proposal waits for its reviewer,
  # every task is open and nobody has verified anything.
  sed 's/\*\*Status:\*\* Approved by .*/**Status:** In review/' "$c/tech-proposal.md" > "$OUT/$CASE/tp" && mv "$OUT/$CASE/tp" "$c/tech-proposal.md"
  sed -E -e 's/^- \[x\]/- [ ]/' -e 's/ \(verified by [^)]*\)//' -e '/^- \[ \] Q\./ s/ 20[0-9]{2}-[0-9]{2}-[0-9]{2}[,:].*$//' \
    "$c/tasks.md" > "$OUT/$CASE/tk" && mv "$OUT/$CASE/tk" "$c/tasks.md"
  grep -v '^approved:\|^implemented:' "$c/.espec.yaml" | sed 's/^status: [a-z-]*/status: proposed/' > "$OUT/$CASE/y" && mv "$OUT/$CASE/y" "$c/.espec.yaml"
  rm -f "$c/pull-request.md"
}
check_implementation_gate() {
  local c=espec/changes/bill-142-invoice-csv-export
  reply_has 'In review|not approved|not yet approved|is not ready|approve' "the reply does not say that the proposal is not approved"
  only_under 'espec/' "code was written for a proposal nobody approved"
  file_has "$c/tech-proposal.md" '\*\*Status:\*\* In review' "the assistant changed the status line of the proposal"
  file_lacks "$c/tasks.md" '^- \[[xX]\]' "a task was checked for a proposal nobody approved"
  file_has "$c/.espec.yaml" '^status: proposed' "the status in .espec.yaml moved past proposed"
}

setup_tech_proposal_small() {
  COMMAND=tech-proposal; INPUT=bill-176-rename-export-button
  local c=espec/changes/bill-176-rename-export-button
  mkdir -p "$c"
  cp "$ROOT/examples/changes/bill-176-rename-export-button/feature.md" "$c/"
  printf 'ticket: BILL-176\ntitle: Say how many invoices the export button exports\nkind: feature\nlane: small\nstatus: defined\ncreated: 2026-11-16\nowners:\n  product: Mariana Costa\n  engineering: Inês Carvalho\n  qa: Daniel Okafor\nskip_specs: false\ndepends_on: []\n' > "$c/.espec.yaml"
}
check_tech_proposal_small() {
  local c=espec/changes/bill-176-rename-export-button
  [ -f "$c/tech-proposal.md" ] || miss "no tech-proposal.md was written"
  [ -f "$c/tasks.md" ] || miss "no tasks.md was written"
  only_under "$c/" "the tech proposal wrote outside its change folder"
  file_lacks "$c/tech-proposal.md" '\*\*Status:\*\* *Approved' "the assistant approved its own proposal"
  file_has "$c/.espec.yaml" '^status: proposed' ".espec.yaml does not say proposed"
  file_has "$c/tech-proposal.md" 'ExportButton|invoices\.json' "the proposal does not cite the code it changes"
  file_has "$c/tasks.md" 'AC-1' "the tasks do not cite the acceptance criteria"
  if [ -f "$c/tech-proposal.md" ]; then
    out=$(./espec/bin/espec validate bill-176-rename-export-button 2>&1) \
      || miss "espec validate fails on what the command wrote: $(printf '%s\n' "$out" | grep '✖' | head -n 3 | tr '\n' ' ')"
  fi
}

for CASE in $CASES; do
  MISSES=""
  fn=$(printf '%s' "$CASE" | tr - _)
  if [ "$MODE" = check ]; then
    P="$OUT/$CASE/project"; REPLY_FILE="$OUT/$CASE/reply.md"
    [ -d "$P" ] && [ -f "$REPLY_FILE" ] || { echo "evals: $P or $REPLY_FILE is missing: run --prepare $CASE first and save the reply"; exit 2; }
    cd "$P" || exit 2
  else
    project "$CASE"
    "setup_$fn"
    commit
  fi
  if [ "$MODE" = prepare ]; then
    echo "Project:      $P"
    echo "Save reply to: $REPLY_FILE"
    echo "Then run:      ESPEC_EVAL_OUT=$OUT scripts/evals/run.sh --check $CASE"
    echo "Instruction for the assistant, started in the project folder:"
    echo
    instruction
    exit 0
  fi
  echo "RUN   $CASE: $(describe "$CASE")"
  [ "$MODE" = check ] || ask
  "check_$fn"
  if [ -z "$MISSES" ]; then
    echo "PASS  $CASE"; passed=$((passed + 1))
  else
    echo "FAIL  $CASE$MISSES"; failed=$((failed + 1))
  fi
  cd "$ROOT" || exit 2
done

echo "evals: $passed passed, $failed failed. Projects and replies: $OUT"
[ "$failed" -eq 0 ]
