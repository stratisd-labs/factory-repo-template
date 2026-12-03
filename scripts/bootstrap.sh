#!/usr/bin/env bash
# bootstrap: install this project's skill plugins on this machine.
#
# Run once per clone, from anywhere in the repo:
#   1. open `claude` in the repo and accept the trust prompt, then exit
#   2. ./scripts/bootstrap.sh
#
# .claude/settings.json turns the plugins on for everyone; this downloads them.
# Safe to re-run: plugins already installed are skipped.

set -euo pipefail

say() { echo "bootstrap: $*"; }
die() { echo "bootstrap: $*" >&2; exit 1; }

cd "$(git rev-parse --show-toplevel 2>/dev/null)" || die "run this inside the repo"
command -v claude >/dev/null || die "Claude Code not found: install it from https://code.claude.com"

# plugin@marketplace, and the GitHub repo of any marketplace that isn't built in.
plugins="mattpocock-skills@claude-plugins-official agent-skills@addy-agent-skills"
marketplace_repo() {
  case "$1" in
    addy-agent-skills) echo "addyosmani/agent-skills" ;;
    *) echo "" ;;
  esac
}

installed="$(claude plugin list 2>/dev/null || true)"

for entry in $plugins; do
  plugin="${entry%@*}" marketplace="${entry#*@}"
  if grep -q -- "$plugin" <<< "$installed"; then
    say "already installed: $entry"
    continue
  fi
  say "installing $entry"
  if ! claude plugin install "$entry" --scope project; then
    repo="$(marketplace_repo "$marketplace")"
    [[ -n "$repo" ]] || die "could not install $entry"
    say "adding marketplace $repo, then retrying"
    claude plugin marketplace add "$repo"
    claude plugin install "$entry" --scope project || die "could not install $entry"
  fi
done

echo
claude plugin list 2>/dev/null || true
echo
say "done. If you use the Orca factory and these plugins are new on this machine,"
say "run ./scripts/install.sh in orca-software-factory so the bots get them too."
