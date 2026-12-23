# Requirements Quality Checklist: R03-G23-01 — Aurora Geode rules

**Purpose**: Unit tests for the requirements of R03-G23-01, modelled on the rules.md of R03-G22-01. Areas covered:
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, the compass ring and its wrap, the facets and bevel planes with positive side
lengths, the strict interior, the exact first exit with corner spill, the three-band fan, the aurora masks, the
failure order, the turn and step edits with the clipping and occupancy checks, the readout covering every band's
exits, the prefix-sound constraint form over aim and position variables, the shared `HalfSpace` ray query's range and
fail-closed behaviour, licensing, originality, paid content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-23
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (crystal 4 … 10 per side, four cuts 0 … min(W, H) − 2
  with every side of positive length, 1 … 4 sources on distinct interior points with aims 0 … 7, locked sources with
  one left free, 8 target masks 0 … 7 zero on absent facets with at least one non-zero, budget 1 … 40,
  certifiedImpossible)? [FR-R03G2301-001; Spec §Decisions 2–4, 7, §Input schema; data-model]
- [x] CHK002 Is every refusal named with a stable code, in a fixed check order, including `startSolved` and the
  decode-only `encoding`? [FR-R03G2301-003; US1/AC2–3; data-model]
- [x] CHK003 Are all four judgement outcomes (`solved`, `dark`, `stray`, `impossible`) defined with their facet and
  band data? [FR-R03G2301-007; Spec §Decision 7; contract §Texts]
- [x] CHK004 Are the normalized actions (turn, step, undo, redo, restart, commit) and every rejection reason with its
  cue listed? [FR-R03G2301-008; Spec §Replay, invalid actions]
- [x] CHK005 Is every new file named, the shared one included? [Spec §Proposed files; plan §Project Structure]
- [x] CHK006 Are the three counterexamples given with complete level data and the exact expected reports?
  [Spec §Counterexamples; data-model §Fixed levels]

## Clarity
- [x] CHK007 Is the compass ring given as 8 literal vectors in ring order (E … SE), with the wrap of the aim dial and
  of the fan's neighbours stated? [Spec §Decisions 1, 5]
- [x] CHK008 Are the four side planes and the four bevel planes given as exact inequalities, with a bevel present
  exactly when its cut is positive and every side required to keep positive length? [Spec §Decision 2; data-model
  §Crystal]
- [x] CHK009 Is the interior defined strictly (n·p < d for every present facet), row-major ordered, and is a point on
  a facet excluded? [Spec §Decision 3; Clarifications Q3; Edge Cases]
- [x] CHK010 Is the exit rule exact (least t = (d − n·p)/(n·v) over facets with n·v > 0, compared as rationals), with
  a tie at a corner spilling onto both facets? [Spec §Decision 5; Clarifications Q1; contract §Shared]
- [x] CHK011 Is the fan defined as three bands (aim − 1, aim, aim + 1) with band numbers as mask bits?
  [Spec §Decisions 5–6; Clarifications Q2]
- [x] CHK012 Is the failure order exact (dark, then stray; facets in compass order, bands 0 … 2), with the rejected
  order named? [Spec §Decision 7; Clarifications Q4]
- [x] CHK013 Are turn and step separate one-edit changes, does a step keep the aim, and are the clipping (strictly
  inside) and occupancy checks on a step's target stated? [Spec §Decision 8; Clarifications Q5; contract]
- [x] CHK014 Does the readout cover the facets, every band's exits, every facet's aurora and target, and the
  judgement? [FR-R03G2301-006; research S3; contract §Texts]
- [x] CHK015 Is the constraint form defined prefix-soundly over aim and position variables (aim then position index
  per free source, a source decided only with both), with locked sources decided from the start, collision and stray
  checkable on a prefix, dark only on a full prefix, and full-prefix agreement with the judgement?
  [Spec §Decision 9; contract §Constraint form; research S4]
- [x] CHK016 Is the shared ray query's range stated (points within ±2³¹, directions within ±2¹⁵) and its fail-closed
  result ([] outside the range, for a zero direction and when no plane faces the ray) defined?
  [contract §Shared; plan §Fail-closed paths]

## Consistency
- [x] CHK017 Do the fixture numbers agree across spec, data model, research and quickstart (5,760 settings, two
  solving 4 edits away by 24 sequences each, 5,736 dark and 22 stray, 1 / 24 / 223 / 1,038 / 2,764 / 4,878 / 5,760
  within 0 … 6 edits)? [Spec §Certified fixture; research S5; data-model; quickstart]
- [x] CHK018 Do the names agree across spec, plan, data model and contract (`AuroraGeodeSetting`, `AuroraGeodeEdit`,
  `AuroraGeodeJudgement`, `AuroraGeodeCrystal`, `s<k>`)? [contract; plan §Architecture]
- [x] CHK019 Does the spec's account of shared pieces match the plan's copy check (one lift, `HalfSpace+Ray.swift`,
  with the API baseline update and the reference regression)? [Spec §Canonical overrides, §Exit gates; plan
  §Summary; research S1]
- [x] CHK020 Do the certification claims agree (uniqueness `.none` with maxLength 4, shortest 4, `.goal` impossible
  by the mirror solution)? [US5/AC1; SC-R03G2301-006; research S5]
- [x] CHK021 Do all fixed levels satisfy the level rules the spec states, and does the CI group named agree across
  spec and plan? [data-model §Fixed levels; Spec §Exit gates; research S8]

## Input and action semantics
- [x] CHK022 Is the tick on an action only checked for monotonicity, and the play fingerprint free of it?
  [Spec §Replay strategy]
- [x] CHK023 Are undo, redo and restart semantics (refund, snapshot, restart as an undoable step) defined?
  [FR-R03G2301-009; contract §Play]
- [x] CHK024 Is the behaviour of an ended level, an unchanged aim, a value outside its dial, a step outside the
  crystal, a step onto another source and a commit that does not solve defined? [US2/AC2; US4/AC2; data-model §State
  transitions]

## UX clarity and accessibility
- [x] CHK025 Is every source's point and aim, every band number and every facet's target and aurora required to be
  readable without colour (numbers and symbols, `describe` texts)? [Spec §UI behaviour; contract §Texts]
- [x] CHK026 Is UI explicitly out of scope here with the feature that owns it named? [Spec §UI behaviour]

## GLSL 3 portability and rendering boundary
- [x] CHK027 Is it stated that this feature has no GLSL, that shaders only portray CPU truth, and where the boundary
  is first drawn? [Spec §UI behaviour; plan §Architecture]
- [x] CHK028 Is renderer acceptance required from actual GL screenshots, never mockups, with code-only art?
  [Spec §UI behaviour]

## Determinism and numeric robustness
- [x] CHK029 Are random sources, wall clocks and floating-point truth excluded? [FR-R03G2301-012]
- [x] CHK030 Are all values integers with stated bounds (|d| ≤ 20, slacks −40 … 40, products below 2⁸⁴ in Int128)?
  [plan §Fail-closed paths; data-model §Crystal]
- [x] CHK031 Is the behaviour on malformed settings defined (no trap, an out-of-range aim sends no band, extras
  ignored)? [contract §Malformed settings]

## Memory and performance
- [x] CHK032 Is a readout bounded (12 bands, 8 facets) and the digest limited to 8,192 settings? [Spec §Limits;
  plan §Technical Context]
- [x] CHK033 Is a memory budget stated for readouts and digests? [plan §Parallel work]
- [x] CHK034 Is it stated that host timing is measured, not asserted, and no hardware claim is made?
  [plan §Technical Context; Spec §Input]

## Reuse, originality and duplication
- [x] CHK035 Is the reuse of `HalfSpace`, `GridPoint`, `RingTurns` and the shared puzzle, search, encoding and
  history pieces named, and the lift justified against existing code and the later crystal games?
  [Spec §Canonical overrides; research S1, S6]
- [x] CHK036 Is the duplicate rule stated against every related game, Photon Orchard and Phase Prism first, with a
  rejection condition? [Spec §Rejection as a duplicate]

## Licensing, paid content, privacy, no-ads
- [x] CHK037 Are premium entitlement from the shared controller, no ads, no tracking and no accounts stated?
  [Spec §Canonical overrides, §Input; plan §Constitution Check XII]
- [x] CHK038 Is provenance recorded (archived prompt lines, catalog entry, golden seed)? [Spec §Assumptions]

## Testing and evidence
- [x] CHK039 Does every success criterion name a measurable count or pin and its platforms, and is every judgement
  kind SC-R03G2301-004 names reachable on a fixed level, a corner spill included? [SC-R03G2301-001 … 008; data-model
  §Fixed levels]
- [x] CHK040 Are evidence types named: command exits with run-check records, independent replay proof, source hashes
  (fingerprints, readout hash, judgement digest), simulator xcresults, the reference regression, and screenshots and
  signed device samples deferred to their features and ImplementationLock-100? [Spec §Exit gates; plan §Tests and
  commands]
- [x] CHK041 Are pins required to be predicted independently before the first build and pinned only after two
  agreeing host runs? [research S7; plan §Deterministic fixture format]

## Notes

- CHK019 failed at first: the spec left the lift to "the plan's copy check decides" and the baseline and reference
  regression to "unless the plan lifts a helper", while the plan lifts `HalfSpace+Ray.swift`. Spec §Canonical
  overrides, §Exit gates, §Proposed files and §Rejection as a duplicate now name the lift (2026-12-23).
- CHK020 failed at first: US5/AC1 asked for uniqueness `.goal`, which the two mirror solutions make impossible; the
  plan's research S5 found it and US5/AC1 now names `.none` (corrected during plan, 2026-12-23).
- CHK021 failed at first: the spec said "a round-three host group, chosen by the plan" while the plan names group c;
  the spec now names group c in §Exit gates and §Proposed files (2026-12-23).
- CHK039: every kind is reachable: `solved`, `dark` and `stray` on `r03-g23-tight` and the fixture (both fixture
  solutions use corner spills), `impossible` on the three counterexamples.
- All other items passed on the first reading.
