# Requirements Quality Checklist: R03-G06-02 — Gradient Locksmith solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G06-02. The areas covered are:

- completeness, clarity and consistency;
- determinism, boundedness and the exactness of the constraint checks, including geared followers;
- witness legality (wheel by wheel, the shorter way round) and minimality;
- proof independence;
- the shared replay piece;
- UX, accessibility and GLSL portability, none of which is in scope;
- memory, performance, licensing, originality, paid content, privacy and no advertising;
- testing and evidence.

**Created**: 2026-12-05
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-05
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property. Each property is proven by an exact command exit
in quickstart.md and its run-check record. The evidence types are:

- command exit;
- independent replay proof (brute force, witness and certificate checkers);
- source hash (the API baseline and the R03-G06-01 pins);
- simulator xcresult.

There are no render screenshots or signed device samples in this feature.

## Completeness

- [x] CHK001 Are all four result kinds defined, each with what it carries? [Spec §FR-R03G0602-006; contract]
- [x] CHK002 Are the witness fields and their invariants complete? These are: every turn accepted, the turn count
  equals the ring distance, the turns reach the target, the target opens, uniqueness means a count of 1, and the
  contrast is a listed move that does not open. [Spec §Input schema; data-model]
- [x] CHK003 Is it stated what happens when the witness needs more turns than the level's budget? [Spec §Edge Cases;
  second-pass clarification 4: `budgetExhausted`, `verify` false]
- [x] CHK004 Is the behaviour on a `certifiedImpossible` level stated, for the verdict and for the play check, with a
  fixture? [Spec clarification 7 (gl-10-twelve, r03-g06-cx-handedness); §Edge Cases; second-pass clarification 4]
- [x] CHK005 Are the constraint numbering, each constraint's seam and its decision depth fully specified, including
  pinned seam places whose number always holds? [Spec clarification 2; second-pass clarification 1; §Input schema]
- [x] CHK006 Is the behaviour past the certificate limit stated, with the verdict and counts kept and the certificate
  nil? [Spec clarification 5; FR-R03G0602-006]
- [x] CHK007 Does every success criterion carry a count? [Spec §SC-R03G0602-001…008]
- [x] CHK008 Is the board rule for start offsets defined so that unreachable settings (a moved fixed wheel, a geared
  wheel out of step) are refused? [Spec clarification 8; second-pass clarification 2; FR-R03G0602-012]

## Clarity

- [x] CHK009 Is "minimal witness" defined by one metric with a full tie-break, and is the metric shown to be the
  player's true fewest moves? [Spec clarification 3; FR-003; research D9]
- [x] CHK010 Is the variable's value order (offsets 0 … S − 1, ascending) defined precisely enough to reproduce?
  [Spec clarification 1; FR-001]
- [x] CHK011 Is the prefix setting defined (set free wheels and their followers moved, every other wheel at its
  start), and is it justified that a decided constraint never reads an unset wheel? [Second-pass clarification 1;
  canonical overrides (drivers nearer the core); research D3]
- [x] CHK012 Is the unit of work defined so that the budget is countable? [Spec FR-005]
- [x] CHK013 Is the witness turn order stated, including the direction on a tie of half the ring, with the reason it
  is always legal? [Spec clarification 4; §Edge Cases; research D5]
- [x] CHK014 Are the replay digest's exact bytes stated, including the line endings? [Spec §Input schema;
  FR-R03G0602-010]

## Consistency

- [x] CHK015 Do the spec, contract and data model agree on names, results and the reason codes `r3-g06.solver`,
  `vc.search.*` and `vc.refutation.*`? [Second-pass clarification 3; contract; data-model]
- [x] CHK016 Is the witness checker's play cost consistent with R03-G06-01's move rule (a turn costs 1 however many
  wheels it drags, commit free)? [Spec FR-R03G0602-009; research §0, D7]
- [x] CHK017 Is the contrast criterion consistent between US4, FR-008 and SC-005 (listed, not opening, the
  judgement's reason; `blocked` only where a turn remains)? [Spec clarification 6; US4; SC-005]
- [x] CHK018 Are dead ends bound to the lock's own prefix judgement so that the search and the judge cannot drift
  apart, and is "solved" in the certificate the existing puzzle contract? [FR-R03G0602-007; second-pass
  clarification 1; research D3]
- [x] CHK019 Are the count limits consistent across spec, plan and data model? [Corrected 2026-12-05: the input
  schema said the opening count saturates at 2⁶²; it now states the true bound S^F ≤ 248,832, matching the plan's
  "counts never saturate"]

## Determinism, boundedness and soundness

- [x] CHK020 Is every result a pure function of level, start and budget, with no clock and no random source? [Spec
  §Replay strategy; plan constraints]
- [x] CHK021 Is it excluded that a budget cut yields a verdict? [Spec FR-005; counterexample 3]
- [x] CHK022 Is soundness stated as testable equalities: early deciding = plain enumeration, and the decomposition =
  the judgement on every setting? [SC-002; counterexamples 1, 3]
- [x] CHK023 Are integer limits addressed: at most 5 variables of at most 12 values, at most 271,453 nodes, offsets
  reduced into 0 … S − 1? [Spec §Edge Cases; plan §Fail-closed]
- [x] CHK024 Are geared followers excluded from the variables, with a counterexample and fixtures that would catch
  the mistake? [Spec clarification 1; counterexample 1 (gl-04-gear-against, gl-05-chain)]

## Proof independence

- [x] CHK025 Does the certificate checker avoid the solver's code paths, through its own depth computation and the
  judgement (not `firstViolation`) and the puzzle contract? [Research D6; contract]
- [x] CHK026 Are tampered certificates required to be refused, with each kind named? [Spec US3; SC-004]

## Scope exclusions and product rules

- [x] CHK027 Are UI, GLSL, screenshots and device work explicitly out of scope, with the features that own them?
  [Spec §Replay, invalid actions, UI and limits]
- [x] CHK028 Are the memory and time bounds stated without asserting wall-clock time on CI? [Plan §Technical
  Context; spec §Limits]
- [x] CHK029 Are originality, licensing, the premium tier, privacy and no advertising stated as unaffected? [Plan
  §Constitution Check]
- [x] CHK030 Can the duplicate-rejection condition be checked, with the date and what was searched? [Spec §Rejection
  as a duplicate; research §0]
- [x] CHK031 Is the shared replay piece specified game-free, with its own tests and the baseline as its only API
  change, and is it stated which games adopt it now? [Spec FR-R03G0602-011; SC-008; contract; canonical overrides]

## Notes

- `/speckit-implement` reads these markers and does not change them.
- The list has 31 items. One correction (CHK019) was made in the spec at this step.
