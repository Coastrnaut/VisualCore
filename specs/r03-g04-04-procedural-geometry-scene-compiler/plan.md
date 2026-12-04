# Implementation Plan: R03-G04-04 — Harmonic Archipelago: procedural geometry scene compiler

**Branch**: `r03-g04-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-04
| **Spec**: [spec.md](spec.md)

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape that Prism Symphony settled on (R03-G03-04),
and lifts one helper into VisualCoreScenes (owner ruling 2026-12-03):

- **`MeshShapes.strip`** (VisualCoreScenes, pure). A closed, capped tube of elliptical cross-section along a list of
  points, whose flat side faces a given up direction and whose centre line is the points exactly (spec clarification
  3). It is the membrane of every bridge; any later game that draws a flat band along a path uses it.
- **`HarmonicArchipelagoScene`** (pure, host-testable).
  - `HarmonicArchipelagoSceneCompiler.compile(level, settings, tick, tier)` returns a `ArchipelagoSceneSnapshot` of
    island parts (rock and crown), membranes, stone parts and the storm part.
  - `ArchipelagoSceneCache` builds the meshes that depend on the level only (rocks, stones, storms) once per detail
    row. It rebuilds a crown only when its island's setting changes, and a membrane only when its two islands'
    settings or the tick change.
- **`HarmonicArchipelagoExperience`** (iOS only). `HarmonicArchipelagoGeometryDrawing` is a `RenderScene` over the
  shared `PartMeshDrawing`, framed with `SphereFraming`.

Every mesh primitive, the merge, validation, digest, batch planner, renderer, depth pass, still encoder and coverage
mask are the shared ones (research §0).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); no GLSL in this feature (the shared mesh program).
- **Dependencies:**
  - `HarmonicArchipelagoScene`: HarmonicArchipelagoCore (`HarmonicArchipelagoLevel`, `ArchipelagoSettings`,
    `HarmonicArchipelagoField.samples`, `HarmonicArchipelagoLevel.hold`), VisualCoreScenes (`Mesh`,
    `MeshShapes.revolution`/`extrusion`/`strip`, `Mesh.sphere`, `Mesh.capsule`, `Mesh.merged`, `validate`, `digest`,
    `BatchPlanner`, `FamilyBudget`, `SphereFraming`) and VisualCoreMath (`Vec2`, `Vec3`, `OrbitCamera`,
    `StableHash`, `GridPoint`).
  - `HarmonicArchipelagoExperience`: the scene target plus VisualCoreRendering on iOS only (`RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage`, `StillImageEncoder`).
  - `MeshShapes.strip`: VisualCoreMath and the shape draft of `MeshShapes` only.
- **Storage:** none. Snapshots are not persisted; stills are written only under `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoSceneTests`;
  `swift test --package-path Packages/VisualCore --filter MeshShapesStripTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  HarmonicArchipelagoSceneTests HarmonicArchipelagoExperienceTests`; `--package Packages/VisualCore --scheme
  VisualCore-Package --only-testing VisualCoreScenesTests` for the lifted helper.
- **Target platforms:** iOS 26+, macOS 15 host (the experience target compiles to an empty module on macOS).
- **Performance goals:** one tier-0 compile of the largest curriculum level under 50 ms on the host (printed, not
  asserted); the 800-scene sweep inside the 30 s class limit (research D7).
- **Constraints:** "Wave mathematics" budgets of tiers 0 … 3; no GPU, time or randomness in the compiler; one writer
  per file.
- **Scale:** at most 8 islands, 8 membranes of 33 samples, 8 stone parts (24 stones) and 1 storm part (16 capsules):
  at most 25 parts and draw calls (≤ 48). Largest tier-0 scene about 13 k vertices (research D3).
- **Memory budget:** a scene is bounded by its tier's vertex budget; the cache holds one level's meshes for at most 4
  rows, about 4 × 13 k vertices × 64 bytes ≈ 3.3 MB at worst.
- **XcodeGen:** no app target links the experience before X-R03-G04, so `project.yml` is unchanged.
- **Device automation:** none in this feature (prepared later by R03-G04-10 and disabled until ImplementationLock-100);
  device frame time and memory are tagged for the campaign.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: targets inside the experience package only |
| Visuals are code (IV) | pass: every mesh built from the level's numbers; no assets |
| One renderer (IV) | pass: shared `MeshRenderer` and `DepthMeshPass` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: shared primitives; the membrane strip lifted to VisualCoreScenes |
| Truth separate from picture | pass: the compiler reads the Core and never writes it; fingerprint test |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence only |
| Implementation before devices (V) | pass: no device work |
| Completed work stays completed (X) | pass: no earlier file changes except `Package.swift` and the shapes extension |
| Short tests | pass: one curriculum sweep, one-shot stills |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/MeshShapes+Strip.swift              (agent A) shared membrane strip
Packages/VisualCore/Tests/VisualCoreScenesTests/MeshShapesStripTests.swift       (agent A) host tests
Packages/ExperiencesRound03/
  Package.swift                                                          (lead) two targets and two test targets
  HarmonicArchipelago/Scene/HarmonicArchipelagoScene.swift               (agent B) kinds, roles, detail, snapshot
  HarmonicArchipelago/Scene/HarmonicArchipelagoSceneCompiler.swift       (agent B) compile, builders, fallback, cache
  HarmonicArchipelago/SceneTests/HarmonicArchipelagoSceneTests.swift     (agent C) host and simulator tests
  HarmonicArchipelago/Experience/HarmonicArchipelagoGeometryDrawing.swift (agent D) iOS RenderScene
  HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoStillTests.swift (agent D) stills, release and rebuild
docs/api baseline, READMEs, docs/automatedtesting.md, README.md           (lead)
docs/apps/harmonic-archipelago/stills/<runtime>/ha-0X1.png                (lead) evidence written under VC_WRITE_STILLS
```

## Architecture and data flow

```text
HarmonicArchipelagoLevel + ArchipelagoSettings + tick + tier
      │  (read only; tier, tick and settings validated before use)
      ▼
HarmonicArchipelagoSceneCompiler
      │── anchor ÷ u, (x, z, −y) ──▶ MeshShapes.revolution (rock) ┐
      │── keyed star outline turned by the step ──▶ extrusion ──▶ (a, c, −b) ──▶ translate (crown) ┴▶ Mesh.merged
      │── HarmonicArchipelagoField.samples(level, bridge, settings, tick) ──▶ world points ──▶ MeshShapes.strip
      │── stone centres and radii ──▶ Mesh.sphere ──▶ Mesh.merged (one part per bridge with stones)
      │── volume axes and radii ──▶ Mesh.capsule ──▶ Mesh.merged (the storm part)
      │── validate(requireClosed) ──▶ BatchPlanner.plan(budget tier k) ──▶ step down a row or refuse
      ▼
ArchipelagoSceneSnapshot (parts, detailTier, tick, counts, bounds, digest) ◀── ArchipelagoSceneCache (level parts)
      │
      ▼
HarmonicArchipelagoGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<ArchipelagoPartKey> ── DepthMeshPass
Stills test ── ProjectedCoverage (VisualCoreScenes)
```

## Package dependency graph

```text
HarmonicArchipelagoCore ◀── HarmonicArchipelagoScene ◀── HarmonicArchipelagoExperience (iOS: + VisualCoreRendering)
VisualCoreMath ◀── VisualCoreScenes (MeshShapes.strip, ProjectedCoverage) ◀── HarmonicArchipelagoScene
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── HarmonicArchipelagoExperience
```

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `compile` validates tier, then tick, then settings, and throws `.tier`, `.tick` or `.settings` on the first bad
  value, before building any mesh.
- A shared shape error or a failed closure check throws `.mesh(part: "<kind> <index>", reason:)`; no partial snapshot
  is returned.
- A plan above the tier budget steps down one row at a time; past row 3 it throws `.budget(tier:vertices:)`.
- The drawing records `failureReason` on a thrown build or draw, releases every GPU copy and draws only the clear
  colour until the next `setup`.

There is no GLSL boundary in this feature: the shared mesh program draws the parts.

## Context lifecycle and CPU renderer isolation

`PartMeshDrawing` holds one renderer per part key, built in the context that is current when `sync` runs. The
Archipelago drawing records its registry at `setup`, then syncs and draws in `render` with the `SphereFraming` camera of
the snapshot's bounds. It releases everything on `teardown`, on a memory warning and on context loss, and rebuilds from
the CPU snapshot on the next `render`. The CPU snapshot never depends on the GPU: the compiler runs without a context
on the host, and the drawing only reads snapshots.

## Numeric stability

- World points are grid integers times 1 ÷ 16,384, a power of two, so each coordinate is exact in `Double`.
- Walkway samples come from the field's exact integer CORDIC (platform-equal); the strip uses them as given.
- Crown outlines use `cos`/`sin` of 2π m ÷ 2L + 2π · step ÷ steps only; the axis map and the translation add one
  addition per coordinate.
- Spheres and capsules are the shared ones (their digests are already platform-equal).
- Digests hash the meshes' shared `digest` (exact Double bit patterns).

## Fixtures

Deterministic fixtures are the 100 levels of the stored curriculum (`ArchipelagoCurriculum.load()`, digest pinned in
R03-G04-03) and hand-built levels in the scene tests (literal grid integers, as the core tests' fixtures). The pinned
values are 5 scene digests (`PROBE scene-digest <id> <hex>`, "RECORD" until two host runs agree) and the still hashes
printed as `PROBE still <id> <runtime> sha256=<hex>`.

## Pre-mortem: Wave mathematics visual complexity

Six months on, the scene reads as noise: membranes of eight bridges cross in plan view, overtones fold them into
zig-zags, stones and storms of very different sizes clutter the sky, and a tall archipelago leaves the camera so far
away that the crowns' lobes cannot be counted.

- **Mitigations here:** a fixed world scale (one lattice step = 4 world units), so equal walkways look the same in
  every level; membranes much thinner than islands; crowns with at most 10 lobes and a key one and a quarter times
  longer; one colour role per part kind; the camera fits the bounding sphere.
- **Mitigations deferred:** emissive membranes, interference shading and the drift animation (R03-G04-05); a
  highlight of the selected island and its bridges, focus and touch (R03-G04-06).
- **Early warning:** the stills of ha-081 (band 5, the most islands and bridges), committed for review.

## Test plan

| Run | Command | Covers |
|---|---|---|
| `host-strip` | `swift test --package-path Packages/VisualCore --filter MeshShapesStripTests` | the lifted strip |
| `host-scene` | `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoSceneTests` | SC-001 … 005, 007, 008 |
| `sim-27`, `sim-26` | `xcodebuild_package.py … --only-testing HarmonicArchipelagoSceneTests HarmonicArchipelagoExperienceTests` | digests, stills (SC-005, 006) |
| `scenes-27`, `scenes-26` | `xcodebuild_package.py --package Packages/VisualCore … --only-testing VisualCoreScenesTests` | the strip on both runtimes |
| `ci-local`, `baseline-host` | `swift test` of both packages | CI equivalents |
| `api`, `documented-api` | `check_public_api.py`, `check_documented_api.py` | the new public declarations |
| `reference-1`, `reference-2` | `release_check.py --only …` | the reference regression (VisualCore changed) |
| `docs`, `script-tests` | `validate_docs.py`, `test_scripts.py` (alone) | documents, tools |

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, API baseline, docs, stills, ledger | targets, runs, ticks, commits |
| Agent A | `MeshShapes+Strip.swift` + tests | shared membrane strip |
| Agent B | `HarmonicArchipelago/Scene/*.swift` | compiler, snapshot, cache |
| Agent C | `HarmonicArchipelagoSceneTests.swift` | host tests over the curriculum |
| Agent D | drawing + still tests | GL drawing and stills |

Agents draft in isolated scratchpad copies against the contracts. The lead installs, builds, retests, ticks and
commits. Lessons applied from R03-G03-04:
- shape validation welds equal positions, so no two shapes of one merged part may share a point. The crown stands
  0.04 above the rock's top pole, and stones and capsules are separate closed solids (implement amendment I3 there);
- the experience tests run in their own process (amendment I4 there).

## Analysis amendments (2026-12-04, `/speckit-analyze`)

Checked read-only against `Packages/ExperiencesRound03/Package.swift`, the HarmonicArchipelago Core sources, the Prism
Symphony Scene and Experience targets, VisualCoreScenes (`MeshShapes`, `MeshPlacement`, `MeshDigest`, `SphereFraming`,
`BatchPlanner`) and VisualCoreRendering (`PartMeshDrawing`, `RenderHost`).

- **A1** (tasks T-005): the key is vertex 0 of the 2L outline vertices, not an extra one; the test now says so.
- **A2** (research D2 against FR-R03G0404-003): research put a key on any tuned island (more than one mode), the spec
  only on islands with more than one phase step. The key shows the phase step, so the spec wins: a key iff
  steps > 1. Research D2 and T-005 were corrected.
- **A3** (research D2 → tasks): the "duplicate shape" refusal had no task; T-009 and T-010 now carry it.
- **A4** (contract → tasks T-015): `PartMeshDrawing` is generic over a `Hashable & Sendable` key; the drawing uses an
  internal `ArchipelagoPartKey` of kind and index.
- **A5** (second pass): the spec's clarification 2 said "tuned island" for the key; it now says "an island of more
  than one step", and the contract names the "duplicate shape" refusal. No blocker remains.
- **Facts confirmed:** `ArchipelagoSettings(modes:steps:)` holds mode indices; mode numbers are 1 … 8, so crowns
  have 3 … 10 lobes (the pre-mortem's bound); step counts are 1, 4, 8 or 16; `HarmonicArchipelagoField.samples(_:
  bridge:settings:tick:)` returns M + 1 `GridPoint`s with both anchors exact; `HarmonicArchipelagoLevel.hold` is 7;
  `Mesh.capsule(from:to:radius:segments:)` returns a sphere when a = b; `MeshShapes.extrusion` spans −depth/2 …
  +depth/2, so the crown at anchor + 0.08 starts 0.04 above the rock's pole; (a, b, c) → (a, c, −b) has
  determinant +1 and keeps the winding; `RenderFamily.waveMathematics` and `FamilyBudget.round3(_:tier:)` exist;
  `RenderHost.renderOffscreen(width:height:time:)` and `recreateContext()` exist.
- **Game identity and shader signature:** the unique mechanic is tuning standing waves so walkways clear storms
  (R03-G04-01, -02); this gate adds no GLSL. The shader signature (emissive membranes, interference shading) is
  R03-G04-05's and is demanded there. GLSL ES 3.00 of the shared mesh program is unchanged; the drawing is
  `@MainActor`, the compiler pure and `Sendable`; no texture is added.
- **Stale assumptions to verify before execution:** ExperiencesRound03 and VisualCore unchanged since d4cc51f93 apart
  from spec documents (T-001); the scheme name `ExperiencesRound03-Package` and the `sim-27.2` and `sim-26.5`
  destinations resolve (T-016); no curriculum level has two equal stones or volumes (the sweep, T-009).

## Complexity Tracking

None.
