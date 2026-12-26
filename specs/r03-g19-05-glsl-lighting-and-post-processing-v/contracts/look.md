# Contract: R03-G19-05 — Pendulum Timeglass look (Swift declarations)

Everything here is **proposed** (nothing is built in the repository). The four blocks were taken by script from files
that compiled at analyze (2026-12-26) in a scratch export, against the lifts `TickBlend` and `LitShading.levelled`: the
scene target on the macOS host, the experience target for the arm64 iOS simulator. Doc comments belong to the contract.
Only the bodies are left out.

- **Count**: `check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass` printed 281 declarations
  before and **430** after, 0 undocumented. The blocks hold 155 public lines; six of them have the same text as a line
  the game's scene and rules modules already have, and the script counts equal text once, so the difference is 149.
- **Digest**: the compiled table gives `79133aacc352d2eff4b1fcb7652b48272b0e4e6ab7c09d7fa02e6c39059c756d`, the model's
  value. This is a scratch result, not evidence; rows 15 … 17 are.

Reason code of every refusal: `r3-g19.look`. The GLSL side is [shaders.md](shaders.md), the lift
[tick-blend.md](tick-blend.md). A1 … A5 are the spec amendments of the same name.

## `Scene/PendulumTimeglassLook.swift` (agent B)

```swift
/// Why a look, variety or part coding was refused.
///
/// Range: three cases, one reason code. Cost: O(1). Deterministic.
public enum TimeglassLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field and the value found (NaN stays NaN). Fields: a look field's own name ("bedAlbedo", …),
    /// "light.<field>", "filmOrder" (filmMin), "amplitudeSum", "palettes" and "backdrops" (the count found),
    /// "palette.<name>" (its stop count), "backdrop.<name>.inner.r" … ".falloff", "glow.<field>", "variety.<name>".
    case range(field: String, value: Double)
    /// A part whose codes cannot be built ("marks 0", "dial 2", "pendulum 1", "cursor 0", "verdict 0").
    case codes(part: String)
    /// "r3-g19.look" for every case. Range: one constant. Cost: O(1). Deterministic.
    public var reasonCode: String { get }
}

/// The five curriculum palettes in encoding order (the order of `PendulumTimeglassCompiler.varietySpec`).
///
/// Range: five cases. Cost: O(1). Deterministic.
public enum TimeglassPalette: String, Sendable, CaseIterable {
    /// Warm brass, pale sand, violet dusk, cold night and green aurora.
    case brass, sandglass, twilight, nocturne, aurora
    /// The palette named `name`; nocturne for an unknown name. Range: any string. Cost: O(1). Deterministic.
    public init(name: String)
}

/// The three checked variety values of a curriculum entry.
///
/// Range: values inside their ranges only. Cost: O(1). Deterministic.
public struct TimeglassVariety: Sendable, Equatable {
    /// Present emission factor, 0.8 … 1.2.
    public let ghostGlow: Double
    /// Factor of the fading part of the ghost weight, 0.85 … 1.15.
    public let echoOpacity: Double
    /// Pace of the transition and the beat, 0.9 … 1.1.
    public let swingPace: Double
    /// Checked values. Range: as the fields. Cost: O(1). Deterministic.
    /// - Throws: `.range(field: "variety.<name>", value:)` for the first non-finite value, else the first value
    ///   outside its range, in the order ghostGlow, echoOpacity, swingPace.
    public init(ghostGlow: Double, echoOpacity: Double, swingPace: Double) throws(TimeglassLookError)
    /// (1, 1, 1): a level outside the curriculum. Range: one constant. Cost: O(1). Deterministic.
    public static let neutral: TimeglassVariety = TimeglassVariety(checked: 1, 1, 1)
    /// The entry's values, or `.neutral` when `entry` is nil or a value is missing or refused (never throws).
    /// Range: any entry. Cost: O(1). Deterministic.
    public init(entry: TimeglassCurriculumEntry?)
}

/// The look of one quality tier; its values are data-model.md §TimeglassLook values.
///
/// Range: checked at `init`. Cost: O(1) reads. Deterministic.
public struct TimeglassLook: Sendable, Equatable {
    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The bed's albedo, 0 … 1.
    public let bedAlbedo: Double
    /// The brass albedo of beam, rods and free sectors, 0 … 1.
    public let brassAlbedo: Double
    /// The locked bobs' steel albedo, 0 … 1.
    public let steelAlbedo: Double
    /// The bed's constant lamp core, 0 … 1.
    public let bedCore: Double
    /// The brass's constant lamp core, 0 … 1.
    public let brassCore: Double
    /// The steel's constant lamp core, 0 … 1.
    public let steelCore: Double
    /// The free bobs' glass share toward the pendulum's colour, 0 … 1.
    public let bobTint: Double
    /// The past echoes' share toward sand, 0 … 1.
    public let sandTint: Double
    /// The other echoes' share toward clear glass, 0 … 1.
    public let glassTint: Double
    /// The lit share of an echo over the night, 0 … 1.
    public let echoShare: Double
    /// The ticks after which a ghost rests at its floor, 1 … 24.
    public let ghostLife: Double
    /// The exponent of the shared fade, 0.5 … 4.
    public let ghostCurve: Double
    /// The lowest ghost weight, 0.1 … 0.8.
    public let ghostFloor: Double
    /// The present echo's emitted luminance, 0 … 1.5.
    public let presentLevel: Double
    /// A lit mark's emitted luminance, 0 … 1.5.
    public let markLevel: Double
    /// A synced ring's emitted luminance, 0 … 1.5.
    public let ringLevel: Double
    /// The core of every dim lamp (glyphs, rails, echoes, contact), 0 … 1.
    public let dimLevel: Double
    /// The held sectors' sand core, 0 … 1.
    public let heldCore: Double
    /// The gain of the slot in use, 1 … 2.
    public let slotGain: Double
    /// The film thickness at a bob's foot in nm, 100 … 1,000, below `filmMax`.
    public let filmMin: Double
    /// The film thickness at a bob's top in nm, 100 … 1,000.
    public let filmMax: Double
    /// The film's refractive index, 1.2 … 2.0.
    public let filmIndex: Double
    /// The film's strength, 0 … 1.
    public let filmShare: Double
    /// The sand pulse's length as a share of a stack, 0.05 … 1.
    public let pulseLength: Double
    /// The sand pulse's amplitude, 0 … 0.3; with the rhythm at most 0.4.
    public let pulseAmplitude: Double
    /// The present echo's breathing amplitude, 0 … 0.1.
    public let rhythmAmplitude: Double
    /// The beat period in frames before the pace, 60 … 720.
    public let beatPeriod: Int
    /// The length of a step in frames before the pace, 0 (cut) or 16 … 60.
    public let transitionFrames: Int
    /// Five checked palettes of four stops in `TimeglassPalette.allCases` order; stop k is pendulum k's colour.
    public let palettes: [Palette]
    /// Five checked backdrops in the same order; channels ≤ 0.05. The standard table's differ in `inner` only.
    public let backdrops: [RadialGradient]
    /// The tier's glow, nil at tier 3; its soft start lies above 0.25.
    public let glow: GlowSetting?
    /// A checked look; the parameters are the fields above in this order.
    ///
    /// Range: as the fields. Cost: O(1). Deterministic.
    /// - Throws: `TimeglassLookError`, the first failure in research D8's order.
    public init(tier: Int, light: LitLight, bedAlbedo: Double, brassAlbedo: Double, steelAlbedo: Double,
                bedCore: Double, brassCore: Double, steelCore: Double, bobTint: Double, sandTint: Double,
                glassTint: Double, echoShare: Double, ghostLife: Double, ghostCurve: Double, ghostFloor: Double,
                presentLevel: Double, markLevel: Double, ringLevel: Double, dimLevel: Double, heldCore: Double,
                slotGain: Double, filmMin: Double, filmMax: Double, filmIndex: Double, filmShare: Double,
                pulseLength: Double, pulseAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
                transitionFrames: Int, palettes: [Palette], backdrops: [RadialGradient],
                glow: GlowSetting?) throws(TimeglassLookError)
    /// The four linear colours of `palette` (stop k = pendulum k), from `Palette.linearStops`. Range: four colours.
    /// Cost: O(1). Deterministic.
    public func colours(_ palette: TimeglassPalette) -> [SIMD3<Double>]
    /// The palette's backdrop. Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: TimeglassPalette) -> RadialGradient
    /// N: 0 when `transitionFrames` is 0, else round(transitionFrames ÷ swingPace), 16 … 20 for the standard table;
    /// never 1 … 15 (a scaled value below 16 is raised to 16). Cost: O(1). Deterministic.
    public func transitionLength(variety: TimeglassVariety) -> Int
    /// round(beatPeriod ÷ swingPace), 218 … 267 for the standard table. Cost: O(1). Deterministic.
    public func beatPeriod(variety: TimeglassVariety) -> Int
    /// The tier's glow graph (nil at tier 3) through `GlowSetting.graph(reduceFlashing:)`; never scaled by a variety.
    /// Range: one or two passes, or nil. Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription?
}

/// The four tiers, their canonical encoding and digest.
///
/// Range: exactly four looks. Cost: O(1) reads. Deterministic.
public struct TimeglassLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order; the count is what the experience's `qualityTiers` declares later.
    public let looks: [TimeglassLook]
    /// The standard table (data-model.md §TimeglassLook values). Cost: built once per process. Deterministic.
    public static let standard: TimeglassLookTable = TimeglassLookTable(looks: (0...3).map { standardLook($0) })
    /// The look of `tier`. Range: 0 … 3. Cost: O(1). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3.
    public func look(tier: Int) throws(TimeglassLookError) -> TimeglassLook
    /// "pt-look 1", the constants line, one line per tier (spec §Canonical encoding), each ending in one LF: 2, 31,
    /// 146, 146, 146 and 142 fields for the standard table. Cost: O(fields). Deterministic.
    public func lines() -> [String]
    /// The lines concatenated without a separator. Cost: O(fields). Deterministic.
    public func encoded() -> String
    /// SHA-256 hex of `encoded()` (`LookEncoding.digest`): 64 hexadecimal digits. Cost: O(fields). Deterministic.
    public var digest: String { get }
    /// The governor of the shared rule over the four tiers.
    ///
    /// Range: `level` 0 … 3; `budget` in **seconds**, finite and above 0. Cost: O(1). Deterministic; not persisted.
    /// - Throws: the shared `FrameTimeGovernorError`.
    public func governor(level: Int, budget: Double = 1.0 / 60) throws -> FrameTimeGovernor
}

/// The shading class of a fragment: the 15 surface classes of SC-R03G1905-001 and the backdrop.
///
/// Range: 16 cases; the raw values number the parity grids. Cost: O(1). Deterministic.
public enum TimeglassPartClass: Int, Sendable, CaseIterable {
    /// The classes of spec §Classes; `rail` also draws the cursor, `glyph` the tags, unlit marks and dim rings.
    case bed, shadow, brass, steel, bob, glyph, markLit, rail, sectorHeld, sectorFree,
         echoPast, echoPresent, echoFuture, ringSynced, contact, backdrop
}

/// The GLSL program of a part; the raw value is `PT_PROGRAM`. The backdrop is drawn first.
///
/// Range: 0 … 7. Cost: O(1). Deterministic.
public enum TimeglassProgram: Int, Sendable, CaseIterable {
    /// Seven part programs, then the backdrop quad's.
    case machinery, marks, dial, echoes, pendulum, cursor, verdict, backdrop
    /// ground, frame and window → machinery; every other kind its own program (never `.backdrop`). Cost: O(1).
    /// Deterministic.
    public init(kind: TimeglassPartKind)
}
```

- Non-public: `TimeglassPalette.index` (0 … 4), the memberwise initialiser of `.neutral`, and the table's `init` and
  tier builder. The builder ends in `preconditionFailure`; the table test proves it is never reached.
- The constants are owned by `TimeglassShading`; the look file reads them for its constants line. The encoding helpers
  (`LookEncoding`, `LookConstant`, `encodingFields`, `FieldRangeCheck`) are shared.
- `FieldRangeCheck.firstRefusal` reports the first non-finite field of the whole list before any field out of range.
  The refusal test has one case with both.
- Equal outer colour, radius and falloff of the five backdrops are a property of the standard table (tested), not a
  refusal of `init`.

## `Scene/TimeglassPartCodes.swift` (agent B)

```swift
/// The present the look is drawn at: a compiled tick and the smoothed share of the step after it.
///
/// Range: share 0 ..< 1. Cost: O(1). Deterministic.
public struct TimeglassPresent: Sendable, Equatable {
    /// The tick whose snapshot is drawn (the lower tick during a transition).
    public let tick: Int
    /// The share of the step to `tick + 1`, 0 ..< 1; exactly 0 at rest.
    public let share: Double
    /// τ = tick + share. Cost: O(1). Deterministic.
    public var tau: Double { get }
    /// At rest on `tick`. Range: any tick. Cost: O(1). Deterministic.
    public init(tick: Int)
    /// The blend's present: at rest on `blend.restingTick` when it has one, else (`blend.lower`, `blend.progress`).
    /// Range: any blend. Cost: O(1). Deterministic.
    public init(blend: TickBlend)
}

/// The part codes: `VertexCode` in uv.x at scale 16, and the echo band rule.
///
/// Range: parts of a snapshot compiled from the level. Cost: O(part vertices). Deterministic.
public enum TimeglassPartCodes {
    /// The code scale: 16 (codes 0 … 8 used). Range: one constant. Cost: O(1).
    public static let scale: Int = 16
    /// The runs of `part` in vertex order on the snapshot's detail row; nil for ground, frame, window, echoes and
    /// the contact frame. Cost: O(pieces). Deterministic.
    /// - Throws: `.codes(part:)` when the runs do not add up to the part's vertex count, or a dial's records text is
    ///   not `level.loop` flags with an optional "l".
    public static func runs(_ part: TimeglassScenePart, snapshot: TimeglassSceneSnapshot,
                            level: PendulumTimeglassLevel) throws(TimeglassLookError) -> [VertexCodeRun]?
    /// The coded copy of `part`; nil where `runs` is nil. Cost: O(part vertices). Deterministic.
    /// - Throws: `.codes(part:)` (a `VertexCodeError` is mapped with a plain `catch`).
    public static func coded(_ part: TimeglassScenePart, snapshot: TimeglassSceneSnapshot,
                             level: PendulumTimeglassLevel) throws(TimeglassLookError) -> Mesh?
    /// The tick of an echo vertex: floor((0.20 − z) ÷ 0.5 + 0.5).
    ///
    /// Range: any finite undeformed z; a non-finite z or a result outside Int32 gives −1 (no tick). Cost: O(1).
    /// Deterministic.
    public static func echoTick(z: Double) -> Int
}

/// Every state the look shows, from the snapshot's records, the level and the present only.
///
/// Range: arrays padded to the rules maxima. Cost: O(records) to build. Deterministic.
public struct TimeglassStateUniforms: Sendable, Equatable {
    /// The most pendulums, 4 (`PendulumTimeglassLevel.maxPendulums`).
    public static let maxPendulums: Int = PendulumTimeglassLevel.maxPendulums
    /// The most slots of a dial, 8 (`PendulumTimeglassLevel.maxLoop`).
    public static let maxSlots: Int = PendulumTimeglassLevel.maxLoop
    /// The present the states are for.
    public let present: TimeglassPresent
    /// The level's horizon H, 1 … 120.
    public let horizon: Int
    /// The level's loop length L, 2 … 8.
    public let loop: Int
    /// The number of pendulums, 1 … 4.
    public let pendulumCount: Int
    /// Per pendulum (pivot x, reach d = X(x_k(a)) − pivot x, shift Δ_k = (X(x_k(a + 1)) − X(x_k(a))) · share, width
    /// gain g_k) (A4), padded with (0, 0, 0, 1) to 4: `u_rod`, and Δ_k the shift of shadow, bob and tag.
    public let rods: [SIMD4<Double>]
    /// The slide of the cursor rail in z, −0.5 · share.
    public let slide: Double
    /// The pointers' turn in radians, 2π · share ÷ L.
    public let turn: Double
    /// The first dial centre's x and the dials' z; dial k's centre lies at x + k.
    public let dialOrigin: SIMD2<Double>
    /// Per pendulum the 8 held flags of its dial record (false past the loop), padded to 4 × 8.
    public let held: [[Bool]]
    /// The slots in use, a mod L and (a + 1) mod L; their weights are 1 − share and share.
    public let slots: SIMD2<Int>
    /// Per pendulum the on-mark weight m(a) · (1 − share) + m(a + 1) · share, padded with 0 to 4.
    public let onMark: [Double]
    /// 0 none, 1 synced, 2 contact, from the verdict record's prefix only.
    public let verdict: Int
    /// Per pendulum whether its bob is locked (steel), padded with false to 4.
    public let locked: [Bool]
    /// The states of `snapshot` at `present`. A present whose tick is not the snapshot's, or a share at the horizon,
    /// is drawn at rest on the snapshot's tick (share 0).
    ///
    /// Range: `snapshot` compiled from `level`. Cost: O(records). Deterministic.
    public init(snapshot: TimeglassSceneSnapshot, level: PendulumTimeglassLevel, present: TimeglassPresent)
    /// max(0, 1 − |t − τ|). Range: 0 … 1. Cost: O(1). Deterministic.
    public func presence(tick: Int) -> Double
    /// clamp(τ − t, 0, 1): 1 on the past side, 0 at and after the present, linear in between (A1). Cost: O(1).
    /// Deterministic.
    public func sand(tick: Int) -> Double
}
```

- Positions come from the echo records (`TimeglassEchoRecord.positions`), x from the public
  `PendulumTimeglassSceneCompiler.lineX(_:_:)`, the dial origin from its `dialCentre`, held flags from the dial part's
  records text, marks from the level. At rest `onMark` equals the pendulum record's `onMark` (tested).
- Δ_k stands once, in `rods[k].z`. There is no list of coded parts here: the drawing codes part by part through the
  shared `CodedPartCache` and keeps a failure under that part's key.

## `Scene/TimeglassShading.swift` (agent B) — the CPU twin

```swift
/// The CPU twin of the Pendulum Timeglass GLSL (research D3, D4), term by term, in Double; the one owner of the look's
/// constants, which the GLSL writer reads.
///
/// Range: any finite inputs; a zero normal takes the shared guard. Cost: O(1) per call. Deterministic.
public enum TimeglassShading {
    /// The linear brass colour of beam, rods and free sectors.
    public static let brass: SIMD3<Double> = SIMD3<Double>(0.78, 0.56, 0.24)
    /// The linear steel colour of locked bobs and the white of the contact's tint.
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// The linear clear-glass colour of bobs, rails, cursor and future echoes.
    public static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// The linear sand colour of held sectors and past echoes.
    public static let sand: SIMD3<Double> = SIMD3<Double>(0.86, 0.66, 0.38)
    /// The linear slate colour of bed and shadows.
    public static let slate: SIMD3<Double> = SIMD3<Double>(0.10, 0.11, 0.13)
    /// The linear warning red of the contact frame.
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// The albedo of every lamp and of the bobs' glass, 0.30.
    public static let lampAlbedo: Double = 0.30
    /// The luminance cap of every non-emitting class but bed and shadow, 0.25.
    public static let cap: Double = 0.25
    /// The bed's luminance cap, 0.07.
    public static let bedCap: Double = 0.07
    /// The shadows' luminance cap, 0.02.
    public static let shadowCap: Double = 0.02
    /// The glass rim's exponent, 2.5.
    public static let rimPower: Double = 2.5
    /// The glass rim's intensity, 0.35.
    public static let rimIntensity: Double = 0.35
    /// The glow threshold of tiers 0 … 2, 0.55.
    public static let glowThreshold: Double = 0.55
    /// The film's edge power, 0: the film shows face-on.
    public static let filmEdgePower: Double = 0
    /// The pivots' height, 1.84 (the compiler's `pivotY`).
    public static let pivotHeight: Double = PendulumTimeglassSceneCompiler.pivotY
    /// The height from bob centre to pivot, 1.22, written as a literal: 1.84 − 0.62 has another last bit.
    public static let rodSpan: Double = 1.22
    /// The distance of two ticks in z, 0.5 (the compiler's `tickPitch`).
    public static let tickPitch: Double = PendulumTimeglassSceneCompiler.tickPitch
    /// The z of tick 0, 0.20 (the compiler's `pastZ`), the origin of the echo band rule.
    public static let bandOrigin: Double = PendulumTimeglassSceneCompiler.pastZ
    /// The height of a bob's foot, 0.40 (`bobY` − `bobRadius`), where the film is thinnest; not encoded.
    public static let filmFloor: Double = PendulumTimeglassSceneCompiler.bobY - PendulumTimeglassSceneCompiler.bobRadius
    /// The height of a bob, 0.44 (2 · `bobRadius`); not encoded.
    public static let filmSpan: Double = 2 * PendulumTimeglassSceneCompiler.bobRadius
    /// The 18 constants of spec §Canonical encoding in order, for `LookEncoding.constantsLine` (31 fields).
    public static let constants: [LookConstant]
    /// min(1, ghostFloor + (1 − ghostFloor) · ghostFade(age) · echoOpacity) (M3), `age` = |t − τ|.
    ///
    /// Range: ghostFloor … 1; an age the shared fade refuses (negative or non-finite) gives ghostFloor. Cost: O(1).
    /// Deterministic.
    public static func ghostWeight(age: Double, look: TimeglassLook, variety: TimeglassVariety) -> Double
    /// The sand pulse's gain: `TravellingWave.gain(core: 1, wave: pulseAmplitude · sand, length: pulseLength,
    /// rhythm: 0, position: t ÷ max(H, 1), beat:, period:)` (A2), the beat reduced first as the GPU receives it.
    ///
    /// Range: 1 ± pulseAmplitude. Cost: O(1). Deterministic.
    public static func pulse(tick: Int, horizon: Int, sand: Double, look: TimeglassLook, beat: Int,
                             period: Int) -> Double
    /// The breath of a present echo: the same gain with wave 0 and rhythm `rhythmAmplitude`. Range: 1 ±
    /// rhythmAmplitude. Cost: O(1). Deterministic.
    public static func breath(look: TimeglassLook, beat: Int, period: Int) -> Double
    /// `colour` at luminance `level`: `LitShading.levelled(colour, luminance: level)` (R03-G17-05).
    ///
    /// Range: channels ≥ 0; zero for a black colour. Cost: O(1). Deterministic.
    public static func emission(_ colour: SIMD3<Double>, level: Double) -> SIMD3<Double>
    /// The film thickness at bob height y: filmMin + (filmMax − filmMin) · clamp((y − filmFloor) ÷ filmSpan, 0, 1)
    /// (A5).
    ///
    /// Range: filmMin … filmMax; a non-finite y counts as the foot. Cost: O(1). Deterministic.
    public static func filmThickness(y: Double, look: TimeglassLook) -> Double
    /// The linear colour of a class before the fit (spec §Classes). Inputs a class does not use are ignored;
    /// `.backdrop` gives `inputs.night`.
    ///
    /// Range: channels ≥ 0; a capped class at or below its cap. Cost: O(1). Deterministic.
    public static func linear(class partClass: TimeglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: TimeglassLook, inputs: TimeglassShadeInputs) -> SIMD3<Double>
    /// `LitShading.encode(LitShading.fitted(linear(...)))`. Range: each channel sRGB 0 … 1. Cost: O(1).
    /// Deterministic.
    public static func color(class partClass: TimeglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: TimeglassLook, inputs: TimeglassShadeInputs) -> SIMD3<Double>
    /// The palette's linear backdrop at q: `RadialGradient.color(at:)`. Range: channels ≤ 0.05; any q. Cost: O(1).
    /// Deterministic.
    public static func backdropLinear(q: Double, look: TimeglassLook, palette: TimeglassPalette) -> SIMD3<Double>
    /// The palette's backdrop at q, sRGB-encoded. Range: each channel 0 … 1; any q. Cost: O(1). Deterministic.
    public static func backdrop(q: Double, look: TimeglassLook, palette: TimeglassPalette) -> SIMD3<Double>
    /// The class of a vertex of `kind` with `code` (echoes: at undeformed height z) under `states`. `coded` false is
    /// the uncoded part: marks and rings `.glyph` (of pendulum 0's colour), dial `.sectorFree`, pendulum `.brass`,
    /// cursor `.rail`; a code past its runs takes the same class.
    ///
    /// Range: any code and index. Cost: O(1). Deterministic.
    public static func partClass(kind: TimeglassPartKind, index: Int, code: Int, z: Double,
                                 states: TimeglassStateUniforms, coded: Bool = true) -> TimeglassPartClass
    /// The deformed position and (unnormalised) normal of a pendulum or cursor vertex; every other kind, an uncoded
    /// part (`coded` false) and a resting present return the inputs unchanged.
    ///
    /// Range: any vertex of a compiled part. Every rod vertex keeps its undeformed distance from the rod's axis (A4).
    /// Cost: O(1). Deterministic.
    public static func deformed(kind: TimeglassPartKind, index: Int, code: Int, position: SIMD3<Double>,
                                normal: SIMD3<Double>, states: TimeglassStateUniforms,
                                coded: Bool = true) -> (position: SIMD3<Double>, normal: SIMD3<Double>)
}

/// The scalar inputs of one shaded point; the defaults of `init` give a resting, neutral point off the present.
///
/// Range: the fields' own; values are not checked. Cost: O(1). Deterministic.
public struct TimeglassShadeInputs: Sendable, Equatable {
    /// The pendulum's linear colour.
    public var colour: SIMD3<Double>
    /// The backdrop's inner colour, toward which echoes fade.
    public var night: SIMD3<Double>
    /// The ghost weight, 0 … 1.
    public var weight: Double
    /// The sand weight, 0 … 1.
    public var sand: Double
    /// The echo's presence, 0 … 1.
    public var presence: Double
    /// The mark's on-mark weight, 0 … 1.
    public var onMark: Double
    /// The slot-in-use weight, 0 … 1; the drawn gain is 1 + (slotGain − 1) · slotUse.
    public var slotUse: Double
    /// The sand pulse's gain.
    public var pulse: Double
    /// The present echo's breathing gain.
    public var breath: Double
    /// The variety's present emission factor.
    public var ghostGlow: Double
    /// The film thickness at the point in nm.
    public var filmThickness: Double
    /// A point's inputs. Range: unchecked. Cost: O(1). Deterministic.
    public init(colour: SIMD3<Double>, night: SIMD3<Double> = .zero, weight: Double = 1, sand: Double = 0,
                presence: Double = 0, onMark: Double = 0, slotUse: Double = 0, pulse: Double = 1, breath: Double = 1,
                ghostGlow: Double = 1, filmThickness: Double = 360)
}
```

Class formulas are spec §Classes; the deformation is research D4. `echoPast`, `echoPresent` and `echoFuture` share one
formula and differ by `sand` and `presence` only. Every albedo · base + core sum goes through `LitShading.lamp`, the
brass too (`specular: .zero`, then + brass · spec), so row `pt-no-lamp-copy` can pass.

## `Experience/PendulumTimeglassLitDrawing.swift` (agent D, iOS)

```swift
/// Draws a Pendulum Timeglass snapshot lit (backdrop, seven part programs, the shared glow), on the main actor; falls
/// back to the flat drawing of R03-G19-04 when a program or buffer cannot be built.
///
/// Range: one level per drawing. Cost per frame: one draw per part plus the backdrop. Deterministic: equal inputs and
/// size give equal pixels on one runtime.
@MainActor
public final class PendulumTimeglassLitDrawing: LitPartRenderScene {
    /// The parts drawn uncoded and why, as "codes: <kind> <index>: <error>; …" in part order; nil when every part is
    /// coded. Cost: O(1).
    public private(set) var codeReason: String?
    /// Why the last request kept the previous picture (the cache refused it); nil otherwise. Cost: O(1).
    public private(set) var sceneReason: String?
    /// A drawing at rest on `tick`; the snapshot is compiled and coded now, GPU work starts at the host's `setup`.
    ///
    /// Range: a board of the level and a tick 0 … horizon. Cost: one scene compile. Deterministic.
    /// - Throws: the cache's `PendulumTimeglassSceneError` for a refused first snapshot.
    public init(level: PendulumTimeglassLevel, schedule: TimeglassSchedule, tick: Int, look: TimeglassLook,
                palette: TimeglassPalette, variety: TimeglassVariety,
                reduceFlashing: Bool = false) throws(PendulumTimeglassSceneError)
    /// Another schedule or tick, at rest (a cut). A refusal sets `sceneReason` and keeps the picture. No GL call.
    /// Range: any. Cost: one cached snapshot. Deterministic.
    public func update(schedule: TimeglassSchedule, tick: Int)
    /// Frame `frame` of `length` of the step between adjacent ticks; `length` nil takes the look's length for the
    /// variety. Non-adjacent ticks, a bad frame, length 0 or Reduce Motion cut to `end`. Within a step only uniforms
    /// change. No GL call. Range: any. Cost: O(records). Deterministic.
    public func setTransition(from start: Int, to end: Int, frame: Int, length: Int? = nil)
    /// Replaces the look (a governor step); a new tier asks the cache for its detail row. No GL call. Range: any
    /// checked look. Cost: O(1) or one cached snapshot. Deterministic.
    public func setLook(_ look: TimeglassLook)
    /// The frame index of the next frame, reduced modulo the variety's beat period when drawn. A uniform only. Range:
    /// any integer. Cost: O(1). Deterministic.
    public func setBeat(_ frameIndex: Int)
    /// While on, the drawn beat is 0 and a step is cut to its requested end at once. Range: either value. Cost: O(1)
    /// or one cached snapshot. Deterministic.
    public func setReduceMotion(_ on: Bool)
    /// Records the wrapping effect scene's Reduce Flashing: its glow intensity is halved and the shared flash limit
    /// appended. The beat keeps running; the drawing's own pixels do not depend on it. Range: either value. Cost: O(1).
    /// Deterministic.
    public func setReduceFlashing(_ on: Bool)
    /// Releases every GPU object of the drawing and its fallback; the next frame rebuilds from CPU state. Idempotent.
    /// Cost: O(parts). Deterministic.
    public func releaseGPU()
    /// The shared lit lifecycle (`LitPartRenderScene`). Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<PendulumTimeglassGeometryDrawing> { get }
    /// What a lit frame draws (`LitPartRenderScene`): the snapshot of the lower tick. Cost: O(1).
    public var litContent: TimeglassSceneSnapshot? { get }
    /// The flat drawing of the same snapshot, undeformed, for the lifecycle's fallback. Cost: O(parts). Deterministic.
    public func unlitDrawing() -> PendulumTimeglassGeometryDrawing?
    /// Draws the backdrop and every part in the program order; called by the shared lifecycle. Cost: one draw per part
    /// plus the backdrop. Deterministic.
    /// - Throws: what the shared drawing throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: TimeglassSceneSnapshot) throws
    /// The drawing inside a glow-wrapping effect scene (`EffectScene.glowWrapped` with `glow(of:)`). Range: as `init`.
    /// Cost: as `init`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: PendulumTimeglassLevel, schedule: TimeglassSchedule, tick: Int,
                                   look: TimeglassLook, palette: TimeglassPalette, variety: TimeglassVariety,
                                   reduceFlashing: Bool) throws(PendulumTimeglassSceneError) -> EffectScene
}

extension PendulumTimeglassLitDrawing: GlowLitScene {
    /// The tier's glow (nil at tier 3), never scaled by a variety. Range: any look. Cost: O(1). Deterministic.
    public static func glow(of look: TimeglassLook) -> GlowSetting?
}
```

- `update` while Reduce Motion is on, and `setReduceMotion(true)` during a transition, cut to the requested end tick.
- A look that is out of range never reaches the drawing: `TimeglassLook.init` throws and the caller keeps its last look.
- Internal: `TimeglassLitKey` (kind, nil for the backdrop, and index), `nonisolated static func code(_:snapshot:level:)`
  (plain `catch`, never `catch let e as T`), the set of uncoded keys, `drawnBeat()`, and the seam
  `useSnapshotForTesting(_:)` inside `#if DEBUG || VISUALCORE_AUTOMATION`. `failSetupForTesting` and
  `failAfterBuildsForTesting` come from the shared extension of `LitPartRenderScene`.
- Each part's draw writes that part's own states. A part whose key is in the uncoded set gets count 0, L = −1 or coded
  flag 0 in its own draw, so one refused part never dims another.
- The fallback draws the snapshot of the lower tick undeformed.

## Guarantees

- Deterministic: τ, the beat and the records are the only inputs; Reduce Motion holds beat 0 and cuts.
- Forward frame i and backward frame N − i hand equal `TimeglassPresent` values to the same code path: byte-equal
  frames on one runtime.
- Drawing never changes `PendulumTimeglassPlay.fingerprint`.
- No GPU object survives `releaseGPU()`; a context loss rebuilds everything from CPU state.
- `TimeglassLookTable.standard.looks.count == TimeglassSceneDetail.table.count` (4) is a host test now; the experience
  core that a later gate adds declares the same number as `qualityTiers`, with its own test.
