# Implementation Plan: R03-G25-02 — Geode Locksmith: deterministic solver, proof and replay

**Branch**: `r03-g25-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g25-02-deterministic-solver-proof-and-repl/spec.md` (specified at
`f5bdd1908`, clarified at `4012a4f6b`; the specify session's decisions Q1 … Q14 and the clarify session's Q15 … Q17,
all binding; four amendments A1 … A4 found by this plan, §Spec amendments)

Canonical overrides: experience R03-G25 (`r03-g25.geode-locksmith`) inside the single VisualCore app (ADR-0009),
premium tier through the shared purchase controller; no install, launch or test on a physical device before
ImplementationLock-100; ids FR-R03G2502-###, SC-R03G2502-### and T-R03G2502-###.

As installed (reconciled 2026-12-26, T-R03G2502-030): the five files of §Project Structure were added by the solver
commit `3451c631e` with every name below unchanged; the run-check rows carry their readings as run, and §Implementation
decisions as measured records what the install and the runs settled. The committed inputs are listed in research.md §0,
each with its file and line. As at R03-G24-02, the two Core files were compiled at plan time in a scratch copy (research
§1: build complete, 131 documented declarations, the committed 70 tests green, every model row of the 26 levels
reproduced; scratch, not evidence); T-R03G2502-002 at implement repeated the compile with the test-side fixture API
before any agent drafted. Expected values come from the independent g2502 model (`.autonomy/private/lead-scripts/g2502`;
`python3 .autonomy/private/lead-scripts/g2502/run_all.py` from the repository root; prediction digest
`b0d6decd3e61d1a9d802a8cf98908a24b905df0e15119df0fb929714c430ec6e`, re-run twice for this plan on 2026-12-26: equal;
"pins 29 reproduced 29").

## Summary

Add an exact, budgeted solver to `GeodeLocksmithCore` over the committed shared pieces, with no VisualCore change
(spec Overrides, Q13, Q14):

1. **Solver** (`GeodeLocksmithSolver.solve`): the committed rings-and-lines
   `CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)` (`CheapestDialSearch.swift:68`, body `:70 …
   81`, last changed in `73db5de29`) with `GeodeLocksmithGeode.domainSizes(level)` (`GeodeLocksmithGeode.swift:203`:
   the normal 6, the offset 2R + 1, then 6 per free ring; 2 … 5 variables), the board's vector (normal, offset + R,
   free turns inside out), `wraps` [true, false, true …], the budget, `certificateLimit` 65,536 and
   `GeodeLocksmithGeode.firstViolation` (`:231`) as `violated`. It counts every solving state, keeps the state of
   fewest edits (ring distance on the normal and the rings, line distance on the offset; ties to fewer changed
   entries, then the first vector in odometer order), keeps the refutation certificate, re-judges the target with
   `physicalJudge` (`:147`) and reports one contrast through `PuzzleContrast`. No judgement memo, no visited set:
   work = nodes ≤ 1 + 6 + 42 + 252 + 1,512 + 9,072 = 10,885 < `defaultBudget` 20,000 (clarify Q15).
2. **Replay and checkers** (`GeodeLocksmithReplay`): the digest over `PuzzleReplay`/`FingerprintChain`, witness
   actions, the witness checker (edit count against the shared ring-and-line distance), the certificate checker over
   `RefutationChecker`, the R03-F07 parts.
3. **Board rule** `GeodeLocksmithPuzzle.isBoard(_:)` in an additive extension inside the new solver file, so no
   R03-G25-01 file is edited.

No breadth-first walk in the solver (Q14: `PuzzleShortestPath` is a test oracle only), no `stranded` result (spec
Overrides), no `ci.yml` edit (clarify Q17), no VisualCore source, test, API baseline line or lift window, and so no
reference regression (§Constitution Check; spec §Lessons).

## Technical Context

**Language/Version**: Swift 6 (strict concurrency; pure value types, `Sendable`); Swift Testing (`import Testing`).

**Primary Dependencies**: R03-G25-01's Core (`GeodeLocksmithLevel`, `GeodeLocksmithState`, `GeodeLocksmithEdit`,
`GeodeLocksmithJudgement`, `GeodeLocksmithGeode`, `GeodeLocksmithPlay`, `GeodeLocksmithAction`, `ActionRejected`,
`GeodeLocksmithPuzzle`); from VisualCoreMath `RingTurns.costRows(from:sizes:wraps:)` (`RingTurns.swift:173`, used by
the witness checker's distance) and, inside the geode only, `HexCell` and `HalfSpace`; from VisualCoreSimulation, all
committed and unchanged since `73db5de29`: `CheapestDialSearch` (the rings-and-lines overload),
`CheapestDialOutcome` (`CheapestDialSearch.swift:14`), `CheapestSolution` and `ProductSearch` (through the overload
only), `ProductSearchOutcome` (`ProductRefutation.swift:67`), `ProductSearchError` (`:44`), `ProductRefutation`
(`:21`), `RefutationEntry` (`:10`), `RefutationChecker` (`:195`, `verify` `:211`), `RefutationError` (`:166`),
`PuzzleContrast` (`PuzzleContrast.swift:22`), `PuzzleReplay` (`PuzzleReplay.swift:24`, `:49`), `FingerprintChain`
(`FingerprintChain.swift:8`), `ReasonCodedError` (`ReasonCodedError.swift:8`); in the tests only `PuzzleShortestPath`
(`PuzzleShortestPath.swift:63`, the breadth-first oracle of Q14), `ShortestPathOutcome` (`:27`), `PuzzleValidator`
(`PuzzleValidator.swift:26`), `PuzzleLevel` (`PuzzleLevel.swift:35`) and `FairnessBudget` (`PuzzleRules.swift:53`).
`GeodeLocksmithCore` already depends on VisualCoreMath and VisualCoreSimulation
(`Packages/ExperiencesRound03/Package.swift:109 … 117`): no manifest change.

**Storage**: none. Witnesses and certificates are values; R03-G25-03 stores them.

**Testing**: host `swift test` (SwiftPM) for `Packages/ExperiencesRound03` (`GeodeLocksmithCoreTests`: R03-G25-01's 70
tests in 5 suites, read from the committed files: Counterexample 12, Geode 17, Level 16, Play 19, Puzzle 6 `@Test`;
three new suites with 30, 16 and 4 tests, 120 tests in 8 suites in all); simulators through
`scripts/xcodebuild_package.py`.

**Target Platform**: iOS 26+ (simulators `sim-27.2`, `sim-26.5`), macOS 15 host for `swift test`.

**Project Type**: pure-logic Swift package module. No XcodeGen change (see §XcodeGen).

**Performance Goals**: work counted in visited search nodes, never timed. Model: fx-small 145, deep 211 (the largest
fixed-level work), the 12 seeded levels 1,812 together, the 26 model levels 6,428 together, `r03-g25-worst` 3,145
(the largest found; bound 10,885). Plan-time scratch measurements (research §Measurements; debug, load average 13 …
16, not evidence): fx-small 5 ms, deep 10 ms, worst 949 ms; the full-vector and prefix sweep over 79,806 vectors and
15,968 prefixes 5.95 s; the reach walk 2.69 s; `PuzzleValidator.certify` on the nine levels 7 ms … 1,143 ms (wide).
Measured again at implement only: `PROBE fx-small-ms`, `PROBE deep-ms`, `PROBE worst-ms`. Each test class under 30 s
locally (printed, not asserted); expected 5 … 15 s for the slowest new suite beside the others. As measured:
§Implementation decisions as measured.

**Constraints**: integers only; no clock (except the printed times of the probe suite, in tests), no random source, no
floating point; the solver is a pure function of level, start and budget; no R03-G25-01 file or pin changes; no
VisualCore change, so the API baseline gains no line.

**Scale/Scope**: 2 new game sources + 3 new game test files in existing target paths; README and the testing doc.

### Memory budget (arithmetic only, not measured)

- The search: one prefix of at most 5 `Int` (`ProductSearch`), the keeper's start, best and cost rows (at most
  6 + 7 + 6 + 6 + 6 = 31 `Int`), the step list (at most 18 pairs, 3 + 2R + 3 · free). No state set, no memo.
- One `firstViolation` per node (`GeodeLocksmithGeode.violations`, `:403 … 446`): at most 3 rings of placed cells
  (36 cells) and one target set of at most 36 cells; released before the next node.
- The certificate: at most 9,072 entries (one per full vector) of at most 5 `Int`; about 100 bytes each (an array slot
  of the enum plus one heap array of 5 `Int`), so under 1 MB; largest in the tests `r03-g25-worst`'s 2,622 entries
  (about 0.27 MB), next `r03-g25-sd-07`'s 232.
- Tests: the plain enumeration (`GeodeLocksmithFixtures.allStates`, `GeodeLocksmithPlain`) and the breadth-first
  oracle hold at most 9,072 states of one level at a time (under 1 MB).
- Device memory waits for the device campaign after ImplementationLock-100.

### Numeric stability

- All quantities are small integers: turns and normals 0 … 5, offsets −3 … 3, axial coordinates −3 … 3, at most 36
  cells and 5 variables; deltas ±1; edit count ≤ 18; solution count ≤ 9,072; work ≤ 100,000,000. No floating point in
  the solver, checkers or replay.
- The archived "vertex planes n·x<=d; polytope clipping with epsilon-scaled robust predicates" (round3.md line
  26670) became one integer half-plane n·(q, r) ≤ offset decided by the shared `HalfSpace.isStrictlyInside` with
  d = offset + 1 (`GeodeLocksmithGeode.swift:10 … 15`, `inside` `:354`); there is no epsilon. The archived numeric
  risks do not reach the truth (spec Q12).
- The target is re-judged by `physicalJudge` before it is returned; a disagreement with the constraint form gives
  `undecided`, never a wrong witness.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering; nothing touches GL, EGL, ANGLE or GLSL. | PASS |
| II App-neutral public API | No VisualCore change (Q13): every algorithmic step is committed and shared; the game types (result, witness, contrast, errors, replay adapter) stay in `GeodeLocksmithCore`; `///` docs on every declaration; the API baseline unchanged (`api`). | PASS |
| II-a Preserve the reference | Untouched; VisualCore unchanged (`vc-unchanged`), so rule 13 asks no reference regression, and the owner's faster-gates ruling (2026-11-14) keeps it for X gates and shared VisualCore features. `reference-1` and `reference-2` are conditional: they run, each alone, only if this gate changes a VisualCore file, which no task plans; another gate's VisualCore change (such as R03-G18-04's planned `LatticeLayout` lift) carries its own (spec §Lessons, §Exit gates). | PASS |
| III GPU lifecycle and threads | Pure values; closures non-escaping; no context, no thread, no actor. | PASS |
| IV Host-testable, test-first | Plain enumeration through R03-G25-01's `GeodeLocksmithPlain`, the `PuzzleShortestPath` oracle, the full-vector and prefix sweeps, tampered certificates and witnesses, `PuzzleValidator`, model values, the replay digest pinned by the RECORD rule; R03-G25-01's unchanged 70 tests and 29 pins as the regression oracle. | PASS |
| V Implementation before devices | No device item; device rows only after ImplementationLock-100. | PASS |
| VI Evidence over assertion | A run-check for every exit gate below; digest pinned on 3 runtimes. | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS |
| VIII Public APIs, privacy | Pure Swift; no network, no private API, no SDK. | PASS |
| IX Bounded untrusted input | Budget 1 … 100,000,000 and the board rule validated with typed errors before any work; memory bounded by 5 variables and 9,072 certificate entries. | PASS |
| X Licensing and provenance | Original code; textbook depth-first enumeration with refutation; source `round3.md` lines 26663 … 27727 (the R03-G25-02 prompt at line 26818, the plan prompt at line 26836). | PASS |
| XI One app | No target, scheme or bundle identifier (`r03-g25.geode-locksmith`, premium, unchanged). | PASS |
| XII One purchase, no advertising | Unaffected (UA-F08); nothing unlocks or gates a level. | PASS |
| XIII Code-driven visuals | No visuals in this feature. | PASS |

Post-design re-check (after data-model.md and contracts/solver.md): unchanged, every principle passes.

**Module ownership (Principle II):** `VisualCoreSimulation` owns the search, keeper, rings-and-lines step expansion,
certificate, checker, contrast, replay and chain; VisualCoreMath owns the cost rows; `GeodeLocksmithCore` owns the
board rule, the vector of a board, the variable → edit mapping, the physical re-judgement, the contrast reason, the
result and witness types and the replay adapter. The about 30 lines of typed glue are not lifted (research S1).

## Architecture and flow

```text
VisualCoreMath (unchanged)        RingTurns.costRows/steps(…wraps:), HexCell, HalfSpace (the geode's rules only)
VisualCoreSimulation (unchanged)  CheapestDialSearch.run(sizes:start:wraps:budget:keepLimit:violated:)  [:68]
                                     rows (ring|line) ─▶ CheapestSolution ◀─ onSolution ─ ProductSearch.run ─▶ violated
                                     └─▶ CheapestDialOutcome(search, best, bestCost, bestChanged, steps (i, ±1))
                                  RefutationChecker.verify · PuzzleContrast.first · PuzzleReplay.digest/replayed
                                  FingerprintChain · PuzzleShortestPath, PuzzleValidator (tests only)

GeodeLocksmithCore
  GeodeLocksmithPuzzle.isBoard(state)                  (additive extension in GeodeLocksmithSolver.swift)
  GeodeLocksmithSolver.solve(level, start, budget) ─▶ searched(...) (internal; result, sizes, raw outcome)
    budget 1 … 100,000,000 else .budget(n) · isBoard(origin) else .start("board")
    sizes = domainSizes(level) · start = [normal, offset + R, free turns] · wraps = [true, false, true …]
    found = CheapestDialSearch.run(sizes:, start:, wraps:, budget:, keepLimit: 65,536,
              violated: { GeodeLocksmithGeode.firstViolation(level, prefix: $0) })  ← one judgement per node, no memo
      throws .budget → .budget(budget) · other refusal or nil → undecided(work: 0)
      !finished → undecided(work) · best nil → unsolvable(work, certificate)
      state(level, values: best) nil or physicalJudge ≠ solved or steps nil → undecided(work)
      step (i, ±1) → .turnCut (i = 0) · .shiftCut (i = 1) · .turnRing(freeRings[i − 2]) (else undecided(work))
    contrast = PuzzleContrast.first(GeodeLocksmithPuzzle(level:), from: target) { physicalJudge ≠ solved }
    bestCost 0 → trivial(witness) else solved(witness); contradictsFlag = level.certifiedImpossible
  GeodeLocksmithReplay
    digest = PuzzleReplay.digest(from: GeodeLocksmithPlay(level:), apply: _ = play.apply(a), fingerprint:)
    actions(for:in:) · verify(_:witness:) · verifyCertificate(_:_:) · pipelineParts(_:)
```

### Call and data flow

1. Caller → `GeodeLocksmithSolver.solve(level, start: nil, budget: 20,000)`; `start` nil means `level.startState`
   (`GeodeLocksmithLevel.swift:363`).
2. Guards before any node: budget range, then `GeodeLocksmithPuzzle(level:).isBoard(origin)` (research S3).
3. Entry vector from the board (spec Q2): [normal, offset + R, then `origin.turns[freeRings[i]]`], free rings inside
   out (`freeRings`, `GeodeLocksmithLevel.swift:356`).
4. The overload builds the ring and line cost rows (nil, no judge call, for malformed dials, which a board never gives),
   calls `ProductSearch.run`, which visits nodes depth first in odometer order and calls `violated` once per visited
   node (the root included), and records every solution into the keeper.
5. `firstViolation` (`GeodeLocksmithGeode.swift:231`, through the internal `violations` `:403 … 446`): locked rings
   keep their stored turns, decided free rings take the prefix, the rest are unknown; prefixes of length 0 and 1
   violate nothing (`:410 … 411`); 0 a target cell surely missing, else 1 a crystal surely in the key outside the
   target. Sound on prefixes, exact on full vectors (model and plan-time sweep: 79,806 full vectors agree, 15,968
   proper prefixes sound, 0 disagreements).
6. The outcome carries `best`, `bestCost` (the edit count), `bestChanged` and the ±1 steps of
   `RingTurns.steps(from:to:sizes:wraps:)` in variable order (`RingTurns.swift:209`; a ring at exactly three steps
   turns +1); the solver maps each step to a `GeodeLocksmithEdit` (`GeodeLocksmithLevel.swift:122`).
7. Result assembly as above; the contrast costs at most 10 physical judgements (`moves` lists at most 2 · 3 + 2 + 2,
   `GeodeLocksmithPuzzle.swift:39 … 40`) and is not counted as work.
8. Checkers (replay file) consume only the level, the public geode and play rules and the witness or certificate;
   they never call the solver. The witness checker's distance is the internal `GeodeLocksmithSolver.editDistance`
   (shared cost rows summed at the target vector), not a search.

### Package dependency graph (unchanged edges)

```text
GeodeLocksmithCore ──────▶ VisualCoreSimulation ─────▶ VisualCoreMath, VisualCoreParameters
        └────────────────────────────────────────────▶ VisualCoreMath
GeodeLocksmithCoreTests ─▶ GeodeLocksmithCore, VisualCoreSimulation, VisualCoreMath
```

No new product, target or edge (`Package.swift:100`, `:109 … 117`); no `Package.swift` is edited by this gate.

### Context lifecycle and CPU/renderer isolation

- No context lifecycle: no GL, no EGL, no render host, no GLSL change. The solver and the checkers run synchronously on
  the caller's thread and hold no state between calls; no actor, no main-actor isolation, no thread affinity. Swift
  Testing runs the new suites in parallel with R03-G25-01's; the worst level (3,145 nodes, 949 ms in the plan-time debug
  copy under load; as measured `PROBE worst-ms` 183 alone, 651 … 1,404 inside the host target runs and 740 / 748 on the
  simulators) needs no own suite and no lazy static. The probe suite lives in the `GeodeLocksmithCoreTests` target, so
  every run filtered by that target or by `GeodeLocksmith` (`host-core` ×3, `core-27`, `core-26`, `ci-mirror-a`) runs it
  too.
- CPU/renderer isolation: the solver reads the level's integers and the geode's exact judgements only, never render
  state, camera, colour, dispersion or interpolation. The scene gates (R03-G25-04 … 05) portray the geode; they
  cannot change a verdict.

### ADR notes

None new. Packaging follows ADR-0009 (one app; no target, bundle identifier, scheme or listing); constitution 2.0.0
is ADR-0010, untouched. No lift, so no ADR-style lift record; the decision not to lift the typed glue is recorded as
research S1 (context, decision, consequences, alternatives).

## Public API (contract)

See [contracts/solver.md](contracts/solver.md); data in [data-model.md](data-model.md); decisions in
[research.md](research.md). Declarations: 31 public first lines, of which 29 are new normalized lines (`public var
reasonCode: String` and `public static let maxBudget: Int` already exist in the module, `GeodeLocksmithLevel.swift:85`,
`:180`), so `documented-decls` goes from 102 to 131 with 0 undocumented (model `api.py`; plan-time scratch compile: 131;
as run, `documented-decls` 131 with 0 undocumented).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g25-02-deterministic-solver-proof-and-repl/
├── spec.md              # /speckit-specify + /speckit-clarify output (amended A1 … A4 at plan)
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
Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift          new, 283 lines (agent B)
Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithReplay.swift          new, 137 lines (agent D)
Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithSolverTests.swift
    new, 1,439 lines, 30 tests (agent C)
Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithReplayTests.swift
    new, 1,020 lines, 16 tests (agent D; pin line by the lead)
Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithSolverProbeTests.swift
    new, 129 lines, 4 tests (agent D)
README.md, docs/automatedtesting.md                                                 lead
```

All five game files were added by the solver commit `3451c631e` and have not changed since; the README row and the
testing-doc entry came with `0623c97de`, whose README hunk also swept in another gate's uncommitted lines, taken back
out by `3cfdd31b1` (only the R03-G25 row change stayed).

**Structure Decision**: the solver lives in the existing `GeodeLocksmithCore` module and its test target (existing
target paths `GeodeLocksmith/Core` and `GeodeLocksmith/CoreTests`, `Package.swift:112`, `:117`; `Package.swift`
unchanged). R03-G25-01's ten files and 29 pins are untouched. The tests reuse `GeodeLocksmithFixtures`,
`GeodeLocksmithPlain` and `GeodeLocksmithLCG` (`GeodeLocksmithTestFixtures.swift`, read-only) and add their own levels
(`r03-g25-cx-pinned`, `r03-g25-cx-short`, `r03-g25-cx-flag`, `r03-g25-worst`, `r03-g25-sd-01` … `-12`) in
`GeodeLocksmithSolverFixtures` inside the solver test file.

### File ownership and the parallel-agent split

| Owner | Files | Hands over |
|---|---|---|
| Lead | installs every agent file; `README.md` (through a staged blob: the working-tree README carries another gate's edit, so the lead stages its own lines with `git update-index --cacheinfo` from a blob built off `HEAD:README.md`, never `git add README.md`); `docs/automatedtesting.md`; the digest pin (one line of D's replay test file, after two agreeing runs); no `Package.swift`, `ci.yml` (unless the 459 s rule fires), VisualCore or R03-G25-01 file | builds; pins by the RECORD rule; runs every check; ticks; commits; pushes |
| B (solver) | `GeodeLocksmithSolver.swift` | `GeodeLocksmithSolverError`, `GeodeLocksmithContrast`, `GeodeLocksmithWitness`, `GeodeLocksmithSolverResult`, `GeodeLocksmithSolver` (`solve`, `searched`, `startValues`, `wraps`, `move(_:index:step:)`, `editDistance(_:from:to:)`, `contrast`), the `isBoard` extension; calls the committed rings-and-lines overload by its signature |
| C (solver tests) | `GeodeLocksmithSolverTests.swift` | `GeodeLocksmithModelRow`, `GeodeLocksmithSolverFixtures` (data-only and seeded levels, the 26-row table, plain count, the breadth-first oracle, node bound and whole tree); the 30 tests of contract §Tests |
| D (replay, replay tests, probe) | `GeodeLocksmithReplay.swift`, `GeodeLocksmithReplayTests.swift`, `GeodeLocksmithSolverProbeTests.swift` | digest, actions, witness and certificate checkers, R03-F07 parts; `GeodeLocksmithReplayScript`, the non-failing pin helper `replayDigestIsPinned` and `pinnedReplayDigest` (written in by the lead), tampered certificates and witnesses, `PuzzleValidator` agreement, contrast commits; the non-failing probe suite, sole owner of the eight `PROBE` lines |

One writer per file; three of at most ten agents (the letters follow R03-G24-02's; A, a lift agent, is not used). As
executed: B, C and D drafted against the T-002 compiled contract; D's three files stayed with one agent (no D1 … D3
split); the lead wrote the pin line. Agents draft in scratch copies and never build, run `swift test`, commit or push; C
writes against B's contract, D against B's contract, C's fixture API and its own replay file (contracts/solver.md
§Tests). The lead hands every agent the same frozen name list: every declaration with labels, `throws(…)`, optionality
and return type; the fixture API; `pinnedReplayDigest`; `GeodeLocksmithReplayScript`; the text bans of
`no-private-search` and `no-judgement-memo` (the solver and replay files never contain `head += 1`, `prefix.append(0)`,
`ProductSearch.run`, `CheapestSolution(` or `BlockJudgementMemo`, not even in a comment); and the committed call forms
of `GeodeLocksmithTestFixtures.swift` as contracts/solver.md §Committed test fixtures writes them out (`checkPin` :30,
which records an Issue on "RECORD" at :34 and is never used for the new pin; the throwing `static func` levels of `enum
GeodeLocksmithFixtures` :40, each `throws(GeodeLocksmithError) -> GeodeLocksmithLevel`;
`level(_:rings:crystals:start:locked:target:budget:certified:)` :70; `variant(_:target:start:)` :165; `allStates(_:)`
:179; `state(_:)` :211; `cells(_:)` :57; `columns(_:)` :46; `struct GeodeLocksmithLCG` :224 with `init(seed: UInt64 =
1)` :229 and `mutating func next(below bound: Int) -> Int` :234; `enum GeodeLocksmithPlain` :244 with `judgeText(_:_:)
-> String` :324, `key(_:_:)` :309 and `placed(_:_:ring:)` :283). The lead compares every cross-agent reference with the
list before `build`, retests every agent result before a task is ticked (an agent's report is not evidence) and scans
agent files for e-mail-like strings, absolute paths and UUID-like strings before committing.

### Install and ordering

No VisualCore change, so no lift window. One install of the five game files:

1. Lead: `baseline`, `baseline-head` and `documented-decls-before` (the module unchanged since `a59f998c5`; inputs
   unchanged since the clarify commit `4012a4f6b`; 102 declarations).
2. Lead: T-R03G2502-002 repeats the contract compile in a scratch copy with the test-side fixture API; agents B, C
   and D then draft in parallel against the frozen list; nothing is installed yet.
3. **The install.** Every build of `Packages/ExperiencesRound03` compiles the whole round-three package and the
   VisualCore products it uses, so the five files are copied in only while `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` shows no run of this repository, no other gate's chain or
   script-test run is running and no foreign uncommitted file lies under `Packages`. `git status --short Packages
   .github` is read first (empty at analyze, HEAD `25c9d92e7`; at plan it listed R03-G16-05's Color Vaults files,
   since committed), and a failure in a foreign file is named in the tick, never edited here. R03-G24-02 (Snowflake
   Foundry) installs into the same package in parallel, so the two install-to-solver-commit windows never overlap
   (analyze A8): this install waits while R03-G24-02's five files are uncommitted or any of its runs (`build`, the
   RECORD runs `host-core` … `host-core-r3`, `probe`) compiles the package, and R03-G24-02's runs wait while this
   gate's five files are uncommitted; whichever gate installs first commits its solver before the other copies in.
4. Rows 4 … 14 run on the installed files; the solver commit follows the RECORD pair and the pin.
5. Rows 15 … 18 run on the committed tree (`core-27` and `core-26` once as a parallel pair); rows 20 … 22 (script
   tests, T-028), 23 (`docs`, T-029) and 24 (`ci-read`, T-031) before converge; row 19 (`ci-mirror-a`, T-033) once,
   alone, on the final tree after converge and before the close (clarify Q17), its seconds then written into the
   documents and checked by the next free `docs-rN`; row 25 (`pin-set`) and row 26 (`catalog`, last) at the close
   (T-034) (analyze A6).

## Fail-closed paths

- **Solver, request:** budget outside 1 … 100,000,000 → `GeodeLocksmithSolverError.budget(n)` (`r3-g25.solver`); then
  a non-board start → `.start("board")`; both before any node (budget 0 with a non-board start → `.budget(0)`).
- **Solver, shared step:** `.budget` → `.budget(budget)`; any other refusal or a nil outcome → `undecided(work: 0)`.
- **Solver, witness:** `state(level, values: best)` nil, `physicalJudge` not `solved`, `steps` nil, or a step whose
  index lies outside the variables or whose delta is not ±1 (`move` nil) → `undecided(work:)` with the work spent.
- **Replay:** a witness ring edit whose ring has no id (outside 0 … R − 1; never for a solver witness) → empty action
  list, so `verify` false; `editDistance` nil (a target that is not a board) → `verify` false; a certificate whose
  domain sizes differ from the level's → `RefutationError.size` before any entry; a dead end longer than the variables
  or holding a value outside its domain violates nothing (`violations`, `:406 … 409`), so the checker refuses it
  `notViolated`; a solution of the wrong length is refused by `state(values:)` (`notSolved`) or by the checker's own
  `size("setting")`.
- **Never a trap:** the geode reads malformed states without trapping (`GeodeLocksmithGeode.swift:21 … 25`);
  `GeodeLocksmithState` is unchecked (`GeodeLocksmithLevel.swift:88 … 93`), which is why the board is checked before
  any work, and `isBoard` reads `state.turns[ring]` only after checking `state.turns.count == level.rings`.

### Reasons that cannot fire (each recorded with its argument and asserted; spec §Impossible states)

| # | Case | Argument | Assertion (installed test with its `@Test` line; agent) |
|---|---|---|---|
| 1 | a refusal of the shared search other than its budget (`domain`, `variables`, `keepLimit`), or a nil `CheapestDialSearch` outcome | sizes are 6, 2R + 1 and 6, at most 5 ≤ 64 variables, keep limit 65,536 ≥ 0, `wraps` has one entry per size, and the vector read from a board lies inside every domain (`CheapestDialSearch.swift:70`, `RingTurns.swift:173 … 177`) | `sharedSearchNeverRefusesBeyondTheBudget` (`GeodeLocksmithSolverTests.swift:1093`): the 26 model levels; the raw outcome of `searched` non-nil after a guard pass; `best` non-nil exactly when the solution count is above 0 (C) |
| 2 | solutions that exist but cannot be reached (a `stranded` case) | the state graph is a product of 6-cycles and a path of 2R + 1 offsets, connected | `everyStateIsReachable` (`:1134`): a `PuzzleShortestPath` walk with no goal ends `exhausted(6 · (2R + 1) · 6^free)` on every level, 79,806 states in all (C) |
| 3 | a nil certificate | at most 9,072 entries < 65,536 (`certificateLimit`) | `certificatesAreAlwaysKept` (`:1353`): every finished search of the 26 keeps its certificate; 6³ · 6 · 7 < `certificateLimit` from public constants (C) |
| 4 | `undecided` at the default budget | work ≤ 10,885 < 20,000 | `defaultBudgetDecidesEveryLevel` (`:879`): the bound computed in a loop from `maxRings`, `turnCount` and `normalCount`; no budget equals 20,000 on fx-small (work 145); worst 3,145 (C) |
| 5 | `trivial` from a level's own start | the loader refuses a solving start (`startSolved`, `GeodeLocksmithLevel.swift:243 … 247`) | `levelStartsAreNeverTrivial` (`:1111`): the 26 (C) |
| 6 | a kept target that `physicalJudge` does not solve | `firstViolation` is exact on full vectors (`GeodeLocksmithGeode.swift:32 … 34`, `:226 … 229`); if it failed the answer is `undecided`, never a wrong witness | `everyTargetIsSolvedPhysically` (`:1119`): 18 solvable levels; with `fullVectorJudgementAgreesWithThePhysicalJudge` (`:1035`) over 79,806 vectors (C) |
| 7 | a contrast reason `solved` or `impossible` | `PuzzleContrast` takes only non-nil reasons and `physicalJudge` never says `impossible` (`:142 … 150`) | `contrastCommitGivesTheContrastReason` (`GeodeLocksmithReplayTests.swift:539`): each of the 18 contrasts has the reason `physicalJudge` gives its state, never `solved` or `impossible`; the 11 contrast commits (D) |
| 8 | a witness edit of a locked ring, a step other than ±1, or an offset past −R or R | locked rings are not variables; the shared steps are ±1 and a line moves monotonically from start to target, both inside −R … R (`RingTurns.swift:197 … 201`) | `witnessesAreLegalEditsAndReplay` (`GeodeLocksmithSolverTests.swift:699`): every edit among `moves` of the state it is applied to (C) |
| 9 | `ringID` nil in `actions(for:in:)` | every ring edit names a free ring 0 … R − 1 (`GeodeLocksmithGeode.swift:247 … 250`) | `everyWitnessListsItsActionsAndVerifies` (`GeodeLocksmithReplayTests.swift:643`): n + 1 actions per witness (D) |
| 10 | the no-violation branch of `violations` for a prefix longer than the variables or a value outside its domain (`:406 … 409`) | the shared search builds only prefixes of at most 5 entries inside their domains | `certificateEntriesStayInsideTheDomains` (`GeodeLocksmithSolverTests.swift:1374`): every kept entry; every dead end carries constraint 0 or 1 (C) |
| 11 | a witness longer than the breadth-first distance | the cost rows are the per-coordinate distances of the product graph, whose sum is the breadth-first distance | `witnessEditsEqualTheBreadthFirstDistance` (`:675`): 18 solvable levels (C) |

## Compile and test plan

All argv relative to the repository root, argument lists only (no `bash -c`, no `python3 -c`, no pipes; the `|` in
a `--filter` value is regular-expression alternation inside one argument). Every check runs as `python3
scripts/migration_ledger.py run-check --gate R03-G25-02 --name <name> [--timeout <s>] -- <argv>`; the run-check's own
`--timeout` defaults to 600 s (`scripts/migration_ledger.py:836`) and is given explicitly as 900 for the script tests.
**26 planned run-checks.**

| # | Check name | run-check `--timeout` | Command (argv) | Notes |
|---|---|---|---|---|
| 1 | `baseline` | 600 (default) | `git diff --exit-code --stat a59f998c5 -- Packages/ExperiencesRound03/GeodeLocksmith` | before any edit: the module's working tree equals its last commit (empty on 2026-12-26); as run under the name `baseline-committed` after the install (the T-001 slip): `git diff --exit-code --stat a59f998c5 HEAD -- Packages/ExperiencesRound03/GeodeLocksmith` on the committed tree, which held none of the drafts, exit 0, empty stat; the working-tree form above was not run |
| 2 | `baseline-head` | 600 (default) | `git diff --exit-code --stat 4012a4f6b HEAD -- Packages/ExperiencesRound03/GeodeLocksmith Packages/VisualCore/Sources/VisualCoreSimulation Packages/VisualCore/Sources/VisualCoreMath` | inputs unchanged since the clarify commit (empty on 2026-12-26 at `561d3e0fe`); as run (after the install, the same slip) exit 0, empty stat |
| 3 | `documented-decls-before` | 600 (default) | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2502-gl-api.txt --update` | `public declarations: 102; undocumented: 0` (read for this plan without `--update`, 2026-12-26); as run after the install on a `git archive` export of HEAD (`--root .build/r03g2502-head`, baseline `.build/r03g2502-gl-api-before.txt`): exit 0, "public declarations: 102; undocumented: 0" |
| 4 | `build` | 600 (default) | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | the install: the whole round-three package with the five Geode Locksmith files; as run exit 0 in 26.5 s, "Build complete! (24.24 sec)", no warning, no compile fix |
| 5 | `g2501-unchanged` | 600 (default) | `git diff --exit-code --stat a59f998c5 -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithLevel.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithGeode.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPlay.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPuzzle.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithCounterexampleTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithGeodeTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithLevelTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPlayTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPuzzleTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithTestFixtures.swift` | R03-G25-01's 10 files byte-identical (last changed in `a59f998c5`); as run exit 0, empty stat |
| 6 | `no-private-search` | 600 (default) | `git grep --no-index -L -e 'head += 1' -e 'prefix.append(0)' -e 'ProductSearch.run' -e 'CheapestSolution(' -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithReplay.swift` | exit 0 and both files listed: no own queue, odometer, search call or keeper (FR-R03G2502-001); the texts are absent from comments too; as run exit 0 listing both files |
| 7 | `no-judgement-memo` | 600 (default) | `git grep --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift` | exit 0 and the file listed (FR-R03G2502-002); as run exit 0, the solver file listed |
| 8 | `documented-decls` | 600 (default) | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2502-gl-api.txt --update` | `public declarations: 131; undocumented: 0` (102 + 29; the plan-time scratch compile printed 131); as run exit 0 with 131 and 0 |
| 9 | `documented-api` | 600 (default) | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/GeodeLocksmith` | game sources and tests; the plan-time copy read 28 VisualCore names (21 committed), all documented; as run PASS, "public VisualCore names: 1135; used by Packages/ExperiencesRound03/GeodeLocksmith: 30; documented: 30" (the plan copy's 28 plus `FingerprintChain` and `ShortestPathOutcome`, both from the tests) |
| 10 | `type-check-scan` | 600 (default) | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning naming a new Geode Locksmith file (the plan-time copy printed one, in `VisualCoreMath/Matrix.swift:125`, not this gate's); as run exit 0, "Build complete! (21.55 sec)", no warning at all |
| 11 | `host-core` | 600 (default) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` | first RECORD run: prints `RECORD replay-digest <hex>` (non-failing helper) and the probe's eight lines, exit 0; as run exit 0 in 40.6 s, "Test run with 120 tests in 8 suites passed after 19.915 seconds", `RECORD replay-digest` and `PROBE replay-digest` `ac62c557…0a3e` |
| 12 | `host-core-r2` | 600 (default) | same as row 11 | second RECORD run; the digest is pinned only if every line matching `^RECORD replay-digest [0-9a-f]{64}$` and `^PROBE replay-digest [0-9a-f]{64}$` in both logs agrees; as run exit 0 in 26.7 s, 120 tests in 8 suites (14.039 s), the same `ac62c557…0a3e` in all four lines of the two logs, so the lead pinned it |
| 13 | `host-core-r3` | 600 (default) | same as row 11 | after the pin: every test passes, comparing the digest; the eleven cannot-fire assertions pass; as run exit 0 in 18.8 s, 120 tests in 8 suites (7.493 s) with the pin; each of the eleven cannot-fire tests "passed" once |
| 14 | `probe` | 600 (default) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSolverProbeTests` | the eight `PROBE` lines of FR-R03G2502-010, each present exactly once; as run exit 0 in 9.2 s, "Test run with 4 tests in 1 suite passed after 0.183 seconds", each line once (`deep-work 211`, `worst-work 3145`), `PROBE replay-digest` equal to the pin |
| 15 | `api` | 600 (default) | `python3 scripts/check_public_api.py` | PASS; the rule: this gate adds no line. "public declarations: 6516" (read at `561d3e0fe`, 2026-12-26); the tick names any later foreign commit that moved the count; as run exit 0, "public declarations: 6516; undocumented: 0", PASS; R03-G18-04's lift `64eb91fc1` (VisualCoreScenes, +3 to 6519) landed after this run, not this gate's |
| 16 | `vc-unchanged` | 600 (default) | `git diff --exit-code --stat f5bdd1908 -- Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreParameters Packages/VisualCore/Sources/VisualCoreSimulation Packages/VisualCore/Tests/VisualCoreMathTests Packages/VisualCore/Tests/VisualCoreParametersTests Packages/VisualCore/Tests/VisualCoreSimulationTests` | from the specify commit; scoped as at R03-G24-02 so another gate's VisualCoreScenes or rendering change does not fail it (FR-R03G2502-013); as run exit 0, empty stat |
| 17 | `core-27` | 600 (default) | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing GeodeLocksmithCoreTests --result-name r03-g25-02-core-27` | parallel pair with 18; pinned digest; the gate's interface evidence runtime; as run on `61139930d`'s tree exit 0 in 22.0 s, "Test run with 120 tests in 8 suites passed after 7.151 seconds", `** TEST SUCCEEDED **` |
| 18 | `core-26` | 600 (default) | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing GeodeLocksmithCoreTests --result-name r03-g25-02-core-26` | parallel pair with 17; as run exit 0 in 21.7 s, 120 tests in 8 suites (7.503 s), `** TEST SUCCEEDED **` |
| 19 | `ci-mirror-a` | 600 (default) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` | the rule: group a's committed filter read from `ci.yml` at run time (`:296`, 8 names on 2026-12-26) and copied as one argument; once, alone, on the final tree (clarify Q17); within 540 s; a warning above 432 s; above 459 s the R03-G17-04 rule (§CI group timing); not run yet (T-033, after converge) |
| 20 | `script-tests-a` | 900 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | alone (no run-check, tick, ledger or agent write meanwhile, in this or another gate); as run exit 0 in 45.0 s, "Ran 557 tests" OK |
| 21 | `script-tests-b` | 900 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | alone; as run exit 0 in 22.7 s, "Ran 508 tests" OK |
| 22 | `script-tests-c` | 900 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | alone; as run exit 0 in 340.6 s, "Ran 356 tests" OK |
| 23 | `docs` | 600 (default) | `python3 scripts/validate_docs.py` | README, testing doc; as run exit 0, "PASS: 620 feature dossiers checked, 0 problems" |
| 24 | `ci-read` | 600 (default) | `gh run list --workflow ci.yml --branch main --limit 3` | after the pushes; never `gh run watch` on a queued run; a failure is fixed before the next gate; not run yet |
| 25 | `pin-set` | 600 (default) | `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithReplayTests.swift` | once, at the close after converge, before `catalog`; exit 0 and the file listed once no "RECORD" pin is left; not run yet (the pin holds the digest since `3451c631e`) |
| 26 | `catalog` | 600 (default) | `python3 scripts/build_catalog.py --check` | last, after any `planning_index.py build`; not run yet |

As argument lists (the run-check's `argv` after `--`), for the rows whose quoting matters:

```text
6   ["git", "grep", "--no-index", "-L", "-e", "head += 1", "-e", "prefix.append(0)", "-e", "ProductSearch.run",
     "-e", "CheapestSolution(", "--", "Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift",
     "Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithReplay.swift"]
19  ["timeout", "540", "swift", "test", "--package-path", "Packages/ExperiencesRound03", "--filter", FILTER]
     FILTER: the one-argument value of ci.yml:296, read at run time (8 names on 2026-12-26, as in the table)
20  ["python3", "scripts/test_scripts.py", "-k", "__main__.[A-L]*"]          (run-check --timeout 900)
25  ["git", "grep", "--no-index", "-L", "pinnedReplayDigest: String = \"RECORD\"", "--",
     "Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithReplayTests.swift"]
```

**Conditional run-checks (not among the 26):** each runs only if its trigger fires and is named in the tick that runs
it: `reference-1` (`python3 scripts/release_check.py --only reference-engine-xcframework
reference-build-projectm-ios-sim reference-clean`) and `reference-2` (`python3 scripts/release_check.py --only
reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
projectm-reference-ios26`), each alone with run-check `--timeout 900`, **only if this gate changes a VisualCore
file** (no task plans one; another gate's VisualCore change carries its own reference regression); `ci-mirror-d`,
`ci-mirror-e` and the next free `ci-mirror-a-rN` (group a past 459 s); the next free `ci-mirror-a-rN` also after a
change under `Packages` that follows row 19 (analyze A7); the next free `docs-rN` after a document change that
follows row 23 (reconcile, the mirror's seconds at T-033); the next free `ci-read-rN` (the row 24 argv with `--limit
10`) when the run that first contains the solver commit is not among the three listed; the next free `host-core-rN`
(a class above 30 s in two logs, a convergence source change, a failed run); the next free `-rN` of any row after a
failure or a change.

### Host SwiftPM commands

Rows 4, 10, 11 … 14 and 19 are the host commands; each goes in its own call (`run_in_background` when long, never a
trailing `&`), no two `swift test` runs of one package overlap, and nothing in the working tree is edited while one
compiles it. Every run stays under 540 s; a run that nears it is split by whole test classes into `<check>-a` and
`<check>-b`.

**Check names:** a rerun after a failure or a change takes the next free `-rN` of its stem; planned names never borrow
such a suffix except the RECORD runs `host-core-r2` and `host-core-r3`.

**Absence checks:** rows 6, 7 and 25 use `git grep --no-index -L <pattern> -- <file>`, which lists the file and exits
0 exactly when the pattern is absent, and exits 1 when it is present. `grep -L` is not used: the run-check resolves
`/usr/bin/grep` (BSD grep), whose exit status is inverted for this use (R03-G21-02 plan §Absence checks).

**The RECORD rule:** `GeodeLocksmithReplayTests.pinnedReplayDigest` starts as "RECORD"; the helper
`replayDigestIsPinned` prints `RECORD replay-digest <hex>` (and `RECORD replay-digest-model <hex>`) on every run, before
and after the pin, passes while the pin reads "RECORD" and compares once it holds a digest (analyze A5); never
`checkPin`, which records an Issue on "RECORD" (`GeodeLocksmithTestFixtures.swift:34`). The `PROBE replay-digest` line
belongs to the probe suite only (FR-R03G2502-010), so a run of the target prints each `PROBE` line once. After
`host-core` and `host-core-r2` exit 0 with agreeing `RECORD replay-digest` and `PROBE replay-digest` lines, the lead
writes the value in (one line); `host-core-r3` compares it; `pin-set` proves no "RECORD" is left. The model predicts
`ac62c557…` (spec §Model predictions; the plan-time scratch compile printed the same value); a differing Swift value is
traced to its cause in the model or the code and recorded in research §Tuning, never re-pinned silently. As run: the
value was the model's, so nothing was traced; it is pinned at `GeodeLocksmithReplayTests.swift:235`.

**Probe lines, each owned by one suite:** `GeodeLocksmithSolverProbeTests` prints, once per run, `PROBE replay-digest
<hex>`, `PROBE replay-digest-action15-v2 <hex>`, `PROBE replay-digest-empty <hex>` (test `replayDigests`), `PROBE
fx-small-ms <n>` (test `fxSmallAtTheDefaultBudget`), `PROBE deep-ms <n>` and `PROBE deep-work <n>` (test
`deepAtTheDefaultBudget`, model 211), `PROBE worst-ms <n>` and `PROBE worst-work <n>` (test `worstAtTheDefaultBudget`,
model 3,145). No other suite of the target prints a line starting `PROBE `. There is no worst suite and no fallback: the
worst search is 3,145 nodes, 949 ms in the plan-time debug copy under load (as measured: `PROBE worst-ms` 183 alone, 651
… 1,404 inside the host target runs, 748 and 740 on the simulators; `PROBE worst-work 3145` and `deep-work 211` in every
log).

**CI group timing (FR-R03G2502-014; research S12):** `GeodeLocksmith` is in group a of `round03-host-tests` (job limit
45 minutes, `ci.yml:286`; filter `ci.yml:296`; the join comment `:292 … 294`). Last local mirror:
`R03-G23-02.ci-mirror-a` 379.7 s of 540 s (8 names), with the Geode Locksmith bundle 1.8 s (70 tests in 5 suites) and
the Snowflake Foundry bundle 10.3 s (71 tests). The bundles run one after another and the suites of one bundle in
parallel, so the three new suites add about the time of the slowest: the plan-time copy ran 77 tests in 7 suites (the 70
committed and 7 trial tests, the full sweep among them) in 7.2 s, about 5.4 s over the committed 1.8 s. Both R03-G24-02
(Snowflake Foundry; its estimate 5 … 15 s) and this feature join group a, so group a is estimated at 379.7 + (5 … 15) +
(5 … 10) ≈ 390 … 405 s with both games' suites (385 … 390 s with this gate's alone), under 432 s by at least 27 s and
under 459 s by at least 54 s; no game moves. `ci-mirror-a` runs on this gate's final tree; the tick names whether
R03-G24-02's solver suites are in it, and if they land later, R03-G24-02's own `ci-mirror-a` is the run that measures
both games (the mirror that runs after whichever gate's suites land last; analyze A8). The estimate is re-read against
that run. Above 432 s (80 %) the record notes a warning; past 459 s (85 %) group a's heaviest game moves to group d if
`ci-mirror-d` stays under 432 s, else to a new group e (R03-G17-04's rule), with the conditional run-checks
`ci-mirror-d`, `ci-mirror-e` and the next free `ci-mirror-a-rN`; then `ci.yml` gets its own hunk with a dated comment
naming the seconds (one writer of `ci.yml` at a time). No VisualCore file changes, so no SwiftPM cache key moves. As run
so far: R03-G24-02's `ci-mirror-a` (344.1 s, exit 0) ran after this gate's solver commit, so it measured both games'
solver suites (the Geode Locksmith bundle "120 tests in 8 suites passed after 8.077 seconds"), below the estimate and
far under 432 s; this gate's own `ci-mirror-a` still runs once on its final tree (T-033).

**Simulator matrix:** `sim-27.2` (the gate's interface evidence runtime) and `sim-26.5`, through
`scripts/xcodebuild_package.py` (bounded by `--max-seconds`, default 540), run as a parallel pair after `pgrep -fl
xcodebuild` shows no run of this repository. No app test, no UI test, no audit (`VC_RUN_AUDITS` unset). Simulators are
chosen by runtime, never by an identifier from an old log. The result bundles (`r03-g25-02-core-27`,
`r03-g25-02-core-26`) stay out of git (CLAUDE.md rule 11); a simulator result is never device evidence (rule 9). As run:
`core-27` and `core-26` as a parallel pair on `61139930d`'s tree after an empty `pgrep`, no owner step needed.

**XcodeGen:** none. No new target, no app file, no UI test folder, no `project.yml` change; Geode Locksmith is linked
into the app only at its integration gate X-R03-G25.

**Device automation:** prepared but disabled. Pure logic, no device item; device rows start only after
ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`), then D1 → D2 → D3. Any later device
observation of this solver is tagged for after the lock.

**Deterministic fixture format:** levels built in Swift through R03-G25-01's
`GeodeLocksmithFixtures.level(_:rings:crystals:start:locked:target:budget:certified:)` (`:70`; ids "r03-g25-" +
name; crystals and target as row-major "q.r" texts; the start as a model line such as "51/1/1"): R03-G25-01's ten
fixtures (read-only), the data-only `r03-g25-cx-pinned` (locked's data with both rings locked, flagged; `74f00464…`),
`r03-g25-cx-short` (fx-small's data with budget 3; `b249cc15…`), `r03-g25-cx-flag` (locked's data, flagged;
`4beb07fb…`) and `r03-g25-worst` (`539d8d2e…`), and the 12 seeded levels of spec §Model predictions as literals (rings,
crystals, start, locked rings, budget, flag, target cells; full fingerprints from the model's output). Expected rows
are a literal table of `;`-separated lines parsed in a loop into `GeodeLocksmithModelRow` (no nested closure or
nested array literals, CI type-check lesson). Every value except the replay digest is a model prediction asserted
directly (the validator's explored counts included, amendment A2); the digest follows the RECORD rule. A level the
initializer refuses, or a value that differs, is traced to its cause in the model or the code and recorded in
research §Tuning, never re-pinned to the Swift output.

**Search observation:** the internal `searched(_:start:budget:)` returns the result, the sizes and the raw outcome;
`solve` forwards to it. Tests read it through `@testable import` for the variable shape (sizes = `domainSizes`, 2 … 5
entries), the node bound and the cannot-fire rows 1, 3 and 4.

## Implementation decisions as measured

Recorded at the reconcile (2026-12-26, T-R03G2502-030) from the run-check logs and the installed files; research §Tuning
has the per-run readings.

- **One install, no fix.** The five agent files went in as one install (T-019): they came from one compiled scratch tree
  with the frozen names, so no cross-agent reference needed a fix; `build` exit 0 with no compile error and no warning,
  and no first line of the contract changed (`documented-decls` 131, 0 undocumented, as T-002's scratch compile).
- **Baselines after the install (slip).** T-001 was not run before the install; `baseline-committed`, `baseline-head`
  and `documented-decls-before` were run afterwards against the committed tree (which held none of the drafts) and on a
  `git archive` export of HEAD: all exit 0, both diffs empty, 102 declarations with 0 undocumented; T-001's tick records
  the slip.
- **Model values held on the first run.** `host-core` passed every assertion of the 30 solver, 16 replay and 4 probe
  tests (the 26 rows, the 16 fingerprints, the certificates and the 27 replay-script rows unchanged); no test was tuned
  and no value traced.
- **The RECORD pair agreed with the model.** `host-core` and `host-core-r2` printed `RECORD replay-digest` and `PROBE
  replay-digest` `ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e`, equal to the model; the lead pinned
  it (`GeodeLocksmithReplayTests.swift:235`) and `host-core-r3`, `core-27` and `core-26` compared it. The witness,
  action-15 and empty-list digests printed equal to the model in all five target logs.
- **No worst suite.** The default budget 20,000 decides every level: `PROBE worst-work 3145` and `deep-work 211` in
  every log; `worst-ms` 183 alone, 1,404 / 1,183 / 651 inside the host target runs and 748 / 740 on the simulators;
  `deep-ms` 4 alone, 5 / 20 / 9 and 10 / 12; `fx-small-ms` 2 alone, 3 / 3 / 4 and 5 / 4.
- **Every class below the 30 s line, so no conditional `host-core-rN` split.** "Passed after" (wall time of a parallel
  run) on the host (`host-core` / `-r2` / `-r3`): solver 19.9 / 14.0 / 7.5 s, replay 8.5 / 7.1 / 4.6 s, probe 4.2 / 4.2
  / 2.7 s; on the simulators (`core-27` / `core-26`): solver 7.2 / 7.5 s, replay 4.3 / 5.0 s, probe 2.3 / 2.4 s; the
  whole target 19.9 / 14.0 / 7.5 s on the host (the first run right after the build, on a shared machine) and 7.2 / 7.5
  s on the simulators.
- **Probe ownership held.** Every target log printed each of the eight `PROBE` lines once and the replay helper's two
  `RECORD` lines once; no other suite printed a `PROBE ` line.
- **VisualCore use.** `documented-api` counts 30 VisualCore names used by the game sources and tests (the plan-time copy
  read 28; the two more are `FingerprintChain` and `ShortestPathOutcome`), all documented; `api` stayed at 6516 and
  `vc-unchanged` is empty, so the reference chunks stay conditional and did not run.
- **Type-check scan clean.** `type-check-scan` printed no warning at all (the plan-time copy's `Matrix.swift:125`
  warning did not appear).
- **Fixture use.** As installed the replay file keeps its own private `ReplayLevels` (`:134`; `model(_:)` `:198` gives
  one model level by id) and the solver suite a `load` helper (`:528`) for its in-test levels; contracts/solver.md
  §Tests lists both.
- **Group a.** R03-G24-02's `ci-mirror-a` (344.1 s) ran after this gate's solver commit and held both games' new suites
  (§CI group timing); no game moves.
- **Open at the reconcile.** `ci-mirror-a` (row 19, after converge), `ci-read`, `pin-set` and `catalog` have not run;
  this gate's own group a reading therefore follows at T-033.

## Spec amendments (found by this plan; applied to spec.md with the plan commit)

- **A1 Refusal count.** SC-R03G2502-003 says "9 of 9 invalid requests are refused before any work", while spec §Model
  predictions (Refusals) and the model list 10 (budget 0, budget 100,000,001, budget 0 with a 1-turn start, the six
  malformed fx-small starts and locked from `01/2/0`); User Story 2 scenario 2 names 9 because it leaves out the
  combined budget-first case. SC-003 becomes "10 of 10 invalid requests (the budget first when both are wrong)".
- **A2 Validator counts asserted.** Spec §Model predictions calls the validator's explored counts "soft; printed and
  compared at the first host run". The plan-time scratch compile reproduced all nine exactly (research §1), so they
  are asserted directly like every other model value (R03-G24-02 checklist CHK030); the note becomes "asserted".
- **A3 Oracle counts independent of the hash seed.** The tests assert the breadth-first discovered counts (fx-small
  191 … sd-12 4,419) and the validator's explored counts; spec §Nonfunctional guardrails gains: Swift's per-process
  hash seed changes only `PuzzleShortestPath`'s slot order, never which states are found or their discovery order
  (`PuzzleShortestPath.swift:117 … 118`), and `PuzzleValidator` keeps its states in discovery order with a dictionary
  for lookup only (`PuzzleValidator.swift:73`), so the counts are the same in every process (R03-G24-02 checklist
  CHK047).
- **A4 Memory by arithmetic.** Spec §Nonfunctional guardrails says memory is "under 1 MB by arithmetic" and then
  "Measured on the host only"; nothing measures memory. The sentence becomes "Bounded by arithmetic, not measured
  (plan §Memory budget); device memory waits for the device campaign" (R03-G24-02 checklist CHK048).

## Pre-mortem: Crystal solids visual complexity

*Failure imagined:* the shipped Geode Locksmith draws the rings as iridescent concentric shells with sparkling
interior facets (beveled polyhedra, faceted signed-distance fields, instanced lattices and faux dispersion, round3.md
line 26686), and the player sees a crystal lit inside the key that the CPU left outside, a cut drawn across a cell the
integer half-plane does not cut, a ring drawn mid-turn that reads as a seventh position, a refracted facet that shows
a crystal through the cut, a level marked impossible that a player solves, a "unique" level with a second opening
state, a hint with more edits than needed, a hint that turns a locked ring, or a contrast that does not fail the commit
it is shown with.

*Causes guarded against:*

- A prefix judged too eagerly (a target cell called missing while an unknown ring could still place it): the search
  judges prefixes only through the committed `firstViolation`, whose violations depend only on fixed values; the
  full-vector and prefix sweeps (79,806 vectors, 15,968 proper prefixes) and the plain enumeration through
  `GeodeLocksmithPlain` check every count.
- A flag trusted instead of the geode (`r03-g25-cx-flag`): a 3-edit witness with `contradictsFlag` true and `verify`
  false; a `judge`-based search reports 0 solutions there (plan-time scratch: 0).
- A locked ring turned by a lock-blind search (`r03-g25-cx-pinned`): `unsolvable(work: 37)` with a 30-entry
  certificate over 30 states, the start `10/4/0` refused `start("board")`, the play's g1+ refused `lockedRing`;
  the same data with no lock is solved at `10/4/0` (work 91, cut+ cut+ g1+).
- A witness longer than the level budget (`r03-g25-cx-short`): the fourth edit refused `budgetExhausted`, the commit
  `failedCommit:missing:2.-1` at `42/2/1`, `verify` false.
- The wrong cost (`r03-g25-sd-08`): the unit-cost overload keeps `01/1/-1`, 5 edits on a budget of 3; the ring-and-line
  cost keeps `04/2/-1`, 3 edits (`unitCostKeepsAFartherTarget`).
- A contrast that is no rejection case: `PuzzleContrast.first` skips moves that still solve; on 11 of 11 eligible
  levels the commit after witness and contrast reports the contrast's reason.
- Visual complexity in later gates: the truth is the integer readout (`readout`, `key`, the judgement). The scene
  (R03-G25-04 … 05) must light a crystal as opened only when `GeodeLocksmithGeode.key` lists it for the shown state,
  draw the cut plane strictly between the last row it keeps (n·(q, r) = offset) and the first it drops (offset + 1),
  never through a cell centre; keep bevels, facets, dispersion and sparkle inside the cell a crystal occupies; ease a
  ring turn or a cut slide only for display (no intermediate angle is judged, lit or announced, and the readout
  changes only at the edit); keep the six-fold ring positions exact (`HexCell.rotated(by:)`, never a rotated float
  approximation); show every locked ring's lock; and play a hint by `GeodeLocksmithReplay.actions(for:in:)` so the
  drawn sequence is the verified one. A drawn key set must equal `key` for the shown state; Reduce Motion replaces
  the animated turn by the final position.

*Residual risk:* none from the budget: the default 20,000 decides every valid level (10,885 nodes at most; 3,145
found). A later raise of `GeodeLocksmithLevel.maxRings` (`:172`), `turnCount` (`:174`) or `normalCount` (`:176`)
fails the bound test `defaultBudgetDecidesEveryLevel` and forces a recorded default change. R03-G25-03's curriculum
caps (solver depth 14 … 50 moves per world, against at most 18 edits here) are its own decision (spec §Assumptions).

## Rollback

Revert the solver commit (adds five files; no existing source file changes), then the documents commits. Every
R03-G25-01 pin and file is unchanged at each step, and no VisualCore or shared file was touched.

## Complexity Tracking

None. The Constitution Check has no violation.
