# Implementation Plan: R03-G24-02 — Snowflake Foundry: deterministic solver, proof and replay

**Branch**: `r03-g24-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g24-02-deterministic-solver-proof-and-repl/spec.md` (specified at
`2dfe3d8ca`, clarified at `49f12f9ea`; the specify session's decisions Q1 … Q12 and the clarify session's Q13 … Q15,
all binding; three amendments A1 … A3 found by this plan, §Spec amendments)

Canonical overrides: experience R03-G24 (`r03-g24.snowflake-foundry`) inside the single VisualCore app (ADR-0009),
premium tier through the shared purchase controller; no install, launch or test on a physical device before
ImplementationLock-100; ids FR-R03G2402-###, SC-R03G2402-### and T-R03G2402-###.

As installed (reconciled 2026-12-26, T-R03G2402-031): the five files of §Project Structure were added by the solver
commit `485d89b14` with every name below unchanged; the run-check rows carry their readings as run, and §Implementation
decisions as measured records what the install and the runs settled. The committed inputs are listed in research.md §0,
each with its file and line. As at R03-G23-02, the two Core files were compiled at plan time in a scratch copy (research
§1: build complete, 136 documented declarations, the committed 71 tests green, every model row of the 26 levels
reproduced; scratch, not evidence); T-R03G2402-002 at implement repeats the compile with the test-side fixture API
before any agent drafts. Expected values come from the independent g2402 model (`.autonomy/private/lead-scripts/g2402`;
`VC_REPO=<repo> python3 run_all.py` from a copy; prediction digest
`a24fe8e13a8a984eae22b98d2f3d397533c260fbf5faf7a4ef02e2bf8af85964`, re-run from a copy for this plan on 2026-12-26:
equal; "pins 28 reproduced 28").

## Summary

Add an exact, budgeted solver to `SnowflakeFoundryCore` over the committed shared pieces, with no VisualCore change
(spec Overrides, clarify Q14):

1. **Solver** (`SnowflakeFoundrySolver.solve`): the committed unit-cost overload
   `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` (`CheapestDialSearch.swift:106`, body `:108 … 131`,
   last changed in `73db5de29`) with `SnowflakeFoundryMould.domainSizes(level)` (`SnowflakeFoundryMould.swift:208`:
   3 per free dial, 1 … 6 variables), the board's start vector (one value per free dial, ascending), the budget,
   `certificateLimit` 65,536 and `SnowflakeFoundryMould.firstViolation` (`:233`) as `violated`. It counts every solving
   rule, keeps the rule of fewest dial edits (ties to the first vector in odometer order), keeps the refutation
   certificate, re-judges the target with `physicalJudge` (`:165`) and reports one contrast through `PuzzleContrast`.
   No judgement memo, no visited set: work = three-valued growths = nodes ≤ 1 + 3 + 9 + 27 + 81 + 243 + 729 = 1,093
   < `defaultBudget` 2,000 (clarify Q13).
2. **Replay and checkers** (`SnowflakeFoundryReplay`): the digest over `PuzzleReplay`/`FingerprintChain`, witness
   actions, the witness checker, the certificate checker over `RefutationChecker`, the R03-F07 parts.
3. **Board rule** `SnowflakeFoundryPuzzle.isBoard(_:)` in an additive extension inside the new solver file, so no
   R03-G24-01 file is edited.

No breadth-first walk in the solver (clarify Q14: `PuzzleShortestPath` is a test oracle only), no `stranded` result
(spec Overrides), no `ci.yml` edit (clarify Q15), no VisualCore source, test, API baseline line or lift window, and so
no reference regression (§Constitution Check, amendment A1).

## Technical Context

**Language/Version**: Swift 6 (strict concurrency; pure value types, `Sendable`); Swift Testing (`import Testing`).

**Primary Dependencies**: R03-G24-01's Core (`SnowflakeFoundryLevel`, `SnowflakeFoundryRule`, `SnowflakeFoundryEdit`,
`SnowflakeFoundryJudgement`, `SnowflakeFoundryCell` = `HexCell`, `SnowflakeFoundryMould`, `SnowflakeFoundryPlay`,
`SnowflakeFoundryAction`, `ActionRejected`, `SnowflakeFoundryPuzzle`); from VisualCoreSimulation, all committed and
unchanged since `73db5de29`: `CheapestDialSearch` (the unit-cost overload), `CheapestDialOutcome`
(`CheapestDialSearch.swift:14`), `CheapestSolution` and `ProductSearch` (through the overload only),
`ProductSearchOutcome` (`ProductRefutation.swift:67`), `ProductSearchError` (`:44`), `ProductRefutation` (`:21`),
`RefutationEntry` (`:10`), `RefutationChecker` (`:195`, `verify` `:211`), `RefutationError` (`:166`),
`PuzzleContrast` (`PuzzleContrast.swift:22`), `PuzzleReplay` (`PuzzleReplay.swift:24`, `:49`), `FingerprintChain`
(`FingerprintChain.swift:8`), `ReasonCodedError` (`ReasonCodedError.swift:8`); in the tests only `PuzzleShortestPath`
(`PuzzleShortestPath.swift:63`, the breadth-first oracle of clarify Q14), `ShortestPathOutcome` (`:27`),
`PuzzleValidator` (`PuzzleValidator.swift:26`), `PuzzleLevel` (`PuzzleLevel.swift:35`) and `FairnessBudget`
(`PuzzleRules.swift:53`). `SnowflakeFoundryCore` already depends on VisualCoreMath and VisualCoreSimulation
(`Packages/ExperiencesRound03/Package.swift:120 … 128`): no manifest change.

**Storage**: none. Witnesses and certificates are values; R03-G24-03 stores them.

**Testing**: host `swift test` (SwiftPM) for `Packages/ExperiencesRound03` (`SnowflakeFoundryCoreTests`: R03-G24-01's 71
tests in 5 suites, read from the committed files: 13 + 15 + 18 + 19 + 6 `@Test`; three new suites with 28, 16 and 4
tests, 119 tests in 8 suites in all); simulators through `scripts/xcodebuild_package.py`.

**Target Platform**: iOS 26+ (simulators `sim-27.2`, `sim-26.5`), macOS 15 host for `swift test`.

**Project Type**: pure-logic Swift package module. No XcodeGen change (see §XcodeGen).

**Performance Goals**: work counted in visited search nodes, never timed. Model: fx-small 25, plain 91 (the largest
fixed-level work), wide 79 (the largest mould), the 12 seeded levels 360 together, the 26 model levels 1,670 together,
`r03-g24-worst` 898 (the largest found; bound 1,093). Plan-time scratch measurements (research §Measurements; debug,
load average 15 … 21, not evidence): fx-small 14 ms, wide 198 ms, worst 80 ms; the 26 model rows 1.35 s; the
full-vector sweep over 10,620 rules 5.2 s; `PuzzleValidator.certify` on fx-small 106 ms. Measured again at implement
only (spec §Lessons): `PROBE fx-small-ms`, `PROBE wide-ms`, `PROBE worst-ms`. Each test class under
30 s locally (printed, not asserted). As measured: §Implementation decisions as measured.

**Constraints**: integers only; no clock (except the printed times of the probe suite, in tests), no random source, no
floating point; the solver is a pure function of level, start and budget; no R03-G24-01 file or pin changes; no
VisualCore change, so the API baseline gains no line.

**Scale/Scope**: 2 new game sources + 3 new game test files in existing target paths; README and the testing doc.

### Memory budget (arithmetic, not measured)

- The search: one prefix of at most 6 `Int` (`ProductSearch`), the keeper's start, best and 0/1 cost rows (at most 6
  rows of 3 `Int`), the step list (at most 6 pairs). No state set, no memo.
- One three-valued growth per node (`SnowflakeFoundryMould.violations`, `:469 … 487`): a lattice of at most 127 cells
  and two state arrays of at most 127 `UInt8`, at most 8 ticks; released before the next node.
- The certificate: at most 729 entries (one per full vector) of at most 6 `Int`, about 120 bytes each with the enum
  slot and the array header, so under about 90 KB; largest in the tests `r03-g24-worst`'s 599 entries (about 72 KB),
  next `r03-g24-plain`'s 61.
- Tests: the plain enumeration (`SnowflakeFoundryFixtures.allRules`, `SnowflakeFoundryPlain`) and the breadth-first
  oracle hold at most 729 rules of one level at a time (well under 1 MB).
- Device memory waits for the device campaign after ImplementationLock-100.

### Numeric stability

- All quantities are small integers: dial values 0 … 2, axial coordinates −6 … 6, at most 127 cells, 8 ticks, 6
  variables; deltas −2 … 2 (start + delta stays inside the domain because `best` is); edit count ≤ 6; solution count
  ≤ 729; work ≤ 100,000,000. No floating point in the solver, checkers or replay.
- The archived "vertex planes n·x<=d; polytope clipping with epsilon-scaled robust predicates" became six integer
  half-planes decided by the shared `HalfSpace.isStrictlyInside` (spec Overrides); there is no epsilon. The archived
  numeric risks ("zero-area faces, z-order transparencies, unmanifold mesh") do not reach the truth (spec clarify Q12).
- The target is re-judged by `physicalJudge` before it is returned; a disagreement with the constraint form gives
  `undecided`, never a wrong witness.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering; nothing touches GL, EGL, ANGLE or GLSL. | PASS |
| II App-neutral public API | No VisualCore change (clarify Q14): every algorithmic step is committed and shared; the game types (result, witness, contrast, errors, replay adapter) stay in `SnowflakeFoundryCore`; `///` docs on every declaration; the API baseline unchanged (`api`). | PASS |
| II-a Preserve the reference | Untouched; VisualCore unchanged (`vc-unchanged`), so rule 13 asks no reference regression, and the owner's faster-gates ruling (2026-11-14) keeps it for X gates and shared VisualCore features. `reference-1` and `reference-2` are conditional: they run, each alone, only if a VisualCore file changes, which no task plans (amendment A1 to spec §Lessons and §Exit gates). | PASS |
| III GPU lifecycle and threads | Pure values; closures non-escaping; no context, no thread, no actor. | PASS |
| IV Host-testable, test-first | Plain enumeration through R03-G24-01's `SnowflakeFoundryPlain`, the `PuzzleShortestPath` oracle, the full-vector and prefix sweeps, tampered certificates and witnesses, `PuzzleValidator`, model values, the replay digest pinned by the RECORD rule; R03-G24-01's unchanged 71 tests and 28 pins as the regression oracle. | PASS |
| V Implementation before devices | No device item; device rows only after ImplementationLock-100. | PASS |
| VI Evidence over assertion | A run-check for every exit gate below; digest pinned on 3 runtimes. | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS |
| VIII Public APIs, privacy | Pure Swift; no network, no private API, no SDK. | PASS |
| IX Bounded untrusted input | Budget 1 … 100,000,000 and the board rule validated with typed errors before any work; memory bounded by 6 variables and 729 certificate entries. | PASS |
| X Licensing and provenance | Original code; textbook depth-first enumeration with refutation; source `round3.md` lines 25598 … 26662 (the R03-G24-02 prompt at line 25753, the plan prompt at line 25771). | PASS |
| XI One app | No target, scheme or bundle identifier (`r03-g24.snowflake-foundry`, premium, unchanged). | PASS |
| XII One purchase, no advertising | Unaffected (UA-F08); nothing unlocks or gates a level. | PASS |
| XIII Code-driven visuals | No visuals in this feature. | PASS |

Post-design re-check (after data-model.md and contracts/solver.md): unchanged, every principle passes.

**Module ownership (Principle II):** `VisualCoreSimulation` owns the search, keeper, unit-cost search step,
certificate, checker, contrast, replay and chain; `SnowflakeFoundryCore` owns the board rule, the start read, the
variable → dial mapping, the physical re-judgement, the contrast reason, the result and witness types and the replay
adapter. The about 20 lines of typed glue are not lifted (research S1).

## Architecture and flow

```text
VisualCoreMath (unchanged)        HalfSpace.isStrictlyInside, HexCell (inside the mould's rules only)
VisualCoreSimulation (unchanged)  CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)  [unit cost, :106]
                                     rows 0/1 ─▶ CheapestSolution ◀─ onSolution ── ProductSearch.run ─▶ violated
                                     └─▶ CheapestDialOutcome(search, best, bestCost = bestChanged, steps (i, Δ))
                                  RefutationChecker.verify · PuzzleContrast.first · PuzzleReplay.digest/replayed
                                  FingerprintChain · PuzzleShortestPath, PuzzleValidator (tests only)

SnowflakeFoundryCore
  SnowflakeFoundryPuzzle.isBoard(rule)                 (additive extension in SnowflakeFoundrySolver.swift)
  SnowflakeFoundrySolver.solve(level, start, budget) ─▶ searched(...) (internal; result, sizes, raw outcome)
    budget 1 … 100,000,000 else .budget(n) · isBoard(origin) else .start("board")
    sizes = domainSizes(level) (3 per free dial) · start[i] = origin.dials[freeDials[i]]
    found = CheapestDialSearch.run(sizes:, start:, budget:, keepLimit: 65,536,
              violated: { SnowflakeFoundryMould.firstViolation(level, prefix: $0) })  ← one growth per node, no memo
      throws .budget → .budget(budget) · other refusal or nil → undecided(work: 0)
      !finished → undecided(work) · best nil → unsolvable(work, certificate)
      rule(level, values: best) nil or physicalJudge ≠ solved or steps nil → undecided(work)
      step (i, Δ) → SnowflakeFoundryEdit(dial: freeDials[i], value: start[i] + Δ)    (i ≥ F → undecided(work))
    contrast = PuzzleContrast.first(SnowflakeFoundryPuzzle(level:), from: target) { physicalJudge ≠ solved }
    bestCost 0 → trivial(witness) else solved(witness); contradictsFlag = level.certifiedImpossible
  SnowflakeFoundryReplay
    digest = PuzzleReplay.digest(from: SnowflakeFoundryPlay(level:), apply: _ = play.apply(a), fingerprint:)
    actions(for:in:) · verify(_:witness:) · verifyCertificate(_:_:) · pipelineParts(_:)
```

### Call and data flow

1. Caller → `SnowflakeFoundrySolver.solve(level, start: nil, budget: 2,000)`; `start` nil means `level.startRule`
   (`SnowflakeFoundryLevel.swift:349`).
2. Guards before any node: budget range, then `SnowflakeFoundryPuzzle(level:).isBoard(origin)` (research S3).
3. Entry vector from the board (spec clarify Q1): variable i is `origin.dials[freeDials[i]]`, free dials ascending
   (`freeDials`, `:342`).
4. The overload validates the dials (nil, no judge call), builds 0/1 rows, calls `ProductSearch.run`, which visits
   nodes depth first in odometer order and calls `violated` once per visited node (the root included).
5. `firstViolation` (`SnowflakeFoundryMould.swift:233`, through the internal `violations` `:469 … 487`): locked dials
   keep their stored values, decided free dials take the prefix, the rest are unknown; one three-valued growth; 0 a
   target cell surely empty, else 1 a cell outside the target surely ice. Sound on prefixes, exact on full vectors
   (model: 10,620 full vectors agree, 5,297 proper prefixes sound, 0 disagreements).
6. The keeper records every solution; the outcome carries `best`, `bestCost` (= `bestChanged`) and one step per
   changed variable; the solver maps each step to a `SnowflakeFoundryEdit` (`SnowflakeFoundryLevel.swift:116`).
7. Result assembly as above; the contrast costs at most 12 physical judgements (`moves` lists at most 6 · 2,
   `SnowflakeFoundryMould.swift:174 … 183`) and is not counted as work.
8. Checkers (replay file) consume only the level, the public mould and play rules and the witness or certificate; they
   never call the solver.

### Package dependency graph (unchanged edges)

```text
SnowflakeFoundryCore ──────▶ VisualCoreSimulation ─────▶ VisualCoreMath, VisualCoreParameters
        └──────────────────────────────────────────────▶ VisualCoreMath
SnowflakeFoundryCoreTests ─▶ SnowflakeFoundryCore, VisualCoreSimulation, VisualCoreMath
```

No new product, target or edge (`Package.swift:98`, `:120 … 128`); no `Package.swift` is edited by this gate.

### Context lifecycle and CPU/renderer isolation

- No context lifecycle: no GL, no EGL, no render host, no GLSL change. The solver and the checkers run synchronously on
  the caller's thread and hold no state between calls; no actor, no main-actor isolation, no thread affinity. Swift
  Testing runs the new suites in parallel with R03-G24-01's; the worst level (898 nodes, about 80 ms at plan; `PROBE
  worst-ms` 72 alone and 218 … 296 inside the target runs as measured) needs no own suite and no lazy static. The probe
  suite lives in the `SnowflakeFoundryCoreTests` target, so every run filtered by that target or by `SnowflakeFoundry`
  (`host-core` ×3, `core-27`, `core-26`, `ci-mirror-a`) runs it too.
- CPU/renderer isolation: the solver reads the level's integers and the mould's exact judgements only, never render
  state, camera, colour, dispersion or interpolation. The scene gates (R03-G24-04 … 05) portray the ice; they cannot
  change a verdict.

### ADR notes

None new. Packaging follows ADR-0009 (one app; no target, bundle identifier, scheme or listing); constitution 2.0.0
is ADR-0010, untouched. No lift, so no ADR-style lift record; the decision not to lift the typed glue is recorded as
research S1 (context, decision, consequences, alternatives).

## Public API (contract)

See [contracts/solver.md](contracts/solver.md); data in [data-model.md](data-model.md); decisions in
[research.md](research.md). Declarations: 31 public first lines, of which 29 are new normalized lines (`public var
reasonCode: String` and `public static let maxBudget: Int` already exist in the module), so `documented-decls` goes from
107 to 136 with 0 undocumented (model `api.py`; plan-time scratch compile: 136; as run, `documented-decls` 136 with 0
undocumented).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g24-02-deterministic-solver-proof-and-repl/
├── spec.md              # /speckit-specify + /speckit-clarify output (amended A1 … A3 at plan)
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
Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundrySolver.swift          new, 246 lines (agent B)
Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryReplay.swift          new, 138 lines (agent D)
Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundrySolverTests.swift
    new, 1,340 lines, 28 tests (agent C)
Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryReplayTests.swift
    new, 921 lines, 16 tests (agent D; pin line by the lead)
Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundrySolverProbeTests.swift
    new, 128 lines, 4 tests (agent D)
README.md, docs/automatedtesting.md                                                     lead
```

All five game files were added by the solver commit `485d89b14` and have not changed since; the README row and the
testing-doc entry came with `321e2857f`.

**Structure Decision**: the solver lives in the existing `SnowflakeFoundryCore` module and its test target (existing
target paths `SnowflakeFoundry/Core` and `SnowflakeFoundry/CoreTests`, `Package.swift:123`, `:128`; `Package.swift`
unchanged). R03-G24-01's ten files and 28 pins are untouched. The tests reuse `SnowflakeFoundryFixtures`,
`SnowflakeFoundryPlain` and `SnowflakeFoundryLCG` (`SnowflakeFoundryTestFixtures.swift`, read-only) and add their own
levels (`r03-g24-cx-pinned`, `r03-g24-cx-short`, `r03-g24-cx-flag`, `r03-g24-worst`, `r03-g24-sf-01` … `-12`) in
`SnowflakeFoundrySolverFixtures` inside the solver test file.

### File ownership and the parallel-agent split

| Owner | Files | Hands over |
|---|---|---|
| Lead | installs every agent file; `README.md`; `docs/automatedtesting.md`; the digest pin (one line of D's replay test file, after two agreeing runs); no `Package.swift`, `ci.yml` (unless the 459 s rule fires), VisualCore or R03-G24-01 file | builds; pins by the RECORD rule; runs every check; ticks; commits; pushes |
| B (solver) | `SnowflakeFoundrySolver.swift` | `SnowflakeFoundrySolverError`, `SnowflakeFoundryContrast`, `SnowflakeFoundryWitness`, `SnowflakeFoundrySolverResult`, `SnowflakeFoundrySolver` (`solve`, `searched`, `startValues`, `move(_:index:value:)`, `contrast`), the `isBoard` extension; calls the committed overload by its signature |
| C (solver tests) | `SnowflakeFoundrySolverTests.swift` | `SnowflakeFoundryModelRow`, `SnowflakeFoundrySolverFixtures` (data-only and seeded levels, the 26-row table, plain count, the breadth-first oracle, node bound and whole tree); the 28 tests of contract §Tests |
| D (replay, replay tests, probe) | `SnowflakeFoundryReplay.swift`, `SnowflakeFoundryReplayTests.swift`, `SnowflakeFoundrySolverProbeTests.swift` | digest, actions, witness and certificate checkers, R03-F07 parts; `SnowflakeFoundryReplayScript`, the non-failing pin helper `replayDigestIsPinned` and `pinnedReplayDigest` (written in by the lead), tampered certificates and witnesses, `PuzzleValidator` agreement, contrast commits; the non-failing probe suite, sole owner of the eight `PROBE` lines |

One writer per file; three of at most ten agents (the letters follow R03-G22-02's; A, a lift agent, is not used). As
executed: B, C and D were briefed together after T-002 (T-003), each in its own copy of the T-002 scratch build; D's
three files stayed with one agent (no D1 … D3 split). Agents draft in scratch copies and never build, run `swift
test`, commit or push; C writes against B's contract, D against B's contract, C's fixture API and its own replay file
(contracts/solver.md §Tests). The lead hands every agent the same frozen name list: every declaration with labels,
`throws(…)`, optionality and return type; the fixture API; `pinnedReplayDigest`; `SnowflakeFoundryReplayScript`; the
text bans of `no-private-search` and `no-judgement-memo` (the solver and replay files never contain `head += 1`,
`prefix.append(0)`, `ProductSearch.run`, `CheapestSolution(` or `BlockJudgementMemo`, not even in a comment); and the
committed call forms of `SnowflakeFoundryTestFixtures.swift` as contracts/solver.md §Committed test fixtures writes
them out (`checkPin` :30, which records an Issue on "RECORD" at :34 and is never used for the new pin; the throwing
`static func` levels of `enum SnowflakeFoundryFixtures` :40, each `throws(SnowflakeFoundryError) ->
SnowflakeFoundryLevel`; `variant(_:target:start:ticks:)` :169; `allRules(_:)` :179; `cells(_:)` :60; `columns(_:)`
:49; `struct SnowflakeFoundryLCG` :205 with `init(seed: UInt64 = 1)` :210 and `mutating func next(below bound: Int)
-> Int` :215; `enum SnowflakeFoundryPlain` :224 with `judgeText(_:_:) -> String` :311 and `finalIce(mould:seeds:
ticks:dials:)` :300). The lead compares every cross-agent reference with the list before `build`, retests every agent
result before a task is ticked (an agent's report is not evidence) and scans agent files for e-mail-like strings,
absolute paths and UUID-like strings before committing.

### Install and ordering

No VisualCore change, so no lift window. One install of the five game files:

1. Lead: `baseline`, `baseline-head` and `documented-decls-before` (the module unchanged since `42c42e4b7`; inputs
   unchanged since the clarify commit `49f12f9ea`; 107 declarations).
2. Lead: T-R03G2402-002 repeats the contract compile in a scratch copy with the test-side fixture API; agents B, C
   and D then draft in parallel against the frozen list; nothing is installed yet.
3. **The install.** Every build of `Packages/ExperiencesRound03` compiles the whole round-three package and the
   VisualCore products it uses, so the five files are copied in only while `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` shows no run of this repository, no other gate's chain or
   script-test run is running and no foreign uncommitted file lies under `Packages`. `git status --short Packages
   .github` is read first, and a failure in a foreign file is named in the tick, never edited here.
4. Rows 4 … 14 run on the installed files; the solver commit follows the RECORD pair and the pin.
5. Rows 15 … 18 run on the committed tree (`core-27` and `core-26` once as a parallel pair); rows 20 … 24 before
   converge (tasks T-028, T-030, T-032); row 19 (`ci-mirror-a`) once, alone, on the final tree after converge (clarify
   Q15; analyze A1), a later change under `Packages` taking the next free `ci-mirror-a-rN`; row 25 (`pin-set`) at the
   close, just before row 26 (`catalog`).

## Fail-closed paths

- **Solver, request:** budget outside 1 … 100,000,000 → `SnowflakeFoundrySolverError.budget(n)` (`r3-g24.solver`);
  then a non-board start → `.start("board")`; both before any node (budget 0 with a non-board start → `.budget(0)`).
- **Solver, shared step:** `.budget` → `.budget(budget)`; any other refusal or a nil outcome → `undecided(work: 0)`.
- **Solver, witness:** `rule(level, values: best)` nil, `physicalJudge` not `solved`, `steps` nil, or a step index
  outside 0 ..< F → `undecided(work:)` with the work spent.
- **Replay:** a witness edit whose dial has no id (outside 0 … 5; never for a board) → empty action list, so `verify`
  false; a certificate whose domain sizes differ from the level's → `RefutationError.size` before any entry; a dead
  end longer than the variables or holding a value outside 0 … 2 violates nothing (`violations`, `:472 … 473`), so the
  checker refuses it `notViolated`; a solution of the wrong length is refused by `rule(values:)` (`notSolved`) or by
  the checker's own `size("setting")`.
- **Never a trap:** the mould reads malformed dials as inert (`SnowflakeFoundryMould.swift:23 … 25`);
  `SnowflakeFoundryRule` is unchecked (`SnowflakeFoundryLevel.swift:91 … 93`), which is why the board is checked
  before any work.

### Reasons that cannot fire (each recorded with its argument and asserted; spec §Impossible states)

| # | Case | Argument | Assertion (installed test with its `@Test` line; agent) |
|---|---|---|---|
| 1 | a refusal of the shared search other than its budget (`domain`, `variables`, `keepLimit`), or a nil `CheapestDialSearch` outcome | sizes are 3, at most 6 ≤ 64 variables, keep limit 65,536 ≥ 0, the start vector read from a board has one value 0 … 2 per variable (`CheapestDialSearch.swift:108`, `:114`) | `sharedSearchNeverRefusesBeyondTheBudget` (`SnowflakeFoundrySolverTests.swift:1025`): the 26 model levels; the raw outcome of `searched` non-nil after a guard pass; `best` non-nil exactly when the solution count is above 0 (C) |
| 2 | solutions that exist but cannot be reached (a `stranded` case) | any free dial takes any value in one edit, so every rule over the free dials is within `freeDials.count` edits | `everyRuleIsReachable` (`:1063`): a `PuzzleShortestPath` walk with no goal ends `exhausted(3^F)` on every level, 10,620 rules in all (C) |
| 3 | a nil certificate | at most 729 entries < 65,536 (`certificateLimit`) | `certificatesAreAlwaysKept` (`:1262`): every finished search of the 26 keeps its certificate; 3^6 < `certificateLimit` from public constants (C) |
| 4 | `undecided` at the default budget | work ≤ 1,093 < 2,000 | `defaultBudgetDecidesEveryLevel` (`:815`): the bound computed in a loop from `SnowflakeFoundryLevel.dialCount` and `dialValues`; no budget equals 2,000 on fx-small (work 25); worst 898 (C) |
| 5 | `trivial` from a level's own start | the loader refuses a solving start (`startSolved`, `SnowflakeFoundryLevel.swift:242 … 245`) | `levelStartsAreNeverTrivial` (`:1040`): the 26 (C) |
| 6 | a kept target that `physicalJudge` does not solve | `firstViolation` is exact on full vectors (`SnowflakeFoundryMould.swift:34 … 35`); if it failed the answer is `undecided`, never a wrong witness | `everyTargetIsSolvedPhysically` (`:1048`): 19 solvable levels; with `fullVectorJudgementAgreesWithThePhysicalJudge` (`:968`) over 10,620 vectors (C) |
| 7 | a contrast reason `solved` or `impossible` | `PuzzleContrast` takes only non-nil reasons and `physicalJudge` never says `impossible` (`:161 … 168`) | `contrastCommitGivesTheContrastReason` (`SnowflakeFoundryReplayTests.swift:487`): each of the 19 contrasts has the reason `physicalJudge` gives its rule, never `solved` or `impossible`; the 12 contrast commits (D) |
| 8 | a witness edit of a locked dial, or two edits of one dial | locked dials are not variables; one step per changed variable | `witnessesEditFreeDialsOnceAndReplay` (`SnowflakeFoundrySolverTests.swift:663`) (C) |
| 9 | `dialID` nil in `actions(for:in:)` | every edit names a dial 0 … 5 (`:250 … 253`) | `everyWitnessListsItsActionsAndVerifies` (`SnowflakeFoundryReplayTests.swift:574`): n + 1 actions per witness (D) |
| 10 | the no-violation branch of `violations` for a prefix longer than the free dials or a value outside 0 … 2 (`:472 … 473`) | the shared search builds only prefixes of at most F entries inside their domains | `certificateEntriesStayInsideTheDomains` (`SnowflakeFoundrySolverTests.swift:1279`): every kept entry; every dead end carries constraint 0 or 1 (C) |

## Compile and test plan

All argv relative to the repository root, argument lists only (no `bash -c`, no `python3 -c`, no pipes; the `|` in
a `--filter` value is regular-expression alternation inside one argument). Every check runs as `python3
scripts/migration_ledger.py run-check --gate R03-G24-02 --name <name> [--timeout <s>] -- <argv>`; the run-check's own
`--timeout` defaults to 600 s (`scripts/migration_ledger.py:836`) and is given explicitly as 900 for the script tests.
**26 planned run-checks.**

| # | Check name | run-check `--timeout` | Command (argv) | Notes |
|---|---|---|---|---|
| 1 | `baseline` | 600 (default) | `git diff --exit-code --stat 42c42e4b7 -- Packages/ExperiencesRound03/SnowflakeFoundry` | before any edit: the module's working tree equals its last commit (empty on 2026-12-26); as run exit 0, empty stat |
| 2 | `baseline-head` | 600 (default) | `git diff --exit-code --stat 49f12f9ea HEAD -- Packages/ExperiencesRound03/SnowflakeFoundry Packages/VisualCore/Sources/VisualCoreSimulation` | inputs unchanged since the clarify commit (empty on 2026-12-26); as run exit 0, empty stat |
| 3 | `documented-decls-before` | 600 (default) | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2402-sf-api.txt --update` | `public declarations: 107; undocumented: 0` (read for this plan without `--update`, 2026-12-26); as run exit 0 with 107 and 0 |
| 4 | `build` | 600 (default) | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | the install: the whole round-three package with the five Snowflake Foundry files; as run exit 0 in 10.3 s, "Build complete! (8.84 sec)", no compile fix |
| 5 | `g2401-unchanged` | 600 (default) | `git diff --exit-code --stat 42c42e4b7 -- Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryLevel.swift Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryMould.swift Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryPlay.swift Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryPuzzle.swift Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryCounterexampleTests.swift Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryLevelTests.swift Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryMouldTests.swift Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryPlayTests.swift Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryPuzzleTests.swift Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryTestFixtures.swift` | R03-G24-01's 10 files byte-identical (last changed in `42c42e4b7`); as run exit 0, empty stat |
| 6 | `no-private-search` | 600 (default) | `git grep --no-index -L -e 'head += 1' -e 'prefix.append(0)' -e 'ProductSearch.run' -e 'CheapestSolution(' -- Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundrySolver.swift Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryReplay.swift` | exit 0 and both files listed: no own queue, odometer, search call or keeper (FR-R03G2402-001); the texts are absent from comments too; `CheapestSolution(` added at plan (amendment A3); as run exit 0 listing both files |
| 7 | `no-judgement-memo` | 600 (default) | `git grep --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundrySolver.swift` | exit 0 and the file listed (FR-R03G2402-002); as run exit 0, the solver file listed |
| 8 | `documented-decls` | 600 (default) | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2402-sf-api.txt --update` | `public declarations: 136; undocumented: 0` (107 + 29; plan-time scratch compile printed 136); as run exit 0 with 136 and 0 |
| 9 | `documented-api` | 600 (default) | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/SnowflakeFoundry` | game sources; the plan-time copy read 28 VisualCore names, all documented; as run PASS, "public VisualCore names: 1135; used by Packages/ExperiencesRound03/SnowflakeFoundry: 30; documented: 30" |
| 10 | `type-check-scan` | 600 (default) | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning naming a new Snowflake Foundry file (the plan-time copy printed one, in `VisualCoreMath/Matrix.swift:125`, not this gate's); as run exit 0, "Build complete! (7.09 sec)", no warning at all |
| 11 | `host-core` | 600 (default) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` | first RECORD run: prints `RECORD replay-digest <hex>` (non-failing helper) and the probe's eight lines, exit 0; as run exit 0 in 25.8 s, "Test run with 119 tests in 8 suites passed after 11.486 seconds", `RECORD replay-digest` and `PROBE replay-digest` `b014f566…f106` |
| 12 | `host-core-r2` | 600 (default) | same as row 11 | second RECORD run; the digest is pinned only if every line matching `^RECORD replay-digest [0-9a-f]{64}$` and `^PROBE replay-digest [0-9a-f]{64}$` in both logs agrees; as run exit 0 in 20.1 s, 119 tests in 8 suites, the same `b014f566…f106` in all four lines of the two logs, so the lead pinned it |
| 13 | `host-core-r3` | 600 (default) | same as row 11 | after the pin: every test passes, comparing the digest; the ten cannot-fire assertions pass; as run exit 0 in 21.8 s, 119 tests in 8 suites with the pin |
| 14 | `probe` | 600 (default) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySolverProbeTests` | the eight `PROBE` lines of FR-R03G2402-010, each present exactly once; as run exit 0 in 8.3 s, "4 tests in 1 suite", each line once (`wide-work 79`, `worst-work 898`) |
| 15 | `api` | 600 (default) | `python3 scripts/check_public_api.py` | PASS; the rule: this gate adds no line. "public declarations: 6516" (6513 at the clarify commit, + 3 from R03-G16-05's lift `d03dc8474`, VisualCoreRendering and VisualCoreShaderSource, 2026-12-26); the tick names any later foreign commit that moved the count; as run exit 0, "public declarations: 6516; undocumented: 0", PASS |
| 16 | `vc-unchanged` | 600 (default) | `git diff --exit-code --stat 2dfe3d8ca -- Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreParameters Packages/VisualCore/Sources/VisualCoreSimulation Packages/VisualCore/Tests/VisualCoreMathTests Packages/VisualCore/Tests/VisualCoreParametersTests Packages/VisualCore/Tests/VisualCoreSimulationTests` | from the specify commit; scoped as at R03-G23-02 so another gate's VisualCoreScenes or rendering change does not fail it (FR-R03G2402-013); as run exit 0, empty stat |
| 17 | `core-27` | 600 (default) | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SnowflakeFoundryCoreTests --result-name r03-g24-02-core-27` | parallel pair with 18; pinned digest; the gate's interface evidence runtime; as run on `485d89b14`'s tree exit 0 in 28.2 s, "Test run with 119 tests in 8 suites passed", `** TEST SUCCEEDED **` |
| 18 | `core-26` | 600 (default) | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing SnowflakeFoundryCoreTests --result-name r03-g24-02-core-26` | parallel pair with 17; as run exit 0 in 33.6 s, 119 tests in 8 suites, `** TEST SUCCEEDED **` |
| 19 | `ci-mirror-a` | 600 (default) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` | the rule: group a's committed filter read from `ci.yml` at run time (`:296`, 8 names on 2026-12-26) and copied as one argument; once, alone, on the final tree (clarify Q15); within 540 s; a warning above 432 s; above 459 s the R03-G17-04 rule (§CI group timing); not run yet (T-029, after converge) |
| 20 | `script-tests-a` | 900 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | alone (no run-check, tick, ledger or agent write meanwhile, in this or another gate); as run exit 0 in 45.0 s, "Ran 557 tests" OK |
| 21 | `script-tests-b` | 900 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | alone; as run exit 0 in 22.8 s, "Ran 508 tests" OK |
| 22 | `script-tests-c` | 900 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | alone; as run exit 0 in 344.1 s, "Ran 356 tests" OK |
| 23 | `docs` | 600 (default) | `python3 scripts/validate_docs.py` | README, testing doc; as run exit 0, "PASS: 619 feature dossiers checked, 0 problems" |
| 24 | `ci-read` | 600 (default) | `gh run list --workflow ci.yml --branch main --limit 3` | after the pushes; never `gh run watch` on a queued run; a failure is fixed before the next gate; not run yet |
| 25 | `pin-set` | 600 (default) | `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryReplayTests.swift` | once, at the close after converge, before `catalog`; exit 0 and the file listed once no "RECORD" pin is left; not run yet (the pin holds the digest since `485d89b14`) |
| 26 | `catalog` | 600 (default) | `python3 scripts/build_catalog.py --check` | last, after any `planning_index.py build`; not run yet |

**Conditional run-checks (not among the 26):** each runs only if its trigger fires and is named in the tick that runs
it: `reference-1` (`python3 scripts/release_check.py --only reference-engine-xcframework
reference-build-projectm-ios-sim reference-clean`) and `reference-2` (`python3 scripts/release_check.py --only
reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
projectm-reference-ios26`), each alone with run-check `--timeout 900`, **only if a VisualCore file changes** (no task
plans one; amendment A1); `ci-mirror-d`, `ci-mirror-e` and the next free `ci-mirror-a-rN` (group a past 459 s; the `-rN`
also after a change under `Packages` that follows row 19, analyze A1); the next free `host-core-rN` (a class above 30 s
in two logs, a convergence source change, a failed run); the next free `-rN` of any row after a failure or a change.

### Host SwiftPM commands

Rows 4, 10, 11 … 14 and 19 are the host commands; each goes in its own call (`run_in_background` when long, never a
trailing `&`), no two `swift test` runs of one package overlap, and nothing in the working tree is edited while one
compiles it. Every run stays under 540 s; a run that nears it is split by whole test classes into `<check>-a` and
`<check>-b`.

**Check names:** a rerun after a failure or a change takes the next free `-rN` of its stem; planned names never borrow
such a suffix except the RECORD runs `host-core-r2` and `host-core-r3`.

**Absence checks:** rows 6, 7 and 25 use `git grep --no-index -L <pattern> -- <file>`, which lists the file and exits
0 exactly when the pattern is absent, and exits 1 when it is present. `grep -L` is not used: the run-check resolves
`/usr/bin/grep` (BSD grep 2.6.0), which exits 1 when it lists a file and 0 when it lists none (R03-G21-02 plan
§Absence checks).

**The RECORD rule:** `SnowflakeFoundryReplayTests.pinnedReplayDigest` starts as "RECORD"; the helper
`replayDigestIsPinned` prints `RECORD replay-digest <hex>` on every run (analyze A3) and passes while it does (never
`checkPin`, which records an Issue on "RECORD", `SnowflakeFoundryTestFixtures.swift:34`). The `PROBE replay-digest` line
belongs to the probe suite only (FR-R03G2402-010; amendment A2), so a run of the target prints each `PROBE` line once.
After `host-core` and `host-core-r2` exit 0 with agreeing `RECORD replay-digest` and `PROBE replay-digest` lines, the
lead writes the value in (one line); `host-core-r3` compares it; `pin-set` proves no "RECORD" is left. The model
predicts `b014f566…` (spec §Model predictions; the plan-time scratch compile printed the same value); a differing Swift
value is traced to its cause in the model or the code and recorded in research §Tuning, never re-pinned silently. As
run: the value was the model's, so nothing was traced; it is pinned at `SnowflakeFoundryReplayTests.swift:187`.

**Probe lines, each owned by one suite:** `SnowflakeFoundrySolverProbeTests` prints, once per run, `PROBE
replay-digest <hex>`, `PROBE replay-digest-action7-v2 <hex>`, `PROBE replay-digest-empty <hex>` (test
`replayDigests`), `PROBE fx-small-ms <n>` (test `fxSmallAtTheDefaultBudget`), `PROBE wide-ms <n>` and `PROBE wide-work
<n>` (test `wideAtTheDefaultBudget`, model 79), `PROBE worst-ms <n>` and `PROBE worst-work <n>` (test
`worstAtTheDefaultBudget`, model 898). No other suite of the target prints a line starting `PROBE `. There is no worst
suite and no fallback: the worst search is 898 nodes, about 80 ms in the plan-time debug copy under load (as
measured: `PROBE worst-ms` 72 alone, 218 … 296 inside the target runs; `PROBE worst-work 898` in every log).

**CI group timing (FR-R03G2402-014; research S12):** `SnowflakeFoundry` is in group a of `round03-host-tests` (job
limit 45 minutes, `ci.yml:286`; filter `ci.yml:296`; the join comment `:292 … 294`). Last local mirror:
`R03-G23-02.ci-mirror-a` 379.7 s of 540 s (8 names), with the Snowflake Foundry bundle 10.3 s (71 tests). The bundles
run one after another and the suites of one bundle in parallel, so the three new suites add about the time of the
slowest (the solver suite with its full-vector and prefix sweeps; about 5 s alone in the plan-time copy, about 10 s
beside the other suites): group a about 385 … 395 s, under 432 s. Above 432 s (80 %) the record notes a warning; past
459 s (85 %) group a's heaviest game moves to group d if `ci-mirror-d` stays under 432 s, else to a new group e
(R03-G17-04's rule), with the conditional run-checks `ci-mirror-d`, `ci-mirror-e` and the next free `ci-mirror-a-rN`;
then `ci.yml` gets its own hunk with a dated comment naming the seconds (one writer of `ci.yml` at a time). No
VisualCore file changes, so no SwiftPM cache key moves.

**Simulator matrix:** `sim-27.2` (the gate's interface evidence runtime) and `sim-26.5`, through
`scripts/xcodebuild_package.py` (bounded by `--max-seconds`, default 540), run as a parallel pair after `pgrep -fl
xcodebuild` shows no run of this repository. No app test, no UI test, no audit (`VC_RUN_AUDITS` unset). Simulators are
chosen by runtime, never by an identifier from an old log. Developer Tools is enabled on this Mac since 2026-12-24
(R03-G24-01's simulator runs), so no owner step is expected. `core-26` stays although the faster-gates ruling
(2026-11-14) keeps iOS 26 for X gates: SC-R03G2402-006 asks the digest on 3 runtimes, and the run is a package test,
no app or interface pass (R03-G23-02 analyze A22 kept it for the same reasons; analyze A10). As run: `core-27` and
`core-26` as a parallel pair after an empty `pgrep`, no owner step needed.

**XcodeGen:** none. No new target, no app file, no UI test folder, no `project.yml` change; Snowflake Foundry is
linked into the app only at its integration gate X-R03-G24.

**Device automation:** prepared but disabled. Pure logic, no device item; device rows start only after
ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`), then D1 → D2 → D3. Any later device
observation of this solver is tagged for after the lock.

**Deterministic fixture format:** levels built in Swift through `SnowflakeFoundryLevel`'s throwing initializer
(`SnowflakeFoundryLevel.swift:218 … 220`: `version`, `id`, `mould`, `seedQ`, `seedR`, `ticks`, `dials`, `locked`,
`targetQ`, `targetR`, `budget`, `certifiedImpossible`): R03-G24-01's ten fixtures (read-only), the data-only
`r03-g24-cx-pinned` (tight's data with dial 5 locked, flagged; `95faa7f6…`), `r03-g24-cx-short` (fx-small's data with
budget 3; `1fad8986…`), `r03-g24-cx-flag` (locked's data, flagged; `02cbfc86…`) and `r03-g24-worst` (`2457ce1a…`), and
the 12 seeded levels of spec §Model predictions as literals (mould, seeds, ticks, start dials, locked dials, budget,
flag, target cells; full fingerprints of data-model.md §Model rows). Expected rows are a literal table of `;`-separated
lines parsed in a loop into `SnowflakeFoundryModelRow` (no nested closure or nested array literals, CI type-check
lesson). Every value except the replay digest is a model prediction asserted directly; the digest follows the RECORD
rule. A level the initializer refuses, or a value that differs, is traced to its cause in the model or the code and
recorded in research §Tuning, never re-pinned to the Swift output.

**Search observation:** the internal `searched(_:start:budget:)` returns the result, the sizes and the raw outcome;
`solve` forwards to it. Tests read it through `@testable import` for the one-variable-per-free-dial shape (sizes =
`domainSizes`, 1 … 6 entries of 3), the node bound and the cannot-fire rows 1, 3 and 4.

## Implementation decisions as measured

Recorded at the reconcile (2026-12-26, T-R03G2402-031) from the run-check logs and the installed files; research
§Tuning has the per-run readings.

- **One install, no fix.** The five agent files went in as one install on a quiet tree (T-019): every cross-agent
  reference matched the frozen list, `build` exit 0 with no compile error and no fix, and no first line of the contract
  changed (`documented-decls` 136, 0 undocumented, as T-002's scratch compile).
- **Model values held on the first run.** `host-core` passed every assertion of the 26 rows, the 51 boundaries, the
  9 refusals, the tampered certificates and witnesses, the 12 contrast commits and the validator counts; no test was
  tuned and no value traced.
- **The RECORD pair agreed with the model.** `host-core` and `host-core-r2` printed `RECORD replay-digest` and `PROBE
  replay-digest` `b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106`, equal to the model; the lead pinned
  it (`SnowflakeFoundryReplayTests.swift:187`) and `host-core-r3`, `core-27` and `core-26` compared it. The witness,
  action-7 and empty-list digests printed equal to the model in all five target logs.
- **No worst suite.** The default budget 2,000 decides every level: `PROBE worst-work 898` and `wide-work 79` in every
  log; `worst-ms` 72 alone and 218 … 296 inside the target runs; `wide-ms` 144 alone and 484 … 811 inside them.
- **Every class below the 30 s line, so no conditional `host-core-rN` split.** "Passed after" (wall time of a parallel
  run) on the host (`host-core` / `-r2` / `-r3`): solver 10.4 / 10.8 / 10.6 s, replay 6.5 / 7.4 / 5.5 s, probe 6.8 /
  6.2 / 5.5 s; on the simulators (`core-27` / `core-26`): solver 12.4 / 13.3 s, replay 8.4 / 10.9 s, probe 7.8 /
  7.2 s; the whole target 11.5 … 11.9 s on the host and 14.0 … 14.2 s on the simulators.
- **Probe ownership held.** Every target log printed each of the eight `PROBE` lines once and the replay helper's two
  `RECORD` lines once; no other suite printed a `PROBE ` line.
- **VisualCore use.** `documented-api` counts 30 VisualCore names used by the game sources (the plan-time copy read
  28), all documented; `api` stays at 6516 and `vc-unchanged` is empty, so the reference chunks of amendment A1 stay
  conditional and did not run.
- **Type-check scan clean.** `type-check-scan` printed no warning at all (the plan-time copy's `Matrix.swift:125`
  warning did not appear).
- **Fixture use.** As installed the replay tests reach the seeded and worst levels only through `modelLevels()`; they
  call `cxShort()`, `cxFlag()`, `modelLevels()`, `plainCount(_:)`, `editText(_:)` and `rows()`
  (contracts/solver.md §Tests).
- **Open at the reconcile.** `ci-mirror-a` (row 19, after converge), `ci-read`, `pin-set` and `catalog` have not run;
  the group a estimate of 385 … 395 s (§CI group timing) is therefore not yet re-checked against a measured mirror.

## Spec amendments (found by this plan; applied to spec.md with the plan commit)

- **A1 Reference regression conditional.** Spec §Lessons ("The two reference chunks still run as the round-three
  solver-gate standard") and §Exit gates (`reference-1`, `reference-2`) → the chunks run only if a VisualCore file
  changes (CLAUDE.md rule 13; the owner's faster-gates ruling of 2026-11-14: the reference regression at X gates and
  shared VisualCore features). No task plans a VisualCore change, so they are conditional run-checks, not planned ones.
- **A2 RECORD helper line.** Spec §Lessons says the replay tests' RECORD helper prints `PROBE replay-digest <hex>`,
  while FR-R03G2402-010 makes the probe suite the one owner of that line, printed once per run; a run of the whole
  target would print it twice. The helper prints `RECORD replay-digest <hex>` instead; the pair rule reads both lines.
- **A3 `no-private-search` pattern.** FR-R03G2402-001 forbids composing `ProductSearch` and `CheapestSolution` by hand;
  the spec's argv tests `ProductSearch.run` but not the keeper. `-e 'CheapestSolution('` is added (R03-G22-02's
  `no-hand-composition`), so one check covers both.

## Pre-mortem: Crystal solids visual complexity

*Failure imagined:* the shipped Snowflake Foundry grows animated fractal dendrites into fragile crystalline spires
(beveled polyhedra, faceted signed-distance fields, instanced lattices and faux dispersion, round3.md line 25621), and
the player sees ice in a cell the CPU left empty, a spire that suggests a growth step the rule does not take, a
six-fold form that breaks symmetry under the camera, a level marked impossible that a player solves, a "unique" level
with a second solving rule, a hint with more edits than needed, or a contrast that does not fail the commit it is shown
with.

*Causes guarded against:*

- A prefix judged too eagerly (a cell called empty while an unknown dial could still freeze it): the search judges
  prefixes only through the committed three-valued `firstViolation`; the full-vector and prefix sweeps (10,620 vectors,
  5,297 proper prefixes) and the plain enumeration through `SnowflakeFoundryPlain` check every count.
- A flag trusted instead of the mould (`r03-g24-cx-flag`): a 2-edit witness with `contradictsFlag` true and `verify`
  false; a `judge`-based search would report 0 solutions there.
- A locked dial edited by a lock-blind search (`r03-g24-cx-pinned`): `unsolvable(work: 19)` with a 13-entry
  certificate over 243 rules, the start `110220` refused `start("board")`, the play's k6→0 refused `lockedDial`.
- A witness longer than the level budget (`r03-g24-cx-short`): the fourth edit refused `budgetExhausted`, the commit
  `failedCommit:missing:0.2`, `verify` false.
- A contrast that is no rejection case: `PuzzleContrast.first` skips moves that still solve; on 12 of 12 eligible
  levels the commit after witness and contrast reports the contrast's reason.
- Visual complexity in later gates: the truth is the integer readout (`readout`, `frames`, the judgement). The scene
  (R03-G24-04 … 05) must draw ice only in cells `frames` lists for the shown tick, keep dendrite tips, bevels and
  dispersion inside those cells, ease a growth step only for display (no intermediate rule is ever judged, lit or
  announced), keep the six-fold symmetry of the lattice exact (the ring of `HexCell.directions`, never a rotated float
  approximation), and play a hint by `SnowflakeFoundryReplay.actions(for:in:)` so the drawn sequence is the verified
  one. A drawn ice set must equal `frames` for the shown rule and tick; Reduce Motion replaces animated growth by the
  final frame.

*Residual risk:* none from the budget: the default 2,000 decides every valid level (1,093 nodes at most; 898 found). A
later raise of `SnowflakeFoundryLevel.dialCount` (`:168`) or `dialValues` (`:170`) fails the bound test
`defaultBudgetDecidesEveryLevel` and forces a recorded default change. R03-G24-03's curriculum caps (solver depth 14 …
50 moves per world) cannot be met with six dials and are its own decision (spec §Assumptions).

## Rollback

Revert the solver commit (adds five files; no existing source file changes), then the documents commits. Every
R03-G24-01 pin and file is unchanged at each step, and no VisualCore or shared file was touched.

## Complexity Tracking

None. The Constitution Check has no violation.
