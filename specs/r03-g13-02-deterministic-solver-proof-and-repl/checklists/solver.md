# Requirements Quality Checklist: R03-G13-02 — Spectrum Garden solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G13-02: completeness, clarity and consistency; determinism,
boundedness and the soundness of the prefix judgement; witness legality and minimality on the 12-hue ring; proof
independence; reuse of the shared pieces (`CheapestDialSearch` used as committed); UX, accessibility and GLSL
portability (out of scope); memory, performance, licensing, originality, paid content, privacy and no advertising;
testing and evidence.

**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named. A checked box is never evidence of a property: each property is proven by an exact command exit in
quickstart.md and its run-check record. Evidence types: command exit; independent replay proof (brute force, witness
and certificate checkers, the independent model's predictions); source hash (the R03-G13-01 pins); simulator xcresult.
No render screenshots or signed device samples belong to this feature; they come with R03-G13-04/05 and the device
campaign after ImplementationLock-100.

## Requirement Completeness

- [x] CHK001 Are the search variables (turnable lamps, row-major), their domain (12 hues, index = hue) and the start
  index mapping named exactly? [Spec §Clarifications 1, clarify Q2, FR-R03G1302-001]
- [x] CHK002 Is the constraint numbering (0 a decided marked flower that stays closed, 1 a decided unmarked flower that
  blooms) and the prefix rule (only flowers whose lamps are all decided) stated? [Clarification 2, FR-R03G1302-002]
- [x] CHK003 Is every result kind defined, including `undecided` past the budget? [FR-R03G1302-005, -006]
- [x] CHK004 Is the content of a witness fully listed (target, turns, changed variables, solution count, work,
  contrast, certificate, flag contradiction)? [FR-R03G1302-006, data-model]
- [x] CHK005 Is the board rule for accepted starts written out (one hue per lamp, each 0 … 11, pins at their level
  hue)? [Clarify Q4, FR-R03G1302-007]
- [x] CHK006 Are the replay digest's inputs and the pinned 20-action list specified, with each refusal kind it
  exercises? [FR-R03G1302-010, clarify Q6, plan §Compile and test plan]
- [x] CHK007 Are the R03-F07 parts of a witness named? [FR-R03G1302-012, clarify Q6]
- [x] CHK008 Is the use of the shared `CheapestDialSearch.run` (sizes 12, wraps true, nil → undecided) specified, with
  no shared change? [Clarify Q1/Q2, SC-R03G1302-008, plan §Fail-closed paths]

## Requirement Clarity

- [x] CHK009 Is the cost minimised defined as a number (ring distance per lamp, min(d, 12 − d)) rather than
  "shortest"? [Clarification 3]
- [x] CHK010 Is the tie-break total (turn count, changed variables, odometer order)? [Clarification 3, Edge Cases]
- [x] CHK011 Is the witness turn order defined so that the bytes of a witness are unique, including the half-ring
  tie at distance 6 (+1)? [Clarification 4, Edge Cases]
- [x] CHK012 Is the contrast defined by a fixed move order and an exact judgement, with "no contrast" given one
  meaning (nil)? [Clarify Q5, FR-R03G1302-008]
- [x] CHK013 Are the error kinds, their order (budget first, then board) and reason code `r3-g13.solver` specified?
  [FR-R03G1302-011, clarify Q4]

## Requirement Consistency

- [x] CHK014 Do the default budget (4,000,000) and the full-tree bound (271,453 nodes for 5 variables) agree across
  spec and plan? [Edge Cases, plan §Technical Context]
- [x] CHK015 Is the judgement used by the search, the checker and the brute force the same physical one, with the
  impossibility flag excluded everywhere? [Clarification 2, FR-R03G1302-009, clarify Q3]
- [x] CHK016 Do the predicted witnesses (fx-small, cx-turn-down, cx-together, cx-still) agree with the clarified turn
  order and ring plans? [§Model predictions, §Counterexamples, clarify Q5]
- [x] CHK017 Is the start-solved case consistent everywhere with R03-G13-01's load refusal (`trivial` only from
  another start)? [Edge Cases, data-model; corrected at clarify: the specify text had said the loader accepts it]
- [x] CHK018 Is the "no turnable lamp" case consistent with the load refusal (`arrangements`)? [Edge Cases; corrected
  at specify]

## Acceptance Criteria Quality

- [x] CHK019 Is every success criterion countable (levels, platforms, tampered certificates, refusals)?
  [SC-R03G1302-001 … 008]
- [x] CHK020 Is the size of a "small fixed level" bounded, and are at least 20 named? [SC-R03G1302-001: at most 1,728
  settings; the model's 20 `sf-*` fixtures]
- [x] CHK021 Is a no-contrast case required by a criterion? [SC-R03G1302-005; corrected: `r03-g13-cx-still` from its
  solving start added to the criterion]
- [x] CHK022 Is the replay criterion tied to a pinned value on 3 named platforms with a one-action change test?
  [SC-R03G1302-006]
- [x] CHK023 Do the model predictions give verdict, turns, solutions, work and certificate size for each of the 10
  fixed levels? [§Model predictions table]

## Scenario and Edge Case Coverage

- [x] CHK024 Are a solving start (`trivial`), a root refutation, a flower lit only by pinned lamps and a witness
  longer than the level budget covered? [Edge Cases, Counterexample 3]
- [x] CHK025 Is a solved result on a `certifiedImpossible` level covered, with its consequence (`contradictsFlag`)?
  [Edge Cases]
- [x] CHK026 Are budget values 0, 100,000,001 and a too-small positive budget covered? [SC-R03G1302-003]
- [x] CHK027 Are wrap-around through hue 0 and the half-ring tie covered? [Edge Cases, Counterexample 1]
- [x] CHK028 Are three real counterexamples given, each with exact expected output (ring, stray flowers, root
  refutation)? [§Counterexamples]

## Non-Functional Requirements

- [x] CHK029 Determinism: are clocks, random sources and float truth excluded? [plan §Technical Context]
- [x] CHK030 Memory and performance: are the certificate limit and per-class host time stated as measurable bounds?
  [§Replay, invalid actions, UI and limits; plan §Technical Context]
- [x] CHK031 UX, accessibility and GLSL3 portability: is their absence stated with the gates that own them? [§Replay,
  invalid actions, UI and limits]
- [x] CHK032 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (pure
  integer logic, original code, premium entitlement unchanged, no data, no SDK)? [plan §Constitution Check]

## Dependencies and Assumptions

- [x] CHK033 Are all reused shared pieces named with their originating gates? [§Assumptions, Traceability, research
  §0]
- [x] CHK034 Is the reachability assumption behind "fewest turns" stated and given a test? [§Assumptions,
  SC-R03G1302-007]
- [x] CHK035 Are the duplicate-rejection conditions specific and checked against the committed tree? [§Rejection as a
  duplicate]
- [x] CHK036 Is the source of the predictions (an independent model, kept outside the repository's code) and its
  agreement with the 192 R03-G13-01 pins stated? [research S7]

## Notes

- Corrections made in spec.md before ticking: CHK021 (SC-005 now requires the nil contrast of `r03-g13-cx-still`);
  CHK017 and CHK018 were corrected at clarify and specify.
- `/speckit-implement` reads this checklist's state and does not modify its markers.
