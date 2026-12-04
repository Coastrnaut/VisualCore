# Requirements Quality Checklist: R03-G04-02 — Harmonic Archipelago solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G04-02. The areas covered are:

- completeness, clarity and consistency;
- determinism, boundedness and the exactness of the constraint checks;
- proof independence;
- the shared ring piece;
- UX, accessibility and GLSL portability, none of which is in scope;
- memory, performance, licensing, originality, paid content, privacy and no advertising;
- testing and evidence.

**Created**: 2026-12-04
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-04
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property. Each property is proven by an exact command exit
in quickstart.md and its run-check record. The evidence types are:

- command exit;
- independent replay proof (brute force, witness and certificate checkers);
- source hash (the package manifests and the API baseline);
- simulator xcresult.

There are no render screenshots or signed device samples in this feature.

## Completeness

- [x] CHK001 Are all four result kinds defined, each with what it carries? [Spec §FR-R03G0402-006; contract]
- [x] CHK002 Are the witness fields and their invariants complete? These are: the tune count equals the ring
  distance, the tunes reach the target, the target solves, uniqueness means a count of 1, and the contrast does not
  solve. [Spec §Input schema; data-model]
- [x] CHK003 Is it stated what happens when the fewest moves exceed the level's move budget? [Spec §Edge Cases;
  FR-R03G0402-009; second-pass clarification 2]
- [x] CHK004 Is the behaviour on a `certifiedImpossible` level stated, for the verdict and for the play check? [Spec
  §Edge Cases; second-pass clarifications 2 and 3]
- [x] CHK005 Are the constraint list, its numbering and each constraint's dependencies fully specified? [Spec
  clarification 2; second-pass clarification 1; §Input schema]
- [x] CHK006 Is the behaviour past the certificate limit stated, with the verdict and counts kept and the certificate
  nil? [Spec clarification 4; FR-R03G0402-006]
- [x] CHK007 Does every success criterion carry a count? [Spec §SC-R03G0402-001…008]

## Clarity

- [x] CHK008 Is "minimal witness" defined by one metric with a full tie-break? [Spec clarification 3; FR-003]
- [x] CHK009 Is the decision depth defined precisely enough to judge exactness, including the prefix-to-settings
  rule? [Second-pass clarification 1; research D2]
- [x] CHK010 Is the unit of work defined so that the budget is countable? [Spec FR-005]
- [x] CHK011 Is the tune direction on a tie (exactly half the ring) stated, together with the ring of 2? [Spec §Edge
  Cases; contract RingTurns]
- [x] CHK012 Are the replay digest's exact bytes stated, including the line endings? [Spec §Input schema;
  FR-R03G0402-010]

## Consistency

- [x] CHK013 Do the spec, contract and data model agree on names, results and the reason codes `r3-g04.solver`,
  `vc.search.*` and `vc.refutation.*`? [Second-pass clarification 5; contract; data-model]
- [x] CHK014 Is the witness checker's play cost consistent with R03-G04-01's move budget rule, where each tune and
  set costs 1? [Spec FR-R03G0402-004, 009; research D6]
- [x] CHK015 Is the contrast criterion consistent between US4, FR-008 and SC-005? [Corrected 2026-12-04:
  SC-R03G0402-005 now states the judge reason everywhere and the `blocked` commit only where a move remains]
- [x] CHK016 Are the constraint evaluators bound to the judge so that the two cannot drift apart? [FR-R03G0402-007;
  research D3; contract invariant]

## Determinism, boundedness and soundness

- [x] CHK017 Is every result a pure function of level, start and budget, with no clock and no random source? [Spec
  §Replay strategy; plan constraints]
- [x] CHK018 Is it excluded that a budget cut yields a verdict? [Spec FR-005; counterexample 3]
- [x] CHK019 Is soundness stated as testable equalities: early deciding = plain enumeration, and the decomposition =
  the judge on every setting? [SC-002; counterexamples 1, 2]
- [x] CHK020 Are integer limits addressed: saturating counts, no product of domain sizes, at most 16 variables?
  [Spec §Edge Cases; plan §Fail-closed]

## Proof independence

- [x] CHK021 Does the certificate checker avoid the solver's code paths, through its own dependency computation and
  the public evaluators and judge? [Research D5]
- [x] CHK022 Are tampered certificates required to be refused, with each kind named? [Spec US3; SC-004]

## Scope exclusions and product rules

- [x] CHK023 Are UI, GLSL, screenshots and device work explicitly out of scope, with the features that own them?
  [Spec §Replay, invalid actions, UI and limits]
- [x] CHK024 Are the memory and time bounds stated without asserting wall-clock time on CI? [Plan §Technical
  Context; spec §Limits]
- [x] CHK025 Are originality, licensing, the premium tier, privacy and no advertising stated as unaffected? [Plan
  §Constitution Check]
- [x] CHK026 Can the duplicate-rejection condition be checked? It must name the existing types, including
  `HueStep.distance`, and say why they differ. [Spec §Rejection as a duplicate; research §0]
- [x] CHK027 Is the adoption by Helix, Ripple and Prism bound by their unchanged pins and package manifests? [Spec
  FR-R03G0402-011; SC-008; research D9]

## Notes

- `/speckit-implement` reads these markers and does not change them.
- The list has 27 items. One correction (CHK015) was made in the spec at this step.
