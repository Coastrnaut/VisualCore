# Requirements Quality Checklist: R03-G11-03 — Sinewave Sculptor compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G11-03. Areas: completeness, clarity, UX clarity and
accessibility, GLSL3 portability and rendering, pseudorandom determinism, uniqueness and fairness, memory and
performance, limits and failure, reuse, licensing, originality, paid content, privacy, no-ads, testing and evidence,
and consistency.
**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record (exact command exit), and a box without that record is no green.

## Completeness
- [x] CHK001 Are the level count, band count and per-band count all stated? [Spec §FR-R03G1103-001]
- [x] CHK002 Is every band's shape given with numbers (harmonics, frequency rule, dials, amplitude and phase list
  sizes, silence rule, windows, voids, half-widths, allowed ideas, moves, slack, largest space)? [Spec §Band shapes;
  FR-R03G1103-003; data model] — corrected while evaluating: the "Voids" column did not say whether repair voids count;
  the spec now says it counts aimed voids, the repair may add point voids up to 8 in all, none in band 1.
- [x] CHK003 Are the probe's figures recorded as model figures, with the narrowing order fixed in advance, the rule
  that no band is widened, and the Swift probe named as the measurement? [Clarification 2 fallback; spec §Band
  shapes grounding; research D8]
- [x] CHK004 Is every rejection reason named, with one reason per failing check, including `noCandidate`, `untaught`,
  `unverified` and `unsolvable`? [Spec §Edge Cases; data model]
- [x] CHK005 Is the twin rule stated over the whole setting space with an exact outcome key (the least cyclic
  renumbering of the 24 samples), covering both renumbering and silent-phase twins? [Clarification 2; rule facts;
  clarify Q1; research D2]
- [x] CHK006 Are the authored levels' count, position, idea tags, note length and size (at most 4,096 settings)
  specified? [Spec §FR-R03G1103-008; §Ideas; clarification 3]
- [x] CHK007 Is idea use defined by a computable rule for each of the 10 ideas? [Spec §Ideas; contract curriculum]
- [x] CHK008 Is the point where an idea counts as introduced defined without choice, with `practice` a tag only?
  [Spec §Ideas; FR-R03G1103-008; SC-R03G1103-005]
- [x] CHK009 Are the stored resource's name, schema, encoding, seed text and the app's refusal on mismatch specified?
  [Clarification 1; clarify Q4; FR-R03G1103-010]
- [x] CHK010 Are a catalog entry's stored fields listed the same in the spec and the data model? [Spec §Input schema;
  clarify Q4; data model]
- [x] CHK011 Is every new and modified file listed with its owner? [Spec §Proposed files; plan §Project Structure]
- [x] CHK012 Are the two lifted steps named with their signatures, the adopter (Standing Wave Garden), and the
  compilers that keep their idea-gate copies with the reason? [Clarification 6; clarify Q1; research D0, D1;
  contract curriculum-ideas]

## Clarity
- [x] CHK013 Are the samples defined exactly by reference to the committed loop (pinned 24-entry table, phase ring),
  with no second sample function? [Spec §Canonical overrides R03-G11-01; clarification 1]
- [x] CHK014 Is the competitor of the repair defined without choice (first solution other than the target) and the
  separator fixed (a point void at its first sample that meets no target edge)? [Clarification 2; research D4]
- [x] CHK015 Are the move count and the budget defined (witness steps by `dialSteps`, amplitudes on the line, phases on
  their list's ring; budget moves + slack, at most 60)? [Spec §Band shapes; Edge Cases]
- [x] CHK016 Is the geometry key defined map by map (4 quarter turns with phase + 6, the reflection (f, p) → (−f, −p),
  24 renumberings p + f · s, harmonics and voids sorted, windows in order) with the reason each map is exact?
  [Clarification 1, 4; research D6]
- [x] CHK017 Is the digest line format exact? [Clarification 4; contract curriculum]
- [x] CHK018 Is the start draw bounded and its offsets given per dial kind (phase −⌊n/2⌋ … ⌊n/2⌋, amplitude
  −(n − 1) … n − 1, indices modulo the list size, a drawn move count, 64 tries) and consistent with the committed
  shared draw? [Clarification 2; edge cases; research §0]
- [x] CHK019 Are world and tier defined with the index base stated? [Clarification 5; data model]
- [x] CHK020 Are aimed voids numeric (a setting the windows alone accept, its first sample off every target edge, a box
  of half-width 0 … 3 narrowed until it meets no target edge, skipped when none)? [Clarification 2; research D3]

## UX clarity and accessibility
- [x] CHK021 Are the teaching notes bounded (one per authored level, 1 … 80 characters, English, localization left to
  the shared string handling)? [Spec §FR-R03G1103-008; Assumptions; contract manifest checks]
- [x] CHK022 Is UI and accessibility work stated as out of scope, with the owners named (catalog and notes shown by
  later features, input and camera R03-G11-04 and later, system audits in the device campaign)? [Spec §Replay,
  invalid actions, UI and limits; clarify Q5; plan Constitution VII]

## GLSL3 portability and rendering
- [x] CHK023 Is it stated that this feature has no GLSL, no GL context and no frame, so GLSL ES 3.00 portability and
  final render screenshots are owned by R03-G11-04 (scene) and R03-G11-05 (lighting)? [Spec §Procedural art
  acceptance; plan Constitution I, XIII; plan §Context lifecycle]

## Pseudorandom determinism and replay
- [x] CHK024 Is compilation stated to be a pure function of the manifest and authored levels, with no clock, system
  random source or file input? [Spec §FR-R03G1103-002; Nonfunctional guardrails]
- [x] CHK025 Is the seed path exact (manifest seed 0x0000621364d4137a, `derive(seed, index: global level index)`,
  then the attempt index, inside the shared filler, feeding `SeededRandom`)? [Clarify Q3; research D5]
- [x] CHK026 Is the digest pinned on 3 platforms and byte equality with a fresh compile required, one band per test
  case? [Spec §SC-R03G1103-004; FR-R03G1103-010; contract curriculum]
- [x] CHK027 Are seeds 0 and `UInt64.max` valid, and does another seed change the generated levels only? [Spec §Edge
  Cases; User Story 2 scenario 2]
- [x] CHK028 Is the draw order fixed step by step so that the same seed gives the same recipe? [Research D2, D3]

## Uniqueness and fairness
- [x] CHK029 Is uniqueness defined over the whole space by setting (an identical-outcome twin counts), certified,
  re-checked independently to a count of 1, and cross-checked by brute force and `certify` on every level? [Spec
  §FR-R03G1103-006; SC-R03G1103-002; Assumptions]
- [x] CHK030 Is a contrast required for every level, with the rejection when none exists? [Spec §FR-R03G1103-005;
  Edge Cases]
- [x] CHK031 Are duplicates defined to include quarter-turned, reflected, renumbered and void-reordered copies, each
  to be refused in a test? [Spec §FR-R03G1103-007; SC-R03G1103-003; counterexample 3]
- [x] CHK032 Is difficulty measurable (move ranges per band; moves non-decreasing within a band's generated levels;
  medians of the 18 generated levels strictly rising)? [Spec §SC-R03G1103-006; Band shapes]
- [x] CHK033 Is every band's largest move count shown reachable and every budget at most 60 by arithmetic (12 + 2)?
  [Spec §Band shapes grounding]
- [x] CHK034 Are the three counterexamples stated with exact numbers that a test can reproduce (1: harmonics, phases
  and the first three samples of both settings, 2 solutions, `trivial`; 2: the silent harmonic, 2 solutions; 3: the
  windows, 1 solution at 4 steps for the level and its image)? [Spec §Counterexamples]

## Memory and performance
- [x] CHK035 Are the memory bounds numeric (certificate at most 65,536 entries, at most 4,096 sample lists per draft,
  192 key images per level, resource under 1 MB with an estimate)? [Clarify Q5; Nonfunctional guardrails; plan
  §Memory budget]
- [x] CHK036 Are the performance bounds measurable without timing on CI (solver work counted against 4,000,000; each
  test class under 30 s on the host, measured; one band per test case)? [Spec §Nonfunctional guardrails; Limits;
  research D11]

## Limits and failure
- [x] CHK037 Are all search limits numeric (work 4,000,000; certificate 65,536; repair 16 rounds; 8 voids; 64 drafts;
  64 start tries; attempts 2,000 standard, at most 10,000)? [Spec §Limits; plan §Fail-closed paths; data model]
- [x] CHK038 Is the outcome of an unfillable band specified (index, rejection counts, no partial catalog)? [Spec
  §FR-R03G1103-009; User Story 5 scenario 2]
- [x] CHK039 Are at least 6 invalid inputs required, each refused with the reason code and the first bad value, in a
  fixed check order? [Spec §SC-R03G1103-007; FR-R03G1103-012; contract manifest checks]
- [x] CHK040 Are impossible states listed, including an identical-outcome twin and a void meeting the target's loop?
  [Spec §Input schema]
- [x] CHK041 Are the lifted steps' exits defined (`isTaught` true for the empty set; `firstTwin` nil, never the
  target, key called once for the target)? [Contract curriculum-ideas; plan §Fail-closed paths]

## Reuse, licensing, originality, paid content, privacy, no-ads
- [x] CHK042 Is every shared piece named, with the rule that none is forked, the two lifts replace Standing Wave
  Garden's copies, and its stored curriculum stays byte-identical? [Spec §Shared features; Reuse; Rejection as a
  duplicate; FR-R03G1103-012; SC-R03G1103-008]
- [x] CHK043 Do the requirements exclude third-party content (levels generated from a seed or written in code, no
  file input, archived seeds provenance only)? [Spec §FR-R03G1103-002; clarification 5; plan Constitution X]
- [x] CHK044 Is originality defined measurably (no two levels share a fingerprint or geometry key; no catalog or
  compiler already in `SinewaveSculptorCore`)? [Spec §FR-R03G1103-007; Rejection as a duplicate]
- [x] CHK045 Is the experience's premium tier stated as coming only from the shared purchase controller, untouched
  here? [Spec §Canonical overrides]
- [x] CHK046 Do the requirements add no network, account, tracking or data collection? [Spec §Canonical overrides;
  plan Constitution VIII]
- [x] CHK047 Do the requirements exclude advertising of any kind? [Spec §Canonical overrides; plan Constitution XII]

## Testing and evidence
- [x] CHK048 Are the evidence types named: command exits by run-check, independent replay proof
  (`SinewaveSculptorReplay.verify` and the public play with a commit), certificate re-check, brute force and
  `certify`, byte equality with the stored resource, a pinned digest on 3 platforms, simulator result bundles
  (`r03g1103-core-27`/`-26`, `r03g1103-sim-27`/`-26`), source hashes (the 9 package manifests unchanged), Standing
  Wave Garden's unchanged tests, and the reference regression? [Spec §SC-R03G1103-008; plan §Tests and commands;
  quickstart]
- [x] CHK049 Are final render screenshots and later signed device samples stated as not applicable to this feature,
  with their owners (R03-G11-04/05; the device campaign after ImplementationLock-100)? [Spec §Procedural art
  acceptance; plan §Tests "Device automation prepared but disabled"]
- [x] CHK050 Is a checked box alone rejected as evidence, so every success criterion needs a run-check record? [This
  checklist's ownership note; plan §Tests and commands]

## Consistency
- [x] CHK051 Do the spec, research, data model and contracts agree on the band table, the idea introduction, the
  rejection reasons and the stored entry? [Spec §Band shapes, §Ideas; data model; contract curriculum]
- [x] CHK052 Do the spec's amplitude start draw and the committed `CurriculumDraw.start` agree (indices wrap in the
  draw, amplitudes never wrap in play, distance by `dialSteps`)? [Clarification 2; edge cases; research §0]

## Notes

- One correction while evaluating (CHK002), made in spec.md first.
- `/speckit-implement` reads this checklist's state and does not change its markers.
