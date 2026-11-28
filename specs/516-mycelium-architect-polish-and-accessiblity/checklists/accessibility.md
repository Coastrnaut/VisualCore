# Requirements Quality Checklist: R02-G22-06 polish and accessibility

**Purpose**: Unit tests for the requirements of feature 516 (player impact, deterministic invariants, empty and error
states, accessibility, sound, iPad and iPhone layout, tier safety, simulator proof, future D1/D2/D3 evidence)
**Created**: 2026-11-27
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-27, following feature 506's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Player impact

- [x] CHK001 Are the announcement texts given word for word for a placement, clear, seed, unseed, undo, redo, a won
  run, a failed run, a level or mode change and every refusal code the adapter can return (with the engine's prefix
  read, and a fallback text for codes that cannot arise from the panel)? [Clarity, Spec §Clarifications Q1;
  FR-R02G2206-002]
- [x] CHK002 Is it stated whether a revealed hint, moving the cursor or direction, previews, the shown pulse, the view,
  choosing a tool, dismissing the tutorial and the Sound toggle are announced? [Coverage, Spec §Clarifications Q1; Edge
  Cases]
- [x] CHK003 Is the haptic for each outcome stated, including that the run plays only its outcome? [Completeness, Spec
  §Clarifications Q2; FR-R02G2206-003]
- [x] CHK004 Is "terminals reached" defined once (the play's report of the current arrangement) and used the same way
  in the announcements, the summary and the ambient recipe? [Consistency, Spec §Clarifications Q1, Q3, Q4]

## Deterministic invariants

- [x] CHK005 Is it stated that plans are pure functions of the old and new core and that no feedback, light or sound
  changes state or digest? [Consistency, Spec §FR-R02G2206-004, 009; Clarifications Q1, Q2]
- [x] CHK006 Are the faded elements, their targets and durations, the clock they ease by and the flicker measure stated
  in numbers, including the shown pulse stepped back and forth every frame? [Measurability, Spec §Clarifications Q2;
  SC-R02G2206-003]
- [x] CHK007 Do FR-004, the clarification and the plan name the same treatment (glow, each glow shell and the won look
  faded; vein pulses, ripples, fuzz and spores held still under Reduce Motion or Reduce Flashing; player-changed
  elements not faded; shell factors eased as vertex data)? [Consistency, Spec §FR-R02G2206-004; Clarifications Q2;
  Plan §Research R2, R3, R5]

## Empty and error states

- [x] CHK008 Are VoiceOver off, sound off, an unavailable audio session, the audition of a cell where no change can be
  made and bursts of actions defined? [Coverage, Spec §Edge Cases; Clarifications Q3]

## Accessibility and layout

- [x] CHK009 Are the panel's labels, values, the adjustable cursor column and row, direction and pulse elements and the
  summary element defined in words (no control of this game can be locked, so no locked wording is needed)?
  [Completeness, Spec §FR-R02G2206-001; Clarifications Q4]
- [x] CHK010 Are Dynamic Type, Increase Contrast, the iPhone scrolling and the iPad width (at most 520 points) stated?
  [Coverage, Spec §FR-R02G2206-005; Clarifications Q4]

## Sound

- [x] CHK011 Are the audition and ambient recipes stated functions (tone by column, the fifth or a 3 Hz beat, when it
  plays; partials by terminals reached, the weight partial, at most 6 partials within the shared player's limits) with
  no recorded audio and the toggle off by default? [Clarity, Spec §Clarifications Q3; FR-R02G2206-006]

## Tier safety and changed tests

- [x] CHK012 Is identical behaviour at level-0, level-1, level-2 and the fallback stated measurably, with a tier change
  or memory warning resetting nothing? [Measurability, Spec §FR-R02G2206-007; SC-R02G2206-005; Clarifications Q2]
- [x] CHK013 Are the existing tests that change named, the won-look settling frame and the refusal line included?
  [Traceability, Spec §FR-R02G2206-009; Clarifications Q5]

## Simulator proof

- [x] CHK014 Are the host and simulator proofs stated (scripted plans exact, level 1 won through accessibility actions,
  Reduce Motion and Reduce Flashing frames still between actions, the sound state table, equal logs across tiers)?
  [Measurability, Spec §SC-R02G2206-001 … 005]

## Future D1/D2/D3 evidence

- [x] CHK015 Are sound, haptics and VoiceOver on hardware tagged `{device}` and deferred to after
  ImplementationLock-100? [Completeness, Spec §SC-R02G2206-006]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK013 failed at first reading: FR-009 only said "named in the tasks"; it now names the refusal line and the won-look
  settling frame as clarification Q5 does. Every other item passed at first reading.
