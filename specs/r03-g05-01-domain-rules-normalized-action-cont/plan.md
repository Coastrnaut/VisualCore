# Implementation Plan: R03-G05-01 — Color Alchemy Spires: domain rules and normalized action contract

**Branch**: `r03-g05-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds one shared, game-free piece to `VisualCoreMath`, adopts it in the one committed game that holds the
same lines, and adds Color Alchemy Spires' pure rule kernel (owner ruling 2026-12-03; spec FR-R03G0501-004, 005;
clarification 1).

1. **Shared piece in `VisualCoreMath`:** `CellGrid`, a rectangular grid of cells indexed row-major with row 0 at the
   north edge. It gives the index of a row and column, the row and column of an index, the bounds check, the
   4-neighbours of a cell (east, south, west, north), the cells of a row (west to east) and of a column (north to
   south), and the orthogonal neighbour pairs (row-major, east before south) as `CellPair`. It has `///` docs, an
   API-baseline update, a README row and its own `CellGridTests`.
2. **Adoption, every pin unchanged:** Colorfall Canyons (R02-G05) holds the 4-neighbour rule twice, word for word:
   `ColorfallCanyonsLevel.neighbours(of:)` (public) and `ColorfallCanyonsGenerator.Draft.neighbours(of:)` (internal).
   Both become one-line forwarders to `CellGrid`. The public method keeps its signature, so its four callers (Flow,
   Solver, Generator, tests) are untouched.
3. **Color Alchemy Spires' pure kernel `ColorAlchemySpiresCore`** in `Packages/ExperiencesRound03`, modelled on
   `PrismSymphonyCore` and `HarmonicArchipelagoCore`:
   - a versioned integer level (board, cells, heights, tray, beams, budget, hold) with canonical encoding and
     fingerprint;
   - the beam trace on `HueStep.adding`, the same-height exclusion over `CellGrid.pairs`, and the judgement with one
     reported reason;
   - normalized actions with typed rejections and cues, play with undo, redo and restart;
   - a `PuzzleRules` conformance, the trace hash and the judgement digest over reachable boards.

Host tests run on macOS; simulator package tests prove the fingerprints, the trace hash and the judgement digest on both
runtimes. The `round03-host-tests` CI job runs `Packages/ExperiencesRound03` without a filter, so the new target needs
no workflow change. Colorfall Canyons' Core tests already run in the round-two host job (its filter names
`ColorfallCanyons`) and in the `ColorfallCanyonsRegression` step; the VisualCore host job runs `VisualCoreMathTests`.

Spec correction made at plan time: the spec named Colorfall Canyons R02-G14; the catalogue's id is
`r02-g05.colorfall-canyons`, so both mentions now read R02-G05.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `HueStep` (`init?(_:)`, `init(wrapping:)`, `adding(_:)`, `difference(to:)`, `glyph`, `name`),
    `HueGlyph`, `StableHash.sha256Hex`, and the new `CellGrid` and `CellPair`.
  - VisualCoreSimulation: `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G05-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresCoreTests`,
    `swift test --package-path Packages/ExperiencesRound02 --filter ColorfallCanyons` and
    `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    ColorAlchemySpiresCoreTests`; the same for `Packages/ExperiencesRound02` (scheme `ExperiencesRound02-Package`,
    `ColorfallCanyonsCoreTests`); and `Packages/VisualCore` (scheme `VisualCore-Package`,
    `VisualCoreMathTests/CellGridTests`).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement traces at most 12 beams over 6 cells and checks 60 pairs at 3 heights; the
  digest visits at most 4,096 boards. Measured on the host, not asserted; each test class under 30 s.
- **Constraints:** integers only; the game target uses Foundation only for `Data` and `JSONEncoder`/`JSONDecoder`;
  `CellGrid` imports nothing beyond its module; no app target, no rendering dependency.
- **Scale/Scope:** 1 shared source and 1 shared test file; 2 adopted files; 4 game source files and 4 game test files;
  Package.swift, API baseline, README and contract rows.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `CellGrid` and `CellPair` name no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Independent evaluation and brute-force pair tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; Colorfall pins kept. | PASS |
| VII Native, accessible UI | No UI; every stack and hue is text-describable (`HueStep.name`, `HueGlyph.text`). | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the judge sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G05. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  CellGrid(rows ≥ 1, columns ≥ 1)  cell = row · columns + column, row 0 north
      ── index(row:column:) → Int?, row(of:), column(of:), contains(_:)
      ── neighbours(of:) → [Int]  east, south, west, north (in-grid only)
      ── rowCells(_:) west → east, columnCells(_:) north → south
      ── pairs → [CellPair]  row-major; each cell with east, then south
  HueStep.adding, HueGlyph, StableHash                (existing)

ColorAlchemySpiresCore
  ColorAlchemySpiresLevel (schema 1) ── encode/decode, fingerprint (StableHash) ── validate → ColorAlchemySpiresError
  SpireStacks (every cell's stack, bottom to top; rocks empty; fixed spires as stored)
  ColorAlchemySpiresField
      trace(level, stacks, beam) → [HueStep]   hue after each cell of the beam's line, in travel order
      conflicts(level, stacks) → [SpireConflict]  CellGrid.pairs, heights 0 … h−1, equal kind (transfers distinct)
      judge(level, stacks) → SpireJudgement (arrivals, matches, conflicts, reason: wrongHue(beam) else conflict)
      traceHash(level, stacks), judgementDigest(level) (BFS over puzzle moves, nil above 4,096 boards)
  ColorAlchemySpiresPlay (state, undo/redo snapshots) ── apply(ColorAlchemySpiresAction) → Result<State, ActionRejected>
  ColorAlchemySpiresPuzzle: PuzzleRules (State = SpireStacks, Move = place(cell, kind) | lift(cell))

ColorfallCanyonsCore (adoption)  Level.neighbours(of:) and Generator.Draft.neighbours(of:) → CellGrid.neighbours(of:)
```

Package dependency graph: `ColorAlchemySpiresCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app
links nothing until R03-G05-10; no XcodeGen change. Context lifecycle: none (no GL). CPU renderer isolation: later
renderers read `trace(...)` and `judge(...)`; nothing reads pixels or frame times. The Swift/GLSL boundary is first
drawn in R03-G05-04 (snapshots) and R03-G05-05 (the shader program `ColorAlchemySpiresScene`); this feature has no
GLSL.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/CellGrid.swift                                       new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/CellGridTests.swift                               new (agent A)
Packages/ExperiencesRound02/ColorfallCanyons/Core/ColorfallCanyonsLevel.swift                   modify (agent D)
Packages/ExperiencesRound02/ColorfallCanyons/Core/ColorfallCanyonsGenerator.swift               modify (agent D)
docs/api/visualcore-public-api.txt                                                              update (lead, --update)
Packages/VisualCore/README.md                                                                   modify (lead)
Packages/ExperiencesRound03/Package.swift                                                       modify (lead)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresLevel.swift               new (agent B)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresField.swift               new (agent B)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresPlay.swift                new (agent C)
Packages/ExperiencesRound03/ColorAlchemySpires/Core/ColorAlchemySpiresPuzzle.swift              new (agent C)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresLevelTests.swift     new (agent B)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresFieldTests.swift     new (agent B)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresPlayTests.swift      new (agent C)
Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests/ColorAlchemySpiresPuzzleTests.swift    new (agent C)
README.md, docs/automatedtesting.md                                                             modify (lead)
```

Interfaces: [contracts/color-alchemy-spires-core.md](contracts/color-alchemy-spires-core.md), which also names
`CellGrid` and `CellPair` for the documented-API check. Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** schema, id, size (rows, columns), heights, tray, cells (count, kind, stack height, kinds in the
  tray), tray counts against the starting stacks, beams (axis, index, height, hues, one per line and height), fixed
  conflicts, budget, hold, the start not already solved. The first bad value throws `ColorAlchemySpiresError` with an
  `r3-g05.*` reason code.
- **Arithmetic:** hues are `HueStep` values; every turn is `adding(HueStep(wrapping: δ))`; δ of 11 is a turn of −1.
  No other modulo appears in the game.
- **Indices:** every cell index comes from `CellGrid`, which refuses out-of-range rows, columns and cells (nil or
  empty), so the judge never traps on a loaded level.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresCoreTests` |
| `host-adopter` | `swift test --package-path Packages/ExperiencesRound02 --filter ColorfallCanyons` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime |
| `adopter-27`, `adopter-26` | The Colorfall Canyons Core simulator runs (every pin unchanged) |
| `math-27`, `math-26` | The VisualCore package simulator run of `CellGridTests` |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory (shared docs: `api`) |
| `package-delta` | `check_package_manifest.py` for Colorfall Canyons when it has a manifest (none exists today) |
| `baseline-host` | VisualCore host tests |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone) |
| `docs` | The documentation validator |

Deterministic fixture format: fixed levels written in Swift. The fingerprints, trace hash and judgement digest are
pinned after two agreeing host runs. They are cross-checked by an independent evaluation in the tests: every beam
re-traced cell by cell with `(h + δ) % 12` on plain integers, and every conflict re-found by brute force over all cell
pairs at Manhattan distance 1. Device automation: none.

## Rollback

Revert the commits. The game target is additive. The Colorfall adoption is behaviour-preserving, and its pins prove it;
reverting it restores the two local copies.

## Parallel work and ownership

- **Agent A:** `CellGrid.swift` and `CellGridTests.swift`.
- **Agent B:** Level, Field and their tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the Colorfall Canyons adoption (two files), coded against A's contract; no test edits.
- **The lead:** Package.swift, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents draft
  in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a board holds at most 36 stacks of 3 discs; the digest holds at most 4,096 boards (under 1 MB).

## Pre-mortem: chromatic-logic visual complexity

*Failure imagined:* the later renderer draws the beams as glowing tubes that blend where a row and a column beam cross a
spire, and tints each glass disc with a gradient. Near-similar hues (one ring step apart) look the same on some
displays, and the blended crossing shows a colour no beam carries. Players see a "right" colour on a beam the kernel
judges wrong. *Causes guarded against here:* the truth is a ring step per beam per cell; beams never mix; every hue has
its colour-free glyph and name; the judgement names the first wrong beam and the first conflicting pair. *Residual
risk:* the renderer (R03-G05-04/05) must draw each beam's own hue after each cell, keep crossings unblended and show
glyphs; that is checked there with CPU coverage masks and screenshots.

## Complexity Tracking

None: a new target in an existing package and one shared file, no constitution deviation. The adoption changes no
behaviour.

## Analysis amendments (`/speckit-analyze`, 2026-12-04)

- A1 (MEDIUM, spec §US2 and §Invalid action, data model, contract, task T-R03G0501-011):
  - *Finding.* The data model and contract had both `unknownControl` and `cellOutOfRange` for a cell outside the
    board, and the cue list gave the two different cues. Prism Symphony, the model, reports an index outside the
    level as `unknownControl`.
  - *Fix.* `cellOutOfRange` is dropped: a cell outside the board is `unknownControl` with cue `shakeSpire`, at the
    "control id" step of FR-R03G0501-008. The script covers cells −1 and the cell count.
- A2 (LOW, spec §Impossible states): "an encoding whose fingerprint differs from its content" assumed a stored
  fingerprint; the level stores none. It now reads: decoding accepts only canonical bytes (`r3-g05.encoding`), as
  T-R03G0501-007 tests.
- Checked and consistent:
  - **Signatures:** `PuzzleRules` (`rulesID`, `moves(in:)`, `apply(_:to:) -> State?`, `isSolved`; `State` and
    `Move` `Hashable & Codable & Sendable`), `PuzzleValidator.certify(_:rules:) -> PuzzleCertificate` with
    `verdict` and `shortest: Int?`, `PuzzleLevel` (`rulesID`, `start`, `solution`), `HueStep.init?(_:)` and
    `init(wrapping:)`, `StableHash.sha256Hex`, and `ColorfallCanyonsLevel.neighbours(of:)` with its generator copy
    (identical bodies) match the contract and research D2.
  - **Paths and CI:** `Packages/ExperiencesRound03/Package.swift` declares one library per Core; ci.yml line 307 runs
    `swift test --package-path Packages/ExperiencesRound03` unfiltered; line 97 runs the whole VisualCore package;
    the round-two filter (line 114) names `ColorfallCanyons`.
  - **Coverage:** 12 of 12 requirements and 8 of 8 success criteria have tasks; every task maps to a story or a
    requirement; no constitution conflict.
- Not applicable to this feature (pure logic): GLES shader version, texture and mesh memory, thread affinity, bundle
  and device identity. The game identity is the catalogue's `r03-g05.color-alchemy-spires`, premium.
- **Unique gameplay mechanic:** stacked glass discs on a grid, where each beam is turned only by the disc at its own
  height, under a same-height neighbour exclusion and a limited tray. No other catalogue game layers beams by height.
- **Shader signature:** the program `ColorAlchemySpiresScene` with `uTime`, `uSeed`, `uCamera`, `uQuality`,
  `uReduceMotion` and `uPaletteMode`, fixed in R03-G05-05; this feature has no GLSL.

Stale assumptions to verify before execution:
- No type named `CellGrid` or `CellPair` exists in `Packages` (checked 2026-12-04).
- The two Colorfall Canyons neighbour bodies are still identical.
- `Packages/VisualCore` is unchanged since 184e7ce0f when T-R03G0501-001 runs.
