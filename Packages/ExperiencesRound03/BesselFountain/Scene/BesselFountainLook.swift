// BesselFountainLook — feature R03-G07-05 T-R03G0705-007 (agent C) (FR-R03G0705-001, 002, 005, 009, 010, 012;
// data-model.md §FountainLook, §FountainLookTable, §FountainLookError, §FountainPartClass; research D2, D5, D8, D10;
// contract specs/r03-g07-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a Bessel Fountain
// frame: the refusals, the per-tier look settings on top of the shared `LitLight`, `RadialGradient` and
// `GlowSetting`, the four-tier look table with its canonical encoding (the shared `LookEncoding`) and digest, the
// glow graph and governor of a tier, the shading classes of the CPU twin and the program classes of the shaders.
//
// Validation order of a look (research D5): tier (0 … 3, `.tier`); the fields in declaration order, first every
// non-finite value, then each range (waterTint.r … waterTint.b 0 … 1, waterRimPower 0.5 … 16, waterRimIntensity
// 0 … 4, glowBase 0 … 1, glowSpan 0 … 2, risingGain 1 … 4, crownCore 0 … 4, lidTint 0 … 1, lidSheen 0 … 1, beadCore
// 0 … 1, pumpCore 0 … 1, rippleLength 0.05 … 1, rippleAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3); the rule
// rippleAmplitude + rhythmAmplitude ≤ 0.8 (field "amplitudeSum", the sum as value); the beat period 60 … 720 (field
// "beatPeriod"); every backdrop channel ≤ 0.05 (fields "backdrop.inner.r" … "backdrop.outer.b"); then the glow's soft
// start above 0.25 (field "glow.softStart"). The shared pieces check themselves when they are built: their refusals
// are reported with the field prefixed "light.", "backdrop." or "glow." by
// ``FountainLook/light(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:)``,
// ``FountainLook/backdrop(inner:outer:radius:falloff:)`` and
// ``FountainLook/glow(threshold:knee:intensity:radius:quality:)``. The first failure throws; a non-finite value is
// reported as `.range(field:value:)` with the value found. Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a look setting or a part coding was refused. Every case carries the reason code "r3-g07.look".
///
/// Range: the three cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum FountainLookError: Error, Sendable, Equatable {
    /// The tier is outside 0 … 3: the value found.
    case tier(Int)
    /// A field is non-finite or outside its range: the field's name (for example "waterRimPower", "amplitudeSum",
    /// "beatPeriod", "backdrop.inner.r", "light.keyIntensity" or "glow.intensity") and the value found.
    case range(field: String, value: Double)
    /// A part's vertices could not be coded (run totals that differ from the mesh's vertex count, a uv array of
    /// another length, a slot outside the level or the setting, a refused mesh builder or a refused shared
    /// `VertexCode` call): the part, "<kind> <index>".
    case codes(part: String)

    /// The stable reason code of every case: "r3-g07.look". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g07.look"
    }
}

/// The look of one quality tier: the shared light, the water tint and rim, the height glow and its rising gain, the
/// crown, bead and pump cores, the lid tint and sheen, the ripple, the beat period, the backdrop gradient and the
/// glow.
///
/// Range: per data-model.md §FountainLook (see the file header for the ranges and the check order). Cost: O(1).
/// Deterministic.
public struct FountainLook: Sendable, Equatable {
    /// The value a glow's soft start must lie above: 0.25, the highest luminance cap of a non-emissive class
    /// (`FountainShading` metal, dim crown, glass, bead and tile caps; research D2).
    public static let softStartAbove: Double = max(FountainShading.metalCap, FountainShading.dimCap,
                                                   FountainShading.glassCap, FountainShading.beadCap,
                                                   FountainShading.tileCap)
    /// The largest sum of ripple and rhythm amplitude: 0.8 of the ripple's core gain.
    public static let amplitudeSumCap: Double = 0.8
    /// The allowed beat periods in frames, 60 … 720.
    public static let beatPeriodRange: ClosedRange<Int> = 60...720
    /// The largest backdrop channel, inner and outer: 0.05 (a deep night behind the basin).
    public static let backdropChannelCap: Double = 0.05

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The linear liquid tint of the fountain sheet, each channel 0 … 1.
    public let waterTint: SIMD3<Double>
    /// The rim falloff exponent of the water's (and the lid glass's) rim emission, 0.5 … 16.
    public let waterRimPower: Double
    /// The rim-emission intensity of the water (and the lid glass), 0 … 4.
    public let waterRimIntensity: Double
    /// The height glow's gain at the bottom of the ramp (t = 0), 0 … 1.
    public let glowBase: Double
    /// The height glow's extra gain over the ramp (added at t = 1), 0 … 2.
    public let glowSpan: Double
    /// The factor on the height glow while the fountain rises, 1 … 4.
    public let risingGain: Double
    /// The emissive core gain of a passed crown, 0 … 4.
    public let crownCore: Double
    /// How far a touched lid's tint moves from frosted white towards amber, 0 … 1.
    public let lidTint: Double
    /// The strength of the lid glass's thin-film sheen at grazing view, 0 … 1 (0: no sheen).
    public let lidSheen: Double
    /// The soft core gain of the emitter beads, 0 … 1 (kept below the glow's soft start).
    public let beadCore: Double
    /// The soft core gain of the used pump tiles, 0 … 1 (kept below the glow's soft start).
    public let pumpCore: Double
    /// The ripple's wavelength as a fraction of the basin's outer radius, 0.05 … 1.
    public let rippleLength: Double
    /// The travelling ripple's amplitude as a fraction of the glow gain, 0 … 0.5 (0: no ripple).
    public let rippleAmplitude: Double
    /// The rhythmic breathing's amplitude as a fraction of the glow gain, 0 … 0.3.
    public let rhythmAmplitude: Double
    /// The beat period in frames, 60 … 720.
    public let beatPeriod: Int
    /// The backdrop's shared radial gradient, every channel ≤ 0.05.
    public let backdrop: RadialGradient
    /// The glow of this tier, or nil for none (the caller bypasses effects).
    public let glow: GlowSetting?

    /// A checked look over an already checked shared light, backdrop and glow. Order: tier, non-finite (field order),
    /// ranges (field order), the amplitude sum, the beat period, the backdrop channels, then the glow's soft start.
    ///
    /// - Parameters: as the stored fields of the same names.
    /// - Throws: `.tier` for a tier outside 0 … 3; `.range(field:value:)` for the first non-finite or out-of-range
    ///   value; `.range(field: "amplitudeSum", value: sum)` for a sum above 0.8; `.range(field: "beatPeriod", value:)`
    ///   for a period outside 60 … 720; `.range(field: "backdrop.inner.r" …, value:)` for a backdrop channel above
    ///   0.05; `.range(field: "glow.softStart", value:)` for a glow whose soft start is not above 0.25.
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, light: LitLight, waterTint: SIMD3<Double>, waterRimPower: Double,
                waterRimIntensity: Double, glowBase: Double, glowSpan: Double, risingGain: Double, crownCore: Double,
                lidTint: Double, lidSheen: Double, beadCore: Double, pumpCore: Double, rippleLength: Double,
                rippleAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int, backdrop: RadialGradient,
                glow: GlowSetting?) throws(FountainLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let ranges: [(String, Double, ClosedRange<Double>)] = [
            ("waterTint.r", waterTint.x, 0...1), ("waterTint.g", waterTint.y, 0...1),
            ("waterTint.b", waterTint.z, 0...1), ("waterRimPower", waterRimPower, 0.5...16),
            ("waterRimIntensity", waterRimIntensity, 0...4), ("glowBase", glowBase, 0...1),
            ("glowSpan", glowSpan, 0...2), ("risingGain", risingGain, 1...4), ("crownCore", crownCore, 0...4),
            ("lidTint", lidTint, 0...1), ("lidSheen", lidSheen, 0...1), ("beadCore", beadCore, 0...1),
            ("pumpCore", pumpCore, 0...1), ("rippleLength", rippleLength, 0.05...1),
            ("rippleAmplitude", rippleAmplitude, 0...0.5), ("rhythmAmplitude", rhythmAmplitude, 0...0.3),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(ranges) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        let sum: Double = rippleAmplitude + rhythmAmplitude
        guard sum <= FountainLook.amplitudeSumCap else { throw .range(field: "amplitudeSum", value: sum) }
        guard FountainLook.beatPeriodRange.contains(beatPeriod) else {
            throw .range(field: "beatPeriod", value: Double(beatPeriod))
        }
        if let refusal = backdrop.firstChannel(above: FountainLook.backdropChannelCap) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        if let glow, !(glow.softStart > FountainLook.softStartAbove) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.waterTint = waterTint
        self.waterRimPower = waterRimPower
        self.waterRimIntensity = waterRimIntensity
        self.glowBase = glowBase
        self.glowSpan = glowSpan
        self.risingGain = risingGain
        self.crownCore = crownCore
        self.lidTint = lidTint
        self.lidSheen = lidSheen
        self.beadCore = beadCore
        self.pumpCore = pumpCore
        self.rippleLength = rippleLength
        self.rippleAmplitude = rippleAmplitude
        self.rhythmAmplitude = rhythmAmplitude
        self.beatPeriod = beatPeriod
        self.backdrop = backdrop
        self.glow = glow
    }

    /// A shared light, its refusals reported with the field prefixed "light." (research D5): "light.keyLight" (the
    /// squared length found, NaN for a non-finite direction), "light.keyIntensity", "light.ambient" (the first
    /// refused channel, sky then ground), "light.specularPower" or "light.specularIntensity".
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
                             specularIntensity: Double) throws(FountainLookError) -> LitLight {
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
                            quality: Int) throws(FountainLookError) -> GlowSetting {
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: softStartAbove)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed()
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// A shared radial gradient for the backdrop, its refusals reported with the field prefixed "backdrop." (for
    /// example "backdrop.inner.r" or "backdrop.falloff"). The 0.05 channel cap is checked by the look's initialiser.
    ///
    /// - Parameters:
    ///   - inner: The linear colour at the basin's projected centre, each channel finite and 0 … 1.
    ///   - outer: The linear colour at and beyond `radius`, each channel finite and 0 … 1.
    ///   - radius: The normalised distance where the outer colour is reached, finite and > 0.
    ///   - falloff: The exponent of the blend, finite and > 0.
    /// - Throws: `.range(field: "backdrop.<field>", value:)` for the shared gradient's first refusal.
    /// - Complexity: O(1). Deterministic.
    public static func backdrop(inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                                falloff: Double) throws(FountainLookError) -> RadialGradient {
        do throws(RadialGradientError) {
            return try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed()
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// The shared effect graph of this look's glow (`GlowSetting.graph(reduceFlashing:)`), or nil without a glow.
    ///
    /// Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }
}

/// The four tiers of the Bessel Fountain look and their canonical digest.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(size) to encode. Deterministic: the
/// digest is equal on every platform.
public struct FountainLookTable: Sendable, Equatable {
    /// The first line of the canonical encoding: "bf-look 1".
    static let encodingHeader: String = LookEncoding.line(["bf-look", "1"])

    /// The look of every tier (data-model.md §FountainLook, research D8, the spec's input schema): the same light
    /// (key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04),
    /// specular 48 / 0.35), water tint (0.20, 0.65, 0.95), water rim 2.5 / 0.35, height glow base 0.15 and span 0.30,
    /// rising gain 4.0, crown core 1.4, lid tint 0.8, bead core 0.15, pump core 0.15, ripple length 0.30, beat period
    /// 480 and backdrop (inner (0.010, 0.030, 0.040), outer (0.002, 0.005, 0.008), radius 1, falloff 1.5)
    /// everywhere; lid sheen 0.40 / 0.40 / 0.25 / 0; ripple amplitude 0.25 / 0.25 / 0.15 / 0; rhythm amplitude
    /// 0.10 / 0.10 / 0.08 / 0.08; glow (threshold 0.55, knee 0.5, intensity 1.0 / 0.9 / 0.8, radius 8 / 6 / 4,
    /// quality 0 / 0 / 1, half / half / quarter size) on tiers 0 … 2 and none on tier 3.
    public static let standard: FountainLookTable = FountainLookTable(
        tiers: (0...3).map(FountainLookTable.standardLook))

    /// The looks, exactly four, tier i at index i.
    public let tiers: [FountainLook]

    /// A table; values are not checked (only `standard` is built). Cost: O(1).
    init(tiers: [FountainLook]) {
        self.tiers = tiers
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3 (or outside the table). Cost: O(1). Deterministic.
    public func look(tier: Int) throws(FountainLookError) -> FountainLook {
        guard tier >= 0, tier <= 3, tier < tiers.count else { throw .tier(tier) }
        return tiers[tier]
    }

    /// The shared effect graph of `tier`'s glow, or nil when the tier has no glow (tier 3) or is outside the table.
    ///
    /// The graph is the shared `GlowSetting.graph(reduceFlashing:)`: one `emissive` pass "glow" from the scene to
    /// "out"; with `reduceFlashing` the intensity halved and the shared `flashLimit` pass writing "limited". A caller
    /// using this graph leaves `EffectScene.reduceFlashing` off, so the limiter runs once.
    ///
    /// Cost: O(1). Deterministic.
    public func glowGraph(tier: Int, reduceFlashing: Bool) -> EffectGraphDescription? {
        guard tier >= 0, tier < tiers.count else { return nil }
        return tiers[tier].glowGraph(reduceFlashing: reduceFlashing)
    }

    /// The shared frame-time governor that picks this table's tier (FR-R03G0705-010): a `FrameTimeGovernor` with one
    /// level per tier, so a governor level is a tier for ``look(tier:)``.
    ///
    /// - Parameters:
    ///   - level: the starting tier, 0 … tier count − 1 (0 is the richest).
    ///   - budget: the frame budget in seconds, finite and > 0 (default 1/60).
    /// - Throws: `FrameTimeGovernorError` for a level outside the table or an invalid budget.
    /// Cost: O(1). Deterministic; not persisted.
    public func governor(level: Int = 0, budget: Double = 1.0 / 60.0) throws(FrameTimeGovernorError)
        -> FrameTimeGovernor {
        try FrameTimeGovernor(level: level, levelCount: tiers.count, budget: budget)
    }

    /// The canonical lines, each through `LookEncoding.line`: "bf-look 1", the constants line, then one line per
    /// tier in order.
    ///
    /// The constants line is "constants", then `FountainShading.canonicalConstants` (see there for the order). A
    /// tier line holds tier, the light (keyLight x y z, keyIntensity, ambientSky r g b, ambientGround r g b,
    /// specularPower, specularIntensity), waterTint r g b, waterRimPower, waterRimIntensity, glowBase, glowSpan,
    /// risingGain, crownCore, lidTint, lidSheen, beadCore, pumpCore, rippleLength, rippleAmplitude, rhythmAmplitude,
    /// beatPeriod, the backdrop (inner r g b, outer r g b, radius, falloff), then the glow (threshold, knee,
    /// intensity, radius, quality) or the word "none". Doubles through `LookEncoding.number` (`%.17g`, round-trip
    /// exact), integers in decimal. Cost: O(size). Deterministic: identical text on every platform.
    public func lines() -> [String] {
        var result: [String] = [Self.encodingHeader, Self.constantsLine()]
        for look in tiers {
            result.append(Self.line(look))
        }
        return result
    }

    /// The canonical encoding: ``lines()`` concatenated (LF-terminated lines, UTF-8 safe ASCII).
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

    /// The canonical line of the shading constants shared by every tier, LF-terminated.
    private static func constantsLine() -> String {
        LookEncoding.constantsLine(FountainShading.canonicalConstants)
    }

    /// The canonical line of one look, LF-terminated.
    private static func line(_ look: FountainLook) -> String {
        var fields: [String] = [String(look.tier)] + look.light.encodingFields
        fields.append(LookEncoding.vector(look.waterTint))
        fields += [look.waterRimPower, look.waterRimIntensity].map(LookEncoding.number)
        fields += [look.glowBase, look.glowSpan, look.risingGain].map(LookEncoding.number)
        fields += [look.crownCore, look.lidTint, look.lidSheen].map(LookEncoding.number)
        fields += [look.beadCore, look.pumpCore].map(LookEncoding.number)
        fields += [look.rippleLength, look.rippleAmplitude, look.rhythmAmplitude].map(LookEncoding.number)
        fields.append(String(look.beatPeriod))
        fields += look.backdrop.encodingFields
        fields += GlowSetting.encodingFields(look.glow)
        return LookEncoding.line(fields)
    }

    // MARK: Standard tiers

    /// The standard key light direction before normalisation: (0.35, −0.45, 0.82).
    static let standardKey: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)

    /// The standard look of `tier` (0 … 3); the values are constant and always valid.
    private static func standardLook(_ tier: Int) -> FountainLook {
        let sheens: [Double] = [0.40, 0.40, 0.25, 0]
        let ripples: [Double] = [0.25, 0.25, 0.15, 0]
        let rhythms: [Double] = [0.10, 0.10, 0.08, 0.08]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do throws(FountainLookError) {
            let glow: GlowSetting? = tier < 3
                ? try FountainLook.glow(threshold: 0.55, knee: 0.5, intensity: glows[tier].intensity,
                                        radius: glows[tier].radius, quality: glows[tier].quality)
                : nil
            let light: LitLight = try FountainLook.light(keyLight: standardKey, keyIntensity: 0.9,
                                                         ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                                         ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                                                         specularPower: 48, specularIntensity: 0.35)
            let backdrop: RadialGradient = try FountainLook.backdrop(inner: SIMD3<Double>(0.010, 0.030, 0.040),
                                                                     outer: SIMD3<Double>(0.002, 0.005, 0.008),
                                                                     radius: 1, falloff: 1.5)
            return try FountainLook(tier: tier, light: light, waterTint: SIMD3<Double>(0.20, 0.65, 0.95),
                                    waterRimPower: 2.5, waterRimIntensity: 0.35, glowBase: 0.15, glowSpan: 0.30,
                                    risingGain: 4.0, crownCore: 1.4, lidTint: 0.8, lidSheen: sheens[tier],
                                    beadCore: 0.15, pumpCore: 0.15, rippleLength: 0.30,
                                    rippleAmplitude: ripples[tier], rhythmAmplitude: rhythms[tier], beatPeriod: 480,
                                    backdrop: backdrop, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}

/// The shading class of a fragment or part in the CPU twin (research D2); the backdrop is shaded apart
/// (`FountainShading.backdrop(q:look:)`).
///
/// Range: water 0, waterRising 1, metal 2, crownPassed 3, crownDim 4, lidClear 5, lidTouched 6, modeBead 7,
/// beadPositive 8, beadNegative 9, tileUsed 10, tileUnused 11. Cost: O(1). Deterministic.
public enum FountainPartClass: Int, Sendable, CaseIterable {
    /// The fountain sheet while the fountain does not rise: lit water with its rim and the height glow (no cap; the
    /// glow stays below the threshold by the look's values).
    case water = 0
    /// The fountain sheet while the fountain rises: as water with the height glow times the rising gain (no cap).
    case waterRising = 1
    /// The basin rim, the stands (plinths, locks and columns, emitter code 0): lit silver metal, capped at
    /// `FountainShading.metalCap`.
    case metal = 2
    /// A passed crown's sleeve: gold with the emissive crown core (it glows); no cap.
    case crownPassed = 3
    /// An unpassed crown's sleeve: dim gold with a flat level, capped at luminance 0.25; no emission.
    case crownDim = 4
    /// A clear lid slab: frosted white glass with rim and sheen, capped at luminance 0.25.
    case lidClear = 5
    /// A touched lid slab: the glass tinted towards amber by the lid tint, capped at luminance 0.25.
    case lidTouched = 6
    /// A mode bead: cool white with the soft bead core, capped at luminance 0.25.
    case modeBead = 7
    /// A level bead of a positive level (a sphere): cyan with the soft bead core, capped at luminance 0.25.
    case beadPositive = 8
    /// A level bead of a negative level (a disc): magenta with the soft bead core, capped at luminance 0.25.
    case beadNegative = 9
    /// A used pump tile: amber with the soft pump core, capped at luminance 0.25.
    case tileUsed = 10
    /// An unused pump tile: lit silver metal, as ``metal``.
    case tileUnused = 11

    /// The class of the sheet: waterRising when the fountain rises, water otherwise. Cost: O(1). Deterministic.
    public static func water(rises: Bool) -> FountainPartClass {
        rises ? .waterRising : .water
    }

    /// The class of a crown: crownPassed when passed, crownDim otherwise. Cost: O(1). Deterministic.
    public static func crown(passed: Bool) -> FountainPartClass {
        passed ? .crownPassed : .crownDim
    }

    /// The class of a lid slab: lidTouched when a lid it covers is touched, lidClear otherwise.
    ///
    /// Cost: O(1). Deterministic.
    public static func lid(touched: Bool) -> FountainPartClass {
        touched ? .lidTouched : .lidClear
    }

    /// The class of an emitter vertex of code `code` for a term of `modes` mode beads and level sign `sign`: metal
    /// for code 0 (the stand) and codes past the beads, modeBead for 1 … modes, else beadPositive for a positive
    /// sign and beadNegative for a negative one (a zero level has no level beads).
    ///
    /// Range: any integers. Cost: O(1). Deterministic.
    public static func emitter(code: Int, modes: Int, levelBeads: Int, sign: Int) -> FountainPartClass {
        if code >= 1, code <= modes { return .modeBead }
        guard code > modes, code <= modes + levelBeads, sign != 0, code >= 1 else { return .metal }
        return sign > 0 ? .beadPositive : .beadNegative
    }

    /// The class of pump tile `tile` (0-based) when `used` tiles are used: tileUsed below `used`, else tileUnused.
    ///
    /// Range: any integers. Cost: O(1). Deterministic.
    public static func tile(_ tile: Int, used: Int) -> FountainPartClass {
        tile < used ? .tileUsed : .tileUnused
    }
}

/// The GLSL program class of a part (the `BF_PROGRAM` value of the fragment source; research D2).
///
/// Range: rim 0, emitter 1, pump 2, crowns 3, lids 4, sheet 5, backdrop 6. Cost: O(1). Deterministic.
public enum FountainProgramClass: Int, Sendable, CaseIterable {
    /// The basin's rim hoop: lit metal.
    case rim = 0
    /// An emitter: stand metal, mode beads and level beads by vertex code.
    case emitter = 1
    /// The pump gauge: used or unused tiles by vertex code.
    case pump = 2
    /// The crowns: passed or dim by vertex code and the crown flags.
    case crowns = 3
    /// The lid slabs: clear or touched by vertex code and the slab flags.
    case lids = 4
    /// The fountain sheet: water with the height ramp in uv.x and the ripple.
    case sheet = 5
    /// The radial backdrop quad, drawn first.
    case backdrop = 6

    /// The program of a scene part kind: basin → rim, fountain → sheet, crowns, lids, emitter and pump by name.
    ///
    /// Range: every kind. Cost: O(1). Deterministic.
    public static func program(for kind: FountainPartKind) -> FountainProgramClass {
        switch kind {
        case .basin: return .rim
        case .fountain: return .sheet
        case .crowns: return .crowns
        case .lids: return .lids
        case .emitter: return .emitter
        case .pump: return .pump
        }
    }
}
