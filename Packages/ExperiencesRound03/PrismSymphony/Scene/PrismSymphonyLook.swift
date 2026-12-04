// PrismSymphonyLook — feature R03-G03-05 T-R03G0305-011 (agent D) (FR-R03G0305-002, 005, 007 … 009, 012;
// data-model.md §PrismLook, §PrismLookTable, §PrismLookError, §PrismPartClass; research D1, D4, D5, D8; contract
// specs/r03-g03-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a Prism Symphony frame: the
// refusals, the per-tier look settings on top of the shared `LitLight` and the shared `GlowSetting`, the four-tier
// look table with its canonical encoding and digest, the glow graph and governor of a tier, the shading classes and
// the linear colour of each role.
//
// Validation order of a look: tier, the shared light (`LitLight`, only in the convenience initialiser that builds
// it), non-finite (declaration order), each range in declaration order, the rule waveAmplitude + rhythmAmplitude ≤ 0.8
// (field "waveAmplitude+rhythmAmplitude", the sum as value), then the glow's soft start above the part cap 0.25
// (field "glow.softStart"). The glow's own checks are the shared `GlowSetting`'s; its refusals are reported with the
// field prefixed "glow." (``PrismLook/glow(threshold:knee:intensity:radius:quality:)``). The first failure throws; a
// non-finite value is reported as `.range(field:value:)` with the value found. Nothing here reads time, randomness,
// GPU state or UIKit.
import Foundation
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a look setting or a voice colouring was refused. Every case carries the reason code "r3-g03.look".
///
/// Range: the four cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum PrismLookError: Error, Sendable, Equatable {
    /// The tier is outside 0 … 3: the value found.
    case tier(Int)
    /// A field is non-finite or outside its range: the field's name (for example "rimPower", "crossOver",
    /// "waveAmplitude+rhythmAmplitude" or "glow.threshold") and the value found.
    case range(field: String, value: Double)
    /// The shared light refused its inputs (`LitLight.init`): the shared error.
    case light(LitShadingError)
    /// The voice colouring could not be done: the reason (a snapshot of another level or setting, a snapshot without
    /// a voice part, or a voice mesh whose uv count differs from its vertex count).
    case coloring(String)

    /// The stable reason code of every case: "r3-g03.look". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g03.look"
    }
}

/// The look of one quality tier: the shared light, rim, emissive cores, glass, wave, rhythm, cross-over and glow.
///
/// Range: per data-model.md §PrismLook (tier 0 … 3; the light checked by `LitLight`; rimPower 0.5 … 16;
/// rimIntensity 0 … 4; voiceCore and ringCore 0 … 4; prismRim 0 … 1; filmThicknessNm 100 … 1,000; filmIndex
/// 1.2 … 2.0; waveLength 0.5 … 8; waveAmplitude 0 … 0.5; rhythmAmplitude 0 … 0.3 with waveAmplitude +
/// rhythmAmplitude ≤ 0.8; beatPeriod 60 … 600; crossOver 0.1 … 0.6; every Double finite; a glow whose soft start lies
/// above 0.25). Cost: O(1). Deterministic.
public struct PrismLook: Sendable, Equatable {
    /// The linear luminance cap of prisms (rim light included), links and unsounded rings (research D5): 0.25; a
    /// glow's soft start must lie above it.
    public static let partLuminanceCap: Double = 0.25
    /// The luminance cap of a selected prism or unsounded ring while the selection highlight is on: 0.40 (R03-G03-06
    /// clarification 3). Cost: O(1). Deterministic.
    public static let highlightLuminanceCap: Double = 0.40
    /// The linear colour of an unsounded chord ring: the neutral grey (0.18, 0.18, 0.20).
    public static let unsoundedGrey: SIMD3<Double> = SIMD3<Double>(0.18, 0.18, 0.20)
    /// The hue wheel every voice section and chord colour is taken from: the shared `HueWheel.z12` (steps 12,
    /// lightness 0.72, chroma 0.13, start 29°).
    public static let wheel: HueWheel = HueWheel.z12
    /// The largest sum of wave and rhythm amplitude: 0.8 of the core gain.
    public static let amplitudeSumCap: Double = 0.8

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The rim falloff exponent of the voice rim emission and the prism rim light, 0.5 … 16.
    public let rimPower: Double
    /// The rim-emission intensity of the voice tubes, 0 … 4.
    public let rimIntensity: Double
    /// The emissive core gain of the voice tubes before the wave and rhythm, 0 … 4.
    public let voiceCore: Double
    /// The emissive core gain of a sounded chord ring, 0 … 4.
    public let ringCore: Double
    /// The intensity of the glass prisms' white rim light, 0 … 1 (capped with the prism at 0.25).
    public let prismRim: Double
    /// True when prisms add thin-film iridescence.
    public let iridescence: Bool
    /// The prism film thickness in nanometres, 100 … 1,000.
    public let filmThicknessNm: Double
    /// The prism film refractive index, 1.2 … 2.0.
    public let filmIndex: Double
    /// The wavelength of the travelling wave along x, world units, 0.5 … 8.
    public let waveLength: Double
    /// The travelling wave's amplitude as a fraction of the core gain, 0 … 0.5 (0: no wave).
    public let waveAmplitude: Double
    /// The rhythmic glow's amplitude as a fraction of the core gain, 0 … 0.3.
    public let rhythmAmplitude: Double
    /// The beat period in frames, 60 … 600.
    public let beatPeriod: Int
    /// The widest hue cross-over inside a prism along x, world units, 0.1 … 0.6.
    public let crossOver: Double
    /// The glow of this tier, or nil for none (the caller bypasses effects).
    public let glow: GlowSetting?

    /// A checked look over an already checked shared light. Order: tier, non-finite (declaration order), ranges
    /// (declaration order), the amplitude sum, then the glow's soft start.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3; `.range(field:value:)` for the first non-finite or out-of-range
    ///   value, `.range(field: "waveAmplitude+rhythmAmplitude", value: sum)` for a sum above 0.8 and
    ///   `.range(field: "glow.softStart", value:)` for a glow whose soft start is not above 0.25.
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, light: LitLight, rimPower: Double, rimIntensity: Double, voiceCore: Double,
                ringCore: Double, prismRim: Double, iridescence: Bool, filmThicknessNm: Double, filmIndex: Double,
                waveLength: Double, waveAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
                crossOver: Double, glow: GlowSetting?) throws(PrismLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let ranges: [(String, Double, ClosedRange<Double>)] = [
            ("rimPower", rimPower, 0.5...16), ("rimIntensity", rimIntensity, 0...4), ("voiceCore", voiceCore, 0...4),
            ("ringCore", ringCore, 0...4), ("prismRim", prismRim, 0...1),
            ("filmThicknessNm", filmThicknessNm, 100...1_000), ("filmIndex", filmIndex, 1.2...2.0),
            ("waveLength", waveLength, 0.5...8), ("waveAmplitude", waveAmplitude, 0...0.5),
            ("rhythmAmplitude", rhythmAmplitude, 0...0.3), ("beatPeriod", Double(beatPeriod), 60...600),
            ("crossOver", crossOver, 0.1...0.6),
        ]
        for (name, value, _) in ranges where !value.isFinite {
            throw .range(field: name, value: value)
        }
        for (name, value, range) in ranges where !range.contains(value) {
            throw .range(field: name, value: value)
        }
        let sum: Double = waveAmplitude + rhythmAmplitude
        guard sum <= PrismLook.amplitudeSumCap else {
            throw .range(field: "waveAmplitude+rhythmAmplitude", value: sum)
        }
        if let glow, !(glow.softStart > PrismLook.partLuminanceCap) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.rimPower = rimPower
        self.rimIntensity = rimIntensity
        self.voiceCore = voiceCore
        self.ringCore = ringCore
        self.prismRim = prismRim
        self.iridescence = iridescence
        self.filmThicknessNm = filmThicknessNm
        self.filmIndex = filmIndex
        self.waveLength = waveLength
        self.waveAmplitude = waveAmplitude
        self.rhythmAmplitude = rhythmAmplitude
        self.beatPeriod = beatPeriod
        self.crossOver = crossOver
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
                rimIntensity: Double, voiceCore: Double, ringCore: Double, prismRim: Double, iridescence: Bool,
                filmThicknessNm: Double, filmIndex: Double, waveLength: Double, waveAmplitude: Double,
                rhythmAmplitude: Double, beatPeriod: Int, crossOver: Double,
                glow: GlowSetting?) throws(PrismLookError) {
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
                      voiceCore: voiceCore, ringCore: ringCore, prismRim: prismRim, iridescence: iridescence,
                      filmThicknessNm: filmThicknessNm, filmIndex: filmIndex, waveLength: waveLength,
                      waveAmplitude: waveAmplitude, rhythmAmplitude: rhythmAmplitude, beatPeriod: beatPeriod,
                      crossOver: crossOver, glow: glow)
    }

    /// A shared glow checked against this game's part cap: `GlowSetting(…, softStartAbove: 0.25)`, its refusals
    /// reported with the field prefixed "glow." (for example "glow.knee" or "glow.softStart").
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
                            quality: Int) throws(PrismLookError) -> GlowSetting {
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: partLuminanceCap)
        } catch {
            throw mapped(error)
        }
    }

    /// The look refusal of a shared glow refusal: the same field prefixed "glow." and the same value.
    ///
    /// Cost: O(1). Deterministic.
    static func mapped(_ error: GlowSettingError) -> PrismLookError {
        switch error {
        case let .range(field, value):
            return .range(field: "glow." + field, value: value)
        }
    }

    /// The shared effect graph of this look's glow (`GlowSetting.graph(reduceFlashing:)`), or nil without a glow.
    ///
    /// Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }
}

/// The four tiers of the Prism Symphony look and their canonical digest.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(size) to encode. Deterministic: the
/// digest is equal on every platform.
public struct PrismLookTable: Sendable, Equatable {
    /// The first line of the canonical encoding: "ps-look 1".
    static let encodingHeader: String = "ps-look 1\n"

    /// The look of every tier (data-model.md §PrismLook): the same light, rim, cores, glass rim, film, wave length,
    /// beat period and cross-over everywhere; iridescence on tiers 0 … 2; wave amplitude 0.35 / 0.35 / 0.30 / 0;
    /// rhythm amplitude 0.15 / 0.15 / 0.10 / 0.10; glow (0.55, 0.5, 1.0 / 0.9 / 0.8, radius 8 / 6 / 4, quality
    /// 0 / 0 / 1) on tiers 0 … 2 and none on tier 3.
    public static let standard: PrismLookTable = PrismLookTable(tiers: (0...3).map(PrismLookTable.standardLook))

    /// The looks, exactly four, tier i at index i.
    public let tiers: [PrismLook]

    /// A table; values are not checked (only `standard` is built). Cost: O(1).
    init(tiers: [PrismLook]) {
        self.tiers = tiers
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3 (or outside the table). Cost: O(1). Deterministic.
    public func tier(_ tier: Int) throws(PrismLookError) -> PrismLook {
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

    /// The shared frame-time governor that picks this table's tier (FR-R03G0305-009): a `FrameTimeGovernor` with one
    /// level per tier, so a governor level is a tier for ``tier(_:)``.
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

    /// The canonical encoding: "ps-look 1\n", the constants line, then one line per tier in order with the fields in
    /// declaration order separated by single spaces and ended by LF.
    ///
    /// The constants line is "constants", the part luminance cap, the unsounded grey r g b, then the wheel's steps,
    /// lightness, chroma and start degrees. A tier line holds tier, the light (keyLight x y z, keyIntensity,
    /// ambientSky r g b, ambientGround r g b, specularPower, specularIntensity), rimPower, rimIntensity, voiceCore,
    /// ringCore, prismRim, iridescence (1 or 0), filmThicknessNm, filmIndex, waveLength, waveAmplitude,
    /// rhythmAmplitude, beatPeriod, crossOver, then the glow (threshold, knee, intensity, radius, quality) or the word
    /// "none". Doubles are written with `%.17g` (round-trip exact), integers in decimal.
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

    /// The canonical line of the look constants shared by every tier, LF-terminated.
    private static func constantsLine() -> String {
        var fields: [String] = ["constants", number(PrismLook.partLuminanceCap)]
        let grey: SIMD3<Double> = PrismLook.unsoundedGrey
        fields += [grey.x, grey.y, grey.z].map(number)
        let wheel: HueWheel = PrismLook.wheel
        fields.append(String(wheel.steps))
        fields += [wheel.lightness, wheel.chroma, wheel.startDegrees].map(number)
        return fields.joined(separator: " ") + "\n"
    }

    /// The canonical line of one look, LF-terminated.
    private static func line(_ look: PrismLook) -> String {
        let light: LitLight = look.light
        var fields: [String] = [String(look.tier)]
        fields += [light.keyLight.x, light.keyLight.y, light.keyLight.z, light.keyIntensity].map(number)
        fields += [light.ambientSky.x, light.ambientSky.y, light.ambientSky.z].map(number)
        fields += [light.ambientGround.x, light.ambientGround.y, light.ambientGround.z].map(number)
        fields += [light.specularPower, light.specularIntensity, look.rimPower, look.rimIntensity].map(number)
        fields += [look.voiceCore, look.ringCore, look.prismRim].map(number)
        fields.append(look.iridescence ? "1" : "0")
        fields += [look.filmThicknessNm, look.filmIndex, look.waveLength].map(number)
        fields += [look.waveAmplitude, look.rhythmAmplitude].map(number)
        fields.append(String(look.beatPeriod))
        fields.append(number(look.crossOver))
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

    /// The standard key light direction before normalisation: (0.35, −0.45, 0.82).
    static let standardKey: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)
    /// The standard emissive core of the voice tubes: 0.9 (tier-0 encoded peak ≥ 0.92 on the 32 × 32 key-plane grid
    /// for every hue step at beat 0, research D5 asks ≥ 0.75).
    static let standardVoiceCore: Double = 0.9
    /// The standard emissive core of sounded rings: 0.7 (encoded peak ≥ 0.9 for every chord of three distinct hue
    /// steps, research D5 asks ≥ 0.6).
    static let standardRingCore: Double = 0.7

    /// The standard look of `tier` (0 … 3); the values are constant and always valid.
    private static func standardLook(_ tier: Int) -> PrismLook {
        let waves: [Double] = [0.35, 0.35, 0.30, 0]
        let rhythms: [Double] = [0.15, 0.15, 0.10, 0.10]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do {
            let glow: GlowSetting? = tier < 3
                ? try PrismLook.glow(threshold: 0.55, knee: 0.5, intensity: glows[tier].intensity,
                                     radius: glows[tier].radius, quality: glows[tier].quality)
                : nil
            return try PrismLook(tier: tier, keyLight: standardKey, keyIntensity: 0.9,
                                 ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                 ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                                 specularIntensity: 0.35, rimPower: 2.5, rimIntensity: 0.6,
                                 voiceCore: standardVoiceCore, ringCore: standardRingCore, prismRim: 0.25,
                                 iridescence: tier < 3, filmThicknessNm: 420, filmIndex: 1.45, waveLength: 2.4,
                                 waveAmplitude: waves[tier], rhythmAmplitude: rhythms[tier], beatPeriod: 120,
                                 crossOver: 0.3, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}

/// The shading class of a part (research D4): the `PS_CLASS` define of its fragment program.
///
/// Range: voice 0, prism 1, ring 2, link 3. Cost: O(1). Deterministic.
public enum PrismPartClass: Int, Sendable, CaseIterable {
    /// Voice tubes: lit hue-wheel colour from uv.x, rim emission and the waving, breathing core (they glow).
    case voice = 0
    /// Glass prisms: dim lit glass, optional thin film and a white rim light, capped at luminance 0.25.
    case prism = 1
    /// Chord rings: sounded, the chord colour with the ring core (it glows); unsounded, the grey capped at 0.25.
    case ring = 2
    /// The link part: lit matte role colour, capped at luminance 0.25.
    case link = 3

    /// The class of a scene part kind: voice → voice, prism → prism, ring → ring, links → link. Cost: O(1).
    /// Deterministic.
    public init(kind: PrismPartKind) {
        switch kind {
        case .voice: self = .voice
        case .prism: self = .prism
        case .ring: self = .ring
        case .links: self = .link
        }
    }
}

extension PrismColorRole {
    /// Linear RGB of the role (R03-G03-04 spec clarification 4); equal to the RGB of
    /// `PrismSymphonyGeometryDrawing.color(_:)`.
    ///
    /// Range: voiceA (1.00, 0.35, 0.35), voiceB (0.35, 1.00, 0.45), voiceC (0.40, 0.55, 1.00), prism (0.80, 0.90,
    /// 1.00), ring (1.00, 0.85, 0.30), link (0.55, 0.55, 0.65). Cost: O(1). Deterministic: exact constants.
    public var linear: SIMD3<Double> {
        switch self {
        case .voiceA: return SIMD3<Double>(1.00, 0.35, 0.35)
        case .voiceB: return SIMD3<Double>(0.35, 1.00, 0.45)
        case .voiceC: return SIMD3<Double>(0.40, 0.55, 1.00)
        case .prism: return SIMD3<Double>(0.80, 0.90, 1.00)
        case .ring: return SIMD3<Double>(1.00, 0.85, 0.30)
        case .link: return SIMD3<Double>(0.55, 0.55, 0.65)
        }
    }
}
