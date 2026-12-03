// RippleClockworkLook — feature R03-G02-05 T-R03G0205-009 (agent B) (FR-R03G0205-002, 005 … 007, 009, 012;
// data-model.md §ClockLook, §ClockLookTable, §ClockPartClass; research D1, D2, D4; contract
// specs/r03-g02-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a Ripple Clockwork frame: the
// refusals, the glow settings, the per-tier look settings on top of the shared `LitLight`, the four-tier look table
// with its canonical encoding and digest, the glow graph of a tier, the shading classes and the linear colour of
// each role.
//
// Validation order of a glow: non-finite (declaration order), threshold, knee, intensity, radius, quality, then the
// cap rule `threshold · (1 − knee)` > 0.25. Validation order of a look: tier, the shared light (`LitLight`, only in
// the convenience initialiser that builds it), non-finite (declaration order), then each range in declaration order.
// The first failure throws; a non-finite value is reported as `.range(field:value:)` with the value found. Nothing
// here reads time, randomness, GPU state or UIKit.
import Foundation
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreShaderSource

/// Why a look setting or a ripple sheet was refused. Every case carries the reason code "r3-g02.look".
///
/// Range: the four cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum ClockLookError: Error, Sendable, Equatable {
    /// The tier is outside 0 … 3: the value found.
    case tier(Int)
    /// A field is non-finite or outside its range: the field's name (for example "rimPower" or "glow.threshold") and
    /// the value found. The cap rule reports field "glow.softStart" with `threshold · (1 − knee)`.
    case range(field: String, value: Double)
    /// The shared light refused its inputs (`LitLight.init`): the shared error.
    case light(LitShadingError)
    /// The ripple sheet could not be built: the reason (a refused setting or tick, a non-finite reach, a snapshot
    /// without a path part, or the mesh error).
    case sheet(String)

    /// The stable reason code of every case: "r3-g02.look". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g02.look"
    }
}

/// The glow of one tier: the settings of the shared `emissive` pass (exposure 0 and tone map 0 are fixed).
///
/// Range: threshold 0 … 16, knee 0 … 1, `threshold · (1 − knee)` > 0.25 (`ClockLook.partLuminanceCap`), intensity
/// 0 … 1.5 (`ClockLook.glowCap`), radius 1 … 16, quality 0 (half-size blur) or 1 (quarter size). Cost: O(1).
/// Deterministic.
public struct ClockGlow: Sendable, Equatable {
    /// The luminance threshold of the prefilter, 0 … 16.
    public let threshold: Double
    /// The soft knee as a fraction of the threshold, 0 … 1; the soft start `threshold · (1 − knee)` is above 0.25.
    public let knee: Double
    /// The glow intensity, 0 … 1.5 (before Reduce Flashing halves it).
    public let intensity: Double
    /// The blur radius in blur-target pixels, 1 … 16.
    public let radius: Int
    /// The `emissive` quality: 0 for half-size blur targets, 1 for quarter size.
    public let quality: Int

    /// A checked glow. Order: non-finite, threshold, knee, intensity, radius, quality, then the cap rule.
    ///
    /// - Throws: `.range(field: "glow.<field>", value:)` for the first non-finite or out-of-range value, and
    ///   `.range(field: "glow.softStart", value:)` when `threshold · (1 − knee)` is not above 0.25.
    /// - Complexity: O(1). Deterministic.
    public init(threshold: Double, knee: Double, intensity: Double, radius: Int,
                quality: Int) throws(ClockLookError) {
        let finite: [(String, Double)] = [
            ("glow.threshold", threshold), ("glow.knee", knee), ("glow.intensity", intensity),
        ]
        for (name, value) in finite where !value.isFinite {
            throw .range(field: name, value: value)
        }
        guard threshold >= 0, threshold <= 16 else { throw .range(field: "glow.threshold", value: threshold) }
        guard knee >= 0, knee <= 1 else { throw .range(field: "glow.knee", value: knee) }
        guard intensity >= 0, intensity <= ClockLook.glowCap else {
            throw .range(field: "glow.intensity", value: intensity)
        }
        guard radius >= 1, radius <= 16 else { throw .range(field: "glow.radius", value: Double(radius)) }
        guard quality == 0 || quality == 1 else { throw .range(field: "glow.quality", value: Double(quality)) }
        let softStart: Double = threshold * (1 - knee)
        guard softStart > ClockLook.partLuminanceCap else {
            throw .range(field: "glow.softStart", value: softStart)
        }
        self.threshold = threshold
        self.knee = knee
        self.intensity = intensity
        self.radius = radius
        self.quality = quality
    }
}

/// The look of one quality tier: the shared light, rim, emissive cores, iridescence, ripple sheet and glow.
///
/// Range: per data-model.md (tier 0 … 3; the light checked by `LitLight`; rimPower 0.5 … 16; rimIntensity 0 … 4;
/// pathCore, particleCore and nodeCore 0 … 4; filmThicknessNm 100 … 1,000; filmIndex 1.2 … 2.0; rippleGrid 32 … 96;
/// rippleAmplitude 0 … 0.1; every Double finite). Cost: O(1). Deterministic.
public struct ClockLook: Sendable, Equatable {
    /// The highest glow intensity a look may use: 1.5.
    public static let glowCap: Double = 1.5
    /// The linear luminance cap of gear rings, volumes and the ripple sheet (research D1): 0.25; a glow's soft start
    /// must lie above it.
    public static let partLuminanceCap: Double = 0.25
    /// The linear luminance cap of target nodes: 0.37. It holds the node's sRGB-encoded peak luminance inside the
    /// clarification-4 band 0.6 … 0.7 (the key light and specular highlight alone reach about 0.91 linear on the green
    /// role), below the path's peak and above the glow's soft start 0.275.
    public static let nodeLuminanceCap: Double = 0.37
    /// The linear luminance cap of the selected gear ring while it is highlighted: 0.40 (R03-G02-06 clarification 3,
    /// research D7). It is a constant of the interaction, not of a tier, so it stays out of the look encoding and the
    /// look digest.
    public static let highlightLuminanceCap: Double = 0.40

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The rim-emission falloff exponent of the path, particle and nodes, 0.5 … 16.
    public let rimPower: Double
    /// The rim-emission intensity of the path, particle and nodes, 0 … 4.
    public let rimIntensity: Double
    /// The emissive core gain of the path, 0 … 4.
    public let pathCore: Double
    /// The emissive core gain of the particle, 0 … 4.
    public let particleCore: Double
    /// The emissive core gain of target nodes, 0 … 4.
    public let nodeCore: Double
    /// True when gear rings add thin-film iridescence.
    public let iridescence: Bool
    /// The gear-ring film thickness in nanometres, 100 … 1,000.
    public let filmThicknessNm: Double
    /// The gear-ring film refractive index, 1.2 … 2.0.
    public let filmIndex: Double
    /// The ripple sheet's cells per side, 32 … 96.
    public let rippleGrid: Int
    /// The ripple sheet's amplitude as a fraction of the reach R, 0 … 0.1.
    public let rippleAmplitude: Double
    /// The glow of this tier, or nil for none (the caller bypasses effects).
    public let glow: ClockGlow?

    /// A checked look over an already checked shared light. Order: tier, non-finite (declaration order), ranges
    /// (declaration order).
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3; `.range(field:value:)` for the first non-finite or out-of-range
    ///   value.
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, light: LitLight, rimPower: Double, rimIntensity: Double, pathCore: Double,
                particleCore: Double, nodeCore: Double, iridescence: Bool, filmThicknessNm: Double,
                filmIndex: Double, rippleGrid: Int, rippleAmplitude: Double,
                glow: ClockGlow?) throws(ClockLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let ranges: [(String, Double, ClosedRange<Double>)] = [
            ("rimPower", rimPower, 0.5...16), ("rimIntensity", rimIntensity, 0...4), ("pathCore", pathCore, 0...4),
            ("particleCore", particleCore, 0...4), ("nodeCore", nodeCore, 0...4),
            ("filmThicknessNm", filmThicknessNm, 100...1_000), ("filmIndex", filmIndex, 1.2...2.0),
            ("rippleGrid", Double(rippleGrid), 32...96), ("rippleAmplitude", rippleAmplitude, 0...0.1),
        ]
        for (name, value, _) in ranges where !value.isFinite {
            throw .range(field: name, value: value)
        }
        for (name, value, range) in ranges where !range.contains(value) {
            throw .range(field: name, value: value)
        }
        self.tier = tier
        self.light = light
        self.rimPower = rimPower
        self.rimIntensity = rimIntensity
        self.pathCore = pathCore
        self.particleCore = particleCore
        self.nodeCore = nodeCore
        self.iridescence = iridescence
        self.filmThicknessNm = filmThicknessNm
        self.filmIndex = filmIndex
        self.rippleGrid = rippleGrid
        self.rippleAmplitude = rippleAmplitude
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
    /// - Throws: `.tier`; `.light(LitShadingError)` for a refused light; `.range(field:value:)` otherwise.
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                ambientGround: SIMD3<Double>, specularPower: Double, specularIntensity: Double, rimPower: Double,
                rimIntensity: Double, pathCore: Double, particleCore: Double, nodeCore: Double, iridescence: Bool,
                filmThicknessNm: Double, filmIndex: Double, rippleGrid: Int, rippleAmplitude: Double,
                glow: ClockGlow?) throws(ClockLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let light: LitLight
        do throws(LitShadingError) {
            light = try LitLight(keyLight: keyLight, keyIntensity: keyIntensity, ambientSky: ambientSky,
                                 ambientGround: ambientGround, specularPower: specularPower,
                                 specularIntensity: specularIntensity)
        } catch {
            throw .light(error)
        }
        try self.init(tier: tier, light: light, rimPower: rimPower, rimIntensity: rimIntensity, pathCore: pathCore,
                      particleCore: particleCore, nodeCore: nodeCore, iridescence: iridescence,
                      filmThicknessNm: filmThicknessNm, filmIndex: filmIndex, rippleGrid: rippleGrid,
                      rippleAmplitude: rippleAmplitude, glow: glow)
    }

    /// The shared effect graph of this look's glow (see `ClockLookTable.glowGraph(tier:reduceFlashing:)`).
    ///
    /// Cost: O(1). Deterministic.
    func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        guard let glow else { return nil }
        let intensity: Double = reduceFlashing ? glow.intensity * 0.5 : glow.intensity
        let emissive: EffectPassDescription = EffectPassDescription(
            id: ClockLookTable.glowPassID, type: "emissive", inputs: ["input": effectSceneSource],
            output: ClockLookTable.glowOutput, scale: 1,
            params: [
                "threshold": [glow.threshold], "knee": [glow.knee], "intensity": [intensity],
                "radius": [Double(glow.radius)], "quality": [Double(glow.quality)], "exposure": [0], "tonemap": [0],
            ])
        guard reduceFlashing else {
            return EffectGraphDescription(passes: [emissive], output: ClockLookTable.glowOutput)
        }
        // The shared limiter at its default rate, measuring linear light behind the emissive pass (feature 207).
        let limiter: EffectPassDescription = EffectPassDescription(
            id: ClockLookTable.flashLimitPassID, type: "flashLimit", inputs: ["input": ClockLookTable.glowOutput],
            output: ClockLookTable.flashLimitOutput, scale: 1,
            params: ["limit": [FlashLimiterModel().limitPerSecond], "linear": [1]])
        return EffectGraphDescription(passes: [emissive, limiter], output: ClockLookTable.flashLimitOutput)
    }
}

/// The four tiers of the Ripple Clockwork look and their canonical digest.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(size) to encode. Deterministic: the
/// digest is equal on every platform.
public struct ClockLookTable: Sendable, Equatable {
    /// The pass id of the glow: "glow".
    static let glowPassID: String = "glow"
    /// The output of the glow pass: "out".
    static let glowOutput: String = "out"
    /// The pass id of the flash limiter under Reduce Flashing: "flashLimit".
    static let flashLimitPassID: String = "flashLimit"
    /// The output of the flash limiter under Reduce Flashing: "limited".
    static let flashLimitOutput: String = "limited"
    /// The first line of the canonical encoding: "rc-look 1".
    static let encodingHeader: String = "rc-look 1\n"

    /// The look of every tier (data-model.md): the same light, rim and cores everywhere; iridescence on tiers 0 … 2;
    /// ripple grids 64 / 48 / 40 / 32; glow (0.55, 0.5, 1.0 / 0.9 / 0.8, radius 8 / 6 / 4, quality 0 / 0 / 1) on
    /// tiers 0 … 2 and none on tier 3.
    public static let standard: ClockLookTable = ClockLookTable(tiers: (0...3).map(ClockLookTable.standardLook))

    /// The looks, exactly four, tier i at index i.
    public let tiers: [ClockLook]

    /// A table; values are not checked (only `standard` is built). Cost: O(1).
    init(tiers: [ClockLook]) {
        self.tiers = tiers
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3 (or outside the table). Cost: O(1). Deterministic.
    public func tier(_ tier: Int) throws(ClockLookError) -> ClockLook {
        guard tier >= 0, tier <= 3, tier < tiers.count else { throw .tier(tier) }
        return tiers[tier]
    }

    /// The shared effect graph of `tier`'s glow, or nil when the tier has no glow (tier 3) or is outside the table.
    ///
    /// One `emissive` pass "glow" reads input "input" ← "scene" and writes "out" at scale 1 with the tier's
    /// threshold, knee, intensity, radius and quality, exposure 0 and tonemap 0; the graph output is "out". With
    /// `reduceFlashing` the intensity is halved and the shared `flashLimit` pass "flashLimit" (limit
    /// `FlashLimiterModel().limitPerSecond`, linear 1) reads "out" and writes "limited", the graph output. A caller
    /// using this graph leaves `EffectScene.reduceFlashing` off, so the limiter runs once.
    ///
    /// Cost: O(1). Deterministic.
    public func glowGraph(tier: Int, reduceFlashing: Bool) -> EffectGraphDescription? {
        guard tier >= 0, tier < tiers.count else { return nil }
        return tiers[tier].glowGraph(reduceFlashing: reduceFlashing)
    }

    /// The shared frame-time governor that picks this table's tier (FR-R03G0205-008, T-R03G0205-031): a
    /// `FrameTimeGovernor` with one level per tier, so a governor level is a tier for ``tier(_:)``.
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

    /// The canonical encoding: "rc-look 1\n", the constants line (the part and node luminance caps and the sheet
    /// spectrum ends), then one line per tier in order with the fields in declaration order separated by single spaces
    /// and ended by LF.
    ///
    /// A line holds tier, the light (keyLight x y z, keyIntensity, ambientSky r g b, ambientGround r g b,
    /// specularPower, specularIntensity), rimPower, rimIntensity, pathCore, particleCore, nodeCore, iridescence (1 or
    /// 0), filmThicknessNm, filmIndex, rippleGrid, rippleAmplitude, then the glow (threshold, knee, intensity, radius,
    /// quality) or the word "none". Doubles are written with `%.17g` (round-trip exact), integers in decimal.
    /// Cost: O(size). Deterministic: identical bytes on every platform.
    public func encoded() -> Data {
        var text: String = Self.encodingHeader
        text += Self.constantsLine()
        for look in tiers {
            text += Self.line(look)
        }
        return Data(text.utf8)
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``encoded()``: 64 characters. Cost: O(size).
    /// Deterministic.
    public var digest: String {
        StableHash.sha256Hex(Array(encoded()))
    }

    // MARK: Canonical encoding

    /// The canonical line of the look constants shared by every tier (T-R03G0205-032): "constants", the part and node
    /// luminance caps, then the sheet spectrum's low and high linear colours, LF-terminated.
    private static func constantsLine() -> String {
        var fields: [String] = ["constants"]
        fields += [ClockLook.partLuminanceCap, ClockLook.nodeLuminanceCap].map(number)
        let low: SIMD3<Double> = ClockShading.sheetLow
        let high: SIMD3<Double> = ClockShading.sheetHigh
        fields += [low.x, low.y, low.z, high.x, high.y, high.z].map(number)
        return fields.joined(separator: " ") + "\n"
    }

    /// The canonical line of one look, LF-terminated.
    private static func line(_ look: ClockLook) -> String {
        let light: LitLight = look.light
        var fields: [String] = [String(look.tier)]
        fields += [light.keyLight.x, light.keyLight.y, light.keyLight.z, light.keyIntensity].map(number)
        fields += [light.ambientSky.x, light.ambientSky.y, light.ambientSky.z].map(number)
        fields += [light.ambientGround.x, light.ambientGround.y, light.ambientGround.z].map(number)
        fields += [light.specularPower, light.specularIntensity, look.rimPower, look.rimIntensity].map(number)
        fields += [look.pathCore, look.particleCore, look.nodeCore].map(number)
        fields.append(look.iridescence ? "1" : "0")
        fields += [look.filmThicknessNm, look.filmIndex].map(number)
        fields.append(String(look.rippleGrid))
        fields.append(number(look.rippleAmplitude))
        if let glow = look.glow {
            fields += [glow.threshold, glow.knee, glow.intensity].map(number)
            fields += [String(glow.radius), String(glow.quality)]
        } else {
            fields.append("none")
        }
        return fields.joined(separator: " ") + "\n"
    }

    /// A Double as `%.17g` (C locale: a point as the decimal separator).
    private static func number(_ value: Double) -> String {
        String(format: "%.17g", value)
    }

    // MARK: Standard tiers

    /// The standard key light direction before normalisation: (−0.4, −0.5, 0.77).
    static let standardKey: SIMD3<Double> = SIMD3<Double>(-0.4, -0.5, 0.77)
    /// The standard emissive core of the path: 0.4 (tier-0 linear peak 0.951 on the 32 × 32 grid, ≥ 0.7).
    static let standardPathCore: Double = 0.4
    /// The standard emissive core of the particle: 0.8 (linear peak 1.0, ≥ 0.9; the whole sphere stays white-hot).
    static let standardParticleCore: Double = 0.8
    /// The standard emissive core of nodes: 0.25 (peak held at the node cap 0.37; every lit node fragment
    /// stays above the ring cap 0.25).
    static let standardNodeCore: Double = 0.25

    /// The standard look of `tier` (0 … 3); the values are constant and always valid.
    private static func standardLook(_ tier: Int) -> ClockLook {
        let grids: [Int] = [64, 48, 40, 32]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do {
            let glow: ClockGlow? = tier < 3
                ? try ClockGlow(threshold: 0.55, knee: 0.5, intensity: glows[tier].intensity,
                                radius: glows[tier].radius, quality: glows[tier].quality)
                : nil
            return try ClockLook(tier: tier, keyLight: standardKey, keyIntensity: 0.8,
                                 ambientSky: SIMD3<Double>(0.10, 0.12, 0.18),
                                 ambientGround: SIMD3<Double>(0.03, 0.03, 0.05), specularPower: 48,
                                 specularIntensity: 0.35, rimPower: 3.0, rimIntensity: 0.8,
                                 pathCore: standardPathCore, particleCore: standardParticleCore,
                                 nodeCore: standardNodeCore, iridescence: tier < 3, filmThicknessNm: 420,
                                 filmIndex: 1.45, rippleGrid: grids[tier], rippleAmplitude: 0.05, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}

/// The shading class of a part (research D2): the `RC_CLASS` define of its fragment program.
///
/// Range: path 0, particle 1, node 2, ring 3 (gear rings), matte 4 (volumes), sheet 5 (the ripple sheet).
/// Cost: O(1). Deterministic.
public enum ClockPartClass: Int, Sendable, CaseIterable {
    /// The path: lit, with rim emission and the path core (it glows).
    case path = 0
    /// The particle: lit, with rim emission and the particle core (it glows brightest).
    case particle = 1
    /// Target nodes: lit, with rim emission and the weaker node core, capped at luminance 0.37 (they glow softly).
    case node = 2
    /// Gear rings: lit, with optional thin-film iridescence, capped at luminance 0.25.
    case ring = 3
    /// Forbidden volumes: lit, no emission, capped at luminance 0.25.
    case matte = 4
    /// The ripple sheet: lit spectrum colour by normalised height, capped at luminance 0.25.
    case sheet = 5

    /// The class of a scene part kind: path → path, particle → particle, node → node, gear → ring, volume → matte
    /// (the sheet is not a scene part). Cost: O(1). Deterministic.
    public init(kind: ClockPartKind) {
        switch kind {
        case .path: self = .path
        case .particle: self = .particle
        case .node: self = .node
        case .gear: self = .ring
        case .volume: self = .matte
        }
    }
}

extension ClockColorRole {
    /// Linear RGB of the role (R03-G02-04 spec §Colour roles); equal to the RGB of
    /// `RippleClockworkGeometryDrawing.color(_:)`.
    ///
    /// Range: path (0.20, 0.85, 1.00), gear (1.00, 0.80, 0.25), node (0.30, 1.00, 0.55), volume (0.60, 0.12, 0.12),
    /// particle (0.95, 0.95, 0.95). Cost: O(1). Deterministic: exact constants.
    public var linear: SIMD3<Double> {
        switch self {
        case .path: return SIMD3<Double>(0.20, 0.85, 1.00)
        case .gear: return SIMD3<Double>(1.00, 0.80, 0.25)
        case .node: return SIMD3<Double>(0.30, 1.00, 0.55)
        case .volume: return SIMD3<Double>(0.60, 0.12, 0.12)
        case .particle: return SIMD3<Double>(0.95, 0.95, 0.95)
        }
    }
}
