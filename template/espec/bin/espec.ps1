<#
.SYNOPSIS
  espec: helper CLI for Enterprise Spec Driven Development (spec-driven development) projects.
.DESCRIPTION
  Same behaviour as bin/espec. Works on Windows PowerShell 5.1 and PowerShell 7. No dependencies.
.EXAMPLE
  .\espec.ps1 init
  .\espec.ps1 new add-invoice-csv-export --ticket PROJ-123 --title "Export invoices as CSV"
  .\espec.ps1 validate
  .\espec.ps1 stamp add-invoice-csv-export
#>
[CmdletBinding()]
param(
  [Parameter(Position = 0)] [string] $Command = 'help',
  [Parameter(Position = 1, ValueFromRemainingArguments = $true)] [string[]] $Rest = @(),
  [string] $Ticket = '',
  [string] $Title = '',
  [string] $Kind = '',
  [switch] $Rebase,
  [switch] $NoPull,
  [Alias('h')] [switch] $Help
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# This script lives at <root>/espec/bin/espec.ps1. In the toolkit checkout <root> is template/,
# which init and update copy from. In a project it is the project itself.
$TemplateDir = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ToolkitRoot = Split-Path -Parent $TemplateDir
$Marker = '<!-- espec:feature-definition v1 -->'
$Tick = [string][char]0x2714
$Cross = [string][char]0x2716
$WarnSign = [string][char]0x26A0
$script:Checks = 0
$script:Fails = 0
# The assistant names ai.allowed in config.yaml accepts (espec/AGENTS.md, "Allowed AI assistants").
$AiNames = @('github-copilot', 'copilot-cli', 'claude-code', 'codex', 'cursor', 'gemini-cli', 'windsurf', 'rovo', 'm365-copilot', 'gemini', 'chatgpt', 'claude')

function Show-Usage {
  Write-Output @'
espec: spec-driven development helper (Enterprise Spec Driven Development)

Usage: espec.ps1 <command> [arguments]

  init [dir]                 Copy the espec template into a repository (never overwrites existing files)
  update [dir]               Refresh the managed files: prompts, command wrappers, instructions, workflow, AGENTS.md,
                             templates, espec/bin, espec/LICENSE.md, espec/.toolkit-version and the espec block in
                             the root AGENTS.md, CLAUDE.md and GEMINI.md. Reports managed
                             files the toolkit no longer ships; never deletes them
                             (init and update run from the toolkit checkout; the other commands work from espec/bin in a project)
  new <name> [options] [dir] Start a change under espec/changes/<name>
                             (options: --ticket KEY, --title "Title", --kind feature|bug,
                             --lane small|urgent, --declared-by NAME for the urgent lane)
  list [dir]                 Show active changes with status, ticket, task progress, lane and dependencies,
                             and the archived changes that are not live for everyone yet
  doctor [dir]               Check that a project is set up: the files espec needs, project.md and config.yaml
                             filled in, the validate workflow, CODEOWNERS
  validate [name] [dir]      Check one change, or every active change, plus the main specs
  metrics <name> [dir]       Print the Success metrics of an active or archived change as JSON, for an automation
                             that reads them after release; exits 1, naming each problem, when one cannot be read
  stamp <name> [--rebase] [dir]
                             Record in each MODIFIED and REMOVED requirement of a change the version of the main
                             spec it was written against. --rebase re-records requirements whose main spec changed.
  repos [--no-pull] [dir]    Clone the repositories listed under repos: (spec hub) and related_repos: in
                             espec/config.yaml into repos/, or fetch and fast-forward the clones already there,
                             then initialise their submodules and pull their Git LFS files
  version [dir]              Show the toolkit version a project was set up or last updated with
  help                       Show this help

[dir] defaults to the current directory. An espec/ folder marks an initialised project.
'@
}

function Fail([string]$Message) { [Console]::Error.WriteLine("error: $Message"); exit 1 }
function Require-Template([string]$Command) {
  $isToolkit = ((Split-Path -Leaf $TemplateDir) -eq 'template') -and (Test-Path -LiteralPath (Join-Path $TemplateDir 'espec/AGENTS.md') -PathType Leaf)
  if (-not $isToolkit) { Fail "init and update run from the toolkit checkout: <toolkit>\bin\espec.ps1 $Command <dir>" }
}
function Require-Project([string]$Dir) {
  if (-not (Test-Path -LiteralPath (Join-Path $Dir 'espec') -PathType Container)) {
    Fail "$Dir is not a espec project (no espec/ folder). Run: espec.ps1 init $Dir"
  }
}
function Get-Lines([string]$File) {
  $raw = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $File).Path)
  return @(($raw -replace "`r", '') -split "`n")
}
function Get-RelativePath([string]$Base, [string]$Path) {
  $b = $Base.TrimEnd('\', '/')
  if ($Path.Length -gt $b.Length -and $Path.StartsWith($b, [System.StringComparison]::OrdinalIgnoreCase)) {
    return $Path.Substring($b.Length).TrimStart('\', '/').Replace('\', '/')
  }
  return $Path.Replace('\', '/')
}
function Get-FirstOrDot([string[]]$Arguments) { if ($Arguments.Count -gt 0) { $Arguments[0] } else { '.' } }
function Get-ChangeDirs([string]$Dir) {
  $root = Join-Path $Dir 'espec/changes'
  if (-not (Test-Path -LiteralPath $root)) { return @() }
  return @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -ne 'archive' } | Sort-Object Name)
}
function Get-YamlValue([string]$File, [string]$Key) {
  if (-not (Test-Path -LiteralPath $File)) { return '' }
  foreach ($line in @(Get-Lines $File)) {
    if ($line.StartsWith($Key + ':', [System.StringComparison]::Ordinal)) {
      return (($line -replace ('^' + [regex]::Escape($Key) + ':'), '') -replace '\s+#.*$', '').Trim()
    }
  }
  return ''
}

# A scalar one level under a top-level section of config.yaml, without its trailing comment or quotes.
# Empty when absent.
function Get-ConfigValue([string]$File, [string]$Section, [string]$Key) {
  if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { return '' }
  $on = $false
  foreach ($l in @(Get-Lines $File)) {
    if ($l -cmatch '^[^ \t#]') { $on = $l.StartsWith($Section + ':', [System.StringComparison]::Ordinal); continue }
    if ($on -and $l -cmatch ('^[ \t]+' + [regex]::Escape($Key) + ':[ \t]*(.*)$')) {
      return (($Matches[1] -replace '[ \t]+#.*$', '') -replace '"', '').Trim()
    }
  }
  return ''
}

# The items of a list one level under a top-level section of config.yaml, without comments or quotes.
# Reads a flow list ([a, b]) and a block list (- a). Empty when absent or empty.
function Get-ConfigList([string]$File, [string]$Section, [string]$Key) {
  if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { return @() }
  $clean = { param([string]$v) (($v -replace '[ \t]+#.*$', '').Trim()) -replace '^["'']|["'']$', '' }
  $on = $false; $inKey = $false; $keyIndent = 0
  $items = New-Object System.Collections.Generic.List[string]
  foreach ($l in @(Get-Lines $File)) {
    if ($l -cmatch '^[^ \t#]') { $on = $l.StartsWith($Section + ':', [System.StringComparison]::Ordinal); $inKey = $false; continue }
    if (-not $on -or $l -cmatch '^[ \t]*(#|$)') { continue }
    $indent = $l.Length - $l.TrimStart(' ', "`t").Length
    if ($inKey -and $l -cmatch '^[ \t]*- (.*)$') { $v = & $clean $Matches[1]; if ($v -ne '') { $items.Add($v) }; continue }
    if ($inKey -and $indent -le $keyIndent) { $inKey = $false }
    if ($l -cmatch ('^[ \t]+' + [regex]::Escape($Key) + ':[ \t]*(.*)$')) {
      $v = & $clean $Matches[1]
      if ($v.StartsWith('[')) {
        foreach ($x in ($v -replace '^\[|\]$', '').Split(',')) { $x = & $clean $x; if ($x -ne '') { $items.Add($x) } }
      }
      elseif ($v -eq '') { $inKey = $true; $keyIndent = $indent }
      else { $items.Add($v) }
    }
  }
  return $items.ToArray()
}

# The entries under tickets.columns that espec has no status for, as a command or as command.key.
# A name under a key espec does not know is never used.
function Get-UnknownColumns([string]$File) {
  $out = @()
  if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { return $out }
  $known = @('feature-definition.draft', 'feature-definition.waiting_for_analytics', 'feature-definition.ready',
    'assess.started', 'assess.further_discovery', 'assess.ready', 'tech-proposal.written',
    'implementation.started', 'implementation.done', 'archive.accepted', 'archive.done')
  $t = $false; $c = 0; $g = 0; $cmd = ''; $skip = $false
  foreach ($l in @(Get-Lines $File)) {
    if ($l -cmatch '^[^ \t#]') { $t = $l.StartsWith('tickets:', [System.StringComparison]::Ordinal); $c = 0; continue }
    if (-not $t -or $l -cmatch '^[ \t]*(#|$)') { continue }
    $ind = $l.Length - $l.TrimStart(' ', "`t").Length
    $key = $l.Substring($ind) -replace '[ \t]*:.*$', ''
    if ($c -gt 0 -and $ind -le $c) { $c = 0 }
    if ($c -eq 0) { if ($key -ceq 'columns') { $c = $ind; $g = 0 }; continue }
    if ($g -eq 0 -or $ind -le $g) {
      $g = $ind; $cmd = $key
      $skip = (@($known | Where-Object { $_.StartsWith($cmd + '.', [System.StringComparison]::Ordinal) }).Count -eq 0)
      if ($skip) { $out += $cmd }
      continue
    }
    if (-not $skip -and -not ($known -ccontains "$cmd.$key")) { $out += "$cmd.$key" }
  }
  return $out
}

# ---------------------------------------------------------------- init / update

function Invoke-Init([string]$Dir) {
  Require-Template 'init'
  New-Item -ItemType Directory -Force -Path $Dir | Out-Null
  $base = (Resolve-Path -LiteralPath $TemplateDir).Path
  Write-Output "Initialising espec in $Dir"
  foreach ($file in @(Get-ChildItem -LiteralPath $base -Recurse -File -Force | Sort-Object FullName)) {
    $rel = Get-RelativePath $base $file.FullName
    $dest = Join-Path $Dir $rel
    if (Test-Path -LiteralPath $dest) {
      Write-Output "  skipped (exists)  $rel"
    } else {
      New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
      Copy-Item -LiteralPath $file.FullName -Destination $dest
      Write-Output "  created           $rel"
    }
  }
  Write-ToolkitRecord $Dir
  Write-AgentEntries $Dir
  Write-Output @"

Next steps:
  1. Edit espec/project.md and espec/config.yaml: product, stack, conventions, ticket system.
  2. Commit the new files. The workflow in .github/workflows/espec-validate.yml runs
     espec/bin/espec validate on every pull request; make it a required check.
  3. Restart your IDE so GitHub Copilot picks up the prompt files in .github/prompts. GitHub Copilot
     CLI and Claude Code run the same commands from the wrappers in .claude/commands. Codex, Cursor,
     Gemini CLI and other assistants find espec through AGENTS.md, CLAUDE.md and GEMINI.md.
  4. Name the tech proposal approvers in CODEOWNERS and require code owner review on the default
     branch: docs/guides/setup-engineering.md, step 5, in the toolkit.
  5. Point product managers to the product-ai pack (Rovo, M365 Copilot or any AI chat) in $(Join-Path $ToolkitRoot 'product-ai')
"@
}

# Copy the toolkit licence and version into <Dir>/espec. The licence travels with every copy of the
# toolkit's files; the version tells the team which prompts they are running.
function Write-ToolkitRecord([string]$Dir) {
  foreach ($pair in @(@('LICENSE.md', 'espec/LICENSE.md'), @('VERSION', 'espec/.toolkit-version'))) {
    $src = Join-Path $ToolkitRoot $pair[0]
    $dest = Join-Path $Dir $pair[1]
    if (-not (Test-Path -LiteralPath $dest)) { Copy-Item -LiteralPath $src -Destination $dest; Write-Output "  created    $($pair[1])" }
    elseif ((Get-FileHash -LiteralPath $src).Hash -eq (Get-FileHash -LiteralPath $dest).Hash) { Write-Output "  unchanged  $($pair[1])" }
    else { Copy-Item -LiteralPath $src -Destination $dest -Force; Write-Output "  updated    $($pair[1])" }
  }
}
function Get-VersionText([string]$File) { return ([System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $File).Path)).Trim() }

# Keep the espec block (espec/templates/agent-entry.md) in the files coding assistants read on their
# own: AGENTS.md (Codex, Cursor, Windsurf, GitHub Copilot's coding agent), CLAUDE.md (Claude Code) and
# GEMINI.md (Gemini CLI). A missing file is created. In a file that exists, only the text between the
# espec markers changes; without markers the block is appended.
function Write-AgentEntries([string]$Dir) {
  $block = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath (Join-Path $TemplateDir 'espec/templates/agent-entry.md')).Path)
  $utf8 = New-Object System.Text.UTF8Encoding $false
  foreach ($f in 'AGENTS.md', 'CLAUDE.md', 'GEMINI.md') {
    $dest = Join-Path $Dir $f
    if (-not (Test-Path -LiteralPath $dest)) {
      [System.IO.File]::WriteAllText([System.IO.Path]::GetFullPath((Join-Path (Resolve-Path -LiteralPath $Dir).Path $f)), $block, $utf8)
      Write-Output "  created    $f"; continue
    }
    $path = (Resolve-Path -LiteralPath $dest).Path
    $text = [System.IO.File]::ReadAllText($path)
    $start = [regex]::Match($text, '(?m)^<!-- espec:start')
    $end = if ($start.Success) { [regex]::Match($text.Substring($start.Index), '(?m)^<!-- espec:end[^\n]*(\n|$)') } else { $null }
    if ($start.Success -and $end.Success) {
      $what = 'updated '
      $new = $text.Substring(0, $start.Index) + $block + $text.Substring($start.Index + $end.Index + $end.Length)
    } elseif ($start.Success) {
      Write-Output "  skipped    $f (it has <!-- espec:start but no <!-- espec:end: fix the markers)"; continue
    } else {
      $what = 'appended'
      $sep = if ($text -eq '' -or $text.EndsWith("`n")) { "`n" } else { "`n`n" }
      $new = $text + $sep + $block
    }
    if ($new -ceq $text) { Write-Output "  unchanged  $f" }
    else { [System.IO.File]::WriteAllText($path, $new, $utf8); Write-Output "  $what   $f (espec block)" }
  }
}

# Files that update may overwrite, relative to the project root.
function Get-ManagedFiles {
  $base = (Resolve-Path -LiteralPath $TemplateDir).Path
  $files = @()
  $files += @(Get-ChildItem -LiteralPath (Join-Path $base '.github/prompts') -File -Filter 'espec-*.prompt.md')
  $files += @(Get-ChildItem -LiteralPath (Join-Path $base '.claude/commands') -File -Filter 'espec-*.md')
  $files += @(Get-ChildItem -LiteralPath (Join-Path $base '.github/instructions') -File -Filter 'espec.instructions.md')
  $files += @(Get-ChildItem -LiteralPath (Join-Path $base '.github/workflows') -File -Filter 'espec-*.yml')
  $files += @(Get-Item -LiteralPath (Join-Path $base 'espec/AGENTS.md'))
  $files += @(Get-ChildItem -LiteralPath (Join-Path $base 'espec/templates') -File)
  $files += @(Get-ChildItem -LiteralPath (Join-Path $base 'espec/bin') -File)
  return @($files | ForEach-Object { Get-RelativePath $base $_.FullName } | Sort-Object)
}

function Invoke-Update([string]$Dir) {
  Require-Template 'update'
  Require-Project $Dir
  $recorded = Join-Path $Dir 'espec/.toolkit-version'
  $from = if (Test-Path -LiteralPath $recorded) { 'v' + (Get-VersionText $recorded) } else { 'unknown' }
  Write-Output "Updating managed espec files in $Dir ($from -> v$(Get-VersionText (Join-Path $ToolkitRoot 'VERSION')))"
  foreach ($rel in @(Get-ManagedFiles)) {
    $src = Join-Path $TemplateDir $rel
    $dest = Join-Path $Dir $rel
    if (-not (Test-Path -LiteralPath $dest)) {
      New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
      Copy-Item -LiteralPath $src -Destination $dest
      Write-Output "  created    $rel"
    } elseif ((Get-FileHash -LiteralPath $src).Hash -eq (Get-FileHash -LiteralPath $dest).Hash) {
      Write-Output "  unchanged  $rel"
    } else {
      Copy-Item -LiteralPath $src -Destination $dest -Force
      Write-Output "  updated    $rel"
    }
  }
  # A managed file the toolkit no longer ships stays in the project: say so, never delete it.
  foreach ($rel in @(Get-Orphans $Dir)) {
    Write-Output "  orphaned   $rel (not in the toolkit any more: delete it unless the project added it)"
  }
  Write-ToolkitRecord $Dir
  Write-AgentEntries $Dir
  Write-Output 'Done. copilot-instructions.md, CODEOWNERS, project.md, config.yaml, specs/ and changes/ were not touched,'
  Write-Output 'nor anything outside the espec block in AGENTS.md, CLAUDE.md and GEMINI.md.'
}

# Files in Dir that match the managed patterns and that the toolkit does not ship.
function Get-Orphans([string]$Dir) {
  $base = (Resolve-Path -LiteralPath $Dir).Path
  $found = @()
  foreach ($spec in @(@('.github/prompts', 'espec-*.prompt.md'), @('.claude/commands', 'espec-*.md'), @('.github/workflows', 'espec-*.yml'), @('espec/templates', '*'), @('espec/bin', '*'))) {
    $folder = Join-Path $base $spec[0]
    if (-not (Test-Path -LiteralPath $folder -PathType Container)) { continue }
    $found += @(Get-ChildItem -LiteralPath $folder -File -Filter $spec[1])
  }
  return @($found | ForEach-Object { Get-RelativePath $base $_.FullName } | Where-Object { -not (Test-Path -LiteralPath (Join-Path $TemplateDir $_) -PathType Leaf) } | Sort-Object)
}

function Invoke-Version([string]$Dir) {
  $recorded = Join-Path $Dir 'espec/.toolkit-version'
  $toolkitVersion = Join-Path $ToolkitRoot 'VERSION'
  if (Test-Path -LiteralPath $recorded) { Write-Output "espec v$(Get-VersionText $recorded) ($Dir)" }
  elseif ((Split-Path -Leaf $TemplateDir) -eq 'template' -and (Test-Path -LiteralPath $toolkitVersion)) {
    Write-Output "espec v$(Get-VersionText $toolkitVersion) (toolkit at $ToolkitRoot)"
  } else {
    Write-Output "espec: version not recorded in $Dir. Run espec.ps1 update from the toolkit to record it."
  }
}

# ---------------------------------------------------------------- new / list

function Invoke-New([string[]]$Arguments) {
  $name = ''; $dir = '.'; $ticket = $Ticket; $title = $Title; $kind = $Kind; $lane = ''; $declared = ''; $i = 0
  while ($i -lt $Arguments.Count) {
    $a = $Arguments[$i]
    if ($a -eq '--ticket' -and ($i + 1) -lt $Arguments.Count) { $ticket = $Arguments[$i + 1]; $i += 2 }
    elseif ($a -eq '--title' -and ($i + 1) -lt $Arguments.Count) { $title = $Arguments[$i + 1]; $i += 2 }
    elseif ($a -eq '--kind' -and ($i + 1) -lt $Arguments.Count) { $kind = $Arguments[$i + 1]; $i += 2 }
    elseif ($a -like '--kind=*') { $kind = $a -replace '^--kind=', ''; $i++ }
    elseif ($a -eq '--lane' -and ($i + 1) -lt $Arguments.Count) { $lane = $Arguments[$i + 1]; $i += 2 }
    elseif ($a -like '--lane=*') { $lane = $a -replace '^--lane=', ''; $i++ }
    elseif ($a -eq '--declared-by' -and ($i + 1) -lt $Arguments.Count) { $declared = $Arguments[$i + 1]; $i += 2 }
    elseif ($a -like '--declared-by=*') { $declared = $a -replace '^--declared-by=', ''; $i++ }
    elseif ($a -like '--ticket=*') { $ticket = $a -replace '^--ticket=', ''; $i++ }
    elseif ($a -like '--title=*') { $title = $a -replace '^--title=', ''; $i++ }
    elseif ($a -like '-*') { Fail "unknown option: $a" }
    elseif (-not $name) { $name = $a; $i++ }
    else { $dir = $a; $i++ }
  }
  if (-not $name) { Fail 'usage: espec.ps1 new <change-name> [--ticket KEY] [--title "Title"] [--kind feature|bug] [--lane small|urgent] [--declared-by NAME] [dir]' }
  if (@('', 'feature', 'bug') -cnotcontains $kind) { Fail "--kind must be feature or bug: $kind" }
  if (@('', 'standard', 'small', 'urgent') -cnotcontains $lane) { Fail "--lane must be standard, small or urgent: $lane" }
  if ($lane -ceq 'urgent' -and -not $declared) { Fail '--lane urgent needs --declared-by NAME: who declared the emergency' }
  if ($name -cnotmatch '^[a-z0-9]+(-[a-z0-9]+)*$') { Fail "change name must be kebab-case (lowercase letters, digits, dashes): $name" }
  Require-Project $dir
  $tpl = Join-Path $dir 'espec/templates'
  foreach ($f in 'feature.md', 'tech-proposal.md', 'tasks.md', 'espec.yaml') {
    if (-not (Test-Path -LiteralPath (Join-Path $tpl $f))) { Fail "$tpl/$f is missing. Run: espec.ps1 update $dir" }
  }
  if ($kind -eq 'bug' -and -not (Test-Path -LiteralPath (Join-Path $tpl 'bug.md'))) { Fail "$tpl/bug.md is missing. Run: espec.ps1 update $dir" }
  if ($lane -ceq 'small' -and $kind -ne 'bug' -and -not (Test-Path -LiteralPath (Join-Path $tpl 'small.md'))) { Fail "$tpl/small.md is missing. Run: espec.ps1 update $dir" }
  $change = Join-Path $dir "espec/changes/$name"
  if (Test-Path -LiteralPath $change) { Fail "$change already exists" }

  $today = Get-Date -Format 'yyyy-MM-dd'
  # The urgent lane fixes first: the folder holds only .espec.yaml until the paper is written,
  # and the paper is due one week after the change was declared.
  $due = ''
  if ($lane -ceq 'urgent') {
    $due = (Get-Date).AddDays(7).ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
    New-Item -ItemType Directory -Force -Path $change | Out-Null
  } else {
    New-Item -ItemType Directory -Force -Path (Join-Path $change 'specs') | Out-Null
    foreach ($f in 'feature.md', 'tech-proposal.md', 'tasks.md') {
      Copy-Item -LiteralPath (Join-Path $tpl $f) -Destination (Join-Path $change $f)
    }
    if ($kind -eq 'bug') { Copy-Item -LiteralPath (Join-Path $tpl 'bug.md') -Destination (Join-Path $change 'feature.md') -Force }
    if ($lane -ceq 'small' -and $kind -ne 'bug') { Copy-Item -LiteralPath (Join-Path $tpl 'small.md') -Destination (Join-Path $change 'feature.md') -Force }
  }
  $yaml = @(foreach ($line in @(Get-Lines (Join-Path $tpl 'espec.yaml'))) {
    if ($ticket -and $line -cmatch '^ticket:') { "ticket: $ticket" }
    elseif ($title -and $line -cmatch '^title:') { "title: $title" }
    elseif ($kind -and $line -cmatch '^kind:') { "kind: $kind" }
    elseif ($lane -and $line -cmatch '^lane:') { "lane: $lane" }
    elseif ($lane -ceq 'urgent' -and $line -cmatch '^status:') { 'status: in-progress' }
    elseif ($line -cmatch '^created:') { "created: $today" }
    elseif ($lane -ceq 'urgent' -and $line -cmatch '^# declared_by:') { "declared_by: $declared" }
    elseif ($lane -ceq 'urgent' -and $line -cmatch '^# catch_up_by:') { "catch_up_by: $due" }
    else { $line }
  })
  # A template from before the lanes has no such lines: add them.
  if ($lane -and @($yaml | Where-Object { $_ -cmatch '^lane:' }).Count -eq 0) { $yaml += "lane: $lane" }
  if ($lane -ceq 'urgent') {
    if (@($yaml | Where-Object { $_ -cmatch '^declared_by:' }).Count -eq 0) { $yaml += "declared_by: $declared" }
    if (@($yaml | Where-Object { $_ -cmatch '^catch_up_by:' }).Count -eq 0) { $yaml += "catch_up_by: $due" }
  }
  $target = Join-Path (Resolve-Path -LiteralPath $change).Path '.espec.yaml'
  [System.IO.File]::WriteAllText($target, (@($yaml) -join "`n").TrimEnd("`n") + "`n")

  Write-Output "Created $change"
  if ($lane -ceq 'urgent') {
    Write-Output "  .espec.yaml  (urgent lane, declared by $declared, paper due $due)"
    Write-Output ''
    Write-Output 'Next: commit this file with the fix, so the pull request records that the paper is owed.'
    Write-Output "      Before $due, run /espec-tech-proposal $name in Copilot Chat to write the record of what shipped."
    return
  }
  Write-Output '  feature.md  tech-proposal.md  tasks.md  specs/  .espec.yaml'
  Write-Output ''
  if ($lane -ceq 'small') {
    Write-Output 'Small lane: one pull request carries this folder and the code, and the reviewer approves both.'
  }
  if ($kind -eq 'bug') {
    Write-Output 'Next: fill in feature.md from the bug report (expected versus actual, steps to reproduce),'
    Write-Output "      set status: defined, then run /espec-tech-proposal $name in Copilot Chat"
  } else {
    Write-Output "Next: in Copilot Chat run  /espec-feature-definition $name"
    Write-Output '      or paste the feature definition from the ticket into feature.md and set status: defined'
  }
}

function Get-TaskCounts([string]$File) {
  $lines = @(Get-Lines $File)
  $total = @($lines | Where-Object { $_ -cmatch '^\s*- \[.\]' }).Count
  $done = @($lines | Where-Object { $_ -cmatch '^\s*- \[[xX]\]' }).Count
  return "$done/$total"
}

function Invoke-List([string]$Dir) {
  Require-Project $Dir
  $fmt = '{0,-36} {1,-13} {2,-18} {3,-9} {4}'
  Write-Output ($fmt -f 'NAME', 'STATUS', 'TICKET', 'TASKS', 'LANE')
  $changes = @(Get-ChangeDirs $Dir)
  foreach ($c in $changes) {
    $meta = Join-Path $c.FullName '.espec.yaml'
    $status = Get-YamlValue $meta 'status'; if (-not $status) { $status = '?' }
    $ticket = Get-YamlValue $meta 'ticket'; if (-not $ticket) { $ticket = '-' }
    $tasksFile = Join-Path $c.FullName 'tasks.md'
    $tasks = if (Test-Path -LiteralPath $tasksFile) { Get-TaskCounts $tasksFile } else { 'no tasks' }
    $lane = Get-ChangeLane $c.FullName
    if ($lane -ceq 'urgent') { $lane = "urgent, paper due $(Get-YamlValue $meta 'catch_up_by')" }
    $deps = (Get-YamlValue $meta 'depends_on').Trim().TrimStart('[').TrimEnd(']')
    if ($deps) { $lane = "$lane; needs $deps" }
    Write-Output ($fmt -f $c.Name, $status, $ticket, $tasks, $lane)
  }
  if ($changes.Count -eq 0) { Write-Output '(no active changes)' }
  $archiveDir = Join-Path $Dir 'espec/changes/archive'
  $archived = 0
  if (Test-Path -LiteralPath $archiveDir) { $archived = @(Get-ChildItem -LiteralPath $archiveDir -Directory).Count }
  Write-Output ''
  Write-Output "$($changes.Count) active change(s), $archived archived."
  # Merged is not live: name the archived changes that are still rolling out, or were turned off.
  $first = $true
  if (Test-Path -LiteralPath $archiveDir) {
    foreach ($a in @(Get-ChildItem -LiteralPath $archiveDir -Directory | Sort-Object Name)) {
      $ameta = Join-Path $a.FullName '.espec.yaml'
      $r = Get-YamlValue $ameta 'rollout'
      if (@('pending', 'partial', 'withdrawn') -cnotcontains $r) { continue }
      if ($first) { Write-Output ''; Write-Output 'Archived, not live for everyone yet:'; $first = $false }
      $note = (Get-YamlValue $ameta 'rollout_note').Trim('"')
      Write-Output ('  {0,-44} {1,-10} {2}' -f $a.Name, $r, $note)
    }
  }
}

# ---------------------------------------------------------------- doctor

# What keeps the CODEOWNERS entries for espec paths from requesting a review: an owner that is a
# placeholder (TODO, TBD, FIXME, <...>, your-org), which GitHub reports as an unknown owner, or an espec
# path with no owner. 'no espec paths' alone when no entry is for an espec path.
function Get-CodeownersProblems([string]$File) {
  $out = @(); $found = $false; $lines = @(Get-Lines $File)
  for ($i = 0; $i -lt $lines.Count; $i++) {
    $l = $lines[$i].Trim()
    if ($l -eq '' -or $l.StartsWith('#')) { continue }
    $w = @(($l -replace '[ \t]+#.*$', '').Split([char[]]@(' ', "`t"), [System.StringSplitOptions]::RemoveEmptyEntries))
    if ($w[0] -cnotmatch 'espec') { continue }
    $found = $true
    if ($w.Count -lt 2) { $out += "line $($i + 1): $($w[0]) has no owner: name the tech proposal approvers"; continue }
    foreach ($o in $w[1..($w.Count - 1)]) {
      if ($o -cmatch 'TODO|TBD|FIXME|your-org|[<>]') {
        $out += "line $($i + 1): $o is a placeholder, not a team or user. GitHub requests no review from it, so the Approved line of a tech proposal is not binding: name the real approvers"
      }
    }
  }
  if (-not $found) { return @('no espec paths') }
  return $out
}

# The errors GitHub reports in the CODEOWNERS file of the default branch, read with the GitHub CLI.
# $null when gh is not installed or not signed in to the host of origin, origin is not a GitHub
# repository, or the call fails (offline).
function Get-CodeownersGithubErrors([string]$Dir) {
  if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { return $null }
  $origin = Invoke-Git @('-C', $Dir, 'remote', 'get-url', 'origin')
  if (-not $origin.Ok) { return $null }
  $url = $origin.Out.TrimEnd('/') -replace '\.git$', ''
  # https://host/owner/repo, ssh://git@host:port/owner/repo or git@host:owner/repo
  if ($url -cmatch '^[a-z+]+://(?:[^@/]+@)?([^/:]+)(?::[0-9]+)?/([^/]+/[^/]+)$' -or $url -cmatch '^[^@/:]+@([^/:]+):([^/]+/[^/]+)$') {
    $ghHost = $Matches[1]; $slug = $Matches[2]
  } else { return $null }
  if (-not (Invoke-Native 'gh' @('auth', 'status', '--hostname', $ghHost)).Ok) { return $null }
  $res = Invoke-Native 'gh' @('api', '--hostname', $ghHost, "repos/$slug/codeowners/errors")
  if (-not $res.Ok) { return $null }
  try { $errors = @((ConvertFrom-Json $res.Out).errors) } catch { return $null }
  # The comma keeps an empty list a list: no error is an answer, unlike $null.
  return , @($errors | ForEach-Object { "$($_.path) on the default branch: $(($_.message -split "`n")[0])" })
}

# Is the project set up? The files espec needs, the two files the team fills in, and the pieces that
# make validation and approval binding. Only a missing file is a failure.
function Invoke-Doctor([string]$Dir) {
  Require-Project $Dir
  Write-Output "espec doctor: $Dir"
  foreach ($f in 'espec/AGENTS.md', 'espec/project.md', 'espec/config.yaml', 'espec/bin/espec', 'espec/templates/feature.md', 'espec/templates/tech-proposal.md', 'espec/templates/tasks.md', 'espec/templates/espec.yaml', 'espec/templates/pull-request.md') {
    if (Test-Path -LiteralPath (Join-Path $Dir $f) -PathType Leaf) { Add-Pass $f }
    else { Add-Fail "$f is missing. Run espec update from the toolkit" }
  }
  $recorded = Join-Path $Dir 'espec/.toolkit-version'
  if (Test-Path -LiteralPath $recorded) { Add-Pass "toolkit version v$(Get-VersionText $recorded)" }
  else { Add-Warning 'espec/.toolkit-version is missing: run espec update from the toolkit to record the version' }
  $promptDir = Join-Path $Dir '.github/prompts'
  $prompts = @()
  if (Test-Path -LiteralPath $promptDir -PathType Container) {
    $prompts = @(Get-ChildItem -LiteralPath $promptDir -File -Filter 'espec-*.prompt.md' | Sort-Object Name)
  }
  foreach ($p in $prompts) {
    $cmdName = $p.Name -replace '\.prompt\.md$', ''
    if (-not (Test-Path -LiteralPath (Join-Path $Dir ".claude/commands/$cmdName.md") -PathType Leaf)) {
      Add-Warning ".claude/commands/$cmdName.md is missing: GitHub Copilot CLI and Claude Code cannot run /$cmdName"
    }
  }
  if ($prompts.Count -gt 0) { Add-Pass "$($prompts.Count) command prompt files in .github/prompts" }
  else { Add-Fail 'no espec prompt files in .github/prompts. Run espec update from the toolkit' }
  if (Test-Path -LiteralPath (Join-Path $Dir '.github/workflows/espec-validate.yml') -PathType Leaf) { Add-Pass 'the validate workflow is in .github/workflows' }
  else { Add-Warning '.github/workflows/espec-validate.yml is missing: nothing validates pull requests' }
  $project = Join-Path $Dir 'espec/project.md'
  if ((Test-Path -LiteralPath $project -PathType Leaf) -and (@(Get-Lines $project) -join "`n").Contains('What this repository is, who uses it')) {
    Add-Warning 'espec/project.md still holds the template text: fill it in'
  }
  $config = Join-Path $Dir 'espec/config.yaml'
  if (Test-Path -LiteralPath $config -PathType Leaf) {
    $lines = @(Get-Lines $config)
    if (($lines -join "`n") -cmatch 'your-company|your-org/your-repo|Describe the product in two sentences') {
      Add-Warning 'espec/config.yaml still holds template values: set the ticket system and the context'
    }
    $sys = ''; $inTickets = $false
    foreach ($l in $lines) {
      if ($l -cmatch '^tickets:') { $inTickets = $true; continue }
      if ($inTickets -and $l -cmatch '^[^ \t#]') { $inTickets = $false }
      if ($inTickets -and $l -cmatch '^[ \t]+system:[ \t]*(.*)$') { $sys = ($Matches[1] -replace '[ \t]+#.*$', '').Trim(); break }
    }
    if (@('jira', 'github', 'azure-devops') -ccontains $sys) { Add-Pass "tickets.system is $sys" }
    else { Add-Warning "tickets.system in espec/config.yaml is '$sys': use jira, github or azure-devops" }
    # Absent means enabled: every command moves the ticket unless the project says otherwise.
    $move = Get-ConfigValue $config 'tickets' 'move'
    if ($move -eq '' -or $move -ceq 'enabled') { Add-Pass 'tickets.move is enabled' }
    elseif ($move -ceq 'disabled') { Add-Pass 'tickets.move is disabled' }
    else { Add-Warning "tickets.move in espec/config.yaml is '$move': use enabled or disabled" }
    foreach ($entry in @(Get-UnknownColumns $config)) {
      Add-Warning "tickets.columns in espec/config.yaml has '$entry', which is not an espec status: its name is never used"
    }
    # Absent or empty means any assistant the organisation approved.
    $allowed = @(Get-ConfigList $config 'ai' 'allowed')
    if ($allowed.Count -eq 0) { Add-Pass 'ai.allowed is empty: any assistant the organisation approved' }
    else {
      Add-Pass "ai.allowed: $($allowed -join ', ')"
      foreach ($name in $allowed) {
        if ($AiNames -cnotcontains $name) {
          Add-Warning "ai.allowed in espec/config.yaml has '$name', which is not an assistant espec knows: check the spelling"
        }
      }
    }
    # Absent means disabled: a project set up before the follow-up existed has nothing to change.
    $followUp = Get-ConfigValue $config 'analytics' 'follow_up'
    if (@('enabled', 'disabled') -ccontains $followUp) { Add-Pass "analytics.follow_up is $followUp" }
    elseif ($followUp -ne '') { Add-Warning "analytics.follow_up in espec/config.yaml is '$followUp': use enabled or disabled" }
    if ($followUp -ceq 'enabled') {
      $template = Get-ConfigValue $config 'analytics' 'template'
      if ($template -eq '') { $template = 'espec/templates/analytics-ticket.md' }
      if (Test-Path -LiteralPath (Join-Path $Dir $template) -PathType Leaf) { Add-Pass "analytics.template is $template" }
      else { Add-Warning "analytics.template in espec/config.yaml is '$template', which does not exist: the analytics ticket has no text" }
    }
    # Absent means enabled: a change that created a feature flag leaves a ticket for removing it.
    $removal = Get-ConfigValue $config 'feature_flags' 'removal_ticket'
    if ($removal -eq '' -or $removal -ceq 'enabled') {
      Add-Pass 'feature_flags.removal_ticket is enabled'
      $template = Get-ConfigValue $config 'feature_flags' 'template'
      if ($template -eq '') { $template = 'espec/templates/flag-removal-ticket.md' }
      if (-not (Test-Path -LiteralPath (Join-Path $Dir $template) -PathType Leaf)) {
        Add-Warning "feature_flags.template in espec/config.yaml is '$template', which does not exist: the flag removal ticket has no text"
      }
    }
    elseif ($removal -ceq 'disabled') { Add-Pass 'feature_flags.removal_ticket is disabled' }
    else { Add-Warning "feature_flags.removal_ticket in espec/config.yaml is '$removal': use enabled or disabled" }
  }
  # GitHub reads the first of these it finds.
  $owners = ''
  foreach ($candidate in '.github/CODEOWNERS', 'CODEOWNERS', 'docs/CODEOWNERS') {
    if (-not $owners -and (Test-Path -LiteralPath (Join-Path $Dir $candidate) -PathType Leaf)) { $owners = $candidate }
  }
  if (-not $owners) { Add-Warning 'no CODEOWNERS file: nothing makes the Approved line of a tech proposal binding' }
  else {
    $problems = @(Get-CodeownersProblems (Join-Path $Dir $owners))
    if ($problems.Count -eq 0) { Add-Pass "$owners names owners for espec paths" }
    elseif ($problems[0] -ceq 'no espec paths') { Add-Warning "$owners names no owner for espec paths: add the tech proposal approvers" }
    else { foreach ($p in $problems) { Add-Warning "$owners $p" } }
    $github = Get-CodeownersGithubErrors $Dir
    if ($null -ne $github) {
      if ($github.Count -eq 0) { Add-Pass 'GitHub finds no error in the CODEOWNERS file of the default branch' }
      else { foreach ($e in $github) { Add-Warning "GitHub finds an error in $e" } }
    }
  }
  Write-Output ''
  Write-Output "$($script:Checks) checks, $($script:Fails) failures"
  if ($script:Fails -gt 0) { exit 1 }
}

# ---------------------------------------------------------------- validate

function Add-Pass([string]$Message) { $script:Checks++; Write-Output "  $Tick $Message" }
function Add-Fail([string]$Message) { $script:Checks++; $script:Fails++; Write-Output "  $Cross $Message" }
function Add-Warning([string]$Message) { Write-Output "  $WarnSign warning: $Message" }
function Assert-Check([bool]$Condition, [string]$Message) { if ($Condition) { Add-Pass $Message } else { Add-Fail $Message } }

# Lines of one "## Heading" section, up to the next ## heading.
function Get-Section([string[]]$Lines, [string]$Heading) {
  $on = $false; $out = @()
  foreach ($l in $Lines) {
    if ($l -cmatch '^## ') { $on = ($l.TrimEnd() -ceq $Heading) }
    if ($on) { $out += $l }
  }
  return $out
}
# True when a section has a line that is neither blank nor an HTML comment.
function Test-SectionContent([string[]]$Section) {
  $inComment = $false
  foreach ($l in @($Section | Select-Object -Skip 1)) {
    if ($inComment) { if ($l.Contains('-->')) { $inComment = $false }; continue }
    if ($l -cmatch '^\s*<!--') { if (-not $l.Contains('-->')) { $inComment = $true }; continue }
    if ($l.Trim() -ne '') { return $true }
  }
  return $false
}
function Get-Placeholders([string[]]$Lines) {
  $out = @()
  for ($i = 0; $i -lt $Lines.Count; $i++) {
    if ($Lines[$i] -cmatch '<[A-Za-z][A-Za-z0-9 -]*>' -and $Lines[$i] -cnotmatch '^\s*<!--') { $out += "line $($i + 1): $($Lines[$i])" }
  }
  return $out
}

# As Get-Placeholders, but fenced blocks and inline code are skipped.
function Get-PlaceholdersOutsideCode([string[]]$Lines) {
  $out = @(); $fence = $false
  for ($i = 0; $i -lt $Lines.Count; $i++) {
    $l = $Lines[$i]
    if ($l -cmatch '^\s*```') { $fence = -not $fence; continue }
    if ($fence) { continue }
    $stripped = $l -replace '`[^`]*`', ''
    if ($stripped -cmatch '<[A-Za-z][A-Za-z0-9 -]*>' -and $stripped -cnotmatch '^\s*<!--') { $out += "line $($i + 1): $l" }
  }
  return $out
}
# UC-n, EC-n and AC-n headings of a feature.md, each once, in order.
function Get-FeatureIds([string[]]$Lines) {
  return @($Lines | ForEach-Object { if ($_ -cmatch '^### ([UEA]C-[0-9]+)') { $Matches[1] } } | Select-Object -Unique)
}
# FT-n notes of a feature.md, each once.
function Get-ForcedIds([string[]]$Lines) {
  return @($Lines | ForEach-Object { if ($_ -cmatch '^- \*\*(FT-[0-9]+):\*\*') { $Matches[1] } } | Select-Object -Unique)
}
# What is wrong with the row of an FT-n in a Forced technical notes review table, empty when its verdict is
# Accepted, or Overridden with a reason.
function Get-ForcedVerdictProblem([string[]]$Review, [string]$Ft) {
  foreach ($l in $Review) {
    if ($l -cnotmatch '^\s*\|') { continue }
    $c = @($l.Split('|') | ForEach-Object { $_.Trim(" `t*``".ToCharArray()) })
    if ($c.Count -lt 2 -or $c[1] -cne $Ft) { continue }
    $v = if ($c.Count -gt 2) { $c[2] } else { '' }
    $r = if ($c.Count -gt 3) { $c[3] } else { '' }
    if ($v -cne 'Accepted' -and $v -cne 'Overridden') { return 'has no Accepted or Overridden verdict' }
    if ($v -ceq 'Overridden' -and ($r -eq '' -or $r -eq '-')) { return 'is Overridden without a reason' }
    return ''
  }
  return 'has no row'
}
# Draft, In review or Approved from the status line, empty when absent.
function Get-ProposalStatus([string[]]$Lines) {
  foreach ($l in $Lines) { if ($l -cmatch '\*\*Status:\*\* *(Draft|In review|Approved)') { return $Matches[1] } }
  return ''
}

# A feature in the standard lane says whether it is released behind a feature flag, and its Analytics
# section, when it has one, says where the follow-up stands. A missing answer is a warning: the
# readiness check asks for it. A definition that says it still waits for analytics is not defined.
function Test-FlagAndAnalytics([string[]]$Lines, [string]$Dir) {
  if (@(Get-Section $Lines '## Feature flag' | Where-Object { $_ -cmatch '\*\*Required:\*\*[ \t]*(Yes|No)' }).Count -gt 0) {
    Add-Pass 'feature.md: Feature flag is answered'
  } else {
    Add-Warning "feature.md: '## Feature flag' does not say whether a flag is required: '- **Required:** Yes' or 'No', with the reason"
  }
  if (@($Lines | Where-Object { $_.TrimEnd() -ceq '## Analytics' }).Count -gt 0) {
    $st = ''
    foreach ($l in @(Get-Section $Lines '## Analytics')) {
      if ($l -cmatch '^.*\*\*Status:\*\*[ \t]*(.*)$') { $st = $Matches[1]; break }
    }
    if ($st.StartsWith('Complete', [System.StringComparison]::Ordinal)) { Add-Pass 'feature.md: Analytics is Complete' }
    elseif ($st.StartsWith('Not needed', [System.StringComparison]::Ordinal)) { Add-Pass 'feature.md: Analytics is Not needed' }
    elseif ($st.StartsWith('In parallel', [System.StringComparison]::Ordinal)) { Add-Pass 'feature.md: Analytics is In parallel' }
    elseif ($st.StartsWith('Requested', [System.StringComparison]::Ordinal)) {
      Add-Fail 'feature.md: Analytics is Requested: the definition waits for the Analytics team. Keep status: draft until it is Complete, or mark it Not needed or In parallel with who decided and why'
    } else {
      Add-Fail "feature.md: '## Analytics' needs a status line: Requested, Complete, Not needed or In parallel"
    }
  } elseif ((Get-ConfigValue (Join-Path $Dir 'espec/config.yaml') 'analytics' 'follow_up') -ceq 'enabled') {
    Add-Warning "feature.md: analytics.follow_up is enabled and there is no '## Analytics' section"
  }
}

function Test-Feature([string]$Change, [string]$Dir) {
  $f = Join-Path $Change 'feature.md'
  if (-not (Test-Path -LiteralPath $f)) { Add-Fail 'feature.md missing'; return }
  $lines = @(Get-Lines $f)
  $full = $false
  Assert-Check ($lines[0].TrimEnd() -ceq $Marker) "feature.md: starts with the marker $Marker"
  # A bug carries steps to reproduce instead of use cases and edge cases.
  if ((Get-YamlValue (Join-Path $Change '.espec.yaml') 'kind') -ceq 'bug') {
    $headings = @('## Why', '## What', '## Steps to reproduce', '## Out of scope', '## Acceptance criteria'); $prefixes = @('AC')
  } elseif (Test-ShortForms $Change) {
    # The small and the urgent lane take the short definition: no use cases, no edge cases.
    $headings = @('## Why', '## What', '## Out of scope', '## Acceptance criteria'); $prefixes = @('AC')
  } else {
    $headings = @('## Why', '## What', '## Use cases', '## Edge cases', '## Out of scope', '## Acceptance criteria'); $prefixes = @('UC', 'EC', 'AC')
    $full = $true
  }
  foreach ($h in $headings) {
    if (@($lines | Where-Object { $_.TrimEnd() -ceq $h }).Count -gt 0) {
      Assert-Check (Test-SectionContent @(Get-Section $lines $h)) "feature.md: '$h' present and not empty"
    } else {
      Add-Fail "feature.md: '$h' missing"
    }
  }
  foreach ($p in $prefixes) {
    Assert-Check (@($lines | Where-Object { $_ -cmatch ('^### ' + $p + '-[0-9]') }).Count -gt 0) "feature.md: at least one ### $p-n"
  }
  $ac = @(Get-Section $lines '## Acceptance criteria') -join "`n"
  $ids = @($lines | ForEach-Object { if ($_ -cmatch '^### ([UE]C-[0-9]+)') { $Matches[1] } } | Sort-Object -Unique)
  foreach ($id in $ids) {
    if ($ac -cnotmatch ('(^|[^A-Za-z0-9])' + $id + '([^0-9]|$)')) { Add-Warning "feature.md: $id is not referenced in the Acceptance criteria section" }
  }
  if (@($lines | Where-Object { $_ -cmatch '^## Forced technical notes' }).Count -gt 0) {
    $forced = @(Get-Section $lines '## Forced technical notes') -join "`n"
    Assert-Check ($forced.Contains($WarnSign)) 'feature.md: Forced technical notes carry the warning marker'
  }
  if ($full) { Test-FlagAndAnalytics $lines $Dir; Test-Metrics $lines }
  $left = @(Get-Placeholders $lines)
  if ($left.Count -eq 0) { Add-Pass 'feature.md: no template placeholders left' }
  else { foreach ($p in $left) { Add-Fail "feature.md: placeholder: $p" } }
}

function Test-TechProposal([string]$Change) {
  $f = Join-Path $Change 'tech-proposal.md'
  $meta = Join-Path $Change '.espec.yaml'
  $status = ''
  if (Test-Path -LiteralPath $meta) { $status = Get-YamlValue $meta 'status' }
  if (@('defined', 'cancelled') -ccontains $status) { Write-Output "  - tech-proposal.md not checked (status $status)"; return }
  if (-not (Test-Path -LiteralPath $f)) {
    if (@('proposed', 'in-progress', 'implemented', 'archived') -ccontains $status) { Add-Fail "tech-proposal.md: missing (required once status is $status)" }
    else { Write-Output '  - no tech-proposal.md yet (written by the tech proposal)' }
    return
  }
  $lines = @(Get-Lines $f)
  $missing = @()
  if (((Get-YamlValue $meta 'kind') -ceq 'bug') -or (Test-ShortForms $Change)) {
    $headings = @('## Context', '## Approach', '## Traceability', '## Test strategy', '## Questions for Product')
  } else {
    $headings = @('## Context', '## Approach', '## Architecture', '## APIs and contracts', '## Data model and migrations', '## Technology decisions', '## Traceability', '## Non-functional requirements', '## Rollout and migration', '## Test strategy', '## Risks and trade-offs', '## Questions for Product', '## Open engineering questions')
  }
  foreach ($h in $headings) {
    if (@($lines | Where-Object { $_.TrimEnd() -ceq $h }).Count -eq 0) { $missing += $h }
  }
  if ($missing.Count -eq 0) { Add-Pass 'tech-proposal.md: all sections present' }
  else { Add-Fail ('tech-proposal.md: missing section(s): ' + ($missing -join ', ')) }
  $st = Get-ProposalStatus $lines
  if ($st) { Add-Pass "tech-proposal.md: status line is '$st'" }
  else { Add-Fail 'tech-proposal.md: status line must be one of Draft, In review, Approved' }
  if (@('in-progress', 'implemented', 'archived') -ccontains $status) {
    if ($st -ceq 'Approved') { Add-Pass 'tech-proposal.md: Approved before implementation' }
    else { Add-Fail "tech-proposal.md: status line must be Approved once .espec.yaml status is $status" }
  }
  $feature = Join-Path $Change 'feature.md'
  if (Test-Path -LiteralPath $feature) {
    $flines = @(Get-Lines $feature)
    $trace = @(Get-Section $lines '## Traceability') -join "`n"
    $ids = @(Get-FeatureIds $flines); $before = $script:Fails
    foreach ($id in $ids) {
      if ($trace -cnotmatch ('(^|[^A-Za-z0-9])' + $id + '([^0-9]|$)')) { Add-Fail "tech-proposal.md: $id from feature.md is not in the Traceability table" }
    }
    if ($ids.Count -gt 0 -and $script:Fails -eq $before) { Add-Pass 'tech-proposal.md: every UC, EC and AC is in the Traceability table' }
    $review = @(Get-Section $lines '## Forced technical notes review')
    $fts = @(Get-ForcedIds $flines); $before = $script:Fails
    foreach ($ft in $fts) {
      $problem = Get-ForcedVerdictProblem $review $ft
      if ($problem) { Add-Fail "tech-proposal.md: $ft $problem in Forced technical notes review" }
    }
    if ($fts.Count -gt 0 -and $script:Fails -eq $before) { Add-Pass 'tech-proposal.md: every FT-n is Accepted, or Overridden with a reason, in the review' }
  }
  $left = @(Get-PlaceholdersOutsideCode $lines)
  if ($left.Count -eq 0) { Add-Pass 'tech-proposal.md: no template placeholders left' }
  else { foreach ($p in $left) { Add-Fail "tech-proposal.md: placeholder: $p" } }
}

# Structural checks shared by delta specs (Mode delta) and main specs (Mode main).
function Test-Spec([string]$File, [string]$Mode, [string]$Label) {
  $lines = @(Get-Lines $File)
  $allowed = @('## Purpose', '## ADDED Requirements', '## MODIFIED Requirements', '## REMOVED Requirements', '## RENAMED Requirements')
  $problems = @(); $blocks = @(); $seen = @{}; $sec = ''; $cur = $null; $purpose = $false; $reqs = $false
  for ($i = 0; $i -lt $lines.Count; $i++) {
    $l = $lines[$i]
    if ($l -cmatch '<[A-Za-z][A-Za-z0-9 -]*>' -and $l -cnotmatch '^\s*<!--') { $problems += "template placeholder left on line $($i + 1): $l" }
    if ($Mode -eq 'main' -and $l.Contains('<!-- espec:base ')) { $problems += "delta base stamp left in a main spec on line $($i + 1) (archive drops it)" }
    if ($l -cmatch '^## ') {
      $sec = $l.TrimEnd(); $cur = $null
      if ($Mode -eq 'delta') { if ($allowed -cnotcontains $sec) { $problems += "heading not allowed in a delta spec: $sec" } }
      elseif ($sec -ceq '## Purpose') { $purpose = $true }
      elseif ($sec -ceq '## Requirements') { $reqs = $true }
      else { $problems += "heading not allowed in a main spec: $sec" }
    } elseif ($l -cmatch '^### Requirement:(.*)$') {
      $name = $Matches[1].Trim()
      if ($seen.ContainsKey($name)) { $problems += "duplicate requirement name: $name" }
      $seen[$name] = $true
      $cur = [pscustomobject]@{ Name = $name; Section = $sec; Scenarios = 0; Reason = $false }
      $blocks += $cur
    } elseif ($l -cmatch '^### Scenario:' -or $l -cmatch '^##### Scenario:') {
      $problems += "scenarios need exactly four #: $l"
    } elseif ($l -cmatch '^### ') {
      $cur = $null
    } elseif ($l -cmatch '^#### Scenario:') {
      if ($null -ne $cur) { $cur.Scenarios++ }
    } elseif ($l.Contains('**Reason:**')) {
      if ($null -ne $cur) { $cur.Reason = $true }
    }
  }
  foreach ($b in $blocks) {
    $needScenario = ($Mode -eq 'main') -or ($b.Section -ceq '## ADDED Requirements') -or ($b.Section -ceq '## MODIFIED Requirements')
    if ($needScenario -and $b.Scenarios -eq 0) { $problems += "requirement has no #### Scenario: $($b.Name)" }
    if ($b.Section -ceq '## REMOVED Requirements' -and -not $b.Reason) { $problems += "REMOVED requirement has no **Reason:**: $($b.Name)" }
  }
  if ($Mode -eq 'main' -and -not $purpose) { $problems += 'missing ## Purpose' }
  if ($Mode -eq 'main' -and -not $reqs) { $problems += 'missing ## Requirements' }
  if ($problems.Count -eq 0) { Add-Pass "${Label}: structure ok" } else { foreach ($p in $problems) { Add-Fail "${Label}: $p" } }
}

function Test-Tasks([string]$Change) {
  $f = Join-Path $Change 'tasks.md'
  if (-not (Test-Path -LiteralPath $f)) { Write-Output '  - tasks.md not present yet (skipped)'; return }
  $lines = @(Get-Lines $f)
  $re = '^\s*- \[[ xX]\] [A-Za-z0-9]+\.[0-9]+(\s|$)'
  Assert-Check (@($lines | Where-Object { $_ -cmatch $re }).Count -gt 0) 'tasks.md: at least one task'
  $badLines = @()
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -cmatch '^\s*- \[' -and $lines[$i] -cnotmatch $re) { $badLines += "line $($i + 1): $($lines[$i])" }
  }
  if ($badLines.Count -eq 0) { Add-Pass 'tasks.md: every checkbox is well formed' }
  else { foreach ($b in $badLines) { Add-Fail "tasks.md: use '- [ ] 1.2 ...' or '- [x] 1.2 ...': $b" } }
}

function Test-Meta([string]$Change) {
  $f = Join-Path $Change '.espec.yaml'
  if (-not (Test-Path -LiteralPath $f)) { Add-Fail '.espec.yaml missing'; return }
  $status = Get-YamlValue $f 'status'
  if (@('draft', 'defined', 'proposed', 'in-progress', 'implemented', 'archived', 'cancelled') -ccontains $status) { Add-Pass ".espec.yaml: status is '$status'" }
  else { Add-Fail ".espec.yaml: status '$status' must be one of draft, defined, proposed, in-progress, implemented, archived, cancelled" }
  $kind = Get-YamlValue $f 'kind'
  if (@('', 'feature', 'bug') -cnotcontains $kind) { Add-Fail ".espec.yaml: kind '$kind' must be feature or bug" }
  Test-Lane $Change
  Test-Depends $Change
}

# depends_on: [a, b] names the changes this one builds on. Each must exist, active or archived.
function Test-Depends([string]$Change) {
  $raw = Get-YamlValue (Join-Path $Change '.espec.yaml') 'depends_on'
  if (-not $raw) { return }
  $changes = Split-Path -Parent $Change
  $self = Split-Path -Leaf $Change
  $archive = Join-Path $changes 'archive'
  foreach ($part in $raw.Trim().TrimStart('[').TrimEnd(']').Split(',')) {
    $name = $part.Trim().Trim('"', "'")
    if (-not $name) { continue }
    if ($name -ceq $self) { Add-Fail '.espec.yaml: depends_on names the change itself'; continue }
    $found = Test-Path -LiteralPath (Join-Path $changes $name) -PathType Container
    if (-not $found -and (Test-Path -LiteralPath $archive -PathType Container)) {
      $pattern = '^[0-9]{4}-[0-9]{2}-[0-9]{2}-' + [regex]::Escape($name) + '$'
      $found = @(Get-ChildItem -LiteralPath $archive -Directory | Where-Object { $_.Name -cmatch $pattern }).Count -gt 0
    }
    if ($found) { Add-Pass ".espec.yaml: depends on $name" }
    else { Add-Fail ".espec.yaml: depends_on names '$name', which is neither an active nor an archived change" }
  }
}

# standard, small or urgent. A change without the line is in the standard lane.
function Get-ChangeLane([string]$Change) {
  $l = Get-YamlValue (Join-Path $Change '.espec.yaml') 'lane'
  if ($l) { return $l }
  return 'standard'
}
# True in the small and the urgent lane, whose definition and proposal are short.
function Test-ShortForms([string]$Change) { return (@('small', 'urgent') -ccontains (Get-ChangeLane $Change)) }

# The urgent lane fixes first and writes the paper after: .espec.yaml names who declared it and the
# date the paper is due, and the change fails once that date has passed.
function Test-Lane([string]$Change) {
  $f = Join-Path $Change '.espec.yaml'
  $lane = Get-ChangeLane $Change
  if ($lane -ceq 'standard') { return }
  if ($lane -ceq 'small') { Add-Pass '.espec.yaml: small lane'; return }
  if ($lane -cne 'urgent') { Add-Fail ".espec.yaml: lane '$lane' must be standard, small or urgent"; return }
  $who = Get-YamlValue $f 'declared_by'
  $due = Get-YamlValue $f 'catch_up_by'
  if (-not $who -or $who.StartsWith('<')) { Add-Fail '.espec.yaml: urgent lane needs declared_by, the person who declared the emergency' }
  $today = (Get-Date).ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
  if ($due -cnotmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') {
    Add-Fail '.espec.yaml: urgent lane needs catch_up_by, the date the paper is due, as YYYY-MM-DD'
  } elseif ([string]::CompareOrdinal($today, $due) -gt 0) {
    # The debt is open until the archive: once the record exists, what is late is closing it.
    if (Test-Path -LiteralPath (Join-Path $Change 'tech-proposal.md')) {
      Add-Fail ".espec.yaml: urgent lane: the paper was due on $due. The record is written: get it approved and close it with /espec-archive $(Split-Path -Leaf $Change), or move catch_up_by in a reviewed pull request"
    } else {
      Add-Fail ".espec.yaml: urgent lane: the paper was due on $due. Write it with /espec-tech-proposal $(Split-Path -Leaf $Change), or move catch_up_by in a reviewed pull request"
    }
  } else {
    Add-Pass ".espec.yaml: urgent lane, paper due by $due"
  }
}

function Test-PullRequest([string]$Change) {
  $f = Join-Path $Change 'pull-request.md'
  $meta = Join-Path $Change '.espec.yaml'
  $status = ''
  if (Test-Path -LiteralPath $meta) { $status = Get-YamlValue $meta 'status' }
  if (Test-Path -LiteralPath $f) {
    $text = Get-Content -LiteralPath $f -Raw
    $missing = @()
    foreach ($h in @('## Summary', '## Proposal versus implementation', '## Behaviour delivered', '## Deviations and deferred work', '## How to review', '## Verification', '## Security validation', '## Rollout', '## Release note')) {
      if ($text -notmatch ('(?m)^' + [regex]::Escape($h))) { $missing += $h }
    }
    if ($missing.Count -eq 0) { Add-Pass 'pull-request.md: all sections present' }
    else { Add-Fail ('pull-request.md: missing section(s): ' + ($missing -join ', ')) }
  } elseif (@('implemented', 'archived') -ccontains $status) {
    if ((Get-ChangeLane $Change) -ceq 'urgent') {
      Write-Output "  - no pull-request.md (urgent lane: the proposal's Context names the merged fix)"
    } else {
      Add-Fail "pull-request.md: missing (required once status is $status)"
    }
  } else {
    Write-Output '  - no pull-request.md yet (written at the end of implementation)'
  }
}

# ---------------------------------------------------------------- spec hub conventions
# With repos: in config.yaml, task groups and the tech proposal name the repositories a change touches,
# as "Spec hub" in espec/AGENTS.md says. A repository is named by its label, or by its name when it has
# no label. HubIds holds those identifiers in the order of repos:, and HubLabelled maps the name of each
# repository that has a label to that label; Invoke-Validate sets both.
$script:HubIds = @()
$script:HubLabelled = New-Object 'System.Collections.Generic.Dictionary[string,string]'

# Items as one phrase, "a, b and c".
function Join-And([string[]]$Items) {
  if ($Items.Count -le 1) { return ($Items -join '') }
  return (($Items[0..($Items.Count - 2)] -join ', ') + ' and ' + $Items[-1])
}

# Names the repositories of the spec hub, and fails an identifier that two of them share or that is not
# a short word: the task groups and the tech proposal name the repositories by it.
function Test-HubConfig {
  Write-Output "Spec hub: $($script:HubIds -join ', ') (repos: in espec/config.yaml)"
  foreach ($id in @($script:HubIds | Group-Object -CaseSensitive | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name } | Sort-Object)) {
    Add-Fail "config.yaml: two repositories under repos: are named '$id': give each its own label"
  }
  foreach ($id in @($script:HubIds | Where-Object { $_ -cnotmatch '^[A-Za-z0-9._-]+$' })) {
    Add-Fail "config.yaml: '$id' under repos: must be letters, digits, dots, dashes or underscores"
  }
}

# What is wrong with $Id as the name of a repository under repos:, empty when nothing.
function Get-HubNameProblem([string]$Id) {
  if ($script:HubIds -ccontains $Id) { return '' }
  if ($script:HubLabelled.ContainsKey($Id)) { return "names $Id by its name: use its label, $($script:HubLabelled[$Id])" }
  return "names '$Id', which is not a repository under repos: in config.yaml ($($script:HubIds -join ', '))"
}

# Every task group but QA verification and Security starts with [<repository>], and Context, Approach,
# Architecture (full form) and Test strategy of the tech proposal each have a ### Repo: sub-section for
# every repository the change touches. Groups out of the order of repos:, whose repositories others
# consume come first, are a warning.
function Test-Hub([string]$Change) {
  $ids = $script:HubIds
  $touched = New-Object System.Collections.Generic.List[string]
  $tasks = Join-Path $Change 'tasks.md'
  if (Test-Path -LiteralPath $tasks -PathType Leaf) {
    $before = $script:Fails; $last = 0; $lastId = ''
    foreach ($l in @(Get-Lines $tasks)) {
      if ($l -cnotmatch '^## ') { continue }
      $g = ($l -replace '^## ', '').TrimEnd(); $t = $g -replace '^[0-9]+\.[ \t]*', ''
      if ($t -cmatch '^(QA verification|Security)') { continue }
      $e = $t.IndexOf(']')
      if (-not ($t.StartsWith('[') -and $e -gt 1)) { Add-Fail "tasks.md: group '$g' does not start with the [<repository>] it changes ($($ids -join ', '))"; continue }
      $id = $t.Substring(1, $e - 1)
      $problem = Get-HubNameProblem $id
      if ($problem) { Add-Fail "tasks.md: group '$g' $problem"; continue }
      if (-not $touched.Contains($id)) { $touched.Add($id) }
      $pos = [array]::IndexOf($ids, $id) + 1
      if ($pos -lt $last) { Add-Warning "tasks.md: group '$g' comes after a group for ${lastId}: order the groups as repos: in config.yaml lists the repositories, those others consume first" }
      else { $last = $pos; $lastId = $id }
    }
    if ($script:Fails -eq $before) { Add-Pass 'tasks.md: every task group starts with the [<repository>] it changes' }
  }
  $proposal = Join-Path $Change 'tech-proposal.md'
  if (-not (Test-Path -LiteralPath $proposal -PathType Leaf)) { return }
  $lines = @(Get-Lines $proposal)
  $before = $script:Fails; $named = New-Object System.Collections.Generic.List[string]
  foreach ($l in $lines) {
    if ($l -cmatch '^### Repo:[ \t]*([^ \t]*)' -and $Matches[1] -and -not $named.Contains($Matches[1])) { $named.Add($Matches[1]) }
  }
  foreach ($id in $named) {
    $problem = Get-HubNameProblem $id
    if ($problem) { Add-Fail "tech-proposal.md: '### Repo: $id' $problem" }
    elseif (-not $touched.Contains($id)) { $touched.Add($id) }
  }
  if (((Get-YamlValue (Join-Path $Change '.espec.yaml') 'kind') -ceq 'bug') -or (Test-ShortForms $Change)) {
    $headings = @('## Context', '## Approach', '## Test strategy')
  } else {
    $headings = @('## Context', '## Approach', '## Architecture', '## Test strategy')
  }
  $sections = Join-And @($headings | ForEach-Object { $_.Substring(3) })
  if ($touched.Count -eq 0) {
    Add-Fail "tech-proposal.md: no '### Repo: <repository>' sub-section: in a spec hub, $sections have one for each repository the change touches"
    return
  }
  foreach ($h in $headings) {
    if (@($lines | Where-Object { $_.TrimEnd() -ceq $h }).Count -eq 0) { continue }
    $present = @(Get-Section $lines $h | ForEach-Object { if ($_ -cmatch '^### Repo:[ \t]*([^ \t]*)') { $Matches[1] } })
    $missing = @($touched | Where-Object { $present -cnotcontains $_ })
    if ($missing.Count -gt 0) { Add-Fail "tech-proposal.md: '$h' has no '### Repo:' sub-section for: $($missing -join ' ')" }
  }
  if ($script:Fails -eq $before) { Add-Pass "tech-proposal.md: a '### Repo:' sub-section for each repository in $sections" }
}

# ---------------------------------------------------------------- delta bases
# A MODIFIED or REMOVED requirement copies the main spec as it was when the tech proposal was written.
# The delta records that version as a stamp under the heading, <!-- espec:base <hash> -->, so that a
# second change archived first, which edits the same requirement, is caught before its edit is lost.
# The block and hash rules match bin/espec exactly, so both CLIs read the same stamps.

$StampPattern = '^[ \t]*<!-- espec:base ([0-9a-f]+) -->$'

# The requirement block, heading included, normalised: no trailing blanks, no stamp lines, no trailing
# empty lines, joined with newlines. Empty when the requirement is absent.
function Get-ReqBlock([string]$File, [string]$Name) {
  if (-not (Test-Path -LiteralPath $File)) { return '' }
  $buf = New-Object System.Collections.Generic.List[string]; $on = $false
  foreach ($raw in @(Get-Lines $File)) {
    $l = $raw.TrimEnd(' ', "`t")
    if ($l -cmatch '^(# |## |### )' -and $on) { break }
    if ($l -cmatch '^### Requirement:(.*)$' -and $Matches[1].Trim(' ', "`t") -ceq $Name) { $on = $true }
    if ($on -and $l -cnotmatch $StampPattern) { $buf.Add($l) }
  }
  while ($buf.Count -gt 0 -and $buf[$buf.Count - 1] -eq '') { $buf.RemoveAt($buf.Count - 1) }
  return ($buf.ToArray() -join "`n")
}

# The first 12 hex characters of the SHA-256 of the block plus a final newline.
function Get-BlockHash([string]$Block) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $bytes = $sha.ComputeHash((New-Object System.Text.UTF8Encoding $false).GetBytes($Block + "`n"))
  return (-join ($bytes | ForEach-Object { $_.ToString('x2') })).Substring(0, 12)
}

# One entry per ADDED, MODIFIED or REMOVED requirement of a delta (Section, Name, Stamp), and one per
# rename (Section RENAMED, Name is FROM, Stamp is TO).
function Get-DeltaEntries([string]$File) {
  $out = @(); $sec = ''; $cur = ''; $stamp = ''; $from = ''
  foreach ($raw in @(Get-Lines $File)) {
    $l = $raw.TrimEnd(' ', "`t")
    if ($l -cmatch '^(## |### )') {
      if ($cur -and @('ADDED', 'MODIFIED', 'REMOVED') -ccontains $sec) { $out += [pscustomobject]@{ Section = $sec; Name = $cur; Stamp = $stamp } }
      $cur = ''
      if ($l -cmatch '^## (.*)$') { $sec = $Matches[1] -creplace ' Requirements$', '' }
      elseif ($l -cmatch '^### Requirement:(.*)$') { $cur = $Matches[1].Trim(' ', "`t"); $stamp = '' }
      continue
    }
    if ($cur -and $l -cmatch $StampPattern) { $stamp = $Matches[1] }
    if ($sec -ceq 'RENAMED' -and $l -cmatch '^- FROM:[ \t]*`?### Requirement:[ \t]*(.*?)[ \t]*`?$') { $from = $Matches[1] }
    elseif ($sec -ceq 'RENAMED' -and $l -cmatch '^- TO:[ \t]*`?### Requirement:[ \t]*(.*?)[ \t]*`?$') {
      if ($from) { $out += [pscustomobject]@{ Section = 'RENAMED'; Name = $from; Stamp = $Matches[1] } }
      $from = ''
    }
  }
  if ($cur -and @('ADDED', 'MODIFIED', 'REMOVED') -ccontains $sec) { $out += [pscustomobject]@{ Section = $sec; Name = $cur; Stamp = $stamp } }
  return $out
}

# The main spec requirement a MODIFIED or REMOVED entry applies to: the name itself, or the FROM of a
# rename to it that the main spec still holds. Empty when neither.
function Get-BaseTarget([string]$Main, [string]$Name, [object[]]$Entries) {
  if (Get-ReqBlock $Main $Name) { return $Name }
  foreach ($e in $Entries) {
    if ($e.Section -ceq 'RENAMED' -and $e.Stamp -ceq $Name -and (Get-ReqBlock $Main $e.Name)) { return $e.Name }
  }
  return ''
}

# The capability path of a delta spec file: <change>/specs/billing/tax/spec.md gives billing/tax.
# Taken from the file's own path, so short and long forms of the same folder cannot disagree.
function Get-Capability([string]$Change, [string]$Spec) {
  $marker = '/' + (Split-Path -Leaf $Change) + '/specs/'
  $path = $Spec.Replace('\', '/')
  $i = $path.LastIndexOf($marker, [System.StringComparison]::OrdinalIgnoreCase)
  return ($path.Substring($i + $marker.Length) -replace '/?spec\.md$', '')
}

# The delta still applies to the main spec as it is today.
function Test-DeltaBase([string]$Change, [string]$Spec, [string]$Dir, [string]$Label) {
  $cap = Get-Capability $Change $Spec
  $main = Join-Path $Dir "espec/specs/$cap/spec.md"
  $entries = @(Get-DeltaEntries $Spec)
  if ($entries.Count -eq 0) { return }
  $changeName = Split-Path -Leaf $Change
  $before = $script:Fails
  foreach ($e in $entries) {
    $name = $e.Name
    if (-not (Test-Path -LiteralPath $main) -and $e.Section -cne 'ADDED') {
      Add-Fail "${Label}: $($e.Section) '$name' but espec/specs/$cap/spec.md does not exist (conflict)"; continue
    }
    switch -CaseSensitive ($e.Section) {
      'RENAMED' {
        if (-not (Get-ReqBlock $main $name) -and -not (Get-ReqBlock $main $e.Stamp)) { Add-Fail "${Label}: RENAMED FROM '$name' is not in the main spec (conflict)" }
      }
      'ADDED' {
        $mblock = Get-ReqBlock $main $name
        if ($mblock -and $mblock -cne (Get-ReqBlock $Spec $name)) { Add-Fail "${Label}: ADDED '$name' already exists in the main spec with different content (conflict)" }
      }
      default {
        $target = Get-BaseTarget $main $name $entries
        if (-not $target) {
          if ($e.Section -ceq 'REMOVED') { Add-Fail "${Label}: REMOVED '$name' is not in the main spec (conflict, or already removed)" }
          else { Add-Fail "${Label}: MODIFIED '$name' is not in the main spec (conflict)" }
          continue
        }
        $mblock = Get-ReqBlock $main $target
        # Already applied: the main spec holds exactly the delta's text.
        if ($e.Section -ceq 'MODIFIED' -and $target -ceq $name -and $mblock -ceq (Get-ReqBlock $Spec $name)) { continue }
        $h = Get-BlockHash $mblock
        if (-not $e.Stamp) { Add-Fail "${Label}: $($e.Section) '$name' has no base stamp. Run: espec/bin/espec.ps1 stamp $changeName" }
        elseif ($e.Stamp -cne $h) { Add-Fail "${Label}: $($e.Section) '$name' changed in the main spec since the delta was written (base $($e.Stamp), now $h). Merge the new text into the delta, then run: espec/bin/espec.ps1 stamp $changeName --rebase" }
      }
    }
  }
  if ($script:Fails -eq $before) { Add-Pass "${Label}: applies to the main spec as it is today" }
}

function Invoke-Stamp([string[]]$Arguments) {
  $name = ''; $dir = '.'; $rebase = [bool]$Rebase; $refused = $false
  foreach ($a in $Arguments) {
    if ($a -eq '--rebase') { $rebase = $true }
    elseif ($a -like '-*') { Fail "unknown option: $a" }
    elseif (-not $name) { $name = $a }
    else { $dir = $a }
  }
  if (-not $name) { Fail 'usage: espec.ps1 stamp <change-name> [--rebase] [dir]' }
  Require-Project $dir
  $change = Join-Path $dir "espec/changes/$name"
  if (-not (Test-Path -LiteralPath $change -PathType Container)) { Fail "change not found: $change" }
  $base = (Resolve-Path -LiteralPath $change).Path
  $specDir = Join-Path $change 'specs'
  $specs = @()
  if (Test-Path -LiteralPath $specDir) { $specs = @(Get-ChildItem -LiteralPath $specDir -Recurse -File -Filter 'spec.md' | Sort-Object FullName) }
  foreach ($s in $specs) {
    $label = Get-RelativePath $base $s.FullName
    $cap = Get-Capability $change $s.FullName
    $main = Join-Path $dir "espec/specs/$cap/spec.md"
    $entries = @(Get-DeltaEntries $s.FullName)
    $map = @{}
    foreach ($e in $entries) {
      if (@('MODIFIED', 'REMOVED') -cnotcontains $e.Section) { continue }
      $n = $e.Name
      $target = Get-BaseTarget $main $n $entries
      if (-not $target) { Write-Output "  $Cross ${label}: $($e.Section) '$n' is not in espec/specs/$cap/spec.md"; $refused = $true; continue }
      $h = Get-BlockHash (Get-ReqBlock $main $target)
      if ($e.Stamp -ceq $h) { Write-Output "  unchanged  ${label}: $n" }
      elseif (-not $e.Stamp) { Write-Output "  stamped    ${label}: $n ($h)" }
      elseif ($rebase) { Write-Output "  rebased    ${label}: $n ($($e.Stamp) -> $h)" }
      else {
        Write-Output "  $Cross ${label}: '$n' changed in the main spec since it was stamped ($($e.Stamp), now $h)."
        Write-Output "    Merge the new text into the delta, then run: espec/bin/espec.ps1 stamp $name --rebase"
        $refused = $true; continue
      }
      $map[$n] = $h
    }
    if ($map.Count -eq 0) { continue }
    # Write each stamp right under its heading and drop any older stamp in the same block.
    $out = New-Object System.Collections.Generic.List[string]; $sec = ''; $inBlock = $false
    foreach ($line in @(Get-Lines $s.FullName)) {
      $t = $line.TrimEnd(' ', "`t")
      if ($t -cmatch '^## (.*)$') { $sec = $Matches[1] -creplace ' Requirements$', ''; $inBlock = $false }
      if ($t -cmatch '^### ') { $inBlock = $false }
      if ($inBlock -and $t -cmatch $StampPattern) { continue }
      $out.Add($line)
      if ($t -cmatch '^### Requirement:(.*)$' -and @('MODIFIED', 'REMOVED') -ccontains $sec) {
        $n = $Matches[1].Trim(' ', "`t")
        if ($map.ContainsKey($n)) { $out.Add("<!-- espec:base $($map[$n]) -->"); $inBlock = $true }
      }
    }
    [System.IO.File]::WriteAllText($s.FullName, ($out.ToArray() -join "`n"))
  }
  if ($refused) { exit 1 }
}

function Test-Change([string]$Change, [string]$Dir) {
  Write-Output "Change: $(Split-Path -Leaf $Change)"
  Test-Meta $Change
  if ((Get-YamlValue (Join-Path $Change '.espec.yaml') 'status') -ceq 'draft') {
    Write-Output '  - draft: the definition is still being written, nothing else is checked until status is defined'
    return
  }
  if ((Get-ChangeLane $Change) -ceq 'urgent' -and -not (Test-Path -LiteralPath (Join-Path $Change 'feature.md'))) {
    Write-Output '  - urgent lane: the paper is not written yet, nothing else to check'
    return
  }
  Test-PullRequest $Change
  Test-Feature $Change $Dir
  Test-TechProposal $Change
  $base = (Resolve-Path -LiteralPath $Change).Path
  $specDir = Join-Path $Change 'specs'
  $specs = @()
  if (Test-Path -LiteralPath $specDir) { $specs = @(Get-ChildItem -LiteralPath $specDir -Recurse -File -Filter 'spec.md' | Sort-Object FullName) }
  if ($specs.Count -eq 0 -and (Get-YamlValue (Join-Path $Change '.espec.yaml') 'skip_specs') -ne 'true') {
    Write-Output '  - no delta specs yet (expected after the tech proposal)'
  }
  foreach ($s in $specs) { Test-Spec $s.FullName 'delta' (Get-RelativePath $base $s.FullName) }
  if ((Get-YamlValue (Join-Path $Change '.espec.yaml') 'status') -cne 'cancelled') {
    foreach ($s in $specs) { Test-DeltaBase $Change $s.FullName $Dir (Get-RelativePath $base $s.FullName) }
  }
  Test-Tasks $Change
  # The hub conventions start with the tech proposal; until then tasks.md is the template's.
  if ($script:HubIds.Count -gt 0 -and @('proposed', 'in-progress', 'implemented', 'archived') -ccontains (Get-YamlValue (Join-Path $Change '.espec.yaml') 'status')) {
    Test-Hub $Change
  }
}

function Test-MainSpecs([string]$Dir) {
  $root = Join-Path $Dir 'espec/specs'
  $specs = @()
  if (Test-Path -LiteralPath $root) {
    $base = (Resolve-Path -LiteralPath $root).Path
    $specs = @(Get-ChildItem -LiteralPath $base -Recurse -File -Filter 'spec.md' |
      Where-Object { (Get-RelativePath $base $_.FullName).Split('/').Count -ge 2 } |
      Sort-Object FullName)
  }
  if ($specs.Count -eq 0) { Write-Output 'Main specs: none yet'; return }
  Write-Output 'Main specs:'
  $projectBase = (Resolve-Path -LiteralPath $Dir).Path
  foreach ($s in $specs) { Test-Spec $s.FullName 'main' (Get-RelativePath $projectBase $s.FullName) }
}

function Invoke-Validate([string[]]$Arguments) {
  $name = ''; $dir = '.'
  if ($Arguments.Count -ge 2) { $name = $Arguments[0]; $dir = $Arguments[1] }
  elseif ($Arguments.Count -eq 1) {
    if (Test-Path -LiteralPath (Join-Path $Arguments[0] 'espec') -PathType Container) { $dir = $Arguments[0] } else { $name = $Arguments[0] }
  }
  Require-Project $dir
  $repos = @(Get-ConfigRepos (Join-Path $dir 'espec/config.yaml'))
  $script:HubIds = @($repos | ForEach-Object { if ($_.Label) { $_.Label } else { $_.Name } } | Where-Object { $_ })
  foreach ($r in $repos) {
    if ($r.Name -and $r.Label -and -not $script:HubLabelled.ContainsKey($r.Name)) { $script:HubLabelled[$r.Name] = $r.Label }
  }
  if ($script:HubIds.Count -gt 0) { Test-HubConfig }
  if ($name) {
    $change = Join-Path $dir "espec/changes/$name"
    if (-not (Test-Path -LiteralPath $change -PathType Container)) { Fail "change not found: $change" }
    Test-Change $change $dir
  } else {
    foreach ($c in @(Get-ChangeDirs $dir)) { Test-Change $c.FullName $dir }
  }
  Test-MainSpecs $dir
  Write-Output ''
  Write-Output "$($script:Checks) checks, $($script:Fails) failures"
  if ($script:Fails -gt 0) { exit 1 }
}

# ---------------------------------------------------------------- success metrics

# The Success metrics section of a feature.md, as AGENTS.md "Measuring success" defines it. Read-Metrics
# returns it as an object; Get-MetricsProblems names what an automation could not read, one problem a
# line; Get-MetricsJson prints it as JSON. Same rules and messages as bin/espec.
$MiddleDot = [string][char]0x00B7
$MetricsCmp = '^(>=|<=|>|<|=)[ \t]*(baseline|[+-]?[0-9.])'
$MetricsDate = '(release([ \t]*[+][ \t]*[0-9]+[ \t]*[dw])?|[0-9]{4}-[0-9]{2}-[0-9]{2})'
$MetricsDateRe = '^' + $MetricsDate + '$'
$MetricsWindowRe = '^' + $MetricsDate + '[ \t]+to[ \t]+' + $MetricsDate + '$'

function Get-TrimmedField([string]$Text) { return $Text.Trim([char[]]@(' ', "`t", '`')) }

function Read-Metrics([string[]]$Lines) {
  $m = [pscustomobject]@{ Objective = ''; Kpi = ''; HasGuardrailsNone = $false; GuardrailsNone = ''; Blocks = @() }
  $otext = ''; $cont = ''; $on = $false; $inComment = $false; $block = $null; $lastKey = ''
  foreach ($l in $Lines) {
    if ($l -cmatch '^## ') { $on = ($l.TrimEnd() -ceq '## Success metrics'); continue }
    if (-not $on) { continue }
    if ($inComment) { if ($l.Contains('-->')) { $inComment = $false }; continue }
    if ($l -cmatch '^[ \t]*<!--') { if (-not $l.Contains('-->')) { $inComment = $true }; continue }
    if ($l -cmatch '^[ \t]*$') { $cont = ''; continue }
    if ($l -cmatch '^### ') {
      $cont = ''; $h = $l.Substring(4).TrimEnd()
      $block = [pscustomobject]@{ Id = $h; Name = ''; Kind = '?'; Fields = [ordered]@{} }
      if ($h -cmatch '^([SG]M-[0-9]+):[ \t]*(.*)$') { $block.Id = $Matches[1]; $block.Name = $Matches[2]; $block.Kind = $h.Substring(0, 2) }
      elseif ($h -ceq 'ROI') { $block.Kind = 'ROI' }
      elseif ($h -ceq 'Experiment') { $block.Kind = 'EX' }
      $m.Blocks += $block
      continue
    }
    if ($null -eq $block -and $l.Contains('**Objective:**')) { $otext = $l; $cont = 'obj'; continue }
    if ($l.StartsWith('**Guardrails:**', [System.StringComparison]::Ordinal)) {
      $m.GuardrailsNone = Get-TrimmedField $l.Substring(15); $m.HasGuardrailsNone = $true; $cont = 'g'; continue
    }
    if ($null -ne $block -and $l -cmatch '^[ \t]*- \*\*([^*]+):\*\*(.*)$') {
      $lastKey = $Matches[1]
      if (-not $block.Fields.Contains($lastKey)) { $block.Fields[$lastKey] = Get-TrimmedField $Matches[2] }
      $cont = 'kv'; continue
    }
    if ($l -cmatch '^[ \t]*- ') { $cont = ''; continue }
    # A wrapped line continues the field above it.
    if ($cont -ceq 'kv') { $block.Fields[$lastKey] = $block.Fields[$lastKey] + ' ' + (Get-TrimmedField $l) }
    elseif ($cont -ceq 'obj') { $otext = $otext + ' ' + (Get-TrimmedField $l) }
    elseif ($cont -ceq 'g') { $m.GuardrailsNone = $m.GuardrailsNone + ' ' + (Get-TrimmedField $l) }
  }
  if ($otext) {
    $t = $otext; $k = $t.IndexOf('**KPI:**', [System.StringComparison]::Ordinal)
    if ($k -ge 0) { $m.Kpi = Get-TrimmedField $t.Substring($k + 8); $t = $t.Substring(0, $k) }
    $t = $t.Substring($t.IndexOf('**Objective:**', [System.StringComparison]::Ordinal) + 14)
    $m.Objective = Get-TrimmedField ($t -replace ('[ \t]*' + $MiddleDot + '[ \t]*$'), '')
  }
  return $m
}

function Get-MetricsField($Block, [string]$Key) { if ($Block.Fields.Contains($Key)) { return [string]$Block.Fields[$Key] }; return '' }
function Get-MissingFields($Block, [string[]]$Keys, [string]$Label) {
  return @($Keys | Where-Object { -not (Get-MetricsField $Block $_) } | ForEach-Object { "${Label}: no **$($_):** line" })
}
# Yes or No from the Feature flag section, empty when it does not say.
function Get-FlagRequired([string[]]$Lines) {
  foreach ($l in @(Get-Section $Lines '## Feature flag')) { if ($l -cmatch '\*\*Required:\*\*[ \t]*(Yes|No)') { return $Matches[1] } }
  return ''
}
function Test-HasMetricIds([string[]]$Lines) { return (@(Get-Section $Lines '## Success metrics' | Where-Object { $_ -cmatch '^### SM-[0-9]' }).Count -gt 0) }

function Get-MetricsProblems($M, [string]$Flag) {
  $p = @()
  $roi = @($M.Blocks | Where-Object { $_.Kind -ceq 'ROI' } | Select-Object -Last 1)
  $ex = @($M.Blocks | Where-Object { $_.Kind -ceq 'EX' } | Select-Object -Last 1)
  $sms = @($M.Blocks | Where-Object { $_.Kind -ceq 'SM' })
  $gms = @($M.Blocks | Where-Object { $_.Kind -ceq 'GM' })
  if (-not $M.Objective) { $p += 'no **Objective:** line' }
  if (-not $M.Kpi) { $p += 'no **KPI:** on the Objective line' }
  if ($roi.Count -eq 0) { $p += 'no ### ROI' } else { $p += @(Get-MissingFields $roi[0] @('Value', 'Cost', 'Payback') 'ROI') }
  $seen = @{}; $prim = 0
  foreach ($b in $M.Blocks) {
    if (@('SM', 'GM') -ccontains $b.Kind) {
      if ($seen.ContainsKey($b.Id)) { $p += "$($b.Id): appears twice" } else { $seen[$b.Id] = $true }
    }
    if ($b.Kind -ceq 'SM') {
      $p += @(Get-MissingFields $b @('Role', 'Measure', 'Source', 'Baseline', 'Target', 'Read on', 'Owner') $b.Id)
      $r = Get-MetricsField $b 'Role'
      if ($r -ceq 'Primary') { $prim++ } elseif ($r -and $r -cne 'Secondary') { $p += "$($b.Id): Role is Primary or Secondary, not '$r'" }
      $t = Get-MetricsField $b 'Target'; if ($t -and $t -cnotmatch $MetricsCmp) { $p += "$($b.Id): Target '$t' is not a comparison such as >= 60%" }
      $t = Get-MetricsField $b 'Read on'; if ($t -and $t -cnotmatch $MetricsDateRe) { $p += "$($b.Id): Read on '$t' is not a date such as release + 60d or 2027-03-31" }
    } elseif ($b.Kind -ceq 'GM') {
      $p += @(Get-MissingFields $b @('Measure', 'Source', 'Baseline', 'Must stay', 'Watched', 'If breached', 'Owner') $b.Id)
      $t = Get-MetricsField $b 'Must stay'; if ($t -and $t -cnotmatch $MetricsCmp) { $p += "$($b.Id): Must stay '$t' is not a comparison such as <= 1.5s" }
      $t = Get-MetricsField $b 'Watched'; if ($t -and $t -cnotmatch $MetricsWindowRe) { $p += "$($b.Id): Watched '$t' is not a window such as release to release + 30d" }
    }
  }
  if ($sms.Count -eq 0) { $p += 'no ### SM-n: nothing says the feature worked' }
  elseif ($prim -ne 1) { $p += "exactly one SM-n has Role: Primary, found $prim" }
  if ($gms.Count -eq 0 -and -not $M.HasGuardrailsNone) { $p += 'no ### GM-n guardrail, and no **Guardrails:** none line with the reason' }
  if ($ex.Count -eq 0) { $p += 'no ### Experiment'; return $p }
  $dsg = Get-MetricsField $ex[0] 'Design'
  if (-not $dsg) { $p += 'Experiment: no **Design:** line' }
  elseif ($dsg -cmatch '^(A/B test|Staged rollout)') {
    $p += @(Get-MissingFields $ex[0] @('Unit', 'Groups', 'Decides on', 'Runs', 'Ship when') 'Experiment')
    if ($dsg -cmatch '^A/B') { $p += @(Get-MissingFields $ex[0] @('Minimum effect', 'Confidence') 'Experiment') }
    if ($Flag -ceq 'No') { $p += "Experiment: $(if ($dsg -cmatch '^A') { 'an A/B test' } else { 'a staged rollout' }) needs Feature flag Required: Yes" }
    $dn = Get-MetricsField $ex[0] 'Decides on'
    if ($dn) {
      if ($dn -cmatch 'SM-[0-9]+') {
        $x = $Matches[0]
        if (@($sms | Where-Object { $_.Id -ceq $x }).Count -eq 0) { $p += "Experiment: Decides on $x, which is not an SM-n of this section" }
      } else { $p += 'Experiment: Decides on names no SM-n' }
    }
  } elseif ($dsg -cnotmatch '^(Before and after|None)') { $p += "Experiment: Design is A/B test, Staged rollout, Before and after or None, not '$dsg'" }
  return $p
}

function ConvertTo-JsonText([string]$Text) { return '"' + $Text.Replace('\', '\\').Replace('"', '\"').Replace("`t", ' ') + '"' }
function Get-JsonKey([string]$Key) { return ($Key.ToLowerInvariant() -replace '[^a-z0-9]+', '_').Trim('_') }
function ConvertTo-JsonBlock($Block, [string]$Pre) {
  $parts = @(); if ($Pre) { $parts += $Pre }
  foreach ($k in $Block.Fields.Keys) { $parts += (ConvertTo-JsonText (Get-JsonKey $k)) + ': ' + (ConvertTo-JsonText ([string]$Block.Fields[$k])) }
  return '{' + ($parts -join ', ') + '}'
}
function Get-MetricsJson($M, $Head) {
  $nl = "`n"; $out = '{' + $nl
  foreach ($k in $Head.Keys) { $out += '  ' + (ConvertTo-JsonText $k) + ': ' + (ConvertTo-JsonText ([string]$Head[$k])) + ',' + $nl }
  $out += '  "objective": ' + (ConvertTo-JsonText $M.Objective) + ',' + $nl
  $out += '  "kpi": ' + (ConvertTo-JsonText $M.Kpi) + ',' + $nl
  if ($M.HasGuardrailsNone) { $out += '  "guardrails_none": ' + (ConvertTo-JsonText $M.GuardrailsNone) + ',' + $nl }
  $roi = @($M.Blocks | Where-Object { $_.Kind -ceq 'ROI' } | Select-Object -Last 1)
  $out += '  "roi": ' + $(if ($roi.Count) { ConvertTo-JsonBlock $roi[0] '' } else { 'null' }) + ',' + $nl
  foreach ($pair in @(@('SM', 'metrics'), @('GM', 'guardrails'))) {
    $items = @($M.Blocks | Where-Object { $_.Kind -ceq $pair[0] } | ForEach-Object {
      '    ' + (ConvertTo-JsonBlock $_ ('"id": ' + (ConvertTo-JsonText $_.Id) + ', "name": ' + (ConvertTo-JsonText $_.Name)))
    })
    if ($items.Count) { $out += '  "' + $pair[1] + '": [' + $nl + ($items -join (',' + $nl)) + $nl + '  ],' + $nl }
    else { $out += '  "' + $pair[1] + '": [],' + $nl }
  }
  $ex = @($M.Blocks | Where-Object { $_.Kind -ceq 'EX' } | Select-Object -Last 1)
  $out += '  "experiment": ' + $(if ($ex.Count) { ConvertTo-JsonBlock $ex[0] '' } else { 'null' }) + $nl + '}'
  return $out
}

# A feature in the standard lane says how it will be measured after release, in the format an
# automation reads. Free text, written before that format, is a warning; a broken format is a failure.
function Test-Metrics([string[]]$Lines) {
  if (@($Lines | Where-Object { $_.TrimEnd() -ceq '## Success metrics' }).Count -eq 0) {
    Add-Warning "feature.md: no '## Success metrics': nothing says how anyone will know it worked (AGENTS.md, Measuring success)"
  } elseif (-not (Test-HasMetricIds $Lines)) {
    Add-Warning "feature.md: '## Success metrics' has no '### SM-n' entries: an automation cannot read it after release (AGENTS.md, Measuring success)"
  } else {
    $p = @(Get-MetricsProblems (Read-Metrics $Lines) (Get-FlagRequired $Lines))
    if ($p.Count -eq 0) { Add-Pass 'feature.md: Success metrics can be read by an automation' }
    else { foreach ($x in $p) { Add-Fail "feature.md: Success metrics: $x" } }
  }
}

# The folder of an active or archived change, empty when there is none.
function Find-Change([string]$Dir, [string]$Name) {
  $active = Join-Path $Dir "espec/changes/$Name"
  if ($Name -ne 'archive' -and (Test-Path -LiteralPath $active -PathType Container)) { return $active }
  $archive = Join-Path $Dir 'espec/changes/archive'
  if (Test-Path -LiteralPath (Join-Path $archive $Name) -PathType Container) { return (Join-Path $archive $Name) }
  if (Test-Path -LiteralPath $archive -PathType Container) {
    $hit = @(Get-ChildItem -LiteralPath $archive -Directory | Where-Object { $_.Name.EndsWith('-' + $Name, [System.StringComparison]::Ordinal) } | Sort-Object Name | Select-Object -First 1)
    if ($hit.Count) { return $hit[0].FullName }
  }
  return ''
}

function Invoke-Metrics([string[]]$Arguments) {
  $name = ''; $dir = '.'
  if ($Arguments.Count -ge 2) { $name = $Arguments[0]; $dir = $Arguments[1] } elseif ($Arguments.Count -eq 1) { $name = $Arguments[0] }
  if (-not $name) { Fail 'usage: espec.ps1 metrics <change-name> [dir]' }
  Require-Project $dir
  $c = Find-Change $dir $name
  if (-not $c) { Fail "change not found: $name (looked in espec/changes and espec/changes/archive)" }
  $f = Join-Path $c 'feature.md'; $meta = Join-Path $c '.espec.yaml'
  if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { Fail "$c has no feature.md" }
  $lines = @(Get-Lines $f)
  $head = [ordered]@{ change = (Split-Path -Leaf $c) }
  foreach ($pair in @(@('ticket', 'ticket'), @('title', 'title'), @('status', 'status'), @('released', 'released'),
      @('metrics_review_due', 'metrics_review_due'), @('metrics_reviewed', 'metrics_reviewed'), @('metrics_outcome', 'metrics_outcome'))) {
    $v = Get-YamlValue $meta $pair[0]
    if ($v.Length -ge 2 -and $v.StartsWith('"') -and $v.EndsWith('"')) { $v = $v.Substring(1, $v.Length - 2) }
    $head[$pair[1]] = $v
  }
  $flag = Get-FlagRequired $lines
  $head['feature_flag_required'] = $flag
  $m = Read-Metrics $lines
  Write-Output (Get-MetricsJson $m $head)
  if (-not (Test-HasMetricIds $lines)) { $p = @("'## Success metrics' has no '### SM-n' entries") } else { $p = @(Get-MetricsProblems $m $flag) }
  if ($p.Count -gt 0) {
    foreach ($x in $p) { [Console]::Error.WriteLine("$(Split-Path -Leaf $c): $x") }
    exit 1
  }
}

# ---------------------------------------------------------------- repos (spec hub, related repositories)

# Entries of the top-level $Key list in config.yaml (repos by default), as objects with Name, Url, Branch
# and Label.
function Get-ConfigRepos([string]$File, [string]$Key = 'repos') {
  $result = @()
  if (-not (Test-Path -LiteralPath $File)) { return $result }
  $inside = $false; $entry = $null
  foreach ($line in @(Get-Lines $File)) {
    if ($line -match "^${Key}:") { $inside = $true; continue }
    if (-not $inside) { continue }
    if ($line -match '^[^\s#-]') { break }
    if ($line -match '^\s*#' -or $line -match '^\s*$') { continue }
    $text = $line
    if ($text -match '^\s*- ') {
      if ($entry -and ($entry.Name -or $entry.Url)) { $result += $entry }
      $entry = [pscustomobject]@{ Name = ''; Url = ''; Branch = ''; Label = '' }
      $text = $text -replace '^\s*- ', ''
    }
    if (-not $entry) { continue }
    $text = $text.Trim()
    if ($text -match '^(name|url|branch|label):(.*)$') {
      $value = ($Matches[2] -replace '\s+#.*$', '').Trim() -replace '^["'']|["'']$', ''
      switch ($Matches[1]) { 'name' { $entry.Name = $value } 'url' { $entry.Url = $value } 'branch' { $entry.Branch = $value } 'label' { $entry.Label = $value } }
    }
  }
  if ($entry -and ($entry.Name -or $entry.Url)) { $result += $entry }
  return $result
}

# Runs a native command and returns its exit status and output. Windows PowerShell 5.1 turns native
# stderr into errors under ErrorActionPreference Stop, so the preference is relaxed for the call.
function Invoke-Native([string]$Exe, [string[]]$NativeArgs) {
  $global:LASTEXITCODE = 0
  $saved = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
  try { $out = & $Exe @NativeArgs 2>$null } finally { $ErrorActionPreference = $saved }
  return [pscustomobject]@{ Ok = ($LASTEXITCODE -eq 0); Out = (@($out) -join "`n").Trim() }
}
function Invoke-Git([string[]]$GitArgs) { return Invoke-Native 'git' $GitArgs }

# What a plain clone or fast-forward leaves out. Initialises the submodules of a repository that has
# .gitmodules, and pulls the Git LFS files of one whose .gitattributes use LFS, warning when git-lfs is
# not installed. Sets $Failed when either fails.
function Complete-Clone([string]$Dest, [string]$Name, [ref]$Failed) {
  if (Test-Path -LiteralPath (Join-Path $Dest '.gitmodules') -PathType Leaf) {
    if ((Invoke-Git @('-C', $Dest, 'submodule', 'update', '--init', '--recursive', '--quiet')).Ok) {
      Write-Output "  submodules repos/$Name (initialised)"
    } else {
      Write-Output "  $Cross repos/${Name}: git submodule update --init --recursive failed"; $Failed.Value = $true; return
    }
  }
  if (-not (Invoke-Git @('-C', $Dest, 'grep', '-q', '-e', 'filter=lfs', '--', ':(glob)**/.gitattributes')).Ok) { return }
  if (-not (Invoke-Git @('lfs', 'version')).Ok) {
    Write-Output "  $WarnSign warning: repos/$Name uses Git LFS and git-lfs is not installed: its large files are pointer files. Install git-lfs, then run espec repos again"
  } elseif ((Invoke-Git @('-C', $Dest, 'lfs', 'pull')).Ok) {
    Write-Output "  lfs        repos/$Name (files pulled)"
  } else {
    Write-Output "  $Cross repos/${Name}: git lfs pull failed"; $Failed.Value = $true
  }
}

function Invoke-Repos([string[]]$Arguments) {
  $dir = '.'; $pull = -not $NoPull; $failed = $false
  foreach ($a in $Arguments) {
    if ($a -eq '--no-pull') { $pull = $false }
    elseif ($a -like '-*') { Fail "unknown option: $a" }
    else { $dir = $a }
  }
  Require-Project $dir
  $config = Join-Path $dir 'espec/config.yaml'
  $entries = @(Get-ConfigRepos $config) + @(Get-ConfigRepos $config 'related_repos')
  if ($entries.Count -eq 0) {
    Write-Output 'No repos or related_repos listed in espec/config.yaml: there is nothing to clone.'
    return
  }
  $seen = @{}
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Fail 'git is not installed' }
  New-Item -ItemType Directory -Force -Path (Join-Path $dir 'repos') | Out-Null
  Write-Output "Code repositories in $(Join-Path $dir 'repos')"
  foreach ($r in $entries) {
    $name = $r.Name
    if ($name -cnotmatch '^[A-Za-z0-9._-]+$' -or $name -eq '.' -or $name -eq '..') {
      Write-Output "  $Cross '$name': a repo name is letters, digits, dots, dashes or underscores"; $failed = $true; continue
    }
    if ($seen.ContainsKey($name)) { Write-Output "  $Cross ${name}: listed twice in espec/config.yaml"; $failed = $true; continue }
    $seen[$name] = $true
    if (-not $r.Url) { Write-Output "  $Cross ${name}: no url in espec/config.yaml"; $failed = $true; continue }
    $dest = Join-Path (Join-Path $dir 'repos') $name
    if (Test-Path -LiteralPath (Join-Path $dest '.git')) {
      if (-not $pull) { Write-Output "  skipped    repos/$name (--no-pull)"; continue }
      if (-not (Invoke-Git @('-C', $dest, 'fetch', '--quiet', 'origin')).Ok) { Write-Output "  $Cross repos/${name}: git fetch failed"; $failed = $true; continue }
      $current = (Invoke-Git @('-C', $dest, 'rev-parse', '--abbrev-ref', 'HEAD')).Out
      if ((Invoke-Git @('-C', $dest, 'status', '--porcelain')).Out) {
        Write-Output "  fetched    repos/$name (local changes on $current, not fast-forwarded)"
      } elseif ($r.Branch -and $current -ne $r.Branch) {
        Write-Output "  fetched    repos/$name (on $current, not $($r.Branch): the commands read the checked-out branch)"
      } elseif ((Invoke-Git @('-C', $dest, 'merge', '--ff-only', '--quiet', '@{u}')).Ok) {
        Write-Output "  updated    repos/$name ($current)"
        Complete-Clone $dest $name ([ref]$failed)
      } else {
        Write-Output "  fetched    repos/$name (could not fast-forward $current)"
      }
    } elseif (Test-Path -LiteralPath $dest) {
      Write-Output "  $Cross repos/$name exists and is not a git clone"; $failed = $true
    } else {
      $cloneArgs = @('clone', '--quiet')
      if ($r.Branch) { $cloneArgs += @('--branch', $r.Branch) }
      if (-not (Invoke-Git ($cloneArgs + @($r.Url, $dest))).Ok) { Write-Output "  $Cross ${name}: git clone failed"; $failed = $true; continue }
      Write-Output "  cloned     repos/$name ($((Invoke-Git @('-C', $dest, 'rev-parse', '--abbrev-ref', 'HEAD')).Out))"
      Complete-Clone $dest $name ([ref]$failed)
    }
  }
  if ((Invoke-Git @('-C', $dir, 'rev-parse', '--is-inside-work-tree')).Ok -and -not (Invoke-Git @('-C', $dir, 'check-ignore', '-q', 'repos/')).Ok) {
    Write-Output "  $WarnSign warning: repos/ is not ignored. Add /repos/ to .gitignore so their code is never committed here."
  }
  if ($failed) { exit 1 }
}

# ---------------------------------------------------------------- dispatch

$arguments = @($Rest)
if ($Help) { $Command = 'help' }
switch ($Command.ToLowerInvariant()) {
  'init'     { Invoke-Init (Get-FirstOrDot $arguments) }
  'update'   { Invoke-Update (Get-FirstOrDot $arguments) }
  'new'      { Invoke-New $arguments }
  'list'     { Invoke-List (Get-FirstOrDot $arguments) }
  'doctor'   { Invoke-Doctor (Get-FirstOrDot $arguments) }
  'validate' { Invoke-Validate $arguments }
  'metrics'  { Invoke-Metrics $arguments }
  'stamp'    { Invoke-Stamp $arguments }
  'repos'    { Invoke-Repos $arguments }
  'version'  { Invoke-Version (Get-FirstOrDot $arguments) }
  '--version' { Invoke-Version (Get-FirstOrDot $arguments) }
  'help'     { Show-Usage }
  '--help'   { Show-Usage }
  default    { Show-Usage; Fail "unknown command: $Command" }
}
# Every command that reaches this point succeeded. Set the exit code explicitly, because
# $LASTEXITCODE otherwise keeps the value of the previous command or script.
exit 0
