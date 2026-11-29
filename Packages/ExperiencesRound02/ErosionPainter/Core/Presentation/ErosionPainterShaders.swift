// ErosionPainterShaders — feature 523 (R02-G23-03) T-R02G2303-004 (FR-R02G2303-001, 002, 007, 010; clarifications
// Q1–Q3; research R6–R8, R15; data-model.md; contracts/api.md). The two GLSL ES 3.00 programs of Erosion Painter held
// as source text (data: the core issues no GL call), with the names of every uniform they declare and the vec4 slots
// they use, their vertex attributes (the three `ShaderMeshRenderer` streams), the 29 material codes the geometry writes
// into `a_uv.x`, the constants the sources are built from and the CPU twins of the encoding, the sky gradient, the
// streak brightness and the glow gain. Presentation only: no rule is ever evaluated on these values, and nothing drawn
// is consulted by the rules. Lives in `Core/Presentation/`, outside the kernel's source scans (research R2). Modelled
// on `MyceliumArchitectShaders` (feature 513).
//
// Board program: the procedural dusk sky (a still vertical gradient from sky low to sky high with a soft sunset band of
// at most 35 % centred at 0.62 of its height, and algorithmic weather wisps from a fixed hash in a constant-bounded
// loop of three layers, kept to the band 0.45 … 0.9 of the sky's height and drifting sideways with time); the bedrock
// plate; the mesa tops lit by the low sunset light (−0.6, 0.3, 0.75), their colour mixing violet shadow into vermilion
// by t = (h − floor) / (ceiling − floor), with a wet gloss scaled by the cell's F / F_max; the walls, rims and skirt in
// horizontal strata bands every 2 height units alternating vermilion and vermilion deep, mixed toward violet shadow by
// 1 − t and by the facing; the sediment tint and stipple (two hashed dot lattices, a constant-bounded loop); the basin
// hatching at 45° every 0.12·s; the dashed canyon outline (filled on target), its ghost frame and chevron; the ridge
// crest and guard line; the turquoise water streaks and fall strips, brightened by F / F_max, whose dashes are cut from
// the uv length coordinate and move along the ribbon with time; the pools (with gentle ripples; broken: the flood
// ring); the falling rain streaks; the outlet V notches; the soft cloud volumes (shaded toward cloud shade underneath,
// a radial falloff in alpha) with their anchor bars; the drifting weather particles; the gauge plate, ledger segments
// and ticks, pips (filled or hollow) and actions bars (lit or unlit). A won level (`u_won`) brightens the water and the
// outlets. A broken element (the failure names it) is drawn in the broken colour #FF4FD8 with its own shape. Every
// movement is the presentation time times `u_motion`, so Reduce Motion (0) stills the dashes, the falling rain, the
// weather and the sky drift. Glow program: additive soft shells whose gain `u_glowGain` is capped by `u_glowLimit`
// (Reduce Flashing); no lightning or flash is drawn. No texture sampler, no `discard`, only constant-bounded loops, at
// most 16 vec4 uniform slots per program (board 7, glow 7), no random or time-of-day source (every scatter is a fixed
// hash).
import Foundation

/// The material code a board-program vertex carries in `a_uv.x` (FR-R02G2303-001, 002; clarification Q3; research
/// R7), one per kind of element the geometry draws, contiguous from 0 to 28 (data-model.md's material table).
///
/// Encoding: `a_uv.x` = code + ``ErosionPainterShaders/valueScale`` (0.25) · value + ``ErosionPainterShaders/
/// brokenOffset`` (0.5) when broken, where value is a fraction 0 … 1 (so it occupies 0 … 0.25 above the code, and a
/// broken element 0.5 … 0.75). Valued materials: a top's, wall's or skirt's t (of the cell it belongs to), a canyon
/// outline's fill (1 on target, 0 missed), a ridge crest's hold (1 held), a sediment share min(d / 4, 1), a water
/// streak's or fall strip's F / F_max, a pool's and a pip's mark (pips: 0 canyon, 0.5 ridge, 1 drop), a rain streak's
/// or weather particle's phase, a ledger segment's fill. `a_uv.y`: the backdrop's height 0 … 1; a top's wet share
/// F / F_max (0 dry); a wall's or skirt's strata coordinate (the shader cuts the bands from world z); a streak's dash
/// coordinate (0 at the source centre to the geometry's dash count at the receiver, one dash per unit); a rain
/// streak's length fraction (0 at the cloud base, 1 at the cell top); otherwise 0. Streams: the solids (top, wall,
/// skirt, ridge crest, cloud) carry their unit normal in `a_normal`; every flat (quad) carries its quad-local
/// coordinate −1 … 1 in `a_normal.xy` (a streak's x across the
/// ribbon, an outlet notch's y from the board edge −1 to the apex 1, a chevron's y toward its target drain) and is cut
/// out by signed distance in the fragment shader; the backdrop carries its plane offsets in `a_normal.xy`.
///
/// Internal to the shaders; the lead reconciles it with the geometry's `ErosionPainterMaterial` (same raw values, case
/// names and valued flags; pinned by `theShaderAndGeometryMaterialTablesAgree`).
enum ErosionPainterShaderMaterial: Int, Sendable, CaseIterable, Hashable {
    /// The sky backdrop quad (opaque): the dusk gradient, the sunset band and the weather wisps.
    case backdrop = 0
    /// The bedrock plate under the terrain (quad, square), bedrock colour.
    case bedrock = 1
    /// A mesa top (solid, lit; value: t; `a_uv.y`: wet share), violet shadow into vermilion.
    case top = 2
    /// A wall or bevelled rim (solid, lit; value: t), strata bands.
    case wall = 3
    /// The board's outer skirt (solid, lit; value: t), strata bands.
    case skirt = 4
    /// A sediment overlay (quad, tint and stipple; value: sediment share), sediment colour.
    case sediment = 5
    /// A basin overlay (quad, hatched hollow), basin colour.
    case basin = 6
    /// A canyon outline (quad, dashed square outline; value 1: on target, filled), canyon colour.
    case canyonOutline = 7
    /// A canyon ghost profile at the target height (quad, dashed frame at half opacity), canyon colour.
    case canyonGhost = 8
    /// A canyon chevron toward the target drain (quad, chevron), canyon colour.
    case chevron = 9
    /// A ridge crest (solid, lit triangular prism), ridge colour.
    case ridgeCrest = 10
    /// A ridge guard line (quad, thin square frame), ridge colour.
    case guardLine = 11
    /// A water streak half (quad ribbon, moving dashes; value: F / F_max), water colour.
    case water = 12
    /// A fall strip down a wall at `level-2` (quad ribbon, moving dashes; value: F / F_max), water colour.
    case fall = 13
    /// A pool disc in a pit (quad, disc with ripples; broken: the flood ring), pool colour.
    case pool = 14
    /// A falling rain streak (quad strip, falling drops; value: phase), rain colour.
    case rain = 15
    /// An outlet notch (quad, V notch), outlet colour.
    case outlet = 16
    /// A cloud dome (solid, soft, shaded underneath), cloud colour.
    case cloud = 17
    /// A fixed cloud's anchor bar (quad, square), cloud shade colour.
    case anchor = 18
    /// A weather particle (quad, soft wisp drifting with time; value: phase), cloud colour.
    case weather = 19
    /// The ledger gauge plate (quad, square), gauge plate colour.
    case gaugePlate = 20
    /// The ledger's ground segment (quad, square; value: fill), ground colour.
    case ground = 21
    /// The ledger's reserve segment (quad, square; value: fill), reserve colour.
    case reserve = 22
    /// The ledger's exported segment (quad, square; value: fill), exported colour.
    case exported = 23
    /// A ledger tick at a segment boundary (quad, square), tick colour.
    case tick = 24
    /// A filled pip (quad, disc), canyon colour.
    case pipFilled = 25
    /// A hollow pip (quad, ring), tick colour.
    case pipHollow = 26
    /// An action left (quad, square), actions lit colour.
    case actionsLit = 27
    /// An action spent (quad, square), actions unlit colour.
    case actionsUnlit = 28

    /// The code as the stream carries it.
    var code: Float { Float(rawValue) }

    /// Whether the material carries a value fraction in `a_uv.x`.
    var isValued: Bool {
        switch self {
        case .top, .wall, .skirt, .sediment, .canyonOutline, .ridgeCrest, .water, .fall, .pool, .rain, .weather,
             .ground, .reserve, .exported, .pipFilled, .pipHollow: return true
        default: return false
        }
    }

    /// The camel-case palette colour the board vertex shader selects for this material.
    var paletteName: String {
        switch self {
        case .backdrop: return "skyLow"
        case .bedrock: return "bedrock"
        case .top, .wall, .skirt: return "vermilion"
        case .sediment: return "sediment"
        case .basin: return "basin"
        case .canyonOutline, .canyonGhost, .chevron, .pipFilled: return "canyon"
        case .ridgeCrest, .guardLine: return "ridge"
        case .water, .fall: return "water"
        case .pool: return "pool"
        case .rain: return "rain"
        case .outlet: return "outlet"
        case .cloud, .weather: return "cloud"
        case .anchor: return "cloudShade"
        case .gaugePlate: return "gaugePlate"
        case .ground: return "ground"
        case .reserve: return "reserve"
        case .exported: return "exported"
        case .tick, .pipHollow: return "tick"
        case .actionsLit: return "actionsLit"
        case .actionsUnlit: return "actionsUnlit"
        }
    }

    /// The GLSL palette constant the board vertex shader selects for this material.
    var paletteConstant: String { ErosionPainterShaders.constantName(paletteName) }
}

/// The GLSL ES 3.00 sources of Erosion Painter's board and glow programs, their uniform and attribute names, the vec4
/// uniform slots they use and the constants they are built from (FR-R02G2303-001, 002, 007).
public enum ErosionPainterShaders {
    /// The version line every source starts with.
    public static let versionLine: String = "#version 300 es"

    /// The vertex attributes both programs read, as (name, location): `a_position` (vec3, 0), `a_normal` (vec3, 1)
    /// and `a_uv` (vec2, 2), as `ShaderMeshRenderer` binds them.
    public static let attributes: [(name: String, location: Int)] = [
        (name: "a_position", location: 0),
        (name: "a_normal", location: 1),
        (name: "a_uv", location: 2),
    ]

    // MARK: Uniforms

    /// `mat4`: projection × view × model (both programs, vertex stage; positions in world space).
    public static let mvpUniform: String = "u_mvp"
    /// `float`: the presentation time in seconds (board vertex stage; wrapped by ``timeWrap``).
    public static let timeUniform: String = "u_time"
    /// `float`: 1 normally, 0 under Reduce Motion (board vertex stage; multiplies the time, so the dashes, the falling
    /// rain, the weather and the sky drift stop).
    public static let motionUniform: String = "u_motion"
    /// `float`: the won level's light 0 … 1 (board vertex stage; glow fragment stage raises every factor to 1).
    public static let wonUniform: String = "u_won"
    /// `float`: the glow gain by tier (glow fragment stage).
    public static let glowGainUniform: String = "u_glowGain"
    /// `float`: the glow limit (glow fragment stage; lowered by Reduce Flashing).
    public static let glowLimitUniform: String = "u_glowLimit"

    /// Every uniform the board program declares, each once, in order of declaration (all in the vertex stage).
    public static let boardUniforms: [String] = [mvpUniform, timeUniform, motionUniform, wonUniform]
    /// Every uniform the glow program declares, each once, in order of declaration (vertex stage first).
    public static let glowUniforms: [String] = [mvpUniform, glowGainUniform, glowLimitUniform, wonUniform]
    /// The uniform lists per program name (`board`, `glow`).
    public static let uniformNames: [String: [String]] = ["board": boardUniforms, "glow": glowUniforms]

    /// The GLSL type of every uniform either program declares.
    static let uniformTypes: [String: String] = [
        "u_mvp": "mat4", "u_time": "float", "u_motion": "float", "u_won": "float", "u_glowGain": "float",
        "u_glowLimit": "float",
    ]

    /// The most vec4 uniform slots one program may use (spec clarification Q4; plan.md).
    public static let maxUniformVec4s: Int = 16

    /// The vec4 uniform slots each program uses (`board`, `glow`): 4 for a `mat4`, 1 for a scalar or vector.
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
    /// `ErosionPainterPalette` in its declaration order (26 entries).
    public static let paletteConstants: [(name: String, colour: SIMD3<Double>)] = {
        var result: [(name: String, colour: SIMD3<Double>)] = []
        for entry in ErosionPainterPalette.all {
            result.append((name: constantName(entry.name),
                           colour: SIMD3<Double>(entry.colour.x, entry.colour.y, entry.colour.z)))
        }
        return result
    }()

    /// The GLSL constant name of palette colour `name`: `EP_` plus `name` in upper snake case (violetShadow:
    /// `EP_VIOLET_SHADOW`).
    public static func constantName(_ name: String) -> String {
        var result: String = "EP_"
        for c in name {
            if c.isUppercase { result.append("_") }
            result.append(contentsOf: c.uppercased())
        }
        return result
    }

    /// The highest material code (the unlit actions bar).
    public static let maxMaterial: Int = ErosionPainterShaderMaterial.actionsUnlit.rawValue
    /// The share of `a_uv.x` above the code a value 0 … 1 occupies.
    public static let valueScale: Double = 0.25
    /// The offset added to `a_uv.x` for a broken element.
    public static let brokenOffset: Double = 0.5
    /// The period the presentation time wraps at, in seconds (every rate below completes whole cycles in it).
    public static let timeWrap: Double = 600
    /// The low sunset light from the west (unit length; normalize(−0.6, 0.3, 0.75), clarification Q2): it lights the
    /// west faces; faces turned away fall into violet shadow.
    public static let lightDirection: SIMD3<Double> = {
        let v: SIMD3<Double> = SIMD3<Double>(-0.6, 0.3, 0.75)
        return v / (v * v).sum().squareRoot()
    }()
    /// The ambient share of a lit solid's colour.
    public static let ambient: Double = 0.5
    /// The world z of the floor height (z(h) = zBase + zPerUnit · min(h − floor, 64), clarification Q1).
    public static let zBase: Double = 0.02
    /// The world z per height unit.
    public static let zPerUnit: Double = 0.02
    /// The height units per strata band (clarification Q2).
    public static let bandUnits: Double = 2
    /// The world depth of one strata band (``bandUnits`` · ``zPerUnit``).
    public static var bandDepth: Double { bandUnits * zPerUnit }
    /// The share of violet shadow a wall of t = 0 is mixed toward.
    public static let strataShadow: Double = 0.6
    /// The wet gloss highlight of a top at F / F_max = 1 (times the sunlit share).
    public static let wetGloss: Double = 0.22
    /// The sunset band's centre, as a share of the sky's height (clarification Q1).
    public static let sunsetCentre: Double = 0.62
    /// The sunset band's peak share (at most 35 %, clarification Q1).
    public static let sunsetPeak: Double = 0.35
    /// The sunset band's Gaussian width, as a share of the sky's height.
    public static let sunsetWidth: Double = 0.07
    /// The weather wisp lattice density (cells per plane unit).
    public static let wispDensity: Double = 3
    /// The share of wisp lattice cells holding a wisp.
    public static let wispPresence: Double = 0.3
    /// The strength of a wisp over the gradient (toward cloud shade).
    public static let wispStrength: Double = 0.35
    /// The lowest share of the sky's height a wisp reaches (the lower corners stay the plain gradient).
    public static let wispLow: Double = 0.45
    /// The highest share of the sky's height a wisp reaches (the upper corners stay the plain gradient).
    public static let wispHigh: Double = 0.9
    /// The sideways sky drift of the wisps, plane units.
    public static let skyDriftSpan: Double = 0.15
    /// The sky drift rate, cycles per second.
    public static let skyDriftRate: Double = 0.01
    /// The stipple lattice density of a sediment overlay (cells per quad-local unit).
    public static let stippleDensity: Double = 4
    /// The radius of a stipple dot, in lattice cells.
    public static let stippleRadius: Double = 0.2
    /// The tint alpha of a sediment overlay at share 1 (the dots are opaque).
    public static let sedimentTint: Double = 0.55
    /// The hatching period along x + y in quad-local units: lines 0.12·s apart on an overlay of side s (quad-local
    /// half side 0.5·s), so 0.24 · √2 (clarification Q1).
    public static let hatchPeriod: Double = 0.24 * 2.0.squareRoot()
    /// The half width of a hatching line, as a share of the period.
    public static let hatchHalf: Double = 0.12
    /// The alpha of the basin's hollow between the hatching lines.
    public static let basinFill: Double = 0.45
    /// The alpha of a canyon outline's fill when on target.
    public static let canyonFill: Double = 0.5
    /// The opacity of a canyon ghost frame (half, clarification Q1).
    public static let ghostAlpha: Double = 0.5
    /// The dashes around a canyon outline or ghost frame.
    public static let outlineDashes: Double = 16
    /// The streak brightness at F / F_max = 0 (brightness = floor + swing · F / F_max, clarification Q1).
    public static let streakFloor: Double = 0.45
    /// The streak brightness swing.
    public static let streakSwing: Double = 0.55
    /// The streak dash rate, dashes per second along the ribbon.
    public static let dashRate: Double = 0.5
    /// The brightness of a streak between its dashes.
    public static let streakGap: Double = 0.7
    /// The alpha of a streak between its dashes.
    public static let streakGapAlpha: Double = 0.75
    /// The pool ripple rings across the disc's radius.
    public static let poolRings: Double = 3
    /// The pool ripple rate, cycles per second (outward).
    public static let poolRate: Double = 0.25
    /// The falling drops along a rain streak.
    public static let rainDrops: Double = 3
    /// The rain fall rate, drops per second.
    public static let rainRate: Double = 1
    /// The alpha of a rain streak's trail between its drops.
    public static let rainTrail: Double = 0.25
    /// The alpha of a cloud dome at its top (60 %, clarification Q1).
    public static let cloudAlpha: Double = 0.6
    /// The weather particle drift, world units.
    public static let weatherDrift: Double = 0.03
    /// The weather particle drift rate, cycles per second.
    public static let weatherRate: Double = 0.05
    /// The alpha of a weather particle at its centre.
    public static let weatherAlpha: Double = 0.55
    /// The feather of every signed-distance edge, in quad-local units.
    public static let markFeather: Double = 0.06
    /// The half width of a ring band, in quad-local units.
    public static let ringHalf: Double = 0.16
    /// The width of an outline or frame, in quad-local units.
    public static let outlineWidth: Double = 0.2
    /// The duty of a dash.
    public static let dashDuty: Double = 0.55
    /// The extra light a won level gives the water and the outlets.
    public static let wonLift: Double = 0.15
    /// The weight of a glow shell's alpha.
    public static let glowWeight: Double = 0.5
    /// The white-hot share at a glow shell's centre.
    public static let glowCore: Double = 0.5
    /// The highest glow gain or limit the glow program accepts.
    public static let maxGlowGain: Double = 1.5

    // MARK: CPU twins (the geometry, the CPU reference and the frame checks use these)

    /// The `a_uv.x` a board vertex of `material` writes: its code, plus ``valueScale`` times `value` (clamped to
    /// 0 … 1, non-finite counts as 0; only for a valued material, otherwise ignored), plus ``brokenOffset`` when
    /// `broken`.
    static func encode(_ material: ErosionPainterShaderMaterial, value: Double = 0, broken: Bool = false) -> Double {
        let v: Double = material.isValued && value.isFinite ? min(max(value, 0), 1) : 0
        return Double(material.rawValue) + valueScale * v + (broken ? brokenOffset : 0)
    }

    /// What the board vertex shader decodes from `a_uv.x` value `x`: the code ⌊x + 0.001⌋ clamped to
    /// 0 … ``maxMaterial``; broken when the rest is at least ``brokenOffset`` − 0.125; the value (rest − offset) /
    /// ``valueScale`` clamped to 0 … 1. Non-finite or negative counts as the backdrop, value 0, not broken.
    static func decode(_ x: Double) -> (material: ErosionPainterShaderMaterial, value: Double, broken: Bool) {
        let raw: Double = x.isFinite ? max(x, 0) : 0
        let code: Double = min(max((raw + 0.001).rounded(.down), 0), Double(maxMaterial))
        let rest: Double = min(max(raw - code, 0), 1)
        let broken: Bool = rest >= brokenOffset - 0.125
        let value: Double = min(max((rest - (broken ? brokenOffset : 0)) / valueScale, 0), 1)
        let material: ErosionPainterShaderMaterial = ErosionPainterShaderMaterial(rawValue: Int(code)) ?? .backdrop
        return (material: material, value: value, broken: broken)
    }

    /// The glow gain the glow fragment shader applies: `gain` capped by `limit`, both clamped to 0 … ``maxGlowGain``
    /// (non-finite counts as 0).
    public static func glowGain(gain: Double, limit: Double) -> Double {
        let g: Double = gain.isFinite ? min(max(gain, 0), maxGlowGain) : 0
        let l: Double = limit.isFinite ? min(max(limit, 0), maxGlowGain) : 0
        return min(g, l)
    }

    /// The sky's colour at `height` 0 … 1 of the backdrop (clamped; non-finite counts as 0) without the wisps: the
    /// gradient from sky low to sky high mixed toward sunset by ``sunsetPeak`` · exp(−((height − ``sunsetCentre``) /
    /// ``sunsetWidth``)²), as the board fragment shader computes it.
    public static func skyColour(height: Double) -> SIMD3<Double> {
        let h: Double = height.isFinite ? min(max(height, 0), 1) : 0
        let low: SIMD3<Double> = SIMD3<Double>(ErosionPainterPalette.skyLow.x, ErosionPainterPalette.skyLow.y,
                                               ErosionPainterPalette.skyLow.z)
        let high: SIMD3<Double> = SIMD3<Double>(ErosionPainterPalette.skyHigh.x, ErosionPainterPalette.skyHigh.y,
                                                ErosionPainterPalette.skyHigh.z)
        let sunset: SIMD3<Double> = SIMD3<Double>(ErosionPainterPalette.sunset.x, ErosionPainterPalette.sunset.y,
                                                  ErosionPainterPalette.sunset.z)
        let gradient: SIMD3<Double> = low + (high - low) * h
        let band: Double = (h - sunsetCentre) / sunsetWidth
        let share: Double = sunsetPeak * exp(-band * band)
        return gradient + (sunset - gradient) * share
    }

    /// The brightness of a streak whose flow share F / F_max is `share` (clamped to 0 … 1, non-finite counts as 0):
    /// ``streakFloor`` + ``streakSwing`` · share (clarification Q1).
    public static func streakBrightness(share: Double) -> Double {
        let s: Double = share.isFinite ? min(max(share, 0), 1) : 0
        return streakFloor + streakSwing * s
    }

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
        for entry in ErosionPainterPalette.all where names == nil || names?.contains(entry.name) == true {
            let colour: SIMD3<Double> = SIMD3<Double>(entry.colour.x, entry.colour.y, entry.colour.z)
            lines.append("const vec3 \(constantName(entry.name)) = \(vec3Literal(colour));")
        }
        return lines.joined(separator: "\n")
    }

    /// The `base = mix(base, <constant>, isCode(m, <code>));` lines of every material but the backdrop, in code order.
    static func selectionBlock() -> String {
        var lines: [String] = []
        for material in ErosionPainterShaderMaterial.allCases where material != .backdrop {
            let code: String = decimals(Double(material.rawValue))
            lines.append("base = mix(base, \(material.paletteConstant), isCode(m, \(code)));")
        }
        return lines.joined(separator: "\n")
    }

    /// The palette colours the board fragment shader declares.
    static let fragmentColours: [String] = [
        "skyLow", "skyHigh", "sunset", "vermilion", "vermilionDeep", "violetShadow", "water", "cloudShade", "glow",
    ]

    /// The board vertex shader. Uniforms: `u_mvp`, `u_time`, `u_motion`, `u_won`. Decodes the material, the broken
    /// mark and the value from `a_uv.x` (``decode(_:)``), wraps the time and multiplies it by the motion (so Reduce
    /// Motion stops every movement), drifts the weather particles on their loops, selects the base colour (broken: the
    /// broken colour) and passes the normal or quad-local coordinate, the world position, the material, the value,
    /// `a_uv.y`, the moving clock, the won light and the broken mark.
    public static let boardVertex: String = """
    #version 300 es
    precision highp float;
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    layout(location = 2) in vec2 a_uv;
    uniform mat4 u_mvp;
    uniform float u_time;
    uniform float u_motion;
    uniform float u_won;
    out vec3 v_base;
    out vec3 v_aux;
    out vec3 v_pos;
    out float v_material;
    out float v_value;
    out float v_local;
    out float v_clock;
    out float v_won;
    out float v_broken;
    \(paletteBlock(nil))
    const float EP_MAX_MATERIAL = \(decimals(Double(maxMaterial)));
    const float EP_VALUE_SCALE = \(decimals(valueScale));
    const float EP_BROKEN_OFFSET = \(decimals(brokenOffset));
    const float EP_TIME_WRAP = \(decimals(timeWrap));
    const float EP_WEATHER_DRIFT = \(decimals(weatherDrift));
    const float EP_WEATHER_RATE = \(decimals(weatherRate));
    const float EP_TAU = 6.283185;
    float isCode(float m, float code) {
        return 1.0 - step(0.5, abs(m - code));
    }
    void main() {
        float raw = max(a_uv.x, 0.0);
        float m = clamp(floor(raw + 0.001), 0.0, EP_MAX_MATERIAL);
        float rest = clamp(raw - m, 0.0, 1.0);
        float broken = step(EP_BROKEN_OFFSET - 0.125, rest);
        float value = clamp((rest - EP_BROKEN_OFFSET * broken) / EP_VALUE_SCALE, 0.0, 1.0);
        float clock = mod(max(u_time, 0.0), EP_TIME_WRAP) * clamp(u_motion, 0.0, 1.0);
        float isWeather = isCode(m, 19.0);
        float loop = EP_TAU * (value + clock * EP_WEATHER_RATE);
        vec3 p = a_position;
        p.xy = p.xy + isWeather * EP_WEATHER_DRIFT * vec2(sin(loop), 0.5 * (cos(loop) - 1.0));
        vec3 base = EP_SKY_LOW;
        \(selectionBlock())
        base = mix(base, EP_BROKEN, broken);
        v_base = base;
        v_aux = a_normal;
        v_pos = p;
        v_material = m;
        v_value = value;
        v_local = a_uv.y;
        v_clock = clock;
        v_won = clamp(u_won, 0.0, 1.0);
        v_broken = broken;
        gl_Position = u_mvp * vec4(p, 1.0);
    }
    """

    /// The board fragment shader (no uniforms). The procedural dusk sky (gradient, sunset band, drifting weather wisps
    /// from a three-layer constant loop), the solids lit by the sunset light (tops in violet shadow to vermilion with a
    /// wet gloss, walls and skirt in strata bands, ridge crests, soft cloud domes), and the signed-distance flats
    /// (square, disc, ring, frame, dashed outline, sediment stipple from a two-lattice constant loop, basin hatching,
    /// chevron, dashed streaks, rippled pools or the flood ring, falling rain, V notches, weather wisps). Every
    /// material code selects exactly one coverage rule. Premultiplied output.
    public static let boardFragment: String = """
    #version 300 es
    precision highp float;
    in vec3 v_base;
    in vec3 v_aux;
    in vec3 v_pos;
    in float v_material;
    in float v_value;
    in float v_local;
    in float v_clock;
    in float v_won;
    in float v_broken;
    out vec4 color;
    \(paletteBlock(fragmentColours))
    const vec3 EP_LIGHT = \(vec3Literal(lightDirection));
    const float EP_TAU = 6.283185;
    const float EP_AMBIENT = \(decimals(ambient));
    const float EP_Z_BASE = \(decimals(zBase));
    const float EP_BAND_DEPTH = \(decimals(bandDepth));
    const float EP_STRATA_SHADOW = \(decimals(strataShadow));
    const float EP_WET_GLOSS = \(decimals(wetGloss));
    const float EP_SUNSET_CENTRE = \(decimals(sunsetCentre));
    const float EP_SUNSET_PEAK = \(decimals(sunsetPeak));
    const float EP_SUNSET_WIDTH = \(decimals(sunsetWidth));
    const float EP_WISP_DENSITY = \(decimals(wispDensity));
    const float EP_WISP_PRESENCE = \(decimals(wispPresence));
    const float EP_WISP_STRENGTH = \(decimals(wispStrength));
    const float EP_WISP_LOW = \(decimals(wispLow));
    const float EP_WISP_HIGH = \(decimals(wispHigh));
    const float EP_SKY_DRIFT_SPAN = \(decimals(skyDriftSpan));
    const float EP_SKY_DRIFT_RATE = \(decimals(skyDriftRate));
    const float EP_STIPPLE_DENSITY = \(decimals(stippleDensity));
    const float EP_STIPPLE_RADIUS = \(decimals(stippleRadius));
    const float EP_SEDIMENT_TINT = \(decimals(sedimentTint));
    const float EP_HATCH_PERIOD = \(decimals(hatchPeriod));
    const float EP_HATCH_HALF = \(decimals(hatchHalf));
    const float EP_BASIN_FILL = \(decimals(basinFill));
    const float EP_CANYON_FILL = \(decimals(canyonFill));
    const float EP_GHOST_ALPHA = \(decimals(ghostAlpha));
    const float EP_OUTLINE_DASHES = \(decimals(outlineDashes));
    const float EP_STREAK_FLOOR = \(decimals(streakFloor));
    const float EP_STREAK_SWING = \(decimals(streakSwing));
    const float EP_DASH_RATE = \(decimals(dashRate));
    const float EP_STREAK_GAP = \(decimals(streakGap));
    const float EP_STREAK_GAP_ALPHA = \(decimals(streakGapAlpha));
    const float EP_POOL_RINGS = \(decimals(poolRings));
    const float EP_POOL_RATE = \(decimals(poolRate));
    const float EP_RAIN_DROPS = \(decimals(rainDrops));
    const float EP_RAIN_RATE = \(decimals(rainRate));
    const float EP_RAIN_TRAIL = \(decimals(rainTrail));
    const float EP_CLOUD_ALPHA = \(decimals(cloudAlpha));
    const float EP_WEATHER_ALPHA = \(decimals(weatherAlpha));
    const float EP_MARK_FEATHER = \(decimals(markFeather));
    const float EP_RING_HALF = \(decimals(ringHalf));
    const float EP_OUTLINE = \(decimals(outlineWidth));
    const float EP_DASH_DUTY = \(decimals(dashDuty));
    const float EP_WON_LIFT = \(decimals(wonLift));
    float isCode(float m, float code) {
        return 1.0 - step(0.5, abs(m - code));
    }
    float cover(float dist) {
        return smoothstep(-EP_MARK_FEATHER, EP_MARK_FEATHER, dist);
    }
    float hash(vec2 c) {
        return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
    }
    void main() {
        float m = floor(v_material + 0.5);
        float value = clamp(v_value, 0.0, 1.0);
        float clock = max(v_clock, 0.0);
        float won = clamp(v_won, 0.0, 1.0);
        float broken = clamp(v_broken, 0.0, 1.0);
        float local = v_local;
        float sky = isCode(m, 0.0);
        float square = isCode(m, 1.0) + isCode(m, 18.0) + isCode(m, 20.0) + isCode(m, 21.0) + isCode(m, 22.0);
        square = square + isCode(m, 23.0) + isCode(m, 24.0) + isCode(m, 27.0) + isCode(m, 28.0);
        float isTop = isCode(m, 2.0);
        float strata = isCode(m, 3.0) + isCode(m, 4.0);
        float isSediment = isCode(m, 5.0);
        float isBasin = isCode(m, 6.0);
        float isOutline = isCode(m, 7.0);
        float isGhost = isCode(m, 8.0);
        float isChevron = isCode(m, 9.0);
        float isCrest = isCode(m, 10.0);
        float isGuard = isCode(m, 11.0);
        float streak = isCode(m, 12.0) + isCode(m, 13.0);
        float isPool = isCode(m, 14.0);
        float isRain = isCode(m, 15.0);
        float isOutlet = isCode(m, 16.0);
        float isCloud = isCode(m, 17.0);
        float isWeather = isCode(m, 19.0);
        float disc = isCode(m, 25.0);
        float ring = isCode(m, 26.0);
        float h = clamp(local, 0.0, 1.0);
        vec3 gradient = mix(EP_SKY_LOW, EP_SKY_HIGH, h);
        float band = (h - EP_SUNSET_CENTRE) / EP_SUNSET_WIDTH;
        gradient = mix(gradient, EP_SUNSET, EP_SUNSET_PEAK * exp(-band * band));
        float drift = EP_SKY_DRIFT_SPAN * sin(EP_TAU * clock * EP_SKY_DRIFT_RATE);
        float wisps = 0.0;
        for (int i = 0; i < 3; i++) {
            float fi = float(i);
            vec2 w = (v_aux.xy + vec2(drift * (1.0 + 0.5 * fi), 0.0)) * EP_WISP_DENSITY;
            w = w * vec2(1.0 + fi, 4.0 + 2.0 * fi);
            vec2 cell = floor(w);
            vec2 f = fract(w) - 0.5;
            float present = step(hash(cell + 13.0 * fi), EP_WISP_PRESENCE);
            float shape = (1.0 - smoothstep(0.1, 0.5, abs(f.y))) * (1.0 - smoothstep(0.2, 0.5, abs(f.x)));
            wisps = max(wisps, present * shape / (1.0 + fi));
        }
        float zone = smoothstep(EP_WISP_LOW, EP_WISP_LOW + 0.1, h);
        zone = zone * (1.0 - smoothstep(EP_WISP_HIGH - 0.1, EP_WISP_HIGH, h));
        vec3 backdrop = mix(gradient, EP_CLOUD_SHADE, EP_WISP_STRENGTH * wisps * zone);
        vec3 n = normalize(v_aux + vec3(0.0, 0.0, 0.000001));
        float sun = max(dot(n, EP_LIGHT), 0.0);
        float diffuse = EP_AMBIENT + (1.0 - EP_AMBIENT) * sun;
        vec3 lit = v_base * diffuse;
        float wet = clamp(local, 0.0, 1.0);
        vec3 topRgb = mix(EP_VIOLET_SHADOW, EP_VERMILION, value) * diffuse + EP_WATER * EP_WET_GLOSS * wet * sun;
        float bandIndex = floor(max(v_pos.z - EP_Z_BASE, 0.0) / EP_BAND_DEPTH);
        vec3 strataRgb = mix(EP_VERMILION, EP_VERMILION_DEEP, mod(bandIndex, 2.0));
        strataRgb = mix(strataRgb, EP_VIOLET_SHADOW, EP_STRATA_SHADOW * (1.0 - value));
        strataRgb = mix(EP_VIOLET_SHADOW, strataRgb, diffuse);
        vec2 p = v_aux.xy;
        float r = length(p);
        float edge = max(abs(p.x), abs(p.y));
        float squareCover = cover(1.0 - edge);
        float discCover = cover(1.0 - r);
        float ringCover = cover(EP_RING_HALF - abs(r - (1.0 - EP_RING_HALF)));
        float frame = squareCover * (1.0 - cover(1.0 - EP_OUTLINE - edge));
        float turn = fract(atan(p.y, p.x + 0.00001) / EP_TAU * EP_OUTLINE_DASHES);
        float dash = cover(EP_DASH_DUTY * 0.5 - abs(turn - 0.5));
        float dots = 0.0;
        for (int k = 0; k < 2; k++) {
            float fk = float(k);
            vec2 s = p * EP_STIPPLE_DENSITY + vec2(0.5 * fk, 0.37 * fk);
            vec2 sc = floor(s);
            vec2 sf = fract(s) - 0.5;
            vec2 jitter = (vec2(hash(sc + 5.0 + fk), hash(sc + 9.0 + fk)) - 0.5) * 0.4;
            float filled = step(hash(sc + 3.0 * fk), value);
            float dot1 = 1.0 - smoothstep(EP_STIPPLE_RADIUS * 0.6, EP_STIPPLE_RADIUS, length(sf - jitter));
            dots = max(dots, filled * dot1);
        }
        float sedimentCover = squareCover * clamp(EP_SEDIMENT_TINT * value + dots, 0.0, 1.0);
        float hatchLine = abs(fract((p.x + p.y) / EP_HATCH_PERIOD) - 0.5);
        float hatch = smoothstep(0.5 - EP_HATCH_HALF - 0.04, 0.5 - EP_HATCH_HALF, hatchLine);
        float basinCover = squareCover * max(EP_BASIN_FILL, hatch);
        vec3 basinRgb = mix(v_base * 0.55, mix(v_base, EP_GLOW, 0.15), hatch);
        float outlineCover = max(frame * dash, value * EP_CANYON_FILL * squareCover);
        float ghostCover = frame * dash * EP_GHOST_ALPHA;
        float chevronCover = cover(0.25 - abs(p.y + abs(p.x) - 0.4)) * cover(0.9 - abs(p.x));
        float run = fract(local - clock * EP_DASH_RATE);
        float streakDash = cover(EP_DASH_DUTY * 0.5 - abs(run - 0.5));
        float brightness = EP_STREAK_FLOOR + EP_STREAK_SWING * value + EP_WON_LIFT * won;
        vec3 streakRgb = v_base * brightness * mix(EP_STREAK_GAP, 1.0, streakDash);
        streakRgb = streakRgb + EP_GLOW * 0.2 * streakDash * value;
        float streakCover = cover(1.0 - abs(p.x)) * mix(EP_STREAK_GAP_ALPHA, 1.0, streakDash);
        float ripple = 0.85 + 0.15 * sin(EP_TAU * (r * EP_POOL_RINGS - clock * EP_POOL_RATE));
        vec3 poolRgb = v_base * ripple + EP_WATER * 0.2 * (1.0 - clamp(r, 0.0, 1.0));
        float poolCover = mix(discCover, ringCover, broken);
        float drop = fract(local * EP_RAIN_DROPS - clock * EP_RAIN_RATE + value);
        float fallen = smoothstep(0.6, 1.0, drop);
        float rainCover = cover(1.0 - abs(p.x)) * (EP_RAIN_TRAIL + (1.0 - EP_RAIN_TRAIL) * fallen);
        float notch = min(min(0.5 * (1.0 - p.y) - abs(p.x), 1.0 + p.y), 1.0 - p.y);
        float notchCover = cover(notch);
        vec3 outletRgb = mix(v_base, EP_GLOW, 0.2 * (1.0 - p.y) * 0.5 + EP_WON_LIFT * won);
        float facing = clamp(n.z, 0.0, 1.0);
        vec3 cloudRgb = mix(EP_CLOUD_SHADE, v_base, 0.5 + 0.5 * n.z) * (0.85 + 0.15 * sun);
        float cloudCover = EP_CLOUD_ALPHA * (0.5 + 0.5 * smoothstep(0.0, 0.6, facing));
        float weatherCover = EP_WEATHER_ALPHA * (1.0 - smoothstep(0.2, 1.0, length(p * vec2(1.0, 2.5))));
        vec3 rgb = v_base;
        rgb = mix(rgb, backdrop, sky);
        rgb = mix(rgb, topRgb, isTop);
        rgb = mix(rgb, strataRgb, strata);
        rgb = mix(rgb, lit, isCrest);
        rgb = mix(rgb, basinRgb, isBasin);
        rgb = mix(rgb, streakRgb, streak);
        rgb = mix(rgb, poolRgb, isPool);
        rgb = mix(rgb, outletRgb, isOutlet);
        rgb = mix(rgb, cloudRgb, isCloud);
        float coverage = sky + isTop + strata + isCrest;
        coverage = coverage + squareCover * square + sedimentCover * isSediment + basinCover * isBasin;
        coverage = coverage + outlineCover * isOutline + ghostCover * isGhost + chevronCover * isChevron;
        coverage = coverage + frame * isGuard + streakCover * streak + poolCover * isPool;
        coverage = coverage + rainCover * isRain + notchCover * isOutlet + cloudCover * isCloud;
        coverage = coverage + weatherCover * isWeather + discCover * disc + ringCover * ring;
        float alpha = clamp(coverage, 0.0, 1.0);
        rgb = clamp(rgb, 0.0, 1.0);
        color = vec4(rgb * alpha, alpha);
    }
    """

    /// The glow vertex shader. Uniform: `u_mvp`. Passes the colour (`a_normal`; zero means the outlet colour), the glow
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

    /// The glow fragment shader. Uniforms: `u_glowGain`, `u_glowLimit`, `u_won`. Gain ``glowGain(gain:limit:)``
    /// (the gain capped by the limit, so Reduce Flashing lowers it), a won level raising every factor to 1, a white-hot
    /// centre fading to the rim; premultiplied RGBA in 0 … 1, drawn with additive blending. Nothing flashes: the glow
    /// has no time input.
    public static let glowFragment: String = """
    #version 300 es
    precision highp float;
    in vec3 v_colour;
    in float v_factor;
    in float v_radius;
    uniform float u_glowGain;
    uniform float u_glowLimit;
    uniform float u_won;
    out vec4 color;
    \(paletteBlock(["outlet", "glow"]))
    const float EP_GLOW_WEIGHT = \(decimals(glowWeight));
    const float EP_GLOW_CORE = \(decimals(glowCore));
    const float EP_MAX_GAIN = \(decimals(maxGlowGain));
    void main() {
        float gain = min(clamp(u_glowGain, 0.0, EP_MAX_GAIN), clamp(u_glowLimit, 0.0, EP_MAX_GAIN));
        float won = clamp(u_won, 0.0, 1.0);
        vec3 rgb = mix(EP_OUTLET, v_colour, step(0.0001, v_colour.r + v_colour.g + v_colour.b));
        float factor = mix(clamp(v_factor, 0.0, 1.0), 1.0, won);
        float r = 1.0 - clamp(v_radius, 0.0, 1.0);
        float fade = r * r;
        rgb = mix(rgb, EP_GLOW, EP_GLOW_CORE * fade);
        float alpha = clamp(EP_GLOW_WEIGHT * gain * factor * fade, 0.0, 1.0);
        rgb = clamp(rgb, 0.0, 1.0);
        color = vec4(rgb * alpha, alpha);
    }
    """
}
