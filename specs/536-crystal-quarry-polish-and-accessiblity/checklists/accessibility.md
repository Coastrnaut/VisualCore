# Requirements Quality Checklist: R02-G24-06 polish and accessibility

**Purpose**: Unit tests for the requirements of feature 536 (player impact, deterministic invariants, empty and error
states, accessibility, sound, iPad and iPhone layout, tier safety, simulator proof, future D1/D2/D3 evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 526's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Player impact

- [x] CHK001 Are the announcement texts given word for word for a split, a take-back, a lift, a put-back, undo, redo, a
  won commit, a failed commit, a level or mode change and every refusal code the adapter can return (the engine's
  prefix read, and a fallback text for codes that cannot arise from the panel)? [Clarity, Spec §Clarifications Q1;
  FR-R02G2406-002]
- [x] CHK002 Is it stated whether a plane select or rotate, a revealed hint, cursor moves, previews, inspections, the
  view and the Sound toggle are announced? [Coverage, Spec §Clarifications Q1; Edge Cases]
- [x] CHK003 Is the haptic for each outcome stated, including that a commit (or a redo that commits again) plays only
  its outcome? [Completeness, Spec §Clarifications Q1; FR-R02G2406-003]
- [x] CHK004 Is "target gems exposed" defined once (the target nodes among the report's exposed nodes, as
  `progressDescription` counts them) and used the same way in the announcements, the summary and the ambient recipe?
  [Consistency, Spec §Clarifications Q1, Q4]

## Deterministic invariants

- [x] CHK005 Is it stated that plans are pure functions of the old and new core and that no feedback, light or sound
  changes state or digest? [Consistency, Spec §FR-R02G2406-004, 009; Clarifications Q1, Q3]
- [x] CHK006 Are the faded elements, their targets and durations (0.15 s, 0.45 s under Reduce Flashing), the clock they
  ease by and the flicker measure (60 Hz over 2 s, at most 3 half-range crossings per second) stated in numbers?
  [Measurability, Spec §Clarifications Q3]
- [x] CHK007 Do FR-004, the clarification and the plan name the same treatment (blaze, sparkle and glow shells faded;
  `u_motion` 0 and the lift shown at once under Reduce Motion or Reduce Flashing; player-changed elements not faded)?
  [Consistency, Spec §FR-R02G2406-004; Clarifications Q3; Plan §Research]

## Empty and error states

- [x] CHK008 Are VoiceOver off, sound off, an unavailable audio session, the audition of a cell where no split or lift
  can be made, a pending outcome and bursts of actions defined? [Coverage, Spec §Edge Cases; Clarifications Q1, Q4]

## Accessibility and layout

- [x] CHK009 Are the panel's labels, values, the adjustable column, row and plane elements and the summary element
  defined in words? [Completeness, Spec §FR-R02G2406-001; Clarifications Q2]
- [x] CHK010 Are Dynamic Type, Increase Contrast, the iPhone scrolling and the iPad width (at most 520 points) stated?
  [Coverage, Spec §FR-R02G2406-005; Clarifications Q5]

## Sound

- [x] CHK011 Are the audition and ambient recipes stated functions (tone by column, the fifth or a 3 Hz beat by whether
  the cursor's piece can split or lift; partials by targets exposed, energy left, actions left and stage, at most 6
  partials within the shared player's limits) with no recorded audio and the toggle off by default? [Clarity, Spec
  §Clarifications Q4; FR-R02G2406-006]

## Tier safety and changed tests

- [x] CHK012 Is identical behaviour at level-0, level-1, level-2 and the fallback stated measurably, with a tier change
  or memory warning resetting nothing (the lift rise included)? [Measurability, Spec §FR-R02G2406-007; Clarifications
  Q5]
- [x] CHK013 Are the existing tests that change named, the won-commit settling frame and the refusal line included?
  [Traceability, Spec §FR-R02G2406-009; Clarifications Q5]

## Simulator proof

- [x] CHK014 Are the host and simulator proofs stated (scripted plans exact, level 1 won through accessibility actions,
  Reduce Motion and Reduce Flashing frames still between actions, the sound state table, equal logs across tiers)?
  [Measurability, Spec §SC-R02G2406-001 … 005]

## Future D1/D2/D3 evidence

- [x] CHK015 Are sound, haptics and VoiceOver on hardware tagged `{device}` and deferred to after
  ImplementationLock-100? [Completeness, Spec §SC-R02G2406-006]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK004 failed at plan time: the spec counted targets from the report's exposed nodes, which include plain and critical
  gems; it now counts the target nodes only, as `progressDescription` does. Every other item passed at first reading.
