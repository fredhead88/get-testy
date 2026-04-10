# Resilience & Chaos Testing

Test what happens when things go wrong. This is where the nastiest production bugs hide.

## Network Failure Testing

Use Playwright MCP's `browser_route` to mock API failures:
```
Mock each API endpoint to return 500 Internal Server Error.
Mock each API endpoint to return 404 Not Found.
Mock each API endpoint to return empty body / malformed JSON.
Mock each API endpoint to return after a 10-second delay (timeout behavior).
```

For each mock:
- Does the UI show a useful error message?
- Can the user retry?
- Does the app crash or become unresponsive?
- Any unhandled promise rejection errors in console?

## Offline Mode

Use `browser_network_state_set` (if available) or `browser_evaluate` to go offline:
- Does the app indicate it's offline?
- Is any data lost?
- Come back online — does it recover? Does it duplicate data?

## Rapid/Chaotic Interactions

- **Double-submit:** Click a submit button twice rapidly. Is the item created twice?
- **Rapid navigation:** Click multiple nav links in quick succession. Does it end up on the right page?
- **Spam clicks:** Click a delete button 5 times fast. Any errors?
- **Type during loading:** Start typing in a search field while results are still loading from a previous query.

## Browser State Chaos

- **Refresh during submission** — Hit reload while a form is submitting. What happens?
- **Back after destructive action** — Delete an item, then press back. What do you see?
- **Duplicate tab** — Open the same page in a second tab. Edit in both. Save both. What happens?
- **Expired/cleared session** — Clear cookies/localStorage mid-session. Try to continue. Does it fail gracefully or crash?
