# Requirements Quality Checklist: R03-G25-01 — Geode Locksmith rules

**Purpose**: Unit tests for the requirements of R03-G25-01, modelled on the rules.md of R03-G24-01. Areas covered:
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, the axial cells with ring membership by distance and row-major order, the
sixth-turn and its wrap, the six cut normals and the offset that stops at the rim, the cut's side decided by the
shared `HalfSpace` query, the core holding nothing, the key and the failure order, the edits with the lock, range and
budget checks, the `HexCell` lift with Snowflake Foundry's alias, the prefix-sound constraint form over the cut then
the free rings, licensing, originality, paid content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-23
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (R 2 or 3, 1 … 36 crystals at distance 1 … R with
  every ring holding one, R turns 0 … 5, cut normal 0 … 5, offset −R … R, locked rings, 1 … 36 target cells at
  distance 1 … R, budget 1 … 40, certifiedImpossible)? [FR-R03G2501-001; Spec §Decisions 2–6, §Input schema;
  data-model]
- [x] CHK002 Is every refusal named with a stable code, in a fixed check order, including `startSolved` and the
  decode-only `encoding`? [FR-R03G2501-003; US1/AC2–3; data-model]
- [x] CHK003 Are all four judgement outcomes (`solved`, `missing`, `excess`, `impossible`) defined with their cell
  data? [FR-R03G2501-007; Spec §Decision 7; contract §Texts]
- [x] CHK004 Are the normalized actions (turn ring, turn cut, shift cut, undo, redo, restart, commit) and every
  rejection reason with its cue listed? [FR-R03G2501-008; Spec §Replay, invalid actions]
- [x] CHK005 Is every new file named, the shared `HexCell` files and the Snowflake alias included? [Spec §Proposed
  files; plan §Project Structure]
- [x] CHK006 Are the three counterexamples given with complete level data and the exact expected reports?
  [Spec §Counterexamples; data-model §Fixed levels]

## Clarity
- [x] CHK007 Are cells defined as axial pairs with the distance formula, ring k as the cells at distance k, the core
  in no ring, and the row-major order (r, then q) stated for crystals, targets, keys and the judgement scan?
  [Spec §Decisions 1–2; data-model]
- [x] CHK008 Is the sixth-turn given as an exact map ((q, r) → (−r, q + r)) with turns wrapping modulo 6?
  [Spec §Decision 3; contract §Shared]
- [x] CHK009 Are the six cut normals given as literal vectors in index order, the side as n·(q, r) ≤ d, and the
  offset range −R … R with a stop (not a wrap) at both ends? [Spec §Decisions 4, 8; Clarifications Q1]
- [x] CHK010 Is the cut's side tied to the shared `HalfSpace.isStrictlyInside` with the plane n·(q, r) ≤ d + 1, and
  its equivalence to ≤ d on integer cells stated? [Spec §Canonical overrides; research S2; data-model §Geode]
- [x] CHK011 Is the key defined as the placed crystals on the cut's side, and is the core stated to hold nothing,
  with the rejected alternative named? [Spec §Decisions 2, 5; Clarifications Q5]
- [x] CHK012 Is the failure order exact (missing, then excess; cells row-major), with the rejected order named?
  [Spec §Decision 7; Clarifications Q3]
- [x] CHK013 Is the readout defined (placed crystals per ring, key, target, physical judgement) with an exact hash
  text? [FR-R03G2501-006; research S3; contract §Texts]
- [x] CHK014 Is the constraint form defined prefix-soundly over the cut's normal, its offset and the free rings inside
  out (locked rings fixed, later rings unknown), with both constraints and full-prefix agreement with the judgement
  stated? [Spec §Decision 9; contract §Constraint form; research S4]
- [x] CHK015 Is an edit defined as a ±1 step of a free ring, the normal or the offset, with the rejected free-set
  edit named and the lock, range and budget checks in a fixed order? [Spec §Decision 8, §Invalid action;
  Clarifications Q2; contract]
- [x] CHK016 Is it stated that the cut turns as its own control rather than the geode as a whole, with the reason?
  [Spec §Decision 4; Clarifications Q4]

## Consistency
- [x] CHK017 Do the fixture numbers agree across spec, data model, research and quickstart (1,080 states, one solving
  state `43/2/1` 4 edits away by 12 sequences, 1,071 missing and 8 excess, 1 / 9 / 40 / 118 / 260 / 457 within
  0 … 5 edits)? [Spec §Certified fixture; research S5; data-model; quickstart]
- [x] CHK018 Do the names agree across spec, plan, data model and contract (`GeodeLocksmithState`,
  `GeodeLocksmithEdit`, `GeodeLocksmithJudgement`, `GeodeLocksmithGeode`, `HexCell`, `g<n>`)? [contract; plan
  §Architecture]
- [x] CHK019 Does the spec's account of shared pieces match the plan's copy check (the `HexCell` lift, the alias, the
  API baseline, the VisualCore host run and the reference regression)? [Spec §Canonical overrides, §Exit gates;
  plan §Summary; research S1]
- [x] CHK020 Do the certification claims agree (uniqueness `.goal` with maxLength 4, shortest 4, one solved state)?
  [US5/AC1; SC-R03G2501-006; research S5]
- [x] CHK021 Do all fixed levels satisfy the level rules the spec states, and does the CI group named agree across
  spec and plan? [data-model §Fixed levels; Spec §Exit gates; research S8]

## Input and action semantics
- [x] CHK022 Is the tick on an action only checked for monotonicity, and the play fingerprint free of it?
  [Spec §Replay strategy]
- [x] CHK023 Are undo, redo and restart semantics (refund, snapshot, restart as an undoable step) defined?
  [FR-R03G2501-009; contract §Play]
- [x] CHK024 Is the behaviour of an ended level, an unknown ring id, a step other than ±1, a locked ring, an offset
  shift past the rim, a spent budget and a commit that does not solve defined? [US2/AC2–3; US4/AC2; data-model
  §State transitions]

## UX clarity and accessibility
- [x] CHK025 Is every cell coordinate, ring turn, cut direction and key cell required to be readable without colour
  (numbers and symbols, `describe` texts)? [Spec §UI behaviour; contract §Texts]
- [x] CHK026 Is UI explicitly out of scope here with the feature that owns it named? [Spec §UI behaviour]

## GLSL 3 portability and rendering boundary
- [x] CHK027 Is it stated that this feature has no GLSL, that shaders only portray CPU truth, and where the boundary
  is first drawn? [Spec §UI behaviour; plan §Architecture]
- [x] CHK028 Is renderer acceptance required from actual GL screenshots, never mockups, with code-only art?
  [Spec §UI behaviour]

## Determinism and numeric robustness
- [x] CHK029 Are random sources, wall clocks and floating-point truth excluded? [FR-R03G2501-012]
- [x] CHK030 Are all values integers with stated bounds (|q|, |r| ≤ 3, slacks below 10, `HexCell` range)? [plan
  §Fail-closed paths; contract §Shared]
- [x] CHK031 Is the behaviour on malformed states defined (no trap, missing turns as 0, turns modulo 6, a bad normal
  giving an empty key)? [contract §Malformed states]

## Memory and performance
- [x] CHK032 Is a readout bounded (36 cells) and the digest limited to 9,072 states? [Spec §Limits; plan
  §Technical Context]
- [x] CHK033 Is a memory budget stated for readouts and digests? [plan §Parallel work]
- [x] CHK034 Is it stated that host timing is measured, not asserted, and no hardware claim is made?
  [plan §Technical Context; Spec §Input]

## Reuse, originality and duplication
- [x] CHK035 Is the reuse of `HalfSpace` (with the R03-G23-01 query), `RingTurns` and the shared puzzle, search,
  encoding and history pieces named, and the `HexCell` lift justified against Snowflake Foundry's existing cell?
  [Spec §Canonical overrides; research S1, S6]
- [x] CHK036 Is the duplicate rule stated against every related game (Gradient Locksmith, Amethyst Escape, Snowflake
  Foundry, Aurora Geode) with a rejection condition? [Spec §Rejection as a duplicate]

## Licensing, paid content, privacy, no-ads
- [x] CHK037 Are premium entitlement from the shared controller, no ads, no tracking and no accounts stated?
  [Spec §Canonical overrides, §Input; plan §Constitution Check XII]
- [x] CHK038 Is provenance recorded (archived prompt lines, catalog entry, golden seed)? [Spec §Assumptions]

## Testing and evidence
- [x] CHK039 Does every success criterion name a measurable count or pin and its platforms, and is every judgement
  kind SC-R03G2501-004 names, an empty key included, reachable on a fixed level? [SC-R03G2501-001 … 008; data-model
  §Fixed levels]
- [x] CHK040 Are evidence types named: command exits with run-check records, independent replay proof, source hashes
  (fingerprints, readout hash, judgement digest), simulator xcresults, and screenshots and signed device samples
  deferred to their features and ImplementationLock-100? [Spec §Exit gates; plan §Tests and commands]
- [x] CHK041 Are pins required to be predicted independently before the first build and pinned only after two
  agreeing host runs? [research S7; plan §Deterministic fixture format]

## Notes

- CHK019 failed at first: the spec left the lift to "the plan's copy check" and made the baseline and reference
  regression conditional, while the plan lifts `HexCell`. Spec §Canonical overrides and §Exit gates now state the
  lift, the alias and the runs it requires, and §Proposed files names the shared files (2026-12-23).
- CHK021 failed at first: the spec said "a round-three host group" while the plan names group c; the spec now names
  group c in §Exit gates and §Proposed files (2026-12-23).
- CHK001 failed at first: the spec gave no upper bound for crystals and target cells while the data model allows
  1 … 36; FR-R03G2501-001 and the input schema now state 1 … 36 (2026-12-23).
- CHK006 was corrected while reviewing: counterexample 1's target was listed out of row-major order; it now reads
  `1.0`, `-1.1`, `0.1` (2026-12-23).
- CHK039: every kind is reachable: `solved`, `missing` and `excess` on the fixture (`43/2/1`, `51/1/1`, `43/1/1`),
  `impossible` on the three counterexamples, and an empty key at cx-shape's start `00/0/0`.
- All other items passed on the first reading.
