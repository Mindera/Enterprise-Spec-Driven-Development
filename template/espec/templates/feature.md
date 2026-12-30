<!-- espec:feature-definition v1 -->
# Feature: <title>

**Ticket:** <PROJ-123 or issue URL> · **Product owner:** <name> · **UI design:** <name or none> · **Status:** Draft

## Human aimed summary

<!-- Two or three short lines anyone can read in ten seconds: what we are building, for whom and why
     it matters. Plain words, no ids, no jargon, no how. Write it last, from the sections below. -->

## Why

<!-- The problem or opportunity, who has it, and what happens if we do nothing. -->

## What

<!-- The change in plain words, from the user's point of view. No solution. -->

## Users and personas

<!-- Who is affected and how their day changes. -->

## Use cases

### UC-1: <name>
- **Actor:**
- **Trigger:**
- **Preconditions:**
- **Main flow:**
  1.
  2.
- **Outcome:**
- **Alternative flows:**

## Edge cases

### EC-1: <name>
- **Situation:**
- **Expected behaviour:**

**Checked, not applicable:** <item of the edge case sweep> (<why>)

## Out of scope

-

## Acceptance criteria

### AC-1: <name> (covers UC-1)
- **GIVEN**
- **WHEN**
- **THEN**

## UI design

<!-- Flows, screens and states (empty, loading, error, success), content and tone, accessibility, links.
     Screens and no designs yet: the prototype line first (espec/rules/feature-definition.md, Prototype). No screens: "Not needed"
     with the reason. -->

## Constraints

<!-- Business, legal, compliance, brand, timing, markets, devices. Outcomes, not mechanisms. -->

## Feature flag

<!-- Always answered: is this feature, or the epic it belongs to, released behind a feature flag?
     With "No", keep the first line and its reason and delete the others. -->

- **Required:** <Yes or No and why>
- **Flag:** <its name or the ticket that introduces it or new>
- **Shared with:** <the epic or the tickets released behind the same flag or nothing>
- **While it is off:** <what users see>
- **Turned on:** <by whom and when or on what condition>

## Success metrics

<!-- Read after release, by a person or an automation (espec/rules/feature-definition.md, Measuring success). Keep the ids,
     the headings and the bold keys as they are: they are what a script reads.
     Target and Must stay are comparisons: >= 60%, < 5, <= 1.5s, >= baseline - 1pt.
     Dates are YYYY-MM-DD or release + 60d; a window is "release to release + 30d".
     Design is A/B test, Staged rollout, Before and after, or None with the reason.
     Add one SM-n per number that says it worked and one GM-n per number that must not get worse.
     No guardrail: replace the GM-1 block with the line "**Guardrails:** none, because ...". -->

**Objective:** <business outcome> · **KPI:** <team or company KPI>

### ROI
- **Value:** <value per month or year and the SM-n that shows it>
- **Cost:** <cost to build and run as far as product knows>
- **Payback:** <when the value covers the cost or not estimated and why>

### SM-1: <name>
- **Role:** Primary
- **Measure:** <what is counted over whom>
- **Source:** <dashboard or report or analytics event>
- **Baseline:** <value and when it was read>
- **Target:** <comparison>
- **Read on:** <release plus days or a date>
- **Owner:** <who reads it>

### GM-1: <name>
- **Measure:** <what must not get worse>
- **Source:** <dashboard or report or analytics event>
- **Baseline:** <value and when it was read>
- **Must stay:** <comparison>
- **Watched:** <window>
- **If breached:** <turn the flag off or roll back or stop the experiment or tell the owner>
- **Owner:** <who watches it>

### Experiment
- **Design:** <design>
- **Unit:** <user or organisation or account>
- **Groups:** <control and treatment shares>
- **Decides on:** SM-1
- **Minimum effect:** <smallest change worth detecting>
- **Confidence:** 95%
- **Runs:** <window>
- **Ship when:** SM-1 meets its target and no GM-n is breached

<!-- When the analytics follow-up applies (analytics.follow_up in config.yaml, or this ticket asks for
     it), a section named Analytics goes here: the analytics ticket, its status and what is measured
     (espec/rules/analytics.md, Analytics follow-up). -->

## Open questions

- None
