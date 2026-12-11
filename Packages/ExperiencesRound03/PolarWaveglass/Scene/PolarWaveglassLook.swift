// PolarWaveglassLook — feature R03-G09-05 T-R03G0905-003 (agent A) (FR-R03G0905-001, 002, 009, 010, 012; data-model.md
// §WaveglassLook, §WaveglassLookTable, §WaveglassPalette, §WaveglassVariety, §WaveglassPartClass; research D0, D3,
// D6, D9; plan §Implementation decisions; contract specs/r03-g09-05-glsl-lighting-and-post-processing-v/contracts/
// look.md). The look of a Polar Waveglass frame: the refusals, the palettes, the curriculum variety, the shading
// classes of the CPU twin, the per-tier look settings on top of the shared `LitLight`, `RadialGradient` and
// `GlowSetting`, the four-tier look table with its canonical encoding (the shared `LookEncoding`) and digest, and the
// glow graph (scaled by the variety's bloom) and governor of a tier.
//
// Validation order of a look (research D9; first failure wins, reason code "r3-g09.look"): the tier (0 … 3, `.tier`);
// the shared light (checked when it is built, its refusal prefixed "light." by
// ``WaveglassLook/light(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:)``); the counts
// of the arrays (five rim colours, five backdrops; the count found as the value); then the fields in schema order —
// rim colours (every channel 0 … 1, field "rimColours"), rimBase 0 … 1, rimSpan 0 … 2, solvedGain 1 … 4,
// beadCore 0 … 4, gateCore 0 … 4, warnTint 0 … 1, filmMin 100 … 800, filmMax 100 … 800 — first every non-finite value
// of that list, then each range (the shared `FieldRangeCheck.firstRefusal`); the rule filmMin < filmMax (field
// "filmMax", the value of filmMax); then filmIndex 1.0 … 2.5, filmShare 0 … 1, pointerCore 0 … 1, shimmerLength
// 0.05 … 1, shimmerAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3 (non-finite first, then ranges); the rule
// shimmerAmplitude + rhythmAmplitude ≤ 0.8 (field "amplitudeSum"); the beat period 60 … 720 (field "beatPeriod"); per
// palette in order every backdrop channel ≤ 0.05 (the shared `RadialGradient.firstChannel(above:prefix:)`, fields
// "backdrop.<palette>.inner.r" … ".outer.b") and the palette's outer colour, radius and falloff equal to the first
// palette's ("backdrop.<palette>.outer.r" … ".falloff"); then the glow's soft start above 0.25 (field
// "glow.softStart"). Shared refusals of a glow or a backdrop are prefixed "glow." and "backdrop.<palette>." by their
// builders. A variety value outside its curriculum range is refused by `WaveglassVariety` ("variety.shimmer",
// "variety.bloom", "variety.ripple"). Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import PolarWaveglassCore
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a look setting, a variety or a part coding was refused. Every case carries the reason code "r3-g09.look".
///
/// Range: the three cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum WaveglassLookError: Error, Sendable, Equatable {
    /// The tier is outside 0 … 3: the value found.
    case tier(Int)
    /// A field is non-finite or outside its range: the field's name (for example "rimSpan", "rimColours",
    /// "filmMax", "amplitudeSum", "beatPeriod", "backdrop.ember.inner.r", "light.keyIntensity", "glow.intensity" or
    /// "variety.bloom") and the value found.
    case range(field: String, value: Double)
    /// A part's vertices could not be coded (run totals that differ from the mesh's vertex count, an index outside the
    /// level or the snapshot's records, a refused mesh builder or a refused shared `VertexCode` call): the part,
    /// "<kind> <index>".
    case codes(part: String)

    /// The stable reason code of every case: "r3-g09.look". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g09.look"
    }
}

/// The five palettes of the curriculum (research D6), in the look's rim colour and backdrop order.
///
/// Range: moonglass 0, tidepool 1, nacre 2, aurora 3, ember 4. Cost: O(1). Deterministic.
public enum WaveglassPalette: Int, Sendable, CaseIterable {
    /// The default palette: pale blue light in a blue-grey night.
    case moonglass = 0
    /// Sea-green light in a teal night.
    case tidepool = 1
    /// Pearl-pink light in a warm grey night.
    case nacre = 2
    /// Green light in a green night.
    case aurora = 3
    /// Warm orange light in a brown night.
    case ember = 4

    /// The palette of a curriculum entry's palette id ("moonglass", "tidepool", "nacre", "aurora", "ember"); any
    /// other text gives moonglass (data-model.md §WaveglassPalette).
    ///
    /// Range: any string. Cost: O(1). Deterministic.
    public init(name: String) {
        self = WaveglassPalette.allCases.first { $0.name == name } ?? .moonglass
    }

    /// The palette id: "moonglass", "tidepool", "nacre", "aurora" or "ember". Cost: O(1). Deterministic.
    public var name: String {
        switch self {
        case .moonglass: return "moonglass"
        case .tidepool: return "tidepool"
        case .nacre: return "nacre"
        case .aurora: return "aurora"
        case .ember: return "ember"
        }
    }

    /// The standard linear rim colour of the palette (research D6, ember tuned by the probe T-002): moonglass
    /// (0.75, 0.85, 1.00), tidepool (0.35, 0.95, 0.85), nacre (1.00, 0.85, 0.92), aurora (0.45, 1.00, 0.55), ember
    /// (1.00, 0.70, 0.45).
    ///
    /// Range: every channel 0 … 1. Cost: O(1). Deterministic.
    public var standardRim: SIMD3<Double> {
        switch self {
        case .moonglass: return SIMD3<Double>(0.75, 0.85, 1.00)
        case .tidepool: return SIMD3<Double>(0.35, 0.95, 0.85)
        case .nacre: return SIMD3<Double>(1.00, 0.85, 0.92)
        case .aurora: return SIMD3<Double>(0.45, 1.00, 0.55)
        case .ember: return SIMD3<Double>(1.00, 0.70, 0.45)
        }
    }

    /// The standard linear backdrop inner colour of the palette (research D6): moonglass (0.016, 0.020, 0.034),
    /// tidepool (0.006, 0.024, 0.026), nacre (0.026, 0.020, 0.024), aurora (0.010, 0.026, 0.018), ember
    /// (0.032, 0.014, 0.008).
    ///
    /// Range: every channel ≤ 0.05. Cost: O(1). Deterministic.
    public var standardInner: SIMD3<Double> {
        switch self {
        case .moonglass: return SIMD3<Double>(0.016, 0.020, 0.034)
        case .tidepool: return SIMD3<Double>(0.006, 0.024, 0.026)
        case .nacre: return SIMD3<Double>(0.026, 0.020, 0.024)
        case .aurora: return SIMD3<Double>(0.010, 0.026, 0.018)
        case .ember: return SIMD3<Double>(0.032, 0.014, 0.008)
        }
    }
}

/// The visual variety of a curriculum entry (R03-G09-03): factors on the shimmer amplitude, the glow intensity and
/// the shimmer length, each inside its curriculum range (FR-R03G0905-009).
///
/// Range: shimmer 0.6 … 1.0, bloom 0.8 … 1.2, ripple 0.85 … 1.15; ``neutral`` is (1, 1, 1). Cost: O(1).
/// Deterministic.
public struct WaveglassVariety: Sendable, Equatable {
    /// The allowed shimmer factors (on the shimmer amplitude): 0.6 … 1.0.
    public static let shimmerRange: ClosedRange<Double> = 0.6...1.0
    /// The allowed bloom factors (on the glow intensity, capped at `GlowSetting.intensityCap`): 0.8 … 1.2.
    public static let bloomRange: ClosedRange<Double> = 0.8...1.2
    /// The allowed ripple factors (on the shimmer length): 0.85 … 1.15.
    public static let rippleRange: ClosedRange<Double> = 0.85...1.15
    /// The variety of a level outside the curriculum: shimmer, bloom and ripple 1 (the look unscaled).
    public static let neutral: WaveglassVariety = WaveglassVariety(checkedShimmer: 1, bloom: 1, ripple: 1)

    /// The factor on the shimmer amplitude, 0.6 … 1.0 (1 for ``neutral``).
    public let shimmer: Double
    /// The factor on the glow intensity, 0.8 … 1.2.
    public let bloom: Double
    /// The factor on the shimmer length, 0.85 … 1.15.
    public let ripple: Double

    /// A checked variety.
    ///
    /// - Parameters:
    ///   - shimmer: The factor on the shimmer amplitude, finite and 0.6 … 1.0.
    ///   - bloom: The factor on the glow intensity, finite and 0.8 … 1.2.
    ///   - ripple: The factor on the shimmer length, finite and 0.85 … 1.15.
    /// - Throws: `.range(field: "variety.shimmer" | "variety.bloom" | "variety.ripple", value:)` for the first
    ///   non-finite value, else the first value outside its range, in that field order.
    /// - Complexity: O(1). Deterministic.
    public init(shimmer: Double, bloom: Double, ripple: Double) throws(WaveglassLookError) {
        let fields: [(String, Double, ClosedRange<Double>)] = [
            ("variety.shimmer", shimmer, WaveglassVariety.shimmerRange),
            ("variety.bloom", bloom, WaveglassVariety.bloomRange),
            ("variety.ripple", ripple, WaveglassVariety.rippleRange),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.init(checkedShimmer: shimmer, bloom: bloom, ripple: ripple)
    }

    /// The variety of a curriculum entry: its values "shimmer", "bloom" and "ripple" (`PolarCurriculumEntry.variety`).
    /// An entry with a missing value or one the checked initialiser refuses gives ``neutral`` (no bundled entry does;
    /// R03-G09-03 checks the ranges).
    ///
    /// Range: any entry. Cost: O(1). Deterministic.
    public init(entry: PolarCurriculumEntry) {
        guard let shimmer = entry.variety["shimmer"], let bloom = entry.variety["bloom"],
              let ripple = entry.variety["ripple"] else {
            self = .neutral
            return
        }
        do throws(WaveglassLookError) {
            self = try WaveglassVariety(shimmer: shimmer, bloom: bloom, ripple: ripple)
        } catch {
            self = .neutral
        }
    }

    /// A variety of already checked values. Cost: O(1).
    private init(checkedShimmer shimmer: Double, bloom: Double, ripple: Double) {
        self.shimmer = shimmer
        self.bloom = bloom
        self.ripple = ripple
    }
}

/// The shading class of a fragment or part in the CPU twin (research D3, data-model.md §WaveglassPartClass); the
/// backdrop is shaded apart (`WaveglassShading.backdrop(q:look:palette:)`).
///
/// Range: metal 0 … backdrop 11. Cost: O(1). Deterministic.
public enum WaveglassPartClass: Int, Sendable, CaseIterable {
    /// Lit steel: the frame, gates that do not hold, lens locks and fixed marks, and any vertex whose code is past its
    /// part's count; capped at `WaveglassShading.metalCap`.
    case metal = 0
    /// The disk: frosted glass with the thin film of ρ(θ), capped at `WaveglassShading.glassCap`.
    case disk = 1
    /// A lens centre sphere or adjustable mark: frosted glass without film, capped at `WaveglassShading.lensCap`.
    case lensGlass = 2
    /// A twist pointer: frosted white with the soft pointer core, capped at `WaveglassShading.lensCap`.
    case pointer = 3
    /// The rim tube: the palette's rim colour times the rim gain of ρ (and the solved gain) times the shimmer;
    /// emissive, no cap.
    case rim = 4
    /// A crest bead whose gate holds: gold with the emissive bead core times the shimmer; no cap.
    case beadHeld = 5
    /// A crest bead on a gate spoke outside the window: dim amber, capped at `WaveglassShading.cap`.
    case beadMisplaced = 6
    /// A crest bead no gate wants: steel tinted towards warning red, capped at `WaveglassShading.cap`.
    case beadStray = 7
    /// A gate that holds: pale cyan with the emissive gate core; no cap.
    case gateHeld = 8
    /// A shard band the rim does not cross: dark frosted glass, capped at `WaveglassShading.metalCap`.
    case shardFrost = 9
    /// A shard band the rim crosses: steel tinted towards warning red, capped at `WaveglassShading.cap`.
    case shardCrossed = 10
    /// The radial backdrop quad (shaded by `WaveglassShading.backdrop`, never by `WaveglassShading.linear`).
    case backdrop = 11
}

/// The look of one quality tier: the shared light, the palettes' rim colours, the rim glow by radius and its solved
/// gain, the bead and gate cores, the warning tint, the disk film, the pointer core, the shimmer, the beat period, the
/// five palette backdrops and the glow.
///
/// Range: per the spec's input schema (see the file header for the ranges and the check order). Cost: O(1).
/// Deterministic.
public struct WaveglassLook: Sendable, Equatable {
    /// The value a glow's soft start must lie above: 0.25, the highest luminance cap of a non-emissive class
    /// (`WaveglassShading` metal, glass, lens and warning caps).
    public static let softStartAbove: Double = max(WaveglassShading.metalCap, WaveglassShading.glassCap,
                                                   WaveglassShading.lensCap, WaveglassShading.cap)
    /// The largest sum of shimmer and rhythm amplitude: 0.8 of the rim gain.
    public static let amplitudeSumCap: Double = 0.8
    /// The allowed beat periods in frames, 60 … 720.
    public static let beatPeriodRange: ClosedRange<Int> = 60...720
    /// The largest backdrop channel, inner and outer: 0.05 (a deep night behind the disk).
    public static let backdropChannelCap: Double = 0.05
    /// The allowed film thicknesses in nanometres, 100 … 800.
    public static let filmRange: ClosedRange<Double> = 100...800

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The linear rim colour of every palette in `WaveglassPalette` order, each channel 0 … 1.
    public let rimColours: [SIMD3<Double>]
    /// The rim gain at ρ = 0, 0 … 1.
    public let rimBase: Double
    /// The rim gain's extra from ρ = 0 to ρ = 1, 0 … 2.
    public let rimSpan: Double
    /// The factor on the rim gain when the judgement is "solved", 1 … 4.
    public let solvedGain: Double
    /// The emissive core gain of a held bead, 0 … 4.
    public let beadCore: Double
    /// The emissive core gain of a holding gate, 0 … 4.
    public let gateCore: Double
    /// How far a stray bead's or crossed shard's tint moves from steel towards warning red, 0 … 1.
    public let warnTint: Double
    /// The disk film's thickness at ρ = 0 in nanometres, 100 … 800, below ``filmMax``.
    public let filmMin: Double
    /// The disk film's thickness at ρ = 1 in nanometres, 100 … 800, above ``filmMin``.
    public let filmMax: Double
    /// The thin-film refractive index of the disk glass, 1.0 … 2.5.
    public let filmIndex: Double
    /// The strength of the disk glass's film, 0 … 1 (0: no film).
    public let filmShare: Double
    /// The soft core gain of a twist pointer, 0 … 1 (kept below the glow's soft start by the lens cap).
    public let pointerCore: Double
    /// The shimmer's wavelength as a fraction of the turn, 0.05 … 1 (times the variety's ripple when drawn).
    public let shimmerLength: Double
    /// The travelling shimmer's amplitude as a fraction of the rim gain, 0 … 0.5 (0: no shimmer; times the variety's
    /// shimmer when drawn).
    public let shimmerAmplitude: Double
    /// The rhythmic breathing's amplitude as a fraction of the rim gain, 0 … 0.3.
    public let rhythmAmplitude: Double
    /// The beat period in frames, 60 … 720.
    public let beatPeriod: Int
    /// The backdrop of every palette in `WaveglassPalette` order (five shared radial gradients with the same outer
    /// colour, radius and falloff), every channel ≤ 0.05.
    public let backdrops: [RadialGradient]
    /// The glow of this tier, or nil for none (the caller bypasses effects).
    public let glow: GlowSetting?

    /// A checked look over an already checked shared light, backdrops and glow (see the file header for the order).
    ///
    /// - Parameters: as the stored fields of the same names.
    /// - Throws: `.tier` for a tier outside 0 … 3; `.range(field:value:)` for a wrong array count ("rimColours" or
    ///   "backdrops", the count found), the first non-finite or out-of-range value, filmMin not below filmMax
    ///   ("filmMax"), an amplitude sum above 0.8 ("amplitudeSum"), a period outside 60 … 720 ("beatPeriod"), a
    ///   backdrop channel above 0.05 or a backdrop shape unlike the first palette's ("backdrop.<palette>.…"), or a
    ///   glow whose soft start is not above 0.25 ("glow.softStart").
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, light: LitLight, rimColours: [SIMD3<Double>], rimBase: Double, rimSpan: Double,
                solvedGain: Double, beadCore: Double, gateCore: Double, warnTint: Double, filmMin: Double,
                filmMax: Double, filmIndex: Double, filmShare: Double, pointerCore: Double, shimmerLength: Double,
                shimmerAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int, backdrops: [RadialGradient],
                glow: GlowSetting?) throws(WaveglassLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let paletteCount: Int = WaveglassPalette.allCases.count
        guard rimColours.count == paletteCount else {
            throw .range(field: "rimColours", value: Double(rimColours.count))
        }
        guard backdrops.count == paletteCount else {
            throw .range(field: "backdrops", value: Double(backdrops.count))
        }
        let unit: ClosedRange<Double> = 0...1
        var first: [(String, Double, ClosedRange<Double>)] = []
        first.reserveCapacity(24)
        for colour in rimColours {
            for channel in [colour.x, colour.y, colour.z] {
                first.append(("rimColours", channel, unit))
            }
        }
        let gains: [(String, Double, ClosedRange<Double>)] = [
            ("rimBase", rimBase, unit), ("rimSpan", rimSpan, 0...2), ("solvedGain", solvedGain, 1...4),
            ("beadCore", beadCore, 0...4), ("gateCore", gateCore, 0...4), ("warnTint", warnTint, unit),
            ("filmMin", filmMin, WaveglassLook.filmRange), ("filmMax", filmMax, WaveglassLook.filmRange),
        ]
        first.append(contentsOf: gains)
        if let refusal = FieldRangeCheck.firstRefusal(first) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        guard filmMin < filmMax else { throw .range(field: "filmMax", value: filmMax) }
        let rest: [(String, Double, ClosedRange<Double>)] = [
            ("filmIndex", filmIndex, 1.0...2.5), ("filmShare", filmShare, unit), ("pointerCore", pointerCore, unit),
            ("shimmerLength", shimmerLength, 0.05...1), ("shimmerAmplitude", shimmerAmplitude, 0...0.5),
            ("rhythmAmplitude", rhythmAmplitude, 0...0.3),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(rest) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        let sum: Double = shimmerAmplitude + rhythmAmplitude
        guard sum <= WaveglassLook.amplitudeSumCap else { throw .range(field: "amplitudeSum", value: sum) }
        guard WaveglassLook.beatPeriodRange.contains(beatPeriod) else {
            throw .range(field: "beatPeriod", value: Double(beatPeriod))
        }
        if let refusal = WaveglassLook.backdropRefusal(backdrops) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        if let glow, !(glow.softStart > WaveglassLook.softStartAbove) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.rimColours = rimColours
        self.rimBase = rimBase
        self.rimSpan = rimSpan
        self.solvedGain = solvedGain
        self.beadCore = beadCore
        self.gateCore = gateCore
        self.warnTint = warnTint
        self.filmMin = filmMin
        self.filmMax = filmMax
        self.filmIndex = filmIndex
        self.filmShare = filmShare
        self.pointerCore = pointerCore
        self.shimmerLength = shimmerLength
        self.shimmerAmplitude = shimmerAmplitude
        self.rhythmAmplitude = rhythmAmplitude
        self.beatPeriod = beatPeriod
        self.backdrops = backdrops
        self.glow = glow
    }

    /// The rim gain at relative radius ρ: (rimBase + rimSpan · clamp(ρ, 0, 1)) times solvedGain when `solved`
    /// (spec §Input schema "Rim glow").
    ///
    /// Range: any ρ (non-finite counts as 0); the result lies in rimBase … (rimBase + rimSpan) · solvedGain and is
    /// non-decreasing in ρ (US1 AC3). Cost: O(1). Deterministic.
    public func rimGain(rho: Double, solved: Bool) -> Double {
        let clamped: Double = rho.isFinite ? min(max(rho, 0), 1) : 0
        let gain: Double = rimBase + rimSpan * clamped
        return solved ? gain * solvedGain : gain
    }

    /// The disk film's thickness at relative radius ρ: filmMin + (filmMax − filmMin) · clamp(ρ, 0, 1) nanometres
    /// (research D5).
    ///
    /// Range: any ρ (non-finite counts as 0); the result lies in filmMin … filmMax. Cost: O(1). Deterministic.
    public func filmThickness(rho: Double) -> Double {
        let clamped: Double = rho.isFinite ? min(max(rho, 0), 1) : 0
        return filmMin + (filmMax - filmMin) * clamped
    }

    /// The rim colour of `palette`: `rimColours[palette.rawValue]`.
    ///
    /// Range: every palette. Cost: O(1). Deterministic.
    public func rimColour(_ palette: WaveglassPalette) -> SIMD3<Double> {
        rimColours[palette.rawValue]
    }

    /// The backdrop gradient of `palette`: `backdrops[palette.rawValue]`.
    ///
    /// Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: WaveglassPalette) -> RadialGradient {
        backdrops[palette.rawValue]
    }

    /// The glow of this look with its intensity scaled by `variety.bloom` and capped at `GlowSetting.intensityCap`
    /// (1.5), or nil without a glow. Threshold, knee, radius and quality are kept, so the soft start is unchanged.
    ///
    /// Range: any variety (the factor is the checked bloom 0.8 … 1.2). Cost: O(1). Deterministic.
    public func scaledGlow(variety: WaveglassVariety) -> GlowSetting? {
        guard let glow = self.glow else { return nil }
        let intensity: Double = min(glow.intensity * variety.bloom, GlowSetting.intensityCap)
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: glow.threshold, knee: glow.knee, intensity: intensity,
                                   radius: glow.radius, quality: glow.quality,
                                   softStartAbove: WaveglassLook.softStartAbove)
        } catch {
            // Unreachable for a checked look (only the intensity changes, within its cap); keep the tier's glow.
            return glow
        }
    }

    /// The shared effect graph of this look's glow scaled by `variety` (``scaledGlow(variety:)``,
    /// `GlowSetting.graph(reduceFlashing:)`), or nil without a glow.
    ///
    /// Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool, variety: WaveglassVariety = .neutral) -> EffectGraphDescription? {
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
                             specularIntensity: Double) throws(WaveglassLookError) -> LitLight {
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
                            quality: Int) throws(WaveglassLookError) -> GlowSetting {
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: softStartAbove)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed()
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// A shared radial gradient for `palette`'s backdrop, its refusals reported with the field prefixed
    /// "backdrop.<palette>." (for example "backdrop.ember.inner.r" or "backdrop.moonglass.falloff"). The 0.05 channel
    /// cap is checked by the look's initialiser.
    ///
    /// - Parameters:
    ///   - palette: The palette the gradient belongs to (names the refusal).
    ///   - inner: The linear colour at the disk's projected centre, each channel finite and 0 … 1.
    ///   - outer: The linear colour at and beyond `radius`, each channel finite and 0 … 1.
    ///   - radius: The normalised distance where the outer colour is reached, finite and > 0.
    ///   - falloff: The exponent of the blend, finite and > 0.
    /// - Throws: `.range(field: "backdrop.<palette>.<field>", value:)` for the shared gradient's first refusal.
    /// - Complexity: O(1). Deterministic.
    public static func backdrop(palette: WaveglassPalette, inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                                falloff: Double) throws(WaveglassLookError) -> RadialGradient {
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
            let name: String = WaveglassPalette(rawValue: index)?.name ?? "palette\(index)"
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

/// The four tiers of the Polar Waveglass look and their canonical digest.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(size) to encode. Deterministic: the
/// digest is equal on every platform.
public struct WaveglassLookTable: Sendable, Equatable {
    /// The first line of the canonical encoding: "pw-look 1".
    static let encodingHeader: String = LookEncoding.line(["pw-look", "1"])

    /// The look of every tier (the spec's input schema, research D3, D6, plan §Implementation decisions): the same
    /// light (key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04),
    /// specular 48 / 0.35), the palettes' rim colours (`WaveglassPalette.standardRim`), rim base 0.12 and span 0.20,
    /// solved gain 3.5, bead core 1.05, gate core 0.55, warning tint 0.8, film 250 … 520 nm at index 1.45, pointer
    /// core 0.05, shimmer length 0.30, beat period 480 and the palette backdrops (inners
    /// `WaveglassPalette.standardInner`, outer (0.002, 0.002, 0.006), radius 1, falloff 1.5) everywhere; film share
    /// 0.60 / 0.60 / 0.40 / 0; shimmer amplitude 0.25 / 0.25 / 0.15 / 0; rhythm amplitude 0.10 / 0.10 / 0.08 / 0.08;
    /// glow (threshold 0.55, knee 0.5, intensity 1.0 / 0.9 / 0.8, radius 8 / 6 / 4, quality 0 / 0 / 1, half / half /
    /// quarter size) on tiers 0 … 2 and none on tier 3.
    public static let standard: WaveglassLookTable = WaveglassLookTable(
        looks: (0...3).map(WaveglassLookTable.standardLook))

    /// The looks, exactly four, tier i at index i.
    public let looks: [WaveglassLook]

    /// A table; values are not checked (only `standard` is built). Cost: O(1).
    init(looks: [WaveglassLook]) {
        self.looks = looks
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3 (or outside the table). Cost: O(1). Deterministic.
    public func look(tier: Int) throws(WaveglassLookError) -> WaveglassLook {
        guard tier >= 0, tier <= 3, tier < looks.count else { throw .tier(tier) }
        return looks[tier]
    }

    /// The shared effect graph of `tier`'s glow with its intensity scaled by `variety.bloom` and capped at 1.5
    /// (``WaveglassLook/scaledGlow(variety:)``), or nil when the tier has no glow (tier 3) or is outside the table.
    ///
    /// The graph is the shared `GlowSetting.graph(reduceFlashing:)`: one `emissive` pass "glow" from the scene to
    /// "out"; with `reduceFlashing` the intensity halved and the shared `flashLimit` pass writing "limited". A caller
    /// using this graph leaves `EffectScene.reduceFlashing` off, so the limiter runs once.
    ///
    /// Range: any tier and variety. Cost: O(1). Deterministic.
    public func glowGraph(tier: Int, reduceFlashing: Bool,
                          variety: WaveglassVariety = .neutral) -> EffectGraphDescription? {
        guard tier >= 0, tier < looks.count else { return nil }
        return looks[tier].glowGraph(reduceFlashing: reduceFlashing, variety: variety)
    }

    /// The shared frame-time governor that picks this table's tier (FR-R03G0905-010): a `FrameTimeGovernor` with one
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

    /// The canonical lines, each through `LookEncoding.line`: "pw-look 1", the constants line, then one line per
    /// tier in order (research D9).
    ///
    /// The constants line is `LookEncoding.constantsLine(WaveglassShading.canonicalConstants)` (the class constants,
    /// then the palettes' standard rim and inner colours; see there for the order). A tier line holds tier, the light
    /// (`LitLight.encodingFields`), the five rim colours (r g b each), rimBase, rimSpan, solvedGain, beadCore,
    /// gateCore, warnTint, filmMin, filmMax, filmIndex, filmShare, pointerCore, shimmerLength, shimmerAmplitude,
    /// rhythmAmplitude, beatPeriod, the five backdrops in palette order (`RadialGradient.encodingFields` each), then
    /// the glow (`GlowSetting.encodingFields`: threshold, knee, intensity, radius, quality, or the word "none").
    /// Doubles through `LookEncoding.number` (`%.17g`, round-trip exact), integers in decimal. Cost: O(size).
    /// Deterministic: identical text on every platform.
    public func lines() -> [String] {
        var result: [String] = [Self.encodingHeader, LookEncoding.constantsLine(WaveglassShading.canonicalConstants)]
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
    private static func line(_ look: WaveglassLook) -> String {
        var fields: [String] = [String(look.tier)] + look.light.encodingFields
        fields += look.rimColours.map(LookEncoding.vector)
        fields += [look.rimBase, look.rimSpan, look.solvedGain, look.beadCore, look.gateCore, look.warnTint]
            .map(LookEncoding.number)
        fields += [look.filmMin, look.filmMax, look.filmIndex, look.filmShare, look.pointerCore]
            .map(LookEncoding.number)
        fields += [look.shimmerLength, look.shimmerAmplitude, look.rhythmAmplitude].map(LookEncoding.number)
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
    private static func standardLook(_ tier: Int) -> WaveglassLook {
        let films: [Double] = [0.60, 0.60, 0.40, 0]
        let shimmers: [Double] = [0.25, 0.25, 0.15, 0]
        let rhythms: [Double] = [0.10, 0.10, 0.08, 0.08]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do throws(WaveglassLookError) {
            let glow: GlowSetting? = tier < 3
                ? try WaveglassLook.glow(threshold: WaveglassShading.glowThreshold, knee: 0.5,
                                         intensity: glows[tier].intensity, radius: glows[tier].radius,
                                         quality: glows[tier].quality)
                : nil
            let light: LitLight = try WaveglassLook.light(keyLight: standardKey, keyIntensity: 0.9,
                                                          ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                                          ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                                                          specularPower: 48, specularIntensity: 0.35)
            var backdrops: [RadialGradient] = []
            backdrops.reserveCapacity(WaveglassPalette.allCases.count)
            for palette in WaveglassPalette.allCases {
                backdrops.append(try WaveglassLook.backdrop(palette: palette, inner: palette.standardInner,
                                                            outer: standardOuter, radius: 1, falloff: 1.5))
            }
            let colours: [SIMD3<Double>] = WaveglassPalette.allCases.map { $0.standardRim }
            return try WaveglassLook(tier: tier, light: light, rimColours: colours, rimBase: 0.12, rimSpan: 0.20,
                                     solvedGain: 3.5, beadCore: 1.05, gateCore: 0.55, warnTint: 0.8, filmMin: 250,
                                     filmMax: 520, filmIndex: 1.45, filmShare: films[tier], pointerCore: 0.05,
                                     shimmerLength: 0.30, shimmerAmplitude: shimmers[tier],
                                     rhythmAmplitude: rhythms[tier], beatPeriod: 480, backdrops: backdrops,
                                     glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}
