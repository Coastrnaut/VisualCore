// PhotonOrchardLook — feature R03-G17-05 T-R03G1705-033 (agent B) (FR-R03G1705-009, 011; data-model.md
// §OrchardLook, §OrchardLookTable, §OrchardPalette, §OrchardVariety, §OrchardPartClass, §OrchardProgram; research D3,
// D6, D7, D9, D15; contract specs/r03-g17-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a lit
// Photon Orchard frame: the refusals, the five backdrop palettes, the curriculum variety, the per-tier look on top of
// the shared `LitLight`, `RadialGradient` and `GlowSetting`, the four-tier table with its canonical encoding (the
// shared `LookEncoding`) and digest, the glow graph and the governor of a tier, the surface classes of the CPU twin
// and the GLSL program of each part kind.
//
// Validation order of a look (research D9; first failure wins, reason code "r3-g17.look"): the tier (0 … 3, `.tier`);
// every non-finite field in schema order; the shared light (checked when it is built, its refusal prefixed "light." by
// `OrchardLook.light(…)`); the ranges lanternTint, prismTint 0 … 1, prismAlpha 0.35 … 0.6, warnTint 0 … 1, fruitCore,
// crownCore 0 … 2, beamCore 0 … 4, pointerCore, badgeCore 0 … 1, tailLevel 0 … 0.5, filmMin and filmMax 100 … 800; the
// rule filmMin < filmMax (field "filmOrder", the value of filmMin); filmIndex 1.2 … 2 (outside it the shared thin film
// refuses while its GLSL clamps), filmShare 0 … 1, pulseLength 0.05 … 1, pulseAmplitude 0 … 0.5, rhythmAmplitude 0 …
// 0.3; the rule pulseAmplitude + rhythmAmplitude ≤ 0.8 ("amplitudeSum"); beatPeriod 60 … 720; the number of backdrops
// (five, "backdrops"); per palette in order every channel ≤ 0.05 ("backdrop.<palette>.inner.r" … ".outer.b"), then its
// outer colour, radius and falloff equal to the first palette's; last the glow's soft start above 0.25
// ("glow.softStart"). Shared refusals of a glow or a backdrop are prefixed "glow." and "backdrop.<palette>." by their
// builders. Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import PhotonOrchardCore
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a Photon Orchard look, variety, part coding or beam knot table was refused (reason code "r3-g17.look").
///
/// Range: the four cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum OrchardLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field ("lanternTint", "light.keyIntensity", "backdrop.dusk.inner.r", "glow.softStart",
    /// "filmOrder", "amplitudeSum", "tailLevel", "variety.fruitGlow", …) and the value found (NaN stays NaN).
    case range(field: String, value: Double)
    /// A part whose codes cannot be built ("emitters", "fruits", "prism 2", "flares").
    case codes(part: String)
    /// A beam part whose vertex count does not match its record's bends at the snapshot's detail row.
    case knots(beam: Int)

    /// "r3-g17.look" for every case. Range: one constant. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g17.look" }
}

/// The five backdrop palettes of the curriculum, in encoding order (`PhotonOrchardCompiler.varietySpec` order); the raw
/// value is the curriculum's palette id.
///
/// Range: dawn 0, verdant 1, prism 2, dusk 3, aurora 4 (``index``). Cost: O(1). Deterministic.
public enum OrchardPalette: String, Sendable, CaseIterable {
    /// Warm, green, violet, magenta and teal nights, in encoding order.
    case dawn, verdant, prism, dusk, aurora

    /// The position in `allCases`, 0 … 4: the order of ``OrchardLook/backdrops`` and of the encoding. Cost: O(1).
    /// Deterministic.
    public var index: Int {
        switch self {
        case .dawn: return 0
        case .verdant: return 1
        case .prism: return 2
        case .dusk: return 3
        case .aurora: return 4
        }
    }

    /// The palette named `name`; prism for an unknown name. Range: any string. Cost: O(1). Deterministic.
    public init(name: String) {
        self = OrchardPalette(rawValue: name) ?? .prism
    }

    /// The standard linear backdrop inner colour of the palette (spec §Input schema). Range: every channel ≤ 0.05.
    /// Cost: O(1). Deterministic.
    var standardInner: SIMD3<Double> {
        switch self {
        case .dawn: return SIMD3<Double>(0.034, 0.020, 0.014)
        case .verdant: return SIMD3<Double>(0.010, 0.030, 0.014)
        case .prism: return SIMD3<Double>(0.020, 0.016, 0.036)
        case .dusk: return SIMD3<Double>(0.030, 0.014, 0.026)
        case .aurora: return SIMD3<Double>(0.008, 0.030, 0.028)
        }
    }
}

/// The three checked variety values of a curriculum entry (`PhotonOrchardCompiler.varietySpec` ranges).
///
/// Range: fruitGlow 0.8 … 1.2, glassSheen 0.85 … 1.15, beamPulse 0.9 … 1.1; `neutral` is (1, 1, 1). Cost: O(1).
/// Deterministic.
public struct OrchardVariety: Sendable, Equatable {
    /// The allowed crystal and crown emission factors: 0.8 … 1.2.
    static let fruitGlowRange: ClosedRange<Double> = 0.8...1.2
    /// The allowed film share factors: 0.85 … 1.15.
    static let glassSheenRange: ClosedRange<Double> = 0.85...1.15
    /// The allowed pulse length factors: 0.9 … 1.1.
    static let beamPulseRange: ClosedRange<Double> = 0.9...1.1

    /// Crystal and crown emission factor, 0.8 … 1.2 ("fruitGlow").
    public let fruitGlow: Double
    /// Film share factor, 0.85 … 1.15 ("glassSheen").
    public let glassSheen: Double
    /// Pulse length factor, 0.9 … 1.1 ("beamPulse").
    public let beamPulse: Double

    /// Checked values. - Throws: `.range(field: "variety.<name>", value:)` for the first non-finite value, else the
    /// first value outside its range, in the order fruitGlow, glassSheen, beamPulse. Cost: O(1). Deterministic.
    public init(fruitGlow: Double, glassSheen: Double, beamPulse: Double) throws(OrchardLookError) {
        let fields: [(String, Double, ClosedRange<Double>)] = [
            ("variety.fruitGlow", fruitGlow, OrchardVariety.fruitGlowRange),
            ("variety.glassSheen", glassSheen, OrchardVariety.glassSheenRange),
            ("variety.beamPulse", beamPulse, OrchardVariety.beamPulseRange),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.init(checkedFruitGlow: fruitGlow, glassSheen: glassSheen, beamPulse: beamPulse)
    }

    /// (1, 1, 1): a level outside the curriculum. Range: the look unscaled. Cost: O(1). Deterministic.
    public static let neutral: OrchardVariety = OrchardVariety(checkedFruitGlow: 1, glassSheen: 1, beamPulse: 1)

    /// The entry's values, or ``neutral`` when `entry` is nil or any value is missing or refused (never throws).
    ///
    /// Range: any entry (`PhotonCurriculumEntry.variety` keys "fruitGlow", "glassSheen", "beamPulse"). Cost: O(1).
    /// Deterministic.
    public init(entry: PhotonCurriculumEntry?) {
        guard let entry, let fruitGlow = entry.variety["fruitGlow"], let glassSheen = entry.variety["glassSheen"],
              let beamPulse = entry.variety["beamPulse"] else {
            self = .neutral
            return
        }
        do throws(OrchardLookError) {
            self = try OrchardVariety(fruitGlow: fruitGlow, glassSheen: glassSheen, beamPulse: beamPulse)
        } catch {
            self = .neutral
        }
    }

    /// A variety of already checked values. Range: values inside their ranges. Cost: O(1). Deterministic.
    private init(checkedFruitGlow fruitGlow: Double, glassSheen: Double, beamPulse: Double) {
        self.fruitGlow = fruitGlow
        self.glassSheen = glassSheen
        self.beamPulse = beamPulse
    }
}

/// The look of one quality tier: light, tints, cores, film, pulse, beat, five backdrops and the glow.
///
/// Range: per field below; the check order is in the file header. Cost: O(1) to hold and read. Deterministic.
public struct OrchardLook: Sendable, Equatable {
    /// The value a glow's soft start must lie above: 0.25, the largest luminance cap of a class that must not glow.
    static let softStartAbove: Double = max(OrchardShading.cap, OrchardShading.metalCap, OrchardShading.glassCap,
                                            OrchardShading.darkGlassCap)
    /// The largest sum of pulse and rhythm amplitude: 0.8.
    static let amplitudeSumCap: Double = 0.8
    /// The allowed beat periods, 60 … 720 frames.
    static let beatPeriodRange: ClosedRange<Int> = 60...720
    /// The largest backdrop channel, inner and outer: 0.05.
    static let backdropChannelCap: Double = 0.05
    /// The allowed film thicknesses, 100 … 800 nm.
    static let filmRange: ClosedRange<Double> = 100...800

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular terms.
    public let light: LitLight
    /// The lanterns' glass share towards their hue, 0 … 1.
    public let lanternTint: Double
    /// The prism bodies' glass share towards frosted white, 0 … 1.
    public let prismTint: Double
    /// The opacity of prismLit and prismDark, 0.35 … 0.6 (research D15; 0.50 on every standard tier).
    public let prismAlpha: Double
    /// The warn colour's share from steel towards red, 0 … 1.
    public let warnTint: Double
    /// The ripe crystals' levelled luminance before fruitGlow, 0 … 2.
    public let fruitCore: Double
    /// The full crowns' levelled luminance before fruitGlow, 0 … 2.
    public let crownCore: Double
    /// The beams' lamp core before the pulse and the fade, 0 … 4.
    public let beamCore: Double
    /// The turnable pointers' lamp core, 0 … 1.
    public let pointerCore: Double
    /// The lamp core of badges and of the warn class, 0 … 1.
    public let badgeCore: Double
    /// The share of a lost beam's core left at its end, 0 … 0.5.
    public let tailLevel: Double
    /// The film thickness at the foot of a prism body, 100 … 800 nm, below ``filmMax``.
    public let filmMin: Double
    /// The film thickness at the top of a prism body and on every lantern, 100 … 800 nm.
    public let filmMax: Double
    /// The film's refractive index, 1.2 … 2 (the shared thin film's own range).
    public let filmIndex: Double
    /// The film's share before glassSheen, 0 … 1.
    public let filmShare: Double
    /// The pulse length before beamPulse, 0.05 … 1 of a beam.
    public let pulseLength: Double
    /// The travelling pulse's amplitude, 0 … 0.5.
    public let pulseAmplitude: Double
    /// The breathing amplitude, 0 … 0.3; with ``pulseAmplitude`` at most 0.8.
    public let rhythmAmplitude: Double
    /// The beat period, 60 … 720 frames.
    public let beatPeriod: Int
    /// Five backdrops in `OrchardPalette.allCases` order: every channel ≤ 0.05, one outer colour, radius and falloff.
    public let backdrops: [RadialGradient]
    /// The shared glow setting; nil at tier 3.
    public let glow: GlowSetting?

    /// A checked look; a number of backdrops other than five is refused as "backdrops" (research D9).
    ///
    /// - Throws: `OrchardLookError`, the first refusal in the order of research D9 (file header).
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, light: LitLight, lanternTint: Double, prismTint: Double, prismAlpha: Double,
                warnTint: Double,
                fruitCore: Double, crownCore: Double, beamCore: Double, pointerCore: Double, badgeCore: Double,
                tailLevel: Double, filmMin: Double, filmMax: Double, filmIndex: Double, filmShare: Double,
                pulseLength: Double, pulseAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
                backdrops: [RadialGradient], glow: GlowSetting?) throws(OrchardLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let unit: ClosedRange<Double> = 0...1
        let first: [(String, Double, ClosedRange<Double>)] = [
            ("lanternTint", lanternTint, unit), ("prismTint", prismTint, unit), ("prismAlpha", prismAlpha, 0.35...0.6),
            ("warnTint", warnTint, unit), ("fruitCore", fruitCore, 0...2), ("crownCore", crownCore, 0...2),
            ("beamCore", beamCore, 0...4), ("pointerCore", pointerCore, unit), ("badgeCore", badgeCore, unit),
            ("tailLevel", tailLevel, 0...0.5), ("filmMin", filmMin, OrchardLook.filmRange),
            ("filmMax", filmMax, OrchardLook.filmRange),
        ]
        let rest: [(String, Double, ClosedRange<Double>)] = [
            ("filmIndex", filmIndex, 1.2...2.0), ("filmShare", filmShare, unit), ("pulseLength", pulseLength, 0.05...1),
            ("pulseAmplitude", pulseAmplitude, 0...0.5), ("rhythmAmplitude", rhythmAmplitude, 0...0.3),
        ]
        var finite: [(String, Double)] = []
        finite.reserveCapacity(first.count + rest.count)
        for field in first { finite.append((field.0, field.1)) }
        for field in rest { finite.append((field.0, field.1)) }
        if let refusal = FieldRangeCheck.firstNonFinite(finite) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        if let refusal = FieldRangeCheck.firstOutOfRange(first) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        guard filmMin < filmMax else { throw .range(field: "filmOrder", value: filmMin) }
        if let refusal = FieldRangeCheck.firstOutOfRange(rest) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        let sum: Double = pulseAmplitude + rhythmAmplitude
        guard sum <= OrchardLook.amplitudeSumCap else { throw .range(field: "amplitudeSum", value: sum) }
        guard OrchardLook.beatPeriodRange.contains(beatPeriod) else {
            throw .range(field: "beatPeriod", value: Double(beatPeriod))
        }
        guard backdrops.count == OrchardPalette.allCases.count else {
            throw .range(field: "backdrops", value: Double(backdrops.count))
        }
        if let refusal = OrchardLook.backdropRefusal(backdrops) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        if let glow, !(glow.softStart > OrchardLook.softStartAbove) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.lanternTint = lanternTint
        self.prismTint = prismTint
        self.prismAlpha = prismAlpha
        self.warnTint = warnTint
        self.fruitCore = fruitCore
        self.crownCore = crownCore
        self.beamCore = beamCore
        self.pointerCore = pointerCore
        self.badgeCore = badgeCore
        self.tailLevel = tailLevel
        self.filmMin = filmMin
        self.filmMax = filmMax
        self.filmIndex = filmIndex
        self.filmShare = filmShare
        self.pulseLength = pulseLength
        self.pulseAmplitude = pulseAmplitude
        self.rhythmAmplitude = rhythmAmplitude
        self.beatPeriod = beatPeriod
        self.backdrops = backdrops
        self.glow = glow
    }

    /// The palette's backdrop, `backdrops[palette.index]`. Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: OrchardPalette) -> RadialGradient {
        backdrops[palette.index]
    }

    /// fruitCore · variety.fruitGlow (0.56 … 0.84 at the standard values). Range: 0 … 2.4. Cost: O(1). Deterministic.
    public func fruitLevel(variety: OrchardVariety) -> Double {
        fruitCore * variety.fruitGlow
    }

    /// crownCore · variety.fruitGlow. Range: 0 … 2.4. Cost: O(1). Deterministic.
    public func crownLevel(variety: OrchardVariety) -> Double {
        crownCore * variety.fruitGlow
    }

    /// filmShare · variety.glassSheen, clamped to 0 … 1. Cost: O(1). Deterministic.
    public func filmShare(variety: OrchardVariety) -> Double {
        min(max(filmShare * variety.glassSheen, 0), 1)
    }

    /// pulseLength · variety.beamPulse. Range: 0.045 … 1.1. Cost: O(1). Deterministic.
    public func pulseLength(variety: OrchardVariety) -> Double {
        pulseLength * variety.beamPulse
    }

    /// The glow graph (nil at tier 3): the shared `GlowSetting.graph(reduceFlashing:)`; Reduce Flashing halves the
    /// intensity (0.50, 0.45, 0.40 at the standard values) and adds the shared flash limit. No variety scales the glow.
    ///
    /// Range: one or two passes, or nil. Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }

    /// The canonical encoding line of this tier (research D9), LF-terminated through `LookEncoding.line`: tier,
    /// `LitLight.encodingFields`, lanternTint, prismTint, prismAlpha, warnTint, fruitCore, crownCore, beamCore,
    /// pointerCore, badgeCore, tailLevel, filmMin, filmMax, filmIndex, filmShare, pulseLength, pulseAmplitude,
    /// rhythmAmplitude, beatPeriod (decimal), the five backdrops' `encodingFields` in palette order and
    /// `GlowSetting.encodingFields` ("none" without a glow).
    ///
    /// Range: 76 fields with a glow, 72 without. Cost: O(fields). Deterministic: identical text on every platform.
    public var encodingLine: String {
        var fields: [String] = [String(tier)] + light.encodingFields
        let numbers: [Double] = [
            lanternTint, prismTint, prismAlpha, warnTint, fruitCore, crownCore, beamCore, pointerCore, badgeCore,
            tailLevel, filmMin, filmMax, filmIndex, filmShare, pulseLength, pulseAmplitude, rhythmAmplitude,
        ]
        for value in numbers { fields.append(LookEncoding.number(value)) }
        fields.append(String(beatPeriod))
        for gradient in backdrops { fields += gradient.encodingFields }
        fields += GlowSetting.encodingFields(glow)
        return LookEncoding.line(fields)
    }

    /// A shared light, its refusals reported with the field prefixed "light." (`LitLight.refusal`): "light.keyLight",
    /// "light.keyIntensity", "light.ambient", "light.specularPower" or "light.specularIntensity".
    ///
    /// - Throws: `.range(field: "light.<field>", value:)` for the shared light's refusal.
    /// - Complexity: O(1). Deterministic.
    static func light(keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                      ambientGround: SIMD3<Double>, specularPower: Double,
                      specularIntensity: Double) throws(OrchardLookError) -> LitLight {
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

    /// A shared glow checked against the largest cap: `GlowSetting(…, softStartAbove: 0.25)`, its refusals reported
    /// with the field prefixed "glow." (for example "glow.intensity" or "glow.softStart").
    ///
    /// - Throws: `.range(field: "glow.<field>", value:)` for the shared setting's first refusal.
    /// - Complexity: O(1). Deterministic.
    static func glow(threshold: Double, knee: Double, intensity: Double, radius: Int,
                     quality: Int) throws(OrchardLookError) -> GlowSetting {
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: softStartAbove)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed()
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// A shared radial gradient for `palette`'s backdrop, its refusals reported with the field prefixed
    /// "backdrop.<palette>." (for example "backdrop.dusk.inner.r"). The 0.05 channel cap is checked by the look.
    ///
    /// - Throws: `.range(field: "backdrop.<palette>.<field>", value:)` for the shared gradient's first refusal.
    /// - Complexity: O(1). Deterministic.
    static func backdrop(palette: OrchardPalette, inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                         falloff: Double) throws(OrchardLookError) -> RadialGradient {
        do throws(RadialGradientError) {
            return try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed("backdrop.\(palette.rawValue).")
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// The first backdrop refusal in palette order: a channel above 0.05 ("backdrop.<palette>.inner.r" … ".outer.b"),
    /// then an outer colour, radius or falloff unlike the first palette's (the value found); nil when all are accepted.
    ///
    /// Range: five gradients. Cost: O(palettes). Deterministic.
    static func backdropRefusal(_ backdrops: [RadialGradient]) -> (field: String, value: Double)? {
        guard let first = backdrops.first else { return nil }
        for (palette, gradient) in zip(OrchardPalette.allCases, backdrops) {
            let prefix: String = "backdrop.\(palette.rawValue)"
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

/// The four tiers, their digest and the frame-time governor.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(fields) to encode. Deterministic: the
/// digest is equal on every platform.
public struct OrchardLookTable: Sendable, Equatable {
    /// The first line of the canonical encoding: "po-look 1", LF-terminated.
    static let encodingHeader: String = LookEncoding.line(["po-look", "1"])
    /// The standard key light direction before normalisation: (0.35, −0.45, 0.82).
    static let standardKey: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)
    /// The standard backdrop outer colour of every palette: (0.002, 0.004, 0.003).
    static let standardOuter: SIMD3<Double> = SIMD3<Double>(0.002, 0.004, 0.003)

    /// Tiers 0 … 3 in order.
    public let looks: [OrchardLook]

    /// The standard values (research D3, D7): on every tier the same light (key (0.35, −0.45, 0.82) normalised,
    /// intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35), lanternTint 0.5,
    /// prismTint 0.15, prismAlpha 0.50, warnTint 0.8, fruitCore 0.70, crownCore 0.70, beamCore 1.6, pointerCore 0.5,
    /// badgeCore 0.5, tailLevel 0.25, film 250 … 520 nm at index 1.45, pulseLength 0.5, beat period 240 and the five
    /// backdrops (outer (0.002, 0.004, 0.003), radius 1, falloff 1.5); per tier film share 0.50 / 0.50 / 0.35 / 0,
    /// pulse 0.25 / 0.25 / 0.15 / 0, rhythm 0.10 / 0.10 / 0.08 / 0.08 and glow (threshold 0.55, knee 0.5, intensity 1.0
    /// / 0.9 / 0.8, radius 8 / 6 / 4, quality 0 / 0 / 1), none on tier 3.
    ///
    /// Range: four checked looks. Cost: built once per process. Deterministic.
    public static let standard: OrchardLookTable = OrchardLookTable(looks: OrchardLookTable.standardLooks())

    /// A table; values are not checked (only `standard` is built). Cost: O(1). Deterministic.
    private init(looks: [OrchardLook]) {
        self.looks = looks
    }

    /// The look of `tier`. - Throws: `.tier(tier)` outside 0 … 3. Cost: O(1). Deterministic.
    public func look(tier: Int) throws(OrchardLookError) -> OrchardLook {
        guard tier >= 0, tier < looks.count else { throw .tier(tier) }
        return looks[tier]
    }

    /// The canonical encoding: "po-look 1", the constants line (`LookEncoding.constantsLine(OrchardShading.constants)`)
    /// and one ``OrchardLook/encodingLine`` per tier, every line ending in one "\n" (the last one too).
    ///
    /// Range: six lines of 2, 26, 76, 76, 76 and 72 fields for the standard table. Cost: O(fields). Deterministic:
    /// identical text on every platform.
    public var encoding: String { lines.joined() }

    /// SHA-256 hex of ``encoding`` (`LookEncoding.digest`), 64 lower-case digits. Cost: O(encoding). Deterministic:
    /// equal on every platform.
    public var digest: String { LookEncoding.digest(lines) }

    /// The shared `FrameTimeGovernor` over tiers 0 … 3 starting at `level`, so a governor level is a tier for
    /// ``look(tier:)``; `budget` is in seconds, finite and > 0 (default 1/60, as the governor's own).
    ///
    /// - Throws: the shared `FrameTimeGovernorError`.
    /// - Complexity: O(1). Deterministic; not persisted.
    public func governor(level: Int, budget: Double = 1.0 / 60.0) throws -> FrameTimeGovernor {
        try FrameTimeGovernor(level: level, levelCount: looks.count, budget: budget)
    }

    /// The lines of ``encoding``, each LF-terminated. Cost: O(fields). Deterministic.
    var lines: [String] {
        var result: [String] = [OrchardLookTable.encodingHeader, LookEncoding.constantsLine(OrchardShading.constants)]
        for look in looks { result.append(look.encodingLine) }
        return result
    }

    /// The four standard looks, tiers 0 … 3 (see ``standard``). Cost: O(1). Deterministic.
    private static func standardLooks() -> [OrchardLook] {
        var looks: [OrchardLook] = []
        looks.reserveCapacity(4)
        for tier in 0...3 { looks.append(standardLook(tier)) }
        return looks
    }

    /// The standard look of `tier` (0 … 3); a refusal is a programming error (the values are constant).
    /// Cost: O(1). Deterministic.
    private static func standardLook(_ tier: Int) -> OrchardLook {
        let films: [Double] = [0.50, 0.50, 0.35, 0]
        let pulses: [Double] = [0.25, 0.25, 0.15, 0]
        let rhythms: [Double] = [0.10, 0.10, 0.08, 0.08]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do throws(OrchardLookError) {
            let glow: GlowSetting? = tier < glows.count
                ? try OrchardLook.glow(threshold: OrchardShading.glowThreshold, knee: 0.5,
                                       intensity: glows[tier].intensity, radius: glows[tier].radius,
                                       quality: glows[tier].quality)
                : nil
            let light: LitLight = try OrchardLook.light(keyLight: standardKey, keyIntensity: 0.9,
                                                        ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                                        ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                                                        specularPower: 48, specularIntensity: 0.35)
            var backdrops: [RadialGradient] = []
            backdrops.reserveCapacity(OrchardPalette.allCases.count)
            for palette in OrchardPalette.allCases {
                backdrops.append(try OrchardLook.backdrop(palette: palette, inner: palette.standardInner,
                                                          outer: standardOuter, radius: 1, falloff: 1.5))
            }
            return try OrchardLook(tier: tier, light: light, lanternTint: 0.5, prismTint: 0.15, prismAlpha: 0.5,
                                   warnTint: 0.8, fruitCore: 0.70, crownCore: 0.70, beamCore: 1.6, pointerCore: 0.5,
                                   badgeCore: 0.5, tailLevel: 0.25, filmMin: 250, filmMax: 520, filmIndex: 1.45,
                                   filmShare: films[tier], pulseLength: 0.5, pulseAmplitude: pulses[tier],
                                   rhythmAmplitude: rhythms[tier], beatPeriod: 240, backdrops: backdrops, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}

/// The fourteen surface classes of the spec and the backdrop.
///
/// Range: ground 0 … backdrop 14; `OrchardShading.partClass(kind:index:code:states:coded:)` picks the class of a vertex
/// and `OrchardShading.colour(…)` shades it. Cost: O(1). Deterministic.
public enum OrchardPartClass: Int, Sendable, CaseIterable {
    /// The bed, the leaves, an emitter's lantern, a hue badge, a prism body with and without a beam, a turnable and a
    /// pinned pointer, a ripe and a dark crystal, the warning of a bruised fruit, a full crown before and after the
    /// orchard is solved, a beam and the backdrop quad.
    case ground, foliage, lantern, badge, prismLit, prismDark, pointerTurn, pointerPinned,
         crystalRipe, crystalDark, warn, crownHeld, crownBlaze, beam, backdrop
}

/// One program per part kind and one for the prism pointers (research D6, D15).
///
/// Range: ground 0 … pointers 8; the raw value is `PO_PROGRAM` and the class index of the shared part drawing.
/// Cost: O(1). Deterministic.
public enum OrchardProgram: Int, Sendable, CaseIterable {
    /// The programs of the seven part kinds in part order, the backdrop quad's and the split pointers'.
    case ground = 0, foliage, emitters, prism, fruits, beam, flares, backdrop, pointers

    /// The classes given to `LitPartDrawing.translucentClasses`: [prism]. Cost: O(1). Deterministic.
    public static let translucent: Set<Int> = [OrchardProgram.prism.rawValue]

    /// The class order of a frame: backdrop, ground, foliage, emitters, pointers, fruits, beam, flares, prism
    /// ([7, 0, 1, 2, 8, 4, 5, 6, 3]). Cost: O(1). Deterministic.
    public static let drawOrder: [Int] = {
        let order: [OrchardProgram] = [.backdrop, .ground, .foliage, .emitters, .pointers, .fruits, .beam, .flares,
                                       .prism]
        return order.map(\.rawValue)
    }()

    /// The program of a snapshot part kind (a prism part's body; its split pointer uses ``pointers``).
    ///
    /// Range: every kind (never backdrop or pointers). Cost: O(1). Deterministic.
    public init(kind: PhotonPartKind) {
        switch kind {
        case .ground: self = .ground
        case .foliage: self = .foliage
        case .emitters: self = .emitters
        case .prism: self = .prism
        case .fruits: self = .fruits
        case .beam: self = .beam
        case .flares: self = .flares
        }
    }
}
