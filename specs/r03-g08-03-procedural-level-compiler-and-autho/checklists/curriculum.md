# Requirements Quality Checklist: R03-G08-03 — Phase Prism compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G08-03. Areas: completeness, clarity, determinism, uniqueness and
fairness, teaching order, persistence, limits, reuse, licensing, originality, paid content, privacy, no-ads, and
testing and evidence.
**Created**: 2026-12-10
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-10
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are the level count, band count and per-band count all stated? [Spec §FR-R03G0803-001]
- [x] CHK002 Is every band's shape given with numbers (lanes, layers, packets, dials and list sizes, adjustable and
  fixed chambers, arms, beads per packet, traps, moves, slack)? [Spec §Band shapes; FR-R03G0803-003]
- [x] CHK003 Are the probe's measured figures recorded, with the narrowing order fixed in advance and the outcome
  (three cells narrowed) stated? [Clarification 2 fallback; spec §Band shapes; research D6]
- [x] CHK004 Is every rejection reason named, with one reason per failing check, including `untaught`,
  `noCandidate` and `unverified`? [Spec §Edge Cases; data model]
- [x] CHK005 Are all four twin-exclusion rules (stacked dials, dark dials, dials below every judged facet, harmonic
  dials without a fixed odd-arm chamber) stated with the reason each is needed? [Clarification 2; research D2]
- [x] CHK006 Are the authored levels' count, position, idea tags and note length specified? [Spec §FR-R03G0803-008;
  §Ideas]
- [x] CHK007 Is idea use defined by a computable rule for each of the 10 ideas, and the introduction band of each?
  [Spec §Ideas; contract]
- [x] CHK008 Are the stored resource's name, schema, encoding and the app's refusal on mismatch specified?
  [Clarification 1; second session; FR-R03G0803-010]
- [x] CHK009 Is every new and modified file listed with its owner? [Spec §Proposed files; plan §Project Structure]
- [x] CHK010 Are the shared verdict's adopters and the two kept chains named with reasons? [Second session; research
  D1]

## Clarity
- [x] CHK011 Are "full" and "dark" facets defined exactly (numerator equal to 4^k, numerator 0)? [Second session]
- [x] CHK012 Is "receives light" defined exactly (a nonzero numerator on one of the chamber's lanes in the layer above,
  the source lane for layer 1)? [Second session]
- [x] CHK013 Is the competitor of the repair defined without choice (first solving setting other than the target in
  certificate order) and the facet scan order fixed? [Clarification 2; research D3]
- [x] CHK014 Are the move count and the budget defined (witness turns; moves + slack, at most 60)? [Spec §Band shapes]
- [x] CHK015 Is the geometry key defined field by field, with the mirror and the sort orders? [Clarification 4;
  research D4]
- [x] CHK016 Is the digest line format exact? [Clarification 4]
- [x] CHK017 Is the start draw bounded and its offsets given per dial kind? [Clarification 2; contract]

## Determinism and replay
- [x] CHK018 Is compilation stated to be a pure function of the manifest and authored levels, with no clock, system
  random source or file input? [Spec §FR-R03G0803-002]
- [x] CHK019 Is the seeded random source named and the per-band seed derivation left to the shared filler?
  [Plan §Technical Context; FR-R03G0803-012]
- [x] CHK020 Is the digest pinned on 3 platforms and byte equality with a fresh compile required? [Spec
  §SC-R03G0803-004; FR-R03G0803-010]

## Uniqueness and fairness
- [x] CHK021 Is uniqueness defined over the whole space and required to be certified and re-checked independently?
  [Spec §FR-R03G0803-006]
- [x] CHK022 Is a contrast required for every level, with the rejection when none exists? [Spec §FR-R03G0803-005;
  Edge Cases]
- [x] CHK023 Are duplicates defined to include reordered and lane-mirrored twins? [Spec §FR-R03G0803-007;
  SC-R03G0803-003]
- [x] CHK024 Is difficulty measurable (move ranges per band; medians strictly rising over the 18 generated levels)?
  [Spec §SC-R03G0803-006] — corrected while evaluating: the median's level set was unstated; now the 18 generated.

## Limits and failure
- [x] CHK025 Are all search limits numeric (work 4,000,000; certificate 65,536; repair 16 rounds; 64 draws; attempts
  ≤ 10,000)? [Spec §Limits; plan §Fail-closed paths]
- [x] CHK026 Is the outcome of an unfillable band specified (index, rejection counts, no partial catalog)? [Spec
  §FR-R03G0803-009]
- [x] CHK027 Are at least 6 invalid inputs required, each with the reason code? [Spec §SC-R03G0803-007; contract
  manifest checks]
- [x] CHK028 Are impossible states listed? [Spec §Input schema]

## Reuse, licensing, originality, paid content, privacy, no-ads
- [x] CHK029 Is every shared piece named, with the rule that none is forked and the lifted verdict replaces its copies?
  [Spec §Shared features; Rejection as a duplicate]
- [x] CHK030 Do the requirements exclude third-party content (levels generated from a seed or written in code, no
  imported data)? [Spec §Product meaning; Assumptions]
- [x] CHK031 Is the experience's premium tier stated as coming only from the shared purchase controller, untouched
  here? [Spec §Canonical overrides]
- [x] CHK032 Do the requirements add no network, account, tracking or advertising surface? [Spec §Canonical
  overrides; plan §Constitution Check]

## Testing and evidence
- [x] CHK033 Are the evidence types named: command exits by run-check, witness replay, certificate re-check, brute
  force and certify, byte equality with the stored resource, a pinned digest on 3 platforms, the earlier games'
  unchanged resources, the probe's printed figures? Final render screenshots, GLSL portability, accessibility and
  signed device samples are out of scope (no frames, no UI, no device items; owned by R03-G08-04 … 10). [Plan §Tests;
  spec §Procedural art acceptance]
- [x] CHK034 Are the three counterexamples concrete enough to become fixed test crystals? [Spec §Counterexamples;
  contract §Tests]

## Consistency
- [x] CHK035 Do the spec, contract and data model agree on names, reasons and the reason code `r3-g08.curriculum`?
  [Contract; data model]
- [x] CHK036 Do the spec's band table, the probe's shapes and the contract's shape ranges agree? [Spec §Band shapes;
  research D6; contract §PrismBandShape]
- [x] CHK037 Does the harmonic-twin edge case agree with clarification 2's rule? [Spec §Edge Cases] — corrected while
  evaluating: the edge case still named "an odd arm in the dial's reach"; now "a fixed chamber with an odd arm".

## Notes
- `/speckit-implement` reads these markers and does not change them.
- Gaps fixed while evaluating (2026-12-10): CHK024 (SC-R03G0803-006's median over the 18 generated levels) and CHK037
  (the harmonic-twin edge case), both corrected in spec.md.
