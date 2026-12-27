// PendulumTimeglassShaders — feature R03-G19-05 T-R03G1905-013, -017, -021, -025 (agent D) (FR-R03G1905-001 … 008;
// contracts/shaders.md; research D3 … D6). The GLSL ES 3.00 sources of the lit Pendulum Timeglass drawing and the
// writers of their uniforms. One fragment text holds the seven part programs; `#define PT_PROGRAM` (the raw value of
// `TimeglassProgram`: 0 machinery, 1 marks, 2 dial, 3 echoes, 4 pendulum, 5 cursor, 6 verdict) selects the uniforms,
// the functions and the one `main`. Program 7 is the backdrop, the shared radial frame around `pt_backdrop`. Look
// values, states, τ and the beat are uniforms, never defines: a transition, a beat or a look change recompiles nothing.
//
// Vertex stages: programs 0 … 3 and 6 use `LitProgramUniforms.vertex`. Programs 4 and 5 use `deformingVertex`, the twin
// of `TimeglassShading.deformed`, one text each: the pendulum's shadow, bob and tag move by Δ in x and its rod is
// sheared about the pivot with the width gain g (amendment A4); the cursor's rail slides in z and its pointers turn
// about their dials. At rest, and for a part without codes, the branch is skipped, so the compiled positions stay.
//
// Shading, in linear light, term by term the twin `TimeglassShading.linear`; `pt_dim`, `pt_brass`, `pt_emission` and
// `pt_echo` only compose shared functions. An echo's tick is read from its undeformed world z (the band rule of
// `TimeglassPartCodes.echoTick`). A code past its runs, and every code of an uncoded part, takes the part's
// non-emitting class, as `TimeglassShading.partClass` gives it.
//
// The game source defines only `pt_` functions and `PT_` constants; every `vc_` function comes from the shared library
// (row pt-no-vc-copy). The constants have one owner, `TimeglassShading`, and are written through `GLSLLiteral`; the two
// shares its class formulas write in place (0.5 of the shadow, 0.8 of the contact's red) are written in place here too.
//
// Uniform vectors without `u_mvp`: 10, 15, 19, 18, 16, 10, 14 and 5 (programs 0 … 7); the limit is 32.
//
// Highlight — feature R03-G19-06 T-R03G1906-032 (agent G) (FR-R03G1906-008; research D11; contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/interaction.md §Shader surface): two more program classes
// draw the selected pendulum, 8 its dial (`PT_PROGRAM` 2) and 9 its pendulum part (`PT_PROGRAM` 4, on the deforming
// vertex text of class 4). Each is the text of its base class with `#define PT_HIGHLIGHT` and `vc/highlight.glsl` after
// `PT_PROGRAM`, the three uniforms of `HighlightUniforms`, `pt_highlightRole` and `pt_highlighted` (twins of
// `TimeglassShading.highlightRole` and of the highlight of `TimeglassShading.linear`) and `highlightLines` in `main`
// between the class colour and the fit. The added text is interpolated and empty for classes 0 … 7, so their texts are
// those of R03-G19-05 byte for byte. `partPrograms`, `programOrder` and `table` hold the eight recorded programs only;
// `drawOrder` and `variantTable` hold the variants (amendment A1). Vectors 19 + 3 = 22 and 16 + 3 = 19.
#if os(iOS)
import Foundation
import PendulumTimeglassCore
import PendulumTimeglassScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL sources, the program table and the uniform writers of the lit Pendulum Timeglass drawing (internal; see the
/// file header).
///
/// Range: classes 0 … 9 (programs 0 … 7, highlight variants 8 and 9). Cost: each table is expanded once per process.
/// Deterministic.
enum PendulumTimeglassShaders {
    // MARK: Programs

    /// The seven part programs in `TimeglassProgram` order, 0 … 6.
    static let partPrograms: [Int] = [TimeglassProgram.machinery, .marks, .dial, .echoes, .pendulum, .cursor,
                                      .verdict].map { $0.rawValue }
    /// The part programs with a deforming vertex text of their own; every other one uses `vertex`.
    private static let deformingPrograms: [TimeglassProgram] = [.pendulum, .cursor]
    /// The backdrop's program, 7.
    static let backdropProgram: Int = TimeglassProgram.backdrop.rawValue
    /// The recorded programs in the order in which a frame draws them: the backdrop, then the parts. Every part is
    /// opaque and depth tested, so the order of the parts changes overdraw only. A frame passes `drawOrder`.
    static let programOrder: [Int] = [TimeglassProgram.backdrop, .machinery, .dial, .echoes, .marks, .pendulum,
                                      .cursor, .verdict].map { $0.rawValue }
    /// The backdrop quad in normalised device coordinates, the shared `Mesh.screenQuad`.
    static let backdropMesh: Mesh = Mesh.screenQuad

    // MARK: Highlight variants (R03-G19-06)

    /// The dial program with `PT_HIGHLIGHT`: the dial of the selected pendulum.
    static let dialHighlightProgram: Int = 8
    /// The pendulum program with `PT_HIGHLIGHT`: the pendulum part of the selected pendulum.
    static let pendulumHighlightProgram: Int = 9
    /// The highlight variant classes 8 and 9.
    static let highlightPrograms: [Int] = [dialHighlightProgram, pendulumHighlightProgram]

    /// The class order of a frame: `programOrder` with each variant right after its base class: 7, 0, 2, 8, 3, 1, 4, 9,
    /// 5, 6. The shared drawing does not draw a class that is missing here.
    ///
    /// Range: every class once. Cost: built once. Deterministic.
    static let drawOrder: [Int] = {
        var order: [Int] = []
        for program in programOrder {
            order.append(program)
            if let variant = highlightVariant(of: program) { order.append(variant) }
        }
        return order
    }()

    /// The highlight variant of `classIndex`: dial 2 → 8, pendulum 4 → 9; nil when it has none (the variants included).
    /// Range: any integer. Cost: O(1). Deterministic.
    static func highlightVariant(of classIndex: Int) -> Int? {
        switch classIndex {
        case TimeglassProgram.dial.rawValue: return dialHighlightProgram
        case TimeglassProgram.pendulum.rawValue: return pendulumHighlightProgram
        default: return nil
        }
    }

    /// The program a highlight variant shades as: 8 → dial, 9 → pendulum; nil for every other class.
    /// Range: any integer. Cost: O(1). Deterministic.
    static func highlightBase(of classIndex: Int) -> TimeglassProgram? {
        switch classIndex {
        case dialHighlightProgram: return .dial
        case pendulumHighlightProgram: return .pendulum
        default: return nil
        }
    }

    // MARK: Vertex stages

    /// The shared lit vertex stage of programs 0 … 3 and 6.
    static let vertex: String = LitProgramUniforms.vertex
    /// The name of `vertex` in error messages.
    static let vertexName: String = "pendulum-timeglass-lit.vert"
    /// The backdrop's vertex stage: a quad already in normalised device coordinates.
    static let backdropVertex: String = RadialBackdropFrame.vertexSource
    /// The name of `backdropVertex` in error messages.
    static let backdropVertexName: String = "pendulum-timeglass-backdrop.vert"

    /// The deforming vertex stage of `program` (4 pendulum, 5 cursor), unexpanded; attributes and varyings are those of
    /// `LitProgramUniforms.vertex`. Cost: O(text). Deterministic.
    static func deformingVertex(program: TimeglassProgram) -> String {
        """
        precision highp float;
        #define PT_PROGRAM \(program.rawValue)
        #include "vc/code.glsl"
        layout(location = 0) in vec3 a_position;
        layout(location = 1) in vec3 a_normal;
        layout(location = 2) in vec2 a_uv;
        uniform mat4 u_mvp;
        uniform vec3 u_eye;
        #if PT_PROGRAM == 4
        uniform vec3 u_pendulum;  // pendulum, locked, coded
        uniform vec4 u_rod;       // pivot x, reach d, shift, width gain g
        const float PT_PIVOT_Y = \(lit(TimeglassShading.pivotHeight));
        const float PT_ROD_SPAN = \(lit(TimeglassShading.rodSpan));
        #else
        uniform vec4 u_cursor;    // slide, sin(turn), cos(turn), pendulum count
        uniform vec2 u_centres;   // the first dial centre's x, the dials' z
        #endif
        out vec3 v_normal;
        out vec3 v_toViewer;
        out vec2 v_uv;
        out vec3 v_world;
        void main() {
            vec3 p = a_position;
            vec3 n = a_normal;
            int code = vc_vertexCode(a_uv.x, \(TimeglassPartCodes.scale));
        #if PT_PROGRAM == 4
            if (u_pendulum.z > 0.5 && u_rod.z != 0.0) {
                if (code == 1) {
                    float w = (PT_PIVOT_Y - p.y) / PT_ROD_SPAN;  // not clamped over the caps (A4)
                    float offset = p.x - (u_rod.x + u_rod.y * w);
                    p.x = u_rod.x + (u_rod.y + u_rod.z) * w + offset * u_rod.w;
                    float slope = -((u_rod.y + u_rod.z) - u_rod.w * u_rod.y) / PT_ROD_SPAN;
                    n = vec3(n.x / u_rod.w, n.y - n.x * slope / u_rod.w, n.z);
                } else {
                    p.x += u_rod.z;
                }
            }
        #else
            if (u_cursor.w > 0.5) {
                if (code == 0) {
                    p.z += u_cursor.x;
                } else {
                    vec2 centre = vec2(u_centres.x + float(code - 1), u_centres.y);
                    vec2 d = p.xz - centre;
                    p.xz = centre + vec2(d.x * u_cursor.z - d.y * u_cursor.y, d.y * u_cursor.z + d.x * u_cursor.y);
                    n.xz = vec2(n.x * u_cursor.z - n.z * u_cursor.y, n.z * u_cursor.z + n.x * u_cursor.y);
                }
            }
        #endif
            v_normal = n;
            v_toViewer = u_eye - p;
            v_uv = a_uv;
            v_world = p;
            gl_Position = u_mvp * vec4(p, 1.0);
        }

        """
    }

    /// The name of `deformingVertex(program:)` in error messages. Cost: O(1).
    static func deformingVertexName(_ program: TimeglassProgram) -> String { "pendulum-timeglass-\(program).vert" }

    // MARK: Fragment stages

    /// The fragments' precision and shared includes, in dependency order.
    static let header: String = """
    precision highp float;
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

    /// The constants of `TimeglassShading` as GLSL constants. Cost: O(text). Deterministic.
    private static var constants: String {
        """
        const vec3 PT_BRASS = \(GLSLLiteral.vec3(TimeglassShading.brass));
        const vec3 PT_STEEL = \(GLSLLiteral.vec3(TimeglassShading.steel));
        const vec3 PT_FROSTED = \(GLSLLiteral.vec3(TimeglassShading.frosted));
        const vec3 PT_SAND = \(GLSLLiteral.vec3(TimeglassShading.sand));
        const vec3 PT_SLATE = \(GLSLLiteral.vec3(TimeglassShading.slate));
        const vec3 PT_RED = \(GLSLLiteral.vec3(TimeglassShading.red));
        const float PT_LAMP_ALBEDO = \(lit(TimeglassShading.lampAlbedo));
        const float PT_CAP = \(lit(TimeglassShading.cap));
        const float PT_BED_CAP = \(lit(TimeglassShading.bedCap));
        const float PT_SHADOW_CAP = \(lit(TimeglassShading.shadowCap));
        const float PT_RIM_POWER = \(lit(TimeglassShading.rimPower));
        const float PT_RIM_INTENSITY = \(lit(TimeglassShading.rimIntensity));
        const float PT_FILM_FLOOR = \(lit(TimeglassShading.filmFloor));
        const float PT_FILM_SPAN = \(lit(TimeglassShading.filmSpan));
        const float PT_BAND_ORIGIN = \(lit(TimeglassShading.bandOrigin));
        const float PT_TICK_PITCH = \(lit(TimeglassShading.tickPitch));

        """
    }

    /// The uniforms of each part program, the varyings and the output; no program declares a uniform it does not use.
    private static let declarations: String = """
    in vec3 v_normal;
    in vec3 v_toViewer;
    in vec2 v_uv;
    in vec3 v_world;
    out vec4 color;
    uniform vec4 u_cores;       // bed, brass, steel, dim
    #if PT_PROGRAM == 0
    uniform vec4 u_albedo;      // bed, brass, steel, bob tint
    uniform float u_class;      // 0 bed, 1 brass, 2 rail
    #elif PT_PROGRAM == 1
    uniform vec4 u_palette[4];  // linear colour of pendulum k, luminance
    uniform vec4 u_levels;      // present, mark, ring, slot gain
    uniform vec4 u_onMark;      // on-mark weight of pendulum k
    uniform float u_count;      // coded badges
    #elif PT_PROGRAM == 2
    uniform vec4 u_palette[4];
    uniform vec4 u_albedo;
    uniform vec4 u_levels;
    uniform vec4 u_echo;        // sand tint, glass tint, echo share, held core
    uniform vec4 u_held[2];     // held flag of slot 0 ... 7
    uniform vec4 u_dial;        // pendulum, loop (-1 uncoded), slot of a, slot of a + 1
    uniform float u_share;      // share of the step
    #elif PT_PROGRAM == 3
    uniform vec4 u_palette[4];
    uniform vec4 u_levels;
    uniform vec4 u_ghost;       // life, curve, floor, echo opacity
    uniform vec4 u_echo;
    uniform vec4 u_wave;        // pulse length, pulse amplitude, rhythm amplitude, beat period
    uniform vec3 u_night;       // the backdrop's inner colour
    uniform vec4 u_stack;       // pendulum, tau, horizon, beat
    #elif PT_PROGRAM == 4
    uniform vec4 u_palette[4];
    uniform vec4 u_albedo;
    uniform vec4 u_film;        // min, max, index, share
    uniform vec3 u_pendulum;    // pendulum, locked, coded
    #elif PT_PROGRAM == 6
    uniform vec4 u_palette[4];
    uniform vec4 u_levels;
    uniform vec2 u_verdict;     // 1 synced or 2 contact, coded rings
    #endif

    """

    /// The `pt_` functions, each compiled only where its uniforms are declared.
    private static let functions: String = """
    vec3 pt_dim(vec3 c, float core, vec3 base, vec3 spec) {
        return vc_capLuminance(vc_litLamp(c, PT_LAMP_ALBEDO, base, spec, core), PT_CAP);
    }
    #if PT_PROGRAM == 0 || PT_PROGRAM == 2 || PT_PROGRAM == 4
    vec3 pt_brass(vec3 base, float shine) {
        return vc_litLamp(PT_BRASS, u_albedo.y, base, vec3(0.0), u_cores.y) + PT_BRASS * shine;
    }
    #endif
    #if PT_PROGRAM == 1 || PT_PROGRAM == 2 || PT_PROGRAM == 3 || PT_PROGRAM == 4 || PT_PROGRAM == 6
    vec3 pt_colour(int pendulum) {
        return u_palette[clamp(pendulum, 0, 3)].rgb;
    }
    #endif
    #if PT_PROGRAM == 1 || PT_PROGRAM == 3 || PT_PROGRAM == 6
    vec3 pt_emission(vec3 c, float level) {
        return vc_litLevelled(c, level);
    }
    #endif
    #if PT_PROGRAM == 2
    bool pt_held(int code) {
        bool held = false;
        for (int s = 0; s < 8; s++) {
            if (s == code) { held = u_held[s / 4][s % 4] > 0.5; }
        }
        return held;
    }
    float pt_slotGain(int code) {
        float use = 0.0;
        if (code == int(u_dial.z + 0.5)) { use += 1.0 - u_share; }
        if (code == int(u_dial.w + 0.5)) { use += u_share; }
        return 1.0 + (u_levels.w - 1.0) * use;
    }
    #endif
    #if PT_PROGRAM == 3
    vec3 pt_echo(vec3 c, float t, vec3 base, vec3 spec) {
        float tau = u_stack.y;
        float sand = vc_ghostPast(t, tau);
        float age = abs(t - tau);
        float presence = vc_ghostPresence(t, tau);
        float weight = vc_ghostWeight(age, u_ghost.x, u_ghost.y, u_ghost.z, u_ghost.w);
        float x = t / max(u_stack.z, 1.0);
        float pulse = vc_travellingGain(1.0, u_wave.y * sand, u_wave.x, 0.0, x, u_stack.w, u_wave.w);
        float breath = vc_travellingGain(1.0, 0.0, u_wave.x, u_wave.z, 0.0, u_stack.w, u_wave.w);
        vec3 glass = vc_glassTint(c, PT_FROSTED, u_echo.y);
        vec3 tinted = vc_glassTint(glass, vc_glassTint(c, PT_SAND, u_echo.x), sand);
        vec3 lamp = vc_litLamp(tinted, PT_LAMP_ALBEDO, base, spec, u_cores.w);
        vec3 ghost = vc_glassTint(u_night, lamp, weight * u_echo.z * pulse);
        return vc_capLuminance(ghost, PT_CAP) + pt_emission(c, u_levels.x * presence * breath);
    }
    #endif
    #if PT_PROGRAM == 4
    vec3 pt_bob(vec3 c, vec3 base, vec3 spec) {
        float height = clamp((v_world.y - PT_FILM_FLOOR) / PT_FILM_SPAN, 0.0, 1.0);
        vec2 film = vec2(u_film.x + (u_film.y - u_film.x) * height, u_film.z);
        vec3 glass = vc_glassFilmFlat(vc_glassTint(PT_FROSTED, c, u_albedo.w), PT_LAMP_ALBEDO, base, spec, v_normal,
                                      v_toViewer, PT_RIM_POWER, PT_RIM_INTENSITY, film, u_film.w);
        return vc_capLuminance(glass, PT_CAP);
    }
    #endif

    """

    /// The one `main` of the part programs: base and specular, the class of the code, the fit and the encoding.
    /// `highlight` is `highlightLines(program:)` for a variant; empty, the default, gives the text of R03-G19-05.
    /// Cost: O(text). Deterministic.
    private static func main(highlight: String = "") -> String {
        """
        void main() {
            vec3 base = vc_litBase(v_normal, v_toViewer, u_key, u_keyI, u_sky, u_ground);
            float shine = vc_litSpecular(v_normal, v_toViewer, u_key, u_specPow, u_specI);
            vec3 spec = vec3(shine);
            vec3 c;
        #if PT_PROGRAM == 0
            if (u_class < 0.5) {
                c = vc_capLuminance(vc_litLamp(PT_SLATE, u_albedo.x, base, spec, u_cores.x), PT_BED_CAP);
            } else if (u_class < 1.5) {
                c = vc_capLuminance(pt_brass(base, shine), PT_CAP);
            } else {
                c = pt_dim(PT_FROSTED, u_cores.w, base, spec);
            }
        #elif PT_PROGRAM == 5
            c = pt_dim(PT_FROSTED, u_cores.w, base, spec);
        #elif PT_PROGRAM == 3
            float t = vc_ghostTick(v_world.z, PT_BAND_ORIGIN, -PT_TICK_PITCH);
            c = pt_echo(pt_colour(int(u_stack.x + 0.5)), t, base, spec);
        #else
            int code = vc_vertexCode(v_uv.x, \(TimeglassPartCodes.scale));
        #if PT_PROGRAM == 1
            bool coded = code < int(u_count + 0.5);
            vec3 hue = pt_colour(coded ? code : 0);
            c = pt_dim(hue, u_cores.w, base, spec);
            if (coded) { c += pt_emission(hue, u_levels.y * u_onMark[clamp(code, 0, 3)]); }
        #elif PT_PROGRAM == 2
            if (u_dial.y < 0.0) {
                c = vc_capLuminance(pt_brass(base, shine), PT_CAP);
            } else if (code == int(u_dial.y + 0.5)) {
                c = pt_dim(pt_colour(int(u_dial.x + 0.5)), u_cores.w, base, spec);
            } else if (pt_held(code)) {
                c = pt_dim(PT_SAND, u_echo.w * pt_slotGain(code), base, spec);
            } else {
                c = vc_capLuminance(pt_brass(base, shine) * pt_slotGain(code), PT_CAP);
            }
        #elif PT_PROGRAM == 4
            vec3 hue = pt_colour(int(u_pendulum.x + 0.5));
            if (u_pendulum.z < 0.5) {
                c = vc_capLuminance(pt_brass(base, shine), PT_CAP);
            } else if (code == 0) {
                c = vc_capLuminance(PT_SLATE * 0.5 * u_albedo.x * base, PT_SHADOW_CAP);
            } else if (code == 2 && u_pendulum.y > 0.5) {
                c = vc_capLuminance(vc_litLamp(PT_STEEL, u_albedo.z, base, spec, u_cores.z), PT_CAP);
            } else if (code == 2) {
                c = pt_bob(hue, base, spec);
            } else if (code == 3) {
                c = pt_dim(hue, u_cores.w, base, spec);
            } else {
                c = vc_capLuminance(pt_brass(base, shine), PT_CAP);
            }
        #else
            if (u_verdict.x > 1.5) {
                c = pt_dim(vc_glassTint(PT_STEEL, PT_RED, 0.8), u_cores.w, base, spec);
            } else if (code < int(u_verdict.y + 0.5)) {
                vec3 hue = pt_colour(code);
                c = pt_dim(hue, 0.0, base, spec) + pt_emission(hue, u_levels.z);
            } else {
                c = pt_dim(pt_colour(0), u_cores.w, base, spec);
            }
        #endif
        #endif
        \(highlight)    color = vec4(vc_srgbEncode(vc_fitLuminance(c)), 1.0);
        }

        """
    }

    // MARK: Highlight sources (R03-G19-06)

    /// The declarations and functions of a variant of `program`, after `functions`: the uniforms of
    /// `HighlightUniforms`, the raised cap, the dial's share, `vec3 pt_highlightRole(int code)` (twin of
    /// `TimeglassShading.highlightRole` by the code's class; black for the shadow) and
    /// `vec3 pt_highlighted(vec3 c, vec3 role, float strength)`. Empty for a program without a variant. Cost: O(text).
    /// Deterministic.
    private static func highlightFunctions(program: TimeglassProgram) -> String {
        let role: String
        switch program {
        case .dial:
            role = """
            const float PT_DIAL_SHARE = \(lit(TimeglassShading.dialShare));
            vec3 pt_highlightRole(int code) {
                if (u_dial.y < 0.0) { return PT_BRASS; }
                if (code == int(u_dial.y + 0.5)) { return pt_colour(int(u_dial.x + 0.5)); }
                return pt_held(code) ? PT_SAND : PT_BRASS;
            }

            """
        case .pendulum:
            role = """
            vec3 pt_highlightRole(int code) {
                if (u_pendulum.z < 0.5) { return PT_BRASS; }
                if (code == 0) { return vec3(0.0); }
                if (code == 2 && u_pendulum.y > 0.5) { return PT_STEEL; }
                return code == 2 || code == 3 ? pt_colour(int(u_pendulum.x + 0.5)) : PT_BRASS;
            }

            """
        case .machinery, .marks, .echoes, .cursor, .verdict, .backdrop: return ""
        }
        return """
        uniform float \(HighlightUniforms.strength);
        uniform float \(HighlightUniforms.code);
        uniform float \(HighlightUniforms.codeHigh);
        const float PT_HIGHLIGHT_CAP = \(lit(SelectionHighlight<Int>.raisedCap(TimeglassShading.cap)));

        """ + role + """
        vec3 pt_highlighted(vec3 c, vec3 role, float strength) {
            return strength > 0.0 ? vc_capLuminance(c + role * strength, PT_HIGHLIGHT_CAP) : c;
        }

        """
    }

    /// The lines a variant of `program` adds to `main` between the class colour `c` and the fit: the covered strength
    /// of the fragment's `code`, on the dial at least the dial's share, and the highlighted colour. Every line ends in
    /// LF. Cost: O(text). Deterministic.
    private static func highlightLines(program: TimeglassProgram) -> String {
        let covered: String = """
            float strength = vc_highlightCoveredRange(\(HighlightUniforms.strength), \(HighlightUniforms.code),
                                                      \(HighlightUniforms.codeHigh), code);

        """
        let share: String = """
            strength = max(strength, PT_DIAL_SHARE * min(\(HighlightUniforms.strength), 1.0));

        """
        let applied: String = """
            c = pt_highlighted(c, pt_highlightRole(code), strength);

        """
        return covered + (program == .dial ? share : "") + applied
    }

    /// The backdrop's uniforms and colour: the palette's radial gradient, sRGB-encoded (twin
    /// `TimeglassShading.backdrop`; its channels are at most 0.05, so no fit is needed).
    private static let backdropFunction: String = """
    uniform vec3 u_inner;
    uniform vec3 u_outer;
    uniform vec2 u_radial;      // radius, falloff
    vec3 pt_backdrop(float q) {
        return vc_srgbEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
    }

    """

    /// The fragment stage of `program`, unexpanded: a part program, or the shared radial frame for `.backdrop`.
    /// Cost: O(text). Deterministic.
    static func fragment(program: TimeglassProgram) -> String {
        let start: String = header + "#define PT_PROGRAM \(program.rawValue)\n"
        guard program != .backdrop else {
            return RadialBackdropFrame.fragmentSource(prefix: start + backdropFunction, colour: "pt_backdrop(q)")
        }
        return start + LitProgramUniforms.lightDeclarations + declarations + constants + functions + main()
    }

    /// The fragment stage of class `classIndex`, unexpanded: `fragment(program:)` for 0 … 7, the base's text with the
    /// highlight for 8 and 9, empty for any other class. Cost: O(text). Deterministic.
    static func fragment(classIndex: Int) -> String {
        if let program = TimeglassProgram(rawValue: classIndex) { return fragment(program: program) }
        guard let base = highlightBase(of: classIndex) else { return "" }
        let start: String = header + "#define PT_PROGRAM \(base.rawValue)\n#define PT_HIGHLIGHT\n"
            + "#include \"vc/highlight.glsl\"\n"
        return start + LitProgramUniforms.lightDeclarations + declarations + constants + functions
            + highlightFunctions(program: base) + main(highlight: highlightLines(program: base))
    }

    /// The name of `fragment(program:)` in error messages, "pendulum-timeglass-<program>.frag". Cost: O(1).
    static func fragmentName(program: TimeglassProgram) -> String { "pendulum-timeglass-\(program).frag" }

    /// A Double as a GLSL float literal.
    private static func lit(_ value: Double) -> String { GLSLLiteral.float(value) }

    // MARK: Table

    /// The eight expanded programs by class: `partPrograms` and the backdrop, merged from three calls of the shared
    /// table, because one call takes one vertex text. A deforming stage whose include cannot be expanded keeps its
    /// include line. A program is compiled only when a part of its class is first drawn. Cost: one expansion per
    /// program, once per process. Deterministic.
    static let table: [Int: LitProgramSource] = {
        let programs: [TimeglassProgram] = partPrograms.compactMap { TimeglassProgram(rawValue: $0) }
        var table: [Int: LitProgramSource] = rows(
            programs.filter { !deformingPrograms.contains($0) }.map { $0.rawValue }, vertex: vertex,
            vertexName: vertexName,
            backdrop: LitBackdropProgram(program: backdropProgram, vertex: backdropVertex,
                                         vertexName: backdropVertexName, fragment: fragment(program: .backdrop),
                                         fragmentName: fragmentName(program: .backdrop)))
        for program in programs where deformingPrograms.contains(program) {
            table.merge(rows([program.rawValue], vertex: expandedDeformingVertex(program),
                             vertexName: deformingVertexName(program))) { first, _ in first }
        }
        return table
    }()

    /// The two highlight variants by class, 8 on the shared vertex text and 9 on the pendulum's deforming one, apart
    /// from the eight recorded programs of `table` (amendment A1 of R03-G19-06). A variant is compiled only when a
    /// pendulum is first selected. Cost: two expansions, once per process. Deterministic.
    static let variantTable: [Int: LitProgramSource] = {
        let dial: [Int: LitProgramSource] = rows([dialHighlightProgram], vertex: vertex, vertexName: vertexName)
        let pendulum: [Int: LitProgramSource] = rows([pendulumHighlightProgram],
                                                     vertex: expandedDeformingVertex(.pendulum),
                                                     vertexName: deformingVertexName(.pendulum))
        return dial.merging(pendulum) { first, _ in first }
    }()

    /// `deformingVertex(program:)` with its include expanded, or with its include line when that fails. Cost: O(text).
    /// Deterministic.
    private static func expandedDeformingVertex(_ program: TimeglassProgram) -> String {
        let source: String = deformingVertex(program: program)
        return (try? LitProgramSource.expandIncludes(source, named: deformingVertexName(program))) ?? source
    }

    /// One call of the shared table: `classes` on one vertex text, and the backdrop when given.
    private static func rows(_ classes: [Int], vertex: String, vertexName: String,
                             backdrop: LitBackdropProgram? = nil) -> [Int: LitProgramSource] {
        LitProgramSource.table(
            programs: classes, vertex: vertex, vertexName: vertexName,
            fragment: { (index: Int) -> String in fragment(classIndex: index) },
            fragmentName: { (index: Int) -> String in name(classIndex: index) }, backdrop: backdrop)
    }

    /// The fragment name of class `index`, "pendulum-timeglass-<base>-highlight.frag" for a variant, or the unknown
    /// class's.
    private static func name(classIndex index: Int) -> String {
        if let base = highlightBase(of: index) { return "pendulum-timeglass-\(base)-highlight.frag" }
        return TimeglassProgram(rawValue: index).map { fragmentName(program: $0) } ?? "pendulum-timeglass-unknown.frag"
    }

    /// The program of class `classIndex` for `LitPartDrawing`, from `table` or `variantTable`. Never throws: a class
    /// outside 0 … 9 gets the shared `#error` program and a failed expansion the unexpanded text, so the build fails
    /// and the flat fallback draws. Cost: O(1) after the first use. Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        LitProgramSource.lookup(highlightBase(of: classIndex) == nil ? table : variantTable, classIndex: classIndex,
                                game: "Pendulum Timeglass", vertex: vertex, vertexName: vertexName,
                                fragmentName: name(classIndex: classIndex))
    }

    // MARK: Uniform writers

    /// Writes every look value of `look` in `palette` and `variety` to the bound `program`; a uniform the program does
    /// not have is skipped. Call after `use()`. Cost: O(1). Deterministic.
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: TimeglassLook, palette: TimeglassPalette,
                                variety: TimeglassVariety) {
        LitProgramUniforms.setLight(program, look.light)
        var colours: [Float] = []
        for colour in look.colours(palette) {
            colours += [Float(colour.x), Float(colour.y), Float(colour.z), Float(LitShading.luminance(colour))]
        }
        program.setIfPresent("u_palette", vec4Floats: UniformArrayPadding.padded(colours, count: 16))
        program.setIfPresent("u_albedo", vec4(look.bedAlbedo, look.brassAlbedo, look.steelAlbedo, look.bobTint))
        program.setIfPresent("u_cores", vec4(look.bedCore, look.brassCore, look.steelCore, look.dimLevel))
        program.setIfPresent("u_levels", vec4(look.presentLevel * variety.ghostGlow, look.markLevel, look.ringLevel,
                                              look.slotGain))
        program.setIfPresent("u_ghost", vec4(look.ghostLife, look.ghostCurve, look.ghostFloor, variety.echoOpacity))
        program.setIfPresent("u_echo", vec4(look.sandTint, look.glassTint, look.echoShare, look.heldCore))
        program.setIfPresent("u_wave", vec4(look.pulseLength, look.pulseAmplitude, look.rhythmAmplitude,
                                            Double(look.beatPeriod(variety: variety))))
        program.setIfPresent("u_film", vec4(look.filmMin, look.filmMax, look.filmIndex, look.filmShare))
        program.setIfPresent("u_night", look.backdrop(palette).inner)
    }

    /// Writes the states of the drawn part (`kind`, `index`) and nothing of another kind; `coded` false writes that
    /// part's fail-closed value: count 0 (marks, cursor, verdict), loop −1 (dial), coded flag 0 (pendulum). An echo
    /// stack's states are `setBeat`'s. Call after `use()`.
    ///
    /// Range: `index` 0 … 3 for dials and pendulums. Cost: O(1). Deterministic.
    @MainActor
    static func setStates(_ program: ShaderProgram, states: TimeglassStateUniforms, kind: TimeglassPartKind,
                          index: Int, coded: Bool) {
        let count: Double = coded ? Double(states.pendulumCount) : 0
        switch kind {
        case .ground: program.setIfPresent("u_class", Float(0))
        case .frame: program.setIfPresent("u_class", Float(1))
        case .window: program.setIfPresent("u_class", Float(2))
        case .marks:
            program.setIfPresent("u_onMark", vec4(states.onMark[0], states.onMark[1], states.onMark[2],
                                                  states.onMark[3]))
            program.setIfPresent("u_count", count)
        case .dial:
            program.setIfPresent("u_held", vec4Floats: states.held[index].map { $0 ? 1 : 0 })
            program.setIfPresent("u_dial", vec4(Double(index), coded ? Double(states.loop) : -1,
                                                Double(states.slots.x), Double(states.slots.y)))
            program.setIfPresent("u_share", states.present.share)
        case .echoes: break
        case .pendulum:
            program.setIfPresent("u_pendulum", SIMD3<Float>(Float(index), states.locked[index] ? 1 : 0, coded ? 1 : 0))
            program.setIfPresent("u_rod", SIMD4<Float>(states.rods[index]))
        case .cursor:
            program.setIfPresent("u_cursor", vec4(states.slide, sin(states.turn), cos(states.turn), count))
            program.setIfPresent("u_centres", SIMD2<Float>(states.dialOrigin))
        case .verdict:
            program.setIfPresent("u_verdict", SIMD2<Float>(Float(states.verdict), Float(count)))
        }
    }

    /// Writes the echo stack of pendulum `index`: τ, the horizon and the beat, already reduced modulo the period (the
    /// caller's frame index, never a clock). Call after `use()`. Cost: O(1). Deterministic.
    @MainActor
    static func setBeat(_ program: ShaderProgram, states: TimeglassStateUniforms, index: Int, beat: Int) {
        program.setIfPresent("u_stack", vec4(Double(index), states.present.tau, Double(states.horizon), Double(beat)))
    }

    /// Writes the backdrop's frame (`centre` and `halfDiagonal` in pixels) and the palette's gradient. Call after
    /// `use()`. Cost: O(1). Deterministic.
    @MainActor
    static func setBackdrop(_ program: ShaderProgram, look: TimeglassLook, palette: TimeglassPalette,
                            centre: SIMD2<Float>, halfDiagonal: Float) {
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
        RadialBackdropFrame.setGradient(program, look.backdrop(palette), inner: "u_inner", outer: "u_outer",
                                        shape: "u_radial")
    }

    /// Four Doubles rounded once to a GL vector.
    private static func vec4(_ x: Double, _ y: Double, _ z: Double, _ w: Double) -> SIMD4<Float> {
        SIMD4<Float>(Float(x), Float(y), Float(z), Float(w))
    }
}
#endif
