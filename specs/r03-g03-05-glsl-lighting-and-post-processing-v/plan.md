# Implementation Plan: R03-G03-05 — Prism Symphony: GLSL lighting and post-processing visual signature

**Branch**: `r03-g03-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

Under the owner ruling of 2026-12-03 the generic pieces go into VisualCore first; the game adds only what is its own.
Lighting (`LitShading`, `vc/lighting.glsl`) and the governor (`FrameTimeGovernor`) of R03-G02-05 are used unchanged.

- **VisualCore (pure):**
  - `VisualCoreEffectsGraph/GlowSetting.swift` — checked glow and its emissive graph with the Reduce Flashing rule
    (research D1).
  - `VisualCoreParameters/HueWheel.swift` — the Z_n hue-wheel colour (research D2).
- **VisualCoreRendering:**
  - `GLSL/vc/hue.glsl` — `vc_hueWheel`, the GPU twin of `HueWheel`, with a simulator parity test.
  - `LitPartDrawing.swift` — keyed shader renderers by class, owned depth target, blit (research D3).
- **`PrismSymphonyScene`** (pure):
  - `PrismSymphonyLook.swift` — `PrismLook`, `PrismLookTable`, `PrismLookError` (`r3-g03.look`), `PrismPartClass`,
    digest, glow graph (through `GlowSetting`).
  - `PrismHueColoring.swift` — voice uv colouring (D6) and `PrismRingStates` (D7).
  - `PrismShading.swift` — the twin of the four classes on `LitShading`, `SurfaceShading` and `HueWheel`.
- **`PrismSymphonyExperience`** (iOS):
  - `PrismSymphonyShaders.swift` — GLSL ES sources, one shading function, `PS_CLASS` define.
  - `PrismSymphonyLitDrawing.swift` — a `RenderScene` on `LitPartDrawing`, wrapped in `EffectScene`; falls back to
    `PrismSymphonyGeometryDrawing` on a build or draw failure.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency) and GLSL ES 3.00 through the shared `ShaderLibrary`.
- **Dependencies:** `PrismSymphonyScene` gains VisualCoreShaderSource, VisualCoreEffectsGraph, VisualCoreParameters
  and VisualCoreDiagnostics (pure VisualCore products); `PrismSymphonyExperience` gains VisualCoreEffects (iOS).
  No new package; no XcodeGen change (the app links the experience at X-R03-G03).
- **Storage:** none. The look table is code; the governor's level is not persisted; stills only under
  `VC_WRITE_STILLS` (`TEST_RUNNER_VC_WRITE_STILLS` in the environment, never in the run-check argv).
- **Host testing:** `swift test --package-path Packages/VisualCore --filter "GlowSettingTests|HueWheelTests"`;
  `swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonyLookTests`.
- **Simulator testing (matrix iOS 27.2 and 26.5):** `scripts/xcodebuild_package.py` on VisualCoreRendering
  (`HueParityTests`, `LitPartDrawingTests`, `ShaderBundleTests`) and on ExperiencesRound03
  (`PrismSymphonyExperienceTests`: the existing still tests plus the new parity and lit still tests).
- **Target platforms:** iOS 26+; macOS 15 host (experience target empty there).
- **Performance goals:** twin grids (4 × 4,096 cells) and the 200-scene colouring sweep well under 2 s on the host;
  colouring O(voice vertices) per setting change; governor O(1) per frame; GPU cost device-only.
- **Constraints:** colour ≤ 1 per channel; glow intensity ≤ 1.5; glow targets within the shared quota; lines ≤ 120;
  one writer per file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth about 29 MB,
  two half-size blur targets at tier 0 about 14 MB (tier 2 quarter-size about 3.6 MB, tier 3 none), coloured voice
  meshes under 0.2 MB (three copies of the voice tubes).
- **Device automation:** prepared but disabled; frame time, thermal behaviour and look on D1–D3 after
  ImplementationLock-100.
- **Deterministic fixtures:** none on disk; digests, tier traces and expected hues are literals or derived from the
  bundled curriculum in the tests.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in the experience package and shared packages only |
| Visuals are code (IV) | pass: GLSL and procedural meshes; no textures or assets |
| One renderer (IV) | pass: `ShaderMeshRenderer`, `LitPartDrawing` and `EffectScene` on the GL path |
| Reuse; pure logic in packages (XIII) | pass: glow setting, hue wheel and lit part drawing lifted into VisualCore; lighting, governor, surface terms, OKLab, emissive pass, flash limit reused |
| Public API discipline | pass: `///` docs, API baseline update, documented-API check, two-chunk reference regression |
| Truth separate from picture | pass: colours and ring states read the field; fingerprint test |
| Accessibility | pass: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; brightness tells ring state |
| Evidence (IX) | pass: host and simulator run-checks; GPU cost device-only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: grids, 5 stills, 120 frames at 128 px |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting.swift                 (agent A) new
Packages/VisualCore/Tests/VisualCoreEffectsGraphTests/GlowSettingTests.swift         (agent A) new
Packages/VisualCore/Sources/VisualCoreParameters/HueWheel.swift                      (agent B) new
Packages/VisualCore/Tests/VisualCoreParametersTests/HueWheelTests.swift              (agent B) new
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/hue.glsl            (agent B) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/HueParityTests.swift     (agent B) new
Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitPartDrawing.swift        (agent C) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitPartDrawingTests.swift (agent C) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift  (lead) list gains vc/hue.glsl
Packages/VisualCore/README.md, Packages/VisualCoreRendering/README.md, docs/api/*    (lead) docs and baseline
Packages/ExperiencesRound03/Package.swift                                            (lead) dependencies
Packages/ExperiencesRound03/PrismSymphony/Scene/PrismSymphonyLook.swift              (agent D) new
Packages/ExperiencesRound03/PrismSymphony/Scene/PrismHueColoring.swift               (agent D) new
Packages/ExperiencesRound03/PrismSymphony/Scene/PrismShading.swift                   (agent D) new
Packages/ExperiencesRound03/PrismSymphony/SceneTests/PrismSymphonyLookTests.swift    (agent E) new
Packages/ExperiencesRound03/PrismSymphony/Experience/PrismSymphonyShaders.swift      (agent F) new
Packages/ExperiencesRound03/PrismSymphony/Experience/PrismSymphonyLitDrawing.swift   (agent F) new
Packages/ExperiencesRound03/PrismSymphony/ExperienceTests/PrismSymphonyLookParityTests.swift (agent G) new
Packages/ExperiencesRound03/PrismSymphony/ExperienceTests/PrismSymphonyLitStillTests.swift   (agent G) new
docs/apps/prism-symphony/stills-lit/<ios27|ios26>/ps-0X1.png                         (lead) evidence
docs/apps/prism-symphony/package-manifest.json                                       (lead) --write
```

## Architecture and data flow

```text
                     VisualCore (shared)                                  Prism Symphony
 LitLight ─▶ LitShading ◀─ parity ─▶ vc/lighting.glsl ◀─ #include ─ PrismSymphonyShaders (PS_CLASS 0…3)
 SurfaceShading ◀── vc/surface.glsl ◀────────────────────────────── (rim, thin film)
 HueWheel ◀─ parity ─▶ vc/hue.glsl ◀────────────────────────────── (voice uv.x → colour; ring chord on CPU)
 FrameTimeGovernor(frame deltas) ─▶ tier ─▶ PrismLookTable.tier ─▶ PrismLook ─▶ GlowSetting.graph ─┐
                                                                                                    ▼
 PrismSymphonyField.judge(level, settings) ─▶ hues, junction roots ─▶ PrismHueColoring.voices ─┐  EffectScene
                                                                  └▶ PrismRingStates ───────────┤  (emissive
 PrismSceneSnapshot (R03-G03-04) ───────────────────────────────────────────────────────────────┤  [+ flash
                                                                                                ▼   limit])
       PrismSymphonyLitDrawing ── LitPartDrawing<PrismPartKey> (owned depth target, blit) ─────────▲
         └─ build/draw failure ─▶ PrismSymphonyGeometryDrawing (unlit), reason recorded
```

Package dependency direction: VisualCore ← VisualCoreRendering ← ExperiencesRound03; nothing points back;
VisualCoreParameters keeps no dependency (clarification 5).

## Boundary APIs (Swift ↔ GLSL)

- Shared Swift: as in [contracts/look.md](contracts/look.md).
- GLSL: `vec3 vc_hueWheel(float step, float steps, float l, float c, float startRad)` (24-step bisection on
  `vc_spectralInGamut`, clamp 0 … 1); reused `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, `vc_rimEmission`,
  `vc_thinFilm`, `vc_srgbEncode`.
- Prism uniforms: `u_mvp`, `u_eye`, `u_role` (prisms, links), `u_key`, `u_keyI`, `u_sky`, `u_ground`, `u_specPow`,
  `u_specI`, `u_rimPow`, `u_rimI`, `u_core` (voice or ring core), `u_prismRim`, `u_film` (on/off), `u_filmNm`,
  `u_filmIndex`, `u_wheel` (steps, L, C, start rad), `u_wave` (length, amplitude, rhythm, period), `u_beat`,
  `u_sounded`, `u_chord`, `u_cap` (0.25).
- Fail-closed paths: invalid look → `PrismLookError` at table build; colouring failure for a voice → that voice draws
  with the constant uv.x of its source hue h(v, 0) and `coloringReason` set; shader build or draw error → unlit fallback
  with
  `fallbackReason`; effect graph over quota → `EffectScene` passes through with `lastError`.

## Context lifecycle

- **Threads:** colouring, ring states and twin are pure, built on the caller's thread; every GL object is made, used
  and released on the render thread of `RenderHost` (main actor).
- **Setup:** `LitPartDrawing` builds one renderer per part on the first frame; programs cached per class.
- **Draw:** owned depth target cleared black; classes in order link, prism, ring, voice; blit; `EffectScene` glows.
- **Update:** a setting change rebuilds only voice parts whose uvs changed and prism parts whose keyed mesh changed
  (R03-G03-04); rings and links persist; beat and ring states are uniforms.
- **Release:** teardown, memory warning and context loss release every renderer and the depth target; retire limit
  16 (shared).
- **Failure:** program failure hands drawing to the unlit drawing; a failure there draws the clear colour only.

## CPU renderer isolation

Colouring, ring states, twin, look and governor are pure Swift in the scene target and VisualCore; no GL type
crosses into them. The drawing reads `PrismSceneSnapshot`, `PrismLook`, coloured meshes and ring states only.

## Numeric stability

- Normalisation only above squared length 1e-20 (shared guard); `pow` with clamped bases; luminance cap divides by
  `max(lum, 1e-5)`.
- Hue step reduced mod 12 in Double on the CPU and in the shader (`mod(step, steps)`); uv.x stores step ÷ 12 so a
  float keeps 1/12 steps exactly enough (error ≤ 1e-6 of a step, far under 2/255).
- Wave phase reduced mod 1 before `sin` (x ÷ waveLength − beat ÷ period); beat is an integer below the period.
- Twin in Double, GPU in highp float; parity bound 2/255; zero-vector cells tested separately.

## Pre-mortem: Chromatic logic visual complexity

Six months on, the failure looks like this: three bright, saturated tubes plus glowing rings blend into a rainbow
smear; adjacent hues (one step, 30°) are indistinguishable under bloom; the travelling wave reads as flicker; the
glass prisms vanish against the glow; a colour-blind player cannot tell which junction sounds.

Mitigations: fixed lightness and moderate chroma on the hue wheel so hue (not brightness) carries the step; glow
radius ≤ 8 px and intensity ≤ 1.0 at tier 0; voice core ≤ 0.9 with the wave a brightness ripple of ≤ 0.35 at a 2 s
period (no hue change); prisms capped below the knee with a rim so their outline stays; ring state shown by
brightness (sounded glows, unsounded dim grey) as well as colour; hue glyphs for colour vision come with the clue and
accessibility features. Early warning: ps-081 stills (the most prisms) and the section hue check within 15°.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `ShaderBundleTests` list, READMEs, API baseline, docs, stills, manifest, ledger | dependencies, runs, ticks, commits |
| Agent A | `GlowSetting.swift`, `GlowSettingTests.swift` | shared glow |
| Agent B | `HueWheel.swift`, `HueWheelTests.swift`, `vc/hue.glsl`, `HueParityTests.swift` | shared hue wheel |
| Agent C | `LitPartDrawing.swift`, `LitPartDrawingTests.swift` | shared lit part drawing |
| Agent D | `PrismSymphonyLook.swift`, `PrismHueColoring.swift`, `PrismShading.swift` | look, colouring, twin |
| Agent E | `PrismSymphonyLookTests.swift` | host tests |
| Agent F | `PrismSymphonyShaders.swift`, `PrismSymphonyLitDrawing.swift` | GLSL and lit drawing |
| Agent G | `PrismSymphonyLookParityTests.swift`, `PrismSymphonyLitStillTests.swift` | simulator tests |

Agents A–C start together (contract fixed); D–G draft against the contract at the same time and are installed after
A–C. Agents draft in isolated scratchpad copies, never build, commit or push; the lead installs, builds, retests,
ticks and commits.

## Analysis amendments

`/speckit-analyze` on 2026-12-04 found three issues; each was resolved in place:

- **F1 (medium):** the fallback for a voice that cannot be coloured was given three different ways. It is now one
  rule everywhere (spec Edge Cases, §Boundary APIs, T-021): the voice is drawn lit at its constant source hue h(v, 0).
- **F2 (medium):** `prismRim` (0 … 1) was missing from the spec's input schema; it has been added.
- **F3 (low):** T-002's comparison with the Ripple glow graph now names the literal fields it asserts.

## Implementation decisions

Taken during `/speckit-implement` on 2026-12-04 and proven on the host and both simulators:

- **Glass constants:** the prism glass shades as role · `glassAlbedo` (0.10) · base + `glassSpecular` (0.25) ·
  specular + `filmWeight` (0.06) · thin film, so its face-on colour stays below the 0.25 cap and the grazing rim is
  brighter (T-012). The constants live once in `PrismShading`; the GLSL reads them.
- **Matte links:** links shade as role · `linkAlbedo` (0.10) · base with no specular. With the full base they reached
  the 0.25 cap and outshone the glass, breaking US1's order voice > sounded ring > prism > link > background (the
  lit stills measured link 0.25 against prism 0.09; now 0.04 … 0.05).
- **Luminance-preserving fit:** before encoding, a colour with a channel above 1 is mixed towards its own grey until
  that channel is 1 (`PrismShading.fitted`; white when the luminance is ≥ 1). A plain clamp turned a bright blue
  voice section 22° towards purple (SC-002 allows 15°); dividing by the largest channel kept the hue but dropped the
  weakest voice peak to 0.72 (target 0.75). The fit keeps the hue (worst section 4.7°) and the linear luminance.

## Complexity Tracking

None.
