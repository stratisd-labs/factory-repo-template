# Project name

One or two sentences on what this project is and who it's for.

## Development

```bash
# TODO: install
# TODO: run locally
scripts/check.sh   # build, lint, typecheck, test: the same checks CI runs
```

Replace this section with the project's own setup. Keep the commands in [CLAUDE.md](CLAUDE.md) too: the agents read it.

---

## Agent factory

This repo was created from [factory-repo-template](https://github.com/stratisd-labs/factory-repo-template) so the [Orca software factory](https://github.com/stratisd-labs/orca-software-factory) can work on it: a Planner, a Coder and a Reviewer bot that take a feature from idea to pull request.

The bots are set up once per machine from the factory repo. This section covers what each project needs.

### When you create a repo from this template

1. **Fill in [`CLAUDE.md`](CLAUDE.md):** project, stack and hard limits (bundle size, supported browsers, APIs not to touch). The Planner puts the hard limits in every spec.
2. **Check [`scripts/check.sh`](scripts/check.sh) runs your checks.** It detects Node (the `build`, `lint`, `typecheck` and `test` scripts in `package.json`) and .NET (a solution or project at the root). For anything else, edit it. CI and the Reviewer both run this script, so they can't drift apart.
3. **Give the workflows the GitHub App:** install the app on the repo and make `CI_APP_CLIENT_ID` and `CI_APP_PRIVATE_KEY` available to it (see [GitHub App](#github-app)).
4. **Create the labels:** Actions › **Sync labels** › Run workflow. GitHub templates copy files, not labels.
5. **Turn on squash merging only:** Settings › General › Pull Requests. The PR title becomes the commit on `main`, which keeps history readable and lets release-please work.
6. **Run `/setup-matt-pocock-skills`** once in Claude Code, choosing GitHub Issues as the tracker, and commit what it writes. Skip this if the template already includes its output.
7. **Add this project's conventions** to [`.claude/skills/`](.claude/skills/README.md) as you learn them.

### On each machine, after cloning

```bash
claude                      # open once in the repo, accept the trust prompt, then exit
./scripts/bootstrap.sh      # installs the skill plugins for this project
```

**On Windows**, run the PowerShell version instead (Windows PowerShell 5.1 or PowerShell 7, nothing extra to install). It does the same and is safe to re-run:

```powershell
claude                                  # open once in the repo, accept the trust prompt, then exit
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\bootstrap.ps1
```

The Windows path is not yet tested on a real Windows machine. The factory's [Windows setup guide](https://github.com/stratisd-labs/orca-software-factory/blob/main/docs/windows-setup.md) covers the rest of the setup.

The committed `.claude/settings.json` turns the plugins on for everyone; the bootstrap script downloads them on this machine. Claude Code applies the project's plugin settings only after you trust the folder, which is why `claude` runs first.

### Chrome DevTools MCP (for the Reviewer)

The root `.mcp.json` adds the [Chrome DevTools MCP server](https://github.com/ChromeDevTools/chrome-devtools-mcp), and `.claude/settings.json` pre-approves it (`enabledMcpjsonServers`), so an unattended bot never stops on Claude Code's "approve this project MCP server?" prompt. The Reviewer uses it to open the changed screens in a real Chrome, compare them with the design, and read console errors and performance. Every project made from this template has it with no per-bot setup.

- **Needs:** Node.js (it runs through `npx`) and Google Chrome on the computer. `bootstrap.sh` and `bootstrap.ps1` warn, without failing, when either is missing.
- **Trust first:** like the plugin settings, the approval applies only after you trust the folder, so run `claude` in the repo once and accept the prompt.
- **It can see everything in the browser it controls**, including pages you are signed in to and their data. Don't leave it pointed at a browser profile with sessions you wouldn't want an agent to read.
- **A project made before this change:** add the same two settings. Create `.mcp.json` at the repo root:

  ```json
  {
    "mcpServers": {
      "chrome-devtools": {
        "command": "npx",
        "args": ["-y", "chrome-devtools-mcp@latest"]
      }
    }
  }
  ```

  and add `"enabledMcpjsonServers": ["chrome-devtools"]` to the top level of `.claude/settings.json`. Then check with `claude mcp list`: `chrome-devtools` should say `Connected`, not `Pending approval`.

### In Orca

1. Add the repo and set its **Setup Script** to `scripts/worktree-setup.sh`. New worktrees then reuse the main checkout's dependencies instead of installing them again. **On Windows**, set it to `powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\worktree-setup.ps1` instead (Orca stores a Setup Script as a command line, and a bare `.ps1` path doesn't run). It runs the factory's `orca-worktree-setup.ps1` from `%USERPROFILE%\bin` (or from `ORCA_FACTORY_BIN`), and skips quietly if that file isn't there.
2. Add the repo to its project's room, `<project> build`, with `Planner`, `Coder` and `Reviewer`. One room per project: a project with several repos shares one room.
3. Start a task: `@Planner [<project>] <what you want>`.

### What the bots rely on here

| File | Used by | For |
| --- | --- | --- |
| `CLAUDE.md` | all | Stack, commands, hard limits, working rules |
| `GLOSSARY.md`, `docs/adr/` | Planner | Domain terms and past decisions. The Planner updates them while grilling you. |
| `.github/ISSUE_TEMPLATE/` | Planner | Structure and labels of every spec, ticket and bug |
| `.claude/skills/` | Coder, Reviewer | This project's coding conventions. They win over the plugins' generic skills. |
| `.claude/settings.json` | all | Which skill plugins the project uses, and that the Chrome DevTools MCP server is pre-approved |
| `.mcp.json` | Reviewer | The Chrome DevTools MCP server, for checking built UI in a real Chrome |
| `scripts/check.sh` | Reviewer, CI | The one definition of "the checks pass" |
| `.github/pull_request_template.md` | Coder | Shape of every PR |

Keep these in step with the factory:

- **`spec.yml` and the Planner prompt.** The form's `size` and `frontend` fields are what the Planner fills in. Rename them in both places or neither.
- **The labels in `labels.yml` and the prompts.** The bots apply `size:S`/`size:M`/`size:L`, `frontend` and `blocked` by name.

Put a constraint that affects scope in `CLAUDE.md` or an ADR, not only in a skill. The Planner reads those files, not the coding skills.

### Labels

| Label | Meaning |
| --- | --- |
| `spec`, `ticket`, `bug` | Issue type, set by the issue forms |
| `ready-for-agent` | Spec published and ready to build |
| `size:S`, `size:M`, `size:L` | How the Coder builds it: one session for S and M, parallel tickets for L |
| `frontend` | Changes the UI; the Reviewer records a video |
| `blocked` | Failed review twice; waiting for you |

### Workflows

| Workflow | Runs | Does |
| --- | --- | --- |
| CI | Every PR and push to `main` | Sets up Node and/or .NET if the repo has them, then runs `scripts/check.sh` |
| PR title | Every PR | Fails unless the title follows [Conventional Commits](https://www.conventionalcommits.org/) |
| Sync labels | By hand, and when `labels.yml` changes | Creates or updates the labels, as the GitHub App |
| Release Please | Push to `main`, **off by default** | Keeps a release PR with the next version and `CHANGELOG.md`, as the GitHub App |

### Releases (optional)

Turn on [release-please](https://github.com/googleapis/release-please-action) for projects that ship versions people install, like a library or a plugin. Leave it off for apps that deploy continuously.

1. Set the repository variable `RELEASE_PLEASE` to `true` (Settings › Secrets and variables › Actions › Variables).
2. Set `release-type` in `release-please-config.json`: `node` for a package.json project, `simple` (a `version.txt`) for anything else. Set the starting version in `.release-please-manifest.json`.

Version bumps come from the commits on `main`: `fix:` → patch, `feat:` → minor, `!` → major.

### GitHub App

Workflows that write to the repo (Sync labels, Release Please) act as a GitHub App through [`actions/create-github-app-token`](https://github.com/actions/create-github-app-token), not with the default `GITHUB_TOKEN`. Two reasons: a PR the app opens triggers CI, which a PR opened with `GITHUB_TOKEN` doesn't, and each job asks only for the permissions it needs.

Create the app once:

1. GitHub › Settings › Developer settings › GitHub Apps › New GitHub App (under the organization, if the repos live in one). No webhook.
2. Repository permissions: **Contents** read & write, **Pull requests** read & write, **Issues** read & write.
3. Generate a private key and note the app's **Client ID**.
4. Install the app on the repos that use this template, or on all repos.

Then make its credentials available to each repo:

| Name | Kind | Value |
| --- | --- | --- |
| `CI_APP_CLIENT_ID` | Actions **variable** | The app's Client ID |
| `CI_APP_PRIVATE_KEY` | Actions **secret** | The full private key, including the `BEGIN`/`END` lines |

In an organization, set both once at the organization level (Settings › Secrets and variables › Actions) and every new repo picks them up. On a personal account, set them on each repo.

### Layout

```plaintext
.
├── README.md
├── CLAUDE.md                       # stack, commands, hard limits, rules for agents
├── .mcp.json                       # Chrome DevTools MCP server (for the Reviewer)
├── GLOSSARY.md                     # domain terms, kept by grill-with-docs
├── release-please-config.json      # release type (used only when releases are on)
├── .release-please-manifest.json   # current version
├── docs/
│   └── adr/
│       └── 0000-template.md
├── .claude/
│   ├── settings.json               # mattpocock + addyosmani skill plugins, MCP pre-approval
│   └── skills/
│       └── README.md               # what belongs here
├── .github/
│   ├── ISSUE_TEMPLATE/
│   │   ├── config.yml              # blank issues off
│   │   ├── spec.yml
│   │   ├── ticket.yml
│   │   └── bug.yml
│   ├── pull_request_template.md
│   ├── labels.yml
│   └── workflows/
│       ├── ci.yml
│       ├── pr-title.yml
│       ├── sync-labels.yml
│       └── release-please.yml
├── scripts/
│   ├── check.sh                    # build, lint, typecheck, test
│   ├── bootstrap.sh                # installs the skill plugins on this machine
│   ├── bootstrap.ps1               # the same, for Windows
│   ├── tests/                      # tests for the Windows scripts: pwsh scripts/tests/run.ps1
│   ├── worktree-setup.sh           # Orca Setup Script
│   └── worktree-setup.ps1          # the same, for Windows
└── .gitignore
```

### Removing the factory

Delete this section, `.claude/settings.json`, `.mcp.json`, `scripts/bootstrap.sh`, `scripts/bootstrap.ps1`, `scripts/tests/`, `scripts/worktree-setup.sh` and `scripts/worktree-setup.ps1`. Everything else is ordinary project setup and works without the bots.

---

## Maintaining this template

*Delete this section in repos created from the template.*

- Run `/setup-matt-pocock-skills` here once and commit its output, so new repos inherit it. Then remove step 6 above.
- Labels, issue forms and the factory's prompts must agree. Change them together, and note prompt changes in the factory's `CHANGELOG.md`.
- Mark this repo as a template: Settings › General › Template repository.
