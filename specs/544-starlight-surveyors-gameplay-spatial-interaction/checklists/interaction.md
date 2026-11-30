# Requirements Quality Checklist: R02-G25-04 gameplay spatial interaction

**Purpose**: Unit tests for the requirements of feature 544 (picking, gimbal-ring sweeps, pinch and zoom dial, pip
locks, taps and presses, previews, inspection, orbit, constants, panel parity, presentation state, accessibility)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 534's checklist; every item
but CHK002, CHK007 and CHK011 passed at first reading; they were fixed in the spec the same day.

## Picking

- [x] CHK001 Is the pick priority (reverse painter's order: sprites, pips and dial segments, lens rings, plate and bezel
  as hiding empty space, gimbal rings) and each target's hit rule stated? [Clarity, Spec §Clarifications Q1;
  §FR-R02G2504-007]
- [x] CHK002 Does every pick rule that compares candidates name a deterministic tie-break (sprites and lenses later
  first, pips by nearest centre, rings by nearest centre line)? [Clarity, Spec §Clarifications Q1; §FR-R02G2504-007]
  (fixed 2026-11-29: equally near pips go to the lower index, in the spec's Q1 and FR-R02G2504-007 and in research R3)
- [x] CHK003 Is the conversion of world extents to view points stated, and is a ring drag read around the projection of
  O through the touch-down camera so turning never depends on how the ring is seen? [Measurability, Spec
  §Clarifications Q1; §FR-R02G2504-001]
- [x] CHK004 Are unusable input (non-finite point or size), the never-target elements, the plate and bezel, the actions
  bars and the rest of the gauge plate defined as empty space? [Edge Case, Spec §Clarifications Q1; Edge Cases]

## Gimbal-ring sweeps

- [x] CHK005 Are the sweep's unwrapping, the fold into (−180°, 180°], the 24-point dead zone, the 15° detent and the
  truncation toward zero stated as formulas a test can restate? [Clarity, Spec §Clarifications Q2; §FR-R02G2504-001]
- [x] CHK006 Is the counter-clockwise = +1 sign checked against the drawn outer ring and declared a convention, made
  visible before sending, for the tilting middle and inner rings? [Consistency, Spec §Clarifications; Q2; Assumptions]
- [x] CHK007 Is the outcome defined for a press that travels 16 points from every kind of start (a ring, a star mark, a
  lens ring, a pip, a dial segment, empty space), in and outside playing? [Coverage, Spec §Clarifications Q2, Q3; Edge
  Cases] (fixed 2026-11-29: a press on any target but a ring, or on empty space, that travels 16 points turns, sends and
  inspects nothing and clears any preview; it says "Start on a gimbal ring to turn it" while playing and the stage
  reason outside playing)
- [x] CHK008 Are the partial acceptance (steps up to the first refusal), one record per step, the recomputation on the
  releasing snapshot, the drop after an engine refusal and undo one record at a time stated? [Completeness, Spec
  §FR-R02G2504-001, 012, 015; Clarifications Q2]

## Pinch and zoom dial

- [x] CHK009 Are the two-finger arbitration (the 0.8 … 1.25 band, 16 points of mean travel, the 10-point smallest start,
  decided once) and the pinch step count ln(ratio) / ln 1.25 stated? [Clarity, Spec §Clarifications Q2;
  §FR-R02G2504-003; Edge Cases]
- [x] CHK010 Are the dial's sector rule (gaps split between neighbours), the i − c steps of a tap, the current-segment
  words and the press preview stated? [Completeness, Spec §Clarifications Q1, Q2; §FR-R02G2504-003]

## Taps, presses and inspection

- [x] CHK011 Are the outcomes of a tap on the lock pip, the unlock pip, another pip, a star mark, a lens ring, a ring, a
  dial segment and empty space each defined, in and outside playing? [Completeness, Spec §Clarifications Q3, Q4]
  (fixed 2026-11-29: a single tap on empty space changes nothing, the inspection included; a second within 0.35 s and
  22 points resets the view)
- [x] CHK012 Is the preview defined as the kernel's own `apply` on a copy of the play, single steps stopping at the
  first refusal, never a second implementation? [Consistency, Spec §FR-R02G2504-002, 006; Clarifications Q2, Q3]
- [x] CHK013 Are the release rules that send or cancel a press preview stated (over the same pip or segment; travel of
  16 points; a still press that never previewed)? [Clarity, Spec §Clarifications Q3; Edge Cases]
- [x] CHK014 Are the reasons given in words for the stages, the `axis`, `range` and `zoom` payloads, the budget, the
  zoom already set and a drag from empty space defined verbatim? [Clarity, Spec §Clarifications Q2, Q3;
  §FR-R02G2504-009]
- [x] CHK015 Is it stated that the kernel's `lock` and `unlock` refusals cannot come from a pip and stay reachable from
  the panel? [Coverage, Spec §Clarifications Q3; Edge Cases; §SC-R02G2504-007]

## Orbit, constants and panel

- [x] CHK016 Are the orbit rates, bounds, refit and margin stated for every aspect 0.4 … 2.5 (iPhone and iPad layouts),
  with the authored orbit equal to feature 543's camera and no free camera zoom? [Measurability, Spec §Clarifications
  Q4; §FR-R02G2504-008; §SC-R02G2504-004]
- [x] CHK017 Are the gesture constants named, the shared ones required equal to feature 534's, and only event timestamps
  read? [Consistency, Spec §FR-R02G2504-010; Assumptions]
- [x] CHK018 Are the panel additions listed (buttons only) and panel parity with every certified witness required?
  [Completeness, Spec §FR-R02G2504-011; Clarifications Q5; plan]

## Presentation state, accessibility and evidence

- [x] CHK019 Is it stated which state is presentation only and when it resets? [Completeness, Spec §FR-R02G2504-006,
  014]
- [x] CHK020 Are the non-colour cues for ghost rings, previewed stars, grabbed and inspected targets and refusals
  defined, and drawable with feature 543's existing materials (no GLSL change)? [Coverage, Spec §FR-R02G2504-013;
  plan; research R17]
- [x] CHK021 Are the host and simulator proofs countable (500 seeded cases, 200 previews, 12 simulator cases on iOS 27,
  100 witnesses in 10 tests), with a fixed seed and each test under 10 s? [Measurability, Spec §Clarifications Q5;
  §SC-R02G2504-001 … 008]

## Scope

- [x] CHK022 Is touch feel and latency recorded as a `{device}` item for D1/D2/D3, are excluded items listed, and are
  licence and originality stated? [Completeness, Spec §Canonical overrides; §SC-R02G2504-009; Excluded scope]

## Notes

- `/speckit-implement` reads these markers and does not change them.
