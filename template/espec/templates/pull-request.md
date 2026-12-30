# <PR title: verb-first, ending with the ticket key in parentheses>

**Change:** `espec/changes/<change-name>/` · **Ticket:** <key or URL> · **Tech proposal:** [tech-proposal.md](tech-proposal.md) (Approved) · **Tasks:** <done>/<total>

<!-- Spec hub: one ## block per code pull request, naming the repository; the block is that pull
     request's description. Its header links the spec pull request and the change folder at a fixed
     commit, <hub URL>/tree/<commit>/espec/changes/<change-name>, never tree/main: the archive moves
     the folder and that link breaks. -->

## Summary

<!-- 3 to 6 sentences a reviewer or a product manager can read without the code:
     what users can do now, what changed for operators, what did not change. -->

## Proposal versus implementation

<!-- One row per decision (D-n), endpoint, data model element, rollout step and forced note (FT-n)
     in the tech proposal. "As proposed" when identical. Every difference has a reason. -->

| Item | Tech proposal | Implementation | Why it differs |
|------|---------------|----------------|----------------|
| D-1 <decision> | | As proposed | |

## Behaviour delivered

<!-- One row per acceptance criterion. "Where it lives" is the entry point a reviewer opens first. -->

| AC | Scenario | Where it lives | Verified by |
|----|----------|----------------|-------------|
| AC-1 | <capability> › <requirement> › <scenario> | <path> | <test>, Q.1 |

## Deviations and deferred work

<!-- Unchecked tasks with reasons, scope surfaced during implementation and how it was resolved,
     anything product must know. Write "None" when empty. -->

## How to review

<!-- Suggested reading order: entry points, then the core, then tests. One line per path. -->

1.

## Verification

<!-- Commands run and their result, QA verification results per Q.n with environment, manual checks. -->

## Security validation

<!-- One of three. Passed: "Security validation passed: <platforms>, <tool> <rubric version>, <date>".
     Skipped: "Security validation skipped: <reason>" (no access to the tool, not a mobile app, security.tool
     is none). Findings: the alert line, one row per finding and a link to security-report.md. The alert
     is "⚠️ Security findings: fix before merge" while a finding sits in a file the change touches, and
     "⚠️ Security findings: pre-existing, not from this change" when every finding left is pre-existing. -->

## Rollout

<!-- Flags and their default, migrations and their order, config changes, backward compatibility,
     rollback. As implemented, not as proposed. Say who has the change once this merges: nobody yet,
     some users, or everyone it is meant for. -->

## Release note

<!-- Three lines, pasteable into the ticket: what shipped, which capabilities changed, what was deferred. -->
