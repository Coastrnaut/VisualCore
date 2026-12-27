// PhotonOrchardLookTests — feature R03-G17-05 T-R03G1705-017, 021, 025, 029 and 032 (agent C) (FR-R03G1705-001 …
// 007, 009, 011; SC-R03G1705-002 … 004, 006, 007; spec US1 … US5, §Classes, §Counterexamples 1 … 3, §Impossible states;
// research D1 … D5, D7, D9, D15; data-model.md; contracts/look.md). Host tests of the CPU side of the lit look:
// - T-017: each of the 14 surface classes equals its formula of spec §Classes, written here from the shared terms; the
//   caps; the equal crystal level of the 12 hues; the class order of research D3; zero vectors; the backdrops.
// - T-021: the knot tables of the 200 curriculum scenes against the field's hues and against the tube's own path
//   points, on detail rows 0 … 3; the sweep; the re-marked caps; the glass bounds of research D15 (the premultiplied
//   blend in encoded space); the film height; the body order; the split of a prism part; counterexample 3.
// - T-025: part codes, states, the lost beam's fade, the glow threshold, the solved flag, the fail-closed paths and
//   counterexamples 1 and 2.
// - T-029: pulse bounds, glow graphs, Reduce Flashing.
// - T-032: the table, its encoding and digest, the 17 invalid looks, varieties, palettes and the governor.
//
// Expected numbers are the g1705 model's (`.autonomy/private/lead-scripts/g1705`, research D1 … D15), never the Swift
// output. The 200 scenes at detail row 0 are compiled once per process (`sweep`).
//
// Two readings of the documents, stated so that nobody has to guess them:
// - Class order: "a fixed view" is the authored view (yaw 0.6, pitch 0.35), "the backdrop centre" is every palette's
//   for every class but the ground, the matte foliage included.
// - Pulse 0.5 with rhythm 0.31 is refused as "rhythmAmplitude": research D9 checks the rhythm's own range before
//   "amplitudeSum", which can therefore not fire (0.5 + 0.3 is the limit 0.8).
//
// Pin (tasks.md §RECORD rule): `pinnedLookDigest` is "RECORD" until two agreeing host runs have printed the digest;
// while it is, `PhotonOrchardLookPinTests` prints the digest and fails.
//
// Explicit types, plain loops, no closure literals in arrays, no random source, no clock, no rendering.
import Foundation
import PhotonOrchardCore
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import PhotonOrchardScene

/// The look tests of Photon Orchard (R03-G17-05): twin, codes, knots, states, glass, pulse, glow, table, refusals.
/// Every member is deterministic.
@Suite("PhotonOrchardLook") struct PhotonOrchardLookTests {
    typealias Entry = PhotonCurriculumEntry
    typealias Level = PhotonOrchardLevel
    typealias Snapshot = PhotonSceneSnapshot
    typealias Part = PhotonScenePart
    typealias PartClass = OrchardPartClass
    typealias LookError = OrchardLookError
    typealias States = OrchardStateUniforms
    typealias Variety = OrchardVariety
    typealias Palette = OrchardPalette
    typealias Knots = OrchardBeamKnots
    typealias RGB = SIMD3<Double>
    typealias Row = (entry: PhotonCurriculumEntry, isTarget: Bool, snapshot: PhotonSceneSnapshot)

    /// The pinned digest of `OrchardLookTable.standard` (tasks.md §RECORD rule); read by the pin suite only.
    static let pinnedLookDigest: String = "a0113e2c6a47080ebf82568276283ace0b939f523433334667b8448531b1044b"

    /// The 200 curriculum scenes at detail row 0, compiled once per process: catalog order, start then target. Empty
    /// when the catalog does not load; a refused scene leaves its row out (the sweep tests require 200 rows).
    static let sweep: [Row] = buildSweep(tier: 0)

    // MARK: Constants (requirement values and model values)

    /// The reason code of every refusal.
    static let reasonCode: String = "r3-g17.look"
    /// The caps (never tuned), the glow threshold and the soft start 0.55 · (1 − 0.5).
    static let cap: Double = 0.25
    static let metalCap: Double = 0.07
    static let glassCap: Double = 0.20
    static let darkGlassCap: Double = 0.12
    static let glowThreshold: Double = 0.55
    static let glowSoftStart: Double = 0.275
    /// The twin's other constants (research D3).
    static let steel: RGB = RGB(0.78, 0.80, 0.85)
    static let frosted: RGB = RGB(0.90, 0.92, 0.95)
    static let red: RGB = RGB(1.0, 0.20, 0.15)
    static let soil: RGB = RGB(0.10, 0.12, 0.10)
    static let leaf: RGB = RGB(0.066, 0.176, 0.088)
    static let albedo: Double = 0.30
    static let lampAlbedo: Double = 0.15
    static let rimPower: Double = 2.5
    static let rimIntensity: Double = 0.35
    static let filmEdgePower: Double = 0
    /// Grid cells per axis of the twin grids.
    static let gridSize: Int = 64
    /// The comparison tolerance of the twin against its formulas, and of end colours.
    static let twinTolerance: Double = 1e-12
    static let endTolerance: Double = 1e-9
    /// Half a unit of the model's sixth printed decimal.
    static let printed: Double = 5.1e-7
    /// The still levels (targets), and the glyph outline points by shape.
    static let stillIDs: [String] = ["po-001", "po-021", "po-041", "po-061", "po-081"]
    static let glyphPoints: [Int] = [12, 3, 4, 4]
    /// The class count names of the model with the counts at the starts and at the targets.
    static let classNames: [String] = [
        "ground", "foliage", "lantern", "badge", "prismLit", "prismDark", "pointerTurn", "pointerPinned",
        "crystalRipe", "crystalDark", "crystalWarn", "crownHeld", "crownBlaze", "crownWarn", "beamArrives", "beamLost",
        "solved",
    ]
    static let startCounts: [Int] = [100, 56, 163, 326, 205, 130, 180, 155, 7, 152, 4, 7, 0, 4, 11, 152, 0]
    static let targetCounts: [Int] = [100, 56, 163, 326, 266, 69, 180, 155, 163, 0, 0, 0, 163, 0, 163, 0, 100]
    /// The shared light of the earlier looks.
    static let keyRaw: RGB = RGB(0.35, -0.45, 0.82)
    static let keyIntensity: Double = 0.9
    static let ambientSky: RGB = RGB(0.10, 0.11, 0.14)
    static let ambientGround: RGB = RGB(0.03, 0.03, 0.04)
    static let specularPower: Double = 48
    static let specularIntensity: Double = 0.35
    /// The five palettes in encoding order with their inner colours, and the shared outer colour, radius and falloff.
    static let paletteNames: [String] = ["dawn", "verdant", "prism", "dusk", "aurora"]
    static let backdropInners: [RGB] = [
        RGB(0.034, 0.020, 0.014), RGB(0.010, 0.030, 0.014), RGB(0.020, 0.016, 0.036), RGB(0.030, 0.014, 0.026),
        RGB(0.008, 0.030, 0.028),
    ]
    static let backdropOuter: RGB = RGB(0.002, 0.004, 0.003)
    static let backdropRadius: Double = 1
    static let backdropFalloff: Double = 1.5
    /// The tier table (spec §Input schema).
    static let filmShares: [Double] = [0.50, 0.50, 0.35, 0]
    static let pulseAmplitudes: [Double] = [0.25, 0.25, 0.15, 0]
    static let rhythmAmplitudes: [Double] = [0.10, 0.10, 0.08, 0.08]
    static let glowIntensities: [Double] = [1.1, 0.9, 0.8]
    static let reducedIntensities: [Double] = [0.55, 0.45, 0.40]
    static let glowRadii: [Int] = [8, 6, 4]
    static let glowQualities: [Int] = [0, 0, 1]
    static let glowKnee: Double = 0.5
    static let beatPeriod: Int = 240
    /// The fields per encoding line, and the model's digest of the proposed table (printed, not asserted: a tuning
    /// after the probe changes it).
    static let lineFields: [Int] = [2, 26, 76, 76, 76, 72]
    static let modelLookDigest: String = "a0113e2c6a47080ebf82568276283ace0b939f523433334667b8448531b1044b"
    /// The phone and tablet sizes of the glow check.
    static let viewWidths: [Int] = [1_290, 2_048]
    static let viewHeights: [Int] = [2_796, 2_732]

    // MARK: Helpers — vectors and colour

    /// Rec. 709 luminance of a linear colour.
    static func luminance(_ c: RGB) -> Double { LitShading.luminance(c) }

    /// The largest channel difference of two colours.
    static func difference(_ a: RGB, _ b: RGB) -> Double {
        max(abs(a.x - b.x), abs(a.y - b.y), abs(a.z - b.z))
    }

    /// The unit vector of `v`, or the zero vector below `LitShading.zeroLengthSquared`.
    static func normalized(_ v: RGB) -> RGB { LightPlane.normalized(v, zeroBelow: LitShading.zeroLengthSquared) }

    /// `v` as a SIMD vector.
    static func simd(_ v: Vec3) -> RGB { RGB(v.x, v.y, v.z) }

    /// The normalised key light direction.
    static var key: RGB { normalized(keyRaw) }

    /// The authored view direction (`SphereFraming`: yaw 0.6, pitch 0.35).
    static var authoredView: RGB {
        let c: Double = cos(SphereFraming.pitch)
        return RGB(c * sin(SphereFraming.yaw), sin(SphereFraming.pitch), c * cos(SphereFraming.yaw))
    }

    /// 64 unit normals of the hemisphere facing `view`: 8 polar by 8 azimuth cell centres.
    static func facingNormals(_ view: RGB) -> [RGB] {
        let v: RGB = normalized(view)
        let t: RGB = normalized(LightPlane.cross(RGB(0, 0, 1), v))
        let u: RGB = LightPlane.cross(v, t)
        var result: [RGB] = []
        for i in 0..<8 {
            let polar: Double = (Double(i) + 0.5) / 8 * Double.pi / 2
            for j in 0..<8 {
                let azimuth: Double = 2 * Double.pi * (Double(j) + 0.5) / 8
                let side: RGB = t * cos(azimuth) + u * sin(azimuth)
                result.append(v * cos(polar) + side * sin(polar))
            }
        }
        return result
    }

    /// The face-on directions of the threshold checks: the darkest normal −z, the axes, the key and the authored view.
    static func faceOnDirections() -> [RGB] {
        [RGB(0, 0, -1), RGB(0, 0, 1), RGB(0, 1, 0), RGB(0, -1, 0), RGB(1, 0, 0), RGB(-1, 0, 0), key, authoredView]
    }

    /// The normal of grid row `x`: in the key light's plane, tilted out of it by a small angle that varies with `y`.
    static func gridNormal(_ x: Int, _ y: Int) -> RGB { gridDirection(x, tilt: Double(y % 5) * 0.15) }

    /// The view of grid column `y`, tilted as ``gridNormal(_:_:)`` by `x`.
    static func gridView(_ x: Int, _ y: Int) -> RGB { gridDirection(y, tilt: Double(x % 3) * 0.2) }

    /// The unit direction at angle π · i ÷ 63 from the key light in its plane, tilted towards the plane's normal.
    static func gridDirection(_ i: Int, tilt: Double) -> RGB {
        let l: RGB = key
        let p: RGB = LightPlane.perpendicular(to: l, zeroBelow: LitShading.zeroLengthSquared)
        let angle: Double = LightPlane.gridAngle(i, span: Double.pi, count: gridSize)
        let flat: RGB = LightPlane.inPlane(l, p, angle: angle)
        return normalized(flat + LightPlane.cross(l, p) * tilt)
    }

    /// The linear colour of an encoded one (the sRGB decoding), channel by channel.
    static func decoded(_ c: RGB) -> RGB {
        var out: RGB = .zero
        for k in 0..<3 {
            let x: Double = c[k]
            out[k] = x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
        }
        return out
    }

    /// The encoded colour an opaque class writes: fitted, then encoded.
    static func encoded(_ c: RGB) -> RGB { LitShading.encode(LitShading.fitted(c)) }

    /// The linear luminance of an encoded colour.
    static func shown(_ c: RGB) -> Double { luminance(decoded(c)) }

    /// The premultiplied blend of the straight encoded colour `source` at opacity `alpha` over `behind`.
    static func over(_ source: RGB, _ alpha: Double, _ behind: RGB) -> RGB { source * alpha + behind * (1 - alpha) }

    /// The OKLab distance of two encoded colours.
    static func perceptualDistance(_ a: RGB, _ b: RGB) -> Double {
        let p: RGB = PerceptualColor.oklab(fromLinear: decoded(a))
        let q: RGB = PerceptualColor.oklab(fromLinear: decoded(b))
        let d: RGB = p - q
        return (d * d).sum().squareRoot()
    }

    // MARK: Helpers — twin calls

    /// The twin's linear colour before the fit (the only call of `OrchardShading.colour`).
    static func colour(_ part: PartClass, normal: RGB, toViewer: RGB, look: OrchardLook, variety: Variety = .neutral,
                       hue: Int = 0, height: Double = 0.5, beam: Knots? = nil, s: Double = 0, beat: Int = 0) -> RGB {
        OrchardShading.colour(part, normal: normal, toViewer: toViewer, look: look, variety: variety, hue: hue,
                              height: height, beam: beam, s: s, beat: beat)
    }

    /// The surface classes: every class but the backdrop.
    static var surfaceClasses: [PartClass] {
        var result: [PartClass] = []
        for part in PartClass.allCases where part != .backdrop { result.append(part) }
        return result
    }

    /// The cap of a class, or nil for the classes that emit.
    static func classCap(_ part: PartClass) -> Double? {
        switch part {
        case .ground, .foliage, .crystalDark, .pointerPinned: return metalCap
        case .prismDark: return darkGlassCap
        case .prismLit, .lantern: return glassCap
        case .badge, .pointerTurn, .warn, .crownHeld: return cap
        case .crystalRipe, .crownBlaze, .beam, .backdrop: return nil
        }
    }

    /// The glass of `tint` with the film at `thickness` and `share` (spec §Classes).
    static func glass(tint: RGB, base: RGB, spec: RGB, normal: RGB, toViewer: RGB, thickness: Double, share: Double,
                      look: OrchardLook) -> RGB {
        GlassShading.colour(tint: tint, albedo: albedo, lit: base, specular: spec, normal: normal, toViewer: toViewer,
                            rimPower: rimPower, rimIntensity: rimIntensity, thicknessNm: thickness,
                            filmIndex: look.filmIndex, filmStrength: share, edgePower: filmEdgePower)
    }

    /// The colour divided by its luminance (the levelled hue at luminance 1), written out.
    static func levelledHue(_ hue: Int) -> RGB {
        let h: RGB = HueWheel.z12.linear(step: Double(hue))
        return h / luminance(h)
    }

    /// The formula of spec §Classes for `part`, written from the shared terms (the backdrop gives zero).
    static func formula(_ part: PartClass, normal: RGB, toViewer: RGB, look: OrchardLook, variety: Variety, hue: Int,
                        height: Double, beam: Knots, s: Double, beat: Int) -> RGB {
        let base: RGB = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let grey: Double = LitShading.specular(normal: normal, toViewer: toViewer, light: look.light)
        let spec: RGB = RGB(repeating: grey)
        let h: RGB = HueWheel.z12.linear(step: Double(hue))
        let warn: RGB = steel + (red - steel) * look.warnTint
        switch part {
        case .ground: return LitShading.capLuminance(soil * albedo * base + spec, cap: metalCap)
        case .foliage: return LitShading.capLuminance(leaf * albedo * base + spec, cap: metalCap)
        case .pointerPinned: return LitShading.capLuminance(steel * albedo * base + spec, cap: metalCap)
        case .crystalDark: return LitShading.capLuminance(h * albedo * base + spec, cap: metalCap)
        case .lantern:
            let tint: RGB = frosted + (h - frosted) * look.lanternTint
            let share: Double = min(look.filmShare * variety.glassSheen, 1)
            let raw: RGB = glass(tint: tint, base: base, spec: spec, normal: normal, toViewer: toViewer,
                                 thickness: look.filmMax, share: share, look: look)
            return LitShading.capLuminance(raw, cap: glassCap)
        case .prismLit, .prismDark:
            let share: Double = min(look.filmShare * variety.glassSheen, 1)
            let thickness: Double = look.filmMin + (look.filmMax - look.filmMin) * height
            let raw: RGB = glass(tint: frosted, base: base, spec: spec, normal: normal, toViewer: toViewer,
                                 thickness: thickness, share: share, look: look)
            return LitShading.capLuminance(raw, cap: part == .prismLit ? glassCap : darkGlassCap)
        case .badge: return LitShading.capLuminance(lamp(h, albedo, look.badgeCore, base, spec), cap: cap)
        case .pointerTurn: return LitShading.capLuminance(lamp(frosted, albedo, look.pointerCore, base, spec), cap: cap)
        case .warn: return LitShading.capLuminance(lamp(warn, albedo, look.badgeCore, base, spec), cap: cap)
        case .crystalRipe:
            return lamp(levelledHue(hue), lampAlbedo, look.fruitCore * variety.fruitGlow, base, spec)
        case .crownHeld, .crownBlaze:
            let full: RGB = lamp(levelledHue(hue), lampAlbedo, look.crownCore * variety.fruitGlow, base, spec)
            return part == .crownHeld ? LitShading.capLuminance(full, cap: cap) : full
        case .beam:
            let step: RGB = HueWheel.z12.linear(step: expectedStep(beam, at: s))
            let core: Double = expectedGain(s: s, knots: beam, look: look, variety: variety, beat: beat)
            let raw: RGB = lamp(step, lampAlbedo, core, base, spec)
            let lost: Bool = beam.beam.w == 0
            let last: Double = beam.beam.z
            return lost && s >= (last + 1) / 2 ? LitShading.capLuminance(raw, cap: cap) : raw
        case .backdrop: return .zero
        }
    }

    /// The shared lamp term.
    static func lamp(_ colour: RGB, _ albedo: Double, _ core: Double, _ base: RGB, _ spec: RGB) -> RGB {
        LitShading.lamp(colour: colour, albedo: albedo, base: base, specular: spec, core: core)
    }

    /// The unreduced hue step at `s` by research D4, read from the table's own rows.
    static func expectedStep(_ table: Knots, at s: Double) -> Double {
        var step: Double = table.beam.x
        for row in table.knots {
            if s <= row.x { return step }
            if s < row.y { return row.z + row.w * (s - row.x) / (row.y - row.x) }
            step = row.z + row.w
        }
        return step
    }

    /// The beam core at `s` by research D4: beamCore · travelling gain · fade.
    static func expectedGain(s: Double, knots: Knots, look: OrchardLook, variety: Variety, beat: Int) -> Double {
        let gain: Double = TravellingWave.gain(core: 1, wave: look.pulseAmplitude,
                                               length: look.pulseLength * variety.beamPulse,
                                               rhythm: look.rhythmAmplitude, position: s, beat: beat,
                                               period: look.beatPeriod)
        var fade: Double = 1
        if knots.beam.w == 0, s > knots.beam.z {
            fade = 1 - (1 - look.tailLevel) * (s - knots.beam.z) / (1 - knots.beam.z)
        }
        return look.beamCore * gain * fade
    }

    // MARK: Helpers — looks and refusals

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws(LookError) -> OrchardLook { try OrchardLookTable.standard.look(tier: tier) }

    /// The tier-0 look with pulse and rhythm amplitudes 0 (gain 1 at every beat).
    static func stillLook() throws(LookError) -> OrchardLook {
        var fields: LookFields = LookFields(try look(0))
        fields.pulseAmplitude = 0
        fields.rhythmAmplitude = 0
        return try fields.make()
    }

    /// The neutral variety and four corners of the curriculum ranges.
    static func cornerVarieties() throws(LookError) -> [Variety] {
        var result: [Variety] = [.neutral]
        result.append(try Variety(fruitGlow: 0.8, glassSheen: 0.85, beamPulse: 0.9))
        result.append(try Variety(fruitGlow: 1.2, glassSheen: 1.15, beamPulse: 1.1))
        result.append(try Variety(fruitGlow: 0.8, glassSheen: 1.15, beamPulse: 1.1))
        result.append(try Variety(fruitGlow: 1.2, glassSheen: 0.85, beamPulse: 0.9))
        return result
    }

    /// Every field of a look, to change one before building it again.
    struct LookFields: Sendable {
        var tier: Int
        var light: LitLight
        var lanternTint: Double
        var prismTint: Double
        var prismAlpha: Double
        var warnTint: Double
        var fruitCore: Double
        var crownCore: Double
        var beamCore: Double
        var pointerCore: Double
        var badgeCore: Double
        var tailLevel: Double
        var filmMin: Double
        var filmMax: Double
        var filmIndex: Double
        var filmShare: Double
        var pulseLength: Double
        var pulseAmplitude: Double
        var rhythmAmplitude: Double
        var beatPeriod: Int
        var backdrops: [RadialGradient]
        var glow: GlowSetting?

        /// The fields of `look`.
        init(_ look: OrchardLook) {
            tier = look.tier
            light = look.light
            lanternTint = look.lanternTint
            prismTint = look.prismTint
            prismAlpha = look.prismAlpha
            warnTint = look.warnTint
            fruitCore = look.fruitCore
            crownCore = look.crownCore
            beamCore = look.beamCore
            pointerCore = look.pointerCore
            badgeCore = look.badgeCore
            tailLevel = look.tailLevel
            filmMin = look.filmMin
            filmMax = look.filmMax
            filmIndex = look.filmIndex
            filmShare = look.filmShare
            pulseLength = look.pulseLength
            pulseAmplitude = look.pulseAmplitude
            rhythmAmplitude = look.rhythmAmplitude
            beatPeriod = look.beatPeriod
            backdrops = look.backdrops
            glow = look.glow
        }

        /// The look of the fields (the only call of the look initialiser).
        func make() throws(OrchardLookError) -> OrchardLook {
            try OrchardLook(tier: tier, light: light, lanternTint: lanternTint, prismTint: prismTint,
                            prismAlpha: prismAlpha, warnTint: warnTint, fruitCore: fruitCore, crownCore: crownCore,
                            beamCore: beamCore, pointerCore: pointerCore, badgeCore: badgeCore, tailLevel: tailLevel,
                            filmMin: filmMin, filmMax: filmMax, filmIndex: filmIndex, filmShare: filmShare,
                            pulseLength: pulseLength, pulseAmplitude: pulseAmplitude,
                            rhythmAmplitude: rhythmAmplitude, beatPeriod: beatPeriod, backdrops: backdrops,
                            glow: glow)
        }

        /// The refusal of ``make()``, or nil when it succeeds.
        var refusal: OrchardLookError? {
            do throws(OrchardLookError) {
                _ = try make()
                return nil
            } catch {
                return error
            }
        }
    }

    /// The refusal of `OrchardLookTable.standard.look(tier:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do throws(LookError) {
            _ = try OrchardLookTable.standard.look(tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of a variety, or nil when it is accepted.
    static func varietyRefusal(fruitGlow: Double = 1, glassSheen: Double = 1, beamPulse: Double = 1) -> LookError? {
        do throws(LookError) {
            _ = try Variety(fruitGlow: fruitGlow, glassSheen: glassSheen, beamPulse: beamPulse)
            return nil
        } catch {
            return error
        }
    }

    /// The shared light with `keyIntensity`.
    static func light(keyIntensity: Double) throws(LitShadingError) -> LitLight {
        try LitLight(keyLight: keyRaw, keyIntensity: keyIntensity, ambientSky: ambientSky,
                     ambientGround: ambientGround, specularPower: specularPower, specularIntensity: specularIntensity)
    }

    /// The refusal of the look's light with `keyIntensity` (`OrchardLook.light`, which the shared type refuses first).
    static func lightRefusal(keyIntensity: Double) -> LookError? {
        do throws(LookError) {
            _ = try OrchardLook.light(keyLight: keyRaw, keyIntensity: keyIntensity, ambientSky: ambientSky,
                                      ambientGround: ambientGround, specularPower: specularPower,
                                      specularIntensity: specularIntensity)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of the look's glow with `intensity` (`OrchardLook.glow`, which the shared type refuses first).
    static func glowRefusal(intensity: Double) -> LookError? {
        do throws(LookError) {
            _ = try OrchardLook.glow(threshold: glowThreshold, knee: glowKnee, intensity: intensity, radius: 8,
                                     quality: 0)
            return nil
        } catch {
            return error
        }
    }

    /// Whether `error` is `.range` naming `field` with `value` (NaN matches NaN; nil accepts any value).
    static func isRange(_ error: LookError?, _ field: String, _ value: Double? = nil) -> Bool {
        guard case .range(let found, let got)? = error, found == field else { return false }
        guard let value else { return true }
        return value.isNaN ? got.isNaN : got == value
    }

    /// Whether `text` holds a digest: 64 lowercase hex characters.
    static func holdsDigest(_ text: String) -> Bool {
        guard text.count == 64 else { return false }
        for character in text where !"0123456789abcdef".contains(character) { return false }
        return true
    }

    // MARK: Helpers — catalog, sweep and scenes

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PhotonOrchardCurriculum, PhotonCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PhotonOrchardCurriculum, PhotonCurriculumError> {
        do throws(PhotonCurriculumError) {
            return .success(try PhotonOrchardCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The 100 catalog entries, or the load error.
    static func entries() throws -> [Entry] { try loaded.get().entries }

    /// Values written by index from the worker threads under a lock.
    final class IndexedBox<Value: Sendable>: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var values: [Value?]

        init(count: Int) { values = [Value?](repeating: nil, count: count) }

        func set(_ index: Int, _ value: Value) {
            lock.lock()
            values[index] = value
            lock.unlock()
        }

        func all() -> [Value] {
            lock.lock()
            defer { lock.unlock() }
            var result: [Value] = []
            for value in values {
                if let value { result.append(value) }
            }
            return result
        }
    }

    /// Compiles the 200 scenes at quality `tier`, one job per level.
    static func buildSweep(tier: Int) -> [Row] {
        guard let all: [Entry] = try? entries() else { return [] }
        let box: IndexedBox<Row> = IndexedBox<Row>(count: all.count * 2)
        DispatchQueue.concurrentPerform(iterations: all.count) { (index: Int) in
            let entry: Entry = all[index]
            let settings: [PhotonSetting] = [entry.level.startSetting, entry.target]
            for which in 0..<2 {
                guard let snapshot = try? PhotonOrchardSceneCompiler.compile(entry.level, setting: settings[which],
                                                                            tier: tier) else { continue }
                box.set(index * 2 + which, (entry: entry, isTarget: which == 1, snapshot: snapshot))
            }
        }
        return box.all()
    }

    /// The sweep row of level `id` at its target or start.
    static func row(_ id: String, target: Bool) throws -> Row {
        var found: Row?
        for row in sweep where row.entry.level.id == id && row.isTarget == target { found = row }
        return try #require(found, "\(id) compiles")
    }

    /// A readable tag of a sweep row.
    static func tag(_ row: Row) -> String { row.entry.level.id + (row.isTarget ? " target" : " start") }

    /// The states of a sweep row with the entry's palette and variety.
    static func states(_ row: Row) -> States { states(row.snapshot, row.entry) }

    /// The states of `snapshot` with `entry`'s level, palette and variety.
    static func states(_ snapshot: Snapshot, _ entry: Entry) -> States {
        States(snapshot: snapshot, level: entry.level, palette: Palette(name: entry.palette),
               variety: Variety(entry: entry))
    }

    /// The part of `kind` and `index` of `snapshot`, or nil.
    static func part(_ snapshot: Snapshot, _ kind: PhotonPartKind, _ index: Int = 0) -> Part? {
        for part in snapshot.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    /// The decoded code of every vertex of `mesh`.
    static func codes(_ mesh: Mesh) -> [Int] {
        var result: [Int] = []
        result.reserveCapacity(mesh.uvs.count)
        for uv in mesh.uvs { result.append(VertexCode.code(uvx: uv.x, scale: OrchardPartCodes.scale)) }
        return result
    }

    /// The runs of a part by research D1, rebuilt from the level, the records and the detail row; nil for ground,
    /// foliage and beams.
    static func expectedRuns(_ part: Part, snapshot: Snapshot, level: Level) -> [VertexCodeRun]? {
        let detail: PhotonSceneDetail = PhotonSceneDetail.table[snapshot.detailTier]
        let sphere: Int = 4 * detail.sphereSegments * detail.sphereSegments + 1
        let edge: Int = 2 * detail.bevelSegments + 2
        let cube: Int = 6 * edge * edge - 4
        switch part.kind {
        case .ground, .foliage, .beam: return nil
        case .emitters: return labelledRuns(level.emitterHues, body: cube, sphere: sphere)
        case .fruits: return labelledRuns(level.fruitHues, body: 37, sphere: sphere)
        case .prism:
            let pinned: Bool = level.pinned.contains(part.index)
            return [VertexCodeRun(count: 18, code: 0), VertexCodeRun(count: pinned ? cube : sphere, code: 1)]
        case .flares:
            var runs: [VertexCodeRun] = []
            for record in snapshot.fruits where record.state != .dark {
                runs.append(VertexCodeRun(count: 36 * (2 * detail.crownSteps + 2), code: runs.count))
            }
            return runs
        }
    }

    /// Per hue: `body` vertices of code 2 i, then its badge outline and mark spheres of code 2 i + 1.
    static func labelledRuns(_ hues: [Int], body: Int, sphere: Int) -> [VertexCodeRun] {
        var runs: [VertexCodeRun] = []
        for i in 0..<hues.count {
            let glyph: HueGlyph = HueStep(wrapping: hues[i]).glyph
            runs.append(VertexCodeRun(count: body, code: 2 * i))
            runs.append(VertexCodeRun(count: 6 * glyphPoints[glyph.shape] + glyph.marks * sphere, code: 2 * i + 1))
        }
        return runs
    }

    /// `runs` expanded to one code per vertex.
    static func expanded(_ runs: [VertexCodeRun]) -> [Int] {
        var result: [Int] = []
        for run in runs { result += [Int](repeating: run.code, count: run.count) }
        return result
    }

    /// Whether `copy` keeps `original`'s positions, normals, indices and vertex count.
    static func sameGeometry(_ original: Mesh, _ copy: Mesh) -> Bool {
        original.positions == copy.positions && original.normals == copy.normals && original.indices == copy.indices
            && original.uvs.count == copy.uvs.count
    }

    /// `mesh` without its last vertex and without the triangles that used it.
    static func droppingLastVertex(_ mesh: Mesh) -> Mesh {
        var result: Mesh = mesh
        let kept: UInt32 = UInt32(mesh.positions.count - 1)
        result.positions.removeLast()
        result.normals.removeLast()
        result.uvs.removeLast()
        var indices: [UInt32] = []
        for t in 0..<(mesh.indices.count / 3) {
            let corner: ArraySlice<UInt32> = mesh.indices[(t * 3)..<(t * 3 + 3)]
            if corner.allSatisfy({ $0 < kept }) { indices += corner }
        }
        result.indices = indices
        return result
    }

    /// `snapshot` whose part of `kind` and `index` lost its last vertex, with that part; the records are unchanged.
    static func cut(_ snapshot: Snapshot, _ kind: PhotonPartKind, _ index: Int) throws -> (Snapshot, Part) {
        var parts: [Part] = snapshot.parts
        let at: Int = try #require(parts.firstIndex(where: { $0.kind == kind && $0.index == index }))
        let old: Part = parts[at]
        parts[at] = Part(kind: old.kind, index: old.index, role: old.role, mesh: droppingLastVertex(old.mesh),
                         records: old.records)
        let changed: Snapshot = Snapshot(
            levelFingerprint: snapshot.levelFingerprint, setting: snapshot.setting, tier: snapshot.tier,
            detailTier: snapshot.detailTier, parts: parts, beams: snapshot.beams, prisms: snapshot.prisms,
            fruits: snapshot.fruits, judgement: snapshot.judgement, vertexCount: snapshot.vertexCount,
            drawCalls: snapshot.drawCalls, boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
        return (changed, parts[at])
    }

    /// The refusal of `OrchardPartCodes.runs`, or nil when it succeeds.
    static func runsRefusal(_ part: Part, snapshot: Snapshot, level: Level) -> LookError? {
        do throws(LookError) {
            _ = try OrchardPartCodes.runs(part, snapshot: snapshot, level: level)
            return nil
        } catch {
            return error
        }
    }

    /// The certified-impossible level `r03-g17-cube` of R03-G17-01, rebuilt here: 4 emitters, 8 prisms (4 pinned),
    /// 6 fruits, 16 leaves.
    static func impossibleCube() throws(PhotonOrchardError) -> Level {
        let emitters: [[Int]] = [[1, 1, 2], [0, 3, 0], [3, 1, 0], [0, 0, 3]]
        let prisms: [[Int]] = [[1, 0, 3], [0, 1, 1], [3, 3, 0], [3, 2, 2], [0, 0, 2], [2, 0, 1], [0, 2, 2], [0, 2, 0]]
        let fruits: [[Int]] = [[1, 3, 1], [1, 2, 2], [1, 2, 1], [0, 2, 1], [2, 3, 0], [1, 0, 2]]
        let leaves: [[Int]] = [
            [3, 3, 2], [0, 2, 3], [2, 3, 3], [2, 2, 0], [0, 3, 3], [2, 1, 3], [3, 2, 0], [3, 2, 1],
            [2, 0, 0], [1, 1, 3], [3, 0, 1], [2, 2, 3], [1, 1, 1], [2, 3, 1], [2, 2, 2], [2, 0, 2],
        ]
        return try Level(id: "r03-g17-cube", size: [4, 4, 4], emitterCells: emitters, emitterDirections: [2, 4, 4, 4],
                         emitterHues: [4, 7, 6, 0], prismCells: prisms, prismShifts: [7, 11, 6, 2, 8, 10, 5, 7],
                         prismDirections: [1, 3, 5, 2, 5, 5, 0, 5], pinned: [0, 3, 5, 7], fruitCells: fruits,
                         fruitHues: [8, 1, 2, 8, 6, 5], leafCells: leaves, budget: 60, certifiedImpossible: true)
    }

    /// Problems found by a sweep check: the count and the first 20.
    struct Problems: Sendable {
        var count: Int = 0
        var first: [String] = []

        mutating func add(_ text: String) {
            count += 1
            if first.count < 20 { first.append(text) }
        }

        mutating func add(_ other: Problems) {
            count += other.count
            for text in other.first where first.count < 20 { first.append(text) }
        }
    }

    // MARK: T-R03G1705-017 — the CPU twin's classes

    /// Real knot tables for the beam cells of the grids: three knots (po-021 target), one knot and lost, one knot and
    /// arriving (po-047 start), no knot and lost (po-025 start).
    static func gridKnots() throws -> [Knots] {
        var result: [Knots] = states(try row("po-021", target: true)).beams
        result += states(try row("po-047", target: false)).beams
        result += states(try row("po-025", target: false)).beams
        return result
    }

    @Test func classesMatchTheSharedTerms() throws {
        let varieties: [Variety] = try Self.cornerVarieties()
        let tables: [Knots] = try Self.gridKnots()
        #expect(tables.count == 4, "four knot tables")
        var worst: [PartClass: Double] = [:]
        for tier in 0...3 {
            let look: OrchardLook = try Self.look(tier)
            for x in 0..<Self.gridSize {
                for y in 0..<Self.gridSize where (x + y) % 4 == tier {
                    let normal: RGB = Self.gridNormal(x, y)
                    let viewer: RGB = Self.gridView(x, y)
                    let hue: Int = (x * 5 + y / 4) % 12
                    let height: Double = Double((x * 3 + y) % 17) / 16
                    let s: Double = Double((x * 7 + y * 3) % 65) / 64
                    let beat: Int = (x * 31 + y * 17) % 480 - 120
                    let variety: Variety = varieties[(x + y / 4) % varieties.count]
                    let table: Knots = tables[(x / 2 + y) % tables.count]
                    for part in Self.surfaceClasses {
                        let got: RGB = Self.colour(part, normal: normal, toViewer: viewer, look: look,
                                                   variety: variety, hue: hue, height: height, beam: table, s: s,
                                                   beat: beat)
                        let want: RGB = Self.formula(part, normal: normal, toViewer: viewer, look: look,
                                                     variety: variety, hue: hue, height: height, beam: table, s: s,
                                                     beat: beat)
                        let error: Double = Self.difference(got, want)
                        worst[part] = max(worst[part] ?? 0, error.isNaN ? .infinity : error)
                    }
                }
            }
        }
        #expect(worst.count == 14, "fourteen surface classes")
        for part in Self.surfaceClasses {
            let error: Double = worst[part] ?? .infinity
            #expect(error <= Self.twinTolerance, "\(part): differs from its formula by \(error)")
        }
    }

    @Test func cappedClassesStayCapped() throws {
        let varieties: [Variety] = try Self.cornerVarieties()
        var highest: [PartClass: Double] = [:]
        for tier in 0...3 {
            let look: OrchardLook = try Self.look(tier)
            for x in 0..<Self.gridSize {
                for y in 0..<Self.gridSize where (x + y) % 4 == tier {
                    let normal: RGB = Self.gridNormal(x, y)
                    let viewer: RGB = Self.gridView(x, y)
                    let variety: Variety = varieties[(x + y / 4) % varieties.count]
                    let height: Double = Double((x + y * 3) % 17) / 16
                    for part in Self.surfaceClasses where Self.classCap(part) != nil {
                        let c: RGB = Self.colour(part, normal: normal, toViewer: viewer, look: look, variety: variety,
                                                 hue: (x + 5 * y) % 12, height: height)
                        highest[part] = max(highest[part] ?? 0, Self.luminance(c))
                    }
                }
            }
        }
        #expect(highest.count == 11, "eleven capped classes")
        for part in Self.surfaceClasses {
            guard let limit = Self.classCap(part) else { continue }
            let y: Double = highest[part] ?? .infinity
            #expect(y <= limit + 1e-12, "\(part): \(y) above its cap \(limit)")
            #expect(y >= limit - 1e-9, "\(part): the grid reaches the cap (\(y))")
            #expect(limit < Self.glowSoftStart, "\(part): below the soft start")
        }
        // A part facing away from the key light keeps its ambient light.
        let look: OrchardLook = try Self.look(3)
        for part in Self.surfaceClasses {
            let c: RGB = Self.colour(part, normal: -Self.key, toViewer: -Self.key, look: look, beam: .failed(hue: 0))
            #expect(Self.luminance(c) > 0, "\(part): ambient light facing away from the key")
        }
    }

    @Test func crystalLevelIsEqualForEveryHue() throws {
        let look: OrchardLook = try Self.look(0)
        let normal: RGB = Self.key
        let away: RGB = -Self.key
        let base: RGB = LitShading.base(normal: normal, toViewer: away, light: look.light)
        #expect(LitShading.specular(normal: normal, toViewer: away, light: look.light) == 0, "no specular")
        for glow in [0.8, 1.0, 1.2] {
            let variety: Variety = try Variety(fruitGlow: glow, glassSheen: 1, beamPulse: 1)
            let level: Double = look.fruitCore * glow
            #expect(abs(look.fruitLevel(variety: variety) - level) <= 1e-15)
            #expect(abs(look.crownLevel(variety: variety) - look.crownCore * glow) <= 1e-15)
            for hue in 0..<12 {
                let c: RGB = OrchardShading.crystal(hue: hue, normal: normal, toViewer: away, look: look,
                                                    variety: variety)
                let lit: RGB = Self.levelledHue(hue) * Self.lampAlbedo * base
                let emitted: Double = Self.luminance(c - lit)
                #expect(abs(emitted - level) <= 1e-9, "hue \(hue) at fruitGlow \(glow): emits \(emitted)")
                #expect(Self.luminance(c) <= 0.991054 + Self.printed, "hue \(hue): \(Self.luminance(c)) below 1")
                let ripe: RGB = Self.colour(.crystalRipe, normal: normal, toViewer: away, look: look,
                                            variety: variety, hue: hue)
                #expect(ripe == c, "crystal(hue:) is the crystalRipe class")
                let blaze: RGB = Self.colour(.crownBlaze, normal: normal, toViewer: away, look: look,
                                             variety: variety, hue: hue)
                let held: RGB = Self.colour(.crownHeld, normal: normal, toViewer: away, look: look, variety: variety,
                                            hue: hue)
                #expect(blaze == OrchardShading.crown(hue: hue, normal: normal, toViewer: away, look: look,
                                                      variety: variety, solved: true))
                #expect(held == OrchardShading.crown(hue: hue, normal: normal, toViewer: away, look: look,
                                                     variety: variety, solved: false))
                if glow == 1 { print("PROBE crystal-level \(hue) \(emitted)") }
            }
        }
    }

    /// The least and the greatest mean luminance of a class over `normals`, over the hues it reads.
    static func means(_ part: PartClass, normals: [RGB], look: OrchardLook) -> (low: Double, high: Double) {
        var low: Double = .infinity
        var high: Double = 0
        for hue in 0..<12 {
            var sum: Double = 0
            for normal in normals {
                sum += luminance(colour(part, normal: normal, toViewer: authoredView, look: look, hue: hue,
                                        beam: arriving(hue: hue)))
            }
            low = min(low, sum / Double(normals.count))
            high = max(high, sum / Double(normals.count))
        }
        return (low, high)
    }

    /// The table of a beam of `hue` that arrives without a bend.
    static func arriving(hue: Int) -> Knots {
        Knots(knots: [], beam: SIMD4<Double>(Double(hue), 0, 0, 1))
    }

    /// The mean luminance over `normals` of a prism body blended over the ground's visible top (+y).
    static func bodyOverGround(_ part: PartClass, normals: [RGB], look: OrchardLook) -> Double {
        let up: RGB = colour(.ground, normal: RGB(0, 1, 0), toViewer: -key, look: look)
        var sum: Double = 0
        for normal in normals {
            for step in 0...4 {
                let body: RGB = colour(part, normal: normal, toViewer: authoredView, look: look,
                                       height: Double(step) / 4)
                sum += shown(over(encoded(body), OrchardShading.opacity(part, look: look), encoded(up)))
            }
        }
        return sum / Double(normals.count * 5)
    }

    @Test func classOrderOverFixedNormals() throws {
        let look: OrchardLook = try Self.stillLook()
        let normals: [RGB] = Self.facingNormals(Self.authoredView)
        #expect(normals.count == 64)
        var means: [PartClass: (low: Double, high: Double)] = [:]
        for part in Self.surfaceClasses {
            let mean: (low: Double, high: Double) = Self.means(part, normals: normals, look: look)
            means[part] = mean
            #expect(mean.high < 1, "\(part): mean \(mean.high) below 1")
            print("PROBE class-mean \(part) \(mean.low) \(mean.high)")
        }
        let lit: Double = try #require(means[.prismLit]).high
        let dark: Double = try #require(means[.prismDark]).high
        for part in [PartClass.crystalRipe, .crownBlaze, .beam] {
            let low: Double = try #require(means[part]).low
            #expect(low > lit && low > dark, "\(part) \(low) above the prism bodies \(lit), \(dark)")
        }
        let ground: Double = try #require(means[.ground]).high
        let foliage: Double = try #require(means[.foliage]).high
        let litOver: Double = Self.bodyOverGround(.prismLit, normals: normals, look: look)
        let darkOver: Double = Self.bodyOverGround(.prismDark, normals: normals, look: look)
        print("PROBE class-mean over-ground \(litOver) \(darkOver)")
        #expect(litOver > ground && darkOver > ground, "bodies over the ground above the ground")
        #expect(litOver > foliage, "entered bodies above the foliage")
        for palette in Palette.allCases {
            let centre: Double = Self.luminance(look.backdrop(palette).inner)
            #expect(litOver > centre && darkOver > centre, "\(palette): bodies above the backdrop centre")
            for part in Self.surfaceClasses where part != .ground {
                let low: Double = try #require(means[part]).low
                #expect(low > centre, "\(part) \(low) above the centre of \(palette) \(centre)")
            }
        }
    }

    @Test func zeroVectorsGiveNoNaN() throws {
        let unit: RGB = RGB(0, 0, 1)
        let normals: [RGB] = [.zero, unit, .zero]
        let viewers: [RGB] = [unit, .zero, .zero]
        for tier in 0...3 {
            let look: OrchardLook = try Self.look(tier)
            for part in Self.surfaceClasses {
                for k in 0..<3 {
                    let c: RGB = Self.colour(part, normal: normals[k], toViewer: viewers[k], look: look, hue: 7,
                                             height: 0.3, beam: .failed(hue: 7), s: 0.4, beat: 77)
                    #expect(LightPlane.isFinite(c), "tier \(tier) \(part) case \(k): \(c)")
                    #expect(LightPlane.inUnitRange(Self.encoded(c)), "tier \(tier) \(part) case \(k): encoded")
                }
            }
        }
    }

    @Test func backdropsStayDark() throws {
        for tier in 0...3 {
            let look: OrchardLook = try Self.look(tier)
            #expect(look.backdrops.count == 5)
            for palette in Palette.allCases {
                let gradient: RadialGradient = look.backdrop(palette)
                #expect(gradient == look.backdrops[palette.index], "\(palette): the palette's own backdrop")
                var previous: Double = .infinity
                for step in 0..<65 {
                    let q: Double = Double(step) / 64 * 1.5
                    let c: RGB = OrchardShading.backdrop(q: q, palette: palette, look: look)
                    #expect(c == gradient.color(at: q), "\(palette) q \(q): the shared gradient")
                    #expect(max(c.x, c.y, c.z) <= 0.05, "\(palette) q \(q): channels \(c)")
                    let y: Double = Self.luminance(c)
                    #expect(y < 0.05 && y <= previous, "\(palette) q \(q): dark, brightest at the centre")
                    previous = y
                }
            }
        }
    }

    // MARK: T-R03G1705-021 — knots and glass

    /// The knot problems of one snapshot at its own detail row, with its beams, elbows and hue mismatches.
    struct KnotTally: Sendable {
        var beams: Int = 0
        var elbows: Int = 0
        var most: Int = 0
        var fruitEnds: Int = 0
        var legMismatches: Int = 0
        var endMismatches: Int = 0
        var problems: Problems = Problems()

        mutating func add(_ other: KnotTally) {
            beams += other.beams
            elbows += other.elbows
            most = max(most, other.most)
            fruitEnds += other.fruitEnds
            legMismatches += other.legMismatches
            endMismatches += other.endMismatches
            problems.add(other.problems)
        }
    }

    /// The chord-length fractions of a beam's path points (research D4), from the compiler's own points.
    static func arcFractions(_ row: Row, beam: Int) throws -> [Double] {
        let level: Level = row.entry.level
        let setting: PhotonSetting = row.snapshot.setting
        let detail: PhotonSceneDetail = PhotonSceneDetail.table[row.snapshot.detailTier]
        let chain: PhotonDrawnChain = try PhotonOrchardSceneCompiler.drawnChain(level, setting, beam: beam)
        let points: [Vec3] = PhotonOrchardSceneCompiler.tubePoints(level, setting, chain: chain, detail: detail)
        var lengths: [Double] = [0]
        for i in 1..<max(points.count, 1) {
            let step: RGB = simd(points[i]) - simd(points[i - 1])
            lengths.append(lengths[i - 1] + (step * step).sum().squareRoot())
        }
        let total: Double = lengths[lengths.count - 1]
        var result: [Double] = []
        for length in lengths { result.append(length / total) }
        return result
    }

    /// Checks every knot table of `row` against the field, the records and the path points.
    static func knotTally(_ row: Row) throws -> KnotTally {
        var tally: KnotTally = KnotTally()
        let level: Level = row.entry.level
        let snapshot: Snapshot = row.snapshot
        let detail: PhotonSceneDetail = PhotonSceneDetail.table[snapshot.detailTier]
        for record in snapshot.beams {
            let e: Int = record.emitter
            let name: String = "\(tag(row)) row \(snapshot.detailTier) beam \(e)"
            let table: Knots = try Knots(index: e, snapshot: snapshot, level: level)
            let trace: BeamReadout = PhotonOrchardField.trace(level, snapshot.setting, emitter: e)
            let fractions: [Double] = try arcFractions(row, beam: e)
            let bends: Int = record.bends.count
            tally.beams += 1
            tally.elbows += bends
            tally.most = max(tally.most, table.knots.count)
            let vertices: Int = part(snapshot, .beam, e)?.mesh.positions.count ?? 0
            let points: Int = 2 + bends * (detail.elbowSamples + 1)
            if vertices != (points + 2) * (detail.tubeSides + 1) { tally.problems.add("\(name): \(vertices) vertices") }
            guard table.knots.count == bends, fractions.count == points else {
                tally.problems.add("\(name): \(table.knots.count) knots, \(fractions.count) points for \(bends) bends")
                continue
            }
            var step: Int = level.emitterHues[e]
            var last: Double = 0
            for j in 0..<bends {
                let knot: SIMD4<Double> = table.knots[j]
                let first: Int = 1 + j * (detail.elbowSamples + 1)
                let shift: Int = level.prismShifts[record.bends[j]]
                let entering: Double = abs(knot.x - fractions[first])
                let leaving: Double = abs(knot.y - fractions[first + detail.elbowSamples])
                if entering > 1e-9 || leaving > 1e-9 {
                    tally.problems.add("\(name) knot \(j): \(knot) is not the elbow's first and last ring")
                }
                if knot.z != Double(step) || knot.w != Double(shift) {
                    tally.problems.add("\(name) knot \(j): \(knot) for step \(step) and shift \(shift)")
                }
                if !(knot.x < knot.y && last < knot.x) { tally.problems.add("\(name) knot \(j): order \(knot)") }
                step += shift
                last = knot.y
                let next: Double = j + 1 < bends ? table.knots[j + 1].x : 1
                let shown: Double = table.step(at: (last + next) / 2)
                if shown != Double(step) || step % 12 != trace.hues[j].rawValue { tally.legMismatches += 1 }
            }
            let arrives: Double = record.end.isLost ? 0 : 1
            let want: SIMD4<Double> = SIMD4<Double>(Double(level.emitterHues[e]), Double(bends), last, arrives)
            if table.beam != want || !(last < 1) { tally.problems.add("\(name): beam \(table.beam) ≠ \(want)") }
            if !record.end.isLost {
                tally.fruitEnds += 1
                let end: RGB = HueWheel.z12.linear(step: table.step(at: 1))
                let hue: RGB = HueWheel.z12.linear(wrapping: record.finalHue)
                if step % 12 != record.finalHue || difference(end, hue) > endTolerance { tally.endMismatches += 1 }
            }
        }
        return tally
    }

    @Test func knotsMatchTheFieldHues() throws {
        #expect(Self.sweep.count == 200, "200 scenes compile")
        var tally: KnotTally = KnotTally()
        for row in Self.sweep { tally.add(try Self.knotTally(row)) }
        print("PROBE knots \(tally.beams) \(tally.elbows) \(tally.legMismatches) \(tally.endMismatches)")
        #expect(tally.beams == 326 && tally.elbows == 438, "\(tally.beams) beams, \(tally.elbows) elbows")
        #expect(tally.legMismatches == 0 && tally.endMismatches == 0, "every leg and fruit end has the field's hue")
        #expect(tally.fruitEnds == 174, "\(tally.fruitEnds) beams end at a fruit")
        #expect(tally.most == 3, "at most three knots in the curriculum")
        #expect(tally.problems.count == 0, "\(tally.problems.count): \(tally.problems.first)")
    }

    @Test func knotsAreOrderedOnEveryRow() throws {
        for tier in 1...3 {
            let rows: [Row] = Self.buildSweep(tier: tier)
            #expect(rows.count == 200, "200 scenes compile at row \(tier)")
            var tally: KnotTally = KnotTally()
            for row in rows {
                #expect(row.snapshot.detailTier == tier, "\(Self.tag(row)): no budget fallback")
                tally.add(try Self.knotTally(row))
            }
            #expect(tally.beams == 326 && tally.elbows == 438, "row \(tier)")
            #expect(tally.legMismatches == 0 && tally.endMismatches == 0, "row \(tier)")
            #expect(tally.problems.count == 0, "row \(tier): \(tally.problems.count): \(tally.problems.first)")
        }
        // Row 0 is checked by the same tally in `knotsMatchTheFieldHues`.
    }

    @Test func sweepIsForwardAndContinuous() throws {
        var shifts: [Int] = [Int](repeating: 0, count: 12)
        for row in Self.sweep {
            for table in Self.states(row).beams {
                for knot in table.knots {
                    let name: String = "\(Self.tag(row)) \(knot)"
                    shifts[Int(knot.w)] += 1
                    let before: RGB = HueWheel.z12.linear(step: knot.z)
                    let after: RGB = HueWheel.z12.linear(step: knot.z + knot.w)
                    let entering: RGB = OrchardShading.hue(step: table.step(at: knot.x))
                    let leaving: RGB = OrchardShading.hue(step: table.step(at: knot.y))
                    #expect(Self.difference(entering, before) <= Self.endTolerance, "\(name): at s_in")
                    #expect(Self.difference(leaving, after) <= Self.endTolerance, "\(name): at s_out")
                    var previous: Double = knot.z
                    for k in 1..<16 {
                        let t: Double = Double(k) / 16
                        let step: Double = table.step(at: knot.x + (knot.y - knot.x) * t)
                        #expect(abs(step - (knot.z + knot.w * t)) <= 1e-9, "\(name): step \(step) at \(t)")
                        #expect(knot.w == 0 ? step == knot.z : step > previous, "\(name): forward")
                        previous = step
                    }
                }
            }
        }
        #expect(shifts == [68, 43, 35, 44, 27, 34, 29, 37, 36, 19, 31, 35], "shifts at the 438 elbows")
        // δ = 11 runs eleven steps forward, not one step back.
        let long: Knots = Knots(knots: [SIMD4<Double>(0.25, 0.75, 5, 11)], beam: SIMD4<Double>(5, 1, 0.75, 1))
        #expect(long.step(at: 0.25) == 5 && long.step(at: 0.5) == 10.5 && long.step(at: 0.75) == 16)
        // A zero-length interval takes the outgoing hue, without a division by zero.
        let flat: Knots = Knots(knots: [SIMD4<Double>(0.5, 0.5, 5, 3)], beam: SIMD4<Double>(5, 1, 0.5, 1))
        #expect(flat.step(at: 0.4) == 5 && flat.step(at: 0.5) == 8 && flat.step(at: 0.6) == 8)
    }

    @Test func beamCapsReadTheArcEnds() throws {
        var problems: Problems = Problems()
        var beams: Int = 0
        for row in Self.sweep {
            let detail: PhotonSceneDetail = PhotonSceneDetail.table[row.snapshot.detailTier]
            let width: Int = detail.tubeSides + 1
            for part in row.snapshot.parts where part.kind == .beam {
                let name: String = "\(Self.tag(row)) beam \(part.index)"
                let coded: (mesh: Mesh, reason: LookError?) = OrchardPartCodes.coded(part, snapshot: row.snapshot,
                                                                                    level: row.entry.level)
                beams += 1
                if coded.reason != nil || !Self.sameGeometry(part.mesh, coded.mesh) { problems.add("\(name): copy") }
                let count: Int = coded.mesh.uvs.count
                for v in 0..<count {
                    let y: Double = coded.mesh.uvs[v].y
                    let want: Double = v < count - 2 * width ? part.mesh.uvs[v].y : (v < count - width ? 0 : 1)
                    if y != want { problems.add("\(name) vertex \(v): uv.y \(y) ≠ \(want)") }
                }
            }
        }
        #expect(beams == 326)
        #expect(problems.count == 0, "\(problems.count): \(problems.first)")
    }

    /// The outward normals of a prism body's five faces (research D15): top, bottom and the three sides.
    static func bodyFaces() -> [RGB] {
        var result: [RGB] = [RGB(0, 1, 0), RGB(0, -1, 0)]
        for degrees in [150.0, 30.0, 270.0] {
            let a: Double = degrees * Double.pi / 180
            result.append(RGB(cos(a), 0, -sin(a)))
        }
        return result
    }

    /// The encoded body colours of `part` at the authored view: every visible face, five film heights on the sides,
    /// every tier's look with glassSheen 0.85, 1 and 1.15.
    static func bodySamples(_ part: PartClass) throws -> [RGB] {
        var result: [RGB] = []
        for tier in 0...3 {
            let look: OrchardLook = try look(tier)
            for sheen in [0.85, 1.0, 1.15] {
                let variety: Variety = try Variety(fruitGlow: 1, glassSheen: sheen, beamPulse: 1)
                for face in bodyFaces() where (face * authoredView).sum() > 0.02 {
                    for step in 0...4 where face.y == 0 || step == 4 {
                        result.append(encoded(colour(part, normal: face, toViewer: authoredView, look: look,
                                                     variety: variety, height: Double(step) / 4)))
                    }
                }
            }
        }
        return result
    }

    /// The encoded colour of a lamp (`albedo` 0.15) of `hue` and emitted `core` lit from above, without specular.
    static func lampFromAbove(_ hue: RGB, core: Double, look: OrchardLook) -> RGB {
        let base: RGB = LitShading.base(normal: RGB(0, 1, 0), toViewer: -key, light: look.light)
        return encoded(lamp(hue, lampAlbedo, core, base, .zero))
    }

    /// The encoded matte ground or foliage lit from above, without specular.
    static func matteFromAbove(_ part: PartClass, look: OrchardLook) -> RGB {
        encoded(colour(part, normal: RGB(0, 1, 0), toViewer: -key, look: look))
    }

    /// The backgrounds that must not glow (research D15): ground, leaf, black, the five backdrop centres, the capped
    /// warn class, and per hue a dark crystal and a held crown at the cap.
    static func quietBackgrounds(_ look: OrchardLook) -> [RGB] {
        var result: [RGB] = [matteFromAbove(.ground, look: look), matteFromAbove(.foliage, look: look), .zero]
        for palette in Palette.allCases { result.append(encoded(look.backdrop(palette).inner)) }
        result.append(encoded(colour(.warn, normal: key, toViewer: key, look: look)))
        for hue in 0..<12 {
            result.append(encoded(colour(.crystalDark, normal: RGB(0, 1, 0), toViewer: -key, look: look, hue: hue)))
            result.append(encoded(colour(.crownHeld, normal: key, toViewer: -key, look: look, hue: hue)))
        }
        return result
    }

    @Test func glassKeepsTheElbowVisible() throws {
        let look: OrchardLook = try Self.look(0)
        let alpha: Double = OrchardShading.opacity(.prismLit, look: look)
        #expect(alpha == look.prismAlpha && OrchardShading.opacity(.prismDark, look: look) == alpha)
        for part in Self.surfaceClasses where part != .prismLit && part != .prismDark {
            #expect(OrchardShading.opacity(part, look: look) == 1, "\(part): opaque")
        }
        let lit: [RGB] = try Self.bodySamples(.prismLit)
        let dark: [RGB] = try Self.bodySamples(.prismDark)
        var grounds: [RGB] = [Self.matteFromAbove(.ground, look: look)]
        for palette in Palette.allCases { grounds.append(Self.encoded(look.backdrop(palette).inner)) }
        var beams: [RGB] = []
        var troughs: [RGB] = []
        for hue in 0..<12 {
            let h: RGB = HueWheel.z12.linear(step: Double(hue))
            beams.append(Self.lampFromAbove(h, core: look.beamCore, look: look))
            troughs.append(Self.lampFromAbove(h, core: look.beamCore * 0.65, look: look))
        }
        let quiet: [RGB] = Self.quietBackgrounds(look)
        var elbow: Double = .infinity
        var trough: Double = .infinity
        var one: Double = .infinity
        var two: Double = .infinity
        var quietest: Double = 0
        for body in lit {
            var alone: Double = 0
            for ground in grounds { alone = max(alone, Self.shown(Self.over(body, alpha, ground))) }
            for hue in 0..<12 {
                let seen: RGB = Self.over(body, alpha, beams[hue])
                elbow = min(elbow, Self.shown(seen) / alone)
                trough = min(trough, Self.shown(Self.over(body, alpha, troughs[hue])) / alone)
                one = min(one, Self.perceptualDistance(seen, Self.over(body, alpha, beams[(hue + 1) % 12])))
                two = min(two, Self.perceptualDistance(seen, Self.over(body, alpha, beams[(hue + 2) % 12])))
            }
            for behind in quiet { quietest = max(quietest, Self.shown(Self.over(body, alpha, behind))) }
        }
        var entered: Double = .infinity
        for ground in grounds {
            var sum: Double = 0
            for k in 0..<lit.count {
                sum += Self.shown(Self.over(lit[k], alpha, ground)) / Self.shown(Self.over(dark[k], alpha, ground))
            }
            entered = min(entered, sum / Double(lit.count))
        }
        print("PROBE glass \(elbow) \(trough) \(one) \(two) \(entered) \(quietest)")
        #expect(elbow >= 2.5, "elbow over body \(elbow) (model 3.823992)")
        #expect(trough > 1, "the elbow stays brighter at the trough: \(trough) (model 2.918659)")
        #expect(one >= 0.015, "one hue step \(one) (model 0.019979)")
        #expect(two >= 0.030, "two hue steps \(two) (model 0.040826)")
        #expect(entered >= 1.25, "entered over not entered \(entered) (model 1.409363)")
        #expect(quietest < Self.glowSoftStart, "brightest over a quiet background \(quietest) (model 0.224166)")
    }

    @Test func compositeAddsNoLight() throws {
        let look: OrchardLook = try Self.look(0)
        let hue: RGB = HueWheel.z12.linear(step: 0)
        var behind: [RGB] = [.zero, Self.matteFromAbove(.ground, look: look), Self.matteFromAbove(.foliage, look: look)]
        behind.append(Self.encoded(look.backdrop(.prism).inner))
        behind.append(Self.encoded(Self.colour(.warn, normal: Self.key, toViewer: Self.key, look: look)))
        behind.append(Self.lampFromAbove(hue, core: look.beamCore, look: look))
        behind.append(Self.lampFromAbove(Self.levelledHue(0), core: look.fruitCore, look: look))
        behind.append(RGB(repeating: 1))
        #expect(behind.count == 8, "eight backgrounds")
        for part in [PartClass.prismLit, .prismDark] {
            for body in try Self.bodySamples(part) {
                for k in 0..<behind.count {
                    let once: RGB = Self.over(body, look.prismAlpha, behind[k])
                    let twice: RGB = Self.over(body, look.prismAlpha, once)
                    let limit: Double = max(Self.shown(body), Self.shown(behind[k])) + 1e-12
                    #expect(Self.shown(once) <= limit, "\(part) over background \(k)")
                    #expect(Self.shown(twice) <= limit, "\(part) twice over background \(k)")
                }
            }
        }
    }

    @Test func filmHeightSpansTheBody() throws {
        #expect(OrchardShading.bodyHeight == 0.50)
        for id in Self.stillIDs {
            let row: Row = try Self.row(id, target: true)
            let states: States = Self.states(row)
            for part in row.snapshot.parts where part.kind == .prism {
                let centre: Double = states.prisms[part.index].w
                var feet: Int = 0
                var tops: Int = 0
                for v in 0..<18 {
                    let h: Double = OrchardShading.filmHeight(y: part.mesh.positions[v].y, centreY: centre)
                    if abs(h) <= 1e-12 { feet += 1 }
                    if abs(h - 1) <= 1e-12 { tops += 1 }
                }
                #expect(feet == 9 && tops == 9, "\(id) prism \(part.index): \(feet) at the foot, \(tops) at the top")
                #expect(abs(OrchardShading.filmHeight(y: centre, centreY: centre) - 0.5) <= 1e-12)
                #expect(OrchardShading.filmHeight(y: centre - 1, centreY: centre) == 0, "clamped below")
                #expect(OrchardShading.filmHeight(y: centre + 1, centreY: centre) == 1, "clamped above")
            }
        }
    }

    @Test func bodyOrderIsFarToNear() throws {
        var changed: Int = 0
        for id in Self.stillIDs {
            let row: Row = try Self.row(id, target: true)
            let level: Level = row.entry.level
            let middle: RGB = Self.simd(row.snapshot.boundsCentre)
            var orders: [[Int]] = []
            for side in [8.0, -8.0] {
                let eye: RGB = middle + Self.authoredView * side
                let order: [Int] = OrchardPartCodes.bodyOrder(snapshot: row.snapshot, level: level,
                                                              eye: Vec3(eye.x, eye.y, eye.z))
                #expect(order.sorted() == Array(0..<level.prismCells.count), "\(id): every prism once")
                var previous: (distance: Double, index: Int) = (.infinity, -1)
                for index in order {
                    let cell: GridPoint = row.snapshot.prisms[index].cell
                    let away: RGB = Self.simd(PhotonOrchardSceneCompiler.cellCentre(level, cell)) - eye
                    let distance: Double = (away * away).sum()
                    let tie: Bool = distance == previous.distance && index > previous.index
                    #expect(distance < previous.distance || tie, "\(id): prism \(index) is not nearer")
                    previous = (distance, index)
                }
                orders.append(order)
            }
            if orders[0] != orders[1] { changed += 1 }
        }
        #expect(changed >= 4, "the order follows the eye wherever there are two prisms or more")
    }

    @Test func splitPrismKeepsEveryTriangle() throws {
        for id in Self.stillIDs {
            let row: Row = try Self.row(id, target: true)
            for part in row.snapshot.parts where part.kind == .prism {
                let coded: (mesh: Mesh, reason: LookError?) = OrchardPartCodes.coded(part, snapshot: row.snapshot,
                                                                                    level: row.entry.level)
                #expect(coded.reason == nil)
                let split: (body: Mesh, pointer: Mesh?) = OrchardPartCodes.splitPrism(coded.mesh, coded: true)
                let pointer: Mesh = try #require(split.pointer, "\(id) prism \(part.index): a pointer")
                #expect(split.body.indices + pointer.indices == part.mesh.indices, "every triangle once, in order")
                #expect(split.body.indices.allSatisfy { $0 < 18 }, "the body uses vertices 0 … 17")
                #expect(pointer.indices.allSatisfy { $0 >= 18 }, "the pointer uses the rest")
                #expect(!split.body.indices.isEmpty && !pointer.indices.isEmpty)
                #expect(split.body.positions == part.mesh.positions && pointer.positions == part.mesh.positions)
                #expect(split.body.uvs == coded.mesh.uvs && pointer.uvs == coded.mesh.uvs)
                let whole: (body: Mesh, pointer: Mesh?) = OrchardPartCodes.splitPrism(part.mesh, coded: false)
                #expect(whole.pointer == nil && whole.body == part.mesh, "an uncoded part is all body")
            }
        }
    }

    @Test func theSweepStaysInsideElbows() throws {
        let table: Knots = Self.states(try Self.row("po-021", target: true)).beams[0]
        let model: [SIMD4<Double>] = [
            SIMD4<Double>(0.270669, 0.364666, 11, 10), SIMD4<Double>(0.442000, 0.535996, 21, 7),
            SIMD4<Double>(0.613330, 0.729331, 28, 1),
        ]
        #expect(table.knots.count == 3)
        guard table.knots.count == 3 else { return }
        for j in 0..<3 {
            let error: SIMD4<Double> = table.knots[j] - model[j]
            #expect(abs(error.x) <= Self.printed && abs(error.y) <= Self.printed, "knot \(j): \(table.knots[j])")
            #expect(error.z == 0 && error.w == 0, "knot \(j): \(table.knots[j])")
        }
        let hues: [Int] = [11, 9, 4, 5]
        let starts: [Double] = [0, table.knots[0].y, table.knots[1].y, table.knots[2].y]
        let ends: [Double] = [table.knots[0].x, table.knots[1].x, table.knots[2].x, 1]
        for leg in 0..<4 {
            let want: RGB = HueWheel.z12.linear(step: Double(hues[leg]))
            for k in 0...8 {
                let s: Double = starts[leg] + (ends[leg] - starts[leg]) * Double(k) / 8
                let got: RGB = OrchardShading.hue(step: table.step(at: s))
                #expect(Self.difference(got, want) <= Self.endTolerance, "leg \(leg) at \(s) keeps hue \(hues[leg])")
            }
        }
    }

    // MARK: T-R03G1705-025 — codes and states

    @Test func codesCoverEveryVertex() throws {
        #expect(OrchardPartCodes.scale == 16)
        var problems: Problems = Problems()
        var vertices: Int = 0
        var largest: [PhotonPartKind: Int] = [:]
        for row in Self.sweep {
            let level: Level = row.entry.level
            for part in row.snapshot.parts {
                let name: String = "\(Self.tag(row)) \(part.kind.rawValue) \(part.index)"
                let runs: [VertexCodeRun]? = try OrchardPartCodes.runs(part, snapshot: row.snapshot, level: level)
                let expected: [VertexCodeRun]? = Self.expectedRuns(part, snapshot: row.snapshot, level: level)
                let copy: (mesh: Mesh, reason: LookError?) = OrchardPartCodes.coded(part, snapshot: row.snapshot,
                                                                                   level: level)
                if copy.reason != nil { problems.add("\(name): \(String(describing: copy.reason))") }
                guard let expected else {
                    if runs != nil { problems.add("\(name): has runs") }
                    if part.kind != .beam && copy.mesh != part.mesh { problems.add("\(name): not as compiled") }
                    continue
                }
                let want: [Int] = Self.expanded(expected)
                if Self.expanded(runs ?? []) != want { problems.add("\(name): runs") }
                if !Self.sameGeometry(part.mesh, copy.mesh) { problems.add("\(name): geometry changed") }
                let codes: [Int] = Self.codes(copy.mesh)
                if codes != want { problems.add("\(name): decoded codes") }
                vertices += codes.count
                largest[part.kind] = max(largest[part.kind] ?? 0, codes.max() ?? 0)
            }
        }
        print("PROBE codes \(Self.sweep.count) \(vertices) \(problems.count)")
        #expect(Self.sweep.count == 200 && vertices == 579_504, "\(vertices) coded vertices")
        #expect(problems.count == 0, "\(problems.count): \(problems.first)")
        #expect(largest == [.emitters: 5, .fruits: 5, .prism: 1, .flares: 2], "largest codes \(largest)")
        let rulesMaximum: Int = max(2 * Level.maxEmitters - 1, 2 * Level.maxFruits - 1)
        #expect(rulesMaximum == 11 && rulesMaximum < OrchardPartCodes.scale, "the rules maximum fits the scale")
    }

    /// The class counts of one scene in ``classNames`` order, read through `OrchardShading.partClass`.
    static func classCounts(_ row: Row, _ states: States) -> [Int] {
        var counts: [Int] = [Int](repeating: 0, count: classNames.count)
        func add(_ name: String) {
            if let at = classNames.firstIndex(of: name) { counts[at] += 1 }
        }
        func single(_ kind: PhotonPartKind, _ index: Int, _ code: Int) -> String {
            String(describing: OrchardShading.partClass(kind: kind, index: index, code: code, states: states))
        }
        for part in row.snapshot.parts {
            switch part.kind {
            case .ground, .foliage: add(single(part.kind, 0, 0))
            case .emitters:
                for code in 0..<(2 * states.emitters.count) { add(single(.emitters, 0, code)) }
            case .prism:
                add(single(.prism, part.index, 0))
                add(single(.prism, part.index, 1))
            case .fruits:
                for code in 0..<(2 * states.fruits.count) {
                    let name: String = single(.fruits, 0, code)
                    add(name == "warn" ? "crystalWarn" : name)
                }
            case .flares:
                for code in 0..<states.crowns.count {
                    let name: String = single(.flares, 0, code)
                    add(name == "warn" ? "crownWarn" : name)
                }
            case .beam:
                if single(.beam, part.index, 0) == "beam" {
                    add(states.beams[part.index].beam.w == 1 ? "beamArrives" : "beamLost")
                }
            }
        }
        if states.solved { add("solved") }
        return counts
    }

    /// The first difference between `states` and the records of `row`, or nil.
    static func stateProblem(_ row: Row, _ states: States) -> String? {
        let level: Level = row.entry.level
        let snapshot: Snapshot = row.snapshot
        var fruits: [SIMD2<Double>] = []
        var crowns: [SIMD2<Double>] = []
        for record in snapshot.fruits {
            let code: Double = record.state == .ripe ? 0 : (record.state == .dark ? 1 : 2)
            fruits.append(SIMD2<Double>(Double(record.target), code))
            if record.state != .dark { crowns.append(SIMD2<Double>(Double(record.target), code)) }
        }
        var prisms: [SIMD4<Double>] = []
        for record in snapshot.prisms {
            let y: Double = PhotonOrchardSceneCompiler.cellCentre(level, record.cell).y
            prisms.append(SIMD4<Double>(record.entries > 0 ? 1 : 0, record.pinned ? 1 : 0, Double(record.shift), y))
        }
        if states.emitters != level.emitterHues.map(Double.init) { return "emitters \(states.emitters)" }
        if states.fruits != fruits { return "fruits \(states.fruits)" }
        if states.crowns != crowns { return "crowns \(states.crowns)" }
        if states.prisms != prisms { return "prisms \(states.prisms)" }
        if states.beams.count != snapshot.beams.count { return "\(states.beams.count) beams" }
        for record in snapshot.beams where (states.beams[record.emitter].beam.w == 1) == record.end.isLost {
            return "beam \(record.emitter) end"
        }
        let counts: SIMD4<Double> = SIMD4<Double>(Double(level.emitterHues.count), Double(fruits.count),
                                                  Double(crowns.count), Double(prisms.count))
        if states.counts != counts { return "counts \(states.counts)" }
        if states.solved != (snapshot.judgement == "solved") { return "solved \(states.solved)" }
        if states.knotReason != nil { return "knots \(String(describing: states.knotReason))" }
        if states.palette.rawValue != row.entry.palette { return "palette \(states.palette)" }
        if states.variety != Variety(entry: row.entry) { return "variety" }
        return nil
    }

    @Test func statesEqualTheRecords() throws {
        #expect(Self.sweep.count == 200)
        var problems: Problems = Problems()
        var counts: [[Int]] = [[Int]](repeating: [Int](repeating: 0, count: Self.classNames.count), count: 2)
        for row in Self.sweep {
            let states: States = Self.states(row)
            if let problem = Self.stateProblem(row, states) { problems.add("\(Self.tag(row)): \(problem)") }
            let scene: [Int] = Self.classCounts(row, states)
            for k in 0..<scene.count { counts[row.isTarget ? 1 : 0][k] += scene[k] }
        }
        for which in 0..<2 {
            let setting: String = which == 0 ? "start" : "target"
            for k in 0..<Self.classNames.count {
                print("PROBE classes \(setting) \(Self.classNames[k]) \(counts[which][k])")
            }
        }
        #expect(problems.count == 0, "\(problems.count): \(problems.first)")
        #expect(counts[0] == Self.startCounts, "start classes \(counts[0])")
        #expect(counts[1] == Self.targetCounts, "target classes \(counts[1])")
    }

    @Test func uploadsArePaddedToTheRulesMaxima() throws {
        for row in Self.sweep {
            let states: States = Self.states(row)
            let uploads: [String: [Float]] = states.uploads
            var emitters: [Float] = []
            for hue in states.emitters { emitters.append(Float(hue)) }
            var fruits: [Float] = []
            for fruit in states.fruits { fruits += [Float(fruit.x), Float(fruit.y)] }
            var crowns: [Float] = []
            for crown in states.crowns { crowns += [Float(crown.x), Float(crown.y)] }
            var prisms: [Float] = []
            for p in states.prisms { prisms += [Float(p.x), Float(p.y), Float(p.z), Float(p.w)] }
            var beams: [Float] = []
            for table in states.beams { for k in 0..<4 { beams.append(Float(table.beam[k])) } }
            let names: [String] = ["u_emitters", "u_fruits", "u_crowns", "u_prism", "u_beam"]
            let values: [[Float]] = [emitters, fruits, crowns, prisms, beams]
            let sizes: [Int] = [4, 12, 12, 32, 16]
            for k in 0..<names.count {
                let padding: [Float] = [Float](repeating: 0, count: sizes[k] - values[k].count)
                #expect(uploads[names[k]] == values[k] + padding, "\(Self.tag(row)) \(names[k])")
            }
            let knots: [Float] = uploads["u_knots"] ?? []
            #expect(knots.count == 128, "\(Self.tag(row)): 4 beams of 8 knots")
            guard knots.count == 128 else { continue }
            for e in 0..<4 {
                for j in 0..<8 {
                    let table: [SIMD4<Double>] = e < states.beams.count ? states.beams[e].knots : []
                    let want: SIMD4<Double> = j < table.count ? table[j] : .zero
                    for k in 0..<4 where knots[32 * e + 4 * j + k] != Float(want[k]) {
                        Issue.record("\(Self.tag(row)) beam \(e) knot \(j) component \(k)")
                    }
                }
            }
        }
    }

    @Test func lostBeamsFadeAndAreCapped() throws {
        let look: OrchardLook = try Self.look(0)
        let tail: Double = look.tailLevel
        #expect(tail == 0.25)
        var lost: Int = 0
        var arriving: Int = 0
        for row in Self.sweep {
            for table in Self.states(row).beams {
                let last: Double = table.beam.z
                let middle: Double = (last + 1) / 2
                let name: String = "\(Self.tag(row)) \(table.beam)"
                if table.beam.w == 1 {
                    arriving += 1
                    #expect(table.fade(at: 1, tailLevel: tail) == 1 && !table.capped(at: 1), "\(name): full to its end")
                    continue
                }
                lost += 1
                #expect(table.fade(at: 0, tailLevel: tail) == 1, "\(name): full at its start")
                #expect(table.fade(at: last, tailLevel: tail) == 1, "\(name): full where the last leg starts")
                for k in 1...8 {
                    let s: Double = last + (1 - last) * Double(k) / 8
                    let want: Double = 1 - (1 - tail) * Double(k) / 8
                    #expect(abs(table.fade(at: s, tailLevel: tail) - want) <= 1e-12, "\(name): linear at \(k) ÷ 8")
                }
                #expect(!table.capped(at: middle - 1e-9), "\(name): not before the midpoint")
                #expect(table.capped(at: middle) && table.capped(at: 1), "\(name): from the midpoint on")
            }
        }
        #expect(lost == 152 && arriving == 174)
        // The class: the cap binds from the midpoint at the crest, and an arriving beam keeps its core.
        let end: Knots = .failed(hue: 5)
        var crest: Double = 0
        for beat in 0..<look.beatPeriod {
            for k in 0...16 {
                let s: Double = 0.5 + Double(k) / 32
                let y: Double = Self.luminance(Self.colour(.beam, normal: Self.key, toViewer: -Self.key, look: look,
                                                           beam: end, s: s, beat: beat))
                crest = max(crest, y)
            }
        }
        #expect(crest <= Self.cap + 1e-12 && crest >= Self.cap - 1e-9, "the lost tail is capped: \(crest)")
        let still: OrchardLook = try Self.stillLook()
        let kept: RGB = Self.colour(.beam, normal: RGB(0, 0, -1), toViewer: Self.key, look: still,
                                    beam: Self.arriving(hue: 5), s: 1)
        #expect(Self.luminance(kept) >= Self.glowThreshold, "an arriving beam is full at its end")
    }

    @Test func glowingClassesReachTheThreshold() throws {
        #expect(OrchardShading.glowThreshold == Self.glowThreshold)
        let look: OrchardLook = try Self.stillLook()
        let dim: Variety = try Variety(fruitGlow: 0.8, glassSheen: 1, beamPulse: 1)
        // One bend of twelve steps over the whole beam shows every quarter step of the hue ring.
        let sweepTable: Knots = Knots(knots: [SIMD4<Double>(0, 1, 0, 12)], beam: SIMD4<Double>(0, 1, 1, 1))
        var beam: Double = .infinity
        var ripe: Double = .infinity
        var blaze: Double = .infinity
        for direction in Self.faceOnDirections() {
            for k in 0..<48 {
                let s: Double = Double(k) / 48
                let c: RGB = Self.colour(.beam, normal: direction, toViewer: direction, look: look, beam: sweepTable,
                                         s: s)
                beam = min(beam, Self.luminance(c))
            }
            for hue in 0..<12 {
                let crystal: RGB = Self.colour(.crystalRipe, normal: direction, toViewer: direction, look: look,
                                               variety: dim, hue: hue)
                let crown: RGB = Self.colour(.crownBlaze, normal: direction, toViewer: direction, look: look,
                                             variety: dim, hue: hue)
                ripe = min(ripe, Self.luminance(crystal))
                blaze = min(blaze, Self.luminance(crown))
            }
        }
        print("PROBE glow-reach \(beam) \(ripe) \(blaze)")
        #expect(beam >= Self.glowThreshold, "beam at gain 1: \(beam) (model ≥ 0.557730)")
        #expect(ripe >= Self.glowThreshold, "ripe crystal at fruitGlow 0.8: \(ripe) (model ≥ 0.564509)")
        #expect(blaze >= Self.glowThreshold, "solved crown at fruitGlow 0.8: \(blaze) (model ≥ 0.564509)")
    }

    /// `level` rebuilt with `certifiedImpossible` set.
    static func certified(_ level: Level) throws -> Level {
        try Level(id: level.id, size: level.size, emitterCells: level.emitterCells,
                  emitterDirections: level.emitterDirections, emitterHues: level.emitterHues,
                  prismCells: level.prismCells, prismShifts: level.prismShifts,
                  prismDirections: level.prismDirections, pinned: level.pinned, fruitCells: level.fruitCells,
                  fruitHues: level.fruitHues, leafCells: level.leafCells, budget: level.budget,
                  certifiedImpossible: true)
    }

    @Test func onlySolvedOrchardsBlaze() throws {
        var blazing: Int = 0
        for row in Self.sweep {
            let states: States = Self.states(row)
            for code in 0..<states.crowns.count {
                let part: PartClass = OrchardShading.partClass(kind: .flares, index: 0, code: code, states: states)
                if part == .crownBlaze { blazing += 1 }
                #expect((part == .crownBlaze) == (row.snapshot.judgement == "solved"), "\(Self.tag(row)) crown \(code)")
            }
        }
        #expect(blazing == 163)
        // The certified-impossible fixture: no beam reaches a fruit at any of its 6⁴ settings, so it has no crown.
        let level: Level = try Self.impossibleCube()
        let free: [Int] = level.turnablePrisms
        #expect(free.count == 4)
        var reached: Int = 0
        for index in 0..<1_296 {
            var directions: [Int] = level.startSetting.directions
            var rest: Int = index
            for prism in free {
                directions[prism] = rest % 6
                rest /= 6
            }
            let setting: PhotonSetting = PhotonSetting(directions: directions)
            for fruit in PhotonOrchardField.readout(level, setting).fruits where fruit.state != .dark { reached += 1 }
        }
        #expect(reached == 0, "no setting of the fixture reaches a fruit")
        let snapshot: Snapshot = try PhotonOrchardSceneCompiler.compile(level, setting: level.startSetting, tier: 0)
        #expect(snapshot.judgement == "impossible")
        let states: States = States(snapshot: snapshot, level: level, palette: .prism, variety: .neutral)
        #expect(!states.solved)
        for code in 0..<16 {
            let part: PartClass = OrchardShading.partClass(kind: .flares, index: 0, code: code, states: states)
            #expect(part == .crownHeld || part == .warn, "crown \(code) never blazes: \(part)")
        }
        // Solved orchards rebuilt with the certified flag: every fruit is ripe, the judgement is `impossible`, and the
        // crowns stay held.
        for id in Self.stillIDs {
            let row: Row = try Self.row(id, target: true)
            let flagged: Level = try Self.certified(row.entry.level)
            let snapshot: Snapshot = try PhotonOrchardSceneCompiler.compile(flagged, setting: row.snapshot.setting,
                                                                            tier: 0)
            #expect(snapshot.judgement == "impossible" && snapshot.fruits.allSatisfy { $0.state == .ripe }, "\(id)")
            let states: States = States(snapshot: snapshot, level: flagged, palette: .prism, variety: .neutral)
            #expect(!states.solved && states.crowns.count == snapshot.fruits.count, "\(id): held crowns")
            for code in 0..<states.crowns.count {
                let part: PartClass = OrchardShading.partClass(kind: .flares, index: 0, code: code, states: states)
                #expect(part == .crownHeld, "\(id) crown \(code): \(part)")
            }
        }
    }

    @Test func brokenCodesFallBackSafely() throws {
        let row: Row = try Self.row("po-021", target: true)
        let level: Level = row.entry.level
        let kinds: [PhotonPartKind] = [.emitters, .fruits, .prism, .flares]
        let names: [String] = ["emitters", "fruits", "prism 2", "flares"]
        for k in 0..<kinds.count {
            let changed: (snapshot: Snapshot, part: Part) = try Self.cut(row.snapshot, kinds[k], k == 2 ? 2 : 0)
            let refusal: LookError? = Self.runsRefusal(changed.part, snapshot: changed.snapshot, level: level)
            #expect(refusal == .codes(part: names[k]), "\(names[k]): \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode)
            let copy: (mesh: Mesh, reason: LookError?) = OrchardPartCodes.coded(changed.part,
                                                                               snapshot: changed.snapshot,
                                                                               level: level)
            #expect(copy.reason == .codes(part: names[k]))
            #expect(copy.mesh == VertexCode.uncoded(changed.part.mesh), "\(names[k]): the uncoded copy")
            #expect(Self.codes(copy.mesh).allSatisfy { $0 == 0 }, "\(names[k]): code 0 everywhere")
        }
        // An uncoded part (count 0) and a code at or past its count take the part's non-emitting case.
        let states: States = Self.states(row)
        for code in 0..<16 {
            let lantern: PartClass = OrchardShading.partClass(kind: .emitters, index: 0, code: code, states: states,
                                                              coded: false)
            let fruit: PartClass = OrchardShading.partClass(kind: .fruits, index: 0, code: code, states: states,
                                                            coded: false)
            let crown: PartClass = OrchardShading.partClass(kind: .flares, index: 0, code: code, states: states,
                                                            coded: false)
            let entered: PartClass = OrchardShading.partClass(kind: .prism, index: 0, code: code, states: states,
                                                              coded: false)
            #expect(lantern == .lantern && fruit == .warn && crown == .warn, "uncoded, code \(code)")
            #expect(entered == (states.prisms[0].x == 1 ? .prismLit : .prismDark), "uncoded prism, code \(code)")
        }
        let pastEmitters: Int = 2 * states.emitters.count
        let pastFruits: Int = 2 * states.fruits.count
        #expect(OrchardShading.partClass(kind: .emitters, index: 0, code: pastEmitters, states: states) == .lantern)
        #expect(OrchardShading.partClass(kind: .fruits, index: 0, code: pastFruits, states: states) == .warn)
        #expect(OrchardShading.partClass(kind: .flares, index: 0, code: states.crowns.count, states: states) == .warn)
        let pastPrism: PartClass = OrchardShading.partClass(kind: .prism, index: 0, code: 2, states: states)
        #expect(pastPrism == .prismLit || pastPrism == .prismDark, "a prism code past its count is body: \(pastPrism)")
        for part in [PartClass.lantern, .warn, .prismLit, .prismDark] {
            #expect((Self.classCap(part) ?? 1) <= Self.cap, "\(part): non-emitting")
        }
    }

    @Test func failedKnotsDrawALostBeam() throws {
        let row: Row = try Self.row("po-061", target: true)
        let level: Level = row.entry.level
        let whole: States = Self.states(row)
        let changed: (snapshot: Snapshot, part: Part) = try Self.cut(row.snapshot, .beam, 1)
        let states: States = Self.states(changed.snapshot, row.entry)
        #expect(states.knotReason == .knots(beam: 1), "\(String(describing: states.knotReason))")
        #expect(states.knotReason?.reasonCode == Self.reasonCode)
        let hue: Int = level.emitterHues[1]
        let failed: Knots = .failed(hue: hue)
        #expect(failed.knots.isEmpty && failed.beam == SIMD4<Double>(Double(hue), 0, 0, 0))
        #expect(states.beams.count == 2)
        #expect(states.beams.last == failed && states.beams.first == whole.beams.first)
        #expect(states.emitters == whole.emitters && states.fruits == whole.fruits && states.crowns == whole.crowns)
        #expect(states.prisms == whole.prisms && states.counts == whole.counts && states.solved == whole.solved)
        var refusal: LookError?
        do throws(LookError) {
            _ = try Knots(index: 1, snapshot: changed.snapshot, level: level)
        } catch {
            refusal = error
        }
        #expect(refusal == .knots(beam: 1))
        let copy: (mesh: Mesh, reason: LookError?) = OrchardPartCodes.coded(changed.part, snapshot: changed.snapshot,
                                                                           level: level)
        #expect(copy.reason == .knots(beam: 1) && Self.sameGeometry(changed.part.mesh, copy.mesh))
        #expect(copy.mesh.uvs.allSatisfy { $0.y == 1 }, "uv.y 1 everywhere")
        let look: OrchardLook = try Self.look(0)
        var brightest: Double = 0
        for v in 0..<copy.mesh.positions.count {
            for beat in stride(from: 0, to: look.beatPeriod, by: 20) {
                let c: RGB = Self.colour(.beam, normal: Self.simd(copy.mesh.normals[v]), toViewer: Self.authoredView,
                                         look: look, variety: states.variety, beam: failed, s: copy.mesh.uvs[v].y,
                                         beat: beat)
                brightest = max(brightest, Self.luminance(c))
            }
        }
        #expect(brightest > 0 && brightest <= Self.cap + 1e-12, "the failed beam stays capped: \(brightest)")
    }

    @Test func aBruisedFruitNeverGlows() throws {
        let row: Row = try Self.row("po-047", target: false)
        let states: States = Self.states(row)
        #expect(row.snapshot.judgement == "unripe:1:0:0" && !states.solved)
        #expect(row.snapshot.fruits[0].arrivals == [3], "hue 3 arrives")
        #expect(states.fruits == [SIMD2<Double>(1, 2), SIMD2<Double>(3, 1)], "\(states.fruits)")
        #expect(states.crowns == [SIMD2<Double>(1, 2)], "\(states.crowns)")
        let crystal: PartClass = OrchardShading.partClass(kind: .fruits, index: 0, code: 0, states: states)
        let other: PartClass = OrchardShading.partClass(kind: .fruits, index: 0, code: 2, states: states)
        let crown: PartClass = OrchardShading.partClass(kind: .flares, index: 0, code: 0, states: states)
        #expect(crystal == .warn && crown == .warn && other == .crystalDark)
        let look: OrchardLook = try Self.look(0)
        for normal in Self.facingNormals(Self.authoredView) {
            let c: RGB = Self.colour(.warn, normal: normal, toViewer: Self.authoredView, look: look,
                                     variety: states.variety, hue: 1)
            #expect(Self.luminance(c) <= Self.cap + 1e-12 && c.x > c.y && c.x > c.z, "red and capped: \(c)")
            let arrived: RGB = Self.colour(.warn, normal: normal, toViewer: Self.authoredView, look: look,
                                           variety: states.variety, hue: 3)
            #expect(arrived == c, "the warning does not depend on a hue")
        }
    }

    @Test func aReversalKeepsTheEmittersHue() throws {
        let row: Row = try Self.row("po-025", target: false)
        let table: Knots = Self.states(row).beams[0]
        #expect(row.snapshot.beams[0].finalHue == 7 && row.snapshot.beams[0].end == .emitter)
        #expect(table == .failed(hue: 3), "no knot, hue 3, lost from the start: \(table)")
        for k in 0...16 { #expect(table.step(at: Double(k) / 16) == 3, "hue 3 all along") }
        var readings: [String] = []
        for row in Self.sweep {
            let states: States = Self.states(row)
            for record in row.snapshot.beams {
                let table: Knots = states.beams[record.emitter]
                let end: Int = Int(table.step(at: 1)) % 12
                guard end != record.finalHue else { continue }
                readings.append(row.entry.level.id)
                #expect(!row.isTarget && record.end == .emitter && record.bends.isEmpty, "\(Self.tag(row))")
                #expect(end == row.entry.level.emitterHues[record.emitter], "\(Self.tag(row)): the emitter's hue")
            }
        }
        let model: [Int] = [25, 33, 49, 50, 57, 60, 60, 61, 63, 65, 68, 71, 73, 77, 94, 95, 98, 99]
        var expected: [String] = []
        for number in model { expected.append("po-0\(number)") }
        #expect(readings == expected, "18 reversals: \(readings)")
    }

    // MARK: T-R03G1705-029 — pulse and glow

    @Test func pulseGainStaysInBounds() throws {
        let look: OrchardLook = try Self.look(0)
        let bound: Double = 2 * Double.pi * 0.35 / 240
        #expect(abs(bound - 0.009163) <= Self.printed)
        let varieties: [Variety] = try Self.cornerVarieties()
        for variety in varieties {
            #expect(abs(look.pulseLength(variety: variety) - 0.5 * variety.beamPulse) <= 1e-15)
        }
        var crest: Double = 0
        var trough: Double = .infinity
        var worst: Double = 0
        for variety in varieties {
            for k in 0...64 {
                let s: Double = Double(k) / 64
                var previous: Double = OrchardShading.beamGain(s: s, knots: Self.arriving(hue: 0), look: look,
                                                               variety: variety, beat: -1)
                for beat in 0..<look.beatPeriod {
                    let gain: Double = OrchardShading.beamGain(s: s, knots: Self.arriving(hue: 0), look: look,
                                                               variety: variety, beat: beat)
                    worst = max(worst, abs(gain - previous) / look.beamCore)
                    crest = max(crest, gain)
                    trough = min(trough, gain)
                    previous = gain
                }
            }
        }
        #expect(worst > 0 && worst <= bound + 1e-12, "per-beat step \(worst) of the core")
        #expect(crest <= look.beamCore * 1.35 + 1e-12 && crest >= look.beamCore * 1.349, "crest gain \(crest)")
        #expect(trough >= look.beamCore * 0.65 - 1e-12 && trough <= look.beamCore * 0.651, "trough gain \(trough)")
        // The luminances at the brightest normal, without specular, over 48 fractional steps: at beat 60 the breath is
        // at its crest and the wave crests at half a pulse length; at beat 180 both are at their trough there.
        let table: Knots = Knots(knots: [SIMD4<Double>(0, 1, 0, 12)], beam: SIMD4<Double>(0, 1, 1, 1))
        var bright: Double = 0
        for quarter in 0..<48 {
            let base: RGB = LitShading.base(normal: Self.key, toViewer: -Self.key, light: look.light)
            let hue: RGB = OrchardShading.hue(step: Double(quarter) / 4)
            bright = max(bright, Self.luminance(Self.lamp(hue, Self.lampAlbedo, crest, base, .zero)))
        }
        #expect(bright <= 0.922465 + Self.printed, "crest luminance \(bright)")
        // The twin's own class at the exact crest and trough of a pulse.
        let s: Double = look.pulseLength / 2
        for quarter in 0..<48 {
            let shifted: Knots = Knots(knots: [], beam: SIMD4<Double>(Double(quarter) / 4, 0, 0, 1))
            let high: Double = Self.luminance(Self.colour(.beam, normal: Self.key, toViewer: -Self.key, look: look,
                                                          beam: shifted, s: s, beat: 60))
            let low: Double = Self.luminance(Self.colour(.beam, normal: Self.key, toViewer: -Self.key, look: look,
                                                         beam: shifted, s: s, beat: 180))
            #expect(high <= 0.922465 + Self.printed, "step \(quarter) ÷ 4: crest \(high)")
            #expect(low <= 0.475348 + Self.printed, "step \(quarter) ÷ 4: trough \(low)")
            #expect(high >= Self.glowThreshold && low < Self.glowThreshold)
        }
        // The beat is an integer reduced modulo the period, negative input included.
        for beat in [-481, -240, -1, 0, 137, 239, 240, 1_000_003] {
            let reduced: Int = ((beat % 240) + 240) % 240
            let a: Double = OrchardShading.beamGain(s: 0.3, knots: table, look: look, variety: .neutral, beat: beat)
            let b: Double = OrchardShading.beamGain(s: 0.3, knots: table, look: look, variety: .neutral, beat: reduced)
            #expect(a == b, "beat \(beat) is beat \(reduced)")
        }
    }

    @Test func glowGraphsFitTheQuota() throws {
        for tier in 0...2 {
            let look: OrchardLook = try Self.look(tier)
            for reduce in [false, true] {
                let graph: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: reduce))
                #expect(graph == look.glow?.graph(reduceFlashing: reduce), "tier \(tier): the shared glow's graph")
                for k in 0..<Self.viewWidths.count {
                    _ = try EffectGraphValidator.validate(graph, width: Self.viewWidths[k], height: Self.viewHeights[k],
                                                          quotaBytes: EffectGraphValidator.defaultQuota)
                }
            }
        }
        let last: OrchardLook = try Self.look(3)
        #expect(last.glow == nil)
        #expect(last.glowGraph(reduceFlashing: false) == nil && last.glowGraph(reduceFlashing: true) == nil)
    }

    @Test func reduceFlashingHalvesTheGlow() throws {
        for tier in 0...2 {
            let look: OrchardLook = try Self.look(tier)
            let graph: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(look.glowGraph(reduceFlashing: true))
            let full: Double = try #require(graph.passes.first?.params["intensity"]?.first)
            let half: Double = try #require(reduced.passes.first?.params["intensity"]?.first)
            #expect(full == Self.glowIntensities[tier], "tier \(tier): \(full)")
            #expect(abs(half - Self.reducedIntensities[tier]) <= 1e-12, "tier \(tier): \(half)")
            #expect(graph.passes.count == 1 && reduced.passes.count == 2, "tier \(tier): one pass appended")
            let limit: EffectPassDescription = try #require(reduced.passes.last)
            #expect(limit.type == "flashLimit" && limit.id == GlowSetting.flashLimitPassID, "tier \(tier)")
            #expect(reduced.output == GlowSetting.flashLimitOutput, "tier \(tier): the limit is the output")
        }
        // No variety scales the glow: the variety changes crystals, crowns, film and pulse only.
        let look: OrchardLook = try Self.look(0)
        for entry in try Self.entries() {
            let variety: Variety = Variety(entry: entry)
            let film: Double = look.filmShare(variety: variety)
            let level: Double = look.fruitLevel(variety: variety)
            #expect(film >= 0.425 - 1e-12 && film <= 0.575 + 1e-12, "\(entry.level.id): film \(film)")
            #expect(level >= 0.56 - 1e-12 && level <= 0.84 + 1e-12, "\(entry.level.id): crystal \(level)")
            #expect(look.glowGraph(reduceFlashing: false)?.passes.first?.params["intensity"] == [Self.glowIntensities[0]])
        }
    }

    // MARK: T-R03G1705-032 — table, encoding, refusals, varieties and governor

    @Test func standardTableHasFourTiers() throws {
        let table: OrchardLookTable = OrchardLookTable.standard
        #expect(table.looks.count == 4)
        guard table.looks.count == 4 else { return }
        let first: OrchardLook = table.looks[0]
        for tier in 0...3 {
            let look: OrchardLook = table.looks[tier]
            let read: OrchardLook = try Self.look(tier)
            #expect(look.tier == tier && read == look, "tiers in order")
            #expect(look.filmShare == Self.filmShares[tier], "tier \(tier): film share")
            #expect(look.pulseAmplitude == Self.pulseAmplitudes[tier], "tier \(tier): pulse")
            #expect(look.rhythmAmplitude == Self.rhythmAmplitudes[tier], "tier \(tier): rhythm")
            #expect(look.prismAlpha == 0.50, "tier \(tier): opacity")
            if tier < 3 {
                let glow: GlowSetting = try #require(look.glow, "tier \(tier): a glow")
                #expect(glow.threshold == Self.glowThreshold && glow.knee == Self.glowKnee)
                #expect(glow.intensity == Self.glowIntensities[tier] && glow.radius == Self.glowRadii[tier])
                #expect(glow.quality == Self.glowQualities[tier])
                #expect(abs(glow.softStart - Self.glowSoftStart) <= 1e-15 && glow.softStart > Self.cap)
            } else {
                #expect(look.glow == nil, "tier 3: no glow")
            }
            // Everything but the film share, the amplitudes and the glow is equal on every tier.
            var same: LookFields = LookFields(look)
            same.tier = 0
            same.filmShare = first.filmShare
            same.pulseAmplitude = first.pulseAmplitude
            same.rhythmAmplitude = first.rhythmAmplitude
            same.glow = first.glow
            #expect(try same.make() == first, "tier \(tier): light, tints, cores, film range and backdrops shared")
        }
        #expect(first.light == (try Self.light(keyIntensity: Self.keyIntensity)), "the shared light")
        #expect(first.lanternTint == 0.5 && first.prismTint == 0.15 && first.warnTint == 0.8)
        #expect(first.fruitCore == 0.70 && first.crownCore == 0.70 && first.beamCore == 1.6)
        #expect(first.pointerCore == 0.5 && first.badgeCore == 0.5 && first.tailLevel == 0.25)
        #expect(first.filmMin == 250 && first.filmMax == 520 && first.filmIndex == 1.45)
        #expect(first.pulseLength == 0.5 && first.beatPeriod == Self.beatPeriod)
        for k in 0..<5 {
            let gradient: RadialGradient = first.backdrops[k]
            #expect(gradient.inner == Self.backdropInners[k], "\(Self.paletteNames[k])")
            #expect(gradient.outer == Self.backdropOuter && gradient.radius == Self.backdropRadius)
            #expect(gradient.falloff == Self.backdropFalloff)
        }
        let constants: [LookConstant] = [
            .color(Self.steel), .color(Self.frosted), .color(Self.red), .color(Self.soil), .color(Self.leaf),
            .scalar(Self.albedo), .scalar(Self.lampAlbedo), .scalar(Self.cap), .scalar(Self.metalCap),
            .scalar(Self.glassCap), .scalar(Self.darkGlassCap), .scalar(Self.rimPower), .scalar(Self.rimIntensity),
            .scalar(Self.glowThreshold), .scalar(Self.filmEdgePower),
        ]
        #expect(OrchardShading.constants == constants, "the fifteen constants in encoding order")
        let warn: RGB = OrchardShading.warnColour(look: first)
        #expect(Self.difference(warn, RGB(0.956, 0.320, 0.290)) <= Self.twinTolerance, "warn colour \(warn)")
    }

    @Test func programsAndDrawOrder() {
        let kinds: [PhotonPartKind] = [.ground, .foliage, .emitters, .prism, .fruits, .beam, .flares]
        for k in 0..<kinds.count { #expect(OrchardProgram(kind: kinds[k]).rawValue == k, "\(kinds[k])") }
        #expect(OrchardProgram.allCases.count == 9)
        #expect(OrchardProgram.backdrop.rawValue == 7 && OrchardProgram.pointers.rawValue == 8)
        #expect(OrchardProgram.translucent == [3])
        #expect(OrchardProgram.drawOrder == [7, 0, 1, 2, 8, 4, 5, 6, 3], "backdrop first, glass last")
    }

    /// `text` ending in exactly one LF, as `LookEncoding.line` writes a line.
    static func terminated(_ text: String) -> String { text.hasSuffix("\n") ? text : text + "\n" }

    /// One tier's encoding line, rebuilt field by field (research D9).
    static func tierLine(_ look: OrchardLook) -> String {
        var fields: [String] = [String(look.tier)]
        fields += look.light.encodingFields
        let numbers: [Double] = [
            look.lanternTint, look.prismTint, look.prismAlpha, look.warnTint, look.fruitCore, look.crownCore,
            look.beamCore, look.pointerCore, look.badgeCore, look.tailLevel, look.filmMin, look.filmMax,
            look.filmIndex, look.filmShare, look.pulseLength, look.pulseAmplitude, look.rhythmAmplitude,
        ]
        for value in numbers { fields.append(LookEncoding.number(value)) }
        fields.append(String(look.beatPeriod))
        for gradient in look.backdrops {
            fields.append(LookEncoding.vector(gradient.inner))
            fields.append(LookEncoding.vector(gradient.outer))
            fields.append(LookEncoding.number(gradient.radius))
            fields.append(LookEncoding.number(gradient.falloff))
        }
        fields += GlowSetting.encodingFields(look.glow)
        return LookEncoding.line(fields)
    }

    /// `fields` with field `index` of the 32 changed inside its range; nil past the last one.
    static func changed(_ fields: LookFields, _ index: Int) throws -> LookFields? {
        var f: LookFields = fields
        switch index {
        case 0: f.light = try light(keyIntensity: 0.8)
        case 1: f.lanternTint = 0.4
        case 2: f.prismTint = 0.2
        case 3: f.prismAlpha = 0.45
        case 4: f.warnTint = 0.7
        case 5: f.fruitCore = 0.71
        case 6: f.crownCore = 0.71
        case 7: f.beamCore = 1.7
        case 8: f.pointerCore = 0.4
        case 9: f.badgeCore = 0.4
        case 10: f.tailLevel = 0.2
        case 11: f.filmMin = 260
        case 12: f.filmMax = 510
        case 13: f.filmIndex = 1.5
        case 14: f.filmShare = 0.45
        case 15: f.pulseLength = 0.6
        case 16: f.pulseAmplitude = 0.2
        case 17: f.rhythmAmplitude = 0.05
        case 18: f.beatPeriod = 241
        case 19...23:
            let old: RadialGradient = f.backdrops[index - 19]
            let inner: RGB = RGB(old.inner.x, old.inner.y, old.inner.z + 0.001)
            f.backdrops[index - 19] = try RadialGradient(inner: inner, outer: old.outer, radius: old.radius,
                                                         falloff: old.falloff)
        case 24...28:
            let threshold: Double = index == 24 ? 0.56 : glowThreshold
            let knee: Double = index == 25 ? 0.4 : glowKnee
            f.glow = try GlowSetting(threshold: threshold, knee: knee, intensity: index == 26 ? 0.95 : glowIntensities[0],
                                     radius: index == 27 ? 7 : 8, quality: index == 28 ? 1 : 0, softStartAbove: cap)
        case 29: f.glow = nil
        case 30: f.tier = 1
        default: return nil
        }
        return f
    }

    @Test func encodingHasSixLines() throws {
        let table: OrchardLookTable = OrchardLookTable.standard
        #expect(table.looks.count == 4)
        guard table.looks.count == 4 else { return }
        var lines: [String] = [LookEncoding.line(["po-look", "1"])]
        lines.append(LookEncoding.constantsLine(OrchardShading.constants))
        for look in table.looks {
            lines.append(Self.tierLine(look))
            #expect(Self.terminated(look.encodingLine) == Self.tierLine(look), "tier \(look.tier) field by field")
        }
        for k in 0..<lines.count {
            let fields: Int = lines[k].dropLast().split(separator: " ", omittingEmptySubsequences: false).count
            #expect(fields == Self.lineFields[k], "line \(k): \(fields) fields")
        }
        #expect(table.encoding == lines.joined(), "six lines, each ending in LF")
        let digest: String = table.digest
        print("PROBE po-look-digest \(digest)")
        print("PROBE po-look-digest-model \(Self.modelLookDigest)")
        #expect(Self.holdsDigest(digest) && digest == LookEncoding.digest(lines), "SHA-256 of the lines")
        #expect(digest == StableHash.sha256Hex(Array(table.encoding.utf8)), "SHA-256 of the encoding")
        // A change of any one field changes the digest, each to a value of its own.
        var seen: Set<String> = [digest]
        var index: Int = 0
        while let fields: LookFields = try Self.changed(LookFields(table.looks[0]), index) {
            var other: [String] = lines
            other[2] = Self.terminated(try fields.make().encodingLine)
            #expect(seen.insert(LookEncoding.digest(other)).inserted, "changed field \(index) changes the digest")
            index += 1
        }
        #expect(index == 31, "every field was changed once")
    }

    /// Expects `fields` to be refused as `.range` of `field` (with `value` unless nil) and counts it.
    static func expectRefused(_ fields: LookFields, _ field: String, _ value: Double?, _ count: inout Int) {
        let error: LookError? = fields.refusal
        let named: Bool = isRange(error, field, value)
        #expect(named, "\(field): \(String(describing: error))")
        #expect(error?.reasonCode == reasonCode)
        if named { count += 1 }
    }

    @Test func invalidLooksAreRefused() throws {
        let good: LookFields = LookFields(try Self.look(0))
        #expect(good.refusal == nil)
        var count: Int = 0
        // 1. NaN key intensity: refused by the shared light, mapped to "light.keyIntensity".
        let nanKey: LookError? = Self.lightRefusal(keyIntensity: .nan)
        #expect(Self.isRange(nanKey, "light.keyIntensity", .nan) && nanKey?.reasonCode == Self.reasonCode)
        if nanKey != nil { count += 1 }
        // 2 … 6. One field outside its range.
        var f: LookFields = good
        f.lanternTint = 1.1
        Self.expectRefused(f, "lanternTint", 1.1, &count)
        f = good
        f.prismAlpha = 0.61
        Self.expectRefused(f, "prismAlpha", 0.61, &count)
        f = good
        f.fruitCore = 2.1
        Self.expectRefused(f, "fruitCore", 2.1, &count)
        f = good
        f.filmIndex = 2.1
        Self.expectRefused(f, "filmIndex", 2.1, &count)
        f = good
        f.tailLevel = 0.6
        Self.expectRefused(f, "tailLevel", 0.6, &count)
        // 7. filmMin 600 with filmMax 500.
        f = good
        f.filmMin = 600
        f.filmMax = 500
        Self.expectRefused(f, "filmOrder", nil, &count)
        // 8. Pulse 0.5 with rhythm 0.31 (see the file header); with rhythm 0.3 the sum is the limit 0.8.
        f = good
        f.pulseAmplitude = 0.5
        f.rhythmAmplitude = 0.31
        Self.expectRefused(f, "rhythmAmplitude", 0.31, &count)
        f.rhythmAmplitude = 0.3
        #expect(f.refusal == nil, "0.5 + 0.3 is allowed")
        // 9, 10. Beat periods 59 and 721.
        f = good
        f.beatPeriod = 59
        Self.expectRefused(f, "beatPeriod", 59, &count)
        f.beatPeriod = 721
        Self.expectRefused(f, "beatPeriod", 721, &count)
        // 11. A backdrop channel 0.06, on dusk.
        f = good
        f.backdrops[3] = try RadialGradient(inner: RGB(0.06, 0.014, 0.026), outer: Self.backdropOuter, radius: 1,
                                            falloff: 1.5)
        Self.expectRefused(f, "backdrop.dusk.inner.r", 0.06, &count)
        // 12. Glow intensity 1.6: refused by the shared glow, mapped to "glow.intensity".
        let strong: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(strong == .range(field: "glow.intensity", value: 1.6) && strong?.reasonCode == Self.reasonCode)
        if strong != nil { count += 1 }
        // 13. Glow soft start 0.5 · 0.5 = 0.25, not above the cap.
        f = good
        f.glow = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1, radius: 8, quality: 0, softStartAbove: 0)
        Self.expectRefused(f, "glow.softStart", 0.25, &count)
        // 14. Tier 4.
        f = good
        f.tier = 4
        #expect(f.refusal == .tier(4) && f.refusal?.reasonCode == Self.reasonCode)
        if f.refusal == .tier(4) { count += 1 }
        // 15, 16. Varieties fruitGlow 1.3 and beamPulse 0.8.
        let glow: LookError? = Self.varietyRefusal(fruitGlow: 1.3)
        let pulse: LookError? = Self.varietyRefusal(beamPulse: 0.8)
        #expect(glow == .range(field: "variety.fruitGlow", value: 1.3) && glow?.reasonCode == Self.reasonCode)
        #expect(pulse == .range(field: "variety.beamPulse", value: 0.8) && pulse?.reasonCode == Self.reasonCode)
        if glow != nil { count += 1 }
        if pulse != nil { count += 1 }
        // 17. Four backdrops.
        f = good
        f.backdrops.removeLast()
        Self.expectRefused(f, "backdrops", 4, &count)
        #expect(count == 17, "seventeen invalid looks refused")
    }

    /// The five backdrops share the outer colour, the radius and the falloff of the first palette: a later palette with
    /// another value is refused with its full field name and the value found (T-R03G1705-052).
    @Test func backdropsShareTheirOuterShape() throws {
        let good: LookFields = LookFields(try Self.look(0))
        let base: RadialGradient = good.backdrops[4]
        let outer: RGB = base.outer
        let red: RGB = RGB(outer.x * 0.5, outer.y, outer.z)
        let green: RGB = RGB(outer.x, outer.y * 0.5, outer.z)
        let blue: RGB = RGB(outer.x, outer.y, outer.z * 0.5)
        let cases: [(field: String, value: Double, gradient: RadialGradient)] = [
            ("outer.r", red.x, try RadialGradient(inner: base.inner, outer: red, radius: base.radius,
                                                  falloff: base.falloff)),
            ("outer.g", green.y, try RadialGradient(inner: base.inner, outer: green, radius: base.radius,
                                                    falloff: base.falloff)),
            ("outer.b", blue.z, try RadialGradient(inner: base.inner, outer: blue, radius: base.radius,
                                                   falloff: base.falloff)),
            ("radius", base.radius * 1.25, try RadialGradient(inner: base.inner, outer: outer,
                                                              radius: base.radius * 1.25, falloff: base.falloff)),
            ("falloff", base.falloff * 1.25, try RadialGradient(inner: base.inner, outer: outer, radius: base.radius,
                                                                falloff: base.falloff * 1.25)),
        ]
        var count: Int = 0
        for one in cases {
            var f: LookFields = good
            f.backdrops[4] = one.gradient
            Self.expectRefused(f, "backdrop.aurora." + one.field, one.value, &count)
        }
        #expect(count == cases.count)
    }

    @Test func theFirstFailureIsNamed() throws {
        let good: LookFields = LookFields(try Self.look(0))
        var count: Int = 0
        // Two fields out of range: the earlier one of research D9's order.
        var f: LookFields = good
        f.fruitCore = 2.1
        f.lanternTint = -0.1
        Self.expectRefused(f, "lanternTint", -0.1, &count)
        f = good
        f.filmIndex = 1.1
        f.tailLevel = 0.6
        Self.expectRefused(f, "tailLevel", 0.6, &count)
        f = good
        f.backdrops.removeLast()
        f.beatPeriod = 59
        Self.expectRefused(f, "beatPeriod", 59, &count)
        // A non-finite field comes before every range, the tier before a non-finite field.
        f = good
        f.lanternTint = 1.1
        f.pulseLength = .nan
        Self.expectRefused(f, "pulseLength", .nan, &count)
        f.tier = -1
        #expect(f.refusal == .tier(-1))
        #expect(count == 4)
        // The range ends themselves are accepted.
        f = good
        f.prismAlpha = 0.35
        f.filmIndex = 1.2
        f.beatPeriod = 60
        f.tailLevel = 0
        #expect(f.refusal == nil, "lower ends")
        f.prismAlpha = 0.6
        f.filmIndex = 2
        f.beatPeriod = 720
        f.tailLevel = 0.5
        #expect(f.refusal == nil, "upper ends")
    }

    @Test func varietyRangesAndNeutral() throws {
        #expect(Self.varietyRefusal(fruitGlow: 0.8, glassSheen: 0.85, beamPulse: 0.9) == nil, "lower ends")
        #expect(Self.varietyRefusal(fruitGlow: 1.2, glassSheen: 1.15, beamPulse: 1.1) == nil, "upper ends")
        #expect(Self.varietyRefusal(fruitGlow: 0.79) == .range(field: "variety.fruitGlow", value: 0.79))
        #expect(Self.varietyRefusal(glassSheen: 0.84) == .range(field: "variety.glassSheen", value: 0.84))
        #expect(Self.varietyRefusal(glassSheen: 1.16) == .range(field: "variety.glassSheen", value: 1.16))
        #expect(Self.varietyRefusal(beamPulse: 1.11) == .range(field: "variety.beamPulse", value: 1.11))
        #expect(Self.isRange(Self.varietyRefusal(glassSheen: .nan), "variety.glassSheen", .nan))
        #expect(Self.varietyRefusal(fruitGlow: 2, beamPulse: 2) == .range(field: "variety.fruitGlow", value: 2))
        #expect(Variety.neutral == (try Variety(fruitGlow: 1, glassSheen: 1, beamPulse: 1)))
        let entries: [Entry] = try Self.entries()
        #expect(entries.count == 100)
        for entry in entries {
            let stored: Variety = try Variety(fruitGlow: try #require(entry.variety["fruitGlow"]),
                                              glassSheen: try #require(entry.variety["glassSheen"]),
                                              beamPulse: try #require(entry.variety["beamPulse"]))
            #expect(Variety(entry: entry) == stored, "\(entry.level.id): the stored variety is accepted")
            #expect(Self.paletteNames.contains(entry.palette), "\(entry.level.id): palette \(entry.palette)")
        }
        #expect(Variety(entry: nil) == .neutral)
        let refused: [String: Double] = ["fruitGlow": 1.3, "glassSheen": 1.1, "beamPulse": 1]
        let missing: [String: Double] = ["fruitGlow": 1.1, "glassSheen": 1.1]
        #expect(Variety(entry: Self.entry(entries[0], variety: refused)) == .neutral, "a refused value")
        #expect(Variety(entry: Self.entry(entries[0], variety: missing)) == .neutral, "a missing value")
        for k in 0..<5 {
            let palette: Palette = Palette(name: Self.paletteNames[k])
            #expect(palette.rawValue == Self.paletteNames[k] && palette.index == k && Palette.allCases[k] == palette)
        }
        #expect(Palette(name: "nebula") == .prism && Palette(name: "") == .prism, "an unknown name gives prism")
        // The film share is clamped to 1 after the sheen.
        var wide: LookFields = LookFields(try Self.look(0))
        wide.filmShare = 0.95
        let sheen: Variety = try Variety(fruitGlow: 1, glassSheen: 1.15, beamPulse: 1)
        #expect(try wide.make().filmShare(variety: sheen) == 1)
    }

    /// `entry` with its variety values replaced.
    static func entry(_ entry: Entry, variety: [String: Double]) -> Entry {
        Entry(index: entry.index, band: entry.band, world: entry.world, tier: entry.tier, slot: entry.slot,
              attempt: entry.attempt, authored: entry.authored, level: entry.level, target: entry.target,
              turns: entry.turns, moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work,
              repairs: entry.repairs, contrast: entry.contrast, idea: entry.idea, note: entry.note,
              palette: entry.palette, variety: variety)
    }

    @Test func governorFollowsTheSharedRule() throws {
        let table: OrchardLookTable = OrchardLookTable.standard
        for level in 0...3 {
            let governor: FrameTimeGovernor = try table.governor(level: level)
            #expect(governor.budget == 1.0 / 60.0 && governor.levelCount == 4 && governor.level == level)
            #expect(try table.look(tier: governor.level).tier == level, "level \(level) is tier \(level)")
        }
        #expect(try table.governor(level: 1, budget: 1.0 / 30.0).budget == 1.0 / 30.0)
        #expect(Self.tierRefusal(4) == .tier(4) && Self.tierRefusal(-1) == .tier(-1))
        #expect(Self.tierRefusal(4)?.reasonCode == Self.reasonCode)
        #expect(throws: FrameTimeGovernorError.self) { try table.governor(level: 4) }
        #expect(throws: FrameTimeGovernorError.self) { try table.governor(level: 0, budget: 0) }
        // The shared rule: 30 slow frames in a row step one tier down.
        var governor: FrameTimeGovernor = try table.governor(level: 0)
        for _ in 0..<FrameTimeGovernor.downAfter { _ = governor.step(delta: 0.03) }
        #expect(governor.level == 1, "30 slow frames step down to tier \(governor.level)")
    }
}

/// The look-digest pin (tasks.md §RECORD rule).
@Suite("PhotonOrchardLookPin") struct PhotonOrchardLookPinTests {
    /// Prints `PROBE po-look-digest <hex>` and compares it with the pin; fails while the pin is "RECORD".
    @Test func lookDigestIsPinned() {
        let digest: String = OrchardLookTable.standard.digest
        print("PROBE po-look-digest \(digest)")
        #expect(digest == PhotonOrchardLookTests.pinnedLookDigest, "the pinned look digest")
    }
}
