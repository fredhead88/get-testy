# Data Boundary Testing

## Step 1: Introspect All Fields (1 browser action)

Before testing anything, run this via `browser_evaluate` to detect field types and constraints:

```javascript
(() => {
  const fields = document.querySelectorAll('input, textarea, select');
  return Array.from(fields).map(f => ({
    name: f.name || f.id || f.getAttribute('aria-label') || f.placeholder || '(unnamed)',
    type: f.type || f.tagName.toLowerCase(),
    required: f.required,
    maxLength: f.maxLength > 0 ? f.maxLength : null,
    min: f.min || null,
    max: f.max || null,
    pattern: f.pattern || null,
    accept: f.accept || null,
    options: f.tagName === 'SELECT' ? Array.from(f.options).map(o => o.value) : null,
  }));
})()
```

Use the results to select only relevant tests per field. Don't test numeric boundaries on text fields or date boundaries on email fields.

## Step 2: Chaos String Smoke Test (1 submission)

Fill all text fields with this concatenated chaos string and submit once:

```
<script>alert(1)</script> | 😀👨‍👩‍👧‍👦🇮🇱 | שלום | 中文测试 | &<>"'/ | \u200B\u200C | aaaa...x100
```

If the UI renders without breaking, encoding/XSS/layout issues are unlikely. If something breaks, decompose into individual values to isolate the cause.

For numeric fields, use `0` as the chaos value. For date fields, use `2025-02-29` (invalid non-leap year date).

## Step 3: Batched Boundary Rounds (~8-10 submissions)

Fill ALL fields simultaneously per boundary class, submit, and check:

1. **All empty** — submit with every field blank. Check which fields show required-field validation.
2. **Max length + 1** — for each field with a detected `maxLength`, enter maxLength+1 characters. For fields without maxLength, enter 500 characters.
3. **Type mismatch** — test individually (not batched): "abc" in number fields, "999" in email fields, text in date pickers. These need individual testing because validation messages are field-specific.
4. **Whitespace only** — fill text fields with `"     "`. Submit. Is it accepted as valid?
5. **Leading/trailing whitespace** — fill with `"  test  "`. After save, is it trimmed?
6. **Long single word** — `"aaaa..."` x 200 characters with no spaces. Check for CSS overflow/word-wrap.
7. **Negative numbers** — `-1` in all numeric fields. Check if constraints reject it.
8. **Zero** — `0` in all numeric fields. Is it treated as empty or as valid?

When a batch fails, test fields individually to isolate which one caused the issue.

## Step 4: Field-Specific Edge Cases

Only run tests relevant to detected field types:

**Date fields** (if present):
- Feb 29 on a leap year (2024-02-29) and non-leap year (2025-02-29)
- Far future: 2099-12-31
- Far past: 1900-01-01

**File uploads** (if present):
- 0-byte empty file
- Wrong file type (rename .txt to .jpg if `accept` restricts types)
- Filename with special characters: `"my file (1) [copy].jpg"`
- Oversized file (10MB+ if possible)
- After upload: check Content-Type header on served files, check if URLs are guessable

**Select/dropdown** (if present):
- Use browser devtools to submit a value not in the options list
- Submit with no selection if no default is set

**User-content fields** (names, descriptions, comments — fields whose content is displayed elsewhere):
- Test emoji individually: `👨‍👩‍👧‍👦` (family emoji with ZWJ — breaks `.length` calculations)
- Test Hebrew/Arabic individually if app has RTL users
- These fields warrant individual special-char testing because rendering bugs show up where the content is *displayed*, not where it's entered

After each test: check that the UI doesn't break, error messages are appropriate, and accepted data displays correctly wherever it appears.
