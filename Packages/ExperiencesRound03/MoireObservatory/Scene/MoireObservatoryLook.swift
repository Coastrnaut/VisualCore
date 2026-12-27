// MoireObservatoryLook — feature R03-G22-05 T-R03G2205-005, 029 (agent A) (FR-R03G2205-002, 005, 007, 010, 011;
// data-model.md §Canonical encoding; contract
// specs/r03-g22-05-glsl-lighting-and-post-processing-v/contracts/look.md §Look values, §Refusal order). The look of a
// lit Moire Observatory frame: the refusals, the five palettes, the curriculum variety, the values that increased
// contrast replaces, the checked settings of a quality tier on top of the shared `LitLight`, `Palette`,
// `RadialGradient` and `GlowSetting`, and the four-tier table with its canonical encoding (`LookEncoding`), digest and
// governor.
//
// Refusal order of a look (the first failure wins, reason code "r3-g22.look"): the tier; every non-finite number; the
// ranges of the normal values; the order of the window and the sum of the star shares; palettes and backdrops; the
// glow's soft start; the ranges of the values for increased contrast ("hi.<field>"); the visibility bounds of both
// modes. Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import MoireObservatoryCore
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a look, variety or part coding was refused.
///
/// Range: three cases, one reason code. Cost: O(1). Deterministic.
public enum MoireLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field and the value found (NaN stays NaN): a look field's own name ("boardAlbedo", …), the
    /// same with "hi." for a value of increased contrast, "palettes", "backdrop", "glow" or "variety.<name>".
    case range(field: String, value: Double)
    /// A part whose codes do not fit its mesh: "<kind> <index>" (for example "stars 0").
    case codes(part: String)

    /// The stable reason code of every case: "r3-g22.look". Range: one constant. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g22.look" }
}

/// The five curriculum palettes in encoding order.
///
/// Range: five cases. Cost: O(1). Deterministic.
public enum MoirePalette: String, Sendable, CaseIterable {
    /// Rose and violet evening, green aurora, violet nebula, amber ember and blue deep field.
    case dusk, aurora, nebula, ember, deepfield

    /// The palette named `name`; deepfield for an unknown name. Range: any string. Cost: O(1). Deterministic.
    public init(name: String) {
        self = MoirePalette(rawValue: name) ?? .deepfield
    }

    /// The position in `allCases`, 0 … 4: the index of `MoireLook.palettes` and `backdrops`. Cost: O(1).
    var index: Int {
        switch self {
        case .dusk: return 0
        case .aurora: return 1
        case .nebula: return 2
        case .ember: return 3
        case .deepfield: return 4
        }
    }
}

/// The three checked variety values of a curriculum entry.
///
/// Range: values inside their ranges only. Cost: O(1). Deterministic.
public struct MoireVariety: Sendable, Equatable {
    /// The factor of the fringe light, 0.8 … 1.2.
    public let fringeGlow: Double
    /// The factor of the shimmer along the bars, 0.85 … 1.15.
    public let shimmer: Double
    /// The pace of the change and of the beat, 0.9 … 1.1.
    public let driftPace: Double

    /// The largest fringe factor, 1.2: the visibility bound of `fringeLevel` holds for it.
    static let largestFringeGlow: Double = 1.2

    /// Checked values. Range: as the fields. Cost: O(1). Deterministic.
    /// - Throws: `.range(field: "variety.<name>", value:)` for the first non-finite value, else for the first value
    ///   outside its range, in the order fringeGlow, shimmer, driftPace.
    public init(fringeGlow: Double, shimmer: Double, driftPace: Double) throws(MoireLookError) {
        let fields: [(String, Double, ClosedRange<Double>)] = [
            ("variety.fringeGlow", fringeGlow, 0.8...Self.largestFringeGlow),
            ("variety.shimmer", shimmer, 0.85...1.15), ("variety.driftPace", driftPace, 0.9...1.1),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.init(checked: fringeGlow, shimmer, driftPace)
    }

    /// (1, 1, 1): a level outside the curriculum. Range: one constant. Cost: O(1). Deterministic.
    public static let neutral: MoireVariety = MoireVariety(checked: 1, 1, 1)

    /// The entry's values, or `neutral` when `entry` is nil or a value is missing or refused (never throws).
    /// Range: any entry. Cost: O(1). Deterministic.
    public init(entry: MoireObservatoryCurriculumEntry?) {
        guard let entry, let glow = entry.variety["fringeGlow"], let shimmer = entry.variety["shimmer"],
              let pace = entry.variety["driftPace"] else {
            self = .neutral
            return
        }
        do {
            self = try MoireVariety(fringeGlow: glow, shimmer: shimmer, driftPace: pace)
        } catch {
            self = .neutral
        }
    }

    /// Values that need no check (`neutral`, or already checked). Cost: O(1).
    private init(checked fringeGlow: Double, _ shimmer: Double, _ driftPace: Double) {
        self.fringeGlow = fringeGlow
        self.shimmer = shimmer
        self.driftPace = driftPace
    }
}

/// The fourteen values that increased contrast replaces, in encoding order: linear luminances.
///
/// Range: unchecked here; `MoireLook.init` checks both sets. Cost: O(1). Deterministic.
public struct MoireLevels: Sendable, Equatable {
    /// The cap of the boards' own light, 0.005 … 0.05.
    public let boardCap: Double
    /// The cap of posts and rails of the frame, 0.02 … 0.16.
    public let frameCap: Double
    /// The cap of a field post that every layer lights, 0.02 … 0.16.
    public let postCap: Double
    /// The cap of a mast, 0.02 … 0.16.
    public let mastCap: Double
    /// The cap of everything else before the sky: marks, tags, hoops and the fringe, 0.05 … 0.20.
    public let skyCap: Double
    /// The cap of the console's bright shapes, 0.05 … 0.25.
    public let consoleCap: Double
    /// The cap of a low dial sector and of a free pip, 0.02 … 0.12.
    public let sectorLow: Double
    /// The luminance of a bar, 0.02 … `skyCap`.
    public let barLevel: Double
    /// The luminance of a ball on a lit point, 0.02 … `skyCap`.
    public let ballLevel: Double
    /// The luminance of the fringe at weight 1, 0 … 0.13.
    public let fringeLevel: Double
    /// The luminance of a star on a target, 0.55 … 0.96.
    public let starLevel: Double
    /// The luminance of a stray star, 0.28 … 0.60.
    public let strayLevel: Double
    /// The cap of a forbidden star, 0.10 … 0.27.
    public let faultCap: Double
    /// The luminance of a solved rod, 0.28 … 0.60.
    public let rodLevel: Double

    /// The values as given, unchecked. Range: any values. Cost: O(1). Deterministic.
    public init(boardCap: Double, frameCap: Double, postCap: Double, mastCap: Double, skyCap: Double,
                consoleCap: Double, sectorLow: Double, barLevel: Double, ballLevel: Double, fringeLevel: Double,
                starLevel: Double, strayLevel: Double, faultCap: Double, rodLevel: Double) {
        self.boardCap = boardCap
        self.frameCap = frameCap
        self.postCap = postCap
        self.mastCap = mastCap
        self.skyCap = skyCap
        self.consoleCap = consoleCap
        self.sectorLow = sectorLow
        self.barLevel = barLevel
        self.ballLevel = ballLevel
        self.fringeLevel = fringeLevel
        self.starLevel = starLevel
        self.strayLevel = strayLevel
        self.faultCap = faultCap
        self.rodLevel = rodLevel
    }

    /// The fourteen values in encoding order. Cost: O(1).
    var values: [Double] {
        [boardCap, frameCap, postCap, mastCap, skyCap, consoleCap, sectorLow, barLevel, ballLevel, fringeLevel,
         starLevel, strayLevel, faultCap, rodLevel]
    }

    /// The fourteen fields with their ranges in encoding order, each name behind `prefix`. The upper bound of bar and
    /// ball is this set's own `skyCap`, held at the lower bound so that a refused cap (named first) makes no empty
    /// range. Cost: O(1).
    func fields(prefix: String) -> [(String, Double, ClosedRange<Double>)] {
        let top: Double = skyCap.isFinite ? max(skyCap, 0.02) : 0.02
        let first: [(String, Double, ClosedRange<Double>)] = [
            ("boardCap", boardCap, 0.005...0.05), ("frameCap", frameCap, 0.02...0.16),
            ("postCap", postCap, 0.02...0.16), ("mastCap", mastCap, 0.02...0.16), ("skyCap", skyCap, 0.05...0.20),
            ("consoleCap", consoleCap, 0.05...0.25), ("sectorLow", sectorLow, 0.02...0.12),
        ]
        let second: [(String, Double, ClosedRange<Double>)] = [
            ("barLevel", barLevel, 0.02...top), ("ballLevel", ballLevel, 0.02...top),
            ("fringeLevel", fringeLevel, 0...0.13), ("starLevel", starLevel, 0.55...0.96),
            ("strayLevel", strayLevel, 0.28...0.60), ("faultCap", faultCap, 0.10...0.27),
            ("rodLevel", rodLevel, 0.28...0.60),
        ]
        return (first + second).map { (prefix + $0.0, $0.1, $0.2) }
    }
}

/// The look of one quality tier: checked at `init` in the refusal order of the file header.
///
/// Range: as the fields. Cost: O(1) reads. Deterministic.
public struct MoireLook: Sendable, Equatable {
    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The normal values of the fields that increased contrast replaces.
    public let levels: MoireLevels
    /// Their values for increased contrast.
    public let highLevels: MoireLevels
    /// The boards' albedo, 0 … 1.
    public let boardAlbedo: Double
    /// The opacity of a bar or ball at rest, 0.5 … 1.
    public let barAlpha: Double
    /// The least width of a line in pixels, 1 … 3.
    public let linePixels: Double
    /// The largest width in world units to which a bar is widened, 0.09 … 0.40.
    public let lineLimit: Double
    /// The least fade of a widened bar, 0.3 … 1.
    public let fadeFloor: Double
    /// The least cap radius as a share of the view's short side, 0 … 1 ÷ 16.
    public let capShare: Double
    /// The largest radius in world units to which a cap is enlarged, 0.26 … 0.40.
    public let capLimit: Double
    /// The inner radius of the chosen offset sector in pitches, 0.13 … 0.24.
    public let toothInner: Double
    /// The share of the plain fringe between the stars, 0 … 0.5.
    public let fringeVeil: Double
    /// The power of the fringe at the nearest sky point, 1 … 8.
    public let fringePower: Int
    /// The distance from a sky point up to which its pool is full, 0 … 0.447, below `windowOuter`.
    public let windowInner: Double
    /// The distance from a sky point at which its pool ends, 0 … 0.447.
    public let windowOuter: Double
    /// The amplitude of the shimmer along a bar, 0 … 0.2.
    public let shimmerAmplitude: Double
    /// The amplitude of the stars' breath, 0 … 0.1.
    public let rhythmAmplitude: Double
    /// The beat period in frames before the pace, 60 … 720.
    public let beatPeriod: Int
    /// The length of a change in frames before the pace, 0 (cut) or 18 … 60.
    public let changeFrames: Int
    /// The share of a change by which a going star is gone, 0.2 … 0.5; 1 with `starIn`.
    public let starOut: Double
    /// The share of a change from which a coming star grows, 0.5 … 0.8.
    public let starIn: Double
    /// Five palettes of five sRGB stops in `MoirePalette.allCases` order: layers 0 … 3, then the star light.
    public let palettes: [Palette]
    /// Five backdrops in the same order; channels 0 … 0.05.
    public let backdrops: [RadialGradient]
    /// The tier's glow, nil at tier 3; its soft start lies above both values of `faultCap`.
    public let glow: GlowSetting?

    /// The brightest channel a backdrop may have, 0.05.
    static let backdropChannelCap: Double = 0.05
    /// The fewest frames of a change that is no cut, 18.
    static let leastChange: Int = 18
    /// The most frames of a change, 60.
    static let mostChange: Int = 60
    /// The backdrop of increased contrast: black everywhere (a rule, not an encoded value).
    static let blackBackdrop: RadialGradient = {
        do {
            return try RadialGradient(inner: .zero, outer: .zero, radius: 1, falloff: 1.5)
        } catch {
            preconditionFailure("the black backdrop is always valid: \(error)")
        }
    }()

    /// A checked look; the parameters are the fields above in this order.
    ///
    /// Range: as the fields. Cost: O(1). Deterministic.
    /// - Throws: `MoireLookError`, the first failure in the order of the file header. A visibility bound names the
    ///   field whose light is too low or too high and gives that field's value.
    public init(tier: Int, light: LitLight, levels: MoireLevels, highLevels: MoireLevels, boardAlbedo: Double,
                barAlpha: Double, linePixels: Double, lineLimit: Double, fadeFloor: Double, capShare: Double,
                capLimit: Double, toothInner: Double, fringeVeil: Double, fringePower: Int, windowInner: Double,
                windowOuter: Double, shimmerAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
                changeFrames: Int, starOut: Double, starIn: Double, palettes: [Palette], backdrops: [RadialGradient],
                glow: GlowSetting?) throws(MoireLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let own: [(String, Double, ClosedRange<Double>)] = levels.fields(prefix: "")
        let lines: [(String, Double, ClosedRange<Double>)] = [
            ("barAlpha", barAlpha, 0.5...1), ("linePixels", linePixels, 1...3), ("lineLimit", lineLimit, 0.09...0.40),
            ("fadeFloor", fadeFloor, 0.3...1), ("capShare", capShare, 0...0.0625), ("capLimit", capLimit, 0.26...0.40),
            ("toothInner", toothInner, 0.13...0.24),
        ]
        let fringe: [(String, Double, ClosedRange<Double>)] = [
            ("fringeVeil", fringeVeil, 0...0.5), ("fringePower", Double(fringePower), 1...8),
            ("windowInner", windowInner, 0...0.447), ("windowOuter", windowOuter, 0...0.447),
        ]
        let leastFrames: Double = changeFrames == 0 ? 0 : Double(Self.leastChange)
        let clocks: [(String, Double, ClosedRange<Double>)] = [
            ("shimmerAmplitude", shimmerAmplitude, 0...0.2), ("rhythmAmplitude", rhythmAmplitude, 0...0.1),
            ("beatPeriod", Double(beatPeriod), 60...720),
            ("changeFrames", Double(changeFrames), leastFrames...Double(Self.mostChange)),
            ("starOut", starOut, 0.2...0.5), ("starIn", starIn, 0.5...0.8),
        ]
        // Schema order: the first nine contrast values stand before barAlpha, fringeLevel before fringeVeil, the last
        // four before shimmerAmplitude.
        var normal: [(String, Double, ClosedRange<Double>)] = [("boardAlbedo", boardAlbedo, 0...1)]
        normal += own[0..<9]
        normal += lines
        normal += own[9..<10]
        normal += fringe
        normal += own[10...]
        normal += clocks
        let high: [(String, Double, ClosedRange<Double>)] = highLevels.fields(prefix: "hi.")
        let every: [(String, Double)] = (normal + high).map { ($0.0, $0.1) }
        if let refusal = FieldRangeCheck.firstNonFinite(every) ?? FieldRangeCheck.firstOutOfRange(normal) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        guard windowInner < windowOuter else { throw .range(field: "windowInner", value: windowInner) }
        guard abs(starOut + starIn - 1) <= 1e-12 else { throw .range(field: "starIn", value: starIn) }
        guard palettes.count == 5 else { throw .range(field: "palettes", value: Double(palettes.count)) }
        for palette in palettes where palette.stops.count != 5 {
            throw .range(field: "palettes", value: Double(palette.stops.count))
        }
        guard backdrops.count == 5 else { throw .range(field: "backdrop", value: Double(backdrops.count)) }
        for gradient in backdrops {
            if let refusal = gradient.firstChannel(above: Self.backdropChannelCap) {
                throw .range(field: "backdrop", value: refusal.value)
            }
        }
        if let glow, glow.softStart <= max(levels.faultCap, highLevels.faultCap) {
            throw .range(field: "glow", value: glow.softStart)
        }
        if let refusal = FieldRangeCheck.firstOutOfRange(high) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        let modes: [(String, MoireLevels, Double, Double, Double)] = [
            ("", levels, 3.0, 1.8, 1.4), ("hi.", highLevels, 4.5, 3.0, 1.8),
        ]
        for (prefix, values, star, stray, fault) in modes {
            if let refusal = Self.invisible(values, rhythm: rhythmAmplitude, star: star, stray: stray, fault: fault) {
                throw .range(field: prefix + refusal.field, value: refusal.value)
            }
        }
        self.tier = tier
        self.light = light
        self.levels = levels
        self.highLevels = highLevels
        self.boardAlbedo = boardAlbedo
        self.barAlpha = barAlpha
        self.linePixels = linePixels
        self.lineLimit = lineLimit
        self.fadeFloor = fadeFloor
        self.capShare = capShare
        self.capLimit = capLimit
        self.toothInner = toothInner
        self.fringeVeil = fringeVeil
        self.fringePower = fringePower
        self.windowInner = windowInner
        self.windowOuter = windowOuter
        self.shimmerAmplitude = shimmerAmplitude
        self.rhythmAmplitude = rhythmAmplitude
        self.beatPeriod = beatPeriod
        self.changeFrames = changeFrames
        self.starOut = starOut
        self.starIn = starIn
        self.palettes = palettes
        self.backdrops = backdrops
        self.glow = glow
    }

    /// The first visibility bound that `values` break, as field and value; nil when every star stands out.
    ///
    /// The least contrasts of star, stray and forbidden star are given per mode; a rod keeps 2.2 below a star and 1.3
    /// below a stray in both. Range: checked ranges. Cost: O(1). Deterministic.
    private static func invisible(_ values: MoireLevels, rhythm: Double, star: Double, stray: Double,
                                  fault: Double) -> (field: String, value: Double)? {
        func ratio(_ a: Double, _ b: Double) -> Double { (a + 0.05) / (b + 0.05) }
        let low: Double = values.starLevel * (1 - rhythm)
        let near: Double = max(values.frameCap, values.postCap, values.mastCap, values.skyCap)
        let top: Double = max(near, values.consoleCap, values.sectorLow)
        if ratio(low, top) < star { return ("starLevel", values.starLevel) }
        if ratio(values.strayLevel, top) < stray { return ("strayLevel", values.strayLevel) }
        if ratio(values.faultCap, near) < fault { return ("faultCap", values.faultCap) }
        if ratio(low, values.rodLevel) < 2.2 { return ("rodLevel", values.rodLevel) }
        if ratio(values.strayLevel, values.rodLevel) < 1.3 { return ("rodLevel", values.rodLevel) }
        if values.fringeLevel * MoireVariety.largestFringeGlow + values.boardCap > values.skyCap {
            return ("fringeLevel", values.fringeLevel)
        }
        return nil
    }

    /// The values a frame uses: `highLevels` with increased contrast, else `levels`. Cost: O(1). Deterministic.
    public func levels(increasedContrast: Bool) -> MoireLevels {
        increasedContrast ? highLevels : levels
    }

    /// The five linear colours of `palette`, from `Palette.linearStops`: layers 0 … 3, then the star light.
    /// Range: five colours, channels 0 … 1. Cost: O(1), fifteen decodes. Deterministic.
    public func colours(_ palette: MoirePalette) -> [SIMD3<Double>] {
        palettes[palette.index].linearStops
    }

    /// The palette's backdrop; black with increased contrast. Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: MoirePalette, increasedContrast: Bool) -> RadialGradient {
        increasedContrast ? Self.blackBackdrop : backdrops[palette.index]
    }

    /// The frames N of a change: 0 when `changeFrames` is 0, else round(`changeFrames` ÷ driftPace) clamped to 18 …
    /// 60; 22 … 27 for the standard table. Range: 0 or 18 … 60. Cost: O(1). Deterministic.
    public func changeLength(variety: MoireVariety) -> Int {
        guard changeFrames > 0 else { return 0 }
        let paced: Int = Int((Double(changeFrames) / variety.driftPace).rounded())
        return min(max(paced, Self.leastChange), Self.mostChange)
    }

    /// The beat period in frames, round(`beatPeriod` ÷ driftPace): 218 … 267 for the standard table. Range: > 0.
    /// Cost: O(1). Deterministic.
    public func beatPeriod(variety: MoireVariety) -> Int {
        Int((Double(beatPeriod) / variety.driftPace).rounded())
    }

    /// The tier's glow graph through `GlowSetting.graph(reduceFlashing:)`, nil at tier 3; never scaled by a variety.
    /// Range: one or two passes, or nil. Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }

    /// The line rule of the bars with this look's three values. Cost: O(1). Deterministic.
    var lineRule: MoireLineRule {
        MoireLineRule(pixels: linePixels, limit: lineLimit, fadeFloor: fadeFloor)
    }
}

/// The four tiers, their canonical encoding, digest and governor.
///
/// Range: the standard table has as many looks as `MoireSceneDetail.table` rows. Cost: O(1) reads. Deterministic.
public struct MoireLookTable: Sendable, Equatable {
    /// Tiers 0 … 3 in order; the count is what the experience's quality tiers declare later.
    public let looks: [MoireLook]

    /// The standard table (contracts/look.md §Look values). Cost: built once per process. Deterministic.
    public static let standard: MoireLookTable = MoireLookTable(
        looks: MoireSceneDetail.table.indices.map { standardLook($0) })

    /// The table of `looks`; the count is not checked. Cost: O(1).
    init(looks: [MoireLook]) { self.looks = looks }

    /// The look of `tier`. Range: 0 … 3. Cost: O(1). Deterministic.
    /// - Throws: `.tier(tier)` outside the table.
    public func look(tier: Int) throws(MoireLookError) -> MoireLook {
        guard looks.indices.contains(tier) else { throw .tier(tier) }
        return looks[tier]
    }

    /// "mo-look 1", the constants line, then one line per tier (data-model.md §Canonical encoding), each ending in one
    /// LF: 2, 38, 179, 179, 179 and 175 values for the standard table. Cost: O(values). Deterministic.
    public func lines() -> [String] {
        [LookEncoding.line(["mo-look", "1"]), LookEncoding.constantsLine(MoireShading.constants)]
            + looks.map { Self.line($0) }
    }

    /// The lines concatenated without a separator. Cost: O(values). Deterministic.
    public func encoded() -> String { lines().joined() }

    /// SHA-256 hex of `encoded()` (`LookEncoding.digest`): 64 hexadecimal digits. Cost: O(values). Deterministic.
    public var digest: String { LookEncoding.digest(lines()) }

    /// The governor of the shared rule over the tiers of this table.
    ///
    /// Range: `level` 0 … 3; `budget` in seconds, finite and above 0. Cost: O(1). Deterministic; not persisted.
    /// - Throws: the shared `FrameTimeGovernorError`.
    public func governor(level: Int, budget: Double = 1.0 / 60) throws -> FrameTimeGovernor {
        try FrameTimeGovernor(level: level, levelCount: looks.count, budget: budget)
    }

    /// The encoded line of one tier, in the field order of data-model.md. Cost: O(values).
    private static func line(_ look: MoireLook) -> String {
        let own: [String] = look.levels.values.map { LookEncoding.number($0) }
        let lines: [Double] = [look.barAlpha, look.linePixels, look.lineLimit, look.fadeFloor, look.capShare,
                               look.capLimit, look.toothInner]
        var fields: [String] = [String(look.tier)] + look.light.encodingFields
        fields.append(LookEncoding.number(look.boardAlbedo))
        fields += own[0..<9]
        for value in lines { fields.append(LookEncoding.number(value)) }
        fields += own[9..<10]
        fields.append(LookEncoding.number(look.fringeVeil))
        fields.append(String(look.fringePower))
        for value in [look.windowInner, look.windowOuter] { fields.append(LookEncoding.number(value)) }
        fields += own[10...]
        for value in [look.shimmerAmplitude, look.rhythmAmplitude] { fields.append(LookEncoding.number(value)) }
        fields.append(String(look.beatPeriod))
        fields.append(String(look.changeFrames))
        for value in [look.starOut, look.starIn] { fields.append(LookEncoding.number(value)) }
        for palette in look.palettes {
            for stop in palette.stops { fields.append(LookEncoding.vector(stop)) }
        }
        for gradient in look.backdrops { fields += gradient.encodingFields }
        fields += GlowSetting.encodingFields(look.glow)
        for value in look.highLevels.values { fields.append(LookEncoding.number(value)) }
        return LookEncoding.line(fields)
    }

    /// The five sRGB stops of `palette`: layers 0 … 3, then the star light. Cost: O(1). Deterministic.
    private static func stops(_ palette: MoirePalette) -> [SIMD3<Double>] {
        switch palette {
        case .dusk:
            return [SIMD3(1.00, 0.70, 0.52), SIMD3(0.66, 0.72, 1.00), SIMD3(1.00, 0.62, 0.80),
                    SIMD3(0.62, 0.90, 0.86), SIMD3(1.00, 0.94, 0.78)]
        case .aurora:
            return [SIMD3(0.52, 0.96, 0.72), SIMD3(0.52, 0.80, 1.00), SIMD3(0.84, 0.70, 1.00),
                    SIMD3(0.94, 0.92, 0.54), SIMD3(0.92, 1.00, 0.92)]
        case .nebula:
            return [SIMD3(0.84, 0.64, 1.00), SIMD3(1.00, 0.64, 0.82), SIMD3(0.56, 0.86, 1.00),
                    SIMD3(1.00, 0.84, 0.60), SIMD3(1.00, 0.92, 0.98)]
        case .ember:
            return [SIMD3(1.00, 0.72, 0.36), SIMD3(1.00, 0.60, 0.48), SIMD3(0.98, 0.90, 0.60),
                    SIMD3(0.64, 0.82, 0.96), SIMD3(1.00, 0.92, 0.72)]
        case .deepfield:
            return [SIMD3(0.56, 0.74, 1.00), SIMD3(0.52, 0.92, 0.92), SIMD3(0.80, 0.78, 1.00),
                    SIMD3(1.00, 0.80, 0.70), SIMD3(0.92, 0.96, 1.00)]
        }
    }

    /// The linear colour at the centre of `palette`'s backdrop. Cost: O(1). Deterministic.
    private static func inner(_ palette: MoirePalette) -> SIMD3<Double> {
        switch palette {
        case .dusk: return SIMD3(0.030, 0.018, 0.022)
        case .aurora: return SIMD3(0.006, 0.026, 0.020)
        case .nebula: return SIMD3(0.024, 0.012, 0.034)
        case .ember: return SIMD3(0.034, 0.018, 0.008)
        case .deepfield: return SIMD3(0.006, 0.012, 0.032)
        }
    }

    /// The glow of `tier` 0 … 3: nil at tier 3. Cost: O(1). - Throws: the shared setting's refusal.
    private static func standardGlow(_ tier: Int, above cap: Double) throws -> GlowSetting? {
        let rows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        guard rows.indices.contains(tier) else { return nil }
        return try GlowSetting(threshold: MoireShading.glowThreshold, knee: 0.5, intensity: rows[tier].intensity,
                               radius: rows[tier].radius, quality: rows[tier].quality, softStartAbove: cap)
    }

    /// The standard look of `tier` 0 … 3 (contracts/look.md §Look values). Cost: O(1). Deterministic.
    private static func standardLook(_ tier: Int) -> MoireLook {
        let shimmers: [Double] = [0.12, 0.12, 0.08, 0]
        let normal: MoireLevels = MoireLevels(
            boardCap: 0.02, frameCap: 0.08, postCap: 0.10, mastCap: 0.12, skyCap: 0.16, consoleCap: 0.20,
            sectorLow: 0.08, barLevel: 0.12, ballLevel: 0.16, fringeLevel: 0.115, starLevel: 0.76, strayLevel: 0.42,
            faultCap: 0.25, rodLevel: 0.30)
        let high: MoireLevels = MoireLevels(
            boardCap: 0.01, frameCap: 0.08, postCap: 0.10, mastCap: 0.105, skyCap: 0.105, consoleCap: 0.11,
            sectorLow: 0.04, barLevel: 0.10, ballLevel: 0.105, fringeLevel: 0, starLevel: 0.76, strayLevel: 0.50,
            faultCap: 0.25, rodLevel: 0.30)
        do {
            let light: LitLight = try LitLight(
                keyLight: SIMD3(0.35, 0.45, 0.82), keyIntensity: 0.9, ambientSky: SIMD3(0.10, 0.11, 0.14),
                ambientGround: SIMD3(0.03, 0.03, 0.04), specularPower: 48, specularIntensity: 0.35)
            var palettes: [Palette] = []
            var backdrops: [RadialGradient] = []
            for name in MoirePalette.allCases {
                palettes.append(try Palette(id: name.rawValue, name: name.rawValue.capitalized, stops: stops(name)))
                backdrops.append(try RadialGradient(inner: inner(name), outer: SIMD3(0.002, 0.002, 0.004), radius: 1,
                                                    falloff: 1.5))
            }
            return try MoireLook(
                tier: tier, light: light, levels: normal, highLevels: high, boardAlbedo: 0.25, barAlpha: 0.85,
                linePixels: 1.25, lineLimit: 0.30, fadeFloor: 0.6, capShare: 0.015625, capLimit: 0.40,
                toothInner: 0.14, fringeVeil: 0.25, fringePower: 4, windowInner: 0.20, windowOuter: 0.44,
                shimmerAmplitude: shimmers[tier], rhythmAmplitude: 0.05, beatPeriod: 240, changeFrames: 24,
                starOut: 0.4, starIn: 0.6, palettes: palettes, backdrops: backdrops,
                glow: try standardGlow(tier, above: max(normal.faultCap, high.faultCap)))
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}
