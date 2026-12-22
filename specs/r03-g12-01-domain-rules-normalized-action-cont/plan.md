# Implementation Plan: R03-G12-01 — Neon Mosaic Route: domain rules and normalized action contract

**Branch**: `r03-g12-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-22 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two shared, game-free pieces to `VisualCoreMath` and Neon Mosaic Route's pure rule kernel (owner
ruling 2026-12-03; spec FR-R03G1201-001 … 012).

1. **Shared pieces in `VisualCoreMath`** (research S1, S2):
   - `TileArrangements.count(of:limit:)`, the number of distinct arrangements of a multiset (the multinomial
     n! / Π kᵢ!), computed as a product of binomials with an overflow-safe early stop above `limit` (nil). A copy
     check of the eleven round-three cores and `Packages/VisualCore/Sources` found no multiset arrangement count.
   - `CellGrid.isConnected(_:)`, whether a set of cells of the grid is one orthogonally connected region (a flood
     over `neighbours(of:)` restricted to the set). The same copy check found no connectivity test of a cell subset;
     `GridGraph` builds a weighted `RouteGraph` for routing and has no region query.
   Both have `///` docs, an API-baseline update, a README row and their own tests (`TileArrangementsTests`,
   `CellGridRegionTests`) against brute force over small multisets and every subset of small grids.
2. **Neon Mosaic Route's pure kernel `NeonMosaicRouteCore`** in `Packages/ExperiencesRound03`, modelled on
   `SinewaveSculptorCore`:
   - a versioned integer level (size, walls, δ, source, hues, pinned squares, budget, impossible flag) with canonical
     encoding (`CanonicalJSON`) and fingerprint;
   - the arrangement (a hue per open square), the deterministic wave over `CellGrid` neighbours with `HueStep.adding`,
     the readout with `HueGlyph`, the judgement with one reported reason and a sound prefix form over the movable
     squares in row-major order;
   - normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance, the readout hash and the judgement digest over reachable arrangements
     (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes once the owner's Developer Tools step is done. `NeonMosaicRoute` joins CI round-three host group c
(research S7).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `CellGrid` (`init?(rows:columns:)`, `neighbours(of:)` in the order east, south, west, north,
    `index(row:column:)`, `row(of:)`, `column(of:)`, `pairs`), `HueStep` (`init?(_:)`, `adding(_:)`), `HueGlyph`,
    `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)`, and the new `TileArrangements` and
    `CellGrid.isConnected(_:)`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:violated:
    onSolution:)` and `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the prefix form; the
    solver is R03-G12-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G12-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteCoreTests` and
    `swift test --package-path Packages/VisualCore --filter 'TileArrangementsTests|CellGridRegionTests'`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    NeonMosaicRouteCoreTests`, and `Packages/VisualCore` (scheme `VisualCore-Package`,
    `VisualCoreMathTests/TileArrangementsTests` and `VisualCoreMathTests/CellGridRegionTests`). They need the owner's
    Developer Tools step of 2026-12-22 (docs/release/owner-devtools-blocked-2026-12-22.md); until then they are held,
    not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement walks at most 36 steps of at most 4 neighbour tests; the digest visits at most
  4,096 arrangements. Measured on the host, not asserted; each test class under 30 s.
- **Constraints:** integers only; the game target uses Foundation only for `Data`; the shared files import nothing
  beyond their module; no rendering dependency.
- **Scale/Scope:** 1 new and 1 extended shared source file, 2 shared test files; 4 game source files and 5 game test
  files; Package.swift, ci.yml filter, API baseline, READMEs and contract rows.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `TileArrangements` and `CellGrid.isConnected` name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Count, region and independent wave tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every square, hue (with glyph) and route step is text-describable. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the wave sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design; the multinomial is textbook. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G12. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  TileArrangements                                                  new
      ── count<T: Hashable>(of: [T], limit: Int) → Int?             n! / Π kᵢ!, nil above limit (no overflow)
  CellGrid (existing)                                               extended
      ── isConnected(_ cells: Set<Int>) → Bool                      non-empty, inside, one 4-connected region
  HueStep, HueGlyph, StableHash, ReachableDigest (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

NeonMosaicRouteCore
  NeonMosaicRouteLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint ── validate → NeonMosaicRouteError
  MosaicArrangement (a hue per open square, open-square order)
  NeonMosaicRouteWave
      wave(level, arrangement) → MosaicWave                 route [square], ending: complete | stalled | forked(cands)
      readout(level, arrangement) → MosaicReadout           squares (hue, glyph, wall, pinned, source), route, ending
      judge(level, arrangement) → MosaicJudgement           solved | forked(at:squares:) | stalled(at:covered:)
                                                            | impossible
      firstViolation(level, prefix:) → Int? (constraint)    0 multiset overuse, 1 wave refuted while decided
      variables(level), domain(level)                       movable squares row-major; the movable hues, sorted
      swaps(level, arrangement) → [MosaicSwap]              adjacent, unpinned, different hues; CellGrid.pairs order
      readoutHash(level, arrangement), judgementDigest(level) ReachableDigest, nil above 4,096 arrangements
      squareID(level, square) / square(level, id:)          r<row>c<column>, canonical only
      describe(level, arrangement, square:)
  NeonMosaicRoutePlay (state, SnapshotHistory) ── apply(NeonMosaicRouteAction) → Result<Outcome, ActionRejected>
  NeonMosaicRoutePuzzle: PuzzleRules (State = MosaicArrangement, Move = MosaicSwap)
```

Package dependency graph: `NeonMosaicRouteCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G12-10; no XcodeGen change here (the products join `project.yml` at R03-G12-10). Context lifecycle:
none (no GL). CPU renderer isolation: later renderers read `readout(...)` and `judge(...)`; nothing reads pixels or
frame times. The Swift/GLSL boundary is first drawn in R03-G12-04 (snapshots) and R03-G12-05 (the program); this
feature has no GLSL. Device automation: none here; the device rows come at R03-G12-10 and run only after
ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/TileArrangements.swift                              new (agent A)
Packages/VisualCore/Sources/VisualCoreMath/CellGrid+Region.swift                               new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/TileArrangementsTests.swift                      new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/CellGridRegionTests.swift                        new (agent A)
docs/api/visualcore-public-api.txt                                                             update (lead, --update)
Packages/VisualCore/README.md                                                                  modify (lead)
Packages/ExperiencesRound03/Package.swift                                                      modify (lead)
.github/workflows/ci.yml                                                                       modify (lead)
Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteLevel.swift                    new (agent B)
Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRouteWave.swift                     new (agent B)
Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRoutePlay.swift                     new (agent C)
Packages/ExperiencesRound03/NeonMosaicRoute/Core/NeonMosaicRoutePuzzle.swift                   new (agent C)
Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteLevelTests.swift          new (agent B)
Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteWaveTests.swift           new (agent B)
Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRoutePlayTests.swift           new (agent C)
Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRoutePuzzleTests.swift         new (agent C)
Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteCounterexampleTests.swift new (agent D)
README.md, docs/automatedtesting.md                                                            modify (lead)
```

`CellGrid.isConnected` goes into its own file as an extension, so `CellGrid.swift` keeps one writer and its existing
users are untouched. Interfaces: [contracts/neon-mosaic-route-core.md](contracts/neon-mosaic-route-core.md).
Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, size (rows and columns 2 … 6), walls (sorted, distinct, inside; the open squares
  at least 2 and `CellGrid.isConnected`), δ (1 … 11), source (an open square), hues (one per open square, each 0 …
  11), pinned (sorted, distinct, open, containing the source), budget (1 … 60), arrangements
  (`TileArrangements.count` of the movable hues ≤ 1,000,000), the impossible flag only when at least one swap is
  possible at the start. The first bad value throws `NeonMosaicRouteError` with an `r3-g12.*` reason code.
- **Arithmetic:** hues are `HueStep` values; δ is added with `HueStep.adding`; nothing else is computed. The
  multinomial is built as a product of binomials C(n, k), each step multiplying by at most 36 and dividing exactly;
  the running value is compared with `limit` before every multiplication, so no intermediate exceeds 36 · 10^6.
- **Exactness:** squares, hues and moves are integers; no tolerance anywhere.
- **Prefix soundness:** variables are the movable squares in row-major order and each domain is the sorted list of
  the distinct movable hues. Constraint 0 refutes a prefix that uses some hue more often than the movable tiles hold
  it. Constraint 1 follows the wave from the source while every unlit neighbour of the current square is decided
  (pinned or in the prefix): it refutes the prefix when the wave forks, or stops with squares left unlit; it stops
  judging (no refutation) at the first current square with an undecided unlit neighbour. Every decision it makes
  depends only on decided squares, so any completion repeats it, and no prefix that can be completed into a solution
  is refuted. The independent model checked this on 2026-12-22 over every partial assignment: the fixture's 55,987
  prefixes (55,934 refuted, none unsoundly), counterexample 2's 63 (49 refuted) and counterexample 3's 40 (32
  refuted); the search over the fixture visits 313 nodes and finds one solution, counterexample 1's visits 2,010 and
  finds none. The tests repeat the brute-force comparison.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter 'TileArrangementsTests\|CellGridRegionTests'` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `math-27`, `math-26` | The VisualCore package simulator run of both shared test classes (held likewise) |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory and `Packages/VisualCore/Sources` |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | The round-three group c filter with `NeonMosaicRoute` added, run with `swift test` (research S7) |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal` (one solving arrangement among the 720 reachable); the fixture's
4-swap witness is the only shortest sequence. `NeonMosaicRouteError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g12-fx-small` and the three
counterexamples). The waves, judgements and counts are predicted by the independent Python model (research S6); the
fingerprints, readout hash and judgement digest are predicted by it before the first build from the canonical
encoding of the contract, pinned after two agreeing host runs and cross-checked by an independent evaluation in the
tests (a plain-loop wave written separately from the kernel, every arrangement of each counterexample enumerated).
Device automation: none.

## Rollback

Revert the commits. The game target, `TileArrangements` and `CellGrid.isConnected` are additive; nothing else calls
them.

## Parallel work and ownership

- **Agent A:** `TileArrangements.swift`, `CellGrid+Region.swift` and their tests.
- **Agent B:** Level, Wave and their tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 36 squares (walls, hues and pinned lists of at most 36 integers); a readout holds
36 square entries and a route of at most 36 squares; a judgement digest holds at most 4,096 arrangements of at most
36 integers (under 2 MB).

## Pre-mortem: chromatic-logic visual complexity

*Failure imagined:* the later renderer draws translucent glass tiles whose colours blend through each other, adds
bloom and a moving light tube that sweeps across the board, and tints neighbours as the wave approaches. Adjacent
hues one step apart (30° on the wheel) become indistinguishable under glow; a tile two squares away looks lit because
the tube passes over it; a forked step looks like a lovely branching cascade instead of a failure; and players with
colour-vision differences cannot tell h from h + δ at all. Players see a route that "should" light and are told it
forked or stalled. *Causes guarded against here:* the truth is the integer hue per square and the route as a list of
squares; a fork names its square and both candidates; every hue has a `HueGlyph`, and every value is
text-describable. *Residual risk:* the renderer (R03-G12-04/05) must draw each tile's glyph, light exactly the CPU
route in order, draw a fork as a distinct failure mark on the named squares, and keep adjacent hues apart in
lightness as well as hue; that is checked there with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package, one new shared file and one shared extension, no constitution deviation.
