#!/usr/bin/env bash
# Smoke test for the bash CLI: every command, the worked examples, and the pull request step of the
# validate workflow.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
WORK=$(mktemp -d)
EXTRA=$(mktemp -d)
trap 'rm -rf "$WORK" "$WORK.bin" "$WORK.sub" "$WORK.full" "$EXTRA"' EXIT
# newproj NAME: a fresh project under $EXTRA, and the working directory moves there.
newproj() { P="$EXTRA/$1"; "$ROOT/bin/espec" init "$P" >/dev/null; cd "$P"; }
no() { echo "$*"; exit 1; }

bash -n "$ROOT/template/espec/bin/espec"

"$ROOT/bin/espec" init "$WORK" >/dev/null
test -x "$WORK/espec/bin/espec"
test -f "$WORK/.github/workflows/espec-validate.yml"
python3 -m json.tool "$WORK/.diffcompass.json" >/dev/null
python3 -m json.tool "$WORK/espec/templates/code-repo.diffcompass.json" >/dev/null
[ "$(ls "$WORK/.github/prompts" | wc -l)" -eq 11 ] || { echo "expected 11 prompt files"; exit 1; }
# Every prompt file has a command wrapper for GitHub Copilot CLI and Claude Code.
for p in "$WORK"/.github/prompts/espec-*.prompt.md; do
  n=$(basename "$p" .prompt.md)
  grep -q "^disable-model-invocation: true$" "$WORK/.claude/commands/$n.md" \
    || { echo "expected .claude/commands/$n.md with disable-model-invocation"; exit 1; }
done
[ "$(ls "$WORK/.claude/commands" | wc -l)" -eq 11 ] || { echo "expected 11 command wrappers"; exit 1; }
# Codex, Cursor, Claude Code and Gemini CLI find espec through the root files they read on their own.
for f in AGENTS.md CLAUDE.md GEMINI.md; do
  cmp -s "$WORK/espec/templates/agent-entry.md" "$WORK/$f" || { echo "expected init to create $f with the espec block"; exit 1; }
done

cd "$WORK"

# doctor passes on a fresh project, says what is still to fill in, and fails on a missing file.
./espec/bin/espec doctor | grep 'project.md still holds the template text' >/dev/null
./espec/bin/espec doctor | grep 'tickets.system is jira' >/dev/null
# A new project moves no ticket until the team turns the moves on.
./espec/bin/espec doctor | grep 'tickets.move is disabled' >/dev/null \
  || { echo "expected a new project to start with tickets.move: disabled"; exit 1; }
./espec/bin/espec doctor | grep 'feature_flags.removal_ticket is enabled' >/dev/null
./espec/bin/espec doctor | grep 'analytics.follow_up is disabled' >/dev/null
./espec/bin/espec doctor | grep 'ai.allowed is empty: any assistant the organisation approved' >/dev/null
mv espec/templates/tasks.md tasks.md.away
if ./espec/bin/espec doctor >/dev/null; then echo "expected doctor to fail on a missing template"; exit 1; fi
mv tasks.md.away espec/templates/tasks.md

# CODEOWNERS: GitHub reads .github/CODEOWNERS first. A placeholder owner, or an espec path with no
# owner, requests no review, so doctor names it. With the GitHub CLI signed in and origin on GitHub,
# doctor also reports the errors GitHub finds in the file; when the call fails it says nothing more.
mkdir -p .github
printf '/espec/ @acme/root-owners\n' > CODEOWNERS
printf '%s\n' '/espec/changes/**/tech-proposal.md @acme/TODO-spec-maintainers   # tech leads' \
  '/espec/specs/ <tech-leads> @acme/architects' '/espec/AGENTS.md' > .github/CODEOWNERS
out=$(./espec/bin/espec doctor)
for want in '.github/CODEOWNERS line 1: @acme/TODO-spec-maintainers is a placeholder' \
    '.github/CODEOWNERS line 2: <tech-leads> is a placeholder' '.github/CODEOWNERS line 3: /espec/AGENTS.md has no owner'; do
  printf '%s\n' "$out" | grep -F "$want" >/dev/null || { echo "expected doctor to report: $want"; exit 1; }
done
if printf '%s\n' "$out" | grep -F 'names owners for espec paths' >/dev/null; then
  echo "expected no pass for CODEOWNERS with placeholder owners"; exit 1
fi
printf '/espec/ @acme/tech-leads\n' > .github/CODEOWNERS
./espec/bin/espec doctor | grep -F '.github/CODEOWNERS names owners for espec paths' >/dev/null
# An entry that owns every file owns the espec paths too. /* owns the files of the root only.
printf '* @acme/everyone\n' > .github/CODEOWNERS
./espec/bin/espec doctor | grep -F '.github/CODEOWNERS names owners for espec paths' >/dev/null \
  || { echo "expected doctor to accept an owner of every file in CODEOWNERS"; exit 1; }
printf '* @acme/TODO-everyone\n' > .github/CODEOWNERS
./espec/bin/espec doctor | grep -F '.github/CODEOWNERS line 1: @acme/TODO-everyone is a placeholder' >/dev/null \
  || { echo "expected doctor to name a placeholder that owns every file"; exit 1; }
printf '/* @acme/everyone\n' > .github/CODEOWNERS
./espec/bin/espec doctor | grep -F '.github/CODEOWNERS names no owner for espec paths' >/dev/null \
  || { echo "expected doctor not to read /* as an owner of espec paths"; exit 1; }
printf '/espec/ @acme/tech-leads\n' > .github/CODEOWNERS
# A stand-in for the GitHub CLI answers for example/hub only, in the format of the --jq filter.
mkdir -p "$WORK.bin"
cat > "$WORK.bin/gh" <<'EOF'
#!/usr/bin/env bash
case "$1:$4" in
  auth:*) exit 0 ;;
  api:repos/example/hub/codeowners/errors)
    echo '.github/CODEOWNERS on the default branch: Unknown owner on line 1: make sure the team @acme/tech-leads exists' ;;
  api:repos/example/slow/codeowners/errors) exec sleep 8 ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$WORK.bin/gh"
git init -q -b main . && git remote add origin https://github.com/example/hub.git
PATH="$WORK.bin:$PATH" ./espec/bin/espec doctor \
  | grep -F 'GitHub finds an error in .github/CODEOWNERS on the default branch: Unknown owner on line 1' >/dev/null \
  || { echo "expected doctor to report the errors GitHub finds in CODEOWNERS"; exit 1; }
git remote set-url origin git@github.com:example/offline.git
if PATH="$WORK.bin:$PATH" ./espec/bin/espec doctor | grep -F 'GitHub finds' >/dev/null; then
  echo "expected doctor to say nothing about GitHub when the call fails"; exit 1
fi
# GitHub that does not answer: doctor stops waiting, says so and goes on.
git remote set-url origin https://github.com/example/slow.git
start=$SECONDS
out=$(ESPEC_GH_TIMEOUT=1 PATH="$WORK.bin:$PATH" ./espec/bin/espec doctor)
printf '%s\n' "$out" | grep -F 'GitHub did not answer (waited 1 s): the CODEOWNERS file of the default branch was not checked' >/dev/null \
  || { echo "expected doctor to say that GitHub did not answer"; exit 1; }
[ $((SECONDS - start)) -lt 6 ] || { echo "expected doctor to stop waiting for GitHub after the limit"; exit 1; }
rm -rf .git .github/CODEOWNERS CODEOWNERS "$WORK.bin"

# A fresh change is a draft: only .espec.yaml is checked. Once it says defined, the placeholders
# left from the template fail validation.
./espec/bin/espec new proj-1-smoke --ticket PROJ-1 --title "Smoke" >/dev/null
grep -q '^status: draft' espec/changes/proj-1-smoke/.espec.yaml
./espec/bin/espec validate proj-1-smoke >/dev/null
sed 's/^status: draft/status: defined/' espec/changes/proj-1-smoke/.espec.yaml > espec.yaml.new
mv espec.yaml.new espec/changes/proj-1-smoke/.espec.yaml
if ./espec/bin/espec validate proj-1-smoke >/dev/null; then
  echo "expected validate to fail on a defined change that still holds placeholders"; exit 1
fi
rm -rf espec/changes/proj-1-smoke

# init records the toolkit version and licence in the project.
cmp -s "$ROOT/VERSION" espec/.toolkit-version || { echo "init did not record the toolkit version"; exit 1; }
cmp -s "$ROOT/LICENSE.md" espec/LICENSE.md || { echo "init did not copy the licence"; exit 1; }
./espec/bin/espec version | grep "v$(cat "$ROOT/VERSION")" >/dev/null

# A bug change starts from the bug template.
./espec/bin/espec new proj-2-bug --kind bug >/dev/null
grep -q '^# Bug:' espec/changes/proj-2-bug/feature.md
grep -q '^kind: bug' espec/changes/proj-2-bug/.espec.yaml
rm -rf espec/changes/proj-2-bug

# The worked bug report validates as a bug: steps to reproduce, no use cases or edge cases.
cp -R "$ROOT/examples/changes/bill-171-fix-jpy-amounts-in-export" espec/changes/
./espec/bin/espec validate bill-171-fix-jpy-amounts-in-export >/dev/null
# The same report is not a valid feature definition: without kind: bug, validate asks for use cases.
sed 's/^kind: bug$/kind: feature/' espec/changes/bill-171-fix-jpy-amounts-in-export/.espec.yaml > espec.yaml.new
mv espec.yaml.new espec/changes/bill-171-fix-jpy-amounts-in-export/.espec.yaml
if ./espec/bin/espec validate bill-171-fix-jpy-amounts-in-export >/dev/null; then
  echo "expected validate to ask a feature for use cases and edge cases"; exit 1
fi
# In the small lane the same text is a valid short definition: Why, What, Out of scope, Acceptance criteria.
echo "lane: small" >> espec/changes/bill-171-fix-jpy-amounts-in-export/.espec.yaml
./espec/bin/espec validate bill-171-fix-jpy-amounts-in-export >/dev/null
rm -rf espec/changes/bill-171-fix-jpy-amounts-in-export

# depends_on must name a change that exists, active or archived.
cp -R "$ROOT/examples/changes/bill-171-fix-jpy-amounts-in-export" espec/changes/
echo "depends_on: [no-such-change]" >> espec/changes/bill-171-fix-jpy-amounts-in-export/.espec.yaml
if ./espec/bin/espec validate bill-171-fix-jpy-amounts-in-export >/dev/null; then
  echo "expected validate to fail on a dependency that does not exist"; exit 1
fi
mkdir -p espec/changes/archive/2026-01-15-proj-5-dep espec/changes/proj-6-dep
sed 's/^depends_on: .*/depends_on: [proj-5-dep, "proj-6-dep"]/' espec/changes/bill-171-fix-jpy-amounts-in-export/.espec.yaml > espec.yaml.new
mv espec.yaml.new espec/changes/bill-171-fix-jpy-amounts-in-export/.espec.yaml
./espec/bin/espec validate bill-171-fix-jpy-amounts-in-export >/dev/null
# list names the dependencies, and the archived changes that are not live for everyone yet.
printf 'status: archived\nrollout: partial\nrollout_note: "flag on for staff"\n' > espec/changes/archive/2026-01-15-proj-5-dep/.espec.yaml
./espec/bin/espec list | grep 'bill-171-fix-jpy-amounts-in-export.*needs proj-5-dep' >/dev/null
./espec/bin/espec list | grep '2026-01-15-proj-5-dep.*partial.*flag on for staff' >/dev/null
rm -rf espec/changes/bill-171-fix-jpy-amounts-in-export espec/changes/archive/2026-01-15-proj-5-dep espec/changes/proj-6-dep

# The small lane starts from the short definition template.
./espec/bin/espec new proj-3-small --lane small >/dev/null
grep -q '^lane: small' espec/changes/proj-3-small/.espec.yaml
if grep -q '^## Use cases' espec/changes/proj-3-small/feature.md; then
  echo "expected the short definition in the small lane"; exit 1
fi
rm -rf espec/changes/proj-3-small

# The urgent lane names who declared it, holds only .espec.yaml until the paper is written,
# and fails validation once the paper is overdue.
if ./espec/bin/espec new proj-4-urgent --lane urgent >/dev/null 2>&1; then
  echo "expected --lane urgent to need --declared-by"; exit 1
fi
./espec/bin/espec new proj-4-urgent --kind bug --lane urgent --declared-by "Priya Raghavan" >/dev/null
[ "$(ls -A espec/changes/proj-4-urgent)" = .espec.yaml ] || { echo "expected only .espec.yaml in an urgent change"; exit 1; }
grep -Eq '^catch_up_by: [0-9]{4}-[0-9]{2}-[0-9]{2}$' espec/changes/proj-4-urgent/.espec.yaml
grep -q '^declared_by: Priya Raghavan$' espec/changes/proj-4-urgent/.espec.yaml
./espec/bin/espec validate proj-4-urgent >/dev/null
./espec/bin/espec list | grep 'proj-4-urgent.*urgent, paper due' >/dev/null
sed 's/^catch_up_by: .*/catch_up_by: 2000-01-01/' espec/changes/proj-4-urgent/.espec.yaml > espec.yaml.new
mv espec.yaml.new espec/changes/proj-4-urgent/.espec.yaml
if ./espec/bin/espec validate proj-4-urgent >/dev/null; then
  echo "expected validate to fail on an overdue urgent change"; exit 1
fi
rm -rf espec/changes/proj-4-urgent

# The worked example must pass against the main specs it was written for (its delta is stamped)...
cp -R "$ROOT/examples/changes/bill-142-invoice-csv-export" espec/changes/
cp -R "$ROOT/examples/specs-before/." espec/specs/
./espec/bin/espec validate
./espec/bin/espec list | grep 'bill-142-invoice-csv-export.*implemented' >/dev/null

# ...and fail once another change edits the same requirement in the main spec, until it is rebased.
LIST=espec/specs/invoice-list/spec.md
sed 's/^- \*\*THEN\*\* the toolbar offers New invoice and Send reminders$/&, in that order/' "$LIST" > "$LIST.new"
mv "$LIST.new" "$LIST"
if ./espec/bin/espec validate >/dev/null; then echo "expected validate to catch the changed base"; exit 1; fi
if ./espec/bin/espec stamp bill-142-invoice-csv-export >/dev/null; then echo "expected stamp to refuse without --rebase"; exit 1; fi
./espec/bin/espec stamp bill-142-invoice-csv-export --rebase >/dev/null
./espec/bin/espec validate >/dev/null

# Implementation on an unapproved proposal fails.
TP=espec/changes/bill-142-invoice-csv-export/tech-proposal.md
cp "$TP" "$TP.bak"
sed 's/\*\*Status:\*\* Approved/**Status:** In review/' "$TP.bak" > "$TP"
if ./espec/bin/espec validate >/dev/null; then echo "expected validate to fail on an unapproved proposal"; exit 1; fi
mv "$TP.bak" "$TP"

# Long tables are read to the end. A reader that stopped at the first match made validate report ids
# that are in the Traceability table as missing, and stop halfway through a long review table.
cp "$TP" "$TP.bak"
awk '{ print } /^\| UC-1, AC-1 \|/ || /^\| FT-1 \| Overridden \|/ {
  for (i = 1; i <= 3000; i++) print "| filler " i " | a row long enough that the table takes many writes | - |" }' "$TP.bak" > "$TP"
out=$(./espec/bin/espec validate bill-142-invoice-csv-export) \
  || { printf '%s\n' "$out" | grep '✖'; echo "expected a change with long tables to validate"; exit 1; }
mv "$TP.bak" "$TP"

# A forced note needs an Accepted or Overridden verdict, and an override needs a reason; naming it is not enough.
cp "$TP" "$TP.bak"
expect_ft() {
  sed "s/^| FT-1 | Overridden | .*/$1/" "$TP.bak" > "$TP"
  if out=$(./espec/bin/espec validate); then echo "expected validate to fail on: $1"; exit 1; fi
  printf '%s\n' "$out" | grep -F "FT-1 $2 in Forced technical notes review" >/dev/null \
    || { echo "expected 'FT-1 $2' for: $1"; exit 1; }
}
expect_ft 'FT-1 was discussed with product.' 'has no row'
expect_ft '| FT-1 | To be decided | Pending |' 'has no Accepted or Overridden verdict'
expect_ft '| FT-1 | Overridden | |' 'is Overridden without a reason'
sed 's/^| FT-1 | Overridden | .*/| FT-1 | **Accepted** | |/' "$TP.bak" > "$TP"
./espec/bin/espec validate >/dev/null
mv "$TP.bak" "$TP"

# pull-request.md needs every section once a change is implemented, Security validation included.
PR=espec/changes/bill-142-invoice-csv-export/pull-request.md
cp "$PR" "$PR.bak"
grep -v '^## Security validation' "$PR.bak" > "$PR"
if out=$(./espec/bin/espec validate); then echo "expected validate to fail without the Security validation section"; exit 1; fi
printf '%s\n' "$out" | grep -F "pull-request.md: missing section(s): '## Security validation'" >/dev/null \
  || { echo "expected the missing Security validation section to be named"; exit 1; }
mv "$PR.bak" "$PR"

# A feature says whether it is released behind a feature flag. An Analytics section that still says
# Requested holds the change: the definition waits for the Analytics team, unless the ticket says
# otherwise. A missing answer is a warning, also when the project turned the follow-up on.
FD=espec/changes/bill-142-invoice-csv-export/feature.md
./espec/bin/espec validate | grep -F 'feature.md: Feature flag is answered' >/dev/null
cp "$FD" "$FD.bak"
printf '\n## Analytics\n**Analytics ticket:** ANA-45 · **Status:** Requested\n' >> "$FD"
if out=$(./espec/bin/espec validate); then echo "expected validate to hold a definition that waits for analytics"; exit 1; fi
printf '%s\n' "$out" | grep -F 'feature.md: Analytics is Requested' >/dev/null \
  || { echo "expected the waiting Analytics section to be named"; exit 1; }
sed 's/\*\*Status:\*\* Requested/**Status:** In parallel. Mariana Costa: the renewals cannot wait/' "$FD" > "$FD.new"
mv "$FD.new" "$FD"
./espec/bin/espec validate | grep -F 'feature.md: Analytics is In parallel' >/dev/null
grep -v '^- \*\*Required:\*\*' "$FD.bak" > "$FD"
cp espec/config.yaml config.bak
sed 's/^  follow_up: disabled/  follow_up: enabled/' config.bak > espec/config.yaml
out=$(./espec/bin/espec validate)
printf '%s\n' "$out" | grep -F "'## Feature flag' does not say whether a flag is required" >/dev/null \
  || { echo "expected a warning for a definition with no feature flag answer"; exit 1; }
printf '%s\n' "$out" | grep -F "analytics.follow_up is enabled and there is no '## Analytics' section" >/dev/null \
  || { echo "expected a warning for a missing Analytics section when the follow-up is on"; exit 1; }
./espec/bin/espec doctor | grep 'analytics.follow_up is enabled' >/dev/null
./espec/bin/espec doctor | grep 'analytics.template is espec/templates/analytics-ticket.md' >/dev/null
# A project turns ticket moves on, and a config from before the setting existed (no tickets.move
# line) still means enabled. A key under tickets.columns that espec does not know is a warning: its
# name would never be used. So is an analytics template that is not there.
grep -v '^  move: disabled' config.bak > espec/config.yaml
./espec/bin/espec doctor | grep -F 'tickets.move is enabled' >/dev/null \
  || { echo "expected a config with no tickets.move line to mean enabled"; exit 1; }
sed -e 's/^  move: disabled/  move: enabled/' -e 's/^      further_discovery:/      further_discovry:/' \
    -e 's/^    archive:/    arhive:/' -e 's/^  follow_up: disabled/  follow_up: enabled/' \
    -e 's|^  template: espec/templates/analytics-ticket.md|  template: docs/analytics.md|' \
    -e 's|^  template: espec/templates/flag-removal-ticket.md|  template: docs/flag.md|' config.bak > espec/config.yaml
out=$(./espec/bin/espec doctor)
printf '%s\n' "$out" | grep -F 'tickets.move is enabled' >/dev/null \
  || { echo "doctor did not read tickets.move: enabled"; exit 1; }
printf '%s\n' "$out" | grep -F "has 'assess.further_discovry'" >/dev/null \
  || { echo "expected a warning for an unknown key under tickets.columns"; exit 1; }
printf '%s\n' "$out" | grep -F "has 'arhive'" >/dev/null \
  || { echo "expected a warning for an unknown command under tickets.columns"; exit 1; }
if printf '%s\n' "$out" | grep -F "has 'assess.started'" >/dev/null; then
  echo "a known key under tickets.columns is not a warning"; exit 1
fi
printf '%s\n' "$out" | grep -F "analytics.template in espec/config.yaml is 'docs/analytics.md'" >/dev/null \
  || { echo "expected a warning for an analytics template that does not exist"; exit 1; }
# A change that created a feature flag leaves a ticket for removing it, unless the project says no.
printf '%s\n' "$out" | grep -F "feature_flags.template in espec/config.yaml is 'docs/flag.md'" >/dev/null \
  || { echo "expected a warning for a flag removal template that does not exist"; exit 1; }
sed 's/^  removal_ticket: enabled/  removal_ticket: disabled/' config.bak > espec/config.yaml
./espec/bin/espec doctor | grep 'feature_flags.removal_ticket is disabled' >/dev/null
# ai.allowed is read as a flow list or a block list. A name espec does not know is a warning.
sed 's/^  allowed: \[\]/  allowed: [github-copilot, "codex", copilt]   # engineering/' config.bak > espec/config.yaml
out=$(./espec/bin/espec doctor)
printf '%s\n' "$out" | grep -F 'ai.allowed: github-copilot, codex, copilt' >/dev/null \
  || { echo "doctor did not read ai.allowed as a flow list"; exit 1; }
printf '%s\n' "$out" | grep -F "ai.allowed in espec/config.yaml has 'copilt'" >/dev/null \
  || { echo "expected a warning for an unknown name in ai.allowed"; exit 1; }
if printf '%s\n' "$out" | grep -F "has 'codex'" >/dev/null; then echo "a known assistant is not a warning"; exit 1; fi
sed -e 's/^  allowed: \[\]/  allowed:/' -e 's/^  #  - claude-code/    - claude-code   # developers/' \
    -e 's/^  #  - m365-copilot/    - m365-copilot/' config.bak > espec/config.yaml
./espec/bin/espec doctor | grep -F 'ai.allowed: claude-code, m365-copilot' >/dev/null \
  || { echo "doctor did not read ai.allowed as a block list"; exit 1; }
mv config.bak espec/config.yaml
mv "$FD.bak" "$FD"

# Success metrics are written so an automation can read them after release. The worked example passes,
# and espec metrics prints them as JSON, for an active change and for an archived one by its short name.
./espec/bin/espec validate | grep -F 'feature.md: Success metrics can be read by an automation' >/dev/null
out=$(./espec/bin/espec metrics bill-142-invoice-csv-export)
for want in '"id": "SM-1"' '"target": ">= 60%"' '"id": "GM-1"' '"must_stay": "<= 1.5s"' \
    '"design": "Staged rollout"' '"feature_flag_required": "Yes"' '"kpi": "Support contacts per 100 active organisations"'; do
  printf '%s\n' "$out" | grep -F "$want" >/dev/null || { echo "espec metrics lacks $want"; exit 1; }
done
if command -v python3 >/dev/null 2>&1; then printf '%s\n' "$out" | python3 -c 'import json, sys; json.load(sys.stdin)'; fi
mkdir -p espec/changes/archive
cp -R espec/changes/bill-142-invoice-csv-export espec/changes/archive/2026-12-01-bill-142-invoice-csv-export
printf 'released: 2026-12-01\nmetrics_review_due: 2027-03-31\n' >> espec/changes/archive/2026-12-01-bill-142-invoice-csv-export/.espec.yaml
rm -rf espec/changes/bill-142-invoice-csv-export
./espec/bin/espec metrics bill-142-invoice-csv-export | grep -F '"released": "2026-12-01"' >/dev/null \
  || { echo "espec metrics did not read the archived change"; exit 1; }
mv espec/changes/archive/2026-12-01-bill-142-invoice-csv-export espec/changes/bill-142-invoice-csv-export
# A metric an automation cannot read fails validate and espec metrics, which names it.
cp "$FD" "$FD.bak"
sed -e 's/^- \*\*Target:\*\* >= 60%/- **Target:** sixty percent/' -e 's/^- \*\*Required:\*\* Yes/- **Required:** No/' "$FD.bak" > "$FD"
if out=$(./espec/bin/espec validate); then echo "expected validate to fail on a target that is not a comparison"; exit 1; fi
printf '%s\n' "$out" | grep -F "SM-1: Target 'sixty percent' is not a comparison" >/dev/null \
  || { echo "expected the unreadable target to be named"; exit 1; }
printf '%s\n' "$out" | grep -F 'Experiment: a staged rollout needs Feature flag Required: Yes' >/dev/null \
  || { echo "expected a staged rollout without a flag to be named"; exit 1; }
if err=$(./espec/bin/espec metrics bill-142-invoice-csv-export 2>&1 >/dev/null); then echo "expected espec metrics to fail"; exit 1; fi
printf '%s\n' "$err" | grep -F "bill-142-invoice-csv-export: SM-1: Target 'sixty percent'" >/dev/null \
  || { echo "expected espec metrics to name the unreadable target"; exit 1; }
# Free-text metrics, written before the format, are a warning.
awk '/^## Success metrics/ { print; print ""; print "- 60% of finance users export within 60 days."; skip = 1; next }
     /^## / { skip = 0 } !skip' "$FD.bak" > "$FD"
./espec/bin/espec validate | grep -F "'## Success metrics' has no '### SM-n' entries" >/dev/null
mv "$FD.bak" "$FD"

# After the archive the main specs hold the delta's text, which counts as already applied.
rm -rf espec/specs/*
cp -R "$ROOT/examples/specs/." espec/specs/
./espec/bin/espec validate >/dev/null

# The small-lane example is one pull request: the short definition, the short proposal, a delta stamped
# against the specs as the archive of BILL-142 left them, the tasks and the description.
cp -R "$ROOT/examples/changes/bill-176-rename-export-button" espec/changes/
./espec/bin/espec validate bill-176-rename-export-button >/dev/null
./espec/bin/espec list | grep 'bill-176-rename-export-button.*implemented.*small' >/dev/null
# Until the reviewer sets the status line to Approved, validate fails it: that is the gate.
SP=espec/changes/bill-176-rename-export-button/tech-proposal.md
cp "$SP" "$SP.bak"
sed 's/\*\*Status:\*\* Approved/**Status:** In review/' "$SP.bak" > "$SP"
if out=$(./espec/bin/espec validate bill-176-rename-export-button); then
  echo "expected validate to hold the small-lane example until it is approved"; exit 1
fi
printf '%s\n' "$out" | grep -F "status line must be Approved" >/dev/null \
  || { echo "expected the small-lane example to fail on the status line"; exit 1; }
mv "$SP.bak" "$SP"
# In a spec hub every task group but QA verification starts with the repository it changes, by its
# label or, without one, its name, and the proposal has a ### Repo: sub-section for that repository in
# each section that takes one. Groups out of the order of repos: are a warning.
ST=espec/changes/bill-176-rename-export-button/tasks.md
cp espec/config.yaml config.bak; cp "$ST" "$ST.bak"; cp "$SP" "$SP.bak"
awk -v b="repos:\n  - name: shared-ui\n    url: https://example.com/shared-ui.git\n  - name: invoices-web-app\n    url: https://example.com/invoices-web-app.git\n    label: web" \
  '/^repos: \[\]/ { print b; next } { print }' config.bak > espec/config.yaml
if out=$(./espec/bin/espec validate bill-176-rename-export-button); then echo "expected validate to apply the spec hub conventions"; exit 1; fi
for want in "Spec hub: shared-ui, web" "group '1. Label' does not start with the [<repository>] it changes (shared-ui, web)" \
    "no '### Repo: <repository>' sub-section: in a spec hub, Context, Approach and Test strategy have one"; do
  printf '%s\n' "$out" | grep -F "$want" >/dev/null || { echo "expected validate to report: $want"; exit 1; }
done
sed 's/^## 1\. Label$/## 1. [web] Label/' "$ST.bak" > "$ST"
awk '/^## (Context|Approach|Test strategy)$/ { print; print ""; print "### Repo: web"; next } { print }' "$SP.bak" > "$SP"
./espec/bin/espec validate bill-176-rename-export-button >/dev/null || { echo "expected the hub conventions to pass"; exit 1; }
sed 's/^## 1\. Label$/## 1. [invoices-web-app] Label/' "$ST.bak" > "$ST"
if out=$(./espec/bin/espec validate bill-176-rename-export-button); then echo "expected validate to ask for the label"; exit 1; fi
printf '%s\n' "$out" | grep -F "names invoices-web-app by its name: use its label, web" >/dev/null \
  || { echo "expected validate to name the label of a labelled repository"; exit 1; }
{ sed 's/^## 1\. Label$/## 1. [web] Label/' "$ST.bak"; printf '\n## 2. [shared-ui] Plural helper\n\n- [x] 2.1 Add the helper and verify `npm test`\n'; } > "$ST"
if out=$(./espec/bin/espec validate bill-176-rename-export-button); then echo "expected a Repo sub-section for shared-ui"; exit 1; fi
printf '%s\n' "$out" | grep -F "'## Approach' has no '### Repo:' sub-section for: shared-ui" >/dev/null \
  || { echo "expected the missing Repo sub-section to be named"; exit 1; }
awk '/^## (Context|Approach|Test strategy)$/ { print; print ""; print "### Repo: web"; print ""; print "### Repo: shared-ui"; next } { print }' "$SP.bak" > "$SP"
out=$(./espec/bin/espec validate bill-176-rename-export-button) || { echo "expected groups out of order to be a warning only"; exit 1; }
printf '%s\n' "$out" | grep -F "group '2. [shared-ui] Plural helper' comes after a group for web" >/dev/null \
  || { echo "expected a warning for task groups out of the order of repos:"; exit 1; }
# A heading inside a code block is text: it names no repository and ends no section.
awk '/^## Context$/ { print; print ""; print "```markdown"; print "## Approach"; print "### Repo: nowhere"; print "```" }
  /^## (Context|Approach|Test strategy)$/ { if ($0 != "## Context") print; print ""; print "### Repo: web"; print ""; print "### Repo: shared-ui"; next }
  { print }' "$SP.bak" > "$SP"
out=$(./espec/bin/espec validate bill-176-rename-export-button) \
  || { printf '%s\n' "$out" | grep '✖'; echo "expected a Repo heading inside a code block to be read as text"; exit 1; }
# A label is read from an entry written in flow style too.
awk -v b="repos: [{name: shared-ui, url: https://example.com/shared-ui.git}, {name: invoices-web-app, url: https://example.com/invoices-web-app.git, label: web}]" \
  '/^repos: \[\]/ { print b; next } { print }' config.bak > espec/config.yaml
out=$(./espec/bin/espec validate bill-176-rename-export-button) \
  || { printf '%s\n' "$out" | grep '✖'; echo "expected a label written in flow style to be read"; exit 1; }
printf '%s\n' "$out" | grep -F "Spec hub: shared-ui, web" >/dev/null \
  || { echo "expected validate to name a repository by a label written in flow style"; exit 1; }
mv config.bak espec/config.yaml
rm -rf espec/changes/bill-176-rename-export-button

# The urgent-lane example is the record written after the fix: a bug report, the short proposal and
# the tasks, with no delta and no pull-request.md. Its date has passed, so validate fails it on the
# deadline alone and says what is late. With the date ahead the record is valid.
cp -R "$ROOT/examples/changes/bill-180-fix-export-timeout" espec/changes/
UM=espec/changes/bill-180-fix-export-timeout/.espec.yaml
if out=$(./espec/bin/espec validate bill-180-fix-export-timeout); then
  echo "expected validate to fail the urgent example on its date"; exit 1
fi
printf '%s\n' "$out" | grep -F "The record is written: get it approved and close it with /espec-archive bill-180-fix-export-timeout" >/dev/null \
  || { echo "expected the overdue urgent example to point to the archive"; exit 1; }
printf '%s\n' "$out" | grep -E '^[0-9]+ checks, 1 failures$' >/dev/null \
  || { echo "expected the urgent example to fail on its date only"; exit 1; }
sed 's/^catch_up_by: [0-9-]*/catch_up_by: 2999-12-31/' "$UM" > espec.yaml.new
mv espec.yaml.new "$UM"
./espec/bin/espec validate bill-180-fix-export-timeout >/dev/null
./espec/bin/espec list | grep 'bill-180-fix-export-timeout.*in-progress.*5/6.*urgent, paper due 2999-12-31' >/dev/null
rm -rf espec/changes/bill-180-fix-export-timeout

# repos: nothing to do without a list, clones then fast-forwards the listed repos, clones related_repos,
# rejects bad names and a name listed twice.
./espec/bin/espec repos | grep 'No repos or related_repos listed' >/dev/null
SRC="$WORK.src"
git init -q -b main "$SRC"
git -C "$SRC" -c user.name=smoke -c user.email=smoke@example.com commit -q --allow-empty -m init
cp espec/config.yaml config.bak
# awk -v expands the \n escapes into newlines.
set_repos() { awk -v b="$1" '/^repos: \[\]/ { print b; next } { print }' config.bak > espec/config.yaml; }
set_repos "repos:\n  - name: app\n    url: '$SRC'\n    branch: main"
./espec/bin/espec repos | grep 'cloned' >/dev/null
[ -d repos/app/.git ] || { echo "expected repos/app to be cloned"; exit 1; }
./espec/bin/espec repos | grep 'updated' >/dev/null
./espec/bin/espec repos --no-pull | grep 'skipped' >/dev/null
set_repos 'repos:\n  - name: bad/name\n    url: x'
if ./espec/bin/espec repos >/dev/null 2>&1; then echo "expected repos to reject a bad name"; exit 1; fi
awk -v b="related_repos:\n  - name: api\n    url: '$SRC'\n    about: the backend" '/^related_repos: \[\]/ { print b; next } { print }' config.bak > espec/config.yaml
./espec/bin/espec repos | grep 'cloned     repos/api' >/dev/null
[ -d repos/api/.git ] || { echo "expected repos/api to be cloned from related_repos"; exit 1; }
awk -v r="repos:\n  - name: api\n    url: '$SRC'" -v b="related_repos:\n  - name: api\n    url: '$SRC'" \
  '/^repos: \[\]/ { print r; next } /^related_repos: \[\]/ { print b; next } { print }' config.bak > espec/config.yaml
if ./espec/bin/espec repos >/dev/null 2>&1; then echo "expected repos to reject a name listed twice"; exit 1; fi
# A repository with submodules and Git LFS files comes complete: repos initialises its submodules after
# the clone and after a fast-forward, and pulls its LFS files, or warns when git-lfs is not installed.
# Local submodules need the file protocol, which git turns off by default; skipping the smudge filter
# leaves the LFS files as pointers, as on a machine where git-lfs was never set up.
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=protocol.file.allow GIT_CONFIG_VALUE_0=always GIT_LFS_SKIP_SMUDGE=1
smoke_commit() { git -C "$1" -c user.name=smoke -c user.email=smoke@example.com commit -q -m "$2"; }
git init -q -b main "$WORK.sub" && echo one > "$WORK.sub/one.txt" && git -C "$WORK.sub" add one.txt && smoke_commit "$WORK.sub" one
git init -q -b main "$WORK.full" && git -C "$WORK.full" submodule add -q "$WORK.sub" lib
lfs=0; if git lfs version >/dev/null 2>&1; then git -C "$WORK.full" lfs install --local >/dev/null; lfs=1; fi
printf '*.bin filter=lfs diff=lfs merge=lfs -text\n' > "$WORK.full/.gitattributes"
printf 'large\n' > "$WORK.full/data.bin"
git -C "$WORK.full" add .gitattributes data.bin && smoke_commit "$WORK.full" full
set_repos "repos:\n  - name: full\n    url: '$WORK.full'"
out=$(./espec/bin/espec repos)
printf '%s\n' "$out" | grep -F 'submodules repos/full (initialised)' >/dev/null && [ -f repos/full/lib/one.txt ] \
  || { echo "expected repos to initialise the submodules of a new clone"; exit 1; }
if [ "$lfs" -eq 1 ]; then
  [ "$(cat repos/full/data.bin)" = large ] || { echo "expected repos to pull the Git LFS files"; exit 1; }
else
  printf '%s\n' "$out" | grep -F 'repos/full uses Git LFS and git-lfs is not installed' >/dev/null \
    || { echo "expected a warning for Git LFS files without git-lfs"; exit 1; }
fi
echo two > "$WORK.sub/two.txt" && git -C "$WORK.sub" add two.txt && smoke_commit "$WORK.sub" two
git -C "$WORK.full" submodule update -q --remote lib 2>/dev/null && git -C "$WORK.full" add lib && smoke_commit "$WORK.full" "move lib"
./espec/bin/espec repos | grep -F 'updated    repos/full' >/dev/null && [ -f repos/full/lib/two.txt ] \
  || { echo "expected repos to update the submodules after a fast-forward"; exit 1; }
unset GIT_CONFIG_COUNT GIT_CONFIG_KEY_0 GIT_CONFIG_VALUE_0 GIT_LFS_SKIP_SMUDGE
mv config.bak espec/config.yaml
rm -rf repos "$SRC" "$WORK.sub" "$WORK.full"

# init and update refuse to run from inside a project.
if ./espec/bin/espec update . >/dev/null 2>&1; then
  echo "expected update from inside a project to refuse"; exit 1
fi
if ./espec/bin/espec init . >/dev/null 2>&1; then
  echo "expected init from inside a project to refuse"; exit 1
fi

# update from the toolkit is idempotent right after init, and restores a missing command wrapper.
rm .claude/commands/espec-assess.md
out=$("$ROOT/bin/espec" update .)
printf '%s\n' "$out" | grep 'unchanged' >/dev/null
printf '%s\n' "$out" | grep 'created    .claude/commands/espec-assess.md' >/dev/null \
  || { echo "expected update to restore the espec-assess wrapper"; exit 1; }

# update reports a managed file the toolkit no longer ships, and leaves it in place.
touch .github/prompts/espec-gone.prompt.md
"$ROOT/bin/espec" update . | grep 'orphaned   .github/prompts/espec-gone.prompt.md' >/dev/null \
  || { echo "expected update to report the orphaned prompt file"; exit 1; }
test -f .github/prompts/espec-gone.prompt.md
rm .github/prompts/espec-gone.prompt.md

# update refreshes the espec block in AGENTS.md, CLAUDE.md and GEMINI.md and keeps the project's own text.
{ printf '# Team rules\n\nUse tabs.\n\n'; sed 's/say so and stop/carry on/' AGENTS.md; printf '\nMore team rules.\n'; } > agents.new
mv agents.new AGENTS.md
printf '@AGENTS.md' > CLAUDE.md
out=$("$ROOT/bin/espec" update .)
printf '%s\n' "$out" | grep 'updated    AGENTS.md (espec block)' >/dev/null || { echo "expected update to refresh the block in AGENTS.md"; exit 1; }
printf '%s\n' "$out" | grep 'appended   CLAUDE.md (espec block)' >/dev/null || { echo "expected update to append the block to CLAUDE.md"; exit 1; }
printf '%s\n' "$out" | grep 'unchanged  GEMINI.md' >/dev/null || { echo "expected GEMINI.md unchanged"; exit 1; }
grep -q 'say so and stop' AGENTS.md && ! grep -q 'carry on' AGENTS.md || { echo "expected the espec block restored in AGENTS.md"; exit 1; }
[ "$(head -1 AGENTS.md)" = '# Team rules' ] && [ "$(tail -1 AGENTS.md)" = 'More team rules.' ] \
  || { echo "expected update to keep the text around the espec block"; exit 1; }
[ "$(head -2 CLAUDE.md | tr '\n' '|')" = '@AGENTS.md||' ] || { echo "expected the block after the existing CLAUDE.md text"; exit 1; }
out=$("$ROOT/bin/espec" update .)
if printf '%s\n' "$out" | grep -E '(updated|appended) +(AGENTS|CLAUDE|GEMINI)' >/dev/null; then
  echo "expected a second update to leave the root files unchanged"; exit 1
fi
# A file with a start marker and no end marker is left alone.
grep -v '^<!-- espec:end' GEMINI.md > gemini.new; mv gemini.new GEMINI.md; cp GEMINI.md gemini.before
"$ROOT/bin/espec" update . | grep 'skipped    GEMINI.md' >/dev/null || { echo "expected update to skip GEMINI.md without an end marker"; exit 1; }
cmp -s GEMINI.md gemini.before || { echo "expected update to leave a broken GEMINI.md alone"; exit 1; }
rm gemini.before

# ------------------------------------------------------------------------------------------------
# Regressions, and the commands that took mechanical work out of the prompts: sync, health,
# ticket-diff and pr-check. Each block starts from a project of its own under $EXTRA.

# === update leaves a root file alone when no end marker follows the start marker
newproj markers
START=$(head -n 1 espec/templates/agent-entry.md)
printf '<!-- espec:end -->\n# Team\n%s\nOur own rules. Deploy on Fridays.\n' "$START" > AGENTS.md
cp AGENTS.md "$EXTRA/agents.before"
"$ROOT/bin/espec" update . | grep 'skipped    AGENTS.md' >/dev/null \
  || no "expected update to skip an AGENTS.md whose end marker sits above the start marker"
cmp -s AGENTS.md "$EXTRA/agents.before" || no "expected update to keep the text after an unclosed start marker"

# === init on an existing project keeps the recorded version and says to run update
newproj reinit
echo 0.0.1 > espec/.toolkit-version
out=$("$ROOT/bin/espec" init .)
[ "$(cat espec/.toolkit-version)" = 0.0.1 ] || no "expected init to keep the toolkit version an existing project recorded"
printf '%s\n' "$out" | grep -F 'kept       espec/.toolkit-version' >/dev/null \
  || no "expected init to say it kept the recorded version"
printf '%s\n' "$out" | grep -F 'espec update' >/dev/null || no "expected init on an existing project to point at espec update"
./espec/bin/espec version | grep -F 'v0.0.1' >/dev/null || no "expected the version of an existing project to stay"

# === update reports a project-owned template that differs from the toolkit, and leaves it
newproj owned
test -f espec/.gitattributes || no "expected init to create espec/.gitattributes"
grep -q '^bin/espec text eol=lf$' espec/.gitattributes || no "expected espec/.gitattributes to keep the bash CLI on LF"
rm espec/.gitattributes
echo "our own label" >> .github/ISSUE_TEMPLATE/feature-definition.md
cp .github/ISSUE_TEMPLATE/feature-definition.md "$EXTRA/it.before"
out=$("$ROOT/bin/espec" update .)
printf '%s\n' "$out" | grep -F 'differs    .github/ISSUE_TEMPLATE/feature-definition.md' >/dev/null \
  || no "expected update to report an issue template that differs from the toolkit"
cmp -s .github/ISSUE_TEMPLATE/feature-definition.md "$EXTRA/it.before" || no "expected update to leave a project-owned template alone"
if printf '%s\n' "$out" | grep -F 'differs    .github/ISSUE_TEMPLATE/bug-report.md' >/dev/null; then
  no "a project-owned template that matches the toolkit is not reported"
fi
printf '%s\n' "$out" | grep -F 'created    espec/.gitattributes' >/dev/null || no "expected update to restore espec/.gitattributes"

# === config.yaml with CRLF line endings and blank lines reads the same
newproj crlf
SRC="$EXTRA/src"
git init -q -b main "$SRC"
git -C "$SRC" -c user.name=smoke -c user.email=smoke@example.com commit -q --allow-empty -m init
awk -v b="repos:\n  - name: one\n    url: '$SRC'\n\n  - name: two\n    url: '$SRC'" \
  '/^repos: \[\]/ { print b; next } { print } /^analytics:/ { print "" }' espec/config.yaml \
  | sed 's/^  follow_up: disabled/  follow_up: enabled/' | awk '{ printf "%s\r\n", $0 }' > "$EXTRA/config.crlf"
mv "$EXTRA/config.crlf" espec/config.yaml
out=$(./espec/bin/espec doctor)
printf '%s\n' "$out" | grep -F 'analytics.follow_up is enabled' >/dev/null \
  || no "expected doctor to read a key after a blank line in a CRLF config.yaml"
printf '%s\n' "$out" | grep -F 'tickets.system is jira' >/dev/null || no "expected doctor to read tickets.system from a CRLF config.yaml"
./espec/bin/espec repos >/dev/null
[ -d repos/one/.git ] && [ -d repos/two/.git ] || no "expected repos to read both entries of a CRLF config.yaml"

# === validate reads a section larger than a pipe buffer
newproj big
cp -R "$ROOT/examples/changes/bill-142-invoice-csv-export" espec/changes/
cp -R "$ROOT/examples/specs-before/." espec/specs/
TP=espec/changes/bill-142-invoice-csv-export/tech-proposal.md
awk '/^## / { if (tr) for (i = 1; i <= 3000; i++) print "Note " i ": the mapping above was read against the feature definition, line by line."
              tr = ($0 ~ /^## Traceability/) } { print }' "$TP" > "$EXTRA/tp.new"
mv "$EXTRA/tp.new" "$TP"
./espec/bin/espec validate bill-142-invoice-csv-export >/dev/null \
  || no "expected validate to find the ids in a Traceability section of 200 KB"

# === metrics finds an archived change by its name, not by the end of another name
newproj metrics
mkdir -p espec/changes/archive
cp -R "$ROOT/examples/changes/bill-142-invoice-csv-export" espec/changes/archive/2026-12-01-other-csv-export
if ./espec/bin/espec metrics csv-export >/dev/null 2>&1; then
  no "expected espec metrics to refuse a name that is only the end of another change's name"
fi
./espec/bin/espec metrics other-csv-export | grep -F '"change": "2026-12-01-other-csv-export"' >/dev/null \
  || no "expected espec metrics to find an archived change by its name"

# === pr-check: main specs change only through an archive, and code travels with a change
newproj prcheck
cp -R "$ROOT/examples/specs/." espec/specs/
g() { git -c user.name=smoke -c user.email=smoke@example.com "$@"; }
g init -q -b main .
g add -A
g commit -q -m base
BASE=$(git rev-parse HEAD)
fresh() { g checkout -q -B work "$BASE"; }
prc() { ./espec/bin/espec pr-check --base "$BASE" "$@"; }
fresh
prc >/dev/null || no "expected pr-check to pass on a pull request that changes nothing"
# A main spec moved out by hand.
fresh
mkdir -p docs
g mv espec/specs/invoice-list/spec.md docs/invoice-list.md
g commit -q -m "move a spec"
if prc >/dev/null; then no "expected pr-check to fail when a main spec is moved out by hand"; fi
# A main spec edited by hand, next to an unrelated file under changes/archive/.
fresh
echo "A hand edit." >> espec/specs/invoice-list/spec.md
echo x > espec/changes/archive/notes.txt
g add -A
g commit -q -m "hand edit"
if out=$(prc); then no "expected pr-check to fail on a hand edit that adds any file under changes/archive/"; fi
printf '%s\n' "$out" | grep -F 'espec/specs/ changed, but no change was archived' >/dev/null \
  || no "expected pr-check to say that no change was archived"
# An archive: the spec changes and a change folder lands under changes/archive/.
fresh
echo "An archived edit." >> espec/specs/invoice-list/spec.md
mkdir -p espec/changes/archive/2026-12-01-proj-1-x
echo 'status: archived' > espec/changes/archive/2026-12-01-proj-1-x/.espec.yaml
g add -A
g commit -q -m archive
prc >/dev/null || no "expected pr-check to pass on an archive"
# Only documentation and repository settings changed: not code.
fresh
echo notes > docs.md
echo node_modules > .gitignore
g add -A
g commit -q -m docs
prc | grep -F 'no code changed' >/dev/null || no "expected pr-check to see that no code changed"
# Code with no change: a warning by default, a failure with require, however the value is written.
fresh
mkdir -p src
echo 'code' > src/app.js
g add -A
g commit -q -m code
out=$(prc) || no "expected pr-check to pass with a warning: warn is the default"
printf '%s\n' "$out" | grep -F 'touches no change under espec/changes/' >/dev/null \
  || no "expected pr-check to warn about code that travels with no change"
cp espec/config.yaml "$EXTRA/config.base"
setmode() { sed "s/^  untracked_changes: .*/$1/" "$EXTRA/config.base" > espec/config.yaml; }
for v in '  untracked_changes: require' '  untracked_changes: "require"   # strict' '  untracked_changes: Require' '    untracked_changes: require'; do
  setmode "$v"
  if prc >/dev/null; then no "expected '$v' to fail a pull request with code and no change"; fi
done
./espec/bin/espec doctor | grep -F 'lanes.untracked_changes is require' >/dev/null \
  || no "expected doctor to show lanes.untracked_changes"
printf 'Renames only.\r\n  espec: No behavior change\r\n' > "$EXTRA/body.md"
prc --body-file "$EXTRA/body.md" >/dev/null || no "expected a description that says no behaviour change to pass"
setmode '  untracked_changes: off'
prc | grep -F 'lanes.untracked_changes is off' >/dev/null || no "expected pr-check to skip the check when it is off"
setmode '  untracked_changes: strict'
if out=$(prc); then no "expected pr-check to fail on a value it does not know"; fi
printf '%s\n' "$out" | grep -F "lanes.untracked_changes is 'strict'" >/dev/null || no "expected pr-check to name the unknown value"
./espec/bin/espec doctor | grep -F "lanes.untracked_changes in espec/config.yaml is 'strict'" >/dev/null \
  || no "expected doctor to warn about an unknown lanes.untracked_changes"
# The pull request step of the validate workflow runs as written: code, no change, require.
setmode '  untracked_changes: require'
if python3 -c 'import yaml' 2>/dev/null; then
  python3 - "$EXTRA/step.sh" <<'PY'
import sys, yaml
steps = yaml.safe_load(open(".github/workflows/espec-validate.yml"))["jobs"]["validate"]["steps"]
runs = [s["run"] for s in steps if "pr-check" in s.get("run", "")]
assert len(runs) == 1, "expected one workflow step that runs espec pr-check"
open(sys.argv[1], "w").write(runs[0])
PY
  if BASE_SHA="$BASE" PR_BODY="" RUNNER_TEMP="$EXTRA" bash -e "$EXTRA/step.sh" >/dev/null; then
    no "expected the workflow step to fail on code that travels with no change"
  fi
  PR_BODY="espec: no behaviour change" BASE_SHA="$BASE" RUNNER_TEMP="$EXTRA" bash -e "$EXTRA/step.sh" >/dev/null \
    || no "expected the workflow step to pass the description to pr-check"
fi
# The same code travelling with a change passes.
mkdir -p espec/changes/proj-9-x
echo 'status: draft' > espec/changes/proj-9-x/.espec.yaml
g add espec/changes
g commit -q -m "the change"
prc >/dev/null || no "expected code that travels with a change to pass"
if ./espec/bin/espec pr-check >/dev/null 2>&1; then no "expected pr-check to need --base"; fi

# === sync applies the deltas of a change to the main specs
newproj sync
cp -R "$ROOT/examples/changes/bill-142-invoice-csv-export" espec/changes/
cp -R "$ROOT/examples/specs-before/." espec/specs/
cp -R espec/specs "$EXTRA/specs.before"
out=$(./espec/bin/espec sync bill-142-invoice-csv-export --dry-run)
for want in 'new capability' 'modified  List actions' 'added     Export current filter' 'Dry run: nothing written'; do
  printf '%s\n' "$out" | grep -F "$want" >/dev/null || no "the dry run of sync lacks: $want"
done
diff -r espec/specs "$EXTRA/specs.before" >/dev/null || no "expected a dry run to write nothing"
./espec/bin/espec sync bill-142-invoice-csv-export >/dev/null
for cap in invoice-list invoice-export; do
  diff "espec/specs/$cap/spec.md" "$ROOT/examples/specs/$cap/spec.md" >/dev/null \
    || no "expected sync to produce the main spec of the worked example: $cap"
done
grep -q '^synced: [0-9-]*$' espec/changes/bill-142-invoice-csv-export/.espec.yaml || no "expected sync to record the date in .espec.yaml"
./espec/bin/espec validate >/dev/null || no "expected validate to pass after sync"
./espec/bin/espec sync bill-142-invoice-csv-export | grep -F 'already synced' >/dev/null || no "expected a second sync to do nothing"
# All four operations, in the order RENAMED, REMOVED, MODIFIED, ADDED.
mkdir -p espec/changes/proj-7-ops/specs/invoice-list
printf 'status: proposed\n' > espec/changes/proj-7-ops/.espec.yaml
cat > espec/changes/proj-7-ops/specs/invoice-list/spec.md <<'DELTA'
# invoice-list Delta Specification

## ADDED Requirements

### Requirement: Bulk selection
The system SHALL let a user select several invoices at once.

#### Scenario: Select all on the page
- **WHEN** the user ticks the header checkbox
- **THEN** every invoice on the page is selected

## MODIFIED Requirements

### Requirement: Stored views
The system SHALL keep the views a user saves.

#### Scenario: A view is kept
- **WHEN** the user saves a view
- **THEN** it is listed under Stored views

## REMOVED Requirements

### Requirement: List filters
**Reason:** Filters moved to the search capability.
**Migration:** See the search spec.

## RENAMED Requirements

- FROM: `### Requirement: Saved views`
- TO: `### Requirement: Stored views`
DELTA
./espec/bin/espec stamp proj-7-ops >/dev/null
out=$(./espec/bin/espec sync proj-7-ops)
for want in 'renamed   Saved views -> Stored views' 'removed   List filters' 'modified  Stored views' 'added     Bulk selection'; do
  printf '%s\n' "$out" | grep -F "$want" >/dev/null || no "sync lacks: $want"
done
S=espec/specs/invoice-list/spec.md
[ "$(grep '^### Requirement' "$S" | tr '\n' '|')" = '### Requirement: List actions|### Requirement: Stored views|### Requirement: Bulk selection|' ] \
  || no "expected sync to rename, remove, modify in place and add at the end"
grep -q 'it is listed under Stored views' "$S" || no "expected the modified text in the main spec"
if grep -Eq 'espec:base|^## (ADDED|MODIFIED|REMOVED|RENAMED)' "$S"; then no "expected no stamp and no delta heading in a main spec"; fi
out=$(./espec/bin/espec validate proj-7-ops || true)
printf '%s\n' "$out" | grep -F 'the deltas were applied to the main specs' >/dev/null \
  || no "expected validate to say that a synced change is not compared again"
if printf '%s\n' "$out" | grep -F 'is not in the main spec' >/dev/null; then
  no "expected validate to accept a removal that sync applied"
fi
# A conflict writes nothing; a cancelled change is never applied.
newproj sync2
cp -R "$ROOT/examples/changes/bill-142-invoice-csv-export" espec/changes/
cp -R "$ROOT/examples/specs-before/." espec/specs/
L=espec/specs/invoice-list/spec.md
sed 's/^- \*\*THEN\*\* the toolbar offers New invoice and Send reminders$/&, in that order/' "$L" > "$EXTRA/l.new"
mv "$EXTRA/l.new" "$L"
cp -R espec/specs "$EXTRA/specs.conflict"
if out=$(./espec/bin/espec sync bill-142-invoice-csv-export); then no "expected sync to stop on a requirement that changed in the main spec"; fi
printf '%s\n' "$out" | grep -F 'nothing written' >/dev/null || no "expected sync to say it wrote nothing"
diff -r espec/specs "$EXTRA/specs.conflict" >/dev/null || no "expected a conflict to leave the main specs alone"
sed 's/^status: .*/status: cancelled/' espec/changes/bill-142-invoice-csv-export/.espec.yaml > "$EXTRA/m.new"
mv "$EXTRA/m.new" espec/changes/bill-142-invoice-csv-export/.espec.yaml
if ./espec/bin/espec sync bill-142-invoice-csv-export >/dev/null 2>&1; then no "expected sync to refuse a cancelled change"; fi

# === health counts the process from the .espec.yaml files
newproj health
mk() { mkdir -p "espec/changes/$1"; printf '%s\n' "$2" | tr '|' '\n' > "espec/changes/$1/.espec.yaml"; }
mk archive/2026-11-10-proj-1-a 'status: archived|kind: feature|created: 2026-11-01|defined: 2026-11-02|proposed: 2026-11-04|approved: 2026-11-05|implemented: 2026-11-09|archived: 2026-11-10|accepted_by: Ana|rollout: live|metrics_review_due: 2026-12-01|metrics_reviewed: 2026-12-02|metrics_outcome: "SM-1 met (64%), SM-2 not met (9 a month), GM-1 held"'
mk archive/2026-11-20-proj-2-b 'status: archived|kind: bug|lane: small|created: 2026-11-15|archived: 2026-11-20   # by Rui|archived_without_acceptance: "nobody answered"|archived_with_open_tasks: "a docs task is left"|rollout: partial|rollout_note: "staff only"|metrics_review_due: 2026-11-25'
mk archive/2026-11-25-proj-3-c 'status: archived|kind: bug|lane: urgent|created: 2026-11-21|catch_up_by: 2026-11-23|archived: 2026-11-25|archived_without_sync: "applied by hand"|archived_without_acceptance: ""|rollout: live'
mk archive/2026-11-26-proj-4-d 'status: cancelled|created: 2026-11-01|cancelled: 2026-11-26|cancelled_reason: "dropped"'
mk archive/2026-10-01-proj-0-old 'status: archived|created: 2026-09-01|archived: 2026-10-01|rollout: live'
mkdir -p espec/changes/archive/2026-11-05-archive-clean
mk proj-5-active 'status: proposed|created: 2026-11-28'
out=$(./espec/bin/espec health)
for want in 'since 2026-11-05' \
    '| Changes archived (features, bugs) | 3 (1, 2) |' \
    '| By lane: standard, small, urgent | 1, 1, 1 |' \
    '| Median days from created to archived | 5 |' \
    '| Median days to each step: defined, proposed, approved, implemented, archived | 1, 2, 1, 4, 1 |' \
    '| Urgent changes past their catch_up_by | 1 |' \
    '| Archived without acceptance | 1 |' \
    '| Archived with open tasks | 1 |' \
    '| Archived without syncing their deltas | 1 |' \
    '| Success metrics: met, partly met, not met, not measured | 1, 0, 1, 0 |' \
    '| Metrics reviews overdue | 1 |' \
    '| Changes not live for everyone yet (oldest) | 1 (2026-11-20-proj-2-b) |' \
    '| Changes cancelled | 1 |' \
    '| Active changes with no move in 30 days, by status | 0 |'; do
  printf '%s\n' "$out" | grep -F "$want" >/dev/null || no "espec health lacks: $want"
done
./espec/bin/espec health --since 2026-09-01 | grep -F '| Changes archived (features, bugs) | 4 (2, 2) |' >/dev/null \
  || no "expected --since to widen the window"
# An active change whose folder last moved long ago is counted, by status.
git init -q -b main .
git add -A
GIT_AUTHOR_DATE='2020-01-01T00:00:00Z' GIT_COMMITTER_DATE='2020-01-01T00:00:00Z' \
  git -c user.name=smoke -c user.email=smoke@example.com commit -q -m old
./espec/bin/espec health | grep -F '| Active changes with no move in 30 days, by status | 1 (proposed 1) |' >/dev/null \
  || no "expected health to count an active change that has not moved"

# === ticket-diff compares the ticket with feature.md, whatever the ticket system did to the layout
newproj ticket
./espec/bin/espec new proj-8-t >/dev/null
cat > espec/changes/proj-8-t/feature.md <<'FD'
<!-- espec:feature-definition v1 -->
# Feature: Export invoices

**Ticket:** PROJ-8 · **Product owner:** Ana · **UI design:** none · **Status:** Ready for tech proposal

## Human aimed summary
Finance exports the invoices on screen,
so month end takes minutes.

## Why
<!-- A comment the ticket system drops. -->
Closing the month takes two days,
because invoices are copied by hand.

## Use cases
### UC-1: Export
1. Open the list.
2. Press Export.

- First point
- Second point, with `invoice_total`

| Field | Meaning    |
|-------|------------|
| Total | Sum in EUR |
FD
cat > "$EXTRA/ticket.md" <<'TK'
# Feature: Export invoices

## Human aimed summary

Finance exports the invoices on screen, so month end takes minutes.

## Why

Closing the month takes two days, because invoices are copied by hand.

## Use cases

### UC\-1: Export

1) Open the list.
2) Press Export.

* First point
* Second point, with `invoice_total`

|Field|Meaning|
|---|---|
|Total|Sum in EUR|
TK
./espec/bin/espec ticket-diff proj-8-t "$EXTRA/ticket.md" | grep '^same' >/dev/null \
  || no "expected ticket-diff to see the same text under a different layout"
./espec/bin/espec ticket-diff proj-8-t "$EXTRA/ticket.md" --record >/dev/null
grep -Eq '^ticket_hash: [0-9a-f]{12}$' espec/changes/proj-8-t/.espec.yaml || no "expected --record to store the hash in .espec.yaml"
sed 's/two days/three days/' "$EXTRA/ticket.md" > "$EXTRA/ticket2.md"
if out=$(./espec/bin/espec ticket-diff proj-8-t "$EXTRA/ticket2.md"); then no "expected ticket-diff to fail on a real difference"; fi
printf '%s\n' "$out" | grep -F 'ticket> Closing the month takes three days, because invoices are copied by hand.' >/dev/null \
  || no "expected ticket-diff to show the line of the ticket"
printf '%s\n' "$out" | grep -F 'file>   Closing the month takes two days, because invoices are copied by hand.' >/dev/null \
  || no "expected ticket-diff to show the line of feature.md"
printf '%s\n' "$out" | grep -F 'the ticket changed, feature.md did not' >/dev/null \
  || no "expected ticket-diff to say which side changed since the hash was recorded"
if ./espec/bin/espec ticket-diff proj-8-t "$EXTRA/ticket2.md" --record >/dev/null 2>&1; then
  no "expected --record to refuse two texts that differ"
fi

# === odd paths, the toolkit as a target and CDPATH
TK="$EXTRA/tool [1] kit"
mkdir -p "$TK"
cp -R "$ROOT/template" "$ROOT/bin" "$ROOT/VERSION" "$ROOT/LICENSE.md" "$TK/"
"$TK/bin/espec" init "$EXTRA/proj [2]" >/dev/null
test -f "$EXTRA/proj [2]/espec/AGENTS.md" || no "expected init from a toolkit path with brackets to copy the template"
cd "$EXTRA/proj [2]"
cp -R "$ROOT/examples/changes/bill-142-invoice-csv-export" espec/changes/
cp -R "$ROOT/examples/specs-before/." espec/specs/
./espec/bin/espec validate >/dev/null || no "expected validate to work in a project path with brackets"
if (cd "$TK" && bin/espec init >/dev/null 2>&1); then no "expected init to refuse the toolkit itself as the project"; fi
[ ! -e "$TK/espec" ] || no "expected init to write nothing into the toolkit"
cp -R "$EXTRA/proj [2]" "$EXTRA/template"
if err=$("$EXTRA/template/espec/bin/espec" update "$EXTRA/template" 2>&1 >/dev/null); then
  no "expected update to refuse a project folder that is only named template"
fi
printf '%s\n' "$err" | grep -F 'init and update run from the toolkit checkout' >/dev/null \
  || no "expected a project folder named template to be told it is not the toolkit"
(cd "$TK" && CDPATH="$TK" bash bin/espec version | grep '^espec v' >/dev/null) || no "expected the CLI to ignore CDPATH"

# === an approval names its approver, and a checked QA line names who verified it
newproj names
cp -R "$ROOT/examples/changes/bill-142-invoice-csv-export" espec/changes/
cp -R "$ROOT/examples/specs-before/." espec/specs/
out=$(./espec/bin/espec validate)
if printf '%s\n' "$out" | grep -E 'names nobody|without saying who verified' >/dev/null; then
  no "expected the worked example to name its approver and who verified each QA line"
fi
TP=espec/changes/bill-142-invoice-csv-export/tech-proposal.md
sed 's/\(\*\*Status:\*\* Approved\) by .*/\1/' "$TP" > "$EXTRA/tp.new"
mv "$EXTRA/tp.new" "$TP"
./espec/bin/espec validate | grep -F 'the Approved line names nobody' >/dev/null \
  || no "expected a warning for an Approved line that names nobody"
TK=espec/changes/bill-142-invoice-csv-export/tasks.md
sed 's/ (verified by [^)]*)//' "$TK" > "$EXTRA/tk.new"
mv "$EXTRA/tk.new" "$TK"
./espec/bin/espec validate | grep -F 'Q.1, Q.2' | grep -F 'checked without saying who verified it' >/dev/null \
  || no "expected a warning for checked QA lines that do not say who verified them"
# A tasks.md saved with CRLF: the warning names the QA line without the carriage return.
printf -- '- [x] 1.1 A task\r\n- [x] Q.9\r\n' > "$TK"
out=$(./espec/bin/espec validate || true)
printf '%s\n' "$out" | grep -F 'tasks.md: Q.9 checked without saying who verified it' >/dev/null \
  || no "expected the warning to name the QA line of a CRLF tasks.md as it is written"

# === the rules are espec/AGENTS.md and the topic files under espec/rules
newproj rules
[ -d espec/rules ] || no "expected init to copy espec/rules/"
named=$(grep -o 'rules/[a-z-]*\.md' espec/AGENTS.md | sort -u)
[ "$(printf '%s\n' "$named" | wc -l)" -ge 10 ] || no "expected the index of espec/AGENTS.md to name the topic files"
for f in $named; do
  [ -f "espec/$f" ] || no "espec/AGENTS.md names espec/$f, which init did not copy"
done
./espec/bin/espec doctor | grep -F 'espec/rules/ holds every file espec/AGENTS.md names' >/dev/null \
  || no "expected doctor to check the rules files"
rm espec/rules/lanes.md
if out=$(./espec/bin/espec doctor); then no "expected doctor to fail on a missing rules file"; fi
printf '%s\n' "$out" | grep -F 'espec/rules/lanes.md is missing' >/dev/null || no "expected doctor to name the missing rules file"
echo "# mine" > espec/rules/old-topic.md
out=$("$ROOT/bin/espec" update .)
printf '%s\n' "$out" | grep -E 'created +espec/rules/lanes.md' >/dev/null || no "expected update to restore a rules file"
printf '%s\n' "$out" | grep -E 'orphaned +espec/rules/old-topic.md' >/dev/null \
  || no "expected update to report a rules file the toolkit does not ship"
./espec/bin/espec doctor >/dev/null || no "expected doctor to pass once update restored the rules"

# === sync treats a code fence as text, keeps what it does not touch byte for byte, and refuses what it cannot apply
newproj hard
mainspec() { mkdir -p "espec/specs/$1"; cat > "espec/specs/$1/spec.md"; }
# These changes hold a delta and nothing else, so validate fails on the rest: read the line it prints for the delta.
val() { ./espec/bin/espec validate "$@" || true; }
delta() { mkdir -p "espec/changes/$1/specs/$2"; [ -f "espec/changes/$1/.espec.yaml" ] || printf 'status: proposed\n' > "espec/changes/$1/.espec.yaml"; cat > "espec/changes/$1/specs/$2/spec.md"; }
# A line that looks like a heading inside a fence is text: in the delta, and in the main spec.
mainspec fence <<'MS'
# Fence Specification

## Purpose
P.

## Requirements

### Requirement: A
The system SHALL a.

#### Scenario: One
- **WHEN** the user runs:
```bash
# old comment
export --all
```
- **THEN** OLD TAIL

### Requirement: Untouched
The system SHALL stay.

#### Scenario: Two
- **WHEN** the file holds:
```markdown
### Requirement: not one
# Feature: title
```
- **THEN** d
MS
delta c-fence fence <<'DS'
# fence Delta Specification

## ADDED Requirements

### Requirement: N
The system SHALL n.

#### Scenario: N
- **WHEN** x
- **THEN** y

## MODIFIED Requirements

### Requirement: A
The system SHALL a2.

#### Scenario: One
- **WHEN** the user runs:
```bash
# new comment
export --everything
```
- **THEN** NEW TAIL
DS
cat > "$EXTRA/fence.want" <<'MS'
# Fence Specification

## Purpose
P.

## Requirements

### Requirement: A
The system SHALL a2.

#### Scenario: One
- **WHEN** the user runs:
```bash
# new comment
export --everything
```
- **THEN** NEW TAIL

### Requirement: Untouched
The system SHALL stay.

#### Scenario: Two
- **WHEN** the file holds:
```markdown
### Requirement: not one
# Feature: title
```
- **THEN** d

### Requirement: N
The system SHALL n.

#### Scenario: N
- **WHEN** x
- **THEN** y
MS
./espec/bin/espec stamp c-fence >/dev/null
val c-fence | grep -F 'specs/fence/spec.md: applies to the main spec as it is today' >/dev/null \
  || no "expected validate to accept a delta whose requirements hold a code fence"
./espec/bin/espec sync c-fence >/dev/null || no "expected sync to apply a delta whose requirements hold a code fence"
diff espec/specs/fence/spec.md "$EXTRA/fence.want" >/dev/null \
  || no "expected sync to read a heading-like line inside a code fence as text"

# What a delta does not mention stays as it was, byte for byte: line endings, blank lines, trailing spaces.
printf '# Keep Specification\r\n\r\n## Purpose\r\nP.  \r\n\r\n## Requirements\r\n\r\n\r\n### Requirement: A\r\nThe system SHALL a.   \r\n\r\n#### Scenario: One\r\n- **WHEN** a\r\n \r\n- **THEN** b\r\n\r\n\r\n### Requirement: B\r\nThe system SHALL b.\r\n\r\n#### Scenario: Two\r\n- **WHEN** c\r\n- **THEN** d\r\n' | mainspec keep
cp espec/specs/keep/spec.md "$EXTRA/keep.before"
delta c-keep keep <<'DS'
# keep Delta Specification

## ADDED Requirements

### Requirement: N
The system SHALL n.

#### Scenario: N
- **WHEN** x
- **THEN** y
DS
./espec/bin/espec sync c-keep >/dev/null
head -c "$(wc -c < "$EXTRA/keep.before" | tr -d ' ')" espec/specs/keep/spec.md | cmp -s - "$EXTRA/keep.before" \
  || no "expected sync to leave the lines it does not touch byte for byte"
awk '!/\r$/ { bad = 1 } END { exit bad }' espec/specs/keep/spec.md \
  || no "expected sync to keep the line endings of a main spec saved with CRLF"
grep -q '^### Requirement: N' espec/specs/keep/spec.md || no "expected sync to add the requirement to the CRLF spec"
val | grep -F 'espec/specs/keep/spec.md: structure ok' >/dev/null || no "expected the synced CRLF spec to validate"

# A change with no .espec.yaml is refused before anything is written.
mainspec plain <<'MS'
# Plain Specification

## Purpose
P.

## Requirements

### Requirement: A
The system SHALL a.

#### Scenario: One
- **WHEN** a
- **THEN** b
MS
cp espec/specs/plain/spec.md "$EXTRA/plain.before"
delta c-noyaml plain <<'DS'
# plain Delta Specification

## ADDED Requirements

### Requirement: N
The system SHALL n.

#### Scenario: N
- **WHEN** x
- **THEN** y
DS
rm espec/changes/c-noyaml/.espec.yaml
if ./espec/bin/espec sync c-noyaml >/dev/null 2>&1; then no "expected sync to refuse a change with no .espec.yaml"; fi
cmp -s espec/specs/plain/spec.md "$EXTRA/plain.before" || no "expected sync to write nothing for a change with no .espec.yaml"
[ -z "$(find espec/changes/c-noyaml -name '*.espec-tmp')" ] || no "expected sync to leave no temporary file"
rm -rf espec/changes/c-noyaml

# A delta that names no operation is an error, not a sync of nothing.
delta c-empty plain <<'DS'
# plain Delta Specification

### Requirement: N
The system SHALL n.

#### Scenario: N
- **WHEN** x
- **THEN** y
DS
val c-empty | grep -F 'requirement under no ADDED, MODIFIED or REMOVED section: N' >/dev/null \
  || no "expected validate to name a requirement that is under no section"
val c-empty | grep -F 'no ADDED, MODIFIED, REMOVED or RENAMED requirement to apply' >/dev/null \
  || no "expected validate to fail on a delta that applies nothing"
if out=$(./espec/bin/espec sync c-empty 2>&1); then no "expected sync to fail on a delta that applies nothing"; fi
printf '%s\n' "$out" | grep -F 'nothing written' >/dev/null || no "expected sync to say it wrote nothing for an empty delta"
! grep -q '^synced:' espec/changes/c-empty/.espec.yaml || no "expected an empty delta not to be recorded as synced"
rm -rf espec/changes/c-empty

# A rename written with another list marker, then a new requirement under the old name.
delta c-readd plain <<'DS'
# plain Delta Specification

## ADDED Requirements

### Requirement: A
The system SHALL be a new A.

#### Scenario: N
- **WHEN** x
- **THEN** y

## RENAMED Requirements

* FROM: `### Requirement: A`
* TO: `### Requirement: C`
DS
val c-readd | grep -F 'specs/plain/spec.md: applies to the main spec as it is today' >/dev/null \
  || no "expected validate to accept a rename followed by a new requirement under the old name"
./espec/bin/espec sync c-readd >/dev/null || no "expected sync to apply a rename followed by a new requirement under the old name"
grep -A1 '^### Requirement: C$' espec/specs/plain/spec.md | grep -qF 'The system SHALL a.' || no "expected the renamed requirement to keep its text"
grep -A1 '^### Requirement: A$' espec/specs/plain/spec.md | grep -qF 'The system SHALL be a new A.' || no "expected the new requirement under the old name"

# A backslash or a pipe in a requirement name.
mainspec names <<'MS'
# Names Specification

## Purpose
P.

## Requirements

### Requirement: Path C:\temp
The system SHALL a.

#### Scenario: One
- **WHEN** a
- **THEN** b

### Requirement: Read | write
The system SHALL b.

#### Scenario: Two
- **WHEN** c
- **THEN** d
MS
delta c-names names <<'DS'
# names Delta Specification

## MODIFIED Requirements

### Requirement: Path C:\temp
The system SHALL a2.

#### Scenario: One
- **WHEN** a
- **THEN** b

### Requirement: Read | write
The system SHALL b2.

#### Scenario: Two
- **WHEN** c
- **THEN** d
DS
./espec/bin/espec stamp c-names >/dev/null || no "expected stamp to find a requirement whose name holds a backslash or a pipe"
[ "$(grep -c 'espec:base' espec/changes/c-names/specs/names/spec.md)" -eq 2 ] || no "expected both requirements to be stamped"
./espec/bin/espec sync c-names >/dev/null || no "expected sync to apply a requirement whose name holds a backslash or a pipe"
grep -qF 'The system SHALL a2.' espec/specs/names/spec.md || no "expected the requirement with a backslash in its name to be modified"
grep -qF 'The system SHALL b2.' espec/specs/names/spec.md || no "expected the requirement with a pipe in its name to be modified"

# === ticket-diff: comments, quotes, escapes, order and odd file names
newproj tdhard
./espec/bin/espec new proj-9-c >/dev/null
F=espec/changes/proj-9-c/feature.md
td() { ./espec/bin/espec ticket-diff proj-9-c "$@"; }
# An opening comment marker in inline code hides nothing.
printf '# Feature: Comments\n\n## Why\nThe editor shows `<!--` as typed.\n\n## Acceptance criteria\n### AC-1: Shown\n- **THEN** the marker is shown\n' > "$F"
printf '# Feature: Comments\n\n## Why\nThe editor shows `<!--` as typed.\n\n## Acceptance criteria\n### AC-1: Hidden\n- **THEN** the page is deleted\n' > "$EXTRA/t.md"
if td "$EXTRA/t.md" >/dev/null; then no "expected ticket-diff to see a difference below a comment marker in inline code"; fi
# A comment inside a code fence is content.
printf '# Feature: Fence\n\n## Why\n```html\n<!-- kept -->\n<p>x</p>\n```\n' > "$F"
printf '# Feature: Fence\n\n## Why\n```html\n<p>x</p>\n```\n' > "$EXTRA/t.md"
if td "$EXTRA/t.md" >/dev/null; then no "expected ticket-diff to read a comment inside a code fence as content"; fi
# A block quote wrapped over two lines is one quote.
printf '# Feature: Quote\n\n## Why\n> A quoted note that is long\n> and wrapped over two lines.\n\nAfter.\n' > "$F"
printf '# Feature: Quote\n\n## Why\n\n> A quoted note that is long and wrapped over two lines.\n\nAfter.\n' > "$EXTRA/t.md"
td "$EXTRA/t.md" >/dev/null || no "expected ticket-diff to read a wrapped block quote as one quote"
# Entities, escapes before punctuation and a byte order mark are layout.
printf '# Feature: Esc\n\n## Why\nSales & finance: 2 + 2 = 4, a < b.\n\n- one\n- two\n' > "$F"
printf '\357\273\277# Feature: Esc\n\n## Why\nSales &amp; finance: 2 + 2 \\= 4, a &lt; b.\n\n- one\n- two\n' > "$EXTRA/t.md"
td "$EXTRA/t.md" >/dev/null || no "expected ticket-diff to ignore entities, escapes and a byte order mark"
# The same lines in another order differ, and the reply says so.
printf '# Feature: Esc\n\n## Why\nSales & finance: 2 + 2 = 4, a < b.\n\n- two\n- one\n' > "$EXTRA/t.md"
if out=$(td "$EXTRA/t.md"); then no "expected ticket-diff to fail on the same lines in another order"; fi
printf '%s\n' "$out" | grep -F 'in a different order' >/dev/null || no "expected ticket-diff to say that only the order differs"
# A file name that looks like an assignment to awk.
cp "$F" "ticket=9.md"
td "ticket=9.md" </dev/null >/dev/null || no "expected ticket-diff to read a file whose name holds an equals sign"

# === health: a date that is no date, and an archived change with no date
newproj healthhard
if ./espec/bin/espec health --since 2026-99-99 >/dev/null 2>&1; then no "expected health to refuse a date that is no date"; fi
mkdir -p espec/changes/archive/proj-2-nodate
printf 'status: archived\ncreated: 2026-11-01\n' > espec/changes/archive/proj-2-nodate/.espec.yaml
./espec/bin/espec health | grep -F '| Median days from created to archived | - |' >/dev/null \
  || no "expected health to leave an archived change with no date out of the medians"
./espec/bin/espec health | grep -F '| Changes archived (features, bugs) | 1 (1, 0) |' >/dev/null \
  || no "expected health to count an archived change with no date"

# === pr-check: names git quotes, a stray file under changes/, a phrase inside a comment
newproj prhard
mkdir -p 'espec/specs/faturação' espec/specs/invoice-list
cp "$EXTRA/plain.before" 'espec/specs/faturação/spec.md'
cp "$EXTRA/plain.before" espec/specs/invoice-list/spec.md
sed 's/^  untracked_changes: .*/  untracked_changes: require/' espec/config.yaml > "$EXTRA/c.new" && mv "$EXTRA/c.new" espec/config.yaml
g init -q -b main .
g add -A
g commit -q -m base
BASE=$(git rev-parse HEAD)
fresh
echo 'A hand edit.' >> 'espec/specs/faturação/spec.md'
g commit -q -a -m hand
if out=$(prc); then no "expected pr-check to fail on a hand edit of a spec whose folder name is not ASCII"; fi
printf '%s\n' "$out" | grep -F 'espec/specs/ changed, but no change was archived' >/dev/null \
  || no "expected pr-check to see the hand edit of a spec whose folder name is not ASCII"
fresh
mkdir -p docs
echo x > 'docs/guia-rápido.md'
g add -A
g commit -q -m docs
prc >/dev/null || no "expected a Markdown file with a name that is not ASCII not to count as code"
fresh
echo 'An archived edit.' >> espec/specs/invoice-list/spec.md
mkdir -p 'espec/changes/archive/2026-12-01-proj-1-faturação'
echo 'status: archived' > 'espec/changes/archive/2026-12-01-proj-1-faturação/.espec.yaml'
g add -A
g commit -q -m archive
prc >/dev/null || no "expected pr-check to recognise an archive whose name is not ASCII"
# A file dropped under espec/changes/ is not a change, and a phrase inside a comment is not a statement.
fresh
mkdir -p src
echo code > src/app.js
echo x > espec/changes/NOTES.txt
g add -A
g commit -q -m code
if prc >/dev/null; then no "expected a stray file under espec/changes/ not to count as a change"; fi
printf '<!--\nWhen nothing changes for users, write:\nespec: no behaviour change\n-->\nNew pricing logic.\n' > "$EXTRA/body.md"
if prc --body-file "$EXTRA/body.md" >/dev/null; then no "expected the phrase inside a comment of the description not to count"; fi
printf '<!-- say why -->\nespec: no behaviour change, a rename\n' > "$EXTRA/body.md"
prc --body-file "$EXTRA/body.md" >/dev/null || no "expected the phrase on its own line to count next to a comment"

# === an odd title, depends_on as a list, a byte order mark, an uncommitted edit under update, a
# === subfolder, HTML in a definition, repos in flow style
newproj left
# A title that holds a hash, a colon and quotes is written quoted and reads back whole.
./espec/bin/espec new proj-1-odd --ticket PROJ-1 --title 'Fix #12: export "CSV"' >/dev/null
grep -Fx 'title: "Fix #12: export \"CSV\""' espec/changes/proj-1-odd/.espec.yaml >/dev/null \
  || no "expected new to quote a title that holds a hash, a colon and quotes"
out=$(./espec/bin/espec metrics proj-1-odd 2>/dev/null || true)
printf '%s\n' "$out" | grep -F '"title": "Fix #12: export \"CSV\"",' >/dev/null \
  || no "expected a quoted title to read back whole"
./espec/bin/espec new proj-2-plain --title 'Invoice CSV export' >/dev/null
grep -Fx 'title: Invoice CSV export' espec/changes/proj-2-plain/.espec.yaml >/dev/null \
  || no "expected a plain title to stay as it was typed"
# depends_on written as a list, one change per line, is read like the one-line form.
awk '/^depends_on:/ { print "depends_on:"; print "  - proj-1-odd"; print "  - proj-9-missing   # not there"; next } { print }' \
  espec/changes/proj-2-plain/.espec.yaml > y.tmp && mv y.tmp espec/changes/proj-2-plain/.espec.yaml
out=$(./espec/bin/espec validate proj-2-plain || true)
printf '%s\n' "$out" | grep -F '.espec.yaml: depends on proj-1-odd' >/dev/null \
  || no "expected validate to read depends_on written as a list"
printf '%s\n' "$out" | grep -F "depends_on names 'proj-9-missing'" >/dev/null \
  || no "expected validate to check every entry of a depends_on list"
./espec/bin/espec list | grep -F 'needs proj-1-odd, proj-9-missing' >/dev/null \
  || no "expected list to show a depends_on list"
# A key that holds only a comment is empty, and a quoted value may be followed by a comment.
awk '{ sub(/^ticket:.*/, "ticket:    # none yet"); sub(/^title:.*/, "title: \"Export: CSV\"   # the short name"); print }' \
  espec/changes/proj-2-plain/.espec.yaml > y.tmp && mv y.tmp espec/changes/proj-2-plain/.espec.yaml
./espec/bin/espec list | grep -E '^proj-2-plain +draft +- ' >/dev/null \
  || no "expected a key that holds only a comment to read as empty"
out=$(./espec/bin/espec metrics proj-2-plain 2>/dev/null || true)
printf '%s\n' "$out" | grep -F '"title": "Export: CSV",' >/dev/null \
  || no "expected a quoted value to be read without the comment after it"
# A config.yaml that starts with a byte order mark keeps its first key.
cp espec/config.yaml config.bak
{ printf '\357\273\277ai:\n  allowed: [claude-code]\n'; awk '/^tickets:/ { on = 1 } on' config.bak; } > espec/config.yaml
./espec/bin/espec doctor | grep -F 'ai.allowed: claude-code' >/dev/null \
  || no "expected the first key of a config.yaml with a byte order mark to be read"
cp config.bak espec/config.yaml
# A definition may hold HTML and code: only what the template left is a placeholder.
awk '{ sub(/^status: draft.*/, "status: defined"); print }' espec/changes/proj-1-odd/.espec.yaml > y.tmp \
  && mv y.tmp espec/changes/proj-1-odd/.espec.yaml
printf '%s\n' 'Press <kbd>Ctrl</kbd> to export.' 'One<br>two.' 'The `<title>` element.' \
  '<details><summary>More</summary>text</details>' '```' 'curl <host>' '```' >> espec/changes/proj-1-odd/feature.md
out=$(./espec/bin/espec validate proj-1-odd || true)
for t in '<kbd>' '<br>' 'element' '<details>' 'curl'; do
  if printf '%s\n' "$out" | grep -F 'feature.md: placeholder' | grep -F -- "$t" >/dev/null; then
    no "expected validate not to read $t in a definition as a template placeholder"
  fi
done
printf '%s\n' "$out" | grep -F 'feature.md: placeholder: line 2: # Feature: <title>' >/dev/null \
  || no "expected a placeholder the template left still to fail"
# From a subfolder, the project is the nearest folder above that holds espec/.
mkdir -p src/deep
(cd src/deep && ../../espec/bin/espec list | grep -F 'proj-1-odd' >/dev/null) \
  || no "expected the CLI to find the project from a subfolder"
(cd src/deep && ../../espec/bin/espec new proj-3-sub >/dev/null) && [ -d espec/changes/proj-3-sub ] \
  || no "expected new, run in a subfolder, to create the change in the project"
# A folder named espec that is no project (the toolkit cloned into a home folder) does not make the
# folder above it one.
mkdir -p "$EXTRA/home/espec/template" "$EXTRA/home/work"
cli="$PWD/espec/bin/espec"
if out=$(cd "$EXTRA/home/work" && "$cli" list 2>&1); then
  no "expected a folder above that holds espec/ with no config.yaml not to count as the project"
fi
printf '%s\n' "$out" | grep -F 'error: . is not a espec project' >/dev/null \
  || no "expected the error to name this folder when no project is above it"
rm -rf "$EXTRA/home"
# repos reads an entry written in flow style, on its own line or with the whole list on one line.
SRC="$EXTRA/flow-src"
git init -q -b main "$SRC"
git -C "$SRC" -c user.name=smoke -c user.email=smoke@example.com commit -q --allow-empty -m init
awk -v r="repos:\n  - {name: api, url: '$SRC', branch: main}   # the backend" \
  '/^repos: \[\]/ { print r; next } { print }' config.bak > espec/config.yaml
./espec/bin/espec repos | grep -F 'cloned     repos/api (main)' >/dev/null \
  || no "expected repos to read an entry written in flow style"
rm -rf repos
awk -v r="repos: [{name: api, url: '$SRC'}, {name: web, url: '$SRC'}]" \
  '/^repos: \[\]/ { print r; next } { print }' config.bak > espec/config.yaml
out=$(./espec/bin/espec repos)
printf '%s\n' "$out" | grep -F 'cloned     repos/web (main)' >/dev/null \
  && printf '%s\n' "$out" | grep -F 'cloned     repos/api (main)' >/dev/null \
  || no "expected repos to read a list of flow-style entries on one line"
rm -rf repos "$SRC"
cp config.bak espec/config.yaml && rm config.bak
# update refuses to overwrite a managed file with an edit that is not committed, and writes nothing.
git init -q -b main .
g add -A
g commit -q -m base
echo 'A local edit.' >> espec/AGENTS.md
if out=$("$ROOT/bin/espec" update . 2>&1); then no "expected update to refuse to overwrite an edit that is not committed"; fi
printf '%s\n' "$out" | grep -F 'espec/AGENTS.md' >/dev/null || no "expected update to name the file it would overwrite"
grep -Fx 'A local edit.' espec/AGENTS.md >/dev/null || no "expected update to leave the edit that is not committed"
"$ROOT/bin/espec" update --force . | grep -F 'updated    espec/AGENTS.md' >/dev/null \
  || no "expected update --force to overwrite it"
if grep -Fx 'A local edit.' espec/AGENTS.md >/dev/null; then no "expected update --force to replace the file"; fi
# A committed edit is in the history, so update replaces it as before.
echo 'A committed edit.' >> espec/AGENTS.md
g commit -q -am edit
"$ROOT/bin/espec" update . | grep -F 'updated    espec/AGENTS.md' >/dev/null \
  || no "expected update to replace a managed file whose edit is committed"

echo "bash CLI smoke test passed"
