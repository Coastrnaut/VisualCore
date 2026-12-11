// BesselFountainShaders — feature R03-G07-05 T-R03G0705-010 (agent E) (FR-R03G0705-001, 002, 003, 004, 005, 006, 007;
// research D2, D3, D4, D6, D9, D10; plan §Boundary APIs, §Numeric stability; contracts/look.md §Bessel Fountain
// (iOS)). The GLSL ES 3.00 sources of the lit Bessel Fountain drawing: the shared vertex stage
// `LitProgramUniforms.vertex` (world-space meshes; `v_normal`, `v_toViewer`, `v_uv`, `v_world`), one shading function
// `bf_shade` that mirrors the CPU twin `FountainShading.color` term by term, one fragment program per program class
// chosen by `#define BF_PROGRAM` (`FountainProgramClass`: 0 rim, 1 emitter, 2 pump, 3 crowns, 4 lids, 5 sheet), and
// the backdrop (class 6): a full-screen quad shaded by `bf_backdrop` (the radial gradient of `vc/radial.glsl` around
// the projected scene centre, `RadialBackdropFrame`). Look values, the beat, the crown and slab flags, the rising gain,
// the pump use and each emitter's mode count and level sign are uniforms, never defines, so a tier change, a beat or a
// setting change recompiles nothing.
//
// Names: GLSL ES 3.00 reserves every identifier that starts with "gl_" and every macro that starts with "GL_", so the
// game prefix is `bf_` / `BF_`.
//
// The shading, in linear light (base = vc_litBase(n, v, key, keyI, sky, ground), spec = vc_litSpecular(n, v, key,
// specPow, specI) as a grey vector; class numbers are `FountainPartClass.rawValue`; research D2):
// - water: W · waterAlbedo · base + spec + W · vc_rimEmission(n, v, waterRimPower, waterRimIntensity) + W · (glowBase +
//   glowSpan · t) · g, with W the water tint, t the sheet's height ramp (uv.x of its ramped copy clamped to 0 … 1,
//   research D10) and g the ripple gain; waterRising the same with the height glow times risingGain (no cap: the
//   glow takes it);
// - metal (the rim, emitter stands, unused tiles): capLuminance(silver · metalAlbedo · base + spec, metalCap);
// - crownPassed: gold · (crownAlbedo · base + crownCore) + spec (no cap); crownDim: capLuminance(gold · (crownAlbedo ·
//   base + dimLevel) + spec, dimCap);
// - lidClear: capLuminance(vc_glassColour(frosted, glassAlbedo, base, spec, n, v, waterRimPower, waterRimIntensity,
//   (filmThickness, filmIndex, lidSheen), sheenEdgePower), glassCap); lidTouched the same with the tint
//   vc_glassTint(frosted, lidAmber, lidTint);
// - modeBead, beadPositive, beadNegative: capLuminance(colour · (beadAlbedo · base + beadCore) + spec, beadCap) with
//   colour cool, cyan or magenta;
// - tileUsed: capLuminance(tileAmber · (metalAlbedo · base + pumpCore) + spec, tileCap); tileUnused: metal;
// - then the shared fit `vc_fitLuminance` (twin `LitShading.fitted`) and the sRGB encoding `vc_srgbEncode` (twin
//   `LitShading.encode`);
// - backdrop: vc_radialGradient(q, inner, outer, radius, falloff) (twin `RadialGradient.color(at:)`), then the sRGB
//   encoding only (twin `FountainShading.backdropColor(q:look:)`); q = `vc_radialBackdropQ(gl_FragCoord.xy, u_centre,
//   u_halfDiagonal)`.
// Constants have one owner, `FountainShading`: every colour, albedo, cap, the dim level, the film and the sheen edge
// power are interpolated into the source from its static lets; the code scales come from `FountainPartCodes`, the
// array sizes from `FountainStateUniforms`; the look's values are uniforms written by `setLookUniforms`. The file holds
// no shading literal of its own.
//
// Decoding (research D3, D4, D6, D10): the emitter program's code is `vc_vertexCode(v_uv.x, pieceScale)`: code 0 the
// stand (metal), 1 … m a mode bead, above m a level bead (positive when the slot's sign is positive, negative when it
// is negative; metal for sign 0, never a false glow), with (m, sign) = `u_emitter` per emitter draw. The pump's code
// j + 1 is tile j, used while j < `u_pump`; code 0 is unused metal. The crowns' code `vc_vertexCode(v_uv.x,
// crownScale)` c + 1 is crown c, passed when `u_crowns[c]` is 1; the lids' code s + 1 is slab s, touched when
// `u_lids[s]` is 1; code 0 draws dim or clear (never a false glow). The sheet reads its ramp t = uv.x and the ripple
// position length(v_world.xz) ÷ `u_reach` (the basin's outer radius, FR-R03G0705-003) at the beat `u_beat`; it is
// waterRising while the applied rising gain `u_glow.z` exceeds 1, else water.
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `shadingFunction` and its own `main` (T-R03G0705-011) and expands the result with `expanded(_:named:)`. No
// `#version` line: the shader library adds it. The programs are handed to `LitPartDrawing` pre-expanded against
// `ShaderBundle.visualCoreIncludes`, because `ShaderMeshRenderer` expands with an empty library; a program whose
// expansion fails keeps its include lines, so its build throws and the drawing falls back to the flat picture.
//
// Numeric guards (plan §Numeric stability): vectors are normalised by the shared `vc_litNormalize` and
// `vc_rimEmission`; the luminance cap divides by max(Y, 1e-5) inside `vc_capLuminance`; the wave reduces its phase with
// `fract`; the ripple position divides by max(u_reach, 1e-6); the backdrop divides by max(u_halfDiagonal, 1e-6);
// codes are clamped by the shared decode and array indices into their arrays; the colour is clamped to 0 … 1 by the
// encoding.
//
// Highlight — feature R03-G07-06 T-R03G0706-025 (agent F) (FR-R03G0706-006; SC-R03G0706-007; research D6, D8 lift L8;
// data-model.md §Highlight coverage; contracts/interaction.md §BesselFountainExperience (iOS)): three more program
// classes draw a highlighted part: `emitterHighlightProgram` 7, `crownsHighlightProgram` 8 and `lidsHighlightProgram`
// 9, the emitter, crowns and lids sources with `#define FOUNTAIN_HIGHLIGHT` after their `BF_PROGRAM` 1, 3, 4. Only
// those three sources carry the highlight text (`highlightFunction` and the extra lines of `partMain(highlight:)`,
// each inside `#ifdef FOUNTAIN_HIGHLIGHT`): they include `vc/highlight.glsl`, declare `u_highlight`,
// `u_highlightCode` and `u_highlightCodeHigh` (`HighlightUniforms`), the six-argument overloads `bf_shadeLinear(…, hl)`
// and `bf_shade(…, hl)` — the twin of `FountainShading.linear(…, highlight:)` term by term: s = min(hl, 1); water,
// waterRising and crownPassed add s · role to the unhighlighted colour (no cap); every capped class adds s · role
// before its cap, which rises to `SelectionHighlight.raisedCap` (max(cap, 0.40)); the roles are
// `FountainShading.highlightRole`'s (u_water, silver, gold, frostedWhite, the lid tint, cool, cyan, magenta,
// tileAmber); hl ≤ 0 is the five-argument function — and the gate before the final write of `main`: hs =
// vc_highlightCoveredRange(u_highlight, u_highlightCode, u_highlightCodeHigh, code), with code the fragment's emitter,
// crown or slab code. Classes 0 … 6 are built from exactly the R03-G07-05 text (the source of each is byte-equal), so
// the five lit stills with nothing selected are unchanged; 7, 8 and 9 are appended to `programOrder`.
//
// Clues — feature R03-G07-07 T-R03G0707-017 (agent F) (US4; research D4, D9; plan §Per-fragment state clue;
// contracts/guide.md §BesselFountainExperience (iOS)): four more variant classes draw the crowns and the lids part
// while the clues are on: `crownsClueProgram` 10 and `lidsClueProgram` 11 (`BF_PROGRAM` 3 and 4 with `#define
// FOUNTAIN_CLUE`), and `crownsClueHighlightProgram` 12 and `lidsClueHighlightProgram` 13 (with `FOUNTAIN_HIGHLIGHT`
// and `FOUNTAIN_CLUE`). Only these four sources carry the clue text (`clueDeclarations` and `clueEnding`, each inside
// `#ifdef FOUNTAIN_CLUE`): the include of `vc/clue3d.glsl`, the four `SurfaceClueUniforms` uniforms (`u_clueOn`,
// `u_clueShape`, `u_cluePattern`, `u_clueCell`; shape and pattern are unused, since the mark is chosen per fragment,
// and the compiler removes them), `u_crownSide[17]` (`FountainClueUniforms.crownSideUniform`) and the end of `main`:
// the linear colour `bf_shadeLinear(…)` (with the highlight strength in 12 and 13 under the same gate as 8 and 9) is
// multiplied, only while `u_clueOn > 0.5` and the fragment carries a mark, by 1 − darkening · vc_clueSurface(v_world,
// n̂, u_clueCell, shape, pattern, antialias) with n̂ = vc_litNormalize(v_normal), darkening and antialias
// `FountainClueSet.darkening` (0.45) and `.antialias` (0.08), after the class cap and before `bf_fitEncode`. A crown
// fragment of code c + 1 takes the mark of side floor(u_crownSide[c] + 0.5): 0 reached, 1 below, 2 above
// (`FountainClueSet.mark`: circle solid, triangle stripes, square stripes); any other side and code 0 carry none. A
// slab fragment of code s + 1 (s < 8) takes the mark of `u_lids[s]`: clear ring dots, touched plus crosshatch; code 0
// carries none. The shape and pattern codes are `ClueShape` and `CluePattern` raw values interpolated from
// `FountainClueSet.mark`. Classes 0 … 9 are built from exactly the R03-G07-06 text (no clue text at all), so their
// sources are byte-equal and the stills unchanged; 10 … 13 are appended to `programOrder`. The solve celebration
// rewrites `u_core` and, on a rising sheet, `u_glow` after the look (`setCelebration(_:look:factor:)`,
// `setGlow(_:look:rises:celebration:)`).
//
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lift M7): the highlight variants' over-white rule is the shared
// `vc_saturatedIfWhite` (`#include "vc/saturate.glsl"` in `highlightFunction`), which replaces the local
// `bf_highlightSaturated` with the same arithmetic (Rec. 709 luminance ≥ 1 and a positive role peak give role ÷ peak).
// The expanded sources of the highlight variants (7, 8, 9) and of the highlighted clue variants (12, 13) change, so
// their shader pins are re-recorded; every other program's text is unchanged.
#if os(iOS)
import BesselFountainCore
import BesselFountainScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL sources and uniform names of the lit Bessel Fountain drawing (see the file header).
enum BesselFountainShaders {
    // MARK: Program classes

    /// Program class of the basin rim (`BF_PROGRAM` 0): lit silver metal.
    static let rimProgram: Int = FountainProgramClass.rim.rawValue
    /// Program class of emitter parts (`BF_PROGRAM` 1): the stand metal, mode beads and signed level beads by code.
    static let emitterProgram: Int = FountainProgramClass.emitter.rawValue
    /// Program class of the pump part (`BF_PROGRAM` 2): used tiles amber, unused tiles metal, by tile code.
    static let pumpProgram: Int = FountainProgramClass.pump.rawValue
    /// Program class of the crowns part (`BF_PROGRAM` 3): passed crowns gold emissive, the others dim, by crown code.
    static let crownsProgram: Int = FountainProgramClass.crowns.rawValue
    /// Program class of the lids part (`BF_PROGRAM` 4): frosted glass, amber where touched, by slab code.
    static let lidsProgram: Int = FountainProgramClass.lids.rawValue
    /// Program class of the fountain sheet (`BF_PROGRAM` 5): lit water with the height glow and the ripple.
    static let sheetProgram: Int = FountainProgramClass.sheet.rawValue
    /// Program class of the full-screen backdrop quad (its own vertex and fragment stage).
    static let backdropProgram: Int = FountainProgramClass.backdrop.rawValue

    /// The part program classes 0 … 5 in `BF_PROGRAM` order.
    static let partPrograms: [Int] = [rimProgram, emitterProgram, pumpProgram, crownsProgram, lidsProgram,
                                      sheetProgram]

    /// Program class of a highlighted emitter part (R03-G07-06: `BF_PROGRAM` 1 with `FOUNTAIN_HIGHLIGHT`; a code
    /// range of its beads, or the whole part).
    static let emitterHighlightProgram: Int = 7
    /// Program class of the highlighted crowns part (`BF_PROGRAM` 3 with `FOUNTAIN_HIGHLIGHT`; one crown by its code).
    static let crownsHighlightProgram: Int = 8
    /// Program class of the highlighted lids part (`BF_PROGRAM` 4 with `FOUNTAIN_HIGHLIGHT`; one slab by its code).
    static let lidsHighlightProgram: Int = 9

    /// The highlight variant classes 7, 8, 9 (R03-G07-06).
    static let highlightPrograms: [Int] = [emitterHighlightProgram, crownsHighlightProgram, lidsHighlightProgram]

    /// Program class of the crowns part while the clues are on (R03-G07-07: `BF_PROGRAM` 3 with `FOUNTAIN_CLUE`).
    static let crownsClueProgram: Int = 10
    /// Program class of the lids part while the clues are on (`BF_PROGRAM` 4 with `FOUNTAIN_CLUE`).
    static let lidsClueProgram: Int = 11
    /// Program class of the highlighted crowns part while the clues are on (`BF_PROGRAM` 3 with `FOUNTAIN_HIGHLIGHT`
    /// and `FOUNTAIN_CLUE`).
    static let crownsClueHighlightProgram: Int = 12
    /// Program class of the highlighted lids part while the clues are on (`BF_PROGRAM` 4 with `FOUNTAIN_HIGHLIGHT` and
    /// `FOUNTAIN_CLUE`).
    static let lidsClueHighlightProgram: Int = 13

    /// The clue variant classes 10, 11, 12, 13 (R03-G07-07).
    static let cluePrograms: [Int] = [crownsClueProgram, lidsClueProgram, crownsClueHighlightProgram,
                                      lidsClueHighlightProgram]

    /// The draw order of the program classes (plan §Context lifecycle): the backdrop first (depth writes off), then
    /// rim, emitters, pump, crowns, lids and sheet; then (R03-G07-06) the highlight variants of the emitter, crowns
    /// and lids (every part is opaque and depth tested, so a highlighted part drawn last gives the same coverage);
    /// then (R03-G07-07) the clue variants 10 … 13 (empty while the clues are off, so the order of the drawn classes
    /// is unchanged).
    static let programOrder: [Int] = [backdropProgram, rimProgram, emitterProgram, pumpProgram, crownsProgram,
                                      lidsProgram, sheetProgram, emitterHighlightProgram, crownsHighlightProgram,
                                      lidsHighlightProgram, crownsClueProgram, lidsClueProgram,
                                      crownsClueHighlightProgram, lidsClueHighlightProgram]

    /// The program class of a part kind: basin → rim, emitter → emitter, pump → pump, crowns → crowns, lids → lids,
    /// fountain → sheet. Cost: O(1). Deterministic.
    static func program(of kind: FountainPartKind) -> Int {
        switch kind {
        case .basin: return rimProgram
        case .emitter: return emitterProgram
        case .pump: return pumpProgram
        case .crowns: return crownsProgram
        case .lids: return lidsProgram
        case .fountain: return sheetProgram
        }
    }

    /// The highlight variant of program class `program` (R03-G07-06): emitter 1 → 7, crowns 3 → 8, lids 4 → 9;
    /// (R03-G07-07) crowns clue 10 → 12, lids clue 11 → 13; every other class (rim, pump, sheet, backdrop, a
    /// highlight variant) unchanged. Cost: O(1). Deterministic.
    static func highlightVariant(of program: Int) -> Int {
        switch program {
        case emitterProgram: return emitterHighlightProgram
        case crownsProgram: return crownsHighlightProgram
        case lidsProgram: return lidsHighlightProgram
        case crownsClueProgram: return crownsClueHighlightProgram
        case lidsClueProgram: return lidsClueHighlightProgram
        default: return program
        }
    }

    /// The clue variant of program class `program` (R03-G07-07 research D9): crowns 3 → 10, lids 4 → 11,
    /// highlighted crowns 8 → 12, highlighted lids 9 → 13; every other class (rim, emitter, pump, sheet, backdrop,
    /// the emitter highlight, a clue variant) unchanged, since only crowns and lid slabs carry a clue.
    /// Cost: O(1). Deterministic.
    static func clueVariant(of program: Int) -> Int {
        switch program {
        case crownsProgram: return crownsClueProgram
        case lidsProgram: return lidsClueProgram
        case crownsHighlightProgram: return crownsClueHighlightProgram
        case lidsHighlightProgram: return lidsClueHighlightProgram
        default: return program
        }
    }

    /// The `BF_PROGRAM` of class `program`: a highlight or clue variant shades as its base class (7 → 1;
    /// 8, 10, 12 → 3; 9, 11, 13 → 4); every other class is its own. Cost: O(1). Deterministic.
    static func baseProgram(of program: Int) -> Int {
        switch program {
        case emitterHighlightProgram: return emitterProgram
        case crownsHighlightProgram, crownsClueProgram, crownsClueHighlightProgram: return crownsProgram
        case lidsHighlightProgram, lidsClueProgram, lidsClueHighlightProgram: return lidsProgram
        default: return program
        }
    }

    /// Whether class `program` defines `FOUNTAIN_HIGHLIGHT` (7, 8, 9 and, since R03-G07-07, 12 and 13).
    /// Cost: O(1). Deterministic.
    static func isHighlightVariant(_ program: Int) -> Bool {
        program == emitterHighlightProgram || program == crownsHighlightProgram || program == lidsHighlightProgram
            || program == crownsClueHighlightProgram || program == lidsClueHighlightProgram
    }

    /// Whether class `program` defines `FOUNTAIN_CLUE` (10, 11, 12 and 13; R03-G07-07). Cost: O(1). Deterministic.
    static func isClueVariant(_ program: Int) -> Bool {
        program == crownsClueProgram || program == lidsClueProgram || program == crownsClueHighlightProgram
            || program == lidsClueHighlightProgram
    }

    // MARK: Uniform names

    /// `mat4` projection · view (world-space meshes: the model is the identity), `LitProgramUniforms.mvpUniform`.
    static let mvpUniform: String = LitProgramUniforms.mvpUniform
    /// `vec3` world position of the camera, `LitProgramUniforms.eyeUniform`.
    static let eyeUniform: String = LitProgramUniforms.eyeUniform
    /// `vec2` the water rim (`FountainLook.waterRimPower`, `FountainLook.waterRimIntensity`); the lids' glass rim too.
    static let rimUniform: String = "u_rim"
    /// `vec3` the linear water tint, `FountainLook.waterTint`.
    static let waterUniform: String = "u_water"
    /// `vec3` the height glow (`FountainLook.glowBase`, `FountainLook.glowSpan`, rising gain): `setLookUniforms`
    /// writes `FountainLook.risingGain` (the twin's waterRising), a sheet draw the applied gain (risingGain while the
    /// fountain rises, else 1; `setGlow`).
    static let glowUniform: String = "u_glow"
    /// `vec4` the ripple (`FountainLook.rippleLength`, `rippleAmplitude`, `rhythmAmplitude`, `beatPeriod`).
    static let waveUniform: String = "u_wave"
    /// `float` the basin's outer radius in world units: the ripple position is the fragment's radius divided by it.
    static let reachUniform: String = "u_reach"
    /// `float[17]` the crown flags (`FountainStateUniforms.crowns`: 1 passed, 0 otherwise and padding).
    static let crownsUniform: String = "u_crowns"
    /// `float[8]` the slab flags (`FountainStateUniforms.lids`: 1 touched, 0 otherwise and padding).
    static let lidsUniform: String = "u_lids"
    /// `vec2` the lid look (`FountainLook.lidTint`, `FountainLook.lidSheen`).
    static let lidLookUniform: String = "u_lidLook"
    /// `vec2` the drawn emitter's (mode count m, level sign −1, 0, 1); per emitter draw.
    static let emitterUniform: String = "u_emitter"
    /// `float` the pump used, 0 … P (`FountainStateUniforms.pumpUsed`).
    static let pumpUniform: String = "u_pump"
    /// `vec3` the emissive cores (`FountainLook.crownCore`, `FountainLook.beadCore`, `FountainLook.pumpCore`).
    static let coreUniform: String = "u_core"
    /// `float` the beat, 0 … beatPeriod − 1 (research D6); 0 under Reduce Motion.
    static let beatUniform: String = "u_beat"
    /// `vec2` the backdrop centre in framebuffer pixels: the projected `FountainSceneSnapshot.boundsCentre`.
    static let centreUniform: String = RadialBackdropFrame.centreUniform
    /// `float` half the framebuffer diagonal in pixels (q = 1 there).
    static let halfDiagonalUniform: String = RadialBackdropFrame.halfDiagonalUniform
    /// `vec3` linear inner colour of the backdrop, `RadialGradient.uniforms.inner`.
    static let backdropInnerUniform: String = "u_inner"
    /// `vec3` linear outer colour of the backdrop, `RadialGradient.uniforms.outer`.
    static let backdropOuterUniform: String = "u_outer"
    /// `vec2` the backdrop's (radius, falloff), `RadialGradient.uniforms.shape`.
    static let backdropShapeUniform: String = "u_radial"
    /// `float` the highlight strength of the drawn part, 0 … 1 (R03-G07-06; `HighlightUniforms.strength`); declared
    /// only by the highlight variants 7, 8, 9.
    static let highlightUniform: String = HighlightUniforms.strength
    /// `float` the first code the highlight covers: −1 the whole part (`HighlightUniforms.code`); declared only by the
    /// highlight variants 7, 8, 9.
    static let highlightCodeUniform: String = HighlightUniforms.code
    /// `float` the last code the highlight covers (`HighlightUniforms.codeHigh`); declared only by the highlight
    /// variants 7, 8, 9.
    static let highlightCodeHighUniform: String = HighlightUniforms.codeHigh
    /// `float` the clue switch of a clue-class draw, 1 or 0 (R03-G07-07; `SurfaceClueUniforms.on`); declared only by
    /// the clue variants 10 … 13.
    static let clueOnUniform: String = SurfaceClueUniforms.on
    /// `float` the clue cell size in world units (`SurfaceClueUniforms.cell`): `FountainClueSet.crownCell` (0.10) for
    /// the crowns, `FountainClueSet.slabCell` (0.15) for the lids; declared only by the clue variants 10 … 13.
    static let clueCellUniform: String = SurfaceClueUniforms.cell
    /// `float[17]` the crown sides of the drawn setting (R03-G07-07; `FountainClueUniforms.crownSideUniform`: 0
    /// reached, 1 below, 2 above); declared only by the crowns clue variants 10 and 12.
    static let crownSideUniform: String = FountainClueUniforms.crownSideUniform
    /// The size of `u_crownSide`, `FountainClueUniforms.crownCount` (17).
    static let crownSideSlots: Int = FountainClueUniforms.crownCount

    /// The look uniforms `setLookUniforms` writes, in declaration order (the six light uniforms first).
    static let lookUniforms: [String] = [
        LitProgramUniforms.keyUniform, LitProgramUniforms.keyIntensityUniform, LitProgramUniforms.skyUniform,
        LitProgramUniforms.groundUniform, LitProgramUniforms.specularPowerUniform,
        LitProgramUniforms.specularIntensityUniform, rimUniform, waterUniform, glowUniform, waveUniform,
        lidLookUniform, coreUniform, backdropInnerUniform, backdropOuterUniform, backdropShapeUniform,
    ]

    /// The size of `u_crowns`: one slot per ring of the largest basin, `FountainStateUniforms.crownSlots` (17).
    static let crownSlots: Int = FountainStateUniforms.crownSlots
    /// The size of `u_lids`: the level format's slab limit, `FountainStateUniforms.lidSlots` (8).
    static let lidSlots: Int = FountainStateUniforms.lidSlots

    // MARK: Sources

    /// The fragment header: the float precision and the shared terms (`vc/lighting.glsl`, `vc/surface.glsl`,
    /// `vc/glass.glsl`, `vc/wave.glsl`, `vc/code.glsl`, `vc/radial.glsl`, `vc/fit.glsl`, `vc/color.glsl`).
    static let header: String = """
    precision highp float;
    #include "vc/lighting.glsl"
    #include "vc/surface.glsl"
    #include "vc/glass.glsl"
    #include "vc/wave.glsl"
    #include "vc/code.glsl"
    #include "vc/radial.glsl"
    #include "vc/fit.glsl"
    #include "vc/color.glsl"

    """

    /// The shared vertex stage `LitProgramUniforms.vertex`: `a_position` (location 0), `a_normal` (location 1) and
    /// `a_uv` (location 2) in world space; outputs `v_normal`, `v_toViewer`, `v_uv` and `v_world`.
    static let vertex: String = LitProgramUniforms.vertex

    /// The backdrop vertex stage `RadialBackdropFrame.vertexSource`: `a_position` (location 0) is already in
    /// normalised device coordinates (the quad of `backdropMesh`, z 0); no varyings.
    static let backdropVertex: String = RadialBackdropFrame.vertexSource

    /// The GLSL class number of `cls` (`FountainPartClass.rawValue`) as source text. Cost: O(1).
    private static func cls(_ cls: FountainPartClass) -> String {
        "\(cls.rawValue)"
    }

    /// A `FountainShading` scalar as a GLSL float literal. Cost: O(1).
    private static func lit(_ value: Double) -> String {
        GLSLLiteral.float(value)
    }

    /// A `FountainShading` colour as a GLSL vec3 literal. Cost: O(1).
    private static func lit(_ value: SIMD3<Double>) -> String {
        GLSLLiteral.vec3(value)
    }

    /// The look uniforms, `float bf_ripple(float position, float beat)` (the ripple gain, twin
    /// `FountainShading.ripple`), `vec3 bf_shadeLinear(int cls, vec3 n, vec3 v, float ramp, float ripple)` (the linear
    /// colour of class `cls`, `FountainShading.linear`, term by term as the file header), `vec3 bf_fitEncode(vec3
    /// linear)`, `vec3 bf_shade(…)` with the same arguments as `bf_shadeLinear` (the sRGB-encoded colour 0 … 1,
    /// `FountainShading.color`) and `vec3 bf_backdrop(float q)` (`FountainShading.backdropColor(q:look:)`). Ramp and
    /// ripple are arguments, so a parity test passes literals; the programs pass their decoded values. Needs `header`
    /// before it.
    static var shadingFunction: String {
        """
        \(LitProgramUniforms.lightDeclarations)\
        uniform vec2 u_rim;
        uniform vec3 u_water;
        uniform vec3 u_glow;
        uniform vec4 u_wave;
        uniform vec2 u_lidLook;
        uniform vec3 u_core;
        uniform vec3 u_inner;
        uniform vec3 u_outer;
        uniform vec2 u_radial;
        // The ripple gain at position (radius over the basin's outer radius) and beat (`TravellingWave.gain` with core
        // 1, research D6).
        float bf_ripple(float position, float beat) {
            return vc_travellingGain(1.0, u_wave.y, u_wave.x, u_wave.z, position, beat, u_wave.w);
        }
        // Metal: silver · metalAlbedo · base + spec, capped at metalCap.
        vec3 bf_metal(vec3 base, vec3 spec) {
            return vc_capLuminance(\(lit(FountainShading.silver)) * \(lit(FountainShading.metalAlbedo)) * base + spec,
                \(lit(FountainShading.metalCap)));
        }
        // A bead or used tile: colour · (albedo · base + core) + spec, capped at cap.
        vec3 bf_glowing(vec3 colour, float albedo, float core, vec3 base, vec3 spec, float cap) {
            return vc_capLuminance(colour * (albedo * base + vec3(core)) + spec, cap);
        }
        // A lid slab: the shared glass of tint with the water rim and the lid sheen, capped at glassCap.
        vec3 bf_lid(vec3 tint, vec3 base, vec3 spec, vec3 n, vec3 v) {
            vec3 film = vec3(\(lit(FountainShading.filmThickness)), \(lit(FountainShading.filmIndex)), u_lidLook.y);
            vec3 glass = vc_glassColour(tint, \(lit(FountainShading.glassAlbedo)), base, spec, n, v, u_rim.x, u_rim.y,
                film, \(lit(FountainShading.sheenEdgePower)));
            return vc_capLuminance(glass, \(lit(FountainShading.glassCap)));
        }
        // The linear colour of class cls before the fit (`FountainShading.linear`, term by term).
        vec3 bf_shadeLinear(int cls, vec3 n, vec3 v, float ramp, float ripple) {
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            if (cls == \(cls(.water)) || cls == \(cls(.waterRising))) {
                float rising = cls == \(cls(.waterRising)) ? u_glow.z : 1.0;
                float gain = (u_glow.x + u_glow.y * clamp(ramp, 0.0, 1.0)) * rising;
                return u_water * \(lit(FountainShading.waterAlbedo)) * base + spec
                    + u_water * vc_rimEmission(n, v, u_rim.x, u_rim.y) + u_water * gain * ripple;
            }
            if (cls == \(cls(.crownPassed))) {
                return \(lit(FountainShading.gold)) * (\(lit(FountainShading.crownAlbedo)) * base + vec3(u_core.x))
                    + spec;
            }
            if (cls == \(cls(.crownDim))) {
                return vc_capLuminance(\(lit(FountainShading.gold)) * (\(lit(FountainShading.crownAlbedo)) * base
                    + vec3(\(lit(FountainShading.dimLevel)))) + spec, \(lit(FountainShading.dimCap)));
            }
            if (cls == \(cls(.lidClear))) {
                return bf_lid(\(lit(FountainShading.frostedWhite)), base, spec, n, v);
            }
            if (cls == \(cls(.lidTouched))) {
                vec3 tint = vc_glassTint(\(lit(FountainShading.frostedWhite)), \(lit(FountainShading.lidAmber)),
                    u_lidLook.x);
                return bf_lid(tint, base, spec, n, v);
            }
            if (cls == \(cls(.modeBead))) {
                return bf_glowing(\(lit(FountainShading.cool)), \(lit(FountainShading.beadAlbedo)), u_core.y, base,
                    spec, \(lit(FountainShading.beadCap)));
            }
            if (cls == \(cls(.beadPositive))) {
                return bf_glowing(\(lit(FountainShading.cyan)), \(lit(FountainShading.beadAlbedo)), u_core.y, base,
                    spec, \(lit(FountainShading.beadCap)));
            }
            if (cls == \(cls(.beadNegative))) {
                return bf_glowing(\(lit(FountainShading.magenta)), \(lit(FountainShading.beadAlbedo)), u_core.y, base,
                    spec, \(lit(FountainShading.beadCap)));
            }
            if (cls == \(cls(.tileUsed))) {
                return bf_glowing(\(lit(FountainShading.tileAmber)), \(lit(FountainShading.metalAlbedo)), u_core.z,
                    base, spec, \(lit(FountainShading.tileCap)));
            }
            return bf_metal(base, spec);
        }
        // A linear colour fitted (the shared `vc_fitLuminance`, twin of `LitShading.fitted`) and sRGB-encoded.
        vec3 bf_fitEncode(vec3 linear) {
            return vc_srgbEncode(vc_fitLuminance(linear));
        }
        // The sRGB-encoded colour 0 … 1 (`FountainShading.color`).
        vec3 bf_shade(int cls, vec3 n, vec3 v, float ramp, float ripple) {
            return bf_fitEncode(bf_shadeLinear(cls, n, v, ramp, ripple));
        }
        // The sRGB-encoded backdrop 0 … 1 at distance q (`FountainShading.backdropColor(q:look:)`: no fit).
        vec3 bf_backdrop(float q) {
            return vc_srgbEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
        }

        """
    }

    /// The highlighted cap of a class whose unhighlighted cap is `cap`: `SelectionHighlight.raisedCap(cap)`
    /// (max(cap, 0.40); R03-G07-06 research D6), as `FountainShading.linear(…, highlight:)` uses it. Cost: O(1).
    /// Deterministic.
    static func raisedCap(_ cap: Double) -> Double {
        SelectionHighlight<Int>.raisedCap(cap)
    }

    /// The highlight shading of the variants 7, 8, 9 (R03-G07-06; after `shadingFunction`, all of it inside
    /// `#ifdef FOUNTAIN_HIGHLIGHT`): the `vc/highlight.glsl` and `vc/saturate.glsl` includes (the latter gives
    /// `vc_saturatedIfWhite`, R03-G08-06 lift M7), `vec3 bf_shadeLinear(int cls, vec3 n, vec3 v, float ramp,
    /// float ripple, float hl)` (`FountainShading.linear(…, highlight:)`, term by term; hl ≤ 0 is the five-argument
    /// function) and `vec3 bf_shade(…, float hl)` (`FountainShading.color(…, highlight:)`).
    static var highlightFunction: String {
        """
        #ifdef FOUNTAIN_HIGHLIGHT
        #include "vc/highlight.glsl"
        #include "vc/saturate.glsl"
        // R03-G07-06: the linear colour of class cls with highlight strength hl (`FountainShading.linear(…,
        // highlight:)`, term by term): s = min(hl, 1) times the class's role colour is added before the cap, and a
        // capped class's cap is raised to max(cap, 0.40); hl <= 0 is exactly the five-argument function.
        // R03-G07-06: an uncapped highlighted colour the fit would turn white shows its role at full saturation
        // (R03-G08-06 lift M7: the shared `vc_saturatedIfWhite` of vc/saturate.glsl, twin
        // `LitShading.saturatedIfWhite`, which `FountainShading.saturatedIfWhite` forwards to).
        vec3 bf_shadeLinear(int cls, vec3 n, vec3 v, float ramp, float ripple, float hl) {
            if (!(hl > 0.0)) {
                return bf_shadeLinear(cls, n, v, ramp, ripple);
            }
            float s = min(hl, 1.0);
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            if (cls == \(cls(.water)) || cls == \(cls(.waterRising))) {
                return vc_saturatedIfWhite(bf_shadeLinear(cls, n, v, ramp, ripple) + u_water * s, u_water);
            }
            if (cls == \(cls(.crownPassed))) {
                return vc_saturatedIfWhite(bf_shadeLinear(cls, n, v, ramp, ripple) + \(lit(FountainShading.gold)) * s,
                    \(lit(FountainShading.gold)));
            }
            if (cls == \(cls(.crownDim))) {
                vec3 role = \(lit(FountainShading.gold));
                return vc_capLuminance(role * (\(lit(FountainShading.crownAlbedo)) * base
                    + vec3(\(lit(FountainShading.dimLevel)))) + spec + role * s,
                    \(lit(raisedCap(FountainShading.dimCap))));
            }
            if (cls == \(cls(.lidClear)) || cls == \(cls(.lidTouched))) {
                vec3 role = \(lit(FountainShading.frostedWhite));
                if (cls == \(cls(.lidTouched))) {
                    role = vc_glassTint(\(lit(FountainShading.frostedWhite)), \(lit(FountainShading.lidAmber)),
                        u_lidLook.x);
                }
                vec3 film = vec3(\(lit(FountainShading.filmThickness)), \(lit(FountainShading.filmIndex)), u_lidLook.y);
                vec3 glass = vc_glassColour(role, \(lit(FountainShading.glassAlbedo)), base, spec, n, v, u_rim.x,
                    u_rim.y, film, \(lit(FountainShading.sheenEdgePower)));
                return vc_capLuminance(glass + role * s, \(lit(raisedCap(FountainShading.glassCap))));
            }
            if (cls == \(cls(.modeBead)) || cls == \(cls(.beadPositive)) || cls == \(cls(.beadNegative))) {
                vec3 role = \(lit(FountainShading.cool));
                if (cls == \(cls(.beadPositive))) {
                    role = \(lit(FountainShading.cyan));
                } else if (cls == \(cls(.beadNegative))) {
                    role = \(lit(FountainShading.magenta));
                }
                return vc_capLuminance(role * (\(lit(FountainShading.beadAlbedo)) * base + vec3(u_core.y)) + spec
                    + role * s, \(lit(raisedCap(FountainShading.beadCap))));
            }
            if (cls == \(cls(.tileUsed))) {
                vec3 role = \(lit(FountainShading.tileAmber));
                return vc_capLuminance(role * (\(lit(FountainShading.metalAlbedo)) * base + vec3(u_core.z)) + spec
                    + role * s, \(lit(raisedCap(FountainShading.tileCap))));
            }
            vec3 role = \(lit(FountainShading.silver));
            return vc_capLuminance(role * \(lit(FountainShading.metalAlbedo)) * base + spec + role * s,
                \(lit(raisedCap(FountainShading.metalCap))));
        }
        // R03-G07-06: the sRGB-encoded colour with highlight strength hl (`FountainShading.color(…, highlight:)`).
        vec3 bf_shade(int cls, vec3 n, vec3 v, float ramp, float ripple, float hl) {
            return bf_fitEncode(bf_shadeLinear(cls, n, v, ramp, ripple, hl));
        }
        #endif

        """
    }

    /// The `main` of each part program (after `header`, the define and `shadingFunction`): decodes the class, the
    /// ramp and the ripple for `BF_PROGRAM` (see the file header) and writes `vec4(bf_shade(…), 1)` (opaque). With
    /// `highlight` (the variants 7, 8, 9; R03-G07-06) it also declares the three highlight uniforms and, before that
    /// write, shades a covered fragment (`vc_highlightCoveredRange` of its part code > 0) with `bf_shade(…, hs)`; both
    /// insertions sit inside `#ifdef FOUNTAIN_HIGHLIGHT`. Without `highlight` the text is the R03-G07-05 `main`
    /// byte for byte. Cost: O(source length). Deterministic.
    private static func partMain(highlight: Bool) -> String {
        partMainUniforms + (highlight ? highlightDeclarations : "") + partMainDecode
            + (highlight ? highlightGate : "") + partMainWrite
    }

    /// The highlight uniforms of the variants (inside `#ifdef FOUNTAIN_HIGHLIGHT`): strength, first and last code.
    private static var highlightDeclarations: String {
        """
        #ifdef FOUNTAIN_HIGHLIGHT
        uniform float \(highlightUniform);
        uniform float \(highlightCodeUniform);
        uniform float \(highlightCodeHighUniform);
        #endif

        """
    }

    /// The highlight gate of the variants (inside `#ifdef FOUNTAIN_HIGHLIGHT`, before the final write): the covered
    /// strength hs of the fragment's emitter, crown or slab code (0 for any other program) and, when hs > 0, the
    /// highlighted colour and an early return.
    private static var highlightGate: String {
        """
        #ifdef FOUNTAIN_HIGHLIGHT
        #if BF_PROGRAM == 1 || BF_PROGRAM == 3 || BF_PROGRAM == 4
            float hs = vc_highlightCoveredRange(\(highlightUniform), \(highlightCodeUniform), \
        \(highlightCodeHighUniform), code);
        #else
            float hs = vc_highlightCoveredRange(\(highlightUniform), \(highlightCodeUniform), \
        \(highlightCodeHighUniform), 0);
        #endif
            if (hs > 0.0) {
                color = vec4(bf_shade(cls, v_normal, v_toViewer, ramp, ripple, hs), 1.0);
                return;
            }
        #endif

        """
    }

    /// The first piece of `partMain(highlight:)`: the per-draw uniforms of the R03-G07-05 `main`.
    private static var partMainUniforms: String {
        """
        uniform float u_beat;
        uniform float u_reach;
        uniform float u_crowns[\(crownSlots)];
        uniform float u_lids[\(lidSlots)];
        uniform vec2 u_emitter;
        uniform float u_pump;

        """
    }

    /// The second piece of `partMain(highlight:)`: the inputs, the output and the decoding of the R03-G07-05 `main`.
    private static var partMainDecode: String {
        """
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            int cls = \(cls(.metal));
            float ramp = 0.0;
            float ripple = 1.0;
        #if BF_PROGRAM == 1
            int code = vc_vertexCode(v_uv.x, \(FountainPartCodes.pieceScale));
            int modes = int(u_emitter.x + 0.5);
            if (code == 0) {
                cls = \(cls(.metal));
            } else if (code <= modes) {
                cls = \(cls(.modeBead));
            } else if (u_emitter.y > 0.5) {
                cls = \(cls(.beadPositive));
            } else if (u_emitter.y < -0.5) {
                cls = \(cls(.beadNegative));
            } else {
                cls = \(cls(.metal));
            }
        #elif BF_PROGRAM == 2
            int code = vc_vertexCode(v_uv.x, \(FountainPartCodes.pieceScale));
            cls = (code > 0 && float(code) < u_pump + 0.5) ? \(cls(.tileUsed)) : \(cls(.tileUnused));
        #elif BF_PROGRAM == 3
            int code = vc_vertexCode(v_uv.x, \(FountainPartCodes.crownScale));
            bool passed = code > 0 && u_crowns[clamp(code - 1, 0, \(crownSlots - 1))] > 0.5;
            cls = passed ? \(cls(.crownPassed)) : \(cls(.crownDim));
        #elif BF_PROGRAM == 4
            int code = vc_vertexCode(v_uv.x, \(FountainPartCodes.pieceScale));
            bool touched = code > 0 && u_lids[clamp(code - 1, 0, \(lidSlots - 1))] > 0.5;
            cls = touched ? \(cls(.lidTouched)) : \(cls(.lidClear));
        #elif BF_PROGRAM == 5
            ramp = v_uv.x;
            ripple = bf_ripple(length(v_world.xz) / max(u_reach, 1e-6), u_beat);
            cls = u_glow.z > 1.0 ? \(cls(.waterRising)) : \(cls(.water));
        #endif

        """
    }

    /// The last piece of `partMain(highlight:)`: the opaque write of the R03-G07-05 `main` and its closing brace.
    private static var partMainWrite: String {
        """
            color = vec4(bf_shade(cls, v_normal, v_toViewer, ramp, ripple), 1.0);
        }

        """
    }

    /// A mark's (`ClueShape`, `CluePattern`) raw values as GLSL int literals.
    private typealias ClueCodes = (shape: String, pattern: String)

    /// The (`ClueShape`, `CluePattern`) raw values of `state`'s mark (`FountainClueSet.mark`) as GLSL int literals
    /// (R03-G07-07 research D4). Cost: O(1). Deterministic.
    private static func clueCodes(_ state: FountainClueState) -> ClueCodes {
        let mark: SurfaceClueMark = FountainClueSet.mark(state)
        return ("\(mark.shape.rawValue)", "\(mark.pattern.rawValue)")
    }

    /// The clue declarations of the variants 10 … 13 (R03-G07-07; inside `#ifdef FOUNTAIN_CLUE`): the include of
    /// `vc/clue3d.glsl`, the four `SurfaceClueUniforms` uniforms (shape and pattern unused: the mark is chosen per
    /// fragment) and, for the crowns, `u_crownSide[17]`.
    private static var clueDeclarations: String {
        """
        #ifdef FOUNTAIN_CLUE
        #include "vc/clue3d.glsl"
        uniform float \(SurfaceClueUniforms.on);
        uniform int \(SurfaceClueUniforms.shape);
        uniform int \(SurfaceClueUniforms.pattern);
        uniform float \(SurfaceClueUniforms.cell);
        #if BF_PROGRAM == 3
        uniform float \(crownSideUniform)[\(crownSideSlots)];
        #endif
        #endif

        """
    }

    /// The clue ending of `main` in the variants 10 … 13 (R03-G07-07; see the file header): under `FOUNTAIN_CLUE` the
    /// linear colour (with the highlight strength of the fragment's code under `FOUNTAIN_HIGHLIGHT`, the R03-G07-06
    /// gate), darkened by 1 − darkening · coverage while `u_clueOn > 0.5` and the fragment carries a mark, then
    /// `bf_fitEncode`; otherwise the R03-G07-06 ending (`highlightGate` when `highlight`, then the plain write).
    private static func clueEnding(highlight: Bool) -> String {
        let reached: ClueCodes = clueCodes(.crownReached)
        let below: ClueCodes = clueCodes(.crownBelow)
        let above: ClueCodes = clueCodes(.crownAbove)
        let clear: ClueCodes = clueCodes(.lidClear)
        let touched: ClueCodes = clueCodes(.lidTouched)
        let darkening: String = lit(FountainClueSet.darkening)
        let antialias: String = lit(FountainClueSet.antialias)
        return """
        #ifdef FOUNTAIN_CLUE
        #ifdef FOUNTAIN_HIGHLIGHT
            float hs = vc_highlightCoveredRange(\(highlightUniform), \(highlightCodeUniform), \
        \(highlightCodeHighUniform), code);
            vec3 lin = bf_shadeLinear(cls, v_normal, v_toViewer, ramp, ripple, hs);
        #else
            vec3 lin = bf_shadeLinear(cls, v_normal, v_toViewer, ramp, ripple);
        #endif
            if (\(clueOnUniform) > 0.5) {
                int clueShape = -1;
                int cluePattern = 0;
        #if BF_PROGRAM == 3
                if (code > 0 && code <= \(crownSideSlots)) {
                    float side = floor(\(crownSideUniform)[clamp(code - 1, 0, \(crownSideSlots - 1))] + 0.5);
                    if (side == 0.0) {
                        clueShape = \(reached.shape);
                        cluePattern = \(reached.pattern);
                    } else if (side == 1.0) {
                        clueShape = \(below.shape);
                        cluePattern = \(below.pattern);
                    } else if (side == 2.0) {
                        clueShape = \(above.shape);
                        cluePattern = \(above.pattern);
                    }
                }
        #elif BF_PROGRAM == 4
                if (code > 0 && code <= \(lidSlots)) {
                    if (u_lids[clamp(code - 1, 0, \(lidSlots - 1))] > 0.5) {
                        clueShape = \(touched.shape);
                        cluePattern = \(touched.pattern);
                    } else {
                        clueShape = \(clear.shape);
                        cluePattern = \(clear.pattern);
                    }
                }
        #endif
                if (clueShape >= 0) {
                    lin *= 1.0 - \(darkening) * vc_clueSurface(v_world, vc_litNormalize(v_normal), \
        \(clueCellUniform), clueShape, cluePattern, \(antialias));
                }
            }
            color = vec4(bf_fitEncode(lin), 1.0);
        #else

        """ + (highlight ? highlightGate : "") + """
            color = vec4(bf_shade(cls, v_normal, v_toViewer, ramp, ripple), 1.0);
        #endif
        }

        """
    }

    /// The `main` of a clue variant (10 … 13; R03-G07-07): `clueDeclarations`, the R03-G07-05 uniforms, the highlight
    /// uniforms when `highlight`, the R03-G07-05 decoding and `clueEnding(highlight:)`. Cost: O(source length).
    /// Deterministic.
    private static func clueMain(highlight: Bool) -> String {
        clueDeclarations + partMainUniforms + (highlight ? highlightDeclarations : "") + partMainDecode
            + clueEnding(highlight: highlight)
    }

    /// The fragment program of part program class `program` (0 rim, 1 emitter, 2 pump, 3 crowns, 4 lids, 5 sheet):
    /// `header`, `#define BF_PROGRAM <program>`, `shadingFunction` and the decoding `main`, the R03-G07-05 text byte
    /// for byte. For a highlight variant (7, 8, 9; R03-G07-06): `header`, `#define BF_PROGRAM <base>`,
    /// `#define FOUNTAIN_HIGHLIGHT`, `shadingFunction`, `highlightFunction` and `partMain(highlight: true)`. For a clue
    /// variant (10 … 13; R03-G07-07): `header`, `#define BF_PROGRAM <base>`, `#define FOUNTAIN_HIGHLIGHT` for 12 and
    /// 13, `#define FOUNTAIN_CLUE`, `shadingFunction`, `highlightFunction` for 12 and 13 and `clueMain(highlight:)`;
    /// classes 0 … 9 keep their R03-G07-06 text. Cost: O(source length). Deterministic.
    static func fragment(program: Int) -> String {
        if isClueVariant(program) {
            let highlight: Bool = isHighlightVariant(program)
            return header + "#define BF_PROGRAM \(baseProgram(of: program))\n"
                + (highlight ? "#define FOUNTAIN_HIGHLIGHT\n" : "") + "#define FOUNTAIN_CLUE\n" + shadingFunction
                + (highlight ? highlightFunction : "") + clueMain(highlight: highlight)
        }
        guard isHighlightVariant(program) else {
            return header + "#define BF_PROGRAM \(program)\n" + shadingFunction + partMain(highlight: false)
        }
        return header + "#define BF_PROGRAM \(baseProgram(of: program))\n#define FOUNTAIN_HIGHLIGHT\n"
            + shadingFunction + highlightFunction + partMain(highlight: true)
    }

    /// The backdrop fragment program: `header`, `shadingFunction` and a `main` that writes `vec4(bf_backdrop(q), 1)`
    /// with q = `vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal)`.
    static var backdropFragment: String {
        header + shadingFunction + """
        uniform vec2 u_centre;
        uniform float u_halfDiagonal;
        out vec4 color;
        void main() {
            float q = vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal);
            color = vec4(bf_backdrop(q), 1.0);
        }

        """
    }

    /// The backdrop quad in normalised device coordinates: the shared `Mesh.screenQuad`. Cost: O(1). Deterministic.
    static let backdropMesh: Mesh = Mesh.screenQuad

    /// `source` with its `#include "vc/…"` lines resolved against `ShaderBundle.visualCoreIncludes` (also used by
    /// the parity test for its own `main`). The expanded text has no includes left, so a second expansion is a no-op.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expanded(_ source: String, named name: String) throws -> String {
        try LitProgramSource.expandIncludes(source, named: name)
    }

    /// The shader-library name of the shared part vertex stage (diagnostics only).
    static let vertexName: String = "bessel-fountain-lit.vert"
    /// The shader-library name of the backdrop vertex stage (diagnostics only).
    static let backdropVertexName: String = "bessel-fountain-backdrop.vert"
    /// The shader-library name of the backdrop fragment program (diagnostics only).
    static let backdropFragmentName: String = "bessel-fountain-backdrop.frag"

    /// The shader-library name of program class `program`'s fragment (diagnostics only). Cost: O(1).
    static func fragmentName(program: Int) -> String {
        switch program {
        case rimProgram: return "bessel-fountain-rim.frag"
        case emitterProgram: return "bessel-fountain-emitter.frag"
        case pumpProgram: return "bessel-fountain-pump.frag"
        case crownsProgram: return "bessel-fountain-crowns.frag"
        case lidsProgram: return "bessel-fountain-lids.frag"
        case sheetProgram: return "bessel-fountain-sheet.frag"
        case backdropProgram: return backdropFragmentName
        case emitterHighlightProgram: return "bessel-fountain-emitter-highlight.frag"
        case crownsHighlightProgram: return "bessel-fountain-crowns-highlight.frag"
        case lidsHighlightProgram: return "bessel-fountain-lids-highlight.frag"
        case crownsClueProgram: return "bessel-fountain-crowns-clue.frag"
        case lidsClueProgram: return "bessel-fountain-lids-clue.frag"
        case crownsClueHighlightProgram: return "bessel-fountain-crowns-highlight-clue.frag"
        case lidsClueHighlightProgram: return "bessel-fountain-lids-highlight-clue.frag"
        default: return "bessel-fountain-unknown.frag"
        }
    }

    /// The program of class `classIndex` for `LitPartDrawing`: the part vertex stage and the pre-expanded fragment for
    /// 0 … 5, the highlight variants 7 … 9 and (R03-G07-07) the clue variants 10 … 13, the backdrop stages for 6.
    /// When the expansion fails the unexpanded fragment is returned, so the renderer build throws and the drawing falls
    /// back (fail closed); an index outside 0 … 13 gives a fragment with an `#error` line (fail closed).
    /// Cost: O(1) after the first use (cached). Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        if let source = programSources[classIndex] { return source }
        return LitProgramSource(vertex: vertex,
                                fragment: "#error unknown Bessel Fountain program class \(classIndex)\n",
                                vertexName: vertexName, fragmentName: fragmentName(program: classIndex))
    }

    /// The fourteen programs (six part classes, the backdrop, since R03-G07-06 the three highlight variants and, since
    /// R03-G07-07, the four clue variants), expanded once.
    private static let programSources: [Int: LitProgramSource] = {
        var table: [Int: LitProgramSource] = [:]
        for program in partPrograms + highlightPrograms + cluePrograms {
            table[program] = LitProgramSource.expanded(vertex: vertex, fragment: fragment(program: program),
                                                       vertexName: vertexName,
                                                       fragmentName: fragmentName(program: program))
        }
        table[backdropProgram] = LitProgramSource.expanded(vertex: backdropVertex, fragment: backdropFragment,
                                                           vertexName: backdropVertexName,
                                                           fragmentName: backdropFragmentName)
        return table
    }()

    // MARK: Ripple reach

    /// The basin's outer radius of `level` in world units, `u_reach` (FR-R03G0705-003: the ripple position is a
    /// fragment's radius divided by it): `FountainPartCodes.basinRadius(level:)`, the twin's value.
    /// Cost: O(1). Deterministic.
    static func rippleReach(level: BesselFountainLevel) -> Double {
        FountainPartCodes.basinRadius(level: level)
    }

    // MARK: Uniform upload

    /// Writes the look uniforms of `look` into the bound `program` (call after `use()`): the `LitLight` terms, the
    /// water rim (power, intensity), the water tint, the height glow (base, span, `look.risingGain`: the twin's
    /// waterRising), the ripple (length, amplitude, rhythm, period), the lid look (tint, sheen), the cores (crown,
    /// bead, pump) and the backdrop's `RadialGradient.uniforms`, each as Float. The `FountainShading` constants are
    /// part of the source. A uniform the compiler removed from this program is skipped. Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: FountainLook) {
        LitProgramUniforms.setLight(program, look.light)
        program.setIfPresent(rimUniform, SIMD2<Float>(Float(look.waterRimPower), Float(look.waterRimIntensity)))
        program.setIfPresent(waterUniform, look.waterTint)
        program.setIfPresent(glowUniform, SIMD3<Double>(look.glowBase, look.glowSpan, look.risingGain))
        program.setIfPresent(waveUniform, SIMD4<Float>(Float(look.rippleLength), Float(look.rippleAmplitude),
                                                      Float(look.rhythmAmplitude), Float(look.beatPeriod)))
        program.setIfPresent(lidLookUniform, SIMD2<Float>(Float(look.lidTint), Float(look.lidSheen)))
        program.setIfPresent(coreUniform, SIMD3<Double>(look.crownCore, look.beadCore, look.pumpCore))
        RadialBackdropFrame.setGradient(program, look.backdrop, inner: backdropInnerUniform,
                                        outer: backdropOuterUniform, shape: backdropShapeUniform)
    }

    /// Writes the sheet's applied height glow `u_glow` (after `setLookUniforms`): (glowBase, glowSpan, risingGain while
    /// the fountain `rises`, else 1), so the sheet program shades waterRising or water (research D4). R03-G07-07 (plan
    /// §Celebration): while it rises the blaze is risingGain · f with f = `celebrationFactor(celebration)`, so the
    /// default factor 1 writes the R03-G07-05 value (the same Double product, hence the same Float bits); a still
    /// sheet stays at 1. Cost: O(1).
    @MainActor
    static func setGlow(_ program: ShaderProgram, look: FountainLook, rises: Bool, celebration: Double = 1) {
        let blaze: Double = look.risingGain * celebrationFactor(celebration)
        program.setIfPresent(glowUniform, SIMD3<Double>(look.glowBase, look.glowSpan, rises ? blaze : 1))
    }

    /// The solve celebration factor as written (R03-G07-07 plan §Celebration): a non-finite `factor` gives 1, others
    /// are clamped to 1 … 2. Cost: O(1). Deterministic.
    static func celebrationFactor(_ factor: Double) -> Double {
        factor.isFinite ? min(max(factor, 1), 2) : 1
    }

    /// Writes the emissive cores `u_core` of a part draw scaled by the solve celebration `factor` (R03-G07-07 plan
    /// §Celebration; `GuideCelebration.glowFactor`), after `setLookUniforms`: (`look.crownCore` · f, `look.beadCore`,
    /// `look.pumpCore`) with f = `celebrationFactor(factor)`, so factor 1 writes the look's unchanged value (the same
    /// Double product, hence the same Float bits). A program without `u_core` is skipped. Cost: O(1). Deterministic.
    @MainActor
    static func setCelebration(_ program: ShaderProgram, look: FountainLook, factor: Double) {
        let scale: Double = celebrationFactor(factor)
        program.setIfPresent(coreUniform, SIMD3<Double>(look.crownCore * scale, look.beadCore, look.pumpCore))
    }

    /// Writes the clue uniforms of a clue-class draw (R03-G07-07 research D9): `SurfaceClueUniforms.write` with shape
    /// circle and pattern solid (only to switch `u_clueOn` on and set `u_clueCell`; the variants choose the mark per
    /// fragment) and `cell` (`FountainClueSet.crownCell` for the crowns, `FountainClueSet.slabCell` for the lids).
    /// Every clue draw writes all four, so none inherits another's. Cost: O(1). Deterministic.
    @MainActor
    static func setClue(_ program: ShaderProgram, cell: Double) {
        SurfaceClueUniforms.write(program, shape: .circle, pattern: .solid, cell: cell)
    }

    /// Writes the crown sides `u_crownSide` of the drawn setting (R03-G07-07; `FountainClueUniforms.crownSide`, 17
    /// entries; missing or non-finite entries 0; skipped where the program lacks it, as in every class but 10 and 12).
    /// Cost: O(1).
    @MainActor
    static func setCrownSides(_ program: ShaderProgram, sides: [Float]) {
        setFloatArray(program, crownSideUniform, padded(sides, count: crownSideSlots))
    }

    /// Writes `u_beat` as `beat` reduced into 0 … `look.beatPeriod` − 1 (research D6). Cost: O(1).
    @MainActor
    static func setBeat(_ program: ShaderProgram, beat: Int, look: FountainLook) {
        program.setIfPresent(beatUniform, Double(TravellingWave.reducedBeat(beat, period: look.beatPeriod)))
    }

    /// Writes `u_reach`, the basin's outer radius (`rippleReach(level:)`). Cost: O(1).
    @MainActor
    static func setReach(_ program: ShaderProgram, reach: Double) {
        program.setIfPresent(reachUniform, reach)
    }

    /// Writes the crown flags `u_crowns` (17 entries; missing or non-finite entries 0, so an unknown crown draws dim,
    /// never a false glow). Cost: O(1).
    @MainActor
    static func setCrowns(_ program: ShaderProgram, flags: [Float]) {
        setFloatArray(program, crownsUniform, padded(flags, count: crownSlots))
    }

    /// Writes the slab flags `u_lids` (8 entries; missing or non-finite entries 0, so an unknown slab draws clear).
    /// Cost: O(1).
    @MainActor
    static func setLids(_ program: ShaderProgram, flags: [Float]) {
        setFloatArray(program, lidsUniform, padded(flags, count: lidSlots))
    }

    /// Writes one emitter's `u_emitter` = (mode count `modes`, level sign `sign` clamped to −1 … 1). Cost: O(1).
    @MainActor
    static func setEmitter(_ program: ShaderProgram, modes: Int, sign: Int) {
        program.setIfPresent(emitterUniform, SIMD2<Float>(Float(max(modes, 0)), Float(min(max(sign, -1), 1))))
    }

    /// Writes `u_pump`, the pump used (0 or more). Cost: O(1).
    @MainActor
    static func setPump(_ program: ShaderProgram, used: Int) {
        program.setIfPresent(pumpUniform, Double(max(used, 0)))
    }

    /// Writes the backdrop frame: `u_centre` (pixels) and `u_halfDiagonal` (pixels). Cost: O(1).
    @MainActor
    static func setBackdropFrame(_ program: ShaderProgram, centre: SIMD2<Float>, halfDiagonal: Float) {
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
    }

    /// Writes the highlight uniforms of one highlight-variant draw (R03-G07-06): `u_highlight`, `u_highlightCode` and
    /// `u_highlightCodeHigh` through `HighlightUniforms.set(_:strength:codes:)` (strength reduced to 0 … 1; all three
    /// written on every call, so no draw inherits a previous draw's highlight; skipped where the program lacks them,
    /// as in classes 0 … 6). Cost: O(1).
    @MainActor
    static func setHighlight(_ program: ShaderProgram, strength: Double, codes: ClosedRange<Int>) {
        HighlightUniforms.set(program, strength: strength, codes: codes)
    }

    /// Writes `u_mvp` and `u_eye`. Cost: O(1).
    @MainActor
    static func setCamera(_ program: ShaderProgram, mvp: [Float], eye: SIMD3<Float>) {
        LitProgramUniforms.setCamera(program, mvp: mvp, eye: eye)
    }

    /// `values` cut or padded with 0 to `count` entries, non-finite entries 0. Cost: O(count). Deterministic.
    static func padded(_ values: [Float], count: Int) -> [Float] {
        var result: [Float] = Array(repeating: 0, count: max(count, 0))
        for (slot, value) in values.prefix(result.count).enumerated() { result[slot] = value.isFinite ? value : 0 }
        return result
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
