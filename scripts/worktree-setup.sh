#!/usr/bin/env bash
# Orca Setup Script for this repo: set this file as the repo's Setup Script in Orca.
#
# Hands off to the factory's shared script, which clones node_modules, .env files
# and build caches from the main checkout into each new worktree.
# Installed by orca-software-factory's scripts/install.sh.

script="${ORCA_FACTORY_BIN:-$HOME/bin}/orca-worktree-setup.sh"

if [[ ! -x "$script" ]]; then
  echo "worktree-setup: $script not found; skipping (install orca-software-factory to speed up worktrees)" >&2
  exit 0
fi

exec "$script" "$@"
