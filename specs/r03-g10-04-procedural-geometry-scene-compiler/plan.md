# Implementation Plan: R03-G10-04 — Standing Wave Garden: procedural geometry scene compiler

**Branch**: `r03-g10-04-procedural-geometry-scene-compiler` (spec directory only; work on `main`) | **Date**: 2026-12-25
| **Spec**: [spec.md](spec.md)

## Summary

The feature adds two targets to `Packages/ExperiencesRound03` in the shape Polar Waveglass (R03-G09-04) settled on,
lifts two helpers into VisualCore (research D0) and adds one public function to the garden's Core (research D1).

- **`MinimumSpan.widened(low:high:minimumLength:)`** and **`Mesh.dialMark(at:adjustable:…)`** (VisualCoreScenes, new
  files `MinimumSpan.swift` and `MeshPlacement+DialMark.swift`): the span widened about its middle and the
  sphere-or-locked-cube dial mark. Polar Waveglass adopts both bit-identically.
- **`StandingWaveGardenField.profile(_:)`** (garden Core): the rule height at every position of a bed.
- **`StandingWaveGardenScene`** (pure, host-testable).
  - `StandingWaveGardenSceneCompiler.compile(level, setting, tier)` returns a `GardenSceneSnapshot`: frame, one
    membrane per bed, one part per wall, the seeds, the sockets and the thorns (when the level has thorns). Its bed,
    wall, seed and thorn records and its judgement are read from `StandingWaveGardenField`.
  - `GardenSceneCache` builds the level-only meshes once per detail row, each membrane once per (row, bed, bounds,
    mode) and each wall once per (row, wall, position); the seeds part is rebuilt per snapshot.
- **`StandingWaveGardenExperience`** (iOS only). `StandingWaveGardenGeometryDrawing` is a `RenderScene` over the
  shared `PartMeshDrawing`, framed with `SphereFraming`.

Every other mesh primitive, the merge, validation, digest, row fallback, batch planner, renderer, depth pass, still
encoder and coverage mask are the shared ones.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency); no GLSL in this feature (the shared mesh program).
- **Dependencies:**
  - `StandingWaveGardenScene` uses:
    - StandingWaveGardenCore: `StandingWaveGardenLevel` (walls, beds, seeds, thorns, width, `fingerprint`),
      `GardenSetting`, `StandingWaveGardenField.readout`/`judge`/`beds` and the new `profile`,
      `StandingWaveGardenPuzzle.isBoard`, plus `StandingWaveGardenCurriculum` in tests.
    - VisualCoreScenes: `Mesh` and its shapes (`strip`, `sphere`, `capsule`, `bevelledBox`), the new `MinimumSpan`
      and `Mesh.dialMark`, `SceneMeshBuild`, `SceneRowPlan`, `FamilyBudget`, `SphereFraming` and `MeshBounds`.
    - VisualCoreMath: `Vec3`, `OrbitCamera`, `StableHash`.
  - `StandingWaveGardenExperience` uses the scene target plus VisualCoreRendering, on iOS only: `RenderScene`,
    `PartMeshDrawing`, `RenderHost`, `StillImage` and `StillImageEncoder`.
- **Storage:** none. Snapshots are not persisted; stills are written only under `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenSceneTests`;
  `swift test --package-path Packages/VisualCore --filter 'MinimumSpanTests|MeshDialMarkTests'`.
- **Simulator testing:** `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing StandingWaveGardenSceneTests
  StandingWaveGardenExperienceTests`.
- **Target platforms:** iOS 26+ and a macOS 15 host; the experience target compiles to an empty module on macOS.
- **Performance goals:** one tier-0 compile of the largest curriculum level under 50 ms on the host (printed, not
  asserted, 19.4 ms in release); the 800-scene sweep shared by the scene class, measured at 38.7–40.0 s on the host
  (51–56 s on the simulators) and bounded by the 540 s run limit (CI group c 328 s locally).
- **Constraints:** the "Wave mathematics" budgets of tiers 0 … 3; no GPU, time or randomness in the compiler; one
  writer per file.
- **Scale:** at most 13 parts and draw calls (≤ 48). The largest scene the rules allow is about 19.5 k vertices at
  tier 0 (research D5); the probe T-R03G1004-002 confirms it before the rows are fixed.
- **Memory budget:** a scene is bounded by its tier's vertex budget. Per row, the cache holds the level meshes and the
  membrane and wall parts seen (a membrane is at most (97 + 2) · 13 ≈ 1,300 vertices plus 6 marks, a wall under 200);
  at most 256 such parts per row, the oldest dropped first (under 32 MB at 64 bytes per vertex in the worst case; a
  typical session holds under 1 MB).
- **XcodeGen:** no app target links the experience before X-R03-G10, so `project.yml` is unchanged.
- **Device automation:** none in this feature; device frame time and memory are tagged for the campaign.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: targets inside the experience package only |
| Visuals are code (IV) | pass: every mesh built from the level's numbers; no assets |
| One renderer (IV) | pass: shared `MeshRenderer` and `DepthMeshPass` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: span and dial mark lifted and adopted by Polar Waveglass (D0); the profile in the Core (D1) |
| Truth separate from picture | pass: the compiler reads the core and never writes it; fingerprint test |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence only |
| Implementation before devices (V) | pass: no device work |
| Completed work stays completed (X) | pass: Polar Waveglass changes bit-identically (digests unchanged); the garden Core only gains a function |
| Short tests | pass: one curriculum sweep, one-shot stills, one probe |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/
  Sources/VisualCoreScenes/MinimumSpan.swift                          (agent D) MinimumSpan.widened
  Sources/VisualCoreScenes/MeshPlacement+DialMark.swift               (agent D) Mesh.dialMark
  Tests/VisualCoreScenesTests/MinimumSpanTests.swift                  (agent D) host tests
  Tests/VisualCoreScenesTests/MeshDialMarkTests.swift                 (agent D) host tests
Packages/ExperiencesRound03/
  Package.swift                                                       (lead) two targets and two test targets
  PolarWaveglass/Scene/PolarWaveglassSceneCompiler.swift              (lead) adopts MinimumSpan and Mesh.dialMark
  StandingWaveGarden/Core/StandingWaveGardenField.swift               (lead) profile(_:)
  StandingWaveGarden/CoreTests/StandingWaveGardenFieldTests.swift     (lead) profile equals the readout
  StandingWaveGarden/SceneTests/StandingWaveGardenSceneProbeTests.swift (lead) vertex probe (T-002)
  StandingWaveGarden/Scene/StandingWaveGardenScene.swift              (agent A) kinds, roles, records, detail, snapshot
  StandingWaveGarden/Scene/StandingWaveGardenSceneCompiler.swift      (agent A) compile, builders, fallback, cache
  StandingWaveGarden/SceneTests/StandingWaveGardenSceneTests.swift    (agent B) host and simulator tests
  StandingWaveGarden/Experience/StandingWaveGardenGeometryDrawing.swift (agent C) iOS RenderScene
  StandingWaveGarden/ExperienceTests/StandingWaveGardenStillTests.swift (agent C) stills, release and rebuild
docs/api/visualcore-public-api.txt, docs/apps/polar-waveglass/package-manifest.json (lead)
docs/automatedtesting.md, README.md, Packages/VisualCore/README.md (lead)
docs/apps/standing-wave-garden/stills/<runtime>/swg-0X1.png           (lead) evidence under VC_WRITE_STILLS
```

The CI filter of round-three group c already matches `StandingWaveGarden` and `PolarWaveglass`. The garden has no
package manifest yet (it is not packaged before its X gate); Polar Waveglass's is rewritten with `--write`.

## Architecture and data flow

```text
StandingWaveGardenLevel + GardenSetting + tier
      │  (read only; tier and setting validated before use, research D6)
      ▼
StandingWaveGardenSceneCompiler
      │── readout / judge ──▶ bed, wall, seed, thorn records, judgement ──────────────────────────▶ records
      │── 2 end bevelledBoxes + ground capsule + Mesh.sphere per allowed wall position ──▶ merged ─▶ frame part
      │── bed b: Mesh.strip(profile(bed) → world) + Mesh.dialMark × mode ──▶ merged ───────────────▶ membrane b
      │── wall w: Mesh.capsule post | locked Mesh.bevelledBox ────────────────────────────────────▶ wall w
      │── per seed Mesh.sphere bead (+ Mesh.capsule rise when h ≠ 0) ──▶ merged ─────────────────▶ seeds part
      │── per seed MinimumSpan ──▶ Mesh.capsule post ──▶ merged ─────────────────────────────────▶ sockets part
      │── per thorn MinimumSpan ──▶ Mesh.bevelledBox.translated ──▶ merged ──────────────────────▶ thorns part
      │── SceneMeshBuild.closed per part ──▶ SceneRowPlan.firstFitting(budget tier k) ──▶ step down or refuse
      ▼
GardenSceneSnapshot (parts, records, detailTier, counts, bounds, digest) ◀── GardenSceneCache
      │
      ▼
StandingWaveGardenGeometryDrawing (iOS RenderScene) ── PartMeshDrawing<GardenPartKey> ── DepthMeshPass
Stills test ── ProjectedCoverage (VisualCoreScenes)
```

## Package dependency graph

```text
StandingWaveGardenCore ◀── StandingWaveGardenScene ◀── StandingWaveGardenExperience (iOS: + VisualCoreRendering)
VisualCoreMath ◀── VisualCoreScenes (MinimumSpan, Mesh.dialMark, SceneRowPlan, ProjectedCoverage)
VisualCoreScenes ◀── StandingWaveGardenScene
VisualCoreScenes ◀── PolarWaveglassScene (adopts MinimumSpan and Mesh.dialMark)
VisualCoreScenes ◀── VisualCoreRendering (PartMeshDrawing) ◀── StandingWaveGardenExperience
```

## Swift boundary and fail-closed paths

The precise public API is in [contracts/scene.md](contracts/scene.md). Fail-closed paths:

- `MinimumSpan.widened` never throws: non-finite inputs return the non-finite range they give (callers pass finite
  values; documented), a reversed pair is swapped, a negative minimum counts as 0.
- `Mesh.dialMark` throws the shared builders' `.invalidInput` or `.budget`.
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

Positions are integers over 8 or 32 (exact) plus decimal constants (research D9). Strips, spheres, capsules and
bevelled boxes are the shared ones. Records are the field's integers; digests hash the meshes' shared `digest`
(exact Double bit patterns).

## Fixtures

- The 100 levels of the stored curriculum (`StandingWaveGardenCurriculum`, digest `1f954616…` pinned in R03-G10-03).
- Hand-built levels in the scene tests: a seed on a wall (height 0, no rise); a seed at a node of its bed; a seed of
  negative height with a thorn below the ground line; a one-height socket and a one-height thorn; two thorns on one
  seed with touching bands; a fixed wall and bed beside adjustable ones; a `certifiedImpossible` level; the rules
  maximum (width 96, 4 walls of 8 allowed positions, 5 beds at mode 6 of which 3 adjustable over 6 modes: 8⁴ · 6³ =
  884,736 settings, inside the Core's 1,000,000 cap; 12 seeds, 12 thorns).
- Pinned values: 5 scene digests (`PROBE scene-digest <id> <hex>`, printed as "RECORD" until two host runs agree);
  still hashes `PROBE still <id> <runtime> sha256=<hex>`; Polar Waveglass's existing pinned digests (unchanged by the
  adoption).

## Pre-mortem: Wave mathematics visual complexity

Six months on, the garden reads as a scribble. A width-96 garden is 12 world units wide and at most 4 tall, so the
framing sphere shrinks each membrane to a thin line; low-amplitude beds (A = 1, heights ≤ 16 → 0.5 world) barely
ripple; mode-6 beds of length 2 … 4 alias into zigzags; sockets behind the membrane hide behind its 0.40-wide ribbon;
seeds crowd when neighbouring cells both hold one.

- **Mitigations here:** the separate height scale (1/32 against 1/8 per cell) makes a height step of 16 half a world
  unit, four times a cell; every cell point is exact, so a zigzag is the true rule, not aliasing; sockets stand at
  z = −0.30 and seeds at z = +0.30, outside the ribbon (±0.20); beads (0.05) are smaller than half a cell (0.0625).
- **Mitigations deferred:** emissive crest lines, the interference heightfield and per-bed tints are R03-G10-05; the
  camera that follows the selected bed and touch are R03-G10-06.
- **Early warning:** the stills of swg-081 (band 4) are committed for review.

## Test plan

| Run | Command | Covers |
|---|---|---|
| `baseline` | `git diff --exit-code --stat <HEAD> -- Packages/VisualCore/Sources docs/api Packages/ExperiencesRound03/PolarWaveglass` | clean start |
| `host-shared` | `swift test --package-path Packages/VisualCore --filter 'MinimumSpanTests\|MeshDialMarkTests'` | D0 |
| `api`, `documented-api` | `check_public_api.py`; `check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes` | baseline lines, docs |
| `polar-unchanged` | `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglass` | adoption |
| `manifest-polar` | `check_package_manifest.py --experience r03-g09.polar-waveglass` | manifest |
| `host-core` | `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests` | D1 |
| `probe` | `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenSceneProbeTests` | D5 |
| `host-scene` | `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenSceneTests` | SC-001 … 005, 007, 008 |
| `sim-27`, `sim-26` | `xcodebuild_package.py … --only-testing StandingWaveGardenSceneTests StandingWaveGardenExperienceTests` | SC-005, 006 |
| `ci-mirror-c` | the round-three group c CI filter | CI group |
| `reference-1`, `reference-2` | `release_check.py --only` the seven reference steps in two chunks | VisualCore change |
| `docs`, `script-tests-a/b/c`, `catalog` | `validate_docs.py`, `test_scripts.py` (alone, three parts), `build_catalog.py --check` (last) | documents, tools |

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, Polar adoption, Core profile and its test, probe, API baseline, manifest, docs, stills, ledger | runs, ticks, commits |
| Agent A | `StandingWaveGarden/Scene/*.swift` | compiler, snapshot, cache |
| Agent B | `StandingWaveGardenSceneTests.swift` | host tests over the curriculum |
| Agent C | drawing + still tests | GL drawing and stills |
| Agent D | `MinimumSpan.swift`, `MeshPlacement+DialMark.swift` and their tests | the shared helpers and their tests |

Agents draft in isolated scratchpad copies against the contracts. The lead installs, builds, retests, ticks and
commits. Lessons applied from R03-G03-04 … R03-G09-04: no two shapes of one merged part share a point (D3); the
experience tests run in their own process; a typed-throws call is caught with a plain `catch`; a new candidate's test
products join `test_scripts`' linked products and `RealCatalogTests` only at its X gate; the API baseline goes with
the source push; editing a packaged game's file rewrites its package manifest in the same commit.

## Complexity Tracking

None.
