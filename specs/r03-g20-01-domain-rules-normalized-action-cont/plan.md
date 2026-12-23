# Implementation Plan: R03-G20-01 — Time-Lock Labyrinth: domain rules and normalized action contract

**Branch**: `r03-g20-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds Time-Lock Labyrinth's pure rule kernel `TimeLockLabyrinthCore`, the twentieth round-three core
target in `Packages/ExperiencesRound03`, modelled on `PendulumTimeglassCore` (spec FR-R03G2001-001 … 012):

- a versioned integer level (grid size, route of cells, gates by route index and loop pattern, loop, locked gates,
  sentinels by pivot cell, axis, amplitude, start offset and direction, hold, horizon, budget, impossible flag) with
  canonical encoding (`CanonicalJSON`) and fingerprint;
- the gate patterns (the puzzle state), the run (the traveler advances unless the next cell's gate is closed in slot
  `RingTurns.wrapped(t, count: loop)`; every sentinel takes one `ShuttleStep.stepped()`), the readout per tick with
  contacts (`BodyContact.first`, traveler as body 0), the judgement (`escaped`, `caught`, `stranded`, `impossible`)
  and its prefix-sound constraint form over the gate slots;
- the toggle moves, normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
- a `PuzzleRules` conformance (Move = `LabyrinthToggle`), the readout hash and the judgement digest over reachable
  patterns (`ReachableDigest`).

No VisualCore change: the two pieces this game needs beyond the existing ones, `ShuttleStep` and `BodyContact`, were
lifted by R03-G19-01 for this game, and the copy check finds nothing further to lift (research S1). So there is no
API-baseline change and no reference regression. Host tests run on macOS; simulator package tests prove the pins on
both runtimes once the owner's Developer Tools step is done. `TimeLockLabyrinth` joins CI round-three host group c
(research S8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `ShuttleStep.init?(amplitude:offset:direction:)` and `stepped()`,
    `BodyContact.first(previous:current:)`, `CellGrid` (`init?(rows:columns:)`, `contains`, `row(of:)`,
    `column(of:)`, `index(row:column:)`, `neighbours(of:)`), `RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`,
    `ReachableDigest.sha256(from:limit:line:successors:)`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:violated:
    onSolution:)` and `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint
    form; the solver is R03-G20-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G20-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCoreTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    TimeLockLabyrinthCoreTests`. They need the owner's Developer Tools step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md); until then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one run takes at most 120 traveler moves, 360 shuttle steps and 3 · 121 contact tests; the
  digest visits at most 4,096 patterns (exactly 4,096 for the fixture), each judged by one run. Measured on the host,
  not asserted; each test class under 30 s.
- **Constraints:** integers only; Foundation only for `Data`; no rendering dependency.
- **Scale/Scope:** 4 game source files, 5 game test files and a shared test-fixture file; Package.swift, the ci.yml
  filter, README and the testing document.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | No VisualCore change; the baseline stays as it is. | PASS |
| II-a Preserve the reference | Untouched; VisualCore unchanged, so no reference regression is needed. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Independent run and contact tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every body, gate and contact is described by number and symbol. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; every run bounded by 120 ticks. | PASS |
| X Licensing and provenance | Original rules from the archived design and its pitch. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G20. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (existing): ShuttleStep, BodyContact, CellGrid, RingTurns, StableHash, ReachableDigest
VisualCoreSimulation (existing): CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch

TimeLockLabyrinthCore
  TimeLockLabyrinthLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint, grid, startShuttle, startPatterns,
      corridor(sentinel) ── validate → TimeLockLabyrinthError
  LabyrinthPatterns (open/closed per gate per slot), LabyrinthToggle (gate, slot)
  TimeLockLabyrinthRun
      steps(level, patterns)           t → t + 1: traveler i → i + 1 unless the gate on i + 1 is closed in slot
                                       RingTurns.wrapped(t, loop); every sentinel stepped()
      readout / judge / physicalJudge  per tick BodyContact.first(prev, cur) with the traveler as body 0,
                                       then arrival and hold: escaped(a) | caught(t, s) | stranded | impossible
      firstViolation(level, prefix:)   0 cannot arrive and hold by the horizon; 1 caught on the fixed part of the run
      domainSizes(level), patterns(level, values:)
      moves(level, patterns) / applied(level, patterns, toggle)
      readoutHash(level, patterns), judgementDigest(level)   ReachableDigest, nil above 4,096 patterns
      gateID(level, gate:) / gate(level, id:)                g<k>, canonical only
      describe(level, patterns, gate:/tick:)
  TimeLockLabyrinthPlay (patterns, edits, SnapshotHistory) ── apply(action) → Result<Outcome, ActionRejected>
  TimeLockLabyrinthPuzzle: PuzzleRules (State = LabyrinthPatterns, Move = LabyrinthToggle)
```

Package dependency graph: `TimeLockLabyrinthCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app
links nothing until R03-G20-10; no XcodeGen change here (the products join `project.yml` at R03-G20-10). Context
lifecycle: none (no GL). CPU renderer isolation: later renderers read `readout(...)` (the per-tick cells become the
ghost trails and timeline buffers, the waits the doors' pulses, the contact the warning) and `judge(...)`; nothing
reads pixels or frame times. The Swift/GLSL boundary is first drawn in R03-G20-04 (snapshots) and R03-G20-05 (the
program); this feature has no GLSL. Device automation: none here; the device rows come at R03-G20-10 and run only
after ImplementationLock-100.

## Project Structure

```text
Packages/ExperiencesRound03/Package.swift                                                       modify (lead)
.github/workflows/ci.yml                                                                        modify (lead)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthLevel.swift                 new (agent A)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthRun.swift                   new (agent A)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthPlay.swift                  new (agent B)
Packages/ExperiencesRound03/TimeLockLabyrinth/Core/TimeLockLabyrinthPuzzle.swift                new (agent B)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthTestFixtures.swift     new (agent A)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthLevelTests.swift       new (agent A)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthRunTests.swift         new (agent C)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthPlayTests.swift        new (agent B)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthPuzzleTests.swift      new (agent D)
Packages/ExperiencesRound03/TimeLockLabyrinth/CoreTests/TimeLockLabyrinthCounterexampleTests.swift new (agent D)
README.md, docs/automatedtesting.md                                                             modify (lead)
```

Interfaces: [contracts/time-lock-labyrinth-core.md](contracts/time-lock-labyrinth-core.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, columns, rows, route, routeStep, routeRepeat, loop, gates, patterns, locked,
  sentinels, axes, amplitudes, corridors, offsets, directions, overlap, hold, horizon, budget, startContact,
  startSolved (data-model.md). The first bad value throws `TimeLockLabyrinthError` with an `r3-g20.*` reason code;
  decoding adds `encoding` for unreadable or non-canonical bytes.
- **Arithmetic:** cells stay in 0 … 143, route indices in 0 … 31, offsets in −4 … 4, ticks in 0 … 120;
  `ShuttleStep.init?` refuses any shuttle whose next step could leave its corridor, and validation keeps every
  corridor inside the grid, so a sentinel's cell is always in the grid. No float exists.
- **Termination:** every run is 120 ticks at most; the digest and every search are bounded by 4,096 patterns or the
  given budget.
- **Constraint soundness:** the run up to the first tick the traveler stands before a gate with an undecided slot is
  identical in every completion, and no escape can happen before it (the traveler has not arrived); the arrival bound
  assumes every later gate open at once (research S4; checked by the model on every prefix of the fixture, the three
  counterexamples and five more levels, repeated by brute force in the tests).
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCoreTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `documented-api` | `check_documented_api.py --sources` the game directory |
| `api` | `python3 scripts/check_public_api.py` (unchanged baseline) |
| `ci-mirror` | The round-three group c filter with `TimeLockLabyrinth` added, run with `swift test` (research S8) |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |
| `catalog` | `python3 scripts/build_catalog.py --check`, last |

Certification: research S5. `TimeLockLabyrinthError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g20-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all; data-model.md). The runs, judgements and
counts are predicted by the independent Python model (research S7); the fingerprints, readout hashes and judgement
digests are predicted before the first build from the contract's canonical bytes, pinned after two agreeing host
runs and cross-checked by an independent evaluation in the tests (plain loops over the route and the corridors with
literal end reversal and pairwise cell comparison, written separately from the kernel and the shared types; every
pattern of each counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target is additive; nothing else calls it.

## Parallel work and ownership

- **Agent A:** Level, Run, the shared test fixtures and the level tests, coded against the contract.
- **Agent B:** Play, Puzzle and the play tests, coded against the contract.
- **Agent C:** the run tests (the independent evaluation, readouts and judgements).
- **Agent D:** the puzzle, counterexample, fixture and digest tests.
- **The lead:** Package.swift, ci.yml, READMEs, documents, installation, runs, ticks and commits. Agents draft in the
  scratchpad and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 32 route cells, 6 patterns of 8 slots and 3 × 5 sentinel integers; a readout
holds 121 ticks of 4 cells (under 20 KB); a judgement digest holds at most 4,096 patterns of 48 bits (under 1 MB).

## Pre-mortem: temporal-puzzle visual complexity

*Failure imagined:* the later renderer pulses every door and draws the traveler's ghost trail and every sentinel's
echo for the whole 120-tick run with smooth wall-clock easing. Six doors pulsing in offset loops blur into one
flicker in which players cannot read which slot is open; the eased traveler and a sentinel visibly pass each other
between two ticks without a warning (a swap contact); a waiting traveler looks like a slow walk; the escape is shown
at a slightly different moment than the CPU judged it, or the hold's countdown is drawn from frame time. *Causes
guarded against here:* the truth is an exact cell per body per integer tick, an explicit wait flag per step, every
gate's open slot per tick, the first contact with its tick, sentinel and kind (shared or swap), the arrival tick and
the hold; every gate, body and contact has a description with numbers. *Residual risk:* the renderer
(R03-G20-04/05) must place trails only at CPU tick cells with tick numbers, show each door's slot with a symbol and
its slot number, show a swap contact at its CPU tick, cap trail count and opacity, and show the hold countdown and
the escape from the CPU judgement only; that is checked there with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package, no VisualCore change, no constitution deviation.
