# Implementation Plan: R03-G16-05 — Color Vaults: GLSL lighting and post-processing visual signature

**Branch**: `r03-g16-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-26 | **Spec**: [spec.md](spec.md) (clarified 2026-12-26, Q1 … Q10; spec facts corrected at plan, research D0
and D10)

## Summary

Color Vaults gets its lit look on the shared OpenGL ES → ANGLE → Metal path: faceted glass floors with hue pools and
thin-film rings, the hue ring of every gate as clear and stained glass, the pointer's pass or closed state, spline
light tubes whose colour turns along the wheel by the gate's shift with a travelling pulse, targets that shine when
they hold, red non-glowing warnings, a solved blaze, five palette backdrops, the shared safe glow and four quality
tiers. Everything generic is reused (research §0); one piece is lifted (clarify Q6): the lamp term
`colour · (albedo · base + core) + specular`, which six round-three games already write inline (research D0).

- **Lift (VisualCore, VisualCoreRendering)**: `LitShading.lamp(colour:albedo:base:specular:core:)` in a new file
  `LitShading+Lamp.swift` (VisualCoreShaderSource; API baseline +1 line, 6,513 → 6,514 declarations) and its GLSL
  twin `vc_litLamp` in a new include `GLSL/vc/lamp.glsl` (no existing include or expanded source changes), with
  host tests, a GPU parity grid on both simulator runtimes and the reference regression in two chunks.
- **Adoption**: Polar Waveglass adopts the lamp in its CPU twin only (`WaveglassShading.swift`, seven sites, bit for
  bit); its GLSL keeps its own lines, because any edit to its fragments changes the 19 sealed expanded-shader pins
  of R03-G09-09 (research D10). Color Alchemy Spires, Gradient Locksmith, Bessel Fountain, Phase
  Prism and Standing Wave Garden keep their sealed sources.
- **`ColorVaultsScene`** (pure, host-tested):
  - `ColorVaultsLook.swift` — `VaultLook`, `VaultLookTable` (digest through `LookEncoding`), `VaultLookError`
    (`r3-g16.look`), `VaultPalette`, `VaultVariety`, `VaultPartClass`, `VaultProgram`.
  - `VaultPartCodes.swift` — run builders by merge order and exact counts (research D1), coded copies through
    `VertexCode` (scale 16) and `VertexCode.cappedTube`, `VaultStateUniforms` from the snapshot's records (D2).
  - `VaultShading.swift` — the CPU twin of the 12 surface cases and the backdrop (D3) on the shared terms.
- **`ColorVaultsExperience`** (iOS):
  - `ColorVaultsShaders.swift` — GLSL ES 3.00 sources, one program per part kind plus the backdrop, built once by the
    shared `LitProgramSource.table` and looked up with `LitProgramSource.lookup`.
  - `ColorVaultsLitDrawing.swift` — a `LitPartRenderScene` on `LitPartDrawing`, `LitDrawingLifecycle` and
    `CodedPartCache`, the backdrop first, wrapped by `EffectScene.glowWrapped` (`GlowLitScene`); falls back to the
    flat `ColorVaultsGeometryDrawing` of R03-G16-04.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency), GLSL ES 3.00 through the shared include expansion
  (`ShaderBundle.visualCoreIncludes`; every `GLSL/vc/*.glsl` file is bundled by `resources: [.copy("GLSL")]`,
  VisualCoreRendering/Package.swift:41). No game source and no include carries a `#version` line: the shared
  `ShaderLibrary` writes `#version 300 es` as line 1 of every expanded source (`ShaderLibrary.versionLine`,
  ShaderLibrary.swift:71) and refuses any other version directive (`ShaderReasonCode`), so `vc/lamp.glsl` and the
  Color Vaults fragments start with their comments, guards or precision-qualified declarations.
- **Deployment:** iOS 26.0 and macOS 15.0 (`platforms` of `Packages/ExperiencesRound03/Package.swift:14`,
  `Packages/VisualCore/Package.swift:12`, `Packages/VisualCoreRendering/Package.swift:13`); simulator evidence on
  the runtimes `sim-27.2` and `sim-26.5`.
- **Primary dependencies (edits to `Packages/ExperiencesRound03/Package.swift`, lead only):**
  - `ColorVaultsScene` (:242 … :246 at `ee11ff416`; :226–230 at the plan's commit, before R03-G17-04's
    `53453a4c5` moved the entries) and `ColorVaultsSceneTests` (:247 … :252) gain VisualCoreShaderSource,
    VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics (pure VisualCore products, as
    `PolarWaveglassScene` at :410 … :424); the scene tests also VisualCoreTestSupport and VisualCoreSimulation
    (already there).
  - `ColorVaultsExperience` (:254 … :260) gains VisualCoreEffects (VisualCoreRendering package, iOS only) and the same
    pure products; `ColorVaultsExperienceTests` (:261 … :267) gains them plus VisualCoreTestSupport (as
    `PolarWaveglassExperience`/`Tests` at :445 … :495, without the later-gate products).
  - No new package, target, scheme or bundle identifier. **XcodeGen:** no link and no `project.yml` change (the
    experience is registered as a candidate at R03-G16-10 and linked by the app at X-R03-G16).
- **Storage:** none. The look table is code; stills are written only when `VC_WRITE_STILLS` names a folder
  (`TEST_RUNNER_VC_WRITE_STILLS` in the shell environment, never in a run-check argv).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLook` (look, codes,
  states, twin, refusals, governor, probe); `swift test --package-path Packages/VisualCore --filter LitLampTests`.
- **Simulator testing (iOS 27.2 and 26.5, by runtime `sim-27.2`, `sim-26.5`):** `scripts/xcodebuild_package.py` on
  ExperiencesRound03 (`ColorVaultsSceneTests`, `ColorVaultsExperienceTests`) and on VisualCoreRendering
  (`LampParityTests`, `ShaderBundleTests`, `LitProgramSourceExpandedTests`, `SaturateParityTests`).
- **Target platforms:** iOS 26+ (app); macOS 15 host for the pure targets (the Experience targets are empty there:
  `condition: .when(platforms: [.iOS])`).
- **Performance goals (host):** the 200-scene code and state sweep at row 0 (1,275,278 coded vertices, model) plus 17
  twin grids of 4,096 cells (the 12 surface cases and the backdrop in each of the 5 palettes) in at most 30 s of new
  test time (Q10; prediction 5 … 12 s, research D11); coded copies O(part vertices) per changed part; state uniforms
  O(rooms + gates + tubes + targets) per setting; governor O(1) per frame; GPU cost is device-only.
- **Constraints:** colour ≤ 1 per channel after the shared fit; glow intensity ≤ 1.5 (not scaled by any variety);
  uniform vectors per program at most 44 (vault), 33 (gate), 31 (lights, targets), 20 (clashes), 4 (backdrop), model
  (compiled: 41, 29, 28, 28, 16, 5, §Implementation decisions), inside the GLSL ES 3.0 minimum of 224 fragment
  vectors, counted by the spec's rule (active uniforms of `ShaderProgram.uniforms`, array size times matrix columns,
  without the vertex-only `u_mvp`) and asserted ≤ 44 per program by `ColorVaultsLookParityTests` on both runtimes
  (`PROBE uniform-vectors`); lines ≤ 120; one writer per file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth target about
  29 MB, two half-size blur targets at tier 0 about 14 MB (tier 2 quarter size about 3.6 MB, tier 3 none), coded
  copies at most 21,727 vertices × 32 bytes = 695,264 bytes at the rules maximum (model; the largest curriculum scene
  15,647 vertices), the backdrop quad 4 vertices; all released on a memory warning.
- **Fixtures:** none on disk (research D12): the bundled R03-G16-03 curriculum (resource SHA-256 `e7353290…`) gives
  every level, its start and stored target settings, its palette and its variety; parity grids derive
  every cell from (x, y) in the test text; nothing is random, so there is no seed.
- **Device automation:** prepared but disabled. Frame time per tier, thermal behaviour, memory and the look on D1 →
  D2 → D3 belong to the device campaign after `python3 scripts/migration_ledger.py guard-device`
  (ImplementationLock-100); this gate has no device task: the device items are recorded in tasks.md's header for
  the campaign (analyze P1, the R03-G17-04 practice). Before ImplementationLock-100 the guard refuses and
  `xcodebuild_package.py` refuses physical destinations. D3 is never updated from iPadOS 26.5.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | pass: `LitPartDrawing`, `EffectScene` and the shared GL path; no second renderer, nothing in `Vendor/angle` or `External/projectm-ios` |
| II App-neutral public API | pass: `LitShading.lamp` and `vc_litLamp` name no game; game types stay in ExperiencesRound03 |
| II-a Preserve the reference | pass: `reference-1`, `reference-2` (seven steps in two chunks) because VisualCore and VisualCoreRendering change |
| III GPU lifecycle and thread ownership | pass: every GL object made, used and released on the render host's main actor with its context current; released on teardown, memory warning and context loss through `LitDrawingLifecycle` |
| IV Host-testable, test-first | pass: look, codes, states and twin are pure and tested on the host; tests drafted with the code they prove |
| V Implementation before devices | pass: no device work and no device task; the device items are recorded in tasks.md's header for the campaign after `guard-device` |
| VI Evidence over assertion | pass: every number from the g1605 model (prediction digest `4e91f8f7…`), re-measured by the probe and asserted by tests |
| VII Accessible UI | pass: states differ in brightness, height, shape and glow, never in hue alone; Reduce Motion holds the beat, Reduce Flashing halves the glow and adds the flash limit |
| VIII Public Apple APIs, privacy | pass: no network, tracking, purchase or advertising code |
| IX Bounded untrusted input | pass: look, variety and codes are checked before any GL call (`r3-g16.look`); arrays bounded by the rules maxima |
| X Licensing and provenance | pass: shaders and look written in code over the shared library; no asset, texture or third-party shader |
| XI One app | pass: sources in the existing Color Vaults targets; no app target, bundle id, scheme or store listing |
| XII One purchase, no ads | pass: premium entitlement untouched; no ad or tracking code |
| XIII Code-driven visuals and reuse | pass: every shared lit piece reused (research §0); the lamp term lifted and adopted where pins hold (D0, D10) |

Re-check after design: unchanged (pass). No complexity exception. The iOS 26.5 runs and the reference regression
run in this phase gate although CLAUDE.md rule 7 keeps them for X gates otherwise: the lift changes VisualCore and
VisualCoreRendering (rule 13 and II-a ask for the reference regression with every such change), and SC-001, SC-007 and
SC-008 name both runtimes (the round-three -05 standard of R03-G09-05 and R03-G10-05; analyze A19).

## Project Structure

### Documentation (this feature)

```text
specs/r03-g16-05-glsl-lighting-and-post-processing-v/
  spec.md  plan.md  research.md  data-model.md  quickstart.md  contracts/look.md  contracts/lamp.md
  checklists/  tasks.md (next step)  analysis.md (analyze step)
```

### Source code and evidence (repository root; owner per file)

```text
Packages/VisualCore/Sources/VisualCoreShaderSource/LitShading+Lamp.swift                 (agent A) new
Packages/VisualCore/Tests/VisualCoreShaderSourceTests/LitLampTests.swift                  (agent A) new
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/lamp.glsl                (agent A) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LampParityTests.swift         (agent A) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift       (lead) +1 include line
Packages/VisualCoreRendering/Sources/VisualCoreRendering/ShaderProgram.swift              (agent G, lead) +2 (I1)
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderProgramVectorArrayTests.swift (G, lead) new (I1)
Packages/ExperiencesRound03/PolarWaveglass/Scene/WaveglassShading.swift                   (agent A draft, lead) 7 sites
docs/api/visualcore-public-api.txt                                                        (lead) +3 lines (I1)
docs/apps/polar-waveglass/package-manifest.json                                           (lead) --write
Packages/ExperiencesRound03/Package.swift                                                 (lead) dependencies
Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsLookProbeTests.swift        (lead) probe
Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsLook.swift                       (agent B) new
Packages/ExperiencesRound03/ColorVaults/Scene/VaultPartCodes.swift                        (agent B) new
Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift                          (agent B) new
Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsLookTests.swift             (agent C; lead: pin) new
Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift               (agent D) new
Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsLitDrawing.swift            (agent D) new
Packages/ExperiencesRound03/ColorVaults/ExperienceTests/ColorVaultsLookParityTests.swift  (agent E) new
Packages/ExperiencesRound03/ColorVaults/ExperienceTests/ColorVaultsLitStillTests.swift    (agent E) new
(agent G: integration fixes to D's and E's files before the install, implement amendments I1 … I3)
docs/apps/color-vaults/stills-lit/ios27/, ios26/  cv-0X1.png ×5 + SHA256SUMS each          (lead) evidence
README.md, docs/automatedtesting.md, Packages/VisualCore/README.md,
Packages/VisualCoreRendering/README.md                                                    (lead) docs
```

`ColorVaultsLookTests.swift` holds two suites, `ColorVaultsLookTests` and `ColorVaultsLookPinTests`; the pin
literal in the second is written only by the lead, after agent C's hand-off (one writer at a time). As installed
(T-R03G1605-046): every path of this table exists at `HEAD`; the pin literal is `ColorVaultsLookTests.swift:82`,
the pin suite `:2117`; the game-local `setVectors` that agent G found is not installed (I1).

RECORD rule (the R03-G09-05 practice): the pin literal is the string "RECORD" until two exit-0 host runs on one tree
(`host-look`, `host-look-a2`, both skipping the pin suite) print the same `PROBE cv-look-digest <hex>`; while it is
"RECORD", `ColorVaultsLookPinTests` prints the digest and fails; the lead then writes the agreed hex, and
`host-look-pin`, `sim-27` and `sim-26` prove the digest equal on the host and both runtimes. Any later change to the
look table's values or encoding resets the literal to "RECORD" and repeats the two runs (`host-look-a3` …).

## Architecture and data flow

```text
 VisualCore (pure, shared)                          VisualCoreRendering (GL, shared)      Color Vaults
 LitLight, LitShading ◀──── parity 2/255 ────▶ vc/lighting.glsl, vc/fit.glsl ◀─ #include ─ ColorVaultsShaders
 LitShading.lamp (NEW) ◀─── parity 2/255 ────▶ vc/lamp.glsl vc_litLamp (NEW) ◀─ #include ─  (programs 0 … 5)
 GlassShading ◀─────────────────────────────▶ vc/glass.glsl, vc/glassfilm.glsl ◀──────────  floor and tile glass
 HueWheel.z12 ◀─────────────────────────────▶ vc/hue.glsl vc_hueWheel ◀───────────────────  hues, tube sweep
 TravellingWave ◀───────────────────────────▶ vc/wave.glsl ◀──────────────────────────────  tube pulse
 RadialGradient ◀───────────────────────────▶ vc/radial.glsl, RadialBackdropFrame ◀───────  backdrop, pool weight
 VertexCode ◀───────────────────────────────▶ vc/code.glsl ◀──────────────────────────────  chamber/tile/tube codes
 LookEncoding, LookConstant ─▶ VaultLookTable.digest (pinned, host = iOS 27.2 = iOS 26.5)
 FrameTimeGovernor(frame deltas) ─▶ tier ─▶ VaultLookTable.look(tier:) ─▶ VaultLook ─▶ GlowSetting.graph ──────┐
                                                                                                              ▼
 VaultCurriculumEntry (palette, variety) ─▶ VaultPalette, VaultVariety ─┐                               EffectScene
 VaultSceneSnapshot records (chambers, gates, lights, targets,          ├─▶ VaultStateUniforms ─┐       (emissive
   clashes, judgement) of R03-G16-04's VaultSceneCache                  │                       │        [+ flash
 VaultSceneSnapshot parts (vault, gate 1 … n−1, lights, targets, ───────┴─▶ VaultPartCodes ─────┤         limit])
   clashes)                                                       (CodedPartCache per key)       ▼            ▲
        ColorVaultsLitDrawing ── backdrop quad, then LitPartDrawing<VaultLitKey> (depth, blit) ───────────────┘
          └─ program build or draw failure ─▶ ColorVaultsGeometryDrawing (flat roles), fallbackReason recorded
 ColorVaultsPlay / ColorVaultsField (truth) ─▶ snapshot only; nothing flows back (fingerprint unchanged)
```

Call flow per frame: governor step (shared, unchanged) → `look(tier:)` on a tier change (new glow graph through
`GlowLitScene.apply`) → `update(setting:)` only when the setting changed (cache snapshot → coded copies of changed
parts → state uniforms) → `render`: backdrop, then programs vault, gate, lights, targets, clashes with
`setLookUniforms`, `setStates`, `setBeat` → blit → `EffectScene` glow (and the flash limit under Reduce Flashing).

## Package dependency graph

```text
 VisualCoreMath ◀─ VisualCoreParameters ◀─┐            (VisualCore package; nothing points back)
 VisualCoreMath ◀─ VisualCoreShaderSource ◀┤  LitShading+Lamp.swift (NEW) lives here
 VisualCoreEffectsGraph, VisualCoreDiagnostics, VisualCoreScenes, VisualCoreSimulation
        ▲                                   ▲
        │                                   └──── VisualCoreRendering (package): VisualCoreRendering (GLSL/vc/lamp.glsl
        │                                          NEW), VisualCoreEffects (EffectScene, GlowLitScene) — iOS only
 ColorVaultsCore ◀─ ColorVaultsScene (+ShaderSource, EffectsGraph, Parameters, Diagnostics)
                         ◀─ ColorVaultsExperience (+VisualCoreRendering, VisualCoreEffects: iOS only)
 VisualCoreTestSupport ◀─ ColorVaultsSceneTests, ColorVaultsExperienceTests (test targets only)
```

`ColorVaultsCore` gains nothing; no look type enters the core; `VisualCoreTestSupport` stays test-only; ProjectM
types stay out (the dependency audit's denylist names are never used as type names).

## Decisions (ADR summary)

No repository ADR is needed: the feature changes no architecture, only adds a shared function and a game look, as
every earlier round-three -05 gate did. The decisions are recorded in research.md:

| Decision | Choice | Record |
|---|---|---|
| Copy check | lift the lamp term only; six games write it inline | D0, clarify Q4/Q6 |
| Part codes | `VertexCode` scale 16, runs by merge order and exact counts; tubes re-marked by `cappedTube` | D1, Q1 |
| State uniforms | from the snapshot's records and judgement only; a turn changes uniforms, not meshes | D2, Q2 |
| Classes and constants | 12 surface cases plus the backdrop; probe fixes constants first | D3, Q3, Q7 |
| Tube sweep | `HueWheel.z12.linear(step: hue_parent + δ · s)`, pulse from the integer beat | D4, Q8 |
| Pools | hue-normalised (h ÷ Y(h)) · poolLevel · poolGlow · w(q); capped unsolved, blaze solved | D5, Q7 |
| Programs | one per part kind plus backdrop through `LitProgramSource.table`/`lookup` | D6 |
| Safety and tiers | shared glow, flash limit, governor; one beat period at 128 × 128 | D7 |
| Stills | five target stills per runtime under `stills-lit/<runtime>/` with `SHA256SUMS` | D8, Q5 |
| Encoding and refusals | "cv-look 1", constants line, one line per tier; first failure named | D9 |
| Polar Waveglass adoption | CPU twin only; GLSL kept (sealed shader pins) | D10, Q6 |
| CI group d | ≤ 30 s new test time; mirror alone after install; group e past 459 s | D11, Q10 |
| R03-G10-05 pieces | read-only; the five pieces' blob hashes recorded, re-read at the implement baseline and at the experience install | D13, Q9, analyze A5 |

## Swift ↔ GLSL boundary and fail-closed paths

- Game Swift API: [contracts/look.md](contracts/look.md); the lift: [contracts/lamp.md](contracts/lamp.md).
- Reused GLSL: `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, `vc_litLuminance` (`vc/lighting.glsl`),
  `vc_glassColour`, `vc_glassTint` (`vc/glass.glsl`), `vc_glassFilmFlat` (`vc/glassfilm.glsl`, film edge power 0),
  `vc_hueWheel` (`vc/hue.glsl`), `vc_travellingGain` (`vc/wave.glsl`), `vc_radialGradient` and
  `vc_radialBackdropQ` (`vc/radial.glsl`), `vc_vertexCode` (`vc/code.glsl`), `vc_fitLuminance` (`vc/fit.glsl`),
  `vc_srgbEncode` (`vc/color.glsl`) and the new `vc_litLamp` (`vc/lamp.glsl`). Game GLSL defines only `cv_`
  functions (`cv_floor`, `cv_tile`, `cv_pointer`, `cv_tube`, `cv_target`, `cv_warn`, `cv_shadeLinear`); a run-check
  proves no `vc_` function is defined in the game file (`cv-no-vc-copy`).
- Uniforms (names in `ColorVaultsShaders.Uniform`): the shared `u_mvp`, `u_eye` and six light uniforms
  (`LitProgramUniforms`); `u_wheel` (`HueWheel.z12.uniforms`); `u_glass` (floorTint, tileTint, filterAlbedo,
  warnTint); `u_pool` (poolLevel · poolGlow, poolRadius, poolFalloff, solvedGain); `u_core` (tubeCore, beaconCore,
  starCore, pointerCore); `u_dim` (dimLevel); `u_film` (filmMin, filmMax, filmIndex, filmShare · glassSheen capped at
  1); `u_wave` (pulseLength · tubePulse, pulseAmplitude, rhythmAmplitude, beatPeriod); `u_beat`; `u_solved`; vault
  `u_rooms[12]` (x, z, radius, hue) and `u_roomLit[12]`; gate `u_tiles[12]` and `u_pointer` (pass 0/1, hue); lights
  `u_tubes[11]` (parent hue, shift δ); targets `u_targets[11]` (stored target 0 … 12, holds 0/1); `u_counts` (rooms,
  tubes, targets); backdrop: the shared `RadialBackdropFrame` uniforms with the palette's gradient. Arrays are padded
  by the shared `UniformArrayPadding.padded(_:count:)`; constants and caps are written into the source from
  `VaultShading` (one owner).
- Fail-closed paths:
  - an invalid look, variety or tier → `VaultLookError` (`r3-g16.look`, first failing field) at construction, before
    any GL call; `look(tier: 4)` → `.tier(4)`;
  - a part whose run totals differ from its vertex count, or a tube that `cappedTube` refuses → that part is drawn
    lit with `VertexCode.uncoded` (code 0 everywhere) and its kind's entry of `u_counts` written as 0 (vault rooms,
    lights tubes, targets targets), so every vertex takes the non-emitting case of the next rule and never borrows
    chamber 0's, tube 0's or target 0's state (a gate part reads tile 0, open or filter glass, both non-emitting);
    `codeReason` names it; the shared `VertexCodeError` never reaches the drawing (mapped to `.codes(part:)`);
    `useSnapshotForTesting` asserts the uncoded part's pixels stay at or below linear luminance 0.25;
  - a code at or past its count (`u_counts`) → the part's non-emitting case (floorDark, tileOpen, pointerClosed,
    beaconDim with hue 0; lights: the warn class, implement amendment I2) — never a false glow;
  - program build or draw failure → `fallbackReason`, every lit GPU object released, the flat
    `ColorVaultsGeometryDrawing` draws (a failure there draws the clear colour only); an unknown program class →
    the `#error` fragment of `LitProgramSource.lookup` names "Color Vaults", so the compiler refuses it by name;
  - a later snapshot the cache refuses (`ColorVaultsSceneError`) → `sceneReason`, the previous picture stays;
  - a glow graph over the effect quota → `EffectScene` passes the scene through and records `lastError`; at the
    largest supported view (2,048 × 2,732 px) every tier's graph fits the default quota (host test).

## Context lifecycle

- **Threads:** look, codes, states and twin are pure, built on the caller's thread; every GL object is made, used and
  released on the main actor (`RenderScene` callbacks of `RenderHost`) with its context current.
- **Setup:** `LitDrawingLifecycle.setup` clears an earlier `fallbackReason`, observes the memory warning and builds
  the unlit fallback lazily; renderers are built on the first frame by `LitPartDrawing` (one per `VaultLitKey`
  (kind, index)), programs cached per class from the `LitProgramSource.table` built once per process.
- **Draw:** owned depth target cleared black; backdrop quad (depth writes off, centre the projection of the world
  origin through `RadialBackdropFrame.centre`); programs in order vault, gate, lights, targets, clashes; blit;
  `EffectScene` glow (tier 3: none).
- **Update:** `update(setting:)` asks R03-G16-04's `VaultSceneCache` for the snapshot at the look's tier;
  `CodedPartCache.code` recodes only parts whose source mesh changed (the turned gate's subtree, the lights, the
  clashes); room, tile, pointer, tube, target and solved values and the beat are uniforms.
- **Resize:** follows the context size (depth target, glow targets); nothing CPU-side changes.
- **Release:** teardown, memory warning and context loss release every renderer, the backdrop, the depth target and
  the glow targets (`releaseGPU()`); coded copies are CPU data and kept; retired renderers bounded by the shared
  `LitPartDrawing.retiredLimit` (16).
- **Failure:** terminal for the context (flat fallback) until the next `setup` on a new context.

## CPU and renderer isolation

`VaultLook`, `VaultPartCodes`, `VaultStateUniforms` and `VaultShading` live in the pure `ColorVaultsScene` target
(no GL, UIKit or time); the drawing reads `VaultSceneSnapshot`, `VaultLook`, the coded meshes and
`VaultStateUniforms` only and never writes play state. States come from the records (`VaultChamberRecord` hue and
lit, `VaultGateRecord` shift, filterStart, filterWidth, pinned and blocked, `VaultTargetRecord` target and holds, the
judgement text); a tile's filter flag is `HueStep(i).isOnArc(from: filterStart, width: filterWidth)` on the CPU;
GLSL never decides an arc, a light or a judgement. A test draws 10 lit frames and compares
`ColorVaultsPlay.fingerprint` (ColorVaultsPlay.swift:191) before and after.

## Numeric stability

- **Codes:** code ÷ 16 is exact in Float; the decode rounds and clamps (`VertexCode.code(uvx:scale:)` and
  `vc_vertexCode`), so interpolation inside one run returns its code; the largest code over the curriculum is 12 (the
  pointer), 11 for the vault, 10 for lights, 5 for targets (model), all below 16.
- **Pool distance:** q = |(x, z) − (room x, room z)| ÷ room radius; radii are 4 · 0.38^d ≥ 0.219488 (d ≤ 3), so the
  division is safe; q is clamped to 0 … 1 for the film; the pool weight is the shared `RadialGradient`
  (inner 1, outer 0, radius poolRadius, falloff poolFalloff) whose `color(at:)` clamps and guards `pow(0, f)`.
- **Hue normalisation:** pools use integer room hues only; Y(h) ∈ 0.347688 … 0.399212 over the 12 steps (model), so
  h ÷ Y(h) is bounded by 0.828057 ÷ 0.351070 = 2.358668 per channel; the solved centre's luminance stays at most
  0.96 < 1, so the shared fit never turns a pool white; where a channel of the solved centre exceeds 1 (up to about
  1.98 in red), `LitShading.fitted` / `vc_fitLuminance` mix it towards its grey at equal luminance, so the pool
  keeps its hue angle and luminance but loses some chroma at the centre; twin and GPU apply the same fit (parity).
- **Tube sweep:** s = uv.y ∈ [0, 1] (arc-length fraction of `Mesh.tube`; caps re-marked exactly 0 and 1); the step
  hue_parent + δ · s ≤ 22 keeps the wheel angle below two turns; `vc_hueWheel` reduces it modulo the steps.
- **Beat:** an integer reduced modulo the period (60 … 720) on the CPU before the uniform; the wave phase is reduced
  modulo 1 before `sin` (shared); Reduce Motion writes 0.
- **Caps:** `capLuminance` divides by `max(luminance, 1e-5)`; normals and views below squared length 1e-20 take the
  shared zero guards; the glass film uses `vc_glassFilmFlat` so `pow(0, 0)` is never evaluated on the GPU.
- **Twin vs GPU:** twin in Double, GPU in highp float; bound 2/255 per 8-bit channel; zero-vector cells tested
  separately; the lamp lift is bit-identical to the inline Swift sites (same operations in the same order; Swift does
  not contract floating-point operations), asserted by `LitLampTests`.

## Pre-mortem: Chromatic logic visual complexity

Six months on, the failure looks like this: the twelve hues of every room, wheel and tube read as rainbow noise, so
the player cannot tell which hue a room shows; the pools wash out the faceted floors and the rooms look like flat
discs; filter tiles and open tiles differ only in hue saturation, which colour-blind players cannot see; the tube
sweep is read as a rendering gradient bug instead of the gate's turn; the warning red of a clash is confused with
wheel hue 0 (linear (0.828, 0.227, 0.176)) or 11, so a red beacon looks like a failure; depth-3 rooms (about 11 px in
a 256-px still) turn into mush at tier 2–3; the solved blaze floods the frame and hides which target held.

Mitigations: hue is never the only signal — filter tiles stand 0.18 r against 0.06 r and are dark (≤ 0.07) against
clear glass (≤ 0.20); passing pointers are soft lamps (≤ 0.25) against steel (≤ 0.07) and pinned gates are cubes;
targets carry R03-G16-04's glyph shapes and marks and differ by glow (held) against ≤ 0.25 (dim); warnings are capped
at 0.25 and never emit, and are bars or a star, never a hue glyph; the pool is capped with the floor at 0.25 until
solved and weighted by a radial falloff (mean 0.374705 over a hexagon) so the facets and the film rings stay visible;
the tube sweep starts exactly at the parent room's hue and ends exactly at the child's (722 of 722 tubes, model) and
the pulse runs parent → child, so the sweep reads as travel; tier 2–3 drop film and pulse first and keep hues, pools,
tile heights and pointer shapes; the glow threshold 0.55 sits above every cap (soft start 0.275 > 0.25), radius ≤ 8 px
at tier 0, and the backdrop stays below 5 % luminance. Early warnings: the cv-081 target still (4 dark floors, a held
dark target, 4 closed pointers), the cv-001 start check (a dim beacon and a clash) and SC-002's class order.

## Polar Waveglass adoption path (clarify Q6)

1. Agent A drafts the seven CPU sites of `WaveglassShading.swift` as `LitShading.lamp(...)` calls (pointer, rim, held
   bead, held gate, misplaced bead in the unhighlighted path; pointer and misplaced bead in the highlight path), with
   `spec` passed as the specular colour; the GLSL file `PolarWaveglassShaders.swift` is not touched.
2. The ten pin-hold checks, run-check rows 14 … 23 (all must exit 0; else both Polar Waveglass paths are reverted by
   `pw-revert` and research D10 records why). `manifest-pw-write` counts among them (analyze P11): it is the step
   that keeps the manifest with the packaged edit, so its failure withdraws the adoption like a changed pin:
   - `pw-no-lamp-copy`: no inline lamp term is left in `WaveglassShading.swift`;
   - `pw-unchanged`: `--filter PolarWaveglassLook` passes with the pinned look digest `3a74d7d8…ec40b1d`;
   - `pw-glsl-untouched`: the experience sources, experience tests and the six stored still folders are unchanged;
   - `pw-sim-27`, `pw-sim-26`: the parity grids, the lit still tests and the golden-frame tests (19 shader pins, 21
     golden frames) pass; `pw-stills-27`, `pw-stills-26`: the redrawn lit stills equal the stored ones at limit 0;
   - `manifest-pw-write` then `manifest-pw`: the manifest's file hash of `WaveglassShading.swift` is refreshed
     (rule "package manifest after packaged edit"); `pw-shader-pins`: lines 342 … 364 of the manifest (schema and the
     19 shader pins) equal those at the plan baseline.
3. The adoption, the manifest, the lift, its baseline line, its tests and the lift paragraphs of
   `Packages/VisualCore/README.md` and `Packages/VisualCoreRendering/README.md` are one commit (API baseline with the
   source; analyze P3), pushed after `prepush_scan.py`.

## CI group d timing plan (clarify Q10)

- Group d filter today (`.github/workflows/ci.yml:324–325`): `SpectrumGarden|SurfaceSonata|InterferenceOrchard|
  PolarWaveglass|ColorVaults`; last local mirror 396.3 s (`R03-G16-04.ci-mirror-d`).
- New host test time in group d: the Color Vaults look suites, predicted 5 … 12 s (research D11), budget 30 s;
  Polar Waveglass's adoption adds no test. `LitLampTests` run in the VisualCore job, not in group d.
- `ci-mirror-d` runs alone after the install (no other swift, xcodebuild or script-tests run; checked with `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` first). Predicted 405 … 430 s.
- 432 … 459 s: research records a warning; nothing moves. Above 459 s: the heaviest game of group d (by one per-game
  run each, `ci-time-<game>`, conditional) moves to a new group e (its own matrix entry with a dated comment, its
  mirror `ci-mirror-e`, then `ci-mirror-d-r2`), never to group b or c; tests are never shortened to fit.
- ci.yml is a shared file: the lead edits it only after R03-G17-04's T-024/T-025 and R03-G23-02's T-026/T-027 ci.yml
  windows have closed (R03-G23-02 analysis A1). R03-G23-02's T-027 may itself move a game into group d or open a
  group e; the receiving group is then the next free letter (e, else f), and the per-game runs cover every game of
  group d's committed filter (analyze A6).

## Host SwiftPM commands, simulator matrix and device automation

- Host: `swift test --package-path Packages/VisualCore --filter LitLampTests`; `--filter VisualCoreShaderSourceTests`;
  `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLookProbeTests`; `--filter
  ColorVaultsLook --skip ColorVaultsLookPinTests` (RECORD runs); `--filter ColorVaultsLookPinTests`; `--filter
  ColorVaultsSceneTests` (the whole target: scene, pin-set, look, look pins and both probes); `--filter
  PolarWaveglassLook`.
- `--filter` is a regular expression over `<target>.<suite>/<test>`: `ColorVaultsLook` selects the suites
  `ColorVaultsLookTests`, `ColorVaultsLookPinTests` and `ColorVaultsLookProbeTests` of target `ColorVaultsSceneTests`
  only; the 200-scene sweep is one `static let` of `ColorVaultsLookTests` (agent C's file; one computation per
  process). The probe is single-phase (analyze P2): it is installed before C's file, reads only committed shared code,
  and prints the run lengths and class luminances; `PROBE codes`, `PROBE tubes` and `PROBE classes` come from C's
  suite.
- Write switch: `TEST_RUNNER_VC_WRITE_STILLS` holds the folder's absolute path (the repository root joined with the
  relative folder of the table), exported in the shell for that run only and never in an argv (the simulator test
  process does not run in the repository, so a relative folder would not resolve; the R03-G16-04 practice); the
  run-check records the argv only, so no home path enters the evidence.
- Replay proof (spec §Replay): `ColorVaultsLitStillTests` replays each still level's stored witness turns from its
  start through `ColorVaultsReplay`, asserts the reached setting equals the stored target and that the still drawn
  from it has the same PNG digest as the stored-target still (`PROBE replay-still <id> sha256=<hex>`).
- Simulator matrix: iOS 27.2 (`sim-27.2`) and iOS 26.5 (`sim-26.5`), run in parallel (separate DerivedData per
  destination); no system accessibility audit (`VC_RUN_AUDITS` unset); every run bounded by run-check `--timeout 540`
  (`xcodebuild_package.py` has no own limit; xcodebuild bounds each test at 180 s).

| Run | Package | Only-testing | Write switch |
|---|---|---|---|
| `host-rendering-parity`, `-26` | VisualCoreRendering | `LampParityTests`, `ShaderBundleTests`, `LitProgramSourceExpandedTests`, `SaturateParityTests` | none |
| `pw-sim-27`, `pw-sim-26` | ExperiencesRound03 | `PolarWaveglassLookParityTests`, `PolarWaveglassLitStillTests`, `PolarWaveglassGoldenFrameTests` | `.autonomy/private/r03g1605-pw/<runtime>` |
| `sim-27`, `sim-26` | ExperiencesRound03 | `ColorVaultsSceneTests`, `ColorVaultsExperienceTests` | none (the flat still test would write `cv-0X1.png` too) |
| `stills-27`, `stills-26` | ExperiencesRound03 | `ColorVaultsExperienceTests/ColorVaultsLitStillTests` alone | `docs/apps/color-vaults/stills-lit/<runtime>` |

The stored lit stills are the final render (backdrop, parts, tier-0 glow); the class order of SC-002 is measured on a
second draw of the same frame before the glow pass (spec FR-014). `pw-sim-27`/`-26` also run
`PolarWaveglassGoldenFrameTests`, which write `golden-<key>.png` into the same private folder, so `pw-stills-27`/`-26`
name the five lit ids with `--ids`.

- Device automation: prepared, disabled (Technical Context). No device task: tasks.md's header lists the D1 → D2 →
  D3 measurements for the device campaign, which starts only after `guard-device` passes (analyze P1).

## Run-checks

Every check: `python3 scripts/migration_ledger.py run-check --gate R03-G16-05 --name <name> [--timeout 540] -- <argv>`
with exactly this argv: argument lists only (no `bash -c`, `python3 -c` or pipe), relative paths only, the write
switches in the shell environment. A check whose argv does not start with `timeout 540` takes run-check's
`--timeout 540`, except the three script-test runs (rows 46 … 48), which take `--timeout 900` (run-check's own option
before `--`; its default is 600 s, `scripts/migration_ledger.py:836`; the R03-G23-02 T-031 practice; analyze P6): they
are no build, and row 48's estimate of 320 … 340 s leaves little margin below 540 s. The `|` inside a `--filter` value
is regular-expression alternation inside one argument (escaped in the table), not a shell pipe. Absence checks use
`git grep --no-index -L` (exit 0 exactly when the file lacks every pattern). Reruns take the next free `-rN`; RECORD
reruns take `host-look-a3`, `-a4` … . `catalog` is last, after any `planning_index.py build`. 50 planned checks (plus
conditional ones, below). Times are estimates from the recorded runs of R03-G16-04, R03-G10-05, R03-G09-05 and
R03-G08-06.

| # | Name | Argv | Expected | Est. s |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat efdc13929 -- Packages/ExperiencesRound03/ColorVaults Packages/ExperiencesRound03/PolarWaveglass Packages/VisualCore/Sources/VisualCoreShaderSource Packages/VisualCore/Tests/VisualCoreShaderSourceTests Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift docs/apps/color-vaults docs/apps/polar-waveglass docs/api` | exit 0, no output | < 1 |
| 2 | `r1005-pieces` | `git diff --exit-code --stat 6114df2c3 -- Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitProgramTable.swift Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/glassfilm.glsl Packages/VisualCoreRendering/Sources/VisualCoreRendering/RadialBackdropFrame.swift Packages/VisualCore/Sources/VisualCoreShaderSource/UniformArrayPadding.swift Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting.swift` | exit 0 (blobs `fe047d1a…`, `4f70b7c9…`, `646d181e…`, `5ecfbb1d…`, `35af181d…`, research D13) | < 1 |
| 3 | `api-before` | `python3 scripts/check_public_api.py` | "public declarations: 6513; undocumented: 0" | 0.5 |
| 4 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1605-cv-api-before.txt --update` | prints the count before (gitignored file) | 0.1 |
| 5 | `host-shader-source` | `timeout 540 swift test --package-path Packages/VisualCore --filter LitLampTests` | 4 tests pass | 20 … 60 |
| 6 | `host-shader-source-all` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests` | every shader-source test passes | 20 … 60 |
| 7 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreShaderSource` | 0 undocumented | 1 |
| 8 | `documented-api-rendering` | `python3 scripts/check_documented_api.py --sources Packages/VisualCoreRendering/Sources/VisualCoreRendering` | 0 undocumented | 2.5 |
| 9 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression in the new files | 10 … 40 |
| 10 | `api-update` | `python3 scripts/check_public_api.py --update` | baseline rewritten; diff +3 lines (`lamp`, `vec2Floats:`, `vec4Floats:`; I1), none removed | 0.5 |
| 11 | `api` | `python3 scripts/check_public_api.py` | "public declarations: 6516; undocumented: 0" (I1) | 0.5 |
| 12 | `host-rendering-parity` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing VisualCoreRenderingTests/LampParityTests VisualCoreRenderingTests/ShaderBundleTests VisualCoreRenderingTests/LitProgramSourceExpandedTests VisualCoreRenderingTests/SaturateParityTests VisualCoreRenderingTests/ShaderProgramVectorArrayTests --result-name r03g1605-lamp-27` | lamp parity ≤ 2/255, `vc/lamp.glsl` bundled and compiles alone and together, vector arrays (I1), 0 leaks | 35 … 70 |
| 13 | `host-rendering-parity-26` | as 12 with `sim-26.5`, `--result-name r03g1605-lamp-26` | as 12 | 35 … 70 |
| 14 | `pw-no-lamp-copy` | `git grep --no-index -L -F -e "* (albedo * lit + SIMD3<Double>(repeating:" -- Packages/ExperiencesRound03/PolarWaveglass/Scene/WaveglassShading.swift` | exit 0 (file listed: no inline lamp left) | < 1 |
| 15 | `pw-unchanged` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassLook` | every test passes; look digest `3a74d7d8…ec40b1d` | 60 … 200 |
| 16 | `pw-glsl-untouched` | `git diff --exit-code --stat efdc13929 -- Packages/ExperiencesRound03/PolarWaveglass/Experience Packages/ExperiencesRound03/PolarWaveglass/ExperienceTests docs/apps/polar-waveglass/stills docs/apps/polar-waveglass/stills-lit docs/apps/polar-waveglass/stills-golden docs/apps/polar-waveglass/stills-guide docs/apps/polar-waveglass/stills-input docs/apps/polar-waveglass/stills-persistence` | exit 0 | < 1 |
| 17 | `pw-sim-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PolarWaveglassExperienceTests/PolarWaveglassLookParityTests PolarWaveglassExperienceTests/PolarWaveglassLitStillTests PolarWaveglassExperienceTests/PolarWaveglassGoldenFrameTests --result-name r03g1605-pw-27` | parity grids ≤ 2/255, 19 shader pins and 21 golden frames equal, digest printed | 90 … 200 |
| 18 | `pw-sim-26` | as 17 with `sim-26.5`, `--result-name r03g1605-pw-26` | as 17 | 90 … 200 |
| 19 | `pw-stills-27` | `python3 scripts/compare_stills.py --a .autonomy/private/r03g1605-pw/ios27 --b docs/apps/polar-waveglass/stills-lit/ios27 --ids pw-001 pw-021 pw-041 pw-061 pw-081 --limit 0` | 5 stills, maxdiff 0/255 | < 1 |
| 20 | `pw-stills-26` | `python3 scripts/compare_stills.py --a .autonomy/private/r03g1605-pw/ios26 --b docs/apps/polar-waveglass/stills-lit/ios26 --ids pw-001 pw-021 pw-041 pw-061 pw-081 --limit 0` | 5 stills, maxdiff 0/255 | < 1 |
| 21 | `manifest-pw-write` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass --write` | one file hash refreshed | < 1 |
| 22 | `manifest-pw` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass` | exit 0 | < 1 |
| 23 | `pw-shader-pins` | `python3 scripts/compare_line_range.py efdc13929 docs/apps/polar-waveglass/package-manifest.json 342 364` | exit 0 (schema and 19 pins equal) | < 1 |
| 24 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLookProbeTests` | 2 tests; run lengths 36/60/145/380/209 … 36/24/37/92/45; class luminances (research D3) | 40 … 150 |
| 25 | `build-scene` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds | 30 … 120 |
| 26 | `host-look` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLook --skip ColorVaultsLookPinTests` | all pass; `PROBE cv-look-digest <hex>` printed | 25 … 120 |
| 27 | `host-look-a2` | as 26 | same digest as 26 (RECORD rule) | 25 … 120 |
| 28 | `host-look-pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLookPinTests` | pinned digest equal, no RECORD | 15 … 60 |
| 29 | `host-look-all` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests` | scene, pin-set, look, look-pin and probe suites pass; R03-G16-04 scene digests unchanged | 90 … 200 |
| 30 | `cv-scene-pins` | `python3 scripts/compare_line_range.py efdc13929 Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 202 206` | exit 0 | < 1 |
| 31 | `cv-no-lamp-copy` | `git grep --no-index -L -F -e "lit + SIMD3<Double>(repeating:" -e "base + SIMD3<Double>(repeating:" -- Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift` | exit 0 | < 1 |
| 32 | `cv-no-vc-copy` | `git grep --no-index -L -E -e "(vec3\|float\|vec2\|vec4\|int) vc_[A-Za-z]+\(" -- Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift` | exit 0 (no shared GLSL function redefined) | < 1 |
| 33 | `sim-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorVaultsSceneTests ColorVaultsExperienceTests --result-name r03g1605-sim-27` | parity grids ≤ 2/255 (17 planned; 30 as installed: 18 class and 12 zero-vector grids, I3), digest equal to host, uniform vectors ≤ 44 per program, safety, fallback, leaks 0 | 180 … 320 |
| 34 | `sim-26` | as 33 with `sim-26.5`, `--result-name r03g1605-sim-26` | as 33 | 180 … 320 |
| 35 | `stills-27` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorVaultsExperienceTests/ColorVaultsLitStillTests --result-name r03g1605-stills-27` | 5 lit PNGs written (final render), `PROBE lit-still` and `PROBE replay-still` lines | 40 … 90 |
| 36 | `stills-26` | as 35 with `sim-26.5`, `--result-name r03g1605-stills-26` | as 35 | 40 … 90 |
| 37 | `stills-compare` | `python3 scripts/compare_stills.py --dir docs/apps/color-vaults/stills-lit` | 5 stills, each ≤ 2/255 | < 1 |
| 38 | `stills-compare-sums` | `python3 scripts/compare_stills.py --dir docs/apps/color-vaults/stills-lit` (after `SHA256SUMS` are written) | both `SHA256SUMS: ok (5 stills)` | < 1 |
| 39 | `g1604-stills-unchanged` | `git diff --exit-code --stat efdc13929 -- docs/apps/color-vaults/stills` | exit 0 | < 1 |
| 40 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1605-cv-api.txt --update` | count before + new (contract), 0 undocumented | 0.1 |
| 41 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression | 10 … 120 |
| 42 | `ci-mirror-d` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGarden\|SurfaceSonata\|InterferenceOrchard\|PolarWaveglass\|ColorVaults` (alone) | ≤ 459 s (warning above 432 s) | 405 … 430 |
| 43 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 steps pass | 25 … 60 |
| 44 | `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | 4 steps pass | 30 … 90 |
| 45 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 1 |
| 46 | `script-tests-a` | `python3 scripts/test_scripts.py -k __main__.[A-L]*` (alone; run-check `--timeout 900`) | exit 0 | 50 … 260 |
| 47 | `script-tests-b` | `python3 scripts/test_scripts.py -k __main__.[M-Z]*` (alone; run-check `--timeout 900`) | exit 0 | 25 … 35 |
| 48 | `script-tests-c` | `python3 scripts/test_scripts.py -k tool_tests_*` (alone; run-check `--timeout 900`) | exit 0 | 320 … 340 |
| 49 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state recorded in research | 1 |
| 50 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | exit 0 | 0.1 |

Conditional checks (only when their condition occurs; each named in tasks.md): `host-look-a3`, `-a4` … (a RECORD run
failed or disagreed); `probe-a2` … (a probe rerun after tuning); `ci-time-<game>` (one `timeout 540 swift test
--package-path Packages/ExperiencesRound03 --filter <Game>` per game of group d's committed filter, named by the
game's kebab-case slug: `ci-time-spectrum-garden`, `ci-time-surface-sonata`, `ci-time-interference-orchard`,
`ci-time-polar-waveglass`, `ci-time-color-vaults`, plus the slug of any game another gate added; analyze P7) and
`ci-mirror-e`, `ci-mirror-d-r2` (group d above 459 s; `ci-mirror-f` instead of `-e` when another gate opened group e,
analyze A6); `pw-revert` (when a pin-hold check fails and the adoption is withdrawn: both
`Packages/ExperiencesRound03/PolarWaveglass` and `docs/apps/polar-waveglass` are restored from `efdc13929` with `git
checkout efdc13929 -- <path>`, no history rewrite, then the check `git diff --exit-code --stat efdc13929 --
Packages/ExperiencesRound03/PolarWaveglass docs/apps/polar-waveglass` proves the twin and the manifest restored);
`r1005-pieces-r2` (row 2's argv at the experience install, T-035, run only when `git log -1 --format=%h
6114df2c3..HEAD --` over row 2's five paths prints a commit: its exit 1 records the change, which is then read and
adopted; analyze P4). Estimated total of the 50 planned checks run one after another:
about 2,700 … 4,300 s; the two runtimes run in parallel, so the wall time is about 2,300 … 3,600 s.

API baseline counts: `docs/api/visualcore-public-api.txt` has 6,514 lines today, a one-line `#` header plus 6,513
declaration lines ("public declarations: 6513", read on 2026-12-26). The lift adds exactly one line, the first line of
`lamp`'s declaration (`VisualCoreShaderSource | func | public static func lamp(colour: SIMD3<Double>, albedo:
Double, base: SIMD3<Double>, specular: SIMD3<Double>,`): 6,514 declarations in a file of 6,515 lines.

## Order of work

1. `baseline`, `r1005-pieces`, `api-before`, `documented-decls-before`; the install window opens only when `pgrep -fl
   'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing; it is checked again before each install.
2. The lift (agent A drafts; the lead installs): `host-shader-source`, `host-shader-source-all`, `documented-api`,
   `documented-api-rendering`, `type-check-scan-vc`, `host-rendering-parity` and `-26` (parallel); the PW adoption
   checks 14 … 23; `api-update` reviewed to +1 line, `api`. One commit with the lift, its tests, the
   `ShaderBundleTests` include line, the baseline line, the PW twin and its manifest, and the lift paragraphs of both
   package READMEs (analyze P3); push after the scan.
3. `Package.swift` dependencies and the probe (lead): `probe` fixes the class constants and run lengths (acceptance
   in research D3); research D3 and this plan's §Implementation decisions get the values.
4. Agents B, C, D and E draft against the contract at the same time as agent A (disjoint files); the lead installs
   B and C, runs `build-scene`, `host-look`, `host-look-a2`, pins the digest only when two exit-0 runs on one tree
   print equal values, then `host-look-pin`, `host-look-all`, `cv-scene-pins`, `cv-no-lamp-copy`; commit (pushed
   only after `ci-mirror-d`, step 6; the lift and probe commits are pushed at once; analyze P5).
5. The lead installs D and E: `cv-no-vc-copy`, `sim-27` and `sim-26` in parallel (digest equal to the host),
   `stills-27` and `stills-26` in parallel with the write switch; `SHA256SUMS` written in each folder
   (`shasum -a 256 cv-001.png cv-021.png cv-041.png cv-061.png cv-081.png`, run inside the folder, not a run-check);
   `stills-compare`, `stills-compare-sums`, `g1604-stills-unchanged`; commit the 10 PNGs and 2 `SHA256SUMS` (pushed
   with the scene commit after `ci-mirror-d`).
6. `documented-decls`, `type-check-scan`, `ci-mirror-d` alone (D11), `reference-1`, `reference-2`.
7. README (R03-G16 row, date), `docs/automatedtesting.md` (look suites, probe, lit stills, the lamp parity); the two
   package READMEs, written in the lift commit (step 2), are checked: `Packages/VisualCore/README.md`'s
   VisualCoreShaderSource row names `LitShading.lamp` and `vc/lamp.glsl`, `Packages/VisualCoreRendering/README.md`'s
   paragraph after "Base lighting (R03-G02-05)" names `vc/lamp.glsl` and `vc_litLamp` (analyze P3); `docs`;
   `script-tests-a/b/c` alone (no run-check or tick meanwhile); push; `ci-read`.
8. `/speckit-converge` and `/speckit-implement` until nothing is appended; after any edit to `ColorVaults/SceneTests`
   once the pin is written, the next free `host-look-rN` and `host-look-pin-rN`; `catalog` last; seal and record.

`python3 scripts/prepush_scan.py` runs after every commit; evidence holds relative paths only.

## Parallel work and ownership

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `ShaderBundleTests.swift` (one line), probe, API baseline, PW manifest, `ci.yml` (only if D11 triggers), READMEs (root, VisualCore, VisualCoreRendering), testing doc, stills, `SHA256SUMS`, pins, ledger | installs, runs, ticks, commits |
| Agent A (lift) | `LitShading+Lamp.swift`, `LitLampTests.swift`, `vc/lamp.glsl`, `LampParityTests.swift`; the `WaveglassShading.swift` adoption draft | the shared lamp, its tests and the PW twin adoption |
| Agent B (CPU twin and look) | `ColorVaultsLook.swift`, `VaultPartCodes.swift`, `VaultShading.swift` | look, table, refusals, codes, states, twin |
| Agent C (host tests) | `ColorVaultsLookTests.swift` | host tests over the curriculum, twin bounds, refusals |
| Agent D (GLSL sources and drawing) | `ColorVaultsShaders.swift`, `ColorVaultsLitDrawing.swift` | GLSL mirror of the twin, lit drawing, fallback |
| Agent E (still tests) | `ColorVaultsLookParityTests.swift`, `ColorVaultsLitStillTests.swift` | parity grids, stills, glow band, flashes, fallback, leaks |

Agents draft in isolated scratch copies, never build, commit or push; they hand each file over as a separate file;
the lead installs, builds, retests every agent result (an agent's report is not evidence), ticks and commits. At
most five agents run at once here (one writer per file).

## Implementation decisions

Recorded at implement (2026-12-26) and reconciled with `HEAD` at T-R03G1605-046. Every figure is read from a
run-check log or attestation (`.autonomy/logs/migration/R03-G16-05.<name>.log`,
`.autonomy/migration/checks/R03-G16-05.<name>.json`, `elapsed_seconds`).

- Probe (T-016, `probe-r2`, exit 0, 15.2 s; 2 tests in 1 suite; the first `probe` exited 1 at link time before
  T-016's `Package.swift` diff): run lengths per detail row 0 … 3 (hexagon, tile, sphere, cube, tube)
  36/60/145/380/209, 36/48/101/212/135, 36/36/65/212/77, 36/24/37/92/45, equal to research D1; class luminances,
  backdrop centres and glow reaches as listed in research D3 ("Probe at implement"); every class inside D3's
  acceptance at the proposed constants.
- Tuned constants: none. `VaultShading`'s constants (`VaultShading.swift:46` … `:61`) and the standard table
  (`ColorVaultsLook.swift:479` … `:520`) are the proposed values; the model's proposed digest stands.
- Look digest: `5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30`, printed by `host-look` and
  `host-look-a2` (equal, RECORD rule), pinned at `ColorVaultsLookTests.swift:82` and equal to the model digest (:170);
  `host-look-pin`, `sim-27` and `sim-26` print the same value (3 of 3 platforms).
- Host times: `host-look` 18.9 s and `host-look-a2` 17.1 s (32 tests in 2 suites, 8.8 s of test time each; `PROBE
  codes 200 1275278 0`, `PROBE tubes 722 0`); `host-look-pin` 10.6 s (1 test); `host-look-all` 70.1 s (61 tests in
  6 suites, 62.0 s of test time). Lift: `host-shader-source` 6.4 s (`LitLampTests`, 4 tests), `host-shader-source-all`
  2.9 s.
- Simulator times: `sim-27` 148.8 s and `sim-26` 148.0 s (run as a parallel pair; `ColorVaultsSceneTests` 61 tests
  in 6 suites, 91.2 s and 88.3 s; XCTest 19 = `ColorVaultsLookParityTests` 6 + `ColorVaultsLitStillTests` 13; the
  flat `ColorVaultsStillTests` 3); `stills-27` 50.2 s and `stills-26` 51.3 s (13 tests each); `stills-compare-sums`
  worst 0/255 over 5 stills, both `SHA256SUMS: ok`; lift parity `host-rendering-parity` 27.3 s and `-26` 25.0 s
  (`PROBE lamp-parity 0`, `PROBE vector-arrays u_quad size 2 u_pair size 3`).
- Parity grids (both runtimes, identical lines): 18 class grids (12 surface cases with floorLit solved and unsolved
  and the tube at beats 0 and 120, plus the backdrop in 5 palettes), worst 1/255 (beaconDim, floorLit-solved,
  pointerClosed, pointerPass), and 12 zero-vector grids de-duplicated by class and solved flag (I3), worst 1/255
  (zero-tube); all within 2/255. `PROBE flash 0`; `PROBE reduce-flashing cv-081 0.542`; `PROBE reduce-motion cv-081
  true true`; `PROBE lit-lifecycle true true true true`.
- Mirror: `ci-mirror-d` 442.8 s, exit 0, alone, in the 432 … 459 s warning band, so nothing moves (research D11).
- Uniform vectors per program as compiled (`PROBE uniform-vectors`, equal on iOS 27.2 and 26.5): vault 41, gate 29,
  lights 28, targets 28, clashes 16, backdrop 5, each ≤ 44 (model 44, 33, 31, 31, 20, 4). The part programs share
  `u_eye`, the six light uniforms and `u_wheel`, `u_glass`, `u_pool`, `u_core`, `u_dim`, `u_film`, `u_wave`,
  `u_beat`, `u_solved`, `u_counts` (17 vectors, not the model's 20); vault adds `u_rooms[12]` and `u_roomLit[12]`
  (41), lights `u_tubes[11]` (28), targets `u_targets[11]` (28). The gate and clashes branches of `partMain` never
  read `u_counts` (`ColorVaultsShaders.swift:410` … `:421`, `:444` … `:445`), so the compiler drops it: gate 16 +
  `u_tiles[12]` + `u_pointer` = 29, clashes 16. The backdrop program has five active uniforms (`u_centre`,
  `u_halfDiagonal`, `u_inner`, `u_outer`, `u_radial`; the model counted four).
- Documented declarations: Color Vaults `documented-decls` 390, 0 undocumented (`documented-decls-before` 303; +87,
  equal to T-002's contract compile; analyze's text scan planned 391, A4); VisualCore `api` 6,516, 0 undocumented
  (6,513 before; +3 with I1).
- Polar Waveglass adoption kept (research D10): `pw-unchanged` 43.9 s, 31 tests in 2 suites, look digest
  `3a74d7d8…ec40b1d`; `pw-sim-27` 69.4 s, `pw-sim-26` 70.0 s; `pw-stills-27`, `-26` 0/255; `pw-shader-pins`,
  `pw-glsl-untouched`, `pw-no-lamp-copy`, `manifest-pw-write`, `manifest-pw` exit 0.
- Reference regression: `reference-1` 25.4 s (3/3 steps), `reference-2` 32.5 s (4/4 steps).
- R03-G10-05 pieces: unchanged since `6114df2c3` at the install (T-035; research D13).

## Complexity Tracking

None.
