# Implementation Plan: R03-G22-01 — Moire Observatory: domain rules and normalized action contract

**Branch**: `r03-g22-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds Moire Observatory's pure rule kernel `MoireObservatoryCore`, the twenty-second round-three core
target in `Packages/ExperiencesRound03`, modelled on `PhaseGardenCore` (spec FR-R03G2201-001 … 012):

- a versioned integer level (sky size, per layer a period, rotation and offset, locked layers, targets, forbidden
  points, stray allowance, budget, impossible flag) with canonical encoding (`CanonicalJSON`) and fingerprint;
- the setting (the puzzle state: every layer's rotation and offset), the fixed ring of 8 primitive normals, the lit
  points of a layer ((a·x + b·y + o) wrapped by `RingTurns.wrapped(_, count: p)` equals 0), the stars, the strays,
  the readout, the judgement (`solved`, `missing`, `forbidden`, `strays`, `impossible`) and its prefix-sound
  constraint form over the unlocked layers' dials;
- the dial edits (the moves), normalized actions with typed rejections and cues, play with undo, redo and an undoable
  restart;
- a `PuzzleRules` conformance (Move = `MoireDialEdit`), the readout hash and the judgement digest over reachable
  settings (`ReachableDigest`).

No VisualCore change: the copy check finds nothing a second game would copy (research S1). So there is no API-baseline
change and no reference regression. Host tests run on macOS; simulator package tests prove the pins on both runtimes
once the owner's Developer Tools step is done. `MoireObservatory` joins CI round-three host group c (research S8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`,
    `ReachableDigest.sha256(from:limit:line:successors:)`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:violated:
    onSolution:)` and `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint
    form; the solver is R03-G22-03), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G22-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    MoireObservatoryCoreTests`. They need the owner's Developer Tools step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md); until then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** a readout tests at most 144 points against 4 layers; the digest visits at most 4,096
  settings (768 for the fixture), each judged by one readout. Measured on the host, not asserted; each test class
  under 30 s.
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
| IV Host-testable, test-first | Independent lit-point and judgement tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every layer, star and target is described by number and symbol. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; every readout bounded by 144 points. | PASS |
| X Licensing and provenance | Original rules from the archived design and its pitch. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G22. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (existing): RingTurns, StableHash, ReachableDigest
VisualCoreSimulation (existing): CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch

MoireObservatoryCore
  MoireObservatoryLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint, layerCount, freeLayers,
      startSetting ── validate → MoireObservatoryError
  MoireSetting (rotation and offset per layer), MoireDialEdit (layer, dial, value), MoirePoint (x, y)
  MoireObservatorySky
      normals                          (1,0) (2,1) (1,1) (1,2) (0,1) (−1,2) (−1,1) (−2,1)
      lights(level, setting, layer:, point:)   RingTurns.wrapped(a·x + b·y + o, count: p) == 0
      lit / stars / strays             row-major over the sky
      readout / judge / physicalJudge  solved(k) | missing(p) | forbidden(p) | strays(k) | impossible
      firstViolation(level, prefix:)   0 a decided layer misses a target; on a full prefix the judgement (0 / 1 / 2)
      domainSizes(level), setting(level, values:)
      moves(level, setting) / applied(level, setting, edit)
      readoutHash(level, setting), judgementDigest(level)    ReachableDigest, nil above 4,096 settings
      layerID / layer(id:)                                    l<k>; canonical only
      describe(level, setting, layer:/point:)
  MoireObservatoryPlay (setting, edits, SnapshotHistory) ── apply(action) → Result<Outcome, ActionRejected>
  MoireObservatoryPuzzle: PuzzleRules (State = MoireSetting, Move = MoireDialEdit)
```

Package dependency graph: `MoireObservatoryCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app
links nothing until R03-G22-10; no XcodeGen change here (the products join `project.yml` at R03-G22-10). Context
lifecycle: none (no GL). CPU renderer isolation: later renderers read `readout(...)` (each layer's lit points become
its grid volume and fringe lines, the stars the revealed constellation, the strays the false stars) and
`judge(...)`; nothing reads pixels or frame times. The Swift/GLSL boundary is first drawn in R03-G22-04 (snapshots)
and R03-G22-05 (the program); this feature has no GLSL. Device automation: none here; the device rows come at
R03-G22-10 and run only after ImplementationLock-100.

## Project Structure

```text
Packages/ExperiencesRound03/Package.swift                                                         modify (lead)
.github/workflows/ci.yml                                                                          modify (lead)
Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryLevel.swift                     new (agent A)
Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySky.swift                       new (agent A)
Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPlay.swift                      new (agent B)
Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPuzzle.swift                    new (agent B)
Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryTestFixtures.swift         new (agent A)
Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryLevelTests.swift           new (agent A)
Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySkyTests.swift             new (agent C)
Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryPlayTests.swift            new (agent B)
Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryPuzzleTests.swift          new (agent D)
Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryCounterexampleTests.swift  new (agent D)
README.md, docs/automatedtesting.md                                                               modify (lead)
```

Interfaces: [contracts/moire-observatory-core.md](contracts/moire-observatory-core.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, sky, layers, periods, rotations, offsets, locked, targets, forbidden, allowance,
  budget, startSolved (data-model.md). The first bad value throws `MoireObservatoryError` with an `r3-g22.*` reason
  code; decoding adds `encoding` for unreadable or non-canonical bytes.
- **Arithmetic:** |a·x + b·y + o| ≤ 2 · 11 + 2 · 11 + 5 = 49; the residue is taken by `RingTurns.wrapped`, which is
  non-negative for negative sums (normals with a = −1 or −2). No float exists.
- **Termination:** a readout visits at most 144 points and 4 layers; the digest and every search are bounded by 4,096
  settings or the given budget.
- **Constraint soundness:** a decided layer's lit points never change in a completion, so a target it misses is never
  a star (research S4; checked by the model on every prefix of nine levels, repeated by brute force in the tests).
- **Rejected actions** return before any mutation. Malformed settings (wrong lengths, values out of range) never trap
  in the read-only functions (contract §Malformed settings).

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `documented-api` | `check_documented_api.py --sources` the game directory |
| `api` | `python3 scripts/check_public_api.py` (unchanged baseline) |
| `ci-mirror` | The round-three group c filter with `MoireObservatory` added, run with `swift test` (research S8) |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |
| `catalog` | `python3 scripts/build_catalog.py --check`, last |

Certification: research S5. `MoireObservatoryError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g22-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all; data-model.md). The stars, judgements and
counts are predicted by the independent Python model (research S7); the fingerprints, readout hashes and judgement
digests are predicted before the first build from the contract's canonical bytes, pinned after two agreeing host runs
and cross-checked by an independent evaluation in the tests (plain loops over the sky with a literal normal table and
a hand-written non-negative modulo, written separately from the kernel; every setting of each counterexample
enumerated). Device automation: none.

## Rollback

Revert the commits. The game target is additive; nothing else calls it.

## Parallel work and ownership

- **Agent A:** Level, Sky, the shared test fixtures and the level tests, coded against the contract.
- **Agent B:** Play, Puzzle and the play tests, coded against the contract.
- **Agent C:** the sky tests (the independent evaluation, readouts and judgements).
- **Agent D:** the puzzle, counterexample, fixture and digest tests.
- **The lead:** Package.swift, ci.yml, README, documents, installation, runs, ticks and commits. Agents draft in the
  scratchpad and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 4 layers, 8 targets and 8 forbidden points; a readout holds at most 4 × 144 lit
points and 144 stars (under 20 KB); a judgement digest holds at most 4,096 settings of 8 values (under 1 MB).

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the later renderer draws each grating as smooth sinusoidal fringes rotated by real angles,
blended additively with wall-clock shimmer. The visible moiré shows bright bands between the integer nodes, so
players see "stars" the CPU does not count; a rotation of 2:1 looks almost like 1:1 on a small screen; aliases at the
sky's edge are drawn half off-screen and read as stars; a forbidden star is hidden under the target glow. *Causes
guarded against here:* the truth is an exact list of lit points per layer, the stars, the strays and the first
failure, all on integer sky points; every layer and point has a description with numbers. *Residual risk:* the
renderer (R03-G22-04/05) must place fringe lines exactly through the lit integer points, mark stars only at CPU
stars, label each layer's period, normal and offset as numbers, draw strays and forbidden points with distinct
non-colour symbols, clip the sky at its edge and cap shimmer amplitude and opacity; that is checked there with CPU
state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package, no VisualCore change, no constitution deviation.
