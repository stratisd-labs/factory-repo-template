#Requires -Version 5.1
<#
.SYNOPSIS
  Orca Setup Script for this repo on Windows: set this file as the repo's Setup Script in Orca.

.DESCRIPTION
  Hands off to the factory's shared script, which copies node_modules, .env files and build
  caches from the main checkout into each new worktree. Windows version of worktree-setup.sh.
  Works on Windows PowerShell 5.1 and PowerShell 7.

  The factory's script is orca-worktree-setup.ps1 in %USERPROFILE%\bin. Set ORCA_FACTORY_BIN
  to look in another folder. If it isn't there, this prints a message and succeeds, so creating
  a worktree is never blocked.
#>
[CmdletBinding()]
param()

$bin = if ($env:ORCA_FACTORY_BIN) { $env:ORCA_FACTORY_BIN } else { Join-Path $HOME 'bin' }
$script = Join-Path $bin 'orca-worktree-setup.ps1'

if (-not (Test-Path -LiteralPath $script -PathType Leaf)) {
  [Console]::Error.WriteLine("worktree-setup: $script not found; skipping (install orca-software-factory to speed up worktrees)")
  exit 0
}

# Run it in this same PowerShell, so the Orca environment variables and the working folder carry over.
& $script
exit $LASTEXITCODE
