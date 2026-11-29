# Requirements Quality Checklist: R02-G24-10 device automation preparation

**Purpose**: Unit tests for the requirements of feature 540 (device rows, scenario set, definition, rows check, release
step, owner steps, no device contact)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 530's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Rows and coverage

- [x] CHK001 Is every device row named with its id, title and the earlier tasks it covers (CQ-D1 … CQ-D8)?
  [Completeness, Spec §Clarifications Q1]
- [x] CHK002 Is every open {device} task of features 531–539 named and mapped to at least one row? [Coverage, Spec
  §User Story 1; Assumptions]
- [x] CHK003 Is the non-gating row (VoiceOver) identified with its reason? [Clarity, Spec §Clarifications Q1, Q3; P-08]
- [x] CHK004 Does the touch-feel row name every gesture of feature 534 (a cleavage stroke that previews and sends a
  plane's split, a tap that lifts or puts back a loose piece, a held press that previews a lift, a tap that inspects a
  gem or bedrock cell, a double tap that resets the view, orbit)? [Consistency, Spec §Clarifications Q1; Assumptions]
- [x] CHK005 Does each row quote the right player-facing text (the panel's "Won" and "Best: 3 of 3 stars" for the
  journeys, 536's spoken win announcement for sound)? [Clarity, Spec §Clarifications Q1]

## Scenario set and definition

- [x] CHK006 Is the device scenario set listed by name, with the reason the other scenarios stay simulator-only?
  [Completeness, Spec §Clarifications Q2]
- [x] CHK007 Are the definition's location, schema and every row field defined, including the fixed status value?
  [Clarity, Spec §Clarifications Q3; Key Entities]
- [x] CHK008 Is the agreement between the written plan and the definition assigned to a named check or review step?
  [Measurability, Spec §User Story 2]

## Check and release step

- [x] CHK009 Are the check's failure cases defined with named reasons, and is the release step that runs it named?
  [Completeness, Spec §Clarifications Q4; FR-R02G2410-006]
- [x] CHK010 Is it measurable that removals make the check fail (four or more self-tests)? [Measurability, Spec
  §SC-R02G2410-002]
- [x] CHK011 Are pass conditions tied to stated budgets or to "recorded" or a stated observation? [Clarity, Spec
  §Clarifications Q5]

## Owner steps and device contact

- [x] CHK012 Are owner-only device steps listed per row and recorded as BLOCKED_OWNER_ACTION when needed? [Coverage,
  Spec §Canonical overrides; Edge Cases]
- [x] CHK013 Is it stated that no device is contacted and no device number is claimed before the campaign, and is D3's
  operating system rule (iPadOS 26.5, never updated) stated? [Scope, Spec §Canonical overrides; Edge Cases]
- [x] CHK014 Are the prerequisites (535 … 539, recorded before this gate is recorded) stated, so the coverage reads
  their final task lists? [Dependency, Spec §Canonical overrides; Edge Cases]
- [x] CHK015 Is it stated that this feature adds no app code, visuals or layout, and that simulator proof of the game
  is features 538 and 539? [Consistency, Spec §Assumptions]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- All fifteen items passed on the clarified spec: the clarify step had already brought the gesture list, the device
  scenario set, the journey wording and the prerequisites line in line with the answers (commit cc960aaa9). CHK008
  passes: the plan-to-definition agreement is a lead review step, as for feature 530.
