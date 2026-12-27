// PendulumTimeglassLook — feature R03-G19-05 T-R03G1905-012, 028 (agent B) (FR-R03G1905-001 … 003, 009 … 011;
// data-model.md §TimeglassLook values; research D3, D8; contract
// specs/r03-g19-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a lit Pendulum Timeglass frame:
// the refusals, the five palettes, the curriculum variety, the checked settings of a quality tier on top of the shared
// `LitLight`, `Palette`, `RadialGradient` and `GlowSetting`, the four-tier table with its canonical encoding
// (`LookEncoding`), digest and governor, the shading classes and the GLSL program of each part kind.
//
// Refusal order of a look (research D8; the first failure wins, reason code "r3-g19.look"): the tier; the light
// (checked when it is built, `TimeglassLook.light`); a non-finite number anywhere in the field list, then the first
// number out of range; filmMin < filmMax ("filmOrder"); pulse plus rhythm ≤ 0.4 ("amplitudeSum"); beatPeriod;
// transitionFrames; five palettes of four stops; five backdrops with channels ≤ 0.05; the glow's soft start above the
// luminance cap 0.25. Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import PendulumTimeglassCore
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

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
    public var reasonCode: String { "r3-g19.look" }
}

/// The five curriculum palettes in encoding order (the order of `PendulumTimeglassCompiler.varietySpec`).
///
/// Range: five cases. Cost: O(1). Deterministic.
public enum TimeglassPalette: String, Sendable, CaseIterable {
    /// Warm brass, pale sand, violet dusk, cold night and green aurora.
    case brass, sandglass, twilight, nocturne, aurora

    /// The palette named `name`; nocturne for an unknown name. Range: any string. Cost: O(1). Deterministic.
    public init(name: String) {
        self = TimeglassPalette(rawValue: name) ?? .nocturne
    }

    /// The position in `allCases`, 0 … 4: the index of `TimeglassLook.palettes` and `backdrops`. Cost: O(1).
    var index: Int {
        switch self {
        case .brass: return 0
        case .sandglass: return 1
        case .twilight: return 2
        case .nocturne: return 3
        case .aurora: return 4
        }
    }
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
    public init(ghostGlow: Double, echoOpacity: Double, swingPace: Double) throws(TimeglassLookError) {
        let fields: [(String, Double, ClosedRange<Double>)] = [
            ("variety.ghostGlow", ghostGlow, 0.8...1.2), ("variety.echoOpacity", echoOpacity, 0.85...1.15),
            ("variety.swingPace", swingPace, 0.9...1.1),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.init(checked: ghostGlow, echoOpacity, swingPace)
    }

    /// (1, 1, 1): a level outside the curriculum. Range: one constant. Cost: O(1). Deterministic.
    public static let neutral: TimeglassVariety = TimeglassVariety(checked: 1, 1, 1)

    /// The entry's values, or `.neutral` when `entry` is nil or a value is missing or refused (never throws).
    /// Range: any entry. Cost: O(1). Deterministic.
    public init(entry: TimeglassCurriculumEntry?) {
        guard let entry, let glow = entry.variety["ghostGlow"], let opacity = entry.variety["echoOpacity"],
              let pace = entry.variety["swingPace"] else {
            self = .neutral
            return
        }
        do {
            self = try TimeglassVariety(ghostGlow: glow, echoOpacity: opacity, swingPace: pace)
        } catch {
            self = .neutral
        }
    }

    /// Values that need no check (`neutral`, or already checked). Cost: O(1).
    private init(checked ghostGlow: Double, _ echoOpacity: Double, _ swingPace: Double) {
        self.ghostGlow = ghostGlow
        self.echoOpacity = echoOpacity
        self.swingPace = swingPace
    }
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

    /// The brightest channel a backdrop may have, 0.05.
    static let backdropChannelCap: Double = 0.05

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
                glow: GlowSetting?) throws(TimeglassLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let unit: ClosedRange<Double> = 0...1
        let level: ClosedRange<Double> = 0...1.5
        let nm: ClosedRange<Double> = 100...1_000
        let a: [(String, Double, ClosedRange<Double>)] = [
            ("bedAlbedo", bedAlbedo, unit), ("brassAlbedo", brassAlbedo, unit), ("steelAlbedo", steelAlbedo, unit),
            ("bedCore", bedCore, unit), ("brassCore", brassCore, unit), ("steelCore", steelCore, unit),
            ("bobTint", bobTint, unit), ("sandTint", sandTint, unit), ("glassTint", glassTint, unit),
            ("echoShare", echoShare, unit), ("ghostLife", ghostLife, 1...24), ("ghostCurve", ghostCurve, 0.5...4),
            ("ghostFloor", ghostFloor, 0.1...0.8),
        ]
        let b: [(String, Double, ClosedRange<Double>)] = [
            ("presentLevel", presentLevel, level), ("markLevel", markLevel, level), ("ringLevel", ringLevel, level),
            ("dimLevel", dimLevel, unit), ("heldCore", heldCore, unit), ("slotGain", slotGain, 1...2),
            ("filmMin", filmMin, nm), ("filmMax", filmMax, nm), ("filmIndex", filmIndex, 1.2...2),
            ("filmShare", filmShare, unit), ("pulseLength", pulseLength, 0.05...1),
            ("pulseAmplitude", pulseAmplitude, 0...0.3), ("rhythmAmplitude", rhythmAmplitude, 0...0.1),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(a + b) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        guard filmMin < filmMax else { throw .range(field: "filmOrder", value: filmMin) }
        guard pulseAmplitude + rhythmAmplitude <= 0.4 else {
            throw .range(field: "amplitudeSum", value: pulseAmplitude + rhythmAmplitude)
        }
        guard (60...720).contains(beatPeriod) else { throw .range(field: "beatPeriod", value: Double(beatPeriod)) }
        guard transitionFrames == 0 || (16...60).contains(transitionFrames) else {
            throw .range(field: "transitionFrames", value: Double(transitionFrames))
        }
        guard palettes.count == 5 else { throw .range(field: "palettes", value: Double(palettes.count)) }
        for (index, palette) in palettes.enumerated() where palette.stops.count != 4 {
            throw .range(field: "palette.\(TimeglassPalette.allCases[index].rawValue)",
                         value: Double(palette.stops.count))
        }
        guard backdrops.count == 5 else { throw .range(field: "backdrops", value: Double(backdrops.count)) }
        for (index, gradient) in backdrops.enumerated() {
            let name: String = "backdrop.\(TimeglassPalette.allCases[index].rawValue)"
            if let refusal = gradient.firstChannel(above: Self.backdropChannelCap, prefix: name) {
                throw .range(field: refusal.field, value: refusal.value)
            }
        }
        if let glow, glow.softStart <= TimeglassShading.cap {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.bedAlbedo = bedAlbedo
        self.brassAlbedo = brassAlbedo
        self.steelAlbedo = steelAlbedo
        self.bedCore = bedCore
        self.brassCore = brassCore
        self.steelCore = steelCore
        self.bobTint = bobTint
        self.sandTint = sandTint
        self.glassTint = glassTint
        self.echoShare = echoShare
        self.ghostLife = ghostLife
        self.ghostCurve = ghostCurve
        self.ghostFloor = ghostFloor
        self.presentLevel = presentLevel
        self.markLevel = markLevel
        self.ringLevel = ringLevel
        self.dimLevel = dimLevel
        self.heldCore = heldCore
        self.slotGain = slotGain
        self.filmMin = filmMin
        self.filmMax = filmMax
        self.filmIndex = filmIndex
        self.filmShare = filmShare
        self.pulseLength = pulseLength
        self.pulseAmplitude = pulseAmplitude
        self.rhythmAmplitude = rhythmAmplitude
        self.beatPeriod = beatPeriod
        self.transitionFrames = transitionFrames
        self.palettes = palettes
        self.backdrops = backdrops
        self.glow = glow
    }

    /// The four linear colours of `palette` (stop k = pendulum k), from `Palette.linearStops`. Range: four colours.
    /// Cost: O(1). Deterministic.
    public func colours(_ palette: TimeglassPalette) -> [SIMD3<Double>] {
        palettes[palette.index].linearStops
    }

    /// The palette's backdrop. Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: TimeglassPalette) -> RadialGradient {
        backdrops[palette.index]
    }

    /// N: 0 when `transitionFrames` is 0, else round(transitionFrames ÷ swingPace), 16 … 20 for the standard table;
    /// never 1 … 15 (a scaled value below 16 is raised to 16). Cost: O(1). Deterministic.
    public func transitionLength(variety: TimeglassVariety) -> Int {
        guard transitionFrames > 0 else { return 0 }
        return max(16, Int((Double(transitionFrames) / variety.swingPace).rounded()))
    }

    /// round(beatPeriod ÷ swingPace), 218 … 267 for the standard table. Cost: O(1). Deterministic.
    public func beatPeriod(variety: TimeglassVariety) -> Int {
        Int((Double(beatPeriod) / variety.swingPace).rounded())
    }

    /// The tier's glow graph (nil at tier 3) through `GlowSetting.graph(reduceFlashing:)`; never scaled by a variety.
    /// Range: one or two passes, or nil. Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }

    /// A shared light, its refusal reported with the field "light.<field>" (`LitLight.refusal`). Range: as `LitLight`.
    /// Cost: O(1). Deterministic.
    /// - Throws: `.range(field: "light.<field>", value:)` for the shared light's first refusal.
    static func light(keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                      ambientGround: SIMD3<Double>, specularPower: Double,
                      specularIntensity: Double) throws(TimeglassLookError) -> LitLight {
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

    /// A shared glow whose soft start lies above `TimeglassShading.cap`, its refusal reported with the field
    /// "glow.<field>". Range: as `GlowSetting`. Cost: O(1). Deterministic.
    /// - Throws: `.range(field: "glow.<field>", value:)` for the shared setting's first refusal.
    static func glow(threshold: Double, knee: Double, intensity: Double, radius: Int,
                     quality: Int) throws(TimeglassLookError) -> GlowSetting {
        do {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: TimeglassShading.cap)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed()
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// The shared gradient of `palette`'s backdrop, its refusal reported with the field "backdrop.<name>.<field>"; the
    /// channel cap of 0.05 is the look's check. Range: as `RadialGradient`. Cost: O(1). Deterministic.
    /// - Throws: `.range(field: "backdrop.<name>.<field>", value:)` for the shared gradient's first refusal.
    static func backdrop(palette: TimeglassPalette, inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                         falloff: Double) throws(TimeglassLookError) -> RadialGradient {
        do {
            return try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed("backdrop.\(palette.rawValue).")
            throw .range(field: refusal.field, value: refusal.value)
        }
    }
}

/// The four tiers, their canonical encoding and digest.
///
/// Range: exactly four looks. Cost: O(1) reads. Deterministic.
public struct TimeglassLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order; the count is what the experience's `qualityTiers` declares later.
    public let looks: [TimeglassLook]

    /// The standard table (data-model.md §TimeglassLook values). Cost: built once per process. Deterministic.
    public static let standard: TimeglassLookTable = TimeglassLookTable(looks: (0...3).map { standardLook($0) })

    /// The table of `looks`; the count is not checked. Cost: O(1).
    private init(looks: [TimeglassLook]) { self.looks = looks }

    /// The look of `tier`. Range: 0 … 3. Cost: O(1). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3.
    public func look(tier: Int) throws(TimeglassLookError) -> TimeglassLook {
        guard looks.indices.contains(tier) else { throw .tier(tier) }
        return looks[tier]
    }

    /// "pt-look 1", the constants line, one line per tier (spec §Canonical encoding), each ending in one LF: 2, 31,
    /// 146, 146, 146 and 142 fields for the standard table. Cost: O(fields). Deterministic.
    public func lines() -> [String] {
        [LookEncoding.line(["pt-look", "1"]), LookEncoding.constantsLine(TimeglassShading.constants)]
            + looks.map { Self.line($0) }
    }

    /// The lines concatenated without a separator. Cost: O(fields). Deterministic.
    public func encoded() -> String { lines().joined() }

    /// SHA-256 hex of `encoded()` (`LookEncoding.digest`): 64 hexadecimal digits. Cost: O(fields). Deterministic.
    public var digest: String { LookEncoding.digest(lines()) }

    /// The governor of the shared rule over the four tiers.
    ///
    /// Range: `level` 0 … 3; `budget` in **seconds**, finite and above 0. Cost: O(1). Deterministic; not persisted.
    /// - Throws: the shared `FrameTimeGovernorError`.
    public func governor(level: Int, budget: Double = 1.0 / 60) throws -> FrameTimeGovernor {
        try FrameTimeGovernor(level: level, levelCount: looks.count, budget: budget)
    }

    /// The encoded line of one tier, in the field order of spec §Canonical encoding. Cost: O(fields).
    private static func line(_ look: TimeglassLook) -> String {
        var fields: [String] = [String(look.tier)] + look.light.encodingFields
        let numbers: [Double] = [
            look.bedAlbedo, look.brassAlbedo, look.steelAlbedo, look.bedCore, look.brassCore, look.steelCore,
            look.bobTint, look.sandTint, look.glassTint, look.echoShare, look.ghostLife, look.ghostCurve,
            look.ghostFloor, look.presentLevel, look.markLevel, look.ringLevel, look.dimLevel, look.heldCore,
            look.slotGain, look.filmMin, look.filmMax, look.filmIndex, look.filmShare, look.pulseLength,
            look.pulseAmplitude, look.rhythmAmplitude,
        ]
        for value in numbers { fields.append(LookEncoding.number(value)) }
        fields.append(String(look.beatPeriod))
        fields.append(String(look.transitionFrames))
        for palette in look.palettes {
            for stop in palette.stops { fields.append(LookEncoding.vector(stop)) }
        }
        for gradient in look.backdrops { fields += gradient.encodingFields }
        fields += GlowSetting.encodingFields(look.glow)
        return LookEncoding.line(fields)
    }

    /// The standard look of `tier` 0 … 3 (data-model.md §TimeglassLook values). Cost: O(1). Deterministic.
    private static func standardLook(_ tier: Int) -> TimeglassLook {
        let stops: [[Double]] = [
            [0.93, 0.71, 0.32, 0.36, 0.71, 0.62, 0.91, 0.89, 0.82, 0.80, 0.42, 0.30],
            [0.94, 0.78, 0.52, 0.55, 0.74, 0.90, 0.86, 0.55, 0.62, 0.62, 0.82, 0.55],
            [0.98, 0.66, 0.44, 0.60, 0.62, 0.95, 0.95, 0.86, 0.60, 0.78, 0.55, 0.88],
            [0.70, 0.80, 0.98, 0.98, 0.82, 0.50, 0.55, 0.90, 0.82, 0.92, 0.62, 0.78],
            [0.45, 0.95, 0.70, 0.62, 0.70, 1.00, 1.00, 0.80, 0.55, 0.90, 0.55, 0.85],
        ]
        let inners: [SIMD3<Double>] = [
            SIMD3(0.034, 0.024, 0.010), SIMD3(0.030, 0.024, 0.016), SIMD3(0.022, 0.014, 0.034),
            SIMD3(0.008, 0.012, 0.030), SIMD3(0.006, 0.024, 0.022),
        ]
        let films: [Double] = [0.40, 0.40, 0.25, 0], pulses: [Double] = [0.20, 0.20, 0.12, 0]
        let glows: [(Double, Int, Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do {
            let glow: GlowSetting? = tier < 3
                ? try TimeglassLook.glow(threshold: TimeglassShading.glowThreshold, knee: 0.5,
                                         intensity: glows[tier].0, radius: glows[tier].1, quality: glows[tier].2) : nil
            let light: LitLight = try TimeglassLook.light(
                keyLight: SIMD3(0.35, -0.45, 0.82), keyIntensity: 0.9, ambientSky: SIMD3(0.10, 0.11, 0.14),
                ambientGround: SIMD3(0.03, 0.03, 0.04), specularPower: 48, specularIntensity: 0.35)
            var palettes: [Palette] = [], backdrops: [RadialGradient] = []
            for (index, name) in TimeglassPalette.allCases.enumerated() {
                var colours: [SIMD3<Double>] = []
                for k in 0..<4 {
                    let s: [Double] = stops[index]
                    colours.append(SIMD3(s[3 * k], s[3 * k + 1], s[3 * k + 2]))
                }
                palettes.append(try Palette(id: name.rawValue, name: name.rawValue.capitalized, stops: colours))
                backdrops.append(try TimeglassLook.backdrop(palette: name, inner: inners[index],
                                                            outer: SIMD3(0.002, 0.002, 0.004), radius: 1,
                                                            falloff: 1.5))
            }
            return try TimeglassLook(
                tier: tier, light: light, bedAlbedo: 0.25, brassAlbedo: 0.45, steelAlbedo: 0.40, bedCore: 0.33,
                brassCore: 0.04, steelCore: 0.03, bobTint: 0.6, sandTint: 0.55, glassTint: 0.35, echoShare: 0.8,
                ghostLife: 6, ghostCurve: 1.5, ghostFloor: 0.35, presentLevel: 0.56, markLevel: 0.68, ringLevel: 0.70,
                dimLevel: 0.5, heldCore: 0.09, slotGain: 1.4, filmMin: 240, filmMax: 480, filmIndex: 1.45,
                filmShare: films[tier], pulseLength: 0.5, pulseAmplitude: pulses[tier], rhythmAmplitude: 0.05,
                beatPeriod: 240, transitionFrames: 18, palettes: palettes, backdrops: backdrops, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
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
    public init(kind: TimeglassPartKind) {
        switch kind {
        case .ground, .frame, .window: self = .machinery
        case .marks: self = .marks
        case .dial: self = .dial
        case .echoes: self = .echoes
        case .pendulum: self = .pendulum
        case .cursor: self = .cursor
        case .verdict: self = .verdict
        }
    }
}
