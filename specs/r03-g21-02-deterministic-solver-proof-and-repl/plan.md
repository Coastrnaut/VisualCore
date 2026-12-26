# Implementation Plan: R03-G21-02 — Phase Garden: deterministic solver, proof and replay

**Branch**: `r03-g21-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g21-02-deterministic-solver-proof-and-repl/spec.md` (clarified at
commit `0cd2857a6`, decisions C1 … C5)

Everything named below as a new file, type, member, test or check value was a proposal at plan time; the committed
inputs are those listed in research.md §0. The proposed declarations compiled in a scratch copy outside the
repository and reproduced the fx-small and lift case A values (research §1). As installed (reconciled 2026-12-25,
T-R03G2102-030): the lift in `73db5de29`, the solver, replay and their tests in `dac6032f9`, the probe in
`8138390e6`; every name below matches the installed code, and the measured values are in research §Tuning.

## Summary

Add an exact, budgeted solver to `PhaseGardenCore` and lift its one missing search step into VisualCoreSimulation,
game-free (clarify C1):

1. **The lift, a unit-cost overload of `CheapestDialSearch.run`** (`run(sizes:start:budget:keepLimit:violated:)`,
   appended in `CheapestDialSearch.swift` after line 82): the shared `ProductSearch.run` with the caller's `violated`,
   every solution recorded into `CheapestSolution` over 0/1 rows (0 at an entry's start index, 1 elsewhere), and one
   step per changed entry with delta `best − start`. Nil for malformed dials before any work; the shared refusals
   unchanged; the existing `CheapestDialOutcome`, no new type. The ring-and-line overload (lines 45 … 82), its tests
   and its 8 call sites stay byte-identical. Moire Observatory (R03-G22-02) is its second user.
2. **Phase Garden solver**: `PhaseGardenSolver.solve` calls the overload with `PhaseGardenRun.domainSizes(level)`
   (one variable per free slot, n + 1 values), the start's free-slot values, the budget, `certificateLimit` 65,536 and
   `PhaseGardenRun.firstViolation` as `violated`. It counts every syncing loop, keeps the loop of fewest edits (ties
   to the first vector in odometer order), keeps the refutation certificate, re-judges the target with
   `physicalJudge` and reports one contrast through `PuzzleContrast`. No judgement memo, no visited set, no run-state
   cache (clarify C5): work = timeline runs = nodes ≤ Σ (n + 1)^k ≤ 488,281 ≤ `defaultBudget` 500,000 (C2).
3. **Replay and checkers**: `PhaseGardenReplay` (digest over `PuzzleReplay`/`FingerprintChain`, witness actions,
   witness checker, certificate checker over `RefutationChecker`, R03-F07 parts). The board rule
   `PhaseGardenPuzzle.isBoard(_:)` lives in an extension in the new solver file, so no R03-G21-01 file is edited.

No breadth-first walk and no `stranded` result (spec §Why not a breadth-first walk). Every expected value comes from
the independent g2102 model (`.autonomy/private/lead-scripts/g2102`; `VC_REPO=<repo> python3 run_all.py` from a copy,
prediction digest `f346dcd0fdb531694d4564ff147b33318d7def8b648d6690b5a4d5f5fdda89aa`, re-run 2026-12-25 for this
plan: equal; "pins equal 26 of 26").

## Technical Context

**Language/Version**: Swift 6 (strict concurrency; pure value types, `Sendable`); Swift Testing (`import Testing`).

**Primary Dependencies**: R03-G21-01's Core (`PhaseGardenLevel`, `GustLoop`, `GustEdit`, `PhaseGardenRun`,
`BloomJudgement`, `PhaseGardenPlay`, `PhaseGardenAction`, `ActionRejected`, `PhaseGardenPuzzle`); from
VisualCoreSimulation `CheapestDialSearch` (with the new overload), `CheapestDialOutcome`, `CheapestSolution` and
`ProductSearch` (through the overload), `ProductSearchOutcome`, `ProductSearchError`, `ProductRefutation`,
`RefutationChecker`, `RefutationError`, `PuzzleContrast`, `PuzzleReplay`, `FingerprintChain` (through
`PuzzleReplay`), `PuzzleValidator` (tests), `ReasonCodedError`. `PhaseGardenCore` already depends on VisualCoreMath
and VisualCoreSimulation: no manifest change.

**Storage**: none. Witnesses and certificates are values; R03-G21-03 stores them.

**Testing**: host `swift test` (SwiftPM) for `Packages/VisualCore` (one new suite, 11 tests as installed) and
`Packages/ExperiencesRound03` (`PhaseGardenCoreTests`, three new suites: 27, 17 and 3 tests as installed, 114 in 8
suites with R03-G21-01's); simulators through `scripts/xcodebuild_package.py`.

**Target Platform**: iOS 26+ (simulators `sim-27.2`, `sim-26.5`), macOS 15 host for `swift test`.

**Project Type**: pure-logic Swift package modules. No XcodeGen change (see §XcodeGen).

**Performance Goals**: work counted in visited search nodes, never timed. Model: fx-small 5,033, quad 781, trio 337,
cx-line 341, the 12 seeded levels 1,493 together; `r03-g21-wide` only at budget 20,000 in tests and the probe.
Measured in a debug build of the committed code (spec §Lessons): fx-small 130 … 172 ms, wide at 20,000 3.8 … 3.9 s
(159 ms for fx-small in the scratch compile of this plan). As installed, on a loaded machine: `PROBE fx-small-ms
581`, `PROBE wide-20k-ms 12540` (research §Tuning). Each test class under 30 s locally (printed, not asserted; the
slowest as installed, the solver suite, 8.5 s).

**Constraints**: integers only; no clock (except the probe's printed times in tests), no random source, no floating
point; the solver is a pure function of level, start and budget; no R03-G21-01 file or pin changes; the VisualCore
API baseline gains exactly the 1 line of the overload.

**Scale/Scope**: 1 VisualCoreSimulation source edited (additive) + 1 new test file; 2 game sources + 3 game test files;
the API baseline (+1), the VisualCore README row, README and the testing doc.

### Memory budget (arithmetic, not measured)

- The search: one prefix of at most 8 `Int` (`ProductSearch`), the keeper's start, best and cost rows (at most 8 rows
  of 5 `Int`), the step list (at most 8 pairs). No state set, no memo.
- One timeline run per node: `PhaseGardenRun.run` builds ticks 0 … horizon (at most 121 `BloomTick` values of three
  arrays of at most 4 `Int`, about 30 KB), released before the next node.
- The certificate: at most 65,536 entries of at most 8 `Int` (about 150 bytes each with array and enum overhead),
  under about 10 MB in the worst case; past the limit `certificate` is nil and nothing more is kept. Largest in the
  tests: fx-small's 3,775 entries (about 0.6 MB); fx-b2 and the tampered copies hold the same size.
- Tests: the plain enumeration and breadth-first reach hold at most 4,096 loops of one level at a time (as strings and
  a dictionary, well under 1 MB). Wide is searched only at 20,000 nodes, so its certificate is never returned; while
  the search runs, the shared search still holds the entries met so far (at most about 20,000, under about 3 MB by
  the arithmetic above) and drops them when it stops unfinished. The solver suite's `wideAt20k` and the probe's own
  wide search may overlap in parallel suites: under about 6 MB together.
- Device memory waits for the device campaign after ImplementationLock-100.

### Numeric stability

- All quantities are small integers: values 0 … 4, phases at most 22 within a tick, ticks 0 … 120, loop 2 … 8, at
  most 8 variables, deltas −4 … 4 (start + delta stays in 0 … n because `best` is inside its domain), edit count ≤ 8,
  solution count ≤ 5⁸ = 390,625 (far below `ProductSearch`'s 2⁶² saturation), work ≤ 100,000,000. No floating point
  in the lift, solver, checkers or replay.
- The overload's rows hold Σ sizes integers; sizes come from the caller (5 at most here). A malformed size or start
  gives nil before any allocation beyond the rows built so far; the overload never traps.
- The target is re-judged by `physicalJudge` before it is returned; a disagreement with the constraint form gives
  `undecided`, never a wrong witness.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering; nothing touches GL, EGL, ANGLE or GLSL. | PASS |
| II App-neutral public API | One game-free overload in VisualCoreSimulation (no game word: sizes, start, entries, judge); game types stay in `PhaseGardenCore`; `///` docs, API baseline update in the source commit, tests in VisualCoreSimulationTests, reference regression in two chunks (rule 13). | PASS |
| II-a Preserve the reference | Untouched; `reference-1` and `reference-2` run because VisualCoreSimulation changes. | PASS |
| III GPU lifecycle and threads | Pure values; closures non-escaping; no context, no thread, no actor. | PASS |
| IV Host-testable, test-first | Synthetic judge and hand composition for the lift; plain enumeration, breadth-first reach, tampered certificates, `PuzzleValidator`, model values pinned by the RECORD rule; R03-G21-01's unchanged tests as the regression oracle. | PASS |
| V Implementation before devices | No device item; device rows only after ImplementationLock-100. | PASS |
| VI Evidence over assertion | A run-check for every exit gate below; digest pinned on 3 runtimes. | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS |
| VIII Public APIs, privacy | Pure Swift; no network, no private API, no SDK. | PASS |
| IX Bounded untrusted input | Budget 1 … 100,000,000 and the board rule validated with typed errors before any work; the overload returns nil for malformed dials before any work; memory bounded by the certificate limit and 8 variables. | PASS |
| X Licensing and provenance | Original code; textbook depth-first enumeration with refutation; source `round3.md` lines 22403–23460. | PASS |
| XI One app | No target, scheme or bundle identifier. | PASS |
| XII One purchase, no advertising | Unaffected (UA-F08). | PASS |
| XIII Code-driven visuals | No visuals in this feature. | PASS |

Post-design re-check (after data-model.md and contracts/solver.md): unchanged, every principle passes.

**Module ownership (Principle II):** `VisualCoreSimulation` owns the search, keeper, certificate, checker, contrast,
replay, chain and now the unit-cost search step; `PhaseGardenCore` owns the board rule, the start read, the variable
→ slot mapping, the physical re-judgement, the contrast reason, the result and witness types and the replay adapter.

## Architecture and flow

```text
VisualCoreMath (unchanged)        RingTurns (ring-and-line overload only)
VisualCoreSimulation (unchanged)  ProductSearch.run · CheapestSolution · RefutationChecker · PuzzleContrast.first
                                  PuzzleReplay.digest/replayed · FingerprintChain · PuzzleValidator (tests)
VisualCoreSimulation (lift)       CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)   [new overload]
                                     rows 0/1 ─▶ CheapestSolution ◀─ onSolution ── ProductSearch.run ─▶ violated
                                     └─▶ CheapestDialOutcome(search, best, bestCost = bestChanged, steps (p, Δ))
                                  CheapestDialSearch.run(sizes:start:wraps:…)   [unchanged, lines 45 … 82]

PhaseGardenCore
  PhaseGardenPuzzle.isBoard(loop)                      (additive extension in PhaseGardenSolver.swift)
  PhaseGardenSolver.solve(level, start, budget) ─▶ searched(...) (internal; result, sizes, raw outcome)
    budget 1 … 100,000,000 else .budget(n) · isBoard(origin) else .start("board")
    sizes = domainSizes(level) (F × (n + 1)) · start[p] = origin.values[freeSlots[p]]
    found = CheapestDialSearch.run(sizes:, start:, budget:, keepLimit: 65,536,
              violated: { PhaseGardenRun.firstViolation(level, prefix: $0) })   ← one run per node, no memo
      throws .budget → .budget(budget) · other refusal or nil → undecided(work: 0)
      !finished → undecided(work) · best nil → unsolvable(work, certificate)
      gusts(level, values: best) nil or physicalJudge ≠ synced or steps nil → undecided(work)
      step (p, Δ) → GustEdit(slot: freeSlots[p], value: start[p] + Δ)     (p ≥ F → undecided(work))
    contrast = PuzzleContrast.first(PhaseGardenPuzzle(level:), from: target) { physicalJudge ≠ synced }
    bestCost 0 → trivial(witness) else solved(witness); contradictsFlag = level.certifiedImpossible
  PhaseGardenReplay
    digest = PuzzleReplay.digest(from: PhaseGardenPlay(level:), apply: _ = play.apply(a), fingerprint:)
    actions(for:in:) · verify(_:witness:) · verifyCertificate(_:_:) · pipelineParts(_:)
```

### Call and data flow

1. Caller → `PhaseGardenSolver.solve(level, start: nil, budget: 500,000)`; `start` nil means `level.startGusts`.
2. Guards before any node: budget range, then `PhaseGardenPuzzle(level:).isBoard(origin)`.
3. Entry vector from the board (clarify Q1): free slot p ascending, value `origin.values[freeSlots[p]]`.
4. The overload validates the dials (nil, no judge call), builds 0/1 rows, calls `ProductSearch.run`, which visits
   nodes depth first in odometer order and calls `violated` once per visited node (the root included).
5. `firstViolation` reads undecided free slots as calm, runs the whole timeline once and scans ticks 1 … t*, t* the
   first tick whose slot is undecided (`PhaseGardenRun.swift:481 … 509`); with every slot decided, the physical
   judgement. Sound on prefixes, exact on full vectors (R03-G21-01, decision 8).
6. The keeper records every solution; the outcome carries `best`, `bestCost` (= `bestChanged`) and one step per
   changed entry; the solver maps each step to a `GustEdit`.
7. Result assembly as above; the contrast costs at most 32 physical judgements and is not counted as work.
8. Checkers (replay file) consume only the level, the public run rules and the witness or certificate; they never
   call the solver.

### Package dependency graph (unchanged edges)

```text
PhaseGardenCore ──────────▶ VisualCoreSimulation ─────▶ VisualCoreMath, VisualCoreParameters
        └─────────────────────────────────────────────▶ VisualCoreMath
PhaseGardenCoreTests ─────▶ PhaseGardenCore, VisualCoreSimulation, VisualCoreMath
VisualCoreSimulationTests ▶ VisualCoreSimulation, VisualCoreMath, … (as committed)
```

No new product, target or edge; `Packages/VisualCore/Package.swift` and `Packages/ExperiencesRound03/Package.swift`
are not edited by this gate (R03-G16-04 edits the latter for its own test target; one writer, the lead of that gate).

### Context lifecycle and CPU/renderer isolation

- No context lifecycle: no GL, no EGL, no render host, no GLSL change. The solver, the lift and the checkers run
  synchronously on the caller's thread and hold no state between calls; no actor, no main-actor isolation, no thread
  affinity. Swift Testing runs the new suites in parallel with R03-G21-01's: the lazy `static let wideAt20k` is
  initialised once, thread-safely, by the first reader (the others wait about 3.9 s), and the probe's printed
  milliseconds are taken under that parallel load (printed, never asserted).
- CPU/renderer isolation: the solver reads the level's integers and the run's exact judgements only, never render
  state, camera, colour, ghost trails or interpolation. The scene gates (R03-G21-04 … 05) portray the run; they cannot
  change a verdict.

### ADR notes

None new. Packaging follows ADR-0009 (one app; no target, bundle identifier, scheme or listing); constitution 2.0.0
is ADR-0010, untouched. The lift is recorded as research S1 (ADR-style: context, decision, consequences,
alternatives), as R03-G11-02's and R03-G20-02's lifts were (R03-G20-02 analyze L11 precedent: additive declarations in
an existing module, no boundary or dependency change).

## Public API (contract)

See [contracts/solver.md](contracts/solver.md); data in [data-model.md](data-model.md); decisions in
[research.md](research.md).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g21-02-deterministic-solver-proof-and-repl/
├── spec.md              # /speckit-specify + /speckit-clarify output
├── plan.md              # This file (/speckit-plan)
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/solver.md  # Phase 1 output
├── checklists/          # /speckit-checklist
└── tasks.md             # Phase 2 output (/speckit-tasks; not created by /speckit-plan)
```

### Source Code (repository root; as installed, lines and tests)

```text
Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift          edit, 83 → 133 (A drafted, lead)
Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestDialSearchUnitTests.swift   new, 397, 11 tests (agent A)
Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenSolver.swift                    new, 277 (agent B)
Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenSolverTests.swift          new, 1,131, 27 tests (agent C)
Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenReplay.swift                    new, 161 (agent D)
Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenReplayTests.swift          new, 991, 17 tests (agent D)
Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenSolverProbeTests.swift     new, 100, 3 tests (agent D)
docs/api/visualcore-public-api.txt (6,513 lines), Packages/VisualCore/README.md         lead
README.md, docs/automatedtesting.md                                                     lead
```

**Structure Decision**: the lift lives in the existing `VisualCoreSimulation` module and its test target; the solver
in the existing `PhaseGardenCore` module and its test target (existing target paths `PhaseGarden/Core` and
`PhaseGarden/CoreTests`; `Package.swift` unchanged). R03-G21-01's ten files and 26 pins are untouched. The tests reuse
`PhaseGardenFixtures` and `IndependentGarden` (`PhaseGardenTestFixtures.swift`, read-only) and add their own levels
(`r03-g21-fx-b2`, `r03-g21-cx-flag`, `r03-g21-cx-line`, `r03-g21-sf-01` … `-12`) in `BloomSolverFixtures` inside the
solver test file.

### File ownership and the parallel-agent split

| Owner | Files | Hands over |
|---|---|---|
| Lead | installs every agent file; `CheapestDialSearch.swift` (installs A's draft); `docs/api/visualcore-public-api.txt` (`check_public_api.py --update`, same commit as the lift); `Packages/VisualCore/README.md`; `README.md`; `docs/automatedtesting.md`; the digest pin (one line of D's replay test file, after two agreeing runs); any `Package.swift` (none planned) | builds; pins by the RECORD rule; runs every check; ticks; commits; pushes |
| A (lift + tests) | a scratch draft of `CheapestDialSearch.swift` (doc lines 10 … 11, 22 … 23, 27 … 28 reworded in place; the overload appended after line 82); `CheapestDialSearchUnitTests.swift` | the overload and its suite (cases A … H, malformed, refusals, sweep, small budgets; contract §Tests) |
| B (solver) | `PhaseGardenSolver.swift` | `BloomSolverError`, `BloomContrast`, `BloomWitness`, `BloomSolverResult`, `PhaseGardenSolver` (`solve`, `searched`, `startValues`, `contrast`), the `isBoard` extension; calls A's overload by its contract |
| C (solver tests) | `PhaseGardenSolverTests.swift` | `BloomModelRow`, `BloomSolverFixtures` (data-only and seeded levels, plain count and reach, the 24-row table, `wideAt20k`); the 24-row table, boundaries, refusals, board tests, C5 and C2 tests, counterexamples, trivial starts, cannot-fire rows 1 … 4, 6, 9, 10 |
| D (replay + tests) | `PhaseGardenReplay.swift`, `PhaseGardenReplayTests.swift`, `PhaseGardenSolverProbeTests.swift` | replay digest, actions, witness and certificate checkers, R03-F07 parts; `BloomReplayScript`, the RECORD helper and `pinnedReplayDigest`, tampered certificates, `PuzzleValidator` agreement, contrast commits, `lockedSlot` check, cannot-fire rows 5, 7, 8; the non-failing probe suite |

One writer per file. Agents draft in scratch copies and never build, run `swift test`, commit or push; B writes
against A's contract, C against B's, D against B's and C's fixture API (contracts/solver.md §Tests). The lead hands
every agent the same frozen name list (every declaration with labels, `throws(…)`, optionality and return type, the
fixture API, `pinnedReplayDigest`, `BloomReplayScript`, and the committed call forms of `PhaseGardenTestFixtures.swift`
as contracts/solver.md §Committed test fixtures writes them out: the throwing `static func` levels of `enum
PhaseGardenFixtures`, each `throws(PhaseGardenError) -> PhaseGardenLevel`, `fxSmall()` :58, `cxCascade()` :66,
`cxWilt()` :73, `cxLate()` :81, `pair()` :91, `trio()` :98, `quad()` :106, `locked()` :115, `wide()` :124, `tight()`
:133, `all()` :139 (`-> [PhaseGardenLevel]`); the internal free function (not a member of any type) `func
checkPin(_ label: String, _ actual: String, _ pinned: String, sourceLocation: SourceLocation = #_sourceLocation)` :38
(returns nothing; records an Issue on "RECORD"; never used for the new pin); `struct LCG` :145 (`init(seed:
UInt64)`, `mutating func next(_ bound: Int) -> Int`); `IndependentGarden.run(_ level: PhaseGardenLevel, _ values:
[Int], cascade: Bool = true, carry: Bool = false, hold: Int? = nil, stamina: [Int]? = nil) -> (ticks:
[IndependentGarden.Tick], judgement: String)` :180, `IndependentGarden.verdict(_ ticks: [IndependentGarden.Tick],
flowers: Int, hold: Int, horizon: Int, stamina: [Int]) -> String` :224 (labels `_`, `flowers:`, `hold:`, `horizon:`,
`stamina:`), `allLoops(_:) -> [[Int]]` :246, `line(_:) -> String` :271; and `CheapestDialOutcome` as `Sendable`, not
`Equatable`, compared field by field), compares every cross-agent reference with it before `build`, retests every
agent result before a task is ticked (an agent's report is not evidence) and scans agent files for e-mail-like
strings, absolute paths and UUID-like strings before committing.

### Install windows and ordering

1. Lead: `baseline`, `baseline-head` and `documented-decls-before` (inputs unchanged since `9f8ebf63c` and the
   clarify commit; 113 declarations).
2. Agents A … D draft in parallel (B, C and D against the contract; nothing is installed yet).
3. **Window 1, the lift.** Every build of `Packages/ExperiencesRound03` compiles VisualCoreSimulation, so the drafted
   `CheapestDialSearch.swift`, `CheapestDialSearchUnitTests.swift`, the baseline line (`check_public_api.py
   --update`) and the `Packages/VisualCore/README.md` row are copied in together, only while `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and no other gate's chain or script-test run is
   in progress. It never overlaps R03-G16-04's VisualCoreScenes window: at plan time that gate's lift was in the
   working tree, uncommitted; it was committed in `90691537f` (its T-003 … T-007; read at checklist, 2026-12-25), so
   that window is closed and this lift lands second. `--update` therefore writes 6,512 declarations (6,513 file
   lines) on a baseline that already holds R03-G16-04's line, and `git diff --numstat` on the baseline shows this
   gate's 1 added line and 0 removed. Rows 4 … 9 run on the lift; the lift commit is pushed with its baseline line,
   never before it.
4. **Window 2, Phase Garden.** After the lift commit, under the same `pgrep` rule: the two sources and three test
   files into `PhaseGarden/Core` and `PhaseGarden/CoreTests`; rows 10 … 20 run on them; the solver commit follows
   the RECORD pair and the pin.
5. Rows 21 … 33 run on the final tree; `vc-27`, `vc-26` and both reference chunks once.

As installed: window 1 is `73db5de29` (the lift, its suite and the baseline line, +1 / −0), window 2 is `dac6032f9`
(the two sources and three test files, the pin after `host-core` and `host-core-r2` agreed) with the probe rows in
`8138390e6`; ColorVaults' group-d move (`d8af791d7`) landed between them.

## Fail-closed paths

- **Lift:** unequal lengths, a size below 1, or a start index outside 0 ..< size → nil before any work, `violated`
  never called. The shared `ProductSearchError` is rethrown unchanged (order: domain, variables, budget, keep limit;
  `variables(65)` for 65 entries before a budget check). No best → `steps` nil. Never traps.
- **Solver, request:** budget outside 1 … 100,000,000 → `BloomSolverError.budget(n)` (`r3-g21.solver`); then a
  non-board start → `.start("board")`; both before any node (budget 0 with a non-board start → `.budget(0)`).
- **Solver, shared step:** `.budget` → `.budget(budget)`; any other refusal or a nil outcome → `undecided(work: 0)`.
- **Solver, witness:** `gusts(level, values: best)` nil, `physicalJudge` not `synced`, `steps` nil, or a step index
  outside 0 ..< F → `undecided(work:)` with the work spent.
- **Replay:** a witness edit whose slot or value has no id (never for a board) → empty action list, so `verify`
  false; a certificate whose domain sizes differ from the level's → `RefutationError.size` before any entry; a dead end
  longer than the variables or a solution of the wrong length is refused by the closures (`notViolated`/`notSolved`).

### Reasons that cannot fire (each recorded with its argument and asserted; spec §Impossible states)

| # | Case | Argument | Assertion (installed test; owner) |
|---|---|---|---|
| 1 | a `stranded` solver result | an edit sets any free slot to any other value, so every board reaches every other | `everyLoopIsReachableSoNoStrandedResult`: plain breadth-first reach of all (n + 1)^F loops on the 24 small levels, 11,088 loops (C) |
| 2 | target fails the re-judgement | `firstViolation` on a full vector is nil exactly when `physicalJudge` is `synced` | `fullVectorJudgementAgreesWithThePhysicalRun`, 11,088 vectors (C) |
| 3 | a nil outcome or a refusal other than `.budget` | sizes n + 1 ≥ 3, the start a board, ≤ 8 ≤ 64 variables, keep limit 65,536 ≥ 0 | `sharedSearchNeverRefusesBeyondTheBudget`: wide at 20,000 (`wideAt20k`) and the 24; the raw outcome of `searched` is never nil (C) |
| 4 | a solution the keeper refuses | every solution is a full vector inside its domains; rows have n + 1 entries | same test: `best` non-nil exactly when the solution count is above 0; the lift's cases A … H (C, A) |
| 5 | contrast reason `synced` or `impossible` | `PuzzleContrast` keeps only non-nil reasons; `physicalJudge` never says `impossible` | `contrastCommitGivesTheContrastReason` over every contrast (D) |
| 6 | a witness edit of a locked slot, or more edits than changed slots | locked slots are not variables; one step per changed variable | `witnessesNeverEditALockedSlotAndCountTheirChanges` (locked, sf-07, sf-08, sf-10 solved; sf-04 unsolvable, its certificate proves 0) (C) |
| 7 | `slotID` or `flowerID` nil in `actions(for:in:)` | the target is a board: slots 0 … loop − 1, values 0 … n | `everyWitnessListsItsActionsAndVerifies`: n + 1 actions per witness (D) |
| 8 | `lockedSlot` in the fx-small replay | fx-small locks no slot | `actionListIsAsStated`; `lockedSlotIsRefusedOnLocked` shows it on `r03-g21-locked` (D) |
| 9 | the no-violation branch of `violations` for a too-long or out-of-range prefix | `ProductSearch` builds only prefixes of at most F entries inside their domains | `certificateEntriesStayInsideTheDomains` over every kept certificate (C) |
| 10 | `trivial` from a level's own start | the loader refuses a syncing start (`startSolved`) | `levelStartsAreNeverTrivial`: the 24 and `wideAt20k` (C) |

## Compile and test plan

All argv relative to the repository root, argument lists only (no `bash -c`, no `python3 -c`, no pipes; the `|` in
a `--filter` value is regular-expression alternation inside one argument). Every check runs as `python3
scripts/migration_ledger.py run-check --gate R03-G21-02 --name <name> -- <argv>`. 33 planned run-checks.

| # | Check name | Command (argv) | Notes |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 9f8ebf63c -- Packages/ExperiencesRound03/PhaseGarden` | before any edit: the module's working tree equals its last commit |
| 2 | `baseline-head` | `git diff --exit-code --stat 0cd2857a6 HEAD -- Packages/ExperiencesRound03/PhaseGarden Packages/VisualCore/Sources/VisualCoreSimulation Packages/VisualCore/Tests/VisualCoreSimulationTests` | inputs unchanged since the clarify commit |
| 3 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2102-pg-api.txt --update` | `public declarations: 113; undocumented: 0` |
| 4 | `host-vc` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'CheapestDialSearchUnitTests\|CheapestDialSearchTests\|BinaryBlockSearchTests'` | window 1: the new suite and both existing suites |
| 5 | `dial-lines` | `python3 scripts/compare_line_range.py f47afd6f0 Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift 45 82` | the ring-and-line overload's documentation and body at the same lines |
| 6 | `dial-tests-unchanged` | `git diff --exit-code --stat f47afd6f0 -- Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestDialSearchTests.swift Packages/VisualCore/Tests/VisualCoreSimulationTests/BinaryBlockSearchTests.swift` | byte-identical |
| 7 | `api` | `python3 scripts/check_public_api.py` | after the lead's `--update`: "public declarations: 6512" (R03-G16-04's line committed first in `90691537f`; 6511 before this lift), PASS; this gate's numstat on the baseline +1 / −0 |
| 8 | `documented-api-sim` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` | lift source |
| 9 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning naming `CheapestDialSearch.swift` or `CheapestDialSearchUnitTests.swift` |
| 10 | `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | window 2: the whole round-three package with the lift and the Phase Garden files |
| 11 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests` | first RECORD run: prints `PROBE replay-digest <hex>` (non-failing helper), exit 0 |
| 12 | `host-core-r2` | same | second RECORD run; the digest is pinned only if both lines matching `^PROBE replay-digest [0-9a-f]{64}$` agree |
| 13 | `host-core-r3` | same | after the pin: every test passes, comparing the digest |
| 14 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSolverProbeTests` | the six `PROBE` lines of FR-R03G2102-010, each checked present |
| 15 | `pin-set` | `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenReplayTests.swift` | exit 0 and the file listed once no "RECORD" pin is left (not `/usr/bin/grep -L`, which exits 1 when it lists the file) |
| 16 | `g2101-unchanged` | `git diff --exit-code --stat 9f8ebf63c -- Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenLevel.swift Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenPlay.swift Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenPuzzle.swift Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenRun.swift Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenCounterexampleTests.swift Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenLevelTests.swift Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenPlayTests.swift Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenPuzzleTests.swift Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenRunTests.swift Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenTestFixtures.swift` | R03-G21-01's 10 files byte-identical |
| 17 | `no-judgement-memo` | `git grep --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenSolver.swift` | exit 0 and the file listed: the solver names no memo (C5) |
| 18 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline .build/r03g2102-pg-api.txt --update` | `public declarations: 142; undocumented: 0` (113 + 29) |
| 19 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhaseGarden` | game sources |
| 20 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in a new Phase Garden file |
| 21 | `core-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenCoreTests --result-name r03-g21-02-core-27` | parallel pair with 22; pinned digest |
| 22 | `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing PhaseGardenCoreTests --result-name r03-g21-02-core-26` | parallel pair with 21 |
| 23 | `vc-27` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --only-testing VisualCoreSimulationTests --result-name r03-g21-02-vc-27` | parallel pair with 24, after 21/22 |
| 24 | `vc-26` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-26.5 --action test --only-testing VisualCoreSimulationTests --result-name r03-g21-02-vc-26` | parallel pair with 23 |
| 25 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` | group c's filter of `ci.yml:312` as installed (`ColorVaults` left it for group d in `d8af791d7`, R03-G16-04's T-022); the committed filter read at run time wins; alone |
| 26 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | VisualCoreSimulation changed; alone |
| 27 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | chunk 2; alone |
| 28 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | alone (no run-check, tick, ledger or agent write meanwhile) |
| 29 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | alone |
| 30 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | alone |
| 31 | `docs` | `python3 scripts/validate_docs.py` | README, testing doc, VisualCore README |
| 32 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | after the pushes; never `gh run watch` on a queued run; a failure is fixed before the next gate |
| 33 | `catalog` | `python3 scripts/build_catalog.py --check` | last, after any `planning_index.py build` |

### Host SwiftPM commands

Rows 4, 9, 10, 11 … 14, 20 and 25 are the host commands; each goes in its own call (`run_in_background` when long,
never a trailing `&`), no two `swift test` runs of one package overlap, and nothing in the working tree is edited
while one compiles it. Every run stays under 540 s; a run that nears it is split by whole test classes into
`<check>-a` and `<check>-b`.

**Check names:** a rerun after a failure or a change takes the next free `-rN` of its stem; planned names never borrow
such a suffix except the RECORD runs `host-core-r2` and `host-core-r3`. If the baseline is regenerated after row 7
(another gate's lift lands meanwhile), the next free `api-rN` runs on the final tree.

**Absence checks:** rows 15 and 17 use `git grep --no-index -L <pattern> -- <file>`, which lists the file and exits
0 exactly when the pattern is absent, and exits 1 when it is present. `grep -L` is not used: the run-check resolves
`/usr/bin/grep` (BSD grep 2.6.0), which exits 1 when it lists a file and 0 when it lists none (measured 2026-12-25 at
checklist), so a correct tree would record a failing check.

**Type-check scratch paths:** rows 20 and 9 keep separate scratch paths on purpose: `.build-typecheck` (the earlier
gates' round-three path, cache warm) and `.build/typecheck-vc` (VisualCore alone); both git-ignored.

**CI group timing:** `PhaseGarden` is in group c of `round03-host-tests` (job limit 45 minutes; `ci.yml:312`). Last
local mirror: `R03-G20-02.ci-mirror-c` 383.97 s of 540 s, with the Phase Garden bundle at 2.8 s (67 tests, 5 suites).
The bundles run one after another and the suites of one bundle in parallel, so the three new suites add about the time
of the slowest (the solver suite, about 7 … 9 s with its one 3.9 s wide search; the probe about 4 … 5 s with its own
wide search): about 388 … 395 s with `ColorVaults` in group c, lower once R03-G16-04 moves it. Re-checked against the
installed runs: `host-core-r3` ran the Phase Garden bundle (114 tests, 8 suites) in 8.5 s, solver suite 8.5 s, probe
7.8 s (above the 4 … 5 s estimate; its wide search took 12.5 s in the separate `probe` run on a loaded machine),
replay 5.0 s; so the bundle adds about 5.7 s to group c, at most about 390 s even with `ColorVaults`, which
`d8af791d7` moved to group d; `R03-G21-02.ci-mirror-c` took 383 s with the committed filter. Above 432 s (80 %) the
record notes a warning for the next group-c gate. One rule for `ci.yml` (spec, research S14 and tasks T-025 alike):
no edit unless `ci-mirror-c` exceeds 459 s (85 %); then the heaviest stored-curriculum game of group c moves to group d
(own `ci.yml` hunk, dated comment naming the seconds, one writer of `ci.yml` at a time, coordinated with R03-G16-04's
move) rather than a test being shortened, followed by `ci-mirror-d` and the next free `ci-mirror-c-rN`. The
VisualCore `host-tests` job gains one suite of well under a second; the change to `Packages/VisualCore/**/*.swift`
invalidates the round-two and round-three SwiftPM cache keys once, so the first CI
run after the lift push rebuilds (expected, not a failure).

**Simulator matrix:** `sim-27.2` (the gate's interface evidence runtime) and `sim-26.5`, through
`scripts/xcodebuild_package.py` (bounded by `--max-seconds`, default 540), each pair run in parallel after `pgrep -fl
xcodebuild` prints nothing. No app test, no UI test, no audit (`VC_RUN_AUDITS` unset). Simulators are chosen by
runtime, never by an identifier from an old log.

**XcodeGen:** none. No new target, no app file, no UI test folder, no `project.yml` change; Phase Garden is linked
into the app only at its integration gate X-R03-G21.

**Device automation:** prepared but disabled. Pure logic, no device item; device rows start only after
ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`), then D1 → D2 → D3. Any later device
observation of this solver is tagged for after the lock.

**Deterministic fixture format:** levels built in Swift through `PhaseGardenLevel`'s throwing initializer: R03-G21-01's
ten fixtures (read-only), the data-only `r03-g21-fx-b2` (fx-small with budget 2, fingerprint `d36bdda3…`),
`r03-g21-cx-flag` (cx-cascade with `certifiedImpossible`, `23528a0f…`) and `r03-g21-cx-line` (`b3c0ab02…`), and the
12 seeded levels of spec §Model predictions as literals (cycles, phases, stamina, links `from>to+nudge`, loop, start
loop, locked slots, hold, horizon, budget, flag; full fingerprints from the model's `report.py`). Expected rows are a
literal table of `;`-separated lines parsed in a loop into `BloomModelRow` (no nested closure literals, CI type-check
lesson). Lift cases are `[Int]` literals (data-model.md). Values follow the RECORD rule: predicted by the model, two
agreeing exit-0 host runs, then pinned; the digest must then match on both simulators. A level the initializer
refuses, or a value that differs, is traced to its cause in the model or the code and recorded in research §Tuning,
never re-pinned to the Swift output.

**Search observation:** the internal `searched(_:start:budget:)` returns the result, the sizes and the raw outcome;
`solve` forwards to it. Tests read it through `@testable import` for the one-decision-per-slot shape (sizes = free
slots, each n + 1), wide at 20,000 (2,480 solutions, best `00000001`) and the cannot-fire rows 3 and 4.

## Pre-mortem: Temporal-puzzles visual complexity

*Failure imagined:* the shipped Phase Garden shows three flowers blooming together on a tick where the run has one
of them a tick late, draws a pollen cascade in a different order than the run's bloom order, shows a lone bloom as
harmless where the run wilts the flower, presents a level as uniquely solvable that has several syncing loops, marks
impossible a level a player solves, or offers a hint with more edits than needed; or, through the shared lift, one of
the seven ring-and-line solvers silently changes its stored curricula.

*Causes guarded against:*

- Judging slots before their tick is decided (counterexample 1): the search judges prefixes only through the
  committed `firstViolation`, which scans no further than the first undecided tick; every count is compared with a
  plain enumeration and a breadth-first reach; a solver that judged the start run would stop after one node.
- A flag trusted instead of physics (counterexample 2): `r03-g21-cx-flag` must give a 2-edit witness with
  `contradictsFlag` true and `verify` false.
- A dial distance taken for an edit count (counterexample 3): `r03-g21-cx-line` must give 1 edit, not line rows'
  2-edit `2011`.
- A contrast that is no rejection case: `PuzzleContrast.first` skips moves that still sync (sf-06, tight from `011`).
- A witness longer than the budget: `r03-g21-fx-b2`'s third edit is refused (`budgetExhausted`).
- Lift regressions: `dial-lines`, `dial-tests-unchanged`, `host-vc` with both existing suites, `vc-27`/`vc-26`, and
  the CI round-three groups, whose stored-curriculum pins compile through the unchanged overload.
- Visual complexity in later gates (phases growing each tick, the gust slot cycling with period `loop`, same-tick
  cascades, lone-bloom counts, the hold window, ghost petals and time scrubbing over ticks 0 … horizon, Reduce
  Motion): the truth is the integer readout per tick from `PhaseGardenRun.readout`; the scene (R03-G21-04 … 05) must
  read each tick's phases, bloom list and lone counts from the run rather than integrate growth, order petals by the
  run's bloom order, ease between ticks only for display, and never derive a sync or a wilt from drawn geometry. The
  archived "snapshot every 120 ticks" is the run itself (horizon ≤ 120, recomputed from level and loop); a scrubbed
  frame must equal the readout at that tick, and a looping animation restarts at tick 0 rather than wrapping at an
  invented period (flower periods 3 … 12 and the loop 2 … 8 have no common period within the horizon in general).

*Residual risk:* none from the budget: the default 500,000 decides every valid level (488,281 nodes at most), but a
whole default-budget wide search takes about 24 times the probe's 20,000-node time (about 90 s in a debug build by
arithmetic), so R03-G21-03 must compile curricula in release or bound its levels' free slots; a later raise of
`maxLoop` or `maxFlowers` fails the C2 bound test and forces a recorded default change.

## Rollback

Revert the commits in reverse order: the Phase Garden commit (adds five files; no existing file changes), then the
lift commit together with its baseline line and README row. Every R03-G21-01 pin and every ring-and-line caller is
unchanged at each step. R03-G16-04's baseline line, committed before this lift (`90691537f`), stays: the revert
removes only this gate's line.

## Complexity Tracking

None. The Constitution Check has no violation.
