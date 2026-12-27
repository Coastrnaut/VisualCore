// PhaseGardenShaders — feature R03-G21-05 T-R03G2105-009, -013, -017, -021, -025 (agent C) (FR-R03G2105-001 … 006,
// 008, 009; contracts/shaders.md; research D4 … D6). The GLSL ES 3.00 sources of the lit Phase Garden drawing and the
// writer of their uniforms. One fragment text holds the nine part programs; `#define PG_PROGRAM` (the raw value of
// `BloomDrawKind`: 0 ground, 1 loop, 2 pollen, 3 plant, 4 corolla, 5 petals, 6 trail, 7 cursor, 8 verdict) selects the
// uniforms, the functions and the one `main`. Program 9 is the backdrop, the shared radial frame around `pg_backdrop`.
// Look values, states, τ and the beat are uniforms, never defines: a step, a beat or a look change recompiles nothing.
//
// Vertex stages: programs 0, 1, 2, 6 and 8 use `LitProgramUniforms.vertex`. Programs 3, 4, 5 and 7 use `movingVertex`
// (`pg_vertex` of the contract), the twin of `BloomShading.moved`: pips, the corolla and the petals scale about their
// base, the cursor's ring grows along each vertex's own direction and the pointer is shifted by the way its centre
// goes. At rest every scale is 1 and every shift 0. A corolla at share 0 leaves the clip volume. The compiled normals
// stay (ruling R6).
//
// Shading, in linear light, term by term the twin `BloomShading.linear`. A bead's tick is read from its plan radius,
// which no vertex stage moves. A petal's share multiplies after the cap, so its age stays visible. The petals are the
// one translucent class: they write the encoded colour times the opacity, and the opacity. An uncoded part takes its
// kind's dark class: a calm dial, an arc, a stem, the cursor's ring, a sync ring ahead.
//
// The game source defines only `pg_` functions and `PG_` constants; every `vc_` function comes from the shared library
// (row pg-no-vc-copy). The constants have one owner, `BloomShading`, and are written through `GLSLLiteral`. The film's
// edge power 0 is `vc_glassFilmFlat` itself, because GLSL ES leaves pow(0, 0) undefined. Every index into an array is
// clamped to its length, as in the twin; a legal code never reaches the clamp.
//
// Uniform vectors without `u_mvp`: 11, 17, 17, 13, 10, 18, 14, 9, 10 and 5 (programs 0 … 9); the limit is 32.
//
// Highlight — feature R03-G21-06 T-R03G2106-021 (agent G) (FR-R03G2106-008; research D5 … D8; contract
// specs/r03-g21-06-touch-and-spatial-interaction/contracts/interaction.md §Shader surface). Classes 10 loop, 11 plant,
// 12 corolla, 13 petals and 14 trail are the highlight variants of programs 1, 3, 4, 5 and 6. Each is the text of its
// base class with `#define PG_HIGHLIGHT` and `vc/highlight.glsl` after `PG_PROGRAM`, the three uniforms of
// `HighlightUniforms`, `pg_strength` and `pg_lit`, and the class colour wrapped in `pg_lit` where the twin wraps it.
// The added pieces are interpolations that are empty for a base program, so the ten texts of R03-G21-05 stay byte
// for byte. Three uniform vectors more: 20, 16, 13, 21 and 17.
#if os(iOS)
import PhaseGardenCore
import PhaseGardenScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The values every part of one frame shares, derived once per frame on the CPU (internal).
///
/// Range: `beat` is already reduced into 0 … period − 1. Cost: five palette stops and one sine. Deterministic.
struct PhaseGardenFrame {
    /// The drawn tier's look.
    let look: BloomLook
    /// The level's variety.
    let variety: BloomVariety
    /// The states of the drawn present.
    let states: BloomStateUniforms
    /// The palette's five linear stops: flowers 0 … 3 and the pollen light.
    let colours: [SIMD3<Double>]
    /// The palette's backdrop; its inner colour is the night the beads fade into.
    let backdrop: RadialGradient
    /// The beat, 0 … `period` − 1.
    let beat: Int
    /// The variety's beat period in frames.
    let period: Int
    /// The breathing gain of the frame.
    let breath: Double

    /// The frame of `states` at `beat`. Cost: see the type. Deterministic.
    init(look: BloomLook, palette: BloomPalette, variety: BloomVariety, states: BloomStateUniforms, beat: Int) {
        let period: Int = look.beatPeriod(variety: variety)
        self.look = look
        self.variety = variety
        self.states = states
        self.colours = look.colours(palette)
        self.backdrop = look.backdrop(palette)
        self.beat = beat
        self.period = period
        self.breath = BloomShading.breath(look: look, beat: beat, period: period)
    }

    /// The pollen light, the palette's fifth stop.
    var light: SIMD3<Double> { colours[4] }
    /// The luminance of the bloom light: bloomLevel · petalGlow · breath.
    var level: Double { BloomShading.level(look: look, variety: variety, breath: breath) }
}

/// The GLSL sources, the program table and the uniform writer of the lit Phase Garden drawing (internal; see the file
/// header).
///
/// Range: classes 0 … 14 (programs 0 … 9, highlight variants 10 … 14). Cost: each table is expanded once per process.
/// Deterministic.
enum PhaseGardenShaders {
    // MARK: Programs

    /// The backdrop's program, 9; the part programs are the raw values of `BloomDrawKind`.
    static let backdropProgram: Int = 9
    /// The order in which a frame draws: the backdrop, the opaque parts, then the translucent petals, so stems, pips
    /// and beads are seen through them. Each highlight variant follows its base class: 9, 0, 1, 10, 2, 3, 11, 4, 12, 6,
    /// 14, 7, 8, 5, 13. A class without a part draws nothing.
    static let programOrder: [Int] = {
        let kinds: [BloomDrawKind] = [.ground, .loop, .pollen, .plant, .corolla, .trail, .cursor, .verdict, .petals]
        var order: [Int] = [backdropProgram]
        for kind in kinds {
            order.append(kind.rawValue)
            if let variant = highlightClass(of: kind) { order.append(variant) }
        }
        return order
    }()
    /// The backdrop quad in normalised device coordinates, the shared `Mesh.screenQuad`.
    static let backdropMesh: Mesh = Mesh.screenQuad

    // MARK: Highlight variants (R03-G21-06)

    /// The kinds a selection lights, in class order: the variant of kind i is class 10 + i.
    static let highlightKinds: [BloomDrawKind] = [.loop, .plant, .corolla, .petals, .trail]
    /// The class of the first highlight variant, 10.
    private static let firstHighlightClass: Int = 10

    /// The highlight variant of `kind`: loop 10, plant 11, corolla 12, petals 13, trail 14; nil for a kind never lit.
    /// Cost: O(1). Deterministic.
    static func highlightClass(of kind: BloomDrawKind) -> Int? {
        highlightKinds.firstIndex(of: kind).map { (place: Int) -> Int in firstHighlightClass + place }
    }

    /// The kind a highlight variant shades as; nil for every other class. Cost: O(1). Deterministic.
    static func highlightBase(of classIndex: Int) -> BloomDrawKind? {
        let place: Int = classIndex - firstHighlightClass
        return highlightKinds.indices.contains(place) ? highlightKinds[place] : nil
    }

    // MARK: Vertex stages

    /// The kinds drawn with the shared vertex stage; the others use `movingVertex(kind:)`.
    private static let stillKinds: [BloomDrawKind] = [.ground, .loop, .pollen, .trail, .verdict]
    /// The kinds a step moves.
    private static let movingKinds: [BloomDrawKind] = [.plant, .corolla, .petals, .cursor]

    /// The shared lit vertex stage of the kinds that never move.
    static let vertex: String = LitProgramUniforms.vertex
    /// The name of `vertex` in error messages.
    static let vertexName: String = "phase-garden-lit.vert"
    /// The backdrop's vertex stage: a quad already in normalised device coordinates.
    static let backdropVertex: String = RadialBackdropFrame.vertexSource
    /// The name of `backdropVertex` in error messages.
    static let backdropVertexName: String = "phase-garden-backdrop.vert"

    /// The moving vertex stage of `kind` (plant, corolla, petals or cursor), unexpanded; attributes and varyings are
    /// those of `LitProgramUniforms.vertex`. Another kind gets the cursor's text, which the table never asks for.
    /// Cost: O(text). Deterministic.
    static func movingVertex(kind: BloomDrawKind) -> String {
        """
        precision highp float;
        precision highp int;
        #define PG_PROGRAM \(kind.rawValue)
        #include "vc/code.glsl"
        const int PG_SCALE = \(BloomPartCodes.scale);
        const float PG_HEAD_Y = \(lit(BloomShading.headY));
        const float PG_PIP_BASE = \(lit(BloomShading.pipBase));
        layout(location = 0) in vec3 a_position;
        layout(location = 1) in vec3 a_normal;
        layout(location = 2) in vec2 a_uv;
        uniform mat4 u_mvp;
        uniform vec3 u_eye;
        #if PG_PROGRAM == 3
        uniform vec4 u_colour;      // flower colour, coded
        uniform vec4 u_rise[2];     // height scale of pip 0 ... 5
        #elif PG_PROGRAM == 4
        uniform vec4 u_corolla;     // core, share, bloom light, level
        #elif PG_PROGRAM == 5
        uniform vec4 u_rise[3];     // height scale of petal 0 ... 11
        #else
        uniform vec3 u_cursor;      // dim level, radius shift, coded
        uniform vec2 u_pointer;     // the pointer's shift in x and z
        #endif
        out vec3 v_normal;
        out vec3 v_toViewer;
        out vec2 v_uv;
        out vec3 v_world;
        void main() {
            vec3 p = a_position;
            int code = vc_vertexCode(a_uv.x, PG_SCALE);
        #if PG_PROGRAM == 3
            int i = clamp(code - 24, 0, 5);
            if (u_colour.w > 0.5 && code >= 24) {
                p.y = PG_PIP_BASE + (p.y - PG_PIP_BASE) * u_rise[i / 4][i % 4];
            }
        #elif PG_PROGRAM == 4
            p.y = PG_HEAD_Y + (p.y - PG_HEAD_Y) * u_corolla.y;
        #elif PG_PROGRAM == 5
            int j = clamp(code - 8, 0, 11);
            p.y = PG_HEAD_Y + (p.y - PG_HEAD_Y) * u_rise[j / 4][j % 4];
        #else
            if (u_cursor.z > 0.5) {
                if (code == 0) { p.xz += normalize(p.xz) * u_cursor.y; } else { p.xz += u_pointer; }
            }
        #endif
            v_normal = a_normal;
            v_toViewer = u_eye - p;
            v_uv = a_uv;
            v_world = p;
            gl_Position = u_mvp * vec4(p, 1.0);
        #if PG_PROGRAM == 4
            if (u_corolla.y <= 0.0) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); }  // closed: outside the clip volume
        #endif
        }

        """
    }

    /// The name of `movingVertex(kind:)` in error messages. Cost: O(1).
    static func movingVertexName(_ kind: BloomDrawKind) -> String { "phase-garden-\(kind).vert" }

    // MARK: Fragment stages

    /// The fragments' precision and shared includes, in dependency order.
    private static let header: String = """
    precision highp float;
    precision highp int;
    #include "vc/lighting.glsl"
    #include "vc/lamp.glsl"
    #include "vc/glass.glsl"
    #include "vc/glassfilm.glsl"
    #include "vc/ghosttrail.glsl"
    #include "vc/wave.glsl"
    #include "vc/radial.glsl"
    #include "vc/code.glsl"
    #include "vc/fit.glsl"
    #include "vc/color.glsl"
    #include "vc/level.glsl"

    """

    /// The constants of `BloomShading` and the code scale as GLSL constants. Cost: O(text). Deterministic.
    private static var constants: String {
        """
        const vec3 PG_FROSTED = \(GLSLLiteral.vec3(BloomShading.frosted));
        const vec3 PG_STEEL = \(GLSLLiteral.vec3(BloomShading.steel));
        const vec3 PG_SLATE = \(GLSLLiteral.vec3(BloomShading.slate));
        const vec3 PG_RED = \(GLSLLiteral.vec3(BloomShading.red));
        const vec3 PG_PEBBLE = \(GLSLLiteral.vec3(BloomShading.pebble));
        const vec3 PG_SAP = \(GLSLLiteral.vec3(BloomShading.sap));
        const vec3 PG_ASH = \(GLSLLiteral.vec3(BloomShading.ash));
        const float PG_LAMP = \(lit(BloomShading.lampAlbedo));
        const float PG_CAP = \(lit(BloomShading.cap));
        const float PG_BED_CAP = \(lit(BloomShading.bedCap));
        const float PG_RIM_POWER = \(lit(BloomShading.rimPower));
        const float PG_RIM_INTENSITY = \(lit(BloomShading.rimIntensity));
        const float PG_TICK_ORIGIN = \(lit(BloomShading.tickOrigin));
        const float PG_TICK_PITCH = \(lit(BloomShading.tickPitch));
        const float PG_TWO_PI = \(lit(2 * Double.pi));
        const int PG_SCALE = \(BloomPartCodes.scale);

        """
    }

    /// The varyings, the output and the uniforms of each part program (contracts/shaders.md §Programs).
    private static let declarations: String = """
    in vec3 v_normal;
    in vec3 v_toViewer;
    in vec2 v_uv;
    in vec3 v_world;
    out vec4 color;
    #if PG_PROGRAM == 0
    uniform vec3 u_light;       // the pollen light
    uniform vec4 u_bed;         // albedo, core, mandala share, scallop
    uniform vec4 u_rings;       // flower count, tau, line sharpness, ghost life
    uniform vec2 u_fade;        // ghost curve, ghost floor
    #elif PG_PROGRAM == 1
    uniform vec4 u_palette[4];  // flower 0 ... 3
    uniform vec4 u_cores;       // calm, gust, dim level, steel
    uniform vec4 u_slots[2];    // slot 0 ... 7: 0 calm or flower + 1
    uniform vec4 u_dial;        // loop (-1 uncoded), slot of a, slot of b, share
    uniform vec4 u_wave;        // slot gain, pulse amplitude, beat, period
    uniform float u_albedo;     // steel
    #elif PG_PROGRAM == 2
    uniform vec4 u_palette[5];  // flower 0 ... 3, the pollen light
    uniform vec4 u_source[3];   // source flower of link 0 ... 11
    uniform vec4 u_released;    // released weight of flower 0 ... 3
    uniform vec4 u_pollen;      // arc tint, arc core, nudge core, release gain
    #elif PG_PROGRAM == 3
    uniform vec4 u_colour;      // flower colour, coded
    uniform vec3 u_plant;       // stem core, dim level, spent core
    uniform vec4 u_spent[2];    // spent share of pip 0 ... 5
    #elif PG_PROGRAM == 4
    uniform vec3 u_colour;      // flower colour
    uniform vec3 u_hue;         // the same, greyed by a wilt
    uniform vec4 u_corolla;     // core, share, bloom light, level
    #elif PG_PROGRAM == 5
    uniform vec3 u_colour;      // flower colour
    uniform vec3 u_hue;         // the same, greyed by a wilt
    uniform vec4 u_share[3];    // brightness share of petal 0 ... 11
    uniform vec4 u_glass;       // tint, core, opacity, bloom light
    uniform vec4 u_film;        // min, max, index, share
    uniform vec2 u_head;        // period, level
    #elif PG_PROGRAM == 6
    uniform vec3 u_colour;      // flower colour
    uniform vec3 u_light;       // the pollen light
    uniform vec3 u_night;       // the backdrop's inner colour
    uniform vec4 u_ghost;       // life, curve, floor, opacity
    uniform vec4 u_bead;        // past tint, future tint, share, core
    uniform vec4 u_wave;        // pulse length, pulse amplitude, beat, period
    uniform vec3 u_stack;       // tau, horizon, present level
    #elif PG_PROGRAM == 7
    uniform vec3 u_cursor;      // dim level, radius shift, coded
    #else
    uniform vec3 u_light;       // the pollen light
    uniform vec4 u_verdict;     // 1 synced or 2 wilt, sync reached, hold reached, coded
    uniform vec4 u_frame;       // sync core, sync gain, hold level, dim level
    #endif

    """

    /// What a variant adds before `functions`: the uniforms of `HighlightUniforms`, the raised caps,
    /// `float pg_strength(int code)` (the covered strength), `pg_lit(c, role, strength, cap)`
    /// (at strength 0 the colour itself, in a branch) and, for the dial, the slot of a code and its role colour (twins
    /// of `BloomShading.markSlot` and `highlightRole`). Cost: O(text). Deterministic.
    private static var highlightFunctions: String {
        """
        uniform float \(HighlightUniforms.strength);
        uniform float \(HighlightUniforms.code);
        uniform float \(HighlightUniforms.codeHigh);
        const float PG_LIT_CAP = \(lit(SelectionHighlight<Int>.cap));
        const float PG_SECTOR_CAP = \(lit(BloomShading.sectorHighlightCap));
        const float PG_SECTOR_SHARE = \(lit(BloomShading.sectorShare));
        float pg_strength(int code) {
            return vc_highlightCoveredRange(\(HighlightUniforms.strength), \(HighlightUniforms.code),
                                            \(HighlightUniforms.codeHigh), code);
        }
        vec3 pg_lit(vec3 c, vec3 role, float strength, float cap) {
            return strength > 0.0 ? vc_capLuminance(c + role * strength, cap) : c;
        }
        #if PG_PROGRAM == 1
        int pg_slotOf(int code) {
            if (code < 8) { return code; }
            if (code < 16) { return code - 8; }
            float turns = atan(v_world.x, -v_world.z) / PG_TWO_PI;
            return int(mod(floor(turns * u_dial.x + 0.5), max(u_dial.x, 1.0)) + 0.5);
        }
        vec3 pg_loopRole(int code, int flower) {
            if (code >= 16) { return code == 16 ? PG_FROSTED : PG_STEEL; }
            return code < 8 && flower < 1 ? PG_PEBBLE : u_palette[clamp(flower - 1, 0, 3)].rgb;
        }
        #endif

        """
    }

    /// The `pg_` functions, each compiled only where its uniforms are declared. A `variant` lights the capped glass of
    /// a petal before its brightness share, and a bead before its present light. Cost: O(text). Deterministic.
    private static func functions(variant: Bool) -> String {
        let open: String = variant ? "pg_lit(" : ""
        let petalEnd: String = variant ? ", u_hue, pg_strength(j + 8), PG_LIT_CAP)" : ""
        let away: String = "(1.0 - vc_ghostPresence(t, tau))"
        let beadEnd: String = variant ? ",\n            u_colour, pg_strength(0) * \(away), PG_LIT_CAP)" : ""
        return """
        vec3 pg_dim(vec3 c, float core, vec3 base, vec3 spec) {
            return vc_capLuminance(vc_litLamp(c, PG_LAMP, base, spec, core), PG_CAP);
        }
        #if PG_PROGRAM == 0
        float pg_rosette(vec2 xz) {
            float u = (length(xz) - PG_TICK_ORIGIN) / PG_TICK_PITCH;
            if (u < -0.5) { return 0.0; }
            float x = u - u_bed.w * (1.0 - cos(u_rings.x * atan(xz.x, -xz.y))) * 0.5;
            float wave = max(0.5 + 0.5 * cos(PG_TWO_PI * x), 0.0);
            return pow(wave, u_rings.z) * vc_ghostWeight(abs(x - u_rings.y), u_rings.w, u_fade.x, u_fade.y, 1.0);
        }
        #endif
        #if PG_PROGRAM == 1
        vec3 pg_sector(int slot, int flower, vec3 base, vec3 spec) {
            float used = 0.0;
            if (slot == int(u_dial.y + 0.5)) { used += 1.0 - u_dial.w; }
            if (slot == int(u_dial.z + 0.5)) { used += u_dial.w; }
            float use = 1.0 + (u_wave.x - 1.0) * used;
            if (flower < 1) { return pg_dim(PG_PEBBLE, u_cores.x * use, base, spec); }
            float wind = vc_travellingGain(1.0, u_wave.y, 1.0, 0.0, float(slot) / max(u_dial.x, 1.0), u_wave.z, \
        u_wave.w);
            return pg_dim(u_palette[clamp(flower - 1, 0, 3)].rgb, u_cores.y * use * wind, base, spec);
        }
        #endif
        #if PG_PROGRAM == 5
        vec3 pg_petal(int j, vec3 base, vec3 spec) {
            float place = (float(j) + 0.5) / max(u_head.x, 1.0);
            vec2 film = vec2(u_film.x + (u_film.y - u_film.x) * place, u_film.z);
            vec3 glass = vc_glassFilmFlat(vc_glassTint(PG_FROSTED, u_hue, u_glass.x), PG_LAMP,
                                          base + vec3(u_glass.y / PG_LAMP), spec, v_normal, v_toViewer, PG_RIM_POWER,
                                          PG_RIM_INTENSITY, film, u_film.w);
            return \(open)vc_capLuminance(glass, PG_CAP)\(petalEnd) * u_share[j / 4][j % 4];
        }
        #endif
        #if PG_PROGRAM == 6
        vec3 pg_bead(float t, vec3 base, vec3 spec) {
            float tau = u_stack.x;
            float past = vc_ghostPast(t, tau);
            float w = vc_ghostWeight(abs(t - tau), u_ghost.x, u_ghost.y, u_ghost.z, u_ghost.w);
            float pulse = vc_travellingGain(1.0, u_wave.y * past, u_wave.x, 0.0, t / max(u_stack.y, 1.0), u_wave.z,
                                            u_wave.w);
            vec3 ahead = vc_glassTint(u_colour, PG_FROSTED, u_bead.y);
            vec3 behind = vc_glassTint(u_colour, u_light, u_bead.x);
            vec3 lit = vc_litLamp(vc_glassTint(ahead, behind, past), PG_LAMP, base, spec, u_bead.w);
            return \(open)vc_capLuminance(vc_glassTint(u_night, lit, w * u_bead.z * pulse), PG_CAP)\(beadEnd)
                + vc_litLevelled(u_colour, u_stack.z * vc_ghostPresence(t, tau));
        }
        #endif

        """
    }

    /// The lines a variant of the dial or the plant adds after the class colour: the sector of the chosen slot with
    /// half the strength and its own cap, its badge and mark with the full one; stem and tag with the full one, in
    /// the colour of their lamp. Empty for a base program and the other variants. Cost: O(text). Deterministic.
    private static func highlightLines(_ kind: BloomDrawKind?) -> String {
        switch kind {
        case .loop:
            return """
                float strength = pg_strength(pg_slotOf(code));
                c = code < 8 ? pg_lit(c, pg_loopRole(code, flower), strength * PG_SECTOR_SHARE, PG_SECTOR_CAP)
                             : pg_lit(c, pg_loopRole(code, flower), strength, PG_LIT_CAP);

            """
        case .plant:
            return """
                c = pg_lit(c, code == 1 ? u_colour.rgb : PG_SAP, pg_strength(code), PG_LIT_CAP);

            """
        default: return ""
        }
    }

    /// The one `main` of the part programs: base and highlight, the class of the code, the fit and the encoding.
    /// `kind` is the lit kind of a highlight variant and nil for a base program. Cost: O(text). Deterministic.
    private static func main(lit kind: BloomDrawKind?) -> String {
        let open: String = kind == nil ? "" : "pg_lit("
        let corollaEnd: String = kind == nil ? "" : ", u_hue, pg_strength(2), PG_LIT_CAP)"
        return """
        void main() {
            vec3 base = vc_litBase(v_normal, v_toViewer, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(v_normal, v_toViewer, u_key, u_specPow, u_specI));
            vec3 c;
            float alpha = 1.0;
        #if PG_PROGRAM == 0
            vec3 slate = vc_glassTint(PG_SLATE, u_light, u_bed.z * pg_rosette(v_world.xz));
            c = vc_capLuminance(vc_litLamp(slate, u_bed.x, base, spec, u_bed.y), PG_BED_CAP);
        #elif PG_PROGRAM == 1
            int code = vc_vertexCode(v_uv.x, PG_SCALE);
            int slot = clamp(code % 8, 0, 7);
            int flower = int(u_slots[slot / 4][slot % 4] + 0.5);
            if (u_dial.x < 0.0) {
                c = pg_dim(PG_PEBBLE, u_cores.x, base, spec);
            } else if (code < 8) {
                c = pg_sector(slot, flower, base, spec);
            } else if (code < 16) {
                c = pg_dim(u_palette[clamp(flower - 1, 0, 3)].rgb, u_cores.z, base, spec);
            } else if (code == 16) {
                c = pg_dim(PG_FROSTED, u_cores.z, base, spec);
            } else {
                c = vc_capLuminance(vc_litLamp(PG_STEEL, u_albedo, base, spec, u_cores.w), PG_CAP);
            }
        #elif PG_PROGRAM == 2
            int code = vc_vertexCode(v_uv.x, PG_SCALE);
            int link = clamp(code / 2, 0, 11);
            int flower = clamp(int(u_source[link / 4][link % 4] + 0.5), 0, 3);
            if (code % 2 == 0) {
                c = pg_dim(vc_glassTint(PG_SLATE, u_palette[flower].rgb, u_pollen.x), u_pollen.y, base, spec);
            } else {
                c = pg_dim(u_palette[4].rgb, u_pollen.z * (1.0 + (u_pollen.w - 1.0) * u_released[flower]), base, spec);
            }
        #elif PG_PROGRAM == 3
            int code = vc_vertexCode(v_uv.x, PG_SCALE);
            if (u_colour.w > 0.5 && code == 1) {
                c = pg_dim(u_colour.rgb, u_plant.y, base, spec);
            } else if (u_colour.w < 0.5 || code < 24) {
                c = pg_dim(PG_SAP, u_plant.x, base, spec);
            } else {
                int i = clamp(code - 24, 0, 5);
                float spent = u_spent[i / 4][i % 4];
                c = pg_dim(vc_glassTint(PG_FROSTED, PG_ASH, spent), u_plant.y + (u_plant.z - u_plant.y) * spent, base,
                           spec);
            }
        #elif PG_PROGRAM == 4
            c = vc_glassTint(\(open)pg_dim(u_hue, u_corolla.x, base, spec)\(corollaEnd), \
        vc_litLevelled(u_colour, u_corolla.w), u_corolla.z);
        #elif PG_PROGRAM == 5
            int j = clamp(vc_vertexCode(v_uv.x, PG_SCALE) - 8, 0, 11);
            c = vc_glassTint(pg_petal(j, base, spec), vc_litLevelled(u_colour, u_head.y), u_glass.w);
            alpha = u_glass.z + (1.0 - u_glass.z) * u_glass.w;
        #elif PG_PROGRAM == 6
            c = pg_bead(vc_ghostTick(length(v_world.xz), PG_TICK_ORIGIN, PG_TICK_PITCH), base, spec);
        #elif PG_PROGRAM == 7
            c = pg_dim(PG_FROSTED, u_cursor.x, base, spec);
        #else
            bool coded = u_verdict.w > 0.5;
            if (u_verdict.x > 1.5) {
                c = pg_dim(vc_glassTint(PG_STEEL, PG_RED, 0.8), u_frame.w, base, spec);
            } else if (coded && vc_vertexCode(v_uv.x, PG_SCALE) == 1) {
                c = pg_dim(u_light, u_frame.x, base, spec) + vc_litLevelled(u_light, u_frame.z * u_verdict.z);
            } else {
                float reached = coded ? u_verdict.y : 0.0;
                c = pg_dim(u_light, u_frame.x * (1.0 + (u_frame.y - 1.0) * reached), base, spec);
            }
        #endif
        \(highlightLines(kind))    vec3 encoded = vc_srgbEncode(vc_fitLuminance(c));
            color = vec4(encoded * alpha, alpha);
        }

        """
    }

    /// The backdrop's uniforms and colour: the palette's radial gradient, encoded (twin
    /// `BloomShading.backdrop`).
    private static let backdropFunction: String = """
    uniform vec3 u_inner;
    uniform vec3 u_outer;
    uniform vec2 u_radial;      // radius, falloff
    vec3 pg_backdrop(float q) {
        return vc_srgbEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
    }

    """

    /// The fragment stage of program `program`, unexpanded: a part program 0 … 8, for 9 the shared radial frame, or the
    /// highlight variant of `kind` when `lit` is given (`program` is then its raw value). Cost: O(text). Deterministic.
    static func fragment(program: Int, lit kind: BloomDrawKind? = nil) -> String {
        var start: String = header + "#define PG_PROGRAM \(program)\n"
        if kind != nil { start += "#define PG_HIGHLIGHT\n#include \"vc/highlight.glsl\"\n" }
        guard program != backdropProgram else {
            return RadialBackdropFrame.fragmentSource(prefix: start + backdropFunction, colour: "pg_backdrop(q)")
        }
        return start + LitProgramUniforms.lightDeclarations + declarations + constants
            + (kind == nil ? "" : highlightFunctions) + functions(variant: kind != nil) + main(lit: kind)
    }

    /// The name of class `program`'s fragment in error messages, "phase-garden-<kind>.frag", and
    /// "phase-garden-<kind>-highlight.frag" for a variant. Cost: O(1).
    static func fragmentName(program: Int) -> String {
        if let kind = highlightBase(of: program) { return "phase-garden-\(kind)-highlight.frag" }
        if let kind = BloomDrawKind(rawValue: program) { return "phase-garden-\(kind).frag" }
        return program == backdropProgram ? "phase-garden-backdrop.frag" : "phase-garden-unknown.frag"
    }

    /// A Double as a GLSL float literal.
    private static func lit(_ value: Double) -> String { GLSLLiteral.float(value) }

    // MARK: Table

    /// The ten expanded programs by class, merged from five calls of the shared table: one call takes one vertex text.
    /// A moving stage whose include cannot be expanded keeps its include line. A program is compiled only when a part
    /// of its class is first drawn. Cost: one expansion per program, once per process. Deterministic.
    static let table: [Int: LitProgramSource] = {
        let backdrop: LitBackdropProgram = LitBackdropProgram(
            program: backdropProgram, vertex: backdropVertex, vertexName: backdropVertexName,
            fragment: fragment(program: backdropProgram), fragmentName: fragmentName(program: backdropProgram))
        var table: [Int: LitProgramSource] = rows(stillKinds, vertex: vertex, vertexName: vertexName,
                                                  backdrop: backdrop)
        for kind in movingKinds {
            let name: String = movingVertexName(kind)
            let source: String = movingVertex(kind: kind)
            let text: String = (try? LitProgramSource.expandIncludes(source, named: name)) ?? source
            table.merge(rows([kind], vertex: text, vertexName: name)) { first, _ in first }
        }
        return table
    }()

    /// The five highlight variants by class, each on the vertex text of its base class, apart from the ten recorded
    /// programs of `table`. A variant is compiled only when a part of its class is first drawn. Cost: one expansion per
    /// variant, once per process. Deterministic.
    static let variantTable: [Int: LitProgramSource] = {
        var variants: [Int: LitProgramSource] = [:]
        for kind in highlightKinds {
            guard let classIndex = highlightClass(of: kind), let base = table[kind.rawValue] else { continue }
            variants[classIndex] = LitProgramSource.expanded(
                vertex: base.vertex, fragment: fragment(program: kind.rawValue, lit: kind),
                vertexName: base.vertexName, fragmentName: fragmentName(program: classIndex))
        }
        return variants
    }()

    /// One call of the shared table: `kinds` on one vertex text, and the backdrop when given.
    private static func rows(_ kinds: [BloomDrawKind], vertex: String, vertexName: String,
                             backdrop: LitBackdropProgram? = nil) -> [Int: LitProgramSource] {
        LitProgramSource.table(programs: kinds.map { $0.rawValue }, vertex: vertex, vertexName: vertexName,
                               fragment: { (program: Int) -> String in fragment(program: program) },
                               fragmentName: { (program: Int) -> String in fragmentName(program: program) },
                               backdrop: backdrop)
    }

    /// The program of class `classIndex` for `LitPartDrawing`. Never throws: a class outside 0 … 14 gets the shared
    /// `#error` program and a failed expansion the unexpanded text, so the build fails and the flat fallback draws.
    /// Cost: O(1) after the first use. Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        LitProgramSource.lookup(highlightBase(of: classIndex) == nil ? table : variantTable, classIndex: classIndex,
                                game: "Phase Garden", vertex: vertex,
                                vertexName: vertexName, fragmentName: fragmentName(program: classIndex))
    }

    // MARK: Uniform writer

    /// Writes the light and every uniform of the drawn part (`kind`, `index`) of `frame` to the bound `program`; the
    /// camera is the caller's. `coded` false writes that part's fail-closed values: loop −1, released weights 0, and
    /// the flag 0 of a plant, a cursor or a verdict. Call after `use()`.
    ///
    /// Range: `index` 0 … 3 for plant, corolla, petals and trail, else 0. Cost: O(1). Deterministic.
    @MainActor
    static func setPart(_ program: ShaderProgram, frame: PhaseGardenFrame, kind: BloomDrawKind, index: Int,
                        coded: Bool) {
        let look: BloomLook = frame.look
        let states: BloomStateUniforms = frame.states
        LitProgramUniforms.setLight(program, look.light)
        switch kind {
        case .ground:
            program.setIfPresent("u_light", frame.light)
            program.setIfPresent("u_bed", vec4(look.bedAlbedo, look.bedCore, look.mandalaShare, look.scallop))
            program.setIfPresent("u_rings", vec4(Double(states.flowerCount), states.present.tau, look.lineSharp,
                                                 look.ghostLife))
            program.setIfPresent("u_fade", SIMD2<Float>(Float(look.ghostCurve), Float(look.ghostFloor)))
        case .loop:
            program.setIfPresent("u_palette", vec4Floats: palette(frame.colours, count: 4))
            program.setIfPresent("u_cores", vec4(look.calmCore, look.gustCore, look.dimLevel, look.steelCore))
            program.setIfPresent("u_slots", vec4Floats: floats(states.slotFlowers, count: 8))
            program.setIfPresent("u_dial", vec4(coded ? Double(states.loop) : -1, Double(states.slots.x),
                                                Double(states.slots.y), states.present.share))
            program.setIfPresent("u_wave", vec4(look.slotGain, look.pulseAmplitude, Double(frame.beat),
                                                Double(frame.period)))
            program.setIfPresent("u_albedo", look.steelAlbedo)
        case .pollen:
            program.setIfPresent("u_palette", vec4Floats: palette(frame.colours, count: 5))
            program.setIfPresent("u_source", vec4Floats: floats(states.linkSources, count: 12))
            program.setIfPresent("u_released", vec4Floats: floats(coded ? states.released : [], count: 4))
            program.setIfPresent("u_pollen", vec4(look.arcTint, look.arcCore, look.nudgeCore, look.releaseGain))
        case .plant:
            let colour: SIMD3<Double> = frame.colours[index]
            program.setIfPresent("u_colour", vec4(colour.x, colour.y, colour.z, coded ? 1 : 0))
            program.setIfPresent("u_plant", SIMD3<Double>(look.stemCore, look.dimLevel, look.spentCore))
            program.setIfPresent("u_spent", vec4Floats: floats(states.spent[index], count: 8))
            program.setIfPresent("u_rise", vec4Floats: floats(states.pipScales[index], count: 8))
        case .corolla:
            program.setIfPresent("u_colour", frame.colours[index])
            program.setIfPresent("u_hue", hue(frame, flower: index))
            program.setIfPresent("u_corolla", vec4(look.corollaCore, states.corollas[index], states.lights[index],
                                                   frame.level))
        case .petals:
            program.setIfPresent("u_colour", frame.colours[index])
            program.setIfPresent("u_hue", hue(frame, flower: index))
            program.setIfPresent("u_share", vec4Floats: floats(states.petalShades[index], count: 12))
            program.setIfPresent("u_rise", vec4Floats: floats(states.petalScales[index], count: 12))
            program.setIfPresent("u_glass", vec4(look.petalTint, look.petalCore, look.petalAlpha,
                                                 states.lights[index]))
            program.setIfPresent("u_film", vec4(look.filmMin, look.filmMax, look.filmIndex,
                                                look.filmShare * (1 - states.greys[index])))
            program.setIfPresent("u_head", SIMD2<Float>(Float(states.periods[index]), Float(frame.level)))
        case .trail:
            program.setIfPresent("u_colour", frame.colours[index])
            program.setIfPresent("u_light", frame.light)
            program.setIfPresent("u_night", frame.backdrop.inner)
            program.setIfPresent("u_ghost", vec4(look.ghostLife, look.ghostCurve, look.ghostFloor,
                                                 frame.variety.ghostTrail))
            program.setIfPresent("u_bead", vec4(look.pastTint, look.futureTint, look.trailShare, look.trailCore))
            program.setIfPresent("u_wave", vec4(look.pulseLength, look.pulseAmplitude, Double(frame.beat),
                                                Double(frame.period)))
            program.setIfPresent("u_stack", SIMD3<Double>(states.present.tau, Double(states.horizon),
                                                          look.presentLevel * frame.breath))
        case .cursor:
            program.setIfPresent("u_cursor", SIMD3<Double>(look.dimLevel, states.ringShift, coded ? 1 : 0))
            program.setIfPresent("u_pointer", SIMD2<Float>(Float(states.pointerShift.x),
                                                           Float(states.pointerShift.y)))
        case .verdict:
            program.setIfPresent("u_light", frame.light)
            program.setIfPresent("u_verdict", vec4(Double(states.verdict), states.synced, states.held,
                                                   coded ? 1 : 0))
            program.setIfPresent("u_frame", vec4(look.syncCore, look.syncGain, look.holdLevel, look.dimLevel))
        }
    }

    /// Writes the backdrop's frame (`centre` and `halfDiagonal` in pixels) and the palette's gradient. Call after
    /// `use()`. Cost: O(1). Deterministic.
    @MainActor
    static func setBackdrop(_ program: ShaderProgram, frame: PhaseGardenFrame, centre: SIMD2<Float>,
                            halfDiagonal: Float) {
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
        RadialBackdropFrame.setGradient(program, frame.backdrop, inner: "u_inner", outer: "u_outer",
                                        shape: "u_radial")
    }

    /// m_k: flower `flower`'s colour, turned to ash by its grey weight.
    private static func hue(_ frame: PhaseGardenFrame, flower: Int) -> SIMD3<Double> {
        GlassShading.tint(white: frame.colours[flower], colour: BloomShading.ash,
                          share: frame.look.ashShare * frame.states.greys[flower])
    }

    /// The first `count` stops as GL vectors with w 0.
    private static func palette(_ colours: [SIMD3<Double>], count: Int) -> [Float] {
        var values: [Float] = []
        values.reserveCapacity(4 * count)
        for colour in colours.prefix(count) { values += [Float(colour.x), Float(colour.y), Float(colour.z), 0] }
        return UniformArrayPadding.padded(values, count: 4 * count)
    }

    /// `values` as the floats of `count` ÷ 4 GL vectors; missing ones are 0.
    private static func floats(_ values: [Double], count: Int) -> [Float] {
        UniformArrayPadding.padded(values.map { Float($0) }, count: count)
    }

    /// `values` as the floats of `count` ÷ 4 GL vectors; missing ones are 0.
    private static func floats(_ values: [Int], count: Int) -> [Float] {
        UniformArrayPadding.padded(values.map { Float($0) }, count: count)
    }

    /// Four Doubles rounded once to a GL vector.
    private static func vec4(_ x: Double, _ y: Double, _ z: Double, _ w: Double) -> SIMD4<Float> {
        SIMD4<Float>(Float(x), Float(y), Float(z), Float(w))
    }
}
#endif
