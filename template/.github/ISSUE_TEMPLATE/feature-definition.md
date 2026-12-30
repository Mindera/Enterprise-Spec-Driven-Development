---
name: Feature definition
about: Product definition of a feature. What and why, never how. Written with /espec:feature-definition.
title: "Feature: <title>"
labels: feature-definition
---

<!-- espec:feature-definition v1 -->
# Feature: <title>

**Ticket:** this issue · **Product owner:** <name> · **UI design:** <name or none> · **Status:** Draft

## Human aimed summary
<two or three plain lines: what we are building, for whom, and why it matters>

## Why

## What

## Users and personas

## Use cases

### UC-1: <name>
- **Actor:**
- **Trigger:**
- **Preconditions:**
- **Main flow:**
  1.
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

## Constraints

## Feature flag

- **Required:** <Yes or No, and why>
- **Flag:** <its name, the ticket that introduces it, or new>
- **Shared with:** <the epic or the tickets released behind the same flag, or nothing>
- **While it is off:** <what users see>
- **Turned on:** <by whom, and when or on what condition>

## Success metrics
**Objective:** <business outcome> · **KPI:** <the KPI it feeds>

### ROI
- **Value:** <per month or year, and the SM-n that shows it>
- **Cost:** <to build and run, as far as product knows>
- **Payback:** <when, or not estimated and why>

### SM-1: <name>
- **Role:** Primary
- **Measure:** <what is counted, over whom>
- **Source:** <dashboard, report or analytics event>
- **Baseline:** <value and when it was read>
- **Target:** <comparison, such as >= 60%>
- **Read on:** <release + 60d or a date>
- **Owner:** <who reads it>

### GM-1: <name>
- **Measure:** <what must not get worse>
- **Source:** <dashboard, report or analytics event>
- **Baseline:** <value and when it was read>
- **Must stay:** <comparison, such as <= 1.5s>
- **Watched:** <release to release + 30d>
- **If breached:** <turn the flag off, roll back, stop the experiment or tell the owner>
- **Owner:** <who watches it>

### Experiment
- **Design:** <A/B test, Staged rollout, Before and after, or None and why>
- **Unit:** <user, organisation or account>
- **Groups:** <control 50%, treatment 50%>
- **Decides on:** SM-1
- **Minimum effect:** <the smallest change worth detecting>
- **Confidence:** 95%
- **Runs:** <release to release + 28d>
- **Ship when:** SM-1 meets its target and no GM-n is breached

## Open questions

- None
