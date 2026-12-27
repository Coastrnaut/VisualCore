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
    /// 0 when transitionFrames is 0, else max(16, round(transitionFrames ÷ swayPace)): 16 … 20 for the standard table.
    public func stepLength(variety: BloomVariety) -> Int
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

`PhaseGardenCurriculumEntry` is the committed entry type (PhaseGardenCurriculum.swift); its `variety` is a
`[String: Double]`. `BloomShading` owns the constants. They are public, because the GLSL writer lives in another module
and the scene compiler's own values are internal to `PhaseGardenScene`. It is the CPU twin:

```swift
/// The shaded classes, in the order of the spec's table. The backdrop is no case: it has its own function.
public enum BloomSurface: Int, Sendable, CaseIterable {
    case bed = 0, gust, calm, glyph, frosted, steel, arc, nudge, stem, pip, corolla, petal, bead, sync, hold, contact
}
/// The scalars of one shaded point. Unchecked; a class reads only its own.
public struct BloomShadeInputs: Sendable, Equatable {
    public var colour: SIMD3<Double> = .zero     // c_k, linear: gust, glyph, arc, corolla, petal, bead
    public var light: SIMD3<Double> = .zero      // the pollen light, linear: bed, nudge, bead, sync, hold
    public var night: SIMD3<Double> = .zero      // the backdrop's inner colour: bead
    public var line: Double = 0                  // the rosette: bed
    public var use: Double = 1                   // 1 + (slotGain − 1) · u_s: gust, calm
    public var wind: Double = 1                  // the travelling gain of the slot: gust
    public var released: Double = 0              // ρ: nudge
    public var spent: Double = 0                 // u_i: pip
    public var weight: Double = 1                // the ghost weight: bead
    public var past: Double = 0                  // clamp(τ − t, 0, 1): bead
    public var presence: Double = 0              // max(0, 1 − |t − τ|): bead
    public var pulse: Double = 1                 // the trail pulse: bead
    public var breath: Double = 1                // bead; petal and corolla have it inside `level`
    public var share: Double = 1                 // share_j: petal
    public var thickness: Double = 0             // the film in nm: petal
    public var grey: Double = 0                  // A: corolla, petal
    public var bloom: Double = 0                 // β: corolla, petal
    public var level: Double = 0                 // bloomLevel · petalGlow · breath: corolla, petal
    public var synced: Double = 0                // y: sync
    public var held: Double = 0                  // h: hold
    public init()
}
public enum BloomShading {
    // The 14 encoded constants, in encoding order.
    public static let frosted, steel, slate, red, pebble, sap, ash: SIMD3<Double>
    public static let lampAlbedo, cap, bedCap, rimPower, rimIntensity, filmEdgePower, glowThreshold: Double
    public static var constants: [LookConstant] { get }
    // Values of the scene compiler by reference, not encoded: never a second literal.
    public static let tickOrigin: Double         // PhaseGardenSceneCompiler.trailStart, 2.40
    public static let tickPitch: Double          // .tickPitch, 0.40
    public static let headRadius: Double         // .headRadius, 1.60
    public static let headY: Double              // .headY, 0.86
    public static let petalRaised, petalFlat: Double            // 0.12, 0.04
    public static let pipBase: Double            // .bedTop, 0.10
    public static let pipRaised, pipFlat: Double                // 0.10, 0.04
    public static let petalCentre: Double        // (.petalInner + .petalOuter) ÷ 2, 0.26
    public static let pointerReach: Double       // .pointerReach, 1.00

    // The values a frame derives; the drawing and the tests call them, nobody writes a formula again.
    public static func breath(look: BloomLook, beat: Int, period: Int) -> Double
    public static func wind(slot: Int, loop: Int, look: BloomLook, beat: Int, period: Int) -> Double
    public static func pulse(tick: Int, horizon: Int, past: Double, look: BloomLook, beat: Int, period: Int) -> Double
    public static func ghostWeight(age: Double, look: BloomLook, variety: BloomVariety) -> Double
    public static func filmThickness(petal: Int, of period: Int, look: BloomLook) -> Double
    public static func level(look: BloomLook, variety: BloomVariety, breath: Double) -> Double
    public static func rosette(x: Double, z: Double, flowers: Int, tau: Double, look: BloomLook) -> Double

    /// The class of a vertex or fragment with `code` of drawn kind `kind`; `coded` false gives the dark case.
    public static func surface(kind: BloomDrawKind, code: Int, states: BloomStateUniforms, coded: Bool = true)
        -> BloomSurface
    /// The inputs of that point. A trail reads its tick from `position` by the band rule; `beat` is any frame index.
    public static func inputs(kind: BloomDrawKind, index: Int, code: Int, position: SIMD3<Double>,
                              states: BloomStateUniforms, look: BloomLook, palette: BloomPalette,
                              variety: BloomVariety, beat: Int, coded: Bool = true) -> BloomShadeInputs
    public static func linear(class surface: BloomSurface, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: BloomLook, inputs: BloomShadeInputs) -> SIMD3<Double>
    public static func color(class surface: BloomSurface, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: BloomLook, inputs: BloomShadeInputs) -> SIMD3<Double>
    /// petalAlpha + (1 − petalAlpha) · β.
    public static func opacity(look: BloomLook, bloom: Double) -> Double
    /// `petal` · `opacity` + `over` · (1 − `opacity`), all three encoded.
    public static func composite(petal: SIMD3<Double>, opacity: Double, over: SIMD3<Double>) -> SIMD3<Double>
    public static func backdrop(q: Double, look: BloomLook, palette: BloomPalette) -> SIMD3<Double>
    /// The drawn place of a compiled vertex; `index` is the flower for plant, corolla and petals and 0 otherwise.
    /// `coded` false moves nothing.
    public static func moved(kind: BloomDrawKind, index: Int, code: Int, position: SIMD3<Double>,
                             normal: SIMD3<Double>, states: BloomStateUniforms, coded: Bool = true)
        -> (position: SIMD3<Double>, normal: SIMD3<Double>)
}
```

`BloomDrawKind`, `BloomPresent`, `BloomPartCodes` and `BloomStateUniforms` stand in [motion.md](motion.md). Where the
block above lists several constants of one type in one line, the source gives each its own declaration and `///` text.
`surface` maps: ground bed; loop code 0 … 7 gust or calm, 8 … 15 glyph, 16 frosted, 17 steel, uncoded calm with use 1;
pollen even arc, odd nudge; plant 0 stem, 1 glyph, 24 … 29 pip, uncoded stem; corolla; petals petal; trail bead; cursor
frosted; verdict kind 2 contact, code 0 or uncoded sync, code 1 hold.

Rules of the twin:

- No local lamp sum, tint, levelling, ghost weight, presence, past weight or band rule: `LitShading.lamp`,
  `GlassShading.tint`, `LitShading.levelled` and `GhostTrail` are called. Rows `pg-no-lamp-copy` and
  `pg-no-ghost-copy` check it.
- A petal's share multiplies after the cap 0.25. A cap may be reached, never passed.
- The bed is the one class with its own cap (0.07). It is above every backdrop centre: 0.0380 at its darkest top face
  against 0.0235.

## Refusals

Order: tier; the first non-finite number of the whole list; the first number outside its range in the table's order,
without `transitionFrames`; then `transitionFrames` (0 or 16 … 60: its range has a gap, which `FieldRangeCheck` cannot
express, so it is checked after every plain range, as in Pendulum Timeglass); then filmMin below filmMax ("filmMin"),
budShade below petalFloor ("budShade"), pulse plus rhythm at most 0.4 ("pulseAmplitude"), palettes, backdrops
("backdrop.<name>.<channel>"), glow. `FieldRangeCheck.firstRefusal` gives the first two steps. The host test uses at
least these 14: tier 4; filmIndex NaN beside bedAlbedo 2; bedAlbedo 1.1; lineSharp 0.5; petalFloor 0.05; filmMin 480;
budShade 0.55; ghostFloor 0.85; beatPeriod 59; transitionFrames 15; bloomHold 0.39; a backdrop channel 0.051; a glow
with soft start 0.20; presentLevel 1.6.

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
