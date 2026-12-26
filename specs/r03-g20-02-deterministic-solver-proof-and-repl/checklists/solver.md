# Requirements Quality Checklist: R03-G20-02 — Time-Lock Labyrinth solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G20-02: completeness, clarity and consistency of the two
VisualCoreSimulation lifts (`BlockJudgementMemo`, `BinaryBlockSearch`) and the Pendulum Timeglass migration onto them;
the slot search, its periodic whole-loop memo and soundness of pruning; witness minimality and order; the certificate
and its independent checker; the contrast and its skip rule; board and refusal order; budgets, `undecided` and the
absent `stranded` result; the replay digest and its RECORD pin; the three counterexamples; `r03-g20-fx-b2` and
`r03-g20-wide`; reasons that cannot fire; determinism, memory, performance and the CI group c budget; GLSL, UI and
accessibility (out of scope); licensing, paid content, privacy and no advertising; testing and evidence.

**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation; where an item failed, the specification was corrected first and the correction
is named in the item. A checked box is never evidence of a property: each property is proven by an exact command exit
in quickstart.md and its run-check record. Evidence types of this gate: command exit (host `swift test`, the scans,
the `git diff` checks, and the simulator package runs `core-27`, `core-26`, `vc-27`, `vc-26`, counted by their
run-check exit); independent replay proof (plain enumeration of every pattern set, independent breadth-first count,
the shared certificate checker, `PuzzleValidator`, the independent g2002 model and its prediction digest); source hash
(the R03-G20-01 and R03-G19-02 pins, the byte-identical Pendulum Timeglass tests). Later-gate evidence, named and not
claimed here: app or UI xcresult bundles (X-R03-G20 and the scene gates), final render screenshots (R03-G20-04/05) and
signed device samples (the device campaign after ImplementationLock-100).

## Requirement Completeness

- [x] CHK001 Is `BlockJudgementMemo`'s behaviour fully specified: depth c = prefix length / block size, one kept
  (key, judgement) pair per depth 0 … blocks − 1, a full vector judged and never kept, `runs` and `keptCount`
  observable? [Completeness, Spec §Clarifications Q13, C2, FR-R03G2002-013, Key Entities] Evidence: command exit
  (`host-vc`).
- [x] CHK002 Is `BinaryBlockSearch.run`'s contract complete: blocks · blockSize entries of size 2, `wraps` all false,
  the shared `CheapestDialSearch.run` over the caller's `violated`, the shared refusals rethrown unchanged in their
  order (`variables(65)` for 13 blocks of 5, `budget(0)`), each step (e, ±1) mapped to `BlockToggle(block: e /
  blockSize, slot: e % blockSize, opens:)` with its ±1 guard? [Completeness, Spec C1, FR-R03G2002-013] Evidence:
  command exit (`host-vc`, `vc-27`, `vc-26`).
- [x] CHK003 Are the lift boundary and its rejected alternatives recorded: what stays in each game (board rule, start
  read, block → gate or pendulum id, decoding, physical re-judgement, contrast, result types, refusal mapping) and why
  the memo-only lift, the generic whole solver, the memo folded into the glue, a stored closure and a "judge by blocks"
  parameter were rejected? [Completeness, Spec C1, C2, Q13]
- [x] CHK004 Is the Pendulum Timeglass migration's scope stated: `TimeglassJudgementMemo` keeps its name,
  `init(level:)`, `judge(_:)`, `runs` and `keptCount` as a thin wrapper; `searched` calls `BinaryBlockSearch.run`; the
  public API is unchanged? [Completeness, Spec C3, FR-R03G2002-013, §Proposed files]
- [x] CHK005 Is the install window specified for every compile of `Packages/ExperiencesRound03`, which compiles
  VisualCoreSimulation and so the lift sources, not only for the Pendulum Timeglass file? [Corrected 2026-12-25:
  §Lessons applied up front gains "Install window" (lift sources, their tests and baseline lines installed together,
  only while no chain compiles the package, `pgrep` empty; the Pendulum Timeglass edit after `4d8d3413e`); C3 had
  named only the Pendulum Timeglass edit against an R03-G19-03 chain] Evidence: process list empty at install,
  then command exit (`build`).
- [x] CHK006 Are the search entries, their values and their count named exactly (per free gate in index order, per
  slot 0 ..< loop, 2 values; 1 … 6 free gates and loop 2 … 8 give 2 … 48 entries, below `ProductSearch.maxVariables`
  64; memo keys at most (F − 1) · loop = 40), with the start read from a board? [Completeness, Spec Q1, Canonical
  overrides, §Nonfunctional guardrails] Evidence: command exit (`host-core`).
- [x] CHK007 Is the prefix rule stated: a branch ends only where `firstViolation` reports a decided failure, the root
  judged too, a gate judged only once its whole loop is in the prefix, and a full prefix nil exactly when
  `physicalJudge` is `escaped`? [Completeness, Spec Q2, FR-R03G2002-002, Edge Cases] Evidence: independent replay
  proof (plain enumeration agrees on every full vector of the 31 small levels).
- [x] CHK008 Is every result kind defined with its order (shared refusal → `.budget` or `undecided(work: 0)`,
  unfinished → `undecided`, no solution → `unsolvable`, failed re-judgement → `undecided`, cost 0 → `trivial`, else
  `solved`), and is the absence of a `stranded` result argued? [Completeness, Spec Q7, FR-R03G2002-006, §Why not a
  breadth-first walk] Evidence: command exit; independent replay proof (breadth-first reach of 2^entries boards).
- [x] CHK009 Is the content of a witness fully listed (target, moves, changed entries, solution count, work,
  contrast, certificate, flag contradiction) with `moveCount` and `isUnique`? [Completeness, Spec Q9,
  FR-R03G2002-006, Key Entities] Pass: the eight fields and two computed values agree with data-model.md and
  contracts/solver.md.
- [x] CHK010 Are the replay digest's inputs (the play's fingerprint: level fingerprint, patterns line, edits, outcome;
  not the tick), its form (n + 1 fingerprints through `PuzzleReplay` and `FingerprintChain`, SHA-256 lowercase hex,
  refused actions included) and the 21 pinned actions with each expected outcome specified? [Completeness, Spec Q11,
  FR-R03G2002-010, §Model predictions replay list] Evidence: command exit (`host-core`, `core-27`, `core-26`).
- [x] CHK011 Is the `lockedGate` refusal, which fx-small cannot show, covered by its own check (`r03-g20-locked`,
  toggle g1 slot 0 at tick 0, cue `lockGate`, fingerprint unchanged)? [Coverage, Spec Q11, SC-R03G2002-006]
  Evidence: command exit.
- [x] CHK012 Are the witness actions (toggle i at tick i + 1, commit at n + 1) and the R03-F07 parts (moves, move
  count, work) named? [Completeness, Spec Q10, FR-R03G2002-009, FR-R03G2002-012] Evidence: independent replay proof
  (the play replays every witness within its budget to `solved`).

## Requirement Clarity

- [x] CHK013 Is the judge closure's form unambiguous: passed on every call as a non-escaping closure, never stored,
  the same deterministic judge for one memo as a documented precondition, so the memo is a plain `Sendable`,
  `Equatable` value of integers? [Clarity, Spec C2, §Input schema `judge`]
- [x] CHK014 Are the lifts' input ranges stated as degrade-never-trap: memo `blockSize` < 1 keeps nothing and judges
  every call, `blocks` < 0 counts as 0, depths ≥ min(blocks, 64) are not kept; block search nil before any work for
  `blockSize` < 1, `blocks` < 0, an overflowing product, a wrong start length or a value outside {0, 1}?
  [Corrected 2026-12-25: §Input schema had "`blocks` ≥ 0, `blockSize` ≥ 1", which read as a precondition and
  disagreed with plan §Fail-closed paths and the contract; the row now states the degradation and FR-R03G2002-013
  says neither lift may trap] Evidence: command exit (memo `blocks` 0 and `blockSize` 0 cases; two malformed starts nil
  with the judge never called).
- [x] CHK015 Is `BinaryBlockOutcome`'s missing `Equatable` stated with its reason? [Corrected 2026-12-25: Key
  Entities "Binary block search" now says the outcome carries `CheapestDialOutcome` unchanged, which is not
  `Equatable` (tuple steps), so tests compare fields; research S2 and the contract already said so]
- [x] CHK016 Is the synthetic judge of the lift tests defined exactly enough to reproduce every predicted value
  (whole blocks only: 0 when a decided block is all 0, 1 when two neighbouring decided blocks are equal)?
  [Clarity, Spec C1, SC-R03G2002-009] Evidence: independent replay proof (`lift.py`, `blocklift.py`).
- [x] CHK017 Is the periodic memo argued from the committed rules: P = lcm(loop, 4A₀, …), the fixed levels' P (8, 4,
  12, 24) and the bound 336, the judgement changing only at whole loops, and the per-tick (route index, t mod P) memo
  rejected because P can exceed the horizon (cx-after: 24 against 10)? [Clarity, Spec Q12, Canonical overrides]
- [x] CHK018 Is "minimal" defined as the toggle count (entries that differ from the start), with ties to the first
  vector in odometer order and a worked tie (`r03-g20-pair`: 5 solutions, kept g0 s1, g1 s0)? [Clarity, Spec Q3,
  FR-R03G2002-003, Edge Cases] Evidence: independent replay proof (breadth-first count).
- [x] CHK019 Is the toggle listing order defined (free gate ascending, slot ascending; `BlockToggle(b, s)` becomes
  `LabyrinthToggle(gate: freeGates[b], slot: s)`), with fx-small's g0 s3, g1 s0, g2 s2 equal to R03-G20-01's play
  witness? [Clarity, Spec Q4, FR-R03G2002-004] Evidence: command exit.
- [x] CHK020 Is the contrast defined by the puzzle's fixed move order and `physicalJudge` (the first toggle whose
  patterns do not escape, reason `caught:<t>:<j>` or `stranded`), with nil given one meaning (every toggle still
  escapes) and the cost not counted as work? [Clarity, Spec Q6, FR-R03G2002-008]
- [x] CHK021 Is the certificate checker's judgement specified as an independent path: dead ends by `violates`,
  solutions by `patterns` existing and `physicalJudge` `escaped`, never the solver or `judge`, domain sizes checked
  before any entry? [Clarity, Spec Q5, Key Entities, SC-R03G2002-004] Evidence: independent replay proof (the
  shared checker).
- [x] CHK022 Are the board rule's three conditions and the refusal order (budget, then board, both before any node)
  written out, with the error kinds `.budget(Int)` and `.start("board")` and reason code `r3-g20.solver`? [Clarity,
  Spec Q8, Q9, FR-R03G2002-007, FR-R03G2002-011] Evidence: command exit.
- [x] CHK023 Is work defined (the root and every single assignment), with default and maximum budgets in nodes and the
  contrast and re-judgement outside it? [Clarity, Spec Q7, FR-R03G2002-005]

## Requirement Consistency

- [x] CHK024 Do the default (4,000,000) and maximum (100,000,000) budgets and the certificate limit (65,536) agree
  across spec, plan, data model and contract? [Consistency, Spec Q9, §Replay … Limits]
- [x] CHK025 Are the model rows internally consistent: certificate entries = (work + 1) / 2 on every row (fx-small
  3,076, cx-swap 1, cx-hold 4, cx-after 8, solo 8, pair 13, locked 22, trio 46, tight 4; synthetic 351), and dead ends
  plus solutions = entries (19 + 3,053 + 4; 1 + 29 + 16; 50 + 49 + 252)? [Consistency, Spec §Model predictions]
  Checked by arithmetic on 2026-12-25.
- [x] CHK026 Do the seeded totals recount to the quota (4 unsolvable: sf-02, -03, -06, -11; 4 unique: sf-17 … -20;
  12 several), and the fixed, data-only and seeded levels to 31 (9 + 2 + 20)? [Consistency, Spec §Model predictions,
  SC-R03G2002-001] Checked by count on 2026-12-25.
- [x] CHK027 Do the listed witnesses agree with the move order and cost rule (each target differs from the start in
  exactly the listed toggles, in entry order; locked from `000|011|000` to `001|011|010` by g0 s2, g2 s1)?
  [Consistency, Spec §Model predictions, FR-R03G2002-003/004]
- [x] CHK028 Is the judgement the same physical one in the search, the re-judgement, the checker and the plain
  enumeration, with `certifiedImpossible` and `judge` used only by the play? [Consistency, Spec Q2, Q5,
  FR-R03G2002-009, Counterexample 2]
- [x] CHK029 Is the `PuzzleValidator` agreement scoped the same in Q3, FR-R03G2002-012 and SC-R03G2002-007 (the five
  small unique, unflagged levels whose witness fits)? [Consistency] Pass: cx-flag (flagged) and tight (2 solutions)
  are correctly outside the five.
- [x] CHK030 Is the API baseline growth stated as one number everywhere: 17 distinct lines, none removed, the baseline
  a sorted set in which duplicates collapse (6,493 → 6,510)? [Corrected 2026-12-25: §Lessons "API baseline with the
  source", §Nonfunctional guardrails and SC-R03G2002-009 now give the 17 lines and the dedup note of research S12;
  the spec had said only "the declaration lines"] Evidence: command exit (`api`; `git diff --numstat` 17 / 0).
  The separate Time-Lock Labyrinth scan (31 stubs, 29 new normalized lines, 120 → 149) is the plan's
  `documented-decls`, not the VisualCore baseline.
- [x] CHK031 Do the spec's §Exit gates and plan §Compile and test plan name the same migration checks? [Corrected
  2026-12-25: §Exit gates gain `timeglass-diff` and `timeglass-lines` and point to the plan for the argv of the build,
  probe, scan and CI-read checks; before, the spec named only `timeglass-unchanged`]
- [x] CHK032 Do §Proposed files and the plan's source tree list the same files? [Corrected 2026-12-25: §Proposed files
  now name `TimeLockLabyrinthSolverProbeTests.swift` with `LabyrinthSolverProbeTests`, which FR-R03G2002-010 needs]

## Acceptance Criteria Quality

- [x] CHK033 Is every success criterion a countable outcome with its **Evidence** named and no type or runtime inside
  the outcome? [Measurability, Spec C5, SC-R03G2002-001 … 009]
- [x] CHK034 Are the budget boundaries exact (11: fx-small 1, 6,150, 6,151; trio 90, 91; locked 42, 43; cx-hold 6, 7;
  cx-swap 1; wide 100,000) and the refusals counted (7: budgets 0 and 100,000,001, five non-board starts) with one
  accepted board (`000|011|000` on locked)? [Measurability, SC-R03G2002-003, User Story 2] Evidence: command exit.
- [x] CHK035 Are the six corrupted certificates tied to exact errors (`gap(entry: 5)`, `notSolved(entry: 3)`,
  `notViolated(entry: 41)`, `notViolated(entry: 0)`, entry 1 as a solution `.size`, other domain sizes `.size`)?
  [Measurability, SC-R03G2002-004, User Story 3] Evidence: independent replay proof (the shared checker).
- [x] CHK036 Is the replay criterion tied to a pinned value on 3 runtimes, written only after two agreeing exit-0
  host runs (while it reads "RECORD" a non-failing helper prints it and passes; `pin-set` keeps it out of a sealed
  gate), with a one-action change (action 5 slot 2 → `8e59ec3c…`) and the empty-list chain `b86cad6e…`?
  [Measurability, SC-R03G2002-006, Spec Q11, §Assumptions; wording aligned at analyze 2026-12-25] Evidence: command
  exit (`host-core`, `-r2`, `-r3`, `core-27`, `core-26`, `pin-set`).
- [x] CHK037 Is the "eligible fixture" of the contrast commit test defined (witness toggles + 1 ≤ budget, not
  `certifiedImpossible`) and enumerated (fx-small, cx-after, solo, pair, locked, trio; tight, fx-b2 and cx-flag
  excluded by the rule)? [Clarity, User Story 4, SC-R03G2002-005, §Model predictions]
- [x] CHK038 Is the lift criterion quantified (701 nodes, 401 judge runs against 701 plain, 252 solutions, 351
  certificate entries, 1 toggle; budget 700 unfinished; 0 blocks; 2 nil starts; 2 refusals; at most one kept
  judgement per block depth at every node)? [Measurability, SC-R03G2002-009] Evidence: command exit (`host-vc`).
- [x] CHK039 Are the R03-G20-01 pins counted (20 pins at 11 `checkPin` call sites, ten in one loop) and required
  unchanged? [Measurability, SC-R03G2002-008] Evidence: source hash; command exit.

## Scenario and Edge Case Coverage

- [x] CHK040 Counterexample 1: is the exact output given (fx-small solved in 3 toggles, 4 solutions, work 6,151, 3,076
  entries, contrast g0 s0 `caught:6:0`) and are both wrong solvers it catches named (start-run root: `unsolvable`
  after one node; a partly decided gate read closed: 0 solutions in 273 nodes)? [Coverage, Spec §Counterexamples 1]
- [x] CHK041 Counterexample 2: is `r03-g20-cx-flag` given with its fingerprint `c73ff271…`, 1-toggle witness,
  `contradictsFlag` true and `verify` false, and are its honest twins proven at count 0 (1- and 4-entry
  certificates)? [Coverage, Spec §Counterexamples 2, User Story 3]
- [x] CHK042 Counterexample 3: is the skip rule shown with full data (solo: g0 s0 still `escaped:5`, contrast g0 s1
  `caught:3:0`; pair and locked skip g0 s0 too; sf-04 past the first toggle; sf-12 from `111` none)? [Coverage, Spec
  §Counterexamples 3, User Story 4]
- [x] CHK043 Is `r03-g20-fx-b2` specified as a data-only literal (never a curriculum level) whose 3-toggle witness
  exceeds budget 2, the play refusing the third toggle with `budgetExhausted` and `verify` false, with `tight` as the
  opposite boundary? [Coverage, Spec C4, Edge Cases]
- [x] CHK044 Is `r03-g20-wide` searched only at 100,000 nodes (`undecided(work: 100,000)`, 50,183 timeline runs,
  `PROBE wide-100k-ms`), its default-budget figures (4,000,000 nodes, 2,007,830 runs) model-only and bounded by
  arithmetic (40 times the 100,000-node time), and the default parameter asserted cheaply (fx-small without a budget
  equals budget 4,000,000)? [Coverage, Spec C4, Edge Cases, SC-R03G2002-003] Evidence: command exit (`probe`).
- [x] CHK045 Is every reason that cannot fire recorded with its argument and an assertion (a `stranded` result, a
  failed re-judgement, nil or a non-budget refusal from the shared step, a contrast reason `escaped` or `impossible`,
  a locked-gate witness toggle, `lockedGate` in the fx-small replay)? [Coverage, Spec §Lessons, §Replay … Impossible
  states, Q11] Pass: plan §Reasons that cannot fire extends the list to ten rows, each with an assertion.
- [x] CHK046 Are the fail-closed paths specified (a re-judgement disagreement → `undecided`, never a wrong witness; a
  non-budget shared refusal or a nil outcome → `undecided(work: 0)`; a nil gate id → an empty action list, so `verify`
  false)? [Coverage, Spec §Replay … Impossible states, plan §Fail-closed paths, contract]
- [x] CHK047 Are a start that already escapes (refused at load; `trivial` only from another start: solo from `101`
  with a contrast, sf-12 from `111` without), a locked gate (decided at the root, never toggled) and a traveler held
  before a decided closed gate covered? [Coverage, Edge Cases]

## Non-Functional Requirements

- [x] CHK048 Determinism: are clocks, random sources and floating point excluded, and is the solver a pure function of
  level, start and budget with the same result and certificate on every platform? [Non-functional, §Nonfunctional
  guardrails] Evidence: command exit on the host and both simulators.
- [x] CHK049 Memory: is the bound measurable (one prefix of at most 48 entries, at most six kept judgements with keys
  of at most 40, at most 65,536 certificate entries of about 450 bytes, so under about 30 MB; fx-small's 3,076
  entries the largest tested; no state set)? [Non-functional, §Nonfunctional guardrails, plan §Memory budget]
  Evidence: arithmetic now; signed device samples later.
- [x] CHK050 Performance: is every test class under 30 s locally measured as a probe and never asserted, wide limited
  to 100,000 nodes, and the default-budget cost bounded by arithmetic rather than run? [Non-functional,
  §Nonfunctional guardrails, §Lessons, C4] Evidence: command exit (`probe` prints).
- [x] CHK051 Is the CI group c budget phrased against a current measurement? [Corrected 2026-12-25: §Lessons "CI
  group c" first said the 357.4 s of `R03-G18-03.ci-mirror-c` predated `4d8d3413e`; at analyze it gives the measured
  348.3 s of `R03-G19-03.ci-mirror-c` with the Pendulum Timeglass Compiler, Curriculum and Probe suites, the estimate
  about 368 … 383 s, a warning above 432 s and the group-d move past 459 s, as R03-G19-03] Note: the mirror runs the
  test bundles one after another and the suites of one bundle in parallel, so the new suites add about the slower
  one's time, not their sum. Evidence: command exit (`ci-mirror-c`, `timeout 540`) with its measured time.
- [x] CHK052 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (no
  network, stored data, analytics, advertising, tracking or SDK; entitlement UA-F08, nothing unlocked or gated;
  original code, no third-party source or asset)? [Non-functional, §Nonfunctional guardrails; plan Constitution Check
  VIII, X, XII]
- [x] CHK053 GLSL, UI and accessibility: is their absence stated with the gates that own them (GLSL3 R03-G20-05,
  shader regression R03-G20-09, touch R03-G20-06, VoiceOver, Dynamic Type and Reduce Motion R03-G20-07, system audits
  the device campaign; code-only render screenshots from R03-G20-04/05)? [Non-functional, Spec §Replay … UI
  behaviour, Code-only art acceptance, Q14]

## Dependencies, Assumptions and Evidence

- [x] CHK054 Are all reused shared pieces named with their originating gates and pass dates, with the two lifts as the
  only shared change? [Dependencies, Spec Canonical overrides, Q13, §Assumptions Traceability] Evidence: command exit
  (`api`, `documented-api-sim`, `reference-1`, `reference-2`).
- [x] CHK055 Are the migration's pins named with numbers and the oracle that predicts them (timeline runs 721, 41,
  7,841; work 1,351, 71, 14,701; the R03-G19-03 curriculum compiled through `solve` unchanged)? [Dependencies, Spec
  C3, SC-R03G2002-009, plan §Ordering 4] Evidence: command exit (`timeglass-unchanged`); independent replay proof
  (`lift_pt.py` on the g1902 model).
- [x] CHK056 Is "tests byte-identical" made checkable apart from a passing run? [Corrected 2026-12-25: §Exit gates
  name `timeglass-diff` (`git diff --exit-code` of `PendulumTimeglass/CoreTests` against the last commit under
  `PendulumTimeglass/`; `780f1dd91` at analyze, since it changed `PendulumTimeglassCurriculumTests.swift` after
  `4d8d3413e`); a test run alone cannot show the test files are unedited] Evidence: command exit.
- [x] CHK057 Are lines 174 … 178 of `PendulumTimeglassSolver.swift` (the guards at :176 and :178 that R03-G19-03's
  tasks cite) required byte-identical, beside lines 1 … 178 at their numbers? [Corrected 2026-12-25: §Exit gates and
  §Proposed files name `timeglass-lines`] Verified 2026-12-25: the committed file has 320 lines with the budget guard
  at 176 and the board guard at 178, and neither `4d8d3413e` nor `780f1dd91` touched it (re-checked at analyze).
  Evidence: command exit.
- [x] CHK058 Are the duplicate-rejection conditions (including a third whole-block memo or a second copy of the glue)
  stated and checked against the committed tree? [Dependencies, Spec §Rejection as a duplicate, research §0]
- [x] CHK059 Is the source of the predictions stated (an independent model that reproduced all 20 R03-G20-01 pins,
  prediction digest `4a3e66fd…`), with model values marked as predictions and the tests as the only evidence?
  [Assumptions, Spec §Model predictions, §Assumptions] Checked 2026-12-25: `check_spec.py` passes on the corrected
  spec and the digest is unchanged.

## Notes

- Seven corrections to spec.md were made, named by nine items: the install window (CHK005), the lifts'
  degrade-never-trap ranges (CHK014), `BinaryBlockOutcome` not `Equatable` (CHK015), the 17-line baseline and its
  dedup note (CHK030), the migration checks `timeglass-diff` and `timeglass-lines` in §Exit gates, §Proposed files and
  SC-R03G2002-009 (CHK031, CHK056, CHK057), the probe test file (CHK032) and the group c budget re-measured at
  implement (CHK051). No model value changed; the prediction digest stays `4a3e66fd…`.
- `/speckit-implement` reads this checklist's state and does not modify its markers.
