# Requirements Quality Checklist: R03-G25-02 — Geode Locksmith solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G25-02: completeness, clarity and consistency of the one-call
search over the committed rings-and-lines `CheapestDialSearch.run` (wraps true for the normal and the free rings, false
for the offset) with the geode's `firstViolation` (no hand composition, no unit-cost overload, no VisualCore change, no
lift window) and `PuzzleShortestPath` as a test oracle only; the default budget 20,000 against the 10,885-node bound;
the certificate, its checker and the tampered certificates; the witness checker and the tampered witnesses; the board
rule and the 10 refusals (amendment A1); the 52 budget boundaries; the 26 model levels (12 seeded, seed 2502); the
three counterexamples; the contrast per level and its commits; the 11 reasons that cannot fire; the replay digest
under the RECORD rule and `pin-set`; `no-private-search` with `CheapestSolution(`; the conditional reference
regression; CI group a time (379.7 s, warning 432 s, move 459 s); amendments A2 … A4; determinism, memory and
performance; UX, accessibility, GLSL ES 3.00 and render evidence (out of scope); licensing, originality, paid content,
privacy and no advertising; devices only after ImplementationLock-100; evidence types.

**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead's delegate evaluated these items on
2026-12-26 under the owner's standing delegation against spec.md (with clarify Q15 … Q17 and amendments A1 … A4),
plan.md, research.md, data-model.md, contracts/solver.md and quickstart.md as committed at `c1284af60`, the g2502
model's output and the committed sources (every file:line relied on was re-read at that HEAD). Where an item failed,
the artifact was corrected first and the correction is named in the item ("Corrected at checklist (Fn)"); the fixes
F1 … F10 are listed in §Notes. A checked box is never evidence of a property: each property is proven by an exact
command exit in quickstart.md and its run-check record. Each item names its pass criterion ("Pass:") and, where a
property is proven later, its evidence type ("Evidence:"): exact command exit (a named run-check), independent replay
proof (the g2502 model, the shared checker or a plain oracle), source hash (a byte-identity run-check), simulator
xcresult, or a later signed device sample.

## Requirement Completeness

- [x] CHK001 Are the search variables and their domains named exactly (`domainSizes`: the normal 6, the offset index
  2R + 1 with offset = index − R, then 6 per free ring inside out; 2 … 5 variables; locked rings never variables; a
  full vector mapped by `state(_:values:)` with locked rings at their stored turns)? [Completeness, Spec Q1; data-model
  §Search vector; contract §Behaviour `solve`] Pass: the same in all three; `GeodeLocksmithGeode.swift:203`, `:214`
  re-read. Evidence: command exit (`host-core`, `workNeverExceedsTheNodeBound`: sizes = `domainSizes`, 2 … 5 entries).
- [x] CHK002 Is the search required to be one call of the committed rings-and-lines
  `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)` with `firstViolation` judging every node, the
  root included, and are hand composition of `ProductSearch` and `CheapestSolution`, the unit-cost overload, an own
  enumeration, own cost rows and an own breadth-first loop forbidden? [Completeness, Spec FR-R03G2502-001, Q2; Plan
  §Summary 1] Pass: FR-001 states the call and every ban; the overload is at `CheapestDialSearch.swift:68` and the
  unit-cost one at `:106` (re-read). Evidence: command exit (`no-private-search`: exit 0, both Core files listed).
- [x] CHK003 Is the choice among the three committed searches argued with data (rings-and-lines chosen; unit cost
  rejected because 3 of 26 model levels keep a farther target, sd-08 5 edits on a budget of 3; `PuzzleShortestPath`
  alone proves neither count nor unsolvability)? [Completeness, Spec Overrides "Which shared search fits", §Unit cost
  against ring-and-line cost] Pass: the three pairs (sd-02, sd-04, sd-08) match the model's unit-cost section.
  Evidence: command exit (`unitCostKeepsAFartherTarget`).
- [x] CHK004 Is `PuzzleShortestPath` confined to a test oracle with the rejected two-step form recorded? [Completeness,
  Spec Q14; Plan §Summary, §Technical Context] Pass: Q14 names it test-only and rejects R03-G23-02's two-step form; the
  plan lists it among the tests' dependencies only. Evidence: command exit (`no-private-search` bans `head += 1`;
  `witnessEditsEqualTheBreadthFirstDistance`).
- [x] CHK005 Is the prefix judgement specified: locked rings as stored, decided free rings from the prefix, the rest
  unknown; prefixes of length 0 and 1 violate nothing; constraint 0 a target cell surely missing, 1 a crystal surely in
  the key outside the target; sound on proper prefixes, exact on full vectors? [Completeness, Spec Q1, US2 scenario 3;
  Plan §Call and data flow step 5] Pass: the guard `prefix.count >= 2` at `GeodeLocksmithGeode.swift:410 … 411` and
  the doc at `:226 … 229` re-read. Evidence: independent replay proof (the model: 79,806 full vectors agree, 15,968
  proper prefixes sound); command exit (`fullVectorJudgementAgreesWithThePhysicalJudge`,
  `prefixJudgementIsSoundOnEveryProperPrefix`).
- [x] CHK006 Is every result kind defined with its order (budget refusal, board refusal, other shared refusal or nil →
  `undecided(work: 0)`, unfinished → `undecided`, no best → `unsolvable`, failed re-judgement or step mapping →
  `undecided(work:)`, cost 0 → `trivial`, else `solved`) and is the absence of `stranded` argued? [Completeness, Spec
  Q7, FR-R03G2502-006, Overrides "Why no stranded result"; Plan §Fail-closed paths; data-model §Validation order] Pass:
  the same order in plan, data model and contract §Behaviour. Evidence: command exit (`modelTableHoldsOnEveryLevel`,
  `everyStateIsReachable`).
- [x] CHK007 Is the content of a witness fully listed (target, moves, changed entries, solution count, work, contrast,
  certificate, flag contradiction) with the computed `moveCount` (edits) and `isUnique`, and is `moveCount` ≠
  `changedEntries` explained (fx-small 4 edits over 3 entries)? [Completeness, Spec Q9, FR-R03G2502-006, Key Entities;
  contract; data-model] Pass: eight fields and two computed values agree in all three.
- [x] CHK008 Is the certificate checker fully specified: domain sizes first (`.size` before any entry), dead ends by
  `violates`, solutions by `state(values:)` non-nil with `firstViolation` nil, never the solver or `judge`, returning
  the proven count? [Completeness, Spec Q5, FR-R03G2502-009; research S7; contract §Behaviour `verifyCertificate`]
  Pass. Evidence: independent replay proof (the shared `RefutationChecker`, the model's checker); command exit
  (`certificatesProveTheModelAndPlainCounts`).
- [x] CHK009 Are the witness checker's six steps and their order defined (board, `physicalJudge` solved, `moveCount`
  equal to `editDistance` from the level's start, `PuzzleReplay.replayed` to the target, n + 1 actions, a fresh play
  ending `solved` at the target), with the three false cases (past the level budget, flagged level, trivial witness)
  and the three tampered witnesses tied to their failing step? [Completeness, Spec FR-R03G2502-009, Q10; research S8;
  contract §Behaviour `verify`] Pass. Evidence: command exit (`everyWitnessListsItsActionsAndVerifies`: 18 witnesses,
  16 verify; `tamperedWitnessesDoNotVerify`).
- [x] CHK010 Are the replay digest's inputs (level fingerprint, state line, edits, outcome; never the tick or the undo
  and redo lists), its form (n + 1 fingerprints, refusals included) and the 27 pinned actions on `r03-g25-locked`
  with each expected outcome and cue specified, all 9 refusal reasons among them? [Completeness, Spec Q11,
  FR-R03G2502-010, §Replay list] Pass: rows 1, 2, 3, 4, 5, 8, 9, 19 and 27 carry the nine reasons, as the model's
  replay section (counted 2026-12-26); `fingerprint` at `GeodeLocksmithPlay.swift:200` re-read. Evidence: command exit
  (`actionListIsAsStated`).
- [x] CHK011 Is the probe's output complete (eight `PROBE` lines owned by the one non-failing suite
  `GeodeLocksmithSolverProbeTests`, each printed once per run, with the printing test named)? [Completeness, Spec
  FR-R03G2502-010, §Lessons; Plan §Probe lines; contract probe suite] Pass. Evidence: command exit (`probe`).
- [x] CHK012 Is the archived basis mapped onto the committed kernel with every disagreement recorded (no polytope
  clipping and no epsilon: one integer half-plane through `HalfSpace.isStrictlyInside`; "exact discrete state BFS" =
  the product-graph distance the cost rows price; "convex clipping check" = `moves`, `applied` and `onCutSide`; no
  tick-held predicate)? [Completeness, Spec Overrides §archived basis, Q12; Plan §Numeric stability] Pass.
- [x] CHK013 Are all reused shared pieces named with their gates and lines, and is "no VisualCore change" justified
  (nothing new a second game would copy; about 30 lines of typed glue per game)? [Completeness, Spec Overrides "Shared
  features used", "Reuse", Q13; research S1; Plan §Module ownership] Pass: `RingTurns.swift:173`, `:209`,
  `CheapestSolution.swift:62` and the Standing Wave Garden consumer lines re-read. Evidence: source hash
  (`vc-unchanged`); command exit (`api`).
- [x] CHK014 Is the contract compile required before agents write against it? [Completeness, Spec §Lessons "Contract
  compile first"; Plan Input; research §1] Pass: the two Core files were compiled at plan in a scratch copy (131
  declarations, the committed 70 tests green, every model row reproduced; scratch, not evidence) and T-R03G2502-002
  repeats it with the test-side fixture API before any agent drafts.

## Requirement Clarity

- [x] CHK015 Is "minimal" defined as the edit count (ring distance on the normal and free rings, line distance on the
  offset), ties to fewer changed entries, then the first vector in odometer order, with a worked tie (`tight`:
  `12/0/1` kept, `12/0/0` also solves)? [Clarity, Spec Q3, FR-R03G2502-003, US1 scenario 2] Pass. Evidence: command
  exit (`tightKeepsTheNearerOfTwoSolutions`).
- [x] CHK016 Is the oracle agreement scoped exactly: the edit count equals the breadth-first distance in general, while
  equal targets are only an observation on the 18 test levels, the tie rules of solver and oracle being different?
  [Clarity, Spec FR-R03G2502-003, Q14, SC-R03G2502-001; contract solver test 5] Corrected at checklist (F1): Q14 read
  "asserting that the breadth-first edit distance and target equal the solver's" and FR-003 was silent on targets,
  while contract test 5 calls equal targets "an observation, not a rule". FR-003 now states that the targets need not
  agree (the walk tests goals at discovery in `moves` order, `PuzzleShortestPath.swift:42 … 46` doc; the solver keeps
  fewer changed entries) with a two-solution illustration, and Q14 scopes the target to these levels. Evidence:
  command exit (`witnessEditsEqualTheBreadthFirstDistance`).
- [x] CHK017 Is the default budget 20,000 derived from the 10,885-node bound (1 + 6 + 42 + 252 + 1,512 + 9,072 for
  R = 3 with three free rings; worst found 3,145) with the rejected alternatives (11,000; 40,000) recorded, and is a
  later change of `maxRings`, `turnCount` or `normalCount` caught? [Clarity, Spec Q4, Q15, FR-R03G2502-005, §Budget
  versus levels; Plan §Pre-mortem residual risk] Pass: the sum recomputed; constants at `GeodeLocksmithLevel.swift:172`,
  `:174`, `:176` re-read. Evidence: command exit (`defaultBudgetDecidesEveryLevel`: the bound computed in a loop).
- [x] CHK018 Is the budget rule exact: work = visited nodes, `undecided(work:)` when node budget + 1 would be visited,
  the whole search run even when the start solves, 52 boundaries (W − 1 and W on all 26 levels)? [Clarity, Spec Q4,
  US2 scenario 1, SC-R03G2502-003] Pass: 26 · 2 = 52, as the model's boundary section. Evidence: command exit
  (`budgetBoundaries`).
- [x] CHK019 Is the board rule exact (R turns each 0 … 5, every locked ring at its stored turn, a normal 0 … 5, an
  offset −R … R; a locked index outside the level giving false, never a trap; analyze A3) with the refusal order
  (budget, then board, both before any node) and reason code `r3-g25.solver`, and is "no input traps" grounded in
  the unchecked state and the tolerant geode? [Clarity, Spec Q8, FR-R03G2502-007, -011; Plan §Fail-closed paths;
  data-model §Board] Pass: `GeodeLocksmithLevel.swift:88 … 93` and `GeodeLocksmithGeode.swift:21 … 25` cited;
  `isWellFormed` `:395` re-read as internal. Evidence: command exit (`refusalsCarryTheSolverReason`,
  `boardRuleAcceptsBoardsAndRefusesTheRest`).
- [x] CHK020 Is the RECORD rule unambiguous: the non-failing helper `replayDigestIsPinned` prints `RECORD
  replay-digest <hex>`, never `checkPin` (Issue at `GeodeLocksmithTestFixtures.swift:34`, re-read), pin line `static
  let pinnedReplayDigest: String = "RECORD"`, written in only after two agreeing exit-0 host runs matched by
  `^RECORD replay-digest [0-9a-f]{64}$` and `^PROBE replay-digest [0-9a-f]{64}$`, a differing model value traced,
  never re-pinned silently? [Clarity, Spec §Lessons, §Assumptions; Plan §The RECORD rule, rows 11 … 13; research S9;
  contract replay test 12] Pass: the helper's extra `RECORD replay-digest-model` line cannot match the first pattern.
  Evidence: command exit (`host-core`, `host-core-r2`, `host-core-r3`).
- [x] CHK021 Are the absence checks executable with the right exit status: `pin-set`, `no-private-search`,
  `no-judgement-memo` as `git grep --no-index -L`, exit 0 with the file listed exactly when the pattern is absent,
  comments included, the BSD `grep -L` inversion named and the basic-regex reading of `(`, `+` and `.` stated?
  [Clarity, Spec §Lessons; Plan §Absence checks, rows 6, 7, 25; research S15] Pass. Evidence: command exit (`pin-set`,
  `no-private-search`, `no-judgement-memo`).
- [x] CHK022 Does `no-private-search` ban the keeper too (`-e 'CheapestSolution('`) so one check covers FR-001's whole
  text ban, with the same argv in spec and plan? [Clarity, Spec §Exit gates; Plan row 6, argv block] Pass: the four
  patterns and two paths are identical in both tables and the argv list.
- [x] CHK023 Is the contrast defined by the puzzle's fixed move order and `physicalJudge` (`missing` or `excess`), nil
  with one meaning, at most 10 judgements and not counted as work? [Clarity, Spec Q6, FR-R03G2502-008; Plan §Call and
  data flow step 7; research S6] Pass: "at most 2 · 3 + 2 + 2 = 10 moves" at `GeodeLocksmithPuzzle.swift:39 … 40`
  re-read. Evidence: command exit (`everyContrastEqualsItsRow`).
- [x] CHK024 Is the witness edit order fixed (the shared `RingTurns.steps` order: the normal, the offset, then each free
  ring inside out; a ring at exactly three steps turns +1) and is every listed order shown legal? [Clarity, Spec Q3,
  Q16, FR-R03G2502-004; research S4] Pass: the tie rule is in the `steps` doc, `RingTurns.swift:197 … 201`, re-read.
  Evidence: command exit (`witnessesAreLegalEditsAndReplay`, `theOffsetIsALine`).
- [x] CHK025 Does every edit list in the spec follow that order? [Clarity, Spec §Counterexamples 3; contract solver test
  14; Plan §Pre-mortem; research §1] Corrected at checklist (F8): counterexample 3 listed the lock-blind witness as
  "g1+, cut+, cut+" (a breadth-first path), while the contract, the plan and the plan-time compile give the solver's
  order cut+, cut+, g1+; the spec now lists it in the shared steps' order.
- [x] CHK026 Are decisions cited by their recorded ids, and is no open point left pending? [Clarity, Spec §Assumptions,
  §Open points for clarify] Corrected at checklist (F7): §Assumptions still said "three open points go to clarify"
  while §Open points reads "None"; it now says they were settled by clarify Q15 … Q17.

## Requirement Consistency

- [x] CHK027 Do the default (20,000) and maximum (100,000,000) budgets, the certificate limit (65,536), the node bound
  (10,885), the certificate bound (9,072) and the variable bound (5) agree across spec, plan, data model, research and
  contract? [Consistency, Spec Q4, Q5, Q9, §Limits; Plan §Summary; research S5; contract] Pass.
- [x] CHK028 Are the model rows internally consistent: entries = dead ends + solutions on all 26; works 6,428 together
  (seeded 1,812); certificates 5,351 entries; 41 solving states; 79,806 states over the free coordinates (13 levels of
  1,080, 4 of 180, 7 of 9,072, 1 of 1,512, 1 of 30); worst work = 1 + 6 + 42 + 12 · (6 + 36 + 216) = 3,145?
  [Consistency, Spec §Model predictions, SC-R03G2502-001, -002; data-model §Model levels] Pass: recomputed by
  arithmetic on 2026-12-26.
- [x] CHK029 Do the seeded rows agree with their data and quota: 3 unsolvable (sd-09, -10, -11, flagged) / 3 unique
  (sd-01, -03, -12) / 6 several; every witness edit on a free ring given the lock list (sd-04 g3 and sd-08 g1 locked
  are never turned)? [Consistency, Spec §Seeded small levels; contract solver test 3] Pass: checked row by row against
  the model's output.
- [x] CHK030 Does the set of 11 contrast-commit levels recount from its rule (witness edits + 1 ≤ budget, not
  flagged): fx-small, solo, locked, plain, deep, wide, sd-04, sd-05, sd-06, sd-07, sd-12, with tight, cx-short,
  cx-flag, sd-01, sd-02, sd-03 and sd-08 excluded? [Consistency, Spec SC-R03G2502-005; contract replay test 3] Pass:
  recounted 2026-12-26.
- [x] CHK031 Is the `PuzzleValidator` agreement scoped the same in FR-012, SC-007 and the contract (9 unique unflagged
  levels that fit: fx-small, solo, locked, plain, deep, wide, sd-01, sd-03, sd-12; cx-short and cx-flag excluded)?
  [Consistency, Spec FR-R03G2502-012, SC-R03G2502-007; contract replay test 15] Pass.
- [x] CHK032 A2: are the validator's explored counts given one status? [Consistency, Spec §Model predictions
  "Validator (asserted, amendment A2)", A2; Plan §Deterministic fixture format; contract replay test 15] Pass: asserted
  directly in all three (671 … 7,315, as the model).
- [x] CHK033 A1: is the refusal count one number (10 of 10 in SC-003, the model's refusal section and contract solver
  test 19; User Story 2 scenario 2 naming 9 because it leaves out the combined budget-first case)? [Consistency, Spec
  A1, SC-R03G2502-003, US2 scenario 2; Plan §Spec amendments A1] Pass.
- [x] CHK034 Is documented-decls one number everywhere: 31 public first lines, 29 new after `reasonCode` and
  `maxBudget` collapse, 102 → 131, 0 undocumented, kept apart from the VisualCore baseline? [Consistency, Spec
  §Lessons, SC-R03G2502-009; Plan §Public API, rows 3, 8; contract] Pass: 31 lines recounted in the contract;
  `GeodeLocksmithLevel.swift:85` and `:180` re-read. Evidence: command exit (`documented-decls-before`,
  `documented-decls`).
- [x] CHK035 Does the `api` expectation hold against the committed baseline and against foreign commits that may land
  first? [Consistency, Spec §Lessons, §Exit gates `api`; Plan row 15; quickstart §4; research §Tuning] Corrected at
  checklist (F5): 6516 holds at HEAD (`docs/api/visualcore-public-api.txt`: 6,517 lines with the header, last changed
  in `d03dc8474`), but R03-G18-04's plan (`bf7a7a14a`) proposes a `LatticeLayout` lift in VisualCoreScenes; the plan
  already named such a foreign move in the tick, while spec, quickstart and research expected a fixed 6516. All four
  now state "no line added by this gate; 6516 at `561d3e0fe` or a foreign commit's move named in the tick". Evidence:
  command exit (`api`).
- [x] CHK036 Do the spec's §Exit gates and the plan's §Compile and test plan name the same 26 planned checks with the
  same argv, the placeholders resolved (`baseline-head` from `4012a4f6b`, `vc-unchanged` from `f5bdd1908`) and
  `reference-1`/`-2` conditional in both? [Consistency, Spec §Exit gates; Plan rows 1 … 26, §Conditional run-checks;
  quickstart §5] Pass: 26 in both, counted 2026-12-26; `git diff --stat 4012a4f6b HEAD` over the guarded paths is
  still empty at `c1284af60`.
- [x] CHK037 Do the test counts agree (R03-G25-01's 70 in 5 suites, 12 + 17 + 16 + 19 + 6, matching the committed
  `@Test` counts; new 30 + 16 + 4 = 50 in 3 suites; 120 in 8) everywhere? [Consistency, Spec §Lessons, §Proposed
  files; Plan §Testing, §Source Code; contract §Tests; quickstart §3] Corrected at checklist (F2): spec §Lessons said
  "about 55 small solver tests"; it now says 50 in 3 suites (30 + 16 + 4). The `@Test` counts were re-read.
- [x] CHK038 Are `g2501-unchanged` (the ten R03-G25-01 files at `a59f998c5`, the module's last commit, re-read) and
  the scoped `vc-unchanged` (VisualCoreMath, VisualCoreParameters, VisualCoreSimulation and their three test targets)
  written with the same paths in spec, plan and research? [Consistency, FR-R03G2502-013, SC-R03G2502-008; Plan rows 5,
  16; research S13] Pass: R03-G18-04's planned lift lies in VisualCoreScenes, outside the scope. Evidence: source hash
  (`g2501-unchanged`, `vc-unchanged`).
- [x] CHK039 Do the spec's and the plan's cannot-fire tables hold the same 11 rows with the same owning tests, each test
  present in the contract's suite lists with its agent? [Consistency, Spec §Impossible states; Plan §Reasons that
  cannot fire; contract §Tests] Pass: rows 1 … 6, 8, 10 and 11 owned by solver tests 24, 6, 25, 18, 27, 28, 7, 26, 5
  (agent C); rows 7 and 9 by replay tests 3 and 6 (agent D).
- [x] CHK040 Does each cannot-fire row's owning test assert that row's claim with a named test? [Consistency, Plan
  §Reasons that cannot fire, Assertion column; contract solver tests 24 … 28, replay tests 3, 6] Pass: the plan's
  column states each assertion (row 7: on each of the 18 contrasts the reason equals `physicalJudge` and is neither
  `solved` nor `impossible`), so the contract's bare names for tests 24 … 27 are backed. Evidence: command exit
  (`host-core-r3`: the eleven assertions).

## Acceptance Criteria Quality

- [x] CHK041 Is every success criterion a countable outcome with its **Evidence** named? [Measurability,
  SC-R03G2502-001 … 010] Pass: ten criteria, each with counts and a named oracle or run-check.
- [x] CHK042 Does the spec hold every value the model table asserts (verdict, edits, changed, solutions, work,
  entries, dead ends per constraint, start, start judgement, target, contrast) for all 26 levels? [Measurability, Spec
  SC-R03G2502-001, -005, §Seeded small levels; contract `GeodeLocksmithModelRow`, solver test 2] Corrected at
  checklist (F9): the seeded table gave no dead ends or contrasts for the 9 solvable seeded levels and the spec gave
  no start judgement for 25 levels (fx-small's only in User Story 1); the seeded rows now carry them and a paragraph
  lists every start state and judgement, copied from the model's output (no model value changed).
- [x] CHK043 Are the 10 refusals and 3 accepted boundary requests exact (budgets 0 and 100,000,001; budget 0 with a
  1-turn start; 1 turn, 3 turns, turn 6, turn −1, normal 6, offset 3; `01/2/0` on locked; accepted `10/2/0` on locked,
  budget 1, budget 100,000,000)? [Measurability, Spec §Refusals, SC-R03G2502-003; contract solver test 19] Pass:
  3 + 7 = 10, as the model. Evidence: command exit (`refusalsCarryTheSolverReason`).
- [x] CHK044 Are the 7 tampered certificates and the wrong domain-size list tied to exact errors, with the entries
  described (entry 0 the dead end `0,0`, entry 5 `0,4,1`, entry 8 the full-vector dead end `0,4,4,0`, entry 50 the
  solution `2,3,4,3`)? [Measurability, Spec US3 scenario 3, §Tampered certificates, SC-R03G2502-004; contract replay
  test 2] Pass: all eight match the model. Evidence: independent replay proof; command exit
  (`tamperedFxSmallCertificatesAreRefused`).
- [x] CHK045 Is the replay criterion tied to a pinned value on 3 runtimes under the RECORD rule, with one changed action
  (action 15 → g1−, `39a9eed1…`), the empty list (`157f6a5d…`) and the witness digest (`26fc2c3c…`, 4 actions)
  checked as chains and printed, not pinned? [Measurability, Spec US5, SC-R03G2502-006; contract replay tests 5,
  12 … 14] Pass. Evidence: command exit (`host-core` ×3, `pin-set`); simulator xcresult (`core-27`, `core-26`).
- [x] CHK046 Are the 29 R03-G25-01 pins counted with their files and lines (10 fingerprints, 3 readout hashes, 10
  judgement digests, 4 search pins, the play chain, the explored count 260) and required unchanged? [Measurability,
  Spec §Lessons, FR-R03G2502-013, SC-R03G2502-008] Pass: 10 + 3 + 10 + 4 + 1 + 1 = 29, each line range re-read.
  Evidence: command exit (`host-core`); source hash (`g2501-unchanged`).

## Scenario and Edge Case Coverage

- [x] CHK047 Are the three counterexamples given with data, fingerprints and exact outputs (cx-cleave
  `unsolvable(work: 97)`, 80 entries against a 1,080-state walk, 120 states `excess`; cx-short 4 edits against budget 3
  with `budgetExhausted` and `failedCommit:missing:2.-1` at `42/2/1`, and sd-08's unit-cost trap; cx-pinned
  `unsolvable(work: 37)` over 30 states and its opposite cx-flag, `contradictsFlag` true, `verify` false, a
  `judge`-based search finding 0)? [Coverage, Spec §Counterexamples 1 … 3; contract solver tests 12 … 16, replay tests
  8, 9] Pass: `physicalJudge` tests missing before excess (doc at `GeodeLocksmithGeode.swift:142 … 150`), so the 120
  excess states are those holding both target cells. Evidence: command exit; independent replay proof.
- [x] CHK048 Do the edge cases reach the input range's boundaries (trivial start, ties, a ring at half a turn, the
  fewest variables 2 on cx-pinned, the offset at ±R on wide and sd-04, a flagged level that solves, a witness past
  the level budget, the largest space and the worst work on `r03-g25-worst`, budget 40)? [Coverage, Spec §Edge Cases,
  §Input schema] Pass: no valid level has fewer than 2 variables (the normal and the offset are always free).
- [x] CHK049 Is the claim that no `stranded` case exists argued and asserted (product of 6-cycles and a path, every
  state within 3 + 2R + 3 · free ≤ 18 edits)? [Coverage, Spec Overrides "Why no stranded result", §Impossible states
  row 2, SC-R03G2502-002] Pass. Evidence: command exit (`everyStateIsReachable`: 79,806 states).

## Non-Functional Requirements

- [x] CHK050 Determinism and pseudorandom data: are random sources, clocks and floating point excluded from the solver,
  checkers and replay, the probe's printed times named as the one clock, and the 12 seeded levels drawn only by the
  model (seed 2502, `GeodeLocksmithLCG`, 17 draws; worst from seed 25021, scan seed 25022) and held as literals?
  [Non-functional, Spec §Nonfunctional guardrails, §Seeded small levels; Plan §Constraints] Corrected at checklist
  (F3, first part): the spec banned "wall clock" without the probe exception the plan and contract state; it now names
  `ContinuousClock` in the probe suite as the one clock. Evidence: command exit on the host and simulator xcresult on
  both runtimes (one pinned digest).
- [x] CHK051 A3: are the oracles' counts shown independent of Swift's per-process hash seed for both oracles?
  [Non-functional, Spec §Nonfunctional guardrails, A3; Plan §Spec amendments A3] Corrected at checklist (F4): A3 cited
  only `PuzzleShortestPath.swift:117 … 118` (re-read) while it also covers the validator's explored counts; spec and
  plan now cite `PuzzleValidator.swift:73` (re-read: a dictionary for lookup, states kept in a discovery-ordered
  array).
- [x] CHK052 A4: memory: is the bound one statement with its method (prefix of at most 5 entries; certificate of at
  most 9,072 entries of at most 5 `Int`, about 100 bytes each, under 1 MB; no visited set; oracle under 1 MB) and
  nothing measured? [Non-functional, Spec §Nonfunctional guardrails, A4; Plan §Memory budget] Pass: "Bounded by
  arithmetic, not measured" in both; 9,072 · 100 B < 1 MB. Evidence: arithmetic now; signed device samples later.
- [x] CHK053 Performance: are the work bounds, the per-class 30 s line (read from the logs, never asserted), the
  heaviest new test (the sweeps, about 6 s alone) and the split rule for a class above 30 s stated in the spec as in
  plan and research? [Non-functional, Spec §Nonfunctional guardrails Time; Plan §Performance Goals, §Conditional
  run-checks; research §Measurements] Corrected at checklist (F3, second part): the spec said the class time is
  "measured as a probe" (no probe line measures a class) and gave no split rule; it now names the source, the probe
  lines and the split into a new suite with the next free `host-core-rN`. Evidence: command exit (`probe`:
  `fx-small-ms`, `deep-ms`, `worst-ms`, printed, not asserted).
- [x] CHK054 CI group a: are the baseline (379.7 s, `R03-G23-02.ci-mirror-a`), the lines (540 s limit, 432 s warning,
  459 s move under R03-G17-04's rule), the estimate and the one `ci-mirror-a` run on the final tree stated
  consistently? [Non-functional, Spec §Lessons, Q17, FR-R03G2502-014, SC-R03G2502-010; Plan §CI group timing, row 19;
  research S12; quickstart §5] Corrected at checklist (F2): the spec estimated the new suites at "a few seconds" while
  plan and research estimate 5 … 10 s for this bundle plus R03-G24-02's 5 … 15 s, group a about 390 … 405 s; the spec
  now gives that estimate. 379.666 s and exit 0 re-read from the check record; the 8-name filter at `ci.yml:296`, the
  job limit at `:286`. Evidence: command exit (`ci-mirror-a`, `ci-read`) with measured time.
- [x] CHK055 Is the reference regression conditional in every artifact with an unambiguous trigger? [Non-functional,
  Spec §Lessons, §Exit gates; Plan Constitution II-a, §Conditional run-checks; research S14; quickstart §5] Corrected
  at checklist (F6): "only if a VisualCore file changes" could fire on R03-G18-04's planned VisualCoreScenes lift,
  whose own plan runs `reference-1` and `-2`; all five places now say "only if this gate changes a VisualCore file",
  another gate's change carrying its own regression.
- [x] CHK056 Are the runtimes and test discipline specified: `sim-27.2` (interface evidence) and `sim-26.5` by runtime,
  a parallel pair after `pgrep -fl xcodebuild`, no app test, UI test or audit, no XcodeGen change, each host run in
  its own call under 540 s, no edit while one compiles, no soak or long replay? [Non-functional, Spec §Exit gates,
  §Lessons; Plan §Simulator matrix, §Host SwiftPM commands, §XcodeGen] Pass. Evidence: simulator xcresult
  (`r03-g25-02-core-27`, `-core-26`).

## Surfaces out of scope (stated, not omitted)

- [x] CHK057 GLSL ES 3.00, render evidence, UX and accessibility: does the spec state explicitly that this CPU solver
  gate has no shader, GLSL, renderer, screenshot, touch or accessibility surface, with the owning gates (captures from
  R03-G25-04 and -05, wording and VoiceOver in R03-G25-07's hints, audits at the device campaign) and the machine-text
  form of the contrast reason? [Non-functional, Spec §UI behaviour, §Code-only art acceptance; Plan Constitution I,
  VII, XIII, §Context lifecycle] Pass: "No shader, touch or accessibility surface exists here", "this feature draws
  nothing", "nothing touches GL, EGL, ANGLE or GLSL"; the pre-mortem binds the later scene to `key` and the witness.
- [x] CHK058 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (no
  network, stored data, analytics, advertising, tracking or SDK; R03-G25 premium through the shared purchase
  controller, UA-F08, nothing unlocked or gated; original code over textbook enumeration with refutation, no
  third-party source or asset; provenance round3.md lines 26663–27727)? [Non-functional, Spec Overrides Packaging,
  §Nonfunctional guardrails, §Assumptions; Plan Constitution VIII, X, XI, XII] Pass.
- [x] CHK059 Devices: is every device install, launch or test deferred to after ImplementationLock-100 (`guard-device`,
  then D1 → D2 → D3), with device-only and owner-only items stated as none? [Non-functional, Spec Overrides
  "Superseded parts"; Plan §Device automation, Constitution V] Pass. Evidence: later signed device sample only.

## Evidence types

- [x] CHK060 Exact command exit: is every property tied to a named run-check with argv as an argument list (no `bash
  -c`, `python3 -c` or pipe) and an expected exit or printed line? [Evidence, Spec §Exit gates; Plan §Compile and test
  plan] Pass: 26 rows, each with an expected result; the `|` inside a `--filter` value is one argument.
- [x] CHK061 Independent replay proof: is the oracle independent and reproducible (the g2502 model written from the
  committed sources, never importing repository code, reproducing all 29 pins before predicting; prediction digest
  `b0d6decd…` from two agreeing runs; the tests' plain enumeration through `GeodeLocksmithPlain`, the
  `PuzzleShortestPath` oracle, the shared certificate checker, `PuzzleValidator`), with predictions marked as
  predictions and a disagreement traced? [Evidence, Spec §Model predictions, §Assumptions; Plan Input, §Deterministic
  fixture format; research §Model] Pass: the model output's last line is that digest and its second line "pins 29
  reproduced 29".
- [x] CHK062 Source hash: are the byte-identity checks named with their base commits (`baseline` and
  `g2501-unchanged` at `a59f998c5`, `baseline-head` at `4012a4f6b`, `vc-unchanged` at `f5bdd1908`)? [Evidence, Plan
  rows 1, 2, 5, 16; research §0] Pass.
- [x] CHK063 Simulator xcresult and device samples: are the package runs `core-27` and `core-26` named with their
  result bundles, the bundles kept out of git, simulator results never device evidence, and signed device samples
  deferred to after ImplementationLock-100? [Evidence, Spec §Exit gates; Plan §Simulator matrix, §Device automation]
  Corrected at checklist (F10): the bundles were named but neither their exclusion from git (CLAUDE.md rule 11) nor
  "never device evidence" (rule 9) was stated; spec §Exit gates and plan §Simulator matrix now say both.

## Notes

- 63 items, all checked: 51 pass as written and 12 name corrections (CHK016, CHK025, CHK026, CHK035, CHK037, CHK042,
  CHK050, CHK051, CHK053, CHK054, CHK055, CHK063; CHK037 and CHK054 share F2, CHK050 and CHK053 share F3). Fixes:
  F1 oracle target scope (spec FR-003, Q14); F2 test count and CI estimate (spec §Lessons); F3 clock exception and
  class-time rule (spec §Nonfunctional guardrails); F4 validator hash-seed citation (spec guardrail, plan A3); F5 `api`
  count against foreign commits (spec §Lessons and §Exit gates, research §Tuning, quickstart §4); F6 reference trigger
  "this gate" (spec §Lessons and §Exit gates, plan II-a and §Conditional run-checks, research S14, quickstart §5); F7
  open points settled (spec §Assumptions); F8 counterexample 3 edit order (spec); F9 seeded dead ends, contrasts and
  start judgements (spec §Model predictions); F10 result bundles and device evidence (spec §Exit gates, plan
  §Simulator matrix). data-model.md and contracts/solver.md needed no change. No model value changed; the prediction
  digest stays `b0d6decd…`.
- Outside this step's files: `checklists/requirements.md` (owned by specify and clarify) still counts "9 refusals"
  under Success criteria; amendment A1 made it 10.
- All 63 items carry at least one reference to spec, plan, research, data model, contract or quickstart (100 % traced).
- `/speckit-implement` reads this checklist's state and does not modify its markers.
