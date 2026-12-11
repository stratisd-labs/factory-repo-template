# Tests for scripts/bootstrap.ps1 with a stubbed `claude` command.
. (Join-Path $PSScriptRoot 'helpers.ps1')

$bootstrap = Join-Path (Split-Path -Parent $PSScriptRoot) 'bootstrap.ps1'

# A fake `claude` on PATH. It logs every call to $STUB_STATE/calls and behaves like the real one:
#   plugin list                 prints $STUB_LIST plus every plugin installed during the run
#   plugin install <e> ...      fails if <e> is in $STUB_ALWAYS_FAIL, or if its marketplace is in
#                               $STUB_NEEDS_MARKETPLACE and `marketplace add` hasn't run yet
#   plugin marketplace add <r>  records that the marketplace was added
function New-ClaudeStub([string]$Dir) {
  New-Item -ItemType Directory -Path $Dir -Force | Out-Null
  $path = Join-Path $Dir 'claude'
  [System.IO.File]::WriteAllText($path, @'
#!/bin/sh
echo "$*" >> "$STUB_STATE/calls"
if [ "$1 $2" = "plugin list" ]; then
  printf '%s\n' "$STUB_LIST"
  [ -f "$STUB_STATE/installed" ] && cat "$STUB_STATE/installed"
  exit 0
fi
if [ "$1 $2" = "plugin install" ]; then
  entry="$3"
  for bad in $STUB_ALWAYS_FAIL; do [ "$bad" = "$entry" ] && exit 1; done
  market="${entry#*@}"
  for need in $STUB_NEEDS_MARKETPLACE; do
    if [ "$need" = "$market" ] && [ ! -f "$STUB_STATE/marketplace-added" ]; then exit 1; fi
  done
  echo "${entry%@*}" >> "$STUB_STATE/installed"
  exit 0
fi
if [ "$1 $2" = "plugin marketplace" ]; then
  touch "$STUB_STATE/marketplace-added"
  exit 0
fi
exit 0
'@.Replace("`r`n", "`n"))
  & chmod +x $path
}

# A git repo to run in, a stub dir, a state dir.
function New-Setup {
  $w = New-TestDir
  $repo = Join-Path $w 'repo'
  New-Item -ItemType Directory -Path $repo | Out-Null
  & git -C $repo init -q
  New-ClaudeStub (Join-Path $w 'bin')
  New-Item -ItemType Directory -Path (Join-Path $w 'state') | Out-Null
  return [pscustomobject]@{ Work = $w; Repo = $repo; Bin = (Join-Path $w 'bin'); State = (Join-Path $w 'state') }
}

function Invoke-Bootstrap($S, [hashtable]$Environment = @{}, [string]$In = $null) {
  $env2 = @{
    PATH = $S.Bin + [System.IO.Path]::PathSeparator + $env:PATH
    STUB_STATE = $S.State
    STUB_LIST = ''
    STUB_ALWAYS_FAIL = ''
    STUB_NEEDS_MARKETPLACE = ''
  }
  foreach ($k in $Environment.Keys) { $env2[$k] = $Environment[$k] }
  if (-not $In) { $In = $S.Repo }
  return Invoke-Script $bootstrap @() $env2 $In
}

function Get-Calls($S) {
  $file = Join-Path $S.State 'calls'
  if (-not (Test-Path -LiteralPath $file)) { return @() }
  return @(Get-Content -LiteralPath $file)
}

Test-Case 'installs both plugins at project scope' {
  $s = New-Setup
  $r = Invoke-Bootstrap $s
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  $calls = Get-Calls $s
  Assert-True ($calls -contains 'plugin install mattpocock-skills@claude-plugins-official --scope project') 'mattpocock-skills install'
  Assert-True ($calls -contains 'plugin install agent-skills@addy-agent-skills --scope project') 'agent-skills install'
  Assert-Match $r.Out 'bootstrap: installing mattpocock-skills@claude-plugins-official' 'progress line'
}

Test-Case 'skips plugins that are already installed' {
  $s = New-Setup
  $r = Invoke-Bootstrap $s @{ STUB_LIST = "mattpocock-skills@claude-plugins-official`nagent-skills@addy-agent-skills" }
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  Assert-Equal (@(Get-Calls $s | Where-Object { $_ -like 'plugin install*' }).Count) 0 'no install calls'
  Assert-Match $r.Out 'already installed: mattpocock-skills@claude-plugins-official' 'skip line for the first'
  Assert-Match $r.Out 'already installed: agent-skills@addy-agent-skills' 'skip line for the second'
}

Test-Case 'installs only the missing plugin when one is already there' {
  $s = New-Setup
  $r = Invoke-Bootstrap $s @{ STUB_LIST = 'mattpocock-skills@claude-plugins-official' }
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  $installs = @(Get-Calls $s | Where-Object { $_ -like 'plugin install*' })
  Assert-Equal $installs.Count 1 'install calls'
  Assert-Match $installs[0] 'agent-skills@addy-agent-skills' 'the missing one'
}

Test-Case 'adds the marketplace and retries once when an install fails for a marketplace that is not built in' {
  $s = New-Setup
  $r = Invoke-Bootstrap $s @{ STUB_NEEDS_MARKETPLACE = 'addy-agent-skills' }
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  $calls = Get-Calls $s
  $agentCalls = @($calls | Where-Object { $_ -like 'plugin install agent-skills*' })
  Assert-Equal $agentCalls.Count 2 'agent-skills is tried twice'
  Assert-True ($calls -contains 'plugin marketplace add addyosmani/agent-skills') 'marketplace added'
  $addIndex = [array]::IndexOf($calls, 'plugin marketplace add addyosmani/agent-skills')
  $firstTry = [array]::IndexOf($calls, 'plugin install agent-skills@addy-agent-skills --scope project')
  Assert-True ($firstTry -lt $addIndex) 'the install was tried before the marketplace was added'
  Assert-Match $r.Out 'adding marketplace addyosmani/agent-skills, then retrying' 'progress line'
}

Test-Case 'fails clearly when the retry fails too, and does not retry again' {
  $s = New-Setup
  $r = Invoke-Bootstrap $s @{ STUB_ALWAYS_FAIL = 'agent-skills@addy-agent-skills' }
  Assert-True ($r.ExitCode -ne 0) 'expected a non-zero exit code'
  Assert-Match $r.Err 'bootstrap: could not install agent-skills@addy-agent-skills' 'message'
  Assert-Equal (@(Get-Calls $s | Where-Object { $_ -like 'plugin install agent-skills*' }).Count) 2 'one try plus one retry'
}

Test-Case 'fails clearly, without adding a marketplace, when a built-in marketplace plugin fails' {
  $s = New-Setup
  $r = Invoke-Bootstrap $s @{ STUB_ALWAYS_FAIL = 'mattpocock-skills@claude-plugins-official' }
  Assert-True ($r.ExitCode -ne 0) 'expected a non-zero exit code'
  Assert-Match $r.Err 'bootstrap: could not install mattpocock-skills@claude-plugins-official' 'message'
  Assert-True (-not (Get-Calls $s | Where-Object { $_ -like 'plugin marketplace*' })) 'no marketplace add'
}

Test-Case 'fails clearly when run outside a git repo' {
  $s = New-Setup
  $outside = Join-Path $s.Work 'not-a-repo'
  New-Item -ItemType Directory -Path $outside | Out-Null
  $r = Invoke-Bootstrap $s @{} $outside
  Assert-True ($r.ExitCode -ne 0) 'expected a non-zero exit code'
  Assert-Match $r.Err 'bootstrap: run this inside the repo' 'message'
  Assert-Equal (Get-Calls $s).Count 0 'claude is never called'
}

Test-Case 'runs from a subfolder of the repo' {
  $s = New-Setup
  $sub = Join-Path $s.Repo 'a/b'
  New-Item -ItemType Directory -Path $sub -Force | Out-Null
  $r = Invoke-Bootstrap $s @{} $sub
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
}

Test-Case 'fails clearly when Claude Code is not installed' {
  $s = New-Setup
  $git = (Get-Command git).Source
  $only = Join-Path $s.Work 'only-git'
  New-Item -ItemType Directory -Path $only | Out-Null
  & ln -s $git (Join-Path $only 'git')
  $r = Invoke-Script $bootstrap @() @{ PATH = $only } $s.Repo
  Assert-True ($r.ExitCode -ne 0) 'expected a non-zero exit code'
  Assert-Match $r.Err 'bootstrap: Claude Code not found: install it from https://code.claude.com' 'message'
}

Test-Case 'lists the installed plugins at the end and points Windows users to the setup guide' {
  $s = New-Setup
  $r = Invoke-Bootstrap $s
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  $calls = Get-Calls $s
  Assert-Equal $calls[$calls.Count - 1] 'plugin list' 'the last claude call lists the plugins'
  Assert-Match $r.Out 'mattpocock-skills' 'the list shows the installed plugin'
  Assert-Match $r.Out 'orca-software-factory/blob/main/docs/windows-setup\.md' 'link to the Windows guide'
}

Test-Case 're-running after a full install installs nothing more' {
  $s = New-Setup
  [void](Invoke-Bootstrap $s)
  $before = @(Get-Calls $s | Where-Object { $_ -like 'plugin install*' }).Count
  $r = Invoke-Bootstrap $s
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  Assert-Equal @(Get-Calls $s | Where-Object { $_ -like 'plugin install*' }).Count $before 'install calls after the second run'
}

# A PATH with only git and the stub `claude`, so npx (Node.js) is not found.
function New-NoNodePath($S) {
  $only = Join-Path $S.Work 'no-node'
  New-Item -ItemType Directory -Path $only | Out-Null
  & ln -s (Get-Command git).Source (Join-Path $only 'git')
  & ln -s (Join-Path $S.Bin 'claude') (Join-Path $only 'claude')
  return $only
}

Test-Case 'warns, and still succeeds, when npx is missing' {
  $s = New-Setup
  $r = Invoke-Bootstrap $s @{ PATH = (New-NoNodePath $s) }
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  Assert-Match $r.Out 'bootstrap: warning: npx not found\. The chrome-devtools MCP server \(\.mcp\.json\) needs Node\.js' 'npx warning'
}

Test-Case 'does not warn about npx when it is installed' {
  $s = New-Setup
  New-ClaudeStub $s.Bin
  $npx = Join-Path $s.Bin 'npx'
  [System.IO.File]::WriteAllText($npx, "#!/bin/sh`nexit 0`n")
  & chmod +x $npx
  $r = Invoke-Bootstrap $s
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  Assert-True (-not ($r.Out -match 'npx not found')) 'unexpected npx warning'
}

Test-Case 'warns, and still succeeds, when Chrome is missing' {
  $s = New-Setup
  $r = Invoke-Bootstrap $s @{ CHROME_PATH = (Join-Path $s.Work 'no-such-chrome') }
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  Assert-Match $r.Out 'bootstrap: warning: Google Chrome not found\. The chrome-devtools MCP server' 'Chrome warning'
  Assert-Match $r.Out 'already installed|installing' 'the plugins were still handled'
}

Test-Case 'does not warn about Chrome when CHROME_PATH points at a file' {
  $s = New-Setup
  $chrome = Join-Path $s.Work 'chrome.exe'
  [System.IO.File]::WriteAllText($chrome, 'x')
  $r = Invoke-Bootstrap $s @{ CHROME_PATH = $chrome }
  Assert-Equal $r.ExitCode 0 "exit code (stderr: $($r.Err))"
  Assert-True (-not ($r.Out -match 'Google Chrome not found')) 'unexpected Chrome warning'
}

Test-Case 'the project MCP config and settings match what the bootstrap warnings talk about' {
  $root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
  $mcp = Get-Content -Raw -LiteralPath (Join-Path $root '.mcp.json') | ConvertFrom-Json
  Assert-Equal $mcp.mcpServers.'chrome-devtools'.command 'npx' 'command'
  Assert-Equal ($mcp.mcpServers.'chrome-devtools'.args -join ' ') '-y chrome-devtools-mcp@latest' 'args'
  Assert-Equal @($mcp.mcpServers.PSObject.Properties).Count 1 'only the chrome-devtools server'
  $settings = Get-Content -Raw -LiteralPath (Join-Path $root '.claude/settings.json') | ConvertFrom-Json
  Assert-True (@($settings.enabledMcpjsonServers) -contains 'chrome-devtools') 'the server is pre-approved'
  Assert-True ($null -ne $settings.enabledPlugins.'mattpocock-skills@claude-plugins-official') 'plugin settings kept'
  Assert-True ($null -ne $settings.extraKnownMarketplaces.'addy-agent-skills') 'marketplace settings kept'
}

Complete-Tests
