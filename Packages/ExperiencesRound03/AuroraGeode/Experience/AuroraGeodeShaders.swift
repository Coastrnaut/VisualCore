// AuroraGeodeShaders — feature R03-G23-05 T-R03G2305-009, -015, -022, -027, -032, -037 (agent D) (FR-R03G2305-001 …
// 009, 011; contracts/shaders.md). The GLSL ES 3.00 sources of the lit Aurora Geode drawing and the writers of their
// uniforms. One fragment text holds the eight part programs; `#define AG_PROGRAM` (the raw value of
// `AuroraGeodeProgram`: 0 lamp, 1 slab, 2 pane, 3 source, 4 fan, 5 sign, 6 verdict, 7 curtain) selects the uniforms,
// the functions and the class. Program 8 is the backdrop, the shared radial frame around `ag_backdrop`. Look values,
// states and the beat are uniforms, never defines, so a step, a beat or a look change recompiles nothing.
//
// Vertex stages: programs 0, 1 and 2 use `LitProgramUniforms.vertex`; programs 3 … 7 use `movingVertex`, one text with
// `ag_moveSource`, `ag_moveFan` and `ag_moveLane`, the twin of `AuroraGeodeShading.moved`. A rod is shortened along its
// ray from the light's centre and then turned; its colour share is the unshortened one and has its own varying. A part
// without codes is not moved, and a resting rod, light or mark keeps its compiled place.
//
// Shading, in linear light, term by term the twin: every shared term is a `vc_` function of the shared library, and the
// game defines only `ag_` functions and `AG_` constants. The constants have one owner, `AuroraGeodeShading`, and are
// written through `GLSLLiteral`. A code past its runs and every code of an uncoded part take the dimmest class of the
// part: dark (0.04) for a light, a badge or a mark, a white rod for a fan, no film for a pane.
//
// The curtains are the one translucent class: they write their encoded colour times the opacity, and the opacity; a gap
// between two bars writes zero. Uncoded curtains write an opaque stray luminance in the light's colour, without bars.
//
// Uniform vectors without `u_mvp`: 8, 25, 9, 10, 15, 20, 10, 16 and 5 (programs 0 … 8); the limit is 32.
#if os(iOS)
import AuroraGeodeScene
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The programs of the lit drawing; the raw value is `AG_PROGRAM` (contracts/shaders.md §Programs).
///
/// Range: 0 … 8. Cost: O(1). Deterministic.
enum AuroraGeodeProgram: Int, Sendable, CaseIterable {
    case lamp, slab, pane, source, fan, sign, verdict, curtain, backdrop

    /// The program that draws `kind`. Range: every kind. Cost: O(1). Deterministic.
    init(kind: AuroraGeodeDrawKind) {
        switch kind {
        case .ground, .lattice: self = .lamp
        case .crystal: self = .slab
        case .panes: self = .pane
        case .source: self = .source
        case .fan: self = .fan
        case .target, .marks: self = .sign
        case .verdict: self = .verdict
        case .curtains: self = .curtain
        }
    }
}

/// What the uniform writers read beside the drawn part: the frame's states, the look and the beat.
///
/// Range: `beat` 0 … period − 1 (already reduced). Cost: O(1). Deterministic.
struct AuroraGeodeFrameValues {
    /// The states of the frame.
    let states: AuroraGeodeStateUniforms
    /// The tier's look.
    let look: AuroraGeodeLook
    /// The level's palette.
    let palette: AuroraGeodePalette
    /// The level's variety.
    let variety: AuroraGeodeVariety
    /// The frame index of the beat, reduced modulo the variety's period.
    let beat: Int
}

/// The GLSL sources, the program table and the uniform writers of the lit Aurora Geode drawing (internal; see the file
/// header).
///
/// Range: programs 0 … 8. Cost: the table is expanded once per process. Deterministic.
enum AuroraGeodeShaders {
    // MARK: Programs and classes

    /// The distance of two program classes that share one program: the class of slot s is program + 10 · s.
    /// `LitPartDrawing` draws whole classes in the order a frame names, so every part that is placed or left out on its
    /// own (the pins after the panes, the marks after the fans, a light, fan or verdict of one of two snapshots) has a
    /// slot. A frame of a step then changes the named order only and builds nothing.
    static let slotStride: Int = 10
    /// The backdrop quad in normalised device coordinates, the shared `Mesh.screenQuad`.
    static let backdropMesh: Mesh = Mesh.screenQuad
    /// The slots of a program: 4 lights in 2 snapshots.
    static let slotCount: Int = 8

    /// The program class of the part (`kind`, `index`) of the newer or of the older snapshot (see `slotStride`); the
    /// curtains are class 7, the translucent one. Range: `index` 0 … 3 for a source or fan. Cost: O(1). Deterministic.
    static func programClass(_ kind: AuroraGeodeDrawKind, index: Int = 0, newer: Bool = true) -> Int {
        let slot: Int
        switch kind {
        case .source, .fan: slot = index + (newer ? 0 : 4)
        case .verdict: slot = newer ? 0 : 1
        case .lattice, .marks: slot = 1
        case .ground, .crystal, .panes, .target, .curtains: slot = 0
        }
        return AuroraGeodeProgram(kind: kind).rawValue + slotStride * slot
    }

    // MARK: Vertex stages

    /// The scene numbers and motions that both stages or several programs read. Cost: O(text). Deterministic.
    private static var sharedConstants: String {
        """
        const int AG_SCALE = \(AuroraGeodePartCodes.scale);
        const float AG_CURTAIN_FOOT = \(lit(AuroraGeodeShading.curtainFoot));
        const float AG_CURTAIN_HEIGHT = \(lit(AuroraGeodeShading.curtainHeight));
        const float AG_DIAGONAL = \(lit(0.5.squareRoot()));
        // The outward direction (x, z) of the compass indices 0 (east) ... 7, counter-clockwise from above.
        const vec2 AG_COMPASS[8] = vec2[8](
            vec2(1.0, 0.0), vec2(AG_DIAGONAL, -AG_DIAGONAL), vec2(0.0, -1.0), vec2(-AG_DIAGONAL, -AG_DIAGONAL),
            vec2(-1.0, 0.0), vec2(-AG_DIAGONAL, AG_DIAGONAL), vec2(0.0, 1.0), vec2(AG_DIAGONAL, AG_DIAGONAL));

        """
    }

    /// The lane digits of both stages: digit b (base 8) of a facet, and the weight of its class.
    private static let laneFunctions: String = """
    int ag_digit(float packed, int band) {
        return (int(packed + 0.5) >> (3 * band)) & 7;
    }
    float ag_weight(int digit, vec2 shares) {
        if (digit < 1 || digit > 6) { return 0.0; }
        int weightClass = (digit - 1) % 3;
        return weightClass == 0 ? 1.0 : (weightClass == 1 ? shares.x : shares.y);
    }

    """

    /// The moving vertex stage of `program` (3 source, 4 fan, 5 sign, 6 verdict, 7 curtain), unexpanded; attributes and
    /// varyings are those of `LitProgramUniforms.vertex`, for a fan also `v_share`, and program 7 has no eye. Another
    /// program gets a stage that moves nothing, which the table never asks for. Cost: O(text). Deterministic.
    static func movingVertex(program: AuroraGeodeProgram) -> String {
        """
        precision highp float;
        precision highp int;
        #define AG_PROGRAM \(program.rawValue)
        #include "vc/code.glsl"
        \(sharedConstants)
        const float AG_PIP_BASE = \(lit(AuroraGeodeShading.pipBase));
        const float AG_PIP_RISE = \(lit(AuroraGeodeShading.pipRise));
        const float AG_DOT_HEIGHT = \(lit(AuroraGeodeShading.dotHeight));
        const float AG_DOT_OFFSET = \(lit(AuroraGeodeShading.dotOffset));
        const float AG_DOT_SCALE = \(lit(AuroraGeodeShading.dotScale));
        const float AG_ROD_START = \(lit(AuroraGeodeShading.rodStart));
        const float AG_STUB = \(lit(AuroraGeodeShading.stubRadius));
        const float AG_LIGHT_HEIGHT = \(lit(AuroraGeodeSceneCompiler.lightHeight));
        const float AG_LANE_PITCH = \(lit(AuroraGeodeShading.lanePitch));
        const float AG_MARK_HEIGHT = \(lit(AuroraGeodeShading.markHeight));
        const float AG_MARK_LIFT = \(lit(AuroraGeodeShading.markLift));
        const float AG_FRAME_HEIGHT = \(lit(AuroraGeodeShading.frameHeight));
        const float AG_FRAME_DROP = \(lit(AuroraGeodeShading.frameDrop));
        const float AG_PLATE_HEIGHT = \(lit(AuroraGeodeShading.plateHeight));
        const float AG_PLATE_LIFT = \(lit(AuroraGeodeShading.plateLift));
        const float AG_PLATE_SCALE = \(lit(AuroraGeodeShading.plateScale));
        \(movingBody)
        """
    }

    /// The attributes, uniforms, motions and `main` of the moving stages.
    private static let movingBody: String = """
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    layout(location = 2) in vec2 a_uv;
    uniform mat4 u_mvp;
    #if AG_PROGRAM != 7
    uniform vec3 u_eye;
    out vec3 v_toViewer;
    #endif
    out vec3 v_normal;
    out vec2 v_uv;
    out vec3 v_world;
    #if AG_PROGRAM == 3
    uniform vec4 u_home;        // built x, z, drawn x, z
    uniform vec4 u_level;       // luminance, number of the light, coded, 0
    vec2 ag_dot(int pip, int number) {
        if (number == 1 || (number == 3 && pip == 2)) { return vec2(0.0); }
        if (pip == 0) { return vec2(-AG_DOT_OFFSET, AG_DOT_OFFSET); }
        if (pip == 1) { return vec2(AG_DOT_OFFSET, -AG_DOT_OFFSET); }
        return pip == 2 ? vec2(-AG_DOT_OFFSET) : vec2(AG_DOT_OFFSET);
    }
    vec3 ag_moveSource(vec3 p, int code) {
        if (code == 0) { return vec3(p.x + (u_home.z - u_home.x), p.y, p.z + (u_home.w - u_home.y)); }
        int pip = code - 1;
        vec3 built = vec3(u_home.x, AG_PIP_BASE + AG_PIP_RISE * float(pip), u_home.y);
        vec2 place = u_home.zw + ag_dot(pip, int(u_level.y + 0.5));
        return vec3(place.x, AG_DOT_HEIGHT, place.y) + (p - built) * AG_DOT_SCALE;
    }
    #elif AG_PROGRAM == 4
    uniform vec4 u_home;        // built x, z, drawn x, z
    uniform vec4 u_turn;        // cosine and sine of the turn, growth, coded
    uniform vec4 u_full;        // full length of the three rods, built aim
    out float v_share;
    vec2 ag_turned(vec2 q) {
        return vec2(q.x * u_turn.x + q.y * u_turn.y, q.y * u_turn.x - q.x * u_turn.y);
    }
    vec3 ag_moveFan(vec3 p, int code, out float share) {
        int band = code % 4;
        int piece = code / 4;
        share = 0.0;
        if (band > 2 || piece > 2) { return p; }
        vec2 along = AG_COMPASS[(int(u_full.w + 0.5) + band + 7) % 8];
        float full = u_full[band];
        float growth = u_turn.z;
        float now = AG_STUB + (full - AG_STUB) * growth;
        bool atRest = growth == 1.0 && u_turn.x == 1.0 && u_turn.y == 0.0 && u_home.xy == u_home.zw;
        vec2 q = p.xz - u_home.xy;
        if (piece == 2) {
            vec3 corner = vec3(u_home.x + along.x * full, AG_LIGHT_HEIGHT, u_home.y + along.y * full);
            return growth == 1.0 ? p : corner + (p - corner) * growth;
        }
        if (piece == 0) {
            float a = dot(q, along);
            share = clamp(a / full, 0.0, 1.0);
            if (atRest) { return p; }
            if (growth < 1.0) {
                float shortened = AG_ROD_START + (a - AG_ROD_START) * (now - AG_ROD_START) / (full - AG_ROD_START);
                q += along * (shortened - a);
            }
            q = ag_turned(q);
        } else {
            if (atRest) { return p; }
            vec2 middle = along * (0.5 * (AG_ROD_START + full));
            q = ag_turned(along * (0.5 * (AG_ROD_START + now))) + (q - middle);
        }
        return vec3(u_home.z + q.x, p.y, u_home.w + q.y);
    }
    #elif AG_PROGRAM == 5
    uniform vec4 u_lanes[8];    // per facet: x, z of its middle lane, three lane digits, 0
    uniform vec4 u_level;       // sign luminance, matched badge luminance, 1 for marks, code of the dark mark or -1
    uniform vec4 u_step;        // weight of the older and of the newer lanes, lift, coded
    \(laneFunctions)
    vec3 ag_moveLane(vec3 p, int code) {
        if (u_level.z < 0.5) { return p; }
        if (code > 23) { return vec3(p.x, p.y + u_step.z, p.z); }
        int facet = code / 3;
        int band = code % 3;
        vec4 lane = u_lanes[facet];
        vec2 outward = AG_COMPASS[facet];
        vec2 centre = lane.xy + vec2(outward.y, -outward.x) * (float(band - 1) * AG_LANE_PITCH);
        float weight = ag_weight(ag_digit(lane.z, band), u_step.xy);
        vec3 built = vec3(centre.x, AG_MARK_HEIGHT, centre.y);
        vec3 q = weight == 1.0 ? p : built + (p - built) * weight;
        return vec3(q.x, q.y + u_step.z, q.z);
    }
    #elif AG_PROGRAM == 6
    uniform vec4 u_centre;      // x, z, kind (1 ring, 2 frame, 3 plate), share
    #endif
    void main() {
        vec3 p = a_position;
    #if AG_PROGRAM == 3
        if (u_level.z > 0.5) { p = ag_moveSource(p, vc_vertexCode(a_uv.x, AG_SCALE)); }
    #elif AG_PROGRAM == 4
        v_share = 0.0;
        if (u_turn.w > 0.5) { p = ag_moveFan(p, vc_vertexCode(a_uv.x, AG_SCALE), v_share); }
    #elif AG_PROGRAM == 5
        if (u_step.w > 0.5) { p = ag_moveLane(p, vc_vertexCode(a_uv.x, AG_SCALE)); }
    #elif AG_PROGRAM == 6
        if (u_centre.z > 2.5) {
            vec3 built = vec3(u_centre.x, AG_PLATE_HEIGHT, u_centre.y);
            p = built + (p - built) * (vec3(AG_PLATE_SCALE, 1.0, AG_PLATE_SCALE) * u_centre.w);
            p.y += AG_PLATE_LIFT;
        } else if (u_centre.z > 1.5) {
            vec3 built = vec3(u_centre.x, AG_FRAME_HEIGHT, u_centre.y);
            p = built + (p - built) * u_centre.w;
            p.y -= AG_FRAME_DROP;
        }
    #endif
        v_normal = a_normal;
    #if AG_PROGRAM != 7
        v_toViewer = u_eye - p;
    #endif
        v_uv = a_uv;
        v_world = p;
        gl_Position = u_mvp * vec4(p, 1.0);
    }

    """

    // MARK: Fragment stages

    /// The fragments' precision and shared includes, in dependency order.
    static let header: String = """
    precision highp float;
    precision highp int;
    #include "vc/lighting.glsl"
    #include "vc/lamp.glsl"
    #include "vc/glass.glsl"
    #include "vc/glassfilm.glsl"
    #include "vc/wave.glsl"
    #include "vc/radial.glsl"
    #include "vc/code.glsl"
    #include "vc/fit.glsl"
    #include "vc/color.glsl"
    #include "vc/level.glsl"

    """

    /// The shading constants of `AuroraGeodeShading` as GLSL constants. Cost: O(text). Deterministic.
    private static var shadingConstants: String {
        """
        const vec3 AG_FROSTED = \(GLSLLiteral.vec3(AuroraGeodeShading.frosted));
        const vec3 AG_STEEL = \(GLSLLiteral.vec3(AuroraGeodeShading.steel));
        const vec3 AG_SLATE = \(GLSLLiteral.vec3(AuroraGeodeShading.slate));
        const vec3 AG_RED = \(GLSLLiteral.vec3(AuroraGeodeShading.red));
        const float AG_BED_CAP = \(lit(AuroraGeodeShading.bedCap));
        const float AG_SLAB_CAP = \(lit(AuroraGeodeShading.slabCap));
        const float AG_TRACE_CAP = \(lit(AuroraGeodeShading.traceCap));
        const float AG_PANE_CAP = \(lit(AuroraGeodeShading.paneCap));
        const float AG_PIN_CAP = \(lit(AuroraGeodeShading.pinCap));
        const float AG_DARK_CAP = \(lit(AuroraGeodeShading.darkCap));
        const float AG_GLASS_ALBEDO = \(lit(AuroraGeodeShading.glassAlbedo));
        const float AG_RIM_POWER = \(lit(AuroraGeodeShading.rimPower));
        const float AG_RIM_INTENSITY = \(lit(AuroraGeodeShading.rimIntensity));
        const float AG_LAMP_ALBEDO = \(lit(AuroraGeodeShading.lampAlbedo));
        const float AG_DOT_CORE = \(lit(AuroraGeodeShading.dotCore));
        const float AG_AURORA_TINT = \(lit(AuroraGeodeShading.auroraTint));
        const float AG_BEAD_TINT = \(lit(AuroraGeodeShading.beadTint));
        const float AG_PLATE_TINT = \(lit(AuroraGeodeShading.plateTint));
        const float AG_BED_EDGE = \(lit(AuroraGeodeShading.bedTop - 1e-4));
        const float AG_TURN = 6.283185307179586;

        """
    }

    /// The uniforms of each part program, the varyings and the output (contracts/shaders.md §Programs).
    private static let declarations: String = """
    in vec3 v_normal;
    in vec2 v_uv;
    in vec3 v_world;
    #if AG_PROGRAM != 7
    in vec3 v_toViewer;
    #endif
    #if AG_PROGRAM == 4
    in float v_share;
    #endif
    out vec4 color;
    #if AG_PROGRAM == 0
    uniform vec4 u_bed;         // albedo, core, 0 bed or 1 pins, 0
    #elif AG_PROGRAM == 1
    uniform vec4 u_tint;        // the slab's linear glass tint, rod luminance
    uniform vec4 u_facets[2];   // distance of facet 0 ... 7 from the centre, 1000 when absent
    uniform vec4 u_lights[2];   // (x, z) of light 0 ... 3
    uniform vec4 u_exits[6];    // (x, z) of the exit of path 3 * light + band
    uniform vec4 u_weights;     // weight of the paths of light 0 ... 3
    uniform vec4 u_palette[4];  // linear band 0, 1, 2, light
    uniform vec4 u_trace[2];    // width, core, line pitch, line sharpness; line depth, drift, 0, 0
    #elif AG_PROGRAM == 2
    uniform vec4 u_crystal;     // linear crystal colour, coded
    uniform vec4 u_film;        // thickness of facet 0 and of facet 7, index, share
    #elif AG_PROGRAM == 3
    uniform vec4 u_light;       // linear colour of the light, 0
    uniform vec4 u_level;       // luminance, number of the light, coded, 0
    #elif AG_PROGRAM == 4
    uniform vec4 u_turn;        // cosine and sine of the turn, growth, coded
    uniform vec4 u_palette[4];  // linear band 0, 1, 2, light
    uniform vec4 u_level;       // luminance of rods, glyphs and beads, 0
    #elif AG_PROGRAM == 5
    uniform vec4 u_lanes[8];    // per facet: x, z of its middle lane, three lane digits, 0
    uniform vec4 u_palette[3];  // linear band 0, 1, 2
    uniform vec4 u_level;       // sign luminance, matched badge luminance, 1 for marks, code of the dark mark or -1
    uniform vec4 u_step;        // weight of the older and of the newer lanes, lift, coded
    #elif AG_PROGRAM == 6
    uniform vec4 u_centre;      // x, z, kind (1 ring, 2 frame, 3 plate), share
    uniform vec4 u_light;       // linear colour of the light, 0
    uniform vec4 u_level;       // luminance of the ring, of frame and plate, 0, 0
    #elif AG_PROGRAM == 7
    uniform vec4 u_lanes[8];    // per facet: x, z of its middle lane, three lane digits, 0
    uniform vec4 u_palette[4];  // linear band 0, 1, 2, light
    uniform vec4 u_levels;      // luminance matched and stray, weight of the older and of the newer lanes
    uniform vec4 u_alpha;       // opacity at the foot and at the top, power, 0
    uniform vec4 u_bars;        // bars of a stray curtain, drawn share of a bar, shimmer, coded
    uniform vec4 u_beat;        // frame index of the beat, period, 0, 0
    #endif

    """

    /// The `ag_` functions, each compiled only where its uniforms are declared.
    private static let functions: String = """
    #if AG_PROGRAM == 0
    vec3 ag_bedNormal() {
        if (v_world.y >= AG_BED_EDGE) { return vec3(0.0, 1.0, 0.0); }
        vec3 side = vc_litNormalize(vec3(v_world.x, 0.0, v_world.z));
        return dot(side, side) > 0.0 ? side : vec3(0.0, 1.0, 0.0);
    }
    vec3 ag_bed(vec3 base, vec3 spec) {
        return vc_capLuminance(vc_litLamp(AG_SLATE, u_bed.x, base, spec, u_bed.y), AG_BED_CAP);
    }
    #endif
    #if AG_PROGRAM == 3 || AG_PROGRAM == 5
    vec3 ag_dark(vec3 base, vec3 spec) {
        return vc_capLuminance(vc_litLamp(AG_SLATE, AG_LAMP_ALBEDO, base, spec, AG_DOT_CORE), AG_DARK_CAP);
    }
    #endif
    #if AG_PROGRAM == 1
    // The rod colour at the nearest point of the strongest path (rgb) and its weight t (a); the first largest wins.
    vec4 ag_trace(vec2 place) {
        float best = 0.0;
        float bestShare = 0.0;
        int bestBand = 0;
        for (int i = 0; i < 12; i++) {
            int light = i / 3;
            vec4 lights = u_lights[light / 2];
            vec4 exits = u_exits[i / 2];
            vec2 start = light % 2 == 0 ? lights.xy : lights.zw;
            vec2 path = (i % 2 == 0 ? exits.xy : exits.zw) - start;
            float lengthSquared = dot(path, path);
            float share = lengthSquared > 0.0 ? clamp(dot(place - start, path) / lengthSquared, 0.0, 1.0) : 0.0;
            float nearness = clamp(1.0 - length(place - (start + path * share)) / u_trace[0].x, 0.0, 1.0);
            float t = u_weights[light] * nearness * nearness;
            if (t > best) {
                best = t;
                bestShare = share;
                bestBand = i % 3;
            }
        }
        vec3 hue = vc_glassTint(u_palette[3].rgb, u_palette[bestBand].rgb, bestShare);
        return vec4(vc_litLevelled(hue, u_tint.a), best);
    }
    float ag_facetDistance(vec2 place) {
        float nearest = 1000.0;
        for (int k = 0; k < 8; k++) { nearest = min(nearest, u_facets[k / 4][k % 4] - dot(AG_COMPASS[k], place)); }
        return nearest;
    }
    vec3 ag_slab(vec3 base, vec3 spec) {
        vec4 trace = ag_trace(v_world.xz);
        float phase = ag_facetDistance(v_world.xz) / u_trace[0].z - u_trace[1].y;
        float crest = clamp(0.5 + 0.5 * cos(AG_TURN * phase), 0.0, 1.0);
        float glow = trace.a * (1.0 - u_trace[1].x * (1.0 - pow(crest, u_trace[0].w)));
        vec3 glass = vc_glassColour(u_tint.rgb, AG_GLASS_ALBEDO, base, spec, v_normal, v_toViewer, AG_RIM_POWER,
                                    AG_RIM_INTENSITY, vec3(0.0), 1.0);
        return vc_capLuminance(glass + trace.rgb * (glow * u_trace[0].y),
                               AG_SLAB_CAP + (AG_TRACE_CAP - AG_SLAB_CAP) * glow);
    }
    #endif
    #if AG_PROGRAM == 2
    vec3 ag_pane(vec3 base, vec3 spec) {
        int facet = vc_vertexCode(v_uv.x, AG_SCALE);
        float share = u_crystal.a > 0.5 && facet < 8 ? u_film.w : 0.0;
        vec2 film = vec2(u_film.x + (u_film.y - u_film.x) * float(facet) / 7.0, u_film.z);
        return vc_capLuminance(vc_glassFilmFlat(u_crystal.rgb, AG_GLASS_ALBEDO, base, spec, v_normal, v_toViewer,
                                                AG_RIM_POWER, AG_RIM_INTENSITY, film, share), AG_PANE_CAP);
    }
    #endif
    #if AG_PROGRAM == 7
    float ag_alpha(float height, int band) {
        float profile = u_alpha.y + (u_alpha.x - u_alpha.y) * pow(1.0 - height, u_alpha.z);
        float dip = 0.5 * u_bars.z;
        return profile * vc_travellingGain(1.0 - dip, dip, 1.0, 0.0, (float(band) + 0.5) / 3.0, u_beat.x, u_beat.y);
    }
    // The curtain's linear colour and its opacity.
    vec4 ag_curtain(int code) {
        if (u_bars.w < 0.5) { return vec4(vc_litLevelled(u_palette[3].rgb, u_levels.y), 1.0); }
        if (code > 23) { return vec4(0.0); }
        int band = code % 3;
        int digit = ag_digit(u_lanes[code / 3].z, band);
        float weight = ag_weight(digit, u_levels.zw);
        float height = clamp((v_world.y - AG_CURTAIN_FOOT) / AG_CURTAIN_HEIGHT, 0.0, 1.0);
        vec3 hue = u_palette[band].rgb;
        if (digit > 3) {
            vec3 aurora = vc_glassTint(hue, u_palette[3].rgb, AG_AURORA_TINT * height);
            return vec4(vc_litLevelled(aurora, u_levels.x), ag_alpha(height, band) * weight);
        }
        if (fract(height * u_bars.x) >= u_bars.y) { return vec4(0.0); }
        return vec4(vc_litLevelled(hue, u_levels.y), ag_alpha(height, band) * weight);
    }
    #endif

    """

    /// The one `main` of the part programs: the class of the code, the fit, the encoding and the opacity.
    private static let main: String = """
    void main() {
        vec3 c = vec3(0.0);
        float alpha = 1.0;
    #if AG_PROGRAM == 0
        vec3 normal = u_bed.z < 0.5 ? ag_bedNormal() : v_normal;
    #elif AG_PROGRAM != 7
        vec3 normal = v_normal;
    #endif
    #if AG_PROGRAM < 4 || AG_PROGRAM == 5
        vec3 base = vc_litBase(normal, v_toViewer, u_key, u_keyI, u_sky, u_ground);
        vec3 spec = vec3(vc_litSpecular(normal, v_toViewer, u_key, u_specPow, u_specI));
    #endif
    #if AG_PROGRAM == 0
        c = u_bed.z < 0.5 ? ag_bed(base, spec)
                          : vc_capLuminance(vc_litLamp(AG_FROSTED, u_bed.x, base, spec, u_bed.y), AG_PIN_CAP);
    #elif AG_PROGRAM == 1
        c = ag_slab(base, spec);
    #elif AG_PROGRAM == 2
        c = ag_pane(base, spec);
    #elif AG_PROGRAM == 3
        bool isLight = u_level.z > 0.5 && vc_vertexCode(v_uv.x, AG_SCALE) == 0;
        c = isLight ? vc_litLevelled(u_light.rgb, u_level.x) : ag_dark(base, spec);
    #elif AG_PROGRAM == 4
        int code = vc_vertexCode(v_uv.x, AG_SCALE);
        int band = code % 4;
        int piece = code / 4;
        vec3 light = u_palette[3].rgb;
        if (u_turn.w < 0.5 || band > 2 || piece > 2) {
            c = vc_litLevelled(light, u_level.x);
        } else if (piece == 0) {
            c = vc_litLevelled(vc_glassTint(light, u_palette[band].rgb, v_share), u_level.x);
        } else if (piece == 1) {
            c = vc_litLevelled(u_palette[band].rgb, u_level.y);
        } else {
            c = vc_litLevelled(vc_glassTint(light, u_palette[band].rgb, AG_BEAD_TINT), u_level.z);
        }
    #elif AG_PROGRAM == 5
        int code = vc_vertexCode(v_uv.x, AG_SCALE);
        bool isMark = u_level.z > 0.5;
        if (u_step.w < 0.5 || code > 23 || (isMark && code == int(floor(u_level.w + 0.5)))) {
            c = ag_dark(base, spec);
        } else {
            int band = code % 3;
            int digit = ag_digit(u_lanes[code / 3].z, band);
            float lit = !isMark && digit > 3 ? ag_weight(digit, u_step.xy) : 0.0;
            c = vc_litLevelled(u_palette[band].rgb, u_level.x + (u_level.y - u_level.x) * lit);
        }
    #elif AG_PROGRAM == 6
        if (u_centre.z > 2.5) {
            c = vc_litLevelled(vc_glassTint(AG_STEEL, AG_RED, AG_PLATE_TINT), u_level.y);
        } else if (u_centre.z > 1.5) {
            c = vc_litLevelled(AG_FROSTED, u_level.y);
        } else {
            c = vc_litLevelled(u_light.rgb, u_level.x);
        }
    #elif AG_PROGRAM == 7
        vec4 curtain = ag_curtain(vc_vertexCode(v_uv.x, AG_SCALE));
        c = curtain.rgb;
        alpha = curtain.a;
    #endif
        vec3 encoded = vc_srgbEncode(vc_fitLuminance(c));
        color = vec4(encoded * alpha, alpha);
    }

    """

    /// The backdrop's uniforms and colour: the palette's radial gradient, sRGB-encoded (twin
    /// `AuroraGeodeShading.backdrop`; its channels are at most 0.05, so no fit is needed).
    private static let backdropFunction: String = """
    uniform vec3 u_inner;
    uniform vec3 u_outer;
    uniform vec2 u_radial;      // radius, falloff
    vec3 ag_backdrop(float q) {
        return vc_srgbEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
    }

    """

    /// The fragment stage of `program`, unexpanded: a part program, or the shared radial frame for `.backdrop`.
    /// Cost: O(text). Deterministic.
    static func fragment(program: AuroraGeodeProgram) -> String {
        let start: String = header + "#define AG_PROGRAM \(program.rawValue)\n"
        guard program != .backdrop else {
            return RadialBackdropFrame.fragmentSource(prefix: start + backdropFunction, colour: "ag_backdrop(q)")
        }
        let light: String = program == .curtain ? "" : LitProgramUniforms.lightDeclarations
        let lanes: String = program == .curtain || program == .sign ? laneFunctions : ""
        return start + light + declarations + sharedConstants + shadingConstants + lanes + functions + main
    }

    /// The name of the fragment (`frag`) or vertex (`vert`) stage of `program` in error messages,
    /// "aurora-geode-<program>.<stage>". Cost: O(1).
    static func stageName(_ program: AuroraGeodeProgram, _ stage: String) -> String {
        "aurora-geode-\(program).\(stage)"
    }

    /// A Double as a GLSL float literal.
    private static func lit(_ value: Double) -> String { GLSLLiteral.float(value) }

    // MARK: Table

    /// The nine expanded programs by raw value, merged from calls of the shared table: one call takes one vertex text.
    /// A moving stage whose include cannot be expanded keeps its include line. A program is compiled only when a part
    /// of its class is first drawn. Cost: one expansion per program, once per process. Deterministic.
    static let table: [Int: LitProgramSource] = {
        var table: [Int: LitProgramSource] = rows(
            [.lamp, .slab, .pane], vertex: LitProgramUniforms.vertex, vertexName: "aurora-geode-lit.vert",
            backdrop: LitBackdropProgram(program: AuroraGeodeProgram.backdrop.rawValue,
                                         vertex: RadialBackdropFrame.vertexSource,
                                         vertexName: stageName(.backdrop, "vert"),
                                         fragment: fragment(program: .backdrop),
                                         fragmentName: stageName(.backdrop, "frag")))
        for program in [AuroraGeodeProgram.source, .fan, .sign, .verdict, .curtain] {
            let name: String = stageName(program, "vert")
            let source: String = movingVertex(program: program)
            let text: String = (try? LitProgramSource.expandIncludes(source, named: name)) ?? source
            table.merge(rows([program], vertex: text, vertexName: name)) { first, _ in first }
        }
        return table
    }()

    /// One call of the shared table: `programs` on one vertex text, and the backdrop when given.
    private static func rows(_ programs: [AuroraGeodeProgram], vertex: String, vertexName: String,
                             backdrop: LitBackdropProgram? = nil) -> [Int: LitProgramSource] {
        LitProgramSource.table(
            programs: programs.map { $0.rawValue }, vertex: vertex, vertexName: vertexName,
            fragment: { (index: Int) -> String in
                AuroraGeodeProgram(rawValue: index).map { fragment(program: $0) } ?? ""
            },
            fragmentName: { (index: Int) -> String in
                AuroraGeodeProgram(rawValue: index).map { stageName($0, "frag") } ?? "aurora-geode-unknown.frag"
            }, backdrop: backdrop)
    }

    /// The program of class `classIndex` for `LitPartDrawing`: class c takes program c mod `slotStride`. Never throws:
    /// a class outside the slots or programs gets the shared `#error` program and a failed expansion the unexpanded
    /// text, so the build fails and the flat fallback draws. Cost: O(1) after the first use. Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        let inSlots: Bool = classIndex >= 0 && classIndex < slotStride * slotCount
        return LitProgramSource.lookup(table, classIndex: inSlots ? classIndex % slotStride : classIndex,
                                       game: "Aurora Geode", vertex: LitProgramUniforms.vertex,
                                       vertexName: "aurora-geode-lit.vert", fragmentName: "aurora-geode-unknown.frag")
    }

    // MARK: Uniform writers

    /// Writes every uniform of the drawn part (`kind`, `index`) but the camera to the bound `program`; one it does not
    /// have is skipped. `coded` false writes the part's fail-closed state ("none") in its own draw. Call after `use()`.
    ///
    /// Range: `index` the light of a source or fan (0 … 3), else 0. Cost: O(1). Deterministic.
    @MainActor
    static func setPart(_ program: ShaderProgram, kind: AuroraGeodeDrawKind, index: Int, coded: Bool,
                        values: AuroraGeodeFrameValues) {
        let look: AuroraGeodeLook = values.look
        let states: AuroraGeodeStateUniforms = values.states
        let stops: [SIMD3<Double>] = look.colours(values.palette)
        let breath: Double = TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm: look.rhythm, position: 0,
                                                 beat: values.beat, period: look.beatPeriod(variety: values.variety))
        LitProgramUniforms.setLight(program, look.light)
        switch kind {
        case .ground:
            program.setIfPresent("u_bed", vec4(look.bedAlbedo, look.bedCore, 0, 0))
        case .lattice:
            program.setIfPresent("u_bed", vec4(AuroraGeodeShading.lampAlbedo, AuroraGeodeShading.pinCore, 1, 0))
        case .crystal:
            setSlab(program, stops: stops, values: values)
        case .panes:
            program.setIfPresent("u_crystal", vec4(stops[4], coded ? 1 : 0))
            program.setIfPresent("u_film", vec4(look.filmMin, look.filmMax, look.filmIndex,
                                                look.filmShare * values.variety.facetSheen))
        case .source:
            program.setIfPresent("u_home", row(states.homes, index))
            program.setIfPresent("u_light", vec4(stops[3], 0))
            program.setIfPresent("u_level", vec4(look.sourceLevel * breath, Double(index + 1), coded ? 1 : 0, 0))
        case .fan:
            let pose: AuroraGeodeLightPose = states.poses[index]
            program.setIfPresent("u_home", row(states.homes, index))
            program.setIfPresent("u_turn", vec4(pose.cosine, pose.sine, pose.growth, coded ? 1 : 0))
            program.setIfPresent("u_full", row(states.rods, index))
            program.setIfPresent("u_palette", vec4Floats: colours(stops, count: 4))
            program.setIfPresent("u_level", vec4(look.rodLevel, look.signLevel, look.beadLevel * breath, 0))
        case .target, .marks:
            let isMark: Bool = kind == .marks
            program.setIfPresent("u_lanes", vec4Floats: states.lanes)
            program.setIfPresent("u_palette", vec4Floats: colours(stops, count: 3))
            program.setIfPresent("u_level", vec4(look.signLevel, look.badgeLevel * breath, isMark ? 1 : 0,
                                                 isMark ? darkMark(states) : -1))
            program.setIfPresent("u_step", SIMD4<Float>(states.shares[0], states.shares[1],
                                                        isMark ? Float(AuroraGeodeShading.markLift) : 0,
                                                        coded ? 1 : 0))
        case .verdict:
            let verdict: AuroraGeodeVerdictState = states.verdict
            let rest: Double = AuroraGeodeShading.bedCap
            program.setIfPresent("u_centre", vec4(verdict.x, verdict.z, Double(verdict.kind.rawValue), verdict.share))
            program.setIfPresent("u_light", vec4(stops[3], 0))
            program.setIfPresent("u_level", vec4(rest + (look.ringLevel * breath - rest) * verdict.share,
                                                 look.signLevel, 0, 0))
        case .curtains:
            setCurtains(program, stops: stops, breath: breath, coded: coded, values: values)
        }
    }

    /// The slab's tint, planes, paths and caustic lines. Cost: O(1).
    @MainActor
    private static func setSlab(_ program: ShaderProgram, stops: [SIMD3<Double>], values: AuroraGeodeFrameValues) {
        let look: AuroraGeodeLook = values.look
        let paths: [Float] = UniformArrayPadding.padded(values.states.paths, count: 36)
        let tint: SIMD3<Double> = GlassShading.tint(white: AuroraGeodeShading.slate, colour: stops[4],
                                                    share: look.slabTint)
        // causticShare · min(causticGlow, 1 ÷ causticShare), which is at most 1 and 0 without lines.
        let depth: Double = min(look.causticShare * values.variety.causticGlow, 1)
        let drift: Double = Double(values.beat) / Double(max(look.beatPeriod(variety: values.variety), 1))
        program.setIfPresent("u_tint", vec4(tint, look.rodLevel))
        program.setIfPresent("u_facets", vec4Floats: values.states.facets)
        program.setIfPresent("u_lights", vec4Floats: Array(paths[0..<8]))
        program.setIfPresent("u_exits", vec4Floats: Array(paths[8..<32]))
        program.setIfPresent("u_weights", row(paths, 8))
        program.setIfPresent("u_palette", vec4Floats: colours(stops, count: 4))
        let trace: [Double] = [look.traceWidth, look.traceCore, look.causticPitch, look.causticSharp,
                               depth, drift, 0, 0]
        program.setIfPresent("u_trace", vec4Floats: trace.map { Float($0) })
    }

    /// The curtains' lanes, levels, opacity, bars and beat. Cost: O(1).
    @MainActor
    private static func setCurtains(_ program: ShaderProgram, stops: [SIMD3<Double>], breath: Double, coded: Bool,
                                    values: AuroraGeodeFrameValues) {
        let look: AuroraGeodeLook = values.look
        let matched: Double = look.auroraLevel * values.variety.causticGlow * breath
        program.setIfPresent("u_lanes", vec4Floats: values.states.lanes)
        program.setIfPresent("u_palette", vec4Floats: colours(stops, count: 4))
        program.setIfPresent("u_levels", SIMD4<Float>(Float(matched), Float(look.strayLevel), values.states.shares[0],
                                                      values.states.shares[1]))
        program.setIfPresent("u_alpha", vec4(look.alphaFoot, look.alphaTop, look.alphaPower, 0))
        program.setIfPresent("u_bars", vec4(look.strayBars, look.barShare, look.shimmer, coded ? 1 : 0))
        let period: Double = Double(look.beatPeriod(variety: values.variety))
        program.setIfPresent("u_beat", vec4(Double(values.beat), period, 0, 0))
    }

    /// Writes the backdrop's frame (`centre` and `halfDiagonal` in pixels) and the palette's gradient. Call after
    /// `use()`. Cost: O(1). Deterministic.
    @MainActor
    static func setBackdrop(_ program: ShaderProgram, look: AuroraGeodeLook, palette: AuroraGeodePalette,
                            centre: SIMD2<Float>, halfDiagonal: Float) {
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
        RadialBackdropFrame.setGradient(program, look.backdrop(palette), inner: "u_inner", outer: "u_outer",
                                        shape: "u_radial")
    }

    /// The code of the mark that stands on a drawn plate, or −1. Cost: O(1). Deterministic.
    static func darkMark(_ states: AuroraGeodeStateUniforms) -> Double {
        guard states.verdict.kind == .plate, let lane = states.verdict.lane else { return -1 }
        return Double(3 * lane.facet + lane.band)
    }

    /// The first `count` stops as GL vectors with 0 in the fourth component.
    private static func colours(_ stops: [SIMD3<Double>], count: Int) -> [Float] {
        var out: [Float] = []
        for stop in stops.prefix(count) { out += [Float(stop.x), Float(stop.y), Float(stop.z), 0] }
        return UniformArrayPadding.padded(out, count: 4 * count)
    }

    /// Row `index` of four floats of `values`; a missing one is 0.
    private static func row(_ values: [Float], _ index: Int) -> SIMD4<Float> {
        var out: SIMD4<Float> = .zero
        for i in 0..<4 where index * 4 + i < values.count { out[i] = values[index * 4 + i] }
        return out
    }

    /// Four Doubles rounded once to a GL vector.
    private static func vec4(_ x: Double, _ y: Double, _ z: Double, _ w: Double) -> SIMD4<Float> {
        SIMD4<Float>(Float(x), Float(y), Float(z), Float(w))
    }

    /// A colour and a fourth value rounded once to a GL vector.
    private static func vec4(_ colour: SIMD3<Double>, _ w: Double) -> SIMD4<Float> {
        vec4(colour.x, colour.y, colour.z, w)
    }
}
#endif
