// StandingWaveGardenLook — feature R03-G10-05 T-R03G1005-006 (agent A) (FR-R03G1005-001, 002, 003, 006, 008, 009;
// data-model.md §GardenLook, §GardenLookTable, §GardenPalette, §GardenVariety, §GardenPartClass; research D0, D3, D5,
// D6, D9; contract specs/r03-g10-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a Standing Wave
// Garden frame: the refusals, the palettes, the curriculum variety, the shading classes of the CPU twin, the per-tier
// look settings on top of the shared `LitLight`, `RadialGradient` and `GlowSetting`, the four-tier look table with its
// canonical encoding (the shared `LookEncoding`) and digest, and the glow graph (scaled by the variety's glow through
// the shared `GlowSetting.scaled(by:softStartAbove:)`) and governor of a tier.
//
// Validation order of a look (research D9; first failure wins, reason code "r3-g10.look"): the tier (0 … 3, `.tier`);
// the shared light (checked when it is built, its refusal prefixed "light." by
// ``GardenLook/light(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:)``); the counts of
// the arrays (five crest colours, five backdrops; the count found as the value); then the fields in schema order —
// crest colours (every channel 0 … 1, field "crestColours"), crestBase 0 … 1, crestSpan 0 … 2, solvedGain 1 … 4,
// seedCore 0 … 4, socketCore 0 … 4, warnTint 0 … 1, filmMin 100 … 800, filmMax 100 … 800 — first every non-finite
// value of that list, then each range (the shared `FieldRangeCheck.firstRefusal`); the rule filmMin < filmMax (field
// "filmMax", the value of filmMax); then filmIndex 1.0 … 2.5, filmShare 0 … 1, markCore 0 … 1, pulseAmplitude
// 0 … 0.5 (non-finite first, then ranges); the rule pulseAmplitude · 1.15 (the largest ripple) ≤ 0.5 (field
// "pulseAmplitude", its value); the beat period 60 … 720 (field "beatPeriod"); per palette in order every backdrop
// channel ≤ 0.05 (the shared `RadialGradient.firstChannel(above:prefix:)`, fields "backdrop.<palette>.inner.r" …
// ".outer.b") and the palette's outer colour, radius and falloff equal to the first palette's
// ("backdrop.<palette>.outer.r" … ".falloff"); then the glow's soft start above 0.25 (field "glow.softStart"). Shared
// refusals of a glow or a backdrop are prefixed "glow." and "backdrop.<palette>." by their builders. A variety value
// outside its curriculum range is refused by `GardenVariety` ("variety.ripple", "variety.glow", "variety.seedSize").
// Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import StandingWaveGardenCore
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a look setting, a variety or a part coding was refused. Every case carries the reason code "r3-g10.look".
///
/// Range: the three cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum GardenLookError: Error, Sendable, Equatable {
    /// The tier is outside 0 … 3: the value found.
    case tier(Int)
    /// A field is non-finite or outside its range: the field's name (for example "crestSpan", "crestColours",
    /// "filmMax", "pulseAmplitude", "beatPeriod", "backdrop.coral.inner.r", "light.keyIntensity", "glow.intensity" or
    /// "variety.glow") and the value found.
    case range(field: String, value: Double)
    /// A part's vertices could not be coded (run totals that differ from the mesh's vertex count, an index outside the
    /// level or the snapshot's records, a refused mesh builder or a refused shared `VertexCode` call): the part,
    /// "<kind> <index>".
    case codes(part: String)

    /// The stable reason code of every case: "r3-g10.look". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g10.look"
    }
}

/// The five palettes of the curriculum (research D6), in the look's crest colour and backdrop order.
///
/// Range: meadow 0, tidewater 1, dusk 2, coral 3, frost 4. Cost: O(1). Deterministic.
public enum GardenPalette: Int, Sendable, CaseIterable {
    /// The default palette: green light in a green night.
    case meadow = 0
    /// Sea-blue light in a blue night.
    case tidewater = 1
    /// Violet light in a violet night.
    case dusk = 2
    /// Warm coral light in a warm night.
    case coral = 3
    /// Ice-white light in a cold night.
    case frost = 4

    /// The palette of a curriculum entry's palette id ("meadow", "tidewater", "dusk", "coral", "frost"); any other
    /// text gives meadow (data-model.md §GardenPalette).
    ///
    /// Range: any string. Cost: O(1). Deterministic.
    public init(name: String) {
        self = GardenPalette.allCases.first { $0.name == name } ?? .meadow
    }

    /// The palette id: "meadow", "tidewater", "dusk", "coral" or "frost". Cost: O(1). Deterministic.
    public var name: String {
        switch self {
        case .meadow: return "meadow"
        case .tidewater: return "tidewater"
        case .dusk: return "dusk"
        case .coral: return "coral"
        case .frost: return "frost"
        }
    }

    /// The standard linear crest colour of the palette (research D6): meadow (0.55, 1.00, 0.60), tidewater
    /// (0.40, 0.85, 1.00), dusk (0.85, 0.65, 1.00), coral (1.00, 0.65, 0.55), frost (0.85, 0.95, 1.00).
    ///
    /// Range: every channel 0 … 1. Cost: O(1). Deterministic.
    public var standardCrest: SIMD3<Double> {
        switch self {
        case .meadow: return SIMD3<Double>(0.55, 1.00, 0.60)
        case .tidewater: return SIMD3<Double>(0.40, 0.85, 1.00)
        case .dusk: return SIMD3<Double>(0.85, 0.65, 1.00)
        case .coral: return SIMD3<Double>(1.00, 0.65, 0.55)
        case .frost: return SIMD3<Double>(0.85, 0.95, 1.00)
        }
    }

    /// The standard linear backdrop inner colour of the palette (research D6): meadow (0.010, 0.026, 0.016),
    /// tidewater (0.006, 0.020, 0.030), dusk (0.022, 0.014, 0.030), coral (0.030, 0.016, 0.012), frost
    /// (0.018, 0.022, 0.030).
    ///
    /// Range: every channel ≤ 0.05. Cost: O(1). Deterministic.
    public var standardInner: SIMD3<Double> {
        switch self {
        case .meadow: return SIMD3<Double>(0.010, 0.026, 0.016)
        case .tidewater: return SIMD3<Double>(0.006, 0.020, 0.030)
        case .dusk: return SIMD3<Double>(0.022, 0.014, 0.030)
        case .coral: return SIMD3<Double>(0.030, 0.016, 0.012)
        case .frost: return SIMD3<Double>(0.018, 0.022, 0.030)
        }
    }
}

/// The visual variety of a curriculum entry (R03-G10-03): factors on the pulse amplitude, the glow intensity and the
/// placed seed's core, each inside its curriculum range (FR-R03G1005-009).
///
/// Range: ripple 0.85 … 1.15, glow 0.8 … 1.2, seedSize 0.9 … 1.1; ``neutral`` is (1, 1, 1). Cost: O(1).
/// Deterministic.
public struct GardenVariety: Sendable, Equatable {
    /// The allowed ripple factors (on the pulse amplitude): 0.85 … 1.15.
    public static let rippleRange: ClosedRange<Double> = 0.85...1.15
    /// The allowed glow factors (on the glow intensity, capped at `GlowSetting.intensityCap`): 0.8 … 1.2.
    public static let glowRange: ClosedRange<Double> = 0.8...1.2
    /// The allowed seed size factors (on the placed seed's core): 0.9 … 1.1.
    public static let seedSizeRange: ClosedRange<Double> = 0.9...1.1
    /// The variety of a level outside the curriculum: ripple, glow and seedSize 1 (the look unscaled).
    public static let neutral: GardenVariety = GardenVariety(checkedRipple: 1, glow: 1, seedSize: 1)

    /// The factor on the pulse amplitude, 0.85 … 1.15 (1 for ``neutral``).
    public let ripple: Double
    /// The factor on the glow intensity, 0.8 … 1.2.
    public let glow: Double
    /// The factor on the placed seed's emissive core, 0.9 … 1.1.
    public let seedSize: Double

    /// A checked variety.
    ///
    /// - Parameters:
    ///   - ripple: The factor on the pulse amplitude, finite and 0.85 … 1.15.
    ///   - glow: The factor on the glow intensity, finite and 0.8 … 1.2.
    ///   - seedSize: The factor on the placed seed's core, finite and 0.9 … 1.1.
    /// - Throws: `.range(field: "variety.ripple" | "variety.glow" | "variety.seedSize", value:)` for the first
    ///   non-finite value, else the first value outside its range, in that field order.
    /// - Complexity: O(1). Deterministic.
    public init(ripple: Double, glow: Double, seedSize: Double) throws(GardenLookError) {
        let fields: [(String, Double, ClosedRange<Double>)] = [
            ("variety.ripple", ripple, GardenVariety.rippleRange),
            ("variety.glow", glow, GardenVariety.glowRange),
            ("variety.seedSize", seedSize, GardenVariety.seedSizeRange),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.init(checkedRipple: ripple, glow: glow, seedSize: seedSize)
    }

    /// The variety of a curriculum entry: its values "ripple", "glow" and "seedSize" (`GardenCurriculumEntry.variety`).
    /// An entry with a missing value or one the checked initialiser refuses gives ``neutral`` (no bundled entry does;
    /// R03-G10-03 checks the ranges).
    ///
    /// Range: any entry. Cost: O(1). Deterministic.
    public init(entry: GardenCurriculumEntry) {
        guard let ripple = entry.variety["ripple"], let glow = entry.variety["glow"],
              let seedSize = entry.variety["seedSize"] else {
            self = .neutral
            return
        }
        do throws(GardenLookError) {
            self = try GardenVariety(ripple: ripple, glow: glow, seedSize: seedSize)
        } catch {
            self = .neutral
        }
    }

    /// A variety of already checked values. Cost: O(1).
    private init(checkedRipple ripple: Double, glow: Double, seedSize: Double) {
        self.ripple = ripple
        self.glow = glow
        self.seedSize = seedSize
    }
}

/// The shading class of a fragment or part in the CPU twin (research D3, data-model.md §GardenPartClass); the backdrop
/// is shaded apart (`GardenShading.backdrop(q:look:palette:)`).
///
/// Range: metal 0 … backdrop 9. Cost: O(1). Deterministic.
public enum GardenPartClass: Int, Sendable, CaseIterable {
    /// Lit steel: end posts, the ground line, wall locks, fixed mode marks, dark sockets and any vertex whose code is
    /// past its part's count; capped at `GardenShading.metalCap`.
    case metal = 0
    /// A membrane strip: pale glass with the thin film of η plus the palette's crest colour times the crest gain of η
    /// (and the solved gain) times the pulse; the glass capped at `GardenShading.glassCap`, the emission uncapped.
    case membrane = 1
    /// An adjustable wall or a mode mark of a bed whose mode may change: pale glass without film, capped at
    /// `GardenShading.glassCap`.
    case paleGlass = 2
    /// A wall mark of the frame: soft white with the soft mark core, capped at `GardenShading.markCap`.
    case wallMark = 3
    /// A seed bead and rise whose height lies in its socket: gold with the emissive seed core times the seed size
    /// variety; no cap (the glow takes it).
    case seedPlaced = 4
    /// A seed bead and rise outside its socket: dim amber, no emission, capped at `GardenShading.cap`.
    case seedUnplaced = 5
    /// A socket post whose seed is placed: pale green with the emissive socket core; no cap.
    case socketLit = 6
    /// A thorn band the seed's rise does not sweep: dark frosted glass, capped at `GardenShading.metalCap`.
    case thornFrost = 7
    /// A thorn band the seed's rise sweeps: steel tinted towards warning red, capped at `GardenShading.cap`.
    case thornSnagged = 8
    /// The radial backdrop quad (shaded by `GardenShading.backdrop`, never by `GardenShading.linear`).
    case backdrop = 9
}

/// The look of one quality tier: the shared light, the palettes' crest colours, the crest glow by height and its
/// solved gain, the seed and socket cores, the warning tint, the membrane film, the wall mark core, the pulse, the beat
/// period, the five palette backdrops and the glow.
///
/// Range: per the spec's input schema (see the file header for the ranges and the check order). Cost: O(1).
/// Deterministic.
public struct GardenLook: Sendable, Equatable {
    /// The value a glow's soft start must lie above: 0.25, the highest luminance cap of a non-emissive class
    /// (`GardenShading` metal, glass, mark and warning caps).
    public static let softStartAbove: Double = max(GardenShading.metalCap, GardenShading.glassCap,
                                                   GardenShading.markCap, GardenShading.cap)
    /// The largest pulse amplitude after the largest ripple variety: 0.5 (pulseAmplitude · 1.15 ≤ 0.5).
    public static let pulseRippleCap: Double = 0.5
    /// The allowed beat periods in frames, 60 … 720.
    public static let beatPeriodRange: ClosedRange<Int> = 60...720
    /// The largest backdrop channel, inner and outer: 0.05 (a deep night behind the garden).
    public static let backdropChannelCap: Double = 0.05
    /// The allowed film thicknesses in nanometres, 100 … 800.
    public static let filmRange: ClosedRange<Double> = 100...800

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The linear crest colour of every palette in `GardenPalette` order, each channel 0 … 1.
    public let crestColours: [SIMD3<Double>]
    /// The crest gain at η = 0, 0 … 1.
    public let crestBase: Double
    /// The crest gain's extra from η = 0 to η = 1 (times the pulse), 0 … 2.
    public let crestSpan: Double
    /// The factor on the crest gain when the judgement is "solved", 1 … 4.
    public let solvedGain: Double
    /// The emissive core gain of a placed seed, 0 … 4 (times the seed size variety when drawn).
    public let seedCore: Double
    /// The emissive core gain of a lit socket, 0 … 4.
    public let socketCore: Double
    /// How far a snagged thorn's tint moves from steel towards warning red, 0 … 1.
    public let warnTint: Double
    /// The membrane film's thickness at η = 0 in nanometres, 100 … 800, below ``filmMax``.
    public let filmMin: Double
    /// The membrane film's thickness at η = 1 in nanometres, 100 … 800, above ``filmMin``.
    public let filmMax: Double
    /// The thin-film refractive index of the membrane glass, 1.0 … 2.5.
    public let filmIndex: Double
    /// The strength of the membrane glass's film, 0 … 1 (0: no film).
    public let filmShare: Double
    /// The soft core gain of a wall mark, 0 … 1 (kept below the glow's soft start by the mark cap).
    public let markCore: Double
    /// The standing pulse's amplitude as a fraction of the height-driven crest gain, 0 … 0.5 with
    /// pulseAmplitude · 1.15 ≤ 0.5 (0: no pulse; times the variety's ripple when drawn).
    public let pulseAmplitude: Double
    /// The beat period in frames, 60 … 720.
    public let beatPeriod: Int
    /// The backdrop of every palette in `GardenPalette` order (five shared radial gradients with the same outer
    /// colour, radius and falloff), every channel ≤ 0.05.
    public let backdrops: [RadialGradient]
    /// The glow of this tier, or nil for none (the caller bypasses effects).
    public let glow: GlowSetting?

    /// A checked look over an already checked shared light, backdrops and glow (see the file header for the order).
    ///
    /// - Parameters: as the stored fields of the same names.
    /// - Throws: `.tier` for a tier outside 0 … 3; `.range(field:value:)` for a wrong array count ("crestColours" or
    ///   "backdrops", the count found), the first non-finite or out-of-range value, filmMin not below filmMax
    ///   ("filmMax"), pulseAmplitude · 1.15 above 0.5 ("pulseAmplitude"), a period outside 60 … 720 ("beatPeriod"), a
    ///   backdrop channel above 0.05 or a backdrop shape unlike the first palette's ("backdrop.<palette>.…"), or a
    ///   glow whose soft start is not above 0.25 ("glow.softStart").
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, light: LitLight, crestColours: [SIMD3<Double>], crestBase: Double, crestSpan: Double,
                solvedGain: Double, seedCore: Double, socketCore: Double, warnTint: Double, filmMin: Double,
                filmMax: Double, filmIndex: Double, filmShare: Double, markCore: Double, pulseAmplitude: Double,
                beatPeriod: Int, backdrops: [RadialGradient], glow: GlowSetting?) throws(GardenLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let paletteCount: Int = GardenPalette.allCases.count
        guard crestColours.count == paletteCount else {
            throw .range(field: "crestColours", value: Double(crestColours.count))
        }
        guard backdrops.count == paletteCount else {
            throw .range(field: "backdrops", value: Double(backdrops.count))
        }
        let unit: ClosedRange<Double> = 0...1
        var first: [(String, Double, ClosedRange<Double>)] = []
        first.reserveCapacity(24)
        for colour in crestColours {
            for channel in [colour.x, colour.y, colour.z] {
                first.append(("crestColours", channel, unit))
            }
        }
        let gains: [(String, Double, ClosedRange<Double>)] = [
            ("crestBase", crestBase, unit), ("crestSpan", crestSpan, 0...2), ("solvedGain", solvedGain, 1...4),
            ("seedCore", seedCore, 0...4), ("socketCore", socketCore, 0...4), ("warnTint", warnTint, unit),
            ("filmMin", filmMin, GardenLook.filmRange), ("filmMax", filmMax, GardenLook.filmRange),
        ]
        first.append(contentsOf: gains)
        if let refusal = FieldRangeCheck.firstRefusal(first) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        guard filmMin < filmMax else { throw .range(field: "filmMax", value: filmMax) }
        let rest: [(String, Double, ClosedRange<Double>)] = [
            ("filmIndex", filmIndex, 1.0...2.5), ("filmShare", filmShare, unit), ("markCore", markCore, unit),
            ("pulseAmplitude", pulseAmplitude, 0...0.5),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(rest) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        let rippled: Double = pulseAmplitude * GardenVariety.rippleRange.upperBound
        guard rippled <= GardenLook.pulseRippleCap else {
            throw .range(field: "pulseAmplitude", value: pulseAmplitude)
        }
        guard GardenLook.beatPeriodRange.contains(beatPeriod) else {
            throw .range(field: "beatPeriod", value: Double(beatPeriod))
        }
        if let refusal = GardenLook.backdropRefusal(backdrops) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        if let glow, !(glow.softStart > GardenLook.softStartAbove) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.crestColours = crestColours
        self.crestBase = crestBase
        self.crestSpan = crestSpan
        self.solvedGain = solvedGain
        self.seedCore = seedCore
        self.socketCore = socketCore
        self.warnTint = warnTint
        self.filmMin = filmMin
        self.filmMax = filmMax
        self.filmIndex = filmIndex
        self.filmShare = filmShare
        self.markCore = markCore
        self.pulseAmplitude = pulseAmplitude
        self.beatPeriod = beatPeriod
        self.backdrops = backdrops
        self.glow = glow
    }

    /// The crest gain at η with the standing pulse `pulse`: (crestBase + crestSpan · clamp(η, 0, 1) · pulse) times
    /// solvedGain when `solved` (spec §Input schema "Crest glow", research D5).
    ///
    /// Range: any η (non-finite counts as 0) and pulse (non-finite counts as 1; the standard pulse lies in
    /// 1 ± pulseAmplitude · ripple); for a positive pulse the result is non-decreasing in η (US1 AC3) and lies in
    /// crestBase … (crestBase + crestSpan · pulse) · solvedGain. Cost: O(1). Deterministic.
    public func crestGain(eta: Double, pulse: Double, solved: Bool) -> Double {
        let clamped: Double = eta.isFinite ? min(max(eta, 0), 1) : 0
        let p: Double = pulse.isFinite ? pulse : 1
        let gain: Double = crestBase + crestSpan * clamped * p
        return solved ? gain * solvedGain : gain
    }

    /// The membrane film's thickness at η: filmMin + (filmMax − filmMin) · clamp(η, 0, 1) nanometres (research D5).
    ///
    /// Range: any η (non-finite counts as 0); the result lies in filmMin … filmMax. Cost: O(1). Deterministic.
    public func filmThickness(eta: Double) -> Double {
        let clamped: Double = eta.isFinite ? min(max(eta, 0), 1) : 0
        return filmMin + (filmMax - filmMin) * clamped
    }

    /// The crest colour of `palette`: `crestColours[palette.rawValue]`.
    ///
    /// Range: every palette. Cost: O(1). Deterministic.
    public func crestColour(_ palette: GardenPalette) -> SIMD3<Double> {
        crestColours[palette.rawValue]
    }

    /// The backdrop gradient of `palette`: `backdrops[palette.rawValue]`.
    ///
    /// Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: GardenPalette) -> RadialGradient {
        backdrops[palette.rawValue]
    }

    /// The glow of this look with its intensity scaled by `variety.glow` and capped at `GlowSetting.intensityCap`
    /// (1.5) through the shared `GlowSetting.scaled(by:softStartAbove:)`, or nil without a glow. Threshold, knee,
    /// radius and quality are kept, so the soft start is unchanged.
    ///
    /// Range: any variety (the factor is the checked glow 0.8 … 1.2). Cost: O(1). Deterministic.
    public func scaledGlow(variety: GardenVariety) -> GlowSetting? {
        glow?.scaled(by: variety.glow, softStartAbove: GardenLook.softStartAbove)
    }

    /// The shared effect graph of this look's glow scaled by `variety` (``scaledGlow(variety:)``,
    /// `GlowSetting.graph(reduceFlashing:)`), or nil without a glow.
    ///
    /// Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool, variety: GardenVariety = .neutral) -> EffectGraphDescription? {
        scaledGlow(variety: variety)?.graph(reduceFlashing: reduceFlashing)
    }

    /// A shared light, its refusals reported with the field prefixed "light." (`LitLight.refusal`): "light.keyLight",
    /// "light.keyIntensity", "light.ambient", "light.specularPower" or "light.specularIntensity".
    ///
    /// - Parameters:
    ///   - keyLight: The direction towards the key light, finite and non-zero (stored normalised by `LitLight`).
    ///   - keyIntensity: The key light's diffuse intensity, 0 … 4.
    ///   - ambientSky: The ambient colour for normals facing +z (linear RGB, each channel 0 … 1).
    ///   - ambientGround: The ambient colour for normals facing −z (linear RGB, each channel 0 … 1).
    ///   - specularPower: The Blinn–Phong exponent, 1 … 128.
    ///   - specularIntensity: The specular intensity, 0 … 1.
    /// - Throws: `.range(field: "light.<field>", value:)` for the shared light's refusal.
    /// - Complexity: O(1). Deterministic.
    public static func light(keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                             ambientGround: SIMD3<Double>, specularPower: Double,
                             specularIntensity: Double) throws(GardenLookError) -> LitLight {
        do throws(LitShadingError) {
            return try LitLight(keyLight: keyLight, keyIntensity: keyIntensity, ambientSky: ambientSky,
                                ambientGround: ambientGround, specularPower: specularPower,
                                specularIntensity: specularIntensity)
        } catch {
            let refusal: (field: String, value: Double) = LitLight.refusal(
                error, keyLight: keyLight, ambientSky: ambientSky, ambientGround: ambientGround)
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// A shared glow checked against this game's highest non-emissive cap: `GlowSetting(…, softStartAbove: 0.25)`,
    /// its refusals reported with the field prefixed "glow." (for example "glow.intensity" or "glow.softStart").
    ///
    /// - Parameters:
    ///   - threshold: The prefilter threshold, 0 … 16.
    ///   - knee: The soft knee, 0 … 1; `threshold · (1 − knee)` must lie above 0.25.
    ///   - intensity: The glow intensity, 0 … `GlowSetting.intensityCap` (1.5).
    ///   - radius: The blur radius, 1 … 16.
    ///   - quality: 0 (half-size blur) or 1 (quarter size).
    /// - Throws: `.range(field: "glow.<field>", value:)` for the shared setting's first refusal.
    /// - Complexity: O(1). Deterministic.
    public static func glow(threshold: Double, knee: Double, intensity: Double, radius: Int,
                            quality: Int) throws(GardenLookError) -> GlowSetting {
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: softStartAbove)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed()
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// A shared radial gradient for `palette`'s backdrop, its refusals reported with the field prefixed
    /// "backdrop.<palette>." (for example "backdrop.coral.inner.r" or "backdrop.meadow.falloff"). The 0.05 channel
    /// cap is checked by the look's initialiser.
    ///
    /// - Parameters:
    ///   - palette: The palette the gradient belongs to (names the refusal).
    ///   - inner: The linear colour at the garden's projected centre, each channel finite and 0 … 1.
    ///   - outer: The linear colour at and beyond `radius`, each channel finite and 0 … 1.
    ///   - radius: The normalised distance where the outer colour is reached, finite and > 0.
    ///   - falloff: The exponent of the blend, finite and > 0.
    /// - Throws: `.range(field: "backdrop.<palette>.<field>", value:)` for the shared gradient's first refusal.
    /// - Complexity: O(1). Deterministic.
    public static func backdrop(palette: GardenPalette, inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                                falloff: Double) throws(GardenLookError) -> RadialGradient {
        do throws(RadialGradientError) {
            return try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed("backdrop.\(palette.name).")
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// The first backdrop refusal in palette order: a channel above 0.05 ("backdrop.<palette>.inner.r" …
    /// ".outer.b"), then an outer colour, radius or falloff unlike the first palette's ("backdrop.<palette>.outer.r"
    /// … ".falloff", the value found); nil when all five are accepted. Cost: O(palettes). Deterministic.
    static func backdropRefusal(_ backdrops: [RadialGradient]) -> (field: String, value: Double)? {
        guard let first = backdrops.first else { return nil }
        for (index, gradient) in backdrops.enumerated() {
            let name: String = GardenPalette(rawValue: index)?.name ?? "palette\(index)"
            let prefix: String = "backdrop.\(name)"
            if let refusal = gradient.firstChannel(above: backdropChannelCap, prefix: prefix) {
                return refusal
            }
            let shape: [(String, Double, Double)] = [
                ("outer.r", gradient.outer.x, first.outer.x), ("outer.g", gradient.outer.y, first.outer.y),
                ("outer.b", gradient.outer.z, first.outer.z), ("radius", gradient.radius, first.radius),
                ("falloff", gradient.falloff, first.falloff),
            ]
            for (field, value, expected) in shape where value != expected {
                return (prefix + "." + field, value)
            }
        }
        return nil
    }
}

/// The four tiers of the Standing Wave Garden look and their canonical digest.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(size) to encode. Deterministic: the
/// digest is equal on every platform.
public struct GardenLookTable: Sendable, Equatable {
    /// The first line of the canonical encoding: "swg-look 1".
    static let encodingHeader: String = LookEncoding.line(["swg-look", "1"])

    /// The look of every tier (the spec's input schema, research D3, D6): the same light (key (0.35, −0.45, 0.82)
    /// normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35), the
    /// palettes' crest colours (`GardenPalette.standardCrest`), crest base 0.12 and span 0.25, solved gain 3.0, seed
    /// core 1.05, socket core 0.55, warning tint 0.8, film 250 … 520 nm at index 1.45, mark core 0.05, beat period 480
    /// and the palette backdrops (inners `GardenPalette.standardInner`, outer (0.002, 0.002, 0.006), radius 1, falloff
    /// 1.5) everywhere; film share 0.60 / 0.60 / 0.40 / 0; pulse amplitude 0.25 / 0.25 / 0.15 / 0; glow (threshold
    /// 0.55, knee 0.5, intensity 1.0 / 0.9 / 0.8, radius 8 / 6 / 4, quality 0 / 0 / 1, half / half / quarter size) on
    /// tiers 0 … 2 and none on tier 3. The constants are research D3's proposal until the probe (T-R03G1005-005).
    public static let standard: GardenLookTable = GardenLookTable(looks: (0...3).map(GardenLookTable.standardLook))

    /// The looks, exactly four, tier i at index i.
    public let looks: [GardenLook]

    /// A table; values are not checked (only `standard` is built). Cost: O(1).
    init(looks: [GardenLook]) {
        self.looks = looks
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3 (or outside the table). Cost: O(1). Deterministic.
    public func look(tier: Int) throws(GardenLookError) -> GardenLook {
        guard tier >= 0, tier <= 3, tier < looks.count else { throw .tier(tier) }
        return looks[tier]
    }

    /// The shared effect graph of `tier`'s glow with its intensity scaled by `variety.glow` and capped at 1.5
    /// (``GardenLook/scaledGlow(variety:)``), or nil when the tier has no glow (tier 3) or is outside the table.
    ///
    /// The graph is the shared `GlowSetting.graph(reduceFlashing:)`: one `emissive` pass "glow" from the scene to
    /// "out"; with `reduceFlashing` the intensity halved and the shared `flashLimit` pass writing "limited". A caller
    /// using this graph leaves `EffectScene.reduceFlashing` off, so the limiter runs once.
    ///
    /// Range: any tier and variety. Cost: O(1). Deterministic.
    public func glowGraph(tier: Int, reduceFlashing: Bool,
                          variety: GardenVariety = .neutral) -> EffectGraphDescription? {
        guard tier >= 0, tier < looks.count else { return nil }
        return looks[tier].glowGraph(reduceFlashing: reduceFlashing, variety: variety)
    }

    /// The shared frame-time governor that picks this table's tier (FR-R03G1005-010): a `FrameTimeGovernor` with one
    /// level per tier, so a governor level is a tier for ``look(tier:)``.
    ///
    /// - Parameters:
    ///   - level: the starting tier, 0 … tier count − 1 (0 is the richest).
    ///   - budget: the frame budget in seconds, finite and > 0 (default 1/60).
    /// - Throws: `FrameTimeGovernorError` for a level outside the table or an invalid budget.
    /// Cost: O(1). Deterministic; not persisted.
    public func governor(level: Int = 0, budget: Double = 1.0 / 60.0) throws(FrameTimeGovernorError)
        -> FrameTimeGovernor {
        try FrameTimeGovernor(level: level, levelCount: looks.count, budget: budget)
    }

    /// The canonical lines, each through `LookEncoding.line`: "swg-look 1", the constants line, then one line per
    /// tier in order (research D9).
    ///
    /// The constants line is `LookEncoding.constantsLine(GardenShading.canonicalConstants)` (the class constants, then
    /// the palettes' standard crest and inner colours; see there for the order). A tier line holds tier, the light
    /// (`LitLight.encodingFields`), the five crest colours (r g b each), crestBase, crestSpan, solvedGain, seedCore,
    /// socketCore, warnTint, filmMin, filmMax, filmIndex, filmShare, markCore, pulseAmplitude, beatPeriod, the five
    /// backdrops in palette order (`RadialGradient.encodingFields` each), then the glow
    /// (`GlowSetting.encodingFields`: threshold, knee, intensity, radius, quality, or the word "none"). Doubles through
    /// `LookEncoding.number` (`%.17g`, round-trip exact), integers in decimal. Cost: O(size). Deterministic:
    /// identical text on every platform.
    public func lines() -> [String] {
        var result: [String] = [Self.encodingHeader, LookEncoding.constantsLine(GardenShading.canonicalConstants)]
        for look in looks {
            result.append(Self.line(look))
        }
        return result
    }

    /// The canonical encoding: ``lines()`` concatenated (LF-terminated lines, ASCII).
    ///
    /// Cost: O(size). Deterministic: identical text on every platform.
    public func encoded() -> String {
        lines().joined()
    }

    /// The lowercase hex SHA-256 of ``encoded()`` (`LookEncoding.digest` of ``lines()``): 64 characters.
    ///
    /// Cost: O(size). Deterministic.
    public var digest: String {
        LookEncoding.digest(lines())
    }

    // MARK: Canonical encoding

    /// The canonical line of one look, LF-terminated. Cost: O(fields). Deterministic.
    private static func line(_ look: GardenLook) -> String {
        var fields: [String] = [String(look.tier)] + look.light.encodingFields
        fields += look.crestColours.map(LookEncoding.vector)
        fields += [look.crestBase, look.crestSpan, look.solvedGain, look.seedCore, look.socketCore, look.warnTint]
            .map(LookEncoding.number)
        fields += [look.filmMin, look.filmMax, look.filmIndex, look.filmShare, look.markCore, look.pulseAmplitude]
            .map(LookEncoding.number)
        fields.append(String(look.beatPeriod))
        for gradient in look.backdrops {
            fields += gradient.encodingFields
        }
        fields += GlowSetting.encodingFields(look.glow)
        return LookEncoding.line(fields)
    }

    // MARK: Standard tiers

    /// The standard key light direction before normalisation: (0.35, −0.45, 0.82).
    static let standardKey: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)

    /// The standard backdrop outer colour of every palette: (0.002, 0.002, 0.006).
    static let standardOuter: SIMD3<Double> = SIMD3<Double>(0.002, 0.002, 0.006)

    /// The standard look of `tier` (0 … 3); the values are constant and always valid.
    private static func standardLook(_ tier: Int) -> GardenLook {
        let films: [Double] = [0.60, 0.60, 0.40, 0]
        let pulses: [Double] = [0.25, 0.25, 0.15, 0]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do throws(GardenLookError) {
            let glow: GlowSetting? = tier < 3
                ? try GardenLook.glow(threshold: GardenShading.glowThreshold, knee: 0.5,
                                      intensity: glows[tier].intensity, radius: glows[tier].radius,
                                      quality: glows[tier].quality)
                : nil
            let light: LitLight = try GardenLook.light(keyLight: standardKey, keyIntensity: 0.9,
                                                       ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                                       ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                                                       specularPower: 48, specularIntensity: 0.35)
            var backdrops: [RadialGradient] = []
            backdrops.reserveCapacity(GardenPalette.allCases.count)
            for palette in GardenPalette.allCases {
                backdrops.append(try GardenLook.backdrop(palette: palette, inner: palette.standardInner,
                                                         outer: standardOuter, radius: 1, falloff: 1.5))
            }
            let colours: [SIMD3<Double>] = GardenPalette.allCases.map { $0.standardCrest }
            return try GardenLook(tier: tier, light: light, crestColours: colours, crestBase: 0.20, crestSpan: 0.19,
                                  solvedGain: 3.0, seedCore: 1.2, socketCore: 0.55, warnTint: 0.8, filmMin: 250,
                                  filmMax: 520, filmIndex: 1.45, filmShare: films[tier], markCore: 0.05,
                                  pulseAmplitude: pulses[tier], beatPeriod: 480, backdrops: backdrops, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}
