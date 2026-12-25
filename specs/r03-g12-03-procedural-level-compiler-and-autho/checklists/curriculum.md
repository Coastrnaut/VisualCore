# Requirements Quality Checklist: R03-G12-03 — Neon Mosaic Route compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G12-03. Areas: completeness, clarity, UX clarity and
accessibility, GLSL3 portability and rendering, pseudorandom determinism, uniqueness, reachability and fairness,
memory and performance, limits and failure, reuse, licensing, originality, paid content, privacy, no-ads, testing and
evidence, and consistency.
**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation. Where an item failed, the specification (or a plan artifact) was corrected
first, and the correction is named. A checked box is never evidence of a property: each one is proven by the command
in plan.md's test table and its run-check record (exact command exit), and a box without that record is no green.

## Completeness

- [x] CHK001 Are the level count, band count and per-band count all stated? [Spec §FR-R03G1203-001]
- [x] CHK002 Is every band's shape given with numbers (sizes, walls, δ set, movable, extra pins, arrangements, walk,
  swaps, slack, allowed ideas)? [Spec §Band shapes; FR-R03G1203-003; data model]
- [x] CHK003 Is each of the route-first changes G1 … G5 stated as a requirement in draw order, with the reason the
  plain generator failed? [Spec clarification 2; research D2]
- [x] CHK004 Is the fork rule stated exactly (square j refused when an earlier route square i < j − 1 is beside it
  with (j − 1 − i) mod p = 0, p = 12 / gcd(δ, 12))? [Spec rule facts; research D2]
- [x] CHK005 Is the uniqueness repair specified with its competitor source (certificate solution entries), the pinned
  square, the round limit (8) and the movable minimum? [Spec clarification 2 step 4; clarify Q2; research D3]
- [x] CHK006 Is the start defined as a shared walk that never undoes its last swap, with acceptance on the solver's
  swap count rather than the walk length? [Spec clarification 2 step 5; counterexample 4; clarify Q1]
- [x] CHK007 Is the treatment of the solver's 65,536-entry certificate limit specified, with a measured basis and a
  fallback order that only narrows? [Clarify Q3; spec §Band shapes grounding]
- [x] CHK008 Is every rejection reason named with one reason per failing check (`noRoute`, `movable`, `space`,
  `targetFails`, `ambiguous`, `uncertified`, `walk`, `trivial`, `unsolvable`, `undecided`, `outOfBand`,
  `overBudget`, `noContrast`, `unverified`, `invalidLevel`, `untaught`, `duplicate`)? [Spec §Edge Cases] — corrected
  while evaluating: the spec named `targetMismatch`, a reason the shared verdict does not have; it now says
  `targetFails`, the shared verdict's reason for a target that does not match.
- [x] CHK009 Are the authored levels' count, position, idea tags, note length and size limit specified?
  [Spec §FR-R03G1203-008; §Ideas; clarification 3]
- [x] CHK010 Is idea use defined for every idea by a measurable level property, with its introduction band?
  [Spec §Ideas; research D6]
- [x] CHK011 Is the stored schema given key by key for the document and the entry, with the decode refusal order?
  [Clarify Q4; contract curriculum.md]
- [x] CHK012 Is every new file named with its owner, and every modified file with its change? [Spec §Proposed files;
  plan file ownership]

## Clarity

- [x] CHK013 Is "unique" defined (one solving arrangement among all arrangements of the movable tiles, equal-hue
  exchanges counted once)? [Spec §Assumptions; FR-R03G1203-006]
- [x] CHK014 Is "reachable" defined as reached from the start in the witness's swap count, the fewest?
  [FR-R03G1203-006; US3]
- [x] CHK015 Are the geometry key's images enumerated exactly (board symmetries 8 or 4, 12 hue shifts, with or without
  negation and δ → 12 − δ), over the target hues, without id and budget? [Spec clarification 5; research D4]
- [x] CHK016 Is each `GridSymmetry` case defined by its cell map, and is the non-square case (4 symmetries) stated?
  [Clarify Q1; contract grid-symmetry-walk.md]
- [x] CHK017 Is the walk's move filter stated without ambiguity ("not the state the walk was in just before its last
  move")? [Contract grid-symmetry-walk.md] — corrected at plan time: the first wording ("the state before the
  previous step") could be read as two steps back.
- [x] CHK018 Are the digest lines and the id scheme (`nm-001` …) stated? [Spec clarification 5]
- [x] CHK019 Are the band shape's field names consistent between the spec's input schema and the contract?
  [Spec §Input schema; contract curriculum.md] — corrected while evaluating: the spec called the swap range `swaps`,
  the contract `moves`; the spec now says `moves` (the swap range), matching the shared acceptance's parameter.

## UX clarity and accessibility

- [x] CHK020 Is the absence of UI in this feature stated, with the features that render and show the catalog named?
  [Spec §Replay, invalid actions, UI and limits]
- [x] CHK021 Are teaching notes bounded (1 … 80 characters) and their localization deferred explicitly?
  [FR-R03G1203-008; §Assumptions]
- [x] CHK022 Is the source's "near-similar hues" risk assigned (exact integer rules here, the shared `HueGlyph` in the
  scene)? [Spec §Assumptions; plan pre-mortem]

## GLSL3 portability and rendering

- [x] CHK023 Is it stated that no shader, GL state or render path is touched, and that the GL screenshots proving the
  code-only art belong to R03-G12-04/05, with no screenshot claimed here? [Spec canonical overrides, procedural art
  acceptance; plan constitution I, XIII]

## Pseudorandom determinism

- [x] CHK024 Is the only randomness source fixed (manifest seed 0x0000c20858c7204b, the shared filler's level and
  attempt derivation, one `SeededRandom` per attempt), with clock and system randomness excluded? [FR-R03G1203-002;
  spec clarification 6; research D5]
- [x] CHK025 Is the draw order fixed so that the same seed gives the same recipe? [Research D2; contract tests]
- [x] CHK026 Is the cross-platform digest requirement measurable (pinned value equal on host, iOS 27.2 and 26.5)?
  [SC-R03G1203-004; US2]

## Uniqueness, reachability and fairness

- [x] CHK027 Is uniqueness required with a certificate re-checked to a count of 1, never without one?
  [FR-R03G1203-006; SC-R03G1203-002; Edge Cases]
- [x] CHK028 Is an independent cross-check specified where it is affordable (brute force and `certify` on bands 1 … 4,
  at most 5,040 arrangements), and is band 5's coverage by the certificate alone stated? [FR-R03G1203-006]
- [x] CHK029 Is a contrast (a tempting wrong swap) required on every level? [FR-R03G1203-005; US3]
- [x] CHK030 Are difficulty progressions measurable (non-decreasing swaps within a band; strictly rising medians)?
  [SC-R03G1203-006]
- [x] CHK031 Is the thin median margin of bands 3 and 4 recorded as a risk with a measurement step? [Spec §Band
  shapes grounding; plan pre-mortem]

## Memory and performance

- [x] CHK032 Are the resource size cap (under 1 MB) and single decode stated? [Spec §Nonfunctional; clarify Q5]
- [x] CHK033 Is a bounded memory budget given for compilation (certificate, states, images)? [Plan memory budget]
- [x] CHK034 Is the per-test-class time limit (30 s, measured, not asserted on CI) and the solver work budget stated?
  [Spec §Nonfunctional; §Limits]

## Limits and failure

- [x] CHK035 Are all limits given with numbers (attempts, solver budget, certificate entries, repair pins, route
  steps, arrangements, level ranges)? [Spec §Limits]
- [x] CHK036 Is the unfillable-band behaviour specified (band index, rejection counts, no partial catalog)?
  [FR-R03G1203-009; US5]
- [x] CHK037 Is the refusal of invalid manifests and authored levels specified with a reason code and the first bad
  value, and at least 6 refusals required? [FR-R03G1203-012; SC-R03G1203-007; contract manifest checks]
- [x] CHK038 Are the app's load-time refusals (schema, digest, malformed entry) specified? [Clarify Q4]

## Reuse

- [x] CHK039 Are the shared steps to be used named, and is a private copy of any of them excluded?
  [FR-R03G1203-012; spec §Rejection as a duplicate]
- [x] CHK040 Are the two lifted steps justified as game-free with no existing copy (audit), and their API baseline and
  tests required? [Spec reuse override; clarify Q1; research §0, D0, D1]

## Licensing, originality, paid content, privacy and no-ads

- [x] CHK041 Is the content's provenance stated (generated by code from a fixed seed, authored recipes by the lead's
  agents, the archive's seeds provenance only)? [Spec clarification 6; plan constitution X]
- [x] CHK042 Is the game's distinct identity kept (one unique mechanic: swapping tiles so a δ-stepping hue wave
  covers every square)? [Spec §Product meaning]
- [x] CHK043 Is paid-content handling stated (premium through the shared purchase controller; this feature does not
  touch it)? [Spec canonical overrides]
- [x] CHK044 Are privacy and no-ads stated (no advertising of any kind; nothing collected or sent)? [Spec canonical
  overrides; plan constitution VIII, XII]

## Testing and evidence

- [x] CHK045 Are the four counterexamples given with exact numbers that a test can reproduce? [Spec
  §Counterexamples]
- [x] CHK046 Is every success criterion mapped to a test in the contract? [SC-R03G1203-001 … 008; contract tests] —
  corrected while evaluating: SC-R03G1203-003 requires a quarter-turn duplicate, which the contract's test list
  omitted; the contract now names a quarter-turned copy of a square-board level.
- [x] CHK047 Are the evidence types named: exact command exit (run-check), independent replay proof (witness replay
  and certificate re-check), source hash (seal), simulator xcresult (sim-27.2, sim-26.5); final render screenshots
  deferred to R03-G12-04/05; signed device samples only after ImplementationLock-100? [Plan tests and commands;
  spec exit gates]
- [x] CHK048 Is it stated that model figures are not evidence and that the Swift probe re-measures them?
  [Spec §Band shapes grounding; research §Tuning]

## Consistency

- [x] CHK049 Do the band table, the grounding table, research §Tuning and the plan's performance figures agree?
  [Spec; research; plan]
- [x] CHK050 Do the spec's edge cases, the contract's candidate step and the plan's architecture list the same
  rejection order? [Spec §Edge Cases; contract; plan architecture]

## Notes

- Three corrections were made while evaluating (CHK008, CHK019, CHK046) and one at plan time (CHK017); each is named
  in its item.
- `/speckit-implement` reads checklist state but does not modify markers.
