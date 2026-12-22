# Requirements Quality Checklist: R03-G10-01 — Standing Wave Garden rules

**Purpose**: Unit tests for the requirements of R03-G10-01, modelled on R03-G09-01's rules.md. Areas covered:
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, the shared IntervalModes lift and its reuse, licensing, originality, paid
content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-22
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-22
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (width, walls with start and allowed positions,
  beds with start mode, allowed modes and amplitude, seeds with sockets, thorns, budget, certifiedImpossible)?
  [FR-R03G1001-001; Spec §Input schema; data-model]
- [x] CHK002 Are all 16 load reason codes listed in the spec, each with its rule in the data model, and do the two
  documents use the same names? [FR-R03G1001-003; data-model]
- [x] CHK003 Are every rejection reason and its cue listed (shakeDial, lockDial, stopWall, flashBudget, none), with
  the order in which the checks run? [Spec §Invalid action; contract]
- [x] CHK004 Is the puzzle-contract mapping complete: state, moves (walls without wrap, modes on rings), rulesID,
  outcome, and the uniqueness consequence of settings with equal heights? [FR-R03G1001-010; clarification 5; contract]
- [x] CHK005 Is the redo stack's lifetime defined (cleared by every accepted dial step and every restart)?
  [FR-R03G1001-009; data-model transitions]

## Clarity
- [x] CHK006 Is the height formula given exactly, with the 48 pinned table values, the phase index's rounding (half
  away from zero) and the bed boundaries it is measured from? [Product meaning; decisions 2, 3; FR-R03G1001-004]
- [x] CHK007 Is a seed on a wall defined as height 0 whatever the neighbouring modes, and is it reported alike with a
  seed on a node? [Decision 4; clarification 1; §Edge Cases]
- [x] CHK008 Are "inside socket" (inclusive, negative windows allowed) and "thorn brushed" (swept interval
  min(0, h) … max(0, h) meets the band, inclusive) defined without tolerance? [Decisions 6, 7; FR-R03G1001-007]
- [x] CHK009 Is the reported failure order fixed (seeds in position order outside their sockets, then brushed thorns
  in stored order, impossible on a certified level)? [Decision 9; data-model GardenJudgement]
- [x] CHK010 Is an unknown control id defined (any id other than `wall<i>.position` or `bed<j>.mode` of an existing
  wall or bed)? [Spec §Invalid action; clarification 3]
- [x] CHK011 Are the wall dials' stop (no wrap, `wallStop`) and the mode dials' wrap over their sorted allowed lists
  stated, with walls never meeting by the 2-cell spacing rule? [Decision 5; clarification 2; §Edge Cases]

## Input, actions, UX clarity and accessibility
- [x] CHK012 Does every illegal action leave the state unchanged and carry a reason and a cue? [FR-R03G1001-008;
  §Invalid action; US2]
- [x] CHK013 Do a wrapping mode step, a wall stop, a fixed dial and an exhausted budget each have an acceptance
  scenario? [US2]
- [x] CHK014 Is the behaviour after a failed commit, after the budget is spent, after restart at the start and for a
  step that moves a seed into another bed or onto a wall defined? [FR-R03G1001-008, 009; §Edge Cases]
- [x] CHK015 Are beds, seeds, sockets and thorns required to be readable as text (on-wall and in-bed told apart),
  with colour never the only cue and no UI in this feature? [Clarification 1; §UI behaviour; plan pre-mortem]

## Determinism and GLSL 3 portability
- [x] CHK016 Is the truth integer-only (table derived from `CyclicProfile.cosineTable`, no platform sine, no floating
  point), with a canonical encoding through `CanonicalJSON` and a `StableHash` fingerprint? [FR-R03G1001-002, 004,
  012; decision 2]
- [x] CHK017 Is the absence of any random source, wall clock and shader in the truth stated, with GLSL left to the
  renderer features? [§Replay strategy; FR-R03G1001-012; §UI behaviour]
- [x] CHK018 Does the source's 7-tick hold get an exact, non-waiting meaning? [Decision 8]
- [x] CHK019 Is cross-platform agreement defined by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, and does the play fingerprint exclude the last tick? [FR-R03G1001-011; SC-R03G1001-001, 008; §Replay]

## Numeric robustness and edge cases
- [x] CHK020 Are these all addressed: seeds on walls and on nodes, seeds changing bed, inclusive socket and band
  edges, a band containing 0, equal-height settings, stale ticks, ended levels, a spent budget, a dial-free level and
  overflow? [§Edge Cases; counterexamples 1–3; clarification 4]
- [x] CHK021 Is every impossible stored state refused at load with a code, including walls closer than 2 cells,
  unsorted or out-of-range allowed lists, a bed count other than walls + 1, unordered seeds, inverted windows, the
  settings bound and an impossible flag without adjustable dials? [§Input schema; FR-R03G1001-003; data-model]
- [x] CHK022 Is overflow excluded by stated bounds (phase numerator at most 13,824, height at most 64 in magnitude)?
  [§Limits; §Edge Cases]
- [x] CHK023 Is the prefix judgement required to be sound on partial settings and exact on full ones, with its
  variable order (garden order) and the condition for judging a seed (place and mode fixed) defined?
  [FR-R03G1001-007, wording made exact at checklist; clarification 3; research G4]

## Memory and performance
- [x] CHK024 Are size limits, work per judgement (12 look-ups, 12 window tests, 12 sweeps), the 1,000,000-setting
  bound and the digest's 4,096-board limit stated consistently, with timing measured rather than asserted? [§Limits;
  decision 10; plan Technical Context]

## Shared IntervalModes lift and reuse
- [x] CHK025 Is the table, phase-index and sample computation required to be one game-free, documented, baselined and
  tested `VisualCoreMath` piece named in the spec, and are `CyclicProfile`, `GridPoint.roundedQuotient`, `RingTurns`,
  `CurriculumText.isSlug`, `CanonicalJSON`, `SnapshotHistory`, `ReachableDigest` and the puzzle pieces required to be
  reused without copies? [FR-R03G1001-004 (helper named at checklist), 005, 006, 011; §Proposed files; research G1]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK026 Are original rules from the archived design, premium entitlement from the shared controller at
  X-R03-G10, and no store listing, ads or data collection each stated? [Assumptions; plan Constitution table]
- [x] CHK027 Is duplication ruled out with named differences from Harmonic Archipelago, Harmonic Bridges, Polar
  Waveglass, Bessel Fountain, Harmonic Helix, Ripple Clockwork and the hue and packet games? [§Rejection as a
  duplicate]

## Testing and evidence
- [x] CHK028 Does each success criterion carry a count or a pass/fail outcome, and are the evidence types named:
  run-check exits, an independent evaluation, pinned fingerprints and digests, simulator result bundles, the API
  baseline, GL screenshots from R03-G10-04, and device samples after ImplementationLock-100?
  [SC-R03G1001-001…008; plan run-check table; §UI behaviour]
- [x] CHK029 Do the three counterexamples and the fixture each state their exact expected result, and do spec,
  contract and data model agree on names, ranges, reasons, cues and codes? [§Certified fixture; §Counterexamples;
  contract; data-model]

## Notes
- Three items needed new or corrected text, all on 2026-12-22:
  - CHK023: FR-R03G1001-007 said "a seed whose bed and mode are both decided"; it now names when a seed's place is
    fixed in garden order (every wall up to the first at or right of it decided), matching research G4.
  - CHK025: FR-R03G1001-004, §Exit gates and §Proposed files left the lift conditional ("if the plan lifts one");
    they now name `IntervalModes`, as the plan decided.
  - CHK015: satisfied by clarification 1 (the readout names wall or bed) and the plan's pre-mortem; no change.
- `/speckit-implement` reads these markers and does not change them.
