# Contract: R03-G21-05 — Phase Garden look, records and refusals (`PhaseGardenLook.swift`, `BloomShading.swift`)

Everything here is **proposed**; nothing has been compiled. Values and formulas are those of [spec.md](../spec.md)
§Input schema and §Surface classes. Motion, codes and draw order: [motion.md](motion.md). GLSL and effects:
[shaders.md](shaders.md). Reason code of every refusal: `r3-g21.look`. Every public declaration gets a `///` comment
with range, cost and determinism; the count of declarations is read after row `documented-decls`, starting from 286
(R03-G21-04, S).

## Look values

| Field (encoding order after `tier` and the light) | Range | Tiers 0 … 3 |
|---|---|---|
| bedAlbedo, steelAlbedo | 0 … 1 | 0.25, 0.40 |
| bedCore, calmCore, gustCore, dimLevel, steelCore | 0 … 1 | 0.33, 0.10, 0.10, 0.5, 0.03 |
| arcCore, nudgeCore, stemCore, spentCore | 0 … 1 | 0.25, 0.12, 0.22, 0.10 |
| petalCore, corollaCore, syncCore, trailCore | 0 … 1 | 0.10, 0.20, 0.10, 0.30 |
| mandalaShare, scallop, lineSharp | 0 … 0.5, 0 … 1, 1 … 16 | 0.10, 0.5, 4 |
| slotGain, releaseGain, syncGain | 1 … 2, 1 … 3, 1 … 3 | 1.6, 1.8, 1.8 |
| arcTint, petalTint, ashShare, pastTint, futureTint | 0 … 1 | 0.35, 0.65, 0.8, 0.35, 0.35 |
| petalFloor, budShade, petalAlpha | 0.1 … 0.9, 0 … 0.8 (below petalFloor), 0.3 … 1 | 0.55, 0.30, 0.70 |
| trailShare | 0 … 1 | 0.8 |
| ghostLife, ghostCurve, ghostFloor | 1 … 24, 0.5 … 4, 0.1 … 0.8 | 8, 1.5, 0.35 |
| presentLevel, bloomLevel, holdLevel | 0 … 1.5 | 0.62, 0.74, 0.66 |
| filmMin, filmMax, filmIndex | 100 … 1,000 nm (min below max), 1.2 … 2.0 | 240, 480, 1.45 |
| filmShare | 0 … 1 | 0.40, 0.40, 0.25, 0 |
| pulseLength | 0.05 … 1 | 0.5 |
| pulseAmplitude | 0 … 0.3 | 0.20, 0.20, 0.12, 0 |
| rhythmAmplitude | 0 … 0.1 | 0.05 |
| beatPeriod (integer) | 60 … 720 frames | 240 |
| transitionFrames (integer) | 0 or 16 … 60 frames | 18 |
| bloomHold | 0.4 … 0.8 | 0.6 |
| palettes | 5 × 5 sRGB stops | spec table |
| backdrops | channels at most 0.05 | spec §Input schema |
| glow | shared `GlowSetting` or nil; soft start above 0.25 | (0.55, 0.5, 1.0, 8, half), (…, 0.9, 6, half), (…, 0.8, 4, quarter), nil |

## Canonical encoding

1. `pg-look 1`
2. `constants` and the 14 constants in the spec's order: frosted, steel, slate, red, pebble, sap, ash, lamp albedo,
   cap, bed cap, rim power, rim intensity, film edge power, glow threshold.
3. One line per tier: tier, `LitLight.encodingFields`, the 46 fields of the table above in its order, then all five
   palettes (each stop a vector), then all five backdrops (`RadialGradient.encodingFields`), then
   `GlowSetting.encodingFields` (`none` at tier 3). Palettes and backdrops go dawn, meadow, lilac, amber, nightbloom.

Every line ends in one LF. Numbers use `LookEncoding`; `beatPeriod` and `transitionFrames` are written as integers, as
in R03-G19-05. The six lines hold 2, 29, 179, 179, 179 and 175 fields. The model's digest is
`7e22c576174bcc5f175564c235b534bab37180ea8ca3b089cbfea27af7e38a35`. The spec leaves "stops and backdrops" open between
"all stops, then all backdrops" and "one palette at a time"; this contract fixes the first (the form of R03-G19-05).

## Swift surface

```swift
/// Why a look, variety or part coding was refused; reason code "r3-g21.look".
public enum BloomLookError: Error, Sendable, Equatable {
    case tier(Int)                               // outside 0 … 3
    case range(field: String, value: Double)     // the first refused field
    case codes(part: String)                     // "<kind> <index>"
    public var reasonCode: String { get }
}
/// The curriculum palettes in encoding order; an unknown name is nightbloom.
public enum BloomPalette: String, Sendable, CaseIterable {
    case dawn, meadow, lilac, amber, nightbloom
    public init(name: String)
}
/// The three checked variety values; `init(entry:)` gives neutral for no entry or a refused value.
public struct BloomVariety: Sendable, Equatable {
    public let petalGlow: Double                 // 0.8 … 1.2
    public let ghostTrail: Double                // 0.85 … 1.15
    public let swayPace: Double                  // 0.9 … 1.1
    public init(petalGlow: Double, ghostTrail: Double, swayPace: Double) throws(BloomLookError)
    public static let neutral: BloomVariety
    public init(entry: PhaseGardenCurriculumEntry?)
}
/// One tier's look: the fields of the table above, checked at `init` in the refusal order below.
public struct BloomLook: Sendable, Equatable {
    // tier, light, the 46 fields, palettes, backdrops, glow (public let, table order), and the checked init
    public func colours(_ palette: BloomPalette) -> [SIMD3<Double>]      // five linear stops
    public func backdrop(_ palette: BloomPalette) -> RadialGradient
    public func stepLength(variety: BloomVariety) -> Int                 // 0, or 16 … 20 for the standard table
    public func beatPeriod(variety: BloomVariety) -> Int                 // 218 … 267 for the standard table
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription?
}
/// The four tiers, their encoding, digest and governor.
public struct BloomLookTable: Sendable, Equatable {
    public let looks: [BloomLook]
    public static let standard: BloomLookTable
    public func look(tier: Int) throws(BloomLookError) -> BloomLook
    public func lines() -> [String]
    public func encoded() -> String
    public var digest: String { get }
    public func governor(level: Int, budget: Double = 1.0 / 60) throws -> FrameTimeGovernor   // seconds
}
```

The entry type's real name is the one of `PhaseGardenCurriculum.swift`; the writer takes it from there. `BloomShading`
owns the constants (public, because the GLSL writer lives in another module). It is the CPU twin:

```swift
public enum BloomShading {
    // the 14 constants above, plus the scene compiler's values by reference (tickRadius origin 2.40, pitch 0.40, …)
    public static func rosette(x: Double, z: Double, flowers: Int, tau: Double, look: BloomLook) -> Double
    public static func linear(class surface: BloomSurface, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: BloomLook, inputs: BloomShadeInputs) -> SIMD3<Double>
    public static func color(class surface: BloomSurface, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: BloomLook, inputs: BloomShadeInputs) -> SIMD3<Double>
    public static func composite(petal: SIMD3<Double>, opacity: Double, over: SIMD3<Double>) -> SIMD3<Double>
    public static func backdrop(q: Double, look: BloomLook, palette: BloomPalette) -> SIMD3<Double>
    public static func moved(kind: BloomDrawKind, code: Int, position: SIMD3<Double>, normal: SIMD3<Double>,
                             states: BloomStateUniforms, flower: Int) -> (SIMD3<Double>, SIMD3<Double>)
}
```

`BloomSurface` has one case per class of the spec's table (bed, gust, calm, glyph, frosted, steel, arc, nudge, stem,
pip, corolla, petal, bead, sync, hold, contact, backdrop). `BloomShadeInputs` carries the scalars a class reads:
flower colour, light, night, line, use, wind, weight, past, presence, pulse, share, thickness, grey, β, level, u, ρ,
y, h. Values are not checked there.

Rules of the twin:

- No local lamp sum, tint, levelling, ghost weight, presence, past weight or band rule: `LitShading.lamp`,
  `GlassShading.tint`, `LitShading.levelled` and `GhostTrail` are called. Rows `pg-no-lamp-copy` and
  `pg-no-ghost-copy` check it.
- A petal's share multiplies after the cap 0.25. A cap may be reached, never passed.
- The bed is the one class with its own cap (0.07). It is above every backdrop centre: 0.0380 at its darkest top face
  against 0.0235.

## Refusals

Order: tier; the first non-finite number of the whole list; the first number outside its range in the table's order;
then filmMin below filmMax ("filmMin"), budShade below petalFloor ("budShade"), pulse plus rhythm at most 0.4
("pulseAmplitude"), palettes, backdrops ("backdrop.<name>.<channel>"), glow. `FieldRangeCheck.firstRefusal` gives the
first two steps. The host test uses at least these 14: tier 4; filmIndex NaN beside bedAlbedo 2; bedAlbedo 1.1;
lineSharp 0.5; petalFloor 0.05; filmMin 480; budShade 0.55; ghostFloor 0.85; beatPeriod 59; transitionFrames 15;
bloomHold 0.39; a backdrop channel 0.051; a glow with soft start 0.20; presentLevel 1.6.

**Refusals that cannot fire** (listed, each with its owning test):

| Refusal | Why | Test |
|---|---|---|
| pulse plus rhythm above 0.4 | the field maxima are 0.3 and 0.1, so the ranges stop it first (ruling R7) | `refusalsNameTheirField` (says so) |
| `VertexCode` "scale", "code", "count" and "total" on a legal scene | largest code 29 of 64; every run list adds up in 200 scenes on 4 rows | `codesDecodeToTheirPiece` |
| `Palette`, `RadialGradient`, `LitLight` and `GlowSetting` errors of the standard table | fixed legal values | `lookTableIsComplete` |
| variety of a stored entry; a step of 1 … 15 frames | stored paces give N 16 … 20 | `varietySweep` |
| ghost weight of a bad age | age is \|t − τ\| of a legal present | `ghostWeightsStayInRange` |

## Record inputs

The look reads only: `BloomFlowerRecord` (phase, lone, stamina, bloom), `BloomTrailRecord` (phases, blooms), the
verdict record, the snapshot's `gusts`, `tick`, `tier`, `detailTier` and bounds, and from `PhaseGardenLevel` the
periods, links, locked slots, loop, horizon, hold and stamina. It never parses the readout or the judgement text. A
verdict record of `synced` is the only door to a bloom light or a hold light.
