# Implementation Plan: R03-G20-02 — Time-Lock Labyrinth: deterministic solver, proof and replay

**Branch**: `r03-g20-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g20-02-deterministic-solver-proof-and-repl/spec.md` (clarified at
commit `434a4329a`, decisions C1 … C5)

Everything named below as a new file, type, member, test or check value was a proposal at plan time; it is now
installed, and this file was reconciled with the installed code and the run-checks at T-032 (2026-12-25). The
committed inputs are those listed in research.md §0.

## Summary

Add an exact, budgeted solver to `TimeLockLabyrinthCore` and lift the two pieces Pendulum Timeglass wrote for the same
search shape into VisualCoreSimulation, game-free (clarify C1 … C3):

1. **Lift 1, `BlockJudgementMemo`** (VisualCoreSimulation, new): one kept (key, judgement) pair per whole-block depth
   0 … blocks − 1, the judge passed per call as a non-escaping closure and never stored (C2); `Sendable`,
   `Equatable`, integers only.
2. **Lift 2, `BinaryBlockSearch.run`** (VisualCoreSimulation, new) with `BinaryBlockOutcome` and `BlockToggle`: the
   glue around the unchanged `CheapestDialSearch.run` (blocks · blockSize entries of size 2, `wraps` all false, nil
   for malformed blocks or start before any work, the shared refusals unchanged, the kept vector's steps as block
   toggles) (C1).
3. **Time-Lock Labyrinth solver**: `TimeLockLabyrinthSolver.solve` calls `BinaryBlockSearch.run` with the loop as
   block size, the free gates as blocks, and a `violated` closure that judges through a `BlockJudgementMemo` with
   `TimeLockLabyrinthRun.firstViolation` passed per call. It counts every escaping pattern set, keeps the pattern set
   of fewest toggles (ties to the first vector in odometer order), the refutation certificate (at most 65,536
   entries), re-judges the target with `physicalJudge` and reports one contrast through `PuzzleContrast`.
4. **Replay and checkers**: `TimeLockLabyrinthReplay` (digest over `PuzzleReplay`/`FingerprintChain`, witness actions,
   witness checker, certificate checker over `RefutationChecker`, R03-F07 parts). One additive edit gives
   `TimeLockLabyrinthPuzzle` its board rule `isBoard(_:)`.
5. **Pendulum Timeglass migration** (C3): `TimeglassJudgementMemo` becomes a thin internal wrapper over
   `BlockJudgementMemo` and `searched` calls `BinaryBlockSearch.run`; its public API, its test files (byte-identical)
   and every pin stay (timeline runs 721 / 41 / 7,841, work 1,351 / 71 / 14,701). Lines 1 … 178 of
   `PendulumTimeglassSolver.swift` keep their line numbers; the edit was installed after R03-G19-03's commits under
   `PendulumTimeglass/` (the curriculum commit `4d8d3413e`, then `780f1dd91` and `d6da94db4`, which changed test
   files only; none touches this file) and while no other chain compiled the tree. The base of the migration checks
   is `d6da94db4`, the last commit under `PendulumTimeglass/` at install (T-018).

No breadth-first walk and no `stranded` result (spec §Why not a breadth-first walk). Every expected value comes from
the independent g2002 model (`.autonomy/private/lead-scripts/g2002`; `python3 run_all.py`, prediction digest
`4a3e66fd81eb47e2adf693348639ebe11789e6698d659413752af14afad378a9`, re-run 2026-12-25 for this plan: equal).

## Technical Context

**Language/Version**: Swift 6 (strict concurrency; pure value types, `Sendable`); Swift Testing (`import Testing`).

**Primary Dependencies**: R03-G20-01's Core (`TimeLockLabyrinthLevel`, `LabyrinthPatterns`, `LabyrinthToggle`,
`TimeLockLabyrinthRun`, `LabyrinthJudgement`, `TimeLockLabyrinthPlay`, `TimeLockLabyrinthAction`, `ActionRejected`,
`TimeLockLabyrinthPuzzle`); from VisualCoreSimulation `CheapestDialSearch`, `CheapestDialOutcome`, `ProductSearch`
(through the former), `ProductSearchOutcome`, `ProductSearchError`, `ProductRefutation`, `RefutationChecker`,
`RefutationError`, `PuzzleContrast`, `PuzzleReplay`, `FingerprintChain` (through `PuzzleReplay`), `PuzzleValidator`
(tests), `ReasonCodedError`; from VisualCoreMath `RingTurns` (through `CheapestDialSearch`). `TimeLockLabyrinthCore`
and `PendulumTimeglassCore` already depend on both modules: no manifest change.

**Storage**: none. Witnesses and certificates are values; R03-G20-03 stores them.

**Testing**: host `swift test` (SwiftPM) for `Packages/VisualCore` (two new suites) and `Packages/ExperiencesRound03`
(`TimeLockLabyrinthCoreTests`, `PendulumTimeglassCoreTests`); simulators through `scripts/xcodebuild_package.py`.

**Target Platform**: iOS 26+ (simulators `sim-27.2`, `sim-26.5`), macOS 15 host for `swift test`.

**Project Type**: pure-logic Swift package modules. No XcodeGen change: no new target, scheme or app file; the app
links Time-Lock Labyrinth only at its integration gate X-R03-G20.

**Performance Goals**: work counted in visited search nodes, never timed. Model (nodes / timeline runs with the
memo): fx-small 6,151 / 3,281, locked 43 / 25, trio 91 / 49; `r03-g20-wide` only at budget 100,000 (50,183 runs);
synthetic lift case 701 nodes / 401 judge runs (701 without the memo). Each test class under 30 s locally (probe,
not asserted).

**Constraints**: integers only; no clock (except the probe's printed time in tests), no random source, no floating
point; the solver is a pure function of level, start and budget; no R03-G20-01 or R03-G19-02 pin changes; the
VisualCore API baseline gains exactly the 17 lift lines of research S12 and nothing else.

**Scale/Scope**: 2 VisualCoreSimulation sources + 2 test files; 2 game sources + 3 game test files; 1 additive puzzle
edit; 1 in-place migration edit; API baseline, VisualCore README, README and the testing doc; at implement also 1
tracked line-range tool with its script test (`scripts/compare_line_range.py`, T-018).

### Memory budget (arithmetic, not measured)

- One prefix of at most 48 `Int` (`ProductSearch`); the keeper's best vector (48); the memo: at most F ≤ 6 kept
  judgements with keys of at most (F − 1) · loop = 40 entries. No state set.
- The certificate: at most 65,536 entries; a dead end holds a prefix of at most 48 `Int` (about 450 bytes with array
  and enum overhead), so under about 30 MB in the worst case. Largest in the tests: fx-small's 3,076 entries (about
  1.4 MB). Past the limit `certificate` is nil.
- One timeline run per memo miss or full vector: at most 120 traveler moves, 360 shuttle steps and 726 pair tests
  (R03-G20-01's documented cost); nothing is cached across nodes but the kept memo pairs.

### Numeric stability

- All quantities are small integers: slots 0 or 1, loop 2 … 8, at most 6 free gates (48 entries), ticks 0 … 120,
  sentinel offsets within ±4. Toggle count ≤ 48; `ProductSearch`'s solution count saturates (2⁴⁸ fits `Int`); work
  ≤ 100,000,000. No floating point in the lifts, solver, checkers or replay.
- `BinaryBlockSearch.run` forms `blocks · blockSize` with `multipliedReportingOverflow`; an overflow is malformed
  (nil), never a trap. `BlockJudgementMemo` keeps at most `min(blocks, ProductSearch.maxVariables)` depths, so a huge
  `blocks` cannot allocate without bound.
- The target is re-judged by `physicalJudge` before it is returned; a disagreement with the constraint form gives
  `undecided`, never a wrong witness.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering; nothing touches GL, EGL, ANGLE or GLSL. | PASS |
| II App-neutral public API | Two game-free lifts in VisualCoreSimulation (no game type, no game word in their API: blocks, slots, judge); game types stay in `TimeLockLabyrinthCore`; `///` docs, API baseline update in the source commit, tests in VisualCoreSimulationTests, reference regression in two chunks (rule 13). | PASS |
| II-a Preserve the reference | Untouched; `reference-1` and `reference-2` run because VisualCoreSimulation changes. | PASS |
| III GPU lifecycle and threads | Pure values; closures non-escaping; no context, no thread, no actor. | PASS |
| IV Host-testable, test-first | Synthetic judge for the lifts; plain enumeration, breadth-first count, tampered certificates, `PuzzleValidator`, model values pinned by the RECORD rule; Pendulum Timeglass's unchanged tests as the migration oracle. | PASS |
| V Implementation before devices | No device item; device rows only after ImplementationLock-100. | PASS |
| VI Evidence over assertion | A run-check for every exit gate below; digest pinned on 3 runtimes. | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS |
| VIII Public APIs, privacy | Pure Swift; no network, no private API, no SDK. | PASS |
| IX Bounded untrusted input | Budget 1 … 100,000,000 and the board rule validated with typed errors before any work; lifts return nil for malformed input before any work; memory bounded by the certificate limit and 48 entries. | PASS |
| X Licensing and provenance | Original code; textbook depth-first enumeration with refutation; source `round3.md` lines 21338–22402. | PASS |
| XI One app | No target, scheme or bundle identifier. | PASS |
| XII One purchase, no advertising | Unaffected (UA-F08). | PASS |
| XIII Code-driven visuals | No visuals in this feature. | PASS |

Post-design re-check (after data-model.md and contracts/solver.md): unchanged, every principle passes.

**Module ownership (Principle II):** `VisualCoreSimulation` owns the search, keeper, certificate, checker, contrast,
replay, chain and now the block memo and the binary block search; `VisualCoreMath` owns `RingTurns`;
`TimeLockLabyrinthCore` owns the board rule, the start read, the block → gate mapping, the physical re-judgement,
the contrast reason, the result and witness types and the replay adapter; `PendulumTimeglassCore` keeps the same
game-specific parts and its internal wrapper.

## Architecture and flow

```text
VisualCoreMath (unchanged)        RingTurns.costRows / steps(wraps:)
VisualCoreSimulation (unchanged)  ProductSearch.run · CheapestSolution · CheapestDialSearch.run · RefutationChecker
                                  PuzzleContrast.first · PuzzleReplay.digest/replayed · FingerprintChain
                                  PuzzleValidator (tests)
VisualCoreSimulation (new, lifts) BlockJudgementMemo  ── judge(prefix, using: judge) ──▶ caller's judge
                                  BinaryBlockSearch.run ──▶ CheapestDialSearch.run ──▶ ProductSearch.run
                                     └─▶ BinaryBlockOutcome(dial, toggles: [BlockToggle(block, slot, opens)]?)

TimeLockLabyrinthCore
  TimeLockLabyrinthPuzzle.isBoard(patterns)            (additive, lead)
  TimeLockLabyrinthSolver.solve(level, start, budget)  ─▶ searched(...) (internal; result + timeline runs)
    budget 1 … 100,000,000 else .budget(n) · isBoard(origin) else .start("board")
    start[k · loop + s] = origin.gates[freeGates[k]][s]
    memo = BlockJudgementMemo(blockSize: loop, blocks: F)
    found = BinaryBlockSearch.run(blockSize: loop, blocks: F, start, budget, keepLimit: 65,536,
              violated: { memo.judge($0, using: { TimeLockLabyrinthRun.firstViolation(level, prefix: $0) }) })
      throws .budget → .budget(budget) · other refusal or nil → undecided(work: 0)
      !finished → undecided(work) · best nil → unsolvable(work, certificate)
      patterns(level, values: best) nil or physicalJudge ≠ escaped or toggles nil → undecided(work)
      BlockToggle(b, s, _) → LabyrinthToggle(gate: freeGates[b], slot: s)   (b ≥ F → undecided(work))
    contrast = PuzzleContrast.first(TimeLockLabyrinthPuzzle(level:), from: target) { physicalJudge ≠ escaped }
    bestCost 0 → trivial(witness) else solved(witness); contradictsFlag = level.certifiedImpossible
  TimeLockLabyrinthReplay
    digest = PuzzleReplay.digest(from: TimeLockLabyrinthPlay(level:), apply: _ = play.apply(a), fingerprint:)
    actions(for:in:) · verify(_:witness:) · verifyCertificate(_:_:) · pipelineParts(_:)

PendulumTimeglassCore (migrated, lines 1 … 178 in place)
  searched → BinaryBlockSearch.run(blockSize: loop, blocks: F, …, violated: { memo.judge($0) })
  TimeglassJudgementMemo (internal wrapper) → BlockJudgementMemo + PendulumTimeglassRun.firstViolation per call
```

### Call and data flow

1. Caller → `TimeLockLabyrinthSolver.solve(level, start: nil, budget: 4,000,000)`; `start` nil means
   `level.startPatterns`.
2. Guards before any node: budget range, then `TimeLockLabyrinthPuzzle(level:).isBoard(origin)`.
3. Entry vector from the board (clarify Q1): free gate k ascending, slot s ascending, value of gate `freeGates[k]`
   in slot s.
4. `BinaryBlockSearch.run` validates shape (nil, no judge call), builds sizes 2 and `wraps` false, calls
   `CheapestDialSearch.run`, which drives `ProductSearch.run` depth first in odometer order and calls `violated` once
   per visited node (the root included).
5. The memo: for prefix length m, depth c = m / loop. c ≥ F → judge once, not kept. Else if the kept key at depth c
   equals `prefix[0 ..< c · loop]` → reuse; otherwise call the judge on the whole prefix and replace depth c. Equal to
   `firstViolation` of the prefix because the run decides a free gate only when its whole loop is in the prefix.
6. The keeper records every solution; the outcome carries `best`, `bestCost`, `bestChanged`, `steps`; the lift maps
   each step (e, ±1) to `BlockToggle(block: e / loop, slot: e % loop, opens: delta == +1)`.
7. Result assembly as above; the contrast costs at most 48 physical judgements and is not counted as work.
8. Checkers (replay file) consume only the level, the public run rules and the witness or certificate; they never
   call the solver.

### Package dependency graph (unchanged edges)

```text
TimeLockLabyrinthCore ─────▶ VisualCoreSimulation ─────▶ VisualCoreMath
        └──────────────────────────────────────────────▶ VisualCoreMath
PendulumTimeglassCore ─────▶ VisualCoreSimulation, VisualCoreMath
TimeLockLabyrinthCoreTests ─▶ TimeLockLabyrinthCore, VisualCoreSimulation, VisualCoreMath
VisualCoreSimulationTests ──▶ VisualCoreSimulation, VisualCoreMath, … (as committed)
```

No new product, target or edge; `Packages/VisualCore/Package.swift` and `Packages/ExperiencesRound03/Package.swift`
are not edited by this gate (R03-G19-03's resource line landed in `4d8d3413e`).

### Context lifecycle and CPU/renderer isolation

- No context lifecycle: no GL, no EGL, no render host, no GLSL change. The solver, lifts and checkers run
  synchronously on the caller's thread and hold no state between calls.
- CPU/renderer isolation: the solver reads the level's integers and the run's exact judgements only, never render
  state, camera, colour, trails or interpolation. The scene gates (R03-G20-04 … 05) portray the run; they cannot change
  a verdict.

### ADR notes

None new. Packaging follows ADR-0009 (one app; no target, bundle identifier, scheme or listing); constitution 2.0.0
is ADR-0010, untouched. The two lifts are recorded as research S1 and S2 (ADR-style), as R03-G11-02's lift was.

## Public API (contract)

See [contracts/solver.md](contracts/solver.md); data in [data-model.md](data-model.md); decisions in
[research.md](research.md).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g20-02-deterministic-solver-proof-and-repl/
├── spec.md              # /speckit-specify + /speckit-clarify output
├── plan.md              # This file (/speckit-plan)
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/solver.md  # Phase 1 output
├── checklists/          # /speckit-checklist
└── tasks.md             # Phase 2 output (/speckit-tasks; not created by /speckit-plan)
```

### Source Code (repository root; as installed)

```text
Packages/VisualCore/Sources/VisualCoreSimulation/BlockJudgementMemo.swift                         new (agent A)
Packages/VisualCore/Tests/VisualCoreSimulationTests/BlockJudgementMemoTests.swift                  new (agent A)
Packages/VisualCore/Sources/VisualCoreSimulation/BinaryBlockSearch.swift                           new (agent B)
Packages/VisualCore/Tests/VisualCoreSimulationTests/BinaryBlockSearchTests.swift                   new (agent B)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthPuzzle.swift                   edit (lead)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthSolver.swift                   new (agent C)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthSolverTests.swift         new (agent C)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthReplay.swift                   new (agent D)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthReplayTests.swift         new (agent D)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthSolverProbeTests.swift    new (agent D)
Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift                   edit (E drafts, lead)
scripts/compare_line_range.py, scripts/tests/test_compare_line_range.py                            new (lead, T-018)
docs/api/visualcore-public-api.txt, Packages/VisualCore/README.md                                   lead
README.md, docs/automatedtesting.md                                                                 lead
```

**Structure Decision**: the lifts live in the existing `VisualCoreSimulation` module and its test target; the solver
in the existing `TimeLockLabyrinthCore` module and its test target. R03-G20-01's files and pins are untouched except
the additive `isBoard`. The tests reuse `LabyrinthFixtures` (`TimeLockLabyrinthTestFixtures.swift`, read-only: the
ten fixed levels, `patterns(_:)`, `checkPin`, the `plain*` evaluation) and add their own levels (`r03-g20-cx-flag`,
`r03-g20-fx-b2`, `r03-g20-sf-01` … `-20`) in `LabyrinthSolverFixtures` inside the solver test file.

### File ownership

| Owner | Files | Hands over |
|---|---|---|
| Lead | `TimeLockLabyrinthPuzzle.swift` (additive `isBoard(_:)`, written first); installs every agent file; `PendulumTimeglassSolver.swift` (installs E's draft); `docs/api/visualcore-public-api.txt` (`check_public_api.py --update`, same commit as the lift sources); `Packages/VisualCore/README.md`; `README.md`; `docs/automatedtesting.md`; any `Package.swift` (none planned) | board rule; builds; pins by the RECORD rule; runs every check; ticks; commits; pushes |
| A | `BlockJudgementMemo.swift`, `BlockJudgementMemoTests.swift` | the memo and its tests (kept and missed keys, full vectors never kept, run counts with a counting closure, `blocks` 0, `blockSize` < 1, at most one kept judgement per depth) |
| B | `BinaryBlockSearch.swift`, `BinaryBlockSearchTests.swift` | `BinaryBlockSearch`, `BinaryBlockOutcome`, `BlockToggle`; the synthetic-judge table of clarify C1 (uses A's memo by contract) |
| C | `TimeLockLabyrinthSolver.swift`, `TimeLockLabyrinthSolverTests.swift` | solver, witness and result types, `searched`, `contrast`; fixture enum `LabyrinthSolverFixtures`; enumeration oracle, breadth-first count, boundaries, refusals, counterexamples, model table, seeded levels, memo-vs-plain agreement; the board-rule tests of `isBoard` (R03-G20-01's `TimeLockLabyrinthPuzzleTests.swift` stays unedited) |
| D | `TimeLockLabyrinthReplay.swift`, `TimeLockLabyrinthReplayTests.swift`, `TimeLockLabyrinthSolverProbeTests.swift` | replay digest, actions, witness and certificate checkers, R03-F07 parts; tampered certificates, `PuzzleValidator` agreement, 21-action list, `lockedGate` check; the non-failing probe suite `LabyrinthSolverProbeTests` |
| E | a scratchpad draft of `PendulumTimeglassSolver.swift` only | migrated `searched` and wrapper; lines 1 … 178 at their numbers (lines 174 … 178 byte-identical) |

One writer per file. Agents draft in scratchpad copies and never build, run `swift test`, commit or push; C and D
write against contracts/solver.md, D uses C's `LabyrinthSolverFixtures`, B uses A's memo by its contract. The lead
retests every agent result before a task is ticked (an agent's report is not evidence) and scans agent files for
e-mail-like strings, absolute paths and UUID-like strings before committing.

### Ordering after R03-G19-03's commits

1. Lead: `baseline` (inputs unchanged since `434a4329a`), then `isBoard` edit (any time; TLL only).
2. Agents A … E draft in parallel.
3. **Install window**: the VisualCoreSimulation files are compiled by every ExperiencesRound03 build, so the lift
   sources, their tests and the baseline lines are installed and committed together, and only while no other chain
   compiles the tree (`pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing).
4. The Pendulum Timeglass edit is installed after R03-G19-03's commits under `PendulumTimeglass/`: the curriculum
   commit `4d8d3413e` (adds `PendulumTimeglassCompiler.swift`, `PendulumTimeglassCurriculum*.swift`, the resource and
   three test files), `780f1dd91` (six lines of `PendulumTimeglassCurriculumTests.swift`) and `d6da94db4`
   (R03-G19-03 implement round 2, after this plan's analyze: `PendulumTimeglassCompilerTests.swift` and
   `PendulumTimeglassCurriculumTests.swift`); none touches `PendulumTimeglassSolver.swift`, last changed in
   `14e10f773` before the migration. The last such commit, re-read at install, is the base of `timeglass-diff` and
   `timeglass-lines`: `d6da94db4` (plan time named `780f1dd91`; T-001 and T-018 read `d6da94db4`, per the rule that a
   later commit replaces it). `timeglass-unchanged` then also proves the stored curriculum (compiled through
   `PendulumTimeglassSolver.solve`) is unchanged.
5. TLL solver and replay files after the lifts compile on the host (`host-vc`).

## Fail-closed paths

- **Lift, memo:** `blockSize` < 1 → nothing kept, the judge runs on every call (still exact); `blocks` < 0 → treated
  as 0; depths ≥ `min(blocks, 64)` are not kept. Never traps.
- **Lift, search:** `blockSize` < 1, `blocks` < 0, `blocks · blockSize` overflowing, `start.count` ≠ blocks ·
  blockSize, or a start value other than 0 and 1 → nil before any work, the judge never called. The shared
  `ProductSearchError` is rethrown unchanged (order: domain, variables, budget, keep limit; `variables(65)` for 13
  blocks of 5 before `budget(0)`). A nil from `CheapestDialSearch.run` (never for checked input) → nil. A step outside
  the entries or with a delta other than ±1 (never expected) → `toggles` nil with `dial` intact.
- **Solver, request:** budget outside 1 … 100,000,000 → `LabyrinthSolverError.budget(n)` (`r3-g20.solver`); then a
  non-board start → `.start("board")`; both before any node (budget 0 with a non-board start → `.budget(0)`).
- **Solver, shared step:** `.budget` → `.budget(budget)`; any other refusal or a nil outcome → `undecided(work: 0)`.
- **Solver, witness:** `patterns(level, values: best)` nil, `physicalJudge` not `escaped`, `toggles` nil, or a block
  index ≥ F → `undecided(work:)` with the work spent.
- **Replay:** a witness toggle whose gate has no id (never for a board) → empty action list, so `verify` false; a
  certificate whose domain sizes differ from the level's → `RefutationError.size` before any entry.

### Reasons that cannot fire (each recorded with its argument and asserted)

| Case | Argument | Assertion (installed test; research §Tuning) |
|---|---|---|
| a `stranded` solver result | every board reaches every other by single toggles | breadth-first reach of all 2^entries boards on the nine small fixed levels (`everyBoardIsReachableSoNoStrandedResult`) |
| target fails the re-judgement | `firstViolation` on a full vector is nil exactly when `physicalJudge` is `escaped` | full-vector agreement over every pattern set of the 31 small levels (`fullVectorJudgementAgreesWithThePhysicalRun`) |
| nil from `BinaryBlockSearch.run` / `CheapestDialSearch.run` for a board | sizes 2, values 0/1, equal lengths | asserted on `r03-g20-wide` (48 entries) and every small level: outcome non-nil (`sharedSearchNeverRefusesOrReturnsNil`) |
| `ProductSearchError` other than `.budget` | ≤ 48 ≤ 64 variables, keep limit 65,536 ≥ 0, sizes 2 | same levels; no `undecided(work: 0)` anywhere in the model table (`sharedSearchNeverRefusesOrReturnsNil`) |
| `toggles` nil with a best | steps of a line are ±1 inside the entries | every solved/trivial witness of the tests has toggles (`witnessesNeverNameALockedGateAndAlwaysCarryTheirToggles`; `BinaryBlockSearchTests` for the lift) |
| contrast reason `escaped` or `impossible` | contrast keeps only non-escaping judgements; `physicalJudge` never says `impossible` | over every contrast of the tests (`contrastCommitGivesTheContrastReason`) |
| a witness toggle of a locked gate | locked gates are not entries | over every witness of the solvable locked-gate levels (`locked`, `sf-01`, `sf-09`, `sf-20`); `sf-03` and `sf-06` are unsolvable, so they have no witness and their certificates prove 0 (tasks T-012) (`witnessesNeverNameALockedGateAndAlwaysCarryTheirToggles`) |
| `lockedGate` in the fx-small replay | fx-small locks no gate | the 21-action list asserts no `lockedGate` (`actionListIsAsStated`); the separate `r03-g20-locked` check shows it (`lockedGateIsRefusedOnLocked`) |
| `gateID` nil in `actions(for:in:)` | witness gates are free gates of the level | every witness's action list has n + 1 entries (`everyWitnessListsItsActionsAndVerifiesWithinBudget`) |
| memo `blockSize` < 1 inside a solver | loop ≥ 2 for a checked level | memo-vs-plain agreement on fx-small, locked, trio (`memoEqualsThePlainClosure`) |

## Compile and test plan

All argv relative to the repository root; every check runs as `python3 scripts/migration_ledger.py run-check --gate
R03-G20-02 --name <name> -- <argv>`. Revisions marked `<…>` are filled in at implement.

| # | Check name | Command (argv) | Notes |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 434a4329a -- Packages/ExperiencesRound03/TimeLockLabyrinth Packages/VisualCore/Sources/VisualCoreSimulation Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift` | before any edit: inputs unchanged since the clarify commit |
| 2 | `host-vc` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'BlockJudgementMemoTests\|BinaryBlockSearchTests'` | the two lift suites |
| 3 | `api` | `python3 scripts/check_public_api.py` | after the lead's `--update`; `git diff --numstat docs/api/visualcore-public-api.txt` shows 17 added, 0 removed |
| 4 | `documented-api-sim` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` | lift sources |
| 5 | `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | whole round-three package with lifts, solver and migration |
| 6 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCoreTests` | first run prints the RECORD digest (non-failing helper) |
| 7 | `host-core-r2` | same | second run; the digest is pinned only if both agree, exit 0 |
| 8 | `host-core-r3` | same | after the pin: every test passes |
| 9 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter LabyrinthSolverProbeTests` | prints `PROBE replay-digest`, `PROBE replay-digest-action5-slot2`, `PROBE wide-100k-ms` |
| 10 | `timeglass-diff` | `git diff --exit-code --stat d6da94db4 -- Packages/ExperiencesRound03/PendulumTimeglass/CoreTests` | after the migration install: test files byte-identical to the last commit under `PendulumTimeglass/` (`d6da94db4` at install; `780f1dd91` at analyze) |
| 11 | `timeglass-lines-r2` | `python3 scripts/compare_line_range.py d6da94db4 Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift 174 178` | guards :176 and :178 in place (base as row 10). The planned `bash -c 'diff <(…) <(…)'` form is refused by run-check as evidence and the first `timeglass-lines` run (a `cmp` byte-range form) exited 1, so the lead added the tracked tool with its test (T-018) |
| 12 | `timeglass-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglass` | every R03-G19-02 pin (721 / 41 / 7,841) and the R03-G19-03 curriculum pins |
| 13 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2002-tll-api.txt --update` | expected `public declarations: 149; undocumented: 0` (120 today + 29; re-read at implement) |
| 14 | `documented-decls-pt` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g2002-pt-api.txt --update` | expected the count at the base, unchanged (210 at T-001 and after the migration), 0 undocumented |
| 15 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/TimeLockLabyrinth` | game sources |
| 16 | `documented-api-pt` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PendulumTimeglass/Core` | migrated file |
| 17 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in a new or edited file |
| 18 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | lift test literals |
| 19 | `core-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthCoreTests --only-testing PendulumTimeglassCoreTests --result-name r03-g20-02-core-27` | parallel pair with 20 |
| 20 | `core-26` | same with `--destination sim-26.5 --result-name r03-g20-02-core-26` | parallel pair with 19 |
| 21 | `vc-27` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --only-testing VisualCoreSimulationTests --result-name r03-g20-02-vc-27` | after 19/20 or paired with 22 |
| 22 | `vc-26` | same with `--destination sim-26.5 --result-name r03-g20-02-vc-26` | parallel pair with 21 |
| 23 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group c filter re-read from .github/workflows/ci.yml>'` | today: `PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|ColorVaults\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith` |
| 24 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | VisualCoreSimulation changed |
| 25 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | chunk 2 |
| 26 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | alone (no run-check or tick meanwhile) |
| 27 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | alone |
| 28 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | alone |
| 29 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | after the push; never `gh run watch` on a queued run; a failure is fixed before the next gate |
| 30 | `docs` | `python3 scripts/validate_docs.py` | README, testing doc, VisualCore README |
| 31 | `catalog` | `python3 scripts/build_catalog.py --check` | last, after any `planning_index.py build` |

Host and simulator runs go in their own calls with `run_in_background` where they are long, never with a trailing
`&`; no two `swift test` runs of one package overlap; `pgrep -fl xcodebuild` is checked before a simulator pair.

**Check names:** a rerun after a failure or a change takes the next free `-rN` of its stem; planned names never
borrow such a suffix: the round-three builds after the lift build are `build-pt` (migration, tasks T-018) and
`build-tll` (solver, T-019); only the RECORD runs `host-core-r2` and `host-core-r3` are planned `-rN` names.

**Type-check scratch paths:** rows 17 and 18 keep separate scratch paths on purpose. `.build-typecheck` is the
round-three scan's path of the earlier gates (`.gitignore:68`), so its cache stays warm; `.build/typecheck-vc` (under
the ignored `.build/`, `.gitignore:43`) holds the VisualCore package alone. One scratch path for two package roots
would rewrite its build description at every switch and rebuild in full, and neither scan touches the normal
`.build` of its package.

**CI group timing:** `TimeLockLabyrinth` and `PendulumTimeglass` are in group c of `round03-host-tests` (job limit 45
minutes). Last local mirror: `R03-G19-03.ci-mirror-c` 348.3 s of 540 s (65 %), with R03-G19-03's curriculum suites
(log `.autonomy/logs/migration/R03-G19-03.ci-mirror-c.log`: the Pendulum Timeglass bundle 44.7 s, the Time-Lock
Labyrinth bundle 2.1 s; the bundles run one after another, the suites of one bundle in parallel). Estimate for this
gate by analogy with R03-G19-02 (its solver and replay suites took 18.1 s inside the mirror, largest search 14,701
nodes): the two new TLL suites add about 20 … 35 s (fx-small's 6,151-node search run about eight times, the plain
enumeration and breadth-first count of 4,096 boards, five certificate checks of 3,076 entries, wide at 100,000 nodes
twice with the probe); the migration adds nothing. Expected about 368 … 383 s. Above 432 s (80 %) the record notes a
warning; past 459 s (85 %, R03-G19-03's line) the heaviest stored-curriculum game of group c moves to group d, as
R03-G15-03 and R03-G16-03 did, rather than a test being shortened. Measured (`ci-mirror-c`, T-027): 383.97 s, under
the 432 s warning line and the 459 s move line, so no warning and no move; the Time-Lock Labyrinth bundle 20.2 s, the
Pendulum Timeglass bundle 47.6 s. The VisualCore `host-tests` job (30 minutes) gains
two suites of well under a second; the change to `Packages/VisualCore/**/*.swift` invalidates the round-three and
round-two SwiftPM cache keys once, so the first CI run after the push rebuilds (expected, not a failure).

**Simulator matrix:** `sim-27.2` (the gate's interface evidence runtime) and `sim-26.5`, through
`scripts/xcodebuild_package.py` (bounded by `--max-seconds`, default 540), each pair run in parallel. If `core-27`
nears 540 s with both test bundles, it is split by `--only-testing` into `core-27-tll` / `core-27-pt` (same for 26).
No app test, no UI test, no audit (`VC_RUN_AUDITS` unset).

**XcodeGen:** none (no new target, no app file, no UI test folder).

**Device automation:** prepared but disabled. Pure logic, no device item; device rows start only after
ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`), then D1 → D2 → D3.

**Deterministic fixture format:** levels built in Swift through `TimeLockLabyrinthLevel`'s throwing initializer:
R03-G20-01's ten fixtures (read-only), the data-only `r03-g20-cx-flag` (cx-after's data with `certifiedImpossible`,
fingerprint `e39f33b3…`; the model's `c73ff271…` is the same data with the flag false, research §Tuning) and
`r03-g20-fx-b2` (fx-small's data with budget 2), and the 20 seeded levels of spec §Model predictions as literals
(columns × rows, route cells, gate route indices, loop, locked gate and stored pattern, sentinels as (pivot, axis,
A, offset, direction), hold, horizon, budget; free gates all closed). Expected rows are a literal table
`LabyrinthModelRow` per level built in a loop (no nested closure literals, CI type-check lesson). Synthetic lift cases
are literals (3 blocks of 3; starts `000|111|010`, `100|010|001`). Values follow the RECORD rule: predicted by the
model, two agreeing exit-0 host runs, then pinned; the digest must then match on both simulators.

**Timeline-run observation:** the internal `searched(_:start:budget:)` returns the result and the memo's run count;
`solve` forwards to it. Tests read it through `@testable import` and expect fx-small 3,281, locked 25, trio 49 and
wide-100k 50,183, and that the result equals the plain-closure result on fx-small, locked and trio.

## Pre-mortem: Temporal-puzzles visual complexity

*Failure imagined:* the shipped Time-Lock Labyrinth shows the light traveler slipping through a gate the run has
closed, a sentinel drawn one cell from where the run has it at the contact tick, a level presented as uniquely
escapable that has several escapes, a level marked impossible that a player solves, or a hint whose toggles are more
than needed; or, through the shared lifts, Pendulum Timeglass's stored curriculum silently changes.

*Causes guarded against:*

- Judging gates before their whole cycle is decided (counterexample 1): the search judges prefixes only through the
  run's decided-gate rule, the memo changes only at whole loops, and every count is compared with a plain
  enumeration and a breadth-first count; a solver that judged the start run would stop after one node.
- A flag trusted instead of physics (counterexample 2): `r03-g20-cx-flag` must give a 1-toggle witness with
  `contradictsFlag` true and `verify` false.
- A contrast that is no rejection case (counterexample 3): `PuzzleContrast.first` skips toggles that still escape
  (`solo`, `pair`, `locked`, `sf-04`); `sf-12` from `111` has none.
- A witness longer than the budget: `r03-g20-fx-b2`'s third toggle is refused (`budgetExhausted`).
- Lift regressions: Pendulum Timeglass's byte-identical tests, its run-count pins and its curriculum pins must pass
  (`timeglass-unchanged`), and the lifts' synthetic table pins the memo's 401 of 701 runs.
- Visual complexity in later gates (gates cycling through `loop` slots, a sentinel shuttling with period 4A, the
  traveler waiting before closed gates, hold countdowns, time scrubbing over ticks 0 … horizon, ghost trails, Reduce
  Motion): the truth is integer cells per tick from `TimeLockLabyrinthRun.readout`; the scene (R03-G20-04 … 05) must
  read each tick's cells and gate states from the run rather than integrate motion, ease between ticks only for
  display, and never derive contact or escape from drawn geometry. Periods up to lcm(loop, 4A…) = 336 ticks exceed
  the horizon, so a "loop" animation must restart at tick 0, not wrap at an invented period.

*Residual risk:* a level with many free entries exceeds the default budget (wide is `undecided` at 4,000,000 in the
model); R03-G20-03 must choose levels the solver decides or raise their budget within the maximum.

## Rollback

Revert the commits in reverse order: the TLL solver commit (adds files and one declaration), the Pendulum Timeglass
migration commit (restores the private memo and glue; tests never changed), then the lift commit together with its
baseline lines. Every R03-G20-01 and R03-G19-02 pin is unchanged at each step.

## Complexity Tracking

None. The Constitution Check has no violation.
