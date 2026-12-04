# Requirements Quality Checklist: R03-G03-02 — Prism Symphony solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G03-02. Areas: completeness, clarity, determinism, boundedness,
exactness of constraint checking, proof independence, the shared pieces, UX and accessibility (none in scope), GLSL
portability (none in scope), memory, performance, licensing, originality, paid content, privacy, no-ads, and testing
and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification or plan was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness

- [x] CHK001 Are all four result kinds defined, each with what it carries? [Spec §FR-R03G0302-006; contract]
- [x] CHK002 Are the witness fields and their invariants complete (turn count equal to the distance, turns reaching the
  target, the target solving, uniqueness equal to a count of 1, the contrast not solving)? [Spec §Input schema;
  data-model]
- [x] CHK003 Is it stated what happens when the target needs more sets than the level's move budget? [Spec §Edge
  Cases; FR-R03G0302-009; research D9]
- [x] CHK004 Is the behaviour on a `certifiedImpossible` level stated? [Spec §Edge Cases]
- [x] CHK005 Are the shared certificate's entries, order and checks fully specified, including every refusal reason?
  [Spec clarification 8; FR-R03G0302-007; corrected 2026-12-03: `incomplete` and `vc.search.*` added to the spec to
  match the contract]
- [x] CHK006 Is the behaviour past the certificate limit stated (verdict and counts kept, certificate nil)? [Spec
  clarification 4; FR-R03G0302-006]
- [x] CHK007 Does every success criterion carry a count? [Spec §SC-R03G0302-001…008]

## Clarity

- [x] CHK008 Is "minimal witness" defined by one metric with a full tie-break? [Spec clarification 1; FR-003]
- [x] CHK009 Is "constraint propagation" defined precisely enough to judge exactness (dependency set, decision
  depth)? [Spec clarification 2; research D2]
- [x] CHK010 Is the unit of work defined so the budget is countable? [Spec clarification 6; FR-005]
- [x] CHK011 Is the turn direction on a tie (half the list) stated? [Spec §Edge Cases]
- [x] CHK012 Are the replay digest's exact bytes stated, including line endings? [Spec clarification 9; FR-010]

## Consistency

- [x] CHK013 Do the spec, contract and data model agree on names, results and the reason codes `r3-g03.solver`,
  `vc.search.*` and `vc.refutation.*`? [Contract; data-model; corrected per CHK005]
- [x] CHK014 Is the witness checker's play cost consistent with the move budget rule of R03-G03-01 (each turn and set
  costs 1)? [Spec FR-009; research D9; corrected at plan 2026-12-03: the checker plays sets, the turns go through the
  puzzle contract]
- [x] CHK015 Is the constraint order of the certificate consistent with R03-G03-01's conflict order? [Spec
  clarification 7]

## Determinism, boundedness and soundness

- [x] CHK016 Is every result a pure function of level, start and budget (no clock, no random source)? [Spec §Replay
  strategy; plan constraints]
- [x] CHK017 Is it excluded that a budget cut yields a verdict? [Spec FR-005; counterexample 3]
- [x] CHK018 Is the soundness property stated as a testable equality (propagating = plain enumeration)? [Spec
  SC-002; counterexample 2]
- [x] CHK019 Are integer limits addressed (saturating counts, no product of domain sizes formed)? [Spec §Edge Cases;
  plan §Fail-closed; research D4]

## Proof independence

- [x] CHK020 Does the certificate checker avoid the solver's code paths (own dependency computation, public judge)?
  [Research D5]
- [x] CHK021 Are tampered certificates required to be refused, each kind named? [Spec US3; SC-004]

## Scope exclusions and product rules

- [x] CHK022 Are UI, GLSL and device work explicitly out of scope with the features that own them? [Spec §Replay,
  invalid actions, UI and limits]
- [x] CHK023 Are memory and time bounds stated without asserting wall-clock on CI? [Plan §Technical Context; spec
  §Limits]
- [x] CHK024 Are originality, licensing, premium tier, privacy and no-ads unaffected and stated? [Plan §Constitution
  Check]
- [x] CHK025 Is the duplicate-rejection condition checkable (named existing types and why they differ)? [Spec
  §Rejection as a duplicate]
- [x] CHK026 Is the adoption by Harmonic Helix and Ripple Clockwork bound by their unchanged pins? [Spec FR-010;
  SC-006]

## Notes

- `/speckit-implement` reads these markers and does not change them.
- 26 items; 2 corrections (CHK005, CHK013) made in the spec at this step, 1 (CHK014) already made at plan.
