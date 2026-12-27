# Research: R04-F05

**Date**: 2026-12-27. Sources read at `d9b848e52` … `37037af35`; the last change of both shared packages is
`bf8f61303`. Figures marked (model) were computed by `r04f05_model.py` (private lead scripts); nothing else was run.
`R`, `FX`, `SS`, `EG`, `vc` as in the specification.

## D1. One added table call, no second compiler

**Decision:** `LitProgramSource.table(stages:backdrop:)` beside the existing `table(programs:…)`.
**Why:** the registry already expands, hashes, caches and warms programs; only the per-class vertex stage and defines
are missing. **Rejected:** new parameters on the old function (changes the text of a recorded declaration); a builder
type (state for one call).

## D2. Byte equality with today's merge loop, and its limit

The five games run this loop (PhaseGardenShaders.swift:434–445 and siblings): still classes go through
`table(programs:…)`, then each moving vertex stage is expanded with `expandIncludes` and merged.

- **Moving stages:** both texts of a class come from `ShaderLibrary.expand` with the same source, name, no defines and
  no precision policy. The two public overloads (ShaderLibrary.swift:91 and :104) call one private function, and with
  empty `DefineSet` its arguments are equal. Hence byte equality by construction; a test proves it on three classes.
- **Still stages and backdrops:** today `LitProgramSource.expanded` leaves the **vertex** text unexpanded
  (LitPartDrawing.swift:64–72). The new call expands it, so that text gains `#version 300 es`. The registry expands
  every text again before it hashes it, and an expanded text expands to itself. The cache key is the same, and no
  program is compiled twice.
- **Consequence:** SC-R04F05-001 "3 of 3 pairs equal the merge-loop form" holds when the reference runs
  `expandIncludes` on every vertex text. The test does that, and a second test builds a still class both ways and
  expects one compile and one cache hit. This is amendment A2.

**Rejected:** leaving a vertex text without includes unexpanded, for equality with the still form: then defines would
depend on whether a text has an include.

## D3. Refusals of the table

Count first (O(1)), then duplicates, then expansion, so a wrong table never compiles in part. The backdrop counts and
is checked last. `ShaderSourceError` is `Equatable` and `Sendable` and already carries file and line for an unknown
include. The limit is a constant of its own (64) because `ResourceRegistry` is main-actor bound; a test compares them.

## D4. Dispersion: normalise, turn, branch per channel

- **At the critical angle the function jumps.** At k = 0 the refracted ray is η i + η c n and the mirror ray is
  i + 2 c n. A picture may show this as a sharp edge, as glass does. A parity cell on the edge would compare two
  branches, so the grid keeps |k| ≥ 0.00108 (model).
- **At grazing incidence with a normal that may face away** the turned normal flips; the grid stops at θ = 1.538.
- **Lengths:** worst deviation from 1 over 60,000 rays 1.1e-15 (model).
- **Figures (model):** 35.264390°, 34.733042°, 34.218760°; critical angles 41.8103°, 41.1395°, 40.4927°; at 41° only
  blue is reflected.
- **Zero input on the GPU:** the clarified draft asked for a "mirror fallback"; with a zero vector there is no mirror
  (A5). The contract fixes it: a zero normal passes the ray on, a zero ray leaves along the normal, never a zero
  direction.
- **Rejected:** GLSL `refract` (returns zero at total reflection and has no fixed order); renormalising the result.

## D5. Contour: the edge stops growing (amendment A1)

The clarified specification set f = max(p, s · 10⁻⁴) without an upper bound. For p > s ÷ 2 the mean (2h + f) ÷ s then
keeps rising: with h = 0.1 s the tone is 0.70 at p = 0.5 s and 1.00 from p = 0.8 s on (model). A field of lines would
turn white towards the horizon, and still 3 could not pass "the flat rim varies by at most 2/255". Bounding f at s ÷ 2
keeps every figure of the specification, makes scenario 2 of User Story 4 true for changing footprints too, and gives
one tone of 2h ÷ s + ½.

**Rejected:** an edge centred on the line border (mean 2h ÷ s at any distance): it changes the figures 0.125, 0.25,
0.40 and 0.7 of the specification and makes a line of half width 0 vanish.

**Other bounds added:** spacing 1e-6 … 1e6 and |value| ≤ 1e12 (specification: "> 0", "finite"), so that no quotient
overflows and the GPU clamp is the same range. On the GPU binary32 bounds the use further: at 512 spacings the
fraction is off by about 3e-5, so the line keeps to 2/255 only while its edge is at least 0.02 spacings wide.

**Footprint:** the caller computes it from distance and facing angle; `dFdx` stays out, since the twin could not follow
it.

## D6. The glow key changes no stored graph

- **What a graph stores:** `EffectPassDescription.params` holds only what the caller gives. The validator puts
  defaults into `ValidatedGraph.parameters`, which nothing encodes.
- **Who encodes glow:** the look digests use `GlowSettingEncoding.encodingFields` (threshold, knee, intensity, radius,
  quality; for example AuroraGeodeLook.swift:356, BesselFountainLook.swift:352, ColorAlchemySpiresLook.swift:330).
  Harmonic Helix encodes its own `glow` field (HarmonicHelixLook.swift:244–256). No recorded look encodes a graph. The
  other side of it: a look digest cannot show which key was used, so a game with the peak key adds it (data model).
- **`GlowSetting.graph(reduceFlashing:)`** keeps its text; its seven parameters are pinned by `GlowSettingTests`.
- **Programs:** `EmissivePass.init` builds three as today; the peak prefilter is built in `run` on first need. The
  effect shader lists stay at 3 and 10 entries, which two existing tests count.
- **Tests that show it:** `GlowSettingTests` and `GlowSettingEncodingTests` unchanged; `EmissiveSchemaTests` with one
  added line; `EmissivePassTests`, `EffectSceneGlowTests` and `GlowLitSceneTests` unchanged except the helper of D10;
  the look pins of Round 3 (row `look-pins`); new: `GlowKeyTests` compares the encoded bytes of a graph without the
  parameter with a literal, `EmissivePeakTests` compares frames with no key and key 0 byte for byte and counts compiles.
- **Not affected:** Effects Composer has its own `ParameterSpec`; `VisualCoreBaselines` builds a chain of other passes.

**Rejected:** a field in `GlowSetting` (changes `encodingFields` and every look digest); a second pass type (doubles
schema, memory estimate and limiter rule); a boolean uniform in the old prefilter (changes a recorded text).

## D7. Peak prefilter text by replacement

One line differs. Building the text with `replacingOccurrences` from the old one keeps one source of the shared tap and
knee code. If the old line ever changes, the replacement does nothing; `peakTextDiffersInOneLine` catches that.

## D8. Motion: explicit rest, stored unit axis

- **Rest:** c + (p − c) · 1 + 0 is not p bit for bit, and −0 + 0 is +0. Twin and GLSL therefore return early.
- **Mirrored frames:** `TickBlend` gives equal progress for a step and its undo, so equal arguments give equal bits.
- **Bounds (checklist F2):** "finite" was not enough: rate 1e308 was accepted and gave NaN. Coordinates end at ±1e6,
  the rate at ±1e3, the angle at ±1e6.
- **Axis:** accepted within 1e-9 and stored normalised; otherwise the return error would be about 1e-9 · |p|, over the
  1e-12 of SC-004.
- **Return and normals (model):** worst return error 4.0e-15 (move) and 2.3e-14 (twist) on 125 points in ±4; 3.3e-14
  over 20,000 random cases; normals within 9.9e-10 of central differences. The draft of the specification
  had 3.8e-14 and 7.9e-9 from another random set (A8). The limit of 1e-12 belongs to the named motions: growth 1e-3
  with a shift of 1e3 returns within 9e-11, and a twist of rate 1e3 within 9e-12.
- **Sine and cosine** come from the platform library and may differ in the last bit, so tests use tolerances and a
  digest of rounded values, not raw bits, and the rule holds in debug and release.
- **No inverse for normals:** picking needs points only. A **straight touch ray does not stay straight** under a twist:
  R04-F06 intersects the moved mesh, then calls `original` on the hit.
- **Names:** two nested types, because the shader needs different uniforms for each; one type with a mode would carry
  unused fields.

## D9. Harness: one lift, one not

Five games hold the same private scene that draws one piece through its own vertex stage: AuroraGeodeLookParityTests
:507, PhaseGardenLookParityTests :590, TimeLockLabyrinthLookParityTests :429, MoireObservatoryLookParityTests :578 and
PendulumTimeglassLookParityTests :254. Stills 1 to 4 need exactly this, and so will every Temporal game.

**Decision (ruled):** lift it as `LitPieceScene` beside `ParityScene` (5 public lines), inside
`#if DEBUG || VISUALCORE_AUTOMATION` because only tests draw through it. The recorded games keep their copies.
**Not lifted:** the cell-fragment harness: it rewrites text of its game, and this gate writes its cell fragments
directly. **Reused:** `ParityRun`, `ParityScene`, `ParityGrid`, `ProjectedCoverage`, `StillProbe`, `RegressionFixtures`,
`HueReading`, `EffectHarness`, `EmissivePicture`, `EmissiveRun`.

## D10. Where the glow tests can live

`VisualCoreRenderingTests` does not depend on `VisualCoreEffects` (Packages/VisualCoreRendering/Package.swift), so
stills 5 and 6 cannot be in `Round4ShaderStillsTests` as the clarified draft said (A3). They go to
`Round4GlowStillsTests` in `VisualCoreEffectsTests`. That target lacks the products VisualCoreScenes, VisualCoreMath,
VisualCoreParameters and VisualCoreTestSupport; the lead adds the ones the suite imports (amendment A3). The row
`stills-27-x` names both suites.

`EmissiveRun` (test helper, EmissivePassTests.swift) gains `var key: GlowKey = .luminance`; its `params` hold `key` only
for peak, so every existing emissive test keeps sending the seven parameters.

## D11. How the vertex pieces are measured

1. The functions of `vc/motion.glsl` are pure, so a fragment grid calls them on 4,096 points and normals per grid.
2. The real vertex path is proven by still `motion`: the CPU moves the same mesh with the twin and compares coverage.

Together they show value and wiring. A read-back of positions through transform feedback was rejected: no code uses it.

## D12. Prediction for the parity grids

With every operation rounded to binary32 the largest difference is 1/255 on all six grids of the model (dispersion,
move-position and twist-position 0). That is a stand-in for a GPU, not a measurement; the limit stays 2/255.

## D13. API size

`check_public_api.py`'s own scan, applied to the declarations of the contract, counts 44 new lines (counted again at
checklist):
VisualCoreShaderSource 28, VisualCoreRendering 11, VisualCoreEffectsGraph 4, VisualCoreParameters 1. Several fields
repeat an existing line of their module (for example `public let vertex: String`) and so add none.

## D14. The breath wrapper

No neighbour gate brings it (searched in the specs and plans of R03-G17-06, R03-G18-06, R03-G19-06, R03-G24-04 and
R03-G16-09). It is built here unless `git grep "func breath" -- Packages/VisualCore/Sources` finds one at T-001.
The five games' own functions are `AuroraGeodeShading.breath(_:)` (:416, with its own input type),
`MoireShading.breath` (:293), `TimeglassShading.breath` (:88), `BloomShading.breath` (:147) and
`LabyrinthShading.breath` (:72).

## D15. No ADR

No module, dependency between product targets, renderer or stored format is added; the decisions fit in this file.

## D16. Renderer reuse: a spare per class (ruling R-reuse, added at tasks)

`ShaderMeshRenderer` holds its sources as constants and shares its program with all renderers of the class, and its
`release()` deletes that program for all of them. So a replaced renderer can only be kept or released with all others.
Today it is kept uselessly in `retired`, and 17 of them end in a full release. Keeping it by key and class makes the
same object useful.

| Design | Why (not) |
|---|---|
| spare per key and class | **chosen:** private, bounded, no build count of an existing test moves |
| a renderer that changes its program | `changedMeshOrClassRebuildsOnlyThatPart` wants a build for a first class change; a program that no renderer holds would survive `release()` |
| one spare per key | a part that cycles three classes would still end in a release |
| higher `retiredLimit` | delays the hitch and keeps useless buffers; an existing test pins 16 |
| variant copies in the game (Photon Orchard) | works, but every other game would copy the rule |

**Existing assertions, read on 2026-12-27.** No recorded test counts part builds after a part returned to an earlier
class. The input tests of the six games count program builds per variant used, which stay. The forced fallbacks refuse
the next build after a memory warning, which has released all spares, so they still fail as intended (row 48).
Wavefront Weaver's highlight test, in HEAD since `1c899e0c8`, arms the seam before the first highlight, which is a real
build.

**Corrected at analyze, 2026-12-27.** A highlight is not the only change of class: Bessel Fountain, Color Alchemy
Spires, Color Vaults, Gradient Locksmith, Phase Prism and Polar Waveglass also have a variant for the marks. A key there
can hold up to four renderers, and one switch of the marks changes many parts. The design stays; the bound is larger
than first written, and row 47 runs the guide tests that switch the marks.
