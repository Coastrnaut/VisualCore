# Implementation Plan: R03-G10-05 — Standing Wave Garden: GLSL lighting and post-processing visual signature

**Branch**: `r03-g10-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-25 | **Spec**: [spec.md](spec.md)

## Summary

Under the owner ruling of 2026-12-03 the generic pieces live in VisualCore; the game adds only what is its own. The
look mirrors Polar Waveglass's (R03-G09-05) file for file: lighting (`LitShading`, `vc/lighting.glsl`), the glass and
thin-film composition (`GlassShading`, `vc/glass.glsl`), the per-vertex part code (`VertexCode`, `vc/code.glsl`), the
travelling wave used at wave 0 as the standing pulse (`TravellingWave`, `vc/wave.glsl`), the radial backdrop
(`RadialGradient`, `RadialBackdropFrame`, `vc/radial.glsl`), the look encoding (`LookEncoding`), the governor
(`FrameTimeGovernor`), the glow setting (`GlowSetting`), the keyed lit part drawing and its lifecycle
(`LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`, `LitDrawingLifecycle`, `LitPartRenderScene`),
`EffectScene.glowWrapped` and the test kits (`FlashCounter`, `ParityRun`, `StillProbe`, `ProjectedCoverage`) are used
unchanged. The copy check (research D0) lifts two pieces this game would otherwise copy:
`UniformArrayPadding.padded(_:count:)` (VisualCoreShaderSource; three identical game copies) and
`GlowSetting.scaled(by:softStartAbove:)` (VisualCoreEffectsGraph; Polar Waveglass's variety-scaled glow), each with
tests, the API baseline update and the reference regression.

- **`StandingWaveGardenScene`** (pure):
  - `StandingWaveGardenLook.swift` — `GardenLook`, `GardenLookTable`, `GardenLookError` (`r3-g10.look`),
    `GardenPartClass`, `GardenPalette`, `GardenVariety`, digest (through `LookEncoding`), glow graph (through
    `GlowSetting`), governor, the variety scaling.
  - `GardenPartCodes.swift` — part codes by merge order and exact counts (research D1), `GardenStateUniforms`
    (heights per membrane, placed seeds, snagged thorns, solved, palette, variety; D2), the height rule η(x) (D4).
  - `GardenShading.swift` — the CPU twin of the part classes and the backdrop (D3).
- **`StandingWaveGardenExperience`** (iOS):
  - `StandingWaveGardenShaders.swift` — GLSL ES sources, one shading function per program class, the backdrop.
  - `StandingWaveGardenLitDrawing.swift` — a `LitPartRenderScene` on `LitPartDrawing` and `LitDrawingLifecycle` with
    the backdrop first, wrapped by `EffectScene.glowWrapped`; falls back to `StandingWaveGardenGeometryDrawing` on a
    build or draw failure.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency) and GLSL ES 3.00 through the shared `ShaderLibrary`.
- **Dependencies:** `StandingWaveGardenScene` and its test target gain VisualCoreShaderSource, VisualCoreEffectsGraph,
  VisualCoreParameters and VisualCoreDiagnostics (pure VisualCore products, as `PolarWaveglassScene`), the test target
  also VisualCoreTestSupport; `StandingWaveGardenExperience` gains VisualCoreEffects (iOS only) and the same pure
  products; its test target VisualCoreTestSupport and VisualCoreEffects. No new package or target; no XcodeGen change
  (the app links the experience at X-R03-G10).
- **Storage:** none. The look table is code; the governor's level is not persisted; stills only under
  `VC_WRITE_STILLS` (`TEST_RUNNER_VC_WRITE_STILLS` in the environment, never in the run-check argv).
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenLook`.
- **Simulator testing (matrix iOS 27.2 and 26.5):** `scripts/xcodebuild_package.py` on ExperiencesRound03
  (`StandingWaveGardenExperienceTests`: the R03-G10-04 still tests plus the new parity and lit still tests).
- **Target platforms:** iOS 26+; macOS 15 host (the experience target is empty there).
- **Performance goals:** twin grids (the part classes and the backdrop × 4,096 cells) and the 200-scene height, code
  and state sweep under 15 s on the host (printed, not asserted); coded copies O(part vertices) per changed part;
  state uniforms O(Σ bed lengths + seeds + thorns) per setting change; governor O(1) per frame; GPU cost device-only.
- **Constraints:** colour ≤ 1 per channel after the fit; glow intensity ≤ 1.5 after the glow variety; glow targets
  within the shared quota; uniform arrays of 97 heights (one bed of the widest garden), 12 placed flags and 12 snagged
  flags (rules maxima); lines ≤ 120; one writer per file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth about 29 MB, two
  half-size blur targets at tier 0 about 14 MB (tier 2 quarter-size about 3.6 MB, tier 3 none), coded copies of the
  frame, seeds, sockets, thorns and membrane meshes under 1 MB (the rules maximum is 22,459 vertices at row 0 and the
  largest curriculum scene swg-100 14,544, R03-G10-04 probe; one copy per coded part, 32 bytes per vertex), the
  backdrop quad 4 vertices.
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
| Reuse; pure logic in packages (XIII) | pass: lighting, glass and film, code, wave, radial, encoding, governor, glow, lit drawing lifecycle and test kits reused; D0 lifts the padded uniform array and the scaled glow before agents draft |
| Public API discipline | pass: `///` docs on every new declaration; the two lifts with the API baseline update and the reference regression |
| Truth separate from picture | pass: heights and states read the snapshot's records (built from the core); fingerprint test |
| Accessibility | pass: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; brightness, emission and shape tell seed, socket and dial state |
| Evidence (IX) | pass: host and simulator run-checks; GPU cost device-only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: grids, 5 stills, one beat period of frames at 128 px (480 frames) |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting.swift                              (lead) lift
Packages/VisualCore/Tests/VisualCoreEffectsGraphTests/GlowSettingScaledTests.swift                (lead) new
Packages/VisualCore/Sources/VisualCoreShaderSource/UniformArrayPadding.swift                      (lead) lift
Packages/VisualCore/Tests/VisualCoreShaderSourceTests/UniformArrayPaddingTests.swift              (lead) new
docs/api/                                                                                          (lead) baseline
Packages/ExperiencesRound03/Package.swift                                                         (lead) deps
Packages/ExperiencesRound03/StandingWaveGarden/SceneTests/StandingWaveGardenLookProbeTests.swift  (lead) probe
Packages/ExperiencesRound03/StandingWaveGarden/Scene/StandingWaveGardenLook.swift                 (agent A) new
Packages/ExperiencesRound03/StandingWaveGarden/Scene/GardenPartCodes.swift                        (agent A) new
Packages/ExperiencesRound03/StandingWaveGarden/Scene/GardenShading.swift                          (agent A) new
Packages/ExperiencesRound03/StandingWaveGarden/SceneTests/StandingWaveGardenLookTests.swift       (agent B) new
Packages/ExperiencesRound03/StandingWaveGarden/Experience/StandingWaveGardenShaders.swift         (agent C) new
Packages/ExperiencesRound03/StandingWaveGarden/Experience/StandingWaveGardenLitDrawing.swift      (agent C) new
Packages/ExperiencesRound03/StandingWaveGarden/ExperienceTests/StandingWaveGardenLookParityTests.swift (agent D)
Packages/ExperiencesRound03/StandingWaveGarden/ExperienceTests/StandingWaveGardenLitStillTests.swift   (agent D)
docs/apps/standing-wave-garden/stills-lit/<ios27|ios26>/swg-0X1.png                                (lead) evidence
README.md, docs/automatedtesting.md                                                                (lead) docs
```

## Architecture and data flow

```text
                    VisualCore (shared)                                   Standing Wave Garden
 LitLight ─▶ LitShading ◀─ parity ─▶ vc/lighting.glsl ◀─ #include ─ StandingWaveGardenShaders (program classes 0…6)
 GlassShading ◀────────────────────▶ vc/glass.glsl ◀────────────── (membrane glass, film thickness of η(x))
 TravellingWave (wave 0) ◀─────────▶ vc/wave.glsl ◀─────────────── (standing pulse of the crest glow)
 RadialGradient ◀──────────────────▶ vc/radial.glsl ◀───────────── (backdrop quad, palette inner colour)
 VertexCode ◀──────────────────────▶ vc/code.glsl ◀─────────────── (seed, socket, thorn, mark piece from uv.x)
 LookEncoding ─▶ GardenLookTable.digest
 FrameTimeGovernor(frame deltas) ─▶ tier ─▶ GardenLookTable.look ─▶ GardenLook ─▶ GlowSetting.graph ─────────────┐
                                                                                                              ▼
 GardenSceneSnapshot records (beds, seeds, thorns, judgement) ─▶ GardenStateUniforms ─┐               EffectScene
 GardenSceneSnapshot parts (R03-G10-04) ─▶ GardenPartCodes ─▶ VertexCode copies ───────┤               (emissive
                                                                                       ▼                [+ limit])
        StandingWaveGardenLitDrawing ── backdrop quad, then LitPartDrawing<GardenLitKey> (depth, blit) ───────▲
          └─ build/draw failure ─▶ StandingWaveGardenGeometryDrawing (flat roles), reason recorded
```

Package dependency direction: VisualCore ← VisualCoreRendering ← ExperiencesRound03; nothing points back;
StandingWaveGardenCore stays free of look code; VisualCoreTestSupport stays test-only.

## Boundary APIs (Swift ↔ GLSL)

- Game Swift: as in [contracts/look.md](contracts/look.md).
- GLSL: reused `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, the glass composition of `vc/glass.glsl` with its
  film term, `vc_vertexCode`, `vc_travellingGain`, `vc_radialGradient` with the shared backdrop frame,
  `vc_srgbEncode`, the fit. Game GLSL: `swg_eta(vec3 world)`, the height rule of research D4 over `u_heights` and
  `u_bed` (twin `GardenPartCodes.eta(x:heights:left:)`). No new shared GLSL (D0).
- Uniforms: `u_mvp`, `u_eye`, the six light uniforms (`LitProgramUniforms.lightDeclarations`), `u_heights[97]`,
  `u_bed` (left wall, length), `u_crestColour`, `u_crest` (base, span, solved gain applied), `u_pulse` (the standing
  gain of the beat, from the shared rule), `u_placed[12]`, `u_snagged[12]`, `u_counts` (seeds, thorns), `u_film` (min,
  max, index, share), `u_core` (seed, socket, mark), `u_warn` (tint), `u_adjustable` (wall or mode dial turns), the
  class constants of `GardenShading`; backdrop: the shared `RadialBackdropFrame` uniforms with the palette's inner
  colour.
- Fail-closed paths: invalid look → `GardenLookError` at table build; a part whose codes cannot be built → that part
  draws lit untinted (all code 0) and `codeReason` is set; shader build or draw error → flat fallback with
  `fallbackReason`; effect graph over quota → `EffectScene` passes through with `lastError`; a shared
  `VertexCodeError` never reaches the drawing (mapped to `.codes(part:)`).

## Context lifecycle

- **Threads:** codes, uniforms, states and twin are pure, built on the caller's thread; every GL object is made,
  used and released on the render thread of `RenderHost` (main actor).
- **Setup:** `LitPartDrawing` builds one renderer per part on the first frame; programs cached per program class; the
  backdrop renderer is a 4-vertex quad drawn first with depth writes off (`LitDrawingLifecycle` owns setup, memory
  warnings and teardown).
- **Draw:** owned depth target cleared black; backdrop; programs in order frame, walls, sockets, thorns, membranes,
  seeds; blit; `EffectScene` glows.
- **Update:** a setting change re-compiles the snapshot through the R03-G10-04 cache; the changed membrane and wall
  parts and the seeds part get new copies (frame, sockets and thorns keep theirs); heights, placed and snagged flags,
  the solved gain and the pulse are uniforms.
- **Release:** teardown, memory warning and context loss release every renderer, the backdrop and the depth target;
  retire limit 16 (shared).
- **Failure:** program failure hands drawing to the flat drawing; a failure there draws the clear colour only.

## CPU renderer isolation

Codes, uniforms, states, twin, look and governor are pure Swift in the scene target; no GL type crosses into them.
The drawing reads `GardenSceneSnapshot`, `GardenLook`, coded meshes and `GardenStateUniforms` only, and never writes
play state.

## Numeric stability

- Codes are multiples of 1/16 or 1/4 (exact in float); the decode rounds, so interpolation across a triangle of one
  run returns its code on CPU and GPU.
- Heights are integers −64 … 64 (exact in 32-bit floats); η is clamped to 0 … 1; the division by 64 is a power of
  two (exact).
- The cell coordinate X = 8 · x is exact for the cell points (x = X ÷ 8, a power-of-two division); k = clamp(⌊X − a⌋,
  0, e − a − 1) keeps k + 1 inside the bed's array, so a ring vertex a little outside the bed (the strip's caps at
  the walls) reads the end value, which is 0 at both walls; a bed of length 1 has k = 0 always.
- Placed and snagged flags are 0.0 or 1.0 (exact); indices from codes are integers below the array sizes; a code past
  the count is drawn as metal (`u_counts`) and never indexes out of range.
- Normalisation only above squared length 1e-20 (shared guard); `pow` with clamped bases; luminance cap divides by
  `max(lum, 1e-5)`.
- Pulse phase from the shared rule (beat reduced mod P before `sin`); beat is an integer below the period.
- Twin in Double, GPU in highp float; parity bound 2/255; zero-vector cells tested separately.

## Pre-mortem: Wave mathematics visual complexity

Six months on, the failure looks like this: the crest lines glow at nearly the same brightness along a bed, so the
standing wave (the whole puzzle) reads as a flat bar; the film bands are so saturated that they hide the crest; the
pulse is read as a travelling wave, so the player thinks a crest moved; placed and unplaced seeds look alike at a
glance; a lit socket and a dark one differ only in hue; the glow of five solved membranes fills the frame with haze
and swallows the seeds; a seed bead sits on a crest of the same colour and disappears.

Mitigations: the crest gain spans crestSpan over η, and η is also the membrane's height above the ground line, so
brightness and position both separate an antinode from a node; the film share stays ≤ 0.60 and the membrane glass is
capped below the soft start; the pulse amplitude is at most 0.25 (0.2875 with the ripple variety) of the
height-driven gain, its period 8 s, and it scales every point of a bed by one factor, so the brightness order along
a bed survives every beat (checked in the twin over one period); placed seeds emit gold above the glow, unplaced
seeds are dim (≤ 0.25) amber, so brightness alone ranks them; seed beads stand in front of the membranes (z 0.30
against 0.20) and are gold, never a palette crest colour; lit sockets emit, dark ones are dull metal; only the solved
membranes, placed seeds and lit sockets reach the glow, glow radius ≤ 8 px at tier 0; the backdrop stays below 0.05
luminance. Early warning: the stills of swg-081 and swg-061 (the widest gardens of the five) and SC-002's
antinode-over-node check.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, the two D0 lifts and their tests, API baseline, docs, probe, stills, ledger | lifts, dependencies, probe, runs, reference regression, ticks, commits |
| Agent A | `StandingWaveGardenLook.swift`, `GardenPartCodes.swift`, `GardenShading.swift` | look, codes, uniforms, twin |
| Agent B | `StandingWaveGardenLookTests.swift` | host tests |
| Agent C | `StandingWaveGardenShaders.swift`, `StandingWaveGardenLitDrawing.swift` | GLSL and lit drawing |
| Agent D | `StandingWaveGardenLookParityTests.swift`, `StandingWaveGardenLitStillTests.swift` | simulator tests |

The lead first runs the probe: the part-code run lengths of every piece at the four detail rows (sphere, capsule,
bevelled box, strip mark) and the twin's luminance per class at the proposed constants on a fixed normal set, to fix
the class constants and tier values before agents draft against them. Agents A–D draft against the contract at the
same time in isolated scratchpad copies, never build, commit or push; the lead installs, builds, retests, ticks and
commits.

## Implementation decisions

Recorded at implement (probe results, tuned tier values, palette colours).

**Probe T-005 (2026-12-25, run-check `probe`).** Vertex counts per detail row (`PROBE runs`): a sphere (bead, wall
mark, adjustable mode mark) 4s² + 1 (145, 101, 65, 37); a capsule (rise, socket post, ground line) 74, 44, 44, 22; a
bevelled box (thorn band, end post, wall lock, fixed mode cube) 380, 212, 212, 92. The membrane strip's count depends
on the bed length and is read from the part itself (strip = part total − mode marks). The proposed constants of
research D3 passed every check on run 1 (run 1 values below); the GL stills then tuned crestBase 0.20, crestSpan
0.19 and seedCore 1.20 (research D3, "Tuned at implement"): placed seed mean 0.872 > solved membrane mean (η averaged)
0.647 … 0.805 > lit socket 0.577 > pale glass 0.100 > metal 0.052 > backdrop centre at most 0.022; unplaced seed and
snagged thorn at most 0.25, frosted thorn and metal at most 0.07, wall mark at most 0.10, pale glass at most 0.12;
face-on, the open membrane at η = 1 with the largest pulse peaks at 0.532 (below 0.55), the least solved membrane at
η = 0.5 is 0.647, a placed seed 0.875 and a lit socket 0.580; the least film distance is 0.646. Solved membranes at
η = 1 exceed 1 in linear luminance (up to 1.15) before the fit; the fit keeps every channel ≤ 1.

## Complexity Tracking

None.
