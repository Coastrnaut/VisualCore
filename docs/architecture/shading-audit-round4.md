# Shading audit for Round 4 (R04-F05)

**Date**: 2026-12-27 · **Gate**: R04-F05 · **Prior completions**: R04-F04
([geometry audit](geometry-audit-round4.md)), R04-F03 ([math audit](math-audit-round4.md)) and R03-F05 ·
**Specification**: [R04-F05](../../specs/r04-f05-shader-variant-compilation-and-emis/spec.md)

**Verdict:** the 25 Round 4 games have 37 shading needs in 8 families. One existing piece covers 11 of them, 9 are
compositions of existing pieces, 13 are served by the pieces P1 … P5 this gate added, 3 by the small lift P6,
and 1 belongs to the render feature R04-F06. The GPU agrees with the CPU twins within 1 of 255 on the iOS 27.2 and
26.5 simulators (§4), and six stills show the pieces on iOS 27.2 (§5).

- **Source of the needs:** the `design` texts of R04-G01 … R04-G25 in `docs/catalog/experience-catalog.json` and
  section 3.2 of `docs/archive/planning/rounds/round4.md`. Words in quotation marks are quoted from there.
- **Places:** paths are relative to `Packages/VisualCore/Sources/` or `Packages/VisualCoreRendering/Sources/`. Line
  numbers are those of commit `59564e164`.
- **Checks:** the audit script of the planning model compares every place below with the sources and every row with its
  own list. `scripts/check_doc_names.py` checks that the cited names exist.
- **The games are not built yet.** This audit says what each one should call. It does not say that a game works.
- **Recorded games keep their own copies.** They adopt a piece when they are next changed (clarification O2).

## 1. Totals

| Verdict | Needs | Meaning |
|---|---|---|
| covered | 11 | an existing piece does it, with the inputs it takes |
| composition | 9 | existing pieces used together; no new code in VisualCore |
| gap | 13 | served by a piece of this gate, P1 … P5 |
| lift | 3 | served by P6, which ends copies of a formula that existed |
| R04-F06 | 1 | a render or particle effect of the next feature |

The needs name 37 declarations: 24 that existed and 13 of this gate.

## 2. Needs by family

"Geometry need" is the number of the same need in the [geometry audit](geometry-audit-round4.md), which left it to the
shader features.

### Crystal solids

| No. | Games | Need | Geometry need | Declarations | Verdict |
|---|---|---|---|---|---|
| 1 | G01, G02, G03, G04, G19, G20, G25 | 'layered facet reflection' | 10 | `vc_sky` VisualCoreRendering/GLSL/vc/sky.glsl:11, `vc_rimEmission` VisualCoreRendering/GLSL/vc/surface.glsl:11 | composition |
| 2 | G01, G02, G03, G04, G19, G20, G25 | 'faux dispersion' | 10 | `vc_dispersedRays` VisualCoreRendering/GLSL/vc/disperse.glsl:20, `DispersionShading.rays` VisualCoreShaderSource/DispersionShading.swift:43, `vc_sky` VisualCoreRendering/GLSL/vc/sky.glsl:11 | gap P2 |
| 3 | G01, G02, G03, G04, G19, G20, G25 | 'gradient interiors' | none | `vc_radialGradient` VisualCoreRendering/GLSL/vc/radial.glsl:11, `vc_glassColour` VisualCoreRendering/GLSL/vc/glass.glsl:17 | composition |
| 4 | G01, G02, G03, G04, G19, G20, G25 | 'faceted signed-distance fields' | 8 | `SDFShape.glslFunction` VisualCoreScenes/SDFShaderSource.swift:14, `vc_sdRoundBox` VisualCoreRendering/GLSL/vc/sdfshape.glsl:11 | composition |
| 5 | G01, G02, G03, G04, G19, G20, G25 | 'thin edge emissive', G01 'glowing beveled edge networks' | none | `GlowSetting.graph` VisualCoreEffectsGraph/GlowSetting.swift:119, `EmissiveReference` VisualCoreEffectsGraph/EmissiveReference.swift:17 | covered |
| 6 | G03 | 'fast staccato light cascades' over coloured gems | none | `GlowSetting.graph(key:)` VisualCoreEffectsGraph/GlowSetting+Key.swift:23, `GlowKey` VisualCoreEffectsGraph/GlowSetting+Key.swift:8, `vc_capPeak` VisualCoreRendering/GLSL/vc/peak.glsl:10 | gap P5 |

### Wave mathematics

| No. | Games | Need | Geometry need | Declarations | Verdict |
|---|---|---|---|---|---|
| 7 | G05 | 'interference color' | 21 | `vc_thinFilm` VisualCoreRendering/GLSL/vc/surface.glsl:20 | covered |
| 8 | G05 | 'normal-based emission' | 21 | `vc_rimEmission` VisualCoreRendering/GLSL/vc/surface.glsl:11 | covered |
| 9 | G05 | 'reveal resonant contours on solids' | 21 | `vc_contour` VisualCoreRendering/GLSL/vc/contour.glsl:11, `ContourShading.value` VisualCoreShaderSource/ContourShading.swift:33 | gap P3 |
| 10 | G05 | 'translucent waves' | none | `vc_glassColour` VisualCoreRendering/GLSL/vc/glass.glsl:17, `LitPartDrawing.translucentClasses` VisualCoreRendering/LitPartDrawing.swift:131 | composition |
| 11 | G05 | emitters that breathe with the beat | none | `TravellingWave.breath` VisualCoreParameters/TravellingWave+Breath.swift:10, `TravellingWave.gain` VisualCoreParameters/TravellingWave.swift:30 | lift P6 |

### Temporal puzzles

| No. | Games | Need | Geometry need | Declarations | Verdict |
|---|---|---|---|---|---|
| 12 | G06, G07, G08, G15, G21 | 'reversible shader deformation' | 25 | `vc_motionMove` VisualCoreRendering/GLSL/vc/motion.glsl:15, `vc_motionTwist` VisualCoreRendering/GLSL/vc/motion.glsl:24, `VertexMotion` VisualCoreShaderSource/VertexMotion.swift:28, `TickBlend` VisualCoreParameters/TickBlend.swift:8 | gap P4 |
| 13 | G06, G07, G08, G15, G21 | 'motion trails' | none | `vc_ghostWeight` VisualCoreRendering/GLSL/vc/ghosttrail.glsl:8, `Mesh.tickRibbon` VisualCoreScenes/CurveMeshes+Ticks.swift:35 | covered |
| 14 | G06, G07, G08, G15, G21 | 'ghost snapshots' | none | `vc_ghostFade` VisualCoreRendering/GLSL/vc/surface.glsl:30 | covered |
| 15 | G06, G07, G08, G15, G21 | a moving vertex stage and switches per program class (every other game may use it) | none | `LitProgramStage` VisualCoreRendering/LitProgramTable+Stages.swift:25, `LitProgramSource.table(stages:)` VisualCoreRendering/LitProgramTable+Stages.swift:60 | gap P1 |
| 16 | G06, G07, G08, G15, G21 | pulses that breathe with the beat | none | `TravellingWave.breath` VisualCoreParameters/TravellingWave+Breath.swift:10, `TravellingWave.gain` VisualCoreParameters/TravellingWave.swift:30 | lift P6 |

### Chromatic logic

| No. | Games | Need | Geometry need | Declarations | Verdict |
|---|---|---|---|---|---|
| 17 | G09, G13, G18 | 'GLSL color wheel' | none | `vc_hueWheel` VisualCoreRendering/GLSL/vc/hue.glsl:11, `vc_hueRotate` VisualCoreRendering/GLSL/vc/spectral.glsl:36 | covered |
| 18 | G09, G13, G18 | 'translucent solids' | none | `vc_glassColour` VisualCoreRendering/GLSL/vc/glass.glsl:17, `LitPartDrawing.translucentClasses` VisualCoreRendering/LitPartDrawing.swift:131 | covered |
| 19 | G09, G13, G18 | 'emissive edge tubes' in every hue | none | `GlowSetting.graph(key:)` VisualCoreEffectsGraph/GlowSetting+Key.swift:23, `GlowKey` VisualCoreEffectsGraph/GlowSetting+Key.swift:8, `vc_capPeak` VisualCoreRendering/GLSL/vc/peak.glsl:10 | gap P5 |
| 20 | G09 | 'spiraling spectral particles converge on a bright core' | 35 | `ParticleRenderer` VisualCoreRendering/ParticleRenderer.swift:19 | R04-F06 |

### Shadow construction

| No. | Games | Need | Geometry need | Declarations | Verdict |
|---|---|---|---|---|---|
| 21 | G10, G11, G12, G14, G17 | 'CPU-projected analytic soft shadow stencil' | none | `PlanarShadowRenderer` VisualCoreRendering/PlanarShadowRenderer.swift:31 | covered |
| 22 | G10, G11, G12, G14, G17 | 'light shaft geometry' | none | `Mesh.loft` VisualCoreScenes/MeshShapes+Loft.swift:38, `BeamRenderer` VisualCoreRendering/BeamRenderer.swift:56 | covered |
| 23 | G11 | 'concentric iridescent edges' | none | `vc_contour` VisualCoreRendering/GLSL/vc/contour.glsl:11, `vc_thinFilm` VisualCoreRendering/GLSL/vc/surface.glsl:20 | gap P3 |
| 24 | G12 | 'slowly morphing signed-distance solid' | 43 | `SDFShape.glslFunction` VisualCoreScenes/SDFShaderSource.swift:14, `vc_opSmoothUnion` VisualCoreRendering/GLSL/vc/sdfshape.glsl:25 | composition |
| 25 | G14 | 'golden rim lights' | none | `vc_rimEmission` VisualCoreRendering/GLSL/vc/surface.glsl:11 | covered |

### Spatial puzzles

| No. | Games | Need | Geometry need | Declarations | Verdict |
|---|---|---|---|---|---|
| 26 | G16 | 'SDF-style surfaces' | 47 | `SDFShape.glslFunction` VisualCoreScenes/SDFShaderSource.swift:14, `vc_sdRoundBox` VisualCoreRendering/GLSL/vc/sdfshape.glsl:11 | composition |
| 27 | G16 | 'translucent prisms', 'approximated Fresnel' | none | `vc_glassColour` VisualCoreRendering/GLSL/vc/glass.glsl:17, `vc_rimEmission` VisualCoreRendering/GLSL/vc/surface.glsl:11 | covered |
| 28 | G16 | 'wavelength-band beams' leaving a prism | none | `vc_dispersedRays` VisualCoreRendering/GLSL/vc/disperse.glsl:20, `DispersionShading.rays` VisualCoreShaderSource/DispersionShading.swift:43 | gap P2 |
| 29 | G16 | 'selected-edge glow' in the hue of its beam | none | `GlowSetting.graph(key:)` VisualCoreEffectsGraph/GlowSetting+Key.swift:23, `GlowKey` VisualCoreEffectsGraph/GlowSetting+Key.swift:8, `vc_capPeak` VisualCoreRendering/GLSL/vc/peak.glsl:10 | gap P5 |

### Wave optics

| No. | Games | Need | Geometry need | Declarations | Verdict |
|---|---|---|---|---|---|
| 30 | G22, G24 | 'chromatic dispersion approximations' | 51 | `vc_dispersedRays` VisualCoreRendering/GLSL/vc/disperse.glsl:20, `DispersionShading.rays` VisualCoreShaderSource/DispersionShading.swift:43 | gap P2 |
| 31 | G22, G24 | 'projected caustics' | 51 | `vc_contour` VisualCoreRendering/GLSL/vc/contour.glsl:11, `vc_gradientNoise` VisualCoreRendering/GLSL/vc/noise.glsl:14 | gap P3 |
| 32 | G22, G24 | 'SDF optics', 'gradient materials' | 51 | `SDFShape.glslFunction` VisualCoreScenes/SDFShaderSource.swift:14, `vc_radialGradient` VisualCoreRendering/GLSL/vc/radial.glsl:11 | composition |
| 33 | G22, G24 | wavelength-coded beams and trails that glow | none | `GlowSetting.graph(key:)` VisualCoreEffectsGraph/GlowSetting+Key.swift:23, `GlowKey` VisualCoreEffectsGraph/GlowSetting+Key.swift:8, `vc_capPeak` VisualCoreRendering/GLSL/vc/peak.glsl:10 | gap P5 |

### Acoustic geometry

| No. | Games | Need | Geometry need | Declarations | Verdict |
|---|---|---|---|---|---|
| 34 | G23 | 'glowing distance bands' | 56 | `vc_contour` VisualCoreRendering/GLSL/vc/contour.glsl:11, `ContourShading.value` VisualCoreShaderSource/ContourShading.swift:33 | gap P3 |
| 35 | G23 | 'volumetric-look pulse shells' | none | `vc_rimEmission` VisualCoreRendering/GLSL/vc/surface.glsl:11, `LitPartDrawing.translucentClasses` VisualCoreRendering/LitPartDrawing.swift:131 | composition |
| 36 | G23 | 'scanline nebulae' | none | `vc_fbm` VisualCoreRendering/GLSL/vc/noise.glsl:23 | composition |
| 37 | G23 | shells that breathe with the beat | none | `TravellingWave.breath` VisualCoreParameters/TravellingWave+Breath.swift:10, `TravellingWave.gain` VisualCoreParameters/TravellingWave.swift:30 | lift P6 |

## 3. The pieces of this gate

| Piece | What it does | CPU side | GPU side | First users |
|---|---|---|---|---|
| P1 stage table | gives each program class its own vertex and fragment stage and its own named switches | `LitProgramSource.table(stages:)` | the expanded texts | the five Temporal games |
| P2 dispersion | refracts one ray per colour channel; total internal reflection becomes a mirror ray | `DispersionShading.rays` | `vc_dispersedRays` | the seven Crystal games |
| P3 contour | an even line at a given spacing that fades to its mean tone when it gets thinner than a pixel | `ContourShading.value` | `vc_contour` | G05, G23 |
| P4 vertex motion | a move or a twist whose exact inverse exists on the CPU | `VertexMotion` | `vc_motionMove`, `vc_motionTwist` | the five Temporal games |
| P5 glow key | measures the glow by the largest channel, so every hue glows alike | `GlowKey`, `GlowSetting.graph(key:)` | the peak prefilter, `vc_capPeak` | G09, G13, G16, G18 |
| P6 breath | the gain 1 + rhythm · sin(2π · beat ÷ period) | `TravellingWave.breath` | none: a uniform | G05, G23, the Temporal games |

What a game has to know:

- **P1.** The table takes at most 64 classes and refuses a repeated one. Without switches each text is byte for byte
  the one the older table makes.
- **P2.** `incident` points into the surface, so a caller passes the negative of its direction to the viewer. A ratio
  is outside ÷ inside, 0.5 … 2. The three rays need three samples of the sky, one per channel: that is the cost.
- **P3.** `footprint` is the size of one pixel in units of the value. For a sphere of the still it is
  2 · distance · tan(half the field of view) ÷ picture height ÷ max(facing, 0.05). Below a spacing of two pixels the
  line is gone and only the mean tone is left, so it cannot flicker.
- **P4.** At rest the point is returned unchanged, bit for bit. Picking uses `original(_:)` of the twin.
- **P5.** The flash limiter still measures luminance, whatever the key. A look with the peak key caps its parts with
  `vc_capPeak` below the soft start, and adds the key to its own encoding.
- **Highlights.** `LitPartDrawing` keeps the renderer of the other class when only the class of a part changes, so a
  selection builds each variant once. A memory warning releases the kept ones.

## 4. Agreement of twin and shader

The independent model predicted the digest of 264 twin values; the macOS host and the iOS 27.2 simulator give it (the
twins were not run on iOS 26.5):
`d6627d0e4263027aefb35f83f486a5e15b4521193b184b7c109a2eb35b07982b`.

Largest difference between the drawn and the computed colour, in steps of 1/255 (limit 2):

| Grid | iOS 27.2 | iOS 26.5 |
|---|---|---|
| dispersion | 0 | 0 |
| contour | 1 | 1 |
| move, position | 0 | 0 |
| move, normal | 1 | 1 |
| twist, position | 0 | 0 |
| twist, normal | 1 | 1 |
| peak cap | 1 | 1 |

The older drawing and effect tests pass unchanged, and nine stored pictures of a recorded game are equal byte for byte
after the change of `LitPartDrawing`. Simulator results are not device evidence.

## 5. Stills

Drawn at 128 × 128 on the iOS 27.2 simulator, stored in [shading-audit-round4/ios27](shading-audit-round4/ios27/). The
tests of the pictures measure what the last column of the specification's table names; the lead also looked at each.

| File | What it shows | SHA-256 |
|---|---|---|
| `stages.png` | two of three cubes moved by their own vertex stage, one of them coloured through a switch | `a6b6faac4cdc4e8ad823bb01cbddf235d08b067856e1eac53751a91c04b5b61b` |
| `dispersion.png` | a chamfered octahedron with colour fringes at its facets | `b9dc83769dbc3a2e06779b4db71c86ed09040bd15a5776da31548f9c5f5fc1fa` |
| `contours.png` | even lines on a sphere that fade to one tone at the rim | `690af4a41387b3dafb013a1685b9abd828d94adb2ccca5030740010ca5292412` |
| `motion.png` | three slabs: at rest, moved, twisted | `33b4337007dd164d6eaa7f2f34d38d7434bc45967e511266b5aac7c8efb626c9` |
| `glow-luminance.png` | with the luminance key only the yellow tube glows | `6ac25b133ca23300d2c845815c9dd286a1a5afc29136f8a149db8293c07d6bdf` |
| `glow-peak.png` | with the peak key the red, the blue and the yellow tube glow in their own hue | `4fdfde537e873f3cef6e28a2a60f28f4c55e2bc5cb0ab2388b7d7788e16c29ba` |

## 6. Left for later

- **A second render target for emission** would let a part glow without a cap. Its gain and cost can only be measured on
  devices, so it was not built (clarification O1).
- **Particles** that spiral towards a core (need 20) belong to R04-F06.
- **Bends and waves** in the vertex stage have no closed inverse, so no game could pick a bent part. Nobody has asked
  for one yet (clarification O4).
- **Speed on devices** is unknown until the device campaign.
