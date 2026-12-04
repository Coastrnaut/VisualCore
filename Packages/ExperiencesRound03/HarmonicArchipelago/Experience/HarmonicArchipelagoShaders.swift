// HarmonicArchipelagoShaders — feature R03-G04-05 T-R03G0405-012 (agent E) (FR-R03G0405-001, 002, 003, 004, 006;
// research D3, D4, D8; data-model.md §ArchipelagoShading; plan §Boundary APIs; contracts/look.md). The GLSL ES 3.00
// sources of the lit Harmonic Archipelago drawing: one shared vertex stage (world-space meshes; one
// model-view-projection uniform; the normal, the direction to the viewer, the uv and the world position as varyings),
// one shading function `ha_shadeLinear` that mirrors the CPU twin `ArchipelagoShading.linear` term by term, and one
// fragment program per part class chosen by `#define HA_CLASS` (0 island, 1 membrane, 2 stone, 3 storm;
// `ArchipelagoPartClass.rawValue`). Tier values, the beat and the membrane state are uniforms, never defines, so a tier
// change, a beat or a membrane that becomes held recompiles nothing (FR-R03G0405-004).
//
// The shading, in linear light (base = vc_litBase(n, v, key, keyI, sky, ground), spec = vc_litSpecular(n, v, key,
// specPow, specI), which already carries the specular intensity):
// - island (0): capLuminance(role · base + spec, islandCap) · mix(rockShade, 1, uv.x) (uv.x is the crown flag,
//   research D6; the rock is rockShade of the capped crown colour, implement-log I2);
// - membrane (1), held (u_held = 1): role · membraneAlbedo · base + role · g · (1 − interference + interference ·
//   uv.x) + role · vc_rimEmission(n, v, rimPow, rimI), g = vc_travellingGain(core, shimmerAmplitude, shimmerLength,
//   rhythmAmplitude, uv.y, beat, period) (`vc/wave.glsl`; uv.x = (value + 1) ÷ 2, uv.y the arc fraction); no cap (the
//   glow takes it);
// - membrane (1), ghost (u_held = 0): ghost · base · (ghostFloor + (1 − ghostFloor) · uv.x) + spec, the whole colour
//   capped at `ghostCap` (spec clarification 3: specular included);
// - stone (2): role · stoneAlbedo · base + spec, capped at 0.25 (`u_cap`, the ghost cap: the spec's one 0.25 cap of
//   unheld membranes and stones);
// - storm (3): role · stormAlbedo · base + stormRimColor · vc_rimEmission(n, v, rimPow, stormRim), capped at
//   `stormCap`;
// - then the shared luminance-preserving fit `vc_fitLuminance` of `vc/fit.glsl` (negative channels to 0; above 1,
//   mixed towards its own grey until the largest channel is 1; twin `LitShading.fitted`) and the shared sRGB
//   encoding `vc_srgbEncode` (the emissive pass decodes it).
// Constants have one owner, `ArchipelagoShading`: `ghost`, `ghostCap` and `rockShade` are written as the uniforms
// `u_ghost`, `u_cap` and `u_rockShade` by `setLookUniforms`; `islandCap`, `membraneAlbedo`, `ghostFloor`,
// `stoneAlbedo`, `stormAlbedo`, `stormCap` and `stormRimColor` are interpolated into the source from the Swift
// constants. The file holds no shading literal of its own.
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `shadingFunction` and its own `main` (T-R03G0405-013) and expands the result with `expanded(_:named:)`. No `#version`
// line: the shader library adds it. The fragment programs are handed to `LitPartDrawing` pre-expanded against
// `ShaderBundle.visualCoreIncludes`, because `ShaderMeshRenderer` expands with an empty library; a program whose
// expansion fails keeps its include lines, so its build throws and the drawing falls back to the unlit picture.
//
// Numeric guards (plan §Numeric stability): vectors are normalised by the shared `vc_litNormalize` and
// `vc_rimEmission` (zero below a squared length of 1e-20); the luminance cap divides by max(Y, 1e-5) inside
// `vc_capLuminance`; the wave reduces its phase with `fract` and floors its length and period itself; the colour is
// clamped to 0 … 1 by the encoding.
//
// The selection — feature R03-G04-06 T-R03G0406-021 (agent E) (FR-R03G0406-006; SC-R03G0406-007; research D5;
// contracts/interaction.md §HarmonicArchipelagoExperience): `shadingFunction` declares `uniform float u_select;`
// (0.0 until written) and `ha_shadeLinear` / `ha_shade` take the selection strength `sel` as their last parameter
// (`main` passes `u_select`). The former body is `ha_shadeUnselected` (the twin's `ArchipelagoShading.unselected`),
// unchanged; `ha_shadeLinear` returns it for gain = clamp(sel, 0, 1) ≤ 0 or a storm, so a draw at select 0 takes
// exactly the R03-G04-05 path (bit-identical stills). With gain > 0 and lift = gain · role:
// - island (0): capLuminance(role · base + spec + lift, selectionCap) · mix(rockShade, 1, uv.x);
// - membrane (1), held: ha_shadeUnselected(…) + lift (no cap);
// - membrane (1), ghost: capLuminance(ghost · base · (ghostFloor + (1 − ghostFloor) · uv.x) + spec + lift,
//   selectionCap) (the lift uses the membrane's role colour);
// - stone (2): capLuminance(role · stoneAlbedo · base + spec + lift, selectionCap);
// - storm (3): never selected.
// `selectionCap` (0.40) is interpolated from `ArchipelagoShading.selectionCap`. The eight-argument `ha_shade` overload
// (sel = 0.0) keeps the R03-G04-05 parity fragment's call unchanged; a selection parity case calls the nine-argument
// `ha_shade(cls, role, n, v, uvx, s, b, held, sel)` with a literal `sel`. `ArchipelagoShading.linear(…, select:)` is
// the CPU twin.
//
// Clues and celebration — feature R03-G04-07 T-R03G0407-017 (agent G) (FR-R03G0407-008, 010; US4; plan §Per-part
// clue; research D2; contracts/guide.md §HarmonicArchipelagoExperience), the technique of Ripple Clockwork's R03-G02-07
// shaders: the fragment programs of the membrane, stone and storm classes (`hasClue(_:)`) also include
// `vc/clue3d.glsl` (kept out of `shadingFunction`, so the look parity test still needs only `header`) and declare the
// four shared clue uniforms of `SurfaceClueUniforms` (`u_clueOn`, `u_clueShape`, `u_cluePattern`, `u_clueCell`; the
// names are interpolated from that type). Their `main` takes `c = ha_shadeLinear(…)` (the linear colour after the
// class cap, before the fit); only while `u_clueOn > 0.5` it multiplies that colour by
// `1 − 0.45 · vc_clueSurface(v_world, n̂, u_clueCell, u_clueShape, u_cluePattern, 0.08)`
// (`ArchipelagoClueSet.darkening`, `ArchipelagoClueSet.antialias`; n̂ = `vc_litNormalize(v_normal)`) before
// `ha_fitEncode` (the fit, then the sRGB encoding), the twin `ArchipelagoShading.color(_:select:clueCoverage:)`
// with `ArchipelagoShading.clueCoverage`. `ha_shade` is
// `ha_fitEncode(ha_shadeLinear(…))`, so with `u_clueOn = 0` the uniform branch runs no clue operation and the encoded
// colour is the R03-G04-06 one, bit for bit. The island program is unchanged (islands carry no clue: their crown and
// rock are already shapes and their numbers are spoken); it has no clue uniform, so the drawing's write to it is
// skipped. The four clue uniforms have no initialisers: the drawing writes them on every part draw
// (`SurfaceClueUniforms.write`), off for parts without a clue, because every part of a class shares one program.
// The solve celebration scales the membrane core gain `u_core` (`setCelebration`); at factor 1 nothing extra is
// written, so a frame without a celebration is the R03-G04-06 frame.
#if os(iOS)
import HarmonicArchipelagoScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreShaderSource

/// The GLSL sources and uniform names of the lit Harmonic Archipelago drawing (see the file header).
enum HarmonicArchipelagoShaders {
    // MARK: Uniform names

    /// `mat4` projection · view (world-space meshes: the model is the identity).
    static let mvpUniform: String = "u_mvp"
    /// `vec3` world position of the camera.
    static let eyeUniform: String = "u_eye"
    /// `vec3` linear RGB of the part's colour role (`ArchipelagoColorRole.linear`).
    static let roleUniform: String = "u_role"
    /// `vec3` key-light direction (towards the light), `LitLight.keyLight`.
    static let keyUniform: String = "u_key"
    /// `float` key-light intensity, `LitLight.keyIntensity`.
    static let keyIntensityUniform: String = "u_keyI"
    /// `vec3` linear ambient of an upward normal, `LitLight.ambientSky`.
    static let skyUniform: String = "u_sky"
    /// `vec3` linear ambient of a downward normal, `LitLight.ambientGround`.
    static let groundUniform: String = "u_ground"
    /// `float` Blinn–Phong exponent, `LitLight.specularPower`.
    static let specularPowerUniform: String = "u_specPow"
    /// `float` specular intensity, `LitLight.specularIntensity`.
    static let specularIntensityUniform: String = "u_specI"
    /// `float` rim power, `ArchipelagoLook.rimPower` (membrane and storm rims).
    static let rimPowerUniform: String = "u_rimPow"
    /// `float` membrane rim intensity, `ArchipelagoLook.rimIntensity`.
    static let rimIntensityUniform: String = "u_rimI"
    /// `float` emissive core of the drawn class: `ArchipelagoLook.membraneCore` for membranes, 0 otherwise.
    static let coreUniform: String = "u_core"
    /// `float` share of the membrane brightness that follows the lift, `ArchipelagoLook.interference` (0 … 1).
    static let interferenceUniform: String = "u_interf"
    /// `float` storm rim intensity, `ArchipelagoLook.stormRim`.
    static let stormRimUniform: String = "u_stormRim"
    /// `vec4` the shimmer and rhythm (shimmerLength, shimmerAmplitude, rhythmAmplitude, beatPeriod) of the look.
    static let waveUniform: String = "u_wave"
    /// `float` the beat, 0 … beatPeriod − 1 (research D8).
    static let beatUniform: String = "u_beat"
    /// `float` 1 when the drawn membrane is held, 0 for a ghost (`ArchipelagoMembraneStates.held`); per draw.
    static let heldUniform: String = "u_held"
    /// `vec3` linear ghost colour, `ArchipelagoShading.ghost`.
    static let ghostUniform: String = "u_ghost"
    /// `float` the 0.25 cap of ghosts and stones, `ArchipelagoShading.ghostCap`.
    static let capUniform: String = "u_cap"
    /// `float` the rock's albedo factor under the crown, `ArchipelagoShading.rockShade`.
    static let rockShadeUniform: String = "u_rockShade"
    /// `float` the selection strength of the drawn part, 0 … 1 (R03-G04-06 research D5): the highlight gain on the
    /// selected island or membrane, 0 on every other part draw (and on every draw while nothing is selected).
    static let selectUniform: String = "u_select"

    /// The four clue uniforms of the clued classes (R03-G04-07), in `SurfaceClueUniforms.write` order: `float`
    /// `u_clueOn`, `int` `u_clueShape`, `int` `u_cluePattern`, `float` `u_clueCell` (the shared names).
    static let clueUniforms: [String] = [
        SurfaceClueUniforms.on, SurfaceClueUniforms.shape, SurfaceClueUniforms.pattern, SurfaceClueUniforms.cell,
    ]

    /// The look uniforms `setLookUniforms` writes, in declaration order.
    static let lookUniforms: [String] = [
        keyUniform, keyIntensityUniform, skyUniform, groundUniform, specularPowerUniform, specularIntensityUniform,
        rimPowerUniform, rimIntensityUniform, coreUniform, interferenceUniform, stormRimUniform, waveUniform,
        ghostUniform, capUniform, rockShadeUniform,
    ]

    // MARK: Constants

    /// The draw order of the part classes, as `ArchipelagoPartClass.rawValue`s (plan §Context lifecycle): island,
    /// stone, storm, membrane.
    static let classOrder: [Int] = [
        ArchipelagoPartClass.island.rawValue, ArchipelagoPartClass.stone.rawValue,
        ArchipelagoPartClass.storm.rawValue, ArchipelagoPartClass.membrane.rawValue,
    ]

    /// Whether the fragment program of `partClass` carries the clue term (R03-G04-07): true for membranes, stones and
    /// storms, false for islands. Cost: O(1). Deterministic.
    static func hasClue(_ partClass: ArchipelagoPartClass) -> Bool {
        partClass != .island
    }

    /// `ArchipelagoClueSet.darkening` as a GLSL float literal (0.45; R03-G04-07).
    static var clueDarkening: String { GLSLLiteral.float(ArchipelagoClueSet.darkening) }

    /// `ArchipelagoClueSet.antialias` as a GLSL float literal (0.08 cell units; R03-G04-07).
    static var clueAntialias: String { GLSLLiteral.float(ArchipelagoClueSet.antialias) }

    // MARK: Sources

    /// The fragment header: the float precision and the shared terms (`vc/lighting.glsl`, `vc/surface.glsl`,
    /// `vc/wave.glsl`, `vc/fit.glsl`, `vc/color.glsl`).
    static let header: String = """
    precision highp float;
    #include "vc/lighting.glsl"
    #include "vc/surface.glsl"
    #include "vc/wave.glsl"
    #include "vc/fit.glsl"
    #include "vc/color.glsl"

    """

    /// The shared vertex stage: `a_position` (location 0), `a_normal` (location 1) and `a_uv` (location 2) in world
    /// space; outputs `v_normal`, `v_toViewer` (`u_eye` − position), `v_uv` and `v_world`. Neither direction is
    /// normalised here; the shading normalises with the shared guard.
    static let vertex: String = """
    precision highp float;
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    layout(location = 2) in vec2 a_uv;
    uniform mat4 u_mvp;
    uniform vec3 u_eye;
    out vec3 v_normal;
    out vec3 v_toViewer;
    out vec2 v_uv;
    out vec3 v_world;
    void main() {
        v_normal = a_normal;
        v_toViewer = u_eye - a_position;
        v_uv = a_uv;
        v_world = a_position;
        gl_Position = u_mvp * vec4(a_position, 1.0);
    }

    """

    /// The look, beat, state and selection uniforms, `float ha_membraneGain(float s, float b)`,
    /// `vec3 ha_shadeUnselected(int cls, vec3 role, vec3 n, vec3 v, float uvx, float uvy, float b, float held)` (the
    /// R03-G04-05 shading), `vec3 ha_shadeLinear(…, float held, float sel)`, `vec3 ha_fitEncode(vec3 linear)` and
    /// `vec3 ha_shade(…)` with the same nine arguments: the sRGB-encoded colour 0 … 1 of class `cls` (0 island,
    /// 1 membrane, 2 stone, 3 storm) for linear role colour `role`, normal `n`, direction to the viewer `v`, uv `uvx`,
    /// `uvy`, beat `b`, membrane state `held` (0 or 1) and selection strength `sel` (0 … 1; R03-G04-06), term by term
    /// as `ArchipelagoShading.color(…, select:)` (see the file header). An eight-argument `ha_shade` without `sel`
    /// shades with sel = 0.0 (the R03-G04-05 call). The beat, state and selection are arguments, so a parity test
    /// passes literals; the programs pass `u_beat`, `u_held` and `u_select`. Needs `header` before it.
    static var shadingFunction: String {
        """
        uniform vec3 u_key;
        uniform float u_keyI;
        uniform vec3 u_sky;
        uniform vec3 u_ground;
        uniform float u_specPow;
        uniform float u_specI;
        uniform float u_rimPow;
        uniform float u_rimI;
        uniform float u_core;
        uniform float u_interf;
        uniform float u_stormRim;
        uniform vec4 u_wave;
        uniform float u_beat;
        uniform float u_held;
        uniform vec3 u_ghost;
        uniform float u_cap;
        uniform float u_rockShade;
        uniform float u_select;
        // The membrane core gain at arc fraction s and beat b (`TravellingWave.gain`, research D2).
        float ha_membraneGain(float s, float b) {
            return vc_travellingGain(u_core, u_wave.y, u_wave.x, u_wave.z, s, b, u_wave.w);
        }
        // The unselected linear colour of class cls before the fit (`ArchipelagoShading.unselected`, term by term;
        // the R03-G04-05 shading).
        vec3 ha_shadeUnselected(int cls, vec3 role, vec3 n, vec3 v, float uvx, float uvy, float b, float held) {
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            float spec = vc_litSpecular(n, v, u_key, u_specPow, u_specI);
            vec3 c;
            if (cls == 0) {
                c = vc_capLuminance(role * base + vec3(spec), \(GLSLLiteral.float(ArchipelagoShading.islandCap)))
                    * mix(u_rockShade, 1.0, clamp(uvx, 0.0, 1.0));
            } else if (cls == 1) {
                if (held > 0.5) {
                    float g = ha_membraneGain(uvy, b);
                    c = role * \(GLSLLiteral.float(ArchipelagoShading.membraneAlbedo)) * base
                        + role * (g * (1.0 - u_interf + u_interf * clamp(uvx, 0.0, 1.0)))
                        + role * vc_rimEmission(n, v, u_rimPow, u_rimI);
                } else {
                    c = vc_capLuminance(u_ghost * base * (\(GLSLLiteral.float(ArchipelagoShading.ghostFloor))
                        + \(GLSLLiteral.float(1 - ArchipelagoShading.ghostFloor)) * clamp(uvx, 0.0, 1.0))
                        + vec3(spec), u_cap);
                }
            } else if (cls == 2) {
                c = vc_capLuminance(role * \(GLSLLiteral.float(ArchipelagoShading.stoneAlbedo)) * base
                    + vec3(spec), u_cap);
            } else {
                vec3 storm = role * \(GLSLLiteral.float(ArchipelagoShading.stormAlbedo)) * base
                    + \(GLSLLiteral.vec3(ArchipelagoShading.stormRimColor))
                    * vc_rimEmission(n, v, u_rimPow, u_stormRim);
                c = vc_capLuminance(storm, \(GLSLLiteral.float(ArchipelagoShading.stormCap)));
            }
            return c;
        }
        // The linear colour of class cls before the fit with selection strength sel (`ArchipelagoShading.linear`,
        // term by term): gain = clamp(sel, 0, 1); gain 0 or a storm is exactly the unselected colour; otherwise
        // lift = gain · role is added before the cap, which rises to selectionCap (a held membrane: no cap).
        vec3 ha_shadeLinear(int cls, vec3 role, vec3 n, vec3 v, float uvx, float uvy, float b, float held,
                            float sel) {
            float gain = clamp(sel, 0.0, 1.0);
            if (!(gain > 0.0) || cls == 3) {
                return ha_shadeUnselected(cls, role, n, v, uvx, uvy, b, held);
            }
            vec3 lift = role * gain;
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            float spec = vc_litSpecular(n, v, u_key, u_specPow, u_specI);
            float flag = clamp(uvx, 0.0, 1.0);
            float selectionCap = \(GLSLLiteral.float(ArchipelagoShading.selectionCap));
            vec3 c;
            if (cls == 0) {
                c = vc_capLuminance(role * base + vec3(spec) + lift, selectionCap) * mix(u_rockShade, 1.0, flag);
            } else if (cls == 1) {
                if (held > 0.5) {
                    c = ha_shadeUnselected(cls, role, n, v, uvx, uvy, b, held) + lift;
                } else {
                    c = vc_capLuminance(u_ghost * base * (\(GLSLLiteral.float(ArchipelagoShading.ghostFloor))
                        + \(GLSLLiteral.float(1 - ArchipelagoShading.ghostFloor)) * flag) + vec3(spec) + lift,
                        selectionCap);
                }
            } else {
                c = vc_capLuminance(role * \(GLSLLiteral.float(ArchipelagoShading.stoneAlbedo)) * base
                    + vec3(spec) + lift, selectionCap);
            }
            return c;
        }
        // A linear colour fitted (the shared `vc_fitLuminance`, twin of `LitShading.fitted`) and sRGB-encoded.
        vec3 ha_fitEncode(vec3 linear) {
            return vc_srgbEncode(vc_fitLuminance(linear));
        }
        // The sRGB-encoded colour 0 … 1 (`ArchipelagoShading.color(…, select:)`).
        vec3 ha_shade(int cls, vec3 role, vec3 n, vec3 v, float uvx, float uvy, float b, float held, float sel) {
            return ha_fitEncode(ha_shadeLinear(cls, role, n, v, uvx, uvy, b, held, sel));
        }
        // Without a selection (sel = 0.0): the R03-G04-05 call.
        vec3 ha_shade(int cls, vec3 role, vec3 n, vec3 v, float uvx, float uvy, float b, float held) {
            return ha_shade(cls, role, n, v, uvx, uvy, b, held, 0.0);
        }

        """
    }

    /// The fragment program of `partClass`: `header`, `#define HA_CLASS <rawValue>`, `shadingFunction` and a `main`
    /// that writes `vec4(ha_shade(HA_CLASS, u_role, v_normal, v_toViewer, v_uv.x, v_uv.y, u_beat, u_held, u_select),
    /// 1)` (opaque). For the membrane, stone and storm classes (`hasClue(_:)`, R03-G04-07) the program is
    /// `clueFragment(partClass:)` instead; the island program is the R03-G04-06 text unchanged.
    static func fragment(partClass: ArchipelagoPartClass) -> String {
        if hasClue(partClass) { return clueFragment(partClass: partClass) }
        return header + "#define HA_CLASS \(partClass.rawValue)\n" + shadingFunction + """
        uniform vec3 u_role;
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            color = vec4(ha_shade(HA_CLASS, u_role, v_normal, v_toViewer, v_uv.x, v_uv.y, u_beat, u_held, u_select),
                         1.0);
        }

        """
    }

    /// The clued fragment program of `partClass` (R03-G04-07; see the file header): `header`, `#define HA_CLASS
    /// <rawValue>`, `shadingFunction`, `#include "vc/clue3d.glsl"`, the four `SurfaceClueUniforms` uniforms and a
    /// `main` that takes `c = ha_shadeLinear(HA_CLASS, u_role, v_normal, v_toViewer, v_uv.x, v_uv.y, u_beat, u_held,
    /// u_select)`, multiplies it by `1 − ArchipelagoClueSet.darkening · vc_clueSurface(v_world,
    /// vc_litNormalize(v_normal), u_clueCell, u_clueShape, u_cluePattern, ArchipelagoClueSet.antialias)` only while
    /// `u_clueOn > 0.5`, and writes `vec4(ha_fitEncode(c), 1)` (opaque). With `u_clueOn = 0` this is the
    /// `fragment(partClass:)` output of R03-G04-06 bit for bit. The darkening factor lies in 0.55 … 1. The clue
    /// uniforms must be written on every draw (`SurfaceClueUniforms.write`). Cost: string building only.
    static func clueFragment(partClass: ArchipelagoPartClass) -> String {
        header + "#define HA_CLASS \(partClass.rawValue)\n" + shadingFunction + """
        #include "vc/clue3d.glsl"
        uniform vec3 u_role;
        uniform float \(SurfaceClueUniforms.on);
        uniform int \(SurfaceClueUniforms.shape);
        uniform int \(SurfaceClueUniforms.pattern);
        uniform float \(SurfaceClueUniforms.cell);
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            vec3 c = ha_shadeLinear(HA_CLASS, u_role, v_normal, v_toViewer, v_uv.x, v_uv.y, u_beat, u_held, u_select);
            if (\(SurfaceClueUniforms.on) > 0.5) {
                c *= 1.0 - \(clueDarkening) * vc_clueSurface(v_world, vc_litNormalize(v_normal),
                                                             \(SurfaceClueUniforms.cell), \(SurfaceClueUniforms.shape),
                                                             \(SurfaceClueUniforms.pattern), \(clueAntialias));
            }
            color = vec4(ha_fitEncode(c), 1.0);
        }

        """
    }

    /// `source` with its `#include "vc/…"` lines resolved against `ShaderBundle.visualCoreIncludes` (also used by
    /// the parity test for its own `main`). The expanded text has no includes left, so a second expansion is a no-op.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expanded(_ source: String, named name: String) throws -> String {
        try ShaderBundle.visualCoreIncludes.expand(source: source, named: name).text
    }

    /// `fragment(partClass:)` pre-expanded (see `expanded(_:named:)`).
    /// - Throws: `ShaderSourceError` when an include is unknown (the drawing then falls back to the unlit picture).
    static func expandedFragment(partClass: ArchipelagoPartClass) throws -> String {
        try expanded(fragment(partClass: partClass), named: fragmentName(partClass: partClass))
    }

    /// The shader-library name of the shared vertex stage (diagnostics only; the registry caches by source).
    static let vertexName: String = "harmonic-archipelago-lit.vert"

    /// The shader-library name of `partClass`'s fragment program (diagnostics only).
    static func fragmentName(partClass: ArchipelagoPartClass) -> String {
        switch partClass {
        case .island: return "harmonic-archipelago-island.frag"
        case .membrane: return "harmonic-archipelago-membrane.frag"
        case .stone: return "harmonic-archipelago-stone.frag"
        case .storm: return "harmonic-archipelago-storm.frag"
        }
    }

    /// The program of `partClass` for `LitPartDrawing`: the vertex stage and the pre-expanded fragment. When the
    /// expansion fails the unexpanded fragment is returned, so the renderer build throws and the drawing falls back
    /// (fail closed). Cost: O(1) after the first use (cached). Deterministic.
    static func programSource(partClass: ArchipelagoPartClass) -> LitProgramSource {
        programSources[partClass.rawValue] ?? makeSource(partClass)
    }

    /// The program of class index `classIndex` (`ArchipelagoPartClass.rawValue`), the `programs` closure of the
    /// drawing. An index outside 0 … 3 gives a fragment with an `#error` line, so its build throws (fail closed).
    static func programSource(classIndex: Int) -> LitProgramSource {
        if let partClass = ArchipelagoPartClass(rawValue: classIndex) { return programSource(partClass: partClass) }
        return LitProgramSource(vertex: vertex,
                                fragment: "#error unknown Harmonic Archipelago part class \(classIndex)\n",
                                vertexName: vertexName, fragmentName: "harmonic-archipelago-unknown.frag")
    }

    /// The four programs, expanded once.
    private static let programSources: [Int: LitProgramSource] = {
        var table: [Int: LitProgramSource] = [:]
        for raw in 0...3 {
            guard let partClass = ArchipelagoPartClass(rawValue: raw) else { continue }
            table[raw] = makeSource(partClass)
        }
        return table
    }()

    private static func makeSource(_ partClass: ArchipelagoPartClass) -> LitProgramSource {
        let fragmentText: String = (try? expandedFragment(partClass: partClass)) ?? fragment(partClass: partClass)
        return LitProgramSource(vertex: vertex, fragment: fragmentText, vertexName: vertexName,
                                fragmentName: fragmentName(partClass: partClass))
    }

    /// The emissive core of `partClass` under `look`: `membraneCore` for membranes, 0 for the other classes (whose
    /// programs drop `u_core`). Cost: O(1).
    static func core(_ partClass: ArchipelagoPartClass, look: ArchipelagoLook) -> Double {
        partClass == .membrane ? look.membraneCore : 0
    }

    // MARK: Uniform upload

    /// Writes the look uniforms of `look` for a draw of `partClass` into the bound `program` (call after `use()`):
    /// the `LitLight` terms, rim power and intensity, the class's core, the interference share, the storm rim, the
    /// wave (shimmer length, shimmer amplitude, rhythm amplitude, beat period) and the `ArchipelagoShading` constants
    /// `ghost`, `ghostCap` and `rockShade`, each as Float. A uniform the compiler removed from this class's program is
    /// skipped rather than set, so no warning is recorded. Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: ArchipelagoLook, partClass: ArchipelagoPartClass) {
        let light: LitLight = look.light
        program.setIfPresent(keyUniform, light.keyLight)
        program.setIfPresent(keyIntensityUniform, light.keyIntensity)
        program.setIfPresent(skyUniform, light.ambientSky)
        program.setIfPresent(groundUniform, light.ambientGround)
        program.setIfPresent(specularPowerUniform, light.specularPower)
        program.setIfPresent(specularIntensityUniform, light.specularIntensity)
        program.setIfPresent(rimPowerUniform, look.rimPower)
        program.setIfPresent(rimIntensityUniform, look.rimIntensity)
        program.setIfPresent(coreUniform, core(partClass, look: look))
        program.setIfPresent(interferenceUniform, look.interference)
        program.setIfPresent(stormRimUniform, look.stormRim)
        program.setIfPresent(waveUniform, SIMD4<Float>(Float(look.shimmerLength), Float(look.shimmerAmplitude),
                                                      Float(look.rhythmAmplitude), Float(look.beatPeriod)))
        program.setIfPresent(ghostUniform, ArchipelagoShading.ghost)
        program.setIfPresent(capUniform, ArchipelagoShading.ghostCap)
        program.setIfPresent(rockShadeUniform, ArchipelagoShading.rockShade)
    }

    /// Writes the core gain `u_core` of a membrane part draw scaled by the solve celebration `factor` (R03-G04-07;
    /// `GuideCelebration.glowFactor`), after `setLookUniforms`: `core(.membrane, look:) · factor`, written only for
    /// membrane parts while `factor` is not 1, so a frame with no celebration is bit-identical to the R03-G04-06
    /// picture (Prism Symphony's implement amendment I5). Islands, stones and storms have no core and are never
    /// touched. A non-finite factor writes nothing (counts as 1); the drawing clamps the factor to 1 … 2 first. The
    /// held membrane has no cap, so the glow pass sees it brighten; a ghost ignores the core. Cost: O(1).
    @MainActor
    static func setCelebration(_ program: ShaderProgram, look: ArchipelagoLook, partClass: ArchipelagoPartClass,
                               factor: Double) {
        guard factor.isFinite, factor != 1, partClass == .membrane else { return }
        program.setIfPresent(coreUniform, core(.membrane, look: look) * factor)
    }

    /// Writes `u_beat` as `beat` reduced into 0 … `look.beatPeriod` − 1 (research D8). Cost: O(1).
    @MainActor
    static func setBeat(_ program: ShaderProgram, beat: Int, look: ArchipelagoLook) {
        program.setIfPresent(beatUniform, Double(TravellingWave.reducedBeat(beat, period: look.beatPeriod)))
    }

    /// Writes the membrane state `u_held` (1 held, 0 ghost). Every membrane shares one program, so the drawing calls
    /// this on every part draw (0 for the other classes, whose programs drop the uniform). Cost: O(1).
    @MainActor
    static func setHeld(_ program: ShaderProgram, held: Bool) {
        program.setIfPresent(heldUniform, held ? 1.0 : 0.0)
    }

    /// Writes the selection strength `u_select` (R03-G04-06 research D5) as `gain`: a non-finite or negative gain is
    /// written as 0, a gain above 1 as 1. Every part of a class shares one program, so the drawing calls this on
    /// every part draw, with 0 for every part but the selected one (the storm shading ignores it). Cost: O(1).
    @MainActor
    static func setSelect(_ program: ShaderProgram, gain: Double) {
        program.setIfPresent(selectUniform, gain.isFinite ? min(max(gain, 0), 1) : 0)
    }

    /// Writes `u_role` (when active) from a linear role colour. Cost: O(1).
    @MainActor
    static func setRole(_ program: ShaderProgram, role: SIMD3<Double>) {
        program.setIfPresent(roleUniform, role)
    }

    /// Writes `u_mvp` and `u_eye`. Cost: O(1).
    @MainActor
    static func setCamera(_ program: ShaderProgram, mvp: [Float], eye: SIMD3<Float>) {
        program.setIfPresent(mvpUniform, matrix4: mvp)
        program.setIfPresent(eyeUniform, eye)
    }
}
#endif
