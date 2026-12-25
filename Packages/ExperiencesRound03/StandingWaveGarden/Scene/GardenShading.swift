// GardenShading — feature R03-G10-05 T-R03G1005-008 (agent A) (FR-R03G1005-001, 002, 003, 005, 006, 007; data-model.md
// §GardenShading, §GardenPartClass; research D3, D4, D5, D6; contract
// specs/r03-g10-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin of the Standing Wave Garden
// shading function `swg_shade` and the backdrop, built on the shared terms only: the base lighting of `LitShading`
// (hemisphere ambient, Lambert key, Blinn–Phong specular, zero-vector guards, luminance cap, luminance-preserving fit,
// sRGB encode), the glass composition `GlassShading.colour` with its thin film and `GlassShading.tint`, the standing
// gain of `TravellingWave` at wave 0 and the shared `RadialGradient`. The GLSL mirrors it term by term (parity 2/255
// per channel) and reads its constants from here (one owner per value).
//
// With lit = `LitShading.base`, spec = `LitShading.specular` as a grey (the light's specular intensity included), η the
// relative height at the point (`GardenPartCodes.eta(x:heights:left:)`), c the palette's crest colour
// `look.crestColour(palette)`, p = ``GardenShading/pulse(look:variety:beat:)`` (the shared gain at wave 0, research
// D5) and warn = `GlassShading.tint(white: steel, colour: red, share: look.warnTint)`:
// - metal: capLuminance(steel · albedo · lit + spec, metalCap 0.07);
// - membrane: capLuminance(`GlassShading.colour`(tint: paleGlass, albedo, lit, spec, rim rimPower / rimIntensity,
//   film `look.filmThickness(eta: η)` at `filmIndex` with strength `filmShare`, edge power 0), glassCap 0.12)
//   + c · `look.crestGain(eta: η, pulse: p, solved:)`; the emission is not capped (the look keeps the unsolved
//   face-on colour below the glow threshold and the solved one above it at η ≥ 0.5);
// - paleGlass: capLuminance(`GlassShading.colour`(the same, film strength 0), glassCap 0.12);
// - wallMark: capLuminance(white · (albedo · lit + markCore) + spec, markCap 0.10);
// - seedPlaced: gold · (albedo · lit + seedCore · variety.seedSize) + spec; no cap (the glow takes it);
// - seedUnplaced: capLuminance(amber · albedo · lit + spec, cap 0.25) (no emission, FR-R03G1005-005);
// - socketLit: green · (albedo · lit + socketCore) + spec; no cap (the glow takes it);
// - thornFrost: capLuminance(frost · albedo · lit + spec, metalCap 0.07);
// - thornSnagged: capLuminance(warn · albedo · lit + spec, cap 0.25);
// - backdrop: not a surface class (zero here); `backdrop(q:look:palette:)` shades the backdrop quad;
// then fitted to 0 … 1 by `LitShading.fitted` and sRGB-encoded (`LitShading.encode`). The backdrop is the palette's
// `RadialGradient.color(at: q)`, sRGB-encoded. Only the membrane takes the pulse, and only on its height-driven term,
// so the brightness order of two cells of a bed holds on every beat. The constants are research D3's proposal until
// the probe (T-R03G1005-005); a retune changes one named constant here and the look digest. Nothing here allocates on
// the heap (beyond the constants list) or reads time, randomness or global state.
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreShaderSource

/// The CPU twin of the lit Standing Wave Garden shading and the backdrop (data-model.md §GardenShading; see the file
/// header for the formulas).
///
/// Range: any class, normal, view vector, palette, η and beat; the look is a checked `GardenLook`. Cost: O(1) per
/// call. Deterministic: pure Double arithmetic.
public enum GardenShading {
    /// The albedo factor of every lit class's base term: 0.30.
    public static let albedo: Double = 0.30
    /// The linear colour of steel (end posts, ground line, locks, fixed marks, dark sockets; the white of the warning
    /// tint): (0.78, 0.80, 0.85).
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// The linear colour of a placed seed: (1.0, 0.80, 0.35), gold.
    public static let gold: SIMD3<Double> = SIMD3<Double>(1.0, 0.80, 0.35)
    /// The linear colour of a seed outside its socket: (0.60, 0.40, 0.12), dim amber.
    public static let amber: SIMD3<Double> = SIMD3<Double>(0.60, 0.40, 0.12)
    /// The linear colour a snagged thorn is tinted towards: (1.0, 0.20, 0.15), warning red.
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// The linear colour of a lit socket: (0.55, 0.95, 0.70), pale green.
    public static let green: SIMD3<Double> = SIMD3<Double>(0.55, 0.95, 0.70)
    /// The glass tint of the membranes, adjustable walls and turning mode marks: (0.90, 0.92, 0.95), pale glass.
    public static let paleGlass: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// The colour of an unswept thorn: (0.10, 0.10, 0.16), dark frosted glass.
    public static let frost: SIMD3<Double> = SIMD3<Double>(0.10, 0.10, 0.16)
    /// The colour of a wall mark: (0.95, 0.96, 1.0), soft white.
    public static let white: SIMD3<Double> = SIMD3<Double>(0.95, 0.96, 1.0)
    /// The linear luminance cap of seeds outside their sockets and snagged thorns, specular included: 0.25.
    public static let cap: Double = 0.25
    /// The linear luminance cap of steel and unswept thorns, specular included: 0.07.
    public static let metalCap: Double = 0.07
    /// The linear luminance cap of the pale glass and of the membrane's glass term (before its emission), specular,
    /// rim and film included: 0.12.
    public static let glassCap: Double = 0.12
    /// The linear luminance cap of a wall mark, specular included: 0.10.
    public static let markCap: Double = 0.10
    /// The rim falloff exponent of the membrane and pale glass: 2.5.
    public static let rimPower: Double = 2.5
    /// The rim-emission intensity of the membrane and pale glass: 0.35.
    public static let rimIntensity: Double = 0.35
    /// The glow threshold of every tier with a glow: 0.55 (above the unsolved membrane's face-on colour, below the
    /// solved membrane at η ≥ 0.5, a placed seed and a lit socket; research D3).
    public static let glowThreshold: Double = 0.55
    /// The edge power of the membrane film: 0, so the film shows face-on.
    public static let filmEdgePower: Double = 0

    /// The constants in canonical order (the look encoding's constants line, research D9): steel, gold, amber, red,
    /// green, paleGlass, frost, white, albedo, cap, metalCap, glassCap, markCap, rimPower, rimIntensity,
    /// glowThreshold, filmEdgePower, then per palette in `GardenPalette` order its standard crest colour and its
    /// standard backdrop inner colour; each colour as one `SIMD3`.
    ///
    /// Cost: O(palettes). Deterministic.
    static let canonicalConstants: [LookConstant] = {
        var constants: [LookConstant] = [
            .color(steel), .color(gold), .color(amber), .color(red), .color(green), .color(paleGlass), .color(frost),
            .color(white), .scalar(albedo), .scalar(cap), .scalar(metalCap), .scalar(glassCap), .scalar(markCap),
            .scalar(rimPower), .scalar(rimIntensity), .scalar(glowThreshold), .scalar(filmEdgePower),
        ]
        for palette in GardenPalette.allCases {
            constants.append(.color(palette.standardCrest))
            constants.append(.color(palette.standardInner))
        }
        return constants
    }()

    // MARK: Pulse, crest gain, film

    /// The standing pulse at `beat`: the shared `TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm:
    /// pulseAmplitude · variety.ripple, position: 0, beat:, period: beatPeriod)` = 1 + pulseAmplitude · ripple ·
    /// sin(2π · b ÷ P) (research D5). Twin of `u_pulse` (the GPU's `vc_travellingGain` at wave 0 gives the same value).
    ///
    /// Range: any beat; 1 ± pulseAmplitude · ripple, so 0.7125 … 1.2875 at most on the standard table and exactly 1
    /// on tier 3; one value for every point of every bed; per beat it changes by at most `TravellingWave.maxStep`.
    /// Cost: O(1): two sines. Deterministic.
    public static func pulse(look: GardenLook, variety: GardenVariety = .neutral, beat: Int) -> Double {
        TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm: look.pulseAmplitude * variety.ripple, position: 0,
                            beat: beat, period: look.beatPeriod)
    }

    /// The crest gain of the look at η and `beat`: `look.crestGain(eta: η, pulse: pulse(look:variety:beat:),
    /// solved:)`.
    ///
    /// Range: any η (clamped to 0 … 1) and beat. Cost: O(1): two sines. Deterministic.
    public static func crestGain(eta: Double, look: GardenLook, variety: GardenVariety = .neutral, beat: Int = 0,
                                 solved: Bool) -> Double {
        look.crestGain(eta: eta, pulse: pulse(look: look, variety: variety, beat: beat), solved: solved)
    }

    /// The membrane film's thickness of the look at η: `look.filmThickness(eta:)` nanometres.
    ///
    /// Range: any η (clamped to 0 … 1). Cost: O(1). Deterministic.
    public static func filmThickness(eta: Double, look: GardenLook) -> Double {
        look.filmThickness(eta: eta)
    }

    /// The warning tint of snagged thorns: `GlassShading.tint(white: steel, colour: red, share: look.warnTint)`.
    ///
    /// Range: a checked look; every channel 0 … 1. Cost: O(1). Deterministic.
    public static func warnColour(_ look: GardenLook) -> SIMD3<Double> {
        GlassShading.tint(white: steel, colour: red, share: look.warnTint)
    }

    // MARK: Surface classes

    /// The membrane's glass before its cap: `GlassShading.colour` with pale glass, the film of η at the look's index
    /// and share, edge power 0. Cost: O(1). Deterministic.
    static func membraneGlass(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: GardenLook, eta: Double,
                              lit: SIMD3<Double>, spec: SIMD3<Double>) -> SIMD3<Double> {
        GlassShading.colour(tint: paleGlass, albedo: albedo, lit: lit, specular: spec, normal: normal,
                            toViewer: toViewer, rimPower: rimPower, rimIntensity: rimIntensity,
                            thicknessNm: look.filmThickness(eta: eta), filmIndex: look.filmIndex,
                            filmStrength: look.filmShare, edgePower: filmEdgePower)
    }

    /// The pale glass before its cap: `GlassShading.colour` with pale glass and film strength 0 (thickness filmMin,
    /// unused). Cost: O(1). Deterministic.
    static func plainGlass(normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: GardenLook,
                           lit: SIMD3<Double>, spec: SIMD3<Double>) -> SIMD3<Double> {
        GlassShading.colour(tint: paleGlass, albedo: albedo, lit: lit, specular: spec, normal: normal,
                            toViewer: toViewer, rimPower: rimPower, rimIntensity: rimIntensity,
                            thicknessNm: look.filmMin, filmIndex: look.filmIndex, filmStrength: 0,
                            edgePower: filmEdgePower)
    }

    /// The linear colour of a part class before the fit and encode (see the file header): the value whose luminance
    /// the caps bound (metal and thornFrost ≤ 0.07; paleGlass ≤ 0.12; wallMark ≤ 0.10; seedUnplaced and thornSnagged
    /// ≤ 0.25; the membrane's glass term ≤ 0.12 before its emission).
    ///
    /// - Parameters:
    ///   - partClass: The shading class (``GardenPartClass``); `.backdrop` gives zero (see
    ///     `backdrop(q:look:palette:)`).
    ///   - normal: The surface normal n, any length (zero gives the guarded shared terms, never NaN).
    ///   - toViewer: The direction v from the surface to the viewer, any length.
    ///   - look: The tier's look.
    ///   - palette: The level's palette (crest colour; membrane only).
    ///   - eta: The relative height η at the point (membrane crest gain and film; clamped to 0 … 1).
    ///   - solved: Whether the judgement is "solved" (membrane only).
    ///   - variety: The curriculum entry's variety (pulse ripple on the membrane, seed size on a placed seed).
    ///   - beat: The integer beat (0 under Reduce Motion; membrane only).
    /// - Returns: Channels ≥ 0; membrane, seedPlaced and socketLit may exceed 1.
    /// - Complexity: O(1): a few square roots, at most two `pow` calls, two sines and three cosines. Deterministic.
    public static func linear(class partClass: GardenPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: GardenLook, palette: GardenPalette = .meadow, eta: Double = 0,
                              solved: Bool = false, variety: GardenVariety = .neutral,
                              beat: Int = 0) -> SIMD3<Double> {
        let lit: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer,
                                                                               light: look.light))
        switch partClass {
        case .metal:
            return LitShading.capLuminance(steel * albedo * lit + spec, cap: metalCap)
        case .membrane:
            let glass: SIMD3<Double> = LitShading.capLuminance(
                membraneGlass(normal: normal, toViewer: toViewer, look: look, eta: eta, lit: lit, spec: spec),
                cap: glassCap)
            let gain: Double = crestGain(eta: eta, look: look, variety: variety, beat: beat, solved: solved)
            return glass + look.crestColour(palette) * gain
        case .paleGlass:
            return LitShading.capLuminance(plainGlass(normal: normal, toViewer: toViewer, look: look, lit: lit,
                                                      spec: spec),
                                           cap: glassCap)
        case .wallMark:
            let c: SIMD3<Double> = white * (albedo * lit + SIMD3<Double>(repeating: look.markCore)) + spec
            return LitShading.capLuminance(c, cap: markCap)
        case .seedPlaced:
            let core: Double = look.seedCore * variety.seedSize
            return gold * (albedo * lit + SIMD3<Double>(repeating: core)) + spec
        case .seedUnplaced:
            return LitShading.capLuminance(amber * albedo * lit + spec, cap: cap)
        case .socketLit:
            return green * (albedo * lit + SIMD3<Double>(repeating: look.socketCore)) + spec
        case .thornFrost:
            return LitShading.capLuminance(frost * albedo * lit + spec, cap: metalCap)
        case .thornSnagged:
            return LitShading.capLuminance(warnColour(look) * albedo * lit + spec, cap: cap)
        case .backdrop:
            return .zero
        }
    }

    /// The sRGB-encoded colour 0 … 1 of a part class: `LitShading.encode(LitShading.fitted(linear(…)))` with the same
    /// arguments as ``linear(class:normal:toViewer:look:palette:eta:solved:variety:beat:)``.
    ///
    /// Range: each channel in 0 … 1. Cost: O(1) plus three `pow` calls. Deterministic.
    public static func color(class partClass: GardenPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: GardenLook, palette: GardenPalette = .meadow, eta: Double = 0,
                             solved: Bool = false, variety: GardenVariety = .neutral, beat: Int = 0) -> SIMD3<Double> {
        let c: SIMD3<Double> = linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                      palette: palette, eta: eta, solved: solved, variety: variety, beat: beat)
        return LitShading.encode(LitShading.fitted(c))
    }

    // MARK: Backdrop

    /// The sRGB-encoded backdrop colour 0 … 1 at normalised distance `q` from the garden's projected centre:
    /// `LitShading.encode(backdropLinear(q:look:palette:))`.
    ///
    /// Range: any q (non-finite counts as 0, q ≥ the radius gives the outer colour). Cost: O(1): at most four `pow`
    /// calls. Deterministic.
    public static func backdrop(q: Double, look: GardenLook, palette: GardenPalette) -> SIMD3<Double> {
        LitShading.encode(backdropLinear(q: q, look: look, palette: palette))
    }

    /// The linear backdrop colour at `q`: `look.backdrop(palette).color(at: q)` (the shared gradient evaluation).
    ///
    /// Range: any q; each channel ≤ 0.05 for a checked look, brightest at q = 0. Cost: O(1): one `pow`.
    /// Deterministic.
    public static func backdropLinear(q: Double, look: GardenLook, palette: GardenPalette) -> SIMD3<Double> {
        look.backdrop(palette).color(at: q)
    }

    // MARK: Classes

    /// The class of a vertex of a part of kind `kind` and index `index` with decoded part code `code` under `states`
    /// (data-model.md §GardenPartClass):
    /// - frame: code 0 → metal (end posts and ground line); code 1 → wallMark; other codes → metal;
    /// - membrane `index`: code 0 → membrane (the strip; an uncoded membrane stays lit membrane, never metal); code 1
    ///   → paleGlass when the bed's mode may change (`states.modeTurns(index)`), else metal; other codes → metal;
    /// - wall `index`: paleGlass when the wall may move (`states.wallTurns(index)`), else metal (a lock); the code is
    ///   ignored (walls are uncoded);
    /// - seeds: code s + 1 with s below `states.seedCount` → seedPlaced when `states.placed[s] > 0.5`, else
    ///   seedUnplaced; code 0 or past the count → metal;
    /// - sockets: code s + 1 with s below `states.seedCount` → socketLit when `states.placed[s] > 0.5`, else metal;
    ///   code 0 or past the count → metal;
    /// - thorns: code t + 1 with t below `states.thornCount` → thornSnagged when `states.snagged[t] > 0.5`, else
    ///   thornFrost; code 0 or past the count → metal.
    ///
    /// Range: any code and index (an unknown bed or wall counts as fixed). Cost: O(1). Deterministic.
    public static func partClass(kind: GardenPartKind, code: Int, states: GardenStateUniforms,
                                 index: Int = 0) -> GardenPartClass {
        switch kind {
        case .frame:
            return code == 1 ? .wallMark : .metal
        case .membrane:
            switch code {
            case 0: return .membrane
            case 1: return states.modeTurns(index) ? .paleGlass : .metal
            default: return .metal
            }
        case .wall:
            return states.wallTurns(index) ? .paleGlass : .metal
        case .seeds:
            let seed: Int = code - 1
            guard seed >= 0, seed < states.seedCount, seed < states.placed.count else { return .metal }
            return states.placed[seed] > 0.5 ? .seedPlaced : .seedUnplaced
        case .sockets:
            let seed: Int = code - 1
            guard seed >= 0, seed < states.seedCount, seed < states.placed.count else { return .metal }
            return states.placed[seed] > 0.5 ? .socketLit : .metal
        case .thorns:
            let thorn: Int = code - 1
            guard thorn >= 0, thorn < states.thornCount, thorn < states.snagged.count else { return .metal }
            return states.snagged[thorn] > 0.5 ? .thornSnagged : .thornFrost
        }
    }
}
