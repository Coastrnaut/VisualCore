# Implementation Plan: R03-G02-05 — Ripple Clockwork: GLSL lighting and post-processing visual signature

**Branch**: `r03-g02-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

Under the owner ruling of 2026-12-03, the generic pieces go into VisualCore first and the game adds only what is its
own:

- **VisualCore (pure, VisualCore package):**
  - `VisualCoreDiagnostics/FrameTimeGovernor.swift` — the frame-time level stepper (research D5).
  - `VisualCoreShaderSource/LitShading.swift` — `LitLight` and the base lighting CPU twin (research D6).
- **VisualCoreRendering:** `GLSL/vc/lighting.glsl` — `vc_litBase` and `vc_capLuminance`, with a simulator parity test.
- **`RippleClockworkScene`** (pure):
  - `RippleClockworkLook.swift` — `ClockLook`, `ClockGlow`, `ClockLookTable`, `ClockLookError` (`r3-g02.look`), digest,
    glow graph; `ClockColorRole.linear` (the twin needs the role colours in the pure target).
  - `ClockShading.swift` — the twin of the six part classes on top of `LitShading` and `SurfaceShading`.
  - `ClockRippleSheet.swift` — heights, normalised height and the sheet mesh (research D3).
- **`RippleClockworkExperience`** (iOS):
  - `RippleClockworkShaders.swift` — GLSL ES sources, one shading function, `RC_CLASS` define.
  - `RippleClockworkLitDrawing.swift` — a `RenderScene` with one `ShaderMeshRenderer` per part plus the sheet, an owned
    depth target, wrapped in `EffectScene`; falls back to `RippleClockworkGeometryDrawing` on a build failure.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency) and GLSL ES 3.00 through the shared `ShaderLibrary`.
- **Dependencies:**
  - `RippleClockworkScene` gains VisualCoreShaderSource, VisualCoreEffectsGraph, VisualCoreParameters and
    VisualCoreDiagnostics (all pure products of the VisualCore package).
  - `RippleClockworkExperience` gains VisualCoreEffects (iOS only).
- **Storage:** none. The look table is code; the governor's level is not persisted; stills only under
  `VC_WRITE_STILLS` (passed as `TEST_RUNNER_VC_WRITE_STILLS` in the environment, never in the run-check argv).
- **Host testing:**
  - `swift test --package-path Packages/VisualCore --filter "FrameTimeGovernorTests|LitShadingTests"`
  - `swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkLookTests`
- **Simulator testing (matrix: iOS 27.2 and 26.5):**
  - `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package
    --destination sim-27.2|sim-26.5 --action test --only-testing VisualCoreRenderingTests/LightingParityTests`
  - `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
    --destination sim-27.2|sim-26.5 --action test --only-testing RippleClockworkLookTests
    RippleClockworkExperienceTests`
- **Target platforms:** iOS 26+; macOS 15 host (experience target empty there).
- **Performance goals:** twin grids (6 × 4,096 cells) well under 1 s on the host; sheet rebuild about 34 k sines; the
  governor O(1) per frame; GPU cost device-only.
- **Constraints:** colour ≤ 1 per channel; glow intensity ≤ 1.5; glow targets within the shared quota; one writer per
  file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth about 29 MB, two
  half-size blur targets at tier 0 about 14 MB (tier 2 quarter-size about 3.6 MB, tier 3 none), ripple sheet under
  0.3 MB.
- **XcodeGen:** unchanged; the app links the experience only at X-R03-G02.
- **Device automation:** prepared but disabled; frame time, thermal behaviour and look on D1–D3 after
  ImplementationLock-100.
- **Deterministic fixtures:** none on disk; digests and expected tier traces are literals in the tests.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in the experience package and shared packages only |
| Visuals are code (IV) | pass: GLSL and procedural meshes; no textures or assets |
| One renderer (IV) | pass: `ShaderMeshRenderer` and `EffectScene` on the GL path |
| Reuse; pure logic in packages (XIII) | pass: governor and base lighting lifted into VisualCore; shared surface terms, emissive pass, flash limit reused |
| Public API discipline | pass: `///` docs, API baseline update, documented-API check, two-chunk reference regression |
| Truth separate from picture | pass: drawing and sheet read snapshots and settings; fingerprint test |
| Accessibility | pass: Reduce Flashing halves the glow and adds the flash limit; hues kept per tier |
| Evidence (IX) | pass: host and simulator run-checks; GPU cost device-only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: grids, 5 stills, 60 ticks at 128 px |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreDiagnostics/FrameTimeGovernor.swift          (agent A) new
Packages/VisualCore/Sources/VisualCoreShaderSource/LitShading.swift                 (agent A) new
Packages/VisualCore/Tests/VisualCoreDiagnosticsTests/FrameTimeGovernorTests.swift   (agent A) new
Packages/VisualCore/Tests/VisualCoreShaderSourceTests/LitShadingTests.swift         (agent A) new
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/lighting.glsl      (agent A) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LightingParityTests.swift (agent A) new
Packages/VisualCore/README.md, Packages/VisualCoreRendering/README.md, docs/api/*   (lead) docs and baseline
Packages/ExperiencesRound03/Package.swift                                           (lead) dependencies
Packages/ExperiencesRound03/RippleClockwork/Scene/RippleClockworkLook.swift         (agent B) new
Packages/ExperiencesRound03/RippleClockwork/Scene/ClockShading.swift                (agent B) new
Packages/ExperiencesRound03/RippleClockwork/Scene/ClockRippleSheet.swift            (agent B) new
Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkLookTests.swift (agent C) new
Packages/ExperiencesRound03/RippleClockwork/Experience/RippleClockworkShaders.swift (agent D) new
Packages/ExperiencesRound03/RippleClockwork/Experience/RippleClockworkLitDrawing.swift (agent D) new
Packages/ExperiencesRound03/RippleClockwork/ExperienceTests/RippleClockworkLookParityTests.swift (agent E) new
Packages/ExperiencesRound03/RippleClockwork/ExperienceTests/RippleClockworkLitStillTests.swift   (agent E) new
docs/apps/ripple-clockwork/stills-lit/<runtime>/rc-0X1.png                          (lead) evidence
```

## Architecture and data flow

```text
                      VisualCore (shared)                          Ripple Clockwork
  LitLight ─▶ LitShading (CPU twin) ◀── parity ──▶ vc/lighting.glsl ◀── #include ── RippleClockworkShaders (RC_CLASS)
  SurfaceShading ◀─────────────── ClockShading (twin of 6 classes) ── parity grid ──▶ GPU shading function
  FrameTimeGovernor(frame deltas) ──▶ level k ──▶ ClockLookTable.tier(k) ──▶ ClockLook ──▶ glowGraph() ─┐
                                                                                                     ▼
  ClockSceneSnapshot (R03-G02-04) ─┐                                  EffectScene(content: lit drawing, graph)
  ClockRippleSheet.mesh(level, settings, tick, look) ─┤                          │
                                   ▼                                             ▼
            RippleClockworkLitDrawing (RenderScene) ── owned depth target ─▶ blit ─▶ emissive [+ flash limit]
              └─ program build failure ─▶ RippleClockworkGeometryDrawing (unlit, no sheet), reason recorded
```

Package dependency direction: VisualCore ← VisualCoreRendering ← ExperiencesRound03; nothing points back.

## Boundary APIs (Swift ↔ GLSL)

- `FrameTimeGovernor(level: Int, levelCount: Int = 4, budget: Double = 1/60) throws(FrameTimeGovernorError)`;
  `mutating step(delta: Double) -> Int`; read-only `level`, `slowRun`, `fastRun`, `sinceChange`.
- `LitLight(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:) throws(LitShadingError)`;
  `LitShading.base(normal:toViewer:light:) -> SIMD3<Double>` (ambient + diffuse, times the role later),
  `LitShading.specular(normal:toViewer:light:) -> Double`, `luminance(_:)`, `capLuminance(_:cap:)`, `encode(_:)`.
- GLSL: `vec3 vc_litBase(vec3 n, vec3 v, vec3 l, float keyI, vec3 sky, vec3 ground)`,
  `float vc_litSpecular(vec3 n, vec3 v, vec3 l, float power, float intensity)`,
  `vec3 vc_capLuminance(vec3 c, float cap)`.
- Ripple uniforms: `u_role`, `u_key`, `u_keyI`, `u_sky`, `u_ground`, `u_specPow`, `u_specI`, `u_rimPow`, `u_rimI`,
  `u_core`, `u_film` (on/off), `u_filmNm`, `u_filmIndex`, `u_eye`, `u_mvp`.
- Fail-closed paths: invalid look → `ClockLookError` (`r3-g02.look`) at table build; a shader build error → unlit
  fallback with `fallbackReason`; an effect graph over quota → `EffectScene` passes the scene through with `lastError`;
  a sheet mesh error (non-finite reach) → the sheet is omitted and the reason recorded, the rest draws.

## Context lifecycle

- **Threads:** the twin and the sheet are pure and built on the caller's thread; every GL object is made, used and
  released on the render thread of `RenderHost`.
- **Setup:** one `ShaderMeshRenderer` per part and one for the sheet; programs cached per class.
- **Draw:** owned depth target cleared black; opaque parts, rings and sheet with depth testing; blit to the context
  framebuffer; `EffectScene` runs the glow.
- **Update:** a tick change retires the gear-ring, particle and sheet renderers (R03-G02-04 cache pattern) and builds
  new ones; path, node and volume renderers persist.
- **Release:** teardown, memory warning and context loss release every renderer and the depth target; retire limit 16.
- **Failure:** program failure hands drawing to the unlit drawing; a failure there draws the clear colour only.

## CPU renderer isolation

The twin, the sheet and the governor are pure Swift in the scene target and VisualCore; no GL type crosses into them.
The drawing reads `ClockSceneSnapshot`, `ClockLook` and the sheet mesh only.

## Numeric stability

- Normalisation only above squared length 1e-20 (shared guard); `pow` with clamped non-negative bases.
- Luminance cap divides by `max(lum, 1e-5)`.
- Ripple heights: the sum is divided by g, so |h| ≤ amplitude · R; phases reduced mod 1 turn before `sin` in Double.
- Twin in Double, GPU in highp float; parity bound 2/255; the exact zero-vector cells are tested separately.

## Pre-mortem: Wave mathematics visual complexity

Six months on, the failure looks like this: the ripple floor shimmers and aliases into moiré at tier 3; eight-gear
levels turn the sheet into noise; the glow of the path, particle and nodes merges into one white blur over a bright
floor.

Mitigations: at least 3.5 grid cells per shortest wavelength on every tier; amplitude divided by the gear count; the
sheet capped at luminance 0.25 so it never glows; glow intensity ≤ 1.5 and radius ≤ 8 px; the hue check on the path.
Early warning: the rc-081 stills (band 5, the most gears) and the flash measure over 60 ticks.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, READMEs, API baseline, docs, stills, ledger | dependencies, runs, ticks, commits |
| Agent A | VisualCore governor and lighting twin with tests; `vc/lighting.glsl` and its parity test | shared pieces |
| Agent B | `Scene/RippleClockworkLook.swift`, `ClockShading.swift`, `ClockRippleSheet.swift` | look, twin, sheet |
| Agent C | `SceneTests/RippleClockworkLookTests.swift` | host tests |
| Agent D | `Experience/RippleClockworkShaders.swift`, `RippleClockworkLitDrawing.swift` | GLSL and lit drawing |
| Agent E | `ExperienceTests/RippleClockworkLookParityTests.swift`, `RippleClockworkLitStillTests.swift` | simulator tests |

Agents draft in isolated scratchpad copies; agent A's shared API is installed first so B–E build against it. The lead
installs, builds, retests, ticks and commits.

## Complexity Tracking

None.
