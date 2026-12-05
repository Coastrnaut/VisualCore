// GradientLocksmithLook — feature R03-G06-05 T-R03G0605-008 (agent C) (FR-R03G0605-001, 002, 006, 008, 009, 012;
// data-model.md §LockLook, §LockLookTable, §LockLookError, §LockPartClass; research D2, D5, D8; contract
// specs/r03-g06-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a Gradient Locksmith frame: the
// refusals, the per-tier look settings on top of the shared `LitLight`, `RadialGradient` and `GlowSetting`, the
// four-tier look table with its canonical encoding (the shared `LookEncoding`) and digest, the glow graph and governor
// of a tier, and the shading classes.
//
// Validation order of a look (research D5): tier (0 … 3, `.tier`); non-finite values in field order; each range in
// field order (glassRimPower 0.5 … 16, glassRimIntensity 0 … 4, glassTint 0 … 1, filmThickness 100 … 1,000,
// filmIndex 1.2 … 2.0, filmStrength 0 … 1, pegCore 0 … 4, hubCore 0 … 4, beltCore 0 … 1, pulseLength 0.05 … 1,
// pulseAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3); the rule pulseAmplitude + rhythmAmplitude ≤ 0.8 (field
// "amplitudeSum", the sum as value); the beat period 60 … 720 (field "beatPeriod"); every backdrop channel ≤ 0.05
// (fields "backdrop.inner.r" … "backdrop.outer.b"); then the glow's soft start above 0.25 (field "glow.softStart").
// The shared pieces check themselves when they are built: their refusals are reported with the field prefixed
// "light.", "backdrop." or "glow." by
// ``LockLook/light(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:)``,
// ``LockLook/backdrop(inner:outer:radius:falloff:)`` and ``LockLook/glow(threshold:knee:intensity:radius:quality:)``.
// The first failure throws; a non-finite value is reported as `.range(field:value:)` with the value found. Nothing
// here reads time, randomness, GPU state or UIKit.
import Foundation
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a look setting or a part coding was refused. Every case carries the reason code "r3-g06.look".
///
/// Range: the three cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum LockLookError: Error, Sendable, Equatable {
    /// The tier is outside 0 … 3: the value found.
    case tier(Int)
    /// A field is non-finite or outside its range: the field's name (for example "glassRimPower", "amplitudeSum",
    /// "beatPeriod", "backdrop.inner.r", "light.keyIntensity" or "glow.intensity") and the value found.
    case range(field: String, value: Double)
    /// A part's vertices could not be coded (run totals that differ from the mesh's vertex count, a uv array of
    /// another length, a wheel or offset outside the level, or a refused shared `VertexCode` call): the part,
    /// "<kind> <index>".
    case codes(part: String)

    /// The stable reason code of every case: "r3-g06.look". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g06.look"
    }
}

/// The look of one quality tier: the shared light, the glass rim, tint and thin-film sheen, the peg, hub and belt
/// cores, the belt pulse, the beat period, the backdrop gradient and the glow.
///
/// Range: per data-model.md §LockLook (see the file header for the ranges and the check order). Cost: O(1).
/// Deterministic.
public struct LockLook: Sendable, Equatable {
    /// The value a glow's soft start must lie above: 0.25, the highest luminance cap of a non-emissive class
    /// (`LockShading` glass, metal, dim and belt caps; research D2).
    public static let softStartAbove: Double = max(LockShading.glassCap, LockShading.metalCap, LockShading.dimCap,
                                                   LockShading.beltCap)
    /// The largest sum of pulse and rhythm amplitude: 0.8 of the core gain.
    public static let amplitudeSumCap: Double = 0.8
    /// The allowed beat periods in frames, 60 … 720.
    public static let beatPeriodRange: ClosedRange<Int> = 60...720
    /// The largest backdrop channel, inner and outer: 0.05 (a dark night behind the lock).
    public static let backdropChannelCap: Double = 0.05

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The rim falloff exponent of the glass blocks' rim emission, 0.5 … 16.
    public let glassRimPower: Double
    /// The rim-emission intensity of the glass blocks, 0 … 4.
    public let glassRimIntensity: Double
    /// How far a block's tint moves from the untinted glass towards its spoke's hue, 0 … 1.
    public let glassTint: Double
    /// The thin-film thickness of the glass sheen in nanometres, 100 … 1,000.
    public let filmThickness: Double
    /// The thin-film refractive index of the glass sheen, 1.2 … 2.0 (the shared range).
    public let filmIndex: Double
    /// The strength of the glass sheen at grazing view, 0 … 1 (0: no sheen).
    public let filmStrength: Double
    /// The emissive core gain of a held peg's head ring, 0 … 4.
    public let pegCore: Double
    /// The emissive core gain of the open hub, 0 … 4.
    public let hubCore: Double
    /// The emissive core gain of the belts before the pulse and rhythm, 0 … 1.
    public let beltCore: Double
    /// The pulse's wavelength as a fraction of a belt bar's length, 0.05 … 1.
    public let pulseLength: Double
    /// The travelling pulse's amplitude as a fraction of the core gain, 0 … 0.5 (0: no pulse).
    public let pulseAmplitude: Double
    /// The rhythmic breathing's amplitude as a fraction of the core gain, 0 … 0.3.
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
    public init(tier: Int, light: LitLight, glassRimPower: Double, glassRimIntensity: Double, glassTint: Double,
                filmThickness: Double, filmIndex: Double, filmStrength: Double, pegCore: Double, hubCore: Double,
                beltCore: Double, pulseLength: Double, pulseAmplitude: Double, rhythmAmplitude: Double,
                beatPeriod: Int, backdrop: RadialGradient, glow: GlowSetting?) throws(LockLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let ranges: [(String, Double, ClosedRange<Double>)] = [
            ("glassRimPower", glassRimPower, 0.5...16), ("glassRimIntensity", glassRimIntensity, 0...4),
            ("glassTint", glassTint, 0...1), ("filmThickness", filmThickness, 100...1000),
            ("filmIndex", filmIndex, 1.2...2.0), ("filmStrength", filmStrength, 0...1),
            ("pegCore", pegCore, 0...4), ("hubCore", hubCore, 0...4), ("beltCore", beltCore, 0...1),
            ("pulseLength", pulseLength, 0.05...1), ("pulseAmplitude", pulseAmplitude, 0...0.5),
            ("rhythmAmplitude", rhythmAmplitude, 0...0.3),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(ranges) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        let sum: Double = pulseAmplitude + rhythmAmplitude
        guard sum <= LockLook.amplitudeSumCap else { throw .range(field: "amplitudeSum", value: sum) }
        guard LockLook.beatPeriodRange.contains(beatPeriod) else {
            throw .range(field: "beatPeriod", value: Double(beatPeriod))
        }
        let channels: [(String, Double)] = [
            ("backdrop.inner.r", backdrop.inner.x), ("backdrop.inner.g", backdrop.inner.y),
            ("backdrop.inner.b", backdrop.inner.z), ("backdrop.outer.r", backdrop.outer.x),
            ("backdrop.outer.g", backdrop.outer.y), ("backdrop.outer.b", backdrop.outer.z),
        ]
        for (field, value) in channels where !(value <= LockLook.backdropChannelCap) {
            throw .range(field: field, value: value)
        }
        if let glow, !(glow.softStart > LockLook.softStartAbove) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.glassRimPower = glassRimPower
        self.glassRimIntensity = glassRimIntensity
        self.glassTint = glassTint
        self.filmThickness = filmThickness
        self.filmIndex = filmIndex
        self.filmStrength = filmStrength
        self.pegCore = pegCore
        self.hubCore = hubCore
        self.beltCore = beltCore
        self.pulseLength = pulseLength
        self.pulseAmplitude = pulseAmplitude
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
                             specularIntensity: Double) throws(LockLookError) -> LitLight {
        do throws(LitShadingError) {
            return try LitLight(keyLight: keyLight, keyIntensity: keyIntensity, ambientSky: ambientSky,
                                ambientGround: ambientGround, specularPower: specularPower,
                                specularIntensity: specularIntensity)
        } catch {
            switch error {
            case .keyLight:
                let lengthSquared: Double = (keyLight * keyLight).sum()
                throw .range(field: "light.keyLight", value: lengthSquared.isFinite ? lengthSquared : .nan)
            case let .keyIntensity(value):
                throw .range(field: "light.keyIntensity", value: value)
            case .ambient:
                var found: Double = .nan
                for channel in [ambientSky.x, ambientSky.y, ambientSky.z,
                                ambientGround.x, ambientGround.y, ambientGround.z]
                where !(channel >= 0 && channel <= 1) {
                    found = channel
                    break
                }
                throw .range(field: "light.ambient", value: found)
            case let .specularPower(value):
                throw .range(field: "light.specularPower", value: value)
            case let .specularIntensity(value):
                throw .range(field: "light.specularIntensity", value: value)
            }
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
                            quality: Int) throws(LockLookError) -> GlowSetting {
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
    ///   - inner: The linear colour at the lock's projected centre, each channel finite and 0 … 1.
    ///   - outer: The linear colour at and beyond `radius`, each channel finite and 0 … 1.
    ///   - radius: The normalised distance where the outer colour is reached, finite and > 0.
    ///   - falloff: The exponent of the blend, finite and > 0.
    /// - Throws: `.range(field: "backdrop.<field>", value:)` for the shared gradient's first refusal.
    /// - Complexity: O(1). Deterministic.
    public static func backdrop(inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                                falloff: Double) throws(LockLookError) -> RadialGradient {
        do throws(RadialGradientError) {
            return try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff)
        } catch {
            switch error {
            case let .range(field, value):
                throw .range(field: "backdrop." + field, value: value)
            }
        }
    }

    /// The shared effect graph of this look's glow (`GlowSetting.graph(reduceFlashing:)`), or nil without a glow.
    ///
    /// Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }
}

/// The four tiers of the Gradient Locksmith look and their canonical digest.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(size) to encode. Deterministic: the
/// digest is equal on every platform.
public struct LockLookTable: Sendable, Equatable {
    /// The first line of the canonical encoding: "gl-look 1".
    static let encodingHeader: String = LookEncoding.line(["gl-look", "1"])

    /// The look of every tier (data-model.md §LockLook, research D8): the same light (key (0.35, −0.45, 0.82)
    /// normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35), glass rim
    /// 2.5 / 0.35, glass tint 0.7, film 420 nm at index 1.45, peg core 1.6, hub core 2.0, belt core 0.15, pulse
    /// length 0.25, beat period 480 and backdrop (inner (0.020, 0.025, 0.050), outer (0.003, 0.004, 0.010), radius 1,
    /// falloff 1.5) everywhere; film strength 0.40 / 0.40 / 0.25 / 0; pulse amplitude 0.30 / 0.30 / 0.20 / 0; rhythm
    /// amplitude 0.10 / 0.10 / 0.08 / 0.08; glow (threshold 0.55, knee 0.5, intensity 1.0 / 0.9 / 0.8, radius 8 / 6 /
    /// 4, quality 0 / 0 / 1) on tiers 0 … 2 and none on tier 3.
    public static let standard: LockLookTable = LockLookTable(tiers: (0...3).map(LockLookTable.standardLook))

    /// The looks, exactly four, tier i at index i.
    public let tiers: [LockLook]

    /// A table; values are not checked (only `standard` is built). Cost: O(1).
    init(tiers: [LockLook]) {
        self.tiers = tiers
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3 (or outside the table). Cost: O(1). Deterministic.
    public func look(tier: Int) throws(LockLookError) -> LockLook {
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

    /// The shared frame-time governor that picks this table's tier (FR-R03G0605-009): a `FrameTimeGovernor` with one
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

    /// The canonical lines, each through `LookEncoding.line`: "gl-look 1", the constants line, then one line per
    /// tier in order.
    ///
    /// The constants line is "constants", then `LockShading`'s glassWhite r g b, glassAlbedo, glassCap,
    /// sheenEdgePower, silverColor r g b, goldColor r g b, metalAlbedo, metalCap, pegAlbedo, dimLevel, dimCap, amber
    /// r g b, beltAlbedo, beltCap, warm r g b and headHeight. A tier line holds tier, the light (keyLight x y z,
    /// keyIntensity, ambientSky r g b, ambientGround r g b, specularPower, specularIntensity), glassRimPower,
    /// glassRimIntensity, glassTint, filmThickness, filmIndex, filmStrength, pegCore, hubCore, beltCore, pulseLength,
    /// pulseAmplitude, rhythmAmplitude, beatPeriod, the backdrop (inner r g b, outer r g b, radius, falloff), then
    /// the glow (threshold, knee, intensity, radius, quality) or the word "none". Doubles through
    /// `LookEncoding.number` (`%.17g`, round-trip exact), integers in decimal. Cost: O(size). Deterministic:
    /// identical text on every platform.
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
        var fields: [String] = ["constants"]
        for constant in LockShading.canonicalConstants {
            switch constant {
            case let .color(value): fields.append(LookEncoding.vector(value))
            case let .scalar(value): fields.append(LookEncoding.number(value))
            }
        }
        return LookEncoding.line(fields)
    }

    /// The canonical line of one look, LF-terminated.
    private static func line(_ look: LockLook) -> String {
        var fields: [String] = [String(look.tier)] + look.light.encodingFields
        fields += [look.glassRimPower, look.glassRimIntensity, look.glassTint].map(LookEncoding.number)
        fields += [look.filmThickness, look.filmIndex, look.filmStrength].map(LookEncoding.number)
        fields += [look.pegCore, look.hubCore, look.beltCore].map(LookEncoding.number)
        fields += [look.pulseLength, look.pulseAmplitude, look.rhythmAmplitude].map(LookEncoding.number)
        fields.append(String(look.beatPeriod))
        fields += [LookEncoding.vector(look.backdrop.inner), LookEncoding.vector(look.backdrop.outer)]
        fields += [look.backdrop.radius, look.backdrop.falloff].map(LookEncoding.number)
        fields += GlowSetting.encodingFields(look.glow)
        return LookEncoding.line(fields)
    }

    // MARK: Standard tiers

    /// The standard key light direction before normalisation: (0.35, −0.45, 0.82).
    static let standardKey: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)

    /// The standard look of `tier` (0 … 3); the values are constant and always valid.
    private static func standardLook(_ tier: Int) -> LockLook {
        let films: [Double] = [0.40, 0.40, 0.25, 0]
        let pulses: [Double] = [0.30, 0.30, 0.20, 0]
        let rhythms: [Double] = [0.10, 0.10, 0.08, 0.08]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do throws(LockLookError) {
            let glow: GlowSetting? = tier < 3
                ? try LockLook.glow(threshold: 0.55, knee: 0.5, intensity: glows[tier].intensity,
                                    radius: glows[tier].radius, quality: glows[tier].quality)
                : nil
            let light: LitLight = try LockLook.light(keyLight: standardKey, keyIntensity: 0.9,
                                                     ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                                     ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                                                     specularPower: 48, specularIntensity: 0.35)
            let backdrop: RadialGradient = try LockLook.backdrop(inner: SIMD3<Double>(0.020, 0.025, 0.050),
                                                                 outer: SIMD3<Double>(0.003, 0.004, 0.010),
                                                                 radius: 1, falloff: 1.5)
            return try LockLook(tier: tier, light: light, glassRimPower: 2.5, glassRimIntensity: 0.35,
                                glassTint: 0.7, filmThickness: 420, filmIndex: 1.45, filmStrength: films[tier],
                                pegCore: 1.6, hubCore: 2.0, beltCore: 0.15, pulseLength: 0.25,
                                pulseAmplitude: pulses[tier], rhythmAmplitude: rhythms[tier], beatPeriod: 480,
                                backdrop: backdrop, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}

/// The shading class of a vertex, fragment or part (research D2): the class `gl_shade` takes.
///
/// Range: glass 0, silver 1, gold 2, stem 3, ring 4, dim 5, belt 6, hubOpen 7, hubClosed 8; the backdrop is shaded
/// apart. Cost: O(1). Deterministic.
public enum LockPartClass: Int, Sendable, CaseIterable {
    /// Glass blocks (wheel codes 1 … 12): the spoke's tint with rim and thin-film sheen, capped at luminance 0.25.
    case glass = 0
    /// A free wheel's handle (wheel code 0): lit silver metal, capped at luminance 0.18.
    case silver = 1
    /// A geared wheel's teeth (wheel code 0): lit gold metal, capped at luminance 0.18.
    case gold = 2
    /// A held peg's stem (y below `LockShading.headHeight`): lit silver metal, capped at luminance 0.18.
    case stem = 3
    /// A held peg's head ring (y at or above `LockShading.headHeight`): the outer hue with the emissive peg core
    /// (it glows); no cap.
    case ring = 4
    /// An unheld peg, whole: its dim hue with a flat level, capped at luminance 0.25; no emission.
    case dim = 5
    /// A belt bar: amber times the travelling gain, capped at luminance 0.25.
    case belt = 6
    /// The hub of an open lock: warm white with the emissive hub core (it glows); no cap.
    case hubOpen = 7
    /// The hub of a closed lock: lit silver metal, capped at luminance 0.18.
    case hubClosed = 8

    /// The class of a wheel vertex: glass for codes 1 … 12, else gold on a geared wheel and silver otherwise (the
    /// fixed wheel has no code-0 vertices).
    ///
    /// Range: any code. Cost: O(1). Deterministic.
    public static func wheel(code: Int, geared: Bool) -> LockPartClass {
        if code >= 1, code <= 12 { return .glass }
        return geared ? .gold : .silver
    }

    /// The class of a peg point at world height `height` of a pin that holds or not: unheld → dim; held → ring at
    /// `height` ≥ `LockShading.headHeight` (0.27), stem below (a non-finite height counts as the stem).
    ///
    /// Range: any height. Cost: O(1). Deterministic.
    public static func pin(held: Bool, height: Double) -> LockPartClass {
        guard held else { return .dim }
        return height >= LockShading.headHeight ? .ring : .stem
    }

    /// The class of the hub: hubOpen when the lock is open, hubClosed otherwise.
    ///
    /// Cost: O(1). Deterministic.
    public static func hub(open: Bool) -> LockPartClass {
        open ? .hubOpen : .hubClosed
    }
}
