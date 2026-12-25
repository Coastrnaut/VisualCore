# Requirements Quality Checklist: R03-G12-02 — Neon Mosaic Route solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G12-02: completeness, clarity and consistency; determinism,
boundedness and the soundness of the prefix judgement; witness legality and minimality (swaps, reachability, the
physical goal); proof independence; reuse of the shared pieces and the lifted `PuzzleShortestPath`; memory of the
breadth-first search; UX, accessibility and GLSL portability (out of scope); performance, licensing, originality,
paid content, privacy and no advertising; testing and evidence.

**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named. A checked box is never evidence of a property: each property is proven by an exact command exit in
quickstart.md and its run-check record. Evidence types: command exit; independent replay proof (brute force, witness
and certificate checkers, the scratchpad model's predictions); source hash (the R03-G12-01 pins: judgement digest,
readout hash, play script chain); simulator xcresult. No render screenshots or signed device samples belong to this
feature; they come with R03-G12-04/05 and the device campaign after ImplementationLock-100.

## Requirement Completeness

- [x] CHK001 Are the search variables, their order and their single shared value list named exactly (movable squares
  row-major, distinct movable start hues ascending)? [Spec §Clarifications 1, FR-R03G1202-001]
- [x] CHK002 Is the constraint numbering (0 the multiset bound, 1 the wave refuted while decided) and its soundness on
  partial prefixes stated? [Clarification 1, FR-R03G1202-001]
- [x] CHK003 Is every result kind defined, including `stranded` and `undecided`, in a fixed order? [Clarification 5,
  FR-R03G1202-006, clarify Q4]
- [x] CHK004 Is the content of a witness fully listed (target, swaps, count, search work, states, contrast,
  certificate, flag contradiction)? [FR-R03G1202-006, clarify Q5, data-model.md]
- [x] CHK005 Is the board rule for accepted starts written out (one hue per open square, pins at level hues, the
  movable multiset)? [Clarification 10, FR-R03G1202-007, clarify Q5]
- [x] CHK006 Are the replay digest's inputs and the 20 pinned actions specified, with each refusal kind they exercise
  and the one not covered (`sameHue`) named? [FR-R03G1202-010, clarify Q6, plan §Compile and test plan]
- [x] CHK007 Are the R03-F07 parts of a witness named? [FR-R03G1202-012, research S9]
- [x] CHK008 Are the lifted `PuzzleShortestPath` inputs, outcomes, error and goal-on-discovery rule specified, and is
  its equality with a hand-written search required? [Clarify Q1, FR-R03G1202-013, SC-R03G1202-009]

## Requirement Clarity

- [x] CHK009 Is the cost a number (one move per allowed swap) and the witness rule total (shortest, then first in
  move order), so the bytes of a witness are unique? [Clarification 3, FR-R03G1202-003]
- [x] CHK010 Is "solution count" defined as distinct arrangements over all arrangements, reachable or not?
  [Clarification 2]
- [x] CHK011 Is the goal of the breadth-first search the physical judgement, with the flag excluded and the reason
  stated? [Clarification 3]
- [x] CHK012 Is the contrast defined by a fixed move order and an exact judgement, with "no contrast" given one meaning
  (nil)? [Clarification 8, FR-R03G1202-008]
- [x] CHK013 Are the error kinds, their order and reason codes (`r3-g12.solver`, `vc.shortest.budget`) specified?
  [FR-R03G1202-011, clarify Q1, Q5]
- [x] CHK014 Is the budget split between the two searches and the work reported in each result unambiguous? [Clarify
  Q4, contracts/neon-mosaic-route-solver.md]

## Requirement Consistency

- [x] CHK015 Do the default budget (4,000,000), the arrangement limit (1,000,000) and the largest predicted work
  (21,896) agree across spec and plan? [Clarification 6, Edge Cases, plan §Technical Context]
- [x] CHK016 Is the judgement used by the search, the goal, the checker and the brute force the same physical one?
  [Clarifications 1, 3, 7; FR-R03G1202-009]
- [x] CHK017 Do the predicted witnesses (fx-small, nm-ring, nm-triad, cx-two-orders, cx-hamming) agree with the
  first-in-move-order rule? [§Model predictions, §Counterexamples]
- [x] CHK018 Do the flag rules agree everywhere (`contradictsFlag` only for solved or trivial; `stranded` and
  `unsolvable` confirm the flag)? [Clarification 11, Edge Cases]
- [x] CHK019 Do the replay action names agree between spec and contract (`actions(for:level:)`)? [Clarify Q5,
  contracts; corrected in spec.md at plan]
- [x] CHK020 Does the 20-action list in the spec match the plan's table action by action? [Clarify Q6, plan; corrected
  in spec.md at plan]

## Acceptance Criteria Quality

- [x] CHK021 Is every success criterion countable (levels, platforms, tampered certificates, refusals)?
  [SC-R03G1202-001 … 009]
- [x] CHK022 Is the size of a "small fixed level" bounded, and is the minimum number given? [SC-R03G1202-001: at most
  4,096 arrangements, at least 20; named by the model at implement]
- [x] CHK023 Is a no-contrast case required by a criterion? [SC-R03G1202-005; corrected: added a level whose target
  allows no swap]
- [x] CHK024 Is the replay criterion tied to a pinned value on 3 named platforms? [SC-R03G1202-006]
- [x] CHK025 Do the model predictions give verdict, swaps, solutions, work, certificate size and states for each of
  the 10 fixed levels? [§Model predictions table]

## Scenario and Edge Case Coverage

- [x] CHK026 Are a solving start (`trivial`), a root refutation, no allowed swap at the start and a witness longer
  than the move budget covered? [Edge Cases]
- [x] CHK027 Are unreachable solutions (`stranded`) and an exhausted reachable set that proves nothing covered, each
  with a real level? [Edge Cases: nm-snake, cx-route-forks]
- [x] CHK028 Are budget values 0, 100,000,001 and a too-small positive budget covered? [SC-R03G1202-003]
- [x] CHK029 Are equal hues and several shortest orders covered? [Edge Cases, counterexample 1]
- [x] CHK030 Are three real counterexamples given with exact expected output, plus the root-refutation case?
  [§Counterexamples]

## Non-Functional Requirements

- [x] CHK031 Determinism: are clocks, random sources and float truth excluded? [plan §Technical Context]
- [x] CHK032 Memory: is the breadth-first memory bounded by a number (128 MB at 1,000,000 states), with the state
  encoding and a measurement named? [Clarify Q2, plan §Technical Context, research S4]
- [x] CHK033 Performance: are the certificate limit and per-class host time stated as measurable bounds? [§Replay,
  invalid actions, UI and limits]
- [x] CHK034 UX, accessibility and GLSL3 portability: is their absence stated with the gates that own them? [§Replay,
  invalid actions, UI and limits]
- [x] CHK035 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected?
  [plan §Constitution Check]

## Dependencies and Assumptions

- [x] CHK036 Are all reused shared pieces named with their originating gates? [§Assumptions, Traceability]
- [x] CHK037 Are the duplicate-rejection conditions specific and checked against the committed tree, the lifted step
  included? [§Rejection as a duplicate, research §0]
- [x] CHK038 Is the deferral of Amethyst Escape's adoption stated so this feature's scope is bounded? [Clarification
  4, research S1]
- [x] CHK039 Are the kernel findings (unflagged unsolvable levels, an unreachable solution) left to R03-G12-03 by an
  explicit statement? [§Model predictions, §Assumptions]
- [x] CHK040 Is every new or edited file listed with one owner? [§Proposed files, plan §Parallel work and ownership]

## Notes

- Corrections made in spec.md before ticking: CHK019 and CHK020 (at plan: `actions(for:level:)`, the action list
  reordered to match the plan's table); CHK023 (SC-R03G1202-005 now requires a no-contrast level).
- `/speckit-implement` reads this checklist's state and does not modify its markers.
