# Implementation Plan: R03-G09-01 — Polar Waveglass: domain rules and normalized action contract

**Branch**: `r03-g09-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-11 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds one shared, game-free piece to `VisualCoreMath` and Polar Waveglass's pure rule kernel (owner
ruling 2026-12-03; spec FR-R03G0901-004, 006, 012).

1. **Shared piece in `VisualCoreMath`:** `CyclicProfile`, integer geometry of a closed sampled profile:
   - `cosineTable(steps:scale:)`, the round-half-even values of scale · cos(2π · m / steps) for m = 0 … steps − 1,
     computed from `HarmonicKernel.sinCos(phase:)` at phase round(m · 65,536 / steps), never from the platform's cos;
   - `crests(_:)`, the indices i whose value is strictly greater than both cyclic neighbours (decision 4);
   - `sweep(_:segment:)`, the closed range min … max of values[s] and values[(s + 1) mod n] (decision 6);
   - `meets(_:_:)`, whether two closed integer ranges share a value (inclusive bounds).
   It has `///` docs, an API-baseline update, a README row and its own `CyclicProfileTests` (the 24-entry table for
   steps 24 and scale 16 equal to the spec's pinned list, symmetry C[m] = C[24 − m] and C[m + 12] = −C[m], crests and
   sweeps against plain loops over every profile of a fixed seeded set, plateau and wrap cases). No committed game
   finds crests on a cyclic profile today, so there is nothing to adopt (research W2).
2. **Polar Waveglass's pure kernel `PolarWaveglassCore`** in `Packages/ExperiencesRound03`, modelled on
   `PhasePrismCore`:
   - a versioned integer level (base, lenses, gates, shards, budget, impossible flag) with canonical encoding
     (`CanonicalJSON`) and fingerprint;
   - the rim radii, crests and swept intervals through `CyclicProfile`, the judgement with one reported reason and a
     sound prefix form over partly known settings;
   - normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance, the readout hash and the judgement digest over reachable boards (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes. The CI job "ExperiencesRound03 host tests" runs in two halves by name filter (ci.yml lines 289 and
292); `PolarWaveglass` joins half b (`HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism`; research W6).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `HarmonicKernel.sinCos(phase:)`, `RingTurns.distance(from:to:count:)` and
    `plan(from:to:count:)`, `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)`, and the new
    `CyclicProfile`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:…)`,
    `RefutationChecker.verify(_:…)` (the tests use them to prove the prefix form; the solver is R03-G09-02),
    `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G09-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests` and
    `swift test --package-path Packages/VisualCore --filter CyclicProfileTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PolarWaveglassCoreTests`,
    and `Packages/VisualCore` (scheme `VisualCore-Package`, `VisualCoreMathTests/CyclicProfileTests`).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement evaluates at most 4 × 24 table terms, 24 crest tests and 24 sweeps; the digest
  visits at most 4,096 boards. Measured on the host, not asserted; each test class under 30 s.
- **Constraints:** integers only in the truth (`Double` cosines live only in the tests' independent evaluation); the
  game target uses Foundation only for `Data`; `CyclicProfile` imports nothing beyond its module; no rendering
  dependency.
- **Scale/Scope:** 1 shared source and 1 shared test file; 4 game source files and 5 game test files; Package.swift,
  ci.yml filter, API baseline, README and contract rows.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `CyclicProfile` names no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | The table, crest and sweep laws and the independent judgement tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every lens, gate, shard and crest is text-describable. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the judge sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design; cosine sums are textbook. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G09. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  CyclicProfile
      ── cosineTable(steps: Int, scale: Int) → [Int]          from HarmonicKernel.sinCos, round half even
      ── crests(_ values: [Int]) → [Int]                     strict cyclic local maxima, ascending
      ── sweep(_ values: [Int], segment: Int) → ClosedRange<Int>
      ── meets(_ a: ClosedRange<Int>, _ b: ClosedRange<Int>) → Bool
  HarmonicKernel, RingTurns, StableHash, ReachableDigest  (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

PolarWaveglassCore
  PolarWaveglassLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint ── validate → PolarWaveglassError
  PolarSetting (every lens's petals, amplitude, twist)
  PolarWaveglassRim
      table                                                 CyclicProfile.cosineTable(steps: 24, scale: 16), once
      radii(level, setting) → [Int]                         base + Σ a · table[(k · j − t) mod 24]
      readout(level, setting) → PolarReadout                radii, crests, one sweep per shard
      judge(level, setting) → PolarJudgement                solved | gateMissed(gate) | crestOutsideWindow(gate, r)
                                                            | strayCrest(spoke, r) | shardCrossed(shard, lo, hi)
                                                            | impossible
      firstViolation(level, prefix:) → Int? (constraint)   prefix: decided lenses exact, undecided lenses
                                                            ± 16 · largest allowed amplitude; a gate whose interval
                                                            misses its window refutes; exact when nothing is unknown
                                                            (constraints: gates, stray crest, shards)
      variables(level) → [PolarVariable]                    the adjustable dials in control order
      domain(level, variable:) → [Int]                      allowed petals, allowed amplitudes, or 0 … 23
      readoutHash(level, setting), judgementDigest(level)   ReachableDigest, nil above 4,096 boards
      describe(level, setting, lens:/gate:/shard:)
  PolarWaveglassPlay (state, SnapshotHistory) ── apply(PolarWaveglassAction) → Result<State, ActionRejected>
  PolarWaveglassPuzzle: PuzzleRules (State = PolarSetting, Move = PolarMove(variable, direction))
```

Package dependency graph: `PolarWaveglassCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G09-10; no XcodeGen change. Context lifecycle: none (no GL). CPU renderer isolation: later renderers
read `readout(...)` and `judge(...)`; nothing reads pixels or frame times. The Swift/GLSL boundary is first drawn in
R03-G09-04 (snapshots) and R03-G09-05 (the program `PolarWaveglassScene`); this feature has no GLSL.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile.swift                                new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileTests.swift                        new (agent A)
docs/api/visualcore-public-api.txt                                                            update (lead, --update)
Packages/VisualCore/README.md                                                                 modify (lead)
Packages/ExperiencesRound03/Package.swift                                                     modify (lead)
.github/workflows/ci.yml                                                                      modify (lead, one filter)
Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassLevel.swift                     new (agent B)
Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassRim.swift                       new (agent B)
Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPlay.swift                      new (agent C)
Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPuzzle.swift                    new (agent C)
Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassLevelTests.swift           new (agent B)
Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassRimTests.swift             new (agent B)
Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassPlayTests.swift            new (agent C)
Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassPuzzleTests.swift          new (agent C)
Packages/ExperiencesRound03/PolarWaveglass/CoreTests/PolarWaveglassCounterexampleTests.swift  new (agent D)
README.md, docs/automatedtesting.md                                                           modify (lead)
```

Interfaces: [contracts/polar-waveglass-core.md](contracts/polar-waveglass-core.md).
Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** schema, id, base, lens count, each lens in order (petals, allowed petals, amplitude, allowed
  amplitudes, twist), gate count, gate order and spokes, each window, shard count, each shard (sector, band,
  distinct), the radius floor (base − 16 · Σ largest allowed amplitude ≥ 1), budget, settings (≤ 1,000,000), the
  impossible flag only with at least one adjustable dial. The first bad value throws `PolarWaveglassError` with an
  `r3-g09.*` reason code.
- **Arithmetic:** every radius lies in 1 … 255 + 16 · 4 · 4 = 511; sums of at most 4 products of a table entry
  (|C| ≤ 16) and an amplitude (≤ 4); no overflow. The only modulo is the table index (k · j − t) mod 24, written once
  and kept non-negative; fewest-step readings go through `RingTurns`.
- **Exactness:** crests are strict comparisons; windows and shard bands are inclusive integer ranges; no tolerance
  anywhere. A flat top is not a crest, by definition, not by tolerance.
- **Prefix soundness:** an undecided lens contributes a value in −16 · Amax … 16 · Amax at every spoke, so the true
  radius at a gate lies in the interval used; refuting only when that whole interval misses the window is sound. The
  test compares the prefix form with brute force over every completion of every partial assignment of three fixed
  levels.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter CyclicProfileTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime |
| `math-27`, `math-26` | The VisualCore package simulator run of `CyclicProfileTests` |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | `swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism|PolarWaveglass'` |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal` (one solving setting); the fixture's 3-move witness has 6 orderings.
`PolarWaveglassError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g09-fx-small` and the three
counterexamples). The fingerprints, readout hash and judgement digest are pinned after two agreeing host runs and
cross-checked by an independent evaluation in the tests (`Double` cosines rounded to the pinned table, plain loops for
crests and sweeps, every setting of each counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target and `CyclicProfile` are additive; nothing else calls them.

## Parallel work and ownership

- **Agent A:** `CyclicProfile.swift` and its tests.
- **Agent B:** Level, Rim and their tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 4 lenses, 12 gates and 24 shards; a readout holds 24 radii and at most 24 crests
and sweeps; the digest holds at most 4,096 boards (under 1 MB).

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the later renderer draws the rim as a smooth Fourier curve (dense samples of the real cosines,
not the 24 spokes), with glass refraction, interference heightfields and bloom. The smooth curve shows a petal peak
between two spokes, or a soft bulge where the truth has a flat top, and the glow makes a petal at radius 112 look the
same as one in the 94 … 98 window; it also draws the rim passing beside a shard that the truth says it crossed between
spokes. Players see a bloom that "should" win and are told it failed. *Causes guarded against here:* the truth is the
24 integer radii, crests and swept intervals; the judgement names the gate, radius or shard interval exactly; every
value is text-describable. *Residual risk:* the renderer (R03-G09-04/05) must place petal tips, gate markers and
shard bands from the CPU readout (the 24 spokes and their sweeps), draw the in-window, outside-window and stray states
as distinct, colour-independent shapes, and interpolate the decorative curve through the 24 spoke radii without new
extrema; that is checked there with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package and one shared file, no constitution deviation.
