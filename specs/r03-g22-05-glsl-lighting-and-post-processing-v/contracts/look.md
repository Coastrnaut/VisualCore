# Contract: R03-G22-05 — Moire Observatory look, line rule, codes, change and twin

Agent B: `MoireFootprint.swift` (§Footprint). Files, agent A: `MoireObservatoryLook.swift`, `MoireLineRule.swift`,
`MoirePartCodes.swift`, `MoireShading.swift`.

Everything here is **proposed**; nothing has been compiled. Values and formulas are those of [spec.md](../spec.md)
§Input schema and §Surface classes with the rulings of [plan.md](../plan.md) §Rulings. GLSL: [shaders.md](shaders.md).
Encoding: [data-model.md](../data-model.md) §Canonical encoding. Reason code of every refusal: `r3-g22.look`. Every
public declaration gets a `///` comment with range, cost and determinism. The count of public declarations starts from
289 (R03-G22-04, S) and is read after row `documented-decls`.

## Look values

Where a second value stands after a slash it is the one for increased contrast. "All tiers" unless a tier is named.

| Field (encoding order after `tier` and the light) | Range | Value |
|---|---|---|
| boardAlbedo | 0 … 1 | 0.25 |
| boardCap | 0.005 … 0.05 | 0.02 / 0.01 |
| frameCap, postCap, mastCap | 0.02 … 0.16 | 0.08 / 0.08, 0.10 / 0.10, 0.12 / 0.105 |
| skyCap | 0.05 … 0.20 | 0.16 / 0.105 |
| consoleCap | 0.05 … 0.25 | 0.20 / 0.11 |
| sectorLow | 0.02 … 0.12 | 0.08 / 0.04 |
| barLevel, ballLevel | 0.02 … skyCap of the same mode | 0.12 / 0.10, 0.16 / 0.105 |
| barAlpha | 0.5 … 1 | 0.85 |
| linePixels | 1 … 3 | 1.25 |
| lineLimit | 0.09 … 0.40 | 0.30 |
| fadeFloor | 0.3 … 1 | 0.6 |
| capShare | 0 … 1 ÷ 16 | 1 ÷ 64 |
| capLimit | 0.26 … 0.40 (R6) | 0.40 |
| toothInner | 0.13 … 0.24 | 0.14 |
| fringeLevel | 0 … 0.13 | 0.115 / 0 |
| fringeVeil | 0 … 0.5 | 0.25 |
| fringePower (integer) | 1 … 8 | 4 |
| windowInner, windowOuter | 0 … 0.447, inner < outer | 0.20, 0.44 |
| starLevel | 0.55 … 0.96 | 0.76 / 0.76 |
| strayLevel | 0.28 … 0.60 | 0.42 / 0.50 |
| faultCap | 0.10 … 0.27 | 0.25 / 0.25 |
| rodLevel | 0.28 … 0.60 | 0.30 / 0.30 (R1) |
| shimmerAmplitude | 0 … 0.2 | 0.12, 0.12, 0.08, 0 on tiers 0 … 3 |
| rhythmAmplitude | 0 … 0.1 | 0.05 |
| beatPeriod (integer) | 60 … 720 frames | 240 |
| changeFrames (integer) | 0 or 18 … 60 frames | 24 |
| starOut, starIn | 0.2 … 0.5, 0.5 … 0.8, sum 1 (R5) | 0.4, 0.6 |

Palettes, backdrops and glow rows: the spec's tables, unchanged.

## Refusal order

`MoireLook.init` throws `.range(field:value:)` with the first of these that fails. A field of the second mode is named
`hi.<field>`.

1. `tier` outside 0 … 3 (`.tier`).
2. Every non-finite number, in schema order, the normal values before the ones for increased contrast.
3. The ranges of the table, normal values, in schema order.
4. `windowInner` not below `windowOuter`; then `starIn` when starOut + starIn differs from 1 by more than 1e-12.
5. `backdrop` when a channel lies outside 0 … 0.05.
6. `glow` when its soft start, threshold · (1 − knee), is not above both values of `faultCap`.
7. The ranges of the values for increased contrast, in schema order.
8. The visibility bounds, normal then increased contrast, with ratio(a, b) = (a + 0.05) ÷ (b + 0.05), low = starLevel ·
   (1 − rhythmAmplitude), near = max(frameCap, postCap, mastCap, skyCap) and top = max(near, consoleCap, sectorLow):

| Named field | Bound | Normal | Increased contrast | Standard table gives |
|---|---|---|---|---|
| `starLevel` | ratio(low, top) | ≥ 3.0 | ≥ 4.5 | 3.088 / 4.825 |
| `strayLevel` | ratio(strayLevel, top) | ≥ 1.8 | ≥ 3.0 | 1.880 / 3.438 |
| `faultCap` | ratio(faultCap, near) | ≥ 1.4 | ≥ 1.8 | 1.429 / 1.935 |
| `rodLevel` | ratio(low, rodLevel) | ≥ 2.2 | ≥ 2.2 | 2.206 / 2.206 |
| `rodLevel` | ratio(strayLevel, rodLevel) | ≥ 1.3 | ≥ 1.3 | 1.343 / 1.571 |
| `fringeLevel` | 1.2 · fringeLevel + boardCap ≤ skyCap | yes | yes | 0.158 ≤ 0.16 |

Why these bounds carry the pixel rule: a grating is blended over the picture per channel after the encode, and the
decode is convex, so a blended pixel is never lighter than the lighter of its two sources. So no pixel near a cap is
above `top`, whatever lies in front of what. `faultCap` is compared with `near` only: beside a console shape a forbidden
star would have 1.200, and no level brings one there (research D3).

The model feeds 22 bad looks and each names its field. Test 3 uses the same 22. `LitLight`, `Palette` and `GlowSetting`
refuse their own bad values when they are made, before `MoireLook.init` sees them.

## Swift surface

```swift
/// Why a look, variety or part coding was refused; reason code "r3-g22.look".
public enum MoireLookError: Error, Sendable, Equatable {
    case tier(Int)                               // outside 0 … 3
    case range(field: String, value: Double)     // the first refused field
    case codes(part: String)                     // "<kind> <index>"
    public var reasonCode: String { get }
}
/// The curriculum palettes in encoding order; an unknown name is deepfield.
public enum MoirePalette: String, Sendable, CaseIterable {
    case dusk, aurora, nebula, ember, deepfield
    public init(name: String)
}
/// The three checked variety values; `init(entry:)` gives neutral for no entry or a refused value.
public struct MoireVariety: Sendable, Equatable {
    public let fringeGlow: Double                // 0.8 … 1.2
    public let shimmer: Double                   // 0.85 … 1.15
    public let driftPace: Double                 // 0.9 … 1.1
    public init(fringeGlow: Double, shimmer: Double, driftPace: Double) throws(MoireLookError)
    public static let neutral: MoireVariety
    public init(entry: MoireObservatoryCurriculumEntry?)
}
/// The fields that increased contrast replaces, in encoding order.
public struct MoireLevels: Sendable, Equatable {
    // boardCap, frameCap, postCap, mastCap, skyCap, consoleCap, sectorLow, barLevel, ballLevel, fringeLevel,
    // starLevel, strayLevel, faultCap, rodLevel (public let)
}
/// One tier's look: checked at `init` in the refusal order above.
public struct MoireLook: Sendable, Equatable {
    // tier, light, levels, highLevels, the 18 single fields, palettes, backdrops, glow (public let), the checked init
    public func levels(increasedContrast: Bool) -> MoireLevels
    public func colours(_ palette: MoirePalette) -> [SIMD3<Double>]           // five linear stops
    public func backdrop(_ palette: MoirePalette, increasedContrast: Bool) -> RadialGradient     // black when true
    /// 0 when changeFrames is 0, else round(changeFrames ÷ driftPace) clamped to 18 … 60 (R7): 22 … 27 here.
    public func changeLength(variety: MoireVariety) -> Int
    public func beatPeriod(variety: MoireVariety) -> Int                      // 218 … 267 for the standard table
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription?
}
/// The four tiers, their encoding, digest and governor.
public struct MoireLookTable: Sendable, Equatable {
    public let looks: [MoireLook]
    public static let standard: MoireLookTable
    public func look(tier: Int) throws(MoireLookError) -> MoireLook
    public func lines() -> [String]
    public func encoded() -> String
    public var digest: String { get }
    public func governor(level: Int, budget: Double = 1.0 / 60) throws -> FrameTimeGovernor     // seconds
}
```

**Block B1** (members and initialisers of `MoireLevels`, `MoireLook` and `MoireLookTable`; type-checked at the analyze
step, 2026-12-27; every public line gets its own `///`):

```swift
// MoireLevels
    public let boardCap: Double
    public let frameCap: Double
    public let postCap: Double
    public let mastCap: Double
    public let skyCap: Double
    public let consoleCap: Double
    public let sectorLow: Double
    public let barLevel: Double
    public let ballLevel: Double
    public let fringeLevel: Double
    public let starLevel: Double
    public let strayLevel: Double
    public let faultCap: Double
    public let rodLevel: Double
public init(boardCap: Double, frameCap: Double, postCap: Double, mastCap: Double, skyCap: Double, consoleCap: Double,
            sectorLow: Double, barLevel: Double, ballLevel: Double, fringeLevel: Double, starLevel: Double,
            strayLevel: Double, faultCap: Double, rodLevel: Double)
// MoireLook
    public let tier: Int
    public let light: LitLight
    public let levels: MoireLevels
    public let highLevels: MoireLevels
    public let boardAlbedo: Double
    public let barAlpha: Double
    public let linePixels: Double
    public let lineLimit: Double
    public let fadeFloor: Double
    public let capShare: Double
    public let capLimit: Double
    public let toothInner: Double
    public let fringeVeil: Double
    public let fringePower: Int
    public let windowInner: Double
    public let windowOuter: Double
    public let shimmerAmplitude: Double
    public let rhythmAmplitude: Double
    public let beatPeriod: Int
    public let changeFrames: Int
    public let starOut: Double
    public let starIn: Double
    public let palettes: [Palette]
    public let backdrops: [RadialGradient]
    public let glow: GlowSetting?
public init(tier: Int, light: LitLight, levels: MoireLevels, highLevels: MoireLevels, boardAlbedo: Double,
            barAlpha: Double, linePixels: Double, lineLimit: Double, fadeFloor: Double, capShare: Double,
            capLimit: Double, toothInner: Double, fringeVeil: Double, fringePower: Int, windowInner: Double,
            windowOuter: Double, shimmerAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
            changeFrames: Int, starOut: Double, starIn: Double, palettes: [Palette], backdrops: [RadialGradient],
            glow: GlowSetting?) throws(MoireLookError)
// MoireLookTable, internal
init(looks: [MoireLook])
```

`MoireObservatoryCurriculumEntry` is the committed entry type (MoireObservatoryCurriculum.swift:329, S).

### The line rule (plain numbers, no game type: FR-012)

```swift
/// Width, fade and edge of a thin line on a screen. Range: finite inputs, `unitsPerPixel` > 0, else width = `world`,
/// fade 1 and edge 1 inside the line. Cost: O(1). Deterministic. The CPU twin of `mo_line…` in the shaders.
public struct MoireLineRule: Sendable, Equatable {
    public let pixels: Double                    // least width in pixels, 1.25
    public let limit: Double                     // largest widened width in world units, 0.30
    public let fadeFloor: Double                 // least fade, 0.6
    public init(pixels: Double, limit: Double, fadeFloor: Double)
    /// max(world, min(limit, pixels · unitsPerPixel)).
    public func width(world: Double, unitsPerPixel: Double) -> Double
    /// clamp(world ÷ (pixels · unitsPerPixel), fadeFloor, 1).
    public func fade(world: Double, unitsPerPixel: Double) -> Double
    /// clamp(0.5 + (width ÷ 2 − distance) ÷ unitsPerPixel, 0, 1).
    public static func edge(width: Double, distance: Double, unitsPerPixel: Double) -> Double
    /// World units that one pixel spans across the unit direction (nx, ny) of the plane z = position.z, from the
    /// derivative of the projection. `focal` is the view's height ÷ 2 ÷ tan(fov ÷ 2), in pixels.
    public static func unitsPerPixel(camera: OrbitCamera, focal: Double, aspect: Double, position: Vec3,
                                     nx: Double, ny: Double) -> Double
}
```

With J the 2 × 2 derivative of the pixel position by (x, y) at the point, g = |(nx · J11 − ny · J10, ny · J00 − nx ·
J01)| ÷ |det J|. An edge-on plane has det J near 0; |det J| is held above 1e-9, and the width then stops at `limit`.

### Codes

```swift
/// The drawn programs; raw values equal `MO_PROGRAM`.
public enum MoireProgram: Int, Sendable, CaseIterable {
    case board = 0, frame, marks, field, dial, stars, tally, verdict, grating, backdrop
    public static let translucent: Set<Int>      // [grating]
    public init(kind: MoirePartKind)
}
/// The coded copy of a part: which shape each vertex belongs to, in the merge order of the scene compiler.
public enum MoirePartCodes {
    public static let scale: Int                 // 64
    /// Throws `.codes(part:)` when the runs do not add up to the mesh's vertex count. Frame and verdict carry no code:
    /// they return the mesh itself and never throw. Cost: O(vertices). Deterministic.
    public static func coded(_ part: MoireScenePart, snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel,
                             kept: Set<MoirePoint>) throws(MoireLookError) -> Mesh
}
```

**Block B3** (in `MoirePartCodes`, after `coded`; type-checked at the analyze step, 2026-12-27; every public line gets
its own `///`):

```swift
/// The runs of a part in the merge order of the scene compiler; nil for frame and verdict. Internal: tests read it.
static func runs(_ part: MoireScenePart, snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel,
                 kept: Set<MoirePoint>) -> [VertexCodeRun]?
/// The stars that both settings light. Equal settings: every star.
public static func kept(level: MoireObservatoryLevel, lower: MoireSetting, upper: MoireSetting) -> Set<MoirePoint>
/// The triangles of a coded stars mesh with the codes 4 … 7: what the lower side of a change draws.
public static func changingStars(_ coded: Mesh) -> Mesh
```

| Part | Codes | Uncoded (value of the uniform `coded` 0) |
|---|---|---|
| board | 0 sky, 1 console, 2 foot | all console: no fringe |
| marks | 0 ring, 1 four-cornered frame | all ring light at 0.16, not widened |
| field | 0 … 4 lighting layers | all count 0 |
| dial | 0 … 7 rotation sectors, 8 needle, 9 … 14 offset sectors, 15 glyph, 16 lock mark | all low sectors, no tooth |
| stars | 0 mast, 1 target, 2 stray, 3 forbidden; 4 … 7 the same of a star that comes or goes | all mast, not enlarged, share 1 |
| tally | 0 free pip, 1 used pip, 2 diamond | all free pips |
| grating | 0 bar, 1 ball, 2 tag | drawn as compiled at barLevel with opacity barAlpha · weight |

`kept` holds the stars that both settings of a change show; at rest it is every star.

### The change

```swift
/// One edit of one layer as a mirrored pair of settings. nil for anything else: the caller then cuts.
public struct MoireChange: Sendable, Equatable {
    public let layer: Int
    public let lower: MoireSetting               // the smaller rotation number or offset of the layer
    public let upper: MoireSetting
    public let forward: Bool                     // whether the edit goes from lower to upper
    public let sameVerdict: Bool                 // equal physical verdicts, or both settings solved
    public let turn: Double                      // radians from lower to upper, 0 for an offset edit
    public let slide: Double                     // world units along the lower normal, 0 for a rotation edit
    public init?(level: MoireObservatoryLevel, from old: MoireSetting, to new: MoireSetting)
    /// The shares at frame `frame` of `length`; nil when `length` is outside 18 … 60 or `TickBlend` refuses.
    public func frame(_ frame: Int, of length: Int, look: MoireLook) -> MoireChangeFrame?
}
public struct MoireChangeFrame: Sendable, Equatable {
    public let progress: Double                  // q, 0 at lower, 1 at upper
    public let lowerMotion: Double               // q · amount
    public let upperMotion: Double               // −(1 − q) · amount
    public let lowerWeight: Double               // 1 − q
    public let upperWeight: Double               // q
    public let lowerStars: Double                // 1 − windowShare(q, 0, starOut): stars and verdict only lower has
    public let upperStars: Double                // windowShare(q, starIn, 1): stars and verdict only upper has
}
```

**Block B4** (after `MoireChangeFrame`; type-checked at the analyze step, 2026-12-27; every public line gets its own
`///`):

```swift
/// Which of the two settings of a change a part belongs to; `single` at rest and for what is drawn once.
public enum MoireSide: Int, Sendable { case single = 0, upper = 1, lower = 2 }
/// Everything one part's draw needs beside look, palette, view and beat; made on the CPU from records only.
public struct MoirePartState: Sendable, Equatable {
    public let kind: MoirePartKind
    public let index: Int                        // the layer of a grating or dial, else 0
    public let coded: Bool
    public let layerCount: Int
    public let halfSize: SIMD2<Double>           // (W − 1) ÷ 2, (H − 1) ÷ 2
    public let longerSide: Double                // max(W, H)
    public let lowerPhases: [SIMD4<Double>]      // 4 rows a, b, o, p; the drawn setting's at rest
    public let upperPhases: [SIMD4<Double>]
    public let mix: Double                       // q, 1 at rest
    public let normal: SIMD2<Double>             // (a, b) of the layer, (1, 0) for other parts
    public let turn: Double                      // radians
    public let slide: Double                     // world units
    public let weight: Double                    // of the grating, 1 at rest
    public let tagWeight: Double                 // 0 on the lower side, else 1
    public let share: Double                     // of the codes 4 … 7 or of the verdict, 1 at rest
    public let rotationCentre: SIMD2<Double>
    public let offsetCentre: SIMD2<Double>
    public let pitch: Double                     // P
    public let raisedRotation: Int               // code 0 … 7
    public let raisedOffset: Int                 // code 9 … 14
    public let locked: Bool
    public let verdict: MoireVerdictKind
    public let verdictCentre: Vec3
    public init(part: MoireScenePart, snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel,
                side: MoireSide = .single, change: MoireChange? = nil, frame: MoireChangeFrame? = nil,
                coded: Bool = true)
}
public enum MoireVerdictKind: Int, Sendable { case none = 0, rods, roundHoop, squareHoop }
public struct MoireGratingSlot: Sendable, Equatable { public let layer: Int; public let side: MoireSide }
// in MoirePartCodes:
/// The gratings far to near for an eye; the changing layer gives its lower and then its upper slot.
public static func gratingOrder(level: MoireObservatoryLevel, eye: Vec3, change: MoireChange?) -> [MoireGratingSlot]
```

- `turn`: the difference of the two normals' angles, reduced to −90° … 90°; exactly 90° stays +90°.
- `sameVerdict`: the verdict is then drawn once, from the upper setting, with share 1 (256 of the 391 witness edits, M).
  Else the lower verdict takes `lowerStars` and the upper one `upperStars`.
- A nil change or frame is a cut to the setting the caller named as the end, never to "upper" or "newer". Settings of
  another tier or detail row are the drawing's check ([shaders.md](shaders.md) §Lit drawing), since a setting has none.
- `slide`: t = (upper offset − lower offset) mod p; −t ÷ |n| when 2 t ≤ p, else (p − t) ÷ |n|. Half a period goes toward
  the higher offset.
- `TickBlend(from: forward ? 0 : 1, to: forward ? 1 : 0, frame:length:)` gives q = `progress`. So frame i of an edit and
  frame N − i of its undo call the same expressions with the same numbers. Taking the shares from the direction of the
  edit instead would differ in the last bit in 2 of 23 frames at N = 22 (M).
- starOut + starIn = 1 (R5) makes both rules of Q7 hold in both directions: what goes is gone at p = 0.4 and what comes
  starts after p = 0.6, whichever setting is the new one.

### The CPU twin

```swift
/// The shaded classes in the order of the spec's table; `backdrop` has its own function.
public enum MoireSurface: Int, Sendable, CaseIterable {
    case sky = 0, console, frame, ring, redMark, post, bar, ball, tag, consoleGlyph, raised, sector, lockBall,
         lockCube, mast, star, stray, fault, freePip, usedPip, diamond, rod, hoop, redHoop
}
public enum MoireShading {
    // The 5 colours and 22 numbers of the constants line, in encoding order, and:
    public static var constants: [LookConstant] { get }
    /// F(x, y) = Π (0.5 + 0.5 cos(2π fract((a x + b y + o) ÷ p))) over the layers of `setting`.
    public static func product(level: MoireObservatoryLevel, setting: MoireSetting, x: Double, y: Double) -> Double
    /// veil · F(x, y) + (1 − veil) · F(q)^power · W(|(x, y) − q|), q the nearest whole point; W = 1 − smoothstep
    /// (windowInner, windowOuter). 0 for x outside −0.5 … W − 0.5 or y outside −0.5 … H − 0.5: no pool off the sky.
    public static func fringe(level: MoireObservatoryLevel, setting: MoireSetting, x: Double, y: Double,
                              look: MoireLook) -> Double
    /// The breath of the stars: `TravellingWave.gain`(1, 0, 1, rhythmAmplitude, 0, beat, period).
    public static func breath(look: MoireLook, beat: Int, period: Int) -> Double
    /// The shine along a bar at place u (the spec's formula), (1 − w) ÷ (1 + w) … 1.
    public static func shine(look: MoireLook, variety: MoireVariety, place: Double, beat: Int, period: Int) -> Double
    /// The drawn circumradius of a cap: max(compiled, f · min(capLimit, capShare · short side · units per pixel)),
    /// f 1 for a star and 0.75 for a ball or cube.
    public static func capRadius(_ surface: MoireSurface, unitsPerPixel: Double, shortSide: Double,
                                 look: MoireLook) -> Double
    /// The linear colour of a class before fit and encode; `inputs` holds the scalars of one point.
    public static func colour(_ surface: MoireSurface, inputs: MoireShadeInputs, look: MoireLook,
                              levels: MoireLevels) -> SIMD3<Double>
    /// The shared fit and sRGB encode.
    public static func encoded(_ linear: SIMD3<Double>) -> SIMD3<Double>
}
```

**Block B2** (more of `MoireShading`, and the two value types; type-checked at the analyze step, 2026-12-27; every
public line gets its own `///`):

```swift
// in MoireShading
    public static let frosted: SIMD3<Double>
    public static let steel: SIMD3<Double>
    public static let slate: SIMD3<Double>
    public static let red: SIMD3<Double>
    public static let brass: SIMD3<Double>
    public static let lampAlbedo: Double
    public static let lockAlbedo: Double
    public static let ringCore: Double
    public static let redCore: Double
    public static let glyphCore: Double
    public static let raisedCore: Double
    public static let raisedTint: Double
    public static let lockBallCore: Double
    public static let lockCubeCore: Double
    public static let mastCore: Double
    public static let strayTint: Double
    public static let faultCore: Double
    public static let freeCore: Double
    public static let usedCore: Double
    public static let hoopCore: Double
    public static let ringLimit: Double
    public static let ballLimit: Double
    public static let ballPixels: Double
    public static let capSmall: Double
    public static let shimmerLength: Double
    public static let leastShare: Double
    public static let glowThreshold: Double
    public static let starOuter: Double = MoireObservatorySceneCompiler.starOuter
    public static let ballCapRadius: Double = MoireObservatorySceneCompiler.capRadius
    public static let dialInner: Double = MoireObservatorySceneCompiler.dialInner
    public static let dialOuter: Double = MoireObservatorySceneCompiler.dialOuter
    public static let markInner: Double = MoireObservatorySceneCompiler.markInner
    public static let ringOuter: Double = MoireObservatorySceneCompiler.ringOuter
    public static let squareOuter: Double = MoireObservatorySceneCompiler.squareOuter
    public static let barWidth: Double = MoireObservatorySceneCompiler.barWidth
    public static let barDepth: Double = MoireObservatorySceneCompiler.barDepth
    public static let ballRadius: Double = MoireObservatorySceneCompiler.ballRadius
    public static let mastRadius: Double = MoireObservatorySceneCompiler.mastRadius
    public static let planeBase: Double = MoireObservatorySceneCompiler.planeBase
    public static let planeStep: Double = MoireObservatorySceneCompiler.planeStep
    public static let ringEdge: Double = (markInner + ringOuter) / 2
    public static let squareEdge: Double = 1.02 * markInner
    public static let toothEdge: Double = (dialInner + dialOuter) / 2
    public static let ballInset: Double = 0.84
    public static let halfCell: Double = 0.5

/// The view of one frame as the vertex stage sees it. A size or focal length below 1 or not finite counts as 1.
public struct MoireView: Sendable, Equatable {
    public let camera: OrbitCamera
    public let width: Int
    public let height: Int
    public init(camera: OrbitCamera, width: Int, height: Int)
    public init(snapshot: MoireSceneSnapshot, width: Int, height: Int)       // the authored camera for the aspect
    public var focal: Double { get }                                         // height ÷ 2 ÷ tan(fovY ÷ 2), pixels
    public var shortSide: Double { get }
    public func pixel(at position: Vec3) -> Double                           // clip w ÷ focal, world units
    public func unitsPerPixel(at position: Vec3, nx: Double, ny: Double) -> Double       // MoireLineRule's
}
/// The scalars of one shaded point; every field has the neutral default named here.
public struct MoireShadeInputs: Sendable, Equatable {
    public var base: SIMD3<Double>                                           // LitShading.base; 0
    public var specular: SIMD3<Double>                                       // LitShading.specular on every channel; 0
    public var colour: SIMD3<Double>                                         // the layer's; 1
    public var firstColour: SIMD3<Double>                                    // layer 0's, for the stray; 1
    public var starLight: SIMD3<Double>                                      // 1
    public var fringe: Double                                                // weight · level · fringeGlow; 0
    public var postShare: Double                                             // c ÷ n; 0
    public var shine: Double                                                 // 1
    public var breath: Double                                                // 1
    public var share: Double                                                 // 1
    public init()
    public init(normal: SIMD3<Double>, toViewer: SIMD3<Double>, light: LitLight)       // fills base and specular
}
```

**Block B5** (more functions of `MoireShading`; type-checked at the analyze step, 2026-12-27; every public line gets its
own `///`):

```swift
/// Per layer a, b, o, p; four rows, (0, 0, 0, 1) past the layer count.
public static func phases(level: MoireObservatoryLevel, setting: MoireSetting) -> [SIMD4<Double>]
/// The class of a vertex; an uncoded part has the class of the contract's last column.
public static func surface(code: Int, state: MoirePartState) -> MoireSurface
/// The compiled vertex as `mo_vertex` places it (shaders.md §Vertex rules).
public static func moved(_ position: Vec3, code: Int, state: MoirePartState, view: MoireView, look: MoireLook) -> Vec3
/// The twin of `v_line`: signed offset or (x, y) from the middle, units per pixel, place along the bar.
public static func lineValues(_ position: Vec3, code: Int, state: MoirePartState, view: MoireView,
                              look: MoireLook) -> SIMD4<Double>
/// The opacity of a bar, ball or tag at `line`.
public static func gratingOpacity(code: Int, line: SIMD4<Double>, state: MoirePartState, look: MoireLook) -> Double
/// The backdrop at `q`, the distance from its centre in half diagonals.
public static func backdropColour(q: Double, look: MoireLook, palette: MoirePalette,
                                  increasedContrast: Bool) -> SIMD3<Double>
```

`MoireShadeInputs` holds the light terms, the layer colour, the star light, the fringe weight, the post's share c ÷ n,
the shine, the breath and the star share; every field has a neutral default. The compiler's `starOuter`, `capRadius`,
`dialInner`, `ringOuter`, `squareOuter`, `markInner`, `barWidth` and `ballRadius` are read by reference in the same
module and never written a second time; `MoireShading` gives them out for the GLSL writer, whose module cannot see them.

**Camera.** The view of all figures is `SphereFraming.authoredCamera(centre: boundsCentre, radius: boundsRadius, aspect:
width ÷ height)`. `MoireObservatorySceneCompiler.camera(_:)` leaves the aspect out; it gives the same camera for a view
at least as wide as high, and a closer one for 390 × 844. No new camera function is declared.

**Numbers outside the encoding.** Sizes that belong to a mesh or a rule of R03-G22-04 are not look values and are not in
the constants line: the compiler's sizes above, half a cell (0.5) for the fringe, the edge radii of the vertex rules and
`ballInset` 0.84. The outline of a flattened ball reaches only 0.8436 of its radius on detail rows 0 and 1 and 0.9239 on
rows 2 and 3 (M, extra run), so its vertices are placed 1 ÷ 0.84 farther out and the soft edge lies inside the mesh.

### Footprint

**Block B6** (file `MoireFootprint.swift`, internal, under `#if DEBUG || VISUALCORE_AUTOMATION`; type-checked at the
analyze step, 2026-12-27; every public line gets its own `///`):

```swift
/// The front opaque shape of every pixel centre, with a depth test. Rows top down. Gratings: only the tags.
struct MoireFootprint {
    struct Shape { let state: MoirePartState; let code: Int; let number: Int; let surface: MoireSurface }
    struct Sample { let shape: Int; let position: Vec3; let normal: Vec3 }       // shape −1: the backdrop
    let width: Int
    let height: Int
    let shapes: [Shape]                          // `number` counts the runs of a part: a star is its own shape
    let samples: [Sample]                        // width · height; outside the boxes shape −2
    init(snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel, look: MoireLook, view: MoireView,
         boxes: [(x: ClosedRange<Int>, y: ClosedRange<Int>)]? = nil) throws
    func mask(_ surfaces: Set<MoireSurface>) -> ProjectedCoverage                // width == height only
}
```

### As implemented (2026-12-27)

- The pixel size of a dial mark is taken at z = 0, as in the model; every other vertex uses its own z. The model takes
  a cap's pixel at the cap's z, so its star boxes differ from the twin by up to 0.0021 world units; the contract's rule
  stands.
- The look also refuses a palette list or a stop list whose count is not 5 (field "palettes") and a backdrop list whose
  count is not 5 (field "backdrop").
- `MoirePartState` stores a share below `leastShare` as exactly 0. Rods do not shrink with the share, so a stars or
  verdict part with share 0 is not drawn, neither by the shader nor by the footprint.

### Classes with a share

The spec's surface table holds R1 and R2 since 2026-12-27 and is used as it stands. During a change a class with a set
level (star, stray, rod) multiplies its level by the share and a capped class (mast, forbidden cube, hoops) its cap.

## Order of the parts

Backdrop, board, frame, marks, field, dials, stars, tally, verdict (opaque, depth writes on), then the gratings, far to
near. `SphereFraming.farToNear` gets the middles of the layers; the changing layer contributes its lower and then its
upper grating at one place. The order is made when the part list is handed over or another camera is set, and changes
only when the eye crosses the planes.

A tag stays where it is and is drawn once, by the upper grating, with opacity 1. The lower grating gives its tag the
weight 0. The tag of both settings is the same mesh in the same place.

## Host tests (`MoireObservatoryLookTests`, agent B, 24)

| # | Test | Proves |
|---|---|---|
| 1 | `encodingHasTheContractsFields` | 6 lines with 2, 38, 179, 179, 179, 175 values; integers without a point |
| 2 | `standardTableIsLegalAndMatchesTheSceneTiers` | four tiers; only shimmer and glow differ |
| 3 | `refusalsNameTheFirstField` | the 22 bad looks |
| 4 | `varietyIsCheckedAndNeutralByDefault` | ranges, a missing entry, an unknown palette is deepfield |
| 5 | `governorStepsDownTheTable` | 30 frames over budget give one step |
| 6 | `changeAndBeatFollowThePace` | N 21, 28, 16, 15, 18, 2 levels at 22 … 27; 18 at 18 ÷ 1.1; periods 218 … 267 |
| 7 | `lineLightIsSteady` | SC-003: 4 widths, 4 directions, 64 positions, at most 10 % (8.95 %, M) |
| 8 | `aHardLineComesAndGoes` | counterexample 3: the same sweep with a hard edge gives 0 and 1 |
| 9 | `barsAreWidenedOnlyWhenThin` | 909 bars at three sizes: 761, 423 and 0 widened; 1, 0, 0 at the limit; ring, mast and ball rules at the same sizes; the widened ball mesh holds the disc r + g ÷ 2 on 4 rows |
| 10 | `fringeIsOneExactlyAtTheStars` | 200 scenes, 510 stars, SC-002; every whole point of the board, also the ring one step outside the sky (228 of them would shine without the limit, M) |
| 11 | `fringeStaysLowElsewhere` | grid of 16 per unit over the whole board: at most 0.487 (0.4648, M), 0 off the sky's cells; crossings at most 0.25 |
| 12 | `crossingsAreNoPools` | counterexample 1: mo-066's six; the plain product gives 1 there |
| 13 | `everyStarIsFound` | visibility rule with its rod bounds (point 5) for 333 settings, both contrast modes, tiers 0 and 3; neighbouring caps at least 0.20 apart |
| 14 | `drawnIsNotSeen` | counterexample 2: mo-082 and mo-081 without the size rule fail it |
| 15 | `forbiddenStarsStandClearOfTheConsole` | the 8 levels of research D3, one lit setting each, at least 1.4 |
| 16 | `toothMarksTheOffset` | SC-004 by geometry; 2.4 times on the front face (R3) |
| 17 | `lightFollowsMeaning` | class order of data-model.md; used pip at least 2.4 times a free one (R2) |
| 18 | `codesCoverEveryPart` | runs add up for 200 scenes and the fixture `full` (72 stars, 34,026 vertices on row 0) on 4 rows; a wrong run is refused |
| 19 | `editsAreMirrored` | 391 edits, N 22 … 27: 59,823 frames bit-equal; kinds 204 and 187; nil for a length of 17 or 61 |
| 20 | `starsWaitForTheLattice` | 674 come, 420 go, 80 stay; none before 0.6 or after 0.4; the verdict stays in 256 edits |
| 21 | `onlyOneLayerMoves` | nil for two layers, equal settings, another level; amounts within 90° and half a period |
| 22 | `gratingsStayParallel` | the angles of both gratings agree within 1e-12 in every frame; in a slide their lines coincide within 1e-12 too. In a turn the line distances differ (period ÷ \|n\|), so they are not compared |
| 23 | `everyClassHasItsLight` | the 24 classes against literals of the model; no channel above 1 |
| 24 | `looksNeverTouchThePlay` | play fingerprint and the five scene digests before and after |

`MoireObservatoryLookPinTests` (1): `pinnedLookDigest`, inside `#if DEBUG`. `MoireObservatoryLookProbeTests` (1, lead):
prints and never fails.

Test 13 draws each setting once per tier, only in boxes of the caps with a margin of 3 pixels, and shades it for both
modes, at shine 1 and the lowest breath. The expected probe lines are those of tier 0; tier 3 gives the same least
figures (M, extra run). It keeps the result in one `static let`, so tests 13, 14 and 17 share it. No test asserts
wall-clock time.

**Expected probe lines** (from the model):

```text
PROBE mo-look-digest 4943cfa06446e91499e54078a8133ec6c70ba66a5bf18aaf24ad2e8f38af4427
PROBE visibility normal 333 0 star 10 3.088 stray 6 2.238 fault 21 1.429
PROBE visibility high 333 0 star 10 4.825 stray 6 3.548 fault 21 1.935
PROBE rods 68 2.206 15 1.343
PROBE bars 909 761 1 423 0 0 0
PROBE fringe 510 0 0.4648 0.2500
PROBE change 59823 0 674 420 80
PROBE tooth 1136 3.65 1.616
```
