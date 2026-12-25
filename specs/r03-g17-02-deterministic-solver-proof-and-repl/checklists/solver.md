# Requirements Quality Checklist: R03-G17-02 — Photon Orchard solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G17-02: completeness, clarity and consistency; determinism,
boundedness and the soundness of prefix pruning on decided beams; witness legality and minimality over direction rings
of 6; solution counting; proof independence; reuse of the shared pieces (`CheapestDialSearch` used as committed); UX,
accessibility and GLSL portability (out of scope); memory, performance, licensing, originality, paid content, privacy
and no advertising; testing and evidence.

**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named. A checked box is never evidence of a property: each property is proven by an exact command exit in
quickstart.md and its run-check record. Evidence types: command exit; independent replay proof (brute force,
breadth-first counts, witness and certificate checkers, the independent model's predictions); source hash (the
R03-G17-01 pins); simulator xcresult. No render screenshots or signed device samples belong to this feature; they come
with R03-G17-04/05 and the device campaign after ImplementationLock-100.

## Requirement Completeness

- [x] CHK001 Are the search entries (one direction per turnable prism, ascending prism order), their domain (6), their
  kind (ring) and the start index mapping (the direction itself) named exactly? [Spec §Clarifications "search
  entries", clarify Q2, FR-R03G1702-001]
- [x] CHK002 Is the constraint numbering (0 lost beam, 1 wrong hue, 2 dark fruit) and the decided-beam rule for
  prefixes stated, with the root judged too? [§Clarifications "constraints", clarify Q2, FR-R03G1702-002]
- [x] CHK003 Is every result kind defined, including `undecided` past the budget? [FR-R03G1702-005, -006]
- [x] CHK004 Is the content of a witness fully listed (target, turns, changed entries, solution count, work, contrast,
  certificate, flag contradiction)? [FR-R03G1702-006, data-model]
- [x] CHK005 Is the board rule for accepted starts written out (one direction 0 … 5 per prism, pins at their level
  directions)? [§Clarifications "start settings", clarify Q4, FR-R03G1702-007]
- [x] CHK006 Are the replay digest's inputs and the pinned 21-action list specified, with each refusal kind it
  exercises? [FR-R03G1702-010, clarify Q5, §Model predictions, plan §Compile and test plan]
- [x] CHK007 Are the R03-F07 parts of a witness named? [FR-R03G1702-012, clarify Q5]
- [x] CHK008 Is the use of the shared `CheapestDialSearch.run` (size 6, wraps true, nil → undecided) specified, with
  no shared change? [Clarify Q1/Q2, plan §Fail-closed paths]

## Requirement Clarity

- [x] CHK009 Is the cost minimised defined as a number (min(d, 6 − d) per prism) rather than "shortest"?
  [§Clarifications "cost"]
- [x] CHK010 Is the tie-break total (move count, changed entries, odometer order), with a model level pinning it?
  [§Clarifications "cost", Edge Cases, `r03-g17-cx-still` (directions +y and −z both 2 turns; +y kept)]
- [x] CHK011 Is the witness turn order defined so that the bytes of a witness are unique, including the half-ring tie
  at distance 3 (+1) and the control numbering (the prism index)? [§Clarifications "turn order", Edge Cases,
  `r03-g17-cx-stop`]
- [x] CHK012 Is the contrast defined by a fixed move order (+1 before −1 per prism in prism order) and an exact
  judgement, with "no contrast" given one meaning (nil)? [§Clarifications "rejection case", clarify Q5,
  FR-R03G1702-008]
- [x] CHK013 Are the error kinds, their order (budget first, then board) and reason code `r3-g17.solver` specified?
  [FR-R03G1702-011, clarify Q4]
- [x] CHK014 Is the meaning of the solution count unambiguous when a prism off every beam lets several directions
  solve (settings), and is what the player sees as unique assigned to a named later gate? [research S9,
  §Assumptions]

## Requirement Consistency

- [x] CHK015 Do the default budget (4,000,000) and the full-tree bound (1,555 nodes for 4 turnable prisms) agree
  across spec and plan? [Edge Cases, plan §Technical Context]
- [x] CHK016 Is the judgement used by the search, the checker and the brute force the same physical one, with the
  impossibility flag excluded everywhere? [§Clarifications "constraints", FR-R03G1702-009, clarify Q3]
- [x] CHK017 Do the predicted witnesses (fx-small = `fxWitness`, cx-loop, cx-flag, cx-spare, cx-still, line) agree
  with the clarified turn order? [§Model predictions, §Counterexamples]
- [x] CHK018 Is the start-solved case consistent everywhere with R03-G17-01's load refusal (`trivial` only from
  another start)? [Edge Cases, data-model]
- [x] CHK019 Is the certificate limit (2,048) consistent with the largest certificate (at most 1,296 entries) in spec,
  plan and data model? [§Clarifications "proof", plan §Technical Context, data-model]

## Acceptance Criteria Quality

- [x] CHK020 Is every success criterion countable (levels, platforms, tampered certificates, refusals)?
  [SC-R03G1702-001 … 008]
- [x] CHK021 Is the size of a "small level" bounded, and are at least 20 named? [SC-R03G1702-001: at most 1,296
  settings; research S7's 20 seeded `r03-g17-sf-*` levels]
- [x] CHK022 Is a no-contrast case required by a criterion? [SC-R03G1702-005: `r03-g17-cx-still` from its solving
  start +x]
- [x] CHK023 Is the replay criterion tied to a pinned value on 3 named platforms with a one-action change test?
  [SC-R03G1702-006]
- [x] CHK024 Do the model predictions give verdict, turns, solutions, work and certificate size for each of the 10
  fixed levels? [§Model predictions table]

## Scenario and Edge Case Coverage

- [x] CHK025 Are a solving start (`trivial`), a dead end at the root, a witness longer than the level budget and a
  four-prism level covered by named levels? [Edge Cases: `r03-g17-tall`, `-slab`, `-duo`, `-cube` end at the root;
  `r03-g17-cube` and research S7's `r03-g17-sf-07` have 4 turnable prisms. Corrected 2026-12-25: no fixed level has a
  witness past its budget, so the spec now names `r03-g17-cx-tight` (cx-stop's data, budget 2)]
- [x] CHK026 Is a solved result on a `certifiedImpossible` level covered, with its consequence (`contradictsFlag`)?
  [Edge Cases, Counterexample 2]
- [x] CHK027 Are budget values 0, 100,000,001 and a too-small positive budget covered? [SC-R03G1702-003]
- [x] CHK028 Are direction wrap-around through 0 and the half-ring tie covered? [Edge Cases, `r03-g17-line`,
  `r03-g17-cx-stop`]
- [x] CHK029 Are three real counterexamples given, each with exact expected output (pruning on undecided beams, a
  dishonest flag, a contrast skipping a still-solving move)? [§Counterexamples]

## Non-Functional Requirements

- [x] CHK030 Determinism: are clocks, random sources and float truth excluded? [plan §Technical Context, §Fail-closed
  paths]
- [x] CHK031 Memory and performance: are the certificate limit, its worst-case memory (about 114 KB, by arithmetic)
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
  SC-R03G1702-007]
- [x] CHK036 Are the duplicate-rejection conditions specific and checked against the committed tree? [§Rejection as a
  duplicate]
- [x] CHK037 Is the source of the predictions (an independent model, kept outside the repository's code) and its
  agreement with the R03-G17-01 pins stated? [§Model predictions, research S7]

## Notes

- One correction to spec.md was made (CHK025): the over-budget witness case now names `r03-g17-cx-tight`.
- `/speckit-implement` reads this checklist's state and does not modify its markers.
