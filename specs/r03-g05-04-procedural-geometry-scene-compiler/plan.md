# Implementation Plan: R03-G05-04 — Color Alchemy Spires: procedural geometry scene compiler

**Branch**: `r03-g05-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-05
| **Spec**: [spec.md](spec.md)

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape that Prism Symphony (R03-G03-04) and
Harmonic Archipelago (R03-G04-04) settled on, and lifts five helpers into VisualCoreScenes (owner ruling 2026-12-03;
spec clarification 5):

- **Lifted helpers** (VisualCoreScenes, pure): `MeshError.summary`, `BatchPlanError.summary`, `MeshReport.firstLine`,
  `MeshBounds.sphere(enclosing:)` and `Mesh.laidFlat()`. Earlier scene compilers hold identical private copies; they
  adopt the shared ones with one-line forwards, and their pinned scene digests prove nothing changed.
- **`ColorAlchemySpiresScene`** (pure, host-testable).
  - `ColorAlchemySpiresSceneCompiler.compile(level, stacks, tier)` returns a `SpireSceneSnapshot` of cell parts
    (plinth, rock or fixed spire, row-major), beam parts (level order) and the tray part.
  - `SpireSceneCache` builds the meshes that depend on the level only (rocks, fixed spires, bases, beams) once per
    detail row, rebuilds a plinth part only when its stack changes and the tray part only when the tray changes.
- **`ColorAlchemySpiresExperience`** (iOS only). `ColorAlchemySpiresGeometryDrawing` is a `RenderScene` over the
  shared `PartMeshDrawing`, framed with `SphereFraming`.

Every mesh primitive, the merge, validation, digest, batch planner, renderer, depth pass, still encoder and coverage
mask are the shared ones (research §0).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); no GLSL in this feature (the shared mesh program).
- **Dependencies:**
  - `ColorAlchemySpiresScene`: ColorAlchemySpiresCore (`ColorAlchemySpiresLevel`, `SpireStacks`, `SpireCellKind`,
    `BeamAxis`, `HueStep`, `ColorAlchemySpiresField.trace`/`trayLeft`, `ColorAlchemySpiresCurriculum` in tests),
    VisualCoreScenes (`Mesh`, `Mesh.revolution`/`extrusion`/`tube`, `Mesh.sphere`, `Mesh.merged`, `validate`,
    `digest`, `BatchPlanner`, `FamilyBudget`, `SphereFraming`, the lifted helpers) and VisualCoreMath (`Vec2`, `Vec3`,
    `OrbitCamera`, `StableHash`).
  - `ColorAlchemySpiresExperience`: the scene target plus VisualCoreRendering on iOS only (`RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage`, `StillImageEncoder`).
  - Lifted helpers: VisualCoreScenes only (no new dependency).
- **Storage:** none. Snapshots are not persisted; stills are written only under `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresSceneTests`;
  `swift test --package-path Packages/VisualCore --filter SceneMeshTextTests`; the four adopters' scene tests.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  ColorAlchemySpiresSceneTests ColorAlchemySpiresExperienceTests`; `--package Packages/VisualCore --scheme
  VisualCore-Package --only-testing VisualCoreScenesTests` for the lifted helpers.
- **Target platforms:** iOS 26+, macOS 15 host (the experience target compiles to an empty module on macOS).
- **Performance goals:** one tier-0 compile of the largest curriculum level under 50 ms on the host (printed, not
  asserted); the 800-scene sweep inside the 30 s class limit (research D9).
- **Constraints:** "Chromatic logic" budgets of tiers 0 … 3; no GPU, time or randomness in the compiler; one writer
  per file.
- **Scale:** at most 36 cell parts, 12 beam parts and 1 tray part, so at most 49 parts and draw calls (≤ 64). Largest
  tier-0 scene about 12 k vertices (research D5, confirmed by the probe T-R03G0504-002 before the rows are fixed).
- **Memory budget:** a scene is bounded by its tier's vertex budget; the cache holds one level's meshes for at most 4
  rows, about 4 × 12 k vertices × 64 bytes ≈ 3.1 MB at worst.
- **XcodeGen:** no app target links the experience before X-R03-G05, so `project.yml` is unchanged.
- **Device automation:** none in this feature; device frame time and memory are tagged for the campaign.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: targets inside the experience package only |
| Visuals are code (IV) | pass: every mesh built from the level's numbers; no assets |
| One renderer (IV) | pass: shared `MeshRenderer` and `DepthMeshPass` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: shared primitives; four copied helpers lifted to VisualCoreScenes |
| Truth separate from picture | pass: the compiler reads the Core and never writes it; fingerprint test |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence only |
| Implementation before devices (V) | pass: no device work |
| Completed work stays completed (X) | pass: earlier games change only by one-line forwards proven byte-identical |
| Short tests | pass: one curriculum sweep, one-shot stills, one probe |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/SceneMeshText.swift              (agent A) two summaries, firstLine
Packages/VisualCore/Sources/VisualCoreScenes/MeshBounds.swift                 (agent A) + sphere(enclosing:)
Packages/VisualCore/Sources/VisualCoreScenes/MeshPlacement.swift              (agent A) + laidFlat()
Packages/VisualCore/Tests/VisualCoreScenesTests/SceneMeshTextTests.swift      (agent A) host tests
Packages/ExperiencesRound03/
  Package.swift                                                          (lead) two targets and two test targets
  HarmonicHelix/Scene/HarmonicHelixSceneCompiler.swift                   (agent E) forwards
  RippleClockwork/Scene/RippleClockworkSceneCompiler.swift               (agent E) forwards
  PrismSymphony/Scene/PrismSymphonySceneCompiler.swift                   (agent F) forwards
  HarmonicArchipelago/Scene/HarmonicArchipelagoSceneCompiler.swift       (agent F) forwards
  ColorAlchemySpires/SceneTests/ColorAlchemySpiresSceneProbeTests.swift  (lead) vertex probe (T-002)
  ColorAlchemySpires/Scene/ColorAlchemySpiresScene.swift                 (agent B) kinds, roles, detail, snapshot
  ColorAlchemySpires/Scene/ColorAlchemySpiresSceneCompiler.swift         (agent B) compile, builders, fallback, cache
  ColorAlchemySpires/SceneTests/ColorAlchemySpiresSceneTests.swift       (agent C) host and simulator tests
  ColorAlchemySpires/Experience/ColorAlchemySpiresGeometryDrawing.swift  (agent D) iOS RenderScene
  ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresStillTests.swift  (agent D) stills, release and rebuild
docs/api baseline, READMEs, docs/automatedtesting.md, README.md, package manifests (lead)
docs/apps/color-alchemy-spires/stills/<runtime>/cas-0X1.png                   (lead) evidence under VC_WRITE_STILLS
```

## Architecture and data flow

```text
ColorAlchemySpiresLevel + SpireStacks + tier
      │  (read only; tier and stacks validated before use)
      ▼
ColorAlchemySpiresSceneCompiler
      │── cell (r, c) → (c − (C−1)/2, ·, r − (R−1)/2) ──▶ base: extrusion of the cut square ──▶ (a, c, −b) ┐
      │── disc kind k, slot i ──▶ extrusion of the (k+3)-gon ──▶ (a, c, −b) ──▶ translate ────────────────────┼▶ merged
      │── rock profile ──▶ Mesh.revolution;  fixed tip profile ──▶ Mesh.revolution ──────────────────────────┘
      │── beam line, height slot ──▶ emitter, cell centres, receiver ──▶ Mesh.tube + 2 × Mesh.sphere ──▶ merged
      │── ColorAlchemySpiresField.trace ──▶ segment hues [source] + trace
      │── ColorAlchemySpiresField.trayLeft ──▶ pads and discs per kind ──▶ merged (the tray part)
      │── validate(requireClosed) ──▶ BatchPlanner.plan(budget tier k) ──▶ step down a row or refuse
      ▼
SpireSceneSnapshot (parts, hues, detailTier, counts, bounds, digest) ◀── SpireSceneCache (level parts)
      │
      ▼
ColorAlchemySpiresGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<SpirePartKey> ── DepthMeshPass
Stills test ── ProjectedCoverage (VisualCoreScenes)
```

## Package dependency graph

```text
ColorAlchemySpiresCore ◀── ColorAlchemySpiresScene ◀── ColorAlchemySpiresExperience (iOS: + VisualCoreRendering)
VisualCoreMath ◀── VisualCoreScenes (lifted helpers, ProjectedCoverage) ◀── ColorAlchemySpiresScene
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── ColorAlchemySpiresExperience
```

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `compile` validates the tier, then the stacks (research D7), and throws `.tier` or `.stacks` on the first bad value,
  before building any mesh.
- A shared shape error or a failed closure check throws `.mesh(part: "<kind> <index>", reason:)` with the lifted
  `MeshError.summary` or `MeshReport.firstLine`; no partial snapshot is returned.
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

- Cell centres are integers minus (n − 1) ÷ 2, exact halves; slot heights are fixed decimal constants used as given.
- Polygon outlines use `cos`/`sin` of π/2 + 2π j ÷ n only; the axis map and the translation add one addition per
  coordinate.
- Tubes, spheres and revolutions are the shared ones (their digests are already platform-equal).
- Hues are integers from the exact trace; digests hash the meshes' shared `digest` (exact Double bit patterns).

## Fixtures

Deterministic fixtures are the 100 levels of the stored curriculum (`SpireCurriculum.load()`, digest pinned in
R03-G05-03) and hand-built levels in the scene tests (literal cells, as the core tests' fixtures). The pinned values are
5 scene digests (`PROBE scene-digest <id> <hex>`, "RECORD" until two host runs agree) and the still hashes printed as
`PROBE still <id> <runtime> sha256=<hex>`.

## Pre-mortem: Chromatic logic visual complexity

Six months on, the board reads as clutter: twelve light tubes cross at three heights through spires of three discs,
the glyph facets of small discs cannot be counted from the default camera, and the tray beside the board pulls the
framing so far back that the spires become specks.

- **Mitigations here:** a fixed scale (one cell = one world unit) so equal spires look equal in every level; tubes far
  thinner than discs (0.045 against ≥ 0.26) and centred in the disc slots; a tapering spire so lower discs stay
  visible; glyph side counts 3 … 8, never reduced; the tray only 1.10 beyond the board; the camera fits the bounding
  sphere.
- **Mitigations deferred:** glass, hue colour per beam segment and glow (R03-G05-05); a highlight of the selected
  plinth and its beams, focus and touch (R03-G05-06).
- **Early warning:** the stills of cas-081 (band 5, the 4 × 4 boards with two heights), committed for review.

## Test plan

| Run | Command | Covers |
|---|---|---|
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresSceneProbeTests` | vertex estimate (D5) |
| `host-text` | `swift test --package-path Packages/VisualCore --filter SceneMeshTextTests` | the lifted helpers |
| `host-adopt` | `swift test --package-path Packages/ExperiencesRound03 --filter "<four>SceneTests"` | byte-identical adoption |
| `host-scene` | `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresSceneTests` | SC-001 … 005, 007, 008 |
| `sim-27`, `sim-26` | `xcodebuild_package.py … --only-testing ColorAlchemySpiresSceneTests ColorAlchemySpiresExperienceTests` | digests, stills (SC-005, 006) |
| `scenes-27`, `scenes-26` | `xcodebuild_package.py --package Packages/VisualCore … --only-testing VisualCoreScenesTests` | helpers on both runtimes |
| `ci-local`, `baseline-host` | `swift test` of both packages | CI equivalents |
| `api`, `documented-api-*` | `check_public_api.py`, `check_documented_api.py` (one `--sources` per run) | public declarations |
| `manifest-*` | `check_package_manifest.py --experience <id>` for the four adopters | packaged games unchanged |
| `reference-1`, `reference-2` | `release_check.py --only …` | the reference regression (VisualCore changed) |
| `docs`, `script-tests` | `validate_docs.py`, `test_scripts.py` (alone) | documents, tools |

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, probe, API baseline, manifests, docs, stills, ledger | targets, runs, ticks, commits |
| Agent A | `SceneMeshText.swift`, `MeshBounds.swift`, `MeshPlacement.swift`, `SceneMeshTextTests.swift` | five helpers |
| Agent B | `ColorAlchemySpires/Scene/*.swift` | compiler, snapshot, cache |
| Agent C | `ColorAlchemySpiresSceneTests.swift` | host tests over the curriculum |
| Agent D | drawing + still tests | GL drawing and stills |
| Agent E | Helix and Ripple scene compilers | forwards to the lifted helpers |
| Agent F | Prism Symphony and Archipelago scene compilers | forwards to the lifted helpers |

Agents draft in isolated scratchpad copies against the contracts. The lead installs, builds, retests, ticks and
commits. Lessons applied from R03-G03-04 and R03-G04-04:
- shape validation welds equal positions, so no two shapes of one merged part may share a point: every disc slot
  leaves a 0.02 gap, the fixed tip stands 0.02 above its top disc, tray discs leave 0.02 gaps, and the beam tube's
  end points are the spheres' centres (a sphere has no vertex at its centre);
- the experience tests run in their own process.

## Analysis amendments (2026-12-05, `/speckit-analyze`)

Checked read-only against `Packages/ExperiencesRound03/Package.swift`, the Color Alchemy Spires Core sources
(`ColorAlchemySpiresLevel`, `ColorAlchemySpiresField`, `SpireCurriculum`), the four earlier scene compilers and their
scene tests, VisualCoreScenes (`MeshBuilder`, `MeshValidation`, `MeshBounds`, `MeshPlacement`, `BatchPlanner`) and
VisualCoreRendering (`PartMeshDrawing`, `RenderHost`).

- **A1** (plan Summary): "four helpers" now reads "five helpers", matching clarification 5 and the list below it.
- **A2** (research D8 → tasks T-003): `MeshBounds.sphere(enclosing:)` must keep the copies' arithmetic order (the
  component-wise min/max box, then the largest distance) for the adopters' digests to stay equal; T-003 now copies the
  Prism Symphony body verbatim.
- **A3** (contract → tasks T-005): `ColorAlchemySpiresField.trace` returns `[HueStep]`; a part's `hues` are their
  `rawValue`s (0 … 11) and T-005 compares `[source.rawValue] + trace.map(\.rawValue)`.
- **Second pass:** no blocker remains; FR-001 … 012 and SC-001 … 008 each have a task.
- **Facts confirmed:** `MeshError.budget(vertices:indices:budget:)` and `.invalidInput(String)`; the five
  `BatchPlanError` cases match the copies' texts; `MeshReport` is a `CustomStringConvertible`; `MeshBounds` is an enum
  (a static extension fits); `MeshPlacement.swift` extends `Mesh`; Harmonic Archipelago's crown maps positions and
  normals (x, y, z) → (x, z, −y), exactly `laidFlat`; `RenderFamily.chromaticLogic` with the four budgets of the spec;
  `trace(_:stacks:beam:)` gives one hue per cell of the line in travel order, `trayLeft(_:stacks:)` one count per kind;
  `SpireCurriculum.load()` exists; all four adopters' `SceneTests` pin scene digests and refusal texts.
- **Game identity and shader signature:** the unique mechanic is stacking hue-turning discs so beams arrive at their
  target hues (R03-G05-01, -02); this gate adds no GLSL. The shader signature (glass, hue transforms, radial
  gradients, glow) is R03-G05-05's and is demanded there. GLSL ES 3.00 of the shared mesh program is unchanged; the
  drawing is `@MainActor`, the compiler pure and `Sendable`; no texture is added.
- **Stale assumptions to verify before execution:** ExperiencesRound03 and VisualCore unchanged since de3e68db5 apart
  from spec documents (T-001); the probe's counts (T-002) before the rows are fixed; the scheme
  `ExperiencesRound03-Package` and the `sim-27.2` and `sim-26.5` destinations resolve (T-019); only r03-g01 … g04 are
  packaged, so the four manifests are rewritten with the forwards (T-016).

## Complexity Tracking

None.
