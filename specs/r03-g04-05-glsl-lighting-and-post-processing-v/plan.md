# Implementation Plan: R03-G04-05 — Harmonic Archipelago: GLSL lighting and post-processing visual signature

**Branch**: `r03-g04-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-04 | **Spec**: [spec.md](spec.md)

## Summary

Under the owner ruling of 2026-12-03 the generic pieces go into VisualCore first; the game adds only what is its own.
Lighting (`LitShading`, `vc/lighting.glsl`), the governor (`FrameTimeGovernor`), the glow setting (`GlowSetting`), the
keyed lit part drawing (`LitPartDrawing`) and the surface terms (`SurfaceShading`, `vc/surface.glsl`) are used
unchanged.

- **VisualCore (pure):**
  - `VisualCoreMath/LookEncoding.swift` — canonical round-trip number text, lines and digest (research D1).
  - `VisualCoreParameters/TravellingWave.swift` — the beat-driven travelling-wave gain (research D2).
- **VisualCoreRendering:**
  - `GLSL/vc/wave.glsl` — `vc_travellingGain`, the GPU twin of `TravellingWave`, with a simulator parity test.
- **`HarmonicArchipelagoScene`** (pure):
  - `HarmonicArchipelagoLook.swift` — `ArchipelagoLook`, `ArchipelagoLookTable`, `ArchipelagoLookError`
    (`r3-g04.look`), `ArchipelagoPartClass`, digest (through `LookEncoding`), glow graph (through `GlowSetting`).
  - `ArchipelagoInterference.swift` — lifts, lift scale, membrane uv colouring, island crown flag (D5, D6) and
    `ArchipelagoMembraneStates` (D7).
  - `ArchipelagoShading.swift` — the twin of the four classes on `LitShading`, `SurfaceShading` and
    `TravellingWave`.
- **`HarmonicArchipelagoExperience`** (iOS):
  - `HarmonicArchipelagoShaders.swift` — GLSL ES sources, one shading function, `HA_CLASS` define.
  - `HarmonicArchipelagoLitDrawing.swift` — a `RenderScene` on `LitPartDrawing`, wrapped in `EffectScene`; falls
    back to `HarmonicArchipelagoGeometryDrawing` on a build or draw failure.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency) and GLSL ES 3.00 through the shared `ShaderLibrary`.
- **Dependencies:** `HarmonicArchipelagoScene` gains VisualCoreShaderSource, VisualCoreEffectsGraph,
  VisualCoreParameters and VisualCoreDiagnostics (pure VisualCore products); `HarmonicArchipelagoExperience` gains
  VisualCoreEffects (iOS only). No new package or target; no XcodeGen change (the app links the experience at
  X-R03-G04).
- **Storage:** none. The look table is code; the governor's level is not persisted; stills only under
  `VC_WRITE_STILLS` (`TEST_RUNNER_VC_WRITE_STILLS` in the environment, never in the run-check argv).
- **Host testing:** `swift test --package-path Packages/VisualCore --filter "LookEncodingTests|TravellingWaveTests"`;
  `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoLookTests`.
- **Simulator testing (matrix iOS 27.2 and 26.5):** `scripts/xcodebuild_package.py` on VisualCoreRendering
  (`WaveParityTests`, `ShaderBundleTests`) and on ExperiencesRound03 (`HarmonicArchipelagoExperienceTests`: the
  existing still tests plus the new parity and lit still tests).
- **Target platforms:** iOS 26+; macOS 15 host (the experience target is empty there).
- **Performance goals:** twin grids (4 × 4,096 cells) and the 200-scene interference and state sweep well under 5 s
  on the host; colouring O(membrane vertices) per setting or tick change; governor O(1) per frame; GPU cost
  device-only.
- **Constraints:** colour ≤ 1 per channel; glow intensity ≤ 1.5; glow targets within the shared quota; lines ≤ 120;
  one writer per file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth about 29 MB,
  two half-size blur targets at tier 0 about 14 MB (tier 2 quarter-size about 3.6 MB, tier 3 none), coloured
  membrane and island copies under 0.5 MB (the R03-G04-04 vertex budget bounds them).
- **Device automation:** prepared but disabled; frame time, thermal behaviour and look on D1–D3 after
  ImplementationLock-100.
- **Deterministic fixtures:** none on disk; digests, tier values and expected states are literals or derived from the
  bundled curriculum in the tests (format: the level id and the setting of the curriculum entry).

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in the existing experience targets and shared packages only |
| Visuals are code (IV) | pass: GLSL and procedural meshes; no textures or assets |
| One renderer (IV) | pass: `ShaderMeshRenderer`, `LitPartDrawing` and `EffectScene` on the GL path |
| Reuse; pure logic in packages (XIII) | pass: look encoding and travelling wave lifted into VisualCore; lighting, governor, glow, lit drawing, surface terms, emissive pass, flash limit reused |
| Public API discipline | pass: `///` docs, API baseline update, documented-API check, two-chunk reference regression |
| Truth separate from picture | pass: lifts and states read the field; fingerprint test |
| Accessibility | pass: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds beat and tick; brightness tells membrane state |
| Evidence (IX) | pass: host and simulator run-checks; GPU cost device-only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: grids, 5 stills, one beat period of frames at 128 px (420 frames, D9) |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreMath/LookEncoding.swift                         (agent A) new
Packages/VisualCore/Tests/VisualCoreMathTests/LookEncodingTests.swift                 (agent A) new
Packages/VisualCore/Sources/VisualCoreParameters/TravellingWave.swift                 (agent B) new
Packages/VisualCore/Tests/VisualCoreParametersTests/TravellingWaveTests.swift         (agent B) new
Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/wave.glsl            (agent B) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/WaveParityTests.swift     (agent B) new
Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift   (lead) list gains vc/wave.glsl
Packages/VisualCore/README.md, Packages/VisualCoreRendering/README.md, docs/api/*     (lead) docs and baseline
Packages/ExperiencesRound03/Package.swift                                             (lead) dependencies
Packages/ExperiencesRound03/HarmonicArchipelago/Scene/HarmonicArchipelagoLook.swift   (agent C) new
Packages/ExperiencesRound03/HarmonicArchipelago/Scene/ArchipelagoInterference.swift   (agent C) new
Packages/ExperiencesRound03/HarmonicArchipelago/Scene/ArchipelagoShading.swift        (agent C) new
Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/HarmonicArchipelagoLookTests.swift (agent D) new
Packages/ExperiencesRound03/HarmonicArchipelago/Experience/HarmonicArchipelagoShaders.swift   (agent E) new
Packages/ExperiencesRound03/HarmonicArchipelago/Experience/HarmonicArchipelagoLitDrawing.swift (agent E) new
Packages/ExperiencesRound03/HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoLookParityTests.swift (agent F)
Packages/ExperiencesRound03/HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoLitStillTests.swift   (agent F)
docs/apps/harmonic-archipelago/stills-lit/<ios27|ios26>/ha-0X1.png                    (lead) evidence
docs/apps/harmonic-archipelago/package-manifest.json (if present)                      (lead) --write
```

## Architecture and data flow

```text
                     VisualCore (shared)                                  Harmonic Archipelago
 LitLight ─▶ LitShading ◀─ parity ─▶ vc/lighting.glsl ◀─ #include ─ HarmonicArchipelagoShaders (HA_CLASS 0…3)
 SurfaceShading ◀── vc/surface.glsl ◀────────────────────────────── (membrane and storm rim)
 TravellingWave ◀─ parity ─▶ vc/wave.glsl ◀──────────────────────── (shimmer along uv.y, rhythm)
 LookEncoding ─▶ ArchipelagoLookTable.digest
 FrameTimeGovernor(frame deltas) ─▶ tier ─▶ ArchipelagoLookTable.tier ─▶ ArchipelagoLook ─▶ GlowSetting.graph ─┐
                                                                                                              ▼
 HarmonicArchipelagoField.samples(level, b, settings, tick) ─▶ lifts ─▶ ArchipelagoInterference ─┐   EffectScene
 HarmonicArchipelagoField.bridgeHolds / clearanceHolds ─▶ ArchipelagoMembraneStates ─────────────┤   (emissive
 ArchipelagoSceneSnapshot (R03-G04-04, tick = ⌊7b ÷ P⌋) ─────────────────────────────────────────┤   [+ flash
                                                                                                 ▼    limit])
       HarmonicArchipelagoLitDrawing ── LitPartDrawing<ArchipelagoLitKey> (owned depth target, blit) ───▲
         └─ build/draw failure ─▶ HarmonicArchipelagoGeometryDrawing (unlit), reason recorded
```

Package dependency direction: VisualCore ← VisualCoreRendering ← ExperiencesRound03; nothing points back;
VisualCoreParameters keeps no dependency.

## Boundary APIs (Swift ↔ GLSL)

- Shared Swift and game Swift: as in [contracts/look.md](contracts/look.md).
- GLSL: `float vc_travellingGain(float core, float wave, float len, float rhythm, float x, float beat, float period)`
  (phase reduced with `fract` before `sin`); reused `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`,
  `vc_rimEmission`, `vc_srgbEncode`.
- Uniforms: `u_mvp`, `u_eye`, `u_role`, `u_key`, `u_keyI`, `u_sky`, `u_ground`, `u_specPow`, `u_specI`, `u_rimPow`,
  `u_rimI`, `u_core` (membrane core), `u_interf`, `u_stormRim`, `u_wave` (length, amplitude, rhythm, period),
  `u_beat`, `u_held` (0 or 1 for a membrane), `u_ghost` (ghost colour), `u_cap` (0.25), `u_rockShade`.
- Fail-closed paths: invalid look → `ArchipelagoLookError` at table build; interference failure for a membrane (ring
  count mismatch) → that membrane draws lit with value 0 (uv.x 0.5) and `interferenceReason` set; shader build or
  draw error → unlit fallback with `fallbackReason`; effect graph over quota → `EffectScene` passes through with
  `lastError`.

## Context lifecycle

- **Threads:** interference, states and twin are pure, built on the caller's thread; every GL object is made, used
  and released on the render thread of `RenderHost` (main actor).
- **Setup:** `LitPartDrawing` builds one renderer per part on the first frame; programs cached per class.
- **Draw:** owned depth target cleared black; classes in order island, stone, storm, membrane; blit; `EffectScene`
  glows.
- **Update:** a setting change or a tick step re-colours the membranes (their meshes change with the tick in
  R03-G04-04) and the island crowns (their meshes change with the setting); stones and storm persist; beat and
  membrane states are uniforms. Lift scale is computed once per setting (seven ticks) and cached by setting.
- **Release:** teardown, memory warning and context loss release every renderer and the depth target; retire limit
  16 (shared).
- **Failure:** program failure hands drawing to the unlit drawing; a failure there draws the clear colour only.

## CPU renderer isolation

Interference, states, twin, look and governor are pure Swift in the scene target and VisualCore; no GL type crosses
into them. The drawing reads `ArchipelagoSceneSnapshot`, `ArchipelagoLook`, coloured meshes and membrane states
only, and never writes play state.

## Numeric stability

- Lifts are exact integers (grid units) from the field; only the final ÷ scale is a Double; uv.x = (v + 1) ÷ 2
  keeps 1e-7 precision in a float, far under 2/255.
- Normalisation only above squared length 1e-20 (shared guard); `pow` with clamped bases; luminance cap divides by
  `max(lum, 1e-5)`.
- Wave phase reduced mod 1 before `sin` (s ÷ length − beat ÷ period); beat is an integer below the period.
- Twin in Double, GPU in highp float; parity bound 2/255; zero-vector cells tested separately.

## Pre-mortem: Wave mathematics visual complexity

Six months on, the failure looks like this: a dozen bright membranes overlap into a cyan haze; the interference
banding reads as noise rather than a wave; the sway and the shimmer together look like flicker; ghosts and held
membranes differ too little to tell safe from unsafe; the islands' gold crowns bloom and compete with the walkways;
storms vanish into the black sky.

Mitigations: only held membranes emit and the glow radius is ≤ 8 px at tier 0; interference takes 60 % of the
membrane's brightness so crests and troughs read clearly but the strip stays continuous; the sway steps once per
second (one tick per 60 frames) and the shimmer amplitude is ≤ 0.30 at a 7 s period; ghosts are desaturated and
capped at 0.25 (whole colour, clarification 3) against held cores ≥ 0.6; crowns are lit, not emissive, below the soft
start; storms carry a cold rim so their outline stays. Early warning: the stills of ha-081 (the most bridges) and the
crest/trough third check of SC-002.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, `ShaderBundleTests` list, READMEs, API baseline, docs, stills, manifest, ledger | dependencies, runs, ticks, commits |
| Agent A | `LookEncoding.swift`, `LookEncodingTests.swift` | shared look encoding |
| Agent B | `TravellingWave.swift`, `TravellingWaveTests.swift`, `vc/wave.glsl`, `WaveParityTests.swift` | shared wave |
| Agent C | `HarmonicArchipelagoLook.swift`, `ArchipelagoInterference.swift`, `ArchipelagoShading.swift` | look, interference, twin |
| Agent D | `HarmonicArchipelagoLookTests.swift` | host tests |
| Agent E | `HarmonicArchipelagoShaders.swift`, `HarmonicArchipelagoLitDrawing.swift` | GLSL and lit drawing |
| Agent F | `HarmonicArchipelagoLookParityTests.swift`, `HarmonicArchipelagoLitStillTests.swift` | simulator tests |

Agents A and B start together (contract fixed); C–F draft against the contract at the same time and are installed
after A and B. Agents draft in isolated scratchpad copies, never build, commit or push; the lead installs, builds,
retests, ticks and commits.

## Analysis amendments

`/speckit-analyze` on 2026-12-04 cross-checked spec, plan, tasks and checklist against the source (VisualCore test
targets `VisualCoreMathTests` and `VisualCoreParametersTests` exist; `GlowSetting` takes `softStartAbove`;
`FullScreenShaderScene` and `ProjectedCoverage` are public; `ArchipelagoPartKind` is island, membrane, stones, storm
and `ArchipelagoColorRole` island, membrane, stone, storm; `ArchipelagoSceneCache.snapshot(settings:tick:tier:)`
takes the quality tier and derives the detail tier). Two issues were found and resolved in place; no blocker remains.

- **A1 (medium):** T-019 asked the cache for "the look tier's detail tier"; the cache takes the quality tier and
  picks the detail row itself. T-019 now passes the look's quality tier.
- **A2 (low):** T-014 gave the crown vertex count as a formula not taken from the R03-G04-04 source; it now compares
  with the island mesh's count minus the rock revolution's.

Second pass (2026-12-04): A1 also applied to data-model.md §State transitions; no further finding.

Unique mechanic and shader signature: tuning two islands' standing modes so their summed wave lifts a walkway clear
of storms (R03-G04-01); the signature is the interference heightfield shading of the walkway itself (brightness
following the exact lift above the anchors' chord) with held walkways glowing and unsafe ones drawn as ghosts. No
other experience shades a strip by its lift or gates its glow on a per-bridge verdict.

Stale assumptions to verify before execution: the membrane strip's vertex layout ((M + 1 + 2) · (sides + 1) with
caps, research D5); the crown's lowest vertex 0.04 above the rock's top pole (D6); the island cap 0.26 and the
membrane core reaching ≥ 0.6 sRGB luminance (D4, tuned in T-011); 420 frames at 128 px staying a short simulator test
(T-020).

## Implementation decisions

Constants of `ArchipelagoShading` as tuned (T-011, implement-log I6): rockShade 0.60, islandCap 0.26, membraneAlbedo
0.12, stoneAlbedo 0.12, stormAlbedo 0.05, stormCap 0.20, ghost (0.32, 0.36, 0.40), ghostCap 0.25, ghostFloor 0.6,
stormRimColor (0.5, 0.6, 1.0). The island cap applies to the crown and the rock is rockShade of it (implement-log
I2). Look table: rim intensity 0.25, membrane core 1.6, interference 1.0, shimmer 0.15 / 0.15 / 0.12 / 0 (I6). The
GLSL reads every constant from `ArchipelagoShading` (no second copy). Membrane strip layout and the
mesh-with-bridge overload: implement-log I3; the constants line of the encoding: I4; tolerances: I5; the
thirds' lift-spread rule: I7.

## Complexity Tracking

None.
