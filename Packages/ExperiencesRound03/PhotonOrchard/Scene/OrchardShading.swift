// OrchardShading — feature R03-G17-05 T-R03G1705-018, 022 (agent B) (FR-R03G1705-001 … 005, 007, 008; data-model.md
// §OrchardShading; research D3, D4, D5, D15; contract specs/r03-g17-05-glsl-lighting-and-post-processing-v/
// contracts/look.md). The CPU twin of the Photon Orchard shading (`po_shadeLinear`) and the backdrop, built on the
// shared terms only: `LitShading` (base, specular, lamp, levelled, luminance cap), `GlassShading`, `HueWheel.z12`,
// `TravellingWave` and `RadialGradient`. The GLSL mirrors it term by term (parity 2/255 per channel) and reads its
// constants from here (one owner per value).
//
// With base = `LitShading.base`, spec = `LitShading.specular` on every channel, h = `hue(step:)`,
// lamp(c, a, k) = `LitShading.lamp(colour: c, albedo: a, base: base, specular: spec, core: k)`, matte(c) = c · albedo ·
// base + spec, glass(t, d) = `GlassShading.colour` of tint t with a film of d nm, and lev(h) = `LitShading.levelled(h,
// luminance: 1)`:
// - ground matte(soil), foliage matte(leaf), pointerPinned matte(steel), crystalDark matte(h): capped at metalCap 0.07;
// - lantern: glass(tint(frosted, h, lanternTint), filmMax), capped at glassCap 0.20;
// - prismLit, prismDark: glass(tint(frosted, frosted, prismTint), filmMin … filmMax by the height in the body), capped
//   at glassCap 0.20 or darkGlassCap 0.12, drawn at opacity prismAlpha;
// - badge lamp(h, albedo, badgeCore), pointerTurn lamp(frosted, albedo, pointerCore), warn lamp(warnColour, albedo,
//   badgeCore): capped at cap 0.25;
// - crystalRipe: lamp(lev(h), lampAlbedo, fruitLevel), uncapped; crownBlaze the same at crownLevel, uncapped;
//   crownHeld the crown capped at cap 0.25;
// - beam: lamp(hue(step at s), lampAlbedo, beamGain), uncapped; from the middle of a lost beam's last leg capped at
//   cap 0.25;
// - backdrop: the palette's `RadialGradient.color(at: q)`.
// `LitShading.fitted` and `LitShading.encode` follow in the caller, then the opacity (premultiplied). Nothing here
// reads time, randomness or global state.
//
// Highlight — feature R03-G17-06 T-R03G1706-035 (US3; research D5; contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/interaction.md §Highlight twin): `highlighted(…)` is a
// second step on the result of `colour(…)`, which is unchanged. With k = `SelectionHighlight.strength(strength)` > 0
// and role = `highlightRole(…)`, a capped class becomes capLuminance(plain + role · k, 0.40) and the ripe crystal
// saturatedIfWhite(plain + role · k, role). The GLSL twin is `po_highlighted` of `PhotonOrchardShaders`.
import Foundation
import PhotonOrchardCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The CPU twin of every class and the backdrop: linear RGB before `LitShading.fitted` (research D3, D5).
///
/// Range: any class, normal, view, hue, height, arc fraction and beat; the look is a checked ``OrchardLook``.
/// Cost: O(1) per call (O(knots) for a beam). Deterministic: pure Double arithmetic.
public enum OrchardShading {
    /// The metal of pinned pointers and the warn tint: (0.78, 0.80, 0.85).
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// The glass white: (0.90, 0.92, 0.95).
    public static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// The warning red: (1.0, 0.20, 0.15).
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// The ground colour: (0.10, 0.12, 0.10).
    public static let soil: SIMD3<Double> = SIMD3<Double>(0.10, 0.12, 0.10)
    /// The foliage colour: (0.066, 0.176, 0.088).
    public static let leaf: SIMD3<Double> = SIMD3<Double>(0.066, 0.176, 0.088)
    /// The albedo of the capped classes: 0.30.
    public static let albedo: Double = 0.30
    /// The albedo of beams, crystals and crowns: 0.15.
    public static let lampAlbedo: Double = 0.15
    /// The lamp cap: 0.25 (never tuned).
    public static let cap: Double = 0.25
    /// The dark class cap: 0.07 (never tuned).
    public static let metalCap: Double = 0.07
    /// The cap of lanterns and entered prisms: 0.20 (never tuned).
    public static let glassCap: Double = 0.20
    /// The cap of prisms no beam enters: 0.12 (never tuned).
    public static let darkGlassCap: Double = 0.12
    /// The glass rim's power: 2.5.
    public static let rimPower: Double = 2.5
    /// The glass rim's intensity: 0.35.
    public static let rimIntensity: Double = 0.35
    /// The glow threshold every glowing class reaches: 0.55 (never tuned).
    public static let glowThreshold: Double = 0.55
    /// The film's edge power: 0 (a flat film).
    public static let filmEdgePower: Double = 0
    /// The fifteen constants above in this order: the constants line of the encoding.
    public static let constants: [LookConstant] = [
        .color(steel), .color(frosted), .color(red), .color(soil), .color(leaf), .scalar(albedo), .scalar(lampAlbedo),
        .scalar(cap), .scalar(metalCap), .scalar(glassCap), .scalar(darkGlassCap), .scalar(rimPower),
        .scalar(rimIntensity), .scalar(glowThreshold), .scalar(filmEdgePower),
    ]
    /// The height of a prism body, 0.50 (R03-G17-04's mesh; geometry, not a look constant, so not encoded).
    public static let bodyHeight: Double = PhotonOrchardSceneCompiler.prismHeight

    /// The film height of a point of a prism body: clamp((y − centreY) ÷ bodyHeight + 0.5, 0, 1), 0 at the foot and 1
    /// at the top; 0 for a non-finite input. The GLSL reads y from `v_world` and centreY from `u_prism`. Cost: O(1).
    /// Deterministic.
    public static func filmHeight(y: Double, centreY: Double) -> Double {
        unit((y - centreY) / bodyHeight + 0.5)
    }

    /// The wheel colour of an integer or fractional hue step (`HueWheel.z12.linear(step:)`, reduced modulo 12 there).
    ///
    /// Range: any step; channels 0 … 1. Cost: O(1). Deterministic.
    public static func hue(step: Double) -> SIMD3<Double> {
        HueWheel.z12.linear(step: step)
    }

    /// The warn colour: `GlassShading.tint(white: steel, colour: red, share: look.warnTint)`; (0.956, 0.320, 0.290) at
    /// the standard values. Cost: O(1). Deterministic.
    public static func warnColour(look: OrchardLook) -> SIMD3<Double> {
        GlassShading.tint(white: steel, colour: red, share: look.warnTint)
    }

    /// The class of a vertex of part (`kind`, `index`) with `code` under `states`. A code at or past its count, or
    /// `coded` false (a part drawn uncoded), takes the part's non-emitting case: lantern (hue 0) for emitters, warn for
    /// fruits and flares, the body for a prism (dark for a prism outside the states).
    ///
    /// Range: any index and code; `index` is read for prisms only. Cost: O(1). Deterministic.
    public static func partClass(kind: PhotonPartKind, index: Int, code: Int, states: OrchardStateUniforms,
                                 coded: Bool = true) -> OrchardPartClass {
        let object: Int = code / 2
        let onBadge: Bool = code % 2 == 1
        switch kind {
        case .ground: return .ground
        case .foliage: return .foliage
        case .beam: return .beam
        case .emitters:
            guard coded, code >= 0, object < states.emitters.count else { return .lantern }
            return onBadge ? .badge : .lantern
        case .prism:
            guard index >= 0, index < states.prisms.count else { return .prismDark }
            let prism: SIMD4<Double> = states.prisms[index]
            if coded, code == OrchardPartCodes.pointerCode { return prism.y > 0.5 ? .pointerPinned : .pointerTurn }
            return prism.x > 0.5 ? .prismLit : .prismDark
        case .fruits:
            guard coded, code >= 0, object < states.fruits.count else { return .warn }
            if onBadge { return .badge }
            let state: Double = states.fruits[object].y
            return state < 0.5 ? .crystalRipe : (state < 1.5 ? .crystalDark : .warn)
        case .flares:
            guard coded, code >= 0, code < states.crowns.count, states.crowns[code].y < 0.5 else { return .warn }
            return states.solved ? .crownBlaze : .crownHeld
        }
    }

    /// The class colour at a normal, toward the viewer, for one look and variety. Covers the fourteen surface classes:
    /// `hue` is read by lanterns, badges, crystals and crowns; `height` (0 … 1, ``filmHeight(y:centreY:)``) by
    /// prismLit and prismDark only (lanterns use filmMax); `beam`, `s` and `beat` by the beam.
    ///
    /// Range: any vectors (a zero normal or view gives the guarded shared terms, never NaN); channels ≥ 0, uncapped
    /// classes may exceed 1. A beam class without a `beam` is drawn as ``OrchardBeamKnots/failed(hue:)`` at its end (at
    /// most 0.25). `.backdrop` is not a surface: it gives the prism palette's centre (use
    /// ``backdrop(q:palette:look:)``). Cost: O(knots). Deterministic.
    public static func colour(_ part: OrchardPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: OrchardLook, variety: OrchardVariety, hue: Int, height: Double,
                              beam: OrchardBeamKnots?, s: Double, beat: Int) -> SIMD3<Double> {
        let lit: Surface = Surface(normal: normal, toViewer: toViewer, look: look)
        switch part {
        case .ground: return LitShading.capLuminance(lit.matte(soil), cap: metalCap)
        case .foliage: return LitShading.capLuminance(lit.matte(leaf), cap: metalCap)
        case .pointerPinned: return LitShading.capLuminance(lit.matte(steel), cap: metalCap)
        case .crystalDark: return LitShading.capLuminance(lit.matte(self.hue(step: Double(hue))), cap: metalCap)
        case .lantern:
            let tint: SIMD3<Double> = GlassShading.tint(white: frosted, colour: self.hue(step: Double(hue)),
                                                        share: look.lanternTint)
            return LitShading.capLuminance(lit.glass(tint: tint, thicknessNm: look.filmMax, look: look,
                                                     variety: variety), cap: glassCap)
        case .prismLit, .prismDark:
            let tint: SIMD3<Double> = GlassShading.tint(white: frosted, colour: frosted, share: look.prismTint)
            let film: Double = look.filmMin + (look.filmMax - look.filmMin) * unit(height)
            return LitShading.capLuminance(lit.glass(tint: tint, thicknessNm: film, look: look, variety: variety),
                                           cap: part == .prismLit ? glassCap : darkGlassCap)
        case .badge:
            return LitShading.capLuminance(lit.lamp(self.hue(step: Double(hue)), albedo: albedo, core: look.badgeCore),
                                           cap: cap)
        case .pointerTurn:
            return LitShading.capLuminance(lit.lamp(frosted, albedo: albedo, core: look.pointerCore), cap: cap)
        case .warn:
            return LitShading.capLuminance(lit.lamp(warnColour(look: look), albedo: albedo, core: look.badgeCore),
                                           cap: cap)
        case .crystalRipe:
            return crystal(hue: hue, normal: normal, toViewer: toViewer, look: look, variety: variety)
        case .crownHeld, .crownBlaze:
            return crown(hue: hue, normal: normal, toViewer: toViewer, look: look, variety: variety,
                         solved: part == .crownBlaze)
        case .beam:
            let knots: OrchardBeamKnots = beam ?? OrchardBeamKnots.failed(hue: hue)
            let at: Double = beam == nil ? 1 : s
            let gain: Double = beamGain(s: at, knots: knots, look: look, variety: variety, beat: beat)
            let colour: SIMD3<Double> = lit.lamp(self.hue(step: knots.step(at: at)), albedo: lampAlbedo, core: gain)
            return knots.capped(at: at) ? LitShading.capLuminance(colour, cap: cap) : colour
        case .backdrop:
            return backdrop(q: 0, palette: .prism, look: look)
        }
    }

    /// The ripe crystal: lamp(levelled(h, 1), lampAlbedo, base, spec, fruitLevel), uncapped.
    ///
    /// Range: any hue (reduced modulo 12); luminance 0.564509 … 0.991054 without the specular at the standard values.
    /// Cost: O(1). Deterministic.
    public static func crystal(hue: Int, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: OrchardLook,
                               variety: OrchardVariety) -> SIMD3<Double> {
        Surface(normal: normal, toViewer: toViewer, look: look)
            .lamp(LitShading.levelled(self.hue(step: Double(hue)), luminance: 1), albedo: lampAlbedo,
                  core: look.fruitLevel(variety: variety))
    }

    /// The crown: the crystal's term at crownLevel, capped at 0.25 unless `solved`.
    ///
    /// Range: any hue (reduced modulo 12). Cost: O(1). Deterministic.
    public static func crown(hue: Int, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: OrchardLook,
                             variety: OrchardVariety, solved: Bool) -> SIMD3<Double> {
        let colour: SIMD3<Double> = Surface(normal: normal, toViewer: toViewer, look: look)
            .lamp(LitShading.levelled(self.hue(step: Double(hue)), luminance: 1), albedo: lampAlbedo,
                  core: look.crownLevel(variety: variety))
        return solved ? colour : LitShading.capLuminance(colour, cap: cap)
    }

    /// The beam core beamCore · `TravellingWave.gain(…)` · fade at `s`; the beat is reduced modulo the look's period
    /// first, as the GPU receives it.
    ///
    /// Range: 0 … beamCore · (1 + pulseAmplitude + rhythmAmplitude). Cost: O(1). Deterministic.
    public static func beamGain(s: Double, knots: OrchardBeamKnots, look: OrchardLook, variety: OrchardVariety,
                                beat: Int) -> Double {
        let reduced: Int = TravellingWave.reducedBeat(beat, period: look.beatPeriod)
        let wave: Double = TravellingWave.gain(core: 1, wave: look.pulseAmplitude,
                                               length: look.pulseLength(variety: variety),
                                               rhythm: look.rhythmAmplitude, position: s, beat: reduced,
                                               period: look.beatPeriod)
        return look.beamCore * wave * knots.fade(at: s, tailLevel: look.tailLevel)
    }

    /// The opacity of a class: `look.prismAlpha` for prismLit and prismDark, 1 for every other class. The fragment
    /// writes `vec4(encode(fit(colour)) * opacity, opacity)`. Cost: O(1). Deterministic.
    public static func opacity(_ part: OrchardPartClass, look: OrchardLook) -> Double {
        part == .prismLit || part == .prismDark ? look.prismAlpha : 1
    }

    /// The palette's backdrop at radius `q` (`RadialGradient.color(at:)`).
    ///
    /// Range: any q (non-finite counts as 0); every channel ≤ 0.05. Cost: O(1). Deterministic.
    public static func backdrop(q: Double, palette: OrchardPalette, look: OrchardLook) -> SIMD3<Double> {
        look.backdrop(palette).color(at: q)
    }

    /// `value` clamped to 0 … 1; 0 for a non-finite value. Cost: O(1). Deterministic.
    private static func unit(_ value: Double) -> Double {
        value.isFinite ? min(max(value, 0), 1) : 0
    }

    /// The shared light terms at one point, and the three materials built on them (uncapped). Range: any vectors.
    /// Cost: O(1). Deterministic.
    private struct Surface {
        let normal: SIMD3<Double>
        let toViewer: SIMD3<Double>
        let base: SIMD3<Double>
        let spec: SIMD3<Double>

        init(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: OrchardLook) {
            self.normal = normal
            self.toViewer = toViewer
            self.base = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
            self.spec = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                     light: look.light))
        }

        /// colour · albedo · base + spec.
        func matte(_ colour: SIMD3<Double>) -> SIMD3<Double> {
            colour * OrchardShading.albedo * base + spec
        }

        /// The shared lamp at this point.
        func lamp(_ colour: SIMD3<Double>, albedo: Double, core: Double) -> SIMD3<Double> {
            LitShading.lamp(colour: colour, albedo: albedo, base: base, specular: spec, core: core)
        }

        /// The shared glass at this point with a flat film of `thicknessNm`.
        func glass(tint: SIMD3<Double>, thicknessNm: Double, look: OrchardLook,
                   variety: OrchardVariety) -> SIMD3<Double> {
            GlassShading.colour(tint: tint, albedo: OrchardShading.albedo, lit: base, specular: spec, normal: normal,
                                toViewer: toViewer, rimPower: OrchardShading.rimPower,
                                rimIntensity: OrchardShading.rimIntensity, thicknessNm: thicknessNm,
                                filmIndex: look.filmIndex, filmStrength: look.filmShare(variety: variety),
                                edgePower: OrchardShading.filmEdgePower)
        }
    }
}

// MARK: - Highlight (R03-G17-06)

extension OrchardShading {
    /// The colour a highlight adds to a class: frosted for a prism body and a turning pointer, steel for a pinned
    /// pointer, the object's hue for lantern, badge and crystals, the warn colour for a bruised crystal, zero for
    /// ground, foliage, beams, crowns and backdrop.
    ///
    /// Range: any hue (reduced modulo 12) and a checked look; channels 0 … 1. Cost: O(1). Deterministic.
    public static func highlightRole(_ part: OrchardPartClass, hue: Int, look: OrchardLook) -> SIMD3<Double> {
        switch part {
        case .prismLit, .prismDark, .pointerTurn: return frosted
        case .pointerPinned: return steel
        case .lantern, .badge, .crystalRipe, .crystalDark: return self.hue(step: Double(hue))
        case .warn: return warnColour(look: look)
        case .ground, .foliage, .beam, .crownHeld, .crownBlaze, .backdrop: return .zero
        }
    }

    /// A class's colour with a highlight of `strength` added to `plain`, the value of `colour(…)`: capped classes
    /// cap(plain + role · k, 0.40), the ripe crystal `LitShading.saturatedIfWhite(plain + role · k, role:)`. A class
    /// whose role is zero is never highlighted and returns `plain` itself.
    ///
    /// Range: `strength` is reduced by `SelectionHighlight.strength`; 0 returns `plain` itself. The raised cap is
    /// `SelectionHighlight.raisedCap` of the largest class cap ``cap`` (0.25), so 0.40 for every capped class.
    /// Cost: O(1). Deterministic.
    public static func highlighted(_ plain: SIMD3<Double>, part: OrchardPartClass, hue: Int, look: OrchardLook,
                                   strength: Double) -> SIMD3<Double> {
        let k: Double = SelectionHighlight<Int>.strength(strength)
        let role: SIMD3<Double> = highlightRole(part, hue: hue, look: look)
        guard k > 0, role != SIMD3<Double>.zero else { return plain }
        let raised: SIMD3<Double> = plain + role * k
        if part == .crystalRipe { return LitShading.saturatedIfWhite(raised, role: role) }
        return LitShading.capLuminance(raised, cap: SelectionHighlight<Int>.raisedCap(cap))
    }
}
