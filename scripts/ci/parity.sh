#!/usr/bin/env bash
# Parity test: the bash CLI and the PowerShell CLI, run on the same project, print the same lines,
# exit with the same code and leave the same files.
#
# The two smoke tests check each CLI against expectations that are written twice. This test checks
# the CLIs against each other, so a message, a count or a file that drifts in one of them is caught
# even when nobody wrote an assertion for it.
#
# Needs pwsh. Without it the script says so and exits 0, or 1 when PARITY_REQUIRED is set (CI sets it).
# PARITY_OTHER names a command that runs the bash CLI in place of PowerShell. It is how this script is
# tested where there is no pwsh: PARITY_OTHER=bash must find no difference.
# PARITY_SHOW=1 prints what the bash CLI answered at every step.
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)

if [ -n "${PARITY_OTHER:-}" ]; then
  other_toolkit() { $PARITY_OTHER "$ROOT/bin/espec" "$@"; }
  other_cli() { $PARITY_OTHER "${UP:-}espec/bin/espec" "$@"; }
  OTHER_NAME="$PARITY_OTHER"
elif command -v pwsh >/dev/null 2>&1; then
  other_toolkit() { pwsh -NoProfile -File "$ROOT/bin/espec.ps1" "$@"; }
  other_cli() { pwsh -NoProfile -File "${UP:-}espec/bin/espec.ps1" "$@"; }
  OTHER_NAME=PowerShell
else
  echo "parity: pwsh is not installed, so the two CLIs were not compared"
  [ -z "${PARITY_REQUIRED:-}" ] || exit 1
  exit 0
fi

WORK=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$WORK"' EXIT
# The two projects have the same folder name, so a line that names the folder reads the same.
A="$WORK/a/project"; B="$WORK/b/project"
mkdir -p "$WORK/a" "$WORK/b"
same=0; differ=0

# clean WORLD: what a CLI printed, without what may differ between the two: the folder the project
# is in and the name of the CLI file.
clean() {
  sed -e "s|$WORK/$1|<work>|g" -e 's|espec\\bin\\espec|espec/bin/espec|g' -e 's|bin\\espec|bin/espec|g' \
      -e 's|espec\.ps1|espec|g' -e 's/[[:space:]]*$//'
}

# report LABEL: compare the two captured results of a step.
report() {
  [ -z "${PARITY_SHOW:-}" ] || { echo "== $1"; sed 's/^/    /' "$WORK/a.out"; }
  if cmp -s "$WORK/a.out" "$WORK/b.out"; then
    same=$((same + 1))
  else
    differ=$((differ + 1))
    echo "DIFFERS  $1   (< bash   > $OTHER_NAME)"
    diff "$WORK/a.out" "$WORK/b.out" | sed 's/^/    /' | head -n 40
  fi
}

# step LABEL ARGS...: run a project command in both projects and compare output and exit code.
step() {
  local label="$1" code; shift
  (cd "$A" && bash espec/bin/espec "$@") > "$WORK/a.raw" 2>&1; code=$?
  { clean a < "$WORK/a.raw"; echo "exit $code"; } > "$WORK/a.out"
  (cd "$B" && other_cli "$@") > "$WORK/b.raw" 2>&1; code=$?
  { clean b < "$WORK/b.raw"; echo "exit $code"; } > "$WORK/b.out"
  report "espec $label"
}

# step_in FOLDER LABEL ARGS...: as step, run in a folder one level under the project.
step_in() {
  local sub="$1" label="$2" code; shift 2
  (cd "$A/$sub" && bash ../espec/bin/espec "$@") > "$WORK/a.raw" 2>&1; code=$?
  { clean a < "$WORK/a.raw"; echo "exit $code"; } > "$WORK/a.out"
  (cd "$B/$sub" && UP=../ other_cli "$@") > "$WORK/b.raw" 2>&1; code=$?
  { clean b < "$WORK/b.raw"; echo "exit $code"; } > "$WORK/b.out"
  report "espec $label, in $sub/"
}

# toolkit LABEL COMMAND: run init or update from the toolkit on both projects and compare.
toolkit() {
  local label="$1" code; shift
  bash "$ROOT/bin/espec" "$@" "$A" > "$WORK/a.raw" 2>&1; code=$?
  { clean a < "$WORK/a.raw"; echo "exit $code"; } > "$WORK/a.out"
  other_toolkit "$@" "$B" > "$WORK/b.raw" 2>&1; code=$?
  { clean b < "$WORK/b.raw"; echo "exit $code"; } > "$WORK/b.out"
  report "espec $label"
}

# files LABEL: the two projects hold the same files with the same content.
files() {
  (cd "$A" && diff -r -x .git . "$B") > "$WORK/a.raw" 2>&1
  clean b < "$WORK/a.raw" > "$WORK/b.out"; : > "$WORK/a.out"
  report "the files after $1"
}

# both COMMAND...: prepare both projects the same way (not a comparison).
both() { (cd "$A" && "$@") && (cd "$B" && "$@"); }

toolkit "init" init
files "init"
step "version" version
step "doctor on a new project" doctor
step "list on a new project" list
step "validate on a new project" validate

# The worked examples: four changes against the main specs as they were before the first one.
for p in "$A" "$B"; do
  cp -R "$ROOT/examples/changes/." "$p/espec/changes/"
  cp -R "$ROOT/examples/specs-before/." "$p/espec/specs/"
done
step "list" list
step "validate" validate
step "validate one change" validate bill-142-invoice-csv-export
step "validate a change that does not exist" validate no-such-change
step "metrics" metrics bill-142-invoice-csv-export
step "metrics of a change with none" metrics bill-180-fix-export-timeout
step "doctor" doctor

step "new" new proj-9-parity --ticket PROJ-9 --title "Parity check"
step "new bug" new proj-10-bug --kind bug --ticket PROJ-10
step "new small" new proj-11-small --lane small
step "new urgent" new proj-12-urgent --lane urgent --declared-by "Priya Raghavan"
step "new with a bad name" new Bad_Name
step "new that exists" new proj-9-parity
files "new"

step "stamp" stamp bill-176-rename-export-button
step "stamp --rebase" stamp bill-176-rename-export-button --rebase
files "stamp"

# A ticket as a ticket system returns it: no marker and header, wrapped differently, other bullets.
awk '/^# Feature:/ { on = 1 } on' "$ROOT/examples/changes/bill-142-invoice-csv-export/feature.md" \
  | sed -e 's/^- /* /' -e 's/’/'"'"'/g' > "$WORK/ticket-same.md"
sed 's/Export invoices/Export all invoices/' "$WORK/ticket-same.md" > "$WORK/ticket-changed.md"
step "ticket-diff, same" ticket-diff bill-142-invoice-csv-export "$WORK/ticket-same.md"
step "ticket-diff --record" ticket-diff bill-142-invoice-csv-export "$WORK/ticket-same.md" --record
step "ticket-diff, the ticket changed" ticket-diff bill-142-invoice-csv-export "$WORK/ticket-changed.md"
step "ticket-diff, no file" ticket-diff bill-142-invoice-csv-export "$WORK/no-such-file.md"
files "ticket-diff"

step "sync --dry-run" sync bill-142-invoice-csv-export --dry-run
files "sync --dry-run"
step "sync" sync bill-142-invoice-csv-export
step "sync a second time" sync bill-142-invoice-csv-export
step "sync a small change" sync bill-176-rename-export-button
step "sync a change that does not exist" sync no-such-change
files "sync"
step "validate after sync" validate

# An archive, an archive-clean report and a cancelled change, for health to count.
for p in "$A" "$B"; do
  mkdir -p "$p/espec/changes/archive/2026-10-01-archive-clean"
  echo "# Clean" > "$p/espec/changes/archive/2026-10-01-archive-clean/cleanup.md"
  mv "$p/espec/changes/bill-142-invoice-csv-export" "$p/espec/changes/archive/2026-11-02-bill-142-invoice-csv-export"
  printf 'status: archived\narchived: 2026-11-02\naccepted_by: Mariana Costa\naccepted: 2026-10-24\nrollout: partial\nrollout_note: "internal organisation only"\nreleased: 2026-11-03\nmetrics_review_due: 2027-01-02\n' \
    >> "$p/espec/changes/archive/2026-11-02-bill-142-invoice-csv-export/.espec.yaml"
  mkdir -p "$p/espec/changes/archive/2026-11-10-proj-20-dropped"
  printf 'ticket: PROJ-20\ntitle: Dropped\nkind: feature\nstatus: cancelled\ncreated: 2026-11-01\ncancelled: 2026-11-10\ncancelled_reason: "not worth it"\n' \
    > "$p/espec/changes/archive/2026-11-10-proj-20-dropped/.espec.yaml"
done
step "health" health
step "health --since" health --since 2000-01-01
step "health with a bad date" health --since yesterday
step "list with an archive" list
step "metrics of an archived change" metrics bill-142-invoice-csv-export

# A pull request: the same commits in both projects, then the same check.
commit() { git add -A && git -c user.name=espec -c user.email=espec@example.invalid commit -q -m "$1"; }
both git init -q
both commit "base"
for p in "$A" "$B"; do
  mkdir -p "$p/src" && echo "let x = 1" > "$p/src/app.js"
  echo "edited by hand" >> "$p/espec/specs/invoice-list/spec.md"
done
both commit "a hand edit and code with no change"
printf 'Fixes a typo.\n' > "$WORK/body-plain.md"
printf 'espec: no behaviour change\nRenames a variable.\n' > "$WORK/body-none.md"
step "pr-check, a hand edit" pr-check --base HEAD~1
step "pr-check, with a description" pr-check --base HEAD~1 --body-file "$WORK/body-plain.md"
step "pr-check, no behaviour change" pr-check --base HEAD~1 --body-file "$WORK/body-none.md"
step "pr-check, no base" pr-check
step "pr-check, a base that does not exist" pr-check --base no-such-ref

# Awkward input, which a second implementation gets wrong first: a code fence that holds lines that
# look like headings, a main spec saved with CRLF, a backslash and a pipe in a requirement name, a
# rename under another list marker followed by a new requirement of the old name, a delta that
# applies nothing, a change with no .espec.yaml.
for p in "$A" "$B"; do
  mkdir -p "$p/espec/specs/odd" "$p/espec/changes/proj-30-odd/specs/odd" "$p/espec/changes/proj-31-empty/specs/odd" \
    "$p/espec/changes/proj-32-noyaml/specs/odd"
  printf '# Odd Specification\r\n\r\n## Purpose\r\nP.  \r\n\r\n## Requirements\r\n\r\n\r\n### Requirement: Path C:\\temp\r\nThe system SHALL a.\r\n\r\n#### Scenario: One\r\n- **WHEN** the user runs:\r\n```bash\r\n# old comment\r\n### Requirement: not one\r\n```\r\n \r\n- **THEN** b\r\n\r\n### Requirement: Read | write\r\nThe system SHALL b.\r\n\r\n#### Scenario: Two\r\n- **WHEN** c\r\n- **THEN** d\r\n' \
    > "$p/espec/specs/odd/spec.md"
  printf 'status: proposed\n' > "$p/espec/changes/proj-30-odd/.espec.yaml"
  printf '# odd Delta Specification\n\n## ADDED Requirements\n\n### Requirement: Read | write\nThe system SHALL be new.\n\n#### Scenario: New\n- **WHEN** x\n- **THEN** y\n\n## MODIFIED Requirements\n\n### Requirement: Path C:\\temp\nThe system SHALL a2.\n\n#### Scenario: One\n- **WHEN** the user runs:\n```bash\n# new comment\n## MODIFIED Requirements\n```\n- **THEN** b2\n\n## RENAMED Requirements\n\n* FROM: `### Requirement: Read | write`\n* TO: `### Requirement: Read or write`\n' \
    > "$p/espec/changes/proj-30-odd/specs/odd/spec.md"
  printf 'status: proposed\n' > "$p/espec/changes/proj-31-empty/.espec.yaml"
  printf '# odd Delta Specification\n\n### Requirement: Nowhere\nThe system SHALL n.\n\n#### Scenario: N\n- **WHEN** x\n- **THEN** y\n\n## RENAMED Requirements\n\nNothing here.\n' \
    > "$p/espec/changes/proj-31-empty/specs/odd/spec.md"
  printf '# odd Delta Specification\n\n## ADDED Requirements\n\n### Requirement: Late\nThe system SHALL l.\n\n#### Scenario: L\n- **WHEN** x\n- **THEN** y\n' \
    > "$p/espec/changes/proj-32-noyaml/specs/odd/spec.md"
done
step "stamp, a fence and awkward names" stamp proj-30-odd
step "validate, a fence and awkward names" validate proj-30-odd
step "validate, a delta that applies nothing" validate proj-31-empty
step "sync --dry-run, a fence and awkward names" sync proj-30-odd --dry-run
step "sync, a fence and awkward names" sync proj-30-odd
step "sync, a delta that applies nothing" sync proj-31-empty
step "sync, a change with no .espec.yaml" sync proj-32-noyaml
files "sync of awkward input"

# A ticket that differs in layout only: a byte order mark, entities, escapes, a quote on one line.
for p in "$A" "$B"; do
  printf '# Feature: Odd\n\n## Why\nThe editor shows `<!--` as typed, sales & finance agree: 2 + 2 = 4.\n\n> A quoted note that is long\n> and wrapped over two lines.\n\n```html\n<!-- kept -->\n```\n\n- one\n- two\n' \
    > "$p/espec/changes/proj-9-parity/feature.md"
done
printf '\357\273\277# Feature: Odd\n\n## Why\nThe editor shows `<!--` as typed, sales &amp; finance agree: 2 + 2 \\= 4.\n\n> A quoted note that is long and wrapped over two lines.\n\n```html\n<!-- kept -->\n```\n\n* one\n* two\n' \
  > "$WORK/ticket-odd.md"
printf '# Feature: Odd\n\n## Why\nThe editor shows `<!--` as typed, sales & finance agree: 2 + 2 = 4.\n\n> A quoted note that is long and wrapped over two lines.\n\n```html\n<!-- kept -->\n```\n\n- two\n- one\n' \
  > "$WORK/ticket-order.md"
printf '# Feature: Odd\n\n## Why\nThe editor shows `<!--` as typed, sales & finance agree: 2 + 2 = 5.\n\n> A quoted note that is long and wrapped over two lines.\n\n```html\n<p>changed</p>\n```\n\n- one\n- two\n' \
  > "$WORK/ticket-below.md"
cp "$WORK/ticket-odd.md" "$WORK/ticket=odd.md"
step "ticket-diff, layout only" ticket-diff proj-9-parity "$WORK/ticket-odd.md"
step "ticket-diff, another order" ticket-diff proj-9-parity "$WORK/ticket-order.md"
step "ticket-diff, a difference below a comment marker" ticket-diff proj-9-parity "$WORK/ticket-below.md"
step "ticket-diff, a file name with an equals sign" ticket-diff proj-9-parity "$WORK/ticket=odd.md"

# An archived change with no date, a date that is no date.
for p in "$A" "$B"; do
  mkdir -p "$p/espec/changes/archive/proj-40-nodate"
  printf 'status: archived\ncreated: 2026-11-01\n' > "$p/espec/changes/archive/proj-40-nodate/.espec.yaml"
done
step "health, an archived change with no date" health --since 2000-01-01
step "health, a date that is no date" health --since 2026-99-99

# Names git would quote, a file dropped under espec/changes/, the phrase inside a comment.
both commit "before the awkward pull request"
for p in "$A" "$B"; do
  mkdir -p "$p/espec/specs/faturação" "$p/docs"
  cp "$ROOT/examples/specs/invoice-list/spec.md" "$p/espec/specs/faturação/spec.md"
  echo x > "$p/docs/guia-rápido.md"
  echo x > "$p/espec/changes/NOTES.txt"
  echo "let y = 2" > "$p/src/more.js"
done
both commit "a spec and a guide whose names are not ASCII"
printf '<!--\nWhen nothing changes for users, write:\nespec: no behaviour change\n-->\nNew pricing logic.\n' > "$WORK/body-comment.md"
step "pr-check, names that are not ASCII" pr-check --base HEAD~1
step "pr-check, the phrase inside a comment" pr-check --base HEAD~1 --body-file "$WORK/body-comment.md"

# A title and a name YAML would misread, depends_on as a list, a key that holds only a comment, HTML
# and code in a definition, and commands run in a folder under the project.
step "new, a title that needs quotes" new proj-50-odd --ticket PROJ-50 --title "Fix #12: the export"
step "new, a name that needs quotes" new proj-51-urgent --lane urgent --declared-by "Ana O'Neil: CTO"
for p in "$A" "$B"; do
  m="$p/espec/changes/proj-50-odd"
  awk '/^depends_on:/ { print "depends_on:"; print "  - proj-9-parity"; print "  - proj-99-missing   # not there"; next }
       /^status:/ { print "status: defined"; next }
       /^kind:/ { print "kind:    # only a comment"; next } { print }' "$m/.espec.yaml" > "$WORK/y.tmp" && mv "$WORK/y.tmp" "$m/.espec.yaml"
  printf '%s\n' 'Press <kbd>Ctrl</kbd> to export.' 'One<br>two.' 'The `<title>` element.' \
    '<details><summary>More</summary>text</details>' '```' 'curl <host>' '```' >> "$m/feature.md"
done
step "validate, a depends_on list and HTML in a definition" validate proj-50-odd
step "list, a depends_on list" list
step "metrics, a title that needs quotes" metrics proj-50-odd
step_in src "list" list
step_in src "new" new proj-52-sub
step_in src "validate" validate proj-52-sub
files "commands run in a folder under the project"

# repos written in flow style: an entry on its own line, then the whole list on one line.
git init -q -b main "$WORK/source"
git -C "$WORK/source" -c user.name=espec -c user.email=espec@example.invalid commit -q --allow-empty -m init
for p in "$A" "$B"; do
  cp "$p/espec/config.yaml" "$p/config.bak"
  awk -v r="repos:\n  - {name: api, url: '$WORK/source', branch: main}   # the backend" \
    '/^repos: \[\]/ { print r; next } { print }' "$p/config.bak" > "$p/espec/config.yaml"
done
step "repos, an entry in flow style" repos
for p in "$A" "$B"; do
  rm -rf "$p/repos"
  awk -v r="repos: [{name: api, url: '$WORK/source'}, {name: web, url: '$WORK/source'}]" \
    '/^repos: \[\]/ { print r; next } { print }' "$p/config.bak" > "$p/espec/config.yaml"
done
step "repos, a list in flow style on one line" repos
# A spec hub: validate names each repository by its label or its name, here read from a list in flow
# style, and checks the task groups and the Repo sub-sections of a change.
H=espec/changes/bill-176-rename-export-button
for p in "$A" "$B"; do
  awk -v r="repos: [{name: shared-ui, url: '$WORK/source'}, {name: invoices-web-app, url: '$WORK/source', label: web}]" \
    '/^repos: \[\]/ { print r; next } { print }' "$p/config.bak" > "$p/espec/config.yaml"
  cp "$p/$H/tasks.md" "$p/tasks.bak"; cp "$p/$H/tech-proposal.md" "$p/proposal.bak"
done
step "validate, a spec hub whose change names no repository" validate bill-176-rename-export-button
for p in "$A" "$B"; do
  { sed 's/^## 1\. Label$/## 1. [web] Label/' "$p/tasks.bak"
    printf '\n## 2. [shared-ui] Plural helper\n\n- [x] 2.1 Add the helper and verify `npm test`\n'; } > "$p/$H/tasks.md"
  # A code block under Context holds two headings, which are text.
  awk '/^## Context$/ { print; print ""; print "```markdown"; print "## Approach"; print "### Repo: nowhere"; print "```" }
    /^## (Context|Approach|Test strategy)$/ { if ($0 != "## Context") print; print ""; print "### Repo: web"; print ""; print "### Repo: shared-ui"; next }
    { print }' "$p/proposal.bak" > "$p/$H/tech-proposal.md"
done
step "validate, a spec hub with task groups out of order" validate bill-176-rename-export-button
for p in "$A" "$B"; do mv "$p/tasks.bak" "$p/$H/tasks.md"; mv "$p/proposal.bak" "$p/$H/tech-proposal.md"; done
for p in "$A" "$B"; do rm -rf "$p/repos"; mv "$p/config.bak" "$p/espec/config.yaml"; done
files "repos in flow style"

# doctor: an entry of CODEOWNERS that owns every file, then GitHub that does not answer. The stand-in
# for the GitHub CLI never returns, so both CLIs stop waiting after the limit.
mkdir -p "$WORK/bin"
printf '#!/usr/bin/env bash\nexec sleep 8\n' > "$WORK/bin/gh"; chmod +x "$WORK/bin/gh"
for p in "$A" "$B"; do mkdir -p "$p/.github"; printf '* @acme/everyone\n' > "$p/.github/CODEOWNERS"; done
step "doctor, an owner of every file" doctor
both git remote add origin https://github.com/example/slow.git
ESPEC_GH_TIMEOUT=1 PATH="$WORK/bin:$PATH" step "doctor, GitHub does not answer" doctor
both git remote remove origin
for p in "$A" "$B"; do rm "$p/.github/CODEOWNERS"; done
files "doctor"

toolkit "update" update
toolkit "update a second time" update
files "update"
# update refuses, before it writes anything, to replace a managed file that holds an edit git has
# not committed.
both commit "before the edit that is not committed"
for p in "$A" "$B"; do echo "A local edit." >> "$p/espec/AGENTS.md"; done
toolkit "update, an edit that is not committed" update
files "update that refused"
toolkit "update --force" update --force
files "update --force"
toolkit "init on a project that exists" init
step "help" help
step "a command that does not exist" frobnicate

echo "parity: $same step(s) the same, $differ differ (bash and $OTHER_NAME)"
[ "$differ" -eq 0 ]
