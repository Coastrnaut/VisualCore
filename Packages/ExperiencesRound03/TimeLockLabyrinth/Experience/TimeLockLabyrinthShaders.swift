// TimeLockLabyrinthShaders — feature R03-G20-05 T-R03G2005-016, -020, -024, -028, -032 (agent D) (FR-R03G2005-001 …
// 008, 011; contracts/shaders.md; research D3 … D6). The GLSL ES 3.00 sources of the lit Time-Lock Labyrinth drawing
// and the writers of their uniforms. One fragment text holds the nine part programs; `#define TL_PROGRAM` (the raw
// value of `LabyrinthProgram`: 0 board, 1 route, 2 door, 3 pane, 4 dial, 5 echoes, 6 bodies, 7 cursor, 8 verdict)
// selects the uniforms, the functions and the one `main`. Program 9 is the backdrop, the shared radial frame around
// `tl_backdrop`. Look values, states, τ and the beat are uniforms, never defines: a step, a beat or a look change
// recompiles nothing.
//
// Vertex stages: programs 0, 1, 2, 4, 5 and 8 use `LitProgramUniforms.vertex`. Programs 3, 6 and 7 use `movingVertex`
// (`tl_vertex` of the contract), the twin of `LabyrinthShading.moved`, one text each: a pane rolls up to its top edge
// by the closure c and leaves the clip volume at c = 0; the traveler and the sentinels shift in x and z; the cursor's
// rail rises and each slot pointer takes its own shift, computed on the CPU (ruling R4). At rest every value is
// neutral, so the compiled positions stay.
//
// Shading, in linear light, term by term the twin `LabyrinthShading.linear`; `tl_dim`, `tl_metal` and `tl_echo` only
// compose shared functions, and each one that reads a uniform stands inside the `#if` of the programs that declare it.
// An echo's tick is read from its world height, which no vertex stage moves. A code past its runs, and every code of an
// uncoded part, takes the part's non-emitting class, as `LabyrinthShading.partClass` gives it.
//
// The game source defines only `tl_` functions and `TL_` constants; every `vc_` function comes from the shared library
// (row tl-no-vc-copy). The constants have one owner, `LabyrinthShading`, and are written through `GLSLLiteral`; the
// 0.8 of the contact's red is written in place here as in its class formula.
//
// The pane is the one translucent class: it writes its encoded colour times the opacity, and the opacity.
//
// Uniform vectors without `u_mvp`: 17, 16, 15, 17, 20, 17, 17, 12, 14 and 5 (programs 0 … 9); the limit is 32.
//
// Highlight — feature R03-G20-06 T-R03G2006-021 (FR-R03G2006-008; research D5; contract
// specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md §Shader surface). Classes 10, 11 and 12 are
// the dial, the door frame and the route of the selected gate: the text of the base class with `#define TL_HIGHLIGHT`
// and `vc/highlight.glsl` after `TL_PROGRAM`, the three uniforms of `HighlightUniforms`, `tl_highlighted` (twin of the
// highlight of `LabyrinthShading.linear`), on the dial `tl_dialRole`, and a few lines in `main`. The dial has at least
// `TL_DIAL_SHARE` of the gain; the tile of the gate has twice the gain, at most 1; an open lintel is lit before its
// light is blended over it, so the light stays. The base texts 0 … 9 are byte for byte those of R03-G20-05: only the
// variants know the highlight. 23, 18 and 19 vectors (predicted; classes 10, 11, 12).
#if os(iOS)
import Foundation
import TimeLockLabyrinthCore
import TimeLockLabyrinthScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL sources, the program table and the uniform writers of the lit Time-Lock Labyrinth drawing (internal; see
/// the file header).
///
/// Range: classes 0 … 12 (programs 0 … 9, highlight variants 10 … 12). Cost: each table is expanded once per process.
/// Deterministic.
enum TimeLockLabyrinthShaders {
    // MARK: Programs

    /// The nine part programs in `LabyrinthProgram` order, 0 … 8.
    static let partPrograms: [Int] = [LabyrinthProgram.board, .route, .door, .pane, .dial, .echoes, .bodies, .cursor,
                                      .verdict].map { $0.rawValue }
    /// The backdrop's program, 9.
    static let backdropProgram: Int = LabyrinthProgram.backdrop.rawValue
    /// The order in which a frame draws: the backdrop, the opaque parts, each highlight variant right after its base
    /// class, then the translucent panes, so every glowing part behind a pane is seen through it.
    static let programOrder: [Int] = {
        let opaque: [LabyrinthProgram] = [.board, .route, .door, .dial, .echoes, .bodies, .cursor, .verdict]
        var order: [Int] = [backdropProgram]
        for program in opaque {
            order.append(program.rawValue)
            if let variant = highlightVariant(of: program.rawValue) { order.append(variant) }
        }
        order.append(LabyrinthProgram.pane.rawValue)
        return order
    }()
    /// The backdrop quad in normalised device coordinates, the shared `Mesh.screenQuad`.
    static let backdropMesh: Mesh = Mesh.screenQuad

    // MARK: Highlight variants (R03-G20-06)

    /// The dial program with `TL_HIGHLIGHT`: the dial of the selected gate.
    static let dialHighlightProgram: Int = 10
    /// The door program with `TL_HIGHLIGHT`: the door frame of the selected gate.
    static let doorHighlightProgram: Int = 11
    /// The route program with `TL_HIGHLIGHT`: the route, of which the tile of the selected gate is lit.
    static let routeHighlightProgram: Int = 12
    /// The highlight variant classes 10, 11 and 12.
    static let highlightPrograms: [Int] = [dialHighlightProgram, doorHighlightProgram, routeHighlightProgram]

    /// The highlight variant of `classIndex`: dial 4 → 10, door 2 → 11, route 1 → 12; nil when it has none (the
    /// variants included). Cost: O(1). Deterministic.
    static func highlightVariant(of classIndex: Int) -> Int? {
        switch classIndex {
        case LabyrinthProgram.dial.rawValue: return dialHighlightProgram
        case LabyrinthProgram.door.rawValue: return doorHighlightProgram
        case LabyrinthProgram.route.rawValue: return routeHighlightProgram
        default: return nil
        }
    }

    /// The program a highlight variant shades as: 10 → dial, 11 → door, 12 → route; nil for every other class.
    /// Cost: O(1). Deterministic.
    static func highlightBase(of classIndex: Int) -> LabyrinthProgram? {
        switch classIndex {
        case dialHighlightProgram: return .dial
        case doorHighlightProgram: return .door
        case routeHighlightProgram: return .route
        default: return nil
        }
    }

    // MARK: Vertex stages

    /// The shared lit vertex stage of programs 0, 1, 2, 4, 5 and 8.
    static let vertex: String = LitProgramUniforms.vertex
    /// The name of `vertex` in error messages.
    static let vertexName: String = "time-lock-labyrinth-lit.vert"
    /// The backdrop's vertex stage: a quad already in normalised device coordinates.
    static let backdropVertex: String = RadialBackdropFrame.vertexSource
    /// The name of `backdropVertex` in error messages.
    static let backdropVertexName: String = "time-lock-labyrinth-backdrop.vert"

    /// The moving vertex stage of `program` (3 pane, 6 bodies, 7 cursor), unexpanded; attributes and varyings are those
    /// of `LitProgramUniforms.vertex`. Another program gets the cursor's text, which the table never asks for. Cost:
    /// O(text). Deterministic.
    static func movingVertex(program: LabyrinthProgram) -> String {
        """
        precision highp float;
        #define TL_PROGRAM \(program.rawValue)
        #include "vc/code.glsl"
        const int TL_SCALE = \(LabyrinthPartCodes.scale);
        const float TL_PANE_TOP = \(lit(LabyrinthShading.paneTop));
        layout(location = 0) in vec3 a_position;
        layout(location = 1) in vec3 a_normal;
        layout(location = 2) in vec2 a_uv;
        uniform mat4 u_mvp;
        uniform vec3 u_eye;
        #if TL_PROGRAM == 3
        uniform vec4 u_pane;        // closure, loop, dark slat factor, opacity
        #elif TL_PROGRAM == 6
        uniform vec4 u_body;        // palette stop, shift x, shift z, moves
        #else
        uniform vec2 u_cursor;      // rise, pointer count (0 uncoded)
        uniform vec4 u_shifts[3];   // (x, z) of the pointers of gates 0 ... 5, two per vector
        #endif
        out vec3 v_normal;
        out vec3 v_toViewer;
        out vec2 v_uv;
        out vec3 v_world;
        void main() {
            vec3 p = a_position;
            vec3 n = a_normal;
            int code = vc_vertexCode(a_uv.x, TL_SCALE);
        #if TL_PROGRAM == 3
            float c = u_pane.x;
            if (c > 0.0) {
                p.y = TL_PANE_TOP - (TL_PANE_TOP - p.y) * c;
                n = vec3(n.x, n.y / c, n.z);
            }
        #elif TL_PROGRAM == 6
            if (u_body.w > 0.5) { p.xz += u_body.yz; }
        #else
            if (u_cursor.y > 0.5) {
                if (code == 0) {
                    p.y += u_cursor.x;
                } else {
                    vec4 pair = u_shifts[clamp((code - 1) / 2, 0, 2)];
                    p.xz += (code - 1) % 2 == 0 ? pair.xy : pair.zw;
                }
            }
        #endif
            v_normal = n;
            v_toViewer = u_eye - p;
            v_uv = a_uv;
            v_world = p;
            gl_Position = u_mvp * vec4(p, 1.0);
        #if TL_PROGRAM == 3
            if (c <= 0.0) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); }  // open: outside the clip volume
        #endif
        }

        """
    }

    /// The name of `movingVertex(program:)` in error messages. Cost: O(1).
    static func movingVertexName(_ program: LabyrinthProgram) -> String { "time-lock-labyrinth-\(program).vert" }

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

    /// The constants of `LabyrinthShading` and the code scales as GLSL constants. Cost: O(text). Deterministic.
    private static var constants: String {
        """
        const vec3 TL_BRASS = \(GLSLLiteral.vec3(LabyrinthShading.brass));
        const vec3 TL_STEEL = \(GLSLLiteral.vec3(LabyrinthShading.steel));
        const vec3 TL_FROSTED = \(GLSLLiteral.vec3(LabyrinthShading.frosted));
        const vec3 TL_SLATE = \(GLSLLiteral.vec3(LabyrinthShading.slate));
        const vec3 TL_RED = \(GLSLLiteral.vec3(LabyrinthShading.red));
        const vec3 TL_STONE = \(GLSLLiteral.vec3(LabyrinthShading.stone));
        const float TL_LAMP_ALBEDO = \(lit(LabyrinthShading.lampAlbedo));
        const float TL_CAP = \(lit(LabyrinthShading.cap));
        const float TL_BED_CAP = \(lit(LabyrinthShading.bedCap));
        const float TL_PANE_CAP = \(lit(LabyrinthShading.paneCap));
        const float TL_RIM_POWER = \(lit(LabyrinthShading.rimPower));
        const float TL_RIM_INTENSITY = \(lit(LabyrinthShading.rimIntensity));
        const float TL_PANE_TOP = \(lit(LabyrinthShading.paneTop));
        const float TL_PANE_WIDTH = \(lit(LabyrinthShading.paneWidth));
        const float TL_PANE_HEIGHT = \(lit(LabyrinthShading.paneHeight));
        const float TL_BAND_ORIGIN = \(lit(LabyrinthShading.bandOrigin));
        const float TL_TICK_PITCH = \(lit(LabyrinthShading.tickPitch));
        const int TL_SCALE = \(LabyrinthPartCodes.scale);
        const int TL_ROUTE_SCALE = \(LabyrinthPartCodes.routeScale);

        """
    }

    /// The uniforms of each part program, the varyings and the output (contracts/shaders.md §Programs, §Uniforms).
    private static let declarations: String = """
    in vec3 v_normal;
    in vec3 v_toViewer;
    in vec2 v_uv;
    in vec3 v_world;
    out vec4 color;
    #if TL_PROGRAM != 7
    uniform vec4 u_palette[5];  // linear traveler light, door light, sentinel 0 ... 2; luminance
    #endif
    #if TL_PROGRAM == 0 || TL_PROGRAM == 1 || TL_PROGRAM == 2 || TL_PROGRAM == 4 || TL_PROGRAM == 6
    uniform vec4 u_albedo;      // bed, stone, brass, steel
    #endif
    #if TL_PROGRAM == 0 || TL_PROGRAM == 1
    uniform vec4 u_cores;       // bed, tile, goal, rail
    #endif
    #if TL_PROGRAM == 0 || TL_PROGRAM == 2 || TL_PROGRAM == 4 || TL_PROGRAM >= 6
    uniform vec4 u_metal;       // brass core, steel core, body core, dim level
    #endif
    #if TL_PROGRAM == 0 || TL_PROGRAM == 4 || TL_PROGRAM == 6
    uniform vec4 u_tints;       // rail tint, body tint, slot gain, closed shade
    #endif
    #if TL_PROGRAM == 0
    uniform vec2 u_board;       // 0 bed or 1 corridors, coded pieces
    #elif TL_PROGRAM == 1
    uniform vec4 u_walk;        // walked tint, walked gain, goal emission, tile count (-1 uncoded)
    uniform vec3 u_steps;       // route index at a, route index at b, share
    #elif TL_PROGRAM == 2
    uniform vec3 u_door;        // openness, lintel emission, coded
    #elif TL_PROGRAM == 3
    uniform vec4 u_pane;        // closure, loop, dark slat factor, opacity
    uniform vec4 u_slats[2];    // open flag of slot 0 ... 7
    uniform vec4 u_film;        // min, max, index, share
    uniform vec4 u_panel;       // door centre x, z, along z, panel tint
    #elif TL_PROGRAM == 4
    uniform vec4 u_open[2];     // open flag of slot 0 ... 7
    uniform vec4 u_dial;        // loop (-1 uncoded), slot of a, slot of b, locked
    uniform vec4 u_phase;       // share, open core, pulse amplitude, beat
    uniform float u_period;     // beat period
    #elif TL_PROGRAM == 5
    uniform vec4 u_ghost;       // life, curve, floor, opacity
    uniform vec4 u_echo;        // past tint, future tint, share, core
    uniform vec4 u_wave;        // pulse length, pulse amplitude, present emission, beat period
    uniform vec3 u_night;       // the backdrop's inner colour
    uniform vec4 u_stack;       // palette stop, tau, horizon, beat
    #elif TL_PROGRAM == 6
    uniform vec4 u_body;        // palette stop, shift x, shift z, moves
    uniform vec2 u_glow;        // traveler core, traveler emission
    #elif TL_PROGRAM == 8
    uniform vec2 u_verdict;     // 1 escaped or 2 caught, ring emission
    #endif

    """

    /// The `tl_` functions, each compiled only where its uniforms are declared.
    private static let functions: String = """
    vec3 tl_dim(vec3 c, float albedo, float core, vec3 base, vec3 spec) {
        return vc_capLuminance(vc_litLamp(c, albedo, base, spec, core), TL_CAP);
    }
    #if TL_PROGRAM == 0 || TL_PROGRAM == 2 || TL_PROGRAM == 4
    vec3 tl_metal(vec3 base, float shine) {
        return vc_litLamp(TL_BRASS, u_albedo.z, base, vec3(0.0), u_metal.x) + TL_BRASS * shine;
    }
    #endif
    #if TL_PROGRAM == 0 || TL_PROGRAM == 5 || TL_PROGRAM == 6
    vec3 tl_stop(int stop) {
        return u_palette[clamp(stop, 0, 4)].rgb;
    }
    #endif
    #if TL_PROGRAM == 3
    float tl_slat(float x) {
        int slot = clamp(int(floor(u_pane.y * x)), 0, int(u_pane.y + 0.5) - 1);
        return u_slats[slot / 4][slot % 4] > 0.5 ? 1.0 : u_pane.z;
    }
    vec3 tl_pane(vec3 base, vec3 spec) {
        float across = u_panel.z < 0.5 ? v_world.x - u_panel.x : u_panel.y - v_world.z;
        float height = clamp((v_world.y - (TL_PANE_TOP - TL_PANE_HEIGHT)) / TL_PANE_HEIGHT, 0.0, 1.0);
        vec2 film = vec2(u_film.x + (u_film.y - u_film.x) * height, u_film.z);
        vec3 glass = vc_glassFilmFlat(vc_glassTint(TL_FROSTED, u_palette[1].rgb, u_panel.w), TL_LAMP_ALBEDO, base,
                                      spec, v_normal, v_toViewer, TL_RIM_POWER, TL_RIM_INTENSITY, film, u_film.w);
        return vc_capLuminance(glass, TL_PANE_CAP) * tl_slat(0.5 + across / TL_PANE_WIDTH);
    }
    #endif
    #if TL_PROGRAM == 4
    bool tl_isOpen(int slot) {
        int s = clamp(slot, 0, 7);
        return u_open[s / 4][s % 4] > 0.5;
    }
    float tl_slotGain(int slot) {
        float weight = 0.0;
        if (slot == int(u_dial.y + 0.5)) { weight += 1.0 - u_phase.x; }
        if (slot == int(u_dial.z + 0.5)) { weight += u_phase.x; }
        return 1.0 + (u_tints.z - 1.0) * weight;
    }
    #endif
    #if TL_PROGRAM == 5
    vec3 tl_echo(vec3 c, float t, vec3 base, vec3 spec) {
        float tau = u_stack.y;
        float past = vc_ghostPast(t, tau);
        float w = vc_ghostWeight(abs(t - tau), u_ghost.x, u_ghost.y, u_ghost.z, u_ghost.w);
        float pulse = vc_travellingGain(1.0, u_wave.y * past, u_wave.x, 0.0, t / max(u_stack.z, 1.0), u_stack.w,
                                        u_wave.w);
        vec3 ahead = vc_glassTint(c, TL_FROSTED, u_echo.y);
        vec3 behind = vc_glassTint(c, u_palette[1].rgb, u_echo.x);
        vec3 lit = vc_litLamp(vc_glassTint(ahead, behind, past), TL_LAMP_ALBEDO, base, spec, u_echo.w);
        return vc_capLuminance(vc_glassTint(u_night, lit, w * u_echo.z * pulse), TL_CAP)
            + vc_litLevelled(c, u_wave.z * vc_ghostPresence(t, tau));
    }
    #endif

    """

    /// The one `main` of the part programs: base and highlight, the class of the code, the fit and the encoding.
    /// `selection` holds the lines of a highlight variant; empty, the default, gives the text of R03-G20-05. Cost:
    /// O(text). Deterministic.
    private static func main(selection: SelectionLines = SelectionLines()) -> String {
        """
        void main() {
            vec3 base = vc_litBase(v_normal, v_toViewer, u_key, u_keyI, u_sky, u_ground);
            float shine = vc_litSpecular(v_normal, v_toViewer, u_key, u_specPow, u_specI);
            vec3 spec = vec3(shine);
            vec3 c;
            float alpha = 1.0;
        #if TL_PROGRAM == 0
            int code = vc_vertexCode(v_uv.x, TL_SCALE);
            bool coded = code < int(u_board.y + 0.5);
            vec3 hue = tl_stop(coded ? 2 + code / 2 : 2);
            if (u_board.x < 0.5) {
                c = vc_capLuminance(vc_litLamp(TL_SLATE, u_albedo.x, base, spec, u_cores.x), TL_BED_CAP);
            } else if (coded && code % 2 == 1) {
                c = tl_dim(hue, TL_LAMP_ALBEDO, u_metal.w, base, spec);
            } else {
                c = tl_dim(vc_glassTint(TL_SLATE, hue, u_tints.x), TL_LAMP_ALBEDO, u_cores.w, base, spec);
            }
        #elif TL_PROGRAM == 1
            int code = vc_vertexCode(v_uv.x, TL_ROUTE_SCALE);
            vec3 light = u_palette[0].rgb;
            if (u_walk.w >= 0.0 && code == int(u_walk.w + 0.5)) {
                c = tl_dim(light, TL_LAMP_ALBEDO, u_cores.z, base, spec) + vc_litLevelled(light, u_walk.z);
            } else {
                float walked = 0.0;
                if (u_walk.w >= 0.0 && code < int(u_walk.w + 0.5)) {
                    if (code <= int(u_steps.x + 0.5)) {
                        walked = 1.0;
                    } else if (code <= int(u_steps.y + 0.5)) {
                        walked = u_steps.z;
                    }
                }
                c = tl_dim(vc_glassTint(TL_STONE, light, u_walk.x * walked), u_albedo.y,
                           u_cores.y * (1.0 + (u_walk.y - 1.0) * walked), base, spec);
        \(selection.tile)    }
        #elif TL_PROGRAM == 2
            int code = vc_vertexCode(v_uv.x, TL_SCALE);
            c = vc_capLuminance(tl_metal(base, shine), TL_CAP);
        \(selection.frame)    if (u_door.z > 0.5 && code == 2) {
                c = vc_glassTint(c, vc_litLevelled(u_palette[1].rgb, u_door.y), u_door.x);
            }
        #elif TL_PROGRAM == 3
            c = tl_pane(base, spec);
            alpha = u_pane.w;
        #elif TL_PROGRAM == 4
            int code = vc_vertexCode(v_uv.x, TL_SCALE);
            if (u_dial.x < 0.0) {
                c = vc_capLuminance(tl_metal(base, shine) * u_tints.w, TL_CAP * u_tints.w);
            } else if (code == int(u_dial.x + 0.5)) {
                c = u_dial.w > 0.5 ? tl_dim(TL_STEEL, u_albedo.w, u_metal.y, base, spec)
                                   : tl_dim(TL_FROSTED, TL_LAMP_ALBEDO, u_metal.w, base, spec);
            } else if (code < int(u_dial.x + 0.5) && tl_isOpen(code)) {
                float pulse = vc_travellingGain(1.0, u_phase.z, 1.0, 0.0, float(code) / max(u_dial.x, 1.0), u_phase.w,
                                                u_period);
                c = tl_dim(u_palette[1].rgb, TL_LAMP_ALBEDO, u_phase.y * tl_slotGain(code) * pulse, base, spec);
            } else {
                c = vc_capLuminance(tl_metal(base, shine) * (u_tints.w * tl_slotGain(code)), TL_CAP * u_tints.w);
            }
        \(selection.dial)#elif TL_PROGRAM == 5
            float t = vc_ghostTick(v_world.y, TL_BAND_ORIGIN, TL_TICK_PITCH);
            c = tl_echo(tl_stop(int(u_stack.x + 0.5)), t, base, spec);
        #elif TL_PROGRAM == 6
            int code = vc_vertexCode(v_uv.x, TL_SCALE);
            vec3 hue = tl_stop(int(u_body.x + 0.5));
            if (u_body.x < 0.5) {
                c = tl_dim(hue, TL_LAMP_ALBEDO, u_glow.x, base, spec) + vc_litLevelled(hue, u_glow.y);
            } else if (u_body.w > 0.5 && code == 1) {
                c = tl_dim(hue, TL_LAMP_ALBEDO, u_metal.w, base, spec);
            } else {
                c = tl_dim(vc_glassTint(TL_STEEL, hue, u_tints.y), u_albedo.w, u_metal.z, base, spec);
            }
        #elif TL_PROGRAM == 7
            c = tl_dim(TL_FROSTED, TL_LAMP_ALBEDO, u_metal.w, base, spec);
        #else
            if (u_verdict.x > 1.5) {
                c = tl_dim(vc_glassTint(TL_STEEL, TL_RED, 0.8), TL_LAMP_ALBEDO, u_metal.w, base, spec);
            } else {
                vec3 light = u_palette[0].rgb;
                c = tl_dim(light, TL_LAMP_ALBEDO, 0.0, base, spec) + vc_litLevelled(light, u_verdict.y);
            }
        #endif
            vec3 encoded = vc_srgbEncode(vc_fitLuminance(c));
            color = vec4(encoded * alpha, alpha);
        }

        """
    }

    // MARK: Highlight sources (R03-G20-06)

    /// The lines a highlight variant adds to `main`, each ending in the line break and the indent the text before it
    /// took, so an empty string leaves no trace.
    ///
    /// Range: at most one of the three is filled, that of the program. Value type.
    private struct SelectionLines {
        /// In the tile branch of the route, after the tile's cap.
        var tile: String = ""
        /// On the door frame, between the metal's cap and the lintel's light.
        var frame: String = ""
        /// After the class of the dial's code.
        var dial: String = ""
    }

    /// The strength of the fragment's `code` as GLSL: `vc_highlightCoveredRange` on the three uniforms. Cost: O(1).
    private static let coveredStrength: String =
        "vc_highlightCoveredRange(\(HighlightUniforms.strength), \(HighlightUniforms.code), "
        + "\(HighlightUniforms.codeHigh), code)"

    /// The declarations and functions of the highlight variant of `program`: the uniforms of `HighlightUniforms`, the
    /// raised cap, `vec3 tl_highlighted(vec3 c, vec3 role, float strength)` (twin of the highlight of
    /// `LabyrinthShading.linear`) and, on the dial, its share and `vec3 tl_dialRole(int code)` (twin of
    /// `LabyrinthShading.highlightRole` by the code's class). Cost: O(text). Deterministic.
    private static func highlightFunctions(program: LabyrinthProgram) -> String {
        let common: String = """
        uniform float \(HighlightUniforms.strength);
        uniform float \(HighlightUniforms.code);
        uniform float \(HighlightUniforms.codeHigh);
        const float TL_HIGHLIGHT_CAP = \(lit(SelectionHighlight<Int>.raisedCap(LabyrinthShading.cap)));
        const float TL_DIAL_SHARE = \(lit(LabyrinthShading.dialShare));
        const float TL_TILE_SHARE = \(lit(LabyrinthShading.tileShare));
        vec3 tl_highlighted(vec3 c, vec3 role, float strength) {
            return strength > 0.0 ? vc_capLuminance(c + role * strength, TL_HIGHLIGHT_CAP) : c;
        }

        """
        guard program == .dial else { return common }
        return common + """
        vec3 tl_dialRole(int code) {
            if (code == int(u_dial.x + 0.5)) { return u_dial.w > 0.5 ? TL_STEEL : TL_FROSTED; }
            return code < int(u_dial.x + 0.5) && tl_isOpen(code) ? u_palette[1].rgb : TL_BRASS;
        }

        """
    }

    /// The lines that light the fragment in `main` of the highlight variant of `program`; empty for a program without
    /// a variant. Cost: O(text). Deterministic.
    private static func selectionLines(program: LabyrinthProgram) -> SelectionLines {
        var lines: SelectionLines = SelectionLines()
        switch program {
        case .route:
            lines.tile = """
                    c = tl_highlighted(c, TL_BRASS, min(TL_TILE_SHARE * \(coveredStrength), 1.0));

            """
        case .door:
            lines.frame = """
                c = tl_highlighted(c, TL_BRASS, \(coveredStrength));

            """
        case .dial:
            lines.dial = """
                float strength = max(\(coveredStrength), TL_DIAL_SHARE * min(\(HighlightUniforms.strength), 1.0));
                c = tl_highlighted(c, tl_dialRole(code), strength);

            """
        default:
            break
        }
        return lines
    }

    /// The fragment stage of a highlight variant, unexpanded: the text of its base with the highlight; empty for any
    /// class but 10, 11 and 12. Cost: O(text). Deterministic.
    static func highlightFragment(classIndex: Int) -> String {
        guard let base = highlightBase(of: classIndex) else { return "" }
        let start: String = header + "#define TL_PROGRAM \(base.rawValue)\n#define TL_HIGHLIGHT\n"
            + "#include \"vc/highlight.glsl\"\n"
        return start + LitProgramUniforms.lightDeclarations + declarations + constants + functions
            + highlightFunctions(program: base) + main(selection: selectionLines(program: base))
    }

    /// The backdrop's uniforms and colour: the palette's radial gradient, sRGB-encoded (twin
    /// `LabyrinthShading.backdrop`; its channels are at most 0.05, so no fit is needed).
    private static let backdropFunction: String = """
    uniform vec3 u_inner;
    uniform vec3 u_outer;
    uniform vec2 u_radial;      // radius, falloff
    vec3 tl_backdrop(float q) {
        return vc_srgbEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
    }

    """

    /// The fragment stage of `program`, unexpanded: a part program, or the shared radial frame for `.backdrop`.
    /// Cost: O(text). Deterministic.
    static func fragment(program: LabyrinthProgram) -> String {
        let start: String = header + "#define TL_PROGRAM \(program.rawValue)\n"
        guard program != .backdrop else {
            return RadialBackdropFrame.fragmentSource(prefix: start + backdropFunction, colour: "tl_backdrop(q)")
        }
        return start + LitProgramUniforms.lightDeclarations + declarations + constants + functions + main()
    }

    /// The name of `fragment(program:)` in error messages, "time-lock-labyrinth-<program>.frag". Cost: O(1).
    static func fragmentName(program: LabyrinthProgram) -> String { "time-lock-labyrinth-\(program).frag" }

    /// A Double as a GLSL float literal.
    private static func lit(_ value: Double) -> String { GLSLLiteral.float(value) }

    // MARK: Table

    /// The ten expanded programs by class, merged from four calls of the shared table: one call takes one vertex text.
    /// A moving stage whose include cannot be expanded keeps its include line. A program is compiled only when a part
    /// of its class is first drawn. Cost: one expansion per program, once per process. Deterministic.
    static let table: [Int: LitProgramSource] = {
        var table: [Int: LitProgramSource] = rows(
            [.board, .route, .door, .dial, .echoes, .verdict], vertex: vertex, vertexName: vertexName,
            backdrop: LitBackdropProgram(program: backdropProgram, vertex: backdropVertex,
                                         vertexName: backdropVertexName, fragment: fragment(program: .backdrop),
                                         fragmentName: fragmentName(program: .backdrop)))
        for program in [LabyrinthProgram.pane, .bodies, .cursor] {
            let name: String = movingVertexName(program)
            let source: String = movingVertex(program: program)
            let text: String = (try? LitProgramSource.expandIncludes(source, named: name)) ?? source
            table.merge(rows([program], vertex: text, vertexName: name)) { first, _ in first }
        }
        return table
    }()

    /// The three highlight variants by class, 10 … 12, all on the shared vertex text, apart from `table`: they are
    /// expanded at the first selection, not with the first frame. Cost: one expansion per variant, once per process.
    /// Deterministic.
    static let variantTable: [Int: LitProgramSource] = LitProgramSource.table(
        programs: highlightPrograms, vertex: vertex, vertexName: vertexName,
        fragment: { (index: Int) -> String in highlightFragment(classIndex: index) },
        fragmentName: { (index: Int) -> String in name(classIndex: index) }, backdrop: nil)

    /// One call of the shared table: `programs` on one vertex text, and the backdrop when given.
    private static func rows(_ programs: [LabyrinthProgram], vertex: String, vertexName: String,
                             backdrop: LitBackdropProgram? = nil) -> [Int: LitProgramSource] {
        LitProgramSource.table(
            programs: programs.map { $0.rawValue }, vertex: vertex, vertexName: vertexName,
            fragment: { (index: Int) -> String in
                LabyrinthProgram(rawValue: index).map { fragment(program: $0) } ?? ""
            },
            fragmentName: { (index: Int) -> String in name(classIndex: index) }, backdrop: backdrop)
    }

    /// The fragment name of class `index`, "time-lock-labyrinth-<base>-highlight.frag" for a variant, or the unknown
    /// class's.
    private static func name(classIndex index: Int) -> String {
        if let base = highlightBase(of: index) { return "time-lock-labyrinth-\(base)-highlight.frag" }
        return LabyrinthProgram(rawValue: index).map { fragmentName(program: $0) } ?? "time-lock-labyrinth-unknown.frag"
    }

    /// The program of class `classIndex` for `LitPartDrawing`. Never throws: a class outside 0 … 12 gets the shared
    /// `#error` program and a failed expansion the unexpanded text, so the build fails and the flat fallback draws.
    /// Cost: O(1) after the first use. Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        LitProgramSource.lookup(highlightBase(of: classIndex) == nil ? table : variantTable, classIndex: classIndex,
                                game: "Time-Lock Labyrinth", vertex: vertex, vertexName: vertexName,
                                fragmentName: name(classIndex: classIndex))
    }

    // MARK: Uniform writers

    // One draw takes `setLookUniforms`, then `setStates` (for a pane `setPane`), then `setBeat`. The first writes the
    // vectors that hold look values only, the second those that hold states only, the last every vector that mixes look
    // values with a state or the beat, because a vector is written whole.

    /// Writes the light and every vector that holds only values of `look` in `palette` and `variety` to the bound
    /// `program`; a uniform the program does not have is skipped. Call after `use()`. Cost: O(1). Deterministic.
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: LabyrinthLook, palette: LabyrinthPalette,
                                variety: LabyrinthVariety) {
        LitProgramUniforms.setLight(program, look.light)
        var colours: [Float] = []
        for colour in look.colours(palette) {
            colours += [Float(colour.x), Float(colour.y), Float(colour.z), Float(LitShading.luminance(colour))]
        }
        program.setIfPresent("u_palette", vec4Floats: UniformArrayPadding.padded(colours, count: 20))
        program.setIfPresent("u_albedo", vec4(look.bedAlbedo, look.stoneAlbedo, look.brassAlbedo, look.steelAlbedo))
        program.setIfPresent("u_cores", vec4(look.bedCore, look.tileCore, look.goalCore, look.railCore))
        program.setIfPresent("u_metal", vec4(look.brassCore, look.steelCore, look.bodyCore, look.dimLevel))
        program.setIfPresent("u_tints", vec4(look.railTint, look.bodyTint, look.slotGain, look.closedShade))
        program.setIfPresent("u_film", vec4(look.filmMin, look.filmMax, look.filmIndex, look.filmShare))
        program.setIfPresent("u_period", Double(look.beatPeriod(variety: variety)))
        program.setIfPresent("u_night", look.backdrop(palette).inner)
    }

    /// Writes the vectors that hold only states of the drawn part (`kind`, `index`) and nothing of another kind;
    /// `coded` false writes that part's fail-closed value: count 0 (corridors, cursor), loop −1 (dial), flag 0
    /// (sentinel). The route's count and the door's flag share a vector with look values and are `setBeat`'s. Call
    /// after `use()`.
    ///
    /// Range: `index` 0 … 5 for doors and dials, 0 … 2 for sentinels. Cost: O(1). Deterministic.
    @MainActor
    static func setStates(_ program: ShaderProgram, states: LabyrinthStateUniforms, kind: LabyrinthPartKind,
                          index: Int, coded: Bool) {
        switch kind {
        case .ground:
            program.setIfPresent("u_board", SIMD2<Float>(0, 0))
        case .corridors:
            // The highest sentinel code is 2 · 3 − 1; codes past the level's own runs do not occur in a coded mesh.
            program.setIfPresent("u_board", SIMD2<Float>(1, coded ? Float(2 * states.sentinelShifts.count) : 0))
        case .route:
            program.setIfPresent("u_steps", SIMD3<Float>(Float(states.indices.x), Float(states.indices.y),
                                                         Float(states.present.share)))
        case .dial:
            program.setIfPresent("u_open", vec4Floats: flags(states.open[index]))
            program.setIfPresent("u_dial", vec4(coded ? Double(states.loop) : -1, Double(states.slots.x),
                                                Double(states.slots.y), states.locked[index] ? 1 : 0))
        case .traveler:
            program.setIfPresent("u_body", vec4(0, states.travelerShift.x, states.travelerShift.y, 1))
        case .sentinel:
            let shift: SIMD2<Double> = states.sentinelShifts[index]
            program.setIfPresent("u_body", vec4(Double(2 + index), shift.x, shift.y, coded ? 1 : 0))
        case .cursor:
            program.setIfPresent("u_cursor", SIMD2<Float>(Float(states.rise),
                                                          coded ? Float(states.pointerShifts.count) : 0))
            var shifts: [Float] = []
            for shift in states.pointerShifts { shifts += [Float(shift.x), Float(shift.y)] }
            program.setIfPresent("u_shifts", vec4Floats: UniformArrayPadding.padded(shifts, count: 12))
        case .door, .path, .sweep, .verdict:
            break
        }
    }

    /// Writes the slats of gate `gate`'s pane; its closure, loop, centre and direction share vectors with look values
    /// and are `setBeat`'s (kind `.door`). Call after `use()`. Range: `gate` 0 … 5. Cost: O(1). Deterministic.
    @MainActor
    static func setPane(_ program: ShaderProgram, states: LabyrinthStateUniforms, gate: Int) {
        program.setIfPresent("u_slats", vec4Floats: flags(states.open[gate]))
    }

    /// Writes every vector of the drawn part (`kind`, `index`) that mixes look values with a state, the breath or the
    /// beat; a pane is drawn with kind `.door` and its gate. `beat` is already reduced modulo the variety's period (the
    /// caller's frame index, never a clock). `coded` false writes the fail-closed values: tile count −1, door flag 0.
    /// Call after `use()`.
    ///
    /// Range: `index` as in `setStates`, `beat` 0 … period − 1. Cost: O(1). Deterministic.
    @MainActor
    static func setBeat(_ program: ShaderProgram, states: LabyrinthStateUniforms, look: LabyrinthLook,
                        variety: LabyrinthVariety, kind: LabyrinthPartKind, index: Int, coded: Bool, beat: Int) {
        let period: Int = look.beatPeriod(variety: variety)
        let breath: Double = LabyrinthShading.breath(look: look, beat: beat, period: period)
        switch kind {
        case .route:
            program.setIfPresent("u_walk", vec4(look.walkedTint, look.walkedGain, look.goalLevel * states.goal,
                                                coded ? Double(states.tileCount) : -1))
        case .door:
            let closure: Double = states.closure[index]
            let emission: Double = look.openLevel * variety.doorGlow * breath
            program.setIfPresent("u_door", SIMD3<Float>(Float(1 - closure), Float(emission), coded ? 1 : 0))
            program.setIfPresent("u_pane", vec4(closure, Double(states.loop), look.slatDark, look.panelAlpha))
            let centre: SIMD2<Double> = states.centres[index]
            program.setIfPresent("u_panel", vec4(centre.x, centre.y, states.spansZ[index] ? 1 : 0, look.panelTint))
        case .dial:
            program.setIfPresent("u_phase", vec4(states.present.share, look.openCore, look.pulseAmplitude,
                                                 Double(beat)))
        case .path:
            program.setIfPresent("u_ghost", vec4(look.ghostLife, look.ghostCurve, look.ghostFloor,
                                                 variety.trailOpacity))
            program.setIfPresent("u_echo", vec4(look.pastTint, look.futureTint, look.pathShare, look.echoCore))
            program.setIfPresent("u_wave", vec4(look.pulseLength, look.pulseAmplitude, look.presentLevel * breath,
                                                Double(period)))
            program.setIfPresent("u_stack", vec4(0, states.present.tau, Double(states.horizon), Double(beat)))
        case .sweep:
            program.setIfPresent("u_ghost", vec4(look.ghostLife, look.ghostCurve, look.ghostFloor, 1))
            program.setIfPresent("u_echo", vec4(0, 0, look.sweepShare, look.echoCore))
            program.setIfPresent("u_wave", vec4(look.pulseLength, 0, 0, Double(period)))
            program.setIfPresent("u_stack", vec4(Double(2 + index), states.present.tau, Double(states.horizon),
                                                 Double(beat)))
        case .traveler, .sentinel:
            program.setIfPresent("u_glow", SIMD2<Float>(Float(look.travelerCore), Float(look.travelerLevel * breath)))
        case .verdict:
            program.setIfPresent("u_verdict", SIMD2<Float>(Float(states.verdict), Float(look.ringLevel)))
        case .ground, .corridors, .cursor:
            break
        }
    }

    /// Writes the backdrop's frame (`centre` and `halfDiagonal` in pixels) and the palette's gradient. Call after
    /// `use()`. Cost: O(1). Deterministic.
    @MainActor
    static func setBackdrop(_ program: ShaderProgram, look: LabyrinthLook, palette: LabyrinthPalette,
                            centre: SIMD2<Float>, halfDiagonal: Float) {
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
        RadialBackdropFrame.setGradient(program, look.backdrop(palette), inner: "u_inner", outer: "u_outer",
                                        shape: "u_radial")
    }

    /// Eight flags as the floats 1 and 0 of two GL vectors; missing ones are 0.
    private static func flags(_ values: [Bool]) -> [Float] {
        let numbers: [Float] = values.map { $0 ? 1 : 0 }
        return UniformArrayPadding.padded(numbers, count: 8)
    }

    /// Four Doubles rounded once to a GL vector.
    private static func vec4(_ x: Double, _ y: Double, _ z: Double, _ w: Double) -> SIMD4<Float> {
        SIMD4<Float>(Float(x), Float(y), Float(z), Float(w))
    }
}
#endif
