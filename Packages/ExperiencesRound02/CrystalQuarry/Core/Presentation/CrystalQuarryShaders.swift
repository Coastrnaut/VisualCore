// CrystalQuarryShaders — feature 533 (R02-G24-03) T-R02G2403-004 (FR-R02G2403-001, 002, 007, 010; clarifications
// Q1–Q3; research R6–R8, R15; data-model.md; contracts/api.md; plan.md "Shader limits"). The two GLSL ES 3.00
// programs of Crystal Quarry held as source text (data: the core issues no GL call), with the names of every uniform
// they declare and the vec4 slots they use, their vertex attributes (the three `ShaderMeshRenderer` streams), the 30
// material codes the geometry writes into `a_uv.x`, the constants the sources are built from and the CPU twins of the
// encoding, the backdrop gradient, the fracture zigzag, the seam brightness, the won blaze and the glow gain.
// Presentation only: no rule is ever evaluated on these values, and nothing drawn is consulted by the rules. Lives in
// `Core/Presentation/`, outside the kernel's source scans (research R2). Modelled on `ErosionPainterShaders`
// (feature 523, as recorded at R02-G23-03).
//
// Board program: the backdrop (a still vertical gradient from quarry low at the bottom to quarry high at the top, the
// same at every tier); the quarry floor and its edge, lit by the key light; the black slate faces and bevels — slate
// mixed toward slate deep by the chunk's fixed hash (0 … 0.3, the value), fine strata lines every 0.08·s from the
// face's plane coordinate (two hashed strata layers in a constant-bounded loop) and an obsidian sheen, a Blinn
// highlight from the constant key light (−0.4, −0.6, 0.7) seen from the fixed eye, which the bevels catch; bedrock with
// diagonal hatching every 0.12·s; the chunk-edge lines; the fracture lines cut as a zigzag (amplitude 0.06·s, period
// 0.25·s, a fixed triangle wave whose phase is zero at each unit edge's ends and midpoint) from straight quads
// (research R6), the predicted ones at 60 % brightness; the parting grooves carrying the seam glow; the seam ribbons,
// dimmed to 35 % and dotted while buried, solid and full when exposed, strongest near a fracture, with the
// molten-rose core of a critical seam; the six-pointed emerald target stars (filled when exposed, hollow when buried)
// and their emerald-deep facets; the molten-rose critical discs inside their rings; the small plain-gem discs; the
// dashed plane lines (the selected one solid); the lift outlines (dashed before the commit, solid after); the
// twinkling sparkle (two arm pairs in a constant-bounded loop) and drifting dust; the gauge plate, energy segments,
// ticks, pips (filled or hollow) and actions bars (lit or unlit). After a won commit (`u_won`) the exposed gems and
// seams blaze toward glow #FFF1E0 by at most 0.5, so every gem keeps its hue. A broken element (the failure names it)
// is drawn in the broken colour #C34CFF with its own shape. Every movement is the presentation time times `u_motion`,
// so Reduce Motion (0) stills the dashes, the sparkle and the dust. Glow program: additive soft shells whose gain
// `u_glowGain` is capped by `u_glowLimit` (Reduce Flashing); no flash is drawn. No texture sampler, no `discard`, only
// constant-bounded loops, at most 16 vec4 uniform slots per program (board 7, glow 7), no random or time-of-day source
// (every scatter is a fixed hash).
import Foundation

/// The material code a board-program vertex carries in `a_uv.x` (FR-R02G2403-001, 002; clarification Q5; research
/// R7), one per kind of element the geometry draws, contiguous from 0 to 29 (data-model.md's material table).
///
/// Encoding: `a_uv.x` = code + ``CrystalQuarryShaders/valueScale`` (0.25) · value + ``CrystalQuarryShaders/
/// brokenOffset`` (0.5) when broken, where value is a fraction 0 … 1. Valued materials: a slate face's or bevel's
/// chunk hash (0 … 0.3, the share mixed toward slate deep), a seam's or seam core's exposure (0 buried: dotted, 35 %;
/// 1 exposed: solid, full), a gem's exposure (a target star filled at 1, hollow at 0; the blaze after a win scales by
/// it), a lift outline's solidity (1 after the commit: solid; 0 before: dashed), a sparkle's or dust mote's phase and
/// an energy segment's fill. `a_uv.y`: the backdrop's height 0 … 1; a slate face's or bevel's strata coordinate and a
/// bedrock face's hatching coordinate (both in units of s: world z / s on front and side faces, the depth / s on top
/// faces; bedrock (x + z) / s); a fracture's coordinate along its unit edge in units of s (0 … 1); a seam's, plane
/// line's or lift outline's length coordinate in units of s; otherwise 0. Streams: the solids (floor, floor edge,
/// slate, bevel, bedrock) carry their unit normal in `a_normal`; every flat (quad) carries its quad-local coordinate
/// −1 … 1 in `a_normal.xy` (x across a line or ribbon) and is cut out by signed distance in the fragment shader; a seam
/// ribbon carries its fracture proximity 0 … 1 in `a_normal.z` (1 on a fracture line, 0 from 0.15·s away); the backdrop
/// carries its plane offsets in `a_normal.xy`. The collapse cross is the lift-outline code broken (two crossing
/// ribbons).
///
/// Internal to the shaders; the lead reconciles it with the geometry's `CrystalQuarryMaterial` (same raw values, case
/// names and valued flags; pinned by `theShaderAndGeometryMaterialTablesAgree`).
enum CrystalQuarryShaderMaterial: Int, Sendable, CaseIterable, Hashable {
    /// The backdrop quad (opaque): the still gradient quarry low … quarry high.
    case backdrop = 0
    /// The quarry floor plate (solid, lit), floor colour.
    case floor = 1
    /// The quarry floor's sides and rim (solid, lit), floor edge colour.
    case floorEdge = 2
    /// A slate face of a piece (solid, lit; value: chunk hash 0 … 0.3; `a_uv.y`: strata coordinate), strata and sheen.
    case slate = 3
    /// A bevel segment of a piece (solid, lit; value: chunk hash; `a_uv.y`: strata coordinate), catches the sheen.
    case bevel = 4
    /// A bedrock face (solid, lit; `a_uv.y`: hatching coordinate), diagonal hatching every 0.12·s.
    case bedrock = 5
    /// A chunk-edge line (quad line), chunk edge colour.
    case chunkEdge = 6
    /// A fracture line (straight quad, zigzag cut by the shader; `a_uv.y`: along the edge), fracture colour.
    case fracture = 7
    /// A predicted fracture line while playing (as ``fracture`` at 60 % brightness).
    case fractureGhost = 8
    /// A parting groove's floor after a commit (quad, brightest along its middle), seam colour.
    case groove = 9
    /// A seam ribbon (quad ribbon; value: exposure; `a_normal.z`: fracture proximity), seam colour.
    case seam = 10
    /// A critical seam's core line (quad ribbon; value: exposure), molten rose.
    case seamCore = 11
    /// A target gem (quad, six-pointed star; value: exposure, filled at 1, hollow at 0), emerald with facets.
    case target = 12
    /// A target gem's inner facet table (quad, hexagon; value: exposure), emerald deep.
    case targetFacet = 13
    /// A critical gem's disc (quad, disc; value: exposure), molten rose.
    case criticalDisc = 14
    /// A critical gem's ring (quad, ring from 0.8 to 1 of its radius; value: exposure), molten rose.
    case criticalRing = 15
    /// A plain gem (quad, small disc; value: exposure), plain gem colour.
    case plainGem = 16
    /// A plane line (quad line, moving dashes), plane line colour.
    case planeLine = 17
    /// The selected plane line (quad line, solid), selected plane colour.
    case selectedPlane = 18
    /// A lifted piece's outline segment (quad line; value 1: solid after the commit, 0: dashed), lift outline colour.
    case liftOutline = 19
    /// A sparkle point (quad, twinkling four-armed star; value: phase), glow colour.
    case sparkle = 20
    /// A dust mote (quad, soft mote drifting with time; value: phase), obsidian sheen colour.
    case dust = 21
    /// The gauge plate (quad, square), gauge plate colour.
    case gaugePlate = 22
    /// The energy spent segment (quad, square; value: fill), energy spent colour.
    case energySpent = 23
    /// The energy left segment (quad, square; value: fill), energy left colour.
    case energyLeft = 24
    /// An energy tick (quad, square), tick colour.
    case tick = 25
    /// A filled pip (quad, disc), pip colour.
    case pipFilled = 26
    /// A hollow pip (quad, ring), pip colour.
    case pipHollow = 27
    /// An action left (quad, square), actions lit colour.
    case actionsLit = 28
    /// An action spent (quad, square), actions unlit colour.
    case actionsUnlit = 29

    /// The code as the stream carries it.
    var code: Float { Float(rawValue) }

    /// Whether the material carries a value fraction in `a_uv.x`.
    var isValued: Bool {
        switch self {
        case .slate, .bevel, .seam, .seamCore, .target, .targetFacet, .criticalDisc, .criticalRing, .plainGem,
             .liftOutline, .sparkle, .dust, .energySpent, .energyLeft: return true
        default: return false
        }
    }

    /// The camel-case palette colour the board vertex shader selects for this material.
    var paletteName: String {
        switch self {
        case .backdrop: return "quarryLow"
        case .floor: return "floor"
        case .floorEdge: return "floorEdge"
        case .slate, .bevel: return "slate"
        case .bedrock: return "bedrock"
        case .chunkEdge: return "chunkEdge"
        case .fracture, .fractureGhost: return "fracture"
        case .groove, .seam: return "seam"
        case .seamCore, .criticalDisc, .criticalRing: return "moltenRose"
        case .target: return "emerald"
        case .targetFacet: return "emeraldDeep"
        case .plainGem: return "plainGem"
        case .planeLine: return "planeLine"
        case .selectedPlane: return "selectedPlane"
        case .liftOutline: return "liftOutline"
        case .sparkle: return "glow"
        case .dust: return "obsidianSheen"
        case .gaugePlate: return "gaugePlate"
        case .energySpent: return "energySpent"
        case .energyLeft: return "energyLeft"
        case .tick: return "tick"
        case .pipFilled, .pipHollow: return "pip"
        case .actionsLit: return "actionsLit"
        case .actionsUnlit: return "actionsUnlit"
        }
    }

    /// The GLSL palette constant the board vertex shader selects for this material.
    var paletteConstant: String { CrystalQuarryShaders.constantName(paletteName) }
}

/// The GLSL ES 3.00 sources of Crystal Quarry's board and glow programs, their uniform and attribute names, the vec4
/// uniform slots they use and the constants they are built from (FR-R02G2403-001, 002, 007).
public enum CrystalQuarryShaders {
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
    /// `float`: 1 normally, 0 under Reduce Motion (board vertex stage; multiplies the time, so the dashes, the sparkle
    /// and the dust stop).
    public static let motionUniform: String = "u_motion"
    /// `float`: the won light 0 … 1 (board vertex stage: the blaze of the exposed gems and seams, at most
    /// ``blazeMax`` of it; the scene passes ``wonLight(won:limit:)`` so Reduce Flashing caps the blaze; glow fragment
    /// stage: raises every factor toward 1).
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

    /// The most vec4 uniform slots one program may use (spec clarification Q4; plan.md "Shader limits").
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
    /// `CrystalQuarryPalette` in its declaration order (27 entries).
    public static let paletteConstants: [(name: String, colour: SIMD3<Double>)] = {
        var result: [(name: String, colour: SIMD3<Double>)] = []
        for entry in CrystalQuarryPalette.all {
            result.append((name: constantName(entry.name),
                           colour: SIMD3<Double>(entry.colour.x, entry.colour.y, entry.colour.z)))
        }
        return result
    }()

    /// The GLSL constant name of palette colour `name`: `CQ_` plus `name` in upper snake case (obsidianSheen:
    /// `CQ_OBSIDIAN_SHEEN`).
    public static func constantName(_ name: String) -> String {
        var result: String = "CQ_"
        for c in name {
            if c.isUppercase { result.append("_") }
            result.append(contentsOf: c.uppercased())
        }
        return result
    }

    /// The highest material code (the unlit actions bar).
    public static let maxMaterial: Int = CrystalQuarryShaderMaterial.actionsUnlit.rawValue
    /// The share of `a_uv.x` above the code a value 0 … 1 occupies.
    public static let valueScale: Double = 0.25
    /// The offset added to `a_uv.x` for a broken element.
    public static let brokenOffset: Double = 0.5
    /// The period the presentation time wraps at, in seconds (every rate below completes whole cycles in it).
    public static let timeWrap: Double = 600
    /// The key light (unit length; normalize(−0.4, −0.6, 0.7), clarification Q2; plan.md): from the upper left in
    /// front of the slab, so the front faces, the tops and the bevels between them are lit.
    public static let lightDirection: SIMD3<Double> = {
        let v: SIMD3<Double> = SIMD3<Double>(-0.4, -0.6, 0.7)
        return v / (v * v).sum().squareRoot()
    }()
    /// The fixed eye the obsidian sheen is seen from (clarification Q1's camera, research R10).
    public static let eye: SIMD3<Double> = SIMD3<Double>(0, -3.2, 1.6)
    /// The share of a lit solid's colour it keeps facing away from the key light.
    public static let ambient: Double = 0.7
    /// The share added at full facing toward the key light (a front face, facing 0.6, keeps about its palette colour).
    public static let diffuse: Double = 0.5
    /// The Blinn exponent of the obsidian sheen.
    public static let sheenPower: Double = 32
    /// The strength of the obsidian sheen (times the obsidian sheen colour).
    public static let sheenStrength: Double = 0.6
    /// The largest chunk hash the geometry writes as a slate value (clarification Q2: 0 … 0.3).
    public static let chunkHashMax: Double = 0.3
    /// The strata period in units of s (clarification Q2: fine strata lines every 0.08·s).
    public static let strataPeriod: Double = 0.08
    /// The half width of a strata line, as a share of its period.
    public static let strataLine: Double = 0.1
    /// The share a strata line mixes toward the chunk-edge colour.
    public static let strataStrength: Double = 0.35
    /// The bedrock hatching period along (x + z) / s: lines 0.12·s apart at 45° (clarification Q1), so 0.12 · √2.
    public static let hatchPeriod: Double = 0.12 * 2.0.squareRoot()
    /// The half width of a hatching line, as a share of the period.
    public static let hatchHalf: Double = 0.15
    /// The share a hatching line mixes toward the obsidian sheen colour.
    public static let hatchStrength: Double = 0.45
    /// The half width of a fracture's straight quad, in units of s (research R6: the quad is 0.15·s wide).
    public static let fractureHalf: Double = 0.075
    /// The zigzag amplitude, in units of s (clarification Q1).
    public static let zigzagAmplitude: Double = 0.06
    /// The zigzag period, in units of s (clarification Q1; four periods per unit edge).
    public static let zigzagPeriod: Double = 0.25
    /// The half width of the drawn zigzag line, in units of s.
    public static let fractureLine: Double = 0.012
    /// The factor turning the vertical distance to the zigzag into a perpendicular one: 1 / √(1 + (4A / P)²).
    public static var zigzagSlant: Double {
        let slope: Double = 4 * zigzagAmplitude / zigzagPeriod
        return 1 / (1 + slope * slope).squareRoot()
    }
    /// The brightness of a predicted fracture line while playing (clarification Q1: 60 %).
    public static let ghostBrightness: Double = 0.6
    /// The brightness of a buried seam (clarification Q2: dimmed to 35 %).
    public static let seamBuried: Double = 0.35
    /// The extra brightness of a seam on a fracture line (falling to 0 at 0.15·s; "seams emerge through fractures").
    public static let seamEmerge: Double = 0.35
    /// The dot period of a buried seam, in units of s.
    public static let seamDotPeriod: Double = 0.1
    /// The duty of a dot or a dash.
    public static let dashDuty: Double = 0.55
    /// The dash period of a plane line or a lift outline, in units of s.
    public static let dashPeriod: Double = 0.1
    /// The dash rate, periods per second along the line.
    public static let dashRate: Double = 0.5
    /// The inner hexagon parameter of the six-pointed star in quad-local units (its points reach twice it: 1).
    public static let starInner: Double = 0.5
    /// The width of a hollow star's outline, in quad-local units.
    public static let starOutline: Double = 0.2
    /// The share a star's alternate facets mix toward emerald deep.
    public static let facetShade: Double = 0.3
    /// The inner radius of a critical gem's ring as a share of its outer radius (clarification Q2: 0.24 / 0.3).
    public static let ringInner: Double = 0.8
    /// The half width of a hollow pip's ring band, in quad-local units.
    public static let ringHalf: Double = 0.16
    /// The half width of a sparkle arm, in quad-local units.
    public static let sparkleArm: Double = 0.12
    /// The sparkle twinkle rate, cycles per second.
    public static let sparkleRate: Double = 0.5
    /// The extra sparkle a won level gives.
    public static let wonSparkle: Double = 0.3
    /// The dust mote drift, world units.
    public static let dustDrift: Double = 0.02
    /// The dust drift rate, cycles per second.
    public static let dustRate: Double = 0.05
    /// The alpha of a dust mote at its centre.
    public static let dustAlpha: Double = 0.5
    /// The feather of every signed-distance edge, in quad-local units.
    public static let markFeather: Double = 0.06
    /// The most a won blaze mixes an exposed gem or seam toward glow (research R8: at most 0.5).
    public static let blazeMax: Double = 0.5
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
    static func encode(_ material: CrystalQuarryShaderMaterial, value: Double = 0, broken: Bool = false) -> Double {
        let v: Double = material.isValued && value.isFinite ? min(max(value, 0), 1) : 0
        return Double(material.rawValue) + valueScale * v + (broken ? brokenOffset : 0)
    }

    /// What the board vertex shader decodes from `a_uv.x` value `x`: the code ⌊x + 0.001⌋ clamped to
    /// 0 … ``maxMaterial``; broken when the rest is at least ``brokenOffset`` − 0.125; the value (rest − offset) /
    /// ``valueScale`` clamped to 0 … 1. Non-finite or negative counts as the backdrop, value 0, not broken.
    static func decode(_ x: Double) -> (material: CrystalQuarryShaderMaterial, value: Double, broken: Bool) {
        let raw: Double = x.isFinite ? max(x, 0) : 0
        let code: Double = min(max((raw + 0.001).rounded(.down), 0), Double(maxMaterial))
        let rest: Double = min(max(raw - code, 0), 1)
        let broken: Bool = rest >= brokenOffset - 0.125
        let value: Double = min(max((rest - (broken ? brokenOffset : 0)) / valueScale, 0), 1)
        let material: CrystalQuarryShaderMaterial = CrystalQuarryShaderMaterial(rawValue: Int(code)) ?? .backdrop
        return (material: material, value: value, broken: broken)
    }

    /// The glow gain the glow fragment shader applies: `gain` capped by `limit`, both clamped to 0 … ``maxGlowGain``
    /// (non-finite counts as 0).
    public static func glowGain(gain: Double, limit: Double) -> Double {
        let g: Double = gain.isFinite ? min(max(gain, 0), maxGlowGain) : 0
        let l: Double = limit.isFinite ? min(max(limit, 0), maxGlowGain) : 0
        return min(g, l)
    }

    /// The `u_won` the scene passes to the board program: 0 unless `won`, else `limit` clamped to 0 … 1 (non-finite
    /// counts as 0), so Reduce Flashing's lowered limit caps the gems' blaze as it caps the glow.
    public static func wonLight(won: Bool, limit: Double) -> Double {
        guard won, limit.isFinite else { return 0 }
        return min(max(limit, 0), 1)
    }

    /// The backdrop's colour at `height` 0 … 1 (clamped; non-finite counts as 0): quarry low at the bottom mixed to
    /// quarry high at the top, as the board fragment shader computes it (the same at every tier).
    public static func backdropColour(height: Double) -> SIMD3<Double> {
        let h: Double = height.isFinite ? min(max(height, 0), 1) : 0
        let low: SIMD3<Double> = SIMD3<Double>(CrystalQuarryPalette.quarryLow.x, CrystalQuarryPalette.quarryLow.y,
                                               CrystalQuarryPalette.quarryLow.z)
        let high: SIMD3<Double> = SIMD3<Double>(CrystalQuarryPalette.quarryHigh.x, CrystalQuarryPalette.quarryHigh.y,
                                                CrystalQuarryPalette.quarryHigh.z)
        return low + (high - low) * h
    }

    /// The zigzag's offset across a fracture edge, in units of s, at `along` units of s from the edge's start
    /// (non-finite counts as 0): ``zigzagAmplitude`` times the triangle wave 1 − 4 · |fract(along / P + 0.25) − 0.5|,
    /// zero at the edge's ends and midpoint (research R6), as the board fragment shader cuts it.
    public static func zigzagOffset(along: Double) -> Double {
        let u: Double = along.isFinite ? along : 0
        let w: Double = u / zigzagPeriod + 0.25
        let f: Double = w - w.rounded(.down)
        return zigzagAmplitude * (1 - 4 * abs(f - 0.5))
    }

    /// The brightness factor of a seam of `exposure` 0 … 1 at fracture `proximity` 0 … 1 (both clamped, non-finite
    /// counts as 0): (``seamBuried`` + (1 − ``seamBuried``) · exposure) · (1 + ``seamEmerge`` · proximity).
    public static func seamBrightness(exposure: Double, proximity: Double) -> Double {
        let e: Double = exposure.isFinite ? min(max(exposure, 0), 1) : 0
        let p: Double = proximity.isFinite ? min(max(proximity, 0), 1) : 0
        return (seamBuried + (1 - seamBuried) * e) * (1 + seamEmerge * p)
    }

    /// `colour` blazed toward glow for a won light `won` 0 … 1 and an `exposure` 0 … 1 (both clamped, non-finite
    /// counts as 0): mixed by ``blazeMax`` · won · exposure, so a gem keeps its hue (research R8).
    public static func blazed(_ colour: SIMD3<Double>, won: Double, exposure: Double) -> SIMD3<Double> {
        let w: Double = won.isFinite ? min(max(won, 0), 1) : 0
        let e: Double = exposure.isFinite ? min(max(exposure, 0), 1) : 0
        let glow: SIMD3<Double> = SIMD3<Double>(CrystalQuarryPalette.glow.x, CrystalQuarryPalette.glow.y,
                                                CrystalQuarryPalette.glow.z)
        return colour + (glow - colour) * (blazeMax * w * e)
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
        for entry in CrystalQuarryPalette.all where names == nil || names?.contains(entry.name) == true {
            let colour: SIMD3<Double> = SIMD3<Double>(entry.colour.x, entry.colour.y, entry.colour.z)
            lines.append("const vec3 \(constantName(entry.name)) = \(vec3Literal(colour));")
        }
        return lines.joined(separator: "\n")
    }

    /// The `base = mix(base, <constant>, isCode(m, <code>));` lines of every material but the backdrop, in code order.
    static func selectionBlock() -> String {
        var lines: [String] = []
        for material in CrystalQuarryShaderMaterial.allCases where material != .backdrop {
            let code: String = decimals(Double(material.rawValue))
            lines.append("base = mix(base, \(material.paletteConstant), isCode(m, \(code)));")
        }
        return lines.joined(separator: "\n")
    }

    /// The palette colours the board fragment shader declares.
    static let fragmentColours: [String] = [
        "quarryLow", "quarryHigh", "slateDeep", "obsidianSheen", "chunkEdge", "emerald", "emeraldDeep", "glow",
    ]

    /// The board vertex shader. Uniforms: `u_mvp`, `u_time`, `u_motion`, `u_won`. Decodes the material, the broken
    /// mark and the value from `a_uv.x` (``decode(_:)``), wraps the time and multiplies it by the motion (so Reduce
    /// Motion stops every movement), drifts the dust motes on their loops, selects the base colour (broken: the broken
    /// colour) and passes the normal or quad-local coordinate, the world position, the material, the value, `a_uv.y`,
    /// the moving clock, the won light and the broken mark.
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
    const float CQ_MAX_MATERIAL = \(decimals(Double(maxMaterial)));
    const float CQ_VALUE_SCALE = \(decimals(valueScale));
    const float CQ_BROKEN_OFFSET = \(decimals(brokenOffset));
    const float CQ_TIME_WRAP = \(decimals(timeWrap));
    const float CQ_DUST_DRIFT = \(decimals(dustDrift));
    const float CQ_DUST_RATE = \(decimals(dustRate));
    const float CQ_TAU = 6.283185;
    float isCode(float m, float code) {
        return 1.0 - step(0.5, abs(m - code));
    }
    void main() {
        float raw = max(a_uv.x, 0.0);
        float m = clamp(floor(raw + 0.001), 0.0, CQ_MAX_MATERIAL);
        float rest = clamp(raw - m, 0.0, 1.0);
        float broken = step(CQ_BROKEN_OFFSET - 0.125, rest);
        float value = clamp((rest - CQ_BROKEN_OFFSET * broken) / CQ_VALUE_SCALE, 0.0, 1.0);
        float clock = mod(max(u_time, 0.0), CQ_TIME_WRAP) * clamp(u_motion, 0.0, 1.0);
        float isDust = isCode(m, 21.0);
        float loop = CQ_TAU * (value + clock * CQ_DUST_RATE);
        vec3 p = a_position;
        p.xz = p.xz + isDust * CQ_DUST_DRIFT * vec2(sin(loop), 0.5 * (cos(loop) - 1.0));
        vec3 base = CQ_QUARRY_LOW;
        \(selectionBlock())
        base = mix(base, CQ_BROKEN, broken);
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

    /// The board fragment shader (no uniforms). The still backdrop gradient, the lit solids (floor; slate and bevels
    /// with the chunk hash, the strata lines from a two-layer constant loop and the obsidian Blinn sheen; hatched
    /// bedrock), and the signed-distance flats (lines, the zigzag fractures and their ghosts, grooves, seam ribbons and
    /// cores, stars, facets, discs, rings, dashed or solid planes and outlines, sparkle from a two-arm-pair constant
    /// loop, dust motes, squares). Every material code selects exactly one coverage rule. Premultiplied output.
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
    const vec3 CQ_LIGHT = \(vec3Literal(lightDirection));
    const vec3 CQ_EYE = \(vec3Literal(eye));
    const float CQ_TAU = 6.283185;
    const float CQ_AMBIENT = \(decimals(ambient));
    const float CQ_DIFFUSE = \(decimals(diffuse));
    const float CQ_SHEEN_POWER = \(decimals(sheenPower));
    const float CQ_SHEEN = \(decimals(sheenStrength));
    const float CQ_STRATA_PERIOD = \(decimals(strataPeriod));
    const float CQ_STRATA_LINE = \(decimals(strataLine));
    const float CQ_STRATA_STRENGTH = \(decimals(strataStrength));
    const float CQ_HATCH_PERIOD = \(decimals(hatchPeriod));
    const float CQ_HATCH_HALF = \(decimals(hatchHalf));
    const float CQ_HATCH_STRENGTH = \(decimals(hatchStrength));
    const float CQ_FRACTURE_HALF = \(decimals(fractureHalf));
    const float CQ_ZIGZAG_AMPLITUDE = \(decimals(zigzagAmplitude));
    const float CQ_ZIGZAG_PERIOD = \(decimals(zigzagPeriod));
    const float CQ_ZIGZAG_SLANT = \(decimals(zigzagSlant));
    const float CQ_FRACTURE_LINE = \(decimals(fractureLine));
    const float CQ_GHOST_BRIGHTNESS = \(decimals(ghostBrightness));
    const float CQ_SEAM_BURIED = \(decimals(seamBuried));
    const float CQ_SEAM_EMERGE = \(decimals(seamEmerge));
    const float CQ_SEAM_DOT_PERIOD = \(decimals(seamDotPeriod));
    const float CQ_DASH_DUTY = \(decimals(dashDuty));
    const float CQ_DASH_PERIOD = \(decimals(dashPeriod));
    const float CQ_DASH_RATE = \(decimals(dashRate));
    const float CQ_STAR_INNER = \(decimals(starInner));
    const float CQ_STAR_OUTLINE = \(decimals(starOutline));
    const float CQ_FACET_SHADE = \(decimals(facetShade));
    const float CQ_RING_INNER = \(decimals(ringInner));
    const float CQ_RING_HALF = \(decimals(ringHalf));
    const float CQ_SPARKLE_ARM = \(decimals(sparkleArm));
    const float CQ_SPARKLE_RATE = \(decimals(sparkleRate));
    const float CQ_WON_SPARKLE = \(decimals(wonSparkle));
    const float CQ_DUST_ALPHA = \(decimals(dustAlpha));
    const float CQ_MARK_FEATHER = \(decimals(markFeather));
    const float CQ_BLAZE = \(decimals(blazeMax));
    float isCode(float m, float code) {
        return 1.0 - step(0.5, abs(m - code));
    }
    float cover(float dist) {
        return smoothstep(-CQ_MARK_FEATHER, CQ_MARK_FEATHER, dist);
    }
    float hash(vec2 c) {
        return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
    }
    float hexagram(vec2 p, float r) {
        vec2 k1 = vec2(-0.5, 0.8660254);
        vec2 k2 = vec2(0.8660254, -0.5);
        vec2 q = abs(p);
        q = q - 2.0 * min(dot(k1, q), 0.0) * k1;
        q = q - 2.0 * min(dot(k2, q), 0.0) * k2;
        q = q - vec2(clamp(q.x, r * 0.5773503, r * 1.7320508), r);
        return length(q) * sign(q.y);
    }
    void main() {
        float m = floor(v_material + 0.5);
        float value = clamp(v_value, 0.0, 1.0);
        float clock = max(v_clock, 0.0);
        float won = clamp(v_won, 0.0, 1.0);
        float broken = clamp(v_broken, 0.0, 1.0);
        float local = v_local;
        float sky = isCode(m, 0.0);
        float plain = isCode(m, 1.0) + isCode(m, 2.0);
        float stone = isCode(m, 3.0) + isCode(m, 4.0);
        float isBedrock = isCode(m, 5.0);
        float edgeLine = isCode(m, 6.0);
        float zig = isCode(m, 7.0) + isCode(m, 8.0);
        float ghost = isCode(m, 8.0);
        float isGroove = isCode(m, 9.0);
        float ribbon = isCode(m, 10.0) + isCode(m, 11.0);
        float isTarget = isCode(m, 12.0);
        float isFacet = isCode(m, 13.0);
        float disc = isCode(m, 14.0) + isCode(m, 16.0) + isCode(m, 26.0);
        float isRing = isCode(m, 15.0);
        float dashed = isCode(m, 17.0);
        float solidLine = isCode(m, 18.0);
        float isOutline = isCode(m, 19.0);
        float isSparkle = isCode(m, 20.0);
        float isDust = isCode(m, 21.0);
        float square = isCode(m, 22.0) + isCode(m, 23.0) + isCode(m, 24.0) + isCode(m, 25.0);
        square = square + isCode(m, 28.0) + isCode(m, 29.0);
        float hollow = isCode(m, 27.0);
        float gem = isTarget + isFacet + isCode(m, 14.0) + isRing + isCode(m, 16.0);
        vec3 backdrop = mix(CQ_QUARRY_LOW, CQ_QUARRY_HIGH, clamp(local, 0.0, 1.0));
        vec3 n = normalize(v_aux + vec3(0.0, 0.0, 0.000001));
        float key = max(dot(n, CQ_LIGHT), 0.0);
        float lightShare = CQ_AMBIENT + CQ_DIFFUSE * key;
        vec3 view = normalize(CQ_EYE - v_pos);
        vec3 hv = normalize(CQ_LIGHT + view);
        float sheen = CQ_SHEEN * pow(max(dot(n, hv), 0.0), CQ_SHEEN_POWER) * step(0.0001, key);
        vec3 plainRgb = v_base * lightShare;
        float strata = 0.0;
        for (int i = 0; i < 2; i++) {
            float fi = float(i);
            float period = CQ_STRATA_PERIOD * (1.0 + 2.0 * fi);
            float row = floor(local / period);
            float across = abs(fract(local / period) - 0.5);
            float weight = (0.6 + 0.4 * hash(vec2(row, 7.0 + fi))) / (1.0 + fi);
            strata = max(strata, weight * smoothstep(0.5 - CQ_STRATA_LINE, 0.5, across));
        }
        vec3 stoneRgb = mix(v_base, CQ_SLATE_DEEP, value * (1.0 - broken));
        stoneRgb = mix(stoneRgb, CQ_CHUNK_EDGE, CQ_STRATA_STRENGTH * strata);
        stoneRgb = stoneRgb * lightShare + CQ_OBSIDIAN_SHEEN * sheen;
        float hatchLine = abs(fract(local / CQ_HATCH_PERIOD) - 0.5);
        float hatch = smoothstep(0.5 - CQ_HATCH_HALF - 0.04, 0.5 - CQ_HATCH_HALF, hatchLine);
        vec3 bedrockRgb = mix(v_base, CQ_OBSIDIAN_SHEEN, CQ_HATCH_STRENGTH * hatch) * lightShare;
        vec2 p = v_aux.xy;
        float r = length(p);
        float edge = max(abs(p.x), abs(p.y));
        float squareCover = cover(1.0 - edge);
        float discCover = cover(1.0 - r);
        float ringCover = cover(CQ_RING_HALF - abs(r - (1.0 - CQ_RING_HALF)));
        float criticalRing = cover(min(1.0 - r, r - CQ_RING_INNER));
        float lineCover = cover(1.0 - abs(p.x));
        float tri = 1.0 - 4.0 * abs(fract(local / CQ_ZIGZAG_PERIOD + 0.25) - 0.5);
        float zigOffset = p.x * CQ_FRACTURE_HALF - CQ_ZIGZAG_AMPLITUDE * tri;
        float zigDistance = abs(zigOffset) * CQ_ZIGZAG_SLANT;
        float zigCover = cover((CQ_FRACTURE_LINE - zigDistance) / CQ_FRACTURE_HALF);
        vec3 zigRgb = v_base * mix(1.0, CQ_GHOST_BRIGHTNESS, ghost);
        vec3 grooveRgb = v_base * (0.55 + 0.45 * (1.0 - clamp(abs(p.x), 0.0, 1.0)));
        float dotPhase = abs(fract(local / CQ_SEAM_DOT_PERIOD) - 0.5);
        float dots = 1.0 - smoothstep(CQ_DASH_DUTY * 0.5 - 0.05, CQ_DASH_DUTY * 0.5 + 0.05, dotPhase);
        float solid = max(step(0.5, value), broken);
        float ribbonCover = lineCover * mix(dots, 1.0, solid);
        float proximity = clamp(v_aux.z, 0.0, 1.0);
        float seamLight = mix(CQ_SEAM_BURIED, 1.0, value) * (1.0 + CQ_SEAM_EMERGE * proximity);
        vec3 ribbonRgb = v_base * mix(seamLight, 1.0, broken);
        float star = hexagram(p, CQ_STAR_INNER);
        float starFill = cover(-star);
        float starBand = cover(CQ_STAR_OUTLINE * 0.5 - abs(star + CQ_STAR_OUTLINE * 0.5));
        float starCover = mix(starBand, starFill, step(0.5, value));
        float sector = mod(floor(atan(p.y, p.x + 0.00001) / CQ_TAU * 12.0 + 12.0), 2.0);
        vec3 targetRgb = mix(v_base, CQ_EMERALD_DEEP, CQ_FACET_SHADE * sector * (1.0 - broken));
        float hexDistance = max(abs(p.x) * 0.8660254 + abs(p.y) * 0.5, abs(p.y)) - 1.0;
        float facetCover = cover(-hexDistance);
        vec3 facetRgb = mix(v_base, CQ_EMERALD, CQ_FACET_SHADE * sector * (1.0 - broken));
        float run = fract(local / CQ_DASH_PERIOD - clock * CQ_DASH_RATE);
        float dash = 1.0 - smoothstep(CQ_DASH_DUTY * 0.5 - 0.05, CQ_DASH_DUTY * 0.5 + 0.05, abs(run - 0.5));
        float outlineCover = lineCover * mix(dash, 1.0, solid);
        float twinkle = 0.5 + 0.5 * sin(CQ_TAU * (hash(vec2(value * 97.0, 3.0)) + clock * CQ_SPARKLE_RATE));
        float arms = 0.0;
        for (int k = 0; k < 2; k++) {
            float turn = 0.7853982 * float(k);
            vec2 q = vec2(cos(turn) * p.x + sin(turn) * p.y, cos(turn) * p.y - sin(turn) * p.x);
            float reach = 1.0 - 0.4 * float(k);
            float armX = cover(CQ_SPARKLE_ARM - abs(q.y)) * clamp(1.0 - abs(q.x) / reach, 0.0, 1.0);
            float armY = cover(CQ_SPARKLE_ARM - abs(q.x)) * clamp(1.0 - abs(q.y) / reach, 0.0, 1.0);
            arms = max(arms, max(armX, armY));
        }
        float sparkleCover = arms * (0.4 + 0.6 * twinkle) * (1.0 + CQ_WON_SPARKLE * won);
        float dustCover = CQ_DUST_ALPHA * (1.0 - smoothstep(0.2, 1.0, r));
        float blaze = CQ_BLAZE * won * value * clamp(gem + ribbon, 0.0, 1.0) * (1.0 - broken);
        vec3 rgb = v_base;
        rgb = mix(rgb, backdrop, sky);
        rgb = mix(rgb, plainRgb, plain);
        rgb = mix(rgb, stoneRgb, stone);
        rgb = mix(rgb, bedrockRgb, isBedrock);
        rgb = mix(rgb, zigRgb, zig);
        rgb = mix(rgb, grooveRgb, isGroove);
        rgb = mix(rgb, ribbonRgb, ribbon);
        rgb = mix(rgb, targetRgb, isTarget);
        rgb = mix(rgb, facetRgb, isFacet);
        rgb = mix(rgb, CQ_GLOW, blaze);
        float coverage = sky + plain + stone + isBedrock;
        coverage = coverage + squareCover * square + lineCover * edgeLine + zigCover * zig;
        coverage = coverage + squareCover * isGroove + ribbonCover * ribbon + starCover * isTarget;
        coverage = coverage + facetCover * isFacet + discCover * disc + criticalRing * isRing;
        coverage = coverage + ringCover * hollow + lineCover * dash * dashed + lineCover * solidLine;
        coverage = coverage + outlineCover * isOutline + sparkleCover * isSparkle + dustCover * isDust;
        float alpha = clamp(coverage, 0.0, 1.0);
        rgb = clamp(rgb, 0.0, 1.0);
        color = vec4(rgb * alpha, alpha);
    }
    """

    /// The glow vertex shader. Uniform: `u_mvp`. Passes the colour (`a_normal`; zero means the seam colour), the glow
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
    \(paletteBlock(["seam", "glow"]))
    const float CQ_GLOW_WEIGHT = \(decimals(glowWeight));
    const float CQ_GLOW_CORE = \(decimals(glowCore));
    const float CQ_MAX_GAIN = \(decimals(maxGlowGain));
    void main() {
        float gain = min(clamp(u_glowGain, 0.0, CQ_MAX_GAIN), clamp(u_glowLimit, 0.0, CQ_MAX_GAIN));
        float won = clamp(u_won, 0.0, 1.0);
        vec3 rgb = mix(CQ_SEAM, v_colour, step(0.0001, v_colour.r + v_colour.g + v_colour.b));
        float factor = mix(clamp(v_factor, 0.0, 1.0), 1.0, won);
        float r = 1.0 - clamp(v_radius, 0.0, 1.0);
        float fade = r * r;
        rgb = mix(rgb, CQ_GLOW, CQ_GLOW_CORE * fade);
        float alpha = clamp(CQ_GLOW_WEIGHT * gain * factor * fade, 0.0, 1.0);
        rgb = clamp(rgb, 0.0, 1.0);
        color = vec4(rgb * alpha, alpha);
    }
    """
}
