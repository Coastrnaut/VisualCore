# Implementation Plan: R03-G08-01 — Phase Prism: domain rules and normalized action contract

**Branch**: `r03-g08-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds one shared, game-free piece to `VisualCoreMath` and Phase Prism's pure rule kernel (owner ruling
2026-12-03; spec FR-R03G0801-004, 005, 012).

1. **Shared piece in `VisualCoreMath`:** `QuarterTurnOptics`, exact quarter-phase light: `GaussianInt` (an integer
   pair re + i·im with exact add, subtract, multiply, multiply by iᵏ and squared magnitude) and the coupler
   `QuarterTurnOptics.couple(_:_:phase:)`, which maps the amplitudes (a, b) of two lanes to
   ((1 + iᶿ)·a + (1 − iᶿ)·b, (1 − iᶿ)·a + (1 + iᶿ)·b), i.e. the spec's coupler times 2, so amplitudes stay Gaussian
   integers and the caller tracks the common power-of-two scale. `propagate(lanes:source:layers:)` runs a packet
   through a list of layers of couplers and returns the exact intensity table (numerators over 4^layer). It has `///`
   docs, an API-baseline update, a README row and its own `QuarterTurnOpticsTests` (unitarity on every phase pair,
   identity at 0, swap at 2, the composition law couple(θ₁)∘couple(θ₂) = 2·couple(θ₁ + θ₂), against a `Double`
   complex evaluation). No committed game models interfering amplitudes today, so there is nothing to adopt
   (research P2).
2. **Phase Prism's pure kernel `PhasePrismCore`** in `Packages/ExperiencesRound03`, modelled on `BesselFountainCore`:
   - a versioned integer level (lanes, layers, chambers, packets, traps, budget, impossible flag) with canonical
     encoding (`CanonicalJSON`) and fingerprint;
   - seen phases, the readout through `QuarterTurnOptics.propagate`, beads, traps, the judgement with one reported
     reason and a sound prefix form over partly known settings;
   - normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance, the readout hash and the judgement digest over reachable boards (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes. The CI job "ExperiencesRound03 host tests" runs in two halves by name filter (ci.yml, split at
R03-G07-04); `PhasePrism` joins half b (`HarmonicHelix|PrismSymphony|RippleClockwork`, the lighter half; research P6).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `RingTurns.distance(from:to:count:)` and `plan(from:to:count:)`, `StableHash.sha256Hex`,
    `ReachableDigest.sha256(from:limit:…)`, and the new `QuarterTurnOptics` with `GaussianInt`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify`, `PuzzleUniqueness`, `ProductSearch.run(domainSizes:budget:keepLimit:
    violated:onSolution:)`, `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the prefix
    form; the solver is R03-G08-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G08-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismCoreTests` and
    `swift test --package-path Packages/VisualCore --filter QuarterTurnOpticsTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PhasePrismCoreTests`, and
    `Packages/VisualCore` (scheme `VisualCore-Package`, `VisualCoreMathTests/QuarterTurnOpticsTests`).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement applies at most 3 × 24 couplers; the digest visits at most 4,096 boards.
  Measured on the host, not asserted; each test class under 30 s.
- **Constraints:** integers only in the truth (`Double` complex numbers live only in the tests); the game target uses
  Foundation only for `Data`; `QuarterTurnOptics` imports nothing beyond its module; no rendering dependency.
- **Scale/Scope:** 1 shared source and 1 shared test file; 4 game source files and 5 game test files; Package.swift,
  ci.yml filter, API baseline, README and contract rows.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `QuarterTurnOptics` names no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | The optics laws and independent judgement tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every chamber, packet, bead and trap is text-describable. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the judge sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design; the coupler is textbook optics. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G08. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  GaussianInt(re: Int, im: Int)          + − ×, timesI(power:), normSquared
  QuarterTurnOptics
      ── couple(_ a:, _ b:, phase: Int) → (GaussianInt, GaussianInt)      the doubled coupler, phase mod 4
      ── propagate(lanes:, source:, layers: [[Coupling]]) → OpticsReadout  amplitude scale 2^layer per layer
      Coupling(lane: Int, phase: Int)    a coupler on lanes lane, lane + 1
      OpticsReadout ── numerator(layer:lane:) (|amp|²), denominator(layer:) = 4^layer, isFull, isDark
  RingTurns, StableHash, ReachableDigest  (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

PhasePrismCore
  PhasePrismLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint ── validate → PhasePrismError
  PrismSetting (every chamber's phase, every packet's harmonic)
  PhasePrismCrystal
      seenPhase(level, setting, chamber:, packet:) → Int     (h · arm + phase) mod 4
      readout(level, setting, packet:) → OpticsReadout       QuarterTurnOptics.propagate
      judge(level, setting) → PrismJudgement                 solved | beadDim(packet, layer, lane, num, den)
                                                             | trapLit(trap, packet, num, den) | impossible
      firstViolation(level, assigned:) → PrismViolation?     prefix: a packet is judged once its harmonic and every
                                                             chamber it can reach above its deepest bead or trap are
                                                             assigned; exact when nothing is unknown
      domain(level, variable:) → [Int]                       harmonics (allowed list) then phases 0…3
      readoutHash(level, setting), judgementDigest(level)    ReachableDigest, nil above 4,096 boards
      describe(level, setting, chamber:/packet:/bead:/trap:)
  PhasePrismPlay (state, SnapshotHistory) ── apply(PhasePrismAction) → Result<State, ActionRejected>
  PhasePrismPuzzle: PuzzleRules (State = PrismSetting, Move = PrismMove(variable, direction))
```

Package dependency graph: `PhasePrismCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G08-10; no XcodeGen change. Context lifecycle: none (no GL). CPU renderer isolation: later renderers
read `readout(...)` and `judge(...)`; nothing reads pixels or frame times. The Swift/GLSL boundary is first drawn in
R03-G08-04 (snapshots) and R03-G08-05 (the program `PhasePrismScene`); this feature has no GLSL.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/QuarterTurnOptics.swift                     new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/QuarterTurnOpticsTests.swift             new (agent A)
docs/api/visualcore-public-api.txt                                                     update (lead, --update)
Packages/VisualCore/README.md                                                          modify (lead)
Packages/ExperiencesRound03/Package.swift                                              modify (lead)
.github/workflows/ci.yml                                                               modify (lead, one filter)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismLevel.swift                      new (agent B)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismCrystal.swift                    new (agent B)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPlay.swift                       new (agent C)
Packages/ExperiencesRound03/PhasePrism/Core/PhasePrismPuzzle.swift                     new (agent C)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismLevelTests.swift            new (agent B)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismCrystalTests.swift          new (agent B)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismPlayTests.swift             new (agent C)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismPuzzleTests.swift           new (agent C)
Packages/ExperiencesRound03/PhasePrism/CoreTests/PhasePrismCounterexampleTests.swift   new (agent D)
README.md, docs/automatedtesting.md                                                    modify (lead)
```

Interfaces: [contracts/phase-prism-core.md](contracts/phase-prism-core.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** schema, id, lanes, layers, chamber count, each chamber in order (lane, layer, arm, phase),
  overlap within a layer, adjustable count, packet count, each packet (source, harmonic, allowed list, beads count,
  bead places, bead order), traps (count, places, distinct, not a bead), budget, settings (≤ 1,000,000), the
  impossible flag only with at least one adjustable variable. The first bad value throws `PhasePrismError` with an
  `r3-g08.*` reason code.
- **Arithmetic:** each coupler doubles the scale; after 8 layers components are bounded by 2^8 · 1 = 256 in magnitude
  per unit input (the doubled coupler's entries have |1 ± iᶿ| ≤ 2), so intensities stay below 2^16; no overflow. The
  only modulos are the seen phase (mod 4) and the harmonic dial's wrap, written once each; fewest-step readings go
  through `RingTurns`.
- **Exactness:** full means numerator = 4^layer, dark means numerator = 0; no tolerance anywhere.
- **Prefix soundness:** a packet is judged only when its harmonic and every adjustable chamber in its light cone above
  its deepest bead or trap are assigned; the variable order (harmonics, then chambers by layer) makes this a prefix.
  The test compares the prefix form with brute force over every completion of every partial assignment of three fixed
  levels.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter QuarterTurnOpticsTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime |
| `math-27`, `math-26` | The VisualCore package simulator run of `QuarterTurnOpticsTests` |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | `swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism'` |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal` (one solving setting); the fixture's 3-move witness has 6 orderings.
`PhasePrismError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g08-fx-small` and the three
counterexamples). The fingerprints, readout hash and judgement digest are pinned after two agreeing host runs and
cross-checked by an independent evaluation in the tests (a `Double` complex propagation with plain loops, every
setting of each counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target and `QuarterTurnOptics` are additive; nothing else calls them.

## Parallel work and ownership

- **Agent A:** `QuarterTurnOptics.swift` and its tests.
- **Agent B:** Level, Crystal and their tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a crystal holds at most 24 chambers, 3 packets and a 3 × 8 × 6 intensity table; the digest holds at
most 4,096 boards (under 1 MB).

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the later renderer animates packets as glowing wavefronts with interference shimmer, Fourier
ribbons along the arms and bloom, and lights beads by a smoothed brightness. A bead at intensity 1/2 glows nearly as
bright as one at 1 after bloom and tone mapping, and a trap lit at 1/16 is invisible; players believe a delivery
happened, or miss the trap that failed them. *Causes guarded against here:* the truth is the exact intensity table;
the judgement names the dim bead or lit trap with its exact fraction; every value is text-describable. *Residual
risk:* the renderer (R03-G08-04/05) must draw full, partial and zero intensity as distinct, colour-independent states
(bead shape and ring count from the CPU table, never from post-processed brightness); that is checked there with CPU
state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package and one shared file, no constitution deviation.
