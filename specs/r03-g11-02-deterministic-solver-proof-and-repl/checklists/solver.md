# Requirements Quality Checklist: R03-G11-02 — Sinewave Sculptor solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G11-02: completeness, clarity and consistency; determinism,
boundedness and the soundness of the prefix judgement; witness legality and minimality (phases wrap, amplitudes stop);
proof independence; reuse of the shared pieces and the lifted `CheapestDialSearch` with its garden adoption; UX,
accessibility and GLSL portability (out of scope); memory, performance, licensing, originality, paid content, privacy
and no advertising; testing and evidence.

**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named. A checked box is never evidence of a property: each property is proven by an exact command exit in
quickstart.md and its run-check record. Evidence types: command exit; independent replay proof (brute force, witness
and certificate checkers, the scratchpad model's predictions); source hash (the R03-G11-01 pins and the garden's
digest); simulator xcresult. No render screenshots or signed device samples belong to this feature; they come with
R03-G11-04/05 and the device campaign after ImplementationLock-100.

## Requirement Completeness

- [x] CHK001 Are the search variables, their order and their value lists named exactly (amplitude before phase, in
  harmonic order)? [Spec §Clarifications 1, FR-R03G1102-001]
- [x] CHK002 Is the constraint numbering (0 the windows in order, 1 + v void v) and the partial-prefix rule (windows
  only, over reach boxes) stated? [Clarification 2, Edge Cases, FR-R03G1102-002]
- [x] CHK003 Is every result kind defined, including `undecided` past the budget? [FR-R03G1102-005, -006]
- [x] CHK004 Is the content of a witness fully listed (target, moves, changed variables, count, work, contrast,
  certificate, flag contradiction)? [FR-R03G1102-006, clarification 9]
- [x] CHK005 Is the board rule for accepted starts written out (one amplitude and one phase per harmonic, each in its
  list, fixed dials at their value)? [Clarification 8, FR-R03G1102-007]
- [x] CHK006 Are the replay digest's inputs and the content of the pinned 20-action list specified, with each refusal
  kind it exercises? [FR-R03G1102-010, clarify Q5, plan §Compile and test plan]
- [x] CHK007 Are the R03-F07 parts of a witness named? [FR-R03G1102-012, clarify Q5]
- [x] CHK008 Are the lifted `CheapestDialSearch` inputs, outputs and nil case specified, and is its equality with the
  hand composition required? [Clarify Q1, FR-R03G1102-013, SC-R03G1102-009]
- [x] CHK009 Is the garden adoption's proof named as concrete, unchanged values (162 tests, digest, probe lines)?
  [SC-R03G1102-009, Exit gates; corrected: the exit gate named the API baseline only "if a shared piece changes"]

## Requirement Clarity

- [x] CHK010 Is the cost minimised defined as a number (ring distance per phase plus index difference per amplitude)
  rather than "shortest"? [Clarification 3]
- [x] CHK011 Is the tie-break total (step count, changed variables, lexicographic values)? [Clarification 3,
  FR-R03G1102-003]
- [x] CHK012 Is the witness move order defined so that the bytes of a witness are unique, including half-ring phase
  ties and the sign of amplitude steps? [Clarification 4, Edge Cases]
- [x] CHK013 Is the contrast defined by a fixed move order and an exact judgement, with an amplitude step past an end
  skipped and "no contrast" given one meaning (nil)? [Clarification 6, clarify Q4, FR-R03G1102-008]
- [x] CHK014 Are the error kinds, their order and reason code specified? [FR-R03G1102-011, clarify Q3]

## Requirement Consistency

- [x] CHK015 Do the default budget (4,000,000) and the stated full-tree bound (below 2,000,001 nodes) agree across spec
  and plan? [Edge Cases, plan §Technical Context]
- [x] CHK016 Is the judgement used by the search, the checker and the brute force the same physical one, with the
  impossibility flag excluded everywhere? [Clarification 2, FR-R03G1102-009]
- [x] CHK017 Do the predicted witnesses (fx-small, cx-nowrap, cx-edge-cut) agree with the clarified move order
  (variables order; phases by ring plan, amplitudes along the line)? [§Model predictions, Counterexamples]
- [x] CHK018 Does "step count" equal `dialSteps` in every place it is used, with amplitudes never wrapping?
  [Clarification 3, research S4]
- [x] CHK019 Does the board rule agree with where `dialSteps` is defined, so there is one rule and not two?
  [Clarification 8, research S10]
- [x] CHK020 Is the "no new shared piece" statement replaced everywhere by the lift (reuse bullet, rejection, files,
  exit gates)? [Clarify Q1, §Rejection as a duplicate, §Proposed files, §Exit gates]

## Acceptance Criteria Quality

- [x] CHK021 Is every success criterion countable (levels, platforms, tampered certificates, refusals)?
  [SC-R03G1102-001 … 009]
- [x] CHK022 Is the size of a "small fixed level" bounded, and are at least 20 named? [SC-R03G1102-001: at most 4,096
  settings; the model's 19 `sf-*` fixtures plus the counterexample levels]
- [x] CHK023 Is a no-contrast case required by a criterion? [SC-R03G1102-005: a level without variables]
- [x] CHK024 Is the replay criterion tied to a pinned value on 3 named platforms? [SC-R03G1102-006]
- [x] CHK025 Do the model predictions give verdict, steps, solutions, work and certificate size for each of the 10
  fixed levels? [§Model predictions table]

## Scenario and Edge Case Coverage

- [x] CHK026 Are a solved start (`trivial`), a level failing at the root, a level with no adjustable dial and a
  witness longer than the move budget covered? [Edge Cases]
- [x] CHK027 Is a solved result on a `certifiedImpossible` level covered, with its consequence? [Edge Cases, S12]
- [x] CHK028 Are budget values 0, 100,000,001 and a too-small positive budget covered? [SC-R03G1102-003]
- [x] CHK029 Are an amplitude at an end of its list, a silent harmonic's phase and an edge cutting a void covered?
  [Edge Cases]
- [x] CHK030 Are three real counterexamples given, each with exact expected output, the amplitude stop and the edge
  cut among them? [§Counterexamples]
- [x] CHK031 Is the stale `ss-six` comment named as an edit with no assertion change? [§Model predictions, §Proposed
  files]

## Non-Functional Requirements

- [x] CHK032 Determinism: are clocks, random sources and float truth excluded? [plan §Technical Context]
- [x] CHK033 Memory and performance: are the certificate limit and per-class host time stated as measurable bounds?
  [§Replay, invalid actions, UI and limits; plan §Technical Context]
- [x] CHK034 UX, accessibility and GLSL3 portability: is their absence stated with the gates that own them? [§Replay,
  invalid actions, UI and limits]
- [x] CHK035 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (pure
  integer logic, original code, premium entitlement unchanged, no data, no SDK)? [plan §Constitution Check]

## Dependencies and Assumptions

- [x] CHK036 Are all reused shared pieces named with their originating gates? [§Assumptions, Traceability]
- [x] CHK037 Is the reachability assumption behind "fewest moves" stated and given a test? [§Assumptions,
  SC-R03G1102-007]
- [x] CHK038 Are the duplicate-rejection conditions specific and checked against the committed tree, the lifted step
  included? [§Rejection as a duplicate]
- [x] CHK039 Is the deferral of the six other adopters to X-R03-G11 stated so this feature's scope is bounded?
  [Clarify Q1]

## Notes

- Correction made in spec.md before ticking: CHK009 (the exit gate now names the lift's baseline lines and the garden's
  unchanged suite, digest and probe lines).
- `/speckit-implement` reads this checklist's state and does not modify its markers.
