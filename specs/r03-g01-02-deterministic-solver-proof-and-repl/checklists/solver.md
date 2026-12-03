# Requirements Quality Checklist: R03-G01-02 — Harmonic Helix solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G01-02. Areas: completeness, clarity, determinism, boundedness,
proof independence, memory, performance, licensing, originality, paid content, privacy, no-ads, and testing and
evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification or plan was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are all four result kinds defined, each with what it carries? [Spec §FR-R03G0102-006; contract]
- [x] CHK002 Are the witness fields and their invariants complete: moves equal to the number of turns, the turns
  solving the level, and the contrast not solving it? [Spec §Input schema; data-model]
- [x] CHK003 Is it stated what happens when the minimal witness exceeds the level's move budget? [Spec §Edge Cases;
  corrected 2026-12-03: the solver ignores the budget, `verify` returns false, and the curriculum requires
  moves ≤ budget]

## Clarity
- [x] CHK004 Is the exactness of the per-spiral search argued from the kernel's structure? [Clarification Q1]
- [x] CHK005 Are minimality, circular distance and the tie-break order exact? [Clarification Q2; research D2]
- [x] CHK006 Is the contrast chosen, and its reason computed, by a stated rule? [Clarification Q3]
- [x] CHK007 Are the lines of the replay digest exactly specified? [Clarification Q4; contract]

## Determinism and boundedness
- [x] CHK008 Is the search order fixed (spirals, dials, lexicographic order of settings) with no time input?
  [Clarification Q5; contract]
- [x] CHK009 Is the work unit defined, along with the rule that cuts the search (product greater than the remaining
  budget gives undecided)? [Clarifications Q1, Q5]
- [x] CHK010 Is it required that partial evidence is never reported as a verdict? [Spec §FR-R03G0102-005]

## Proof independence
- [x] CHK011 Is a witness re-verified using only the public play, separately from the solver? [Spec
  §FR-R03G0102-008; contract `verify`]
- [x] CHK012 Is agreement required with an independent brute force, and with the shared validator? [Spec
  §SC-R03G0102-001, 006]

## Edge cases
- [x] CHK013 Are these cases addressed: a trivial start, ties, an exact-half turn, repeated dials, an over-budget
  product, overflow, an unsolvable spiral, and no contrast? [Spec §Edge Cases; plan §Fail-closed]

## Memory and performance
- [x] CHK014 Is work counted rather than timed, and is the default budget stated? [Spec §Limits; contract]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK015 Is the solver original and pure, with no network, data, ads or purchase involvement? [Plan
  §Constitution]

## Testing and evidence
- [x] CHK016 Does every success criterion carry a count? [Spec §SC-R03G0102-001…008]
- [x] CHK017 Are the evidence types named? They are run-check exits, brute-force and validator agreement
  (independent replay), a pinned replay digest on 3 platforms (a source hash) and simulator result bundles. No frames,
  no device items. [Plan §Tests]

## Consistency
- [x] CHK018 Do the spec, contract and data model agree on names, results and the reason code? [Contract;
  data-model]
- [x] CHK019 Is the R03-F07 witness shape mapped explicitly? [Spec §FR-R03G0102-010; research D4]
- [x] CHK020 Are R03-G01-01's rules required to keep their behaviour, with only an internal addition? [Spec
  §FR-R03G0102-012; plan §Project Structure]

## Notes
- `/speckit-implement` reads these markers and does not change them.
