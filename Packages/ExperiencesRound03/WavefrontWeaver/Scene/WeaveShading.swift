// WeaveShading — feature R03-G18-05 T-R03G1805-009, 013, 017, 021 (agent A) (FR-R03G1805-001, 003 … 006, 008;
// data-model.md §Class selection; research D4, D8, D9; contract
// specs/r03-g18-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin of every Wavefront Weaver
// program, on the shared terms only: `LitShading` (base, specular, lamp, luminance cap), `GlassShading` (tint, glass
// colour), `HueWheel.z12`, `TravellingWave` and `RadialGradient`. The GLSL mirrors it term by term (parity 2/255 per
// channel) and reads its constants from here, so every value has one owner.
//
// With base and spec the shared terms at the look's light, h the source's hue, lamp(c, a, k) the shared lamp,
// matte(c) = c · albedo · base + spec, glass(t) the shared glass at albedo 0.30, rim 2.5 / shellRim and no film,
// warn = `warnColour(look:)` and w = (v + 1) ÷ 2:
// - bed, rock, frameQuiet, handLocked: matte(seabed, stone, steel, steel), cap 0.07;
// - ringDark, ringLit: lamp(pearl, 0.30, ringDim), cap 0.07 and 0.25; ringBlaze: lamp(pearl, 0.30, ringCore);
// - frameBurning, nodeFault: lamp(warn, 0.30, ringDim), cap 0.25;
// - bodyBall: glass(tint(frosted, h, bodyTint)), cap 0.20; bodyBlock: matte(tint(steel, h, blockTint)), cap 0.07;
// - oscillator: lamp(h, 0.15, oscCore · gain), cap 0.25; handTurn: lamp(frosted, 0.30, handCore), cap 0.25;
// - shell: glass(tint(ramp(v), h, shellHueShare)) + ramp(v) · shellGlow · w · gain, cap 0.25, with `opacity(…)`;
// - nodeBead: lamp(pearl, 0.15, nodeCore · nodeGlow · gain), uncapped.
// The caller then takes `LitShading.fitted` and `LitShading.encode` (a shell is premultiplied after both). Nothing
// here reads time, randomness or global state; the beat is an integer argument.
//
// Highlight — feature R03-G18-06 T-R03G1806-034 (FR-R03G1806-007; research D7; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md §Highlight). With s the strength of the gain
// (`SelectionHighlight.strength`) above 0, the class's role colour (`highlightRole`) times s is added to the colour
// above: a capped class is capped again at `SelectionHighlight.raisedCap` of its cap (0.40), and ringBlaze, uncapped,
// goes through `LitShading.saturatedIfWhite`. A strength of 0 or a class without a role returns the colour above
// unchanged, bit for bit. No constant is new, so `constants` and the look digest stay as they were.
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import WavefrontWeaverCore

/// The CPU twin of every class and the backdrop: linear RGB before `LitShading.fitted` (research D4).
///
/// Range: any class, normal, view, value, gain and beat with a checked look. Cost: O(1) per call. Deterministic: pure
/// Double arithmetic.
public enum WeaveShading {
    /// Locked hands, quiet frames, block bodies and the warn tint: (0.78, 0.80, 0.85), linear RGB.
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// The glass white: (0.90, 0.92, 0.95), linear RGB.
    public static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// The warning red: (1.0, 0.20, 0.15), linear RGB.
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// Beads and rings: (0.98, 0.94, 0.82), linear RGB.
    public static let pearl: SIMD3<Double> = SIMD3<Double>(0.98, 0.94, 0.82)
    /// The bed: (0.06, 0.08, 0.10), linear RGB.
    public static let seabed: SIMD3<Double> = SIMD3<Double>(0.06, 0.08, 0.10)
    /// The rocks: (0.30, 0.29, 0.28), linear RGB.
    public static let stone: SIMD3<Double> = SIMD3<Double>(0.30, 0.29, 0.28)
    /// The ramp at v = −1: (0.10, 0.12, 0.35), linear RGB.
    public static let trough: SIMD3<Double> = SIMD3<Double>(0.10, 0.12, 0.35)
    /// The ramp at v = 0: (0.30, 0.62, 0.72), linear RGB.
    public static let still: SIMD3<Double> = SIMD3<Double>(0.30, 0.62, 0.72)
    /// The ramp at v = 1: (0.70, 0.92, 0.98), linear RGB.
    public static let crest: SIMD3<Double> = SIMD3<Double>(0.70, 0.92, 0.98)
    /// The hue steps of sources 0 … 3 on `HueWheel.z12`: 6, 9, 3, 1.
    public static let hueSteps: [Int] = [6, 9, 3, 1]
    /// The albedo of glass, steel, rings and warn classes: 0.30.
    public static let albedo: Double = 0.30
    /// The albedo of beads and oscillators: 0.15.
    public static let lampAlbedo: Double = 0.15
    /// The lamp and shell cap: 0.25 (never tuned), a linear luminance, specular included.
    public static let cap: Double = 0.25
    /// The dark class cap: 0.07 (never tuned), a linear luminance, specular included.
    public static let metalCap: Double = 0.07
    /// The ball bodies' cap: 0.20 (never tuned), a linear luminance, specular included.
    public static let glassCap: Double = 0.20
    /// The block bodies' share towards their hue: 0.2.
    public static let blockTint: Double = 0.2
    /// The glass rim's power: 2.5.
    public static let rimPower: Double = 2.5
    /// The glow threshold every glowing class reaches: 0.55 (never tuned).
    public static let glowThreshold: Double = 0.55
    /// The constants above in this order (the hue steps as four numbers): the constants line of the encoding.
    ///
    /// Range: 21 constants, 39 numbers. Cost: built once. Deterministic.
    public static let constants: [LookConstant] = {
        var list: [LookConstant] = []
        for colour in [steel, frosted, red, pearl, seabed, stone, trough, still, crest] { list.append(.color(colour)) }
        for step in hueSteps { list.append(.scalar(Double(step))) }
        for value in [albedo, lampAlbedo, cap, metalCap, glassCap, blockTint, rimPower, glowThreshold] {
            list.append(.scalar(value))
        }
        return list
    }()

    // MARK: Colours

    /// The 3-stop ramp at v, clamped to −1 … 1: trough at −1, still at 0, crest at 1, linear between them.
    ///
    /// Range: any v (a non-finite v counts as 0); channels 0.10 … 0.98. Cost: O(1). Deterministic.
    public static func ramp(_ v: Double) -> SIMD3<Double> {
        let x: Double = clampedValue(v)
        return x < 0 ? trough + (still - trough) * (x + 1) : still + (crest - still) * x
    }

    /// The hue of source `index` 0 … 3 (`HueWheel.z12.linear(wrapping:)` of its step), linear RGB.
    ///
    /// Range: any index (reduced modulo 4); channels 0 … 1. Cost: O(1). Deterministic.
    public static func hue(source index: Int) -> SIMD3<Double> {
        HueWheel.z12.linear(wrapping: hueStep(source: index))
    }

    /// The warn colour: `GlassShading.tint(white: steel, colour: red, share: look.warnTint)`; (0.956, 0.320, 0.290) on
    /// the standard table.
    ///
    /// Range: channels 0 … 1. Cost: O(1). Deterministic.
    public static func warnColour(look: WeaveLook) -> SIMD3<Double> {
        GlassShading.tint(white: steel, colour: red, share: look.warnTint)
    }

    // MARK: Selection

    /// The cell of a world point: the inverse of `LatticeLayout.cellCentre` at the scene's lift, half up, clamped into
    /// the lattice.
    ///
    /// Range: any point (a non-finite coordinate counts as cell 0 on its axis) and any `size` (a side below 1 gives
    /// 0). Cost: O(1). Deterministic. GLSL twin `ww_cell`.
    public static func cell(at point: Vec3, size: GridPoint) -> GridPoint {
        let x: Double = point.x + Double(size.x - 1) / 2
        let y: Double = Double(size.y - 1) / 2 - point.z
        let z: Double = point.y - WavefrontWeaverSceneCompiler.layerLift
        return GridPoint(x: clampedIndex(x, side: size.x), y: clampedIndex(y, side: size.y),
                         z: clampedIndex(z, side: size.z))
    }

    /// The class of a fragment of part (`kind`, `index`) with `code` in cell `cell` (data-model.md §Class selection).
    /// `coded` false is the body for a source.
    ///
    /// Marks read the cell's mark code: 1 ringLit, or ringBlaze when woven; 3 frameQuiet; 4 frameBurning; 2 and any
    /// other ringDark. Source codes: 1 the oscillator, 2 the hand by the locked flag, any other the body by the
    /// anchored flag. Nodes: nodeFault on mark code 4, else nodeBead.
    ///
    /// Range: any inputs; an index without a source takes the ball body or turnable hand. Never `.backdrop`.
    /// Cost: O(1). Deterministic.
    public static func partClass(kind: WavefrontPartKind, index: Int, code: Int, cell: GridPoint,
                                 states: WeaveStateUniforms, coded: Bool = true) -> WeavePartClass {
        switch kind {
        case .ground: return .bed
        case .rocks: return .rock
        case .shells: return .shell
        case .nodes: return states.mark(at: cell) == 4 ? .nodeFault : .nodeBead
        case .marks:
            switch states.mark(at: cell) {
            case 1: return states.woven ? .ringBlaze : .ringLit
            case 3: return .frameQuiet
            case 4: return .frameBurning
            default: return .ringDark
            }
        case .source:
            let source: SIMD4<Double> = states.sources.indices.contains(index) ? states.sources[index] : .zero
            if coded, code == WeavePartCodes.oscillatorCode { return .oscillator }
            if coded, code == WeavePartCodes.handCode { return source.w > 0.5 ? .handLocked : .handTurn }
            return source.z > 0.5 ? .bodyBlock : .bodyBall
        }
    }

    // MARK: Shading

    /// The class colour at a normal, toward the viewer: linear RGB after the class's cap and before the fit (formulas
    /// in the file header). `source` is read by bodies, oscillators and shells; `v` by shells; `gain` by oscillators,
    /// shells and beads; `variety` by beads. `.backdrop` is no surface and gives black (0, 0, 0): callers use
    /// `backdrop(q:palette:look:)`. `highlight` is the selection's gain (R03-G18-06): above 0 it adds the role colour
    /// times its strength and raises the class's cap (file header); 0, the default, is bit-equal to R03-G18-05.
    ///
    /// Range: any vectors (a zero normal or view gives the guarded shared terms, never NaN), finite `gain` ≥ 0, any
    /// `highlight` (non-finite or ≤ 0 counts as 0, above 1 as 1); channels ≥ 0; only ringBlaze and nodeBead may exceed
    /// 1. Cost: O(1). Deterministic. GLSL twin of the highlight `ww_highlighted`.
    public static func colour(_ part: WeavePartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: WeaveLook, variety: WeaveVariety, source: Int, v: Double,
                              gain: Double, highlight: Double = 0) -> SIMD3<Double> {
        let plain: SIMD3<Double> = plainColour(part, normal: normal, toViewer: toViewer, look: look, variety: variety,
                                               source: source, v: v, gain: gain)
        let strength: Double = SelectionHighlight<Int>.strength(highlight)
        guard strength > 0 else { return plain }
        let role: SIMD3<Double> = highlightRole(part, look: look, source: source)
        guard role != .zero else { return plain }
        let added: SIMD3<Double> = plain + role * strength
        guard let cap = highlightCap(part) else { return LitShading.saturatedIfWhite(added, role: role) }
        return LitShading.capLuminance(added, cap: cap)
    }

    /// The role colour a highlight adds to a class, linear RGB: pearl for the rings, steel for the quiet frame and the
    /// locked hand, the warn colour for the burning frame, the body's own tint for ball and block, the source's hue for
    /// the oscillator, frosted for the turnable hand; zero for bed, rock, shell, beads and backdrop, which are never
    /// lit.
    ///
    /// Range: any class, checked look, any `source` (reduced modulo 4; read by bodies and oscillator); channels 0 … 1.
    /// Cost: O(1). Deterministic. GLSL twin `ww_highlightRole`.
    public static func highlightRole(_ part: WeavePartClass, look: WeaveLook, source: Int) -> SIMD3<Double> {
        switch part {
        case .ringDark, .ringLit, .ringBlaze:
            return pearl
        case .frameQuiet, .handLocked:
            return steel
        case .frameBurning:
            return warnColour(look: look)
        case .bodyBall:
            return ballTint(look: look, source: source)
        case .bodyBlock:
            return blockTintColour(source: source)
        case .oscillator:
            return hue(source: source)
        case .handTurn:
            return frosted
        case .bed, .rock, .shell, .nodeBead, .nodeFault, .backdrop:
            return .zero
        }
    }

    /// The cap of a highlighted class: `SelectionHighlight.raisedCap` of its own cap; nil for ringBlaze, which has
    /// none, and for the classes without a role.
    ///
    /// Range: 0.40 or nil. Cost: O(1). Deterministic. GLSL twin `ww_raisedCap`.
    private static func highlightCap(_ part: WeavePartClass) -> Double? {
        switch part {
        case .ringDark, .frameQuiet, .handLocked, .bodyBlock:
            return SelectionHighlight<Int>.raisedCap(metalCap)
        case .ringLit, .frameBurning, .oscillator, .handTurn:
            return SelectionHighlight<Int>.raisedCap(cap)
        case .bodyBall:
            return SelectionHighlight<Int>.raisedCap(glassCap)
        case .ringBlaze, .bed, .rock, .shell, .nodeBead, .nodeFault, .backdrop:
            return nil
        }
    }

    /// The ball body's glass tint: frosted towards the source's hue by `look.bodyTint`. Cost: O(1). Deterministic.
    private static func ballTint(look: WeaveLook, source: Int) -> SIMD3<Double> {
        GlassShading.tint(white: frosted, colour: hue(source: source), share: look.bodyTint)
    }

    /// The block body's metal tint: steel towards the source's hue by `blockTint`. Cost: O(1). Deterministic.
    private static func blockTintColour(source: Int) -> SIMD3<Double> {
        GlassShading.tint(white: steel, colour: hue(source: source), share: blockTint)
    }

    /// The class colour without a highlight: the R03-G18-05 formulas of the file header.
    ///
    /// Range, cost and determinism: as `colour(…)`.
    private static func plainColour(_ part: WeavePartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                                    look: WeaveLook, variety: WeaveVariety, source: Int, v: Double,
                                    gain: Double) -> SIMD3<Double> {
        let surface: Surface = Surface(normal: normal, toViewer: toViewer, look: look)
        switch part {
        case .bed:
            return LitShading.capLuminance(surface.matte(seabed), cap: metalCap)
        case .rock:
            return LitShading.capLuminance(surface.matte(stone), cap: metalCap)
        case .frameQuiet, .handLocked:
            return LitShading.capLuminance(surface.matte(steel), cap: metalCap)
        case .ringLit:
            return LitShading.capLuminance(surface.lamp(pearl, albedo: albedo, core: look.ringDim), cap: cap)
        case .ringDark:
            return LitShading.capLuminance(surface.lamp(pearl, albedo: albedo, core: look.ringDim), cap: metalCap)
        case .ringBlaze:
            return surface.lamp(pearl, albedo: albedo, core: look.ringCore)
        case .frameBurning, .nodeFault:
            let warn: SIMD3<Double> = warnColour(look: look)
            return LitShading.capLuminance(surface.lamp(warn, albedo: albedo, core: look.ringDim), cap: cap)
        case .bodyBall:
            return LitShading.capLuminance(surface.glass(ballTint(look: look, source: source)), cap: glassCap)
        case .bodyBlock:
            return LitShading.capLuminance(surface.matte(blockTintColour(source: source)), cap: metalCap)
        case .oscillator:
            return LitShading.capLuminance(surface.lamp(hue(source: source), albedo: lampAlbedo,
                                                        core: look.oscCore * gain), cap: cap)
        case .handTurn:
            return LitShading.capLuminance(surface.lamp(frosted, albedo: albedo, core: look.handCore), cap: cap)
        case .shell:
            let shade: SIMD3<Double> = ramp(v)
            let tint: SIMD3<Double> = GlassShading.tint(white: shade, colour: hue(source: source),
                                                        share: look.shellHueShare)
            let emitted: SIMD3<Double> = shade * (look.shellGlow * crestWeight(v) * gain)
            return LitShading.capLuminance(surface.glass(tint) + emitted, cap: cap)
        case .nodeBead:
            return surface.lamp(pearl, albedo: lampAlbedo, core: look.nodeLevel(variety: variety) * gain)
        case .backdrop:
            return .zero
        }
    }

    /// The outward pulse's gain on radius code `code`: `TravellingWave.gain` at position (code + 0.5) ÷ 6 with length
    /// pulseLength · wavePace and no rhythm; 1 when `count` is 0 (an uncoded part).
    ///
    /// Range: any beat (reduced modulo the period); 1 ± pulseAmplitude. Cost: O(1). Deterministic.
    public static func pulseGain(code: Int, count: Int, look: WeaveLook, variety: WeaveVariety, beat: Int) -> Double {
        guard count > 0 else { return 1 }
        let position: Double = (Double(code) + 0.5) / Double(WeavePartCodes.maxRadii)
        return TravellingWave.gain(core: 1, wave: look.pulseAmplitude, length: look.pulseLength(variety: variety),
                                   rhythm: 0, position: position, beat: beat, period: look.beatPeriod)
    }

    /// The chase's gain at angle θ on a ring of phase `phase`: `TravellingWave.gain` at position θ ÷ 2π − phase ÷ 12 +
    /// 1/4 with length 1 and no rhythm. The quarter puts the crest on θ = 2π · phase ÷ 12 at beat 0 (research D8).
    ///
    /// Range: any θ in radians (a non-finite θ counts as 0) and beat; 1 ± chaseAmplitude. Cost: O(1). Deterministic.
    public static func chaseGain(theta: Double, phase: Int, look: WeaveLook, beat: Int) -> Double {
        let turn: Double = theta.isFinite ? theta / (2 * Double.pi) : 0
        let position: Double = turn - Double(phase) / Double(WavefrontWeaverLevel.steps) + 0.25
        return TravellingWave.gain(core: 1, wave: look.chaseAmplitude, length: 1, rhythm: 0, position: position,
                                   beat: beat, period: look.beatPeriod)
    }

    /// The beads' breathing gain: the rhythm term of `TravellingWave.gain` alone.
    ///
    /// Range: any beat; 1 ± rhythmAmplitude, 1 at beat 0. Cost: O(1). Deterministic.
    public static func beadGain(look: WeaveLook, beat: Int) -> Double {
        TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm: look.rhythmAmplitude, position: 0, beat: beat,
                            period: look.beatPeriod)
    }

    /// The opacity: min(1, crestOpacity · (alphaFloor + (1 − alphaFloor)(v + 1) ÷ 2)) for a shell, else 1.
    ///
    /// Range: v clamped to −1 … 1; never falls as v rises. Cost: O(1). Deterministic.
    public static func opacity(_ part: WeavePartClass, v: Double, look: WeaveLook, variety: WeaveVariety) -> Double {
        guard part == .shell else { return 1 }
        let share: Double = look.alphaFloor + (1 - look.alphaFloor) * crestWeight(v)
        return min(1, look.crestOpacity(variety: variety) * share)
    }

    /// The palette's backdrop at radius q (`RadialGradient.color(at:)`), linear RGB.
    ///
    /// Range: any q (non-finite counts as 0); each channel ≤ 0.05. Cost: O(1). Deterministic.
    public static func backdrop(q: Double, palette: WeavePalette, look: WeaveLook) -> SIMD3<Double> {
        look.backdrop(palette).color(at: q)
    }

    // MARK: Helpers

    /// The hue step of source `index`, reduced modulo 4. Range: 6, 9, 3 or 1. Cost: O(1). Deterministic.
    static func hueStep(source index: Int) -> Int {
        let count: Int = hueSteps.count
        return hueSteps[((index % count) + count) % count]
    }

    /// v clamped to −1 … 1; 0 for a non-finite v. Cost: O(1). Deterministic.
    private static func clampedValue(_ v: Double) -> Double {
        v.isFinite ? min(max(v, -1), 1) : 0
    }

    /// w = (v + 1) ÷ 2 of the clamped v: 0 at a trough, 1 at a crest. Cost: O(1). Deterministic.
    private static func crestWeight(_ v: Double) -> Double {
        (clampedValue(v) + 1) / 2
    }

    /// floor(x + 0.5) clamped to 0 … side − 1; 0 for a non-finite x or a side below 1. Cost: O(1). Deterministic.
    private static func clampedIndex(_ x: Double, side: Int) -> Int {
        guard x.isFinite, side > 0 else { return 0 }
        return Int(min(max((x + 0.5).rounded(.down), 0), Double(side - 1)))
    }

    /// The shared light terms at one surface point and the three material forms of the classes. Cost: O(1) storage.
    private struct Surface {
        /// The surface normal and the direction to the viewer, any length.
        let normal: SIMD3<Double>, toViewer: SIMD3<Double>
        /// `LitShading.base` and the grey `LitShading.specular` at the look's light.
        let base: SIMD3<Double>, specular: SIMD3<Double>
        /// The rim intensity of the look's glass.
        let rim: Double

        /// The terms of `look` at a point. Cost: O(1). Deterministic.
        init(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: WeaveLook) {
            self.normal = normal
            self.toViewer = toViewer
            self.base = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
            self.specular = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                         light: look.light))
            self.rim = look.shellRim
        }

        /// colour · albedo · base + specular: a surface without a core or rim. Cost: O(1). Deterministic.
        func matte(_ colour: SIMD3<Double>) -> SIMD3<Double> {
            colour * WeaveShading.albedo * base + specular
        }

        /// `LitShading.lamp` with this point's base and specular. Cost: O(1). Deterministic.
        func lamp(_ colour: SIMD3<Double>, albedo: Double, core: Double) -> SIMD3<Double> {
            LitShading.lamp(colour: colour, albedo: albedo, base: base, specular: specular, core: core)
        }

        /// `GlassShading.colour` with the rim and no film (strength 0, so thickness and index are not read; edge power
        /// 1). Cost: O(1). Deterministic.
        func glass(_ tint: SIMD3<Double>) -> SIMD3<Double> {
            GlassShading.colour(tint: tint, albedo: WeaveShading.albedo, lit: base, specular: specular, normal: normal,
                                toViewer: toViewer, rimPower: WeaveShading.rimPower, rimIntensity: rim,
                                thicknessNm: 100, filmIndex: 1.2, filmStrength: 0, edgePower: 1)
        }
    }
}
