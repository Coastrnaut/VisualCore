# Requirements Quality Checklist: R03-F08 — Round 3 touch, camera and accessibility

**Purpose**: Unit tests for the requirements of R03-F08. The checklist covers completeness, clarity, accessibility,
GLSL ES 3.00 portability, determinism, memory, performance, licensing, originality, paid content, privacy, no-ads, and
testing and evidence.
**Created**: 2026-12-02
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-02 under the owner's standing delegation. A failed item was corrected in the specification or plan first, and
the correction is named. A checked box is never evidence of a property: each property is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are all six pieces named with inputs and outputs (camera, gesture map, controls, element model, platform
  adapter, dials, surface clues, HUD scale)? [Spec §FR-R03F08-001…010; contract]
- [x] CHK002 Is each of the four Round 3 control kinds mapped to the pieces it uses? [Plan §Pre-mortem; spec §Coverage]
- [x] CHK003 Is the "Reset view" action specified, including where it lives and when it is shown? [Clarifications Q5]

## Clarity
- [x] CHK004 Is the gesture-to-camera mapping exact (signs, deltas from cumulative values, default sensitivity)?
  [Clarifications Q1]
- [x] CHK005 Is an element's frame and visibility rule exact (box corners, behind-camera rule, viewport clip)?
  [Clarifications Q2]
- [x] CHK006 Is the surface-clue coordinate exact (dominant axis, tie order, projection axes, cell formula)?
  [Clarifications Q3; contract]
- [x] CHK007 Is the HUD scale curve stated with its cap and its 44-point minimum? [Clarifications Q4]

## Accessibility and UX
- [x] CHK008 Are VoiceOver reading order, labels, values, adjustable actions and named actions all specified?
  [Spec §FR-R03F08-006, FR-R03F08-007]
- [x] CHK009 Is the Reduce Motion behaviour stated (reset with no animation and no inertia), and is Reduce Flashing's
  owner named? [Spec §FR-R03F08-003, Edge Cases]
- [x] CHK010 Are colour-independent clues required on 3D surfaces, with a measurable difference between them?
  [Spec §FR-R03F08-009, SC-R03F08-006]
- [x] CHK011 Is it stated that Switch Control uses the same elements and actions as VoiceOver? [Spec §Overrides;
  corrected 2026-12-02: Switch Control is listed among the users, and the platform elements serve both]

## GLSL ES 3.00 portability
- [x] CHK012 Is the clue function required to be a library include with no `#version` and a CPU twin, and to be
  checked on both runtimes? [Spec §FR-R03F08-009; research D6]

## Determinism
- [x] CHK013 Are the camera and element model pure functions with fixed fixtures, and is camera state kept out of
  gameplay snapshots? [Spec §Replay]

## Edge cases
- [x] CHK014 Are these cases addressed: non-finite gestures, a pinch outside its range, rotate without opt-in, hidden
  objects, missing or orphan descriptions, dials at their end values, and invalid limits? [Spec §Edge Cases]

## Memory and performance
- [x] CHK015 Are the limits stated (1,024 objects, 2.0 HUD maximum, frames of at most 256 × 256), and is model build
  time measured rather than asserted? [Spec §Limits; plan §Technical Context]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK016 Is it stated that only public Apple accessibility APIs are used, and that nothing touches purchase, ads,
  data or network? [Plan Constitution VIII, XII]

## Testing and evidence
- [x] CHK017 Does every success criterion carry a count or a tolerance? [Spec §SC-R03F08-001…008]
- [x] CHK018 Are the evidence types named? They are: run-check exits; element read-back on the simulators, as a replay
  independent of the model; clue frames with pixel differences and a CPU twin; simulator result bundles; and device
  samples (gesture feel, speech, audits) after ImplementationLock-100. [Plan §Tests]

## Consistency
- [x] CHK019 Do the spec, contract and data model agree on names, limits and reason codes? [Contract; data-model]
- [x] CHK020 Are the existing camera, arbiter, history, step and clue types required to keep their behaviour?
  [Spec §FR-R03F08-012]

## Notes
- `/speckit-implement` reads these markers and does not change them.
