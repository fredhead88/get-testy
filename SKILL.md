---
name: get-testy
description: Use when a feature, page, or component has been built or modified and needs comprehensive testing before the user manually reviews it. Invoke when user says "test this", "check what you built", "make sure it works", "QA this", "get testy", or after completing an implementation.
---

Base directory for this skill: ~/.claude/skills/get-testy

# Get Testy

Exhaustively test what you just built. Simulate a QA team combing through every interaction. Report everything broken before the user has to touch it.

## Tools

- **Playwright MCP** — browser automation, form filling, clicking, navigation, network mocking, console capture, JS evaluation. Configure with `--codegen none` to suppress generated Playwright code in responses (saves ~15-20% tokens per call).
- **Glance MCP** — screenshots for visual confirmation after DOM-based checks

## MCP Config Recommendation

If the user's Playwright MCP config does not include `--codegen none`, suggest adding it:
```json
{ "command": "npx", "args": ["@playwright/mcp@latest", "--codegen", "none"] }
```

---

## Phase 0 — Recon & Auto-Detect

Before testing anything, understand what you're testing and auto-detect context for tier recommendation.

1. **Identify scope** — What was built or changed? Read recent code changes, check the dev server URL, identify all affected pages/routes.
2. **Map the critical path** — What is the primary user journey? (The flow that, if broken, makes the app useless.)
3. **Identify input surfaces** — List every form field, search box, filter, file upload, URL parameter, and user-editable content area.
4. **Check for auth** — Does the app have login/roles? Note which routes are protected and which roles exist.
5. **Note the tech stack** — Backend API? Framework? SSR or SPA? ORM with parameterized queries?
6. **Framework version check** — Use `browser_evaluate` to check `__NEXT_DATA__` or read `package.json` for Next.js/React versions. Flag any known CVEs (e.g., CVE-2025-29927 middleware bypass for Next.js < 14.2.35/15.2.3, CVE-2025-55182 React Server Components RCE for React < 19.0.1). Report as BLOCKER if unpatched.

**Auto-detect these signals (used for tier recommendation):**

| Signal | How to detect | Implication |
|--------|--------------|-------------|
| Public-facing | Public routes without auth? Marketing pages? | Security matters more |
| Internal tool | All routes behind auth? Admin-only? | Security less critical |
| RTL content | Hebrew/Arabic in code or content, `dir="rtl"` | Include RTL visual testing |
| Page count | Count distinct routes/pages | 3+ enables parallel agent option |
| Parameterized queries | Supabase/Prisma/ORM usage | SQLi testing unnecessary |
| File uploads | Any file input surfaces | Include upload boundary testing |

---

## Tier Selection

After recon, present ONE question with your recommendation:

```
Ready to test [Feature/Page Name].

Detected context:
- [Internal tool / Public-facing app]
- [X pages identified] [-> parallel agents available / not needed]
- [RTL content detected / No RTL content]
- [File uploads present / No file uploads]
- [ORM with parameterized queries / Raw SQL detected]
- [Framework versions: Next.js X.X, React X.X — OK / VULNERABLE]

Test profiles:
1. Quick — Smoke test + functional deep dive + basic visual (2 breakpoints)
2. Standard — Above + data boundaries + full visual (3 breakpoints) + accessibility
3. Full — Everything including security + resilience/chaos

Recommended: [N] because [one-line reason]
[If 3+ pages: "Add parallel agents for functional testing? (y/n)"]
```

Wait for the user's answer. Then execute only the selected phases.

---

## Phase 1 — Smoke Test (Critical Path)

Test the single most important user journey end-to-end before going deep.

1. **Navigate to the app** — Does it load? Check console for errors immediately.
2. **Walk the critical path** — Execute the primary user flow start to finish. Every step must work.
3. **Verify data persistence** — After completing the flow, refresh the page. Is the data still there? Navigate away and back.
4. **Back button at every step** — Press back at each stage. Does it go to the right place? Does it break state?

If the critical path is broken, stop and report immediately. Don't test edge cases when the core is failing.

**Console monitoring:** The snapshot response from Playwright includes console error/warning counts in the Page header. Only call `browser_console_messages` explicitly when those counts are non-zero and you need details. Use `level: "error"` to filter noise.

---

## Phase 2 — Functional Deep Dive

Test every page, every feature, every interaction. This is the longest phase.

### Parallel Dispatch (if user opted in)

If the user opted into parallel agents and there are 3+ independent pages:
1. Launch one sub-agent per page/feature area using the Agent tool.
2. Each agent gets a prompt like:
   ```
   Test [Page Name] at [URL]. Stack: [framework, auth, DB].
   Tools: Playwright MCP, Glance MCP.
   Test: navigation (all routes load, links work, back/fwd, deep-link by URL, 404),
   forms (fill valid data, submit, verify render), validation (empty submit, missing
   one required field, wrong types, error messages clear on fix), buttons/toggles/
   dropdowns/modals, CRUD (create-verify, read detail, update-persist, delete from
   all views, empty state), state transitions (valid + invalid), multi-step flows
   (complete, refresh mid-flow, back button, skip step via URL).
   Console: check when error count > 0 in snapshot header. Errors = bugs.
   Output: list bugs as [SEV] description | steps | expected | actual | category
   If critical path breaks, stop and report immediately.
   ```
3. Collect all results before proceeding.

### Navigation & Routing
- Visit every page/route. Do they load without errors?
- Test all links — internal, external, anchor.
- Back/forward browser buttons from every page.
- Deep link testing — open each page directly by URL without prior navigation.
- 404 handling — navigate to a non-existent route.

### Forms & Inputs
- Fill every field with valid data. Submit. Confirm success feedback.
- Use `browser_fill_form` for efficiency.
- After submission, verify data renders correctly everywhere it should appear.

### Validation
- Submit every form empty.
- Leave one required field empty at a time — does it identify the missing field?
- Enter wrong types (text in number fields, numbers in email fields).
- Confirm error messages are specific, accurate, and positioned near the relevant field.
- After fixing an error, does the message disappear?

### Buttons & Interactive Elements
- Click every button, toggle, dropdown, tab, accordion, modal trigger, menu item.
- Verify expected results. Test disabled states.

### CRUD Operations
For every entity type:
1. **Create** — Make a new item. Verify it appears in all relevant views.
2. **Read** — View detail page. All fields correct?
3. **Update** — Edit every field. Save. Verify changes persist everywhere.
4. **Delete** — Delete item. Verify gone from ALL views. Verify empty state after deleting last item.

### State Transitions
- Test every status/state change (draft -> published, pending -> approved, etc.).
- Try invalid transitions.
- Empty states — view every list with zero items.
- Many items — create 10+ items. Pagination? Scrolling? Layout integrity?

### Multi-Step Flows
For wizards, checkout, onboarding:
- Complete the full flow normally.
- Refresh mid-flow. Is progress preserved?
- Navigate away and back. Where do you land?
- Back button at each step.
- Skip to a later step via URL without completing earlier steps.

### Auth Boundaries (if applicable)
- Access protected routes without login. Verify redirect.
- Test role-based access if multiple roles exist.
- After logout, press back. Can you see protected content?
- Manipulate URL IDs to access other users' data.

---

## Conditional Phases

Based on the selected tier, read and execute reference files from this skill's base directory. Only load files for the selected tier.

| Tier | Reference files to load | Notes |
|------|------------------------|-------|
| Quick | None | Screenshot at 375px + 1280px only, check for obvious breakage |
| Standard | `reference/data-boundaries.md`, `reference/visual-checks.md`, `reference/accessibility-checks.md` | Full visual + a11y + boundary testing |
| Full | All Standard files + `reference/security-checks.md`, `reference/resilience-checks.md` | Add security + chaos testing |

---

## Test Report

Report format — bugs grouped by severity: BLOCKER > MAJOR > MINOR > COSMETIC.
Each bug: **[BUG-N] description** — steps to reproduce, expected, actual, category (FUNCTIONAL | SECURITY | ACCESSIBILITY | VISUAL | RESILIENCE).

Also include sections for: Passed Checks (grouped by phase), Auto-Fixed (what you changed), Not Testable (and why).

End with a coverage map and summary:

```
| Area | Functional | Visual | A11y | Security | Resilience |
|------|-----------|--------|------|----------|------------|
| [Page] | pass/fail/— | pass/fail/— | pass/fail/— | pass/fail/— | pass/fail/— |

(— = not included in selected tier)

Summary: X checks, Y passed, Z failed (breakdown by severity), W auto-fixed
Verdict: SHIP IT | NEEDS FIXES | DO NOT SHIP
```

---

## Rules

1. Start dev server yourself. Create test data as needed (fictitious files, accounts, users, tasks). Never ask the user to do it.
2. Be destructive — try to break everything. Console errors are bugs even if the UI looks fine.
3. Fix obvious bugs (typos, missing imports, wrong routes) immediately and note in report. Report complex bugs with reproduction steps only.
4. If critical path breaks, STOP. Report immediately. Skip edge cases.
5. Test only what exists, not what's planned.
