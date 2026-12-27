// WavefrontWeaverLook — feature R03-G18-05 T-R03G1805-009, 021, 025 (agent A) (FR-R03G1805-001, 006, 009, 011;
// data-model.md; research D5 … D9, D14; contract
// specs/r03-g18-05-glsl-lighting-and-post-processing-v/contracts/look.md). The look of a lit Wavefront Weaver frame:
// the refusals, the five backdrop palettes, the curriculum variety, the per-tier look on top of the shared
// `LitLight`, `RadialGradient` and `GlowSetting`, the four-tier table with its canonical encoding (the shared
// `LookEncoding`) and digest, the glow graph, the governor, the surface classes and the program of each part kind.
//
// Refusal order of a look (research D14; the first failure wins, reason code "r3-g18.look"):
// 1. the tier outside 0 … 3 (`.tier`);
// 2. every non-finite field, then every field outside its range, both in encoding order (`FieldRangeCheck`):
//    shellAlpha, alphaFloor, shellHueShare, shellGlow, shellRim, nodeCore, ringCore, ringDim, oscCore, handCore,
//    bodyTint, warnTint, pulseLength, pulseAmplitude, chaseAmplitude, rhythmAmplitude, beatPeriod;
// 3. pulse plus rhythm, then chase plus rhythm amplitude above 0.8 ("amplitudeSum", the sum);
// 4. shellAlpha times the largest shellOpacity above 1 ("shellOpacity", the product);
// 5. the light, checked again by `LitLight` ("light.<field>");
// 6. a number of backdrops other than five ("backdrops", the number), then in palette order the first channel above
//    0.05 ("backdrop.<palette>.inner.r" … ".outer.b");
// 7. a glow soft start not above the largest cap, 0.25 ("glow.softStart").
// Steps 3, 4 and 5 are guards: no value inside the ranges of step 2, and no `LitLight`, can reach them. A variety
// value is refused by `WeaveVariety` ("variety.<name>"). Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource
import WavefrontWeaverCore

/// Why a Wavefront Weaver look, variety or part coding was refused (reason code "r3-g18.look").
///
/// Range: three cases; the first bad input is reported. Cost: O(1). Deterministic: equal inputs give equal errors.
public enum WeaveLookError: Error, Sendable, Equatable {
    /// A tier outside 0 … 3; the value given.
    case tier(Int)
    /// The first refused field ("shellAlpha", "backdrops", "backdrop.abyss.inner.r", "glow.softStart",
    /// "variety.nodeGlow", …) and the value found (a NaN stays NaN).
    case range(field: String, value: Double)
    /// A part whose codes cannot be built ("source 1", "shells 0").
    case codes(part: String)

    /// "r3-g18.look" for every case. Range: one constant. Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g18.look" }
}

/// The five backdrop palettes of the curriculum, in encoding order (`WavefrontWeaverCompiler.varietySpec` order); the
/// raw value is the curriculum's palette id.
///
/// Range: shallows 0, lagoon 1, twilight 2, abyss 3, aurora 4. Cost: O(1). Deterministic.
public enum WeavePalette: String, Sendable, CaseIterable {
    /// Clear green, teal, violet dusk, deep blue and polar green waters, in encoding order.
    case shallows, lagoon, twilight, abyss, aurora

    /// The position in `allCases`: the order of `WeaveLook.backdrops` and of the encoding.
    ///
    /// Range: 0 … 4. Cost: O(1). Deterministic.
    public var index: Int {
        switch self {
        case .shallows: return 0
        case .lagoon: return 1
        case .twilight: return 2
        case .abyss: return 3
        case .aurora: return 4
        }
    }

    /// The palette named `name`; shallows for an unknown name. Range: any text. Cost: O(1). Deterministic.
    public init(name: String) {
        self = WeavePalette(rawValue: name) ?? .shallows
    }

    /// The palette's inner backdrop colour in the standard table (spec §Input schema), linear RGB.
    ///
    /// Range: every channel ≤ 0.05. Cost: O(1). Deterministic.
    var standardInner: SIMD3<Double> {
        switch self {
        case .shallows: return SIMD3<Double>(0.010, 0.030, 0.034)
        case .lagoon: return SIMD3<Double>(0.006, 0.026, 0.030)
        case .twilight: return SIMD3<Double>(0.020, 0.012, 0.034)
        case .abyss: return SIMD3<Double>(0.004, 0.008, 0.024)
        case .aurora: return SIMD3<Double>(0.008, 0.030, 0.022)
        }
    }
}

/// The three checked variety values of a curriculum entry (`WavefrontWeaverCompiler.varietySpec` ranges).
///
/// Range: see each property; `neutral` is (1, 1, 1). Cost: O(1). Deterministic.
public struct WeaveVariety: Sendable, Equatable {
    /// The allowed bead core factors.
    static let nodeGlowRange: ClosedRange<Double> = 0.8...1.2
    /// The allowed shell opacity factors.
    static let shellOpacityRange: ClosedRange<Double> = 0.85...1.15
    /// The allowed pulse length factors.
    static let wavePaceRange: ClosedRange<Double> = 0.9...1.1

    /// Bead core factor, 0.8 … 1.2 ("nodeGlow").
    public let nodeGlow: Double
    /// Shell opacity factor, 0.85 … 1.15 ("shellOpacity").
    public let shellOpacity: Double
    /// Pulse length factor, 0.9 … 1.1 ("wavePace").
    public let wavePace: Double

    /// Checked values.
    ///
    /// - Throws: `.range(field: "variety.<name>", value:)` for the first non-finite value, else the first value outside
    ///   its range, in the order nodeGlow, shellOpacity, wavePace.
    /// - Complexity: O(1). Deterministic.
    public init(nodeGlow: Double, shellOpacity: Double, wavePace: Double) throws(WeaveLookError) {
        let fields: [(String, Double, ClosedRange<Double>)] = [
            ("variety.nodeGlow", nodeGlow, WeaveVariety.nodeGlowRange),
            ("variety.shellOpacity", shellOpacity, WeaveVariety.shellOpacityRange),
            ("variety.wavePace", wavePace, WeaveVariety.wavePaceRange),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        self.init(checkedNodeGlow: nodeGlow, shellOpacity: shellOpacity, wavePace: wavePace)
    }

    /// (1, 1, 1): a level outside the curriculum. Range: the look unscaled. Cost: O(1). Deterministic.
    public static let neutral: WeaveVariety = WeaveVariety(checkedNodeGlow: 1, shellOpacity: 1, wavePace: 1)

    /// The entry's values, or `.neutral` when `entry` is nil or any value is missing or refused (never throws).
    ///
    /// Range: any entry (`WeaveCurriculumEntry.variety` keys "nodeGlow", "shellOpacity", "wavePace"). Cost: O(1).
    /// Deterministic.
    public init(entry: WeaveCurriculumEntry?) {
        guard let entry, let nodeGlow = entry.variety["nodeGlow"], let shellOpacity = entry.variety["shellOpacity"],
              let wavePace = entry.variety["wavePace"] else {
            self = .neutral
            return
        }
        do throws(WeaveLookError) {
            self = try WeaveVariety(nodeGlow: nodeGlow, shellOpacity: shellOpacity, wavePace: wavePace)
        } catch {
            self = .neutral
        }
    }

    /// A variety of already checked values. Cost: O(1). Deterministic.
    private init(checkedNodeGlow nodeGlow: Double, shellOpacity: Double, wavePace: Double) {
        self.nodeGlow = nodeGlow
        self.shellOpacity = shellOpacity
        self.wavePace = wavePace
    }
}

/// The look of one quality tier (ranges at each property; refusal order in the file header).
///
/// Range: only checked values exist. Cost: O(1) to hold and read. Deterministic: a plain value.
public struct WeaveLook: Sendable, Equatable {
    /// The largest sum of the pulse or chase amplitude and the rhythm amplitude.
    static let amplitudeSumCap: Double = 0.8
    /// The largest backdrop channel, inner and outer.
    static let backdropChannelCap: Double = 0.05
    /// The value a glow's soft start must lie above: the largest cap of a class that never glows, 0.25.
    static let softStartAbove: Double = max(WeaveShading.cap, WeaveShading.metalCap, WeaveShading.glassCap)

    /// The quality tier, 0 (richest) … 3.
    public let tier: Int
    /// The shared key light, hemisphere ambient and specular terms.
    public let light: LitLight
    /// The shells' opacity at a crest before shellOpacity, 0 … 0.6.
    public let shellAlpha: Double
    /// The share of the crest opacity left at a trough, 0 … 1.
    public let alphaFloor: Double
    /// The shells' share towards their source's hue, 0 … 1.
    public let shellHueShare: Double
    /// The shells' emission before the cap, 0 … 1.
    public let shellGlow: Double
    /// The intensity of the glass rim of shells and ball bodies, 0 … 2.
    public let shellRim: Double
    /// The beads' lamp core before nodeGlow, 0 … 2.
    public let nodeCore: Double
    /// The woven rings' lamp core, 0 … 2.
    public let ringCore: Double
    /// The lamp core of every ring that is not woven and of the warn classes, 0 … 1.
    public let ringDim: Double
    /// The oscillators' lamp core before the chase, 0 … 1.
    public let oscCore: Double
    /// The turnable hands' lamp core, 0 … 1.
    public let handCore: Double
    /// The ball bodies' share from frosted towards the hue, 0 … 1.
    public let bodyTint: Double
    /// The warn colour's share from steel towards red, 0 … 1.
    public let warnTint: Double
    /// The pulse length before wavePace, 0.05 … 1, in units of six shells (research D9).
    public let pulseLength: Double
    /// The outward pulse's amplitude, 0 … 0.5.
    public let pulseAmplitude: Double
    /// The oscillator chase's amplitude, 0 … 0.5.
    public let chaseAmplitude: Double
    /// The beads' breathing amplitude, 0 … 0.3.
    public let rhythmAmplitude: Double
    /// The beat period, 60 … 720 frames.
    public let beatPeriod: Int
    /// Five backdrops in `WeavePalette.allCases` order: every channel ≤ 0.05. One outer colour, radius and falloff is
    /// a property of the standard table, not checked by `init`.
    public let backdrops: [RadialGradient]
    /// The shared glow setting (soft start above 0.25); nil at tier 3 of the standard table.
    public let glow: GlowSetting?

    /// A checked look; a number of backdrops other than five is refused as "backdrops".
    ///
    /// - Throws: the first refusal in the order of research D14 (file header): `.tier(tier)` or
    ///   `.range(field:value:)`.
    /// - Complexity: O(1). Deterministic.
    public init(tier: Int, light: LitLight, shellAlpha: Double, alphaFloor: Double, shellHueShare: Double,
                shellGlow: Double, shellRim: Double, nodeCore: Double, ringCore: Double, ringDim: Double,
                oscCore: Double, handCore: Double, bodyTint: Double, warnTint: Double, pulseLength: Double,
                pulseAmplitude: Double, chaseAmplitude: Double, rhythmAmplitude: Double, beatPeriod: Int,
                backdrops: [RadialGradient], glow: GlowSetting?) throws(WeaveLookError) {
        guard tier >= 0, tier <= 3 else { throw .tier(tier) }
        let unit: ClosedRange<Double> = 0...1
        let double: ClosedRange<Double> = 0...2
        let half: ClosedRange<Double> = 0...0.5
        var fields: [(String, Double, ClosedRange<Double>)] = [
            ("shellAlpha", shellAlpha, 0...0.6), ("alphaFloor", alphaFloor, unit),
            ("shellHueShare", shellHueShare, unit), ("shellGlow", shellGlow, unit), ("shellRim", shellRim, double),
            ("nodeCore", nodeCore, double), ("ringCore", ringCore, double), ("ringDim", ringDim, unit),
        ]
        fields += [
            ("oscCore", oscCore, unit), ("handCore", handCore, unit), ("bodyTint", bodyTint, unit),
            ("warnTint", warnTint, unit), ("pulseLength", pulseLength, 0.05...1),
        ]
        fields += [
            ("pulseAmplitude", pulseAmplitude, half), ("chaseAmplitude", chaseAmplitude, half),
            ("rhythmAmplitude", rhythmAmplitude, 0...0.3), ("beatPeriod", Double(beatPeriod), 60...720),
        ]
        if let refusal = FieldRangeCheck.firstRefusal(fields) {
            throw .range(field: refusal.field, value: refusal.value)
        }
        // The next three checks cannot fire behind the ranges above and a checked light (research D14); they stay as
        // guards for a later change of a range.
        for amplitude in [pulseAmplitude, chaseAmplitude] {
            let sum: Double = amplitude + rhythmAmplitude
            guard sum <= WeaveLook.amplitudeSumCap else { throw .range(field: "amplitudeSum", value: sum) }
        }
        let clearest: Double = shellAlpha * WeaveVariety.shellOpacityRange.upperBound
        guard clearest <= 1 else { throw .range(field: "shellOpacity", value: clearest) }
        _ = try WeaveLook.light(keyLight: light.keyLight, keyIntensity: light.keyIntensity,
                                ambientSky: light.ambientSky, ambientGround: light.ambientGround,
                                specularPower: light.specularPower, specularIntensity: light.specularIntensity)
        let palettes: [WeavePalette] = WeavePalette.allCases
        guard backdrops.count == palettes.count else {
            throw .range(field: "backdrops", value: Double(backdrops.count))
        }
        for palette in palettes {
            let gradient: RadialGradient = backdrops[palette.index]
            if let refusal = gradient.firstChannel(above: WeaveLook.backdropChannelCap,
                                                   prefix: "backdrop.\(palette.rawValue)") {
                throw .range(field: refusal.field, value: refusal.value)
            }
        }
        if let glow, !(glow.softStart > WeaveLook.softStartAbove) {
            throw .range(field: "glow.softStart", value: glow.softStart)
        }
        self.tier = tier
        self.light = light
        self.shellAlpha = shellAlpha
        self.alphaFloor = alphaFloor
        self.shellHueShare = shellHueShare
        self.shellGlow = shellGlow
        self.shellRim = shellRim
        self.nodeCore = nodeCore
        self.ringCore = ringCore
        self.ringDim = ringDim
        self.oscCore = oscCore
        self.handCore = handCore
        self.bodyTint = bodyTint
        self.warnTint = warnTint
        self.pulseLength = pulseLength
        self.pulseAmplitude = pulseAmplitude
        self.chaseAmplitude = chaseAmplitude
        self.rhythmAmplitude = rhythmAmplitude
        self.beatPeriod = beatPeriod
        self.backdrops = backdrops
        self.glow = glow
    }

    /// The palette's backdrop, `backdrops[palette.index]`. Range: every palette. Cost: O(1). Deterministic.
    public func backdrop(_ palette: WeavePalette) -> RadialGradient {
        backdrops[palette.index]
    }

    /// nodeCore · variety.nodeGlow, the beads' core. Range: 0 … 2.4. Cost: O(1). Deterministic.
    public func nodeLevel(variety: WeaveVariety) -> Double {
        nodeCore * variety.nodeGlow
    }

    /// shellAlpha · variety.shellOpacity, the opacity at a crest. Range: 0 … 0.69. Cost: O(1). Deterministic.
    public func crestOpacity(variety: WeaveVariety) -> Double {
        shellAlpha * variety.shellOpacity
    }

    /// pulseLength · variety.wavePace. Range: 0.045 … 1.1. Cost: O(1). Deterministic.
    public func pulseLength(variety: WeaveVariety) -> Double {
        pulseLength * variety.wavePace
    }

    /// The glow graph (nil without a glow, at tier 3): the shared `GlowSetting.graph(reduceFlashing:)`; Reduce
    /// Flashing halves the intensity and adds the shared flash limit.
    ///
    /// Range: one or two passes, or nil. Cost: O(1). Deterministic.
    public func glowGraph(reduceFlashing: Bool) -> EffectGraphDescription? {
        glow?.graph(reduceFlashing: reduceFlashing)
    }

    /// The canonical encoding line of this tier, ended by one LF (research D7): tier, `LitLight.encodingFields`, the
    /// seventeen numbers from shellAlpha to beatPeriod in declaration order (the period as a decimal integer), the
    /// five backdrops' `encodingFields` in palette order and `GlowSetting.encodingFields` ("none" without a glow).
    ///
    /// Range: 75 space-separated values with a glow, 71 without. Cost: O(fields). Deterministic: identical text on
    /// every platform.
    public var encodingLine: String {
        let numbers: [Double] = [
            shellAlpha, alphaFloor, shellHueShare, shellGlow, shellRim, nodeCore, ringCore, ringDim, oscCore, handCore,
            bodyTint, warnTint, pulseLength, pulseAmplitude, chaseAmplitude, rhythmAmplitude,
        ]
        var fields: [String] = [String(tier)]
        fields += light.encodingFields
        for value in numbers { fields.append(LookEncoding.number(value)) }
        fields.append(String(beatPeriod))
        for gradient in backdrops { fields += gradient.encodingFields }
        fields += GlowSetting.encodingFields(glow)
        return LookEncoding.line(fields)
    }

    // MARK: Shared values as look refusals

    /// A shared light, its refusals reported as look refusals (`LitLight.refusal`, fields "light.<field>").
    ///
    /// - Throws: `.range(field: "light.<field>", value:)` for the shared light's refusal.
    /// - Complexity: O(1). Deterministic.
    static func light(keyLight: SIMD3<Double>, keyIntensity: Double, ambientSky: SIMD3<Double>,
                      ambientGround: SIMD3<Double>, specularPower: Double,
                      specularIntensity: Double) throws(WeaveLookError) -> LitLight {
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

    /// A shared glow checked against `softStartAbove`, its refusals reported with the field prefixed "glow.".
    ///
    /// - Throws: `.range(field: "glow.<field>", value:)` for the shared setting's first refusal.
    /// - Complexity: O(1). Deterministic.
    static func glow(threshold: Double, knee: Double, intensity: Double, radius: Int,
                     quality: Int) throws(WeaveLookError) -> GlowSetting {
        do throws(GlowSettingError) {
            return try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                                   quality: quality, softStartAbove: softStartAbove)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed()
            throw .range(field: refusal.field, value: refusal.value)
        }
    }

    /// A shared gradient for `palette`, its refusals reported with the field prefixed "backdrop.<palette>.".
    ///
    /// - Throws: `.range(field: "backdrop.<palette>.<field>", value:)` for the shared gradient's first refusal.
    /// - Complexity: O(1). Deterministic.
    static func backdrop(palette: WeavePalette, inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                         falloff: Double) throws(WeaveLookError) -> RadialGradient {
        do throws(RadialGradientError) {
            return try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff)
        } catch {
            let refusal: (field: String, value: Double) = error.prefixed("backdrop.\(palette.rawValue).")
            throw .range(field: refusal.field, value: refusal.value)
        }
    }
}

/// The four tiers, their digest and the frame-time governor.
///
/// Range: exactly four looks, tier i at index i. Cost: O(1) to read a tier, O(fields) to encode. Deterministic: the
/// digest is equal on every platform.
public struct WeaveLookTable: Sendable, Equatable {
    /// The first line of the encoding: "ww-look 1" and one LF.
    static let encodingHeader: String = LookEncoding.line(["ww-look", "1"])
    /// The standard key light direction before normalisation.
    static let standardKey: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)
    /// The standard outer backdrop colour of every palette.
    static let standardOuter: SIMD3<Double> = SIMD3<Double>(0.002, 0.003, 0.006)

    /// Tiers 0 … 3 in order. Range: exactly four looks.
    public let looks: [WeaveLook]

    /// The proposed values (spec §Input schema); the pinned digest is fixed by the RECORD rule. Pulse, chase and
    /// rhythm amplitude and the glow differ by tier (tier 3 has only the rhythm); every other value is the same on
    /// every tier, and the five backdrops share one outer colour, radius 1 and falloff 1.5.
    ///
    /// Range: four checked looks. Cost: built once per process. Deterministic.
    public static let standard: WeaveLookTable = WeaveLookTable(looks: WeaveLookTable.standardLooks())

    /// A table of `looks`, unchecked (only `standard` is built). Cost: O(1). Deterministic.
    private init(looks: [WeaveLook]) {
        self.looks = looks
    }

    /// The look of `tier`.
    ///
    /// - Throws: `.tier(tier)` outside 0 … 3.
    /// - Complexity: O(1). Deterministic.
    public func look(tier: Int) throws(WeaveLookError) -> WeaveLook {
        guard looks.indices.contains(tier) else { throw .tier(tier) }
        return looks[tier]
    }

    /// Lines "ww-look 1", the constants line (`LookEncoding.constantsLine` of `WeaveShading.constants`) and one line
    /// per tier (`WeaveLook.encodingLine`), each ended by "\n".
    ///
    /// Range: six ASCII lines of 2, 40, 75, 75, 75 and 71 values. Cost: O(fields). Deterministic: identical text on
    /// every platform.
    public var encoding: String {
        var text: String = WeaveLookTable.encodingHeader
        text += LookEncoding.constantsLine(WeaveShading.constants)
        for look in looks { text += look.encodingLine }
        return text
    }

    /// SHA-256 hex of `encoding` (model: `c5a4dbef…74c4`). Range: 64 lower-case hexadecimal digits.
    /// Cost: O(encoding). Deterministic.
    public var digest: String {
        LookEncoding.digest([encoding])
    }

    /// The shared `FrameTimeGovernor` over tiers 0 … 3 starting at `level`, so a governor level is a tier for
    /// `look(tier:)`; `budget` is in seconds, finite and > 0 (default 1/60).
    ///
    /// - Throws: the shared `FrameTimeGovernorError`.
    /// - Complexity: O(1). Deterministic; not persisted.
    public func governor(level: Int, budget: Double = 1.0 / 60.0) throws -> FrameTimeGovernor {
        try FrameTimeGovernor(level: level, levelCount: looks.count, budget: budget)
    }

    /// The four standard looks in tier order. Cost: O(1). Deterministic.
    private static func standardLooks() -> [WeaveLook] {
        var looks: [WeaveLook] = []
        for tier in 0...3 { looks.append(standardLook(tier)) }
        return looks
    }

    /// The standard look of `tier` (0 … 3); a refusal is a programming error, because every value is constant.
    /// Cost: O(1). Deterministic.
    private static func standardLook(_ tier: Int) -> WeaveLook {
        let pulses: [Double] = [0.25, 0.25, 0.15, 0]
        let chases: [Double] = [0.30, 0.30, 0.20, 0]
        let rhythms: [Double] = [0.10, 0.10, 0.08, 0.08]
        let glows: [(intensity: Double, radius: Int, quality: Int)] = [(1.0, 8, 0), (0.9, 6, 0), (0.8, 4, 1)]
        do throws(WeaveLookError) {
            var glow: GlowSetting?
            if tier < glows.count {
                glow = try WeaveLook.glow(threshold: WeaveShading.glowThreshold, knee: 0.5,
                                          intensity: glows[tier].intensity, radius: glows[tier].radius,
                                          quality: glows[tier].quality)
            }
            let light: LitLight = try WeaveLook.light(keyLight: standardKey, keyIntensity: 0.9,
                                                      ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                                      ambientGround: SIMD3<Double>(0.03, 0.03, 0.04),
                                                      specularPower: 48, specularIntensity: 0.35)
            var backdrops: [RadialGradient] = []
            for palette in WeavePalette.allCases {
                backdrops.append(try WeaveLook.backdrop(palette: palette, inner: palette.standardInner,
                                                        outer: standardOuter, radius: 1, falloff: 1.5))
            }
            return try WeaveLook(tier: tier, light: light, shellAlpha: 0.30, alphaFloor: 0.35, shellHueShare: 0.30,
                                 shellGlow: 0.15, shellRim: 0.35, nodeCore: 0.75, ringCore: 0.65, ringDim: 0.30,
                                 oscCore: 0.20, handCore: 0.50, bodyTint: 0.5, warnTint: 0.8, pulseLength: 0.5,
                                 pulseAmplitude: pulses[tier], chaseAmplitude: chases[tier],
                                 rhythmAmplitude: rhythms[tier], beatPeriod: 240, backdrops: backdrops, glow: glow)
        } catch {
            preconditionFailure("the standard look is always valid: \(error)")
        }
    }
}

/// The fifteen surface classes of the spec and the backdrop: `WeaveShading.partClass(kind:index:code:cell:states:
/// coded:)` picks one per fragment, `WeaveShading.colour(…)` shades it.
///
/// Range: bed 0 … backdrop 15. Only ringBlaze and nodeBead reach the glow. Cost: O(1). Deterministic.
public enum WeavePartClass: Int, Sendable, CaseIterable {
    /// The bed and the rocks; a lit ring before and after the level is woven, and a dark one; a frame that is quiet or
    /// burning; a ball or block body, its oscillator and its turnable or locked hand; a shell; a node's bead and the
    /// bead of a burning forbidden cell; the backdrop quad.
    case bed, rock, ringLit, ringBlaze, ringDark, frameQuiet, frameBurning, bodyBall, bodyBlock, oscillator, handTurn,
         handLocked, shell, nodeBead, nodeFault, backdrop
}

/// One program per part kind group and one for the backdrop (research D6); the raw value is the GLSL `WW_PROGRAM` and
/// the class number of the shared part drawing.
///
/// Range: 0 … 5. Cost: O(1). Deterministic.
public enum WeaveProgram: Int, Sendable, CaseIterable {
    /// The bed and rocks, the marks, one source, one source's shells, the node beads, and the backdrop quad.
    case ground = 0, marks, source, shells, nodes, backdrop

    /// The classes given to `LitPartDrawing.translucentClasses`: [shells]. Cost: O(1). Deterministic.
    public static let translucent: Set<Int> = [WeaveProgram.shells.rawValue]
    /// The class order of a frame: backdrop, ground, source, shells, marks, nodes (research D5: marks and beads come
    /// after the shells, so no shell veils them). Range: every program once. Cost: O(1). Deterministic.
    public static let drawOrder: [Int] = [
        WeaveProgram.backdrop.rawValue, WeaveProgram.ground.rawValue, WeaveProgram.source.rawValue,
        WeaveProgram.shells.rawValue, WeaveProgram.marks.rawValue, WeaveProgram.nodes.rawValue,
    ]

    /// The program of a snapshot part kind (ground and rocks share `ground`). Range: every kind, never `.backdrop`.
    /// Cost: O(1). Deterministic.
    public init(kind: WavefrontPartKind) {
        switch kind {
        case .ground, .rocks: self = .ground
        case .marks: self = .marks
        case .source: self = .source
        case .shells: self = .shells
        case .nodes: self = .nodes
        }
    }
}
