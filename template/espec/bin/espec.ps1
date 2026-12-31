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

$UsageText = @'
espec: spec-driven development helper (Enterprise Spec Driven Development)

Usage: espec.ps1 <command> [arguments]

  init [dir]                 Copy the espec template into a repository (never overwrites existing files)
  update [--force] [dir]     Refresh the managed files: prompts, command wrappers, instructions, workflow, AGENTS.md,
                             espec/rules, templates, espec/bin, espec/LICENSE.md, espec/.toolkit-version and the espec block in
                             the root AGENTS.md, CLAUDE.md and GEMINI.md. Reports managed
                             files the toolkit no longer ships, and never deletes them. Reports the issue
                             and pull request templates that differ from the toolkit, and never writes them.
                             Refuses, before it writes anything, to replace a managed file that holds a change
                             git has not committed; --force replaces it
                             (init and update run from the toolkit checkout; the other commands work from espec/bin
                             in a project, or in any folder under it)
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
  sync <name> [--dry-run] [dir]
                             Apply the delta specs of a change to the main specs, as the archive does: RENAMED,
                             REMOVED, MODIFIED, ADDED. Stops on a conflict and writes nothing. --dry-run shows the plan
  health [--since DATE] [dir]
                             Print the Process health table, counted from the .espec.yaml files, since the previous
                             archive-clean report or since DATE (YYYY-MM-DD)
  ticket-diff <name> <file> [--record] [dir]
                             Compare the ticket text saved in <file> with feature.md, ignoring what a ticket system
                             changes in the layout; exits 1 when they differ. --record stores the hash of the text
                             both hold in .espec.yaml, so a later run says which side changed
  pr-check --base <ref> [--body-file <file>] [dir]
                             Check a pull request against <ref>: main specs change only through an archive, an
                             archive-clean or a baseline, and code travels with a change (lanes.untracked_changes)
  repos [--no-pull] [dir]    Clone the repositories listed under repos: (spec hub) and related_repos: in
                             espec/config.yaml into repos/, or fetch and fast-forward the clones already there,
                             then initialise their submodules and pull their Git LFS files
  version [dir]              Show the toolkit version a project was set up or last updated with
  help                       Show this help

[dir] defaults to the current directory. An espec/ folder marks an initialised project.
'@
function Show-Usage { Write-Output $UsageText }

function Fail([string]$Message) { [Console]::Error.WriteLine("error: $Message"); exit 1 }
# The toolkit checkout: this script under template/, with VERSION and bin/espec next to that folder.
# A project folder that is only named template is not one.
function Test-Toolkit {
  return (((Split-Path -Leaf $TemplateDir) -ceq 'template') -and
    (Test-Path -LiteralPath (Join-Path $TemplateDir 'espec/AGENTS.md') -PathType Leaf) -and
    (Test-Path -LiteralPath (Join-Path $ToolkitRoot 'VERSION') -PathType Leaf) -and
    (Test-Path -LiteralPath (Join-Path $ToolkitRoot 'bin/espec') -PathType Leaf))
}
# True when two folders that exist are the same one. The paths are compared as text once both are
# absolute, without case on Windows: links and Windows short names are not followed.
function Test-SameFolder([string]$A, [string]$B) {
  $x = (Resolve-Path -LiteralPath $A).Path.TrimEnd('\', '/')
  $y = (Resolve-Path -LiteralPath $B).Path.TrimEnd('\', '/')
  $how = [System.StringComparison]::Ordinal
  if ([System.IO.Path]::DirectorySeparatorChar -eq [char]'\') { $how = [System.StringComparison]::OrdinalIgnoreCase }
  return [string]::Equals($x, $y, $how)
}
# init and update copy from the toolkit, into a project that is not the toolkit.
function Require-Template([string]$Command, [string]$Dir) {
  if (-not (Test-Toolkit)) { Fail "init and update run from the toolkit checkout: <toolkit>\bin\espec.ps1 $Command <dir>" }
  if ((Test-Path -LiteralPath $Dir -PathType Container) -and (Test-SameFolder $Dir $ToolkitRoot)) {
    Fail "$Command needs the project folder, not the toolkit itself: <toolkit>\bin\espec.ps1 $Command <dir>"
  }
}
function Require-Project([string]$Dir) {
  if (-not (Test-Path -LiteralPath (Join-Path $Dir 'espec') -PathType Container)) {
    Fail "$Dir is not a espec project (no espec/ folder). Run: espec.ps1 init $Dir"
  }
}
# The full path of a file or folder that may not exist yet, read as it is written: no wildcards.
function Get-FullPath([string]$Path) { return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path) }
function New-Folder([string]$Path) { [System.IO.Directory]::CreateDirectory((Get-FullPath $Path)) | Out-Null }
function Get-Lines([string]$File) {
  $raw = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $File).Path)
  return @(($raw -replace "`r", '') -split "`n")
}
# The lines of a text as awk reads them: split at each newline, no empty last line after a final
# newline, and one carriage return dropped from the end of each line.
function Split-TextLines([string]$Text) {
  if ($Text -eq '') { return @() }
  $parts = $Text.Split([char]10)
  $n = $parts.Length
  if ($Text[$Text.Length - 1] -eq [char]10) { $n-- }
  $out = New-Object 'System.Collections.Generic.List[string]'
  for ($i = 0; $i -lt $n; $i++) {
    $l = $parts[$i]
    if ($l.Length -gt 0 -and $l[$l.Length - 1] -eq [char]13) { $l = $l.Substring(0, $l.Length - 1) }
    $out.Add($l)
  }
  return $out.ToArray()
}
function Get-TextLines([string]$File) { return @(Split-TextLines ([System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $File).Path))) }
function Get-RelativePath([string]$Base, [string]$Path) {
  $b = $Base.TrimEnd('\', '/')
  if ($Path.Length -gt $b.Length -and $Path.StartsWith($b, [System.StringComparison]::OrdinalIgnoreCase)) {
    return $Path.Substring($b.Length).TrimStart('\', '/').Replace('\', '/')
  }
  return $Path.Replace('\', '/')
}
function Get-FirstOrDot([string[]]$Arguments) { if ($Arguments.Count -gt 0) { $Arguments[0] } else { '.' } }
# The project of a command that names no folder. This folder when it holds espec/. If not, the
# nearest folder above it that holds espec/config.yaml: a folder that is only named espec (the
# toolkit cloned into a home folder) is not a project. This folder when there is none, so the
# command says what is missing. init and update never look above: they are given the folder.
function Get-DefaultDir {
  $d = '..'
  try {
    if (Test-Path -LiteralPath 'espec' -PathType Container) { return '.' }
    for ($n = 0; $n -lt 64; $n++) {
      if (Test-Path -LiteralPath (Join-Path $d 'espec/config.yaml') -PathType Leaf) { return $d }
      if (-not (Split-Path -Parent (Resolve-Path -LiteralPath $d).Path)) { break }
      $d = "$d/.."
    }
  } catch { return '.' }
  return '.'
}
function Get-FirstOrHere([string[]]$Arguments) { if ($Arguments.Count -gt 0) { $Arguments[0] } else { $DefaultDir } }
# Sorted by code unit, which is how bash sorts and lists under the C locale, so both CLIs name files
# and changes in one order. Property names the text to sort objects by; without it the items are texts.
function Sort-Ordinal([object[]]$Items, [string]$Property = '') {
  $sorted = New-Object 'System.Collections.Generic.List[object]'
  $keys = New-Object 'System.Collections.Generic.List[string]'
  foreach ($item in $Items) {
    if ($Property) { $key = [string]$item.$Property } else { $key = [string]$item }
    $at = $keys.Count
    while ($at -gt 0 -and [string]::CompareOrdinal($keys[$at - 1], $key) -gt 0) { $at-- }
    $keys.Insert($at, $key); $sorted.Insert($at, $item)
  }
  return $sorted.ToArray()
}
# The spec.md files under a folder, sorted by their path written with forward slashes.
function Get-SpecFiles([string]$Root) {
  if (-not (Test-Path -LiteralPath $Root)) { return @() }
  $paths = @(Get-ChildItem -LiteralPath $Root -Recurse -File -Filter 'spec.md' | ForEach-Object { $_.FullName.Replace('\', '/') })
  return @(Sort-Ordinal $paths | ForEach-Object { Get-Item -LiteralPath $_ })
}
function Get-ChangeDirs([string]$Dir) {
  $root = Join-Path $Dir 'espec/changes'
  if (-not (Test-Path -LiteralPath $root)) { return @() }
  return @(Sort-Ordinal @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -cne 'archive' }) 'Name')
}
# The text of a YAML scalar written in double or single quotes, with its escapes undone, or $null
# when Text is not one.
function Get-QuotedScalar([string]$Text) {
  if ($Text.Length -lt 2) { return $null }
  $q = $Text[0]
  if ($q -ne [char]'"' -and $q -ne [char]"'") { return $null }
  $out = New-Object System.Text.StringBuilder
  for ($i = 1; $i -lt $Text.Length; $i++) {
    $c = $Text[$i]
    if ($q -eq [char]'"' -and $c -eq [char]'\' -and ($i + 1) -lt $Text.Length) { $i++; [void]$out.Append($Text[$i]) }
    elseif ($c -ne $q) { [void]$out.Append($c) }
    elseif ($q -eq [char]"'" -and ($i + 1) -lt $Text.Length -and $Text[$i + 1] -eq $q) { $i++; [void]$out.Append($q) }
    else { return $out.ToString() }
  }
  return $null
}
# A top-level scalar without its trailing comment, empty when absent. A value in quotes is returned
# without them and with its escapes undone, and a " #" inside the quotes is text.
function Get-YamlValue([string]$File, [string]$Key) {
  if (-not (Test-Path -LiteralPath $File)) { return '' }
  foreach ($line in @(Get-Lines $File)) {
    if ($line.StartsWith($Key + ':', [System.StringComparison]::Ordinal)) {
      $after = $line.Substring($Key.Length + 1)
      $quoted = Get-QuotedScalar ($after.Trim(' ', "`t"))
      if ($null -ne $quoted) { return $quoted }
      return ($after -replace '\s+#.*$', '').Trim()
    }
  }
  return ''
}
# Value as it is written after "key: ". A value that YAML, or Get-YamlValue, would read as something
# else (a comment after " #", a mapping after ": ", a leading quote, bracket or other indicator) is
# written in double quotes with \ and " escaped. Any other value is written as it is.
function ConvertTo-YamlScalar([string]$Value) {
  $how = [System.StringComparison]::Ordinal
  if ($Value.Contains(' #') -or $Value.Contains(': ') -or $Value.EndsWith(':', $how) -or $Value.StartsWith(' ', $how) -or
      $Value.EndsWith(' ', $how) -or $Value.StartsWith('- ', $how) -or
      ($Value.Length -gt 0 -and '"''[]{}#&*!|>%@`,?:'.IndexOf($Value[0]) -ge 0)) {
    return '"' + $Value.Replace('\', '\\').Replace('"', '\"') + '"'
  }
  return $Value
}
# One item of a YAML list, without its trailing comment or the one pair of quotes around it.
function Get-CleanItem([string]$Text) { return ((($Text -replace '[ \t]+#.*$', '').Trim(' ', "`t")) -replace '^["'']|["'']$', '') }
# The items of a top-level list, without comments or quotes. Reads the one-line form ([a, b]) and a
# list with one "- item" per line under the key.
function Get-YamlList([string]$File, [string]$Key) {
  $items = @()
  if (-not (Test-Path -LiteralPath $File)) { return $items }
  $inKey = $false
  foreach ($line in @(Get-Lines $File)) {
    if ($inKey) {
      if ($line -cmatch '^[ \t]*(#|$)') { continue }
      if ($line -cnotmatch '^[ \t]*-([ \t]|$)') { break }
      $v = Get-CleanItem ($line -replace '^[ \t]*-[ \t]*', '')
      if ($v) { $items += $v }
      continue
    }
    if ($line.StartsWith($Key + ':', [System.StringComparison]::Ordinal)) {
      $v = Get-CleanItem $line.Substring($Key.Length + 1)
      if (-not $v) { $inKey = $true; continue }
      foreach ($part in ($v -replace '^\[|\]$', '').Split(',')) { $x = Get-CleanItem $part; if ($x) { $items += $x } }
      break
    }
  }
  return $items
}

# A scalar one level under a top-level section of config.yaml, without its trailing comment or the
# one pair of quotes around it. Empty when absent.
function Get-ConfigValue([string]$File, [string]$Section, [string]$Key) {
  if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { return '' }
  $on = $false
  foreach ($l in @(Get-Lines $File)) {
    if ($l -cmatch '^[^ \t#]') { $on = $l.StartsWith($Section + ':', [System.StringComparison]::Ordinal); continue }
    if ($on -and $l -cmatch ('^[ \t]+' + [regex]::Escape($Key) + ':[ \t]*(.*)$')) {
      $v = ($Matches[1] -replace '[ \t]+#.*$', '').TrimEnd(' ', "`t")
      return ($v -replace '^["'']|["'']$', '')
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
  Require-Template 'init' $Dir
  $existing = Test-Path -LiteralPath (Join-Path $Dir 'espec') -PathType Container
  New-Folder $Dir
  $base = (Resolve-Path -LiteralPath $TemplateDir).Path
  Write-Output "Initialising espec in $Dir"
  $rels = @(Get-ChildItem -LiteralPath $base -Recurse -File -Force | ForEach-Object { Get-RelativePath $base $_.FullName })
  foreach ($rel in @(Sort-Ordinal $rels)) {
    $dest = Join-Path $Dir $rel
    if (Test-Path -LiteralPath $dest) {
      Write-Output "  skipped (exists)  $rel"
    } else {
      New-Folder (Split-Path -Parent $dest)
      Copy-Item -LiteralPath (Join-Path $base $rel) -Destination $dest
      Write-Output "  created           $rel"
    }
  }
  Write-ToolkitRecord $Dir $true
  Write-AgentEntries $Dir
  if ($existing) {
    Write-Output ''
    Write-Output "$Dir was already set up: init added what was missing and overwrote nothing."
    Write-Output "To refresh the prompts, rules, templates and the CLI, run: $(Join-Path (Join-Path $ToolkitRoot 'bin') 'espec.ps1') update $Dir"
    return
  }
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
# toolkit's files; the version tells the team which prompts they are running. With Keep (init), a
# file that exists stays as it is: init refreshes no managed file, so the version an existing project
# recorded is still the version of its prompts.
function Write-ToolkitRecord([string]$Dir, [bool]$Keep = $false) {
  foreach ($pair in @(@('LICENSE.md', 'espec/LICENSE.md'), @('VERSION', 'espec/.toolkit-version'))) {
    $src = Join-Path $ToolkitRoot $pair[0]
    $dest = Join-Path $Dir $pair[1]
    if (-not (Test-Path -LiteralPath $dest)) { Copy-Item -LiteralPath $src -Destination $dest; Write-Output "  created    $($pair[1])" }
    elseif ((Get-FileHash -LiteralPath $src).Hash -eq (Get-FileHash -LiteralPath $dest).Hash) { Write-Output "  unchanged  $($pair[1])" }
    elseif ($Keep) { Write-Output "  kept       $($pair[1]) (run espec update to refresh the managed files)" }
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
      Write-Output "  skipped    $f (it has <!-- espec:start but no <!-- espec:end after it: fix the markers)"; continue
    } else {
      $what = 'appended'
      $sep = if ($text -eq '' -or $text.EndsWith("`n", [System.StringComparison]::Ordinal)) { "`n" } else { "`n`n" }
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
  $rules = Join-Path $base 'espec/rules'
  if (Test-Path -LiteralPath $rules -PathType Container) { $files += @(Get-ChildItem -LiteralPath $rules -File -Recurse -Force) }
  $files += @(Get-ChildItem -LiteralPath (Join-Path $base 'espec/templates') -File)
  $files += @(Get-ChildItem -LiteralPath (Join-Path $base 'espec/bin') -File)
  $rels = @($files | ForEach-Object { Get-RelativePath $base $_.FullName })
  # A dot file is hidden on Linux and macOS, so it is named here and not listed.
  $rels += 'espec/.gitattributes'
  return @(Sort-Ordinal $rels)
}

# Files init copies once and the project then owns: update never writes them, and says when one
# differs from the toolkit, so a team that wants the new text copies it again.
function Get-OwnedFiles {
  $base = (Resolve-Path -LiteralPath $TemplateDir).Path
  $files = @()
  foreach ($folder in '.github/ISSUE_TEMPLATE', '.github/PULL_REQUEST_TEMPLATE') {
    $path = Join-Path $base $folder
    if (Test-Path -LiteralPath $path -PathType Container) { $files += @(Get-ChildItem -LiteralPath $path -File -Recurse -Force) }
  }
  return @(Sort-Ordinal @($files | ForEach-Object { Get-RelativePath $base $_.FullName }))
}

# The managed files update would replace that hold a change git has not committed. Empty when Dir is
# not in a git repository that has a commit.
function Get-UncommittedManaged([string]$Dir) {
  $found = @()
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return $found }
  $r = Invoke-Git @('-C', $Dir, '-c', 'core.quotepath=false', 'diff', '--name-only', '--relative', 'HEAD', '--',
    '.github/prompts', '.claude/commands', '.github/instructions', '.github/workflows', 'espec')
  if (-not $r.Ok -or -not $r.Out) { return $found }
  $changed = @($r.Out -split "`n" | ForEach-Object { $_.Trim() })
  foreach ($rel in @(Get-ManagedFiles)) {
    $dest = Join-Path $Dir $rel
    $source = Join-Path $TemplateDir $rel
    if (-not (Test-Path -LiteralPath $dest -PathType Leaf) -or -not (Test-Path -LiteralPath $source -PathType Leaf)) { continue }
    if ((Get-FileHash -LiteralPath $source).Hash -eq (Get-FileHash -LiteralPath $dest).Hash) { continue }
    if ($changed -ccontains $rel) { $found += $rel }
  }
  return $found
}

function Invoke-Update([string[]]$Arguments) {
  $Dir = ''; $force = $false
  foreach ($a in $Arguments) {
    if ($a -ceq '--force') { $force = $true }
    elseif ($a -like '-*') { Fail "unknown option: $a" }
    else { $Dir = $a }
  }
  if (-not $Dir) { $Dir = '.' }
  Require-Template 'update' $Dir
  Require-Project $Dir
  # A committed edit is in the history. One that is not would be gone for good: refuse before writing.
  if (-not $force) {
    $dirty = @(Get-UncommittedManaged $Dir)
    if ($dirty.Count -gt 0) {
      Fail ("update would overwrite changes that are not committed:`n" + (@($dirty | ForEach-Object { "  $_" }) -join "`n") +
        "`nCommit them or discard them, or run update with --force. Nothing was written.")
    }
  }
  $recorded = Join-Path $Dir 'espec/.toolkit-version'
  $from = if (Test-Path -LiteralPath $recorded) { 'v' + (Get-VersionText $recorded) } else { 'unknown' }
  Write-Output "Updating managed espec files in $Dir ($from -> v$(Get-VersionText (Join-Path $ToolkitRoot 'VERSION')))"
  foreach ($rel in @(Get-ManagedFiles)) {
    $src = Join-Path $TemplateDir $rel
    $dest = Join-Path $Dir $rel
    if (-not (Test-Path -LiteralPath $dest)) {
      New-Folder (Split-Path -Parent $dest)
      Copy-Item -LiteralPath $src -Destination $dest
      Write-Output "  created    $rel"
    } elseif ((Get-FileHash -LiteralPath $src).Hash -eq (Get-FileHash -LiteralPath $dest).Hash) {
      Write-Output "  unchanged  $rel"
    } else {
      Copy-Item -LiteralPath $src -Destination $dest -Force
      Write-Output "  updated    $rel"
    }
  }
  foreach ($rel in @(Get-OwnedFiles)) {
    $src = Join-Path $TemplateDir $rel
    $dest = Join-Path $Dir $rel
    if ((Test-Path -LiteralPath $dest) -and (Get-FileHash -LiteralPath $src).Hash -ne (Get-FileHash -LiteralPath $dest).Hash) {
      Write-Output "  differs    $rel (yours: update never writes it. For the new text, compare it with $src)"
    }
  }
  # A managed file the toolkit no longer ships stays in the project: say so, never delete it.
  foreach ($rel in @(Get-Orphans $Dir)) {
    Write-Output "  orphaned   $rel (not in the toolkit any more: delete it unless the project added it)"
  }
  Write-ToolkitRecord $Dir
  Write-AgentEntries $Dir
  Write-Output 'Done. copilot-instructions.md, the issue and pull request templates, CODEOWNERS, project.md, config.yaml,'
  Write-Output 'specs/ and changes/ were not touched,'
  Write-Output 'nor anything outside the espec block in AGENTS.md, CLAUDE.md and GEMINI.md.'
}

# Files in Dir that match the managed patterns and that the toolkit does not ship, folder by folder.
function Get-Orphans([string]$Dir) {
  $base = (Resolve-Path -LiteralPath $Dir).Path
  $found = @()
  foreach ($spec in @(@('.github/prompts', 'espec-*.prompt.md'), @('.claude/commands', 'espec-*.md'), @('.github/workflows', 'espec-*.yml'), @('espec/rules', '*'), @('espec/templates', '*'), @('espec/bin', '*'))) {
    $folder = Join-Path $base $spec[0]
    if (-not (Test-Path -LiteralPath $folder -PathType Container)) { continue }
    $found += @(Sort-Ordinal @(Get-ChildItem -LiteralPath $folder -File -Filter $spec[1]) 'Name')
  }
  return @($found | ForEach-Object { Get-RelativePath $base $_.FullName } | Where-Object { -not (Test-Path -LiteralPath (Join-Path $TemplateDir $_) -PathType Leaf) })
}

function Invoke-Version([string]$Dir) {
  $recorded = Join-Path $Dir 'espec/.toolkit-version'
  $toolkitVersion = Join-Path $ToolkitRoot 'VERSION'
  if (Test-Path -LiteralPath $recorded) { Write-Output "espec v$(Get-VersionText $recorded) ($Dir)" }
  elseif (Test-Toolkit) {
    Write-Output "espec v$(Get-VersionText $toolkitVersion) (toolkit at $ToolkitRoot)"
  } else {
    Write-Output "espec: version not recorded in $Dir. Run espec.ps1 update from the toolkit to record it."
  }
}

# ---------------------------------------------------------------- new / list

function Invoke-New([string[]]$Arguments) {
  $name = ''; $dir = $DefaultDir; $ticket = $Ticket; $title = $Title; $kind = $Kind; $lane = ''; $declared = ''; $i = 0
  while ($i -lt $Arguments.Count) {
    $a = $Arguments[$i]
    if (@('--ticket', '--title', '--kind', '--lane', '--declared-by') -contains $a) {
      if (($i + 1) -ge $Arguments.Count) { Fail "$a needs a value" }
      $v = $Arguments[$i + 1]
      switch ($a) {
        '--ticket' { $ticket = $v }
        '--title' { $title = $v }
        '--kind' { $kind = $v }
        '--lane' { $lane = $v }
        '--declared-by' { $declared = $v }
      }
      $i += 2
    }
    elseif ($a -like '--kind=*') { $kind = $a -replace '^--kind=', ''; $i++ }
    elseif ($a -like '--lane=*') { $lane = $a -replace '^--lane=', ''; $i++ }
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

  $today = (Get-Date).ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
  # The urgent lane fixes first: the folder holds only .espec.yaml until the paper is written,
  # and the paper is due one week after the change was declared.
  $due = ''
  if ($lane -ceq 'urgent') {
    $due = (Get-Date).AddDays(7).ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
    New-Folder $change
  } else {
    New-Folder (Join-Path $change 'specs')
    foreach ($f in 'feature.md', 'tech-proposal.md', 'tasks.md') {
      Copy-Item -LiteralPath (Join-Path $tpl $f) -Destination (Join-Path $change $f)
    }
    if ($kind -eq 'bug') { Copy-Item -LiteralPath (Join-Path $tpl 'bug.md') -Destination (Join-Path $change 'feature.md') -Force }
    if ($lane -ceq 'small' -and $kind -ne 'bug') { Copy-Item -LiteralPath (Join-Path $tpl 'small.md') -Destination (Join-Path $change 'feature.md') -Force }
  }
  $yaml = @(foreach ($line in @(Get-Lines (Join-Path $tpl 'espec.yaml'))) {
    if ($ticket -and $line -cmatch '^ticket:') { "ticket: $(ConvertTo-YamlScalar $ticket)" }
    elseif ($title -and $line -cmatch '^title:') { "title: $(ConvertTo-YamlScalar $title)" }
    elseif ($kind -and $line -cmatch '^kind:') { "kind: $kind" }
    elseif ($lane -and $line -cmatch '^lane:') { "lane: $lane" }
    elseif ($lane -ceq 'urgent' -and $line -cmatch '^status:') { 'status: in-progress' }
    elseif ($line -cmatch '^created:') { "created: $today" }
    elseif ($lane -ceq 'urgent' -and $line -cmatch '^# declared_by:') { "declared_by: $(ConvertTo-YamlScalar $declared)" }
    elseif ($lane -ceq 'urgent' -and $line -cmatch '^# catch_up_by:') { "catch_up_by: $due" }
    else { $line }
  })
  # A template from before the lanes has no such lines: add them.
  if ($lane -and @($yaml | Where-Object { $_ -cmatch '^lane:' }).Count -eq 0) { $yaml += "lane: $lane" }
  if ($lane -ceq 'urgent') {
    if (@($yaml | Where-Object { $_ -cmatch '^declared_by:' }).Count -eq 0) { $yaml += "declared_by: $(ConvertTo-YamlScalar $declared)" }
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
    $deps = @(Get-YamlList $meta 'depends_on') -join ', '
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
    foreach ($a in @(Sort-Ordinal @(Get-ChildItem -LiteralPath $archiveDir -Directory) 'Name')) {
      $ameta = Join-Path $a.FullName '.espec.yaml'
      $r = Get-YamlValue $ameta 'rollout'
      if (@('pending', 'partial', 'withdrawn') -cnotcontains $r) { continue }
      if ($first) { Write-Output ''; Write-Output 'Archived, not live for everyone yet:'; $first = $false }
      $note = Get-YamlValue $ameta 'rollout_note'
      Write-Output ('  {0,-44} {1,-10} {2}' -f $a.Name, $r, $note)
    }
  }
}

# ---------------------------------------------------------------- doctor

# What keeps the CODEOWNERS entries for espec paths from requesting a review: an owner that is a
# placeholder (TODO, TBD, FIXME, <...>, your-org), which GitHub reports as an unknown owner, or an espec
# path with no owner. An entry is for an espec path when its pattern names espec or covers every file
# (*, **, /**, **/*, /**/*). 'no espec paths' alone when no entry is for an espec path.
function Get-CodeownersProblems([string]$File) {
  $out = @(); $found = $false; $lines = @(Get-Lines $File)
  for ($i = 0; $i -lt $lines.Count; $i++) {
    $l = $lines[$i].Trim()
    if ($l -eq '' -or $l.StartsWith('#')) { continue }
    $w = @(($l -replace '[ \t]+#.*$', '').Split([char[]]@(' ', "`t"), [System.StringSplitOptions]::RemoveEmptyEntries))
    if ($w[0] -cnotmatch 'espec' -and $w[0] -cnotmatch '^(\*|\*\*|/\*\*|\*\*/\*|/\*\*/\*)$') { continue }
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

# How long doctor waits for an answer from GitHub, in seconds. ESPEC_GH_TIMEOUT sets another limit.
$GhLimit = 10
if ("$env:ESPEC_GH_TIMEOUT" -cmatch '^[0-9]{1,6}$' -and [int]$env:ESPEC_GH_TIMEOUT -gt 0) { $GhLimit = [int]$env:ESPEC_GH_TIMEOUT }

# Runs a native command as Invoke-Native does, and stops it when it is still running after $Seconds:
# TimedOut then says so. The command runs in a runspace of its own, so that this one can stop waiting.
function Invoke-NativeLimited([string]$Exe, [string[]]$NativeArgs, [int]$Seconds) {
  $result = [pscustomobject]@{ Ok = $false; Out = ''; TimedOut = $false }
  $encoding = $null
  try {
    if ([Console]::OutputEncoding.CodePage -ne 65001) {
      $encoding = [Console]::OutputEncoding
      [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false
    }
  } catch { $encoding = $null }
  try {
    $shell = [powershell]::Create()
    [void]$shell.AddScript('param($exe, $list) $global:LASTEXITCODE = 0; $o = & $exe @list 2>$null; $LASTEXITCODE; (@($o) -join "`n")')
    [void]$shell.AddArgument($Exe)
    [void]$shell.AddArgument($NativeArgs)
    $handle = $shell.BeginInvoke()
    if ($handle.AsyncWaitHandle.WaitOne($Seconds * 1000)) {
      $back = @($shell.EndInvoke($handle))
      if ($back.Count -ge 2) { $result.Ok = ("$($back[0])" -eq '0'); $result.Out = "$($back[1])".Trim() }
      $shell.Dispose()
    } else {
      $result.TimedOut = $true
      [void]$shell.BeginStop($null, $null)
    }
  } catch { $result.Ok = $false }
  finally {
    if ($null -ne $encoding) { try { [Console]::OutputEncoding = $encoding } catch { $encoding = $null } }
  }
  return $result
}

# The errors GitHub reports in the CODEOWNERS file of the default branch, read with the GitHub CLI, as
# an object with Errors, or with TimedOut when GitHub did not answer in $GhLimit seconds. $null when
# gh is not installed or not signed in to the host of origin, origin is not a GitHub repository, or
# the call fails (offline).
function Get-CodeownersGithubErrors([string]$Dir) {
  if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { return $null }
  $origin = Invoke-Git @('-C', $Dir, 'remote', 'get-url', 'origin')
  if (-not $origin.Ok) { return $null }
  $url = $origin.Out.TrimEnd('/') -replace '\.git$', ''
  # https://host/owner/repo, ssh://git@host:port/owner/repo or git@host:owner/repo
  if ($url -cmatch '^[a-z+]+://(?:[^@/]+@)?([^/:]+)(?::[0-9]+)?/([^/]+/[^/]+)$' -or $url -cmatch '^[^@/:]+@([^/:]+):([^/]+/[^/]+)$') {
    $ghHost = $Matches[1]; $slug = $Matches[2]
  } else { return $null }
  # One call: without a sign-in to that host gh fails at once, with no request made.
  $res = Invoke-NativeLimited 'gh' @('api', '--hostname', $ghHost, "repos/$slug/codeowners/errors") $GhLimit
  if ($res.TimedOut) { return [pscustomobject]@{ TimedOut = $true; Errors = @() } }
  if (-not $res.Ok) { return $null }
  try { $errors = @((ConvertFrom-Json $res.Out).errors) } catch { return $null }
  return [pscustomobject]@{ TimedOut = $false; Errors = @($errors | ForEach-Object { "$($_.path) on the default branch: $(($_.message -split "`n")[0])" }) }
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
  # The rules are espec/AGENTS.md and the topic files its index names.
  $agents = Join-Path $Dir 'espec/AGENTS.md'
  if (Test-Path -LiteralPath $agents -PathType Leaf) {
    $text = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $agents).Path)
    $named = @(Sort-Ordinal @([regex]::Matches($text, 'rules/[a-z-]*\.md') | ForEach-Object { $_.Value } | Select-Object -Unique))
    $gone = 0
    foreach ($r in $named) {
      if (-not (Test-Path -LiteralPath (Join-Path $Dir "espec/$r") -PathType Leaf)) { Add-Fail "espec/$r is missing. Run espec update from the toolkit"; $gone++ }
    }
    if ($named.Count -eq 0) { Add-Fail 'espec/AGENTS.md names no file under espec/rules/. Run espec update from the toolkit' }
    elseif ($gone -eq 0) { Add-Pass 'espec/rules/ holds every file espec/AGENTS.md names' }
  }
  $recorded = Join-Path $Dir 'espec/.toolkit-version'
  if (Test-Path -LiteralPath $recorded) { Add-Pass "toolkit version v$(Get-VersionText $recorded)" }
  else { Add-Warning 'espec/.toolkit-version is missing: run espec update from the toolkit to record the version' }
  $promptDir = Join-Path $Dir '.github/prompts'
  $prompts = @()
  if (Test-Path -LiteralPath $promptDir -PathType Container) {
    $prompts = @(Sort-Ordinal @(Get-ChildItem -LiteralPath $promptDir -File -Filter 'espec-*.prompt.md') 'Name')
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
    $sys = Get-ConfigValue $config 'tickets' 'system'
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
    # Absent means warn. CI reads it with espec pr-check.
    $untracked = (Get-ConfigValue $config 'lanes' 'untracked_changes').ToLowerInvariant()
    if ($untracked -eq '') { Add-Pass 'lanes.untracked_changes is warn' }
    elseif (@('warn', 'require', 'off') -ccontains $untracked) { Add-Pass "lanes.untracked_changes is $untracked" }
    else { Add-Warning "lanes.untracked_changes in espec/config.yaml is '$untracked': use warn, require or off" }
    $report = Get-ConfigValue $config 'usage' 'report'
    if ($report -eq '') { Add-Pass 'usage.report is always' }
    elseif (@('always', 'when-available', 'none') -ccontains $report) { Add-Pass "usage.report is $report" }
    else { Add-Warning "usage.report in espec/config.yaml is '$report': use always, when-available or none" }
    # The tools the commands fetch from outside the repository, and whether a version is pinned.
    $tool = Get-ConfigValue $config 'review' 'tool'
    $pin = Get-ConfigValue $config 'review' 'version'
    if ($tool -eq '' -or $tool -ceq 'diffcompass') {
      if ($pin -ne '') { Add-Pass "review.tool is diffcompass, pinned to $pin" }
      else { Add-Pass 'review.tool is diffcompass, the latest release (review.version pins one)' }
    }
    elseif ($tool -ceq 'none') { Add-Pass 'review.tool is none' }
    else { Add-Warning "review.tool in espec/config.yaml is '$tool': use diffcompass or none" }
    $tool = Get-ConfigValue $config 'security' 'tool'
    $pin = Get-ConfigValue $config 'security' 'ref'
    if ($tool -eq '' -or $tool -ceq 'mobile-security-assessment') {
      if ($pin -ne '') { Add-Pass "security.tool is mobile-security-assessment, pinned to $pin" }
      else { Add-Pass 'security.tool is mobile-security-assessment, its default branch (security.ref pins a tag or commit)' }
    }
    elseif ($tool -ceq 'none') { Add-Pass 'security.tool is none' }
    else { Add-Warning "security.tool in espec/config.yaml is '$tool': use mobile-security-assessment or none" }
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
      if ($github.TimedOut) { Add-Warning "GitHub did not answer (waited $GhLimit s): the CODEOWNERS file of the default branch was not checked" }
      elseif (@($github.Errors).Count -eq 0) { Add-Pass 'GitHub finds no error in the CODEOWNERS file of the default branch' }
      else { foreach ($e in @($github.Errors)) { Add-Warning "GitHub finds an error in $e" } }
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
# The HTML tags Markdown is written with. None of them is a placeholder of a template.
$HtmlTags = '<(br|hr|wbr|kbd|sub|sup|details|summary|b|i|u|s|em|strong|code|pre|p|div|span|small|mark|del|ins|table|thead|tbody|tfoot|tr|td|th|caption|ul|ol|li|dl|dt|dd|blockquote|h[1-6]|var|samp|abbr|cite|q|center|figure|figcaption)>'
# The lines that still hold a <placeholder> of a template. A code block, inline code, a comment line
# and the HTML tags above are not placeholders.
function Get-Placeholders([string[]]$Lines) {
  $out = @(); $fence = ''
  for ($i = 0; $i -lt $Lines.Count; $i++) {
    $l = $Lines[$i]
    if (Test-Fenced $l ([ref]$fence)) { continue }
    $stripped = ($l -replace '`[^`]*`', '') -creplace $HtmlTags, ''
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
  Assert-Check ($lines[0] -ceq $Marker) "feature.md: starts with the marker $Marker"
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
  $ids = @(Sort-Ordinal @($lines | ForEach-Object { if ($_ -cmatch '^### ([UE]C-[0-9]+)') { $Matches[1] } } | Select-Object -Unique))
  foreach ($id in $ids) {
    if ($ac -cnotmatch ('(^|[^A-Za-z0-9])' + $id + '([^0-9]|$)')) { Add-Warning "feature.md: $id is not referenced in the Acceptance criteria section" }
  }
  if (@($lines | Where-Object { $_ -cmatch '^## Forced technical notes' }).Count -gt 0) {
    $forced = @(Get-Section $lines '## Forced technical notes') -join "`n"
    Assert-Check ($forced.Contains($WarnSign)) "feature.md: Forced technical notes carry the $WarnSign$([char]0xFE0F) marker"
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
  else { Add-Fail ('tech-proposal.md: missing section(s):' + (-join ($missing | ForEach-Object { " '$_'" }))) }
  $st = Get-ProposalStatus $lines
  if ($st) { Add-Pass "tech-proposal.md: status line is '$st'" }
  else { Add-Fail 'tech-proposal.md: status line must be one of Draft, In review, Approved' }
  if (@('in-progress', 'implemented', 'archived') -ccontains $status) {
    if ($st -ceq 'Approved') { Add-Pass 'tech-proposal.md: Approved before implementation' }
    else { Add-Fail "tech-proposal.md: status line must be Approved once .espec.yaml status is $status" }
  }
  if ($st -ceq 'Approved' -and @($lines | Where-Object { $_ -cmatch '\*\*Status:\*\* *Approved by [^ ,.]' }).Count -eq 0) {
    Add-Warning "tech-proposal.md: the Approved line names nobody: write '**Status:** Approved by <name>, YYYY-MM-DD'"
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
  $left = @(Get-Placeholders $lines)
  if ($left.Count -eq 0) { Add-Pass 'tech-proposal.md: no template placeholders left' }
  else { foreach ($p in $left) { Add-Fail "tech-proposal.md: placeholder: $p" } }
}

# True when the line opens, closes or sits inside a fenced code block, where a line that looks like
# a heading, a stamp or a placeholder is text. Called once per line, in order. Fence holds the state
# between two lines: empty outside a fence (as a file starts), else the character that opened it.
function Test-Fenced([string]$Line, [ref]$Fence) {
  $mark = ''
  if ($Line -cmatch '^[ \t]*```') { $mark = '`' } elseif ($Line -cmatch '^[ \t]*~~~') { $mark = '~' }
  if ($Fence.Value -eq '') {
    if ($mark -eq '') { return $false }
    $Fence.Value = $mark
    return $true
  }
  if ($mark -eq $Fence.Value) { $Fence.Value = '' }
  return $true
}

# What a requirement lacks, said when the next heading or the end of the file closes it.
function Get-RequirementGaps([string]$Name, [bool]$NeedScenario, [int]$Scenarios, [bool]$NeedReason, [bool]$Reason) {
  $gaps = @()
  if ($Name -ne '') {
    if ($NeedScenario -and $Scenarios -eq 0) { $gaps += "requirement has no #### Scenario: $Name" }
    if ($NeedReason -and -not $Reason) { $gaps += "REMOVED requirement has no **Reason:**: $Name" }
  }
  return $gaps
}

# Structural checks shared by delta specs (Mode delta) and main specs (Mode main): one problem per
# item, in the order bin/espec prints them. Lines are the lines of the file without their line ending.
function Get-SpecProblems([string[]]$Lines, [string]$Mode) {
  $allowed = @('## Purpose', '## ADDED Requirements', '## MODIFIED Requirements', '## REMOVED Requirements', '## RENAMED Requirements')
  $operations = @('## ADDED Requirements', '## MODIFIED Requirements', '## REMOVED Requirements')
  $noPair = "RENAMED section has no '- FROM:' and '- TO:' pair"
  $problems = New-Object 'System.Collections.Generic.List[string]'
  $seen = New-Object 'System.Collections.Generic.Dictionary[string,int]' ([System.StringComparer]::Ordinal)
  $sec = ''; $cur = ''; $scenarios = 0; $reason = $false; $needScenario = $false; $needReason = $false
  $purpose = $false; $reqs = $false; $pairs = 0; $fence = ''
  for ($i = 0; $i -lt $Lines.Count; $i++) {
    $l = $Lines[$i]
    if (Test-Fenced $l ([ref]$fence)) { continue }
    if ($l -cmatch '<[A-Za-z][A-Za-z0-9 -]*>' -and $l -cnotmatch '^[ \t]*<!--') { $problems.Add("template placeholder left on line $($i + 1): $l") }
    if ($Mode -ceq 'main' -and $l.Contains('<!-- espec:base ')) { $problems.Add("delta base stamp left in a main spec on line $($i + 1) (archive drops it)") }
    if ($l -cmatch '^## ') {
      foreach ($gap in @(Get-RequirementGaps $cur $needScenario $scenarios $needReason $reason)) { $problems.Add($gap) }
      $cur = ''
      # A RENAMED section that names no pair renames nothing.
      if ($Mode -ceq 'delta' -and $sec -ceq '## RENAMED Requirements' -and $pairs -eq 0) { $problems.Add($noPair) }
      $pairs = 0
      $sec = $l.TrimEnd(' ', "`t")
      if ($Mode -ceq 'delta') { if ($allowed -cnotcontains $sec) { $problems.Add("heading not allowed in a delta spec: $sec") } }
      elseif ($sec -ceq '## Purpose') { $purpose = $true }
      elseif ($sec -ceq '## Requirements') { $reqs = $true }
      else { $problems.Add("heading not allowed in a main spec: $sec") }
      continue
    }
    if ($l -cmatch '^### Requirement:') {
      foreach ($gap in @(Get-RequirementGaps $cur $needScenario $scenarios $needReason $reason)) { $problems.Add($gap) }
      $name = ($l -creplace '^### Requirement:[ \t]*', '').TrimEnd(' ', "`t")
      if ($seen.ContainsKey($name)) { $problems.Add("duplicate requirement name: $name") }
      if ($Mode -ceq 'delta' -and $operations -cnotcontains $sec) { $problems.Add("requirement under no ADDED, MODIFIED or REMOVED section: $name") }
      $seen[$name] = 1; $cur = $name; $scenarios = 0; $reason = $false
      $needScenario = ($Mode -ceq 'main') -or ($sec -ceq '## ADDED Requirements') -or ($sec -ceq '## MODIFIED Requirements')
      $needReason = ($sec -ceq '## REMOVED Requirements')
      continue
    }
    if ($l -cmatch '^### Scenario:' -or $l -cmatch '^##### Scenario:') { $problems.Add("scenarios need exactly four #: $l"); continue }
    if ($l -cmatch '^### ') {
      foreach ($gap in @(Get-RequirementGaps $cur $needScenario $scenarios $needReason $reason)) { $problems.Add($gap) }
      $cur = ''
      continue
    }
    if ($l -cmatch '^#### Scenario:') { $scenarios++; continue }
    if ($l.Contains('**Reason:**')) { $reason = $true }
    if ($sec -ceq '## RENAMED Requirements' -and $l -cmatch '^[-*+] TO:') { $pairs++ }
  }
  foreach ($gap in @(Get-RequirementGaps $cur $needScenario $scenarios $needReason $reason)) { $problems.Add($gap) }
  if ($Mode -ceq 'delta' -and $sec -ceq '## RENAMED Requirements' -and $pairs -eq 0) { $problems.Add($noPair) }
  if ($Mode -ceq 'main' -and -not $purpose) { $problems.Add('missing ## Purpose') }
  if ($Mode -ceq 'main' -and -not $reqs) { $problems.Add('missing ## Requirements') }
  return $problems.ToArray()
}
function Test-Spec([string]$File, [string]$Mode, [string]$Label) {
  $problems = @(Get-SpecProblems @(Get-TextLines $File) $Mode)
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
  # A checked QA line says who verified it, when and where.
  $unnamed = @()
  foreach ($l in $lines) {
    if ($l -cmatch '^[ \t]*- \[[xX]\] (Q\.[0-9]+)([ \t]|$)') {
      $id = $Matches[1]
      if ($l.ToLowerInvariant() -cnotmatch 'verified by [^ \t]') { $unnamed += $id }
    }
  }
  if ($unnamed.Count -gt 0) {
    Add-Warning "tasks.md: $($unnamed -join ', ') checked without saying who verified it: end the line with (verified by <name>, YYYY-MM-DD, <environment>)"
  }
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
  $names = @(Get-YamlList (Join-Path $Change '.espec.yaml') 'depends_on')
  if ($names.Count -eq 0) { return }
  $changes = Split-Path -Parent $Change
  $self = Split-Path -Leaf $Change
  $archive = Join-Path $changes 'archive'
  foreach ($name in $names) {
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
      if ($text -cnotmatch ('(?m)^' + [regex]::Escape($h))) { $missing += $h }
    }
    if ($missing.Count -eq 0) { Add-Pass 'pull-request.md: all sections present' }
    else { Add-Fail ('pull-request.md: missing section(s):' + (-join ($missing | ForEach-Object { " '$_'" }))) }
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
# as "Spec hub" in espec/rules/repositories.md says. A repository is named by its label, or by its name when it has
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

# The repository each ### Repo: sub-section names, in all the lines or in one ## section, once each. A
# heading inside a code block is text: it names no repository and ends no section.
function Get-RepoNames([string[]]$Lines, [string]$Heading = '') {
  $names = New-Object System.Collections.Generic.List[string]
  $fence = ''; $on = $false
  foreach ($l in $Lines) {
    if (Test-Fenced $l ([ref]$fence)) { continue }
    if ($l -cmatch '^## ') { $on = ($l.TrimEnd() -ceq $Heading) }
    if (($Heading -eq '' -or $on) -and $l -cmatch '^### Repo:[ \t]*([^ \t]*)' -and $Matches[1] -and -not $names.Contains($Matches[1])) { $names.Add($Matches[1]) }
  }
  return $names.ToArray()
}

# True when the lines hold that ## heading outside a code block.
function Test-Section([string[]]$Lines, [string]$Heading) {
  $fence = ''
  foreach ($l in $Lines) {
    if (Test-Fenced $l ([ref]$fence)) { continue }
    if ($l.TrimEnd() -ceq $Heading) { return $true }
  }
  return $false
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
  $before = $script:Fails
  foreach ($id in @(Get-RepoNames $lines)) {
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
    if (-not (Test-Section $lines $h)) { continue }
    $present = @(Get-RepoNames $lines $h)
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
  if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { return '' }
  return (Get-ReqBlockFromLines @(Get-TextLines $File) $Name)
}
# The name is compared as it is written: a backslash or a pipe in it is a character like any other.
# Inside a code fence no line is a heading or a stamp.
function Get-ReqBlockFromLines([string[]]$Lines, [string]$Name) {
  $buf = New-Object System.Collections.Generic.List[string]; $on = $false; $fence = ''
  foreach ($raw in $Lines) {
    $l = $raw.TrimEnd(' ', "`t")
    $code = Test-Fenced $l ([ref]$fence)
    if (-not $code -and $on -and $l -cmatch '^(# |## |### )') { break }
    if (-not $code -and $l -cmatch '^### Requirement:' -and [string]::Equals(($l -creplace '^### Requirement:[ \t]*', ''), $Name)) { $on = $true }
    if ($on -and ($code -or $l -cnotmatch $StampPattern)) { $buf.Add($l) }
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
  $out = @(); $sec = ''; $cur = ''; $stamp = ''; $from = ''; $fence = ''
  foreach ($raw in @(Get-TextLines $File)) {
    $l = $raw.TrimEnd(' ', "`t")
    if (Test-Fenced $l ([ref]$fence)) { continue }
    if ($l -cmatch '^(## |### )') {
      if ($cur -and @('ADDED', 'MODIFIED', 'REMOVED') -ccontains $sec) { $out += [pscustomobject]@{ Section = $sec; Name = $cur; Stamp = $stamp } }
      $cur = ''
      if ($l -cmatch '^## (.*)$') { $sec = $Matches[1] -creplace ' Requirements$', '' }
      elseif ($l -cmatch '^### Requirement:(.*)$') { $cur = $Matches[1].Trim(' ', "`t"); $stamp = '' }
      continue
    }
    if ($cur -and $l -cmatch $StampPattern) { $stamp = $Matches[1] }
    # A line that does not follow the form is kept whole, so the name it gives is found nowhere.
    # The list marker is a dash, a star or a plus.
    if ($sec -ceq 'RENAMED' -and $l -cmatch '^[-*+] FROM:') {
      $from = ($l -creplace '^[-*+] FROM:[ \t]*`?### Requirement:[ \t]*', '') -creplace '[ \t]*`$', ''
    }
    elseif ($sec -ceq 'RENAMED' -and $l -cmatch '^[-*+] TO:') {
      $to = ($l -creplace '^[-*+] TO:[ \t]*`?### Requirement:[ \t]*', '') -creplace '[ \t]*`$', ''
      if ($from) { $out += [pscustomobject]@{ Section = 'RENAMED'; Name = $from; Stamp = $to } }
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
    if ($e.Section -ceq 'RENAMED' -and [string]::Equals($e.Stamp, $Name)) {
      # The first rename to the name decides, as in bin/espec.
      if (Get-ReqBlock $Main $e.Name) { return $e.Name }
      return ''
    }
  }
  return ''
}
# The delta renames the name to something else, so an ADDED requirement of that name is new:
# RENAMED applies first.
function Test-RenamedAway([object[]]$Entries, [string]$Name) {
  foreach ($e in $Entries) {
    if ($e.Section -ceq 'RENAMED' -and [string]::Equals($e.Name, $Name)) { return $true }
  }
  return $false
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
  if ($entries.Count -eq 0) {
    Add-Fail "${Label}: no ADDED, MODIFIED, REMOVED or RENAMED requirement to apply. Check the section headings and the '- FROM:' and '- TO:' lines"
    return
  }
  $changeName = Split-Path -Leaf $Change
  $before = $script:Fails
  foreach ($e in $entries) {
    $name = $e.Name
    if (-not (Test-Path -LiteralPath $main -PathType Leaf) -and $e.Section -cne 'ADDED') {
      Add-Fail "${Label}: $($e.Section) '$name' but espec/specs/$cap/spec.md does not exist (conflict)"; continue
    }
    switch -CaseSensitive ($e.Section) {
      'RENAMED' {
        if (-not (Get-ReqBlock $main $name) -and -not (Get-ReqBlock $main $e.Stamp)) { Add-Fail "${Label}: RENAMED FROM '$name' is not in the main spec (conflict)" }
      }
      'ADDED' {
        $mblock = Get-ReqBlock $main $name
        if ($mblock -and -not [string]::Equals($mblock, (Get-ReqBlock $Spec $name)) -and -not (Test-RenamedAway $entries $name)) {
          Add-Fail "${Label}: ADDED '$name' already exists in the main spec with different content (conflict)"
        }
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
        if ($e.Section -ceq 'MODIFIED' -and [string]::Equals($target, $name) -and [string]::Equals($mblock, (Get-ReqBlock $Spec $name))) { continue }
        $h = Get-BlockHash $mblock
        if (-not $e.Stamp) { Add-Fail "${Label}: $($e.Section) '$name' has no base stamp. Run: espec/bin/espec.ps1 stamp $changeName" }
        elseif ($e.Stamp -cne $h) { Add-Fail "${Label}: $($e.Section) '$name' changed in the main spec since the delta was written (base $($e.Stamp), now $h). Merge the new text into the delta, then run: espec/bin/espec.ps1 stamp $changeName --rebase" }
      }
    }
  }
  if ($script:Fails -eq $before) { Add-Pass "${Label}: applies to the main spec as it is today" }
}

function Invoke-Stamp([string[]]$Arguments) {
  $name = ''; $dir = $DefaultDir; $rebase = [bool]$Rebase; $refused = $false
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
  $specs = @(Get-SpecFiles $specDir)
  foreach ($s in $specs) {
    $label = Get-RelativePath $base $s.FullName
    $cap = Get-Capability $change $s.FullName
    $main = Join-Path $dir "espec/specs/$cap/spec.md"
    $entries = @(Get-DeltaEntries $s.FullName)
    $map = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([System.StringComparer]::Ordinal)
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
    # Write each stamp right under its heading and drop any older stamp in the same block. Every
    # other line stays as it is, its line ending too, and the file ends with a newline. Inside a
    # code fence no line is a heading or a stamp. A byte order mark the file starts with is kept.
    $text = [System.IO.File]::ReadAllText($s.FullName)
    $head = [System.IO.File]::ReadAllBytes($s.FullName)
    $mark = ($head.Length -ge 3 -and $head[0] -eq 0xEF -and $head[1] -eq 0xBB -and $head[2] -eq 0xBF)
    $parts = $text.Split([char]10)
    $count = $parts.Length
    if ($text.Length -eq 0 -or $text[$text.Length - 1] -eq [char]10) { $count-- }
    $out = New-Object System.Text.StringBuilder; $sec = ''; $inBlock = $false; $fence = ''
    for ($k = 0; $k -lt $count; $k++) {
      $line = $parts[$k]
      $t = $line
      if ($t.Length -gt 0 -and $t[$t.Length - 1] -eq [char]13) { $t = $t.Substring(0, $t.Length - 1) }
      $t = $t.TrimEnd(' ', "`t")
      $code = Test-Fenced $t ([ref]$fence)
      if (-not $code -and $t -cmatch '^## (.*)$') { $sec = $Matches[1] -creplace ' Requirements$', ''; $inBlock = $false }
      if (-not $code -and $t -cmatch '^### ') { $inBlock = $false }
      if (-not $code -and $inBlock -and $t -cmatch $StampPattern) { continue }
      [void]$out.Append($line).Append("`n")
      if (-not $code -and $t -cmatch '^### Requirement:' -and @('MODIFIED', 'REMOVED') -ccontains $sec) {
        $n = $t -creplace '^### Requirement:[ \t]*', ''
        if ($map.ContainsKey($n)) { [void]$out.Append("<!-- espec:base $($map[$n]) -->`n"); $inBlock = $true }
      }
    }
    [System.IO.File]::WriteAllText($s.FullName, $out.ToString(), (New-Object System.Text.UTF8Encoding $mark))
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
  $specs = @(Get-SpecFiles $specDir)
  if ($specs.Count -eq 0 -and (Get-YamlValue (Join-Path $Change '.espec.yaml') 'skip_specs') -ne 'true') {
    Write-Output '  - no delta specs yet (expected after the tech proposal)'
  }
  foreach ($s in $specs) { Test-Spec $s.FullName 'delta' (Get-RelativePath $base $s.FullName) }
  $synced = Get-YamlValue (Join-Path $Change '.espec.yaml') 'synced'
  if ($synced) {
    # espec sync applied the deltas: a removed requirement is expected to be gone from the main spec.
    if ($specs.Count -gt 0) { Write-Output "  - the deltas were applied to the main specs on $synced (espec sync): not compared again" }
  } elseif ((Get-YamlValue (Join-Path $Change '.espec.yaml') 'status') -cne 'cancelled') {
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
    $specs = @(Get-SpecFiles $base | Where-Object { (Get-RelativePath $base $_.FullName).Split('/').Count -ge 2 })
  }
  if ($specs.Count -eq 0) { Write-Output 'Main specs: none yet'; return }
  Write-Output 'Main specs:'
  $projectBase = (Resolve-Path -LiteralPath $Dir).Path
  foreach ($s in $specs) { Test-Spec $s.FullName 'main' (Get-RelativePath $projectBase $s.FullName) }
}

function Invoke-Validate([string[]]$Arguments) {
  $name = ''; $dir = $DefaultDir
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

# The Success metrics section of a feature.md, as espec/rules/feature-definition.md "Measuring success" defines it. Read-Metrics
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
  $otext = ''; $cont = ''; $on = $false; $inComment = $false; $block = $null
  foreach ($l in $Lines) {
    if ($l -cmatch '^## ') { $on = ($l.TrimEnd() -ceq '## Success metrics'); continue }
    if (-not $on) { continue }
    if ($inComment) { if ($l.Contains('-->')) { $inComment = $false }; continue }
    if ($l -cmatch '^[ \t]*<!--') { if (-not $l.Contains('-->')) { $inComment = $true }; continue }
    if ($l -cmatch '^[ \t]*$') { $cont = ''; continue }
    if ($l -cmatch '^### ') {
      $cont = ''; $h = $l.Substring(4).TrimEnd()
      # Fields keeps every line of the block in order, a key written twice included: the first one is read.
      $block = [pscustomobject]@{ Id = $h; Name = ''; Kind = '?'; Fields = (New-Object 'System.Collections.Generic.List[object]') }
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
      $fieldKey = $Matches[1]; $fieldValue = Get-TrimmedField $Matches[2]
      $block.Fields.Add([pscustomobject]@{ Key = $fieldKey; Value = $fieldValue })
      $cont = 'kv'; continue
    }
    if ($l -cmatch '^[ \t]*- ') { $cont = ''; continue }
    # A wrapped line continues the field above it.
    if ($cont -ceq 'kv') { $field = $block.Fields[$block.Fields.Count - 1]; $field.Value = $field.Value + ' ' + (Get-TrimmedField $l) }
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

function Get-MetricsField($Block, [string]$Key) {
  foreach ($f in $Block.Fields) { if ($f.Key -ceq $Key) { return [string]$f.Value } }
  return ''
}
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
  foreach ($f in $Block.Fields) { $parts += (ConvertTo-JsonText (Get-JsonKey $f.Key)) + ': ' + (ConvertTo-JsonText ([string]$f.Value)) }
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
    Add-Warning "feature.md: no '## Success metrics': nothing says how anyone will know it worked (espec/rules/feature-definition.md, Measuring success)"
  } elseif (-not (Test-HasMetricIds $Lines)) {
    Add-Warning "feature.md: '## Success metrics' has no '### SM-n' entries: an automation cannot read it after release (espec/rules/feature-definition.md, Measuring success)"
  } else {
    $p = @(Get-MetricsProblems (Read-Metrics $Lines) (Get-FlagRequired $Lines))
    if ($p.Count -eq 0) { Add-Pass 'feature.md: Success metrics can be read by an automation' }
    else { foreach ($x in $p) { Add-Fail "feature.md: Success metrics: $x" } }
  }
}

# The folder of an active or archived change, empty when there is none.
function Find-Change([string]$Dir, [string]$Name) {
  $active = Join-Path $Dir "espec/changes/$Name"
  if ($Name -cne 'archive' -and (Test-Path -LiteralPath $active -PathType Container)) { return $active }
  $archive = Join-Path $Dir 'espec/changes/archive'
  if (Test-Path -LiteralPath (Join-Path $archive $Name) -PathType Container) { return (Join-Path $archive $Name) }
  if (Test-Path -LiteralPath $archive -PathType Container) {
    # The folder is the date and the name, YYYY-MM-DD-<name>: the end of another name is not a match.
    $pattern = '^[0-9]{4}-[0-9]{2}-[0-9]{2}-' + [regex]::Escape($Name) + '$'
    $hit = @(Sort-Ordinal @(Get-ChildItem -LiteralPath $archive -Directory | Where-Object { $_.Name -cmatch $pattern }) 'Name')
    if ($hit.Count -gt 0) { return (Join-Path $archive $hit[0].Name) }
  }
  return ''
}

function Invoke-Metrics([string[]]$Arguments) {
  $name = ''; $dir = $DefaultDir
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

# Sets the name, url, branch or label that one "key: value" text gives.
function Set-RepoField($Entry, [string]$Text) {
  if ($Text.Trim() -match '^(name|url|branch|label):(.*)$') {
    $value = ($Matches[2] -replace '\s+#.*$', '').Trim() -replace '^["'']|["'']$', ''
    switch ($Matches[1]) { 'name' { $Entry.Name = $value } 'url' { $Entry.Url = $value } 'branch' { $Entry.Branch = $value } 'label' { $Entry.Label = $value } }
  }
}
# An entry written on one line, {name: a, url: b}.
function Set-RepoFields($Entry, [string]$Text) {
  $inner = ($Text -replace '\s+#.*$', '') -replace '^\s*\{|\}\s*$', ''
  foreach ($part in $inner.Split(',')) { Set-RepoField $Entry $part }
}
# Entries of the top-level $Key list in config.yaml (repos by default), as objects with Name, Url,
# Branch and Label. An entry is a block or is written in flow style, {name: a, url: b}.
function Get-ConfigRepos([string]$File, [string]$Key = 'repos') {
  $result = @()
  if (-not (Test-Path -LiteralPath $File)) { return $result }
  $inside = $false; $entry = $null
  foreach ($line in @(Get-Lines $File)) {
    if ($line -match "^${Key}:") {
      $inside = $true
      # The whole list on one line: [{name: a, url: b}, {name: c, url: d}].
      $parts = $line.Substring($Key.Length + 1).Split('}')
      for ($i = 0; $i -lt ($parts.Count - 1); $i++) {
        $one = [pscustomobject]@{ Name = ''; Url = ''; Branch = ''; Label = '' }
        Set-RepoFields $one ($parts[$i] -replace '^[^{]*\{', '')
        if ($one.Name -or $one.Url) { $result += $one }
      }
      continue
    }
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
    if ($text -match '^\s*\{') { Set-RepoFields $entry $text } else { Set-RepoField $entry $text }
  }
  if ($entry -and ($entry.Name -or $entry.Url)) { $result += $entry }
  return $result
}

# Runs a native command and returns its exit status and output. Windows PowerShell 5.1 turns native
# stderr into errors under ErrorActionPreference Stop, so the preference is relaxed for the call.
# Git writes file names as UTF-8: where the console reads another encoding (Windows), it is set to
# UTF-8 for the call, so a name that is not ASCII is read as it is.
function Invoke-Native([string]$Exe, [string[]]$NativeArgs) {
  $global:LASTEXITCODE = 0
  $saved = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
  $encoding = $null
  try {
    if ([Console]::OutputEncoding.CodePage -ne 65001) {
      $encoding = [Console]::OutputEncoding
      [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false
    }
  } catch { $encoding = $null }
  try { $out = & $Exe @NativeArgs 2>$null }
  finally {
    $ErrorActionPreference = $saved
    if ($null -ne $encoding) { try { [Console]::OutputEncoding = $encoding } catch { $encoding = $null } }
  }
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
  $dir = $DefaultDir; $pull = -not $NoPull; $failed = $false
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
  New-Folder (Join-Path $dir 'repos')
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

# ---------------------------------------------------------------- .espec.yaml writing

# Set a top-level scalar, in the line that holds it or in a new last line. Every other line stays
# as it is, and the file ends with one newline.
function Set-YamlValue([string]$File, [string]$Key, [string]$Value) {
  $path = (Resolve-Path -LiteralPath $File).Path
  $text = [System.IO.File]::ReadAllText($path)
  $lines = New-Object 'System.Collections.Generic.List[string]'
  if ($text.Length -gt 0) {
    $parts = $text.Split([char]10)
    $n = $parts.Length
    if ($text[$text.Length - 1] -eq [char]10) { $n-- }
    for ($i = 0; $i -lt $n; $i++) { $lines.Add($parts[$i]) }
  }
  $done = $false
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if (-not $done -and $lines[$i].StartsWith($Key + ':', [System.StringComparison]::Ordinal)) { $lines[$i] = "${Key}: $Value"; $done = $true }
  }
  if (-not $done) { $lines.Add("${Key}: $Value") }
  [System.IO.File]::WriteAllText($path, (($lines.ToArray() -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding $false))
}

# ---------------------------------------------------------------- sync (archive: apply the deltas)

function Get-ReqName([string]$Line) { return ($Line -creplace '^### Requirement:[ \t]*', '').TrimEnd(' ', "`t") }
function Test-Blank([string]$Line) { return ($Line -cnotmatch '[^ \t]') }
# A part of a spec with its lines as they are: a segment of the main spec (Type raw or req) or a
# requirement of the delta (Type is its section). Last counts the lines up to the last one that is
# not blank: what follows it is the blank space before the next part.
function New-SyncPart([string]$Type, [string]$Line, [string]$Name) {
  $part = [pscustomobject]@{ Type = $Type; Name = $Name; Del = $false; Repl = $null; Last = 0; Lines = (New-Object 'System.Collections.Generic.List[string]') }
  Add-SyncLine $part $Line
  return $part
}
function Add-SyncLine($Part, [string]$Line) {
  $Part.Lines.Add($Line)
  if (-not (Test-Blank $Line)) { $Part.Last = $Part.Lines.Count }
}
# The text of a part without the blanks at the end of its lines: how two requirements are compared.
function Get-SyncText($Part) {
  $lines = New-Object 'System.Collections.Generic.List[string]'
  for ($k = 0; $k -lt $Part.Last; $k++) { $lines.Add($Part.Lines[$k].TrimEnd(' ', "`t")) }
  return ($lines.ToArray() -join "`n")
}
# The index of the requirement of that name that is still in the main spec, -1 when there is none.
function Find-SyncSegment($Segments, [string]$Name) {
  for ($i = 0; $i -lt $Segments.Count; $i++) {
    $s = $Segments[$i]
    if ($s.Type -ceq 'req' -and -not $s.Del -and [string]::Equals($s.Name, $Name)) { return $i }
  }
  return -1
}
function Format-SyncLine([string]$What, [string]$Text) { return ('    {0,-9} {1}' -f $What, $Text) }
# The merged spec is written line by line. Blank lines are held back until a line follows them, so
# that none trails what was removed.
function Write-SyncHeld($Writer) {
  foreach ($held in $Writer.Held) { [void]$Writer.Text.Append($held).Append($Writer.Eol) }
  $Writer.Held.Clear()
}
function Write-SyncLine($Writer, [string]$Line) {
  if (Test-Blank $Line) { $Writer.Held.Add($Line); return }
  Write-SyncHeld $Writer
  [void]$Writer.Text.Append($Line).Append($Writer.Eol)
  $Writer.Printed = $true
}
function Add-SyncGap($Writer) { if ($Writer.Printed -and $Writer.Held.Count -eq 0) { $Writer.Held.Add('') } }
function Write-SyncPart($Writer, $Part) { for ($k = 0; $k -lt $Part.Last; $k++) { Write-SyncLine $Writer ($Part.Lines[$k]) } }
# The line ending a text is written with: CRLF when more than half of its lines end with it.
function Get-LineEnding([string]$Text) {
  if ($Text.Length -eq 0) { return "`n" }
  $parts = $Text.Split([char]10)
  $n = $parts.Length
  if ($Text[$Text.Length - 1] -eq [char]10) { $n-- }
  $crlf = 0
  for ($i = 0; $i -lt $n; $i++) {
    $l = $parts[$i]
    if ($l.Length -gt 0 -and $l[$l.Length - 1] -eq [char]13) { $crlf++ }
  }
  if (($crlf * 2) -gt $n) { return "`r`n" }
  return "`n"
}

# One delta applied to one main spec, as "Archive rules" in espec/rules/archive.md says: RENAMED,
# REMOVED, MODIFIED, ADDED, requirements matched by exact heading text. Delta and Main are the lines
# of the two files without their line endings, Main empty when the capability is new, and Eol is the
# line ending the merged spec is written with. Inside a code fence no line is a heading, a stamp or
# a FROM or TO line. Every line the delta does not touch goes out as it came in. Returns the merged
# spec as Text (empty on a conflict), one Report line per requirement and the number of Conflicts.
# The merged spec is the one bin/espec writes, byte for byte.
function Get-SyncPlan([string[]]$Delta, [string[]]$Main, [bool]$HasMain, [string]$Cap, [string]$Eol) {
  $sec = ''; $cur = $null; $inComment = $false; $from = ''; $fence = ''
  $purpose = New-Object 'System.Collections.Generic.List[string]'
  $reqs = New-Object 'System.Collections.Generic.List[object]'
  $renames = New-Object 'System.Collections.Generic.List[object]'
  foreach ($l in $Delta) {
    $code = Test-Fenced $l ([ref]$fence)
    if (-not $code -and $l -cmatch '^## ') {
      $sec = ($l.TrimEnd(' ', "`t") -creplace '^## ', '') -creplace ' Requirements$', ''
      $cur = $null; $inComment = $false; continue
    }
    if ($sec -ceq 'Purpose') {
      if ($inComment) { if ($l.Contains('-->')) { $inComment = $false }; continue }
      if (-not $code -and $l -cmatch '^[ \t]*<!--') { if (-not $l.Contains('-->')) { $inComment = $true }; continue }
      $purpose.Add($l); continue
    }
    if (-not $code -and $l -cmatch '^### Requirement:' -and @('ADDED', 'MODIFIED', 'REMOVED') -ccontains $sec) {
      $cur = New-SyncPart $sec ($l.TrimEnd(' ', "`t")) (Get-ReqName $l)
      $reqs.Add($cur); continue
    }
    if (-not $code -and ($l -cmatch '^### ' -or $l -cmatch '^# ')) { $cur = $null; continue }
    if ($sec -ceq 'RENAMED') {
      if ($code) { continue }
      if ($l -cmatch '^[-*+] FROM:') {
        $from = (($l -creplace '^[-*+] FROM:[ \t]*`?### Requirement:[ \t]*', '') -creplace '[ \t]*`[ \t]*$', '').TrimEnd(' ', "`t")
      }
      if ($l -cmatch '^[-*+] TO:') {
        $to = (($l -creplace '^[-*+] TO:[ \t]*`?### Requirement:[ \t]*', '') -creplace '[ \t]*`[ \t]*$', '').TrimEnd(' ', "`t")
        if ($from.Length -gt 0) { $renames.Add([pscustomobject]@{ From = $from; To = $to }) }
        $from = ''
      }
      continue
    }
    if ($null -ne $cur) {
      if (-not $code -and $l -cmatch '^[ \t]*<!-- espec:base [0-9a-f]+ -->[ \t]*$') { continue }
      Add-SyncLine $cur $l
    }
  }
  $segs = New-Object 'System.Collections.Generic.List[object]'
  if ($HasMain) {
    $fence = ''
    foreach ($l in $Main) {
      $code = Test-Fenced $l ([ref]$fence)
      $last = $null
      if ($segs.Count -gt 0) { $last = $segs[$segs.Count - 1] }
      if (-not $code -and $l -cmatch '^### Requirement:') { $segs.Add((New-SyncPart 'req' $l (Get-ReqName $l))); continue }
      if (-not $code -and ($l -cmatch '^### ' -or $l -cmatch '^## ' -or $l -cmatch '^# ') -and $null -ne $last -and $last.Type -ceq 'req') {
        $segs.Add((New-SyncPart 'raw' $l '')); continue
      }
      if ($null -eq $last) { $segs.Add((New-SyncPart 'raw' $l '')); continue }
      Add-SyncLine $last $l
    }
  }
  $report = New-Object 'System.Collections.Generic.List[string]'
  $conflicts = 0
  if (-not $HasMain) {
    # A new capability: the title comes from its folder, the purpose from the delta.
    $first = 0
    while ($first -lt $purpose.Count -and (Test-Blank ($purpose[$first]))) { $first++ }
    $lastLine = $purpose.Count - 1
    while ($lastLine -ge $first -and (Test-Blank ($purpose[$lastLine]))) { $lastLine-- }
    $words = @($Cap.Split([char]'-') | ForEach-Object { if ($_ -cmatch '^[a-z]') { $_.Substring(0, 1).ToUpperInvariant() + $_.Substring(1) } else { $_ } })
    $title = $words -join ' '
    $top = New-SyncPart 'raw' ('# ' + $title + ' Specification') ''
    Add-SyncLine $top ''; Add-SyncLine $top '## Purpose'; Add-SyncLine $top ''
    if ($lastLine -lt $first) {
      Add-SyncLine $top 'TBD'
      $report.Add((Format-SyncLine 'warning' 'the delta has no ## Purpose: the new spec says TBD'))
    }
    for ($i = $first; $i -le $lastLine; $i++) { Add-SyncLine $top ($purpose[$i]) }
    Add-SyncLine $top ''; Add-SyncLine $top '## Requirements'
    $segs.Clear()
    $segs.Add($top)
  }
  # New requirements go after the last one the main spec holds today.
  $lastReq = -1
  for ($i = 0; $i -lt $segs.Count; $i++) { if ($segs[$i].Type -ceq 'req') { $lastReq = $i } }
  if ($lastReq -lt 0) { $lastReq = $segs.Count - 1 }
  foreach ($r in $renames) {
    $i = Find-SyncSegment $segs $r.From
    if ($i -ge 0) {
      $s = $segs[$i]; $s.Name = $r.To
      $s.Lines[0] = '### Requirement: ' + $r.To
      $report.Add((Format-SyncLine 'renamed' ($r.From + ' -> ' + $r.To)))
    }
    elseif ((Find-SyncSegment $segs $r.To) -ge 0) { $report.Add((Format-SyncLine 'unchanged' ($r.To + ' (already renamed)'))) }
    else { $report.Add((Format-SyncLine 'conflict' ("RENAMED FROM '" + $r.From + "' is not in the main spec"))); $conflicts++ }
  }
  foreach ($d in $reqs) {
    if ($d.Type -cne 'REMOVED') { continue }
    $i = Find-SyncSegment $segs $d.Name
    if ($i -ge 0) { $segs[$i].Del = $true; $report.Add((Format-SyncLine 'removed' $d.Name)) }
    else { $report.Add((Format-SyncLine 'conflict' ("REMOVED '" + $d.Name + "' is not in the main spec"))); $conflicts++ }
  }
  foreach ($d in $reqs) {
    if ($d.Type -cne 'MODIFIED') { continue }
    $i = Find-SyncSegment $segs $d.Name
    if ($i -lt 0) { $report.Add((Format-SyncLine 'conflict' ("MODIFIED '" + $d.Name + "' is not in the main spec"))); $conflicts++; continue }
    $s = $segs[$i]
    if ([string]::Equals((Get-SyncText $s), (Get-SyncText $d))) { $report.Add((Format-SyncLine 'unchanged' $d.Name)) }
    else { $s.Repl = $d; $report.Add((Format-SyncLine 'modified' $d.Name)) }
  }
  $added = New-Object 'System.Collections.Generic.List[object]'
  foreach ($d in $reqs) {
    if ($d.Type -cne 'ADDED') { continue }
    $i = Find-SyncSegment $segs $d.Name
    if ($i -lt 0) { $added.Add($d); $report.Add((Format-SyncLine 'added' $d.Name)); continue }
    $s = $segs[$i]
    if ([string]::Equals((Get-SyncText $s), (Get-SyncText $d))) { $report.Add((Format-SyncLine 'unchanged' ($d.Name + ' (already there)'))) }
    else { $report.Add((Format-SyncLine 'conflict' ("ADDED '" + $d.Name + "' already exists in the main spec with different content"))); $conflicts++ }
  }
  $left = $added.Count
  foreach ($s in $segs) { if ($s.Type -ceq 'req' -and -not $s.Del) { $left++ } }
  if ($left -eq 0) { $report.Add((Format-SyncLine 'warning' 'no requirement is left: delete the folder of the capability when it is gone')) }
  $text = ''
  if ($conflicts -eq 0) {
    # A blank line is put only where something was added, or where what stood there was removed.
    $writer = [pscustomobject]@{ Text = (New-Object System.Text.StringBuilder); Held = (New-Object 'System.Collections.Generic.List[string]'); Printed = $false; Eol = $Eol }
    $need = $false
    for ($i = 0; $i -lt $segs.Count; $i++) {
      $s = $segs[$i]
      if ($s.Del) { $need = $true }
      else {
        if ($need) { Add-SyncGap $writer }
        $need = $false
        if ($null -ne $s.Repl) { Write-SyncPart $writer $s.Repl } else { Write-SyncPart $writer $s }
      }
      if ($i -eq $lastReq) {
        foreach ($a in $added) { Add-SyncGap $writer; Write-SyncPart $writer $a; $need = $true }
      }
      if (-not $s.Del) { for ($k = $s.Last; $k -lt $s.Lines.Count; $k++) { Write-SyncLine $writer ($s.Lines[$k]) } }
    }
    if (-not $need) { Write-SyncHeld $writer }
    $text = $writer.Text.ToString()
  }
  return [pscustomobject]@{ Text = $text; Report = $report.ToArray(); Conflicts = $conflicts }
}

function Invoke-Sync([string[]]$Arguments) {
  $name = ''; $dir = $DefaultDir; $dry = $false
  foreach ($a in $Arguments) {
    if ($a -eq '--dry-run') { $dry = $true }
    elseif ($a -like '-*') { Fail "unknown option: $a" }
    elseif (-not $name) { $name = $a }
    else { $dir = $a }
  }
  if (-not $name) { Fail 'usage: espec.ps1 sync <change-name> [--dry-run] [dir]' }
  Require-Project $dir
  $change = Join-Path $dir "espec/changes/$name"
  if (-not (Test-Path -LiteralPath $change -PathType Container)) { Fail "change not found: $change" }
  $meta = Join-Path $change '.espec.yaml'
  if (-not (Test-Path -LiteralPath $meta -PathType Leaf)) { Fail "$name has no .espec.yaml, where sync records that it ran: nothing written" }
  if ((Get-YamlValue $meta 'status') -ceq 'cancelled') { Fail "$name is cancelled: its deltas are never applied" }
  $synced = Get-YamlValue $meta 'synced'
  if ($synced) { Write-Output "$name was already synced on ${synced}: nothing to do."; return }
  $base = (Resolve-Path -LiteralPath $change).Path
  $specDir = Join-Path $change 'specs'
  $specs = @(Get-SpecFiles $specDir)
  if ($specs.Count -eq 0) { Write-Output "$name has no delta specs: nothing to sync."; return }
  Write-Output "Sync: $name"
  # The conflicts espec validate reports stop the sync before anything is planned.
  foreach ($s in $specs) {
    $label = Get-RelativePath $base $s.FullName
    Test-Spec $s.FullName 'delta' $label
    Test-DeltaBase $change $s.FullName $dir $label
  }
  $stop = 'Conflicts: nothing written. Fix them (espec/rules/archive.md, Archive rules), then run sync again.'
  if ($script:Fails -gt 0) { Write-Output ''; Write-Output $stop; exit 1 }
  # Plan every main spec in memory, check each one, and only then write.
  $plans = @(); $said = @()
  foreach ($s in $specs) {
    $cap = Get-Capability $change $s.FullName
    $label = "espec/specs/$cap/spec.md"
    $main = Join-Path $dir $label
    $hasMain = Test-Path -LiteralPath $main -PathType Leaf
    if ($hasMain) { Write-Output "  $label" } else { Write-Output "  $label (new capability)" }
    # A main spec saved with CRLF keeps it, for the lines the delta brings too, and one that starts
    # with a byte order mark keeps that.
    $mainLines = @(); $eol = "`n"; $mark = $false
    if ($hasMain) {
      $mainPath = (Resolve-Path -LiteralPath $main).Path
      $mainText = [System.IO.File]::ReadAllText($mainPath)
      $mainLines = @(Split-TextLines $mainText)
      $eol = Get-LineEnding $mainText
      $head = [System.IO.File]::ReadAllBytes($mainPath)
      $mark = ($head.Length -ge 3 -and $head[0] -eq 0xEF -and $head[1] -eq 0xBB -and $head[2] -eq 0xBF)
    }
    $plan = Get-SyncPlan @(Get-TextLines $s.FullName) $mainLines $hasMain $cap $eol
    if ($plan.Conflicts -gt 0) { $script:Fails++ }
    foreach ($line in $plan.Report) { Write-Output $line; $said += $line }
    $plans += [pscustomobject]@{ Cap = $cap; Text = $plan.Text; Mark = $mark }
    if ($script:Fails -gt 0) { continue }
    $merged = @(Split-TextLines $plan.Text)
    foreach ($p in @(Get-SpecProblems $merged 'main')) { Add-Fail "$label after the sync: $p" }
    # The result against the plan: what was added or modified is there as written, what was removed is gone.
    foreach ($e in @(Get-DeltaEntries $s.FullName)) {
      if ($e.Section -ceq 'REMOVED') {
        if (Get-ReqBlockFromLines $merged $e.Name) { Add-Fail "$label after the sync: '$($e.Name)' is still there" }
      } elseif ($e.Section -ceq 'RENAMED') {
        if (-not (Get-ReqBlockFromLines $merged $e.Stamp)) { Add-Fail "$label after the sync: '$($e.Stamp)' is missing" }
      } elseif (-not [string]::Equals((Get-ReqBlockFromLines $merged $e.Name), (Get-ReqBlock $s.FullName $e.Name))) {
        Add-Fail "$label after the sync: '$($e.Name)' is not the text of the delta"
      }
    }
  }
  if ($script:Fails -gt 0) { Write-Output ''; Write-Output $stop; exit 1 }
  $count = @{ added = 0; modified = 0; removed = 0; renamed = 0 }
  foreach ($line in $said) {
    $what = ($line.Trim() -split '[ \t]+')[0]
    if ($count.ContainsKey($what)) { $count[$what] = $count[$what] + 1 }
  }
  Write-Output ''
  Write-Output "$($specs.Count) spec(s): $($count['added']) added, $($count['modified']) modified, $($count['removed']) removed, $($count['renamed']) renamed."
  if ($dry) { Write-Output 'Dry run: nothing written.'; return }
  foreach ($p in $plans) {
    $folder = Join-Path $dir "espec/specs/$($p.Cap)"
    New-Folder $folder
    [System.IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $folder).Path 'spec.md'), $p.Text, (New-Object System.Text.UTF8Encoding $p.Mark))
  }
  Set-YamlValue $meta 'synced' ((Get-Date).ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture))
  Write-Output 'Written, and recorded as synced in .espec.yaml. Read the diff of espec/specs/ before you archive.'
}

# ---------------------------------------------------------------- health (process health counts)

function Test-IsoDate([string]$Text) { return ($Text -cmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') }
# The whole number a text starts with, 0 when it starts with none.
function ConvertTo-Number([string]$Text) {
  if ($Text -cmatch '^[ \t]*([+-]?[0-9]+)') { return [int]$Matches[1] }
  return 0
}
function Get-TextPart([string]$Text, [int]$Start, [int]$Length) {
  if ($Start -ge $Text.Length) { return '' }
  return $Text.Substring($Start, [Math]::Min($Length, $Text.Length - $Start))
}
# A number without what follows its decimal point.
function Get-Whole([double]$Number) { return [int][Math]::Truncate($Number) }
# A day number for a YYYY-MM-DD date: two dates are subtracted to count the days between them.
function Get-DayNumber([string]$Date) {
  $y = ConvertTo-Number (Get-TextPart $Date 0 4)
  $m = ConvertTo-Number (Get-TextPart $Date 5 2)
  $d = ConvertTo-Number (Get-TextPart $Date 8 2)
  $a = Get-Whole ((14 - $m) / 12)
  $yy = $y + 4800 - $a
  $mm = $m + 12 * $a - 3
  return $d + (Get-Whole ((153 * $mm + 2) / 5)) + 365 * $yy + (Get-Whole ($yy / 4)) - (Get-Whole ($yy / 100)) + (Get-Whole ($yy / 400))
}
function Test-InWindow([string]$Date, [string]$Since) { return ($Since.Length -eq 0 -or [string]::CompareOrdinal($Date, $Since) -ge 0) }
# The middle of a list of day counts, "-" when it is empty.
function Get-Median($Values) {
  $v = [int[]]@($Values)
  $n = $v.Length
  if ($n -eq 0) { return '-' }
  [Array]::Sort($v)
  if ($n % 2 -eq 1) { return [string]$v[($n - 1) / 2] }
  $sum = $v[$n / 2 - 1] + $v[$n / 2]
  if ($sum % 2 -eq 0) { return [string]($sum / 2) }
  return ($sum / 2).ToString('0.0', [System.Globalization.CultureInfo]::InvariantCulture)
}
# A value of a .espec.yaml line without its trailing comment, the blanks around it or the quotes around it.
function Get-CleanValue([string]$Value) {
  $v = ($Value -replace '[ \t]+#.*$', '').TrimStart(' ', "`t").TrimEnd(' ', "`t", "`r")
  return ($v -replace '^["'']|["'']$', '')
}
# The top-level keys of one .espec.yaml, the last value when a key is written twice. Nothing when
# the file has no line.
function Read-HealthFields([string]$File) {
  $lines = @(Get-TextLines $File)
  if ($lines.Count -eq 0) { return $null }
  $fields = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([System.StringComparer]::Ordinal)
  foreach ($l in $lines) {
    if ($l -cmatch '^([A-Za-z_]+):(.*)$') { $k = $Matches[1]; $v = Get-CleanValue $Matches[2]; $fields[$k] = $v }
  }
  return $fields
}
function Get-HealthField($Fields, [string]$Key) {
  if ($Fields.ContainsKey($Key)) { return [string]$Fields[$Key] }
  return ''
}

# The Process health table of "Measuring the process" in espec/rules/archive-clean.md, counted from
# the .espec.yaml files, archived and active. The last commit that touched the folder of an active
# change says when it last moved. Same table and same numbers as bin/espec.
function Invoke-Health([string[]]$Arguments) {
  $dir = $DefaultDir; $since = ''; $why = ''; $i = 0
  while ($i -lt $Arguments.Count) {
    $a = $Arguments[$i]
    if ($a -eq '--since') {
      if (($i + 1) -ge $Arguments.Count) { Fail '--since needs a date' }
      $since = $Arguments[$i + 1]; $i += 2
    }
    elseif ($a -like '--since=*') { $since = $a -replace '^--since=', ''; $i++ }
    elseif ($a -like '-*') { Fail "unknown option: $a" }
    else { $dir = $a; $i++ }
  }
  Require-Project $dir
  $today = (Get-Date).ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
  $archiveDir = Join-Path $dir 'espec/changes/archive'
  $archived = @()
  if (Test-Path -LiteralPath $archiveDir -PathType Container) { $archived = @(Sort-Ordinal @(Get-ChildItem -LiteralPath $archiveDir -Directory) 'Name') }
  $active = @(Get-ChangeDirs $dir)
  if ($since) {
    if ($since -cnotmatch '^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$') { Fail "--since takes a date as YYYY-MM-DD: $since" }
  } else {
    # Since the previous archive-clean report: the latest one dated before today.
    foreach ($d in $archived) {
      if ($d.Name -cnotmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}-archive-clean') { continue }
      $date = $d.Name.Substring(0, 10)
      if ([string]::CompareOrdinal($date, $today) -lt 0 -and ($since.Length -eq 0 -or [string]::CompareOrdinal($date, $since) -gt 0)) { $since = $date }
    }
    if ($since) { $why = ' (the previous archive-clean report)' }
  }
  $moved = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([System.StringComparer]::Ordinal)
  if ((Get-Command git -ErrorAction SilentlyContinue) -and (Invoke-Git @('-C', $dir, 'rev-parse', '--is-inside-work-tree')).Ok) {
    foreach ($c in $active) {
      $last = (Invoke-Git @('-C', $dir, 'log', '-1', '--date=short', '--format=%cd', '--', "espec/changes/$($c.Name)")).Out
      if ($last) { $moved[$c.Name] = $last }
    }
  }
  if ($since) { Write-Output "Process health: $dir, since $since$why" } else { Write-Output "Process health: $dir, since the first change" }
  Write-Output ''
  $records = @()
  foreach ($d in $archived) {
    $file = Join-Path $d.FullName '.espec.yaml'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { continue }
    $fields = Read-HealthFields $file
    if ($null -ne $fields) { $records += [pscustomobject]@{ Name = $d.Name; Archived = $true; Fields = $fields } }
  }
  foreach ($d in $active) {
    $file = Join-Path $d.FullName '.espec.yaml'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { continue }
    $fields = Read-HealthFields $file
    if ($null -ne $fields) { $records += [pscustomobject]@{ Name = $d.Name; Archived = $false; Fields = $fields } }
  }
  $archivedCount = 0; $features = 0; $bugs = 0; $standard = 0; $small = 0; $urgent = 0; $late = 0
  $noAcceptance = 0; $openTasks = 0; $noSync = 0; $overdue = 0; $notLive = 0; $oldest = ''; $cancelled = 0; $stale = 0
  $outcome = @{ 'met' = 0; 'partly met' = 0; 'not met' = 0; 'not measured' = 0 }
  $staleBy = New-Object 'System.Collections.Generic.Dictionary[string,int]' ([System.StringComparer]::Ordinal)
  $steps = @('defined', 'proposed', 'approved', 'implemented', 'archived')
  $days = @{ 'lead' = (New-Object 'System.Collections.Generic.List[int]') }
  foreach ($step in $steps) { $days[$step] = New-Object 'System.Collections.Generic.List[int]' }
  foreach ($r in $records) {
    $f = $r.Fields; $name = $r.Name
    $st = Get-HealthField $f 'status'; $lane = Get-HealthField $f 'lane'; $due = Get-HealthField $f 'catch_up_by'
    if (-not $r.Archived) {
      if ($lane -ceq 'urgent' -and (Test-IsoDate $due) -and [string]::CompareOrdinal($today, $due) -gt 0) { $late++ }
      $last = ''
      if ($moved.ContainsKey($name)) { $last = $moved[$name] }
      if ((Test-IsoDate $last) -and ((Get-DayNumber $today) - (Get-DayNumber $last)) -gt 30) {
        $stale++
        if ($staleBy.ContainsKey($st)) { $staleBy[$st] = $staleBy[$st] + 1 } else { $staleBy[$st] = 1 }
      }
      continue
    }
    # The day it was archived: the line in .espec.yaml, or the date the folder name starts with.
    $when = Get-HealthField $f 'archived'
    if (-not (Test-IsoDate $when)) { $when = Get-TextPart $name 0 10 }
    if (-not (Test-IsoDate $when)) { $when = '' }
    if ($st -ceq 'cancelled') {
      $on = Get-HealthField $f 'cancelled'
      if (-not (Test-IsoDate $on)) { $on = $when }
      if (Test-InWindow $on $since) { $cancelled++ }
      continue
    }
    if (@('pending', 'partial', 'withdrawn') -ccontains (Get-HealthField $f 'rollout')) {
      $notLive++
      if ($oldest.Length -eq 0 -or [string]::CompareOrdinal($name, $oldest) -lt 0) { $oldest = $name }
    }
    $reviewDue = Get-HealthField $f 'metrics_review_due'; $reviewed = Get-HealthField $f 'metrics_reviewed'
    if ((Test-IsoDate $reviewDue) -and [string]::CompareOrdinal($reviewDue, $today) -lt 0 -and $reviewed.Length -eq 0) { $overdue++ }
    if ((Test-IsoDate $reviewed) -and (Test-InWindow $reviewed $since)) {
      foreach ($m in [regex]::Matches((Get-HealthField $f 'metrics_outcome'), 'SM-[0-9]+ (partly met|not met|not measured|met)')) {
        $verdict = $m.Groups[1].Value
        $outcome[$verdict] = $outcome[$verdict] + 1
      }
    }
    if (-not (Test-InWindow $when $since)) { continue }
    $archivedCount++
    if ((Get-HealthField $f 'kind') -ceq 'bug') { $bugs++ } else { $features++ }
    if ($lane -ceq 'small') { $small++ } elseif ($lane -ceq 'urgent') { $urgent++ } else { $standard++ }
    $f['archived'] = $when
    $created = Get-HealthField $f 'created'
    if ((Test-IsoDate $when) -and (Test-IsoDate $created)) { $days['lead'].Add((Get-DayNumber $when) - (Get-DayNumber $created)) }
    $prev = $created
    foreach ($step in $steps) {
      $at = Get-HealthField $f $step
      if ((Test-IsoDate $prev) -and (Test-IsoDate $at)) { $days[$step].Add((Get-DayNumber $at) - (Get-DayNumber $prev)) }
      $prev = $at
    }
    if ($lane -ceq 'urgent' -and (Test-IsoDate $due) -and (Test-IsoDate $when) -and [string]::CompareOrdinal($when, $due) -gt 0) { $late++ }
    if ((Get-HealthField $f 'archived_without_acceptance').Length -gt 0) { $noAcceptance++ }
    if ((Get-HealthField $f 'archived_with_open_tasks').Length -gt 0) { $openTasks++ }
    if ((Get-HealthField $f 'archived_without_sync').Length -gt 0) { $noSync++ }
  }
  $medians = @($steps | ForEach-Object { Get-Median $days[$_] }) -join ', '
  $live = "$notLive"
  if ($notLive -gt 0) { $live = "$notLive ($oldest)" }
  $byStatus = @()
  foreach ($status in 'draft', 'defined', 'proposed', 'in-progress', 'implemented') {
    if ($staleBy.ContainsKey($status)) { $byStatus += "$status $($staleBy[$status])" }
  }
  $still = "$stale"
  if ($stale -gt 0) { $still = "$stale ($($byStatus -join ', '))" }
  Write-Output '| Measure | This report |'
  Write-Output '|---------|-------------|'
  Write-Output "| Changes archived (features, bugs) | $archivedCount ($features, $bugs) |"
  Write-Output "| By lane: standard, small, urgent | $standard, $small, $urgent |"
  Write-Output "| Median days from created to archived | $(Get-Median $days['lead']) |"
  Write-Output "| Median days to each step: defined, proposed, approved, implemented, archived | $medians |"
  Write-Output "| Urgent changes past their catch_up_by | $late |"
  Write-Output "| Archived without acceptance | $noAcceptance |"
  Write-Output "| Archived with open tasks | $openTasks |"
  Write-Output "| Archived without syncing their deltas | $noSync |"
  Write-Output '| Archived with deferred work and no follow-up | read each pull-request.md |'
  Write-Output "| Success metrics: met, partly met, not met, not measured | $($outcome['met']), $($outcome['partly met']), $($outcome['not met']), $($outcome['not measured']) |"
  Write-Output "| Metrics reviews overdue | $overdue |"
  Write-Output "| Changes not live for everyone yet (oldest) | $live |"
  Write-Output "| Changes cancelled | $cancelled |"
  Write-Output "| Active changes with no move in 30 days, by status | $still |"
}

# ---------------------------------------------------------------- ticket-diff (the ticket and feature.md)

# A line without the backslash a ticket system puts before a punctuation mark.
function Remove-MarkdownEscapes([string]$Text) {
  if ($Text.IndexOf([char]'\') -lt 0) { return $Text }
  $marks = '!"#$%&''()*+,-./:;<=>?@[\]^_`{|}~'
  $kept = New-Object System.Text.StringBuilder
  $n = $Text.Length
  for ($i = 0; $i -lt $n; $i++) {
    $c = $Text[$i]
    if ($c -eq [char]'\' -and $i -lt ($n - 1) -and $marks.IndexOf($Text[$i + 1]) -ge 0) { continue }
    [void]$kept.Append($c)
  }
  return $kept.ToString()
}
# A line with the entities a ticket system writes read back as characters, the ampersand last.
function Convert-Entities([string]$Text) {
  if ($Text.IndexOf([char]'&') -lt 0) { return $Text }
  $t = $Text.Replace('&nbsp;', ' ').Replace('&lt;', '<').Replace('&gt;', '>').Replace('&quot;', '"')
  return $t.Replace('&#39;', "'").Replace('&apos;', "'").Replace('&amp;', '&')
}
# A line without its comments, also a comment that runs over several lines: State.InComment says
# whether one is open when the line ends. An opening marker inside inline code is text. What a
# comment that never closes would hide is kept in State.Lost.
function Remove-Comments([string]$Text, $State) {
  $kept = New-Object System.Text.StringBuilder
  $n = $Text.Length; $i = 0; $tick = $false
  while ($i -lt $n) {
    if ($State.InComment) {
      $p = $Text.IndexOf('-->', $i, [System.StringComparison]::Ordinal)
      if ($p -lt 0) { $State.Lost.Add($Text.Substring($i)); return $kept.ToString() }
      $i = $p + 3; $State.InComment = $false; $State.Lost.Clear()
      continue
    }
    $c = $Text[$i]
    if ($c -eq [char]'`') { $tick = -not $tick }
    elseif (-not $tick -and ($n - $i) -ge 4 -and [string]::CompareOrdinal($Text, $i, '<!--', 0, 4) -eq 0) {
      $State.InComment = $true; $i += 4
      continue
    }
    [void]$kept.Append($c)
    $i++
  }
  return $kept.ToString()
}
# A line with plain spaces and straight quotes, no blanks around it and one space between words.
function Get-TidyLine([string]$Text) {
  $t = $Text.Replace([char]0x00A0, [char]' ').Replace([char]0x2018, [char]"'").Replace([char]0x2019, [char]"'")
  $t = $t.Replace([char]0x201C, [char]'"').Replace([char]0x201D, [char]'"')
  return [regex]::Replace($t.Trim(' ', "`t"), '[ \t]+', ' ')
}

# The comparison of "Feature definition format" in espec/rules/feature-definition.md: from the title
# down, without the header line and without what a ticket system changes on the way in and out. A
# paragraph becomes one line, a quote wrapped over several lines one quote, every list marker a
# dash, every table row its cells, and comments, blank lines, escapes before punctuation, entities,
# non-breaking spaces, curly quotes and a byte order mark go. A code fence is content as it stands.
# Same lines as bin/espec, so both CLIs give the same hash.
function Get-NormalisedLines([string]$File) {
  $out = New-Object 'System.Collections.Generic.List[string]'
  $state = [pscustomobject]@{ InComment = $false; Lost = (New-Object 'System.Collections.Generic.List[string]') }
  $cur = ''; $started = $false; $fence = ''; $header = $false; $quote = $false
  $ordinal = [System.StringComparison]::Ordinal
  foreach ($raw in @(Get-TextLines $File)) {
    if (-not $started) { if ($raw -cmatch '^# (Feature|Bug|Epic):') { $started = $true } else { continue } }
    $line = Get-TidyLine $raw
    if (-not $state.InComment -and ($line.StartsWith('```', $ordinal) -or $line.StartsWith('~~~', $ordinal))) {
      $mark = $line.Substring(0, 1)
      if ($fence.Length -eq 0) {
        if ($cur.Length -gt 0) { $out.Add($cur) }
        $cur = ''; $quote = $false
        $fence = $mark; $out.Add($line); continue
      }
      if ([string]::Equals($mark, $fence)) { $fence = ''; $out.Add($line); continue }
    }
    if ($fence.Length -gt 0) { $out.Add($line); continue }
    $line = Get-TidyLine (Remove-Comments $raw $state)
    $line = Convert-Entities (Remove-MarkdownEscapes $line)
    if ($line.Length -eq 0) {
      if (-not $state.InComment) {
        if ($cur.Length -gt 0) { $out.Add($cur) }
        $cur = ''; $quote = $false
      }
      continue
    }
    if (-not $header -and $line.StartsWith('**Ticket:**', $ordinal)) { $header = $true; continue }
    if ($line -cmatch '^#+ ') {
      if ($cur.Length -gt 0) { $out.Add($cur) }
      $cur = ''; $quote = $false
      $out.Add(($line -creplace ' #+$', '')); continue
    }
    if ($line.StartsWith('|', $ordinal)) {
      if ($cur.Length -gt 0) { $out.Add($cur) }
      $cur = ''; $quote = $false
      if ($line -cmatch '^[|: -]+$' -and $line.Contains('-')) { continue }
      $cells = $line.Split([char]'|')
      $row = '|'
      for ($i = 1; $i -lt $cells.Length; $i++) {
        $cell = $cells[$i].Trim(' ')
        if ($i -lt ($cells.Length - 1) -or $cell.Length -gt 0) { $row = $row + ' ' + $cell + ' |' }
      }
      $out.Add($row); continue
    }
    if ($line -cmatch '^[*+-] ') {
      if ($cur.Length -gt 0) { $out.Add($cur) }
      $quote = $false
      $cur = '- ' + $line.Substring(2); continue
    }
    if ($line -cmatch '^([0-9]+)[.)] ') {
      if ($cur.Length -gt 0) { $out.Add($cur) }
      $quote = $false
      $number = $Matches[1]
      $cur = $number + '. ' + $line.Substring($number.Length + 2); continue
    }
    if ($line.StartsWith('>', $ordinal)) {
      # A quote wrapped over several lines is one quote.
      $line = $line -creplace '^> ?', ''
      if ($line.Length -eq 0) {
        if ($cur.Length -gt 0) { $out.Add($cur) }
        $cur = ''; $quote = $false
        continue
      }
      if ($quote) { $cur = $cur + ' ' + $line }
      else {
        if ($cur.Length -gt 0) { $out.Add($cur) }
        $cur = '> ' + $line; $quote = $true
      }
      continue
    }
    if ($cur.Length -eq 0) { $cur = $line } else { $cur = $cur + ' ' + $line }
  }
  if ($cur.Length -gt 0) { $out.Add($cur) }
  # A comment that never closes hides nothing: what follows its marker is kept.
  if ($state.InComment) {
    foreach ($lost in $state.Lost) {
      $line = Get-TidyLine $lost
      if ($line.Length -gt 0) { $out.Add($line) }
    }
  }
  while ($out.Count -gt 0 -and $out[$out.Count - 1].Length -eq 0) { $out.RemoveAt($out.Count - 1) }
  return $out.ToArray()
}

# The lines First holds and Second does not, each as often as it is extra, in the order of First.
function Get-OnlyIn([string[]]$First, [string[]]$Second) {
  $seen = New-Object 'System.Collections.Generic.Dictionary[string,int]' ([System.StringComparer]::Ordinal)
  foreach ($l in $Second) { if ($seen.ContainsKey($l)) { $seen[$l] = $seen[$l] + 1 } else { $seen[$l] = 1 } }
  $only = New-Object 'System.Collections.Generic.List[string]'
  foreach ($l in $First) { if ($seen.ContainsKey($l) -and $seen[$l] -gt 0) { $seen[$l] = $seen[$l] - 1 } else { $only.Add($l) } }
  return $only.ToArray()
}

function Invoke-TicketDiff([string[]]$Arguments) {
  $name = ''; $file = ''; $dir = $DefaultDir; $record = $false
  foreach ($a in $Arguments) {
    if ($a -eq '--record') { $record = $true }
    elseif ($a -like '-*') { Fail "unknown option: $a" }
    elseif (-not $name) { $name = $a }
    elseif (-not $file) { $file = $a }
    else { $dir = $a }
  }
  if (-not $name -or -not $file) { Fail 'usage: espec.ps1 ticket-diff <change-name> <file with the ticket text> [--record] [dir]' }
  Require-Project $dir
  $c = Find-Change $dir $name
  if (-not $c) { Fail "change not found: $name (looked in espec/changes and espec/changes/archive)" }
  $f = Join-Path $c 'feature.md'
  if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { Fail "$c has no feature.md" }
  if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { Fail "no such file: $file" }
  $inTicket = @(Get-NormalisedLines $file)
  $inFile = @(Get-NormalisedLines $f)
  $none = "holds no definition: no line starts with '# Feature:', '# Bug:' or '# Epic:'"
  if ($inTicket.Count -eq 0) { Fail "$file $none" }
  if ($inFile.Count -eq 0) { Fail "$f $none" }
  $ha = Get-BlockHash ($inTicket -join "`n")
  $hb = Get-BlockHash ($inFile -join "`n")
  $meta = Join-Path $c '.espec.yaml'
  $rec = Get-YamlValue $meta 'ticket_hash'
  if ($ha -ceq $hb) {
    if ($record) {
      if (-not (Test-Path -LiteralPath $meta -PathType Leaf)) { Fail "$c has no .espec.yaml to record the hash in" }
      Set-YamlValue $meta 'ticket_hash' $ha
      Write-Output "same: the ticket and feature.md say the same. Recorded as ticket_hash: $ha"
    } else {
      Write-Output "same: the ticket and feature.md say the same ($ha)"
    }
    return
  }
  if ($record) { Fail 'the ticket and feature.md differ: nothing recorded. Make them the same first' }
  # The lines one side holds and the other does not, in the order of the side that holds them.
  $onlyTicket = @(Get-OnlyIn $inTicket $inFile)
  $onlyFile = @(Get-OnlyIn $inFile $inTicket)
  if ($onlyTicket.Count -eq 0 -and $onlyFile.Count -eq 0) {
    Write-Output 'differs: the ticket and feature.md hold the same lines in a different order. The first line out of place:'
    for ($i = 0; $i -lt $inTicket.Count; $i++) {
      $other = ''
      if ($i -lt $inFile.Count) { $other = $inFile[$i] }
      if (-not [string]::Equals($inTicket[$i], $other)) {
        Write-Output "  ticket> $($inTicket[$i])"
        Write-Output "  file>   $other"
        break
      }
    }
  } else {
    Write-Output "differs: $($onlyTicket.Count) line(s) only in the ticket, $($onlyFile.Count) only in feature.md"
    foreach ($l in $onlyTicket) { Write-Output "  ticket> $l" }
    foreach ($l in $onlyFile) { Write-Output "  file>   $l" }
  }
  if ($rec) {
    if ($ha -cne $rec -and $hb -cne $rec) { $which = 'both changed' }
    elseif ($ha -cne $rec) { $which = 'the ticket changed, feature.md did not' }
    else { $which = 'feature.md changed, the ticket did not' }
    Write-Output "since the hash was recorded ($rec): $which"
  }
  exit 1
}

# ---------------------------------------------------------------- pr-check (the pull request)

# Some line matches the regular expression.
function Test-AnyLine([string[]]$Lines, [string]$Pattern) { return (@($Lines | Where-Object { $_ -cmatch $Pattern }).Count -gt 0) }
# Some file is inside a change folder, active or archived. A file dropped straight under
# espec/changes/ or espec/changes/archive/ is not a change.
function Test-TouchesChange([string[]]$Files) {
  foreach ($f in $Files) {
    $p = $f.Split([char]'/')
    if ($p.Length -ge 4 -and $p[0] -ceq 'espec' -and $p[1] -ceq 'changes' -and ($p[2] -cne 'archive' -or $p.Length -ge 5)) { return $true }
  }
  return $false
}
# A line of the description starts with "espec: no behaviour change", in either spelling and any
# case. A line inside an HTML comment, such as the hint of a pull request template, is not the
# author saying so: comments go first, also those that run over several lines.
function Test-NoBehaviourChange([string]$File) {
  $options = [System.Text.RegularExpressions.RegexOptions]'IgnoreCase, CultureInvariant'
  $ordinal = [System.StringComparison]::Ordinal
  $inComment = $false
  foreach ($raw in @(Get-Lines $File)) {
    $line = $raw; $kept = ''
    while ($true) {
      if ($inComment) {
        $p = $line.IndexOf('-->', $ordinal)
        if ($p -lt 0) { $line = ''; break }
        $line = $line.Substring($p + 3); $inComment = $false
      }
      $p = $line.IndexOf('<!--', $ordinal)
      if ($p -lt 0) { break }
      $kept = $kept + $line.Substring(0, $p); $line = $line.Substring($p + 4); $inComment = $true
    }
    if ([regex]::IsMatch(($kept + $line), '^[ \t\f\v]*espec:[ \t\f\v]*no behaviou?r change', $options)) { return $true }
  }
  return $false
}

# What CI checks on a pull request besides validate ("Archive rules" in espec/rules/archive.md and
# espec/rules/lanes.md): the main specs change only through an archive, an archive-clean or a
# baseline, and code travels with a change. It reads git and espec/config.yaml only, so any CI
# system can run it.
function Invoke-PrCheck([string[]]$Arguments) {
  $base = ''; $body = ''; $dir = $DefaultDir; $i = 0
  while ($i -lt $Arguments.Count) {
    $a = $Arguments[$i]
    if ($a -eq '--base' -or $a -eq '--body-file') {
      if (($i + 1) -ge $Arguments.Count) { Fail "$a needs a value" }
      if ($a -eq '--base') { $base = $Arguments[$i + 1] } else { $body = $Arguments[$i + 1] }
      $i += 2
    }
    elseif ($a -like '--base=*') { $base = $a -replace '^--base=', ''; $i++ }
    elseif ($a -like '--body-file=*') { $body = $a -replace '^--body-file=', ''; $i++ }
    elseif ($a -like '-*') { Fail "unknown option: $a" }
    else { $dir = $a; $i++ }
  }
  if (-not $base) { Fail 'usage: espec.ps1 pr-check --base <ref> [--body-file <file>] [dir]' }
  Require-Project $dir
  if ($body -and -not (Test-Path -LiteralPath $body -PathType Leaf)) { Fail "no such file: $body" }
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Fail 'git is not installed' }
  $range = $base + '...HEAD'
  # core.quotepath=false: git prints a name that is not ASCII as it is, not quoted and escaped.
  $diff = Invoke-Git @('-C', $dir, '-c', 'core.quotepath=false', 'diff', '--name-only', '--no-renames', '--relative', $range)
  if (-not $diff.Ok) { Fail "cannot compare HEAD with ${base}: fetch the base branch with its history first" }
  $changed = @($diff.Out -split "`n")
  $addedDeleted = @((Invoke-Git @('-C', $dir, '-c', 'core.quotepath=false', 'diff', '--name-only', '--no-renames', '--relative', '--diff-filter=AD', $range)).Out -split "`n")
  $addedModified = @((Invoke-Git @('-C', $dir, '-c', 'core.quotepath=false', 'diff', '--name-only', '--no-renames', '--relative', '--diff-filter=AM', $range)).Out -split "`n")
  Write-Output "espec pr-check: $dir (against $base)"
  # An archive adds a change folder under changes/archive/ and its revert removes one; a baseline
  # adds its report there; an archive-clean adds its report or appends to it. A rename is read as a
  # removal and an addition, so a spec moved out of espec/specs/ counts as changed.
  if (-not (Test-AnyLine $changed '^espec/specs/[^/]+/')) {
    Add-Pass 'the main specs did not change'
  } elseif ((Test-AnyLine $addedDeleted '^espec/changes/archive/[^/]+/(\.espec\.yaml|baseline\.md)$') -or
            (Test-AnyLine $addedModified '^espec/changes/archive/[^/]+/cleanup\.md$')) {
    Add-Pass 'the main specs changed with an archive, an archive-clean or a baseline'
  } else {
    $msg = 'espec/specs/ changed, but no change was archived, and no archive reverted, in this pull request. Main specs change only through /espec:archive, /espec:archive-clean and /espec:baseline: put behaviour changes in the delta specs under espec/changes/<change-name>/specs/'
    if ($env:GITHUB_ACTIONS -ceq 'true') { Write-Output "::error::$msg" }
    Add-Fail $msg
  }
  $mode = (Get-ConfigValue (Join-Path $dir 'espec/config.yaml') 'lanes' 'untracked_changes').ToLowerInvariant()
  if ($mode.Length -eq 0) { $mode = 'warn' }
  $code = @($changed | Where-Object { $_.Length -gt 0 -and $_ -cnotmatch '^(espec/|\.github/|\.claude/)|\.md$|(^|/)(\.gitignore|\.gitattributes|\.editorconfig|CODEOWNERS)$' })
  $msg = 'this pull request changes code and touches no change under espec/changes/. A behaviour change needs one (espec/rules/lanes.md). When it changes no behaviour, add a line to the description that starts with: espec: no behaviour change'
  if ($mode -ceq 'off') {
    Add-Pass 'lanes.untracked_changes is off: code that travels with no change is not checked'
  } elseif ($mode -ceq 'warn' -or $mode -ceq 'require') {
    if ($code.Count -eq 0) { Add-Pass 'no code changed' }
    elseif (Test-TouchesChange $changed) { Add-Pass 'the code travels with a change under espec/changes/' }
    elseif ($body -and (Test-NoBehaviourChange $body)) { Add-Pass 'the description says this pull request changes no behaviour' }
    elseif ($mode -ceq 'require') {
      if ($env:GITHUB_ACTIONS -ceq 'true') { Write-Output "::error::$msg" }
      Add-Fail $msg
    } else {
      if ($env:GITHUB_ACTIONS -ceq 'true') { Write-Output "::warning::$msg" }
      Add-Warning $msg
    }
  } else {
    Add-Fail "lanes.untracked_changes is '$mode' in espec/config.yaml: use warn, require or off"
  }
  Write-Output ''
  Write-Output "$($script:Checks) checks, $($script:Fails) failures"
  if ($script:Fails -gt 0) { exit 1 }
}

# ---------------------------------------------------------------- dispatch

$arguments = @($Rest)
$DefaultDir = Get-DefaultDir
if ($Help) { $Command = 'help' }
switch ($Command.ToLowerInvariant()) {
  'init'     { Invoke-Init (Get-FirstOrDot $arguments) }
  'update'   { Invoke-Update $arguments }
  'new'      { Invoke-New $arguments }
  'list'     { Invoke-List (Get-FirstOrHere $arguments) }
  'doctor'   { Invoke-Doctor (Get-FirstOrHere $arguments) }
  'validate' { Invoke-Validate $arguments }
  'metrics'  { Invoke-Metrics $arguments }
  'stamp'    { Invoke-Stamp $arguments }
  'sync'     { Invoke-Sync $arguments }
  'health'   { Invoke-Health $arguments }
  'ticket-diff' { Invoke-TicketDiff $arguments }
  'pr-check' { Invoke-PrCheck $arguments }
  'repos'    { Invoke-Repos $arguments }
  'version'  { Invoke-Version (Get-FirstOrHere $arguments) }
  '--version' { Invoke-Version (Get-FirstOrHere $arguments) }
  'help'     { Show-Usage }
  '--help'   { Show-Usage }
  default    { [Console]::Error.WriteLine($UsageText); Fail "unknown command: $Command" }
}
# Every command that reaches this point succeeded. Set the exit code explicitly, because
# $LASTEXITCODE otherwise keeps the value of the previous command or script.
exit 0
