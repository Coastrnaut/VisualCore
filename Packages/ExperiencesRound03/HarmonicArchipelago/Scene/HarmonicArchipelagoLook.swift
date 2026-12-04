// HarmonicArchipelagoLook — feature R03-G04-05 T-R03G0405-009 (agent C) (FR-R03G0405-002, 005, 007 … 009, 012;
// data-model.md §ArchipelagoLook, §ArchipelagoLookTable, §ArchipelagoLookError, §ArchipelagoPartClass; research D1,
// D3, D4, D8, D10; contract specs/r03-g04-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a
// Harmonic Archipelago frame: the refusals, the per-tier look settings on top of the shared `LitLight` and the shared
// `GlowSetting`, the four-tier look table with its canonical encoding (the shared `LookEncoding`) and digest, the glow
// graph and governor of a tier, the shading classes and the linear colour of each role.
//
// Validation order of a look: tier, the shared light (`LitLight`, only in the convenience initialiser that builds
// it), non-finite (declaration order), each range in declaration order, the rule shimmerAmplitude + rhythmAmplitude
// ≤ 0.8 (field "shimmerAmplitude+rhythmAmplitude", the sum as value), the beat period (70 … 700 and a multiple of 7,
// `.beatPeriod`), then the glow's soft start above the island cap 0.26 (field "glow.softStart"). The glow's own checks
// are the shared `GlowSetting`'s; its refusals are reported with the field prefixed "glow."
// (``ArchipelagoLook/glow(threshold:knee:intensity:radius:quality:)``). The first failure throws; a non-finite value
// is reported as `.range(field:value:)` with the value found. Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreShaderSource

/// Why a look setting or a membrane colouring was refused. Every case carries the reason code "r3-g04.look".
///
/// Range: the five cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum ArchipelagoLookError: Error, Sendable, Equatable {
    /// The tier is outside 0 … 3: the value found.
    case tier(Int)
    /// A field is non-finite or outside its range: the field's name (for example "rimPower", "interference",
    /// "shimmerAmplitude+rhythmAmplitude" or "glow.intensity") and the value found.
    case range(field: String, value: Double)
    /// The beat period is outside 70 … 700 or not a multiple of 7: the value found.
    case beatPeriod(Int)
    /// The shared light refused its inputs (`LitLight.init`): the shared error.
    case light(LitShadingError)
    /// The interference values of a membrane could not be written: its mesh is not a capped strip of the bridge's
    /// M + 1 rings (vertex or uv count), or the part is not that bridge's membrane. The bridge index.
    case interference(bridge: Int)

    /// The stable reason code of every case: "r3-g04.look". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g04.look"
    }
}

/// The look of one quality tier: the shared light, rim, membrane core, interference share, storm rim, shimmer, rhythm,
/// beat period and glow.
///
/// Range: per data-model.md §ArchipelagoLook (tier 0 … 3; the light checked by `LitLight`; rimPower 0.5 … 16;
/// rimIntensity 0 … 4; membraneCore 0 … 4; interference 0 … 1; stormRim 0 … 1; shimmerLength 0.05 … 1;
/// shimmerAmplitude 0 … 0.5; rhythmAmplitude 0 … 0.3 with shimmerAmplitude + rhythmAmplitude ≤ 0.8; beatPeriod
/// 70 … 700 and a multiple of 7; every Double finite; a glow whose soft start lies above 0.26). Cost: O(1).
/// Deterministic.
public struct ArchipelagoLook: Sendable, Equatable {
    /// The value a glow's soft start must lie above: the island cap `ArchipelagoShading.islandCap` (0.26), the
    /// highest cap of a non-emissive part (research D4).
    public static let softStartAbove: Double = ArchipelagoShading.islandCap
    /// The largest sum of shimmer and rhythm amplitude: 0.8 of the core gain.
    public static let amplitudeSumCap: Double = 0.8
    /// The allowed beat periods in frames, 70 … 700 (each also a multiple of `ticksPerPeriod`).
    public static let beatPeriodRange: ClosedRange<Int> = 70...700
    /// The membrane ticks per beat period: 7 (`HarmonicArchipelagoLevel.hold`), so each tick lasts P ÷ 7 frames.
    public static let ticksPerPeriod: Int = 7

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The rim falloff exponent of the held membranes' rim emission and the storm rim light, 0.5 … 16.
    public let rimPower: Double
    /// The rim-emission intensity of held membranes, 0 … 4.
    public let rimIntensity: Double
    /// The emissive core gain of held membranes before the shimmer and rhythm, 0 … 4.
    public let membraneCore: Double
    /// The share of a held membrane's core that follows its interference value, 0 … 1 (0: evenly bright).
    public let interference: Double
    /// The intensity of the storm's cold rim light, 0 … 1 (capped with the storm at 0.20).
    public let stormRim: Double
    /// The shimmer's wavelength as a fraction of the walkway's arc length, 0.05 … 1.
    public let shimmerLength: Double
    /// The travelling shimmer's amplitude as a fraction of the core gain, 0 … 0.5 (0: no shimmer).
    public let shimmerAmplitude: Double
    /// The rhythmic breathing's amplitude as a fraction of the core gain, 0 … 0.3.
    public let rhythmAmplitude: Double
    /// The beat period in frames, 70 … 700 and a multiple of 7.
    public let beatPeriod: Int
    /// The glow of this tier, or nil for none (the caller bypasses effects).
    public let glow: GlowSetting?

    /// A checked look over an already checked shared light. Order: tier, non-finite (declaration order), ranges
    /// (declaration order), the amplitude sum, the beat period, then the glow's soft start.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3; `.range(field:value:)` for the first non-finite or out-of-range
    ///   value; `.range(field: "shimmerAmplitude+rhythmAmplitude", value: sum)` for a sum above 0.8; `.beatPeriod`
    ///   for a period outside 70 … 700 or not a multiple of 7; `.range(field: "glow.softStart", value:)` for a glow
    ///   whose soft start is not above 0.26.
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, light: LitLight, rimPower: Double, rimIntensity: Double, membraneCore: Double,
                interference: Double, stormRim: Double, shimmerLength: Double, shimmerAmplitude: Double,
                rhythmAmplitude: Double, beatPeriod: Int, glow: GlowSetting?) throws(ArchipelagoLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let ranges: [(String, Double, ClosedRange<Double>)] = [
            ("rimPower", rimPower, 0.5...16), ("rimIntensity", rimIntensity, 0...4),
            ("membraneCore", membraneCore, 0...4), ("interference", interference, 0...1),
            ("stormRim", stormRim, 0...1), ("shimmerLength", shimmerLength, 0.05...1),
            ("shimmerAmplitude", shimmerAmplitude, 0...0.5), ("rhythmAmplitude", rhythmAmplitude, 0...0.3),
        ]
        for (name, value, _) in ranges where !value.isFinite {
            throw .range(field: name, value: value)
        }
        for (name, value, range) in ranges where !range.contains(value) {
            throw .range(field: name, value: value)
        }
        let sum: Double = shimmerAmplitude + rhythmAmplitude
        guard sum <= ArchipelagoLook.amplitudeSumCap else {
            throw .range(field: "shimmerAmplitude+rhythmAmplitude", value: sum)
        }
        guard ArchipelagoLook.beatPeriodRange.contains(beatPeriod),
              beatPeriod % ArchipelagoLook.ticksPerPeriod == 0 else { throw .beatPeriod(beatPeriod) }
        if let glow, !(glow.softStart > ArchipelagoLook.softStartAbove) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.rimPower = rimPower
        self.rimIntensity = rimIntensity
        self.membraneCore = membraneCore
        self.interference = interference
        self.stormRim = stormRim
        self.shimmerLength = shimmerLength
        self.shimmerAmplitude = shimmerAmplitude
        self.rhythmAmplitude = rhythmAmplitude
        self.beatPeriod = beatPeriod
        self.glow = glow
    }

    /// A checked look that builds its shared light from the raw values. Order: tier, the light (`LitLight.init`),
    /// then as the initialiser that takes a `LitLight`.
    ///
    /// - Parameters:
    ///   - keyLight: The direction towards the key light, finite and non-zero (stored normalised by `LitLight`).
    ///   - keyIntensity: The key light's diffuse intensity, 0 … 4.
    ///   - ambientSky: The ambient colour for normals facing +z (linear RGB, each channel 0 … 1).
    ///   - ambientGround: The ambient colour for normals facing −z (linear RGB, each channel 0 … 1).
    ///   - specularPower: The Blinn–Phong exponent, 1 … 128.
    ///   - specularIntensity: The specular intensity, 0 … 1.
    ///   - The other parameters: as the stored fields of the same names.
    /// - Throws: `.tier`; `.light(LitShadingError)` for a refused light; otherwise as the initialiser that takes a
    ///   `LitLight`.
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                ambientGround: SIMD3<Double>, specularPower: Double, specularIntensity: Double, rimPower: Double,
                rimIntensity: Double, membraneCore: Double, interference: Double, stormRim: Double,
                shimmerLength: Double, shimmerAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
                glow: GlowSetting?) throws(ArchipelagoLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let light: LitLight
        do throws(LitShadingError) {
            light = try LitLight(keyLight: keyLight, keyIntensity: keyIntensity, ambientSky: ambientSky,
                                 ambientGround: ambientGround, specularPower: specularPower,
                                 specularIntensity: specularIntensity)
        } catch {
            throw .light(error)
        }
        try self.init(tier: tier, light: light, rimPower: rimPower, rimIntensity: rimIntensity,
                      membraneCore: membraneCore, interference: interference, stormRim: stormRim,
                      shimmerLength: shimmerLength, shimmerAmplitude: shimmerAmplitude,
                      rhythmAmplitude: rhythmAmplitude, beatPeriod: beatPeriod, glow: glow)
    }

    /// A shared glow checked against this game's island cap: `GlowSetting(…, softStartAbove: 0.26)`, its refusals
    /// reported with the field prefixed "glow." (for example "glow.intensity" or "glow.softStart").
    ///
    /// - Parameters:
    ///   - threshold: The prefilter threshold, 0 … 16.
    ///   - knee: The soft knee, 0 … 1; `threshold · (1 − knee)` must lie above 0.26.
    ///   - intensity: The glow intensity, 0 … `GlowSetting.intensityCap` (1.5).
    ///   - radius: The blur radius, 1 … 16.
    ///   - quality: 0 (half-size blur) or 1 (quarter size).
    /// - Throws: `.range(field: "glow.<field>", value:)` for the shared setting's first refusal.
    /// - Complexity: O(1). Deterministic.
    public static func glow(threshold: Double, knee: Double, intensity: Double, radius: Int,
                            quality: Int) throws(ArchipelagoLookError) -> GlowSetting {
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: softStartAbove)
        } catch {
            throw mapped(error)
        }
    }

    /// The look refusal of a shared glow refusal: the same field prefixed "glow." and the same value.
    ///
    /// Cost: O(1). Deterministic.
    static func mapped(_ error: GlowSettingError) -> ArchipelagoLookError {
        switch error {
        case let .range(field, value):
            return .range(field: "glow." + field, value: value)
        }
    }

    /// The membrane tick drawn at `beat` (research D8): 7 · (b mod P) ÷ P with integer division, b mod P taken
    /// non-negative, so each tick lasts P ÷ 7 whole frames (60 at P = 420).
    ///
    /// Range: any beat; the result is 0 … 6 (beat 0 gives 0, beat P − 1 gives 6). Cost: O(1). Deterministic.
    public func tick(beat: Int) -> Int {
        let period: Int = beatPeriod
        let b: Int = ((beat % period) + period) % period
        return ArchipelagoLook.ticksPerPeriod * b / period
    }

    /// The shared effect graph of this look's glow (`GlowSetting.graph(reduceFlashing:)`), or nil without a glow.
    ///
    /// Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }
}

/// The four tiers of the Harmonic Archipelago look and their canonical digest.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(size) to encode. Deterministic: the
/// digest is equal on every platform.
public struct ArchipelagoLookTable: Sendable, Equatable {
    /// The first line of the canonical encoding: "ha-look 1".
    static let encodingHeader: String = LookEncoding.line(["ha-look", "1"])

    /// The look of every tier (data-model.md §ArchipelagoLook, research D10): the same light (key (0.35, −0.45, 0.82)
    /// normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04), specular 48 / 0.35), rim
    /// 2.5 / 0.6, membrane core 0.9, interference 0.6, storm rim 0.5, shimmer length 0.25 and beat period 420
    /// everywhere; shimmer amplitude 0.30 / 0.30 / 0.25 / 0; rhythm amplitude 0.12 / 0.12 / 0.08 / 0.08; glow
    /// (threshold 0.55, knee 0.5, intensity 1.0 / 0.9 / 0.8, radius 8 / 6 / 4, quality 0 / 0 / 1) on tiers 0 … 2 and
    /// none on tier 3.
    public static let standard: ArchipelagoLookTable =
        ArchipelagoLookTable(tiers: (0...3).map(ArchipelagoLookTable.standardLook))

    /// The looks, exactly four, tier i at index i.
    public let tiers: [ArchipelagoLook]

    /// A table; values are not checked (only `standard` is built). Cost: O(1).
    init(tiers: [ArchipelagoLook]) {
        self.tiers = tiers
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3 (or outside the table). Cost: O(1). Deterministic.
    public func look(tier: Int) throws(ArchipelagoLookError) -> ArchipelagoLook {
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

    /// The shared frame-time governor that picks this table's tier (FR-R03G0405-009): a `FrameTimeGovernor` with one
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

    /// The canonical lines, each through `LookEncoding.line`: "ha-look 1", the constants line, then one line per tier
    /// in order.
    ///
    /// The constants line is "constants", then `ArchipelagoShading`'s islandCap, ghostCap, stormCap, ghost r g b,
    /// membraneAlbedo, stoneAlbedo, stormAlbedo, rockShade, ghostFloor and stormRimColor r g b. A tier line holds
    /// tier, the light (keyLight x y z, keyIntensity, ambientSky r g b, ambientGround r g b, specularPower,
    /// specularIntensity), rimPower, rimIntensity, membraneCore, interference, stormRim, shimmerLength,
    /// shimmerAmplitude, rhythmAmplitude, beatPeriod, then the glow (threshold, knee, intensity, radius, quality) or
    /// the word "none". Doubles through `LookEncoding.number` (`%.17g`, round-trip exact), integers in decimal.
    /// Cost: O(size). Deterministic: identical text on every platform.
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
        fields += [ArchipelagoShading.islandCap, ArchipelagoShading.ghostCap, ArchipelagoShading.stormCap]
            .map(LookEncoding.number)
        fields.append(LookEncoding.vector(ArchipelagoShading.ghost))
        fields += [ArchipelagoShading.membraneAlbedo, ArchipelagoShading.stoneAlbedo, ArchipelagoShading.stormAlbedo,
                   ArchipelagoShading.rockShade, ArchipelagoShading.ghostFloor].map(LookEncoding.number)
        fields.append(LookEncoding.vector(ArchipelagoShading.stormRimColor))
        return LookEncoding.line(fields)
    }

    /// The canonical line of one look, LF-terminated.
    private static func line(_ look: ArchipelagoLook) -> String {
        let light: LitLight = look.light
        var fields: [String] = [String(look.tier), LookEncoding.vector(light.keyLight)]
        fields.append(LookEncoding.number(light.keyIntensity))
        fields += [LookEncoding.vector(light.ambientSky), LookEncoding.vector(light.ambientGround)]
        fields += [light.specularPower, light.specularIntensity].map(LookEncoding.number)
        fields += [look.rimPower, look.rimIntensity].map(LookEncoding.number)
        fields += [look.membraneCore, look.interference, look.stormRim].map(LookEncoding.number)
        fields += [look.shimmerLength, look.shimmerAmplitude, look.rhythmAmplitude].map(LookEncoding.number)
        fields.append(String(look.beatPeriod))
        if let glow = look.glow {
            fields += [glow.threshold, glow.knee, glow.intensity].map(LookEncoding.number)
            fields += [String(glow.radius), String(glow.quality)]
        } else {
            fields.append("none")
        }
        return LookEncoding.line(fields)
    }

    // MARK: Standard tiers

    /// The standard key light direction before normalisation: (0.35, −0.45, 0.82).
    static let standardKey: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)

    /// The standard look of `tier` (0 … 3); the values are constant and always valid.
    private static func standardLook(_ tier: Int) -> ArchipelagoLook {
        let shimmers: [Double] = [0.15, 0.15, 0.12, 0]
        let rhythms: [Double] = [0.12, 0.12, 0.08, 0.08]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do {
            let glow: GlowSetting? = tier < 3
                ? try ArchipelagoLook.glow(threshold: 0.55, knee: 0.5, intensity: glows[tier].intensity,
                                           radius: glows[tier].radius, quality: glows[tier].quality)
                : nil
            return try ArchipelagoLook(tier: tier, keyLight: standardKey, keyIntensity: 0.9,
                                       ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                       ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                                       specularIntensity: 0.35, rimPower: 2.5, rimIntensity: 0.25, membraneCore: 1.6,
                                       interference: 1.0, stormRim: 0.5, shimmerLength: 0.25,
                                       shimmerAmplitude: shimmers[tier], rhythmAmplitude: rhythms[tier],
                                       beatPeriod: 420, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}

/// The shading class of a part (research D3): the `HA_CLASS` define of its fragment program.
///
/// Range: island 0, membrane 1, stone 2, storm 3. Cost: O(1). Deterministic.
public enum ArchipelagoPartClass: Int, Sendable, CaseIterable {
    /// Islands: lit rock (uv.x 0) under a brighter lit gold crown (uv.x 1), capped at luminance 0.26.
    case island = 0
    /// Membranes: held, the lit role colour plus the interference-weighted, shimmering core and the rim emission (it
    /// glows); ghost, a dim grey-blue capped at luminance 0.25.
    case membrane = 1
    /// Stepping stones: dim lit role colour, capped at luminance 0.25.
    case stone = 2
    /// The storm volumes: dark lit role colour with a cold rim light, capped at luminance 0.20.
    case storm = 3

    /// The class of a scene part kind: island → island, membrane → membrane, stones → stone, storm → storm.
    /// Cost: O(1). Deterministic.
    public init(kind: ArchipelagoPartKind) {
        switch kind {
        case .island: self = .island
        case .membrane: self = .membrane
        case .stones: self = .stone
        case .storm: self = .storm
        }
    }
}

extension ArchipelagoColorRole {
    /// Linear RGB of the role (R03-G04-04 spec clarification §Colour roles); equal to the RGB of
    /// `HarmonicArchipelagoGeometryDrawing.color(_:)`, which stores linear values.
    ///
    /// Range: island (1.00, 0.85, 0.30), membrane (0.35, 0.85, 1.00), stone (0.80, 0.90, 1.00), storm (0.70, 0.35,
    /// 0.90). Cost: O(1). Deterministic: exact constants.
    public var linear: SIMD3<Double> {
        switch self {
        case .island: return SIMD3<Double>(1.00, 0.85, 0.30)
        case .membrane: return SIMD3<Double>(0.35, 0.85, 1.00)
        case .stone: return SIMD3<Double>(0.80, 0.90, 1.00)
        case .storm: return SIMD3<Double>(0.70, 0.35, 0.90)
        }
    }
}
