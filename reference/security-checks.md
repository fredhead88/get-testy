# Security Testing

Targeted checks for the vulnerabilities that actually affect modern web apps built with frameworks like Next.js, React, and Supabase. Prioritized by real-world incident frequency.

## 1. Service Role Key / Secret Exposure (highest priority)

The most common security incident in Supabase apps is exposing the `service_role` key in client-side code.

Run via `browser_evaluate`:
```javascript
(() => {
  const source = document.documentElement.innerHTML;
  const findings = [];

  // Check for Supabase service role key (starts with eyJ, typically longer than anon key)
  const jwtMatches = source.match(/eyJ[A-Za-z0-9_-]{50,}/g);
  if (jwtMatches && jwtMatches.length > 1) {
    findings.push('SUSPICIOUS: Multiple JWT-like tokens found in page source — verify none is the service_role key');
  }

  // Check for exposed secrets patterns
  const secretPatterns = source.match(/(?:service.?role|secret.?key|private.?key|api.?secret|SUPABASE_SERVICE_ROLE)\s*[:=]\s*['"][^'"]{8,}/gi);
  if (secretPatterns) {
    findings.push('BLOCKER: Possible secret exposure: ' + secretPatterns.map(s => s.substring(0, 40) + '...').join(', '));
  }

  // Check localStorage for tokens
  const storageKeys = Object.keys(localStorage);
  const sensitiveStorage = storageKeys.filter(k => /token|secret|key|password/i.test(k));
  if (sensitiveStorage.length > 0) {
    findings.push('WARNING: Sensitive-looking localStorage keys: ' + sensitiveStorage.join(', '));
  }

  return findings.length ? findings.join('\n') : 'CLEAR: No exposed secrets detected';
})()
```

Also grep the codebase for `NEXT_PUBLIC_.*SERVICE_ROLE` or `NEXT_PUBLIC_.*SECRET` — these env vars are bundled into client-side code.

Report any secret exposure as **BLOCKER**.

## 2. API Route Auth Verification

Every API route and Server Action should enforce auth independently, not rely on middleware alone (CVE-2025-29927 showed middleware can be bypassed).

For each API route discovered in Phase 0:
```javascript
// Run via browser_evaluate for each API route
fetch('/api/[route]', { method: 'GET' }).then(r => r.status)
```

Expected: 401 or 403 without a valid session. If any route returns 200 with data, report as **BLOCKER**.

Also test with manipulated IDs — change `/api/users/123` to `/api/users/124`. Can you access another user's data?

## 3. XSS Spot Check (1 payload per user-visible text field)

React escapes content by default, so runtime XSS is rare. But third-party components, rich text editors, and `dangerouslySetInnerHTML` can still be vulnerable.

For each text field whose content is displayed elsewhere (names, descriptions, comments, bios — NOT search boxes or filters):
1. Enter: `<img src=x onerror=alert('xss')>`
2. Save/submit
3. Navigate to where that content is displayed
4. Check via `browser_evaluate`: does `innerHTML` contain unescaped HTML, or was it rendered as literal text?

Only test fields whose values render on other pages. Skip fields that are only used for filtering/searching/internal processing.

Report any successful XSS execution as **BLOCKER**.

## 4. Cookie Security (1 browser action)

```javascript
(() => {
  const cookies = document.cookie;
  const findings = [];
  if (cookies.includes('sb-') || cookies.includes('supabase')) {
    findings.push('Supabase auth cookies detected — verify HttpOnly and Secure flags via browser DevTools (JS cannot read HttpOnly cookies, so their absence from document.cookie is expected/good)');
  }

  // Check for auth tokens in localStorage (XSS-accessible)
  const authInStorage = Object.keys(localStorage).filter(k => /auth|token|session/i.test(k));
  if (authInStorage.length > 0) {
    findings.push('WARNING: Auth-related data in localStorage (accessible to XSS): ' + authInStorage.join(', '));
  }

  return findings.length ? findings.join('\n') : 'CLEAR: No cookie security issues detected from JS';
})()
```

## 5. RLS Policy Gaps (if Supabase — requires CLI or database access)

This is the highest-impact security check for Supabase apps but cannot be done via browser alone. If the project has Supabase CLI access or a database connection:

- Check that every table in the `public` schema has RLS enabled
- Verify policies exist for SELECT, INSERT, UPDATE, DELETE — not just SELECT
- Test cross-user access: can User A's session read/modify User B's data?

If CLI access is not available, note in the report: "RLS audit requires Supabase CLI or database access — not testable via browser. Run `supabase db lint` or check RLS policies in Supabase dashboard."

## What's Intentionally Excluded

- **SQL injection payloads**: Supabase/PostgREST uses parameterized queries. SQLi is structurally impossible through the client library. If the app uses raw SQL in Postgres functions, that's a code review concern, not a runtime test.
- **Brute force / rate limiting**: Supabase Auth has built-in rate limiting. Testing it wastes tokens on infrastructure you don't control.
- **Source map exposure**: Vercel doesn't serve source maps in production by default.
- **Information disclosure via error pages**: Next.js production mode returns generic error pages.
