# Requirements Quality Checklist: R03-G24-01 — Snowflake Foundry rules

**Purpose**: Unit tests for the requirements of R03-G24-01, modelled on the rules.md of R03-G23-01. Areas covered:
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, the hexagonal ring and row-major order, the six mould facets with every
bound touching a cell, the mould decided by the shared `HalfSpace` query, permanent seeds, synchronous growth with
walls as empty, the three dial values, the frames of every tick, the failure order, the dial edits with the lock and
budget checks, the prefix-sound three-valued constraint form over the free dials, licensing, originality, paid
content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-23
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (six mould bounds 1 … 6 with every facet touching a
  cell, 1 … 3 seeds in the mould, ticks 1 … 8, six dials 0 … 2, locked dials with one left free, 1 … 127 target cells
  in the mould containing every seed, budget 1 … 40, certifiedImpossible)? [FR-R03G2401-001; Spec §Decisions 2–6,
  §Input schema; data-model]
- [x] CHK002 Is every refusal named with a stable code, in a fixed check order, including `startSolved` and the
  decode-only `encoding`? [FR-R03G2401-003; US1/AC2–3; data-model]
- [x] CHK003 Are all four judgement outcomes (`solved`, `missing`, `excess`, `impossible`) defined with their cell
  data? [FR-R03G2401-007; Spec §Decision 7; contract §Texts]
- [x] CHK004 Are the normalized actions (set dial, undo, redo, restart, commit) and every rejection reason with its
  cue listed? [FR-R03G2401-008; Spec §Replay, invalid actions]
- [x] CHK005 Is every new file named? [Spec §Proposed files; plan §Project Structure]
- [x] CHK006 Are the three counterexamples given with complete level data and the exact expected reports?
  [Spec §Counterexamples; data-model §Fixed levels]

## Clarity
- [x] CHK007 Is the hexagonal ring given as six literal axial vectors in ring order, and the row-major order (r, then
  q) stated for cells, seeds, targets and the judgement scan? [Spec §Decision 1; data-model]
- [x] CHK008 Are the six facets given as exact inequalities in ring order of their normals, with every bound required
  to touch a mould cell so a mould has one canonical form? [Spec §Decision 2; data-model §Mould and growth]
- [x] CHK009 Is the mould test tied to the shared `HalfSpace.isStrictlyInside` with planes n·(q, r) ≤ d + 1, and is
  its equivalence to ≤ d on integer cells stated? [Spec §Canonical overrides; research S1; contract]
- [x] CHK010 Are seeds stated to be permanent ice that never thaw? [Spec §Decisions 3–4; Clarifications Q2; Edge
  Cases]
- [x] CHK011 Is growth defined as synchronous (counts from the frame before the step), with k = 0 keeping the cell and
  outside cells counting as empty and never freezing? [Spec §Decision 4; Clarifications Q1, Q3; Edge Cases]
- [x] CHK012 Are the three dial values (inert, freeze, thaw) defined for both empty and ice cells, with the rejected
  two-valued form named? [Spec §Decisions 4–5; Clarifications Q4]
- [x] CHK013 Is the failure order exact (missing, then excess; cells row-major), with the rejected order named?
  [Spec §Decision 7; Clarifications Q5]
- [x] CHK014 Does the readout cover the ice after every tick 0 … T, the final ice, the target and the judgement?
  [FR-R03G2401-006; research S3; contract §Texts]
- [x] CHK015 Is the constraint form defined prefix-soundly over the free dials (domain 3, locked dials fixed, later
  dials unknown), with the three-valued growth, both constraints and full-prefix agreement with the judgement
  stated? [Spec §Decision 9; contract §Constraint form; research S4]
- [x] CHK016 Is an edit defined as one free dial set to another value, with the lock, unchanged-value and budget
  checks in a fixed order? [Spec §Decision 8, §Invalid action; contract]

## Consistency
- [x] CHK017 Do the fixture numbers agree across spec, data model, research and quickstart (729 rules, one solving
  rule `112021` 4 edits away by 24 sequences, 706 missing and 22 excess, 1 / 13 / 73 / 233 / 473 / 665 / 729 within
  0 … 6 edits)? [Spec §Certified fixture; research S5; data-model; quickstart]
- [x] CHK018 Do the names agree across spec, plan, data model and contract (`SnowflakeFoundryRule`,
  `SnowflakeFoundryEdit`, `SnowflakeFoundryJudgement`, `SnowflakeFoundryMould`, `k<n>`)? [contract; plan
  §Architecture]
- [x] CHK019 Does the spec's account of shared pieces match the plan's copy check (no lift, no VisualCore change, no
  baseline or reference regression)? [Spec §Canonical overrides, §Exit gates; plan §Summary; research S1]
- [x] CHK020 Do the certification claims agree (uniqueness `.goal` with maxLength 4, shortest 4, one solved state)?
  [US5/AC1; SC-R03G2401-006; research S5]
- [x] CHK021 Do all fixed levels satisfy the level rules the spec states, and does the CI group named agree across
  spec and plan? [data-model §Fixed levels; Spec §Exit gates; research S8]

## Input and action semantics
- [x] CHK022 Is the tick on an action only checked for monotonicity, and the play fingerprint free of it?
  [Spec §Replay strategy]
- [x] CHK023 Are undo, redo and restart semantics (refund, snapshot, restart as an undoable step) defined?
  [FR-R03G2401-009; contract §Play]
- [x] CHK024 Is the behaviour of an ended level, an unchanged value, a value outside 0 … 2, an unknown dial id, a
  locked dial and a commit that does not solve defined? [US2/AC2; US4/AC2; data-model §State transitions]

## UX clarity and accessibility
- [x] CHK025 Is every cell coordinate, dial value and target cell required to be readable without colour (numbers and
  symbols, `describe` texts)? [Spec §UI behaviour; contract §Texts]
- [x] CHK026 Is UI explicitly out of scope here with the feature that owns it named? [Spec §UI behaviour]

## GLSL 3 portability and rendering boundary
- [x] CHK027 Is it stated that this feature has no GLSL, that shaders only portray CPU truth, and where the boundary
  is first drawn? [Spec §UI behaviour; plan §Architecture]
- [x] CHK028 Is renderer acceptance required from actual GL screenshots, never mockups, with code-only art?
  [Spec §UI behaviour]

## Determinism and numeric robustness
- [x] CHK029 Are random sources, wall clocks and floating-point truth excluded? [FR-R03G2401-012]
- [x] CHK030 Are all values integers with stated bounds (|q|, |r| ≤ 6, slacks below 20, counts 0 … 6)? [plan
  §Fail-closed paths; data-model §Mould and growth]
- [x] CHK031 Is the behaviour on malformed rules defined (no trap, a missing or out-of-range dial acts as inert,
  extras ignored)? [contract §Malformed rules]

## Memory and performance
- [x] CHK032 Is a readout bounded (8 ticks, 127 cells) and the digest limited to 729 rules? [Spec §Limits; plan
  §Technical Context]
- [x] CHK033 Is a memory budget stated for readouts and digests? [plan §Parallel work]
- [x] CHK034 Is it stated that host timing is measured, not asserted, and no hardware claim is made?
  [plan §Technical Context; Spec §Input]

## Reuse, originality and duplication
- [x] CHK035 Is the reuse of `HalfSpace` (with the R03-G23-01 query), `RingTurns` and the shared puzzle, search,
  encoding and history pieces named, and the decision not to lift the ring justified against existing code and the
  catalog? [Spec §Canonical overrides; research S1, S6]
- [x] CHK036 Is the duplicate rule stated against every related game, Simulation Lab's automata first, with a
  rejection condition? [Spec §Rejection as a duplicate]

## Licensing, paid content, privacy, no-ads
- [x] CHK037 Are premium entitlement from the shared controller, no ads, no tracking and no accounts stated?
  [Spec §Canonical overrides, §Input; plan §Constitution Check XII]
- [x] CHK038 Is provenance recorded (archived prompt lines, catalog entry, golden seed)? [Spec §Assumptions]

## Testing and evidence
- [x] CHK039 Does every success criterion name a measurable count or pin and its platforms, and is every judgement
  kind SC-R03G2401-004 names reachable on a fixed level, a thawed cell included? [SC-R03G2401-001 … 008; data-model
  §Fixed levels]
- [x] CHK040 Are evidence types named: command exits with run-check records, independent replay proof, source hashes
  (fingerprints, readout hash, judgement digest), simulator xcresults, and screenshots and signed device samples
  deferred to their features and ImplementationLock-100? [Spec §Exit gates; plan §Tests and commands]
- [x] CHK041 Are pins required to be predicted independently before the first build and pinned only after two
  agreeing host runs? [research S7; plan §Deterministic fixture format]

## Notes

- CHK019 failed at first: the spec left the lift to "the plan's copy check" and the baseline and reference
  regression to "any VisualCore change the plan decides", while the plan lifts nothing. Spec §Canonical overrides and
  §Exit gates now state that VisualCore is not changed (2026-12-23).
- CHK021 failed at first: the spec said "a round-three host group, chosen by the plan" while the plan names group c;
  the spec now names group c in §Exit gates and §Proposed files (2026-12-23).
- CHK036 was corrected while reviewing: the duplicate check's description of Phase Garden ("pulse-coupled bloom
  cycles on a small graph") did not match its spec; it now reads as flowers' bloom cycles pushed along pollen links
  by a loop of gusts, and Simulation Lab is named with its `AutomatonRule` (A16) (2026-12-23).
- CHK039: every kind is reachable: `solved`, `missing` and `excess` on the fixture (`112021`, `100220`, `101110`),
  `impossible` on the three counterexamples; the fixture solution freezes and thaws (17 cells are ice at some tick
  but not at the end).
- All other items passed on the first reading.
