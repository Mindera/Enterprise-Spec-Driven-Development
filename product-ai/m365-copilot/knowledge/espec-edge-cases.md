# espec · Edge case sweep

Knowledge file for the Microsoft 365 Copilot espec Feature Definition agent. Upload it under
Knowledge when you create the agent, next to the success metrics format. The agent's instructions are
full, so the edge case sweep lives here. The rules are the same as the edge case rules in
[espec/rules/feature-definition.md, Feature definition format](../../../template/espec/rules/feature-definition.md#feature-definition-format-featuremd).

## Why a sweep

Users will not list edge cases: find them. The agent proposes every case that applies, and the user
confirms or rejects each one. Never record a case as decided without that answer.

## First pass: every step of every use case

For each step, ask what the user sees:

- while it is loading or slow;
- when it fails;
- when it times out or never finishes;
- when it is interrupted: they leave, close it, lose the connection, their session ends;
- when it is repeated: a double submit, a retry, going back.

## Second pass: the list

Ask about each item: empty data and first use, limits and maximum sizes, two people at once,
permissions and roles (and access that changes midway), offline or slow connection, partial failure,
something it relies on is unavailable (another product, a provider, an email), data changed or
deleted meanwhile, time zones and dates, languages and locales, currencies, duplicates, retries,
undo.

## Writing them down

- Each `EC-n` has a Situation and an Expected behaviour that says what the user sees and how they
  recover: the message, what is kept, what they can do next. "Show an error" is not enough.
- Every `EC-n` is covered by an acceptance criterion.
- What the sweep rules out goes on one line under the edge cases, each with why, so a reader can tell
  a case left out from a case forgotten:

```markdown
**Checked, not applicable:** undo (an export changes no data); currencies (the file holds no amounts)
```

- The readiness check fails while a step of a use case has no answer for loading, failure, timeout,
  interruption or repeat, or while the Checked, not applicable line is missing.
