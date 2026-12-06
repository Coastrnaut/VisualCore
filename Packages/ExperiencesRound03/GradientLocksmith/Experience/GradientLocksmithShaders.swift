// GradientLocksmithShaders — feature R03-G06-05 T-R03G0605-011 (agent E) (FR-R03G0605-001, 002, 003, 004, 005, 006;
// research D2, D3, D4, D6, D9; data-model.md §LockShading; plan §Boundary APIs, §Numeric stability;
// contracts/look.md §Gradient Locksmith (iOS)). The GLSL ES 3.00 sources of the lit Gradient Locksmith drawing: the
// shared vertex stage `LitProgramUniforms.vertex` (world-space meshes; `v_normal`, `v_toViewer`, `v_uv`, `v_world`),
// one shading function `lock_shade` that mirrors the CPU twin `LockShading.color` term by term, one fragment program
// per program class chosen by `#define LOCK_PROGRAM` (0 wheel, 1 pins, 2 belt, 3 hub), and the backdrop: a full-screen
// quad shaded by `lock_backdrop` (the radial gradient of `vc/radial.glsl` around the projected lock centre). Look
// values, the beat, the wheel hues, the pin states and the open flag are uniforms, never defines, so a tier change, a
// beat, a turn or a pin that starts to hold recompiles nothing.
//
// Names: GLSL ES 3.00 reserves every identifier that starts with "gl_" and every macro that starts with "GL_" (a
// compile error), so the shading function is `lock_shade` and the program define `LOCK_PROGRAM` (the plan's
// `gl_shade` and `GL_PROGRAM` under a legal prefix).
//
// The shading, in linear light (base = vc_litBase(n, v, key, keyI, sky, ground), spec = vc_litSpecular(n, v, key,
// specPow, specI) as a grey vector, h = vc_hueWheel(hue, HueWheel.z12.uniforms), cosθ = clamp(dot(n̂, v̂), 0, 1);
// class numbers are `LockPartClass.rawValue`; research D2):
// - glass: tint = glassWhite + (h − glassWhite) · glassTint; capLuminance(tint · glassAlbedo · base + spec + tint ·
//   vc_rimEmission(n, v, glassRimPower, glassRimIntensity) + vc_thinFilm(cosθ, filmThickness, filmIndex) ·
//   (filmStrength · (1 − cosθ)^sheenEdgePower), glassCap) (the sheen is 0 when filmStrength is 0);
// - silver, stem and hubClosed: capLuminance(silverColor · metalAlbedo · base + spec, metalCap); gold: the same with
//   goldColor;
// - ring: h · pegAlbedo · base + spec + h · pegCore (no cap: the glow takes it);
// - dim: capLuminance(h · (pegAlbedo · base + dimLevel) + spec, dimCap);
// - belt: capLuminance(amber · (beltAlbedo · base + vc_travellingGain(beltCore, pulseAmplitude, pulseLength,
//   rhythmAmplitude, s, beat, beatPeriod)), beltCap) with s the arc fraction uv.y;
// - hubOpen: warm · (metalAlbedo · base + hubCore) + spec (no cap);
// - then the shared fit `vc_fitLuminance` (twin `LitShading.fitted`) and the sRGB encoding `vc_srgbEncode` (twin
//   `LitShading.encode`);
// - backdrop: vc_radialGradient(q, inner, outer, radius, falloff) (twin `RadialGradient.color(at:)`), then the sRGB
//   encoding only (twin `LockShading.backdrop(q:look:)`); q = distance(gl_FragCoord.xy, u_centre) ÷ u_halfDiagonal.
// Constants have one owner, `LockShading`: every colour, albedo, cap, the dim level, the sheen edge power and the head
// height are interpolated into the source from its static lets; the code scales from `LockPartCodes`; the look's values
// are uniforms written by `setLookUniforms`. The file holds no shading literal of its own.
//
// Decoding (research D3, D4): the wheel program's code is `vc_vertexCode(v_uv.x, 16)` (twin `VertexCode.code(uvx:
// scale: 16)`): code k ≥ 1 is the glass block at spoke k − 1 with hue `u_hues[k − 1]`, code 0 the handle (silver,
// `u_metal` 0) or the teeth (gold, `u_metal` 1). The pins program's code is `vc_vertexCode(v_uv.x, 64)`; p =
// `u_pins[code − 1]` (0 for code 0): p > 0 is a held pin with glow hue p − 1, drawn as the ring where the world height
// v_world.y ≥ `LockShading.headHeight` and as the stem below; p < 0 is an unheld pin drawn dim in hue −p − 1 as a
// whole; p = 0 (an uncoded peg) is the stem colour (never a false glow). The belt program reads the arc s = uv.y per
// fragment; the hub program the open flag `u_open`.
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `shadingFunction` and its own `main` (T-R03G0605-012) and expands the result with `expanded(_:named:)`. No
// `#version` line: the shader library adds it. The programs are handed to `LitPartDrawing` pre-expanded against
// `ShaderBundle.visualCoreIncludes`, because `ShaderMeshRenderer` expands with an empty library; a program whose
// expansion fails keeps its include lines, so its build throws and the drawing falls back to the Lambert picture.
//
// Numeric guards (plan §Numeric stability): vectors are normalised by the shared `vc_litNormalize` and
// `vc_rimEmission`; the luminance cap divides by max(Y, 1e-5) inside `vc_capLuminance`; the wave reduces its phase with
// `fract`; the backdrop divides by max(u_halfDiagonal, 1e-6); codes and array indices are clamped into their arrays;
// the colour is clamped to 0 … 1 by the encoding.
//
// Highlight — feature R03-G06-06 T-R03G0606-028 (agent K) (FR-R03G0606-006; SC-R03G0606-007; research D6; plan
// analysis A2; contracts/interaction.md §GradientLocksmithExperience (iOS)). Three variant classes draw a selected
// part: `wheelHighlightProgram` 5, `pinsHighlightProgram` 6 and `beltHighlightProgram` 7, the wheel, pins and belt
// sources with `#define LOCK_HIGHLIGHT` after their `LOCK_PROGRAM` 0, 1, 2. Only under that define the source
// includes `vc/highlight.glsl`, declares `uniform float u_highlight` and `uniform float u_highlightCode`
// (`HighlightUniforms`), the seven-argument overloads `lock_shadeLinear(…, hl)` and `lock_shade(…, hl)` — the twin of
// `LockShading.linear(…, highlight:)` term by term: s = min(hl, 1); glass adds s · tint to its sum, silver, stem and
// hubClosed s · silverColor, gold s · goldColor, ring and dim s · h, belt s · amber and hubOpen s · warm, and every
// capped class uses `SelectionHighlight.raisedCap` (max(cap, 0.40)); hl ≤ 0 is the six-argument function — and the
// gate at the end of `main`: hs = vc_highlightCovered(u_highlight, u_highlightCode, code), with code the fragment's
// wheel code (program 0), pin code (program 1, so a pin highlight with code p + 1 covers only that pin's fragments) or
// 0 (the belt); hs > 0 shades with `lock_shade(…, hs)`, otherwise the R03-G06-05 call. Classes 0 … 4 carry the
// highlight text only inside `#ifdef LOCK_HIGHLIGHT`, so their preprocessed sources are the R03-G06-05 ones and the
// lit stills stay byte-identical with nothing selected (the lesson of R03-G05-06 analysis A6). Every cap is
// interpolated from Swift, as every other constant.
#if os(iOS)
import CVisualCoreGL
import GradientLocksmithCore
import GradientLocksmithScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL sources and uniform names of the lit Gradient Locksmith drawing (see the file header).
enum GradientLocksmithShaders {
    // MARK: Program classes

    /// Program class of wheel parts (`LOCK_PROGRAM` 0): glass blocks by code 1 … 12, the handle or teeth by code 0.
    static let wheelProgram: Int = 0
    /// Program class of the pins part (`LOCK_PROGRAM` 1): ring, stem or dim peg by the pin code and the height.
    static let pinsProgram: Int = 1
    /// Program class of belt parts (`LOCK_PROGRAM` 2): amber with the travelling pulse along uv.y.
    static let beltProgram: Int = 2
    /// Program class of the hub part (`LOCK_PROGRAM` 3): blazing when the lock is open, silver when closed.
    static let hubProgram: Int = 3
    /// Program class of the full-screen backdrop quad (its own vertex and fragment stage).
    static let backdropProgram: Int = 4
    /// Program class of a highlighted wheel part (R03-G06-06: `LOCK_PROGRAM` 0 with `LOCK_HIGHLIGHT`).
    static let wheelHighlightProgram: Int = 5
    /// Program class of the highlighted pins part (`LOCK_PROGRAM` 1 with `LOCK_HIGHLIGHT`; one pin by its code).
    static let pinsHighlightProgram: Int = 6
    /// Program class of a highlighted belt part (`LOCK_PROGRAM` 2 with `LOCK_HIGHLIGHT`).
    static let beltHighlightProgram: Int = 7

    /// The draw order of the program classes (plan §Context lifecycle): the backdrop first (depth writes off), then
    /// wheel, pins, belt and hub parts, then (R03-G06-06, plan A2) the highlight variants of wheel, pins and belt
    /// (empty while nothing is selected, so the unselected frame draws exactly the R03-G06-05 sequence).
    static let programOrder: [Int] = [backdropProgram, wheelProgram, pinsProgram, beltProgram, hubProgram,
                                      wheelHighlightProgram, pinsHighlightProgram, beltHighlightProgram]

    /// The highlight variant of part program class `program` (R03-G06-06): wheel 0 → 5, pins 1 → 6, belt 2 → 7; every
    /// other class (the hub, the backdrop, a variant) is returned unchanged. Cost: O(1). Deterministic.
    static func highlightVariant(of program: Int) -> Int {
        switch program {
        case wheelProgram: return wheelHighlightProgram
        case pinsProgram: return pinsHighlightProgram
        case beltProgram: return beltHighlightProgram
        default: return program
        }
    }

    /// The `LOCK_PROGRAM` of class `program`: a highlight variant shades as its base class (5, 6, 7 → 0, 1, 2); every
    /// other class is its own. Cost: O(1). Deterministic.
    static func baseProgram(of program: Int) -> Int {
        switch program {
        case wheelHighlightProgram: return wheelProgram
        case pinsHighlightProgram: return pinsProgram
        case beltHighlightProgram: return beltProgram
        default: return program
        }
    }

    /// Whether class `program` defines `LOCK_HIGHLIGHT` (5, 6 and 7). Cost: O(1). Deterministic.
    static func isHighlightVariant(_ program: Int) -> Bool {
        program == wheelHighlightProgram || program == pinsHighlightProgram || program == beltHighlightProgram
    }

    /// The program class of a part kind: wheel → 0, pins → 1, belt → 2, hub → 3. Cost: O(1). Deterministic.
    static func program(of kind: LockPartKind) -> Int {
        switch kind {
        case .wheel: return wheelProgram
        case .pins: return pinsProgram
        case .belt: return beltProgram
        case .hub: return hubProgram
        }
    }

    // MARK: Uniform names

    /// `mat4` projection · view (world-space meshes: the model is the identity), `LitProgramUniforms.mvpUniform`.
    static let mvpUniform: String = LitProgramUniforms.mvpUniform
    /// `vec3` world position of the camera, `LitProgramUniforms.eyeUniform`.
    static let eyeUniform: String = LitProgramUniforms.eyeUniform
    /// `vec3` key-light direction (towards the light), `LitLight.keyLight`.
    static let keyUniform: String = LitProgramUniforms.keyUniform
    /// `float` key-light intensity, `LitLight.keyIntensity`.
    static let keyIntensityUniform: String = LitProgramUniforms.keyIntensityUniform
    /// `vec3` linear ambient of an upward normal, `LitLight.ambientSky`.
    static let skyUniform: String = LitProgramUniforms.skyUniform
    /// `vec3` linear ambient of a downward normal, `LitLight.ambientGround`.
    static let groundUniform: String = LitProgramUniforms.groundUniform
    /// `float` Blinn–Phong exponent, `LitLight.specularPower`.
    static let specularPowerUniform: String = LitProgramUniforms.specularPowerUniform
    /// `float` specular intensity, `LitLight.specularIntensity`.
    static let specularIntensityUniform: String = LitProgramUniforms.specularIntensityUniform
    /// `vec2` the glass rim (`LockLook.glassRimPower`, `LockLook.glassRimIntensity`).
    static let rimUniform: String = "u_rim"
    /// `vec3` the sheen (`LockLook.filmThickness` nm, `LockLook.filmIndex`, `LockLook.filmStrength`).
    static let filmUniform: String = "u_film"
    /// `float` share of the hue in the glass tint, `LockLook.glassTint` (0 … 1).
    static let tintUniform: String = "u_tint"
    /// `vec4` the hue wheel (steps, lightness, chroma, start radians), `HueWheel.z12.uniforms`.
    static let wheelUniform: String = "u_wheel"
    /// `vec4` the belt pulse (`LockLook.pulseLength`, `pulseAmplitude`, `rhythmAmplitude`, `beatPeriod`).
    static let waveUniform: String = "u_wave"
    /// `vec3` the emissive cores (`LockLook.pegCore`, `LockLook.hubCore`, `LockLook.beltCore`).
    static let coreUniform: String = "u_core"
    /// `float` the beat, 0 … beatPeriod − 1 (research D6); 0 under Reduce Motion.
    static let beatUniform: String = "u_beat"
    /// `float[12]` the drawn wheel's spoke hues 0 … 11 (`LockPinUniforms.wheelHues[wheel]`, padded with 0); per wheel
    /// draw.
    static let huesUniform: String = "u_hues"
    /// `float` the drawn wheel's metal: 0 silver (a free wheel's handle), 1 gold (a geared wheel's teeth); per wheel
    /// draw.
    static let metalUniform: String = "u_metal"
    /// `float[60]` the packed pin states (`LockPinUniforms.packed`: held ? glow + 1 : −(dim + 1), 0 beyond P).
    static let pinsUniform: String = "u_pins"
    /// `float` 1 when the lock is open (`LockPinUniforms.open`), else 0.
    static let openUniform: String = "u_open"
    /// `vec2` the backdrop centre in framebuffer pixels: the projected `LockSceneSnapshot.boundsCentre`.
    static let centreUniform: String = RadialBackdropFrame.centreUniform
    /// `float` half the framebuffer diagonal in pixels (q = 1 there).
    static let halfDiagonalUniform: String = RadialBackdropFrame.halfDiagonalUniform
    /// `vec3` linear inner colour of the backdrop, `RadialGradient.uniforms.inner`.
    static let backdropInnerUniform: String = "u_inner"
    /// `vec3` linear outer colour of the backdrop, `RadialGradient.uniforms.outer`.
    static let backdropOuterUniform: String = "u_outer"
    /// `vec2` the backdrop's (radius, falloff), `RadialGradient.uniforms.shape`.
    static let backdropShapeUniform: String = "u_radial"
    /// `float` the highlight strength of the drawn part, 0 … 1 (R03-G06-06; `HighlightUniforms.strength`); declared
    /// only by the highlight variants 5, 6, 7.
    static let highlightUniform: String = HighlightUniforms.strength
    /// `float` the code the highlight covers: −1 the whole part, p + 1 pin p (`HighlightUniforms.code`); declared only
    /// by the highlight variants 5, 6, 7.
    static let highlightCodeUniform: String = HighlightUniforms.code

    /// The look uniforms `setLookUniforms` writes, in declaration order.
    static let lookUniforms: [String] = [
        keyUniform, keyIntensityUniform, skyUniform, groundUniform, specularPowerUniform, specularIntensityUniform,
        rimUniform, filmUniform, tintUniform, wheelUniform, waveUniform, coreUniform,
        backdropInnerUniform, backdropOuterUniform, backdropShapeUniform,
    ]

    /// The size of `u_hues`: the level format's largest sector count (`GradientLocksmithLevel.sectorRange`, 12).
    static let hueSlots: Int = GradientLocksmithLevel.sectorRange.upperBound
    /// The size of `u_pins`: the level format's largest pin count (`GradientLocksmithLevel.pinRange`, 60; the length
    /// of `LockPinUniforms.packed`).
    static let pinSlots: Int = GradientLocksmithLevel.pinRange.upperBound

    // MARK: Sources

    /// The fragment header: the float precision and the shared terms (`vc/lighting.glsl`, `vc/surface.glsl`,
    /// `vc/hue.glsl`, `vc/wave.glsl`, `vc/code.glsl`, `vc/radial.glsl`, `vc/fit.glsl`, `vc/color.glsl`).
    static let header: String = """
    precision highp float;
    #include "vc/lighting.glsl"
    #include "vc/surface.glsl"
    #include "vc/glass.glsl"
    #include "vc/hue.glsl"
    #include "vc/wave.glsl"
    #include "vc/code.glsl"
    #include "vc/radial.glsl"
    #include "vc/fit.glsl"
    #include "vc/color.glsl"

    """

    /// The shared vertex stage `LitProgramUniforms.vertex`: `a_position` (location 0), `a_normal` (location 1) and
    /// `a_uv` (location 2) in world space; outputs `v_normal`, `v_toViewer`, `v_uv` and `v_world`.
    static let vertex: String = LitProgramUniforms.vertex

    /// The backdrop vertex stage: `a_position` (location 0) is already in normalised device coordinates (the quad of
    /// `backdropMesh`, z 0); no varyings.
    static let backdropVertex: String = RadialBackdropFrame.vertexSource

    /// The GLSL class number of `cls` (`LockPartClass.rawValue`) as source text. Cost: O(1).
    private static func cls(_ cls: LockPartClass) -> String {
        "\(cls.rawValue)"
    }

    /// The look uniforms, `vec3 lock_hue(float hue)`, `float lock_gain(float s, float beat)`, `vec3 lock_metal(vec3
    /// role, vec3 base, vec3 spec)`, `vec3 lock_shadeLinear(int cls, vec3 n, vec3 v, float hue, float arc, float
    /// beat)`, `vec3 lock_fitEncode(vec3 linear)`, `vec3 lock_shade(…)` with the same arguments — the sRGB-encoded
    /// colour 0 … 1 of class `cls` (`LockPartClass.rawValue` 0 … 8) for normal `n`, direction to the viewer `v`, hue
    /// step `hue` (0 … 11), belt arc fraction `arc` and beat `beat`, term by term as `LockShading.color` (see the file
    /// header) — and `vec3 lock_backdrop(float q)`, the sRGB-encoded backdrop at distance q
    /// (`LockShading.backdrop(q:look:)`). Hue, arc and beat are arguments, so a parity test passes literals; the
    /// programs pass their decoded values and uniforms. Needs `header` before it. R03-G06-06: under
    /// `#define LOCK_HIGHLIGHT` (placed before it) it also includes `vc/highlight.glsl` and defines the seven-argument
    /// `lock_shadeLinear(…, float hl)` and `lock_shade(…, float hl)` (see the file header); without the define the
    /// preprocessed text is the R03-G06-05 one.
    static var shadingFunction: String {
        """
        \(LitProgramUniforms.lightDeclarations)\
        uniform vec2 u_rim;
        uniform vec3 u_film;
        uniform float u_tint;
        uniform vec4 u_wheel;
        uniform vec4 u_wave;
        uniform vec3 u_core;
        uniform vec3 u_inner;
        uniform vec3 u_outer;
        uniform vec2 u_radial;
        // The linear hue-wheel colour of step hue (`HueWheel.z12.linear(step:)`).
        vec3 lock_hue(float hue) {
            return vc_hueWheel(hue, u_wheel.x, u_wheel.y, u_wheel.z, u_wheel.w);
        }
        // The belt gain at arc fraction s and beat (`TravellingWave.gain` with core beltCore, research D2, D6).
        float lock_gain(float s, float beat) {
            return vc_travellingGain(u_core.z, u_wave.y, u_wave.x, u_wave.z, s, beat, u_wave.w);
        }
        // A metal class of colour role: role · metalAlbedo · base + spec, capped at metalCap.
        vec3 lock_metal(vec3 role, vec3 base, vec3 spec) {
            return vc_capLuminance(role * \(GLSLLiteral.float(LockShading.metalAlbedo)) * base + spec,
                \(GLSLLiteral.float(LockShading.metalCap)));
        }
        // The linear colour of class cls before the fit (`LockShading.linear`, term by term).
        vec3 lock_shadeLinear(int cls, vec3 n, vec3 v, float hue, float arc, float beat) {
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            if (cls == \(cls(.glass))) {
                vec3 white = \(GLSLLiteral.vec3(LockShading.glassWhite));
                vec3 tint = vc_glassTint(white, lock_hue(hue), u_tint);
                vec3 glass = vc_glassColour(tint, \(GLSLLiteral.float(LockShading.glassAlbedo)), base, spec, n, v,
                    u_rim.x, u_rim.y, u_film, \(GLSLLiteral.float(LockShading.sheenEdgePower)));
                return vc_capLuminance(glass, \(GLSLLiteral.float(LockShading.glassCap)));
            }
            if (cls == \(cls(.silver)) || cls == \(cls(.stem)) || cls == \(cls(.hubClosed))) {
                return lock_metal(\(GLSLLiteral.vec3(LockShading.silverColor)), base, spec);
            }
            if (cls == \(cls(.gold))) {
                return lock_metal(\(GLSLLiteral.vec3(LockShading.goldColor)), base, spec);
            }
            if (cls == \(cls(.ring))) {
                vec3 h = lock_hue(hue);
                return h * \(GLSLLiteral.float(LockShading.pegAlbedo)) * base + spec + h * u_core.x;
            }
            if (cls == \(cls(.dim))) {
                vec3 d = lock_hue(hue);
                return vc_capLuminance(d * (\(GLSLLiteral.float(LockShading.pegAlbedo)) * base
                    + vec3(\(GLSLLiteral.float(LockShading.dimLevel)))) + spec,
                    \(GLSLLiteral.float(LockShading.dimCap)));
            }
            if (cls == \(cls(.belt))) {
                return vc_capLuminance(\(GLSLLiteral.vec3(LockShading.amber))
                    * (\(GLSLLiteral.float(LockShading.beltAlbedo)) * base + vec3(lock_gain(arc, beat))),
                    \(GLSLLiteral.float(LockShading.beltCap)));
            }
            vec3 warm = \(GLSLLiteral.vec3(LockShading.warm));
            return warm * (\(GLSLLiteral.float(LockShading.metalAlbedo)) * base + vec3(u_core.y)) + spec;
        }
        #ifdef LOCK_HIGHLIGHT
        #include "vc/highlight.glsl"
        // R03-G06-06: the linear colour with highlight strength hl (`LockShading.linear(…, highlight:)`, term by
        // term); hl <= 0 is exactly the six-argument function above.
        vec3 lock_shadeLinear(int cls, vec3 n, vec3 v, float hue, float arc, float beat, float hl) {
            if (!(hl > 0.0)) {
                return lock_shadeLinear(cls, n, v, hue, arc, beat);
            }
            float s = min(hl, 1.0);
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            if (cls == \(cls(.glass))) {
                vec3 white = \(GLSLLiteral.vec3(LockShading.glassWhite));
                vec3 tint = vc_glassTint(white, lock_hue(hue), u_tint);
                vec3 glass = vc_glassColour(tint, \(GLSLLiteral.float(LockShading.glassAlbedo)), base, spec, n, v,
                    u_rim.x, u_rim.y, u_film, \(GLSLLiteral.float(LockShading.sheenEdgePower)));
                return vc_capLuminance(glass + tint * s, \(GLSLLiteral.float(raisedCap(LockShading.glassCap))));
            }
            if (cls == \(cls(.silver)) || cls == \(cls(.stem)) || cls == \(cls(.hubClosed))) {
                vec3 role = \(GLSLLiteral.vec3(LockShading.silverColor));
                return vc_capLuminance(role * \(GLSLLiteral.float(LockShading.metalAlbedo)) * base + spec + role * s,
                    \(GLSLLiteral.float(raisedCap(LockShading.metalCap))));
            }
            if (cls == \(cls(.gold))) {
                vec3 role = \(GLSLLiteral.vec3(LockShading.goldColor));
                return vc_capLuminance(role * \(GLSLLiteral.float(LockShading.metalAlbedo)) * base + spec + role * s,
                    \(GLSLLiteral.float(raisedCap(LockShading.metalCap))));
            }
            if (cls == \(cls(.ring))) {
                vec3 h = lock_hue(hue);
                return h * \(GLSLLiteral.float(LockShading.pegAlbedo)) * base + spec + h * u_core.x + h * s;
            }
            if (cls == \(cls(.dim))) {
                vec3 d = lock_hue(hue);
                return vc_capLuminance(d * (\(GLSLLiteral.float(LockShading.pegAlbedo)) * base
                    + vec3(\(GLSLLiteral.float(LockShading.dimLevel)))) + spec + d * s,
                    \(GLSLLiteral.float(raisedCap(LockShading.dimCap))));
            }
            if (cls == \(cls(.belt))) {
                vec3 amber = \(GLSLLiteral.vec3(LockShading.amber));
                return vc_capLuminance(amber * (\(GLSLLiteral.float(LockShading.beltAlbedo)) * base
                    + vec3(lock_gain(arc, beat))) + amber * s,
                    \(GLSLLiteral.float(raisedCap(LockShading.beltCap))));
            }
            vec3 warm = \(GLSLLiteral.vec3(LockShading.warm));
            return warm * (\(GLSLLiteral.float(LockShading.metalAlbedo)) * base + vec3(u_core.y)) + spec + warm * s;
        }
        #endif
        // A linear colour fitted (the shared `vc_fitLuminance`, twin of `LitShading.fitted`) and sRGB-encoded.
        vec3 lock_fitEncode(vec3 linear) {
            return vc_srgbEncode(vc_fitLuminance(linear));
        }
        // The sRGB-encoded colour 0 … 1 (`LockShading.color`).
        vec3 lock_shade(int cls, vec3 n, vec3 v, float hue, float arc, float beat) {
            return lock_fitEncode(lock_shadeLinear(cls, n, v, hue, arc, beat));
        }
        #ifdef LOCK_HIGHLIGHT
        // R03-G06-06: the sRGB-encoded colour with highlight strength hl (`LockShading.color(…, highlight:)`).
        vec3 lock_shade(int cls, vec3 n, vec3 v, float hue, float arc, float beat, float hl) {
            return lock_fitEncode(lock_shadeLinear(cls, n, v, hue, arc, beat, hl));
        }
        #endif
        // The sRGB-encoded backdrop 0 … 1 at distance q (`LockShading.backdrop(q:look:)`: the encoding only, no fit).
        vec3 lock_backdrop(float q) {
            return vc_srgbEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
        }

        """
    }

    /// The highlighted cap of a class whose unhighlighted cap is `cap`: `SelectionHighlight.raisedCap(cap)`
    /// (max(cap, 0.40); R03-G06-06 research D6), as `LockShading.linear(…, highlight:)` uses it. Cost: O(1).
    /// Deterministic.
    static func raisedCap(_ cap: Double) -> Double {
        SelectionHighlight<Int>.raisedCap(cap)
    }

    /// The `main` of each part program (after `header`, the defines and `shadingFunction`): decodes the class and the
    /// hue for `LOCK_PROGRAM` (see the file header) and writes `vec4(lock_shade(…), 1)` (opaque). R03-G06-06: only
    /// under `LOCK_HIGHLIGHT` it declares `u_highlight` and `u_highlightCode` and, where
    /// `vc_highlightCovered(u_highlight, u_highlightCode, code)` is positive (code: the wheel or pin code, 0 for the
    /// belt), writes `lock_shade(…, hs)` instead.
    private static var partMain: String {
        """
        #ifdef LOCK_HIGHLIGHT
        uniform float u_highlight;
        uniform float u_highlightCode;
        #endif
        uniform float u_beat;
        uniform float u_hues[\(hueSlots)];
        uniform float u_metal;
        uniform float u_pins[\(pinSlots)];
        uniform float u_open;
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            int cls = \(cls(.hubClosed));
            float hue = 0.0;
        #if LOCK_PROGRAM == 0
            int code = vc_vertexCode(v_uv.x, \(LockPartCodes.wheelScale));
            if (code > 0) {
                cls = \(cls(.glass));
                hue = u_hues[clamp(code - 1, 0, \(hueSlots - 1))];
            } else {
                cls = u_metal > 0.5 ? \(cls(.gold)) : \(cls(.silver));
            }
        #elif LOCK_PROGRAM == 1
            int code = vc_vertexCode(v_uv.x, \(LockPartCodes.pinScale));
            float p = code > 0 ? u_pins[clamp(code - 1, 0, \(pinSlots - 1))] : 0.0;
            if (p > 0.5) {
                if (v_world.y >= \(GLSLLiteral.float(LockShading.headHeight))) {
                    cls = \(cls(.ring));
                    hue = p - 1.0;
                } else {
                    cls = \(cls(.stem));
                }
            } else if (p < -0.5) {
                cls = \(cls(.dim));
                hue = -p - 1.0;
            } else {
                cls = \(cls(.stem));
            }
        #elif LOCK_PROGRAM == 2
            cls = \(cls(.belt));
        #else
            cls = u_open > 0.5 ? \(cls(.hubOpen)) : \(cls(.hubClosed));
        #endif
        #ifdef LOCK_HIGHLIGHT
        #if LOCK_PROGRAM == 0 || LOCK_PROGRAM == 1
            float hs = vc_highlightCovered(u_highlight, u_highlightCode, code);
        #else
            float hs = vc_highlightCovered(u_highlight, u_highlightCode, 0);
        #endif
            if (hs > 0.0) {
                color = vec4(lock_shade(cls, v_normal, v_toViewer, hue, v_uv.y, u_beat, hs), 1.0);
                return;
            }
        #endif
            color = vec4(lock_shade(cls, v_normal, v_toViewer, hue, v_uv.y, u_beat), 1.0);
        }

        """
    }

    /// The fragment program of part program class `program` (0 wheel, 1 pins, 2 belt, 3 hub; R03-G06-06: 5, 6, 7 the
    /// highlight variants of 0, 1, 2): `header`, `#define LOCK_PROGRAM <base>`, for a variant `#define LOCK_HIGHLIGHT`,
    /// `shadingFunction` and the decoding `main`. Classes 0 … 3 are built as in R03-G06-05 (no highlight define).
    /// Cost: O(source length). Deterministic.
    static func fragment(program: Int) -> String {
        let variant: String = isHighlightVariant(program) ? "#define LOCK_HIGHLIGHT\n" : ""
        return header + "#define LOCK_PROGRAM \(baseProgram(of: program))\n" + variant + shadingFunction + partMain
    }

    /// The backdrop fragment program: `header`, `shadingFunction` and a `main` that writes
    /// `vec4(lock_backdrop(q), 1)` with q = distance(gl_FragCoord.xy, `u_centre`) ÷ max(`u_halfDiagonal`, 1e-6).
    static var backdropFragment: String {
        header + shadingFunction + """
        uniform vec2 u_centre;
        uniform float u_halfDiagonal;
        out vec4 color;
        void main() {
            float q = vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal);
            color = vec4(lock_backdrop(q), 1.0);
        }

        """
    }

    /// The backdrop quad in normalised device coordinates: the shared unit plane (`Mesh.plane(subdivisions: 1)`, four
    /// corners, two triangles) scaled to −1 … 1 at z 0. Cost: O(1). Deterministic.
    static let backdropMesh: Mesh = Mesh.screenQuad

    /// `source` with its `#include "vc/…"` lines resolved against `ShaderBundle.visualCoreIncludes` (also used by
    /// the parity test for its own `main`). The expanded text has no includes left, so a second expansion is a no-op.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expanded(_ source: String, named name: String) throws -> String {
        try LitProgramSource.expandIncludes(source, named: name)
    }

    /// The shader-library name of the shared part vertex stage (diagnostics only).
    static let vertexName: String = "gradient-locksmith-lit.vert"
    /// The shader-library name of the backdrop vertex stage (diagnostics only).
    static let backdropVertexName: String = "gradient-locksmith-backdrop.vert"
    /// The shader-library name of the backdrop fragment program (diagnostics only).
    static let backdropFragmentName: String = "gradient-locksmith-backdrop.frag"

    /// The shader-library name of program class `program`'s fragment (diagnostics only). Cost: O(1).
    static func fragmentName(program: Int) -> String {
        switch program {
        case wheelProgram: return "gradient-locksmith-wheel.frag"
        case pinsProgram: return "gradient-locksmith-pins.frag"
        case beltProgram: return "gradient-locksmith-belt.frag"
        case hubProgram: return "gradient-locksmith-hub.frag"
        case wheelHighlightProgram: return "gradient-locksmith-wheel-highlight.frag"
        case pinsHighlightProgram: return "gradient-locksmith-pins-highlight.frag"
        case beltHighlightProgram: return "gradient-locksmith-belt-highlight.frag"
        case backdropProgram: return backdropFragmentName
        default: return "gradient-locksmith-unknown.frag"
        }
    }

    /// The program of class `classIndex` for `LitPartDrawing`: the part vertex stage and the pre-expanded fragment for
    /// 0 … 3 and the highlight variants 5 … 7, the backdrop stages for 4. When the expansion fails the unexpanded
    /// fragment is returned, so the renderer build throws and the drawing falls back (fail closed); an index outside
    /// 0 … 7 gives a fragment with an `#error` line (fail closed). Cost: O(1) after the first use (cached).
    /// Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        if let source = programSources[classIndex] { return source }
        return LitProgramSource(vertex: vertex,
                                fragment: "#error unknown Gradient Locksmith program class \(classIndex)\n",
                                vertexName: vertexName, fragmentName: fragmentName(program: classIndex))
    }

    /// The eight programs (four part classes, the backdrop and, since R03-G06-06, the three highlight variants),
    /// expanded once.
    private static let programSources: [Int: LitProgramSource] = {
        var table: [Int: LitProgramSource] = [:]
        let programs: [Int] = [wheelProgram, pinsProgram, beltProgram, hubProgram,
                               wheelHighlightProgram, pinsHighlightProgram, beltHighlightProgram]
        for program in programs {
            table[program] = LitProgramSource.expanded(vertex: vertex, fragment: fragment(program: program),
                                                       vertexName: vertexName,
                                                       fragmentName: fragmentName(program: program))
        }
        table[backdropProgram] = LitProgramSource.expanded(vertex: backdropVertex, fragment: backdropFragment,
                                                           vertexName: backdropVertexName,
                                                           fragmentName: backdropFragmentName)
        return table
    }()

    // MARK: Uniform upload

    /// Writes the look uniforms of `look` into the bound `program` (call after `use()`): the `LitLight` terms, the
    /// glass rim (power, intensity), the sheen (thickness, index, strength), the glass tint, the hue wheel
    /// `HueWheel.z12.uniforms`, the wave (pulse length, pulse amplitude, rhythm amplitude, beat period), the cores
    /// (peg, hub, belt) and the backdrop's `RadialGradient.uniforms`, each as Float. The `LockShading` constants are
    /// part of the source. A uniform the compiler removed from this program is skipped, so no warning is recorded.
    /// Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: LockLook) {
        LitProgramUniforms.setLight(program, look.light)
        program.setIfPresent(rimUniform, SIMD2<Float>(Float(look.glassRimPower), Float(look.glassRimIntensity)))
        program.setIfPresent(filmUniform, SIMD3<Double>(look.filmThickness, look.filmIndex, look.filmStrength))
        program.setIfPresent(tintUniform, look.glassTint)
        program.setIfPresent(wheelUniform, HueWheel.z12.uniforms)
        program.setIfPresent(waveUniform, SIMD4<Float>(Float(look.pulseLength), Float(look.pulseAmplitude),
                                                      Float(look.rhythmAmplitude), Float(look.beatPeriod)))
        program.setIfPresent(coreUniform, SIMD3<Double>(look.pegCore, look.hubCore, look.beltCore))
        RadialBackdropFrame.setGradient(program, look.backdrop, inner: backdropInnerUniform,
                                        outer: backdropOuterUniform, shape: backdropShapeUniform)
    }

    /// Writes `u_beat` as `beat` reduced into 0 … `look.beatPeriod` − 1 (research D6). Cost: O(1).
    @MainActor
    static func setBeat(_ program: ShaderProgram, beat: Int, look: LockLook) {
        program.setIfPresent(beatUniform, Double(TravellingWave.reducedBeat(beat, period: look.beatPeriod)))
    }

    /// Writes one wheel's uniforms for the wheel program: `u_hues` (12 entries mod 12, 0 beyond the given ones) and
    /// `u_metal` (1 for `gold`, else 0). Cost: O(1).
    @MainActor
    static func setWheel(_ program: ShaderProgram, hues: [Int], gold: Bool) {
        var values: [Float] = Array(repeating: 0, count: hueSlots)
        for (slot, hue) in hues.prefix(hueSlots).enumerated() { values[slot] = Float(((hue % 12) + 12) % 12) }
        setFloatArray(program, huesUniform, values)
        program.setIfPresent(metalUniform, gold ? 1.0 : 0.0)
    }

    /// Writes the packed pin states `u_pins` (60 entries; missing entries 0, so an unknown pin draws as a stem, never
    /// a false glow). Cost: O(1).
    @MainActor
    static func setPins(_ program: ShaderProgram, packed: [Float]) {
        var values: [Float] = Array(repeating: 0, count: pinSlots)
        for (slot, value) in packed.prefix(pinSlots).enumerated() { values[slot] = value.isFinite ? value : 0 }
        setFloatArray(program, pinsUniform, values)
    }

    /// Writes the highlight uniforms of one part draw (R03-G06-06): `u_highlight` and `u_highlightCode` through
    /// `HighlightUniforms.set` (strength reduced to 0 … 1; both written on every call, so no draw inherits a previous
    /// draw's highlight; skipped where the program lacks them, as in classes 0 … 4). Cost: O(1).
    @MainActor
    static func setHighlight(_ program: ShaderProgram, strength: Double, code: Int) {
        HighlightUniforms.set(program, strength: strength, code: code)
    }

    /// Writes `u_open`: 1 when the lock is open, else 0. Cost: O(1).
    @MainActor
    static func setOpen(_ program: ShaderProgram, open: Bool) {
        program.setIfPresent(openUniform, open ? 1.0 : 0.0)
    }

    /// Writes the backdrop frame: `u_centre` (pixels) and `u_halfDiagonal` (pixels). Cost: O(1).
    @MainActor
    static func setBackdropFrame(_ program: ShaderProgram, centre: SIMD2<Float>, halfDiagonal: Float) {
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
    }

    /// Writes `u_mvp` and `u_eye`. Cost: O(1).
    @MainActor
    static func setCamera(_ program: ShaderProgram, mvp: [Float], eye: SIMD3<Float>) {
        LitProgramUniforms.setCamera(program, mvp: mvp, eye: eye)
    }

    /// Writes the first min(values.count, active size) elements of the `float` array uniform `name` of the bound
    /// `program` (call after `use()`, inside a draw); forwards to `ShaderProgram.setIfPresent(_:floats:)`, which skips
    /// a uniform the compiler removed or that is not a float array. Cost: O(values).
    @MainActor
    static func setFloatArray(_ program: ShaderProgram, _ name: String, _ values: [Float]) {
        program.setIfPresent(name, floats: values)
    }
}
#endif
