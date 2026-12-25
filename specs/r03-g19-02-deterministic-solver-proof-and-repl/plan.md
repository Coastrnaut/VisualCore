# Implementation Plan: R03-G19-02 — Pendulum Timeglass: deterministic solver, proof and replay

**Branch**: `r03-g19-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g19-02-deterministic-solver-proof-and-repl/spec.md` (clarified at
commit `4e99f9e2c`)

## Summary

Add an exact, budgeted solver to `PendulumTimeglassCore` in one shared step over one work budget:

1. `CheapestDialSearch.run` (R03-G11-02, unchanged) searches the hold bits of `PendulumTimeglassRun.domainSizes`
   (2 per free pendulum per slot) with sizes 2 and `wraps` false, judging every prefix with the run's prefix-sound
   `firstViolation`. It counts every synchronizing schedule, keeps the refutation as the certificate (at most 65,536
   entries) and keeps the schedule of fewest toggles with ties to the first vector in odometer order.
2. The search's `violated` closure holds a whole-loop judgement memo (clarify Q2): at most one kept judgement per
   whole-loop depth 0 … F − 1, so the timeline runs once per visited node whose length is a multiple of the loop.
   Work, results and certificates are those of the plain closure; only the run count falls.

No breadth-first walk is needed (toggles commute, every schedule is reachable, the fewest toggles are the changed
hold bits), so the result has no `stranded` case; the shape follows Photon Orchard (R03-G17-02). A contrast from
`PuzzleContrast`, a witness checker, an independent certificate checker and a replay digest over `PuzzleReplay`
complete the feature. One additive edit gives `PendulumTimeglassPuzzle` its board rule `isBoard(_:)`. Every expected
value comes from the independent Python model of spec §Model predictions (`.autonomy/private/lead-scripts/g1901`
plus the solver model).

## Technical Context

**Language/Version**: Swift 6 (strict concurrency; pure value types, `Sendable`).

**Primary Dependencies**: R03-G19-01's Core (`PendulumTimeglassLevel`, `TimeglassSchedule`, `TimeglassToggle`,
`PendulumTimeglassRun`, `TimeglassJudgement`, `PendulumTimeglassPlay`, `PendulumTimeglassAction`, `ActionRejected`,
`PendulumTimeglassPuzzle`); from VisualCoreSimulation `CheapestDialSearch`, `CheapestDialOutcome`, `ProductSearch`
(through the former), `ProductRefutation`, `RefutationChecker`, `RefutationError`, `PuzzleContrast`, `PuzzleReplay`,
`FingerprintChain` (through `PuzzleReplay`), `PuzzleValidator` (tests), `ReasonCodedError`; from VisualCoreMath
`RingTurns` (through `CheapestDialSearch`). `PendulumTimeglassCore` already depends on both modules, so no manifest
change.

**Storage**: none. Witnesses and certificates are values; R03-G19-03 stores them.

**Testing**: Swift Testing (`import Testing`, `@testable import PendulumTimeglassCore`, as R03-G19-01's tests).
Host: `swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests`. Simulators:
`python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
--destination sim-27.2|sim-26.5 --action test --only-testing PendulumTimeglassCoreTests`.

**Target Platform**: iOS 26+ (simulators `sim-27.2` and `sim-26.5`), with a macOS 15 host for `swift test`.

**Project Type**: pure-logic Swift package module (`PendulumTimeglassCore` in `Packages/ExperiencesRound03`). No
XcodeGen target link: the app links Pendulum Timeglass only at its integration gate X-R03-G19.

**Performance Goals**: each test class under 30 s on the host (measured, not asserted on CI); work counted in
visited search nodes, never timed. Model counts (nodes / timeline runs with the memo): fx-small 1,351 / 721,
locked 71 / 41, quad 14,701 / 7,841. `r03-g19-wide` is tested only with budget 100,000 (the model decides it at
8,929,081 nodes). A level can need up to 2³³ − 1 nodes (32 entries); the budget, not the level size, bounds the work.

**Constraints**: integers only; no clock, no random source, no floating point; the solver is a pure function of
level, start and budget; no existing behaviour or R03-G19-01 pin changes; the VisualCore API baseline gains no line.

**Scale/Scope**: 2 game source files, 1 additive puzzle edit, 2 game test files; README and the testing doc.

### Memory budget (arithmetic, not measured)

- One prefix of at most 32 `Int` entries (`ProductSearch`), the keeper's best vector (at most 32) and the memo: at
  most 4 kept judgements with keys of at most 3 · 8 = 24 entries (clarify Q2). No state set.
- The certificate: at most 65,536 entries; a dead end holds a prefix of at most 32 `Int` (≈ 256 bytes plus array and
  enum overhead, ≈ 300 bytes), so at most ≈ 20 MB in the worst case. The largest certificate of the tests is quad's
  7,351 entries of prefixes of at most 16 entries. Past the limit `certificate` is nil (wide: 4,464,541 entries).
- One timeline run per judgement: `physicalJudge` / `firstViolation` cost at most 480 shuttle steps and 726 pair
  tests (R03-G19-01's documented cost), recomputed from the level and the schedule; nothing is cached across nodes
  except the four memo entries.

### Numeric stability

- All quantities are small integers: positions 0 … width − 1 (width ≤ 24), ticks 0 … 120, loop 2 … 8, at most 32
  entries of 0 or 1. Toggle counts ≤ 32; solution counts ≤ 2³²; `ProductSearch`'s count saturates; work ≤ 100,000,000
  fits `Int`. No floating point enters the solver, the checker or the replay.
- The witness target is re-judged by `physicalJudge` before it is returned; a disagreement with the constraint form
  is answered `undecided`, never a wrong witness.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering; nothing touches GL, EGL or ANGLE. | PASS |
| II App-neutral public API | No shared change (clarify Q1): every VisualCore piece is used unchanged; game types stay in `PendulumTimeglassCore`; module ownership below. The memo is game-local inside the closure; a shared "judge by blocks" step waits for a second user (owner rule 2026-12-03). | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks (`reference-1`, `reference-2`). | PASS |
| III GPU lifecycle and threads | Pure values; closures are non-escaping; no context, no thread. | PASS |
| IV Host-testable, test-first | Plain enumeration of every schedule, independent breadth-first count, tampered certificates, `PuzzleValidator` agreement, model values pinned by the RECORD rule. | PASS |
| V Implementation before devices | No device items; no device work before ImplementationLock-100. | PASS |
| VI Evidence over assertion | `run-check` attestations for every check below; witness replay, certificates, digest pinned on 3 platforms. | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS |
| VIII Public APIs, privacy | Pure Swift; no network, no private API. | PASS |
| IX Bounded untrusted input | Budget 1 … 100,000,000 and the board rule are validated with typed errors before any work; memory bounded by the certificate limit and the 32-entry cap. | PASS |
| X Licensing and provenance | Original code; depth-first enumeration with refutation is textbook; source design `round3.md` lines 20273–21337. | PASS |
| XI One app | No target, scheme or bundle identifier; the experience depends only on the framework. | PASS |
| XII One purchase, no advertising | Unaffected; entitlement stays the shared premium purchase (UA-F08). | PASS |
| XIII Code-driven visuals | No visuals in this feature. | PASS |

Post-design re-check (after data-model.md and contracts/solver.md): unchanged, every principle passes.

**Module ownership (Principle II):** `VisualCoreSimulation` owns the search, keeper, certificate, checker, contrast,
replay and chain; `VisualCoreMath` owns `RingTurns`; `PendulumTimeglassCore` owns only the game-specific solver
composition, the board rule, the witness types and the replay adapter.

## Architecture and flow

```text
VisualCoreMath / VisualCoreSimulation (unchanged)
  RingTurns.costRows/steps(wraps:) · CheapestSolution · ProductSearch.run · CheapestDialSearch.run
  RefutationChecker.verify · PuzzleContrast.first · PuzzleReplay.digest/replayed · FingerprintChain · PuzzleValidator

PendulumTimeglassCore
  PendulumTimeglassPuzzle.isBoard(schedule)  (additive, lead): loop lists, strictly ascending, indices 0 … n − 1,
                                              locked pendulums exactly at their start slots
  PendulumTimeglassSolver.solve(level, start, budget)
    validate → TimeglassSolverError r3-g19.solver: .budget(n) first, then .start("board")
    sizes = PendulumTimeglassRun.domainSizes(level)          (2 per free pendulum per slot)
    startValues[k · loop + s] = 1 ⇔ freePendulums[k] ∈ start.holds[s]
    memo = TimeglassJudgementMemo(level)                     (internal; ≤ F − 1 + 1 kept judgements)
    outcome = CheapestDialSearch.run(sizes, start: startValues, wraps: all false, budget, keepLimit: 65,536,
                                     violated: memo.judge(prefix))  → firstViolation(level, prefix:) at whole loops
      nil (never for a board) → undecided(work: 0)
      ProductSearchError.budget → throw .budget(budget); any other → undecided(work: 0)
      !finished → undecided(work) · best nil → unsolvable(work, certificate)
      target = schedule(level, values: best); physicalJudge(target) ≠ synced → undecided(work)
      steps (index e, delta ±1) → TimeglassToggle(pendulum: freePendulums[e / loop], slot: e % loop)
    contrast = PuzzleContrast.first(PendulumTimeglassPuzzle(level:), from: target) { physicalJudge ≠ synced ? j : nil }
    → bestCost 0 ? trivial(witness) : solved(witness)   (contradictsFlag = level.certifiedImpossible)
  PendulumTimeglassReplay
    digest(level, actions) = PuzzleReplay.digest(from: PendulumTimeglassPlay(level:), apply: _ = play.apply(a),
                                                 fingerprint: play.fingerprint)
    actions(for:in:) · verify(level, witness) · verifyCertificate(level, certificate) · pipelineParts(witness)
```

### Call and data flow

1. Caller → `solve(level, start: nil, budget: 4,000,000)`; `start` nil means `level.startSchedule`.
2. Guards (no node visited): budget range, then `PendulumTimeglassPuzzle(level:).isBoard(origin)`.
3. Entry vector from the board (clarify Q1); `CheapestDialSearch.run` drives `ProductSearch.run` depth first in
   odometer order; per visited node it calls the memo closure once (the root included).
4. Memo: for a prefix of length m, c = m / loop (rounded down). If c = F (full vector) → `firstViolation` once, not
   kept. Else if the kept key at depth c equals `prefix[0 ..< c · loop]` → reuse; otherwise compute
   `firstViolation(level, prefix: key)` and replace depth c. The judgement equals `firstViolation(level, prefix:)` of
   the full prefix because the run decides a free pendulum only when its whole loop is in the prefix.
5. Keeper (`CheapestSolution`) records every solution; outcome carries `best`, `bestCost`, `bestChanged`, `steps`.
6. Result assembly as above; the contrast costs at most 32 judgements and is not counted as work.
7. Checkers (replay file) consume only the level, the public run rules and the witness or certificate; they never
   call the solver.

### Package dependency graph (unchanged)

```text
PendulumTimeglassCore ──▶ VisualCoreSimulation ──▶ VisualCoreMath
          └───────────────────────────────────────▶ VisualCoreMath
PendulumTimeglassCoreTests ──▶ PendulumTimeglassCore, VisualCoreSimulation, VisualCoreMath
```

No new product, target or dependency edge (`Packages/ExperiencesRound03/Package.swift` unchanged).

### Context lifecycle and CPU/renderer isolation

- No context lifecycle: no GL, no EGL, no render host; the solver runs synchronously on the caller's thread and holds
  no state between calls.
- CPU/renderer isolation: the solver reads integer pivots, amplitudes, offsets, directions, marks, holds and the run's
  exact judgements only, never render state, shadow geometry, trails, camera or colours. The scene features
  (R03-G19-04 … 05) portray the run; they cannot change a verdict.

### ADR notes

None new. Packaging follows ADR-0009 (one app; the feature extends `PendulumTimeglassCore` in
`Packages/ExperiencesRound03` and adds no target, bundle identifier, scheme or listing). The constitution 2.0.0
amendment is ADR-0010; nothing here touches it.

## Public API (contract)

See [contracts/solver.md](contracts/solver.md); the data is in [data-model.md](data-model.md); the decisions are in
[research.md](research.md).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g19-02-deterministic-solver-proof-and-repl/
├── spec.md              # /speckit-specify + /speckit-clarify output
├── plan.md              # This file (/speckit-plan)
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/solver.md  # Phase 1 output
├── checklists/          # /speckit-checklist
└── tasks.md             # Phase 2 output (/speckit-tasks; not created by /speckit-plan)
```

### Source Code (repository root)

```text
Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassPuzzle.swift                edit (lead)
Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift                new (agent A)
Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassSolverTests.swift      new (agent A)
Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassReplay.swift                new (agent B)
Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassReplayTests.swift      new (agent B)
README.md, docs/automatedtesting.md                                                              lead
```

**Structure Decision**: the feature lives entirely in the existing `PendulumTimeglassCore` module and its test target
(`PendulumTimeglass/Core`, `PendulumTimeglass/CoreTests`). The committed R03-G19-01 files and their pins are not
touched except the additive `isBoard`. The tests reuse `TimeglassFixtures` (`PendulumTimeglassTestFixtures.swift`,
read-only: the ten fixed levels, `fxSolution`, `checkPin`, the `plain*` helpers) and add their own levels
(`r03-g19-cx-flag`, `r03-g19-cx-still`, `r03-g19-sf-01` … `-20`) in their own files.

### File ownership

| Owner | Files | Hands over |
|---|---|---|
| Lead | `PendulumTimeglassPuzzle.swift` (additive `isBoard(_:)`, written first) and any edit to an existing file | board rule; installs agent files, builds, pins by the RECORD rule, runs every check, ticks, commits |
| A | `Core/PendulumTimeglassSolver.swift`, `CoreTests/PendulumTimeglassSolverTests.swift` | solver, memo, witness types; enumeration oracle, breadth-first count, budget boundaries, board refusals, counterexamples, model table, seeded levels (fixture enum `TimeglassSolverFixtures` in the test file) |
| B | `Core/PendulumTimeglassReplay.swift`, `CoreTests/PendulumTimeglassReplayTests.swift` | replay digest, witness actions, witness and certificate checkers, R03-F07 parts; tampered certificates, `PuzzleValidator` agreement, 21-action list, `lockedPendulum` check, digest pin |

One writer per file. Agents draft in scratchpad copies and never build, run `swift test` or commit; B writes against
contracts/solver.md and uses A's `TimeglassSolverFixtures`. The lead retests every agent result before a task is
ticked (an agent's report is not evidence).

## Fail-closed paths

- **Request validation:** a budget outside 1 … 100,000,000 → `TimeglassSolverError.budget(n)` (`r3-g19.solver`)
  before any work; then a start that is not a board → `.start("board")`. Budget 0 with a non-board start throws
  `.budget(0)`.
- **Shared step:** a `ProductSearchError.budget` throws `.budget(budget)`; any other refusal (never expected: sizes
  2, at most 32 ≤ 64 entries, keep limit ≥ 0) maps to `undecided(work: 0)`; a nil outcome (cost rows refused, never
  for a board) maps to `undecided(work: 0)`.
- **Witness assembly:** a step whose index lies outside the entries or whose delta is not ±1, a nil `schedule`, or a
  target `physicalJudge` does not call `synced` → `undecided(work:)` with the work spent.
- **Replay:** a witness toggle whose pendulum has no id (`pendulumID` nil; never on a board) gives an empty action
  list, so `verify` is false.

## Compile and test plan

| # | Check name | Command | Notes |
|---|---|---|---|
| 1 | `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests` | first run prints RECORD values |
| 2 | `host-core-r2` | same | second host run; the digest pin is written in only if both agree |
| 3 | `host-core-r3` | same | after the pin: every test passes |
| 4 | `core-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassCoreTests --result-name r03-g19-02-core-27` | parallel pair with 5 |
| 5 | `core-26` | same with `--destination sim-26.5 --result-name r03-g19-02-core-26` | parallel pair with 4 |
| 6 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PendulumTimeglass` | new and edited files |
| 7 | `api` | `python3 scripts/check_public_api.py` | no baseline change |
| 8 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|PolarWaveglass\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|ColorVaults\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` | group c of `round03-host-tests` in `.github/workflows/ci.yml` |
| 9 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | reference chunk 1 |
| 10 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | reference chunk 2 |
| 11 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | alone (no run-check or tick meanwhile) |
| 12 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | alone |
| 13 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | alone |
| 14 | `docs` | `python3 scripts/validate_docs.py` | README and testing doc |
| 15 | `catalog` | `python3 scripts/build_catalog.py --check` | last, after any `planning_index.py build` |

**CI group timing:** `PendulumTimeglass` is in group c's filter (since R03-G19-01). The latest local mirror of group c
is `R03-G18-02.ci-mirror-c`: 382.029 s, exit 0 (2026-12-25), 71 % of the 540 s limit (earlier: R03-G17-02 380.178 s,
R03-G16-02 403.204 s). The two new suites are expected to add seconds, not minutes (largest test search: quad, 14,701
nodes; wide at budget 100,000); this is checked by the mirror run itself. If a mirror run passes 80 % of the limit
(432 s), the plan is to move the heaviest stored-curriculum game of group c to group d, as R03-G15-03 did, rather
than shorten a test.

**Simulator matrix:** `sim-27.2` (the gate's interface evidence runtime) and `sim-26.5`, through
`scripts/xcodebuild_package.py` (bounded by `--max-seconds`, default 540), run as a parallel runtime pair. No app
test, no UI test, no audit (`VC_RUN_AUDITS` unset).

**Device automation:** prepared but disabled. This is pure logic with no device item; device rows start only after
ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`).

**Deterministic fixture format:** small levels built in Swift inside the tests through `PendulumTimeglassLevel`'s
initializer: R03-G19-01's ten fixtures (read-only), the counterexample levels `r03-g19-cx-flag` (fingerprint
`7193158d…`) and `r03-g19-cx-still` (fingerprint `c7c62cb2…`), and the 20 seeded `r03-g19-sf-*` levels of spec
§Model predictions as literals. The plain enumeration runs over every schedule with `TimeglassFixtures.plainJudge`;
the independent breadth-first count is written in the tests over `plainToggles` / `plainToggled` (or reuses
`plainDepths`). Values are pinned by the RECORD rule: predicted by the model, two agreeing host runs, then pinned; the
digest must then match on both simulators.

**Timeline-run observation (clarify Q2, left to the plan):** the solver exposes an internal (not public)
`searched(_:start:budget:)` returning the result and the timeline-run count; `solve` forwards to it. The tests read it
through `@testable import` and expect fx-small 721 and quad 7,841, and that the result equals the result with a plain
closure (no memo) on the same level.

## Pre-mortem: temporal puzzles visual complexity

*Failure imagined:* the curriculum ships a level presented as having one synchronizing schedule that has several, a
level marked impossible that a player synchronizes, a hint whose toggles are more than needed, or a pendulum the scene
shows on its mark at a tick where the run has it elsewhere.

*Causes guarded against:*

- Pruning before a whole loop is decided (counterexample 1): the search judges prefixes with the run's
  decided-pendulum rule only, the memo changes only at whole loops, and every count is compared with a plain
  enumeration of every schedule.
- A flag trusted instead of physics (counterexample 2): the search and the checker use `physicalJudge` / the
  constraint form; `r03-g19-cx-flag` must give a 2-toggle witness with `contradictsFlag` true and `verify` false.
- A contrast that is no rejection case (counterexample 3): `PuzzleContrast.first` skips toggles that still
  synchronize; `r03-g19-cx-still` must report p0 s1 `unsynced`, and nil from `0|0`.
- A witness that does not fit the budget (`r03-g19-tight`): the checker replays the play with the level budget.
- A toggle count that is not minimal: compared with an independent breadth-first count and with `PuzzleValidator`.
- Visual complexity in later gates (swinging bobs, projected shadows, time-loop ghost trails, hold markers on a
  loop ring, scrubbing through ticks 0 … horizon, motion under Reduce Motion): the truth is integer positions per
  tick from `PendulumTimeglassRun`; the renderer of R03-G19-04 only portrays them, and no interpolation, easing or
  shading can change a verdict, a contact tick or an alignment tick. The scene must read its tick positions from the
  run rather than integrate its own motion.

*Residual risk:* a level with many free entries can exceed the default budget (wide: 8,929,081 nodes); the solver
returns `undecided`, and R03-G19-03 must choose levels the solver decides or raise their budget within the maximum.

## Rollback

Revert the commits. The puzzle edit only adds a declaration, so the run's bytes, every R03-G19-01 pin and every
earlier game are unchanged.

## Complexity Tracking

None. The Constitution Check has no violation.
