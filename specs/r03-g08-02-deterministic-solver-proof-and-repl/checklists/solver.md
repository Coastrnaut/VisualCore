# Requirements Quality Checklist: R03-G08-02 — Phase Prism solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G08-02: completeness, clarity and consistency; determinism,
boundedness and the exactness of the light-cone prefix judgement; witness legality and minimality (dial wrap); proof
independence; reuse of the shared pieces; UX, accessibility and GLSL portability (out of scope); memory, performance,
licensing, originality, paid content, privacy and no advertising; testing and evidence.

**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-06
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named. A checked box is never evidence of a property: each property is proven by an exact command exit in
quickstart.md and its run-check record. Evidence types: command exit; independent replay proof (brute force, witness
and certificate checkers); source hash (the R03-G08-01 pins); simulator xcresult. No render screenshots or signed
device samples belong to this feature; they come with R03-G08-04/05 and the device campaign after
ImplementationLock-100.

## Requirement Completeness

- [x] CHK001 Are the search variables, their order and their value lists named exactly? [Spec §Clarifications 1,
  FR-R03G0802-001]
- [x] CHK002 Is the constraint numbering (packet p = constraint p) and the dead-end rule stated? [Clarification 2,
  FR-R03G0802-002]
- [x] CHK003 Is every result kind defined, including `undecided` past the budget? [FR-R03G0802-005, -006]
- [x] CHK004 Is the content of a witness fully listed (target, moves, changed variables, count, work, contrast,
  certificate, flag contradiction)? [FR-R03G0802-006, clarify session 2]
- [x] CHK005 Is the board rule for accepted starts written out field by field? [Clarification 8, FR-R03G0802-007]
- [x] CHK006 Are the replay digest's inputs (state before the first action and after each, refused actions included)
  specified? [FR-R03G0802-010]
- [x] CHK007 Are the R03-F07 parts of a witness named? [FR-R03G0802-012, contract]

## Requirement Clarity

- [x] CHK008 Is the cost minimised defined as a number (sum of ring distances) rather than "shortest"?
  [Clarification 3]
- [x] CHK009 Is the tie-break total (cost, changed variables, lexicographic values)? [Clarification 3,
  FR-R03G0802-003]
- [x] CHK010 Is the witness move order defined so that the bytes of a witness are unique, including half-ring ties?
  [Clarification 4, Edge Cases]
- [x] CHK011 Is the contrast defined by a fixed move order and an exact judgement? [Clarification 6, FR-R03G0802-008]
- [x] CHK012 Are the error kinds, their order and reason code specified? [FR-R03G0802-011, clarify session 2]

## Requirement Consistency

- [x] CHK013 Do the default budget (4,000,000) and the stated full-tree bound (below 2,000,001 nodes) agree across spec
  and plan? [Edge Cases, plan §Technical Context]
- [x] CHK014 Is the judgement used by the search, the checker and the brute force the same physical one, with the
  impossibility flag excluded everywhere? [Clarification 2, FR-R03G0802-009]
- [x] CHK015 Do the counterexample witnesses agree with the clarified move order (harmonics first)? [Counterexamples,
  User Story 1]
- [x] CHK016 Does "turn count" equal `dialSteps` in every place it is used? [Clarification 3, clarify session 2 Q2]

## Acceptance Criteria Quality

- [x] CHK017 Is every success criterion countable (levels, platforms, tampered certificates, refusals)? [SC-001 … 008]
- [x] CHK018 Is the size of a "small fixed level" bounded? [SC-R03G0802-001; corrected: "each at most 4,096 settings"
  added]
- [x] CHK019 Is a `noContrast` case required by a criterion and not only by a clarification? [SC-R03G0802-005;
  corrected: the level with an adjustable chamber outside every cone added]
- [x] CHK020 Is the replay criterion tied to a pinned value on 3 named platforms? [SC-R03G0802-006]

## Scenario and Edge Case Coverage

- [x] CHK021 Are a solved start (`trivial`), a level failing at the root, and a witness longer than the move budget
  covered? [Edge Cases]
- [x] CHK022 Is a solved result on a `certifiedImpossible` level covered, with its consequence? [Edge Cases, P12]
- [x] CHK023 Are budget values 0, 100,000,001 and a too-small positive budget covered? [SC-R03G0802-003]
- [x] CHK024 Are three real counterexamples given from committed fixtures, each with exact expected output?
  [§Counterexamples]

## Non-Functional Requirements

- [x] CHK025 Determinism: are clocks, random sources and float truth excluded? [plan §Technical Context, FR-012 of
  R03-G08-01]
- [x] CHK026 Memory and performance: are the certificate limit and per-class host time stated as measurable bounds?
  [§Limits, plan]
- [x] CHK027 UX, accessibility and GLSL3 portability: is their absence stated with the gates that own them?
  [§Replay, invalid actions, UI and limits]
- [x] CHK028 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (pure
  integer logic, original code, premium entitlement unchanged, no data, no SDK)? [plan §Constitution Check]

## Dependencies and Assumptions

- [x] CHK029 Are all reused shared pieces named with their originating gates? [§Canonical overrides]
- [x] CHK030 Is the reachability assumption behind "fewest moves" stated and given a test? [§Assumptions, SC-007]
- [x] CHK031 Are the duplicate-rejection conditions specific and checked against the committed tree?
  [§Rejection as a duplicate]

## Notes

- `/speckit-implement` reads this checklist's state and does not modify its markers.
