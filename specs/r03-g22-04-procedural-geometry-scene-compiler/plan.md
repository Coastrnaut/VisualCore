# Implementation Plan: R03-G22-04 — Moire Observatory: procedural geometry scene compiler

**Branch**: `main` (owner ruling 2026-11-11) | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)
**Input**: the clarified specification (clarify Q1 … Q5 binding) and the archived `/speckit-plan` prompt of R03-G22-04
with its canonical overrides (Auto-Creator.md §19.4). Ids: FR-R03G2204-###, SC-R03G2204-###, T-R03G2204-###.

## Summary

A new target `MoireObservatoryScene` turns a level, a dial setting and a tier into one closed, budgeted, deterministic
scene of up to 15 parts with integer records. A new target `MoireObservatoryExperience` draws it through the shared
`PartMeshDrawing` and writes five stills on iOS 27.2. Every lit point, star and verdict comes from one readout of the
committed rules (`MoireObservatorySky`); the geometry decides none. Before the scene is written, the star outline that
Photon Orchard and Color Vaults each build by a loop is lifted into `VisualCoreScenes` as
`MeshOutline.star(points:outer:inner:)`; both forward bit for bit (clarify Q4).

The plan's independent Python model (`.autonomy/private/lead-scripts/g2204` once installed) first reproduces the
catalog digest, ten level fingerprints, two readout hashes and nine judgement digests, then predicts. It reports 80
PASS, 0 FAIL and 15 DIFF. A DIFF is a figure of the spec that this plan replaces: twelve are estimated sizes and
distances, two are cache-key counts and one is a missed level (rulings R3 … R5; research §2).

Predicted: 800 curriculum scenes with row sums 1,879,780 / 1,665,900 / 1,198,248 / 1,084,240 vertices, no step-down; 9
… 15 parts; largest mo-082's target with 17,943 / 16,315 / 11,215 / 10,323; rules bound 38,257 / 33,197 / 21,545 /
18,653 within 262,144 / 157,286 / 91,750 / 52,428; records digest `0fd8ae84…` (the spec's); counts digest
`8e485f81…`; 2,206 cache keys; 354 probe lines.

## Technical Context

**Language/Version**: Swift 6 with strict concurrency, Swift Testing; the Xcode toolchain on this Mac.
**Primary Dependencies**: `MoireObservatoryCore` (R03-G22-01 … 03, read only); `VisualCoreScenes`, `VisualCoreMath`,
`VisualCoreSimulation`; `VisualCoreRendering` on iOS only.
**Storage**: none at run time. Five PNG stills and `SHA256SUMS` in `docs/apps/moire-observatory/stills/ios27`.
**Testing**: host `swift test` with one filter per row; one iOS 27.2 simulator pass through an export of the commit;
script tests in three parts.
**Target Platform**: iOS 26.5 and 27.x inside the one app; the scene target is pure Swift and is tested on macOS.
**Project Type**: a shared-package lift plus two library targets in `Packages/ExperiencesRound03`.
**Performance Goals**: one tier-0 compile of mo-082's target, printed by a release run and read against 50 ms, never
asserted; measured 21.609 ms in release (`compile-time`).
**Constraints**: every part closed and not degenerate; at most 15 draw calls of 48; bit-equal meshes in debug builds on
host and simulator; no clock, random number or global state; no new GLSL; no device run before ImplementationLock-100.
**Scale/Scope**: 100 levels, 200 scenes per row, 491 witness settings, 12 fixtures; 68 new counted public declarations
(scene 57, experience 11) and one in `VisualCoreScenes`.

## Constitution Check

*Before research, then again after design.*

| Principle | Before | After design |
|---|---|---|
| I Proven renderer only | pass: shared `MeshRenderer` on GL ES → ANGLE → Metal | pass: only `PartMeshDrawing` is used |
| II App-neutral public API | pass | pass: `MeshOutline.star` has no game term; game types stay in `ExperiencesRound03`; the owner of each component is named in §Module ownership |
| II-a Preserve the reference | pass | pass: the seven-step regression in two chunks (rows 14, 15) because `VisualCoreScenes` changes; `External/projectm-ios` and `Vendor/angle` untouched |
| III GPU lifecycle and threads | pass | pass: GPU copies belong to the drawing's context; the scene target makes no GL call |
| IV Host-testable, test-first | pass | pass: pure compiler; tests and probe are drafted beside it from the contract, not from its code |
| V Implementation before devices | pass | pass: no device step |
| VI Evidence over assertion | pass | pass: the model is a prediction; probe and tests measure; simulator frames are never device evidence |
| VII Native, accessible UI | pass | pass: every fact by shape, height, count or place; dial centres at least 44 points apart |
| VIII Public Apple APIs, privacy | pass | pass: no network, tracking or purchase code |
| IX Bounded input | pass | pass: tier and setting refused first; every loop bounded by 144 points and 4 layers |
| X Licensing and provenance | pass | pass: all meshes from the level's numbers and repository code |
| XI One app | pass | pass: library targets only; no app target, bundle id, scheme or store listing |
| XII One purchase, no ads | pass | pass: premium through the shared purchase controller, untouched |
| XIII Code-driven visuals | pass | pass: procedural meshes only |

No deviation, so no complexity table.

## Project Structure

```text
specs/r03-g22-04-procedural-geometry-scene-compiler/
├── spec.md, checklists/requirements.md
├── plan.md, research.md, data-model.md, quickstart.md          (this step)
├── contracts/scene.md, contracts/star-outline.md               (this step)
└── tasks.md                                                    (/speckit-tasks)
```

### Files, one writer each

| File | Writer | Kind |
|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+Star.swift` | agent A | new |
| `Packages/VisualCore/Tests/VisualCoreScenesTests/MeshOutlineStarTests.swift` | agent D | new |
| `docs/api/visualcore-public-api.txt` (+1) | lead | edit |
| `Packages/VisualCore/README.md` (one sentence after `glyphShape`) | lead | edit |
| `Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift` (`leafMesh`) | lead | edit |
| `Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift` (`beaconOutline`) | lead | edit |
| `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneTypes.swift` | agent B | new |
| `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCompiler.swift` | agent B | new |
| `Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCache.swift` | agent B | new |
| `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatorySceneFixtures.swift` | agent C | new |
| `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatorySceneTests.swift` | agent C | new |
| `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatoryScenePinSetTests.swift` | agent C | new |
| `Packages/ExperiencesRound03/MoireObservatory/SceneTests/MoireObservatorySceneProbeTests.swift` | agent D | new |
| `Packages/ExperiencesRound03/MoireObservatory/Experience/MoireObservatoryGeometryDrawing.swift` | agent A | new |
| `Packages/ExperiencesRound03/MoireObservatory/ExperienceTests/MoireObservatoryStillTests.swift` | agent D | new |
| `Packages/ExperiencesRound03/Package.swift` (2 products, 2 targets, 2 test targets) | lead | edit |
| `docs/apps/moire-observatory/stills/ios27/` (5 PNGs, `SHA256SUMS`) | lead | new |
| `.github/workflows/ci.yml` | lead | only by the rule of Q5 |
| `README.md`, `docs/automatedtesting.md` | lead | edit |

Four agents: A and B write sources, C and D tests, so nobody tests their own code (point P1). Agents hand files to the
lead, run no build and do not commit. The lead tests every agent file before a task is ticked.

## Architecture and call flow

```text
MoireObservatoryLevel + MoireSetting + tier
  └─ MoireSceneCache.snapshot(_:tier:)
       ├─ refuse: tier → layers → dial <k> → locked <k>
       ├─ FamilyBudget.round3(.waveMathematics, tier:)
       ├─ MoireObservatorySky.readout(level, setting)      once for all parts and records
       │    → lit[k], stars, strays, physical judgement
       ├─ readoutHash, judge                               the two closing lines; each evaluates the kernel again
       ├─ records, grating lines, dial places              integers and layout values
       ├─ per detail row, from the tier's own row down (SceneRowPlan.firstFitting)
       │    board, frame, marks          ← level store, once per row
       │    grating k, dial k            ← MeshCache, key (row, k, r, o)
       │    field, stars                 ← MeshCache, key (row, whole setting)
       │    tally, verdict               ← built per snapshot
       │    each part: shapes → Mesh.merged → SceneMeshBuild.closed
       └─ MoireSceneSnapshot (parts, records, counts, bounds, digests)
MoireObservatoryGeometryDrawing (iOS) → PartMeshDrawing<MoirePartKey> → MeshRenderer (GL ES → ANGLE → Metal)
```

`compile` and `snapshot` share one path, so a cached snapshot equals a compiled one.

## Package dependency graph

```text
MoireObservatoryExperience ─┬─ MoireObservatoryScene ─┬─ MoireObservatoryCore ─┬─ VisualCoreMath
                            │                         │                        └─ VisualCoreSimulation
                            │                         └─ VisualCoreScenes, VisualCoreMath, VisualCoreSimulation
                            ├─ MoireObservatoryCore, VisualCoreScenes, VisualCoreMath
                            └─ VisualCoreRendering (iOS only)
MoireObservatorySceneTests      → Scene, Core, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation
MoireObservatoryExperienceTests → Experience, Scene, Core, VisualCoreScenes, VisualCoreMath,
                                  VisualCoreRendering (iOS), VisualCoreTestSupport
```

No edge from Core to Scene, from Scene to rendering, or between games. The manifest blocks follow Phase Garden's.

## Module ownership

The constitution (principle II, maximal reuse) asks which VisualCore module owns each component. Read from the source on
2026-12-26:

| Component | Shared code | Owning module |
|---|---|---|
| boards, bars, posts, needle, pips | `LatticeLayout.bed`, `Mesh.extrusion`, `Mesh.framed` | VisualCoreScenes |
| rails, posts, masts, rods | `Mesh.capsule` | VisualCoreScenes |
| rings, four-cornered frames, hoops | `Mesh.band`, `Mesh.aligned` | VisualCoreScenes |
| dials, lock marks | `Mesh.sectorRing`, `Mesh.dialMark` | VisualCoreScenes |
| balls, cube cap | `Mesh.beads`, `BeadShape`, `Mesh.sphere`, `Mesh.bevelledBox` | VisualCoreScenes |
| glyphs, star cap | `MeshOutline.glyphShape`, `MeshOutline.star` (new, lifted here) | VisualCoreScenes |
| closure, budget, cache | `Mesh.merged`, `SceneMeshBuild`, `SceneRowPlan`, `FamilyBudget`, `MeshCache` | VisualCoreScenes |
| bounds, first view, coverage | `MeshBounds.sphere`, `SphereFraming`, `ProjectedCoverage` | VisualCoreScenes; `OrbitCamera` in VisualCoreMath |
| hashes, vectors | `StableHash.sha256Hex`, `Vec3`, `Vec4`, `GridPoint` | VisualCoreMath |
| reason codes | `ReasonCodedError` | VisualCoreSimulation |
| drawing | `PartMeshDrawing`, `MemoryWarningObserver`, `RenderHost` | VisualCoreRendering (iOS) |
| still files, stills folder (tests) | `StillProbe`; `RegressionFixtures.stillsFolder` | VisualCoreRendering (iOS); VisualCoreTestSupport |

The bar rule, the needle, the layout, the records and the cache keys are this game's own rules and live in
`MoireObservatoryScene`; the drawing's colours and part table live in `MoireObservatoryExperience`.

## Decisions (ADR summary)

| # | Decision | Rejected | Source |
|---|---|---|---|
| 1 | Upright instrument, shared camera unchanged | flat bed | D1, Q2 |
| 2 | One bar per lattice line with a lit point, grouped from the readout | a turned stored grating; lines worked out from the offset | D3, counterexample 2 |
| 3 | Masts on `readout.stars` only | stars where drawn lines cross | D4, counterexample 1 |
| 4 | Exact small-integer cache keys | interned record texts | D11, R3 |
| 5 | `MeshOutline.star` lifted, both callers forward in one commit | a third copy | Q4 |
| 6 | Optional parts never reach past board, foot and posts, so the camera stays still on an edit | bounds from all parts, with a camera that jumps | research §3 |
| 7 | Upright rails and rods 0.01 shorter | corners that share positions | R2 |
| 8 | Mesh digests pinned and compared in debug builds only | one pin for all builds | spec, Lessons |

## Swift and GLSL boundary, fail-closed paths

- No GLSL, uniform or attribute is added. The Swift side hands `Mesh` values and one linear colour per part to
  `PartMeshDrawing`.
- `compile` and `snapshot` are `throws(MoireObservatorySceneError)`. Contract §5 has the order of refusals. Nothing is
  built before the input is checked, and no partial snapshot leaves the function.
- No `try!`, `fatalError` or forced unwrap in the scene target.
- The drawing keeps the reason of a failed program or buffer in `failureReason` and draws nothing partial.

## Context lifecycle and renderer isolation

- The scene target holds no GL object. Snapshots are `Sendable` values. The cache is a final class for one isolation
  domain, documented and not `Sendable`.
- The drawing runs on the main actor under the shared render host. It makes GPU copies per part key on first use and
  frees them in `teardown` and `releaseGPU`. After a lost context it rebuilds them from the kept snapshot.

## Memory budget

| Item | Bytes |
|---|---|
| CPU meshes, rules bound, row 0 (64 per vertex, 12 per triangle) | 3,082,288 |
| CPU meshes, mo-082's target, row 0 | 1,392,576 |
| GPU copies, rules bound, row 0 (24 per vertex, 12 per triangle) | 1,552,008 |
| Cache limit (shared default) | 33,554,432 |
| Cache content after any one witness on all four rows | at most 7,288,000 |

## Numeric stability

- Integers decide everything that is recorded. Fractions only place shapes.
- All coordinates are below 30 units. The validation welds within 1e-9 · (1 + the largest coordinate). The model finds
  no position shared by two shapes of one part under that weld; the ruled corner offset is 0.01.
- Square roots appear in the bar and needle direction and the bar length; sines and cosines only inside shared
  builders. Release builds may differ in the last bit, hence decision 8.
- Position tests use 1e-9. The dial-distance test asserts at least 44 points and does not compare digits; the probe
  prints three decimals.

## Fixtures

Ten levels of R03-G22-01 as literals, with their fingerprints asserted, plus `r03-g22-empty` and `r03-g22-full`
(contract §8). A scene is written `<level id> <setting line> <tier>`. Records are the texts of spec D7. Named scenes:
the twelve rows of the spec's scene table and the two new levels. Two populations are enumerated in contract §8, so that
Swift builds the same ones: the 5,136 settings of `refusalPopulation`, and the vertex budgets 17,000, 12,000, 11,000 and
10,000 of `stepDownSeam` on mo-082's target (point P7).

## Pre-mortem: the gratings turn into noise (visual complexity of the wave family)

*Imagined failure (2026-12-29):* four gratings, 144 posts and their balls were drawn 0.16 apart. At a 256 px still of
mo-081 a bar was half a pixel wide. The coverage test passed, because the board behind the bars fills the mask: it would
pass at 0.9999 without any grating. The stills showed a grey mesh in which no star stood out. R03-G22-05 then spent its
time on readability instead of light.

- **Known now:** the model gives 14.7, 12.4, 11.2, 10.1 and 6.1 px per unit for the five stills, so a bar is 1.33 …
  0.55 px wide. On a 390-point phone a cell of a 12 × 12 sky with four layers is 8.5 points wide.
- **Guard in this gate:** bars of one layer stay at least 9.9 bar widths apart; star caps are 0.52 wide and stand in
  front of all layers; `everyKindReachesThePixels` requires that each kind changes the frame (spec US5). The lead looks
  at the stills for three things: a star cap can be told from a ball cap (mo-061 only, the one still with strays;
  predicted 15 … 23 against 4 … 7 pixels), the needles can be read, the board's rings show through. The finding is
  written into the tick; a bad still is a finding, not a pass by coverage alone.
- **Not solved here:** thin bars at small sizes, and the raised sector of the offset dial, which stands out by only
  2.6 … 4.7 points in the first view of a phone (spec §Replay, limits of height as a cue). Line width in pixels,
  fading, bloom and the sector's light belong to R03-G22-05, zoom to R03-G22-06 and the values in words to R03-G22-07.
  The scene gives them what they need: bar ends and dial places as values and one part per layer.
- **Early warning:** at mo-081 the frame without gratings differs in fewer than 400 pixels (predicted 469) or the frame
  without stars in fewer than 15 (predicted 18). The coverage is no warning for thin parts.

## Game identity

An upright window of stacked line gratings before a board of posts, with bright masts where all gratings agree. No
other game of the round shows a coincidence of integer line lattices (spec §Rejection as a duplicate).

## CI group

Group g runs `'PhaseGarden|MoireObservatory'` (ci.yml:344), 149.2 s in `R03-G22-03.ci-mirror-g`, before the scene
suites. Expected with them: 270 … 340 s. Row 27 mirrors the committed filter after the experience commit, on the tree
that is pushed (point P2): above 432 s is a recorded warning; above 459 s Moire Observatory moves to a new group h in a
commit of its own, and both groups are mirrored again. A run that stops at 540 s counts as above 459 s. R03-G21-05 adds
suites to the same group.

## Simulator route

`<export>` is the relative path to a `git archive` export of the commit outside the documents folder, `<clone>` that of
an APFS clone of the working tree there, with the submodule's build output. Neither path is written into a document.
`<scratch>` is the lead's folder for shell steps; no attested argv needs it.

Reference chunk 2, right after the commit "forward": while no other gate uses the clone, replace its two folders
`Packages/VisualCore/Sources` and `Packages/VisualCoreRendering/Sources` by APFS copies of the working tree's; then rows
14a, 14b and 15. The shared clone is older than the lift, so without this step row 15 passes on sources that lack it.
Chunk 1 (row 14) runs in the repository, since it has no simulator step (point P10). The clone's
`Packages/VisualCore/Package.swift` lags by one test-target dependency that row 15 does not build; if row 15 fails to
build, that manifest is refreshed first. A
later change of a shared source, also one from converge, repeats rows 14, 14a, 14b and 15.

This game's scene and stills:

1. Commit sources and tests. Replace the export with the archive of that commit.
2. Copy `External/projectm-ios/Build/ANGLEFrameworks` into the same place of the export with APFS clones.
3. Warm up with the export's `xcodebuild_package.py --action build-for-testing` (shell step). This is the first iOS
   compile of the drawing and the still tests, which are empty on macOS. The scene, experience and CI-move commits are
   pushed only after it exits 0, and no other gate pushes from the shared checkout between those commits and this step
   (point P2).
4. Row 28a, then row 29 with no stills folder exported.
5. Row 30 with `TEST_RUNNER_VC_WRITE_STILLS` exported as the export's stills folder.
6. Copy the PNGs, write `SHA256SUMS`, row 31.

One pass on iOS 27.2. **No iOS 26.5 run of this game**: scene tests, stills and the comparison of the runtimes belong to
X-R03-G22. The two iOS 26 steps inside row 15 belong to the shared reference regression, not to this game. Device
automation stays disabled until ImplementationLock-100.

## Run-checks

Each row is `python3 scripts/migration_ledger.py run-check --gate R03-G22-04 --name <name> -- <argv>` from the
repository root. Argvs without their own `timeout 540` take `--timeout 540` before the `--`; rows 36 … 38 take
`--timeout 900`. Seconds are estimates from the records of R03-G21-04 and R03-G22-03.

**Base:** `c74441056` (clarify). When another gate's recorded commit touches a row's path, that commit replaces the base
and the tick names it. For rows 1 and 50 only a commit of R03-G22-03 may do so, because that gate is still open and owns
these paths (point P3). If the resource, a fingerprint or a readout hash changed, the model runs again before anything
else; if the number of Core tests changed, rows 26 and 27 follow.

| # | Name | Argv | Expected | s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat c74441056 -- Packages/ExperiencesRound03/MoireObservatory` | exit 0 | 1 |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2204-mo-api-before.txt --update` | 221, 0 undocumented | 1 |
| 3 | `host-shared` | `timeout 540 swift test --package-path Packages/VisualCore --filter 'MeshOutlineStarTests\|MeshOutlinePolarTests\|MeshOutlineGlyphShapeTests\|MeshOutlineHueGlyphTests'` | 18 tests in 4 suites, 3 of them the star's | 20 |
| 4 | `host-visualcore-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | 920 tests (917 in the source at tasks, 3 new) | 60 |
| 5 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | exit 0 | 1 |
| 6 | `api` | `python3 scripts/check_public_api.py` | after the baseline was written: PASS, 0 undocumented; 6,592 if no other lift lands | 1 |
| 6a | `api-delta` | `git diff --numstat c74441056 -- docs/api/visualcore-public-api.txt` | printed `1` added, `0` removed | 1 |
| 7 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in new files | 20 |
| 8 | `po-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests` | 70 tests in 6 suites, 5 pins | 60 … 200 |
| 9 | `cv-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests` | 125 tests in 10 suites (108 in 8 before R03-G16-07), 5 pins | 75 … 260 |
| 10 | `po-pins` | `python3 scripts/compare_line_range.py c74441056 Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 242 248` | equal | 1 |
| 11 | `cv-pins` | `python3 scripts/compare_line_range.py c74441056 Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 201 207` | equal | 1 |
| 12 | `star-forwards` | `git grep --no-index -c -F 'try MeshOutline.star(' -- Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift` | both files, 1 each | 1 |
| 13 | `star-no-copy` | `git grep --no-index -L -F 'radii.append(' -- Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift` | both names printed | 1 |
| 14 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 of 3 steps | 37 |
| 14a | `clone-equal-vc` | `git diff --no-index --exit-code --stat Packages/VisualCore/Sources <clone>/Packages/VisualCore/Sources` | exit 0: chunk 2 tests the forwarded sources | 1 |
| 14b | `clone-equal-vcr` | `git diff --no-index --exit-code --stat Packages/VisualCoreRendering/Sources <clone>/Packages/VisualCoreRendering/Sources` | exit 0 | 1 |
| 15 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | 4 of 4 steps | 60 |
| 16 | `documented-decls-po` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g2204-po-api.txt --update` | as before the forward: 424 at `85e631d24` | 1 |
| 17 | `documented-decls-cv` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g2204-cv-api.txt --update` | as before the forward: 536 since R03-G16-07 | 1 |
| 18 | `build-scene` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | exit 0 | 15 |
| 19 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneProbeTests` | phase 1, before the compiler is installed: 1 test; 8 lines equal to the first 8 of `probe.txt` | 25 |
| 20 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneTests --skip MoireObservatoryScenePinSetTests` | 40 tests (38 scene, 2 probe); 5 digests printed | 100 … 180 |
| 21 | `host-scene-a2` | as row 20 | 40 tests; the same 5 digests | 100 … 180 |
| 22 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneTests` | 41 tests; pins hold | 100 … 180 |
| 23 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryScenePinSetTests` | 1 test; no "RECORD" | 12 |
| 24 | `probe-r2` | as row 19 | phase 2: 2 tests; 354 lines equal to `probe.txt`, sorted | 60 … 130 |
| 25 | `no-copy` | `git grep --no-index -L -F -e 'sin(' -e 'cos(' -e 'Double.pi' -e 'polar(' -e ' % ' -e 'isMultiple(' -e 'quotientAndRemainder(' -e 'wrapped(' -e 'try!' -e 'fatalError' -- Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneTypes.swift Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCompiler.swift Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCache.swift` | all 3 names printed: no own circle math and no second lattice rule | 1 |
| 25a | `star-third-caller` | `git grep --no-index -c -F 'try MeshOutline.star(' -- Packages/ExperiencesRound03/MoireObservatory/Scene/MoireObservatorySceneCompiler.swift` | the file with 1: the third caller of SC-R03G2204-009 (point P11) | 1 |
| 26 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` | 175 tests in 14 suites, as R03-G22-03 | 46 |
| 27 | `ci-mirror-g` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden\|MoireObservatory'` (filter read again from ci.yml) | four bundles: 38, 165, 175 and 41 tests; at most 432 s; above 459 s the move | 270 … 340 |
| 28 | `build-experience` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | exit 0 (empty on macOS; first real compile is the warm-up) | 10 |
| 28a | `export-equal` | `git diff --no-index --exit-code --stat Packages/ExperiencesRound03/MoireObservatory <export>/Packages/ExperiencesRound03/MoireObservatory` | exit 0: the simulator tests this commit's sources | 1 |
| 29 | `sim-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatorySceneTests MoireObservatoryExperienceTests --result-name r03g2204-sim-27-x` | 41 and 4 tests; 5 digests equal the host's; coverage printed | 160 … 250 |
| 30 | `stills-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryExperienceTests/MoireObservatoryStillTests --result-name r03g2204-stills-27-x` | 4 tests; 5 PNGs; hashes equal row 29's | 25 |
| 31 | `stills-copy-equal-27` | `python3 scripts/compare_stills.py --a docs/apps/moire-observatory/stills/ios27 --b <export>/docs/apps/moire-observatory/stills/ios27 --limit 0` | 0/255 over 5 stills | 2 |
| 32 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2204-mo-api.txt --update` | 289 predicted (221 + 57 + 11), 0 undocumented | 1 |
| 33 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in new files | 60 … 300 |
| 34 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --no-parallel --filter 'MoireObservatorySceneTests.(probeCompileTimeOfTheLargestLevel\|recordsDigestOfTheCurriculum)'` | 2 tests; the records digest `0fd8ae84…` also holds in release (point P5); value printed, read against 50 ms | 60 … 300 |
| 35 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 5 |
| 36 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | all pass | to 900 |
| 37 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | all pass | to 900 |
| 38 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | all pass | to 900 |
| 39 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state recorded; may be deferred (owner, 2026-12-26) | 3 |
| 40 | `mo-in-group` | `git grep --no-index -n -E -e "filter: '.*MoireObservatory" -- .github/workflows/ci.yml` | exactly one filter line | 1 |
| 41 | `manifest-none-bessel-fountain` | `git grep --no-index -L -F -e MoireObservatory -e PhotonOrchard -e ColorVaults -e VisualCoreScenes -e MeshOutline -- docs/apps/bessel-fountain/package-manifest.json` | name printed: no changed path is packaged | 1 |
| 42 | `manifest-none-color-alchemy-spires` | as row 41 with `docs/apps/color-alchemy-spires/package-manifest.json` | name printed | 1 |
| 43 | `manifest-none-gradient-locksmith` | as row 41 with `docs/apps/gradient-locksmith/package-manifest.json` | name printed | 1 |
| 44 | `manifest-none-harmonic-archipelago` | as row 41 with `docs/apps/harmonic-archipelago/package-manifest.json` | name printed | 1 |
| 45 | `manifest-none-harmonic-helix` | as row 41 with `docs/apps/harmonic-helix/package-manifest.json` | name printed | 1 |
| 46 | `manifest-none-phase-prism` | as row 41 with `docs/apps/phase-prism/package-manifest.json` | name printed | 1 |
| 47 | `manifest-none-polar-waveglass` | as row 41 with `docs/apps/polar-waveglass/package-manifest.json` | name printed | 1 |
| 48 | `manifest-none-prism-symphony` | as row 41 with `docs/apps/prism-symphony/package-manifest.json` | name printed | 1 |
| 49 | `manifest-none-ripple-clockwork` | as row 41 with `docs/apps/ripple-clockwork/package-manifest.json` | name printed | 1 |
| 50 | `core-unchanged` | `git diff --exit-code --stat c74441056 -- Packages/ExperiencesRound03/MoireObservatory/Core Packages/ExperiencesRound03/MoireObservatory/CoreTests` | exit 0, before the seal | 1 |
| 51 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 5 |
| 52 | `catalog` | `python3 scripts/build_catalog.py --check` (last, after any `planning_index.py build`) | exit 0 | 5 |
| F1 | `ci-mirror-h` (only if row 27 is above 459 s) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'MoireObservatory'` | at most 432 s | — |
| F2 | `ci-mirror-g-r2` (with F1) | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PhaseGarden'` | at most 432 s | — |

- The filter `MoireObservatorySceneTests` names the test target, so rows 20 … 22 also run the probe suite.
- Rows 12, 13, 25 and 41 … 49 exit 0 already when one file matches; the printed names or counts are read. Row 25a looks
  at one file, so it fails without the call; its number is read too.
- A test filter that matches nothing exits 0. Rows 3, 4, 8, 9, 19 … 24, 26, 27, 29, 30 and 34 count only when the log
  names the suites and their numbers of tests (contract §8: 38 scene, 1 pin-set, 2 probe and 4 still tests). The numbers
  of rows 4, 8, 9, 26 and 27 belong partly to other gates' files and are read again before the run (point P9). Their
  sources: `R03-G17-05.host-look-all-r2`, `R03-G16-06.host-scene-all`, `R03-G22-03.ci-mirror-g`; row 4 is a count of the
  `@Test` lines.
- Rows 2, 16, 17 and 32 write their file and exit 0 whatever the number is; the printed count is read. Row 6a exits 0
  for any delta; its two numbers are read. Rows 7 and 33 exit 0 with warnings; their logs are read.
- **Rows 7 and 33 compile this gate's files again.** The compiler reports a slow expression only for a file it compiles,
  and both scratch folders are incremental and shared with other gates. Right before the row the lead runs `touch` on
  every Swift file of this gate that the row builds. The row counts only when each of these files has an object file in
  the scratch folder that is newer than the `touch` (a shell step). The log cannot show this alone: this toolchain's
  build log names targets now and then and source files only in a diagnostic. The tick quotes the object files and, when
  the log has one, the line with the module's name. (Ruling of 2026-12-26: the shared folder stays, a folder of its own
  would need a cold build of unknown length.)
- Row 27 proves that the group passes. The seconds come from its record, not from its exit code. Row 39 only lists runs.
- The table writes `\|` for a plain `|` in rows 3, 27 and 34. The argv holds `|`, or the filter matches nothing.
- An edit after a row gives a new row with `-r2`, `-r3` and so on. A failed record stays. A rerun of row 29 or 30 gives
  its `--result-name` the same suffix (`r03g2204-sim-27-x-r2`): the name fixes the path of the result bundle, and
  `xcodebuild` refuses a path that exists.

## Order of work and waves

| Wave | Who | Work | Rows |
|---|---|---|---|
| 0 | lead | read HEAD, ledger and ci.yml again; install the model and rerun it; apply the rulings to the spec | 1, 2 |
| 1 | lead | contract compile: scene and experience declarations with trivial bodies, fixture names, probe helpers, in a scratch copy; freeze the names | shell step |
| 1 | agents A and D | the star outline (A) and its tests (D) | 3, 4, 5, 6, 6a, 7; commit "lift" |
| 2 | lead | both callers forward; at once the reference regression; pre-push scan; first push | 8 … 17 with 14a and 14b; commit "forward" before row 14 |
| 2 | agents A, B, C, D at once | drawing (A); types, compiler, cache (B); fixtures and tests (C); probe, then stills (D); handed over in a folder outside the package | none (agents build nothing) |
| 3 | lead | manifest step 1, the scene test target alone, with the probe only; phase-1 probe | 19 |
| 4 | lead | manifest step 2, the scene; build; RECORD runs; pins; phase-2 probe; no push | 18, 20 … 26 with 25a; commit "scene" |
| 5 | lead | manifest step 3, the experience; mirror on the committed tree; no push | 28; commit "experience"; 27, F1, F2; commit of the CI move if due |
| 6 | lead | export; warm-up (first iOS compile); scan and push; simulator; stills | 28a, 29 … 31; commit "stills" |
| 7 | lead | declarations, type-check scan, release run | 32 … 34 |
| 8 | lead | documents, script tests alone, remaining checks | 35 … 51 |
| 9 | lead | converge until nothing is appended; index build; row 52; seal; record after R03-G22-03 | 52 |

`Package.swift` grows in three steps, because a declared target needs its folder and because the phase-1 probe proves
something only before the compiler exists (point P4). Row numbers are names, not the order. While a run-check compiles,
no source file in the tree is edited. No host test runs beside the reference regression or a simulator run.

**Critical path**: contract compile → compiler → RECORD runs → first iOS compile → simulator pass. The lift can be
finished first.

## Rulings of the lead (2026-12-26)

All recommendations R1 … R7 are accepted under the owner's standing delegation; the corrected figures of R3, R4 and R5
stand in the spec.

- **R1 Sizes the spec leaves open.** Contract §3 marks each with (P). "0.42 outside the sky's half size" is read from
  the outermost points, (W − 1) ÷ 2, not from the board's edge. *Recommendation: accept.* Bars end 0.042 before the
  rails, all counts stay the spec's, and optional parts never move the camera.
- **R2 Rails and rods.** With equal lengths, two rails that meet at a corner share positions and edges (mo-001, row 0:
  24 edges with more than two triangles in the frame, 12 in the verdict). Such a part is not manifold and would be
  refused (FR-R03G2204-009). *Recommendation: end the upright ones 0.01 earlier at each end.* The end lies inside the
  post and no count changes. Rejected: weakening the requirement.
- **R3 Star cache keys.** The spec counts 324 star sets and 2,197 keys. That is the number of distinct star texts. Its
  own D11 keys by the whole setting, which gives 333 and 2,206. *Recommendation: keep D11 and correct the two
  numbers.* Nine small rebuilds are cheaper than a text table.
- **R4 Counterexample 1.** The spec names four targets with a crossing that is no star. The exact count is five: mo-077
  has five such points, for example (3/2, 9/2). The 16 starts are confirmed. *Recommendation: correct the spec.*
- **R5 Estimated sizes.** Radii, dial distances and the narrowest cell come out slightly different (research §2). All
  dial distances grow; the least is 44.70 points. *Recommendation: replace the figures.*
- **R6 Layout as API.** `position`, `dialPlaces`, `gratings` and `dials` are public, so R03-G22-05 … 07 read values and
  no vertices. *Recommendation: accept; 57 counted lines for the scene.*
- **R7 Order beside other gates.** `Package.swift` and `README.md` carry another gate's edits today. R03-G16-06,
  R03-G17-05, R03-G21-05 and R03-G23-04 may touch the callers, group g or the API baseline. *Recommendation: lift and
  forward in one short window, read every total again, commit only this gate's paths.*
