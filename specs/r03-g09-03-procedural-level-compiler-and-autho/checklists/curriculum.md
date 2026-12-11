# Requirements Quality Checklist: R03-G09-03 — Polar Waveglass compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G09-03. Areas: completeness, clarity, UX clarity and
accessibility, GLSL3 portability and rendering, pseudorandom determinism, uniqueness and fairness, memory and
performance, limits and failure, reuse, licensing, originality, paid content, privacy, no-ads, testing and evidence,
and consistency.
**Created**: 2026-12-11
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-11
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record (exact command exit), and a box without that record is no green.

## Completeness
- [x] CHK001 Are the level count, band count and per-band count all stated? [Spec §FR-R03G0903-001]
- [x] CHK002 Is every band's shape given with numbers (lenses, dials, twist dials, list sizes, largest amplitude,
  shards, window half-widths, moves, slack, largest space)? [Spec §Band shapes; FR-R03G0903-003; data model]
- [x] CHK003 Are the probe's figures recorded as model figures, with the narrowing order fixed in advance, the rule
  that no band is widened, and the model gaps the Swift probe must close? [Clarification 2 fallback; spec §Band
  shapes; research D8]
- [x] CHK004 Is every rejection reason named, with one reason per failing check, including `noCandidate`,
  `untaught`, `unverified` and `unsolvable`? [Spec §Edge Cases; data model] — corrected while evaluating:
  `unsolvable` was in the data model and the verdict order but had no edge case; now one.
- [x] CHK005 Are the twin-exclusion rules (pairwise distinct target petals, no swap, 1 … 12 target crests) stated
  with the reason each is needed? [Clarification 2; spec §Edge Cases; research D2]
- [x] CHK006 Are the authored levels' count, position, idea tags and note length specified? [Spec
  §FR-R03G0903-008; §Ideas]
- [x] CHK007 Is idea use defined by a computable rule for each of the 10 ideas? [Spec §Ideas; contract] — corrected
  while evaluating: `twinTwists` read "2 adjustable twists" against the contract's "2 or more"; now "2 or more".
- [x] CHK008 Is the point where an idea counts as introduced defined without choice? [Spec §Ideas; FR-R03G0903-008;
  SC-R03G0903-005] — corrected while evaluating: FR-008 said "the level that introduces it" while the contract
  checks by band; now an idea is introduced at the first level of its band, and `practice` is a tag only.
- [x] CHK009 Are the stored resource's name, schema, encoding, seed text and the app's refusal on mismatch specified?
  [Clarification 1; clarify Q4; FR-R03G0903-010]
- [x] CHK010 Are a catalog entry's stored fields listed the same in the spec and the data model? [Spec §Input schema;
  data model; research C3] — corrected while evaluating: the spec's entry lacked the authored flag, move count,
  solver work, note and palette that clarify Q4 and the data model store; now listed.
- [x] CHK011 Is every new and modified file listed with its owner? [Spec §Proposed files; plan §Project Structure]
- [x] CHK012 Are the lifted steps named with their signatures, the adopter (Phase Prism), and the compilers that keep
  their copies with reasons? [Clarification 6; clarify Q2; research D1, D7]

## Clarity
- [x] CHK013 Is a crest defined exactly (strict crest; a plateau is not a crest) and the gates fixed as the target's
  crests in spoke order? [Clarification 2; spec §Edge Cases]
- [x] CHK014 Is the competitor of the repair defined without choice (first solving setting other than the target in
  certificate order) and the separator order fixed (lowest differing gate, then the first sector 0 … 23)?
  [Clarification 2; research D3]
- [x] CHK015 Are the move count and the budget defined (witness steps by `dialSteps`, the shorter way round the ring
  of 24; budget moves + slack, at most 60)? [Spec §Band shapes; Edge Cases]
- [x] CHK016 Is the geometry key defined field by field, with the reflection, the rotation admission rule and the
  sort orders? [Clarification 4; research D5] — corrected while evaluating: the spec sorted shards only, research D5
  also sorts lenses; now the spec sorts lenses by their canonical encoding too.
- [x] CHK017 Is the digest line format exact? [Clarification 4; contract]
- [x] CHK018 Is the start draw bounded and its offsets given per dial kind (twist −6 … 6; list dials
  −⌊|allowed| / 2⌋ … ⌊|allowed| / 2⌋, cyclic; 64 tries)? [Clarification 2; contract curriculum-draw]
- [x] CHK019 Are world and tier defined with the index base stated? [Clarification 5; data model] — corrected while
  evaluating: the spec wrote ⌈index / 10⌉ while the stored index is 0-based (index / 10 + 1); both now stated, and
  the tier equals the world.
- [x] CHK020 Are the shard draws numeric (distinct sectors, gap 1 … 6, height 0 … 8, band inside 1 … 511, clear of
  the target's sweep)? [Clarification 2; research D2]

## UX clarity and accessibility
- [x] CHK021 Are the teaching notes bounded (one per authored level, 1 … 80 characters, English, localization left
  to the shared string handling)? [Spec §FR-R03G0903-008; Assumptions; contract manifest checks]
- [x] CHK022 Is UI and accessibility work (VoiceOver labels, Dynamic Type, reduced motion, system audits) stated as
  out of scope, with the owners named (catalog and notes shown by later features, input and gestures R03-G09-06,
  persistence R03-G09-08, system audits in the device campaign)? [Spec §Replay, invalid actions, UI and limits;
  clarify Q5; plan Constitution VII]

## GLSL3 portability and rendering
- [x] CHK023 Is it stated that this feature has no GLSL, no GL context and no frame, so GLSL ES 3.00 portability and
  final render screenshots are owned by R03-G09-04 (scene) and R03-G09-05 (lighting)? [Spec §Procedural art
  acceptance; plan Constitution I, XIII; plan §Context lifecycle]

## Pseudorandom determinism and replay
- [x] CHK024 Is compilation stated to be a pure function of the manifest and authored levels, with no clock, system
  random source or file input? [Spec §FR-R03G0903-002; Nonfunctional guardrails]
- [x] CHK025 Is the seed path exact (manifest seed, `derive(seed, index: global level index)`, then the attempt
  index, inside the shared filler, feeding `SeededRandom`), with the earlier label form recorded as corrected?
  [Clarify Q3; FR-R03G0903-012; research C1]
- [x] CHK026 Is the digest pinned on 3 platforms and byte equality with a fresh compile required, one band per test
  case, with `compileBand` depending only on the manifest and the band index? [Spec §SC-R03G0903-004;
  FR-R03G0903-010; contract]
- [x] CHK027 Are seeds 0 and `UInt64.max` valid, and does another seed change the generated levels only? [Spec §Edge
  Cases; User Story 2 scenario 2]

## Uniqueness and fairness
- [x] CHK028 Is uniqueness defined over the whole space, certified, re-checked independently to a count of 1, and
  cross-checked by brute force and `certify` on levels of at most 4,096 settings? [Spec §FR-R03G0903-006;
  SC-R03G0903-002]
- [x] CHK029 Is a contrast required for every level, with the rejection when none exists? [Spec §FR-R03G0903-005;
  Edge Cases]
- [x] CHK030 Are duplicates defined to include reordered, mirrored and admitted-rotation twins, each to be refused in
  a test? [Spec §FR-R03G0903-007; SC-R03G0903-003]
- [x] CHK031 Is difficulty measurable (move ranges per band; moves non-decreasing within a band's generated levels;
  medians of the 18 generated levels strictly rising)? [Spec §SC-R03G0903-006; Band shapes]
- [x] CHK032 Is every band's largest move count shown reachable and every budget at most 60 by arithmetic? [Spec
  §Band shapes grounding]

## Memory and performance
- [x] CHK033 Are the memory bounds numeric (certificate at most 65,536 entries, space at most 5,184 settings, at most
  48 key images per candidate, resource under 1 MB)? [Clarify Q5; Nonfunctional guardrails; plan §Memory budget]
  — corrected while evaluating: the spec said the resource size was "measured in planning", but planning only
  estimated it (under 250 KB); now stated as an estimate with the generated file's byte count recorded in Tuning.
- [x] CHK034 Are the performance bounds measurable without timing on CI (solver work counted against 4,000,000; each
  test class under 30 s on the host, measured; one band per test case; band 5 compiled once per suite)? [Spec
  §Nonfunctional guardrails; Limits; plan Performance Goals; research D11]

## Limits and failure
- [x] CHK035 Are all search limits numeric (work 4,000,000; certificate 65,536; repair 16 rounds; 64 crystal draws;
  64 start tries; attempts 2,000 standard, at most 10,000)? [Spec §Limits; plan §Fail-closed paths; data model]
- [x] CHK036 Is the outcome of an unfillable band specified (index, rejection counts, no partial catalog)? [Spec
  §FR-R03G0903-009; User Story 5 scenario 2]
- [x] CHK037 Are at least 6 invalid inputs required, each refused with the reason code and the first bad value, in a
  fixed check order? [Spec §SC-R03G0903-007; FR-R03G0903-012; contract manifest checks]
- [x] CHK038 Are impossible states listed? [Spec §Input schema]
- [x] CHK039 Do the shared draw's input refusals return nil before any random draw, leaving the generator state
  unchanged? [Contract curriculum-draw §start; plan §Fail-closed paths]

## Reuse, licensing, originality, paid content, privacy, no-ads
- [x] CHK040 Is every shared piece named, with the rule that none is forked, the lifted steps replace Phase Prism's
  copies, and Phase Prism's stored curriculum stays byte-identical? [Spec §Shared features; Reuse; Rejection as a
  duplicate; FR-R03G0903-012; SC-R03G0903-008]
- [x] CHK041 Do the requirements exclude third-party content (levels generated from a seed or written in code, no
  file input, archived seeds provenance only)? [Spec §FR-R03G0903-002; clarification 5; plan Constitution X]
- [x] CHK042 Is originality defined measurably (no two levels share a fingerprint or geometry key; no catalog or
  compiler already in `PolarWaveglassCore`; no level copied from another game)? [Spec §FR-R03G0903-007; Rejection as
  a duplicate]
- [x] CHK043 Is the experience's premium tier stated as coming only from the shared purchase controller, untouched
  here? [Spec §Canonical overrides]
- [x] CHK044 Do the requirements add no network, account, tracking or data collection? [Spec §Canonical overrides;
  plan Constitution VIII]
- [x] CHK045 Do the requirements exclude advertising of any kind? [Spec §Canonical overrides; plan Constitution XII]

## Testing and evidence
- [x] CHK046 Are the evidence types named: command exits by run-check, witness replay (`PolarWaveglassReplay.verify`
  and the public play with a commit), certificate re-check, brute force and `certify`, byte equality with the stored
  resource, a pinned digest on 3 platforms, simulator result bundles (`r03g0903-core-27`/`-26`,
  `r03g0903-sim-27`/`-26`), source hashes (Phase Prism's package manifest, compiler hash only), Phase Prism's
  unchanged resource and the probe's printed figures? Final render screenshots, GLSL portability, accessibility and
  signed device samples are out of scope (no frames, no UI, no device items; owned by R03-G09-04 … 08 and the device
  campaign). [Plan §Tests and commands; quickstart; spec §Procedural art acceptance; Device-only items]
- [x] CHK047 Are the three counterexamples concrete enough to become fixed test levels with stated counts? [Spec
  §Counterexamples; contract §Tests]
- [x] CHK048 Is the lift's draw-order proof independent of Phase Prism (pinned draw and generator state, the skip
  order by closure counters, equality with the pre-lift loop on 1,000 seeded cases)? [Contract curriculum-draw
  §Tests; quickstart step 1]

## Consistency
- [x] CHK049 Do the spec, contracts and data model agree on names, reasons and the reason code
  `r3-g09.curriculum`? [Contracts; data model]
- [x] CHK050 Do the spec's band table, the data model's shapes and the contract's shape ranges agree? [Spec §Band
  shapes; data model; contract §PolarBandShape]
- [x] CHK051 Can every idea a band's shape produces only be introduced by that band or earlier (band 1 amplitude and
  twist dials only, no shard; fixed lens needs 2 lenses, band 3; twin twists need 2 twist dials, band 4)? [Spec
  §Ideas; Band shapes; research D2]
- [x] CHK052 Are the contradictions C1 … C4 found at planning resolved in the spec text? [Research §Contradictions;
  clarify Q2 … Q4] — C1, C2 and C4 were corrected at planning; C3 closed by the CHK010 correction.

## Notes
- `/speckit-implement` reads these markers and does not change them.
- Gaps fixed while evaluating (2026-12-11), all corrected in spec.md: CHK004 (an `unsolvable` edge case), CHK007
  (`twinTwists` by 2 or more adjustable twists), CHK008 (an idea is introduced at the first level of its band;
  `practice` a tag only), CHK010 (the catalog entry's stored fields), CHK016 (lenses sorted in the geometry key),
  CHK019 (world from the 1-based position or the 0-based stored index; tier equals world) and CHK033 (the resource
  size an estimate, measured in Tuning).
