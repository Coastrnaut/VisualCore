# Implementation Plan: R03-G08-04 — Phase Prism: procedural geometry scene compiler

**Branch**: `r03-g08-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-10
| **Spec**: [spec.md](spec.md)

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape Bessel Fountain (R03-G07-04) settled on.
It lifts nothing into VisualCore: the copy check found only two-line loops over shared primitives (research D0).

- **`PhasePrismScene`** (pure, host-testable).
  - `PhasePrismSceneCompiler.compile(level, setting, tier)` returns a `PrismSceneSnapshot`. The snapshot holds the
    frame, one part per chamber, one source and one light part per packet, the target rings and the trap cages (when
    the level has traps). Its chamber, light, ring and cage records and its judgement are read from
    `PhasePrismCrystal`.
  - `PrismSceneCache` builds the level-only meshes once per detail row. It builds each chamber once per
    (row, chamber, dial) and each source once per (row, packet, harmonic); light parts are rebuilt per snapshot.
- **`PhasePrismExperience`** (iOS only). `PhasePrismGeometryDrawing` is a `RenderScene` over the shared
  `PartMeshDrawing`, framed with `SphereFraming`.

Every mesh primitive, the merge, validation, digest, row fallback, batch planner, renderer, depth pass, still encoder
and coverage mask are the shared ones (research D0).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); no GLSL in this feature (the shared mesh program).
- **Dependencies:**
  - `PhasePrismScene` uses:
    - PhasePrismCore: `PhasePrismLevel`, `PrismChamber`, `PrismPacket`, `PrismFacet`, `PrismSetting`,
      `PhasePrismCrystal.seenPhase`/`readout`/`judge` and `PhasePrismPuzzle.isBoard`, plus `PrismCurriculum.load()`
      in tests.
    - VisualCoreScenes: `Mesh` and its shapes, `SceneMeshBuild`, `SceneRowPlan`, `FamilyBudget`, `SphereFraming`
      and `MeshBounds`.
    - VisualCoreMath: `Vec3`, `OrbitCamera`, `StableHash` and `OpticsReadout`.
  - `PhasePrismExperience` uses the scene target plus VisualCoreRendering, on iOS only: `RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage` and `StillImageEncoder`.
- **Storage:** none. Snapshots are not persisted; stills are written only under `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismSceneTests`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing PhasePrismSceneTests
  PhasePrismExperienceTests`.
- **Target platforms:** iOS 26+ and a macOS 15 host; the experience target compiles to an empty module on macOS.
- **Performance goals:**
  - One tier-0 compile of the largest curriculum level takes under 50 ms on the host (printed, not asserted).
  - The 800-scene sweep stays inside the 30 s class limit.
- **Constraints:** the "Wave mathematics" budgets of tiers 0 … 3; no GPU, time or randomness in the compiler; one
  writer per file.
- **Scale:** at most 33 parts and draw calls (≤ 48). The largest scene the rules allow is about 61 k vertices at tier
  0 and 19 k at tier 3 (research D5); the probe T-R03G0804-002 confirms this before the rows are fixed.
- **Memory budget:** a scene is bounded by its tier's vertex budget. Per row, the cache holds the level meshes and at
  most 96 chamber parts (24 chambers × 4 dials) and 12 source parts. That is below 100 k vertices, about 6.4 MB at
  64 bytes per vertex in the worst case, and a session touches far fewer.
- **XcodeGen:** no app target links the experience before X-R03-G08, so `project.yml` is unchanged.
- **Device automation:** none in this feature; device frame time and memory are tagged for the campaign.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: targets inside the experience package only |
| Visuals are code (IV) | pass: every mesh built from the level's numbers; no assets |
| One renderer (IV) | pass: shared `MeshRenderer` and `DepthMeshPass` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: shared primitives and helpers; copy check recorded (D0) |
| Truth separate from picture | pass: the compiler reads the core and never writes it; fingerprint test |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence only |
| Implementation before devices (V) | pass: no device work |
| Completed work stays completed (X) | pass: no earlier game's source changes |
| Short tests | pass: one curriculum sweep, one-shot stills, one probe |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/ExperiencesRound03/
  Package.swift                                                    (lead) two targets and two test targets
  PhasePrism/SceneTests/PhasePrismSceneProbeTests.swift            (lead) vertex probe (T-002)
  PhasePrism/Scene/PhasePrismScene.swift                           (agent A) kinds, roles, records, detail, snapshot
  PhasePrism/Scene/PhasePrismSceneCompiler.swift                   (agent A) compile, builders, fallback, cache
  PhasePrism/SceneTests/PhasePrismSceneTests.swift                 (agent B) host and simulator tests
  PhasePrism/Experience/PhasePrismGeometryDrawing.swift            (agent C) iOS RenderScene
  PhasePrism/ExperienceTests/PhasePrismStillTests.swift            (agent C) stills, release and rebuild
docs/automatedtesting.md, README.md, Packages/ExperiencesRound03 docs (lead)
docs/apps/phase-prism/stills/<runtime>/pp-0X1.png                  (lead) evidence under VC_WRITE_STILLS
```

The CI filter of round-three half b already matches `PhasePrism` (the new test targets join it without an edit).

## Architecture and data flow

```text
PhasePrismLevel + PrismSetting + tier
      │  (read only; tier and setting validated before use, research D6)
      ▼
PhasePrismSceneCompiler
      │── seenPhase / readout / judge ──▶ chamber, light, ring, cage records, judgement ─────────▶ records
      │── per lane Mesh.bevelledBox guide at the back plane ──▶ merged ────────────────────────▶ frame part
      │── chamber i: body bevelledBox + arm Mesh.sphere × arm + hub sphere | lock bevelledBox
      │             + pointer Mesh.capsule(dial) ──▶ merged ─────────────────────────────────▶ chamber i
      │── packet p: emitter sphere + harmonic marks × h + collar Mesh.band (adjustable) ───────▶ source p
      │── packet p: Mesh.sphere per lit facet, radius from the numerator (D3) ──▶ merged ───────▶ light p
      │── Mesh.band ring per target bead ──▶ merged ───────────────────────────────────────────▶ rings part
      │── four Mesh.capsule bars per trap ──▶ merged ──────────────────────────────────────────▶ cages part
      │── SceneMeshBuild.closed per part ──▶ SceneRowPlan.firstFitting(budget tier k) ──▶ step down or refuse
      ▼
PrismSceneSnapshot (parts, records, detailTier, counts, bounds, digest) ◀── PrismSceneCache
      │
      ▼
PhasePrismGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<PrismPartKey> ── DepthMeshPass
Stills test ── ProjectedCoverage (VisualCoreScenes)
```

## Package dependency graph

```text
PhasePrismCore ◀── PhasePrismScene ◀── PhasePrismExperience (iOS: + VisualCoreRendering)
VisualCoreMath ◀── VisualCoreScenes (SceneRowPlan, ProjectedCoverage) ◀── PhasePrismScene
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── PhasePrismExperience
```

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `compile` validates the tier, then the setting (research D6), and throws `.tier` or `.setting` on the first bad
  value, before building any mesh.
- A shared shape error or a failed closure check throws `.mesh(part: "<kind> <index>", reason:)` through
  `SceneMeshBuild.closed`; no partial snapshot is returned.
- `lightRadius` is never called for a dark facet (the compiler skips n = 0); every other size is a fixed positive
  constant, so a shape throw is a defect reported as `.mesh`.
- A plan above the tier budget steps down one row at a time (`SceneRowPlan.firstFitting`); past row 3 it throws
  `.budget(tier:vertices:)`.
- The drawing records `failureReason` on a thrown build or draw, releases every GPU copy and draws only the clear
  colour until the next `setup`.

There is no GLSL boundary in this feature: the shared mesh program draws the parts.

## Context lifecycle and CPU renderer isolation

`PartMeshDrawing` holds one renderer per part key, built in the context that is current when `sync` runs.

- At `setup` the drawing records its registry. In `render` it syncs and draws with the `SphereFraming` camera of the
  snapshot's bounds.
- It releases everything on `teardown`, on a memory warning and on context loss, and rebuilds from the CPU snapshot
  on the next `render`.
- The CPU snapshot never depends on the GPU: the compiler runs without a context on the host, and the drawing only
  reads snapshots.

## Numeric stability

- Positions are integer indices times fixed decimal constants, with one subtraction and one multiplication per
  coordinate (research D1).
- The light radius uses an IEEE square root and a division by 2^k, both correctly rounded (research D3).
- Pointer directions are the four axis vectors, with no trigonometry.
- Spheres, bands, capsules and bevelled boxes are the shared ones, whose digests are already platform-equal.
- Records are the crystal's integers; digests hash the meshes' shared `digest` (exact Double bit patterns).

## Fixtures

The deterministic fixtures are:

- The 100 levels of the stored curriculum (`PrismCurriculum.load()`, digest pinned in R03-G08-03).
- Hand-built levels in the scene tests (literal chambers, packets and traps, like the core tests' fixtures):
  - a chamber of arm 0 and one of arm 3;
  - a fixed chamber and an adjustable one;
  - a three-packet level with two packets lighting one facet;
  - a dim facet of intensity 1/64 (analysis A1);
  - a `certifiedImpossible` level;
  - the rules maximum (6 lanes, 8 layers, 24 chambers, 3 packets with 8 beads each, 12 traps).

The pinned values are:

- 5 scene digests (`PROBE scene-digest <id> <hex>`), printed as "RECORD" until two host runs agree.
- The still hashes, printed as `PROBE still <id> <runtime> sha256=<hex>`.

## Pre-mortem: Wave mathematics visual complexity

Six months on, the crystal reads as a pile of balls. Three packets' light beads overlap in depth from the default
camera, so the player cannot tell whose light is where. Rings vanish behind full beads, cages read as a fence, and the
chambers' pointers point into the screen because the camera looks down the depth axis.

- **Mitigations here:**
  - Packets sit 0.44 apart in depth and the camera's authored yaw and pitch show depth.
  - Light size grows with the square root of intensity, so half light is visibly smaller than full.
  - Rings are wider than any bead and horizontal, so they show above and below the bead.
  - Cages have four thin bars, distinct from rings.
  - Pointers lie in the front plane (up, right, down, left).
  - Chamber kinds differ in shape (a sphere hub or a lock cube), and arm lengths in mark counts.
- **Mitigations deferred:**
  - Emissive light, an interference glow along facets and per-packet tints are R03-G08-05.
  - The selected chamber's highlight, focus and touch are R03-G08-06.
- **Early warning:** the stills of pp-081 (band 5: 6 lanes, two packets, six traps) are committed for review.

## Test plan

| Run | Command | Covers |
|---|---|---|
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismSceneProbeTests` | vertex estimate (D5) |
| `host-scene` | `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismSceneTests` | SC-001 … 005, 007, 008 |
| `sim-27`, `sim-26` | `xcodebuild_package.py … --only-testing PhasePrismSceneTests PhasePrismExperienceTests` | digests, stills (SC-005, 006) |
| `ci-local-b` | `swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelix\|PrismSymphony\|RippleClockwork\|PhasePrism'` | CI half b |
| `docs`, `script-tests` | `validate_docs.py`, `test_scripts.py` (alone) | documents, tools |

No VisualCore source changes, so there is no API baseline, no VisualCore host run and no reference regression for
this gate (research D0). The X gate runs them.

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, probe, docs, stills, ledger | targets, runs, ticks, commits |
| Agent A | `PhasePrism/Scene/*.swift` | compiler, snapshot, cache |
| Agent B | `PhasePrismSceneTests.swift` | host tests over the curriculum |
| Agent C | drawing + still tests | GL drawing and stills |

Agents draft in isolated scratchpad copies against the contracts. The lead installs, builds, retests, ticks and
commits. Lessons applied from R03-G03-04 … R03-G07-04:

- Shape validation welds equal positions, so no two shapes of one merged part may share a point (research D1).
- The experience tests run in their own process, and stills are written only from a run without `VC_WRITE_*`
  reloads.
- A typed-throws call is caught with a plain `catch`.

## Complexity Tracking

None.

## Amendments after analysis (2026-12-10)

- A1: the dim-facet fixture is 1/64, the dimmest facet a seeded search found; 1/4^8 cannot be reached by unit
  quarter-turn chambers (analysis.md).
- A3: the probe prints every curriculum scene's vertex count and names the largest one; the compile-time probe uses it.
