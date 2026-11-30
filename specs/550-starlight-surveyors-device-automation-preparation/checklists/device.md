# Requirements Quality Checklist: R02-G25-10 device automation preparation

**Purpose**: Unit tests for the requirements of feature 550 (device rows, scenario set, definition, rows check, release
step, owner steps, the teaching panel's row, no device contact)
**Created**: 2026-11-30
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-30, following feature 540's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Rows and coverage

- [x] CHK001 Is every device row named with its id, title and the earlier tasks it covers (STS-D1 … STS-D9)?
  [Completeness, Spec §Clarifications Q1]
- [x] CHK002 Is every open {device} task of features 541–549 named and mapped to at least one row? [Coverage, Spec
  §User Story 1; Assumptions]
- [x] CHK003 Is the non-gating row (VoiceOver) identified with its reason? [Clarity, Spec §Clarifications Q1, Q3; P-08]
- [x] CHK004 Does the touch-feel row name every gesture of feature 544 (a gimbal-ring drag previewed by the ghost ring
  and sent on release, a pinch that steps the zoom, a tap on a zoom-dial segment, a tap on a pip that locks or unlocks
  a checkpoint, a held press that previews a lock, a tap that inspects, orbit, a double tap that resets the view)?
  [Consistency, Spec §Clarifications Q1; Assumptions]
- [x] CHK005 Does each row quote the right player-facing text (the panel's "Won", "Best: 3 of 3 stars" and "Step 5 of
  5" for the journeys, 546's spoken win announcement for sound)? [Clarity, Spec §Clarifications Q1]
- [x] CHK006 Is the teaching panel's deferred item of feature 545 split without gaps between a gating row (layout,
  legibility, the hint search's frame cost) and the non-gating VoiceOver row? [Coverage, Spec §Clarifications Q1;
  research R6]

## Scenario set and definition

- [x] CHK007 Is the device scenario set listed by name, with the reason the other scenarios stay simulator-only?
  [Completeness, Spec §Clarifications Q2]
- [x] CHK008 Are the definition's location, schema and every row field defined, including the fixed status value?
  [Clarity, Spec §Clarifications Q3; Key Entities]
- [x] CHK009 Is the agreement between the written plan and the definition assigned to a named check or review step?
  [Measurability, Spec §User Story 2]

## Check and release step

- [x] CHK010 Are the check's failure cases defined with named reasons, and is the release step that runs it named?
  [Completeness, Spec §Clarifications Q4; FR-R02G2510-006]
- [x] CHK011 Is it measurable that removals make the check fail (four or more self-tests)? [Measurability, Spec
  §SC-R02G2510-002]
- [x] CHK012 Are pass conditions tied to stated budgets or to "recorded" or a stated observation, including a device
  without a haptic engine? [Clarity, Spec §Clarifications Q5; Edge Cases]

## Owner steps and device contact

- [x] CHK013 Are owner-only device steps listed per row and recorded as BLOCKED_OWNER_ACTION when needed? [Coverage,
  Spec §Canonical overrides; Edge Cases]
- [x] CHK014 Is it stated that no device is contacted and no device number is claimed before the campaign, and is D3's
  operating system rule (iPadOS 26.5, never updated) stated? [Scope, Spec §Canonical overrides; Edge Cases]
- [x] CHK015 Are the prerequisites (545 … 549, recorded before this gate is recorded) stated, so the coverage reads
  their final task lists? [Dependency, Spec §Canonical overrides; Edge Cases]
- [x] CHK016 Is it stated that this feature adds no app code, visuals or layout, that the code-only graphics and their
  licensing stay those of earlier features, and that simulator proof of the game is features 548 and 549?
  [Consistency, Spec §Assumptions]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- Fifteen items passed on the clarified spec; CHK015 failed first: the Edge Cases line "Prerequisites not yet recorded"
  still said 548 was under implementation (it was recorded on 2026-11-30), and was corrected in the spec. CHK009
  passes: the plan-to-definition agreement is a lead review step, as for feature 540.
