# Requirements Quality Checklist: R03-G19-02 — Pendulum Timeglass solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G19-02: completeness, clarity and consistency; the hold-bit search
and its whole-loop memo; soundness of pruning on decided pendulums; witness minimality and order; the certificate and
its checker; the contrast; board and refusal order; budgets and `undecided`; the replay digest and its RECORD pin; the
three counterexamples; determinism, memory and performance; UX, accessibility and GLSL3 portability (out of scope);
licensing, originality, paid content, privacy and no advertising; testing and evidence.

**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named. A checked box is never evidence of a property: each property is proven by an exact command exit in
quickstart.md and its run-check record. Evidence types: command exit; independent replay proof (plain enumeration of
every schedule, independent breadth-first count, witness and certificate checkers, `PuzzleValidator`, the independent
model's predictions); source hash (the R03-G19-01 pins); simulator xcresult (`sim-27.2`, `sim-26.5`). No final render
screenshot belongs to this core-only gate (R03-G19-04/05); signed device samples come later, with the device campaign
after ImplementationLock-100.

## Requirement Completeness

- [x] CHK001 Are the search entries (per free pendulum in index order, per slot 0 ..< loop, 2 values each), their
  count (2 … 32) and the odometer order named exactly? [FR-R03G1902-001, §Clarifications specify 1, research S4]
  Pass: entry e ↔ `freePendulums[e / loop]`, slot `e % loop`, in one place. Evidence: command exit (host-core).
- [x] CHK002 Is the prefix rule stated: a branch ends only where `firstViolation` reports a decided failure, the root
  judged too, a partly decided pendulum never judged? [FR-R03G1902-002, specify 2, Edge Cases] Evidence: independent
  replay proof (plain enumeration count equals the search's on every small level).
- [x] CHK003 Is the memo bounded: one kept judgement per whole-loop depth 0 … F − 1, at most 4, keys of at most 24
  entries, a full vector judged and not kept? [FR-R03G1902-002, clarify Q2, Key Entities] Evidence: command exit.
- [x] CHK004 Is the memo's observable effect a requirement with numbers (same result, work and certificate as the plain
  closure; fx-small 721 and quad 7,841 timeline runs)? [Corrected 2026-12-25: SC-R03G1902-009 added; clarify Q2 had
  left it to the plan] Evidence: command exit (internal `searched` through `@testable import`).
- [x] CHK005 Is every result kind defined with its order (unfinished → `undecided`, no solution → `unsolvable`,
  failed re-judgement → `undecided`, cost 0 → `trivial`, else `solved`), and is the absence of `stranded` justified?
  [FR-R03G1902-006, specify 7, §Why not a breadth-first walk, data-model] Evidence: command exit.
- [x] CHK006 Is the content of a witness fully listed (target, toggles, changed entries, solution count, work,
  contrast, certificate, flag contradiction) with its derived values (`moveCount`, `isUnique`)? [FR-R03G1902-006,
  Key Entities, data-model, contract] Pass: the eight fields and two computed values agree in all three.
- [x] CHK007 Is the certificate checker's judgement specified: dead ends by `violates` (prefix at most the entry count
  long), solutions by `schedule` existing and `physicalJudge` `synced`, never the solver, the flag ignored, `.size`
  before any entry? [clarify Q3, Key Entities, SC-R03G1902-004] Evidence: independent replay proof (checker).
- [x] CHK008 Are the board rule's four conditions and the refusal order (budget, then board, both before any node)
  written out, with five refused starts and one accepted (`1|0|2` on locked)? [FR-R03G1902-007, clarify Q4]
  Evidence: command exit.
- [x] CHK009 Are the replay digest's inputs (level fingerprint, schedule line, edits, outcome; no tick; n + 1
  fingerprints, each then LF; SHA-256 lowercase hex) and the 21 pinned actions with each expected outcome specified?
  [FR-R03G1902-010, clarify Q5, §Model predictions replay list] Evidence: command exit; simulator xcresult.
- [x] CHK010 Is the `lockedPendulum` refusal, which the pinned list cannot show, covered by a success criterion?
  [Corrected 2026-12-25: SC-R03G1902-006 now names the separate check on `r03-g19-locked`] Evidence: command exit.
- [x] CHK011 Are the witness actions (toggle i at tick i + 1, commit at n + 1) and the R03-F07 parts (moves, move
  count, work) named? [specify 8, FR-R03G1902-009, FR-R03G1902-012, contract] Evidence: independent replay proof.

## Requirement Clarity

- [x] CHK012 Is "minimal" defined as the toggle count (hold bits that differ from the start), with ties to the first
  vector in odometer order and a worked tie (`r03-g19-pair`: 5 solutions, p1 s1 kept)? [FR-R03G1902-003, specify 3,
  Edge Cases] Evidence: independent replay proof (breadth-first count).
- [x] CHK013 Is the toggle listing order defined (free pendulum ascending, slot ascending), with fx-small's p1 s3,
  p2 s2, p2 s3 as the example? [FR-R03G1902-004, specify 4] Evidence: command exit.
- [x] CHK014 Is the contrast defined by the puzzle's fixed move order and `physicalJudge`, with nil given one meaning
  (every toggle from the target still synchronizes)? [FR-R03G1902-008, specify 6, Counterexample 3]
- [x] CHK015 Is work defined (the root and every single assignment), with the contrast and the re-judgement not
  counted, and the default and maximum budgets in nodes? [FR-R03G1902-005, specify 7, research S5]
- [x] CHK016 Are the error kinds and reason code `r3-g19.solver` specified, with budget 0 and a non-board start giving
  `.budget(0)`? [FR-R03G1902-011, specify 9, clarify Q4] Evidence: command exit.
- [x] CHK017 Is the "eligible fixture" of the contrast commit test defined (witness toggles + 1 ≤ budget, not
  `certifiedImpossible`)? [User Story 4, SC-R03G1902-005]

## Requirement Consistency

- [x] CHK018 Do the default (4,000,000) and maximum (100,000,000) budgets agree across spec, plan, data model and
  contract? [FR-R03G1902-011, §Replay … limits, contract]
- [x] CHK019 Is the certificate limit (65,536) consistent everywhere, with wide's 4,464,541 entries giving nil?
  [specify 5, plan §Memory budget, data-model, contract]
- [x] CHK020 Is the judgement the same physical one in the search, the re-judgement, the checker and the plain
  enumeration, with `certifiedImpossible` and `judge` used only by the play? [FR-R03G1902-002, FR-R03G1902-009,
  clarify Q3, Counterexample 2]
- [x] CHK021 Are the model rows internally consistent: certificate entries = (work + 1) / 2 for every row (fx-small
  676, quad 7,351, sf-19 1,336, wide 4,464,541), and dead ends by constraint plus solutions = entries (87 + 588 + 1,
  1,293 + 4,821 + 1,237, 5 + 18 + 13)? [§Model predictions] Checked by arithmetic on 2026-12-25.
- [x] CHK022 Do the listed witnesses agree with the move order and cost rule (each target differs from the start in
  exactly the listed toggles, in entry order)? [§Model predictions, FR-R03G1902-003/004]
- [x] CHK023 Is the `PuzzleValidator` agreement scoped the same in User Story 1, FR-R03G1902-012 and
  SC-R03G1902-007? [Corrected 2026-12-25: User Story 1 and FR-R03G1902-012 now name the four small unique levels of
  SC-R03G1902-007; they had asked for every level]
- [x] CHK024 Are entry bounds consistent with the level limits (at most 4 pendulums, fewer locked than exist, loop
  2 … 8 → 2 … 32 entries, below `ProductSearch.maxVariables` 64)? [specify 1, clarify read-first, research §0]

## Acceptance Criteria Quality

- [x] CHK025 Is every success criterion countable (levels, platforms, refusals, tampered certificates, run counts)?
  [SC-R03G1902-001 … 009]
- [x] CHK026 Are the levels of SC-R03G1902-001/002/004 enumerated with a size bound (at most 4,096 schedules, quad
  65,536; wide excluded), so "small level" is measurable? [SC-R03G1902-001, User Story 1]
- [x] CHK027 Are the budget boundaries exact pairs (fx-small 1,350/1,351, quad 14,700/14,701, cx-swap 18/19, wide
  100,000, budget 1)? [User Story 2, §Model predictions] Evidence: command exit.
- [x] CHK028 Are the three tampered certificates and the size mismatch tied to exact error values (`gap(entry: 5)`,
  `notSolved(entry: 1)`, `notViolated(entry: 4)`, `.size`)? [SC-R03G1902-004, clarify Q3]
- [x] CHK029 Is the replay criterion tied to a pinned value on 3 named platforms, written only after two agreeing
  host runs (RECORD prints and fails), with a one-action change (action 5 slot 2 → `30b24eed…`)? [SC-R03G1902-006,
  clarify Q5] Evidence: command exit (host-core, -r2, -r3); simulator xcresult.
- [x] CHK030 Does each of the 20 seeded rows give data and the full result, with totals that recount (4 unsolvable:
  sf-04, -10, -11, -18; 2 unique: sf-01, -07; 14 with several)? [§Model predictions seeded table]

## Scenario and Edge Case Coverage

- [x] CHK031 Are a synchronizing start (refused at load; `trivial` only from another board, fx-small from its
  target), a tie, a locked pendulum and a huge level (wide `undecided`) covered? [Edge Cases]
- [x] CHK032 Is a witness past the level budget covered with exact output (`r03-g19-tight`: 2 toggles, the second
  refused `budgetExhausted`, `verify` false)? [Edge Cases, FR-R03G1902-009]
- [x] CHK033 Counterexample 1: is the exact output given (fx-small solved in 3 toggles, 1 solution, work 1,351, 676
  entries) and are both wrong solvers it catches named (start-run root, partly decided pendulum)? [§Counterexamples]
- [x] CHK034 Counterexample 2: is `r03-g19-cx-flag` given with fingerprint, 2-toggle witness, `contradictsFlag` true
  and `verify` false, and its honest twins proven at count 0? [§Counterexamples, User Story 3]
- [x] CHK035 Counterexample 3: is `r03-g19-cx-still` given with full data, 3 solutions, contrast p0 s1 `unsynced`
  and `trivial` without contrast from `0|0`? [§Counterexamples, SC-R03G1902-005]
- [x] CHK036 Are the fail-closed paths specified (a re-judgement disagreement → `undecided`, never a wrong witness;
  a nil outcome or non-budget shared error → `undecided(work: 0)`; a nil pendulum id → empty actions)? [§Replay …
  Impossible states, plan §Fail-closed paths, contract]

## Non-Functional Requirements

- [x] CHK037 Determinism: are clocks, random sources and floating point excluded, the solver a pure function of
  level, start and budget, with the same result and certificate on every platform? [§Nonfunctional guardrails]
  Evidence: command exit (host) and simulator xcresult on both runtimes.
- [x] CHK038 Memory: is the bound measurable (one 32-entry prefix, 4 memo keys of at most 24, at most 65,536
  certificate entries, under about 20 MB worst case; no state set)? [Corrected 2026-12-25: §Nonfunctional
  guardrails give the arithmetic bound of plan §Memory budget] Evidence: arithmetic now; signed device samples later.
- [x] CHK039 Performance: are each class under 30 s locally (measured, not asserted on CI), wide only at budget
  100,000, and the CI group c mirror within 540 s with the 432 s move rule stated? [Corrected 2026-12-25: §Exit gates
  name the group c mirror] Evidence: command exit (`timeout 540`).
- [x] CHK040 UX, accessibility and GLSL3 portability: is their absence stated with the gates that own them?
  [Corrected 2026-12-25: §Replay … UI behaviour names R03-G19-05/09 (GLSL3, shader regression), -06 (touch), -07
  (accessibility) and the device campaign (audits); render screenshots are out of scope here]
- [x] CHK041 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected?
  [Corrected 2026-12-25: §Nonfunctional guardrails now state them; plan §Constitution Check VIII, X, XII agree]

## Dependencies, Assumptions and Testing

- [x] CHK042 Are all reused shared pieces named with their originating gates and pass dates, with no shared change
  and no VisualCore API baseline line? [§Canonical overrides, clarify Q1, §Assumptions, SC-R03G1902-008]
  Evidence: command exit (`check_public_api.py`, `check_documented_api.py`).
- [x] CHK043 Are the reason a breadth-first walk is not needed (toggles commute, all schedules reachable, up to 2³²
  states) and the duplicate-rejection conditions stated and checked against the committed tree? [§Why not a
  breadth-first walk, §Rejection as a duplicate, research §0]
- [x] CHK044 Is the source of the predictions (an independent model that reproduced all 16 R03-G19-01 pins) stated,
  with model values marked as predictions and the tests as the only evidence? [§Model predictions, §Assumptions]
- [x] CHK045 Are the test gates named (host, `sim-27.2` and `sim-26.5`, documented API, API, reference in two
  chunks) with every R03-G19-01 pin unchanged? [§Exit gates, SC-R03G1902-008] Evidence: run-check records; source
  hash (ten level fingerprints, two readout hashes, three judgement digests, the play-script chain).

## Notes

- Seven corrections to spec.md were made: the `PuzzleValidator` scope (CHK023), SC-R03G1902-009 for the memo
  (CHK004), the `lockedPendulum` check in SC-R03G1902-006 (CHK010), the memory bound (CHK038), the CI group c exit
  gate (CHK039), the owners of UX, accessibility and GLSL3 (CHK040), and privacy, money and provenance (CHK041).
- `/speckit-implement` reads this checklist's state and does not modify its markers.
