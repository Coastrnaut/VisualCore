# Implementation Plan: R03-G17-03 — Photon Orchard: procedural level compiler and authored curriculum

**Branch**: `r03-g17-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-25) and the committed sources at
6df995f81 (unchanged through 794b16b35 for `PhotonOrchard/`, `VisualCoreMath`, `VisualCoreSimulation`,
`Package.swift` and `ci.yml`).

## Summary

This feature adds one shared piece and three game files (spec clarify Q1, Q7):

- **`LatticeSymmetry` (VisualCoreMath, shared).** The symmetries of a box lattice of size `GridPoint`: an axis
  permutation among equal sides with a reversal flag per axis, acting on cells (`image(of:in:)`, nil outside the box
  or for a symmetry the box does not admit) and on `LatticeAxis` (`image(of:)`); built only as `identity` or by
  `symmetries(of:)` (identity first, then permutations in lexicographic order, each with reversal masks 0 … 7). 8, 16
  or 48 elements. `///` docs, an API baseline update, `LatticeSymmetryTests`, a VisualCore host run and the
  seven-step reference regression come with it. Wavefront Weaver (R03-G18) is the second game on the same lattice.
- **`PhotonOrchardCompiler`.** It builds every beam at a hidden target setting in the draw order of spec clarify Q2
  (lattice and emitters, beams emitter by emitter, decoys and foliage, turnable prisms, trace level and twin test,
  screen and leaf repair, start, solve and accept); keys a level by the least fingerprint over at most 1,152 images
  (lattice symmetries × 24 hue maps); and accepts a level only through the shared `CurriculumAcceptance.accept` after
  the R03-G17-02 solver proves one solving setting with a certificate.
- **`PhotonOrchardCurriculum`.** The manifest (id "photon-orchard", seed 0x000035b065212463, 5 band shapes, 10
  authored recipes), the catalog of 100 entries with its digest, world, tier and variety, and the stored JSON resource
  `PhotonOrchardCurriculum.json` that the app loads and verifies (the decode order of spec clarify Q4).

The design mirrors R03-G16-03 (Color Vaults) and R03-G15-03 (Interference Orchard) file for file, with the lessons of
R03-G16-03's analyze (A1 … A20) applied up front. Each band recompiles in one test case through `compileBand`, and one
generated slot per band also through the shared `CurriculumBandFiller.fillOne` (`compileSlot`; FR-R03G1703-010). No
change to the R03-G17-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G17-01/02 Core: `PhotonOrchardLevel` with its validating initializer
  `init(version:id:size:emitterCells:emitterDirections:emitterHues:prismCells:prismShifts:prismDirections:pinned:`
  `fruitCells:fruitHues:leafCells:budget:certifiedImpossible:) throws(PhotonOrchardError)` (order version, id, size,
  emitters, prisms, pinned, fruits, leaves, cells, budget, then `startSolved` on the built level), `latticeSize`,
  `turnablePrisms`, `startSetting`, `settingCount`, `fingerprint`, `canonicalData`, `decode`; `PhotonSetting`
  (`directions`, `line`); `PhotonOrchardField` `trace(_:_:emitter:)`, `readout`, `physicalJudge`, `judge`,
  `variables`, `setting(_:values:)`, `turned`, `prismID`, `control(_:id:)`, `domainSize` 6; `BeamReadout`
  (`emitter`, `path`, `hues`, `finalHue`, `end`), `BeamEnd`; `PhotonJudgement.canonicalText`;
  `PhotonOrchardSolver.solve(_:start:budget:)`, `defaultBudget` 4,000,000, `certificateLimit` 2,048;
  `PhotonWitness`, `PhotonContrast`, `PhotonSolverResult`, `PhotonSolverError`; `PhotonOrchardPuzzle(level:)`
  `.isBoard(_:)` (an instance method); `PhotonOrchardReplay` `verify`/`verifyCertificate`/`actions(for:in:)`.
  VisualCoreSimulation: `SeededRandom`, `SeedDerivation`, `CurriculumAcceptance`, `CurriculumSolveSummary`,
  `CurriculumBandAssembly` with `joinBands`, `CurriculumBandFiller` with `fillOne`, `CurriculumRejection`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` with `decodeCatalog`, `CurriculumRepair` with
  `CurriculumProbe`, `CurriculumDraw` (`start`, `competitor`), `CurriculumIdeas` (`isTaught`, `firstTwin`),
  `CanonicalJSON` (`fingerprint`, `leastFingerprint`), `PuzzleValidator`, `LevelVarietyPlanner`,
  `ProductRefutation`. VisualCoreMath: `GridPoint` (`stepped(along:)`, `isInside(size:)`), `LatticeAxis`
  (`unit`, `opposite`, `turned(by:)`), `HueStep` (`init(wrapping:)`, `adding`), `RingTurns.distance`, `DialTurn`,
  `StableHash`, and the new `LatticeSymmetry`. No new package dependency.
- **Storage:** one bundled resource, `PhotonOrchard/Core/Resources/PhotonOrchardCurriculum.json` (schema 1), the
  first resource of `PhotonOrchardCore`.
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009), plus one
  value type in the shared VisualCoreMath library.
- **Performance Goals:** measured, not asserted on CI. Model (spec grounding): 1.0 … 2.1 attempts per accepted level;
  solver work 7 … 61 nodes; at most 216 settings per catalog level for the trace level, the twin test and the screen;
  at most 1,152 key images (3 × 3 × 3), 384 for two equal sides; the model compiles the catalog in 0.3 s. The Swift
  key images are the largest unknown; the probe measures them (research §Tuning). Budget: every test case under 30 s
  on the host, every new Photon Orchard suite at most 60 s in the group-c mirror log; loading the resource well under
  1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only; no
  change to existing behaviour (the R03-G17-01/02 pins and every earlier curriculum digest unchanged; the API
  baseline changes by the `LatticeSymmetry` declarations only).
- **Scale/Scope:** 1 VisualCoreMath source and 1 VisualCore test file; 3 new game source files (compiler, curriculum,
  authored recipes), 1 resource, 3 new game test files (one the probe); a `Package.swift` resources entry; the API
  baseline gains 7 lines (contract).

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged).* Constitution 2.21.0.

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G17-04/05 render these levels on the existing ANGLE path. | PASS |
| II App-neutral public API | `LatticeSymmetry` is game-free (a box lattice, `GridPoint`, `LatticeAxis`), `///` documented, baseline updated; game API in `PhotonOrchardCore`; no proposed name exists under `Packages/` or `Apps/`. | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks (VisualCore change). | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS |
| IV Host-testable, test-first | Every new function has host tests; `LatticeSymmetry` has a 14-size oracle; the counterexamples are committed fixtures. | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS |
| VI Evidence over assertion | Witness replay, certificate re-check, brute force with the independent plain judgement and `certify` on all 100, walk = trace, screen = solver, digest on 3 platforms, resource byte equality; model figures labelled as model. | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-validated by `PhotonOrchardLevel.decode`, the five added checks, the schema, the entry count and positions and the digest; refusals `r3-g17.curriculum`. | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written as recipes checked on the lead's model; no external content. | PASS |
| XI One app, stable identity | Extends `PhotonOrchardCore`; no target, bundle id, scheme or store listing. | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later. | PASS |

CLAUDE.md rule 13 (reuse): every game-free step uses the committed shared filler (with `fillOne`), assembly, repair,
draw, competitor pick, idea gate, twin search, manifest check, least fingerprint, text, document and acceptance; the
box-lattice symmetry is lifted (Q7) so Wavefront Weaver does not copy it. The beam construction, the twin key, the
leaf repair, the ideas and the key's image layout are game rules and stay in `PhotonOrchardCore`.

## ADR statement

No new ADR. The feature adds game logic inside an existing experience module and one app-neutral value type to
VisualCoreMath, within ADR-0009 (one app) and ADR-0010 (constitution 2.0.0).

## Architecture

```text
PhotonCurriculumManifest.standard (id "photon-orchard", seed 0x000035b065212463, 5 PhotonBandShape, 10 PhotonRecipe)
  └─ PhotonOrchardCompiler.compile(manifest)
       CurriculumBandAssembly.joinBands(bandCount 5, band: compileDetailed, key: geometryKey, position)
       per band b: CurriculumBandAssembly.assemble(...,
                     check: authored recipe i → twin (trace level, firstTwin) → repaired (0 rounds)
                            → level ("po-key", 60) → accept(moves 1...12, own slack) → taught? → unseen?
                            or .recipe(index:reason:)
                     candidate (random from the filler; one slot also via CurriculumBandFiller.fillOne): {
                       draft = generate(shape, &random)          // spec clarify Q2 steps 1-5, the single source
                         blocked | loop | clash | sparse | targetFails | invalidLevel | twin
                       CurriculumRepair.repaired(draft, maxRounds 8,
                         probe: level at target refused startSolved? (built → targetFails, other → invalidLevel)
                                → screen(draft) → settled | ambiguous(goal: target, solutions: [first other]),
                         repair: a leaf on the first free, unentered cell of the competitor's traced beams
                                 while leaves < mostLeaves, else nil)
                       n′ = int(shape.moves)
                       start = CurriculumDraw.start(turnable target directions, sizes 6, halfWidths 3,
                                 moves n′…n′, tries 64, distance: Σ RingTurns.distance(·, ·, 6),
                                 solves: the level built at the draw is refused startSolved) → noCandidate
                       level = level(from: recipe, "po-key", 60) ?? invalidLevel
                       accept(level, target, shape.moves, slack) → rejection | witness; moves ≠ n′ → turnsMismatch
                       CurriculumIdeas.isTaught(ideas, band b, introduction) false → untaught
                       "po-key" fingerprint or geometry key in seen → duplicate
                     })
                   → authored values, then generated sorted by (moveCount, "po-key" fingerprint); ids po-001 …;
                     rebuilt with final id and budget = moves + slack; world, tier, variety, slot, attempt per entry
       entries → PhotonOrchardCurriculum (digest via CurriculumText.catalogDigest)
  catalog.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/PhotonOrchardCurriculum.json
                    ⇄ load() = CurriculumDocument.decodeCatalog(data, schema 1, as: PhotonCurriculumError.self, ...)
accept: physicalJudge(target) == .solved? (targetFails) → PhotonOrchardSolver.solve(level, start: nil,
        budget 4,000,000) (a thrown PhotonSolverError is invalidLevel)
        → CurriculumAcceptance.accept(witness, kind, summary, moves, slack, largestBudget 60,
          replays: PhotonOrchardReplay.verify on the level rebuilt with budget moves + slack, flag kept)
geometryKey: CanonicalJSON.leastFingerprint over LatticeSymmetry.symmetries(of: size) × {s = 1, −1} × r 0 … 11
             images {emitters, fruits, leaves, prisms, size}, rows sorted; ?? CanonicalJSON.fingerprint(image 0)
```

The sketch names the steps only; the draws and their order are spec clarify Q2's (the single source, not restated
here or in the contract). The trace level (spec clarify Q3) is the recipe's level ("po-key", budget 60) built at the
first turnable setting in the solver's entry order (first turnable prism outermost, directions 0 … 5 ascending,
pinned prisms at their target) that the initializer does not refuse; none means `twin`. The screen walks the same
order with the target skipped and stops at the first setting whose level the initializer refuses with `startSolved`.
It only steers the repair: a level is accepted on the solver's count and certificate alone, and the tests require
screen and solver to agree on every catalog level, fixture and probe draft.

### Call and data flow

1. The test target (never the app) calls `compile`, `compileBand` or `compileSlot`; the shared filler hands each
   attempt a `SeededRandom` seeded from the manifest seed, the global level index and the attempt index
   (`SeedDerivation`).
2. `generate` draws only from that source, in the order of clarify Q2, and walks every beam with
   `GridPoint.stepped(along:)`, `GridPoint.isInside(size:)` and `HueStep.adding`; the internal walk record (cells,
   hues, final hue, fruit per beam) is what the tests compare with `PhotonOrchardField.trace` (clarify Q2).
3. The trace level is found by at most 6^m level builds (216 for the catalog's shapes); the twin test keys each
   turnable setting by `PhotonOrchardField.readout(traceLevel, setting).beams`.
4. `CurriculumRepair.repaired` alternates the probe (target check, then `screen`) and the repair; the competitor comes
   from `CurriculumDraw.competitor` over the screen's one solution (full direction lists).
5. The start is drawn by `CurriculumDraw.start` on the turnable prisms' target directions; pinned prisms keep theirs.
6. `accept` builds the `CurriculumSolveSummary` through `CurriculumAcceptance.accept` and returns the witness or the
   first rejection; the move count must equal the drawn n′.
7. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier,
   variety, slot and attempt; `joinBands` refuses a geometry key repeated across bands; `encoded()` writes the
   resource when `VC_WRITE_CURRICULUM` is set in the probe test.
8. The app (a later feature) calls `PhotonOrchardCurriculum.load()`: resource bytes, schema, every level's canonical
   decode and the five Photon Orchard checks, every witness row, the entry count and positions, the authored flags,
   the digest; any refusal is `PhotonCurriculumError` with reason code `r3-g17.curriculum`.

### Package dependency graph

```text
VisualCoreMath (+ LatticeSymmetry) ◄── VisualCoreSimulation
      ▲                                     ▲
      └──── PhotonOrchardCore (+ compiler, curriculum, authored recipes, resource) ◄── PhotonOrchardCoreTests
VisualCoreMath ◄── VisualCoreMathTests (+ LatticeSymmetryTests)
```

`Package.swift` gains `resources: [.copy("Resources/PhotonOrchardCurriculum.json")]` for `PhotonOrchardCore`
(`Packages/ExperiencesRound03/Package.swift:184-187` declares the target with `path: "PhotonOrchard/Core"` and no
resources today), as `InterferenceOrchardCore`'s `resources` line 209 (analyze F19). No product, target or test target
is added; `PhotonOrchardCore` already depends on both VisualCore products. `LatticeSymmetryTests` join the existing
`VisualCoreMathTests` target (`Packages/VisualCore/Tests/VisualCoreMathTests/`).

### XcodeGen

No change. `project.yml` does not link `PhotonOrchardCore`; it is linked at the integration gate X-R03-G17.

### Context lifecycle and CPU/renderer isolation

None: no GL context, no Metal, no threads of its own (Swift Testing's parallel cases each compile their own band on
value types). The scene compiler (R03-G17-04) and lighting (R03-G17-05) later portray its levels from the stored
resource. No Swift/GLSL boundary in this feature.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g17-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md         # LatticeSymmetry, the Photon Orchard compiler and curriculum
├── checklists/
└── tasks.md                        # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change | Owner |
|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreMath/LatticeSymmetry.swift` | new | agent C |
| `Packages/VisualCore/Tests/VisualCoreMathTests/LatticeSymmetryTests.swift` | new | agent C |
| `docs/api/visualcore-public-api.txt` | modify (`check_public_api.py --update`, 7 lines added) | lead |
| `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardCompiler.swift` | new | agent A |
| `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardCompilerTests.swift` | new | agent A |
| `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardCurriculum.swift` | new | agent B |
| `Packages/ExperiencesRound03/PhotonOrchard/Core/PhotonOrchardCurriculum+Authored.swift` | new | agent B |
| `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardCurriculumTests.swift` | new | agent B |
| `Packages/ExperiencesRound03/PhotonOrchard/CoreTests/PhotonOrchardProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/PhotonOrchard/Core/Resources/PhotonOrchardCurriculum.json` | new, generated | lead |
| `Packages/ExperiencesRound03/Package.swift` | modify (resources entry of `PhotonOrchardCore`) | lead |
| `README.md`, `docs/automatedtesting.md` | modify | lead |
| `.github/workflows/ci.yml` | none expected; only the group-d move of spec clarify Q5 | lead |

The interface between agents A, B and C is the contract ([contracts/curriculum.md](contracts/curriculum.md)): C's
`LatticeSymmetry` is what A's geometry key calls; B's types (`PhotonRecipe`, `PhotonBandShape`, the manifest, the entry,
the error, the catalog) are what A's compiler reads and returns; A's internal helpers that B's tests call through
`@testable` (`recipe(of:)`, `seenKeys(of:)`, `checkAuthored`, `candidate`, `placed`, `varieties`, `draft`, `traceLevel`,
`repaired`, `probe`; analyze F17, F18) are named there; A's test-side `PhotonCompilerFixtures` (small manifest,
exhausted shape, cx recipe forms) is what B's tests reference (analyze F9).

## Fail-closed paths and numeric stability

- **Integers only.** Hues and shifts mod 12 through `HueStep`, directions through `LatticeAxis` and `RingTurns`, cells
  through `GridPoint`, symmetry images through `LatticeSymmetry` (exact integer maps), keys canonical JSON of
  integers; the only `Double` values are the variety record from the shared planner.
- **Recipes.** Every drawn value lies inside the R03-G17-01 ranges; the level initializer validates it; a refused
  recipe is `invalidLevel` (generated) or `.recipe(index:reason:)` with the level's reason code (authored).
- **Construction walk.** `blocked`, `loop`, `clash` and `sparse` end a draft before any level exists; the walk and
  `trace` must agree beam for beam (tests, clarify Q2).
- **Twins.** No trace level, or a turnable setting with the target's beams, is refused (`twin`) before any repair,
  start or solve; an authored one refuses the compilation (`recipe(index:reason: "twin")`, counterexample 1).
- **Uniqueness.** Accepted only with a certificate and a solution count of 1 from the solver; the screen never accepts
  (it runs only after the target check, and the solver decides); the tests re-check every certificate with
  `PhotonOrchardReplay.verifyCertificate`.
- **Reachability.** The start is the target moved by drawn offsets in −3 … 3 per turnable prism; the solver's witness
  proves the fewest turns and `PhotonOrchardReplay.verify` replays it through the play within the final budget.
- **Search bounds.** Solver budget 4,000,000 per solve (a legal level needs at most 1,555 nodes); trace level, twin
  test and screen at most 216 settings per call in the standard shapes (1,296 for a 4-turnable recipe); at most 8
  repair rounds; 64 start tries; attempts per level bounded by the shape (2,000 in the standard manifest, at most
  10,000); at most 1,152 key images per level.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; `load` refuses another
  schema, a wrong digest, an entry count other than 100, an entry out of position, band or authored flag, or any
  malformed field, level, witness row or the five added Photon Orchard checks, with reason code `r3-g17.curriculum`.
  A band that cannot be filled never replaces the stored resource (the write runs only after a full compile).

## Memory budget

Bounded by the solver: at most 2,048 certificate entries per solve (`certificateLimit`; the model's largest catalog
certificate holds 51). The trace level, twin test and screen hold one setting (at most 8 directions) and one beam list
(at most 4 beams of at most 2,885 cells each, the level's bound) at a time beside the target's; the key holds one
image (at most 34 rows of at most 6 integers) and the least fingerprint at a time if images are generated lazily, at
most 1,152 such images if collected first (research D5). The resource is estimated under 200 KB (100 entries of at most
about 2 KB; Interference Orchard's is 73,705 bytes) against the 1 MB guardrail; its byte count goes to §Tuning. One
decoded catalog in memory; certificates are not stored.

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G17-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground or as bounded background runs, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat 582b8f44c -- Packages/ExperiencesRound03/PhotonOrchard Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreSimulation` (before agents install; 582b8f44c is equivalent to 6df995f81 for these paths, analyze F1/F14) |
| `baseline-package` | `git diff --exit-code --stat a00a91376 -- Packages/ExperiencesRound03/Package.swift` (its only change since 582b8f44c is Color Vaults' `resources` hunk; analyze F1) |
| `host-math` | optional diagnostic before `host-vc`: `timeout 540 swift test --package-path Packages/VisualCore --filter LatticeSymmetry` (analyze F12) |
| `host-vc` | `timeout 540 swift test --package-path Packages/VisualCore` (the CI `host-tests` package, `LatticeSymmetryTests` included; the tick evidence, analyze F12) |
| `documented-api-math` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath` (name check: public names used are named in a package README or feature contract; not `///`) |
| `api` | `python3 scripts/check_public_api.py` (after `python3 scripts/check_public_api.py --update`; the diff of `docs/api/visualcore-public-api.txt` is the 7 `LatticeSymmetry` lines only; exits 1 on any `UNDOCUMENTED` line, so it proves the lift's `///` docs, analyze F2) |
| `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` (after installing agents A and B; analyze F11) |
| `host-bootstrap` | diagnostic only, never sealing: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests --skip PhotonOrchardCurriculumTests` with the bootstrap `{}` resource |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardProbeTests` |
| `probe-r2` | argv as `probe`, only after a tuning change (analyze F11) |
| `resource-write` | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardProbeTests/writeCurriculum` |
| `host-core`, `host-core-r2`, `host-core-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests` (r1, r2 with the "RECORD" pin print the digest; r3 after pinning; a failed run takes the next free `-rN`, analyze F6) |
| `documented-decls`, `documented-decls-r2` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1703-po-api.txt --update` (prints `UNDOCUMENTED` per public declaration without `///` and exits 1 on any; writes the git-ignored `.build/` file instead of comparing; working tree, before commit 2; analyze F2, F13) |
| `documented-api`, `documented-api-r2` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhotonOrchard/Core` (name check; `-r2` only after a source change at T-041; analyze F11) |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardCoreTests --result-name r03g1703-core-27` (then `sim-26.5`, `r03g1703-core-26`) |
| `vc-27`, `vc-26` | precedent R03-G14-03: `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --only-testing VisualCoreMathTests/LatticeSymmetryTests --result-name r03g1703-vc-27` (then `sim-26.5`, `r03g1703-vc-26`) |
| `round03-curricula` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` (earlier digests unchanged) |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` (no warning in a new file) |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|PolarWaveglass\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|ColorVaults\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` (group c's filter read from `ci.yml` at run time) |
| `ci-mirror-d`, `ci-mirror-c-r2` | only after a move (below): group d's filter, then group c's new filter, each under `timeout 540` |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `script-tests-a`, `-b`, `-c` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'` (each alone) |
| `docs` | `python3 scripts/validate_docs.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, before seal and record) |

- **Order.** `baseline`, `baseline-package`; agent C's lift installed → (`host-math`) → `host-vc`,
  `documented-api-math`, `api` → commit 1 (lift, tests, baseline). Agents A and B installed with the bootstrap `{}`
  resource and the `Package.swift` entry → `build` → `host-bootstrap` (diagnostic) → `probe` → `resource-write` →
  `host-core`, `host-core-r2` (equal printed digests) → pin → `host-core-r3` → `documented-decls`, `documented-api`,
  `type-check-scan` (working tree) → commit 2 (sources, tests, resource, `Package.swift`, pin) → `core-27`/`core-26` and
  `vc-27`/`vc-26` (parallel pairs) → `round03-curricula`, `ci-mirror-c` → reference chunks and script tests alone →
  `docs` → `catalog` last.
- **CI group c (spec clarify Q5):** `PhotonOrchard` is in `round03-host-tests` group c, whose local mirror took 380.2 s
  at R03-G17-02 and 382.0 s at R03-G18-02 (`.autonomy/migration/checks/R03-G18-02.ci-mirror-c.json`, the latest);
  headroom 158 s under 540 s, shared with Color Vaults' curriculum (R03-G16-03, group c, not yet measured). Budget:
  each new Photon Orchard suite at most 60 s as reported in the mirror log ("Suite … passed after"), each test case
  under 30 s, the mirror at most 459 s (85 % of 540). Move procedure: if `ci-mirror-c` exceeds 459 s or any case
  reaches 30 s, the lead removes `PhotonOrchard` from group c's filter and appends it to group d's
  (`'SpectrumGarden|SurfaceSonata|InterferenceOrchard'`, 213.1 s at R03-G15-03) with a dated `ci.yml` comment naming
  the measured time, as R03-G14-03 and R03-G15-03 did; then records `ci-mirror-d` and `ci-mirror-c-r2`, each exit 0
  under 540 s. The lead alone edits `ci.yml`; a concurrent Color Vaults move is a separate commit. Rerun `ci-mirror-c`
  before judging (later gates may have added group-c tests).
- **Fixtures:** recipes in code; the standard seed; a test-only small manifest (research D9) for refusals, exhaustion
  and the cross-band duplicate; the three spec counterexamples are the committed levels `r03-g17-cx-spare`
  (`PhotonSolverFixtures.cxSpare`), `r03-g17-cx-still` (`PhotonSolverFixtures.cxStill`) and `r03-g17-cx-flag` /
  `r03-g17-cx-tight` (`PhotonSolverFixtures.cxFlag`, `.cxTight`), plus their recipe forms (cx-spare with hidden target
  [3, 3, 2]; cx-still with hidden target +y, directions [1, 0, 4, 0, 2]). No placeholder levels. Pins follow the
  RECORD rule (spec clarify Q9).
- **Deterministic fixture format:** the stored catalog is the canonical `CurriculumDocument` bytes
  (`CanonicalJSON.encoder`, sorted keys, one LF); authored recipes and test recipes are Swift values built by plain
  initializer calls with typed array literals (no nested-closure literals: CI type-check rule); expected numbers come
  from the spec's model tables; generated expectations are read from the stored resource, never re-derived from the
  model.
- **References:** the solver and an independent certificate re-check on all 100 levels; the brute force
  `PhotonSolverFixtures.brute(_:start:)` (PhotonOrchardSolverTests.swift:367), which judges every setting of
  `OrchardFixtures.allSettings` (PhotonOrchardTestFixtures.swift:374) with the independent plain judgement
  `OrchardFixtures.plainJudge` (line 317) only, must find exactly the stored target, and the public
  `PhotonOrchardField.physicalJudge` over the same settings must solve exactly that one (FR-R03G1703-006);
  `PuzzleValidator.certify` agrees when a `PuzzleLevel<PhotonOrchardPuzzle>` with the stored turns, uniqueness
  `.goal` and `FairnessBudget(minLength: 1, maxLength: max(moveCount, 3 · turnable + 4), maxBranching: 2 · turnable,
  nodeBudget: FairnessBudget.maxNodes)` gives verdict `.valid`, `solvedStates == 1`, `shortest == moveCount` and
  `explored == settingCount` (every setting lies within 3 turns per prism on the ring of 6; 2 more allow the detour
  round the solved state, as Interference Orchard's 9 + 4); the screen against the solver's count; resource byte
  equality with a fresh compile (each band in one case through `compileBand`, one generated slot per band through
  `compileSlot`).
- **Digest pin:** `PhotonOrchardCurriculumTests` reads the pin through a non-failing path: while it is "RECORD" the
  test prints `PROBE curriculum-digest <value>` and passes (as `InterferenceOrchardCurriculumTests.swift:794`); never
  `OrchardFixtures.checkPin` (line 49), which records an Issue on "RECORD". The gate is not sealed with "RECORD".
- **Resource bootstrap:** until the first compile the resource holds `{}` in the working tree only; the
  `Package.swift` entry is committed together with the generated file, the sources and the tests, in one commit (as
  8e5e58387 for R03-G15-03); nothing is pushed in between. `tick_task` commits the whole tree, so the tasks of that
  commit are ticked inside it.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only (`PhotonOrchardCoreTests`,
  `VisualCoreMathTests/LatticeSymmetryTests`).
- **Device automation prepared but disabled:** none for this feature (pure logic; Rule 5 and constitution V). No
  `VC_RUN_AUDITS`, no device destination, nothing to enable after ImplementationLock-100.

## Rollback

Revert the commits. The change is additive (new files, one resources entry, 7 baseline lines).

## Parallel work and ownership

- **The lead:** `Package.swift`, the probe test (with the `VC_WRITE_CURRICULUM` switch and the walk = trace check of
  clarify Q2 per band), the generated resource, the digest pin, the API baseline update, tuning of the standard
  manifest's attempt limits, the READMEs and documents, every run, pin, tick and commit.
- **Agent A:** `PhotonOrchardCompiler.swift` and `PhotonOrchardCompilerTests.swift` (level build, walk, generation,
  trace level, twin, screen, repair, start, acceptance, geometry key, ideas, compile, compileBand and compileSlot, the
  three counterexamples, the small manifest).
- **Agent B:** `PhotonOrchardCurriculum.swift` (ideas, recipe, band shape, manifest, entry, error, catalog, digest,
  encoding, decode, load), `PhotonOrchardCurriculum+Authored.swift` (the 10 authored recipes of the spec table,
  checked on the model `g1703/authored.json`) and `PhotonOrchardCurriculumTests.swift`.
- **Agent C:** `LatticeSymmetry.swift` and `LatticeSymmetryTests.swift` (shape, maps, order, counts, the 14-size
  oracle of clarify Q1).

One writer per file; agents draft in scratchpad copies, never build, test, commit or push; the lead retests every
draft before a task is ticked. Model files: `InterferenceOrchardCompiler.swift`, `InterferenceOrchardCurriculum.swift`,
`InterferenceOrchardCurriculum+Authored.swift`, `InterferenceOrchardProbeTests.swift` and their tests (R03-G15-03);
`GridSymmetry.swift` and `GridSymmetryTests.swift` (R03-G12-03) for the lift.

## Pre-mortem (chromatic logic visual complexity as it bears on a compiler)

| Risk | What catches it |
|---|---|
| A turnable prism off every beam: 6 settings show the same orchard (counterexample 1) | Turnable prisms drawn among beam prisms; the trace level and the twin test (`firstTwin`, key = the beams of `readout`) before any repair: `twin`; the decoder refuses a stored turnable prism off every path |
| A competitor whose beams enter only objects (counterexample 2): a "right" orchard the game calls wrong | The screen steers the leaf repair; nil → `ambiguous`; acceptance only on the solver's count 1 and certificate |
| Two beams of one colour cross one fruit or prism and the player cannot tell which beam ripens it | A shared fruit takes only the first beam's hue (`clash` otherwise); the walk equals `trace` beam for beam, so what the scene draws is what the rules judge |
| A mirrored, axis-swapped, hue-rotated, hue-reflected or relisted copy passes as new (SC-R03G1703-003) | The key over `LatticeSymmetry` images × 24 hue maps with sorted rows; authored 8 and its six copies share one key and are refused `duplicate` |
| The ring of 6 is not mirror-symmetric, so an image changes move counts and a key image is mistaken for a different level | Starts, budgets and moves are not keyed; tests: every image of a catalog level keeps 1 solution; moves compared only where the spec states them (authored 8's copies, 6 each) |
| A one-layer lattice: the z reversal repeats every cell image | Repeated images only repeat key candidates (`leastFingerprint` takes the least); the oracle counts 8 of 16 distinct cell maps on 3 × 3 × 1 |
| Generated levels use an idea before its band (`bruise` before band 4, `lift` in a flat band) | `untaught` through `CurriculumIdeas.isTaught`; bands 1 … 3 are flat and the construction never draws ±z in a flat lattice |
| Three beams, eight prisms and eight leaves in a 5 × 4 × 3 lattice overload the eye in band 5 | Band shapes cap emitters (1 → 3), turnable prisms (1 → 3), decoys (0 → 2) and leaves (Most 0 → 8); R03-G17-04/05 portray hue with `HueGlyph` as the secondary code |
| A witness longer than its budget, or a flagged level that solves (counterexample 3) | Final budget = moves + slack; `PhotonOrchardReplay.verify` (`unverified`); the decoder refuses such a stored entry |
| The new resources entry, files or the lift change an earlier curriculum or API | Every earlier curriculum test pins its digest (`round03-curricula`); `api` shows only the 7 `LatticeSymmetry` lines |

## Complexity Tracking

No constitution violation; nothing to justify.
