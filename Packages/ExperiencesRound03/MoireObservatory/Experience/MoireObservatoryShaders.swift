// MoireObservatoryShaders — feature R03-G22-05 T-R03G2205-009, -013, -017, -021, -025 (agent C) (FR-R03G2205-001 … 006,
// 008, 009; contracts/shaders.md; research D1, D7, D8). The GLSL ES 3.00 sources of the lit Moire Observatory drawing
// and the writers of their uniforms. One fragment text holds the nine part programs; `#define MO_PROGRAM` (the raw
// value of `MoireProgram`: 0 board, 1 frame, 2 marks, 3 field, 4 dial, 5 stars, 6 tally, 7 verdict, 8 grating) selects
// the uniforms, the functions and the one `main`. Program 9 is the backdrop, the shared radial frame around
// `mo_backdrop`. Look values, states and the beat are uniforms, never defines: a change, a beat or a look change
// recompiles nothing.
//
// Vertex stages: programs 0, 1, 3 and 6 use `LitProgramUniforms.vertex`. Programs 2, 4, 5, 7 and 8 use `movingVertex`,
// the twin of `MoireShading.moved` and `lineValues`, one text each: thin marks grow inward, the raised sector of the
// offset dial reaches in with its tooth, masts and caps grow about their star, a hoop scales about its centre, and a
// grating turns or slides and gets strips one pixel wider than its bars. The pixel size comes from the projection
// (`mo_pixel`, `mo_unitsPerPixel`), never from a screen derivative. At rest and at a size where nothing is thin every
// rule is the identity, except for the soft edge of the gratings. What has a share below `MoireShading.leastShare` is
// moved outside the clip volume: it is not drawn, and a dark rod hides nothing.
//
// Shading, in linear light, term by term the twin `MoireShading.colour`; `mo_lamp` only composes shared functions. An
// uncoded part has the class of the contract's last column, is not widened and does not move.
//
// The game source defines only `mo_` functions and `MO_` constants; every shared function comes from the VisualCore
// library (row mo-no-vc-copy). The constants have one owner, `MoireShading`, and are written through `GLSLLiteral`.
//
// Uniform vectors without `u_mvp`: 20, 8, 11, 8, 12, 14, 8, 10, 15 and 5 (programs 0 … 9); the limit is 32.
#if os(iOS)
import Foundation
import MoireObservatoryCore
import MoireObservatoryScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL sources, the program table and the uniform writers of the lit Moire Observatory drawing (internal; see the
/// file header).
///
/// Range: programs 0 … 9. Cost: the table is expanded once per process. Deterministic.
enum MoireObservatoryShaders {
    // MARK: Programs

    /// The nine part programs in `MoireProgram` order, 0 … 8.
    static let partPrograms: [MoireProgram] = [.board, .frame, .marks, .field, .dial, .stars, .tally, .verdict,
                                               .grating]
    /// The part programs with a moving vertex text of their own; every other one uses `vertex`.
    private static let movingPrograms: [MoireProgram] = [.marks, .dial, .stars, .verdict, .grating]
    /// The backdrop's program, 9.
    static let backdropProgram: Int = MoireProgram.backdrop.rawValue
    /// The order in which a frame draws: the backdrop, the opaque parts in scene order, the translucent gratings last.
    static let programOrder: [Int] = [backdropProgram] + partPrograms.map { $0.rawValue }
    /// The backdrop quad in normalised device coordinates, the shared `Mesh.screenQuad`.
    static let backdropMesh: Mesh = Mesh.screenQuad

    // MARK: Vertex stages

    /// The shared lit vertex stage of programs 0, 1, 3 and 6.
    static let vertex: String = LitProgramUniforms.vertex
    /// The name of `vertex` in error messages.
    static let vertexName: String = "moire-observatory-lit.vert"
    /// The backdrop's vertex stage: a quad already in normalised device coordinates.
    static let backdropVertex: String = RadialBackdropFrame.vertexSource
    /// The name of `backdropVertex` in error messages.
    static let backdropVertexName: String = "moire-observatory-backdrop.vert"

    /// The moving vertex stage `mo_vertex` of `program` (2 marks, 4 dial, 5 stars, 7 verdict, 8 grating), unexpanded;
    /// attributes and varyings are those of `LitProgramUniforms.vertex`, and the grating adds `v_line`. Cost: O(text).
    /// Deterministic.
    static func movingVertex(program: MoireProgram) -> String {
        "precision highp float;\n#define MO_PROGRAM \(program.rawValue)\n#include \"vc/code.glsl\"\n"
            + sizes + vertexDeclarations + vertexFunctions + vertexMain
    }

    /// The name of `movingVertex(program:)` in error messages. Cost: O(1).
    static func movingVertexName(_ program: MoireProgram) -> String { "moire-observatory-\(program).vert" }

    /// The sizes that vertex rules and fragments share, as GLSL constants. Cost: O(text). Deterministic.
    private static var sizes: String {
        """
        const float MO_BAR_WIDTH = \(lit(MoireShading.barWidth));
        const float MO_BALL_RADIUS = \(lit(MoireShading.ballRadius));
        const float MO_BALL_LIMIT = \(lit(MoireShading.ballLimit));

        """
    }

    /// Attributes, uniforms, constants and varyings of `mo_vertex`; no program declares a uniform it does not use.
    private static var vertexDeclarations: String {
        """
        layout(location = 0) in vec3 a_position;
        layout(location = 1) in vec3 a_normal;
        layout(location = 2) in vec2 a_uv;
        uniform mat4 u_mvp;
        uniform vec3 u_eye;
        #if MO_PROGRAM == 2 || MO_PROGRAM == 5 || MO_PROGRAM == 8
        uniform vec4 u_view;        // half width, half height, focal length, short side, in pixels
        uniform vec4 u_grid;        // half sizes of the sky; see the program's fragment
        #endif
        #if MO_PROGRAM == 2
        uniform vec4 u_caps;        // sky cap, ring core, red core, coded
        const float MO_MARK_INNER = \(lit(MoireShading.markInner));
        const float MO_RING_OUTER = \(lit(MoireShading.ringOuter));
        const float MO_SQUARE_OUTER = \(lit(MoireShading.squareOuter));
        const float MO_RING_EDGE = \(lit(MoireShading.ringEdge));
        const float MO_SQUARE_EDGE = \(lit(MoireShading.squareEdge));
        #elif MO_PROGRAM == 4
        uniform vec4 u_centres;     // centre of the rotation dial, centre of the offset dial
        uniform vec4 u_ring;        // pitch, inward factor of the tooth, its edge radius
        uniform vec4 u_chosen;      // raised rotation code, raised offset code, locked
        uniform vec4 u_caps;        // console cap, low sector, raised tint, coded
        #elif MO_PROGRAM == 5
        uniform vec4 u_sizes;       // cap limit, small factor, outer radius of a star, radius of a ball
        uniform vec2 u_shares;      // share of the codes 0 ... 3, of the codes 4 ... 7
        const float MO_MAST_RADIUS = \(lit(MoireShading.mastRadius));
        const float MO_CUBE_REACH = \(lit(2.0.squareRoot()));
        const float MO_LEAST_SHARE = \(lit(MoireShading.leastShare));
        #elif MO_PROGRAM == 7
        uniform vec4 u_levels;      // kind, level or cap, share, hoop core
        uniform vec3 u_centre;      // the hoop's centre
        const float MO_LEAST_SHARE = \(lit(MoireShading.leastShare));
        #elif MO_PROGRAM == 8
        uniform vec4 u_normal;      // a, b, length of (a, b), tag weight
        uniform vec4 u_motion;      // cos and sin of the turn, slide, weight
        uniform vec4 u_line;        // line pixels, line limit, fade floor, bar opacity
        uniform vec4 u_levels;      // bar level, ball level, sky cap, ball pixels
        const float MO_BAR_DEPTH = \(lit(MoireShading.barDepth));
        const float MO_BALL_INSET = \(lit(MoireShading.ballInset));
        const float MO_PLANE_BASE = \(lit(MoireShading.planeBase));
        const float MO_PLANE_STEP = \(lit(MoireShading.planeStep));
        out vec4 v_line;            // offset (x, y) from the middle, units per pixel, place along the bar
        #endif
        out vec3 v_normal;
        out vec3 v_toViewer;
        out vec2 v_uv;
        out vec3 v_world;

        """
    }

    /// The `mo_` functions of the vertex stage, each compiled only where its uniforms are declared.
    private static let vertexFunctions: String = """
    #if MO_PROGRAM == 2 || MO_PROGRAM == 5
    // The sky point nearest to p, in world units.
    vec2 mo_skyPoint(vec2 p) {
        return floor(p + u_grid.xy + 0.5) - u_grid.xy;
    }
    // World units of one pixel at p: clip w / focal length.
    float mo_pixel(vec3 p) {
        return (u_mvp * vec4(p, 1.0)).w / u_view.z;
    }
    #endif
    #if MO_PROGRAM == 8
    // World units of one pixel across the unit direction n of a plane z = const, at world position p.
    float mo_unitsPerPixel(vec3 p, vec2 n) {
        vec4 c = u_mvp * vec4(p, 1.0);
        vec2 q = c.xy / c.w;
        vec2 jx = (vec2(u_mvp[0][0], u_mvp[0][1]) - q * u_mvp[0][3]) / c.w * u_view.xy;
        vec2 jy = (vec2(u_mvp[1][0], u_mvp[1][1]) - q * u_mvp[1][3]) / c.w * u_view.xy;
        float det = jx.x * jy.y - jy.x * jx.y;
        return length(vec2(n.x * jy.y - n.y * jx.y, n.y * jx.x - n.x * jy.x)) / max(abs(det), 1e-9);
    }
    vec2 mo_turned(vec2 v) {
        return vec2(u_motion.x * v.x - u_motion.y * v.y, u_motion.y * v.x + u_motion.x * v.y);
    }
    #endif

    """

    /// The one `main` of the moving vertex stages.
    private static var vertexMain: String {
        """
        void main() {
            vec3 p = a_position;
            int code = vc_vertexCode(a_uv.x, \(MoirePartCodes.scale));
            bool hidden = false;
        #if MO_PROGRAM == 2
            if (u_caps.w > 0.5) {
                vec2 centre = mo_skyPoint(p.xy);
                float outer = code == 1 ? MO_SQUARE_OUTER : MO_RING_OUTER;
                float edge = code == 1 ? MO_SQUARE_EDGE : MO_RING_EDGE;
                float width = max(outer - MO_MARK_INNER, min(u_grid.w, u_grid.z * mo_pixel(vec3(centre, 0.0))));
                if (distance(p.xy, centre) < edge) {
                    p.xy = centre + (p.xy - centre) * (outer - width) / MO_MARK_INNER;
                }
            }
        #elif MO_PROGRAM == 4
            if (u_caps.w > 0.5 && code == int(u_chosen.y + 0.5) && distance(p.xy, u_centres.zw) < u_ring.z) {
                p.xy = u_centres.zw + (p.xy - u_centres.zw) * u_ring.y;
            }
        #elif MO_PROGRAM == 5
            vec2 centre = mo_skyPoint(p.xy);
            float pixel = mo_pixel(vec3(centre, p.z));
            int shape = code > 3 ? code - 4 : code;
            float grown = 1.0;
            if (shape == 0) {
                grown = max(1.0, u_grid.w * pixel / 2.0 / MO_MAST_RADIUS);
            } else {
                float least = min(u_sizes.x, u_grid.z * u_view.w * pixel);
                float factor = shape == 1 ? 1.0 : u_sizes.y;
                float radius = shape == 1 ? u_sizes.z : (shape == 2 ? u_sizes.w : u_sizes.w * MO_CUBE_REACH);
                grown = max(1.0, factor * least / radius);
            }
            float share = code > 3 ? u_shares.y : u_shares.x;
            p.xy = centre + (p.xy - centre) * grown * share;
            hidden = share < MO_LEAST_SHARE;
        #elif MO_PROGRAM == 7
            if (u_levels.x > 1.5) { p.xy = u_centre.xy + (p.xy - u_centre.xy) * u_levels.z; }
            hidden = u_levels.z < MO_LEAST_SHARE;
        #elif MO_PROGRAM == 8
            v_line = vec4(0.0, 0.0, 1.0, 0.0);
            if (u_grid.w > 0.5 && code < 2) {
                vec2 m = u_normal.xy / u_normal.z;
                vec2 s = p.xy + u_grid.xy;
                float v = dot(u_normal.xy, s);
                float d0 = (v - floor(v + 0.5)) / u_normal.z;
                vec2 middle = code == 0 ? p.xy - d0 * m : floor(s + 0.5) - u_grid.xy;
                vec2 moved = mo_turned(middle + u_motion.z * m);
                vec2 across = mo_turned(m);
                float plane = MO_PLANE_BASE + MO_PLANE_STEP * floor((p.z - MO_PLANE_BASE) / MO_PLANE_STEP + 0.5);
                float g = mo_unitsPerPixel(vec3(moved, plane), across);
                float place = dot(middle, vec2(-m.y, m.x)) / u_grid.z;
                if (code == 0) {
                    float d = max(MO_BAR_WIDTH, min(u_line.y, u_line.x * g));
                    float offset = (d0 < 0.0 ? -0.5 : 0.5) * (d + g);
                    p.xy = moved + offset * across;
                    v_line = vec4(offset, 0.0, g, place);
                } else {
                    float r = max(MO_BALL_RADIUS, min(MO_BALL_LIMIT, u_levels.w * g));
                    vec2 offset = mo_turned(p.xy - middle) * (r + 0.5 * g) / (MO_BALL_RADIUS * MO_BALL_INSET);
                    p = vec3(moved + offset, plane + 0.5 * MO_BAR_DEPTH);
                    v_line = vec4(offset, g, place);
                }
            }
        #endif
            v_normal = a_normal;
            v_toViewer = u_eye - p;
            v_uv = a_uv;
            v_world = p;
            gl_Position = hidden ? vec4(2.0, 2.0, 2.0, 1.0) : u_mvp * vec4(p, 1.0);
        }

        """
    }

    // MARK: Fragment stages

    /// The fragments' precision and shared includes, in dependency order.
    static let header: String = """
    precision highp float;
    #include "vc/lighting.glsl"
    #include "vc/lamp.glsl"
    #include "vc/glass.glsl"
    #include "vc/level.glsl"
    #include "vc/wave.glsl"
    #include "vc/radial.glsl"
    #include "vc/code.glsl"
    #include "vc/fit.glsl"
    #include "vc/color.glsl"

    """

    /// The constants of `MoireShading` as GLSL constants. Cost: O(text). Deterministic.
    private static var constants: String {
        """
        const float MO_TAU = \(lit(2 * Double.pi));
        const vec3 MO_FROSTED = \(GLSLLiteral.vec3(MoireShading.frosted));
        const vec3 MO_STEEL = \(GLSLLiteral.vec3(MoireShading.steel));
        const vec3 MO_SLATE = \(GLSLLiteral.vec3(MoireShading.slate));
        const vec3 MO_RED = \(GLSLLiteral.vec3(MoireShading.red));
        const vec3 MO_BRASS = \(GLSLLiteral.vec3(MoireShading.brass));
        const float MO_LAMP_ALBEDO = \(lit(MoireShading.lampAlbedo));
        const float MO_LOCK_ALBEDO = \(lit(MoireShading.lockAlbedo));
        const float MO_GLYPH_CORE = \(lit(MoireShading.glyphCore));
        const float MO_RAISED_CORE = \(lit(MoireShading.raisedCore));
        const float MO_LOCK_BALL_CORE = \(lit(MoireShading.lockBallCore));
        const float MO_LOCK_CUBE_CORE = \(lit(MoireShading.lockCubeCore));
        const float MO_MAST_CORE = \(lit(MoireShading.mastCore));
        const float MO_FAULT_CORE = \(lit(MoireShading.faultCore));
        const float MO_FREE_CORE = \(lit(MoireShading.freeCore));
        const float MO_USED_CORE = \(lit(MoireShading.usedCore));
        const float MO_HALF_CELL = \(lit(MoireShading.halfCell));

        """
    }

    /// The uniforms of each part program, the varyings and the output; no program declares a uniform it does not use.
    private static let declarations: String = """
    in vec3 v_normal;
    in vec3 v_toViewer;
    in vec2 v_uv;
    in vec3 v_world;
    out vec4 color;
    #if MO_PROGRAM == 0
    uniform vec4 u_grid;        // half sizes of the sky, layer count
    uniform vec4 u_caps;        // board albedo, board cap, sky cap, coded
    uniform vec4 u_window;      // inner, outer, veil, power
    uniform vec3 u_light;       // the fringe light at weight 1
    uniform float u_mix;        // share of the upper setting, 1 at rest
    uniform vec4 u_lower[4];    // per layer a, b, o, p of the lower setting
    uniform vec4 u_upper[4];    // the same of the upper setting
    #elif MO_PROGRAM == 1
    uniform vec4 u_caps;        // lamp albedo, frame cap
    #elif MO_PROGRAM == 2
    uniform vec4 u_caps;        // sky cap, ring core, red core, coded
    uniform vec3 u_light;       // the star light
    #elif MO_PROGRAM == 3
    uniform vec4 u_caps;        // board cap, post cap, layer count, coded
    #elif MO_PROGRAM == 4
    uniform vec4 u_chosen;      // raised rotation code, raised offset code, locked
    uniform vec4 u_caps;        // console cap, low sector, raised tint, coded
    uniform vec3 u_colour;      // the layer's colour
    #elif MO_PROGRAM == 5
    uniform vec4 u_levels;      // star level with the breath, stray level, fault cap, mast cap
    uniform vec2 u_shares;      // share of the codes 0 ... 3, of the codes 4 ... 7
    uniform vec3 u_light;       // the star light
    uniform vec3 u_strayColour; // frosted glass with a share of layer 0
    #elif MO_PROGRAM == 6
    uniform vec4 u_caps;        // console cap, low sector, coded
    #elif MO_PROGRAM == 7
    uniform vec4 u_levels;      // kind, level or cap, share, hoop core
    uniform vec3 u_light;       // the star light
    #elif MO_PROGRAM == 8
    in vec4 v_line;             // offset (x, y) from the middle, units per pixel, place along the bar
    uniform vec4 u_grid;        // half sizes of the sky, longer side, coded
    uniform vec4 u_normal;      // a, b, length of (a, b), tag weight
    uniform vec4 u_motion;      // cos and sin of the turn, slide, weight
    uniform vec4 u_line;        // line pixels, line limit, fade floor, bar opacity
    uniform vec4 u_levels;      // bar level, ball level, sky cap, ball pixels
    uniform vec4 u_wave;        // amplitude, length, beat, period
    uniform vec3 u_colour;      // the layer's colour
    #endif

    """

    /// The `mo_` functions, each compiled only where its uniforms are declared.
    private static let functions: String = """
    vec3 mo_lamp(vec3 c, float core, float cap, vec3 base, vec3 spec) {
        return vc_capLuminance(vc_litLamp(c, MO_LAMP_ALBEDO, base, spec, core), cap);
    }
    #if MO_PROGRAM == 0
    float mo_product(vec4 layers[4], vec2 s, int n) {
        float f = 1.0;
        for (int k = 0; k < 4; k++) {
            if (k < n) {
                float phase = fract((dot(layers[k].xy, s) + layers[k].z) / layers[k].w);
                f *= 0.5 + 0.5 * cos(MO_TAU * phase);
            }
        }
        return f;
    }
    float mo_fringe(vec4 layers[4], vec2 s, int n) {
        vec2 q = floor(s + 0.5);
        float window = 1.0 - smoothstep(u_window.x, u_window.y, distance(s, q));
        float clue = window > 0.0 ? pow(max(mo_product(layers, q, n), 0.0), u_window.w) * window : 0.0;
        return u_window.z * mo_product(layers, s, n) + (1.0 - u_window.z) * clue;
    }
    // The weight on the front face over the sky's own cells, 0 elsewhere.
    float mo_skyWeight() {
        vec2 reach = u_grid.xy + MO_HALF_CELL;
        bool front = v_world.z > -1e-6 && vc_litNormalize(v_normal).z > 0.5;
        if (!front || abs(v_world.x) > reach.x || abs(v_world.y) > reach.y) { return 0.0; }
        vec2 s = v_world.xy + u_grid.xy;
        int n = int(u_grid.z + 0.5);
        float weight = u_mix * mo_fringe(u_upper, s, n);
        if (u_mix < 1.0) { weight += (1.0 - u_mix) * mo_fringe(u_lower, s, n); }
        return weight;
    }
    #endif
    #if MO_PROGRAM == 8
    float mo_edge(float halfWidth, float s, float g) { return clamp(0.5 + (halfWidth - s) / g, 0.0, 1.0); }
    // The opacity of a bar (code 0) or ball (code 1) before the weight.
    float mo_opacity(int code) {
        float g = v_line.z;
        if (code == 0) {
            float d = max(MO_BAR_WIDTH, min(u_line.y, u_line.x * g));
            float fade = clamp(MO_BAR_WIDTH / (u_line.x * g), u_line.z, 1.0);
            return u_line.w * fade * mo_edge(0.5 * d, abs(v_line.x), g);
        }
        float r = max(MO_BALL_RADIUS, min(MO_BALL_LIMIT, u_levels.w * g));
        return u_line.w * mo_edge(r, length(v_line.xy), g);
    }
    float mo_shine() {
        return vc_travellingGain(1.0 / (1.0 + u_wave.x), u_wave.x, u_wave.y, 0.0, v_line.w, u_wave.z, u_wave.w);
    }
    #endif

    """

    /// The one `main` of the part programs: base and highlight, the class of the code, the fit and the encoding.
    private static var main: String {
        """
        void main() {
            vec3 base = vc_litBase(v_normal, v_toViewer, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(v_normal, v_toViewer, u_key, u_specPow, u_specI));
            int code = vc_vertexCode(v_uv.x, \(MoirePartCodes.scale));
            float opacity = 1.0;
            vec3 c;
        #if MO_PROGRAM == 0
            c = vc_capLuminance(vc_litLamp(MO_SLATE, u_caps.x, base, spec, 0.0), u_caps.y);
            if (u_caps.w > 0.5 && code == 0) { c = vc_capLuminance(c + u_light * mo_skyWeight(), u_caps.z); }
        #elif MO_PROGRAM == 1
            c = vc_capLuminance(vc_litLamp(MO_BRASS, u_caps.x, base, spec, 0.0), u_caps.y);
        #elif MO_PROGRAM == 2
            bool forbidden = u_caps.w > 0.5 && code == 1;
            c = mo_lamp(forbidden ? MO_RED : u_light, forbidden ? u_caps.z : u_caps.y, u_caps.x, base, spec);
        #elif MO_PROGRAM == 3
            float part = u_caps.w > 0.5 ? float(code) / u_caps.z : 0.0;
            c = mo_lamp(MO_FROSTED, 0.0, u_caps.x + (u_caps.y - u_caps.x) * part * part, base, spec);
        #elif MO_PROGRAM == 4
            bool coded = u_caps.w > 0.5;
            if (coded && (code == int(u_chosen.x + 0.5) || code == int(u_chosen.y + 0.5))) {
                c = mo_lamp(vc_glassTint(MO_FROSTED, u_colour, u_caps.z), MO_RAISED_CORE, u_caps.x, base, spec);
            } else if (coded && (code == 8 || code == 15)) {
                c = mo_lamp(u_colour, MO_GLYPH_CORE, u_caps.x, base, spec);
            } else if (coded && code == 16 && u_chosen.z > 0.5) {
                c = vc_capLuminance(vc_litLamp(MO_STEEL, MO_LOCK_ALBEDO, base, spec, MO_LOCK_CUBE_CORE), u_caps.x);
            } else if (coded && code == 16) {
                c = mo_lamp(MO_FROSTED, MO_LOCK_BALL_CORE, u_caps.x, base, spec);
            } else {
                c = mo_lamp(MO_STEEL, 0.0, u_caps.y, base, spec);
            }
        #elif MO_PROGRAM == 5
            float share = code > 3 ? u_shares.y : u_shares.x;
            int shape = code > 3 ? code - 4 : code;
            if (shape == 1) {
                c = vc_litLevelled(u_light, u_levels.x * share);
            } else if (shape == 2) {
                c = vc_litLevelled(u_strayColour, u_levels.y * share);
            } else if (shape == 3) {
                c = mo_lamp(MO_RED, MO_FAULT_CORE, u_levels.z * share, base, spec);
            } else {
                c = mo_lamp(MO_FROSTED, MO_MAST_CORE, u_levels.w * share, base, spec);
            }
        #elif MO_PROGRAM == 6
            if (u_caps.z > 0.5 && code == 1) {
                c = mo_lamp(MO_FROSTED, MO_USED_CORE, u_caps.x, base, spec);
            } else if (u_caps.z > 0.5 && code == 2) {
                c = mo_lamp(MO_RED, MO_USED_CORE, u_caps.x, base, spec);
            } else {
                c = mo_lamp(MO_FROSTED, MO_FREE_CORE, u_caps.y, base, spec);
            }
        #elif MO_PROGRAM == 7
            if (u_levels.x < 1.5) {
                c = vc_litLevelled(u_light, u_levels.y * u_levels.z);
            } else {
                c = mo_lamp(u_levels.x < 2.5 ? MO_FROSTED : MO_RED, u_levels.w, u_levels.y * u_levels.z, base, spec);
            }
        #else
            if (u_grid.w < 0.5) {
                opacity = u_line.w * u_motion.w;
                c = vc_litLevelled(u_colour, u_levels.x);
            } else if (code == 0) {
                opacity = mo_opacity(code) * u_motion.w;
                c = vc_litLevelled(u_colour, u_levels.x * mo_shine());
            } else if (code == 1) {
                opacity = mo_opacity(code) * u_motion.w;
                c = vc_litLevelled(u_colour, u_levels.y);
            } else {
                opacity = u_normal.w;
                c = mo_lamp(u_colour, MO_GLYPH_CORE, u_levels.z, base, spec);
            }
        #endif
            color = vec4(vc_srgbEncode(vc_fitLuminance(c)) * opacity, opacity);
        }

        """
    }

    /// The backdrop's uniforms and colour: the palette's radial gradient, sRGB-encoded (twin
    /// `MoireShading.backdropColour`; its channels are at most 0.05, so no fit is needed).
    private static let backdropFunction: String = """
    uniform vec3 u_inner;
    uniform vec3 u_outer;
    uniform vec2 u_radial;      // radius, falloff
    vec3 mo_backdrop(float q) {
        return vc_srgbEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
    }

    """

    /// The fragment stage of `program`, unexpanded: a part program, or the shared radial frame for `.backdrop`.
    /// Cost: O(text). Deterministic.
    static func fragment(program: MoireProgram) -> String {
        let start: String = header + "#define MO_PROGRAM \(program.rawValue)\n"
        guard program != .backdrop else {
            return RadialBackdropFrame.fragmentSource(prefix: start + backdropFunction, colour: "mo_backdrop(q)")
        }
        return start + LitProgramUniforms.lightDeclarations + declarations + sizes + constants + functions + main
    }

    /// The name of `fragment(program:)` in error messages, "moire-observatory-<program>.frag". Cost: O(1).
    static func fragmentName(program: MoireProgram) -> String { "moire-observatory-\(program).frag" }

    /// A Double as a GLSL float literal.
    private static func lit(_ value: Double) -> String { GLSLLiteral.float(value) }

    // MARK: Table

    /// The ten expanded programs by class: `partPrograms` and the backdrop, merged from one call of the shared table
    /// per vertex text. A moving stage whose include cannot be expanded keeps its include line. A program is compiled
    /// only when a part of its class is first drawn. Cost: one expansion per program, once per process. Deterministic.
    static let table: [Int: LitProgramSource] = {
        var table: [Int: LitProgramSource] = rows(
            partPrograms.filter { !movingPrograms.contains($0) }, vertex: vertex, vertexName: vertexName,
            backdrop: LitBackdropProgram(program: backdropProgram, vertex: backdropVertex,
                                         vertexName: backdropVertexName, fragment: fragment(program: .backdrop),
                                         fragmentName: fragmentName(program: .backdrop)))
        for program in movingPrograms {
            let name: String = movingVertexName(program)
            let source: String = movingVertex(program: program)
            let text: String = (try? LitProgramSource.expandIncludes(source, named: name)) ?? source
            table.merge(rows([program], vertex: text, vertexName: name)) { first, _ in first }
        }
        return table
    }()

    /// One call of the shared table: `programs` on one vertex text, and the backdrop when given.
    private static func rows(_ programs: [MoireProgram], vertex: String, vertexName: String,
                             backdrop: LitBackdropProgram? = nil) -> [Int: LitProgramSource] {
        LitProgramSource.table(
            programs: programs.map { $0.rawValue }, vertex: vertex, vertexName: vertexName,
            fragment: { (index: Int) -> String in
                MoireProgram(rawValue: index).map { fragment(program: $0) } ?? ""
            },
            fragmentName: { (index: Int) -> String in name(classIndex: index) }, backdrop: backdrop)
    }

    /// The fragment name of class `index`, or the unknown class's.
    private static func name(classIndex index: Int) -> String {
        MoireProgram(rawValue: index).map { fragmentName(program: $0) } ?? "moire-observatory-unknown.frag"
    }

    /// The program of class `classIndex` for `LitPartDrawing`. Never throws: a class outside 0 … 9 gets the shared
    /// `#error` program and a failed expansion the unexpanded text, so the build fails and the flat fallback draws.
    /// Cost: O(1) after the first use. Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        LitProgramSource.lookup(table, classIndex: classIndex, game: "Moire Observatory", vertex: vertex,
                                vertexName: vertexName, fragmentName: name(classIndex: classIndex))
    }

    // MARK: Uniform writers

    /// Writes the light and every uniform of the part `state` that comes from look, palette and variety to the bound
    /// `program`: all but those of `setState` and `setBeat`. An uncoded stars part gets the line width and cap share 0,
    /// so nothing of it is enlarged. A uniform the compiler removed is skipped. Call after `use()`.
    ///
    /// Range: `levels` are the look's for the contrast mode. Cost: O(1). Deterministic.
    @MainActor
    static func setLook(_ program: ShaderProgram, look: MoireLook, levels: MoireLevels, palette: MoirePalette,
                        variety: MoireVariety, state: MoirePartState) {
        LitProgramUniforms.setLight(program, look.light)
        let colours: [SIMD3<Double>] = look.colours(palette)
        let layer: SIMD3<Double> = colours[min(max(state.index, 0), 3)]
        let starLight: SIMD3<Double> = colours[4]
        let half: SIMD2<Double> = state.halfSize
        let coded: Double = state.coded ? 1 : 0
        switch state.kind {
        case .board:
            let fringe: Double = levels.fringeLevel * variety.fringeGlow
            program.setIfPresent("u_caps", vec4(look.boardAlbedo, levels.boardCap, levels.skyCap, coded))
            program.setIfPresent("u_window", vec4(look.windowInner, look.windowOuter, look.fringeVeil,
                                                  Double(look.fringePower)))
            program.setIfPresent("u_light", LitShading.levelled(starLight, luminance: fringe))
        case .frame:
            program.setIfPresent("u_caps", vec4(MoireShading.lampAlbedo, levels.frameCap, 0, 0))
        case .marks:
            program.setIfPresent("u_grid", vec4(half.x, half.y, look.linePixels, MoireShading.ringLimit))
            program.setIfPresent("u_caps", vec4(levels.skyCap, MoireShading.ringCore, MoireShading.redCore, coded))
            program.setIfPresent("u_light", starLight)
        case .field:
            program.setIfPresent("u_caps", vec4(levels.boardCap, levels.postCap, Double(state.layerCount), coded))
        case .dial:
            program.setIfPresent("u_ring", vec4(state.pitch, look.toothInner / MoireShading.dialInner,
                                                MoireShading.toothEdge * state.pitch, 0))
            program.setIfPresent("u_caps", vec4(levels.consoleCap, levels.sectorLow, MoireShading.raisedTint, coded))
            program.setIfPresent("u_colour", layer)
        case .stars:
            program.setIfPresent("u_grid", vec4(half.x, half.y, look.capShare * coded, look.linePixels * coded))
            program.setIfPresent("u_sizes", vec4(look.capLimit, MoireShading.capSmall, MoireShading.starOuter,
                                                 MoireShading.ballCapRadius))
            program.setIfPresent("u_light", starLight)
            program.setIfPresent("u_strayColour", GlassShading.tint(white: MoireShading.frosted, colour: colours[0],
                                                                    share: MoireShading.strayTint))
        case .tally:
            program.setIfPresent("u_caps", vec4(levels.consoleCap, levels.sectorLow, coded, 0))
        case .verdict:
            let level: Double = state.verdict == .rods ? levels.rodLevel : levels.skyCap
            program.setIfPresent("u_levels", vec4(Double(state.verdict.rawValue), level, state.share,
                                                  MoireShading.hoopCore))
            program.setIfPresent("u_light", starLight)
        case .grating:
            program.setIfPresent("u_line", vec4(look.linePixels, look.lineLimit, look.fadeFloor, look.barAlpha))
            program.setIfPresent("u_levels", vec4(levels.barLevel, levels.ballLevel, levels.skyCap,
                                                  MoireShading.ballPixels))
            program.setIfPresent("u_colour", layer)
        }
    }

    /// Writes the view and the state uniforms of the part `state`: `u_view`, `u_grid` of board and grating, `u_mix`,
    /// `u_lower`, `u_upper`, `u_centres`, `u_chosen`, `u_shares`, `u_normal`, `u_motion` and `u_centre`; the only ones
    /// that change within a change, besides the verdict's share of `setLook`. Call after `use()`.
    ///
    /// Range: any state and view. Cost: O(1). Deterministic.
    @MainActor
    static func setState(_ program: ShaderProgram, state: MoirePartState, view: MoireView) {
        let half: SIMD2<Double> = state.halfSize
        let pixels: SIMD4<Float> = vec4(Double(max(view.width, 1)) / 2, Double(max(view.height, 1)) / 2, view.focal,
                                        view.shortSide)
        switch state.kind {
        case .board:
            program.setIfPresent("u_grid", vec4(half.x, half.y, Double(state.layerCount), 0))
            program.setIfPresent("u_mix", state.mix)
            program.setIfPresent("u_lower", vec4Floats: rows(state.lowerPhases))
            program.setIfPresent("u_upper", vec4Floats: rows(state.upperPhases))
        case .marks:
            program.setIfPresent("u_view", pixels)
        case .dial:
            program.setIfPresent("u_centres", vec4(state.rotationCentre.x, state.rotationCentre.y,
                                                   state.offsetCentre.x, state.offsetCentre.y))
            program.setIfPresent("u_chosen", vec4(Double(state.raisedRotation), Double(state.raisedOffset),
                                                  state.locked ? 1 : 0, 0))
        case .stars:
            program.setIfPresent("u_view", pixels)
            program.setIfPresent("u_shares", SIMD2<Float>(1, Float(state.share)))
        case .verdict:
            program.setIfPresent("u_centre", SIMD3<Double>(state.verdictCentre.x, state.verdictCentre.y,
                                                           state.verdictCentre.z))
        case .grating:
            let normal: SIMD2<Double> = state.normal
            let length: Double = (normal.x * normal.x + normal.y * normal.y).squareRoot()
            program.setIfPresent("u_view", pixels)
            program.setIfPresent("u_grid", vec4(half.x, half.y, state.longerSide, state.coded ? 1 : 0))
            program.setIfPresent("u_normal", vec4(normal.x, normal.y, length, state.tagWeight))
            program.setIfPresent("u_motion", vec4(cos(state.turn), sin(state.turn), state.slide, state.weight))
        case .frame, .field, .tally:
            break
        }
    }

    /// Writes what follows the beat: `u_wave` of a grating and `u_levels` of the stars, with the breath in the star
    /// level. `beat` is a frame index, never a clock; it is reduced modulo the variety's period here. Call after
    /// `use()`.
    ///
    /// Range: any beat. Cost: O(1). Deterministic.
    @MainActor
    static func setBeat(_ program: ShaderProgram, look: MoireLook, levels: MoireLevels, variety: MoireVariety,
                        state: MoirePartState, beat: Int) {
        let period: Int = look.beatPeriod(variety: variety)
        let reduced: Int = TravellingWave.reducedBeat(beat, period: period)
        switch state.kind {
        case .grating:
            program.setIfPresent("u_wave", vec4(look.shimmerAmplitude * variety.shimmer, MoireShading.shimmerLength,
                                                Double(reduced), Double(period)))
        case .stars:
            let breath: Double = MoireShading.breath(look: look, beat: reduced, period: period)
            program.setIfPresent("u_levels", vec4(levels.starLevel * breath, levels.strayLevel, levels.faultCap,
                                                  levels.mastCap))
        case .board, .frame, .marks, .field, .dial, .tally, .verdict:
            break
        }
    }

    /// Writes the backdrop's frame (`centre` and `halfDiagonal` in pixels) and the palette's gradient, black with
    /// increased contrast. Call after `use()`. Cost: O(1). Deterministic.
    @MainActor
    static func setBackdrop(_ program: ShaderProgram, look: MoireLook, palette: MoirePalette, increasedContrast: Bool,
                            centre: SIMD2<Float>, halfDiagonal: Float) {
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
        RadialBackdropFrame.setGradient(program, look.backdrop(palette, increasedContrast: increasedContrast),
                                        inner: "u_inner", outer: "u_outer", shape: "u_radial")
    }

    /// Four rows a, b, o, p flattened for a `vec4[4]` uniform; a missing row is (0, 0, 0, 1).
    private static func rows(_ phases: [SIMD4<Double>]) -> [Float] {
        var values: [Float] = []
        values.reserveCapacity(16)
        for layer in 0..<4 {
            let row: SIMD4<Double> = layer < phases.count ? phases[layer] : SIMD4<Double>(0, 0, 0, 1)
            values += [Float(row.x), Float(row.y), Float(row.z), Float(row.w)]
        }
        return UniformArrayPadding.padded(values, count: 16)
    }

    /// Four Doubles rounded once to a GL vector.
    private static func vec4(_ x: Double, _ y: Double, _ z: Double, _ w: Double) -> SIMD4<Float> {
        SIMD4<Float>(Float(x), Float(y), Float(z), Float(w))
    }
}
#endif
