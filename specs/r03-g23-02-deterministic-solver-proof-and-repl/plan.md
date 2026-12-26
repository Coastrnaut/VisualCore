# Implementation Plan: R03-G23-02 — Aurora Geode: deterministic solver, proof and replay

**Branch**: `r03-g23-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g23-02-deterministic-solver-proof-and-repl/spec.md` (clarified at
commit `2f56ad1ab`; the specify session's decisions Q1 … Q14 and the clarify session's three answers, both binding;
five factual amendments P1 … P5 of 2026-12-26 found by this plan, spec §Amendments 2026-12-26)

Everything named below as a new file, type, member, test or check value was a proposal at plan time and reads as
installed (reconciled 2026-12-26, T-R03G2302-033): the six files are in the solver commit `0135a624e` and the group move
in `bfb3a760a`, with no contract signature change; the committed inputs are those listed in research.md §0, each with
its file and line. Unlike R03-G22-02, the two proposed Core files were compiled at
plan time in a scratch copy (research §1: build complete, 140 declarations, the committed 70 tests green, model rows
reproduced; scratch, not evidence); T-002 at tasks repeats the compile with the test-side fixture API. Expected values
come from the independent g2302 model (`.autonomy/private/lead-scripts/g2302`; `VC_REPO=<repo> python3 run_all.py`
from a copy; prediction digest `f5a7c8a392427d77adc138f840c524682da192a3830e19d9d9de6680b7a1a29d`, re-run from a copy
for this plan on 2026-12-26: equal; "pins equal 27 of 27").

## Summary

Add an exact, budgeted solver to `AuroraGeodeCore` over the committed shared pieces, with no VisualCore change
(spec clarify Q2):

1. **Solver** (`AuroraGeodeSolver.solve`): first the committed `ProductSearch.run(domainSizes:budget:keepLimit:
   violated:onSolution:)` (`ProductRefutation.swift:104`) with `AuroraGeodeCrystal.domainSizes(level)`
   (`AuroraGeodeCrystal.swift:266`: per free source 8 aims, then its interior-point index), the budget, keep limit
   65,536 and `AuroraGeodeCrystal.firstViolation` (`:296`) as `violated`; it counts every solving setting and keeps the
   refutation certificate. Then, with the rest of the budget, the committed `PuzzleShortestPath.search(_:from:budget:
   isGoal:)` (`PuzzleShortestPath.swift:63`) over the public `AuroraGeodePuzzle` (`AuroraGeodePuzzle.swift:18`) from
   the start with the goal `isSolved` (`:57`, the physical judgement). Results `solved`, `trivial`, `stranded`,
   `unsolvable`, `undecided`; the target is re-judged by `physicalJudge` (`AuroraGeodeCrystal.swift:202`); one
   contrast through `PuzzleContrast.first` (`PuzzleContrast.swift:22`). No memo (Q13). Work = enumeration nodes +
   discovered settings ≤ 840,465 for every valid level with at most two free sources, below `defaultBudget` 1,000,000.
2. **Replay and checkers** (`AuroraGeodeReplay`): the digest over `PuzzleReplay`/`FingerprintChain`, witness actions,
   the witness checker, the certificate checker over `RefutationChecker`, the R03-F07 parts.
3. **Board rule** `AuroraGeodePuzzle.isBoard(_:)` in an additive extension inside the new solver file, so no
   R03-G23-01 file is edited.
4. **CI group move** (FR-R03G2302-014): `AuroraGeode`, `SnowflakeFoundry` and `GeodeLocksmith` leave
   `round03-host-tests` group c (`ci.yml:312`) for group a (`ci.yml:292`), measured before and after.

**Worst level, settled at plan (clarify Q3; spec amendment P1):** the default-budget search of `r03-g23-worst` took
114,834 ms alone in a scratch host debug build (load average 23; `unsolvable`, work 425,745, certificate nil) and
155,894 ms beside other suites (load 42), far above 25 s, so **the fallback applies**: `AuroraGeodeSolverWorstTests`
runs it at budget 10,000 only (`undecided(work: 10000)`; 4,726 ms alone in the same loaded build, about 1.7 s scaled
to the last group-c mirror's load), and the 425,745 row is bounded by arithmetic from the model. Budget 100,000 was
measured at 29,630 ms alone and rejected (at the 30 s class line; CI runners about 3x slower; lead, 2026-12-26).

## Technical Context

**Language/Version**: Swift 6 (strict concurrency; pure value types, `Sendable`); Swift Testing (`import Testing`).

**Primary Dependencies**: R03-G23-01's Core (`AuroraGeodeLevel`, `AuroraGeodeSetting`, `AuroraGeodeSource`,
`AuroraGeodeEdit`, `AuroraGeodeEditKind`, `AuroraGeodeJudgement`, `AuroraGeodeCrystal`, `AuroraGeodePlay`,
`AuroraGeodeAction`, `ActionRejected`, `AuroraGeodePuzzle`); from VisualCoreSimulation, all committed and unchanged
since `73db5de29`: `ProductSearch` (`ProductRefutation.swift:80`), `ProductSearchOutcome` (`:67`),
`ProductSearchError` (`:44`), `ProductRefutation` (`:21`), `RefutationEntry` (`:10`), `RefutationChecker` (`:195`,
`verify` `:211`), `RefutationError` (`:166`), `PuzzleShortestPath` (`PuzzleShortestPath.swift:63`),
`ShortestPathOutcome` (`:27`), `ShortestPathError` (`:11`), `PuzzleContrast` (`PuzzleContrast.swift:22`),
`PuzzleReplay` (`PuzzleReplay.swift:24`, `:49`), `FingerprintChain` (through `PuzzleReplay`), `PuzzleValidator`
(tests, `PuzzleValidator.swift:26`), `ReasonCodedError` (`ReasonCodedError.swift:8`). `AuroraGeodeCore` already
depends on VisualCoreMath and VisualCoreSimulation (`Packages/ExperiencesRound03/Package.swift:129 … 137` at HEAD
`b6bd87fef`; `:127 … 135` at plan, before R03-G17-04's `c1b2ce99d` added its scene test target; analyze A14): no
manifest change.

**Storage**: none. Witnesses and certificates are values; R03-G23-03 stores them.

**Testing**: host `swift test` (SwiftPM) for `Packages/ExperiencesRound03` (`AuroraGeodeCoreTests`: R03-G23-01's 70
tests in 5 suites, read from the committed files: 12 + 18 + 14 + 19 + 7 `@Test`; four new suites installed with 23,
2, 12 and 3 tests, 110 tests in 9 suites in all, as logged by `host-core` ×3, `core-27` and `core-26`); simulators
through `scripts/xcodebuild_package.py`.

**Target Platform**: iOS 26+ (simulators `sim-27.2`, `sim-26.5`), macOS 15 host for `swift test`.

**Project Type**: pure-logic Swift package module. No XcodeGen change (see §XcodeGen).

**Performance Goals**: work counted in enumeration nodes and discovered settings, never timed. Model: fx-small 2,366,
cx-collide 1,937, cx-detour 3,413 (the largest small-level work), the 24 small levels 14,655 together (the sum of spec
§Model predictions' work column), `r03-g23-worst` 425,745 (the enumeration half of the bound, attained). Plan-time
scratch measurements (research §Measurements; debug, loaded, not evidence): worst at the default budget 114.8 s, at
100,000 29.6 s, at 10,000 4.7 s; wide at 10,000 7.9 s; fx-small 0.2 s; cx-detour 1.1 s. Measured again at implement only
(spec §Lessons): `PROBE fx-small-ms`, `PROBE wide-ms`, `PROBE worst-ms`; as printed: 159, 2,771 and 1,516 ms in the
`probe` run (the two suites alone), 441 … 505, 7,281 … 7,819 and 3,621 … 3,694 ms in the three parallel `host-core`
runs, 498 / 535, 9,183 / 9,019 and 4,502 / 4,853 ms on `sim-27.2` / `sim-26.5` (research §Tuning). Each test
class under 30 s locally (printed, not asserted); under the fallback the class nearest the line is the solver suite,
whose full-vector sweep took 12,966 ms for 12 levels under load (about 18.6 s for 24 under load, about 7 s unloaded;
research §Measurements); the worst suite's one 10,000-node search is about 1.7 … 4.7 s. As installed the slowest new
suite is the solver suite, 15.8 … 15.9 s in the host-core logs, 17.6 / 17.7 s on the simulators and 14.2 s in
`ci-mirror-a`; no class passed 30 s, so no split.

**Constraints**: integers only; no clock (except the printed times of the probe and the worst suite, in tests), no
random source, no floating point; the solver is a pure function of level, start and budget; no R03-G23-01 file or pin
changes; no VisualCore change, so the API baseline gains no line.

**Scale/Scope**: 2 new game sources + 4 new game test files in existing target paths; one `ci.yml` edit (two filter
lines and a comment); README and the testing doc.

### Memory budget (arithmetic, not measured)

- The enumeration: one prefix of at most 8 `Int` (4 free sources × 2 variables; `ProductSearch.maxVariables` is 64,
  `ProductRefutation.swift:82`). No state set, no memo.
- One `firstViolation` per node: one `interior` list of at most 81 points (`AuroraGeodeCrystal.swift:137 … 147`,
  scanning at most 121 lattice points), at most 4 sources' fans of 3 bands and an 8-entry mask; released before the
  next node.
- The certificate: at most 65,536 entries of at most 8 `Int` (about 120 … 150 bytes each), under about 10 MB; a
  finished valid two-free-source search either keeps all its entries (at most the work) or drops them above the limit
  (`refutation` nil). Largest kept in the tests: cx-detour's 1,741 entries (about 0.26 MB at 150 bytes each).
- The walk: the shared table of discovered settings (an array of at most 4 sources, about 0.2 KB per entry with the
  table's slots) up to the rest of the budget; at most 414,720 boards (about 83 MB) for the largest two-free-source
  level; in the tests at most 1,573 (fx-small; about 0.3 MB). The worst test (budget 10,000) never walks: its
  enumeration stops unfinished and drops its certificate; so do wide's searches at 10,000 and 1,000.
- Tests: the plain count and reach (`AuroraGeodeFixtures.allSettings`, `AuroraGeodeReference.reachable`) hold at most
  5,760 settings of one level at a time; the full-vector sweep at most one vector. Under about 20 MB together.
- Device memory waits for the device campaign after ImplementationLock-100.

### Numeric stability

- All quantities are small integers: aims 0 … 7, coordinates 0 … 10, interior indices 0 … 80, at most 8 variables,
  edit counts ≤ 40 (`maxBudget`, `AuroraGeodeLevel.swift:179`), solution counts ≤ 648² (= 419,904) for two free
  sources and ≤ 8⁴ · 81⁴ for four (far below `ProductSearch`'s saturation), work ≤ 100,000,000. No floating point in
  the solver, checkers or replay.
- Ray exits are exact fraction comparisons in the committed `HalfSpace.firstExits` (R03-G23-01); this gate adds no
  geometry. The archived numeric risks ("zero-area faces, z-order transparencies, unmanifold mesh", round3.md line
  24545) do not reach the truth (spec clarify Q14).
- The target is re-judged by `physicalJudge` before it is returned; a disagreement with the walk's goal gives
  `undecided`, never a wrong witness.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering; nothing touches GL, EGL, ANGLE or GLSL. | PASS |
| II App-neutral public API | No VisualCore change (clarify Q2): both algorithmic steps are committed and shared; the game types (result, witness, contrast, errors, replay adapter) stay in `AuroraGeodeCore`; `///` docs on every declaration; the API baseline unchanged (`api`). | PASS |
| II-a Preserve the reference | Untouched; VisualCore unchanged (`vc-unchanged`), so rule 13 asks no reference regression. `reference-1` and `reference-2` are planned as the round-three solver-gate standard (every R03-G01-02 … R03-G22-02 ran them), alone; the spec's §Exit gates lists both. | PASS |
| III GPU lifecycle and threads | Pure values; closures non-escaping; no context, no thread, no actor. | PASS |
| IV Host-testable, test-first | Plain enumeration and breadth-first reach through R03-G23-01's `AuroraGeodeReference`, the full-vector sweep, tampered certificates and witnesses, `PuzzleValidator`, model values, the replay digest pinned by the RECORD rule; R03-G23-01's unchanged 70 tests and 27 pins as the regression oracle. | PASS |
| V Implementation before devices | No device item; device rows only after ImplementationLock-100. | PASS |
| VI Evidence over assertion | A run-check for every exit gate below; digest pinned on 3 runtimes; the worst-level fallback recorded as a dated spec amendment with its measurement. | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS |
| VIII Public APIs, privacy | Pure Swift; no network, no private API, no SDK. | PASS |
| IX Bounded untrusted input | Budget 1 … 100,000,000 and the board rule validated with typed errors before any work; memory bounded by the certificate limit, 8 variables and the budget. | PASS |
| X Licensing and provenance | Original code; textbook depth-first enumeration with refutation and breadth-first search; source `round3.md` lines 24533 … 25597 (the R03-G23-02 prompt at line 24688). | PASS |
| XI One app | No target, scheme or bundle identifier (`r03-g23.aurora-geode`, premium, unchanged). | PASS |
| XII One purchase, no advertising | Unaffected (UA-F08); nothing unlocks or gates a level. | PASS |
| XIII Code-driven visuals | No visuals in this feature. | PASS |

Post-design re-check (after data-model.md and contracts/solver.md): unchanged, every principle passes.

**Module ownership (Principle II):** `VisualCoreSimulation` owns the enumeration, certificate, checker, breadth-first
walk, contrast, replay and chain; `AuroraGeodeCore` owns the board rule, the variable → source mapping (through the
committed `setting(_:values:)`), the physical re-judgement, the contrast reason, the result and witness types and the
replay adapter. The about 40 lines of typed glue are not lifted (research S1).

## Architecture and flow

```text
VisualCoreMath (unchanged)        HalfSpace.firstExits / isStrictlyInside (inside the crystal's rules only)
VisualCoreSimulation (unchanged)  ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)   [:104]
                                     └─▶ ProductSearchOutcome(work, finished, solutionCount, refutation)
                                  PuzzleShortestPath.search(_:from:budget:isGoal:)                       [:63]
                                     └─▶ found(moves, target, explored) | exhausted(explored) | unfinished(explored)
                                  RefutationChecker.verify · PuzzleContrast.first · PuzzleReplay.digest/replayed
                                  FingerprintChain · PuzzleValidator (tests)

AuroraGeodeCore
  AuroraGeodePuzzle.isBoard(setting)                     (additive extension in AuroraGeodeSolver.swift)
  AuroraGeodeSolver.solve(level, start, budget) ─▶ searched(...) (internal; result, sizes, outcomes, walk budget)
    budget 1 … 100,000,000 else .budget(n) · isBoard(origin) else .start("board")
    search = ProductSearch.run(domainSizes(level), budget, keepLimit 65,536,
               violated: { firstViolation(level, prefix: $0) }, onSolution: { _ in })  ← one judgement per node
      throws .budget → .budget(budget) · other refusal → undecided(work: 0)
      !finished → undecided(work) · solutionCount 0 → unsolvable(work, certificate)
    rest = budget − search.work; rest < 1 → undecided(work: search.work)
    walk = PuzzleShortestPath.search(AuroraGeodePuzzle(level:), from: origin, budget: rest, isGoal: isSolved)
      refusal → undecided(work: search.work)
      found: physicalJudge(target) ≠ solved → undecided(work + explored)
             contrast = PuzzleContrast.first(puzzle, from: target) { physicalJudge ≠ solved }
             moves empty → trivial(witness) else solved(witness); contradictsFlag = level.certifiedImpossible
      exhausted → stranded(solutionCount, reachable: explored, work, certificate)
      unfinished → undecided(work: search.work + explored)
  AuroraGeodeReplay
    digest = PuzzleReplay.digest(from: AuroraGeodePlay(level:), apply: _ = play.apply(a), fingerprint:)
    actions(for:in:) · verify(_:witness:) · verifyCertificate(_:_:) · pipelineParts(_:)
```

### Call and data flow

1. Caller → `AuroraGeodeSolver.solve(level, start: nil, budget: 1,000,000)`; `start` nil means `level.startSetting`
   (`AuroraGeodeLevel.swift:342`).
2. Guards before any node: budget range, then `AuroraGeodePuzzle(level:).isBoard(origin)` (research S4).
3. The enumeration does not read the start (Q1): it visits every setting of the free sources in odometer order and
   calls `violated` once per visited node, the root included. `firstViolation` (`AuroraGeodeCrystal.swift:296`,
   through the internal `violations` `:556 … 597`) fills locked sources as stored and decided free sources from the
   prefix (`filled`, `:542`); on a proper prefix only constraints 0 (shared point) and 2 (stray band) can fire
   (`:571 … 587`), on a full prefix also 1 (dark band) (`:588 … 595`). Sound on prefixes, exact on full vectors (model
   `sound.py`: 38,232 full vectors agree, 4,392 proper prefixes sound; R03-G23-01 decision 8).
4. The walk starts at the origin, tests it first, then discovers successors in `moves` order (`:213`: free sources
   ascending, turns, then steps); a found target is the first solved setting in discovery order at the least depth.
5. Result assembly as above; the contrast costs at most 60 physical judgements (`moves` lists at most 4 · (7 + 8)) and
   is not counted as work.
6. Checkers (replay file) consume only the level, the public crystal and play rules and the witness or certificate;
   they never call the solver.

### Package dependency graph (unchanged edges)

```text
AuroraGeodeCore ──────▶ VisualCoreSimulation ─────▶ VisualCoreMath, VisualCoreParameters
        └─────────────────────────────────────────▶ VisualCoreMath
AuroraGeodeCoreTests ─▶ AuroraGeodeCore, VisualCoreSimulation, VisualCoreMath
```

No new product, target or edge (`Package.swift:95`, `:129 … 137` at `b6bd87fef`); no `Package.swift` is edited by
this gate.

### Context lifecycle and CPU/renderer isolation

- No context lifecycle: no GL, no EGL, no render host, no GLSL change. The solver and the checkers run synchronously on
  the caller's thread and hold no state between calls; no actor, no main-actor isolation, no thread affinity. Swift
  Testing runs the new suites in parallel with R03-G23-01's; the worst level is searched only in its own suite
  (`AuroraGeodeSolverWorstTests`, one search at 10,000), never in the probe, which reads `worst-ms` and `worst-work`
  from that suite's lines. Every run filtered by `AuroraGeodeCoreTests` or `AuroraGeode` (`host-core` ×3, `probe`,
  `core-27`, `core-26`, `ci-mirror-a`) runs it once.
- CPU/renderer isolation: the solver reads the level's integers and the crystal's exact judgements only, never render
  state, camera, colour, caustics or interpolation. The scene gates (R03-G23-04 … 05) portray the crystal; they cannot
  change a verdict.

### ADR notes

None new. Packaging follows ADR-0009 (one app; no target, bundle identifier, scheme or listing); constitution 2.0.0
is ADR-0010, untouched. No lift, so no ADR-style lift record; the decision not to lift the typed glue is recorded as
research S1 (context, decision, consequences, alternatives).

## Public API (contract)

See [contracts/solver.md](contracts/solver.md); data in [data-model.md](data-model.md); decisions in
[research.md](research.md).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g23-02-deterministic-solver-proof-and-repl/
├── spec.md              # /speckit-specify + /speckit-clarify output (amended P1 … P5 at plan)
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
Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift                  new, 280 lines (agent B)
Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeReplay.swift                  new, 150 lines (agent D)
Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverTests.swift        new, 984 lines, 23 tests (C)
Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverWorstTests.swift   new, 80 lines, 2 tests (C)
Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeReplayTests.swift        new, 841 lines, 12 tests (D)
Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeSolverProbeTests.swift   new, 108 lines, 3 tests (D)
.github/workflows/ci.yml                                                              group move (lead, bfb3a760a)
README.md, docs/automatedtesting.md                                                   lead
```

The six game files were added by `0135a624e`; `716cef225` rewrote the pin's doc comment in
`AuroraGeodeReplayTests.swift` (now `:235 … 237`) and T-R03G2302-038 added assertions to two of its tests; the agent
letters are the files' headers.

**Structure Decision**: the solver lives in the existing `AuroraGeodeCore` module and its test target (existing target
paths `AuroraGeode/Core` and `AuroraGeode/CoreTests`, `Package.swift:132`, `:137`; `Package.swift` unchanged by this
gate).
R03-G23-01's ten files and 27 pins are untouched. The tests reuse `AuroraGeodeFixtures`, `AuroraGeodeReference` and
`AuroraGeodeLCG` (`AuroraGeodeTestFixtures.swift`, read-only) and add their own levels (`r03-g23-cx-boxed`,
`r03-g23-cx-detour`, `r03-g23-cx-flag`, `r03-g23-worst`, `r03-g23-sf-01` … `-12`) in `AuroraGeodeSolverFixtures`
inside the solver test file.

### File ownership and the parallel-agent split

| Owner | Files | Hands over |
|---|---|---|
| Lead | installs every agent file; the `ci.yml` group move (one writer of `ci.yml`, coordinated with R03-G17-04); `README.md`; `docs/automatedtesting.md`; the digest pin (one line of D's replay test file, after two agreeing runs); no `Package.swift`, VisualCore or R03-G23-01 file | builds; pins by the RECORD rule; runs every check; ticks; commits; pushes |
| B (solver) | `AuroraGeodeSolver.swift` | `AuroraGeodeSolverError`, `AuroraGeodeContrast`, `AuroraGeodeWitness`, `AuroraGeodeSolverResult`, `AuroraGeodeSolver` (`solve`, `searched`, `contrast`), the `isBoard` extension; calls the two committed steps by their signatures |
| C (solver tests, fixtures, worst suite) | `AuroraGeodeSolverTests.swift`, `AuroraGeodeSolverWorstTests.swift` | `AuroraGeodeModelRow`, `AuroraGeodeSolverFixtures` (data-only and seeded levels, the 24-row table, plain count and reach over `AuroraGeodeReference`); the 23 + 2 tests of contract §Tests; the worst suite prints `PROBE worst-ms` and `PROBE worst-work` |
| D (replay, replay tests, probe) | `AuroraGeodeReplay.swift`, `AuroraGeodeReplayTests.swift`, `AuroraGeodeSolverProbeTests.swift` | digest, actions, witness and certificate checkers, R03-F07 parts; `AuroraGeodeReplayScript`, the non-failing pin helper `replayDigestIsPinned` and `pinnedReplayDigest` (the digest written in by the lead), tampered certificates and witnesses, contrast commits; the non-failing probe suite (six lines) |

One writer per file; three of at most ten agents (the letters follow R03-G22-02's; A, a lift agent, is not used; C's
two files may go to C1 (solver tests) and C2 (worst suite), D's three to D1 … D3, each with the same frozen list). As
executed: three agents, B, C and D, each writing the files of its row; C and D were not split; the install built with
no fix and T-018 found no cross-agent name mismatch.
Agents draft in scratch copies and never build, run `swift test`, commit or push; C writes against B's contract, D
against B's contract, C's fixture API (`AuroraGeodeSolverFixtures`, which D's tests and the probe read) and its own
replay file (contracts/solver.md §Tests). The lead hands every agent the same frozen name list: every declaration with
labels, `throws(…)`, optionality and return type; the fixture API; `pinnedReplayDigest`; `AuroraGeodeReplayScript`;
and the committed call forms of `AuroraGeodeTestFixtures.swift` as contracts/solver.md §Committed test fixtures
writes them out (the throwing `static func` levels of `enum AuroraGeodeFixtures` :46, each `throws(AuroraGeodeError)
-> AuroraGeodeLevel`: `fxSmall()` :56, `cxOpposite()` :63, `cxSpill()` :70, `cxCollide()` :77, `solo()` :87,
`locked()` :95, `plain()` :102, `bevels()` :109, `wide()` :117, `tight()` :125, `all()` :131; `variant(_:targets:
start:)` :138; `allSettings(_:collisions:) -> [AuroraGeodeSetting]` :158; `setting(_:) -> AuroraGeodeSetting` :196;
the free function `checkPin(_ label: String, _ actual: String, _ pinned: String, sourceLocation: SourceLocation =
#_sourceLocation)` :36, which records an Issue on "RECORD" (:40) and is never used for the new pin; `struct
AuroraGeodeLCG` :212 (`init(seed: UInt64)` :217, `mutating func next(_ bound: Int) -> Int` :222); `enum
AuroraGeodeReference` :230 with `judgeText(_:_:) -> String` :339 (physical), `judgeText(_:_:certified:) -> String`
:360, `line(_:) -> String` :365, `successors(_:_:) -> [AuroraGeodeSetting]` :417, `reachable(_:) ->
[AuroraGeodeSetting: Int]` :447 (from the stored start), `shortestCount(_:to:) -> Int` :465; and the probe's clock
helper `AuroraGeodeSolverProbeTests.milliseconds(_ duration: Duration) -> Int64`, which the worst suite calls;
analyze A3, A20), compares every
cross-agent reference with it before `build`, retests every agent result before a task is ticked (an agent's report is
not evidence) and scans agent files for e-mail-like strings, absolute paths and UUID-like strings before committing.

### Install and ordering

No VisualCore change, so no lift window. One install of the six game files, then one `ci.yml` edit:

1. Lead: `baseline`, `baseline-head` and `documented-decls-before` (the module unchanged since `b6cd31861`; inputs
   unchanged since the clarify commit `2f56ad1ab`; 110 declarations).
2. Lead: `ci-mirror-a-before` on the committed tree (group a's filter read from `ci.yml` at run time), alone, while
   the agents draft. Its seconds go into the move's dated comment.
3. Agents B, C and D draft in parallel against the contract; nothing is installed yet.
4. **The install.** Every build of `Packages/ExperiencesRound03` compiles the whole round-three package and the
   VisualCore products it uses, so the six files are copied in only while `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing, no other gate's chain or script-test run is
   running and no foreign uncommitted file lies under `Packages`. R03-G17-04 (Photon Orchard scene compiler) has
   committed its VisualCoreScenes lift (`MeshOutline.hueGlyph`, `c5bd6e3c7`) and its scene (`c1b2ce99d`); its
   install window stays open for its probe phase 2 (its T-023) and its experience (its T-028), so the quiet point is
   read as a moment (the conditions above), not as the close of that window (analyze A6). `git status --short Packages
   .github` is read first, and a failure in a foreign file is named in the tick, never edited here.
5. Rows 5 … 15 run on the installed files; the solver commit follows the RECORD pair and the pin; row 16 (`pin-set`)
   runs once, at the close after converge (analyze A4).
6. **The group move** (lead, research S14): `ci.yml` re-read from `HEAD`; the three names removed from group c's
   filter and appended to group a's, a dated comment naming `ci-mirror-a-before`'s seconds (and R03-G17-04's
   `ci-mirror-a` seconds when `PhotonOrchard` joined group a after it) and the last group-c seconds directly above
   group a's `- group: a` line (`:291`); committed alone; `ci-move` right after. One writer of `ci.yml`. R03-G17-04's
   A7 (no other gate's group-c mirror from its scene install until its mirrors) holds since its T-021 (`c1b2ce99d`),
   and its scene suites now run in group c, so the move and both mirrors come after R03-G17-04's T-024 … T-025
   (`PhotonOrchard` in group a); meanwhile rows 20, 21 and 24 … 28 go first (analyze A1). As executed: R03-G17-04's
   move had landed before T-004, so the comment sits directly below R03-G17-04's comment and names
   `ci-mirror-a-before`'s 276.3 s and R03-G22-02's 455.12 s (no R03-G17-04 seconds clause); `git show -U0` of the move
   commit `bfb3a760a` shows three hunks (comment `:292 … 294`, group a's filter `:296`, group c's filter `:316`),
   because the unchanged `- group: a` line `:295` splits the comment from the filter. The solver commit `0135a624e` was
   pushed before the move commit (research §Tuning, ordering note).
7. Rows 17 … 31 run on the final tree; `core-27` and `core-26` once as a parallel pair; `ci-mirror-c` and
   `ci-mirror-a` alone, each with the filter read from `ci.yml` at run time; row 16 (`pin-set`) after converge, just
   before row 31.

## Fail-closed paths

- **Solver, request:** budget outside 1 … 100,000,000 → `AuroraGeodeSolverError.budget(n)` (`r3-g23.solver`); then a
  non-board start → `.start("board")`; both before any node (budget 0 with a non-board start → `.budget(0)`).
- **Solver, shared steps:** enumeration `.budget` → `.budget(budget)`; any other enumeration refusal →
  `undecided(work: 0)`; a walk refusal → `undecided(work: searchWork)`.
- **Solver, witness:** a found target that `physicalJudge` does not solve → `undecided(work: searchWork + explored)`.
- **Replay:** a witness edit whose source has no id (never for a board) → empty action list, so `verify` false; a
  certificate whose domain sizes differ from the level's → `RefutationError.size` before any entry; a dead end longer
  than the variables or a solution that is no setting is refused by the closures (`notViolated`/`notSolved`).
- **Never a trap:** the crystal tolerates malformed settings (`AuroraGeodeCrystal.swift:23 … 27`); `AuroraGeodeSetting`
  is unchecked (`AuroraGeodeLevel.swift:117 … 120`), which is why the board is checked before any work.

### Reasons that cannot fire (each recorded with its argument and asserted; spec §Impossible states)

| # | Case | Argument | Assertion (proposed test; agent) |
|---|---|---|---|
| 1 | a refusal of the shared enumeration other than its budget | domain sizes 8 and n ≥ 7, at most 8 ≤ 64 variables, keep limit 65,536 ≥ 0 | `sharedStepsNeverRefuseBeyondTheBudget`: the 24 small levels and wide; nothing but `.budget` reaches the mapping; the raw outcome of `searched` never nil after a guard pass (C) |
| 2 | a refusal of the shared walk | it is called only with a rest ≥ 1 | the same test: `walkBudget` nil whenever `rest < 1` (fx-small at 793: `undecided(work: 793)`, walk nil) (C) |
| 3 | a found target that `physicalJudge` does not solve | the goal is `isSolved` = `physicalJudge == solved` | `everyTargetIsSolvedPhysically` (the 17 solved small levels; amendment P3) (C) |
| 4 | `trivial` from a level's own start | the loader refuses a solving start (`startSolved`, `AuroraGeodeLevel.swift:254 … 256`) | `levelStartsAreNeverTrivial`: the 24 and wide (C) |
| 5 | contrast reason `solved` or `impossible` | `PuzzleContrast` keeps only non-nil reasons; `physicalJudge` never says `impossible` | `contrastCommitGivesTheContrastReason` over every contrast (D) |
| 6 | a witness edit of a locked source, or one the puzzle does not list | locked sources have no moves (`moves`, `:217`); the walk applies only listed moves | `witnessesNeverEditALockedSourceAndReplay` (C) |
| 7 | `sourceID` nil in `actions(for:in:)` | every move names a free source 0 … n − 1 | `everyWitnessListsItsActionsAndVerifies`: n + 1 actions per witness (D) |
| 8 | the no-violation branch of `violations` for a too-long or out-of-domain prefix (`:565 … 566`) | `ProductSearch` builds only prefixes of at most 8 entries inside their domains | `certificateEntriesStayInsideTheDomains` over every kept certificate (C) |
| 9 | constraint 1 on a proper prefix | the committed form sets flag 1 only on a full prefix (`:588 … 595`) | the same test: every proper-prefix dead end carries constraint 0 or 2 (C) |
| 10 | `undecided` at the default budget for a valid level with at most two free sources | work ≤ 840,465 < 1,000,000 (spec §Budget versus levels) | `defaultBudgetDecidesTwoFreeSources`: the bound from public constants (`compassCount`, `maxSide`); `r03-g23-worst` attains its enumeration half by arithmetic (amendment P1) (C) |
| 11 | a `stranded` result from a budget stop | `exhausted` only after the queue empties within the budget, so reachable ≤ the rest (equal when exactly the rest's settings fill the queue); a budget stop is `unfinished` → `undecided` | `strandedIsNeverABudgetStop` (cx-boxed at 88 `undecided`, walk `unfinished(7)`; at 89 `stranded`, walk `exhausted(8)`, reachable 8 = the rest 8; at the default budget 8 below the rest) (C) |

## Compile and test plan

All argv relative to the repository root, argument lists only (no `bash -c`, no `python3 -c`, no pipes; the `|` in
a `--filter` value is regular-expression alternation inside one argument). Every check runs as `python3
scripts/migration_ledger.py run-check --gate R03-G23-02 --name <name> -- <argv>`. 31 planned run-checks.

| # | Check name | Command (argv) | Notes |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat b6cd31861 -- Packages/ExperiencesRound03/AuroraGeode` | before any edit: the module's working tree equals its last commit (empty on 2026-12-26) |
| 2 | `baseline-head` | `git diff --exit-code --stat 2f56ad1ab HEAD -- Packages/ExperiencesRound03/AuroraGeode Packages/VisualCore/Sources/VisualCoreSimulation` | inputs unchanged since the clarify commit `2f56ad1ab` (empty on 2026-12-26) |
| 3 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2302-ag-api.txt --update` | `public declarations: 110; undocumented: 0` (read for this plan on a scratch copy, 2026-12-26) |
| 4 | `ci-mirror-a-before` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard'` | the rule: group a's committed filter read from `ci.yml` at run time, one argument; as run (`ci.yml:293`, 5 names, `PhotonOrchard` moved first by R03-G17-04; 4 names at `:292` at plan); before the move, alone; exit 0 in 276.3 s (last group-a mirror before it: `R03-G17-04.ci-mirror-a-a2` 342.8 s under more load; `R03-G09-10.ci-local-a` 244.41 s with 4 names) |
| 5 | `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | the install: the whole round-three package with the six Aurora Geode files |
| 6 | `g2301-unchanged` | `git diff --exit-code --stat b6cd31861 -- Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeLevel.swift Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCrystal.swift Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePlay.swift Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePuzzle.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCounterexampleTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCrystalTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeLevelTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePlayTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePuzzleTests.swift Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeTestFixtures.swift` | R03-G23-01's 10 files byte-identical (last changed in `b6cd31861`) |
| 7 | `no-private-search` | `git grep --no-index -L -e 'head += 1' -e 'prefix.append(0)' -- Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeReplay.swift` | exit 0 and both files listed: no own breadth-first queue or odometer (FR-R03G2302-001, -003); the texts are absent from comments too |
| 8 | `no-judgement-memo` | `git grep --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeSolver.swift` | exit 0 and the file listed (Q13) |
| 9 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2302-ag-api.txt --update` | `public declarations: 140; undocumented: 0` (110 + 30; plan-time scratch compile printed 140; as run exit 0 with 140 and 0) |
| 10 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/AuroraGeode` | game sources |
| 11 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning naming a new Aurora Geode file |
| 12 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests` | first RECORD run: prints `PROBE replay-digest <hex>` (non-failing helper), exit 0 |
| 13 | `host-core-r2` | same | second RECORD run; the digest is pinned only if every line matching `^PROBE replay-digest [0-9a-f]{64}$` in both logs agrees |
| 14 | `host-core-r3` | same | after the pin: every test passes, comparing the digest |
| 15 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'AuroraGeodeSolverProbeTests\|AuroraGeodeSolverWorstTests'` | the eight `PROBE` lines of FR-R03G2302-010, each checked present: six from the probe, `worst-ms` and `worst-work 10000` from the worst suite (fallback, amendment P1) |
| 16 | `pin-set` | `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeReplayTests.swift` | run once, at the close after converge, before `catalog` (T-R03G2302-035; the pin itself is proven by `host-core-r3`; analyze A4); exit 0 and the file listed once no "RECORD" pin is left (not `/usr/bin/grep -L`, which exits 1 when it lists the file) |
| 17 | `api` | `python3 scripts/check_public_api.py` | PASS; the rule: this gate adds no line. "public declarations: 6513" (6,514 baseline lines) since R03-G17-04's `MeshOutline.hueGlyph` lift `c5bd6e3c7`; 6512 at plan; the tick names any later foreign commit that moved the count (analyze A2); as run exit 0, "public declarations: 6513" |
| 18 | `vc-unchanged` | `git diff --exit-code --stat 25951945f -- Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreParameters Packages/VisualCore/Sources/VisualCoreSimulation Packages/VisualCore/Tests/VisualCoreMathTests Packages/VisualCore/Tests/VisualCoreParametersTests Packages/VisualCore/Tests/VisualCoreSimulationTests` | from the specify commit `25951945f` (empty on 2026-12-26); scoped so R03-G17-04's VisualCoreScenes lift does not fail it (FR-R03G2302-013) |
| 19 | `ci-move` | `git log -1 --stat --format=%h -- .github/workflows/ci.yml` | right after the move commit: that commit, `ci.yml` only (amendment P5); as run `bfb3a760a`, `ci.yml` alone, 5 insertions and 2 deletions; under `-U0` three hunks (comment `:292 … 294`, group a's filter `:296`, group c's filter `:316`; the plan's "two hunks" counted the comment and group a's filter as one) |
| 20 | `core-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeCoreTests --result-name r03-g23-02-core-27` | parallel pair with 21; pinned digest |
| 21 | `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing AuroraGeodeCoreTests --result-name r03-g23-02-core-26` | parallel pair with 20 |
| 22 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory'` | the rule: group c's committed filter read from `ci.yml` at run time; shown as after this move and R03-G17-04's (9 names, the expected state when it runs; 10 if `PhotonOrchard` were still in group c; analyze A1); alone; within 540 s, warning above 432 s; expected about 340 … 390 s (R03-G17-04's group-c estimate 367 … 415 s less the three games' 26.8 s); as run (`ci.yml:316`, 9 names) exit 0 in 350.2 s |
| 23 | `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` | the rule: group a's committed filter read at run time; shown as after this move and R03-G17-04's (8 names, the expected state when it runs; 7 without `PhotonOrchard`; analyze A1); alone; within 540 s, warning above 432 s; expected about 330 … 350 s (R03-G17-04's measured `ci-mirror-a` plus 26.8 s and the Aurora Geode bundle's rise; about 271 … 276 s without Photon Orchard); as run (`ci.yml:296`, 8 names) exit 0 in 379.7 s, under 432 s and above the estimate (research §Tuning) |
| 24 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | round-three solver-gate standard (Constitution II-a row); alone |
| 25 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | chunk 2; alone |
| 26 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | alone (no run-check, tick, ledger or agent write meanwhile, in this or another gate); run-check's own option `--timeout 900` before `--` (its default is 600 s, `scripts/migration_ledger.py:836`; the argv is unchanged; analyze A11) |
| 27 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | alone; `--timeout 900` as row 26 |
| 28 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | alone; `--timeout 900` as row 26 |
| 29 | `docs` | `python3 scripts/validate_docs.py` | README, testing doc |
| 30 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | after the pushes; never `gh run watch` on a queued run; a failure is fixed before the next gate; the first run after the move names group a's and group c's job minutes |
| 31 | `catalog` | `python3 scripts/build_catalog.py --check` | last, after any `planning_index.py build` |

**Conditional run-checks (not among the 31; analyze A8):** each runs only if its trigger fires and is named in the
tick that runs it: `ci-mirror-d`, `ci-mirror-e` and the next free `ci-mirror-a-rN` (group a past 459 s, §CI group
timing); the next free `host-core-rN` (a class above 30 s in two logs, a test added for a cannot-fire row, a
convergence source change, a failed run); the next free `-rN` of any row after a failure or a change. The 31 planned
names are unchanged.

### Host SwiftPM commands

Rows 4, 5, 11 … 15, 22 and 23 are the host commands; each goes in its own call (`run_in_background` when long, never
a trailing `&`), no two `swift test` runs of one package overlap, and nothing in the working tree is edited while one
compiles it. Every run stays under 540 s; a run that nears it is split by whole test classes into `<check>-a` and
`<check>-b`.

**Check names:** a rerun after a failure or a change takes the next free `-rN` of its stem; planned names never borrow
such a suffix except the RECORD runs `host-core-r2` and `host-core-r3`.

**Absence checks:** rows 7, 8 and 16 use `git grep --no-index -L <pattern> -- <file>`, which lists the file and exits
0 exactly when the pattern is absent, and exits 1 when it is present. `grep -L` is not used: the run-check resolves
`/usr/bin/grep` (BSD grep 2.6.0), which exits 1 when it lists a file and 0 when it lists none (R03-G21-02 plan
§Absence checks, measured 2026-12-25).

**The RECORD rule:** `AuroraGeodeReplayTests.pinnedReplayDigest` starts as "RECORD"; while it does, the helper
`replayDigestIsPinned` prints `PROBE replay-digest <hex>` and passes (never `checkPin`, which records an Issue on
"RECORD", `AuroraGeodeTestFixtures.swift:40`). After `host-core` and `host-core-r2` exit 0 with agreeing lines, the
lead writes the value in (one line); `host-core-r3` compares it; `pin-set` proves no "RECORD" is left. The model
predicts `daf06bf5…` (spec §Replay); a differing Swift value is traced to its cause in the model or the code and
recorded in research §Tuning, never re-pinned silently.

**The worst level and the clarify fallback (spec clarify answer 3; amendment P1):** settled at plan by measurement
(research §Measurements, S12): the default search of `r03-g23-worst` took 114,834 ms alone and 155,894 ms beside other
suites in a scratch host debug build under load (about 70 s of CPU; about 41 s scaled to the last group-c mirror's
load), far above the 25 s line, so the fallback applies from the start: `worstLevelIsUndecidedAtTheFallbackBudget`
searches it once at budget 10,000 (`undecided(work: 10000)`; 4,726 ms alone; about 1.7 s scaled) and prints `PROBE
worst-ms` and `PROBE worst-work 10000`; `worstLevelBoundsFollowByArithmetic` asserts without a search the fingerprint
`3f91b099…`, 81 interior points, 414,720 boards, the node count 1 + 8 + 648 + 5,184 + 419,904 = 425,745, the 419,904
entries above 65,536 (certificate nil) and the bound 840,465 < 1,000,000. The probe runs no worst search. Budget
100,000, the clarify answer's figure, was measured at 29,630 ms alone and 35,272 ms beside and rejected by the lead on
2026-12-26 (at the 30 s class line; CI runners about 3x slower); spec amendment P1 records it.

**CI group timing (FR-R03G2302-014; research S14):** last local mirrors: group c `R03-G22-02.ci-mirror-c` 455.12 s (13
names; Aurora Geode bundle 14.00 s, Snowflake Foundry 10.92 s, Geode Locksmith 1.89 s), group a `R03-G09-10.ci-local-a`
244.41 s (4 names). After the move group c loses about 26.8 s (about 428 s; less if R03-G17-04 moved `PhotonOrchard`,
whose slowest suite took 14.8 s); group a gains the three bundles, the Aurora Geode bundle's slowest suite now the
solver suite's full-vector sweep (about 7 … 19 s against 14.0 s). Above 432 s (80 %) the record notes a warning; past
459 s (85 %) group a's heaviest game moves to group d if `ci-mirror-d` stays under 432 s, else to a new group e
(R03-G17-04's rule), with the conditional run-checks `ci-mirror-d`, `ci-mirror-e` and the next free `ci-mirror-a-rN`
(outside the 31 rows). No VisualCore file changes, so no SwiftPM cache key moves. Since R03-G17-04's scene commit
`c1b2ce99d`, its scene suites run in group c until its own move (its T-024), and its A7 keeps this gate's group-c
mirror out until its mirrors (its T-025); this gate's move and mirrors therefore follow R03-G17-04's, and the
expectations are the ones after that move: group c about 340 … 390 s (9 names), group a about 330 … 350 s (8 names;
analyze A1). Measured on the final tree: group c 350.2 s, group a 379.7 s, both under 432 s, so no further move and no
conditional run-check ran. In `ci-mirror-a` the three moved bundles took 19.6 s (Aurora Geode, 110 tests), 10.3 s
(Snowflake Foundry) and 1.8 s (Geode Locksmith); the bundles present in both group-a runs took 335.7 s against 267.8 s
in `ci-mirror-a-before` (sums of their "Test run … passed after" lines).

**Simulator matrix:** `sim-27.2` (the gate's interface evidence runtime) and `sim-26.5`, through
`scripts/xcodebuild_package.py` (bounded by `--max-seconds`, default 540), run as a parallel pair after `pgrep -fl
xcodebuild` prints nothing. No app test, no UI test, no audit (`VC_RUN_AUDITS` unset). Simulators are chosen by
runtime, never by an identifier from an old log. Developer Tools is enabled on this Mac since 2026-12-24 (README
R03-G23 row), so no owner step is expected.

**XcodeGen:** none. No new target, no app file, no UI test folder, no `project.yml` change; Aurora Geode is linked
into the app only at its integration gate X-R03-G23.

**Device automation:** prepared but disabled. Pure logic, no device item; device rows start only after
ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`), then D1 → D2 → D3. Any later device
observation of this solver is tagged for after the lock.

**Deterministic fixture format:** levels built in Swift through `AuroraGeodeLevel`'s throwing initializer
(`AuroraGeodeLevel.swift:219 … 221`: `version`, `id`, `width`, `height`, `cuts`, `sourceX`, `sourceY`, `aims`,
`locked`, `targets`, `budget`, `certifiedImpossible`): R03-G23-01's ten fixtures (read-only), the data-only
`r03-g23-cx-boxed` (`4d617598…`), `r03-g23-cx-detour` (`f82980bb…`, budget parameter for the boundary rows),
`r03-g23-cx-flag` (locked's data with `certifiedImpossible`, `6ee0d60d…`) and `r03-g23-worst` (`3f91b099…`), and the
12 seeded levels of spec §Model predictions as literals (crystal, cuts, start setting, locked sources, targets,
budget, flag; full fingerprints from the model's `report.py`). Expected rows are a literal table of `;`-separated lines
parsed in a loop into `AuroraGeodeModelRow` (no nested closure literals, CI type-check lesson). Values follow the
RECORD rule only for the replay digest; every other value is a model prediction asserted directly. A level the
initializer refuses, or a value that differs, is traced to its cause in the model or the code and recorded in research
§Tuning, never re-pinned to the Swift output.

**Search observation:** the internal `searched(_:start:budget:)` returns the result, the sizes, the enumeration
outcome, the walk outcome and the walk's budget; `solve` forwards to it. Tests read it through `@testable import` for
the two-variables-per-free-source shape (sizes = `domainSizes`, 2 … 8 entries) and the cannot-fire rows 1, 2 and 11.

## Pre-mortem: Crystal solids visual complexity

*Failure imagined:* the shipped Aurora Geode draws refraction-style caustics across faceted shells and faux dispersion
(round3.md, the R03-G23 hero art), and the player sees a band leave through a facet the CPU did not name, an aurora
colour on a facet whose target the solver says is dark, a hint that replays to a setting the crystal judges `stray`,
a level marked impossible that a player solves, a "unique" level with a mirror solution, or a contrast that does not
fail the commit it is shown with.

*Causes guarded against:*

- Judging a source before its point is decided, or a dark band on a proper prefix (counterexample 1, cx-opposite: a
  prefix judge that called a missing band dark would refute live prefixes): the search judges prefixes only through
  the committed `firstViolation`, which fires constraint 1 only on full prefixes (impossible-state row 9); every count
  is compared with a plain enumeration and a breadth-first reach through `AuroraGeodeReference`.
- A flag trusted instead of the crystal (cx-flag): a 2-edit witness with `contradictsFlag` true and `verify` false;
  the play's commit ends `impossible` (`committedOutcome`, `AuroraGeodePlay.swift:325 … 332`).
- A solvable setting the walk cannot reach (cx-boxed): `stranded` with 2 solutions and 8 reachable settings, never
  `unsolvable` and never a budget stop.
- A witness longer than the budget (cx-detour): 4 edits against budget 3, its fourth edit refused (`budgetExhausted`);
  `verify` false.
- A contrast that is no rejection case: `PuzzleContrast.first` skips moves that still solve; fx-small's contrast
  commit fails with `failedCommit:dark:2.0`.
- Visual complexity in later gates: the truth is the integer readout (`readout`, `AuroraGeodeCrystal.swift:171`;
  bands, exit facets, aurora masks, judgement). The scene (R03-G23-04 … 05) must draw each band as a straight segment
  to the exit facet(s) the CPU names (two at a corner spill), keep caustics and dispersion inside the facets whose
  aurora lists them, ease a turn or step only for display (no intermediate setting is ever judged, lit or announced),
  and play a hint by `AuroraGeodeReplay.actions(for:in:)` so the drawn sequence is the verified one; a drawn aurora
  must equal `aurora` for the shown setting; Reduce Motion replaces shimmering caustics by static bands.

*Residual risk:* the default budget 1,000,000 decides every valid level with at most two free sources (840,465 at
most), but a debug-build default search of the extreme level costs about 70 s of CPU (research §Measurements), and
levels with three or four free sources (`r03-g23-wide`: 397,550,497 nodes) are not decided by any accepted budget, so
R03-G23-03 must keep curriculum levels small (its validator sizes them by `domainSizes` and live prefixes) and compile
curricula in release. The worst suite's one 10,000-node search takes seconds (4.7 s under load at plan; 1.5 … 4.9 s
printed at implement); printed, never asserted.

## Rollback

Revert the `ci.yml` move commit `bfb3a760a` (one file; the three names return to group c), then the solver commit
`0135a624e` (adds six game files and check records; no existing source file changes), then the documents commits.
Every R03-G23-01 pin and file is unchanged at each step, and no VisualCore or shared file was touched.

## Complexity Tracking

None. The Constitution Check has no violation.
