# Implementation Plan: R03-G18-01 — Wavefront Weaver: domain rules and normalized action contract

**Branch**: `r03-g18-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds one shared, game-free function to `VisualCoreMath` and Wavefront Weaver's pure rule kernel (owner
ruling 2026-12-03; spec FR-R03G1801-001 … 012).

1. **Shared piece in `VisualCoreMath`** (research S1): `CyclicProfile.travelIndex(waveNumber:distance:offset:)`, the
   overflow-checked k · d + o that Interference Orchard computes privately and Wavefront Weaver needs too. It has
   `///` docs, an API-baseline line, a README row and its own tests (`CyclicProfileTravelTests`), in its own file
   `CyclicProfile+Travel.swift` so `CyclicProfile.swift` keeps its writer. Interference Orchard is not changed.
2. **Wavefront Weaver's pure kernel `WavefrontWeaverCore`** in `Packages/ExperiencesRound03`, modelled on
   `PhotonOrchardCore`:
   - a versioned integer level (lattice size, wavelength, sources by cell and phase, anchored and locked sources,
     rocks, targets, forbidden cells, budget, impossible flag) with canonical encoding (`CanonicalJSON`) and
     fingerprint;
   - the weave state (a cell and a phase per source), per-cell distances (`manhattanDistance`), arrivals
     (`travelIndex`, `RingTurns.wrapped`), intensities (`weightedSum` over `cosineTable(steps: 12, scale: 8)`), nodes,
     the readout, the judgement (`unwoven` with missing targets and burning forbidden cells) and its prefix-sound
     constraint form over the movable cells and tunable phases;
   - the moves (`stepped(along:)` and `isInside(size:)` on `LatticeAxis`, `DialTurn` turns), normalized actions with
     typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance (Move = `WeaveMove`), the readout hash and the judgement digest over reachable states
     (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes once the owner's Developer Tools step is done. `WavefrontWeaver` joins CI round-three host group c
(research S8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `GridPoint` (`init(x:y:z:)`, `manhattanDistance(to:)`, `stepped(along:)`, `isInside(size:)`),
    `LatticeAxis`, `CyclicProfile.cosineTable(steps:scale:)` and `weightedSum(table:weights:indices:)`,
    `RingTurns.wrapped(_:count:)` and `stepped(_:direction:count:)`, `DialTurn` (`init?(control:direction:)`),
    `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)`, and the new
    `CyclicProfile.travelIndex(waveNumber:distance:offset:)`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)` and `joined`, `SnapshotHistory`,
    `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`,
    `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` and
    `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint form; the solver is
    R03-G18-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G18-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests` and
    `swift test --package-path Packages/VisualCore --filter CyclicProfileTravelTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing WavefrontWeaverCoreTests`,
    and `Packages/VisualCore` (scheme `VisualCore-Package`, `VisualCoreMathTests/CyclicProfileTravelTests`). They
    need the owner's Developer Tools step of 2026-12-22 (docs/release/owner-devtools-blocked-2026-12-22.md); until
    then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one readout computes at most 256 distances and arrivals; the digest visits at most 4,096
  states (3,264 for the fixture); the fixture's constraint search does 253 units of work. Measured on the host, not
  asserted; each test class under 30 s.
- **Constraints:** integers only; the game target uses Foundation only for `Data`; the shared file imports nothing
  beyond its module; no rendering dependency.
- **Scale/Scope:** 1 new shared source file, 1 shared test file; 4 game source files and 5 game test files (plus a
  shared test-fixture file); Package.swift, ci.yml filter, API baseline, READMEs.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `travelIndex` names no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Travel-index and independent field tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; sources, targets and nodes are described by number and symbol, not colour. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; every readout bounded by 64 cells × 4 sources. | PASS |
| X Licensing and provenance | Original rules from the archived design and its pitch. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G18. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  CyclicProfile (existing: cosineTable, crests, weightedSum, harmonicSum, descent)
      ── travelIndex(waveNumber:distance:offset:) → Int?                        new (CyclicProfile+Travel.swift)
  GridPoint (manhattanDistance, stepped(along:), isInside(size:)), LatticeAxis, RingTurns, DialTurn,
  StableHash, ReachableDigest (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

WavefrontWeaverCore
  WavefrontWeaverLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint, cells, cellIndex, isRock
      ── validate → WavefrontWeaverError
  WeaveState (a cell and a phase per source)
  WavefrontWeaverField
      cell(level, state, at:) → WeaveCellReadout
          d = source.manhattanDistance(to: cell); a = wrapped(travelIndex(12/λ, d, φ), 12)
          intensity = weightedSum(cosineTable, 1s, arrivals); node = every a == 0
      readout / judge / physicalJudge        woven | unwoven(missing:burning:) | impossible
      firstViolation(level, prefix:) → Int?  0 rock/shared cell, 1 target out of phase, 2 forbidden node (all decided)
      domainSizes(level), state(level, values:)
      moves(level, state) / applied(level, state, move) → WeaveState?   stepped(along:), isInside, RingTurns
      readoutHash(level, state), judgementDigest(level)   ReachableDigest, nil above 4,096 states
      sourceID(level, source:) / source(level, id:)  s<k>, canonical only
      describe(level, state, target:/forbidden:/source:)
  WavefrontWeaverPlay (state, SnapshotHistory) ── apply(WavefrontWeaverAction) → Result<Outcome, ActionRejected>
  WavefrontWeaverPuzzle: PuzzleRules (State = WeaveState, Move = WeaveMove)
```

Package dependency graph: `WavefrontWeaverCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G18-10; no XcodeGen change here (the products join `project.yml` at R03-G18-10). Context lifecycle:
none (no GL). CPU renderer isolation: later renderers read `readout(...)` and `judge(...)` (the intensities become the
interference heightfield, the nodes the bright points, the distances the radii of the wave shells); nothing reads
pixels or frame times. The Swift/GLSL boundary is first drawn in R03-G18-04 (snapshots) and R03-G18-05 (the
program); this feature has no GLSL. Device automation: none here; the device rows come at R03-G18-10 and run only
after ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+Travel.swift                         new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileTravelTests.swift                  new (agent A)
docs/api/visualcore-public-api.txt                                                            update (lead, --update)
Packages/VisualCore/README.md                                                                 modify (lead)
Packages/ExperiencesRound03/Package.swift                                                     modify (lead)
.github/workflows/ci.yml                                                                      modify (lead)
Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverLevel.swift                   new (agent B)
Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverField.swift                   new (agent B)
Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverPlay.swift                    new (agent C)
Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverPuzzle.swift                  new (agent C)
Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverTestFixtures.swift       new (agent B)
Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverLevelTests.swift         new (agent B)
Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverFieldTests.swift         new (agent B)
Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverPlayTests.swift          new (agent C)
Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverPuzzleTests.swift        new (agent C)
Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverCounterexampleTests.swift new (agent D)
README.md, docs/automatedtesting.md                                                           modify (lead)
```

Interfaces: [contracts/wavefront-weaver-core.md](contracts/wavefront-weaver-core.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, size (3 sides 1 … 4, 2 … 64 cells), wavelength (2, 3, 4, 6, 12), sources (1 … 4;
  phases 0 … 11), anchored, locked (sorted, distinct; some source free), rocks (0 … 16), targets (1 … 8), forbidden
  (0 … 8), cells (3 coordinates inside the lattice; distinct per list; no source, target or forbidden cell on a rock;
  no cell both target and forbidden), budget (1 … 60), startSolved. The first bad value throws
  `WavefrontWeaverError` with an `r3-g18.*` reason code; decoding adds `encoding` for unreadable or non-canonical
  bytes.
- **Arithmetic:** distances inside the lattice are 0 … 9, so k · d + φ ≤ 6 · 9 + 11 = 65; `travelIndex` returns nil
  only for malformed states far outside the lattice, which the field treats as arrival 6 (never a node,
  fail-closed). Every arrival is reduced by `RingTurns.wrapped(_, count: 12)`; intensities lie in −32 … 32. No float
  exists.
- **Termination:** every readout visits each cell once per source; the digest and every search are bounded by 4,096
  states or the given budget.
- **Constraint soundness:** variables per source in index order (cell if movable, phase if tunable). A source is
  decided once its variables are; its arrivals never change when later variables are fixed, so a refuted prefix has
  no woven completion. The model's numbers (research S4): fixture 253 units of work, 25 dead ends on constraint 0,
  207 on 1, the one solution [9, 8, 0]; counterexample 1, 40 units, no solution (36 on 1); counterexample 2, 25 units,
  [11, 11]; counterexample 3, 13 units, [11]. The tests repeat the brute-force comparison over every full assignment.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter CyclicProfileTravelTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `math-27`, `math-26` | The VisualCore package simulator run of the shared test class (held likewise) |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory (and the shared file) |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | The round-three group c filter with `WavefrontWeaver` added, run with `swift test` (research S8) |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal`, maxLength 10 (one woven state among 3,264 reachable); the fixture's
shortest witness is 4 steps, reached by 6 shortest sequences; `PuzzleValidator` saturates its path and solved-state
counts at 2, so it reports shortest 4, one solved state and 2 shortest paths (the tests count the 6 themselves); its
explored count is read from the first host run (research S5). `WavefrontWeaverError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g18-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all). The readouts, judgements and counts are
predicted by the independent Python model (research S7); the fingerprints, readout hash and judgement digest are
predicted by it before the first build from the contract's canonical bytes, pinned after two agreeing host runs and
cross-checked by an independent evaluation in the tests (plain loops with |Δx| + |Δy| + |Δz|, a literal cosine
table and `%` arithmetic, written separately from the kernel and the shared functions; every reachable state of each
counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target and `travelIndex` are additive; nothing else calls them.

## Parallel work and ownership

- **Agent A:** `CyclicProfile+Travel.swift` and its tests.
- **Agent B:** Level, Field, the shared test fixtures and the level and field tests, coded against the contract.
- **Agent C:** Play, Puzzle and their tests, coded against the contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against the contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 36 cells of three integers; a readout holds 64 cell readouts of at most 4
distances and 4 arrivals (under 10 KB); a judgement digest holds at most 4,096 states of at most 4 cells and 4 phases
(under 1 MB).

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the later renderer animates expanding translucent shells from every source, blends them
additively into a glowing heightfield with bloom, and lets the shells move with wall-clock time. Where three shells
nearly agree (intensity 15 of 16, as in counterexample 2) the glow looks as bright as a true node; shells of different
sources overlap into a haze in which players cannot tell which source's crest misses a target by one twelfth; a
forbidden cell beside a lit target bleeds light and looks burning; on a grazing camera the shells alias into moiré.
*Causes guarded against here:* the truth is an exact node flag per cell and an exact arrival per source in twelfths,
computed with no blending or tolerance; each target and forbidden cell has an explicit state in the readout and a
description naming every source's arrival, and every source's phase is a number. *Residual risk:* the renderer
(R03-G18-04/05) must mark nodes from the CPU flag only (never from summed brightness), draw a distinct symbol on lit
targets and burning forbidden cells, show each source's arrival at a selected cell, take shell radii from the CPU
distances at fixed ticks, and cap shell opacity so overlaps never reach node brightness; that is checked there with CPU
state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package and one shared function, no constitution deviation.
