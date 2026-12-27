// AuroraGeodeShading — feature R03-G23-05 T-R03G2305-008, 013, 020, 025, 030 (agent C) (FR-R03G2305-001 … 007, 009,
// 010; spec §Surface classes, §Constants with rulings R1, R2, R5 and R6; data-model.md §Derived values; contracts
// specs/r03-g23-05-glsl-lighting-and-post-processing-v/contracts/look.md and contracts/shaders.md). The CPU twin of the
// Aurora Geode programs, built on the shared terms only: `LitShading` (base, specular, lamp, levelled, luminance cap,
// fit, encode), `GlassShading` (tint, glass colour with film), `TravellingWave` (breath, shimmer, drift of the caustic
// lines) and `RadialGradient`. The GLSL mirrors it term by term (parity 2/255 per channel, moved vertices within
// 0.5 px) and reads its constants from here, so every value has one owner; the numbers of the scene are read from the
// scene compiler, whose own are internal.
//
// Every colour is linear before fit and encode unless its comment says encoded.
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// What every class of the twin reads: the surface, the eye, the look and the beat.
///
/// Range: values are not checked here; the look and the variety are checked types. Cost: O(1). Deterministic.
public struct AuroraGeodeShadeInputs: Sendable, Equatable {
    /// The surface normal, any length; a zero one takes the shared guard. Classes without a lit term ignore it.
    public var normal: SIMD3<Double>
    /// The direction from the surface to the eye, any length.
    public var toViewer: SIMD3<Double>
    /// The tier's look.
    public var look: AuroraGeodeLook
    /// The level's palette.
    public var palette: AuroraGeodePalette
    /// The level's variety.
    public var variety: AuroraGeodeVariety
    /// The frame index, any integer; every class reduces it by the beat period of `look` and `variety`.
    public var beat: Int

    /// The values as given. Range: unchecked. Cost: O(1). Deterministic.
    public init(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: AuroraGeodeLook, palette: AuroraGeodePalette,
                variety: AuroraGeodeVariety, beat: Int) {
        self.normal = normal
        self.toViewer = toViewer
        self.look = look
        self.palette = palette
        self.variety = variety
        self.beat = beat
    }
}

/// The CPU twin of the Aurora Geode GLSL, term by term, in Double; the one owner of the look's constants.
///
/// Range: any finite inputs. Cost: O(1) per call unless a function says otherwise; no allocation beyond the palette's
/// five linear stops. Deterministic: no clock, random source or global state.
public enum AuroraGeodeShading {
    // MARK: The 24 encoded constants

    /// Linear clear glass: the colour of the pins and of the dark frame. The first of the 24 encoded constants.
    public static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// Linear steel: the ground of the plate's warning tint.
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// Linear slate: the bed, the ground of the slab's tint, the dots and the mark on the plate.
    public static let slate: SIMD3<Double> = SIMD3<Double>(0.10, 0.11, 0.13)
    /// Linear warning red, only ever mixed into steel.
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// The bed's luminance cap, 0.05; also the luminance of a ring at share 0.
    public static let bedCap: Double = 0.05
    /// The bare slab's luminance cap, 0.04.
    public static let slabCap: Double = 0.04
    /// The luminance cap of the slab at a trace's centre on a bright line, 0.10.
    public static let traceCap: Double = 0.10
    /// A pane's luminance cap, 0.15.
    public static let paneCap: Double = 0.15
    /// A pin's luminance cap, 0.12.
    public static let pinCap: Double = 0.12
    /// The luminance cap of a dot and of the mark on the plate, 0.04.
    public static let darkCap: Double = 0.04
    /// The largest luminance of a sign, 0.25; also what a glow's soft start must exceed.
    public static let signCap: Double = 0.25
    /// The albedo of slab and panes, 0.30 (ruling R5).
    public static let glassAlbedo: Double = 0.30
    /// The glass rim's exponent, 2.5.
    public static let rimPower: Double = 2.5
    /// The glass rim's intensity, 0.35.
    public static let rimIntensity: Double = 0.35
    /// The film's edge power, 0: the film covers the whole pane.
    public static let filmEdgePower: Double = 0
    /// The glow threshold of tiers 0 … 2, 0.55.
    public static let glowThreshold: Double = 0.55
    /// How far the vertex stage lifts every curtain mark, 0.40 world units.
    public static let markLift: Double = 0.40
    /// How far the vertex stage lifts the plate, 0.19 world units.
    public static let plateLift: Double = 0.19
    /// How much wider than built the plate is drawn, 1.6, in x and z only (ruling R6).
    public static let plateScale: Double = 1.6
    /// The height of a light's dots, 0.84 world units.
    public static let dotHeight: Double = 0.84
    /// The offset of a dot from the light's axis in x and in z, 0.09 world units.
    public static let dotOffset: Double = 0.09
    /// How much larger than its built pip a dot is drawn, 1.25.
    public static let dotScale: Double = 1.25
    /// The length of a drawn-in rod from the light's centre, 0.45 world units.
    public static let stubRadius: Double = 0.45
    /// How far the vertex stage lowers the verdict's frame, 0.10 world units (ruling R1).
    public static let frameDrop: Double = 0.10
    /// The 24 constants above in encoding order, four of them vectors, for `LookEncoding.constantsLine`.
    public static let constants: [LookConstant] = [
        .color(frosted), .color(steel), .color(slate), .color(red), .scalar(bedCap), .scalar(slabCap),
        .scalar(traceCap), .scalar(paneCap), .scalar(pinCap), .scalar(darkCap), .scalar(signCap),
        .scalar(glassAlbedo), .scalar(rimPower), .scalar(rimIntensity), .scalar(filmEdgePower),
        .scalar(glowThreshold), .scalar(markLift), .scalar(plateLift), .scalar(plateScale), .scalar(dotHeight),
        .scalar(dotOffset), .scalar(dotScale), .scalar(stubRadius), .scalar(frameDrop),
    ]

    // MARK: Six numbers that are not encoded

    /// The lamp albedo of pins and dots, 0.30. Not encoded.
    public static let lampAlbedo: Double = 0.30
    /// The emitted core of a pin, 0.10. Not encoded.
    public static let pinCore: Double = 0.10
    /// The emitted core of a dot, 0. Not encoded.
    public static let dotCore: Double = 0
    /// A matched curtain's share toward the light at its top, 0.35. Not encoded.
    public static let auroraTint: Double = 0.35
    /// A bead's share from the light toward its band, 0.5. Not encoded.
    public static let beadTint: Double = 0.5
    /// The plate's share from steel toward red, 0.8. Not encoded.
    public static let plateTint: Double = 0.8

    // MARK: Ten numbers of the scene compiler

    /// The compiler's `bedTop` (0.10); the bed's top is y ≥ this − 1e-4. Not encoded.
    public static let bedTop: Double = AuroraGeodeSceneCompiler.bedTop
    /// The foot of a curtain, the compiler's `curtainY` − `curtainHeight` ÷ 2 (0.12). Not encoded.
    public static let curtainFoot: Double = AuroraGeodeSceneCompiler.curtainY
        - AuroraGeodeSceneCompiler.curtainHeight / 2
    /// The compiler's `curtainHeight` (0.90). Not encoded.
    public static let curtainHeight: Double = AuroraGeodeSceneCompiler.curtainHeight
    /// The compiler's `lanePitch` (0.30) between two bands. Not encoded.
    public static let lanePitch: Double = AuroraGeodeSceneCompiler.lanePitch
    /// Where a rod starts, off its light's centre: the compiler's `rodStart` (0.28). Not encoded.
    public static let rodStart: Double = AuroraGeodeSceneCompiler.rodStart
    /// The built height of pip 0, the compiler's `pipBase` (0.95). Not encoded.
    public static let pipBase: Double = AuroraGeodeSceneCompiler.pipBase
    /// The built rise from pip to pip, the compiler's `pipRise` (0.10). Not encoded.
    public static let pipRise: Double = AuroraGeodeSceneCompiler.pipRise
    /// The built centre height of a curtain mark, the compiler's `curtainMarkY` (1.05). Not encoded.
    public static let markHeight: Double = AuroraGeodeSceneCompiler.curtainMarkY
    /// The built centre height of the frame, midway between the compiler's `frameBottom` and `frameTop` (0.23). Not
    /// encoded.
    public static let frameHeight: Double = (AuroraGeodeSceneCompiler.frameBottom
        + AuroraGeodeSceneCompiler.frameTop) / 2
    /// The built centre height of the plate, the compiler's `diamondY` (1.20). Not encoded.
    public static let plateHeight: Double = AuroraGeodeSceneCompiler.diamondY

    // MARK: Bed, slab, panes and pins

    /// The bed: cap(lamp(slate, bedAlbedo, bedCore), 0.05). `position` picks the normal: (0, 1, 0) where y ≥ `bedTop` −
    /// 1e-4, else the horizontal direction away from the axis, (0, 1, 0) on the axis; `inputs.normal` is ignored.
    ///
    /// Range: luminance at most `bedCap`. Cost: O(1). Deterministic.
    public static func bed(position: SIMD3<Double>, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        let look: AuroraGeodeLook = inputs.look
        var normal: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let square: Double = position.x * position.x + position.z * position.z
        if position.y < bedTop - 1e-4, square >= LitShading.zeroLengthSquared {
            normal = SIMD3<Double>(position.x, 0, position.z)
        }
        return lamp(slate, albedo: look.bedAlbedo, core: look.bedCore, cap: bedCap, normal: normal, inputs: inputs)
    }

    /// The distance of a slab point to the nearest facet plane: the least of the eight distances of `states.facets`
    /// less the point's reach along that facet's outward compass direction. An absent facet has the distance 1,000.
    ///
    /// Range: 0 … 5 inside a crystal, slightly below 0 on its border. Cost: O(8). Deterministic.
    public static func facetDistance(x: Double, z: Double, states: AuroraGeodeStateUniforms) -> Double {
        var least: Double = Double.greatestFiniteMagnitude
        for facet in 0..<min(8, states.facets.count) {
            let out: SIMD2<Double> = compass(facet)
            least = min(least, Double(states.facets[facet]) - (x * out.x + z * out.y))
        }
        return least
    }

    /// The largest weighted trace at a slab point: over the paths i = 3 · light + band, clamp(1 − distance ÷
    /// traceWidth, 0, 1)² times the light's weight, and the rod colour of that band at the nearest point of its path.
    /// The first largest one wins; where no trace reaches, the weight and the colour are 0.
    ///
    /// Range: weight 0 … 1. Cost: O(12). Deterministic.
    public static func trace(x: Double, z: Double, states: AuroraGeodeStateUniforms, inputs: AuroraGeodeShadeInputs)
        -> (weight: Double, colour: SIMD3<Double>) {
        let rows: [Float] = states.paths
        guard rows.count >= 36 else { return (0, .zero) }
        var best: Double = 0
        var band: Int = 0
        var share: Double = 0
        for path in 0..<12 {
            let light: Int = path / 3
            let weight: Double = Double(rows[32 + light])
            guard weight > 0 else { continue }
            let start: SIMD2<Double> = SIMD2<Double>(Double(rows[2 * light]), Double(rows[2 * light + 1]))
            let exit: SIMD2<Double> = SIMD2<Double>(Double(rows[8 + 2 * path]), Double(rows[9 + 2 * path]))
            let way: SIMD2<Double> = exit - start
            let offset: SIMD2<Double> = SIMD2<Double>(x, z) - start
            let square: Double = max((way * way).sum(), LitShading.zeroLengthSquared)
            let along: Double = min(max((offset * way).sum() / square, 0), 1)
            let gap: SIMD2<Double> = offset - way * along
            let near: Double = min(max(1 - (gap * gap).sum().squareRoot() / inputs.look.traceWidth, 0), 1)
            let value: Double = near * near * weight
            if value > best {
                best = value
                band = path % 3
                share = along
            }
        }
        guard best > 0 else { return (0, .zero) }
        return (best, rod(band: band, share: share, inputs: inputs))
    }

    /// The slab under a trace of weight `trace` and colour `colour`, `facetDistance` from the nearest facet: the glass
    /// of tint(slate, crystal, slabTint) plus trace · line · traceCore · colour, capped at 0.04 + 0.06 · trace · line
    /// (ruling R2). Weight 0 is the bare slab, which shows no line.
    ///
    /// Range: luminance at most `slabCap` … `traceCap`. Cost: O(1). Deterministic.
    public static func slab(trace: Double, colour: SIMD3<Double>, facetDistance: Double,
                            inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        let look: AuroraGeodeLook = inputs.look
        let tint: SIMD3<Double> = GlassShading.tint(white: slate, colour: look.colours(inputs.palette)[4],
                                                    share: look.slabTint)
        let bare: SIMD3<Double> = glass(tint, thickness: look.filmMin, film: 0, inputs: inputs)
        let lit: Double = trace * line(facetDistance: facetDistance, inputs: inputs)
        return LitShading.capLuminance(bare + colour * (lit * look.traceCore),
                                       cap: slabCap + (traceCap - slabCap) * lit)
    }

    /// The pane of facet k = `facet` (compass index 0 … 7): the crystal's glass with a film of filmMin + (filmMax −
    /// filmMin) · k ÷ 7 nm at the strength filmShare · facetSheen, capped at 0.15.
    ///
    /// Range: luminance at most `paneCap`. Cost: O(1). Deterministic.
    public static func pane(facet: Int, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        let look: AuroraGeodeLook = inputs.look
        let thickness: Double = look.filmMin + (look.filmMax - look.filmMin) * Double(facet) / 7
        return LitShading.capLuminance(glass(look.colours(inputs.palette)[4], thickness: thickness,
                                             film: look.filmShare * inputs.variety.facetSheen, inputs: inputs),
                                       cap: paneCap)
    }

    /// A lattice pin: cap(lamp(frosted, 0.30, 0.10), 0.12). Range: luminance at most `pinCap`. Cost: O(1).
    /// Deterministic.
    public static func pin(inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        lamp(frosted, albedo: lampAlbedo, core: pinCore, cap: pinCap, normal: inputs.normal, inputs: inputs)
    }

    /// A light's dot, and the mark on the plate: cap(lamp(slate, 0.30, 0), 0.04). Range: luminance at most `darkCap`.
    /// Cost: O(1). Deterministic.
    public static func dark(inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        lamp(slate, albedo: lampAlbedo, core: dotCore, cap: darkCap, normal: inputs.normal, inputs: inputs)
    }

    // MARK: Signs, lights and rays

    /// The badge of `band` with the lit weight `weight`: the band's colour at the luminance signLevel + (badgeLevel ·
    /// breath − signLevel) · weight.
    ///
    /// Range: `band` 0 … 2; luminance 0.25 at weight 0, 0.665 … 0.735 at 1 (standard looks). Cost: O(1).
    /// Deterministic.
    public static func badge(band: Int, weight: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        let look: AuroraGeodeLook = inputs.look
        let level: Double = look.signLevel + (look.badgeLevel * breath(inputs) - look.signLevel) * weight
        return LitShading.levelled(look.colours(inputs.palette)[band], luminance: level)
    }

    /// A light, free or locked: the light's colour at sourceLevel · breath. Range: luminance 0.589 … 0.651 (standard
    /// looks). Cost: O(1). Deterministic.
    public static func source(inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        LitShading.levelled(inputs.look.colours(inputs.palette)[3],
                            luminance: inputs.look.sourceLevel * breath(inputs))
    }

    /// A rod of `band` at the share `share` of its whole path from the light's centre: tint(light, band, share) at
    /// rodLevel.
    ///
    /// Range: `band` 0 … 2, `share` 0 … 1; luminance rodLevel at every share. Cost: O(1). Deterministic.
    public static func rod(band: Int, share: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        towardBand(band, share: share, level: inputs.look.rodLevel, inputs: inputs)
    }

    /// The mark of `band` on a rod or over a curtain: the band's colour at signLevel. Range: `band` 0 … 2. Cost: O(1).
    /// Deterministic.
    public static func sign(band: Int, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        LitShading.levelled(inputs.look.colours(inputs.palette)[band], luminance: inputs.look.signLevel)
    }

    /// The corner bead of `band`: tint(light, band, 0.5) at beadLevel · breath. Range: `band` 0 … 2; luminance 0.589 …
    /// 0.651 (standard looks). Cost: O(1). Deterministic.
    public static func bead(band: Int, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        towardBand(band, share: beadTint, level: inputs.look.beadLevel * breath(inputs), inputs: inputs)
    }

    // MARK: Curtains

    /// A matched curtain of `band` at the height share `height`, before its opacity: tint(band, light, 0.35 · height)
    /// at auroraLevel · causticGlow · breath.
    ///
    /// Range: `band` 0 … 2, `height` 0 … 1; luminance 0.5624 … 0.9324 (standard looks). Cost: O(1). Deterministic.
    public static func aurora(band: Int, height: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        let look: AuroraGeodeLook = inputs.look
        let stops: [SIMD3<Double>] = look.colours(inputs.palette)
        let level: Double = look.auroraLevel * inputs.variety.causticGlow * breath(inputs)
        return LitShading.levelled(GlassShading.tint(white: stops[band], colour: stops[3], share: auroraTint * height),
                                   luminance: level)
    }

    /// A stray curtain of `band` inside a bar, before its opacity: the band's colour at strayLevel. Range: `band` 0 …
    /// 2. Cost: O(1). Deterministic.
    public static func stray(band: Int, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        LitShading.levelled(inputs.look.colours(inputs.palette)[band], luminance: inputs.look.strayLevel)
    }

    /// A curtain's encoded colour and its opacity (alphaTop + (alphaFoot − alphaTop)(1 − height)^alphaPower) · shimmer
    /// · `weight`. A stray curtain shows only its bars, fract(height · strayBars) < barShare; its gaps have the colour
    /// and the opacity 0. The shimmer changes the opacity only.
    ///
    /// Range: `band` 0 … 2, `height` clamped to 0 … 1, `weight` 0 … 1; opacity 0 … alphaFoot. Cost: O(1).
    /// Deterministic.
    public static func curtain(band: Int, height: Double, matched: Bool, weight: Double,
                               inputs: AuroraGeodeShadeInputs) -> (colour: SIMD3<Double>, opacity: Double) {
        let look: AuroraGeodeLook = inputs.look
        let v: Double = min(max(height, 0), 1)
        let bar: Double = v * look.strayBars
        guard matched || bar - bar.rounded(.down) < look.barShare else { return (.zero, 0) }
        let profile: Double = look.alphaTop + (look.alphaFoot - look.alphaTop) * pow(1 - v, look.alphaPower)
        let period: Int = look.beatPeriod(variety: inputs.variety)
        let half: Double = look.shimmer / 2
        let gain: Double = TravellingWave.gain(core: 1 - half, wave: half, length: 1, rhythm: 0,
                                               position: (Double(band) + 0.5) / 3,
                                               beat: TravellingWave.reducedBeat(inputs.beat, period: period),
                                               period: period)
        let colour: SIMD3<Double> = matched ? aurora(band: band, height: v, inputs: inputs)
            : stray(band: band, inputs: inputs)
        return (encoded(colour), profile * gain * weight)
    }

    /// One encoded curtain `front` of opacity `opacity` over the encoded background `back`: front · opacity + back · (1
    /// − opacity), the premultiplied blend of the translucent class.
    ///
    /// Range: 0 … 1 for such inputs. Cost: O(1). Deterministic.
    public static func over(front: SIMD3<Double>, opacity: Double, back: SIMD3<Double>) -> SIMD3<Double> {
        front * opacity + back * (1 - opacity)
    }

    // MARK: Verdict, backdrop and output

    /// The solved ring at the verdict's share `share`: the light's colour at 0.05 + (ringLevel · breath − 0.05) ·
    /// share.
    ///
    /// Range: `share` 0 … 1; luminance 0.05 … 0.693 (standard looks). Cost: O(1). Deterministic.
    public static func ring(share: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        let level: Double = bedCap + (inputs.look.ringLevel * breath(inputs) - bedCap) * share
        return LitShading.levelled(inputs.look.colours(inputs.palette)[3], luminance: level)
    }

    /// The frame around the first dark badge: frosted at signLevel, without glow. Range: luminance signLevel. Cost:
    /// O(1). Deterministic.
    public static func frame(inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        LitShading.levelled(frosted, luminance: inputs.look.signLevel)
    }

    /// The plate under the first stray mark: tint(steel, red, 0.8) at signLevel, without glow. Range: luminance
    /// signLevel, linear red share 0.610. Cost: O(1). Deterministic.
    public static func plate(inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        LitShading.levelled(GlassShading.tint(white: steel, colour: red, share: plateTint),
                            luminance: inputs.look.signLevel)
    }

    /// The palette's backdrop at the shared radial coordinate q, linear: `RadialGradient.color(at:)`. Range: channels
    /// at most 0.05; any q. Cost: O(1). Deterministic.
    public static func backdrop(at q: Double, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        inputs.look.backdrop(inputs.palette).color(at: q)
    }

    /// `LitShading.fitted`, then `LitShading.encode`: the last step of every class. Range: sRGB channels 0 … 1. Cost:
    /// O(1). Deterministic.
    public static func encoded(_ colour: SIMD3<Double>) -> SIMD3<Double> {
        LitShading.encode(LitShading.fitted(colour))
    }

    // MARK: Moved vertices

    /// The drawn position of a vertex of a coded part, the twin of the three vertex stages; `index` is the light of a
    /// source or fan and is ignored by the other kinds.
    ///
    /// - source: code 0 moves by drawn − built place; code 1 + j moves about pip j's own centre, 1.25 times as large,
    ///   to dot j of the light's number.
    /// - fan: a rod's distances along its ray are mapped linearly from 0.28 … full to 0.28 … now, now = 0.45 + (full −
    ///   0.45) · growth, then the ray is turned and set to the drawn place; its mark moves with the rod's middle and
    ///   keeps its orientation; a bead scales by growth about its exit point.
    /// - marks: scaled by the weight of their lane about their centre, then + 0.40 in y.
    /// - verdict: the frame − 0.10 and the plate + 0.19 in y, the plate 1.6 times as wide in x and z only, both scaled
    ///   by the verdict's share about their built centre; the ring stays.
    ///
    /// Every other kind, a code past the part's runs and a light without its rows keep their position (a mark past its
    /// lanes is still lifted). At growth 1 without a turn or a walk, and at weight 1, the resting position is exact.
    ///
    /// Range: any vertex of a compiled part. Cost: O(1). Deterministic.
    public static func moved(position: SIMD3<Double>, kind: AuroraGeodeDrawKind, index: Int, code: Int,
                             states: AuroraGeodeStateUniforms) -> SIMD3<Double> {
        switch kind {
        case .source: return movedSource(position, light: index, code: code, states: states)
        case .fan: return movedFan(position, light: index, code: code, states: states)
        case .marks: return movedMark(position, code: code, states: states)
        case .verdict: return movedVerdict(position, state: states.verdict)
        case .ground, .crystal, .panes, .lattice, .target, .curtains: return position
        }
    }
}

// MARK: - Shared terms of the classes

extension AuroraGeodeShading {
    /// The breath 1 + rhythm · sin(2π · beat ÷ period). Range: 1 ± rhythm. Cost: O(1). Deterministic.
    static func breath(_ inputs: AuroraGeodeShadeInputs) -> Double {
        let period: Int = inputs.look.beatPeriod(variety: inputs.variety)
        return TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm: inputs.look.rhythm, position: 0,
                                   beat: TravellingWave.reducedBeat(inputs.beat, period: period), period: period)
    }

    /// The caustic line at `facetDistance`: 1 − s · (1 − (0.5 + 0.5 cos(2π(e ÷ causticPitch − beat ÷
    /// period)))^causticSharp) with s = causticShare · min(causticGlow, 1 ÷ causticShare); 1 when causticShare is 0.
    /// The cosine is the shared wave's sine a quarter of a pitch further on.
    ///
    /// Range: 0 … 1. Cost: O(1). Deterministic.
    static func line(facetDistance: Double, inputs: AuroraGeodeShadeInputs) -> Double {
        let look: AuroraGeodeLook = inputs.look
        guard look.causticShare > 0 else { return 1 }
        let period: Int = look.beatPeriod(variety: inputs.variety)
        let wave: Double = TravellingWave.gain(core: 0.5, wave: 1, length: look.causticPitch, rhythm: 0,
                                               position: facetDistance + look.causticPitch / 4,
                                               beat: TravellingWave.reducedBeat(inputs.beat, period: period),
                                               period: period)
        let strength: Double = look.causticShare * min(inputs.variety.causticGlow, 1 / look.causticShare)
        return 1 - strength * (1 - pow(max(wave, 0), look.causticSharp))
    }

    /// cap(lamp(colour, albedo, core), cap) under the look's light. Range: luminance at most `cap`. Cost: O(1).
    /// Deterministic.
    private static func lamp(_ colour: SIMD3<Double>, albedo: Double, core: Double, cap: Double,
                             normal: SIMD3<Double>, inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        let light: LitLight = inputs.look.light
        let shine: Double = LitShading.specular(normal: normal, toViewer: inputs.toViewer, light: light)
        let lit: SIMD3<Double> = LitShading.lamp(
            colour: colour, albedo: albedo,
            base: LitShading.base(normal: normal, toViewer: inputs.toViewer, light: light),
            specular: SIMD3<Double>(repeating: shine), core: core)
        return LitShading.capLuminance(lit, cap: cap)
    }

    /// The uncapped shared glass colour of `tint` with a film of `thickness` nm at the strength `film`. Range:
    /// channels ≥ 0. Cost: O(1). Deterministic.
    private static func glass(_ tint: SIMD3<Double>, thickness: Double, film: Double,
                              inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        let look: AuroraGeodeLook = inputs.look
        let shine: Double = LitShading.specular(normal: inputs.normal, toViewer: inputs.toViewer, light: look.light)
        return GlassShading.colour(
            tint: tint, albedo: glassAlbedo,
            lit: LitShading.base(normal: inputs.normal, toViewer: inputs.toViewer, light: look.light),
            specular: SIMD3<Double>(repeating: shine), normal: inputs.normal, toViewer: inputs.toViewer,
            rimPower: rimPower, rimIntensity: rimIntensity, thicknessNm: thickness, filmIndex: look.filmIndex,
            filmStrength: film, edgePower: filmEdgePower)
    }

    /// tint(light, band's colour, share) at the luminance `level`. Range: `band` 0 … 2. Cost: O(1). Deterministic.
    private static func towardBand(_ band: Int, share: Double, level: Double,
                                   inputs: AuroraGeodeShadeInputs) -> SIMD3<Double> {
        let stops: [SIMD3<Double>] = inputs.look.colours(inputs.palette)
        return LitShading.levelled(GlassShading.tint(white: stops[3], colour: stops[band], share: share),
                                   luminance: level)
    }
}

// MARK: - The vertex stages

extension AuroraGeodeShading {
    /// The outward unit direction (x, z) of compass index `direction`, wrapped into 0 … 7: the compiler's own compass
    /// vector. Range: any integer. Cost: O(1). Deterministic.
    static func compass(_ direction: Int) -> SIMD2<Double> {
        let out: Vec3 = AuroraGeodeSceneCompiler.compassVector(((direction % 8) + 8) % 8)
        return SIMD2<Double>(out.x, out.z)
    }

    /// The place (x, z) of dot `dot` of `count` dots about the light's centre: the faces of a die on the lattice of
    /// `dotOffset`. Range: `count` 1 … 4, `dot` 0 ..< count; zero otherwise. Cost: O(1). Deterministic.
    static func dotPlace(_ dot: Int, of count: Int) -> SIMD2<Double> {
        let o: Double = dotOffset
        guard dot >= 0, dot < count, count > 1 else { return .zero }
        switch dot {
        case 0: return SIMD2<Double>(-o, o)
        case 1: return SIMD2<Double>(o, -o)
        case 2: return count == 3 ? .zero : SIMD2<Double>(-o, -o)
        default: return SIMD2<Double>(o, o)
        }
    }

    /// The row of light `light` in `homes`: its built and its drawn place (x, z); nil without a row. Range: any
    /// index. Cost: O(1). Deterministic.
    private static func home(_ light: Int, _ states: AuroraGeodeStateUniforms)
        -> (built: SIMD2<Double>, drawn: SIMD2<Double>)? {
        guard light >= 0, states.homes.count >= 4 * light + 4 else { return nil }
        let row: Int = 4 * light
        return (built: SIMD2<Double>(Double(states.homes[row]), Double(states.homes[row + 1])),
                drawn: SIMD2<Double>(Double(states.homes[row + 2]), Double(states.homes[row + 3])))
    }

    /// The source stage: see `moved`. Range: any. Cost: O(1). Deterministic.
    private static func movedSource(_ position: SIMD3<Double>, light: Int, code: Int,
                                    states: AuroraGeodeStateUniforms) -> SIMD3<Double> {
        guard let place = home(light, states), code >= 0, code <= light + 1 else { return position }
        guard code > 0 else {
            let walk: SIMD2<Double> = place.drawn - place.built
            return SIMD3<Double>(position.x + walk.x, position.y, position.z + walk.y)
        }
        let dot: Int = code - 1
        let pip: SIMD3<Double> = SIMD3<Double>(place.built.x, pipBase + pipRise * Double(dot), place.built.y)
        let offset: SIMD2<Double> = dotPlace(dot, of: light + 1)
        let centre: SIMD3<Double> = SIMD3<Double>(place.drawn.x + offset.x, dotHeight, place.drawn.y + offset.y)
        return centre + (position - pip) * dotScale
    }

    /// The fan stage: see `moved`. Range: any. Cost: O(1). Deterministic.
    private static func movedFan(_ position: SIMD3<Double>, light: Int, code: Int,
                                 states: AuroraGeodeStateUniforms) -> SIMD3<Double> {
        guard let place = home(light, states), states.poses.indices.contains(light),
              states.rods.count >= 4 * light + 4, code >= 0, code < 12, code % 4 < 3 else { return position }
        let pose: AuroraGeodeLightPose = states.poses[light]
        let walk: SIMD2<Double> = place.drawn - place.built
        guard pose.growth != 1 || pose.sine != 0 || pose.cosine != 1 || walk != .zero else { return position }
        let band: Int = code % 4
        let ray: SIMD2<Double> = compass(Int(states.rods[4 * light + 3]) + band - 1)
        let full: Double = Double(states.rods[4 * light + band])
        if code >= 8 {
            let exit: SIMD2<Double> = place.built + ray * full
            let centre: SIMD3<Double> = SIMD3<Double>(exit.x, AuroraGeodeSceneCompiler.lightHeight, exit.y)
            return centre + (position - centre) * pose.growth
        }
        let now: Double = stubRadius + (full - stubRadius) * pose.growth
        let turned: SIMD2<Double> = turn(ray, pose)
        let offset: SIMD2<Double> = SIMD2<Double>(position.x, position.z) - place.built
        if code >= 4 {
            let middle: SIMD2<Double> = offset - ray * ((rodStart + full) / 2)
            let drawn: SIMD2<Double> = place.drawn + turned * ((rodStart + now) / 2) + middle
            return SIMD3<Double>(drawn.x, position.y, drawn.y)
        }
        let along: Double = (offset * ray).sum()
        let across: SIMD2<Double> = offset - ray * along
        let length: Double = rodStart + (along - rodStart) * (now - rodStart) / (full - rodStart)
        let drawn: SIMD2<Double> = place.drawn + turned * length + turn(across, pose)
        return SIMD3<Double>(drawn.x, position.y, drawn.y)
    }

    /// `vector` (x, z) turned counter-clockwise as seen from above by the pose's angle. Range: any. Cost: O(1).
    /// Deterministic.
    private static func turn(_ vector: SIMD2<Double>, _ pose: AuroraGeodeLightPose) -> SIMD2<Double> {
        SIMD2<Double>(vector.x * pose.cosine + vector.y * pose.sine, vector.y * pose.cosine - vector.x * pose.sine)
    }

    /// The weight of the lane with code 3 · facet + band: 1 for both snapshots, r or g for one of them, 0 for an
    /// absent lane; nil past the 24 lanes. Range: any code. Cost: O(1). Deterministic.
    static func laneWeight(code: Int, states: AuroraGeodeStateUniforms) -> Double? {
        guard code >= 0, code < 24, states.lanes.count >= 32, states.shares.count >= 2 else { return nil }
        let digit: Int = (Int(states.lanes[4 * (code / 3) + 2]) >> (3 * (code % 3))) & 7
        guard digit > 0 else { return 0 }
        switch (digit - 1) % 3 {
        case 0: return 1
        case 1: return Double(states.shares[0])
        default: return Double(states.shares[1])
        }
    }

    /// The mark stage: see `moved`. Range: any. Cost: O(1). Deterministic.
    private static func movedMark(_ position: SIMD3<Double>, code: Int,
                                  states: AuroraGeodeStateUniforms) -> SIMD3<Double> {
        let lift: SIMD3<Double> = SIMD3<Double>(0, markLift, 0)
        guard let weight = laneWeight(code: code, states: states), weight != 1 else { return position + lift }
        let row: Int = 4 * (code / 3)
        let out: SIMD2<Double> = compass(code / 3)
        let lane: Double = Double(code % 3 - 1) * lanePitch
        // Along a facet, counter-clockwise from above: the outward direction (x, z) turned to (z, −x).
        let centre: SIMD3<Double> = SIMD3<Double>(Double(states.lanes[row]) + out.y * lane, markHeight,
                                                  Double(states.lanes[row + 1]) - out.x * lane)
        return centre + (position - centre) * weight + lift
    }

    /// The verdict stage: see `moved`. Range: any. Cost: O(1). Deterministic.
    private static func movedVerdict(_ position: SIMD3<Double>, state: AuroraGeodeVerdictState) -> SIMD3<Double> {
        switch state.kind {
        case .none, .ring: return position
        case .frame:
            let centre: SIMD3<Double> = SIMD3<Double>(state.x, frameHeight, state.z)
            return centre + (position - centre) * state.share - SIMD3<Double>(0, frameDrop, 0)
        case .plate:
            let centre: SIMD3<Double> = SIMD3<Double>(state.x, plateHeight, state.z)
            let size: SIMD3<Double> = SIMD3<Double>(plateScale, 1, plateScale) * state.share
            return centre + (position - centre) * size + SIMD3<Double>(0, plateLift, 0)
        }
    }
}
