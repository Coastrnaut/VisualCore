# Requirements Quality Checklist: R03-G14-02 — Surface Sonata solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G14-02: completeness, clarity and consistency; determinism,
boundedness and the exactness of the full-vector judgement; witness legality and minimality over frequency lines and
phase rings; proof independence; reuse of the shared pieces (`CheapestDialSearch` used as committed); UX,
accessibility and GLSL portability (out of scope); memory, performance, licensing, originality, paid content, privacy
and no advertising; testing and evidence.

**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named. A checked box is never evidence of a property: each property is proven by an exact command exit in
quickstart.md and its run-check record. Evidence types: command exit; independent replay proof (brute force,
breadth-first counts, witness and certificate checkers, the independent model's predictions); source hash (the
R03-G14-01 pins); simulator xcresult. No render screenshots or signed device samples belong to this feature; they come
with R03-G14-04/05 and the device campaign after ImplementationLock-100.

## Requirement Completeness

- [x] CHK001 Are the search entries (frequency then phase per turnable patch, ascending), their domains (4 and 12),
  their kind (line, ring) and the start index mapping (f − 1, phase) named exactly? [Spec §Clarifications 1, clarify
  Q2, FR-R03G1402-001]
- [x] CHK002 Is the constraint numbering (0 teeter, 1 outside, 2 collision) and the full-vector rule (no shorter
  prefix decided) stated, with the conversion to the membrane's 48-value form? [Clarification 2, clarify Q2,
  FR-R03G1402-002]
- [x] CHK003 Is every result kind defined, including `undecided` past the budget? [FR-R03G1402-005, -006]
- [x] CHK004 Is the content of a witness fully listed (target, turns, changed entries, solution count, work, contrast,
  certificate, flag contradiction)? [FR-R03G1402-006, data-model]
- [x] CHK005 Is the board rule for accepted starts written out (one frequency 1 … 4 and phase 0 … 11 per patch, pins
  at their level values)? [Clarify Q4, FR-R03G1402-007]
- [x] CHK006 Are the replay digest's inputs and the pinned 20-action list specified, with each refusal kind it
  exercises? [FR-R03G1402-010, clarify Q6, §Model predictions, plan §Compile and test plan]
- [x] CHK007 Are the R03-F07 parts of a witness named? [FR-R03G1402-012, clarify Q6]
- [x] CHK008 Is the use of the shared `CheapestDialSearch.run` (sizes 4, 12, wraps false, true, nil → undecided)
  specified, with no shared change? [Clarify Q1/Q2, SC-R03G1402-008, plan §Fail-closed paths]

## Requirement Clarity

- [x] CHK009 Is the cost minimised defined as a number (|Δf| per frequency, min(d, 12 − d) per phase) rather than
  "shortest"? [Clarification 3]
- [x] CHK010 Is the tie-break total (move count, changed entries, odometer order)? [Clarification 3, Edge Cases]
- [x] CHK011 Is the witness turn order defined so that the bytes of a witness are unique, including the half-ring tie
  at distance 6 (+1) and the control numbering 2k / 2k + 1? [Clarification 4, Edge Cases]
- [x] CHK012 Is the contrast defined by a fixed move order (f +1, f −1, p +1, p −1, stops left out) and an exact
  judgement, with "no contrast" given one meaning (nil)? [Clarification 6, clarify Q5, FR-R03G1402-008]
- [x] CHK013 Are the error kinds, their order (budget first, then board) and reason code `r3-g14.solver` specified?
  [FR-R03G1402-011, clarify Q4]

## Requirement Consistency

- [x] CHK014 Do the default budget (4,000,000) and the full-tree bound (122,357 nodes for 3 turnable patches) agree
  across spec and plan? [Edge Cases, plan §Technical Context]
- [x] CHK015 Is the judgement used by the search, the checker and the brute force the same physical one, with the
  impossibility flag excluded everywhere? [Clarification 2, FR-R03G1402-009, clarify Q3]
- [x] CHK016 Do the predicted witnesses (fx-small = `fxWitness`, cx-line, cx-flag, cx-stop, cx-still) agree with the
  clarified turn order? [§Model predictions, §Counterexamples, clarify Q5]
- [x] CHK017 Is the start-solved case consistent everywhere with R03-G14-01's load refusal (`trivial` only from
  another start)? [Edge Cases, data-model]
- [x] CHK018 Is the certificate limit (131,072) consistent with the largest certificate (110,592) in spec, plan and
  data model? [Clarification 5, plan §Technical Context, data-model]

## Acceptance Criteria Quality

- [x] CHK019 Is every success criterion countable (levels, platforms, tampered certificates, refusals)?
  [SC-R03G1402-001 … 008]
- [x] CHK020 Is the size of a "small fixed level" bounded, and are at least 20 named? [SC-R03G1402-001: at most 2,304
  settings; research S7's 20 seeded `r03-g14-sf-*` levels]
- [x] CHK021 Is a no-contrast case required by a criterion? [SC-R03G1402-005; corrected at clarify:
  `r03-g14-cx-still` from its solving start added to the criterion]
- [x] CHK022 Is the replay criterion tied to a pinned value on 3 named platforms with a one-action change test?
  [SC-R03G1402-006]
- [x] CHK023 Do the model predictions give verdict, turns, solutions, work and certificate size for each of the 10
  fixed levels? [§Model predictions table]

## Scenario and Edge Case Coverage

- [x] CHK024 Are a solving start (`trivial`), a frequency stop, a witness longer than the level budget and a
  three-patch level covered? [Edge Cases, Counterexample 1, research S7 `sf-11` and `sf-20`, `r03-g14-trio`]
- [x] CHK025 Is a solved result on a `certifiedImpossible` level covered, with its consequence (`contradictsFlag`)?
  [Edge Cases, Counterexample 2]
- [x] CHK026 Are budget values 0, 100,000,001 and a too-small positive budget covered? [SC-R03G1402-003]
- [x] CHK027 Are phase wrap-around through 0 and the half-ring tie covered? [Edge Cases]
- [x] CHK028 Are three real counterexamples given, each with exact expected output (line, dishonest flag, contrast
  skipping a stop and a still-solving move)? [§Counterexamples]

## Non-Functional Requirements

- [x] CHK029 Determinism: are clocks, random sources and float truth excluded? [plan §Technical Context, §Fail-closed
  paths]
- [x] CHK030 Memory and performance: are the certificate limit, its worst-case memory (about 13 MB, by arithmetic) and
  per-class host time stated as measurable bounds? [§Replay, invalid actions, UI and limits; plan §Technical Context]
- [x] CHK031 UX, accessibility and GLSL3 portability: is their absence stated with the gates that own them? [§Replay,
  invalid actions, UI and limits]
- [x] CHK032 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (pure
  integer logic, original code, premium entitlement unchanged, no data, no SDK)? [plan §Constitution Check]

## Dependencies and Assumptions

- [x] CHK033 Are all reused shared pieces named with their originating gates? [§Assumptions, Traceability, research
  §0]
- [x] CHK034 Is the reachability assumption behind "fewest moves" stated and given a test? [§Assumptions,
  SC-R03G1402-007]
- [x] CHK035 Are the duplicate-rejection conditions specific and checked against the committed tree? [§Rejection as a
  duplicate]
- [x] CHK036 Is the source of the predictions (an independent model, kept outside the repository's code) and its
  agreement with the 92 R03-G14-01 pins stated? [§Model predictions, research S7]

## Notes

- Corrections made in spec.md before ticking: CHK021 (SC-005 requires the nil contrast of `r03-g14-cx-still`, added at
  clarify).
- `/speckit-implement` reads this checklist's state and does not modify its markers.
