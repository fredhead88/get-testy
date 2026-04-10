# Visual Testing

## Step 1: DOM Layout Checker (run first, at each breakpoint)

Run this via `browser_evaluate` at each breakpoint. It catches overflow, overlap, truncation, touch targets, and collapsed containers as TEXT — no screenshots needed for structural issues.

```javascript
(() => {
  const issues = [];
  const vw = window.innerWidth;

  // Horizontal overflow
  if (document.documentElement.scrollWidth > vw) {
    issues.push(`OVERFLOW: Page has horizontal scroll (${document.documentElement.scrollWidth}px vs ${vw}px viewport)`);
  }

  // Elements causing overflow
  document.querySelectorAll('*').forEach(el => {
    const rect = el.getBoundingClientRect();
    if (rect.width > 0 && rect.right > vw + 5) {
      issues.push(`OVERFLOW: <${el.tagName}${el.className ? '.' + el.className.split(' ')[0] : ''}> extends ${Math.round(rect.right - vw)}px beyond viewport`);
    }
  });

  // Text truncation without ellipsis
  document.querySelectorAll('*').forEach(el => {
    if (el.children.length === 0 && el.textContent.trim()) {
      const style = getComputedStyle(el);
      if (el.scrollWidth > el.clientWidth + 2 && style.textOverflow !== 'ellipsis' && style.overflow !== 'hidden') {
        issues.push(`TRUNCATION: Text in <${el.tagName}${el.className ? '.' + el.className.split(' ')[0] : ''}> overflows without ellipsis`);
      }
    }
  });

  // Overlapping interactive elements
  const interactives = document.querySelectorAll('button, a, input, select, textarea, [role="button"]');
  const rects = Array.from(interactives).map(el => ({el, rect: el.getBoundingClientRect()})).filter(r => r.rect.width > 0);
  for (let i = 0; i < rects.length; i++) {
    for (let j = i + 1; j < rects.length; j++) {
      const a = rects[i].rect, b = rects[j].rect;
      if (a.left < b.right && a.right > b.left && a.top < b.bottom && a.bottom > b.top) {
        issues.push(`OVERLAP: <${rects[i].el.tagName}> and <${rects[j].el.tagName}> overlap at (${Math.round(a.left)},${Math.round(a.top)})`);
      }
    }
  }

  // Touch targets too small (mobile only)
  if (vw < 768) {
    interactives.forEach(el => {
      const rect = el.getBoundingClientRect();
      if (rect.width > 0 && (rect.width < 44 || rect.height < 44)) {
        issues.push(`TOUCH: <${el.tagName}${el.className ? '.' + el.className.split(' ')[0] : ''}> is ${Math.round(rect.width)}x${Math.round(rect.height)}px (min 44x44)`);
      }
    });
  }

  // Collapsed containers
  document.querySelectorAll('main, section, article, [role="main"]').forEach(el => {
    if (el.getBoundingClientRect().height < 1 && el.children.length > 0) {
      issues.push(`COLLAPSED: <${el.tagName}${el.className ? '.' + el.className.split(' ')[0] : ''}> has children but zero height`);
    }
  });

  // Off-screen elements
  document.querySelectorAll('button, a, [role="button"], nav, header, main, form').forEach(el => {
    const rect = el.getBoundingClientRect();
    if (rect.width > 0 && rect.height > 0 && (rect.right < 0 || rect.bottom < 0 || rect.left > vw)) {
      issues.push(`OFFSCREEN: <${el.tagName}${el.className ? '.' + el.className.split(' ')[0] : ''}> is positioned off-screen`);
    }
  });

  return issues.length ? issues.join('\n') : 'ALL CLEAR: No layout issues detected';
})()
```

## Step 2: Run DOM Check at 3 Breakpoints

Resize viewport using Playwright and run the DOM checker at each:

| Breakpoint | Width | Covers |
|-----------|-------|--------|
| Mobile | 375px | Smartphones (~55-60% of mobile traffic) |
| Tablet | 768px | Tablet portrait, small laptops |
| Desktop | 1280px | Standard laptops (~40-50% of desktop) |

Also spot-check breakpoint boundaries (767px and 769px) where CSS transitions happen.

## Step 3: Screenshot Safety Net (2 per page)

After DOM checks, take screenshots at **375px and 1280px** for each tested page. The DOM checker catches structural issues (overflow, overlap, truncation) but cannot catch:
- Visual appearance (wrong colors, broken images, font rendering)
- Spacing aesthetics (margins/padding that are technically valid but look wrong)
- Elements that are technically positioned correctly but visually confusing

For each screenshot, evaluate:
1. **Layout integrity** — Anything visually off that the DOM checker missed?
2. **Spacing consistency** — Are margins/padding consistent between similar elements?
3. **Text readability** — Any text too small, clipped, or lost against its background?
4. **Interactive element visibility** — Can you identify all clickable elements? Do buttons look like buttons?

## RTL Testing (only if RTL content was detected in Phase 0)

1. Use `browser_evaluate` to set `document.documentElement.setAttribute('dir', 'rtl')` and `document.documentElement.setAttribute('lang', 'he')`.
2. Run the DOM layout checker script (Step 1) — catches structural RTL breakage as text.
3. Only take RTL screenshots if the DOM checker flags issues or the app has significant RTL content.
