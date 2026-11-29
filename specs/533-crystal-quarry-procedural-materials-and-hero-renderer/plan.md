# Implementation Plan: R02-G24-03 — Crystal Quarry: procedural materials and hero renderer

**Branch**: `533-crystal-quarry-procedural-materials-and-hero-renderer` (spec directory only; work on `main`) |
**Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Give Crystal Quarry its experience on the pattern of feature 523: an adapter (`CrystalQuarryExperienceCore`) over the
kernel and the certified catalog, an immutable scene snapshot with a lift fraction, the slab geometry (procedural
backdrop, quarry floor, the lattice cross-section extruded into a block of pieces with bevelled front and top edges by
tier, slate and bedrock faces, chunk-edge lines, zigzag fracture lines and parting grooves, seam ribbons with critical
cores, star, ringed and round gems, dashed plane lines, ghost and raised lifted pieces with outlines, sparkle and dust,
the energy gauge, pips and actions bars) with a CPU projection reference and palette, GLSL ES 3.00 programs with
materials in the uv stream, three quality tiers, a fallback, a scenario manifest, an iOS-only experience target
(experience, presenter with frame probes and tier log, slab scene, minimal control panel) and the candidate
registration in the one app. Research: [research.md](research.md). Data: [data-model.md](data-model.md). API:
[contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6, GLSL ES 3.00 (strings in Swift sources). **Primary dependencies**: VisualCoreSimulation,
VisualCoreMath, VisualCoreScenes (`MeshBuilder`, `Mesh`), VisualCoreExperience, VisualCoreDiagnostics and
VisualCorePersistence in the Core; VisualCoreRendering (`ShaderMeshRenderer`, `MeshRenderer`), VisualCoreExperienceHost
and VisualCoreUI in the Experience, as `ErosionPainterCore` and `ErosionPainterExperience` gained them at feature 523
(without the audio products, which came at R02-G23-06). No second renderer, no new VisualCore API. **Package**:
`CrystalQuarryCore` gains VisualCoreScenes, VisualCoreExperience, VisualCoreDiagnostics and VisualCorePersistence; its
tests gain VisualCoreScenes, VisualCoreExperience and VisualCoreDiagnostics; the package gains
`CrystalQuarryExperience` (path `CrystalQuarry/Experience`), `CrystalQuarryExperienceTests` (path
`CrystalQuarry/ExperienceTests`) and the `CrystalQuarryExperience` library product; rendering dependencies carry
`condition: .when(platforms: [.iOS])` and experience sources sit in `#if os(iOS)`, so the Cores still run on the host.
The kernel's source scans (feature 531's invariant test reading `Core/`, feature 532's generator test reading
`Core/Content/`) must keep reading only the kernel's files: the presentation sources (adapter, snapshot, geometry,
shaders, scenarios) go into a new `Core/Presentation/` folder; feature 531's scan lists one directory without
recursion and keeps only `.swift` names (`contentsOfDirectory` of `Core/`, checked 2026-11-29), and feature 532 places
its sources in `Core/Content/` for the same reason, so both keep reading only the kernel's files (research R2).
**App**: `project.yml` adds the two products; the registry registers the candidate (`ExperienceRegistry.candidates`
gains `crystalQuarry`, opening seed 0, examples none at schema 1, the scenario manifest in debug and automation
builds); `Catalog/registrations.json` gains the entry with the content facts (100 levels and R02-G24-02's catalog
digest, copied at implementation); `build_catalog.py` regenerates the catalog and the VisualCore test fixtures;
`RealCatalogTests` lists the new registration; `AppModelTests` switches its synthetic unregistered candidate to
`r02-g25.starlight-surveyors`; `scripts/test_scripts.py` lists the two products; `xcodegen generate` after the
`project.yml` change. CI's round02 host filter (`round02-host-tests` half b) already names `CrystalQuarry`; no workflow
edit. **Seeds**: level (seed mod 100) + 1 through the certified-candidate table; tests use seed 2_533 (fixtures and the
200 seeded snapshots), 2_538 for the neighbouring draws, and catalog levels 1, 21, 41, 61, 81. **Exact to float**: the
snapshot keeps the kernel's integer lattice, chunks, pieces, steps, costs, energy, lifts, support and exposure; drawn
positions come from one fit rule (s = min(1.9 / W, 1.5 / H)) and one lift rule (a lifted piece raised 0.05 as a ghost
while playing, 0.45 · f after a commit); no rule is evaluated on Doubles and nothing is re-judged. **Testing**: host
`swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarry`; simulator `xcodebuild_package.py …
--destination sim-27.2 --action test --only-testing CrystalQuarryExperienceTests`; the app unit tests; regression;
script tests alone; audits wait for devices. **Performance**: the 12 × 10 extreme (12 seeds, 16 planes, 16 nodes, 24
seams, a plan of 24 steps, at most 218 interior cell edges) estimates about 15,000 board-mesh vertices at level-0 (3
bevel segments on every piece-boundary front and top edge, 48 sparkle and 64 dust quads), 9,000 at level-1 and 6,000
at level-2 against the limits 40,000, 20,000 and 10,000, with fracture zigzags cut in the shader from straight quads
(research R6); the glow mesh about 2,200 against 3,000; draw calls 2, 2 and 1. Geometry is rebuilt only when the plan,
the report, the selected plane, the stage, the failure, the actions left, the lift fraction (while it moves, 0.5 s
after a commit), the tier, the aspect or the fallback change; dashes, sparkle, dust and glow pulses move by a uniform
time only. Device budgets are `{device}` tasks. **Shader limits**: at most 16 vec4 uniforms per program (board:
`u_mvp`, `u_time`, `u_motion`, `u_won` = 7 slots; glow: `u_mvp`, `u_glowGain`, `u_glowLimit`, `u_won` = 7); no texture
samplers; constant-bounded loops; fixed hash; the key light direction (−0.4, −0.6, 0.7) is a shader constant.
**Constraints**: additive; denylisted names avoided; no `import MetalKit` text; scenarios only under `#if DEBUG ||
VISUALCORE_AUTOMATION`; the presenter declares frame probes and quality levels equal to the Core's `qualityTiers`;
snapshot schema 1; the lift fraction is never in the digest. **Prerequisite**: R02-G24-02 recorded.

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
| XIII Code-Driven Visuals | PASS — generated meshes and shaders only; slate, strata and hatching computed per fragment. |

Lifecycle (III): prepare, resize, memory warning, teardown. Ranges (IX): column 0 … 11, row 0 … 9, plane index
0 … 15. Accessible UI (VII): no flash at any tier; the blaze capped by `u_glowLimit`. Post-design re-check: PASS.

## Project Structure

`CQ` = `Packages/ExperiencesRound02/CrystalQuarry`; owners in brackets.

```text
Packages/ExperiencesRound02/Package.swift      edit  deps, Experience target, tests, product   [lead]
CQ/Core/Presentation/CrystalQuarryExperienceCore.swift     new  adapter                         [lead]
CQ/Core/Presentation/CrystalQuarrySceneSnapshot.swift      new  snapshot, palette, tiers        [lead]
CQ/Core/Presentation/CrystalQuarrySceneGeometry.swift      new  fit, camera, meshes, materials,
                                                                CPU reference                   [agent A]
CQ/Core/Presentation/CrystalQuarryShaders.swift            new  GLSL sources, material table    [agent B]
CQ/Core/Presentation/CrystalQuarryScenarios.swift          new  scenario helpers                [lead]
CQ/scenario-manifest.json                                  new                                  [lead]
CQ/CoreTests/CrystalQuarryExperienceCoreTests.swift        new  adapter, snapshot, lift, purity [lead]
CQ/CoreTests/CrystalQuarrySceneGeometryTests.swift         new  bounds, order, limits, reference [agent A]
CQ/CoreTests/CrystalQuarryShaderSourceTests.swift          new  uniforms, palette, loops, codes [agent B]
CQ/Experience/CrystalQuarryExperience.swift                new  factory                         [agent C]
CQ/Experience/CrystalQuarryPresenter.swift                 new  probes, tiers, fallback         [agent C]
CQ/Experience/CrystalQuarryBoardScene.swift                new  slab scene                      [agent C]
CQ/Experience/CrystalQuarryControls.swift                  new  minimal labelled panel          [agent C]
CQ/ExperienceTests/CrystalQuarryRenderTests.swift          new  simulator frame checks          [agent C]
CQ/ExperienceTests/CrystalQuarryTestSupport.swift          new  as feature 523                  [agent C]
CQ/ExperienceTests/CrystalQuarryFallbackTests.swift        new  as feature 523                  [agent C]
CQ/ExperienceTests/CrystalQuarryTierTests.swift            new  as feature 523                  [agent C]
CQ/ExperienceTests/CrystalQuarryExperienceIdentityTests.swift  new  as feature 523              [agent C]
Catalog/registrations.json, Catalog/experiences.json        edit  entry, rebuilt catalog        [lead]
Packages/VisualCore/Tests/VisualCoreExperienceTests/Fixtures/Catalog/*   edit  rebuilt fixtures [lead]
Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift  edit  lists entry  [lead]
project.yml                                                 edit  links the two products        [lead]
Apps/VisualCore/App/ExperienceRegistry.swift                edit  candidate crystalQuarry       [lead]
Apps/VisualCore/Tests/Unit/AppModelTests.swift              edit  r02-g25.starlight-surveyors   [lead]
scripts/test_scripts.py                                     edit  the two products              [lead]
docs/architecture/crystal-quarry.md                         edit                                [lead]
Packages/ExperiencesRound02/README.md, docs/automatedtesting.md, README.md   edit               [lead]
```

The kernel sources in `CQ/Core/` and `CQ/Core/Content/` and the existing `CoreTests` files are not edited
(FR-R02G2403-009). `.github/workflows/ci.yml` is not edited: half b of `round02-host-tests` already filters
`CrystalQuarry`. `scripts/release_check.py` is not edited: feature 523 added no chunk entry at this gate.

## Dependency graph

```text
R02-G24-02 recorded ─► baselines ─► Package.swift (lead)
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
candidate stays unavailable, so removing it touches no player; the kernel and catalog of R02-G24-01 and -02 are
untouched.

## Implementation order

1. Baselines after R02-G24-02 is recorded. 2. Package, snapshot, palette, tiers, adapter, scenarios, manifest and their
host tests (lead). 3. Geometry and CPU reference (agent A) and shaders (agent B) in parallel. 4. Experience target and
simulator frame checks (agent C). 5. Registration in the one app (lead), app unit tests. 6. Docs, chunks, chain,
reference, script tests. 7. Converge.

## Parallel work

At most three agents beside the lead, one writer per file: agent A owns `CrystalQuarrySceneGeometry.swift` and its
tests; agent B owns `CrystalQuarryShaders.swift` and its tests; agent C owns the five Experience and ExperienceTests
files once A and B have handed over. Shared files (`Package.swift`, the snapshot, the adapter, the registration files,
docs) stay with the lead. The material table exists twice (geometry `CrystalQuarryMaterial`, shaders
`CrystalQuarryShaderMaterial`) so A and B never share a file; a shader-source test pins the two equal, and another pins
the shader palette constants equal to `CrystalQuarryPalette`. Agents do not build the app, commit or push; the lead
retests every agent result before a task is ticked.

## Complexity Tracking

None.
