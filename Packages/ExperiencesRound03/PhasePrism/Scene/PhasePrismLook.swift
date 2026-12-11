// PhasePrismLook — feature R03-G08-05 T-R03G0805-003 (agent A) (FR-R03G0805-001, 002, 009, 010, 012; data-model.md
// §PrismLook, §PrismLookTable; research D0, D3, D6, D9; plan §Implementation decisions; contract
// specs/r03-g08-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a Phase Prism frame: the
// refusals, the palettes, the shading classes of the CPU twin, the per-tier look settings on top of the shared
// `LitLight`, `RadialGradient` and `GlowSetting`, the four-tier look table with its canonical encoding (the shared
// `LookEncoding`) and digest, and the glow graph and governor of a tier.
//
// Validation order of a look (research D9; first failure wins, reason code "r3-g08.look"): the tier (0 … 3, `.tier`);
// the shared light (checked when it is built, its refusal prefixed "light." by
// ``PrismLook/light(keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:)``); the counts of
// the arrays (three packet colours, four film thicknesses, five backdrops; the count found as the value); then the
// fields in schema order — packet colours (every channel 0 … 1, field "packetColours"), beadBase 0 … 1, beadSpan
// 0 … 2, solvedGain 1 … 4, ringCore 0 … 4, cageTint 0 … 1, filmThickness 100 … 800 nm each (field "filmThickness"),
// filmIndex 1.0 … 2.5, filmShare 0 … 1, sourceCore 0 … 1, pointerCore 0 … 1, shimmerLength 0.05 … 1,
// shimmerAmplitude 0 … 0.5, rhythmAmplitude 0 … 0.3 — first every non-finite value of the list, then each range (the
// shared `FieldRangeCheck.firstRefusal`); the rule shimmerAmplitude + rhythmAmplitude ≤ 0.8 (field "amplitudeSum");
// the beat period 60 … 720 (field "beatPeriod"); per palette in order every backdrop channel ≤ 0.05 (the shared
// `RadialGradient.firstChannel(above:prefix:)`, fields "backdrop.<palette>.inner.r" … ".outer.b") and the palette's
// outer colour, radius and falloff equal to the first palette's ("backdrop.<palette>.outer.r" … ".falloff"); then
// the glow's soft start above 0.25 (field "glow.softStart"). Shared refusals of a glow or a backdrop are prefixed
// "glow." and "backdrop.<palette>." by their builders. Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// Why a look setting or a part coding was refused. Every case carries the reason code "r3-g08.look".
///
/// Range: the three cases below; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal
/// errors.
public enum PrismLookError: Error, Sendable, Equatable {
    /// The tier is outside 0 … 3: the value found.
    case tier(Int)
    /// A field is non-finite or outside its range: the field's name (for example "beadSpan", "packetColours",
    /// "amplitudeSum", "beatPeriod", "backdrop.quartz.inner.r", "light.keyIntensity" or "glow.intensity") and the
    /// value found.
    case range(field: String, value: Double)
    /// A part's vertices could not be coded (run totals that differ from the mesh's vertex count, an index outside the
    /// level or the snapshot's records, a refused mesh builder or a refused shared `VertexCode` call): the part,
    /// "<kind> <index>".
    case codes(part: String)

    /// The stable reason code of every case: "r3-g08.look". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g08.look"
    }
}

/// The five palettes of the curriculum (research D6), in the look's backdrop order.
///
/// Range: quartz 0, citrine 1, amethyst 2, sapphire 3, opal 4. Cost: O(1). Deterministic.
public enum PrismPalette: Int, Sendable, CaseIterable {
    /// The default palette: violet-grey night.
    case quartz = 0
    /// Warm golden night.
    case citrine = 1
    /// Purple night.
    case amethyst = 2
    /// Deep blue night.
    case sapphire = 3
    /// Grey-green night.
    case opal = 4

    /// The palette of a curriculum entry's palette id ("quartz", "citrine", "amethyst", "sapphire", "opal"); any other
    /// text gives quartz (research D2, analysis A2).
    ///
    /// Range: any string. Cost: O(1). Deterministic.
    public init(name: String) {
        self = PrismPalette.allCases.first { $0.name == name } ?? .quartz
    }

    /// The palette id: "quartz", "citrine", "amethyst", "sapphire" or "opal". Cost: O(1). Deterministic.
    public var name: String {
        switch self {
        case .quartz: return "quartz"
        case .citrine: return "citrine"
        case .amethyst: return "amethyst"
        case .sapphire: return "sapphire"
        case .opal: return "opal"
        }
    }
}

/// The shading class of a fragment or part in the CPU twin (research D3); the backdrop is shaded apart
/// (`PrismShading.backdrop(q:look:palette:)`).
///
/// Range: metal 0 … backdrop 8. Cost: O(1). Deterministic.
public enum PrismPartClass: Int, Sendable, CaseIterable {
    /// Lit steel: the frame, the chamber arm marks, hub and lock, the source's harmonic marks and collar, dark cages;
    /// capped at `PrismShading.metalCap`.
    case metal = 0
    /// A chamber body: frosted glass with the dial's thin film, capped at `PrismShading.glassCap`.
    case chamber = 1
    /// A dial pointer: frosted white with the soft pointer core, capped at `PrismShading.cap`.
    case pointer = 2
    /// A source emitter: the packet colour with the soft source core and the shimmer at position 0, capped at
    /// `PrismShading.cap`.
    case source = 3
    /// A light bead: the packet colour with the facet glow times the shimmer; emissive, no cap.
    case bead = 4
    /// A full target ring: gold with the emissive ring core; no cap.
    case ringFull = 5
    /// A target ring that is not full: dim gold with a flat level, capped at `PrismShading.cap`.
    case ringDim = 6
    /// A lit trap's cage: steel tinted towards warning red, capped at `PrismShading.cap`.
    case cageLit = 7
    /// The radial backdrop quad (shaded by `PrismShading.backdrop`, never by `PrismShading.linear`).
    case backdrop = 8
}

/// The look of one quality tier: the shared light, the packet colours, the facet glow and its solved gain, the ring
/// core, the cage tint, the dial films, the source and pointer cores, the shimmer, the beat period, the five palette
/// backdrops and the glow.
///
/// Range: per the spec's input schema (see the file header for the ranges and the check order). Cost: O(1).
/// Deterministic.
public struct PrismLook: Sendable, Equatable {
    /// The value a glow's soft start must lie above: 0.25, the highest luminance cap of a non-emissive class
    /// (`PrismShading` metal, glass and shared caps).
    public static let softStartAbove: Double = max(PrismShading.metalCap, PrismShading.glassCap, PrismShading.cap)
    /// The largest sum of shimmer and rhythm amplitude: 0.8 of the shimmer's core gain.
    public static let amplitudeSumCap: Double = 0.8
    /// The allowed beat periods in frames, 60 … 720.
    public static let beatPeriodRange: ClosedRange<Int> = 60...720
    /// The largest backdrop channel, inner and outer: 0.05 (a deep night behind the crystal).
    public static let backdropChannelCap: Double = 0.05
    /// The number of packet colours: 3, one per packet index.
    public static let packetCount: Int = 3
    /// The number of dial films: 4, one per dial 0 … 3.
    public static let dialCount: Int = 4

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular settings.
    public let light: LitLight
    /// The linear colour of packets 0, 1 and 2 (cyan, magenta, amber in the standard table), each channel 0 … 1.
    public let packetColours: [SIMD3<Double>]
    /// The facet glow's gain at intensity 0, 0 … 1.
    public let beadBase: Double
    /// The facet glow's extra gain from intensity 0 to 1 (times √t), 0 … 2.
    public let beadSpan: Double
    /// The factor on the facet glow when the level is solved, 1 … 4.
    public let solvedGain: Double
    /// The emissive core gain of a full ring, 0 … 4.
    public let ringCore: Double
    /// How far a lit cage's tint moves from steel towards warning red, 0 … 1.
    public let cageTint: Double
    /// The thin-film thickness of the chamber glass per dial 0 … 3 in nanometres, each 100 … 800.
    public let filmThickness: [Double]
    /// The thin-film refractive index of the chamber glass, 1.0 … 2.5.
    public let filmIndex: Double
    /// The strength of the chamber glass's film, 0 … 1 (0: no film).
    public let filmShare: Double
    /// The soft core gain of a source emitter, 0 … 1 (kept below the glow's soft start by the cap).
    public let sourceCore: Double
    /// The soft core gain of a dial pointer, 0 … 1 (kept below the glow's soft start by the cap).
    public let pointerCore: Double
    /// The shimmer's wavelength as a fraction of the path (layers), 0.05 … 1.
    public let shimmerLength: Double
    /// The travelling shimmer's amplitude as a fraction of the glow gain, 0 … 0.5 (0: no shimmer).
    public let shimmerAmplitude: Double
    /// The rhythmic breathing's amplitude as a fraction of the glow gain, 0 … 0.3.
    public let rhythmAmplitude: Double
    /// The beat period in frames, 60 … 720.
    public let beatPeriod: Int
    /// The backdrop of every palette in `PrismPalette` order (five shared radial gradients with the same outer colour,
    /// radius and falloff), every channel ≤ 0.05.
    public let backdrops: [RadialGradient]
    /// The glow of this tier, or nil for none (the caller bypasses effects).
    public let glow: GlowSetting?

    /// A checked look over an already checked shared light, backdrops and glow (see the file header for the order).
    ///
    /// - Parameters: as the stored fields of the same names.
    /// - Throws: `.tier` for a tier outside 0 … 3; `.range(field:value:)` for a wrong array count ("packetColours",
    ///   "filmThickness" or "backdrops", the count found), the first non-finite or out-of-range value, an amplitude
    ///   sum above 0.8 ("amplitudeSum"), a period outside 60 … 720 ("beatPeriod"), a backdrop channel above 0.05 or a
    ///   backdrop shape unlike the first palette's ("backdrop.<palette>.…"), or a glow whose soft start is not above
    ///   0.25 ("glow.softStart").
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, light: LitLight, packetColours: [SIMD3<Double>], beadBase: Double, beadSpan: Double,
                solvedGain: Double, ringCore: Double, cageTint: Double, filmThickness: [Double], filmIndex: Double,
                filmShare: Double, sourceCore: Double, pointerCore: Double, shimmerLength: Double,
                shimmerAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int, backdrops: [RadialGradient],
                glow: GlowSetting?) throws(PrismLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        guard packetColours.count == PrismLook.packetCount else {
            throw .range(field: "packetColours", value: Double(packetColours.count))
        }
        guard filmThickness.count == PrismLook.dialCount else {
            throw .range(field: "filmThickness", value: Double(filmThickness.count))
        }
        guard backdrops.count == PrismPalette.allCases.count else {
            throw .range(field: "backdrops", value: Double(backdrops.count))
        }
        let unit: ClosedRange<Double> = 0...1
        var ranges: [(String, Double, ClosedRange<Double>)] = []
        ranges.reserveCapacity(26)
        for colour in packetColours {
            for channel in [colour.x, colour.y, colour.z] {
                ranges.append(("packetColours", channel, unit))
            }
        }
        let gains: [(String, Double, ClosedRange<Double>)] = [
            ("beadBase", beadBase, unit), ("beadSpan", beadSpan, 0...2), ("solvedGain", solvedGain, 1...4),
            ("ringCore", ringCore, 0...4), ("cageTint", cageTint, unit),
        ]
        ranges.append(contentsOf: gains)
        for thickness in filmThickness {
            ranges.append(("filmThickness", thickness, 100...800))
        }
        let rest: [(String, Double, ClosedRange<Double>)] = [
            ("filmIndex", filmIndex, 1.0...2.5), ("filmShare", filmShare, unit), ("sourceCore", sourceCore, unit),
            ("pointerCore", pointerCore, unit), ("shimmerLength", shimmerLength, 0.05...1),
            ("shimmerAmplitude", shimmerAmplitude, 0...0.5), ("rhythmAmplitude", rhythmAmplitude, 0...0.3),
        ]
        ranges.append(contentsOf: rest)
        if let refusal = FieldRangeCheck.firstRefusal(ranges) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        let sum: Double = shimmerAmplitude + rhythmAmplitude
        guard sum <= PrismLook.amplitudeSumCap else { throw .range(field: "amplitudeSum", value: sum) }
        guard PrismLook.beatPeriodRange.contains(beatPeriod) else {
            throw .range(field: "beatPeriod", value: Double(beatPeriod))
        }
        if let refusal = PrismLook.backdropRefusal(backdrops) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        if let glow, !(glow.softStart > PrismLook.softStartAbove) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.packetColours = packetColours
        self.beadBase = beadBase
        self.beadSpan = beadSpan
        self.solvedGain = solvedGain
        self.ringCore = ringCore
        self.cageTint = cageTint
        self.filmThickness = filmThickness
        self.filmIndex = filmIndex
        self.filmShare = filmShare
        self.sourceCore = sourceCore
        self.pointerCore = pointerCore
        self.shimmerLength = shimmerLength
        self.shimmerAmplitude = shimmerAmplitude
        self.rhythmAmplitude = rhythmAmplitude
        self.beatPeriod = beatPeriod
        self.backdrops = backdrops
        self.glow = glow
    }

    /// The facet glow of a bead at exact intensity `t` (n ÷ 4^k): (beadBase + beadSpan · √clamp(t, 0, 1)) times
    /// solvedGain when `solved`.
    ///
    /// Range: any t (non-finite counts as 0); the result lies in beadBase … (beadBase + beadSpan) · solvedGain and is
    /// non-decreasing in t. Cost: O(1): one square root. Deterministic.
    public func beadGain(intensity t: Double, solved: Bool) -> Double {
        let clamped: Double = t.isFinite ? min(max(t, 0), 1) : 0
        let gain: Double = beadBase + beadSpan * clamped.squareRoot()
        return solved ? gain * solvedGain : gain
    }

    /// The backdrop gradient of `palette`: `backdrops[palette.rawValue]`.
    ///
    /// Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: PrismPalette) -> RadialGradient {
        backdrops[palette.rawValue]
    }

    /// The shared effect graph of this look's glow (`GlowSetting.graph(reduceFlashing:)`), or nil without a glow.
    ///
    /// Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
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
                             specularIntensity: Double) throws(PrismLookError) -> LitLight {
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
                            quality: Int) throws(PrismLookError) -> GlowSetting {
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: softStartAbove)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed()
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// A shared radial gradient for `palette`'s backdrop, its refusals reported with the field prefixed
    /// "backdrop.<palette>." (for example "backdrop.opal.inner.r" or "backdrop.quartz.falloff"). The 0.05 channel cap
    /// is checked by the look's initialiser.
    ///
    /// - Parameters:
    ///   - palette: The palette the gradient belongs to (names the refusal).
    ///   - inner: The linear colour at the crystal's projected centre, each channel finite and 0 … 1.
    ///   - outer: The linear colour at and beyond `radius`, each channel finite and 0 … 1.
    ///   - radius: The normalised distance where the outer colour is reached, finite and > 0.
    ///   - falloff: The exponent of the blend, finite and > 0.
    /// - Throws: `.range(field: "backdrop.<palette>.<field>", value:)` for the shared gradient's first refusal.
    /// - Complexity: O(1). Deterministic.
    public static func backdrop(palette: PrismPalette, inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                                falloff: Double) throws(PrismLookError) -> RadialGradient {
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
            let name: String = PrismPalette(rawValue: index)?.name ?? "palette\(index)"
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

/// The four tiers of the Phase Prism look and their canonical digest.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier; O(size) to encode. Deterministic: the
/// digest is equal on every platform.
public struct PrismLookTable: Sendable, Equatable {
    /// The first line of the canonical encoding: "pp-look 1".
    static let encodingHeader: String = LookEncoding.line(["pp-look", "1"])

    /// The look of every tier (the spec's input schema, research D3, D6, plan §Implementation decisions): the same
    /// light (key (0.35, −0.45, 0.82) normalised, intensity 0.9, sky (0.10, 0.11, 0.14), ground (0.03, 0.03, 0.04),
    /// specular 48 / 0.35), packet colours cyan (0.25, 0.85, 1.0), magenta (1.0, 0.35, 0.85) and amber
    /// (1.0, 0.70, 0.25), bead base 0.15 and span 0.28, solved gain 2.5, ring core 1.05, cage tint 0.8, films 250, 330,
    /// 410, 490 nm at index 1.45, source core 0.15, pointer core 0.20, shimmer length 0.35, beat period 480 and the
    /// palette backdrops (inners of research D6, outer (0.002, 0.002, 0.006), radius 1, falloff 1.5) everywhere;
    /// film share 0.60 / 0.60 / 0.40 / 0; shimmer amplitude 0.25 / 0.25 / 0.15 / 0; rhythm amplitude
    /// 0.10 / 0.10 / 0.08 / 0.08; glow (threshold 0.55, knee 0.5, intensity 1.0 / 0.9 / 0.8, radius 8 / 6 / 4,
    /// quality 0 / 0 / 1, half / half / quarter size) on tiers 0 … 2 and none on tier 3.
    public static let standard: PrismLookTable = PrismLookTable(looks: (0...3).map(PrismLookTable.standardLook))

    /// The looks, exactly four, tier i at index i.
    public let looks: [PrismLook]

    /// A table; values are not checked (only `standard` is built). Cost: O(1).
    init(looks: [PrismLook]) {
        self.looks = looks
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier` for a tier outside 0 … 3 (or outside the table). Cost: O(1). Deterministic.
    public func look(tier: Int) throws(PrismLookError) -> PrismLook {
        guard tier >= 0, tier <= 3, tier < looks.count else { throw .tier(tier) }
        return looks[tier]
    }

    /// The shared effect graph of `tier`'s glow, or nil when the tier has no glow (tier 3) or is outside the table.
    ///
    /// The graph is the shared `GlowSetting.graph(reduceFlashing:)`: one `emissive` pass "glow" from the scene to
    /// "out"; with `reduceFlashing` the intensity halved and the shared `flashLimit` pass writing "limited". A caller
    /// using this graph leaves `EffectScene.reduceFlashing` off, so the limiter runs once.
    ///
    /// Cost: O(1). Deterministic.
    public func glowGraph(tier: Int, reduceFlashing: Bool) -> EffectGraphDescription? {
        guard tier >= 0, tier < looks.count else { return nil }
        return looks[tier].glowGraph(reduceFlashing: reduceFlashing)
    }

    /// The shared frame-time governor that picks this table's tier (FR-R03G0805-010): a `FrameTimeGovernor` with one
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

    /// The canonical lines, each through `LookEncoding.line`: "pp-look 1", the constants line, then one line per
    /// tier in order (research D9).
    ///
    /// The constants line is `LookEncoding.constantsLine(PrismShading.canonicalConstants)` (see there for the
    /// order). A tier line holds tier, the light (`LitLight.encodingFields`), the three packet colours (r g b each),
    /// beadBase, beadSpan, solvedGain, ringCore, cageTint, the four film thicknesses, filmIndex, filmShare,
    /// sourceCore, pointerCore, shimmerLength, shimmerAmplitude, rhythmAmplitude, beatPeriod, the five backdrops in
    /// palette order (`RadialGradient.encodingFields` each), then the glow (`GlowSetting.encodingFields`: threshold,
    /// knee, intensity, radius, quality, or the word "none"). Doubles through `LookEncoding.number` (`%.17g`,
    /// round-trip exact), integers in decimal. Cost: O(size). Deterministic: identical text on every platform.
    public func lines() -> [String] {
        var result: [String] = [Self.encodingHeader, LookEncoding.constantsLine(PrismShading.canonicalConstants)]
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
    private static func line(_ look: PrismLook) -> String {
        var fields: [String] = [String(look.tier)] + look.light.encodingFields
        fields += look.packetColours.map(LookEncoding.vector)
        fields += [look.beadBase, look.beadSpan, look.solvedGain, look.ringCore, look.cageTint]
            .map(LookEncoding.number)
        fields += look.filmThickness.map(LookEncoding.number)
        fields += [look.filmIndex, look.filmShare, look.sourceCore, look.pointerCore].map(LookEncoding.number)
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

    /// The standard palette inner colours in `PrismPalette` order (research D6): quartz (0.020, 0.018, 0.030),
    /// citrine (0.030, 0.022, 0.008), amethyst (0.022, 0.010, 0.035), sapphire (0.008, 0.016, 0.040), opal
    /// (0.018, 0.026, 0.030).
    static let standardInners: [SIMD3<Double>] = [
        SIMD3<Double>(0.020, 0.018, 0.030), SIMD3<Double>(0.030, 0.022, 0.008), SIMD3<Double>(0.022, 0.010, 0.035),
        SIMD3<Double>(0.008, 0.016, 0.040), SIMD3<Double>(0.018, 0.026, 0.030),
    ]

    /// The standard backdrop outer colour of every palette: (0.002, 0.002, 0.006).
    static let standardOuter: SIMD3<Double> = SIMD3<Double>(0.002, 0.002, 0.006)

    /// The standard look of `tier` (0 … 3); the values are constant and always valid.
    private static func standardLook(_ tier: Int) -> PrismLook {
        let films: [Double] = [0.60, 0.60, 0.40, 0]
        let shimmers: [Double] = [0.25, 0.25, 0.15, 0]
        let rhythms: [Double] = [0.10, 0.10, 0.08, 0.08]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do throws(PrismLookError) {
            let glow: GlowSetting? = tier < 3
                ? try PrismLook.glow(threshold: PrismShading.glowThreshold, knee: 0.5,
                                     intensity: glows[tier].intensity, radius: glows[tier].radius,
                                     quality: glows[tier].quality)
                : nil
            let light: LitLight = try PrismLook.light(keyLight: standardKey, keyIntensity: 0.9,
                                                      ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                                      ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                                                      specularPower: 48, specularIntensity: 0.35)
            var backdrops: [RadialGradient] = []
            backdrops.reserveCapacity(PrismPalette.allCases.count)
            for palette in PrismPalette.allCases {
                backdrops.append(try PrismLook.backdrop(palette: palette, inner: standardInners[palette.rawValue],
                                                        outer: standardOuter, radius: 1, falloff: 1.5))
            }
            let colours: [SIMD3<Double>] = [SIMD3<Double>(0.25, 0.85, 1.0), SIMD3<Double>(1.0, 0.35, 0.85),
                                             SIMD3<Double>(1.0, 0.70, 0.25)]
            return try PrismLook(tier: tier, light: light, packetColours: colours, beadBase: 0.15, beadSpan: 0.28,
                                 solvedGain: 2.5, ringCore: 1.05, cageTint: 0.8,
                                 filmThickness: [250, 330, 410, 490], filmIndex: 1.45, filmShare: films[tier],
                                 sourceCore: 0.15, pointerCore: 0.20, shimmerLength: 0.35,
                                 shimmerAmplitude: shimmers[tier], rhythmAmplitude: rhythms[tier], beatPeriod: 480,
                                 backdrops: backdrops, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}
