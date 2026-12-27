# Implementation Plan: R03-G25-04 — Geode Locksmith: procedural geometry scene compiler

**Branch**: `main` (owner ruling 2026-11-11) | **Date**: 2026-12-27 | **Spec**: [spec.md](spec.md)
**Input**: the specification of this folder (C1 … C9 and Q1 … Q5 of 2026-12-27 are binding) and the archived
`/speckit-plan` prompt of R03-G25-04 with its canonical overrides (Auto-Creator.md §19.4).

## Summary

One setting of a Geode Locksmith level becomes one closed, budgeted scene. A new target `GeodeLocksmithScene` compiles
(level, setting, tier) into eight part kinds with integer records, a records digest and a scene digest. A new target
`GeodeLocksmithExperience` draws it through the shared `PartMeshDrawing` and writes nine stills on iOS 27.2. Which
crystal stands is read from `GeodeLocksmithGeode.readout` (GeodeLocksmithGeode.swift:124); the geometry decides nothing.
**This gate changes no VisualCore file.** It uses the hexagonal
layout and the nearest-mesh raster that R03-G24-04 lifts, and waits for them.

Every figure below is a **prediction of the plan's independent model** (research §Model) until a named test reproduces
it: 800 scenes; row sums 1,568,316 / 1,262,372 / 899,420 / 669,020 vertices; largest scene 10,311 vertices (gl-088
target, row 0); rules bound 17,112 / 14,664 / 10,488 / 9,336 in 12 parts; records digest `81412dcf…`; 1,408 cache keys
on one row; 341 probe lines. The spec was amended with the model's figures (research §What the plan changed).

## Technical Context

- **Language**: Swift 6, strict concurrency, Swift Testing. No GLSL is written.
- **Dependencies**: `GeodeLocksmithCore` (read only), `VisualCoreMath` (`HexCell`, `ExactPolytope`, `HalfSpace`,
  `Vec3`, `StableHash`, `OrbitCamera`), `VisualCoreScenes` (builders, `MeshCache`, `SceneRowPlan`, `SphereFraming`,
  `ProjectedCoverage`; from R03-G24-04 `HexLayout` and the raster), `VisualCoreSimulation` (`ReasonCodedError`),
  `VisualCoreRendering` (iOS only).
- **Storage**: none at run time. Nine PNG and `SHA256SUMS` in `docs/apps/geode-locksmith/stills/ios27/` (new).
- **Platforms**: scene target pure Swift (macOS and iOS); experience target empty on macOS.
- **Goal**: SC-008, compile time of gl-088's target on tier 0, printed by a release run and read against 50 ms, never
  asserted. Not measured yet; the nearest game took 17.0 ms for 12,563 vertices.
- **Limits**: 12 parts, 36 crystals, 36 seats, 256 cached parts; every run under 540 s; host tests of this gate at most
  30 s as a target (R4); no device run before ImplementationLock-100.
- **Public surface**: 62 new declarations expected (Scene 51, counted by the repository's tool on the contract's
  text; Experience 11), none in VisualCore. The game has 198 today.

## Constitution Check

Principles of `.specify/memory/constitution.md` 2.21.0, before research and after design.

| Principle | Result |
|---|---|
| I Proven renderer only | pass: the shared part drawing on GL ES → ANGLE → Metal |
| II App-neutral public API; II-a reference | pass: no VisualCore change; rows `vc-unchanged-*` and `api-baseline` prove it, so no reference regression |
| III GPU lifecycle | pass: `PartMeshDrawing` owns the copies; `@MainActor` drawing; no GL in the scene target |
| IV Host-testable, test-first | pass: pieces and rules bound are probed before the compiler is written |
| V Implementation before devices | pass: device steps listed, disabled |
| VI Evidence over assertion | pass: model figures are marked as predictions; pins start as "RECORD" |
| VII Accessible UI | pass with a hand-over: the turn stud is a dot |
| VIII Public APIs, privacy | pass: no network, tracking or purchase code |
| IX Bounded input | pass: refusals before any build; at most 30 of 64 cuts |
| X Provenance | pass: geometry from the level's numbers only |
| XI One app; XII one purchase, no ads | pass: library targets only; entitlement untouched |
| XIII Code-driven visuals | pass: procedural meshes only |

No deviation.

## Copy check

| Need | Grep (repository, 2026-12-27) | Result |
|---|---|---|
| a scene of this game | `ls Packages/ExperiencesRound03/GeodeLocksmith` | `Core`, `CoreTests` only |
| exact solids | `grep -rn "init(boxMin" Packages/VisualCore/Sources` | `ExactPolytope` (ExactPolytope.swift:180), `PolytopeMeshes.mesh` :49 and `.chamfered` :97: used |
| hexagonal ring | `grep -rn "func sectorRing"` | MeshPlacement+SectorRing.swift:26: used |
| prism, outlines, stud | `grep -rn "func flatPrism\|func polar\|func glyphShape\|func beads"` | all shared: used |
| laying a solid down | `grep -rn "func framed"` | MeshPlacement+Frame.swift:35: used |
| batching, cache, closure | `grep -rn "func firstFitting\|class MeshCache\|func closed"` | all shared: used |
| camera, bounds | `grep -rn "func authoredCamera\|func sphere(enclosing"` | shared; only yaw and pitch are this game's |
| cell → world point | `ls Packages/VisualCore/Sources/VisualCoreScenes \| grep -i hex` | not there: lifted by R03-G24-04, awaited, not copied |
| nearest mesh per pixel | `grep -rln "nearest" Packages/ExperiencesRound03/*/ExperienceTests` and read | four private copies in iOS look tests: lifted by R03-G24-04 (R1), awaited, not copied |
| GPU part table | `grep -rn "class PartMeshDrawing"` | PartMeshDrawing.swift:44: used |

## Files: one writer per file

| Writer | File |
|---|---|
| W1 | `Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneTypes.swift` |
| W2 | `Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneCrystals.swift` |
| W3 | `Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneCompiler.swift` |
| W4 | `Packages/ExperiencesRound03/GeodeLocksmith/Scene/GeodeLocksmithSceneCache.swift` |
| W5 | `Packages/ExperiencesRound03/GeodeLocksmith/SceneTests/GeodeLocksmithSceneFixtures.swift` |
| W6 | `Packages/ExperiencesRound03/GeodeLocksmith/SceneTests/GeodeLocksmithSceneTests.swift` and `GeodeLocksmithScenePinSetTests.swift` |
| W7 | `Packages/ExperiencesRound03/GeodeLocksmith/SceneTests/GeodeLocksmithSceneProbeTests.swift` |
| W8 | `Packages/ExperiencesRound03/GeodeLocksmith/Experience/GeodeLocksmithGeometryDrawing.swift` |
| W9 | `Packages/ExperiencesRound03/GeodeLocksmith/ExperienceTests/GeodeLocksmithStillTests.swift` |
| lead | `Packages/ExperiencesRound03/Package.swift`, `.github/workflows/ci.yml` (only after the measurement), `README.md`, `docs/automatedtesting.md`, `docs/apps/geode-locksmith/stills/ios27/`, `tasks.md`, pins |

No XcodeGen link: `project.yml` and the app learn of the products at R03-G25-10 and X-R03-G25. A search found no other
list that names a scene or experience product of Aurora Geode. No package manifest under `docs/apps` names this game.

### Package.swift

The form is that of R03-G23-04's commits `348b39032` and `9cb6363b0`. Products, after `GeodeLocksmithCore`:

```swift
        // R03-G25-04: Geode Locksmith's scene compiler and its GL drawing.
        .library(name: "GeodeLocksmithScene", targets: ["GeodeLocksmithScene"]),
        .library(name: "GeodeLocksmithExperience", targets: ["GeodeLocksmithExperience"]),
```

Targets, after `GeodeLocksmithCoreTests`; the last two and their product line come with the experience commit:

```swift
        // R03-G25-04: Geode Locksmith's scene compiler (pure: snapshot, records, digests, cache).
        .target(name: "GeodeLocksmithScene",
                dependencies: ["GeodeLocksmithCore",
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore),
                               .product(name: "VisualCoreSimulation", package: visualCore)],
                path: "GeodeLocksmith/Scene"),
        // R03-G25-04: Geode Locksmith's scene tests and probe.
        .testTarget(name: "GeodeLocksmithSceneTests",
                    dependencies: ["GeodeLocksmithScene", "GeodeLocksmithCore",
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreSimulation", package: visualCore)],
                    path: "GeodeLocksmith/SceneTests"),
        // R03-G25-04: draws a scene of Geode Locksmith through the shared GL path (iOS only; empty on macOS).
        .target(name: "GeodeLocksmithExperience",
                dependencies: ["GeodeLocksmithScene", "GeodeLocksmithCore",
                               .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                        condition: .when(platforms: [.iOS])),
                               .product(name: "VisualCoreScenes", package: visualCore),
                               .product(name: "VisualCoreMath", package: visualCore)],
                path: "GeodeLocksmith/Experience"),
        .testTarget(name: "GeodeLocksmithExperienceTests",
                    dependencies: ["GeodeLocksmithExperience", "GeodeLocksmithScene", "GeodeLocksmithCore",
                                   .product(name: "VisualCoreRendering", package: "VisualCoreRendering",
                                            condition: .when(platforms: [.iOS])),
                                   .product(name: "VisualCoreScenes", package: visualCore),
                                   .product(name: "VisualCoreMath", package: visualCore),
                                   .product(name: "VisualCoreTestSupport", package: visualCore)],
                    path: "GeodeLocksmith/ExperienceTests"),
```

## Architecture and call flow

```text
level, setting, tier
  → SceneCompiler.validate            tier, rings, turn, normal, offset, locked       (refuse first)
  → GeodeLocksmithGeode.readout       placed cells, key, physical judgement           (the only truth)
  → SceneCache.rowParts(row)          row = tier, then + 1 while over the budget
       per row once    geode, druse, seats
       MeshCache       shell i, crystals i (row, ring, turn, kept bits), cut (normal, offset)
       per snapshot    verdict, fault
       each part       shared builders → Mesh.merged → SceneMeshBuild.closed
  → SceneRowPlan.firstFitting         FamilyBudget.round3(.crystalSolids, tier:)
  → Snapshot                          parts, ring and cut poses, records, digests, sphere of the geode part
  → GeometryDrawing (iOS)             PartMeshDrawing → MeshRenderer → framebuffer
```

```text
GeodeLocksmithExperience → GeodeLocksmithScene → GeodeLocksmithCore → VisualCoreSimulation, VisualCoreMath
            │                       └──────────→ VisualCoreScenes → VisualCoreMath
            └─ iOS only → VisualCoreRendering → VisualCoreScenes
```

## Decisions

| # | Decision | Rejected | Why (research) |
|---|---|---|---|
| 1 | Exact solids from one integer recipe; bevels are more half-spaces | `chamfered` on the pointed crystal | D3 |
| 2 | Axes from `HexLayout.direction(_:)` | sine and cosine of the turn | D4 |
| 3 | A block turns with its ring, a pointed crystal keeps one frame | turning both | D4 |
| 4 | Packed exact cache key; the cut's key without a row | hashed keys; a key built from the kernel's key (counterexample 3) | D5 |
| 5 | Sphere from the geode part alone | all parts (the camera would move with the board) | spec FR-002 |
| 6 | Star outlines from `polar` starting at 0 | `MeshOutline.star` (gap 0.008 instead of 0.018) | D6 |
| 7 | Visibility by a shared nearest-mesh raster | a fourth private copy | D7, R1 |
| 8 | Group a is measured before any CI move | moving first | Q3 |

## Fail-closed paths and the Swift / GLSL boundary

- Bad input is refused with `r3-g25.scene` before anything is built (contract §4). A builder failure becomes
  `.mesh(part:reason:)`; a scene over the budget steps down and then is refused with `.budget`.
- A GL failure sets `failureReason`, releases every GPU object and shows the black clear. Nothing partial is drawn.
- Swift decides everything. The existing Lambert program receives positions, normals and one colour per part. No rule
  value crosses into GLSL in this gate.

## Context lifecycle and isolation

GPU copies belong to the GL context that made them. A memory warning or a new context releases them; the next frame
rebuilds them from the CPU snapshot. The scene target imports neither GL nor UIKit and holds no global mutable state;
the table of twelve solids is an immutable `static let`. The cache belongs to its caller and is not shared across
threads. The drawing only reads snapshots.

## Numeric stability

The solids are exact (`Int128`); places come from integers through one layout function; no float decides a place, a side
or a key. Frame axes are unit to 1.2e-16 against a tolerance of 1e-9. Records digests hold in every configuration. Mesh
and scene digests are compared in debug builds only, because the optimiser may change last bits.

## Readability (SC-006)

At 256 × 256, tiers 0 and 3, start and target of all levels, all parts drawn. Floors are the spec's; least
values are the model's.

| Shape | Least row 0 | Least row 3 | Floor |
|---|---|---|---|
| standing crystal | 113 | 116 | 90 |
| stub | 58 | 72 | 45 |
| seat | 65 | 65 | 50 |
| verdict | 88 | 88 | 70 |
| fault mark | 35 | 35 | 28 |
| ridge | 136 | 136 | 100 |
| each end triangle | 36 | 36 | 28 |
| turn stud | 9 | 8 | 6 |

Rows 1 and 2 are not measured by the test. In the model row 2 equals row 3, and row 1 has 115 / 64 / 65 / 88 / 35 / 136
/ 36 / 8 in the order of the table, so every floor holds there too.

How the test stays short: the scenes come from the one curriculum sweep of the process; one Dispatch job per level; the
raster gets only the rim (its range of the geode part, contract §7), seats, shells, crystals, cut, verdict and fault.
Floor plate, core plate, crust and druse are left out because they hide nothing: the model's counts are equal with and
without them in all 400 pictures. That leaves about 0.33 million pixel tests per picture, 133 million in all. The time
in Swift is not measured.

## Fixtures

The ten kernel levels are repeated as literals (they are internal to `GeodeLocksmithCoreTests`) and checked by
fingerprint; the 100 stored levels come from the shipped curriculum resource. A level of 36 crystals with 36 targets is
made on the test side. No new file format is introduced.

## Pre-mortem: crystal solids visual complexity

*One month later the gate is sealed, and R03-G25-05 stops because players misread the geode.*

| # | Risk | Early test |
|---|---|---|
| 1 | The stud is a dot, 9 px on tier 0 and 8 px on tier 3: seen, but easily missed | `readabilityFloors` prints every least value in the first run; the look gate gives it contrast |
| 2 | A stub in a wanted hexagon reads as a match | `counterexamples` 1; the still gl-001 start, read by eye |
| 3 | The host suites exceed the 30 s target, as the nearest game's did (72 … 75 s for 38 tests) | time of the first `host-scene`; one shared sweep; equal geode and druse meshes validated once |
| 4 | The lift arrives late or with changed names | row `lift-in-head` first; the names are those of its contract |
| 5 | A star tip or the ridge touches its neighbour after a small change | `gapsAtEveryCut`, 72 cuts |
| 6 | Outline coverage passes although a part is missing: the geode's outline hides it | `everyKindIsSeen`, the second measure of the spec |
| 7 | gl-093 is unreadable on tier 3 | it is the first still drawn; Q5 names the way out |
| 8 | Group a passes 432 s | `ci-mirror-a` as soon as R03-G24-04's `ci.yml` commit is there; the push does not wait for it (T-031, T-032); §CI |

## Order of work

| Wave | Work | Needs the lift in HEAD |
|---|---|---|
| 0 | baseline rows; corrected model installed; contract declarations compiled again with the test-side names | no |
| 1 | `Package.swift`, W1, W2 with `solidsKeepEveryFace`, W5 (fixtures, model), W7 phase 1 (`piecesAndRulesBound`) | no |
| 2 | refusals and records (parts of W3 and their tests), W8 | no; they compile only against finished W1 |
| 3 | adoption check: all six lifted pieces are in HEAD, R03-G24-04's reference rows are green, `host-core` passes | **yes** |
| 4 | W3 placement, W4, W6, W7 phase 2, W9 | **yes** |
| 5 | two agreeing runs, pins, `pin-set`, `probe-r2`, simulator, stills, CI measurement, documents | yes |

If the lift is not in HEAD after wave 2, the gate waits there; no local layout or raster is written. This gate changes
none of its curriculum files: R03-G24-04 forwards them, and `host-core` shows that every stored digest stayed.

**What is awaited (corrected at tasks, 2026-12-27).** The lift commit is T-R03G2404-010, and its window ends with the
green reference rows of T-R03G2404-011. Only then does this gate build on it. That gate's ruling R4 allows one open
VisualCore change among all gates and names this gate next in the order. This gate opens no such window, so it takes no
turn and holds nobody up. Drafts in scratch may be written from the lift contract while waiting.

**Push order (corrected at tasks, 2026-12-27).** The iOS files are empty on macOS. The experience commit therefore stays
local until `sim-build` has compiled an export of it; then the pre-push scan is read, and the push follows.

## Simulator route

`<export>` is the relative path of a `git archive` export of the commit outside the documents folder, with the prebuilt
ANGLE frameworks cloned to the same relative place. Build once (`sim-build`), then `sim-27` with stills not written,
then `stills-27` with the shared still-writing variable exported in the shell. Copy the PNG files back, write
`SHA256SUMS`, compare. Matrix: iOS 27.2 here; iOS 26.5 and the comparison at X-R03-G25. The same suites are prepared
for D1 … D3 and stay disabled until ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`).

## CI

Today group a's filter (`.github/workflows/ci.yml:296`) names this game, and the target names match it, so nothing must
be added. R03-G24-04 moves Snowflake Foundry from a to h first (T-R03G2404-037). Then `ci-mirror-a` is measured on the
final tree.

- Up to 432 s: `ci.yml` stays.
- Above 432 s: one commit. Delete `|GeodeLocksmith` from group a's filter, and add after the last group's filter line:

```yaml
          # R03-G25-04 (<date>): with Geode Locksmith's scene suites the local group a mirror took <seconds> s
          # (`R03-G25-04.ci-mirror-a`, above the 432 s line); the game moves to a new group i; clarify Q3.
          - group: i
            filter: 'GeodeLocksmith'
```

  Then `ci-mirror-i` and `ci-mirror-a-r2`. The files that list the groups are `.github/workflows/ci.yml` and
  `docs/automatedtesting.md` (lines 16 … 18 and 76 … 77). Line numbers, filter and next free letter are read again at
  the edit. R03-G24-04 may need a ninth group as well: whoever needs one first takes the letter i, and the other takes
  the next letter and renames F1.

## Run-checks

Each row runs as `python3 scripts/migration_ledger.py run-check --gate R03-G25-04 --name <name> -- <argv>`. `<base>` is
the commit before the first code change; `<lift commit>` is T-R03G2404-010's, or a later commit of that gate that
touches this game's core. `P` stands for `Packages/ExperiencesRound03`, written out in the argv.

| # | Name | Argv | What it proves |
|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/GeodeLocksmith` | the starting tree |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2504-gl-api-before.txt --update` | 198 declarations, 0 undocumented |
| 3 | `lift-in-head` | `git grep -n -F -e "enum HexLayout" -e "func nearest(_ meshes" -e "func standsInPlace(" -e "func facetIndex(" -e "func images(of cells" -e "func locked(" -e "stamped:" HEAD -- Packages/VisualCore/Sources` | all six lifted pieces are there: read that each of the seven patterns is printed (exit 0 holds for one; `func nearest(` and `func images(of` alone match older functions) |
| 4 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` | R03-G25-01 … 03 unchanged after the lift |
| 5 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSceneProbeTests` | phase 1: lines 1 … 8 |
| 5b | `pieces` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSceneTests.GeodeLocksmithSceneTests` | the three tests that need no placed part, before anything placed exists |
| 6 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSceneTests --skip GeodeLocksmithScenePinSetTests` | the scene; prints five digests |
| 7 | `host-scene-a2` | as `host-scene` | the same five digests |
| 8 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSceneTests` | with the pins written in |
| 9 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithScenePinSetTests` | no "RECORD" is left |
| 10 | `probe-r2` | as `probe` | the whole `PROBE` output equals the model's 341 lines (quickstart §4); 2 tests |
| 11 | `build-tests` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | the package builds with both new targets |
| 12 | `no-copy` | `git grep --no-index -L -F -e "sin(" -e "cos(" -e "try!" -e "onCutSide" -e "MeshOutline.star" -- <the four scene files>` | all four names are printed: no trigonometry, no own side test |
| 13 | `documented-decls` | as row 2 with `.build/r03g2504-gl-api.txt` | about 260 declarations, 0 undocumented |
| 14 | `vc-unchanged-scene` | `git diff --exit-code --stat <scene commit>^ <scene commit> -- Packages/VisualCore Packages/VisualCoreRendering docs/api` | no shared change, so no regression is due |
| 15 | `vc-unchanged-experience` | the same for the experience commit | the same |
| 16 | `api-baseline` | `python3 scripts/check_public_api.py` | the committed baseline holds |
| 17 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in this game's files (read the log) |
| 18 | `sim-build` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` | the iOS build, once |
| 19 | `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing GeodeLocksmithSceneTests GeodeLocksmithExperienceTests --result-name r03g2504-sim-27` | pins equal on iOS 27.2; drawing, release, failure |
| 20 | `stills-27` | as `sim-27` with `--only-testing GeodeLocksmithExperienceTests/GeodeLocksmithStillTests --result-name r03g2504-stills-27` | nine PNG files, the hashes of `sim-27` |
| 21 | `stills-copy-equal-27` | `python3 scripts/compare_stills.py --a docs/apps/geode-locksmith/stills/ios27 --b <export>/docs/apps/geode-locksmith/stills/ios27 --limit 0` | the committed files are the drawn ones |
| 22 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --no-parallel --filter 'GeodeLocksmithSceneTests.(probeCompileTimeOfTheLargestLevel\|recordsDigestOfTheCurriculum)'` (plain `|`) | SC-008; the records digest in release |
| 22b | `release-build` | `timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target GeodeLocksmithScene` | the scene target needs no test support in Release |
| 23 | `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter <group a's filter, re-read>` | at most 432 s, or the move |
| 24 | `docs` | `python3 scripts/validate_docs.py` | documents; again as `docs-r2` after the reconciliation (T-039) |
| 25 | `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents |
| 26 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | run alone |
| 27 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | run alone |
| 28 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | run alone |
| 29 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | the state, stated honestly (may be deferred) |
| 29b | `gl-core-unchanged` | `git diff --exit-code --stat <lift commit> -- Packages/ExperiencesRound03/GeodeLocksmith/Core Packages/ExperiencesRound03/GeodeLocksmith/CoreTests` | this gate changed no kernel, solver, curriculum or test of them |
| 30 | `catalog` | `python3 scripts/build_catalog.py --check` | last |
| F1 | `ci-mirror-i` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmith` | only after a move |
| F2 | `ci-mirror-a-r2` | row 23 with the new filter | only after a move |

**Exit 0 is not enough for a filtered row**: a filter that matches nothing also exits 0. The log must show `pieces` 3
tests at T-009, `probe` 1 test in phase 1 and `probe-r2` 2; `host-scene` and `host-scene-a2` 26 (24 scene tests and the
2 probe tests, since the filter also matches the target's name); `host-scene-r2` 27; `pin-set` 1; `host-core` 191 in 14
suites; `compile-time` 2; `sim-27` 27 and 4; `stills-27` 4. A test added at implement changes these numbers here first.

**Rows 14 and 15 see one commit each.** Every later code commit of this gate, for example from converge, takes the same
row again as `vc-unchanged-<n>`.

**Row 17 must compile this gate's files.** The build folder is incremental, and a file that is not compiled reports no
slow expression. `touch` is not enough: in R03-G23-04 such a scan compiled nothing. Before the row, remove the build
folders of the modules `GeodeLocksmith…` under `.build-typecheck`; the row counts only when every Swift file of them has
a new object file (corrected at tasks, 2026-12-27). The iOS drawing is not compiled on macOS and stays outside this row.

**Row 29b** fails when another gate changed the core after the lift. That commit then becomes the base of a rerun, and
the tick names it.

The reference regression (seven steps in two chunks) is not due: no VisualCore file changes. The lift's own
regression and API baseline belong to R03-G24-04.

## Risks handed to later gates

- **R03-G25-05 (look)**:
  - A hexagonal ring cannot turn in its plane. Its corners reach i + 1.455, the next ring's flat sides start at
    (i + 1.545) · 0.874, so 1.350 for i = 0 and 2.224 for i = 1. The outer ring would cut the rim as well (corner
    2.455 against 2.228 for R = 2). Lift a turning ring by more than a full crystal (0.62) or crossfade. With Reduce
    Motion show the final setting only.
  - Everything between two settings takes its key, records and verdict from one of the two (C8).
  - The merge table (contract §2.5) gives every piece's vertex range; no change of this target is needed to code them.
  - The stud needs light, size or contrast of its own. The ridge is about one pixel wide at 256 px.
  - Seen in the still of gl-093 on 2026-12-27: a **standing block** turned against the light looks as flat as its stub;
    only its height and the gold hexagon tell it. No floor is missed (181 against 113 pixels), so band 5 stays. The look
    must give the top of a standing crystal a light of its own.
- **R03-G25-06 (touch)**: on 390 × 844 points neighbouring cells are 42.4 pt apart for R = 2 and **32.1 pt for R = 3**;
  the crust is about 345 pt wide for both. A ring is narrower than 44 pt. Choose the nearest free
  ring or the cut within the shared touch radius of at least 22 pt, or add controls beside the picture. The places are
  `cellCentre(_:)` and `cutEnds(rings:normal:offset:)`; ring and cut poses are in the snapshot.
- **R03-G25-07 (interface)**: decides when `verdict` and `fault` are drawn (Q4).
- **X-R03-G25**: iOS 26.5, stills of both runtimes, app linking.

## Rulings of the lead (2026-12-27)

- **R1** The nearest-mesh raster is the sixth piece of R03-G24-04's lift. This gate adopts it. No private copy and no
  fallback here.
- **R2** Balls have 3 segments on rows 2 and 3 as well, so every stud shows at least 8 px and the floor of 6 holds on
  all tiers. The rows stay far inside their budgets (research §The rows against the tier budgets).
- **R3** The spec is amended in place with all corrected statements; no superseded figure stays in any document.
- **R4** 30 s for the new host tests is a target. The measured time is recorded and never asserted.

Corrected at tasks, 2026-12-27 (K1 … K8 of the tasks step, accepted):

- K1: 32 bytes per vertex; new SHA-256 of `probe.txt` (contract §8). K8: the model's print of the largest part.
- K2: removed build folders before row 17. K3: new row 29b. K7: new row 22b.
- K4 and K5: settings and values for `denseGeode` and the empty key (contract §7).
- K6: push order (§Order of work).

## Corrected at analyze, 2026-12-27

An independent review read all documents, ran the model again (every figure agrees) and compiled the solids and pieces
from the committed shared sources in a scratch package: counts, faces, heights and closure are as contract §2 says.

| # | Severity | Where | Fault | Correction |
|---|---|---|---|---|
| A1 | medium | contract §2.2, §5; T-005, T-018 | two builders should name a ring index that they do not get, and cannot be passed to `SceneMeshBuild.closed` | they throw the shape's name; `rowParts` puts in kind and index and closes the finished mesh |
| A2 | medium | T-035, T-036, §Dependencies | declarations, scan and release runs waited for another gate's `ci.yml` commit | T-035 depends on T-034; T-036 on T-031 and T-035 |
| A3 | medium | contract §7, spec §GL-still, T-026 | `everyKindIsSeen` passed with 0 of 0 pixels | the count must be above 0 |
| A4 | medium | row 5b, T-005, T-007, T-009, T-041 | three tests that prove two tasks had no recorded run | new row 5b `pieces`; 33 rows |
| A5 | low | §Pre-mortem 8 | said that the CI measurement comes before the push | the push does not wait for it |
| A6 | low | T-033, quickstart §6 | the simulator log holds more `PROBE` lines than the 341, so a plain `diff` is never empty | the command leaves the other prefixes out |
| A7 | low | contract §7, spec §Model predictions, T-011 | the gap from an end triangle to the core marks had no value | 1.786, bound 1.785; corrected while testing: that is the disc, the `missing` triangle comes to 1.766, bound 1.765 |
| A8 | low | T-009, T-029 | two commits without scan and push | scan; push |
| A9 | low | contract §1, T-025, T-026 | "rebuilds only parts whose mesh changed" had no test | internal `partBuilds`, read in `releaseAndRebuild` |
| A10 | low | row 24, T-039 | `docs-r2` was not in the plan | named there |
| A11 | medium | contract §7, T-011 | full and stub blocks, and disc and excess star, have equal counts; seats and fault mark had no place test. A swap would have been pinned | heights, block frames, places and verdict radii are read from the meshes |
