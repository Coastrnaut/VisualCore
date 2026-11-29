# Requirements Quality Checklist: R02-G24-04 gameplay spatial interaction

**Purpose**: Unit tests for the requirements of feature 534 (picking, cleavage strokes, taps and presses, previews,
inspection, orbit, constants, panel parity, presentation state, accessibility)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 524's checklist; every item
but CHK005 passed at first reading; it was fixed in the spec the same day.

## Picking

- [x] CHK001 Is the pick priority (reverse painter's order: lifted pieces, gems, cells) and each target's hit rule
  stated? [Clarity, Spec §Clarifications Q1]
- [x] CHK002 Is the conversion of a finger point to lattice coordinates on the front face stated so that directions
  and planes never depend on the orbit? [Measurability, Spec §Clarifications Q1; §FR-R02G2404-007]
- [x] CHK003 Is unusable input (non-finite point or size) defined as empty space, and are the gauges, pips and actions
  bars defined as empty space? [Edge Case, Spec §Clarifications Q1]

## Cleavage strokes

- [x] CHK004 Are the direction sectors, the 5° ambiguity band and the nearest-plane rule (k − 0.5, ties to the lower k)
  stated as formulas a test can restate? [Clarity, Spec §Clarifications Q2]
- [x] CHK005 Is the outcome defined for a stroke that starts on every kind of slab target (a plain cell, a gem, a lifted
  piece, bedrock)? [Coverage, Spec §Clarifications Q2; Edge Cases] (fixed 2026-11-29: a press on any slab target
  becomes a stroke after 16 points, its start cell the cell under the touch-down point; a lifted or bedrock start
  previews the kernel's refusal)
- [x] CHK006 Are the stroke's actions, their order, their budget (select free, split one action) and the all-or-nothing
  release rule stated? [Completeness, Spec §FR-R02G2404-001; Clarifications Q2]
- [x] CHK007 Is undo after a stroke defined (one record at a time)? [Clarity, Spec §FR-R02G2404-012; Clarifications Q2]

## Taps, presses and inspection

- [x] CHK008 Are the outcomes of a tap on a plain cell, a lifted piece, a gem, bedrock and empty space each defined, in
  and outside playing? [Completeness, Spec §Clarifications Q3]
- [x] CHK009 Is the preview defined as the kernel's own `apply` on a copy of the play, never a second implementation?
  [Consistency, Spec §FR-R02G2404-006; Clarifications Q2, Q3]
- [x] CHK010 Are the release rules that send or cancel a press preview stated? [Clarity, Spec §Clarifications Q3]
- [x] CHK011 Are the reasons given in words for gestures outside playing, off the slab, on bedrock and for ambiguous
  directions defined verbatim? [Clarity, Spec §Clarifications Q2, Q3; Edge Cases]

## Orbit, constants and panel

- [x] CHK012 Are the orbit rates, bounds and margin stated for every aspect 0.4 … 2.5 (iPhone and iPad layouts)?
  [Measurability, Spec §Clarifications Q4; §SC-R02G2404-004]
- [x] CHK013 Are the gesture constants named and required equal to feature 524's? [Consistency, Spec
  §FR-R02G2404-010]
- [x] CHK014 Are the panel additions listed (buttons only) and panel parity with every certified witness required?
  [Completeness, Spec §FR-R02G2404-011; Clarifications Q5; plan]

## Presentation state, accessibility and evidence

- [x] CHK015 Is it stated which state is presentation only and when it resets? [Completeness, Spec §FR-R02G2404-014]
- [x] CHK016 Are the non-colour cues for ghost fractures, ghost lifts, refusals and inspection defined? [Coverage, Spec
  §FR-R02G2404-013]
- [x] CHK017 Are the host and simulator proofs countable (500 seeded cases, 200 previews, 12 simulator cases, 100
  witnesses), with a fixed seed? [Measurability, Spec §Clarifications Q5; §SC-R02G2404-001 … 007]

## Scope

- [x] CHK018 Is touch feel recorded as a `{device}` item for D1/D2/D3, are excluded items listed, and are licence and
  originality stated? [Completeness, Spec §Canonical overrides; §SC-R02G2404-008; Excluded scope]

## Notes

- `/speckit-implement` reads these markers and does not change them.
