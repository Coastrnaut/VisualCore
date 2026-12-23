# Implementation Plan: R03-G23-01 — Aurora Geode: domain rules and normalized action contract

**Branch**: `r03-g23-01-domain-rules-normalized-action-cont` (spec directory only; work on `main`) | **Date**:
2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary

This feature adds Aurora Geode's pure rule kernel `AuroraGeodeCore`, the twenty-third round-three core target in
`Packages/ExperiencesRound03`, modelled on `MoireObservatoryCore` (spec FR-R03G2301-001 … 012):

- a versioned integer level (crystal size, four corner cuts, sources with points and aims, locked sources, eight
  target masks, budget, impossible flag) with canonical encoding (`CanonicalJSON`) and fingerprint;
- the crystal (the compass ring, the present facets as `HalfSpace`s, the interior points), the setting (every
  source's point and aim), the band exits with corner spill, the aurora, the readout, the judgement (`solved`,
  `dark`, `stray`, `impossible`) and its prefix-sound constraint form over the free sources' aims and positions;
- the edits (turn and step, the moves), normalized actions with typed rejections and cues, play with undo, redo and
  an undoable restart;
- a `PuzzleRules` conformance (Move = `AuroraGeodeEdit`), the readout hash and the judgement digest over reachable
  settings (`ReachableDigest`, limit 8,192).

One VisualCore change (research S1): the existing exact half-space `HalfSpace` of `ExactPolytope.swift` (R03-F03)
gains a lattice-point slack, a strict-inside test and the exact first exit of an integer ray, in a new file
`HalfSpace+Ray.swift` of `VisualCoreMath`. It is game-free and serves the crystal family that follows (Snowflake
Foundry, Geode Locksmith, Icy Polyhedron and Crystal Phase Shift share the state model n·x ≤ d). So the API baseline
is updated, the VisualCore host tests run once on the changed sources and the seven-step reference regression runs in
two chunks. Host tests run on macOS; simulator package tests prove the pins on both runtimes once the owner's
Developer Tools step is done. `AuroraGeode` joins CI round-three host group c (research S8).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency).
- **Primary Dependencies:**
  - VisualCoreMath: `HalfSpace` (existing: `init(a:b:c:d:) throws(PolytopeError)`, fields `a`, `b`, `c` Int32 and
    `d` Int64) with the new `slack(at:)`, `isStrictlyInside(_:planes:)` and `firstExits(from:along:planes:)`;
    `GridPoint` (existing, `x`, `y`, `z` Int); `RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`,
    `ReachableDigest.sha256(from:limit:line:successors:)`.
  - VisualCoreSimulation: `CanonicalJSON`, `CurriculumText.isSlug(_:maxLength:)`, `SnapshotHistory`, `PuzzleRules`,
    `PuzzleLevel`, `PuzzleValidator.certify(_:rules:)`, `ProductSearch.run(domainSizes:budget:keepLimit:violated:
    onSolution:)` and `RefutationChecker.verify(_:violates:solves:)` (the tests use them to prove the constraint
    form; the solver is R03-G23-03), `ReasonCodedError`.
- **Storage:** none. The level encoding is a value; persistence comes in R03-G23-08.
- **Testing:**
  - Host, shared: `swift test --package-path Packages/VisualCore --filter HalfSpaceRayTests`.
  - Host, game: `swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests`.
  - Simulators: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing AuroraGeodeCoreTests`.
    They need the owner's Developer Tools step of 2026-12-22 (docs/release/owner-devtools-blocked-2026-12-22.md);
    until then they are held, not failed.
- **Target Platform:** iOS 26+, macOS 15 host.
- **Performance Goals:** a readout computes at most 12 band exits against at most 8 facets; the digest visits at most
  8,192 settings (5,760 for the fixture), each judged by one readout. Measured on the host, not asserted; each test
  class under 30 s.
- **Constraints:** integers only (exact comparison by cross-multiplication in `Int128`); Foundation only for `Data`;
  no rendering dependency.
- **Scale/Scope:** 1 shared source and 1 shared test file; 4 game source files, 5 game test files and a shared
  test-fixture file; Package.swift, the API baseline, the ci.yml filter, README and the testing document.

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering. | PASS |
| II App-neutral public API | One game-free extension of `HalfSpace`, documented, baseline updated. | PASS |
| II-a Preserve the reference | VisualCore changes, so the seven-step reference regression runs in two chunks. | PASS |
| III GPU lifecycle and threads | Pure values, `Sendable`. | PASS |
| IV Host-testable, test-first | Shared ray tests and independent exit and judgement tests come first. | PASS |
| V Implementation before devices | No device items. | PASS |
| VI Evidence over assertion | Pins on 3 platforms; every counterexample re-enumerated in the tests. | PASS |
| VII Native, accessible UI | No UI; every source, band and facet is described by number and symbol. | PASS |
| VIII Public APIs, privacy | Pure Swift. | PASS |
| IX Bounded untrusted input | Every limit validated on load; the ray query fails closed outside its range. | PASS |
| X Licensing and provenance | Original rules from the archived design and its pitch. | PASS |
| XI One app | No target or scheme; an experience module in the existing package. | PASS |
| XII One purchase, no advertising | Premium tier comes from the shared controller at X-R03-G23. | PASS |
| XIII Code-driven visuals | No visuals here. | PASS |

Post-design re-check: unchanged, all PASS.

## Architecture and data flow

```text
VisualCoreMath (existing): RingTurns, StableHash, ReachableDigest, GridPoint, HalfSpace (ExactPolytope.swift)
VisualCoreMath (new):      HalfSpace+Ray.swift — slack(at:), isStrictlyInside(_:planes:), firstExits(from:along:planes:)
VisualCoreSimulation (existing): CanonicalJSON, CurriculumText, SnapshotHistory, PuzzleRules, ProductSearch

AuroraGeodeCore
  AuroraGeodeLevel (schema 1) ── CanonicalJSON encode/decode, fingerprint, sourceCount, freeSources, startSetting
      ── validate → AuroraGeodeError
  AuroraGeodeSource (x, y, aim), AuroraGeodeSetting ([source]), AuroraGeodeEdit (source, kind turn|step, direction)
  AuroraGeodeCrystal
      compass                           (1,0) (1,1) (0,1) (−1,1) (−1,0) (−1,−1) (0,−1) (1,−1)
      facets(level)                     present facets in compass order, each (index, HalfSpace)
      interior(level)                   strictly inside points, row-major         HalfSpace.isStrictlyInside
      exits(level, point:, direction:)  facet indices met first (two at a corner) HalfSpace.firstExits
      bands / aurora / readout          per source 3 bands (aim − 1, aim, aim + 1 by RingTurns.wrapped)
      judge / physicalJudge             solved | dark(f, b) | stray(f, b) | impossible
      firstViolation(level, prefix:)    0 collision, 2 a decided band reaches a facet lacking it; full prefix: 1 dark
      domainSizes(level), setting(level, values:)
      moves(level, setting) / applied(level, setting, edit)
      readoutHash(level, setting), judgementDigest(level)    ReachableDigest, nil above 8,192 settings
      sourceID / source(id:)                                  s<k>; canonical only
      describe(level, setting, source:/facet:)
  AuroraGeodePlay (setting, edits, SnapshotHistory) ── apply(action) → Result<Outcome, ActionRejected>
  AuroraGeodePuzzle: PuzzleRules (State = AuroraGeodeSetting, Move = AuroraGeodeEdit)
```

Package dependency graph: `AuroraGeodeCore` → VisualCoreMath, VisualCoreSimulation (no other game). The app links
nothing until R03-G23-10; no XcodeGen change here (the products join `project.yml` at R03-G23-10). Context
lifecycle: none (no GL). CPU renderer isolation: later renderers read `readout(...)` (the facets become the bevelled
shell, every band's exit facets its caustic ray and the aurora's coloured patches on those facets, the targets the
ghost aurora to match) and `judge(...)`; nothing reads pixels or frame times. The Swift/GLSL boundary is first drawn
in R03-G23-04 (snapshots) and R03-G23-05 (the program); this feature has no GLSL. Device automation: none here; the
device rows come at R03-G23-10 and run only after ImplementationLock-100.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/HalfSpace+Ray.swift                                  new (agent A)
Packages/VisualCore/Tests/VisualCoreMathTests/HalfSpaceRayTests.swift                           new (agent A)
docs/api/visualcore-public-api.txt                                                              modify (lead)
Packages/ExperiencesRound03/Package.swift                                                       modify (lead)
.github/workflows/ci.yml                                                                        modify (lead)
Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeLevel.swift                             new (agent B)
Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodeCrystal.swift                           new (agent B)
Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePlay.swift                              new (agent C)
Packages/ExperiencesRound03/AuroraGeode/Core/AuroraGeodePuzzle.swift                            new (agent C)
Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeTestFixtures.swift                 new (agent B)
Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeLevelTests.swift                   new (agent B)
Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCrystalTests.swift                 new (agent D)
Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePlayTests.swift                    new (agent C)
Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodePuzzleTests.swift                  new (agent E)
Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeCounterexampleTests.swift          new (agent E)
README.md, docs/automatedtesting.md                                                             modify (lead)
```

Interfaces: [contracts/aurora-geode-core.md](contracts/aurora-geode-core.md). Data: [data-model.md](data-model.md).

## Fail-closed paths and numeric stability

- **Validation order:** version, id, size, cuts, sources, aims, positions, collision, locked, targets, budget,
  startSolved (data-model.md). The first bad value throws `AuroraGeodeError` with an `r3-g23.*` reason code; decoding
  adds `encoding` for unreadable or non-canonical bytes.
- **Arithmetic:** the facet planes have |a|, |b| ≤ 1 and |d| ≤ 20; a slack d − n·p lies in −40 … 40 on the crystal,
  n·v in −2 … 2. The shared query compares t₁ = s₁/k₁ and t₂ = s₂/k₂ (k > 0) by s₁·k₂ against s₂·k₁ in `Int128`; with
  point coordinates within ±2³¹ and direction components within ±2¹⁵ (the stated range) every product is below 2⁸⁴.
  Outside that range the query returns [] (no exit), and `slack(at:)` is exact for every `Int` point. No float
  exists.
- **Termination:** a readout computes at most 12 exits against 8 facets; the digest and every search are bounded by
  8,192 settings or the given budget.
- **Constraint soundness:** a decided source's three bands have fixed exits in every completion and more sources only
  add bands, so a band on a facet whose target lacks it is never removed; two decided sources on one point stay there
  (research S4; checked by the model on every prefix of nine levels, repeated by brute force in the tests).
- **Rejected actions** return before any mutation. Malformed settings (wrong lengths, aims out of range, points
  outside) never trap in the read-only functions (contract §Malformed settings).

## Tests and commands

| Run-check | What it runs |
|---|---|
| `host-math` | `swift test --package-path Packages/VisualCore --filter HalfSpaceRayTests` |
| `api` | `python3 scripts/check_public_api.py` after `--update` (the three new declarations) |
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests` |
| `core-27`, `core-26` | The game's simulator command, one per runtime (held until the owner's Developer Tools step) |
| `baseline-host` | `swift test --package-path Packages/VisualCore` once on the changed sources |
| `reference-1`, `reference-2` | The seven-step reference regression in two chunks (`release_check.py --only …`); reference-2 is a simulator run and waits on the owner step |
| `documented-api` | `check_documented_api.py --sources` the game directory and the new shared file |
| `ci-mirror` | The round-three group c filter with `AuroraGeode` added, run with `swift test` (research S8) |
| `script-tests-a`, `-b`, `-c` | The repository script tests (alone, in three parts) |
| `docs` | The documentation validator |
| `catalog` | `python3 scripts/build_catalog.py --check`, last |

Certification: research S5. `AuroraGeodeError` conforms to `ReasonCodedError`.

Deterministic fixture format: fixed levels written in Swift (the certified fixture `r03-g23-fx-small`, the three
counterexamples and six more levels for the round-trip pins, ten in all; data-model.md). The exits, judgements and
counts are predicted by the independent Python model (research S7); the fingerprints, readout hashes and judgement
digests are predicted before the first build from the contract's canonical bytes, pinned after two agreeing host runs
and cross-checked by an independent evaluation in the tests (a hand-written ray march over rational t written
separately from the kernel and the shared query; every setting of each counterexample enumerated). Device
automation: none.

## Rollback

Revert the commits. The game target is additive; the shared extension adds declarations only (no existing one
changes), so reverting it touches no other caller.

## Parallel work and ownership

- **Agent A:** the shared `HalfSpace+Ray.swift` and its tests, coded against the contract.
- **Agent B:** Level, Crystal, the shared test fixtures and the level tests, coded against the contract and A's
  signatures.
- **Agent C:** Play, Puzzle and the play tests.
- **Agent D:** the crystal tests (the independent evaluation, exits, auroras and judgements).
- **Agent E:** the puzzle, counterexample, fixture and digest tests.
- **The lead:** Package.swift, the API baseline, ci.yml, README, documents, installation, runs, ticks and commits.
  Agents draft in the scratchpad and never build or commit. A is installed and proven (`host-math`) before B … E are
  built. Nothing is installed while an evidence chain runs.

Memory budget: a level holds at most 4 sources and 8 masks; a readout holds 12 exits of at most 2 facets and 8 masks
(under 2 KB); a judgement digest holds at most 8,192 settings of 4 sources (under 2 MB).

## Pre-mortem: crystal-solid visual complexity

*Failure imagined:* the later renderer draws the crystal as a smooth refractive SDF with real refraction angles and
caustics from a float ray tracer. The drawn rays bend, so a band appears to leave through a different facet than the
CPU decided; corner spills look like a single ray grazing one facet; bevel facets of cut 1 are a few pixels wide and
vanish; dispersion colour alone tells bands apart; shimmering caustics leak light onto facets whose aurora is empty.
*Causes guarded against here:* the truth is an exact list of every band's exit facets (two at a corner), every
facet's aurora mask and the first failure, from integer half-planes; every source, band and facet has a description
with numbers. *Residual risk:* the renderer (R03-G23-04/05) must draw each band as a straight segment from its source
to the exit facet(s) the CPU names, mark corner spills with a distinct split symbol, give every facet a minimum drawn
width and a number label, label bands 0 … 2 by symbol as well as hue and keep caustic light inside the facets the
aurora lists; that is checked there with CPU state masks and screenshots.

## Complexity Tracking

| Item | Why | Simpler alternative rejected |
|---|---|---|
| Shared `HalfSpace+Ray.swift` | Four later crystal games share n·x ≤ d (owner ruling 2026-12-03: lift what a second game would copy) | A private copy in the kernel: a likely second copy at R03-G24/G25 |
