# Implementation Plan: R03-G16-03 — Color Vaults: procedural level compiler and authored curriculum

**Branch**: `r03-g16-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-25 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify and clarify sessions of 2026-12-25) and the committed sources at
8501d00bf.

## Summary

This feature adds, all inside `ColorVaultsCore` (no VisualCore change, spec clarify Q1):

- **`ColorVaultsCompiler`.** It turns a recipe (parents, source, filters, pinned gates, hidden target, chamber
  targets, start) into an exact level; computes what every chamber shows before a level exists (the field's rule on
  the shared `HueStep`, pinned equal to `ColorVaultsField.hues` and `lit`); generates recipes from a hidden target
  within a band shape in the draw order of clarify Q2 (tree, turnable gates, source, filters, clash-free target, the
  twin test through the shared `CurriculumIdeas.firstTwin`, chamber targets); runs the shared `CurriculumRepair` with
  an exact *screen* as its probe (the first solving setting other than the target in the solver's entry order, read
  through the level initializer's `startSolved`); draws the start with the shared `CurriculumDraw.start`; keys levels
  by the 2-image canonical-tree geometry key (clarify Q3); and accepts a level only through the shared
  `CurriculumAcceptance.accept` after the R03-G16-02 solver proves one solving setting with a certificate.
- **`ColorVaultsCurriculum`.** The manifest (id "color-vaults", seed 0x0000cbccb57a181b, 5 band shapes, 10 authored
  recipes), the catalog of 100 entries with its digest, world, tier and variety, and the stored JSON resource
  `ColorVaultsCurriculum.json` that the app loads and verifies.

The design mirrors R03-G15-03 (Interference Orchard) file for file. Unlike it, no band needs a per-slot
recompilation for time (a catalog level has at most 1,728 settings and the model's solves take 13, 25 or 37 nodes):
each band recompiles in one test case through `compileBand`, and one generated slot per band also through the shared
`CurriculumBandFiller.fillOne` (FR-R03G1603-010). No change to the R03-G16-01/02 files.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency; pure value types, `Sendable`; typed throws).
- **Primary Dependencies:** R03-G16-01/02 Core (`ColorVaultsLevel` with its validating initializer
  `init(version:id:parents:source:shifts:filterStarts:filterWidths:pinned:targets:budget:certifiedImpossible:)`
  `throws(ColorVaultsError)` whose last check is `startSolved`, `turnableGates`, `startSetting`, `settingCount`,
  `tree`, `target(of:)`, `fingerprint`, `canonicalData`, `decode`; `VaultSetting` (`shifts`, `line`); `VaultTarget`;
  `ColorVaultsField` `hues`, `lit`, `physicalJudge`, `judge`, `variables`, `setting(_:values:)`, `turned`, `gateID`,
  `control(_:id:)`, `walls`, `domainSize`; `VaultJudgement.canonicalText`;
  `ColorVaultsSolver.solve(_:start:budget:)`, `defaultBudget` 4,000,000, `certificateLimit` 32,768; `VaultWitness`,
  `VaultContrast`, `VaultSolverResult`, `VaultSolverError`; `ColorVaultsPuzzle.isBoard`; `ColorVaultsReplay`
  `verify`/`verifyCertificate`/`actions(for:in:)`); VisualCoreSimulation (`SeededRandom`, `SeedDerivation`,
  `CurriculumAcceptance`, `CurriculumSolveSummary`, `CurriculumBandAssembly` with `joinBands`, `CurriculumBandFiller`
  with `fillOne`, `CurriculumRejection`, `CurriculumManifestCheck`, `CurriculumText`, `CurriculumDocument` with
  `decodeCatalog`, `CurriculumRepair` with `CurriculumProbe`, `CurriculumDraw` (`start`, `competitor`),
  `CurriculumIdeas` (`isTaught`, `firstTwin`), `CanonicalJSON` with `fingerprint` and `leastFingerprint`,
  `PuzzleValidator`, `LevelVarietyPlanner`, `ProductRefutation`); VisualCoreMath (`HueStep` `init(wrapping:)`,
  `adding`, `isOnArc(from:width:)`; `DriveTree` `depth(of:)`, `adjacentPairs`; `RingTurns.distance`; `DialTurn`;
  `StableHash`). No new package dependency.
- **Storage:** one bundled resource, `ColorVaults/Core/Resources/ColorVaultsCurriculum.json` (schema 1), the first
  resource of `ColorVaultsCore`.
- **Testing:** Swift Testing on the host and on the iOS 27.2 and 26.5 simulators (package tests only).
- **Target Platform:** iOS 26+, macOS 15 host.
- **Project Type:** a pure-logic module inside the shared experience package of the one app (ADR-0009).
- **Performance Goals:** measured, not asserted on CI. Model: 1.2 … 5.2 attempts per accepted level (spec
  grounding); solver work 13, 25 or 37 nodes by turnable count; the twin test and the screen walk at most 1,728
  settings per draft. Budget: every test case under 30 s on the host; the Swift figures go to research §Tuning after
  the probe test runs. Loading the resource well under 1 s.
- **Constraints:** deterministic; no clock, no system random source, no file input to the compiler; integers only;
  no change to existing behaviour (the R03-G16-01/02 pins and every earlier curriculum digest unchanged).
- **Scale/Scope:** 3 new game source files (compiler, curriculum, authored recipes), 1 resource, 3 new game test
  files (one the probe); a `Package.swift` resources entry; no API baseline change (game modules are outside it).

## Constitution Check

*GATE: passed before Phase 0 research; re-checked after Phase 1 design (unchanged).* Constitution 2.21.0.

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No rendering and no GL; R03-G16-04/05 render these levels on the existing ANGLE path. | PASS |
| II App-neutral public API | No VisualCore change; game API in `ColorVaultsCore` with `///` docs; no name collides with an existing public name in `Packages/`. | PASS |
| II-a Preserve the reference | No ProjectM type; the seven-step reference regression runs in two chunks. | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, no thread ownership. | PASS |
| IV Host-testable, test-first | Every new function has host tests; the counterexamples are the committed fixtures. | PASS |
| V Implementation before devices | No device items, no device automation; nothing waits for ImplementationLock-100. | PASS |
| VI Evidence over assertion | Witness replay, certificate re-check, brute force and `certify` on all 100, screen = solver, digest on 3 platforms, resource byte equality; model figures labelled as model. | PASS |
| VII Native, accessible UI | No UI in this feature (teaching notes are data for later features). | PASS |
| VIII Public Apple APIs | `Bundle.module`, `JSONEncoder`, `JSONDecoder` only; nothing collected or sent. | PASS |
| IX Bounded untrusted input | The resource is decoded with every level re-validated by `ColorVaultsLevel.decode`, the schema, the entry count and positions and the digest; refusals `r3-g16.curriculum`. | PASS |
| X Licensing and provenance | Levels are generated by code from a fixed seed or written as recipes checked on the lead's model; no external content. | PASS |
| XI One app, stable identity | Extends `ColorVaultsCore`; no target, bundle id, scheme or store listing. | PASS |
| XII One purchase, no advertising | Unaffected; premium via the shared purchase controller. | PASS |
| XIII Code-driven visuals | Level data only; the variety record feeds code-only visuals later. | PASS |

CLAUDE.md rule 13 (reuse): every game-free step uses the committed shared filler (with `fillOne`), assembly, repair,
draw, competitor pick, idea gate, twin search, manifest check, least fingerprint, text, document and acceptance;
nothing is copied. The draft view, the clash-free target draw, the chamber targets, the repair rule, the screen and
the geometry key are game rules and stay in `ColorVaultsCore`.

## ADR statement

No new ADR. The feature adds game logic inside an existing experience module and uses shared steps unchanged, within
ADR-0009 (one app) and ADR-0010 (constitution 2.0.0).

## Architecture

```text
VaultCurriculumManifest.standard (id "color-vaults", seed 0x0000cbccb57a181b, 5 VaultBandShape, 10 VaultRecipe)
  └─ ColorVaultsCompiler.compile(manifest)
       CurriculumBandAssembly.joinBands(bandCount 5, band: compileDetailed, key: geometryKey, position)
       per band b: CurriculumBandAssembly.assemble(...,
                     check: authored recipe i → twin? → level ("cv-key", 60) → repaired (0 rounds)
                            → accept(..., moves 1...24, own slack) → taught? → unseen? or .recipe(index:reason:)
                     candidate (random from the filler; one slot also via CurriculumBandFiller.fillOne): {
                       draft = generate(shape, &random)
                         n; parents from the open chambers (depth ≤ 2, < 3 inner); turnable gates (Fisher–Yates
                         prefix of length m); source; per gate width, then start (width > 0); clash-free target
                         shift per gate; twin test firstTwin(turnable settings, key: shown inner chambers) → "twin";
                         first hue target on a lit inner chamber → "dark"; further targets from the pool → "crowded"
                       offset = int(0 … n − 2)
                       CurriculumRepair.repaired(draft, maxRounds 8,
                         probe: level at target refused startSolved? (built → "targetFails", other → "invalidLevel")
                                → screen(draft) → settled | ambiguous(goal, [first other solution]),
                         repair: the first inner chamber from offset (wrapping) without a target, allowed (dark only
                                 where the band allows), showing something else under the competitor gets its shown
                                 value as target while targets < mostTargets, else nil)
                       n′ = int(shape.moves)
                       start = CurriculumDraw.start(target shifts of the turnable gates, sizes 12, halfWidths 6,
                                 moves n′…n′, tries 64, distance: Σ RingTurns.distance(·, ·, 12),
                                 solves: the level built at the draw is refused startSolved) → "noCandidate"
                       level = level(from: recipe, "cv-key", 60) ?? "invalidLevel"
                       accept(level, target, shape.moves, slack) → rejection | witness; moves ≠ n′ → "turnsMismatch"
                       CurriculumIdeas.isTaught(ideas, band b, introduction) false → "untaught"
                       "cv-key" fingerprint or geometry key in seen → "duplicate"
                     })
                   → authored values, then generated sorted by (moveCount, fingerprint); ids cv-001 …;
                     rebuilt with final id and budget = moves + slack; world, tier, variety, slot, attempt per entry
       entries → ColorVaultsCurriculum (digest via CurriculumText.catalogDigest)
  catalog.encoded() ⇄ CurriculumDocument<StoredEntry> ⇄ Resources/ColorVaultsCurriculum.json
                    ⇄ load() = CurriculumDocument.decodeCatalog(data, schema 1, as: VaultCurriculumError.self, ...)
accept: physicalJudge(target) == .solved? (targetFails) → ColorVaultsSolver.solve(level, start: nil,
        budget 4,000,000) (a thrown VaultSolverError is invalidLevel)
        → CurriculumAcceptance.accept(witness, kind, summary, moves, slack, largestBudget 60,
          replays: ColorVaultsReplay.verify on the level rebuilt with budget moves + slack, flag kept)
```

The sketch names the steps only; the draws and their order are spec clarify Q2's (the single source).
The screen walks the turnable settings in the solver's entry order (the first turnable gate outermost, shifts 0 … 11
ascending, the target skipped) and stops at the first setting whose level the initializer refuses with
`startSolved`, i.e. the first one `ColorVaultsField.physicalJudge` solves. It only steers the repair: a level is
accepted on the solver's count and certificate alone, and the tests require screen and solver to agree on every
catalog level, fixture and probe draft.

### Call and data flow

1. The test target (never the app) calls `compile`, `compileBand` or `compileSlot`; the shared filler hands each
   attempt a `SeededRandom` seeded from the manifest seed, the global level index and the attempt index
   (`SeedDerivation`).
2. `generate` draws only from that source, in the fixed order of clarify Q2; `shown` gives what each chamber shows
   at a setting (hue raw value where lit, 12 where dark), the key of the twin test and of the repair.
3. `CurriculumRepair.repaired` alternates the probe (target check, then `screen`) and the repair; the competitor
   comes from `CurriculumDraw.competitor` over the screen's one solution as the turnable gates' shifts.
4. The start is drawn by `CurriculumDraw.start` on the turnable gates' target shifts; pinned gates keep theirs.
5. `accept` builds the `CurriculumSolveSummary` through `CurriculumAcceptance.accept` and returns the witness or the
   first rejection; the move count must equal the drawn n′.
6. The filler sorts and deduplicates; `finalEntries` rebuilds the levels with ids and budgets, adds world, tier,
   variety, slot and attempt; `joinBands` refuses a key repeated across bands; `encoded()` writes the resource when
   `VC_WRITE_CURRICULUM` is set in the probe test.
7. The app (a later feature) calls `ColorVaultsCurriculum.load()`: resource bytes, schema, every level's canonical
   decode, every witness row, the entry count and positions, the digest; any refusal is `VaultCurriculumError` with
   reason code `r3-g16.curriculum`.

### Package dependency graph

```text
VisualCoreMath ◄── VisualCoreSimulation
      ▲                  ▲
      └──── ColorVaultsCore (+ compiler, curriculum, authored recipes, resource) ◄── ColorVaultsCoreTests
```

`Package.swift` gains `resources: [.copy("Resources/ColorVaultsCurriculum.json")]` for `ColorVaultsCore`
(`Packages/ExperiencesRound03/Package.swift:194` declares the target without resources today). No product, target or
test target is added; `ColorVaultsCore` already depends on both VisualCore products.

### XcodeGen

No change. `project.yml` does not link `ColorVaultsCore`; it is linked at the integration gate X-R03-G16.

### Context lifecycle and CPU/renderer isolation

None: no GL context, no Metal, no threads of its own (Swift Testing's parallel cases each compile their own band on
value types). The scene compiler (R03-G16-04) and lighting (R03-G16-05) later portray its levels from the stored
resource. No Swift/GLSL boundary in this feature.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g16-03-procedural-level-compiler-and-autho/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/curriculum.md         # the Color Vaults compiler and curriculum
├── checklists/
└── tasks.md                        # /speckit-tasks
```

### Source Code (repository root) and file ownership

| File | Change | Owner |
|---|---|---|
| `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsCompiler.swift` | new | agent A |
| `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsCompilerTests.swift` | new | agent A |
| `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsCurriculum.swift` | new | agent B |
| `Packages/ExperiencesRound03/ColorVaults/Core/ColorVaultsCurriculum+Authored.swift` | new | agent B |
| `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsCurriculumTests.swift` | new | agent B |
| `Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsProbeTests.swift` | new | lead |
| `Packages/ExperiencesRound03/ColorVaults/Core/Resources/ColorVaultsCurriculum.json` | new, generated | lead |
| `Packages/ExperiencesRound03/Package.swift` | modify (resources entry) | lead |
| `README.md`, `docs/automatedtesting.md` | modify | lead |
| `.github/workflows/ci.yml` | none expected (ColorVaults already in round-three group c) | lead |

The interface between agents A and B is the contract ([contracts/curriculum.md](contracts/curriculum.md)): B's types
(`VaultRecipe`, `VaultBandShape`, the manifest, the entry, the error, the catalog) are what A's compiler reads and
returns; A's internal helpers that B's tests call through `@testable` (`recipe(of:)`, `seenKeys(of:)`,
`checkAuthored`, `candidate`) are named there too.

## Fail-closed paths and numeric stability

- **Integers only.** Hues and shifts mod 12 through `HueStep` and `RingTurns`, filter arcs through
  `HueStep.isOnArc`, keys canonical JSON of integers; the only `Double` values are the variety record from the
  shared planner.
- **Recipes.** Every drawn value lies inside the R03-G16-01 ranges; the level initializer validates it; a refused
  recipe is `invalidLevel` (generated) or `.recipe(index:reason:)` with the level's reason code (authored).
- **Twins.** A hidden target with a twin is refused (`twin`) before any target draw or solve; an authored one
  refuses the compilation (`recipe(index:reason: "twin")`).
- **Uniqueness.** Accepted only with a certificate and a solution count of 1 from the solver; the screen never
  accepts (a screen answer of nil for an unbuildable recipe cannot pass: the probe checks the target first and the
  solver decides); the tests re-check every certificate with `ColorVaultsReplay.verifyCertificate`.
- **Reachability.** The start is the target moved by drawn offsets in −6 … 6; the solver's witness proves the fewest
  turns and `ColorVaultsReplay.verify` replays it through the play within the final budget.
- **Search bounds.** Solver budget 4,000,000 per solve (a catalog level needs at most 1,885 nodes); twin test and
  screen at most 1,728 settings per call (20,736 for a 4-turnable shape, never in the standard manifest); at most 8
  repair rounds; 64 start tries; attempts per level bounded by the shape (2,000 in the standard manifest, at most
  10,000); 2 key images per level.
- **Catalog.** Fewer than 100 accepted levels throws `.exhausted(band:level:rejections:)`; `load` refuses another
  schema, a wrong digest, an entry count other than 100, an entry out of position or band, or any malformed field,
  level or witness row, with reason code `r3-g16.curriculum`. A band that cannot be filled never replaces the stored
  resource (the write runs only after a full compile).

## Memory budget

Bounded by the solver: at most 32,768 certificate entries per solve (`certificateLimit`; at most 1,885 nodes and
1,728 solutions on a catalog shape, 34 entries in the model's band-5 levels). The twin test and the screen hold one
setting and one shown vector (at most 12 Int each) at a time; per candidate at most 12 chambers, 11 targets and 2 key
images (each a tree of at most 12 nodes). The resource is estimated at under 200 KB (100 entries of at most about
2 KB; Interference Orchard's is 73,705 bytes) against the 1 MB guardrail; one decoded catalog in memory; certificates
are not stored.

## Tests and commands

All evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G16-03 --name <check> -- <command>` with
relative paths only. Builds and app tests run in the foreground or as bounded background runs, each under 540 s.

| Check | Command |
|---|---|
| `baseline` | `git diff --exit-code --stat 8501d00bf -- Packages/ExperiencesRound03/ColorVaults/Core` (before agents install) |
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsProbeTests` |
| `resource-write` | `VC_WRITE_CURRICULUM=1 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsProbeTests` |
| `host-bootstrap` | diagnostic only, never sealing: `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCoreTests --skip ColorVaultsCurriculumTests` (the suite that reads the resource) with the bootstrap `{}` resource |
| `host-core`, `host-core-r2` | `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCoreTests` |
| `api` | `python3 scripts/check_public_api.py` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/ColorVaults/Core` |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2` (then `sim-26.5`) `--action test --only-testing ColorVaultsCoreTests --result-name r03g1603-core-27` (`-26`) |
| `ci-mirror-c` | `swift test --package-path Packages/ExperiencesRound03 --filter` with group c's filter from `ci.yml` (`'PhasePrism\|PolarWaveglass\|…\|ColorVaults\|…\|GeodeLocksmith'`) |
| `round03-curricula` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` (earlier digests unchanged) |
| `type-check-scan` | `swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` (no warning in a new file) |
| `reference-1`, `reference-2` | the reference regression in two chunks (`release_check.py --only …`) |
| `script-tests-a`, `-b`, `-c` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'` (alone) |
| `docs` | `python3 scripts/validate_docs.py` |
| `catalog` | `python3 scripts/build_catalog.py --check` (last, before seal and record) |

- **CI group c:** ColorVaults is in `round03-host-tests` group c, whose local mirror already took 403 s at R03-G16-02
  (`.autonomy/migration/checks/R03-G16-02.ci-mirror-c.json`), against the 540 s limit. The new ColorVaults tests are
  budgeted under 100 s in all (the sum of the new suites' times in `host-core`), so a move to group d is likely.
  Procedure, as R03-G14-03 and R03-G15-03: run `ci-mirror-c`; if it exceeds about 450 s (or the new suites exceed
  100 s), move `ColorVaults` from group c's filter to group d's in `.github/workflows/ci.yml` with a dated comment
  naming the measured seconds, then record `ci-mirror-d` (group d's filter) and `ci-mirror-c-r2`, each under 540 s.
- **Fixtures:** recipes in code; the standard seed; a test-only small manifest for refusals and exhaustion; the three
  spec counterexamples are the committed levels `r03-g16-cx-still` (`VaultSolverFixtures.cxStill`), `r03-g16-deep`
  (`VaultFixtures.deep`) and `r03-g16-cx-flag` (`VaultSolverFixtures.cxFlag`), plus their recipe forms (cx-still
  with hidden target shift 3; the width-2 variant with hidden target 1). No placeholder levels. Pins follow the
  "RECORD" rule (clarify Q5).
- **Deterministic fixture format:** the stored catalog is the canonical `CurriculumDocument` bytes
  (`CanonicalJSON.encoder`, sorted keys, one LF); authored recipes and test recipes are Swift values built by plain
  initializer calls with typed array literals (no nested-closure literals: CI type-check rule); expected numbers come
  from the spec's model tables; generated expectations are read from the stored resource, never re-derived from the
  model.
- **References:** the solver and an independent certificate re-check on all 100 levels; `PuzzleValidator.certify`
  (uniqueness `.goal`, `FairnessBudget(maxLength: 24)`: `.valid`, one solved state, shortest = the solver's moves) and
  an in-test brute force (`VaultSolverFixtures.brute`, the independent plain judgement `VaultFixtures.plainJudge` over
  every setting, at most 1,728; exactly the target, which `physicalJudge` also solves) on all 100 levels; the screen
  against the solver's count; resource byte equality with a fresh compile (each band in one case through `compileBand`,
  one generated slot per band through `compileSlot`).
- **Resource bootstrap:** until the first compile the resource holds `{}` in the working tree only; the
  `Package.swift` entry is committed together with the generated file, in one commit with the sources and tests of
  T-004 … T-025 (as 8e5e58387 for R03-G15-03); nothing is pushed in between.
- **Simulator matrix:** `sim-27.2` and `sim-26.5` by runtime name, package tests only (`ColorVaultsCoreTests`).
- **Device automation prepared but disabled:** none for this feature (pure logic; Rule 5 and constitution V). No
  `VC_RUN_AUDITS`, no device destination, nothing to enable after ImplementationLock-100.

## Rollback

Revert the commits. The change is additive (new files, one resources entry).

## Parallel work and ownership

- **The lead:** `Package.swift`, the probe test, the generated resource, tuning of the standard manifest's attempt
  limits, the READMEs and documents, every run, pin, tick and commit.
- **Agent A:** `ColorVaultsCompiler.swift` and `ColorVaultsCompilerTests.swift` (level build, shown, twin, generation,
  dark, crowded, screen, repair, start, acceptance, geometry key, ideas, compile, compileBand and compileSlot, the
  three counterexamples).
- **Agent B:** `ColorVaultsCurriculum.swift` (ideas, recipe, band shape, manifest, entry, error, catalog, digest,
  encoding, decode, load), `ColorVaultsCurriculum+Authored.swift` (the 10 authored recipes of the spec table, checked
  on the model `g1603/authored.json`) and `ColorVaultsCurriculumTests.swift`.

One writer per file; agents draft in scratchpad copies, never build, test, commit or push; the lead retests every
draft before a task is ticked. Model files: `InterferenceOrchardCompiler.swift`, `InterferenceOrchardCurriculum.swift`,
`InterferenceOrchardCurriculum+Authored.swift`, `InterferenceOrchardProbeTests.swift` and their tests (R03-G15-03).

## Pre-mortem (chromatic logic visual complexity as it bears on a compiler)

| Risk | What catches it |
|---|---|
| A turnable gate behind a dark parent, or dark on a wide arc: 2 … 12 settings show the same vault (counterexample 1) | The twin test (`firstTwin`, key = what every inner chamber shows) before any target draw: `twin` |
| A hidden target that clashes: two lit neighbours share a hue, the solution looks wrong | The constructive clash-free target draw (dark, or a hue other than the lit parent's and earlier lit siblings') |
| Several settings solve: the player sees a "right" vault that the game calls wrong | The screen steers the repair; acceptance only on the solver's count 1 and certificate |
| A hue-rotated, hue-reflected copy with its chambers relabelled passes as new (SC-R03G1603-003) | The 2-image canonical-tree key, hues relative to the source, children sorted by fingerprint (clarify Q3) |
| A filter's reflected arc keyed wrongly (start a, width w → −a − w + 1) makes the key unsound | Tests: every key image of a level keeps the solution count and moves; authored 6's four copies share one key |
| Generated levels use an idea before its band (a clash contrast in band 1, a leak before band 4, `crowd` in band 4) | `untaught` through `CurriculumIdeas.isTaught` |
| Twelve chambers with 4 … 8 marks and 6-wide filters overload the eye in band 5 | Band shapes cap chambers per band (2 → 12), targets (1 → 4 drawn, at most 8); R03-G16-04/05 portray hue with `HueGlyph` as the secondary code |
| A witness longer than its budget, or a flagged level that solves (counterexamples 2, 3) | Final budget = moves + slack; `ColorVaultsReplay.verify` (`unverified`); the decoder refuses such a stored entry |
| The new resources entry or files change an earlier curriculum | Every earlier curriculum test pins its digest (`round03-curricula`) |

## Complexity Tracking

No constitution violation; nothing to justify.
