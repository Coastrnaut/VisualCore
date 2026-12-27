# Contract: R03-G20-05 — Time-Lock Labyrinth look (Swift declarations)

**Implemented** in `0a78e7fcc` (2026-12-27); every declaration below was compared with the sources. Reason
code of every refusal: `r3-g20.look`. The GLSL side is [shaders.md](shaders.md), the lift
[ghost-trail.md](ghost-trail.md). R1 … R7 are the rulings of plan §Rulings; the text follows their recommendations. Doc
comments belong to the contract; only bodies are left out.

- **Declarations**: `check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth` prints 292 today
  (`R03-G20-04.documented-decls`). One public declaration stands on each line with its own `///` (P5). The blocks below,
  the 51 variables of `LabyrinthLookValues` and the four protocol members of the drawing give 230, so row 38 is
  predicted to print at most 517 (O2; counted by the repository's own rule over these blocks, class line included).
  Measured on 2026-12-27: 516.
- **Internal members** named here (no `public`) are part of the contract too: the test targets reach them through
  `@testable import`.
- **Digest**: the model encodes the standard table to
  `87c5d40e197e101cc9fe39ba0d701ec245331fc945cb8ef8af324ed1d5936e64` (predicted by the model, equal in
  two host runs, pinned 2026-12-27).

## `Scene/TimeLockLabyrinthLook.swift` (agent B)

```swift
/// Why a look, variety or part coding was refused.
///
/// Range: three cases, one reason code. Cost: O(1). Deterministic.
public enum LabyrinthLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field and the value found (NaN stays NaN). Fields: a look field's own name, "filmOrder"
    /// (filmMin), "amplitudeSum", "palettes" and "backdrops" (the count found), "palette.<name>" (its stop count),
    /// "backdrop.<name>.inner.r" … ".outer.b" (a channel above 0.05), "glow.softStart", "variety.<name>"; and, only
    /// from
    /// the internal helpers below, "light.<field>", "glow.<field>" and "backdrop.<name>.<field>".
    case range(field: String, value: Double)
    /// A part whose codes cannot be built ("route 0", "door 1", "dial 2", "sentinel 0", "cursor 0").
    case codes(part: String)
    /// "r3-g20.look" for every case. Range: one constant. Cost: O(1). Deterministic.
    public var reasonCode: String { get }
}

/// The five curriculum palettes in encoding order.
///
/// Range: five cases. Cost: O(1). Deterministic.
public enum LabyrinthPalette: String, Sendable, CaseIterable {
    /// Warm brass.
    case brass
    /// Pale verdigris.
    case verdigris
    /// Ember.
    case ember
    /// Cold night; also the palette of an unknown name.
    case nocturne
    /// Green aurora.
    case aurora
    /// The palette named `name`; nocturne for an unknown name. Range: any string. Cost: O(1). Deterministic.
    public init(name: String)
}

/// The three checked variety values of a curriculum entry.
///
/// Range: values inside their ranges only. Cost: O(1). Deterministic.
public struct LabyrinthVariety: Sendable, Equatable {
    /// Factor of an open lintel's emission, 0.8 … 1.2.
    public let doorGlow: Double
    /// Factor of the fading part of the path's ghost weight, 0.85 … 1.15.
    public let trailOpacity: Double
    /// Pace of the step and the beat, 0.9 … 1.1.
    public let sweepPace: Double
    /// Checked values. Range: as the fields. Cost: O(1). Deterministic.
    /// - Throws: `.range(field: "variety.<name>", value:)`, the first non-finite value, else the first out of range.
    public init(doorGlow: Double, trailOpacity: Double, sweepPace: Double) throws(LabyrinthLookError)
    /// (1, 1, 1): a level outside the curriculum. Range: one constant. Cost: O(1). Deterministic.
    public static let neutral: LabyrinthVariety
    /// The entry's values, or `.neutral` when `entry` is nil or a value is missing or refused (never throws). Range:
    /// any entry. Cost: O(1). Deterministic.
    public init(entry: LabyrinthCurriculumEntry?)
}

/// The look of one quality tier; its values are data-model.md §LabyrinthLook values.
///
/// Range: checked at `init`. Cost: O(1) reads. Deterministic.
public struct LabyrinthLook: Sendable, Equatable {
    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// Albedo of the bed, 0 … 1.
    public let bedAlbedo: Double
    /// Albedo of the stone tiles, 0 … 1.
    public let stoneAlbedo: Double
    /// Albedo of the brass, 0 … 1.
    public let brassAlbedo: Double
    /// Albedo of the steel, 0 … 1.
    public let steelAlbedo: Double
    /// Constant lamp core of the bed, 0 … 1.
    public let bedCore: Double
    /// Constant lamp core of the tiles, 0 … 1.
    public let tileCore: Double
    /// Constant lamp core of the goal ring, 0 … 1.
    public let goalCore: Double
    /// Constant lamp core of the rails, 0 … 1.
    public let railCore: Double
    /// Constant lamp core of the brass, 0 … 1.
    public let brassCore: Double
    /// Constant lamp core of a locked hub, 0 … 1.
    public let steelCore: Double
    /// Constant lamp core of a sentinel's body, 0 … 1.
    public let bodyCore: Double
    /// Constant lamp core of the traveler, 0 … 1.
    public let travelerCore: Double
    /// Constant lamp core of the echoes, 0 … 1.
    public let echoCore: Double
    /// Constant lamp core of an open sector, 0 … 1.
    public let openCore: Double
    /// Core of every dim lamp (glyphs, free hubs, cursor, contact), 0 … 1.
    public let dimLevel: Double
    /// A walked tile's share of the traveler's light, 0 … 1.
    public let walkedTint: Double
    /// The gain of a walked tile's core, 1 … 3.
    public let walkedGain: Double
    /// The sentinel colour's share of a rail, 0 … 1.
    public let railTint: Double
    /// The sentinel colour's share of a body, 0 … 1.
    public let bodyTint: Double
    /// The door light's share of a pane's glass, 0 … 1.
    public let panelTint: Double
    /// The factor of a closed sector, 0 … 1; its cap is 0.25 times this factor (R1).
    public let closedShade: Double
    /// The gain of the slot in use, 1 … 2.
    public let slotGain: Double
    /// The factor of a pane's closed slats, 0 … 1.
    public let slatDark: Double
    /// A pane's opacity, 0.2 … 0.8.
    public let panelAlpha: Double
    /// The past echoes' tint toward the door light, 0 … 1.
    public let pastTint: Double
    /// The future echoes' tint toward clear glass, 0 … 1.
    public let futureTint: Double
    /// The lit share of a path echo over the night, 0 … 1.
    public let pathShare: Double
    /// The lit share of a sweep echo over the night, 0 … 1.
    public let sweepShare: Double
    /// The ghost fade's life, 1 … 24 ticks.
    public let ghostLife: Double
    /// The ghost fade's curve, 0.5 … 4.
    public let ghostCurve: Double
    /// The ghosts' lowest weight, 0.1 … 0.8.
    public let ghostFloor: Double
    /// The traveler's emitted luminance, 0 … 1.5.
    public let travelerLevel: Double
    /// The present echo's emitted luminance, 0 … 1.5.
    public let presentLevel: Double
    /// An open lintel's emitted luminance, 0 … 1.5.
    public let openLevel: Double
    /// The lit goal ring's emitted luminance, 0 … 1.5.
    public let goalLevel: Double
    /// An escape ring's emitted luminance, 0 … 1.5.
    public let ringLevel: Double
    /// Film thickness at a pane's foot in nm, 100 … 1,000, below `filmMax`.
    public let filmMin: Double
    /// Film thickness at a pane's top in nm, 100 … 1,000.
    public let filmMax: Double
    /// The film's refractive index, 1.2 … 2.0.
    public let filmIndex: Double
    /// The film's strength, 0 … 1.
    public let filmShare: Double
    /// The trail pulse's length as a share of the run, 0.05 … 1.
    public let pulseLength: Double
    /// The amplitude of trail and door pulse, 0 … 0.3; with the rhythm at most 0.4.
    public let pulseAmplitude: Double
    /// The amplitude of the breath, 0 … 0.1.
    public let rhythmAmplitude: Double
    /// The beat period in frames before the pace, 60 … 720.
    public let beatPeriod: Int
    /// The length of a step in frames before the pace, 0 (cut) or 16 … 60.
    public let transitionFrames: Int
    /// The eased share of a step at which a door starts to change, 0.5 … 0.9.
    public let doorHold: Double
    /// Five checked palettes of five stops in `LabyrinthPalette.allCases` order: traveler, door, sentinels 0 … 2.
    public let palettes: [Palette]
    /// Five checked backdrops in the same order; channels at most 0.05.
    public let backdrops: [RadialGradient]
    /// The tier's glow, nil at tier 3; its soft start lies above 0.25.
    public let glow: GlowSetting?
    /// A checked look of `values`, a base with named changes. Range: as the fields. Cost: O(1). Deterministic.
    /// - Throws: `LabyrinthLookError`, the first failure in research D8's order.
    public init(values: LabyrinthLookValues) throws(LabyrinthLookError)
    /// The five linear colours of `palette`. Range: five colours. Cost: O(1). Deterministic.
    public func colours(_ palette: LabyrinthPalette) -> [SIMD3<Double>]
    /// The palette's backdrop. Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: LabyrinthPalette) -> RadialGradient
    /// N: 0 when `transitionFrames` is 0, else round(transitionFrames ÷ sweepPace), 16 … 20 for the standard table;
    /// never 1 … 15 (a scaled value below 16 is raised to 16). Cost: O(1). Deterministic.
    public func transitionLength(variety: LabyrinthVariety) -> Int
    /// round(beatPeriod ÷ sweepPace), 218 … 267 for the standard table. Cost: O(1). Deterministic.
    public func beatPeriod(variety: LabyrinthVariety) -> Int
    /// The brightest channel a backdrop may have, 0.05.
    static let backdropChannelCap: Double = 0.05
    /// A shared light, its refusal reported as "light.<field>" (`LitLight.refusal`). Cost: O(1). Deterministic.
    static func light(keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                      ambientGround: SIMD3<Double>, specularPower: Double,
                      specularIntensity: Double) throws(LabyrinthLookError) -> LitLight
    /// A shared glow with its soft start above `LabyrinthShading.cap`, its refusal reported as "glow.<field>". Cost:
    /// O(1). Deterministic.
    static func glow(threshold: Double, knee: Double, intensity: Double, radius: Int,
                     quality: Int) throws(LabyrinthLookError) -> GlowSetting
    /// A shared gradient, its refusal reported as "backdrop.<name>.<field>". Cost: O(1). Deterministic.
    static func backdrop(palette: LabyrinthPalette, inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                         falloff: Double) throws(LabyrinthLookError) -> RadialGradient
}

/// The unchecked numbers of one look: every stored property of ``LabyrinthLook`` as a `var` of the same name.
///
/// Range: unchecked; ``LabyrinthLook/init(values:)`` checks. Cost: O(1). Deterministic.
public struct LabyrinthLookValues: Sendable, Equatable {
    /// The standard values of `tier`. Range: 0 … 3; another tier gives tier 3's numbers with that tier number, which
    /// the look then refuses. Cost: O(1). Deterministic.
    public init(tier: Int)
    // Then 51 lines `public var <name>: <type>`, one per stored property of `LabyrinthLook` in its order, each with the
    // `///` line of that property.
}

/// The four tiers, their canonical encoding and digest.
///
/// Range: exactly four looks. Cost: O(1) reads. Deterministic.
public struct LabyrinthLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order; the count is what the experience's `qualityTiers` declares later.
    public let looks: [LabyrinthLook]
    /// The standard table. Cost: built once per process. Deterministic.
    public static let standard: LabyrinthLookTable
    /// The look of `tier`. Range: 0 … 3. Cost: O(1). Deterministic. - Throws: `.tier(tier)` outside 0 … 3.
    public func look(tier: Int) throws(LabyrinthLookError) -> LabyrinthLook
    /// "tl-look 1", the constants line and one line per tier, each ending in one LF: 2, 27, 179, 179, 179 and 175
    /// fields for the standard table. Cost: O(fields). Deterministic.
    public func lines() -> [String]
    /// SHA-256 hex of the lines joined without a separator (`LookEncoding.digest`). Cost: O(fields). Deterministic.
    public var digest: String { get }
    /// The governor of the shared rule over the four tiers. Range: `level` 0 … 3; `budget` in **seconds**, above 0.
    /// Cost: O(1). Deterministic; not persisted. - Throws: the shared `FrameTimeGovernorError`.
    public func governor(level: Int, budget: Double = 1.0 / 60) throws -> FrameTimeGovernor
}

/// The shading class of a fragment: the 22 surface classes of SC-R03G2005-001 and the backdrop. The raw values number
/// the parity grids; the cursor draws as `hubFree`.
///
/// Range: 23 cases. Cost: O(1). Deterministic.
public enum LabyrinthPartClass: Int, Sendable, CaseIterable {
    /// The bed.
    case bed
    /// An unwalked tile.
    case tile
    /// A walked tile.
    case tileWalked
    /// The goal ring, not reached.
    case goalDim
    /// The goal ring of an escaped run.
    case goalLit
    /// A sentinel's rail.
    case rail
    /// A sentinel's badge or tag.
    case glyph
    /// Posts and dark lintels.
    case brass
    /// The lintel of an open gate.
    case lintelOpen
    /// A closed gate's pane.
    case pane
    /// An open slot of a dial.
    case sectorOpen
    /// A closed slot of a dial.
    case sectorClosed
    /// A free hub; the cursor draws as this class.
    case hubFree
    /// A locked hub.
    case hubLocked
    /// A path echo behind the present.
    case echoPast
    /// The path echo at the present.
    case echoPresent
    /// A path echo ahead of the present.
    case echoFuture
    /// A sentinel's echo.
    case sweep
    /// The traveler.
    case traveler
    /// A sentinel's body.
    case body
    /// An escape ring.
    case ring
    /// A contact frame.
    case contact
    /// The backdrop quad.
    case backdrop
}

/// The GLSL program of a part; the raw value is `TL_PROGRAM`.
///
/// Range: 0 … 9. Cost: O(1). Deterministic.
public enum LabyrinthProgram: Int, Sendable, CaseIterable {
    /// Ground and corridors.
    case board
    /// The route's tiles and the goal ring.
    case route
    /// A door without its pane.
    case door
    /// A pane, the translucent program.
    case pane
    /// A dial.
    case dial
    /// Path and sweep.
    case echoes
    /// Traveler and sentinel.
    case bodies
    /// The cursor.
    case cursor
    /// The verdict's rings or frame.
    case verdict
    /// The backdrop quad.
    case backdrop
    /// ground and corridors → board, path and sweep → echoes, traveler and sentinel → bodies; every other kind its own
    /// program (never `.pane` or `.backdrop`). Cost: O(1). Deterministic.
    public init(kind: LabyrinthPartKind)
}
```

Encoding order (R5): tier; `LitLight.encodingFields`; the 46 numbers in the order of the declaration above; the stops of
the five palettes; the five backdrops; `GlowSetting.encodingFields`. `beatPeriod` and `transitionFrames` are written as
integers. `FieldRangeCheck.firstRefusal` takes the 45 plain ranges (every number but `transitionFrames`) in that order
and reports the first non-finite field of the whole list before any out of range. The range of `transitionFrames` has a
gap (0 or 16 … 60), so it is checked right after them, then the rules between fields (P11, research D8).

`LitLight`, `RadialGradient`, `Palette` and `GlowSetting` are checked by their own initialisers. `init(values:)` gets
them ready, so it can only raise the counts, the stop counts, a channel above 0.05 and "glow.softStart". The field names
of a broken light, gradient or glow come from the three internal helpers, as in `TimeglassLook`; the standard table is
built through them and `invalidLooksAreRefused` calls them.

## `Scene/LabyrinthPartCodes.swift` (agent B)

```swift
/// The present the look is drawn at: a compiled tick and the eased share of the step after it.
///
/// Range: share 0 ..< 1. Cost: O(1). Deterministic.
public struct LabyrinthPresent: Sendable, Equatable {
    /// The tick at rest, or the lower tick of the step.
    public let tick: Int
    /// The share p of the step to `tick` + 1; exactly 0 at rest.
    public let share: Double
    /// τ = tick + share. Cost: O(1). Deterministic.
    public var tau: Double { get }
    /// At rest on `tick`. Range: any tick. Cost: O(1). Deterministic.
    public init(tick: Int)
    /// At rest on `blend.restingTick` when it has one, else (`blend.lower`, `blend.progress`). Cost: O(1).
    /// Deterministic.
    public init(blend: TickBlend)
}

/// The part codes in uv.x, the echo band rule and the split of a door.
///
/// Range: parts of a snapshot compiled from the level. Cost: O(part vertices). Deterministic.
public enum LabyrinthPartCodes {
    /// The code scale of every coded part but the route, 16. Range: one constant. Cost: O(1).
    public static let scale: Int = 16
    /// The code scale of the route, 64: at most 32 tiles and the ring. Range: one constant. Cost: O(1).
    public static let routeScale: Int = 64
    /// The runs of `part` in vertex order on the snapshot's detail row; nil for ground, path, sweep, traveler and
    /// verdict. Cost: O(pieces). Deterministic.
    /// - Throws: `.codes(part:)` when the runs do not add up to the part's vertex count.
    public static func runs(_ part: LabyrinthScenePart, snapshot: LabyrinthSceneSnapshot,
                            level: TimeLockLabyrinthLevel) throws(LabyrinthLookError) -> [VertexCodeRun]?
    /// The coded copy of `part`; nil where `runs` is nil. Cost: O(part vertices). Deterministic.
    /// - Throws: `.codes(part:)` (a `VertexCodeError` is mapped with a plain `catch`).
    public static func coded(_ part: LabyrinthScenePart, snapshot: LabyrinthSceneSnapshot,
                             level: TimeLockLabyrinthLevel) throws(LabyrinthLookError) -> Mesh?
    /// A coded door as its frame (codes 0 … 2) and its pane (code 3; nil for an open door), each through
    /// `Mesh.subMesh(triangles:)`, so both keep all vertices. Cost: O(triangles). Deterministic.
    public static func doorPieces(_ coded: Mesh) -> (frame: Mesh, pane: Mesh?)
    /// The tick of an echo vertex: `GhostTrail.tick(at: y, origin: 1.60, pitch: 0.25)`. Range: any undeformed height;
    /// −1 for no tick. Cost: O(1). Deterministic.
    public static func echoTick(y: Double) -> Int
}

/// Every state the look shows, from one or two snapshots, the level and the present only.
///
/// Range: arrays padded to the rules maxima (6 gates, 8 slots, 3 sentinels). Cost: O(records) to build. Deterministic.
public struct LabyrinthStateUniforms: Sendable, Equatable {
    /// The present the states are for.
    public let present: LabyrinthPresent
    /// The level's horizon H.
    public let horizon: Int
    /// The level's loop L.
    public let loop: Int
    /// The number of route tiles n.
    public let tileCount: Int
    /// The route indices reached at a and at b.
    public let indices: SIMD2<Int>
    /// The goal ring's lit weight: 0 unless the verdict record starts with "escaped:", else the exit weight at τ.
    public let goal: Double
    /// The shift of the traveler in x and z.
    public let travelerShift: SIMD2<Double>
    /// The shifts of sentinels 0 … 2 in x and z.
    public let sentinelShifts: [SIMD2<Double>]
    /// The cursor rail's rise, 0.25 p.
    public let rise: Double
    /// Per gate the shift (x, z) of its slot pointer: R(2π p ÷ L) · c − c, c the pointer's compiled centre relative to
    /// its dial's axis, clockwise from above; zero at rest.
    public let pointerShifts: [SIMD2<Double>]
    /// Per gate the door and dial centre (x, z).
    public let centres: [SIMD2<Double>]
    /// Per gate whether the door spans z (its step runs along x).
    public let spansZ: [Bool]
    /// Per gate the closure c, 1 closed and 0 open; the lintel's openness is 1 − c.
    public let closure: [Double]
    /// Per gate its 8 pattern flags, false past the loop.
    public let open: [[Bool]]
    /// Per gate whether it is locked.
    public let locked: [Bool]
    /// The slots a mod L and b mod L; their use weights are 1 − p and p.
    public let slots: SIMD2<Int>
    /// 0 none, 1 escaped, 2 caught, from the verdict record's prefix only.
    public let verdict: Int
    /// Per gate whether a pane stands in the lower or, during a step, in the upper snapshot. Internal: the closure
    /// cannot
    /// tell it, because it is 0 up to p = doorHold while the pane already exists.
    let panes: [Bool]
    /// The states at `present`. `upper` is the snapshot of `present.tick` + 1 and needed only during a step; without a
    /// matching one (level, patterns, tier, detail row, tick) the states rest on `lower`'s tick; the drawing never asks
    /// for that, because it cuts to the step's end tick first.
    ///
    /// Range: snapshots compiled from `level`. Cost: O(records). Deterministic.
    public init(lower: LabyrinthSceneSnapshot, upper: LabyrinthSceneSnapshot?, level: TimeLockLabyrinthLevel,
                present: LabyrinthPresent, look: LabyrinthLook)
    /// Whether gate `gate` has a pane in either snapshot (`panes`), so its pane part is in the list; false outside 0 …
    /// 5. Range: any index. Cost: O(1). Deterministic.
    public func hasPane(_ gate: Int) -> Bool
}
```

## `Scene/LabyrinthShading.swift` (agent B) — the CPU twin

```swift
/// The CPU twin of the Time-Lock Labyrinth GLSL, term by term, in Double; the one owner of the look's constants, which
/// the GLSL writer reads.
///
/// Range: any finite inputs; a zero normal takes the shared guard. Cost: O(1) per call. Deterministic.
public enum LabyrinthShading {
    /// Linear brass.
    public static let brass: SIMD3<Double>
    /// Linear steel.
    public static let steel: SIMD3<Double>
    /// Linear clear glass.
    public static let frosted: SIMD3<Double>
    /// Linear slate.
    public static let slate: SIMD3<Double>
    /// Linear warning red.
    public static let red: SIMD3<Double>
    /// Linear stone.
    public static let stone: SIMD3<Double>
    /// The albedo of every lamp and of the panes' glass, 0.30.
    public static let lampAlbedo: Double = 0.30
    /// The luminance cap of every other non-emitting class.
    public static let cap: Double = 0.25
    /// The luminance cap of the bed.
    public static let bedCap: Double = 0.07
    /// The luminance cap of a pane.
    public static let paneCap: Double = 0.20
    /// The glass rim's exponent.
    public static let rimPower: Double = 2.5
    /// The glass rim's intensity.
    public static let rimIntensity: Double = 0.35
    /// The film's edge power.
    public static let filmEdgePower: Double = 0
    /// The glow threshold of tiers 0 … 2, 0.55.
    public static let glowThreshold: Double = 0.55
    /// The pane's top, the compiler's `panelY` + `panelHeight` ÷ 2 (0.84); not encoded.
    public static let paneTop: Double
    /// The pane's width, the compiler's `panelAcross` (0.56); not encoded.
    public static let paneWidth: Double
    /// The pane's height, the compiler's `panelHeight` (0.68); not encoded.
    public static let paneHeight: Double
    /// The echo stacks' origin, the compiler's `timeBase` (1.60); not encoded.
    public static let bandOrigin: Double
    /// The echo stacks' pitch, the compiler's `tickPitch` (0.25); not encoded.
    public static let tickPitch: Double
    /// The 14 constants of spec §Canonical encoding in order (26 numbers).
    public static let constants: [LookConstant]
    /// d(p) = clamp((p − doorHold) ÷ (1 − doorHold), 0, 1). Range: any p. Cost: O(1). Deterministic.
    public static func doorShare(_ share: Double, look: LabyrinthLook) -> Double
    /// The breath 1 + rhythmAmplitude · sin(2π beat ÷ period). Range: 1 ± the amplitude. Cost: O(1). Deterministic.
    public static func breath(look: LabyrinthLook, beat: Int, period: Int) -> Double
    /// The film thickness at drawn height y, linear from `paneTop` − `paneHeight` to `paneTop` and clamped. Range:
    /// filmMin … filmMax. Cost: O(1). Deterministic.
    public static func filmThickness(y: Double, look: LabyrinthLook) -> Double
    /// Whether the slat at across coordinate x (0 … 1) of a pane with `open` flags and loop L is bright. Range: x is
    /// clamped to slot 0 … L − 1. Cost: O(1). Deterministic.
    public static func slatIsOpen(x: Double, open: [Bool], loop: Int) -> Bool
    /// The linear colour of a class before the fit (spec §Surface classes with R1). Inputs a class does not use are
    /// ignored; `.backdrop` gives `inputs.night`. Range: channels ≥ 0. Cost: O(1). Deterministic.
    public static func linear(class partClass: LabyrinthPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: LabyrinthLook, inputs: LabyrinthShadeInputs) -> SIMD3<Double>
    /// `LitShading.encode(LitShading.fitted(linear(...)))`. Range: 0 … 1. Cost: O(1). Deterministic.
    public static func color(class partClass: LabyrinthPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: LabyrinthLook, inputs: LabyrinthShadeInputs) -> SIMD3<Double>
    /// The encoded pixel of a pane over an encoded background: pane · panelAlpha + background · (1 − panelAlpha).
    /// Range: 0 … 1. Cost: O(1). Deterministic.
    public static func composite(pane: SIMD3<Double>, over background: SIMD3<Double>,
                                 look: LabyrinthLook) -> SIMD3<Double>
    /// The palette's backdrop at q, sRGB-encoded. Range: 0 … 1; any q. Cost: O(1). Deterministic.
    public static func backdrop(q: Double, look: LabyrinthLook, palette: LabyrinthPalette) -> SIMD3<Double>
    /// The class of a vertex of `kind` with `code` (echoes: at undeformed height y) under `states`; `coded` false gives
    /// the uncoded part's non-emitting class (tile, rail, brass, sectorClosed, body, hubFree). Range: any code and
    /// index. Cost: O(1). Deterministic.
    public static func partClass(kind: LabyrinthPartKind, index: Int, code: Int, y: Double,
                                 states: LabyrinthStateUniforms, coded: Bool = true) -> LabyrinthPartClass
    /// The moved position and (unnormalised) normal of a traveler, sentinel, cursor or pane vertex; nil for a pane
    /// vertex at closure 0, which is not drawn. Every other vertex, an uncoded part and a resting present return the
    /// inputs. A pointer moves by its shift, its normals unchanged (R4). Range: any vertex of a compiled part. Cost:
    /// O(1). Deterministic.
    public static func moved(kind: LabyrinthPartKind, index: Int, code: Int, position: SIMD3<Double>,
                             normal: SIMD3<Double>, states: LabyrinthStateUniforms,
                             coded: Bool = true) -> (position: SIMD3<Double>, normal: SIMD3<Double>)?
}

/// The scalar inputs of one shaded point; the defaults give a resting, neutral point off the present.
///
/// Range: the fields' own; values are not checked. Cost: O(1). Deterministic.
public struct LabyrinthShadeInputs: Sendable, Equatable {
    /// The palette's traveler light.
    public var light: SIMD3<Double>
    /// The palette's door light.
    public var door: SIMD3<Double>
    /// The sentinel's colour.
    public var stop: SIMD3<Double>
    /// The backdrop's inner colour.
    public var night: SIMD3<Double>
    /// The walked weight, 0 … 1.
    public var walked: Double
    /// The goal weight, 0 … 1.
    public var goal: Double
    /// The lintel's openness, 0 … 1.
    public var openness: Double
    /// The slot's use, 0 … 1.
    public var slotUse: Double
    /// The echo's presence, 0 … 1.
    public var presence: Double
    /// The ghost weight, 0 … 1.
    public var weight: Double
    /// The past weight, 0 … 1.
    public var past: Double
    /// The pulse's gain.
    public var pulse: Double
    /// The breath's gain.
    public var breath: Double
    /// The variety's door factor.
    public var doorGlow: Double
    /// Whether the pane's slat is bright.
    public var bright: Bool
    /// The film thickness in nm.
    public var filmThickness: Double
    /// A resting point of `palette` with the sentinel colour `stop` (2 … 4). Range: unchecked. Cost: O(1).
    /// Deterministic.
    public init(look: LabyrinthLook, palette: LabyrinthPalette, stop: Int = 2)
}
```

- `ghostWeight`, `presence` and `past` have no wrapper here: callers use `GhostTrail` directly.
- The door's direction ("the step into its cell runs along x") is private inside the compiler's `doorMesh`. `spansZ`
  repeats that one comparison; `doorsSpanAsCompiled` compares it with every door mesh's extents.

## `Experience/TimeLockLabyrinthLitDrawing.swift` (agent D, iOS)

`@MainActor public final class TimeLockLabyrinthLitDrawing: LitPartRenderScene`, `GlowLitScene` in an extension, and the
member list of Pendulum Timeglass's drawing, `patterns: LabyrinthPatterns` in place of the schedule:

```swift
/// Why a part is drawn without codes, or nil. Cost: O(1).
public private(set) var codeReason: String?
/// Why the last request was refused, or nil. Cost: O(1).
public private(set) var sceneReason: String?
/// The drawing at rest on `tick`. Cost: one snapshot. - Throws: `TimeLockLabyrinthSceneError` from the cache.
public init(level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns, tick: Int, look: LabyrinthLook,
            palette: LabyrinthPalette, variety: LabyrinthVariety,
            reduceFlashing: Bool = false) throws(TimeLockLabyrinthSceneError)
/// Cuts to `tick` of `patterns`; a refusal keeps the picture and sets `sceneReason`. Cost: at most one snapshot.
public func update(patterns: LabyrinthPatterns, tick: Int)
/// Frame `frame` of the step from `start` to `end`; cuts to `end` when the ticks are not adjacent, the frame is outside
/// 0 … N, N is 0 or 1 … 15, or Reduce Motion is on. `length` nil takes the look's N. Cost: at most one new snapshot per
/// step.
public func setTransition(from start: Int, to end: Int, frame: Int, length: Int? = nil)
/// Another tier's look. Cost: at most two snapshots.
public func setLook(_ look: LabyrinthLook)
/// The frame index of the beat. Cost: O(1).
public func setBeat(_ frameIndex: Int)
/// Reduce Motion: steps cut and the beat is held at 0. Cost: O(1).
public func setReduceMotion(_ on: Bool)
/// Reduce Flashing: halves the glow of the wrapping effect scene and adds the flash limit. Cost: O(1).
public func setReduceFlashing(_ on: Bool)
/// Releases every GPU object; the next frame rebuilds them. Cost: O(parts).
public func releaseGPU()
/// The drawing inside `EffectScene.glowWrapped`. Cost: as `init`. - Throws: what `init` throws.
public static func effectScene(level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns, tick: Int,
                               look: LabyrinthLook, palette: LabyrinthPalette, variety: LabyrinthVariety,
                               reduceFlashing: Bool) throws(TimeLockLabyrinthSceneError) -> EffectScene
/// The tier's glow (nil at tier 3). Cost: O(1).
public static func glow(of look: LabyrinthLook) -> GlowSetting?
```

The protocol members `litLifecycle`, `litContent`, `unlitDrawing()` and `drawLit(_:content:)` follow. Part keys are the
internal `LabyrinthLitKey(kind:index:piece:)`: `kind` nil is the backdrop, `piece` 1 a pane, `piece` 0 everything else.
Panes are listed in `SphereFraming.farToNear` order of their gate cells from the authored eye, the same at every tick
of a level and pattern set (model: 0 of all ticks move the bounds).

**Coded copies during a step.** `CodedPartCache` keeps one source mesh per key, and the door meshes of ticks a and a + 1
differ when a pane appears. The two doors therefore have two cache keys: `(door, k, 0)` is snapshot a's door, whose
`doorPieces` give the frame and, when it has one, the pane; `(door, k, 1)` is snapshot b's door, coded only while a step
runs and a's door has no pane, and only its pane is drawn. With one key for both, every frame of the step would
code the two meshes again.

**Test seams** (P7; internal, inside `#if DEBUG || VISUALCORE_AUTOMATION`, so no Release build holds them):

```swift
/// Draws `snapshot` in place of the resting tick's own, coded as any other; the next `update` or step replaces it.
/// Cost: one coding pass.
func useSnapshotForTesting(_ snapshot: LabyrinthSceneSnapshot)
```

- `partBuilds` and `retiredCount`, which the "uniforms only" check reads, are already members of `LitPartRenderScene`.
- A forced setup failure and a forced build failure use the shared `failSetupForTesting` and `failAfterBuildsForTesting`
  of `LitPartRenderScene`.
- Pulse and rhythm 0 are a look made from `LabyrinthLookValues(tier: 0)` with both amplitudes 0 and handed to `init`.
- "Before the glow" is the drawing itself, hosted without `effectScene`.
