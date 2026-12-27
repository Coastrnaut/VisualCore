// AuroraGeodeLook — feature R03-G23-05 T-R03G2305-005, 011 and 034 (agent A) (FR-R03G2305-001 … 003, 007, 010, 011;
// data-model.md; contract specs/r03-g23-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a lit
// Aurora Geode frame: the refusals, the five palettes, the curriculum variety, the checked settings of a quality tier
// on top of the shared `LitLight`, `Palette`, `RadialGradient` and `GlowSetting`, and the four-tier table with its
// canonical encoding (`LookEncoding`), digest and governor.
//
// Refusal order of a look (the first failure wins, reason code "r3-g23.look"):
// 1. the tier outside 0 … 3 (`.tier`; every later refusal is `.range(field:value:)`);
// 2. the first non-finite number, in field order; 3. the first number outside its range, in field order, where 1 … 21
//    is outside for transitionFrames;
// 4. filmMin not below filmMax ("filmMin"); 5. alphaTop not below alphaFoot ("alphaTop"; a guard: no value inside the
//    ranges reaches it);
// 6. a number of palettes other than five ("palettes"), then palette by palette a number of stops other than five
//    ("palette.<name>") or the first stop with a linear red share of 0.80 or more ("palette.<name>.<stop>");
// 7. a number of backdrops other than five ("backdrops"), then the first channel above 0.05
//    ("backdrop.<name>.inner.r" … ".outer.b");
// 8. a glow soft start not above 0.25 ("glow.softStart").
// The shared types refuse the rest when they are built. A variety value is refused by `AuroraGeodeVariety`
// ("variety.<name>"). This world has y up, so the key light has its largest part in y. Nothing here reads time,
// randomness, GPU state or UIKit.
import AuroraGeodeCore
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a look, variety or part coding was refused; reason code "r3-g23.look".
///
/// Range: three cases; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal errors.
public enum AuroraGeodeLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field ("bedAlbedo", "palettes", "palette.quartz.0", "backdrop.citrine.inner.r",
    /// "glow.softStart", "variety.causticGlow", …) and the value found: a number, a count or a red share (a NaN stays
    /// NaN).
    case range(field: String, value: Double)
    /// A part whose codes cannot be built: "<kind> <index>".
    case codes(part: String)

    /// "r3-g23.look" for every case. Range: one constant. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g23.look" }
}

/// The curriculum palettes in encoding order; the raw value is the curriculum's palette id.
///
/// Range: amethyst 0, citrine 1, quartz 2, tourmaline 3, obsidian 4. Cost: O(1). Deterministic.
public enum AuroraGeodePalette: String, Sendable, CaseIterable {
    /// Violet, honey, clear white, green and night-blue crystals, in encoding order.
    case amethyst, citrine, quartz, tourmaline, obsidian

    /// The palette of a curriculum name; an unknown name is obsidian. Range: any text. Cost: O(1). Deterministic.
    public init(name: String) {
        self = AuroraGeodePalette(rawValue: name) ?? .obsidian
    }

    /// The place in encoding order: the index into `AuroraGeodeLook.palettes` and `.backdrops`.
    ///
    /// Range: 0 … 4. Cost: O(1). Deterministic.
    public var index: Int {
        switch self {
        case .amethyst: return 0
        case .citrine: return 1
        case .quartz: return 2
        case .tourmaline: return 3
        case .obsidian: return 4
        }
    }
}

/// The three checked variety values of a curriculum entry (`AuroraGeodeCompiler.varietySpec` ranges).
///
/// Range: see each property; `neutral` is (1, 1, 1). Cost: O(1). Deterministic.
public struct AuroraGeodeVariety: Sendable, Equatable {
    /// Factor of the matched curtains' light and of the caustic lines, 0.8 … 1.2.
    public let causticGlow: Double
    /// Factor of the panes' film share, 0.85 … 1.15.
    public let facetSheen: Double
    /// Pace of steps and beat, 0.9 … 1.1; a larger pace gives fewer frames.
    public let shimmerPace: Double

    /// Checked values.
    ///
    /// - Throws: `.range(field: "variety.<name>", value:)` for the first non-finite value, else for the first value
    ///   outside its range, in the order causticGlow, facetSheen, shimmerPace.
    /// - Complexity: O(1). Deterministic.
    public init(causticGlow: Double, facetSheen: Double, shimmerPace: Double) throws(AuroraGeodeLookError) {
        let fields: [(String, Double, ClosedRange<Double>)] = [
            ("variety.causticGlow", causticGlow, 0.8...1.2),
            ("variety.facetSheen", facetSheen, 0.85...1.15),
            ("variety.shimmerPace", shimmerPace, 0.9...1.1),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.init(checkedGlow: causticGlow, sheen: facetSheen, pace: shimmerPace)
    }

    /// (1, 1, 1): a level outside the curriculum. Range: the look unscaled. Cost: O(1). Deterministic.
    public static let neutral: AuroraGeodeVariety = AuroraGeodeVariety(checkedGlow: 1, sheen: 1, pace: 1)

    /// The entry's values; `neutral` for no entry or a missing or refused value (never throws).
    ///
    /// Range: any entry (`variety` keys "causticGlow", "facetSheen", "shimmerPace"). Cost: O(1). Deterministic.
    public init(entry: AuroraGeodeCurriculumEntry?) {
        guard let entry, let glow = entry.variety["causticGlow"], let sheen = entry.variety["facetSheen"],
              let pace = entry.variety["shimmerPace"] else {
            self = .neutral
            return
        }
        do {
            self = try AuroraGeodeVariety(causticGlow: glow, facetSheen: sheen, shimmerPace: pace)
        } catch {
            self = .neutral
        }
    }

    /// A variety of already checked values. Cost: O(1). Deterministic.
    private init(checkedGlow: Double, sheen: Double, pace: Double) {
        self.causticGlow = checkedGlow
        self.facetSheen = sheen
        self.shimmerPace = pace
    }
}

/// One tier's look, checked at `init` in the refusal order of the file header. One stored property per field.
///
/// Range: only checked values exist. Cost: O(1) to hold and read. Deterministic: a plain value.
public struct AuroraGeodeLook: Sendable, Equatable {
    /// The linear red share R ÷ (R + G + B) that no palette stop may reach (saturated red of WCAG 2.x).
    static let redShareLimit: Double = 0.80
    /// The largest backdrop channel, inner and outer.
    static let backdropChannelCap: Double = 0.05
    /// The stops of a palette: bands 0, 1 and 2, light, crystal.
    static let stopCount: Int = 5
    /// The shortest step that is not a cut, in frames.
    static let shortestStep: Int = 20
    /// The smallest `transitionFrames` above 0.
    static let shortestTransition: Int = 22

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared light: key from above, hemisphere ambient and specular terms.
    public let light: LitLight
    /// The bed's albedo, 0 … 1.
    public let bedAlbedo: Double
    /// The bed's lamp core, 0 … 1.
    public let bedCore: Double
    /// The slab's share from slate towards the crystal tint, 0 … 1.
    public let slabTint: Double
    /// The light of a trace on the slab before the cap, 0 … 1.
    public let traceCore: Double
    /// The half width of a trace in world units, 0.05 … 0.5.
    public let traceWidth: Double
    /// The distance between two caustic lines in world units, 0.05 … 0.5.
    public let causticPitch: Double
    /// The exponent that thins the caustic lines, 1 … 16.
    public let causticSharp: Double
    /// The depth of the caustic lines, 0 … 1; 0 draws none.
    public let causticShare: Double
    /// The film thickness of facet 0 in nm, 100 … 1,000, below `filmMax`.
    public let filmMin: Double
    /// The film thickness of facet 7 in nm, 100 … 1,000.
    public let filmMax: Double
    /// The film's refractive index, 1.2 … 2.0.
    public let filmIndex: Double
    /// The film's share on the panes before facetSheen, 0 … 1; 0 draws none.
    public let filmShare: Double
    /// The luminance of marks, frame, plate and dark badges, 0.1 … 0.25.
    public let signLevel: Double
    /// The luminance of the rods, 0.1 … 0.25.
    public let rodLevel: Double
    /// The luminance of stray curtains, 0.1 … 0.25.
    public let strayLevel: Double
    /// The luminance of a lit badge, 0.55 … 0.80.
    public let badgeLevel: Double
    /// The luminance of the lights, 0.55 … 0.80.
    public let sourceLevel: Double
    /// The luminance of the corner beads, 0.55 … 0.80.
    public let beadLevel: Double
    /// The luminance of the solved ring, 0.55 … 0.80.
    public let ringLevel: Double
    /// The luminance of a matched curtain before causticGlow, 0.55 … 0.80.
    public let auroraLevel: Double
    /// A curtain's opacity at its foot, 0.5 … 1.
    public let alphaFoot: Double
    /// A curtain's opacity at its top, 0 … 0.4, below `alphaFoot`.
    public let alphaTop: Double
    /// The exponent of the opacity between foot and top, 1 … 4.
    public let alphaPower: Double
    /// The bars of a stray curtain, 3 … 8.
    public let strayBars: Double
    /// The drawn share of a stray bar's period, 0.3 … 0.7.
    public let barShare: Double
    /// The depth of the curtains' opacity wave, 0 … 0.15; 0 holds them still.
    public let shimmer: Double
    /// The breathing amplitude of every glowing class, 0 … 0.05.
    public let rhythm: Double
    /// The beat period before the pace, 60 … 720 frames.
    public let beatPeriod: Int
    /// The step length before the pace, 22 … 60 frames, or 0 for a cut.
    public let transitionFrames: Int
    /// Five palettes of five sRGB stops in `AuroraGeodePalette` order: bands 0, 1 and 2, light, crystal.
    public let palettes: [Palette]
    /// Five backdrops in the same order, every channel at most 0.05.
    public let backdrops: [RadialGradient]
    /// The shared glow setting, soft start above 0.25; nil at tier 3 of the standard table.
    public let glow: GlowSetting?

    /// A checked look; the parameters are the fields in encoding order, with the ranges at each property.
    ///
    /// - Throws: the first failure in the refusal order of the file header: `.tier(tier)` or `.range(field:value:)`.
    /// - Complexity: O(fields), 25 colour decodes. Deterministic.
    public init(tier: Int, light: LitLight, bedAlbedo: Double, bedCore: Double, slabTint: Double, traceCore: Double,
                traceWidth: Double, causticPitch: Double, causticSharp: Double, causticShare: Double, filmMin: Double,
                filmMax: Double, filmIndex: Double, filmShare: Double, signLevel: Double, rodLevel: Double,
                strayLevel: Double, badgeLevel: Double, sourceLevel: Double, beadLevel: Double, ringLevel: Double,
                auroraLevel: Double, alphaFoot: Double, alphaTop: Double, alphaPower: Double, strayBars: Double,
                barShare: Double, shimmer: Double, rhythm: Double, beatPeriod: Int, transitionFrames: Int,
                palettes: [Palette], backdrops: [RadialGradient], glow: GlowSetting?) throws(AuroraGeodeLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let unit: ClosedRange<Double> = 0...1
        let width: ClosedRange<Double> = 0.05...0.5
        let film: ClosedRange<Double> = 100...1000
        let dim: ClosedRange<Double> = 0.1...0.25
        let bright: ClosedRange<Double> = 0.55...0.80
        var fields: [(String, Double, ClosedRange<Double>)] = [
            ("bedAlbedo", bedAlbedo, unit), ("bedCore", bedCore, unit), ("slabTint", slabTint, unit),
            ("traceCore", traceCore, unit), ("traceWidth", traceWidth, width), ("causticPitch", causticPitch, width),
            ("causticSharp", causticSharp, 1...16), ("causticShare", causticShare, unit),
        ]
        fields += [
            ("filmMin", filmMin, film), ("filmMax", filmMax, film), ("filmIndex", filmIndex, 1.2...2.0),
            ("filmShare", filmShare, unit), ("signLevel", signLevel, dim), ("rodLevel", rodLevel, dim),
            ("strayLevel", strayLevel, dim),
        ]
        fields += [
            ("badgeLevel", badgeLevel, bright), ("sourceLevel", sourceLevel, bright), ("beadLevel", beadLevel, bright),
            ("ringLevel", ringLevel, bright), ("auroraLevel", auroraLevel, bright),
        ]
        fields += [
            ("alphaFoot", alphaFoot, 0.5...1), ("alphaTop", alphaTop, 0...0.4), ("alphaPower", alphaPower, 1...4),
            ("strayBars", strayBars, 3...8), ("barShare", barShare, 0.3...0.7), ("shimmer", shimmer, 0...0.15),
            ("rhythm", rhythm, 0...0.05), ("beatPeriod", Double(beatPeriod), 60...720),
            ("transitionFrames", Double(transitionFrames), 0...60),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        // The gap 1 … 21 of the last number, so the field order holds.
        guard transitionFrames == 0 || transitionFrames >= Self.shortestTransition else {
            throw .range(field: "transitionFrames", value: Double(transitionFrames))
        }
        if let refusal = Self.jointRefusal(filmMin: filmMin, filmMax: filmMax, alphaFoot: alphaFoot,
                                           alphaTop: alphaTop) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        if let refusal = Self.paletteRefusal(palettes) ?? Self.backdropRefusal(backdrops) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        if let glow, !(glow.softStart > AuroraGeodeShading.signCap) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.bedAlbedo = bedAlbedo
        self.bedCore = bedCore
        self.slabTint = slabTint
        self.traceCore = traceCore
        self.traceWidth = traceWidth
        self.causticPitch = causticPitch
        self.causticSharp = causticSharp
        self.causticShare = causticShare
        self.filmMin = filmMin
        self.filmMax = filmMax
        self.filmIndex = filmIndex
        self.filmShare = filmShare
        self.signLevel = signLevel
        self.rodLevel = rodLevel
        self.strayLevel = strayLevel
        self.badgeLevel = badgeLevel
        self.sourceLevel = sourceLevel
        self.beadLevel = beadLevel
        self.ringLevel = ringLevel
        self.auroraLevel = auroraLevel
        self.alphaFoot = alphaFoot
        self.alphaTop = alphaTop
        self.alphaPower = alphaPower
        self.strayBars = strayBars
        self.barShare = barShare
        self.shimmer = shimmer
        self.rhythm = rhythm
        self.beatPeriod = beatPeriod
        self.transitionFrames = transitionFrames
        self.palettes = palettes
        self.backdrops = backdrops
        self.glow = glow
    }

    /// The five linear stops of a palette: bands 0, 1 and 2, light, crystal.
    ///
    /// Range: every channel 0 … 1. Cost: 15 sRGB decodes (`Palette.linearStops`). Deterministic.
    public func colours(_ palette: AuroraGeodePalette) -> [SIMD3<Double>] {
        palettes[palette.index].linearStops
    }

    /// The palette's backdrop. Range: every channel at most 0.05. Cost: O(1). Deterministic.
    public func backdrop(_ palette: AuroraGeodePalette) -> RadialGradient {
        backdrops[palette.index]
    }

    /// The frames of a step: 0 when `transitionFrames` is 0, else max(20, round(transitionFrames ÷ shimmerPace)).
    ///
    /// Range: 0 or 20 … 67; 22 … 27 in the standard table. Cost: O(1). Deterministic.
    public func stepLength(variety: AuroraGeodeVariety) -> Int {
        guard transitionFrames > 0 else { return 0 }
        let frames: Double = (Double(transitionFrames) / variety.shimmerPace).rounded()
        return max(Self.shortestStep, Int(frames))
    }

    /// The frames of a beat: round(beatPeriod ÷ shimmerPace).
    ///
    /// Range: 55 … 800; 218 … 267 in the standard table. Cost: O(1). Deterministic.
    public func beatPeriod(variety: AuroraGeodeVariety) -> Int {
        let frames: Double = (Double(beatPeriod) / variety.shimmerPace).rounded()
        return Int(frames)
    }

    /// The shared graph of `glow` (`GlowSetting.graph(reduceFlashing:)`); nil without a glow. Reduce Flashing halves
    /// the intensity and adds the shared flash limit.
    ///
    /// Range: one or two passes, or nil. Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }

    /// The canonical line of this tier with its LF: tier, light, the 29 numbers in declaration order (the last two as
    /// integers), the stops of the five palettes, the five backdrops and the glow or "none".
    ///
    /// Range: 162 fields with a glow, 158 without. Cost: O(fields). Deterministic: equal text on every platform.
    var encodingLine: String {
        var numbers: [Double] = [
            bedAlbedo, bedCore, slabTint, traceCore, traceWidth, causticPitch, causticSharp, causticShare, filmMin,
            filmMax, filmIndex, filmShare, signLevel, rodLevel,
        ]
        numbers += [
            strayLevel, badgeLevel, sourceLevel, beadLevel, ringLevel, auroraLevel, alphaFoot, alphaTop, alphaPower,
            strayBars, barShare, shimmer, rhythm,
        ]
        var fields: [String] = [String(tier)]
        fields += light.encodingFields
        fields += numbers.map(LookEncoding.number)
        fields += [String(beatPeriod), String(transitionFrames)]
        for palette in palettes { fields += palette.stops.map(LookEncoding.vector) }
        for backdrop in backdrops { fields += backdrop.encodingFields }
        fields += GlowSetting.encodingFields(glow)
        return LookEncoding.line(fields)
    }

    // MARK: Joint checks, in refusal order

    /// The first broken order of two numbers: filmMin not below filmMax, then alphaTop not below alphaFoot (no value
    /// inside the two ranges breaks the second). Cost: O(1). Deterministic.
    static func jointRefusal(filmMin: Double, filmMax: Double, alphaFoot: Double,
                             alphaTop: Double) -> (field: String, value: Double)? {
        if !(filmMin < filmMax) { return ("filmMin", filmMin) }
        if !(alphaTop < alphaFoot) { return ("alphaTop", alphaTop) }
        return nil
    }

    /// The first refused palette: the count, then per palette its stop count or its first stop too red.
    /// Cost: O(stops). Deterministic.
    private static func paletteRefusal(_ palettes: [Palette]) -> (field: String, value: Double)? {
        let names: [AuroraGeodePalette] = AuroraGeodePalette.allCases
        guard palettes.count == names.count else { return ("palettes", Double(palettes.count)) }
        for name in names {
            let stops: [SIMD3<Double>] = palettes[name.index].linearStops
            guard stops.count == stopCount else { return ("palette.\(name.rawValue)", Double(stops.count)) }
            for (place, stop) in stops.enumerated() {
                let sum: Double = stop.sum()
                let share: Double = sum > 0 ? stop.x / sum : 0
                if share >= redShareLimit { return ("palette.\(name.rawValue).\(place)", share) }
            }
        }
        return nil
    }

    /// The first refused backdrop: the count, then the first channel above 0.05. Cost: O(channels). Deterministic.
    private static func backdropRefusal(_ backdrops: [RadialGradient]) -> (field: String, value: Double)? {
        let names: [AuroraGeodePalette] = AuroraGeodePalette.allCases
        guard backdrops.count == names.count else { return ("backdrops", Double(backdrops.count)) }
        for name in names {
            if let refusal = backdrops[name.index].firstChannel(above: backdropChannelCap,
                                                                prefix: "backdrop.\(name.rawValue)") {
                return refusal
            }
        }
        return nil
    }
}

/// The four tiers, their encoding and digest.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier, O(fields) to encode. Deterministic: the
/// digest is equal on every platform.
public struct AuroraGeodeLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order. Range: exactly four looks.
    public let looks: [AuroraGeodeLook]

    /// The table of the contract's look values. Film share, caustic share, shimmer and glow differ between tiers;
    /// tier 3 has none of the four. Every other value is the same on every tier.
    ///
    /// Range: four checked looks. Cost: built once per process. Deterministic.
    public static let standard: AuroraGeodeLookTable = AuroraGeodeLookTable(looks: standardLooks())

    /// A table of `looks`, unchecked (only `standard` is built). Cost: O(1). Deterministic.
    private init(looks: [AuroraGeodeLook]) {
        self.looks = looks
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier(tier)` outside 0 … 3.
    /// - Complexity: O(1). Deterministic.
    public func look(tier: Int) throws(AuroraGeodeLookError) -> AuroraGeodeLook {
        guard looks.indices.contains(tier) else { throw .tier(tier) }
        return looks[tier]
    }

    /// The canonical encoding: "ag-look 1", the constants (`AuroraGeodeShading.constants`) and one line per tier, each
    /// with its LF.
    ///
    /// Range: six ASCII lines of 2, 33, 162, 162, 162 and 158 fields. Cost: O(fields). Deterministic: equal text on
    /// every platform.
    public func lines() -> [String] {
        var lines: [String] = [LookEncoding.line(["ag-look", "1"])]
        lines.append(LookEncoding.constantsLine(AuroraGeodeShading.constants))
        for look in looks { lines.append(look.encodingLine) }
        return lines
    }

    /// SHA-256 of the lines. Range: 64 lower-case hexadecimal digits. Cost: O(encoding). Deterministic.
    public var digest: String {
        LookEncoding.digest(lines())
    }

    /// The governor of the shared rule over the four tiers, starting at `level`, so its level is a tier for
    /// `look(tier:)`; `budget` in seconds, finite and above 0.
    ///
    /// - Throws: the shared `FrameTimeGovernorError`.
    /// - Complexity: O(1). Deterministic; not persisted.
    public func governor(level: Int,
                         budget: Double = 1.0 / 60) throws(FrameTimeGovernorError) -> FrameTimeGovernor {
        try FrameTimeGovernor(level: level, levelCount: looks.count, budget: budget)
    }

    // MARK: The standard values

    /// The sRGB stops of a palette, three channels per stop: bands 0, 1 and 2, light, crystal. Cost: O(1).
    private static func standardStops(_ palette: AuroraGeodePalette) -> [Double] {
        switch palette {
        case .amethyst: return [0.72, 0.56, 1, 1, 0.62, 0.86, 0.56, 0.80, 1, 1, 0.95, 0.88, 0.62, 0.48, 0.86]
        case .citrine: return [1, 0.82, 0.36, 1, 0.60, 0.42, 0.78, 0.94, 0.52, 1, 0.97, 0.86, 0.90, 0.72, 0.36]
        case .quartz: return [0.70, 0.88, 1, 1, 0.76, 0.80, 0.80, 1, 0.84, 1, 1, 0.96, 0.78, 0.82, 0.90]
        case .tourmaline: return [0.42, 0.94, 0.70, 1, 0.56, 0.70, 0.98, 0.86, 0.48, 0.96, 1, 0.92, 0.36, 0.74, 0.60]
        case .obsidian: return [0.50, 0.70, 1, 0.46, 0.92, 0.86, 1, 0.70, 0.52, 0.92, 0.96, 1, 0.42, 0.46, 0.60]
        }
    }

    /// The linear inner backdrop colour of a palette. Cost: O(1).
    private static func standardInner(_ palette: AuroraGeodePalette) -> SIMD3<Double> {
        switch palette {
        case .amethyst: return SIMD3<Double>(0.022, 0.012, 0.034)
        case .citrine: return SIMD3<Double>(0.034, 0.024, 0.008)
        case .quartz: return SIMD3<Double>(0.018, 0.022, 0.028)
        case .tourmaline: return SIMD3<Double>(0.006, 0.028, 0.018)
        case .obsidian: return SIMD3<Double>(0.010, 0.012, 0.022)
        }
    }

    /// The four standard looks in tier order; a refusal is a programming error, because every value is constant.
    /// Cost: O(fields). Deterministic.
    private static func standardLooks() -> [AuroraGeodeLook] {
        do {
            let light: LitLight = try LitLight(keyLight: SIMD3<Double>(0.35, 0.82, 0.45), keyIntensity: 0.9,
                                               ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                               ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                                               specularPower: 48, specularIntensity: 0.35)
            var palettes: [Palette] = []
            var backdrops: [RadialGradient] = []
            for name in AuroraGeodePalette.allCases {
                let values: [Double] = standardStops(name)
                var stops: [SIMD3<Double>] = []
                for start in stride(from: 0, to: values.count, by: 3) {
                    stops.append(SIMD3<Double>(values[start], values[start + 1], values[start + 2]))
                }
                palettes.append(try Palette(id: name.rawValue, name: name.rawValue, stops: stops))
                backdrops.append(try RadialGradient(inner: standardInner(name),
                                                    outer: SIMD3<Double>(0.002, 0.002, 0.004), radius: 1,
                                                    falloff: 1.5))
            }
            var looks: [AuroraGeodeLook] = []
            for tier in 0...3 {
                looks.append(try standardLook(tier, light: light, palettes: palettes, backdrops: backdrops))
            }
            return looks
        } catch {
            preconditionFailure("the standard looks are always valid: \(error)")
        }
    }

    /// The standard look of `tier` (0 … 3) with the shared light, palettes and backdrops.
    ///
    /// - Throws: only for a value of this file outside its range.
    /// - Complexity: O(fields). Deterministic.
    private static func standardLook(_ tier: Int, light: LitLight, palettes: [Palette],
                                     backdrops: [RadialGradient]) throws -> AuroraGeodeLook {
        let causticShares: [Double] = [0.60, 0.60, 0.40, 0]
        let filmShares: [Double] = [0.40, 0.40, 0.25, 0]
        let shimmers: [Double] = [0.15, 0.15, 0.10, 0]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        var glow: GlowSetting?
        if tier < glows.count {
            glow = try GlowSetting(threshold: AuroraGeodeShading.glowThreshold, knee: 0.5,
                                   intensity: glows[tier].intensity, radius: glows[tier].radius,
                                   quality: glows[tier].quality, softStartAbove: AuroraGeodeShading.signCap)
        }
        return try AuroraGeodeLook(
            tier: tier, light: light, bedAlbedo: 0.25, bedCore: 0.33, slabTint: 0.5, traceCore: 0.6, traceWidth: 0.18,
            causticPitch: 0.16, causticSharp: 4, causticShare: causticShares[tier], filmMin: 240, filmMax: 480,
            filmIndex: 1.45, filmShare: filmShares[tier], signLevel: 0.25, rodLevel: 0.25, strayLevel: 0.22,
            badgeLevel: 0.70, sourceLevel: 0.62, beadLevel: 0.62, ringLevel: 0.66, auroraLevel: 0.74, alphaFoot: 0.90,
            alphaTop: 0.06, alphaPower: 2.5, strayBars: 5, barShare: 0.5, shimmer: shimmers[tier], rhythm: 0.05,
            beatPeriod: 240, transitionFrames: 24, palettes: palettes, backdrops: backdrops, glow: glow)
    }
}
