# Implementation Plan: R03-G06-04 — Gradient Locksmith: procedural geometry scene compiler

**Branch**: `r03-g06-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-05
| **Spec**: [spec.md](spec.md)

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape that Color Alchemy Spires (R03-G05-04)
settled on, and lifts three helpers into VisualCoreScenes (owner ruling 2026-12-03; spec clarification 5; research
D10):

- **Lifted helpers** (VisualCoreScenes, pure):
  - `SceneMeshFailure` and `SceneMeshBuild.meshed`/`closed`: build a mesh, map a `MeshError` to the game's
    `.mesh(part:reason:)` and require a closed validation. Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic
    Archipelago and Color Alchemy Spires hold private copies (`built`, and `meshed` in two); they adopt the shared
    ones with one-line forwards, and their pinned scene digests and refusal texts prove nothing changed.
  - `Mesh.flatPrism(outline:depth:centre:budget:)`: an outline extruded, laid flat and moved (Spires' `prism`; Gradient
    Locksmith's blocks and teeth are the second user). Spires forwards to it.
  - `MeshOutline.annularSector(inner:outer:from:to:steps:)`: the outline of a ring sector (a dial, a gear rim, a ring
    of blocks), first used here.
- **`GradientLocksmithScene`** (pure, host-testable).
  - `GradientLocksmithSceneCompiler.compile(level, offsets, tier)` returns a `LockSceneSnapshot` of wheel parts (core
    outward), belt parts (geared wheels in wheel order), the pins part and the hub part, with per wheel the hue shown
    at each spoke and per pin its seam, spoke, δ and whether it holds.
  - `LockSceneCache` builds the hub, belts and pegs once per detail row and each wheel's ring once per (row, wheel,
    offset); an offsets change rebuilds nothing already cached.
- **`GradientLocksmithExperience`** (iOS only). `GradientLocksmithGeometryDrawing` is a `RenderScene` over the shared
  `PartMeshDrawing`, framed with `SphereFraming`.

Every mesh primitive, the merge, validation, digest, batch planner, renderer, depth pass, still encoder and coverage
mask are the shared ones (research D0).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); no GLSL in this feature (the shared mesh program).
- **Dependencies:**
  - `GradientLocksmithScene`: GradientLocksmithCore (`GradientLocksmithLevel`, `LockWheel`, `WheelKind`, `LockPin`,
    `LockOffsets`, `HueStep`, `GradientLocksmithLock.shown`/`judge`, `GradientLocksmithPuzzle.isBoard`,
    `LockCurriculum.load()` in tests), VisualCoreScenes (`Mesh`, `Mesh.extrusion`/`tube`/`revolution`,
    `Mesh.sphere`, `Mesh.merged`, `validate`, `digest`, `BatchPlanner`, `RenderFamily.chromaticLogic`,
    `SphereFraming`, `MeshBounds.sphere(enclosing:)`, the summaries and the three new helpers) and VisualCoreMath
    (`Vec2`, `Vec3`, `OrbitCamera`, `StableHash`).
  - `GradientLocksmithExperience`: the scene target plus VisualCoreRendering on iOS only (`RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage`, `StillImageEncoder`).
  - Lifted helpers: VisualCoreScenes only (no new dependency).
- **Storage:** none. Snapshots are not persisted; stills are written only under `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithSceneTests`;
  `swift test --package-path Packages/VisualCore --filter SceneMeshBuildTests`; the five adopters' scene tests.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  GradientLocksmithSceneTests GradientLocksmithExperienceTests`; `--package Packages/VisualCore --scheme
  VisualCore-Package --only-testing VisualCoreScenesTests` for the lifted helpers.
- **Target platforms:** iOS 26+, macOS 15 host (the experience target compiles to an empty module on macOS).
- **Performance goals:** one tier-0 compile of the largest curriculum level (gl-082) under 50 ms on the host
  (printed, not asserted); the 800-scene sweep (100 levels × start and target offsets × 4 tiers, SC-001) inside
  the 30 s class limit.
- **Constraints:** "Chromatic logic" budgets of tiers 0 … 3; no GPU, time or randomness in the compiler; one writer
  per file.
- **Scale:** at most 6 wheel parts, 4 belt parts, 1 pins part and 1 hub part: 12 parts and draw calls (≤ 64). Largest
  tier-0 scene about 16 k vertices (research D6, confirmed by the probe T-R03G0604-002 before the rows are fixed).
- **Memory budget:** a scene is bounded by its tier's vertex budget; the cache holds per row the hub, belts, pegs and
  at most W · S wheel rings: for gl-082 at tier 0 about 72 rings × 1.4 k vertices × 64 bytes ≈ 6.5 MB at worst, and
  in play a session touches far fewer offsets.
- **XcodeGen:** no app target links the experience before X-R03-G06, so `project.yml` is unchanged.
- **Device automation:** none in this feature; device frame time and memory are tagged for the campaign.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: targets inside the experience package only |
| Visuals are code (IV) | pass: every mesh built from the level's numbers; no assets |
| One renderer (IV) | pass: shared `MeshRenderer` and `DepthMeshPass` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: shared primitives; three helpers lifted, five copies forward to them |
| Truth separate from picture | pass: the compiler reads the Core and never writes it; fingerprint test |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence only |
| Implementation before devices (V) | pass: no device work |
| Completed work stays completed (X) | pass: earlier games change only by one-line forwards proven byte-identical |
| Short tests | pass: one curriculum sweep, one-shot stills, one probe |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/SceneMeshBuild.swift            (agent A) failure protocol, meshed, closed
Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline.swift               (agent A) annularSector
Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement.swift             (agent A) + flatPrism
Packages/VisualCore/Tests/VisualCoreScenesTests/SceneMeshBuildTests.swift    (agent A) host tests of all three
Packages/ExperiencesRound03/
  Package.swift                                                        (lead) two targets and two test targets
  HarmonicHelix/Scene/HarmonicHelixSceneCompiler.swift                 (agent E) forwards
  RippleClockwork/Scene/RippleClockworkSceneCompiler.swift             (agent E) forwards
  PrismSymphony/Scene/PrismSymphonySceneCompiler.swift                 (agent E) forwards
  HarmonicArchipelago/Scene/HarmonicArchipelagoSceneCompiler.swift     (agent F) forwards
  ColorAlchemySpires/Scene/ColorAlchemySpiresSceneCompiler.swift       (agent F) forwards (built, meshed, prism)
  GradientLocksmith/SceneTests/GradientLocksmithSceneProbeTests.swift  (lead) vertex probe (T-002)
  GradientLocksmith/Scene/GradientLocksmithScene.swift                 (agent B) kinds, roles, detail, snapshot
  GradientLocksmith/Scene/GradientLocksmithSceneCompiler.swift         (agent B) compile, builders, fallback, cache
  GradientLocksmith/SceneTests/GradientLocksmithSceneTests.swift       (agent C) host and simulator tests
  GradientLocksmith/Experience/GradientLocksmithGeometryDrawing.swift  (agent D) iOS RenderScene
  GradientLocksmith/ExperienceTests/GradientLocksmithStillTests.swift  (agent D) stills, release and rebuild
docs/api baseline, READMEs, docs/automatedtesting.md, README.md, package manifests (lead)
docs/apps/gradient-locksmith/stills/<runtime>/gl-0X1.png                    (lead) evidence under VC_WRITE_STILLS
```

## Architecture and data flow

```text
GradientLocksmithLevel + LockOffsets + tier
      │  (read only; tier and offsets validated before use, research D8)
      ▼
GradientLocksmithSceneCompiler
      │── wheel w, sector j, offset r ──▶ MeshOutline.annularSector (spoke (j + r) mod S) ──▶ Mesh.flatPrism ─┐
      │── kind: height; free → handle Mesh.sphere on sector 0; geared → tooth sectors ──▶ Mesh.flatPrism ────┼▶ merged
      │── GradientLocksmithLock.shown(level, offsets, w, p) ──▶ spoke hues of wheel w ────────────────────────┘
      │── geared wheel k: driver and own mid radius, angle π/4 + kπ/2, sign ──▶ 2 × Mesh.tube ──▶ merged
      │── pins: seam radius, spoke angle ──▶ Mesh.revolution per peg ──▶ merged (the pins part)
      │── GradientLocksmithLock.judge ──▶ per pin holds
      │── hub ──▶ Mesh.sphere
      │── SceneMeshBuild.closed ──▶ BatchPlanner.plan(budget tier k) ──▶ step down a row or refuse
      ▼
LockSceneSnapshot (parts, spoke hues, pin records, detailTier, counts, bounds, digest) ◀── LockSceneCache
      │
      ▼
GradientLocksmithGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<LockPartKey> ── DepthMeshPass
Stills test ── ProjectedCoverage (VisualCoreScenes)
```

## Package dependency graph

```text
GradientLocksmithCore ◀── GradientLocksmithScene ◀── GradientLocksmithExperience (iOS: + VisualCoreRendering)
VisualCoreMath ◀── VisualCoreScenes (lifted helpers, ProjectedCoverage) ◀── GradientLocksmithScene
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── GradientLocksmithExperience
VisualCoreScenes ◀── five earlier <Game>Scene targets (forwards only; no new dependency)
```

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `compile` validates the tier, then the offsets (research D8), and throws `.tier` or `.offsets` on the first bad
  value, before building any mesh.
- A shared shape error or a failed closure check throws `.mesh(part: "<kind> <index>", reason:)` through
  `SceneMeshBuild.closed` (`MeshError.summary` or `MeshReport.firstLine`); no partial snapshot is returned.
- `MeshOutline.annularSector` throws `.invalidInput` for radii that are not finite with 0 ≤ inner < outer, a span not
  in (0, 2π] or fewer than 1 step; the compiler never passes such values, so a throw is a defect reported as `.mesh`.
- A plan above the tier budget steps down one row at a time; past row 3 it throws `.budget(tier:vertices:)`.
- The drawing records `failureReason` on a thrown build or draw, releases every GPU copy and draws only the clear
  colour until the next `setup`.

There is no GLSL boundary in this feature: the shared mesh program draws the parts.

## Context lifecycle and CPU renderer isolation

`PartMeshDrawing` holds one renderer per part key, built in the context that is current when `sync` runs. The drawing
records its registry at `setup`, then syncs and draws in `render` with the `SphereFraming` camera of the snapshot's
bounds. It releases everything on `teardown`, on a memory warning and on context loss, and rebuilds from the CPU
snapshot on the next `render`. The CPU snapshot never depends on the GPU: the compiler runs without a context on the
host, and the drawing only reads snapshots.

## Numeric stability

- Radii and heights are fixed decimal constants used as given; a spoke angle is 2π p ÷ S computed once per spoke.
- Arc points use `cos`/`sin` of the angle only (the shared outline); the axis map and the translation add one
  addition per coordinate.
- Tubes, spheres and revolutions are the shared ones (their digests are already platform-equal).
- Hues are integers from the exact lock (`HueStep.rawValue` 0 … 11); digests hash the meshes' shared `digest`
  (exact Double bit patterns).

## Fixtures

Deterministic fixtures are the 100 levels of the stored curriculum (`LockCurriculum.load()`, digest pinned in
R03-G06-03) and hand-built levels in the scene tests (literal wheels and pins, as the core tests' fixtures). The pinned
values are 5 scene digests (`PROBE scene-digest <id> <hex>`, "RECORD" until two host runs agree) and the still hashes
printed as `PROBE still <id> <runtime> sha256=<hex>`.

## Pre-mortem: Chromatic logic visual complexity

Six months on, the lock reads as clutter: six rings of twelve blocks blur into one disc, the teeth and handles are too
small to tell the kinds apart from the default camera, crossed belts look like parallel ones from above, and ten pegs
hide in the seams.

- **Mitigations here:** a fixed scale (rings 0.50 wide with 0.10 seams) so equal wheels look equal in every level;
  three distinct heights (0.10, 0.14, 0.18) plus a handle and teeth, never colour alone; a block gap of 0.10 of the
  sector so spokes read; crossed belts at two heights 0.12 apart; peg heads above every ring; the camera fits the
  bounding sphere.
- **Mitigations deferred:** glass, per-spoke hue colour, iridescence and glow (R03-G06-05); a highlight of the
  selected wheel, focus and touch (R03-G06-06).
- **Early warning:** the stills of gl-081 (6 wheels × 9 sectors, 5 pins), committed for review.

## Test plan

| Run | Command | Covers |
|---|---|---|
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithSceneProbeTests` | vertex estimate (D6) |
| `host-build` | `swift test --package-path Packages/VisualCore --filter SceneMeshBuildTests` | the lifted helpers |
| `host-adopt` | `swift test --package-path Packages/ExperiencesRound03 --filter "<five>SceneTests"` | byte-identical adoption |
| `host-scene` | `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithSceneTests` | SC-001 … 005, 007, 008 |
| `sim-27`, `sim-26` | `xcodebuild_package.py … --only-testing GradientLocksmithSceneTests GradientLocksmithExperienceTests` | digests, stills (SC-005, 006) |
| `scenes-27`, `scenes-26` | `xcodebuild_package.py --package Packages/VisualCore … --only-testing VisualCoreScenesTests` | helpers on both runtimes |
| `ci-local`, `baseline-host` | `swift test` of both packages | CI equivalents |
| `api`, `documented-api-*` | `check_public_api.py`, `check_documented_api.py` (one `--sources` per run) | public declarations |
| `manifest-*` | `check_package_manifest.py --experience <id>` for the five adopters | packaged games unchanged |
| `reference-1`, `reference-2` | `release_check.py --only …` | the reference regression (VisualCore changed) |
| `docs`, `script-tests` | `validate_docs.py`, `test_scripts.py` (alone) | documents, tools |

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, probe, API baseline, manifests, docs, stills, ledger | targets, runs, ticks, commits |
| Agent A | `SceneMeshBuild.swift`, `MeshOutline.swift`, `MeshPlacement.swift`, `SceneMeshBuildTests.swift` | three helpers |
| Agent B | `GradientLocksmith/Scene/*.swift` | compiler, snapshot, cache |
| Agent C | `GradientLocksmithSceneTests.swift` | host tests over the curriculum |
| Agent D | drawing + still tests | GL drawing and stills |
| Agent E | Helix, Ripple and Prism Symphony scene compilers | forwards to the lifted helpers |
| Agent F | Archipelago and Spires scene compilers | forwards to the lifted helpers |

Agents draft in isolated scratchpad copies against the contracts. The lead installs, builds, retests, ticks and
commits. Lessons applied from R03-G03-04 … R03-G05-04:
- shape validation welds equal positions, so no two shapes of one merged part may share a point: blocks leave a gap
  of 0.10 of the sector, teeth corners lie inside the block's top face (radii a + 0.38 and a + 0.48, never a block
  vertex), the handle's bottom pole sits at the block's mid radius (no arc point there), and the crossed belt bars
  lie at two heights;
- the experience tests run in their own process.

## Analysis amendments (2026-12-05, `/speckit-analyze`)

Checked read-only against `Packages/ExperiencesRound03/Package.swift`, the Gradient Locksmith Core sources
(`GradientLocksmithLevel`, `GradientLocksmithLock`, `GradientLocksmithPuzzle`, `GradientLocksmithPlay`,
`GradientLocksmithCurriculum`), the five earlier scene compilers, VisualCoreScenes (`MeshShapes.swift`,
`CurveMeshes.swift`, `MeshPlacement.swift`, `MeshBounds.swift`, `BatchPlanner.swift`, `SphereFraming.swift`) and
`docs/apps/*/package-manifest.json`.

- **A1** (spec Clarifications, plan, research, contract, tasks, quickstart): the shapes are extensions on `Mesh`
  (`Mesh.extrusion`, `Mesh.tube`, `Mesh.revolution`, `Mesh.merged`), not types `MeshShapes`/`CurveMeshes`; every
  mention was renamed (15 places). The files keep their names.
- **A2** (tasks T-011): the replay uses `LockCurriculumEntry.turns` (`[LockMove]`) through
  `GradientLocksmithPuzzle.apply`; the play fingerprint is `GradientLocksmithState.fingerprint`.
- **A3** (tasks T-007): `FamilyBudget.round3(_:tier:)` throws `BatchPlanError`, so the test calls it with `try`.
- **Second pass:** no blocker remains; FR-001 … 012 and SC-001 … 008 each have a task.
- **A4** (converge 1, T-029; spec FR-005, research D5): "every other part ends below y = 0.38" was false for the
  hub (sphere of radius 0.30 at y = 0.30, top 0.60). The clearance holds because the hub stays within 0.30 of the
  axis and every belt runs from a mid radius of at least 0.75 (tube radius 0.035); the text now says so.
- **Facts confirmed:** the five `built` copies (Helix 206, Ripple 306, Prism 300, Archipelago 321, Spires 385) share
  one body (build; `MeshError` → `.mesh(part:reason:)` with the summary; closed validation → the report's first line),
  so `SceneMeshBuild.closed` can reproduce their texts; Archipelago's and Spires' `meshed` are the first half;
  `RenderFamily.chromaticLogic` with the four budgets; `SphereFraming.authoredCamera(centre:radius:)`;
  `LockCurriculumEntry` has `level`, `target` and `turns`; `GradientLocksmithLevel.startOffsets` and `freeWheels`;
  wheel 0 is fixed and at least one wheel is free, so at most 4 geared wheels and belts; all five earlier games are
  packaged (five manifests to rewrite with the forwards).
- **Game identity and shader signature:** the unique mechanic is turning concentric hue wheels whose geared
  followers turn with or against their drivers until every seam pin sees its hue step (R03-G06-01, -02); this gate
  adds no GLSL. The shader signature (iridescent rings, hue transforms, glass and glow) is R03-G06-05's and is
  demanded there. GLSL ES 3.00 of the shared mesh program is unchanged; the drawing is `@MainActor`, the compiler pure
  and `Sendable`; no texture is added.
- **Stale assumptions to verify before execution:** ExperiencesRound03 and VisualCore unchanged since 49cd8ad04
  apart from spec documents (T-001); the probe's counts (T-002) before the rows are fixed; the scheme
  `ExperiencesRound03-Package` and the `sim-27.2` and `sim-26.5` destinations resolve (T-019); a Swift enum case
  `mesh(part:reason:)` witnesses the protocol's static requirement (as `CurriculumManifestFailure` already proves in
  R03-G06-03).

## Complexity Tracking

None.
