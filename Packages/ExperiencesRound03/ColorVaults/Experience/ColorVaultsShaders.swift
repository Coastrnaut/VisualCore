// ColorVaultsShaders — feature R03-G16-05 T-R03G1605-020 (agent D) (FR-R03G1605-001, 002, 009; plan §Swift ↔ GLSL
// boundary and fail-closed paths; research D3, D4, D5, D6; contracts/look.md §ColorVaultsExperience). The GLSL ES 3.00
// sources of the lit Color Vaults drawing: the shared vertex stage `LitProgramUniforms.vertex` (world-space meshes;
// `v_normal`, `v_toViewer`, `v_uv`, `v_world`), one shading function `cv_shadeLinear` that mirrors the CPU twin
// `VaultShading.linear` term by term, one fragment program per `VaultProgram` chosen by `#define CV_PROGRAM` (0 vault,
// 1 gate, 2 lights, 3 targets, 4 clashes) and the backdrop (program 5): a full-screen quad of
// `RadialBackdropFrame.vertexSource` shaded by `cv_backdrop` (the palette's `RadialGradient` around the projected
// world origin, q = `vc_radialBackdropQ`). Look values, states and the beat are uniforms, never defines, so a tier
// change, a turn or a beat recompiles nothing.
//
// Names: GLSL ES 3.00 reserves every identifier that starts with "gl_" and every macro that starts with "GL_", so the
// game prefix is `cv_` / `CV_`. The game source defines only `cv_` functions; every `vc_` function comes from the
// shared library (`cv-no-vc-copy`).
//
// The shading, in linear light (base = vc_litBase(n, v, key, keyI, sky, ground), spec = vc_litSpecular(n, v, key,
// specPow, specI) as a grey vector, h = vc_hueWheel(step, u_wheel), lamp(c, a, k) = vc_litLamp(c, a, base, spec, k);
// class numbers are `VaultPartClass.rawValue`; research D3; twin `VaultShading.linear`):
// - floorLit: G = vc_glassFilmFlat(vc_glassTint(frosted, h, floorTint), albedo, base, spec, n, v, rimPower,
//   rimIntensity, (filmMin + (filmMax − filmMin) · clamp(q, 0, 1), filmIndex), filmShare · glassSheen), P = (h ÷
//   Y(h)) · poolLevel · poolGlow · w(q) with w the shared radial gradient from 1 to 0 over (poolRadius, poolFalloff);
//   unsolved capLuminance(G + P, floorCap), solved capLuminance(G, glassCap) + solvedGain · P (uncapped);
// - floorDark: capLuminance(h · albedo · base + spec, metalCap);
// - tileOpen: capLuminance(vc_glassFilmFlat(vc_glassTint(frosted, h_i, tileTint), …, (filmMax, filmIndex), share),
//   tileCap); tileFilter: capLuminance(h_i · filterAlbedo · base + spec, metalCap);
// - pointerPass: capLuminance(lamp(h, albedo, pointerCore), cap); pointerClosed: capLuminance(steel · albedo · base
//   + spec, metalCap);
// - tube: lamp(h(step), tubeAlbedo, tubeCore · g(s)), uncapped, g = vc_travellingGain(1, pulseAmplitude, pulseLength
//   · tubePulse, rhythmAmplitude, s, beat, beatPeriod) (twin `VaultShading.tubeGain`);
// - beaconHeld: lamp(h_t, albedo, beaconCore); beaconDim: capLuminance(lamp(h_t, albedo, dimLevel), cap); starHeld:
//   lamp(frosted, albedo, starCore);
// - warn (a failing dark target and every clash bar): capLuminance(lamp(vc_glassTint(steel, red, warnTint), albedo,
//   dimLevel), cap) (twin `VaultShading.warnColour`);
// - then the shared fit `vc_fitLuminance` (twin `LitShading.fitted`) and the sRGB encoding `vc_srgbEncode` (twin
//   `LitShading.encode`);
// - backdrop: vc_radialGradient(q, inner, outer, radius, falloff) of the palette's gradient (twin
//   `VaultShading.backdropLinear`), fitted (a no-op below 0.05) and encoded (twin `VaultShading.backdrop`).
// Constants have one owner, `VaultShading`: every colour, albedo, cap and the glass rim are interpolated into the
// source through `GLSLLiteral`; the code scale and the pointer code come from `VaultPartCodes`, the array sizes from
// `VaultStateUniforms` and `HueWheel.z12`; the look's values are uniforms written by `setLookUniforms`. The file holds
// no shading literal of its own. The film edge power is `VaultShading.filmEdgePower`, 0: GLSL ES leaves pow(0, 0)
// undefined, so the glass goes through the shared `vc_glassFilmFlat` (vc/glassfilm.glsl), the sum Foundation's
// pow(x, 0) = 1 gives on the CPU.
//
// Decoding (research D1, D2; codes `vc_vertexCode(v_uv.x, 16)`): vault code c < rooms is chamber c (floorLit while
// `u_roomLit[c]` is 1, else floorDark, hue `u_rooms[c].w`, q the distance of `v_world.xz` from the room centre over
// its radius); gate code 12 is the pointer (pointerPass while `u_pointer.x` is 1, hue `u_pointer.y`, else
// pointerClosed), code i < 12 tile i (tileFilter while `u_tiles[i]` is 1, else tileOpen, hue i), codes 13 … 15 tile 0;
// lights code j < tubes is tube j (step `u_tubes[j].x + u_tubes[j].y · s`, s = `v_uv.y`, the arc fraction the caps
// re-marked by `VertexCode.cappedTube`); targets code t < targets is target t (`u_targets[t]` = (stored target,
// holds): a hue 0 … 11 beaconHeld or beaconDim, dark 12 starHeld or warn); clashes are uncoded and all warn. A code at
// or past its `u_counts` entry takes the part's non-emitting case (checklist F11), the class the twin's
// `VaultShading.partClass` gives: vault floorDark of hue 0, lights warn (the capped lamp at dimLevel, at most
// `VaultShading.cap`; a tube at core 0 capped as warn has no class of its own, so the twin and the GPU both use warn),
// targets beaconDim of hue 0; a gate has no count (tile 0, open or filter glass, both non-emitting). A stored target
// counts as dark when it rounds to `ColorVaultsLevel.darkTarget` ([11.5, 12.5), the twin's rounding). An uncoded part
// (`VertexCode.uncoded`) is drawn with its kind's count written 0 (`setCounts(_:states:uncoded:)`), so it never
// borrows chamber 0's, tube 0's or target 0's state.
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `shadingFunction` and its own `main` (or `backdropFunction` and `cv_backdrop(q)`) and expands the result with
// `expanded(_:named:)`; `cv_shadeLinear` takes the class, the hue step, q and s as arguments, so a parity test passes
// literals. No version directive: the shared `ShaderLibrary` writes GLSL ES 3.00 (analyze A22). The programs are
// handed to `LitPartDrawing` pre-expanded against `ShaderBundle.visualCoreIncludes` by the shared
// `LitProgramSource.table`; a program whose expansion fails keeps its include lines, so its build throws and the
// drawing falls back to the flat picture; an unknown class gets the `#error` fragment naming "Color Vaults".
//
// Numeric guards (plan §Numeric stability): vectors are normalised by the shared `vc_litNormalize`; the luminance cap
// divides by max(Y, 1e-5) inside `vc_capLuminance`; the pool divides by max(Y(h), 1e-5) (Y ≥ 0.347 on every integer
// hue, so the guard never changes a value); the room distance divides by max(radius, 1e-6) (radii ≥ 0.219); the
// backdrop divides by max(u_halfDiagonal, 1e-6); codes are clamped by the shared decode and every array index into
// its array; the beat is reduced modulo the period on the CPU; the colour is clamped to 0 … 1 by the fit.
//
// Uniform budget (spec §Nonfunctional guardrails, research D6; counting rule: active uniforms, array size times matrix
// columns, without `u_mvp`): every part program declares `u_eye`, the six light uniforms, `u_wheel`, `u_glass`,
// `u_pool`, `u_core`, `u_dim`, `u_film`, `u_wave`, `u_beat`, `u_solved` and `u_counts` (17 vectors); the vault adds
// `u_rooms[12]` and `u_roomLit[12]` (41 in all), the gate `u_tiles[12]` and `u_pointer` (29 compiled: its branch never
// reads `u_counts`), the lights `u_tubes[11]` (28), the targets `u_targets[11]` (28), the clashes nothing (16 compiled,
// `u_counts` unread); the backdrop program `u_centre`, `u_halfDiagonal`, `u_inner`, `u_outer` and `u_radial` (5). All
// within 44 of the ES 3.0 minimum of 224 fragment vectors; the simulator tests print the compiled counts.
//
// Thread affinity: the sources are pure strings built once per process on any thread; every uniform writer touches a
// `ShaderProgram` and is `@MainActor` (analyze A2), called inside a draw with the context current.
#if os(iOS)
import ColorVaultsCore
import ColorVaultsScene
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL ES 3.00 sources and uniform writers of the lit Color Vaults drawing (see the file header; internal: tests
/// use `@testable import`).
///
/// Cost: the sources are built once (cached in `table`); every writer is O(1) or O(array size). Deterministic: no
/// time, randomness or global state is read.
enum ColorVaultsShaders {
    // MARK: Uniform names

    /// The uniform names of the Color Vaults programs (plan §Swift ↔ GLSL boundary).
    enum Uniform {
        /// `mat4` projection · view (world-space meshes), `LitProgramUniforms.mvpUniform` (vertex stage only).
        static let mvp: String = LitProgramUniforms.mvpUniform
        /// `vec3` world position of the camera, `LitProgramUniforms.eyeUniform`.
        static let eye: String = LitProgramUniforms.eyeUniform
        /// `vec4` the hue wheel (steps, lightness, chroma, start radians), `HueWheel.z12.uniforms`.
        static let wheel: String = "u_wheel"
        /// `vec4` (floorTint, tileTint, filterAlbedo, warnTint) of the look.
        static let glass: String = "u_glass"
        /// `vec4` (poolLevel · poolGlow, poolRadius, poolFalloff, solvedGain).
        static let pool: String = "u_pool"
        /// `vec4` (tubeCore, beaconCore, starCore, pointerCore).
        static let core: String = "u_core"
        /// `float` dimLevel: the core of a dim target and of the warning lamp.
        static let dim: String = "u_dim"
        /// `vec4` (filmMin, filmMax in nm, filmIndex, filmShare · glassSheen capped at 1).
        static let film: String = "u_film"
        /// `vec4` (pulseLength · tubePulse, pulseAmplitude, rhythmAmplitude, beatPeriod).
        static let wave: String = "u_wave"
        /// `float` the drawn beat, reduced into 0 … beatPeriod − 1 on the CPU.
        static let beat: String = "u_beat"
        /// `float` 1 when the judgement is "solved", else 0.
        static let solved: String = "u_solved"
        /// `vec4[12]` per chamber (x, z, radius, hue) (vault program).
        static let rooms: String = "u_rooms"
        /// `float[12]` per chamber 1 when lit (vault program).
        static let roomLit: String = "u_roomLit"
        /// `float[12]` the drawn gate's filter flags per tile (gate program).
        static let tiles: String = "u_tiles"
        /// `vec2` the drawn gate's pointer (pass 0/1, chamber hue) (gate program).
        static let pointer: String = "u_pointer"
        /// `vec2[11]` per lit inner chamber (parent hue, shift δ) (lights program).
        static let tubes: String = "u_tubes"
        /// `vec2[11]` per targeted inner chamber (stored target 0 … 12, holds 0/1) (targets program).
        static let targets: String = "u_targets"
        /// `vec3` the drawn snapshot's counts (rooms, tubes, targets); a code at or past its count is non-emitting.
        static let counts: String = "u_counts"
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

    /// The part program classes 0 … 4 (`VaultProgram` vault, gate, lights, targets, clashes) in `CV_PROGRAM` order.
    static let partPrograms: [Int] = [VaultProgram.vault.rawValue, VaultProgram.gate.rawValue,
                                      VaultProgram.lights.rawValue, VaultProgram.targets.rawValue,
                                      VaultProgram.clashes.rawValue]

    /// The program class of the full-screen backdrop quad (`VaultProgram.backdrop`, 5).
    static let backdropProgram: Int = VaultProgram.backdrop.rawValue

    /// The draw order of the program classes (research D6): the backdrop first (depth writes off), then vault, gate
    /// 1 … n − 1, lights, targets and clashes (every part opaque and depth tested).
    static let programOrder: [Int] = [backdropProgram] + partPrograms

    /// The size of `u_rooms` and `u_roomLit`: the rules maximum of chambers, `VaultStateUniforms.maxRooms` (12).
    static let roomSlots: Int = VaultStateUniforms.maxRooms
    /// The size of `u_tiles`: one flag per hue of the wheel, `HueWheel.z12.steps` (12).
    static let tileSlots: Int = HueWheel.z12.steps
    /// The size of `u_tubes`: the rules maximum of lit inner chambers, `VaultStateUniforms.maxTubes` (11).
    static let tubeSlots: Int = VaultStateUniforms.maxTubes
    /// The size of `u_targets`: the rules maximum of targets, `VaultStateUniforms.maxTargets` (11).
    static let targetSlots: Int = VaultStateUniforms.maxTargets

    // MARK: Literals (one owner: `VaultShading`, `VaultPartCodes`)

    /// A `VaultShading` scalar as a GLSL float literal. Cost: O(1). Deterministic.
    private static func lit(_ value: Double) -> String {
        GLSLLiteral.float(value)
    }

    /// A `VaultShading` colour as a GLSL vec3 literal. Cost: O(1). Deterministic.
    private static func lit(_ value: SIMD3<Double>) -> String {
        GLSLLiteral.vec3(value)
    }

    /// The GLSL class number of `partClass` (`VaultPartClass.rawValue`) as source text. Cost: O(1).
    private static func cls(_ partClass: VaultPartClass) -> String {
        "\(partClass.rawValue)"
    }

    // MARK: Sources

    /// The fragment header: the float precision and the shared includes (`vc/lighting.glsl`, `vc/glass.glsl`,
    /// `vc/glassfilm.glsl`, `vc/hue.glsl`, `vc/wave.glsl`, `vc/radial.glsl`, `vc/code.glsl`, `vc/lamp.glsl`,
    /// `vc/fit.glsl`, `vc/color.glsl`). No version directive (the shared library writes it).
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
    #include "vc/fit.glsl"
    #include "vc/color.glsl"

    """

    /// The shared vertex stage `LitProgramUniforms.vertex`: `a_position` (location 0), `a_normal` (location 1) and
    /// `a_uv` (location 2) in world space; outputs `v_normal`, `v_toViewer`, `v_uv` and `v_world`.
    static let vertex: String = LitProgramUniforms.vertex

    /// The backdrop vertex stage `RadialBackdropFrame.vertexSource`: `a_position` (location 0) already in normalised
    /// device coordinates (the quad of `backdropMesh`); no varyings.
    static let backdropVertex: String = RadialBackdropFrame.vertexSource

    /// The look uniforms shared by every part program and the `cv_` shading functions: `vec3 cv_hue(float step)`,
    /// `float cv_poolWeight(float q)`, `vec3 cv_pool(vec3 h, float q)`, `float cv_tubeGain(float s)`,
    /// `vec3 cv_base(vec3 n, vec3 v)`, `vec3 cv_spec(vec3 n, vec3 v)`, the class terms `cv_floor`, `cv_tile`,
    /// `cv_pointer`, `cv_tube`, `cv_target`, `cv_warn`, `vec3 cv_shadeLinear(int cls, vec3 n, vec3 v, float hueStep,
    /// float q, float s)` (the linear colour of class `cls`, `VaultShading.linear` term by term; `hueStep` the integer
    /// hue of rooms, tiles, pointers and targets or the fractional tube step; `q` the pool distance; `s` the tube arc
    /// fraction; solved and beat from `u_solved` and `u_beat`), `vec3 cv_fitEncode(vec3 linear)` and `vec3 cv_shade(…)`
    /// with the arguments of `cv_shadeLinear` (the sRGB-encoded colour 0 … 1, `VaultShading.color`). Needs `header`
    /// before it. Cost: O(source length) to build. Deterministic.
    static var shadingFunction: String {
        let albedo: String = lit(VaultShading.albedo)
        let frosted: String = lit(VaultShading.frosted)
        let steel: String = lit(VaultShading.steel)
        let rim: String = "\(lit(VaultShading.rimPower)), \(lit(VaultShading.rimIntensity))"
        let cap: String = lit(VaultShading.cap)
        let metalCap: String = lit(VaultShading.metalCap)
        return """
        \(LitProgramUniforms.lightDeclarations)\
        uniform vec4 u_wheel;
        uniform vec4 u_glass;
        uniform vec4 u_pool;
        uniform vec4 u_core;
        uniform float u_dim;
        uniform vec4 u_film;
        uniform vec4 u_wave;
        uniform float u_beat;
        uniform float u_solved;
        // The linear colour of a wheel step, integer or fractional (`VaultShading.hue(step:)`).
        vec3 cv_hue(float hueStep) {
            return vc_hueWheel(hueStep, u_wheel.x, u_wheel.y, u_wheel.z, u_wheel.w);
        }
        // The pool weight w(q): the shared radial gradient from 1 to 0 (`VaultShading.poolWeight(q:look:)`).
        float cv_poolWeight(float q) {
            return vc_radialGradient(q, vec3(1.0), vec3(0.0), u_pool.y, u_pool.z).x;
        }
        // The hue-normalised pool (h ÷ Y(h)) · poolLevel · poolGlow · w(q) (`VaultShading.pool`).
        vec3 cv_pool(vec3 h, float q) {
            return h / max(vc_litLuminance(h), 1e-5) * u_pool.x * cv_poolWeight(q);
        }
        // The tube core tubeCore · g(s) at the drawn beat (`VaultShading.tubeGain(s:look:variety:beat:)`).
        float cv_tubeGain(float s) {
            return u_core.x * vc_travellingGain(1.0, u_wave.y, u_wave.x, u_wave.z, s, u_beat, u_wave.w);
        }
        // The shared lit base term (`LitShading.base`).
        vec3 cv_base(vec3 n, vec3 v) {
            return vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
        }
        // The shared specular term as a grey (`LitShading.specular`).
        vec3 cv_spec(vec3 n, vec3 v) {
            return vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
        }
        // A chamber's floor: lit glass with the film of q and the pool, or smoked glass when dark.
        vec3 cv_floor(bool lit, vec3 base, vec3 spec, vec3 n, vec3 v, float hueStep, float q) {
            vec3 h = cv_hue(hueStep);
            if (!lit) {
                return vc_capLuminance(h * \(albedo) * base + spec, \(metalCap));
            }
            float thickness = u_film.x + (u_film.y - u_film.x) * clamp(q, 0.0, 1.0);
            vec3 glass = vc_glassFilmFlat(vc_glassTint(\(frosted), h, u_glass.x), \(albedo), base, spec, n, v,
                \(rim), vec2(thickness, u_film.z), u_film.w);
            vec3 pool = cv_pool(h, q);
            if (u_solved > 0.5) {
                return vc_capLuminance(glass, \(lit(VaultShading.glassCap))) + u_pool.w * pool;
            }
            return vc_capLuminance(glass + pool, \(lit(VaultShading.floorCap)));
        }
        // A gate tile of hue step hueStep: clear hue glass at filmMax, or dark stained glass on the filter arc.
        vec3 cv_tile(bool onArc, vec3 base, vec3 spec, vec3 n, vec3 v, float hueStep) {
            vec3 h = cv_hue(hueStep);
            if (onArc) {
                return vc_capLuminance(h * u_glass.z * base + spec, \(metalCap));
            }
            vec3 glass = vc_glassFilmFlat(vc_glassTint(\(frosted), h, u_glass.y), \(albedo), base, spec, n, v,
                \(rim), vec2(u_film.y, u_film.z), u_film.w);
            return vc_capLuminance(glass, \(lit(VaultShading.tileCap)));
        }
        // A gate pointer: a soft lamp of the chamber's hue when light passes, lit steel when closed.
        vec3 cv_pointer(bool pass, vec3 base, vec3 spec, float hueStep) {
            if (pass) {
                return vc_capLuminance(vc_litLamp(cv_hue(hueStep), \(albedo), base, spec, u_core.w), \(cap));
            }
            return vc_capLuminance(\(steel) * \(albedo) * base + spec, \(metalCap));
        }
        // A light tube at wheel step hueStep with core gain (uncapped).
        vec3 cv_tube(vec3 base, vec3 spec, float hueStep, float gain) {
            return vc_litLamp(cv_hue(hueStep), \(lit(VaultShading.tubeAlbedo)), base, spec, gain);
        }
        // A target beacon: held hue (uncapped), dim hue (capped) or held dark (frosted, uncapped).
        vec3 cv_target(int cls, vec3 base, vec3 spec, float hueStep) {
            if (cls == \(cls(.starHeld))) {
                return vc_litLamp(\(frosted), \(albedo), base, spec, u_core.z);
            }
            vec3 h = cv_hue(hueStep);
            if (cls == \(cls(.beaconHeld))) {
                return vc_litLamp(h, \(albedo), base, spec, u_core.y);
            }
            return vc_capLuminance(vc_litLamp(h, \(albedo), base, spec, u_dim), \(cap));
        }
        // The warning lamp of a failing dark target and every clash bar (capped, never emitting).
        vec3 cv_warn(vec3 base, vec3 spec) {
            vec3 warn = vc_glassTint(\(steel), \(lit(VaultShading.red)), u_glass.w);
            return vc_capLuminance(vc_litLamp(warn, \(albedo), base, spec, u_dim), \(cap));
        }
        // The linear colour of class cls before the fit (`VaultShading.linear`, term by term).
        vec3 cv_shadeLinear(int cls, vec3 n, vec3 v, float hueStep, float q, float s) {
            vec3 base = cv_base(n, v);
            vec3 spec = cv_spec(n, v);
            if (cls == \(cls(.floorLit)) || cls == \(cls(.floorDark))) {
                return cv_floor(cls == \(cls(.floorLit)), base, spec, n, v, hueStep, q);
            }
            if (cls == \(cls(.tileOpen)) || cls == \(cls(.tileFilter))) {
                return cv_tile(cls == \(cls(.tileFilter)), base, spec, n, v, hueStep);
            }
            if (cls == \(cls(.pointerPass)) || cls == \(cls(.pointerClosed))) {
                return cv_pointer(cls == \(cls(.pointerPass)), base, spec, hueStep);
            }
            if (cls == \(cls(.tube))) {
                return cv_tube(base, spec, hueStep, cv_tubeGain(s));
            }
            if (cls == \(cls(.beaconHeld)) || cls == \(cls(.beaconDim)) || cls == \(cls(.starHeld))) {
                return cv_target(cls, base, spec, hueStep);
            }
            return cv_warn(base, spec);
        }
        // A linear colour fitted (the shared `vc_fitLuminance`, twin of `LitShading.fitted`) and sRGB-encoded.
        vec3 cv_fitEncode(vec3 linear) {
            return vc_srgbEncode(vc_fitLuminance(linear));
        }
        // The sRGB-encoded colour 0 … 1 (`VaultShading.color`).
        vec3 cv_shade(int cls, vec3 n, vec3 v, float hueStep, float q, float s) {
            return cv_fitEncode(cv_shadeLinear(cls, n, v, hueStep, q, s));
        }

        """
    }

    /// The backdrop uniforms and `vec3 cv_backdrop(float q)`: the palette's radial gradient at q, fitted and encoded
    /// (`VaultShading.backdrop(q:look:palette:)`). Needs `header` and `shadingFunction` before it. Cost: O(source
    /// length) to build. Deterministic.
    static let backdropFunction: String = """
    uniform vec3 u_inner;
    uniform vec3 u_outer;
    uniform vec2 u_radial;
    // The sRGB-encoded backdrop 0 … 1 at distance q (`VaultShading.backdrop(q:look:palette:)`).
    vec3 cv_backdrop(float q) {
        return cv_fitEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
    }

    """

    /// The `main` of each part program (after `header`, the define and `shadingFunction`): declares the per-draw
    /// state uniforms, decodes the class for `CV_PROGRAM` (see the file header) and writes `vec4(cv_fitEncode(…), 1)`
    /// (opaque). Cost: O(source length) to build. Deterministic.
    static var partMain: String {
        let scale: Int = VaultPartCodes.scale
        let lastRoom: Int = roomSlots - 1, lastTile: Int = tileSlots - 1
        let lastTube: Int = tubeSlots - 1, lastTarget: Int = targetSlots - 1
        // The dark target is the stored target that rounds to `ColorVaultsLevel.darkTarget` (12), exactly as the
        // twin's `Int(target.x.rounded())` reads it: [11.5, 12.5).
        let darkLow: String = lit(Double(ColorVaultsLevel.darkTarget) - 0.5)
        let darkHigh: String = lit(Double(ColorVaultsLevel.darkTarget) + 0.5)
        return """
        uniform vec4 u_rooms[\(roomSlots)];
        uniform float u_roomLit[\(roomSlots)];
        uniform float u_tiles[\(tileSlots)];
        uniform vec2 u_pointer;
        uniform vec2 u_tubes[\(tubeSlots)];
        uniform vec2 u_targets[\(targetSlots)];
        uniform vec3 u_counts;
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            int code = vc_vertexCode(v_uv.x, \(scale));
            vec3 linear;
        #if CV_PROGRAM == \(VaultProgram.vault.rawValue)
            int cls = \(cls(.floorDark));
            float hueStep = 0.0;
            float q = 0.0;
            if (code < int(u_counts.x + 0.5)) {
                int room = clamp(code, 0, \(lastRoom));
                vec4 centre = u_rooms[room];
                hueStep = centre.w;
                q = length(v_world.xz - centre.xy) / max(centre.z, 1e-6);
                if (u_roomLit[room] > 0.5) {
                    cls = \(cls(.floorLit));
                }
            }
            linear = cv_shadeLinear(cls, v_normal, v_toViewer, hueStep, q, 0.0);
        #elif CV_PROGRAM == \(VaultProgram.gate.rawValue)
            int cls;
            float hueStep;
            if (code == \(VaultPartCodes.pointerCode)) {
                cls = u_pointer.x > 0.5 ? \(cls(.pointerPass)) : \(cls(.pointerClosed));
                hueStep = u_pointer.y;
            } else {
                int tile = code <= \(lastTile) ? code : 0;
                cls = u_tiles[clamp(tile, 0, \(lastTile))] > 0.5 ? \(cls(.tileFilter)) : \(cls(.tileOpen));
                hueStep = float(tile);
            }
            linear = cv_shadeLinear(cls, v_normal, v_toViewer, hueStep, 0.0, 0.0);
        #elif CV_PROGRAM == \(VaultProgram.lights.rawValue)
            if (code < int(u_counts.y + 0.5)) {
                vec2 tube = u_tubes[clamp(code, 0, \(lastTube))];
                float s = v_uv.y;
                linear = cv_shadeLinear(\(cls(.tube)), v_normal, v_toViewer, tube.x + tube.y * s, 0.0, s);
            } else {
                linear = cv_shadeLinear(\(cls(.warn)), v_normal, v_toViewer, 0.0, 0.0, 0.0);
            }
        #elif CV_PROGRAM == \(VaultProgram.targets.rawValue)
            int cls = \(cls(.beaconDim));
            float hueStep = 0.0;
            if (code < int(u_counts.z + 0.5)) {
                vec2 target = u_targets[clamp(code, 0, \(lastTarget))];
                bool holds = target.y > 0.5;
                if (target.x >= \(darkLow) && target.x < \(darkHigh)) {
                    cls = holds ? \(cls(.starHeld)) : \(cls(.warn));
                } else {
                    cls = holds ? \(cls(.beaconHeld)) : \(cls(.beaconDim));
                    hueStep = target.x;
                }
            }
            linear = cv_shadeLinear(cls, v_normal, v_toViewer, hueStep, 0.0, 0.0);
        #else
            linear = cv_shadeLinear(\(cls(.warn)), v_normal, v_toViewer, 0.0, 0.0, 0.0);
        #endif
            color = vec4(cv_fitEncode(linear), 1.0);
        }

        """
    }

    /// The fragment of part program class `program` (0 … 4): `header`, `#define CV_PROGRAM <program>`,
    /// `shadingFunction` and `partMain`. Cost: O(source length). Deterministic.
    private static func partFragment(_ program: Int) -> String {
        header + "#define CV_PROGRAM \(program)\n" + shadingFunction + partMain
    }

    /// The backdrop fragment program: `header`, `shadingFunction`, `backdropFunction` and the shared
    /// `RadialBackdropFrame` `main` that writes `vec4(cv_backdrop(q), 1)` with q = `vc_radialBackdropQ(gl_FragCoord.xy,
    /// u_centre, u_halfDiagonal)`. Cost: O(source length). Deterministic.
    static var backdropFragment: String {
        RadialBackdropFrame.fragmentSource(prefix: header + shadingFunction + backdropFunction,
                                           colour: "cv_backdrop(q)")
    }

    /// The fragment source of `program` (unexpanded): the part fragment for vault … clashes, the backdrop fragment
    /// for `.backdrop`. Cost: O(source length). Deterministic.
    static func fragment(program: VaultProgram) -> String {
        program == .backdrop ? backdropFragment : partFragment(program.rawValue)
    }

    /// The shader-library name of `program`'s fragment, "color-vaults-<program>.frag" (diagnostics only). Cost: O(1).
    static func fragmentName(program: VaultProgram) -> String {
        "color-vaults-\(program).frag"
    }

    /// The shader-library name of the shared part vertex stage (diagnostics only).
    static let vertexName: String = "color-vaults-lit.vert"
    /// The shader-library name of the backdrop vertex stage (diagnostics only).
    static let backdropVertexName: String = "color-vaults-backdrop.vert"
    /// The shader-library name of an unknown program class's fragment (diagnostics only).
    static let unknownFragmentName: String = "color-vaults-unknown.frag"

    /// The backdrop quad in normalised device coordinates: the shared `Mesh.screenQuad`. Cost: O(1). Deterministic.
    static let backdropMesh: Mesh = Mesh.screenQuad

    /// `source` with its `#include "vc/…"` lines resolved against `ShaderBundle.visualCoreIncludes` (the parity
    /// tests' own programs). The expanded text has no includes left, so a second expansion is a no-op.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expanded(_ source: String, named name: String) throws -> String {
        try LitProgramSource.expandIncludes(source, named: name)
    }

    /// The six programs (five part classes and the backdrop), expanded once by the shared `LitProgramSource.table`
    /// (research D6). Cost: one expansion per program, once per process. Deterministic.
    static let table: [Int: LitProgramSource] = LitProgramSource.table(
        programs: partPrograms, vertex: vertex, vertexName: vertexName,
        fragment: { (program: Int) -> String in partFragment(program) },
        fragmentName: { (program: Int) -> String in
            VaultProgram(rawValue: program).map { fragmentName(program: $0) } ?? unknownFragmentName
        },
        backdrop: LitBackdropProgram(program: backdropProgram, vertex: backdropVertex, vertexName: backdropVertexName,
                                     fragment: backdropFragment, fragmentName: fragmentName(program: .backdrop)))

    /// The program of class `classIndex` for `LitPartDrawing`: the part vertex stage and the pre-expanded fragment for
    /// 0 … 4, the backdrop stages for 5. When an expansion failed the unexpanded fragment is returned, so the renderer
    /// build throws and the drawing falls back (fail closed); an index outside 0 … 5 gives the shared `#error`
    /// fragment naming "Color Vaults" (fail closed). Cost: O(1) after the first use. Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        let name: String = VaultProgram(rawValue: classIndex).map { fragmentName(program: $0) } ?? unknownFragmentName
        return LitProgramSource.lookup(table, classIndex: classIndex, game: "Color Vaults", vertex: vertex,
                                       vertexName: vertexName, fragmentName: name)
    }

    // MARK: Uniform values (pure)

    /// `u_rooms` as floats: the states' rooms (x, z, radius, hue) flattened and padded with 0 to 4 · 12 = 48 by the
    /// shared `UniformArrayPadding.padded` (non-finite values 0). Cost: O(48). Deterministic.
    static func roomFloats(_ states: VaultStateUniforms) -> [Float] {
        var flat: [Float] = []
        flat.reserveCapacity(states.rooms.count * 4)
        for room in states.rooms { flat.append(contentsOf: [room.x, room.y, room.z, room.w]) }
        return UniformArrayPadding.padded(flat, count: 4 * roomSlots)
    }

    /// `u_tubes` as floats: the states' tubes (parent hue, shift δ) flattened and padded to 2 · 11 = 22.
    /// Cost: O(22). Deterministic.
    static func tubeFloats(_ states: VaultStateUniforms) -> [Float] {
        pairs(states.tubes, slots: tubeSlots)
    }

    /// `u_targets` as floats: the states' targets (stored target, holds) flattened and padded to 2 · 11 = 22.
    /// Cost: O(22). Deterministic.
    static func targetFloats(_ states: VaultStateUniforms) -> [Float] {
        pairs(states.targets, slots: targetSlots)
    }

    /// `values` flattened (x, y per element) and padded with 0 to 2 · `slots` floats. Cost: O(slots).
    private static func pairs(_ values: [SIMD2<Float>], slots: Int) -> [Float] {
        var flat: [Float] = []
        flat.reserveCapacity(values.count * 2)
        for value in values { flat.append(contentsOf: [value.x, value.y]) }
        return UniformArrayPadding.padded(flat, count: 2 * slots)
    }

    /// `u_tiles` of the gate of chamber `gate`: its 12 filter flags padded with 0; all 0 (open glass, non-emitting)
    /// for a gate the states do not hold. Cost: O(12). Deterministic.
    static func tileFloats(_ states: VaultStateUniforms, gate: Int) -> [Float] {
        let flags: [Float] = gate >= 0 && gate < states.tiles.count ? states.tiles[gate] : []
        return UniformArrayPadding.padded(flags, count: tileSlots)
    }

    /// `u_pointer` of the gate of chamber `gate`: (pass 0/1, hue); (0, 0) (closed steel) for a gate the states do not
    /// hold or a non-finite entry. Cost: O(1). Deterministic.
    static func pointer(_ states: VaultStateUniforms, gate: Int) -> SIMD2<Float> {
        guard gate >= 0, gate < states.pointers.count else { return SIMD2<Float>(0, 0) }
        let value: SIMD2<Float> = states.pointers[gate]
        guard value.x.isFinite, value.y.isFinite else { return SIMD2<Float>(0, 0) }
        return value
    }

    /// `u_counts`: (rooms, tubes, targets) of `states`, each clamped at 0; the entry of `uncoded`'s kind written 0
    /// (vault rooms, lights tubes, targets targets; a gate or clashes kind changes nothing), so an uncoded part never
    /// borrows chamber 0's, tube 0's or target 0's state (plan §Fail-closed). Cost: O(1). Deterministic.
    static func counts(_ states: VaultStateUniforms, uncoded: VaultPartKind? = nil) -> SIMD3<Float> {
        let rooms: Int = uncoded == .vault ? 0 : max(states.roomCount, 0)
        let tubes: Int = uncoded == .lights ? 0 : max(states.tubeCount, 0)
        let targets: Int = uncoded == .targets ? 0 : max(states.targetCount, 0)
        return SIMD3<Float>(Float(rooms), Float(tubes), Float(targets))
    }

    /// The glass uniform `u_glass`: (floorTint, tileTint, filterAlbedo, warnTint). Cost: O(1). Deterministic.
    static func glass(_ look: VaultLook) -> SIMD4<Float> {
        SIMD4<Float>(Float(look.floorTint), Float(look.tileTint), Float(look.filterAlbedo), Float(look.warnTint))
    }

    /// The pool uniform `u_pool`: (poolLevel · poolGlow, poolRadius, poolFalloff, solvedGain), the product formed in
    /// Double as the twin forms it (`VaultLook.poolLevel(variety:)`). Cost: O(1). Deterministic.
    static func pool(_ look: VaultLook, variety: VaultVariety) -> SIMD4<Float> {
        SIMD4<Float>(Float(look.poolLevel(variety: variety)), Float(look.poolRadius), Float(look.poolFalloff),
                     Float(look.solvedGain))
    }

    /// The core uniform `u_core`: (tubeCore, beaconCore, starCore, pointerCore). Cost: O(1). Deterministic.
    static func core(_ look: VaultLook) -> SIMD4<Float> {
        SIMD4<Float>(Float(look.tubeCore), Float(look.beaconCore), Float(look.starCore), Float(look.pointerCore))
    }

    /// The film uniform `u_film`: (filmMin, filmMax, filmIndex, filmShare · glassSheen capped at 1,
    /// `VaultLook.filmShare(variety:)`). Cost: O(1). Deterministic.
    static func film(_ look: VaultLook, variety: VaultVariety) -> SIMD4<Float> {
        SIMD4<Float>(Float(look.filmMin), Float(look.filmMax), Float(look.filmIndex),
                     Float(look.filmShare(variety: variety)))
    }

    /// The wave uniform `u_wave`: (pulseLength · tubePulse (`VaultLook.pulseLength(variety:)`), pulseAmplitude,
    /// rhythmAmplitude, beatPeriod). Cost: O(1). Deterministic.
    static func wave(_ look: VaultLook, variety: VaultVariety) -> SIMD4<Float> {
        SIMD4<Float>(Float(look.pulseLength(variety: variety)), Float(look.pulseAmplitude),
                     Float(look.rhythmAmplitude), Float(look.beatPeriod))
    }

    /// The drawn beat: `beat` reduced into 0 … beatPeriod − 1 by the shared `TravellingWave.reducedBeat` (so the GPU
    /// phase stays small and exact). Cost: O(1). Deterministic.
    static func reducedBeat(_ beat: Int, look: VaultLook) -> Int {
        TravellingWave.reducedBeat(beat, period: look.beatPeriod)
    }

    // MARK: Uniform upload (main actor: `ShaderProgram` is @MainActor)

    /// Writes the look uniforms of `look` in `variety` into the bound `program` (call after `use()`): the `LitLight`
    /// terms, `u_wheel` (`HueWheel.z12.uniforms`), `u_glass`, `u_pool`, `u_core`, `u_dim`, `u_film` and `u_wave`,
    /// each as Float. The `VaultShading` constants are part of the source. A uniform the compiler removed from this
    /// program is skipped. Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: VaultLook, variety: VaultVariety) {
        LitProgramUniforms.setLight(program, look.light)
        program.setIfPresent(Uniform.wheel, HueWheel.z12.uniforms)
        program.setIfPresent(Uniform.glass, glass(look))
        program.setIfPresent(Uniform.pool, pool(look, variety: variety))
        program.setIfPresent(Uniform.core, core(look))
        program.setIfPresent(Uniform.dim, look.dimLevel)
        program.setIfPresent(Uniform.film, film(look, variety: variety))
        program.setIfPresent(Uniform.wave, wave(look, variety: variety))
    }

    /// Writes the state uniforms of `states` for a part of `kind` (research D2): `u_solved` and `u_counts` on every
    /// part; the vault `u_rooms` (48 floats) and `u_roomLit` (12); a gate of chamber `gate` its `u_tiles` (12) and
    /// `u_pointer`; the lights `u_tubes` (22 floats); the targets `u_targets` (22 floats); the clashes nothing more.
    /// Arrays are padded by the shared `UniformArrayPadding.padded` and written by the shared `ShaderProgram`
    /// array setters (`floats:`, `vec2Floats:`, `vec4Floats:`). Cost: O(48) at most.
    @MainActor
    static func setStates(_ program: ShaderProgram, states: VaultStateUniforms, kind: VaultPartKind,
                          gate: Int) {
        program.setIfPresent(Uniform.solved, Float(states.solved ? 1 : 0))
        program.setIfPresent(Uniform.counts, counts(states))
        switch kind {
        case .vault:
            program.setIfPresent(Uniform.rooms, vec4Floats: roomFloats(states))
            program.setIfPresent(Uniform.roomLit, floats: UniformArrayPadding.padded(states.roomLit,
                                                                                     count: roomSlots))
        case .gate:
            program.setIfPresent(Uniform.tiles, floats: tileFloats(states, gate: gate))
            program.setIfPresent(Uniform.pointer, pointer(states, gate: gate))
        case .lights:
            program.setIfPresent(Uniform.tubes, vec2Floats: tubeFloats(states))
        case .targets:
            program.setIfPresent(Uniform.targets, vec2Floats: targetFloats(states))
        case .clashes:
            break
        }
    }

    /// Writes `u_counts` with the entry of `uncoded`'s kind 0 (`counts(_:uncoded:)`): called after `setStates` for a
    /// part drawn with `VertexCode.uncoded`, so every vertex takes the non-emitting case. Cost: O(1).
    @MainActor
    static func setCounts(_ program: ShaderProgram, states: VaultStateUniforms, uncoded: VaultPartKind) {
        program.setIfPresent(Uniform.counts, counts(states, uncoded: uncoded))
    }

    /// Writes `u_beat`: `beat` reduced into 0 … `look.beatPeriod` − 1 (`reducedBeat(_:look:)`); the caller passes 0
    /// under Reduce Motion. Cost: O(1).
    @MainActor
    static func setBeat(_ program: ShaderProgram, beat: Int, look: VaultLook) {
        program.setIfPresent(Uniform.beat, Float(reducedBeat(beat, look: look)))
    }

    /// Writes the backdrop program's uniforms: the palette's gradient (`VaultLook.backdrop(_:)` through the shared
    /// `RadialBackdropFrame.setGradient`), `u_centre` (pixels) and `u_halfDiagonal` (pixels). Cost: O(1).
    @MainActor
    static func setBackdrop(_ program: ShaderProgram, look: VaultLook, palette: VaultPalette, centre: SIMD2<Float>,
                            halfDiagonal: Float) {
        RadialBackdropFrame.setGradient(program, look.backdrop(palette), inner: Uniform.backdropInner,
                                        outer: Uniform.backdropOuter, shape: Uniform.backdropShape)
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
    }
}
#endif
