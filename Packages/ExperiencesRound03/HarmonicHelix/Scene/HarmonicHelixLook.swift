// HarmonicHelixLook — feature R03-G01-05 T-R03G0105-003 (agent A) (FR-R03G0105-004, 005, 006, 008, 011;
// data-model.md; research D1; contract specs/r03-g01-05-glsl-lighting-and-post-processing-v/contracts/look.md). The
// look of a Harmonic Helix frame: the refusals, the glow settings, the per-tier lighting settings, the four-tier look
// table with its canonical encoding and digest, the part classes of the shading and the linear colour of each role.
//
// Every value here is pure and checked. Validation order of a glow: non-finite, threshold, knee, intensity, radius,
// then the cap rule `threshold · (1 − knee) > 0.25`. Validation order of a look: tier, non-finite (in declaration
// order), key light, then each range in declaration order. The first failure throws. Nothing here reads time,
// randomness, GPU state or UIKit.
import Foundation
import VisualCoreEffectsGraph
import VisualCoreMath

/// Why a look setting was refused. Every case carries the reason code "r3-g01.look".
///
/// Range: the four cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum HarmonicHelixLookError: Error, Sendable, Equatable {
    /// A Double field is NaN or infinite: the field's name (for example "keyIntensity" or "glow.threshold").
    case nonFinite(String)
    /// A field is outside its range: the field's name and the value found. The key light reports its length; the
    /// cap rule reports field "softStart" with `threshold · (1 − knee)`; an ambient colour reports the bad channel.
    case range(field: String, value: Double)
    /// The glow intensity is above `HelixLook.glowCap` (1.5): the value found.
    case glowCap(Double)
    /// The tier is outside 0 … 3: the value found.
    case tier(Int)

    /// The stable reason code of every case: "r3-g01.look". Cost: O(1).
    public var reasonCode: String {
        "r3-g01.look"
    }
}

/// The glow of one tier: the settings of the shared `emissive` pass (exposure 0 and tone map 0 are fixed).
///
/// Range: threshold 0 … 16, knee 0 … 1, `threshold · (1 − knee)` > 0.25 (`HelixLook.partLuminanceCap`), intensity
/// 0 … 1.5 (`HelixLook.glowCap`), radius 1 … 16. Cost: O(1). Deterministic.
public struct HelixGlow: Sendable, Equatable, Codable {
    /// The luminance threshold of the prefilter, 0 … 16.
    public let threshold: Double
    /// The soft knee as a fraction of the threshold, 0 … 1; the soft start `threshold · (1 − knee)` is above 0.25.
    public let knee: Double
    /// The glow intensity, 0 … 1.5 (before Reduce Flashing halves it).
    public let intensity: Double
    /// The blur radius in blur-target pixels, 1 … 16.
    public let radius: Int
    /// True for quarter-size blur targets (`emissive` quality 1), false for half size (quality 0).
    public let quarter: Bool

    /// A checked glow. Order: non-finite, threshold, knee, intensity, radius, the cap rule; the first failure throws.
    ///
    /// - Throws: `.nonFinite("glow.<field>")`, `.range(field:value:)` for threshold, knee, a negative intensity or
    ///   radius, `.glowCap` for an intensity above 1.5, `.range(field: "softStart", value:)` for a soft start ≤ 0.25.
    /// - Complexity: O(1). Deterministic.
    public init(threshold: Double, knee: Double, intensity: Double, radius: Int,
                quarter: Bool) throws(HarmonicHelixLookError) {
        guard threshold.isFinite else { throw .nonFinite("glow.threshold") }
        guard knee.isFinite else { throw .nonFinite("glow.knee") }
        guard intensity.isFinite else { throw .nonFinite("glow.intensity") }
        guard threshold >= 0, threshold <= 16 else { throw .range(field: "glow.threshold", value: threshold) }
        guard knee >= 0, knee <= 1 else { throw .range(field: "glow.knee", value: knee) }
        guard intensity >= 0 else { throw .range(field: "glow.intensity", value: intensity) }
        guard intensity <= HelixLook.glowCap else { throw .glowCap(intensity) }
        guard radius >= 1, radius <= 16 else { throw .range(field: "glow.radius", value: Double(radius)) }
        let softStart: Double = threshold * (1 - knee)
        guard softStart > HelixLook.partLuminanceCap else { throw .range(field: "softStart", value: softStart) }
        self.threshold = threshold
        self.knee = knee
        self.intensity = intensity
        self.radius = radius
        self.quarter = quarter
    }

    /// The coding keys: the field names.
    private enum CodingKeys: String, CodingKey {
        case threshold, knee, intensity, radius, quarter
    }

    /// Decodes and re-checks a glow; a refused value throws its `HarmonicHelixLookError`. Cost: O(1).
    public init(from decoder: Decoder) throws {
        let c: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(threshold: try c.decode(Double.self, forKey: .threshold),
                      knee: try c.decode(Double.self, forKey: .knee),
                      intensity: try c.decode(Double.self, forKey: .intensity),
                      radius: try c.decode(Int.self, forKey: .radius),
                      quarter: try c.decode(Bool.self, forKey: .quarter))
    }

    /// Encodes the five fields. Cost: O(1).
    public func encode(to encoder: Encoder) throws {
        var c: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(threshold, forKey: .threshold)
        try c.encode(knee, forKey: .knee)
        try c.encode(intensity, forKey: .intensity)
        try c.encode(radius, forKey: .radius)
        try c.encode(quarter, forKey: .quarter)
    }
}

/// The look of one quality tier: key light, ambient, specular, rim, spiral core, iridescence and glow.
///
/// Range: per data-model.md (tier 0 … 3; unit key light; keyIntensity 0 … 4; ambient channels 0 … 1; specularPower
/// 1 … 128; specularIntensity 0 … 1; rimPower 0.5 … 16; rimIntensity 0 … 4; spiralCore 0 … 4; film 100 … 1,000 nm;
/// filmIndex 1.2 … 2.0). Cost: O(1). Deterministic.
public struct HelixLook: Sendable, Equatable, Codable {
    /// The highest glow intensity a look may use: 1.5.
    public static let glowCap: Double = 1.5
    /// The luminance cap of rings, volumes and markers (research D1): 0.25; a glow's soft start must lie above it.
    public static let partLuminanceCap: Double = 0.25
    /// The largest allowed difference of the key light's length from 1: 1e-9.
    public static let unitTolerance: Double = 1e-9

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The unit direction towards the key light, in world coordinates.
    public let keyLight: SIMD3<Double>
    /// The key light's diffuse intensity, 0 … 4.
    public let keyIntensity: Double
    /// The ambient colour for normals facing +z (linear RGB, each channel 0 … 1).
    public let ambientSky: SIMD3<Double>
    /// The ambient colour for normals facing −z (linear RGB, each channel 0 … 1).
    public let ambientGround: SIMD3<Double>
    /// The Blinn–Phong specular exponent, 1 … 128.
    public let specularPower: Double
    /// The specular intensity, 0 … 1.
    public let specularIntensity: Double
    /// The rim-emission falloff exponent of spirals, 0.5 … 16.
    public let rimPower: Double
    /// The rim-emission intensity of spirals, 0 … 4.
    public let rimIntensity: Double
    /// The emissive core gain of spirals (facing fragments), 0 … 4.
    public let spiralCore: Double
    /// True when rings add thin-film iridescence.
    public let iridescence: Bool
    /// The ring film thickness in nanometres, 100 … 1,000.
    public let filmThicknessNm: Double
    /// The ring film refractive index, 1.2 … 2.0.
    public let filmIndex: Double
    /// The glow of this tier, or nil for none (the caller bypasses effects).
    public let glow: HelixGlow?

    /// A checked look. Order: tier, non-finite (declaration order), key light, ranges (declaration order).
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3; `.nonFinite("<field>")`; `.range(field: "keyLight", value:)` with
    ///   the length when the key light is not unit within 1e-9; `.range(field:value:)` for any other range.
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                ambientGround: SIMD3<Double>, specularPower: Double, specularIntensity: Double, rimPower: Double,
                rimIntensity: Double, spiralCore: Double, iridescence: Bool, filmThicknessNm: Double,
                filmIndex: Double, glow: HelixGlow?) throws(HarmonicHelixLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let finite: [(String, Double)] = [
            ("keyLight", keyLight.x), ("keyLight", keyLight.y), ("keyLight", keyLight.z),
            ("keyIntensity", keyIntensity),
            ("ambientSky", ambientSky.x), ("ambientSky", ambientSky.y), ("ambientSky", ambientSky.z),
            ("ambientGround", ambientGround.x), ("ambientGround", ambientGround.y), ("ambientGround", ambientGround.z),
            ("specularPower", specularPower), ("specularIntensity", specularIntensity), ("rimPower", rimPower),
            ("rimIntensity", rimIntensity), ("spiralCore", spiralCore), ("filmThicknessNm", filmThicknessNm),
            ("filmIndex", filmIndex),
        ]
        if let refusal = FieldRangeCheck.firstNonFinite(finite) {
            throw .nonFinite(refusal.field)
        }
        let length: Double = (keyLight * keyLight).sum().squareRoot()
        guard abs(length - 1) <= Self.unitTolerance else { throw .range(field: "keyLight", value: length) }
        let ranges: [(String, Double, ClosedRange<Double>)] = [
            ("keyIntensity", keyIntensity, 0...4),
            ("ambientSky", ambientSky.x, 0...1), ("ambientSky", ambientSky.y, 0...1),
            ("ambientSky", ambientSky.z, 0...1),
            ("ambientGround", ambientGround.x, 0...1), ("ambientGround", ambientGround.y, 0...1),
            ("ambientGround", ambientGround.z, 0...1),
            ("specularPower", specularPower, 1...128), ("specularIntensity", specularIntensity, 0...1),
            ("rimPower", rimPower, 0.5...16), ("rimIntensity", rimIntensity, 0...4), ("spiralCore", spiralCore, 0...4),
            ("filmThicknessNm", filmThicknessNm, 100...1_000), ("filmIndex", filmIndex, 1.2...2.0),
        ]
        if let refusal = FieldRangeCheck.firstOutOfRange(ranges) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.tier = tier
        self.keyLight = keyLight
        self.keyIntensity = keyIntensity
        self.ambientSky = ambientSky
        self.ambientGround = ambientGround
        self.specularPower = specularPower
        self.specularIntensity = specularIntensity
        self.rimPower = rimPower
        self.rimIntensity = rimIntensity
        self.spiralCore = spiralCore
        self.iridescence = iridescence
        self.filmThicknessNm = filmThicknessNm
        self.filmIndex = filmIndex
        self.glow = glow
    }

    /// The coding keys: the field names.
    private enum CodingKeys: String, CodingKey {
        case tier, keyLight, keyIntensity, ambientSky, ambientGround, specularPower, specularIntensity, rimPower
        case rimIntensity, spiralCore, iridescence, filmThicknessNm, filmIndex, glow
    }

    /// Decodes and re-checks a look; a refused value throws its `HarmonicHelixLookError`. Cost: O(1).
    public init(from decoder: Decoder) throws {
        let c: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(tier: try c.decode(Int.self, forKey: .tier),
                      keyLight: try c.decode(SIMD3<Double>.self, forKey: .keyLight),
                      keyIntensity: try c.decode(Double.self, forKey: .keyIntensity),
                      ambientSky: try c.decode(SIMD3<Double>.self, forKey: .ambientSky),
                      ambientGround: try c.decode(SIMD3<Double>.self, forKey: .ambientGround),
                      specularPower: try c.decode(Double.self, forKey: .specularPower),
                      specularIntensity: try c.decode(Double.self, forKey: .specularIntensity),
                      rimPower: try c.decode(Double.self, forKey: .rimPower),
                      rimIntensity: try c.decode(Double.self, forKey: .rimIntensity),
                      spiralCore: try c.decode(Double.self, forKey: .spiralCore),
                      iridescence: try c.decode(Bool.self, forKey: .iridescence),
                      filmThicknessNm: try c.decode(Double.self, forKey: .filmThicknessNm),
                      filmIndex: try c.decode(Double.self, forKey: .filmIndex),
                      glow: try c.decodeIfPresent(HelixGlow.self, forKey: .glow))
    }

    /// Encodes every field; a nil glow is omitted. Cost: O(1).
    public func encode(to encoder: Encoder) throws {
        var c: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(tier, forKey: .tier)
        try c.encode(keyLight, forKey: .keyLight)
        try c.encode(keyIntensity, forKey: .keyIntensity)
        try c.encode(ambientSky, forKey: .ambientSky)
        try c.encode(ambientGround, forKey: .ambientGround)
        try c.encode(specularPower, forKey: .specularPower)
        try c.encode(specularIntensity, forKey: .specularIntensity)
        try c.encode(rimPower, forKey: .rimPower)
        try c.encode(rimIntensity, forKey: .rimIntensity)
        try c.encode(spiralCore, forKey: .spiralCore)
        try c.encode(iridescence, forKey: .iridescence)
        try c.encode(filmThicknessNm, forKey: .filmThicknessNm)
        try c.encode(filmIndex, forKey: .filmIndex)
        try c.encodeIfPresent(glow, forKey: .glow)
    }

    /// The shared effect graph of this tier's glow: one `emissive` pass ("glow") from "scene"; with
    /// `reduceFlashing` the intensity is halved. Nil when `glow` is nil (the caller bypasses effects).
    ///
    /// The pass reads input "input" ← "scene" and writes "out" at scale 1; params threshold, knee, intensity,
    /// radius, quality (1 for quarter, else 0), exposure 0 and tonemap 0; the graph output is "out".
    /// Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        guard let glow else { return nil }
        let intensity: Double = reduceFlashing ? glow.intensity * 0.5 : glow.intensity
        let pass: EffectPassDescription = EffectPassDescription(
            id: "glow", type: "emissive", inputs: ["input": effectSceneSource], output: "out", scale: 1,
            params: [
                "threshold": [glow.threshold], "knee": [glow.knee], "intensity": [intensity],
                "radius": [Double(glow.radius)], "quality": [glow.quarter ? 1 : 0], "exposure": [0], "tonemap": [0],
            ])
        return EffectGraphDescription(passes: [pass], output: "out")
    }
}

/// The four tiers of the Harmonic Helix look and their canonical digest.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(size) to encode. Deterministic: the
/// digest is equal on every platform.
public struct HelixLookTable: Sendable, Equatable {
    /// The look of every tier (data-model.md): the same lighting everywhere, iridescence on tiers 0 … 2, glow
    /// (0.55, 0.5, 1.0 / 0.9 / 0.8, radius 8 / 6 / 4, quarter on tier 2) on tiers 0 … 2 and none on tier 3.
    public static let standard: HelixLookTable = HelixLookTable(tiers: (0...3).map(HelixLookTable.standardLook))

    /// The looks, exactly four, tier i at index i.
    public let tiers: [HelixLook]

    /// A table; values are not checked (only `standard` is built). Cost: O(1).
    init(tiers: [HelixLook]) {
        self.tiers = tiers
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3 (or outside the table). Cost: O(1). Deterministic.
    public func look(tier: Int) throws(HarmonicHelixLookError) -> HelixLook {
        guard tier >= 0, tier <= 3, tier < tiers.count else { throw .tier(tier) }
        return tiers[tier]
    }

    /// The canonical form: JSON object {"tiers": [...]} with sorted keys and no whitespace, followed by one LF.
    ///
    /// Numbers are written by Swift's own shortest round-trip `description` (Int and Double), identical on every
    /// platform; a nil glow is omitted; vectors are arrays [x, y, z]. Cost: O(size). Deterministic.
    public func encoded() -> Data {
        var text: String = "{\"tiers\":["
        text += tiers.map(Self.json).joined(separator: ",")
        text += "]}\n"
        return Data(text.utf8)
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``encoded()``: 64 characters. Cost: O(size).
    public var digest: String {
        StableHash.sha256Hex(Array(encoded()))
    }

    // MARK: Canonical JSON

    /// The canonical JSON of one look, keys sorted.
    private static func json(_ look: HelixLook) -> String {
        var fields: [(String, String)] = [
            ("tier", String(look.tier)), ("keyLight", json(look.keyLight)), ("keyIntensity", json(look.keyIntensity)),
            ("ambientSky", json(look.ambientSky)), ("ambientGround", json(look.ambientGround)),
            ("specularPower", json(look.specularPower)), ("specularIntensity", json(look.specularIntensity)),
            ("rimPower", json(look.rimPower)), ("rimIntensity", json(look.rimIntensity)),
            ("spiralCore", json(look.spiralCore)), ("iridescence", look.iridescence ? "true" : "false"),
            ("filmThicknessNm", json(look.filmThicknessNm)), ("filmIndex", json(look.filmIndex)),
        ]
        if let glow = look.glow {
            fields.append(("glow", json(glow)))
        }
        return object(fields)
    }

    /// The canonical JSON of a glow, keys sorted.
    private static func json(_ glow: HelixGlow) -> String {
        object([
            ("threshold", json(glow.threshold)), ("knee", json(glow.knee)), ("intensity", json(glow.intensity)),
            ("radius", String(glow.radius)), ("quarter", glow.quarter ? "true" : "false"),
        ])
    }

    /// A JSON object of already-encoded values, keys sorted by their UTF-8 bytes.
    private static func object(_ fields: [(String, String)]) -> String {
        let sorted: [(String, String)] = fields.sorted { Array($0.0.utf8).lexicographicallyPrecedes(Array($1.0.utf8)) }
        return "{" + sorted.map { "\"\($0.0)\":\($0.1)" }.joined(separator: ",") + "}"
    }

    /// A finite Double in Swift's shortest round-trip form (valid JSON for every finite value).
    private static func json(_ value: Double) -> String {
        value.description
    }

    /// A vector as the JSON array [x, y, z].
    private static func json(_ vector: SIMD3<Double>) -> String {
        "[" + json(vector.x) + "," + json(vector.y) + "," + json(vector.z) + "]"
    }

    // MARK: Standard tiers

    /// The standard look of `tier` (0 … 3); the values are constant and always valid.
    private static func standardLook(_ tier: Int) -> HelixLook {
        let key: SIMD3<Double> = SIMD3<Double>(0.4, -0.5, 0.77)
        let glows: [(intensity: Double, radius: Int, quarter: Bool)] = [(1.0, 8, false), (0.9, 6, false),
                                                                       (0.8, 4, true)]
        do {
            let glow: HelixGlow? = tier < 3
                ? try HelixGlow(threshold: 0.55, knee: 0.5, intensity: glows[tier].intensity,
                                radius: glows[tier].radius, quarter: glows[tier].quarter)
                : nil
            return try HelixLook(tier: tier, keyLight: key / (key * key).sum().squareRoot(), keyIntensity: 0.8,
                                 ambientSky: SIMD3<Double>(0.20, 0.22, 0.30),
                                 ambientGround: SIMD3<Double>(0.06, 0.05, 0.08), specularPower: 48,
                                 specularIntensity: 0.35, rimPower: 2.5, rimIntensity: 1.2, spiralCore: 0.6,
                                 iridescence: tier < 3, filmThicknessNm: 420, filmIndex: 1.33, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}

/// The shading class of a part (research D2): the `HH_CLASS` define of its fragment program.
///
/// Range: spiral 0, ring 1, matte 2 (volumes and markers). Cost: O(1). Deterministic.
public enum HelixPartClass: Int, Sendable {
    /// Spirals: lit, with rim emission and an emissive core (they glow).
    case spiral = 0
    /// Rings: lit, with optional thin-film iridescence, capped at luminance 0.25.
    case ring = 1
    /// Volumes and markers: lit, no emission, capped at luminance 0.25.
    case matte = 2

    /// The class of a part kind: spiral → spiral, ring → ring, volume and marker → matte. Cost: O(1).
    public init(kind: HelixPartKind) {
        switch kind {
        case .spiral: self = .spiral
        case .ring: self = .ring
        case .volume, .marker: self = .matte
        }
    }
}

extension HelixColorRole {
    /// Linear RGB of the role (R03-G01-04 clarification 3); equal to `HarmonicHelixGeometryDrawing.color(_:)`.
    ///
    /// Range: spiral 0 (0.20, 0.85, 1.00), spiral 1 (1.00, 0.30, 0.85), spiral 2 (1.00, 0.80, 0.25) (an index
    /// outside 0 … 2 is clamped into it), ring and marker (0.95, 0.95, 0.95), volume (0.60, 0.12, 0.12).
    /// Cost: O(1). Deterministic: exact constants.
    public var linear: SIMD3<Double> {
        switch self {
        case .spiral(let index):
            switch min(max(index, 0), 2) {
            case 0: return SIMD3<Double>(0.20, 0.85, 1.00)
            case 1: return SIMD3<Double>(1.00, 0.30, 0.85)
            default: return SIMD3<Double>(1.00, 0.80, 0.25)
            }
        case .ring, .marker:
            return SIMD3<Double>(0.95, 0.95, 0.95)
        case .volume:
            return SIMD3<Double>(0.60, 0.12, 0.12)
        }
    }
}
