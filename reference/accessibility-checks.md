# Accessibility Testing

## Step 1: axe-core Audit (1 browser action)

Inject axe-core and run a comprehensive WCAG 2AA audit. This single call replaces manual structural checks for alt text, labels, headings, ARIA, contrast, and landmarks.

```javascript
await (async () => {
  if (!window.axe) {
    const script = document.createElement('script');
    script.src = 'https://cdnjs.cloudflare.com/ajax/libs/axe-core/4.9.1/axe.min.js';
    document.head.appendChild(script);
    await new Promise((resolve, reject) => { script.onload = resolve; script.onerror = reject; });
  }

  const results = await axe.run(document, {
    runOnly: { type: 'tag', values: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'best-practice'] }
  });

  const report = [];
  report.push(`A11Y AUDIT: ${results.violations.length} violations, ${results.passes.length} passes, ${results.incomplete.length} needs-review`);

  for (const v of results.violations) {
    report.push(`\n[${v.impact?.toUpperCase()}] ${v.id}: ${v.help}`);
    for (const node of v.nodes.slice(0, 5)) {
      report.push(`  Element: ${node.target.join(' > ')}`);
      report.push(`  Fix: ${node.failureSummary?.split('\n')[1] || 'See rule docs'}`);
    }
    if (v.nodes.length > 5) report.push(`  ... and ${v.nodes.length - 5} more elements`);
  }

  return report.join('\n');
})()
```

Report all critical and serious violations as MAJOR severity. Moderate violations as MINOR.

## Step 2: Programmatic Focus Order & Style Check (1 browser action)

Check tab order and focus visibility without pressing Tab:

```javascript
(() => {
  const focusableSelectors = 'a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex], [contenteditable]';

  const allFocusable = [...document.querySelectorAll(focusableSelectors)]
    .filter(el => {
      const ti = el.getAttribute('tabindex');
      if (ti !== null && parseInt(ti) < 0) return false;
      const style = window.getComputedStyle(el);
      if (style.display === 'none' || style.visibility === 'hidden') return false;
      if (el.offsetWidth === 0 && el.offsetHeight === 0) return false;
      return true;
    });

  const withPositiveTabindex = allFocusable.filter(el => parseInt(el.getAttribute('tabindex') || '0') > 0);
  const report = [];
  report.push(`TAB ORDER: ${allFocusable.length} focusable elements`);

  if (withPositiveTabindex.length > 0) {
    report.push(`WARNING: ${withPositiveTabindex.length} elements have positive tabindex (anti-pattern)`);
    withPositiveTabindex.forEach(el => report.push(`  tabindex=${el.getAttribute('tabindex')}: ${el.tagName}${el.id ? '#'+el.id : ''}`));
  }

  // Check focus styles on first 30 elements
  const focusIssues = [];
  for (const el of allFocusable.slice(0, 30)) {
    el.focus();
    const style = window.getComputedStyle(el);
    if (style.outlineStyle === 'none' && style.boxShadow === 'none') {
      focusIssues.push(`${el.tagName}${el.id ? '#'+el.id : ''}${el.className ? '.'+el.className.split(' ')[0] : ''}: no visible focus indicator`);
    }
  }
  document.activeElement?.blur();

  if (focusIssues.length > 0) {
    report.push(`\nFOCUS VISIBILITY ISSUES (${focusIssues.length}):`);
    focusIssues.forEach(f => report.push(`  ${f}`));
  }

  report.push(`\nFOCUS ORDER (first 20):`);
  allFocusable.slice(0, 20).forEach((el, i) => {
    report.push(`  ${i+1}. ${el.tagName}${el.type ? '['+el.type+']' : ''} — "${(el.textContent || el.getAttribute('aria-label') || el.placeholder || '').substring(0,30).trim()}"`);
  });

  return report.join('\n');
})()
```

## Step 3: Focus Trap Check (only when modals/dialogs are present)

Only run this if the page has active modals or dialogs:

```javascript
(() => {
  const dialogs = document.querySelectorAll('[role="dialog"], [aria-modal="true"], dialog[open], .modal.show, .modal.active');
  if (dialogs.length === 0) return 'No active modals/dialogs — focus trap check skipped';

  const report = [];
  dialogs.forEach(d => {
    const focusable = d.querySelectorAll('a[href], button:not([disabled]), input:not([disabled]), [tabindex]:not([tabindex="-1"])');
    const hasClose = d.querySelector('[aria-label*="close" i], [aria-label*="dismiss" i], button.close, .btn-close');
    report.push(`${d.tagName}${d.id ? '#'+d.id : ''}: ${focusable.length} focusable elements, close button: ${hasClose ? 'YES' : 'NO — potential trap'}`);
  });
  return 'FOCUS TRAP ANALYSIS:\n' + report.join('\n');
})()
```

## Step 4: Manual Keyboard Spot-Check (5-10 Tab presses on critical path)

The programmatic checks above catch ~80% of a11y issues. For the remaining 20%, do a targeted manual keyboard test **on the critical path only**:

1. Tab through the primary user flow (login -> main action -> completion). Verify focus moves logically.
2. If there are modals: open one, verify Escape closes it and focus returns to the trigger element.
3. If there are dropdowns/menus: verify arrow keys navigate options and Escape closes.
4. If there are custom widgets (date pickers, comboboxes): verify they're keyboard-operable.

Don't Tab through every element on every page — the programmatic check already verified focus order and styles. Manual testing is only for interaction behaviors that can't be detected via DOM queries.
