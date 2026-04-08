# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**Everything Claude Code** (`ecc-universal` v1.10.0) is a Claude Code plugin — a collection of production-ready agents, skills, hooks, commands, rules, and MCP configurations evolved over 10+ months of intensive daily use. It supports multiple AI harnesses: Claude Code, Codex, Cursor, OpenCode, and Gemini.

## Running Tests

```bash
# Full CI pipeline (lint + validate + tests)
npm test

# Run tests only
node tests/run-all.js

# Run individual test files
node tests/lib/utils.test.js
node tests/lib/package-manager.test.js
node tests/hooks/hooks.test.js

# Coverage (requires 80% on lines, functions, branches, statements)
npm run coverage

# Lint (ESLint + markdownlint)
npm run lint
```

The full `npm test` pipeline runs: unicode-safety check → validate agents → validate commands → validate rules → validate skills → validate hooks → validate install manifests → no-personal-paths check → catalog check → test suite.

## Directory Structure

```
everything-claude-code/
├── agents/          # 47 specialized subagents (Markdown + YAML frontmatter)
├── skills/          # 181 domain-specific knowledge modules (skills/<name>/SKILL.md)
├── commands/        # 72 legacy slash command shims (deprecated, prefer skills directly)
├── hooks/           # hooks.json config + hook scripts
├── rules/           # 16 language rule sets: common/ + per-language overlays
├── mcp-configs/     # MCP server configurations (mcp-servers.json, .mcp.json)
├── scripts/         # Node.js CLI utilities, hooks runners, CI validators
│   ├── ci/          # Validation scripts run by npm test
│   ├── hooks/       # Hook implementations (run-with-flags.js wrapper, etc.)
│   ├── lib/         # Shared utility modules (must have matching tests)
│   └── codex/       # Codex-specific merge utilities
├── tests/           # Mirrors scripts/ structure; all files named *.test.js
├── docs/            # Guides, translations, architectural decision records
├── contexts/        # Context documents for harness injection
├── schemas/         # JSON schemas for validation
├── plugins/         # Plugin definitions
├── manifests/       # Install manifests (selective install profiles)
├── examples/        # Example CLAUDE.md, user-CLAUDE.md, statusline.json
├── ecc2/            # ECC 2.0 alpha (Rust control plane, in development)
├── .claude/         # Claude Code internal config (rules/, settings.json)
├── .agents/         # Codex harness surface (skills subset, openai.yaml)
├── .cursor/         # Cursor IDE integration (skills subset)
├── .opencode/       # OpenCode harness support
├── .codex/          # Codex plugin
├── .gemini/         # Gemini integration
└── .kiro/           # Kiro framework support
```

## Architecture

### Agents (`agents/`)

Specialized subagents invoked via the Task tool. Each is a Markdown file with YAML frontmatter:

```markdown
---
name: your-agent-name
description: What this agent does and when Claude should invoke it. Be specific!
tools: ["Read", "Write", "Edit", "Bash", "Grep", "Glob"]
model: sonnet
---

You are a [role] specialist...
```

**Model selection:** `haiku` (simple/fast), `sonnet` (coding tasks), `opus` (complex reasoning).

**MCP tools** in agents: include MCP tool names directly (e.g. `mcp__context7__resolve-library-id`) when the agent uses MCP servers.

Key agents: `tdd-guide.md`, `code-reviewer.md`, `security-reviewer.md`, `build-error-resolver.md`, `architect.md`, `code-simplifier.md`, `database-reviewer.md`.

### Skills (`skills/`)

Domain knowledge modules loaded by context. Each lives at `skills/<name>/SKILL.md`:

```markdown
---
name: your-skill-name
description: Brief description for auto-activation matching
origin: ECC
---

# Skill Title

## When to Activate
Triggers that cause Claude to load this skill automatically.

## Core Concepts
Key patterns and guidelines.

## Code Examples
Practical, tested examples.

## Anti-Patterns
What NOT to do.

## Best Practices
Actionable guidelines.

## Related Skills
Cross-references to complementary skills.
```

**Skill limits:** under 500 lines (800 max). No sensitive data. No skills whose main value is installing unvetted packages.

**Skill placement policy:** Curated skills live in `skills/`. Generated or imported skills go under `~/.claude/skills/`. See `docs/SKILL-PLACEMENT-POLICY.md`.

### Commands (`commands/`)

Legacy slash command shims — these are now deprecated entry points. Prefer invoking skills directly. Each command is a Markdown file with a `description:` frontmatter line required.

### Hooks (`hooks/hooks.json`)

Trigger-based automations. Schema: `https://json.schemastore.org/claude-code-settings.json`.

Hook types:

| Type | Trigger | Use Case |
|------|---------|----------|
| `PreToolUse` | Before tool runs | Validate, warn, block |
| `PostToolUse` | After tool runs | Format, check, notify |
| `SessionStart` | Session begins | Load context |
| `Stop` | Session ends | Cleanup, audit |

Format:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "tool == \"Bash\" && tool_input.command matches \"git push\"",
        "hooks": [{"type": "command", "command": "echo '[Hook] Review before push'"}],
        "description": "Reminder to review before push"
      }
    ]
  }
}
```

Hook implementation rules:
- All hooks use the `scripts/hooks/run-with-flags.js` wrapper so `ECC_HOOK_PROFILE` and `ECC_DISABLED_HOOKS` gating works
- Blocking hooks (PreToolUse, Stop): must be fast (<200ms), no network calls
- Async hooks: set `"async": true` in settings.json with timeout ≤30s
- Always `exit 0` on non-critical errors; log to stderr with `[HookName]` prefix
- Keep hook scripts under 200 lines — extract helpers to `scripts/lib/`

### Rules (`rules/`)

Layered rule system. `rules/common/` rules apply to all projects. Language-specific subdirectories extend them:

```
rules/
├── common/         # coding-style, git-workflow, testing, security, performance, patterns
├── typescript/
├── python/
├── golang/
├── rust/
├── java/
├── kotlin/
├── swift/
├── cpp/
├── csharp/
├── dart/
├── php/
├── perl/
└── web/
```

Testing rules require: minimum 80% coverage, all 3 test types (unit, integration, E2E), AAA pattern (Arrange-Act-Assert), TDD-first.

### MCP Configurations (`mcp-configs/`)

- `mcp-configs/mcp-servers.json` — 20+ server configs (Jira, GitHub, Firecrawl, Supabase, Memory, Context7, Vercel, Railway, Cloudflare, ClickHouse, etc.)
- `.mcp.json` — default Claude Code MCP servers (github, context7, exa, memory, playwright, sequential-thinking)

## Code Style (Node.js Scripts)

- **Runtime:** Node.js >=18, CommonJS only (`require`/`module.exports`). No ESM unless `.mjs`.
- **No TypeScript** — plain `.js` throughout `scripts/`
- `const` over `let`, never `var`
- File naming: **lowercase with hyphens** (e.g. `session-start.js`, `post-edit-format.js`)
- New scripts in `scripts/lib/` **require** a matching test in `tests/lib/`
- New hooks **require** at least one integration test in `tests/hooks/`

## Key CLI Commands

```bash
# ECC CLI
npx ecc typescript        # Install TypeScript profile
npx ecc-install typescript

# Diagnostics
node scripts/doctor.js
node scripts/status.js
node scripts/repair.js
node scripts/harness-audit.js

# Large context management
node scripts/claw.js

# Orchestration
npm run orchestrate:status
npm run orchestrate:tmux

# Skill catalog
npm run catalog:check
npm run catalog:sync
```

## Key Slash Commands (User-Facing)

| Command | Purpose |
|---------|---------|
| `/tdd` | Test-driven development workflow |
| `/plan` | Implementation planning |
| `/e2e` | Generate and run E2E tests |
| `/code-review` | Quality review |
| `/build-fix` | Fix build errors |
| `/learn` | Extract patterns from sessions |
| `/skill-create` | Generate skills from git history |
| `/orchestrate` | Multi-instance orchestration |
| `/docs` | Documentation lookup via Context7 MCP |

## Development Workflow

### Before Committing

1. Run `node tests/run-all.js`
2. Run `npm run lint` (ESLint + markdownlint)
3. Validate Markdown frontmatter is correct for the file type

### Commit Messages

Use **conventional commits**:
```
feat(skills): add rust-patterns skill
feat(agents): add api-designer agent
feat(hooks): add auto-format hook
fix(skills): update React patterns
docs: improve contributing guide
```

### Cross-Harness Sync

When adding a new skill that should be available on other harnesses:
- **Codex:** Copy to `.agents/skills/` and add to `agents/openai.yaml`
- **Cursor:** Copy to `.cursor/skills/`
- Mention cross-harness sync in your PR description

## Package Manager

Detection order: `CLAUDE_PACKAGE_MANAGER` env var → `.claude/package-manager.json` → auto-detect (npm, pnpm, yarn, bun). Project uses Yarn 4.9.2.

## Skills Table

Use these skills when working on specific files:

| File(s) | Skill |
|---------|-------|
| `README.md` | `/readme` |
| `.github/workflows/*.yml` | `/ci-workflow` |
| `skills/**` | `/everything-claude-code` |
| `agents/**` | `/everything-claude-code` |
| `scripts/**` | `/everything-claude-code` |

When spawning subagents, always pass conventions from the respective skill into the agent's prompt.

## Contributing

Follow the formats in `CONTRIBUTING.md`. Key rules:

- **Agents:** Markdown with frontmatter (`name`, `description`, `tools`, `model`)
- **Skills:** Required sections: When to Activate, Core Concepts, Code Examples, Anti-Patterns, Best Practices, Related Skills
- **Commands:** `description:` frontmatter line required
- **Hooks:** JSON with `matcher`, `hooks` array, `description`
- **File naming:** lowercase with hyphens

**Skill Adaptation:** When porting ideas from other repos, copy the concept — not the external product identity. See `docs/skill-adaptation-policy.md`.

## CI/CD

`.github/workflows/ci.yml` runs on ubuntu, windows, macos across Node 18/20/22 and npm/pnpm/yarn/bun matrix.

`npm test` is the single entry point for the full validation + test pipeline.
