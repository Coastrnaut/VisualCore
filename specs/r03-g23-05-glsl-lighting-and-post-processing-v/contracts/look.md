# Contract: R03-G23-05 — Aurora Geode look, codes, step and twin

Files: `AuroraGeodeLook.swift` (agent A), `AuroraGeodePartCodes.swift` (B), `AuroraGeodeShading.swift` (C). Everything
here is **proposed**; of the files only the declarations were compiled, with empty bodies (analyze, 2026-12-27). Values
and formulas are those of [spec.md](../spec.md) §Input schema, §Surface classes and §Step shares; only what the spec
leaves open is fixed here. (R1), (R2), (R3), (R5) and (R6) mark points ruled at the plan step (spec §Session 2026-12-27,
plan). GLSL: [shaders.md](shaders.md). Reason code of every refusal: `r3-g23.look`. Every public declaration gets a
`///` comment with range, cost and determinism. `scripts/check_public_api.py` prints 271 public declarations before this
gate and 460 with exactly the surfaces of both contracts.

## Look values

| Field (encoding order after `tier` and the light) | Range | Tiers 0 … 3 |
|---|---|---|
| bedAlbedo, bedCore, slabTint, traceCore | 0 … 1 | 0.25, 0.33, 0.5, 0.6 |
| traceWidth, causticPitch | 0.05 … 0.5 | 0.18, 0.16 |
| causticSharp | 1 … 16 | 4 |
| causticShare | 0 … 1 | 0.60, 0.60, 0.40, 0 |
| filmMin, filmMax | 100 … 1,000 nm (min below max) | 240, 480 |
| filmIndex | 1.2 … 2.0 | 1.45 |
| filmShare | 0 … 1 | 0.40, 0.40, 0.25, 0 |
| signLevel, rodLevel, strayLevel | 0.1 … 0.25 | 0.25, 0.25, 0.22 |
| badgeLevel, sourceLevel, beadLevel, ringLevel, auroraLevel | 0.55 … 0.80 | 0.70, 0.62, 0.62, 0.66, 0.74 |
| alphaFoot, alphaTop, alphaPower | 0.5 … 1, 0 … 0.4 (below alphaFoot), 1 … 4 | 0.90, 0.06 (R12), 2.5 |
| strayBars, barShare | 3 … 8, 0.3 … 0.7 | 5, 0.5 |
| shimmer | 0 … 0.15 | 0.15, 0.15, 0.10, 0 |
| rhythm | 0 … 0.05 | 0.05 |
| beatPeriod (integer) | 60 … 720 frames | 240 |
| transitionFrames (integer) | 0 or 22 … 60 frames | 24 |
| palettes, backdrops | 5 × 5 sRGB stops; channels at most 0.05 | spec tables |
| glow | shared `GlowSetting` or nil; soft start above 0.25 | (0.55, 0.5, 1.0, 8, half), (…, 0.9, 6, half), (…, 0.8, 4, quarter), nil |

**Constants, in encoding order**: frosted, steel, slate, red; caps bed 0.05, slab 0.04, trace 0.10, panes 0.15, pins
0.12, dark 0.04, signs 0.25; glass albedo 0.30 (R5); rim power 2.5, rim intensity 0.35; film edge power 0; glow
threshold 0.55; mark lift 0.40, plate lift 0.19, plate scale 1.6, dot height 0.84, dot offset 0.09, dot scale 1.25, stub
radius 0.45, frame drop 0.10 (R1).

## Canonical encoding

1. `ag-look 1`
2. `constants` and the 24 constants above (four of them vectors).
3. One line per tier: tier, `LitLight.encodingFields`, the 29 fields of the table in its order, then all stops of the
   five palettes (sRGB, as written), then the five backdrops (`RadialGradient.encodingFields`), then
   `GlowSetting.encodingFields` (`none` at tier 3). Palettes and backdrops go amethyst, citrine, quartz, tourmaline,
   obsidian.

Every line ends in one LF. Numbers use `LookEncoding`; the two integers are written as integers, as are the glow's
radius and quality (half 0, quarter 1). The six lines hold 2, 33, 162, 162, 162 and 158 fields. The model's digest is
`605423a7b559ce004d94ce4b4e3f50dbd0d405cd861374d03517aa8e440ad07d`; a Swift tool over the committed `LookEncoding`,
`LitLight`, `Palette`, `RadialGradient` and `GlowSetting` gives the same text digest and field counts (analyze). It
holds the constants of R1 (frame drop) and R5 (glass albedo); R2, R3 and R6 change formulas only. The lamp albedo 0.30
and the cores of pins and dots and the tint shares 0.35, 0.5 and 0.8 are not encoded (spec §Input schema).

## Refusal order

1. `tier` outside 0 … 3: `tier(…)`. Every later one is `range(field:value:)`.
2. The first non-finite number, in field order.
3. The first number outside its range, in field order; 1 … 21 for `transitionFrames` is outside.
4. `filmMin` not below `filmMax`: `filmMin`. 5. `alphaTop` not below `alphaFoot`: `alphaTop`.
6. Not five palettes: `palettes`, with the count; then, palette by palette, not five stops: `palette.<name>`, with the
   count, or the first stop with a linear red share of 0.80 or more: `palette.<name>.<stop>`, stops 0 … 4, with the
   share.
7. Not five backdrops: `backdrops`, with the count; then the first channel above 0.05, by the shared
   `firstChannel(above:prefix:)`: `backdrop.<name>.<channel>`.
8. A glow whose soft start is not above `signCap`: `glow.softStart`. A test builds it with a lower `softStartAbove`.

The shared types refuse the rest themselves, so no look can hold it: a palette stop outside 0 … 1, a glow intensity
above 1.5, a non-finite light. Beside the look: `variety.<name>` and `codes(part:)`. The model refuses 14 invalid looks
and accepts the four tiers; it has neither the counts nor the channel and `softStart` in the names.

## Swift surface: `AuroraGeodeLook.swift`

The blocks of this file and of [shaders.md](shaders.md) are the frozen names: with empty bodies they type-check on macOS
and for the iOS simulator against the scene sources of R03-G23-04 (2026-12-27; `TickBlend.windowShare` stood in as a
copy of its contract). A comment here is shortened; the file gives range, cost and determinism too.

```swift
/// Why a look, variety or part coding was refused; reason code "r3-g23.look".
public enum AuroraGeodeLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3.
    case tier(Int)
    /// The first refused field and the value found.
    case range(field: String, value: Double)
    /// A part whose codes cannot be built: "<kind> <index>".
    case codes(part: String)
    /// "r3-g23.look" for every case.
    public var reasonCode: String { get }
}
/// The curriculum palettes in encoding order.
public enum AuroraGeodePalette: String, Sendable, CaseIterable {
    case amethyst, citrine, quartz, tourmaline, obsidian
    /// The palette of a curriculum name; an unknown name is obsidian.
    public init(name: String)
    /// The place in encoding order, 0 … 4.
    public var index: Int { get }
}
/// The three checked variety values.
public struct AuroraGeodeVariety: Sendable, Equatable {
    /// 0.8 … 1.2.
    public let causticGlow: Double
    /// 0.85 … 1.15.
    public let facetSheen: Double
    /// 0.9 … 1.1.
    public let shimmerPace: Double
    /// Checked values; throws `range(field: "variety.<name>", …)`.
    public init(causticGlow: Double, facetSheen: Double, shimmerPace: Double) throws(AuroraGeodeLookError)
    /// (1, 1, 1).
    public static let neutral: AuroraGeodeVariety
    /// The entry's values; `neutral` for no entry or a missing or refused value.
    public init(entry: AuroraGeodeCurriculumEntry?)
}
/// One tier's look, checked at `init` in the refusal order above. One stored property per field.
public struct AuroraGeodeLook: Sendable, Equatable {
    /// 0 … 3.
    public let tier: Int
    /// The shared light.
    public let light: LitLight
    /// Range as in §Look values, like every number below.
    public let bedAlbedo: Double
    /// §Look values.
    public let bedCore: Double
    /// §Look values.
    public let slabTint: Double
    /// §Look values.
    public let traceCore: Double
    /// §Look values.
    public let traceWidth: Double
    /// §Look values.
    public let causticPitch: Double
    /// §Look values.
    public let causticSharp: Double
    /// §Look values.
    public let causticShare: Double
    /// §Look values.
    public let filmMin: Double
    /// §Look values.
    public let filmMax: Double
    /// §Look values.
    public let filmIndex: Double
    /// §Look values.
    public let filmShare: Double
    /// §Look values.
    public let signLevel: Double
    /// §Look values.
    public let rodLevel: Double
    /// §Look values.
    public let strayLevel: Double
    /// §Look values.
    public let badgeLevel: Double
    /// §Look values.
    public let sourceLevel: Double
    /// §Look values.
    public let beadLevel: Double
    /// §Look values.
    public let ringLevel: Double
    /// §Look values.
    public let auroraLevel: Double
    /// §Look values.
    public let alphaFoot: Double
    /// §Look values.
    public let alphaTop: Double
    /// §Look values.
    public let alphaPower: Double
    /// §Look values.
    public let strayBars: Double
    /// §Look values.
    public let barShare: Double
    /// §Look values.
    public let shimmer: Double
    /// §Look values.
    public let rhythm: Double
    /// Frames before the pace.
    public let beatPeriod: Int
    /// Frames before the pace; 0 cuts.
    public let transitionFrames: Int
    /// Five palettes of five stops in `AuroraGeodePalette` order.
    public let palettes: [Palette]
    /// Five backdrops in the same order.
    public let backdrops: [RadialGradient]
    /// nil at tier 3.
    public let glow: GlowSetting?
    /// A checked look; the parameters are the fields in encoding order. Throws the first failure in the refusal order.
    public init(tier: Int, light: LitLight, bedAlbedo: Double, bedCore: Double, slabTint: Double, traceCore: Double,
                traceWidth: Double, causticPitch: Double, causticSharp: Double, causticShare: Double, filmMin: Double,
                filmMax: Double, filmIndex: Double, filmShare: Double, signLevel: Double, rodLevel: Double,
                strayLevel: Double, badgeLevel: Double, sourceLevel: Double, beadLevel: Double, ringLevel: Double,
                auroraLevel: Double, alphaFoot: Double, alphaTop: Double, alphaPower: Double, strayBars: Double,
                barShare: Double, shimmer: Double, rhythm: Double, beatPeriod: Int, transitionFrames: Int,
                palettes: [Palette], backdrops: [RadialGradient], glow: GlowSetting?) throws(AuroraGeodeLookError)
    /// The five linear stops: bands 0, 1 and 2, light, crystal.
    public func colours(_ palette: AuroraGeodePalette) -> [SIMD3<Double>]
    /// The palette's backdrop.
    public func backdrop(_ palette: AuroraGeodePalette) -> RadialGradient
    /// 0 when transitionFrames is 0, else max(20, round(transitionFrames ÷ shimmerPace)): 22 … 27 here.
    public func stepLength(variety: AuroraGeodeVariety) -> Int
    /// round(beatPeriod ÷ shimmerPace): 218 … 267 here.
    public func beatPeriod(variety: AuroraGeodeVariety) -> Int
    /// The shared graph of `glow`; nil at tier 3.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription?
}
/// The four tiers, their encoding and digest.
public struct AuroraGeodeLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order.
    public let looks: [AuroraGeodeLook]
    /// The table of §Look values.
    public static let standard: AuroraGeodeLookTable
    /// Throws `tier` outside 0 … 3.
    public func look(tier: Int) throws(AuroraGeodeLookError) -> AuroraGeodeLook
    /// The six lines of §Canonical encoding, each with its LF.
    public func lines() -> [String]
    /// SHA-256 of the lines.
    public var digest: String { get }
    /// The governor of the shared rule over the four tiers; `budget` in seconds.
    public func governor(level: Int, budget: Double = 1.0 / 60) throws(FrameTimeGovernorError) -> FrameTimeGovernor
}
```

A test look with shimmer and rhythm 0 is made with this initialiser from a standard look's fields.

## Swift surface: `AuroraGeodePartCodes.swift`

```swift
/// What a draw call shows. The program of a kind is `AG_PROGRAM` of contracts/shaders.md, not the raw value.
public enum AuroraGeodeDrawKind: Int, Sendable, CaseIterable {
    case ground, crystal, panes, lattice, target, source, fan, marks, verdict, curtains
}
/// One curtain, mark or badge; its code is 3 · facet + band.
public struct AuroraGeodeLane: Sendable, Hashable {
    /// The facet's compass index, 0 … 7.
    public let facet: Int
    /// The band, 0 … 2.
    public let band: Int
    /// A lane of the two indices (not checked).
    public init(facet: Int, band: Int)
}

/// The part codes and the parts of a frame that the codes make.
public enum AuroraGeodePartCodes {
    /// 64.
    public static let scale: Int
    /// The runs of a coded part from its record and detail row; nil for an uncoded kind.
    public static func runs(_ part: AuroraGeodeScenePart, detailTier: Int) -> [VertexCodeRun]?
    /// The coded copy; an uncoded kind gives its mesh. Throws `codes` when the runs miss the vertex count.
    public static func coded(_ part: AuroraGeodeScenePart, detailTier: Int) throws(AuroraGeodeLookError) -> Mesh
    /// Marks and curtains of the union of two auroras, in lane order; at rest both arguments are one snapshot.
    public static func aurora(older: AuroraGeodeSceneSnapshot, newer: AuroraGeodeSceneSnapshot)
        throws(AuroraGeodeLookError) -> (marks: Mesh, curtains: Mesh, lanes: [AuroraGeodeLane])
    /// The lanes far to near for `eye` (shared `farToNear` over the curtain centres).
    public static func order(_ lanes: [AuroraGeodeLane], level: AuroraGeodeLevel, eye: Vec3) -> [AuroraGeodeLane]
    /// `curtains` with its triangles in the order of `lanes` (the result of `order`); codes and vertices stay.
    public static func ordered(_ curtains: Mesh, lanes: [AuroraGeodeLane]) -> Mesh
}
/// A step: the shared blend of older (0) and newer (1) and its three window shares.
public struct AuroraGeodeStep: Sendable, Equatable {
    /// The shared blend.
    public let blend: TickBlend
    /// nil means a cut: `length` below 20 or `frame` outside 0 … length.
    public init?(frame: Int, length: Int, undo: Bool)
    /// r = 1 − TickBlend.windowShare(p, from: 0, to: 0.25).
    public var older: Double { get }
    /// m = TickBlend.windowShare(p, from: 0.25, to: 0.75).
    public var travel: Double { get }
    /// g = TickBlend.windowShare(p, from: 0.75, to: 1).
    public var newer: Double { get }
    /// p ≥ 0.5.
    public var showsNewer: Bool { get }
    /// The one camera of play, steps and safety draws (R3); equal for every setting of `level`.
    public static func levelCamera(_ level: AuroraGeodeLevel, aspect: Double = 1) -> OrbitCamera
}
/// One light's pose. Built by the states only.
public struct AuroraGeodeLightPose: Sendable, Equatable {
    /// The drawn place.
    public let x: Double
    /// The drawn place.
    public let z: Double
    /// Of the turn of the drawn fan.
    public let cosine: Double
    /// Of the turn of the drawn fan.
    public let sine: Double
    /// Growth of its rods, 0 … 1; also the scale of its beads and the weight of its traces.
    public let growth: Double
    /// Whether the newer snapshot's fan is the one drawn.
    public let newer: Bool
}
/// What the verdict part shows.
public enum AuroraGeodeVerdictKind: Int, Sendable, CaseIterable {
    case none, ring, frame, plate
}
/// The drawn verdict. Built by the states only.
public struct AuroraGeodeVerdictState: Sendable, Equatable {
    /// `none` at share 0 and without `showsVerdict`.
    public let kind: AuroraGeodeVerdictKind
    /// The lane it names; nil for ring and none.
    public let lane: AuroraGeodeLane?
    /// 0 … 1.
    public let share: Double
    /// The centre of frame (0.70 outward) or plate (0.36); 0 for ring and none.
    public let x: Double
    /// As `x`.
    public let z: Double
}
/// Every state of FR-008 for one frame.
public struct AuroraGeodeStateUniforms: Sendable, Equatable {
    /// 8 × (x, z of the facet's curtain row at band 1, 0.36 outward; digits; 0).
    public let lanes: [Float]
    /// (r, g), the weights of the classes 1 and 2; (1, 1) at rest, where every lane has class 0.
    public let shares: [Float]
    /// One per light.
    public let poses: [AuroraGeodeLightPose]
    /// Slab: 2 light rows, 6 exit rows, 1 weight row.
    public let paths: [Float]
    /// 8 distances by compass index, 1,000 when absent.
    public let facets: [Float]
    /// Per light: the three full lengths of the drawn fan's rods and its built aim.
    public let rods: [Float]
    /// Per light: built x, z and drawn x, z.
    public let homes: [Float]
    /// The drawn verdict.
    public let verdict: AuroraGeodeVerdictState
    /// The states of a frame; `step` nil shows `newer` at rest.
    public init(older: AuroraGeodeSceneSnapshot, newer: AuroraGeodeSceneSnapshot, level: AuroraGeodeLevel,
                step: AuroraGeodeStep?, showsVerdict: Bool)
}
```

**Lanes.** A lane of facet k and band b stands at the facet's centre plus (b − 1) · 0.30 along the facet; frame and
plate have their centre in the verdict's state. Digit b (base 8) of facet k is 0 absent, else 1 + weight class (0 both
snapshots, 1 older only, 2 newer only) + 3 when matched. A target lane without a curtain has digit 0 and its badge is
dark. The weight of class 0 is 1, of class 1 `shares` r, of class 2 `shares` g. **Pose.** With turn = the shorter turn
in eighths (4 for a half turn, counter-clockwise), the older fan is turned by m · turn, the newer by (m − 1) · turn; an
unchanged light has growth 1 and turn 0. **Step length.** The blend is `TickBlend(from: 0, to: 1)`, for an undo `from:
1, to: 0`; both give the same p at mirrored frames.

**Cut instead of a step** when level fingerprint, tier or detail row differ, when N = 0, when a given length is 1 … 19,
or under Reduce Motion. The cut goes to the snapshot the step was going to: the newer one, or the older one in an undo.

**Verdict in a step.** `AuroraGeodeVerdictState` holds kind, lane and share: r of the older verdict for p < 0.5, g of
the newer one from there on, 1 at rest and when both verdicts are equal. Frame and plate scale by it. The ring keeps its
size and has the luminance 0.05 + (ringLevel · breath − 0.05) · share. At share 0 nothing is drawn and no lane is named,
so a mark is dark only while its plate is drawn.

**Dots.** Around the light's centre, height 0.84, offset o = 0.09: one (0, 0); two (−o, +o), (+o, −o); three these two
and (0, 0); four (±o, ±o), as (x, z). Pip j takes entry j. At 1,024 px ag-081 shows 41, 41 + 42 and 37 + 38 + 40 px in
separate regions (M); three dots stand about 2 px apart there.

**Camera (R3).** `AuroraGeodeStateUniforms` holds no camera. `AuroraGeodeStep.levelCamera` is
`SphereFraming.authoredCamera(centre: (0, top ÷ 2, 0), radius: hypot(bed radius, top ÷ 2), aspect: aspect)` with yaw 0
and pitch 1.0 as in the scene compiler, top = max(1.225, 0.99 + 0.10 · (lights − 1)).

## Swift surface: `AuroraGeodeShading.swift`

Every colour is linear before fit and encode, unless its comment says encoded. A function of a class without a state
takes `inputs` alone.

```swift
/// What every class reads.
public struct AuroraGeodeShadeInputs: Sendable, Equatable {
    /// The surface normal; a zero one takes the shared guard.
    public var normal: SIMD3<Double>
    /// From the surface to the eye.
    public var toViewer: SIMD3<Double>
    /// The tier's look.
    public var look: AuroraGeodeLook
    /// The level's palette.
    public var palette: AuroraGeodePalette
    /// The level's variety.
    public var variety: AuroraGeodeVariety
    /// The frame index; reduced by the beat period.
    public var beat: Int
    /// The values as given.
    public init(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: AuroraGeodeLook, palette: AuroraGeodePalette,
                variety: AuroraGeodeVariety, beat: Int)
}
/// The CPU twin and the one owner of its constants.
public enum AuroraGeodeShading {
    /// The 24 encoded constants, in this order from here to `frameDrop`.
    public static let frosted: SIMD3<Double>
    /// (0.78, 0.80, 0.85).
    public static let steel: SIMD3<Double>
    /// (0.10, 0.11, 0.13).
    public static let slate: SIMD3<Double>
    /// (1.0, 0.20, 0.15).
    public static let red: SIMD3<Double>
    /// 0.05.
    public static let bedCap: Double
    /// 0.04.
    public static let slabCap: Double
    /// 0.10.
    public static let traceCap: Double
    /// 0.15.
    public static let paneCap: Double
    /// 0.12.
    public static let pinCap: Double
    /// 0.04.
    public static let darkCap: Double
    /// 0.25; also what a glow's soft start must exceed.
    public static let signCap: Double
    /// 0.30 (R5).
    public static let glassAlbedo: Double
    /// 2.5.
    public static let rimPower: Double
    /// 0.35.
    public static let rimIntensity: Double
    /// 0.
    public static let filmEdgePower: Double
    /// 0.55.
    public static let glowThreshold: Double
    /// 0.40.
    public static let markLift: Double
    /// 0.19.
    public static let plateLift: Double
    /// 1.6.
    public static let plateScale: Double
    /// 0.84.
    public static let dotHeight: Double
    /// 0.09.
    public static let dotOffset: Double
    /// 1.25.
    public static let dotScale: Double
    /// 0.45.
    public static let stubRadius: Double
    /// 0.10 (R1).
    public static let frameDrop: Double
    /// The 24 above for `LookEncoding.constantsLine`.
    public static let constants: [LookConstant]

    /// Not encoded: 0.30, the lamp albedo of pins and dots.
    public static let lampAlbedo: Double
    /// Not encoded: 0.10.
    public static let pinCore: Double
    /// Not encoded: 0.
    public static let dotCore: Double
    /// Not encoded: 0.35, a matched curtain's share toward the light at its top.
    public static let auroraTint: Double
    /// Not encoded: 0.5, a bead's share toward its band.
    public static let beadTint: Double
    /// Not encoded: 0.8, the plate's share toward red.
    public static let plateTint: Double

    /// From the scene compiler, for the GLSL writer in the other module: 0.10; the bed's top is y ≥ this − 1e-4.
    public static let bedTop: Double
    /// From the scene compiler: 0.12, `curtainY` − `curtainHeight` ÷ 2.
    public static let curtainFoot: Double
    /// From the scene compiler: 0.90.
    public static let curtainHeight: Double
    /// From the scene compiler: 0.30 between two bands.
    public static let lanePitch: Double
    /// From the scene compiler: 0.28.
    public static let rodStart: Double
    /// From the scene compiler: 0.95, the height of pip 0.
    public static let pipBase: Double
    /// From the scene compiler: 0.10 per pip.
    public static let pipRise: Double
    /// From the scene compiler: 1.05, the built centre of a curtain mark.
    public static let markHeight: Double
    /// From the scene compiler: 0.23, the built centre of the frame.
    public static let frameHeight: Double
    /// From the scene compiler: 1.20, the built centre of the plate.
    public static let plateHeight: Double

    /// The bed; `position` picks the normal.
    public static func bed(position: SIMD3<Double>, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// The distance to the nearest facet plane.
    public static func facetDistance(x: Double, z: Double, states: AuroraGeodeStateUniforms) -> Double
    /// The largest weighted trace at a slab point and its rod colour.
    public static func trace(x: Double, z: Double, states: AuroraGeodeStateUniforms, inputs: AuroraGeodeShadeInputs)
        -> (weight: Double, colour: SIMD3<Double>)
    /// The slab under a trace of weight `trace`; 0 is the bare slab.
    public static func slab(trace: Double, colour: SIMD3<Double>, facetDistance: Double,
                            inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// The pane of facet k.
    public static func pane(facet: Int, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// A lattice pin.
    public static func pin(inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// A dot, and the mark on the plate.
    public static func dark(inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// A badge with the lit weight 0 … 1.
    public static func badge(band: Int, weight: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// A light.
    public static func source(inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// A rod at the share 0 … 1 of its path.
    public static func rod(band: Int, share: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// A rod or curtain mark.
    public static func sign(band: Int, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// A corner bead.
    public static func bead(band: Int, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// A matched curtain at the height share 0 … 1.
    public static func aurora(band: Int, height: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// A stray curtain.
    public static func stray(band: Int, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// The ring at the verdict's share.
    public static func ring(share: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// The verdict's frame.
    public static func frame(inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// The verdict's plate.
    public static func plate(inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// A curtain's encoded colour and its opacity.
    public static func curtain(band: Int, height: Double, matched: Bool, weight: Double,
                               inputs: AuroraGeodeShadeInputs) -> (colour: SIMD3<Double>, opacity: Double)
    /// One encoded curtain over an encoded background.
    public static func over(front: SIMD3<Double>, opacity: Double, back: SIMD3<Double>) -> SIMD3<Double>
    /// The backdrop at the shared radial coordinate q.
    public static func backdrop(at q: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double>
    /// `LitShading.fitted`, then `LitShading.encode`.
    public static func encoded(_ colour: SIMD3<Double>) -> SIMD3<Double>
    /// The twin of the vertex stages; `index` is the light of a source or fan, else 0.
    public static func moved(position: SIMD3<Double>, kind: AuroraGeodeDrawKind, index: Int, code: Int,
                             states: AuroraGeodeStateUniforms) -> SIMD3<Double>
}
```

- **Slab (R2)**: cap(glass + t · line · traceCore · trace colour, 0.04 + 0.06 · t · line).
- **Trace share**: s = distance along the path from the light's centre ÷ path length, 0 … 1; the same share colours the
  rod, from the vertex position before the step's shortening.
- **Pane**: film thickness filmMin + (filmMax − filmMin) · k ÷ 7; albedo 0.30 (R5).
- **Shimmer lane position**: (b + 0.5) ÷ 3.

## Expected values for the host tests (M)

| Fact | Value |
|---|---|
| targets matched, dark, stray; starts | 816, 0, 0; 473, 343, 224 |
| edits; curtains kept, beginning, ending | 311; 2,274, 469, 350 |
| most curtains in a setting, in a union | 15, 16 |
| turns by 1 or 2 eighths; half turns | 53; 19 |
| step lengths 22 … 27 | 12, 18, 24, 20, 24, 2 levels |
| least contrast, matched and dark, frame dropped | 3.49, 2.50 (over a beat 3.46, 2.50; on 390 × 844 4.08, 2.53) |
| the same, level camera | 3.50, 2.50 (over a beat 3.47, 2.50) |
| line contrast at a trace's centre, causticGlow 0.8, 1.0, 1.2 | tiers 0, 1: 1.24, 1.32, 1.40; tier 2: 1.15, 1.19, 1.24; tier 3: 1 |
| largest red share of a class colour; warning tint | 0.682; 0.611 |
| overlaps in the order study, wrong ones | 35,367, 0 |
| base light on a flat top; with the sibling key | 0.809; 0.070 |

The Swift readability test samples a badge at its top (0.14): disc and square at nine points (centre and eight at
0.072), the triangle of band 1 at the centres of its 64 equal sub-triangles (R12). An opaque
piece on the segment to the eye makes the sample 1 : 1. It uses exact tests for boxes, prisms, spheres and capsules, no
raster.
