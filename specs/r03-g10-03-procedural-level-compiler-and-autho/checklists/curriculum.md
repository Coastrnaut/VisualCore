# Requirements Quality Checklist: R03-G10-03 — Standing Wave Garden compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G10-03. Areas: completeness, clarity, UX clarity and
accessibility, GLSL3 portability and rendering, pseudorandom determinism, uniqueness and fairness, memory and
performance, limits and failure, reuse, licensing, originality, paid content, privacy, no-ads, testing and evidence,
and consistency.
**Created**: 2026-12-24
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-24
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record (exact command exit), and a box without that record is no green.

## Completeness
- [x] CHK001 Are the level count, band count and per-band count all stated? [Spec §FR-R03G1003-001]
- [x] CHK002 Is every band's shape given with numbers (walls, widths, dials with wall and mode caps, list sizes,
  amplitude, seeds, thorns, socket half-widths, allowed ideas, moves, slack, largest space)? [Spec §Band shapes;
  FR-R03G1003-003; data model]
- [x] CHK003 Are the probe's figures recorded as model figures, with the narrowing order fixed in advance, the rule
  that no band is widened, and the Swift probe named as the measurement? [Clarification 2 fallback; spec §Band
  shapes; research D8]
- [x] CHK004 Is every rejection reason named, with one reason per failing check, including `noCandidate`,
  `untaught`, `unverified` and `unsolvable`? [Spec §Edge Cases; data model]
- [x] CHK005 Is the twin rule stated over whole height vectors of every setting, with the reason a per-dial check is
  not enough (joint wall-and-mode twins)? [Clarification 2; rule facts; research D2; plan pre-mortem]
- [x] CHK006 Are the authored levels' count, position, idea tags, note length and size specified? [Spec
  §FR-R03G1003-008; §Ideas; clarification 3] — corrected while evaluating: nothing bounded an authored level's
  settings, so FR-R03G1003-006's brute force "on every level" could fail for a large authored level; clarification 3
  now requires at most 3,072 settings.
- [x] CHK007 Is idea use defined by a computable rule for each of the 10 ideas? [Spec §Ideas; contract curriculum]
- [x] CHK008 Is the point where an idea counts as introduced defined without choice, with `practice` a tag only?
  [Spec §Ideas; FR-R03G1003-008; SC-R03G1003-005]
- [x] CHK009 Are the stored resource's name, schema, encoding, seed text and the app's refusal on mismatch specified?
  [Clarification 1; clarify Q4; FR-R03G1003-010]
- [x] CHK010 Are a catalog entry's stored fields listed the same in the spec and the data model? [Spec §Input schema;
  clarify Q4; data model]
- [x] CHK011 Is every new and modified file listed with its owner? [Spec §Proposed files; plan §Project Structure]
- [x] CHK012 Are the six lifted steps named with their signatures, the adopter (Polar Waveglass), and the compilers
  that keep their copies with the reason? [Clarification 6; clarify Q1; research D1; contract curriculum-lifts]

## Clarity
- [x] CHK013 Is the height of a seed defined exactly by reference to the committed field (table, phase index, rest on
  a wall), with no second height function? [Spec §Canonical overrides R03-G10-01; clarify Q5]
- [x] CHK014 Is the competitor of the repair defined without choice (first solution other than the target in
  certificate order) and the separator fixed (the lowest seed whose competitor height differs; socket narrowed to
  exclude it)? [Clarification 2; research D4]
- [x] CHK015 Are the move count and the budget defined (witness steps by `dialSteps`, walls on the line, modes on the
  ring; budget moves + slack, at most 60)? [Spec §Band shapes; Edge Cases]
- [x] CHK016 Is the geometry key defined field by field, with the mirror map, its parity rule, the exactness check and
  the thorn sort? [Clarification 4; research D6] — corrected while evaluating: the spec kept windows "for odd modes
  and negated for even ones" without saying what a level with both parities does; it now says such a level has no
  mirror image, and how a negated window reads (−hi … −lo).
- [x] CHK017 Is the digest line format exact? [Clarification 4; contract curriculum]
- [x] CHK018 Is the start draw bounded and its offsets given per dial kind (mode −⌊k/2⌋ … ⌊k/2⌋, wall −(k − 1) …
  k − 1, indices modulo the list size, 64 tries) and consistent with the committed shared draw? [Clarification 2;
  edge cases; research §0 corrections]
- [x] CHK019 Are world and tier defined with the index base stated? [Clarification 5; data model]
- [x] CHK020 Are aimed thorns numeric (seed, reachable height beyond the target, band from between the target and hc
  up to hc + 0 … 4, never containing 0, socket widened to hc)? [Clarification 2; research D3; plan §Fail-closed
  paths] — text corrected to the spec at T-R03G1003-034 (it read "hc − 1 or hc + 1").

## UX clarity and accessibility
- [x] CHK021 Are the teaching notes bounded (one per authored level, 1 … 80 characters, English, localization left to
  the shared string handling)? [Spec §FR-R03G1003-008; Assumptions; contract manifest checks]
- [x] CHK022 Is UI and accessibility work stated as out of scope, with the owners named (catalog and notes shown by
  later features, input and gestures R03-G10-06, persistence R03-G10-08, system audits in the device campaign)?
  [Spec §Replay, invalid actions, UI and limits; clarify Q5; plan Constitution VII]

## GLSL3 portability and rendering
- [x] CHK023 Is it stated that this feature has no GLSL, no GL context and no frame, so GLSL ES 3.00 portability and
  final render screenshots are owned by R03-G10-04 (scene) and R03-G10-05 (lighting)? [Spec §Procedural art
  acceptance; plan Constitution I, XIII; plan §Context lifecycle]

## Pseudorandom determinism and replay
- [x] CHK024 Is compilation stated to be a pure function of the manifest and authored levels, with no clock, system
  random source or file input? [Spec §FR-R03G1003-002; Nonfunctional guardrails]
- [x] CHK025 Is the seed path exact (manifest seed, `derive(seed, index: global level index)`, then the attempt index,
  inside the shared filler, feeding `SeededRandom`)? [Clarify Q3; FR-R03G1003-012; research D5]
- [x] CHK026 Is the digest pinned on 3 platforms and byte equality with a fresh compile required, one band per test
  case? [Spec §SC-R03G1003-004; FR-R03G1003-010; contract curriculum]
- [x] CHK027 Are seeds 0 and `UInt64.max` valid, and does another seed change the generated levels only? [Spec §Edge
  Cases; User Story 2 scenario 2]
- [x] CHK028 Is the draw order fixed step by step so that the same seed gives the same recipe? [Research D2, D3]

## Uniqueness and fairness
- [x] CHK029 Is uniqueness defined over the whole space by setting (an identical-outcome twin counts), certified,
  re-checked independently to a count of 1, and cross-checked by brute force and `certify` on every level? [Spec
  §FR-R03G1003-006; SC-R03G1003-002; Assumptions]
- [x] CHK030 Is a contrast required for every level, with the rejection when none exists? [Spec §FR-R03G1003-005;
  Edge Cases]
- [x] CHK031 Are duplicates defined to include thorn-reordered and exact-mirror twins, each to be refused in a test,
  and an inexact mirror kept distinct? [Spec §FR-R03G1003-007; SC-R03G1003-003; counterexample 3]
- [x] CHK032 Is difficulty measurable (move ranges per band; moves non-decreasing within a band's generated levels;
  medians of the 18 generated levels strictly rising)? [Spec §SC-R03G1003-006; Band shapes]
- [x] CHK033 Is every band's largest move count shown reachable and every budget at most 60 by arithmetic? [Spec
  §Band shapes grounding]
- [x] CHK034 Are the three counterexamples stated with exact numbers that a test can reproduce (1a: 5 settings at
  (8, 8); 1b: 2 of 9; 2: counts per w and repair rounds with final sockets; 3: 1 against 0 solutions and the phase
  indices 2 and 23)? [Spec §Counterexamples]

## Memory and performance
- [x] CHK035 Are the memory bounds numeric (certificate at most 65,536 entries, at most 3,072 settings and height
  vectors per draft, at most 2 key images per level, resource under 1 MB with an estimate)? [Clarify Q5;
  Nonfunctional guardrails; plan §Memory budget]
- [x] CHK036 Are the performance bounds measurable without timing on CI (solver work counted against 4,000,000; each
  test class under 30 s on the host, measured; one band per test case)? [Spec §Nonfunctional guardrails; Limits;
  plan Performance Goals; research D11]

## Limits and failure
- [x] CHK037 Are all search limits numeric (work 4,000,000; certificate 65,536; repair 16 rounds; 64 drafts; 64 start
  tries; attempts 2,000 standard, at most 10,000)? [Spec §Limits; plan §Fail-closed paths; data model]
- [x] CHK038 Is the outcome of an unfillable band specified (index, rejection counts, no partial catalog)? [Spec
  §FR-R03G1003-009; User Story 5 scenario 2]
- [x] CHK039 Are at least 6 invalid inputs required, each refused with the reason code and the first bad value, in a
  fixed check order? [Spec §SC-R03G1003-007; FR-R03G1003-012; contract manifest checks]
- [x] CHK040 Are impossible states listed, including an identical-outcome twin? [Spec §Input schema]
- [x] CHK041 Are the lifted steps' failure exits defined (repair's three "ambiguous" exits and passed-through probe
  failures; `accept` replaying only last; `decodeCatalog`'s three errors)? [Contract curriculum-lifts; plan
  §Fail-closed paths]

## Reuse, licensing, originality, paid content, privacy, no-ads
- [x] CHK042 Is every shared piece named, with the rule that none is forked, the six lifts replace Polar Waveglass's
  copies, and Polar Waveglass's stored curriculum stays byte-identical? [Spec §Shared features; Reuse; Rejection as a
  duplicate; FR-R03G1003-012; SC-R03G1003-008]
- [x] CHK043 Do the requirements exclude third-party content (levels generated from a seed or written in code, no
  file input, archived seeds provenance only)? [Spec §FR-R03G1003-002; clarification 5; plan Constitution X]
- [x] CHK044 Is originality defined measurably (no two levels share a fingerprint or geometry key; no catalog or
  compiler already in `StandingWaveGardenCore`)? [Spec §FR-R03G1003-007; Rejection as a duplicate]
- [x] CHK045 Is the experience's premium tier stated as coming only from the shared purchase controller, untouched
  here? [Spec §Canonical overrides]
- [x] CHK046 Do the requirements add no network, account, tracking or data collection? [Spec §Canonical overrides;
  plan Constitution VIII]
- [x] CHK047 Do the requirements exclude advertising of any kind? [Spec §Canonical overrides; plan Constitution XII]

## Testing and evidence
- [x] CHK048 Are the evidence types named: command exits by run-check, independent replay proof
  (`StandingWaveGardenReplay.verify` and the public play with a commit), certificate re-check, brute force and
  `certify`, byte equality with the stored resource, a pinned digest on 3 platforms, simulator result bundles
  (`r03g1003-core-27`/`-26`, `r03g1003-sim-27`/`-26`), source hashes (Polar Waveglass's package manifest), Polar
  Waveglass's unchanged tests, and the reference regression? [Spec §SC-R03G1003-008; plan §Tests and commands;
  quickstart]
- [x] CHK049 Are final render screenshots and later signed device samples stated as not applicable to this feature,
  with their owners (R03-G10-04/05; the device campaign after ImplementationLock-100)? [Spec §Procedural art
  acceptance; plan §Tests "Device automation prepared but disabled"]
- [x] CHK050 Is a checked box alone rejected as evidence, so every success criterion needs a run-check record? [This
  checklist's ownership note; plan §Tests and commands]

## Consistency
- [x] CHK051 Do the spec, research, data model and contracts agree on the band table, the idea introduction, the
  rejection reasons and the stored entry? [Spec §Band shapes, §Ideas; data model; contract curriculum]
- [x] CHK052 Do the spec's wall start draw and the committed `CurriculumDraw.start` agree? [Clarification 2; edge
  cases; research §0] — corrected at plan time (2026-12-24): the specify text clamped walls; the shared draw wraps,
  and the spec now says so.

## Notes

- Two corrections while evaluating (CHK006, CHK016) and one at plan time (CHK052), each made in spec.md first.
- `/speckit-implement` reads this checklist's state and does not change its markers.
