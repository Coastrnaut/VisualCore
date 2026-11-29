# Requirements Quality Checklist: R02-G25-01 playable rule kernel

**Purpose**: Unit tests for the requirements of feature 541 (angles and sine table, basis and camera, projection,
viewport, lenses and near plane, commit order, actions, empty and error states, stored form, report and words, puzzle
contract, licence and provenance, code-only feasibility, layout scope, simulator proof, round-two chunk and CI filter,
future D1/D2/D3 evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 531's checklist; every item
but CHK006, CHK013, CHK015 and CHK027 passed at first reading; those four failures were corrected in the artifacts
(spec.md) the same day.

## Player impact

- [x] CHK001 Are the player's goal (at every checkpoint every required star projected, in front of the near plane and
  inside its lens, with no bright star glaring through a lens in use) and the four failure reasons (viewport,
  aperture, glare, unfinished) stated in words a player understands? [Clarity, Spec §User Stories 1–2]
- [x] CHK002 Is it stated that a failed commit can be undone and the alignment changed? [Completeness, Spec §US2/AC3]

## Angles and sine table

- [x] CHK003 Are the step size (72 per turn), the ranges (x and z 0 … 71 wrapping, y −17 … 17), the turning sense and
  the reason y stops short of ±90° (no gimbal lock) defined exactly? [Clarity, Spec §Clarifications Q1; FR-R02G2501-002;
  Edge Cases]
- [x] CHK004 Are the 19 literal sines, their extension to 72 angles by exact symmetry and the only use of platform
  trigonometry (a test with the bounds 0.5 and 23,171) specified, with the measured values recorded? [Measurability,
  Spec §Clarifications Q1; SC-R02G2501-003; Research R3] (rechecked 2026-11-29: every literal equals round(16384·sin),
  largest error 0.4912, largest |sin² + cos² − S²| 11,412 at 355°)

## Basis, camera coordinates and rounding

- [x] CHK005 Are R = Rz·Ry·Rx computed exactly at scale S³ and rounded once, c = Rᵀ·w rounded once, and the camera
  axes (right, up, forward depth; pose (0, 0, 0) gives S·I and c = w) defined? [Clarity, Spec §Clarifications Q1;
  FR-R02G2501-003; Research R4–R5]
- [x] CHK006 Is the rounding rule (half away from zero, symmetric for both signs) stated unambiguously under one name?
  [Clarity, Spec §Canonical overrides (Exactness); Clarifications Q1; Research R5] (fixed 2026-11-29: the rule was
  called q, the zoom's symbol; renamed round(n, D) as in research and the data model)
- [x] CHK007 Are the 64-bit bounds of every product (S³ entries, N, (256·d)²) stated with their margin below 2⁶³?
  [Measurability, Plan §Technical Context; Research R6] (rechecked 2026-11-29: max |Rᵢⱼ| = 16384 over all 181,440
  angle triples, max |P| ≈ 1.00001·2⁴²)

## Projection, viewport, lenses and near plane

- [x] CHK008 Are projection (d > near), position (q·c/(4d) as exact fractions), the viewport test and the lens test
  defined as whole-number comparisons with every boundary inside? [Clarity, Spec §Clarifications Q2; FR-R02G2501-004]
- [x] CHK009 Is it required that every lens lies wholly in the viewport, so the aperture test refines the viewport
  test? [Consistency, Spec §Clarifications Q2; FR-R02G2501-001; Research R7]
- [x] CHK010 Are the reprojection residual and the aperture intersection error defined as exact fractions, zero error
  inside a lens? [Measurability, Spec §FR-R02G2501-014; Data model §The law of one projection]

## Commit order and failures

- [x] CHK011 Is the judge order (locked checkpoints in lock order, pairs in level order, not projected, x edge before
  y edge, aperture, then glare, then unfinished) unambiguous, with plain stars never judged? [Consistency, Spec
  §Clarifications Q3; FR-R02G2501-005; Data model §The law of one commit]
- [x] CHK012 Is glare limited to the lenses the checkpoint requires, bright stars in ascending number against lenses in
  pair order? [Clarity, Spec §Clarifications Q3; Edge Cases]
- [x] CHK013 Is the near plane specified without ambiguity (a star on or behind it never projected, never wrapping to
  the front, failing `viewport` with its depth against the near depth)? [Edge Case, Spec §Edge Cases; US2/AC2;
  Clarifications Q2] (fixed 2026-11-29: "d = near (refused)" read as a refusal; now "not projected")
- [x] CHK014 Are the boundaries one unit of the compared integer either side of the viewport edge, a lens rim, the near
  depth and a bright star at a lens in use specified? [Edge Case, Spec §SC-R02G2501-004; Clarifications Q2]
- [x] CHK015 Is it defined consistently what each failure names (checkpoint, star and lens where they apply, the value
  against the allowed one)? [Consistency, Spec §FR-R02G2501-005; US2; Data model `StarlightSurveyorsFailure`] (fixed
  2026-11-29: the spec required a star and a lens for every failure, but `viewport` names no lens and `unfinished`
  neither)

## Actions, budget and play

- [x] CHK016 Are the five actions, which of them spend (turn and zoom), the budget range 1 … 24 and that a spent budget
  is not a failure defined? [Completeness, Spec §Clarifications Q4; FR-R02G2501-006; Edge Cases]
- [x] CHK017 Is the validation order (.stage, .stale, .action with its payloads, .budget for turn and zoom only), with
  commit checked by stage and fingerprint only, stated? [Clarity, Spec §Clarifications Q4; Data model §Validation
  rules; Research R10]
- [x] CHK018 Are the stages, undo from failed, a redo that commits again to the same failure, the finality of a won
  level, resume-only while paused and undo or redo with nothing to restore specified? [Coverage, Data model §State
  transitions; FR-R02G2501-008]
- [x] CHK019 Are the records, their fingerprint chain and the play fingerprint (including the failure text, so two
  failures differ) defined for replay? [Completeness, Spec §Clarifications Q4; FR-R02G2501-007; Research R11]

## Empty and error states

- [x] CHK020 Are the level refusals listed completely (ranges, zero or same-ray stars, equal lenses, a lens leaving the
  viewport, missing indices, a non-designated or unrequired star, two pairs on one lens, a start pose that already
  wins), with minimum counts so no level is empty? [Completeness, Spec §FR-R02G2501-001; Clarifications Q5; Research
  R12]
- [x] CHK021 Is the decode refusal order (broken JSON, newer schema, older schema or missing field or wrong tuple
  length, refused value, fingerprint mismatch) defined with its codes? [Clarity, Spec §Clarifications Q5; Research
  R13; Data model §Stored form]
- [x] CHK022 Are a commit with no lock (`unfinished` at checkpoint 1, "0 of n locked") and a report with every
  checkpoint locked (no preview) defined? [Edge Case, Spec §Edge Cases; Data model `StarlightSurveyorsReport`]

## Stored form, report and words

- [x] CHK023 Are the schema-1 fields, their sorted order, the fingerprint and the forward-migration rule defined?
  [Completeness, Spec §Clarifications Q5; FR-R02G2501-009; Data model §Stored form]
- [x] CHK024 Is the truth metric mapped to report fields after every action, with the preview never deciding the
  failure or the outcome? [Traceability, Spec §FR-R02G2501-014; Research R9; Contract]
- [x] CHK025 Are the words for stars, lenses, gimbals, angles, zoom, positions, depths, residuals and actions left given
  with examples, independent of colour? [Clarity, Spec §FR-R02G2501-013; Clarifications Q3; Research R17]

## Puzzle contract

- [x] CHK026 Are the rulesID, the position, the move order (at most 9 moves; unlock and commit not moves), the goal and
  the agreement with the play specified, with the pose space against `FairnessBudget.maxNodes` noted for R02-G25-02?
  [Completeness, Spec §FR-R02G2501-010; Research R15; Contract]

## Scope, licence and feasibility

- [x] CHK027 Are excluded items (rendering, iPhone and iPad layout, gestures, generator, certification, adapter,
  catalog, persistence) listed, so layout is out of scope for the kernel? [Completeness, Spec §Excluded scope] (fixed
  2026-11-29: layout was not named)
- [x] CHK028 Are the design's provenance (the project's own archived design, the 100-level manifest from round2.md
  6.25.5), original code and sine table, no star catalogue or copied game, and its difference from Moonlit Mechanism,
  Chrono Constellator and Celestial Eclipse Lab stated? [Assumption, Spec §Assumptions; Clarifications; Plan
  §Constitution Check X]
- [x] CHK029 Is the kernel feasible in code alone (integers and Foundation only, no GPU, art or new package, two
  VisualCore products, denylisted names avoided, file plan given)? [Feasibility, Plan §Technical Context; Project
  Structure; Constitution Check I, XIII]
- [x] CHK030 Is it stated that the 3-D look, the viewing camera and the 0.008333 s timestep are presentation only and
  never change the judged state? [Clarity, Spec §Assumptions; Canonical overrides (Exactness)]

## Simulator proof

- [x] CHK031 Is it stated that the kernel's proof is host-only (macOS `swift test`, 500 seeded runs against an
  independent reference, each test under 10 s), the simulator runs being only the unchanged regression? [Measurability,
  Spec §SC-R02G2501-001 … 006; Plan §Technical Context; Quickstart]
- [x] CHK032 Is the independent reference specified (its own table copy, closed-form basis entries, its own rounding,
  rational comparisons arranged differently)? [Measurability, Research R18; Plan §Parallel work]

## Round-two chunk and CI filter

- [x] CHK033 Are the local chunk-1 filter, the baselines with the five unchanged filters, the timing margin, the CI
  half b filter and the uniqueness of the filter word specified? [Completeness, Plan §Technical Context; Research R14;
  Quickstart §Evidence, §CI] (rechecked 2026-11-29: the baseline strings equal R02-G24-10's checks, half b ends with
  `CrystalQuarry`, no tracked file contains `StarlightSurveyors`)

## Future D1/D2/D3 evidence

- [x] CHK034 Is it stated that this feature has no device-only and no owner-only item and runs nothing on a device
  before ImplementationLock-100? [Completeness, Spec §Canonical overrides; Excluded scope]

## Notes

- Items that failed at first reading: CHK006 (rounding rule named q, clashing with the zoom q; spec.md lines 35 and 74
  now say round(n, D)), CHK013 ("d = near (refused)" now "not projected", line 89), CHK015 (US2 and FR-R02G2501-005 now
  name the star except for `unfinished` and the lens for `aperture` and `glare` only, as Q3 and the data model do) and
  CHK027 (iPhone and iPad layout added to the excluded scope). Plan, research, data model, contract and quickstart
  needed no change.
- `/speckit-implement` reads these markers and does not change them.
