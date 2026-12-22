# Requirements Quality Checklist: R03-G11-01 — Sinewave Sculptor rules

**Purpose**: Unit tests for the requirements of R03-G11-01, modelled on R03-G10-01's rules.md. Areas covered:
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, the shared GridBox2 and CyclicOrder lifts and their reuse, licensing,
originality, paid content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-22
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-22
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (harmonics with frequency, start and allowed
  amplitudes, start and allowed phases; windows; voids; budget; certifiedImpossible) and the derived reach and
  settings bounds? [FR-R03G1101-001; Spec §Input schema; data-model]
- [x] CHK002 Are all 14 load reason codes listed in the spec, each with its rule in the data model, and do the two
  documents use the same names? [FR-R03G1101-003; data-model]
- [x] CHK003 Are every rejection reason and its cue listed (shakeCharm, lockCharm, stopCharm, flashBudget, none), with
  the order in which the checks run? [Spec §Replay, invalid actions; contract]
- [x] CHK004 Is the puzzle-contract mapping complete: state, moves (amplitudes without wrap, phases on rings), rulesID,
  outcome, and the uniqueness consequence of settings that draw equal loops? [FR-R03G1101-010; decision 10;
  clarification 5; contract]
- [x] CHK005 Is the redo stack's lifetime defined (cleared by every accepted dial step and every restart)?
  [FR-R03G1101-009; data-model transitions]

## Clarity
- [x] CHK006 Is the sample formula given exactly, with the 24 pinned table values, the quarter-turn index for y and
  the reduction mod 24? [Product meaning; decision 2; FR-R03G1101-004]
- [x] CHK007 Is "meets the windows in order" defined exactly (distinct samples s₀ < … < sₙ₋₁ < s₀ + 24 from any
  start, inclusive boxes, one sample per window, direction set by the loop)? [Decision 4; clarification 2]
- [x] CHK008 Is "an edge touches a void" defined without tolerance (closed segment meets inclusive box, corner and edge
  touches count, a zero-length edge is point containment)? [Decision 6; §Edge Cases; clarification 4]
- [x] CHK009 Is the reported failure order fixed (missedWindow with the most windows any start meets, then voids in
  stored order with the first edge in sample order, impossible on a certified level)? [Decision 8; data-model
  LoopJudgement; research S5]
- [x] CHK010 Is an unknown control id defined (any id other than the canonical `harmonic<i>.amplitude` or
  `harmonic<i>.phase` of an existing harmonic)? [FR-R03G1101-008; clarification 3]
- [x] CHK011 Are the amplitude dials' stop (`amplitudeStop`) and the phase dials' wrap over their sorted allowed lists
  stated, including a silent harmonic's phase? [Decision 5; clarification 1; §Edge Cases]

## Input, actions, UX clarity and accessibility
- [x] CHK012 Does every illegal action leave the state unchanged and carry a reason and a cue? [FR-R03G1101-008;
  §Replay, invalid actions; US2]
- [x] CHK013 Do a wrapping phase step, an amplitude stop, a fixed dial and an exhausted budget each have an acceptance
  scenario? [US2]
- [x] CHK014 Is the behaviour after a failed commit, after the budget is spent, after restart at the start and for a
  repeated commit defined? [FR-R03G1101-009; §Edge Cases]
- [x] CHK015 Are harmonics, samples, windows and voids required to be readable as text (positions as numbers, window
  order as numerals, the touching void and edge named), with colour never the only cue and no UI in this feature?
  [§Assumptions; §UI behaviour; plan pre-mortem; contract describe(...)]

## Determinism and GLSL 3 portability
- [x] CHK016 Is the truth integer-only (table from `CyclicProfile.cosineTable`, no platform cosine, no floating point),
  with a canonical encoding through `CanonicalJSON` and a `StableHash` fingerprint? [FR-R03G1101-002, 004, 012]
- [x] CHK017 Is the absence of any random source, wall clock and shader in the truth stated, with GLSL left to the
  renderer features? [§Replay strategy; FR-R03G1101-012; §UI behaviour]
- [x] CHK018 Does the source's 6-tick hold get an exact, non-waiting meaning? [Decision 7]
- [x] CHK019 Is cross-platform agreement defined by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, and does the play fingerprint exclude the last tick? [FR-R03G1101-011; SC-R03G1101-001, 008; §Replay]

## Numeric robustness and edge cases
- [x] CHK020 Are these all addressed: inclusive box edges, corner touches, coinciding samples, silent harmonics,
  equal loops from different settings, reversed window order, stale ticks, ended levels, a spent budget, a dial-free
  level and overflow? [§Edge Cases; counterexamples 1–3; clarifications 1, 5]
- [x] CHK021 Is every impossible stored state refused at load with a code, including frequency 0 or repeated,
  unsorted or out-of-range allowed lists, an amplitude list without a value above 0, reach above 16, inverted or
  out-of-bounds boxes, the settings bound and an impossible flag without adjustable dials? [§Input schema;
  FR-R03G1101-003; data-model]
- [x] CHK022 Is overflow excluded by stated bounds (coordinates at most 512 in magnitude, cross products bounded, the
  shared box limited to ±2^30)? [§Edge Cases; decision 9; contract GridBox2]
- [x] CHK023 Is the prefix judgement required to be sound on partial settings and exact on full ones, with its
  variable order (harmonic order, amplitude before phase), the reach box of a partly decided harmonic and the
  constraint numbering defined? [FR-R03G1101-007, wording made exact at checklist; clarification 3; research S4]

## Memory and performance
- [x] CHK024 Are size limits, work per judgement (24 samples, at most 24 · 24 window tests, at most 8 · 24 segment
  tests), the 1,000,000-setting bound and the digest's 4,096-setting limit stated consistently, with timing measured
  rather than asserted? [§Limits; decision 9; plan Technical Context]

## Shared GridBox2 and CyclicOrder lifts and reuse
- [x] CHK025 Are the exact segment–box test and the in-order cyclic match required to be game-free, documented,
  baselined and tested `VisualCoreMath` pieces named in the spec, and are `CyclicProfile`, `RingTurns`,
  `CurriculumText.isSlug`, `CanonicalJSON`, `SnapshotHistory`, `ReachableDigest` and the puzzle pieces required to be
  reused without copies? [FR-R03G1101-004 (pieces named at checklist), 005, 006, 011; §Proposed files; research S1,
  S2]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK026 Are original rules from the archived design, premium entitlement from the shared controller at
  X-R03-G11, and no store listing, ads or data collection each stated? [Assumptions; plan Constitution table]
- [x] CHK027 Is duplication ruled out with named differences from Harmonic Helix, Ripple Clockwork, Polar Waveglass,
  Harmonic Archipelago, Standing Wave Garden, Bessel Fountain and the hue and packet games? [§Rejection as a
  duplicate]

## Testing and evidence
- [x] CHK028 Does each success criterion carry a count or a pass/fail outcome, and are the evidence types named:
  run-check exits, an independent evaluation, pinned fingerprints and digests, simulator result bundles, the API
  baseline, GL screenshots from R03-G11-04, and device samples after ImplementationLock-100?
  [SC-R03G1101-001…008; plan run-check table; §UI behaviour]
- [x] CHK029 Do the three counterexamples and the fixture each state their exact expected result, and do spec,
  contract and data model agree on names, ranges, reasons, cues and codes? [§Certified fixture; §Counterexamples;
  contract; data-model]

## Notes
- Two items needed new or corrected text, both on 2026-12-22:
  - CHK023: FR-R03G1101-007 bounded each sample by "the reach of the undecided harmonics" over "the harmonics decided
    so far"; the search decides dials, not harmonics, so it now states the bound of a harmonic whose amplitude is
    decided and phase is not (±32 · a) and numbers the constraints, matching plan and research S4.
  - CHK025: FR-R03G1101-004, the shared-code list, §Exit gates and §Proposed files left the lift and the table source
    conditional ("decided at plan", "if the plan lifts one"); they now name `CyclicProfile`, `GridBox2` and
    `CyclicOrder`, as the plan decided, and the CI group c.
- `/speckit-implement` reads these markers and does not change them.
