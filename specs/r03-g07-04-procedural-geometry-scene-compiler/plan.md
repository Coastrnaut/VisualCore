# Implementation Plan: R03-G07-04 — Bessel Fountain: procedural geometry scene compiler

**Branch**: `r03-g07-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-06
| **Spec**: [spec.md](spec.md)

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape Gradient Locksmith (R03-G06-04) settled on,
and lifts one helper into VisualCoreScenes (owner ruling 2026-12-03; spec clarification 5; research D2):

- **Lifted helper** (VisualCoreScenes, pure): `Mesh.band(inner:outer:bottom:top:segments:budget:)`, the closed solid
  of revolution of a rectangle (a band, or a solid cylinder on the axis). The copy check found no private copy, so no
  earlier game changes; this game uses it for the rim, crown sleeves, lid slabs, plinths, columns and negative level
  discs, and any round scene would copy it.
- **`BesselFountainScene`** (pure, host-testable).
  - `BesselFountainSceneCompiler.compile(level, setting, tier)` returns a `FountainSceneSnapshot` of the basin, the
    fountain sheet, the crown part, the lid part (when the level has lids), one emitter per slot and the pump gauge,
    with the ring heights, crown, lid and pump records read from `BesselFountainBasin.judge`.
  - `FountainSceneCache` builds the level-only meshes once per detail row and each emitter once per (row, slot, term);
    a step rebuilds only the fountain, that slot's emitter and the pump.
- **`BesselFountainExperience`** (iOS only). `BesselFountainGeometryDrawing` is a `RenderScene` over the shared
  `PartMeshDrawing`, framed with `SphereFraming`.

Every other mesh primitive, the merge, validation, digest, row fallback, batch planner, renderer, depth pass, still
encoder and coverage mask are the shared ones (research D0).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); no GLSL in this feature (the shared mesh program).
- **Dependencies:**
  - `BesselFountainScene`: BesselFountainCore (`BesselFountainLevel`, `FountainSlot`, `SlotKind`, `FountainCrown`,
    `FountainLid`, `FountainSetting`, `BesselFountainBasin.heights`/`judge`, `BesselFountainPuzzle.isBoard`,
    `FountainCurriculum.load()` in tests), VisualCoreScenes (`Mesh` and its shapes, `Mesh.band` (new),
    `SceneMeshBuild`, `SceneRowPlan`, `FamilyBudget`, `SphereFraming`, `MeshBounds`) and VisualCoreMath (`Vec3`,
    `DrumTerm`, `OrbitCamera`, `StableHash`).
  - `BesselFountainExperience`: the scene target plus VisualCoreRendering on iOS only (`RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage`, `StillImageEncoder`).
- **Storage:** none. Snapshots are not persisted; stills are written only under `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainSceneTests`;
  `swift test --package-path Packages/VisualCore --filter MeshBandTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing BesselFountainSceneTests
  BesselFountainExperienceTests`; `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
  VisualCoreScenesTests` for the band.
- **Target platforms:** iOS 26+, macOS 15 host (the experience target compiles to an empty module on macOS).
- **Performance goals:** one tier-0 compile of the largest curriculum level under 50 ms on the host (printed, not
  asserted); the 800-scene sweep inside the 30 s class limit.
- **Constraints:** "Wave mathematics" budgets of tiers 0 … 3; no GPU, time or randomness in the compiler; one writer
  per file.
- **Scale:** at most 9 parts and draw calls (≤ 48). Largest rules-allowed tier-0 scene ≈ 18.8 k vertices (research
  D7, confirmed by the probe T-R03G0704-002 before the rows are fixed).
- **Memory budget:** a scene is bounded by its tier's vertex budget; the cache holds per row the level meshes (≈ 9 k
  vertices) and at most N · |domain| emitters (≤ 4 × 35 terms of ≈ 1.6 k vertices ≈ 14 MB at 64 bytes per vertex in
  the worst case; a session touches far fewer) and P + 1 pumps.
- **XcodeGen:** no app target links the experience before X-R03-G07, so `project.yml` is unchanged.
- **Device automation:** none in this feature; device frame time and memory are tagged for the campaign.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: targets inside the experience package only |
| Visuals are code (IV) | pass: every mesh built from the level's numbers; no assets |
| One renderer (IV) | pass: shared `MeshRenderer` and `DepthMeshPass` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: shared primitives and helpers; the band lifted on first use |
| Truth separate from picture | pass: the compiler reads the core and never writes it; fingerprint test |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence only |
| Implementation before devices (V) | pass: no device work |
| Completed work stays completed (X) | pass: no earlier game's source changes |
| Short tests | pass: one curriculum sweep, one-shot stills, one probe |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement.swift              (agent A) + band
Packages/VisualCore/Tests/VisualCoreScenesTests/MeshBandTests.swift           (agent A) host tests of the band
Packages/ExperiencesRound03/
  Package.swift                                                        (lead) two targets and two test targets
  BesselFountain/SceneTests/BesselFountainSceneProbeTests.swift        (lead) vertex, lid-gap and fold probe (T-002)
  BesselFountain/Scene/BesselFountainScene.swift                       (agent B) kinds, roles, records, detail, snapshot
  BesselFountain/Scene/BesselFountainSceneCompiler.swift               (agent B) compile, builders, fallback, cache
  BesselFountain/SceneTests/BesselFountainSceneTests.swift             (agent C) host and simulator tests
  BesselFountain/Experience/BesselFountainGeometryDrawing.swift        (agent D) iOS RenderScene
  BesselFountain/ExperienceTests/BesselFountainStillTests.swift        (agent D) stills, release and rebuild
docs/api baseline, VisualCore README, docs/automatedtesting.md, README.md (lead)
docs/apps/bessel-fountain/stills/<runtime>/bf-0X1.png                       (lead) evidence under VC_WRITE_STILLS
```

## Architecture and data flow

```text
BesselFountainLevel + FountainSetting + tier
      │  (read only; tier and setting validated before use, research D9)
      ▼
BesselFountainSceneCompiler
      │── BesselFountainBasin.judge ──▶ heights, crown states, lid contacts, pumpUsed ──────────▶ records
      │── rim: Mesh.band(r_R + 0.05 … + 0.25 × −0.20 … 0.20) ──────────────────────────────────▶ basin part
      │── heights → profile (r_k, y_k − 0.04) out, (r_k, y_k) back ──▶ Mesh.revolution ─────────▶ fountain part
      │── crowns: Mesh.band per sleeve (column on ring 0) ──▶ merged ───────────────────────────▶ crown part
      │── lids: Mesh.band per distinct slab (disc from the axis) ──▶ merged ────────────────────▶ lid part
      │── slot i: plinth band + lock bevelledBox | column band; mode beads Mesh.sphere;
      │           level beads Mesh.sphere | disc band ──▶ merged, translated to c_i ────────────▶ emitter i
      │── pump: P × Mesh.bevelledBox (used 0.40 / unused 0.12) ──▶ merged ────────────────────▶ pump part
      │── SceneMeshBuild.closed per part ──▶ SceneRowPlan.firstFitting(budget tier k) ──▶ step down or refuse
      ▼
FountainSceneSnapshot (parts, records, detailTier, counts, bounds, digest) ◀── FountainSceneCache
      │
      ▼
BesselFountainGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<FountainPartKey> ── DepthMeshPass
Stills test ── ProjectedCoverage (VisualCoreScenes)
```

## Package dependency graph

```text
BesselFountainCore ◀── BesselFountainScene ◀── BesselFountainExperience (iOS: + VisualCoreRendering)
VisualCoreMath ◀── VisualCoreScenes (Mesh.band, SceneRowPlan, ProjectedCoverage) ◀── BesselFountainScene
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── BesselFountainExperience
```

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `compile` validates the tier, then the setting (research D9), and throws `.tier` or `.setting` on the first bad
  value, before building any mesh.
- A shared shape error or a failed closure check throws `.mesh(part: "<kind> <index>", reason:)` through
  `SceneMeshBuild.closed`; no partial snapshot is returned.
- `Mesh.band` throws `.invalidInput` for non-finite values, inner < 0, inner ≥ outer or bottom ≥ top; the compiler
  never passes such values (every crown window is widened by 0.01 each way, every slab is 0.05 thick), so a throw is
  a defect reported as `.mesh`.
- A plan above the tier budget steps down one row at a time (`SceneRowPlan.firstFitting`); past row 3 it throws
  `.budget(tier:vertices:)`.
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

- Radii are 0.25 k and fixed decimal constants; heights are h · 2⁻¹², exact for every integer h (research D1).
- Angles are π ÷ 4 + i π ÷ 2, 2π j ÷ m and (j − (P − 1) ÷ 2) · 0.09, each computed once with `sin`/`cos` of the
  angle only; translations add one addition per coordinate.
- Revolutions, spheres and bevelled boxes are the shared ones (their digests are already platform-equal).
- Records are the judge's integers; digests hash the meshes' shared `digest` (exact Double bit patterns).

## Fixtures

Deterministic fixtures are the 100 levels of the stored curriculum (`FountainCurriculum.load()`, digest pinned in
R03-G07-03) and hand-built levels in the scene tests (literal slots, crowns and lids, as the core tests' fixtures:
an exact crown, a crown and a lid on ring 0, a trough, two overlapping lids, equal neighbouring lids, a negative level,
the rules maximum). The pinned values are 5 scene digests (`PROBE scene-digest <id> <hex>`, "RECORD" until two host
runs agree) and the still hashes printed as `PROBE still <id> <runtime> sha256=<hex>`.

## Pre-mortem: Wave mathematics visual complexity

Six months on, the fountain reads as noise: a 16-ring sheet folding up and down looks like a crumpled cone, thin
crown sleeves vanish against it, lids hide the crest they cap, four emitters at the corners look alike from the default
camera, and the 12-tile pump reads as a fence.

- **Mitigations here:** one fixed scale for rings and heights so equal crests look equal in every level; straight
  segments between rings so each ring's height is a visible corner; crown sleeves 0.10 wide and at least 0.02 high on
  the exact ring; lids only 0.05 thick and wider than their rings by 0.10; emitter kinds by plinth height (0.10, 0.16,
  0.28), lock versus column, signs by bead shape; the pump outside the emitters on its own radius; the camera fits the
  bounding sphere.
- **Mitigations deferred:** liquid shading, emissive crowns, ripples and a crest glow (R03-G07-05); highlight of the
  selected slot, focus and touch (R03-G07-06).
- **Early warning:** the stills of bf-081 (band 5: 16 rings or 4 slots, troughs and a binding pump), committed for
  review.

## Test plan

| Run | Command | Covers |
|---|---|---|
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainSceneProbeTests` | vertex estimate, lid gap, fold (D3, D4, D7) |
| `host-band` | `swift test --package-path Packages/VisualCore --filter MeshBandTests` | the lifted band |
| `host-scene` | `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainSceneTests` | SC-001 … 005, 007, 008 |
| `sim-27`, `sim-26` | `xcodebuild_package.py … --only-testing BesselFountainSceneTests BesselFountainExperienceTests` | digests, stills (SC-005, 006) |
| `scenes-27`, `scenes-26` | `xcodebuild_package.py --package Packages/VisualCore … --only-testing VisualCoreScenesTests` | band on both runtimes |
| `ci-local-a`, `ci-local-b`, `baseline-host` | `swift test` of both packages (round03 by filter halves) | CI equivalents |
| `api`, `documented-api-*` | `check_public_api.py`, `check_documented_api.py` (one `--sources` per run) | public declarations |
| `reference-1`, `reference-2` | `release_check.py --only …` | the reference regression (VisualCore changed) |
| `docs`, `script-tests` | `validate_docs.py`, `test_scripts.py` (alone) | documents, tools |

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, probe, API baseline, docs, stills, ledger | targets, runs, ticks, commits |
| Agent A | `MeshPlacement.swift` (band only), `MeshBandTests.swift` | the lifted band |
| Agent B | `BesselFountain/Scene/*.swift` | compiler, snapshot, cache |
| Agent C | `BesselFountainSceneTests.swift` | host tests over the curriculum |
| Agent D | drawing + still tests | GL drawing and stills |

Agents draft in isolated scratchpad copies against the contracts; agent B's sources depend on agent A's band, so the
band lands first. The lead installs, builds, retests, ticks and commits. Lessons applied from R03-G03-04 … R03-G06-04:
- shape validation welds equal positions, so no two shapes of one merged part may share a point (research D4, D5);
- equal neighbouring lids are allowed by the level: one slab per distinct lid;
- the experience tests run in their own process; stills are written only from a run without `VC_WRITE_*` reloads.

## Analysis amendments (2026-12-06, `/speckit-analyze`)

Checked read-only against `Packages/ExperiencesRound03/Package.swift`, the BesselFountainCore sources
(`BesselFountainLevel`, `BesselFountainBasin`, `BesselFountainPuzzle`, `BesselFountainPlay`,
`BesselFountainCurriculum`), VisualCoreScenes (`MeshShapes.swift`, `MeshPlacement.swift`, `MeshBounds.swift`,
`SceneMeshBuild.swift`, `SceneRowPlan.swift`, `BatchPlanner.swift`, `SphereFraming.swift`), VisualCoreRendering
(`RenderHost.swift`, `PartMeshDrawing.swift`) and the Gradient Locksmith scene, drawing and still sources.

- **A1** (spec §Proposed files): the probe test file and the band's source and test file were missing from the list;
  added.
- **A2** (tasks T-011): the play fingerprint is `BesselFountainState.fingerprint` of a `BesselFountainPlay`; named.
- **Facts confirmed:** `FountainCurriculumEntry` has `level`, `target` (`FountainSetting`) and `steps`
  (`[FountainMove]`); `BesselFountainPuzzle.apply(_:to:)` returns `FountainSetting?`; `BesselFountainLevel` refuses
  two crowns on one ring and allows equal neighbouring lids (research D4); `Mesh.sphere(centre:radius:segments:
  budget:)`, `MeshBounds.sphere(enclosing:)` returning (centre, radius), `SceneRowPlan.firstFitting` with
  `SceneBudgetFailure`, `FamilyBudget.round3(.waveMathematics, tier:)` with the four budgets of the spec;
  `RenderHost.renderOffscreen(width:height:time:)` and `recreateContext()`; `PartMeshDrawing<Key>` is a generic class;
  BesselFountainCore depends only on VisualCoreMath and VisualCoreSimulation, so the scene target adds
  VisualCoreScenes; the VisualCore package has the test target `VisualCoreScenesTests` for `MeshBandTests`.
- **Game identity and shader signature:** the unique mechanic is choosing radial drum modes and levels so the integer
  ring heights pass every crown window under every lid within the pump (R03-G07-01, -02). This gate adds no GLSL; the
  shader signature (a liquid sheet with emissive crowns and ripples) is R03-G07-05's and is demanded there. GLSL ES 3.00
  of the shared mesh program is unchanged; the drawing is `@MainActor`, the compiler pure and `Sendable`; no texture
  is added; no bundle, target app or device identity is touched.
- **Second pass:** no blocker remains; FR-001 … 012 and SC-001 … 008 each have a task.
- **Stale assumptions to verify before execution:** Packages unchanged since 3d87a3cb1 (T-001); the probe's counts,
  lid gap and fold (T-002) before the rows and lid rule are fixed; that a repeated first point in a revolution profile
  validates closed after the weld (T-002, T-003); the scheme `ExperiencesRound03-Package` and the `sim-27.2` and
  `sim-26.5` destinations resolve (T-016).

## Complexity Tracking

None.
