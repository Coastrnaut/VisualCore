# Implementation Plan: R03-G19-03 — Pendulum Timeglass: procedural level compiler and authored curriculum

**Branch**: `r03-g19-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-25) and the committed sources at
1bc82161f, the clarify read commit (unchanged through f29d1526c for `PendulumTimeglass/`, `VisualCoreMath`,
`VisualCoreSimulation` and `ci.yml`: `git diff --stat 1bc82161f HEAD` over those paths is empty; the last commits
touching them are 579675a89 (R03-G19-02 implement round 2), 644fe24c8 (R03-G17-03 lift) and 2f9fc34c4).
`Packages/ExperiencesRound03/Package.swift` was last committed in fb8983bda (R03-G18-03's `WavefrontWeaverCore`
resources hunk, lines 174 … 178; plan time named 752f488a5 while that hunk was uncommitted, analyze H1); the working
tree has no change there (checked at analyze, 2026-12-25).

## Summary

This feature adds three game files and one generated resource to `PendulumTimeglassCore`; nothing is lifted into
VisualCore (spec clarify Q1, Q7):

- **`PendulumTimeglassCompiler`.** It draws every generated level from a hidden schedule in the normative draw order
  of spec clarify ("Draws of one attempt" 1 … 11): role pattern, loop and synchronizing tick; per pendulum amplitude,
  pivot (margin or overlap), offset and direction; the right margin; the hidden holds (four hold classes per free
  pendulum, one bit per slot per locked pendulum); the clash test and the marks at tick T through the draft run
  helper `draftPositions`; the window widening; the probe at the hidden schedule after its first listed toggle and
  the window-and-lock repair through the shared `CurriculumRepair`; the walked start through `PuzzleWalk`; solve and
  accept through the shared `CurriculumAcceptance` after the R03-G19-02 solver proves one synchronizing schedule with
  a certificate. It keys a level by the least fingerprint over two images (identity and line mirror, rows sorted).
- **`PendulumTimeglassCurriculum`.** The manifest (id "pendulum-timeglass", seed 0x00000a0fb0d53eea, 5 band shapes,
  10 authored recipes), the catalog of 100 entries with its digest, world, tier and variety, and the stored JSON
  resource `PendulumTimeglassCurriculum.json` that the app loads and verifies (refusals D1 … D17 of spec "Stored
  catalog refusals", with the six Pendulum Timeglass checks P1 … P6).
- **`PendulumTimeglassCurriculum+Authored`.** The 10 authored recipes of the spec table, found and checked on the
  lead's model (`g1903/authored.json`).

The design mirrors R03-G18-03 (Wavefront Weaver) as amended by its analyze (F1 … F21) and R03-G17-03 (Photon Orchard,
converged), file for file, with their lessons applied up front. Each band recompiles in one test case through
`compileBand`, and one generated slot per band also through the shared `CurriculumBandFiller.fillOne`
(`compileSlot`; FR-R03G1903-010). No change to the R03-G19-01/02 files, their public API or their pins.

One addition to the spec's helpers is needed (research D3, a planning finding): when the probe start itself
synchronizes, the probe level cannot be built (the initializer refuses it, `startSolved`), yet the repair needs the
competitor's synchronizing tick c. The compiler therefore judges a schedule of a recipe without a level through the
internal `draftJudge(_:_:)`, built on `draftPositions` and the shared `BodyContact.first`; the tests require it equal
to `PendulumTimeglassRun.physicalJudge(probeLevel, s)` wherever the probe level exists. It adds no rule.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G19-01/02 Core: `PendulumTimeglassLevel` with its validating initializer
  `init(version:id:width:pivots:amplitudes:offsets:directions:marks:loop:startHolds:locked:horizon:window:budget:`
  `certifiedImpossible:) throws(PendulumTimeglassError)` (order version, id, width, pendulums, amplitudes, tracks,
  offsets, directions, marks, loop, holds, locked, horizon, window, budget, startContact, then `startSolved` on the
  built level), `decode`, `fingerprint`, `canonicalData`, `pendulumCount`, `freePendulums`, `startSchedule`,
  `startShuttle`, `maxBudget` 40; `TimeglassSchedule` (`holds`, `isHeld(_:atTick:loop:)`, `line`); `TimeglassToggle`;
  `PendulumTimeglassRun` `positions`, `physicalJudge`, `moves`, `applied`, `domainSizes`, `schedule(_:values:)`,
  `pendulumID(_:pendulum:)`, `pendulum(_:id:)`; `TimeglassJudgement.canonicalText`; `PendulumTimeglassPuzzle(level:)`
  with `moves(in:)`, `apply`, `isBoard(_:)` (an instance method); `PendulumTimeglassSolver.solve(_:start:budget:)`,
  `defaultBudget` 4,000,000, `certificateLimit` 65,536; `TimeglassSolverResult` (`solved`, `trivial`, `unsolvable`,
  `undecided`; no `stranded`), `TimeglassWitness`, `TimeglassContrast`, `TimeglassSolverError`;
  `PendulumTimeglassReplay` `verify`, `verifyCertificate`, `actions(for:in:)`; `PendulumTimeglassPlay`.
  VisualCoreSimulation: `SeededRandom` (`int`, `Equatable`), `SeedDerivation.derive(_:index:)`, `PuzzleWalk.walk`,
  `PuzzleReplay.replayed`, `PuzzleValidator.certify`, `PuzzleLevel`, `FairnessBudget`, `CurriculumAcceptance`,
  `CurriculumSolveSummary`, `CurriculumBandAssembly` with `joinBands`, `CurriculumBandFiller` with `fillOne`,
  `CurriculumRejection`, `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` with `decodeCatalog`,
  `CurriculumRepair` with `CurriculumProbe`, `CurriculumDraw.competitor`, `CurriculumIdeas.isTaught`, `CanonicalJSON`
  (`encoder`, `data`, `fingerprint`, `leastFingerprint`), `StoredJSONValue`, `LevelVarietyPlanner`, `VarietySpec`,
  `ProductRefutation` (`solutions`), `ReasonCodedError`. VisualCoreMath: `ShuttleStep` (`init?(amplitude:offset:`
  `direction:)`, `stepped()`), `BodyContact.first(previous:current:)`, `RingTurns.wrapped`, `StableHash.sha256Hex`.
  Exact signatures with file and line are in [contracts/curriculum.md](contracts/curriculum.md). No new package
  dependency.
- **Storage:** one bundled resource, `PendulumTimeglass/Core/Resources/PendulumTimeglassCurriculum.json` (schema 1),
  the first resource of `PendulumTimeglassCore`.
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009).
- **Performance Goals:** measured, not asserted on CI. Model (spec grounding and clarify): 47, 120, 427, 171 and 354
  attempts per band for the full catalog; solver work at most 807 per attempt; at most 32,768 schedules and 404
  certificate entries per catalog level; 2 key images per level; at most 9 solves per attempt (8 repair rounds); the
  model compiles the catalog in 0.44 s. Estimated Swift times (model × 13, the Photon Orchard factor of R03-G18-03's
  clarify): full compile about 6 s (band 5 about 4 s), CI probe test about 8 s (band 5 about 6 s), whole-catalog proof
  about 10 s, about 27 s of new suites. Budget: every test case under 30 s on the host, every new Pendulum Timeglass
  suite at most 60 s in the group-c mirror log; loading the resource well under 1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only;
  no change to existing behaviour (the R03-G19-01/02 pins, every earlier curriculum digest and the VisualCore API
  baseline unchanged).
- **Scale/Scope:** 3 new game source files (compiler, curriculum, authored recipes), 1 generated resource, 3 new game
  test files (one the probe); a `Package.swift` resources entry; no VisualCore file.

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged; the added level-free judgement
helper is internal and adds no rule).* Constitution 2.21.0.

| Principle | Check | Pre | Post |
|---|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G19-04/05 render these levels on the existing ANGLE path. | PASS | PASS |
| II App-neutral public API | Nothing added to VisualCore (no lift, Q7); the API baseline is unchanged (`api`); game API in `PendulumTimeglassCore`, `///` on every public declaration (`documented-decls`); no proposed name exists under `Packages/` or `Apps/` (checked 2026-12-25, 0 files each). | PASS | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks (CLAUDE.md rule 13). | PASS | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS | PASS |
| IV Host-testable, test-first | Every new function has host tests written with it by the same agent; the five first drafts and the three counterexamples are committed fixtures with model values. | PASS | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS | PASS |
| VI Evidence over assertion | Certificate re-check, plain schedule count, plain breadth-first depth and `certify` on all 100; witness replay through the public play; `draftPositions` equal to the run and to the plain positions; `draftJudge` equal to `physicalJudge`; digest on 3 platforms; resource byte equality; model figures labelled as model. | PASS | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-validated by `PendulumTimeglassLevel.decode`, the move rows, P1 … P6, the schema, the entry count and positions and the digest; refusals `r3-g19.curriculum`. | PASS | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written as recipes checked on the lead's model; no external content. | PASS | PASS |
| XI One app, stable identity | Extends `PendulumTimeglassCore`; no target, bundle id, scheme or store listing. | PASS | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later (R03-G19-04/05). | PASS | PASS |

CLAUDE.md rule 13 (reuse): every game-free step uses the committed shared filler (with `fillOne`), assembly (with
`joinBands`), repair loop, competitor pick, idea gate, manifest check, walk, replay, least fingerprint, text, document
(with `decodeCatalog`) and acceptance (research D1). The hidden-schedule draft with its hold classes, the draft run
helper and its level-free judgement (built only of shared primitives), the window-and-lock repair, the ideas and the
key's image layout with its line mirror are game rules and stay in `PendulumTimeglassCore`. The rule's "API baseline
update" is satisfied by an unchanged baseline (`api`).

## ADR statement

No new ADR. The feature adds game logic inside an existing experience module, within ADR-0009 (one app) and ADR-0010
(constitution 2.0.0).

## Architecture

```text
TimeglassCurriculumManifest.standard (id "pendulum-timeglass", seed 0x00000a0fb0d53eea, 5 TimeglassBandShape,
                                      10 TimeglassRecipe)
  └─ PendulumTimeglassCompiler.compile(manifest)          (internal compile(_:onBand:) prints per band in the probe)
       CurriculumBandAssembly.joinBands(bandCount 5, band: compileDetailed, key: geometryKey, position)
       per band b: CurriculumBandAssembly.assemble(...,
                     check: authored recipe i → repaired (0 rounds: invalidLevel | probe reasons | ambiguous)
                            → level ("pt-key", 40) → accept(moves 1...12, own slack) → taught? → unseen?
                            or .recipe(index:reason:)
                     candidate (random from the filler; one slot also via CurriculumBandFiller.fillOne): {
                       recipe = generate(shape, &random)     // clarify "Draws of one attempt" 1-8, the single source
                         blocked | clash                      // draftPositions over ticks 0 … T; marks at T
                       CurriculumRepair.repaired(recipe, maxRounds 8,
                         probe: firstToggle → probe start → probe level ("pt-key", 40)
                                  startSolved → ambiguous(goal, [probe start]) | other refusal → invalidLevel
                                → solve(probe level, start: hidden) (thrown → invalidLevel)
                                → settled | ambiguous(goal, certificate solutions) | uncertified
                                  | targetFails | unsolvable | undecided,
                         repair: c = draftJudge(recipe, competitor) tick, h = the hidden one:
                                 c < h → window first c + 1; c > h → window last (and horizon) c − 1;
                                 c = h → lock the first differing free pendulum (locked < mostLocked, free ≥ 2);
                                 else nil)
                       n = int(shape.walk); moves = PuzzleWalk.walk(PendulumTimeglassPuzzle(probe level), hidden, n)
                         nil → walk; start = PuzzleReplay.replayed(…, moves, from: hidden)
                       level = build(recipe at start, "pt-key", 40) ?? invalidLevel
                       accept(level, hidden, shape.moves, slack) → rejection | witness
                       CurriculumIdeas.isTaught(ideas, band b, introduction) false → untaught
                       "pt-key" fingerprint or geometry key in seen → duplicate
                     })
                   → authored values, then generated sorted by (moveCount, "pt-key" fingerprint); ids pt-001 …;
                     rebuilt with final id and budget = moves + slack; world, tier, variety, slot, attempt per entry
       entries → PendulumTimeglassCurriculum (digest via CurriculumText.catalogDigest)
  catalog.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/PendulumTimeglassCurriculum.json
                    ⇄ load() = CurriculumDocument.decodeCatalog(data, schema 1, as: TimeglassCurriculumError.self, ...)
accept: physicalJudge(level, hidden) synced? (targetFails) → PendulumTimeglassSolver.solve(level, start: nil,
        budget 4,000,000) (a thrown TimeglassSolverError is invalidLevel)
        → CurriculumAcceptance.accept(witness of solved | kind, summary, moves, slack, largestBudget 40,
          replays: PendulumTimeglassReplay.verify on the level rebuilt with budget moves + slack, flag kept)
geometryKey: CanonicalJSON.leastFingerprint over 2 images (identity, line mirror) {loop, pendulums rows sorted,
             width, window}; row [pivot, A, offset, direction, mark, locked 0/1, locked hold bits per slot]
             ?? CanonicalJSON.fingerprint(identity image)
```

The sketch names the steps only; the draws and their order are spec clarify's "Draws of one attempt" (the single
source, not restated here or in the contract). The hidden schedule never becomes a level (the initializer refuses a
synchronizing start, `startSolved`), and before the marks are known no level can be built at all, so the draft reads
positions through `draftPositions` and the repair reads judgements through `draftJudge`, both built on the same
shared primitives as the run (`ShuttleStep.stepped()`, `TimeglassSchedule.isHeld`, `BodyContact.first`); the tests
require them equal to `PendulumTimeglassRun.positions` and `physicalJudge` of the probe level (research D2, D3). The
walk runs on the probe level of the repaired recipe (a settled probe always built its level; `moves` never reads the
level's start, window or marks).

### Call and data flow

1. The test target (never the app) calls `compile`, `compileBand` or `compileSlot`; the shared filler hands each
   attempt a `SeededRandom` seeded from the manifest seed, the global level index and the attempt index
   (`SeedDerivation`; level seed `derive(S, index: 20 · band + position)`, attempt k `derive(levelSeed, index: k)`).
2. `draft` draws only from that source, one `int` call per count and per list choice even for one value, in the
   order of clarify "Draws of one attempt" 1 … 8: pattern, loop, T; per pendulum A, margin or overlap, offset index,
   direction index; right margin; hidden holds; then (no draw) the clash test over ticks 0 … T and the marks at T;
   then `before` and `after`.
3. `CurriculumRepair.repaired` alternates the probe (first listed toggle, probe level, solve from the hidden
   schedule) and the repair; the competitor comes from `CurriculumDraw.competitor` over the certificate's solutions
   (odometer order, `domainSizes` order), or is the probe start itself when it synchronizes; it is read back with the
   internal level-free `schedule(_:values:)` and judged with `draftJudge`. No draw (clarify draw 9).
4. The walk length is drawn, then `PuzzleWalk.walk` (one draw per completed step) and `PuzzleReplay.replayed` give the
   start; the level is built there.
5. `accept` checks the hidden schedule synchronizes, solves, builds the `CurriculumSolveSummary` and calls
   `CurriculumAcceptance.accept`; it returns the witness or the first rejection; no move-count equality check (Q4).
6. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier,
   variety, slot and attempt; `joinBands` refuses a geometry key repeated across bands; `encoded()` writes the
   resource when `VC_WRITE_CURRICULUM` is set in the probe test.
7. The app (a later feature) calls `PendulumTimeglassCurriculum.load()`: resource bytes, schema, every level's
   canonical decode, the move rows, P1 … P6, the entry count and positions, the authored flags, the digest; any
   refusal is `TimeglassCurriculumError` with reason code `r3-g19.curriculum`.

### Package dependency graph

```text
VisualCoreMath (ShuttleStep, BodyContact, RingTurns, StableHash)
      ▲                    ▲
      │            VisualCoreSimulation (SeededRandom, SeedDerivation, PuzzleWalk, PuzzleReplay, PuzzleValidator,
      │                    ▲             Curriculum*, CanonicalJSON, StoredJSONValue, LevelVarietyPlanner)
      │                    │
      └──── PendulumTimeglassCore (Level, Run, Puzzle, Play, Solver, Replay
                                   + Compiler, Curriculum, Curriculum+Authored, Resources/…json)
                                    ▲
                           PendulumTimeglassCoreTests (+ CompilerTests, CurriculumTests, ProbeTests)
```

`Package.swift` gains `resources: [.copy("Resources/PendulumTimeglassCurriculum.json")]` for `PendulumTimeglassCore`
(`Packages/ExperiencesRound03/Package.swift:164-167` declares the target with `path: "PendulumTimeglass/Core"` and no
resources today), as `PhotonOrchardCore`'s `resources` line 189. No product, target or test target is added;
`PendulumTimeglassCore` already depends on both VisualCore products. The hunk is its own (lines 164 … 167, above the
`WavefrontWeaverCore` entry committed in fb8983bda) and is staged alone (`git diff -U0` cut plus `git apply
--cached --unidiff-zero`) whenever another gate holds a hunk in the file at commit time.

### XcodeGen

No change. `project.yml` lists the package `ExperiencesRound03` but not the `PendulumTimeglassCore` product, which
joins at the integration gate X-R03-G19; a resources entry needs no project regeneration.

### Context lifecycle, thread affinity and CPU/renderer isolation

None: no GL context, no Metal, no threads of its own, no actor, no global mutable state; every value is `Sendable`
and every function pure, so any thread may call it (thread affinity: none). In the tests each band compiles once per
process: one parameterized case per band (`compileBand`) and one per band for `compileSlot`; the stored catalog is
decoded once into a `static let` of the curriculum suite and shared by its proofs; the full `compile` runs only in
the probe's write path. Pure logic only: no shader, GLSL, scene or renderer file changes in this feature (this gate
touches no renderer); the scene compiler (R03-G19-04) and lighting and post-processing (R03-G19-05) later portray its
levels from the stored resource and own every visual acceptance. No Swift/GLSL boundary.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g19-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md         # the Pendulum Timeglass compiler and curriculum
├── checklists/
└── tasks.md                        # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change | Owner | As installed (4d8d3413e, 2026-12-25) |
|---|---|---|---|
| `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassCompiler.swift` | new | agent A | 1,086 lines |
| `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassCompilerTests.swift` (with `enum TimeglassCompilerFixtures`) | new | agent A | 1,369 lines, 29 tests (5 parameterized per band) |
| `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassCurriculum.swift` | new | agent B | 907 lines |
| `Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassCurriculum+Authored.swift` | new | agent B | 194 lines, the 10 authored recipes |
| `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassCurriculumTests.swift` | new | agent B | 1,946 lines, 29 tests, 36 decoder tampers |
| `Packages/ExperiencesRound03/PendulumTimeglass/CoreTests/PendulumTimeglassProbeTests.swift` | new | lead | 608 lines (`probe(band:)`, `writeCurriculum`) |
| `Packages/ExperiencesRound03/PendulumTimeglass/Core/Resources/PendulumTimeglassCurriculum.json` | new, generated | lead | 65,804 bytes, one line; digest 1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b (pinned, equal to the model) |
| `Packages/ExperiencesRound03/Package.swift` | modify (resources entry of `PendulumTimeglassCore`, own hunk) | lead | 2 insertions, 1 deletion: `resources: [.copy("Resources/PendulumTimeglassCurriculum.json")]` |
| `README.md`, `docs/automatedtesting.md` | modify | lead | T-R03G1903-037 |
| `.github/workflows/ci.yml` | none expected; only the group-d move of spec clarify | lead | unchanged: `ci-mirror-c` 348.3 s of the 459 s budget, no group move |

The interface between agents A and B is the contract ([contracts/curriculum.md](contracts/curriculum.md)): B's types
(`TimeglassRole`, `TimeglassIdea`, `TimeglassRecipe`, `TimeglassBandShape`, the manifest, the entry, the error, the
catalog) are what A's compiler reads and returns; A's internal helpers that B's tests call through `@testable`
(`recipe(of:)`, `seenKeys(of:)`, `checkAuthored`, `candidate`, `placed`, `varieties`, `draft`, `draftPositions`,
`draftJudge`, `goal`, `values`, `schedule`, `firstToggle`, `probeStart`, `probeLevel`, `probe`, `repaired`, `started`,
`keyImage`) are named there (the curriculum tests call `recipe(of:)`, `seenKeys(of:)`, `checkAuthored`, `placed`,
`varieties`, `draftPositions`, `draftJudge`, `goal`, `values`, `schedule`, `firstToggle`; the probe test calls
`candidate` and its stages one by one (`draft`, `generate`, `repaired`, `probe`, `repair`, `started`,
`level(from:id:budget:)`, `accept`, `ideas`, `isTaught`, `geometryKey`), the oracles' helpers (`probeLevel`,
`probeStart`, `draftPositions`, `draftJudge`, `firstToggle`, `goal`, `values`, `schedule`) and `compile(_:onBand:)`);
A's test-side `enum TimeglassCompilerFixtures` (the small key-disjoint manifest, the exhausted shape, the cross-band
copy, the counterexample recipe forms, the five first-draft fixtures, the seeded drafts per standard shape,
`advanced(seed:draws:)`) is what B's tests and the lead's probe reference. B's
`TimeglassCurriculumManifest.standardShapes` and `keyID`/`keyBudget` constants are what A's compiler and tests read.

## Fail-closed paths and numeric stability

- **Integers only.** Positions through `ShuttleStep.stepped()` (offsets −A … +A, exact triangle wave), slots through
  `TimeglassSchedule.isHeld` (`RingTurns.wrapped`, never a negative `%`), the hold-class split r = T mod loop with
  T ≥ loop ≥ 2 (non-negative operands), contacts through `BodyContact.first`, mirror images w − 1 − x of positions
  inside 0 … w − 1 (non-negative) and negated offsets and directions, keys canonical JSON of integers, at most 4
  pendulums · 8 slots of hold bits; no overflow is reachable (every value below 2^16). The only `Double` values are
  the variety record of the shared planner, kept out of the digest (Q9).
- **Recipes.** Every drawn value lies inside the R03-G19-01 ranges for every shape that passes the shape checks,
  including the two window bounds research D4 adds to `before` and `after` (D4's argument); the level initializer
  validates it; a refused generated recipe is `invalidLevel`, a refused authored one
  `.recipe(index:reason:)` with the level's reason code.
- **Draft.** `blocked` ends a draft before any level exists (no free start position for a pendulum, before its
  offset draw, a guard never reached since offset +A always stays free, research D14; or a width above 24 after the
  right-margin draw); `clash` ends it when `draftPositions` meets a contact
  at a tick 0 … T (no mark could make the hidden schedule synchronize without a contact first).
- **Probe.** The first listed toggle always exists (at least one free pendulum and a loop of at least 2). A probe
  start that synchronizes is `ambiguous(goal, [probe start])`; any other refused probe level is `invalidLevel`; a
  thrown solver error is `invalidLevel` (both unreachable for a draft, research D4); the solve from the hidden
  schedule must be `trivial` with a certificate (`uncertified`) and one solution (`settled`), else `ambiguous` with
  the certificate's solutions; `solved` (`targetFails`), `unsolvable` (`unsolvable`), `undecided` (`undecided`).
- **Repair.** Changes only the window (and the horizon with its last tick) or the locked list (the locked pendulum's
  hidden holds become level data), so the hidden schedule stays synchronized at h and the competitor loses; nil when
  c = h and no lock is allowed (`mostLocked` reached or fewer than 2 free pendulums), or when the competitor is no
  full schedule of the recipe (`ambiguous`).
- **Uniqueness.** Accepted only with a certificate and a solution count of 1 from the solver; the tests re-check every
  certificate with `PendulumTimeglassReplay.verifyCertificate` and count every schedule with the plain judgement.
- **Reachability.** By construction (every toggle is its own inverse and every free entry can be toggled) and by
  proof: the witness is the Hamming-distance list from the walked start, `PendulumTimeglassReplay.verify` replays it
  through the play within the final budget, and the plain breadth-first depth equals its length.
- **Search bounds.** Solver budget 4,000,000 per solve; at most 15 hold bits in the standard shapes (3 free
  pendulums on a loop of 5), so at most 2^16 − 1 = 65,535 visited nodes and at most 2^15 = 32,768 certificate entries
  (the entries tile the 32,768 schedules), below 4,000,000 and 65,536; at most 8 repair rounds (9 solves); walk at most
  9 steps in the standard shapes (40 by the shape bounds); attempts per level bounded by the shape (2,000 in the
  standard manifest, at most 10,000); exactly 2 key images per level.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; `load` refuses another
  schema, a wrong digest, an entry count other than 100, an entry out of position, band or authored flag, or any
  malformed field, level, move row or P1 … P6, with reason code `r3-g19.curriculum`. A band that cannot be filled
  never replaces the stored resource (the write runs only after a full compile).

Error codes: `TimeglassCurriculumError` (`manifest`, `shape(band:reason:)`, `recipe(index:reason:)`,
`exhausted(band:level:rejections:)`, `schema(Int)`, `digest`, `resource`), `reasonCode` "r3-g19.curriculum"; the
level's own "r3-g19.<code>" reasons appear inside `recipe(index:reason:)`; the solver's "r3-g19.solver" never escapes
(mapped to `invalidLevel`).

Every rejection reason by stage (spec Q2 "Reasons"; research D14 gives the fixture, seed or argument of each):

| Stage | Reason | Reached by, or asserted unreachable |
|---|---|---|
| draft | `blocked` | reached: probe seed band index 4, k 11 (`derive(0x1903 ^ 4, index: 11)`; catalog index 85, attempt 6); the exhausted shape (5 of 5) |
| draft | `blocked` (before the offset draw) | unreachable (guard): the track's right end pivot + A rises by 2A(k) + 1 − overlap ≥ 1 from one pendulum to the next, so every earlier start (at most its own pivot + A) lies left of pivot(k) + A(k) and offset +A always stays listed; asserted for every A 1 … 4 and overlap 0 … 2 and on every seeded draft (tasks T-020; the analyze enumeration of A 1 … 4, overlap 0 … 2, margin 0 … 4 and 1 … 4 pendulums found no exception) |
| draft | `invalidLevel` | unreachable (guard): only a shape the manifest check refuses (an empty pattern or loop list, an amplitude below 1) gives it, before any draw; reconcile 2026-12-25: not asserted by a test |
| draft | `clash` | reached: counterexample 2 (catalog index 22, attempt 0; first draft of band index 1) |
| probe | `invalidLevel` | unreachable for a draft (D4: every initializer rule holds; the `startSolved` refusal is `ambiguous`; the solve's budget is in range and the hidden schedule is a board); asserted absent; reached directly by `probe` on a hand recipe whose probe level is refused (width 25 recipe) |
| probe | `uncertified`, `undecided` | unreachable: at most 2^15 schedules, 65,535 nodes and 32,768 entries per (pattern, loop) of `standardShapes` (asserted per pair) |
| probe | `targetFails`, `unsolvable` | unreachable: the hidden schedule synchronizes on every probe level (no contact at 0 … T, marks at T, h kept in the window by the repair); asserted absent |
| repair | `ambiguous` | reached: counterexample 1 (`cx-slot` recipe); `cx-still` as a recipe (probe start synchronizes); band index 0, k 0; catalog index 7, attempt 0 |
| walk | `walk` | unreachable: every step lists free · loop ≥ 2 toggles and excludes at most one; asserted absent |
| start | `invalidLevel` | reached: catalog index 31, attempt 1 (band index 1; 4-step walk back to the hidden schedule, `startSolved`); probe seed band index 1, k 156 |
| acceptance pre-check | `targetFails` | reached: `accept(cxAfter, target: "-|-")`; unreachable for a draft (the final level differs from the probe level by start, id and budget only) |
| acceptance | `invalidLevel` | reached: internal `accept(…, budget: 0)` (`.budget(0)` thrown); unreachable for a draft |
| shared | `trivial` | unreachable: a built level's start never synchronizes (`startSolved`) |
| shared | `unsolvable` | unreachable through `accept`: its pre-check guarantees a synchronizing schedule |
| shared | `undecided` | reached: internal `accept(fxSmall, target: fxSolution, …, budget: 1)` (`.undecided(work: 1)`); unreachable at 4,000,000 |
| shared | `uncertified` | unreachable for the standard shapes (32,768 entries at most); asserted absent |
| shared | `ambiguous` | reached: `accept(cxStill, target: "-|0", moves: 1...12, slack: 4)` (3 solutions); unreachable for a settled draft |
| shared | `targetFails` | unreachable: a unique solution set containing the synchronizing hidden schedule has it as the target |
| shared | `outOfBand` | reached: counterexample 3 (catalog index 24, attempt 4); cx-flag unflagged and cx-tight at budget 40 against 3 … 5 |
| shared | `overBudget` | reached: `accept(cxAfter, target: "1|0", moves: 1...12, slack: 39)` (2 + 39 > 40); unreachable for the standard shapes (9 + 4) |
| shared | `noContrast` | unreachable: a unique target's every toggle leaves the synchronizing set |
| shared | `unverified` | reached: cx-flag; cx-tight replayed at budget 1 |
| idea gate | `untaught` | reached: authored 7's three copies in band index 2 |
| duplicate | `duplicate` | reached: the copies in band index 3; catalog index 3, attempt 0 (band index 0); the cross-band copy through `joinBands` |

## Memory budget

Bounded by the solver: one prefix of at most 32 entries, at most 4 kept judgements and a certificate of at most 32,768
entries in the standard shapes (`certificateLimit` 65,536; the model's largest catalog certificate holds 404). The draft
holds at most 4 pendulums and ticks 0 … T (T ≤ 12), the probe level's run at most 13 rows of 4 positions; the key holds
2 images of at most 4 rows of 14 integers. The resource was estimated at about 70 KB (the model's 100 canonical levels
take 24,687 bytes; Photon Orchard's resource of the same envelope 74,117 bytes) and is 65,804 bytes as written, against
the 1 MB guardrail (research §Tuning). One decoded catalog in memory; certificates are not stored. The whole-catalog
proof's plain oracles hold at most 32,768 schedules per level (`plainAllSchedules`, `plainDepths`), one level at a time.

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G19-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground or as bounded background runs, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat 1bc82161f -- Packages/ExperiencesRound03/PendulumTimeglass Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreSimulation` (before agents install; 1bc82161f is the spec's clarify read commit and equals HEAD f29d1526c for these paths; the working-tree form ignores untracked files, so it runs before T-002 creates the bootstrap resource) |
| `baseline-head` | `git diff --exit-code --stat 1bc82161f HEAD -- <the same three paths>` (HEAD equality; before T-002) |
| `baseline-package` | `git diff --exit-code --stat fb8983bda HEAD -- Packages/ExperiencesRound03/Package.swift` (its last commit, R03-G18-03's `WavefrontWeaverCore` `resources` hunk; HEAD form, as tasks T-001, since another gate may hold a working-tree hunk; plan time named 752f488a5, whose HEAD form now exits 1 with 2 insertions and 1 deletion, analyze H1; if another gate commits a hunk first, the then-last commit is named and the reason noted) |
| `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` (after installing agents A and B with the bootstrap `{}` resource and the `Package.swift` entry) |
| `host-bootstrap` | diagnostic only, never sealing: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests --skip PendulumTimeglassCurriculumTests` with the bootstrap `{}` resource |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassProbeTests` (the CI mode: each band stops at 20 accepted or 1,000 attempts; tasks T-023) |
| `probe-full` | `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassProbeTests` (the one-off 1,000-attempt grounding per band of spec clarify, on the Swift compiler, never in CI; tasks T-024) |
| `probe-r2` | argv as `probe-full`, only after a tuning change (tasks T-025) |
| `resource-write` | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassProbeTests/writeCurriculum` |
| `host-core`, `host-core-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests` (with the "RECORD" pin each prints `PROBE curriculum-digest <value>`; the two digests must be equal; a failed run keeps its record and the next run takes the next free `-rN`) |
| `pin` | an edit, not a run-check: the lead writes the agreed digest into `PendulumTimeglassCurriculumTests` (replacing "RECORD") before any simulator run |
| `host-core-r3` | argv as `host-core`, after the pin (the tick evidence for the `host-core*` tasks) |
| `documented-decls`, `documented-decls-r2` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass --baseline .build/r03g1903-pt-api.txt --update` (prints `UNDOCUMENTED` per public declaration without `///` and exits 1 on any; writes the git-ignored `.build/` file instead of comparing; working tree, before the curriculum commit; today 137 public declarations, the log's "public declarations: 137; undocumented: 0" (the surface file has 138 lines with its header; plan run 2026-12-25 with a scratch baseline path, whose out-of-repository path made the script exit 1 after printing the count, so the check keeps the in-repository `.build/` path); re-read at analyze 2026-12-25 with the same "public declarations: 137; undocumented: 0"; after the feature `documented-decls` printed "public declarations: 210; undocumented: 0" (73 new public declarations) |
| `documented-api`, `documented-api-r2` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PendulumTimeglass/Core` (name check; `-r2` only after a later source change) |
| `api` | `python3 scripts/check_public_api.py` (no `--update`: the VisualCore baseline must be unchanged, no lift; exit 0) |
| `round03-curricula` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` (earlier digests unchanged; the new suite included) |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` (no warning in a new file) |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassCoreTests --result-name r03g1903-core-27` (then `--destination sim-26.5`, `--result-name r03g1903-core-26`) |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism\|StandingWaveGarden\|SinewaveSculptor\|NeonMosaicRoute\|ColorVaults\|PhotonOrchard\|WavefrontWeaver\|PendulumTimeglass\|TimeLockLabyrinth\|PhaseGarden\|MoireObservatory\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` (group c's filter of `.github/workflows/ci.yml` line 312, re-read at run time; estimate about 384 s against 459 s: R03-G18-03's `ci-mirror-c` 357.4 s plus about 27 s) |
| `ci-mirror-d`, `ci-mirror-c-r2` | only after a move (below): group d's filter, then group c's new filter, each under `timeout 540` |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| `script-tests-a`, `-b`, `-c` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'` (each alone, no run-check or tick meanwhile) |
| `docs` | `python3 scripts/validate_docs.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, before seal and record) |

- **Order.** `baseline`, `baseline-head`, `baseline-package`; agents A, B and C installed with the bootstrap `{}`
  resource and the `Package.swift` entry (working tree) → `build` → `host-bootstrap` (diagnostic) → `probe` →
  `probe-full` → `resource-write` → `host-core`, `host-core-r2` (equal printed digests) → pin → `host-core-r3` →
  `documented-decls`, `documented-api`, `api`, `type-check-scan` (working tree) → one commit (sources, tests, resource,
  `Package.swift` hunk, pin) → `core-27`/`core-26` (a parallel pair) → `round03-curricula`, `ci-mirror-c` → reference
  chunks and script tests alone → `docs` → `catalog` last.
- **Shared files.** `Package.swift`, `README.md`, `docs/automatedtesting.md` and `ci.yml` are staged by own hunks only,
  after reading `git diff -- <file>` (other gates hold hunks: `git diff -U0` cut + `git apply --cached
  --unidiff-zero`); other gates' uncommitted round-three sources (today R03-G18-03's Wavefront Weaver files and
  resource) are compiled into host runs, so `build` passes first. `.build-typecheck/` is git-ignored
  (`.gitignore:68`) and is never staged; no whole-tree commit runs while it exists.
- **Commits.** (1) the plan artifacts (this skill); (2) checklist, (3) tasks, (4) analyze, each its own skill commit;
  (5) T-001 (the three baselines, run-check records only); (6) one curriculum commit: sources, tests, the generated
  resource, the `Package.swift` hunk and the pin together (the bootstrap `{}` exists in the working tree only; nothing
  is pushed in between), with the tasks of that commit ticked inside it with explicit paths (`tick_task` commits the
  whole tree); (7) the simulator pair; (8) `round03-curricula`, `ci-mirror-c` and research §Tuning; (9) reference
  chunks and script tests; (10) README and `docs/automatedtesting.md` with `docs`; (11) converge rounds; (12) seal and
  record after `catalog`. Each commit is pushed to `origin main` after `python3 scripts/prepush_scan.py` passes; no
  co-author trailer; pushes batched so a CI run completes.
- **CI group c (spec clarify).** `PendulumTimeglass` is in `round03-host-tests` group c; its local mirror took 314.1 s
  at R03-G17-03 (`R03-G17-03.ci-mirror-c`, Pendulum Timeglass's 108 rule and solver tests included, its slowest suite
  18.4 s) and 357.4 s at R03-G18-03 with Wavefront Weaver's curriculum suites (`R03-G18-03.ci-mirror-c`, exit 0,
  2026-12-25); with these (about 27 s, clarify estimate) about 384 s. Budget: each new Pendulum Timeglass suite at most
  60 s as reported in the mirror log ("Suite … passed after"), each test case under 30 s, the mirror at most 459 s (85 %
  of 540). A suite over 60 s is split or trimmed (fewer probe attempts, never fewer catalog proofs) before any move.
  Move procedure: if `ci-mirror-c` exceeds 459 s or a case reaches 30 s, the lead removes `PendulumTimeglass` from group
  c's filter and appends it to group d's (`'SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass'`, `ci.yml`
  line 323) with a dated `ci.yml` comment naming the measured time, then records `ci-mirror-d` and `ci-mirror-c-r2`,
  each exit 0 under 540 s. Wavefront Weaver shares the headroom; whichever gate's mirror first passes 459 s moves its
  own game. Rerun `ci-mirror-c` before judging.
- **Fixtures:** recipes in code; the standard seed; the test-only `TimeglassCompilerFixtures` (research D11): a small
  key-disjoint manifest for refusals, exhaustion and the cross-band duplicate, the exhausted shape, the cross-band
  copy, the counterexample recipe forms (cx-slot, cx-still as a recipe), the five first-draft fixtures of spec "Model
  predictions", the seeded drafts per standard shape, the repair seeds, `mirrored(_:)`, `relisted(_:)` and
  `advanced(seed:draws:)`; counterexample 3 uses the committed
  `TimeglassFixtures.cxAfter` and `tight` (PendulumTimeglassTestFixtures.swift:86, :135) and
  `TimeglassSolverFixtures.cxFlag`, `cxStill` (PendulumTimeglassSolverTests.swift:71, :80). No placeholder levels.
  Pins follow the RECORD rule (below).
- **Deterministic fixture format:** the stored catalog is the canonical `CurriculumDocument` bytes
  (`CanonicalJSON.encoder`, sorted keys, one LF); each stored level object is the level's canonical JSON; authored
  recipes and test recipes are Swift values built by plain initializer calls with typed array literals and loops (no
  nested-closure literals: CI type-check rule); schedules are written as `TimeglassSchedule(holds:)` of typed
  `[[Int]]` literals and compared by `line`; plain `catch` on typed throws (never `catch let e as T`); expected numbers
  come from the spec's model tables; generated expectations are read from the stored resource, never re-derived from
  the model; draw counts are checked by comparing the generator with a fresh one advanced by that many `next()` calls
  (`SeededRandom` is `Equatable`; research D15).
- **References:** the solver and an independent certificate re-check on all 100 levels; the plain count
  `TimeglassSolverFixtures.plainCount` (PendulumTimeglassSolverTests.swift:206; every schedule judged by the plain
  `TimeglassFixtures.plainJudge`, PendulumTimeglassTestFixtures.swift:238) equal to 1, the plain breadth-first depth
  `TimeglassSolverFixtures.plainNearestDepth` (:249, over `plainDepths`, which has no limit; its doc comment advises
  4,096 schedules, the catalog reaches 32,768, research D13) equal to the move count, and `PuzzleValidator.certify`
  with a `PuzzleLevel<PendulumTimeglassPuzzle>` of the stored moves, uniqueness `.goal` and `FairnessBudget(minLength:
  1, maxLength: moveCount, maxBranching: 32, nodeBudget: FairnessBudget.maxNodes)` giving `.valid`, `solvedStates ==
  1` and `shortest == moveCount` (32 = 4 · 8, the most toggles a level lists); `draftPositions` against the run's
  positions and `TimeglassFixtures.plainPositions` (:188); `draftJudge` against `physicalJudge`; resource byte
  equality with a fresh compile (each band in one case through `compileBand`, one generated slot per band through
  `compileSlot`).
- **RECORD pin rule (Q9):** `PendulumTimeglassCurriculumTests` reads the digest pin through a non-failing helper: while
  it is "RECORD" the test prints `PROBE curriculum-digest <value>` and passes (as `digestIsPinned` in
  `WavefrontWeaverCurriculumTests`); never `TimeglassFixtures.checkPin` (PendulumTimeglassTestFixtures.swift:43), which
  records an Issue on "RECORD". After `resource-write`, the first two exit-0 host runs that print the same digest are
  the pair; the lead pins it before the simulator runs; the first exit-0 run after the pin (`host-core-r3` or the next
  free `-rN`) is the tick evidence. The gate is not sealed with "RECORD".
- **Recorded expectations (clarify):** the model digest
  1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b is never pinned; the write path prints `PROBE
  curriculum-model-digest equal` or `differ`, and every Swift digest line (`PROBE curriculum-line <index> <line>`) so
  the lead finds the first differing line against the model's `digest-lines.txt` (research D12). The slot-2 entries'
  attempts (0, 4, 7, 7, 0 in bands 1 … 5), pt-003's line start `b8f4ddb3c1330a48f809` and pt-100's line end " 9
  1,2|0,1,2|1,2|0,1,2|1,2" are printed comparisons, not assertions. Hard expectations (no draw involved): the five
  first drafts with their draw counts and verdicts, the authored values of the spec table, authored 1's "pt-key"
  fingerprint start `d0348ab8d7025097552e`, authored 7's `f7543b6da48172052fc4`, pt-001's stored fingerprint start
  `98291b89a05141fc915f` and its line end " 2 0|0". A difference from the model is a planning finding to trace (first
  differing draw), never a reason to change the catalog or re-pin a model value untraced.
- **Probe output:** the probe prints each band as it finishes (`PROBE band <b> <name> …`, band index first), and the
  write path prints `PROBE compile band <b> seconds=<s>` after each band through the internal `compile(_:onBand:)`, so
  a silent run is located at once; no time is asserted.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only (`PendulumTimeglassCoreTests`),
  as a parallel pair after the curriculum commit.
- **Device automation prepared but disabled:** none for this feature (pure logic; CLAUDE.md rule 5 and constitution
  V). No `VC_RUN_AUDITS`, no device destination, nothing to enable after ImplementationLock-100; the device campaign
  covers Pendulum Timeglass at its X gate and later through the experience, not through this module.

## Rollback

Revert the commit. The change is additive (new files, one generated resource, one resources entry); no VisualCore file
and no R03-G19-01/02 file changes.

## Parallel work and ownership

- **The lead:** `Package.swift`, the probe test (both modes, the `VC_WRITE_CURRICULUM` switch, per draft
  `draftPositions` against the probe level's positions and the plain positions, `draftJudge` against `physicalJudge`
  for the hidden schedule and the competitor, `firstToggle` against the run's first listed toggle, `goal` against
  `PendulumTimeglassRun.schedule(probeLevel, values:)`), the generated resource, the digest pin, tuning of the
  standard manifest's attempt limits, the README and documents, every run, pin, tick and commit.
- **Agent A:** `PendulumTimeglassCompiler.swift` and `PendulumTimeglassCompilerTests.swift` (level build,
  `draftPositions`, `draftJudge`, domain vectors, draft, generation, first toggle, probe, repair, walk, acceptance,
  geometry key, ideas, compile, compileBand, compileSlot; `enum TimeglassCompilerFixtures` with the small manifest,
  the exhausted shape, the cross-band copy, the counterexample recipe forms, the five first-draft fixtures, the seeded
  drafts and `advanced(seed:draws:)`).
- **Agent B:** `PendulumTimeglassCurriculum.swift` (roles, ideas, recipe, band shape, manifest, entry, error, catalog,
  digest, encoding, decode, load), `PendulumTimeglassCurriculum+Authored.swift` (the 10 authored recipes of the spec
  table, checked on the model `g1903/authored.json`) and `PendulumTimeglassCurriculumTests.swift`.

One writer per file; agents draft in scratchpad copies, never build, test, commit or push; the lead installs, builds
and retests every draft before a task is ticked (an agent's report is not evidence); an agent's ownership ends at
installation (the lead may narrow `standardShapes`' attempts at tuning). Agents A, B and C run in parallel (three of
at most ten); agent C drafts the probe test, which the lead reviews and owns from installation (tasks T-008). Model
files: the R03-G18-03 drafts (`WavefrontWeaverCompiler.swift`, `WavefrontWeaverCurriculum.swift`,
`WavefrontWeaverCurriculum+Authored.swift`, `WavefrontWeaverProbeTests.swift`, as installed by that gate) and the
committed R03-G17-03 files (`PhotonOrchardCompiler.swift`, `PhotonOrchardCurriculum.swift`,
`PhotonOrchardCurriculum+Authored.swift`, `PhotonOrchardProbeTests.swift` and their tests, with `enum
PhotonCompilerFixtures`).

## Pre-mortem (temporal-puzzle visual complexity as it bears on a compiler)

| Risk | What catches it |
|---|---|
| Two hold schedules move a bob on the same ticks modulo its shuttle period, so both land on the mark at T (counterexample 1): the player sees a "right" timeline the game calls wrong | The probe counts every synchronizing schedule; the repair separates by the synchronizing tick (window) or a lock; nil → `ambiguous`; acceptance only on the solver's count 1 and certificate; four hold classes per free pendulum keep the share of unique drafts usable |
| Ghosted motion echoes hide a pass-through: two bobs swap places between ticks without sharing a position, and the player reads it as "no collision" | The shared `BodyContact.first` counts a swap as contact in the run, the draft (`clash`) and `draftJudge`; `draftPositions` and `draftJudge` equal the run's on every draft and catalog level; the scene features must portray swaps (R03-G19-04/05) |
| A contact after the alignment (cx-after) looks like a failure on screen | The judgement stops at the first synchronizing window tick (R03-G19-01), so a later contact cannot change it; the draft's clash test covers ticks 0 … T; the scene features show the run only up to the judged tick or mark the alignment (R03-G19-04/05) |
| A hold repeats every loop, so its effect is invisible on a single echo and long horizons blur the timeline buffer | The catalog's horizons stay at most 12 (T ≤ 12 plus after ≤ 1, band ticks 3 … 12), loops 2 … 5; amplitude 4 and loops above 5 are unused; `cycle` (loop 5) appears only in band 5 after its authored introduction |
| A window of several ticks: the player aligns at a later tick than the first aligned one and expects credit | The judgement takes the first aligned window tick; `window` is taught by authored 6 before generated levels use it; the window repair narrows only around the hidden tick |
| A locked pendulum's holds look editable among free ones | Locked holds are level data, never in `moves`; P1 refuses a stored row of a locked pendulum; `lock` is taught by authored 3 |
| A bob that starts on its mark, or a start that already collides (`dodge`), looks solved or broken | Allowed by the rules (only all bobs together inside the window sync); a synchronizing start is refused (`startSolved` → `invalidLevel`); `dodge` is taught by authored 4 |
| A mirrored or relisted copy passes as a new timeglass (SC-R03G1903-003) | The key over identity and line-mirror images with sorted rows; authored 7's three copies share one key and are refused `duplicate` in band index 3 (`untaught` in band index 2, the idea gate first); `joinBands` refuses a key repeated across bands |
| A walk folds back or returns to a synchronizing schedule | `outOfBand` (moves below the band's range) or `invalidLevel` (`startSolved`); never accepted |
| The draft's positions drift from the run (a mark the game never reaches) | `draftPositions` uses the run's own shared primitives; equal to `PendulumTimeglassRun.positions` of the probe level and to `plainPositions` on every probe draft and catalog level; `physicalJudge` of the hidden schedule must synchronize (`targetFails`) |
| A witness longer than its budget, or a flagged level that solves (counterexample 3) | Final budget = moves + slack; `PendulumTimeglassReplay.verify` (`unverified`); the decoder refuses such a stored entry (D12) |
| The new resources entry or files change an earlier curriculum or API | Every earlier curriculum test pins its digest (`round03-curricula`); `api` shows no baseline change |

## Complexity Tracking

No constitution violation; nothing to justify.
