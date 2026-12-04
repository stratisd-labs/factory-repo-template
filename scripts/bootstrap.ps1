#Requires -Version 5.1
<#
.SYNOPSIS
  Install this project's skill plugins on this machine (Windows version of bootstrap.sh).

.DESCRIPTION
  Run once per clone, from anywhere in the repo:
    1. open `claude` in the repo and accept the trust prompt, then exit
    2. powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\bootstrap.ps1

  .claude/settings.json turns the plugins on for everyone; this downloads them.
  Safe to re-run: plugins already installed are skipped.
  Works on Windows PowerShell 5.1 and PowerShell 7.
#>
[CmdletBinding()]
param()

function Say([string]$Message) { Write-Output "bootstrap: $Message" }

function Die([string]$Message) {
  [Console]::Error.WriteLine("bootstrap: $Message")
  exit 1
}

# plugin@marketplace, and the GitHub repo of any marketplace that isn't built in.
$plugins = @(
  'mattpocock-skills@claude-plugins-official',
  'agent-skills@addy-agent-skills'
)
$marketplaceRepos = @{
  'addy-agent-skills' = 'addyosmani/agent-skills'
}
$windowsGuide = 'https://github.com/stratisd-labs/orca-software-factory/blob/main/docs/windows-setup.md'

# Native commands are checked through $LASTEXITCODE, not through the error preference,
# because Windows PowerShell 5.1 turns a native command's stderr into an error record.
$root = $null
if (Get-Command git -ErrorAction SilentlyContinue) {
  $root = & git rev-parse --show-toplevel 2>$null
  if ($LASTEXITCODE -ne 0) { $root = $null }
}
if (-not $root) { Die 'run this inside the repo' }
Set-Location -LiteralPath $root

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
  Die 'Claude Code not found: install it from https://code.claude.com'
}

$installed = ''
try { $installed = (& claude plugin list 2>$null | Out-String) } catch { $installed = '' }

foreach ($entry in $plugins) {
  $plugin = $entry.Substring(0, $entry.LastIndexOf('@'))
  $marketplace = $entry.Substring($entry.LastIndexOf('@') + 1)

  if ($installed -match [regex]::Escape($plugin)) {
    Say "already installed: $entry"
    continue
  }

  Say "installing $entry"
  & claude plugin install $entry --scope project
  if ($LASTEXITCODE -ne 0) {
    if (-not $marketplaceRepos.ContainsKey($marketplace)) { Die "could not install $entry" }
    $repo = $marketplaceRepos[$marketplace]
    Say "adding marketplace $repo, then retrying"
    & claude plugin marketplace add $repo
    & claude plugin install $entry --scope project
    if ($LASTEXITCODE -ne 0) { Die "could not install $entry" }
  }
}

Write-Output ''
try { & claude plugin list 2>$null } catch { }
Write-Output ''
Say 'done. If you use the Orca factory and these plugins are new on this machine,'
Say 'follow the factory''s Windows setup guide so the bots get them too:'
Say $windowsGuide
