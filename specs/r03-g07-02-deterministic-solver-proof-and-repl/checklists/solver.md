# Requirements Quality Checklist: R03-G07-02 — Bessel Fountain solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G07-02. The areas covered are:

- completeness, clarity and consistency;
- determinism, boundedness and the exactness of the interval prefix judgement, including the pump;
- witness legality (the pump-safe step order) and minimality (the mode dial with wrap);
- proof independence;
- the shared keeper and contrast pieces;
- UX, accessibility and GLSL portability, none of which is in scope;
- memory, performance, licensing, originality, paid content, privacy and no advertising;
- testing and evidence.

**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-06
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property. Each property is proven by an exact command exit
in quickstart.md and its run-check record. The evidence types are:

- command exit;
- independent replay proof (brute force, witness and certificate checkers);
- source hash (the API baseline and the R03-G07-01 pins);
- simulator xcresult.

There are no render screenshots or signed device samples in this feature; they belong to R03-G07-04/05 and the device
campaign after ImplementationLock-100.

## Completeness

- [x] CHK001 Are all four result kinds defined, each with what it carries? [Spec §FR-R03G0702-006; contract]
- [x] CHK002 Are the witness fields and their invariants complete? These are: every step accepted, the step count
  equals the cost from the start, the steps reach the target, the target rises within the pump, uniqueness means a
  count of 1, and the contrast is an accepted move that does not rise. [Spec §Input schema, impossible states;
  data-model]
- [x] CHK003 Is it stated what happens when the witness needs more steps than the level's budget? [Spec §Edge Cases;
  clarify session question 4: `budgetExhausted`, `verify` false]
- [x] CHK004 Is the behaviour on a `certifiedImpossible` level stated, for the verdict and for the play check, with a
  fixture? [Spec clarification 7 (`r03-g07-cx-pump`); §Edge Cases; clarify session question 4]
- [x] CHK005 Is the constraint numbering fully specified (crowns, lids, the pump), and is it stated that it is the
  numbering of R03-G07-01? [Spec clarification 2; §Input schema]
- [x] CHK006 Is the behaviour past the certificate limit stated, with the verdict and counts kept and the certificate
  nil? [Spec clarification 5; FR-R03G0702-006]
- [x] CHK007 Does every success criterion carry a count? [Spec §SC-R03G0702-001…008]
- [x] CHK008 Is the board rule for start settings defined so that settings no player holds (a moved fixed slot, a
  mode outside the list, a level beyond ±L, an overrun pump) are refused? [Spec clarification 8; clarify session
  question 2; FR-R03G0702-007, -011]
- [x] CHK009 Is the root prefix (fixed slots alone failing a constraint) covered by a requirement and an edge case?
  [Clarify session question 1; §Edge Cases "Fixed slots"]

## Clarity

- [x] CHK010 Is "minimal witness" defined by one metric with a full tie-break, and is the metric argued to be the
  player's true fewest moves? [Spec clarification 3; FR-003; §Assumptions; research D5, D9]
- [x] CHK011 Is the variable's value order (mode-major in list order, then level −L … L) defined precisely enough to
  reproduce? [Spec clarification 1; FR-001; research §0]
- [x] CHK012 Is the unit of work defined so that the budget is countable, and is the default shown to decide every
  legal level? [Spec FR-005; §Edge Cases; plan §Performance goals]
- [x] CHK013 Is the witness step order stated, including the direction on a tie of half the list and a sign change of
  a level, with the reason it never meets ±L or the pump? [Spec clarification 4; §Edge Cases; research D5]
- [x] CHK014 Are the replay digest's exact bytes stated, including the line endings? [Spec §Input schema;
  FR-R03G0702-010]
- [x] CHK015 Is "solved" for the certificate defined exactly (full length, `firstViolation` nil, the pump included),
  and is its difference from the puzzle's `isSolved` (crowns and lids only, on reachable boards) explained? [Clarify
  session question 1; spec clarification 5; research §0]

## Consistency

- [x] CHK016 Do the spec, contract and data model agree on names, results and the reason codes `r3-g07.solver`,
  `vc.search.*` and `vc.refutation.*`? [Clarify session question 3; contract; data-model]
- [x] CHK017 Is the witness checker's play cost consistent with R03-G07-01's move rule (each dial step costs 1,
  commit free)? [Spec FR-R03G0702-009; clarification 3; research §0]
- [x] CHK018 Is the contrast criterion consistent between US4, FR-008, SC-005 and D8 (accepted, not rising, the
  judgement's reason; `blocked` only where a step remains)? [Spec clarification 6; US4; SC-005]
- [x] CHK019 Are dead ends bound to the basin's own interval judgement so that the search and the judge cannot drift
  apart? [FR-R03G0702-007; clarify session question 1; research D3]
- [x] CHK020 Are the count limits consistent across spec, plan and data model (raising count ≤ 1,000,000, nodes ≤
  1,500,001, steps ≤ 32)? [Spec §Input schema; plan §Fail-closed]

## Determinism, boundedness and soundness

- [x] CHK021 Is every result a pure function of level, start and budget, with no clock and no random source? [Spec
  §Replay strategy; plan constraints]
- [x] CHK022 Is it excluded that a budget cut yields a verdict? [Spec FR-005; counterexample 3]
- [x] CHK023 Is soundness stated as testable equalities: pruning = plain enumeration, and the solver's counts = a
  brute force with the public judge and the pump sum? [SC-001, SC-002; counterexamples 2, 3]
- [x] CHK024 Are the three counterexamples real levels with stated numbers that a wrong solver would fail? [Spec
  §Counterexamples: fx-small 3 vs 4 steps; cx-pump-forgotten, 25 settings checked; cx-greedy ring 0 at 2,048]

## Proof independence

- [x] CHK025 Does the certificate checker judge named constraints with `violates` rather than the search's first
  index, so that a numbering slip of the search is caught? [Research D6; contract]
- [x] CHK026 Are tampered certificates required to be refused, with each kind named? [Spec US3; SC-004]

## Shared pieces

- [x] CHK027 Are the cheapest-solution keeper and the contrast search specified game-free, with the exact common rule,
  the solvers that share it and those that do not, their tests and the baseline as their only API change? [Clarify
  session question 5; FR-R03G0702-012; SC-008; research §0, D10–D12]
- [x] CHK028 Is the adoption by earlier solvers bounded so that a sealed game's suite and pins cannot change? [Clarify
  session question 5; research D12]

## Scope exclusions and product rules

- [x] CHK029 Are UI, GLSL, screenshots and device work explicitly out of scope, with the features that own them?
  [Spec §Replay, invalid actions, UI and limits]
- [x] CHK030 Are the memory and time bounds stated without asserting wall-clock time on CI? [Plan §Technical
  Context; spec §Limits]
- [x] CHK031 Are originality, licensing, the premium tier, privacy and no advertising stated as unaffected? [Plan
  §Constitution Check]
- [x] CHK032 Can the duplicate-rejection condition be checked, with the date and what was searched? [Spec §Rejection
  as a duplicate; research §0]

## Notes

- `/speckit-implement` reads these markers and does not change them.
- The list has 32 items. No spec correction was needed at this step; the plan step had already rewrapped one
  over-long counterexample line.
