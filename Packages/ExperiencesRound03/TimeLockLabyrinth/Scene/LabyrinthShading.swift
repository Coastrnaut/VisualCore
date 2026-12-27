// LabyrinthShading — feature R03-G20-05 T-R03G2005-015, 019, 023, 027 (agent B) (FR-R03G2005-001 … 009; spec §Surface
// classes with ruling R1; research D3, D4, D5; contract
// specs/r03-g20-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU twin of the Time-Lock Labyrinth
// programs, built on the shared terms only: `LitShading` (base, specular, lamp, levelled, luminance cap, fit, encode),
// `GlassShading`, `TravellingWave` and `RadialGradient`; the echo weights are `GhostTrail`'s, handed in by the caller.
// The GLSL mirrors it term by term (parity 2/255 per channel, moved vertices within 0.5 px) and reads its constants
// from here (one owner per value).
//
// Highlight — feature R03-G20-06 T-R03G2006-018 (FR-R03G2006-008; research D5; contract
// specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md §TimeLockLabyrinthScene, §Shader surface).
// With s the strength of the gain (`SelectionHighlight.strength`) above 0, a part of the selected gate gets its role
// colour (`highlightRole`) times s after its class cap and is capped again at `SelectionHighlight.raisedCap`, 0.40; at
// s = 0 the expression of R03-G20-05 runs alone. An open lintel is two terms: only its metal is lit, its light lies
// above the raised cap and stays. The caller gives the share of the gain: `tileShare` for the gate's floor tile,
// `dialShare` for the dial outside the chosen slot, else 1. The three constants are not encoded in the look.
import Foundation
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The CPU twin of the Time-Lock Labyrinth GLSL, term by term, in Double; the one owner of the look's constants, which
/// the GLSL writer reads.
///
/// Range: any finite inputs; a zero normal takes the shared guard. Cost: O(1) per call. Deterministic.
public enum LabyrinthShading {
    /// Linear brass.
    public static let brass: SIMD3<Double> = SIMD3<Double>(0.78, 0.56, 0.24)
    /// Linear steel.
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// Linear clear glass.
    public static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// Linear slate.
    public static let slate: SIMD3<Double> = SIMD3<Double>(0.10, 0.11, 0.13)
    /// Linear warning red.
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// Linear stone.
    public static let stone: SIMD3<Double> = SIMD3<Double>(0.62, 0.58, 0.50)
    /// The albedo of every lamp and of the panes' glass, 0.30.
    public static let lampAlbedo: Double = 0.30
    /// The luminance cap of every other non-emitting class.
    public static let cap: Double = 0.25
    /// The luminance cap of the bed.
    public static let bedCap: Double = 0.07
    /// The luminance cap of a pane.
    public static let paneCap: Double = 0.20
    /// The glass rim's exponent.
    public static let rimPower: Double = 2.5
    /// The glass rim's intensity.
    public static let rimIntensity: Double = 0.35
    /// The film's edge power.
    public static let filmEdgePower: Double = 0
    /// The glow threshold of tiers 0 … 2, 0.55.
    public static let glowThreshold: Double = 0.55
    /// The pane's top, the compiler's `panelY` + `panelHeight` ÷ 2 (0.84); not encoded.
    public static let paneTop: Double = TimeLockLabyrinthSceneCompiler.panelY
        + TimeLockLabyrinthSceneCompiler.panelHeight / 2
    /// The pane's width, the compiler's `panelAcross` (0.56); not encoded.
    public static let paneWidth: Double = TimeLockLabyrinthSceneCompiler.panelAcross
    /// The pane's height, the compiler's `panelHeight` (0.68); not encoded.
    public static let paneHeight: Double = TimeLockLabyrinthSceneCompiler.panelHeight
    /// The echo stacks' origin, the compiler's `timeBase` (1.60); not encoded.
    public static let bandOrigin: Double = TimeLockLabyrinthSceneCompiler.timeBase
    /// The echo stacks' pitch, the compiler's `tickPitch` (0.25); not encoded.
    public static let tickPitch: Double = TimeLockLabyrinthSceneCompiler.tickPitch
    /// The share of the highlight on the selected dial outside the chosen slot, 0.6 (R03-G20-06); not encoded.
    public static let dialShare: Double = 0.6
    /// The share of the highlight on the floor tile of the selected gate, 2; the strength is at most 1 (R03-G20-06);
    /// not encoded.
    public static let tileShare: Double = 2
    /// The 14 constants of spec §Canonical encoding in order (26 numbers).
    public static let constants: [LookConstant] = [
        .color(brass), .color(steel), .color(frosted), .color(slate), .color(red), .color(stone), .scalar(lampAlbedo),
        .scalar(cap), .scalar(bedCap), .scalar(paneCap), .scalar(rimPower), .scalar(rimIntensity),
        .scalar(filmEdgePower), .scalar(glowThreshold),
    ]

    /// d(p) = clamp((p − doorHold) ÷ (1 − doorHold), 0, 1), the shared window share. Range: any p. Cost: O(1).
    /// Deterministic.
    public static func doorShare(_ share: Double, look: LabyrinthLook) -> Double {
        TickBlend.windowShare(share, from: look.doorHold, to: 1)
    }

    /// The breath 1 + rhythmAmplitude · sin(2π beat ÷ period). Range: 1 ± the amplitude. Cost: O(1). Deterministic.
    public static func breath(look: LabyrinthLook, beat: Int, period: Int) -> Double {
        TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm: look.rhythmAmplitude, position: 0,
                            beat: TravellingWave.reducedBeat(beat, period: period), period: period)
    }

    /// The film thickness at drawn height y, linear from `paneTop` − `paneHeight` to `paneTop` and clamped. Range:
    /// filmMin … filmMax; a non-finite y counts as the foot. Cost: O(1). Deterministic.
    public static func filmThickness(y: Double, look: LabyrinthLook) -> Double {
        let foot: Double = paneTop - paneHeight
        let share: Double = y.isFinite ? min(max((y - foot) / paneHeight, 0), 1) : 0
        return look.filmMin + (look.filmMax - look.filmMin) * share
    }

    /// Whether the slat at across coordinate x (0 … 1) of a pane with `open` flags and loop L is bright. Range: x is
    /// clamped to slot 0 … L − 1; a non-finite x counts as 0. Cost: O(1). Deterministic.
    public static func slatIsOpen(x: Double, open: [Bool], loop: Int) -> Bool {
        guard loop > 0 else { return false }
        let across: Double = x.isFinite ? min(max(x, 0), 1) : 0
        let slot: Int = min(Int((Double(loop) * across).rounded(.down)), loop - 1)
        return open.indices.contains(slot) && open[slot]
    }

    /// The linear colour of a class before the fit (spec §Surface classes with R1). Inputs a class does not use are
    /// ignored; `.backdrop` gives `inputs.night`. A `highlight` above 0 adds the class's role colour times its strength
    /// after the class cap and caps the sum at 0.40 (R03-G20-06); an open lintel's light and every class without a role
    /// stay, and 0 is the colour of R03-G20-05 bit for bit.
    ///
    /// Range: channels ≥ 0; any `highlight` (non-finite or ≤ 0 counts as 0, above 1 as 1). Cost: O(1). Deterministic.
    /// GLSL twin of the highlight: `tl_highlighted`.
    public static func linear(class partClass: LabyrinthPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: LabyrinthLook, inputs: LabyrinthShadeInputs,
                              highlight: Double = 0) -> SIMD3<Double> {
        let strength: Double = SelectionHighlight<Int>.strength(highlight)
        let role: SIMD3<Double> = Self.role(partClass, door: inputs.door)
        guard strength > 0, role != .zero else {
            return plain(class: partClass, normal: normal, toViewer: toViewer, look: look, inputs: inputs)
        }
        // The metal of an open lintel is that of its posts; the light is blended over it afterwards.
        let isLintel: Bool = partClass == .lintelOpen
        let dark: SIMD3<Double> = plain(class: isLintel ? .brass : partClass, normal: normal, toViewer: toViewer,
                                        look: look, inputs: inputs)
        let lit: SIMD3<Double> = LitShading.capLuminance(dark + role * strength,
                                                         cap: SelectionHighlight<Int>.raisedCap(cap))
        return isLintel ? lintel(metal: lit, look: look, inputs: inputs) : lit
    }

    /// The colour the highlight adds to a class (R03-G20-06): brass for the frame, the lintel's metal, a closed slot
    /// and the floor tile; the palette's door light for an open slot; frosted for a free hub, steel for a locked one;
    /// zero for every other class, which the highlight never changes.
    ///
    /// Range: channels 0 … 1. Cost: O(1). Deterministic. GLSL twin `tl_dialRole` for the dial; the frame and the tile
    /// take `TL_BRASS`.
    public static func highlightRole(_ partClass: LabyrinthPartClass, palette: LabyrinthPalette,
                                     look: LabyrinthLook) -> SIMD3<Double> {
        role(partClass, door: look.colours(palette)[1])
    }

    /// `highlightRole` with the door light given. Cost: O(1). Deterministic.
    private static func role(_ partClass: LabyrinthPartClass, door: SIMD3<Double>) -> SIMD3<Double> {
        switch partClass {
        case .tile, .tileWalked, .brass, .lintelOpen, .sectorClosed: return brass
        case .sectorOpen: return door
        case .hubFree: return frosted
        case .hubLocked: return steel
        case .bed, .goalDim, .goalLit, .rail, .glyph, .pane, .echoPast, .echoPresent, .echoFuture, .sweep, .traveler,
             .body, .ring, .contact, .backdrop:
            return .zero
        }
    }

    /// An opening lintel: `metal` blended with the door's light by the openness; the light is neither raised nor
    /// capped. Range: channels ≥ 0. Cost: O(1). Deterministic.
    private static func lintel(metal: SIMD3<Double>, look: LabyrinthLook,
                               inputs: LabyrinthShadeInputs) -> SIMD3<Double> {
        let level: Double = look.openLevel * inputs.doorGlow * inputs.breath
        return GlassShading.tint(white: metal, colour: LitShading.levelled(inputs.door, luminance: level),
                                 share: inputs.openness)
    }

    /// The colour of a class without a highlight: the R03-G20-05 formulas. Range, cost: as `linear`. Deterministic.
    private static func plain(class partClass: LabyrinthPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                              look: LabyrinthLook, inputs: LabyrinthShadeInputs) -> SIMD3<Double> {
        let base: SIMD3<Double> = LitShading.base(normal: normal, toViewer: toViewer, light: look.light)
        let shine: Double = LitShading.specular(normal: normal, toViewer: toViewer, light: look.light)
        let spec: SIMD3<Double> = SIMD3<Double>(repeating: shine)
        func lamp(_ colour: SIMD3<Double>, _ core: Double, albedo: Double = lampAlbedo,
                  limit: Double = cap) -> SIMD3<Double> {
            LitShading.capLuminance(LitShading.lamp(colour: colour, albedo: albedo, base: base, specular: spec,
                                                    core: core), cap: limit)
        }
        let metal: SIMD3<Double> = LitShading.lamp(colour: brass, albedo: look.brassAlbedo, base: base,
                                                   specular: .zero, core: look.brassCore) + brass * shine
        let use: Double = 1 + (look.slotGain - 1) * inputs.slotUse
        switch partClass {
        case .bed: return lamp(slate, look.bedCore, albedo: look.bedAlbedo, limit: bedCap)
        case .tile, .tileWalked:
            let walked: Double = partClass == .tileWalked ? inputs.walked : 0
            let tint: SIMD3<Double> = GlassShading.tint(white: stone, colour: inputs.light,
                                                        share: look.walkedTint * walked)
            return lamp(tint, look.tileCore * (1 + (look.walkedGain - 1) * walked), albedo: look.stoneAlbedo)
        case .goalDim: return lamp(inputs.light, look.goalCore)
        case .goalLit:
            return lamp(inputs.light, look.goalCore)
                + LitShading.levelled(inputs.light, luminance: look.goalLevel * inputs.goal)
        case .rail:
            return lamp(GlassShading.tint(white: slate, colour: inputs.stop, share: look.railTint), look.railCore)
        case .glyph: return lamp(inputs.stop, look.dimLevel)
        case .brass: return LitShading.capLuminance(metal, cap: cap)
        case .lintelOpen:
            return lintel(metal: LitShading.capLuminance(metal, cap: cap), look: look, inputs: inputs)
        case .pane:
            let glass: SIMD3<Double> = GlassShading.colour(
                tint: GlassShading.tint(white: frosted, colour: inputs.door, share: look.panelTint),
                albedo: lampAlbedo, lit: base, specular: spec, normal: normal, toViewer: toViewer,
                rimPower: rimPower, rimIntensity: rimIntensity, thicknessNm: inputs.filmThickness,
                filmIndex: look.filmIndex, filmStrength: look.filmShare, edgePower: filmEdgePower)
            return LitShading.capLuminance(glass, cap: paneCap) * (inputs.bright ? 1 : look.slatDark)
        case .sectorOpen: return lamp(inputs.door, look.openCore * use * inputs.pulse)
        case .sectorClosed:
            return LitShading.capLuminance(metal * (look.closedShade * use), cap: cap * look.closedShade)
        case .hubFree: return lamp(frosted, look.dimLevel)
        case .hubLocked: return lamp(steel, look.steelCore, albedo: look.steelAlbedo)
        case .echoPast, .echoPresent, .echoFuture:
            let ahead: SIMD3<Double> = GlassShading.tint(white: inputs.light, colour: frosted, share: look.futureTint)
            let behind: SIMD3<Double> = GlassShading.tint(white: inputs.light, colour: inputs.door,
                                                          share: look.pastTint)
            let tinted: SIMD3<Double> = GlassShading.tint(white: ahead, colour: behind, share: inputs.past)
            let ghost: SIMD3<Double> = echo(tinted, base: base, spec: spec, look: look, night: inputs.night,
                                            share: inputs.weight * look.pathShare * inputs.pulse)
            let level: Double = look.presentLevel * inputs.presence * inputs.breath
            return ghost + LitShading.levelled(inputs.light, luminance: level)
        case .sweep:
            return echo(inputs.stop, base: base, spec: spec, look: look, night: inputs.night,
                        share: inputs.weight * look.sweepShare)
        case .traveler:
            return lamp(inputs.light, look.travelerCore)
                + LitShading.levelled(inputs.light, luminance: look.travelerLevel * inputs.breath)
        case .body:
            return lamp(GlassShading.tint(white: steel, colour: inputs.stop, share: look.bodyTint), look.bodyCore,
                        albedo: look.steelAlbedo)
        case .ring:
            return lamp(inputs.light, 0) + LitShading.levelled(inputs.light, luminance: look.ringLevel)
        case .contact: return lamp(GlassShading.tint(white: steel, colour: red, share: 0.8), look.dimLevel)
        case .backdrop: return inputs.night
        }
    }

    /// cap(tint(night, lamp(colour, 0.30, echoCore), share), 0.25): the part of an echo that never emits. Range:
    /// luminance at most `cap`. Cost: O(1). Deterministic.
    private static func echo(_ colour: SIMD3<Double>, base: SIMD3<Double>, spec: SIMD3<Double>, look: LabyrinthLook,
                             night: SIMD3<Double>, share: Double) -> SIMD3<Double> {
        let lit: SIMD3<Double> = LitShading.lamp(colour: colour, albedo: lampAlbedo, base: base, specular: spec,
                                                 core: look.echoCore)
        return LitShading.capLuminance(GlassShading.tint(white: night, colour: lit, share: share), cap: cap)
    }

    /// `LitShading.encode(LitShading.fitted(linear(...)))`, `highlight` as there. Range: 0 … 1. Cost: O(1).
    /// Deterministic.
    public static func color(class partClass: LabyrinthPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>,
                             look: LabyrinthLook, inputs: LabyrinthShadeInputs,
                             highlight: Double = 0) -> SIMD3<Double> {
        LitShading.encode(LitShading.fitted(linear(class: partClass, normal: normal, toViewer: toViewer, look: look,
                                                   inputs: inputs, highlight: highlight)))
    }

    /// The encoded pixel of a pane over an encoded background: pane · panelAlpha + background · (1 − panelAlpha).
    /// Range: 0 … 1. Cost: O(1). Deterministic.
    public static func composite(pane: SIMD3<Double>, over background: SIMD3<Double>,
                                 look: LabyrinthLook) -> SIMD3<Double> {
        pane * look.panelAlpha + background * (1 - look.panelAlpha)
    }

    /// The palette's backdrop at q, sRGB-encoded. Range: 0 … 1; any q. Cost: O(1). Deterministic.
    public static func backdrop(q: Double, look: LabyrinthLook, palette: LabyrinthPalette) -> SIMD3<Double> {
        LitShading.encode(look.backdrop(palette).color(at: q))
    }

    /// The class of a vertex of `kind` with `code` (echoes: at undeformed height y) under `states`; `coded` false gives
    /// the uncoded part's non-emitting class (tile, rail, brass, sectorClosed, body, hubFree). Range: any code and
    /// index. Cost: O(1). Deterministic.
    public static func partClass(kind: LabyrinthPartKind, index: Int, code: Int, y: Double,
                                 states: LabyrinthStateUniforms, coded: Bool = true) -> LabyrinthPartClass {
        switch kind {
        case .ground: return .bed
        case .route:
            guard coded, code >= 0, code <= states.tileCount else { return .tile }
            if code == states.tileCount { return states.goal > 0 ? .goalLit : .goalDim }
            let walked: Bool = code <= states.indices.x || (states.present.share > 0 && code <= states.indices.y)
            return walked ? .tileWalked : .tile
        case .corridors:
            return coded && code > 0 && code < 2 * states.sentinelShifts.count && code % 2 == 1 ? .glyph : .rail
        case .door:
            guard coded, states.closure.indices.contains(index) else { return .brass }
            if code == LabyrinthPartCodes.paneCode { return .pane }
            return code == 2 && states.closure[index] < 1 ? .lintelOpen : .brass
        case .dial:
            guard coded, states.open.indices.contains(index), code >= 0, code <= states.loop else {
                return .sectorClosed
            }
            if code == states.loop { return states.locked[index] ? .hubLocked : .hubFree }
            return states.open[index][code] ? .sectorOpen : .sectorClosed
        case .path:
            let tick: Int = LabyrinthPartCodes.echoTick(y: y)
            if GhostTrail.presence(tick: tick, present: states.present.tau) > 0 { return .echoPresent }
            return Double(tick) < states.present.tau ? .echoPast : .echoFuture
        case .sweep: return .sweep
        case .traveler: return .traveler
        case .sentinel: return coded && code == 1 ? .glyph : .body
        case .cursor: return .hubFree
        case .verdict: return states.verdict == 1 ? .ring : .contact
        }
    }

    /// The moved position and (unnormalised) normal of a traveler, sentinel, cursor or pane vertex; nil for a pane
    /// vertex at closure 0, which is not drawn. Every other vertex, an uncoded part and a resting present return the
    /// inputs; the traveler has no codes, so it moves whatever `coded` says. A pointer moves by its shift, its normals
    /// unchanged (R4). Range: any vertex of a compiled part. Cost: O(1). Deterministic.
    public static func moved(kind: LabyrinthPartKind, index: Int, code: Int, position: SIMD3<Double>,
                             normal: SIMD3<Double>, states: LabyrinthStateUniforms,
                             coded: Bool = true) -> (position: SIMD3<Double>, normal: SIMD3<Double>)? {
        guard coded || kind == .traveler else { return (position, normal) }
        var p: SIMD3<Double> = position
        var n: SIMD3<Double> = normal
        var shift: SIMD2<Double> = .zero
        if kind == .door, code == LabyrinthPartCodes.paneCode, states.closure.indices.contains(index) {
            let c: Double = states.closure[index]
            guard c > 0 else { return nil }
            guard states.present.share != 0 else { return (p, n) }
            p.y = paneTop - (paneTop - p.y) * c
            n.y /= c
            return (p, n)
        }
        guard states.present.share != 0 else { return (p, n) }
        switch kind {
        case .traveler: shift = states.travelerShift
        case .sentinel where states.sentinelShifts.indices.contains(index): shift = states.sentinelShifts[index]
        case .cursor where code == 0: p.y += states.rise
        case .cursor where states.pointerShifts.indices.contains(code - 1): shift = states.pointerShifts[code - 1]
        default: break
        }
        p.x += shift.x
        p.z += shift.y
        return (p, n)
    }
}

/// The scalar inputs of one shaded point; the defaults give a resting, neutral point off the present.
///
/// Range: the fields' own; values are not checked. Cost: O(1). Deterministic.
public struct LabyrinthShadeInputs: Sendable, Equatable {
    /// The palette's traveler light.
    public var light: SIMD3<Double>
    /// The palette's door light.
    public var door: SIMD3<Double>
    /// The sentinel's colour.
    public var stop: SIMD3<Double>
    /// The backdrop's inner colour.
    public var night: SIMD3<Double>
    /// The walked weight, 0 … 1.
    public var walked: Double
    /// The goal weight, 0 … 1.
    public var goal: Double
    /// The lintel's openness, 0 … 1.
    public var openness: Double
    /// The slot's use, 0 … 1.
    public var slotUse: Double
    /// The echo's presence, 0 … 1.
    public var presence: Double
    /// The ghost weight, 0 … 1.
    public var weight: Double
    /// The past weight, 0 … 1.
    public var past: Double
    /// The pulse's gain.
    public var pulse: Double
    /// The breath's gain.
    public var breath: Double
    /// The variety's door factor.
    public var doorGlow: Double
    /// Whether the pane's slat is bright.
    public var bright: Bool
    /// The film thickness in nm.
    public var filmThickness: Double

    /// A resting point of `palette` with the sentinel colour `stop` (2 … 4). The defaults: every state weight 0, the
    /// ghost weight and the three gains 1, a bright slat and the film's middle thickness. Range: unchecked. Cost: O(1).
    /// Deterministic.
    public init(look: LabyrinthLook, palette: LabyrinthPalette, stop: Int = 2) {
        let colours: [SIMD3<Double>] = look.colours(palette)
        self.light = colours[0]
        self.door = colours[1]
        self.stop = colours[stop]
        self.night = look.backdrop(palette).inner
        self.walked = 0
        self.goal = 0
        self.openness = 0
        self.slotUse = 0
        self.presence = 0
        self.weight = 1
        self.past = 0
        self.pulse = 1
        self.breath = 1
        self.doorGlow = 1
        self.bright = true
        self.filmThickness = (look.filmMin + look.filmMax) / 2
    }
}
