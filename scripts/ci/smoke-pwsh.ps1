# Smoke test for the PowerShell CLI: init, new, validate, list, update, and the worked example.
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Work = Join-Path ([System.IO.Path]::GetTempPath()) ('espec-smoke-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Work | Out-Null
try {
  & (Join-Path $Root 'bin/espec.ps1') init $Work | Out-Null
  $cli = Join-Path $Work 'espec/bin/espec.ps1'
  if (-not (Test-Path -LiteralPath $cli)) { throw 'init did not copy espec/bin/espec.ps1' }
  if (-not (Test-Path -LiteralPath (Join-Path $Work '.github/workflows/espec-validate.yml'))) { throw 'init did not copy the validate workflow' }
  Get-Content -Raw -LiteralPath (Join-Path $Work '.diffcompass.json') | ConvertFrom-Json | Out-Null
  Get-Content -Raw -LiteralPath (Join-Path $Work 'espec/templates/code-repo.diffcompass.json') | ConvertFrom-Json | Out-Null
  $prompts = @(Get-ChildItem -LiteralPath (Join-Path $Work '.github/prompts') -File)
  if ($prompts.Count -ne 11) { throw "expected 11 prompt files, got $($prompts.Count)" }
  # Every prompt file has a command wrapper for GitHub Copilot CLI and Claude Code.
  foreach ($p in $prompts) {
    $wrapper = Join-Path $Work (".claude/commands/" + ($p.Name -replace '\.prompt\.md$', '.md'))
    if (-not (Test-Path -LiteralPath $wrapper)) { throw "init did not copy $wrapper" }
    if (-not (Select-String -LiteralPath $wrapper -Pattern '^disable-model-invocation: true$' -Quiet)) { throw "$wrapper lacks disable-model-invocation" }
  }
  $wrappers = @(Get-ChildItem -LiteralPath (Join-Path $Work '.claude/commands') -File)
  if ($wrappers.Count -ne 11) { throw "expected 11 command wrappers, got $($wrappers.Count)" }
  # Codex, Cursor, Claude Code and Gemini CLI find espec through the root files they read on their own.
  $entry = [System.IO.File]::ReadAllText((Join-Path $Work 'espec/templates/agent-entry.md'))
  foreach ($f in 'AGENTS.md', 'CLAUDE.md', 'GEMINI.md') {
    $p = Join-Path $Work $f
    if (-not (Test-Path -LiteralPath $p) -or [System.IO.File]::ReadAllText($p) -cne $entry) { throw "expected init to create $f with the espec block" }
  }

  Push-Location $Work
  try {
    # doctor passes on a fresh project, says what is still to fill in, and fails on a missing file.
    $global:LASTEXITCODE = 1
    $doctor = (& $cli doctor) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "doctor failed on a fresh project:`n$doctor" }
    if ($doctor -notmatch 'project\.md still holds the template text') { throw "doctor did not report the unfilled project.md:`n$doctor" }
    if ($doctor -notmatch 'tickets\.system is jira') { throw "doctor did not read tickets.system:`n$doctor" }
    if ($doctor -notmatch 'tickets\.move is enabled') { throw "doctor did not read tickets.move:`n$doctor" }
    if ($doctor -notmatch 'feature_flags\.removal_ticket is enabled') { throw "doctor did not read feature_flags.removal_ticket:`n$doctor" }
    if ($doctor -notmatch 'analytics\.follow_up is disabled') { throw "doctor did not read analytics.follow_up:`n$doctor" }
    if (-not $doctor.Contains('ai.allowed is empty: any assistant the organisation approved')) { throw "doctor did not read an empty ai.allowed:`n$doctor" }
    $tasksTemplate = Join-Path $Work 'espec/templates/tasks.md'
    $tasksAway = Join-Path $Work 'tasks.md.away'
    Move-Item -LiteralPath $tasksTemplate -Destination $tasksAway
    $global:LASTEXITCODE = 0
    & $cli doctor | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected doctor to fail on a missing template' }
    Move-Item -LiteralPath $tasksAway -Destination $tasksTemplate

    # CODEOWNERS: GitHub reads .github/CODEOWNERS first. A placeholder owner, or an espec path with no
    # owner, requests no review, so doctor names it. With the GitHub CLI signed in and origin on GitHub,
    # doctor also reports the errors GitHub finds in the file; when the call fails it says nothing more.
    $codeowners = Join-Path $Work '.github/CODEOWNERS'
    [System.IO.File]::WriteAllText((Join-Path $Work 'CODEOWNERS'), "/espec/ @acme/root-owners`n")
    [System.IO.File]::WriteAllText($codeowners, "/espec/changes/**/tech-proposal.md @acme/TODO-spec-maintainers   # tech leads`n/espec/specs/ <tech-leads> @acme/architects`n/espec/AGENTS.md`n")
    $out = (& $cli doctor) -join "`n"
    foreach ($want in '.github/CODEOWNERS line 1: @acme/TODO-spec-maintainers is a placeholder', '.github/CODEOWNERS line 2: <tech-leads> is a placeholder', '.github/CODEOWNERS line 3: /espec/AGENTS.md has no owner') {
      if (-not $out.Contains($want)) { throw "expected doctor to report: $want`n$out" }
    }
    if ($out.Contains('names owners for espec paths')) { throw "expected no pass for CODEOWNERS with placeholder owners:`n$out" }
    [System.IO.File]::WriteAllText($codeowners, "/espec/ @acme/tech-leads`n")
    if (-not ((& $cli doctor) -join "`n").Contains('.github/CODEOWNERS names owners for espec paths')) { throw 'doctor did not accept real owners in CODEOWNERS' }
    # A stand-in for the GitHub CLI answers for example/hub only, with the JSON the API returns.
    $stubDir = "$Work.bin"
    New-Item -ItemType Directory -Force -Path $stubDir | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $stubDir 'gh.ps1'), @'
if ($args[0] -eq 'auth') { exit 0 }
if ($args[0] -eq 'api' -and $args[3] -eq 'repos/example/hub/codeowners/errors') {
  Write-Output '{"errors":[{"line":1,"kind":"Unknown owner","path":".github/CODEOWNERS","message":"Unknown owner on line 1: make sure the team @acme/tech-leads exists\n\n  /espec/ @acme/tech-leads\n          ^"}]}'
  exit 0
}
exit 1
'@)
    $savedPath = $env:PATH
    $env:PATH = $stubDir + [System.IO.Path]::PathSeparator + $env:PATH
    try {
      git init -q -b main $Work
      git -C $Work remote add origin https://github.com/example/hub.git
      $out = (& $cli doctor) -join "`n"
      if (-not $out.Contains('GitHub finds an error in .github/CODEOWNERS on the default branch: Unknown owner on line 1')) { throw "expected doctor to report the errors GitHub finds in CODEOWNERS:`n$out" }
      git -C $Work remote set-url origin git@github.com:example/offline.git
      $out = (& $cli doctor) -join "`n"
      if ($out.Contains('GitHub finds')) { throw "expected doctor to say nothing about GitHub when the call fails:`n$out" }
    } finally { $env:PATH = $savedPath }
    Remove-Item -Recurse -Force (Join-Path $Work '.git'), $codeowners, (Join-Path $Work 'CODEOWNERS'), $stubDir

    # A fresh change is a draft: only .espec.yaml is checked. Once it says defined, the placeholders
    # left from the template fail validation.
    & $cli new proj-1-smoke --ticket PROJ-1 --title Smoke | Out-Null
    $draftMeta = Join-Path $Work 'espec/changes/proj-1-smoke/.espec.yaml'
    $draftText = [System.IO.File]::ReadAllText($draftMeta)
    if ($draftText -notmatch '(?m)^status: draft') { throw 'new did not start the change as a draft' }
    $global:LASTEXITCODE = 1
    & $cli validate proj-1-smoke | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'a draft change failed validation' }
    [System.IO.File]::WriteAllText($draftMeta, ($draftText -replace '(?m)^status: draft', 'status: defined'))
    $global:LASTEXITCODE = 0
    & $cli validate proj-1-smoke | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to fail on a defined change that still holds placeholders' }
    Remove-Item -Recurse -Force (Join-Path $Work 'espec/changes/proj-1-smoke')

    # init records the toolkit version and licence in the project.
    $version = ([System.IO.File]::ReadAllText((Join-Path $Root 'VERSION'))).Trim()
    if (([System.IO.File]::ReadAllText((Join-Path $Work 'espec/.toolkit-version'))).Trim() -ne $version) { throw 'init did not record the toolkit version' }
    if (-not (Test-Path -LiteralPath (Join-Path $Work 'espec/LICENSE.md'))) { throw 'init did not copy the licence' }
    if (((& $cli version) -join "`n") -notmatch [regex]::Escape("v$version")) { throw 'version did not print the toolkit version' }

    # A bug change starts from the bug template.
    & $cli new proj-2-bug --kind bug | Out-Null
    if ((Get-Content -Raw -LiteralPath (Join-Path $Work 'espec/changes/proj-2-bug/feature.md')) -notmatch '(?m)^# Bug:') { throw 'new --kind bug did not use the bug template' }
    if ((Get-Content -Raw -LiteralPath (Join-Path $Work 'espec/changes/proj-2-bug/.espec.yaml')) -notmatch '(?m)^kind: bug') { throw 'new --kind bug did not set kind' }
    Remove-Item -Recurse -Force (Join-Path $Work 'espec/changes/proj-2-bug')

    # The worked bug report validates as a bug: steps to reproduce, no use cases or edge cases.
    $bug = Join-Path $Work 'espec/changes/bill-171-fix-jpy-amounts-in-export'
    Copy-Item -Recurse -LiteralPath (Join-Path $Root 'examples/changes/bill-171-fix-jpy-amounts-in-export') -Destination (Join-Path $Work 'espec/changes')
    $global:LASTEXITCODE = 1
    & $cli validate bill-171-fix-jpy-amounts-in-export | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'worked bug report failed validation' }
    # The same report is not a valid feature definition: without kind: bug, validate asks for use cases.
    $bugMeta = Join-Path $bug '.espec.yaml'
    $text = [System.IO.File]::ReadAllText($bugMeta)
    [System.IO.File]::WriteAllText($bugMeta, ($text -replace '(?m)^kind: bug(\r?)$', 'kind: feature$1'))
    $global:LASTEXITCODE = 0
    & $cli validate bill-171-fix-jpy-amounts-in-export | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to ask a feature for use cases and edge cases' }
    # In the small lane the same text is a valid short definition: Why, What, Out of scope, Acceptance criteria.
    [System.IO.File]::AppendAllText($bugMeta, "lane: small`n")
    $global:LASTEXITCODE = 1
    & $cli validate bill-171-fix-jpy-amounts-in-export | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'expected the short definition to validate in the small lane' }
    Remove-Item -Recurse -Force $bug

    # depends_on must name a change that exists, active or archived.
    Copy-Item -Recurse -LiteralPath (Join-Path $Root 'examples/changes/bill-171-fix-jpy-amounts-in-export') -Destination (Join-Path $Work 'espec/changes')
    [System.IO.File]::AppendAllText($bugMeta, "depends_on: [no-such-change]`n")
    $global:LASTEXITCODE = 0
    & $cli validate bill-171-fix-jpy-amounts-in-export | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to fail on a dependency that does not exist' }
    $depArchived = Join-Path $Work 'espec/changes/archive/2026-01-15-proj-5-dep'
    $depActive = Join-Path $Work 'espec/changes/proj-6-dep'
    New-Item -ItemType Directory -Force -Path $depArchived | Out-Null
    New-Item -ItemType Directory -Force -Path $depActive | Out-Null
    $depText = [System.IO.File]::ReadAllText($bugMeta)
    [System.IO.File]::WriteAllText($bugMeta, ($depText -replace '(?m)^depends_on: \[[^\]]*\]', 'depends_on: [proj-5-dep, "proj-6-dep"]'))
    $global:LASTEXITCODE = 1
    & $cli validate bill-171-fix-jpy-amounts-in-export | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'a change whose dependencies exist failed validation' }
    # list names the dependencies, and the archived changes that are not live for everyone yet.
    [System.IO.File]::WriteAllText((Join-Path $depArchived '.espec.yaml'), "status: archived`nrollout: partial`nrollout_note: `"flag on for staff`"`n")
    $listed = (& $cli list) -join "`n"
    if ($listed -notmatch 'bill-171-fix-jpy-amounts-in-export.*needs proj-5-dep') { throw "list did not show the dependencies:`n$listed" }
    if ($listed -notmatch '2026-01-15-proj-5-dep\s+partial\s+flag on for staff') { throw "list did not show the archived change that is not live:`n$listed" }
    Remove-Item -Recurse -Force $bug
    Remove-Item -Recurse -Force $depArchived
    Remove-Item -Recurse -Force $depActive

    # The small lane starts from the short definition template.
    & $cli new proj-3-small --lane small | Out-Null
    $smallDir = Join-Path $Work 'espec/changes/proj-3-small'
    if ((Get-Content -Raw -LiteralPath (Join-Path $smallDir '.espec.yaml')) -notmatch '(?m)^lane: small') { throw 'new --lane small did not set the lane' }
    if ((Get-Content -Raw -LiteralPath (Join-Path $smallDir 'feature.md')) -match '(?m)^## Use cases') { throw 'new --lane small did not use the short definition' }
    Remove-Item -Recurse -Force $smallDir

    # The urgent lane names who declared it, holds only .espec.yaml until the paper is written,
    # and fails validation once the paper is overdue.
    $global:LASTEXITCODE = 0
    & $cli new proj-4-urgent --lane urgent | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected --lane urgent to need --declared-by' }
    & $cli new proj-4-urgent --kind bug --lane urgent --declared-by 'Priya Raghavan' | Out-Null
    $urgentDir = Join-Path $Work 'espec/changes/proj-4-urgent'
    $urgentFiles = @(Get-ChildItem -LiteralPath $urgentDir -Force | ForEach-Object { $_.Name })
    if (($urgentFiles -join ',') -ne '.espec.yaml') { throw "expected only .espec.yaml in an urgent change, got $($urgentFiles -join ',')" }
    $urgentMeta = Join-Path $urgentDir '.espec.yaml'
    $urgentText = [System.IO.File]::ReadAllText($urgentMeta)
    if ($urgentText -notmatch '(?m)^catch_up_by: [0-9]{4}-[0-9]{2}-[0-9]{2}\r?$') { throw 'new --lane urgent did not set catch_up_by' }
    if ($urgentText -notmatch '(?m)^declared_by: Priya Raghavan\r?$') { throw 'new --lane urgent did not set declared_by' }
    $global:LASTEXITCODE = 1
    & $cli validate proj-4-urgent | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'an urgent change inside its deadline failed validation' }
    if (((& $cli list) -join "`n") -notmatch 'proj-4-urgent.*urgent, paper due') { throw 'list did not show the urgent lane' }
    [System.IO.File]::WriteAllText($urgentMeta, ($urgentText -replace '(?m)^catch_up_by: [0-9-]+', 'catch_up_by: 2000-01-01'))
    $global:LASTEXITCODE = 0
    & $cli validate proj-4-urgent | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to fail on an overdue urgent change' }
    Remove-Item -Recurse -Force $urgentDir

    # The worked example must pass against the main specs it was written for (its delta is stamped).
    Copy-Item -Recurse -LiteralPath (Join-Path $Root 'examples/changes/bill-142-invoice-csv-export') -Destination (Join-Path $Work 'espec/changes')
    Get-ChildItem -LiteralPath (Join-Path $Root 'examples/specs-before') -Directory | ForEach-Object {
      Copy-Item -Recurse -LiteralPath $_.FullName -Destination (Join-Path $Work 'espec/specs')
    }
    $global:LASTEXITCODE = 1
    & $cli validate
    if ($LASTEXITCODE -ne 0) { throw 'worked example failed validation' }
    $list = (& $cli list) -join "`n"
    if ($list -notmatch 'bill-142-invoice-csv-export\s+implemented') { throw "list did not show the example:`n$list" }

    # Another change edits the same requirement in the main spec: validate and stamp refuse until --rebase.
    $listSpec = Join-Path $Work 'espec/specs/invoice-list/spec.md'
    $text = [System.IO.File]::ReadAllText($listSpec)
    $text = $text -replace '(- \*\*THEN\*\* the toolbar offers New invoice and Send reminders)(\r?\n)', '$1, in that order$2'
    [System.IO.File]::WriteAllText($listSpec, $text)
    $global:LASTEXITCODE = 0
    & $cli validate | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to catch the changed base' }
    $global:LASTEXITCODE = 0
    & $cli stamp bill-142-invoice-csv-export | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected stamp to refuse without --rebase' }
    $global:LASTEXITCODE = 1
    & $cli stamp bill-142-invoice-csv-export --rebase | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'stamp --rebase failed' }
    $global:LASTEXITCODE = 1
    & $cli validate | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'validate failed after stamp --rebase' }

    # The stamps written by this CLI read the same in the bash CLI, so the hash must match it.
    $delta = [System.IO.File]::ReadAllText((Join-Path $Work 'espec/changes/bill-142-invoice-csv-export/specs/invoice-list/spec.md'))
    if ($delta -notmatch '<!-- espec:base 216d0db9ad3d -->') { throw "stamp hash differs from the bash CLI:`n$delta" }

    # Implementation on an unapproved proposal fails.
    $tp = Join-Path $Work 'espec/changes/bill-142-invoice-csv-export/tech-proposal.md'
    $approved = [System.IO.File]::ReadAllText($tp)
    [System.IO.File]::WriteAllText($tp, $approved.Replace('**Status:** Approved', '**Status:** In review'))
    $global:LASTEXITCODE = 0
    & $cli validate | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to fail on an unapproved proposal' }
    [System.IO.File]::WriteAllText($tp, $approved)

    # Long tables are read to the end. A reader that stopped at the first match made validate report ids
    # that are in the Traceability table as missing, and stop halfway through a long review table.
    $filler = (1..3000 | ForEach-Object { "| filler $_ | a row long enough that the table takes many writes | - |" }) -join "`n"
    $long = (($approved -split "`n") | ForEach-Object { $_; if ($_ -cmatch '^\| UC-1, AC-1 \|' -or $_ -cmatch '^\| FT-1 \| Overridden \|') { $filler } }) -join "`n"
    [System.IO.File]::WriteAllText($tp, $long)
    $global:LASTEXITCODE = 1
    $out = (& $cli validate bill-142-invoice-csv-export) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "expected a change with long tables to validate:`n$out" }
    [System.IO.File]::WriteAllText($tp, $approved)

    # A forced note needs an Accepted or Overridden verdict, and an override needs a reason; naming it is not enough.
    $ftCases = @(
      @('FT-1 was discussed with product.', 'has no row'),
      @('| FT-1 | To be decided | Pending |', 'has no Accepted or Overridden verdict'),
      @('| FT-1 | Overridden | |', 'is Overridden without a reason')
    )
    foreach ($case in $ftCases) {
      [System.IO.File]::WriteAllText($tp, ($approved -replace '(?m)^\| FT-1 \| Overridden \| .*$', $case[0].Replace('$', '$$')))
      $global:LASTEXITCODE = 0
      $out = (& $cli validate) -join "`n"
      if ($LASTEXITCODE -eq 0) { throw "expected validate to fail on: $($case[0])" }
      if (-not $out.Contains("FT-1 $($case[1]) in Forced technical notes review")) { throw "expected 'FT-1 $($case[1])' for: $($case[0])" }
    }
    [System.IO.File]::WriteAllText($tp, ($approved -replace '(?m)^\| FT-1 \| Overridden \| .*$', '| FT-1 | **Accepted** | |'))
    $global:LASTEXITCODE = 1
    & $cli validate | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'expected validate to pass on an Accepted forced note' }
    [System.IO.File]::WriteAllText($tp, $approved)

    # pull-request.md needs every section once a change is implemented, Security validation included.
    $pr = Join-Path $Work 'espec/changes/bill-142-invoice-csv-export/pull-request.md'
    $prText = [System.IO.File]::ReadAllText($pr)
    [System.IO.File]::WriteAllText($pr, ($prText -replace '(?m)^## Security validation.*$', ''))
    $global:LASTEXITCODE = 0
    $out = (& $cli validate) -join "`n"
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to fail without the Security validation section' }
    if (-not $out.Contains('## Security validation')) { throw "expected the missing Security validation section to be named:`n$out" }
    [System.IO.File]::WriteAllText($pr, $prText)

    # A feature says whether it is released behind a feature flag. An Analytics section that still says
    # Requested holds the change: the definition waits for the Analytics team, unless the ticket says
    # otherwise. A missing answer is a warning, also when the project turned the follow-up on.
    $fd = Join-Path $Work 'espec/changes/bill-142-invoice-csv-export/feature.md'
    $fdText = [System.IO.File]::ReadAllText($fd)
    $analytics = "`n## Analytics`n**Analytics ticket:** ANA-45 $([char]0x00B7) **Status:** "
    $global:LASTEXITCODE = 1
    $out = (& $cli validate) -join "`n"
    if ($LASTEXITCODE -ne 0 -or -not $out.Contains('feature.md: Feature flag is answered')) { throw "expected the feature flag answer to be read:`n$out" }
    [System.IO.File]::WriteAllText($fd, $fdText + $analytics + "Requested`n")
    $global:LASTEXITCODE = 0
    $out = (& $cli validate) -join "`n"
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to hold a definition that waits for analytics' }
    if (-not $out.Contains('feature.md: Analytics is Requested')) { throw "expected the waiting Analytics section to be named:`n$out" }
    [System.IO.File]::WriteAllText($fd, $fdText + $analytics + "In parallel. Mariana Costa: the renewals cannot wait`n")
    $global:LASTEXITCODE = 1
    $out = (& $cli validate) -join "`n"
    if ($LASTEXITCODE -ne 0 -or -not $out.Contains('feature.md: Analytics is In parallel')) { throw "expected In parallel to let the definition go on:`n$out" }
    [System.IO.File]::WriteAllText($fd, ($fdText -replace '(?m)^- \*\*Required:\*\*.*$', ''))
    $config = Join-Path $Work 'espec/config.yaml'
    $configText = [System.IO.File]::ReadAllText($config)
    [System.IO.File]::WriteAllText($config, ($configText -replace '(?m)^  follow_up: disabled', '  follow_up: enabled'))
    $global:LASTEXITCODE = 1
    $out = (& $cli validate) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "a missing answer is a warning, not a failure:`n$out" }
    if (-not $out.Contains("'## Feature flag' does not say whether a flag is required")) { throw "expected a warning for a definition with no feature flag answer:`n$out" }
    if (-not $out.Contains("analytics.follow_up is enabled and there is no '## Analytics' section")) { throw "expected a warning for a missing Analytics section when the follow-up is on:`n$out" }
    if (((& $cli doctor) -join "`n") -notmatch 'analytics\.follow_up is enabled') { throw 'doctor did not read analytics.follow_up: enabled' }
    if (((& $cli doctor) -join "`n") -notmatch 'analytics\.template is espec/templates/analytics-ticket\.md') { throw 'doctor did not check analytics.template' }
    # Ticket moves are on unless the project turns them off. A key under tickets.columns that espec
    # does not know is a warning: its name would never be used. So is an analytics template that is
    # not there.
    $moved = $configText -replace '(?m)^  move: enabled', '  move: disabled'
    $moved = $moved -replace '(?m)^      further_discovery:', '      further_discovry:'
    $moved = $moved -replace '(?m)^    archive:', '    arhive:'
    $moved = $moved -replace '(?m)^  follow_up: disabled', '  follow_up: enabled'
    $moved = $moved -replace '(?m)^  template: espec/templates/analytics-ticket\.md', '  template: docs/analytics.md'
    $moved = $moved -replace '(?m)^  template: espec/templates/flag-removal-ticket\.md', '  template: docs/flag.md'
    [System.IO.File]::WriteAllText($config, $moved)
    $out = (& $cli doctor) -join "`n"
    if (-not $out.Contains('tickets.move is disabled')) { throw "doctor did not read tickets.move: disabled:`n$out" }
    if (-not $out.Contains("has 'assess.further_discovry'")) { throw "expected a warning for an unknown key under tickets.columns:`n$out" }
    if (-not $out.Contains("has 'arhive'")) { throw "expected a warning for an unknown command under tickets.columns:`n$out" }
    if ($out.Contains("has 'assess.started'")) { throw "a known key under tickets.columns is not a warning:`n$out" }
    if (-not $out.Contains("analytics.template in espec/config.yaml is 'docs/analytics.md'")) { throw "expected a warning for an analytics template that does not exist:`n$out" }
    # A change that created a feature flag leaves a ticket for removing it, unless the project says no.
    if (-not $out.Contains("feature_flags.template in espec/config.yaml is 'docs/flag.md'")) { throw "expected a warning for a flag removal template that does not exist:`n$out" }
    [System.IO.File]::WriteAllText($config, ($configText -replace '(?m)^  removal_ticket: enabled', '  removal_ticket: disabled'))
    if (((& $cli doctor) -join "`n") -notmatch 'feature_flags\.removal_ticket is disabled') { throw 'doctor did not read feature_flags.removal_ticket: disabled' }
    # ai.allowed is read as a flow list or a block list. A name espec does not know is a warning.
    [System.IO.File]::WriteAllText($config, ($configText -replace '(?m)^  allowed: \[\]', '  allowed: [github-copilot, "codex", copilt]   # engineering'))
    $out = (& $cli doctor) -join "`n"
    if (-not $out.Contains('ai.allowed: github-copilot, codex, copilt')) { throw "doctor did not read ai.allowed as a flow list:`n$out" }
    if (-not $out.Contains("ai.allowed in espec/config.yaml has 'copilt'")) { throw "expected a warning for an unknown name in ai.allowed:`n$out" }
    if ($out.Contains("has 'codex'")) { throw "a known assistant is not a warning:`n$out" }
    $block = $configText -replace '(?m)^  allowed: \[\]', '  allowed:'
    $block = $block -replace '(?m)^  #  - claude-code', '    - claude-code   # developers'
    $block = $block -replace '(?m)^  #  - m365-copilot', '    - m365-copilot'
    [System.IO.File]::WriteAllText($config, $block)
    $out = (& $cli doctor) -join "`n"
    if (-not $out.Contains('ai.allowed: claude-code, m365-copilot')) { throw "doctor did not read ai.allowed as a block list:`n$out" }
    [System.IO.File]::WriteAllText($config, $configText)
    [System.IO.File]::WriteAllText($fd, $fdText)

    # Success metrics are written so an automation can read them after release. The worked example
    # passes, and espec metrics prints them as JSON, for an active change and for an archived one by its
    # short name.
    $global:LASTEXITCODE = 1
    $out = (& $cli validate) -join "`n"
    if ($LASTEXITCODE -ne 0 -or -not $out.Contains('feature.md: Success metrics can be read by an automation')) { throw "expected the success metrics to be readable:`n$out" }
    $global:LASTEXITCODE = 1
    $out = (& $cli metrics bill-142-invoice-csv-export) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "espec metrics failed on the worked example:`n$out" }
    foreach ($want in @('"id": "SM-1"', '"target": ">= 60%"', '"id": "GM-1"', '"must_stay": "<= 1.5s"', '"design": "Staged rollout"',
        '"feature_flag_required": "Yes"', '"kpi": "Support contacts per 100 active organisations"')) {
      if (-not $out.Contains($want)) { throw "espec metrics lacks ${want}:`n$out" }
    }
    $json = $out | ConvertFrom-Json
    if (@($json.metrics).Count -ne 4 -or @($json.guardrails).Count -ne 3) { throw "expected 4 metrics and 3 guardrails:`n$out" }
    $active = Join-Path $Work 'espec/changes/bill-142-invoice-csv-export'
    $archived = Join-Path $Work 'espec/changes/archive/2026-12-01-bill-142-invoice-csv-export'
    New-Item -ItemType Directory -Force -Path (Join-Path $Work 'espec/changes/archive') | Out-Null
    Move-Item -LiteralPath $active -Destination $archived
    Add-Content -LiteralPath (Join-Path $archived '.espec.yaml') -Value "released: 2026-12-01`nmetrics_review_due: 2027-03-31"
    $out = (& $cli metrics bill-142-invoice-csv-export) -join "`n"
    if (-not $out.Contains('"released": "2026-12-01"')) { throw "espec metrics did not read the archived change:`n$out" }
    Move-Item -LiteralPath $archived -Destination $active
    $meta = Join-Path $active '.espec.yaml'
    [System.IO.File]::WriteAllText($meta, ([System.IO.File]::ReadAllText($meta) -replace '(?m)^(released|metrics_review_due): .*\r?\n?', ''))
    # A metric an automation cannot read fails validate and espec metrics.
    $broken = $fdText -replace '(?m)^- \*\*Target:\*\* >= 60%', '- **Target:** sixty percent'
    $broken = $broken -replace '(?m)^- \*\*Required:\*\* Yes', '- **Required:** No'
    [System.IO.File]::WriteAllText($fd, $broken)
    $global:LASTEXITCODE = 0
    $out = (& $cli validate) -join "`n"
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to fail on a target that is not a comparison' }
    if (-not $out.Contains("SM-1: Target 'sixty percent' is not a comparison")) { throw "expected the unreadable target to be named:`n$out" }
    if (-not $out.Contains('Experiment: a staged rollout needs Feature flag Required: Yes')) { throw "expected a staged rollout without a flag to be named:`n$out" }
    $global:LASTEXITCODE = 0
    & $cli metrics bill-142-invoice-csv-export 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected espec metrics to fail on a target that is not a comparison' }
    # Free-text metrics, written before the format, are a warning.
    $free = [regex]::Replace($fdText, '(?ms)^## Success metrics\r?\n.*?(?=^## )', "## Success metrics`n`n- 60% of finance users export within 60 days.`n`n")
    [System.IO.File]::WriteAllText($fd, $free)
    $global:LASTEXITCODE = 1
    $out = (& $cli validate) -join "`n"
    if ($LASTEXITCODE -ne 0 -or -not $out.Contains("'## Success metrics' has no '### SM-n' entries")) { throw "expected free-text metrics to be a warning:`n$out" }
    [System.IO.File]::WriteAllText($fd, $fdText)

    # After the archive the main specs hold the delta's text, which counts as already applied.
    Remove-Item -Recurse -Force (Join-Path $Work 'espec/specs/invoice-list'), (Join-Path $Work 'espec/specs/invoice-export') -ErrorAction SilentlyContinue
    Get-ChildItem -LiteralPath (Join-Path $Root 'examples/specs') -Directory | ForEach-Object {
      Copy-Item -Recurse -LiteralPath $_.FullName -Destination (Join-Path $Work 'espec/specs')
    }
    $global:LASTEXITCODE = 1
    & $cli validate | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'worked example failed validation against the archived specs' }

    # The small-lane example is one pull request: the short definition, the short proposal, a delta stamped
    # against the specs as the archive of BILL-142 left them, the tasks and the description.
    Copy-Item -Recurse -LiteralPath (Join-Path $Root 'examples/changes/bill-176-rename-export-button') -Destination (Join-Path $Work 'espec/changes')
    $global:LASTEXITCODE = 1
    & $cli validate bill-176-rename-export-button | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'the small-lane example failed validation' }
    if (((& $cli list) -join "`n") -notmatch 'bill-176-rename-export-button.*implemented.*small') { throw 'list did not show the small-lane example' }
    # Until the reviewer sets the status line to Approved, validate fails it: that is the gate.
    $sp = Join-Path $Work 'espec/changes/bill-176-rename-export-button/tech-proposal.md'
    $spText = [System.IO.File]::ReadAllText($sp)
    [System.IO.File]::WriteAllText($sp, $spText.Replace('**Status:** Approved', '**Status:** In review'))
    $global:LASTEXITCODE = 0
    $out = (& $cli validate bill-176-rename-export-button) -join "`n"
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to hold the small-lane example until it is approved' }
    if (-not $out.Contains('status line must be Approved')) { throw "expected the small-lane example to fail on the status line:`n$out" }
    [System.IO.File]::WriteAllText($sp, $spText)
    # In a spec hub every task group but QA verification starts with the repository it changes, by its
    # label or, without one, its name, and the proposal has a ### Repo: sub-section for that repository
    # in each section that takes one. Groups out of the order of repos: are a warning.
    $st = Join-Path $Work 'espec/changes/bill-176-rename-export-button/tasks.md'
    $stText = [System.IO.File]::ReadAllText($st)
    $hubCfgPath = Join-Path $Work 'espec/config.yaml'
    $hubCfg = [System.IO.File]::ReadAllText($hubCfgPath)
    $withRepo = { param([string[]]$Ids) (($spText -split "`n") | ForEach-Object { $_; if ($_.TrimEnd([char]13) -cmatch '^## (Context|Approach|Test strategy)$') { foreach ($i in $Ids) { ''; "### Repo: $i" } } }) -join "`n" }
    [System.IO.File]::WriteAllText($hubCfgPath, ($hubCfg -replace '(?m)^repos: \[\]', "repos:`n  - name: shared-ui`n    url: https://example.com/shared-ui.git`n  - name: invoices-web-app`n    url: https://example.com/invoices-web-app.git`n    label: web"))
    $global:LASTEXITCODE = 0
    $out = (& $cli validate bill-176-rename-export-button) -join "`n"
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to apply the spec hub conventions' }
    foreach ($want in 'Spec hub: shared-ui, web', "group '1. Label' does not start with the [<repository>] it changes (shared-ui, web)", "no '### Repo: <repository>' sub-section: in a spec hub, Context, Approach and Test strategy have one") {
      if (-not $out.Contains($want)) { throw "expected validate to report: $want`n$out" }
    }
    [System.IO.File]::WriteAllText($st, ($stText -replace '(?m)^## 1\. Label(?=\r?$)', '## 1. [web] Label'))
    [System.IO.File]::WriteAllText($sp, (& $withRepo @('web')))
    $global:LASTEXITCODE = 1
    $out = (& $cli validate bill-176-rename-export-button) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "expected the hub conventions to pass:`n$out" }
    [System.IO.File]::WriteAllText($st, ($stText -replace '(?m)^## 1\. Label(?=\r?$)', '## 1. [invoices-web-app] Label'))
    $global:LASTEXITCODE = 0
    $out = (& $cli validate bill-176-rename-export-button) -join "`n"
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to ask for the label' }
    if (-not $out.Contains('names invoices-web-app by its name: use its label, web')) { throw "expected validate to name the label of a labelled repository:`n$out" }
    [System.IO.File]::WriteAllText($st, ($stText -replace '(?m)^## 1\. Label(?=\r?$)', '## 1. [web] Label') + "`n## 2. [shared-ui] Plural helper`n`n- [x] 2.1 Add the helper and verify ``npm test```n")
    $global:LASTEXITCODE = 0
    $out = (& $cli validate bill-176-rename-export-button) -join "`n"
    if ($LASTEXITCODE -eq 0) { throw 'expected a Repo sub-section for shared-ui' }
    if (-not $out.Contains("'## Approach' has no '### Repo:' sub-section for: shared-ui")) { throw "expected the missing Repo sub-section to be named:`n$out" }
    [System.IO.File]::WriteAllText($sp, (& $withRepo @('web', 'shared-ui')))
    $global:LASTEXITCODE = 1
    $out = (& $cli validate bill-176-rename-export-button) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "expected groups out of order to be a warning only:`n$out" }
    if (-not $out.Contains("group '2. [shared-ui] Plural helper' comes after a group for web")) { throw "expected a warning for task groups out of the order of repos::`n$out" }
    [System.IO.File]::WriteAllText($hubCfgPath, $hubCfg)
    Remove-Item -Recurse -Force (Join-Path $Work 'espec/changes/bill-176-rename-export-button')

    # The urgent-lane example is the record written after the fix: a bug report, the short proposal and
    # the tasks, with no delta and no pull-request.md. Its date has passed, so validate fails it on the
    # deadline alone and says what is late. With the date ahead the record is valid.
    Copy-Item -Recurse -LiteralPath (Join-Path $Root 'examples/changes/bill-180-fix-export-timeout') -Destination (Join-Path $Work 'espec/changes')
    $um = Join-Path $Work 'espec/changes/bill-180-fix-export-timeout/.espec.yaml'
    $global:LASTEXITCODE = 0
    $out = (& $cli validate bill-180-fix-export-timeout) -join "`n"
    if ($LASTEXITCODE -eq 0) { throw 'expected validate to fail the urgent example on its date' }
    if (-not $out.Contains('The record is written: get it approved and close it with /espec-archive bill-180-fix-export-timeout')) { throw "expected the overdue urgent example to point to the archive:`n$out" }
    if ($out -notmatch '(?m)^\d+ checks, 1 failures\s*$') { throw "expected the urgent example to fail on its date only:`n$out" }
    $umText = [System.IO.File]::ReadAllText($um)
    [System.IO.File]::WriteAllText($um, ($umText -replace '(?m)^catch_up_by: [0-9-]*', 'catch_up_by: 2999-12-31'))
    $global:LASTEXITCODE = 1
    & $cli validate bill-180-fix-export-timeout | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'the urgent-lane example failed validation with its date ahead' }
    if (((& $cli list) -join "`n") -notmatch 'bill-180-fix-export-timeout.*in-progress.*5/6.*urgent, paper due 2999-12-31') { throw 'list did not show the urgent-lane example' }
    Remove-Item -Recurse -Force (Join-Path $Work 'espec/changes/bill-180-fix-export-timeout')

    # repos: nothing to do without a list, clones then fast-forwards the listed repos, clones related_repos,
    # rejects bad names and a name listed twice.
    if (((& $cli repos) -join "`n") -notmatch 'No repos or related_repos listed') { throw 'repos did not report an empty list' }
    $src = "$Work.src"
    git init -q -b main $src
    git -C $src -c user.name=smoke -c user.email=smoke@example.com commit -q --allow-empty -m init
    $cfgPath = Join-Path $Work 'espec/config.yaml'
    $cfg = [System.IO.File]::ReadAllText($cfgPath)
    [System.IO.File]::WriteAllText($cfgPath, ($cfg -replace '(?m)^repos: \[\]', "repos:`n  - name: app`n    url: '$src'`n    branch: main"))
    if (((& $cli repos) -join "`n") -notmatch 'cloned') { throw 'repos did not clone' }
    if (-not (Test-Path -LiteralPath (Join-Path $Work 'repos/app/.git'))) { throw 'expected repos/app to be cloned' }
    if (((& $cli repos) -join "`n") -notmatch 'updated') { throw 'repos did not update' }
    if (((& $cli repos --no-pull) -join "`n") -notmatch 'skipped') { throw 'repos --no-pull did not skip' }
    [System.IO.File]::WriteAllText($cfgPath, ($cfg -replace '(?m)^repos: \[\]', "repos:`n  - name: bad/name`n    url: x"))
    $global:LASTEXITCODE = 0
    & $cli repos 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected repos to reject a bad name' }
    [System.IO.File]::WriteAllText($cfgPath, ($cfg -replace '(?m)^related_repos: \[\]', "related_repos:`n  - name: api`n    url: '$src'`n    about: the backend"))
    if (((& $cli repos) -join "`n") -notmatch 'cloned     repos/api') { throw 'repos did not clone a related repository' }
    if (-not (Test-Path -LiteralPath (Join-Path $Work 'repos/api/.git'))) { throw 'expected repos/api to be cloned from related_repos' }
    $twice = $cfg -replace '(?m)^repos: \[\]', "repos:`n  - name: api`n    url: '$src'"
    [System.IO.File]::WriteAllText($cfgPath, ($twice -replace '(?m)^related_repos: \[\]', "related_repos:`n  - name: api`n    url: '$src'"))
    $global:LASTEXITCODE = 0
    & $cli repos 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected repos to reject a name listed twice' }
    # A repository with submodules and Git LFS files comes complete: repos initialises its submodules
    # after the clone and after a fast-forward, and pulls its LFS files, or warns when git-lfs is not
    # installed. Local submodules need the file protocol, which git turns off by default; skipping the
    # smudge filter leaves the LFS files as pointers, as on a machine where git-lfs was never set up.
    $gitEnv = @{ GIT_CONFIG_COUNT = '1'; GIT_CONFIG_KEY_0 = 'protocol.file.allow'; GIT_CONFIG_VALUE_0 = 'always'; GIT_LFS_SKIP_SMUDGE = '1' }
    foreach ($k in $gitEnv.Keys) { Set-Item -Path "env:$k" -Value $gitEnv[$k] }
    try {
      $sub = "$Work.sub"; $full = "$Work.full"
      git init -q -b main $sub
      [System.IO.File]::WriteAllText((Join-Path $sub 'one.txt'), "one`n")
      git -C $sub add one.txt
      git -C $sub -c user.name=smoke -c user.email=smoke@example.com commit -q -m one
      git init -q -b main $full
      git -C $full submodule add -q $sub lib
      git lfs version 2>$null | Out-Null
      $lfs = ($LASTEXITCODE -eq 0)
      if ($lfs) { git -C $full lfs install --local | Out-Null }
      [System.IO.File]::WriteAllText((Join-Path $full '.gitattributes'), "*.bin filter=lfs diff=lfs merge=lfs -text`n")
      [System.IO.File]::WriteAllText((Join-Path $full 'data.bin'), "large`n")
      git -C $full add .gitattributes data.bin
      git -C $full -c user.name=smoke -c user.email=smoke@example.com commit -q -m full
      [System.IO.File]::WriteAllText($cfgPath, ($cfg -replace '(?m)^repos: \[\]', "repos:`n  - name: full`n    url: '$full'"))
      $out = (& $cli repos) -join "`n"
      if (-not $out.Contains('submodules repos/full (initialised)') -or -not (Test-Path -LiteralPath (Join-Path $Work 'repos/full/lib/one.txt'))) { throw "expected repos to initialise the submodules of a new clone:`n$out" }
      if ($lfs) {
        if ([System.IO.File]::ReadAllText((Join-Path $Work 'repos/full/data.bin')).Trim() -cne 'large') { throw "expected repos to pull the Git LFS files:`n$out" }
      } elseif (-not $out.Contains('repos/full uses Git LFS and git-lfs is not installed')) { throw "expected a warning for Git LFS files without git-lfs:`n$out" }
      [System.IO.File]::WriteAllText((Join-Path $sub 'two.txt'), "two`n")
      git -C $sub add two.txt
      git -C $sub -c user.name=smoke -c user.email=smoke@example.com commit -q -m two
      git -C $full submodule update -q --remote lib 2>$null
      git -C $full add lib
      git -C $full -c user.name=smoke -c user.email=smoke@example.com commit -q -m 'move lib'
      $out = (& $cli repos) -join "`n"
      if (-not $out.Contains('updated    repos/full') -or -not (Test-Path -LiteralPath (Join-Path $Work 'repos/full/lib/two.txt'))) { throw "expected repos to update the submodules after a fast-forward:`n$out" }
    } finally { foreach ($k in $gitEnv.Keys) { Remove-Item -Path "env:$k" -ErrorAction SilentlyContinue } }
    Remove-Item -Recurse -Force $sub, $full
    [System.IO.File]::WriteAllText($cfgPath, $cfg)
    Remove-Item -Recurse -Force (Join-Path $Work 'repos'), $src

    # init and update refuse to run from inside a project.
    $global:LASTEXITCODE = 0
    & $cli update . 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected update from inside a project to refuse' }
  } finally { Pop-Location }

  # update from the toolkit is idempotent right after init, and restores a missing command wrapper.
  Remove-Item -LiteralPath (Join-Path $Work '.claude/commands/espec-assess.md')
  $global:LASTEXITCODE = 1
  $upd = (& (Join-Path $Root 'bin/espec.ps1') update $Work) -join "`n"
  if ($LASTEXITCODE -ne 0) { throw "update from the toolkit failed:`n$upd" }
  if ($upd -notmatch 'unchanged') { throw "update did not report unchanged files:`n$upd" }
  if ($upd -notmatch 'created    \.claude[/\\]commands[/\\]espec-assess\.md') { throw "update did not restore the espec-assess wrapper:`n$upd" }

  # update reports a managed file the toolkit no longer ships, and leaves it in place.
  $gone = Join-Path $Work '.github/prompts/espec-gone.prompt.md'
  [System.IO.File]::WriteAllText($gone, '')
  $upd = (& (Join-Path $Root 'bin/espec.ps1') update $Work) -join "`n"
  if ($upd -notmatch 'orphaned   \.github[/\\]prompts[/\\]espec-gone\.prompt\.md') { throw "update did not report the orphaned prompt file:`n$upd" }
  if (-not (Test-Path -LiteralPath $gone)) { throw 'update deleted a file it only reports' }
  Remove-Item -LiteralPath $gone

  # update refreshes the espec block in AGENTS.md, CLAUDE.md and GEMINI.md and keeps the project's own text.
  $agents = Join-Path $Work 'AGENTS.md'
  $claude = Join-Path $Work 'CLAUDE.md'
  $gemini = Join-Path $Work 'GEMINI.md'
  [System.IO.File]::WriteAllText($agents, "# Team rules`n`nUse tabs.`n`n" + $entry.Replace('say so and stop', 'carry on') + "`nMore team rules.`n")
  [System.IO.File]::WriteAllText($claude, '@AGENTS.md')
  $upd = (& (Join-Path $Root 'bin/espec.ps1') update $Work) -join "`n"
  if (-not $upd.Contains('updated    AGENTS.md (espec block)')) { throw "update did not refresh the block in AGENTS.md:`n$upd" }
  if (-not $upd.Contains('appended   CLAUDE.md (espec block)')) { throw "update did not append the block to CLAUDE.md:`n$upd" }
  if (-not $upd.Contains('unchanged  GEMINI.md')) { throw "update changed GEMINI.md:`n$upd" }
  $want = "# Team rules`n`nUse tabs.`n`n" + $entry + "`nMore team rules.`n"
  if ([System.IO.File]::ReadAllText($agents) -cne $want) { throw 'update did not restore the block and keep the text around it in AGENTS.md' }
  if ([System.IO.File]::ReadAllText($claude) -cne ("@AGENTS.md`n`n" + $entry)) { throw 'update did not append the block after the existing CLAUDE.md text' }
  $upd = (& (Join-Path $Root 'bin/espec.ps1') update $Work) -join "`n"
  if ($upd -match '(updated|appended) +(AGENTS|CLAUDE|GEMINI)') { throw "a second update changed a root file:`n$upd" }
  # A file with a start marker and no end marker is left alone.
  $broken = ([System.IO.File]::ReadAllText($gemini) -replace '(?m)^<!-- espec:end.*\n', '')
  [System.IO.File]::WriteAllText($gemini, $broken)
  $upd = (& (Join-Path $Root 'bin/espec.ps1') update $Work) -join "`n"
  if (-not $upd.Contains('skipped    GEMINI.md')) { throw "update did not skip GEMINI.md without an end marker:`n$upd" }
  if ([System.IO.File]::ReadAllText($gemini) -cne $broken) { throw 'update changed a GEMINI.md it should skip' }

  Write-Output 'PowerShell CLI smoke test passed'
} catch {
  Write-Output "FAILED: $($_.Exception.Message)"
  Write-Output $_.InvocationInfo.PositionMessage
  Write-Output $_.ScriptStackTrace
  throw
} finally {
  Remove-Item -Recurse -Force $Work, "$Work.bin", "$Work.sub", "$Work.full" -ErrorAction SilentlyContinue
}
