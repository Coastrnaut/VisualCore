# Implementation Plan: R03-G25-01 — Geode Locksmith: domain rules and normalized action contract

**Branch**: `r03-g25-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds Geode Locksmith's pure rule kernel `GeodeLocksmithCore`, the twenty-fifth round-three core target
in `Packages/ExperiencesRound03`, modelled on `SnowflakeFoundryCore` (spec FR-R03G2501-001 … 012):

- a versioned integer level (ring count, crystal cells at turn 0, start turns, start cut, locked rings, the hidden
  key, budget, impossible flag) with canonical encoding (`CanonicalJSON`) and fingerprint;
- the geode (rings of axial hexagonal cells, sixth-turns about the core, the cut as one `HalfSpace`), the state
  (ring turns and cut), the readout (placed crystals per ring, the key), the judgement (`solved`, `missing`,
  `excess`, `impossible`) and its prefix-sound constraint form over the cut and the free rings;
- the edits (turn a free ring ±1, turn the cut ±1, shift the cut ±1), normalized actions with typed rejections and
  cues, play with undo, redo and an undoable restart;
- a `PuzzleRules` conformance (Move = `GeodeLocksmithEdit`), the readout hash and the judgement digest over every
  reachable state (`ReachableDigest`, at most 6³ · 6 · 7 = 9,072).

**One VisualCore lift (research S1).** The axial hexagonal cell — its text, row-major order, sixth-turn, distance
from the core, six directions and the ring of radius k — is written today inside `SnowflakeFoundryCore`
(`SnowflakeFoundryCell`, `SnowflakeFoundryMould.ring`) and Geode Locksmith would copy it. Under the owner's reuse
ruling of 2026-12-03 it is lifted into VisualCoreMath as `HexCell`; Snowflake Foundry's cell becomes a type alias of
it with unchanged behaviour (its 71 host tests and 22 pins re-run), and Geode Locksmith uses it directly. So the API
baseline is updated, the VisualCore host tests run once and the seven-step reference regression runs in two chunks
(the simulator chunk waits on the owner step). The cut's side is decided by the shared `HalfSpace` query
(`isStrictlyInside`, R03-G23-01); `RingTurns.wrapped` wraps turns and the normal. `GeodeLocksmith` joins CI
round-three host group c (research S8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `HalfSpace` (`init(a:b:c:d:) throws(PolytopeError)`) with
    `static isStrictlyInside(_ point: GridPoint, planes: [HalfSpace]) -> Bool` (`HalfSpace+Ray.swift`); `GridPoint`
    (`x`, `y`, `z` Int); `RingTurns.wrapped(_:count:)`; `StableHash.sha256Hex`;
    `ReachableDigest.sha256(from:limit:line:successors:)`; the new `HexCell` (contract §Shared).
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:violated:
    onSolution:)` and `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint
    form; the solver is R03-G25-03), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G25-08.
- **Testing:**
  - Host: `swift test --package-path Packages/VisualCore --filter HexCellTests`;
    `swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` and
    `--filter SnowflakeFoundryCoreTests` (the adopted alias).
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    GeodeLocksmithCoreTests`. They need the owner's Developer Tools step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md); until then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** a readout places at most 36 crystals and tests each against one half-plane; the digest
  judges at most 9,072 states. Measured on the host, not asserted; each test class under 30 s.
- **Constraints:** integers only; Foundation only for `Data`; no rendering dependency.
- **Scale/Scope:** one shared source and test file; 4 game source files, 5 game test files and a shared test-fixture
  file; the Snowflake alias; Package.swift, the API baseline, the ci.yml filter, README and the testing document.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | `HexCell` is game-free (no game name, no app type); game names start with `GeodeLocksmith`. | PASS |
| II-a Preserve the reference | VisualCore changes, so the seven-step reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Independent placement and judgement tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every cell, turn, cut and judgement is described by number and symbol. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; malformed states never trap. | PASS |
| X Licensing and provenance | Original rules from the archived design and its pitch. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G25. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (existing): RingTurns, StableHash, ReachableDigest, GridPoint, HalfSpace (+Ray: isStrictlyInside)
VisualCoreMath (new):      HexCell (q, r) text, <, rotated(by:), distance, directions, neighbours, ring(_:)
VisualCoreSimulation (existing): CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch

SnowflakeFoundryCore (existing): SnowflakeFoundryCell = HexCell (type alias; behaviour unchanged)

GeodeLocksmithCore
  GeodeLocksmithLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint, crystals(ring:), target, freeRings,
      startState ── validate → GeodeLocksmithError
  GeodeLocksmithState (turns, cutNormal, cutOffset), GeodeLocksmithEdit (turnRing / turnCut / shiftCut, ±1)
  GeodeLocksmithGeode
      normals                            (1,0) (1,1) (0,1) (−1,0) (−1,−1) (0,−1)
      cutPlane(normal, offset)           HalfSpace(a, b, c: 0, d: offset + 1)   (strict ⇔ ≤ offset on the lattice)
      onCutSide(state, cell)             HalfSpace.isStrictlyInside(GridPoint(x: q, y: r, z: 0), [cutPlane])
      placed(level, state, ring:)        the ring's crystals turned by its turn, row-major
      key / readout / judge / physicalJudge   solved | missing(cell) | excess(cell) | impossible
      firstViolation(level, prefix:)     cut, then free rings inside out: 0 missing, 1 excess
      domainSizes(level), state(level, values:)
      moves(level, state) / applied(level, state, edit)
      readoutHash(level, state), judgementDigest(level)   ReachableDigest, at most 9,072 states
      ringID / ring(id:)                                  g1 … gR; canonical only
      describe(level, state, cell:/ring:/cut)
  GeodeLocksmithPlay (state, edits, SnapshotHistory) ── apply(action) → Result<Outcome, ActionRejected>
  GeodeLocksmithPuzzle: PuzzleRules (State = GeodeLocksmithState, Move = GeodeLocksmithEdit)
```

Package dependency graph: `GeodeLocksmithCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G25-10; no XcodeGen change here (the products join `project.yml` at R03-G25-10). Context
lifecycle: none (no GL). CPU renderer isolation: later renderers read `readout(...)` (the rings become the nested
shells turned by their turns, the crystals the faceted points on them, the cut the cleavage plane, the key the
crystals it lays open) and `judge(...)`; nothing reads pixels or frame times. The Swift/GLSL boundary is first drawn
in R03-G25-04 (snapshots) and R03-G25-05 (the program); this feature has no GLSL. Device automation: none here; the
device rows come at R03-G25-10 and run only after ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/HexCell.swift                                       new (agent E)
Packages/VisualCore/Tests/VisualCoreMathTests/HexCellTests.swift                               new (agent E)
docs/api/visualcore-public-api.txt                                                             update (lead)
Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryLevel.swift                  modify (lead: alias)
Packages/ExperiencesRound03/Package.swift                                                      modify (lead)
.github/workflows/ci.yml                                                                       modify (lead)
Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithLevel.swift                      new (agent A)
Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithGeode.swift                      new (agent A)
Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPlay.swift                       new (agent B)
Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPuzzle.swift                     new (agent B)
Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithTestFixtures.swift          new (agent A)
Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithLevelTests.swift            new (agent A)
Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithGeodeTests.swift            new (agent C)
Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPlayTests.swift             new (agent B)
Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPuzzleTests.swift           new (agent D)
Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithCounterexampleTests.swift   new (agent D)
README.md, docs/automatedtesting.md                                                            modify (lead)
```

Interfaces: [contracts/geode-locksmith-core.md](contracts/geode-locksmith-core.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, rings, crystals, crystalCells, turns, cutNormal, cutOffset, locked, target,
  targetCells, budget, startSolved (data-model.md). The first bad value throws `GeodeLocksmithError` with an
  `r3-g25.*` reason code; decoding adds `encoding` for unreadable or non-canonical bytes.
- **Arithmetic:** cells lie within distance 3, so |q|, |r| ≤ 3; the cut plane has |a|, |b| ≤ 1 and |d + 1| ≤ 4, so
  every slack is below 10 in magnitude. `HexCell` documents its own range (|q|, |r| ≤ `Int.max / 4`). No float
  exists.
- **Termination:** a readout is one pass over at most 36 crystals; the digest and every search are bounded by 9,072
  states or the given budget.
- **Constraint soundness:** once the cut is fixed every cell's side is known, and a fixed ring's placed crystals are
  known, so a missing target cell (off the cut's side, or on a fixed ring without a crystal there) or an excess
  crystal (a fixed ring's crystal on the cut's side outside the target) stays so in every completion (research S4;
  checked by the model on every prefix of all ten levels, repeated by brute force in the tests).
- **Rejected actions** return before any mutation. Malformed states (wrong turn count, values outside their range)
  never trap in the read-only functions (contract §Malformed states).

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-math` | `swift test --package-path Packages/VisualCore --filter HexCellTests` |
| `api` | `python3 scripts/check_public_api.py` after `--update` (only the `HexCell` declarations) |
| `snowflake-core` | `swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` (alias) |
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `baseline-host` | `swift test --package-path Packages/VisualCore` once on the changed sources |
| `reference-1`, `reference-2` | The seven-step reference regression in two chunks (`release_check.py --only …`); reference-2 is a simulator run and waits on the owner step |
| `documented-api` | `check_documented_api.py --sources` the game directory and the new shared file |
| `ci-mirror` | The round-three group c filter with `GeodeLocksmith` added, run with `swift test` (research S8) |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |
| `catalog` | `python3 scripts/build_catalog.py --check`, last |

Certification: research S5. `GeodeLocksmithError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g25-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all; data-model.md). The keys, judgements and
counts are predicted by the independent Python model (research S7); the fingerprints, readout hashes and judgement
digests are predicted before the first build from the contract's canonical bytes, pinned after two agreeing host runs
and cross-checked by an independent evaluation in the tests (a placement and cut test written separately from the
kernel with plain integer arithmetic; every state of each counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target is additive; the `HexCell` lift is additive in VisualCore, and Snowflake
Foundry's alias can be reverted to its own struct without any pin changing.

## Parallel work and ownership

- **Agent E:** `HexCell.swift` and `HexCellTests.swift`, coded against contract §Shared.
- **Agent A:** Level, Geode, the shared test fixtures and the level tests, coded against the contract.
- **Agent B:** Play, Puzzle and the play tests.
- **Agent C:** the geode tests (the independent placement, cut, keys and judgements).
- **Agent D:** the puzzle, counterexample, fixture and digest tests.
- **The lead:** Package.swift, the Snowflake alias, the API baseline, ci.yml, README, documents, installation, runs,
  ticks and commits. Agents draft in the scratchpad and never build or commit. Nothing is installed while an evidence
  chain runs.

Memory budget: a level holds at most 36 crystals and 36 target cells; a readout holds at most 36 placed cells and a
key of at most 36 (under 5 KB); a judgement digest holds at most 9,072 states of 5 integers (under 1 MB).

## Pre-mortem: crystal-solid visual complexity

*Failure imagined:* the later renderer draws the geode as continuous shells turned by an eased float angle and the
cleavage as a soft clip plane with noise. Mid-turn crystals sit between cells, the clip plane cuts a crystal in half
so it looks both in and out of the key, refraction makes a crystal on one ring appear on another, the plane's drawn
angle drifts from the lattice normal, and colour alone separates key crystals from the rest. *Causes guarded against
here:* the truth is an exact list of placed cells per ring, the cut as one of six normals and an integer offset, the
key and the first failing cell, from integer rules; every cell, turn and cut has a description with numbers.
*Residual risk:* the renderer (R03-G25-04/05) must draw each crystal at its CPU cell when at rest, animate a turn only
between two CPU states, draw the cleavage plane at the exact lattice line between d and d + 1 so no crystal is split,
keep dispersion and facet glints inside each crystal's footprint, and mark key, missing and excess cells with
distinct symbols; that is checked there with CPU state masks and screenshots.

## Complexity Tracking

| Item | Why | Simpler alternative rejected |
|---|---|---|
| Lifting `HexCell` into VisualCore | Two games need the same axial cell; the owner's reuse ruling forbids the copy | A second private cell type in Geode Locksmith (rejected: a copy across games) |
| Constraint form over cut then rings | Lets `ProductSearch` refute a cut before any ring is set | Judging full assignments only: sound, but prunes nothing (the model refutes 1,271 of the fixture's 1,297 prefixes) |
