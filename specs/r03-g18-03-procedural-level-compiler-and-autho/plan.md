# Implementation Plan: R03-G18-03 — Wavefront Weaver: procedural level compiler and authored curriculum

**Branch**: `r03-g18-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-25) and the committed sources at
62cfe12b2 (unchanged through 0b36abcc3 for `WavefrontWeaver/`, `VisualCoreMath`, `VisualCoreSimulation`,
`Package.swift` and `ci.yml`; `git diff --stat 62cfe12b2 HEAD` over those paths is empty).

## Summary

This feature adds three game files and one generated resource to `WavefrontWeaverCore`; nothing is lifted into
VisualCore (spec clarify Q1, Q7):

- **`WavefrontWeaverCompiler`.** It draws every generated level from a hidden placement in the draw order of spec
  clarify Q2 and its nine normative details (lattice, wavelength and role pattern; source cells; rocks; the first
  target, the residue phases that make it a node, further targets among the nodes, forbidden cells among the quiet
  cells; the pair-swap twin test; the probe at the hidden placement after its first listed move and the
  node-separating repair; the walked start; solve and accept); keys a level by the least fingerprint over at most 48
  lattice-symmetry images (`LatticeSymmetry`, lifted at R03-G17-03 for this game); and accepts a level only through
  the shared `CurriculumAcceptance.accept` after the R03-G18-02 solver proves one weaving placement with a
  certificate, a `stranded` result being refused first with the game's own reason.
- **`WavefrontWeaverCurriculum`.** The manifest (id "wavefront-weaver", seed 0x000048bc147bed29, 5 band shapes, 10
  authored recipes), the catalog of 100 entries with its digest, world, tier and variety, and the stored JSON resource
  `WavefrontWeaverCurriculum.json` that the app loads and verifies (the decode order of spec "Stored catalog
  refusals", with the six Wavefront Weaver checks W1 … W6).
- **`WavefrontWeaverCurriculum+Authored`.** The 10 authored recipes of the spec table, found and checked on the lead's
  model.

The design mirrors R03-G17-03 (Photon Orchard) file for file, as that gate became after its analyze (F1 … F27) and
implement (research §Tuning there), with its lessons applied up front. Each band recompiles in one test case through
`compileBand`, and one generated slot per band also through the shared `CurriculumBandFiller.fillOne`
(`compileSlot`; FR-R03G1803-010). No change to the R03-G18-01/02 files, their public API or their pins.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G18-01/02 Core: `WavefrontWeaverLevel` with its validating initializer
  `init(version:id:size:wavelength:sourceCells:sourcePhases:anchored:locked:rockCells:targetCells:forbiddenCells:`
  `budget:certifiedImpossible:) throws(WavefrontWeaverError)` (order version, id, size, wavelength, sources,
  anchored, locked, rocks, targets, forbidden, cells, budget, then `startSolved` on the built level), `decode`,
  `fingerprint`, `canonicalData`, `latticeSize`, `waveNumber`, `cells`, `cellIndex`, `startState`, `isRock`;
  `WeaveState` (`positions`, `phases`, `line`); `WavefrontWeaverField` `readout` (`nodes`), `physicalJudge`, `moves`,
  `applied`, `domainSizes`, `state(_:values:)`, `sourceID`, `source(_:id:)`; `WeaveJudgement.canonicalText`;
  `WeaveMove`; `WavefrontWeaverPuzzle(level:)` with `moves(in:)`, `apply`, `isBoard(_:)` (an instance method);
  `WavefrontWeaverSolver.solve(_:start:budget:)`, `defaultBudget` 4,000,000, `certificateLimit` 65,536;
  `WeaveSolverResult` (`solved`, `trivial`, `stranded`, `unsolvable`, `undecided`), `WeaveWitness`, `WeaveContrast`,
  `WeaveSolverError`; `WavefrontWeaverReplay` `verify`, `verifyCertificate`, `actions(for:in:)`. VisualCoreSimulation:
  `SeededRandom` (`int`, `Equatable`), `SeedDerivation`, `PuzzleWalk.walk`, `PuzzleReplay.replayed`,
  `PuzzleValidator.certify`, `PuzzleLevel`, `FairnessBudget`, `CurriculumAcceptance`, `CurriculumSolveSummary`,
  `CurriculumBandAssembly` with `joinBands`, `CurriculumBandFiller` with `fillOne`, `CurriculumRejection`,
  `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` with `decodeCatalog`, `CurriculumRepair` with
  `CurriculumProbe`, `CurriculumDraw.competitor`, `CurriculumIdeas` (`isTaught`, `firstTwin`), `CanonicalJSON`
  (`encoder`, `fingerprint`, `leastFingerprint`), `LevelVarietyPlanner`, `ProductRefutation` (`solutions`).
  VisualCoreMath: `GridPoint` (`stepped(along:)`, `isInside(size:)`, `manhattanDistance(to:)`), `LatticeAxis`,
  `LatticeSymmetry`, `CyclicProfile.travelIndex`, `RingTurns.wrapped`, `DialTurn`. Exact signatures with file and line
  are in [contracts/curriculum.md](contracts/curriculum.md). No new package dependency.
- **Storage:** one bundled resource, `WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json` (schema 1), the
  first resource of `WavefrontWeaverCore`.
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009).
- **Performance Goals:** measured, not asserted on CI. Model (spec grounding and clarify): 41, 49, 64, 105 and 343
  attempts per band for the full catalog; solver work at most 2,962 per attempt; at most 6,912 placements and 192
  certificate entries per catalog level; at most 48 key images; at most 9 solves per attempt (8 repair rounds); the
  model compiles the catalog in 0.4 s. Estimated Swift times (model × 13, the Photon Orchard factor): full compile
  about 5 s (band 5 about 3.4 s), CI probe test about 7 s, whole-catalog proof about 9 s, about 21 s of new suites.
  Budget: every test case under 30 s on the host, every new Wavefront Weaver suite at most 60 s in the group-c mirror
  log; loading the resource well under 1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only;
  no change to existing behaviour (the R03-G18-01/02 pins, every earlier curriculum digest and the VisualCore API
  baseline unchanged).
- **Scale/Scope:** 3 new game source files (compiler, curriculum, authored recipes), 1 generated resource, 3 new game
  test files (one the probe); a `Package.swift` resources entry; no VisualCore file.

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged).* Constitution 2.21.0.

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G18-04/05 render these levels on the existing ANGLE path. | PASS |
| II App-neutral public API | Nothing added to VisualCore (no lift, Q7); the API baseline is unchanged (`api`); game API in `WavefrontWeaverCore`, `///` on every public declaration (`documented-decls`); no proposed name exists under `Packages/` or `Apps/` (checked 2026-12-25, 0 files each). | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks (CLAUDE.md rule 13). | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS |
| IV Host-testable, test-first | Every new function has host tests written with it by the same agent; the five first drafts and the three counterexamples are committed fixtures with model values. | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS |
| VI Evidence over assertion | Certificate re-check, plain placement count, plain breadth-first depth and `certify` on all 100; witness replay through the public play; node helper equal to the field's readout; pair rule equal to an every-permutation test; digest on 3 platforms; resource byte equality; model figures labelled as model. | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-validated by `WavefrontWeaverLevel.decode`, the move rows, W1 … W6, the schema, the entry count and positions and the digest; refusals `r3-g18.curriculum`. | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written as recipes checked on the lead's model; no external content. | PASS |
| XI One app, stable identity | Extends `WavefrontWeaverCore`; no target, bundle id, scheme or store listing. | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later (R03-G18-04/05). | PASS |

CLAUDE.md rule 13 (reuse): every game-free step uses the committed shared filler (with `fillOne`), assembly (with
`joinBands`), repair loop, competitor pick, idea gate, twin search, manifest check, walk, replay, least fingerprint,
`LatticeSymmetry`, text, document (with `decodeCatalog`) and acceptance (research D1). The hidden-placement draft and
its phase rule, the pair-swap settings, the node-separating repair, the ideas and the key's image layout are game rules
and stay in `WavefrontWeaverCore`. The rule's "API baseline update" is satisfied by an unchanged baseline (`api`).

## ADR statement

No new ADR. The feature adds game logic inside an existing experience module, within ADR-0009 (one app) and ADR-0010
(constitution 2.0.0).

## Architecture

```text
WeaveCurriculumManifest.standard (id "wavefront-weaver", seed 0x000048bc147bed29, 5 WeaveBandShape, 10 WeaveRecipe)
  └─ WavefrontWeaverCompiler.compile(manifest)            (internal compile(_:onBand:) prints per band in the probe)
       CurriculumBandAssembly.joinBands(bandCount 5, band: compileDetailed, key: geometryKey, position)
       per band b: CurriculumBandAssembly.assemble(...,
                     check: authored recipe i → twin → repaired (0 rounds: frozen | invalidLevel | probe reasons |
                            ambiguous) → level ("ww-key", 60) → accept(moves 1...12, own slack) → taught? → unseen?
                            or .recipe(index:reason:)
                     candidate (random from the filler; one slot also via CurriculumBandFiller.fillOne): {
                       recipe = generate(shape, &random)          // spec clarify Q2 steps 1-6, the single source
                         blocked | twin
                       CurriculumRepair.repaired(recipe, maxRounds 8,
                         probe: firstMove → probe start (none: frozen) → probe level ("ww-key", 60; invalidLevel)
                                → solve(probe level, start: hidden) → settled | ambiguous(goal, certificate solutions)
                                  | uncertified | targetFails | unsolvable | undecided,
                         repair: a target on the first hidden node no competitor node (while < mostTargets),
                                 else a forbidden cell on the first competitor node (while < mostForbidden), else nil)
                       n = int(shape.walk); moves = PuzzleWalk.walk(WavefrontWeaverPuzzle(probe level), hidden, n)
                         nil → walk; start = PuzzleReplay.replayed(…, moves, from: hidden)
                       level = level(from: recipe at start, "ww-key", 60) ?? invalidLevel
                       accept(level, hidden, shape.moves, slack) → rejection | witness
                       CurriculumIdeas.isTaught(ideas, band b, introduction) false → untaught
                       "ww-key" fingerprint or geometry key in seen → duplicate
                     })
                   → authored values, then generated sorted by (moveCount, "ww-key" fingerprint); ids ww-001 …;
                     rebuilt with final id and budget = moves + slack; world, tier, variety, slot, attempt per entry
       entries → WavefrontWeaverCurriculum (digest via CurriculumText.catalogDigest)
  catalog.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/WavefrontWeaverCurriculum.json
                    ⇄ load() = CurriculumDocument.decodeCatalog(data, schema 1, as: WeaveCurriculumError.self, ...)
accept: physicalJudge(level, hidden) == .woven? (targetFails) → WavefrontWeaverSolver.solve(level, start: nil,
        budget 4,000,000) (a thrown WeaveSolverError is invalidLevel) → stranded? (stranded, before the shared call)
        → CurriculumAcceptance.accept(witness, kind, summary, moves, slack, largestBudget 60,
          replays: WavefrontWeaverReplay.verify on the level rebuilt with budget moves + slack, flag kept)
geometryKey: CanonicalJSON.leastFingerprint over LatticeSymmetry.symmetries(of: size) (8, 16 or 48)
             images {forbidden, rocks, size, sources [x, y, z, φ, anchored, locked], targets, wavelength}, rows sorted;
             ?? CanonicalJSON.fingerprint(identity image)
```

The sketch names the steps only; the draws and their order are spec clarify Q2's and its nine details (the single
source, not restated here or in the contract). The hidden placement never becomes a level (the initializer refuses a
weaving start, `startSolved`), so the draft and the twin test read nodes through an internal helper built on the same
shared primitives as the field, and the tests require it equal to `WavefrontWeaverField.readout(probeLevel,
state).nodes` (research D2). The probe start, and so the probe level, exists only after the twin test; the walk runs
on the probe level of the repaired recipe (its moves never read the level's start, targets or forbidden cells).

### Call and data flow

1. The test target (never the app) calls `compile`, `compileBand` or `compileSlot`; the shared filler hands each
   attempt a `SeededRandom` seeded from the manifest seed, the global level index and the attempt index
   (`SeedDerivation`; level seed `derive(S, index: 20 · band + position)`, attempt k `derive(levelSeed, index: k)`).
2. `draft` draws only from that source, one `int` call per count and per list choice even for one value, in the
   order of clarify Q2 detail 1; cells are listed x fastest; phases are `RingTurns.wrapped(−(12 / λ) · d, count: 12)`;
   node lists come from the internal `nodes(_:wavelength:state:)` over every cell, rocks included, filtered after.
3. `twin` walks the legal pair swaps (pairs i < j in lexicographic order; both movable, and both tunable or of equal
   phase) through `CurriculumIdeas.firstTwin` with the key = the node list over every cell (no draw).
4. `CurriculumRepair.repaired` alternates the probe (first listed move from the recipe, probe level, solve from the
   hidden placement) and the repair; the competitor comes from `CurriculumDraw.competitor` over the certificate's
   solutions (odometer order, `domainSizes` order) and is read back with `WavefrontWeaverField.state(_:values:)`.
5. The walk length is drawn, then `PuzzleWalk.walk` (one draw per completed step) and `PuzzleReplay.replayed` give the
   start; the level is built there.
6. `accept` refuses `stranded`, then builds the `CurriculumSolveSummary` through `CurriculumAcceptance.accept` and
   returns the witness or the first rejection; no move-count equality check (Q4).
7. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier,
   variety, slot and attempt; `joinBands` refuses a geometry key repeated across bands; `encoded()` writes the
   resource when `VC_WRITE_CURRICULUM` is set in the probe test.
8. The app (a later feature) calls `WavefrontWeaverCurriculum.load()`: resource bytes, schema, every level's
   canonical decode, the move rows, W1 … W6, the entry count and positions, the authored flags, the digest; any
   refusal is `WeaveCurriculumError` with reason code `r3-g18.curriculum`.

### Package dependency graph

```text
VisualCoreMath (GridPoint, LatticeAxis, LatticeSymmetry, CyclicProfile, RingTurns, DialTurn)
      ▲                    ▲
      │            VisualCoreSimulation (SeededRandom, PuzzleWalk, PuzzleReplay, Curriculum*, CanonicalJSON)
      │                    ▲
      └──── WavefrontWeaverCore (+ compiler, curriculum, authored recipes, resource) ◄── WavefrontWeaverCoreTests
```

`Package.swift` gains `resources: [.copy("Resources/WavefrontWeaverCurriculum.json")]` for `WavefrontWeaverCore`
(`Packages/ExperiencesRound03/Package.swift:174-177` declares the target with `path: "WavefrontWeaver/Core"` and no
resources today), as `PhotonOrchardCore`'s `resources` line 188. No product, target or test target is added;
`WavefrontWeaverCore` already depends on both VisualCore products.

### XcodeGen

No change. `project.yml` lists the package `ExperiencesRound03` (line 30) but not the `WavefrontWeaverCore` product,
which joins at the integration gate X-R03-G18; a resources entry needs no project regeneration.

### Context lifecycle and CPU/renderer isolation

None: no GL context, no Metal, no threads of its own. In the tests each band compiles once per process: one
parameterized case per band (`compileBand`) and one per band for `compileSlot`; the stored catalog is decoded once
into a `static let` of the curriculum suite and shared by its proofs; the full `compile` runs only in the probe's
write path. Pure logic only: no shader, scene or renderer file changes in this feature; the scene compiler
(R03-G18-04) and lighting (R03-G18-05) later portray its levels from the stored resource and own every visual
acceptance. No Swift/GLSL boundary.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g18-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md         # the Wavefront Weaver compiler and curriculum
├── checklists/
└── tasks.md                        # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change (as installed, 2026-12-25) | Owner |
|---|---|---|
| `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverCompiler.swift` | new, 1,190 lines (fb8983bda) | agent A |
| `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverCompilerTests.swift` (with `struct WeaveFirstDraft` and `enum WeaveCompilerFixtures`) | new, 1,410 lines (fb8983bda) | agent A |
| `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverCurriculum.swift` | new, 951 lines (fb8983bda) | agent B |
| `Packages/ExperiencesRound03/WavefrontWeaver/Core/WavefrontWeaverCurriculum+Authored.swift` | new, 165 lines (fb8983bda) | agent B |
| `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverCurriculumTests.swift` | new, 1,961 lines (fb8983bda) | agent B |
| `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverProbeTests.swift` | new, 471 lines (fb8983bda) | lead |
| `Packages/ExperiencesRound03/WavefrontWeaver/Core/Resources/WavefrontWeaverCurriculum.json` | new, generated by `resource-write`: one line, 72,707 bytes, digest 83abe769… (fb8983bda) | lead |
| `Packages/ExperiencesRound03/Package.swift` | modify: `resources: [.copy("Resources/WavefrontWeaverCurriculum.json")]` on `WavefrontWeaverCore` (fb8983bda, its own hunk) | lead |
| `README.md`, `docs/automatedtesting.md` | modify (1b5db27a3; README again at record) | lead |
| `.github/workflows/ci.yml` | none: group c's filter already names `WavefrontWeaver` and `ci-mirror-c` passed, so no group-d move | lead |

The interface between agents A and B is the contract ([contracts/curriculum.md](contracts/curriculum.md)): B's types
(`WeaveRole`, `WeaveIdea`, `WeaveRecipe`, `WeaveBandShape`, the manifest, the entry, the error, the catalog) are what
A's compiler reads and returns; A's internal helpers that B's tests call through `@testable` (`recipe(of:)`,
`seenKeys(of:)`, `checkAuthored`, `placed`, `varieties`, `nodes`, `firstMove`) and those the lead's probe calls
(`draft`, `probeStart`, `probeLevel`, `probe`, `repaired`, `started`, `candidate`, `isTaught`, `nodes`, `firstMove`)
are named there with their installed signatures (`pairSwaps` is called by no test; the twin rule is tested through
`twin`); A's test-side `enum WeaveCompilerFixtures` (the small key-disjoint manifest, the exhausted shape, the
counterexample recipe forms, the five first-draft fixtures, the every-permutation twin helper `relabelTwinAny`) is
what B's tests and the lead's probe reference (B's tests: `smallManifest()`, `exhaustedShape`, `cxPairRecipe`,
`relabelTwinAny`; the probe: `relabelTwinAny`). B's `WeaveCurriculumManifest.standard`, `standardAuthored` and the
`keyID`, `keyBudget`, `moveBounds`, `perBand` and `authoredPerBand` constants are what A's compiler and tests read.

## Fail-closed paths and numeric stability

- **Integers only.** Cells through `GridPoint`, distances through `GridPoint.manhattanDistance(to:)` (at most 9 in a
  4 × 4 × 4 box), arrivals through `CyclicProfile.travelIndex` and `RingTurns.wrapped` onto residues 0 … 11, hidden
  phases (−(12 / λ) · d) as non-negative residues 0 … 11 through `RingTurns.wrapped` (Swift `%` keeps the sign and
  the level refuses a negative phase, `sources`; clarify detail 2), symmetry images through `LatticeSymmetry` (exact
  integer maps), keys canonical JSON of integers; the only `Double` values are the variety record of the shared
  planner, kept out of the digest (Q9).
- **Recipes.** Every drawn value lies inside the R03-G18-01 ranges; the level initializer validates it; a refused
  generated recipe is `invalidLevel`, a refused authored one `.recipe(index:reason:)` with the level's reason code.
- **Draft.** `blocked` ends a draft before any level exists (no free cell for a rock; a guard: at most 3 sources and
  3 rocks in at least 9 cells); a target or forbidden list stops short without a draw when no cell is left.
- **Twins.** A legal pair swap whose node list equals the hidden placement's is refused (`twin`) before any probe,
  walk or solve; an authored one refuses the compilation (`recipe(index:reason: "twin")`, counterexample 1).
- **Probe.** No listed move from the hidden placement: `frozen`; a refused probe level: `invalidLevel`; a thrown
  solver error: `invalidLevel` (unreachable for a draft: the hidden placement is a board of the probe level); the
  solve from the hidden placement must be `trivial` with a certificate (`uncertified`) and one solution (`settled`),
  else `ambiguous` with the certificate's solutions; `solved` (`targetFails`), `unsolvable`/`stranded`
  (`unsolvable`), `undecided` (`undecided`).
- **Repair.** Changes only the target and forbidden lists (appended at the end), so the hidden placement stays woven
  and the competitor loses; nil past "Most T" and "Most F" or with no separating cell (`ambiguous`).
- **Uniqueness.** Accepted only with a certificate and a solution count of 1 from the solver; the tests re-check every
  certificate with `WavefrontWeaverReplay.verifyCertificate` and count every placement with the plain judgement.
- **Reachability.** By construction (every move has a reverse) and by proof: the witness is the breadth-first
  shortest list from the walked start, `WavefrontWeaverReplay.verify` replays it through the play within the final
  budget, and the plain breadth-first depth equals its length; `stranded` is refused before the shared call.
- **Search bounds.** Solver budget 4,000,000 per solve (the model's catalog needs at most 2,962); certificates at most
  65,536 entries (at most 6,912 placements in the model catalog); at most 8 repair rounds (9 solves); walk at most 12
  steps in the standard shapes (60 by the shape bounds); attempts per level bounded by the shape (2,000 in the standard
  manifest, at most 10,000); at most 48 key images per level.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; `load` refuses another
  schema, a wrong digest, an entry count other than 100, an entry out of position, band or authored flag, or any
  malformed field, level, move row or W1 … W6, with reason code `r3-g18.curriculum`. A band that cannot be filled
  never replaces the stored resource (the write runs only after a full compile).

Error codes: `WeaveCurriculumError` (`manifest`, `shape(band:reason:)`, `recipe(index:reason:)`,
`exhausted(band:level:rejections:)`, `schema(Int)`, `digest`, `resource`), `reasonCode` "r3-g18.curriculum"; the
level's own "r3-g18.<code>" reasons appear inside `recipe(index:reason:)`; the solver's "r3-g18.solver" never escapes
(mapped to `invalidLevel`).

## Memory budget

Bounded by the solver: at most 65,536 certificate entries per solve (`certificateLimit`; the model's largest catalog
certificate holds 192) and one packed state plus two parent records per discovered state (at most a few thousand
per catalog solve; the model's plain reachable count is at most 6,192). The draft, the twin test and the repair hold at
most 64 cells and a node list of at most 64 cells per placement; the key holds at most 48 images of at most 1 + 4 + 16
+ 8 + 8 rows of at most 6 integers if collected first, one at a time if generated lazily (research D8). The resource
is estimated at 80 … 120 KB (100 entries of about 0.8 … 1.2 KB; Photon Orchard's is 74,117 bytes) against the 1 MB
guardrail; its byte count goes to research §Tuning. One decoded catalog in memory; certificates are not stored.

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G18-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground or as bounded background runs, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat 62cfe12b2 -- Packages/ExperiencesRound03/WavefrontWeaver Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreSimulation` (before agents install; 62cfe12b2 is the spec's read commit and equals HEAD 0b36abcc3 for these paths; the working-tree form ignores untracked files, so it runs before T-002 creates the bootstrap resource) |
| `baseline-head` | `git diff --exit-code --stat 62cfe12b2 HEAD -- <the same three paths>` (HEAD equality; before T-002) |
| `baseline-package` | `git diff --exit-code --stat 752f488a5 -- Packages/ExperiencesRound03/Package.swift` (its last change, Photon Orchard's `resources` hunk; if another gate commits a hunk first, the then-last commit is named and the reason noted) |
| `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` (after installing agents A and B with the bootstrap `{}` resource and the `Package.swift` entry) |
| `host-bootstrap` | diagnostic only, never sealing: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests --skip WavefrontWeaverCurriculumTests` with the bootstrap `{}` resource |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverProbeTests` (CI mode, as in CI: each band stops at 20 accepted; ran 2026-12-25, 8.6 s of tests, attempts 28, 73, 78, 165, 545 = model) |
| `probe-full` | `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverProbeTests` (the one-off 1,000-attempt grounding per band of spec clarify on the Swift compiler, T-R03G1803-023; ran 2026-12-25, 18.6 s of tests) |
| `probe-r2` | argv as `probe`, only after a tuning change |
| `resource-write` | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverProbeTests/writeCurriculum` |
| `host-core`, `host-core-r2`, `host-core-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests` (r1, r2 with the "RECORD" pin print the digest; r3 after pinning; a failed run keeps its record and the next run takes the next free `-rN`) |
| `documented-decls`, `documented-decls-r2` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver --baseline .build/r03g1803-ww-api.txt --update` (prints `UNDOCUMENTED` per public declaration without `///` and exits 1 on any; writes the git-ignored `.build/` file instead of comparing; working tree, before the curriculum commit; 147 public declarations at plan time, 222 after the gate (both runs' logs: "public declarations: 222; undocumented: 0")) |
| `documented-api`, `documented-api-r2` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/WavefrontWeaver/Core` (name check; `-r2` only after a later source change) |
| `api` | `python3 scripts/check_public_api.py` (no `--update`: the VisualCore baseline must be unchanged, no lift; exit 0) |
| `round03-curricula` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` (earlier digests unchanged; the new suite included) |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` (no warning in a new file) |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverCoreTests --result-name r03g1803-core-27` (then `sim-26.5`, `r03g1803-core-26`) |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|ColorVaults\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` (group c's filter re-read from `ci.yml` at run time) |
| `ci-mirror-d`, `ci-mirror-c-r2` | only after a move (below): group d's filter, then group c's new filter, each under `timeout 540` |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `script-tests-a`, `-b`, `-c` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'` (each alone, no run-check or tick meanwhile) |
| `docs` | `python3 scripts/validate_docs.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, before seal and record) |

- **Order.** `baseline`, `baseline-head`, `baseline-package`; agents A and B installed with the bootstrap `{}` resource
  and the `Package.swift` entry (working tree) → `build` → `host-bootstrap` (diagnostic) → `probe`, `probe-full` →
  `resource-write` → `host-core`, `host-core-r2` (equal printed digests) → pin → `host-core-r3` → `documented-decls`,
  `documented-api`, `api`, `type-check-scan` (working tree) → one commit (sources, tests, resource, `Package.swift`
  hunk, pin) → `core-27`/`core-26` (a parallel pair) → `round03-curricula`, `ci-mirror-c` → reference chunks and
  script tests alone → `docs` → `catalog` last.
- **Shared files.** `Package.swift`, `README.md`, `docs/automatedtesting.md` and `ci.yml` are staged by own hunks only,
  after reading `git diff -- <file>` (other gates may hold hunks: `git diff -U0` cut + `git apply --cached
  --unidiff-zero`); other gates' uncommitted round-three sources are compiled into host runs, so `build` passes first.
  `.build-typecheck/` is git-ignored (`.gitignore:68`) and is never staged; no whole-tree commit runs while it
  exists.
- **One commit.** Sources, tests, the generated resource and the `Package.swift` entry are committed together (the
  bootstrap `{}` exists in the working tree only); nothing is pushed in between. `tick_task` commits the whole tree,
  so the tasks of that commit are ticked inside it with explicit paths.
- **CI group c (spec clarify).** `WavefrontWeaver` is in `round03-host-tests` group c; its local mirror took 297.5 s
  at R03-G16-03 (`R03-G16-03.ci-mirror-c-r3`, after Polar Waveglass moved to group d; group d 324.0 s); with Photon
  Orchard's curriculum suites (about 14 s) and these (about 21 s, estimate) about 333 s. Budget: each new Wavefront
  Weaver suite at most 60 s as reported in the mirror log ("Suite … passed after"), each test case under 30 s, the
  mirror at most 459 s (85 % of 540). A suite over 60 s is split or trimmed (fewer probe attempts, never fewer catalog
  proofs) before any move. Move procedure: if `ci-mirror-c` exceeds 459 s or a case reaches 30 s, the lead removes
  `WavefrontWeaver` from group c's filter and appends it to group d's (`'SpectrumGarden|SurfaceSonata|`
  `InterferenceOrchard|PolarWaveglass'`) with a dated `ci.yml` comment naming the measured time, then records
  `ci-mirror-d` and `ci-mirror-c-r2`, each exit 0 under 540 s. Photon Orchard shares the headroom; whichever gate's
  mirror first passes 459 s moves its own game. Rerun `ci-mirror-c` before judging.
- **Fixtures:** recipes in code; the standard seed; the test-only `WeaveCompilerFixtures` (research D11): a small
  key-disjoint manifest for refusals, exhaustion and the cross-band duplicate, the exhausted shape, the counterexample
  recipe forms (cx-pair, cx-corner, cx-strand as a recipe), the five first-draft fixtures of spec "Model predictions"
  and `relabelTwinAny`; counterexample 3 uses the committed `WeaveSolverFixtures.cxStrand`, `.cxFlag`, `.cxTight`
  (WavefrontWeaverSolverTests.swift:92, 99, 106). No placeholder levels. Pins follow the RECORD rule (below).
- **Deterministic fixture format:** the stored catalog is the canonical `CurriculumDocument` bytes
  (`CanonicalJSON.encoder`, sorted keys, one LF); authored recipes and test recipes are Swift values built by plain
  initializer calls with typed array literals and loops (no nested-closure literals: CI type-check rule); plain
  `catch` on typed throws (never `catch let e as T`); expected numbers come from the spec's model tables; generated
  expectations are read from the stored resource, never re-derived from the model; draw counts are checked by
  comparing the generator with a fresh one advanced by that many `next()` calls (`SeededRandom` is `Equatable`;
  research D15).
- **References:** the solver and an independent certificate re-check on all 100 levels; the plain count
  `WeaveSolverFixtures.plainCount` (WavefrontWeaverSolverTests.swift:233; every value vector judged by the plain
  `WeaverFixtures.plainJudge`, WavefrontWeaverTestFixtures.swift:280) equal to 1, the plain breadth-first depth
  `WeaveSolverFixtures.plainNearest` (line 257) equal to the move count, and `PuzzleValidator.certify` with a
  `PuzzleLevel<WavefrontWeaverPuzzle>` of the stored moves, uniqueness `.goal` and `FairnessBudget(minLength: 1,
  maxLength: moveCount, maxBranching: 32, nodeBudget: FairnessBudget.maxNodes)` giving `.valid`, `solvedStates == 1`
  and `shortest == moveCount` (32 = 4 · (6 + 2), the most moves a state lists); the node helper against the field's
  readout; the pair rule against `relabelTwinAny`; resource byte equality with a fresh compile (each band in one
  case through `compileBand`, one generated slot per band through `compileSlot`).
- **RECORD pin rule (Q9):** `WavefrontWeaverCurriculumTests` reads the digest pin through a non-failing helper: while it
  is "RECORD" the test prints `PROBE curriculum-digest <value>` and passes (as `PhotonOrchardCurriculumTests`); never
  `WeaverFixtures.checkPin` (WavefrontWeaverTestFixtures.swift:47), which records an Issue on "RECORD". After
  `resource-write`, the first two exit-0 host runs that print the same digest are the pair; the lead pins it before the
  simulator runs; the first exit-0 run after the pin (`host-core-r3` or the next free `-rN`) is the tick evidence. The
  gate is not sealed with "RECORD".
- **Recorded expectations (clarify):** the model digest
  83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842 is never pinned; the write path prints
  `PROBE curriculum-model-digest equal` or `differ`, and every Swift digest line (`PROBE curriculum-line <index>
  <line>`) so the lead finds the first differing line against the model's `catalog.json` (research D13). The
  slot-2 entries' attempts (0, 1, 3, 4, 3 in bands 1 … 5) and ww-003's line start `be0cf6f8f0058b3449ce` are printed
  comparisons, not assertions. Hard expectations (no draw involved): the five first drafts with their draw counts and
  verdicts, the authored values of the spec table, authored 1's "ww-key" fingerprint start `35eaada716dc60ffed7c`,
  authored 8's `65a704ee12e564980658`, ww-001's stored fingerprint start `92ba12905b07cc131bc4` and its line end
  " 1 0,0,0p10", and ww-082's (authored 10's) line end " 8 1,1,1p10;3,3,0p0;0,3,0p2". A difference from the model is
  a planning finding to trace (first differing draw), never a reason to change the catalog or re-pin a model value
  untraced.
- **Probe output:** the probe prints each band as it finishes (`PROBE band <b> <name> …`, band index first), and the
  write path prints `PROBE compile band <b> seconds=<s>` after each band through the internal `compile(_:onBand:)`, so
  a silent run is located at once; no time is asserted.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only (`WavefrontWeaverCoreTests`), as
  a parallel pair after the curriculum commit.
- **Device automation prepared but disabled:** none for this feature (pure logic; Rule 5 and constitution V). No
  `VC_RUN_AUDITS`, no device destination, nothing to enable after ImplementationLock-100.

## Rollback

Revert the commit. The change is additive (new files, one generated resource, one resources entry); no VisualCore file
and no R03-G18-01/02 file changes.

## Parallel work and ownership

- **The lead:** `Package.swift`, the probe test (both modes, the `VC_WRITE_CURRICULUM` switch, per draft the pair
  rule against `relabelTwinAny`, the node helper against the readout and `firstMove` against the field's first listed
  move), the generated resource, the digest pin, tuning of the standard manifest's attempt limits, the README and
  documents, every run, pin, tick and commit.
- **Agent A:** `WavefrontWeaverCompiler.swift` and `WavefrontWeaverCompilerTests.swift` (level build, nodes, draft,
  generation, twin, first move, probe, repair, walk, acceptance, geometry key, ideas, compile, compileBand,
  compileSlot; `enum WeaveCompilerFixtures` with the small manifest, the exhausted shape, the counterexample recipe
  forms, the five first-draft fixtures and `relabelTwinAny`).
- **Agent B:** `WavefrontWeaverCurriculum.swift` (roles, ideas, recipe, band shape, manifest, entry, error, catalog,
  digest, encoding, decode, load), `WavefrontWeaverCurriculum+Authored.swift` (the 10 authored recipes of the spec
  table, checked on the model `g1803/authored.json`) and `WavefrontWeaverCurriculumTests.swift`.

One writer per file; agents draft in scratchpad copies, never build, test, commit or push; the lead installs, builds
and retests every draft before a task is ticked (an agent's report is not evidence); an agent's ownership ends at
installation (the lead may narrow `standardShapes`' attempts at tuning). Model files: `PhotonOrchardCompiler.swift`,
`PhotonOrchardCurriculum.swift`, `PhotonOrchardCurriculum+Authored.swift`, `PhotonOrchardProbeTests.swift` and their
tests (R03-G17-03, with `enum PhotonCompilerFixtures`).

## Pre-mortem (wave-mathematics visual complexity as it bears on a compiler)

| Risk | What catches it |
|---|---|
| Two placements light the same nodes over the whole lattice (a shell that meets the box only in one corner, counterexample 2): the player draws a "right" contour that the game calls wrong | The probe counts every weaving placement; the repair separates by a node of one but not the other; nil → `ambiguous`; acceptance only on the solver's count 1 and certificate |
| Two movable sources exchange cell and phase (counterexample 1): the same interference pattern, two answers | The pair-swap twin test before any probe (`twin`); the decoder's W3 refuses a stored target with a legal pair swap; SC-009 compares the pair rule with every permutation |
| λ 2: every arrival is 6 · d + φ, so a source's nodes depend only on its cell's colour and no level is unique | Not in any band (clarify; model 0 of 300); a backlog band would meet it as `ambiguous` or `twin`, never as an accepted level |
| A negative phase from Swift's `%` (−(12 / λ) · d) is refused by the level, or worse wraps differently on another platform | `RingTurns.wrapped` residues 0 … 11 (clarify detail 2); the five first drafts pin the phases the model draws |
| The draft's node list drifts from the field's (a level whose drawn targets are not nodes) | The internal helper uses the field's own shared primitives; the tests require it equal to `readout(probeLevel, state).nodes` on every probe draft and catalog level; `physicalJudge` of the hidden placement must weave (`targetFails`) |
| Bright rings repeat every 3 cells at λ 4 and three sources fill band 5 with nodes, so contours read as noise | Band 5 caps three sources, four drawn targets and two forbidden cells (Most 8 and 6 after repair); the repair adds only separating cells; legibility of shells and nodes is R03-G18-04/05's acceptance |
| A source standing on its own target or a forbidden cell looks like a bug | Allowed by the rules (distance 0, arrival φ); authored 6 teaches it; the scene features portray it |
| A mirrored, axis-swapped, layer-flipped or relisted copy passes as new (SC-R03G1803-003) | The key over `LatticeSymmetry` images with sorted rows; authored 8 and its five copies share one key and are refused `duplicate` in band 4 (`untaught` in band 2, the idea gate first) |
| A one-layer lattice: the z reversal repeats every cell image | Repeated images only repeat key candidates (`leastFingerprint` takes the least) |
| A walk folds back on a longer cycle or returns to a woven state | `outOfBand` (moves below the band's range) or `invalidLevel` (`startSolved`); never accepted |
| A witness longer than its budget, or a flagged level that solves (counterexample 3) | Final budget = moves + slack; `WavefrontWeaverReplay.verify` (`unverified`); the decoder refuses such a stored entry |
| The new resources entry or files change an earlier curriculum or API | Every earlier curriculum test pins its digest (`round03-curricula`); `api` shows no baseline change |

## Complexity Tracking

No constitution violation; nothing to justify.
