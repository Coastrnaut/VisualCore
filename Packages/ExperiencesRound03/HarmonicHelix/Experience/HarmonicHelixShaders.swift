// HarmonicHelixShaders — feature R03-G01-05 T-R03G0105-006 (agent C) (FR-R03G0105-001, 002; research D1, D2;
// data-model.md §HelixShading; contracts/look.md). The GLSL ES 3.00 sources of the lit Harmonic Helix drawing: one
// shared vertex stage (world-space meshes; model, view and projection uniforms; the world normal and the direction to
// the viewer as varyings), one shading function `hh_shade` that mirrors the CPU twin `HelixShading.shade` term by term,
// and one fragment program per part class chosen by `#define HH_CLASS` (0 spiral, 1 ring, 2 matte). Tier switches are
// uniforms (`u_iridescence`), never defines, so a tier change recompiles nothing (research D2).
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `shadingFunction` and its own `main` (T-R03G0105-007). No `#version` line: the shader library adds it.
//
// Numeric guards (plan §Numeric stability): a vector is normalised only when its squared length is above 1e-20, else
// it is the zero vector and every term using it is 0 (`vc_rimEmission` guards the same way); `pow` gets clamped
// non-negative bases; the luminance cap divides by max(Y, 1e-5); the colour is clamped to 0 … 1 and then encoded with
// the exact piecewise sRGB transfer that the emissive pass decodes.
//
// R03-G01-06 T-R03G0106-018 (agent C) (research D7; contracts/interaction.md): the selection highlight. Every fragment
// program declares `uniform float u_highlight` and passes it to `hh_shadeHighlighted`, which multiplies the spiral
// emission, rim and core (the twin `HelixShading.shade(…, highlight:)`; research D7, amendment 1). GLSL ES 3.00 has
// no uniform initialisers, so the drawing writes 1.0 on every part draw where the uniform is active (only the spiral
// program keeps it). The extra term is added after the R03-G01-05 sum, `whiter · e · (highlight − 1)` with
// e = rim + core · facing, which equals `whiter · e · highlight` mathematically and is exactly 0 at highlight 1, so an
// unhighlighted frame keeps the R03-G01-05 expression as it was.
// `hh_shade` keeps its signature and equals `hh_shadeHighlighted(…, 1.0)` (the look parity test calls it).
//
// R03-G01-07 T-R03G0107-013 (agent C) (FR-R03G0107-007; research D2; contracts/guide.md): the colour-independent
// clue. The vertex stage also writes the world position `v_world`. `hh_shadeHighlighted` is split into
// `hh_shadeLinear` (the linear colour before the clamp, the same operations in the same order) and `hh_encodeColor`
// (clamp, then the sRGB encoding), and equals their composition. Each fragment `main` includes `vc/clue3d.glsl`
// (kept out of `shadingFunction`, so the look parity test still needs only `header`) and, only while
// `u_clueOn > 0.5`, multiplies the linear colour by `1 − 0.45 · vc_clueSurface(v_world, n̂, u_clueCell, u_clueShape,
// u_cluePattern, 0.08)` before the clamp and encode, the twin `HelixShading.shade(…, clue:position:cell:)`. The
// term sits behind a uniform branch, so with `u_clueOn = 0` no clue operation runs and the encoded colour is the
// R03-G01-06 one. The four clue uniforms have no initialisers: the drawing writes them on every part draw
// (`setClue`), with `u_clueOn = 0` for parts without a clue, because programs are shared by every part of a class
// and a value written for one part would otherwise persist into the next.
#if os(iOS)
import HarmonicHelixScene
import VisualCoreRendering
import VisualCoreShaderSource

/// The GLSL sources and uniform names of the lit Harmonic Helix drawing (see the file header).
enum HarmonicHelixShaders {
    // MARK: Uniform names

    /// `mat4` model transform (world-space meshes: identity).
    static let modelUniform: String = "u_model"
    /// `mat4` view transform of the camera.
    static let viewUniform: String = "u_view"
    /// `mat4` projection (GL clip space).
    static let projectionUniform: String = "u_projection"
    /// `vec3` world position of the camera.
    static let eyeUniform: String = "u_eye"
    /// `vec3` linear RGB of the part's colour role (`HelixColorRole.linear`).
    static let roleUniform: String = "u_role"
    /// `vec3` unit key-light direction (towards the light).
    static let keyLightUniform: String = "u_keyLight"
    /// `float` key-light intensity.
    static let keyIntensityUniform: String = "u_keyIntensity"
    /// `vec3` linear ambient of an upward normal (n̂.z = 1).
    static let ambientSkyUniform: String = "u_ambientSky"
    /// `vec3` linear ambient of a downward normal (n̂.z = −1).
    static let ambientGroundUniform: String = "u_ambientGround"
    /// `vec2` (specular power, specular intensity).
    static let specularUniform: String = "u_specular"
    /// `vec2` (rim power, rim intensity).
    static let rimUniform: String = "u_rim"
    /// `float` spiral core emission.
    static let spiralCoreUniform: String = "u_spiralCore"
    /// `float` 1 with ring iridescence, 0 without.
    static let iridescenceUniform: String = "u_iridescence"
    /// `vec2` (film thickness in nm, film index).
    static let filmUniform: String = "u_film"
    /// `float` spiral emission factor of the part draw (R03-G01-06): 1 except `HelixInputSettings.highlightRim` on the
    /// selected spiral. Declared by every fragment program; active only in the spiral program. R03-G01-07: the
    /// celebration glow raises it on every spiral to max(selection, glow factor), at most 2 (research D8).
    static let highlightUniform: String = "u_highlight"
    /// `int` `ClueShape` raw value of the part's clue (R03-G01-07); read only while `u_clueOn` is 1.
    static let clueShapeUniform: String = "u_clueShape"
    /// `int` `CluePattern` raw value of the part's clue (R03-G01-07); read only while `u_clueOn` is 1.
    static let cluePatternUniform: String = "u_cluePattern"
    /// `float` 1 when the part draws its clue, 0 otherwise (R03-G01-07).
    static let clueOnUniform: String = "u_clueOn"
    /// `float` clue cell size in world units, `HelixClueSet.cell(for:)` (R03-G01-07).
    static let clueCellUniform: String = "u_clueCell"

    /// The look uniforms `setLookUniforms` writes, in declaration order.
    static let lookUniforms: [String] = [
        keyLightUniform, keyIntensityUniform, ambientSkyUniform, ambientGroundUniform, specularUniform, rimUniform,
        spiralCoreUniform, iridescenceUniform, filmUniform,
    ]

    // MARK: Sources

    /// The fragment header: the float precision and the shared surface terms (`vc_rimEmission`, `vc_thinFilm`).
    static let header: String = "precision highp float;\n#include \"vc/surface.glsl\"\n"

    /// The shared vertex stage: `a_position` (location 0) and `a_normal` (location 1) in world space; outputs the world
    /// normal `v_normal` (the model's upper 3 × 3 applied; model is a rotation or identity), `v_toViewer`
    /// (`u_eye` − world position) and the world position `v_world` (R03-G01-07, the clue's surface position). Neither
    /// direction is normalised here; `hh_shade` normalises with its guard.
    static let vertex: String = """
    precision highp float;
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    uniform mat4 u_model;
    uniform mat4 u_view;
    uniform mat4 u_projection;
    uniform vec3 u_eye;
    out vec3 v_normal;
    out vec3 v_toViewer;
    out vec3 v_world;
    void main() {
        vec4 world = u_model * vec4(a_position, 1.0);
        v_normal = mat3(u_model) * a_normal;
        v_toViewer = u_eye - world.xyz;
        v_world = world.xyz;
        gl_Position = u_projection * u_view * world;
    }

    """

    /// The look uniforms, `vec3 hh_shadeHighlighted(int cls, vec3 role, vec3 n, vec3 v, float highlight)` and
    /// `vec3 hh_shade(int cls, vec3 role, vec3 n, vec3 v)`: the sRGB-encoded colour 0 … 1 of class `cls` (0 spiral,
    /// 1 ring, 2 matte) for linear role colour `role`, normal `n` and direction to the viewer `v`, term by term as
    /// `HelixShading.shade` (data-model.md §HelixShading). `highlight` (1 … 1.5) multiplies the spiral emission;
    /// `hh_shade` is `hh_shadeHighlighted` at highlight 1. Needs `header` before it.
    ///
    /// R03-G01-07: `vec3 hh_shadeLinear(int cls, vec3 role, vec3 n, vec3 v, float highlight)` is the linear colour
    /// before the clamp and `vec3 hh_encodeColor(vec3 c)` clamps to 0 … 1 and encodes; `hh_shadeHighlighted` is
    /// `hh_encodeColor(hh_shadeLinear(…))`, the same operations in the same order as before the split.
    static let shadingFunction: String = """
    uniform vec3 u_keyLight;
    uniform float u_keyIntensity;
    uniform vec3 u_ambientSky;
    uniform vec3 u_ambientGround;
    uniform vec2 u_specular;
    uniform vec2 u_rim;
    uniform float u_spiralCore;
    uniform float u_iridescence;
    uniform vec2 u_film;
    // x / |x| when |x|² > 1e-20, else the zero vector (every term using it is then 0).
    vec3 hh_normalize(vec3 x) {
        float lengthSquared = dot(x, x);
        return lengthSquared > 1e-20 ? x / sqrt(lengthSquared) : vec3(0.0);
    }
    // Rec. 709 luminance of a linear colour.
    float hh_luminance(vec3 c) {
        return dot(c, vec3(0.2126, 0.7152, 0.0722));
    }
    // c · min(1, 0.25 / max(Y(c), 1e-5)): luminance held at or below 0.25 (research D1).
    vec3 hh_cap(vec3 c) {
        return c * min(1.0, 0.25 / max(hh_luminance(c), 1e-5));
    }
    // Exact piecewise sRGB encoding of a linear value in 0 … 1.
    float hh_encode(float x) {
        return x <= 0.0031308 ? 12.92 * x : 1.055 * pow(x, 1.0 / 2.4) - 0.055;
    }
    // The linear colour of class cls before the clamp (R03-G01-07: the clue darkening applies to it).
    vec3 hh_shadeLinear(int cls, vec3 role, vec3 n, vec3 v, float highlight) {
        vec3 nh = hh_normalize(n);
        vec3 vh = hh_normalize(v);
        vec3 lh = hh_normalize(u_keyLight);
        vec3 hv = hh_normalize(lh + vh);
        vec3 ambient = mix(u_ambientGround, u_ambientSky, 0.5 + 0.5 * nh.z);
        float diffuse = u_keyIntensity * max(dot(nh, lh), 0.0);
        float spec = dot(vh, vh) > 0.5 ? u_specular.y * pow(max(dot(nh, hv), 0.0), u_specular.x) : 0.0;
        vec3 c = role * (ambient + vec3(diffuse)) + vec3(spec);
        float facing = max(dot(nh, vh), 0.0);
        if (cls == 0) {
            float rim = vc_rimEmission(nh, vh, u_rim.x, u_rim.y);
            vec3 whiter = mix(role, vec3(1.0), 0.5);
            c = c + whiter * (rim + u_spiralCore * facing);
            // The selection highlight: emission · highlight in total; exactly 0 here at highlight 1 (research D7,
            // amendment 1).
            c = c + whiter * ((rim + u_spiralCore * facing) * (highlight - 1.0));
        } else if (cls == 1) {
            if (u_iridescence > 0.5) {
                c = c + 0.5 * vc_thinFilm(facing, u_film.x, u_film.y);
            }
            c = hh_cap(c);
        } else {
            c = hh_cap(c);
        }
        return c;
    }
    // The clamp to 0 … 1 and the exact sRGB encoding of a linear colour.
    vec3 hh_encodeColor(vec3 c) {
        vec3 k = clamp(c, 0.0, 1.0);
        return vec3(hh_encode(k.r), hh_encode(k.g), hh_encode(k.b));
    }
    vec3 hh_shadeHighlighted(int cls, vec3 role, vec3 n, vec3 v, float highlight) {
        return hh_encodeColor(hh_shadeLinear(cls, role, n, v, highlight));
    }
    vec3 hh_shade(int cls, vec3 role, vec3 n, vec3 v) {
        return hh_shadeHighlighted(cls, role, n, v, 1.0);
    }

    """

    /// The fragment program of `partClass`: `header`, `#define HH_CLASS <raw value>`, `shadingFunction`,
    /// `#include "vc/clue3d.glsl"`, the clue uniforms and a `main` that takes `hh_shadeLinear(HH_CLASS, u_role,
    /// v_normal, v_toViewer, u_highlight)`, multiplies it by `1 − HelixClueSet.darkening · vc_clueSurface(v_world,
    /// n̂, u_clueCell, u_clueShape, u_cluePattern, HelixClueSet.antialias)` only while `u_clueOn > 0.5` (research D2)
    /// and writes `vec4(hh_encodeColor(c), 1.0)` (opaque). With `u_clueOn = 0` this is
    /// `hh_shadeHighlighted(HH_CLASS, u_role, v_normal, v_toViewer, u_highlight)`. `u_highlight` and the clue uniforms
    /// must be written on every draw where they are active (see `setHighlight`, `setClue`).
    static func fragment(partClass: HelixPartClass) -> String {
        header + "#define HH_CLASS \(partClass.rawValue)\n" + shadingFunction + """
        #include "vc/clue3d.glsl"
        uniform vec3 u_role;
        uniform float u_highlight;
        uniform int u_clueShape;
        uniform int u_cluePattern;
        uniform float u_clueOn;
        uniform float u_clueCell;
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec3 v_world;
        out vec4 color;
        void main() {
            vec3 c = hh_shadeLinear(HH_CLASS, u_role, v_normal, v_toViewer, u_highlight);
            if (u_clueOn > 0.5) {
                c *= 1.0 - \(clueDarkening) * u_clueOn * vc_clueSurface(v_world, hh_normalize(v_normal), u_clueCell,
                                                                      u_clueShape, u_cluePattern, \(clueAntialias));
            }
            color = vec4(hh_encodeColor(c), 1.0);
        }

        """
    }

    /// `HelixClueSet.darkening` as a GLSL float literal (0.45; research D2).
    static var clueDarkening: String { glslFloat(HelixClueSet.darkening) }

    /// `HelixClueSet.antialias` as a GLSL float literal (0.08 cell units; research D2).
    static var clueAntialias: String { glslFloat(HelixClueSet.antialias) }

    /// A finite `value` as a GLSL float literal with a decimal point (Swift's shortest round-trip form, which never
    /// uses an exponent for 1e-4 ≤ |value| < 2^53); a non-finite value gives "0.0", which turns the term off.
    static func glslFloat(_ value: Double) -> String {
        guard value.isFinite else { return "0.0" }
        let text: String = "\(value)"
        return text.contains(".") || text.contains("e") ? text : text + ".0"
    }

    /// `fragment(partClass:)` with its `#include "vc/…"` lines resolved against `ShaderBundle.visualCoreIncludes`.
    /// `ShaderMeshRenderer` expands with an empty library, so the lit drawing hands it this pre-expanded text; the
    /// expanded text keeps its leading `#version` line and has no includes left, so the second expansion is a no-op.
    /// Throws `ShaderSourceError` when an include is unknown (the drawing then falls back to the unlit picture).
    static func expandedFragment(partClass: HelixPartClass) throws -> String {
        try ShaderBundle.visualCoreIncludes.expand(source: fragment(partClass: partClass),
                                                   named: fragmentName(partClass: partClass)).text
    }

    /// The shader-library name of the shared vertex stage (diagnostics only; the registry caches by source).
    static let vertexName: String = "harmonic-helix-lit.vert"

    /// The shader-library name of `partClass`'s fragment program (diagnostics only).
    static func fragmentName(partClass: HelixPartClass) -> String {
        switch partClass {
        case .spiral: return "harmonic-helix-spiral.frag"
        case .ring: return "harmonic-helix-ring.frag"
        case .matte: return "harmonic-helix-matte.frag"
        }
    }

    /// The part class of a part kind (contracts/look.md): spiral → spiral, ring → ring, volume and marker → matte.
    static func partClass(_ kind: HelixPartKind) -> HelixPartClass {
        switch kind {
        case .spiral: return .spiral
        case .ring: return .ring
        case .volume, .marker: return .matte
        }
    }

    // MARK: Uniform upload

    /// Writes the look uniforms of `look` into the bound `program` (call after `use()`): `u_keyLight`,
    /// `u_keyIntensity`, `u_ambientSky`, `u_ambientGround`, `u_specular` (power, intensity), `u_rim` (power,
    /// intensity), `u_spiralCore`, `u_iridescence` (1 or 0) and `u_film` (thickness nm, index), each as Float. A
    /// uniform the compiler removed from this class's program (for example `u_film` in the matte program) is skipped
    /// rather than set, so no warning is recorded. Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: HelixLook) {
        func active(_ name: String) -> Bool { program.uniforms[name] != nil }
        if active(keyLightUniform) { program.set(keyLightUniform, SIMD3<Float>(look.keyLight)) }
        if active(keyIntensityUniform) { program.set(keyIntensityUniform, Float(look.keyIntensity)) }
        if active(ambientSkyUniform) { program.set(ambientSkyUniform, SIMD3<Float>(look.ambientSky)) }
        if active(ambientGroundUniform) { program.set(ambientGroundUniform, SIMD3<Float>(look.ambientGround)) }
        if active(specularUniform) {
            program.set(specularUniform, SIMD2<Float>(Float(look.specularPower), Float(look.specularIntensity)))
        }
        if active(rimUniform) {
            program.set(rimUniform, SIMD2<Float>(Float(look.rimPower), Float(look.rimIntensity)))
        }
        if active(spiralCoreUniform) { program.set(spiralCoreUniform, Float(look.spiralCore)) }
        if active(iridescenceUniform) { program.set(iridescenceUniform, Float(look.iridescence ? 1 : 0)) }
        if active(filmUniform) {
            program.set(filmUniform, SIMD2<Float>(Float(look.filmThicknessNm), Float(look.filmIndex)))
        }
    }

    /// Writes `u_role` (when active) from a linear role colour. Cost: O(1).
    @MainActor
    static func setRole(_ program: ShaderProgram, role: SIMD3<Double>) {
        if program.uniforms[roleUniform] != nil { program.set(roleUniform, SIMD3<Float>(role)) }
    }

    /// Writes `u_highlight` (when active: the spiral program; the ring and matte programs drop it) as `factor`.
    /// Called on every part draw, with 1 for every part but the highlighted spiral, so no program ever reads the
    /// GL default 0. Cost: O(1).
    @MainActor
    static func setHighlight(_ program: ShaderProgram, factor: Double) {
        if program.uniforms[highlightUniform] != nil { program.set(highlightUniform, Float(factor)) }
    }

    /// Writes the clue uniforms of a part draw (R03-G01-07; research D2), each only when active: with a `clue` and a
    /// finite `cell` > 0, `u_clueOn` 1, `u_clueShape` and `u_cluePattern` the clue's raw values and `u_clueCell` the
    /// cell; otherwise (no clue, or a cell that is not finite and positive: fail closed, no clue) `u_clueOn` 0 and the
    /// other three 0, so no part ever inherits the previous part's clue from the shared program. Called on every part
    /// draw. Cost: O(1).
    @MainActor
    static func setClue(_ program: ShaderProgram, clue: HelixClue?, cell: Double) {
        let active: HelixClue? = (cell.isFinite && cell > 0) ? clue : nil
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
