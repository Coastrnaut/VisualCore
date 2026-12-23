# Implementation Plan: R03-G14-01 — Surface Sonata: domain rules and normalized action contract

**Branch**: `r03-g14-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-22 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two shared, game-free functions to `VisualCoreMath` and Surface Sonata's pure rule kernel (owner
ruling 2026-12-03; spec FR-R03G1401-001 … 012).

1. **Shared pieces in `VisualCoreMath`** (research S1, S2):
   - `CyclicProfile.harmonicSum(table:amplitudes:frequencies:offsets:)`, the profile Σ aᵢ · table[(fᵢ · x + oᵢ) mod n]
     at every sample x of a ring of n samples, nil on mismatched lists or overflow. Polar Waveglass
     (`PolarWaveglassRim.radii`, offset −twist) and Sinewave Sculptor (`SinewaveSculptorLoop`, its x coordinate) each
     write this sum by hand over the shared cosine table; Surface Sonata would be the third copy.
   - `CyclicProfile.descent(_:from:)`, the steepest strict descent of a marker on a cyclic integer profile (rest when
     neither neighbour is strictly lower, teeter when both are lower by the same amount), returning a `CyclicDescent`
     (path, rest, teeters). No committed code walks a cyclic profile downhill (the only descent, `ErosionMask` in
     VisualCoreScenes, flows on an 8-neighbour grid); it is lifted because it is game-free and the shared profile
     helpers (crests, sweeps) live there, and the catalog names later rolling games (research S2).
   Both have `///` docs, an API-baseline update, a README row and their own tests (`CyclicProfileHarmonicSumTests`,
   `CyclicProfileDescentTests`). Polar Waveglass and Sinewave Sculptor keep their own sums in this feature: Polar
   Waveglass is packaged at R03-G09-10 (its package manifest hashes its files) and Sinewave Sculptor's gate is held on
   the owner step; adopting the sum is recorded for their next features that touch those files (research S1).
2. **Surface Sonata's pure kernel `SurfaceSonataCore`** in `Packages/ExperiencesRound03`, modelled on
   `SpectrumGardenCore`:
   - a versioned integer level (patch amplitudes, frequencies, phases, pinned patches, beads, cradles, budget,
     impossible flag) with canonical encoding (`CanonicalJSON`) and fingerprint;
   - the setting (a frequency and phase per patch), the 24 heights through `harmonicSum`, each bead's roll through
     `descent`, the readout, the judgement (`unsettled` with teetering, outside and colliding beads) and its constraint
     form over the turnable patches;
   - normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance (Move = `DialTurn`), the readout hash and the judgement digest over reachable
     settings (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes once the owner's Developer Tools step is done. `SurfaceSonata` joins CI round-three host group c
(research S7).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `CyclicProfile.cosineTable(steps:scale:)` (at 24 steps and scale 16: 16, 15, 14, 11, 8, 4, 0, −4,
    −8, −11, −14, −15, −16, −15, −14, −11, −8, −4, 0, 4, 8, 11, 14, 15), `RingTurns.wrapped(_:count:)`,
    `stepped(_:direction:count:)` and `distance(from:to:count:)`, `DialTurn` (`init?(control:direction:)`),
    `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)`, and the new
    `CyclicProfile.harmonicSum` and `CyclicProfile.descent` with `CyclicDescent`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)` and `canonicalInteger`,
    `SnapshotHistory`, `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`,
    `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` and
    `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint form; the solver is
    R03-G14-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G14-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter SurfaceSonataCoreTests` and
    `swift test --package-path Packages/VisualCore --filter 'CyclicProfileHarmonicSumTests|CyclicProfileDescentTests'`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    SurfaceSonataCoreTests`, and `Packages/VisualCore` (scheme `VisualCore-Package`,
    `VisualCoreMathTests/CyclicProfileHarmonicSumTests` and `VisualCoreMathTests/CyclicProfileDescentTests`). They
    need the owner's Developer Tools step of 2026-12-22 (docs/release/owner-devtools-blocked-2026-12-22.md); until
    then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement computes 24 heights of at most 4 terms and rolls at most 4 beads at most 23
  steps; the digest visits at most 4,096 settings. Measured on the host, not asserted; each test class under 30 s.
- **Constraints:** integers only; the game target uses Foundation only for `Data`; the shared files import nothing
  beyond their module; no rendering dependency.
- **Scale/Scope:** 2 new shared source files, 2 shared test files; 4 game source files and 5 game test files (plus a
  shared test-fixture file); Package.swift, ci.yml filter, API baseline, READMEs.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `harmonicSum`, `descent` and `CyclicDescent` name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Sum, descent and independent roll tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every sample, patch, bead and cradle is text-describable. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the membrane sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G14. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  CyclicProfile (existing: cosineTable, crests, sweep, meets)
      ── harmonicSum(table:amplitudes:frequencies:offsets:) → [Int]?     new (CyclicProfile+Harmonics.swift)
      ── descent(_ values: [Int], from: Int) → CyclicDescent?           new (CyclicProfile+Descent.swift)
  CyclicDescent: path [Int], rest Int, teeters Bool                      new (CyclicProfile+Descent.swift)
  RingTurns, DialTurn, StableHash, ReachableDigest (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

SurfaceSonataCore
  SurfaceSonataLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint ── validate → SurfaceSonataError
  SonataSetting (a frequency and a phase per patch, in patch order)
  SurfaceSonataMembrane
      heights(level, setting) → [Int]                      harmonicSum(C, amplitudes, frequencies, 2 · phases)
      rolls(level, setting) → [CyclicDescent]              descent(heights, from: bead start), bead order
      readout(level, setting) → SonataReadout              heights, patches, beads (path, rest, cradle, flags)
      judge(level, setting) → SonataJudgement              solved | unsettled(teetering:outside:colliding:) | impossible
      firstViolation(level, prefix:) → Int?                0 teeter, 1 outside, 2 collision (full settings only)
      variables(level), domainSize 48                      turnable patches in order; value 12 · (f − 1) + φ
      turns(level, setting) / turned(level, setting, turn) → SonataSetting?
      readoutHash(level, setting), judgementDigest(level)  ReachableDigest, nil above 4,096 settings
      dialID(level, control:) / control(level, id:)        f<k> = 2k, p<k> = 2k + 1, canonical only
      describe(level, setting, bead:), describe(level, setting, patch:)
  SurfaceSonataPlay (state, SnapshotHistory) ── apply(SurfaceSonataAction) → Result<Outcome, ActionRejected>
  SurfaceSonataPuzzle: PuzzleRules (State = SonataSetting, Move = DialTurn)
```

Package dependency graph: `SurfaceSonataCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G14-10; no XcodeGen change here (the products join `project.yml` at R03-G14-10). Context lifecycle:
none (no GL). CPU renderer isolation: later renderers read `readout(...)` and `judge(...)`; nothing reads pixels or
frame times. The Swift/GLSL boundary is first drawn in R03-G14-04 (snapshots) and R03-G14-05 (the program); this
feature has no GLSL. Device automation: none here; the device rows come at R03-G14-10 and run only after
ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+Harmonics.swift                       new (agent A)
Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+Descent.swift                         new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileHarmonicSumTests.swift              new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileDescentTests.swift                  new (agent A)
docs/api/visualcore-public-api.txt                                                             update (lead, --update)
Packages/VisualCore/README.md                                                                  modify (lead)
Packages/ExperiencesRound03/Package.swift                                                      modify (lead)
.github/workflows/ci.yml                                                                       modify (lead)
Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataLevel.swift                        new (agent B)
Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataMembrane.swift                     new (agent B)
Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataPlay.swift                         new (agent C)
Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataPuzzle.swift                       new (agent C)
Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataTestFixtures.swift            new (agent B)
Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataLevelTests.swift              new (agent B)
Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataMembraneTests.swift           new (agent B)
Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataPlayTests.swift               new (agent C)
Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataPuzzleTests.swift             new (agent C)
Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataCounterexampleTests.swift     new (agent D)
README.md, docs/automatedtesting.md                                                            modify (lead)
```

The two shared functions go into their own files as extensions, so `CyclicProfile.swift` keeps one writer and its
existing users are untouched. Interfaces: [contracts/surface-sonata-core.md](contracts/surface-sonata-core.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, patches (1 … 4 patches; `amplitudes`, `frequencies` and `phases` of equal
  length), amplitude (1 … 4), frequency (1 … 4), phase (0 … 11), pinned (sorted, distinct patch indices; 1 … 3 patches
  turnable), beads (1 … 4, distinct, 0 … 23), cradle (one start 0 … 23 and one length 1 … 6 per bead), budget
  (1 … 60), startSolved (the start setting does not solve). The first bad value throws `SurfaceSonataError` with an
  `r3-g14.*` reason code; decoding adds `encoding` for unreadable or non-canonical bytes.
- **Arithmetic:** heights are |Σ aᵢ · C[k]| ≤ 4 · 4 · 16 = 256; `harmonicSum` multiplies and adds with overflow
  checks and returns nil on overflow (never reached for a checked level). Indices are wrapped with
  `RingTurns.wrapped`. Phase steps use `RingTurns.stepped(_:direction:count: 12)`; frequency steps stop at 1 and 4.
- **Exactness:** samples, heights and moves are integers; no tolerance anywhere.
- **Termination:** each descent step strictly lowers the height, so a path visits distinct samples and has at most
  24 entries.
- **Constraint soundness:** variables are the turnable patches in order, each with domain 0 … 47 (value
  12 · (f − 1) + φ). Every height depends on every patch, so a prefix shorter than the variable count is never
  refuted; a full prefix is the setting itself and `firstViolation` returns the smallest violated constraint
  (0 teeter, 1 outside, 2 collision), nil exactly when it solves. Plain enumeration is the source's "bounded
  integer-frequency enumeration". The independent model on 2026-12-22: `ProductSearch` over the fixture does 2,353
  units of work (1 + 48 + 2,304), with 2,303 dead ends (11 on constraint 0, 2,292 on constraint 1, none on 2) and the
  one solution [37, 26]; over counterexample 1, 49 units, no solution (6 on constraint 0, 42 on 1); counterexample 2,
  49 units, none (43 on constraint 1, 5 on 2); counterexample 3, 49 units, one solution [45] (47 on constraint 1). The
  tests repeat the brute-force comparison.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter SurfaceSonataCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter` the two shared test classes |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `math-27`, `math-26` | The VisualCore package simulator run of both shared test classes (held likewise) |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | The round-three group c filter with `SurfaceSonata` added, run with `swift test` (research S7) |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal` (one solving setting among the 2,304 reachable); the fixture's
shortest witness is 4 steps, reached by 12 shortest sequences; `PuzzleValidator` saturates its path and solved-state
counts at 2, so it reports shortest 4, one solved state and 2 shortest paths (the tests count the 12 themselves).
`SurfaceSonataError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g14-fx-small`, the three
counterexamples and six more levels for the round-trip pins). The heights, rolls, judgements and counts are predicted
by the independent Python model (research S6); the fingerprints, readout hash and judgement digest are predicted by it
before the first build from the canonical encoding of the contract, pinned after two agreeing host runs and
cross-checked by an independent evaluation in the tests (a plain-loop height and roll written separately from the
kernel and the shared functions, every setting of each counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target, `harmonicSum`, `descent` and `CyclicDescent` are additive; nothing else calls
them.

## Parallel work and ownership

- **Agent A:** `CyclicProfile+Harmonics.swift`, `CyclicProfile+Descent.swift` and their tests.
- **Agent B:** Level, Membrane, the shared test fixtures and the level and membrane tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 4 patches and 4 beads (11 short integer lists); a readout holds 24 heights and 4
paths of at most 24 samples; a judgement digest holds at most 4,096 settings of at most 4 integer pairs (under 1 MB).

## Pre-mortem: wave-mathematics visual complexity

*Failure imagined:* the later renderer animates the membrane as a smooth travelling wave, interpolates the 24 heights
with a spline that overshoots between samples, and rolls the beads with a physics-looking ease. A bead then appears to
rest in a dip the spline invented between two samples, a teetering bead appears to fall one way, two colliding beads
look side by side, and the shimmer makes a resting bead look as if it still moves. Players under grazing camera
angles cannot tell which sample a bead sits on. *Causes guarded against here:* the truth is the 24 integer heights and
each bead's sample path, decided by strict integer descent; a teeter and a collision are named in the judgement; every
bead, rest and cradle is a sample number, and every value is text-describable. *Residual risk:* the renderer
(R03-G14-04/05) must draw beads only on CPU rest samples, mark teetering and colliding beads with distinct symbols,
keep the shimmer off the truth heights at rest, and draw sample ticks so the cradle windows read without colour; that
is checked there with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package, one new shared type and two shared functions, no constitution deviation.
