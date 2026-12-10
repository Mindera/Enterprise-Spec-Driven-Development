# Remove feature flag: <flag name>

**Introduced by:** PROJ-123 · **Flag:** <name> · **Turned on by:** <who, from the feature definition>

## Why
<!-- One line: what the flag was created to release. A flag that outlives its release is a second
     path to test and a switch that can turn a shipped feature off. -->

## Remove when
<!-- The flag is on for everyone it is meant for, and has stayed on: the condition and the date, from
     "Turned on" in the feature definition and the Rollout of the tech proposal. -->

## Also released behind it
<!-- Every ticket that shares the flag. The removal waits for all of them. "Nothing" when it gates
     this feature only. -->

## Done when
- The flag, and everything that exists only while it is off, is gone from the code, the
  configuration and the flag system.
- Users see what they see today with the flag on.
- The pull request says `espec: no behaviour change`: a flag is not behaviour, so no spec changes.
