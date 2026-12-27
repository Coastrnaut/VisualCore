// PhaseGardenLook — feature R03-G21-05 T-R03G2105-008, 020, 024 (agent A) (FR-R03G2105-001 … 003, 010, 011;
// data-model.md §Entities; research D7; contract
// specs/r03-g21-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a lit Phase Garden frame: the
// refusals, the five palettes, the curriculum variety, the checked settings of a quality tier on top of the shared
// `LitLight`, `Palette`, `RadialGradient` and `GlowSetting`, and the four-tier table with its canonical encoding
// (`LookEncoding`), digest and governor.
//
// Refusal order of a look (the first failure wins, reason code "r3-g21.look"): the tier; the first non-finite number;
// the first number outside its range in table order, without transitionFrames; transitionFrames (0 or 16 … 60);
// filmMin < filmMax; budShade < petalFloor; pulse plus rhythm ≤ 0.4; the palettes; the backdrops' channels ≤ 0.05; the
// glow's soft start above the cap 0.25. One list, `BloomLook.fields`, serves the range check and the encoding.
// Nothing here reads time, randomness, GPU state or UIKit.
import PhaseGardenCore
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a look, variety or part coding was refused.
///
/// Range: three cases, one reason code. Cost: O(1). Deterministic.
public enum BloomLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field and the value found (NaN stays NaN). Fields: a look field's own name ("bedAlbedo", …),
    /// "palettes" and "backdrops" (the count found), "palette.<name>" (its stop count),
    /// "backdrop.<name>.inner.r" … ".outer.b", "glow.softStart", "variety.<name>".
    case range(field: String, value: Double)
    /// A part whose codes cannot be built: "<kind> <index>".
    case codes(part: String)

    /// "r3-g21.look" for every case. Range: one constant. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g21.look" }
}

/// The five curriculum palettes in encoding order.
///
/// Range: five cases. Cost: O(1). Deterministic.
public enum BloomPalette: String, Sendable, CaseIterable {
    /// Rose, apricot, sky and violet; then meadow, lilac, amber and the default nightbloom.
    case dawn, meadow, lilac, amber, nightbloom

    /// The palette named `name`; nightbloom for an unknown name. Range: any string. Cost: O(1). Deterministic.
    public init(name: String) {
        self = BloomPalette(rawValue: name) ?? .nightbloom
    }

    /// The position in `allCases`, 0 … 4: the index of `BloomLook.palettes` and `backdrops`. Cost: O(1).
    var index: Int {
        switch self {
        case .dawn: return 0
        case .meadow: return 1
        case .lilac: return 2
        case .amber: return 3
        case .nightbloom: return 4
        }
    }
}

/// The three checked variety values of a curriculum entry.
///
/// Range: values inside their ranges only. Cost: O(1). Deterministic.
public struct BloomVariety: Sendable, Equatable {
    /// Factor of the bloom light, 0.8 … 1.2.
    public let petalGlow: Double
    /// Factor of the fading part of a bead's ghost weight, 0.85 … 1.15.
    public let ghostTrail: Double
    /// Pace of the step and the beat, 0.9 … 1.1.
    public let swayPace: Double

    /// Checked values. Range: as the fields. Cost: O(1). Deterministic.
    /// - Throws: `.range(field: "variety.<name>", value:)` for the first non-finite value, else the first value
    ///   outside its range, in the order petalGlow, ghostTrail, swayPace.
    public init(petalGlow: Double, ghostTrail: Double, swayPace: Double) throws(BloomLookError) {
        let fields: [(String, Double, ClosedRange<Double>)] = [
            ("variety.petalGlow", petalGlow, 0.8...1.2), ("variety.ghostTrail", ghostTrail, 0.85...1.15),
            ("variety.swayPace", swayPace, 0.9...1.1),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.init(checked: petalGlow, ghostTrail, swayPace)
    }

    /// (1, 1, 1): a level outside the curriculum. Range: one constant. Cost: O(1). Deterministic.
    public static let neutral: BloomVariety = BloomVariety(checked: 1, 1, 1)

    /// The entry's values, or `.neutral` when `entry` is nil or a value is missing or refused (never throws).
    /// Range: any entry. Cost: O(1). Deterministic.
    public init(entry: PhaseGardenCurriculumEntry?) {
        guard let entry, let glow = entry.variety["petalGlow"], let trail = entry.variety["ghostTrail"],
              let pace = entry.variety["swayPace"] else {
            self = .neutral
            return
        }
        do {
            self = try BloomVariety(petalGlow: glow, ghostTrail: trail, swayPace: pace)
        } catch {
            self = .neutral
        }
    }

    /// Values that need no check (`neutral`, or already checked). Cost: O(1).
    private init(checked petalGlow: Double, _ ghostTrail: Double, _ swayPace: Double) {
        self.petalGlow = petalGlow
        self.ghostTrail = ghostTrail
        self.swayPace = swayPace
    }
}

/// The look of one quality tier (contracts/look.md §Look values).
///
/// Range: checked at `init`. Cost: O(1) reads. Deterministic.
public struct BloomLook: Sendable, Equatable {
    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The bed's albedo, 0 … 1.
    public let bedAlbedo: Double
    /// The locked marks' steel albedo, 0 … 1.
    public let steelAlbedo: Double
    /// The bed's lamp core, 0 … 1.
    public let bedCore: Double
    /// A calm sector's lamp core, 0 … 1.
    public let calmCore: Double
    /// A gusting sector's lamp core, 0 … 1.
    public let gustCore: Double
    /// The core of glyphs, frosted marks, left pips and the wilt frame, 0 … 1.
    public let dimLevel: Double
    /// The steel's lamp core, 0 … 1.
    public let steelCore: Double
    /// A pollen arc's lamp core, 0 … 1.
    public let arcCore: Double
    /// A pollen bead's lamp core before its release, 0 … 1.
    public let nudgeCore: Double
    /// A stem's lamp core, 0 … 1.
    public let stemCore: Double
    /// A spent pip's lamp core, 0 … 1.
    public let spentCore: Double
    /// The petal glass's inner light, 0 … 1.
    public let petalCore: Double
    /// A dark corolla's lamp core, 0 … 1.
    public let corollaCore: Double
    /// The lamp core of the sync ring ahead and of the hold ring, 0 … 1.
    public let syncCore: Double
    /// A trail bead's lamp core, 0 … 1.
    public let trailCore: Double
    /// The rosette's share toward the pollen light, 0 … 0.5.
    public let mandalaShare: Double
    /// How far the rosette's lines are drawn in between two spokes, 0 … 1 tick.
    public let scallop: Double
    /// The exponent of the rosette's lines, 1 … 16.
    public let lineSharp: Double
    /// The gain of the slot in use, 1 … 2.
    public let slotGain: Double
    /// The gain of released pollen beads, 1 … 3.
    public let releaseGain: Double
    /// The gain of the reached sync ring, 1 … 3.
    public let syncGain: Double
    /// A pollen arc's share toward its source's colour, 0 … 1.
    public let arcTint: Double
    /// The petal glass's share toward the flower's colour, 0 … 1.
    public let petalTint: Double
    /// The wilted flower's share toward ash, 0 … 1.
    public let ashShare: Double
    /// A past bead's share toward the pollen light, 0 … 1.
    public let pastTint: Double
    /// A future bead's share toward frosted glass, 0 … 1.
    public let futureTint: Double
    /// The lowest age weight of a raised petal, 0.1 … 0.9.
    public let petalFloor: Double
    /// The share of a low petal, 0 … 0.8, below `petalFloor`.
    public let budShade: Double
    /// The opacity of a petal without bloom light, 0.3 … 1.
    public let petalAlpha: Double
    /// The lit share of a bead over the night, 0 … 1.
    public let trailShare: Double
    /// The ticks after which a ghost rests at its floor, 1 … 24.
    public let ghostLife: Double
    /// The exponent of the shared fade, 0.5 … 4.
    public let ghostCurve: Double
    /// The lowest ghost weight, 0.1 … 0.8.
    public let ghostFloor: Double
    /// The present bead's emitted luminance, 0 … 1.5.
    public let presentLevel: Double
    /// The winning bloom's luminance, 0 … 1.5.
    public let bloomLevel: Double
    /// The reached hold ring's emitted luminance, 0 … 1.5.
    public let holdLevel: Double
    /// The film thickness before the first petal in nm, 100 … 1,000, below `filmMax`.
    public let filmMin: Double
    /// The film thickness after the last petal in nm, 100 … 1,000.
    public let filmMax: Double
    /// The film's refractive index, 1.2 … 2.0.
    public let filmIndex: Double
    /// The film's strength, 0 … 1.
    public let filmShare: Double
    /// The trail pulse's length as a share of the run, 0.05 … 1.
    public let pulseLength: Double
    /// The amplitude of the wind and trail pulses, 0 … 0.3; with the rhythm at most 0.4.
    public let pulseAmplitude: Double
    /// The breathing amplitude of beads and blooms, 0 … 0.1.
    public let rhythmAmplitude: Double
    /// The beat period in frames before the pace, 60 … 720.
    public let beatPeriod: Int
    /// The length of a step in frames before the pace, 0 (cut) or 16 … 60.
    public let transitionFrames: Int
    /// The share of a step after which the ring is full and the bloom opens, 0.4 … 0.8.
    public let bloomHold: Double
    /// Five palettes of five stops in `BloomPalette.allCases` order: flowers 0 … 3 and the pollen light.
    public let palettes: [Palette]
    /// Five backdrops in the same order; channels at most 0.05.
    public let backdrops: [RadialGradient]
    /// The tier's glow, nil at tier 3; its soft start lies above 0.25.
    public let glow: GlowSetting?

    /// The brightest channel a backdrop may have, 0.05.
    static let backdropChannelCap: Double = 0.05

    /// A checked look; the parameters are the fields above in this order.
    ///
    /// Range: as the fields. Cost: O(1). Deterministic.
    /// - Throws: `BloomLookError`, the first failure in the order of contracts/look.md §Refusals.
    public init(tier: Int, light: LitLight, bedAlbedo: Double, steelAlbedo: Double, bedCore: Double, calmCore: Double,
                gustCore: Double, dimLevel: Double, steelCore: Double, arcCore: Double, nudgeCore: Double,
                stemCore: Double, spentCore: Double, petalCore: Double, corollaCore: Double, syncCore: Double,
                trailCore: Double, mandalaShare: Double, scallop: Double, lineSharp: Double, slotGain: Double,
                releaseGain: Double, syncGain: Double, arcTint: Double, petalTint: Double, ashShare: Double,
                pastTint: Double, futureTint: Double, petalFloor: Double, budShade: Double, petalAlpha: Double,
                trailShare: Double, ghostLife: Double, ghostCurve: Double, ghostFloor: Double, presentLevel: Double,
                bloomLevel: Double, holdLevel: Double, filmMin: Double, filmMax: Double, filmIndex: Double,
                filmShare: Double, pulseLength: Double, pulseAmplitude: Double, rhythmAmplitude: Double,
                beatPeriod: Int, transitionFrames: Int, bloomHold: Double, palettes: [Palette],
                backdrops: [RadialGradient], glow: GlowSetting?) throws(BloomLookError) {
        self.tier = tier
        self.light = light
        self.bedAlbedo = bedAlbedo
        self.steelAlbedo = steelAlbedo
        self.bedCore = bedCore
        self.calmCore = calmCore
        self.gustCore = gustCore
        self.dimLevel = dimLevel
        self.steelCore = steelCore
        self.arcCore = arcCore
        self.nudgeCore = nudgeCore
        self.stemCore = stemCore
        self.spentCore = spentCore
        self.petalCore = petalCore
        self.corollaCore = corollaCore
        self.syncCore = syncCore
        self.trailCore = trailCore
        self.mandalaShare = mandalaShare
        self.scallop = scallop
        self.lineSharp = lineSharp
        self.slotGain = slotGain
        self.releaseGain = releaseGain
        self.syncGain = syncGain
        self.arcTint = arcTint
        self.petalTint = petalTint
        self.ashShare = ashShare
        self.pastTint = pastTint
        self.futureTint = futureTint
        self.petalFloor = petalFloor
        self.budShade = budShade
        self.petalAlpha = petalAlpha
        self.trailShare = trailShare
        self.ghostLife = ghostLife
        self.ghostCurve = ghostCurve
        self.ghostFloor = ghostFloor
        self.presentLevel = presentLevel
        self.bloomLevel = bloomLevel
        self.holdLevel = holdLevel
        self.filmMin = filmMin
        self.filmMax = filmMax
        self.filmIndex = filmIndex
        self.filmShare = filmShare
        self.pulseLength = pulseLength
        self.pulseAmplitude = pulseAmplitude
        self.rhythmAmplitude = rhythmAmplitude
        self.beatPeriod = beatPeriod
        self.transitionFrames = transitionFrames
        self.bloomHold = bloomHold
        self.palettes = palettes
        self.backdrops = backdrops
        self.glow = glow
        if let refusal = firstRefusal() { throw refusal }
    }

    /// The five linear stops of `palette`: flowers 0 … 3, then the pollen light. Range: five colours. Cost: O(1).
    /// Deterministic.
    public func colours(_ palette: BloomPalette) -> [SIMD3<Double>] {
        palettes[palette.index].linearStops
    }

    /// The palette's backdrop. Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: BloomPalette) -> RadialGradient {
        backdrops[palette.index]
    }

    /// N, the frames of a step: 0 when `transitionFrames` is 0, else max(16, round(transitionFrames ÷ swayPace)).
    /// Range: 16 … 20 for the standard table, never 1 … 15. Cost: O(1). Deterministic.
    public func stepLength(variety: BloomVariety) -> Int {
        guard transitionFrames > 0 else { return 0 }
        return max(16, Int((Double(transitionFrames) / variety.swayPace).rounded()))
    }

    /// round(beatPeriod ÷ swayPace) in frames. Range: 218 … 267 for the standard table. Cost: O(1). Deterministic.
    public func beatPeriod(variety: BloomVariety) -> Int {
        Int((Double(beatPeriod) / variety.swayPace).rounded())
    }

    /// The tier's glow graph through `GlowSetting.graph(reduceFlashing:)`. Range: one or two passes; nil at tier 3.
    /// Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }

    /// The name of the one field whose range has a gap; it is checked after every plain range.
    private static let gapField: String = "transitionFrames"

    /// The 46 numbers in table order with their ranges: the one list behind the range check and the encoding (the two
    /// frame counts are written as integers there). Cost: O(1). Deterministic.
    var fields: [(name: String, value: Double, range: ClosedRange<Double>)] {
        typealias Field = (name: String, value: Double, range: ClosedRange<Double>)
        let unit: ClosedRange<Double> = 0...1
        let level: ClosedRange<Double> = 0...1.5
        let nm: ClosedRange<Double> = 100...1_000
        let cores: [Field] = [
            ("bedAlbedo", bedAlbedo, unit), ("steelAlbedo", steelAlbedo, unit), ("bedCore", bedCore, unit),
            ("calmCore", calmCore, unit), ("gustCore", gustCore, unit), ("dimLevel", dimLevel, unit),
            ("steelCore", steelCore, unit), ("arcCore", arcCore, unit), ("nudgeCore", nudgeCore, unit),
            ("stemCore", stemCore, unit), ("spentCore", spentCore, unit), ("petalCore", petalCore, unit),
            ("corollaCore", corollaCore, unit), ("syncCore", syncCore, unit), ("trailCore", trailCore, unit),
        ]
        let shares: [Field] = [
            ("mandalaShare", mandalaShare, 0...0.5), ("scallop", scallop, unit), ("lineSharp", lineSharp, 1...16),
            ("slotGain", slotGain, 1...2), ("releaseGain", releaseGain, 1...3), ("syncGain", syncGain, 1...3),
            ("arcTint", arcTint, unit), ("petalTint", petalTint, unit), ("ashShare", ashShare, unit),
            ("pastTint", pastTint, unit), ("futureTint", futureTint, unit), ("petalFloor", petalFloor, 0.1...0.9),
            ("budShade", budShade, 0...0.8), ("petalAlpha", petalAlpha, 0.3...1), ("trailShare", trailShare, unit),
        ]
        let motion: [Field] = [
            ("ghostLife", ghostLife, 1...24), ("ghostCurve", ghostCurve, 0.5...4),
            ("ghostFloor", ghostFloor, 0.1...0.8), ("presentLevel", presentLevel, level),
            ("bloomLevel", bloomLevel, level), ("holdLevel", holdLevel, level),
            ("filmMin", filmMin, nm), ("filmMax", filmMax, nm), ("filmIndex", filmIndex, 1.2...2),
            ("filmShare", filmShare, unit), ("pulseLength", pulseLength, 0.05...1),
            ("pulseAmplitude", pulseAmplitude, 0...0.3), ("rhythmAmplitude", rhythmAmplitude, 0...0.1),
            ("beatPeriod", Double(beatPeriod), 60...720), (Self.gapField, Double(transitionFrames), 0...60),
            ("bloomHold", bloomHold, 0.4...0.8),
        ]
        return cores + shares + motion
    }

    /// The first refusal in the order of the file header; nil for a legal look. Cost: O(1). Deterministic.
    private func firstRefusal() -> BloomLookError? {
        guard tier >= 0, tier <= 3 else { return .tier(tier) }
        var plain: [(String, Double, ClosedRange<Double>)] = []
        for field in fields where field.name != Self.gapField { plain.append((field.name, field.value, field.range)) }
        if let refusal = FieldRangeCheck.firstRefusal(plain) {
            return .range(field: refusal.field, value: refusal.value)
        }
        guard transitionFrames == 0 || (16...60).contains(transitionFrames) else {
            return .range(field: Self.gapField, value: Double(transitionFrames))
        }
        guard filmMin < filmMax else { return .range(field: "filmMin", value: filmMin) }
        guard budShade < petalFloor else { return .range(field: "budShade", value: budShade) }
        guard pulseAmplitude + rhythmAmplitude <= 0.4 else {
            return .range(field: "pulseAmplitude", value: pulseAmplitude)
        }
        let names: [BloomPalette] = BloomPalette.allCases
        guard palettes.count == names.count else { return .range(field: "palettes", value: Double(palettes.count)) }
        for (index, palette) in palettes.enumerated() where palette.stops.count != 5 {
            return .range(field: "palette.\(names[index].rawValue)", value: Double(palette.stops.count))
        }
        guard backdrops.count == names.count else { return .range(field: "backdrops", value: Double(backdrops.count)) }
        for (index, gradient) in backdrops.enumerated() {
            if let refusal = gradient.firstChannel(above: Self.backdropChannelCap,
                                                   prefix: "backdrop.\(names[index].rawValue)") {
                return .range(field: refusal.field, value: refusal.value)
            }
        }
        if let glow, !(glow.softStart > BloomShading.cap) {
            return .range(field: "glow.softStart", value: glow.softStart)
        }
        return nil
    }
}

/// The four tiers, their canonical encoding, digest and governor.
///
/// Range: exactly four looks. Cost: O(1) reads. Deterministic.
public struct BloomLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order; the count is what the experience's `qualityTiers` declares later.
    public let looks: [BloomLook]

    /// The standard table (contracts/look.md §Look values). Range: one constant. Cost: built once per process.
    /// Deterministic.
    public static let standard: BloomLookTable = BloomLookTable(looks: (0...3).map { standardLook($0) })

    /// The table of `looks`; the count is not checked. Cost: O(1).
    private init(looks: [BloomLook]) { self.looks = looks }

    /// The look of `tier`. Range: 0 … 3. Cost: O(1). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3.
    public func look(tier: Int) throws(BloomLookError) -> BloomLook {
        guard looks.indices.contains(tier) else { throw .tier(tier) }
        return looks[tier]
    }

    /// "pg-look 1", the constants line and one line per tier (contracts/look.md §Canonical encoding), each ending in
    /// one LF. Range: 2, 29, 179, 179, 179 and 175 fields for the standard table. Cost: O(fields). Deterministic.
    public func lines() -> [String] {
        [LookEncoding.line(["pg-look", "1"]), LookEncoding.constantsLine(BloomShading.constants)]
            + looks.map { Self.line($0) }
    }

    /// The lines concatenated without a separator. Range: ASCII text. Cost: O(fields). Deterministic.
    public func encoded() -> String { lines().joined() }

    /// SHA-256 hex of `encoded()` (`LookEncoding.digest`). Range: 64 hexadecimal digits. Cost: O(fields).
    /// Deterministic.
    public var digest: String { LookEncoding.digest(lines()) }

    /// The governor of the shared rule over the four tiers.
    ///
    /// Range: `level` 0 … 3; `budget` in **seconds**, finite and above 0. Cost: O(1). Deterministic; not persisted.
    /// - Throws: the shared `FrameTimeGovernorError`.
    public func governor(level: Int, budget: Double = 1.0 / 60) throws -> FrameTimeGovernor {
        try FrameTimeGovernor(level: level, levelCount: looks.count, budget: budget)
    }

    /// The encoded line of one tier: tier, light, the 46 fields, all palettes' stops, all backdrops, the glow. Cost:
    /// O(fields). Deterministic.
    private static func line(_ look: BloomLook) -> String {
        var texts: [String] = [String(look.tier)] + look.light.encodingFields
        for field in look.fields {
            switch field.name {
            case "beatPeriod": texts.append(String(look.beatPeriod))
            case "transitionFrames": texts.append(String(look.transitionFrames))
            default: texts.append(LookEncoding.number(field.value))
            }
        }
        for palette in look.palettes {
            for stop in palette.stops { texts.append(LookEncoding.vector(stop)) }
        }
        for gradient in look.backdrops { texts += gradient.encodingFields }
        texts += GlowSetting.encodingFields(look.glow)
        return LookEncoding.line(texts)
    }

    /// The standard look of `tier` 0 … 3. Cost: O(1). Deterministic.
    private static func standardLook(_ tier: Int) -> BloomLook {
        let stops: [[Double]] = [
            [1.00, 0.62, 0.66, 1.00, 0.80, 0.52, 0.56, 0.76, 1.00, 0.84, 0.70, 1.00, 1.00, 0.94, 0.78],
            [0.98, 0.86, 0.40, 0.96, 0.60, 0.78, 0.64, 0.80, 1.00, 0.62, 0.94, 0.78, 0.96, 1.00, 0.82],
            [0.80, 0.66, 1.00, 1.00, 0.68, 0.90, 0.62, 0.86, 0.96, 0.98, 0.86, 0.66, 0.96, 0.92, 1.00],
            [1.00, 0.76, 0.34, 1.00, 0.56, 0.40, 0.96, 0.90, 0.62, 0.66, 0.80, 0.92, 1.00, 0.92, 0.70],
            [0.56, 0.70, 1.00, 0.86, 0.62, 1.00, 0.50, 0.92, 0.88, 1.00, 0.72, 0.80, 0.90, 0.96, 1.00],
        ]
        let inners: [SIMD3<Double>] = [
            SIMD3(0.034, 0.018, 0.018), SIMD3(0.010, 0.026, 0.012), SIMD3(0.022, 0.014, 0.034),
            SIMD3(0.034, 0.022, 0.008), SIMD3(0.006, 0.012, 0.034),
        ]
        let films: [Double] = [0.40, 0.40, 0.25, 0], pulses: [Double] = [0.20, 0.20, 0.12, 0]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do {
            let glow: GlowSetting? = tier < glows.count
                ? try GlowSetting(threshold: BloomShading.glowThreshold, knee: 0.5, intensity: glows[tier].intensity,
                                  radius: glows[tier].radius, quality: glows[tier].quality,
                                  softStartAbove: BloomShading.cap) : nil
            let light: LitLight = try LitLight(
                keyLight: SIMD3(0.35, -0.45, 0.82), keyIntensity: 0.9, ambientSky: SIMD3(0.10, 0.11, 0.14),
                ambientGround: SIMD3(0.03, 0.03, 0.04), specularPower: 48, specularIntensity: 0.35)
            var palettes: [Palette] = [], backdrops: [RadialGradient] = []
            for (index, name) in BloomPalette.allCases.enumerated() {
                let channels: [Double] = stops[index]
                var colours: [SIMD3<Double>] = []
                for k in 0..<5 { colours.append(SIMD3(channels[3 * k], channels[3 * k + 1], channels[3 * k + 2])) }
                palettes.append(try Palette(id: name.rawValue, name: name.rawValue.capitalized, stops: colours))
                backdrops.append(try RadialGradient(inner: inners[index], outer: SIMD3(0.002, 0.002, 0.004), radius: 1,
                                                    falloff: 1.5))
            }
            return try BloomLook(
                tier: tier, light: light, bedAlbedo: 0.25, steelAlbedo: 0.40, bedCore: 0.33, calmCore: 0.10,
                gustCore: 0.10, dimLevel: 0.5, steelCore: 0.03, arcCore: 0.25, nudgeCore: 0.12, stemCore: 0.22,
                spentCore: 0.10, petalCore: 0.10, corollaCore: 0.20, syncCore: 0.10, trailCore: 0.30,
                mandalaShare: 0.10, scallop: 0.5, lineSharp: 4, slotGain: 1.6, releaseGain: 1.8, syncGain: 1.8,
                arcTint: 0.35, petalTint: 0.65, ashShare: 0.8, pastTint: 0.35, futureTint: 0.35, petalFloor: 0.55,
                budShade: 0.30, petalAlpha: 0.70, trailShare: 0.8, ghostLife: 8, ghostCurve: 1.5, ghostFloor: 0.35,
                presentLevel: 0.62, bloomLevel: 0.74, holdLevel: 0.66, filmMin: 240, filmMax: 480, filmIndex: 1.45,
                filmShare: films[tier], pulseLength: 0.5, pulseAmplitude: pulses[tier], rhythmAmplitude: 0.05,
                beatPeriod: 240, transitionFrames: 18, bloomHold: 0.6, palettes: palettes, backdrops: backdrops,
                glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}
