# Project skills

Conventions that belong to **this project only**. The Coder and Reviewer load them because they work inside this repo, and they win over the generic skills from the plugins.

One folder per skill, each with a `SKILL.md`:

```plaintext
.claude/skills/
└── design-tokens/
    └── SKILL.md
```

```markdown
---
name: design-tokens
description: Rules for colors, spacing and typography in this repo. Use when writing or reviewing any UI styles.
---

- Never hardcode a color, spacing or font size. Use the tokens in packages/design-tokens.
- ...
```

## What belongs here

- How code is written in this repo: framework patterns, folder layout, naming, error handling, the design system.
- Rules an agent would otherwise get wrong because the generic skills don't know them.

## What doesn't

- General engineering practice (TDD, code review, security). The plugins cover it.
- Constraints that change what gets built, like a bundle-size budget or an API not to touch. Put those in `CLAUDE.md` or an ADR: the Planner reads those files, not these skills.
- Anything shared by several projects. Make it a plugin, or keep one copy and link it.

Keep each skill short and specific. An agent follows ten sharp rules better than three pages of guidance.
