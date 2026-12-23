# Implementation Plan: R03-G19-01 — Pendulum Timeglass: domain rules and normalized action contract

**Branch**: `r03-g19-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two shared, game-free pieces to `VisualCoreMath` and Pendulum Timeglass's pure rule kernel (owner
ruling 2026-12-03; spec FR-R03G1901-001 … 012).

1. **Shared pieces in `VisualCoreMath`** (research S1): `ShuttleStep`, an integer body shuttling one step at a time
   between −A and +A (the exact triangle wave of decision 1), and `BodyContact.first(previous:current:)`, the first
   shared position or swap among bodies on integer positions (decision 3). Each has `///` docs, API-baseline lines,
   a README row and its own tests, in its own file. The next game, Time-Lock Labyrinth (R03-G20), steps bodies on the
   same fixed-step timeline and fails on the same contacts.
2. **Pendulum Timeglass's pure kernel `PendulumTimeglassCore`** in `Packages/ExperiencesRound03`, modelled on
   `WavefrontWeaverCore`:
   - a versioned integer level (line width, pendulums by pivot, amplitude, start offset, direction and mark, loop,
     start holds, locked pendulums, horizon, window, budget, impossible flag) with canonical encoding
     (`CanonicalJSON`) and fingerprint;
   - the schedule (holds per loop slot), the run (`ShuttleStep` per unheld step, slot by `RingTurns.wrapped`), the
     readout per tick with contacts (`BodyContact`), the judgement (`synced`, `contact`, `unsynced`, `impossible`) and
     its prefix-sound constraint form over the hold bits;
   - the toggle moves, normalized actions with typed rejections and cues, play with undo, redo and an undoable
     restart;
   - a `PuzzleRules` conformance (Move = `TimeglassToggle`), the readout hash and the judgement digest over reachable
     schedules (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes once the owner's Developer Tools step is done. `PendulumTimeglass` joins CI round-three host group c
(research S8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`,
    `ReachableDigest.sha256(from:limit:line:successors:)`, and the new `ShuttleStep` and `BodyContact`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:violated:
    onSolution:)` and `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint
    form; the solver is R03-G19-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G19-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests` and
    `swift test --package-path Packages/VisualCore --filter 'ShuttleStepTests|BodyContactTests'`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    PendulumTimeglassCoreTests`, and `Packages/VisualCore` (scheme `VisualCore-Package`,
    `VisualCoreMathTests/ShuttleStepTests` and `VisualCoreMathTests/BodyContactTests`). They need the owner's
    Developer Tools step of 2026-12-22 (docs/release/owner-devtools-blocked-2026-12-22.md); until then they are held,
    not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one run takes at most 480 shuttle steps and 726 pair tests; the digest visits at most 4,096
  schedules (exactly 4,096 for the fixture), each judged by one run. Measured on the host, not asserted; each test
  class under 30 s.
- **Constraints:** integers only; the game target uses Foundation only for `Data`; the shared files import nothing
  beyond their module; no rendering dependency.
- **Scale/Scope:** 2 new shared source files, 2 shared test files; 4 game source files and 5 game test files (plus a
  shared test-fixture file); Package.swift, ci.yml filter, API baseline, READMEs.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `ShuttleStep` and `BodyContact` name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Shared-piece and independent run tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; bobs, marks, holds and contacts are described by number and symbol. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; every run bounded by 4 × 120 steps. | PASS |
| X Licensing and provenance | Original rules from the archived design and its pitch. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G19. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  ShuttleStep (amplitude, offset, direction) ── init? (inward at ends), stepped()            new (ShuttleStep.swift)
  BodyContact (first, second, swapped) ── first(previous:current:)                          new (BodyContact.swift)
  RingTurns, StableHash, ReachableDigest (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

PendulumTimeglassCore
  PendulumTimeglassLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint, startShuttle, startSchedule
      ── validate → PendulumTimeglassError
  TimeglassSchedule (holds per slot), TimeglassToggle (pendulum, slot)
  PendulumTimeglassRun
      positions(level, schedule)       t → t + 1: stepped() unless held in slot RingTurns.wrapped(t, loop)
      readout / judge / physicalJudge  per tick BodyContact.first(prev, cur), then marks in the window
                                       synced(t) | contact(t, i, j) | unsynced | impossible
      firstViolation(level, prefix:)   0 decided pendulum never on its mark; 1 no aligned window tick before a contact
      domainSizes(level), schedule(level, values:)
      moves(level, schedule) / applied(level, schedule, toggle)
      readoutHash(level, schedule), judgementDigest(level)   ReachableDigest, nil above 4,096 schedules
      pendulumID(level, pendulum:) / pendulum(level, id:)    p<k>, canonical only
      describe(level, schedule, pendulum:/tick:)
  PendulumTimeglassPlay (schedule, edits, SnapshotHistory) ── apply(action) → Result<Outcome, ActionRejected>
  PendulumTimeglassPuzzle: PuzzleRules (State = TimeglassSchedule, Move = TimeglassToggle)
```

Package dependency graph: `PendulumTimeglassCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app
links nothing until R03-G19-10; no XcodeGen change here (the products join `project.yml` at R03-G19-10). Context
lifecycle: none (no GL). CPU renderer isolation: later renderers read `readout(...)` (the per-tick positions become
the ghost trails and stacked motion echoes, the held flags the frozen machinery, the contact the warning) and
`judge(...)`; nothing reads pixels or frame times. The Swift/GLSL boundary is first drawn in R03-G19-04 (snapshots)
and R03-G19-05 (the program); this feature has no GLSL. Device automation: none here; the device rows come at
R03-G19-10 and run only after ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/ShuttleStep.swift                                    new (agent A)
Packages/VisualCore/Sources/VisualCoreMath/BodyContact.swift                                    new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/ShuttleStepTests.swift                            new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/BodyContactTests.swift                            new (agent A)
docs/api/visualcore-public-api.txt                                                              update (lead)
Packages/VisualCore/README.md                                                                   modify (lead)
Packages/ExperiencesRound03/Package.swift                                                       modify (lead)
.github/workflows/ci.yml                                                                        modify (lead)
Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassLevel.swift                 new (agent B)
Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassRun.swift                   new (agent B)
Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassPlay.swift                  new (agent C)
Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassPuzzle.swift                new (agent C)
Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassTestFixtures.swift     new (agent B)
Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassLevelTests.swift       new (agent B)
Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassRunTests.swift         new (agent B)
Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassPlayTests.swift        new (agent C)
Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassPuzzleTests.swift      new (agent C)
Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassCounterexampleTests.swift new (agent D)
README.md, docs/automatedtesting.md                                                             modify (lead)
```

Interfaces: [contracts/pendulum-timeglass-core.md](contracts/pendulum-timeglass-core.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, width, pendulums, amplitudes, tracks, offsets, directions, marks, loop, holds,
  locked, horizon, window, budget, startContact, startSolved (data-model.md). The first bad value throws
  `PendulumTimeglassError` with an `r3-g19.*` reason code; decoding adds `encoding` for unreadable or non-canonical
  bytes.
- **Arithmetic:** offsets stay in −4 … 4, positions in 0 … 23, ticks in 0 … 120; `ShuttleStep.init?` refuses any
  shuttle whose next step could leave its track, so `stepped()` is total and cannot overflow. No float exists.
- **Termination:** every run is 120 steps at most; the digest and every search are bounded by 4,096 schedules or the
  given budget.
- **Constraint soundness:** a pendulum's run depends only on its own holds; a decided set's positions never change
  when later variables are fixed, so a refuted prefix has no synced completion (research S4; checked by the model on
  every prefix of the fixture and the counterexamples, repeated by brute force in the tests).
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter 'ShuttleStepTests|BodyContactTests'` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `math-27`, `math-26` | The VisualCore package simulator run of the two shared test classes (held likewise) |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory (and the shared files) |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | The round-three group c filter with `PendulumTimeglass` added, run with `swift test` (research S8) |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |

Certification: research S5. `PendulumTimeglassError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g19-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all; data-model.md). The runs, judgements and
counts are predicted by the independent Python model (research S7); the fingerprints, readout hashes and judgement
digests are predicted before the first build from the contract's canonical bytes, pinned after two agreeing host
runs and cross-checked by an independent evaluation in the tests (plain loops over offsets with literal end
reversal and pairwise position comparison, written separately from the kernel and the shared types; every schedule
of each counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target and the two shared types are additive; nothing else calls them.

## Parallel work and ownership

- **Agent A:** `ShuttleStep.swift`, `BodyContact.swift` and their tests.
- **Agent B:** Level, Run, the shared test fixtures and the level and run tests, coded against the contract.
- **Agent C:** Play, Puzzle and their tests, coded against the contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against the contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits.
  Agents draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 5 × 4 integers plus 8 hold lists; a readout holds 121 ticks of at most 4
positions and 4 flags (under 20 KB); a judgement digest holds at most 4,096 schedules of at most 8 short lists
(under 1 MB).

## Pre-mortem: temporal-puzzle visual complexity

*Failure imagined:* the later renderer draws every pendulum's ghost trail and stacked motion echoes for the whole
120-tick run, blends them, and animates the swing with smooth wall-clock easing. Echoes of three bobs pile up into a
smear in which players cannot tell which echo belongs to which tick; a swap contact between two ticks happens
mid-frame where the eased bobs visibly pass each other without a warning; the frozen bob of a hold looks like a slow
swing; the synchronized tick is shown at a slightly different moment than the CPU judged it. *Causes guarded against
here:* the truth is an exact position per pendulum per integer tick, an explicit held flag per step, the first
contact with its tick, pair and kind (shared or swap), and the synchronization tick; every bob, mark, hold and
contact has a description with numbers. *Residual risk:* the renderer (R03-G19-04/05) must place echoes only at CPU
tick positions with tick numbers, mark held steps distinctly, show a swap contact at its CPU tick, cap echo count and
opacity, and show the synchronized tick from the CPU judgement only; that is checked there with CPU state masks and
screenshots.

## Complexity Tracking

None: a new target in an existing package and two small shared types, no constitution deviation.
