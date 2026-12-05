# Implementation Plan: R03-G05-05 — Color Alchemy Spires: GLSL lighting and post-processing visual signature

**Branch**: `r03-g05-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-05 | **Spec**: [spec.md](spec.md)

## Summary

Under the owner ruling of 2026-12-03 the generic pieces go into VisualCore first; the game adds only what is its own.
Lighting (`LitShading`, `vc/lighting.glsl`), the surface terms (`SurfaceShading`, `vc/surface.glsl`: rim and thin
film), the hue wheel (`HueWheel`, `vc/hue.glsl`), the travelling wave (`TravellingWave`, `vc/wave.glsl`), the look
encoding (`LookEncoding`), the governor (`FrameTimeGovernor`), the glow setting (`GlowSetting`) and the keyed lit part
drawing (`LitPartDrawing`) are used unchanged.

- **VisualCore (pure):**
  - `VisualCoreParameters/RadialGradient.swift` — the checked radial gradient backdrop (research D1).
  - `VisualCoreTestSupport/FlashCounter.swift` — the flash count of a luminance series, its worst window, region
    means and pixel luminance (research D2), lifted from the four identical copies of the lit still tests.
- **VisualCoreRendering:**
  - `GLSL/vc/radial.glsl` — `vc_radialGradient`, the GPU twin of `RadialGradient`, with a simulator parity test.
- **Adopters (test code only):** the lit still tests of Prism Symphony, Ripple Clockwork, Harmonic Helix and Harmonic
  Archipelago forward `flashCount`, `worstWindow` (where present), `appendRegionMeans` and `luminance` to
  `FlashCounter` (D2).
- **`ColorAlchemySpiresScene`** (pure):
  - `ColorAlchemySpiresLook.swift` — `SpireLook`, `SpireLookTable`, `SpireLookError` (`r3-g05.look`),
    `SpirePartClass`, digest (through `LookEncoding`), glow graph (through `GlowSetting`), governor.
  - `SpireBeamShading.swift` — segment rule, beam uniforms and states (D5, D6), disc codes and coded copies (D4).
  - `SpireShading.swift` — the CPU twin of the part classes and the backdrop on `LitShading`, `SurfaceShading`,
    `HueWheel`, `TravellingWave` and `RadialGradient` (D3).
- **`ColorAlchemySpiresExperience`** (iOS):
  - `ColorAlchemySpiresShaders.swift` — GLSL ES sources, one shading function, `CAS_PROGRAM` define, the backdrop.
  - `ColorAlchemySpiresLitDrawing.swift` — a `RenderScene` on `LitPartDrawing` with the backdrop drawn first,
    wrapped in `EffectScene`; falls back to `ColorAlchemySpiresGeometryDrawing` on a build or draw failure.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency) and GLSL ES 3.00 through the shared `ShaderLibrary`.
- **Dependencies:** `ColorAlchemySpiresScene` gains VisualCoreShaderSource, VisualCoreEffectsGraph,
  VisualCoreParameters and VisualCoreDiagnostics (pure VisualCore products); its test target gains the same plus
  VisualCoreTestSupport; `ColorAlchemySpiresExperience` gains VisualCoreEffects (iOS only) and its test target
  VisualCoreTestSupport. No new package or target; no XcodeGen change (the app links the experience at X-R03-G05).
- **Storage:** none. The look table is code; the governor's level is not persisted; stills only under
  `VC_WRITE_STILLS` (`TEST_RUNNER_VC_WRITE_STILLS` in the environment, never in the run-check argv).
- **Host testing:** `swift test --package-path Packages/VisualCore --filter "RadialGradientTests|FlashCounterTests"`;
  `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresLookTests`.
- **Simulator testing (matrix iOS 27.2 and 26.5):** `scripts/xcodebuild_package.py` on VisualCoreRendering
  (`RadialParityTests`, `ShaderBundleTests`) and on ExperiencesRound03 (`ColorAlchemySpiresExperienceTests`: the
  R03-G05-04 still tests plus the new parity and lit still tests); the four adopters' lit still test classes on
  iOS 27.2.
- **Target platforms:** iOS 26+; macOS 15 host (the experience target is empty there).
- **Performance goals:** twin grids (8 classes × 4,096 cells) and the 200-scene segment and state sweep under 5 s on
  the host; coded copies O(part vertices) per changed part; beam uniforms O(beams · 6) per stacks change; governor
  O(1) per frame; GPU cost device-only.
- **Constraints:** colour ≤ 1 per channel after the fit; glow intensity ≤ 1.5; glow targets within the shared quota;
  lines ≤ 120; one writer per file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth about 29 MB,
  two half-size blur targets at tier 0 about 14 MB (tier 2 quarter-size about 3.6 MB, tier 3 none), coded copies of
  plinth, fixed, tray and beam meshes under 0.6 MB (bounded by the R03-G05-04 vertex budget; one copy per part),
  the backdrop quad 4 vertices.
- **Device automation:** prepared but disabled; frame time, thermal behaviour and look on D1–D3 after
  ImplementationLock-100.
- **Deterministic fixtures:** none on disk; digests, tier values and expected hues are literals or derived from the
  bundled curriculum in the tests (format: the level id and the start or target stacks of the curriculum entry).

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in the existing experience targets and shared packages only |
| Visuals are code (IV) | pass: GLSL and procedural meshes; no textures or assets |
| One renderer (IV) | pass: `ShaderMeshRenderer`, `LitPartDrawing` and `EffectScene` on the GL path |
| Reuse; pure logic in packages (XIII) | pass: radial gradient and flash counter lifted into VisualCore and adopted; lighting, surface, hue, wave, encoding, governor, glow and lit drawing reused |
| Public API discipline | pass: `///` docs, API baseline update, documented-API check, two-chunk reference regression |
| Truth separate from picture | pass: hues and states read the field; fingerprint test |
| Accessibility | pass: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; brightness and glyph side count tell state and kind |
| Evidence (IX) | pass: host and simulator run-checks; GPU cost device-only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: grids, 5 stills, one beat period of frames at 128 px (480 frames, D9) |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreParameters/RadialGradient.swift                    (agent A) new
Packages/VisualCore/Tests/VisualCoreParametersTests/RadialGradientTests.swift            (agent A) new
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/radial.glsl             (agent A) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/RadialParityTests.swift      (agent A) new
Packages/VisualCore/Sources/VisualCoreTestSupport/FlashCounter.swift                     (agent B) new
Packages/VisualCore/Tests/VisualCoreTestSupportTests/FlashCounterTests.swift             (agent B) new
Packages/ExperiencesRound03/{PrismSymphony,RippleClockwork,HarmonicHelix,HarmonicArchipelago}/ExperienceTests/
  <Game>LitStillTests.swift                                                              (agent B) forwards
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift      (lead) list gains radial
Packages/VisualCore/README.md, Packages/VisualCoreRendering/README.md, docs/api/*        (lead) docs and baseline
Packages/ExperiencesRound03/Package.swift                                                (lead) dependencies
Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/ColorAlchemySpiresLookProbeTests.swift (lead) probe
Packages/ExperiencesRound03/ColorAlchemySpires/Scene/ColorAlchemySpiresLook.swift        (agent C) new
Packages/ExperiencesRound03/ColorAlchemySpires/Scene/SpireBeamShading.swift              (agent C) new
Packages/ExperiencesRound03/ColorAlchemySpires/Scene/SpireShading.swift                  (agent C) new
Packages/ExperiencesRound03/ColorAlchemySpires/SceneTests/ColorAlchemySpiresLookTests.swift   (agent D) new
Packages/ExperiencesRound03/ColorAlchemySpires/Experience/ColorAlchemySpiresShaders.swift     (agent E) new
Packages/ExperiencesRound03/ColorAlchemySpires/Experience/ColorAlchemySpiresLitDrawing.swift  (agent E) new
Packages/ExperiencesRound03/ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresLookParityTests.swift (agent F)
Packages/ExperiencesRound03/ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresLitStillTests.swift   (agent F)
docs/apps/color-alchemy-spires/stills-lit/<ios27|ios26>/cas-0X1.png                     (lead) evidence
docs/apps/<the four adopters>/package-manifest.json (when present and a hashed file changed)     (lead) --write
```

## Architecture and data flow

```text
                    VisualCore (shared)                                 Color Alchemy Spires
 LitLight ─▶ LitShading ◀─ parity ─▶ vc/lighting.glsl ◀─ #include ─ ColorAlchemySpiresShaders (CAS_PROGRAM 0…2)
 SurfaceShading ◀──────────────────▶ vc/surface.glsl ◀──────────── (glass rim, thin-film sheen)
 HueWheel.z12 ◀────────────────────▶ vc/hue.glsl ◀──────────────── (disc tints, segment hues)
 TravellingWave ◀──────────────────▶ vc/wave.glsl ◀─────────────── (pulse along uv.y of held beams)
 RadialGradient ◀─ parity (new) ───▶ vc/radial.glsl ◀───────────── (backdrop quad)
 LookEncoding ─▶ SpireLookTable.digest
 FrameTimeGovernor(frame deltas) ─▶ tier ─▶ SpireLookTable.look ─▶ SpireLook ─▶ GlowSetting.graph ──────┐
                                                                                                        ▼
 ColorAlchemySpiresField.trace / beamHolds ─▶ SpireBeamShading (hues, target, cells, held) ─┐     EffectScene
 SpireSceneSnapshot (R03-G05-04) ─▶ SpireDiscCodes (coded copies of plinth/fixed/tray/beam) ─┤    (emissive
                                                                                             ▼    [+ flash limit])
        ColorAlchemySpiresLitDrawing ── backdrop quad, then LitPartDrawing<SpireLitKey> (depth, blit) ──▲
          └─ build/draw failure ─▶ ColorAlchemySpiresGeometryDrawing (Lambert), reason recorded
 FlashCounter (VisualCoreTestSupport) ◀── lit still tests of five games (test code only)
```

Package dependency direction: VisualCore ← VisualCoreRendering ← ExperiencesRound03; nothing points back;
VisualCoreParameters keeps no dependency; VisualCoreTestSupport stays test-only (never a product dependency).

## Boundary APIs (Swift ↔ GLSL)

- Shared Swift and game Swift: as in [contracts/look.md](contracts/look.md).
- GLSL: `highp vec3 vc_radialGradient(highp float q, highp vec3 inner, highp vec3 outer, highp float radius,
  highp float falloff)`; reused `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, `vc_rimEmission`, `vc_thinFilm`,
  `vc_hueWheel`, `vc_travellingGain`, `vc_srgbEncode`.
- Uniforms: `u_mvp`, `u_eye`, `u_key`, `u_keyI`, `u_sky`, `u_ground`, `u_specPow`, `u_specI`, `u_rim` (power,
  intensity), `u_film` (thickness, index, strength), `u_tint`, `u_turns[6]` (hue step of each tray kind),
  `u_wheel` (`HueWheel.z12.uniforms`), `u_hues[7]`, `u_cells`, `u_target`, `u_held`, `u_wave` (length, amplitude,
  rhythm, period), `u_core`, `u_beat`, `u_cap` (0.25), the class constants of `SpireShading`; backdrop: `u_centre`
  (projected board centre in pixels), `u_halfDiagonal`, `u_inner`, `u_outer`, `u_radial` (radius, falloff).
- Fail-closed paths: invalid look → `SpireLookError` at table build; a part whose disc codes cannot be built → that
  part draws lit untinted (all code 0) and `codeReason` is set; shader build or draw error → Lambert fallback with
  `fallbackReason`; effect graph over quota → `EffectScene` passes through with `lastError`.

## Context lifecycle

- **Threads:** codes, beam uniforms, states and twin are pure, built on the caller's thread; every GL object is made,
  used and released on the render thread of `RenderHost` (main actor).
- **Setup:** `LitPartDrawing` builds one renderer per part on the first frame; programs cached per program class; the
  backdrop renderer is a 4-vertex quad drawn first with depth writes off.
- **Draw:** owned depth target cleared black; backdrop; programs in order spire, rock, beam; blit; `EffectScene`
  glows.
- **Update:** a stacks change re-compiles the snapshot through the R03-G05-04 cache; parts whose mesh changed get new
  coded copies (plinths, tray, beams keep their meshes unless their geometry changed); beam hues, target, held flag
  and beat are uniforms.
- **Release:** teardown, memory warning and context loss release every renderer, the backdrop and the depth target;
  retire limit 16 (shared).
- **Failure:** program failure hands drawing to the Lambert drawing; a failure there draws the clear colour only.

## CPU renderer isolation

Codes, beam uniforms, states, twin, look and governor are pure Swift in the scene target and VisualCore; no GL type
crosses into them. The drawing reads `SpireSceneSnapshot`, `SpireLook`, coded meshes and beam uniforms only, and never
writes play state.

## Numeric stability

- Hue steps are integers 0 … 11 passed as floats (exact); codes are multiples of 1/8 (exact in float); the segment
  index uses s · (n + 0.5) with a 1e-4 guard so a vertex exactly at a cell centre ring takes the later segment on
  both CPU and GPU (D5).
- Normalisation only above squared length 1e-20 (shared guard); `pow` with clamped bases; luminance cap divides by
  `max(lum, 1e-5)`.
- Wave phase reduced mod 1 before `sin` (shared); beat is an integer below the period.
- Twin in Double, GPU in highp float; parity bound 2/255; zero-vector cells tested separately.

## Pre-mortem: Chromatic logic visual complexity

Six months on, the failure looks like this: twelve hues on a 6 × 6 board turn into a rainbow mush where no segment
reads; adjacent hues (one step apart) look the same; glass discs tinted in their turn compete with the beams for
attention, so the player confuses a disc's tint with the light passing it; the glow fuses neighbouring beams into a
white haze; dim unsolved beams are so dark that their wrong hue cannot be read; the radial backdrop lifts the black
and every held beam loses contrast.

Mitigations: only held beams emit and the glow radius is ≤ 8 px at tier 0; beams are thin tubes (radius 0.045) on a
1-unit grid, so the halo of one beam does not reach its neighbour at the still framing; the hue wheel is the shared
perceptually spaced OKLCh `HueWheel.z12` (30° apart, constant lightness); disc tints take only `glassTint` of their
colour, are capped at 0.25 and carry their glyph (side count), so they read as lenses rather than light; dim beams keep
their full hue up to the 0.25 cap, so a wrong arrival is still visible; the backdrop stays below 0.05 luminance at its
centre. Early warning: the stills of cas-081 (the largest board) and the per-segment hue check of SC-002.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `ShaderBundleTests` list, READMEs, API baseline, docs, stills, manifests, ledger | dependencies, probe, runs, ticks, commits |
| Agent A | `RadialGradient.swift`, `RadialGradientTests.swift`, `vc/radial.glsl`, `RadialParityTests.swift` | shared gradient |
| Agent B | `FlashCounter.swift`, `FlashCounterTests.swift`, the four adopters' `LitStillTests` | shared flash counter and adoption |
| Agent C | `ColorAlchemySpiresLook.swift`, `SpireBeamShading.swift`, `SpireShading.swift` | look, codes, beam uniforms, twin |
| Agent D | `ColorAlchemySpiresLookTests.swift` | host tests |
| Agent E | `ColorAlchemySpiresShaders.swift`, `ColorAlchemySpiresLitDrawing.swift` | GLSL and lit drawing |
| Agent F | `ColorAlchemySpiresLookParityTests.swift`, `ColorAlchemySpiresLitStillTests.swift` | simulator tests |

The lead first runs the probe (T-002): the twin's luminance per class at the proposed constants on a fixed normal
set, to fix the class constants and tier values before agents draft against them. Agents A and B start together
(contract fixed); C–F draft against the contract at the same time and are installed after A and B. Agents draft in
isolated scratchpad copies, never build, commit or push; the lead installs, builds, retests, ticks and commits.

## Analysis amendments

`/speckit-analyze` on 2026-12-05 cross-checked spec, plan, research, data model, contract, quickstart and tasks
against the source (`SpireSceneCache.snapshot(stacks:tier:)`, `ColorAlchemySpiresSceneCompiler.camera`,
`EffectGraphDescription.passThrough`, `EffectGraphValidator.validate`, `FullScreenShaderScene`, `ProjectedCoverage`
and `scripts/compare_stills.py` exist; the tip gap 0.02, the pad centre 0.02 and the slot layout match research D4;
the four adopters' package manifests hash their LitStillTests files). Four issues were found and resolved in place;
no blocker remains.

- **A1 (medium):** the beam copy needed the sphere vertex count, derived nowhere; `coded(_:cells:sides:)` now splits
  the vertices after the tube into two equal halves (research D5, contract, T-016).
- **A2 (medium):** plinth and fixed parts merge stone and glass, so part masks could not measure SC-002's class order;
  class masks now come from code-split sub-meshes (research D9, T-025).
- **A3 (low):** the lead's probe test was missing from §Project Structure; added.
- **A4 (low):** T-008 now rewrites all four adopters' package manifests.

Unique mechanic and shader signature: stacking glyph discs whose hue turns transform beams on a Z_12 wheel
(R03-G05-01); the signature is per-segment beam hues turning exactly at the disc centres, tinted glass lenses with a
thin-film sheen, solved beams glowing with a travelling pulse, over a radial backdrop. No other experience colours a
light path per segment from a rule trace.

Stale assumptions to verify before execution: the beam merge order tube → emitter → receiver and the tube's
(n + 4)(sides + 1) vertices with caps (research D5); the glass cap 0.25 below the soft start 0.275; held beams
reaching ≥ 0.6 sRGB luminance for every hue (the probe T-002); 480 frames at 128 px staying a short simulator test.

## Implementation decisions

Constants of `SpireShading` as fixed by the probe (T-002, run-check `probe`, 2026-12-05): stoneColor (0.80, 0.86,
1.00), stoneAlbedo 0.30, stoneCap 0.18; glassWhite (0.90, 0.90, 0.95), glassAlbedo 0.30, glass cap 0.25; tipColor
(1.00, 0.85, 0.45), tipAlbedo 0.35, tip cap 0.25; rockColor (0.45, 0.40, 0.38), rockAlbedo 0.25, rockCap 0.08;
beamAlbedo 0.15, dimLevel 0.6, dim cap 0.25. Probe means over 64 normals: held beam 0.689 … 0.791 (peak sRGB
luminance 0.859 … 0.905), glass 0.144 … 0.148 (max at the 0.25 cap), stone 0.097, tip 0.120, rock 0.040, backdrop
centre 0.024 — the SC-002 order holds for every hue. The film index range is the shared 1.2 … 2.0 of
`SurfaceShading.thinFilm` (implement-log I1). The GLSL reads every constant from `SpireShading` (no second copy).

## Complexity Tracking

None.
