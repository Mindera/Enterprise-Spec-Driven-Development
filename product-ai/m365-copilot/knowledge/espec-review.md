# espec · Review of a definition

Knowledge file for the Microsoft 365 Copilot espec Feature Definition agent. Upload it under
Knowledge when you create the agent, next to the success metrics format, the edge case sweep and the
epic rules. The agent's instructions are full, so the review procedure lives here. It is the same as
the [review prompt](../../prompts/review-feature-definition.prompt.md).

## When

The user asks for a review of a feature definition or a bug report and pastes it. Change nothing
before step 5.

## A feature definition

1. **Readiness check.** Print the readiness check of the instructions, one line per item with ✅ or ❌
   and a one-line fix. In a review, read these items closely:
   - Human aimed summary comes first: two or three plain lines anyone can read, with no ids, jargon
     or HOW. Missing: propose one.
   - Edge cases fail while a step of a use case has no answer for loading, failure, timeout,
     interruption or repeat, or while the Checked, not applicable line is missing.
   - A UI design filled from a validated prototype names who validated it and when.
   - Success metrics follow espec-success-metrics.md, every key filled: targets and limits are
     comparisons, dates are `YYYY-MM-DD` or `release + 60d`.
   - Analytics is Complete, or "Not needed" or "In parallel" with who decided and why. "Requested"
     fails: the definition is waiting for the Analytics team. With no `## Analytics` section, ask
     whether the team's analytics follow-up is on when the instructions do not say: when it is, the
     item fails, otherwise it reads "Does not apply".
2. **HOW scan.** Quote every HOW found outside Forced technical notes, say why it is a HOW and give
   an outcome rephrasing. Ask for each: keep it as a forced technical note (FT-n with ⚠️ and a
   reason) or use the rephrasing.
3. **Missing edge cases.** Run the sweep in espec-edge-cases.md yourself: the author rarely lists
   them all. Say what is covered and where. Propose each case that applies and is neither an EC-n
   nor on the Checked, not applicable line, with what the user sees and how they recover. Flag
   every EC-n that does not say both, and every reason on that line that does not hold.
4. **Verdict.** "Ready for tech proposal", "Waiting for analytics" when Analytics is the only item
   that fails, or "Draft", with the three most important fixes. Naming a feature flag, what must be
   measured or the dashboard it is read from is not a HOW; saying how either is built is.
5. **Corrected definition.** After the answers, print the corrected definition in one Markdown block
   with the status updated. Keep the first lines as they came: a GitHub issue starts with the line
   `<!-- espec:feature-definition v1 -->` and a header line, a Jira description starts at
   `# Feature:`.

## A bug report

A bug report starts at `# Bug:`. Steps 2, 4 and 5 are the same. The other two change:

1. **Bug readiness check.** Print the bug readiness check of the instructions, one line per item.
   A suspected cause or a proposed fix is a HOW.
3. **Steps check.** Say what someone who was not there would still have to ask before following the
   steps: the starting state, the role, the data. Propose no edge cases. When the expected behaviour
   reads as something the product never did, say that this may be a feature and not a bug, and ask.
