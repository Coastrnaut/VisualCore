# Implementation Plan: R03-G11-01 — Sinewave Sculptor: domain rules and normalized action contract

**Branch**: `r03-g11-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-22 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two shared, game-free pieces to `VisualCoreMath` and Sinewave Sculptor's pure rule kernel (owner
ruling 2026-12-03; spec FR-R03G1101-004, 006, 007, 012).

1. **Shared pieces in `VisualCoreMath`** (research S1, S2):
   - `GridBox2`, an inclusive axis-aligned integer box with `contains(x:y:)`, `overlaps(xRange:yRange:)` and
     `meetsSegment(from:to:)`, the exact segment–box contact test (bounding-box rejection, then the signs of the four
     corners' cross products; no tolerance, no `Double`). A copy check of the ten round-three cores and
     `Packages/VisualCore/Sources` found no integer segment–box test: `PolylineCourse` and `SegmentDistance` measure
     `Double` distances to spheres and capsules with an `uncertain` verdict, and `Ray2` casts `Double` rays at
     segments.
   - `CyclicOrder`, the in-order match of k targets on a cycle of n samples by distinct samples from any start
     (greedy earliest match per start, which is optimal for a subsequence match): the first start that meets every
     target and the samples it used, and otherwise the most targets any start meets. The matcher takes a predicate,
     so the kernel's exact judgement (sample inside window) and its prefix form (sample's reach box overlaps window)
     use the same code.
   Both have `///` docs, an API-baseline update, a README row and their own tests (`GridBox2Tests`,
   `CyclicOrderTests`) against brute force over small grids and every cyclic shift.
2. **Sinewave Sculptor's pure kernel `SinewaveSculptorCore`** in `Packages/ExperiencesRound03`, modelled on
   `StandingWaveGardenCore`:
   - a versioned integer level (harmonics, windows, voids, budget, impossible flag) with canonical encoding
     (`CanonicalJSON`) and fingerprint;
   - the 24 samples from `CyclicProfile.cosineTable(steps: 24, scale: 32)` (research S3), the window match through
     `CyclicOrder`, the edge contacts through `GridBox2.meetsSegment`, the judgement with one reported reason and a
     sound prefix form over partly decided settings in harmonic order;
   - normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance, the readout hash and the judgement digest over reachable settings
     (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes. The CI job "ExperiencesRound03 host tests" runs in groups by name filter (ci.yml lines 290–299);
`SinewaveSculptor` joins group c (research S7).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `CyclicProfile.cosineTable(steps:scale:)`, `RingTurns.distance(from:to:count:)` and
    `stepped(_:direction:count:)`, `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)`, and
    the new `GridBox2` and `CyclicOrder`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:violated:
    onSolution:)`, `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the prefix form; the
    solver is R03-G11-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G11-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter SinewaveSculptorCoreTests` and
    `swift test --package-path Packages/VisualCore --filter 'GridBox2Tests|CyclicOrderTests'`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    SinewaveSculptorCoreTests`, and `Packages/VisualCore` (scheme `VisualCore-Package`,
    `VisualCoreMathTests/GridBox2Tests` and `VisualCoreMathTests/CyclicOrderTests`). They need the owner's Developer
    Tools step of 2026-12-22 (docs/release/owner-devtools-blocked-2026-12-22.md); until then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement computes 24 samples (at most 6 look-ups each), at most 24 · 24 window tests
  and at most 8 · 24 segment tests; the digest visits at most 4,096 settings. Measured on the host, not asserted;
  each test class under 30 s.
- **Constraints:** integers only in the truth (`Double` cosines live only in the tests' independent evaluation); the
  game target uses Foundation only for `Data`; the shared files import nothing beyond their module; no rendering
  dependency.
- **Scale/Scope:** 2 shared source and 2 shared test files; 4 game source files and 5 game test files; Package.swift,
  ci.yml filter, API baseline, README and contract rows.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `GridBox2` and `CyclicOrder` name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Box, order and independent judgement tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every harmonic, sample, window and void is text-describable. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the judge sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design; epicycle sums are textbook. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G11. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  GridBox2                                                          new
      ── init?(xLo:xHi:yLo:yHi:)                                    lo ≤ hi, |values| ≤ 2^30
      ── contains(x: Int, y: Int) → Bool
      ── overlaps(xRange: ClosedRange<Int>, yRange: ClosedRange<Int>) → Bool
      ── meetsSegment(from: (x: Int, y: Int), to: (x: Int, y: Int)) → Bool?   nil when an end is beyond 2^30
  CyclicOrder                                                       new
      ── match(count: Int, targets: Int, meets: (sample, target) → Bool) → CyclicOrderMatch
                                                                    start, samples (first full start) | best
  CyclicProfile, RingTurns, StableHash, ReachableDigest (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

SinewaveSculptorCore
  SinewaveSculptorLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint ── validate → SinewaveSculptorError
  LoopSetting (every harmonic's amplitude and phase)
  SinewaveSculptorLoop
      table                                                 CyclicProfile.cosineTable(steps: 24, scale: 32)
      samples(level, setting) → [LoopPoint]                 x = Σ a·C[(f·j+p) mod 24], y = Σ a·C[(f·j+p−6) mod 24]
      readout(level, setting) → LoopReadout                 harmonics, samples, window samples, void contacts
      judge(level, setting) → LoopJudgement                 solved | missedWindow(window) | voidTouched(void, edge)
                                                            | impossible
      firstViolation(level, prefix:) → Int? (constraint)    harmonic order; undecided harmonics widen each sample
                                                            to a reach box; CyclicOrder over overlaps; exact when
                                                            complete (voids too)
      variables(level) → [LoopDial]                          adjustable dials, harmonic order, amplitude first
      domain(level, dial) → [Int]                           allowed amplitudes or allowed phases
      readoutHash(level, setting), judgementDigest(level)   ReachableDigest, nil above 4,096 settings
      describe(level, setting, harmonic:/window:/void:)
  SinewaveSculptorPlay (state, SnapshotHistory) ── apply(SinewaveSculptorAction) → Result<Outcome, ActionRejected>
  SinewaveSculptorPuzzle: PuzzleRules (State = LoopSetting, Move = LoopMove(dial, direction))
```

Package dependency graph: `SinewaveSculptorCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app
links nothing until R03-G11-10; no XcodeGen change here (the products join `project.yml` at R03-G11-10). Context
lifecycle: none (no GL). CPU renderer isolation: later renderers read `readout(...)` and `judge(...)`; nothing reads
pixels or frame times. The Swift/GLSL boundary is first drawn in R03-G11-04 (snapshots) and R03-G11-05 (the program
`SinewaveSculptorScene`); this feature has no GLSL. Device automation: none here; the device rows come at R03-G11-10
and run only after ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/GridBox2.swift                                        new (agent A)
Packages/VisualCore/Sources/VisualCoreMath/CyclicOrder.swift                                     new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/GridBox2Tests.swift                                new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/CyclicOrderTests.swift                             new (agent A)
docs/api/visualcore-public-api.txt                                                               update (lead, --update)
Packages/VisualCore/README.md                                                                    modify (lead)
Packages/ExperiencesRound03/Package.swift                                                        modify (lead)
.github/workflows/ci.yml                                                                         modify (lead)
Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorLevel.swift                    new (agent B)
Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorLoop.swift                     new (agent B)
Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorPlay.swift                     new (agent C)
Packages/ExperiencesRound03/SinewaveSculptor/Core/SinewaveSculptorPuzzle.swift                   new (agent C)
Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorLevelTests.swift          new (agent B)
Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorLoopTests.swift           new (agent B)
Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorPlayTests.swift           new (agent C)
Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorPuzzleTests.swift         new (agent C)
Packages/ExperiencesRound03/SinewaveSculptor/CoreTests/SinewaveSculptorCounterexampleTests.swift new (agent D)
README.md, docs/automatedtesting.md                                                              modify (lead)
```

Interfaces: [contracts/sinewave-sculptor-core.md](contracts/sinewave-sculptor-core.md).
Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** schema, id, harmonic count, each harmonic in order (frequency in −6 … 6, not 0, distinct;
  amplitudes; phases), reach, window count, each window, void count, each void, budget, settings (≤ 1,000,000), the
  impossible flag only with at least one adjustable dial. The first bad value throws `SinewaveSculptorError` with an
  `r3-g11.*` reason code.
- **Arithmetic:** |x|, |y| ≤ 32 · 16 = 512; the table index (f · j + p − 6) lies in −42 … 161 and is reduced once with
  `RingTurns.wrapped(_:count: 24)`; the segment test's cross products are at most 2 · 1,024 · 1,024 in magnitude; no
  overflow anywhere. `GridBox2` refuses coordinates beyond ±2^30 so its products stay below 2^62.
- **Exactness:** windows and voids are inclusive integer boxes; a segment touching a corner or an edge of a box meets
  it (a zero cross product counts as meeting). No tolerance anywhere.
- **Prefix soundness:** variables are the adjustable dials in harmonic order, amplitude before phase. A harmonic
  whose dials are all decided adds its exact contribution; one whose amplitude a is decided but phase is not adds the
  box ±32 · a on each axis; one with nothing decided adds ±32 · (its largest allowed amplitude). A sample can then lie
  only inside its reach box, and the prefix is refuted (constraint 0, windows) when `CyclicOrder` finds no start whose
  reach boxes overlap the windows in order. Because every actual sample lies inside its box and a greedy match over
  the boxes succeeds whenever one over the actual samples does, no prefix that can still be completed into a solution
  is refuted. Voids are judged on complete settings only. The independent model checked this on 2026-12-22 over every
  partial assignment: the fixture's 709 prefixes (636 refuted, none of them unsoundly) and counterexample 1's 28 (all
  refuted, including the empty prefix); the tests repeat the brute-force comparison.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter SinewaveSculptorCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter 'GridBox2Tests\|CyclicOrderTests'` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `math-27`, `math-26` | The VisualCore package simulator run of both shared test classes (held likewise) |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory and `Packages/VisualCore/Sources` |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | The round-three group c filter with `SinewaveSculptor` added, run with `swift test` (research S7) |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal` (one solving setting); the fixture's 4-move witness has 12 orderings.
`SinewaveSculptorError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g11-fx-small` and the three
counterexamples). The samples, judgements and solution counts are predicted by an independent Python model before the
first build (research S6); the fingerprints, readout hash and judgement digest are pinned after two agreeing host runs
and cross-checked by an independent evaluation in the tests (`Double` cosines rounded to the pinned table, plain loops
for the match and the segment test written separately from the shared ones, every setting of each counterexample
enumerated). Device automation: none.

## Rollback

Revert the commits. The game target, `GridBox2` and `CyclicOrder` are additive; nothing else calls them.

## Parallel work and ownership

- **Agent A:** `GridBox2.swift`, `CyclicOrder.swift` and their tests.
- **Agent B:** Level, Loop and their tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 6 harmonics (two lists of at most 9 and 24 entries each), 8 windows and 8 voids;
a readout holds 24 samples, at most 8 window samples and at most 8 · 24 contacts; the table holds 24 integers; the
digest holds at most 4,096 settings (under 1 MB).

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the later renderer draws the loop as a smooth 3D Fourier ribbon (hundreds of points of the real
sum of sines between samples, twisted by parallel transport, glowing and bloomed), animates each harmonic's charm
orbiting, and colours windows by how close the ribbon passes. The smooth curve bulges between samples, so it visibly
grazes a void that the 24-edge chain clears, or clears one that edge 13 cuts (counterexample 2); a ribbon passing
through a window between two samples looks like a hit that the rules do not count; bloom makes a sample on the box
edge look outside; and a reversed loop looks just as correct as the forward one (counterexample 1). Players see a
sculpture that "should" win and are told it failed. *Causes guarded against here:* the truth is the 24 integer samples
and their straight edges, the window samples and void contacts are named exactly (sample indices, void and edge), and
every value is text-describable. *Residual risk:* the renderer (R03-G11-04/05) must pass the drawn curve through the
CPU samples, draw the chain's straight edges (or a curve that provably stays within the edges' hull) wherever a void
is near, mark the matched samples and the loop's direction with colour-independent shapes, and show a touching edge as
the edge the CPU names; that is checked there with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package and two shared files, no constitution deviation.
