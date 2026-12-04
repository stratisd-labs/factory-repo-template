# Tests for scripts/worktree-setup.ps1: runs the factory's script when present, skips quietly when not.
. (Join-Path $PSScriptRoot 'helpers.ps1')

$handoff = Join-Path (Split-Path -Parent $PSScriptRoot) 'worktree-setup.ps1'

# A fake factory bin folder whose orca-worktree-setup.ps1 records its environment and exits with $FAKE_EXIT.
function New-FakeBin([string]$Dir) {
  New-Item -ItemType Directory -Path $Dir -Force | Out-Null
  [System.IO.File]::WriteAllText((Join-Path $Dir 'orca-worktree-setup.ps1'), @'
"ran with ORCA_ROOT_PATH=$env:ORCA_ROOT_PATH in $((Get-Location).Path)"
exit ([int]$env:FAKE_EXIT)
'@)
}

Test-Case 'runs the factory script when it is present and passes its success through' {
  $w = New-TestDir
  New-FakeBin (Join-Path $w 'bin')
  $r = Invoke-Script $handoff @() @{ ORCA_FACTORY_BIN = (Join-Path $w 'bin'); ORCA_ROOT_PATH = '/main'; FAKE_EXIT = '0' } $w
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  Assert-Match $r.Out 'ran with ORCA_ROOT_PATH=/main in ' 'the factory script ran with the Orca environment'
}

Test-Case 'passes the factory script failure through' {
  $w = New-TestDir
  New-FakeBin (Join-Path $w 'bin')
  $r = Invoke-Script $handoff @() @{ ORCA_FACTORY_BIN = (Join-Path $w 'bin'); FAKE_EXIT = '7' } $w
  Assert-Equal $r.ExitCode 7 'exit code'
}

Test-Case 'when the factory script is missing it prints a message and succeeds' {
  $w = New-TestDir
  $bin = Join-Path $w 'empty-bin'
  New-Item -ItemType Directory -Path $bin | Out-Null
  $r = Invoke-Script $handoff @() @{ ORCA_FACTORY_BIN = $bin } $w
  Assert-Equal $r.ExitCode 0 'exit code'
  Assert-Match $r.Err 'worktree-setup: .*orca-worktree-setup\.ps1 not found; skipping' 'message'
}

Test-Case 'looks in ~\bin by default' {
  $text = [System.IO.File]::ReadAllText($handoff)
  Assert-Match $text "Join-Path \`$HOME 'bin'" 'default bin folder'
  Assert-Match $text 'ORCA_FACTORY_BIN' 'override variable, same as the macOS hand-off'
}

Complete-Tests
