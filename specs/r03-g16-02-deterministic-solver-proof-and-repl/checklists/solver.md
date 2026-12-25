# Requirements Quality Checklist: R03-G16-02 — Color Vaults solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G16-02: completeness, clarity and consistency; determinism,
boundedness and the soundness of prefix pruning on decided chambers; witness legality and minimality over shift rings;
solution counting; proof independence; reuse of the shared pieces (`CheapestDialSearch` used as committed); UX,
accessibility and GLSL portability (out of scope); memory, performance, licensing, originality, paid content, privacy
and no advertising; testing and evidence.

**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named. A checked box is never evidence of a property: each property is proven by an exact command exit in
quickstart.md and its run-check record. Evidence types: command exit; independent replay proof (brute force,
breadth-first counts, witness and certificate checkers, the independent model's predictions); source hash (the
R03-G16-01 pins); simulator xcresult. No render screenshots or signed device samples belong to this feature; they come
with R03-G16-04/05 and the device campaign after ImplementationLock-100.

## Requirement Completeness

- [x] CHK001 Are the search entries (one shift per turnable gate, ascending chamber order), their domain (12), their
  kind (ring) and the start index mapping (the shift itself) named exactly? [Spec §Clarifications "search entries",
  clarify Q2, FR-R03G1602-001]
- [x] CHK002 Is the constraint numbering (0 astray, 1 leak, 2 clash) and the decided-chamber rule for prefixes stated,
  with the root judged too? [§Clarifications "constraints", clarify Q2, FR-R03G1602-002]
- [x] CHK003 Is every result kind defined, including `undecided` past the budget? [FR-R03G1602-005, -006]
- [x] CHK004 Is the content of a witness fully listed (target, turns, changed entries, solution count, work, contrast,
  certificate, flag contradiction)? [FR-R03G1602-006, data-model]
- [x] CHK005 Is the board rule for accepted starts written out (one shift 0 … 11 per chamber, 0 for the outer vault,
  pins at their level shifts)? [§Clarifications "start settings", clarify Q4, FR-R03G1602-007]
- [x] CHK006 Are the replay digest's inputs and the pinned 21-action list specified, with each refusal kind it
  exercises? [FR-R03G1602-010, clarify Q5, §Model predictions, plan §Compile and test plan]
- [x] CHK007 Are the R03-F07 parts of a witness named? [FR-R03G1602-012, clarify Q5]
- [x] CHK008 Is the use of the shared `CheapestDialSearch.run` (size 12, wraps true, nil → undecided) specified, with
  no shared change? [Clarify Q1/Q2, plan §Fail-closed paths]

## Requirement Clarity

- [x] CHK009 Is the cost minimised defined as a number (min(d, 12 − d) per gate) rather than "shortest"?
  [§Clarifications "cost"]
- [x] CHK010 Is the tie-break total (move count, changed entries, odometer order), with a model level pinning it?
  [§Clarifications "cost", Edge Cases, `r03-g16-twin` (9 solutions)]
- [x] CHK011 Is the witness turn order defined so that the bytes of a witness are unique, including the half-ring tie
  at distance 6 (+1) and the control numbering (the gate's chamber index)? [§Clarifications "turn order", Edge Cases]
- [x] CHK012 Is the contrast defined by a fixed move order (+1 before −1 per gate in chamber order) and an exact
  judgement, with "no contrast" given one meaning (nil)? [§Clarifications "rejection case", clarify Q5,
  FR-R03G1602-008]
- [x] CHK013 Are the error kinds, their order (budget first, then board) and reason code `r3-g16.solver` specified?
  [FR-R03G1602-011, clarify Q4]
- [x] CHK014 Is the meaning of the solution count unambiguous when a dark or targetless chamber lets several shifts
  solve (settings), and is what the player sees as unique assigned to a named later gate? [research S9, §Assumptions]

## Requirement Consistency

- [x] CHK015 Do the default budget (4,000,000) and the full-tree bound (22,621 nodes for 4 turnable gates) agree
  across spec and plan? [Edge Cases, plan §Technical Context]
- [x] CHK016 Is the judgement used by the search, the checker and the brute force the same physical one, with the
  impossibility flag excluded everywhere? [§Clarifications "constraints", FR-R03G1602-009, clarify Q3]
- [x] CHK017 Do the predicted witnesses (fx-small = `fxWitness`, cx-nest, cx-flag, cx-still, duo) agree with the
  clarified turn order? [§Model predictions, §Counterexamples]
- [x] CHK018 Is the start-solved case consistent everywhere with R03-G16-01's load refusal (`trivial` only from
  another start)? [Edge Cases, data-model]
- [x] CHK019 Is the certificate limit (32,768) consistent with the largest certificate (at most 20,736 entries) in
  spec, plan and data model? [§Clarifications "proof", plan §Technical Context, data-model]

## Acceptance Criteria Quality

- [x] CHK020 Is every success criterion countable (levels, platforms, tampered certificates, refusals)?
  [SC-R03G1602-001 … 008]
- [x] CHK021 Is the size of a "small fixed level" bounded, and are at least 20 named? [SC-R03G1602-001: at most 1,728
  settings; research S7's 20 seeded `r03-g16-sf-*` levels]
- [x] CHK022 Is a no-contrast case required by a criterion? [SC-R03G1602-005: `r03-g16-cx-still` from its solving
  start shift 2]
- [x] CHK023 Is the replay criterion tied to a pinned value on 3 named platforms with a one-action change test?
  [SC-R03G1602-006]
- [x] CHK024 Do the model predictions give verdict, turns, solutions, work and certificate size for each of the 10
  fixed levels? [§Model predictions table]

## Scenario and Edge Case Coverage

- [x] CHK025 Are a solving start (`trivial`), a dead end at the root, a witness longer than the level budget and a
  four-gate level covered by named levels? [Edge Cases: `r03-g16-deep` (9 turns, budget 8), `r03-g16-quad`; research
  S7: `r03-g16-sf-04`, `-12` and `-20` end at the root (1 node, 1 entry)]
- [x] CHK026 Is a solved result on a `certifiedImpossible` level covered, with its consequence (`contradictsFlag`)?
  [Edge Cases, Counterexample 2]
- [x] CHK027 Are budget values 0, 100,000,001 and a too-small positive budget covered? [SC-R03G1602-003]
- [x] CHK028 Are shift wrap-around through 0 and the half-ring tie covered? [Edge Cases, `r03-g16-duo`]
- [x] CHK029 Are three real counterexamples given, each with exact expected output (pruning on undecided chambers, a
  dishonest flag, a contrast skipping a still-solving move)? [§Counterexamples]

## Non-Functional Requirements

- [x] CHK030 Determinism: are clocks, random sources and float truth excluded? [plan §Technical Context, §Fail-closed
  paths]
- [x] CHK031 Memory and performance: are the certificate limit, its worst-case memory (about 1.8 MB, by arithmetic)
  and per-class host time stated as measurable bounds? [§Replay, invalid actions, UI and limits; plan §Technical
  Context]
- [x] CHK032 UX, accessibility and GLSL3 portability: is their absence stated with the gates that own them? [§Replay,
  invalid actions, UI and limits]
- [x] CHK033 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (pure
  integer logic, original code, premium entitlement unchanged, no data, no SDK)? [plan §Constitution Check]

## Dependencies and Assumptions

- [x] CHK034 Are all reused shared pieces named with their originating gates? [§Assumptions, Traceability, research
  §0]
- [x] CHK035 Is the reachability assumption behind "fewest moves" stated and given a test? [§Assumptions,
  SC-R03G1602-007]
- [x] CHK036 Are the duplicate-rejection conditions specific and checked against the committed tree? [§Rejection as a
  duplicate]
- [x] CHK037 Is the source of the predictions (an independent model, kept outside the repository's code) and its
  agreement with the R03-G16-01 pins stated? [§Model predictions, research S7]

## Notes

- No correction to spec.md was needed; CHK025 cites the root dead ends of the seeded table in research S7.
- `/speckit-implement` reads this checklist's state and does not modify its markers.
