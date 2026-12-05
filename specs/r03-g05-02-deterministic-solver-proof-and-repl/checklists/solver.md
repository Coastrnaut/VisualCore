# Requirements Quality Checklist: R03-G05-02 — Color Alchemy Spires solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G05-02. The areas covered are:

- completeness, clarity and consistency;
- determinism, boundedness and the exactness of the constraint checks, including the monotone tray;
- witness legality (lifts first) and minimality;
- proof independence;
- the shared bounded-stack piece;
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
- source hash (the API baseline and the R03-G05-01 pins);
- simulator xcresult.

There are no render screenshots or signed device samples in this feature.

## Completeness

- [x] CHK001 Are all four result kinds defined, each with what it carries? [Spec §FR-R03G0502-006; contract]
- [x] CHK002 Are the witness fields and their invariants complete? These are: every move accepted, the move count
  equals the bounded-stack distance, the moves reach the target, the target solves, uniqueness means a count of 1,
  and the contrast is accepted and does not solve. [Spec §Input schema; data-model]
- [x] CHK003 Is it stated what happens when the witness needs more moves than the level's budget? [Corrected
  2026-12-04: the edge case now names the `budgetExhausted` refusal of second-pass clarification 3 instead of
  `failed(noMovesLeft)`, which the play never reaches in that case]
- [x] CHK004 Is the behaviour on a `certifiedImpossible` level stated, for the verdict and for the play check, with a
  fixture? [Spec clarification 7 (cas-10-impossible); §Edge Cases; second-pass clarification 3]
- [x] CHK005 Are the constraint list, its numbering and each constraint's read plinths fully specified? [Spec
  clarification 2; second-pass clarification 1; §Input schema]
- [x] CHK006 Is the behaviour past the certificate limit stated, with the verdict and counts kept and the certificate
  nil? [Spec clarification 5; FR-R03G0502-006]
- [x] CHK007 Does every success criterion carry a count? [Spec §SC-R03G0502-001…008]

## Clarity

- [x] CHK008 Is "minimal witness" defined by one metric with a full tie-break, and is the metric shown to be the
  player's true fewest moves? [Spec clarification 3; FR-003]
- [x] CHK009 Is the variable's value order (stack ranks) defined precisely enough to reproduce? [Spec clarification
  1; second-pass clarification 4]
- [x] CHK010 Is the prefix board defined (assigned ranked stacks, unassigned plinths empty, fixed spires as stored),
  and is the tray's every-depth check justified by monotonicity? [Second-pass clarification 1; research D3]
- [x] CHK011 Is the unit of work defined so that the budget is countable? [Spec FR-005]
- [x] CHK012 Is the witness move order stated, with the reason it is always legal? [Spec clarification 4; research D6]
- [x] CHK013 Are the replay digest's exact bytes stated, including the line endings? [Spec §Input schema;
  FR-R03G0502-010]

## Consistency

- [x] CHK014 Do the spec, contract and data model agree on names, results and the reason codes `r3-g05.solver`,
  `vc.search.*` and `vc.refutation.*`? [Second-pass clarification 5; contract; data-model]
- [x] CHK015 Is the witness checker's play cost consistent with R03-G05-01's move rule (place and lift 1, commit
  free)? [Spec FR-R03G0502-009; research D8]
- [x] CHK016 Is the contrast criterion consistent between US4, FR-008 and SC-005 (accepted, not solving, the judge's
  reason; `blocked` only where a move remains)? [Spec clarification 6; US4; SC-005]
- [x] CHK017 Are the constraint evaluators bound to the judge so that the two cannot drift apart, and is "solved"
  in the certificate the existing puzzle contract? [FR-R03G0502-007; research D4; second-pass clarification 1]

## Determinism, boundedness and soundness

- [x] CHK018 Is every result a pure function of level, start and budget, with no clock and no random source? [Spec
  §Replay strategy; plan constraints]
- [x] CHK019 Is it excluded that a budget cut yields a verdict? [Spec FR-005; counterexample 3]
- [x] CHK020 Is soundness stated as testable equalities: early deciding = plain enumeration, and the decomposition =
  `isBoard` + judge on every stacking? [SC-002; counterexamples 1, 2]
- [x] CHK021 Are integer limits addressed: saturating counts, no product of domain sizes, at most 36 variables of at
  most 259 values, a nil count past 2⁶²? [Spec §Edge Cases; plan §Fail-closed]

## Proof independence

- [x] CHK022 Does the certificate checker avoid the solver's code paths, through its own constraint and depth
  computation and the public evaluators and puzzle contract? [Research D7; contract]
- [x] CHK023 Are tampered certificates required to be refused, with each kind named? [Spec US3; SC-004]

## Scope exclusions and product rules

- [x] CHK024 Are UI, GLSL, screenshots and device work explicitly out of scope, with the features that own them?
  [Spec §Replay, invalid actions, UI and limits]
- [x] CHK025 Are the memory and time bounds stated without asserting wall-clock time on CI? [Plan §Technical
  Context; spec §Limits]
- [x] CHK026 Are originality, licensing, the premium tier, privacy and no advertising stated as unaffected? [Plan
  §Constitution Check]
- [x] CHK027 Can the duplicate-rejection condition be checked, and is the reason `RingTurns` does not apply recorded?
  [Spec §Rejection as a duplicate; canonical overrides; research §0]
- [x] CHK028 Is the shared bounded-stack piece specified game-free, with its own tests and the baseline as its only
  API change? [Spec FR-R03G0502-011; SC-008; contract]

## Notes

- `/speckit-implement` reads these markers and does not change them.
- The list has 28 items. One correction (CHK003) was made in the spec at this step.
