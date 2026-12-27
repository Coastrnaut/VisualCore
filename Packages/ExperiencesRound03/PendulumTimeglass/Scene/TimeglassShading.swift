// TimeglassShading — feature R03-G19-05 T-R03G1905-012, 016, 020, 024 (agent B) (FR-R03G1905-001 … 006, 008; spec
// §Classes; research D3, D4, D5; contract specs/r03-g19-05-glsl-lighting-and-post-processing-v/contracts/look.md). The
// CPU twin of the Pendulum Timeglass programs, built on the shared terms only: `LitShading` (base, specular, lamp,
// levelled, luminance cap, fit, encode), `GlassShading`, `GhostTrail`, `TravellingWave` and `RadialGradient`. The
// GLSL mirrors it term by term (parity 2/255 per channel, deformed vertices within 0.5 px) and reads its
// constants from here (one owner per value).
//
// Highlight — feature R03-G19-06 T-R03G1906-026 (agent F) (FR-R03G1906-008; research D11; contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/interaction.md §PendulumTimeglassScene, §Shader surface).
// With s the strength of the gain (`SelectionHighlight.strength`) above 0, a class of the dial and pendulum programs
// gets its role colour (`highlightRole`) times s after its cap and is capped again at `SelectionHighlight.raisedCap`
// (0.40). A strength of 0, or a class without a role, returns the colour of R03-G19-05 bit for bit. `dialShare` is the
// share of the gain on the selected dial outside the chosen slot. `constants` and the look digest stay as they were.
import Foundation
import PendulumTimeglassCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The CPU twin of the Pendulum Timeglass GLSL (research D3, D4), term by term, in Double; the one owner of the look's
/// constants, which the GLSL writer reads.
///
/// Range: any finite inputs; a zero normal takes the shared guard. Cost: O(1) per call. Deterministic.
public enum TimeglassShading {
    /// The linear brass colour of beam, rods and free sectors.
    public static let brass: SIMD3<Double> = SIMD3<Double>(0.78, 0.56, 0.24)
    /// The linear steel colour of locked bobs and the white of the contact's tint.
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// The linear clear-glass colour of bobs, rails, cursor and future echoes.
    public static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// The linear sand colour of held sectors and past echoes.
    public static let sand: SIMD3<Double> = SIMD3<Double>(0.86, 0.66, 0.38)
    /// The linear slate colour of bed and shadows.
    public static let slate: SIMD3<Double> = SIMD3<Double>(0.10, 0.11, 0.13)
    /// The linear warning red of the contact frame.
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// The albedo of every lamp and of the bobs' glass, 0.30.
    public static let lampAlbedo: Double = 0.30
    /// The luminance cap of every non-emitting class but bed and shadow, 0.25.
    public static let cap: Double = 0.25
    /// The bed's luminance cap, 0.07.
    public static let bedCap: Double = 0.07
    /// The shadows' luminance cap, 0.02.
    public static let shadowCap: Double = 0.02
    /// The glass rim's exponent, 2.5.
    public static let rimPower: Double = 2.5
    /// The glass rim's intensity, 0.35.
    public static let rimIntensity: Double = 0.35
    /// The glow threshold of tiers 0 … 2, 0.55.
    public static let glowThreshold: Double = 0.55
    /// The film's edge power, 0: the film shows face-on.
    public static let filmEdgePower: Double = 0
    /// The pivots' height, 1.84 (the compiler's `pivotY`).
    public static let pivotHeight: Double = PendulumTimeglassSceneCompiler.pivotY
    /// The height from bob centre to pivot, 1.22, written as a literal: 1.84 − 0.62 has another last bit.
    public static let rodSpan: Double = 1.22
    /// The distance of two ticks in z, 0.5 (the compiler's `tickPitch`).
    public static let tickPitch: Double = PendulumTimeglassSceneCompiler.tickPitch
    /// The z of tick 0, 0.20 (the compiler's `pastZ`), the origin of the echo band rule.
    public static let bandOrigin: Double = PendulumTimeglassSceneCompiler.pastZ
    /// The height of a bob's foot, 0.40 (`bobY` − `bobRadius`), where the film is thinnest; not encoded.
    public static let filmFloor: Double = PendulumTimeglassSceneCompiler.bobY - PendulumTimeglassSceneCompiler.bobRadius
    /// The height of a bob, 0.44 (2 · `bobRadius`); not encoded.
    public static let filmSpan: Double = 2 * PendulumTimeglassSceneCompiler.bobRadius
    /// The share of the highlight on the selected dial outside the chosen slot, 0.5 (R03-G19-06); not encoded.
    public static let dialShare: Double = 0.5
    /// The 18 constants of spec §Canonical encoding in order, for `LookEncoding.constantsLine` (31 fields).
    public static let constants: [LookConstant] = [
        .color(brass), .color(steel), .color(frosted), .color(sand), .color(slate), .color(red), .scalar(lampAlbedo),
        .scalar(cap), .scalar(bedCap), .scalar(shadowCap), .scalar(rimPower), .scalar(rimIntensity),
        .scalar(glowThreshold), .scalar(filmEdgePower), .scalar(pivotHeight), .scalar(rodSpan), .scalar(tickPitch),
        .scalar(bandOrigin),
    ]

    /// `GhostTrail.weight` with the look's life, curve and floor and the variety's echo opacity (M3), `age` = |t − τ|.
    ///
    /// Range: ghostFloor … 1; an age the shared fade refuses (negative or non-finite) gives ghostFloor. Cost: O(1).
    /// Deterministic.
    public static func ghostWeight(age: Double, look: TimeglassLook, variety: TimeglassVariety) -> Double {
        GhostTrail.weight(age: age, life: look.ghostLife, curve: look.ghostCurve, ghostFloor: look.ghostFloor,
                          opacity: variety.echoOpacity)
    }

    /// The sand pulse's gain: `TravellingWave.gain(core: 1, wave: pulseAmplitude · sand, length: pulseLength,
    /// rhythm: 0, position: t ÷ max(H, 1), beat:, period:)` (A2), the beat reduced first as the GPU receives it.
    ///
    /// Range: 1 ± pulseAmplitude. Cost: O(1). Deterministic.
    public static func pulse(tick: Int, horizon: Int, sand: Double, look: TimeglassLook, beat: Int,
                             period: Int) -> Double {
        TravellingWave.gain(core: 1, wave: look.pulseAmplitude * sand, length: look.pulseLength, rhythm: 0,
                            position: Double(tick) / Double(max(horizon, 1)),
                            beat: TravellingWave.reducedBeat(beat, period: period), period: period)
    }

    /// The breath of a present echo: the same gain with wave 0 and rhythm `rhythmAmplitude`. Range: 1 ±
    /// rhythmAmplitude. Cost: O(1). Deterministic.
    public static func breath(look: TimeglassLook, beat: Int, period: Int) -> Double {
        TravellingWave.gain(core: 1, wave: 0, length: look.pulseLength, rhythm: look.rhythmAmplitude, position: 0,
                            beat: TravellingWave.reducedBeat(beat, period: period), period: period)
    }

    /// `colour` at luminance `level`: `LitShading.levelled(colour, luminance: level)` (R03-G17-05).
    ///
    /// Range: channels ≥ 0; zero for a black colour. Cost: O(1). Deterministic.
    public static func emission(_ colour: SIMD3<Double>, level: Double) -> SIMD3<Double> {
        LitShading.levelled(colour, luminance: level)
    }

    /// The film thickness at bob height y: filmMin + (filmMax − filmMin) · clamp((y − filmFloor) ÷ filmSpan, 0, 1)
    /// (A5).
    ///
    /// Range: filmMin … filmMax; a non-finite y counts as the foot. Cost: O(1). Deterministic.
    public static func filmThickness(y: Double, look: TimeglassLook) -> Double {
        let share: Double = y.isFinite ? min(max((y - filmFloor) / filmSpan, 0), 1) : 0
        return look.filmMin + (look.filmMax - look.filmMin) * share
    }

    /// The linear colour of a class before the fit (spec §Classes). Inputs a class does not use are ignored;
    /// `.backdrop` gives `inputs.night`. A `highlight` above 0 adds `highlightRole` times its strength after the
    /// class's cap and caps the sum at 0.40 (file header); 0, the default, is the R03-G19-05 colour bit for bit.
    ///
    /// Range: channels ≥ 0; a capped class at or below its cap, a highlighted one at or below 0.40; any `highlight`
    /// (non-finite or ≤ 0 counts as 0, above 1 as 1). Cost: O(1). Deterministic. GLSL twin `pt_highlighted`.
    public static func linear(class partClass: TimeglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: TimeglassLook, inputs: TimeglassShadeInputs,
                              highlight: Double = 0) -> SIMD3<Double> {
        let plain: SIMD3<Double> = plainLinear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                               inputs: inputs)
        let strength: Double = SelectionHighlight<Int>.strength(highlight)
        guard strength > 0 else { return plain }
        let role: SIMD3<Double> = highlightRole(partClass, colour: inputs.colour)
        guard role != .zero else { return plain }
        // Every class with a role has the class cap 0.25.
        return LitShading.capLuminance(plain + role * strength, cap: SelectionHighlight<Int>.raisedCap(cap))
    }

    /// The colour the highlight adds to a class: sand for a held sector, brass for a free sector and for the metal of
    /// an uncoded pendulum, steel for a locked bob, the pendulum's own `colour` for a free bob and for the glyphs
    /// (badge and tag). Zero for the classes that the dial and pendulum programs never light: the shadow and every
    /// class of another program.
    ///
    /// Range: any class; channels of `colour` ≥ 0. Cost: O(1). Deterministic. GLSL twin `pt_highlightRole`.
    public static func highlightRole(_ partClass: TimeglassPartClass, colour: SIMD3<Double>) -> SIMD3<Double> {
        switch partClass {
        case .sectorHeld: return sand
        case .sectorFree, .brass: return brass
        case .steel: return steel
        case .bob, .glyph: return colour
        case .bed, .shadow, .markLit, .rail, .echoPast, .echoPresent, .echoFuture, .ringSynced, .contact, .backdrop:
            return .zero
        }
    }

    /// The colour of a class without a highlight: the R03-G19-05 formulas (spec §Classes).
    ///
    /// Range: channels ≥ 0; a capped class at or below its cap. Cost: O(1). Deterministic.
    private static func plainLinear(class partClass: TimeglassPartClass, normal: SIMD3<Double>,
                                    toViewer: SIMD3<Double>, look: TimeglassLook,
                                    inputs: TimeglassShadeInputs) -> SIMD3<Double> {
        let base: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let shine: Double = LitShading.specular(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: shine)
        let c: SIMD3<Double> = inputs.colour
        func dim(_ colour: SIMD3<Double>, _ core: Double) -> SIMD3<Double> {
            LitShading.capLuminance(LitShading.lamp(colour: colour, albedo: lampAlbedo, base: base, specular: spec,
                                                    core: core), cap: cap)
        }
        let slot: Double = 1 + (look.slotGain - 1) * inputs.slotUse
        let metal: SIMD3<Double> = LitShading.lamp(colour: brass, albedo: look.brassAlbedo, base: base,
                                                   specular: .zero, core: look.brassCore) + brass * shine
        switch partClass {
        case .bed:
            return LitShading.capLuminance(LitShading.lamp(colour: slate, albedo: look.bedAlbedo, base: base,
                                                           specular: spec, core: look.bedCore), cap: bedCap)
        case .shadow: return LitShading.capLuminance(slate * 0.5 * look.bedAlbedo * base, cap: shadowCap)
        case .brass: return LitShading.capLuminance(metal, cap: cap)
        case .steel:
            return LitShading.capLuminance(LitShading.lamp(colour: steel, albedo: look.steelAlbedo, base: base,
                                                           specular: spec, core: look.steelCore), cap: cap)
        case .bob:
            let glass: SIMD3<Double> = GlassShading.colour(
                tint: GlassShading.tint(white: frosted, colour: c, share: look.bobTint), albedo: lampAlbedo, lit: base,
                specular: spec, normal: normal, toViewer: toViewer, rimPower: rimPower, rimIntensity: rimIntensity,
                thicknessNm: inputs.filmThickness, filmIndex: look.filmIndex, filmStrength: look.filmShare,
                edgePower: filmEdgePower)
            return LitShading.capLuminance(glass, cap: cap)
        case .glyph: return dim(c, look.dimLevel)
        case .markLit: return dim(c, look.dimLevel) + emission(c, level: look.markLevel * inputs.onMark)
        case .rail: return dim(frosted, look.dimLevel)
        case .sectorHeld: return dim(sand, look.heldCore * slot)
        case .sectorFree: return LitShading.capLuminance(metal * slot, cap: cap)
        case .echoPast, .echoPresent, .echoFuture:
            let glass: SIMD3<Double> = GlassShading.tint(white: c, colour: frosted, share: look.glassTint)
            let sandy: SIMD3<Double> = GlassShading.tint(white: c, colour: sand, share: look.sandTint)
            let tinted: SIMD3<Double> = GlassShading.tint(white: glass, colour: sandy, share: inputs.sand)
            let lit: SIMD3<Double> = LitShading.lamp(colour: tinted, albedo: lampAlbedo, base: base, specular: spec,
                                                     core: look.dimLevel)
            let ghost: SIMD3<Double> = GlassShading.tint(white: inputs.night, colour: lit,
                                                         share: inputs.weight * look.echoShare * inputs.pulse)
            let level: Double = look.presentLevel * inputs.ghostGlow * inputs.presence * inputs.breath
            return LitShading.capLuminance(ghost, cap: cap) + emission(c, level: level)
        case .ringSynced: return dim(c, 0) + emission(c, level: look.ringLevel)
        case .contact: return dim(GlassShading.tint(white: steel, colour: red, share: 0.8), look.dimLevel)
        case .backdrop: return inputs.night
        }
    }

    /// `LitShading.encode(LitShading.fitted(linear(...)))`, `highlight` as there. Range: each channel sRGB 0 … 1. Cost:
    /// O(1). Deterministic.
    public static func color(class partClass: TimeglassPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: TimeglassLook, inputs: TimeglassShadeInputs,
                             highlight: Double = 0) -> SIMD3<Double> {
        LitShading.encode(LitShading.fitted(linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                                   inputs: inputs, highlight: highlight)))
    }

    /// The palette's linear backdrop at q: `RadialGradient.color(at:)`. Range: channels ≤ 0.05; any q. Cost: O(1).
    /// Deterministic.
    public static func backdropLinear(q: Double, look: TimeglassLook, palette: TimeglassPalette) -> SIMD3<Double> {
        look.backdrop(palette).color(at: q)
    }

    /// The palette's backdrop at q, sRGB-encoded. Range: each channel 0 … 1; any q. Cost: O(1). Deterministic.
    public static func backdrop(q: Double, look: TimeglassLook, palette: TimeglassPalette) -> SIMD3<Double> {
        LitShading.encode(backdropLinear(q: q, look: look, palette: palette))
    }

    /// The class of a vertex of `kind` with `code` (echoes: at undeformed height z) under `states`. `coded` false is
    /// the uncoded part: marks and rings `.glyph` (of pendulum 0's colour), dial `.sectorFree`, pendulum `.brass`,
    /// cursor `.rail`; a code past its runs takes the same class.
    ///
    /// Range: any code and index. Cost: O(1). Deterministic.
    public static func partClass(kind: TimeglassPartKind, index: Int, code: Int, z: Double,
                                 states: TimeglassStateUniforms, coded: Bool = true) -> TimeglassPartClass {
        let n: Int = states.pendulumCount
        switch kind {
        case .ground: return .bed
        case .frame: return .brass
        case .window, .cursor: return .rail
        case .marks:
            guard coded, code >= 0, code < n else { return .glyph }
            return states.onMark[code] > 0 ? .markLit : .glyph
        case .dial:
            guard coded, index >= 0, index < n, code >= 0, code <= states.loop else { return .sectorFree }
            if code == states.loop { return .glyph }
            return states.held[index][code] ? .sectorHeld : .sectorFree
        case .pendulum:
            guard coded, index >= 0, index < n else { return .brass }
            switch code {
            case 0: return .shadow
            case 2: return states.locked[index] ? .steel : .bob
            case 3: return .glyph
            default: return .brass
            }
        case .echoes:
            let t: Int = TimeglassPartCodes.echoTick(z: z)
            if states.presence(tick: t) > 0 { return .echoPresent }
            return Double(t) < states.present.tau ? .echoPast : .echoFuture
        case .verdict:
            if states.verdict == 2 { return .contact }
            return coded && code >= 0 && code < n ? .ringSynced : .glyph
        }
    }

    /// The deformed position and (unnormalised) normal of a pendulum or cursor vertex; every other kind, an uncoded
    /// part (`coded` false) and a resting present return the inputs unchanged.
    ///
    /// Range: any vertex of a compiled part. Every rod vertex keeps its undeformed distance from the rod's axis (A4).
    /// Cost: O(1). Deterministic.
    public static func deformed(kind: TimeglassPartKind, index: Int, code: Int, position: SIMD3<Double>,
                                normal: SIMD3<Double>, states: TimeglassStateUniforms,
                                coded: Bool = true) -> (position: SIMD3<Double>, normal: SIMD3<Double>) {
        guard coded, states.present.share != 0 else { return (position, normal) }
        var p: SIMD3<Double> = position, n: SIMD3<Double> = normal
        if kind == .pendulum, index >= 0, index < states.pendulumCount {
            let rod: SIMD4<Double> = states.rods[index]
            guard rod.z != 0 else { return (p, n) }
            guard code == 1 else {
                p.x += rod.z
                return (p, n)
            }
            let w: Double = (pivotHeight - p.y) / rodSpan
            let offset: Double = p.x - (rod.x + rod.y * w)
            p.x = rod.x + (rod.y + rod.z) * w + offset * rod.w
            let slope: Double = -((rod.y + rod.z) - rod.w * rod.y) / rodSpan
            n = SIMD3<Double>(n.x / rod.w, n.y - n.x * slope / rod.w, n.z)
        } else if kind == .cursor {
            guard code >= 1 else {
                p.z += states.slide
                return (p, n)
            }
            let cx: Double = states.dialOrigin.x + Double(code - 1), cz: Double = states.dialOrigin.y
            let s: Double = sin(states.turn), c: Double = cos(states.turn)
            let dx: Double = p.x - cx, dz: Double = p.z - cz
            p = SIMD3<Double>(cx + dx * c - dz * s, p.y, cz + dz * c + dx * s)
            n = SIMD3<Double>(n.x * c - n.z * s, n.y, n.z * c + n.x * s)
        }
        return (p, n)
    }
}

/// The scalar inputs of one shaded point; the defaults of `init` give a resting, neutral point off the present.
///
/// Range: the fields' own; values are not checked. Cost: O(1). Deterministic.
public struct TimeglassShadeInputs: Sendable, Equatable {
    /// The pendulum's linear colour.
    public var colour: SIMD3<Double>
    /// The backdrop's inner colour, toward which echoes fade.
    public var night: SIMD3<Double>
    /// The ghost weight, 0 … 1.
    public var weight: Double
    /// The sand weight, 0 … 1.
    public var sand: Double
    /// The echo's presence, 0 … 1.
    public var presence: Double
    /// The mark's on-mark weight, 0 … 1.
    public var onMark: Double
    /// The slot-in-use weight, 0 … 1; the drawn gain is 1 + (slotGain − 1) · slotUse.
    public var slotUse: Double
    /// The sand pulse's gain.
    public var pulse: Double
    /// The present echo's breathing gain.
    public var breath: Double
    /// The variety's present emission factor.
    public var ghostGlow: Double
    /// The film thickness at the point in nm.
    public var filmThickness: Double

    /// A point's inputs. Range: unchecked. Cost: O(1). Deterministic.
    public init(colour: SIMD3<Double>, night: SIMD3<Double> = .zero, weight: Double = 1, sand: Double = 0,
                presence: Double = 0, onMark: Double = 0, slotUse: Double = 0, pulse: Double = 1, breath: Double = 1,
                ghostGlow: Double = 1, filmThickness: Double = 360) {
        self.colour = colour
        self.night = night
        self.weight = weight
        self.sand = sand
        self.presence = presence
        self.onMark = onMark
        self.slotUse = slotUse
        self.pulse = pulse
        self.breath = breath
        self.ghostGlow = ghostGlow
        self.filmThickness = filmThickness
    }
}
