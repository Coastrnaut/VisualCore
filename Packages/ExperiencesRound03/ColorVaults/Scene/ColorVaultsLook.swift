// ColorVaultsLook — feature R03-G16-05 T-R03G1605-030 (agent B) (FR-R03G1605-010, 011, 013; data-model.md
// §VaultLook, §VaultLookTable, §VaultPalette, §VaultVariety, §VaultPartClass, §VaultProgram; research D7, D9, D14;
// contract specs/r03-g16-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a lit Color Vaults
// frame: the refusals, the five backdrop palettes, the curriculum variety, the shading classes of the CPU twin, the
// per-tier look settings on top of the shared `LitLight`, `RadialGradient` and `GlowSetting`, the four-tier look table
// with its canonical encoding (the shared `LookEncoding`) and digest, the glow graph and the governor of a tier, and
// the GLSL program of each part kind.
//
// Validation order of a look (research D9; first failure wins, reason code "r3-g16.look"): the tier (0 … 3, `.tier`);
// the count of backdrops (five, field "backdrops", the count found as the value); every non-finite field of the look
// in schema order (the shared `FieldRangeCheck.firstNonFinite`); the shared light (checked when it is built, its
// refusal prefixed "light." by `VaultLook.light(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:
// specularIntensity:)`); the ranges floorTint, tileTint, filterAlbedo, warnTint, poolLevel 0 … 1, poolRadius 0.1 … 1,
// poolFalloff 0.25 … 4, solvedGain 1 … 4, tubeCore, beaconCore, starCore 0 … 4, pointerCore, dimLevel 0 … 1, filmMin
// and filmMax 100 … 800; the rule filmMin < filmMax (field "filmOrder", the value of filmMin); filmIndex 1.0 … 2.5,
// filmShare 0 … 1, pulseLength 0.05 … 1, pulseAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3; the rule pulseAmplitude +
// rhythmAmplitude ≤ 0.8 (field "amplitudeSum"); the beat period 60 … 720 (field "beatPeriod"); per palette in order
// every backdrop channel ≤ 0.05 (the shared `RadialGradient.firstChannel(above:prefix:)`, fields
// "backdrop.<palette>.inner.r" … ".outer.b") and the palette's outer colour, radius and falloff equal to the first
// palette's ("backdrop.<palette>.outer.r" … ".falloff"); then the glow's soft start above 0.25 (field
// "glow.softStart"). Shared refusals of a glow or a backdrop are prefixed "glow." and "backdrop.<palette>." by their
// builders (`GlowSettingError.prefixed`, `RadialGradientError.prefixed`). A variety value outside its curriculum range
// is refused by `VaultVariety` ("variety.glassSheen", "variety.poolGlow", "variety.tubePulse"). Nothing here reads
// time, randomness, GPU state or UIKit.
import ColorVaultsCore
import Foundation
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// Why a Color Vaults look, variety or part coding was refused (reason code "r3-g16.look").
///
/// Range: the three cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum VaultLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field ("floorTint", "light.keyIntensity", "backdrop.prism.inner.r", "glow.softStart",
    /// "filmOrder", "amplitudeSum", "variety.poolGlow", …) and the value found (NaN stays NaN).
    case range(field: String, value: Double)
    /// A part whose codes cannot be built ("vault", "gate 3", "lights", "targets").
    case codes(part: String)

    /// "r3-g16.look" for every case. Range: one constant. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g16.look" }
}

/// The five backdrop palettes of the curriculum, in encoding order (ColorVaultsCompiler.swift's variety
/// specification order); the raw value is the curriculum's palette id.
///
/// Range: prism 0, amber 1, glacier 2, orchid 3, ember 4 (`index`). Cost: O(1). Deterministic.
public enum VaultPalette: String, Sendable, CaseIterable {
    /// Violet, amber, cold blue, magenta and warm red nights, in encoding order.
    case prism, amber, glacier, orchid, ember

    /// The palette named `name`; prism for an unknown name. Range: any string. Cost: O(1). Deterministic.
    public init(name: String) {
        self = VaultPalette(rawValue: name) ?? .prism
    }

    /// The palette's position in `allCases` (the backdrops' and the encoding's order), 0 … 4.
    ///
    /// Range: 0 … 4. Cost: O(1). Deterministic.
    var index: Int {
        switch self {
        case .prism: return 0
        case .amber: return 1
        case .glacier: return 2
        case .orchid: return 3
        case .ember: return 4
        }
    }

    /// The standard linear backdrop inner colour of the palette (spec §Input schema): prism (0.020, 0.016, 0.036),
    /// amber (0.034, 0.022, 0.008), glacier (0.008, 0.022, 0.034), orchid (0.030, 0.012, 0.030), ember
    /// (0.034, 0.014, 0.008).
    ///
    /// Range: every channel ≤ 0.05. Cost: O(1). Deterministic.
    var standardInner: SIMD3<Double> {
        switch self {
        case .prism: return SIMD3<Double>(0.020, 0.016, 0.036)
        case .amber: return SIMD3<Double>(0.034, 0.022, 0.008)
        case .glacier: return SIMD3<Double>(0.008, 0.022, 0.034)
        case .orchid: return SIMD3<Double>(0.030, 0.012, 0.030)
        case .ember: return SIMD3<Double>(0.034, 0.014, 0.008)
        }
    }
}

/// The three checked variety values of a curriculum entry (ColorVaultsCompiler.swift:1083–1091 ranges).
///
/// Range: glassSheen 0.85 … 1.15, poolGlow 0.8 … 1.2, tubePulse 0.9 … 1.1; `neutral` is (1, 1, 1). Cost: O(1).
/// Deterministic.
public struct VaultVariety: Sendable, Equatable {
    /// The allowed glass sheen factors (on the film share): 0.85 … 1.15.
    static let glassSheenRange: ClosedRange<Double> = 0.85...1.15
    /// The allowed pool glow factors (on the pool level): 0.8 … 1.2.
    static let poolGlowRange: ClosedRange<Double> = 0.8...1.2
    /// The allowed tube pulse factors (on the pulse length): 0.9 … 1.1.
    static let tubePulseRange: ClosedRange<Double> = 0.9...1.1

    /// Film share factor, 0.85 … 1.15 ("faceted glass highlight").
    public let glassSheen: Double
    /// Pool emission factor, 0.8 … 1.2 ("refracted pool emission").
    public let poolGlow: Double
    /// Pulse length factor, 0.9 … 1.1 ("light-tube animation pace").
    public let tubePulse: Double

    /// Checked values. - Throws: `.range(field: "variety.<name>", value:)` for the first non-finite value, else the
    /// first value outside its range, in the order glassSheen, poolGlow, tubePulse. Cost: O(1). Deterministic.
    public init(glassSheen: Double, poolGlow: Double, tubePulse: Double) throws(VaultLookError) {
        let fields: [(String, Double, ClosedRange<Double>)] = [
            ("variety.glassSheen", glassSheen, VaultVariety.glassSheenRange),
            ("variety.poolGlow", poolGlow, VaultVariety.poolGlowRange),
            ("variety.tubePulse", tubePulse, VaultVariety.tubePulseRange),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.init(checkedGlassSheen: glassSheen, poolGlow: poolGlow, tubePulse: tubePulse)
    }

    /// (1, 1, 1): a level outside the curriculum. Range: the look unscaled. Cost: O(1). Deterministic.
    public static let neutral: VaultVariety = VaultVariety(checkedGlassSheen: 1, poolGlow: 1, tubePulse: 1)

    /// The entry's values, or `.neutral` when `entry` is nil or any value is missing or refused (never throws).
    ///
    /// Range: any entry (`VaultCurriculumEntry.variety` keys "glassSheen", "poolGlow", "tubePulse"). Cost: O(1).
    /// Deterministic.
    public init(entry: VaultCurriculumEntry?) {
        guard let entry, let glassSheen = entry.variety["glassSheen"], let poolGlow = entry.variety["poolGlow"],
              let tubePulse = entry.variety["tubePulse"] else {
            self = .neutral
            return
        }
        do throws(VaultLookError) {
            self = try VaultVariety(glassSheen: glassSheen, poolGlow: poolGlow, tubePulse: tubePulse)
        } catch {
            self = .neutral
        }
    }

    /// A variety of already checked values. Range: values inside their ranges. Cost: O(1). Deterministic.
    private init(checkedGlassSheen glassSheen: Double, poolGlow: Double, tubePulse: Double) {
        self.glassSheen = glassSheen
        self.poolGlow = poolGlow
        self.tubePulse = tubePulse
    }
}

/// The look of one quality tier (data-model.md §VaultLook; ranges research D9; check order in the file header).
///
/// Range: per spec §Input schema. Cost: O(1) to hold and read. Deterministic.
public struct VaultLook: Sendable, Equatable {
    /// The value a glow's soft start must lie above: 0.25, the highest luminance cap of a non-emitting class
    /// (`VaultShading` cap, metal, floor, tile and glass caps).
    static let softStartAbove: Double = max(VaultShading.cap, VaultShading.metalCap, VaultShading.floorCap,
                                            VaultShading.tileCap, VaultShading.glassCap)
    /// The largest sum of pulse and rhythm amplitude: 0.8.
    static let amplitudeSumCap: Double = 0.8
    /// The allowed beat periods in frames, 60 … 720.
    static let beatPeriodRange: ClosedRange<Int> = 60...720
    /// The largest backdrop channel, inner and outer: 0.05 (a deep night behind the vault).
    static let backdropChannelCap: Double = 0.05
    /// The allowed film thicknesses in nanometres, 100 … 800.
    static let filmRange: ClosedRange<Double> = 100...800

    /// The quality tier, 0 (richest) … 3. Range: 0 … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings (checked by `LitLight`).
    public let light: LitLight
    /// The glass shares towards the hue of lit floors and open tiles, the filter tiles' albedo and the warning tint
    /// share towards red, each 0 … 1.
    public let floorTint: Double, tileTint: Double, filterAlbedo: Double, warnTint: Double
    /// The unsolved pool centre's luminance 0 … 1, the pool radius 0.1 … 1 of the room's circumradius, the pool
    /// falloff 0.25 … 4 and the solved pool gain 1 … 4.
    public let poolLevel: Double, poolRadius: Double, poolFalloff: Double, solvedGain: Double
    /// The emitted cores of tubes, held hue targets and held dark targets (0 … 4), of passing pointers and of dim
    /// targets and warnings (0 … 1).
    public let tubeCore: Double, beaconCore: Double, starCore: Double, pointerCore: Double, dimLevel: Double
    /// The floor film thickness at the room centre and edge in nanometres (100 … 800, min < max), the film's
    /// refractive index 1.0 … 2.5 and its strength 0 … 1.
    public let filmMin: Double, filmMax: Double, filmIndex: Double, filmShare: Double
    /// The tube pulse's length 0.05 … 1 of a tube, its amplitude 0 … 0.5 and the breathing amplitude 0 … 0.3 (sum of
    /// the amplitudes ≤ 0.8).
    public let pulseLength: Double, pulseAmplitude: Double, rhythmAmplitude: Double
    /// The beat period in frames, 60 … 720.
    public let beatPeriod: Int
    /// Five checked backdrops in `VaultPalette.allCases` order (same outer colour, radius and falloff; every channel
    /// ≤ 0.05).
    public let backdrops: [RadialGradient]
    /// The tier's glow, nil at tier 3 (soft start above 0.25).
    public let glow: GlowSetting?

    /// A checked look. - Throws: `VaultLookError`, the first failure in research D9's order (file header).
    /// Cost: O(1). Deterministic.
    public init(tier: Int, light: LitLight, floorTint: Double, tileTint: Double, filterAlbedo: Double,
                warnTint: Double, poolLevel: Double, poolRadius: Double, poolFalloff: Double, solvedGain: Double,
                tubeCore: Double, beaconCore: Double, starCore: Double, pointerCore: Double, dimLevel: Double,
                filmMin: Double, filmMax: Double, filmIndex: Double, filmShare: Double, pulseLength: Double,
                pulseAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int, backdrops: [RadialGradient],
                glow: GlowSetting?) throws(VaultLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        guard backdrops.count == VaultPalette.allCases.count else {
            throw .range(field: "backdrops", value: Double(backdrops.count))
        }
        let unit: ClosedRange<Double> = 0...1
        let first: [(String, Double, ClosedRange<Double>)] = [
            ("floorTint", floorTint, unit), ("tileTint", tileTint, unit), ("filterAlbedo", filterAlbedo, unit),
            ("warnTint", warnTint, unit), ("poolLevel", poolLevel, unit), ("poolRadius", poolRadius, 0.1...1),
            ("poolFalloff", poolFalloff, 0.25...4), ("solvedGain", solvedGain, 1...4), ("tubeCore", tubeCore, 0...4),
            ("beaconCore", beaconCore, 0...4), ("starCore", starCore, 0...4), ("pointerCore", pointerCore, unit),
            ("dimLevel", dimLevel, unit), ("filmMin", filmMin, VaultLook.filmRange),
            ("filmMax", filmMax, VaultLook.filmRange),
        ]
        let rest: [(String, Double, ClosedRange<Double>)] = [
            ("filmIndex", filmIndex, 1.0...2.5), ("filmShare", filmShare, unit), ("pulseLength", pulseLength, 0.05...1),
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
        guard sum <= VaultLook.amplitudeSumCap else { throw .range(field: "amplitudeSum", value: sum) }
        guard VaultLook.beatPeriodRange.contains(beatPeriod) else {
            throw .range(field: "beatPeriod", value: Double(beatPeriod))
        }
        if let refusal = VaultLook.backdropRefusal(backdrops) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        if let glow, !(glow.softStart > VaultLook.softStartAbove) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.floorTint = floorTint
        self.tileTint = tileTint
        self.filterAlbedo = filterAlbedo
        self.warnTint = warnTint
        self.poolLevel = poolLevel
        self.poolRadius = poolRadius
        self.poolFalloff = poolFalloff
        self.solvedGain = solvedGain
        self.tubeCore = tubeCore
        self.beaconCore = beaconCore
        self.starCore = starCore
        self.pointerCore = pointerCore
        self.dimLevel = dimLevel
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

    /// The palette's backdrop: `backdrops[palette.index]`. Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: VaultPalette) -> RadialGradient {
        backdrops[palette.index]
    }

    /// filmShare · glassSheen, capped at 1. Range: 0 … 1 for a checked look and variety. Cost: O(1). Deterministic.
    public func filmShare(variety: VaultVariety) -> Double {
        min(filmShare * variety.glassSheen, 1)
    }

    /// poolLevel · poolGlow. Range: 0 … 1.2 for a checked look and variety. Cost: O(1). Deterministic.
    public func poolLevel(variety: VaultVariety) -> Double {
        poolLevel * variety.poolGlow
    }

    /// pulseLength · tubePulse. Range: 0.045 … 1.1 for a checked look and variety. Cost: O(1). Deterministic.
    public func pulseLength(variety: VaultVariety) -> Double {
        pulseLength * variety.tubePulse
    }

    /// The tier's glow graph (nil at tier 3): the shared `GlowSetting.graph(reduceFlashing:)`; Reduce Flashing halves
    /// the intensity and appends the shared flash limit. Never scaled by a variety (no variety names the glow).
    ///
    /// Range: one or two passes, or nil. Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }

    /// A shared light, its refusals reported with the field prefixed "light." (`LitLight.refusal`): "light.keyLight",
    /// "light.keyIntensity", "light.ambient", "light.specularPower" or "light.specularIntensity".
    ///
    /// - Throws: `.range(field: "light.<field>", value:)` for the shared light's refusal.
    /// - Complexity: O(1). Deterministic.
    static func light(keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                      ambientGround: SIMD3<Double>, specularPower: Double,
                      specularIntensity: Double) throws(VaultLookError) -> LitLight {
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

    /// A shared glow checked against this game's highest non-emitting cap: `GlowSetting(…, softStartAbove: 0.25)`,
    /// its refusals reported with the field prefixed "glow." (for example "glow.intensity" or "glow.softStart").
    ///
    /// - Throws: `.range(field: "glow.<field>", value:)` for the shared setting's first refusal.
    /// - Complexity: O(1). Deterministic.
    static func glow(threshold: Double, knee: Double, intensity: Double, radius: Int,
                     quality: Int) throws(VaultLookError) -> GlowSetting {
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: softStartAbove)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed()
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// A shared radial gradient for `palette`'s backdrop, its refusals reported with the field prefixed
    /// "backdrop.<palette>." (for example "backdrop.ember.inner.r"). The 0.05 channel cap is checked by the look.
    ///
    /// - Throws: `.range(field: "backdrop.<palette>.<field>", value:)` for the shared gradient's first refusal.
    /// - Complexity: O(1). Deterministic.
    static func backdrop(palette: VaultPalette, inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                         falloff: Double) throws(VaultLookError) -> RadialGradient {
        do throws(RadialGradientError) {
            return try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed("backdrop.\(palette.rawValue).")
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// The first backdrop refusal in palette order: a channel above 0.05 ("backdrop.<palette>.inner.r" …
    /// ".outer.b"), then an outer colour, radius or falloff unlike the first palette's ("backdrop.<palette>.outer.r"
    /// … ".falloff", the value found); nil when all five are accepted. Range: five gradients. Cost: O(palettes).
    /// Deterministic.
    static func backdropRefusal(_ backdrops: [RadialGradient]) -> (field: String, value: Double)? {
        guard let first = backdrops.first else { return nil }
        for (index, gradient) in backdrops.enumerated() {
            let name: String = index < VaultPalette.allCases.count ? VaultPalette.allCases[index].rawValue
                : "palette\(index)"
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

/// The four tiers, their canonical encoding and digest (research D9).
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(fields) to encode. Deterministic: the
/// digest is equal on every platform.
public struct VaultLookTable: Sendable, Equatable {
    /// The first line of the canonical encoding: "cv-look 1" (LF-terminated). Cost: O(1). Deterministic.
    static let encodingHeader: String = LookEncoding.line(["cv-look", "1"])
    /// The standard key light direction before normalisation: (0.35, −0.45, 0.82).
    static let standardKey: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)
    /// The standard backdrop outer colour of every palette: (0.002, 0.002, 0.006).
    static let standardOuter: SIMD3<Double> = SIMD3<Double>(0.002, 0.002, 0.006)

    /// Tiers 0 … 3 in order. Range: exactly four looks.
    public let looks: [VaultLook]

    /// The standard table (spec §Input schema, the probe's values): the same light (key (0.35, −0.45, 0.82)
    /// normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35), floorTint
    /// 0.5, tileTint 0.7, filterAlbedo 0.30, warnTint 0.8, poolLevel 0.28, poolRadius 0.85, poolFalloff 1.5,
    /// solvedGain 2.5, tubeCore 1.6, beaconCore 1.6, starCore 0.65, pointerCore 0.5, dimLevel 0.5, film 250 … 520 nm
    /// at index 1.45, pulseLength 0.5, beat period 240 and the palette backdrops (inners
    /// `VaultPalette.standardInner`, outer (0.002, 0.002, 0.006), radius 1, falloff 1.5) on every tier; film share
    /// 0.50 / 0.50 / 0.35 / 0; pulse amplitude 0.25 / 0.25 / 0.15 / 0; rhythm amplitude 0.10 / 0.10 / 0.08 / 0.08;
    /// glow (threshold 0.55, knee 0.5, intensity 1.0 / 0.9 / 0.8, radius 8 / 6 / 4, quality 0 / 0 / 1) on tiers 0 … 2
    /// and none on tier 3. Cost: built once per process. Deterministic.
    public static let standard: VaultLookTable = VaultLookTable(looks: VaultLookTable.standardLooks())

    /// A table; values are not checked (only `standard` is built). Cost: O(1). Deterministic.
    private init(looks: [VaultLook]) {
        self.looks = looks
    }

    /// The look of `tier`. - Throws: `.tier(tier)` outside 0 … 3 (or outside the table). Cost: O(1). Deterministic.
    public func look(tier: Int) throws(VaultLookError) -> VaultLook {
        guard tier >= 0, tier <= 3, tier < looks.count else { throw .tier(tier) }
        return looks[tier]
    }

    /// The canonical lines ("cv-look 1", the constants line, one line per tier), each LF-terminated through
    /// `LookEncoding.line`. The constants line is `LookEncoding.constantsLine(VaultShading.constants)`; a tier line
    /// holds tier, `LitLight.encodingFields`, floorTint, tileTint, filterAlbedo, warnTint, poolLevel, poolRadius,
    /// poolFalloff, solvedGain, tubeCore, beaconCore, starCore, pointerCore, dimLevel, filmMin, filmMax, filmIndex,
    /// filmShare, pulseLength, pulseAmplitude, rhythmAmplitude, beatPeriod (decimal), the five backdrops'
    /// `encodingFields` in palette order and `GlowSetting.encodingFields` ("none" at tier 3). Range: six lines for the
    /// standard table (fields 2, 21, 79, 79, 79, 75). Cost: O(fields). Deterministic: identical text on every
    /// platform.
    public func lines() -> [String] {
        var result: [String] = [VaultLookTable.encodingHeader, LookEncoding.constantsLine(VaultShading.constants)]
        result.reserveCapacity(looks.count + 2)
        for look in looks {
            result.append(VaultLookTable.line(look))
        }
        return result
    }

    /// The canonical encoding: `lines()` concatenated (each line already ends in one LF, so the lines are separated
    /// by "\n" and the text ends in one). Range: ASCII. Cost: O(fields). Deterministic.
    public func encoded() -> String {
        lines().joined()
    }

    /// SHA-256 hex of `encoded()` (`LookEncoding.digest(lines())`, pinned in `ColorVaultsLookPinTests`): 64 lower-case
    /// hexadecimal digits. Cost: O(fields). Deterministic: equal on every platform.
    public var digest: String {
        LookEncoding.digest(lines())
    }

    /// The governor of the shared rule: `FrameTimeGovernor(level:levelCount: looks.count, budget:)`, so a governor
    /// level is a tier for `look(tier:)`.
    ///
    /// - Parameters:
    ///   - level: The starting tier, 0 … 3 (0 is the richest).
    ///   - budget: The frame budget in seconds, finite and > 0.
    /// - Throws: the shared `FrameTimeGovernorError`.
    /// - Complexity: O(1). Deterministic; not persisted.
    public func governor(level: Int, budget: Double) throws -> FrameTimeGovernor {
        try FrameTimeGovernor(level: level, levelCount: looks.count, budget: budget)
    }

    /// The canonical line of one look, LF-terminated (see `lines()`). Cost: O(fields). Deterministic.
    private static func line(_ look: VaultLook) -> String {
        var fields: [String] = [String(look.tier)] + look.light.encodingFields
        let numbers: [Double] = [
            look.floorTint, look.tileTint, look.filterAlbedo, look.warnTint, look.poolLevel, look.poolRadius,
            look.poolFalloff, look.solvedGain, look.tubeCore, look.beaconCore, look.starCore, look.pointerCore,
            look.dimLevel, look.filmMin, look.filmMax, look.filmIndex, look.filmShare, look.pulseLength,
            look.pulseAmplitude, look.rhythmAmplitude,
        ]
        for value in numbers {
            fields.append(LookEncoding.number(value))
        }
        fields.append(String(look.beatPeriod))
        for gradient in look.backdrops {
            fields += gradient.encodingFields
        }
        fields += GlowSetting.encodingFields(look.glow)
        return LookEncoding.line(fields)
    }

    /// The four standard looks, tiers 0 … 3 (see `standard`); the values are constant and always valid.
    /// Cost: O(1). Deterministic.
    private static func standardLooks() -> [VaultLook] {
        var looks: [VaultLook] = []
        looks.reserveCapacity(4)
        for tier in 0...3 {
            looks.append(standardLook(tier))
        }
        return looks
    }

    /// The standard look of `tier` (0 … 3); a refusal is a programming error (the values are constant).
    /// Cost: O(1). Deterministic.
    private static func standardLook(_ tier: Int) -> VaultLook {
        let films: [Double] = [0.50, 0.50, 0.35, 0]
        let pulses: [Double] = [0.25, 0.25, 0.15, 0]
        let rhythms: [Double] = [0.10, 0.10, 0.08, 0.08]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do throws(VaultLookError) {
            let glow: GlowSetting? = tier < 3
                ? try VaultLook.glow(threshold: VaultShading.glowThreshold, knee: 0.5,
                                     intensity: glows[tier].intensity, radius: glows[tier].radius,
                                     quality: glows[tier].quality)
                : nil
            let light: LitLight = try VaultLook.light(keyLight: standardKey, keyIntensity: 0.9,
                                                      ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                                      ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                                                      specularPower: 48, specularIntensity: 0.35)
            var backdrops: [RadialGradient] = []
            backdrops.reserveCapacity(VaultPalette.allCases.count)
            for palette in VaultPalette.allCases {
                backdrops.append(try VaultLook.backdrop(palette: palette, inner: palette.standardInner,
                                                        outer: standardOuter, radius: 1, falloff: 1.5))
            }
            return try VaultLook(tier: tier, light: light, floorTint: 0.5, tileTint: 0.7, filterAlbedo: 0.30,
                                 warnTint: 0.8, poolLevel: 0.28, poolRadius: 0.85, poolFalloff: 1.5, solvedGain: 2.5,
                                 tubeCore: 1.6, beaconCore: 1.6, starCore: 0.65, pointerCore: 0.5, dimLevel: 0.5,
                                 filmMin: 250, filmMax: 520, filmIndex: 1.45, filmShare: films[tier],
                                 pulseLength: 0.5, pulseAmplitude: pulses[tier], rhythmAmplitude: rhythms[tier],
                                 beatPeriod: 240, backdrops: backdrops, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}

/// The shading class of a fragment (data-model.md §VaultPartClass): `VaultShading.partClass(kind:code:states:gate:)`
/// picks it, `VaultShading.linear(class:…)` shades it.
///
/// Range: floorLit 0 … backdrop 11. Cost: O(1). Deterministic.
public enum VaultPartClass: Int, Sendable, CaseIterable {
    /// floorLit and floorDark (lit and dark floors), tileOpen and tileFilter (gate tiles off and on the filter arc),
    /// pointerPass and pointerClosed, tube, beaconHeld and beaconDim (hue targets), starHeld (a held dark target),
    /// warn (a failing dark target or a clash bar) and the backdrop quad.
    case floorLit, floorDark, tileOpen, tileFilter, pointerPass, pointerClosed, tube, beaconHeld, beaconDim,
         starHeld, warn, backdrop
}

/// The GLSL program of a part kind; the backdrop is drawn first.
///
/// Range: vault 0, gate 1, lights 2, targets 3, clashes 4, backdrop 5. Cost: O(1). Deterministic.
public enum VaultProgram: Int, Sendable, CaseIterable {
    /// One program per part kind, then the backdrop quad's.
    case vault, gate, lights, targets, clashes, backdrop

    /// The program of a part kind. Range: every kind (never `.backdrop`). Cost: O(1). Deterministic.
    public init(kind: VaultPartKind) {
        switch kind {
        case .vault: self = .vault
        case .gate: self = .gate
        case .lights: self = .lights
        case .targets: self = .targets
        case .clashes: self = .clashes
        }
    }
}
