// RippleClockworkShaders — feature R03-G02-05 T-R03G0205-012 (agent D) (FR-R03G0205-001, 002, 003, 004; research
// D1, D2, D3, D6, D9; data-model.md §ClockShading; contracts/look.md). The GLSL ES 3.00 sources of the lit Ripple
// Clockwork drawing: one shared vertex stage (world-space meshes; one model-view-projection uniform; the world normal,
// the direction to the viewer and the uv as varyings), one shading function `rc_shade` that mirrors the CPU twin
// `ClockShading.shade` term by term, and one fragment program per part class chosen by `#define RC_CLASS` (0 path,
// 1 particle, 2 node, 3 gear ring, 4 matte, 5 ripple sheet). Tier switches are uniforms (`u_film`, the gains), never
// defines, so a tier change recompiles nothing (research D2).
//
// The shading (data-model.md §ClockShading), in linear light:
// - base = role · vc_litBase(n, v, key, keyI, sky, ground) + vc_litSpecular(n, v, key, specPow, specI) (white);
// - path, particle, node: + vc_rimEmission(n̂, v̂, rimPow, rimI) · role + core · mix(role, white, 0.5), where core is
//   the class's gain (`pathCore`, `particleCore`, `nodeCore`);
// - ring: + 0.5 · vc_thinFilm(max(n̂·v̂, 0), filmNm, filmIndex) when the film is on, then vc_capLuminance(·, 0.25);
// - matte: vc_capLuminance(·, 0.25);
// - sheet: role replaced by the OKLab lerp of deep blue (0.02, 0.05, 0.35) → violet (0.30, 0.08, 0.45) at
//   t = clamp((s + 1) ÷ 2, 0, 1), s the normalised ripple height (the sheet mesh carries t in uv.x), then
//   vc_capLuminance(·, 0.25);
// - clamp to 0 … 1 and the exact piecewise sRGB encoding (the emissive pass decodes it).
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `shadingFunction` and its own `main` (T-R03G0205-013). No `#version` line: the shader library adds it. The fragment
// programs are handed to `ShaderMeshRenderer` pre-expanded against `ShaderBundle.visualCoreIncludes` (research D9;
// R03-G01-05 amendment 7), because the renderer expands with an empty library.
//
// Numeric guards (plan §Numeric stability): a vector is normalised only when its squared length is above 1e-20, else
// it is the zero vector and every term using it is 0 (the shared functions guard the same way); the luminance cap
// divides by max(Y, 1e-5) inside `vc_capLuminance`; the colour is clamped to 0 … 1 before the encoding.
//
// The selection highlight — feature R03-G02-06 T-R03G0206-022 (agent E) (spec clarification 3; research D7;
// contracts/interaction.md): `shadingFunction` declares `uniform float u_highlight;` (0.0 until written, as every
// uniform after a link). For the ring class only, when u_highlight > 0.0 the ring adds `u_highlight · role` after the
// film and is capped at `ClockLook.highlightLuminanceCap` (0.40) instead of 0.25, as the twin
// `ClockShading.shade(…, highlight:)`. The term sits in a branch, so at u_highlight 0.0 (and for a negative or NaN
// value, which the twin counts as 0) the ring runs the R03-G02-05 expression unchanged and every existing output stays
// bit-identical. The other classes never read it, so their programs drop the uniform.
//
// The colour-independent clue — feature R03-G02-07 T-R03G0207-019 (agent G) (FR-R03G0207-009; US4; research D5;
// contracts/guide.md §iOS), the technique of Harmonic Helix's R03-G01-07 shaders: the vertex stage also writes the
// world position `v_world` (the meshes are in world space, so it is `a_position`). Each fragment `main` includes
// `vc/clue3d.glsl` (kept out of `shadingFunction`, so the look parity test still needs only `header`) and takes
// `rc_shadeLinear` (the linear colour before the clamp); only while `u_clueOn > 0.5` it multiplies that colour by
// `1 − 0.45 · vc_clueSurface(v_world, n̂, u_clueCell, u_clueShape, u_cluePattern, 0.08)` (`ClockClueSet.darkening`,
// `ClockClueSet.antialias`) before `rc_encodeColor` (clamp, then the sRGB encoding), the twin
// `ClockShading.shade(…, clue:position:cell:)`. `rc_shade` is `rc_encodeColor(rc_shadeLinear(…))`, so with
// `u_clueOn = 0` the uniform branch runs no clue operation and the encoded colour is the R03-G02-06 one, bit for bit.
// The four clue uniforms have no initialisers: the drawing writes them on every part draw (`setClue`), with
// `u_clueOn = 0` for parts without a clue, because every part of a class shares one program and a value written for
// one part would otherwise persist into the next. The sheet draw writes `u_clueOn = 0` as well.
#if os(iOS)
import RippleClockworkScene
import VisualCoreRendering
import VisualCoreShaderSource

/// The GLSL sources and uniform names of the lit Ripple Clockwork drawing (see the file header).
enum RippleClockworkShaders {
    // MARK: Uniform names

    /// `mat4` projection · view (world-space meshes: the model is the identity).
    static let mvpUniform: String = "u_mvp"
    /// `vec3` world position of the camera.
    static let eyeUniform: String = "u_eye"
    /// `vec3` linear RGB of the part's colour role (`ClockColorRole.linear`); unused by the sheet program.
    static let roleUniform: String = "u_role"
    /// `vec3` unit key-light direction (towards the light), `LitLight.keyLight`.
    static let keyUniform: String = "u_key"
    /// `float` key-light intensity, `LitLight.keyIntensity`.
    static let keyIntensityUniform: String = "u_keyI"
    /// `vec3` linear ambient of an upward normal (n̂.z = 1), `LitLight.ambientSky`.
    static let skyUniform: String = "u_sky"
    /// `vec3` linear ambient of a downward normal (n̂.z = −1), `LitLight.ambientGround`.
    static let groundUniform: String = "u_ground"
    /// `float` Blinn–Phong exponent, `LitLight.specularPower`.
    static let specularPowerUniform: String = "u_specPow"
    /// `float` specular intensity, `LitLight.specularIntensity`.
    static let specularIntensityUniform: String = "u_specI"
    /// `float` rim power, `ClockLook.rimPower`.
    static let rimPowerUniform: String = "u_rimPow"
    /// `float` rim intensity, `ClockLook.rimIntensity`.
    static let rimIntensityUniform: String = "u_rimI"
    /// `float` emissive core gain of the drawn class (`pathCore`, `particleCore`, `nodeCore`; 0 for other classes).
    static let coreUniform: String = "u_core"
    /// `float` 1 with ring iridescence (`ClockLook.iridescence`), 0 without.
    static let filmUniform: String = "u_film"
    /// `float` film thickness in nm, `ClockLook.filmThicknessNm`.
    static let filmThicknessUniform: String = "u_filmNm"
    /// `float` film index, `ClockLook.filmIndex`.
    static let filmIndexUniform: String = "u_filmIndex"
    /// `float` selection highlight gain of the part draw (R03-G02-06): `RippleClockworkInputSettings.highlightGain`
    /// on the selected gear's ring, 0 on every other part; read by the ring program only.
    static let highlightUniform: String = "u_highlight"
    /// `int` `ClueShape` raw value of the part's clue (R03-G02-07); read only while `u_clueOn` is 1.
    static let clueShapeUniform: String = "u_clueShape"
    /// `int` `CluePattern` raw value of the part's clue (R03-G02-07); read only while `u_clueOn` is 1.
    static let cluePatternUniform: String = "u_cluePattern"
    /// `float` 1 when the part draws its clue, 0 otherwise (R03-G02-07).
    static let clueOnUniform: String = "u_clueOn"
    /// `float` clue cell size in world units, the cell of `ClockClueSet.clue(kind:index:level:)` (R03-G02-07).
    static let clueCellUniform: String = "u_clueCell"

    /// The look uniforms `setLookUniforms` writes, in declaration order.
    static let lookUniforms: [String] = [
        keyUniform, keyIntensityUniform, skyUniform, groundUniform, specularPowerUniform, specularIntensityUniform,
        rimPowerUniform, rimIntensityUniform, coreUniform, filmUniform, filmThicknessUniform, filmIndexUniform,
    ]

    // MARK: Constants

    /// The luminance cap of rings, volumes and the ripple sheet: the scene's `ClockLook.partLuminanceCap` (one owner,
    /// T-R03G0205-033).
    static var luminanceCap: Double { ClockLook.partLuminanceCap }

    /// The luminance cap of a highlighted ring: the scene's `ClockLook.highlightLuminanceCap` (one owner, R03-G02-06).
    static var highlightLuminanceCap: Double { ClockLook.highlightLuminanceCap }

    /// The linear colour of the ripple sheet's trough (s = −1): the twin's `ClockShading.sheetLow`.
    static var sheetDeep: SIMD3<Double> { ClockShading.sheetLow }

    /// The linear colour of the ripple sheet's crest (s = 1): the twin's `ClockShading.sheetHigh`.
    static var sheetViolet: SIMD3<Double> { ClockShading.sheetHigh }

    /// The draw order of the part classes (T-R03G0205-017): matte, sheet, path, nodes, rings, particle.
    static let classOrder: [ClockPartClass] = [.matte, .sheet, .path, .node, .ring, .particle]

    // MARK: Sources

    /// The fragment header: the float precision and the shared terms (`vc_litBase`, `vc_litSpecular`,
    /// `vc_capLuminance`; `vc_rimEmission`, `vc_thinFilm`; `vc_linearToOklab`, `vc_oklabToLinear`).
    static let header: String = """
    precision highp float;
    #include "vc/lighting.glsl"
    #include "vc/surface.glsl"
    #include "vc/spectral.glsl"

    """

    /// The shared vertex stage: `a_position` (location 0), `a_normal` (location 1) and `a_uv` (location 2) in world
    /// space; outputs the normal `v_normal`, `v_toViewer` (`u_eye` − position), `v_uv` and the world position
    /// `v_world` (R03-G02-07, the clue's surface position). Neither direction is normalised here; `rc_shade` and the
    /// shared functions normalise with their guard.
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

    /// The look uniforms, `vec3 rc_shadeLinear(int cls, vec3 role, vec3 n, vec3 v, float s)`,
    /// `vec3 rc_encodeColor(vec3 c)` and `vec3 rc_shade(int cls, vec3 role, vec3 n, vec3 v, float s)`: the sRGB-encoded
    /// colour 0 … 1 of class `cls` (0 path, 1 particle, 2 node, 3 ring, 4 matte, 5 sheet) for linear role colour
    /// `role`, normal `n`, direction to the viewer `v` and normalised sheet height `s` (−1 … 1; read by the sheet
    /// only), term by term as `ClockShading.shade` (see the file header). Needs `header` before it. The ring class also
    /// reads `u_highlight` (R03-G02-06; 0.0 until written, which keeps the R03-G02-05 output bit-identical).
    static var shadingFunction: String {
        """
        uniform float u_highlight;
        uniform vec3 u_key;
        uniform float u_keyI;
        uniform vec3 u_sky;
        uniform vec3 u_ground;
        uniform float u_specPow;
        uniform float u_specI;
        uniform float u_rimPow;
        uniform float u_rimI;
        uniform float u_core;
        uniform float u_film;
        uniform float u_filmNm;
        uniform float u_filmIndex;
        // x / |x| when |x|² > 1e-20, else the zero vector (every term using it is then 0).
        vec3 rc_normalize(vec3 x) {
            float lengthSquared = dot(x, x);
            return lengthSquared > 1e-20 ? x / sqrt(lengthSquared) : vec3(0.0);
        }
        // Exact piecewise sRGB encoding of a linear value in 0 … 1.
        float rc_encode(float x) {
            return x <= 0.0031308 ? 12.92 * x : 1.055 * pow(x, 1.0 / 2.4) - 0.055;
        }
        // The ripple sheet's spectrum colour at normalised height s: OKLab lerp deep blue → violet, linear RGB.
        vec3 rc_sheetColor(float s) {
            float t = clamp(0.5 * (s + 1.0), 0.0, 1.0);
            vec3 deep = vc_linearToOklab(\(glslVec3(sheetDeep)));
            vec3 violet = vc_linearToOklab(\(glslVec3(sheetViolet)));
            return vc_oklabToLinear(mix(deep, violet, t));
        }
        // The linear colour of class cls before the clamp.
        vec3 rc_shadeLinear(int cls, vec3 role, vec3 n, vec3 v, float s) {
            vec3 nh = rc_normalize(n);
            vec3 vh = rc_normalize(v);
            vec3 albedo = cls == 5 ? rc_sheetColor(s) : role;
            vec3 c = albedo * vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground)
                + vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            if (cls <= 2) {
                float rim = vc_rimEmission(nh, vh, u_rimPow, u_rimI);
                c = c + rim * role + u_core * mix(role, vec3(1.0), 0.5);
                if (cls == 2) {
                    c = vc_capLuminance(c, \(glslFloat(ClockLook.nodeLuminanceCap)));
                }
            } else if (cls == 3) {
                if (u_film > 0.5) {
                    c = c + 0.5 * vc_thinFilm(max(dot(nh, vh), 0.0), u_filmNm, u_filmIndex);
                }
                if (u_highlight > 0.0) {
                    c = c + u_highlight * role;
                    c = vc_capLuminance(c, \(glslFloat(highlightLuminanceCap)));
                } else {
                    c = vc_capLuminance(c, \(glslFloat(luminanceCap)));
                }
            } else {
                c = vc_capLuminance(c, \(glslFloat(luminanceCap)));
            }
            return c;
        }
        // The clamp to 0 … 1 and the exact sRGB encoding of a linear colour.
        vec3 rc_encodeColor(vec3 c) {
            vec3 k = clamp(c, 0.0, 1.0);
            return vec3(rc_encode(k.r), rc_encode(k.g), rc_encode(k.b));
        }
        vec3 rc_shade(int cls, vec3 role, vec3 n, vec3 v, float s) {
            return rc_encodeColor(rc_shadeLinear(cls, role, n, v, s));
        }

        """
    }

    /// The fragment program of `partClass`: `header`, `#define RC_CLASS <classIndex>`, `shadingFunction`,
    /// `#include "vc/clue3d.glsl"`, the clue uniforms and a `main` that takes `c = rc_shadeLinear(RC_CLASS, u_role,
    /// v_normal, v_toViewer, 2 · v_uv.x − 1)` (the sheet's uv.x is (s + 1) ÷ 2, so s is recovered exactly; other
    /// classes ignore it), multiplies it by `1 − ClockClueSet.darkening · vc_clueSurface(v_world, n̂, u_clueCell,
    /// u_clueShape, u_cluePattern, ClockClueSet.antialias)` only while `u_clueOn > 0.5` (R03-G02-07, research D5) and
    /// writes `vec4(rc_encodeColor(c), 1)` (opaque). With `u_clueOn = 0` this is `vec4(rc_shade(RC_CLASS, u_role,
    /// v_normal, v_toViewer, 2 · v_uv.x − 1), 1)`, the R03-G02-06 output. The clue uniforms must be written on every
    /// draw (see `setClue`).
    static func fragment(partClass: ClockPartClass) -> String {
        header + "#define RC_CLASS \(classIndex(partClass))\n" + shadingFunction + """
        #include "vc/clue3d.glsl"
        uniform vec3 u_role;
        uniform int u_clueShape;
        uniform int u_cluePattern;
        uniform float u_clueOn;
        uniform float u_clueCell;
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            vec3 c = rc_shadeLinear(RC_CLASS, u_role, v_normal, v_toViewer, 2.0 * v_uv.x - 1.0);
            if (u_clueOn > 0.5) {
                c *= 1.0 - \(clueDarkening) * vc_clueSurface(v_world, rc_normalize(v_normal), u_clueCell, u_clueShape,
                                                             u_cluePattern, \(clueAntialias));
            }
            color = vec4(rc_encodeColor(c), 1.0);
        }

        """
    }

    /// `ClockClueSet.darkening` as a GLSL float literal (0.45; research D5).
    static var clueDarkening: String { glslFloat(ClockClueSet.darkening) }

    /// `ClockClueSet.antialias` as a GLSL float literal (0.08 cell units; research D5).
    static var clueAntialias: String { glslFloat(ClockClueSet.antialias) }

    /// `fragment(partClass:)` with its `#include "vc/…"` lines resolved against `ShaderBundle.visualCoreIncludes`.
    /// `ShaderMeshRenderer` expands with an empty library, so the lit drawing hands it this pre-expanded text; the
    /// expanded text has no includes left, so the second expansion is a no-op (research D9).
    /// Throws `ShaderSourceError` when an include is unknown (the drawing then falls back to the unlit picture).
    static func expandedFragment(partClass: ClockPartClass) throws -> String {
        try ShaderBundle.visualCoreIncludes.expand(source: fragment(partClass: partClass),
                                                   named: fragmentName(partClass: partClass)).text
    }

    /// The shader-library name of the shared vertex stage (diagnostics only; the registry caches by source).
    static let vertexName: String = "ripple-clockwork-lit.vert"

    /// The shader-library name of `partClass`'s fragment program (diagnostics only).
    static func fragmentName(partClass: ClockPartClass) -> String {
        switch partClass {
        case .path: return "ripple-clockwork-path.frag"
        case .particle: return "ripple-clockwork-particle.frag"
        case .node: return "ripple-clockwork-node.frag"
        case .ring: return "ripple-clockwork-ring.frag"
        case .matte: return "ripple-clockwork-matte.frag"
        case .sheet: return "ripple-clockwork-sheet.frag"
        }
    }

    /// The `RC_CLASS` value of a part class (research D2): 0 path, 1 particle, 2 node, 3 ring, 4 matte, 5 sheet.
    static func classIndex(_ partClass: ClockPartClass) -> Int {
        switch partClass {
        case .path: return 0
        case .particle: return 1
        case .node: return 2
        case .ring: return 3
        case .matte: return 4
        case .sheet: return 5
        }
    }

    /// The part class of a scene part kind: path → path, particle → particle, node → node, gear → ring, volume →
    /// matte. The sheet is not a scene part; it is drawn from `ClockRippleSheet`.
    static func partClass(_ kind: ClockPartKind) -> ClockPartClass {
        switch kind {
        case .path: return .path
        case .particle: return .particle
        case .node: return .node
        case .gear: return .ring
        case .volume: return .matte
        }
    }

    /// The emissive core gain of `partClass` under `look`: `pathCore`, `particleCore`, `nodeCore`; 0 for ring, matte
    /// and sheet (they carry no core). Cost: O(1).
    static func core(_ partClass: ClockPartClass, look: ClockLook) -> Double {
        switch partClass {
        case .path: return look.pathCore
        case .particle: return look.particleCore
        case .node: return look.nodeCore
        case .ring, .matte, .sheet: return 0
        }
    }

    /// A finite `value` as a GLSL float literal with a decimal point (Swift's shortest round-trip form); a non-finite
    /// value gives "0.0".
    static func glslFloat(_ value: Double) -> String {
        guard value.isFinite else { return "0.0" }
        let text: String = "\(value)"
        return text.contains(".") || text.contains("e") ? text : text + ".0"
    }

    /// `vec3(x, y, z)` of `value` with `glslFloat` components.
    static func glslVec3(_ value: SIMD3<Double>) -> String {
        "vec3(\(glslFloat(value.x)), \(glslFloat(value.y)), \(glslFloat(value.z)))"
    }

    // MARK: Uniform upload

    /// Writes the look uniforms of `look` for a draw of `partClass` into the bound `program` (call after `use()`):
    /// the `LitLight` terms, rim power and intensity, the class's core gain, the film switch (1 or 0), thickness and
    /// index, each as Float. A uniform the compiler removed from this class's program (for example `u_film` in the
    /// matte program) is skipped rather than set, so no warning is recorded. Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: ClockLook, partClass: ClockPartClass) {
        func set(_ name: String, _ value: Double) {
            if program.uniforms[name] != nil { program.set(name, Float(value)) }
        }
        func set(_ name: String, _ value: SIMD3<Double>) {
            if program.uniforms[name] != nil { program.set(name, SIMD3<Float>(value)) }
        }
        let light: LitLight = look.light
        set(keyUniform, light.keyLight)
        set(keyIntensityUniform, light.keyIntensity)
        set(skyUniform, light.ambientSky)
        set(groundUniform, light.ambientGround)
        set(specularPowerUniform, light.specularPower)
        set(specularIntensityUniform, light.specularIntensity)
        set(rimPowerUniform, look.rimPower)
        set(rimIntensityUniform, look.rimIntensity)
        set(coreUniform, core(partClass, look: look))
        set(filmUniform, look.iridescence ? 1 : 0)
        set(filmThicknessUniform, look.filmThicknessNm)
        set(filmIndexUniform, look.filmIndex)
    }

    /// Writes `u_role` (when active; the sheet program drops it) from a linear role colour. Cost: O(1).
    @MainActor
    static func setRole(_ program: ShaderProgram, role: SIMD3<Double>) {
        if program.uniforms[roleUniform] != nil { program.set(roleUniform, SIMD3<Float>(role)) }
    }

    /// Writes `u_highlight` (when active: the ring program; the other programs drop it) as `gain` (R03-G02-06).
    /// Every ring renderer shares one program, so the drawing calls this on every part draw, with 0 for every part
    /// but the selected gear's ring; a non-finite or negative gain is written as 0. Cost: O(1).
    @MainActor
    static func setHighlight(_ program: ShaderProgram, gain: Double) {
        let value: Double = gain.isFinite ? max(gain, 0) : 0
        if program.uniforms[highlightUniform] != nil { program.set(highlightUniform, Float(value)) }
    }

    /// Writes the core gain `u_core` of a node part draw scaled by the celebration `factor` (R03-G02-07; research
    /// D5, `GuideCelebration.glowFactor`), after `setLookUniforms`: `look.nodeCore · factor`, written only for the
    /// node class (the other classes keep the gain `setLookUniforms` wrote). A factor that is not finite counts as 1;
    /// at factor 1 the written Float equals the one `setLookUniforms` wrote, so the R03-G02-06 picture is unchanged.
    /// The node luminance cap (`ClockLook.nodeLuminanceCap`) still applies after the core term. Cost: O(1).
    @MainActor
    static func setCelebration(_ program: ShaderProgram, look: ClockLook, partClass: ClockPartClass, factor: Double) {
        guard partClass == .node, program.uniforms[coreUniform] != nil else { return }
        let value: Double = factor.isFinite ? factor : 1
        program.set(coreUniform, Float(core(.node, look: look) * value))
    }

    /// Writes the clue uniforms of a part draw (R03-G02-07; research D5), each only when active: with a `clue` and a
    /// finite `cell` > 0, `u_clueOn` 1, `u_clueShape` and `u_cluePattern` the clue's raw values and `u_clueCell` the
    /// cell; otherwise (no clue, or a cell that is not finite and positive: fail closed, no clue) `u_clueOn` 0 and the
    /// other three 0, so no part ever inherits the previous part's clue from the shared program. Called on every part
    /// draw and on the sheet draw. Cost: O(1).
    @MainActor
    static func setClue(_ program: ShaderProgram, clue: ClockClue?, cell: Double) {
        let active: ClockClue? = (cell.isFinite && cell > 0) ? clue : nil
        if program.uniforms[clueOnUniform] != nil { program.set(clueOnUniform, Float(active == nil ? 0 : 1)) }
        if program.uniforms[clueShapeUniform] != nil {
            program.set(clueShapeUniform, Int32(active?.shape.rawValue ?? 0))
        }
        if program.uniforms[cluePatternUniform] != nil {
            program.set(cluePatternUniform, Int32(active?.pattern.rawValue ?? 0))
        }
        if program.uniforms[clueCellUniform] != nil {
            program.set(clueCellUniform, Float(active == nil ? 0 : cell))
        }
    }
}
#endif
