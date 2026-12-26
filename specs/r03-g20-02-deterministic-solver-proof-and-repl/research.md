# Research: R03-G20-02 — Time-Lock Labyrinth solver, proof and replay

## 0. Read-only audit (2026-12-25, at commit `434a4329a`)

- `TimeLockLabyrinthCore` (R03-G20-01, pass 2026-12-25) holds `TimeLockLabyrinthLevel.swift`,
  `TimeLockLabyrinthRun.swift`, `TimeLockLabyrinthPlay.swift` and `TimeLockLabyrinthPuzzle.swift`; no solver, replay or
  board rule. `TimeLockLabyrinthPuzzle` has `rulesID` `r03-g20-time-lock-labyrinth`, `start`, `moves(in:)`,
  `apply(_:to:)` and `isSolved(_:)` (`physicalJudge` is `escaped`).
- `TimeLockLabyrinthRun.domainSizes(level)` is `Array(repeating: 2, count: freeGates.count * loop)`;
  `patterns(_:values:)` is nil unless one value per entry, each 0 or 1, and keeps locked gates at their stored
  patterns; `constraintCount` is 2; `firstViolation(_:prefix:)` is sound on prefixes and on a full prefix nil exactly
  when `physicalJudge` is `escaped`; `violates(_:prefix:constraint:)` is false outside 0 ..< 2. `moves` lists every
  free gate in index order, each slot 0 ..< loop; `applied` is nil for an unknown gate, a slot outside the loop or a
  locked gate. `gateID(_:gate:)` is `"g<k>"` (locked gates included) or nil; `gate(_:id:)` inverts it.
- `TimeLockLabyrinthLevel`: `gatePatterns` (every gate, locked ones included), `startPatterns`, `freeGates`, `locked`,
  `loop` (2 … 8), `gateCount` (≤ 6), `budget` (≤ `maxBudget` 40), `certifiedImpossible`. `LabyrinthJudgement` is
  `escaped(tick:)`, `caught(tick:sentinel:)`, `stranded`, `impossible` (only `judge` on a flagged level).
- `TimeLockLabyrinthPlay.apply(_:) -> Result<Outcome, ActionRejected>` with the eight reasons and cues of R03-G20-01;
  `fingerprint` covers level fingerprint, patterns line, edits and outcome text, not the tick.
- `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:) throws(ProductSearchError) ->
  CheapestDialOutcome?`: nil before any work when `RingTurns.costRows` is nil; otherwise every solution goes to
  `CheapestSolution`; the outcome carries `search`, `best`, `bestCost`, `bestChanged` and `steps` (line steps ±1, entry
  order). `CheapestDialOutcome` is `Sendable` but not `Equatable` (its `steps` are tuples) and has an internal
  initializer.
- `ProductSearch.run` refuses in the order domain, variables (`maxVariables` 64), budget, keep limit, before any node.
  `RefutationChecker.verify` checks size, tiling, then judgements.
- `PendulumTimeglassSolver.swift` (R03-G19-02, 320 lines): header lines 1 … 43, imports 44 … 45, public types
  47 … 164, `searched` 174 … 238 (guards at :176 and :178, cited by R03-G19-03's tasks), `contrast` 249 … 259, the
  internal `TimeglassJudgementMemo` 271 … 320 (`level`, `loop`, `depths`, private `keys`, `judgements`,
  `private(set) runs`, `init(level:)`, `keptCount`, `judge(_:)`). Its test reads only `init(level:)`, `judge(_:)`,
  `runs`, `keptCount` and `searched` (PendulumTimeglassSolverTests.swift lines 935 … 1005).
- R03-G19-03 (committed after this audit: `4d8d3413e`, the curriculum, and `780f1dd91`, six lines of
  `PendulumTimeglassCurriculumTests.swift`; its T-034, T-039 and T-040 open at analyze):
  `PendulumTimeglassCompiler.swift` calls `PendulumTimeglassSolver.solve` at two sites and pins its stored
  curriculum; neither commit edits `PendulumTimeglassSolver.swift` (last changed in `14e10f773`, R03-G19-02; the file
  is byte-identical at both commits, checked at analyze). After analyze, R03-G19-03's implement round 2 (`d6da94db4`)
  changed `PendulumTimeglassCompilerTests.swift` and `PendulumTimeglassCurriculumTests.swift` only; it is the base the
  migration checks used (T-001 `baseline-timeglass`, T-018 `timeglass-diff` and `timeglass-lines-r2`).
- `docs/api/visualcore-public-api.txt`: 6,493 declaration lines (a sorted set of `Module | kind | declaration`;
  duplicates collapse). None of the 17 proposed lift lines exists in it today (checked by scanning drafted signature
  stubs with `scripts/check_public_api.py`'s `scan` into the scratchpad, not by `--update` in the repository).
- Public declarations today (same scan, read-only): `TimeLockLabyrinth` 120, `PendulumTimeglass` 210 (R03-G19-03's
  files included, committed since in `4d8d3413e`; re-read at T-001), 0 undocumented each.
- `.github/workflows/ci.yml` group c of `round03-host-tests` names `PendulumTimeglass` and `TimeLockLabyrinth`.
- The names `TimeLockLabyrinthSolver`, `LabyrinthSolverError`, `LabyrinthSolverResult`, `LabyrinthWitness`,
  `LabyrinthContrast`, `TimeLockLabyrinthReplay`, `LabyrinthSolverFixtures`, `LabyrinthSolverProbeTests`,
  `BlockJudgementMemo`, `BinaryBlockSearch`, `BinaryBlockOutcome` and `BlockToggle` have no whole-word match under
  `Packages/` (spec §Rejection as a duplicate); nor have the test-side names `LabyrinthModelRow`,
  `LabyrinthReplayScript`, `pinnedReplayDigest`, `TimeLockLabyrinthSolverTests`, `TimeLockLabyrinthReplayTests`,
  `BlockJudgementMemoTests` and `BinaryBlockSearchTests` (re-grepped at analyze; again at T-001).
- Installed state (reconciled at T-032, 2026-12-25): every name above now exists exactly as contracts/solver.md
  lists it; `TimeLockLabyrinth` has 149 public declarations, 0 undocumented (`documented-decls`), `PendulumTimeglass`
  still 210 (`documented-decls-pt`); `PendulumTimeglassSolver.swift` has 299 lines (migration commit `a4c738155`:
  header 1 … 43 rewritten in place, `searched` 174 … 235 with 174 … 178 byte-identical, `contrast` 246 … 257, the
  wrapper `TimeglassJudgementMemo` 269 … 299); the VisualCore baseline has 6,510 declaration lines (+17).

## Model (commands)

All in `.autonomy/private/lead-scripts/g2002` (git-ignored):

- `python3 run_all.py` — every script in order; prediction digest
  `4a3e66fd81eb47e2adf693348639ebe11789e6698d659413752af14afad378a9` (re-run for this plan on 2026-12-25: equal;
  about 17 s).
- `python3 validate_model.py` — reproduces the 20 R03-G20-01 pins before any prediction is used.
- `python3 report.py` — fixed and data-only levels, boundaries, wide at 100,000; `python3 report.py --wide` the
  default-budget wide run (minutes; model only, clarify C4).
- `python3 gen.py`, `python3 cx.py`, `python3 play.py` — seeded levels, counterexamples, the 21-action replay list.
- `python3 lift.py` — the synthetic lift table, the composed solver equal to `solver.py` on all 31 levels, and
  Pendulum Timeglass migrated (through `lift_pt.py` in the g1902 model): runs 721 / 41 / 7,841 equal to the pins.
- `python3 check_spec.py <spec.md>` — checks a drafted document's values against the model.

## Decisions

- **S1 Lift `BlockJudgementMemo`.** Decision: a public `struct BlockJudgementMemo: Sendable, Equatable` in
  VisualCoreSimulation with `blockSize`, `blocks`, `runs`, `keptCount`, `init(blockSize:blocks:)` and
  `mutating func judge(_ prefix: [Int], using judge: (_ prefix: [Int]) -> Int?) -> Int?`; depth c = prefix.count /
  blockSize; c ≥ blocks → judge once, not kept; else reuse on an equal key (`prefix[0 ..< c · blockSize]`) or judge
  the whole prefix and replace depth c. Out-of-range sizes degrade to "always judge" (no trap); kept depths capped at
  `ProductSearch.maxVariables`. Rationale: the exact semantics of `TimeglassJudgementMemo` with the judge passed per
  call (C2), so the type is a plain value of integers; a second user (this solver) exists, so rule 13 and the owner
  ruling of 2026-12-03 require the lift. Alternatives: a stored closure (needs `@escaping @Sendable`, captures the
  level, loses `Equatable`; rejected in C2); a judge protocol (a second type per game for one call); a "judge by
  blocks" parameter on `ProductSearch` or `CheapestDialSearch` (changes two widely used signatures; rejected in Q13);
  a third private copy (duplicate under spec §Rejection).
- **S2 Lift `BinaryBlockSearch`.** Decision: `public enum BinaryBlockSearch` with `static func run(blockSize:blocks:
  start:budget:keepLimit:violated:) throws(ProductSearchError) -> BinaryBlockOutcome?`; `BinaryBlockOutcome` (`dial:
  CheapestDialOutcome`, `toggles: [BlockToggle]?`, internal initializer, `Sendable` only) and `BlockToggle` (`block`,
  `slot`, `opens`; `Sendable, Hashable`, public initializer). Rationale: exactly the lines both games share (C1):
  entries, length guard, 0/1 start check, the call, the nil branch and the step mapping with its ±1 guard.
  `BinaryBlockOutcome` cannot be `Equatable` because `CheapestDialOutcome` is not; the tests compare fields.
  Alternatives: the memo only (30 lines of glue copied a second time); the whole toggle solver as a generic (six game
  requirements and generic witness types); the memo folded into the glue (could not serve a judge not decided by
  whole blocks, and Pendulum Timeglass's memo test would lose its type).
- **S3 Malformed lift input.** Decision: nil before any work (and without calling `violated`) for `blockSize` < 1,
  `blocks` < 0, a product that overflows, `start.count` ≠ blocks · blockSize or a start value outside {0, 1};
  otherwise the shared refusals unchanged (13 blocks of 5 → `variables(65)`, budget 0 → `budget(0)`). Rationale:
  the C1 test values and `ProductSearch`'s refusal order. Alternative: throwing a new error (a new public type for
  shapes that only a caller bug produces).
- **S4 Board rule.** Decision: `TimeLockLabyrinthPuzzle.isBoard(_:)` (clarify Q8): `gates.count == gateCount`; each
  list exactly `loop` values of 0 or 1; every locked gate's list equal to its stored pattern; budget checked first.
  Cost O(gates · (loop + locked)). Alternatives: normalising patterns (silently changes a locked gate).
- **S5 Entries and toggles.** Decision: entry e ↔ free gate `freeGates[e / loop]`, slot `e % loop`; start value =
  `origin.gates[freeGates[k]][s]`; a `BlockToggle(block: b, slot: s, opens: _)` becomes `LabyrinthToggle(gate:
  freeGates[b], slot: s)`. Rationale: the order of `domainSizes` and `TimeLockLabyrinthRun.moves`, so witness toggles
  are puzzle moves in entry order (FR-R03G2002-004); fx-small gives g0 s3, g1 s0, g2 s2 (Q4).
- **S6 Work, budget and results.** Decision: work = `dial.search.work`; budget 1 … 100,000,000, default 4,000,000;
  results `solved`, `trivial`, `unsolvable(work:certificate:)`, `undecided(work:)` as R03-G19-02; contrast and
  re-judgement not counted. No `stranded` result (spec Q7).
- **S7 Contrast.** Decision: `PuzzleContrast.first(TimeLockLabyrinthPuzzle(level:), from: target)` with reason the
  `physicalJudge` when not `escaped`; at most 48 judgements. A toggle of a slot the traveler never reads keeps the
  escape (counterexample 3), so the contrast is not always the first listed toggle.
- **S8 Certificate checker.** Decision: `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for
  dead ends (prefix at most the entry count) and, for solutions, a full 0/1 vector whose `patterns` exist and whose
  `physicalJudge` is `escaped`; domain sizes other than `domainSizes(level)` refused with `.size` before any entry.
  Never the solver, never `judge`, never `firstViolation` (an independent path from the search's judgement).
- **S9 Replay and probe.** Decision: `PuzzleReplay.digest` over a fresh `TimeLockLabyrinthPlay(level:)`; the
  21-action list on fx-small; the digest pin starts "RECORD" behind a non-failing helper that prints `PROBE
  replay-digest <hex>` (no issue recorded) until two agreeing exit-0 host runs, then compares, and the gate is never
  sealed with "RECORD" (`pin-set`); `lockedGate` on
  `r03-g20-locked` separately. A separate suite `LabyrinthSolverProbeTests` prints the three FR-R03G2002-010 lines
  on every run and never fails. The name avoids `TimeLockLabyrinthProbeTests`, which R03-G20-03 will likely take
  (as R03-G19-03 took `PendulumTimeglassProbeTests`).
- **S10 Timeline-run observation.** Decision: internal `searched(_:start:budget:)` returns `(result, timelineRuns)`
  (the memo's `runs`); `solve` forwards. Rationale: as R03-G19-02 S10; no public counter.
- **S11 Pendulum Timeglass migration.** Decision: `TimeglassJudgementMemo` keeps `init(level:)`, `judge(_:)`, `runs`,
  `keptCount` as an internal wrapper over a stored `BlockJudgementMemo(blockSize: level.loop, blocks: F)`; `judge`
  copies `level` into a local before calling `shared.judge(prefix, using: { PendulumTimeglassRun.firstViolation(level,
  prefix: $0) })` (a closure that captures `self` while `self.shared` is mutated would be an exclusivity error).
  `searched` keeps lines 174 … 178 byte-identical (against the last commit under `PendulumTimeglass/`, `780f1dd91`
  at analyze, `d6da94db4` at install), rewrites 179 … 238 around `BinaryBlockSearch.run` (now 179 … 235), and maps
  `BlockToggle` to `TimeglassToggle(pendulum: free[b], slot: s)`; header lines 1 … 43 are rewritten in place with the
  same line count. Rationale: C3; the model shows the pins hold. Alternatives: a later gate (two copies meanwhile).
- **S12 API baseline lines.** Decision: exactly these 17 lines added by `python3 scripts/check_public_api.py --update`
  in the commit of the lift sources: `BinaryBlockSearch` (enum, `run`), `BinaryBlockOutcome` (struct, `dial`,
  `toggles`), `BlockToggle` (struct, init, `block`, `slot`, `opens`), `BlockJudgementMemo` (struct, init,
  `blockSize`, `blocks`, `runs`, `keptCount`, `judge`). Rationale: the baseline is a set; the drafted stubs were
  scanned and none collides with an existing line, so the line count rises 6,493 → 6,510.
- **S13 Seeded table and data-only levels.** Decision: the 20 `r03-g20-sf-*` levels (seed 2002) and the two data-only
  levels as Swift literals in `LabyrinthSolverFixtures`; expected rows in a loop-built table (CI type-check lesson).
- **S14 Witness actions.** Decision: toggle i (0-based) → `.toggle(gate: gateID(level, gate: k), slot: s, tick: i +
  1)`, then `.commit(tick: n + 1)`; a nil id gives `[]`. Ticks strictly increase from 1 (no `staleTick`); the play then
  decides `budgetExhausted` (fx-b2) and `impossible` (cx-flag).
- **S15 Group c.** Decision: keep both games in group c; last mirror 348.3 s (`R03-G19-03.ci-mirror-c`, with the
  Pendulum Timeglass curriculum suites), estimate about 368 … 383 s. Above 432 s (80 %) record a warning; move the
  heaviest stored-curriculum game to group d only if the mirror passes 459 s (85 %, R03-G19-03's line; R03-G15-03
  precedent for the move).
- **S16 Two type-check scratch paths.** Decision: `.build-typecheck` for the round-three package (the earlier gates'
  path, cache warm) and `.build/typecheck-vc` for VisualCore. Rationale: one scratch path per package root; sharing
  one would rewrite its build description at every switch and rebuild in full. Both are git-ignored
  (`.gitignore:68`, `:43`). Alternative: one shared path (a full rebuild at every switch).

## Tuning

To be filled in at implement from `host-core` … `host-core-r3`, `probe`, `core-27`, `core-26`, `vc-27`, `vc-26` and
`ci-mirror-c`: which model values held on the first run, the pinned digest (model `892356c3…`), suite durations, the
wide-100k time and the arithmetic bound for the default budget (40 times it), and the group c mirror time.

Implement round 1 (2026-12-25):

- **Replay digest.** `host-core` and `host-core-r2` (RECORD runs, exit 0) both printed `PROBE replay-digest
  892356c3cfcb8897762c83db004baa726c68bc3fdadb3344e01d8d4b1bcd4c4b`, equal to the model's; it is the pin, and
  `host-core-r3` passes with it. The probe suite prints the same line, so each run shows it twice; the pair was read by
  value.
- **Model values on the first run.** All held: the 31-row table, the memo runs (3,281, 25, 49; wide 50,183), the 11
  budget boundaries, both wrong judges (1 node; 273 nodes, 0 solutions), the contrasts, the lift values of `lift.py`
  (work 701, 401 judge runs, 252 solutions, best `001|111|010`) and the action-5-slot-2 and empty-list digests. One
  exception, traced to the model: the cx-flag fingerprint. g2001 `pins.level_json` writes `certifiedImpossible` as
  `id in CERT` (cx-swap, cx-hold) and ignores cxlevels' flag, so `c73ff271…` is the hash of cx-flag's data with the
  flag false. With the flag true the same encoding gives
  `e39f33b38aca008e107a93ed0cb9415f87b3792c369c2d7c7310dcd00107fe99` (checked by the lead in Python from the model),
  which the Swift level gives; the test asserts `e39f33…` for cx-flag and `c73ff…` for an unflagged copy. No digest
  of this gate plays cx-flag; the replay digest (fx-small) is unaffected.
- **`plainCount`.** The contract's wording (`plainVerdict` reads "escaped") would count 0 on cx-flag, whose
  certificate proves 1; the fixture counts with the physical judgement `LabyrinthFixtures.plainJudge` (flag ignored),
  so the certificate count equals it on all 31 levels. Name and signature unchanged; contracts/solver.md §Tests and
  data-model.md state this wording since T-032.
- **Values read from the model, not the spec table:** timeline runs of the unsolvable seeded rows (sf-02 1, sf-03 17,
  sf-06 17, sf-11 17) and the fx-b2 fingerprint `1576d67c…` (`cx.py`).
- **Pendulum Timeglass base.** The plan named `780f1dd91`; at T-001 and T-018 the last commit under
  `PendulumTimeglass/` was `d6da94db4` (R03-G19-03 implement round 2, test files only), so `baseline-timeglass`,
  `timeglass-diff` and the line check ran against it (the rule of plan Ordering 4). `timeglass-lines` (a `cmp`
  byte-range form) exited 1 because BSD `cmp` ignores `-n` with skips, and `bash -c` forms are refused as evidence;
  the tracked `scripts/compare_line_range.py` (with its script test) made `timeglass-lines-r2` exit 0.
- **Board rule.** The model's `is_board` (`base.py:116`) refuses all five non-board starts of SC-R03G2002-003
  (fx-small with 2 lists, with a 3-slot list, with a value 2, with a value −1; locked with g1 `111`), as `isBoard`
  does.
- **Probe** (`probe`, exit 0, 2 tests in 17.7 s): `PROBE replay-digest 892356c3…` (equal to the pin), `PROBE
  replay-digest-action5-slot2 8e59ec3c…` (equal to the model), `PROBE wide-100k-ms 8815`, `PROBE wide-100k-work
  100000`, `PROBE wide-100k-runs 50183` (equal to the model). Default-budget bound by arithmetic, never run (clarify
  C4): 40 × 8,815 ms ≈ 353 s on this host debug build (about 3 × on a CI runner), for the model-only figure of
  4,000,000 nodes / 2,007,830 timeline runs; this is why `r03-g20-wide` is searched at 100,000 only. The probe makes
  two wide searches (the timed `solve` and an untimed `searched` for the runs), so its suite takes about twice one.
- **Reasons that cannot fire** (T-022; all ten tests passed in `host-core-r3`): 1 `stranded` —
  `everyBoardIsReachableSoNoStrandedResult` (every board of the nine small fixed levels is reached breadth-first, so
  every target the search accepts is reachable); 2 re-judgement fails — `fullVectorJudgementAgreesWithThePhysicalRun`
  (13,972 pattern sets agree); 3 nil from `BinaryBlockSearch.run` and 4 a non-`.budget` error —
  `sharedSearchNeverRefusesOrReturnsNil` (the solver's sizes and starts are always in range: wide at 100,000 and all
  31 answer, nothing throws); 5 `toggles` nil with a best and 7 a locked-gate toggle —
  `witnessesNeverNameALockedGateAndAlwaysCarryTheirToggles` (toggles exist whenever a best does; locked gates are not
  entries), with `BinaryBlockSearchTests` for the lift; 6 contrast reason `escaped` or `impossible` —
  `contrastCommitGivesTheContrastReason` (a contrast is taken only where the commit is caught); 8 `lockedGate` in the
  fx-small replay — `actionListIsAsStated`, with `lockedGateIsRefusedOnLocked` showing the reason on r03-g20-locked;
  9 `gateID` nil — `everyWitnessListsItsActionsAndVerifiesWithinBudget` (n + 1 actions for every witness); 10 memo
  `blockSize` < 1 — `memoEqualsThePlainClosure` on fx-small, locked and trio (every level's loop is at least 1).
- **Group c mirror** (`ci-mirror-c`, exit 0): 383.97 s for the 14-game filter of ci.yml line 312, within the
  368 … 383 s estimate's top and under the 432 s warning line (459 s move line); no group move. The Time-Lock
  Labyrinth bundle took 20.2 s (113 tests) and the Pendulum Timeglass bundle 47.6 s. R03-G16-04 (clarify 4) moves
  Color Vaults to group d at its implement, which lowers group c again.
- **Host durations per class** (`host-core-r3`, parallel suites, so times overlap): `TimeLockLabyrinthSolverTests`
  14.5 s, `TimeLockLabyrinthReplayTests` 3.3 s, `LabyrinthSolverProbeTests` 22.3 s (two wide searches at 100,000);
  the lifts' suites 0.02 s each (`host-vc`). Simulators (`core-27`, `core-26`): solver 16.0 / 16.9 s, replay 3.2 /
  3.0 s; `vc-27`, `vc-26`: 711 tests in 78 suites each, both lifts included. Every class stays under 30 s.
- **Certificate memory by arithmetic** (not measured): the largest certificate the tests build is fx-small's 3,076
  dead ends of at most 48 `Int` (about 450 bytes each with array and enum overhead), about 1.4 MB; the 65,536-entry
  limit bounds the worst case under about 30 MB. Device memory waits for the device campaign after
  ImplementationLock-100.

### CI read (2026-12-25)

- `ci` run 51886007532 on `90691537f` (a descendant of this gate's last package commit): `completed`, `success`,
  every job green. It followed the cache-rebuilding lift push, as expected. Round-three half c, the group of this
  gate's game, ran 2,017 tests in 135 suites in 1,246.961 s of tests after a 466.09 s build (step 1,726 s), within the
  job's limit. Earlier runs on 0cd2857a6, 666ecfc0c, 7edb7b952, 73db5de29 and 28f6735c4 were cancelled by later pushes
  (concurrency), not by failures. Run 51882630571 (413789c6a) failed in `checks` only (the R03-G20-02 T-002 tick lacked
  the validator's annotation form), fixed by `daa016be3` before 90691537f.
