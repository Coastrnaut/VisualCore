// ColorAlchemySpiresShaders — feature R03-G05-05 T-R03G0505-013 (agent E) (FR-R03G0505-001, 002, 003, 004, 005, 006,
// 007; research D3, D4, D5, D8; data-model.md §SpireShading; plan §Boundary APIs, §Numeric stability;
// contracts/look.md). The GLSL ES 3.00 sources of the lit Color Alchemy Spires drawing: one shared vertex stage
// (world-space meshes; one model-view-projection uniform; the normal, the direction to the viewer, the uv and the world
// position as varyings), one shading function `cas_shade` that mirrors the CPU twin `SpireShading.color` term by term,
// one fragment program per program class chosen by `#define CAS_PROGRAM` (0 spire: plinth, fixed and tray parts, the
// part class read from the disc code in uv.x; 1 rock; 2 beam: tube, emitter or receiver read from the part flag in
// uv.x, the tube's segment from uv.y), and the backdrop: a full-screen quad shaded by `cas_backdrop` (the radial
// gradient of `vc/radial.glsl` around the projected scene centre). Tier values, the beat, the beam hues, the held state
// and the turns are uniforms, never defines, so a tier change, a beat or a beam that becomes held recompiles nothing
// (FR-R03G0505-004, 005).
//
// The shading, in linear light (base = vc_litBase(n, v, key, keyI, sky, ground), spec = vc_litSpecular(n, v, key,
// specPow, specI) as a grey vector, h = vc_hueWheel(hue, HueWheel.z12.uniforms), cosθ = clamp(dot(n, v) of the
// normalised vectors, 0, 1), 0 for a zero vector; class numbers are `SpirePartClass.rawValue`):
// - stone (0): capLuminance(stoneColor · stoneAlbedo · base + spec, stoneCap);
// - glass (1): tint = glassWhite + (h − glassWhite) · glassTint; capLuminance(tint · glassAlbedo · base + spec + tint ·
//   vc_rimEmission(n, v, glassRimPower, glassRimIntensity) + vc_thinFilm(cosθ, filmThickness, filmIndex) ·
//   (filmStrength · (1 − cosθ)^sheenEdgePower), glassCap) (the sheen is 0 when filmStrength is 0);
// - tip (2): capLuminance(tipColor · tipAlbedo · base + spec, tipCap);
// - rock (3): capLuminance(rockColor · rockAlbedo · base + spec, rockCap);
// - beam (4), emitter (5), receiver (6), held: h · beamAlbedo · base + h · vc_travellingGain(beamCore, pulseAmplitude,
//   pulseLength, rhythmAmplitude, a, beat, beatPeriod) with a = arc (beam), 0 (emitter), 1 (receiver); no cap (the
//   glow takes it);
// - beam, emitter, receiver, dim: capLuminance(h · (beamAlbedo · base + dimLevel) + spec, dimCap);
// - then the shared luminance-preserving fit `vc_fitLuminance` of `vc/fit.glsl` (twin `LitShading.fitted`) and the
//   shared sRGB encoding `vc_srgbEncode` (twin `LitShading.encode`; the emissive pass decodes it);
// - backdrop: vc_radialGradient(q, inner, outer, radius, falloff) (twin `RadialGradient.color(at:)`), then the sRGB
//   encoding only (twin `SpireShading.backdropColor`); q = distance(gl_FragCoord.xy, u_centre) ÷ u_halfDiagonal.
// Constants have one owner, `SpireShading`: every colour, albedo, cap and the dim level is interpolated into the source
// from the Swift constants; the look's values are uniforms written by `setLookUniforms`. The file holds no shading
// literal of its own.
//
// Decoding (research D4, D5; plan §Numeric stability): the spire program's code is int(uv.x · 8 + 0.5) clamped to
// 0 … 7 (twin `SpireDiscCodes.code(uvx:)`): 0 stone, 1 … 6 glass of tray kind code − 1 with hue `u_turns[code − 1]`,
// 7 tip. The beam program reads uv.x < 0.25 as the tube (hue `u_hues[segment]`, segment from uv.y and `u_cells` by the
// rule of `SpireBeamShading.segment(arc:cells:)`: 0 when n < 1 or s · (n + 0.5) < 0.75 − 1e-4, else min(n,
// ⌊s · (n + 0.5) − 0.75 + 1e-4⌋ + 1)), uv.x < 0.75 as the emitter (hue `u_hues[0]`, the source) and the rest as the
// receiver (hue `u_target`); held is `u_held`.
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `shadingFunction` and its own `main` (T-R03G0505-014) and expands the result with `expanded(_:named:)`. No
// `#version` line: the shader library adds it. The programs are handed to `LitPartDrawing` pre-expanded against
// `ShaderBundle.visualCoreIncludes`, because `ShaderMeshRenderer` expands with an empty library; a program whose
// expansion fails keeps its include lines, so its build throws and the drawing falls back to the Lambert picture.
//
// Numeric guards (plan §Numeric stability): vectors are normalised by the shared `vc_litNormalize` and
// `vc_rimEmission` (zero below a squared length of 1e-20); the luminance cap divides by max(Y, 1e-5) inside
// `vc_capLuminance`; the wave reduces its phase with `fract` and floors its length and period itself; the backdrop
// divides by max(u_halfDiagonal, 1e-6); codes, segments and array indices are clamped into their arrays; the colour is
// clamped to 0 … 1 by the encoding.
//
// Highlight — feature R03-G05-06 T-R03G0506-027 (agent F) (FR-R03G0506-006; SC-R03G0506-007, 008; research D5;
// contracts/interaction.md §ColorAlchemySpiresExperience (iOS)): every part program declares `uniform float
// u_highlight` (the strength 0 … 1 of the drawn part, 0.0 until written) and `uniform float u_highlightCode` (−1: the
// whole part; k + 1: only the glass of tray kind k, i.e. the spire code k + 1 read from uv.x, so of the tray part only
// the armed slot's discs). `main` takes the R03-G05-05 call `cas_shade(cls, n, v, hue, arc, beat, held)` unchanged
// unless `u_highlight > 0.0` and the code matches; only then it calls the eight-argument overload
// `cas_shade(…, held, hl)`, whose `cas_shadeLinear(…, hl)` is the twin of `SpireShading.linear(…, highlight:)` term by
// term: s = min(hl, 1); stone, tip and rock add s · their colour before the cap and use max(cap, 0.40); glass adds
// s · tint to its R03-G05-05 sum and uses max(glassCap, 0.40); a dim beam class adds s · h and uses
// max(dimCap, 0.40); a held beam class adds s · h to its uncapped R03-G05-05 colour. hl ≤ 0 returns the seven-argument
// function. The uniforms, the overloads and the branch sit inside `#ifdef CAS_HIGHLIGHT`: the three part programs keep
// exactly their R03-G05-05 source after preprocessing (an added caller changed the compiled code of one frame), and
// three highlight variants (`spireHighlightProgram` …, the same source with `#define CAS_HIGHLIGHT`) draw only the
// highlighted part, so with nothing highlighted the lit stills are byte-identical to R03-G05-05 (SC-007). The
// highlight cap `SelectionHighlight.cap` is interpolated from Swift like every other constant.
//
// Clues — feature R03-G05-07 T-R03G0507-015 (agent F) (US4; research D2, D9; plan A3; contracts/guide.md
// §ColorAlchemySpiresExperience (iOS)): two more variant classes, `beamClueProgram` 7 (`CAS_PROGRAM` 2 with
// `#define CAS_CLUE`) and `beamHighlightClueProgram` 8 (with `CAS_HIGHLIGHT` and `CAS_CLUE`), draw every beam part
// while the clues are on. Only under `#ifdef CAS_CLUE` the part source includes the shared `vc/hueclue.glsl` (over
// `vc/clue3d.glsl`), declares the six `HueClueUniforms` uniforms (`u_clues`, `u_clueCell`, `u_clueAA`, `u_clueDark`,
// `u_clueShape`, `u_cluePattern`; the root pair is unused by Spires and removed by the compiler) and replaces the
// end of `main`: the linear colour `cas_shadeLinear(…)` (with the highlight strength in class 8 under the same gate
// as class 6) is multiplied, only while `u_clues > 0.5`, by 1 − u_clueDark · vc_hueClueSurface(v_world, n̂,
// u_clueCell, hue, u_clueAA) with n̂ = vc_litNormalize(v_normal) and `hue` the step the fragment already shades (the
// segment hue on the tube, `u_hues[0]` on the emitter, `u_target` on the receiver), then fitted and encoded by
// `cas_fitEncode` — the twin `SpireShading.linear(…, highlight:, clueCoverage:)` with the coverage of
// `HueGlyphClue`. Classes 0 … 6 define no `CAS_CLUE`, so after preprocessing their source is the R03-G05-06 source
// token for token and their stills stay byte-identical (research D9; nothing outside the `#ifdef` was added).
#if os(iOS)
import CVisualCoreGL
import ColorAlchemySpiresScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL sources and uniform names of the lit Color Alchemy Spires drawing (see the file header).
enum ColorAlchemySpiresShaders {
    // MARK: Program classes

    /// Program class of plinth, fixed and tray parts (`CAS_PROGRAM` 0): stone, glass and tip by the disc code.
    static let spireProgram: Int = 0
    /// Program class of rock parts (`CAS_PROGRAM` 1).
    static let rockProgram: Int = 1
    /// Program class of beam parts (`CAS_PROGRAM` 2): tube, emitter and receiver by the part flag.
    static let beamProgram: Int = 2
    /// Program class of the full-screen backdrop quad (its own vertex and fragment stage).
    static let backdropProgram: Int = 3
    /// Program class of a highlighted plinth, fixed or tray part (R03-G05-06: `CAS_PROGRAM` 0 with `CAS_HIGHLIGHT`).
    static let spireHighlightProgram: Int = 4
    /// Program class of a highlighted rock part (`CAS_PROGRAM` 1 with `CAS_HIGHLIGHT`).
    static let rockHighlightProgram: Int = 5
    /// Program class of a highlighted beam part (`CAS_PROGRAM` 2 with `CAS_HIGHLIGHT`).
    static let beamHighlightProgram: Int = 6
    /// Program class of a beam part while the clues are on (R03-G05-07: `CAS_PROGRAM` 2 with `CAS_CLUE`).
    static let beamClueProgram: Int = 7
    /// Program class of a highlighted beam part while the clues are on (`CAS_PROGRAM` 2 with `CAS_HIGHLIGHT` and
    /// `CAS_CLUE`).
    static let beamHighlightClueProgram: Int = 8

    /// The draw order of the program classes (plan §Context lifecycle): the backdrop first (depth writes off), then
    /// spire, rock and beam parts, each followed by its highlight variant (R03-G05-06; at most one part draws in a
    /// variant class at a time, besides the tray), then the two beam clue variants (R03-G05-07; empty while the clues
    /// are off, so the order of every R03-G05-06 draw is unchanged).
    static let programOrder: [Int] = [backdropProgram, spireProgram, spireHighlightProgram, rockProgram,
                                      rockHighlightProgram, beamProgram, beamHighlightProgram, beamClueProgram,
                                      beamHighlightClueProgram]

    /// The highlight variant of part program class `program` (0 … 2 → 4 … 6; R03-G05-07: the beam clue class 7 → 8);
    /// other classes unchanged (R03-G05-06). Cost: O(1). Deterministic.
    static func highlightVariant(of program: Int) -> Int {
        if program == beamClueProgram { return beamHighlightClueProgram }
        return (spireProgram...beamProgram).contains(program) ? program + spireHighlightProgram : program
    }

    /// The clue variant of program class `program` (R03-G05-07 research D9): beam 2 → 7, highlighted beam 6 → 8;
    /// every other class unchanged (spire, rock and backdrop parts carry no clue). Cost: O(1). Deterministic.
    static func clueVariant(of program: Int) -> Int {
        switch program {
        case beamProgram: return beamClueProgram
        case beamHighlightProgram: return beamHighlightClueProgram
        default: return program
        }
    }

    /// The `CAS_PROGRAM` of class `program`: a highlight or clue variant shades as its base class (4 … 6 → 0 … 2;
    /// 7 and 8 → 2). Cost: O(1). Deterministic.
    static func baseProgram(of program: Int) -> Int {
        if program == beamClueProgram || program == beamHighlightClueProgram { return beamProgram }
        return (spireHighlightProgram...beamHighlightProgram).contains(program)
            ? program - spireHighlightProgram : program
    }

    /// Whether class `program` defines `CAS_HIGHLIGHT` (4, 5, 6 and 8). Cost: O(1). Deterministic.
    static func isHighlightVariant(_ program: Int) -> Bool {
        (spireHighlightProgram...beamHighlightProgram).contains(program) || program == beamHighlightClueProgram
    }

    /// Whether class `program` defines `CAS_CLUE` (7 and 8; R03-G05-07). Cost: O(1). Deterministic.
    static func isClueVariant(_ program: Int) -> Bool {
        program == beamClueProgram || program == beamHighlightClueProgram
    }

    /// Whether class `program` draws beam parts (2, 6, 7 and 8): the classes whose `u_core` the celebration scales
    /// (plan A3) and whose draws write the beam uniforms. Cost: O(1). Deterministic.
    static func isBeamClass(_ program: Int) -> Bool {
        program == beamProgram || program == beamHighlightProgram || isClueVariant(program)
    }

    /// The program class of a part kind: plinth, fixed and tray → spire (0), rock → rock (1), beam → beam (2).
    /// Cost: O(1). Deterministic.
    static func program(of kind: SpirePartKind) -> Int {
        switch kind {
        case .plinth, .fixed, .tray: return spireProgram
        case .rock: return rockProgram
        case .beam: return beamProgram
        }
    }

    // MARK: Uniform names

    /// `mat4` projection · view (world-space meshes: the model is the identity).
    /// Since T-R03G0505-033 this and the light uniform names forward to `LitProgramUniforms`.
    static let mvpUniform: String = LitProgramUniforms.mvpUniform
    /// `vec3` world position of the camera.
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
    /// `float` glass rim power, `SpireLook.glassRimPower`.
    static let rimPowerUniform: String = "u_rimPow"
    /// `float` glass rim intensity, `SpireLook.glassRimIntensity`.
    static let rimIntensityUniform: String = "u_rimI"
    /// `float` share of the hue in the glass tint, `SpireLook.glassTint` (0 … 1).
    static let glassTintUniform: String = "u_glassTint"
    /// `vec3` the sheen (filmThickness nm, filmIndex, filmStrength) of the look.
    static let filmUniform: String = "u_film"
    /// `float` the emissive core of held beams, `SpireLook.beamCore`.
    static let coreUniform: String = "u_core"
    /// `vec4` the pulse and rhythm (pulseLength, pulseAmplitude, rhythmAmplitude, beatPeriod) of the look.
    static let waveUniform: String = "u_wave"
    /// `vec4` the hue wheel (steps, lightness, chroma, start radians), `HueWheel.z12.uniforms`.
    static let wheelUniform: String = "u_wheel"
    /// `vec3` linear inner colour of the backdrop, `RadialGradient.uniforms.inner`.
    static let backdropInnerUniform: String = "u_bgInner"
    /// `vec3` linear outer colour of the backdrop, `RadialGradient.uniforms.outer`.
    static let backdropOuterUniform: String = "u_bgOuter"
    /// `vec2` the backdrop's (radius, falloff), `RadialGradient.uniforms.shape`.
    static let backdropShapeUniform: String = "u_bgShape"
    /// `float` the beat, 0 … beatPeriod − 1 (research D8).
    static let beatUniform: String = "u_beat"
    /// `float` 1 when the drawn beam is held, 0 when dim (`SpireBeamUniform.held`); per beam draw.
    static let heldUniform: String = "u_held"
    /// `float[7]` the drawn beam's segment hues 0 … 11 (`SpireBeamUniform.hues`: source, trace, padded); per beam draw.
    static let huesUniform: String = "u_hues"
    /// `float` the drawn beam's target hue 0 … 11 (`SpireBeamUniform.target`); per beam draw.
    static let targetUniform: String = "u_target"
    /// `float` the drawn beam's line length n in cells (`SpireBeamUniform.cells`); per beam draw.
    static let cellsUniform: String = "u_cells"
    /// `float[6]` the turn of tray kind k mod 12 (`SpireBeamUniforms.turns`); the glass hues of the spire program.
    static let turnsUniform: String = "u_turns"
    /// `vec2` the backdrop centre in framebuffer pixels: the projected centre of the snapshot's bounding sphere.
    static let centreUniform: String = "u_centre"
    /// `float` half the framebuffer diagonal in pixels (q = 1 there).
    static let halfDiagonalUniform: String = "u_halfDiagonal"
    /// `float` the highlight strength of the drawn part, 0 … 1 (R03-G05-06 research D5: `SelectionHighlight`'s
    /// strength on the highlighted part, 0 on every other); per part draw.
    static let highlightUniform: String = "u_highlight"
    /// `float` which pixels of the drawn part the highlight covers (R03-G05-06 research D5): −1 the whole part, k + 1
    /// only the glass of tray kind k (spire code k + 1; the tray's armed slot); per part draw.
    static let highlightCodeUniform: String = "u_highlightCode"
    /// The `u_highlightCode` of a whole-part highlight (and of every unhighlighted draw): −1.
    static let wholePartCode: Int = -1
    /// `float` the clue switch of a clue-class draw, 1 or 0 (R03-G05-07; `HueClueUniforms.on`).
    static let cluesUniform: String = HueClueUniforms.on
    /// `float` the clue cell size in world units, `SpireClueSet.cell` (`HueClueUniforms.cell`).
    static let clueCellUniform: String = HueClueUniforms.cell
    /// `float` the clue antialias width in cell units, `SpireClueSet.antialias` (`HueClueUniforms.antialias`).
    static let clueAntialiasUniform: String = HueClueUniforms.antialias
    /// `float` the clue darkening, `SpireClueSet.darkening` (`HueClueUniforms.darkening`; the factor lies in
    /// 1 − darkening … 1).
    static let clueDarkeningUniform: String = HueClueUniforms.darkening
    /// The clue uniforms the clue classes declare, in `HueClueUniforms.write` order (the root pair is unused).
    static let clueUniforms: [String] = [
        HueClueUniforms.on, HueClueUniforms.cell, HueClueUniforms.antialias, HueClueUniforms.darkening,
        HueClueUniforms.rootShape, HueClueUniforms.rootPattern,
    ]

    /// The look uniforms `setLookUniforms` writes, in declaration order.
    static let lookUniforms: [String] = [
        keyUniform, keyIntensityUniform, skyUniform, groundUniform, specularPowerUniform, specularIntensityUniform,
        rimPowerUniform, rimIntensityUniform, glassTintUniform, filmUniform, coreUniform, waveUniform, wheelUniform,
        backdropInnerUniform, backdropOuterUniform, backdropShapeUniform,
    ]

    /// The size of `u_hues` (`SpireBeamUniform.hueCount`, 7; the GLSL declares `u_hues[7]`).
    static let hueSlots: Int = SpireBeamUniform.hueCount
    /// The size of `u_turns` (`SpireBeamUniforms.kindSlots`, 6; the GLSL declares `u_turns[6]`).
    static let turnSlots: Int = SpireBeamUniforms.kindSlots

    // MARK: Sources

    /// The fragment header: the float precision and the shared terms (`vc/lighting.glsl`, `vc/surface.glsl`,
    /// `vc/hue.glsl`, `vc/wave.glsl`, `vc/radial.glsl`, `vc/fit.glsl`, `vc/color.glsl`) and the shared part-code
    /// decode `vc_vertexCode` of `vc/code.glsl` (R03-G06-05).
    static let header: String = """
    precision highp float;
    #include "vc/lighting.glsl"
    #include "vc/surface.glsl"
    #include "vc/hue.glsl"
    #include "vc/wave.glsl"
    #include "vc/radial.glsl"
    #include "vc/fit.glsl"
    #include "vc/color.glsl"
    #include "vc/code.glsl"

    """

    /// The shared vertex stage: `a_position` (location 0), `a_normal` (location 1) and `a_uv` (location 2) in world
    /// space; outputs `v_normal`, `v_toViewer` (`u_eye` − position), `v_uv` and `v_world`. Neither direction is
    /// normalised here; the shading normalises with the shared guard.
    /// Since T-R03G0505-033 the shared `LitProgramUniforms.vertex` (byte-identical; the shader pins are unchanged).
    static let vertex: String = LitProgramUniforms.vertex

    /// The backdrop vertex stage: `a_position` (location 0) is already in normalised device coordinates (the quad of
    /// `backdropMesh`, z 0); no varyings.
    static let backdropVertex: String = """
    precision highp float;
    layout(location = 0) in vec3 a_position;
    void main() {
        gl_Position = vec4(a_position.xy, 0.0, 1.0);
    }

    """

    /// The look uniforms, `vec3 cas_hue(float hue)`, `float cas_gain(float a, float beat)`, `vec3 cas_shadeLinear(int
    /// cls, vec3 n, vec3 v, float hue, float arc, float beat, float held)`, `vec3 cas_fitEncode(vec3 linear)`,
    /// `vec3 cas_shade(…)` with the same arguments — the sRGB-encoded colour 0 … 1 of class `cls`
    /// (`SpirePartClass.rawValue`: 0 stone, 1 glass, 2 tip, 3 rock, 4 beam, 5 emitter, 6 receiver) for normal `n`,
    /// direction to the viewer `v`, hue step `hue` (0 … 11, any value is reduced mod 12), arc fraction `arc`, beat
    /// `beat` and state `held` (0 or 1), term by term as `SpireShading.color` (see the file header) — and
    /// `vec3 cas_backdrop(float q)`, the sRGB-encoded backdrop at distance q (`SpireShading.backdropColor`). The hue,
    /// beat and state are arguments, so a parity test passes literals; the programs pass their uniforms. Needs `header`
    /// before it. R03-G05-06: eight-argument overloads `cas_shadeLinear(…, held, hl)` and `cas_shade(…, held, hl)` take
    /// the highlight strength hl (twin `SpireShading.color(…, highlight:)`; hl ≤ 0 is the seven-argument result).
    static var shadingFunction: String {
        """
        \(LitProgramUniforms.lightDeclarations)\
        uniform float u_rimPow;
        uniform float u_rimI;
        uniform float u_glassTint;
        uniform vec3 u_film;
        uniform float u_core;
        uniform vec4 u_wave;
        uniform vec4 u_wheel;
        uniform vec3 u_bgInner;
        uniform vec3 u_bgOuter;
        uniform vec2 u_bgShape;
        // The linear hue-wheel colour of step hue (`HueWheel.z12.linear(step:)`).
        vec3 cas_hue(float hue) {
            return vc_hueWheel(hue, u_wheel.x, u_wheel.y, u_wheel.z, u_wheel.w);
        }
        // The held-beam core gain at arc fraction a and beat (`TravellingWave.gain`, research D8).
        float cas_gain(float a, float beat) {
            return vc_travellingGain(u_core, u_wave.y, u_wave.x, u_wave.z, a, beat, u_wave.w);
        }
        // The linear colour of class cls before the fit (`SpireShading.linear`, term by term).
        vec3 cas_shadeLinear(int cls, vec3 n, vec3 v, float hue, float arc, float beat, float held) {
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            if (cls == 0) {
                return vc_capLuminance(\(GLSLLiteral.vec3(SpireShading.stoneColor))
                    * \(GLSLLiteral.float(SpireShading.stoneAlbedo)) * base + spec,
                    \(GLSLLiteral.float(SpireShading.stoneCap)));
            }
            if (cls == 1) {
                vec3 white = \(GLSLLiteral.vec3(SpireShading.glassWhite));
                vec3 tint = white + (cas_hue(hue) - white) * u_glassTint;
                float cosT = clamp(dot(vc_litNormalize(n), vc_litNormalize(v)), 0.0, 1.0);
                vec3 sheen = u_film.z > 0.0
                    ? vc_thinFilm(cosT, u_film.x, u_film.y) * (u_film.z
                        * pow(1.0 - cosT, \(GLSLLiteral.float(SpireShading.sheenEdgePower)))) : vec3(0.0);
                return vc_capLuminance(tint * \(GLSLLiteral.float(SpireShading.glassAlbedo)) * base + spec
                    + tint * vc_rimEmission(n, v, u_rimPow, u_rimI) + sheen,
                    \(GLSLLiteral.float(SpireShading.glassCap)));
            }
            if (cls == 2) {
                return vc_capLuminance(\(GLSLLiteral.vec3(SpireShading.tipColor))
                    * \(GLSLLiteral.float(SpireShading.tipAlbedo)) * base + spec,
                    \(GLSLLiteral.float(SpireShading.tipCap)));
            }
            if (cls == 3) {
                return vc_capLuminance(\(GLSLLiteral.vec3(SpireShading.rockColor))
                    * \(GLSLLiteral.float(SpireShading.rockAlbedo)) * base + spec,
                    \(GLSLLiteral.float(SpireShading.rockCap)));
            }
            vec3 h = cas_hue(hue);
            if (held > 0.5) {
                float a = cls == 4 ? arc : (cls == 5 ? 0.0 : 1.0);
                return h * \(GLSLLiteral.float(SpireShading.beamAlbedo)) * base + h * cas_gain(a, beat);
            }
            return vc_capLuminance(h * (\(GLSLLiteral.float(SpireShading.beamAlbedo)) * base
                + vec3(\(GLSLLiteral.float(SpireShading.dimLevel)))) + spec,
                \(GLSLLiteral.float(SpireShading.dimCap)));
        }
        #ifdef CAS_HIGHLIGHT
        // R03-G05-06: the linear colour with highlight strength hl (`SpireShading.linear(…, highlight:)`, term by
        // term); hl <= 0 is exactly the seven-argument function above.
        vec3 cas_shadeLinear(int cls, vec3 n, vec3 v, float hue, float arc, float beat, float held, float hl) {
            if (!(hl > 0.0)) {
                return cas_shadeLinear(cls, n, v, hue, arc, beat, held);
            }
            float s = min(hl, 1.0);
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            if (cls == 0) {
                vec3 role = \(GLSLLiteral.vec3(SpireShading.stoneColor));
                return vc_capLuminance(role * \(GLSLLiteral.float(SpireShading.stoneAlbedo)) * base + spec
                    + role * s, \(GLSLLiteral.float(highlightCap(SpireShading.stoneCap))));
            }
            if (cls == 1) {
                vec3 white = \(GLSLLiteral.vec3(SpireShading.glassWhite));
                vec3 tint = white + (cas_hue(hue) - white) * u_glassTint;
                float cosT = clamp(dot(vc_litNormalize(n), vc_litNormalize(v)), 0.0, 1.0);
                vec3 sheen = u_film.z > 0.0
                    ? vc_thinFilm(cosT, u_film.x, u_film.y) * (u_film.z
                        * pow(1.0 - cosT, \(GLSLLiteral.float(SpireShading.sheenEdgePower)))) : vec3(0.0);
                return vc_capLuminance(tint * \(GLSLLiteral.float(SpireShading.glassAlbedo)) * base + spec
                    + tint * vc_rimEmission(n, v, u_rimPow, u_rimI) + sheen + tint * s,
                    \(GLSLLiteral.float(highlightCap(SpireShading.glassCap))));
            }
            if (cls == 2) {
                vec3 role = \(GLSLLiteral.vec3(SpireShading.tipColor));
                return vc_capLuminance(role * \(GLSLLiteral.float(SpireShading.tipAlbedo)) * base + spec
                    + role * s, \(GLSLLiteral.float(highlightCap(SpireShading.tipCap))));
            }
            if (cls == 3) {
                vec3 role = \(GLSLLiteral.vec3(SpireShading.rockColor));
                return vc_capLuminance(role * \(GLSLLiteral.float(SpireShading.rockAlbedo)) * base + spec
                    + role * s, \(GLSLLiteral.float(highlightCap(SpireShading.rockCap))));
            }
            vec3 h = cas_hue(hue);
            if (held > 0.5) {
                return cas_shadeLinear(cls, n, v, hue, arc, beat, held) + h * s;
            }
            return vc_capLuminance(h * (\(GLSLLiteral.float(SpireShading.beamAlbedo)) * base
                + vec3(\(GLSLLiteral.float(SpireShading.dimLevel)))) + spec + h * s,
                \(GLSLLiteral.float(highlightCap(SpireShading.dimCap))));
        }
        #endif
        // A linear colour fitted (the shared `vc_fitLuminance`, twin of `LitShading.fitted`) and sRGB-encoded.
        vec3 cas_fitEncode(vec3 linear) {
            return vc_srgbEncode(vc_fitLuminance(linear));
        }
        // The sRGB-encoded colour 0 … 1 (`SpireShading.color`).
        vec3 cas_shade(int cls, vec3 n, vec3 v, float hue, float arc, float beat, float held) {
            return cas_fitEncode(cas_shadeLinear(cls, n, v, hue, arc, beat, held));
        }
        #ifdef CAS_HIGHLIGHT
        // R03-G05-06: the sRGB-encoded colour with highlight strength hl (`SpireShading.color(…, highlight:)`).
        vec3 cas_shade(int cls, vec3 n, vec3 v, float hue, float arc, float beat, float held, float hl) {
            return cas_fitEncode(cas_shadeLinear(cls, n, v, hue, arc, beat, held, hl));
        }
        #endif
        // The sRGB-encoded backdrop 0 … 1 at distance q (`SpireShading.backdropColor`: the encoding only, no fit).
        vec3 cas_backdrop(float q) {
            return vc_srgbEncode(vc_radialGradient(q, u_bgInner, u_bgOuter, u_bgShape.x, u_bgShape.y));
        }

        """
    }

    /// The beam segment of arc fraction `s` on a line of `n` cells, `int cas_segment(float s, float n)`: the GLSL of
    /// `SpireBeamShading.segment(arc:cells:)` (research D5, the same 1e-4 guard; 0 when n < 1, as the twin).
    static let segmentFunction: String = """
    int cas_segment(float s, float n) {
        if (n < 1.0) { return 0; }
        float x = s * (n + 0.5);
        if (x < 0.75 - 1e-4) { return 0; }
        return int(min(n, floor(x - 0.75 + 1e-4) + 1.0));
    }

    """

    /// The highlighted cap of a class whose unhighlighted cap is `cap`: max(cap, `SelectionHighlight.cap` 0.40)
    /// (R03-G05-06 research D5). Cost: O(1). Deterministic.
    static func highlightCap(_ cap: Double) -> Double {
        max(cap, SelectionHighlight<Int>.cap)
    }

    /// The `main` of each part program (after `header`, the define, `shadingFunction` and `segmentFunction`).
    /// R03-G05-06: the highlight uniforms select the eight-argument `cas_shade` only when `u_highlight > 0.0` and
    /// `u_highlightCode` is −1 or (spire program) the pixel's disc code; otherwise the R03-G05-05 call.
    /// R03-G05-07: only under `CAS_CLUE` (classes 7 and 8) the include of `vc/hueclue.glsl`, the six clue uniforms and
    /// the clue ending of `main` (the linear colour darkened by 1 − u_clueDark · coverage while `u_clues > 0.5`, then
    /// `cas_fitEncode`); without `CAS_CLUE` the preprocessed text is the R03-G05-06 one.
    private static let partMain: String = """
    #ifdef CAS_CLUE
    #include "vc/hueclue.glsl"
    uniform float u_clues;
    uniform float u_clueCell;
    uniform float u_clueAA;
    uniform float u_clueDark;
    uniform int u_clueShape;
    uniform int u_cluePattern;
    #endif
    #ifdef CAS_HIGHLIGHT
    uniform float u_highlight;
    uniform float u_highlightCode;
    #endif
    uniform float u_beat;
    uniform float u_held;
    uniform float u_hues[\(hueSlots)];
    uniform float u_target;
    uniform float u_cells;
    uniform float u_turns[\(turnSlots)];
    in vec3 v_normal;
    in vec3 v_toViewer;
    in vec2 v_uv;
    in vec3 v_world;
    out vec4 color;
    void main() {
        int cls = 3;
        float hue = 0.0;
        float held = 1.0;
    #if CAS_PROGRAM == 0
        int code = vc_vertexCode(v_uv.x, 8);
        if (code == 0) {
            cls = 0;
        } else if (code == 7) {
            cls = 2;
        } else {
            cls = 1;
            hue = u_turns[clamp(code - 1, 0, \(turnSlots - 1))];
        }
    #elif CAS_PROGRAM == 2
        held = u_held;
        if (v_uv.x < 0.25) {
            cls = 4;
            hue = u_hues[clamp(cas_segment(v_uv.y, u_cells), 0, \(hueSlots - 1))];
        } else if (v_uv.x < 0.75) {
            cls = 5;
            hue = u_hues[0];
        } else {
            cls = 6;
            hue = u_target;
        }
    #endif
    #ifdef CAS_CLUE
        float hl = 0.0;
    #ifdef CAS_HIGHLIGHT
        if (u_highlight > 0.0) {
            int want = int(floor(u_highlightCode + 0.5));
            bool covered = want < 0;
    #if CAS_PROGRAM == 0
            covered = covered || want == code;
    #endif
            if (covered) {
                hl = u_highlight;
            }
        }
        vec3 lin = cas_shadeLinear(cls, v_normal, v_toViewer, hue, v_uv.y, u_beat, held, hl);
    #else
        vec3 lin = cas_shadeLinear(cls, v_normal, v_toViewer, hue, v_uv.y, u_beat, held);
    #endif
        if (u_clues > 0.5) {
            float coverage = vc_hueClueSurface(v_world, vc_litNormalize(v_normal), u_clueCell, float(hue),
                                               u_clueAA);
            lin *= 1.0 - u_clueDark * coverage;
        }
        color = vec4(cas_fitEncode(lin), 1.0);
    #else
    #ifdef CAS_HIGHLIGHT
        if (u_highlight > 0.0) {
            int want = int(floor(u_highlightCode + 0.5));
            bool covered = want < 0;
    #if CAS_PROGRAM == 0
            covered = covered || want == code;
    #endif
            if (covered) {
                color = vec4(cas_shade(cls, v_normal, v_toViewer, hue, v_uv.y, u_beat, held, u_highlight), 1.0);
                return;
            }
        }
    #endif
        color = vec4(cas_shade(cls, v_normal, v_toViewer, hue, v_uv.y, u_beat, held), 1.0);
    #endif
    }

    """

    /// The fragment program of part program class `program` (0 spire, 1 rock, 2 beam; 4 … 6 and 8 add
    /// `#define CAS_HIGHLIGHT`, 7 and 8 `#define CAS_CLUE`): `header`, `#define CAS_PROGRAM <base>`, the variant
    /// defines, `shadingFunction`, `segmentFunction` and a `main` that decodes the class and hue (see the file header)
    /// and writes `vec4(cas_shade(…), 1)` (opaque; the clue classes the darkened linear colour fitted and encoded).
    /// The text of classes 0 … 6 is built exactly as before R03-G05-07. Cost: O(source length). Deterministic.
    static func fragment(program: Int) -> String {
        let base: Int = baseProgram(of: program)
        let variant: String = isHighlightVariant(program) ? "#define CAS_HIGHLIGHT\n" : ""
        let clue: String = isClueVariant(program) ? "#define CAS_CLUE\n" : ""
        return header + "#define CAS_PROGRAM \(base)\n" + variant + clue + shadingFunction + segmentFunction
            + partMain
    }

    /// The backdrop fragment program: `header`, `shadingFunction` and a `main` that writes `vec4(cas_backdrop(q), 1)`
    /// with q = distance(gl_FragCoord.xy, `u_centre`) ÷ max(`u_halfDiagonal`, 1e-6) (opaque).
    static var backdropFragment: String {
        header + shadingFunction + """
        uniform vec2 u_centre;
        uniform float u_halfDiagonal;
        out vec4 color;
        void main() {
            float q = distance(gl_FragCoord.xy, u_centre) / max(u_halfDiagonal, 1e-6);
            color = vec4(cas_backdrop(q), 1.0);
        }

        """
    }

    /// The backdrop quad in normalised device coordinates: the shared unit plane (`Mesh.plane(subdivisions: 1)`, four
    /// corners, normal +z, uv 0 … 1, two triangles) scaled to −1 … 1 at z 0. Cost: O(1). Deterministic.
    static let backdropMesh: Mesh = {
        var mesh: Mesh = Mesh.plane(subdivisions: 1)
        mesh.positions = mesh.positions.map { Vec3($0.x * 2, $0.y * 2, 0) }
        return mesh
    }()

    /// `source` with its `#include "vc/…"` lines resolved against `ShaderBundle.visualCoreIncludes` (also used by
    /// the parity test for its own `main`). The expanded text has no includes left, so a second expansion is a no-op.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expanded(_ source: String, named name: String) throws -> String {
        try ShaderBundle.visualCoreIncludes.expand(source: source, named: name).text
    }

    /// The shader-library name of the shared part vertex stage (diagnostics only; the registry caches by source).
    static let vertexName: String = "color-alchemy-spires-lit.vert"
    /// The shader-library name of the backdrop vertex stage (diagnostics only).
    static let backdropVertexName: String = "color-alchemy-spires-backdrop.vert"
    /// The shader-library name of the backdrop fragment program (diagnostics only).
    static let backdropFragmentName: String = "color-alchemy-spires-backdrop.frag"

    /// The shader-library name of part program `program`'s fragment (diagnostics only).
    static func fragmentName(program: Int) -> String {
        switch program {
        case spireProgram: return "color-alchemy-spires-spire.frag"
        case rockProgram: return "color-alchemy-spires-rock.frag"
        case beamProgram: return "color-alchemy-spires-beam.frag"
        case spireHighlightProgram: return "color-alchemy-spires-spire-highlight.frag"
        case rockHighlightProgram: return "color-alchemy-spires-rock-highlight.frag"
        case beamHighlightProgram: return "color-alchemy-spires-beam-highlight.frag"
        case beamClueProgram: return "color-alchemy-spires-beam-clue.frag"
        case beamHighlightClueProgram: return "color-alchemy-spires-beam-highlight-clue.frag"
        case backdropProgram: return backdropFragmentName
        default: return "color-alchemy-spires-unknown.frag"
        }
    }

    /// The program of class `classIndex` for `LitPartDrawing` (the `programs` closure of the drawing): the part vertex
    /// stage and the pre-expanded fragment for 0 … 2 and the variants 4 … 8, the backdrop stages for 3. When the
    /// expansion fails the unexpanded fragment is returned, so the renderer build throws and the drawing falls back
    /// (fail closed); an index outside 0 … 8 gives a fragment with an `#error` line (fail closed). Cost: O(1) after
    /// the first use (cached). Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        if let source = programSources[classIndex] { return source }
        return LitProgramSource(vertex: vertex,
                                fragment: "#error unknown Color Alchemy Spires program class \(classIndex)\n",
                                vertexName: vertexName, fragmentName: fragmentName(program: classIndex))
    }

    /// The nine programs (the backdrop, three part classes, their three highlight variants and, since R03-G05-07,
    /// the two beam clue variants), expanded once.
    private static let programSources: [Int: LitProgramSource] = {
        var table: [Int: LitProgramSource] = [:]
        for program in [spireProgram, rockProgram, beamProgram, spireHighlightProgram, rockHighlightProgram,
                        beamHighlightProgram, beamClueProgram, beamHighlightClueProgram] {
            let name: String = fragmentName(program: program)
            let text: String = (try? expanded(fragment(program: program), named: name)) ?? fragment(program: program)
            table[program] = LitProgramSource(vertex: vertex, fragment: text, vertexName: vertexName,
                                              fragmentName: name)
        }
        let backdrop: String = (try? expanded(backdropFragment, named: backdropFragmentName)) ?? backdropFragment
        table[backdropProgram] = LitProgramSource(vertex: backdropVertex, fragment: backdrop,
                                                  vertexName: backdropVertexName, fragmentName: backdropFragmentName)
        return table
    }()

    // MARK: Uniform upload

    /// Writes the look uniforms of `look` into the bound `program` (call after `use()`): the `LitLight` terms, the
    /// glass rim power and intensity, the glass tint, the sheen (thickness, index, strength), the beam core, the wave
    /// (pulse length, pulse amplitude, rhythm amplitude, beat period), the hue wheel `HueWheel.z12.uniforms` and the
    /// backdrop's `RadialGradient.uniforms`, each as Float. The `SpireShading` constants are part of the source. A
    /// uniform the compiler removed from this program is skipped rather than set, so no warning is recorded.
    /// Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: SpireLook) {
        LitProgramUniforms.setLight(program, look.light)
        program.setIfPresent(rimPowerUniform, look.glassRimPower)
        program.setIfPresent(rimIntensityUniform, look.glassRimIntensity)
        program.setIfPresent(glassTintUniform, look.glassTint)
        program.setIfPresent(filmUniform, SIMD3<Double>(look.filmThickness, look.filmIndex, look.filmStrength))
        program.setIfPresent(coreUniform, look.beamCore)
        program.setIfPresent(waveUniform, SIMD4<Float>(Float(look.pulseLength), Float(look.pulseAmplitude),
                                                      Float(look.rhythmAmplitude), Float(look.beatPeriod)))
        program.setIfPresent(wheelUniform, HueWheel.z12.uniforms)
        let backdrop: (inner: SIMD3<Float>, outer: SIMD3<Float>, shape: SIMD2<Float>) = look.backdrop.uniforms
        program.setIfPresent(backdropInnerUniform, backdrop.inner)
        program.setIfPresent(backdropOuterUniform, backdrop.outer)
        program.setIfPresent(backdropShapeUniform, backdrop.shape)
    }

    /// Writes the beam core `u_core` of a beam-class draw (2, 6, 7, 8) scaled by the solve celebration `factor`
    /// (R03-G05-07 plan A3; `GuideCelebration.glowFactor`), after `setLookUniforms`: `look.beamCore` · `factor`, the
    /// factor clamped to 1 … 2 (non-finite 1), so factor 1 writes the look's unchanged value. Spire, rock and backdrop
    /// draws are never touched. Cost: O(1). Deterministic.
    @MainActor
    static func setCelebration(_ program: ShaderProgram, look: SpireLook, classIndex: Int, factor: Double) {
        guard isBeamClass(classIndex) else { return }
        let clamped: Double = factor.isFinite ? min(max(factor, 1), 2) : 1
        program.setIfPresent(coreUniform, look.beamCore * clamped)
    }

    /// Writes the clue uniforms of a beam clue draw (R03-G05-07 research D2): `HueClueUniforms.write` with `on`, the
    /// `SpireClueSet` cell (0.09), antialias (0.08) and darkening (0.45) and no root (the hue clue is derived per
    /// fragment). Every clue draw writes all six, so none inherits another's. Cost: O(1). Deterministic.
    @MainActor
    static func setClue(_ program: ShaderProgram, on: Bool) {
        HueClueUniforms.write(program, on: on, cell: SpireClueSet.cell, antialias: SpireClueSet.antialias,
                              darkening: SpireClueSet.darkening, root: nil)
    }

    /// Writes `u_beat` as `beat` reduced into 0 … `look.beatPeriod` − 1 (research D8). Cost: O(1).
    @MainActor
    static func setBeat(_ program: ShaderProgram, beat: Int, look: SpireLook) {
        program.setIfPresent(beatUniform, Double(TravellingWave.reducedBeat(beat, period: look.beatPeriod)))
    }

    /// Writes the turns of the tray kinds (`u_turns`, 6 entries mod 12; missing entries 0) for the spire program.
    /// Cost: O(1).
    @MainActor
    static func setTurns(_ program: ShaderProgram, turns: [Int]) {
        var values: [Float] = Array(repeating: 0, count: turnSlots)
        for (slot, turn) in turns.prefix(turnSlots).enumerated() { values[slot] = Float(((turn % 12) + 12) % 12) }
        setFloatArray(program, turnsUniform, values)
    }

    /// Writes one beam's uniforms for the beam program: `u_hues` (7 entries, the last repeated when fewer are given),
    /// `u_target`, `u_cells` and `u_held`; a nil beam writes hue 0, n 0 and dim (fail closed: never a false glow).
    /// Cost: O(1).
    @MainActor
    static func setBeam(_ program: ShaderProgram, beam: SpireBeamUniform?) {
        var values: [Float] = Array(repeating: 0, count: hueSlots)
        if let beam {
            for slot in 0..<hueSlots {
                let hue: Int = beam.hues.isEmpty ? 0 : beam.hues[min(slot, beam.hues.count - 1)]
                values[slot] = Float(((hue % 12) + 12) % 12)
            }
        }
        setFloatArray(program, huesUniform, values)
        program.setIfPresent(targetUniform, Double(beam.map { (($0.target % 12) + 12) % 12 } ?? 0))
        program.setIfPresent(cellsUniform, Double(beam?.cells ?? 0))
        program.setIfPresent(heldUniform, beam?.held == true ? 1.0 : 0.0)
    }

    /// Writes the highlight of one part draw (R03-G05-06 research D5): `u_highlight` = `strength` (0 for a non-finite
    /// or non-positive value, at most 1) and `u_highlightCode` = `code` (−1 the whole part, k + 1 the glass of tray
    /// kind k). Every part draw writes both, so an unhighlighted draw writes 0 and −1. Cost: O(1).
    @MainActor
    static func setHighlight(_ program: ShaderProgram, strength: Double, code: Int) {
        program.setIfPresent(highlightUniform, SelectionHighlight<Int>.strength(strength))
        program.setIfPresent(highlightCodeUniform, Double(code))
    }

    /// Writes the backdrop frame: `u_centre` (pixels) and `u_halfDiagonal` (pixels). Cost: O(1).
    @MainActor
    static func setBackdropFrame(_ program: ShaderProgram, centre: SIMD2<Float>, halfDiagonal: Float) {
        program.setIfPresent(centreUniform, centre)
        program.setIfPresent(halfDiagonalUniform, halfDiagonal)
    }

    /// Writes `u_mvp` and `u_eye`. Cost: O(1).
    @MainActor
    static func setCamera(_ program: ShaderProgram, mvp: [Float], eye: SIMD3<Float>) {
        LitProgramUniforms.setCamera(program, mvp: mvp, eye: eye)
    }

    /// Writes the first min(values.count, active size) elements of the `float` array uniform `name` of the bound
    /// `program` (call after `use()`, inside a draw, so the program is of the current context generation); skipped when
    /// the compiler removed the uniform or it is not a float array. `ShaderProgram` has no float-array setter, so this
    /// is the one direct `glUniform1fv`. Cost: O(values).
    @MainActor
    static func setFloatArray(_ program: ShaderProgram, _ name: String, _ values: [Float]) {
        guard let uniform = program.uniforms[name], uniform.type == GLenum(GL_FLOAT) else { return }
        let count: Int = min(values.count, Int(uniform.size))
        guard count > 0 else { return }
        values.withUnsafeBufferPointer { buffer in
            vcglUniform1fv(uniform.location, GLsizei(count), buffer.baseAddress)
        }
    }
}
#endif
