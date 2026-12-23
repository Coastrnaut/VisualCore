# Requirements Quality Checklist: R03-G22-01 — Moire Observatory rules

**Purpose**: Unit tests for the requirements of R03-G22-01, modelled on the rules.md of R03-G21-01. Areas covered:
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, the normal ring and its half-turn, the non-negative residue for negative
normals, the star conjunction and sky-only stars, aliasing by lattice congruence, the failure order, separate dial
edits with the offset kept on a turn, the readout covering every layer's lit points, the prefix-sound constraint form
over dial variables, licensing, originality, paid content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-23
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (sky 2 … 12 per side, 2 … 4 layers, period 2 … 6,
  rotation 0 … 7, offset below the period, locked layers with one left free, 1 … 8 targets, 0 … 8 forbidden points
  disjoint from the targets, allowance 0 … 8, budget 1 … 40, certifiedImpossible) and the derived rules (row-major
  sorted, distinct, inside the sky)? [FR-R03G2201-001; Spec §Decisions 1–7, §Input schema; data-model]
- [x] CHK002 Is every refusal named with a stable code, in a fixed check order, including `startSolved` and the
  decode-only `encoding`? [FR-R03G2201-003; US1/AC2–3; data-model]
- [x] CHK003 Are all five judgement outcomes (`solved`, `missing`, `forbidden`, `strays`, `impossible`) defined with
  their point or count data? [FR-R03G2201-007; Spec §Decision 6; contract §Texts]
- [x] CHK004 Are the normalized actions (set rotation, set offset, undo, redo, restart, commit) and every rejection
  reason with its cue listed? [FR-R03G2201-008; Spec §Replay, invalid actions]
- [x] CHK005 Is every new file named? [Spec §Proposed files; plan §Project Structure]
- [x] CHK006 Are the three counterexamples given with complete level data and the exact expected reports?
  [Spec §Counterexamples; data-model §Fixed levels]

## Clarity
- [x] CHK007 Is the normal ring given as 8 literal primitive vectors in rotation order, with the half-turn and the
  wrap of the rotation dial stated? [Spec §Decision 2; Clarifications Q2]
- [x] CHK008 Is the lighting rule exact, including the non-negative residue for negative sums (normals with a < 0)?
  [Spec §Decision 3; plan §Fail-closed paths; data-model §Sky]
- [x] CHK009 Is a star defined as a conjunction over every layer, and are stars limited to sky points (aliases beyond
  the edge ignored)? [Spec §Decision 4; Clarifications Q5; Edge Cases]
- [x] CHK010 Is aliasing by lattice congruence described (copies differ by any (u, v) with a·u + b·v ≡ 0 mod p) and
  tied to the counterexamples? [Spec §Edge Cases, §Counterexamples 2–3]
- [x] CHK011 Is the failure order exact (missing, then forbidden, then strays) with first-point selection by row-major
  order, and the rejected order named? [Spec §Decision 6; Clarifications Q3]
- [x] CHK012 Are rotation and offset separate one-edit changes, and does a turn keep the offset? [Spec §Decision 7;
  Clarifications Q1, Q4]
- [x] CHK013 Does the readout cover every layer's lit points, the stars, the strays and the judgement?
  [FR-R03G2201-006; research S3; contract §Texts]
- [x] CHK014 Is the constraint form defined prefix-soundly over dial variables (rotation then offset per unlocked
  layer, a layer decided only with both), with locked layers decided from the start and full-prefix agreement with
  the judgement? [Spec §Decision 8; contract §Constraint form; research S4]

## Consistency
- [x] CHK015 Do the fixture numbers agree across spec, data model, research and quickstart (768 settings, one solving
  4 edits away by 24 sequences, 760 / 1 / 6 failures, 1 / 20 / 145 / 474 / 768 within 0 … 4 edits)?
  [Spec §Certified fixture; research S5; data-model; quickstart]
- [x] CHK016 Do the names agree across spec, plan, data model and contract (`MoireSetting`, `MoireDialEdit`,
  `MoireJudgement`, `MoireObservatorySky`, `l<k>`)? [contract; plan §Architecture]
- [x] CHK017 Does the spec's account of shared pieces match the plan's copy check (no lift, no API or reference
  change)? [Spec §Canonical overrides, §Exit gates; plan §Summary; research S1]
- [x] CHK018 Do the certification claims agree (`.goal` with maxLength 4, shortest 4)? [US5/AC1; SC-R03G2201-006;
  research S5]
- [x] CHK019 Do all fixed levels satisfy the level rules the spec states, and does the CI group named agree across
  spec and plan? [data-model §Fixed levels; Spec §Exit gates; research S8]

## Input and action semantics
- [x] CHK020 Is the tick on an action only checked for monotonicity, and the play fingerprint free of it?
  [Spec §Replay strategy]
- [x] CHK021 Are undo, redo and restart semantics (refund, snapshot, restart as an undoable step) defined?
  [FR-R03G2201-009; contract §Play]
- [x] CHK022 Is the behaviour of an ended level, of an unchanged value, of a value outside its dial and of a commit
  that does not solve defined? [US2/AC2; US4/AC2; data-model §State transitions]

## UX clarity and accessibility
- [x] CHK023 Is every period, rotation, offset, star, target and stray required to be readable without colour
  (numbers and symbols, `describe` texts)? [Spec §UI behaviour; contract §Texts]
- [x] CHK024 Is UI explicitly out of scope here with the feature that owns it named? [Spec §UI behaviour]

## GLSL 3 portability and rendering boundary
- [x] CHK025 Is it stated that this feature has no GLSL, that shaders only portray CPU truth, and where the boundary
  is first drawn? [Spec §UI behaviour; plan §Architecture]
- [x] CHK026 Is renderer acceptance required from actual GL screenshots, never mockups, with code-only art?
  [Spec §UI behaviour]

## Determinism and numeric robustness
- [x] CHK027 Are random sources, wall clocks and floating-point truth excluded? [FR-R03G2201-012]
- [x] CHK028 Are all values integers with stated bounds (|a·x + b·y + o| ≤ 49, 144 points)? [plan §Fail-closed paths;
  data-model §Sky]
- [x] CHK029 Is the behaviour on malformed settings defined (no trap, out-of-range rotation lights nothing, extras
  ignored)? [contract §Malformed settings]

## Memory and performance
- [x] CHK030 Is a readout bounded (144 points, 4 layers) and the digest limited to 4,096 settings? [Spec §Limits;
  plan §Technical Context]
- [x] CHK031 Is a memory budget stated for readouts and digests? [plan §Parallel work]
- [x] CHK032 Is it stated that host timing is measured, not asserted, and no hardware claim is made?
  [plan §Technical Context; Spec §Input]

## Reuse, originality and duplication
- [x] CHK033 Is the reuse of `RingTurns` and the shared puzzle, search, encoding and history pieces named, and the
  absence of a lift justified against existing code (the normal ring included)? [Spec §Canonical overrides;
  research S1, S6]
- [x] CHK034 Is the duplicate rule stated against every related game, Wavefront Weaver and Interference Orchard
  first, with a rejection condition? [Spec §Rejection as a duplicate]

## Licensing, paid content, privacy, no-ads
- [x] CHK035 Are premium entitlement from the shared controller, no ads, no tracking and no accounts stated?
  [Spec §Canonical overrides, §Input; plan §Constitution Check XII]
- [x] CHK036 Is provenance recorded (archived prompt lines, catalog entry, golden seed)? [Spec §Assumptions]

## Testing and evidence
- [x] CHK037 Does every success criterion name a measurable count or pin and its platforms, and is every judgement
  kind SC-R03G2201-004 names reachable on a fixed level? [SC-R03G2201-001 … 008; data-model §Fixed levels]
- [x] CHK038 Are evidence types named: command exits with run-check records, independent replay proof, source hashes
  (fingerprints, readout hash, judgement digest), simulator xcresults, and screenshots and signed device samples
  deferred to their features and ImplementationLock-100? [Spec §Exit gates; plan §Tests and commands]
- [x] CHK039 Are pins required to be predicted independently before the first build and pinned only after two
  agreeing host runs? [research S7; plan §Deterministic fixture format]

## Notes

- CHK017 failed at first: the spec left the lift to the plan ("proposal: none") and the reference regression to "if
  the plan lifts a helper", while the plan lifts nothing. Spec §Canonical overrides and §Exit gates now say
  VisualCore is unchanged and no reference regression is needed (2026-12-23).
- CHK019 failed at first: the spec said "a round-three host group" while the plan names group c; the spec now names
  group c in §Exit gates and §Proposed files (2026-12-23).
- CHK037: every kind is reachable: `solved`, `missing`, `forbidden`, `strays` on `r03-g22-tight` and the fixture,
  `impossible` on the three counterexamples.
- All other items passed on the first reading.
