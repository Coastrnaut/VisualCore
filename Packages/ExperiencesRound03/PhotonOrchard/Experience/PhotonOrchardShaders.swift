// PhotonOrchardShaders — feature R03-G17-05 T-R03G1705-019, 023, 027 (agent D) (FR-R03G1705-001 … 009; plan §Swift ↔
// GLSL boundary and fail-closed paths; research D2 … D6, D15; contracts/look.md §PhotonOrchardExperience). The GLSL ES
// 3.00 sources of the lit Photon Orchard drawing: the shared vertex stage `LitProgramUniforms.vertex` (world-space
// meshes; `v_normal`, `v_toViewer`, `v_uv`, `v_world`), one fragment body shared by the eight part programs and chosen
// by `#define PO_PROGRAM` (0 ground, 1 foliage, 2 emitters, 3 prism bodies, 4 fruits, 5 beam, 6 flares, 8 pointers) and
// the backdrop (program 7): a full-screen quad of `RadialBackdropFrame.vertexSource`. `po_shadeLinear` mirrors the CPU
// twin `OrchardShading.colour` term by term. Look values, states, knots and the beat are uniforms, never defines, so a
// tier change, a turn or a beat recompiles nothing.
//
// Names: GLSL ES 3.00 reserves identifiers that start with "gl_", so the game prefix is `po_` / `PO_`. The game source
// defines only `po_` functions; every `vc_` function comes from the shared library (`po-no-vc-copy`).
//
// The shading, in linear light (base = the shared lit base, spec = the shared specular as a grey vector, h = the wheel
// colour of a hue step, lamp(c, a, k) = the shared lit lamp, cap(c, k) = the shared luminance cap; class numbers are
// `OrchardPartClass.rawValue`; twin `OrchardShading.colour`):
// - ground, foliage: cap((soil | leaf) · albedo · base + spec, metalCap);
// - lantern: cap(film glass of tint(frosted, h, lanternTint) at filmMax, glassCap);
// - badge: cap(lamp(h, albedo, badgeCore), cap);
// - prismLit, prismDark: cap(film glass of tint(frosted, frosted, prismTint) at filmMin + (filmMax − filmMin) · height,
//   glassCap | darkGlassCap), height = clamp((v_world.y − centre y) ÷ bodyHeight + 0.5, 0, 1), opacity prismAlpha;
// - pointerTurn: cap(lamp(frosted, albedo, pointerCore), cap); pointerPinned: cap(steel · albedo · base + spec,
//   metalCap);
// - crystalRipe: lamp(levelled(h, 1), lampAlbedo, fruitLevel), uncapped; crystalDark: cap(h · albedo · base + spec,
//   metalCap); warn: cap(lamp(tint(steel, red, warnTint), albedo, badgeCore), cap);
// - crownHeld: cap(lamp(levelled(h, 1), lampAlbedo, crownLevel), cap); crownBlaze: the same, uncapped (solved);
// - beam: lamp(wheel colour of the knots' step at s, lampAlbedo, beamCore · travelling gain · fade), capped at cap on
//   the outer half of a lost beam's last leg;
// - backdrop: the palette's radial gradient around the projected bounds centre.
// The fragment writes `vec4(encode(fit(colour)) * opacity, opacity)`: opacity 1 on every class but the prism bodies.
//
// Class decode (research D1, D2): code = the shared vertex code of uv.x at scale 16. Emitters: lantern 2e, badge
// 2e + 1; fruits: crystal 2i, badge 2i + 1; flares: crown j; a prism part is split on the CPU, so its body and its
// pointer have a program each and read no code. A code at or past its entry of `u_counts` takes the part's non-emitting
// case (lantern of hue 0, warn for fruits and flares), never another object's state.
//
// Tests (T-020, T-024) build their own programs from `prelude(program:)` (define, includes, look uniforms and `po_`
// functions) and their own `main`, and expand the result with `expanded(_:named:)`; `po_shadeLinear` takes the class,
// the hue step, the height and s as arguments, so a parity test passes literals. No version directive: the shared
// `ShaderLibrary` writes GLSL ES 3.00. The programs are handed to `LitPartDrawing` pre-expanded by the shared
// `LitProgramSource.table`; a program whose expansion fails keeps its include lines, so its build throws and the
// drawing falls back to the flat picture; an unknown class gets the `#error` fragment naming "Photon Orchard".
//
// Numeric guards (plan §Numeric stability): the shared functions normalise vectors and guard luminance divisions with
// max(Y, 1e-5); the sweep fraction divides by max(s_out − s_in, 1e-6) and a zero-length sweep takes the outgoing hue;
// the fade divides by max(1 − s_L, 1e-6); s is clamped to 0 … 1; every array index is clamped into its array and the
// knot loop is bounded by 8; the beat is reduced modulo the period on the CPU; the colour is clamped by the fit.
//
// Uniform budget (research D6; counting rule: active uniforms, array size times matrix columns, without `u_mvp`):
// every part program declares `u_eye`, the six light uniforms, `u_wheel`, `u_glass`, `u_core`, `u_level`, `u_film`,
// `u_wave`, `u_beat`, `u_solved` and `u_counts` (16 vectors); emitters add `u_emitters[4]` (20), the prism bodies and
// the pointers `u_prism` (17 each), fruits `u_fruits[6]` (22), the beam `u_knots[8]` and `u_beam` (25), flares
// `u_crowns[6]` (22); the backdrop program `u_centre`, `u_halfDiagonal`, `u_inner`, `u_outer`, `u_radial` (5). The
// compiler drops what a branch does not read, so a compiled count may be lower. All within the budget of 32.
//
// Highlight — feature R03-G17-06 T-R03G1706-036 (US3; research D4, D5; contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/interaction.md §Shader variants): four more program classes
// draw a kind that holds the selected object: 10 emitters, 11 prism bodies (translucent), 12 fruits, 13 pointers. Each
// is the source of its base class 2, 3, 4 or 8 with `#define PO_HIGHLIGHT` after `PO_PROGRAM`, the includes
// `vc/highlight.glsl` and `vc/saturate.glsl`, the three `HighlightUniforms` declarations, `po_highlightRole` and
// `po_highlighted` (twins `OrchardShading.highlightRole`, `.highlighted`) and one step between shading and fit. A
// fragment outside the covered codes has strength 0 and keeps its plain colour. The texts of classes 0 … 8 are those of
// R03-G17-05 byte for byte, class 9 stays unknown and `OrchardProgram` has no case for a variant. The three scalars
// raise the declared vectors of the bases (20, 17, 22, 17) to 23, 20, 25 and 20.
//
// Thread affinity: the sources are pure strings built once per process on any thread; every uniform writer touches a
// `ShaderProgram` and is `@MainActor`, called inside a draw with the context current.
#if os(iOS)
import Foundation
import PhotonOrchardCore
import PhotonOrchardScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL ES 3.00 sources and uniform writers of the lit Photon Orchard drawing (see the file header; internal: tests
/// use `@testable import`).
///
/// Cost: the sources are built once (cached in `table`); every writer is O(1) or O(array size). Deterministic: no
/// time, randomness or global state is read.
enum PhotonOrchardShaders {
    // MARK: Uniform names

    /// The uniform names of the Photon Orchard programs (plan §Swift ↔ GLSL boundary).
    enum Uniform {
        /// `mat4` projection · view (world-space meshes), `LitProgramUniforms.mvpUniform` (vertex stage only).
        static let mvp: String = LitProgramUniforms.mvpUniform
        /// `vec3` world position of the camera, `LitProgramUniforms.eyeUniform`.
        static let eye: String = LitProgramUniforms.eyeUniform
        /// `vec4` the hue wheel (steps, lightness, chroma, start radians), `HueWheel.z12.uniforms`.
        static let wheel: String = "u_wheel"
        /// `vec4` (lanternTint, prismTint, warnTint, filmShare · glassSheen capped at 1).
        static let glass: String = "u_glass"
        /// `vec4` (fruitLevel, crownLevel, beamCore, pointerCore); the levels include fruitGlow.
        static let core: String = "u_core"
        /// `vec4` (badgeCore, tailLevel, 0, 0).
        static let level: String = "u_level"
        /// `vec4` (filmMin, filmMax in nm, filmIndex, prismAlpha).
        static let film: String = "u_film"
        /// `vec4` (pulseLength · beamPulse, pulseAmplitude, rhythmAmplitude, beatPeriod).
        static let wave: String = "u_wave"
        /// `float` the drawn beat, reduced into 0 … beatPeriod − 1 on the CPU.
        static let beat: String = "u_beat"
        /// `float` 1 when the judgement is "solved", else 0.
        static let solved: String = "u_solved"
        /// `vec4` the counts (emitters, fruits, crowns, prisms); a code at or past its count is non-emitting.
        static let counts: String = "u_counts"
        /// `float[4]` the hue 0 … 11 per emitter (emitters program).
        static let emitters: String = "u_emitters"
        /// `vec4` the drawn prism (entered 0/1, pinned 0/1, shift, cell centre y) (prism and pointers programs).
        static let prism: String = "u_prism"
        /// `vec2[6]` per fruit (target hue, 0 ripe / 1 dark / 2 bruised) (fruits program).
        static let fruits: String = "u_fruits"
        /// `vec4[8]` the drawn beam's knots (s_in, s_out, step entering, shift δ) (beam program).
        static let knots: String = "u_knots"
        /// `vec4` the drawn beam (h_0, bends, s_L, arrives 0/1) (beam program).
        static let beam: String = "u_beam"
        /// `vec2[6]` per reached fruit (target hue, 0 full / 2 broken) (flares program).
        static let crowns: String = "u_crowns"
        /// `vec2` the backdrop centre in framebuffer pixels, `RadialBackdropFrame.centreUniform`.
        static let centre: String = RadialBackdropFrame.centreUniform
        /// `float` half the framebuffer diagonal in pixels, `RadialBackdropFrame.halfDiagonalUniform`.
        static let halfDiagonal: String = RadialBackdropFrame.halfDiagonalUniform
        /// `vec3` linear inner colour of the palette's backdrop, `RadialGradient.uniforms.inner`.
        static let backdropInner: String = "u_inner"
        /// `vec3` linear outer colour of the backdrop, `RadialGradient.uniforms.outer`.
        static let backdropOuter: String = "u_outer"
        /// `vec2` the backdrop's (radius, falloff), `RadialGradient.uniforms.shape`.
        static let backdropShape: String = "u_radial"
    }

    // MARK: Programs and sizes

    /// The part program classes 0 … 6 and 8 (every `OrchardProgram` but the backdrop) in `PO_PROGRAM` order.
    static let partPrograms: [Int] = OrchardProgram.allCases.filter { $0 != .backdrop }.map(\.rawValue)

    /// The program class of the full-screen backdrop quad (`OrchardProgram.backdrop`, 7).
    static let backdropProgram: Int = OrchardProgram.backdrop.rawValue

    // MARK: Highlight variants (R03-G17-06)

    /// Program class of the emitters part with a selected lantern (`PO_PROGRAM` 2 with `PO_HIGHLIGHT`).
    static let emittersHighlightProgram: Int = 10
    /// Program class of the prism bodies with a selected prism (`PO_PROGRAM` 3 with `PO_HIGHLIGHT`); translucent.
    static let prismHighlightProgram: Int = 11
    /// Program class of the fruits part with a selected fruit (`PO_PROGRAM` 4 with `PO_HIGHLIGHT`).
    static let fruitsHighlightProgram: Int = 12
    /// Program class of the prism pointers with a selected prism (`PO_PROGRAM` 8 with `PO_HIGHLIGHT`).
    static let pointersHighlightProgram: Int = 13
    /// The highlight variant classes 10 … 13 (9 stays unknown).
    static let highlightPrograms: [Int] = [emittersHighlightProgram, prismHighlightProgram, fruitsHighlightProgram,
                                           pointersHighlightProgram]

    /// The highlight variant of a program class: 2 → 10, 3 → 11, 4 → 12, 8 → 13; nil for every other class.
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    static func highlightVariant(of program: Int) -> Int? {
        switch program {
        case OrchardProgram.emitters.rawValue: return emittersHighlightProgram
        case OrchardProgram.prism.rawValue: return prismHighlightProgram
        case OrchardProgram.fruits.rawValue: return fruitsHighlightProgram
        case OrchardProgram.pointers.rawValue: return pointersHighlightProgram
        default: return nil
        }
    }

    /// The class a variant shades as (10 → 2, 11 → 3, 12 → 4, 13 → 8); the class itself for 0 … 8 and for any other
    /// integer.
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    static func baseProgram(of program: Int) -> Int {
        switch program {
        case emittersHighlightProgram: return OrchardProgram.emitters.rawValue
        case prismHighlightProgram: return OrchardProgram.prism.rawValue
        case fruitsHighlightProgram: return OrchardProgram.fruits.rawValue
        case pointersHighlightProgram: return OrchardProgram.pointers.rawValue
        default: return program
        }
    }

    /// The size of `u_emitters`: the rules maximum of emitters, `PhotonOrchardLevel.maxEmitters` (4).
    static let emitterSlots: Int = PhotonOrchardLevel.maxEmitters
    /// The size of `u_fruits` and `u_crowns`: the rules maximum of fruits, `PhotonOrchardLevel.maxFruits` (6).
    static let fruitSlots: Int = PhotonOrchardLevel.maxFruits
    /// The size of `u_knots`: at most one bend per prism, `PhotonOrchardLevel.maxPrisms` (8).
    static let knotSlots: Int = PhotonOrchardLevel.maxPrisms

    // MARK: Literals (one owner: `OrchardShading`, `OrchardPartClass`)

    /// An `OrchardShading` scalar as a GLSL float literal. Cost: O(1). Deterministic.
    private static func lit(_ value: Double) -> String {
        GLSLLiteral.float(value)
    }

    /// An `OrchardShading` colour as a GLSL vec3 literal. Cost: O(1). Deterministic.
    private static func lit(_ value: SIMD3<Double>) -> String {
        GLSLLiteral.vec3(value)
    }

    /// The GLSL class number of `partClass` (`OrchardPartClass.rawValue`) as source text. Cost: O(1).
    private static func cls(_ partClass: OrchardPartClass) -> String {
        "\(partClass.rawValue)"
    }

    // MARK: Sources

    /// The fragment header: the float precision and the eleven shared includes. No version directive (the shared
    /// library writes it).
    static let header: String = """
    precision highp float;
    #include "vc/lighting.glsl"
    #include "vc/glass.glsl"
    #include "vc/glassfilm.glsl"
    #include "vc/hue.glsl"
    #include "vc/wave.glsl"
    #include "vc/radial.glsl"
    #include "vc/code.glsl"
    #include "vc/lamp.glsl"
    #include "vc/level.glsl"
    #include "vc/fit.glsl"
    #include "vc/color.glsl"

    """

    /// The shared vertex stage `LitProgramUniforms.vertex`: `a_position` (location 0), `a_normal` (location 1) and
    /// `a_uv` (location 2) in world space; outputs `v_normal`, `v_toViewer`, `v_uv` and `v_world`.
    static let vertex: String = LitProgramUniforms.vertex

    /// The backdrop vertex stage `RadialBackdropFrame.vertexSource`: `a_position` (location 0) already in normalised
    /// device coordinates (the quad of `backdropMesh`); no varyings.
    static let backdropVertex: String = RadialBackdropFrame.vertexSource

    /// The look uniforms of every part program and the `po_` functions of the active `PO_PROGRAM`: the class terms
    /// `po_ground`, `po_leaf`, `po_lantern`, `po_badge`, `po_prism`, `po_pointer`, `po_crystal`, `po_crown`, `po_warn`,
    /// `po_beamStep`, `po_beamFade`, `po_beam`, and
    /// `vec3 po_shadeLinear(int cls, vec3 n, vec3 v, float hueStep, float height, float s)`: the linear colour of class
    /// `cls` before the fit (`OrchardShading.colour`): `hueStep` is read by lanterns, badges, crystals and crowns,
    /// `height` (0 … 1) by prism bodies, `s` (0 … 1) by the beam, whose hue comes from `u_knots` and `u_beam`.
    /// Needs the define and `header` before it. Cost: O(source length) to build. Deterministic.
    static let shadingFunction: String = {
        let albedo: String = lit(OrchardShading.albedo)
        let lampAlbedo: String = lit(OrchardShading.lampAlbedo)
        let frosted: String = lit(OrchardShading.frosted)
        let steel: String = lit(OrchardShading.steel)
        let rim: String = "\(lit(OrchardShading.rimPower)), \(lit(OrchardShading.rimIntensity))"
        let cap: String = lit(OrchardShading.cap)
        let metalCap: String = lit(OrchardShading.metalCap)
        let glassCap: String = lit(OrchardShading.glassCap)
        let darkGlassCap: String = lit(OrchardShading.darkGlassCap)
        return """
        \(LitProgramUniforms.lightDeclarations)\
        uniform vec4 u_wheel;
        uniform vec4 u_glass;
        uniform vec4 u_core;
        uniform vec4 u_level;
        uniform vec4 u_film;
        uniform vec4 u_wave;
        uniform float u_beat;
        uniform float u_solved;
        uniform vec4 u_counts;
        #if PO_PROGRAM == \(OrchardProgram.ground.rawValue)
        // The orchard's soil: dark, matt, capped.
        vec3 po_ground(vec3 base, vec3 spec) {
            return vc_capLuminance(\(lit(OrchardShading.soil)) * \(albedo) * base + spec, \(metalCap));
        }
        #elif PO_PROGRAM == \(OrchardProgram.foliage.rawValue)
        // Leaves: dark green, matt, capped.
        vec3 po_leaf(vec3 base, vec3 spec) {
            return vc_capLuminance(\(lit(OrchardShading.leaf)) * \(albedo) * base + spec, \(metalCap));
        }
        #elif PO_PROGRAM == \(OrchardProgram.prism.rawValue)
        // A prism body: film glass from filmMin at the foot to filmMax at the top; dimmer when no beam enters it.
        vec3 po_prism(bool entered, vec3 base, vec3 spec, vec3 n, vec3 v, float height) {
            float thickness = u_film.x + (u_film.y - u_film.x) * height;
            vec3 glass = vc_glassFilmFlat(vc_glassTint(\(frosted), \(frosted), u_glass.y), \(albedo), base, spec, n, v,
                \(rim), vec2(thickness, u_film.z), u_glass.w);
            return vc_capLuminance(glass, entered ? \(glassCap) : \(darkGlassCap));
        }
        #elif PO_PROGRAM == \(OrchardProgram.pointers.rawValue)
        // A prism pointer: a soft frosted lamp when it can be turned, lit steel when pinned.
        vec3 po_pointer(bool pinned, vec3 base, vec3 spec) {
            if (pinned) {
                return vc_capLuminance(\(steel) * \(albedo) * base + spec, \(metalCap));
            }
            return vc_capLuminance(vc_litLamp(\(frosted), \(albedo), base, spec, u_core.w), \(cap));
        }
        #elif PO_PROGRAM == \(OrchardProgram.beam.rawValue)
        uniform vec4 u_knots[\(knotSlots)];
        uniform vec4 u_beam;
        // The unreduced hue step at arc fraction s: constant on the legs, turning by each knot's shift inside its bend.
        float po_beamStep(float s) {
            float hueStep = u_beam.x;
            int bends = int(u_beam.y + 0.5);
            for (int j = 0; j < \(knotSlots); j++) {
                vec4 knot = u_knots[j];
                if (j >= bends || s < knot.x) {
                    break;
                }
                float span = knot.y - knot.x;
                float turned = span > 0.0 ? clamp((s - knot.x) / max(span, 1e-6), 0.0, 1.0) : 1.0;
                hueStep = knot.z + knot.w * turned;
            }
            return hueStep;
        }
        // The fade f(s): 1 on an arriving beam and up to the last leg, then linear to the tail level.
        float po_beamFade(float s) {
            if (u_beam.w > 0.5 || s <= u_beam.z) {
                return 1.0;
            }
            return 1.0 - (1.0 - u_level.y) * (s - u_beam.z) / max(1.0 - u_beam.z, 1e-6);
        }
        // A beam: a lamp of the wheel colour at s with the travelling pulse; a lost beam's end is capped.
        vec3 po_beam(vec3 base, vec3 spec, float s) {
            vec3 h = vc_hueWheel(po_beamStep(s), u_wheel.x, u_wheel.y, u_wheel.z, u_wheel.w);
            float gain = vc_travellingGain(1.0, u_wave.y, u_wave.x, u_wave.z, s, u_beat, u_wave.w);
            vec3 lamp = vc_litLamp(h, \(lampAlbedo), base, spec, u_core.z * gain * po_beamFade(s));
            if (u_beam.w < 0.5 && s >= 0.5 * (u_beam.z + 1.0)) {
                return vc_capLuminance(lamp, \(cap));
            }
            return lamp;
        }
        #else
        // A badge or mark: a soft lamp of its hue, capped.
        vec3 po_badge(vec3 h, vec3 base, vec3 spec) {
            return vc_capLuminance(vc_litLamp(h, \(albedo), base, spec, u_level.x), \(cap));
        }
        // An emitter's lantern: tinted film glass at filmMax, capped.
        vec3 po_lantern(vec3 h, vec3 base, vec3 spec, vec3 n, vec3 v) {
            vec3 glass = vc_glassFilmFlat(vc_glassTint(\(frosted), h, u_glass.x), \(albedo), base, spec, n, v,
                \(rim), vec2(u_film.y, u_film.z), u_glass.w);
            return vc_capLuminance(glass, \(glassCap));
        }
        // A fruit crystal: the levelled hue at the fruit level when ripe (uncapped), dull stained glass when dark.
        vec3 po_crystal(bool ripe, vec3 h, vec3 base, vec3 spec) {
            if (ripe) {
                return vc_litLamp(vc_litLevelled(h, 1.0), \(lampAlbedo), base, spec, u_core.x);
            }
            return vc_capLuminance(h * \(albedo) * base + spec, \(metalCap));
        }
        // A full crown: the levelled hue at the crown level, blazing (uncapped) only when the orchard is solved.
        vec3 po_crown(bool blaze, vec3 h, vec3 base, vec3 spec) {
            vec3 lamp = vc_litLamp(vc_litLevelled(h, 1.0), \(lampAlbedo), base, spec, u_core.y);
            return blaze ? lamp : vc_capLuminance(lamp, \(cap));
        }
        // The warning lamp of a bruised fruit and of a broken crown (capped, never emitting).
        vec3 po_warn(vec3 base, vec3 spec) {
            vec3 warn = vc_glassTint(\(steel), \(lit(OrchardShading.red)), u_glass.z);
            return vc_capLuminance(vc_litLamp(warn, \(albedo), base, spec, u_level.x), \(cap));
        }
        #endif
        // The linear colour of class cls before the fit (`OrchardShading.colour`, term by term).
        vec3 po_shadeLinear(int cls, vec3 n, vec3 v, float hueStep, float height, float s) {
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
        #if PO_PROGRAM == \(OrchardProgram.ground.rawValue)
            return po_ground(base, spec);
        #elif PO_PROGRAM == \(OrchardProgram.foliage.rawValue)
            return po_leaf(base, spec);
        #elif PO_PROGRAM == \(OrchardProgram.prism.rawValue)
            return po_prism(cls == \(cls(.prismLit)), base, spec, n, v, height);
        #elif PO_PROGRAM == \(OrchardProgram.pointers.rawValue)
            return po_pointer(cls == \(cls(.pointerPinned)), base, spec);
        #elif PO_PROGRAM == \(OrchardProgram.beam.rawValue)
            return po_beam(base, spec, s);
        #else
            vec3 h = vc_hueWheel(hueStep, u_wheel.x, u_wheel.y, u_wheel.z, u_wheel.w);
            if (cls == \(cls(.lantern))) {
                return po_lantern(h, base, spec, n, v);
            }
            if (cls == \(cls(.badge))) {
                return po_badge(h, base, spec);
            }
            if (cls == \(cls(.crystalRipe)) || cls == \(cls(.crystalDark))) {
                return po_crystal(cls == \(cls(.crystalRipe)), h, base, spec);
            }
            if (cls == \(cls(.crownHeld)) || cls == \(cls(.crownBlaze))) {
                return po_crown(cls == \(cls(.crownBlaze)), h, base, spec);
            }
            return po_warn(base, spec);
        #endif
        }

        """
    }()

    /// The highlight shading of the variants 10 … 13 (R03-G17-06; after `shadingFunction`): the includes
    /// `vc/highlight.glsl` and `vc/saturate.glsl`, the three `HighlightUniforms` declarations,
    /// `vec3 po_highlightRole(int cls, float hueStep)` (`OrchardShading.highlightRole`) and
    /// `vec3 po_highlighted(vec3 plain, int cls, float hueStep, float k)` (`OrchardShading.highlighted`, step for
    /// step). Cost: O(source length) to build. Deterministic.
    static let highlightFunction: String = {
        let frosted: String = lit(OrchardShading.frosted)
        let steel: String = lit(OrchardShading.steel)
        let raisedCap: String = lit(SelectionHighlight<Int>.raisedCap(OrchardShading.cap))
        return """
        #include "vc/highlight.glsl"
        #include "vc/saturate.glsl"
        uniform float \(HighlightUniforms.strength);
        uniform float \(HighlightUniforms.code);
        uniform float \(HighlightUniforms.codeHigh);
        // The colour a highlight adds to class cls (`OrchardShading.highlightRole`).
        vec3 po_highlightRole(int cls, float hueStep) {
            if (cls == \(cls(.prismLit)) || cls == \(cls(.prismDark)) || cls == \(cls(.pointerTurn))) {
                return \(frosted);
            }
            if (cls == \(cls(.pointerPinned))) {
                return \(steel);
            }
            if (cls == \(cls(.lantern)) || cls == \(cls(.badge)) || cls == \(cls(.crystalRipe))
                || cls == \(cls(.crystalDark))) {
                return vc_hueWheel(hueStep, u_wheel.x, u_wheel.y, u_wheel.z, u_wheel.w);
            }
            if (cls == \(cls(.warn))) {
                return vc_glassTint(\(steel), \(lit(OrchardShading.red)), u_glass.z);
            }
            return vec3(0.0);
        }
        // The colour plain of class cls with a highlight of strength k (`OrchardShading.highlighted`).
        vec3 po_highlighted(vec3 plain, int cls, float hueStep, float k) {
            vec3 role = po_highlightRole(cls, hueStep);
            if (!(k > 0.0) || role == vec3(0.0)) {
                return plain;
            }
            vec3 raised = plain + role * min(k, 1.0);
            if (cls == \(cls(.crystalRipe))) {
                return vc_saturatedIfWhite(raised, role);
            }
            return vc_capLuminance(raised, \(raisedCap));
        }

        """
    }()

    /// The per-draw state uniforms and the `main` of the part programs: decodes the class for `PO_PROGRAM` (see the
    /// file header), shades it, and writes the fitted, encoded colour times its opacity and the opacity (1 for every
    /// class but the prism bodies). `partDecode` then `partWrite`, the R03-G17-05 text byte for byte. Cost: O(source
    /// length) to build. Deterministic.
    static let partMain: String = partDecode + partWrite

    /// The first piece of `partMain`: the state uniforms, the inputs, the output and `main` up to the linear colour
    /// (locals `cls`, `hueStep`, `opacity`, `linear` and, in the emitters and fruits programs, `code`). Cost:
    /// O(source length) to build. Deterministic.
    private static let partDecode: String = {
        let scale: Int = OrchardPartCodes.scale
        let lastEmitter: Int = emitterSlots - 1
        let lastFruit: Int = fruitSlots - 1
        return """
        #if PO_PROGRAM == \(OrchardProgram.emitters.rawValue)
        uniform float u_emitters[\(emitterSlots)];
        #elif PO_PROGRAM == \(OrchardProgram.prism.rawValue) || PO_PROGRAM == \(OrchardProgram.pointers.rawValue)
        uniform vec4 u_prism;
        #elif PO_PROGRAM == \(OrchardProgram.fruits.rawValue)
        uniform vec2 u_fruits[\(fruitSlots)];
        #elif PO_PROGRAM == \(OrchardProgram.flares.rawValue)
        uniform vec2 u_crowns[\(fruitSlots)];
        #endif
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            float opacity = 1.0;
            float hueStep = 0.0;
            float height = 0.0;
            float s = 0.0;
        #if PO_PROGRAM == \(OrchardProgram.ground.rawValue)
            int cls = \(cls(.ground));
        #elif PO_PROGRAM == \(OrchardProgram.foliage.rawValue)
            int cls = \(cls(.foliage));
        #elif PO_PROGRAM == \(OrchardProgram.emitters.rawValue)
            int code = vc_vertexCode(v_uv.x, \(scale));
            int emitter = code / 2;
            int cls = \(cls(.lantern));
            if (emitter < int(u_counts.x + 0.5)) {
                hueStep = u_emitters[clamp(emitter, 0, \(lastEmitter))];
                if (code - 2 * emitter == 1) {
                    cls = \(cls(.badge));
                }
            }
        #elif PO_PROGRAM == \(OrchardProgram.prism.rawValue)
            int cls = u_prism.x > 0.5 ? \(cls(.prismLit)) : \(cls(.prismDark));
            height = clamp((v_world.y - u_prism.w) / \(lit(OrchardShading.bodyHeight)) + 0.5, 0.0, 1.0);
            opacity = u_film.w;
        #elif PO_PROGRAM == \(OrchardProgram.fruits.rawValue)
            int code = vc_vertexCode(v_uv.x, \(scale));
            int fruit = code / 2;
            int cls = \(cls(.warn));
            if (fruit < int(u_counts.y + 0.5)) {
                vec2 state = u_fruits[clamp(fruit, 0, \(lastFruit))];
                hueStep = state.x;
                if (code - 2 * fruit == 1) {
                    cls = \(cls(.badge));
                } else if (state.y < 0.5) {
                    cls = \(cls(.crystalRipe));
                } else if (state.y < 1.5) {
                    cls = \(cls(.crystalDark));
                }
            }
        #elif PO_PROGRAM == \(OrchardProgram.beam.rawValue)
            int cls = \(cls(.beam));
            s = clamp(v_uv.y, 0.0, 1.0);
        #elif PO_PROGRAM == \(OrchardProgram.flares.rawValue)
            int crown = vc_vertexCode(v_uv.x, \(scale));
            int cls = \(cls(.warn));
            if (crown < int(u_counts.z + 0.5)) {
                vec2 state = u_crowns[clamp(crown, 0, \(lastFruit))];
                hueStep = state.x;
                if (state.y < 0.5) {
                    cls = u_solved > 0.5 ? \(cls(.crownBlaze)) : \(cls(.crownHeld));
                }
            }
        #else
            int cls = u_prism.y > 0.5 ? \(cls(.pointerPinned)) : \(cls(.pointerTurn));
        #endif
            vec3 linear = po_shadeLinear(cls, v_normal, v_toViewer, hueStep, height, s);

        """
    }()

    /// The highlight step of the variants (R03-G17-06; between `partDecode` and `partWrite`): the covered strength of
    /// the fragment's part code (a prism body or pointer has none and is covered as a whole), then the highlighted
    /// colour of the decoded class. Cost: O(source length) to build. Deterministic.
    private static let highlightStep: String = """
    #if PO_PROGRAM == \(OrchardProgram.prism.rawValue) || PO_PROGRAM == \(OrchardProgram.pointers.rawValue)
        int code = 0;
    #endif
        float covered = vc_highlightCoveredRange(\(HighlightUniforms.strength), \(HighlightUniforms.code),
            \(HighlightUniforms.codeHigh), code);
        linear = po_highlighted(linear, cls, hueStep, covered);

    """

    /// The last piece of `partMain`: the write and the closing brace.
    private static let partWrite: String = """
        color = vec4(vc_srgbEncode(vc_fitLuminance(linear)) * opacity, opacity);
    }

    """

    /// The fragment body of the eight part programs (after the `PO_PROGRAM` define): `header`, `shadingFunction` and
    /// `partMain`. Cost: O(source length) to build. Deterministic.
    static let fragmentBody: String = header + shadingFunction + partMain

    /// The fragment body of the four highlight variants (R03-G17-06; after the defines `PO_PROGRAM` and
    /// `PO_HIGHLIGHT`): `fragmentBody` with `highlightFunction` before `main` and the highlight step before the write.
    /// Cost: O(source length) to build. Deterministic.
    static let highlightFragmentBody: String = header + shadingFunction + highlightFunction + partDecode
        + highlightStep + partWrite

    /// The unexpanded fragment of part class `program`: for a variant 10 … 13 its base's `#define PO_PROGRAM`, then
    /// `#define PO_HIGHLIGHT` and `highlightFragmentBody`; for every other class the R03-G17-05 text. Cost: O(source
    /// length). Deterministic.
    private static func partFragment(_ program: Int) -> String {
        guard highlightPrograms.contains(program) else { return define(program) + fragmentBody }
        return define(baseProgram(of: program)) + "#define PO_HIGHLIGHT\n" + highlightFragmentBody
    }

    /// The `#define PO_PROGRAM` line, `header` and `shadingFunction` of `program` without a `main`: the tests' own
    /// parity fragments start with it. Cost: O(source length). Deterministic.
    static func prelude(program: OrchardProgram) -> String {
        define(program.rawValue) + header + shadingFunction
    }

    /// The backdrop's uniforms (after `header`): the palette's gradient. Cost: O(1). Deterministic.
    static let backdropDeclarations: String = """
    uniform vec3 u_inner;
    uniform vec3 u_outer;
    uniform vec2 u_radial;

    """

    /// The sRGB-encoded backdrop at distance `q` (a GLSL float expression): the palette's radial gradient, fitted and
    /// encoded (`OrchardShading.backdrop(q:palette:look:)` through the fit). Needs `header` and `backdropDeclarations`.
    /// Cost: O(1). Deterministic.
    static func backdropColour(q: String) -> String {
        "vc_srgbEncode(vc_fitLuminance(vc_radialGradient(\(q), u_inner, u_outer, u_radial.x, u_radial.y)))"
    }

    /// The backdrop fragment program: `header`, `backdropDeclarations` and the shared `RadialBackdropFrame` `main`
    /// writing `vec4(backdropColour(q), 1)`. Cost: O(source length). Deterministic.
    static var backdropFragment: String {
        RadialBackdropFrame.fragmentSource(prefix: header + backdropDeclarations, colour: backdropColour(q: "q"))
    }

    /// The `#define PO_PROGRAM` line of program class `program`. Cost: O(1).
    private static func define(_ program: Int) -> String {
        "#define PO_PROGRAM \(program)\n"
    }

    /// The fragment source of `program` (unexpanded): the part fragment, or the backdrop fragment for `.backdrop`.
    /// Cost: O(source length). Deterministic.
    static func fragment(program: OrchardProgram) -> String {
        program == .backdrop ? backdropFragment : define(program.rawValue) + fragmentBody
    }

    /// The shader-library name of `program`'s fragment, "photon-orchard-<program>.frag" (diagnostics only). Cost: O(1).
    static func fragmentName(program: OrchardProgram) -> String {
        "photon-orchard-\(program).frag"
    }

    /// The shader-library name of class `classIndex`'s fragment (diagnostics only): for a variant 10 … 13
    /// "photon-orchard-<base>-highlight.frag", for 0 … 8 `fragmentName(program:)`, else `unknownFragmentName`.
    /// Cost: O(1).
    private static func fragmentName(classIndex: Int) -> String {
        guard let program = OrchardProgram(rawValue: baseProgram(of: classIndex)) else { return unknownFragmentName }
        return highlightPrograms.contains(classIndex) ? "photon-orchard-\(program)-highlight.frag"
            : fragmentName(program: program)
    }

    /// The shader-library name of the shared part vertex stage (diagnostics only).
    static let vertexName: String = "photon-orchard-lit.vert"
    /// The shader-library name of the backdrop vertex stage (diagnostics only).
    static let backdropVertexName: String = "photon-orchard-backdrop.vert"
    /// The shader-library name of an unknown program class's fragment (diagnostics only).
    static let unknownFragmentName: String = "photon-orchard-unknown.frag"

    /// The backdrop quad in normalised device coordinates: the shared `Mesh.screenQuad`. Cost: O(1). Deterministic.
    static let backdropMesh: Mesh = Mesh.screenQuad

    /// `source` with its `#include "vc/…"` lines resolved against `ShaderBundle.visualCoreIncludes` (the parity
    /// tests' own programs). The expanded text has no includes left, so a second expansion is a no-op.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expanded(_ source: String, named name: String) throws -> String {
        try LitProgramSource.expandIncludes(source, named: name)
    }

    /// The thirteen programs (eight part classes, the backdrop and, since R03-G17-06, the four highlight variants),
    /// expanded once by the shared `LitProgramSource.table` (research D6). A text only: a variant's GL program is
    /// compiled when its first renderer is built. Cost: one expansion per program, once per process. Deterministic.
    static let table: [Int: LitProgramSource] = LitProgramSource.table(
        programs: partPrograms + highlightPrograms, vertex: vertex, vertexName: vertexName,
        fragment: { (program: Int) -> String in partFragment(program) },
        fragmentName: { (program: Int) -> String in fragmentName(classIndex: program) },
        backdrop: LitBackdropProgram(program: backdropProgram, vertex: backdropVertex, vertexName: backdropVertexName,
                                     fragment: backdropFragment, fragmentName: fragmentName(program: .backdrop)))

    /// The program of class `classIndex` for `LitPartDrawing`: the part vertex stage and the pre-expanded fragment for
    /// 0 … 6, 8 and the variants 10 … 13, the backdrop stages for 7. When an expansion failed the unexpanded fragment
    /// is returned, so the renderer build throws and the drawing falls back (fail closed); any other index gives the
    /// shared `#error` fragment naming "Photon Orchard" (fail closed). Never throws. Cost: O(1) after the first use.
    /// Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        LitProgramSource.lookup(table, classIndex: classIndex, game: "Photon Orchard", vertex: vertex,
                                vertexName: vertexName, fragmentName: fragmentName(classIndex: classIndex))
    }

    // MARK: Uniform values (pure)

    /// The `width` floats of object `index` in the uploaded table `name` (`OrchardStateUniforms.uploads`: "u_prism" and
    /// "u_beam" 4 per object, "u_knots" 32); nil when the table does not hold it. Cost: O(width). Deterministic.
    static func slice(_ uploads: [String: [Float]], _ name: String, index: Int, width: Int) -> [Float]? {
        guard let table = uploads[name], index >= 0, width > 0, (index + 1) * width <= table.count else { return nil }
        return Array(table[(index * width)..<((index + 1) * width)])
    }

    /// The four floats of object `index` in the uploaded table `name` as a vector; `missing` when the table does not
    /// hold it. Cost: O(1). Deterministic.
    static func vector(_ uploads: [String: [Float]], _ name: String, index: Int,
                       missing: SIMD4<Float>) -> SIMD4<Float> {
        guard let four = slice(uploads, name, index: index, width: 4) else { return missing }
        return SIMD4<Float>(four[0], four[1], four[2], four[3])
    }

    /// `u_counts`: (emitters, fruits, crowns, prisms) of `uploads`; the entry of `uncoded`'s kind written 0, so an
    /// uncoded part never borrows object 0's state (ground, foliage and beam change nothing). Cost: O(1).
    /// Deterministic.
    static func counts(_ uploads: [String: [Float]], uncoded: PhotonPartKind? = nil) -> SIMD4<Float> {
        var value: SIMD4<Float> = vector(uploads, Uniform.counts, index: 0, missing: .zero)
        switch uncoded {
        case .emitters: value.x = 0
        case .fruits: value.y = 0
        case .flares: value.z = 0
        case .prism: value.w = 0
        case .ground, .foliage, .beam, nil: break
        }
        return value
    }

    /// The glass uniform `u_glass`: (lanternTint, prismTint, warnTint, `OrchardLook.filmShare(variety:)`). Cost: O(1).
    /// Deterministic.
    static func glass(_ look: OrchardLook, variety: OrchardVariety) -> SIMD4<Float> {
        SIMD4<Float>(Float(look.lanternTint), Float(look.prismTint), Float(look.warnTint),
                     Float(look.filmShare(variety: variety)))
    }

    /// The core uniform `u_core`: (`fruitLevel(variety:)`, `crownLevel(variety:)`, beamCore, pointerCore). Cost: O(1).
    /// Deterministic.
    static func core(_ look: OrchardLook, variety: OrchardVariety) -> SIMD4<Float> {
        SIMD4<Float>(Float(look.fruitLevel(variety: variety)), Float(look.crownLevel(variety: variety)),
                     Float(look.beamCore), Float(look.pointerCore))
    }

    /// The level uniform `u_level`: (badgeCore, tailLevel, 0, 0). Cost: O(1). Deterministic.
    static func level(_ look: OrchardLook) -> SIMD4<Float> {
        SIMD4<Float>(Float(look.badgeCore), Float(look.tailLevel), 0, 0)
    }

    /// The film uniform `u_film`: (filmMin, filmMax, filmIndex, prismAlpha). Cost: O(1). Deterministic.
    static func film(_ look: OrchardLook) -> SIMD4<Float> {
        SIMD4<Float>(Float(look.filmMin), Float(look.filmMax), Float(look.filmIndex), Float(look.prismAlpha))
    }

    /// The wave uniform `u_wave`: (`OrchardLook.pulseLength(variety:)`, pulseAmplitude, rhythmAmplitude, beatPeriod).
    /// Cost: O(1). Deterministic.
    static func wave(_ look: OrchardLook, variety: OrchardVariety) -> SIMD4<Float> {
        SIMD4<Float>(Float(look.pulseLength(variety: variety)), Float(look.pulseAmplitude),
                     Float(look.rhythmAmplitude), Float(look.beatPeriod))
    }

    /// The drawn beat: `beat` reduced into 0 … beatPeriod − 1 by the shared `TravellingWave.reducedBeat` (so the GPU
    /// phase stays small and exact). Cost: O(1). Deterministic.
    static func reducedBeat(_ beat: Int, look: OrchardLook) -> Int {
        TravellingWave.reducedBeat(beat, period: look.beatPeriod)
    }

    // MARK: Uniform upload (main actor: `ShaderProgram` is @MainActor)

    /// Writes the look uniforms of `look` in `variety` into the bound `program` (call after `use()`): the `LitLight`
    /// terms, `u_wheel`, `u_glass`, `u_core`, `u_level`, `u_film` and `u_wave`, each as Float. The `OrchardShading`
    /// constants are part of the source. A uniform the compiler removed from this program is skipped. Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: OrchardLook, variety: OrchardVariety) {
        LitProgramUniforms.setLight(program, look.light)
        program.setIfPresent(Uniform.wheel, HueWheel.z12.uniforms)
        program.setIfPresent(Uniform.glass, glass(look, variety: variety))
        program.setIfPresent(Uniform.core, core(look, variety: variety))
        program.setIfPresent(Uniform.level, level(look))
        program.setIfPresent(Uniform.film, film(look))
        program.setIfPresent(Uniform.wave, wave(look, variety: variety))
    }

    /// Writes the state uniforms of part (`kind`, `index`) from `uploads`, the flat arrays of
    /// `OrchardStateUniforms.uploads` (research D2): `u_solved` and `u_counts` on every part (`uncoded` true: its
    /// kind's count 0 in this draw only); the emitters `u_emitters`, a prism's body and pointer their `u_prism` (dark
    /// glass and a steel pointer, both non-emitting, for an index the states do not hold), the fruits `u_fruits`, a
    /// beam its `u_knots` and `u_beam`, the flares `u_crowns`; ground and foliage nothing more. Cost: O(32) at most.
    @MainActor
    static func setStates(_ program: ShaderProgram, uploads: [String: [Float]], kind: PhotonPartKind, index: Int,
                          uncoded: Bool) {
        program.setIfPresent(Uniform.solved, uploads[Uniform.solved]?.first ?? 0)
        program.setIfPresent(Uniform.counts, counts(uploads, uncoded: uncoded ? kind : nil))
        switch kind {
        case .ground, .foliage:
            break
        case .emitters:
            program.setIfPresent(Uniform.emitters, floats: uploads[Uniform.emitters] ?? [])
        case .prism:
            program.setIfPresent(Uniform.prism, vector(uploads, Uniform.prism, index: index,
                                                       missing: SIMD4<Float>(0, 1, 0, 0)))
        case .fruits:
            program.setIfPresent(Uniform.fruits, vec2Floats: uploads[Uniform.fruits] ?? [])
        case .beam:
            program.setIfPresent(Uniform.knots, vec4Floats: slice(uploads, Uniform.knots, index: index,
                                                                  width: 4 * knotSlots) ?? [])
            program.setIfPresent(Uniform.beam, vector(uploads, Uniform.beam, index: index, missing: .zero))
        case .flares:
            program.setIfPresent(Uniform.crowns, vec2Floats: uploads[Uniform.crowns] ?? [])
        }
    }

    /// Writes `u_beat`: `beat` reduced into 0 … `look.beatPeriod` − 1 (`reducedBeat(_:look:)`); the caller passes 0
    /// under Reduce Motion. Cost: O(1).
    @MainActor
    static func setBeat(_ program: ShaderProgram, beat: Int, look: OrchardLook) {
        program.setIfPresent(Uniform.beat, Float(reducedBeat(beat, look: look)))
    }

    /// Writes the backdrop's gradient (`OrchardLook.backdrop(_:)` through the shared
    /// `RadialBackdropFrame.setGradient`). Cost: O(1).
    @MainActor
    static func setGradient(_ program: ShaderProgram, look: OrchardLook, palette: OrchardPalette) {
        RadialBackdropFrame.setGradient(program, look.backdrop(palette), inner: Uniform.backdropInner,
                                        outer: Uniform.backdropOuter, shape: Uniform.backdropShape)
    }

    /// Writes the backdrop program's uniforms: the palette's gradient, `u_centre` (pixels) and `u_halfDiagonal`
    /// (pixels). Cost: O(1).
    @MainActor
    static func setBackdrop(_ program: ShaderProgram, look: OrchardLook, palette: OrchardPalette,
                            centre: SIMD2<Float>, halfDiagonal: Float) {
        setGradient(program, look: look, palette: palette)
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
    }
}
#endif
