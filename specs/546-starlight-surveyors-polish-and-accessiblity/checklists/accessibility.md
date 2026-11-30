# Requirements Quality Checklist: R02-G25-06 polish and accessibility

**Purpose**: Unit tests for the requirements of feature 546 (player impact, deterministic invariants, empty and error
states, originality, code-only visuals and sound, iPad and iPhone layout, tier safety, simulator proof, future D1/D2/D3
evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 536's checklist, after the
items were generated in this skill invocation; every item but CHK001 and CHK004 passed at first reading; they were fixed
in the spec the same day. CHK004 settles the plan's open reading of research R2. CHK012 was read against the shared
player's limits: every root (110 Hz × 1, 9/8, 5/4; 16 s) and every partial (× 5/4, 3/2, 2, 5/2, 3) has whole cycles
at 16 s, and the 4/3 root and its partials at 15 s.

## Player impact

- [x] CHK001 Are the announcement texts given word for word for a turn, a zoom in and out, a lock, an unlock, undo,
  redo, a won commit (campaign or daily, and practice), a failed commit, a level or mode change, a revealed hint and
  every refusal code the adapter can return (the engine's and the game's prefixes read off, and a fallback for codes
  the panel cannot raise)? [Clarity, Spec §Clarifications Q1; FR-R02G2506-002] (fixed 2026-11-29: the `action`
  refusal was named only as "the mirror's `action` words"; since research R4 makes the mirror forward to the plan, the
  sentence is now given word for word in the spec's Q1, from the mirror of R02-G25-04 capitalised)
- [x] CHK002 Is it stated what is never announced or felt (previews, the grabbed ring, inspections, the view orbit and
  its reset, the tutorial's dismissal, the Sound toggle, a gesture's own explanation that sends nothing) and that a
  send the engine refuses from a button, an adjustable element or a gesture step is announced? [Coverage, Spec
  §Clarifications Q1; Edge Cases]
- [x] CHK003 Is the haptic for each outcome stated, including that a commit (or a redo that commits again) plays only
  its outcome, an undo out of a failed play is a `state` with `selection` and a level change or hint has none?
  [Completeness, Spec §FR-R02G2506-003; Clarifications Q1]
- [x] CHK004 Is the progress tail defined once (i counting the preview's pairs projected, inside the viewport and inside
  their lenses; the glare clauses; the checkpoints locked; the verdict; the actions left) and is it unambiguous what
  replaces what when no checkpoint is next? [Clarity, Spec §Clarifications Q1; Research R2; Data model §Progress tail]
  (fixed 2026-11-29: the spec said "every checkpoint locked" replaces "the count", which could mean only the stars
  count; it now says, as research R2, the data model and the contract do, that it replaces both the stars clause and
  "c of K checkpoints locked", and gives the tail's words)

## Deterministic invariants

- [x] CHK005 Is it stated that plans, the summary and both recipes are pure functions of the old and new core (or the
  code, or the hint's text) and that no announcement, haptic, light or sound changes state or digest? [Consistency,
  Spec §FR-R02G2506-003, 004; Clarifications Q1, Q3]
- [x] CHK006 Are the eased elements, their targets (glow 0.7, 1, 0.35 on the play's failure only; won 0 or 1; shells 0
  or 1 keyed by element), durations (0.15 s, 0.45 s under Reduce Flashing), clock and the flicker measure (1/60 s over
  2 s, at most 3 half-range crossings per second, fades over half the range at least 0.4 s) stated in numbers?
  [Measurability, Spec §Clarifications Q3; SC-R02G2506-003]
- [x] CHK007 Do FR-004, the clarification, research R5 … R8 and the contract name the same treatment (blaze, radiance,
  glow and shells faded; `u_motion` 0 and the crystallization at once under Reduce Motion or Reduce Flashing; what the
  player's action changes, the won geometry included, not faded)? [Consistency, Spec §FR-R02G2506-004; Clarifications
  Q3; Research R5 … R8]

## Empty and error states

- [x] CHK008 Are VoiceOver off, sound off, an unavailable or interrupted audio session, a failed sound start, every
  checkpoint locked (no preview), a pose that would not pass (glare included), an outcome waiting in the 0.5 s window
  and bursts of actions defined? [Coverage, Spec §Edge Cases; Clarifications Q1, Q4]
- [x] CHK009 Are a refused adjustable step (gimbal y at ±85°, an end of the zoom list, no action left), undo or redo of
  a won play and a redo out of a failed play's undo defined, each with its words? [Edge Case, Spec §Edge Cases;
  Clarifications Q1, Q2]

## Originality and code-only visuals and sound

- [x] CHK010 Is it stated that every text is original, no recorded, purchased or third-party sound or image is used,
  and the design is the project's own archived design? [Completeness, Spec §Assumptions; Negative Requirements]
- [x] CHK011 Is the visual change feasible in code without a new program (no GLSL change; shell factors as glow-mesh
  vertex data; `u_won` from the eased level; the fallback unchanged)? [Feasibility, Plan §Technical Context; Research
  R6, R7]
- [x] CHK012 Are the audition and ambient recipes stated functions (tone by the quarters of the next checkpoint's stars
  inside, the fifth or a 3 Hz beat by whether it passes; partials by the checkpoints locked, the share inside, the
  actions left and the stage, at most 6 partials, whole cycles, within the shared player's limits) with no recorded
  audio and the toggle off by default? [Clarity, Spec §Clarifications Q4; FR-R02G2506-006]

## Accessibility and layout

- [x] CHK013 Are the panel's labels, values, the adjustable gimbal and zoom elements (their identifiers and the sends
  they make) and the summary element defined in words, with amounts, angles and zooms read without colour or shape?
  [Completeness, Spec §FR-R02G2506-001; Clarifications Q2]
- [x] CHK014 Are Dynamic Type up to the largest accessibility size, Increase Contrast, the iPhone scrolling, rows
  becoming columns and the iPad width (at most 520 points) stated? [Coverage, Spec §FR-R02G2506-005; Clarifications Q5]

## Tier safety and changed tests

- [x] CHK015 Is identical behaviour at level-0, level-1, level-2 and the fallback stated measurably, with a tier change
  or memory warning resetting nothing (the crystal fraction included)? [Measurability, Spec §FR-R02G2506-007;
  Clarifications Q5]
- [x] CHK016 Are the existing tests that change named (the three refusal-line teaching tests and their helper, the
  won-commit render check only if it does not settle) and those expected unchanged? [Traceability, Spec
  §FR-R02G2506-009; Clarifications Q5; Plan §Changed existing assertions]

## Simulator proof

- [x] CHK017 Are the host and simulator proofs stated (scripted plans exact for every code and the five failure causes,
  200 seeded scripts of seed 2_556, level 1 won through the panel's controls, Reduce Motion and Reduce Flashing frames
  still between actions, the sound state table, equal logs across tiers, sim-27.2)? [Measurability, Spec
  §SC-R02G2506-001 … 005; Quickstart]

## Future D1/D2/D3 evidence

- [x] CHK018 Are sound, haptics and VoiceOver on hardware tagged `{device}` and deferred to after
  ImplementationLock-100? [Completeness, Spec §SC-R02G2506-006]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK001 and CHK004 failed at first reading and were fixed in the spec's clarification Q1; every other item passed.
