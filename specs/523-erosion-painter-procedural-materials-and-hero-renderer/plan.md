# Implementation Plan: R02-G23-03 — Erosion Painter: procedural materials and hero renderer

**Branch**: `523-erosion-painter-procedural-materials-and-hero-renderer` (spec directory only; work on `main`) |
**Date**: 2026-11-28 | **Spec**: [spec.md](spec.md)

## Summary

Give Erosion Painter its experience on the pattern of feature 513: an adapter (`ErosionPainterExperienceCore`) over
the kernel and the certified catalog, an immutable scene snapshot with a shown epoch, the terrain geometry (procedural
sky, bedrock plate, a heightfield of mesa tops tessellated by tier with bevelled rims or vertical walls, the outer
skirt, sediment stipple, basin hatching, canyon outlines, chevrons and ghost profiles, ridge crests and guard lines,
draped water streaks with pools, outlet notches, cloud volumes with rain streaks, weather particles, the ledger gauge,
pips and actions bars) with a CPU projection reference and palette, GLSL ES 3.00 programs with materials in the uv
stream, three quality tiers, a fallback, a scenario manifest, an iOS-only experience target (experience, presenter with
frame probes and tier log, terrain scene, minimal control panel) and the candidate registration in the one app.
Research: [research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6, GLSL ES 3.00 (strings in Swift sources). **Primary dependencies**: VisualCoreSimulation,
VisualCoreMath, VisualCoreScenes (`MeshBuilder`, `Mesh`), VisualCoreExperience, VisualCoreDiagnostics and
VisualCorePersistence in the Core; VisualCoreRendering (`ShaderMeshRenderer`, `MeshRenderer`), VisualCoreExperienceHost
and VisualCoreUI in the Experience, as `MyceliumArchitectCore` and `MyceliumArchitectExperience` gained them at feature
513 (without the audio products, which came at R02-G22-06). No second renderer, no new VisualCore API. **Package**:
`ErosionPainterCore` gains VisualCoreScenes, VisualCoreExperience, VisualCoreDiagnostics and VisualCorePersistence; its
tests gain VisualCoreScenes, VisualCoreExperience and VisualCoreDiagnostics; the package gains
`ErosionPainterExperience` (path `ErosionPainter/Experience`), `ErosionPainterExperienceTests` (path
`ErosionPainter/ExperienceTests`) and the `ErosionPainterExperience` library product; rendering dependencies carry
`condition: .when(platforms: [.iOS])` and experience sources sit in `#if os(iOS)`, so the Cores still run on the host.
The kernel's source scans (feature 521's invariant tests reading `Core/`, feature 522's generator test reading
`Core/Content/`) must keep reading only the kernel's files: the presentation sources (adapter, snapshot, geometry,
shaders, scenarios) go into a new `Core/Presentation/` folder; both scans list a single directory without recursion
(spec clarifications, checked 2026-11-28), so they keep reading only the kernel's files (research R2). **App**:
`project.yml` adds the two products; the registry registers the candidate (`ExperienceRegistry.candidates` gains
`erosionPainter`, opening seed 0, examples none at schema 1, the scenario manifest in debug and automation builds);
`Catalog/registrations.json` gains the entry; `build_catalog.py` regenerates the catalog and the VisualCore test
fixtures; `RealCatalogTests` lists the new registration; `AppModelTests` switches its synthetic unregistered candidate
to `r02-g24.crystal-quarry`; `scripts/test_scripts.py` lists the two products; `xcodegen generate` after the
`project.yml` change. CI's round02 host filter (`round02-host-tests` half b) already names `ErosionPainter`; no workflow
edit. **Seeds**: level (seed mod 100) + 1 through the certified-candidate table; tests use seed 2_523 (fixtures and the
200 seeded snapshots), 2_528 for the neighbouring draws, and catalog levels 1, 21, 41, 61, 81. **Exact to float**: the
snapshot keeps the kernel's integer heights, drains, flow, eroded, deposited, exported and ledger; drawn positions come
from one fit rule (s = 1.9 / max(W, H)) and one height rule (z(h) = 0.02 + 0.02 · min(h − floor, 64)); no rule is
evaluated on Doubles and nothing is re-simulated. **Testing**: host `swift test --package-path
Packages/ExperiencesRound02 --filter ErosionPainter`; simulator `xcodebuild_package.py … --destination sim-27.2 --action
test --only-testing ErosionPainterExperienceTests`; the app unit tests; regression; script tests alone; audits wait for
devices. **Performance**: the 16 × 16 extreme (every cell streaming, 14 clouds, 32 canyon cells) estimates about 32,000
board-mesh vertices at level-0 (4 × 4 sub-quads per top, draped streak halves, 16-segment pools and domes), 14,000 at
level-1 and 10,000 at level-2 against the limits 48,000, 24,000 and 12,000; the glow mesh stays under 2,000; draw calls
2, 2 and 1. Geometry is rebuilt only when the arrangement, the report, the shown epoch, the stage, the failure, the
actions left, the tier, the aspect or the fallback change; dashes, falling rain, weather and sky drift move by a uniform
time only. Device budgets are `{device}` tasks. **Shader limits**: at most 16 vec4 uniforms per program (board: `u_mvp`,
`u_time`, `u_motion`, `u_won` = 7 slots; glow: `u_mvp`, `u_glowGain`, `u_glowLimit`, `u_won` = 7); no texture samplers;
constant-bounded loops; fixed hash; the sunset light direction (−0.6, 0.3, 0.75) is a shader constant. **Constraints**:
additive; denylisted names avoided; no `import MetalKit` text; scenarios only under `#if DEBUG ||
VISUALCORE_AUTOMATION`; the presenter declares frame probes and quality levels equal to the Core's `qualityTiers`;
snapshot schema 1; the shown epoch is never in the digest. **Prerequisite**: R02-G23-02 recorded.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven Renderer Only | PASS — the shared GL ES → ANGLE → Metal path via `ShaderMeshRenderer`. |
| II App-Neutral Public API | PASS — game geometry and shaders stay in the package; no VisualCore API change. |
| II-a Preserve the Reference and Prove It | PASS — reference regression in two chunks. |
| III Explicit GPU Lifecycle and Thread Ownership | PASS — shared renderer owns GL objects; established lifecycle. |
| IV Host-Testable Domain Logic, Test-First | PASS — adapter, snapshot, geometry, CPU reference host-tested. |
| V Implementation Before Devices | PASS — frame-time and thermal budgets are `{device}` tasks. |
| VI Evidence Over Assertion | PASS — run-check records. |
| VII Native, Accessible UI | PASS — labelled panel; non-colour twins; Reduce Motion, Reduce Flashing. |
| VIII Public Apple APIs, Privacy | PASS — no network, no telemetry. |
| IX Bounded Untrusted Input | PASS — declared ranges; schema 1 restored through the kernel's replay. |
| X Licensing and Provenance | PASS — original code; no assets. |
| XI One App | PASS — a candidate registration in the one app. |
| XII One Purchase, No Advertising | PASS — free tier. |
| XIII Code-Driven Visuals | PASS — generated meshes and shaders only; the sky computed per fragment. |

Lifecycle (III): prepare, resize, memory warning, teardown. Ranges (IX): column and row 0 … 15, epoch 0 … 32. Accessible
UI (VII): no lightning or flash at any tier. Post-design re-check: PASS.

## Project Structure

`EP` = `Packages/ExperiencesRound02/ErosionPainter`; owners in brackets.

```text
Packages/ExperiencesRound02/Package.swift      edit  deps, Experience target, tests, product   [lead]
EP/Core/Presentation/ErosionPainterExperienceCore.swift    new  adapter                         [lead]
EP/Core/Presentation/ErosionPainterSceneSnapshot.swift     new  snapshot, palette, tiers        [lead]
EP/Core/Presentation/ErosionPainterSceneGeometry.swift     new  fit, camera, meshes, materials,
                                                                CPU reference                   [agent A]
EP/Core/Presentation/ErosionPainterShaders.swift           new  GLSL sources, material table    [agent B]
EP/Core/Presentation/ErosionPainterScenarios.swift         new  scenario helpers                [lead]
EP/scenario-manifest.json                                  new                                  [lead]
EP/CoreTests/ErosionPainterExperienceCoreTests.swift       new  adapter, snapshot, epoch, purity [lead]
EP/CoreTests/ErosionPainterSceneGeometryTests.swift        new  bounds, order, limits, reference [agent A]
EP/CoreTests/ErosionPainterShaderSourceTests.swift         new  uniforms, palette, loops, codes [agent B]
EP/Experience/ErosionPainterExperience.swift               new  factory                         [agent C]
EP/Experience/ErosionPainterPresenter.swift                new  probes, tiers, fallback         [agent C]
EP/Experience/ErosionPainterBoardScene.swift               new  terrain scene                   [agent C]
EP/Experience/ErosionPainterControls.swift                 new  minimal labelled panel          [agent C]
EP/ExperienceTests/ErosionPainterRenderTests.swift         new  simulator frame checks          [agent C]
EP/ExperienceTests/ErosionPainterTestSupport.swift         new  as feature 513                  [agent C]
EP/ExperienceTests/ErosionPainterFallbackTests.swift       new  as feature 513                  [agent C]
EP/ExperienceTests/ErosionPainterTierTests.swift           new  as feature 513                  [agent C]
EP/ExperienceTests/ErosionPainterExperienceIdentityTests.swift  new  as feature 513             [agent C]
Catalog/registrations.json, Catalog/experiences.json        edit  entry, rebuilt catalog        [lead]
Packages/VisualCore/Tests/VisualCoreExperienceTests/Fixtures/Catalog/*   edit  rebuilt fixtures [lead]
Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift  edit  lists entry  [lead]
project.yml                                                 edit  links the two products        [lead]
Apps/VisualCore/App/ExperienceRegistry.swift                edit  candidate erosionPainter      [lead]
Apps/VisualCore/Tests/Unit/AppModelTests.swift              edit  r02-g24.crystal-quarry        [lead]
scripts/test_scripts.py                                     edit  the two products              [lead]
docs/architecture/erosion-painter.md                        edit                                [lead]
Packages/ExperiencesRound02/README.md, docs/automatedtesting.md, README.md   edit               [lead]
```

The kernel sources in `EP/Core/` and `EP/Core/Content/` and the existing `CoreTests` files are not edited
(FR-R02G2303-009). `.github/workflows/ci.yml` is not edited: half b of `round02-host-tests` already filters
`ErosionPainter`.

## Dependency graph

```text
R02-G23-02 recorded ─► baselines ─► Package.swift (lead)
  ├─► SceneSnapshot (palette, tiers) ─► ExperienceCore ─► Scenarios + manifest (lead)
  │        ├─► SceneGeometry + tests (agent A) ─┐
  │        └─► Shaders + tests (agent B) ───────┤
  │                                             ▼
  │                  Experience target + simulator frame checks (agent C)
  └─► registration (registrations.json, catalog, registry, AppModelTests, project.yml) (lead)
                                                ▼
        app unit tests ─► docs ─► round02 chunks, rendering, reference, script tests
```

**Migration**: none (snapshot schema 1 is new; no kernel type changes). **Rollback**: revert the feature's commits; the
candidate stays unavailable, so removing it touches no player; the kernel and catalog of R02-G23-01 and -02 are
untouched.

## Implementation order

1. Baselines after R02-G23-02 is recorded. 2. Package, snapshot, palette, tiers, adapter, scenarios, manifest and their
host tests (lead). 3. Geometry and CPU reference (agent A) and shaders (agent B) in parallel. 4. Experience target and
simulator frame checks (agent C). 5. Registration in the one app (lead), app unit tests. 6. Docs, chunks, chain,
reference, script tests. 7. Converge.

## Parallel work

At most three agents beside the lead, one writer per file: agent A owns `ErosionPainterSceneGeometry.swift` and its
tests; agent B owns `ErosionPainterShaders.swift` and its tests; agent C owns the five Experience and ExperienceTests
files once A and B have handed over. Shared files (`Package.swift`, the snapshot, the adapter, the registration files,
docs) stay with the lead. The material table exists twice (geometry `ErosionPainterMaterial`, shaders
`ErosionPainterShaderMaterial`) so A and B never share a file; a shader-source test pins the two equal, and another pins
the shader palette constants equal to `ErosionPainterPalette`. Agents do not build the app, commit or push; the lead
retests every agent result before a task is ticked.

## Complexity Tracking

None.
