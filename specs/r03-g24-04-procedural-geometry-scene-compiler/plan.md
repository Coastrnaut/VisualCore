# Implementation Plan: R03-G24-04 — Snowflake Foundry: procedural geometry scene compiler

**Branch**: `main` (owner ruling 2026-11-11) | **Date**: 2026-12-27 | **Spec**: [spec.md](spec.md)
**Input**: the clarified specification (C1 … C11 and Q1 … Q5 binding), the archived `/speckit-plan` prompt of R03-G24-04
with its canonical overrides (Auto-Creator.md §19.4), and the lead's ruling of 2026-12-27 on the lift.

## Summary

One rule and one tick of a Snowflake Foundry level become one deterministic, closed, budgeted scene. A new target
`SnowflakeFoundryScene` compiles (level, rule, tick, tier) into eleven part kinds with integer records and two digests.
A new target `SnowflakeFoundryExperience` draws it through the shared `PartMeshDrawing` and writes five stills on iOS
27.2. Ice, target and judgement come from one `SnowflakeFoundryMould.readout`; the geometry decides none of them.

Before the scene, six shared pieces go into VisualCore ([contracts/lift.md](contracts/lift.md)): slot and attempt
stamps, hexagonal images, the place check of stored entries, the lock repair, the hexagonal world layout, and the
nearest-mesh raster. Snowflake Foundry and Geode Locksmith forward to the first four with every pin unchanged.

An independent Python model predicts the scene: 800 curriculum scenes with row sums 2,249,058 / 1,911,962 / 1,506,650 /
1,270,482 vertices, 13 … 16 parts, no step-down, 334 probe lines. **All figures here are predictions until a row of this
gate reproduces them.**

## Technical Context

**Language/Version**: Swift 6 (strict concurrency), Swift Testing.
**Primary Dependencies**: `SnowflakeFoundryCore` (R03-G24-01 … 03), `VisualCoreScenes`, `VisualCoreMath`,
`VisualCoreSimulation`; `VisualCoreRendering` on iOS only.
**Storage**: none at run time; five PNG stills and `SHA256SUMS` under `docs/apps/snowflake-foundry/stills/ios27` (new).
**Testing**: host `swift test` with a filter per row; one iOS 27.2 pass from an export; script tests in three parts.
**Target Platform**: iOS 26.5 and 27.x. The scene target is pure Swift; the experience target is empty on macOS.
**Project Type**: scene and experience targets of one game, plus additive library code in VisualCore.
**Performance Goals**: compile time of sf-087's target on tier 0, printed by a release run and read against the spec's
bound, never asserted.
**Constraints**: closed parts; `FamilyBudget.round3(.crystalSolids, tier:)`; equal bits in one build configuration; no
clock, randomness or global state; no device before ImplementationLock-100; every run under 540 s.
**Scale/Scope**: 100 levels, 200 start and target rules, 310 witness edits, ten kernel fixtures; 65 new declarations in
the game (205 → 270), 10 new lines in the VisualCore baseline (N → N + 10; N is what `api-before` prints, 6,674 at
`23e16e274`).

## Constitution Check

*GATE: before research, and again after design. Principles of `.specify/memory/constitution.md` 2.21.0.*

| Principle | Before research | After design |
|---|---|---|
| I Proven renderer only | pass: shared part drawing on GL ES → ANGLE → Metal | pass: no new GLSL |
| II App-neutral public API | pass with work: a lift is planned | pass: six pieces without a game's name; baseline and docs in the same commit |
| II-a Preserve the reference | due: VisualCore changes | pass when `reference-1` and `reference-2-x` are green |
| III GPU lifecycle and threads | pass | pass: `@MainActor` drawing, no GL in the scene target |
| IV Host-testable, test-first | pass: a pure function | pass: pieces are probed before the compiler is written |
| V Implementation before devices | pass | pass: device steps listed and disabled |
| VI Evidence over assertion | pass | pass: predictions and evidence are kept apart |
| VII Native, accessible UI | pass: no UI | pass: states by shape, count, height and place; `shapesStayVisible` |
| VIII Public APIs, privacy | pass | pass |
| IX Bounded untrusted input | pass: refusals before any build | pass: 16 parts, 342 arms, 256 cache entries |
| X Licensing and provenance | pass | pass: geometry from the level's numbers |
| XI One app | pass | pass: library targets only |
| XII One purchase, no ads | pass | pass: untouched |
| XIII Code-driven visuals | pass | pass: procedural meshes only |

No deviation, before or after design.

## Copy check

Read at `37037af35` and again at `acc019307`; each row is searched again when the task starts (path `Packages/*/Sources`
unless named).

| Need | Search | Result |
|---|---|---|
| a scene of this game | `ls Packages/ExperiencesRound03/SnowflakeFoundry` | `Core`, `CoreTests` only |
| hexagonal cell → world | `grep -rn 'enum HexLayout'` | none: lift L5 |
| facet image, place check | `grep -rn 'func facetIndex\|func standsInPlace'` | none: lifts L2, L3 |
| nearest mesh per pixel | `grep -rn 'func nearest'` | ray hits and touch picking only, no raster; four private copies in look tests: lift L6 |
| prisms, polar outlines | `grep -rn 'func flatPrism\|func polar'` | MeshPlacement.swift:61, MeshOutline+Polar.swift:30: used |
| balls, frames of axes | `grep -rn 'func beads\|func framed'` | MeshPlacement+Beads.swift:35, MeshPlacement+Frame.swift:35: used |
| boxes, bands, revolutions | `grep -rln 'func bevelledBox\|func band('` | MeshShapes.swift, MeshPlacement.swift: used |
| closed check, rows, cache | `grep -rn 'func closed\|func firstFitting\|class MeshCache'` | SceneMeshBuild.swift:35, SceneRowPlan.swift:28, MeshCache.swift:21: used |
| budget | `grep -rn 'func round3'` | BatchPlanner.swift:132: used |
| camera, bounds | `grep -rn 'func authoredCamera\|func sphere(enclosing'` | SphereFraming.swift:138, MeshBounds.swift:41: used |
| GPU part table | `grep -rn 'class PartMeshDrawing'` | PartMeshDrawing.swift:44: used |
| one mesh of several | `grep -rn 'func mergedOrFirst'` | Mesh+MergedOrFirst.swift:11 (R03-G17-06): **not used**; it gives the first mesh when a merge is refused, so a part would lose shapes without an error. Parts use `Mesh.merged`, which throws |

The spire stays in the game (Q5): no second caller.

## Project Structure and writers

One writer per file. "Lead" writes all shared files.

| Writer | File |
|---|---|
| Lead (lift) | `Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift`; `…/VisualCoreSimulation/CurriculumBandAssembly.swift`, `CurriculumStore.swift`, `CurriculumRepair.swift`; `…/VisualCoreScenes/HexLayout.swift` (new), `ProjectedCoverage+Nearest.swift` (new) |
| Agent T (lift tests) | `Packages/VisualCore/Tests/`: `HexSymmetryTests.swift`, `CurriculumBandAssemblyTests.swift`, `CurriculumLiftTests.swift`, `ProjectedCoverageTests.swift`, `HexLayoutTests.swift` (new) |
| Lead (forwards) | `SnowflakeFoundryCompiler.swift`, `SnowflakeFoundryCurriculum.swift`, `GeodeLocksmithCompiler.swift`, `GeodeLocksmithCurriculum.swift` |
| Agent A | `SnowflakeFoundry/Scene/`: `SnowflakeFoundryScene.swift`, `SnowflakeFoundrySceneCompiler.swift`, `SnowflakeFoundrySceneCache.swift` (new) |
| Agent B | `SnowflakeFoundry/SceneTests/`: `SnowflakeFoundrySceneFixtures.swift`, `SnowflakeFoundrySceneTests.swift`, `SnowflakeFoundryScenePinSetTests.swift` (new) |
| Agent C | `SceneTests/SnowflakeFoundrySceneProbeTests.swift`, then `ExperienceTests/SnowflakeFoundryStillTests.swift` (new) |
| Agent T, after the lift | `SnowflakeFoundry/Experience/SnowflakeFoundryGeometryDrawing.swift` (new) |
| Lead | `Packages/ExperiencesRound03/Package.swift`, `.github/workflows/ci.yml`, `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`, `README.md`, `docs/automatedtesting.md`, `docs/apps/snowflake-foundry/stills/ios27/` |

### `Packages/ExperiencesRound03/Package.swift`

Products, directly after the `SnowflakeFoundryCore` product:

```swift
        // R03-G24-04: Snowflake Foundry's scene compiler and its GL drawing.
        .library(name: "SnowflakeFoundryScene", targets: ["SnowflakeFoundryScene"]),
        .library(name: "SnowflakeFoundryExperience", targets: ["SnowflakeFoundryExperience"]),
```

Targets, directly after `SnowflakeFoundryCoreTests`:

```swift
        // R03-G24-04: Snowflake Foundry's scene compiler on the shared hexagonal layout, and its GL drawing.
        .target(name: "SnowflakeFoundryScene",
                dependencies: ["SnowflakeFoundryCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "SnowflakeFoundry/Scene"),
        .testTarget(name: "SnowflakeFoundrySceneTests",
                    dependencies: ["SnowflakeFoundryScene", "SnowflakeFoundryCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "SnowflakeFoundry/SceneTests"),
        .target(name: "SnowflakeFoundryExperience",
                dependencies: ["SnowflakeFoundryScene", "SnowflakeFoundryCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore)],
                path: "SnowflakeFoundry/Experience"),
        .testTarget(name: "SnowflakeFoundryExperienceTests",
                    dependencies: ["SnowflakeFoundryExperience", "SnowflakeFoundryScene", "SnowflakeFoundryCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "SnowflakeFoundry/ExperienceTests"),
```

No other list learns of the products now. `project.yml`, the app's registrations and the linked products of the script
tests follow at registration (R03-G24-10 and X-R03-G24).

## Architecture and data flow

```text
level, rule, tick, tier
  └─ refusals (tier, tick, rule, budget lookup) ── error, nothing built
       └─ SnowflakeFoundryMould.readout (once) ── frames, target, judgement
            ├─ level parts per row (mould, rim, studs, target, seeds, console) ─ kept by the cache
            ├─ dial, clock, arms, ice ─ MeshCache by exact key
            ├─ verdict ─ last tick only
            └─ SceneRowPlan.firstFitting → closed check → snapshot (parts, records, bounds, digests)
                 └─ SnowflakeFoundryGeometryDrawing (iOS, main actor) → PartMeshDrawing → GL ES → ANGLE → Metal
```

```text
SnowflakeFoundryExperience ─┬─ SnowflakeFoundryScene ─┬─ SnowflakeFoundryCore ── VisualCoreMath, VisualCoreSimulation
                            │                         └─ VisualCoreScenes, VisualCoreMath, VisualCoreSimulation
                            └─ VisualCoreRendering (iOS only), VisualCoreScenes, VisualCoreMath
```

No edge from Core to Scene, from Scene to Rendering, or between games.

## Decisions (ADR summary)

Reasons and rejected options: [research.md](research.md).

| # | Decision |
|---|---|
| D1 | Six lifts in one own commit of this gate, before scene code; no shared window, and only one VisualCore change open among all gates (R4) |
| D2 | `HexLayout` is a namespace with an `origin` argument, exactly as R03-G25-04 calls it |
| D3 | `nearest` returns indices only and is test support |
| D4 | One compile path: `compile` asks a fresh cache |
| D5 | Exact packed cache keys; an evicted part is rebuilt equal |
| D6 | The verdict is a kernel text in the snapshot, not a scene decision |
| D7 | Readability is a host test with floors under the model's least values |
| D8 | Suites move from CI group a to h |

## Boundaries

- **Swift and GLSL**: no GLSL is added. The scene target hands meshes and roles over; the drawing owns the colours.
- **Fail closed**: order and codes in contracts/scene.md §5. A call refused for its tier, tick or rule builds
  nothing. The drawing keeps no partial picture when a GPU build fails: it draws nothing and names the reason.
- **Context lifecycle**: `releaseGPU` and `teardown` free the part table; the next frame rebuilds from the snapshot.
  Snapshots are `Sendable` values, so compile work may run off the main actor. The cache is a class for one owner.
- **Numeric stability**: facts are integers. x is exact for every legal mould; z has at most three roundings. Records
  digests hold in every configuration; mesh and scene digests are compared in debug builds only.
- **Fixtures**: ten kernel levels as literals, checked by fingerprint against
  `SnowflakeFoundryLevelTests.pinnedFingerprints`. Growth, layout, counts and records are written a second time on the
  test side from the rule text; they never call the scene target. No new file format.

## Pre-mortem: crystal solids visual complexity

*One month later the gate is sealed and R03-G24-05 stops, because players misread the mould.*

| # | Risk | Early test |
|---|---|---|
| 1 | A plinth under a spire cannot be told from a wrong spire on a large mould | `shapesStayVisible`; the sf-081 still read by eye |
| 2 | The lift changes a stored curriculum | `host-core` and `host-core-gl` directly after the forwards, before any scene code |
| 3 | The scene suite is slow: up to 6.9 million vertices are checked for closure | CPU seconds of `host-scene`; each distinct part is checked once; CI runs the short sweep |
| 4 | Clock and arms cannot reach 100 pixels in the omission check | counted already: 86 and 111; bound 60 (ruling R1) |
| 5 | Mirrored or shifted facets: a wall stands on the wrong side | `outlineIsTheFacets`, `cellShapesStayInsideTheWalls` on asymmetric moulds |
| 6 | Small floors fail through another raster rule | first run prints all least values beside the model's |
| 7 | Group h passes 432 s | `ci-mirror-h` before the push |
| 8 | Arms cannot get their own look codes later | hand-over 1 below |

## CI (C11)

Two edits in job `round03-host-tests` of `.github/workflows/ci.yml`. Group a's filter (line 296 today) loses
`SnowflakeFoundry|`:

```yaml
            filter: 'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard|GeodeLocksmith'
```

Group h (lines 347–348 today) becomes:

```yaml
          # R03-G24-04 (2026-12-27): Snowflake Foundry moves here from group a with its scene suites; clarify C11.
          - group: h
            filter: 'AuroraGeode|SnowflakeFoundry'
```

No script lists the groups. `docs/automatedtesting.md` names them in prose (first at line 17) and is updated with the
record. Estimate for h: 311 … 331 s, the sum of Aurora Geode's 170 s, the core suites' 51 s and this gate's 90 … 110 s.
Corrected at implementation, 2026-12-27: this gate's suites take 65 … 90 s with the short sweep, so h is 286 … 311 s
here. A runner with fewer and slower cores needs longer: the scene suite alone costs 234 … 381 CPU seconds here.
R03-G25-04 relies on the move. Above 432 s: a ninth group for Snowflake Foundry with the next free letter, measured
again before the push. R03-G25-04 reserves the letter i for the same case, so the first gate that needs it takes it.

## Simulator route

1. Commit first; export HEAD with `git archive` to `<export>`, outside the documents folder; clone the
   `ANGLEFrameworks` build folder of the submodule to the same place in the export.
2. Warm up with `build-for-testing` in the shell. This is the first iOS compile; nothing is pushed before it passes.
3. `sim-27` with `TEST_RUNNER_VC_WRITE_STILLS` unset, then export it and run `stills-27`.
4. Copy the PNGs, write `SHA256SUMS`, compare, and look at each picture.

iOS 26.5 and the comparison of both runtimes belong to X-R03-G24. The device run is prepared (same suites, D1 … D3) and
disabled until ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`).

## Run-checks

Each row is `python3 scripts/migration_ledger.py run-check --gate R03-G24-04 --name <name> -- <argv>`. `<ER3>` is
`Packages/ExperiencesRound03`, `<VC>` is `Packages/VisualCore`; `\|` in the table is a plain `|`. Seconds are estimates
from sibling gates' records.

| # | Name | Argv | What it proves | s |
|---|---|---|---|---|
| 1 | `api-before` | `python3 scripts/check_public_api.py` | N declarations before the lift (6,686 on 2026-12-27) | 2 |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages <ER3>/SnowflakeFoundry --baseline .build/r03g2404-sf-api-before.txt --update` | 205 declarations | 1 |
| 3 | `lift-names` | `git grep --no-index -L -F -e 'func facetIndex' -e 'func images(of' -e 'stamped:' -e 'func standsInPlace' -e 'static func locked' -e 'enum HexLayout' -e 'func nearest(_ meshes' -- <VC>/Sources/VisualCoreMath/HexSymmetry.swift <VC>/Sources/VisualCoreSimulation/CurriculumBandAssembly.swift <VC>/Sources/VisualCoreSimulation/CurriculumStore.swift <VC>/Sources/VisualCoreSimulation/CurriculumRepair.swift <VC>/Sources/VisualCoreScenes/ProjectedCoverage.swift <VC>/Sources/VisualCoreScenes/LatticeLayout.swift` | exit 0 **and all six file names in the log**: no piece was lifted before. A missing name means that this file already holds one | 1 |
| 4 | `lift-tests` | `timeout 540 swift test --package-path <VC> --filter 'HexSymmetryTests\|CurriculumBandAssemblyTests\|CurriculumLiftTests\|HexLayoutTests\|ProjectedCoverageTests'` | the six pieces, 22 new tests | 60 |
| 5 | `host-core` | `timeout 540 swift test --package-path <ER3> --filter SnowflakeFoundryCoreTests` | 182 tests in 14 suites, pins unchanged | 60 |
| 6 | `host-core-gl` | `timeout 540 swift test --package-path <ER3> --filter GeodeLocksmithCoreTests` | 191 tests in 14 suites, pins unchanged | 60 |
| 7 | `core-tests-unchanged` | `git diff --exit-code --stat <base> -- <ER3>/SnowflakeFoundry/CoreTests <ER3>/GeodeLocksmith/CoreTests <ER3>/SnowflakeFoundry/Core/Resources <ER3>/GeodeLocksmith/Core/Resources` | no test and no curriculum changed | 1 |
| 8 | `api-after` | `python3 scripts/check_public_api.py` | N + 10 declarations, all documented | 2 |
| 8b | `documented-decls-gl` | `python3 scripts/check_public_api.py --packages <ER3>/GeodeLocksmith --baseline .build/r03g2404-gl-api-before.txt` | Geode Locksmith keeps its 198 declarations, line by line, 0 undocumented | 1 |
| 9 | `api-delta` | `git diff --numstat <base> -- docs/api/visualcore-public-api.txt` | 10 added lines, none removed | 1 |
| 10 | `host-visualcore-scenes` | `timeout 540 swift test --package-path <VC> --filter VisualCoreScenesTests` | the rest of the module: 10 tests more than before (953 → 963) | 40 |
| 11 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | steps 1 … 3 of 7 | 30 |
| 12 | `clone-equal-vc` | `git diff --no-index --exit-code --stat <VC>/Sources <clone>/Packages/VisualCore/Sources` | the clone holds this tree | 1 |
| 13 | `clone-equal-vcr` | `git diff --no-index --exit-code --stat Packages/VisualCoreRendering/Sources <clone>/Packages/VisualCoreRendering/Sources` | the same | 1 |
| 14 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | steps 4 … 7 of 7 | 80 |
| 15 | `probe` | `timeout 540 swift test --package-path <ER3> --filter SnowflakeFoundrySceneProbeTests` | phase 1: pieces and rules bound equal lines 1 … 8 of `probe.txt` | 30 |
| 16 | `host-scene` | `env VC_FULL_SWEEP=1 timeout 540 swift test --package-path <ER3> --filter SnowflakeFoundrySceneTests --skip SnowflakeFoundryScenePinSetTests` | 43 tests; prints five digests | 110 |
| 17 | `host-scene-a2` | as 16 | the same five digests | 110 |
| 18 | `host-scene-r2` | `timeout 540 swift test --package-path <ER3> --filter SnowflakeFoundrySceneTests` | 44 tests with the pins, short sweep | 90 |
| 19 | `pin-set` | `timeout 540 swift test --package-path <ER3> --filter SnowflakeFoundryScenePinSetTests` | no "RECORD" left | 12 |
| 20 | `probe-r2` | as 15, with `env VC_FULL_SWEEP=1` | 334 lines equal to `probe.txt` (shell comparison) | 70 |
| 21 | `no-copy` | `git grep --no-index -L -F -e 'sin(' -e 'cos(' -e 'try!' -e 'squareRoot' -e 'func neighbours' -- <ER3>/SnowflakeFoundry/Scene/SnowflakeFoundryScene.swift <ER3>/SnowflakeFoundry/Scene/SnowflakeFoundrySceneCompiler.swift <ER3>/SnowflakeFoundry/Scene/SnowflakeFoundrySceneCache.swift` | all three files are printed: no own trigonometry, lattice or growth | 1 |
| 22 | `build-experience` | `timeout 540 swift build --package-path <ER3> --build-tests` | the manifest and the macOS build | 20 |
| 23 | `documented-decls` | `python3 scripts/check_public_api.py --packages <ER3>/SnowflakeFoundry --baseline .build/r03g2404-sf-api.txt --update` | 270 declarations, 0 undocumented | 1 |
| 24 | `ci-mirror-h` | `timeout 540 swift test --package-path <ER3> --filter 'AuroraGeode\|SnowflakeFoundry'` | at most 432 s | 311 |
| 25 | `ci-mirror-a` | `timeout 540 swift test --package-path <ER3> --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|GeodeLocksmith'` | group a without the game | 350 |
| 26 | `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SnowflakeFoundrySceneTests SnowflakeFoundryExperienceTests --result-name r03g2404-sim-27` | 44 and 4 tests; digests equal the pins | 130 |
| 27 | `stills-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SnowflakeFoundryExperienceTests/SnowflakeFoundryStillTests --result-name r03g2404-stills-27` | five PNGs with the hashes of `sim-27` | 30 |
| 28 | `stills-copy-equal-27` | `python3 scripts/compare_stills.py --a docs/apps/snowflake-foundry/stills/ios27 --b <export>/docs/apps/snowflake-foundry/stills/ios27 --limit 0` | the committed copies | 2 |
| 29 | `type-check-scan` | `timeout 540 swift build --package-path <ER3> --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in this gate's files | 40 |
| 30 | `type-check-scan-vc` | `timeout 540 swift build --package-path <VC> --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | the same for the lift | 20 |
| 31 | `release-build` | `timeout 540 swift build -c release --package-path <ER3> --target SnowflakeFoundryScene` | no test support used in shipped code | 60 |
| 32 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path <ER3> --no-parallel --filter 'SnowflakeFoundryScene(Probe)?Tests.(probeCompileTimeOfTheLargestLevel\|recordsDigestOfTheCurriculum)'` | 2 tests; milliseconds printed; records digest holds in release | 110 |
| 33 | `sf-in-one-group` | `git grep -n -E -e "filter: '.*SnowflakeFoundry" -- .github/workflows/ci.yml` | exactly one line, group h | 1 |
| 34 | `docs` | `python3 scripts/validate_docs.py` | documents | 5 |
| 35 | `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents and ledgers agree | 5 |
| 36 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | run alone, `--timeout 900` | 300 |
| 37 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | run alone, `--timeout 900` | 300 |
| 38 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | run alone, `--timeout 900` | 300 |
| 39 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state, may be deferred and then said so | 3 |
| 40 | `catalog` | `python3 scripts/build_catalog.py --check` | last, after any index build | 5 |

- **Exit 0 is not enough**: a filter that matches nothing also exits 0. The test numbers above are read in the log. A
  test added at implement changes the number here first. Row 3 needs its six printed names, row 21 its three. The two
  new files of L5 and L6 are looked for with `ls` in the same step.
- A rerun takes a new suffix, also in `--result-name`, because `xcodebuild` refuses an existing bundle.
- Rows 29 and 30 count only for files compiled again. Remove the build folders of the modules concerned under the row's
  scratch path first and count the new object files; `touch` alone made such a scan compile nothing in R03-G23-04. Row
  30 runs before the lift commit.
- Row 8b compares with a file that step 1 writes in the shell, by the same command with `--update` before the lift.
- Rows 36 … 38 may be cited from a sibling gate while the trees `scripts` and `Tools` are unchanged since its record
  (R5).
- `<base>` is HEAD before the lift. Commits of other gates that touch a path of row 7 or 9 are named in the tick.
- `scripts/prepush_scan.py` runs visibly before every push and is no row.

## Order of work

1. **Base (lead).** HEAD, ledger, rows 1 … 3, the Geode Locksmith file for row 8b. Then the contracts' declarations are
   compiled with the test-side names in a scratch export, for macOS and iOS 27.2, before anyone drafts.
2. **Lift (lead; agent T writes the tests from contracts/lift.md).** Pieces, forwards, baseline. The window opens
   by R4. Rows 4 … 7, 10 and 30, then the baseline and rows 8, 8b and 9, one commit of its own, then rows 11 … 14. No
   scene code in the working tree before rows 5 and 6 are green. A package manifest of a forwarding game that goes stale
   is written again in the same commit; neither game has one today.
3. **Drafts (agents A, B, C in parallel, T after its lift tests).** From the contract and the model, in scratch copies,
   so they may start after step 1 and run beside step 2. Nobody tests their own code and no agent builds.
4. **Phase 1 (lead).** Test target with the piece probe only. Row 15. A difference stops the work.
5. **Scene (lead).** Rows 16 … 21; pins only from two agreeing runs. Commit.
6. **Experience and CI (lead).** Rows 22, 24, 25, commit, row 33; no push yet.
7. **Simulator (lead).** Export, warm-up, row 31, then scan and push. Rows 26 … 28, then 23. The lead looks at the
   stills.
8. **Measure and document (lead).** Rows 29, 32, 34, 35, then 36 … 38 one at a time or cited (R5), 39.
9. **Close.** Converge until nothing is appended, row 40, seal, record.

No source edit during a row. No other host test while a simulator run is active.

## Hand-over to later gates

1. **R03-G24-05 (look), open**: `VertexCode` has 256 codes, but arms reach 163 in the curriculum and 342 in the rules
   bound, so not every arm can have its own. Tiles, plinths and spires fit. Three ways out, none decided here: a code
   from the two birth ticks (at most 81); a code from the arm's first cell (at most 127; up to three arms share one); or
   one arms part per direction j with the first cell as code (every arm its own, but two more parts and other records
   and figures). Vertex runs follow section 3 of the scene contract.
   For the picture between two ticks, `TickBlend` and `TickPacer` (VisualCoreParameters) are read before anything new.
2. **R03-G24-05**: the seed star has 5 pixels at 256 × 256 and is judged at phone size. Studs are texture, not a sign:
   some cover no pixel at 256. Cup and fence are first drawn there.
3. **R03-G24-06 (interaction)**: `dialPoint`, `dialPitch` and `cellPoint` give the hit centres. Neighbouring dials are
   at least 46.9 points apart on 390 × 844. The camera is framed once per level: inside one level the bounding radius
   moves by at most 0.027 and its centre by at most 0.359. `SphereFraming.orbitLimits` carries the shared reset angles
   (yaw 0.6, pitch 0.35); this game needs its own, yaw 0 and pitch 1.0. A drag along the clock is `TickScrub`
   (VisualCoreScenes), and a row of slot buttons is `PuzzleSlotStrip` (VisualCoreUI); both exist since R03-G19-06.
4. **R03-G24-07 (interface)**: decides when the verdict is drawn; checks the dial distance under its bars.
5. **R03-G25-04**: uses L5 and L6 as they stand.
6. **X-R03-G24**: iOS 26.5, comparison of both runtimes within 2/255, app linking.

## Rulings of the lead (2026-12-27)

- **R1** Omission bound for clock and arms: 60 pixels instead of 100. In sf-001 only 86 pixels show the clock.
- **R2** 30 s is a target for each single host test. The suite's time is recorded, never asserted.
- **R3** The spec is amended: cache keys 5,335 in all, at most 132 and 26 per level; six lifted pieces; R1. Its
  clarifications list every changed statement under "Amended at plan, 2026-12-27". Corrected at checklist (F1): one row
  never evicts, by entries or by bytes (at most 19.0 of 32 MiB); the plan had counted 64 bytes per vertex, the cache
  counts 32.
- **Lift** `nearest` is the sixth piece; `HexLayout.point(_:origin:)` keeps the form R03-G25-04 uses; this gate makes
  its own VisualCore commit; the recorded raster copies are not edited.
- **Arm codes** are not decided here (hand-over 1).

Corrected at tasks, 2026-12-27 (K1 … K10 of the tasks step):

- **R4** (K1) Only one VisualCore change is open among all gates. The window opens with the first edit in the working
  tree and ends when the reference rows (11 … 14) are green. Order: R03-G19-06 (open), R03-G24-04, then R04-F05. The
  windows of R03-G17-06 and R03-G18-06 are closed. R03-G25-04 takes no window; it waits for this gate's. R03-G16-09
  takes its small window wherever no other one is open. Corrected at analyze (A2).
- **R5** Attested script-test records of a sibling gate may be cited while the trees `scripts` and `Tools` are unchanged
  since that record. The last one is R03-G20-04, `script-tests-a`, `-b`, `-c` at `3e606d687`, 1,421 tests. When either
  tree changed, all three rows run here.
- K2 and K3: rows 29 and 30 need removed build folders; row 30 runs before the lift commit.
- K4 and K8: drafts in scratch are free after the contract compile; only the working tree waits for rows 5 and 6.
- K5: the baseline counts from N to N + 10. K6: new row 8b. K7: package manifests are looked for at the lift commit.
- K9 is corrected in contracts/scene.md §7, K10 in spec.md §Exit gates.

## Corrected at analyze, 2026-12-27

An independent review read all documents against `acc019307`. Its own script counted scenes, records, cache keys, bytes,
witness edits, refusals and counterexamples again; they all agree with the model. Pixels were not counted again.

| # | Severity | Where | Fault | Correction |
|---|---|---|---|---|
| A1 | medium | plan §Technical Context, row 1; spec §Exit gates; contracts/lift.md; T-001, T-010 | N was 6,603; three gates have added declarations since | N is 6,674 at `23e16e274`, 6,684 after the lift; `api-before` still decides |
| A2 | medium | R4; tasks §One VisualCore change at a time, T-009, §Dependencies | the order named two closed windows and gave R03-G25-04 a turn that it does not take | R03-G19-06 (open), this gate, R04-F05 |
| A3 | medium | contracts/scene.md §7, T-024 | `varietyIsNotRead` compared a scene with itself: palette and variety are fields of the entry, and `compile` gets only the level | it also builds the level with another id and budget: everything but the fingerprint is equal |
| A4 | medium | contracts/scene.md §7, T-015, T-016, §Traceability | FR-R03G2404-009 asks for the record order inside a part; no test proved it | five tests read shape n of a part as vertex run n and compare its place with record n |
| A5 | low | row 10, T-009 | 921 tests of the scene module | 953 at `23e16e274`, 963 after the lift |
| A6 | low | contracts/scene.md §7, T-025 | nothing proved that the key of a rule is exact | `cacheEqualsCompile` also checks 729 different numbers 0 … 728 |
| A7 | low | §Copy check, §Hand-over; contracts/scene.md §3 | shared pieces that landed after the plan were not named | `mergedOrFirst` is excluded with its reason; `TickPacer`, `TickBlend`, `TickScrub` and `PuzzleSlotStrip` are handed on |
| A8 | low | spec §Edge Cases | "51 of the 100 targets" did not say which cells count | cells that are ice in the last frame; with cells that thaw again it is 52 |
| A9 | medium | §Order of work 7, 8; T-038, T-042 | `release-build` ran after the push of the scene, so a test-support name in shipped code would have reached `main` first | row 31 runs in T-038, before the push |
| A10 | low | spec §Model predictions, data-model.md | 163 arms and 8,928 vertices stood side by side; 163 is a frame at an earlier tick (11,736 vertices on row 0), 8,928 is 124 arms at the last tick | each figure says which ticks it counts |

## Complexity tracking

None. No principle is deviated from.
