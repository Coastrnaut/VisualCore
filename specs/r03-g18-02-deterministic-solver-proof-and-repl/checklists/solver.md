# Requirements Quality Checklist: R03-G18-02 — Wavefront Weaver solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G18-02: completeness, clarity and consistency; determinism and
boundedness; the soundness of prefix pruning on decided sources; witness legality and minimality over lattice walks
and phase turns; stranded versus unsolvable; solution counting; proof independence; reuse of the shared pieces (used
as committed); UX, accessibility and GLSL portability (out of scope); memory, performance, licensing, originality,
paid content, privacy and no advertising; testing and evidence.

**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named. A checked box is never evidence of a property: each property is proven by an exact command exit in
quickstart.md and its run-check record. Evidence types: command exit; independent replay proof (plain enumeration,
independent breadth-first search, witness and certificate checkers, the independent model's predictions); source hash
(the R03-G18-01 pins); simulator xcresult. No render screenshots or signed device samples belong to this feature; they
come with R03-G18-04/05 and the device campaign after ImplementationLock-100.

## Requirement Completeness

- [x] CHK001 Are the enumeration's variables (per source in order, cell index if movable, then phase if tunable),
  their domains (cell count, 12) and their order (odometer, ascending values) named exactly? [FR-R03G1802-001,
  §Clarifications specify 1, research §0]
- [x] CHK002 Is the prefix rule stated: a branch ends only where `firstViolation` reports a decided failure, the root
  judged too, and every weaving placement counted once? [FR-R03G1802-002]
- [x] CHK003 Is every result kind defined, with `stranded` distinct from `unsolvable` and `undecided` past the budget?
  [FR-R03G1802-006, §Clarifications specify 3, Edge Cases]
- [x] CHK004 Is the content of a witness fully listed (target, moves, solution count, search work, states, contrast,
  certificate, flag contradiction) with its derived values (move count, unique, work)? [Key Entities, data-model]
- [x] CHK005 Is the board rule written out (list lengths, inside the lattice, no rock, distinct cells, phases 0 … 11,
  anchored cells and locked phases kept) with the refusal order (budget first, then board)? [FR-R03G1802-007,
  clarify Q4]
- [x] CHK006 Are the replay digest's inputs and the pinned 23-action list specified, with the refusal kinds it covers
  and the separate `anchoredSource` check on `r03-g18-line`? [FR-R03G1802-010, clarify Q5, §Model predictions]
- [x] CHK007 Are the R03-F07 parts of a witness and the witness-to-action mapping named? [FR-R03G1802-012, clarify Q5,
  contract]
- [x] CHK008 Is the use of the shared `ProductSearch`, `PuzzleShortestPath`, `PuzzleContrast`, `PuzzleReplay` and
  `RefutationChecker` specified with no shared change? [Clarify Q1, plan §Architecture and flow]

## Requirement Clarity

- [x] CHK009 Is "shortest" defined as the fewest puzzle moves (each step or turn one move), with the tie broken by the
  first found in the listed move order? [FR-R03G1802-003, §Clarifications specify 4]
- [x] CHK010 Is the move order defined (per source in order: free axes +x, +y, +z, −x, −y, −z, then turn +1, −1), so
  the witness bytes are unique? [research §0, plan §Architecture and flow]
- [x] CHK011 Is the contrast defined by the same move order and the physical judgement, with nil given one meaning
  (no move from the target)? [FR-R03G1802-008, §Clarifications specify 5]
- [x] CHK012 Is the work split defined (enumeration nodes plus discovered states; the walk gets the remainder; a
  remainder of 0 gives `undecided`)? [FR-R03G1802-005, §Clarifications specify 2]
- [x] CHK013 Are the error kinds and reason code `r3-g18.solver` specified? [FR-R03G1802-011]
- [x] CHK014 Is the meaning of `reachable` in `stranded` defined (the number of states the walk discovered)?
  [Corrected 2026-12-25: §Clarifications specify 3 now defines it; Edge Cases, Counterexample 1]

## Requirement Consistency

- [x] CHK015 Do the default (4,000,000) and maximum (100,000,000) budgets agree across spec, plan and contract?
  [FR-R03G1802-011, §Replay … limits, contract]
- [x] CHK016 Is the judgement used by the enumeration, the walk's goal, the checker and the plain enumeration the same
  physical one, with the impossibility flag excluded everywhere? [FR-R03G1802-003, FR-R03G1802-009, clarify Q3]
- [x] CHK017 Do the predicted witnesses (fx-small, cx-coherence, cx-wrap, line, duo, cx-flag) agree with the move
  order? [§Model predictions, research S7]
- [x] CHK018 Is the certificate limit (65,536) consistent in spec, plan, data model and contract? [§Replay … limits,
  plan §Technical Context, contract]
- [x] CHK019 Is the packed state (10 bits per source, at most 40 bits) consistent with the level limits (at most 64
  cells, 4 sources, 12 phases)? [Clarify Q2, plan §Fail-closed paths]

## Acceptance Criteria Quality

- [x] CHK020 Is every success criterion countable (levels, platforms, tampered certificates, refusals)?
  [SC-R03G1802-001 … 008]
- [x] CHK021 Is the size of a "small level" bounded, and are at least 20 named? [SC-R03G1802-002. Corrected
  2026-12-25: the spec now defines a small level as at most 65,536 placements and names which levels are small
  (every fixed level but `r03-g18-cube`, the counterexamples, the 20 seeded levels)]
- [x] CHK022 Is the contrast criterion tied to the play's own commit reason? [SC-R03G1802-005]
- [x] CHK023 Is the replay criterion tied to a pinned value on 3 named platforms with a one-action change test?
  [SC-R03G1802-006]
- [x] CHK024 Do the model predictions give verdict, moves, solutions, search work, states, certificate size and
  contrast for each fixed level? [§Model predictions table]

## Scenario and Edge Case Coverage

- [x] CHK025 Are a trivial start, a root dead end, a witness past the level budget and a level with several weaving
  placements covered by named levels? [Edge Cases; `r03-g18-tall`, `-cube` end near the root; `r03-g18-cx-tight`;
  `r03-g18-duo` (14 placements)]
- [x] CHK026 Is a solved result on a `certifiedImpossible` level covered, with its consequence (`contradictsFlag`)?
  [Edge Cases, Counterexample 2]
- [x] CHK027 Are budgets 0, 100,000,001 and positive budgets too small for the enumeration (100, 253) and for the walk
  (479; 480 suffices) covered? [User Story 2, SC-R03G1802-003]
- [x] CHK028 Is a placement that exists but cannot be reached covered with exact output? [Counterexample 1]
- [x] CHK029 Are three real counterexamples given, each with exact expected output (stranded, dishonest flag, witness
  over budget)? [§Counterexamples]

## Non-Functional Requirements

- [x] CHK030 Determinism: are clocks, random sources and float truth excluded? [plan §Technical Context, §Fail-closed
  paths]
- [x] CHK031 Memory and performance: are the certificate memory (≈ 5.8 MB), the walk memory (≈ 40 bytes per state,
  ≈ 160 MB at the default budget) and per-class host time stated as measurable bounds, measured on the host only?
  [§Assumptions, plan §Technical Context]
- [x] CHK032 UX, accessibility and GLSL3 portability: is their absence stated with the gates that own them? [§Replay,
  invalid actions, UI and limits]
- [x] CHK033 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (pure
  integer logic, original code, premium entitlement unchanged, no data, no SDK)? [plan §Constitution Check]

## Dependencies and Assumptions

- [x] CHK034 Are all reused shared pieces named with their originating gates? [§Assumptions Traceability, research §0]
- [x] CHK035 Is the reason ring arithmetic does not apply (lattice walks around rocks and sources) stated? [research
  S2]
- [x] CHK036 Are the duplicate-rejection conditions specific and checked against the committed tree? [§Rejection as a
  duplicate]
- [x] CHK037 Is the source of the predictions (an independent model, kept outside the repository's code) stated?
  [§Model predictions, research S7]

## Notes

- Two corrections to spec.md were made: SC-R03G1802-002 now defines a small level (CHK021), and specify
  clarification 3 defines `reachable` (CHK014).
- `/speckit-implement` reads this checklist's state and does not modify its markers.
