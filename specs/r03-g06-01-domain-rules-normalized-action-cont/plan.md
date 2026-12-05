# Implementation Plan: R03-G06-01 — Gradient Locksmith: domain rules and normalized action contract

**Branch**: `r03-g06-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-05 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds one shared, game-free piece to `VisualCoreMath`, adopts it in the one committed game that holds the
same lines, and adds Gradient Locksmith's pure rule kernel (owner ruling 2026-12-03; spec FR-R03G0601-004, 005;
clarifications 1 and 5).

1. **Shared piece in `VisualCoreMath`:** `DriveTree`, a forest of nodes in which every node either is a root or
   follows one parent with a smaller index and a sign ±1. It gives each node's root, its depth (links to the root),
   its sign relative to the root (the product of the signs along the chain), the followers of a node (every node whose
   chain passes through it, ascending), and the offsets after a node is turned by t steps (the node by t, each follower
   by its relative sign times t, each modulo its own ring size). It has `///` docs, an API-baseline update, a README
   row and its own `DriveTreeTests`.
2. **Adoption, every pin unchanged:** Moonlit Mechanism (R02-G14) holds the same chain walk in
   `MoonlitMechanismTrain.distance(_:_:)`, `direction(_:_:)` and `turned(_:phases:by:)`: gear 0 is the only root,
   every other gear meshes with a lower-index parent, and its direction is the parity of the depth, which is the
   relative sign of a tree whose every link has sign −1. The three public functions keep their signatures and become
   forwarders to a `DriveTree` built from the gears; their callers and tests are untouched.
3. **Gradient Locksmith's pure kernel `GradientLocksmithCore`** in `Packages/ExperiencesRound03`, modelled on
   `ColorAlchemySpiresCore`:
   - a versioned integer level (sectors, wheels with painting, kind, driver, sign and start, pins, budget, hold) with
     canonical encoding and fingerprint;
   - shown hues, turns with gear propagation through `DriveTree`, pins on `HueStep.adding`, the radial exclusion over
     the south pairs of `CellGrid.pairs`, and the judgement with one reported reason and a prefix form;
   - normalized actions with typed rejections and cues, play with undo, redo and restart;
   - a `PuzzleRules` conformance, the readout hash and the judgement digest over reachable boards.

Host tests run on macOS; simulator package tests prove the fingerprints, the readout hash and the judgement digest on
both runtimes. The `round03-host-tests` CI job runs `Packages/ExperiencesRound03` without a filter (ci.yml), so the
new target needs no workflow change. Moonlit Mechanism's tests already run in the round-two host job (its filter names
`MoonlitMechanism`) and in the `MoonlitMechanismRegression` step; the VisualCore host job runs `VisualCoreMathTests`.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `HueStep` (`init?(_:)`, `init(wrapping:)`, `adding(_:)`, `difference(to:)`, `glyph`, `name`),
    `HueGlyph`, `CellGrid` and `CellPair`, `RingTurns.distance(from:to:count:)` and `plan(from:to:count:)`,
    `StableHash.sha256Hex`, and the new `DriveTree`.
  - VisualCoreSimulation: `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator`, `ProductSearch.run(domainSizes:budget:
    keepLimit:violated:onSolution:)` (used by the tests to prove the prefix form; the solver is R03-G06-02),
    `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G06-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithCoreTests`,
    `swift test --package-path Packages/ExperiencesRound02 --filter MoonlitMechanism` and
    `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    GradientLocksmithCoreTests`; the same for `Packages/ExperiencesRound02` (scheme `ExperiencesRound02-Package`,
    `MoonlitMechanismCoreTests`); and `Packages/VisualCore` (scheme `VisualCore-Package`,
    `VisualCoreMathTests/DriveTreeTests`).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** one judgement reads at most 6 × 12 hues and checks at most 60 seam places; a turn touches at
  most 6 offsets; the digest visits at most 4,096 boards. Measured on the host, not asserted; each test class under
  30 s.
- **Constraints:** integers only; the game target uses Foundation only for `Data` and `JSONEncoder`/`JSONDecoder`;
  `DriveTree` imports nothing beyond its module; no app target, no rendering dependency.
- **Scale/Scope:** 1 shared source and 1 shared test file; 1 adopted file; 4 game source files and 5 game test files;
  Package.swift, API baseline, README and contract rows.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `DriveTree` names no game; baseline updated. | PASS |
| II-a Preserve the reference | Untouched; the reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Brute-force chain walks and independent judgement tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; Moonlit Mechanism's pins kept. | PASS |
| VII Native, accessible UI | No UI; every wheel, pin and hue is text-describable (`HueStep.name`, `HueGlyph.text`). | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the judge sees only checked levels. | PASS |
| X Licensing and provenance | Original rules from the archived design. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G06. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (shared, game-free)
  DriveTree(parents: [Int?], signs: [Int])   parent < index; sign ±1 (roots +1); at most 64 nodes
      ── root(of:), depth(of:), sign(of:)  (product of the link signs to the root)
      ── followers(of:) → [Int]  every node whose chain passes through it, ascending
      ── turned(_ offsets:, node:, by:, moduli:) → [Int]  node by t, follower f by sign(f)·sign(node)·t, mod moduli[f]
  CellGrid, CellPair, HueStep, HueGlyph, RingTurns, StableHash      (existing)

GradientLocksmithCore
  GradientLocksmithLevel (schema 1) ── encode/decode, fingerprint ── validate → GradientLocksmithError
      grid: CellGrid(rows: W, columns: S)   drives: DriveTree (free and fixed wheels are roots; geared → driver)
  LockOffsets (every wheel's offset, wheel 0 always 0)
  GradientLocksmithLock
      shown(level, offsets, wheel, spoke) → HueStep     hues[w][(p − r_w) mod S]
      turned(level, offsets, wheel, by: ±1) → LockOffsets   DriveTree.turned with moduli S
      judge(level, offsets) → LockJudgement (pins, conflicts, reason: pinUnmet(seam, spoke) else conflict(seam, spoke))
      firstViolation(level, offsets, throughWheel: k) → LockViolation?   prefix form (wheels 0 … k); its integer
          `constraint` (pin i → i, seam place (s, p) → pins + s · S + p) is ProductSearch's violated index
      prefixOffsets(level, free: values) → (offsets, wheel k)   a search prefix (free wheels in order) as offsets
      readoutHash(level, offsets), judgementDigest(level) (BFS over puzzle moves, nil above 4,096 boards)
  GradientLocksmithPlay (state, undo/redo snapshots) ── apply(GradientLocksmithAction) → Result<State, ActionRejected>
  GradientLocksmithPuzzle: PuzzleRules (State = LockOffsets, Move = turn(wheel, ±1) for free wheels)

MoonlitMechanismCore (adoption)  Train.distance / direction / turned → DriveTree(depth, sign, turned)
```

Package dependency graph: `GradientLocksmithCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app
links nothing until R03-G06-10; no XcodeGen change. Context lifecycle: none (no GL). CPU renderer isolation: later
renderers read `shown(...)` and `judge(...)`; nothing reads pixels or frame times. The Swift/GLSL boundary is first
drawn in R03-G06-04 (snapshots) and R03-G06-05 (the shader program `GradientLocksmithScene`); this feature has no
GLSL.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/DriveTree.swift                                      new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/DriveTreeTests.swift                              new (agent A)
Packages/ExperiencesRound02/MoonlitMechanism/Core/MoonlitMechanismMechanics.swift               modify (agent D)
docs/api/visualcore-public-api.txt                                                              update (lead, --update)
Packages/VisualCore/README.md                                                                   modify (lead)
Packages/ExperiencesRound03/Package.swift                                                       modify (lead)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithLevel.swift                 new (agent B)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithLock.swift                  new (agent B)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPlay.swift                  new (agent C)
Packages/ExperiencesRound03/GradientLocksmith/Core/GradientLocksmithPuzzle.swift                new (agent C)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithLevelTests.swift       new (agent B)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithLockTests.swift        new (agent B)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithPlayTests.swift        new (agent C)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithPuzzleTests.swift      new (agent C)
Packages/ExperiencesRound03/GradientLocksmith/CoreTests/GradientLocksmithCounterexampleTests.swift  new (agent E)
README.md, docs/automatedtesting.md                                                             modify (lead)
```

Interfaces: [contracts/gradient-locksmith-core.md](contracts/gradient-locksmith-core.md), which also names
`DriveTree` for the documented-API check. Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** schema, id, sectors, wheel count, each wheel in order (painting length, hues, neighbouring
  sectors, aperiodicity, kind, driver and sign, start), the core fixed, at least one free wheel, the drive tree (a
  driver nearer the core, never fixed, chains of at most 4 links), pins (count, seam, spoke, δ, order, one per place),
  fixed seams (an unmet pin or a conflict between two fixed wheels), budget, hold, the start not already solved. The
  first bad value throws `GradientLocksmithError` with an `r3-g06.*` reason code.
- **Arithmetic:** hues are `HueStep` values; a pin's demand is `inner.adding(HueStep(wrapping: δ))`; offsets are
  reduced by `DriveTree.turned` into 0 … S − 1. No other modulo appears in the game except the sector index
  `(p − r_w) mod S`, written once in `shown`.
- **Indices:** every seam place comes from `CellGrid.pairs` (south pairs only); every wheel and spoke index is checked
  by the level before the judge sees it, so the judge never traps on a loaded level.
- **Rejected actions** return before any mutation.

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithCoreTests` |
| `host-adopter` | `swift test --package-path Packages/ExperiencesRound02 --filter MoonlitMechanism` |
| `host-math` | `swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime |
| `adopter-27`, `adopter-26` | The Moonlit Mechanism Core simulator runs (every pin unchanged) |
| `math-27`, `math-26` | The VisualCore package simulator run of `DriveTreeTests` |
| `api` | `python3 scripts/check_public_api.py` (after `--update`) |
| `documented-api` | `check_documented_api.py --sources` the game directory (shared docs: `api`) |
| `package-delta` | `check_package_manifest.py` for Moonlit Mechanism when it has a manifest (none exists today) |
| `baseline-host` | VisualCore host tests |
| `reference-1`, `reference-2` | The reference regression in two chunks |
| `script-tests` | The repository script tests (alone) |
| `docs` | The documentation validator |

Certification: `PuzzleLevel` uniqueness `.goal` (one open setting), not `.solution`: the fixture's 3-move witness has
three orderings and counterexample 3 opens turning either way, so a unique move sequence cannot be promised.
`GradientLocksmithError` conforms to `ReasonCodedError`; `StableHash.sha256Hex` takes `[UInt8]` of the canonical data.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g06-fx-small` and the three
counterexamples of the spec). The fingerprints, readout hash and judgement digest are pinned after two agreeing host
runs. They are cross-checked by an independent evaluation in the tests: every shown hue re-read with plain integer
`((p − r) % S + S) % S`, every pin re-checked with `(inner + δ) % 12`, every conflict re-found over all wheel pairs at
radial distance 1, and every setting of each counterexample enumerated. Device automation: none.

## Rollback

Revert the commits. The game target is additive. The Moonlit Mechanism adoption is behaviour-preserving, and its pins
prove it; reverting it restores the local chain walk.

## Parallel work and ownership

- **Agent A:** `DriveTree.swift` and `DriveTreeTests.swift`.
- **Agent B:** Level, Lock and their tests, coded against A's contract.
- **Agent C:** Play, Puzzle and their tests, coded against A's and B's contract.
- **Agent D:** the Moonlit Mechanism adoption (one file), coded against A's contract; no test edits.
- **Agent E:** the counterexample, fixture and digest tests, coded against B's and C's contract.
- **The lead:** Package.swift, API baseline, READMEs, documents, installation, runs, ticks and commits. Agents draft
  in a scratchpad copy and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a lock holds at most 6 × 12 hues and 6 offsets; the digest holds at most 4,096 boards (under 1 MB).

## Pre-mortem: chromatic-logic visual complexity

*Failure imagined:* the later renderer draws iridescent tori whose thin-film shading shifts each sector's colour with
the view angle, and the seam light tubes glow in a blend of the two wheels' colours. Near-similar hues (one ring step
apart) look alike under the sheen, a pin's notch glows when its relation is only one step off, and a conflicting seam
place reads as "matched" because the glow is pleasant. Players believe the lock should open when the kernel says
`conflict(seam, spoke)`. *Causes guarded against here:* the truth is an integer relation per seam place; colours never
mix; every hue has its colour-free glyph and name; the judgement names the first unmet pin and the first conflicting
seam place and lists every one. *Residual risk:* the renderer (R03-G06-04/05) must keep each sector's base hue
readable under the sheen, draw pin and conflict states as distinct marks rather than colour blends, and show glyphs;
that is checked there with CPU coverage masks and screenshots.

## Analysis amendments (`/speckit-analyze`, 2026-12-05)

- A1 (MEDIUM, FR-R03G0601-005, contract, research D5, T-R03G0601-009):
  - *Finding.* FR-R03G0601-005 requires shorter-way wheel distances from `RingTurns`, but no contract function used
    them, so the requirement had no consumer and no test.
  - *Fix.* `GradientLocksmithLock.describe(_:offsets:wheel:)` states the shorter-way turns from the wheel's start
    through `RingTurns.distance` and `plan`; T-R03G0601-009 tests it on every offset of S 3 … 12.
- A2 (MEDIUM, spec §Edge Cases "Accessibility", T-R03G0601-009): the text descriptions of pins and wheels were in the
  contract but no task tested them. T-R03G0601-009 now pins their wording with `HueStep.name` and glyph text.
- Checked and consistent:
  - **Signatures:** `HueStep.adding(_:)`, `init(wrapping:)`, `StableHash.sha256Hex(_: [UInt8])`, `CellGrid.pairs`,
    `RingTurns.distance(from:to:count:)` and `plan(from:to:count:)`, `ProductSearch.run(domainSizes:budget:keepLimit:
    violated:onSolution:)` with an `Int?` violated index (hence `LockViolation.constraint`), `RefutationChecker.verify`,
    `PuzzleUniqueness.goal`, and `MoonlitMechanismTrain.distance(_:_:)`, `direction(_:_:)` and
    `turned(_:phases:by:)` match the contract and research.
  - **Paths and CI:** `Packages/ExperiencesRound03/Package.swift` declares one library per Core; ci.yml's
    "ExperiencesRound03 host tests" step runs the package unfiltered; the round-two filter names `MoonlitMechanism`
    and a separate step runs `MoonlitMechanismRegression`; `MoonlitMechanismCoreTests` is the round-two test target;
    `check_documented_api.py`, `check_package_manifest.py` and `validate_docs.py` exist.
  - **Names:** reasons `levelEnded`, `staleTick`, `unknownControl`, `fixedWheel`, `gearedWheel`, `badDirection`,
    `budgetExhausted`, `nothingToUndo`, `nothingToRedo`; cues `shakeWheel`, `lockWheel`, `showDriver`, `flashBudget`,
    `none`; `LockReason.pinUnmet` and `conflict`; `LockFailure.noMovesLeft` and `impossible`; hold 8 — the same in
    spec, data model, contract and tasks.
  - **Coverage:** 12 of 12 requirements and 8 of 8 success criteria have tasks; US2 has 4 and US3 2 acceptance
    scenarios, as the tasks cite; every task maps to a story or a requirement; no constitution conflict.
- Not applicable to this feature (pure logic): GLES shader version, texture and mesh memory, thread affinity, bundle
  and device identity. The game identity is the catalogue's `r03-g06.gradient-locksmith`, premium.

Stale assumptions to verify before execution:
- No type named `DriveTree` exists in `Packages` (checked 2026-12-05).
- Moonlit Mechanism's level still refuses every gear but gear 0 without a lower-index parent.
- `Packages/VisualCore` is unchanged since the X-R03-G05 follow-through when T-R03G0601-001 runs.

## Complexity Tracking

None: a new target in an existing package and one shared file, no constitution deviation. The adoption changes no
behaviour.
