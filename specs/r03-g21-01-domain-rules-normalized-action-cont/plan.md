# Implementation Plan: R03-G21-01 — Phase Garden: domain rules and normalized action contract

**Branch**: `r03-g21-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds Phase Garden's pure rule kernel `PhaseGardenCore`, the twenty-first round-three core target in
`Packages/ExperiencesRound03`, modelled on `TimeLockLabyrinthCore` (spec FR-R03G2101-001 … 012):

- a versioned integer level (cycles, start phases and stamina per flower, pollen links, loop, start gust loop, locked
  slots, hold, horizon, budget, impossible flag) with canonical encoding (`CanonicalJSON`) and fingerprint;
- the gust loop (the puzzle state), the run (every phase + 1, the gust of slot `RingTurns.wrapped(t, count: loop)`
  + 1, blooms in index order, the pollen cascade in bloom order, resets to 0, lone counts), the readout per tick, the
  judgement (`synced`, `wilted`, `unsynced`, `impossible`) and its prefix-sound constraint form over the free slots;
- the gust edits (the moves), normalized actions with typed rejections and cues, play with undo, redo and an undoable
  restart;
- a `PuzzleRules` conformance (Move = `GardenEdit`), the readout hash and the judgement digest over reachable loops
  (`ReachableDigest`).

No VisualCore change: the copy check finds nothing a second game would copy (research S1). So there is no API-baseline
change and no reference regression. Host tests run on macOS; simulator package tests prove the pins on both runtimes
once the owner's Developer Tools step is done. `PhaseGarden` joins CI round-three host group c (research S8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`,
    `ReachableDigest.sha256(from:limit:line:successors:)`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:violated:
    onSolution:)` and `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint
    form; the solver is R03-G21-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G21-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PhaseGardenCoreTests`.
    They need the owner's Developer Tools step of 2026-12-22 (docs/release/owner-devtools-blocked-2026-12-22.md);
    until then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one run takes at most 120 ticks of 4 growth steps, 4 blooms and 12 pushes; the digest visits
  at most 4,096 loops (exactly 4,096 for the fixture), each judged by one run. Measured on the host, not asserted;
  each test class under 30 s.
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
| IV Host-testable, test-first | Independent run and cascade tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every phase, bloom and gust is described by number and symbol. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; every run bounded by 120 ticks. | PASS |
| X Licensing and provenance | Original rules from the archived design and its pitch. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G21. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (existing): RingTurns, StableHash, ReachableDigest
VisualCoreSimulation (existing): CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch

PhaseGardenCore
  PhaseGardenLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint, flowerCount, freeSlots, startGusts
      ── validate → PhaseGardenError
  GustLoop (one value per slot: 0 calm, k a gust on flower k − 1), GardenEdit (slot, value)
  PhaseGardenRun
      ticks(level, gusts)              t → t + 1: every phase + 1, gusted flower + 1 (slot RingTurns.wrapped(t, L));
                                       blooms in index order; cascade in bloom order, links in stored order;
                                       bloomed flowers → 0; lone counts + 1 when not every flower bloomed
      readout / judge / physicalJudge  synced(T) | wilted(t, i) | unsynced | impossible
      firstViolation(level, prefix:)   1 wilted on the fixed part; 0 decided unsynced (sync too late, or none can
                                       come in time)
      domainSizes(level), gusts(level, values:)
      moves(level, gusts) / applied(level, gusts, edit)
      readoutHash(level, gusts), judgementDigest(level)      ReachableDigest, nil above 4,096 loops
      slotID / slot(id:), flowerID / flower(id:)             s<k>, f<k> and calm; canonical only
      describe(level, gusts, flower:/tick:)
  PhaseGardenPlay (gusts, edits, SnapshotHistory) ── apply(action) → Result<Outcome, ActionRejected>
  PhaseGardenPuzzle: PuzzleRules (State = GustLoop, Move = GardenEdit)
```

Package dependency graph: `PhaseGardenCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G21-10; no XcodeGen change here (the products join `project.yml` at R03-G21-10). Context lifecycle:
none (no GL). CPU renderer isolation: later renderers read `readout(...)` (the per-tick phases become the petal states
and timeline buffers, the bloom lists the mandala pulses, the lone counts the wilting) and `judge(...)`; nothing reads
pixels or frame times. The Swift/GLSL boundary is first drawn in R03-G21-04 (snapshots) and R03-G21-05 (the program);
this feature has no GLSL. Device automation: none here; the device rows come at R03-G21-10 and run only after
ImplementationLock-100.

## Project Structure

```text
Packages/ExperiencesRound03/Package.swift                                               modify (lead)
.github/workflows/ci.yml                                                                modify (lead)
Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenLevel.swift                     new (agent A)
Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenRun.swift                       new (agent A)
Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenPlay.swift                      new (agent B)
Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenPuzzle.swift                    new (agent B)
Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenTestFixtures.swift         new (agent A)
Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenLevelTests.swift           new (agent A)
Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenRunTests.swift             new (agent C)
Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenPlayTests.swift            new (agent B)
Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenPuzzleTests.swift          new (agent D)
Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenCounterexampleTests.swift  new (agent D)
README.md, docs/automatedtesting.md                                                     modify (lead)
```

Interfaces: [contracts/phase-garden-core.md](contracts/phase-garden-core.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, flowers, periods, phases, stamina, links, loop, gusts, locked, hold, horizon,
  budget, startSolved (data-model.md). The first bad value throws `PhaseGardenError` with an `r3-g21.*` reason code;
  decoding adds `encoding` for unreadable or non-canonical bytes.
- **Arithmetic:** a phase stays at most 11 + 2 + 3 · 3 = 22 within a tick before its reset (a flower has at most
  3 incoming links); ticks stay in 0 … 120;
  lone counts stay at most 120. No float exists.
- **Termination:** every run is 120 ticks at most; a cascade blooms each flower at most once per tick, so it takes at
  most 12 pushes (each link fires at most once, its source blooming at most once); the digest and every search are bounded by 4,096 loops or the given budget.
- **Constraint soundness:** the run up to the first tick t* whose transition uses an undecided slot is identical in
  every completion; a wilt there persists, a sync there too late persists, and with no sync by t* any sync comes at
  T ≥ t* + 1 (research S4; checked by the model on every prefix of nine levels, repeated by brute force in the tests).
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `documented-api` | `check_documented_api.py --sources` the game directory |
| `api` | `python3 scripts/check_public_api.py` (unchanged baseline) |
| `ci-mirror` | The round-three group c filter with `PhaseGarden` added, run with `swift test` (research S8) |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |
| `catalog` | `python3 scripts/build_catalog.py --check`, last |

Certification: research S5. `PhaseGardenError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g21-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all; data-model.md). The runs, judgements and
counts are predicted by the independent Python model (research S7); the fingerprints, readout hashes and judgement
digests are predicted before the first build from the contract's canonical bytes, pinned after two agreeing host runs
and cross-checked by an independent evaluation in the tests (plain loops over phases and links with a literal
fixed-point bloom closure, written separately from the kernel; every loop of each counterexample enumerated). Device
automation: none.

## Rollback

Revert the commits. The game target is additive; nothing else calls it.

## Parallel work and ownership

- **Agent A:** Level, Run, the shared test fixtures and the level tests, coded against the contract.
- **Agent B:** Play, Puzzle and the play tests, coded against the contract.
- **Agent C:** the run tests (the independent evaluation, readouts and judgements).
- **Agent D:** the puzzle, counterexample, fixture and digest tests.
- **The lead:** Package.swift, ci.yml, README, documents, installation, runs, ticks and commits. Agents draft in the
  scratchpad and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 4 flowers, 12 links and 8 slots; a readout holds 121 ticks of 3 × 4 integers
(under 20 KB); a judgement digest holds at most 4,096 loops of 8 values (under 1 MB).

## Pre-mortem: temporal-puzzle visual complexity

*Failure imagined:* the later renderer draws four flowers' petals growing smoothly with wall-clock easing, overlays
ghost petals of every past tick and flashes a mandala on each bloom. A cascade bloom looks like two blooms a frame
apart, so players think pollen acts a tick late; a gust's extra step is lost in the easing; a lone bloom and a shared
one look alike, so a wilt seems random; the sync is shown a little before or after the CPU's tick, or the hold's
countdown is drawn from frame time. *Causes guarded against here:* the truth is an exact phase per flower per integer
tick, the bloom list of each tick in cascade order, the lone counts, the sync tick, the wilt tick and flower; every
flower and tick has a description with numbers. *Residual risk:* the renderer (R03-G21-04/05) must show phases as
discrete steps with numbers, draw a cascade as one tick with an order mark, mark lone blooms against stamina, cap the
number and opacity of ghost petals, and show the hold countdown and the sync from the CPU judgement only; that is
checked there with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package, no VisualCore change, no constitution deviation.
