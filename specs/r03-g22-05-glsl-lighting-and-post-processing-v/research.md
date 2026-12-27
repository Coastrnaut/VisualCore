# Research: R03-G22-05 — the look of Moire Observatory

Sources: the clarified spec, the scene of R03-G22-04 and its records, the sibling plans R03-G20-05, R03-G21-05 and
R03-G23-05, the shared sources, and the gate's model `g2205`. (M) marks a figure of that model: Python over the
committed curriculum, no GL and no Swift. Nothing here is a measurement of a frame.

## D0 — The model, and where it differs from the spec

`run_all.py` first reproduces committed facts and stops there on a mismatch: 57 checks over the pins of R03-G22-01 …
04, 230 probe lines equal to the committed Swift probe line by line, and 62 layout constants read from
`MoireObservatorySceneCompiler.swift` and compared with the twin. Then it re-derives the spec: 26 figures compared, 1
differs; 60 of 60 checks; two runs print the same bytes; prediction digest
`1c8d09237144350551c5c90a7f3080f33d8a21ae9ba1230c19c6ac7db34dc1d4`.

| Part | Origin |
|---|---|
| rules, meshes, records (`geom/`) | **copied** from the plan model of R03-G22-04, which already equals the Swift scene |
| encoder, look table, refusals | **new**; checked against Color Vaults' committed look digest |
| camera, pixel size, line rule, fringe, vertex rules, shading, change, raster, glow, flash counter | **new**, written from the spec's words and the shared sources |
| the drafting model of the specify step | **not used**; its flat drawing puts every ball at the height of the last layer, which touches only the spec's flat figures |

So agreement on visibility is agreement of two rasters, but both stand on one geometry twin and one spec.

Findings the spec could not see, each a ruling of the plan:

1. A rod of 0.45 stands within 3 pixels of a star cap 83 times. A star on a target then has only 1.544 against it (68
   caps, for example mo-001) and a stray 0.940 (15 caps, mo-042, mo-044, mo-047): the stray is darker than the rod. The
   visibility rule leaves rods out, so it did not show (D2, R1).
2. A free and a used pip both reach their cap 0.20 on the face to the viewer. "Used pips brighter" would not be
   visible (R2).
3. The raised sector is 2.50 times as light as a low one on its front face, but 2.33 … 2.52 in the mean of all its
   pixels, because its side faces are darker (R3).
4. "Dials show the new setting from the first frame" and "a frame and its mirror are byte-equal pictures" exclude each
   other: forward the dial shows the new value, backward the old one (R4).
5. The mirror also asks for starOut + starIn = 1, which the ranges alone do not give (R5).
6. capLimit up to 0.45 would let two caps touch closer than the 0.20 of user story 1 (R6).
7. changeFrames 18 at pace 1.1 gives 16 frames, below the field's own minimum (R7).
8. 761 bars are widened at 256 pixels, not 759 (R11).

The checklist step found four more with the model's own modules (marked "extra run"; `run_all.py` does not print them):

1. 228 whole points one step outside the sky, in 120 of the 200 start and target scenes, are lit by every layer. The
   board reaches them. The model leaves the fringe out there; spec and shader did not say so.
2. 256 of the 391 edits leave the verdict as it is. The model draws it once with share 1; the documents let it shrink
   and grow again.
3. In all 204 turns the two gratings have different line distances (period ÷ |n|). They are parallel, not alike.
4. Caps are enlarged at 83 of the 100 targets, not 87; 37 reach the bound. The least pixels, contrasts and counts of the
   visibility rule are equal on the four detail rows, and the outline of a flattened ball reaches 0.8436 (rows 0, 1) and
   0.9239 (rows 2, 3) of its radius.

## D1 — Pixel size without screen derivatives

**Decision**: g is taken in the vertex stage from the derivative of the projection, and passed to the fragment.
**Rationale**: the twin can do the same (FR-003), the result does not depend on the quad size of a GPU, and over 909
bars the mean of the two end values differs from g at the middle by less than 0.005 % (M). **Rejected**: `fwidth` (no
CPU twin, wrong at edges); one g per layer (wrong by the perspective between the near and the far end of a sky).

## D2 — A rod beside a star

**Decision**: rodLevel 0.30 in both modes, and two bounds in the refusals: a star at its lowest at least 2.2 times a
rod, a stray at least 1.3 times. Measured at 256 pixels over all 333 settings: 2.206 and 1.343, with increased contrast
2.206 and 1.571 (M).

**Consequence**: a rod gives only 0.2 % of its light to the bloom (6.2 % at 0.45). "Rods glow" becomes "rods carry the
star light at a set level". They stay the lightest thing after the stars (0.30 against at most 0.25), and the solved
state is told by four rods, that is by shape. **Rejected**: a visibility rule that keeps ignoring rods (the player does
not ignore them); rods farther out (mesh and records of a recorded gate); 0.38 (star 1.80, stray 1.09).

## D3 — A forbidden star beside a console shape

By level alone a forbidden star (0.25) beside a console shape (0.20) has 1.200, below the rule's 1.4. Does a level bring
one there? For every forbidden point of the 100 levels the model measured how near a console or tally shape comes to
the largest cap: within 6 pixels in 11 levels.

| Level | Nearest, px | Settings that light the point | Least contrast there |
|---|---|---|---|
| mo-025, mo-031, mo-032, mo-078 | 5.8, 3.4, 4.9, 5.1 | 1,024 each | 1.429 beside the forbidden mark |
| mo-062, mo-075, mo-084 | 4.8, 5.9, 3.1 | 512 each | 1.429 beside the forbidden mark |
| mo-051 | 5.8 | 64 | 1.429 beside the forbidden mark |
| mo-041, mo-050, mo-094 | 2.5, 3.4, 4.2 | 0: locked layers forbid it | — |

All 5,696 settings were drawn; none is below 1.4 (M). **Decision**: keep consoleCap 0.20 and sectorLow 0.08; the refusal
compares `faultCap` with the shapes of the sky only, and 1.200 is named as the floor for other views (R8). **Rejected**:
consoleCap 0.16 with sectorLow 0.06, which would give 1.43 in every view but dims every dial for a case no level has.

## D4 — Lines, fringes, tooth: the spec's figures hold

- Ripple of a line: 0, 7.23, 8.95 and 3.26 % at 90°, 63.4°, 45° and 26.6° for 0.55 to 1.0 px, less at 1.33 px; a hard
  edge covers 0 or 1 sample.
- Bars at 256, 390 × 844 and 1,170 × 2,532 px: 0.37 … 1.94, 0.66 … 3.10 and 1.99 … 9.29 px; 761, 423 and 0 widened. The
  largest half strip is 0.272 against half the least distance of two bars, 0.447.
- Fringe: weight 1 at 510 of 510 stars and at no other sky point; 0.4648 at most elsewhere; 0.2500 at most at
  crossings, in 21 scenes.
- Tooth: 1,136 possible places of a raised sector; at least 3.65 points and 1.616 times as long as its neighbours. As
  drawn over 600 dials it has 10 … 66 front pixels at 256 px and 33 … 200 at 390 × 844. It clears the glyph by at least
  0.038 units; the view's angle still lets it hide up to 37 % of the glyph's pixels at 256 px and 26 % on the phone.

## D5 — The change as drawn

| mo-001's edit at N = 22, frame | 0 | 5 | 8 | 9 | 10 | 12 | 13 | 14 | 17 | 22 |
|---|---|---|---|---|---|---|---|---|---|---|
| pixels of changing caps | 100 | 56 | 12 | 5 | 0 | 0 | 10 | 27 | 102 | 178 |
| their light | 0.420 | 0.292 | 0.113 | 0.043 | — | — | 0.078 | 0.205 | 0.528 | 0.760 |

(The edit goes against the stored order, so the model's q runs from 1 to 0.) For three frames no changing star stands in
the sky. In a slide two half gratings coincide and keep at least 0.669 of 0.85; in a turn they lie apart, each with
0.425 at the middle.

**Decision**: the uniforms are computed from the lower to the upper setting, never from old to new; 59,823 of 59,823
frames equal their mirror in every bit. **Rejected**: 1 − p computed on the way back (2 of 23 frames differ in the last
bit).

## D6 — Glow band and flashes

At 1,024 px the gain in the 4-pixel band is 0.0498, 0.0473, 0.0463, 0.0457 and 0.0364 for the five stills at tier 0, and
0 at tier 3. Reduce Flashing keeps 0.500. At 256 px it is 0.0200 down to 0.0038, so SC-006 is right to ask for 1,024 px.
**Caution**: the rough rasters of two sibling gates were 1.2 to 3 times too bright against iOS 27.2. Divided by 1.8 all
five still pass; divided by 3 none does (R10).

Of 391 edits 68 change some 8 × 8 region by at least 0.1; the largest does so by 0.2201 between its two rests. Eight
worst edits and mo-001 to and fro at N = 22 give at most 2 flashes in 60 frames; cuts 10 frames apart give 3, 8 frames
apart 4. So the limit of 3 holds, and the assumption "at least 10 frames between two cuts" is needed and enough. The
beat alone changes a region by at most 0.0108.

## D7 — Which part draws what in a change

**Decision**: stars, verdict and the changed grating exist twice (lower, upper); what both settings share is drawn once
from the upper one; the tag belongs to the upper grating. A verdict that both settings share is drawn once too.
**Rationale**: 19 draws, and a frame changes uniforms only. **Rejected**: a part per star (72 draws at the rules bound);
a mixed mesh per frame (new buffers).

## D8 — Shared pieces, read at `e430f3136`

`VC` = `Packages/VisualCore/Sources`, `VR` = `Packages/VisualCoreRendering/Sources`. Nothing is copied or forked.

| Piece | File and line | Used by |
|---|---|---|
| `LitLight`; `LitShading.base`, `specular`, `capLuminance`, `fitted` | VC/VisualCoreShaderSource/LitShading.swift:32, 97, 113, 156, 170 | twin |
| `LitShading.lamp`, `levelled` | VC/VisualCoreShaderSource/LitShading+Lamp.swift:24, LitShading+Levelled.swift:22 | twin |
| `GlassShading.tint` | VC/VisualCoreShaderSource/GlassShading.swift:55 | raised sector, stray |
| `UniformArrayPadding` | VC/VisualCoreShaderSource/UniformArrayPadding.swift:8 | layer arrays |
| `vc_litBase`, `vc_capLuminance` | VR/VisualCoreRendering/GLSL/vc/lighting.glsl:18, 39 | programs 0 … 8 |
| `vc_fitLuminance`, `vc_litLamp`, `vc_litLevelled` | VR/VisualCoreRendering/GLSL/vc/fit.glsl:8, lamp.glsl:7, level.glsl:9 | programs 0 … 8 |
| `vc_glassTint`, `vc_radialGradient`, `vc_travellingGain` | VR/VisualCoreRendering/GLSL/vc/glass.glsl:14, radial.glsl:11, wave.glsl:10 | dial, backdrop, grating |
| `vc_vertexCode`, `vc_srgbEncode` | VR/VisualCoreRendering/GLSL/vc/code.glsl:10, color.glsl:4 | coded programs, all |
| `Palette`, `RadialGradient`, `TravellingWave.gain` | VC/VisualCoreParameters/Palette.swift:6, RadialGradient.swift:39, TravellingWave.swift:30 | look, breath, shine |
| `TickBlend`, `progress` | VC/VisualCoreParameters/TickBlend.swift:8, 31 | change |
| `LookEncoding`, `LookConstant`, `FieldRangeCheck` | VC/VisualCoreMath/LookEncoding.swift:14, LookConstant.swift:10, FieldRangeCheck.swift:9 | digest, refusals |
| `GlowSetting`, its `encodingFields` | VC/VisualCoreEffectsGraph/GlowSetting.swift:28, GlowSettingEncoding.swift:11 | look |
| `VertexCode.coded`, `uncoded` | VC/VisualCoreScenes/VertexCode.swift:71, 47 | coded copies |
| `SphereFraming.authoredCamera`, `farToNear` | VC/VisualCoreScenes/SphereFraming.swift:138, SphereFraming+DrawOrder.swift:21 | camera, grating order |
| `ProjectedCoverage.glowBand` | VC/VisualCoreScenes/CoverageLayers.swift:104 | still tests |
| `FrameTimeGovernor` | VC/VisualCoreDiagnostics/FrameTimeGovernor.swift:30 | tiers |
| `FlashCounter` | VC/VisualCoreTestSupport/FlashCounter.swift:8 | safety tests |
| `LitPartDrawing`, `translucentClasses`, `LitProgramSource` | VR/VisualCoreRendering/LitPartDrawing.swift:104, 117, 41 | lit drawing |
| `LitProgramSource.table` | VR/VisualCoreRendering/LitProgramTable.swift:35 | programs |
| `LitProgramUniforms`, `RadialBackdropFrame`, `CodedPartCache` | VR/VisualCoreRendering/LitProgramUniforms.swift:22, RadialBackdropFrame.swift:12, CodedPartCache.swift:20 | lit drawing |
| `LitDrawingLifecycle`, `LitPartRenderScene` | VR/VisualCoreRendering/LitDrawingLifecycle.swift:28, LitPartRenderScene.swift:81 | lit drawing |
| `StillProbe`, `ParityRun` | VR/VisualCoreRendering/StillProbe.swift:23; VC/VisualCoreTestSupport/ParityHighlight.swift:33 | tests |
| `EffectScene.glowWrapped`, `GlowLitScene` | VR/VisualCoreEffects/EffectSceneGlow.swift:20, GlowLitScene.swift:16 | glow |

**Copy check of the line rule.** A search for derivative functions and pixel-size names over all experience packages and
both shared packages finds two files, and neither is a look: a tokenizer's list of GLSL names and the grid of
Visual Programming Lab. So the pixel-width line has one caller and stays local (row `line-rule-callers` repeats this).

**Pattern.** Photon Orchard and Wavefront Weaver use `translucentClasses` for one class each; Pendulum Timeglass is the
model of the lit drawing's form (nil key for the backdrop, three reasons, a test seam).

## D9 — Window share

Four gates ask for a part of a step's share in three wordings. One function serves all of them with equal bits:
[contracts/window-share.md](contracts/window-share.md). **Installer** (R9, accepted): R03-G20-05, inside the window it
opens for `GhostTrail`.

## D10 — Copy check, read on 2026-12-27

Read against HEAD (`785d558d0`) and the uncommitted drafts of R03-G20-05 and R03-G23-05.

- **Line rule**: no look, committed or drafted, sizes a line in pixels (row `line-rule-callers`: two files, neither a
  look; no draft names such a function). It has one caller and stays local.
- **Window share**: four callers; R03-G20-05 installs `TickBlend.windowShare`, this gate only calls it.
- **Codes**: `coded` and `runs` of every look map their own part kinds and call the shared `VertexCode.coded`; only the
  mapping is local, as here.
- **Breath**: Pendulum Timeglass and the Time-Lock draft each have a one-line `breath` that calls
  `TravellingWave.gain` with wave 0; this look adds a third. The arithmetic is shared already. A named
  `TravellingWave.breath(rhythm:beat:period:)` is a lift candidate for the next gate that changes VisualCore; it is not
  lifted here, because this gate changes no shared file.
- **Vertex rules, fringe, cap radius**: no sibling has the same rule.
- Blocks B1 … B8 stand in the contracts and declare every type, member and seam that a second agent uses. No look value
  changed.

## D11 — The pictures of iOS 27.2 (2026-12-27, simulator, 256 × 256 px; no device evidence)

- **mo-001 target**: four warm stars at once; two lattices in two colours; soft pools only at the crossings.
- **mo-021 target**: the bars run unbroken from edge to edge; every offset dial shows its hand.
- **mo-041 target**: three layers in three colours; slope and height tell them apart too; the glyphs on the dials need a
  larger picture.
- **mo-061 target**: the stars stand before the dense lattice; the rods read as a frame and stay darker than the stars.
- **mo-081 target**: all three stars are there, small but the brightest marks (11 px, contrast 3.68); the console is
  quieter.
- **Drawn checks**: mo-061 with a forbidden star shows it as a red blob: the cube cannot be told from a ball
  at 256 px, and the red four-cornered hoop beside it carries the shape (R03-G22-10 judges it at full screen); mo-019
  shows the red mark over the frame and no
  bright frame; the two edits in change show dim bars between two rests, no jump of light.
- **Judged by measurement only**: mo-082's target, mo-004's start and mo-081 with increased contrast and on tier 3 were
  not written out as pictures; `starsAreFoundOnScreen` and `tiersKeepEveryClue` measure them.
- **mo-066, one step off**: empty rings mark the missed targets and white balls the wrong crossings; the pools lie at
  the crossings beside the rings. The way can be read, but the pools are faint and the rings carry it. No value was
  changed; R03-G22-10 judges it at full screen, and `fringeVeil` falls first if it is not enough.
