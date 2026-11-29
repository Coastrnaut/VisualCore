// StarlightSurveyorsShaders — feature 543 (R02-G25-03) T-R02G2503-004, agent B (FR-R02G2503-002, 004, 006, 007,
// 010; clarifications Q1–Q3; research R4, R6–R8; data-model.md's material table; contracts/api.md; plan.md "Shader
// limits"). The three GLSL ES 3.00 programs of Starlight Surveyors held as source text (data: the core issues no GL
// call), with the names of every uniform they declare and the vec4 slots they use (instrument 8, sprites 7, glow 8),
// their vertex attributes (the three `ShaderMeshRenderer` streams), the 32 material codes the geometry writes into
// `a_uv.x`, the constants the sources are built from and the CPU twins of the encoding, the backdrop gradient, the
// gold shading, the star volume, the lens dashes, the ray level, the blaze and the glow gain. Presentation only: no
// rule is ever evaluated on these values, and nothing drawn is consulted by the rules. Lives in `Core/Presentation/`,
// outside the kernel's source scans (research R2). Modelled on `CrystalQuarryShaders` (feature 533, R02-G24-03).
//
// Instrument program (draw call 1): the backdrop (a still vertical gradient from ink low at the bottom to ink high at
// the top, the same at every tier); the gimbal rings, gear teeth, pivots and bezel in gold, mixed toward gold deep by
// the facing to the constant key light (−0.4, −0.6, 0.7) with a Blinn highlight toward gold highlight seen from the
// fixed eye, a fixed gimbal at its value's brightness (0.6); the angle ticks; the plate and its rim; the lens rings,
// 16 dashes centred every 22.5° while the kernel says the star is outside, solid in lens held while inside; the
// constellation lines at 35 % while playing and, after a won commit, solid, faceted and blazing toward glow #FFF4DC
// with the crystal fraction (`u_crystal`); the emissive pearl ray tubes at 70 % while playing and 100 % after a won
// commit with a slow pulse running toward the plate; the gap lines; the gauge plate, zoom segments, pips and actions
// bars. Sprite program (draw call 2): camera-facing quads cut by signed distance — stardust drifting on loops, sky
// anchors, ghost diamonds numbered by 1 … 6 dots, plain and bright stars, the dashed bright halo, the diagonal glare
// cross, the four-ray designated stars, the edge chevrons, the hollow tray markers and the twinkling sparkle; star
// volumes (1 − (d/R)²)² and a twinkle of ±15 % from a fixed hash while `u_detail` is 1 (`level-0`, `level-1`), flat
// shapes at 0 (`level-2`). Glow program (draw call 3, additive, absent at `level-2`): soft shells whose gain
// `u_glowGain` is capped by `u_glowLimit` (Reduce Flashing), won constellations raised to full as they crystallize;
// no flash is drawn. Every movement is the presentation time times `u_motion`, so Reduce Motion (0) stills the
// twinkle, the sparkle, the stardust and the ray pulse. The scene passes `u_won` as `wonLight(won:limit:)`, so the
// lowered limit caps the constellations' blaze too. No texture sampler, no `discard`, only constant-bounded loops, at
// most 16 vec4 uniform slots per program, no random or time-of-day source (every scatter is a fixed hash).
import Foundation
import VisualCoreMath

/// The material code a vertex of the instrument or sprite mesh carries in `a_uv.x` (FR-R02G2503-002, 006; research
/// R7), one per kind of element the geometry draws, contiguous from 0 to 31 (data-model.md's material table).
///
/// Encoding: `a_uv.x` = code + ``StarlightSurveyorsShaders/valueScale`` (0.25) · value +
/// ``StarlightSurveyorsShaders/brokenOffset`` (0.5) when broken, where value is a fraction 0 … 1. Valued materials:
/// the gimbal parts (ring, tooth, tick, pivot) carry their brightness when fixed (0.6; 0 or 1 means a turnable gimbal
/// at full brightness); a ray tube its won level (1 after a won commit: 100 %; 0 while playing: 70 %); stardust,
/// sparkle and the three star kinds a phase for their fixed hash; a ghost marker its dot count n as n / 6 (an edge
/// marker carries no value: the geometry turns its quad so local +u points outward). `a_uv.y`: the
/// backdrop's height 0 … 1; a lens ring's angle as a fraction of a turn (0 at +x, so the compass points lie on dash
/// centres); a ray tube's length coordinate from its anchor in world units (the pulse runs toward the plate);
/// otherwise 0. Streams: the gold solids (ring, tooth, pivot, bezel) carry their unit normal in `a_normal`; every flat
/// line (lens rings, constellation lines, gap lines) and every sprite carries its quad-local coordinate −1 … 1 in
/// `a_normal.xy` (x across a line) and is cut out by signed distance in the fragment shader; the fills (backdrop,
/// tick, plate, plate rim, ray tube, gauge plate, zoom segments, actions bars) are covered wholly.
///
/// Internal to the shaders; the lead reconciles it with the geometry's `StarlightSurveyorsMaterial` (same raw values,
/// case names and valued flags; pinned by `theShaderAndGeometryMaterialTablesAgree`).
enum StarlightSurveyorsShaderMaterial: Int, Sendable, CaseIterable, Hashable {
    /// The backdrop quad (instrument, fill): the still gradient ink low … ink high.
    case backdrop = 0
    /// A stardust mote (sprite, soft mote drifting with time; value: phase), stardust colour.
    case stardust = 1
    /// A designated star's sky anchor (sprite, pearl pinpoint), pearl.
    case anchor = 2
    /// A gimbal ring tube (instrument, gold solid; value: brightness when fixed).
    case ring = 3
    /// A gear tooth of the outer ring (instrument, gold solid; value: brightness when fixed).
    case tooth = 4
    /// An angle tick on a ring's inner edge (instrument, fill; value: brightness when fixed), tick colour.
    case tick = 5
    /// A ring pivot, round or square (instrument, gold solid; value: brightness when fixed).
    case pivot = 6
    /// The round bezel around the plate (instrument, gold solid).
    case bezel = 7
    /// The viewport plate (instrument, fill), plate colour.
    case plate = 8
    /// The plate's rim (instrument, fill), plate rim colour.
    case plateRim = 9
    /// A lens ring while the kernel says its star is outside (instrument, line, 16 dashes), lens ring colour.
    case lensRing = 10
    /// A lens ring while the kernel says its star is inside (instrument, line, solid, blazing after a win), lens held.
    case lensHeld = 11
    /// A constellation line while playing (instrument, line at 35 %), constellation colour.
    case constellation = 12
    /// A constellation line after a won commit (instrument, line, solid, faceted, blazing with f), constellation.
    case constellationWon = 13
    /// A ghost marker of a locked checkpoint (sprite, hollow diamond with dots; value: dot count / 6), ghost colour.
    case ghost = 14
    /// A plain star (sprite, round point; value: phase), plain star colour.
    case plainStar = 15
    /// A bright star's disc (sprite, disc; value: phase), bright star colour.
    case brightStar = 16
    /// A bright star's halo (sprite, dashed ring 0.05 … 0.058), bright halo colour.
    case brightHalo = 17
    /// A glare cross (sprite, diagonal cross), bright halo colour.
    case glareCross = 18
    /// A ray tube (instrument, emissive fill with the pulse; value: won level), pearl ray colour.
    case rayTube = 19
    /// A designated star (sprite, four-ray star; value: phase), pearl.
    case designatedStar = 20
    /// An edge marker (sprite, chevron along the quad's local +u, which the geometry turns outward; no value), pearl.
    case edgeMarker = 21
    /// A tray marker of a star behind the near depth (sprite, hollow circle), pearl.
    case trayMarker = 22
    /// A gap line from a star to its lens ring (instrument, line), broken colour.
    case gapLine = 23
    /// The gauge plate (instrument, fill), gauge plate colour.
    case gaugePlate = 24
    /// A lit zoom-dial segment (instrument, fill), zoom lit colour.
    case zoomLit = 25
    /// An unlit zoom-dial segment (instrument, fill), zoom unlit colour.
    case zoomUnlit = 26
    /// A filled checkpoint pip (instrument, disc), pip colour.
    case pipFilled = 27
    /// A hollow checkpoint pip (instrument, ring), pip colour.
    case pipHollow = 28
    /// An action left (instrument, fill), actions lit colour.
    case actionsLit = 29
    /// An action spent (instrument, fill), actions unlit colour.
    case actionsUnlit = 30
    /// A sparkle point (sprite, twinkling four-armed star; value: phase), glow colour.
    case sparkle = 31

    /// The code as the stream carries it.
    var code: Float { Float(rawValue) }

    /// Whether the material carries a value fraction in `a_uv.x`.
    var isValued: Bool {
        switch self {
        case .stardust, .ring, .tooth, .tick, .pivot, .ghost, .plainStar, .brightStar, .rayTube, .designatedStar,
             .sparkle: return true
        default: return false
        }
    }

    /// Whether the material belongs to the sprite mesh (draw call 2); every other code is the instrument mesh's.
    var isSprite: Bool {
        switch self {
        case .stardust, .anchor, .ghost, .plainStar, .brightStar, .brightHalo, .glareCross, .designatedStar,
             .edgeMarker, .trayMarker, .sparkle: return true
        default: return false
        }
    }

    /// The camel-case palette colour the vertex shader selects for this material.
    var paletteName: String {
        switch self {
        case .backdrop: return "inkLow"
        case .stardust: return "stardust"
        case .anchor, .designatedStar, .edgeMarker, .trayMarker: return "pearl"
        case .ring, .tooth, .pivot, .bezel: return "gold"
        case .tick: return "tick"
        case .plate: return "plate"
        case .plateRim: return "plateRim"
        case .lensRing: return "lensRing"
        case .lensHeld: return "lensHeld"
        case .constellation, .constellationWon: return "constellation"
        case .ghost: return "ghost"
        case .plainStar: return "plainStar"
        case .brightStar: return "brightStar"
        case .brightHalo, .glareCross: return "brightHalo"
        case .rayTube: return "pearlRay"
        case .gapLine: return "broken"
        case .gaugePlate: return "gaugePlate"
        case .zoomLit: return "zoomLit"
        case .zoomUnlit: return "zoomUnlit"
        case .pipFilled, .pipHollow: return "pip"
        case .actionsLit: return "actionsLit"
        case .actionsUnlit: return "actionsUnlit"
        case .sparkle: return "glow"
        }
    }

    /// The GLSL palette constant the vertex shader selects for this material.
    var paletteConstant: String { StarlightSurveyorsShaders.constantName(paletteName) }
}

/// The GLSL ES 3.00 sources of Starlight Surveyors' instrument, sprite and glow programs, their uniform and attribute
/// names, the vec4 uniform slots they use and the constants they are built from (FR-R02G2503-002, 004, 007).
public enum StarlightSurveyorsShaders {
    /// The version line every source starts with.
    public static let versionLine: String = "#version 300 es"

    /// The vertex attributes every program reads, as (name, location): `a_position` (vec3, 0), `a_normal` (vec3, 1)
    /// and `a_uv` (vec2, 2), as `ShaderMeshRenderer` binds them.
    public static let attributes: [(name: String, location: Int)] = [
        (name: "a_position", location: 0),
        (name: "a_normal", location: 1),
        (name: "a_uv", location: 2),
    ]

    // MARK: Uniforms

    /// `mat4`: projection × view × model (every program, vertex stage; positions in world space).
    public static let mvpUniform: String = "u_mvp"
    /// `float`: the presentation time in seconds (instrument and sprite vertex stages; wrapped by ``timeWrap``).
    public static let timeUniform: String = "u_time"
    /// `float`: 1 normally, 0 under Reduce Motion (instrument and sprite vertex stages; multiplies the time and the
    /// twinkle and the pulse, so every movement stops).
    public static let motionUniform: String = "u_motion"
    /// `float`: the won light 0 … 1 (instrument vertex stage: the blaze of the won constellations and held lenses and
    /// the rings' radiance, the scene passing ``wonLight(won:limit:)`` so Reduce Flashing caps them; glow fragment
    /// stage: raises the factors with the crystal fraction).
    public static let wonUniform: String = "u_won"
    /// `float`: the crystal fraction f 0 … 1 of clarification Q3 (instrument vertex stage, glow fragment stage).
    public static let crystalUniform: String = "u_crystal"
    /// `float`: 1 at `level-0` and `level-1` (star volumes, rays' falloff and twinkle), 0 at `level-2` (flat shapes)
    /// (sprite vertex stage).
    public static let detailUniform: String = "u_detail"
    /// `float`: the glow gain by tier (glow fragment stage).
    public static let glowGainUniform: String = "u_glowGain"
    /// `float`: the glow limit (glow fragment stage; lowered by Reduce Flashing).
    public static let glowLimitUniform: String = "u_glowLimit"

    /// Every uniform the instrument program declares, each once, in order of declaration (all in the vertex stage).
    public static let instrumentUniforms: [String] = [
        mvpUniform, timeUniform, motionUniform, wonUniform, crystalUniform,
    ]
    /// Every uniform the sprite program declares, each once, in order of declaration (all in the vertex stage).
    public static let spriteUniforms: [String] = [mvpUniform, timeUniform, motionUniform, detailUniform]
    /// Every uniform the glow program declares, each once, in order of declaration (vertex stage first).
    public static let glowUniforms: [String] = [
        mvpUniform, glowGainUniform, glowLimitUniform, wonUniform, crystalUniform,
    ]
    /// The uniform lists per program name (`instrument`, `sprites`, `glow`).
    public static let uniformNames: [String: [String]] = [
        "instrument": instrumentUniforms, "sprites": spriteUniforms, "glow": glowUniforms,
    ]

    /// The GLSL type of every uniform any program declares.
    static let uniformTypes: [String: String] = [
        "u_mvp": "mat4", "u_time": "float", "u_motion": "float", "u_won": "float", "u_crystal": "float",
        "u_detail": "float", "u_glowGain": "float", "u_glowLimit": "float",
    ]

    /// The most vec4 uniform slots one program may use (plan.md "Shader limits").
    public static let maxUniformVec4s: Int = 16

    /// The vec4 uniform slots each program uses (`instrument` 8, `sprites` 7, `glow` 8): 4 for a `mat4`, 1 for a
    /// scalar.
    public static let uniformSlots: [String: Int] = {
        var result: [String: Int] = [:]
        for (program, names) in uniformNames {
            var slots: Int = 0
            for name in names { slots += uniformTypes[name] == "mat4" ? 4 : 1 }
            result[program] = slots
        }
        return result
    }()

    // MARK: Constants

    /// The palette colours as written into the sources, as (GLSL constant name, colour), generated from
    /// `StarlightSurveyorsPalette` in its declaration order (26 entries).
    public static let paletteConstants: [(name: String, colour: SIMD3<Double>)] = {
        var result: [(name: String, colour: SIMD3<Double>)] = []
        for entry in StarlightSurveyorsPalette.all {
            result.append((name: constantName(entry.name),
                           colour: SIMD3<Double>(entry.colour.x, entry.colour.y, entry.colour.z)))
        }
        return result
    }()

    /// The GLSL constant name of palette colour `name`: `SS_` plus `name` in upper snake case (goldHighlight:
    /// `SS_GOLD_HIGHLIGHT`).
    public static func constantName(_ name: String) -> String {
        var result: String = "SS_"
        for c in name {
            if c.isUppercase { result.append("_") }
            result.append(contentsOf: c.uppercased())
        }
        return result
    }

    /// The highest material code (the sparkle).
    public static let maxMaterial: Int = StarlightSurveyorsShaderMaterial.sparkle.rawValue
    /// The share of `a_uv.x` above the code a value 0 … 1 occupies.
    public static let valueScale: Double = 0.25
    /// The offset added to `a_uv.x` for a broken element.
    public static let brokenOffset: Double = 0.5
    /// The period the presentation time wraps at, in seconds (every rate below completes whole cycles in it).
    public static let timeWrap: Double = 600
    /// The key light (unit length; normalize(−0.4, −0.6, 0.7), clarification Q2; plan.md "Shader limits").
    public static let lightDirection: SIMD3<Double> = {
        let v: SIMD3<Double> = SIMD3<Double>(-0.4, -0.6, 0.7)
        return v / (v * v).sum().squareRoot()
    }()
    /// The fixed eye the gold highlight is seen from (clarification Q1's camera, research R10).
    public static let eye: SIMD3<Double> = SIMD3<Double>(0, -5.6, 0.9)
    /// The Blinn exponent of the gold highlight.
    public static let highlightPower: Double = 32
    /// The strength of the gold highlight (the share mixed toward gold highlight at full alignment).
    public static let highlightStrength: Double = 0.7
    /// The share the rings mix toward gold highlight at full won light and crystal fraction ("the rings radiate").
    public static let ringRadiance: Double = 0.3
    /// The most a won blaze mixes a constellation line or a held lens toward glow (research R8: the hue is kept).
    public static let blazeMax: Double = 0.5
    /// The brightness of a ray tube while playing (clarification Q2: 70 %; 100 % after a won commit).
    public static let rayPlaying: Double = 0.7
    /// The pulse period along a ray tube, in world units.
    public static let pulsePeriod: Double = 0.25
    /// The pulse rate, periods per second along the tube toward the plate ("a slow pulse").
    public static let pulseRate: Double = 0.25
    /// The half width of a pulse, as a share of its period.
    public static let pulseWidth: Double = 0.15
    /// The share a pulse mixes a ray tube toward glow.
    public static let pulseStrength: Double = 0.3
    /// The brightness of a constellation line while playing (clarification Q2: 35 %).
    public static let constellationDim: Double = 0.35
    /// The brightness of a won constellation line's shaded facet (the other facet is full).
    public static let facetShade: Double = 0.8
    /// The lens dashes per turn (clarification Q2: 16 dashes centred every 22.5°); the bright halo likewise.
    public static let lensDashes: Double = 16
    /// The duty of a dash.
    public static let dashDuty: Double = 0.55
    /// The half width of a hollow ring band (pip, tray marker), in quad-local units.
    public static let ringHalf: Double = 0.16
    /// The feather of every signed-distance edge, in quad-local units.
    public static let markFeather: Double = 0.04
    /// The core radius of a designated star, as a share of its radius (the four rays reach the full radius).
    public static let starCore: Double = 0.35
    /// The half width of a designated star's ray at its root, in quad-local units (tapering to 0 at the tip).
    public static let rayWidth: Double = 0.14
    /// The inner radius of a bright halo as a share of its outer radius (clarification Q1: 0.05 / 0.058).
    public static let haloInner: Double = 0.05 / 0.058
    /// The most dots a ghost marker carries (its checkpoint's number, clarification Q1: 1 … 6).
    public static let ghostDots: Int = 6
    /// The spacing of a ghost marker's dots, in quad-local units.
    public static let dotSpacing: Double = 0.22
    /// The radius of a ghost marker's dot, in quad-local units.
    public static let dotRadius: Double = 0.08
    /// The half width of a ghost diamond's band, in quad-local units.
    public static let diamondBand: Double = 0.16
    /// The half width of an edge chevron's arms, in quad-local units.
    public static let chevronHalf: Double = 0.16
    /// The half width of a glare cross's bars, in quad-local units.
    public static let crossArm: Double = 0.14
    /// The half width of a sparkle arm, in quad-local units.
    public static let sparkleArm: Double = 0.12
    /// The sparkle twinkle rate, cycles per second.
    public static let sparkleRate: Double = 0.5
    /// The star twinkle amplitude (clarification Q2: ±15 %).
    public static let twinkle: Double = 0.15
    /// The star twinkle rate, cycles per second.
    public static let twinkleRate: Double = 0.5
    /// The stardust drift, world units.
    public static let dustDrift: Double = 0.02
    /// The stardust drift rate, cycles per second.
    public static let dustRate: Double = 0.05
    /// The alpha of a stardust mote at its centre.
    public static let dustAlpha: Double = 0.5
    /// The weight of a glow shell's alpha.
    public static let glowWeight: Double = 0.5
    /// The white-hot share at a glow shell's centre.
    public static let glowCore: Double = 0.5
    /// The highest glow gain or limit the glow program accepts.
    public static let maxGlowGain: Double = 1.5

    // MARK: CPU twins (the geometry, the CPU reference and the frame checks use these)

    /// The `a_uv.x` a vertex of `material` writes: its code, plus ``valueScale`` times `value` (clamped to 0 … 1,
    /// non-finite counts as 0; only for a valued material, otherwise ignored), plus ``brokenOffset`` when `broken`.
    static func encode(_ material: StarlightSurveyorsShaderMaterial, value: Double = 0,
                       broken: Bool = false) -> Double {
        let v: Double = material.isValued && value.isFinite ? min(max(value, 0), 1) : 0
        return Double(material.rawValue) + valueScale * v + (broken ? brokenOffset : 0)
    }

    /// What the vertex shaders decode from `a_uv.x` value `x`: the code ⌊x + 0.001⌋ clamped to 0 … ``maxMaterial``;
    /// broken when the rest is at least ``brokenOffset`` − 0.125; the value (rest − offset) / ``valueScale`` clamped
    /// to 0 … 1. Non-finite or negative counts as the backdrop, value 0, not broken.
    static func decode(_ x: Double) -> (material: StarlightSurveyorsShaderMaterial, value: Double, broken: Bool) {
        let raw: Double = x.isFinite ? max(x, 0) : 0
        let code: Double = min(max((raw + 0.001).rounded(.down), 0), Double(maxMaterial))
        let rest: Double = min(max(raw - code, 0), 1)
        let broken: Bool = rest >= brokenOffset - 0.125
        let value: Double = min(max((rest - (broken ? brokenOffset : 0)) / valueScale, 0), 1)
        let material: StarlightSurveyorsShaderMaterial = StarlightSurveyorsShaderMaterial(rawValue: Int(code))
            ?? .backdrop
        return (material: material, value: value, broken: broken)
    }

    /// The value a ghost marker of checkpoint number `number` writes: `number` clamped to 1 … ``ghostDots``, over
    /// ``ghostDots``.
    static func ghostValue(number: Int) -> Double {
        Double(min(max(number, 1), ghostDots)) / Double(ghostDots)
    }

    /// The dots the sprite fragment shader draws for ghost value `value`: ⌊value · ``ghostDots`` + 0.5⌋ clamped to
    /// 1 … ``ghostDots`` (non-finite counts as 0).
    static func ghostDotCount(value: Double) -> Int {
        let v: Double = value.isFinite ? value : 0
        let n: Double = (v * Double(ghostDots) + 0.5).rounded(.down)
        return Int(min(max(n, 1), Double(ghostDots)))
    }

    /// The glow gain the glow fragment shader applies: `gain` capped by `limit`, both clamped to 0 … ``maxGlowGain``
    /// (non-finite counts as 0).
    public static func glowGain(gain: Double, limit: Double) -> Double {
        let g: Double = gain.isFinite ? min(max(gain, 0), maxGlowGain) : 0
        let l: Double = limit.isFinite ? min(max(limit, 0), maxGlowGain) : 0
        return min(g, l)
    }

    /// The `u_won` the scene passes to the instrument and glow programs: 0 unless `won`, else `limit` clamped to
    /// 0 … 1 (non-finite counts as 0), so Reduce Flashing's lowered limit caps the blaze as it caps the glow.
    public static func wonLight(won: Bool, limit: Double) -> Double {
        guard won, limit.isFinite else { return 0 }
        return min(max(limit, 0), 1)
    }

    /// The backdrop's colour at `height` 0 … 1 (clamped; non-finite counts as 0): ink low at the bottom mixed to ink
    /// high at the top, as the instrument fragment shader computes it (the same at every tier).
    public static func backdropColour(height: Double) -> SIMD3<Double> {
        let h: Double = height.isFinite ? min(max(height, 0), 1) : 0
        let low: SIMD3<Double> = rgb(StarlightSurveyorsPalette.inkLow)
        let high: SIMD3<Double> = rgb(StarlightSurveyorsPalette.inkHigh)
        return low + (high - low) * h
    }

    /// The colour of a gold solid (ring, tooth, pivot, bezel) with unit `normal` at world `position`, unlit by the
    /// win: gold mixed toward gold deep by 1 − facing to the key light, then toward gold highlight by the Blinn
    /// highlight seen from ``eye`` (zero when facing away), times `brightness` (0.6 for a fixed gimbal); as the
    /// instrument fragment shader computes it.
    public static func goldColour(normal: SIMD3<Double>, position: SIMD3<Double>,
                                  brightness: Double = 1) -> SIMD3<Double> {
        let length: Double = (normal * normal).sum().squareRoot()
        let n: SIMD3<Double> = length > 0 ? normal / length : SIMD3<Double>(0, 0, 1)
        let facing: Double = max((n * lightDirection).sum(), 0)
        let toEye: SIMD3<Double> = eye - position
        let view: SIMD3<Double> = toEye / max((toEye * toEye).sum().squareRoot(), 1e-12)
        let half: SIMD3<Double> = lightDirection + view
        let hv: SIMD3<Double> = half / max((half * half).sum().squareRoot(), 1e-12)
        let highlight: Double = facing > 0.0001
            ? highlightStrength * pow(max((n * hv).sum(), 0), highlightPower) : 0
        let gold: SIMD3<Double> = rgb(StarlightSurveyorsPalette.gold)
        let deep: SIMD3<Double> = rgb(StarlightSurveyorsPalette.goldDeep)
        let bright: SIMD3<Double> = rgb(StarlightSurveyorsPalette.goldHighlight)
        var c: SIMD3<Double> = gold + (deep - gold) * (1 - facing)
        c = c + (bright - c) * min(max(highlight, 0), 1)
        let b: Double = brightness.isFinite ? min(max(brightness, 0), 1) : 1
        return c * b
    }

    /// A star volume's brightness at `distance` from its centre for radius `radius`: (1 − (d/R)²)², 0 at and beyond
    /// the radius (non-finite or a non-positive radius counts as 0).
    public static func starVolume(distance: Double, radius: Double) -> Double {
        guard distance.isFinite, radius.isFinite, radius > 0 else { return 0 }
        let t: Double = distance / radius
        let s: Double = min(max(1 - t * t, 0), 1)
        return s * s
    }

    /// Whether a dashed lens ring (or bright halo) is lit at `turn`, a fraction of a full turn from +x (non-finite
    /// counts as 0): within half the ``dashDuty`` of a dash centre, the centres every 1 / ``lensDashes`` of a turn.
    public static func lensDashLit(turn: Double) -> Bool {
        let t: Double = turn.isFinite ? turn : 0
        let w: Double = t * lensDashes + 0.5
        let offset: Double = w - w.rounded(.down) - 0.5
        return abs(offset) <= dashDuty * 0.5
    }

    /// The brightness of a ray tube: ``rayPlaying`` while playing, 1 after a won commit.
    public static func rayLevel(won: Bool) -> Double { won ? 1 : rayPlaying }

    /// `colour` blazed toward glow for a won light `won` 0 … 1 and a crystal fraction `crystal` 0 … 1 (both clamped,
    /// non-finite counts as 0): mixed by ``blazeMax`` · won · crystal, as a won constellation line or a held lens.
    public static func blazed(_ colour: SIMD3<Double>, won: Double, crystal: Double) -> SIMD3<Double> {
        let w: Double = won.isFinite ? min(max(won, 0), 1) : 0
        let f: Double = crystal.isFinite ? min(max(crystal, 0), 1) : 0
        let glow: SIMD3<Double> = rgb(StarlightSurveyorsPalette.glow)
        return colour + (glow - colour) * (blazeMax * w * f)
    }

    /// The rgb of a palette colour.
    static func rgb(_ colour: Vec4) -> SIMD3<Double> { SIMD3<Double>(colour.x, colour.y, colour.z) }

    // MARK: Sources

    /// `x` with six fixed decimals, as the sources write every constant.
    static func decimals(_ x: Double) -> String { String(format: "%.6f", x) }

    /// `v` as a GLSL `vec3(...)` literal with six fixed decimals.
    static func vec3Literal(_ v: SIMD3<Double>) -> String {
        "vec3(\(decimals(v.x)), \(decimals(v.y)), \(decimals(v.z)))"
    }

    /// The `const vec3` lines of the palette colours named (camel-case palette names), in palette order; every colour
    /// when `names` is nil.
    static func paletteBlock(_ names: [String]?) -> String {
        var lines: [String] = []
        for entry in StarlightSurveyorsPalette.all where names == nil || names?.contains(entry.name) == true {
            let colour: SIMD3<Double> = SIMD3<Double>(entry.colour.x, entry.colour.y, entry.colour.z)
            lines.append("const vec3 \(constantName(entry.name)) = \(vec3Literal(colour));")
        }
        return lines.joined(separator: "\n")
    }

    /// The `base = mix(base, <constant>, isCode(m, <code>));` lines of the materials of one mesh (`sprites` true:
    /// the sprite codes; false: the instrument codes but the backdrop), in code order.
    static func selectionBlock(sprites: Bool) -> String {
        var lines: [String] = []
        for material in StarlightSurveyorsShaderMaterial.allCases
        where material.isSprite == sprites && material != .backdrop {
            let code: String = decimals(Double(material.rawValue))
            lines.append("base = mix(base, \(material.paletteConstant), isCode(m, \(code)));")
        }
        return lines.joined(separator: "\n")
    }

    /// The palette colours the instrument fragment shader declares.
    static let instrumentFragmentColours: [String] = ["inkLow", "inkHigh", "goldDeep", "goldHighlight", "glow"]

    /// The instrument vertex shader. Uniforms: `u_mvp`, `u_time`, `u_motion`, `u_won`, `u_crystal`. Decodes the
    /// material, the broken mark and the value from `a_uv.x` (``decode(_:)``), wraps the time and multiplies it by the
    /// motion (so Reduce Motion stops the pulse), selects the base colour (broken: the broken colour) and passes the
    /// normal or quad-local coordinate, the world position, the material, the value, `a_uv.y`, the moving clock, the
    /// motion, the won light, the crystal fraction and the broken mark.
    public static let instrumentVertex: String = """
    #version 300 es
    precision highp float;
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    layout(location = 2) in vec2 a_uv;
    uniform mat4 u_mvp;
    uniform float u_time;
    uniform float u_motion;
    uniform float u_won;
    uniform float u_crystal;
    out vec3 v_base;
    out vec3 v_aux;
    out vec3 v_pos;
    out float v_material;
    out float v_value;
    out float v_local;
    out float v_clock;
    out float v_motion;
    out float v_won;
    out float v_crystal;
    out float v_broken;
    \(paletteBlock(nil))
    const float SS_MAX_MATERIAL = \(decimals(Double(maxMaterial)));
    const float SS_VALUE_SCALE = \(decimals(valueScale));
    const float SS_BROKEN_OFFSET = \(decimals(brokenOffset));
    const float SS_TIME_WRAP = \(decimals(timeWrap));
    float isCode(float m, float code) {
        return 1.0 - step(0.5, abs(m - code));
    }
    void main() {
        float raw = max(a_uv.x, 0.0);
        float m = clamp(floor(raw + 0.001), 0.0, SS_MAX_MATERIAL);
        float rest = clamp(raw - m, 0.0, 1.0);
        float broken = step(SS_BROKEN_OFFSET - 0.125, rest);
        float value = clamp((rest - SS_BROKEN_OFFSET * broken) / SS_VALUE_SCALE, 0.0, 1.0);
        float motion = clamp(u_motion, 0.0, 1.0);
        float clock = mod(max(u_time, 0.0), SS_TIME_WRAP) * motion;
        vec3 base = SS_INK_LOW;
        \(selectionBlock(sprites: false))
        base = mix(base, SS_BROKEN, broken);
        v_base = base;
        v_aux = a_normal;
        v_pos = a_position;
        v_material = m;
        v_value = value;
        v_local = a_uv.y;
        v_clock = clock;
        v_motion = motion;
        v_won = clamp(u_won, 0.0, 1.0);
        v_crystal = clamp(u_crystal, 0.0, 1.0);
        v_broken = broken;
        gl_Position = u_mvp * vec4(a_position, 1.0);
    }
    """

    /// The instrument fragment shader (no uniforms). The still backdrop gradient; the gold solids mixed toward gold
    /// deep by the facing to the constant key light with the Blinn highlight toward gold highlight and the rings'
    /// radiance after a win, a fixed gimbal at its value's brightness; the fills; the lens rings dashed (16 dashes
    /// centred every 22.5°) or held solid and blazing; the constellation lines at 35 % or, won, faceted and blazing
    /// with the crystal fraction; the emissive ray tubes at 70 % or 100 % with the pulse toward the plate; the gap
    /// lines; the pips. Every material code selects exactly one coverage rule. Premultiplied output.
    public static let instrumentFragment: String = """
    #version 300 es
    precision highp float;
    in vec3 v_base;
    in vec3 v_aux;
    in vec3 v_pos;
    in float v_material;
    in float v_value;
    in float v_local;
    in float v_clock;
    in float v_motion;
    in float v_won;
    in float v_crystal;
    in float v_broken;
    out vec4 color;
    \(paletteBlock(instrumentFragmentColours))
    const vec3 SS_LIGHT = \(vec3Literal(lightDirection));
    const vec3 SS_EYE = \(vec3Literal(eye));
    const float SS_HIGHLIGHT_POWER = \(decimals(highlightPower));
    const float SS_HIGHLIGHT = \(decimals(highlightStrength));
    const float SS_RING_RADIANCE = \(decimals(ringRadiance));
    const float SS_BLAZE = \(decimals(blazeMax));
    const float SS_RAY_PLAYING = \(decimals(rayPlaying));
    const float SS_PULSE_PERIOD = \(decimals(pulsePeriod));
    const float SS_PULSE_RATE = \(decimals(pulseRate));
    const float SS_PULSE_WIDTH = \(decimals(pulseWidth));
    const float SS_PULSE = \(decimals(pulseStrength));
    const float SS_CONSTELLATION_DIM = \(decimals(constellationDim));
    const float SS_FACET_SHADE = \(decimals(facetShade));
    const float SS_LENS_DASHES = \(decimals(lensDashes));
    const float SS_DASH_DUTY = \(decimals(dashDuty));
    const float SS_RING_HALF = \(decimals(ringHalf));
    const float SS_MARK_FEATHER = \(decimals(markFeather));
    float isCode(float m, float code) {
        return 1.0 - step(0.5, abs(m - code));
    }
    float cover(float dist) {
        return smoothstep(-SS_MARK_FEATHER, SS_MARK_FEATHER, dist);
    }
    void main() {
        float m = floor(v_material + 0.5);
        float value = clamp(v_value, 0.0, 1.0);
        float clock = max(v_clock, 0.0);
        float motion = clamp(v_motion, 0.0, 1.0);
        float won = clamp(v_won, 0.0, 1.0);
        float crystal = clamp(v_crystal, 0.0, 1.0);
        float broken = clamp(v_broken, 0.0, 1.0);
        float local = v_local;
        float sky = isCode(m, 0.0);
        float goldSolid = isCode(m, 3.0) + isCode(m, 4.0) + isCode(m, 6.0) + isCode(m, 7.0);
        float gimbal = isCode(m, 3.0) + isCode(m, 4.0) + isCode(m, 5.0) + isCode(m, 6.0);
        float fill = isCode(m, 5.0) + isCode(m, 8.0) + isCode(m, 9.0) + isCode(m, 19.0) + isCode(m, 24.0);
        fill = fill + isCode(m, 25.0) + isCode(m, 26.0) + isCode(m, 29.0) + isCode(m, 30.0);
        float dashedLens = isCode(m, 10.0);
        float heldLens = isCode(m, 11.0);
        float faint = isCode(m, 12.0);
        float crystalLine = isCode(m, 13.0);
        float tube = isCode(m, 19.0);
        float gap = isCode(m, 23.0);
        float pipDisc = isCode(m, 27.0);
        float pipRing = isCode(m, 28.0);
        vec3 backdrop = mix(SS_INK_LOW, SS_INK_HIGH, clamp(local, 0.0, 1.0));
        vec3 n = normalize(v_aux + vec3(0.0, 0.0, 0.000001));
        float facing = max(dot(n, SS_LIGHT), 0.0);
        vec3 view = normalize(SS_EYE - v_pos);
        vec3 hv = normalize(SS_LIGHT + view);
        float highlight = SS_HIGHLIGHT * pow(max(dot(n, hv), 0.0), SS_HIGHLIGHT_POWER) * step(0.0001, facing);
        float keep = 1.0 - broken;
        vec3 goldRgb = mix(v_base, SS_GOLD_DEEP, (1.0 - facing) * keep);
        goldRgb = mix(goldRgb, SS_GOLD_HIGHLIGHT, clamp(highlight, 0.0, 1.0) * keep);
        goldRgb = mix(goldRgb, SS_GOLD_HIGHLIGHT, SS_RING_RADIANCE * won * crystal * keep);
        float dim = step(0.001, value) * gimbal;
        float brightness = mix(1.0, value, dim);
        vec2 p = v_aux.xy;
        float r = length(p);
        float lineCover = cover(1.0 - abs(p.x));
        float turn = fract(local * SS_LENS_DASHES + 0.5) - 0.5;
        float dash = 1.0 - smoothstep(SS_DASH_DUTY * 0.5 - 0.03, SS_DASH_DUTY * 0.5 + 0.03, abs(turn));
        float lensCover = lineCover * mix(dash, 1.0, max(heldLens, broken));
        float run = fract(local / SS_PULSE_PERIOD - clock * SS_PULSE_RATE);
        float pulse = 1.0 - smoothstep(0.0, SS_PULSE_WIDTH, abs(run - 0.5));
        float tubeLevel = mix(mix(SS_RAY_PLAYING, 1.0, value), 1.0, broken);
        vec3 tubeRgb = mix(v_base * tubeLevel, SS_GLOW, SS_PULSE * pulse * motion * keep);
        float facet = mix(1.0, SS_FACET_SHADE, step(0.0, p.x));
        vec3 faintRgb = v_base * mix(SS_CONSTELLATION_DIM, 1.0, broken);
        vec3 crystalRgb = mix(v_base * facet, SS_GLOW, SS_BLAZE * won * crystal * keep);
        vec3 heldRgb = mix(v_base, SS_GLOW, SS_BLAZE * won * crystal * keep);
        float discCover = cover(1.0 - r);
        float ringCover = cover(SS_RING_HALF - abs(r - (1.0 - SS_RING_HALF)));
        vec3 rgb = v_base;
        rgb = mix(rgb, backdrop, sky);
        rgb = mix(rgb, goldRgb, goldSolid);
        rgb = mix(rgb, tubeRgb, tube);
        rgb = mix(rgb, faintRgb, faint);
        rgb = mix(rgb, crystalRgb, crystalLine);
        rgb = mix(rgb, heldRgb, heldLens);
        rgb = rgb * brightness;
        float coverage = sky + goldSolid + fill;
        coverage = coverage + lensCover * (dashedLens + heldLens) + lineCover * (faint + crystalLine + gap);
        coverage = coverage + discCover * pipDisc + ringCover * pipRing;
        float alpha = clamp(coverage, 0.0, 1.0);
        rgb = clamp(rgb, 0.0, 1.0);
        color = vec4(rgb * alpha, alpha);
    }
    """

    /// The sprite vertex shader. Uniforms: `u_mvp`, `u_time`, `u_motion`, `u_detail`. Decodes the material, the
    /// broken mark and the value from `a_uv.x`, wraps the time and multiplies it by the motion, drifts the stardust on
    /// its loops, computes the star twinkle (±15 % from a fixed hash of the value, only with detail and motion),
    /// selects the base colour (broken: the broken colour) and passes the quad-local coordinate, the material, the
    /// value, the moving clock, the twinkle, the detail and the broken mark.
    public static let spriteVertex: String = """
    #version 300 es
    precision highp float;
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    layout(location = 2) in vec2 a_uv;
    uniform mat4 u_mvp;
    uniform float u_time;
    uniform float u_motion;
    uniform float u_detail;
    out vec3 v_base;
    out vec2 v_quad;
    out float v_material;
    out float v_value;
    out float v_clock;
    out float v_twinkle;
    out float v_detail;
    out float v_broken;
    \(paletteBlock(nil))
    const float SS_MAX_MATERIAL = \(decimals(Double(maxMaterial)));
    const float SS_VALUE_SCALE = \(decimals(valueScale));
    const float SS_BROKEN_OFFSET = \(decimals(brokenOffset));
    const float SS_TIME_WRAP = \(decimals(timeWrap));
    const float SS_DUST_DRIFT = \(decimals(dustDrift));
    const float SS_DUST_RATE = \(decimals(dustRate));
    const float SS_TWINKLE = \(decimals(twinkle));
    const float SS_TWINKLE_RATE = \(decimals(twinkleRate));
    const float SS_TAU = 6.283185;
    float isCode(float m, float code) {
        return 1.0 - step(0.5, abs(m - code));
    }
    float hash(vec2 c) {
        return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
    }
    void main() {
        float raw = max(a_uv.x, 0.0);
        float m = clamp(floor(raw + 0.001), 0.0, SS_MAX_MATERIAL);
        float rest = clamp(raw - m, 0.0, 1.0);
        float broken = step(SS_BROKEN_OFFSET - 0.125, rest);
        float value = clamp((rest - SS_BROKEN_OFFSET * broken) / SS_VALUE_SCALE, 0.0, 1.0);
        float motion = clamp(u_motion, 0.0, 1.0);
        float clock = mod(max(u_time, 0.0), SS_TIME_WRAP) * motion;
        float detail = clamp(u_detail, 0.0, 1.0);
        float isDust = isCode(m, 1.0);
        float loop = SS_TAU * (value + clock * SS_DUST_RATE);
        vec3 p = a_position;
        p.xz = p.xz + isDust * SS_DUST_DRIFT * vec2(sin(loop), 0.5 * (cos(loop) - 1.0));
        float star = isCode(m, 15.0) + isCode(m, 16.0) + isCode(m, 20.0);
        float wave = sin(SS_TAU * (hash(vec2(value * 97.0, 5.0)) + clock * SS_TWINKLE_RATE));
        vec3 base = SS_INK_LOW;
        \(selectionBlock(sprites: true))
        base = mix(base, SS_BROKEN, broken);
        v_base = base;
        v_quad = a_normal.xy;
        v_material = m;
        v_value = value;
        v_clock = clock;
        v_twinkle = 1.0 + SS_TWINKLE * wave * star * detail * motion;
        v_detail = detail;
        v_broken = broken;
        gl_Position = u_mvp * vec4(p, 1.0);
    }
    """

    /// The sprite fragment shader (no uniforms). Camera-facing quads cut by signed distance: soft stardust motes,
    /// anchors and plain and bright stars as round points with the star volume (1 − (d/R)²)² at detail 1 (flat at 0),
    /// ghost diamonds with 1 … 6 dots from a constant six-dot loop, the bright halo dashed 16 times, the diagonal glare
    /// cross, the designated star's core and four tapering rays from a constant two-axis loop, the edge chevron turned
    /// outward by its value, the hollow tray ring and the sparkle from a constant two-arm-pair loop. Stars twinkle by
    /// the vertex stage's factor. Premultiplied output.
    public static let spriteFragment: String = """
    #version 300 es
    precision highp float;
    in vec3 v_base;
    in vec2 v_quad;
    in float v_material;
    in float v_value;
    in float v_clock;
    in float v_twinkle;
    in float v_detail;
    in float v_broken;
    out vec4 color;
    const float SS_TAU = 6.283185;
    const float SS_MARK_FEATHER = \(decimals(markFeather));
    const float SS_STAR_CORE = \(decimals(starCore));
    const float SS_RAY_WIDTH = \(decimals(rayWidth));
    const float SS_HALO_INNER = \(decimals(haloInner));
    const float SS_LENS_DASHES = \(decimals(lensDashes));
    const float SS_DASH_DUTY = \(decimals(dashDuty));
    const float SS_GHOST_DOTS = \(decimals(Double(ghostDots)));
    const float SS_DOT_SPACING = \(decimals(dotSpacing));
    const float SS_DOT_RADIUS = \(decimals(dotRadius));
    const float SS_DIAMOND_BAND = \(decimals(diamondBand));
    const float SS_CHEVRON_HALF = \(decimals(chevronHalf));
    const float SS_CROSS_ARM = \(decimals(crossArm));
    const float SS_RING_HALF = \(decimals(ringHalf));
    const float SS_SPARKLE_ARM = \(decimals(sparkleArm));
    const float SS_SPARKLE_RATE = \(decimals(sparkleRate));
    const float SS_DUST_ALPHA = \(decimals(dustAlpha));
    float isCode(float m, float code) {
        return 1.0 - step(0.5, abs(m - code));
    }
    float cover(float dist) {
        return smoothstep(-SS_MARK_FEATHER, SS_MARK_FEATHER, dist);
    }
    float hash(vec2 c) {
        return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
    }
    void main() {
        float m = floor(v_material + 0.5);
        float value = clamp(v_value, 0.0, 1.0);
        float clock = max(v_clock, 0.0);
        float detail = clamp(v_detail, 0.0, 1.0);
        float broken = clamp(v_broken, 0.0, 1.0);
        vec2 p = v_quad;
        float r = length(p);
        float isDust = isCode(m, 1.0);
        float isAnchor = isCode(m, 2.0);
        float isGhost = isCode(m, 14.0);
        float isPlain = isCode(m, 15.0);
        float isBright = isCode(m, 16.0);
        float isHalo = isCode(m, 17.0);
        float isCross = isCode(m, 18.0);
        float isDesignated = isCode(m, 20.0);
        float isEdge = isCode(m, 21.0);
        float isTray = isCode(m, 22.0);
        float isSparkle = isCode(m, 31.0);
        float volume = clamp(1.0 - r * r, 0.0, 1.0);
        volume = volume * volume;
        float roundCover = cover(1.0 - r) * mix(1.0, volume, detail);
        float core = cover(SS_STAR_CORE - r);
        float rays = 0.0;
        float rayLight = 0.0;
        for (int i = 0; i < 2; i++) {
            vec2 q = mix(p, p.yx, float(i));
            float taper = clamp(1.0 - abs(q.x), 0.0, 1.0);
            float ray = cover(SS_RAY_WIDTH * taper - abs(q.y));
            rays = max(rays, ray);
            rayLight = max(rayLight, ray * taper);
        }
        float starCover = max(core, rays) * mix(1.0, max(volume, rayLight), detail);
        float angle = atan(p.y, p.x + 0.00001) / SS_TAU;
        float turn = fract(angle * SS_LENS_DASHES + 0.5) - 0.5;
        float dash = 1.0 - smoothstep(SS_DASH_DUTY * 0.5 - 0.03, SS_DASH_DUTY * 0.5 + 0.03, abs(turn));
        float band = cover((1.0 - SS_HALO_INNER) * 0.5 - abs(r - (1.0 + SS_HALO_INNER) * 0.5));
        float haloCover = band * mix(dash, 1.0, broken);
        vec2 d = vec2(p.x + p.y, p.y - p.x) * 0.7071068;
        float barA = cover(SS_CROSS_ARM - abs(d.y)) * cover(1.0 - abs(d.x));
        float barB = cover(SS_CROSS_ARM - abs(d.x)) * cover(1.0 - abs(d.y));
        float crossCover = max(barA, barB);
        float diamond = abs(p.x) + abs(p.y);
        float diamondCover = cover(SS_DIAMOND_BAND - abs(diamond - (1.0 - SS_DIAMOND_BAND)));
        float count = clamp(floor(value * SS_GHOST_DOTS + 0.5), 1.0, SS_GHOST_DOTS);
        float dots = 0.0;
        for (int k = 0; k < 6; k++) {
            float fk = float(k);
            float x = (fk - 0.5 * (count - 1.0)) * SS_DOT_SPACING;
            float lit = 1.0 - step(count - 0.5, fk);
            dots = max(dots, lit * cover(SS_DOT_RADIUS - length(p - vec2(x, 0.0))));
        }
        float ghostCover = max(diamondCover, dots);
        float heading = SS_TAU * value;
        vec2 o = vec2(cos(heading) * p.x + sin(heading) * p.y, cos(heading) * p.y - sin(heading) * p.x);
        o.y = abs(o.y);
        vec2 tip = vec2(0.5, 0.0);
        vec2 wing = vec2(-0.5, 0.7) - tip;
        float along = clamp(dot(o - tip, wing) / dot(wing, wing), 0.0, 1.0);
        float edgeCover = cover(SS_CHEVRON_HALF - length(o - tip - wing * along));
        float trayCover = cover(SS_RING_HALF - abs(r - (1.0 - SS_RING_HALF)));
        float sparkle = 0.5 + 0.5 * sin(SS_TAU * (hash(vec2(value * 97.0, 3.0)) + clock * SS_SPARKLE_RATE));
        float arms = 0.0;
        for (int j = 0; j < 2; j++) {
            float spin = 0.7853982 * float(j);
            vec2 s = vec2(cos(spin) * p.x + sin(spin) * p.y, cos(spin) * p.y - sin(spin) * p.x);
            float reach = 1.0 - 0.4 * float(j);
            float armX = cover(SS_SPARKLE_ARM - abs(s.y)) * clamp(1.0 - abs(s.x) / reach, 0.0, 1.0);
            float armY = cover(SS_SPARKLE_ARM - abs(s.x)) * clamp(1.0 - abs(s.y) / reach, 0.0, 1.0);
            arms = max(arms, max(armX, armY));
        }
        float sparkleCover = arms * (0.4 + 0.6 * sparkle);
        float dustCover = SS_DUST_ALPHA * (1.0 - smoothstep(0.2, 1.0, r));
        float starKind = isPlain + isBright + isDesignated;
        vec3 rgb = v_base * mix(1.0, clamp(v_twinkle, 0.0, 2.0), starKind);
        float coverage = dustCover * isDust + roundCover * (isAnchor + isPlain + isBright);
        coverage = coverage + ghostCover * isGhost + haloCover * isHalo + crossCover * isCross;
        coverage = coverage + starCover * isDesignated + edgeCover * isEdge + trayCover * isTray;
        coverage = coverage + sparkleCover * isSparkle;
        float alpha = clamp(coverage, 0.0, 1.0);
        rgb = clamp(rgb, 0.0, 1.0);
        color = vec4(rgb * alpha, alpha);
    }
    """

    /// The glow vertex shader. Uniform: `u_mvp`. Passes the colour (`a_normal`; zero means the glow colour), the glow
    /// factor (`a_uv.x`, 0 … 1) and the shell's radial coordinate (`a_uv.y`, 0 at the centre … 1 at the edge).
    public static let glowVertex: String = """
    #version 300 es
    precision highp float;
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    layout(location = 2) in vec2 a_uv;
    uniform mat4 u_mvp;
    out vec3 v_colour;
    out float v_factor;
    out float v_radius;
    void main() {
        v_colour = clamp(a_normal, 0.0, 1.0);
        v_factor = clamp(a_uv.x, 0.0, 1.0);
        v_radius = clamp(a_uv.y, 0.0, 1.0);
        gl_Position = u_mvp * vec4(a_position, 1.0);
    }
    """

    /// The glow fragment shader. Uniforms: `u_glowGain`, `u_glowLimit`, `u_won`, `u_crystal`. Gain
    /// ``glowGain(gain:limit:)`` (the gain capped by the limit, so Reduce Flashing lowers it), every factor raised
    /// toward 1 by the won light times the crystal fraction (the won constellations crystallize), a white-hot centre
    /// fading to the rim; premultiplied RGBA in 0 … 1, drawn with additive blending. Nothing flashes: the glow has no
    /// time input.
    public static let glowFragment: String = """
    #version 300 es
    precision highp float;
    in vec3 v_colour;
    in float v_factor;
    in float v_radius;
    uniform float u_glowGain;
    uniform float u_glowLimit;
    uniform float u_won;
    uniform float u_crystal;
    out vec4 color;
    \(paletteBlock(["glow"]))
    const float SS_GLOW_WEIGHT = \(decimals(glowWeight));
    const float SS_GLOW_CORE = \(decimals(glowCore));
    const float SS_MAX_GAIN = \(decimals(maxGlowGain));
    void main() {
        float gain = min(clamp(u_glowGain, 0.0, SS_MAX_GAIN), clamp(u_glowLimit, 0.0, SS_MAX_GAIN));
        float rise = clamp(u_won, 0.0, 1.0) * clamp(u_crystal, 0.0, 1.0);
        vec3 rgb = mix(SS_GLOW, v_colour, step(0.0001, v_colour.r + v_colour.g + v_colour.b));
        float factor = mix(clamp(v_factor, 0.0, 1.0), 1.0, rise);
        float r = 1.0 - clamp(v_radius, 0.0, 1.0);
        float fade = r * r;
        rgb = mix(rgb, SS_GLOW, SS_GLOW_CORE * fade);
        float alpha = clamp(SS_GLOW_WEIGHT * gain * factor * fade, 0.0, 1.0);
        rgb = clamp(rgb, 0.0, 1.0);
        color = vec4(rgb * alpha, alpha);
    }
    """
}
