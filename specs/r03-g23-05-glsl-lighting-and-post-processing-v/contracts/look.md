# Contract: R03-G23-05 — Aurora Geode look, codes, step and twin

Files: `AuroraGeodeLook.swift` (agent A), `AuroraGeodePartCodes.swift` (B), `AuroraGeodeShading.swift` (C). Everything
here is **proposed**; nothing has been compiled. Values and formulas are those of [spec.md](../spec.md) §Input schema,
§Surface classes and §Step shares; only what the spec leaves open is fixed here. (R1), (R2), (R3), (R5) and (R6) mark
points ruled at the plan step (spec §Session 2026-12-27, plan). GLSL: [shaders.md](shaders.md). Reason code of every
refusal: `r3-g23.look`. Every public declaration gets a `///` comment with range, cost and determinism.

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
| alphaFoot, alphaTop, alphaPower | 0.5 … 1, 0 … 0.4 (below alphaFoot), 1 … 4 | 0.90, 0.10, 2.5 |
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

Every line ends in one LF. Numbers use `LookEncoding`; the two integers are written as integers. The six lines hold 2,
33, 162, 162, 162 and 158 fields. The model's digest is
`346e1aa9b8345dd952058ebfc88ab03dd945f745ec4d15f7cce523bf1bb3a4b3`. It holds the constants of R1 (frame drop) and R5
(glass albedo); R2, R3 and R6 change formulas only. The lamp albedo 0.30 and the cores of pins and dots and the tint
shares 0.35, 0.5 and 0.8 are not encoded (spec §Input schema).

## Refusal order

1. `tier` outside 0 … 3. 2. The first non-finite number, in field order. 3. The first number outside its range, in field
order; 1 … 21 for `transitionFrames` is outside. 4. `filmMin` not below `filmMax`. 5. `alphaTop` not below `alphaFoot`.
6. A palette stop outside 0 … 1 or with a linear red share of 0.80 or more: `palette.<name>.<stop>`. 7. A backdrop
channel above 0.05: `backdrop.<name>`. 8. A glow soft start not above 0.25 or an intensity above 1.5: `glow`. Beside the
look: `variety.<name>` and `codes.<part>`. The model refuses 14 invalid looks and accepts the four tiers.

## Swift surface: `AuroraGeodeLook.swift`

```swift
/// Why a look, variety or part coding was refused; reason code "r3-g23.look".
public enum AuroraGeodeLookError: Error, Sendable, Equatable {
    case tier(Int)
    case range(field: String, value: Double)     // the first refused field
    case codes(part: String)
    public var reasonCode: String { get }
}
/// The curriculum palettes in encoding order; an unknown name is obsidian.
public enum AuroraGeodePalette: String, Sendable, CaseIterable {
    case amethyst, citrine, quartz, tourmaline, obsidian
    public init(name: String)
}
/// The three checked variety values; neutral (1, 1, 1) for no entry or a refused value.
public struct AuroraGeodeVariety: Sendable, Equatable {
    public let causticGlow: Double               // 0.8 … 1.2
    public let facetSheen: Double                // 0.85 … 1.15
    public let shimmerPace: Double               // 0.9 … 1.1
    public init(causticGlow: Double, facetSheen: Double, shimmerPace: Double) throws(AuroraGeodeLookError)
    public static let neutral: AuroraGeodeVariety
    public init(entry: AuroraGeodeCurriculumEntry?)
}
/// One tier's look, checked at `init` in the refusal order above.
public struct AuroraGeodeLook: Sendable, Equatable {
    public func colours(_ palette: AuroraGeodePalette) -> [SIMD3<Double>]    // five linear stops
    public func backdrop(_ palette: AuroraGeodePalette) -> RadialGradient
    /// 0 when transitionFrames is 0, else max(20, round(transitionFrames ÷ shimmerPace)): 22 … 27 here.
    public func stepLength(variety: AuroraGeodeVariety) -> Int
    public func beatPeriod(variety: AuroraGeodeVariety) -> Int               // 218 … 267 here
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription?
}
/// The four tiers, their encoding and digest.
public struct AuroraGeodeLookTable: Sendable, Equatable {
    public let looks: [AuroraGeodeLook]
    public static let standard: AuroraGeodeLookTable
    public func look(tier: Int) throws(AuroraGeodeLookError) -> AuroraGeodeLook
    public func lines() -> [String]
    public var digest: String { get }
}
```

## Swift surface: `AuroraGeodePartCodes.swift`

```swift
/// What a draw call shows; raw values equal `AG_PROGRAM` where a program exists.
public enum AuroraGeodeDrawKind: Int, Sendable, CaseIterable {
    case ground, crystal, panes, lattice, target, source, fan, marks, verdict, curtains
}
/// One curtain, mark or badge: facet k (compass index) and band b; `code` = 3k + b.
public struct AuroraGeodeLane: Sendable, Hashable { public let facet: Int; public let band: Int }

public enum AuroraGeodePartCodes {
    public static let scale: Int                                     // 64
    /// The runs (code, vertices) of a coded part from its record and detail row; nil for an uncoded kind.
    public static func runs(_ part: AuroraGeodeScenePart, detailTier: Int) -> [(code: Int, count: Int)]?
    public static func coded(_ part: AuroraGeodeScenePart, detailTier: Int) throws(AuroraGeodeLookError) -> Mesh
    /// Marks and curtains of the union of two auroras, in lane order.
    public static func aurora(older: AuroraGeodeSceneSnapshot, newer: AuroraGeodeSceneSnapshot)
        throws(AuroraGeodeLookError) -> (marks: Mesh, curtains: Mesh, lanes: [AuroraGeodeLane])
    /// The lanes far to near for `eye` (shared `farToNear` over the curtain centres).
    public static func order(_ lanes: [AuroraGeodeLane], level: AuroraGeodeLevel, eye: Vec3) -> [AuroraGeodeLane]
}
/// A step: the shared blend of older (0) and newer (1) and its three window shares.
public struct AuroraGeodeStep: Sendable, Equatable {
    public let blend: TickBlend
    /// nil means a cut: `length` below 20 or `frame` outside 0 … length.
    public init?(frame: Int, length: Int, undo: Bool)
    public var older: Double { get }                                 // r = 1 − window(p, 0, 0.25)
    public var travel: Double { get }                                // m = window(p, 0.25, 0.75)
    public var newer: Double { get }                                 // g = window(p, 0.75, 1)
    public var showsNewer: Bool { get }                              // p ≥ 0.5
    /// The one camera of play, steps and safety draws (R3); equal for every setting of `level`.
    public static func levelCamera(_ level: AuroraGeodeLevel, aspect: Double = 1) -> OrbitCamera
}
/// One light's pose: place, turn of its drawn fan, growth of its rods, and which fan is drawn.
public struct AuroraGeodeLightPose: Sendable, Equatable {
    public let x: Double, z: Double, cosine: Double, sine: Double, growth: Double, newer: Bool
}
/// Every state of FR-008 for one frame.
public struct AuroraGeodeStateUniforms: Sendable, Equatable {
    public let lanes: [Float]                                        // 8 × (centre x, centre z, digits, 0)
    public let poses: [AuroraGeodeLightPose]
    public let paths: [Float]                                        // slab: 2 light rows, 6 exit rows, 1 weight row
    public let verdict: AuroraGeodeVerdictState
    public init(older: AuroraGeodeSceneSnapshot, newer: AuroraGeodeSceneSnapshot, level: AuroraGeodeLevel,
                step: AuroraGeodeStep?, showsVerdict: Bool)
}
```

**Lane digits.** Digit b (base 8) of facet k is 0 absent, else 1 + weight class (0 both snapshots, 1 older only, 2 newer
only) + 3 when matched. A target lane without a curtain has digit 0 and its badge is dark. **Pose.** With turn = the
shorter turn in eighths (4 for a half turn, counter-clockwise), the older fan is turned by m · turn, the newer by
(m − 1) · turn; an unchanged light has growth 1 and turn 0. **Step length.** The blend is `TickBlend(from: 0, to: 1)`,
for an undo `from: 1, to: 0`; both give the same p at mirrored frames.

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

`enum AuroraGeodeShading` holds the constants and one `static func` per class: `bed`, `slab(…, trace:, colour:,
facetDistance:)`, `pane(facet:)`, `pin`, `dark`, `badge(band:weight:)`, `source`, `rod(band:share:)`, `sign(band:)`,
`bead(band:)`, `aurora(band:height:)`, `stray(band:)`, `ring(share:)`, `frame`, `plate`; `curtain(…) -> (colour,
opacity)` with the encoded colour, `over(front:opacity:back:)`, `backdrop(at:)`, `encoded(_:)`, and the vertex twin
`moved(position:kind:code:states:)`. All take the look, palette, variety and beat in one `AuroraGeodeShadeInputs` value.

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
| least contrast, matched and dark, frame dropped | 3.24, 2.43 (over a beat 3.17, 2.43; on 390 × 844 3.75, 2.41) |
| the same, level camera | 3.24, 2.43 (over a beat 3.18, 2.43; on 390 × 844 3.75, 2.41) |
| line contrast at a trace's centre, causticGlow 0.8, 1.0, 1.2 | tiers 0, 1: 1.24, 1.32, 1.40; tier 2: 1.15, 1.19, 1.24; tier 3: 1 |
| largest red share of a class colour; warning tint | 0.682; 0.611 |
| overlaps in the order study, wrong ones | 35,367, 0 |
| base light on a flat top; with the sibling key | 0.809; 0.070 |

The Swift readability test uses the same nine points (centre and eight at 0.072) at the badge's top (0.14). An opaque
piece on the segment to the eye makes the sample 1 : 1. It uses exact tests for boxes, prisms, spheres and capsules, no
raster.
