// PolarWaveglassShaders — feature R03-G09-05 T-R03G0905-006 (agent C) (FR-R03G0905-001 … 009; research D1 … D6;
// plan §Boundary APIs, §Numeric stability; contracts/look.md §Polar Waveglass (iOS)). The GLSL ES 3.00 sources of the
// lit Polar Waveglass drawing: the shared vertex stage `LitProgramUniforms.vertex` (world-space meshes; `v_normal`,
// `v_toViewer`, `v_uv`, `v_world`), the polar radius rule `pw_rho` (research D4, twin
// `WaveglassPartCodes.rho(x:y:radii:reach:)`), one shading function `pw_shade` that mirrors the CPU twin
// `WaveglassShading` term by term, one fragment program per program class chosen by `#define PW_PROGRAM` (0 frame,
// 1 shards, 2 disk, 3 lenses, 4 gates, 5 rim) and the backdrop (class 6): a full-screen quad shaded by `pw_backdrop`
// (the radial gradient of `vc/radial.glsl` around the projected disk centre, `RadialBackdropFrame`, with the palette's
// inner colour). Look values, the radii and reach, the bead, gate and shard states, the solved gain, the variety and
// the beat are uniforms, never defines, so a tier change, a beat or a setting change recompiles nothing.
//
// Names: GLSL ES 3.00 reserves every identifier that starts with "gl_" and every macro that starts with "GL_", so the
// game prefix is `pw_` / `PW_`.
//
// The shading, in linear light (base = vc_litBase(n, v, key, keyI, sky, ground), spec = vc_litSpecular(n, v, key,
// specPow, specI) as a grey vector, lit = albedo · base; class numbers are `WaveglassPartClass.rawValue`; research D3;
// twin `WaveglassShading.linear`; probe T-002):
// - metal (frame, idle gates, locks, fixed marks, codes past a count): capLuminance(steel · lit + spec, metalCap);
// - disk: capLuminance(vc_glassColour(frosted, albedo, base, spec, n, v, rimPower, rimIntensity, film of thickness
//   filmMin + (filmMax − filmMin) · ρ at filmIndex with strength filmShare, edge power
//   `WaveglassShading.filmEdgePower`), glassCap) (research D5; see "Film" below);
// - lensGlass (a turning lens's centre sphere and adjustable marks): capLuminance(vc_glassColour(frosted, …, no film),
//   lensCap);
// - pointer: capLuminance(frosted · (lit + pointerCore) + spec, lensCap);
// - rim: rimColour · (lit + rimGain(ρ) · g) + spec (uncapped: the solved rim feeds the glow), rimGain(ρ) = (rimBase +
//   rimSpan · ρ) · (solved ? solvedGain : 1) (`WaveglassLook.rimGain(rho:solved:)`; the solved factor is applied on
//   the CPU into `u_rim.z`);
// - beadHeld: gold · (lit + beadCore · g) + spec (uncapped);
// - beadMisplaced: capLuminance(amber · (lit + beadCore) + spec, warnCap) (no shimmer);
// - beadStray and shardCrossed: capLuminance(vc_glassTint(steel, red, warnTint) · lit + spec, warnCap);
// - gateHeld: cyan · (lit + gateCore) + spec (uncapped);
// - shardFrost: capLuminance(frost · lit + spec, metalCap);
// with g = vc_travellingGain(1, shimmerAmplitude · variety.shimmer, WaveglassShading.shimmerLength, rhythmAmplitude,
// θ ÷ 2π, beat, beatPeriod) (twin `WaveglassShading.shimmer(position:look:variety:beat:)`; the variety products are
// formed on the CPU in Double, then written as Float into `u_wave`); only rim and beads take the shimmer;
// - then the shared fit `vc_fitLuminance` (twin `LitShading.fitted`) and the sRGB encoding `vc_srgbEncode` (twin
//   `LitShading.encode`);
// - backdrop: vc_radialGradient(q, inner, outer, radius, falloff) of the palette's gradient (twin
//   `RadialGradient.color(at:)`), then the sRGB encoding only (twin `WaveglassShading.backdrop(q:look:palette:)`);
//   q = `vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal)`.
// Constants have one owner, `WaveglassShading`: every colour, the albedo, every cap and the glass rim are interpolated
// into the source from its static lets; the code scales come from `WaveglassPartCodes`, the array sizes from
// `WaveglassStateUniforms` and `PolarWaveglassLevel.spokes`; the look's values are uniforms written by
// `setLookUniforms`. The file holds no shading literal of its own.
//
// The polar radius rule (research D4): θ = atan(y, x) of the world position reduced to [0, 2π); u = 24 θ ÷ 2π;
// j = min(⌊u⌋, 23); t = u − j; r = (1 − t) · r(j) + t · r((j + 1) mod 24); ρ = clamp(r ÷ reach, 0, 1). A point with
// x² + y² < 1e-8 takes r(0) (so atan never sees (0, 0)) and the shimmer position 0. The reach is at least 17 radius
// units for a valid level; the source divides by max(reach, 1) so a zero uniform never divides by zero.
//
// Film: the edge power is `WaveglassShading.filmEdgePower` (0 today). GLSL ES leaves pow(0, 0) undefined (a face-on
// fragment has 1 − cosθ = 0), so while that constant is 0 `vc_glassColour` is called without its film (strength 0,
// edge power 1: its sheen term is exactly 0) and the film is added here with the edge factor 1, the value Foundation's
// pow(x, 0) gives for every x: the same sum, term by term, with no undefined power. For any other value the shared
// glass applies the film with that edge power itself. Only shared terms are used (`vc_litNormalize`, `vc_thinFilm`).
//
// Decoding (research D1, D2): shards `vc_vertexCode(v_uv.x, shardScale)` s + 1 is shard s (1 ≤ code ≤ shard count),
// shardCrossed while `u_shards[s]` is 1, else shardFrost; gates `vc_vertexCode(v_uv.x, gateScale)` g + 1 is gate g
// (1 ≤ code ≤ gate count), gateHeld while `u_gates[g]` is 1, else metal; lenses `vc_vertexCode(v_uv.x, lensScale)` 0
// the centre (lensGlass while the twist turns, `u_lens.x`, else the lock, metal), 1 the pointer, 2 the petal marks
// (lensGlass while the petal dial turns, `u_lens.y`), 3 the amplitude marks (`u_lens.z`); rim
// `vc_vertexCode(v_uv.x, rimScale)` 0 the tube (rim), c + 1 the bead of the c-th crest (1 ≤ code ≤ crest count) whose
// state `u_beads[c]` is 0 held, 1 misplaced, 2 stray. A code 0 of the gates or shards, and any code past its count
// (`u_counts`: crests, gates, shards of the drawn snapshot), is metal. An uncoded part (`VertexCode.uncoded`, all code
// 0) draws the rim all tube, the lenses all centre, the gates and shards all metal: never a false bead or gate glow.
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `shadingFunction` and its own `main` and expands the result with `expanded(_:named:)`; `pw_shade` takes ρ and the
// shimmer position as arguments, so a parity test passes literals while the programs pass `pw_rho(v_world)` and
// `pw_position(v_world)`. No `#version` line: the shader library adds it. The programs are handed to `LitPartDrawing`
// pre-expanded against `ShaderBundle.visualCoreIncludes`, because `ShaderMeshRenderer` expands with an empty library;
// a program whose expansion fails keeps its include lines, so its build throws and the drawing falls back to the flat
// picture.
//
// Numeric guards (plan §Numeric stability): vectors are normalised by the shared `vc_litNormalize` and
// `vc_rimEmission`; the luminance cap divides by max(Y, 1e-5) inside `vc_capLuminance`; the wave reduces its phase with
// `fract`; the backdrop divides by max(u_halfDiagonal, 1e-6); codes are clamped by the shared decode and every array
// index into its array; ρ is clamped to 0 … 1; the colour is clamped to 0 … 1 by the encoding.
//
// Uniform budget (spec §Portability): the four state arrays are 24 + 12 + 12 + 24 = 72 float vectors at worst packing
// beyond the shared ones; with the six light uniforms, `u_reach`, `u_rimColour`, `u_rim`, `u_wave`, `u_film`, `u_core`,
// `u_warn`, `u_beat`, `u_counts`, `u_lens` and the three backdrop uniforms a part program declares at most 91 fragment
// vectors, inside the ES 3.0 minimum of 224 (the vertex stage adds `u_mvp` and `u_eye`, 5 vectors).
//
// Highlight — feature R03-G09-06 T-R03G0906-023 (agent F) (US3; data-model.md §WaveglassShading highlight,
// §Highlight coverage; contracts/interaction.md §PolarWaveglassExperience (iOS)): four more program classes draw a
// highlighted part: `lensesHighlightProgram` 7, `gatesHighlightProgram` 8, `shardsHighlightProgram` 9 and
// `rimHighlightProgram` 10, the lenses, gates, shards and rim sources with `#define PW_HIGHLIGHT` after their
// `PW_PROGRAM` 3, 4, 1, 5. Only those four sources carry the highlight text (`highlightFunction` and the extra lines
// of `partMain(highlight:)`, each inside `#ifdef PW_HIGHLIGHT`): they include `vc/highlight.glsl` and
// `vc/saturate.glsl`, declare `u_highlight`, `u_highlightCode` and `u_highlightCodeHigh` (`HighlightUniforms`, the
// code-range form) and add the six-argument overloads `pw_shadeLinear(…, hl)` and `pw_shade(…, hl)`, the twin of
// `WaveglassShading.linear(…, highlight:)` term by term: s = min(hl, 1); every capped class (metal, disk, lensGlass,
// pointer, beadMisplaced, beadStray, shardCrossed, shardFrost) adds s · role before its cap, which rises to
// `SelectionHighlight.raisedCap` (max(cap, 0.40)); rim, beadHeld and gateHeld add s · role to the unhighlighted colour
// and pass it through `vc_saturatedIfWhite` (twin `LitShading.saturatedIfWhite`); the roles are
// `WaveglassShading.highlightRole`'s (steel, frosted, `u_rimColour`, gold, amber, the warning tint, cyan, frost);
// hl ≤ 0 is the five-argument function. A fragment's strength is `vc_highlightCoveredRange(u_highlight,
// u_highlightCode, u_highlightCodeHigh, code)` with code the fragment's decoded part code (lenses ÷ 8, gates and rim
// ÷ 16, shards ÷ 32). The base sources 0 … 6 are byte for byte the R03-G09-05 text (no define, no highlight line), so
// their programs, the five lit stills with nothing selected and the look digest are unchanged; 7 … 10 are appended to
// `programOrder` and to the program table.
//
// Clues — feature R03-G09-07 T-R03G0907-017 (agent F) (FR-R03G0907-008; US4; clarification 1; research D4, D9; plan
// §Per-fragment clue, §Celebration; contracts/guide.md §PolarWaveglassExperience (iOS)): six more variant classes draw
// the shards, gates and rim parts while the clues are on: `shardsClueProgram` 11, `gatesClueProgram` 12 and
// `rimClueProgram` 13 (`PW_PROGRAM` 1, 4, 5 with `#define PW_CLUE`), and `shardsClueHighlightProgram` 14,
// `gatesClueHighlightProgram` 15 and `rimClueHighlightProgram` 16 (with `PW_HIGHLIGHT` and `PW_CLUE`; the lenses carry
// no clue, so they have no clue variant). Only these six sources carry the clue text (`clueDeclarations` and
// `clueEnding(highlight:)`, each inside `#ifdef PW_CLUE`): the include of `vc/clue3d.glsl`, the four
// `SurfaceClueUniforms` uniforms (`u_clueOn`, `u_clueShape`, `u_cluePattern`, `u_clueCell`) and the end of `main`: the
// linear colour `pw_shadeLinear(…)` (with the covered highlight strength of the fragment's code in 14 … 16, the gate of
// 8, 9, 10; hs ≤ 0 is the five-argument colour) is multiplied, only while `u_clueOn > 0.5` and the fragment carries a
// mark, by 1 − darkening · vc_clueSurface(v_world, n̂, u_clueCell, shape, pattern, antialias) with n̂ =
// vc_litNormalize(v_normal), darkening and antialias `PolarClueSet.darkening` (0.45) and `.antialias` (0.08), after the
// class cap and before `pw_fitEncode`. Each variant takes its glyph per fragment from the state array its base program
// already reads, so it ignores `u_clueShape` and `u_cluePattern` (declared for the shared writer; the compiler removes
// them): a rim fragment of code c + 1 (1 ≤ code ≤ crest count) circle solid while `u_beads[c]` < 0.5 (held), circle
// stripes while < 1.5 (misplaced), circle crosshatch otherwise (stray); a gate fragment of code g + 1 (1 ≤ code ≤ gate
// count) diamond solid while `u_gates[g]` > 0.5 (holds), diamond stripes otherwise; a shard fragment of code s + 1 (1 ≤
// code ≤ shard count) hexagon crosshatch while `u_shards[s]` > 0.5 (crossed), hexagon dots otherwise
// (`PolarClueSet.mark(.beadHeld)` … `.shardCrossed` as `ClueShape` and `CluePattern` raw values interpolated into the
// source). Code 0 (the rim tube, an uncoded gate or shard vertex) and a code past its count (drawn metal) carry none.
// Classes 0 … 10 are built from exactly the R03-G09-06 text (no clue text at all), so their sources are byte-equal and
// the stills unchanged; 11 … 16 are appended to `programOrder` and to the program table. The solve celebration rewrites
// `u_rim` (the solved factor `u_rim.z` × factor) and `u_core` (bead core and gate core × factor, the pointer core
// unchanged) after the look (`setCelebration(_:look:solved:factor:)`); factor 1 writes the look's values.
#if os(iOS)
import PolarWaveglassCore
import PolarWaveglassScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL sources and uniform names of the lit Polar Waveglass drawing (see the file header).
///
/// Cost: the sources are built once (cached); every writer is O(1) or O(array size). Deterministic: no time,
/// randomness or global state is read.
enum PolarWaveglassShaders {
    // MARK: Program classes

    /// Program class of the frame part (`PW_PROGRAM` 0): lit steel metal.
    static let frameProgram: Int = 0
    /// Program class of the shards part (`PW_PROGRAM` 1): red where the rim crosses the band, dark frost otherwise.
    static let shardsProgram: Int = 1
    /// Program class of the disk part (`PW_PROGRAM` 2): frosted glass whose film thickness follows ρ(θ).
    static let diskProgram: Int = 2
    /// Program class of lens parts (`PW_PROGRAM` 3): pale glass or metal by dial, the soft white pointer.
    static let lensesProgram: Int = 3
    /// Program class of the gates part (`PW_PROGRAM` 4): pale cyan emissive where the gate holds, metal otherwise.
    static let gatesProgram: Int = 4
    /// Program class of the rim part (`PW_PROGRAM` 5): the emissive tube by ρ with the shimmer, the crest beads.
    static let rimProgram: Int = 5
    /// Program class of the full-screen backdrop quad (its own vertex and fragment stage).
    static let backdropProgram: Int = 6

    /// The part program classes 0 … 5 in `PW_PROGRAM` order.
    static let partPrograms: [Int] = [frameProgram, shardsProgram, diskProgram, lensesProgram, gatesProgram,
                                      rimProgram]

    /// Program class of a highlighted lens part (R03-G09-06: `PW_PROGRAM` 3 with `PW_HIGHLIGHT`; the twist's codes
    /// 0 … 1, the petal marks' code 2 or the amplitude marks' code 3).
    static let lensesHighlightProgram: Int = 7
    /// Program class of the highlighted gates part (`PW_PROGRAM` 4 with `PW_HIGHLIGHT`; one gate by its code g + 1).
    static let gatesHighlightProgram: Int = 8
    /// Program class of the highlighted shards part (`PW_PROGRAM` 1 with `PW_HIGHLIGHT`; one shard by its code s + 1).
    static let shardsHighlightProgram: Int = 9
    /// Program class of the highlighted rim part (`PW_PROGRAM` 5 with `PW_HIGHLIGHT`; one crest bead by its code
    /// c + 1).
    static let rimHighlightProgram: Int = 10

    /// The highlight variant classes 7, 8, 9, 10 (R03-G09-06).
    static let highlightPrograms: [Int] = [lensesHighlightProgram, gatesHighlightProgram, shardsHighlightProgram,
                                           rimHighlightProgram]

    // T-R03G0907-017: the clue variants.

    /// Program class of the shards part while the clues are on (R03-G09-07: `PW_PROGRAM` 1 with `PW_CLUE`; hexagon
    /// dots on a clear shard, hexagon crosshatch on a crossed one).
    static let shardsClueProgram: Int = 11
    /// Program class of the gates part while the clues are on (`PW_PROGRAM` 4 with `PW_CLUE`; diamond solid on a
    /// holding gate, diamond stripes on the others).
    static let gatesClueProgram: Int = 12
    /// Program class of the rim part while the clues are on (`PW_PROGRAM` 5 with `PW_CLUE`; circle solid, stripes or
    /// crosshatch on a held, misplaced or stray bead; none on the tube).
    static let rimClueProgram: Int = 13
    /// Program class of the highlighted shards part while the clues are on (`PW_PROGRAM` 1 with `PW_HIGHLIGHT` and
    /// `PW_CLUE`).
    static let shardsClueHighlightProgram: Int = 14
    /// Program class of the highlighted gates part while the clues are on (`PW_PROGRAM` 4 with `PW_HIGHLIGHT` and
    /// `PW_CLUE`).
    static let gatesClueHighlightProgram: Int = 15
    /// Program class of the highlighted rim part while the clues are on (`PW_PROGRAM` 5 with `PW_HIGHLIGHT` and
    /// `PW_CLUE`).
    static let rimClueHighlightProgram: Int = 16

    /// The clue variant classes 11 … 16 (R03-G09-07).
    static let cluePrograms: [Int] = [shardsClueProgram, gatesClueProgram, rimClueProgram, shardsClueHighlightProgram,
                                      gatesClueHighlightProgram, rimClueHighlightProgram]

    /// The draw order of the program classes (plan §Context lifecycle): the backdrop first (depth writes off), then
    /// frame, shards, disk, lenses, gates and rim (every part is opaque and depth tested); then (R03-G09-06) the
    /// highlight variants of the lenses, gates, shards and rim (a variant draws only the one highlighted part); then
    /// (R03-G09-07) the clue variants 11 … 16 (empty while the clues are off, so the drawn classes are the R03-G09-06
    /// ones).
    static let programOrder: [Int] = [backdropProgram, frameProgram, shardsProgram, diskProgram, lensesProgram,
                                      gatesProgram, rimProgram, lensesHighlightProgram, gatesHighlightProgram,
                                      shardsHighlightProgram, rimHighlightProgram, shardsClueProgram,
                                      gatesClueProgram, rimClueProgram, shardsClueHighlightProgram,
                                      gatesClueHighlightProgram, rimClueHighlightProgram]

    /// The program class of a part kind: frame → frame, shards → shards, disk → disk, lens → lenses, gates → gates,
    /// rim → rim. Cost: O(1). Deterministic.
    static func program(of kind: PolarPartKind) -> Int {
        switch kind {
        case .frame: return frameProgram
        case .shards: return shardsProgram
        case .disk: return diskProgram
        case .lens: return lensesProgram
        case .gates: return gatesProgram
        case .rim: return rimProgram
        }
    }

    /// The highlight variant of program class `program` (R03-G09-06): lenses 3 → 7, gates 4 → 8, shards 1 → 9,
    /// rim 5 → 10; (R03-G09-07) shards clue 11 → 14, gates clue 12 → 15, rim clue 13 → 16; every other class (frame,
    /// disk, backdrop, a highlight variant) unchanged. Cost: O(1). Deterministic.
    static func highlightVariant(of program: Int) -> Int {
        switch program {
        case lensesProgram: return lensesHighlightProgram
        case gatesProgram: return gatesHighlightProgram
        case shardsProgram: return shardsHighlightProgram
        case rimProgram: return rimHighlightProgram
        // T-R03G0907-017: the clue variants keep their clue.
        case shardsClueProgram: return shardsClueHighlightProgram
        case gatesClueProgram: return gatesClueHighlightProgram
        case rimClueProgram: return rimClueHighlightProgram
        default: return program
        }
    }

    /// The clue variant of program class `program` (R03-G09-07 research D9): shards 1 → 11, gates 4 → 12, rim 5 → 13,
    /// shards highlight 9 → 14, gates highlight 8 → 15, rim highlight 10 → 16; every other class (frame, disk, lenses,
    /// the lenses highlight, backdrop, a clue variant) unchanged, since only the shards, gates and rim carry a clue.
    /// Cost: O(1). Deterministic.
    static func clueVariant(of program: Int) -> Int {
        switch program {
        case shardsProgram: return shardsClueProgram
        case gatesProgram: return gatesClueProgram
        case rimProgram: return rimClueProgram
        case shardsHighlightProgram: return shardsClueHighlightProgram
        case gatesHighlightProgram: return gatesClueHighlightProgram
        case rimHighlightProgram: return rimClueHighlightProgram
        default: return program
        }
    }

    /// The `PW_PROGRAM` of class `program`: a highlight or clue variant shades as its base class (9, 11, 14 → 1;
    /// 7 → 3; 8, 12, 15 → 4; 10, 13, 16 → 5); every other class is its own. Cost: O(1). Deterministic.
    static func baseProgram(of program: Int) -> Int {
        switch program {
        case lensesHighlightProgram: return lensesProgram
        case gatesHighlightProgram, gatesClueProgram, gatesClueHighlightProgram: return gatesProgram
        case shardsHighlightProgram, shardsClueProgram, shardsClueHighlightProgram: return shardsProgram
        case rimHighlightProgram, rimClueProgram, rimClueHighlightProgram: return rimProgram
        default: return program
        }
    }

    /// Whether class `program` defines `PW_HIGHLIGHT` (7, 8, 9, 10 and, R03-G09-07, 14, 15, 16). Cost: O(1).
    /// Deterministic.
    static func isHighlightVariant(_ program: Int) -> Bool {
        highlightPrograms.contains(program) || program == shardsClueHighlightProgram
            || program == gatesClueHighlightProgram || program == rimClueHighlightProgram
    }

    /// Whether class `program` defines `PW_CLUE` (11 … 16; R03-G09-07). Cost: O(1). Deterministic.
    static func isClueVariant(_ program: Int) -> Bool {
        cluePrograms.contains(program)
    }

    // MARK: Uniform names

    /// `mat4` projection · view (world-space meshes: the model is the identity), `LitProgramUniforms.mvpUniform`.
    static let mvpUniform: String = LitProgramUniforms.mvpUniform
    /// `vec3` world position of the camera, `LitProgramUniforms.eyeUniform`.
    static let eyeUniform: String = LitProgramUniforms.eyeUniform
    /// `float[24]` the rim radii r(j) in radius units (`WaveglassStateUniforms.radii`).
    static let radiiUniform: String = "u_radii"
    /// `float` the level's reach in radius units (`WaveglassStateUniforms.reach`).
    static let reachUniform: String = "u_reach"
    /// `vec3` the linear rim colour of the palette (`WaveglassLook.rimColour(_:)`).
    static let rimColourUniform: String = "u_rimColour"
    /// `vec3` the rim gain (`WaveglassLook.rimBase`, `rimSpan`, and `solvedGain` when solved, else 1).
    static let rimUniform: String = "u_rim"
    /// `vec4` the shimmer (`WaveglassShading.shimmerLength(look:variety:)`, `shimmerAmplitude` · shimmer,
    /// `rhythmAmplitude`, `beatPeriod`).
    static let waveUniform: String = "u_wave"
    /// `float[12]` the bead states (`WaveglassStateUniforms.beads`: 0 held, 1 misplaced, 2 stray; padding 0).
    static let beadsUniform: String = "u_beads"
    /// `float[12]` the gate flags (`WaveglassStateUniforms.gates`: 1 holds, 0 otherwise and padding).
    static let gatesUniform: String = "u_gates"
    /// `float[24]` the shard flags (`WaveglassStateUniforms.shards`: 1 crossed, 0 otherwise and padding).
    static let shardsUniform: String = "u_shards"
    /// `vec4` the film (`WaveglassLook.filmMin`, `filmMax` in nm, `filmIndex`, `filmShare`).
    static let filmUniform: String = "u_film"
    /// `vec3` the emissive cores (`WaveglassLook.beadCore`, `gateCore`, `pointerCore`).
    static let coreUniform: String = "u_core"
    /// `float` the red share of a stray bead and a crossed shard (`WaveglassLook.warnTint`).
    static let warnUniform: String = "u_warn"
    /// `float` the beat, 0 … beatPeriod − 1; 0 under Reduce Motion.
    static let beatUniform: String = "u_beat"
    /// `vec3` the drawn snapshot's counts (crests, gates, shards): a code past its count draws metal.
    static let countsUniform: String = "u_counts"
    /// `vec3` the drawn lens's dial flags (twist, petals, amplitude adjustable: 1, else 0; `PolarLensRecord`); per lens
    /// draw.
    static let lensUniform: String = "u_lens"
    /// `vec2` the backdrop centre in framebuffer pixels: the projected disk centre (the origin).
    static let centreUniform: String = RadialBackdropFrame.centreUniform
    /// `float` half the framebuffer diagonal in pixels (q = 1 there).
    static let halfDiagonalUniform: String = RadialBackdropFrame.halfDiagonalUniform
    /// `vec3` linear inner colour of the palette's backdrop, `RadialGradient.uniforms.inner`.
    static let backdropInnerUniform: String = "u_inner"
    /// `vec3` linear outer colour of the backdrop, `RadialGradient.uniforms.outer`.
    static let backdropOuterUniform: String = "u_outer"
    /// `vec2` the backdrop's (radius, falloff), `RadialGradient.uniforms.shape`.
    static let backdropShapeUniform: String = "u_radial"
    /// `float` the highlight strength of the drawn part, 0 … 1 (R03-G09-06; `HighlightUniforms.strength`); declared
    /// only by the highlight variants 7 … 10.
    static let highlightUniform: String = HighlightUniforms.strength
    /// `float` the first part code the highlight covers (R03-G09-06; `HighlightUniforms.code`); declared only by the
    /// highlight variants 7 … 10.
    static let highlightCodeUniform: String = HighlightUniforms.code
    /// `float` the last part code the highlight covers (R03-G09-06; `HighlightUniforms.codeHigh`); declared only by
    /// the highlight variants 7 … 10.
    static let highlightCodeHighUniform: String = HighlightUniforms.codeHigh
    // T-R03G0907-017: the clue uniforms of the clue variants.
    /// `float` the clue switch of a clue-class draw, 1 or 0 (R03-G09-07; `SurfaceClueUniforms.on`); declared only by
    /// the clue variants 11 … 16.
    static let clueOnUniform: String = SurfaceClueUniforms.on
    /// `int` the `ClueShape` raw value of the draw (`SurfaceClueUniforms.shape`); declared only by the clue variants
    /// 11 … 16, which choose the mark per fragment from the state arrays and ignore it (the compiler removes it).
    static let clueShapeUniform: String = SurfaceClueUniforms.shape
    /// `int` the `CluePattern` raw value of the draw (`SurfaceClueUniforms.pattern`); declared only by the clue
    /// variants 11 … 16, which ignore it as `clueShapeUniform`.
    static let cluePatternUniform: String = SurfaceClueUniforms.pattern
    /// `float` the clue cell size in world units (`SurfaceClueUniforms.cell`): `PolarClueSet.cell` of the part's kind
    /// (beads 0.16, gates 0.07, shards 0.06); declared only by the clue variants 11 … 16.
    static let clueCellUniform: String = SurfaceClueUniforms.cell

    /// The look uniforms `setLookUniforms` writes, in declaration order (the six light uniforms first).
    static let lookUniforms: [String] = [
        LitProgramUniforms.keyUniform, LitProgramUniforms.keyIntensityUniform, LitProgramUniforms.skyUniform,
        LitProgramUniforms.groundUniform, LitProgramUniforms.specularPowerUniform,
        LitProgramUniforms.specularIntensityUniform, rimColourUniform, rimUniform, waveUniform, filmUniform,
        coreUniform, warnUniform, backdropInnerUniform, backdropOuterUniform, backdropShapeUniform,
    ]

    /// The size of `u_radii`: one radius per spoke, `PolarWaveglassLevel.spokes` (24).
    static let radiusSlots: Int = PolarWaveglassLevel.spokes
    /// The size of `u_beads`: the rules maximum of crests, `WaveglassStateUniforms.maxBeads` (12).
    static let beadSlots: Int = WaveglassStateUniforms.maxBeads
    /// The size of `u_gates`: the rules maximum of gates, `WaveglassStateUniforms.maxGates` (12).
    static let gateSlots: Int = WaveglassStateUniforms.maxGates
    /// The size of `u_shards`: the rules maximum of shards, `WaveglassStateUniforms.maxShards` (24).
    static let shardSlots: Int = WaveglassStateUniforms.maxShards

    // MARK: Constants (one owner: `WaveglassShading`, `WaveglassPartCodes`)

    /// The albedo of every lit class's base term (`WaveglassShading.albedo`).
    private static var albedo: Double { WaveglassShading.albedo }
    /// The luminance cap of misplaced and stray beads and crossed shards (`WaveglassShading.warnCap`, 0.25).
    private static var warnCap: Double { WaveglassShading.cap }
    /// The luminance cap of metal and frosted shards (`WaveglassShading.metalCap`, 0.07).
    private static var metalCap: Double { WaveglassShading.metalCap }
    /// The luminance cap of the disk glass (`WaveglassShading.glassCap`, 0.12).
    private static var glassCap: Double { WaveglassShading.glassCap }
    /// The luminance cap of the lens glass and pointer (`WaveglassShading.lensCap`, 0.10).
    private static var lensCap: Double { WaveglassShading.lensCap }
    /// The rim falloff exponent of the glass (`WaveglassShading.rimPower`).
    private static var rimPower: Double { WaveglassShading.rimPower }
    /// The rim-emission intensity of the glass (`WaveglassShading.rimIntensity`).
    private static var rimIntensity: Double { WaveglassShading.rimIntensity }
    /// The film edge power of the disk (`WaveglassShading.filmEdgePower`, 0).
    private static var filmEdgePower: Double { WaveglassShading.filmEdgePower }
    /// The code scale of the rim part (`WaveglassPartCodes.rimScale`, 16).
    private static var rimScale: Int { WaveglassPartCodes.rimScale }
    /// The code scale of the gates part (`WaveglassPartCodes.gateScale`, 16).
    private static var gateScale: Int { WaveglassPartCodes.gateScale }
    /// The code scale of the shards part (`WaveglassPartCodes.shardScale`, 32).
    private static var shardScale: Int { WaveglassPartCodes.shardScale }
    /// The code scale of lens parts (`WaveglassPartCodes.lensScale`, 8).
    private static var lensScale: Int { WaveglassPartCodes.lensScale }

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

    /// The GLSL class number of `cls` (`WaveglassPartClass.rawValue`) as source text. Cost: O(1).
    private static func cls(_ cls: WaveglassPartClass) -> String {
        "\(cls.rawValue)"
    }

    /// A `WaveglassShading` scalar as a GLSL float literal. Cost: O(1).
    private static func lit(_ value: Double) -> String {
        GLSLLiteral.float(value)
    }

    /// A `WaveglassShading` colour as a GLSL vec3 literal. Cost: O(1).
    private static func lit(_ value: SIMD3<Double>) -> String {
        GLSLLiteral.vec3(value)
    }

    /// Whether `WaveglassShading.filmEdgePower` is 0: the film's edge factor (1 − cosθ)^0 is then 1 for every cosθ,
    /// which the source writes as 1 because GLSL ES leaves pow(0, 0) undefined (see "Film" in the file header).
    private static var filmEdgeIsZero: Bool { filmEdgePower == 0 }

    /// The film strength handed to `vc_glassColour` for the disk: 0 when the film is added by `filmTerm` (edge power
    /// 0), else `u_film.w` (the shared glass then applies the edge power itself). Cost: O(1).
    private static var filmStrengthInGlass: String { filmEdgeIsZero ? "0.0" : "u_film.w" }

    /// The edge power handed to `vc_glassColour` for the disk: 1 (unused, the strength is 0) when the edge power is 0,
    /// else `WaveglassShading.filmEdgePower`. Cost: O(1).
    private static var filmEdgeInGlass: String { filmEdgeIsZero ? "1.0" : lit(filmEdgePower) }

    /// The film added after the shared glass when the edge power is 0: vc_thinFilm(cosθ, thickness, filmIndex) ·
    /// filmShare (edge factor 1); empty otherwise. Cost: O(1).
    private static var filmTerm: String {
        guard filmEdgeIsZero else { return "" }
        return """
            if (u_film.w > 0.0) {
                    float cosT = clamp(dot(vc_litNormalize(n), vc_litNormalize(v)), 0.0, 1.0);
                    glass += vc_thinFilm(cosT, thickness, u_film.z) * u_film.w;
                }

        """
    }

    /// The polar radius rule and the shimmer position (research D4, D5): `float pw_rho(vec3 world)` (twin
    /// `WaveglassPartCodes.rho(x:y:radii:reach:)`) and `float pw_position(vec3 world)` (θ ÷ 2π, 0 near the axis).
    /// Declares `u_radii` and `u_reach`. Needs `header` before it. Cost: O(1) per fragment: one atan, two reads.
    static var rhoFunction: String {
        """
        uniform float u_radii[\(radiusSlots)];
        uniform float u_reach;
        // The angle of the world point reduced to [0, 2π); -1 within 1e-4 of the axis (x² + y² < 1e-8).
        float pw_angle(vec3 world) {
            if (world.x * world.x + world.y * world.y < 1e-8) {
                return -1.0;
            }
            float tau = 6.283185307179586;
            float theta = atan(world.y, world.x);
            if (theta < 0.0) {
                theta += tau;
            }
            return theta;
        }
        // ρ = clamp(r(θ) ÷ reach, 0, 1), r linear in angle between the \(radiusSlots) spokes (the outline's rule).
        float pw_rho(vec3 world) {
            float theta = pw_angle(world);
            float r = u_radii[0];
            if (theta >= 0.0) {
                float u = float(\(radiusSlots)) * theta / 6.283185307179586;
                int j = min(int(floor(u)), \(radiusSlots - 1));
                float t = u - float(j);
                int k = j + 1 == \(radiusSlots) ? 0 : j + 1;
                r = (1.0 - t) * u_radii[j] + t * u_radii[k];
            }
            return clamp(r / max(u_reach, 1.0), 0.0, 1.0);
        }
        // The shimmer position θ ÷ 2π, counter-clockwise from spoke 0; 0 near the axis.
        float pw_position(vec3 world) {
            float theta = pw_angle(world);
            return theta >= 0.0 ? theta / 6.283185307179586 : 0.0;
        }

        """
    }

    /// The look and state uniforms shared by every part program, `float pw_shimmer(float position)` (twin
    /// `WaveglassShading.shimmer(position:look:variety:beat:)`), `vec3 pw_shadeLinear(int cls, vec3 n, vec3 v,
    /// float rho, float position)` (the linear colour of class `cls`, `WaveglassShading.linear` term by term as the
    /// file header; the solved factor is in `u_rim.z`, the beat `u_beat`), `vec3 pw_fitEncode(vec3 linear)`,
    /// `vec3 pw_shade(…)` with the same arguments as `pw_shadeLinear` (the sRGB-encoded colour 0 … 1,
    /// `WaveglassShading.color`) and `vec3 pw_backdrop(float q)` (`WaveglassShading.backdrop(q:look:palette:)`). ρ and
    /// the position are arguments, so a parity test passes literals; the programs pass `pw_rho(v_world)` and
    /// `pw_position(v_world)`. Needs `header` before it. Cost: O(source length) to build. Deterministic.
    static var shadingFunction: String {
        let steel: String = lit(WaveglassShading.steel)
        let frosted: String = lit(WaveglassShading.frosted)
        return """
        \(LitProgramUniforms.lightDeclarations)\
        uniform vec3 u_rimColour;
        uniform vec3 u_rim;
        uniform vec4 u_wave;
        uniform vec4 u_film;
        uniform vec3 u_core;
        uniform float u_warn;
        uniform float u_beat;
        uniform vec3 u_inner;
        uniform vec3 u_outer;
        uniform vec2 u_radial;
        // The shimmer gain at position (θ ÷ 2π; `TravellingWave.gain` with core 1, research D5).
        float pw_shimmer(float position) {
            return vc_travellingGain(1.0, u_wave.y, u_wave.x, u_wave.z, position, u_beat, u_wave.w);
        }
        // The disk glass with the film of ρ, capped at glassCap (see "Film" in the Swift file header).
        vec3 pw_disk(vec3 base, vec3 spec, vec3 n, vec3 v, float rho) {
            float thickness = u_film.x + (u_film.y - u_film.x) * rho;
            vec3 glass = vc_glassColour(\(frosted), \(lit(albedo)), base, spec, n, v, \(lit(rimPower)),
                \(lit(rimIntensity)), vec3(thickness, u_film.z, \(filmStrengthInGlass)), \(filmEdgeInGlass));
        \(filmTerm)\
            return vc_capLuminance(glass, \(lit(glassCap)));
        }
        // The linear colour of class cls before the fit (`WaveglassShading.linear`, term by term).
        vec3 pw_shadeLinear(int cls, vec3 n, vec3 v, float rho, float position) {
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            vec3 lit = \(lit(albedo)) * base;
            if (cls == \(cls(.disk))) {
                return pw_disk(base, spec, n, v, rho);
            }
            if (cls == \(cls(.lensGlass))) {
                vec3 glass = vc_glassColour(\(frosted), \(lit(albedo)), base, spec, n, v, \(lit(rimPower)),
                    \(lit(rimIntensity)), vec3(0.0, u_film.z, 0.0), 1.0);
                return vc_capLuminance(glass, \(lit(lensCap)));
            }
            if (cls == \(cls(.pointer))) {
                return vc_capLuminance(\(frosted) * (lit + vec3(u_core.z)) + spec, \(lit(lensCap)));
            }
            if (cls == \(cls(.rim))) {
                float gain = (u_rim.x + u_rim.y * clamp(rho, 0.0, 1.0)) * u_rim.z;
                return u_rimColour * (lit + vec3(gain * pw_shimmer(position))) + spec;
            }
            if (cls == \(cls(.beadHeld))) {
                return \(lit(WaveglassShading.gold)) * (lit + vec3(u_core.x * pw_shimmer(position))) + spec;
            }
            if (cls == \(cls(.beadMisplaced))) {
                return vc_capLuminance(\(lit(WaveglassShading.amber)) * (lit + vec3(u_core.x))
                    + spec, \(lit(warnCap)));
            }
            if (cls == \(cls(.beadStray)) || cls == \(cls(.shardCrossed))) {
                vec3 tint = vc_glassTint(\(steel), \(lit(WaveglassShading.red)), u_warn);
                return vc_capLuminance(tint * lit + spec, \(lit(warnCap)));
            }
            if (cls == \(cls(.gateHeld))) {
                return \(lit(WaveglassShading.cyan)) * (lit + vec3(u_core.y)) + spec;
            }
            if (cls == \(cls(.shardFrost))) {
                return vc_capLuminance(\(lit(WaveglassShading.frost)) * lit + spec, \(lit(metalCap)));
            }
            return vc_capLuminance(\(steel) * lit + spec, \(lit(metalCap)));
        }
        // A linear colour fitted (the shared `vc_fitLuminance`, twin of `LitShading.fitted`) and sRGB-encoded.
        vec3 pw_fitEncode(vec3 linear) {
            return vc_srgbEncode(vc_fitLuminance(linear));
        }
        // The sRGB-encoded colour 0 … 1 (`WaveglassShading.color`).
        vec3 pw_shade(int cls, vec3 n, vec3 v, float rho, float position) {
            return pw_fitEncode(pw_shadeLinear(cls, n, v, rho, position));
        }
        // The sRGB-encoded backdrop 0 … 1 at distance q (`WaveglassShading.backdrop(q:look:palette:)`: no fit).
        vec3 pw_backdrop(float q) {
            return vc_srgbEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
        }

        """
    }

    /// The highlighted cap of a class whose unhighlighted cap is `cap`: `SelectionHighlight.raisedCap(cap)`
    /// (max(cap, 0.40); R03-G09-06), as `WaveglassShading.linear(…, highlight:)` uses it. Cost: O(1).
    /// Deterministic.
    static func raisedCap(_ cap: Double) -> Double {
        SelectionHighlight<Int>.raisedCap(cap)
    }

    /// The highlight shading of the variants 7 … 10 (R03-G09-06; after `shadingFunction`, all of it inside
    /// `#ifdef PW_HIGHLIGHT`): the `vc/highlight.glsl` and `vc/saturate.glsl` includes, `vec3 pw_diskGlass(…)` (the
    /// disk glass of `pw_disk` before its cap, `WaveglassShading.diskGlass`), `vec3 pw_shadeLinear(int cls, vec3 n,
    /// vec3 v, float rho, float position, float hl)` (`WaveglassShading.linear(…, highlight:)`, term by term; hl ≤ 0
    /// is the five-argument function) and `vec3 pw_shade(…, float hl)` (`WaveglassShading.color(…, highlight:)`).
    /// A parity test may append it after `shadingFunction` with its own `#define PW_HIGHLIGHT`. Cost: O(source
    /// length) to build. Deterministic.
    static var highlightFunction: String {
        let steel: String = lit(WaveglassShading.steel)
        let frosted: String = lit(WaveglassShading.frosted)
        return """
        #ifdef PW_HIGHLIGHT
        #include "vc/highlight.glsl"
        #include "vc/saturate.glsl"
        // R03-G09-06: the disk glass with the film of ρ before its cap (`WaveglassShading.diskGlass`).
        vec3 pw_diskGlass(vec3 base, vec3 spec, vec3 n, vec3 v, float rho) {
            float thickness = u_film.x + (u_film.y - u_film.x) * rho;
            vec3 glass = vc_glassColour(\(frosted), \(lit(albedo)), base, spec, n, v, \(lit(rimPower)),
                \(lit(rimIntensity)), vec3(thickness, u_film.z, \(filmStrengthInGlass)), \(filmEdgeInGlass));
        \(filmTerm)\
            return glass;
        }
        // R03-G09-06: the linear colour of class cls with highlight strength hl (`WaveglassShading.linear(…,
        // highlight:)`, term by term): s = min(hl, 1) times the class's role is added before the cap, a capped class's
        // cap rises to max(cap, 0.40), and rim, beadHeld and gateHeld show their role at full saturation when the sum
        // would draw white (`vc_saturatedIfWhite`); hl <= 0 is exactly the five-argument function.
        vec3 pw_shadeLinear(int cls, vec3 n, vec3 v, float rho, float position, float hl) {
            if (!(hl > 0.0)) {
                return pw_shadeLinear(cls, n, v, rho, position);
            }
            float s = min(hl, 1.0);
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            vec3 lit = \(lit(albedo)) * base;
            if (cls == \(cls(.disk))) {
                return vc_capLuminance(pw_diskGlass(base, spec, n, v, rho) + \(frosted) * s,
                    \(lit(raisedCap(glassCap))));
            }
            if (cls == \(cls(.lensGlass))) {
                vec3 glass = vc_glassColour(\(frosted), \(lit(albedo)), base, spec, n, v, \(lit(rimPower)),
                    \(lit(rimIntensity)), vec3(0.0, u_film.z, 0.0), 1.0);
                return vc_capLuminance(glass + \(frosted) * s, \(lit(raisedCap(lensCap))));
            }
            if (cls == \(cls(.pointer))) {
                vec3 role = \(frosted);
                return vc_capLuminance(role * (lit + vec3(u_core.z)) + spec + role * s, \(lit(raisedCap(lensCap))));
            }
            if (cls == \(cls(.rim))) {
                return vc_saturatedIfWhite(pw_shadeLinear(cls, n, v, rho, position) + u_rimColour * s, u_rimColour);
            }
            if (cls == \(cls(.beadHeld))) {
                vec3 role = \(lit(WaveglassShading.gold));
                return vc_saturatedIfWhite(pw_shadeLinear(cls, n, v, rho, position) + role * s, role);
            }
            if (cls == \(cls(.beadMisplaced))) {
                vec3 role = \(lit(WaveglassShading.amber));
                return vc_capLuminance(role * (lit + vec3(u_core.x)) + spec + role * s, \(lit(raisedCap(warnCap))));
            }
            if (cls == \(cls(.beadStray)) || cls == \(cls(.shardCrossed))) {
                vec3 role = vc_glassTint(\(steel), \(lit(WaveglassShading.red)), u_warn);
                return vc_capLuminance(role * lit + spec + role * s, \(lit(raisedCap(warnCap))));
            }
            if (cls == \(cls(.gateHeld))) {
                vec3 role = \(lit(WaveglassShading.cyan));
                return vc_saturatedIfWhite(pw_shadeLinear(cls, n, v, rho, position) + role * s, role);
            }
            if (cls == \(cls(.shardFrost))) {
                vec3 role = \(lit(WaveglassShading.frost));
                return vc_capLuminance(role * lit + spec + role * s, \(lit(raisedCap(metalCap))));
            }
            vec3 role = \(steel);
            return vc_capLuminance(role * lit + spec + role * s, \(lit(raisedCap(metalCap))));
        }
        // R03-G09-06: the sRGB-encoded colour with highlight strength hl (`WaveglassShading.color(…, highlight:)`).
        vec3 pw_shade(int cls, vec3 n, vec3 v, float rho, float position, float hl) {
            return pw_fitEncode(pw_shadeLinear(cls, n, v, rho, position, hl));
        }
        #endif

        """
    }

    /// The `main` of each part program (after `header`, the define(s), `rhoFunction`, `shadingFunction` and, in the
    /// variants, `highlightFunction`): decodes the class, ρ and the shimmer position for `PW_PROGRAM` (see the file
    /// header) and writes `vec4(pw_shade(…), 1)` (opaque). With `highlight` (the variants 7 … 10; R03-G09-06) it also
    /// declares the three highlight uniforms and, before that write, shades a covered fragment
    /// (`vc_highlightCoveredRange` of its part code) with `pw_shade(…, hs)`; both insertions sit inside
    /// `#ifdef PW_HIGHLIGHT`. Without `highlight` the text is the R03-G09-05 `main` byte for byte.
    /// Cost: O(source length) to build. Deterministic.
    static func partMain(highlight: Bool) -> String {
        partMainUniforms + (highlight ? highlightDeclarations : "") + partMainDecode
            + (highlight ? highlightGate : "") + partMainWrite
    }

    /// The highlight uniforms of the variants (inside `#ifdef PW_HIGHLIGHT`): strength, first and last covered code.
    private static var highlightDeclarations: String {
        """
        #ifdef PW_HIGHLIGHT
        uniform float \(highlightUniform);
        uniform float \(highlightCodeUniform);
        uniform float \(highlightCodeHighUniform);
        #endif

        """
    }

    /// The highlight gate of the variants (inside `#ifdef PW_HIGHLIGHT`, before the final write): the covered strength
    /// hs of the fragment's part code (0 for a program without a code) and, when hs > 0, the highlighted colour and an
    /// early return.
    private static var highlightGate: String {
        """
        #ifdef PW_HIGHLIGHT
        #if PW_PROGRAM == 1 || PW_PROGRAM == 3 || PW_PROGRAM == 4 || PW_PROGRAM == 5
            float hs = vc_highlightCoveredRange(\(highlightUniform), \(highlightCodeUniform),
                \(highlightCodeHighUniform), code);
        #else
            float hs = 0.0;
        #endif
            if (hs > 0.0) {
                color = vec4(pw_shade(cls, v_normal, v_toViewer, rho, position, hs), 1.0);
                return;
            }
        #endif

        """
    }

    /// The first piece of `partMain(highlight:)`: the per-draw state uniforms of the R03-G09-05 `main`.
    private static var partMainUniforms: String {
        """
        uniform float u_beads[\(beadSlots)];
        uniform float u_gates[\(gateSlots)];
        uniform float u_shards[\(shardSlots)];
        uniform vec3 u_counts;
        uniform vec3 u_lens;

        """
    }

    /// The second piece of `partMain(highlight:)`: the inputs, the output and the decoding of the R03-G09-05 `main`.
    private static var partMainDecode: String {
        """
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            int cls = \(cls(.metal));
            float rho = 0.0;
            float position = 0.0;
        #if PW_PROGRAM == 1
            int code = vc_vertexCode(v_uv.x, \(shardScale));
            int count = int(u_counts.z + 0.5);
            if (code > 0 && code <= count) {
                bool crossed = u_shards[clamp(code - 1, 0, \(shardSlots - 1))] > 0.5;
                cls = crossed ? \(cls(.shardCrossed)) : \(cls(.shardFrost));
            }
        #elif PW_PROGRAM == 2
            cls = \(cls(.disk));
            rho = pw_rho(v_world);
        #elif PW_PROGRAM == 3
            int code = vc_vertexCode(v_uv.x, \(lensScale));
            if (code == 0) {
                cls = u_lens.x > 0.5 ? \(cls(.lensGlass)) : \(cls(.metal));
            } else if (code == 1) {
                cls = \(cls(.pointer));
            } else if (code == 2) {
                cls = u_lens.y > 0.5 ? \(cls(.lensGlass)) : \(cls(.metal));
            } else if (code == 3) {
                cls = u_lens.z > 0.5 ? \(cls(.lensGlass)) : \(cls(.metal));
            }
        #elif PW_PROGRAM == 4
            int code = vc_vertexCode(v_uv.x, \(gateScale));
            int count = int(u_counts.y + 0.5);
            if (code > 0 && code <= count && u_gates[clamp(code - 1, 0, \(gateSlots - 1))] > 0.5) {
                cls = \(cls(.gateHeld));
            }
        #elif PW_PROGRAM == 5
            int code = vc_vertexCode(v_uv.x, \(rimScale));
            int count = int(u_counts.x + 0.5);
            position = pw_position(v_world);
            if (code == 0) {
                cls = \(cls(.rim));
                rho = pw_rho(v_world);
            } else if (code <= count) {
                int state = int(u_beads[clamp(code - 1, 0, \(beadSlots - 1))] + 0.5);
                cls = state == 0 ? \(cls(.beadHeld)) : (state == 1 ? \(cls(.beadMisplaced)) : \(cls(.beadStray)));
            }
        #endif

        """
    }

    /// The last piece of `partMain(highlight:)`: the opaque write of the R03-G09-05 `main` and its closing brace.
    private static var partMainWrite: String {
        """
            color = vec4(pw_shade(cls, v_normal, v_toViewer, rho, position), 1.0);
        }

        """
    }

    // MARK: Clue text (T-R03G0907-017)

    /// A mark's (`ClueShape`, `CluePattern`) raw values as GLSL int literals.
    private typealias ClueCodes = (shape: String, pattern: String)

    /// The (`ClueShape`, `CluePattern`) raw values of `kind`'s mark (`PolarClueSet.mark`) as GLSL int literals
    /// (R03-G09-07 research D4). Cost: O(1). Deterministic.
    private static func clueCodes(_ kind: PolarClueKind) -> ClueCodes {
        let mark: SurfaceClueMark = PolarClueSet.mark(kind)
        return ("\(mark.shape.rawValue)", "\(mark.pattern.rawValue)")
    }

    /// The clue declarations of the variants 11 … 16 (R03-G09-07; inside `#ifdef PW_CLUE`): the include of
    /// `vc/clue3d.glsl` and the four `SurfaceClueUniforms` uniforms (the variants choose the mark per fragment, so
    /// their compiler removes shape and pattern).
    private static var clueDeclarations: String {
        """
        #ifdef PW_CLUE
        #include "vc/clue3d.glsl"
        uniform float \(clueOnUniform);
        uniform int \(clueShapeUniform);
        uniform int \(cluePatternUniform);
        uniform float \(clueCellUniform);
        #endif

        """
    }

    /// The per-fragment mark of `PW_PROGRAM` 1, 4 and 5 (R03-G09-07 clarification 1; inside the clue ending, under
    /// `code > 0 && code <= count`): the shard, gate or bead state read from `u_shards`, `u_gates` or `u_beads` exactly
    /// as the base decoding reads it (crossed and holds > 0.5; a bead < 0.5 held, < 1.5 misplaced, else stray).
    private static var clueMarkSelect: String {
        let held: ClueCodes = clueCodes(.beadHeld)
        let misplaced: ClueCodes = clueCodes(.beadMisplaced)
        let stray: ClueCodes = clueCodes(.beadStray)
        let holds: ClueCodes = clueCodes(.gateHolds)
        let gateOpen: ClueCodes = clueCodes(.gateOpen)
        let clear: ClueCodes = clueCodes(.shardClear)
        let crossed: ClueCodes = clueCodes(.shardCrossed)
        return """
        #if PW_PROGRAM == 1
                    bool clueCrossed = u_shards[clamp(code - 1, 0, \(shardSlots - 1))] > 0.5;
                    clueShape = clueCrossed ? \(crossed.shape) : \(clear.shape);
                    cluePattern = clueCrossed ? \(crossed.pattern) : \(clear.pattern);
        #elif PW_PROGRAM == 4
                    bool clueHolds = u_gates[clamp(code - 1, 0, \(gateSlots - 1))] > 0.5;
                    clueShape = clueHolds ? \(holds.shape) : \(gateOpen.shape);
                    cluePattern = clueHolds ? \(holds.pattern) : \(gateOpen.pattern);
        #elif PW_PROGRAM == 5
                    float clueState = u_beads[clamp(code - 1, 0, \(beadSlots - 1))];
                    clueShape = clueState < 0.5 ? \(held.shape)
                        : (clueState < 1.5 ? \(misplaced.shape) : \(stray.shape));
                    cluePattern = clueState < 0.5 ? \(held.pattern)
                        : (clueState < 1.5 ? \(misplaced.pattern) : \(stray.pattern));
        #endif

        """
    }

    /// The clue ending of `main` in the variants 11 … 16 (R03-G09-07; see the file header): under `PW_CLUE` the linear
    /// colour (with the covered highlight strength of the fragment's code under `PW_HIGHLIGHT`; hs ≤ 0 is the
    /// five-argument colour, as the R03-G09-06 gate), darkened by 1 − darkening · coverage while `u_clueOn > 0.5` and
    /// the fragment carries a mark (1 ≤ code ≤ count), then `pw_fitEncode`; otherwise the R03-G09-06 ending
    /// (`highlightGate` when `highlight`, then the plain write). Cost: O(source length). Deterministic.
    private static func clueEnding(highlight: Bool) -> String {
        let darkening: String = lit(PolarClueSet.darkening)
        let antialias: String = lit(PolarClueSet.antialias)
        return """
        #ifdef PW_CLUE
        #ifdef PW_HIGHLIGHT
            float hs = vc_highlightCoveredRange(\(highlightUniform), \(highlightCodeUniform),
                \(highlightCodeHighUniform), code);
            vec3 lin = pw_shadeLinear(cls, v_normal, v_toViewer, rho, position, hs);
        #else
            vec3 lin = pw_shadeLinear(cls, v_normal, v_toViewer, rho, position);
        #endif
            if (\(clueOnUniform) > 0.5) {
                int clueShape = -1;
                int cluePattern = 0;
                if (code > 0 && code <= count) {

        """ + clueMarkSelect + """
                }
                if (clueShape >= 0) {
                    lin *= 1.0 - \(darkening) * vc_clueSurface(v_world, vc_litNormalize(v_normal),
                        \(clueCellUniform), clueShape, cluePattern, \(antialias));
                }
            }
            color = vec4(pw_fitEncode(lin), 1.0);
        #else

        """ + (highlight ? highlightGate : "") + """
            color = vec4(pw_shade(cls, v_normal, v_toViewer, rho, position), 1.0);
        #endif
        }

        """
    }

    /// The `main` of a clue variant (11 … 16; R03-G09-07): `clueDeclarations`, the R03-G09-05 state uniforms, the
    /// highlight uniforms when `highlight`, the R03-G09-05 decoding and `clueEnding(highlight:)`. Cost: O(source
    /// length). Deterministic.
    private static func clueMain(highlight: Bool) -> String {
        clueDeclarations + partMainUniforms + (highlight ? highlightDeclarations : "") + partMainDecode
            + clueEnding(highlight: highlight)
    }

    /// The fragment program of program class `program` (0 frame, 1 shards, 2 disk, 3 lenses, 4 gates, 5 rim):
    /// `header`, `#define PW_PROGRAM <program>`, `rhoFunction`, `shadingFunction` and the decoding
    /// `partMain(highlight: false)`, the R03-G09-05 text byte for byte; for a highlight variant 7 … 10 (R03-G09-06)
    /// `header`, `#define PW_PROGRAM <base>`, `#define PW_HIGHLIGHT`, `rhoFunction`, `shadingFunction`,
    /// `highlightFunction` and `partMain(highlight: true)`; for a clue variant 11 … 16 (R03-G09-07, T-R03G0907-017)
    /// `header`, `#define PW_PROGRAM <base>`, `#define PW_HIGHLIGHT` for 14 … 16, `#define PW_CLUE`, `rhoFunction`,
    /// `shadingFunction`, `highlightFunction` for 14 … 16 and `clueMain(highlight:)`; classes 0 … 10 keep their
    /// R03-G09-06 text. Cost: O(source length). Deterministic.
    static func fragment(program: Int) -> String {
        if isClueVariant(program) {
            let highlight: Bool = isHighlightVariant(program)
            return header + "#define PW_PROGRAM \(baseProgram(of: program))\n"
                + (highlight ? "#define PW_HIGHLIGHT\n" : "") + "#define PW_CLUE\n" + rhoFunction + shadingFunction
                + (highlight ? highlightFunction : "") + clueMain(highlight: highlight)
        }
        guard isHighlightVariant(program) else {
            return header + "#define PW_PROGRAM \(program)\n" + rhoFunction + shadingFunction
                + partMain(highlight: false)
        }
        return header + "#define PW_PROGRAM \(baseProgram(of: program))\n#define PW_HIGHLIGHT\n" + rhoFunction
            + shadingFunction + highlightFunction + partMain(highlight: true)
    }

    /// The backdrop fragment program: `header`, `rhoFunction`, `shadingFunction` and a `main` that writes
    /// `vec4(pw_backdrop(q), 1)` with q = `vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal)`.
    static var backdropFragment: String {
        header + rhoFunction + shadingFunction + """
        uniform vec2 u_centre;
        uniform float u_halfDiagonal;
        out vec4 color;
        void main() {
            float q = vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal);
            color = vec4(pw_backdrop(q), 1.0);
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
    static let vertexName: String = "polar-waveglass-lit.vert"
    /// The shader-library name of the backdrop vertex stage (diagnostics only).
    static let backdropVertexName: String = "polar-waveglass-backdrop.vert"
    /// The shader-library name of the backdrop fragment program (diagnostics only).
    static let backdropFragmentName: String = "polar-waveglass-backdrop.frag"

    /// The shader-library name of program class `program`'s fragment (diagnostics only). Cost: O(1).
    static func fragmentName(program: Int) -> String {
        switch program {
        case frameProgram: return "polar-waveglass-frame.frag"
        case shardsProgram: return "polar-waveglass-shards.frag"
        case diskProgram: return "polar-waveglass-disk.frag"
        case lensesProgram: return "polar-waveglass-lenses.frag"
        case gatesProgram: return "polar-waveglass-gates.frag"
        case rimProgram: return "polar-waveglass-rim.frag"
        case backdropProgram: return backdropFragmentName
        case lensesHighlightProgram: return "polar-waveglass-lenses-highlight.frag"
        case gatesHighlightProgram: return "polar-waveglass-gates-highlight.frag"
        case shardsHighlightProgram: return "polar-waveglass-shards-highlight.frag"
        case rimHighlightProgram: return "polar-waveglass-rim-highlight.frag"
        // T-R03G0907-017: the clue variants.
        case shardsClueProgram: return "polar-waveglass-shards-clue.frag"
        case gatesClueProgram: return "polar-waveglass-gates-clue.frag"
        case rimClueProgram: return "polar-waveglass-rim-clue.frag"
        case shardsClueHighlightProgram: return "polar-waveglass-shards-clue-highlight.frag"
        case gatesClueHighlightProgram: return "polar-waveglass-gates-clue-highlight.frag"
        case rimClueHighlightProgram: return "polar-waveglass-rim-clue-highlight.frag"
        default: return "polar-waveglass-unknown.frag"
        }
    }

    /// The program of class `classIndex` for `LitPartDrawing`: the part vertex stage and the pre-expanded fragment for
    /// 0 … 5, the highlight variants 7 … 10 (R03-G09-06) and the clue variants 11 … 16 (R03-G09-07), the backdrop
    /// stages for 6. When the expansion fails the unexpanded fragment is returned, so the renderer build throws and the
    /// drawing falls back (fail closed); an index outside 0 … 16 gives a fragment with an `#error` line (fail closed).
    /// Cost: O(1) after the first use (cached). Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        if let source = programSources[classIndex] { return source }
        return LitProgramSource(vertex: vertex,
                                fragment: "#error unknown Polar Waveglass program class \(classIndex)\n",
                                vertexName: vertexName, fragmentName: fragmentName(program: classIndex))
    }

    /// The seventeen programs (six part classes, the backdrop, since R03-G09-06 the four highlight variants and, since
    /// R03-G09-07 T-R03G0907-017, the six clue variants), expanded once.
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

    // MARK: Uniform upload

    /// The shimmer uniform `u_wave` of `look` scaled by `variety` (research D5; FR-R03G0905-009): (the wavelength
    /// `WaveglassShading.shimmerLength(look:variety:)`, shimmerAmplitude · shimmer, rhythmAmplitude, beatPeriod), each
    /// product formed in Double, then Float, as
    /// the twin `WaveglassShading.shimmer(position:look:variety:beat:)` forms it.
    ///
    /// Range: a checked look and variety. Cost: O(1). Deterministic.
    static func wave(look: WaveglassLook, variety: WaveglassVariety) -> SIMD4<Float> {
        SIMD4<Float>(Float(WaveglassShading.shimmerLength(look: look, variety: variety)),
                     Float(look.shimmerAmplitude * variety.shimmer), Float(look.rhythmAmplitude),
                     Float(look.beatPeriod))
    }

    /// The rim gain uniform `u_rim`: (rimBase, rimSpan, solvedGain when `solved`, else 1), so the shader's
    /// (x + y · ρ) · z equals `WaveglassLook.rimGain(rho:solved:)`. Range: a checked look. Cost: O(1).
    /// Deterministic.
    static func rim(look: WaveglassLook, solved: Bool) -> SIMD3<Double> {
        SIMD3<Double>(look.rimBase, look.rimSpan, solved ? look.solvedGain : 1)
    }

    /// Writes the look uniforms of `look` into the bound `program` (call after `use()`): the `LitLight` terms, the
    /// palette's rim colour (`WaveglassLook.rimColour(_:)`), the rim gain with the solved factor of `states`, the
    /// shimmer scaled by `states.variety`, the film (min, max, index, share), the cores (bead, gate, pointer), the warn
    /// tint and the backdrop's `RadialGradient.uniforms` of `states.palette` (`WaveglassLook.backdrop(_:)`), each as
    /// Float. The `WaveglassShading` constants are part of the source. A uniform the compiler removed from this program
    /// is skipped. Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: WaveglassLook, states: WaveglassStateUniforms) {
        LitProgramUniforms.setLight(program, look.light)
        program.setIfPresent(rimColourUniform, look.rimColour(states.palette))
        program.setIfPresent(rimUniform, rim(look: look, solved: states.solved))
        program.setIfPresent(waveUniform, wave(look: look, variety: states.variety))
        program.setIfPresent(filmUniform, SIMD4<Float>(Float(look.filmMin), Float(look.filmMax),
                                                      Float(look.filmIndex), Float(look.filmShare)))
        program.setIfPresent(coreUniform, SIMD3<Double>(look.beadCore, look.gateCore, look.pointerCore))
        program.setIfPresent(warnUniform, look.warnTint)
        RadialBackdropFrame.setGradient(program, look.backdrop(states.palette), inner: backdropInnerUniform,
                                        outer: backdropOuterUniform, shape: backdropShapeUniform)
    }

    /// Writes the state uniforms of `states` (research D2): `u_radii` (24), `u_reach`, `u_beads` (12), `u_gates` (12)
    /// and `u_shards` (24), each padded with 0 (non-finite entries 0, so an unknown slot draws held or idle; a code
    /// past the count draws metal through `u_counts`), and `u_counts` from `counts`. Cost: O(72).
    @MainActor
    static func setStates(_ program: ShaderProgram, states: WaveglassStateUniforms,
                          counts: (crests: Int, gates: Int, shards: Int)) {
        setFloatArray(program, radiiUniform, padded(states.radii, count: radiusSlots))
        program.setIfPresent(reachUniform, Double(states.reach))
        setFloatArray(program, beadsUniform, padded(states.beads, count: beadSlots))
        setFloatArray(program, gatesUniform, padded(states.gates, count: gateSlots))
        setFloatArray(program, shardsUniform, padded(states.shards, count: shardSlots))
        program.setIfPresent(countsUniform, SIMD3<Float>(Float(max(counts.crests, 0)), Float(max(counts.gates, 0)),
                                                        Float(max(counts.shards, 0))))
    }

    /// Writes `u_lens`, the drawn lens's dial flags (twist, petals, amplitude adjustable: 1, else 0); nil (a lens the
    /// snapshot has no record of) writes (0, 0, 0): every piece metal. Cost: O(1).
    @MainActor
    static func setLens(_ program: ShaderProgram, record: PolarLensRecord?) {
        let flags: SIMD3<Float> = SIMD3<Float>(record?.twistAdjustable == true ? 1 : 0,
                                               record?.petalsAdjustable == true ? 1 : 0,
                                               record?.amplitudeAdjustable == true ? 1 : 0)
        program.setIfPresent(lensUniform, flags)
    }

    /// Writes the highlight uniforms of one highlight-variant draw (R03-G09-06): `u_highlight`, `u_highlightCode` and
    /// `u_highlightCodeHigh` through `HighlightUniforms.set(_:strength:codes:)` (strength reduced to 0 … 1; all three
    /// written on every call, so no draw inherits a previous draw's highlight; skipped where the program lacks them,
    /// as in classes 0 … 6). Range: any strength and code range. Cost: O(1).
    @MainActor
    static func setHighlight(_ program: ShaderProgram, strength: Double, codes: ClosedRange<Int>) {
        HighlightUniforms.set(program, strength: strength, codes: codes)
    }

    // T-R03G0907-017: the celebration and the clue writers.

    /// The solve celebration factor as written (R03-G09-07 plan §Celebration): a non-finite `factor` gives 1, others
    /// are clamped to 1 … 2. Cost: O(1). Deterministic.
    static func celebrationFactor(_ factor: Double) -> Double {
        factor.isFinite ? min(max(factor, 1), 2) : 1
    }

    /// Writes the solved glow of a part draw scaled by the solve celebration `factor` (R03-G09-07 plan §Celebration;
    /// `GuideCelebration`), after `setLookUniforms`: the rim gain `u_rim` = (`look.rimBase`, `look.rimSpan`,
    /// (`solved` ? `look.solvedGain` : 1) · f) and the cores `u_core` = (`look.beadCore` · f, `look.gateCore` · f,
    /// `look.pointerCore`) with f = `celebrationFactor(factor)`, so the rim, the held beads and the holding gates (the
    /// uncapped classes) brighten; factor 1 writes the look's unchanged values (the same Double product, hence the
    /// same Float bits). A uniform the program lacks is skipped. Cost: O(1). Deterministic.
    @MainActor
    static func setCelebration(_ program: ShaderProgram, look: WaveglassLook, solved: Bool, factor: Double) {
        let scale: Double = celebrationFactor(factor)
        let gain: SIMD3<Double> = rim(look: look, solved: solved)
        program.setIfPresent(rimUniform, SIMD3<Double>(gain.x, gain.y, gain.z * scale))
        program.setIfPresent(coreUniform, SIMD3<Double>(look.beadCore * scale, look.gateCore * scale,
                                                        look.pointerCore))
    }

    /// Writes the clue uniforms of a clue-class draw (R03-G09-07 research D9): `SurfaceClueUniforms.write` with
    /// `kind`'s mark (`PolarClueSet.mark`) and cell (`PolarClueSet.cell`); nil writes the clue off (`u_clueOn` 0 and
    /// the other three 0, fail closed). Every clue draw writes all four, so none inherits another's. Cost: O(1).
    /// Deterministic.
    @MainActor
    static func setClue(_ program: ShaderProgram, kind: PolarClueKind?) {
        guard let kind else {
            SurfaceClueUniforms.write(program, shape: nil, pattern: .solid, cell: 0)
            return
        }
        let mark: SurfaceClueMark = PolarClueSet.mark(kind)
        SurfaceClueUniforms.write(program, shape: mark.shape, pattern: mark.pattern, cell: PolarClueSet.cell(kind))
    }

    /// Writes `u_beat` as `beat` reduced into 0 … `look.beatPeriod` − 1 (research D5). Cost: O(1).
    @MainActor
    static func setBeat(_ program: ShaderProgram, beat: Int, look: WaveglassLook) {
        program.setIfPresent(beatUniform, Double(TravellingWave.reducedBeat(beat, period: look.beatPeriod)))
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
