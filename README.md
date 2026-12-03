# Project name

One or two sentences on what this project is and who it's for.

## Development

```bash
# install
# run
# test
```

Replace this section with the project's own setup. Keep the real commands in [CLAUDE.md](CLAUDE.md) too: the bots and CI run exactly those.

---

## Agent factory

This repo was created from [factory-repo-template](https://github.com/stratisd-labs/factory-repo-template) so that the [Orca software factory](https://github.com/stratisd-labs/orca-software-factory) can work on it: a Planner, a Coder and a Reviewer bot that take a feature from idea to pull request.

The bots themselves are set up once per machine from the factory repo. This section covers what each project needs.

### When you create a repo from this template

1. **Fill in `CLAUDE.md`.** The stack, the exact build, lint, typecheck and test commands, and any hard limits (bundle size, supported browsers, APIs not to touch). The Reviewer runs these commands locally before approving.
2. **Make `ci.yml` run the same commands.** If CI checks something the Reviewer doesn't, you get failures after approval.
3. **Push once.** The `sync-labels` workflow creates the labels the bots use. GitHub templates copy files, not labels.
4. **Add the repo's conventions** to `.claude/skills/` as you learn them: one folder per skill with a `SKILL.md`. Only this repo's rules belong there; general engineering skills come from the plugins.

### On each machine, after cloning

```bash
claude                      # open once in the repo and accept the trust prompt, then exit
./scripts/bootstrap.sh      # installs the skill plugins for this project
```

The committed `.claude/settings.json` turns the plugins on for everyone; `bootstrap.sh` downloads them on this machine. Claude Code applies the project's marketplace settings only after you trust the folder, which is why `claude` runs first.

### In Orca

1. Add the repo and set its **Setup Script** to `scripts/worktree-setup.sh`. New worktrees then reuse the main checkout's dependencies instead of installing them again. It needs the factory's `~/bin/orca-worktree-setup.sh`.
2. Create a group room named `<repo> build` with `Planner`, `Coder` and `Reviewer`.
3. Start a task: `@Planner [<repo>] <what you want>`.

### What the bots rely on here

| File | Used by | For |
| --- | --- | --- |
| `CLAUDE.md` | all | Commands, stack, hard limits |
| `GLOSSARY.md`, `docs/adr/` | Planner | Domain terms and past decisions. The Planner updates them while grilling you. |
| `.github/ISSUE_TEMPLATE/` | Planner | Structure and labels of every spec, ticket and bug |
| `.claude/skills/` | Coder, Reviewer | This repo's coding conventions. They win over the plugins' generic skills. |
| `.claude/settings.json` | all | Which skill plugins the project uses |
| `.github/pull_request_template.md` | Coder | Shape of every PR |
| `.github/workflows/ci.yml` | CI | The final check after the Reviewer approves |

Two of these must stay in step with the factory:

- **`spec.yml` and the Planner prompt.** The form keeps the `size` and `frontend` fields the Planner fills in. Rename them in both places or neither.
- **`CLAUDE.md` commands and `ci.yml`.** The same build, lint, typecheck and test, in the same order.

Put a constraint that affects scope, like a size budget, in `CLAUDE.md` or an ADR, not only in a skill. The Planner reads those files, not the coding skills.

### Labels

| Label | Meaning |
| --- | --- |
| `ready-for-agent` | Spec published and ready to build |
| `size:S`, `size:M`, `size:L` | How the Coder builds it: one session for S and M, parallel tickets for L |
| `frontend` | The Reviewer records a Playwright video |
| `blocked` | Failed review twice; waiting for you |

### Already done in this template

`/setup-matt-pocock-skills` has been run and its output committed: GitHub Issues as the tracker, the labels above, and docs under `docs/`. Run it again only if you change the tracker or the labels.

### Layout

```plaintext
.
├── README.md
├── CLAUDE.md                     # stack, commands, hard limits
├── GLOSSARY.md                   # domain terms, kept by grill-with-docs
├── docs/
│   └── adr/
│       └── 0000-template.md
├── .claude/
│   ├── settings.json             # mattpocock + addyosmani skill plugins
│   └── skills/
│       └── README.md             # what belongs here
├── .github/
│   ├── ISSUE_TEMPLATE/
│   │   ├── config.yml            # blank issues off
│   │   ├── spec.yml
│   │   ├── ticket.yml
│   │   └── bug.yml
│   ├── pull_request_template.md
│   ├── labels.yml
│   └── workflows/
│       ├── ci.yml
│       └── sync-labels.yml
├── scripts/
│   ├── bootstrap.sh              # installs the skill plugins on this machine
│   └── worktree-setup.sh         # Orca Setup Script, calls ~/bin/orca-worktree-setup.sh
└── .gitignore
```

### Removing the factory

Delete this section, `.claude/settings.json`, `scripts/bootstrap.sh` and `scripts/worktree-setup.sh`. Everything else is ordinary project documentation and works without the bots.
