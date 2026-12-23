# Implementation Plan: R03-G15-01 — Interference Orchard: domain rules and normalized action contract

**Branch**: `r03-g15-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-22 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two shared, game-free functions to `VisualCoreMath` and Interference Orchard's pure rule kernel
(owner ruling 2026-12-03; spec FR-R03G1501-001 … 012).

1. **Shared pieces in `VisualCoreMath`** (research S1, S2):
   - `CyclicProfile.weightedSum(table:weights:indices:)`, the sum Σᵢ wᵢ · table[iᵢ mod n] at arbitrary indices, nil
     on mismatched lists or overflow. Its loop is already written by hand inside `CyclicProfile.harmonicSum` and
     `SinewaveSculptorLoop`; the orchard's interference sum (indices k · d + 2φ per emitter) would be the third copy.
   - `GridPoint.manhattanDistance(to:)`, |Δx| + |Δy| + |Δz|, nil on overflow. No public distance exists:
     `GridGraph.estimate(to:)` keeps it in a closure on node indices and Chrono Constellator writes it by hand.
   Both have `///` docs, an API-baseline update, a README row and their own tests (`CyclicProfileWeightedSumTests`,
   `GridPointDistanceTests`), each in its own file so `CyclicProfile+Harmonics.swift` and `GridPoint.swift` keep their
   writers and their users are untouched.
2. **Interference Orchard's pure kernel `InterferenceOrchardCore`** in `Packages/ExperiencesRound03`, modelled on
   `SurfaceSonataCore`:
   - a versioned integer level (grid, emitters with power and phase, pinned emitters, growth and dormant spots, wave
     number, light threshold, scorch cap, budget, impossible flag) with canonical encoding (`CanonicalJSON`) and
     fingerprint;
   - the setting (a power and phase per emitter), the distances through `manhattanDistance`, each spot's intensity
     through `weightedSum`, the readout, the judgement (`unripe` with scorched, unlit and woken spots) and its
     constraint form over the turnable emitters;
   - normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance (Move = `DialTurn`), the readout hash and the judgement digest over reachable
     settings (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes once the owner's Developer Tools step is done. `InterferenceOrchard` joins CI round-three host group c
(research S7).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `CyclicProfile.cosineTable(steps:scale:)` (at 24 steps and scale 16: 16, 15, 14, 11, 8, 4, 0, −4,
    −8, −11, −14, −15, −16, −15, −14, −11, −8, −4, 0, 4, 8, 11, 14, 15), `RingTurns.wrapped(_:count:)` and
    `stepped(_:direction:count:)`, `GridPoint`, `DialTurn` (`init?(control:direction:)`), `StableHash.sha256Hex`,
    `ReachableDigest.sha256(from:limit:line:successors:)`, and the new `CyclicProfile.weightedSum` and
    `GridPoint.manhattanDistance`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)` and `joined`, `SnapshotHistory`,
    `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`,
    `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` and
    `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint form; the solver is
    R03-G15-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G15-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardCoreTests` and
    `swift test --package-path Packages/VisualCore --filter 'CyclicProfileWeightedSumTests|GridPointDistanceTests'`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    InterferenceOrchardCoreTests`, and `Packages/VisualCore` (scheme `VisualCore-Package`,
    `VisualCoreMathTests/CyclicProfileWeightedSumTests` and `VisualCoreMathTests/GridPointDistanceTests`). They need
    the owner's Developer Tools step of 2026-12-22 (docs/release/owner-devtools-blocked-2026-12-22.md); until then
    they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement sums at most 4 terms at each of at most 12 spots; the digest visits at most
  4,096 settings; a full enumeration of 110,592 settings is the solver's (R03-G15-02). Measured on the host, not
  asserted; each test class under 30 s.
- **Constraints:** integers only; the game target uses Foundation only for `Data`; the shared files import nothing
  beyond their module; no rendering dependency.
- **Scale/Scope:** 2 new shared source files, 2 shared test files; 4 game source files and 5 game test files (plus a
  shared test-fixture file); Package.swift, ci.yml filter, API baseline, READMEs.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `weightedSum` and `manhattanDistance` name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Sum, distance and independent field tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every spot and emitter is text-describable. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the field sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G15. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  CyclicProfile (existing: cosineTable, harmonicSum, descent, crests, sweep)
      ── weightedSum(table:weights:indices:) → Int?                new (CyclicProfile+WeightedSum.swift)
  GridPoint (existing: x, y, z, vector)
      ── manhattanDistance(to:) → Int?                               new (GridPoint+Distance.swift)
  RingTurns, DialTurn, StableHash, ReachableDigest (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

InterferenceOrchardCore
  InterferenceOrchardLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint
      ── validate → InterferenceOrchardError
  OrchardSetting (a power and a phase per emitter, in emitter order)
  InterferenceOrchardField
      distance(level, emitter, spot) → Int                manhattanDistance of the two cells (z 0)
      intensities(level, setting) → [Int]                 per spot weightedSum(C, powers, k · d + 2 · phases)
      readout(level, setting) → OrchardReadout            emitters; spots (distances, contributions, intensity, state)
      judge(level, setting) → OrchardJudgement            solved | unripe(scorched:unlit:woken:) | impossible
      firstViolation(level, prefix:) → Int?               0 scorched, 1 unlit, 2 woken (full settings only)
      variables(level), domainSize 48                     turnable emitters in order; value 12 · power + phase
      turns(level, setting) / turned(level, setting, turn) → OrchardSetting?
      readoutHash(level, setting), judgementDigest(level) ReachableDigest, nil above 4,096 settings
      dialID(level, control:) / control(level, id:)       a<k> = 2k, p<k> = 2k + 1, canonical only
      describe(level, setting, spot:), describe(level, setting, emitter:)
  InterferenceOrchardPlay (state, SnapshotHistory) ── apply(InterferenceOrchardAction) → Result<Outcome, ActionRejected>
  InterferenceOrchardPuzzle: PuzzleRules (State = OrchardSetting, Move = DialTurn)
```

Package dependency graph: `InterferenceOrchardCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app
links nothing until R03-G15-10; no XcodeGen change here (the products join `project.yml` at R03-G15-10). Context
lifecycle: none (no GL). CPU renderer isolation: later renderers read `readout(...)` and `judge(...)`; nothing reads
pixels or frame times. The Swift/GLSL boundary is first drawn in R03-G15-04 (snapshots) and R03-G15-05 (the program);
this feature has no GLSL. Device automation: none here; the device rows come at R03-G15-10 and run only after
ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+WeightedSum.swift                     new (agent A)
Packages/VisualCore/Sources/VisualCoreMath/GridPoint+Distance.swift                            new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileWeightedSumTests.swift              new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/GridPointDistanceTests.swift                     new (agent A)
docs/api/visualcore-public-api.txt                                                             update (lead, --update)
Packages/VisualCore/README.md                                                                  modify (lead)
Packages/ExperiencesRound03/Package.swift                                                      modify (lead)
.github/workflows/ci.yml                                                                       modify (lead)
Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardLevel.swift            new (agent B)
Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardField.swift            new (agent B)
Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardPlay.swift             new (agent C)
Packages/ExperiencesRound03/InterferenceOrchard/Core/InterferenceOrchardPuzzle.swift           new (agent C)
Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardTestFixtures.swift new (agent B)
Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardLevelTests.swift  new (agent B)
Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardFieldTests.swift  new (agent B)
Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardPlayTests.swift   new (agent C)
Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardPuzzleTests.swift new (agent C)
Packages/ExperiencesRound03/InterferenceOrchard/CoreTests/InterferenceOrchardCounterexampleTests.swift
                                                                                               new (agent D)
README.md, docs/automatedtesting.md                                                            modify (lead)
```

Interfaces: [contracts/interference-orchard-core.md](contracts/interference-orchard-core.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, grid (1 … 8 each side), emitters (1 … 4; `emitterCells`, `powers` and `phases` of
  equal length; every cell a pair inside the grid; emitter cells distinct), power (0 … 3), phase (0 … 11), pinned
  (sorted, distinct emitter indices; 1 … 3 emitters turnable), spots (1 … 12; `spotCells` and `growth` of equal length;
  cells pairs inside the grid; at least one growth spot; spot cells distinct from each other and from every emitter),
  waveNumber (1 … 6), thresholds (1 ≤ T ≤ S ≤ 192), budget (1 … 60), startSolved (the start setting does not solve). The
  first bad value throws `InterferenceOrchardError` with an `r3-g15.*` reason code; decoding adds `encoding` for
  unreadable or non-canonical bytes.
- **Arithmetic:** a distance is at most 14 on an 8 × 8 grid, so an index k · d + 2φ is at most 6 · 14 + 22 = 106; an
  intensity is |Σ p · C[…]| ≤ 4 · 3 · 16 = 192. `weightedSum` and `manhattanDistance` check every operation and return
  nil on overflow, which no checked level reaches (the bounds above); the field falls back to 0 there, and a test
  sums every spot of the largest bounds to show it is never taken. Indices are wrapped with `RingTurns.wrapped`.
  Phase steps use `RingTurns.stepped(_:direction:count: 12)`; power steps stop at 0 and 3.
- **Exactness:** cells, intensities and moves are integers; no tolerance anywhere.
- **Constraint soundness:** variables are the turnable emitters in order, each with domain 0 … 47 (value
  12 · power + phase). Every intensity depends on every emitter, so a prefix shorter than the variable count is never
  refuted; a full prefix is the setting itself and `firstViolation` returns the smallest violated constraint
  (0 scorched, 1 unlit, 2 woken), nil exactly when it solves. The independent model on 2026-12-22 (research S3):
  `ProductSearch` over the fixture does 2,353 units of work (1 + 48 + 2,304), with 2,303 dead ends (1,485 on
  constraint 0, 640 on 1, 178 on 2) and the one solution [27, 30]; counterexample 1, 49 units, no solution (3 on 0,
  45 on 1); counterexample 2, 49 units, one solution [45] (4 on 0, 43 on 1); counterexample 3, 49 units, twelve
  solutions [0] … [11] (19 on 0, 17 on 1). The tests repeat the brute-force comparison.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter` the two shared test classes |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `math-27`, `math-26` | The VisualCore package simulator run of both shared test classes (held likewise) |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory (and the two shared files) |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | The round-three group c filter with `InterferenceOrchard` added, run with `swift test` (research S7) |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal`, maxLength 8 (one solving setting among the 2,304); the fixture's
shortest witness is 4 steps, reached by 12 shortest sequences; `PuzzleValidator` saturates its path and solved-state
counts at 2, so it reports shortest 4, one solved state and 2 shortest paths (the tests count the 12 themselves); its
explored count is read from the first host run (research S4). `InterferenceOrchardError` conforms to
`ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g15-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all). The intensities, judgements and counts are
predicted by the independent Python model (research S6); the fingerprints, readout hash and judgement digest are
predicted by it before the first build from the contract's canonical bytes, pinned after two agreeing host runs and
cross-checked by an independent evaluation in the tests (a plain-loop distance and intensity written separately from
the kernel and the shared functions, every setting of each counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target, `weightedSum` and `manhattanDistance` are additive; nothing else calls them.

## Parallel work and ownership

- **Agent A:** `CyclicProfile+WeightedSum.swift`, `GridPoint+Distance.swift` and their tests.
- **Agent B:** Level, Field, the shared test fixtures and the level and field tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 4 emitters and 12 spots (short integer lists); a readout holds 12 spots of at
most 4 distances and 4 contributions; a judgement digest holds at most 4,096 settings of at most 4 integer pairs
(under 1 MB).

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the later renderer draws the beams as continuous travelling sine ribbons with a time-varying phase
and colours the field by a smooth float interference pattern sampled between cells. A spot then shimmers across the
light threshold as the beams animate, a tree looks lit in one frame and dark in the next, a scorched spot looks merely
bright, and the float pattern between cells suggests maxima that the integer truth does not have. Players cannot tell
which spot fails, or why a distant tree stays dark. *Causes guarded against here:* the truth is the integer intensity
at each spot, from the distances and the pinned table, with no time; each spot's state (scorched, lit, dark) and each
emitter's contribution are named in the readout; every spot and emitter is text-describable. *Residual risk:* the
renderer (R03-G15-04/05) must take each spot's state and number from the CPU readout, keep the beams' shimmer off the
spot glow, mark scorched, lit and dark spots with distinct symbols, and never shade a cell between spots as truth;
that is checked there with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package, two shared functions as extensions, no constitution deviation.
