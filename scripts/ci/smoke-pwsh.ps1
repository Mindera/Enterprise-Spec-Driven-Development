# Smoke test for the PowerShell CLI: every command, the worked examples, and the pull request step of
# the validate workflow.
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Work = Join-Path ([System.IO.Path]::GetTempPath()) ('espec-smoke-' + [guid]::NewGuid().ToString('N'))
$Extra = Join-Path ([System.IO.Path]::GetTempPath()) ('espec-smoke-extra-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Work | Out-Null
New-Item -ItemType Directory -Path $Extra | Out-Null
$Toolkit = Join-Path $Root 'bin/espec.ps1'
$Utf8 = New-Object System.Text.UTF8Encoding $false
$OnWindows = [System.IO.Path]::DirectorySeparatorChar -eq [char]'\'
$Origin = (Get-Location).Path

# A text file with exactly these characters: UTF-8, no byte order mark, the line endings as written.
function Write-Text([string]$Path, [string]$Text) { [System.IO.File]::WriteAllText($Path, $Text, $Utf8) }
function Read-Text([string]$Path) { return [System.IO.File]::ReadAllText($Path) }

# Runs a CLI and returns its exit code (Code), what it printed (Out) and what it wrote to standard
# error (Err). The CLI writes its errors with [Console]::Error, which a redirection does not see.
function Invoke-Espec([string]$Cli, [string[]]$CliArgs) {
  $global:LASTEXITCODE = -1
  $console = [Console]::Error
  $writer = New-Object System.IO.StringWriter
  [Console]::SetError($writer)
  try { $lines = @(& $Cli @CliArgs) } finally { [Console]::SetError($console) }
  return [pscustomobject]@{ Code = $LASTEXITCODE; Out = ($lines -join "`n"); Err = $writer.ToString() }
}
# What a CLI run that must succeed printed.
function Get-EspecOutput([string]$Cli, [string[]]$CliArgs, [string]$Message) {
  $r = Invoke-Espec $Cli $CliArgs
  if ($r.Code -ne 0) { throw "$Message (exit $($r.Code)):`n$($r.Out)`n$($r.Err)" }
  return $r.Out
}
# What a CLI run that must fail printed, followed by what it wrote to standard error.
function Get-EspecFailure([string]$Cli, [string[]]$CliArgs, [string]$Message) {
  $r = Invoke-Espec $Cli $CliArgs
  if ($r.Code -ne 1) { throw "$Message (exit $($r.Code)):`n$($r.Out)" }
  return ($r.Out + "`n" + $r.Err)
}
function Assert-Has([string]$Text, [string]$Want, [string]$Message) { if (-not $Text.Contains($Want)) { throw "${Message}:`n$Text" } }
function Assert-Lacks([string]$Text, [string]$Unwanted, [string]$Message) { if ($Text.Contains($Unwanted)) { throw "${Message}:`n$Text" } }

# Copies what a folder holds, dot files included, into another folder, which is created. The paths
# are read as they are written, so brackets in a name are not a pattern.
function Copy-Tree([string]$Source, [string]$Target) {
  $top = [System.IO.Path]::GetFullPath($Source).TrimEnd('\', '/')
  [System.IO.Directory]::CreateDirectory($Target) | Out-Null
  foreach ($d in [System.IO.Directory]::GetDirectories($top, '*', [System.IO.SearchOption]::AllDirectories)) {
    [System.IO.Directory]::CreateDirectory((Join-Path $Target $d.Substring($top.Length + 1))) | Out-Null
  }
  foreach ($f in [System.IO.Directory]::GetFiles($top, '*', [System.IO.SearchOption]::AllDirectories)) {
    [System.IO.File]::Copy($f, (Join-Path $Target $f.Substring($top.Length + 1)), $true)
  }
}
# The files under a folder and the hash of each, as one text: equal before and after when nothing
# was added, removed or changed.
function Get-TreeState([string]$Folder) {
  $top = [System.IO.Path]::GetFullPath($Folder).TrimEnd('\', '/')
  $files = @([System.IO.Directory]::GetFiles($top, '*', [System.IO.SearchOption]::AllDirectories) | Sort-Object)
  return (@($files | ForEach-Object { $_.Substring($top.Length) + ' ' + (Get-FileHash -LiteralPath $_).Hash }) -join "`n")
}
# A fresh project under $Extra. The location moves there, as cd does in the bash smoke test.
function Enter-Project([string]$Name) {
  $project = Join-Path $Extra $Name
  Get-EspecOutput $Toolkit @('init', $project) "init failed for the project $Name" | Out-Null
  Set-Location -LiteralPath $project
  return $project
}
# The worked example in a project: the change, and the main specs as they were before it.
function Copy-Example([string]$Project) {
  Copy-Tree (Join-Path $Root 'examples/changes/bill-142-invoice-csv-export') (Join-Path $Project 'espec/changes/bill-142-invoice-csv-export')
  Copy-Tree (Join-Path $Root 'examples/specs-before') (Join-Path $Project 'espec/specs')
}
# Runs git in a folder with a fixed identity, and stops the test when git fails.
function Invoke-TestGit([string]$Folder, [string[]]$GitArgs) {
  & git -C $Folder -c user.name=smoke -c user.email=smoke@example.com @GitArgs | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "git $($GitArgs -join ' ') failed in $Folder" }
}
# True when a program is installed, runs with these arguments and exits with 0. What it prints is dropped.
function Test-Runs([string]$Program, [string[]]$ProgramArgs) {
  if (-not (Get-Command $Program -ErrorAction SilentlyContinue)) { return $false }
  $saved = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
  try { & $Program @ProgramArgs 2>$null | Out-Null } finally { $ErrorActionPreference = $saved }
  return ($LASTEXITCODE -eq 0)
}
# The .espec.yaml of a change, its lines given with | between them.
function New-Meta([string]$Project, [string]$Change, [string]$Lines) {
  $folder = Join-Path $Project "espec/changes/$Change"
  [System.IO.Directory]::CreateDirectory($folder) | Out-Null
  Write-Text (Join-Path $folder '.espec.yaml') ($Lines.Replace('|', "`n") + "`n")
}
# A main spec and a delta spec from their lines, written with LF. A delta makes its change, with
# status proposed, when the change has no .espec.yaml yet.
function Write-MainSpec([string]$Project, [string]$Capability, [string[]]$Lines) {
  $folder = Join-Path $Project "espec/specs/$Capability"
  [System.IO.Directory]::CreateDirectory($folder) | Out-Null
  Write-Text (Join-Path $folder 'spec.md') (($Lines -join "`n") + "`n")
}
function Write-Delta([string]$Project, [string]$Change, [string]$Capability, [string[]]$Lines) {
  $folder = Join-Path $Project "espec/changes/$Change/specs/$Capability"
  [System.IO.Directory]::CreateDirectory($folder) | Out-Null
  $meta = Join-Path $Project "espec/changes/$Change/.espec.yaml"
  if (-not [System.IO.File]::Exists($meta)) { Write-Text $meta "status: proposed`n" }
  Write-Text (Join-Path $folder 'spec.md') (($Lines -join "`n") + "`n")
}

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
    # A new project moves no ticket until the team turns the moves on.
    if ($doctor -notmatch 'tickets\.move is disabled') { throw "expected a new project to start with tickets.move: disabled:`n$doctor" }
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
    # An entry that owns every file owns the espec paths too. /* owns the files of the root only.
    [System.IO.File]::WriteAllText($codeowners, "* @acme/everyone`n")
    $out = (& $cli doctor) -join "`n"
    if (-not $out.Contains('.github/CODEOWNERS names owners for espec paths')) { throw "expected doctor to accept an owner of every file in CODEOWNERS:`n$out" }
    [System.IO.File]::WriteAllText($codeowners, "* @acme/TODO-everyone`n")
    $out = (& $cli doctor) -join "`n"
    if (-not $out.Contains('.github/CODEOWNERS line 1: @acme/TODO-everyone is a placeholder')) { throw "expected doctor to name a placeholder that owns every file:`n$out" }
    [System.IO.File]::WriteAllText($codeowners, "/* @acme/everyone`n")
    $out = (& $cli doctor) -join "`n"
    if (-not $out.Contains('.github/CODEOWNERS names no owner for espec paths')) { throw "expected doctor not to read /* as an owner of espec paths:`n$out" }
    [System.IO.File]::WriteAllText($codeowners, "/espec/ @acme/tech-leads`n")
    # A stand-in for the GitHub CLI answers for example/hub only, with the JSON the API returns.
    $stubDir = "$Work.bin"
    New-Item -ItemType Directory -Force -Path $stubDir | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $stubDir 'gh.ps1'), @'
if ($args[0] -eq 'auth') { exit 0 }
if ($args[0] -eq 'api' -and $args[3] -eq 'repos/example/hub/codeowners/errors') {
  Write-Output '{"errors":[{"line":1,"kind":"Unknown owner","path":".github/CODEOWNERS","message":"Unknown owner on line 1: make sure the team @acme/tech-leads exists\n\n  /espec/ @acme/tech-leads\n          ^"}]}'
  exit 0
}
if ($args[0] -eq 'api' -and $args[3] -eq 'repos/example/slow/codeowners/errors') { Start-Sleep -Seconds 8; exit 0 }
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
      # GitHub that does not answer: doctor stops waiting, says so and goes on.
      git -C $Work remote set-url origin https://github.com/example/slow.git
      $env:ESPEC_GH_TIMEOUT = '1'
      $watch = [System.Diagnostics.Stopwatch]::StartNew()
      $out = (& $cli doctor) -join "`n"
      $watch.Stop()
      if (-not $out.Contains('GitHub did not answer (waited 1 s): the CODEOWNERS file of the default branch was not checked')) { throw "expected doctor to say that GitHub did not answer:`n$out" }
      if ($watch.Elapsed.TotalSeconds -ge 6) { throw "expected doctor to stop waiting for GitHub after the limit, not after $([int]$watch.Elapsed.TotalSeconds) s" }
    } finally { $env:PATH = $savedPath; Remove-Item Env:ESPEC_GH_TIMEOUT -ErrorAction SilentlyContinue }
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
    if ((Get-FileHash -LiteralPath (Join-Path $Root 'LICENSE.md')).Hash -ne (Get-FileHash -LiteralPath (Join-Path $Work 'espec/LICENSE.md')).Hash) { throw 'init did not copy the licence byte for byte' }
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
    if (-not $out.Contains("pull-request.md: missing section(s): '## Security validation'")) { throw "expected the missing Security validation section to be named:`n$out" }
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
    # A project turns ticket moves on, and a config from before the setting existed (no tickets.move
    # line) still means enabled. A key under tickets.columns that espec does not know is a warning: its
    # name would never be used. So is an analytics template that is not there.
    [System.IO.File]::WriteAllText($config, ($configText -replace '(?m)^  move: disabled[^\n]*\n', ''))
    $out = (& $cli doctor) -join "`n"
    if (-not $out.Contains('tickets.move is enabled')) { throw "expected a config with no tickets.move line to mean enabled:`n$out" }
    $moved = $configText -replace '(?m)^  move: disabled', '  move: enabled'
    $moved = $moved -replace '(?m)^      further_discovery:', '      further_discovry:'
    $moved = $moved -replace '(?m)^    archive:', '    arhive:'
    $moved = $moved -replace '(?m)^  follow_up: disabled', '  follow_up: enabled'
    $moved = $moved -replace '(?m)^  template: espec/templates/analytics-ticket\.md', '  template: docs/analytics.md'
    $moved = $moved -replace '(?m)^  template: espec/templates/flag-removal-ticket\.md', '  template: docs/flag.md'
    [System.IO.File]::WriteAllText($config, $moved)
    $out = (& $cli doctor) -join "`n"
    if (-not $out.Contains('tickets.move is enabled')) { throw "doctor did not read tickets.move: enabled:`n$out" }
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
    $r = Invoke-Espec $cli @('metrics', 'bill-142-invoice-csv-export')
    if ($r.Code -ne 1) { throw 'expected espec metrics to fail on a target that is not a comparison' }
    Assert-Has $r.Err "bill-142-invoice-csv-export: SM-1: Target 'sixty percent'" 'expected espec metrics to name the unreadable target'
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
    # A heading inside a code block is text: it names no repository and ends no section.
    $fenced = (($spText -split "`n") | ForEach-Object {
      $_
      $h = $_.TrimEnd([char]13)
      if ($h -ceq '## Context') { ''; '```markdown'; '## Approach'; '### Repo: nowhere'; '```' }
      if ($h -cmatch '^## (Context|Approach|Test strategy)$') { foreach ($i in 'web', 'shared-ui') { ''; "### Repo: $i" } }
    }) -join "`n"
    [System.IO.File]::WriteAllText($sp, $fenced)
    $global:LASTEXITCODE = 1
    $out = (& $cli validate bill-176-rename-export-button) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "expected a Repo heading inside a code block to be read as text:`n$out" }
    # A label is read from an entry written in flow style too.
    [System.IO.File]::WriteAllText($hubCfgPath, ($hubCfg -replace '(?m)^repos: \[\]', 'repos: [{name: shared-ui, url: https://example.com/shared-ui.git}, {name: invoices-web-app, url: https://example.com/invoices-web-app.git, label: web}]'))
    $global:LASTEXITCODE = 1
    $out = (& $cli validate bill-176-rename-export-button) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "expected a label written in flow style to be read:`n$out" }
    if (-not $out.Contains('Spec hub: shared-ui, web')) { throw "expected validate to name a repository by a label written in flow style:`n$out" }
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
    $global:LASTEXITCODE = 0
    & $cli init . 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'expected init from inside a project to refuse' }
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

  # ----------------------------------------------------------------------------------------------
  # Regressions, and the commands that took mechanical work out of the prompts: sync, health,
  # ticket-diff and pr-check. Each block starts from a project of its own under $Extra.

  # === update leaves a root file alone when no end marker follows the start marker
  $P = Enter-Project 'markers'
  $start = ((Read-Text (Join-Path $P 'espec/templates/agent-entry.md')) -split "`r?`n")[0]
  $agents = Join-Path $P 'AGENTS.md'
  $before = "<!-- espec:end -->`n# Team`n" + $start + "`nOur own rules. Deploy on Fridays.`n"
  Write-Text $agents $before
  $out = Get-EspecOutput $Toolkit @('update', '.') 'update failed on an AGENTS.md with an unclosed start marker'
  Assert-Has $out 'skipped    AGENTS.md' 'expected update to skip an AGENTS.md whose end marker sits above the start marker'
  if (-not [string]::Equals((Read-Text $agents), $before)) { throw 'expected update to keep the text after an unclosed start marker' }

  # === init on an existing project keeps the recorded version and says to run update
  $P = Enter-Project 'reinit'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  $recorded = Join-Path $P 'espec/.toolkit-version'
  Write-Text $recorded "0.0.1`n"
  $out = Get-EspecOutput $Toolkit @('init', '.') 'init failed on an existing project'
  if (-not [string]::Equals((Read-Text $recorded), "0.0.1`n")) { throw 'expected init to keep the toolkit version an existing project recorded' }
  Assert-Has $out 'kept       espec/.toolkit-version' 'expected init to say it kept the recorded version'
  Assert-Has $out 'espec update' 'expected init on an existing project to point at espec update'
  $out = Get-EspecOutput $cli @('version') 'version failed'
  Assert-Has $out 'v0.0.1' 'expected the version of an existing project to stay'

  # === update reports a project-owned template that differs from the toolkit, and leaves it
  $P = Enter-Project 'owned'
  $attributes = Join-Path $P 'espec/.gitattributes'
  if (-not (Test-Path -LiteralPath $attributes -PathType Leaf)) { throw 'expected init to create espec/.gitattributes' }
  if ((Read-Text $attributes) -cnotmatch '(?m)^bin/espec text eol=lf\r?$') { throw 'expected espec/.gitattributes to keep the bash CLI on LF' }
  [System.IO.File]::Delete($attributes)
  $issue = Join-Path $P '.github/ISSUE_TEMPLATE/feature-definition.md'
  [System.IO.File]::AppendAllText($issue, "our own label`n")
  $before = (Get-FileHash -LiteralPath $issue).Hash
  $out = Get-EspecOutput $Toolkit @('update', '.') 'update failed on a project-owned template that differs'
  Assert-Has $out 'differs    .github/ISSUE_TEMPLATE/feature-definition.md' 'expected update to report an issue template that differs from the toolkit'
  if ((Get-FileHash -LiteralPath $issue).Hash -ne $before) { throw 'expected update to leave a project-owned template alone' }
  Assert-Lacks $out 'differs    .github/ISSUE_TEMPLATE/bug-report.md' 'a project-owned template that matches the toolkit is not reported'
  Assert-Has $out 'created    espec/.gitattributes' 'expected update to restore espec/.gitattributes'

  # === config.yaml with CRLF line endings and blank lines reads the same
  $P = Enter-Project 'crlf'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  $src = Join-Path $Extra 'src'
  & git init -q -b main $src
  if ($LASTEXITCODE -ne 0) { throw 'git init failed' }
  Invoke-TestGit $src @('commit', '-q', '--allow-empty', '-m', 'init')
  $config = Join-Path $P 'espec/config.yaml'
  $text = (Read-Text $config) -replace "`r", ''
  $repos = "repos:`n  - name: one`n    url: '$src'`n`n  - name: two`n    url: '$src'"
  $text = $text -replace '(?m)^repos: \[\]', $repos.Replace('$', '$$')
  $text = $text -replace '(?m)^(analytics:.*)$', "`$1`n"
  $text = $text -replace '(?m)^  follow_up: disabled', '  follow_up: enabled'
  Write-Text $config ($text -replace "`n", "`r`n")
  $out = Get-EspecOutput $cli @('doctor') 'doctor failed on a CRLF config.yaml'
  Assert-Has $out 'analytics.follow_up is enabled' 'expected doctor to read a key after a blank line in a CRLF config.yaml'
  Assert-Has $out 'tickets.system is jira' 'expected doctor to read tickets.system from a CRLF config.yaml'
  Get-EspecOutput $cli @('repos') 'repos failed on a CRLF config.yaml' | Out-Null
  foreach ($name in 'one', 'two') {
    if (-not (Test-Path -LiteralPath (Join-Path $P "repos/$name/.git"))) { throw 'expected repos to read both entries of a CRLF config.yaml' }
  }

  # === validate reads a large section
  $P = Enter-Project 'big'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  Copy-Example $P
  $tp = Join-Path $P 'espec/changes/bill-142-invoice-csv-export/tech-proposal.md'
  $grown = New-Object 'System.Collections.Generic.List[string]'
  $inTrace = $false
  foreach ($line in ((Read-Text $tp) -split "`n")) {
    if ($line -cmatch '^## ') {
      if ($inTrace) { for ($i = 1; $i -le 3000; $i++) { $grown.Add("Note ${i}: the mapping above was read against the feature definition, line by line.") } }
      $inTrace = ($line -cmatch '^## Traceability')
    }
    $grown.Add($line)
  }
  Write-Text $tp ($grown.ToArray() -join "`n")
  Get-EspecOutput $cli @('validate', 'bill-142-invoice-csv-export') 'expected validate to find the ids in a Traceability section of 200 KB' | Out-Null

  # === metrics finds an archived change by its name, not by the end of another name
  $P = Enter-Project 'metrics'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  Copy-Tree (Join-Path $Root 'examples/changes/bill-142-invoice-csv-export') (Join-Path $P 'espec/changes/archive/2026-12-01-other-csv-export')
  Get-EspecFailure $cli @('metrics', 'csv-export') "expected espec metrics to refuse a name that is only the end of another change's name" | Out-Null
  $out = Get-EspecOutput $cli @('metrics', 'other-csv-export') 'espec metrics failed on an archived change'
  Assert-Has $out '"change": "2026-12-01-other-csv-export"' 'expected espec metrics to find an archived change by its name'

  # === pr-check: main specs change only through an archive, and code travels with a change
  $P = Enter-Project 'prcheck'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  Copy-Tree (Join-Path $Root 'examples/specs') (Join-Path $P 'espec/specs')
  Invoke-TestGit $P @('init', '-q', '-b', 'main', '.')
  Invoke-TestGit $P @('add', '-A')
  Invoke-TestGit $P @('commit', '-q', '-m', 'base')
  $base = ((& git -C $P rev-parse HEAD) -join '').Trim()
  if ($base -cnotmatch '^[0-9a-f]{40,}$') { throw "git rev-parse did not print a commit: $base" }
  $fresh = @('checkout', '-q', '-B', 'work', $base)
  $check = @('pr-check', '--base', $base)
  $listSpec = Join-Path $P 'espec/specs/invoice-list/spec.md'
  Invoke-TestGit $P $fresh
  Get-EspecOutput $cli $check 'expected pr-check to pass on a pull request that changes nothing' | Out-Null
  # A main spec moved out by hand.
  Invoke-TestGit $P $fresh
  [System.IO.Directory]::CreateDirectory((Join-Path $P 'docs')) | Out-Null
  Invoke-TestGit $P @('mv', 'espec/specs/invoice-list/spec.md', 'docs/invoice-list.md')
  Invoke-TestGit $P @('commit', '-q', '-m', 'move a spec')
  Get-EspecFailure $cli $check 'expected pr-check to fail when a main spec is moved out by hand' | Out-Null
  # A main spec edited by hand, next to an unrelated file under changes/archive/.
  Invoke-TestGit $P $fresh
  [System.IO.File]::AppendAllText($listSpec, "A hand edit.`n")
  [System.IO.Directory]::CreateDirectory((Join-Path $P 'espec/changes/archive')) | Out-Null
  Write-Text (Join-Path $P 'espec/changes/archive/notes.txt') "x`n"
  Invoke-TestGit $P @('add', '-A')
  Invoke-TestGit $P @('commit', '-q', '-m', 'hand edit')
  $out = Get-EspecFailure $cli $check 'expected pr-check to fail on a hand edit that adds any file under changes/archive/'
  Assert-Has $out 'espec/specs/ changed, but no change was archived' 'expected pr-check to say that no change was archived'
  # An archive: the spec changes and a change folder lands under changes/archive/.
  Invoke-TestGit $P $fresh
  [System.IO.File]::AppendAllText($listSpec, "An archived edit.`n")
  New-Meta $P 'archive/2026-12-01-proj-1-x' 'status: archived'
  Invoke-TestGit $P @('add', '-A')
  Invoke-TestGit $P @('commit', '-q', '-m', 'archive')
  Get-EspecOutput $cli $check 'expected pr-check to pass on an archive' | Out-Null
  # Only documentation and repository settings changed: not code.
  Invoke-TestGit $P $fresh
  Write-Text (Join-Path $P 'docs.md') "notes`n"
  Write-Text (Join-Path $P '.gitignore') "node_modules`n"
  Invoke-TestGit $P @('add', '-A')
  Invoke-TestGit $P @('commit', '-q', '-m', 'docs')
  $out = Get-EspecOutput $cli $check 'pr-check failed on a pull request that changes documentation only'
  Assert-Has $out 'no code changed' 'expected pr-check to see that no code changed'
  # Code with no change: a warning by default, a failure with require, however the value is written.
  Invoke-TestGit $P $fresh
  [System.IO.Directory]::CreateDirectory((Join-Path $P 'src')) | Out-Null
  Write-Text (Join-Path $P 'src/app.js') "code`n"
  Invoke-TestGit $P @('add', '-A')
  Invoke-TestGit $P @('commit', '-q', '-m', 'code')
  $out = Get-EspecOutput $cli $check 'expected pr-check to pass with a warning: warn is the default'
  Assert-Has $out 'touches no change under espec/changes/' 'expected pr-check to warn about code that travels with no change'
  $config = Join-Path $P 'espec/config.yaml'
  $configBase = Read-Text $config
  $modeLine = '(?m)^  untracked_changes: [^\r\n]*'
  if ($configBase -cnotmatch $modeLine) { throw 'the config.yaml of a new project has no lanes.untracked_changes line' }
  foreach ($v in '  untracked_changes: require', '  untracked_changes: "require"   # strict', '  untracked_changes: Require', '    untracked_changes: require') {
    Write-Text $config ($configBase -replace $modeLine, $v)
    Get-EspecFailure $cli $check "expected '$v' to fail a pull request with code and no change" | Out-Null
  }
  $out = Get-EspecOutput $cli @('doctor') 'doctor failed'
  Assert-Has $out 'lanes.untracked_changes is require' 'expected doctor to show lanes.untracked_changes'
  $body = Join-Path $Extra 'body.md'
  Write-Text $body "Renames only.`r`n  espec: No behavior change`r`n"
  Get-EspecOutput $cli ($check + @('--body-file', $body)) 'expected a description that says no behaviour change to pass' | Out-Null
  Write-Text $config ($configBase -replace $modeLine, '  untracked_changes: off')
  $out = Get-EspecOutput $cli $check 'pr-check failed with lanes.untracked_changes off'
  Assert-Has $out 'lanes.untracked_changes is off' 'expected pr-check to skip the check when it is off'
  Write-Text $config ($configBase -replace $modeLine, '  untracked_changes: strict')
  $out = Get-EspecFailure $cli $check 'expected pr-check to fail on a value it does not know'
  Assert-Has $out "lanes.untracked_changes is 'strict'" 'expected pr-check to name the unknown value'
  $out = Get-EspecOutput $cli @('doctor') 'doctor failed'
  Assert-Has $out "lanes.untracked_changes in espec/config.yaml is 'strict'" 'expected doctor to warn about an unknown lanes.untracked_changes'
  # The pull request step of the validate workflow runs as written: code, no change, require. The
  # step is a bash script, so it is not run on Windows, nor where python3 cannot read YAML.
  Write-Text $config ($configBase -replace $modeLine, '  untracked_changes: require')
  if (-not $OnWindows -and (Test-Runs 'python3' @('-c', 'import yaml')) -and (Get-Command bash -ErrorAction SilentlyContinue)) {
    $step = Join-Path $Extra 'step.sh'
    $reader = Join-Path $Extra 'step.py'
    Write-Text $reader (@(
        'import sys, yaml'
        'steps = yaml.safe_load(open(sys.argv[1]))["jobs"]["validate"]["steps"]'
        'runs = [s["run"] for s in steps if "pr-check" in s.get("run", "")]'
        'assert len(runs) == 1, "expected one workflow step that runs espec pr-check"'
        'open(sys.argv[2], "w").write(runs[0])'
      ) -join "`n")
    & python3 $reader (Join-Path $P '.github/workflows/espec-validate.yml') $step
    if ($LASTEXITCODE -ne 0) { throw 'expected one workflow step that runs espec pr-check' }
    $saved = @{ BASE_SHA = $env:BASE_SHA; PR_BODY = $env:PR_BODY; RUNNER_TEMP = $env:RUNNER_TEMP }
    try {
      $env:BASE_SHA = $base; $env:RUNNER_TEMP = $Extra; $env:PR_BODY = ''
      & bash -e $step | Out-Null
      if ($LASTEXITCODE -eq 0) { throw 'expected the workflow step to fail on code that travels with no change' }
      $env:PR_BODY = 'espec: no behaviour change'
      & bash -e $step | Out-Null
      if ($LASTEXITCODE -ne 0) { throw 'expected the workflow step to pass the description to pr-check' }
    } finally {
      foreach ($name in @($saved.Keys)) { [Environment]::SetEnvironmentVariable($name, $saved[$name]) }
    }
  }
  # The same code travelling with a change passes.
  New-Meta $P 'proj-9-x' 'status: draft'
  Invoke-TestGit $P @('add', 'espec/changes')
  Invoke-TestGit $P @('commit', '-q', '-m', 'the change')
  Get-EspecOutput $cli $check 'expected code that travels with a change to pass' | Out-Null
  Get-EspecFailure $cli @('pr-check') 'expected pr-check to need --base' | Out-Null

  # === sync applies the deltas of a change to the main specs
  $P = Enter-Project 'sync'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  Copy-Example $P
  $specs = Join-Path $P 'espec/specs'
  $before = Get-TreeState $specs
  $out = Get-EspecOutput $cli @('sync', 'bill-142-invoice-csv-export', '--dry-run') 'the dry run of sync failed'
  foreach ($want in 'new capability', 'modified  List actions', 'added     Export current filter', 'Dry run: nothing written') {
    Assert-Has $out $want "the dry run of sync lacks: $want"
  }
  if (-not [string]::Equals((Get-TreeState $specs), $before)) { throw 'expected a dry run to write nothing' }
  Get-EspecOutput $cli @('sync', 'bill-142-invoice-csv-export') 'sync failed on the worked example' | Out-Null
  # The main specs are the ones of the worked example. A checkout on Windows may hold the examples
  # with CRLF, and sync keeps the line endings of a main spec, so the two are compared without them:
  # the block on a main spec saved with CRLF, further down, checks the bytes.
  foreach ($cap in 'invoice-list', 'invoice-export') {
    $want = (Read-Text (Join-Path $Root "examples/specs/$cap/spec.md")) -replace "`r", ''
    $got = (Read-Text (Join-Path $P "espec/specs/$cap/spec.md")) -replace "`r", ''
    if (-not [string]::Equals($got, $want)) { throw "expected sync to produce the main spec of the worked example: ${cap}:`n$got" }
  }
  $meta = Join-Path $P 'espec/changes/bill-142-invoice-csv-export/.espec.yaml'
  if ((Read-Text $meta) -cnotmatch '(?m)^synced: [0-9-]+\r?$') { throw 'expected sync to record the date in .espec.yaml' }
  Get-EspecOutput $cli @('validate') 'expected validate to pass after sync' | Out-Null
  $out = Get-EspecOutput $cli @('sync', 'bill-142-invoice-csv-export') 'a second sync failed'
  Assert-Has $out 'already synced' 'expected a second sync to do nothing'
  # All four operations, in the order RENAMED, REMOVED, MODIFIED, ADDED.
  [System.IO.Directory]::CreateDirectory((Join-Path $P 'espec/changes/proj-7-ops/specs/invoice-list')) | Out-Null
  New-Meta $P 'proj-7-ops' 'status: proposed'
  $delta = @(
    '# invoice-list Delta Specification'
    ''
    '## ADDED Requirements'
    ''
    '### Requirement: Bulk selection'
    'The system SHALL let a user select several invoices at once.'
    ''
    '#### Scenario: Select all on the page'
    '- **WHEN** the user ticks the header checkbox'
    '- **THEN** every invoice on the page is selected'
    ''
    '## MODIFIED Requirements'
    ''
    '### Requirement: Stored views'
    'The system SHALL keep the views a user saves.'
    ''
    '#### Scenario: A view is kept'
    '- **WHEN** the user saves a view'
    '- **THEN** it is listed under Stored views'
    ''
    '## REMOVED Requirements'
    ''
    '### Requirement: List filters'
    '**Reason:** Filters moved to the search capability.'
    '**Migration:** See the search spec.'
    ''
    '## RENAMED Requirements'
    ''
    '- FROM: `### Requirement: Saved views`'
    '- TO: `### Requirement: Stored views`'
  ) -join "`n"
  Write-Text (Join-Path $P 'espec/changes/proj-7-ops/specs/invoice-list/spec.md') ($delta + "`n")
  Get-EspecOutput $cli @('stamp', 'proj-7-ops') 'stamp failed on a delta with all four operations' | Out-Null
  $out = Get-EspecOutput $cli @('sync', 'proj-7-ops') 'sync failed on a delta with all four operations'
  foreach ($want in 'renamed   Saved views -> Stored views', 'removed   List filters', 'modified  Stored views', 'added     Bulk selection') {
    Assert-Has $out $want "sync lacks: $want"
  }
  $merged = (Read-Text (Join-Path $P 'espec/specs/invoice-list/spec.md')) -replace "`r", ''
  $headings = @(($merged -split "`n") | Where-Object { $_ -cmatch '^### Requirement' }) -join '|'
  if ($headings -cne '### Requirement: List actions|### Requirement: Stored views|### Requirement: Bulk selection') {
    throw "expected sync to rename, remove, modify in place and add at the end:`n$headings"
  }
  Assert-Has $merged 'it is listed under Stored views' 'expected the modified text in the main spec'
  if ($merged -cmatch '(?m)espec:base|^## (ADDED|MODIFIED|REMOVED|RENAMED)') { throw 'expected no stamp and no delta heading in a main spec' }
  $r = Invoke-Espec $cli @('validate', 'proj-7-ops')
  Assert-Has $r.Out 'the deltas were applied to the main specs' 'expected validate to say that a synced change is not compared again'
  Assert-Lacks $r.Out 'is not in the main spec' 'expected validate to accept a removal that sync applied'
  # A conflict writes nothing; a cancelled change is never applied.
  $P = Enter-Project 'sync2'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  Copy-Example $P
  $listSpec = Join-Path $P 'espec/specs/invoice-list/spec.md'
  $text = Read-Text $listSpec
  $edited = $text -replace '(?m)^(- \*\*THEN\*\* the toolbar offers New invoice and Send reminders)(\r?)$', '$1, in that order$2'
  if ([string]::Equals($edited, $text)) { throw 'the main spec of the worked example no longer holds the line this test edits' }
  Write-Text $listSpec $edited
  $specs = Join-Path $P 'espec/specs'
  $before = Get-TreeState $specs
  $out = Get-EspecFailure $cli @('sync', 'bill-142-invoice-csv-export') 'expected sync to stop on a requirement that changed in the main spec'
  Assert-Has $out 'nothing written' 'expected sync to say it wrote nothing'
  if (-not [string]::Equals((Get-TreeState $specs), $before)) { throw 'expected a conflict to leave the main specs alone' }
  $meta = Join-Path $P 'espec/changes/bill-142-invoice-csv-export/.espec.yaml'
  Write-Text $meta ((Read-Text $meta) -replace '(?m)^status: [^\r\n]*', 'status: cancelled')
  Get-EspecFailure $cli @('sync', 'bill-142-invoice-csv-export') 'expected sync to refuse a cancelled change' | Out-Null

  # === health counts the process from the .espec.yaml files
  $P = Enter-Project 'health'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  New-Meta $P 'archive/2026-11-10-proj-1-a' 'status: archived|kind: feature|created: 2026-11-01|defined: 2026-11-02|proposed: 2026-11-04|approved: 2026-11-05|implemented: 2026-11-09|archived: 2026-11-10|accepted_by: Ana|rollout: live|metrics_review_due: 2026-12-01|metrics_reviewed: 2026-12-02|metrics_outcome: "SM-1 met (64%), SM-2 not met (9 a month), GM-1 held"'
  New-Meta $P 'archive/2026-11-20-proj-2-b' 'status: archived|kind: bug|lane: small|created: 2026-11-15|archived: 2026-11-20   # by Rui|archived_without_acceptance: "nobody answered"|archived_with_open_tasks: "a docs task is left"|rollout: partial|rollout_note: "staff only"|metrics_review_due: 2026-11-25'
  New-Meta $P 'archive/2026-11-25-proj-3-c' 'status: archived|kind: bug|lane: urgent|created: 2026-11-21|catch_up_by: 2026-11-23|archived: 2026-11-25|archived_without_sync: "applied by hand"|archived_without_acceptance: ""|rollout: live'
  New-Meta $P 'archive/2026-11-26-proj-4-d' 'status: cancelled|created: 2026-11-01|cancelled: 2026-11-26|cancelled_reason: "dropped"'
  New-Meta $P 'archive/2026-10-01-proj-0-old' 'status: archived|created: 2026-09-01|archived: 2026-10-01|rollout: live'
  [System.IO.Directory]::CreateDirectory((Join-Path $P 'espec/changes/archive/2026-11-05-archive-clean')) | Out-Null
  New-Meta $P 'proj-5-active' 'status: proposed|created: 2026-11-28'
  $out = Get-EspecOutput $cli @('health') 'espec health failed'
  foreach ($want in @('since 2026-11-05',
      '| Changes archived (features, bugs) | 3 (1, 2) |',
      '| By lane: standard, small, urgent | 1, 1, 1 |',
      '| Median days from created to archived | 5 |',
      '| Median days to each step: defined, proposed, approved, implemented, archived | 1, 2, 1, 4, 1 |',
      '| Urgent changes past their catch_up_by | 1 |',
      '| Archived without acceptance | 1 |',
      '| Archived with open tasks | 1 |',
      '| Archived without syncing their deltas | 1 |',
      '| Success metrics: met, partly met, not met, not measured | 1, 0, 1, 0 |',
      '| Metrics reviews overdue | 1 |',
      '| Changes not live for everyone yet (oldest) | 1 (2026-11-20-proj-2-b) |',
      '| Changes cancelled | 1 |',
      '| Active changes with no move in 30 days, by status | 0 |')) {
    Assert-Has $out $want "espec health lacks: $want"
  }
  $out = Get-EspecOutput $cli @('health', '--since', '2026-09-01') 'espec health --since failed'
  Assert-Has $out '| Changes archived (features, bugs) | 4 (2, 2) |' 'expected --since to widen the window'
  # An active change whose folder last moved long ago is counted, by status.
  Invoke-TestGit $P @('init', '-q', '-b', 'main', '.')
  Invoke-TestGit $P @('add', '-A')
  $env:GIT_AUTHOR_DATE = '2020-01-01T00:00:00Z'; $env:GIT_COMMITTER_DATE = '2020-01-01T00:00:00Z'
  try { Invoke-TestGit $P @('commit', '-q', '-m', 'old') }
  finally { $env:GIT_AUTHOR_DATE = $null; $env:GIT_COMMITTER_DATE = $null }
  $out = Get-EspecOutput $cli @('health') 'espec health failed in a git repository'
  Assert-Has $out '| Active changes with no move in 30 days, by status | 1 (proposed 1) |' 'expected health to count an active change that has not moved'

  # === ticket-diff compares the ticket with feature.md, whatever the ticket system did to the layout
  $P = Enter-Project 'ticket'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  Get-EspecOutput $cli @('new', 'proj-8-t') 'new failed' | Out-Null
  $dot = [string][char]0x00B7
  $feature = @(
    '<!-- espec:feature-definition v1 -->'
    '# Feature: Export invoices'
    ''
    ('**Ticket:** PROJ-8 ' + $dot + ' **Product owner:** Ana ' + $dot + ' **UI design:** none ' + $dot + ' **Status:** Ready for tech proposal')
    ''
    '## Human aimed summary'
    'Finance exports the invoices on screen,'
    'so month end takes minutes.'
    ''
    '## Why'
    '<!-- A comment the ticket system drops. -->'
    'Closing the month takes two days,'
    'because invoices are copied by hand.'
    ''
    '## Use cases'
    '### UC-1: Export'
    '1. Open the list.'
    '2. Press Export.'
    ''
    '- First point'
    '- Second point, with `invoice_total`'
    ''
    '| Field | Meaning    |'
    '|-------|------------|'
    '| Total | Sum in EUR |'
  ) -join "`n"
  Write-Text (Join-Path $P 'espec/changes/proj-8-t/feature.md') ($feature + "`n")
  $ticketText = (@(
      '# Feature: Export invoices'
      ''
      '## Human aimed summary'
      ''
      'Finance exports the invoices on screen, so month end takes minutes.'
      ''
      '## Why'
      ''
      'Closing the month takes two days, because invoices are copied by hand.'
      ''
      '## Use cases'
      ''
      '### UC\-1: Export'
      ''
      '1) Open the list.'
      '2) Press Export.'
      ''
      '* First point'
      '* Second point, with `invoice_total`'
      ''
      '|Field|Meaning|'
      '|---|---|'
      '|Total|Sum in EUR|'
    ) -join "`n") + "`n"
  $ticket = Join-Path $Extra 'ticket.md'
  Write-Text $ticket $ticketText
  $out = Get-EspecOutput $cli @('ticket-diff', 'proj-8-t', $ticket) 'expected ticket-diff to see the same text under a different layout'
  if (-not $out.StartsWith('same', [System.StringComparison]::Ordinal)) { throw "expected ticket-diff to see the same text under a different layout:`n$out" }
  Get-EspecOutput $cli @('ticket-diff', 'proj-8-t', $ticket, '--record') 'ticket-diff --record failed' | Out-Null
  if ((Read-Text (Join-Path $P 'espec/changes/proj-8-t/.espec.yaml')) -cnotmatch '(?m)^ticket_hash: [0-9a-f]{12}\r?$') { throw 'expected --record to store the hash in .espec.yaml' }
  $ticket2 = Join-Path $Extra 'ticket2.md'
  Write-Text $ticket2 $ticketText.Replace('two days', 'three days')
  $out = Get-EspecFailure $cli @('ticket-diff', 'proj-8-t', $ticket2) 'expected ticket-diff to fail on a real difference'
  Assert-Has $out 'ticket> Closing the month takes three days, because invoices are copied by hand.' 'expected ticket-diff to show the line of the ticket'
  Assert-Has $out 'file>   Closing the month takes two days, because invoices are copied by hand.' 'expected ticket-diff to show the line of feature.md'
  Assert-Has $out 'the ticket changed, feature.md did not' 'expected ticket-diff to say which side changed since the hash was recorded'
  Get-EspecFailure $cli @('ticket-diff', 'proj-8-t', $ticket2, '--record') 'expected --record to refuse two texts that differ' | Out-Null

  # === odd paths and the toolkit as a target
  $tk = Join-Path $Extra 'tool [1] kit'
  Copy-Tree (Join-Path $Root 'template') (Join-Path $tk 'template')
  Copy-Tree (Join-Path $Root 'bin') (Join-Path $tk 'bin')
  foreach ($f in 'VERSION', 'LICENSE.md') { [System.IO.File]::Copy((Join-Path $Root $f), (Join-Path $tk $f)) }
  $tkCli = Join-Path $tk 'bin/espec.ps1'
  $odd = Join-Path $Extra 'proj [2]'
  Get-EspecOutput $tkCli @('init', $odd) 'init from a toolkit path with brackets failed' | Out-Null
  if (-not (Test-Path -LiteralPath (Join-Path $odd 'espec/AGENTS.md') -PathType Leaf)) { throw 'expected init from a toolkit path with brackets to copy the template' }
  Set-Location -LiteralPath $odd
  Copy-Example $odd
  Get-EspecOutput (Join-Path $odd 'espec/bin/espec.ps1') @('validate') 'expected validate to work in a project path with brackets' | Out-Null
  # The toolkit is named here, where the bash smoke test runs init from inside it: the CLI compares
  # the two folders as text, and a location can be written differently from the path of the script.
  Get-EspecFailure $tkCli @('init', $tk) 'expected init to refuse the toolkit itself as the project' | Out-Null
  if (Test-Path -LiteralPath (Join-Path $tk 'espec')) { throw 'expected init to write nothing into the toolkit' }
  $lookalike = Join-Path $Extra 'template'
  Copy-Tree $odd $lookalike
  $r = Invoke-Espec (Join-Path $lookalike 'espec/bin/espec.ps1') @('update', $lookalike)
  if ($r.Code -ne 1) { throw 'expected update to refuse a project folder that is only named template' }
  Assert-Has $r.Err 'init and update run from the toolkit checkout' 'expected a project folder named template to be told it is not the toolkit'
  # The bash smoke test also runs its CLI with CDPATH set. PowerShell has no CDPATH: nothing to check.

  # === an approval names its approver, and a checked QA line names who verified it
  $P = Enter-Project 'names'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  Copy-Example $P
  $out = Get-EspecOutput $cli @('validate') 'the worked example failed validation'
  if ($out -cmatch 'names nobody|without saying who verified') { throw "expected the worked example to name its approver and who verified each QA line:`n$out" }
  $tp = Join-Path $P 'espec/changes/bill-142-invoice-csv-export/tech-proposal.md'
  Write-Text $tp ((Read-Text $tp) -replace '(\*\*Status:\*\* Approved) by [^\r\n]*', '$1')
  $out = Get-EspecOutput $cli @('validate') 'validate failed on an Approved line that names nobody'
  Assert-Has $out 'the Approved line names nobody' 'expected a warning for an Approved line that names nobody'
  $tasks = Join-Path $P 'espec/changes/bill-142-invoice-csv-export/tasks.md'
  Write-Text $tasks ((Read-Text $tasks) -replace ' \(verified by [^)]*\)', '')
  $out = Get-EspecOutput $cli @('validate') 'validate failed on QA lines that do not say who verified them'
  if (@(($out -split "`n") | Where-Object { $_.Contains('Q.1, Q.2') -and $_.Contains('checked without saying who verified it') }).Count -eq 0) {
    throw "expected a warning for checked QA lines that do not say who verified them:`n$out"
  }
  # A tasks.md saved with CRLF: the warning names the QA line without the carriage return.
  Write-Text $tasks "- [x] 1.1 A task`r`n- [x] Q.9`r`n"
  $r = Invoke-Espec $cli @('validate')
  Assert-Has $r.Out 'tasks.md: Q.9 checked without saying who verified it' 'expected the warning to name the QA line of a CRLF tasks.md as it is written'

  # === the rules are espec/AGENTS.md and the topic files under espec/rules
  $P = Enter-Project 'rules'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  if (-not (Test-Path -LiteralPath (Join-Path $P 'espec/rules') -PathType Container)) { throw 'expected init to copy espec/rules/' }
  $topics = @([regex]::Matches((Read-Text (Join-Path $P 'espec/AGENTS.md')), 'rules/[a-z-]*\.md') | ForEach-Object { $_.Value } | Select-Object -Unique)
  if ($topics.Count -lt 10) { throw 'expected the index of espec/AGENTS.md to name the topic files' }
  foreach ($f in $topics) {
    if (-not (Test-Path -LiteralPath (Join-Path $P "espec/$f") -PathType Leaf)) { throw "espec/AGENTS.md names espec/$f, which init did not copy" }
  }
  $out = Get-EspecOutput $cli @('doctor') 'doctor failed on a new project'
  Assert-Has $out 'espec/rules/ holds every file espec/AGENTS.md names' 'expected doctor to check the rules files'
  [System.IO.File]::Delete((Join-Path $P 'espec/rules/lanes.md'))
  $out = Get-EspecFailure $cli @('doctor') 'expected doctor to fail on a missing rules file'
  Assert-Has $out 'espec/rules/lanes.md is missing' 'expected doctor to name the missing rules file'
  Write-Text (Join-Path $P 'espec/rules/old-topic.md') "# mine`n"
  $out = Get-EspecOutput $Toolkit @('update', '.') 'update failed on a project with a missing rules file'
  if ($out -cnotmatch 'created +espec/rules/lanes\.md') { throw "expected update to restore a rules file:`n$out" }
  if ($out -cnotmatch 'orphaned +espec/rules/old-topic\.md') { throw "expected update to report a rules file the toolkit does not ship:`n$out" }
  Get-EspecOutput $cli @('doctor') 'expected doctor to pass once update restored the rules' | Out-Null

  # === sync treats a code fence as text, keeps what it does not touch byte for byte, and refuses what it cannot apply
  $P = Enter-Project 'hard'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  # These changes hold a delta and nothing else, so validate fails on the rest: the tests read the
  # line it prints for the delta, whatever its exit code.
  # A line that looks like a heading inside a fence is text: in the delta, and in the main spec.
  $untouched = @(
    '### Requirement: Untouched'
    'The system SHALL stay.'
    ''
    '#### Scenario: Two'
    '- **WHEN** the file holds:'
    '```markdown'
    '### Requirement: not one'
    '# Feature: title'
    '```'
    '- **THEN** d'
  )
  $newA = @(
    '### Requirement: A'
    'The system SHALL a2.'
    ''
    '#### Scenario: One'
    '- **WHEN** the user runs:'
    '```bash'
    '# new comment'
    'export --everything'
    '```'
    '- **THEN** NEW TAIL'
  )
  $newN = @(
    '### Requirement: N'
    'The system SHALL n.'
    ''
    '#### Scenario: N'
    '- **WHEN** x'
    '- **THEN** y'
  )
  $fenceTop = @('# Fence Specification', '', '## Purpose', 'P.', '', '## Requirements', '')
  Write-MainSpec $P 'fence' ($fenceTop + @(
      '### Requirement: A'
      'The system SHALL a.'
      ''
      '#### Scenario: One'
      '- **WHEN** the user runs:'
      '```bash'
      '# old comment'
      'export --all'
      '```'
      '- **THEN** OLD TAIL'
      ''
    ) + $untouched)
  Write-Delta $P 'c-fence' 'fence' (@('# fence Delta Specification', '', '## ADDED Requirements', '') + $newN + @('', '## MODIFIED Requirements', '') + $newA)
  $want = (($fenceTop + $newA + @('') + $untouched + @('') + $newN) -join "`n") + "`n"
  Get-EspecOutput $cli @('stamp', 'c-fence') 'stamp failed on a delta whose requirements hold a code fence' | Out-Null
  $r = Invoke-Espec $cli @('validate', 'c-fence')
  Assert-Has $r.Out 'specs/fence/spec.md: applies to the main spec as it is today' 'expected validate to accept a delta whose requirements hold a code fence'
  Get-EspecOutput $cli @('sync', 'c-fence') 'expected sync to apply a delta whose requirements hold a code fence' | Out-Null
  if (-not [string]::Equals((Read-Text (Join-Path $P 'espec/specs/fence/spec.md')), $want)) { throw 'expected sync to read a heading-like line inside a code fence as text' }

  # What a delta does not mention stays as it was, byte for byte: line endings, blank lines, trailing spaces.
  $keepBefore = (@('# Keep Specification', '', '## Purpose', 'P.  ', '', '## Requirements', '', '', '### Requirement: A', 'The system SHALL a.   ', '',
      '#### Scenario: One', '- **WHEN** a', ' ', '- **THEN** b', '', '', '### Requirement: B', 'The system SHALL b.', '',
      '#### Scenario: Two', '- **WHEN** c', '- **THEN** d') -join "`r`n") + "`r`n"
  $keep = Join-Path $P 'espec/specs/keep/spec.md'
  [System.IO.Directory]::CreateDirectory((Join-Path $P 'espec/specs/keep')) | Out-Null
  Write-Text $keep $keepBefore
  $addN = @('## ADDED Requirements', '') + $newN
  Write-Delta $P 'c-keep' 'keep' (@('# keep Delta Specification', '') + $addN)
  Get-EspecOutput $cli @('sync', 'c-keep') 'sync failed on a main spec saved with CRLF' | Out-Null
  $got = Read-Text $keep
  if (-not $got.StartsWith($keepBefore, [System.StringComparison]::Ordinal)) { throw 'expected sync to leave the lines it does not touch byte for byte' }
  if ($got -cmatch "(?<!`r)`n") { throw 'expected sync to keep the line endings of a main spec saved with CRLF' }
  if ($got -cnotmatch '(?m)^### Requirement: N') { throw 'expected sync to add the requirement to the CRLF spec' }
  $r = Invoke-Espec $cli @('validate')
  Assert-Has $r.Out 'espec/specs/keep/spec.md: structure ok' 'expected the synced CRLF spec to validate'

  # A change with no .espec.yaml is refused before anything is written.
  $plainLines = @(
    '# Plain Specification'
    ''
    '## Purpose'
    'P.'
    ''
    '## Requirements'
    ''
    '### Requirement: A'
    'The system SHALL a.'
    ''
    '#### Scenario: One'
    '- **WHEN** a'
    '- **THEN** b'
  )
  $plainBefore = ($plainLines -join "`n") + "`n"
  Write-MainSpec $P 'plain' $plainLines
  $plain = Join-Path $P 'espec/specs/plain/spec.md'
  Write-Delta $P 'c-noyaml' 'plain' (@('# plain Delta Specification', '') + $addN)
  $noYaml = Join-Path $P 'espec/changes/c-noyaml'
  [System.IO.File]::Delete((Join-Path $noYaml '.espec.yaml'))
  Get-EspecFailure $cli @('sync', 'c-noyaml') 'expected sync to refuse a change with no .espec.yaml' | Out-Null
  if (-not [string]::Equals((Read-Text $plain), $plainBefore)) { throw 'expected sync to write nothing for a change with no .espec.yaml' }
  if ([System.IO.Directory]::GetFiles($noYaml, '*.espec-tmp', [System.IO.SearchOption]::AllDirectories).Length -ne 0) { throw 'expected sync to leave no temporary file' }
  [System.IO.Directory]::Delete($noYaml, $true)

  # A delta that names no operation is an error, not a sync of nothing.
  Write-Delta $P 'c-empty' 'plain' (@('# plain Delta Specification', '') + $newN)
  $r = Invoke-Espec $cli @('validate', 'c-empty')
  Assert-Has $r.Out 'requirement under no ADDED, MODIFIED or REMOVED section: N' 'expected validate to name a requirement that is under no section'
  Assert-Has $r.Out 'no ADDED, MODIFIED, REMOVED or RENAMED requirement to apply' 'expected validate to fail on a delta that applies nothing'
  $out = Get-EspecFailure $cli @('sync', 'c-empty') 'expected sync to fail on a delta that applies nothing'
  Assert-Has $out 'nothing written' 'expected sync to say it wrote nothing for an empty delta'
  if ((Read-Text (Join-Path $P 'espec/changes/c-empty/.espec.yaml')) -cmatch '(?m)^synced:') { throw 'expected an empty delta not to be recorded as synced' }
  [System.IO.Directory]::Delete((Join-Path $P 'espec/changes/c-empty'), $true)

  # A rename written with another list marker, then a new requirement under the old name.
  Write-Delta $P 'c-readd' 'plain' @(
    '# plain Delta Specification'
    ''
    '## ADDED Requirements'
    ''
    '### Requirement: A'
    'The system SHALL be a new A.'
    ''
    '#### Scenario: N'
    '- **WHEN** x'
    '- **THEN** y'
    ''
    '## RENAMED Requirements'
    ''
    '* FROM: `### Requirement: A`'
    '* TO: `### Requirement: C`'
  )
  $r = Invoke-Espec $cli @('validate', 'c-readd')
  Assert-Has $r.Out 'specs/plain/spec.md: applies to the main spec as it is today' 'expected validate to accept a rename followed by a new requirement under the old name'
  Get-EspecOutput $cli @('sync', 'c-readd') 'expected sync to apply a rename followed by a new requirement under the old name' | Out-Null
  $got = Read-Text $plain
  Assert-Has $got "### Requirement: C`nThe system SHALL a." 'expected the renamed requirement to keep its text'
  Assert-Has $got "### Requirement: A`nThe system SHALL be a new A." 'expected the new requirement under the old name'

  # A backslash or a pipe in a requirement name.
  Write-MainSpec $P 'names' @(
    '# Names Specification'
    ''
    '## Purpose'
    'P.'
    ''
    '## Requirements'
    ''
    '### Requirement: Path C:\temp'
    'The system SHALL a.'
    ''
    '#### Scenario: One'
    '- **WHEN** a'
    '- **THEN** b'
    ''
    '### Requirement: Read | write'
    'The system SHALL b.'
    ''
    '#### Scenario: Two'
    '- **WHEN** c'
    '- **THEN** d'
  )
  Write-Delta $P 'c-names' 'names' @(
    '# names Delta Specification'
    ''
    '## MODIFIED Requirements'
    ''
    '### Requirement: Path C:\temp'
    'The system SHALL a2.'
    ''
    '#### Scenario: One'
    '- **WHEN** a'
    '- **THEN** b'
    ''
    '### Requirement: Read | write'
    'The system SHALL b2.'
    ''
    '#### Scenario: Two'
    '- **WHEN** c'
    '- **THEN** d'
  )
  Get-EspecOutput $cli @('stamp', 'c-names') 'expected stamp to find a requirement whose name holds a backslash or a pipe' | Out-Null
  $stamped = Read-Text (Join-Path $P 'espec/changes/c-names/specs/names/spec.md')
  if ([regex]::Matches($stamped, 'espec:base').Count -ne 2) { throw "expected both requirements to be stamped:`n$stamped" }
  Get-EspecOutput $cli @('sync', 'c-names') 'expected sync to apply a requirement whose name holds a backslash or a pipe' | Out-Null
  $got = Read-Text (Join-Path $P 'espec/specs/names/spec.md')
  Assert-Has $got 'The system SHALL a2.' 'expected the requirement with a backslash in its name to be modified'
  Assert-Has $got 'The system SHALL b2.' 'expected the requirement with a pipe in its name to be modified'

  # === ticket-diff: comments, quotes, escapes, order and odd file names
  $P = Enter-Project 'tdhard'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  Get-EspecOutput $cli @('new', 'proj-9-c') 'new failed' | Out-Null
  $F = Join-Path $P 'espec/changes/proj-9-c/feature.md'
  $T = Join-Path $Extra 't.md'
  # An opening comment marker in inline code hides nothing.
  Write-Text $F ((@('# Feature: Comments', '', '## Why', 'The editor shows `<!--` as typed.', '', '## Acceptance criteria', '### AC-1: Shown', '- **THEN** the marker is shown') -join "`n") + "`n")
  Write-Text $T ((@('# Feature: Comments', '', '## Why', 'The editor shows `<!--` as typed.', '', '## Acceptance criteria', '### AC-1: Hidden', '- **THEN** the page is deleted') -join "`n") + "`n")
  Get-EspecFailure $cli @('ticket-diff', 'proj-9-c', $T) 'expected ticket-diff to see a difference below a comment marker in inline code' | Out-Null
  # A comment inside a code fence is content.
  Write-Text $F ((@('# Feature: Fence', '', '## Why', '```html', '<!-- kept -->', '<p>x</p>', '```') -join "`n") + "`n")
  Write-Text $T ((@('# Feature: Fence', '', '## Why', '```html', '<p>x</p>', '```') -join "`n") + "`n")
  Get-EspecFailure $cli @('ticket-diff', 'proj-9-c', $T) 'expected ticket-diff to read a comment inside a code fence as content' | Out-Null
  # A block quote wrapped over two lines is one quote.
  Write-Text $F ((@('# Feature: Quote', '', '## Why', '> A quoted note that is long', '> and wrapped over two lines.', '', 'After.') -join "`n") + "`n")
  Write-Text $T ((@('# Feature: Quote', '', '## Why', '', '> A quoted note that is long and wrapped over two lines.', '', 'After.') -join "`n") + "`n")
  Get-EspecOutput $cli @('ticket-diff', 'proj-9-c', $T) 'expected ticket-diff to read a wrapped block quote as one quote' | Out-Null
  # Entities, escapes before punctuation and a byte order mark are layout.
  Write-Text $F ((@('# Feature: Esc', '', '## Why', 'Sales & finance: 2 + 2 = 4, a < b.', '', '- one', '- two') -join "`n") + "`n")
  Write-Text $T (([string][char]0xFEFF) + (@('# Feature: Esc', '', '## Why', 'Sales &amp; finance: 2 + 2 \= 4, a &lt; b.', '', '- one', '- two') -join "`n") + "`n")
  Get-EspecOutput $cli @('ticket-diff', 'proj-9-c', $T) 'expected ticket-diff to ignore entities, escapes and a byte order mark' | Out-Null
  # The same lines in another order differ, and the reply says so.
  Write-Text $T ((@('# Feature: Esc', '', '## Why', 'Sales & finance: 2 + 2 = 4, a < b.', '', '- two', '- one') -join "`n") + "`n")
  $out = Get-EspecFailure $cli @('ticket-diff', 'proj-9-c', $T) 'expected ticket-diff to fail on the same lines in another order'
  Assert-Has $out 'in a different order' 'expected ticket-diff to say that only the order differs'
  # A file name with an equals sign, which the bash CLI must keep awk from reading as an assignment.
  [System.IO.File]::Copy($F, (Join-Path $P 'ticket=9.md'), $true)
  Get-EspecOutput $cli @('ticket-diff', 'proj-9-c', 'ticket=9.md') 'expected ticket-diff to read a file whose name holds an equals sign' | Out-Null

  # === health: a date that is no date, and an archived change with no date
  $P = Enter-Project 'healthhard'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  Get-EspecFailure $cli @('health', '--since', '2026-99-99') 'expected health to refuse a date that is no date' | Out-Null
  New-Meta $P 'archive/proj-2-nodate' 'status: archived|created: 2026-11-01'
  $out = Get-EspecOutput $cli @('health') 'espec health failed on an archived change with no date'
  Assert-Has $out '| Median days from created to archived | - |' 'expected health to leave an archived change with no date out of the medians'
  Assert-Has $out '| Changes archived (features, bugs) | 1 (1, 0) |' 'expected health to count an archived change with no date'

  # === pr-check: names git quotes, a stray file under changes/, a phrase inside a comment
  $P = Enter-Project 'prhard'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  # Names that are not ASCII, written from their code points so that this file stays ASCII.
  $billing = 'fatura' + [char]0x00E7 + [char]0x00E3 + 'o'
  $guide = 'guia-r' + [char]0x00E1 + 'pido.md'
  $billingSpec = Join-Path $P "espec/specs/$billing/spec.md"
  $listSpec = Join-Path $P 'espec/specs/invoice-list/spec.md'
  foreach ($spec in $billingSpec, $listSpec) {
    [System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($spec)) | Out-Null
    Write-Text $spec $plainBefore
  }
  $config = Join-Path $P 'espec/config.yaml'
  $configBase = Read-Text $config
  if ($configBase -cnotmatch $modeLine) { throw 'the config.yaml of a new project has no lanes.untracked_changes line' }
  Write-Text $config ($configBase -replace $modeLine, '  untracked_changes: require')
  Invoke-TestGit $P @('init', '-q', '-b', 'main', '.')
  Invoke-TestGit $P @('add', '-A')
  Invoke-TestGit $P @('commit', '-q', '-m', 'base')
  $base = ((& git -C $P rev-parse HEAD) -join '').Trim()
  if ($base -cnotmatch '^[0-9a-f]{40,}$') { throw "git rev-parse did not print a commit: $base" }
  $fresh = @('checkout', '-q', '-B', 'work', $base)
  $check = @('pr-check', '--base', $base)
  Invoke-TestGit $P $fresh
  [System.IO.File]::AppendAllText($billingSpec, "A hand edit.`n")
  Invoke-TestGit $P @('commit', '-q', '-a', '-m', 'hand')
  $out = Get-EspecFailure $cli $check 'expected pr-check to fail on a hand edit of a spec whose folder name is not ASCII'
  Assert-Has $out 'espec/specs/ changed, but no change was archived' 'expected pr-check to see the hand edit of a spec whose folder name is not ASCII'
  Invoke-TestGit $P $fresh
  [System.IO.Directory]::CreateDirectory((Join-Path $P 'docs')) | Out-Null
  Write-Text (Join-Path $P "docs/$guide") "x`n"
  Invoke-TestGit $P @('add', '-A')
  Invoke-TestGit $P @('commit', '-q', '-m', 'docs')
  Get-EspecOutput $cli $check 'expected a Markdown file with a name that is not ASCII not to count as code' | Out-Null
  Invoke-TestGit $P $fresh
  [System.IO.File]::AppendAllText($listSpec, "An archived edit.`n")
  New-Meta $P "archive/2026-12-01-proj-1-$billing" 'status: archived'
  Invoke-TestGit $P @('add', '-A')
  Invoke-TestGit $P @('commit', '-q', '-m', 'archive')
  Get-EspecOutput $cli $check 'expected pr-check to recognise an archive whose name is not ASCII' | Out-Null
  # A file dropped under espec/changes/ is not a change, and a phrase inside a comment is not a statement.
  Invoke-TestGit $P $fresh
  [System.IO.Directory]::CreateDirectory((Join-Path $P 'src')) | Out-Null
  Write-Text (Join-Path $P 'src/app.js') "code`n"
  Write-Text (Join-Path $P 'espec/changes/NOTES.txt') "x`n"
  Invoke-TestGit $P @('add', '-A')
  Invoke-TestGit $P @('commit', '-q', '-m', 'code')
  Get-EspecFailure $cli $check 'expected a stray file under espec/changes/ not to count as a change' | Out-Null
  $body = Join-Path $Extra 'body.md'
  Write-Text $body "<!--`nWhen nothing changes for users, write:`nespec: no behaviour change`n-->`nNew pricing logic.`n"
  Get-EspecFailure $cli ($check + @('--body-file', $body)) 'expected the phrase inside a comment of the description not to count' | Out-Null
  Write-Text $body "<!-- say why -->`nespec: no behaviour change, a rename`n"
  Get-EspecOutput $cli ($check + @('--body-file', $body)) 'expected the phrase on its own line to count next to a comment' | Out-Null

  # === an odd title, depends_on as a list, a byte order mark, an uncommitted edit under update, a
  # === subfolder, HTML in a definition, repos in flow style
  $P = Enter-Project 'left'
  $cli = Join-Path $P 'espec/bin/espec.ps1'
  $odd = Join-Path $P 'espec/changes/proj-1-odd'
  $plain = Join-Path $P 'espec/changes/proj-2-plain/.espec.yaml'
  # A title that holds a hash, a colon and quotes is written quoted and reads back whole.
  Get-EspecOutput $cli @('new', 'proj-1-odd', '--ticket', 'PROJ-1', '--title', 'Fix #12: export "CSV"') 'new failed for a title that holds a hash, a colon and quotes' | Out-Null
  if (@((Read-Text (Join-Path $odd '.espec.yaml')) -split "`r?`n") -cnotcontains 'title: "Fix #12: export \"CSV\""') {
    throw 'expected new to quote a title that holds a hash, a colon and quotes'
  }
  Assert-Has (Invoke-Espec $cli @('metrics', 'proj-1-odd')).Out '"title": "Fix #12: export \"CSV\"",' 'expected a quoted title to read back whole'
  Get-EspecOutput $cli @('new', 'proj-2-plain', '--title', 'Invoice CSV export') 'new failed for a plain title' | Out-Null
  if (@((Read-Text $plain) -split "`r?`n") -cnotcontains 'title: Invoice CSV export') { throw 'expected a plain title to stay as it was typed' }
  # depends_on written as a list, one change per line, is read like the one-line form.
  Write-Text $plain (((Read-Text $plain) -replace "`r", '') -replace '(?m)^depends_on:.*$', "depends_on:`n  - proj-1-odd`n  - proj-9-missing   # not there")
  $out = (Invoke-Espec $cli @('validate', 'proj-2-plain')).Out
  Assert-Has $out '.espec.yaml: depends on proj-1-odd' 'expected validate to read depends_on written as a list'
  Assert-Has $out "depends_on names 'proj-9-missing'" 'expected validate to check every entry of a depends_on list'
  Assert-Has (Get-EspecOutput $cli @('list') 'list failed on a depends_on list') 'needs proj-1-odd, proj-9-missing' 'expected list to show a depends_on list'
  # A key that holds only a comment is empty, and a quoted value may be followed by a comment.
  $text = (Read-Text $plain) -replace '(?m)^ticket:.*$', 'ticket:    # none yet'
  Write-Text $plain ($text -replace '(?m)^title:.*$', 'title: "Export: CSV"   # the short name')
  $out = Get-EspecOutput $cli @('list') 'list failed on a key that holds only a comment'
  if ($out -cnotmatch '(?m)^proj-2-plain +draft +- ') { throw "expected a key that holds only a comment to read as empty:`n$out" }
  Assert-Has (Invoke-Espec $cli @('metrics', 'proj-2-plain')).Out '"title": "Export: CSV",' 'expected a quoted value to be read without the comment after it'
  # A config.yaml that starts with a byte order mark keeps its first key.
  $config = Join-Path $P 'espec/config.yaml'
  $saved = (Read-Text $config) -replace "`r", ''
  $rest = $saved.Substring($saved.IndexOf("`ntickets:") + 1)
  [System.IO.File]::WriteAllText($config, "ai:`n  allowed: [claude-code]`n" + $rest, (New-Object System.Text.UTF8Encoding $true))
  if ([System.IO.File]::ReadAllBytes($config)[0] -ne 0xEF) { throw 'expected the test to write a byte order mark' }
  Assert-Has (Invoke-Espec $cli @('doctor')).Out 'ai.allowed: claude-code' 'expected the first key of a config.yaml with a byte order mark to be read'
  Write-Text $config $saved
  # A definition may hold HTML and code: only what the template left is a placeholder.
  $meta = Join-Path $odd '.espec.yaml'
  Write-Text $meta ((Read-Text $meta) -replace '(?m)^status: draft[^\r\n]*', 'status: defined')
  $more = @('Press <kbd>Ctrl</kbd> to export.', 'One<br>two.', 'The `<title>` element.',
    '<details><summary>More</summary>text</details>', '```', 'curl <host>', '```')
  [System.IO.File]::AppendAllText((Join-Path $odd 'feature.md'), ($more -join "`n") + "`n")
  $out = (Invoke-Espec $cli @('validate', 'proj-1-odd')).Out
  $flagged = @($out -split "`n" | Where-Object { $_.Contains('feature.md: placeholder') })
  foreach ($t in '<kbd>', '<br>', 'element', '<details>', 'curl') {
    if (@($flagged | Where-Object { $_.Contains($t) }).Count -gt 0) { throw "expected validate not to read $t in a definition as a template placeholder:`n$out" }
  }
  Assert-Has $out 'feature.md: placeholder: line 2: # Feature: <title>' 'expected a placeholder the template left still to fail'
  # From a subfolder, the project is the nearest folder above that holds espec/config.yaml.
  $deep = Join-Path $P 'src/deep'
  [System.IO.Directory]::CreateDirectory($deep) | Out-Null
  Set-Location -LiteralPath $deep
  Assert-Has (Get-EspecOutput $cli @('list') 'expected the CLI to find the project from a subfolder') 'proj-1-odd' 'expected list, run in a subfolder, to show the changes of the project'
  Get-EspecOutput $cli @('new', 'proj-3-sub') 'expected new to run in a subfolder' | Out-Null
  Set-Location -LiteralPath $P
  if (-not (Test-Path -LiteralPath (Join-Path $P 'espec/changes/proj-3-sub') -PathType Container)) {
    throw 'expected new, run in a subfolder, to create the change in the project'
  }
  # A folder named espec that is no project (the toolkit cloned into a home folder) does not make the
  # folder above it one.
  $homeDir = Join-Path $Extra 'home'
  [System.IO.Directory]::CreateDirectory((Join-Path $homeDir 'espec/template')) | Out-Null
  [System.IO.Directory]::CreateDirectory((Join-Path $homeDir 'work')) | Out-Null
  Set-Location -LiteralPath (Join-Path $homeDir 'work')
  $out = Get-EspecFailure $cli @('list') 'expected a folder above that holds espec/ with no config.yaml not to count as the project'
  Set-Location -LiteralPath $P
  Assert-Has $out 'error: . is not a espec project' 'expected the error to name this folder when no project is above it'
  Remove-Item -Recurse -Force -LiteralPath $homeDir
  # repos reads an entry written in flow style, on its own line or with the whole list on one line.
  $src = Join-Path $Extra 'flow-src'
  & git init -q -b main $src
  if ($LASTEXITCODE -ne 0) { throw 'git init failed' }
  Invoke-TestGit $src @('commit', '-q', '--allow-empty', '-m', 'init')
  $flow = "repos:`n  - {name: api, url: '$src', branch: main}   # the backend"
  Write-Text $config ($saved -replace '(?m)^repos: \[\]', $flow.Replace('$', '$$'))
  $out = Get-EspecOutput $cli @('repos') 'repos failed on an entry written in flow style'
  Assert-Has $out 'cloned     repos/api (main)' 'expected repos to read an entry written in flow style'
  Remove-Item -Recurse -Force -LiteralPath (Join-Path $P 'repos')
  $flow = "repos: [{name: api, url: '$src'}, {name: web, url: '$src'}]"
  Write-Text $config ($saved -replace '(?m)^repos: \[\]', $flow.Replace('$', '$$'))
  $out = Get-EspecOutput $cli @('repos') 'repos failed on a list of flow-style entries on one line'
  foreach ($name in 'api', 'web') {
    Assert-Has $out "cloned     repos/$name (main)" 'expected repos to read a list of flow-style entries on one line'
  }
  Remove-Item -Recurse -Force -LiteralPath (Join-Path $P 'repos'), $src
  Write-Text $config $saved
  # update refuses to overwrite a managed file with an edit that is not committed, and writes nothing.
  & git init -q -b main $P
  if ($LASTEXITCODE -ne 0) { throw 'git init failed' }
  Invoke-TestGit $P @('add', '-A')
  Invoke-TestGit $P @('commit', '-q', '-m', 'base')
  $agents = Join-Path $P 'espec/AGENTS.md'
  [System.IO.File]::AppendAllText($agents, "A local edit.`n")
  $out = Get-EspecFailure $Toolkit @('update', $P) 'expected update to refuse to overwrite an edit that is not committed'
  Assert-Has $out 'espec/AGENTS.md' 'expected update to name the file it would overwrite'
  Assert-Has (Read-Text $agents) 'A local edit.' 'expected update to leave the edit that is not committed'
  $out = Get-EspecOutput $Toolkit @('update', '--force', $P) 'update --force failed'
  Assert-Has $out 'updated    espec/AGENTS.md' 'expected update --force to overwrite it'
  Assert-Lacks (Read-Text $agents) 'A local edit.' 'expected update --force to replace the file'
  # A committed edit is in the history, so update replaces it as before.
  [System.IO.File]::AppendAllText($agents, "A committed edit.`n")
  Invoke-TestGit $P @('commit', '-q', '-a', '-m', 'edit')
  $out = Get-EspecOutput $Toolkit @('update', $P) 'update failed on a managed file whose edit is committed'
  Assert-Has $out 'updated    espec/AGENTS.md' 'expected update to replace a managed file whose edit is committed'

  Write-Output 'PowerShell CLI smoke test passed'
} catch {
  Write-Output "FAILED: $($_.Exception.Message)"
  Write-Output $_.InvocationInfo.PositionMessage
  Write-Output $_.ScriptStackTrace
  throw
} finally {
  # The location leaves the folders before they are removed.
  Set-Location -LiteralPath $Origin
  Remove-Item -Recurse -Force -LiteralPath $Work -ErrorAction SilentlyContinue
  Remove-Item -Recurse -Force -LiteralPath "$Work.bin" -ErrorAction SilentlyContinue
  Remove-Item -Recurse -Force -LiteralPath "$Work.sub" -ErrorAction SilentlyContinue
  Remove-Item -Recurse -Force -LiteralPath "$Work.full" -ErrorAction SilentlyContinue
  Remove-Item -Recurse -Force -LiteralPath $Extra -ErrorAction SilentlyContinue
}
