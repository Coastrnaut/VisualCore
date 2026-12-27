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
// Highlight — feature R03-G16-06 T-R03G1606-031 (agent F) (US3; research D6; data-model.md §VaultShading highlight,
// §Highlight coverage; contracts/interaction.md §ColorVaultsExperience (iOS)): three more program classes draw a
// selected part: `vaultHighlightProgram` 6, `gateHighlightProgram` 7 and `targetsHighlightProgram` 8, the vault, gate
// and targets sources with `#define CV_HIGHLIGHT` after their `CV_PROGRAM` 0, 1, 3. Only these three carry the
// highlight text (`highlightFunction` and the gate of `partMain(highlight:)`): the includes `vc/highlight.glsl` and
// `vc/saturate.glsl`, the uniforms `u_highlight`, `u_highlightCode` and `u_highlightCodeHigh` (`HighlightUniforms`)
// and the overloads of `cv_shadeLinear` and `cv_shade` with a last argument `highlight`, which mirror
// `VaultShading.linear(…, highlight:)` operation for operation: with s = min(highlight, 1) > 0 and role =
// `VaultShading.highlightRole`,
// - a capped class: capLuminance(capLuminance(colour, class cap) + role · s, raised cap), the raised cap
//   `SelectionHighlight.raisedCap` (max(cap, 0.40)); the class cap comes first, so no film shows through the raise;
// - floorLit when solved: saturatedIfWhite(capLuminance(capLuminance(glass, glassCap) + role · s, raised cap) +
//   solvedGain · P, role);
// - an uncapped class (tube, beaconHeld, starHeld): saturatedIfWhite(colour + role · s, role);
// - highlight ≤ 0: the function without the argument.
// A fragment's strength is `vc_highlightCoveredRange(u_highlight, u_highlightCode, u_highlightCodeHigh, code)` with
// code its decoded part code (÷ 16); an uncovered fragment keeps the base colour. The base sources 0 … 5 keep their
// R03-G16-05 text byte for byte. Uniform vectors: three more than the base program (vault 44, gate 32, targets 31).
//
// Hue marks — feature R03-G16-07 T-R03G1607-020 (agent C) (US4; FR-R03G1607-008; plan §The marks; research D4, D5;
// contracts/experience.md §Shader surface): four more program classes draw the vault and targets parts with marks on:
// `vaultClueProgram` 9 and `targetsClueProgram` 10 (`CV_PROGRAM` 0 and 3 with `CV_CLUE`), and
// `vaultClueHighlightProgram` 11 and `targetsClueHighlightProgram` 12 for a selected part (also `CV_HIGHLIGHT`). "Marks
// on" is the choice of class: the cell share, antialias and darkening are source constants written from
// `VaultClueSet`, so the vault classes gain no uniform. Only these four carry `clueFunction` (the include
// `vc/hueclue.glsl`, which brings `vc/clue3d.glsl`; `u_targetRooms` for `CV_PROGRAM` 3; `cv_cluePoint`, `cv_hueMark`,
// `cv_starMark`) and the `mark` lines of `partMain(highlight:clue:)`. A lit floor takes the mark of its shown hue
// around (x, 0, z) of its room (a floor has no stored height), a hue beacon the mark of its wanted hue and a star
// beacon a star, solid while it holds and crosshatched while its room leaks, around `u_targetRooms`. The linear colour,
// after the class cap and the highlight, is multiplied by 1 − 0.45 · mark, then fitted and encoded. A dark floor and a
// code at or past its count (so also an uncoded part) keep mark 0. The CPU twin is `VaultShading.color(…,
// clueCoverage:)`. The sources of the classes 0 … 8 keep their R03-G16-06 text byte for byte. Uniform vectors by the
// planning model: 41, 39, 44 and 42 for the classes 9 … 12, limit 44.
//
// Celebration — T-R03G1607-026 (US5; FR-R03G1607-010; research D7): `setCelebration(_:look:variety:factor:)` writes
// `u_pool` and `u_core` again with solvedGain, beaconCore and starCore times the factor; no uniform is added.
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
        /// `vec4[11]` per targeted inner chamber (x, beacon centre y, z, radius) of its room (targets clue programs 10
        /// and 12 only, R03-G16-07).
        static let targetRooms: String = "u_targetRooms"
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

    /// Program class of the vault part with a highlighted room (R03-G16-06: `CV_PROGRAM` 0 with `CV_HIGHLIGHT`; the
    /// room's floor by its code c).
    static let vaultHighlightProgram: Int = 6
    /// Program class of a highlighted gate part (`CV_PROGRAM` 1 with `CV_HIGHLIGHT`; codes 0 … 12, every tile and the
    /// pointer).
    static let gateHighlightProgram: Int = 7
    /// Program class of the targets part with a highlighted beacon (`CV_PROGRAM` 3 with `CV_HIGHLIGHT`; one beacon by
    /// its code t).
    static let targetsHighlightProgram: Int = 8

    /// The highlight variant classes 6, 7, 8 of the unmarked programs (R03-G16-06); the marked ones, 11 and 12, are in
    /// `cluePrograms`.
    static let highlightPrograms: [Int] = [vaultHighlightProgram, gateHighlightProgram, targetsHighlightProgram]

    /// Program class of the vault part with hue marks (R03-G16-07: `CV_PROGRAM` 0 with `CV_CLUE`).
    static let vaultClueProgram: Int = 9
    /// Program class of the targets part with hue and star marks (`CV_PROGRAM` 3 with `CV_CLUE`).
    static let targetsClueProgram: Int = 10
    /// Program class of the marked vault part with a highlighted room (`CV_PROGRAM` 0 with `CV_CLUE` and
    /// `CV_HIGHLIGHT`).
    static let vaultClueHighlightProgram: Int = 11
    /// Program class of the marked targets part with a highlighted beacon (`CV_PROGRAM` 3 with `CV_CLUE` and
    /// `CV_HIGHLIGHT`).
    static let targetsClueHighlightProgram: Int = 12

    /// The clue classes 9 … 12 (R03-G16-07).
    static let cluePrograms: [Int] = [vaultClueProgram, targetsClueProgram, vaultClueHighlightProgram,
                                      targetsClueHighlightProgram]

    /// The draw order of the program classes (research D6): the backdrop first (depth writes off), then vault, gate
    /// 1 … n − 1, lights, targets and clashes (every part opaque and depth tested), then the highlight variants
    /// (R03-G16-06; a variant draws only a selected part, so with nothing selected they draw nothing). A clue class
    /// (R03-G16-07) follows the class it replaces, so marks never change the order of the parts:
    /// 5, 0, 9, 1, 2, 3, 10, 4, 6, 11, 7, 8, 12.
    static let programOrder: [Int] = [
        backdropProgram, VaultProgram.vault.rawValue, vaultClueProgram, VaultProgram.gate.rawValue,
        VaultProgram.lights.rawValue, VaultProgram.targets.rawValue, targetsClueProgram,
        VaultProgram.clashes.rawValue, vaultHighlightProgram, vaultClueHighlightProgram, gateHighlightProgram,
        targetsHighlightProgram, targetsClueHighlightProgram,
    ]

    /// The clue class that draws program class `program` with marks (R03-G16-07): vault 0 → 9, targets 3 → 10, their
    /// highlight variants 6 → 11 and 8 → 12; nil for every other class, which carries no mark. Cost: O(1).
    /// Deterministic.
    static func clueVariant(of program: Int) -> Int? {
        switch program {
        case VaultProgram.vault.rawValue: return vaultClueProgram
        case VaultProgram.targets.rawValue: return targetsClueProgram
        case vaultHighlightProgram: return vaultClueHighlightProgram
        case targetsHighlightProgram: return targetsClueHighlightProgram
        default: return nil
        }
    }

    /// Whether class `program` defines `CV_CLUE` (9 … 12). Cost: O(1). Deterministic.
    static func isClueVariant(_ program: Int) -> Bool {
        cluePrograms.contains(program)
    }

    /// The highlight variant of program class `program` (R03-G16-06): vault 0 → 6, gate 1 → 7, targets 3 → 8, and of
    /// the clue classes (R03-G16-07) 9 → 11, 10 → 12; nil for every other class, which has none. Cost: O(1).
    /// Deterministic.
    static func highlightVariant(of program: Int) -> Int? {
        switch program {
        case VaultProgram.vault.rawValue: return vaultHighlightProgram
        case VaultProgram.gate.rawValue: return gateHighlightProgram
        case VaultProgram.targets.rawValue: return targetsHighlightProgram
        case vaultClueProgram: return vaultClueHighlightProgram
        case targetsClueProgram: return targetsClueHighlightProgram
        default: return nil
        }
    }

    /// The `CV_PROGRAM` of class `program`: a highlight variant shades as its base class (6 → 0, 7 → 1, 8 → 3), and so
    /// does a clue class (R03-G16-07: 9, 11 → 0 and 10, 12 → 3); every other class as itself. Cost: O(1).
    /// Deterministic.
    static func baseProgram(of program: Int) -> Int {
        switch program {
        case vaultHighlightProgram, vaultClueProgram, vaultClueHighlightProgram: return VaultProgram.vault.rawValue
        case gateHighlightProgram: return VaultProgram.gate.rawValue
        case targetsHighlightProgram, targetsClueProgram, targetsClueHighlightProgram:
            return VaultProgram.targets.rawValue
        default: return program
        }
    }

    /// Whether class `program` defines `CV_HIGHLIGHT` (6, 7, 8 and, since R03-G16-07, 11, 12). Cost: O(1).
    /// Deterministic.
    static func isHighlightVariant(_ program: Int) -> Bool {
        highlightPrograms.contains(program) || program == vaultClueHighlightProgram
            || program == targetsClueHighlightProgram
    }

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
    /// `vc/level.glsl`, `vc/fit.glsl`, `vc/color.glsl`). No version directive (the shared library writes it).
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
            return vc_litLevelled(h, u_pool.x) * cv_poolWeight(q);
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

    /// `SelectionHighlight.raisedCap` of `cap` (max(cap, 0.40)) as a GLSL float literal, the cap of a highlighted class
    /// (R03-G16-06). Cost: O(1). Deterministic.
    private static func raised(_ cap: Double) -> String {
        lit(SelectionHighlight<Int>.raisedCap(cap))
    }

    /// The highlight shading of the variants 6 … 8 (R03-G16-06; after `shadingFunction`): the includes
    /// `vc/highlight.glsl` and `vc/saturate.glsl`, the three `HighlightUniforms` declarations,
    /// `vec3 cv_highlightRole(int cls, float hueStep)` (`VaultShading.highlightRole`), `float cv_raisedCap(int cls)`,
    /// `vec3 cv_solvedGlass(vec3 n, vec3 v, float hueStep, float q)` (a solved lit floor's capped glass without its
    /// pool, the glass of `cv_floor`), `vec3 cv_shadeLinear(…, float s, float highlight)` (`VaultShading.linear(…,
    /// highlight:)`, operation for operation; highlight ≤ 0 is the function without it) and `vec3 cv_shade(…, float s,
    /// float highlight)` (`VaultShading.color(…, highlight:)`). Cost: O(source length) to build. Deterministic.
    static var highlightFunction: String {
        let steel: String = lit(VaultShading.steel)
        let frosted: String = lit(VaultShading.frosted)
        let rim: String = "\(lit(VaultShading.rimPower)), \(lit(VaultShading.rimIntensity))"
        return """
        #include "vc/highlight.glsl"
        #include "vc/saturate.glsl"
        uniform float \(HighlightUniforms.strength);
        uniform float \(HighlightUniforms.code);
        uniform float \(HighlightUniforms.codeHigh);
        // The role colour a highlight adds to class cls (`VaultShading.highlightRole`).
        vec3 cv_highlightRole(int cls, float hueStep) {
            if (cls == \(cls(.pointerClosed))) {
                return \(steel);
            }
            if (cls == \(cls(.starHeld))) {
                return \(frosted);
            }
            if (cls == \(cls(.warn))) {
                return vc_glassTint(\(steel), \(lit(VaultShading.red)), u_glass.w);
            }
            return cv_hue(hueStep);
        }
        // The raised cap of a capped class (`SelectionHighlight.raisedCap` of its own cap).
        float cv_raisedCap(int cls) {
            if (cls == \(cls(.floorLit))) {
                return \(raised(VaultShading.floorCap));
            }
            if (cls == \(cls(.tileOpen))) {
                return \(raised(VaultShading.tileCap));
            }
            if (cls == \(cls(.floorDark)) || cls == \(cls(.tileFilter)) || cls == \(cls(.pointerClosed))) {
                return \(raised(VaultShading.metalCap));
            }
            return \(raised(VaultShading.cap));
        }
        // The capped glass of a solved lit floor, without its pool (the glass of `cv_floor`).
        vec3 cv_solvedGlass(vec3 n, vec3 v, float hueStep, float q) {
            float thickness = u_film.x + (u_film.y - u_film.x) * clamp(q, 0.0, 1.0);
            vec3 glass = vc_glassFilmFlat(vc_glassTint(\(frosted), cv_hue(hueStep), u_glass.x),
                \(lit(VaultShading.albedo)), cv_base(n, v), cv_spec(n, v), n, v,
                \(rim), vec2(thickness, u_film.z), u_film.w);
            return vc_capLuminance(glass, \(lit(VaultShading.glassCap)));
        }
        // The linear colour of class cls with highlight strength highlight (`VaultShading.linear(…, highlight:)`).
        vec3 cv_shadeLinear(int cls, vec3 n, vec3 v, float hueStep, float q, float s, float highlight) {
            if (!(highlight > 0.0)) {
                return cv_shadeLinear(cls, n, v, hueStep, q, s);
            }
            vec3 role = cv_highlightRole(cls, hueStep);
            vec3 added = role * min(highlight, 1.0);
            if (cls == \(cls(.tube)) || cls == \(cls(.beaconHeld)) || cls == \(cls(.starHeld))) {
                return vc_saturatedIfWhite(cv_shadeLinear(cls, n, v, hueStep, q, s) + added, role);
            }
            if (cls == \(cls(.floorLit)) && u_solved > 0.5) {
                vec3 capped = vc_capLuminance(cv_solvedGlass(n, v, hueStep, q) + added,
                    \(raised(VaultShading.glassCap)));
                return vc_saturatedIfWhite(capped + u_pool.w * cv_pool(cv_hue(hueStep), q), role);
            }
            return vc_capLuminance(cv_shadeLinear(cls, n, v, hueStep, q, s) + added, cv_raisedCap(cls));
        }
        // The sRGB-encoded colour with highlight strength highlight (`VaultShading.color(…, highlight:)`).
        vec3 cv_shade(int cls, vec3 n, vec3 v, float hueStep, float q, float s, float highlight) {
            return cv_fitEncode(cv_shadeLinear(cls, n, v, hueStep, q, s, highlight));
        }

        """
    }

    /// The mark functions of the clue classes 9 … 12 (R03-G16-07; after `shadingFunction` and, for 11 and 12,
    /// `highlightFunction`): the include `vc/hueclue.glsl` (which includes `vc/clue3d.glsl`), `u_targetRooms` for the
    /// targets program, `vec3 cv_cluePoint(vec3 world, vec3 centre, float cell)` (`VaultClueSet.cluePoint`), and the
    /// coverages 0 … 1 `float cv_hueMark(vec3 world, vec3 n, vec3 centre, float radius, float hueStep)` and
    /// `float cv_starMark(vec3 world, vec3 n, vec3 centre, float radius, bool leaks)`
    /// (`VaultShading.clueCoverage(_:position:normal:centre:radius:)`). A radius of 0 gives cell 0 and coverage 0. The
    /// cell share, the antialias and the star's shape and patterns come from `VaultClueSet`. Cost: O(source length) to
    /// build. Deterministic.
    static var clueFunction: String {
        let share: String = lit(VaultClueSet.cellShare)
        let antialias: String = lit(VaultClueSet.antialias)
        let dark: SurfaceClueMark = VaultClueSet.mark(.starDark)
        let leaking: SurfaceClueMark = VaultClueSet.mark(.starLeaks)
        return """
        #include "vc/hueclue.glsl"
        #if CV_PROGRAM == \(VaultProgram.targets.rawValue)
        uniform vec4 \(Uniform.targetRooms)[\(targetSlots)];
        #endif
        // The room-relative clue point: the room's centre is the middle of a cell and shapes point to -z
        // (`VaultClueSet.cluePoint`).
        vec3 cv_cluePoint(vec3 world, vec3 centre, float cell) {
            return vec3(world.x - centre.x, world.y - centre.y, centre.z - world.z) + vec3(0.5 * cell);
        }
        // Coverage of the mark of hueStep in the room of the given centre and radius.
        float cv_hueMark(vec3 world, vec3 n, vec3 centre, float radius, float hueStep) {
            float cell = \(share) * radius;
            return vc_hueClueSurface(cv_cluePoint(world, centre, cell), n, cell, hueStep, \(antialias));
        }
        // Coverage of a star mark: crosshatched while the room leaks light, else solid.
        float cv_starMark(vec3 world, vec3 n, vec3 centre, float radius, bool leaks) {
            float cell = \(share) * radius;
            return vc_clueSurface(cv_cluePoint(world, centre, cell), n, cell, \(dark.shape.rawValue),
                leaks ? \(leaking.pattern.rawValue) : \(dark.pattern.rawValue), \(antialias));
        }

        """
    }

    /// The `main` of each part program (after `header`, the defines, `shadingFunction` and, for a variant,
    /// `highlightFunction` and `clueFunction`): declares the per-draw state uniforms, decodes the class for
    /// `CV_PROGRAM` (see the file header) and writes `vec4(cv_fitEncode(…), 1)` (opaque). With `highlight` (the classes
    /// 6 … 8, R03-G16-06, and 11, 12) a covered fragment is shaded with its highlight strength before that write; with
    /// `clue` (the classes 9 … 12, R03-G16-07) the decoding also finds the coverage `mark` of a lit floor or a counted
    /// target, and the colour is darkened by it last. Without both the text is the R03-G16-05 `main` byte for byte,
    /// with `highlight` alone the R03-G16-06 one. Cost: O(source length) to build. Deterministic.
    static func partMain(highlight: Bool, clue: Bool = false) -> String {
        partMainDecode(clue: clue) + (highlight ? highlightGate : "") + (clue ? clueDarkening : "") + partMainWrite
    }

    /// The darkening of the clue classes (R03-G16-07, after the highlight and before the write): the linear colour
    /// times 1 − `VaultClueSet.darkening` · mark, the twin's last factor before the fit. Cost: O(1). Deterministic.
    private static var clueDarkening: String {
        "    linear *= 1.0 - \(lit(VaultClueSet.darkening)) * mark;\n"
    }

    /// The highlight gate of the variants (R03-G16-06, between decoding and write): the covered strength of the
    /// fragment's part code and, when it is above 0, the highlighted colour of the decoded class. Cost: O(source
    /// length) to build. Deterministic.
    private static var highlightGate: String {
        """
            float covered = vc_highlightCoveredRange(\(HighlightUniforms.strength), \(HighlightUniforms.code),
                \(HighlightUniforms.codeHigh), code);
            if (covered > 0.0) {
        #if CV_PROGRAM == \(VaultProgram.vault.rawValue)
                linear = cv_shadeLinear(cls, v_normal, v_toViewer, hueStep, q, 0.0, covered);
        #else
                linear = cv_shadeLinear(cls, v_normal, v_toViewer, hueStep, 0.0, 0.0, covered);
        #endif
            }

        """
    }

    /// The last piece of `partMain(highlight:clue:)`: the opaque write and the closing brace.
    private static let partMainWrite: String = """
            color = vec4(cv_fitEncode(linear), 1.0);
        }

        """

    /// The first piece of `partMain(highlight:clue:)`: the state uniforms, the inputs, the output and the decoding into
    /// `linear` (with the locals `code`, `cls` and `hueStep` of the vault, gate and targets programs and the vault's
    /// `q`, which `highlightGate` reads). With `clue` (R03-G16-07) also the local `mark`, 0 but for a lit floor (its
    /// shown hue) and a counted target (its hue, or the star, crosshatched while it does not hold), which
    /// `clueDarkening` reads; without it the text is unchanged. Cost: O(source length) to build. Deterministic.
    private static func partMainDecode(clue: Bool) -> String {
        let scale: Int = VaultPartCodes.scale
        let lastRoom: Int = roomSlots - 1, lastTile: Int = tileSlots - 1
        let lastTube: Int = tubeSlots - 1, lastTarget: Int = targetSlots - 1
        // The dark target is the stored target that rounds to `ColorVaultsLevel.darkTarget` (12), exactly as the
        // twin's `Int(target.x.rounded())` reads it: [11.5, 12.5).
        let darkLow: String = lit(Double(ColorVaultsLevel.darkTarget) - 0.5)
        let darkHigh: String = lit(Double(ColorVaultsLevel.darkTarget) + 0.5)
        // The mark lines (R03-G16-07), each empty without `clue`; each starts with its own line break.
        let markStart: String = clue ? "\n    float mark = 0.0;" : ""
        let floorMark: String = clue ? "\n            mark = cv_hueMark(v_world, v_normal, "
            + "vec3(centre.x, 0.0, centre.y), centre.z, hueStep);" : ""
        let targetRoom: String = clue
            ? "\n        vec4 room = \(Uniform.targetRooms)[clamp(code, 0, \(lastTarget))];" : ""
        let starMark: String = clue
            ? "\n            mark = cv_starMark(v_world, v_normal, room.xyz, room.w, !holds);" : ""
        let hueMark: String = clue
            ? "\n            mark = cv_hueMark(v_world, v_normal, room.xyz, room.w, hueStep);" : ""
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
            vec3 linear;\(markStart)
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
                    cls = \(cls(.floorLit));\(floorMark)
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
                bool holds = target.y > 0.5;\(targetRoom)
                if (target.x >= \(darkLow) && target.x < \(darkHigh)) {
                    cls = holds ? \(cls(.starHeld)) : \(cls(.warn));\(starMark)
                } else {
                    cls = holds ? \(cls(.beaconHeld)) : \(cls(.beaconDim));
                    hueStep = target.x;\(hueMark)
                }
            }
            linear = cv_shadeLinear(cls, v_normal, v_toViewer, hueStep, 0.0, 0.0);
        #else
            linear = cv_shadeLinear(\(cls(.warn)), v_normal, v_toViewer, 0.0, 0.0, 0.0);
        #endif

        """
    }

    /// The fragment of part program class `program`: for 0 … 4 `header`, `#define CV_PROGRAM <program>`,
    /// `shadingFunction` and `partMain(highlight: false)`, the R03-G16-05 text byte for byte; for a highlight variant
    /// 6 … 8 (R03-G16-06) `header`, `#define CV_PROGRAM <base>`, `#define CV_HIGHLIGHT`, `shadingFunction`,
    /// `highlightFunction` and `partMain(highlight: true)`; a clue class 9 … 12 (R03-G16-07) adds `#define CV_CLUE`
    /// after `CV_PROGRAM` and `clueFunction` before the `main` with marks. Cost: O(source length). Deterministic.
    private static func partFragment(_ program: Int) -> String {
        let highlight: Bool = isHighlightVariant(program)
        let clue: Bool = isClueVariant(program)
        var text: String = header + "#define CV_PROGRAM \(baseProgram(of: program))\n"
        if clue { text += "#define CV_CLUE\n" }
        if highlight { text += "#define CV_HIGHLIGHT\n" }
        text += shadingFunction
        if highlight { text += highlightFunction }
        if clue { text += clueFunction }
        text += partMain(highlight: highlight, clue: clue)
        return text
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

    /// The shader-library name of class `classIndex`'s fragment (diagnostics only): `fragmentName(program:)` for 0 … 5,
    /// "color-vaults-<base>-highlight.frag" for a highlight variant 6 … 8, "color-vaults-<base>-clue.frag" for a clue
    /// class 9 or 10 and "color-vaults-<base>-clue-highlight.frag" for 11 or 12 (R03-G16-07), else
    /// `unknownFragmentName`; no two classes share a name. Cost: O(1).
    static func fragmentName(classIndex: Int) -> String {
        guard let program = VaultProgram(rawValue: baseProgram(of: classIndex)) else { return unknownFragmentName }
        let highlight: Bool = isHighlightVariant(classIndex)
        if isClueVariant(classIndex) {
            return highlight ? "color-vaults-\(program)-clue-highlight.frag" : "color-vaults-\(program)-clue.frag"
        }
        return highlight ? "color-vaults-\(program)-highlight.frag" : fragmentName(program: program)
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

    /// The thirteen programs (five part classes, the backdrop, since R03-G16-06 the three highlight variants and since
    /// R03-G16-07 the four clue classes), expanded once by the shared `LitProgramSource.table` (research D6). A program
    /// is compiled only when a part of its class is first drawn. Cost: one expansion per program, once per process.
    /// Deterministic.
    static let table: [Int: LitProgramSource] = LitProgramSource.table(
        programs: partPrograms + highlightPrograms + cluePrograms, vertex: vertex, vertexName: vertexName,
        fragment: { (program: Int) -> String in partFragment(program) },
        fragmentName: { (program: Int) -> String in fragmentName(classIndex: program) },
        backdrop: LitBackdropProgram(program: backdropProgram, vertex: backdropVertex, vertexName: backdropVertexName,
                                     fragment: backdropFragment, fragmentName: fragmentName(program: .backdrop)))

    /// The program of class `classIndex` for `LitPartDrawing`: the part vertex stage and the pre-expanded fragment for
    /// 0 … 4, the highlight variants 6 … 8 and the clue classes 9 … 12, the backdrop stages for 5. When an expansion
    /// failed the unexpanded fragment is returned, so the renderer build throws and the drawing falls back (fail
    /// closed); an index outside 0 … 12 gives the shared `#error` fragment naming "Color Vaults" (fail closed).
    /// Cost: O(1) after the first use. Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        LitProgramSource.lookup(table, classIndex: classIndex, game: "Color Vaults", vertex: vertex,
                                vertexName: vertexName, fragmentName: fragmentName(classIndex: classIndex))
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

    /// `u_targetRooms` as floats (R03-G16-07): per targeted inner chamber in chamber order (the order of `u_targets`
    /// and of the beacon codes) its room's (x, beacon centre y, z, radius) of `ColorVaultsSceneCompiler.layout(_:)`
    /// with the centre of `VaultClueSet.beaconCentre(_:)`, padded with 0 to 4 · 11 = 44 by the shared
    /// `UniformArrayPadding.padded` (an unused slot has radius 0, so its coverage is 0). Independent of the setting.
    ///
    /// Range: any level. Cost: one layout, O(chambers²) with at most 12 chambers. Deterministic.
    static func targetRoomFloats(_ level: ColorVaultsLevel) -> [Float] {
        var flat: [Float] = []
        flat.reserveCapacity(4 * targetSlots)
        for room in ColorVaultsSceneCompiler.layout(level)
        where room.chamber >= 1 && level.target(of: room.chamber) != .none {
            let centre: SIMD3<Double> = VaultClueSet.beaconCentre(room)
            flat.append(contentsOf: [Float(centre.x), Float(centre.y), Float(centre.z), Float(room.radius)])
        }
        return UniformArrayPadding.padded(flat, count: 4 * targetSlots)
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

    /// The celebration factor a draw uses (R03-G16-07): `factor` clamped to 1 … 2, and 1 when it is not finite. Cost:
    /// O(1). Deterministic.
    static func celebrationFactor(_ factor: Double) -> Double {
        guard factor.isFinite else { return 1 }
        return min(max(factor, 1), 2)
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

    /// Writes `u_targetRooms` (44 floats, `targetRoomFloats(_:)`) for a targets part drawn in a clue class
    /// (R03-G16-07); a program without the uniform is skipped. Cost: O(chambers²), at most 12 chambers.
    @MainActor
    static func setTargetRooms(_ program: ShaderProgram, level: ColorVaultsLevel) {
        program.setIfPresent(Uniform.targetRooms, vec4Floats: targetRoomFloats(level))
    }

    /// Writes `u_pool` and `u_core` with the celebration factor f = `celebrationFactor(factor)` (R03-G16-07; after
    /// `setLookUniforms`): `u_pool.w` = solvedGain · f, `u_core.y` = beaconCore · f and `u_core.z` = starCore · f, each
    /// product formed in Double and rounded once; every other component is the look's, and factor 1 writes the look's
    /// bits. Only solved pools, held beacons and held stars read the three. Cost: O(1).
    @MainActor
    static func setCelebration(_ program: ShaderProgram, look: VaultLook, variety: VaultVariety, factor: Double) {
        let gain: Double = celebrationFactor(factor)
        var poolValue: SIMD4<Float> = pool(look, variety: variety)
        poolValue.w = Float(look.solvedGain * gain)
        var coreValue: SIMD4<Float> = core(look)
        coreValue.y = Float(look.beaconCore * gain)
        coreValue.z = Float(look.starCore * gain)
        program.setIfPresent(Uniform.pool, poolValue)
        program.setIfPresent(Uniform.core, coreValue)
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
