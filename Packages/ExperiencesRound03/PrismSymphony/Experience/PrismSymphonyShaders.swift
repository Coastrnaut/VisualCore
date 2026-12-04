// PrismSymphonyShaders — feature R03-G03-05 T-R03G0305-014 (agent F) (FR-R03G0305-001, 002, 003, 005, 006, 008;
// research D2, D4, D5, D8; data-model.md §PrismShading; plan §Boundary APIs; contracts/look.md). The GLSL ES 3.00
// sources of the lit Prism Symphony drawing: one shared vertex stage (world-space meshes; one model-view-projection
// uniform; the normal, the direction to the viewer, the uv and the world position as varyings), one shading function
// `ps_shade` that mirrors the CPU twin `PrismShading.shade` term by term, and one fragment program per part class
// chosen by `#define PS_CLASS` (0 voice, 1 prism glass, 2 chord ring, 3 link; `PrismPartClass.rawValue`). Tier
// switches, the beat and the ring state are uniforms, never defines, so a tier change, a beat or a ring that starts to
// sound recompiles nothing (FR-R03G0305-004).
//
// The shading, in linear light, term by term as `PrismShading.linearColor` (lit = vc_litBase(n, v, key, keyI, sky,
// ground), highlight = vc_litSpecular(n, v, key, specPow, specI), n̂ and v̂ from the shared `vc_litNormalize`):
// - voice (0): colour = vc_hueWheel(uv.x · steps, steps, L, C, startRad) (`u_wheel`; uv.x carries the fractional step
//   ÷ 12, spec clarification 1); colour · lit + highlight + colour · (vc_rimEmission(n, v, rimPow, rimI) + gain),
//   gain = voiceCore · (1 + waveAmplitude · sin(2π · fract(x ÷ waveLength − b ÷ P)) + rhythmAmplitude · sin(2π ·
//   fract(b ÷ P))), x the world x, b the beat, P the period; no cap;
// - prism (1): role · glassAlbedo · lit + glassSpecular · highlight, + filmWeight · vc_thinFilm(clamp(n̂ · v̂, 0, 1),
//   filmNm, filmIndex) when the film is on, + prismRim · (1 − |n̂ · v̂|)^rimPow (white), then vc_capLuminance(·, cap);
// - ring (2): sounded: chord · lit + highlight + ringCore · chord, no cap; unsounded: unsoundedGrey · lit + highlight,
//   vc_capLuminance(·, cap);
// - link (3): matte, role · linkAlbedo · lit, vc_capLuminance(·, cap);
// - the luminance-preserving desaturation (negative channels to 0; above 1, mixed towards its own grey until the
//   largest channel is 1, `PrismShading.fitted`) and the shared sRGB encoding `vc_srgbEncode` (the emissive pass
//   decodes it).
// `cap` is `PrismLook.partLuminanceCap` (0.25), written as `u_cap`; the unsounded grey is `PrismLook.unsoundedGrey`,
// baked as a literal; the wheel is `PrismLook.wheel.uniforms`. No constant has a second copy here.
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `shadingFunction` and its own `main` (T-R03G0305-015) and expands the result with `expanded(_:named:)`. No
// `#version` line: the shader library adds it. The fragment programs are handed to `LitPartDrawing` pre-expanded
// against `ShaderBundle.visualCoreIncludes`, because `ShaderMeshRenderer` expands with an empty library; a program
// whose expansion fails keeps its include lines, so its build throws and the drawing falls back to the unlit picture.
//
// Numeric guards (plan §Numeric stability): vectors are normalised by the shared `vc_litNormalize` (zero below a
// squared length of 1e-20) and every term using a zero vector is 0 or the ambient; the luminance cap divides by
// max(Y, 1e-5) inside `vc_capLuminance`; the wave length and the period are floored (1e-6, 1) before a division; the
// colour is clamped to 0 … 1 by the encoding.
//
// The selection highlight — feature R03-G03-06 T-R03G0306-021 (agent E) (FR-R03G0306-006; spec clarification 3;
// research D5; contracts/interaction.md): `shadingFunction` declares `uniform float u_highlight;` (0.0 until written)
// and `ps_shadeLinear` / `ps_shade` take the highlight h as their last parameter (`main` passes `u_highlight`):
// - prism (1): after the rim term and before the cap, c = c + h · role; the cap is h > 0 ? 0.40 : `u_cap`;
// - ring (2): sounded: chord · lit + highlight + chord · core + chord · h (no cap); unsounded: unsoundedGrey · lit +
//   highlight + unsoundedGrey · h, capped at h > 0 ? 0.40 : `u_cap`;
// - voice (0) and link (3): no highlight.
// 0.40 is `PrismLook.highlightLuminanceCap`, baked as a literal. With h = 0 every added term is an exact +0.0 and the
// cap stays `u_cap`, so the R03-G03-05 output is bit-identical. The nine-argument `ps_shade` overload (h = 0.0) keeps
// the R03-G03-05 parity fragment's call unchanged. `PrismShading.shade(…, highlight:)` is the CPU twin.
#if os(iOS)
import PrismSymphonyScene
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreShaderSource

/// The GLSL sources and uniform names of the lit Prism Symphony drawing (see the file header).
enum PrismSymphonyShaders {
    // MARK: Uniform names

    /// `mat4` projection · view (world-space meshes: the model is the identity).
    static let mvpUniform: String = "u_mvp"
    /// `vec3` world position of the camera.
    static let eyeUniform: String = "u_eye"
    /// `vec3` linear RGB of the part's colour role (`PrismColorRole.linear`); read by the prism and link programs.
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
    /// `float` rim power, `PrismLook.rimPower` (voice rim emission and prism rim light).
    static let rimPowerUniform: String = "u_rimPow"
    /// `float` voice rim intensity, `PrismLook.rimIntensity`.
    static let rimIntensityUniform: String = "u_rimI"
    /// `float` emissive core gain of the drawn class: `voiceCore` (voice), `ringCore` (ring), 0 otherwise.
    static let coreUniform: String = "u_core"
    /// `float` glass rim light of the prisms, `PrismLook.prismRim`.
    static let prismRimUniform: String = "u_prismRim"
    /// `float` 1 with prism iridescence (`PrismLook.iridescence`), 0 without.
    static let filmUniform: String = "u_film"
    /// `float` film thickness in nm, `PrismLook.filmThicknessNm`.
    static let filmThicknessUniform: String = "u_filmNm"
    /// `float` film index, `PrismLook.filmIndex`.
    static let filmIndexUniform: String = "u_filmIndex"
    /// `vec4` the hue wheel (steps, lightness, chroma, start radians), `PrismLook.wheel.uniforms`.
    static let wheelUniform: String = "u_wheel"
    /// `vec4` the wave and rhythm (waveLength, waveAmplitude, rhythmAmplitude, beatPeriod) of `PrismLook`.
    static let waveUniform: String = "u_wave"
    /// `float` the beat, 0 … beatPeriod − 1 (research D8).
    static let beatUniform: String = "u_beat"
    /// `float` 1 when the drawn ring's junction sounds, 0 otherwise (`PrismRingStates.sounded`).
    static let soundedUniform: String = "u_sounded"
    /// `vec3` linear chord colour of the drawn ring (`PrismRingStates.chord`); read only while sounded.
    static let chordUniform: String = "u_chord"
    /// `float` the part luminance cap, `PrismLook.partLuminanceCap` (0.25).
    static let capUniform: String = "u_cap"
    /// `float` the selection highlight gain of the part draw (R03-G03-06): `PrismSymphonyInputSettings.highlightGain`
    /// on the selected prism or ring part, 0 on every other part (the default, which keeps the R03-G03-05 picture).
    static let highlightUniform: String = "u_highlight"

    /// The look uniforms `setLookUniforms` writes, in declaration order.
    static let lookUniforms: [String] = [
        keyUniform, keyIntensityUniform, skyUniform, groundUniform, specularPowerUniform, specularIntensityUniform,
        rimPowerUniform, rimIntensityUniform, coreUniform, prismRimUniform, filmUniform, filmThicknessUniform,
        filmIndexUniform, wheelUniform, waveUniform, capUniform,
    ]

    // MARK: Constants

    /// The draw order of the part classes, as `PrismPartClass.rawValue`s (plan §Context lifecycle): link, prism,
    /// ring, voice.
    static let classOrder: [Int] = [
        PrismPartClass.link.rawValue, PrismPartClass.prism.rawValue, PrismPartClass.ring.rawValue,
        PrismPartClass.voice.rawValue,
    ]

    // MARK: Sources

    /// The fragment header: the float precision and the shared terms (`vc/lighting.glsl`, `vc/surface.glsl`,
    /// `vc/hue.glsl` with `vc/spectral.glsl`, `vc/color.glsl`).
    static let header: String = """
    precision highp float;
    #include "vc/lighting.glsl"
    #include "vc/surface.glsl"
    #include "vc/hue.glsl"
    #include "vc/color.glsl"

    """

    /// The shared vertex stage: `a_position` (location 0), `a_normal` (location 1) and `a_uv` (location 2) in world
    /// space; outputs `v_normal`, `v_toViewer` (`u_eye` − position), `v_uv` and `v_world` (the world position; the
    /// wave reads its x). Neither direction is normalised here; the shading normalises with the shared guard.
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

    /// The look, beat, ring and highlight uniforms, `float ps_voiceGain(float x, float b)`, `vec3 ps_shadeLinear(...)`
    /// and `vec3 ps_shade(int cls, vec3 role, vec3 n, vec3 v, float uvx, float x, float b, float sounded, vec3 chord,
    /// float h)`:
    /// the sRGB-encoded colour 0 … 1 of class `cls` (0 voice, 1 prism, 2 ring, 3 link) for linear role colour `role`,
    /// normal `n`, direction to the viewer `v`, voice uv.x `uvx` (step ÷ 12), world x `x`, beat `b`, ring state
    /// `sounded` (0 or 1), chord colour `chord` and selection highlight `h` (0 … 1; R03-G03-06), term by term as
    /// `PrismShading.shade` (see the file header). The beat, ring state and highlight are arguments, so a parity test
    /// passes literals; the programs pass `u_beat`, `u_sounded`, `u_chord` and `u_highlight`. A nine-argument
    /// `ps_shade` overload without `h` shades with h = 0.0 (the R03-G03-05 call). Needs `header` before it.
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
        uniform float u_prismRim;
        uniform float u_film;
        uniform float u_filmNm;
        uniform float u_filmIndex;
        uniform vec4 u_wheel;
        uniform vec4 u_wave;
        uniform float u_beat;
        uniform float u_sounded;
        uniform vec3 u_chord;
        uniform float u_cap;
        uniform float u_highlight;
        // The voice core gain at world x and beat b (spec §Wave and rhythm): phases reduced mod 1 before the sine.
        float ps_voiceGain(float x, float b) {
            float period = max(u_wave.w, 1.0);
            float beatPhase = fract(b / period);
            float wavePhase = fract(x / max(u_wave.x, 1e-6) - beatPhase);
            return u_core * (1.0 + u_wave.y * sin(\(glslFloat(2 * Double.pi)) * wavePhase)
                + u_wave.z * sin(\(glslFloat(2 * Double.pi)) * beatPhase));
        }
        // The linear colour of class cls before the clamp (`PrismShading.linearColor`, term by term).
        vec3 ps_shadeLinear(int cls, vec3 role, vec3 n, vec3 v, float uvx, float x, float b, float sounded,
                            vec3 chord, float h) {
            vec3 lit = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            float highlight = vc_litSpecular(n, v, u_key, u_specPow, u_specI);
            vec3 nh = vc_litNormalize(n);
            vec3 vh = vc_litNormalize(v);
            float cosine = dot(nh, vh);
            vec3 c;
            if (cls == 0) {
                vec3 colour = vc_hueWheel(uvx * u_wheel.x, u_wheel.x, u_wheel.y, u_wheel.z, u_wheel.w);
                float rim = vc_rimEmission(n, v, u_rimPow, u_rimI);
                c = colour * lit + vec3(highlight) + colour * (rim + ps_voiceGain(x, b));
            } else if (cls == 1) {
                c = role * \(glslFloat(PrismShading.glassAlbedo)) * lit
                    + vec3(\(glslFloat(PrismShading.glassSpecular)) * highlight);
                if (u_film > 0.5) {
                    c = c + \(glslFloat(PrismShading.filmWeight))
                        * vc_thinFilm(clamp(cosine, 0.0, 1.0), u_filmNm, u_filmIndex);
                }
                vec3 faced = cosine < 0.0 ? -nh : nh;
                c = c + vec3(vc_rimEmission(faced, vh, u_rimPow, u_prismRim));
                c = c + h * role;
                c = vc_capLuminance(c, h > 0.0 ? \(glslFloat(highlightLuminanceCap)) : u_cap);
            } else if (cls == 2) {
                if (sounded > 0.5) {
                    c = chord * lit + vec3(highlight) + chord * u_core + chord * h;
                } else {
                    vec3 grey = \(glslVec3(unsoundedGrey)) * lit + vec3(highlight) + \(glslVec3(unsoundedGrey)) * h;
                    c = vc_capLuminance(grey, h > 0.0 ? \(glslFloat(highlightLuminanceCap)) : u_cap);
                }
            } else {
                c = vc_capLuminance(role * \(glslFloat(PrismShading.linkAlbedo)) * lit, u_cap);
            }
            return c;
        }
        // The sRGB-encoded colour 0 … 1 (`PrismShading.shade`).
        vec3 ps_shade(int cls, vec3 role, vec3 n, vec3 v, float uvx, float x, float b, float sounded, vec3 chord,
                      float h) {
            vec3 c = max(ps_shadeLinear(cls, role, n, v, uvx, x, b, sounded, chord, h), vec3(0.0));
            float peak = max(c.r, max(c.g, c.b));
            if (peak > 1.0) {
                float y = dot(c, vec3(0.2126, 0.7152, 0.0722));
                c = y < 1.0 ? min(c + (peak - 1.0) / (peak - y) * (vec3(y) - c), vec3(1.0)) : vec3(1.0);
            }
            return vc_srgbEncode(c);
        }
        // Without a highlight (h = 0.0): the R03-G03-05 call.
        vec3 ps_shade(int cls, vec3 role, vec3 n, vec3 v, float uvx, float x, float b, float sounded, vec3 chord) {
            return ps_shade(cls, role, n, v, uvx, x, b, sounded, chord, 0.0);
        }

        """
    }

    /// The fragment program of `partClass`: `header`, `#define PS_CLASS <rawValue>`, `shadingFunction` and a `main`
    /// that writes `vec4(ps_shade(PS_CLASS, u_role, v_normal, v_toViewer, v_uv.x, v_world.x, u_beat, u_sounded,
    /// u_chord, u_highlight), 1)` (opaque).
    static func fragment(partClass: PrismPartClass) -> String {
        header + "#define PS_CLASS \(partClass.rawValue)\n" + shadingFunction + """
        uniform vec3 u_role;
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            color = vec4(ps_shade(PS_CLASS, u_role, v_normal, v_toViewer, v_uv.x, v_world.x, u_beat, u_sounded,
                                  u_chord, u_highlight), 1.0);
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
    static func expandedFragment(partClass: PrismPartClass) throws -> String {
        try expanded(fragment(partClass: partClass), named: fragmentName(partClass: partClass))
    }

    /// The shader-library name of the shared vertex stage (diagnostics only; the registry caches by source).
    static let vertexName: String = "prism-symphony-lit.vert"

    /// The shader-library name of `partClass`'s fragment program (diagnostics only).
    static func fragmentName(partClass: PrismPartClass) -> String {
        switch partClass {
        case .voice: return "prism-symphony-voice.frag"
        case .prism: return "prism-symphony-prism.frag"
        case .ring: return "prism-symphony-ring.frag"
        case .link: return "prism-symphony-link.frag"
        }
    }

    /// The program of `partClass` for `LitPartDrawing`: the vertex stage and the pre-expanded fragment. When the
    /// expansion fails the unexpanded fragment is returned, so the renderer build throws and the drawing falls back
    /// (fail closed). Cost: O(1) after the first call per class (cached). Deterministic.
    static func programSource(partClass: PrismPartClass) -> LitProgramSource {
        programSources[partClass.rawValue] ?? makeSource(partClass)
    }

    /// The program of class index `classIndex` (`PrismPartClass.rawValue`), the `programs` closure of the drawing. An
    /// index outside 0 … 3 gives a fragment with an `#error` line, so its build throws (fail closed).
    static func programSource(classIndex: Int) -> LitProgramSource {
        if let partClass = PrismPartClass(rawValue: classIndex) { return programSource(partClass: partClass) }
        return LitProgramSource(vertex: vertex, fragment: "#error unknown Prism Symphony part class \(classIndex)\n",
                                vertexName: vertexName, fragmentName: "prism-symphony-unknown.frag")
    }

    /// The four programs, expanded once.
    private static let programSources: [Int: LitProgramSource] = {
        var table: [Int: LitProgramSource] = [:]
        for raw in 0...3 {
            guard let partClass = PrismPartClass(rawValue: raw) else { continue }
            table[raw] = makeSource(partClass)
        }
        return table
    }()

    private static func makeSource(_ partClass: PrismPartClass) -> LitProgramSource {
        let fragmentText: String = (try? expandedFragment(partClass: partClass)) ?? fragment(partClass: partClass)
        return LitProgramSource(vertex: vertex, fragment: fragmentText, vertexName: vertexName,
                                fragmentName: fragmentName(partClass: partClass))
    }

    /// The emissive core gain of `partClass` under `look`: `voiceCore` (voice), `ringCore` (ring), 0 for prism and
    /// link. The ring program reads it only while sounded. Cost: O(1).
    static func core(_ partClass: PrismPartClass, look: PrismLook) -> Double {
        switch partClass {
        case .voice: return look.voiceCore
        case .ring: return look.ringCore
        case .prism, .link: return 0
        }
    }

    /// The part luminance cap: `PrismLook.partLuminanceCap` (one owner).
    static var luminanceCap: Double { PrismLook.partLuminanceCap }

    /// The luminance cap of a highlighted prism or ring: `PrismLook.highlightLuminanceCap` (0.40; one owner,
    /// R03-G03-06).
    static var highlightLuminanceCap: Double { PrismLook.highlightLuminanceCap }

    /// The linear grey of an unsounded ring: `PrismLook.unsoundedGrey` (one owner).
    static var unsoundedGrey: SIMD3<Double> { PrismLook.unsoundedGrey }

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

    /// `beat` reduced into 0 … period − 1 (a non-positive period gives 0). Cost: O(1). Deterministic.
    static func reducedBeat(_ beat: Int, period: Int) -> Int {
        guard period > 0 else { return 0 }
        let r: Int = beat % period
        return r < 0 ? r + period : r
    }

    // MARK: Uniform upload

    /// Writes the look uniforms of `look` for a draw of `partClass` into the bound `program` (call after `use()`):
    /// the `LitLight` terms, rim power and intensity, the class's core gain, the prism rim, the film switch (1 or 0),
    /// thickness and index, the wheel (`PrismLook.wheel.uniforms`), the wave (length, amplitude, rhythm, period) and
    /// the cap (`PrismLook.partLuminanceCap`), each as Float. A uniform the compiler removed from this class's program
    /// is skipped rather than set, so no warning is recorded. Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: PrismLook, partClass: PrismPartClass) {
        let light: LitLight = look.light
        set(program, keyUniform, light.keyLight)
        set(program, keyIntensityUniform, light.keyIntensity)
        set(program, skyUniform, light.ambientSky)
        set(program, groundUniform, light.ambientGround)
        set(program, specularPowerUniform, light.specularPower)
        set(program, specularIntensityUniform, light.specularIntensity)
        set(program, rimPowerUniform, look.rimPower)
        set(program, rimIntensityUniform, look.rimIntensity)
        set(program, coreUniform, core(partClass, look: look))
        set(program, prismRimUniform, look.prismRim)
        set(program, filmUniform, look.iridescence ? 1 : 0)
        set(program, filmThicknessUniform, look.filmThicknessNm)
        set(program, filmIndexUniform, look.filmIndex)
        if program.uniforms[wheelUniform] != nil { program.set(wheelUniform, PrismLook.wheel.uniforms) }
        if program.uniforms[waveUniform] != nil {
            program.set(waveUniform, SIMD4<Float>(Float(look.waveLength), Float(look.waveAmplitude),
                                                  Float(look.rhythmAmplitude), Float(look.beatPeriod)))
        }
        set(program, capUniform, luminanceCap)
    }

    /// Writes `u_beat` as `beat` reduced into 0 … `look.beatPeriod` − 1 (research D8). Cost: O(1).
    @MainActor
    static func setBeat(_ program: ShaderProgram, beat: Int, look: PrismLook) {
        set(program, beatUniform, Double(reducedBeat(beat, period: look.beatPeriod)))
    }

    /// Writes the ring state: `u_sounded` 1 or 0 and `u_chord` (a non-finite chord is written as black). Every ring
    /// shares one program, so the drawing calls this on every part draw (0 and black for non-ring parts, whose
    /// programs drop the uniforms). Cost: O(1).
    @MainActor
    static func setRing(_ program: ShaderProgram, sounded: Bool, chord: SIMD3<Double>) {
        let finite: Bool = chord.x.isFinite && chord.y.isFinite && chord.z.isFinite
        set(program, soundedUniform, sounded ? 1 : 0)
        set(program, chordUniform, finite ? chord : .zero)
    }

    /// Writes `u_highlight` (when active: the prism and ring programs; the voice and link programs drop it) as `gain`
    /// (R03-G03-06). Every prism (and every ring) renderer shares one program, so the drawing calls this on every
    /// part draw, with 0 for every part but the selected one; a non-finite or negative gain is written as 0, and a
    /// gain above 1 as 1. Cost: O(1).
    @MainActor
    static func setHighlight(_ program: ShaderProgram, gain: Double) {
        set(program, highlightUniform, gain.isFinite ? min(max(gain, 0), 1) : 0)
    }

    /// Writes `u_role` (when active) from a linear role colour. Cost: O(1).
    @MainActor
    static func setRole(_ program: ShaderProgram, role: SIMD3<Double>) {
        set(program, roleUniform, role)
    }

    /// Writes `u_mvp` and `u_eye`. Cost: O(1).
    @MainActor
    static func setCamera(_ program: ShaderProgram, mvp: [Float], eye: SIMD3<Float>) {
        if program.uniforms[mvpUniform] != nil { program.set(mvpUniform, matrix4: mvp) }
        if program.uniforms[eyeUniform] != nil { program.set(eyeUniform, eye) }
    }

    /// Writes a float uniform when the program keeps it.
    @MainActor
    private static func set(_ program: ShaderProgram, _ name: String, _ value: Double) {
        if program.uniforms[name] != nil { program.set(name, Float(value)) }
    }

    /// Writes a vec3 uniform when the program keeps it.
    @MainActor
    private static func set(_ program: ShaderProgram, _ name: String, _ value: SIMD3<Double>) {
        if program.uniforms[name] != nil { program.set(name, SIMD3<Float>(value)) }
    }
}
#endif
