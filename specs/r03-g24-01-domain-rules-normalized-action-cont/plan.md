# Implementation Plan: R03-G24-01 — Snowflake Foundry: domain rules and normalized action contract

**Branch**: `r03-g24-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds Snowflake Foundry's pure rule kernel `SnowflakeFoundryCore`, the twenty-fourth round-three core
target in `Packages/ExperiencesRound03`, modelled on `AuroraGeodeCore` (spec FR-R03G2401-001 … 012):

- a versioned integer level (six mould bounds, seeds, tick count, start dials, locked dials, target cells, budget,
  impossible flag) with canonical encoding (`CanonicalJSON`) and fingerprint;
- the mould (the axial hexagonal lattice with its neighbour ring, the six facets as `HalfSpace`s, the mould cells),
  the rule (six dials), synchronous growth with a frame per tick, the readout, the judgement (`solved`, `missing`,
  `excess`, `impossible`) and its prefix-sound three-valued constraint form over the free dials;
- the edit (set a free dial to another value; the moves), normalized actions with typed rejections and cues, play
  with undo, redo and an undoable restart;
- a `PuzzleRules` conformance (Move = `SnowflakeFoundryEdit`), the readout hash and the judgement digest over every
  reachable rule (`ReachableDigest`, at most 3⁶ = 729).

No VisualCore change (research S1): the mould uses the `HalfSpace` ray query lifted at R03-G23-01
(`HalfSpace.isStrictlyInside`); the hexagonal ring is six constants and stays in the kernel because no other launch
experience uses a hexagonal lattice. So no API baseline update and no reference regression are needed. Host tests run
on macOS; simulator package tests prove the pins on both runtimes once the owner's Developer Tools step is done.

Amendment 2026-12-24 (convergence T-R03G2401-019): R03-G25-01 later lifted the hexagonal ring into VisualCoreMath
`HexCell` (6db368f10) and rewired this kernel to it (a59f998c5: `SnowflakeFoundryCell` is a typealias of `HexCell`;
42c42e4b7: the ring comes from `HexCell.directions`); the kernel no longer calls `RingTurns`. This gate itself still
changed no VisualCore file. host-core-r3 (71 tests) and documented-api-r2 reran green on the rewired tree.
`SnowflakeFoundry` joins CI round-three host group c (research S8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `HalfSpace` (`init(a:b:c:d:) throws(PolytopeError)`, fields `a`, `b`, `c` Int32 and `d` Int64)
    with `isStrictlyInside(_:planes:)` and `slack(at:)` (`HalfSpace+Ray.swift`, R03-G23-01); `GridPoint` (`x`, `y`,
    `z` Int); `RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`,
    `ReachableDigest.sha256(from:limit:line:successors:)`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:violated:
    onSolution:)` and `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint
    form; the solver is R03-G24-03), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G24-08.
- **Testing:**
  - Host: `swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    SnowflakeFoundryCoreTests`. They need the owner's Developer Tools step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md); until then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** a readout runs at most 8 steps over at most 127 cells with 6 neighbours each (about 6,100
  neighbour reads); the digest judges at most 729 rules. Measured on the host, not asserted; each test class under
  30 s.
- **Constraints:** integers only; Foundation only for `Data`; no rendering dependency.
- **Scale/Scope:** 4 game source files, 5 game test files and a shared test-fixture file; Package.swift, the ci.yml
  filter, README and the testing document.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | No VisualCore change; the game names start with `SnowflakeFoundry`. | PASS |
| II-a Preserve the reference | VisualCore is not changed, so no reference regression is due. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Independent growth and judgement tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every cell, dial and judgement is described by number and symbol. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; malformed rules never trap. | PASS |
| X Licensing and provenance | Original rules from the archived design and its pitch. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G24. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (existing): RingTurns, StableHash, ReachableDigest, GridPoint, HalfSpace (+Ray: isStrictlyInside)
VisualCoreSimulation (existing): CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch

SnowflakeFoundryCore
  SnowflakeFoundryLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint, seeds, target, freeDials, startRule
      ── validate → SnowflakeFoundryError
  SnowflakeFoundryCell (q, r), SnowflakeFoundryRule ([dial]), SnowflakeFoundryEdit (dial, value)
  SnowflakeFoundryMould
      ring                               (1,0) (0,1) (−1,1) (−1,0) (0,−1) (1,−1)
      facets(level)                      six HalfSpace planes n·(q, r) ≤ d + 1, c = 0   (strict ⇔ ≤ d on the lattice)
      cells(level) / contains            mould cells, row-major                        HalfSpace.isStrictlyInside
      frames(level, rule)                ice after ticks 0 … T, synchronous, seeds permanent
      readout / judge / physicalJudge    solved | missing(cell) | excess(cell) | impossible
      firstViolation(level, prefix:)     three-valued growth: 0 a target cell surely empty, 1 a cell outside surely ice
      domainSizes(level), rule(level, values:)
      moves(level, rule) / applied(level, rule, edit)
      readoutHash(level, rule), judgementDigest(level)   ReachableDigest, at most 729 rules
      dialID / dial(id:)                                  k1 … k6; canonical only
      describe(level, rule, cell:/dial:)
  SnowflakeFoundryPlay (rule, edits, SnapshotHistory) ── apply(action) → Result<Outcome, ActionRejected>
  SnowflakeFoundryPuzzle: PuzzleRules (State = SnowflakeFoundryRule, Move = SnowflakeFoundryEdit)
```

Package dependency graph: `SnowflakeFoundryCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app
links nothing until R03-G24-10; no XcodeGen change here (the products join `project.yml` at R03-G24-10). Context
lifecycle: none (no GL). CPU renderer isolation: later renderers read `readout(...)` (the mould becomes the faceted
shell, the frames the growing dendrites tick by tick, the target the ghost form to match) and `judge(...)`; nothing
reads pixels or frame times. The Swift/GLSL boundary is first drawn in R03-G24-04 (snapshots) and R03-G24-05 (the
program); this feature has no GLSL. Device automation: none here; the device rows come at R03-G24-10 and run only
after ImplementationLock-100.

## Project Structure

```text
Packages/ExperiencesRound03/Package.swift                                                       modify (lead)
.github/workflows/ci.yml                                                                        modify (lead)
Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryLevel.swift                   new (agent A)
Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryMould.swift                   new (agent A)
Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryPlay.swift                    new (agent B)
Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryPuzzle.swift                  new (agent B)
Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryTestFixtures.swift       new (agent A)
Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryLevelTests.swift         new (agent A)
Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryMouldTests.swift         new (agent C)
Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryPlayTests.swift          new (agent B)
Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryPuzzleTests.swift        new (agent D)
Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryCounterexampleTests.swift new (agent D)
README.md, docs/automatedtesting.md                                                             modify (lead)
```

Interfaces: [contracts/snowflake-foundry-core.md](contracts/snowflake-foundry-core.md). Data:
[data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, mould, seeds, seedCells, ticks, dials, locked, target, targetCells, budget,
  startSolved (data-model.md). The first bad value throws `SnowflakeFoundryError` with an `r3-g24.*` reason code;
  decoding adds `encoding` for unreadable or non-canonical bytes.
- **Arithmetic:** cells lie within |q|, |r| ≤ 6 and the facet planes have |a|, |b| ≤ 1 and d ≤ 7, so every slack is
  below 20 in magnitude; neighbour counts are 0 … 6. No float exists.
- **Termination:** growth runs exactly T ≤ 8 steps; the digest and every search are bounded by 729 rules or the
  given budget.
- **Constraint soundness:** a cell known ice or empty in the three-valued growth is so under every completion of the
  prefix, because a cell's next state is known only when every count its neighbours allow, with every value an
  unknown dial allows, gives the same state (research S4; checked by the model on every prefix of all ten levels,
  repeated by brute force in the tests).
- **Rejected actions** return before any mutation. Malformed rules (wrong length, a value outside 0 … 2) never trap
  in the read-only functions (contract §Malformed rules).

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `documented-api` | `check_documented_api.py --sources` the game directory |
| `ci-mirror` | The round-three group c filter with `SnowflakeFoundry` added, run with `swift test` (research S8) |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |
| `catalog` | `python3 scripts/build_catalog.py --check`, last |

Certification: research S5. `SnowflakeFoundryError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g24-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all; data-model.md). The frames, judgements and
counts are predicted by the independent Python model (research S7); the fingerprints, readout hashes and judgement
digests are predicted before the first build from the contract's canonical bytes, pinned after two agreeing host runs
and cross-checked by an independent evaluation in the tests (a growth written separately from the kernel over a
dictionary of cells; every rule of each counterexample enumerated). Device automation: none.

## Rollback

Revert the commits. The game target is additive; nothing else changes.

## Parallel work and ownership

- **Agent A:** Level, Mould, the shared test fixtures and the level tests, coded against the contract.
- **Agent B:** Play, Puzzle and the play tests.
- **Agent C:** the mould tests (the independent growth, frames and judgements).
- **Agent D:** the puzzle, counterexample, fixture and digest tests.
- **The lead:** Package.swift, ci.yml, README, documents, installation, runs, ticks and commits. Agents draft in the
  scratchpad and never build or commit. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 127 target cells; a readout holds at most 9 frames of 127 cells (under 20 KB); a
judgement digest holds at most 729 rules of 6 dials (under 100 KB).

## Pre-mortem: crystal-solid visual complexity

*Failure imagined:* the later renderer grows the snowflake as a continuous diffusion-limited float simulation with
noise for "fractal" detail. Its dendrites branch where the CPU froze nothing, thin spires vanish at small sizes, a
thawed cell keeps glowing because the shader fades slowly, the six-fold symmetry looks broken by jitter, and the frame
that is judged is not the last tick. *Causes guarded against here:* the truth is an exact list of ice cells after
every tick, the final ice and the first failing cell, from integer rules; every cell, dial and judgement has a
description with numbers. *Residual risk:* the renderer (R03-G24-04/05) must place one instanced crystal per ice cell
of the CPU frame, animate only between consecutive frames, remove a thawed cell by the next frame, mark missing and
excess cells of the judgement with distinct symbols, give each cell a minimum drawn size and keep decorative
dendrite detail inside cells the frame lists; that is checked there with CPU state masks and screenshots.

## Complexity Tracking

| Item | Why | Simpler alternative rejected |
|---|---|---|
| Three-valued growth for the constraint form | Lets `ProductSearch` refute a prefix before every dial is set | Judging full assignments only: sound, but prunes nothing (the model refutes 1,084 of the fixture's 1,093 prefixes) |
