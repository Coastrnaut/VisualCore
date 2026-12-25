# Requirements Quality Checklist: R03-G10-02 — Standing Wave Garden solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G10-02: completeness, clarity and consistency; determinism,
boundedness and the exactness of the prefix judgement; witness legality and minimality (modes wrap, walls stop);
proof independence; reuse of the shared pieces and the two `wraps:` overloads; UX, accessibility and GLSL portability
(out of scope); memory, performance, licensing, originality, paid content, privacy and no advertising; testing and
evidence.

**Created**: 2026-12-24
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-24
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named. A checked box is never evidence of a property: each property is proven by an exact command exit in
quickstart.md and its run-check record. Evidence types: command exit; independent replay proof (brute force, witness
and certificate checkers); source hash (the R03-G10-01 pins); simulator xcresult. No render screenshots or signed
device samples belong to this feature; they come with R03-G10-04/05 and the device campaign after
ImplementationLock-100.

## Requirement Completeness

- [x] CHK001 Are the search variables, their order and their value lists named exactly (bed modes and wall positions
  in garden order)? [Spec §Clarifications 1, FR-R03G1002-001]
- [x] CHK002 Is the constraint numbering (seeds, then thorns) and the dead-end rule (a seed judged only once its
  place and mode are decided) stated? [Clarification 2, FR-R03G1002-002]
- [x] CHK003 Is every result kind defined, including `undecided` past the budget? [FR-R03G1002-005, -006]
- [x] CHK004 Is the content of a witness fully listed (target, moves, changed variables, count, work, contrast,
  certificate, flag contradiction)? [FR-R03G1002-006, clarification 9]
- [x] CHK005 Is the board rule for accepted starts written out (one position per wall, one mode per bed, each in its
  list, fixed dials at their value)? [Clarification 8, FR-R03G1002-007]
- [x] CHK006 Are the replay digest's inputs (state before the first action and after each, refused actions included)
  and the content of the pinned 20-action list specified? [FR-R03G1002-010, clarify Q5]
- [x] CHK007 Are the R03-F07 parts of a witness named? [FR-R03G1002-012, clarify Q5]
- [x] CHK008 Are the `wraps:` overloads' inputs, outputs and nil cases specified, and is their equality with the ring
  forms required? [Clarify Q1, SC-R03G1002-009]

## Requirement Clarity

- [x] CHK009 Is the cost minimised defined as a number (ring distance per mode plus index difference per wall)
  rather than "shortest"? [Clarification 3]
- [x] CHK010 Is the tie-break total (step count, changed variables, lexicographic values)? [Clarification 3,
  FR-R03G1002-003]
- [x] CHK011 Is the witness move order defined so that the bytes of a witness are unique, including half-ring mode
  ties and the sign of wall steps? [Clarification 4, Edge Cases]
- [x] CHK012 Is the contrast defined by a fixed move order and an exact judgement, with a wall step past an end
  skipped and "no contrast" given one meaning (nil)? [Clarification 6, clarify Q4, FR-R03G1002-008]
- [x] CHK013 Are the error kinds, their order and reason code specified? [FR-R03G1002-011, clarify Q3]

## Requirement Consistency

- [x] CHK014 Do the default budget (4,000,000) and the stated full-tree bound (below 2,000,001 nodes) agree across spec
  and plan? [Edge Cases, plan §Technical Context]
- [x] CHK015 Is the judgement used by the search, the checker and the brute force the same physical one, with the
  impossibility flag excluded everywhere? [Clarification 2, FR-R03G1002-009]
- [x] CHK016 Do the predicted witnesses (fx-small, tuned, counterexample 2) agree with the clarified move order
  (variables order; modes by ring plan, walls along the line)? [SC-R03G1002-001, Counterexamples, User Story 1]
- [x] CHK017 Does "step count" equal `dialSteps` in every place it is used, with walls never wrapping? [Clarification
  3, research W4]
- [x] CHK018 Does the board rule agree with where `dialSteps` is defined, so there is one rule and not two?
  [Clarification 8, research W10]

## Acceptance Criteria Quality

- [x] CHK019 Is every success criterion countable (levels, platforms, tampered certificates, refusals)?
  [SC-R03G1002-001 … 009]
- [x] CHK020 Is the size of a "small fixed level" bounded? [SC-R03G1002-001: at most 4,096 settings]
- [x] CHK021 Is a no-contrast case required by a criterion and not only by a clarification? [SC-R03G1002-005:
  `swg-still`]
- [x] CHK022 Is the replay criterion tied to a pinned value on 3 named platforms? [SC-R03G1002-006]
- [x] CHK023 Do the model predictions give a verdict, step count and solution count for each of the 10 fixed levels?
  [SC-R03G1002-001 table]

## Scenario and Edge Case Coverage

- [x] CHK024 Are a solved start (`trivial`), a level failing at the root, a level with no adjustable dial and a
  witness longer than the move budget covered? [Edge Cases; corrected: the root-failure case added]
- [x] CHK025 Is a solved result on a `certifiedImpossible` level covered, with its consequence? [Edge Cases, W12]
- [x] CHK026 Are budget values 0, 100,000,001 and a too-small positive budget covered? [SC-R03G1002-003]
- [x] CHK027 Are a wall at an end of its list, a seed changing bed and a seed on a wall covered? [Edge Cases]
- [x] CHK028 Are three real counterexamples given from committed fixtures, each with exact expected output, the wall
  stop among them? [§Counterexamples]

## Non-Functional Requirements

- [x] CHK029 Determinism: are clocks, random sources and float truth excluded? [plan §Technical Context]
- [x] CHK030 Memory and performance: are the certificate limit and per-class host time stated as measurable bounds?
  [§Limits, plan §Technical Context]
- [x] CHK031 UX, accessibility and GLSL3 portability: is their absence stated with the gates that own them?
  [§Replay, invalid actions, UI and limits]
- [x] CHK032 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (pure
  integer logic, original code, premium entitlement unchanged, no data, no SDK)? [plan §Constitution Check]

## Dependencies and Assumptions

- [x] CHK033 Are all reused shared pieces named with their originating gates? [§Canonical overrides]
- [x] CHK034 Is the reachability assumption behind "fewest moves" stated and given a test? [§Assumptions, SC-007]
- [x] CHK035 Are the duplicate-rejection conditions specific and checked against the committed tree, the `wraps:`
  overloads included? [§Rejection as a duplicate]

## Notes

- Correction made in spec.md before ticking: CHK024 (the root-failure edge case).
- `/speckit-implement` reads this checklist's state and does not modify its markers.
