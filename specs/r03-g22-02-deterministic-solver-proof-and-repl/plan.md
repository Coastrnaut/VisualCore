# Implementation Plan: R03-G22-02 — Moire Observatory: deterministic solver, proof and replay

**Branch**: `r03-g22-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/r03-g22-02-deterministic-solver-proof-and-repl/spec.md` (clarified at
commit `27c0aa878`; the specify session's decisions Q1 … Q14 and the clarify session's five answers, both binding)

Everything named below as a new file, type, member, test or check value was a proposal at plan time and reads as
installed (T-015, 2026-12-26; solver commit `a6597104c`; contracts/solver.md); the committed inputs are those listed in
research.md §0, each with its file and line. Unlike R03-G21-02 (research §1 there), the proposed declarations
were not compiled at plan time: this drafting step runs no build. They were compiled at tasks in a scratch copy
(tasks.md §Compile trial at tasks: both targets built, 146 declarations, no signature change; scratch, not evidence),
and T-002 records that compile in research §1 before any agent drafts. Expected values come from the independent g2202
model (`.autonomy/private/lead-scripts/g2202`; `VC_REPO=<repo> python3 run_all.py` from a copy; prediction digest
`f980bb4e28a0dd794d6975cf0a364118fa0b5e57c2179eade43b9b6122316193`, re-run from a copy for this plan on 2026-12-26:
equal; "pins equal 24 of 24").

## Summary

Add an exact, budgeted solver to `MoireObservatoryCore` over the committed shared pieces, with no VisualCore change
(spec clarify Q2):

1. **Solver** (`MoireObservatorySolver.solve`): the committed unit-cost overload
   `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` (`CheapestDialSearch.swift:106`, body `:108 … 131`,
   last changed in `73db5de29`) with `MoireObservatorySky.domainSizes(level)` (`MoireObservatorySky.swift:248`: per
   free layer its rotation, 8 values, then its offset, p values), the board's start vector, the budget,
   `certificateLimit` 65,536 and `MoireObservatorySky.firstViolation` (`:275`) as `violated`. It counts every revealing
   setting, keeps the setting of fewest dial edits (ties to the first vector in odometer order), keeps the refutation
   certificate, re-judges the target with `physicalJudge` (`:189`) and reports one contrast through `PuzzleContrast`.
   No judgement memo, no visited set, no lit-point cache (Q13): work = sky judgements = nodes ≤ 1 + Σ 8^k · 8 ·
   (1 + p_(k+1)) ≤ 32,761 ≤ `defaultBudget` 40,000 (clarify answer 1).
2. **Replay and checkers** (`MoireObservatoryReplay`): the digest over `PuzzleReplay`/`FingerprintChain`, witness
   actions, the witness checker, the certificate checker over `RefutationChecker`, the R03-F07 parts.
3. **Board rule** `MoireObservatoryPuzzle.isBoard(_:)` in an additive extension inside the new solver file, so no
   R03-G22-01 file is edited.

No breadth-first walk and no `stranded` result (spec §Why not a breadth-first walk). No VisualCore source, test, API
baseline line or lift window; the round-three standard reference chunks are discussed in §Constitution Check.

## Technical Context

**Language/Version**: Swift 6 (strict concurrency; pure value types, `Sendable`); Swift Testing (`import Testing`).

**Primary Dependencies**: R03-G22-01's Core (`MoireObservatoryLevel`, `MoireSetting`, `MoireDial`, `MoireDialEdit`,
`MoireJudgement`, `MoireObservatorySky`, `MoireObservatoryPlay`, `MoireObservatoryAction`, `ActionRejected`,
`MoireObservatoryPuzzle`); from VisualCoreSimulation, all committed and unchanged: `CheapestDialSearch` (the unit-cost
overload), `CheapestDialOutcome` (`CheapestDialSearch.swift:14`), `CheapestSolution` and `ProductSearch` (through the
overload), `ProductSearchOutcome`, `ProductSearchError` (`ProductRefutation.swift:44`), `ProductRefutation` (`:21`),
`RefutationChecker` (`:195`, `verify` `:211`), `RefutationError` (`:166`), `PuzzleContrast` (`PuzzleContrast.swift:22`),
`PuzzleReplay` (`PuzzleReplay.swift:24`, `:49`), `FingerprintChain` (through `PuzzleReplay`), `PuzzleValidator`
(tests, `PuzzleValidator.swift:26`), `ReasonCodedError`. `MoireObservatoryCore` already depends on VisualCoreMath and
VisualCoreSimulation (`Packages/ExperiencesRound03/Package.swift:137 … 140`): no manifest change.

**Storage**: none. Witnesses and certificates are values; R03-G22-03 stores them.

**Testing**: host `swift test` (SwiftPM) for `Packages/ExperiencesRound03` (`MoireObservatoryCoreTests`: R03-G22-01's 69
tests in 5 suites, read from the committed files: 14 + 14 + 18 + 7 + 16 `@Test`; three new suites installed with 28, 16
and 4 tests, 117 tests in 8 suites in all, as logged by `host-core` ×3, `core-27` and `core-26`); simulators through
`scripts/xcodebuild_package.py`.

**Target Platform**: iOS 26+ (simulators `sim-27.2`, `sim-26.5`), macOS 15 host for `swift test`.

**Project Type**: pure-logic Swift package module. No XcodeGen change (see §XcodeGen).

**Performance Goals**: work counted in visited search nodes, never timed. Model: fx-small 353, trio 177, quad 73, wide
1,345, the 12 seeded levels 2,020 together, `r03-g22-worst` 32,761 (the node bound). Measured at implement only
(spec §Lessons): `PROBE fx-small-ms`, `PROBE wide-ms`, `PROBE worst-ms`. The tasks-time trial (tasks.md §Compile
trial at tasks; scratch, not evidence) timed the worst test's two searches in a debug build, unloaded: 1,205 ms at the
default budget and 1,180 ms at 32,760, about 2.4 s together; by research S12's load ratios about 4.2 s under the
mirror's load and about 7.7 s loaded. The plan-time arithmetic estimate (3.5 … 11 s, ceiling about 41 s) is superseded
by that trial; the clarify fallback still applies above 25 s. Measured at implement (2026-12-26, research §Tuning):
the test printed 7,095 / 6,530 / 4,048 ms in the three host-core runs; the `probe` run printed `fx-small-ms 10`,
`wide-ms 65`, `worst-ms 1693` and `worst-work 32761`; no fallback. Each test class under 30 s locally (printed, not
asserted).

**Constraints**: integers only; no clock (except the printed times of the probe and of `worstLevelAttainsTheNodeBound`,
in tests), no random source, no floating point; the solver is a pure function of level, start and budget; no R03-G22-01
file or pin changes; no VisualCore change, so the API baseline gains no line.

**Scale/Scope**: 2 new game sources + 3 new game test files in existing target paths; README and the testing doc.

### Memory budget (arithmetic, not measured)

- The search: one prefix of at most 8 `Int` (`ProductSearch`), the keeper's start, best and 0/1 cost rows (at most 8
  rows of at most 8 `Int`), the step list (at most 8 pairs). No state set, no memo.
- One sky judgement per node: at a full prefix `stars` (`MoireObservatorySky.swift:146`) over at most 144 points and
  4 layers, a result array of at most 144 points; at a proper prefix at most 4 decided layers against at most 8
  targets (`:491 … 497`). Released before the next node.
- The certificate: at most 65,536 entries of at most 8 `Int` (about 120 … 150 bytes each with array and enum
  overhead). A valid level's certificate holds at most the work, so at most 32,761 entries, under about 5 MB; largest
  in the tests `r03-g22-worst`'s 27,496 entries (about 3.3 … 4.1 MB), next wide's 1,066 and sf-03's 344.
- Tests: the plain enumeration and breadth-first reach (`IndependentSky.allSettings`, `reachable`) hold at most 4,096
  settings of one level at a time (well under 1 MB). The worst test holds one 27,496-entry certificate; its 32,760 run
  ends unfinished and drops its entries. The probe's own worst search may overlap it in parallel suites: under about
  10 MB together.
- Device memory waits for the device campaign after ImplementationLock-100.

### Numeric stability

- All quantities are small integers: rotations 0 … 7, offsets 0 … p − 1 ≤ 5, periods 2 … 6, sky coordinates 0 … 11,
  the residue argument |a·x + b·y + o| ≤ 49 (`MoireObservatorySky.swift:11`) taken through `RingTurns.wrapped`; at most
  8 variables; deltas −7 … 7 (start + delta stays inside the domain because `best` is); edit count ≤ 8; solution count
  ≤ 8⁴ · 6⁴ = 5,308,416 (far below `ProductSearch`'s 2⁶² saturation); work ≤ 100,000,000. No floating point in the
  solver, checkers or replay.
- The archived numeric risks (phase wrapping, singular derivative, grazing views; round3.md line 23480) reduce to the
  integer residue: there is no derivative, no angle and no sample (spec clarify Q14).
- The target is re-judged by `physicalJudge` before it is returned; a disagreement with the constraint form gives
  `undecided`, never a wrong witness.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering; nothing touches GL, EGL, ANGLE or GLSL. | PASS |
| II App-neutral public API | No VisualCore change (clarify answer 2): every algorithmic step is committed and shared; the game types (result, witness, contrast, errors, replay adapter) stay in `MoireObservatoryCore`; `///` docs on every declaration; the API baseline unchanged (`api`). | PASS |
| II-a Preserve the reference | Untouched; VisualCore unchanged (`vc-unchanged`), so rule 13 asks no reference regression. The two chunks `reference-1` and `reference-2` are planned as the round-three solver-gate standard (every R03-G01-02 … R03-G21-02 ran them; R03-G13-02 T-010 without a VisualCore change), alone; spec §Lessons (amended at plan) says rule 13 asks none and that both still run, and the spec's §Exit gates lists both. | PASS |
| III GPU lifecycle and threads | Pure values; closures non-escaping; no context, no thread, no actor. | PASS |
| IV Host-testable, test-first | Plain enumeration and breadth-first reach through R03-G22-01's `IndependentSky`, tampered certificates, `PuzzleValidator`, model values, the replay digest pinned by the RECORD rule; R03-G22-01's unchanged 69 tests and 24 pins as the regression oracle. | PASS |
| V Implementation before devices | No device item; device rows only after ImplementationLock-100. | PASS |
| VI Evidence over assertion | A run-check for every exit gate below; digest pinned on 3 runtimes. | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS |
| VIII Public APIs, privacy | Pure Swift; no network, no private API, no SDK. | PASS |
| IX Bounded untrusted input | Budget 1 … 100,000,000 and the board rule validated with typed errors before any work; memory bounded by the certificate limit and 8 variables. | PASS |
| X Licensing and provenance | Original code; textbook depth-first enumeration with refutation; source `round3.md` lines 23468–24532. | PASS |
| XI One app | No target, scheme or bundle identifier (`r03-g22.moire-observatory`, premium, unchanged). | PASS |
| XII One purchase, no advertising | Unaffected (UA-F08); nothing unlocks or gates a level. | PASS |
| XIII Code-driven visuals | No visuals in this feature. | PASS |

Post-design re-check (after data-model.md and contracts/solver.md): unchanged, every principle passes.

**Module ownership (Principle II):** `VisualCoreSimulation` owns the search, keeper, unit-cost search step,
certificate, checker, contrast, replay and chain; `MoireObservatoryCore` owns the board rule, the start read, the
variable → layer-and-dial mapping, the physical re-judgement, the contrast reason, the result and witness types and the
replay adapter. The about 20 lines of typed glue are not lifted (clarify answer 2).

## Architecture and flow

```text
VisualCoreMath (unchanged)        RingTurns.wrapped (inside the sky's lighting test only)
VisualCoreSimulation (unchanged)  CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)  [unit cost, :106]
                                     rows 0/1 ─▶ CheapestSolution ◀─ onSolution ── ProductSearch.run ─▶ violated
                                     └─▶ CheapestDialOutcome(search, best, bestCost = bestChanged, steps (i, Δ))
                                  RefutationChecker.verify · PuzzleContrast.first · PuzzleReplay.digest/replayed
                                  FingerprintChain · PuzzleValidator (tests)

MoireObservatoryCore
  MoireObservatoryPuzzle.isBoard(setting)               (additive extension in MoireObservatorySolver.swift)
  MoireObservatorySolver.solve(level, start, budget) ─▶ searched(...) (internal; result, sizes, raw outcome)
    budget 1 … 100,000,000 else .budget(n) · isBoard(origin) else .start("board")
    sizes = domainSizes(level) (8, p per free layer) · start[2q] = rotation, start[2q+1] = offset of freeLayers[q]
    found = CheapestDialSearch.run(sizes:, start:, budget:, keepLimit: 65,536,
              violated: { MoireObservatorySky.firstViolation(level, prefix: $0) })  ← one judgement per node, no memo
      throws .budget → .budget(budget) · other refusal or nil → undecided(work: 0)
      !finished → undecided(work) · best nil → unsolvable(work, certificate)
      setting(level, values: best) nil or physicalJudge ≠ solved or steps nil → undecided(work)
      step (i, Δ) → MoireDialEdit(layer: freeLayers[i / 2], dial: i even ? .rotation : .offset, value: start[i] + Δ)
                                                              (i ≥ 2F → undecided(work))
    contrast = PuzzleContrast.first(MoireObservatoryPuzzle(level:), from: target) { physicalJudge ≠ solved }
    bestCost 0 → trivial(witness) else solved(witness); contradictsFlag = level.certifiedImpossible
  MoireObservatoryReplay
    digest = PuzzleReplay.digest(from: MoireObservatoryPlay(level:), apply: _ = play.apply(a), fingerprint:)
    actions(for:in:) · verify(_:witness:) · verifyCertificate(_:_:) · pipelineParts(_:)
```

### Call and data flow

1. Caller → `MoireObservatorySolver.solve(level, start: nil, budget: 40,000)`; `start` nil means
   `level.startSetting` (`MoireObservatoryLevel.swift:397`).
2. Guards before any node: budget range, then `MoireObservatoryPuzzle(level:).isBoard(origin)`.
3. Entry vector from the board (spec clarify Q1): for free layer q ascending (`freeLayers`, `:372`), variable 2q is
   `origin.rotations[freeLayers[q]]` and variable 2q + 1 is `origin.offsets[freeLayers[q]]`.
4. The overload validates the dials (nil, no judge call), builds 0/1 rows, calls `ProductSearch.run`, which visits
   nodes depth first in odometer order and calls `violated` once per visited node (the root included).
5. `firstViolation` (`MoireObservatorySky.swift:275`, through the private `violations` `:478 … 498`): locked layers
   and every free layer with both dials in the prefix are decided (`filled`, `:466 … 475`); a proper prefix violates
   only constraint 0, when a decided layer does not light a target (`:491 … 497`); a full prefix is judged by the whole
   sky (`:484 … 489`). Sound on prefixes, exact on full vectors (R03-G22-01, decision 8).
6. The keeper records every solution; the outcome carries `best`, `bestCost` (= `bestChanged`) and one step per
   changed variable; the solver maps each step to a `MoireDialEdit` (`MoireObservatoryLevel.swift:156`).
7. Result assembly as above; the contrast costs at most 48 physical judgements (`moves` lists at most 4 · (7 + 5),
   `MoireObservatorySky.swift:23 … 25`) and is not counted as work.
8. Checkers (replay file) consume only the level, the public sky and play rules and the witness or certificate; they
   never call the solver.

### Package dependency graph (unchanged edges)

```text
MoireObservatoryCore ──────▶ VisualCoreSimulation ─────▶ VisualCoreMath, VisualCoreParameters
        └──────────────────────────────────────────────▶ VisualCoreMath
MoireObservatoryCoreTests ─▶ MoireObservatoryCore, VisualCoreSimulation, VisualCoreMath
```

No new product, target or edge (`Package.swift:91`, `:137 … 145`); no `Package.swift` is edited by this gate.

### Context lifecycle and CPU/renderer isolation

- No context lifecycle: no GL, no EGL, no render host, no GLSL change. The solver and the checkers run synchronously on
  the caller's thread and hold no state between calls; no actor, no main-actor isolation, no thread affinity. Swift
  Testing runs the new suites in parallel with R03-G22-01's; the worst level is searched only inside its own test and
  once in the probe (no shared lazy static is needed: wide costs 1,345 nodes), and the probe's printed milliseconds are
  taken under that parallel load (printed, never asserted). The probe suite lives in the `MoireObservatoryCoreTests`
  target, so every run filtered by that target or by `MoireObservatory` (`host-core` ×3, `core-27`, `core-26`,
  `ci-mirror-c`) runs it too: three worst searches per run (98,282 nodes), the probe's in parallel with the test's.
- CPU/renderer isolation: the solver reads the level's integers and the sky's exact judgements only, never render
  state, camera, colour, fringe shading or interpolation. The scene gates (R03-G22-04 … 05) portray the sky; they
  cannot change a verdict.

### ADR notes

None new. Packaging follows ADR-0009 (one app; no target, bundle identifier, scheme or listing); constitution 2.0.0
is ADR-0010, untouched. No lift, so no ADR-style lift record (contrast R03-G21-02 research S1); the decision not to
lift the typed glue is recorded as research S1 (context, decision, consequences, alternatives).

## Public API (contract)

See [contracts/solver.md](contracts/solver.md); data in [data-model.md](data-model.md); decisions in
[research.md](research.md).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g22-02-deterministic-solver-proof-and-repl/
├── spec.md              # /speckit-specify + /speckit-clarify output
├── plan.md              # This file (/speckit-plan)
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/solver.md  # Phase 1 output
├── checklists/          # /speckit-checklist
└── tasks.md             # Phase 2 output (/speckit-tasks; not created by /speckit-plan)
```

### Source Code (repository root; as installed in `a6597104c`)

```text
Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift            new (agent B)
Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryReplay.swift            new (agent D)
Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySolverTests.swift  new, 28 tests (agent C)
Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryReplayTests.swift  new, 16 tests (agent D)
Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySolverProbeTests.swift  new, 4 tests (agent D)
README.md, docs/automatedtesting.md                                                       lead
```

**Structure Decision**: the solver lives in the existing `MoireObservatoryCore` module and its test target (existing
target paths `MoireObservatory/Core` and `MoireObservatory/CoreTests`, `Package.swift:140`, `:145`; `Package.swift`
unchanged). R03-G22-01's ten files and 24 pins are untouched. The tests reuse `MoireObservatoryFixtures`,
`IndependentSky` and `LCG` (`MoireObservatoryTestFixtures.swift`, read-only) and add their own levels (`r03-g22-fx-b3`,
`r03-g22-cx-flag`, `r03-g22-cx-ring`, `r03-g22-worst`, `r03-g22-sf-01` … `-12`) in `MoireSolverFixtures` inside the
solver test file.

### File ownership and the parallel-agent split

| Owner | Files | Hands over |
|---|---|---|
| Lead | installs every agent file; `README.md`; `docs/automatedtesting.md`; the digest pin (one line of D's replay test file, after two agreeing runs); no `Package.swift`, `ci.yml` (unless the 459 s rule fires), VisualCore or R03-G22-01 file | builds; pins by the RECORD rule; runs every check; ticks; commits; pushes |
| B (solver) | `MoireObservatorySolver.swift` | `MoireSolverError`, `MoireContrast`, `MoireWitness`, `MoireSolverResult`, `MoireObservatorySolver` (`solve`, `searched`, `startValues`, `move(_:index:value:)`, `contrast`), the `isBoard` extension; calls the committed overload by its signature |
| C (solver tests) | `MoireObservatorySolverTests.swift` | `MoireModelRow`, `MoireSolverFixtures` (data-only and seeded levels, plain count and reach over `IndependentSky`, the 24-row table); the 28 tests of contract §Tests |
| D (replay, replay tests, probe) | `MoireObservatoryReplay.swift`, `MoireObservatoryReplayTests.swift`, `MoireObservatorySolverProbeTests.swift` | digest, actions, witness and certificate checkers, R03-F07 parts; `MoireReplayScript`, the non-failing pin helper `replayDigestIsPinned` and `pinnedReplayDigest` (the digest written in by the lead), tampered certificates, `PuzzleValidator` agreement, contrast commits; the non-failing probe suite |

One writer per file; three of at most ten agents (the letters are tasks.md's; A, R03-G21-02's lift agent, is not used;
D's three files may go to three agents D1 … D3 with the same frozen list). Agents draft in scratch copies and never
build, run `swift test`, commit or push; C writes against B's contract, D against B's contract, C's fixture API and its
own replay file (contracts/solver.md §Tests). The lead hands every agent the same frozen name list: every declaration
with labels, `throws(…)`, optionality and return type; the fixture API; `pinnedReplayDigest`; `MoireReplayScript`; and
the committed call forms of `MoireObservatoryTestFixtures.swift` as contracts/solver.md §Committed test fixtures writes
them out (the throwing `static func` levels of `enum MoireObservatoryFixtures` :48, each `throws(MoireObservatoryError)
-> MoireObservatoryLevel`: `fxSmall()` :57, `cxParity()` :65, `cxForbidden()` :72, `cxStrays()` :80, `pair()` :89,
`trio()` :97, `quad()` :106, `locked()` :115, `wide()` :124, `tight()` :133, `all()` :140;
`variant(_:targets:forbidden:allowance:start:) -> MoireObservatoryLevel?` :147; the free function `checkPin(_ label:
String, _ actual: String, _ pinned: String, sourceLocation: SourceLocation = #_sourceLocation)` :38, which records an
Issue on "RECORD" (`Issue.record` at :42) and is never used for the new pin; `struct LCG` :173 (`init(seed: UInt64)`
:178, `mutating func next(_ bound: Int) -> Int` :183); `enum IndependentSky` :189 with `judgement(_:_:
strayFirst:targets:forbidden:allowance:) -> String` :237, `allSettings(_:) -> [MoireSetting]` :270, `successors(_:_:)`
:298, `reachable(_:) -> [MoireSetting: Int]` :320 (from the stored start), `shortestCount(_:to:) -> Int` :338,
`setting(_:) -> MoireSetting` :362), compares every cross-agent reference with it before `build`, retests every agent
result before a task is ticked (an agent's report is not evidence) and scans agent files for e-mail-like strings,
absolute paths and UUID-like strings before committing.

### Install and ordering

No VisualCore change, so no lift window. One install of the five game files (tasks T-015):

1. Lead: `baseline`, `baseline-head` and `documented-decls-before` (the module unchanged since `2234da195`; inputs
   unchanged since the clarify commit `27c0aa878`; 117 declarations).
2. Agents B, C and D draft in parallel against the contract; nothing is installed yet.
3. **The install.** Every build of `Packages/ExperiencesRound03` compiles the whole round-three package and the
   VisualCore products it uses, so the five files are copied in only while `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing and no other gate's chain, script-test run or
   lift window is open. At plan time R03-G17-04 (Photon Orchard scene compiler) proposes a VisualCoreScenes lift
   (`MeshOutline.hueGlyph`, its spec :236) and a `ci.yml` group move; its uncommitted files would compile with this
   gate's builds, so `git status --short Packages .github` is read first, and a failure in a foreign file is named in
   the tick, never edited here.
4. Rows 4 … 13 run on the installed files; the solver commit follows the RECORD pair and the pin.
5. Rows 14 … 28 run on the final tree; `core-27` and `core-26` once as a parallel pair.

## Fail-closed paths

- **Solver, request:** budget outside 1 … 100,000,000 → `MoireSolverError.budget(n)` (`r3-g22.solver`); then a
  non-board start → `.start("board")`; both before any node (budget 0 with a non-board start → `.budget(0)`).
- **Solver, shared step:** `.budget` → `.budget(budget)`; any other refusal or a nil outcome → `undecided(work: 0)`.
- **Solver, witness:** `setting(level, values: best)` nil, `physicalJudge` not `solved`, `steps` nil, or a step index
  outside 0 ..< 2F → `undecided(work:)` with the work spent.
- **Replay:** a witness edit whose layer has no id (never for a board) → empty action list, so `verify` false; a
  certificate whose domain sizes differ from the level's → `RefutationError.size` before any entry; a dead end longer
  than the variables or a solution of the wrong length is refused by the closures (`notViolated`/`notSolved`).
- **Never a trap:** the sky tolerates malformed settings (`MoireObservatorySky.swift:18 … 21`); `MoireSetting` is
  unchecked (`MoireObservatoryLevel.swift:114 … 118`), which is why the board is checked before any work.

### Reasons that cannot fire (each recorded with its argument and asserted; spec §Impossible states)

| # | Case | Argument | Assertion (installed test; agent) |
|---|---|---|---|
| 1 | a `stranded` solver result | an edit sets any free dial to any other value, so every board reaches every other | `everySettingIsReachableSoNoStrandedResult`: `IndependentSky.reachable` holds every setting of the 24 small levels, 11,896 (C) |
| 2 | target fails the re-judgement | `firstViolation` on a full vector is nil exactly when `physicalJudge` is `solved` | `fullVectorJudgementAgreesWithThePhysicalSky`, 11,896 vectors, violated constraint = judgement kind (C) |
| 3 | a nil outcome or a refusal other than `.budget` | sizes 8 and p ≥ 2, the start a board, ≤ 8 ≤ 64 variables, keep limit 65,536 ≥ 0 | `sharedSearchNeverRefusesBeyondTheBudget`: the 24 and wide; worst in `worstLevelAttainsTheNodeBound`; the raw outcome of `searched` never nil (C) |
| 4 | `undecided` at the default budget, or a finished search without its certificate | work ≤ node bound ≤ 32,761 < 40,000 ≤ 65,536 | `workNeverExceedsTheNodeBound` (the 24 and wide); `worstLevelAttainsTheNodeBound` (32,761) (C) |
| 5 | a solution the keeper refuses | every solution is a full vector inside its domains; unit rows have one entry per value | same test as row 3: `best` non-nil exactly when the solution count is above 0 (C) |
| 6 | contrast reason `solved` or `impossible` | `PuzzleContrast` keeps only non-nil reasons; `physicalJudge` never says `impossible` | `contrastCommitGivesTheContrastReason` over every contrast (D) |
| 7 | a witness edit of a locked layer, or more edits than changed dials | locked layers are not variables; one step per changed variable | `witnessesNeverEditALockedLayerAndCountTheirChanges` (C) |
| 8 | `layerID` nil in `actions(for:in:)` | the target is a board: layers 0 … n − 1 | `everyWitnessListsItsActionsAndVerifies`: n + 1 actions per witness (D) |
| 9 | the no-violation branch of `violations` for a too-long or out-of-range prefix (`:481 … 482`) | `ProductSearch` builds only prefixes of at most 2F entries inside their domains | `certificateEntriesStayInsideTheDomains` over every kept certificate (C) |
| 10 | constraint 1 or 2 on a proper prefix | the committed form sets only flag 0 below a full prefix (`:491 … 497`) | the same test: every proper-prefix dead end carries constraint 0 (C) |
| 11 | `trivial` from a level's own start | the loader refuses a solving start (`startSolved`, `MoireObservatoryLevel.swift:287 … 290`) | `levelStartsAreNeverTrivial`: the 24 and wide; worst in its own test (C) |

## Compile and test plan

All argv relative to the repository root, argument lists only (no `bash -c`, no `python3 -c`, no pipes; the `|` in
a `--filter` value is regular-expression alternation inside one argument). Every check runs as `python3
scripts/migration_ledger.py run-check --gate R03-G22-02 --name <name> -- <argv>`. 28 planned run-checks.

| # | Check name | Command (argv) | Notes |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 2234da195 -- Packages/ExperiencesRound03/MoireObservatory` | before any edit: the module's working tree equals its last commit |
| 2 | `baseline-head` | `git diff --exit-code --stat 27c0aa878 HEAD -- Packages/ExperiencesRound03/MoireObservatory Packages/VisualCore/Sources/VisualCoreSimulation` | inputs unchanged since the clarify commit (moved from the spec's `a3b068ee9`; both diffs empty on 2026-12-26) |
| 3 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2202-mo-api.txt --update` | `public declarations: 117; undocumented: 0` (read for this plan with a scratch baseline, 2026-12-26) |
| 4 | `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | the install (T-015): the whole round-three package with the five Moire files |
| 5 | `g2201-unchanged` | `git diff --exit-code --stat 2234da195 -- Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryLevel.swift Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPlay.swift Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPuzzle.swift Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySky.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryCounterexampleTests.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryLevelTests.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryPlayTests.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryPuzzleTests.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySkyTests.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryTestFixtures.swift` | R03-G22-01's 10 files byte-identical (added in `162edaf24`, the counterexample file last changed in `2234da195`) |
| 6 | `no-hand-composition` | `git grep --no-index -L 'CheapestSolution(' -- Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift` | exit 0 and the file listed: the solver builds no keeper (FR-001); the text is absent from comments too |
| 7 | `no-judgement-memo` | `git grep --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift` | exit 0 and the file listed (Q13); added at plan, and in the spec's table since the plan amendment |
| 8 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2202-mo-api.txt --update` | `public declarations: 146; undocumented: 0` (117 + 29) |
| 9 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/MoireObservatory` | game sources |
| 10 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning naming a new Moire file |
| 11 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` | first RECORD run: prints `PROBE replay-digest <hex>` (non-failing helper), exit 0 |
| 12 | `host-core-r2` | same | second RECORD run; the digest is pinned only if every line matching `^PROBE replay-digest [0-9a-f]{64}$` in both logs agrees |
| 13 | `host-core-r3` | same | after the pin: every test passes, comparing the digest |
| 14 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySolverProbeTests` | the eight `PROBE` lines of FR-R03G2202-010, each checked present; `worst-ms` decides the clarify fallback (research S12) |
| 15 | `pin-set` | `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryReplayTests.swift` | exit 0 and the file listed once no "RECORD" pin is left (not `/usr/bin/grep -L`, which exits 1 when it lists the file) |
| 16 | `api` | `python3 scripts/check_public_api.py` | PASS; the rule: this gate adds no line. "public declarations: 6512" at plan and at the run of 2026-12-26 (6,513 baseline lines; R03-G17-04's lift not landed); 6513 (6,514 lines) once R03-G17-04's `MeshOutline.hueGlyph` lift lands; the tick names any foreign commit that moved the count |
| 17 | `vc-unchanged` | `git diff --exit-code --stat 27c0aa878 -- Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreParameters Packages/VisualCore/Sources/VisualCoreSimulation Packages/VisualCore/Tests/VisualCoreMathTests Packages/VisualCore/Tests/VisualCoreParametersTests Packages/VisualCore/Tests/VisualCoreSimulationTests` | the modules this target compiles against and their test targets are byte-identical (FR-R03G2202-013); scoped so a concurrent VisualCoreScenes lift of another gate does not fail it (the spec's table carries this form since the plan amendment; its specify form was all of `Packages/VisualCore`) |
| 18 | `core-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryCoreTests --result-name r03-g22-02-core-27` | parallel pair with 19; pinned digest |
| 19 | `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing MoireObservatoryCoreTests --result-name r03-g22-02-core-26` | parallel pair with 18 |
| 20 | `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` | the rule: the `--filter` value is group c's committed filter, read from `ci.yml` at run time and copied as one argument; shown here as at plan (13 names, `ci.yml:312`); 12 names once R03-G17-04 moves `PhotonOrchard` to group a; the tick names the line and whether `PhotonOrchard` was in it; alone. Run 2026-12-26 with these 13 names (`ci.yml:312`, `PhotonOrchard` in it): exit 0 in 455.12 s |
| 21 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | round-three solver-gate standard (Constitution II-a row); alone |
| 22 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | chunk 2; alone |
| 23 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | alone (no run-check, tick, ledger or agent write meanwhile, in this or another gate) |
| 24 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | alone |
| 25 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | alone |
| 26 | `docs` | `python3 scripts/validate_docs.py` | README, testing doc |
| 27 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | after the pushes; never `gh run watch` on a queued run; a failure is fixed before the next gate |
| 28 | `catalog` | `python3 scripts/build_catalog.py --check` | last, after any `planning_index.py build` |

### Host SwiftPM commands

Rows 4, 10, 11 … 14 and 20 are the host commands; each goes in its own call (`run_in_background` when long, never a
trailing `&`), no two `swift test` runs of one package overlap, and nothing in the working tree is edited while one
compiles it. Every run stays under 540 s; a run that nears it is split by whole test classes into `<check>-a` and
`<check>-b`.

**Check names:** a rerun after a failure or a change takes the next free `-rN` of its stem; planned names never borrow
such a suffix except the RECORD runs `host-core-r2` and `host-core-r3`.

**Absence checks:** rows 6, 7 and 15 use `git grep --no-index -L <pattern> -- <file>`, which lists the file and exits
0 exactly when the pattern is absent, and exits 1 when it is present. `grep -L` is not used: the run-check resolves
`/usr/bin/grep` (BSD grep 2.6.0), which exits 1 when it lists a file and 0 when it lists none (R03-G21-02 plan
§Absence checks, measured 2026-12-25).

**The worst level and the clarify fallback (spec clarify answer 3):** `worstLevelAttainsTheNodeBound` searches
`r03-g22-worst` twice, at the default budget (`unsolvable`, work 32,761, 27,496 entries, dead ends 0: 23,400 and 2:
4,096) and at 32,760 (`undecided(work: 32,760)`). The time cannot be measured before the solver exists, so the probe
measures one default search at implement (`PROBE worst-ms`) and the host-core logs print the test's own duration. If
that test exceeds 25 s on the host (or `worst-ms` exceeds 12,500, half of it), the fallback fixed at clarify applies:
the test runs at 32,760 only (still `undecided(work: 32,760)`), the 32,761 row is bounded by arithmetic from the model,
and the change is recorded as an amendment in tasks.md and research §Tuning. Tasks-time trial (research S12; scratch,
not evidence): about 2.4 s unloaded for the two searches, about 4.2 s under the mirror's load and 7.7 s loaded by S12's
ratios, far below 25 s; the plan-time estimate (3.5 … 11 s, ceiling about 41 s) is superseded. Measured at implement
(2026-12-26): the test printed 7,095 / 6,530 / 4,048 ms in `host-core`, `-r2` and `-r3`; `PROBE worst-ms` 4,525 and
3,741 in two host-core logs and 1,693 in `probe`, each with `worst-work 32761`; the fallback does not apply. The probe's
one default search runs in every run of the target (see §Context lifecycle), in parallel with the test, so a run's CPU
cost is three worst searches while its wall time is about the test's two; under the fallback the probe keeps its one
default search (it is the measurement, half the test's work) unless `worst-ms` exceeds 25,000, in which case it also
runs at 32,760 and prints `PROBE worst-work 32760`, recorded in the same amendment.

**CI group timing:** `MoireObservatory` is in group c of `round03-host-tests` (job limit 45 minutes,
`ci.yml:286`; filter `ci.yml:312`; join comment `ci.yml:303`). Last local mirror: `R03-G21-02.ci-mirror-c` 382.19 s
of 540 s; in its log the slowest Moire suite took 1.37 s (`MoireObservatorySkyTests`). The bundles run one after
another and the suites of one bundle in parallel, so the three new suites add about the time of the slowest (the
solver suite with its two worst searches, about 4 … 12 s by research S12): about 386 … 395 s, lower once R03-G17-04
moves `PhotonOrchard` (slowest suite `PhotonOrchardCompilerTests` 14.8 s in the same log) to group a (its clarify
answer 1; its spec :102). Above 432 s (80 %) the record notes a warning for the next group-c gate. As run
(`ci-mirror-c`, 2026-12-26, alone, `ci.yml:312` with `PhotonOrchard` still in it): exit 0 in 455.12 s, 72.93 s above
`R03-G21-02.ci-mirror-c` and above the estimate; the new suites finished by 3.669 s (solver), 2.216 s (probe) and
2.108 s (replay): the Moire bundle's slowest suite went from 1.37 s to 3.669 s, so the rest of the rise is not the
Moire bundle's. Above 432 s, so the warning is recorded (research §Tuning); under 459 s, so `ci.yml` is not edited. One
rule for `ci.yml`: no edit unless `ci-mirror-c` exceeds 459 s (85 %); then the heaviest stored-curriculum game of group
c moves to group d (own `ci.yml` hunk, dated comment naming the seconds, one writer of `ci.yml` at a time, coordinated
with R03-G17-04's move) rather than a test being shortened, followed by `ci-mirror-d` and the next free
`ci-mirror-c-rN`. No VisualCore file changes, so no SwiftPM cache key moves.

**Simulator matrix:** `sim-27.2` (the gate's interface evidence runtime) and `sim-26.5`, through
`scripts/xcodebuild_package.py` (bounded by `--max-seconds`, default 540), run as a parallel pair after `pgrep -fl
xcodebuild` prints nothing. No app test, no UI test, no audit (`VC_RUN_AUDITS` unset). Simulators are chosen by
runtime, never by an identifier from an old log. Developer Tools is enabled on this Mac since 2026-12-24 (R03-G22-01
ledger note of 2026-12-25), so no owner step is expected.

**XcodeGen:** none. No new target, no app file, no UI test folder, no `project.yml` change; Moire Observatory is
linked into the app only at its integration gate X-R03-G22.

**Device automation:** prepared but disabled. Pure logic, no device item; device rows start only after
ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`), then D1 → D2 → D3. Any later device
observation of this solver is tagged for after the lock.

**Deterministic fixture format:** levels built in Swift through `MoireObservatoryLevel`'s throwing initializer
(`MoireObservatoryLevel.swift:243 … 246`: `id`, `width`, `height`, `periods`, `rotations`, `offsets`, `locked`,
`targetX`, `targetY`, `forbiddenX`, `forbiddenY`, `allowance`, `budget`, `certifiedImpossible`): R03-G22-01's ten
fixtures (read-only), the data-only `r03-g22-fx-b3` (fx-small's data with budget 3, fingerprint `1652acc2…`),
`r03-g22-cx-flag` (locked's data with `certifiedImpossible`, `ffed223f…`), `r03-g22-cx-ring` (`d9cbf271…`) and
`r03-g22-worst` (`01dd7b1c…`), and the 12 seeded levels of spec §Model predictions as literals (sky, periods, start
setting, locked layers, targets, forbidden points, allowance, budget, flag; full fingerprints from the model's
`report.py`). Expected rows are a literal table of `;`-separated lines parsed in a loop into `MoireModelRow` (no nested
closure literals, CI type-check lesson). Values follow the RECORD rule: predicted by the model, two agreeing exit-0
host runs, then pinned; the digest must then match on both simulators. A level the initializer refuses, or a value
that differs, is traced to its cause in the model or the code and recorded in research §Tuning, never re-pinned to the
Swift output.

**Search observation:** the internal `searched(_:start:budget:)` returns the result, the sizes and the raw outcome;
`solve` forwards to it. Tests read it through `@testable import` for the two-variables-per-free-layer shape (sizes =
`domainSizes`, 2 … 8 entries), the node bound and the cannot-fire rows 3, 4 and 5.

## Pre-mortem: Wave mathematics visual complexity

*Failure imagined:* the shipped Moire Observatory shows a constellation star where the integer sky has none (a fringe
crossing that the drawn gratings suggest but the residues do not give), hides a star the sky lights, turns a grating
through angles that are not on the ring and so suggests settings that do not exist, presents a level as uniquely
revealing that has several revealing settings, marks impossible a level a player solves, offers a hint with more
edits than needed, or a contrast that does not fail the commit it is shown with.

*Causes guarded against:*

- Judging a free layer before both its dials are decided (counterexample 1): the search judges prefixes only through
  the committed `firstViolation`; the half-decided judge written in the test reports `unsolvable` after 42 nodes on
  fx-small and gets 5 of the 6 solvable small fixed levels wrong; every count is compared with a plain enumeration and
  a breadth-first reach through `IndependentSky`.
- A flag trusted instead of the sky (counterexample 2): `r03-g22-cx-flag` must give a 1-edit witness with
  `contradictsFlag` true and `verify` false; a `judge`-based search would report it `unsolvable`.
- A ring distance taken for an edit count (counterexample 3): `r03-g22-cx-ring` must give 1 edit (l0 rotation 4), not
  the ring rows' 2-edit `0/2,4/0`, which the play refuses at its second edit with budget 1.
- A contrast that is no rejection case: `PuzzleContrast.first` skips moves that still solve (sf-05 skips l0 rotations
  1 … 7, sf-06 skips l0 rotation 0).
- A witness longer than the budget: `r03-g22-fx-b3`'s fourth edit is refused (`budgetExhausted`).
- Visual complexity in later gates (the archived "u(t) = Σ A_i sin(ω_i t + φ_i)" sinusoids, "shimmering 3D grid
  volumes and projected moiré fringes", round3.md line 23491; the eight ring normals (1, 0) (2, 1) (1, 1) (1, 2) (0, 1)
  (−1, 2) (−1, 1) (−2, 1), `MoireObservatorySky.swift:8`, are not equally spaced in angle and have different lengths,
  so line spacing p/|n| differs per rotation): the truth is the integer readout (`readout`, `:167`; lit points, stars,
  strays, judgement). The scene (R03-G22-04 … 05) must place stars from the readout rather than detect fringe
  crossings in a shader, draw each grating at its exact normal direction rather than at 45° steps, ease a rotation
  edit only for display (no intermediate setting is ever judged, lit or announced), keep any sinusoidal shimmer a
  pure decoration that never moves a lit point, and portray a fringe pattern that aliases at the sky's 12 × 12
  resolution without implying stars between lattice points. A drawn star set must equal `stars` for the shown
  setting; Reduce Motion replaces the shimmer by a static grating.

*Residual risk:* none from the budget: the default 40,000 decides every valid level (32,761 nodes at most, attained by
`r03-g22-worst`). A default-budget search of the worst level took 1,205 ms in a debug build, unloaded, in the tasks-time
trial (scratch; about 2.1 … 3.9 s under load by research S12's ratios; the measured value is `PROBE worst-ms`: 1,693 in
`probe`, 3,741 … 4,525 in the host-core logs), so R03-G22-03 should compile curricula in release or keep its levels'
free layers below four of period 6; a later raise of `maxLayers` (`MoireObservatoryLevel.swift:187`), `maxPeriod`
(`:191`) or `rotationCount` (`:193`) fails the bound test `defaultsCoverTheNodeBound` and forces a recorded default
change.

## Rollback

Revert the solver commit (adds five files; no existing file changes), then the documents commit. Every R03-G22-01
pin and file is unchanged at each step, and no VisualCore or shared file was touched.

## Complexity Tracking

None. The Constitution Check has no violation.
