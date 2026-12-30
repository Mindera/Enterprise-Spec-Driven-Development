#!/usr/bin/env bash
# Smoke test for the bash CLI: init, new, validate, list, update, and the worked example.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK" "$WORK.bin" "$WORK.sub" "$WORK.full"' EXIT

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
./espec/bin/espec doctor | grep 'tickets.move is enabled' >/dev/null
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
# A stand-in for the GitHub CLI answers for example/hub only, in the format of the --jq filter.
mkdir -p "$WORK.bin"
cat > "$WORK.bin/gh" <<'EOF'
#!/usr/bin/env bash
case "$1:$4" in
  auth:*) exit 0 ;;
  api:repos/example/hub/codeowners/errors)
    echo '.github/CODEOWNERS on the default branch: Unknown owner on line 1: make sure the team @acme/tech-leads exists' ;;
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
# Ticket moves are on unless the project turns them off. A key under tickets.columns that espec does
# not know is a warning: its name would never be used. So is an analytics template that is not there.
sed -e 's/^  move: enabled/  move: disabled/' -e 's/^      further_discovery:/      further_discovry:/' \
    -e 's/^    archive:/    arhive:/' -e 's/^  follow_up: disabled/  follow_up: enabled/' \
    -e 's|^  template: espec/templates/analytics-ticket.md|  template: docs/analytics.md|' \
    -e 's|^  template: espec/templates/flag-removal-ticket.md|  template: docs/flag.md|' config.bak > espec/config.yaml
out=$(./espec/bin/espec doctor)
printf '%s\n' "$out" | grep -F 'tickets.move is disabled' >/dev/null \
  || { echo "doctor did not read tickets.move: disabled"; exit 1; }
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
"$ROOT/bin/espec" update . | grep -E '(updated|appended) +(AGENTS|CLAUDE|GEMINI)' >/dev/null \
  && { echo "expected a second update to leave the root files unchanged"; exit 1; }
# A file with a start marker and no end marker is left alone.
grep -v '^<!-- espec:end' GEMINI.md > gemini.new; mv gemini.new GEMINI.md; cp GEMINI.md gemini.before
"$ROOT/bin/espec" update . | grep 'skipped    GEMINI.md' >/dev/null || { echo "expected update to skip GEMINI.md without an end marker"; exit 1; }
cmp -s GEMINI.md gemini.before || { echo "expected update to leave a broken GEMINI.md alone"; exit 1; }
rm gemini.before

echo "bash CLI smoke test passed"
