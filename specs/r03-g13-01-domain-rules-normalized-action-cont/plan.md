# Implementation Plan: R03-G13-01 — Spectrum Garden: domain rules and normalized action contract

**Branch**: `r03-g13-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-22 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds two shared, game-free pieces to `VisualCoreMath` and Spectrum Garden's pure rule kernel (owner
ruling 2026-12-03; spec FR-R03G1301-001 … 012).

1. **Shared pieces in `VisualCoreMath`** (research S1, S2):
   - `CellGrid.pairs(between:and:)`, the neighbour pairs of `pairs` with one cell in each of two cell sets, in `pairs`
     order. Color Alchemy Spires filters `grid.pairs` by hand to pairs inside one set
     (`ColorAlchemySpiresLevel.checkFixed`), and Spectrum Garden needs the pairs between its lamps and its flowers;
     the filter is lifted so no third game writes it again.
   - `DialTurn`, one step of an indexed dial (`control`, `direction` ±1), Hashable, Codable and Sendable. Gradient
     Locksmith (`LockMove`), Prism Symphony (`PrismMove`), Ripple Clockwork (`ClockMove`) and Phase Prism
     (`PrismMove`) each define the same two-integer move; Spectrum Garden would be the fifth copy.
   Both have `///` docs, an API-baseline update, a README row and their own tests (`CellGridPairsBetweenTests`,
   `DialTurnTests`). The earlier four games keep their own move types (research S2: their stored witness files and
   pins encode their own keys).
2. **Spectrum Garden's pure kernel `SpectrumGardenCore`** in `Packages/ExperiencesRound03`, modelled on
   `NeonMosaicRouteCore`:
   - a versioned integer level (size, lamps, flowers, lamp hues, pinned lamps, bloom hues, pattern, panes, budget,
     impossible flag) with canonical encoding (`CanonicalJSON`) and fingerprint;
   - the setting (a hue per lamp), the mix of each flower over its panes with `HueStep.adding`, the readout with
     `HueGlyph`, the judgement (`mismatched` with closed and stray flowers) and a sound prefix form over the turnable
     lamps in row-major order;
   - normalized actions with typed rejections and cues, play with undo, redo and an undoable restart;
   - a `PuzzleRules` conformance (Move = `DialTurn`), the readout hash and the judgement digest over reachable
     settings (`ReachableDigest`).

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes once the owner's Developer Tools step is done. `SpectrumGarden` joins CI round-three host group c
(research S7).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `CellGrid` (`init?(rows:columns:)`, `neighbours(of:)` in the order east, south, west, north,
    `index(row:column:)`, `row(of:)`, `column(of:)`, `contains(_:)`, `pairs`), `CellPair`, `HueStep` (`init?(_:)`,
    `adding(_:)`, `glyph`, `name`), `HueGlyph`, `RingTurns.stepped(_:direction:count:)` and
    `distance(from:to:count:)`, `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)`, and the
    new `CellGrid.pairs(between:and:)` and `DialTurn`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)` and `canonicalInteger`,
    `SnapshotHistory`, `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`,
    `ProductSearch.run(domainSizes:budget:keepLimit:violated:onSolution:)` and
    `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the prefix form; the solver is
    R03-G13-02), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G13-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGardenCoreTests` and
    `swift test --package-path Packages/VisualCore --filter 'CellGridPairsBetweenTests|DialTurnTests'`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    SpectrumGardenCoreTests`, and `Packages/VisualCore` (scheme `VisualCore-Package`,
    `VisualCoreMathTests/CellGridPairsBetweenTests` and `VisualCoreMathTests/DialTurnTests`). They need the owner's
    Developer Tools step of 2026-12-22 (docs/release/owner-devtools-blocked-2026-12-22.md); until then they are held,
    not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement sums at most 4 panes for each of at most 35 flowers; the digest visits at most
  4,096 settings. Measured on the host, not asserted; each test class under 30 s.
- **Constraints:** integers only; the game target uses Foundation only for `Data`; the shared files import nothing
  beyond their module; no rendering dependency.
- **Scale/Scope:** 2 new shared source files, 2 shared test files; 4 game source files and 5 game test files (plus a
  shared test-fixture file); Package.swift, ci.yml filter, API baseline, READMEs.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `CellGrid.pairs(between:and:)` and `DialTurn` name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Pair, turn and independent mix tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every bed, hue (with glyph), mark and pane is text-describable. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the mix sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G13. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  CellGrid (existing)                                               extended (CellGrid+Pairs.swift)
      ── pairs(between a: Set<Int>, and b: Set<Int>) → [CellPair]   pairs with one cell in a and the other in b
  DialTurn                                                          new (DialTurn.swift)
      ── control: Int, direction: Int (±1); init?(control:direction:) refuses other directions
  HueStep, HueGlyph, RingTurns, StableHash, ReachableDigest (existing)
VisualCoreSimulation: CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch (existing)

SpectrumGardenCore
  SpectrumGardenLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint ── validate → SpectrumGardenError
      paneList: [CellPair] = grid.pairs(between: lamps, and: flowers)
  GardenSetting (a hue per lamp, in lamp order)
  SpectrumGardenLight
      mix(level, setting, flower:) → Int?                   Σ (lamp hue + pane) mod 12 via HueStep.adding
      blooms(level, setting) → [Int]                         flowers whose mix equals their bloom hue
      readout(level, setting) → GardenReadout                beds, lamps, flowers (mix, bloom, marked, open), panes
      judge(level, setting) → GardenJudgement                solved | mismatched(closed:stray:) | impossible
      firstViolation(level, prefix:) → Int?                 0 marked flower closed, 1 unmarked flower open
      variables(level), domainSize                           turnable lamps row-major; 12 hues each
      turns(level) / turned(level, setting, turn) → GardenSetting?
      readoutHash(level, setting), judgementDigest(level)    ReachableDigest, nil above 4,096 settings
      bedID(level, bed) / bed(level, id:)                    r<row>c<column>, canonical only
      describe(level, setting, bed:)
  SpectrumGardenPlay (state, SnapshotHistory) ── apply(SpectrumGardenAction) → Result<Outcome, ActionRejected>
  SpectrumGardenPuzzle: PuzzleRules (State = GardenSetting, Move = DialTurn)
```

Package dependency graph: `SpectrumGardenCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G13-10; no XcodeGen change here (the products join `project.yml` at R03-G13-10). Context lifecycle:
none (no GL). CPU renderer isolation: later renderers read `readout(...)` and `judge(...)`; nothing reads pixels or
frame times. The Swift/GLSL boundary is first drawn in R03-G13-04 (snapshots) and R03-G13-05 (the program); this
feature has no GLSL. Device automation: none here; the device rows come at R03-G13-10 and run only after
ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/CellGrid+Pairs.swift                                new (agent A)
Packages/VisualCore/Sources/VisualCoreMath/DialTurn.swift                                      new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/CellGridPairsBetweenTests.swift                  new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/DialTurnTests.swift                              new (agent A)
docs/api/visualcore-public-api.txt                                                             update (lead, --update)
Packages/VisualCore/README.md                                                                  modify (lead)
Packages/ExperiencesRound03/Package.swift                                                      modify (lead)
.github/workflows/ci.yml                                                                       modify (lead)
Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenLevel.swift                      new (agent B)
Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenLight.swift                      new (agent B)
Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenPlay.swift                       new (agent C)
Packages/ExperiencesRound03/SpectrumGarden/Core/SpectrumGardenPuzzle.swift                     new (agent C)
Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenTestFixtures.swift          new (agent B)
Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenLevelTests.swift            new (agent B)
Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenLightTests.swift            new (agent B)
Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenPlayTests.swift             new (agent C)
Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenPuzzleTests.swift           new (agent C)
Packages/ExperiencesRound03/SpectrumGarden/CoreTests/SpectrumGardenCounterexampleTests.swift   new (agent D)
README.md, docs/automatedtesting.md                                                            modify (lead)
```

The pair filter goes into its own file as an extension, so `CellGrid.swift` keeps one writer and its existing users are
untouched. Interfaces: [contracts/spectrum-garden-core.md](contracts/spectrum-garden-core.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, size (rows and columns 2 … 6), beds (lamps and flowers each sorted, distinct,
  inside, at least one, disjoint), isolated (every lamp and every flower has a pane), hue (one per lamp, 0 … 11),
  pinned (sorted, distinct lamps), bloom (one per flower, 0 … 11), pattern (sorted, distinct flowers, at least one),
  pane (one transfer 0 … 11 per pair of `grid.pairs(between: lamps, and: flowers)`), budget (1 … 60), arrangements
  (1 … 5 turnable lamps), startSolved (the start setting does not solve). The first bad value throws
  `SpectrumGardenError` with an `r3-g13.*` reason code; decoding adds `encoding` for unreadable or non-canonical
  bytes.
- **Arithmetic:** hues are `HueStep` values; each pane is added with `HueStep.adding`, and the flower's terms are
  summed by repeated `adding` of the next term's raw value, so every intermediate stays in 0 … 11. Dial steps use
  `RingTurns.stepped(_:direction:count: 12)`.
- **Exactness:** beds, hues and moves are integers; no tolerance anywhere.
- **Prefix soundness:** variables are the turnable lamps in row-major order, each with domain 0 … 11 (the hue itself).
  A flower is judged by the prefix only when all its lamps are decided (pinned or in the prefix). Constraint 0 refutes a
  prefix with a decided marked flower that does not bloom; constraint 1 one with a decided unmarked flower that blooms;
  `firstViolation` reports the smaller. Every judged flower depends only on decided lamps, so any completion repeats
  the refutation, and no prefix that can be completed into a solution is refuted. The independent model checked this
  on 2026-12-22 over every partial setting: the fixture's 1,885 prefixes (1,870 refuted, none unsoundly), and 157
  prefixes each for the three counterexamples (144, 144 and 132 refuted). `ProductSearch` over the fixture does 169
  units of work (154 dead ends on constraint 0) and finds the one solution [1, 0, 7]; over counterexample 1, 157 units
  and none (144 dead ends on constraint 0); counterexample 2, 157 and none (132 on constraint 0, 12 on constraint 1);
  counterexample 3, 157 and 12 solutions. The tests repeat the brute-force comparison.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGardenCoreTests` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter 'CellGridPairsBetweenTests\|DialTurnTests'` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `math-27`, `math-26` | The VisualCore package simulator run of both shared test classes (held likewise) |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory |
| `baseline-host` | VisualCore host tests |
| `ci-mirror` | The round-three group c filter with `SpectrumGarden` added, run with `swift test` (research S7) |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal` (one solving setting among the 1,728 reachable); the fixture's
shortest witness is 5 steps, reached by 10 shortest sequences; `PuzzleValidator` saturates its path and solved-state
counts at 2, so it reports shortest 5, one solved state and 2 shortest paths (the tests count the 10 themselves).
`SpectrumGardenError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g13-fx-small`, the three
counterexamples and six more levels for the round-trip pins). The mixes, judgements and counts are predicted by the
independent Python model (research S6); the fingerprints, readout hash and judgement digest are predicted by it before
the first build from the canonical encoding of the contract, pinned after two agreeing host runs and cross-checked by
an independent evaluation in the tests (a plain-loop mix written separately from the kernel, every setting of each
counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target, `CellGrid.pairs(between:and:)` and `DialTurn` are additive; nothing else calls
them.

## Parallel work and ownership

- **Agent A:** `CellGrid+Pairs.swift`, `DialTurn.swift` and their tests.
- **Agent B:** Level, Light, the shared test fixtures and the level and light tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, ci.yml, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents
  draft in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 36 beds (lamp, flower, hue, bloom and pinned lists of at most 36 integers, at
most 60 panes); a readout holds 36 bed entries and 60 panes; a judgement digest holds at most 4,096 settings of at
most 35 integers (under 2 MB).

## Pre-mortem: chromatic-logic visual complexity

*Failure imagined:* the later renderer lets every lamp's light tube glow into the flower beds, mixes the colours of
the tubes the way paint or screen light mixes (red plus green looks yellow), adds a bloom glow and petals that open
gradually as the mix "gets close". Players see a flower that looks almost right and are told it is closed; two flowers
one hue step apart look identical under glow; a stray flower that blooms when it should stay dark looks like a reward;
and players with colour-vision differences cannot read a mix at all. *Causes guarded against here:* the truth is the
integer mix per flower, a sum on the hue ring, never a blend of display colours; a flower is open or closed with no
"close"; the judgement names the closed and the stray flowers; every hue has a `HueGlyph`, every flower's mark is a
symbol, and every value is text-describable. *Residual risk:* the renderer (R03-G13-04/05) must draw each mix's
glyph, open only the CPU's blooming flowers, draw a stray flower with a distinct failure mark, and keep adjacent hues
apart in lightness as well as hue; that is checked there with CPU state masks and screenshots.

## Complexity Tracking

None: a new target in an existing package, one new shared type and one shared extension, no constitution deviation.
