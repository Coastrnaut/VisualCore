# Implementation Plan: R03-G09-04 — Polar Waveglass: procedural geometry scene compiler

**Branch**: `r03-g09-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-11
| **Spec**: [spec.md](spec.md)

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape Phase Prism (R03-G08-04) settled on, and
lifts one helper into VisualCore (research D0).

- **`MeshOutline.polar(radii:samples:from:)`** (VisualCoreScenes, new file `MeshOutline+Polar.swift`): a closed XY
  outline from one radius per equally spaced angle with n samples per segment, the radius moving linearly in angle.
  Harmonic Archipelago's crown adopts it byte-identically.
- **`PolarWaveglassScene`** (pure, host-testable).
  - `PolarWaveglassSceneCompiler.compile(level, setting, tier)` returns a `PolarSceneSnapshot`: frame, disk, rim, one
    part per lens, the gate posts and the shard bands (when the level has shards). Its rim, lens, gate and shard
    records and its judgement are read from `PolarWaveglassRim`.
  - `PolarSceneCache` builds the level-only meshes once per detail row and each lens part once per (row, lens, dials);
    the disk and rim are rebuilt per snapshot.
- **`PolarWaveglassExperience`** (iOS only). `PolarWaveglassGeometryDrawing` is a `RenderScene` over the shared
  `PartMeshDrawing`, framed with `SphereFraming`.

Every other mesh primitive, the merge, validation, digest, row fallback, batch planner, renderer, depth pass, still
encoder and coverage mask are the shared ones.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); no GLSL in this feature (the shared mesh program).
- **Dependencies:**
  - `PolarWaveglassScene` uses:
    - PolarWaveglassCore: `PolarWaveglassLevel` (lenses, gates, shards, base, `fingerprint`), `PolarSetting`,
      `PolarWaveglassRim.radii`/`readout`/`judge`, `PolarWaveglassPuzzle.isBoard`, plus `PolarWaveglassCurriculum`
      in tests.
    - VisualCoreScenes: `Mesh` and its shapes, `MeshOutline.annularSector` and the new `MeshOutline.polar`,
      `SceneMeshBuild`, `SceneRowPlan`, `FamilyBudget`, `SphereFraming` and `MeshBounds`.
    - VisualCoreMath: `Vec2`, `Vec3`, `OrbitCamera`, `StableHash`.
  - `PolarWaveglassExperience` uses the scene target plus VisualCoreRendering, on iOS only: `RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage` and `StillImageEncoder`.
- **Storage:** none. Snapshots are not persisted; stills are written only under `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassSceneTests`;
  `swift test --package-path Packages/VisualCore --filter MeshOutlinePolarTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PolarWaveglassSceneTests
  PolarWaveglassExperienceTests`.
- **Target platforms:** iOS 26+ and a macOS 15 host; the experience target compiles to an empty module on macOS.
- **Performance goals:** one tier-0 compile of the largest curriculum level under 50 ms on the host (printed, not
  asserted); the 800-scene sweep inside the 30 s class limit.
- **Constraints:** the "Wave mathematics" budgets of tiers 0 … 3; no GPU, time or randomness in the compiler; one
  writer per file.
- **Scale:** at most 9 parts and draw calls (≤ 48). The largest scene the rules allow is about 17.5 k vertices at
  tier 0 (research D5); the probe T-R03G0904-002 confirms it before the rows are fixed.
- **Memory budget:** a scene is bounded by its tier's vertex budget. Per row, the cache holds the level meshes and the
  lens parts seen (at most 4 lenses × 6 petals × 4 amplitudes × 24 twists = 2,304 keys, each under 2,000 vertices;
  a session touches a few dozen). The cache keeps at most 256 lens parts per row and drops the oldest past that
  (about 32 MB at 64 bytes per vertex in the worst case; a typical session holds under 1 MB).
- **XcodeGen:** no app target links the experience before X-R03-G09, so `project.yml` is unchanged.
- **Device automation:** none in this feature; device frame time and memory are tagged for the campaign.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: targets inside the experience package only |
| Visuals are code (IV) | pass: every mesh built from the level's numbers; no assets |
| One renderer (IV) | pass: shared `MeshRenderer` and `DepthMeshPass` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: the polar outline lifted and adopted by Harmonic Archipelago (D0) |
| Truth separate from picture | pass: the compiler reads the core and never writes it; fingerprint test |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence only |
| Implementation before devices (V) | pass: no device work |
| Completed work stays completed (X) | pass: Harmonic Archipelago's crown changes byte-identically (digests unchanged) |
| Short tests | pass: one curriculum sweep, one-shot stills, one probe |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/
  Sources/VisualCoreScenes/MeshOutline+Polar.swift                 (agent D) MeshOutline.polar
  Tests/VisualCoreScenesTests/MeshOutlinePolarTests.swift          (agent D) host tests
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) two targets and two test targets
  HarmonicArchipelago/Scene/HarmonicArchipelagoSceneCompiler.swift (lead) crown adopts MeshOutline.polar
  PolarWaveglass/SceneTests/PolarWaveglassSceneProbeTests.swift    (lead) vertex probe (T-002)
  PolarWaveglass/Scene/PolarWaveglassScene.swift                   (agent A) kinds, roles, records, detail, snapshot
  PolarWaveglass/Scene/PolarWaveglassSceneCompiler.swift           (agent A) compile, builders, fallback, cache
  PolarWaveglass/SceneTests/PolarWaveglassSceneTests.swift         (agent B) host and simulator tests
  PolarWaveglass/Experience/PolarWaveglassGeometryDrawing.swift    (agent C) iOS RenderScene
  PolarWaveglass/ExperienceTests/PolarWaveglassStillTests.swift    (agent C) stills, release and rebuild
docs/api/visualcore-public-api.txt, docs/apps/harmonic-archipelago/package-manifest.json (lead)
docs/automatedtesting.md, README.md, Packages/VisualCore/README.md (lead)
docs/apps/polar-waveglass/stills/<runtime>/pw-0X1.png              (lead) evidence under VC_WRITE_STILLS
```

The CI filter of round-three half b already matches `PolarWaveglass`; Harmonic Archipelago runs in half a.

## Architecture and data flow

```text
PolarWaveglassLevel + PolarSetting + tier
      │  (read only; tier and setting validated before use, research D6)
      ▼
PolarWaveglassSceneCompiler
      │── radii / readout / judge ──▶ rim, lens, gate, shard records, judgement ─────────────────▶ records
      │── hub Mesh.sphere + 24 spoke Mesh.capsule marks ──▶ merged ────────────────────────────▶ frame part
      │── MeshOutline.polar(radii ÷ 64, samples n) ──▶ Mesh.extrusion(depth 0.10) ─────────────▶ disk part
      │── the same outline ──▶ Mesh.tube(closed) + Mesh.sphere per crest ──▶ merged ────────────▶ rim part
      │── lens i: centre sphere | lock bevelledBox + pointer capsule + petal and amplitude marks ─▶ lens i
      │── per gate a Mesh.capsule post on its spoke ──▶ merged ─────────────────────────────────▶ gates part
      │── per shard MeshOutline.annularSector ──▶ Mesh.extrusion(0.04).translated ──▶ merged ───▶ shards part
      │── SceneMeshBuild.closed per part ──▶ SceneRowPlan.firstFitting(budget tier k) ──▶ step down or refuse
      ▼
PolarSceneSnapshot (parts, records, detailTier, counts, bounds, digest) ◀── PolarSceneCache
      │
      ▼
PolarWaveglassGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<PolarPartKey> ── DepthMeshPass
Stills test ── ProjectedCoverage (VisualCoreScenes)
```

## Package dependency graph

```text
PolarWaveglassCore ◀── PolarWaveglassScene ◀── PolarWaveglassExperience (iOS: + VisualCoreRendering)
VisualCoreMath ◀── VisualCoreScenes (MeshOutline.polar, SceneRowPlan, ProjectedCoverage) ◀── PolarWaveglassScene
VisualCoreScenes ◀── HarmonicArchipelagoScene (crown adopts MeshOutline.polar)
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── PolarWaveglassExperience
```

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `MeshOutline.polar` throws `.invalidInput` for fewer than 3 radii, a radius that is not finite and positive,
  samples below 1 or a non-finite `from`.
- `compile` validates the tier, then the setting (research D6), and throws `.tier` or `.setting` on the first bad
  value, before building any mesh.
- A shared shape error or a failed closure check throws `.mesh(part: "<kind> <index>", reason:)` through
  `SceneMeshBuild.closed`; no partial snapshot is returned.
- A plan above the tier budget steps down one row at a time; past row 3 it throws `.budget(tier:vertices:)`.
- The drawing records `failureReason` on a thrown build or draw, releases every GPU copy and draws only the clear
  colour until the next `setup`.

There is no GLSL boundary in this feature: the shared mesh program draws the parts.

## Context lifecycle and CPU renderer isolation

`PartMeshDrawing` holds one renderer per part key, built in the context that is current when `sync` runs. At `setup`
the drawing records its registry; in `render` it syncs and draws with the `SphereFraming` camera of the snapshot's
bounds; it releases everything on `teardown`, on a memory warning and on context loss, and rebuilds from the CPU
snapshot on the next `render`. The CPU snapshot never depends on the GPU: the compiler runs without a context on the
host, and the drawing only reads snapshots.

## Numeric stability

Radii are integers divided by 64 (exact). Angles and their `cos`/`sin` come from the shared sampler and
`annularSector` (research D9). Spheres, tubes, capsules, extrusions and bevelled boxes are the shared ones. Records
are the rim's integers; digests hash the meshes' shared `digest` (exact Double bit patterns).

## Fixtures

- The 100 levels of the stored curriculum (`PolarWaveglassCurriculum`, digest pinned in R03-G09-03).
- Hand-built levels in the scene tests: a two-lens level whose lenses cancel (no crest); a plateau at a gate (as
  pw-033's start); a one-radius gate window; two shards on one sector with touching bands; a fixed lens and an
  adjustable one; a `certifiedImpossible` level; the rules maximum (4 lenses, 12 gates, 24 shards, within the core's
  1,000,000-setting cap).
- Pinned values: 5 scene digests (`PROBE scene-digest <id> <hex>`, printed as "RECORD" until two host runs agree);
  still hashes `PROBE still <id> <runtime> sha256=<hex>`; Harmonic Archipelago's existing pinned scene digests
  (unchanged by the adoption).

## Pre-mortem: Wave mathematics visual complexity

Six months on, the disk reads as a blob. Low-amplitude lenses move the rim by 16 radius units (0.25 world) on a disk
of radius 3, so a petal change is invisible; crest beads crowd at petal 6; gate posts hide behind the rim tube;
shards on narrow bands (2 radius units) are slivers.

- **Mitigations here:** the fixed 1/64 scale keeps 16 units at 0.25, four times the tube's radius; crest beads
  (0.08) sit in front of the tube and are at least 15° apart (at most 12 crests); posts stand in front of everything
  at z = 0.14; bands have a minimum radial width of 0.06; lens hubs show every dial by count, direction and shape.
- **Mitigations deferred:** glass, emissive rim, the interference heightfield and per-lens tints are R03-G09-05;
  the selected lens's highlight, focus and touch are R03-G09-06.
- **Early warning:** the stills of pw-081 (band 5) are committed for review.

## Test plan

| Run | Command | Covers |
|---|---|---|
| `baseline` | `git diff --exit-code --stat <HEAD> -- Packages/VisualCore/Sources docs/api Packages/ExperiencesRound03/HarmonicArchipelago` | clean start |
| `host-outline` | `swift test --package-path Packages/VisualCore --filter MeshOutlinePolarTests` | D1 |
| `api`, `documented-api` | `check_public_api.py`; `check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | baseline lines, docs |
| `harmonic-unchanged` | `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelago` | adoption |
| `manifest-harmonic` | `check_package_manifest.py --experience r03-g04.harmonic-archipelago` | manifest |
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassSceneProbeTests` | D5 |
| `host-scene` | `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassSceneTests` | SC-001 … 005, 007, 008 |
| `sim-27`, `sim-26` | `xcodebuild_package.py … --only-testing PolarWaveglassSceneTests PolarWaveglassExperienceTests` | SC-005, 006 |
| `ci-local-a`, `ci-local-b` | the two round-three CI filters | CI halves |
| `reference-1`, `reference-2` | `release_check.py --only` the seven reference steps in two chunks | VisualCore change |
| `docs`, `script-tests`, `catalog` | `validate_docs.py`, `test_scripts.py` (alone), `build_catalog.py --check` (last) | documents, tools |

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, crown adoption, probe, API baseline, manifests, docs, stills, ledger | runs, ticks, commits |
| Agent A | `PolarWaveglass/Scene/*.swift` | compiler, snapshot, cache |
| Agent B | `PolarWaveglassSceneTests.swift` | host tests over the curriculum |
| Agent C | drawing + still tests | GL drawing and stills |
| Agent D | `MeshOutline+Polar.swift`, `MeshOutlinePolarTests.swift` | the shared sampler and its tests |

Agents draft in isolated scratchpad copies against the contracts. The lead installs, builds, retests, ticks and
commits. Lessons applied from R03-G03-04 … R03-G08-04: no two shapes of one merged part share a point (D3); the
experience tests run in their own process; a typed-throws call is caught with a plain `catch`; a new candidate's test
products join `test_scripts`' linked products and `RealCatalogTests` only at its X gate; the API baseline goes with
the source push.

## Complexity Tracking

None.
