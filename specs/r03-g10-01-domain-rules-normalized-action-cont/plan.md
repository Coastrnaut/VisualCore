# Implementation Plan: R03-G10-01 — Standing Wave Garden: domain rules and normalized action contract

**Branch**: `r03-g10-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-22 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds one shared, game-free piece to `VisualCoreMath` and Standing Wave Garden's pure rule kernel (owner
ruling 2026-12-03; spec FR-R03G1001-004, 006, 012).

1. **Shared piece in `VisualCoreMath`:** `IntervalModes`, integer samples of a standing mode on an interval of any
   length (research G1, G2):
   - `sineTable(halfTurnSteps:scale:)`, the 2 · h entries round-half-even(scale · sin(π · k / h)), read from
     `CyclicProfile.cosineTable(steps: 2h, scale:)` a quarter turn later (entry (k − h/2) mod 2h), never from the
     platform's sin;
   - `phaseIndex(mode:position:length:halfTurnSteps:)`, h · m · x / L rounded half away from zero through
     `GridPoint.roundedQuotient`;
   - `sample(_ table:mode:position:length:)`, the table entry at that phase index (mod the table's size).
   It has `///` docs, an API-baseline update, a README row and its own `IntervalModesTests` (the 48-entry table for
   h = 24 and scale 16 equal to the spec's pinned list, the symmetries S[k + h] = −S[k] and S[h − k] = S[k], phase
   indices against plain `Double` arithmetic over every (m, x, L) with m ≤ 6 and L ≤ 96, nodes at x = 0 and x = L).
   No committed round-three core samples a mode over an interval whose length changes (research G1), so there is
   nothing to adopt now; the helper exists because the next wave games (Sinewave Sculptor, R03-G11) need the same
   sampling on strings of variable length.
2. **Standing Wave Garden's pure kernel `StandingWaveGardenCore`** in `Packages/ExperiencesRound03`, modelled on
   `PolarWaveglassCore`:
   - a versioned integer level (width, walls, beds, seeds, thorns, budget, impossible flag) with canonical encoding
     (`CanonicalJSON`) and fingerprint;
   - the beds, seed heights and thorn sweeps through `IntervalModes` and `CyclicProfile.meets`, the judgement with one
     reported reason and a sound prefix form over partly known settings in garden order;
   - normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance, the readout hash and the judgement digest over reachable boards (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes. The CI job "ExperiencesRound03 host tests" runs in groups by name filter (ci.yml lines 297–299);
`StandingWaveGarden` joins the group `PhasePrism|PolarWaveglass` (research G6).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `CyclicProfile.cosineTable(steps:scale:)` and `meets(_:_:)`, `GridPoint.roundedQuotient(_:_:)`,
    `RingTurns.distance(from:to:count:)` and `stepped(_:direction:count:)`, `StableHash.sha256Hex`,
    `ReachableDigest.sha256(from:limit:line:successors:)`, and the new `IntervalModes`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:…)`,
    `RefutationChecker.verify(_:…)` (the tests use them to prove the prefix form; the solver is R03-G10-02),
    `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G10-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests` and
    `swift test --package-path Packages/VisualCore --filter IntervalModesTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    StandingWaveGardenCoreTests`, and `Packages/VisualCore` (scheme `VisualCore-Package`,
    `VisualCoreMathTests/IntervalModesTests`).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement evaluates at most 12 table look-ups, 12 window tests and 12 sweeps; the digest
  visits at most 4,096 boards. Measured on the host, not asserted; each test class under 30 s.
- **Constraints:** integers only in the truth (`Double` sines live only in the tests' independent evaluation); the
  game target uses Foundation only for `Data`; `IntervalModes` imports nothing beyond its module; no rendering
  dependency.
- **Scale/Scope:** 1 shared source and 1 shared test file; 4 game source files and 5 game test files; Package.swift,
  ci.yml filter, API baseline, README and contract rows.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `IntervalModes` names no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | The table and phase laws and the independent judgement tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every wall, bed, seed, socket and thorn is text-describable. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the judge sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design; string modes are textbook. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G10. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  IntervalModes                                                     new
      ── sineTable(halfTurnSteps: Int, scale: Int) → [Int]?         from CyclicProfile.cosineTable, quarter-turn shift
      ── phaseIndex(mode: Int, position: Int, length: Int, halfTurnSteps: Int) → Int
                                                                    GridPoint.roundedQuotient(h · m · x, L)
      ── sample(_ table: [Int], mode: Int, position: Int, length: Int) → Int
  CyclicProfile (meets), GridPoint, RingTurns, StableHash, ReachableDigest  (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

StandingWaveGardenCore
  StandingWaveGardenLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint ── validate → StandingWaveGardenError
  GardenSetting (every wall's position, every bed's mode)
  StandingWaveGardenField
      table                                                 IntervalModes.sineTable(halfTurnSteps: 24, scale: 16)
      beds(level, setting) → [GardenBed]                    boundaries, length, mode, amplitude
      readout(level, setting) → GardenReadout               beds, seed places and heights (on a wall → 0; in bed b
                                                            → A · sample(m, X − a, L)), thorn sweeps
      judge(level, setting) → GardenJudgement               solved | seedOutsideSocket(seed, height)
                                                            | thornSnagged(thorn, low, high) | impossible
      firstViolation(level, prefix:) → Int? (constraint)   prefix in garden order: a seed left of the last decided
                                                            wall has a decided bed and mode, so an exact height;
                                                            refuted when outside its socket or brushing a thorn;
                                                            exact when nothing is unknown
      variables(level) → [GardenDial]                        the adjustable dials in garden order
      domain(level, dial) → [Int]                           allowed modes or allowed wall positions
      readoutHash(level, setting), judgementDigest(level)   ReachableDigest, nil above 4,096 boards
      describe(level, setting, bed:/seed:/thorn:)
  StandingWaveGardenPlay (state, SnapshotHistory) ── apply(StandingWaveGardenAction) → Result<State, ActionRejected>
  StandingWaveGardenPuzzle: PuzzleRules (State = GardenSetting, Move = GardenMove(variable, direction))
```

Package dependency graph: `StandingWaveGardenCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app
links nothing until R03-G10-10; no XcodeGen change here (the three products join `project.yml` at R03-G10-10). Context
lifecycle: none (no GL). CPU renderer isolation: later renderers read `readout(...)` and `judge(...)`; nothing reads
pixels or frame times. The Swift/GLSL boundary is first drawn in R03-G10-04 (snapshots) and R03-G10-05 (the program
`StandingWaveGardenScene`); this feature has no GLSL. Device automation: none here; the device rows come at R03-G10-10
and run only after ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/IntervalModes.swift                                   new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/IntervalModesTests.swift                           new (agent A)
docs/api/visualcore-public-api.txt                                                               update (lead, --update)
Packages/VisualCore/README.md                                                                    modify (lead)
Packages/ExperiencesRound03/Package.swift                                                        modify (lead)
.github/workflows/ci.yml                                                                         modify (lead)
Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenLevel.swift                new (agent B)
Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenField.swift                new (agent B)
Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenPlay.swift                 new (agent C)
Packages/ExperiencesRound03/StandingWaveGarden/Core/StandingWaveGardenPuzzle.swift               new (agent C)
Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenLevelTests.swift      new (agent B)
Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenFieldTests.swift      new (agent B)
Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenPlayTests.swift       new (agent C)
Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenPuzzleTests.swift     new (agent C)
Packages/ExperiencesRound03/StandingWaveGarden/CoreTests/StandingWaveGardenCounterexampleTests.swift  new (agent D)
README.md, docs/automatedtesting.md                                                              modify (lead)
```

Interfaces: [contracts/standing-wave-garden-core.md](contracts/standing-wave-garden-core.md).
Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** schema, id, width, wall count, each wall in order (allowed list sorted, distinct, containing
  the start, within 2 … width − 2, at least 2 cells after the previous wall's last allowed position), bed count
  (walls + 1), each bed in order (mode, allowed modes, amplitude), seed count, seed order and positions, each window,
  thorn count, each thorn (seed index, band, distinct), budget, settings (≤ 1,000,000), the impossible flag only with
  at least one adjustable dial. The first bad value throws `StandingWaveGardenError` with an `r3-g10.*` reason code.
- **Arithmetic:** the phase numerator 24 · m · x ≤ 24 · 6 · 94 = 13,536; a height is A · S with |S| ≤ 16 and A ≤ 4,
  so at most 64 in magnitude; no overflow. The only modulo is the table index (q mod 48), written once in
  `IntervalModes.sample` and kept non-negative (q ≥ 0 since m, x, L > 0); mode distances go through `RingTurns`.
- **Exactness:** windows and thorn bands are inclusive integer ranges; no tolerance anywhere. A seed on a wall is 0
  by definition, not by tolerance.
- **Prefix soundness:** in garden order, once walls 0 … i and beds 0 … i are decided, every seed left of wall i has
  its final bed and mode, so its exact height; seeds right of wall i are not judged. Refuting only on exact heights is
  sound. The test compares the prefix form with brute force over every completion of every partial assignment of
  three fixed levels.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter IntervalModesTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime |
| `math-27`, `math-26` | The VisualCore package simulator run of `IntervalModesTests` |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory and `Packages/VisualCore/Sources` |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | `swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism|PolarWaveglass|StandingWaveGarden'` |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal` (one solving setting); the fixture's 4-move witness has 24 orderings.
`StandingWaveGardenError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g10-fx-small` and the three
counterexamples). The heights, judgements and solution counts are predicted by an independent Python model before the
first build (research G5); the fingerprints, readout hash and judgement digest are pinned after two agreeing host runs
and cross-checked by an independent evaluation in the tests (`Double` sines rounded to the pinned table, plain loops
for beds and sweeps, every setting of each counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target and `IntervalModes` are additive; nothing else calls them.

## Parallel work and ownership

- **Agent A:** `IntervalModes.swift` and its tests.
- **Agent B:** Level, Field and their tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 4 walls, 5 beds, 12 seeds and 12 thorns; a readout holds 5 beds and 12 heights
and sweeps; the table holds 48 integers; the digest holds at most 4,096 boards (under 1 MB).

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the later renderer draws each bed as a smooth rippling membrane (dense samples of the real sine,
animated by cos(ωt)), with crest glow, interference heightfields and bloom. The smooth surface peaks between cells, so
a seed one cell from the crest looks lifted; a seed on a wall appears carried by the tall crest beside it; the glow
makes a height of 56 look the same as a socket at 50 … 54; and a seed's rise animation slides past a thorn the truth
says it brushed. Players see a garden that "should" win and are told it failed. *Causes guarded against here:* the
truth is the integer heights at the seeds' cells, a seed on a wall is 0, the judgement names the seed and height or
the thorn's swept interval exactly, and every value is text-describable. *Residual risk:* the renderer (R03-G10-04/05)
must place seeds at their CPU heights (not on the drawn surface), draw in-socket, outside-socket and on-wall states as
distinct, colour-independent shapes, run the animated ripple through the CPU sample heights at the seeds, and draw the
rise along the swept interval; that is checked there with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package and one shared file, no constitution deviation.
