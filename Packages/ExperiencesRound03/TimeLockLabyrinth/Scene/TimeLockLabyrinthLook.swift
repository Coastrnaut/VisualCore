// TimeLockLabyrinthLook — feature R03-G20-05 T-R03G2005-015, 027, 031 (agent B) (FR-R03G2005-001 … 003, 009 … 011;
// data-model.md §LabyrinthLook values; research D3, D8; contract
// specs/r03-g20-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a lit Time-Lock Labyrinth frame:
// the refusals, the five palettes, the curriculum variety, the checked settings of a quality tier on top of the shared
// `LitLight`, `Palette`, `RadialGradient` and `GlowSetting`, the four-tier table with its canonical encoding
// (`LookEncoding`), digest and governor, the shading classes and the GLSL program of each part kind.
//
// Refusal order of a look (research D8; the first failure wins, reason code "r3-g20.look"): the tier; a non-finite
// number anywhere in the 45 plain ranges, then the first number out of range; transitionFrames, whose range has a gap;
// filmMin < filmMax ("filmOrder"); pulse plus rhythm ≤ 0.4 ("amplitudeSum"); five palettes of five stops; five
// backdrops with channels ≤ 0.05; the glow's soft start above the luminance cap 0.25. The shared light, gradients and
// glow are checked when they are built. Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import TimeLockLabyrinthCore
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a look, variety or part coding was refused.
///
/// Range: three cases, one reason code. Cost: O(1). Deterministic.
public enum LabyrinthLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field and the value found (NaN stays NaN). Fields: a look field's own name, "filmOrder"
    /// (filmMin), "amplitudeSum", "palettes" and "backdrops" (the count found), "palette.<name>" (its stop count),
    /// "backdrop.<name>.inner.r" … ".outer.b" (a channel above 0.05), "glow.softStart", "variety.<name>"; and, only
    /// from the internal helpers below, "light.<field>", "glow.<field>" and "backdrop.<name>.<field>".
    case range(field: String, value: Double)
    /// A part whose codes cannot be built ("route 0", "door 1", "dial 2", "sentinel 0", "cursor 0").
    case codes(part: String)

    /// "r3-g20.look" for every case. Range: one constant. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g20.look" }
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
    public init(name: String) {
        self = LabyrinthPalette(rawValue: name) ?? .nocturne
    }

    /// The position in `allCases`, 0 … 4: the index of `LabyrinthLook.palettes` and `backdrops`. Cost: O(1).
    var index: Int {
        switch self {
        case .brass: return 0
        case .verdigris: return 1
        case .ember: return 2
        case .nocturne: return 3
        case .aurora: return 4
        }
    }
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
    public init(doorGlow: Double, trailOpacity: Double, sweepPace: Double) throws(LabyrinthLookError) {
        let fields: [(String, Double, ClosedRange<Double>)] = [
            ("variety.doorGlow", doorGlow, 0.8...1.2), ("variety.trailOpacity", trailOpacity, 0.85...1.15),
            ("variety.sweepPace", sweepPace, 0.9...1.1),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.init(checked: doorGlow, trailOpacity, sweepPace)
    }

    /// (1, 1, 1): a level outside the curriculum. Range: one constant. Cost: O(1). Deterministic.
    public static let neutral: LabyrinthVariety = LabyrinthVariety(checked: 1, 1, 1)

    /// The entry's values, or `.neutral` when `entry` is nil or a value is missing or refused (never throws). Range:
    /// any entry. Cost: O(1). Deterministic.
    public init(entry: LabyrinthCurriculumEntry?) {
        guard let entry, let glow = entry.variety["doorGlow"], let opacity = entry.variety["trailOpacity"],
              let pace = entry.variety["sweepPace"] else {
            self = .neutral
            return
        }
        do {
            self = try LabyrinthVariety(doorGlow: glow, trailOpacity: opacity, sweepPace: pace)
        } catch {
            self = .neutral
        }
    }

    /// Values that need no check (`neutral`, or already checked). Cost: O(1).
    private init(checked doorGlow: Double, _ trailOpacity: Double, _ sweepPace: Double) {
        self.doorGlow = doorGlow
        self.trailOpacity = trailOpacity
        self.sweepPace = sweepPace
    }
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

    /// The brightest channel a backdrop may have, 0.05.
    static let backdropChannelCap: Double = 0.05

    /// A checked look of `values`, a base with named changes. Range: as the fields. Cost: O(1). Deterministic.
    /// - Throws: `LabyrinthLookError`, the first failure in research D8's order.
    public init(values: LabyrinthLookValues) throws(LabyrinthLookError) {
        guard values.tier >= 0, values.tier <= 3 else { throw .tier(values.tier) }
        if let refusal = FieldRangeCheck.firstRefusal(values.plainRanges()) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        guard values.transitionFrames == 0 || (16...60).contains(values.transitionFrames) else {
            throw .range(field: "transitionFrames", value: Double(values.transitionFrames))
        }
        guard values.filmMin < values.filmMax else { throw .range(field: "filmOrder", value: values.filmMin) }
        let swing: Double = values.pulseAmplitude + values.rhythmAmplitude
        guard swing <= 0.4 else { throw .range(field: "amplitudeSum", value: swing) }
        let names: [LabyrinthPalette] = LabyrinthPalette.allCases
        guard values.palettes.count == names.count else {
            throw .range(field: "palettes", value: Double(values.palettes.count))
        }
        for (index, palette) in values.palettes.enumerated() where palette.stops.count != 5 {
            throw .range(field: "palette.\(names[index].rawValue)", value: Double(palette.stops.count))
        }
        guard values.backdrops.count == names.count else {
            throw .range(field: "backdrops", value: Double(values.backdrops.count))
        }
        for (index, gradient) in values.backdrops.enumerated() {
            let name: String = "backdrop.\(names[index].rawValue)"
            if let refusal = gradient.firstChannel(above: Self.backdropChannelCap, prefix: name) {
                throw .range(field: refusal.field, value: refusal.value)
            }
        }
        if let glow = values.glow, glow.softStart <= LabyrinthShading.cap {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = values.tier
        self.light = values.light
        self.bedAlbedo = values.bedAlbedo
        self.stoneAlbedo = values.stoneAlbedo
        self.brassAlbedo = values.brassAlbedo
        self.steelAlbedo = values.steelAlbedo
        self.bedCore = values.bedCore
        self.tileCore = values.tileCore
        self.goalCore = values.goalCore
        self.railCore = values.railCore
        self.brassCore = values.brassCore
        self.steelCore = values.steelCore
        self.bodyCore = values.bodyCore
        self.travelerCore = values.travelerCore
        self.echoCore = values.echoCore
        self.openCore = values.openCore
        self.dimLevel = values.dimLevel
        self.walkedTint = values.walkedTint
        self.walkedGain = values.walkedGain
        self.railTint = values.railTint
        self.bodyTint = values.bodyTint
        self.panelTint = values.panelTint
        self.closedShade = values.closedShade
        self.slotGain = values.slotGain
        self.slatDark = values.slatDark
        self.panelAlpha = values.panelAlpha
        self.pastTint = values.pastTint
        self.futureTint = values.futureTint
        self.pathShare = values.pathShare
        self.sweepShare = values.sweepShare
        self.ghostLife = values.ghostLife
        self.ghostCurve = values.ghostCurve
        self.ghostFloor = values.ghostFloor
        self.travelerLevel = values.travelerLevel
        self.presentLevel = values.presentLevel
        self.openLevel = values.openLevel
        self.goalLevel = values.goalLevel
        self.ringLevel = values.ringLevel
        self.filmMin = values.filmMin
        self.filmMax = values.filmMax
        self.filmIndex = values.filmIndex
        self.filmShare = values.filmShare
        self.pulseLength = values.pulseLength
        self.pulseAmplitude = values.pulseAmplitude
        self.rhythmAmplitude = values.rhythmAmplitude
        self.beatPeriod = values.beatPeriod
        self.transitionFrames = values.transitionFrames
        self.doorHold = values.doorHold
        self.palettes = values.palettes
        self.backdrops = values.backdrops
        self.glow = values.glow
    }

    /// The five linear colours of `palette`. Range: five colours. Cost: O(1). Deterministic.
    public func colours(_ palette: LabyrinthPalette) -> [SIMD3<Double>] {
        palettes[palette.index].linearStops
    }

    /// The palette's backdrop. Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: LabyrinthPalette) -> RadialGradient {
        backdrops[palette.index]
    }

    /// N: 0 when `transitionFrames` is 0, else round(transitionFrames ÷ sweepPace), 16 … 20 for the standard table;
    /// never 1 … 15 (a scaled value below 16 is raised to 16). Cost: O(1). Deterministic.
    public func transitionLength(variety: LabyrinthVariety) -> Int {
        guard transitionFrames > 0 else { return 0 }
        return max(16, Int((Double(transitionFrames) / variety.sweepPace).rounded()))
    }

    /// round(beatPeriod ÷ sweepPace), 218 … 267 for the standard table. Cost: O(1). Deterministic.
    public func beatPeriod(variety: LabyrinthVariety) -> Int {
        Int((Double(beatPeriod) / variety.sweepPace).rounded())
    }

    /// A shared light, its refusal reported as "light.<field>" (`LitLight.refusal`). Cost: O(1). Deterministic.
    /// - Throws: `.range(field: "light.<field>", value:)` for the shared light's first refusal.
    static func light(keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                      ambientGround: SIMD3<Double>, specularPower: Double,
                      specularIntensity: Double) throws(LabyrinthLookError) -> LitLight {
        do {
            return try LitLight(keyLight: keyLight, keyIntensity: keyIntensity, ambientSky: ambientSky,
                                ambientGround: ambientGround, specularPower: specularPower,
                                specularIntensity: specularIntensity)
        } catch {
            let refusal: (field: String, value: Double) = LitLight.refusal(
                error, keyLight: keyLight, ambientSky: ambientSky, ambientGround: ambientGround)
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// A shared glow with its soft start above `LabyrinthShading.cap`, its refusal reported as "glow.<field>". Cost:
    /// O(1). Deterministic.
    /// - Throws: `.range(field: "glow.<field>", value:)` for the shared setting's first refusal.
    static func glow(threshold: Double, knee: Double, intensity: Double, radius: Int,
                     quality: Int) throws(LabyrinthLookError) -> GlowSetting {
        do {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: LabyrinthShading.cap)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed()
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// A shared gradient, its refusal reported as "backdrop.<name>.<field>"; the channel cap of 0.05 is the look's
    /// check. Cost: O(1). Deterministic.
    /// - Throws: `.range(field: "backdrop.<name>.<field>", value:)` for the shared gradient's first refusal.
    static func backdrop(palette: LabyrinthPalette, inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                         falloff: Double) throws(LabyrinthLookError) -> RadialGradient {
        do {
            return try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed("backdrop.\(palette.rawValue).")
            throw .range(field: refusal.field, value: refusal.value)
        }
    }
}

/// The unchecked numbers of one look: every stored property of ``LabyrinthLook`` as a `var` of the same name.
///
/// Range: unchecked; ``LabyrinthLook/init(values:)`` checks. Cost: O(1). Deterministic.
public struct LabyrinthLookValues: Sendable, Equatable {
    /// The quality tier, 0 (richest) … 3.
    public var tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public var light: LitLight
    /// Albedo of the bed, 0 … 1.
    public var bedAlbedo: Double
    /// Albedo of the stone tiles, 0 … 1.
    public var stoneAlbedo: Double
    /// Albedo of the brass, 0 … 1.
    public var brassAlbedo: Double
    /// Albedo of the steel, 0 … 1.
    public var steelAlbedo: Double
    /// Constant lamp core of the bed, 0 … 1.
    public var bedCore: Double
    /// Constant lamp core of the tiles, 0 … 1.
    public var tileCore: Double
    /// Constant lamp core of the goal ring, 0 … 1.
    public var goalCore: Double
    /// Constant lamp core of the rails, 0 … 1.
    public var railCore: Double
    /// Constant lamp core of the brass, 0 … 1.
    public var brassCore: Double
    /// Constant lamp core of a locked hub, 0 … 1.
    public var steelCore: Double
    /// Constant lamp core of a sentinel's body, 0 … 1.
    public var bodyCore: Double
    /// Constant lamp core of the traveler, 0 … 1.
    public var travelerCore: Double
    /// Constant lamp core of the echoes, 0 … 1.
    public var echoCore: Double
    /// Constant lamp core of an open sector, 0 … 1.
    public var openCore: Double
    /// Core of every dim lamp (glyphs, free hubs, cursor, contact), 0 … 1.
    public var dimLevel: Double
    /// A walked tile's share of the traveler's light, 0 … 1.
    public var walkedTint: Double
    /// The gain of a walked tile's core, 1 … 3.
    public var walkedGain: Double
    /// The sentinel colour's share of a rail, 0 … 1.
    public var railTint: Double
    /// The sentinel colour's share of a body, 0 … 1.
    public var bodyTint: Double
    /// The door light's share of a pane's glass, 0 … 1.
    public var panelTint: Double
    /// The factor of a closed sector, 0 … 1; its cap is 0.25 times this factor (R1).
    public var closedShade: Double
    /// The gain of the slot in use, 1 … 2.
    public var slotGain: Double
    /// The factor of a pane's closed slats, 0 … 1.
    public var slatDark: Double
    /// A pane's opacity, 0.2 … 0.8.
    public var panelAlpha: Double
    /// The past echoes' tint toward the door light, 0 … 1.
    public var pastTint: Double
    /// The future echoes' tint toward clear glass, 0 … 1.
    public var futureTint: Double
    /// The lit share of a path echo over the night, 0 … 1.
    public var pathShare: Double
    /// The lit share of a sweep echo over the night, 0 … 1.
    public var sweepShare: Double
    /// The ghost fade's life, 1 … 24 ticks.
    public var ghostLife: Double
    /// The ghost fade's curve, 0.5 … 4.
    public var ghostCurve: Double
    /// The ghosts' lowest weight, 0.1 … 0.8.
    public var ghostFloor: Double
    /// The traveler's emitted luminance, 0 … 1.5.
    public var travelerLevel: Double
    /// The present echo's emitted luminance, 0 … 1.5.
    public var presentLevel: Double
    /// An open lintel's emitted luminance, 0 … 1.5.
    public var openLevel: Double
    /// The lit goal ring's emitted luminance, 0 … 1.5.
    public var goalLevel: Double
    /// An escape ring's emitted luminance, 0 … 1.5.
    public var ringLevel: Double
    /// Film thickness at a pane's foot in nm, 100 … 1,000, below `filmMax`.
    public var filmMin: Double
    /// Film thickness at a pane's top in nm, 100 … 1,000.
    public var filmMax: Double
    /// The film's refractive index, 1.2 … 2.0.
    public var filmIndex: Double
    /// The film's strength, 0 … 1.
    public var filmShare: Double
    /// The trail pulse's length as a share of the run, 0.05 … 1.
    public var pulseLength: Double
    /// The amplitude of trail and door pulse, 0 … 0.3; with the rhythm at most 0.4.
    public var pulseAmplitude: Double
    /// The amplitude of the breath, 0 … 0.1.
    public var rhythmAmplitude: Double
    /// The beat period in frames before the pace, 60 … 720.
    public var beatPeriod: Int
    /// The length of a step in frames before the pace, 0 (cut) or 16 … 60.
    public var transitionFrames: Int
    /// The eased share of a step at which a door starts to change, 0.5 … 0.9.
    public var doorHold: Double
    /// Five checked palettes of five stops in `LabyrinthPalette.allCases` order: traveler, door, sentinels 0 … 2.
    public var palettes: [Palette]
    /// Five checked backdrops in the same order; channels at most 0.05.
    public var backdrops: [RadialGradient]
    /// The tier's glow, nil at tier 3; its soft start lies above 0.25.
    public var glow: GlowSetting?

    /// The standard values of `tier`. Range: 0 … 3; another tier gives tier 3's numbers with that tier number, which
    /// the look then refuses. Cost: O(1). Deterministic.
    public init(tier: Int) {
        let row: Int = (0...3).contains(tier) ? tier : 3
        self.tier = tier
        self.light = Self.standardLight
        self.bedAlbedo = 0.25
        self.stoneAlbedo = 0.30
        self.brassAlbedo = 0.45
        self.steelAlbedo = 0.40
        self.bedCore = 0.33
        self.tileCore = 0.12
        self.goalCore = 0.22
        self.railCore = 0.25
        self.brassCore = 0.04
        self.steelCore = 0.03
        self.bodyCore = 0.06
        self.travelerCore = 0.10
        self.echoCore = 0.30
        self.openCore = 0.22
        self.dimLevel = 0.5
        self.walkedTint = 0.4
        self.walkedGain = 1.8
        self.railTint = 0.35
        self.bodyTint = 0.2
        self.panelTint = 0.35
        self.closedShade = 0.65
        self.slotGain = 1.6
        self.slatDark = 0.4
        self.panelAlpha = 0.55
        self.pastTint = 0.35
        self.futureTint = 0.35
        self.pathShare = 0.8
        self.sweepShare = 0.55
        self.ghostLife = 8
        self.ghostCurve = 1.5
        self.ghostFloor = 0.35
        self.travelerLevel = 0.66
        self.presentLevel = 0.62
        self.openLevel = 0.74
        self.goalLevel = 0.66
        self.ringLevel = 0.70
        self.filmMin = 240
        self.filmMax = 480
        self.filmIndex = 1.45
        self.filmShare = [0.40, 0.40, 0.25, 0][row]
        self.pulseLength = 0.5
        self.pulseAmplitude = [0.20, 0.20, 0.12, 0][row]
        self.rhythmAmplitude = 0.05
        self.beatPeriod = 240
        self.transitionFrames = 18
        self.doorHold = 0.75
        self.palettes = Self.standardPalettes
        self.backdrops = Self.standardBackdrops
        self.glow = Self.standardGlow(row)
    }

    /// The 45 numbers with one plain range each, in encoding order: every number but `transitionFrames`, whose range
    /// has a gap. Cost: O(fields). Deterministic.
    func plainRanges() -> [(String, Double, ClosedRange<Double>)] {
        let unit: ClosedRange<Double> = 0...1
        let level: ClosedRange<Double> = 0...1.5
        let nm: ClosedRange<Double> = 100...1_000
        let a: [(String, Double, ClosedRange<Double>)] = [
            ("bedAlbedo", bedAlbedo, unit), ("stoneAlbedo", stoneAlbedo, unit), ("brassAlbedo", brassAlbedo, unit),
            ("steelAlbedo", steelAlbedo, unit), ("bedCore", bedCore, unit), ("tileCore", tileCore, unit),
            ("goalCore", goalCore, unit), ("railCore", railCore, unit), ("brassCore", brassCore, unit),
            ("steelCore", steelCore, unit), ("bodyCore", bodyCore, unit), ("travelerCore", travelerCore, unit),
            ("echoCore", echoCore, unit), ("openCore", openCore, unit), ("dimLevel", dimLevel, unit),
        ]
        let b: [(String, Double, ClosedRange<Double>)] = [
            ("walkedTint", walkedTint, unit), ("walkedGain", walkedGain, 1...3), ("railTint", railTint, unit),
            ("bodyTint", bodyTint, unit), ("panelTint", panelTint, unit), ("closedShade", closedShade, unit),
            ("slotGain", slotGain, 1...2), ("slatDark", slatDark, unit), ("panelAlpha", panelAlpha, 0.2...0.8),
            ("pastTint", pastTint, unit), ("futureTint", futureTint, unit), ("pathShare", pathShare, unit),
            ("sweepShare", sweepShare, unit), ("ghostLife", ghostLife, 1...24), ("ghostCurve", ghostCurve, 0.5...4),
        ]
        let c: [(String, Double, ClosedRange<Double>)] = [
            ("ghostFloor", ghostFloor, 0.1...0.8), ("travelerLevel", travelerLevel, level),
            ("presentLevel", presentLevel, level), ("openLevel", openLevel, level), ("goalLevel", goalLevel, level),
            ("ringLevel", ringLevel, level), ("filmMin", filmMin, nm), ("filmMax", filmMax, nm),
            ("filmIndex", filmIndex, 1.2...2), ("filmShare", filmShare, unit),
            ("pulseLength", pulseLength, 0.05...1), ("pulseAmplitude", pulseAmplitude, 0...0.3),
            ("rhythmAmplitude", rhythmAmplitude, 0...0.1), ("beatPeriod", Double(beatPeriod), 60...720),
            ("doorHold", doorHold, 0.5...0.9),
        ]
        return a + b + c
    }

    /// The light of the earlier looks (spec §Input schema). Cost: built once per process. Deterministic.
    private static let standardLight: LitLight = {
        do {
            return try LabyrinthLook.light(
                keyLight: SIMD3(0.35, -0.45, 0.82), keyIntensity: 0.9, ambientSky: SIMD3(0.10, 0.11, 0.14),
                ambientGround: SIMD3(0.03, 0.03, 0.04), specularPower: 48, specularIntensity: 0.35)
        } catch {
            preconditionFailure("the standard light is always valid: \(error)")
        }
    }()

    /// The five palettes: traveler, door, sentinels 0 … 2 (spec §Input schema). Cost: built once per process.
    /// Deterministic.
    private static let standardPalettes: [Palette] = {
        let stops: [[Double]] = [
            [1.00, 0.93, 0.72, 0.96, 0.70, 0.30, 0.46, 0.72, 0.80, 0.80, 0.48, 0.36, 0.66, 0.78, 0.52],
            [0.90, 1.00, 0.86, 0.40, 0.86, 0.70, 0.90, 0.66, 0.42, 0.62, 0.66, 0.92, 0.88, 0.84, 0.58],
            [1.00, 0.88, 0.66, 1.00, 0.52, 0.26, 0.50, 0.70, 0.90, 0.78, 0.56, 0.84, 0.62, 0.82, 0.62],
            [0.96, 0.95, 0.84, 0.58, 0.70, 1.00, 0.90, 0.72, 0.48, 0.52, 0.84, 0.80, 0.86, 0.60, 0.76],
            [0.94, 1.00, 0.90, 0.44, 0.95, 0.72, 0.72, 0.66, 1.00, 1.00, 0.76, 0.54, 0.90, 0.56, 0.80],
        ]
        var palettes: [Palette] = []
        do {
            for name in LabyrinthPalette.allCases {
                let s: [Double] = stops[name.index]
                var colours: [SIMD3<Double>] = []
                for k in 0..<5 { colours.append(SIMD3(s[3 * k], s[3 * k + 1], s[3 * k + 2])) }
                palettes.append(try Palette(id: name.rawValue, name: name.rawValue.capitalized, stops: colours))
            }
        } catch {
            preconditionFailure("the standard palettes are always valid: \(error)")
        }
        return palettes
    }()

    /// The five backdrops; they differ in `inner` only (spec §Input schema). Cost: built once per process.
    /// Deterministic.
    private static let standardBackdrops: [RadialGradient] = {
        let inners: [SIMD3<Double>] = [
            SIMD3(0.034, 0.024, 0.010), SIMD3(0.008, 0.026, 0.020), SIMD3(0.036, 0.016, 0.008),
            SIMD3(0.008, 0.012, 0.030), SIMD3(0.006, 0.024, 0.022),
        ]
        var backdrops: [RadialGradient] = []
        do {
            for name in LabyrinthPalette.allCases {
                backdrops.append(try LabyrinthLook.backdrop(palette: name, inner: inners[name.index],
                                                            outer: SIMD3(0.002, 0.002, 0.004), radius: 1,
                                                            falloff: 1.5))
            }
        } catch {
            preconditionFailure("the standard backdrops are always valid: \(error)")
        }
        return backdrops
    }()

    /// The glow of row 0 … 2 (half, half, quarter resolution); nil at row 3. Cost: O(1). Deterministic.
    private static func standardGlow(_ row: Int) -> GlowSetting? {
        guard row < 3 else { return nil }
        let intensities: [Double] = [1.0, 0.9, 0.8]
        let radii: [Int] = [8, 6, 4]
        do {
            return try LabyrinthLook.glow(threshold: LabyrinthShading.glowThreshold, knee: 0.5,
                                          intensity: intensities[row], radius: radii[row], quality: row < 2 ? 0 : 1)
        } catch {
            preconditionFailure("the standard glow is always valid: \(error)")
        }
    }
}

/// The four tiers, their canonical encoding and digest.
///
/// Range: exactly four looks. Cost: O(1) reads. Deterministic.
public struct LabyrinthLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order; the count is what the experience's `qualityTiers` declares later.
    public let looks: [LabyrinthLook]

    /// The standard table. Cost: built once per process. Deterministic.
    public static let standard: LabyrinthLookTable = {
        var looks: [LabyrinthLook] = []
        do {
            for tier in 0...3 { looks.append(try LabyrinthLook(values: LabyrinthLookValues(tier: tier))) }
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
        return LabyrinthLookTable(looks: looks)
    }()

    /// The table of `looks`; the count is not checked. Cost: O(1).
    private init(looks: [LabyrinthLook]) { self.looks = looks }

    /// The look of `tier`. Range: 0 … 3. Cost: O(1). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3.
    public func look(tier: Int) throws(LabyrinthLookError) -> LabyrinthLook {
        guard looks.indices.contains(tier) else { throw .tier(tier) }
        return looks[tier]
    }

    /// "tl-look 1", the constants line and one line per tier, each ending in one LF: 2, 27, 179, 179, 179 and 175
    /// fields for the standard table. Cost: O(fields). Deterministic.
    public func lines() -> [String] {
        [LookEncoding.line(["tl-look", "1"]), LookEncoding.constantsLine(LabyrinthShading.constants)]
            + looks.map { Self.line($0) }
    }

    /// SHA-256 hex of the lines joined without a separator (`LookEncoding.digest`). Cost: O(fields). Deterministic.
    public var digest: String { LookEncoding.digest(lines()) }

    /// The governor of the shared rule over the four tiers. Range: `level` 0 … 3; `budget` in **seconds**, above 0.
    /// Cost: O(1). Deterministic; not persisted.
    /// - Throws: the shared `FrameTimeGovernorError`.
    public func governor(level: Int, budget: Double = 1.0 / 60) throws -> FrameTimeGovernor {
        try FrameTimeGovernor(level: level, levelCount: looks.count, budget: budget)
    }

    /// The encoded line of one tier: tier, light, the 46 numbers, every palette's stops, every backdrop, the glow
    /// (spec §Canonical encoding, ruling R5). Cost: O(fields).
    private static func line(_ look: LabyrinthLook) -> String {
        var fields: [String] = [String(look.tier)] + look.light.encodingFields
        let numbers: [Double] = [
            look.bedAlbedo, look.stoneAlbedo, look.brassAlbedo, look.steelAlbedo, look.bedCore, look.tileCore,
            look.goalCore, look.railCore, look.brassCore, look.steelCore, look.bodyCore, look.travelerCore,
            look.echoCore, look.openCore, look.dimLevel, look.walkedTint, look.walkedGain, look.railTint,
            look.bodyTint, look.panelTint, look.closedShade, look.slotGain, look.slatDark, look.panelAlpha,
            look.pastTint, look.futureTint, look.pathShare, look.sweepShare, look.ghostLife, look.ghostCurve,
            look.ghostFloor, look.travelerLevel, look.presentLevel, look.openLevel, look.goalLevel, look.ringLevel,
            look.filmMin, look.filmMax, look.filmIndex, look.filmShare, look.pulseLength, look.pulseAmplitude,
            look.rhythmAmplitude,
        ]
        for value in numbers { fields.append(LookEncoding.number(value)) }
        fields.append(String(look.beatPeriod))
        fields.append(String(look.transitionFrames))
        fields.append(LookEncoding.number(look.doorHold))
        for palette in look.palettes {
            for stop in palette.stops { fields.append(LookEncoding.vector(stop)) }
        }
        for gradient in look.backdrops { fields += gradient.encodingFields }
        fields += GlowSetting.encodingFields(look.glow)
        return LookEncoding.line(fields)
    }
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
    public init(kind: LabyrinthPartKind) {
        switch kind {
        case .ground, .corridors: self = .board
        case .route: self = .route
        case .door: self = .door
        case .dial: self = .dial
        case .path, .sweep: self = .echoes
        case .traveler, .sentinel: self = .bodies
        case .cursor: self = .cursor
        case .verdict: self = .verdict
        }
    }
}
