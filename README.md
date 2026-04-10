# Thorough Test — Claude Code QA Skill

A Claude Code skill that turns Claude into a 5-person QA team. After you build something, say "test this" and it systematically tests functional behavior, visual layout, accessibility, security, and resilience — then hands you a bug report.

## What it does

1. **Scans your app** — identifies pages, input surfaces, auth, tech stack
2. **Asks one question** — recommends a test tier based on what it found:
   - **Quick** — smoke test + functional deep dive + basic visual (2 screenshots)
   - **Standard** — above + data boundary testing + full visual + accessibility audit
   - **Full** — everything including security checks + chaos/resilience testing
3. **Runs autonomously** — creates test data, fills forms, clicks buttons, tries to break things
4. **Reports everything** — structured bug report with severity, reproduction steps, and a ship/no-ship verdict

## Token-efficient by design

This skill was built to minimize token burn during testing:

- **DOM-first visual testing** — runs a JavaScript layout checker (overflow, overlap, truncation, touch targets) via `browser_evaluate` before taking any screenshots. Catches ~80% of visual bugs as text (~200 tokens) instead of screenshots (~8,000 tokens).
- **Introspect-first data boundaries** — reads field types and constraints from the DOM, then tests only relevant boundaries. Reduces a typical 250-action test matrix to ~60-80 actions.
- **axe-core accessibility audit** — injects axe-core via CDN for a single-call WCAG 2AA audit instead of 50+ Tab key presses.
- **Stack-aware security** — tests for what actually breaks modern apps (secret exposure, RLS gaps, unprotected API routes) instead of spraying SQLi/XSS payloads against frameworks that handle them.
- **Smart console monitoring** — reads error counts from Playwright snapshot headers instead of calling `browser_console_messages` after every action.
- **Tiered loading** — reference files for data boundaries, visual checks, accessibility, security, and resilience are only loaded into context when the selected tier needs them.

## Prerequisites

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) (CLI, desktop app, or IDE extension)
- [Playwright MCP](https://github.com/microsoft/playwright-mcp) — browser automation
- [Glance MCP](https://github.com/GlanceCards/glance-mcp) (optional) — screenshots for visual confirmation

## Install

### Option A: Install script

```bash
git clone https://github.com/YOUR_USERNAME/thorough-test-skill.git
cd thorough-test-skill
./install.sh
```

### Option B: Manual

```bash
mkdir -p ~/.claude/skills/thorough-test/reference
cp SKILL.md ~/.claude/skills/thorough-test/
cp reference/*.md ~/.claude/skills/thorough-test/reference/
```

Then update the `Base directory` line in `~/.claude/skills/thorough-test/SKILL.md` to match your path:
```
Base directory for this skill: /Users/YOUR_USERNAME/.claude/skills/thorough-test
```

### Configure Playwright MCP

Add `--codegen none` to your Playwright MCP config for ~15-20% token savings per browser action. In your Claude Code settings (`~/.claude/settings.json` or project-level):

```json
{
  "mcpServers": {
    "playwright": {
      "command": "npx",
      "args": ["@playwright/mcp@latest", "--codegen", "none"]
    }
  }
}
```

## Usage

After building or modifying a feature, just say:

```
test this
```

or any of: `QA this`, `check what you built`, `make sure it works`, `thorough test`

Claude will scan your app, recommend a test tier, and ask you to pick Quick (1), Standard (2), or Full (3). Then it runs.

## What's in each tier

| Phase | Quick | Standard | Full |
|-------|-------|----------|------|
| Smoke test (critical path) | Yes | Yes | Yes |
| Functional deep dive (nav, forms, CRUD, state) | Yes | Yes | Yes |
| Basic visual (2 screenshots) | Yes | Yes | Yes |
| Data boundary testing (input fuzzing) | — | Yes | Yes |
| Full visual (DOM checks + 3 breakpoints) | — | Yes | Yes |
| Accessibility (axe-core + keyboard spot-check) | — | Yes | Yes |
| Security (secrets, auth, XSS spot-check) | — | — | Yes |
| Resilience/chaos (network failures, race conditions) | — | — | Yes |

## File structure

```
~/.claude/skills/thorough-test/
  SKILL.md                              # Core skill (always loaded, ~1,500 words)
  reference/
    data-boundaries.md                  # Loaded for Standard + Full
    visual-checks.md                    # Loaded for Standard + Full
    accessibility-checks.md             # Loaded for Standard + Full
    security-checks.md                  # Loaded for Full only
    resilience-checks.md                # Loaded for Full only
```

## Customization

**Security checks** (`reference/security-checks.md`) are tuned for Next.js + Supabase + Vercel. If you use a different stack:
- Raw SQL without an ORM? Re-add SQL injection payloads
- Not using React? Re-add per-field XSS payload testing
- Django/Rails/Express? Add framework-specific checks (CSRF, session fixation, etc.)

**Visual checks** (`reference/visual-checks.md`) include a DOM layout checker script. You can extend it to check for additional CSS properties or framework-specific patterns.

## License

MIT
