# CLAUDE.md

Read by every agent working in this repo: the Planner, the Coder and the Reviewer. Keep it short, specific and true. Replace every `TODO`.

## Project

TODO: one paragraph. What this is, who uses it, what matters most (speed, correctness, cost, accessibility).

## Stack

- TODO: language and framework, with versions
- TODO: package manager
- TODO: hosting / runtime

## Commands

`scripts/check.sh` runs the full check, the same one CI runs. The Reviewer runs it before approving.

```bash
scripts/check.sh            # build, lint, typecheck, test
scripts/check.sh test       # one step: build | lint | typecheck | test
```

It detects Node (package.json scripts) and .NET (solution or project files). If this repo needs something else, edit `scripts/check.sh`, not this file: CI and the agents must run the same commands.

Other commands:

```bash
# TODO: install
# TODO: run locally
# TODO: run one test file
```

## Hard limits

Constraints that change what gets built. The Planner puts these in every spec.

- TODO: e.g. the embed bundle stays under 50 KB gzipped
- TODO: e.g. supported browsers
- TODO: e.g. APIs or tables not to change without an ADR

## Conventions

Coding conventions live in `.claude/skills/`, one skill per topic.

Domain terms are in `GLOSSARY.md`. Decisions and their reasons are in `docs/adr/`. Use the glossary's terms in code, issues and commits.

## Working rules for agents

- Never commit to `main`. Work on branch `spec-<N>` (`spec-<spec repo>-<N>` in a project with several repos).
- Commit messages and PR titles follow [Conventional Commits](https://www.conventionalcommits.org/): `feat(scope): …`, `fix(scope): …`, `docs: …`, `refactor: …`, `test: …`, `chore: …`. Breaking changes add `!`: `feat(api)!: …`.
- Every behaviour change comes with a test.
- Secrets live in `.env` files, never in code or commits.
