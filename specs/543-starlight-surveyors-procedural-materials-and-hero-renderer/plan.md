# Implementation Plan: R02-G25-03 — Starlight Surveyors: procedural materials and hero renderer

**Branch**: `543-starlight-surveyors-procedural-materials-and-hero-renderer` (spec directory only; work on `main`) |
**Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

## Summary

Give Starlight Surveyors its experience on the pattern of feature 533: an adapter (`StarlightSurveyorsExperienceCore`)
over the kernel and the certified catalog, an immutable scene snapshot with a crystal fraction, the instrument geometry
(procedural ink backdrop, three nested gold gimbal rings with gear teeth, angle ticks and pivots turned to the kernel's
angles, the round bezel and the square viewport plate, lens rings solid or dashed by the kernel's verdict, swept ray
tubes, constellation lines between the kernel's projected points, the gauge plate with the zoom dial, checkpoint pips,
the behind tray and the actions bars) and a sprite layer (stardust, sky anchors, ghost markers, plain, bright and
designated stars, edge and tray markers, sparkle) with a CPU projection reference and palette, GLSL ES 3.00 programs
(instrument, sprites, glow) with materials in the uv stream, three quality tiers, a fallback, a scenario manifest, an
iOS-only experience target (experience, presenter with frame probes and tier log, instrument scene, minimal control
panel) and the candidate registration in the one app. Research: [research.md](research.md). Data:
[data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6, GLSL ES 3.00 (strings in Swift sources). **Primary dependencies**: VisualCoreSimulation,
VisualCoreMath, VisualCoreScenes (`MeshBuilder`, `Mesh`), VisualCoreExperience, VisualCoreDiagnostics and
VisualCorePersistence in the Core; VisualCoreRendering (`ShaderMeshRenderer`, `MeshRenderer` for the unlit fallback),
VisualCoreExperienceHost and VisualCoreUI in the Experience, as `CrystalQuarryCore` and `CrystalQuarryExperience` gained
them at feature 533 (commits 7a6e6485a and 2e63bd566; without the audio products, which Crystal Quarry gained only at
R02-G24-06). No second renderer, no new VisualCore API. **Package**: `StarlightSurveyorsCore` gains VisualCoreScenes,
VisualCoreExperience, VisualCoreDiagnostics and VisualCorePersistence; its tests gain VisualCoreScenes,
VisualCoreExperience and VisualCoreDiagnostics; the package gains `StarlightSurveyorsExperience` (path
`StarlightSurveyors/Experience`), `StarlightSurveyorsExperienceTests` (path `StarlightSurveyors/ExperienceTests`) and
the `StarlightSurveyorsExperience` library product (beside the existing `StarlightSurveyorsCore` product); rendering
dependencies carry `condition: .when(platforms: [.iOS])` and experience sources and tests sit in `#if os(iOS)`, so the
Cores still run on the host. SwiftPM refuses a library product whose target has no source, so the package step adds a
placeholder `StarlightSurveyorsExperience.swift` (an empty public namespace) that the experience step replaces, as
feature 533 did. The kernel's source scans must keep reading only the kernel's files: feature 541's invariant test
lists `Core/` with `contentsOfDirectory` without recursion and keeps only `.swift` names
(`StarlightSurveyorsInvariantTests.swift`:577–586), feature 542's generator test lists `Core/Content/`
(`StarlightSurveyorsGeneratorTests.swift`:596–608); the presentation sources (adapter, snapshot, geometry, shaders,
scenarios) go into a new `Core/Presentation/` folder outside both (research R2). **App**: `project.yml` adds the two
products after `CrystalQuarryExperience`; the registry registers the candidate (`ExperienceRegistry.candidates`, empty
today, gains `starlightSurveyors`: opening seed 0, examples none at schema 1, the scenario manifest in debug and
automation builds); `Catalog/registrations.json` gains the entry with the content facts (100 levels and R02-G25-02's
catalog digest `c96489928486697434c08de96a6e22bfac4267aa47fdb4d39cd6c81ae3696e53`, pinned in
`StarlightSurveyorsCatalogTests.swift`:152); `build_catalog.py` regenerates `Catalog/experiences.json` and the
VisualCore test fixtures; `RealCatalogTests` adds the id to the registrations list (not to the available list);
`AppModelTests` switches its synthetic unregistered candidate from `r02-g25.starlight-surveyors` to
`r03-g01.harmonic-helix` (the next catalog experience); `scripts/test_scripts.py` lists the two products in
`UnifiedAppTargetTests`; `xcodegen generate --spec project.yml` after the `project.yml` change. CI's round02 host filter
(`round02-host-tests` half b) already ends in `StarlightSurveyors`; the substring also matches
`StarlightSurveyorsExperienceTests`, whose sources compile to nothing on the macOS runner (`#if os(iOS)`), so no
workflow edit; the simulator tests are local evidence only, as for every round-two experience. **Seeds**: level (seed
mod 100) + 1 through the certified-candidate table; tests use seed 2_543 (fixtures and the 200 seeded snapshots), 2_548
for the neighbouring draws, and catalog levels 1, 21, 41, 61, 81. **Exact to float**: the snapshot keeps the kernel's
integers and fractions (poses, locks, camera coordinates, u, v, residuals, errors, verdicts, failure); drawn positions
come from one plate rule ((u, v) → (0.5·u, −0.004, 1.0 + 0.5·v)), one lens rule and one transform adapter used only for
sky anchors and ring orientations (research R1); the ring rotations use the kernel's sine table divided by 16 384; no
rule is evaluated on Doubles and nothing is re-judged. **Testing**: host `swift test --package-path
Packages/ExperiencesRound02 --filter StarlightSurveyors`; simulator `xcodebuild_package.py … --destination sim-27.2
--action test --only-testing StarlightSurveyorsExperienceTests`; the app unit tests; regression; script tests alone;
audits wait for devices. **Performance**: the extreme level (24 stars, 8 lenses, 6 checkpoints of 4 pairs, 3 turnable
gimbals, 7 zooms, budget 24, every checkpoint committed so 24 tubes) estimates about 12,000 instrument-mesh vertices at
`level-0`, 6,000 at `level-1` and 3,900 at `level-2` against the limits 24,000, 12,000 and 6,000; about 800 sprite-mesh
vertices against 1,200; the glow about 2,200 against 3,000; draw calls 3, 3 and 2 (research R14). Geometry is rebuilt
only when the pose, the locks, the report, the stage, the failure, the actions left, the crystal fraction (while it
moves, 0.5 s after a won commit), the tier, the aspect or the fallback change; dashes, twinkle, sparkle, dust and the
ray pulse move by a uniform time only. Device budgets are `{device}` tasks. **Shader limits**: at most 16 vec4 uniforms
per program (instrument: `u_mvp`, `u_time`, `u_motion`, `u_won`, `u_crystal` = 8 slots; sprites: `u_mvp`, `u_time`,
`u_motion`, `u_detail` = 7; glow: `u_mvp`, `u_glowGain`, `u_glowLimit`, `u_won`, `u_crystal` = 8); no texture samplers;
constant-bounded loops; fixed hash; the key light direction (−0.4, −0.6, 0.7) is a shader constant. **Constraints**:
additive; denylisted names avoided (no type, file or identifier containing projectm, milkdrop, presetlibrary,
capturekit, captureui or cflashlimiter); the presentation camera is `StarlightSurveyorsViewCamera`, because the kernel
already declares `StarlightSurveyorsCamera` (camera coordinates); no `import MetalKit` text; scenarios only under `#if
DEBUG || VISUALCORE_AUTOMATION`; the presenter declares frame probes (`probes(_:)`, needed by the X gate's sim run) and
quality levels equal to the Core's `qualityTiers`; snapshot schema 1; the crystal fraction is never in the digest.
**Prerequisite**: R02-G25-02 recorded (f1d51f17d).

No NEEDS CLARIFICATION remains. One spec point is settled here and reported for the spec: clarification Q1 lists one
painter's order that interleaves sprites with instrument parts, while Q3 fixes three draw calls (instrument, sprites,
glow); research R4 keeps three draw calls and draws the sprite mesh after the instrument mesh.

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
| XIII Code-Driven Visuals | PASS — generated meshes and shaders only; star volumes, gold, rays per fragment. |

Lifecycle (III): prepare, resize, memory warning, teardown. Ranges (IX): axis 0 … 2, step −1 … 1 (a step of 0 refused
by the adapter), whole numbers only. Accessible UI (VII): no flash at any tier; the blaze capped by `u_glowLimit`.
Post-design re-check: PASS.

## Project Structure

`SS` = `Packages/ExperiencesRound02/StarlightSurveyors`; owners in brackets.

```text
Packages/ExperiencesRound02/Package.swift      edit  deps, Experience target, tests, product   [lead]
SS/Core/Presentation/StarlightSurveyorsExperienceCore.swift   new  adapter                      [lead]
SS/Core/Presentation/StarlightSurveyorsSceneSnapshot.swift    new  snapshot, palette, tiers     [lead]
SS/Core/Presentation/StarlightSurveyorsSceneGeometry.swift    new  frame adapter, camera, meshes,
                                                                   materials, CPU reference     [agent A]
SS/Core/Presentation/StarlightSurveyorsShaders.swift          new  GLSL sources, material table [agent B]
SS/Core/Presentation/StarlightSurveyorsScenarios.swift        new  scenario helpers             [lead]
SS/scenario-manifest.json                                     new                               [lead]
SS/CoreTests/StarlightSurveyorsExperienceCoreTests.swift      new  adapter, snapshot, f, purity [lead]
SS/CoreTests/StarlightSurveyorsSceneGeometryTests.swift       new  bounds, order, limits, ref.  [agent A]
SS/CoreTests/StarlightSurveyorsShaderSourceTests.swift        new  uniforms, palette, loops     [agent B]
SS/Experience/StarlightSurveyorsExperience.swift              new  factory (placeholder first)  [lead→C]
SS/Experience/StarlightSurveyorsPresenter.swift               new  probes, tiers, fallback      [agent C]
SS/Experience/StarlightSurveyorsInstrumentScene.swift         new  instrument scene, 3 programs [agent C]
SS/Experience/StarlightSurveyorsControls.swift                new  minimal labelled panel       [agent C]
SS/ExperienceTests/StarlightSurveyorsRenderTests.swift        new  simulator frame checks       [agent C]
SS/ExperienceTests/StarlightSurveyorsTestSupport.swift        new  as feature 533               [agent C]
SS/ExperienceTests/StarlightSurveyorsFallbackTests.swift      new  as feature 533               [agent C]
SS/ExperienceTests/StarlightSurveyorsTierTests.swift          new  as feature 533               [agent C]
SS/ExperienceTests/StarlightSurveyorsExperienceIdentityTests.swift  new  as feature 533         [agent C]
Catalog/registrations.json, Catalog/experiences.json        edit  entry, rebuilt catalog        [lead]
Packages/VisualCore/Tests/VisualCoreExperienceTests/Fixtures/Catalog/*   edit  rebuilt fixtures [lead]
Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift  edit  lists entry  [lead]
project.yml                                                 edit  links the two products        [lead]
Apps/VisualCore/App/ExperienceRegistry.swift                edit  candidate starlightSurveyors  [lead]
Apps/VisualCore/Tests/Unit/AppModelTests.swift              edit  r03-g01.harmonic-helix        [lead]
scripts/test_scripts.py                                     edit  the two products              [lead]
docs/architecture/starlight-surveyors.md                    edit                                [lead]
Packages/ExperiencesRound02/README.md, docs/automatedtesting.md, README.md   edit               [lead]
```

The kernel sources in `SS/Core/` and `SS/Core/Content/` and the existing `CoreTests` files are not edited
(FR-R02G2503-009). `.github/workflows/ci.yml` is not edited: half b of `round02-host-tests` already filters
`StarlightSurveyors`. `scripts/release_check.py` is not edited: feature 533 added no chunk entry at this gate.
`scripts/check_experience_packages.py` expects all four targets (`Core`, `CoreTests`, `Experience`, `ExperienceTests`)
and the linked `Experience` product of every registered experience, so its `packages` check runs only after the
registration step, when both new targets and the `project.yml` links exist. README: the R02-G25 row gains the hero
renderer and the candidate registration, the round-two game-feature count goes from 242 to 243, and the date moves.

## Dependency graph

```text
R02-G25-02 recorded ─► baselines ─► Package.swift + placeholder Experience file (lead)
  ├─► SceneSnapshot (palette, tiers) ─► ExperienceCore ─► Scenarios + manifest (lead)
  │        ├─► SceneGeometry + tests (agent A) ─┐
  │        └─► Shaders + tests (agent B) ───────┤
  │                                             ▼
  │                  Experience target + simulator frame checks (agent C)
  └─► registration (registrations.json, catalog, registry, AppModelTests, project.yml, xcodegen) (lead)
                                                ▼
        app unit tests ─► docs ─► round02 chunks, rendering, reference, script tests
```

**Migration**: none (snapshot schema 1 is new; no kernel type changes). **Rollback**: revert the feature's commits; the
candidate stays unavailable, so removing it touches no player; the kernel and catalog of R02-G25-01 and -02 are
untouched.

## Implementation order

1. Baselines after R02-G25-02 is recorded. 2. Package, snapshot, palette, tiers, adapter, scenarios, manifest and their
host tests (lead). 3. Geometry and CPU reference (agent A) and shaders (agent B) in parallel. 4. Experience target and
simulator frame checks (agent C). 5. Registration in the one app (lead), `xcodegen generate`, app unit tests,
`packages` and `catalog-search`. 6. Docs, chunks, rendering, reference, script tests. 7. Converge.

## Parallel work

At most three agents beside the lead, one writer per file: agent A owns `StarlightSurveyorsSceneGeometry.swift` and its
tests; agent B owns `StarlightSurveyorsShaders.swift` and its tests; agent C owns the four Experience files (replacing
the lead's placeholder) and the five ExperienceTests files once A and B have handed over. Shared files (`Package.swift`,
the snapshot, the adapter, the registration files, docs) stay with the lead. The material table exists twice (geometry
`StarlightSurveyorsMaterial`, shaders `StarlightSurveyorsShaderMaterial`) so A and B never share a file; a shader-source
test pins the two equal, and another pins the shader palette constants equal to `StarlightSurveyorsPalette`. Agents do
not build the app, commit or push; the lead retests every agent result before a task is ticked.

## Complexity Tracking

None.
