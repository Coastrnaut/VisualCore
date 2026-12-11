# Implementation Plan: R03-G08-05 — Phase Prism: GLSL lighting and post-processing visual signature

**Branch**: `r03-g08-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-10 | **Spec**: [spec.md](spec.md)

## Summary

Under the owner ruling of 2026-12-03 the generic pieces live in VisualCore; the game adds only what is its own. The
copy check of research D0 finds nothing new to lift: lighting (`LitShading`, `vc/lighting.glsl`), the glass and
thin-film composition (`GlassShading`, `vc/glass.glsl`), the per-vertex part code (`VertexCode`, `vc/code.glsl`), the
travelling wave (`TravellingWave`, `vc/wave.glsl`), the radial backdrop (`RadialGradient`, `RadialBackdropFrame`,
`vc/radial.glsl`), the look encoding (`LookEncoding`), the governor (`FrameTimeGovernor`), the glow setting
(`GlowSetting`), the keyed lit part drawing and its lifecycle (`LitPartDrawing`, `LitProgramSource`,
`LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`), `EffectScene.glowWrapped` and the test kits
(`FlashCounter`, `ParityRun`, `StillProbe`, `ProjectedCoverage`) are used unchanged. No VisualCore file changes, so no
API baseline update and no reference regression (the spec's exit gates make both conditional on a lift).

- **`PhasePrismScene`** (pure):
  - `PhasePrismLook.swift` — `PrismLook`, `PrismLookTable`, `PrismLookError` (`r3-g08.look`), `PrismPartClass`,
    digest (through `LookEncoding`), glow graph (through `GlowSetting`), governor.
  - `PrismPartCodes.swift` — part codes by merge order and exact counts (research D1), `PrismStateUniforms`
    (intensities, rings, cages, dials, solved, palette; D2).
  - `PrismShading.swift` — the CPU twin of the part classes and the backdrop (D3).
- **`PhasePrismExperience`** (iOS):
  - `PhasePrismShaders.swift` — GLSL ES sources, one shading function per program class, the backdrop.
  - `PhasePrismLitDrawing.swift` — a `LitPartRenderScene` on `LitPartDrawing` and `LitDrawingLifecycle` with the
    backdrop first, wrapped by `EffectScene.glowWrapped`; falls back to `PhasePrismGeometryDrawing` on a build or
    draw failure.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency) and GLSL ES 3.00 through the shared `ShaderLibrary`.
- **Dependencies:** `PhasePrismScene` and its test target gain VisualCoreShaderSource, VisualCoreEffectsGraph,
  VisualCoreParameters and VisualCoreDiagnostics (pure VisualCore products, as `BesselFountainScene`), the test target
  also VisualCoreTestSupport; `PhasePrismExperience` gains VisualCoreEffects (iOS only) and the same pure products;
  its test target VisualCoreTestSupport and VisualCoreEffects. No new package or target; no XcodeGen change (the app
  links the experience at X-R03-G08).
- **Storage:** none. The look table is code; the governor's level is not persisted; stills only under
  `VC_WRITE_STILLS` (`TEST_RUNNER_VC_WRITE_STILLS` in the environment, never in the run-check argv).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismLook`.
- **Simulator testing (matrix iOS 27.2 and 26.5):** `scripts/xcodebuild_package.py` on ExperiencesRound03
  (`PhasePrismExperienceTests`: the R03-G08-04 still tests plus the new parity and lit still tests).
- **Target platforms:** iOS 26+; macOS 15 host (the experience target is empty there).
- **Performance goals:** twin grids (the part classes and the backdrop × 4,096 cells) and the 200-scene intensity,
  code and state sweep under 15 s on the host; coded copies O(part vertices) per changed part; state uniforms
  O(facets + rings + cages) per setting change; governor O(1) per frame; GPU cost device-only.
- **Constraints:** colour ≤ 1 per channel after the fit; glow intensity ≤ 1.5; glow targets within the shared quota;
  uniform arrays of 48 intensities, 24 ring flags and 12 cage flags (rules maxima: 3 packets × 8 beads, 12 traps); one
  dial per chamber draw; lines ≤ 120; one writer per file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth about 29 MB, two
  half-size blur targets at tier 0 about 14 MB (tier 2 quarter-size about 3.6 MB, tier 3 none), coded copies of the
  light, rings, cages, chamber and source meshes under 2 MB (the rules maximum is 60,318 vertices at row 0 and the
  largest curriculum scene 20,458, research of R03-G08-04; one copy per part, 32 bytes per vertex), the backdrop quad
  4 vertices.
- **Device automation:** prepared but disabled; frame time, thermal behaviour and look on D1–D3 after
  ImplementationLock-100.
- **Deterministic fixtures:** none on disk; digests, tier values and expected states are literals or derived from the
  bundled curriculum in the tests (format: the level id and its start or target setting).

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in the existing experience targets only |
| Visuals are code (IV) | pass: GLSL and procedural meshes; no textures or assets |
| One renderer (IV) | pass: `ShaderMeshRenderer`, `LitPartDrawing` and `EffectScene` on the GL path |
| Reuse; pure logic in packages (XIII) | pass: lighting, glass and film, code, wave, radial, encoding, governor, glow, lit drawing lifecycle and test kits reused; copy check D0 finds nothing a second game would copy |
| Public API discipline | pass: `///` docs on every new declaration; no VisualCore change, so no baseline update |
| Truth separate from picture | pass: intensities and states read the snapshot's records (built from the core); fingerprint test |
| Accessibility | pass: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; depth, brightness and pointer direction tell packet, state and dial |
| Evidence (IX) | pass: host and simulator run-checks; GPU cost device-only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: grids, 5 stills, one beat period of frames at 128 px (480 frames) |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/ExperiencesRound03/Package.swift                                                  (lead) dependencies
Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismLookProbeTests.swift           (lead) probe
Packages/ExperiencesRound03/PhasePrism/Scene/PhasePrismLook.swift                          (agent A) new
Packages/ExperiencesRound03/PhasePrism/Scene/PrismPartCodes.swift                          (agent A) new
Packages/ExperiencesRound03/PhasePrism/Scene/PrismShading.swift                            (agent A) new
Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismLookTests.swift                (agent B) new
Packages/ExperiencesRound03/PhasePrism/Experience/PhasePrismShaders.swift                  (agent C) new
Packages/ExperiencesRound03/PhasePrism/Experience/PhasePrismLitDrawing.swift               (agent C) new
Packages/ExperiencesRound03/PhasePrism/ExperienceTests/PhasePrismLookParityTests.swift     (agent D) new
Packages/ExperiencesRound03/PhasePrism/ExperienceTests/PhasePrismLitStillTests.swift       (agent D) new
docs/apps/phase-prism/stills-lit/<ios27|ios26>/pp-0X1.png                                  (lead) evidence
README.md, docs/automatedtesting.md, docs/apps/phase-prism/README.md                       (lead) docs
```

## Architecture and data flow

```text
                    VisualCore (shared)                                   Phase Prism
 LitLight ─▶ LitShading ◀─ parity ─▶ vc/lighting.glsl ◀─ #include ─ PhasePrismShaders (program classes 0…5)
 GlassShading ◀────────────────────▶ vc/glass.glsl ◀────────────── (chamber glass, film thickness per dial)
 TravellingWave ◀──────────────────▶ vc/wave.glsl ◀─────────────── (shimmer down each packet's path)
 RadialGradient ◀──────────────────▶ vc/radial.glsl ◀───────────── (backdrop quad, palette inner colour)
 VertexCode ◀──────────────────────▶ vc/code.glsl ◀─────────────── (facet, ring, cage, piece from uv.x)
 LookEncoding ─▶ PrismLookTable.digest
 FrameTimeGovernor(frame deltas) ─▶ tier ─▶ PrismLookTable.look ─▶ PrismLook ─▶ GlowSetting.graph ─────────┐
                                                                                                         ▼
 PrismSceneSnapshot records (lights, rings, cages, chambers, judgement) ─▶ PrismStateUniforms ─┐   EffectScene
 PrismSceneSnapshot parts (R03-G08-04) ─▶ PrismPartCodes ─▶ VertexCode copies ─────────────────┤   (emissive
                                                                                               ▼    [+ limit])
        PhasePrismLitDrawing ── backdrop quad, then LitPartDrawing<PrismLitKey> (depth, blit) ─────────▲
          └─ build/draw failure ─▶ PhasePrismGeometryDrawing (flat roles), reason recorded
```

Package dependency direction: VisualCore ← VisualCoreRendering ← ExperiencesRound03; nothing points back;
PhasePrismCore stays free of look code; VisualCoreTestSupport stays test-only.

## Boundary APIs (Swift ↔ GLSL)

- Game Swift: as in [contracts/look.md](contracts/look.md).
- GLSL: reused `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, the glass composition of `vc/glass.glsl` with its
  film term, `vc_vertexCode`, `vc_travellingGain`, `vc_radialGradient` with the shared backdrop frame,
  `vc_srgbEncode`, the fit. No new shared GLSL.
- Uniforms: `u_mvp`, `u_eye`, the six light uniforms (`LitProgramUniforms.lightDeclarations`), `u_packet` (colour of
  the drawn packet), `u_bead` (base, span, solved gain applied), `u_intensity[48]`, `u_layers` (for the shimmer
  position), `u_lanes`, `u_wave` (length, amplitude, rhythm, period), `u_rings[24]`, `u_cages[12]`, `u_dial` (the drawn
  chamber's dial), `u_film[4]` (thickness per dial), `u_filmLook` (index, share), `u_core` (ring, source, pointer),
  `u_cage` (tint), `u_beat`, the class constants of `PrismShading`; backdrop: the shared `RadialBackdropFrame`
  uniforms with the palette's inner colour.
- Fail-closed paths: invalid look → `PrismLookError` at table build; a part whose codes cannot be built → that part
  draws lit untinted (all code 0) and `codeReason` is set; shader build or draw error → flat fallback with
  `fallbackReason`; effect graph over quota → `EffectScene` passes through with `lastError`; a shared
  `VertexCodeError` never reaches the drawing (mapped to `.codes(part:)`).

## Context lifecycle

- **Threads:** codes, uniforms, states and twin are pure, built on the caller's thread; every GL object is made,
  used and released on the render thread of `RenderHost` (main actor).
- **Setup:** `LitPartDrawing` builds one renderer per part on the first frame; programs cached per program class; the
  backdrop renderer is a 4-vertex quad drawn first with depth writes off (`LitDrawingLifecycle` owns setup, memory
  warnings and teardown).
- **Draw:** owned depth target cleared black; backdrop; programs in order frame, cages, chambers, sources, rings,
  lights; blit; `EffectScene` glows.
- **Update:** a setting change re-compiles the snapshot through the R03-G08-04 cache; changed chambers and sources
  and every light part get new coded copies (frame, rings and cages keep theirs); intensities, ring and cage flags,
  the solved gain and beat are uniforms.
- **Release:** teardown, memory warning and context loss release every renderer, the backdrop and the depth target;
  retire limit 16 (shared).
- **Failure:** program failure hands drawing to the flat drawing; a failure there draws the clear colour only.

## CPU renderer isolation

Codes, uniforms, states, twin, look and governor are pure Swift in the scene target; no GL type crosses into them.
The drawing reads `PrismSceneSnapshot`, `PrismLook`, coded meshes and `PrismStateUniforms` only, and never writes
play state.

## Numeric stability

- Codes are multiples of 1/64, 1/16 or 1/8 (exact in float); the decode rounds, so interpolation across a triangle
  of one run returns its code on CPU and GPU.
- Intensities n ÷ 4^k with n ≤ 4^8 = 65,536 are exact in 32-bit floats (a numerator below 2^24 over a power of two);
  √t is evaluated in highp on the GPU and in Double on the CPU, within the parity bound.
- Ring and cage flags are 0.0 or 1.0 (exact); indices from codes are integers below the array sizes; a code past the
  array is clamped by the decode (the shared rule) and never indexes out of range.
- Normalisation only above squared length 1e-20 (shared guard); `pow` with clamped bases; luminance cap divides by
  `max(lum, 1e-5)`.
- Wave phase reduced mod 1 before `sin` (shared); beat is an integer below the period.
- Twin in Double, GPU in highp float; parity bound 2/255; zero-vector cells tested separately.

## Pre-mortem: Wave mathematics visual complexity

Six months on, the failure looks like this: every bead glows at nearly the same brightness, so the interference
pattern (the whole puzzle) reads as a uniform grid of dots; the three packets' colours mix where their beads overlap in
projection and the player cannot tell which packet reaches which facet; the shimmer's moving crest is read as a change
of intensity, so the player thinks a facet flickers between half and full; the chambers' film colours are so
saturated that they compete with the beads and the eye cannot find the light; a dim ring beside a full bead of
another packet looks lit; the glow of a solved crystal of 3 packets × 48 beads fills the frame with haze.

Mitigations: the facet gain spans beadSpan over √t, and √t is also the R03-G08-04 radius rule, so brightness and size
both separate a quarter (√t = 0.5) from a full facet; packets sit at their own depths 0.44 apart and the camera of
R03-G08-06 views them at an angle; the shimmer amplitude is at most 0.25 of the bead gain and its period 8 s, so the
order of intensities within a packet survives every beat (checked in the twin over one period); the film share stays
≤ 0.60 and the chamber glass is capped below the soft start; rings emit gold, a hue apart from the three packet
colours, and stand 0.17 … 0.20 around the bead; only full rings and solved beads reach the glow, glow radius ≤ 8 px at
tier 0; the backdrop stays below 0.05 luminance. Early warning: the stills of pp-081 (the largest of the five) and
SC-002's full-over-dimmest check.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, docs, probe, stills, ledger | dependencies, probe, runs, ticks, commits |
| Agent A | `PhasePrismLook.swift`, `PrismPartCodes.swift`, `PrismShading.swift` | look, codes, uniforms, twin |
| Agent B | `PhasePrismLookTests.swift` | host tests |
| Agent C | `PhasePrismShaders.swift`, `PhasePrismLitDrawing.swift` | GLSL and lit drawing |
| Agent D | `PhasePrismLookParityTests.swift`, `PhasePrismLitStillTests.swift` | simulator tests |

The lead first runs the probe: the part-code run lengths of every piece at the four detail rows and the twin's
luminance per class at the proposed constants on a fixed normal set, to fix the class constants and tier values before
agents draft against them. Agents A–D draft against the contract at the same time in isolated scratchpad copies, never
build, commit or push; the lead installs, builds, retests, ticks and commits.

## Implementation decisions

Recorded at implement (probe results, tuned tier values, palette inner colours).

- **Probe (T-002, run-checks probe and probe-2, 2026-12-10).** Vertex counts per detail row 0 … 3: bevelled box 380,
  212, 212, 92 (body, guide and lock alike: the count depends only on the bevel segments); capsule 74, 44, 44, 22
  (pointer and cage bar alike); sphere 145, 101, 65, 37 (4s² + 1); band 245, 185, 125, 85 (5 (s + 1)). These are the
  run lengths of research D1.
- **Class constants (probe).** Research D3 stands with one addition: the chamber glass is capped at linear luminance
  0.12 (`glassCap`); uncapped by its own cap the full film reached the shared 0.25 and outshone a magenta source
  (probe run 1). Means over 64 normals: full ring 1.24 (face-on 1.24), solved beads at t = 1 0.86 … 1.20, sources
  0.147 … 0.190, chambers 0.120, metal 0.052, backdrop centres 0.014 … 0.025; unsolved emission peak 0.495 < 0.55,
  least solved emission 0.786 > 0.55; least pairwise film distance 0.47 ≥ 0.05. The glass uses edge power 0 so the
  dial's film shows face-on.
- **Palette inner colours.** Research D6 unchanged.
- **Tuned at implement (2026-12-10; spec ranges unchanged).** ringCore 1.4 → 1.05 and solvedGain 3.0 → 2.5, beadSpan
  0.35 → 0.28. Reasons, measured: at 1.4 and 3.0 a full ring and a solved bead both pass linear luminance 1, which the
  shared fit turns white, so the stills' order full ring > beads failed (iOS 27.2 try 2: ring = beads = 1.000); and the
  whole face-on colour of an unsolved bead at full intensity with the largest shimmer (lit + specular + emission, as the
  glow's threshold sees it) was 0.594 > 0.55 (host test). Now: full ring mean 0.957 (face-on 0.960), unsolved face-on
  peak 0.525 < 0.55, least solved emission 0.564 > 0.55, solved face-on floor 0.634; stills order ring 0.907 … 0.918 >
  beads 0.705 … 0.906. The probe's unsolved peak now measures the whole face-on colour.
- **Uncoded light vertex.** Code 0 on a light part is metal on the GPU and in `PrismShading.partClass` (a failed coding
  never glows).
- **Look digest** pinned: 3c5f3918…c24a (host runs host-look and host-look-pin; iOS 27.2 equal).

## Complexity Tracking

None.

## Analysis amendments

`/speckit-analyze` on 2026-12-10 ([analysis.md](analysis.md)) found three issues, all resolved in place; no blocker
remains.

- **A1 (high):** ring, cage and chamber limits were curriculum maxima; arrays and scales now follow the rules maxima
  (rings 24 at scale 32, cages 12 at scale 16, dials 24), 84 uniform vectors at worst.
- **A2 (medium):** the palette comes from the curriculum entry through `PrismPalette(name:)`, an argument of
  `PrismStateUniforms` and the drawing.
- **A3 (low):** `compare_stills.py --dir docs/apps/phase-prism/stills-lit`.
