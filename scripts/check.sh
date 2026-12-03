#!/usr/bin/env bash
# check: the one set of checks every agent and CI runs.
#
# Usage:
#   scripts/check.sh              # all steps: build, lint, typecheck, test
#   scripts/check.sh test         # one step: build | lint | typecheck | test
#
# Detects the stack and runs what the repo defines:
#   Node  package.json at the root: runs the scripts named build, lint,
#         typecheck (or type-check) and test, when they exist. In a
#         workspace repo, make the root scripts run every package.
#   .NET  a .sln/.slnx or .csproj at the root: dotnet build, dotnet format
#         --verify-no-changes, dotnet test. Typecheck is part of the build.
# Both can be present (a backend and a frontend in one repo).
#
# If this repo needs anything else, change it here. CI runs this script, and
# CLAUDE.md points the agents at it, so all three stay in step.

set -euo pipefail

cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"

steps="build lint typecheck test"
case "${1:-all}" in
  all) ;;
  build|lint|typecheck|test) steps="$1" ;;
  -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "check: unknown step '$1' (build | lint | typecheck | test)" >&2; exit 2 ;;
esac

ran=0
run() {
  # Collapsible log groups in GitHub Actions; plain output everywhere else.
  [[ "${GITHUB_ACTIONS:-}" == "true" ]] && echo "::group::$*"
  echo "check: \$ $*"
  "$@"
  [[ "${GITHUB_ACTIONS:-}" == "true" ]] && echo "::endgroup::"
  ran=$((ran + 1))
}

# ── Node ─────────────────────────────────────────────────────────────
node_pm=""
if [[ -f package.json ]]; then
  if [[ -f pnpm-lock.yaml ]]; then node_pm=pnpm
  elif [[ -f yarn.lock ]]; then node_pm=yarn
  elif [[ -f bun.lock || -f bun.lockb ]]; then node_pm=bun
  else node_pm=npm
  fi
fi

has_script() {
  node -e 'const s=(require("./package.json").scripts)||{};process.exit(s[process.argv[1]]?0:1)' "$1"
}

node_step() {
  local step="$1" name
  for name in $( [[ "$step" == typecheck ]] && echo "typecheck type-check" || echo "$step" ); do
    if has_script "$name"; then
      run "$node_pm" run "$name"
      return
    fi
  done
  echo "check: node: no '$step' script in package.json, skipped"
}

# ── .NET ─────────────────────────────────────────────────────────────
dotnet_target=""
for pattern in '*.sln' '*.slnx' '*.csproj'; do
  for f in $pattern; do
    [[ -f "$f" ]] && { dotnet_target="$f"; break 2; }
  done
done

dotnet_built=0
dotnet_step() {
  case "$1" in
    build) run dotnet build "$dotnet_target" --nologo; dotnet_built=1 ;;
    lint) run dotnet format "$dotnet_target" --verify-no-changes ;;
    typecheck) echo "check: dotnet: typecheck is part of the build" ;;
    test)
      if (( dotnet_built )); then run dotnet test "$dotnet_target" --nologo --no-build
      else run dotnet test "$dotnet_target" --nologo
      fi ;;
  esac
}

# ── Run ──────────────────────────────────────────────────────────────
if [[ -z "$node_pm" && -z "$dotnet_target" ]]; then
  echo "check: no Node or .NET project found at the repo root; nothing to check."
  echo "check: edit scripts/check.sh to add this repo's commands."
  exit 0
fi

for step in $steps; do
  [[ -n "$node_pm" ]] && node_step "$step"
  [[ -n "$dotnet_target" ]] && dotnet_step "$step"
done

echo "check: done ($ran command(s) ran)"
