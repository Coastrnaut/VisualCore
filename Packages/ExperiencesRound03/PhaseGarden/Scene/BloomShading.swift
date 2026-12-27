// BloomShading — feature R03-G21-05 T-R03G2105-008, 012, 016, 020 (agent A) (FR-R03G2105-001, 003 … 009; spec §Surface
// classes; contracts specs/r03-g21-05-glsl-lighting-and-post-processing-v/contracts/look.md and motion.md). The CPU
// twin of the Phase Garden programs, built on the shared terms only: `LitShading` (base, specular, lamp, levelled,
// luminance cap, fit, encode), `GlassShading`, `GhostTrail`, `TravellingWave` and `RadialGradient`. The GLSL mirrors
// it term by term (parity 2/255 per channel, moved vertices within 0.5 px) and reads its constants from here (one
// owner per value).
//
// Highlight — feature R03-G21-06 T-R03G2106-018 (agent F) (FR-R03G2106-008; research D5 … D7; data-model.md §Highlight
// per class; contract specs/r03-g21-06-touch-and-spatial-interaction/contracts/interaction.md). `linear` and `color`
// take the strength of a selection. A lit class adds its own colour times the strength after its class cap, and the sum
// is capped at 0.40, a sector's at 0.26 with half the strength. A petal takes light and cap before its brightness
// share, so its phase stays readable; bloom and present light come after the highlight and are never raised by it. At
// strength 0 the colour is the one of R03-G21-05 bit for bit. The two sector values are not in `constants`.
import Foundation
import PhaseGardenCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The shaded classes, in the order of the spec's table. The backdrop is no case: it has its own function.
///
/// Range: 16 cases; the raw values number the parity grids. Cost: O(1). Deterministic.
public enum BloomSurface: Int, Sendable, CaseIterable {
    /// Bed; gusting and calm sector; badge and tag; free mark and cursor; locked mark; pollen arc and its beads; stem;
    /// pip; corolla; petal; trail bead; sync and hold ring; wilt frame.
    case bed = 0, gust, calm, glyph, frosted, steel, arc, nudge, stem, pip, corolla, petal, bead, sync, hold, contact
}

/// The scalars of one shaded point; the defaults of `init` give a resting, neutral, dark point.
///
/// Range: the fields' own; values are not checked, and a class reads only its own. Cost: O(1). Deterministic.
public struct BloomShadeInputs: Sendable, Equatable {
    /// The flower's linear colour c_k: gust, glyph, arc, corolla, petal, bead.
    public var colour: SIMD3<Double> = .zero
    /// The linear pollen light: bed, nudge, bead, sync, hold.
    public var light: SIMD3<Double> = .zero
    /// The backdrop's linear inner colour, toward which a bead fades.
    public var night: SIMD3<Double> = .zero
    /// The rosette's line, 0 … 1: bed.
    public var line: Double = 0
    /// The gain of the slot in use, 1 … slotGain: gust, calm.
    public var use: Double = 1
    /// The travelling gain of the slot, 1 ± pulseAmplitude: gust.
    public var wind: Double = 1
    /// The released weight ρ, 0 … 1: nudge.
    public var released: Double = 0
    /// The spent share u, 0 … 1: pip.
    public var spent: Double = 0
    /// The ghost weight, 0 … 1: bead.
    public var weight: Double = 1
    /// clamp(τ − t, 0, 1): bead.
    public var past: Double = 0
    /// max(0, 1 − |t − τ|): bead.
    public var presence: Double = 0
    /// The trail pulse's gain, 1 ± pulseAmplitude: bead.
    public var pulse: Double = 1
    /// The breathing gain, 1 ± rhythmAmplitude: bead; petal and corolla have it inside `level`.
    public var breath: Double = 1
    /// The light share after the cap, 0 … 1: petal.
    public var share: Double = 1
    /// The film thickness in nm: petal.
    public var thickness: Double = 0
    /// The grey weight A, 0 … 1: corolla, petal.
    public var grey: Double = 0
    /// The bloom light β, 0 … 1: corolla, petal.
    public var bloom: Double = 0
    /// The bloom light's luminance bloomLevel · petalGlow · breath: corolla, petal.
    public var level: Double = 0
    /// The reached weight y, 0 … 1: sync.
    public var synced: Double = 0
    /// The reached weight h, 0 … 1: hold.
    public var held: Double = 0

    /// The neutral point. Range: one value. Cost: O(1). Deterministic.
    public init() {}
}

/// The CPU twin of the Phase Garden GLSL, term by term, in Double; the one owner of the look's constants, which the
/// GLSL writer reads.
///
/// Range: any finite inputs; a zero normal or view takes the shared guard. Cost: O(1) per call. Deterministic.
public enum BloomShading {
    // MARK: Encoded constants

    /// The linear frosted glass of free marks, cursor, left pips and petals. Range: a constant. Cost: O(1).
    /// Deterministic.
    public static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// The linear steel of locked marks and of the wilt frame's base. Range: a constant. Cost: O(1). Deterministic.
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// The linear slate of bed and pollen arcs. Range: a constant. Cost: O(1). Deterministic.
    public static let slate: SIMD3<Double> = SIMD3<Double>(0.10, 0.11, 0.13)
    /// The linear warning red of the wilt frame. Range: a constant. Cost: O(1). Deterministic.
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// The linear pebble grey of calm sectors. Range: a constant. Cost: O(1). Deterministic.
    public static let pebble: SIMD3<Double> = SIMD3<Double>(0.26, 0.27, 0.28)
    /// The linear sap green of stems. Range: a constant. Cost: O(1). Deterministic.
    public static let sap: SIMD3<Double> = SIMD3<Double>(0.34, 0.52, 0.26)
    /// The linear ash of spent pips and the wilted flower. Range: a constant. Cost: O(1). Deterministic.
    public static let ash: SIMD3<Double> = SIMD3<Double>(0.42, 0.40, 0.38)
    /// The albedo of every lamp and of the petals' glass, 0.30. Range: a constant. Cost: O(1). Deterministic.
    public static let lampAlbedo: Double = 0.30
    /// The luminance cap of every class but the bed before its emission, 0.25. Range: a constant. Cost: O(1).
    /// Deterministic.
    public static let cap: Double = 0.25
    /// The bed's luminance cap, 0.07. Range: a constant. Cost: O(1). Deterministic.
    public static let bedCap: Double = 0.07
    /// The glass rim's exponent, 2.5. Range: a constant. Cost: O(1). Deterministic.
    public static let rimPower: Double = 2.5
    /// The glass rim's intensity, 0.35. Range: a constant. Cost: O(1). Deterministic.
    public static let rimIntensity: Double = 0.35
    /// The film's edge power, 0: the film shows face-on. Range: a constant. Cost: O(1). Deterministic.
    public static let filmEdgePower: Double = 0
    /// The glow threshold of tiers 0 … 2, 0.55. Range: a constant. Cost: O(1). Deterministic.
    public static let glowThreshold: Double = 0.55
    /// The 14 constants above in encoding order, for `LookEncoding.constantsLine`. Range: seven colours, seven
    /// scalars. Cost: O(1). Deterministic.
    public static var constants: [LookConstant] {
        [.color(frosted), .color(steel), .color(slate), .color(red), .color(pebble), .color(sap), .color(ash),
         .scalar(lampAlbedo), .scalar(cap), .scalar(bedCap), .scalar(rimPower), .scalar(rimIntensity),
         .scalar(filmEdgePower), .scalar(glowThreshold)]
    }

    // MARK: Highlight constants (R03-G21-06, not encoded)

    /// The share of the highlight on the sector of a selected slot, 0.5, so its badge stays readable. Range: a
    /// constant. Cost: O(1). Deterministic.
    public static let sectorShare: Double = 0.5
    /// The luminance cap of a highlighted sector, 0.26, below 0.40 ÷ 1.5. The cap of every other highlighted class is
    /// `SelectionHighlight.cap`, 0.40. Range: a constant. Cost: O(1). Deterministic.
    public static let sectorHighlightCap: Double = 0.26

    // MARK: Values of the scene compiler (by reference, not encoded)

    /// The plan radius of tick 0, 2.40. Range: a constant. Cost: O(1). Deterministic.
    public static let tickOrigin: Double = PhaseGardenSceneCompiler.trailStart
    /// The plan distance of two ticks, 0.40. Range: a constant. Cost: O(1). Deterministic.
    public static let tickPitch: Double = PhaseGardenSceneCompiler.tickPitch
    /// The plan radius of the heads, 1.60. Range: a constant. Cost: O(1). Deterministic.
    public static let headRadius: Double = PhaseGardenSceneCompiler.headRadius
    /// The base height of petals and corolla, 0.86. Range: a constant. Cost: O(1). Deterministic.
    public static let headY: Double = PhaseGardenSceneCompiler.headY
    /// The height of a raised petal, 0.12. Range: a constant. Cost: O(1). Deterministic.
    public static let petalRaised: Double = PhaseGardenSceneCompiler.petalRaised
    /// The height of a low petal, 0.04. Range: a constant. Cost: O(1). Deterministic.
    public static let petalFlat: Double = PhaseGardenSceneCompiler.petalFlat
    /// The base height of the pips, 0.10. Range: a constant. Cost: O(1). Deterministic.
    public static let pipBase: Double = PhaseGardenSceneCompiler.bedTop
    /// The height of a spent pip, 0.10. Range: a constant. Cost: O(1). Deterministic.
    public static let pipRaised: Double = PhaseGardenSceneCompiler.pipRaised
    /// The height of a left pip, 0.04. Range: a constant. Cost: O(1). Deterministic.
    public static let pipFlat: Double = PhaseGardenSceneCompiler.pipFlat
    /// The radius of a petal's centre about its head, 0.26. Range: a constant. Cost: O(1). Deterministic.
    public static let petalCentre: Double = (PhaseGardenSceneCompiler.petalInner + PhaseGardenSceneCompiler.petalOuter)
        / 2
    /// The plan radius of the slot pointer, 1.00. Range: a constant. Cost: O(1). Deterministic.
    public static let pointerReach: Double = PhaseGardenSceneCompiler.pointerReach

    // MARK: Values a frame derives

    /// The breath of present beads and blooms: `TravellingWave.gain` with wave 0 and rhythm `rhythmAmplitude`.
    ///
    /// Range: 1 ± rhythmAmplitude; any frame index `beat`, `period` ≥ 1. Cost: one sine. Deterministic.
    public static func breath(look: BloomLook, beat: Int, period: Int) -> Double {
        TravellingWave.gain(core: 1, wave: 0, length: look.pulseLength, rhythm: look.rhythmAmplitude, position: 0,
                            beat: beat, period: period)
    }

    /// The wind of slot `slot` of `loop`: `TravellingWave.gain` with wave `pulseAmplitude`, length 1 and position
    /// slot ÷ loop.
    ///
    /// Range: 1 ± pulseAmplitude; any frame index `beat`, `period` ≥ 1. Cost: one sine. Deterministic.
    public static func wind(slot: Int, loop: Int, look: BloomLook, beat: Int, period: Int) -> Double {
        TravellingWave.gain(core: 1, wave: look.pulseAmplitude, length: 1, rhythm: 0,
                            position: Double(slot) / Double(max(loop, 1)), beat: beat, period: period)
    }

    /// The trail pulse at tick `tick`: `TravellingWave.gain` with wave `pulseAmplitude` · `past`, length `pulseLength`
    /// and position tick ÷ horizon.
    ///
    /// Range: 1 ± pulseAmplitude; 1 on the future side. Cost: one sine. Deterministic.
    public static func pulse(tick: Int, horizon: Int, past: Double, look: BloomLook, beat: Int, period: Int) -> Double {
        TravellingWave.gain(core: 1, wave: look.pulseAmplitude * past, length: look.pulseLength, rhythm: 0,
                            position: Double(tick) / Double(max(horizon, 1)), beat: beat, period: period)
    }

    /// A bead's `GhostTrail.weight` at `age` = |t − τ| with the look's life, curve and floor and the variety's trail
    /// factor.
    ///
    /// Range: ghostFloor … 1, never rising with the age. Cost: one power. Deterministic.
    public static func ghostWeight(age: Double, look: BloomLook, variety: BloomVariety) -> Double {
        GhostTrail.weight(age: age, life: look.ghostLife, curve: look.ghostCurve, ghostFloor: look.ghostFloor,
                          opacity: variety.ghostTrail)
    }

    /// The film thickness of petal `petal` of `period`: filmMin + (filmMax − filmMin) (petal + 0.5) ÷ period.
    ///
    /// Range: filmMin … filmMax in nm for a petal of the flower. Cost: O(1). Deterministic.
    public static func filmThickness(petal: Int, of period: Int, look: BloomLook) -> Double {
        look.filmMin + (look.filmMax - look.filmMin) * (Double(petal) + 0.5) / Double(max(period, 1))
    }

    /// The bloom light's luminance, bloomLevel · petalGlow · breath. Range: 0.5624 … 0.9324 for the standard table.
    /// Cost: O(1). Deterministic.
    public static func level(look: BloomLook, variety: BloomVariety, breath: Double) -> Double {
        look.bloomLevel * variety.petalGlow * breath
    }

    /// The rosette's line at plan place (`x`, `z`) for `flowers` spokes: 1 on every bead's place of a whole tick on a
    /// spoke, drawn in by `scallop` ticks between two spokes, faded by `GhostTrail.weight` with the distance to `tau`.
    ///
    /// Range: 0 … 1; 0 more than half a tick inside tick 0. Cost: two powers, two cosines. Deterministic.
    public static func rosette(x: Double, z: Double, flowers: Int, tau: Double, look: BloomLook) -> Double {
        let ticks: Double = ((x * x + z * z).squareRoot() - tickOrigin) / tickPitch
        guard ticks >= -0.5 else { return 0 }
        let leaf: Double = (1 - cos(Double(flowers) * atan2(x, -z))) * 0.5
        let place: Double = ticks - look.scallop * leaf
        let wave: Double = max(0.5 + 0.5 * cos(2 * Double.pi * place), 0)
        return pow(wave, look.lineSharp) * GhostTrail.weight(age: abs(place - tau), life: look.ghostLife,
                                                             curve: look.ghostCurve, ghostFloor: look.ghostFloor,
                                                             opacity: 1)
    }

    // MARK: Class and inputs of a point

    /// The class of a vertex or fragment with `code` of drawn kind `kind`; `coded` false gives the dark case (calm,
    /// arc, stem, frosted, sync ring; the wilt frame stays the frame).
    ///
    /// Range: any code; one past a part's runs takes the kind's last class. Cost: O(1). Deterministic.
    public static func surface(kind: BloomDrawKind, code: Int, states: BloomStateUniforms,
                               coded: Bool = true) -> BloomSurface {
        switch kind {
        case .ground: return .bed
        case .loop:
            guard coded else { return .calm }
            if code < 8 { return states.slotFlowers[slotIndex(code)] > 0 ? .gust : .calm }
            if code < 16 { return .glyph }
            return code == 16 ? .frosted : .steel
        case .pollen: return coded && code % 2 != 0 ? .nudge : .arc
        case .plant:
            guard coded else { return .stem }
            if code >= BloomPartCodes.firstPip { return .pip }
            return code == 1 ? .glyph : .stem
        case .corolla: return .corolla
        case .petals: return .petal
        case .trail: return .bead
        case .cursor: return .frosted
        case .verdict:
            if states.verdict == BloomVerdictRecord.wilted { return .contact }
            return coded && code == 1 ? .hold : .sync
        }
    }

    /// The inputs of that point. `index` is the flower for plant, corolla, petals and trail and 0 otherwise. A trail
    /// reads its tick from `position` by the band rule, the ground its rosette.
    ///
    /// Range: any code and index (clamped into the states' arrays); any frame index `beat`. `coded` false leaves
    /// every gain and light at rest. Cost: O(1). Deterministic.
    public static func inputs(kind: BloomDrawKind, index: Int, code: Int, position: SIMD3<Double>,
                              states: BloomStateUniforms, look: BloomLook, palette: BloomPalette,
                              variety: BloomVariety, beat: Int, coded: Bool = true) -> BloomShadeInputs {
        let stops: [SIMD3<Double>] = look.colours(palette)
        let period: Int = look.beatPeriod(variety: variety)
        let k: Int = flowerIndex(index)
        var q: BloomShadeInputs = BloomShadeInputs()
        q.light = stops[BloomStateUniforms.maxFlowers]
        q.night = look.backdrop(palette).inner
        q.colour = stops[k]
        switch kind {
        case .ground:
            q.line = rosette(x: position.x, z: position.z, flowers: states.flowerCount, tau: states.present.tau,
                             look: look)
        case .loop:
            guard coded else { break }
            let slot: Int = slotIndex(code < 8 ? code : code - 8)
            q.colour = stops[flowerIndex(states.slotFlowers[slot] - 1)]
            guard code < 8 else { break }
            let p: Double = states.present.share
            let used: Double = (slot == states.slots.x ? 1 - p : 0) + (slot == states.slots.y ? p : 0)
            q.use = 1 + (look.slotGain - 1) * used
            q.wind = wind(slot: slot, loop: states.loop, look: look, beat: beat, period: period)
        case .pollen:
            let link: Int = min(max((coded ? code : 0) / 2, 0), BloomStateUniforms.maxLinks - 1)
            let source: Int = flowerIndex(states.linkSources[link])
            q.colour = stops[source]
            q.released = coded ? states.released[source] : 0
        case .plant:
            guard coded, code >= BloomPartCodes.firstPip else { break }
            q.spent = states.spent[k][pipIndex(code)]
        case .corolla, .petals:
            q.grey = states.greys[k]
            q.bloom = coded ? states.lights[k] : 0
            q.level = level(look: look, variety: variety, breath: breath(look: look, beat: beat, period: period))
            guard kind == .petals else { break }
            let petal: Int = petalIndex(code)
            q.share = states.petalShades[k][petal]
            q.thickness = filmThickness(petal: petal, of: states.periods[k], look: look)
        case .trail:
            let tick: Int = BloomPartCodes.beadTick(x: position.x, z: position.z)
            let tau: Double = states.present.tau
            q.past = GhostTrail.past(tick: tick, present: tau)
            q.presence = GhostTrail.presence(tick: tick, present: tau)
            q.weight = ghostWeight(age: abs(Double(tick) - tau), look: look, variety: variety)
            q.pulse = pulse(tick: tick, horizon: states.horizon, past: q.past, look: look, beat: beat, period: period)
            q.breath = breath(look: look, beat: beat, period: period)
        case .cursor: break
        case .verdict:
            q.synced = coded ? states.synced : 0
            q.held = coded ? states.held : 0
        }
        return q
    }

    // MARK: Colour

    /// The linear colour of a class before the fit (spec §Surface classes), lit by a selection of strength `highlight`.
    ///
    /// Range: channels ≥ 0; a class without emission at or below its cap, a highlighted one at or below 0.40 (a sector
    /// 0.26). Any length of `normal` and `toViewer`. `highlight` counts as `SelectionHighlight.strength`: 0, the
    /// default, a negative or a non-finite one is the colour without a selection bit for bit, above 1 counts as 1.
    /// Cost: O(1). Deterministic.
    public static func linear(class surface: BloomSurface, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: BloomLook, inputs: BloomShadeInputs, highlight: Double = 0) -> SIMD3<Double> {
        let base: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let shine: SIMD3<Double> = SIMD3<Double>(
            repeating: LitShading.specular(normal: normal, toViewer: toViewer, light: look.light))
        let c: SIMD3<Double> = inputs.colour
        func lamp(_ colour: SIMD3<Double>, _ core: Double, albedo: Double = lampAlbedo,
                  cap limit: Double = cap) -> SIMD3<Double> {
            LitShading.capLuminance(LitShading.lamp(colour: colour, albedo: albedo, base: base, specular: shine,
                                                    core: core), cap: limit)
        }
        let strength: Double = SelectionHighlight<Int>.strength(highlight)
        func raised(_ colour: SIMD3<Double>, share: Double = 1, cap limit: Double = SelectionHighlight<Int>.cap)
            -> SIMD3<Double> {
            guard strength > 0 else { return colour }
            return LitShading.capLuminance(colour + highlightRole(surface, look: look, inputs: inputs)
                * (strength * share), cap: limit)
        }
        switch surface {
        case .bed:
            return lamp(GlassShading.tint(white: slate, colour: inputs.light, share: look.mandalaShare * inputs.line),
                        look.bedCore, albedo: look.bedAlbedo, cap: bedCap)
        case .gust:
            return raised(lamp(c, look.gustCore * inputs.use * inputs.wind), share: sectorShare,
                          cap: sectorHighlightCap)
        case .calm:
            return raised(lamp(pebble, look.calmCore * inputs.use), share: sectorShare, cap: sectorHighlightCap)
        case .glyph: return raised(lamp(c, look.dimLevel))
        case .frosted: return raised(lamp(frosted, look.dimLevel))
        case .steel: return raised(lamp(steel, look.steelCore, albedo: look.steelAlbedo))
        case .arc: return lamp(GlassShading.tint(white: slate, colour: c, share: look.arcTint), look.arcCore)
        case .nudge: return lamp(inputs.light, look.nudgeCore * (1 + (look.releaseGain - 1) * inputs.released))
        case .stem: return raised(lamp(sap, look.stemCore))
        case .pip:
            return lamp(GlassShading.tint(white: frosted, colour: ash, share: inputs.spent),
                        look.dimLevel + (look.spentCore - look.dimLevel) * inputs.spent)
        case .corolla:
            return GlassShading.tint(white: raised(lamp(hue(look: look, inputs: inputs), look.corollaCore)),
                                     colour: LitShading.levelled(c, luminance: inputs.level), share: inputs.bloom)
        case .petal:
            let glass: SIMD3<Double> = GlassShading.colour(
                tint: GlassShading.tint(white: frosted, colour: hue(look: look, inputs: inputs),
                                        share: look.petalTint),
                albedo: lampAlbedo, lit: base + SIMD3<Double>(repeating: look.petalCore / lampAlbedo), specular: shine,
                normal: normal, toViewer: toViewer, rimPower: rimPower, rimIntensity: rimIntensity,
                thicknessNm: inputs.thickness, filmIndex: look.filmIndex,
                filmStrength: look.filmShare * (1 - inputs.grey), edgePower: filmEdgePower)
            return GlassShading.tint(white: raised(LitShading.capLuminance(glass, cap: cap)) * inputs.share,
                                     colour: LitShading.levelled(c, luminance: inputs.level), share: inputs.bloom)
        case .bead:
            let ahead: SIMD3<Double> = GlassShading.tint(white: c, colour: frosted, share: look.futureTint)
            let behind: SIMD3<Double> = GlassShading.tint(white: c, colour: inputs.light, share: look.pastTint)
            let lit: SIMD3<Double> = LitShading.lamp(
                colour: GlassShading.tint(white: ahead, colour: behind, share: inputs.past), albedo: lampAlbedo,
                base: base, specular: shine, core: look.trailCore)
            let ghost: SIMD3<Double> = GlassShading.tint(white: inputs.night, colour: lit,
                                                         share: inputs.weight * look.trailShare * inputs.pulse)
            return raised(LitShading.capLuminance(ghost, cap: cap), share: 1 - inputs.presence)
                + LitShading.levelled(c, luminance: look.presentLevel * inputs.presence * inputs.breath)
        case .sync: return lamp(inputs.light, look.syncCore * (1 + (look.syncGain - 1) * inputs.synced))
        case .hold:
            return lamp(inputs.light, look.syncCore)
                + LitShading.levelled(inputs.light, luminance: look.holdLevel * inputs.held)
        case .contact: return lamp(GlassShading.tint(white: steel, colour: red, share: 0.8), look.dimLevel)
        }
    }

    /// `linear` fitted and encoded: `LitShading.encode(LitShading.fitted(…))`. Range: each channel sRGB 0 … 1;
    /// `highlight` as there. Cost: O(1). Deterministic.
    public static func color(class surface: BloomSurface, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: BloomLook, inputs: BloomShadeInputs, highlight: Double = 0) -> SIMD3<Double> {
        LitShading.encode(LitShading.fitted(linear(class: surface, normal: normal, toViewer: toViewer, look: look,
                                                   inputs: inputs, highlight: highlight)))
    }

    /// The colour the highlight adds to a class, the colour its lamp has: a sector's, badge's and tag's wind or flower
    /// colour, pebble for a calm sector, frosted glass or steel for a mark, sap for a stem, the flower's hue for
    /// corolla and petal and its colour for a bead; `.zero` for a class that is never lit.
    ///
    /// Range: channels 0 … 1. Cost: O(1). Deterministic.
    public static func highlightRole(_ surface: BloomSurface, look: BloomLook,
                                     inputs: BloomShadeInputs) -> SIMD3<Double> {
        switch surface {
        case .gust, .glyph, .bead: return inputs.colour
        case .calm: return pebble
        case .frosted: return frosted
        case .steel: return steel
        case .stem: return sap
        case .corolla, .petal: return hue(look: look, inputs: inputs)
        case .bed, .arc, .nudge, .pip, .sync, .hold, .contact: return .zero
        }
    }

    /// The slot whose centre angle is nearest to the plan place (`x`, `z`) on a dial of `loop` slots; half-way counts
    /// for the later slot, up to the last bit of the angle. The marks of a dial carry no slot in their code, so the
    /// highlight finds theirs with it.
    ///
    /// Range: 0 ..< `loop`; 0 for a loop below 1 or a place that is not finite. Cost: one arc tangent. Deterministic.
    public static func markSlot(x: Double, z: Double, loop: Int) -> Int {
        guard loop > 0, x.isFinite, z.isFinite else { return 0 }
        let turns: Double = atan2(x, -z) / (2 * Double.pi)
        let slot: Int = Int((turns * Double(loop) + 0.5).rounded(.down))
        return (slot % loop + loop) % loop
    }

    /// A petal's opacity, petalAlpha + (1 − petalAlpha) · `bloom`. Range: petalAlpha … 1. Cost: O(1). Deterministic.
    public static func opacity(look: BloomLook, bloom: Double) -> Double {
        look.petalAlpha + (1 - look.petalAlpha) * bloom
    }

    /// The premultiplied blend `petal` · `opacity` + `over` · (1 − `opacity`), all three colours encoded.
    ///
    /// Range: between the two colours for an opacity 0 … 1. Cost: O(1). Deterministic.
    public static func composite(petal: SIMD3<Double>, opacity: Double, over: SIMD3<Double>) -> SIMD3<Double> {
        petal * opacity + over * (1 - opacity)
    }

    /// The palette's backdrop at `q` (`RadialGradient.color(at:)`), sRGB-encoded. Range: each channel 0 … 1; any `q`.
    /// Cost: O(1). Deterministic.
    public static func backdrop(q: Double, look: BloomLook, palette: BloomPalette) -> SIMD3<Double> {
        LitShading.encode(look.backdrop(palette).color(at: q))
    }

    // MARK: Motion

    /// The drawn place of a compiled vertex; `index` is the flower for plant, corolla and petals and 0 otherwise. Pips
    /// scale about 0.10, petals and corolla about 0.86, the cursor's ring grows along each vertex's own direction from
    /// the axis and the pointer is shifted as one body; normals stay as compiled. A corolla at opening 0 lies flat on
    /// 0.86; the vertex shader moves it out of the clip volume.
    ///
    /// Range: any vertex of a compiled part; `coded` false and every other kind move nothing. Cost: O(1).
    /// Deterministic.
    public static func moved(kind: BloomDrawKind, index: Int, code: Int, position: SIMD3<Double>,
                             normal: SIMD3<Double>, states: BloomStateUniforms,
                             coded: Bool = true) -> (position: SIMD3<Double>, normal: SIMD3<Double>) {
        guard coded else { return (position, normal) }
        var p: SIMD3<Double> = position
        let k: Int = flowerIndex(index)
        switch kind {
        case .plant:
            guard code >= BloomPartCodes.firstPip else { break }
            p.y = pipBase + (p.y - pipBase) * states.pipScales[k][pipIndex(code)]
        case .corolla: p.y = headY + (p.y - headY) * states.corollas[k]
        case .petals: p.y = headY + (p.y - headY) * states.petalScales[k][petalIndex(code)]
        case .cursor:
            guard code == 0 else {
                p.x += states.pointerShift.x
                p.z += states.pointerShift.y
                break
            }
            let radius: Double = (p.x * p.x + p.z * p.z).squareRoot()
            guard radius > 0 else { break }
            p.x += p.x / radius * states.ringShift
            p.z += position.z / radius * states.ringShift
        case .ground, .loop, .pollen, .trail, .verdict: break
        }
        return (p, normal)
    }

    // MARK: Shared pieces of the classes

    /// The flower's colour toward ash by its grey weight, m_k = tint(c_k, ash, ashShare · A). Range: between the two
    /// colours. Cost: O(1). Deterministic.
    static func hue(look: BloomLook, inputs: BloomShadeInputs) -> SIMD3<Double> {
        GlassShading.tint(white: inputs.colour, colour: ash, share: look.ashShare * inputs.grey)
    }

    /// `index` clamped to a flower, 0 … 3. Cost: O(1).
    private static func flowerIndex(_ index: Int) -> Int { min(max(index, 0), BloomStateUniforms.maxFlowers - 1) }

    /// `slot` clamped to a slot, 0 … 7. Cost: O(1).
    private static func slotIndex(_ slot: Int) -> Int { min(max(slot, 0), BloomStateUniforms.maxSlots - 1) }

    /// The petal of `code`, clamped to 0 … 11 as in the vertex shader. Cost: O(1).
    private static func petalIndex(_ code: Int) -> Int {
        min(max(code - BloomPartCodes.firstPetal, 0), BloomStateUniforms.maxPetals - 1)
    }

    /// The pip of `code`, clamped to 0 … 5 as in the vertex shader. Cost: O(1).
    private static func pipIndex(_ code: Int) -> Int {
        min(max(code - BloomPartCodes.firstPip, 0), BloomStateUniforms.maxPips - 1)
    }
}
