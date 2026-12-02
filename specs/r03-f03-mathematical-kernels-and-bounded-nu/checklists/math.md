# Requirements Quality Checklist: R03-F03 — Round 3 math kernels

**Purpose**: Unit tests for the requirements of R03-F03 (completeness, clarity, determinism, numeric bounds, memory,
performance, licensing, originality, paid content, privacy, no-ads, testing and evidence)
**Created**: 2026-12-01
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. Evaluated 2026-12-01 by the lead under the
owner's standing delegation; a failed item was corrected in the specification or plan first and the correction is
named. A checked box is never evidence of a property: each one is proven by the command in quickstart.md and its
run-check record.

## Completeness
- [x] CHK001 Is each Round 3 abstraction mapped to a new kernel or to an existing type it reuses? [Spec §Overrides,
  FR-R03F03-011; research D6]
- [x] CHK002 Are the reasons for not adding a kernel (Z₁₂ hue arithmetic, timeline hashing) stated? [Spec §Rejection
  as a duplicate]
- [x] CHK003 Does every kernel have input ranges, an error bound or exactness, and a cost bound? [Spec §Input schema,
  Clarifications, §Limits; FR-R03F03-010]
- [x] CHK004 Is the canonical byte layout that the hashes cover written down? [Clarifications Q5]

## Clarity
- [x] CHK005 Is the fixed-point format of harmonic values defined, with its overflow proof? [Clarifications Q2]
- [x] CHK006 Is the segment error bound a formula with named terms, and is "uncertain" defined by it? [Clarifications
  Q3]
- [x] CHK007 Is the exact vertex representation defined, with the integer width and the largest intermediate value?
  [Clarifications Q4]

## Determinism and replay
- [x] CHK008 Is independence from the platform's trigonometric library required and justified by a counterexample?
  [Spec §FR-R03F03-001, Counterexample 1]
- [x] CHK009 Is the replay proof defined as the same committed hash on host, iOS 27.2 and iOS 26.5? [Spec
  §SC-R03F03-001, 004; Plan §Tests]
- [x] CHK010 Are pseudorandom inputs avoided or fixed (golden inputs, no random generation in tests)? [Spec §Replay;
  Plan §Tests]

## Numeric edge cases
- [x] CHK011 Are phase wrap, zero-length segments, parallel segments, vertex-through planes, face-equal planes,
  all-removing and no-op cuts specified? [Spec §Edge Cases]
- [x] CHK012 Is the behaviour for values that do not fit the hash layout defined (refuse, never truncate)? [Plan
  §Fail-closed paths]

## Memory and performance
- [x] CHK013 Are time bounds quantified (4,096 samples < 0.5 s, 64 cuts < 0.5 s, tests < 2 s each)? [Spec §Limits,
  SC-R03F03-008]
- [x] CHK014 Is the polytope size bounded (box plus at most 64 cuts) so memory stays bounded? [Spec §Input schema]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK015 Is the origin of the CORDIC constants stated (computed, committed, documented)? [Research D1]
- [x] CHK016 Is it stated that the feature adds pure math only: no purchase, advertising, data collection or network?
  [Plan Constitution VIII, XII]

## Testing and evidence
- [x] CHK017 Does each success criterion carry a count? [Spec §SC-R03F03-001…008]
- [x] CHK018 Are refusal cases counted (at least 12 across the three kernels)? [Spec §SC-R03F03-005]
- [x] CHK019 Are the evidence types named: command exits (run-check), committed golden hashes (independent replay),
  simulator test runs (result bundles), and the source hash of the audit? Device samples are not applicable (pure CPU
  math). [Plan §Tests, Spec §Overrides]

## Consistency
- [x] CHK020 Do the plan's API names match the contract and the data model? [Plan §Project Structure,
  contracts/math-api.md, data-model.md]

## Notes
- `/speckit-implement` reads these markers and does not change them.
