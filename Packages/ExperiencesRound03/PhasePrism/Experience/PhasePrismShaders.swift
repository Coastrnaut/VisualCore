// PhasePrismShaders — feature R03-G08-05 T-R03G0805-006 (agent C) (FR-R03G0805-001 … 009; research D1 … D6;
// plan §Boundary APIs, §Numeric stability; contracts/look.md §Phase Prism (iOS)). The GLSL ES 3.00 sources of the lit
// Phase Prism drawing: the shared vertex stage `LitProgramUniforms.vertex` (world-space meshes; `v_normal`,
// `v_toViewer`, `v_uv`, `v_world`), one shading function `pp_shade` that mirrors the CPU twin `PrismShading.color`
// term by term, one fragment program per program class chosen by `#define PP_PROGRAM` (0 frame, 1 cages, 2 chambers,
// 3 sources, 4 rings, 5 lights) and the backdrop (class 6): a full-screen quad shaded by `pp_backdrop` (the radial
// gradient of `vc/radial.glsl` around the projected scene centre, `RadialBackdropFrame`, with the palette's inner
// colour). Look values, the beat, the facet intensities, the ring and cage flags, the solved flag, the drawn packet's
// colour and the drawn chamber's dial are uniforms, never defines, so a tier change, a beat or a setting change
// recompiles nothing.
//
// Names: GLSL ES 3.00 reserves every identifier that starts with "gl_" and every macro that starts with "GL_", so the
// game prefix is `pp_` / `PP_`.
//
// The shading, in linear light (base = vc_litBase(n, v, key, keyI, sky, ground), spec = vc_litSpecular(n, v, key,
// specPow, specI) as a grey vector; class numbers are `PrismPartClass.rawValue`; research D3; twin
// `PrismShading.linear`):
// - metal (frame, arm marks, hub, lock, harmonic marks, collar, dark cages): capLuminance(steel · albedo · base + spec,
//   metalCap);
// - chamber: capLuminance(glass, glassCap) with glass = vc_glassColour(frosted, albedo, base, spec, n, v, rimPower,
//   rimIntensity, …) plus the dial's film vc_thinFilm(cosθ, u_film[dial], filmIndex) · filmShare · (1 − cosθ)^e with
//   e = `PrismShading.filmEdgePower` (0: the factor is 1; see "Film" below);
// - pointer: capLuminance(frosted · (albedo · base + pointerCore) + spec, cap);
// - source: capLuminance(colour · (albedo · base + sourceCore · shimmer(0)) + spec, cap);
// - bead: colour · (albedo · base + beadGain(t) · shimmer(layer)) + spec (uncapped: the glow takes it), beadGain(t) =
//   (beadBase + beadSpan · √clamp(t, 0, 1)) · (solved ? solvedGain : 1), shimmer(k) = vc_travellingGain(1, amplitude,
//   length, rhythm, k ÷ max(L, 1), beat, period) (twin `PrismShading.shimmer`);
// - ringFull: gold · (albedo · base + ringCore) + spec (uncapped); ringDim: capLuminance(gold · (albedo · base +
//   dimLevel) + spec, cap);
// - cageLit: capLuminance(vc_glassTint(steel, red, cageTint) · albedo · base + spec, cap);
// - then the shared fit `vc_fitLuminance` (twin `LitShading.fitted`) and the sRGB encoding `vc_srgbEncode` (twin
//   `LitShading.encode`);
// - backdrop: vc_radialGradient(q, inner, outer, radius, falloff) of the palette's gradient (twin
//   `RadialGradient.color(at:)`), then the sRGB encoding only (twin `PrismShading.backdrop(q:look:palette:)`);
//   q = `vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal)`.
// Constants have one owner, `PrismShading`: every colour, the albedo, every cap, the dim level and the rim are
// interpolated into the source from its static lets; the code scales come from `PrismPartCodes`, the array sizes from
// `PrismStateUniforms`; the look's values are uniforms written by `setLookUniforms`. The file holds no shading literal
// of its own.
//
// Film: the edge power is `PrismShading.filmEdgePower` (0 today). GLSL ES leaves pow(0, 0) undefined (a face-on
// fragment has 1 − cosθ = 0), so while that constant is 0 `vc_glassColour` is called without its film (strength 0,
// edge power 1: its sheen term is exactly 0) and the film is added here with the edge factor 1, the value Foundation's
// pow(x, 0) gives for every x: the same sum, term by term, with no undefined power. For any other value the shared
// glass applies the film with that edge power itself. Only shared terms are used (`vc_litNormalize`, `vc_thinFilm`).
//
// Decoding (research D1, D2, D4): cages `vc_vertexCode(v_uv.x, cageScale)` t + 1 is trap t, cageLit while `u_cages[t]`
// is 1, else metal; chambers `vc_vertexCode(v_uv.x, chamberScale)` 0 the glass body (with the drawn chamber's dial
// `u_dial`), 1 and 2 metal (arm marks; hub or lock), 3 the pointer; sources `vc_vertexCode(v_uv.x, sourceScale)` 0 the
// emitter, 1 and 2 metal (harmonic marks, collar); rings `vc_vertexCode(v_uv.x, ringScale)` r + 1 is target bead r,
// ringFull while `u_rings[r]` is 1, else ringDim; lights `vc_vertexCode(v_uv.x, lightScale)` f + 1 is facet f of the
// drawn packet (row-major, `PrismPartCodes.facetIndex`), a bead with t = `u_intensity[f]` at layer f ÷ lanes + 1
// (integer division by `u_lanes`). Code 0 never glows: an uncoded light vertex (a part whose codes could not be built,
// `VertexCode.uncoded`) draws metal, an uncoded ring dim and an uncoded cage dark.
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `shadingFunction` and its own `main` and expands the result with `expanded(_:named:)`. No `#version` line: the
// shader library adds it. The programs are handed to `LitPartDrawing` pre-expanded against
// `ShaderBundle.visualCoreIncludes`, because `ShaderMeshRenderer` expands with an empty library; a program whose
// expansion fails keeps its include lines, so its build throws and the drawing falls back to the flat picture.
//
// Numeric guards (plan §Numeric stability): vectors are normalised by the shared `vc_litNormalize` and
// `vc_rimEmission`; the luminance cap divides by max(Y, 1e-5) inside `vc_capLuminance`; the wave reduces its phase with
// `fract`; the shimmer position divides by max(u_layers, 1); the backdrop divides by max(u_halfDiagonal, 1e-6); codes
// are clamped by the shared decode and array indices into their arrays; √t reads clamp(t, 0, 1); the colour is clamped
// to 0 … 1 by the encoding.
//
// Highlight — feature R03-G08-06 T-R03G0806-025 (agent F) (FR-R03G0806-006; SC-R03G0806-007; research D6, D8 lift
// M7; data-model.md §Highlight coverage; contracts/interaction.md §PhasePrismExperience (iOS)): four more program
// classes draw a highlighted part: `cagesHighlightProgram` 7, `chambersHighlightProgram` 8, `sourcesHighlightProgram`
// 9 and `ringsHighlightProgram` 10, the cages, chambers, sources and rings sources with `#define PRISM_HIGHLIGHT` after
// their `PP_PROGRAM` 1, 2, 3, 4. Only those four sources carry the highlight text (`highlightFunction` and the extra
// lines of `partMain(highlight:)`, each inside `#ifdef PRISM_HIGHLIGHT`): they include `vc/highlight.glsl` and
// `vc/saturate.glsl`, declare `u_highlight` and `u_highlightCode` (`HighlightUniforms`), and add the seven-argument
// overloads `pp_shadeLinear(…, hl)` and `pp_shade(…, hl)`, the twin of `PrismShading.linear(…, highlight:)` term by
// term: s = min(hl, 1); every capped class (metal, chamber, pointer, source, ringDim, cageLit) adds s · role before its
// cap, which rises to `SelectionHighlight.raisedCap` (max(cap, 0.40)); bead and ringFull add s · role to the
// unhighlighted colour and pass it through `vc_saturatedIfWhite` (twin `LitShading.saturatedIfWhite`, lift M7); the
// roles are `PrismShading.highlightRole`'s (steel, frosted, `u_packet`, gold, the cage tint); hl ≤ 0 is the
// six-argument function. A fragment's strength is `vc_highlightCovered(u_highlight, u_highlightCode, code)` with code
// the fragment's trap, piece or ring code. The base sources 0 … 6 are byte for byte the R03-G08-05 text (no define,
// no highlight line), so their programs, the five lit stills with nothing selected and the look digests are
// unchanged; 7 … 10 are appended to `programOrder` and to the program table.
//
// Clues — feature R03-G08-07 T-R03G0807-017 (agent F) (FR-R03G0807-008; US4; research D4, D9; plan §Per-fragment clue,
// §Celebration; contracts/guide.md §PhasePrismExperience (iOS)): seven more variant classes draw the cages, sources,
// rings and lights parts while the clues are on: `cagesClueProgram` 11, `sourcesClueProgram` 12, `ringsClueProgram` 13
// and `lightsClueProgram` 14 (`PP_PROGRAM` 1, 3, 4, 5 with `#define PRISM_CLUE`), and `cagesClueHighlightProgram` 15,
// `sourcesClueHighlightProgram` 16 and `ringsClueHighlightProgram` 17 (with `PRISM_HIGHLIGHT` and `PRISM_CLUE`; the
// lights have no highlight variant). Only these seven sources carry the clue text (`clueDeclarations` and
// `clueEnding(highlight:)`, each inside `#ifdef PRISM_CLUE`): the include of `vc/clue3d.glsl`, the four
// `SurfaceClueUniforms` uniforms (`u_clueOn`, `u_clueShape`, `u_cluePattern`, `u_clueCell`) and the end of `main`: the
// linear colour `pp_shadeLinear(…)` (with the highlight strength of the fragment's code in 15 … 17, the gate of 7, 9,
// 10) is multiplied, only while `u_clueOn > 0.5` and the fragment carries a mark, by 1 − darkening ·
// vc_clueSurface(v_world, n̂, u_clueCell, shape, pattern, antialias) with n̂ = vc_litNormalize(v_normal), darkening and
// antialias `PrismClueSet.darkening` (0.45) and `.antialias` (0.08), after the class cap and before `pp_fitEncode`. The
// mark: a source fragment of code 0 (the emitter) and a light fragment of code > 0 (a bead) take the draw's
// `u_clueShape` and `u_cluePattern` (the packet's mark, `PrismClueSet.mark(.packet(p))`); a cage fragment of code > 0
// takes plus crosshatch while its trap is lit (the decoded `lit`, `u_cages`) and plus dots otherwise; a ring fragment
// of code > 0 diamond solid while its bead is full (the decoded `full`, `u_rings`) and diamond stripes otherwise
// (`PrismClueSet.mark(.cageLit)`, `.cageDark`, `.ringFull`, `.ringDim` as `ClueShape` and `CluePattern` raw values
// interpolated into the source); the harmonic marks and collar of a source (codes 1, 2) and code 0 of a cage, ring or
// light carry none. Classes 0 … 10 are built from exactly the R03-G08-06 text (no clue text at all), so their sources
// are byte-equal and the stills unchanged; 11 … 17 are appended to `programOrder` and to the program table. The solve
// celebration rewrites `u_bead` (solved gain × factor) and `u_core` (ring core × factor) after the look
// (`setCelebration(_:look:factor:)`); factor 1 writes the look's values.
#if os(iOS)
import PhasePrismScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL sources and uniform names of the lit Phase Prism drawing (see the file header).
enum PhasePrismShaders {
    // MARK: Program classes

    /// Program class of the frame part (`PP_PROGRAM` 0): lit steel metal.
    static let frameProgram: Int = 0
    /// Program class of the cages part (`PP_PROGRAM` 1): red where a packet lights the trap, else metal, by trap code.
    static let cagesProgram: Int = 1
    /// Program class of chamber parts (`PP_PROGRAM` 2): frosted glass with the dial's film, metal marks, the pointer.
    static let chambersProgram: Int = 2
    /// Program class of source parts (`PP_PROGRAM` 3): the packet-coloured emitter with the shimmer, metal marks.
    static let sourcesProgram: Int = 3
    /// Program class of the rings part (`PP_PROGRAM` 4): full rings gold emissive, the others dim, by ring code.
    static let ringsProgram: Int = 4
    /// Program class of light parts (`PP_PROGRAM` 5): one bead per lit facet glowing with its intensity, by facet code.
    static let lightsProgram: Int = 5
    /// Program class of the full-screen backdrop quad (its own vertex and fragment stage).
    static let backdropProgram: Int = 6

    /// The part program classes 0 … 5 in `PP_PROGRAM` order.
    static let partPrograms: [Int] = [frameProgram, cagesProgram, chambersProgram, sourcesProgram, ringsProgram,
                                      lightsProgram]

    /// Program class of the highlighted cages part (R03-G08-06: `PP_PROGRAM` 1 with `PRISM_HIGHLIGHT`; one trap by its
    /// code t + 1).
    static let cagesHighlightProgram: Int = 7
    /// Program class of a highlighted chamber part (`PP_PROGRAM` 2 with `PRISM_HIGHLIGHT`; the whole part).
    static let chambersHighlightProgram: Int = 8
    /// Program class of a highlighted source part (`PP_PROGRAM` 3 with `PRISM_HIGHLIGHT`; the whole part).
    static let sourcesHighlightProgram: Int = 9
    /// Program class of the highlighted rings part (`PP_PROGRAM` 4 with `PRISM_HIGHLIGHT`; one ring by its code r + 1).
    static let ringsHighlightProgram: Int = 10

    /// The highlight variant classes 7, 8, 9, 10 (R03-G08-06).
    static let highlightPrograms: [Int] = [cagesHighlightProgram, chambersHighlightProgram, sourcesHighlightProgram,
                                           ringsHighlightProgram]

    // T-R03G0807-017: the clue variants.

    /// Program class of the cages part while the clues are on (R03-G08-07: `PP_PROGRAM` 1 with `PRISM_CLUE`; plus
    /// crosshatch on a lit trap, plus dots on a dark one).
    static let cagesClueProgram: Int = 11
    /// Program class of a source part while the clues are on (`PP_PROGRAM` 3 with `PRISM_CLUE`; the packet's mark on
    /// the emitter).
    static let sourcesClueProgram: Int = 12
    /// Program class of the rings part while the clues are on (`PP_PROGRAM` 4 with `PRISM_CLUE`; diamond solid on a
    /// full ring, diamond stripes on the others).
    static let ringsClueProgram: Int = 13
    /// Program class of a light part while the clues are on (`PP_PROGRAM` 5 with `PRISM_CLUE`; the packet's mark on
    /// every bead).
    static let lightsClueProgram: Int = 14
    /// Program class of the highlighted cages part while the clues are on (`PP_PROGRAM` 1 with `PRISM_HIGHLIGHT` and
    /// `PRISM_CLUE`).
    static let cagesClueHighlightProgram: Int = 15
    /// Program class of a highlighted source part while the clues are on (`PP_PROGRAM` 3 with `PRISM_HIGHLIGHT` and
    /// `PRISM_CLUE`).
    static let sourcesClueHighlightProgram: Int = 16
    /// Program class of the highlighted rings part while the clues are on (`PP_PROGRAM` 4 with `PRISM_HIGHLIGHT` and
    /// `PRISM_CLUE`).
    static let ringsClueHighlightProgram: Int = 17

    /// The clue variant classes 11 … 17 (R03-G08-07).
    static let cluePrograms: [Int] = [cagesClueProgram, sourcesClueProgram, ringsClueProgram, lightsClueProgram,
                                      cagesClueHighlightProgram, sourcesClueHighlightProgram,
                                      ringsClueHighlightProgram]

    /// The draw order of the program classes (plan §Context lifecycle): the backdrop first (depth writes off), then
    /// frame, cages, chambers, sources, rings and lights; then (R03-G08-06) the highlight variants of the cages,
    /// chambers, sources and rings (every part is opaque and depth tested, so a highlighted part drawn last covers the
    /// same pixels; with nothing selected no part is in a variant class and the drawn classes are the R03-G08-05 ones);
    /// then (R03-G08-07) the clue variants 11 … 17 (empty while the clues are off, so the drawn classes are the
    /// R03-G08-06 ones).
    static let programOrder: [Int] = [backdropProgram, frameProgram, cagesProgram, chambersProgram, sourcesProgram,
                                      ringsProgram, lightsProgram, cagesHighlightProgram, chambersHighlightProgram,
                                      sourcesHighlightProgram, ringsHighlightProgram, cagesClueProgram,
                                      sourcesClueProgram, ringsClueProgram, lightsClueProgram,
                                      cagesClueHighlightProgram, sourcesClueHighlightProgram,
                                      ringsClueHighlightProgram]

    /// The program class of a part kind: frame → frame, cages → cages, chamber → chambers, source → sources,
    /// rings → rings, light → lights. Cost: O(1). Deterministic.
    static func program(of kind: PrismPartKind) -> Int {
        switch kind {
        case .frame: return frameProgram
        case .cages: return cagesProgram
        case .chamber: return chambersProgram
        case .source: return sourcesProgram
        case .rings: return ringsProgram
        case .light: return lightsProgram
        }
    }

    /// The highlight variant of program class `program` (R03-G08-06): cages 1 → 7, chambers 2 → 8, sources 3 → 9,
    /// rings 4 → 10; (R03-G08-07) cages clue 11 → 15, sources clue 12 → 16, rings clue 13 → 17; every other class
    /// (frame, lights, the lights clue, backdrop, a highlight variant) unchanged. Cost: O(1). Deterministic.
    static func highlightVariant(of program: Int) -> Int {
        switch program {
        case cagesProgram: return cagesHighlightProgram
        case chambersProgram: return chambersHighlightProgram
        case sourcesProgram: return sourcesHighlightProgram
        case ringsProgram: return ringsHighlightProgram
        // T-R03G0807-017: the clue variants keep their clue.
        case cagesClueProgram: return cagesClueHighlightProgram
        case sourcesClueProgram: return sourcesClueHighlightProgram
        case ringsClueProgram: return ringsClueHighlightProgram
        default: return program
        }
    }

    /// The clue variant of program class `program` (R03-G08-07 research D9): cages 1 → 11, sources 3 → 12,
    /// rings 4 → 13, lights 5 → 14, cages highlight 7 → 15, sources highlight 9 → 16, rings highlight 10 → 17; every
    /// other class (frame, chambers, the chambers highlight, backdrop, a clue variant) unchanged, since only cages,
    /// sources, rings and lights carry a clue. Cost: O(1). Deterministic.
    static func clueVariant(of program: Int) -> Int {
        switch program {
        case cagesProgram: return cagesClueProgram
        case sourcesProgram: return sourcesClueProgram
        case ringsProgram: return ringsClueProgram
        case lightsProgram: return lightsClueProgram
        case cagesHighlightProgram: return cagesClueHighlightProgram
        case sourcesHighlightProgram: return sourcesClueHighlightProgram
        case ringsHighlightProgram: return ringsClueHighlightProgram
        default: return program
        }
    }

    /// The `PP_PROGRAM` of class `program`: a highlight or clue variant shades as its base class (7, 11, 15 → 1;
    /// 8 → 2; 9, 12, 16 → 3; 10, 13, 17 → 4; 14 → 5); every other class is its own. Cost: O(1). Deterministic.
    static func baseProgram(of program: Int) -> Int {
        switch program {
        case cagesHighlightProgram, cagesClueProgram, cagesClueHighlightProgram: return cagesProgram
        case chambersHighlightProgram: return chambersProgram
        case sourcesHighlightProgram, sourcesClueProgram, sourcesClueHighlightProgram: return sourcesProgram
        case ringsHighlightProgram, ringsClueProgram, ringsClueHighlightProgram: return ringsProgram
        case lightsClueProgram: return lightsProgram
        default: return program
        }
    }

    /// Whether class `program` defines `PRISM_HIGHLIGHT` (7, 8, 9, 10 and, R03-G08-07, 15, 16, 17). Cost: O(1).
    /// Deterministic.
    static func isHighlightVariant(_ program: Int) -> Bool {
        highlightPrograms.contains(program) || program == cagesClueHighlightProgram
            || program == sourcesClueHighlightProgram || program == ringsClueHighlightProgram
    }

    /// Whether class `program` defines `PRISM_CLUE` (11 … 17; R03-G08-07). Cost: O(1). Deterministic.
    static func isClueVariant(_ program: Int) -> Bool {
        cluePrograms.contains(program)
    }

    // MARK: Uniform names

    /// `mat4` projection · view (world-space meshes: the model is the identity), `LitProgramUniforms.mvpUniform`.
    static let mvpUniform: String = LitProgramUniforms.mvpUniform
    /// `vec3` world position of the camera, `LitProgramUniforms.eyeUniform`.
    static let eyeUniform: String = LitProgramUniforms.eyeUniform
    /// `vec3` the linear colour of the drawn packet (`PrismLook.packetColours[packet]`); per source and light draw.
    static let packetUniform: String = "u_packet"
    /// `vec3` the bead gain (`PrismLook.beadBase`, `PrismLook.beadSpan`, `PrismLook.solvedGain`).
    static let beadUniform: String = "u_bead"
    /// `float` 1 when the crystal is solved (`PrismStateUniforms.solved`), else 0.
    static let solvedUniform: String = "u_solved"
    /// `float[48]` the drawn packet's facet intensities t = n ÷ 4^layer (`PrismStateUniforms.intensities[packet]`).
    static let intensityUniform: String = "u_intensity"
    /// `float` the level's layer count L (the shimmer position is layer ÷ L).
    static let layersUniform: String = "u_layers"
    /// `float` the level's lane count (a facet's layer is f ÷ lanes + 1).
    static let lanesUniform: String = "u_lanes"
    /// `vec4` the shimmer (`PrismLook.shimmerLength`, `shimmerAmplitude`, `rhythmAmplitude`, `beatPeriod`).
    static let waveUniform: String = "u_wave"
    /// `float` the beat, 0 … beatPeriod − 1; 0 under Reduce Motion.
    static let beatUniform: String = "u_beat"
    /// `float[24]` the ring flags (`PrismStateUniforms.rings`: 1 full, 0 otherwise and padding).
    static let ringsUniform: String = "u_rings"
    /// `float[12]` the cage flags (`PrismStateUniforms.cages`: 1 lit, 0 otherwise and padding).
    static let cagesUniform: String = "u_cages"
    /// `float` the drawn chamber's dial 0 … 3 (`PrismStateUniforms.dials[chamber]`); per chamber draw.
    static let dialUniform: String = "u_dial"
    /// `float[4]` the film thickness in nm per dial (`PrismLook.filmThickness`).
    static let filmUniform: String = "u_film"
    /// `vec2` the film look (`PrismLook.filmIndex`, `PrismLook.filmShare`).
    static let filmLookUniform: String = "u_filmLook"
    /// `vec3` the emissive cores (`PrismLook.ringCore`, `PrismLook.sourceCore`, `PrismLook.pointerCore`).
    static let coreUniform: String = "u_core"
    /// `float` the red share of a lit cage (`PrismLook.cageTint`).
    static let cageUniform: String = "u_cage"
    /// `vec2` the backdrop centre in framebuffer pixels: the projected `PrismSceneSnapshot.boundsCentre`.
    static let centreUniform: String = RadialBackdropFrame.centreUniform
    /// `float` half the framebuffer diagonal in pixels (q = 1 there).
    static let halfDiagonalUniform: String = RadialBackdropFrame.halfDiagonalUniform
    /// `vec3` linear inner colour of the palette's backdrop, `RadialGradient.uniforms.inner`.
    static let backdropInnerUniform: String = "u_inner"
    /// `vec3` linear outer colour of the backdrop, `RadialGradient.uniforms.outer`.
    static let backdropOuterUniform: String = "u_outer"
    /// `vec2` the backdrop's (radius, falloff), `RadialGradient.uniforms.shape`.
    static let backdropShapeUniform: String = "u_radial"
    /// `float` the highlight strength of the drawn part, 0 … 1 (R03-G08-06; `HighlightUniforms.strength`); declared
    /// only by the highlight variants 7 … 10.
    static let highlightUniform: String = HighlightUniforms.strength
    /// `float` the code the highlight covers: −1 the whole part, else a trap's or ring's code (R03-G08-06;
    /// `HighlightUniforms.code`); declared only by the highlight variants 7 … 10.
    static let highlightCodeUniform: String = HighlightUniforms.code
    // T-R03G0807-017: the clue uniforms of the clue variants.
    /// `float` the clue switch of a clue-class draw, 1 or 0 (R03-G08-07; `SurfaceClueUniforms.on`); declared only by
    /// the clue variants 11 … 17.
    static let clueOnUniform: String = SurfaceClueUniforms.on
    /// `int` the `ClueShape` raw value of a source or light draw's packet mark (`SurfaceClueUniforms.shape`); declared
    /// only by the clue variants 11 … 17 (the cages and rings variants choose the mark per fragment and ignore it).
    static let clueShapeUniform: String = SurfaceClueUniforms.shape
    /// `int` the `CluePattern` raw value of a source or light draw's packet mark (`SurfaceClueUniforms.pattern`);
    /// declared only by the clue variants 11 … 17.
    static let cluePatternUniform: String = SurfaceClueUniforms.pattern
    /// `float` the clue cell size in world units (`SurfaceClueUniforms.cell`): `PrismClueSet.cell` of the part's kind
    /// (packets 0.10, rings 0.06, cages 0.05); declared only by the clue variants 11 … 17.
    static let clueCellUniform: String = SurfaceClueUniforms.cell

    /// The look uniforms `setLookUniforms` writes, in declaration order (the six light uniforms first).
    static let lookUniforms: [String] = [
        LitProgramUniforms.keyUniform, LitProgramUniforms.keyIntensityUniform, LitProgramUniforms.skyUniform,
        LitProgramUniforms.groundUniform, LitProgramUniforms.specularPowerUniform,
        LitProgramUniforms.specularIntensityUniform, beadUniform, solvedUniform, waveUniform, filmUniform,
        filmLookUniform, coreUniform, cageUniform, backdropInnerUniform, backdropOuterUniform, backdropShapeUniform,
    ]

    /// The size of `u_intensity`: the rules maximum of facets per packet, `PrismStateUniforms.maxFacets` (48).
    static let facetSlots: Int = PrismStateUniforms.maxFacets
    /// The size of `u_rings`: the rules maximum of target beads, `PrismStateUniforms.maxRings` (24).
    static let ringSlots: Int = PrismStateUniforms.maxRings
    /// The size of `u_cages`: the rules maximum of traps, `PrismStateUniforms.maxCages` (12).
    static let cageSlots: Int = PrismStateUniforms.maxCages
    /// The size of `u_film`: one thickness per dial (4).
    static let filmSlots: Int = 4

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

    /// The GLSL class number of `cls` (`PrismPartClass.rawValue`) as source text. Cost: O(1).
    private static func cls(_ cls: PrismPartClass) -> String {
        "\(cls.rawValue)"
    }

    /// A `PrismShading` scalar as a GLSL float literal. Cost: O(1).
    private static func lit(_ value: Double) -> String {
        GLSLLiteral.float(value)
    }

    /// A `PrismShading` colour as a GLSL vec3 literal. Cost: O(1).
    private static func lit(_ value: SIMD3<Double>) -> String {
        GLSLLiteral.vec3(value)
    }

    /// Whether `PrismShading.filmEdgePower` is 0: the film's edge factor (1 − cosθ)^0 is then 1 for every cosθ, which
    /// the source writes as 1 because GLSL ES leaves pow(0, 0) undefined (see "Film" in the file header).
    private static var filmEdgeIsZero: Bool { PrismShading.filmEdgePower == 0 }

    /// The film strength handed to `vc_glassColour`: 0 when the film is added by `filmTerm` (edge power 0), else
    /// `u_filmLook.y` (the shared glass then applies `PrismShading.filmEdgePower` itself). Cost: O(1).
    private static var filmStrengthInGlass: String { filmEdgeIsZero ? "0.0" : "u_filmLook.y" }

    /// The edge power handed to `vc_glassColour`: 1 (unused, the strength is 0) when the edge power is 0, else
    /// `PrismShading.filmEdgePower`. Cost: O(1).
    private static var filmEdgeInGlass: String { filmEdgeIsZero ? "1.0" : lit(PrismShading.filmEdgePower) }

    /// The film added after the shared glass when `PrismShading.filmEdgePower` is 0: vc_thinFilm(cosθ, thickness,
    /// filmIndex) · filmShare (edge factor 1); empty otherwise. Cost: O(1).
    private static var filmTerm: String {
        guard filmEdgeIsZero else { return "" }
        return """
            if (u_filmLook.y > 0.0) {
                    float cosT = clamp(dot(vc_litNormalize(n), vc_litNormalize(v)), 0.0, 1.0);
                    glass += vc_thinFilm(cosT, thickness, u_filmLook.x) * u_filmLook.y;
                }

        """
    }

    /// The look and state uniforms shared by every part program, `float pp_shimmer(float layer)` (twin
    /// `PrismShading.shimmer`), `float pp_beadGain(float t)` (twin `PrismLook.beadGain(intensity:solved:)` with
    /// `u_solved`), `vec3 pp_shadeLinear(int cls, vec3 n, vec3 v, float intensity, int dial, float layer)` (the linear
    /// colour of class `cls`, `PrismShading.linear` term by term as the file header; the packet is `u_packet`, solved
    /// `u_solved`, layers `u_layers`, the beat `u_beat`), `vec3 pp_fitEncode(vec3 linear)`, `vec3 pp_shade(…)` with
    /// the same arguments as `pp_shadeLinear` (the sRGB-encoded colour 0 … 1, `PrismShading.color`) and
    /// `vec3 pp_backdrop(float q)` (`PrismShading.backdrop(q:look:palette:)`). Intensity, dial and layer are
    /// arguments, so a parity test passes literals; the programs pass their decoded values. Needs `header` before it.
    static var shadingFunction: String {
        """
        \(LitProgramUniforms.lightDeclarations)\
        uniform vec3 u_packet;
        uniform vec3 u_bead;
        uniform float u_solved;
        uniform vec4 u_wave;
        uniform float u_layers;
        uniform float u_beat;
        uniform float u_film[\(filmSlots)];
        uniform vec2 u_filmLook;
        uniform vec3 u_core;
        uniform float u_cage;
        uniform vec3 u_inner;
        uniform vec3 u_outer;
        uniform vec2 u_radial;
        // The shimmer gain at layer (position layer ÷ L, `TravellingWave.gain` with core 1, research D4).
        float pp_shimmer(float layer) {
            return vc_travellingGain(1.0, u_wave.y, u_wave.x, u_wave.z, layer / max(u_layers, 1.0), u_beat, u_wave.w);
        }
        // The facet gain (beadBase + beadSpan · √t) · (solved ? solvedGain : 1).
        float pp_beadGain(float t) {
            float solved = u_solved > 0.5 ? u_bead.z : 1.0;
            return (u_bead.x + u_bead.y * sqrt(clamp(t, 0.0, 1.0))) * solved;
        }
        // The chamber glass of the dial's film, capped at glassCap (see "Film" in the Swift file header).
        vec3 pp_glass(vec3 base, vec3 spec, vec3 n, vec3 v, int dial) {
            float thickness = u_film[clamp(dial, 0, \(filmSlots - 1))];
            vec3 glass = vc_glassColour(\(lit(PrismShading.frosted)), \(lit(PrismShading.albedo)), base, spec, n, v,
                \(lit(PrismShading.rimPower)), \(lit(PrismShading.rimIntensity)),
                vec3(thickness, u_filmLook.x, \(filmStrengthInGlass)), \(filmEdgeInGlass));
        \(filmTerm)\
            return vc_capLuminance(glass, \(lit(PrismShading.glassCap)));
        }
        // The linear colour of class cls before the fit (`PrismShading.linear`, term by term).
        vec3 pp_shadeLinear(int cls, vec3 n, vec3 v, float intensity, int dial, float layer) {
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            vec3 lit = \(lit(PrismShading.albedo)) * base;
            if (cls == \(cls(.chamber))) {
                return pp_glass(base, spec, n, v, dial);
            }
            if (cls == \(cls(.pointer))) {
                return vc_capLuminance(\(lit(PrismShading.frosted)) * (lit + vec3(u_core.z)) + spec,
                    \(lit(PrismShading.cap)));
            }
            if (cls == \(cls(.source))) {
                return vc_capLuminance(u_packet * (lit + vec3(u_core.y * pp_shimmer(0.0))) + spec,
                    \(lit(PrismShading.cap)));
            }
            if (cls == \(cls(.bead))) {
                return u_packet * (lit + vec3(pp_beadGain(intensity) * pp_shimmer(layer))) + spec;
            }
            if (cls == \(cls(.ringFull))) {
                return \(lit(PrismShading.gold)) * (lit + vec3(u_core.x)) + spec;
            }
            if (cls == \(cls(.ringDim))) {
                return vc_capLuminance(\(lit(PrismShading.gold)) * (lit + vec3(\(lit(PrismShading.dimLevel))))
                    + spec, \(lit(PrismShading.cap)));
            }
            if (cls == \(cls(.cageLit))) {
                vec3 tint = vc_glassTint(\(lit(PrismShading.steel)), \(lit(PrismShading.red)), u_cage);
                return vc_capLuminance(tint * lit + spec, \(lit(PrismShading.cap)));
            }
            return vc_capLuminance(\(lit(PrismShading.steel)) * lit + spec, \(lit(PrismShading.metalCap)));
        }
        // A linear colour fitted (the shared `vc_fitLuminance`, twin of `LitShading.fitted`) and sRGB-encoded.
        vec3 pp_fitEncode(vec3 linear) {
            return vc_srgbEncode(vc_fitLuminance(linear));
        }
        // The sRGB-encoded colour 0 … 1 (`PrismShading.color`).
        vec3 pp_shade(int cls, vec3 n, vec3 v, float intensity, int dial, float layer) {
            return pp_fitEncode(pp_shadeLinear(cls, n, v, intensity, dial, layer));
        }
        // The sRGB-encoded backdrop 0 … 1 at distance q (`PrismShading.backdrop(q:look:palette:)`: no fit).
        vec3 pp_backdrop(float q) {
            return vc_srgbEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
        }

        """
    }

    /// The highlighted cap of a class whose unhighlighted cap is `cap`: `SelectionHighlight.raisedCap(cap)`
    /// (max(cap, 0.40); R03-G08-06 research D6), as `PrismShading.linear(…, highlight:)` uses it. Cost: O(1).
    /// Deterministic.
    static func raisedCap(_ cap: Double) -> Double {
        SelectionHighlight<Int>.raisedCap(cap)
    }

    /// The highlight shading of the variants 7 … 10 (R03-G08-06; after `shadingFunction`, all of it inside
    /// `#ifdef PRISM_HIGHLIGHT`): the `vc/highlight.glsl` and `vc/saturate.glsl` includes, `vec3 pp_glassUncapped(…)`
    /// (the chamber glass of `pp_glass` before its cap, `PrismShading.chamberGlass`), `vec3 pp_shadeLinear(int cls,
    /// vec3 n, vec3 v, float intensity, int dial, float layer, float hl)` (`PrismShading.linear(…, highlight:)`, term
    /// by term; hl ≤ 0 is the six-argument function) and `vec3 pp_shade(…, float hl)` (`PrismShading.color(…,
    /// highlight:)`). Cost: O(source length) to build. Deterministic.
    static var highlightFunction: String {
        """
        #ifdef PRISM_HIGHLIGHT
        #include "vc/highlight.glsl"
        #include "vc/saturate.glsl"
        // R03-G08-06: the chamber glass of the dial's film before its cap (`PrismShading.chamberGlass`).
        vec3 pp_glassUncapped(vec3 base, vec3 spec, vec3 n, vec3 v, int dial) {
            float thickness = u_film[clamp(dial, 0, \(filmSlots - 1))];
            vec3 glass = vc_glassColour(\(lit(PrismShading.frosted)), \(lit(PrismShading.albedo)), base, spec, n, v,
                \(lit(PrismShading.rimPower)), \(lit(PrismShading.rimIntensity)),
                vec3(thickness, u_filmLook.x, \(filmStrengthInGlass)), \(filmEdgeInGlass));
        \(filmTerm)\
            return glass;
        }
        // R03-G08-06: the linear colour of class cls with highlight strength hl (`PrismShading.linear(…,
        // highlight:)`, term by term): s = min(hl, 1) times the class's role is added before the cap, a capped class's
        // cap rises to max(cap, 0.40), and bead and ringFull show their role at full saturation when the sum would
        // draw white (`vc_saturatedIfWhite`); hl <= 0 is exactly the six-argument function.
        vec3 pp_shadeLinear(int cls, vec3 n, vec3 v, float intensity, int dial, float layer, float hl) {
            if (!(hl > 0.0)) {
                return pp_shadeLinear(cls, n, v, intensity, dial, layer);
            }
            float s = min(hl, 1.0);
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            vec3 lit = \(lit(PrismShading.albedo)) * base;
            if (cls == \(cls(.chamber))) {
                vec3 role = \(lit(PrismShading.frosted));
                return vc_capLuminance(pp_glassUncapped(base, spec, n, v, dial) + role * s,
                    \(lit(raisedCap(PrismShading.glassCap))));
            }
            if (cls == \(cls(.pointer))) {
                vec3 role = \(lit(PrismShading.frosted));
                return vc_capLuminance(role * (lit + vec3(u_core.z)) + spec + role * s,
                    \(lit(raisedCap(PrismShading.cap))));
            }
            if (cls == \(cls(.source))) {
                return vc_capLuminance(u_packet * (lit + vec3(u_core.y * pp_shimmer(0.0))) + spec + u_packet * s,
                    \(lit(raisedCap(PrismShading.cap))));
            }
            if (cls == \(cls(.bead))) {
                return vc_saturatedIfWhite(pp_shadeLinear(cls, n, v, intensity, dial, layer) + u_packet * s, u_packet);
            }
            if (cls == \(cls(.ringFull))) {
                vec3 role = \(lit(PrismShading.gold));
                return vc_saturatedIfWhite(pp_shadeLinear(cls, n, v, intensity, dial, layer) + role * s, role);
            }
            if (cls == \(cls(.ringDim))) {
                vec3 role = \(lit(PrismShading.gold));
                return vc_capLuminance(role * (lit + vec3(\(lit(PrismShading.dimLevel)))) + spec + role * s,
                    \(lit(raisedCap(PrismShading.cap))));
            }
            if (cls == \(cls(.cageLit))) {
                vec3 role = vc_glassTint(\(lit(PrismShading.steel)), \(lit(PrismShading.red)), u_cage);
                return vc_capLuminance(role * lit + spec + role * s, \(lit(raisedCap(PrismShading.cap))));
            }
            vec3 role = \(lit(PrismShading.steel));
            return vc_capLuminance(role * lit + spec + role * s, \(lit(raisedCap(PrismShading.metalCap))));
        }
        // R03-G08-06: the sRGB-encoded colour with highlight strength hl (`PrismShading.color(…, highlight:)`).
        vec3 pp_shade(int cls, vec3 n, vec3 v, float intensity, int dial, float layer, float hl) {
            return pp_fitEncode(pp_shadeLinear(cls, n, v, intensity, dial, layer, hl));
        }
        #endif

        """
    }

    /// The `main` of each part program (after `header`, the define and `shadingFunction`): decodes the class, the
    /// intensity, the dial and the layer for `PP_PROGRAM` (see the file header) and writes `vec4(pp_shade(…), 1)`
    /// (opaque). With `highlight` (the variants 7 … 10; R03-G08-06) it also declares the two highlight uniforms and,
    /// before that write, shades a covered fragment (`vc_highlightCovered` of its trap, piece or ring code) with
    /// `pp_shade(…, hs)`; both insertions sit inside `#ifdef PRISM_HIGHLIGHT`. Without `highlight` the text is the
    /// R03-G08-05 `main` byte for byte. Cost: O(source length). Deterministic.
    private static func partMain(highlight: Bool) -> String {
        partMainUniforms + (highlight ? highlightDeclarations : "") + partMainDecode
            + (highlight ? highlightGate : "") + partMainWrite
    }

    /// The highlight uniforms of the variants (inside `#ifdef PRISM_HIGHLIGHT`): strength and covered code.
    private static var highlightDeclarations: String {
        """
        #ifdef PRISM_HIGHLIGHT
        uniform float \(highlightUniform);
        uniform float \(highlightCodeUniform);
        #endif

        """
    }

    /// The highlight gate of the variants (inside `#ifdef PRISM_HIGHLIGHT`, before the final write): the covered
    /// strength hs of the fragment's trap, piece or ring code (0 for any other program) and, when hs > 0, the
    /// highlighted colour and an early return.
    private static var highlightGate: String {
        """
        #ifdef PRISM_HIGHLIGHT
        #if PP_PROGRAM >= 1 && PP_PROGRAM <= 4
            float hs = vc_highlightCovered(\(highlightUniform), \(highlightCodeUniform), code);
        #else
            float hs = vc_highlightCovered(\(highlightUniform), \(highlightCodeUniform), 0);
        #endif
            if (hs > 0.0) {
                color = vec4(pp_shade(cls, v_normal, v_toViewer, intensity, dial, layer, hs), 1.0);
                return;
            }
        #endif

        """
    }

    /// The first piece of `partMain(highlight:)`: the per-draw uniforms of the R03-G08-05 `main`.
    private static var partMainUniforms: String {
        """
        uniform float u_lanes;
        uniform float u_dial;
        uniform float u_intensity[\(facetSlots)];
        uniform float u_rings[\(ringSlots)];
        uniform float u_cages[\(cageSlots)];

        """
    }

    /// The second piece of `partMain(highlight:)`: the inputs, the output and the decoding of the R03-G08-05 `main`.
    private static var partMainDecode: String {
        """
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            int cls = \(cls(.metal));
            float intensity = 0.0;
            int dial = 0;
            float layer = 0.0;
        #if PP_PROGRAM == 1
            int code = vc_vertexCode(v_uv.x, \(Int(PrismPartCodes.cageScale)));
            bool lit = code > 0 && u_cages[clamp(code - 1, 0, \(cageSlots - 1))] > 0.5;
            cls = lit ? \(cls(.cageLit)) : \(cls(.metal));
        #elif PP_PROGRAM == 2
            int code = vc_vertexCode(v_uv.x, \(Int(PrismPartCodes.chamberScale)));
            dial = clamp(int(u_dial + 0.5), 0, \(filmSlots - 1));
            cls = code == 0 ? \(cls(.chamber)) : (code == 3 ? \(cls(.pointer)) : \(cls(.metal)));
        #elif PP_PROGRAM == 3
            int code = vc_vertexCode(v_uv.x, \(Int(PrismPartCodes.sourceScale)));
            cls = code == 0 ? \(cls(.source)) : \(cls(.metal));
        #elif PP_PROGRAM == 4
            int code = vc_vertexCode(v_uv.x, \(Int(PrismPartCodes.ringScale)));
            bool full = code > 0 && u_rings[clamp(code - 1, 0, \(ringSlots - 1))] > 0.5;
            cls = full ? \(cls(.ringFull)) : \(cls(.ringDim));
        #elif PP_PROGRAM == 5
            int code = vc_vertexCode(v_uv.x, \(Int(PrismPartCodes.lightScale)));
            if (code > 0) {
                int facet = clamp(code - 1, 0, \(facetSlots - 1));
                int lanes = max(int(u_lanes + 0.5), 1);
                cls = \(cls(.bead));
                intensity = u_intensity[facet];
                layer = float(facet / lanes + 1);
            }
        #endif

        """
    }

    /// The last piece of `partMain(highlight:)`: the opaque write of the R03-G08-05 `main` and its closing brace.
    private static var partMainWrite: String {
        """
            color = vec4(pp_shade(cls, v_normal, v_toViewer, intensity, dial, layer), 1.0);
        }

        """
    }

    // MARK: Clue text (T-R03G0807-017)

    /// A mark's (`ClueShape`, `CluePattern`) raw values as GLSL int literals.
    private typealias ClueCodes = (shape: String, pattern: String)

    /// The (`ClueShape`, `CluePattern`) raw values of `kind`'s mark (`PrismClueSet.mark`) as GLSL int literals
    /// (R03-G08-07 research D4). Cost: O(1). Deterministic.
    private static func clueCodes(_ kind: PrismClueKind) -> ClueCodes {
        let mark: SurfaceClueMark = PrismClueSet.mark(kind)
        return ("\(mark.shape.rawValue)", "\(mark.pattern.rawValue)")
    }

    /// The clue declarations of the variants 11 … 17 (R03-G08-07; inside `#ifdef PRISM_CLUE`): the include of
    /// `vc/clue3d.glsl` and the four `SurfaceClueUniforms` uniforms (shape and pattern read by the sources and lights
    /// variants; the cages and rings variants choose the mark per fragment, and their compiler removes the two).
    private static var clueDeclarations: String {
        """
        #ifdef PRISM_CLUE
        #include "vc/clue3d.glsl"
        uniform float \(clueOnUniform);
        uniform int \(clueShapeUniform);
        uniform int \(cluePatternUniform);
        uniform float \(clueCellUniform);
        #endif

        """
    }

    /// The clue ending of `main` in the variants 11 … 17 (R03-G08-07; see the file header): under `PRISM_CLUE` the
    /// linear colour (with the highlight strength of the fragment's code under `PRISM_HIGHLIGHT`, the R03-G08-06
    /// gate: hs ≤ 0 is the six-argument colour), darkened by 1 − darkening · coverage while `u_clueOn > 0.5` and the
    /// fragment carries a mark, then `pp_fitEncode`; otherwise the R03-G08-06 ending (`highlightGate` when
    /// `highlight`, then the plain write). Cost: O(source length). Deterministic.
    private static func clueEnding(highlight: Bool) -> String {
        let cageLit: ClueCodes = clueCodes(.cageLit)
        let cageDark: ClueCodes = clueCodes(.cageDark)
        let ringFull: ClueCodes = clueCodes(.ringFull)
        let ringDim: ClueCodes = clueCodes(.ringDim)
        let darkening: String = lit(PrismClueSet.darkening)
        let antialias: String = lit(PrismClueSet.antialias)
        return """
        #ifdef PRISM_CLUE
        #ifdef PRISM_HIGHLIGHT
            float hs = vc_highlightCovered(\(highlightUniform), \(highlightCodeUniform), code);
            vec3 lin = pp_shadeLinear(cls, v_normal, v_toViewer, intensity, dial, layer, hs);
        #else
            vec3 lin = pp_shadeLinear(cls, v_normal, v_toViewer, intensity, dial, layer);
        #endif
            if (\(clueOnUniform) > 0.5) {
                int clueShape = -1;
                int cluePattern = 0;
        #if PP_PROGRAM == 1
                if (code > 0) {
                    clueShape = lit ? \(cageLit.shape) : \(cageDark.shape);
                    cluePattern = lit ? \(cageLit.pattern) : \(cageDark.pattern);
                }
        #elif PP_PROGRAM == 3
                if (code == 0) {
                    clueShape = \(clueShapeUniform);
                    cluePattern = \(cluePatternUniform);
                }
        #elif PP_PROGRAM == 4
                if (code > 0) {
                    clueShape = full ? \(ringFull.shape) : \(ringDim.shape);
                    cluePattern = full ? \(ringFull.pattern) : \(ringDim.pattern);
                }
        #elif PP_PROGRAM == 5
                if (code > 0) {
                    clueShape = \(clueShapeUniform);
                    cluePattern = \(cluePatternUniform);
                }
        #endif
                if (clueShape >= 0) {
                    lin *= 1.0 - \(darkening) * vc_clueSurface(v_world, vc_litNormalize(v_normal), \
        \(clueCellUniform), clueShape, cluePattern, \(antialias));
                }
            }
            color = vec4(pp_fitEncode(lin), 1.0);
        #else

        """ + (highlight ? highlightGate : "") + """
            color = vec4(pp_shade(cls, v_normal, v_toViewer, intensity, dial, layer), 1.0);
        #endif
        }

        """
    }

    /// The `main` of a clue variant (11 … 17; R03-G08-07): `clueDeclarations`, the R03-G08-05 uniforms, the highlight
    /// uniforms when `highlight`, the R03-G08-05 decoding and `clueEnding(highlight:)`. Cost: O(source length).
    /// Deterministic.
    private static func clueMain(highlight: Bool) -> String {
        clueDeclarations + partMainUniforms + (highlight ? highlightDeclarations : "") + partMainDecode
            + clueEnding(highlight: highlight)
    }

    /// The fragment program of part program class `program` (0 frame, 1 cages, 2 chambers, 3 sources, 4 rings,
    /// 5 lights): `header`, `#define PP_PROGRAM <program>`, `shadingFunction` and the decoding `main`, the R03-G08-05
    /// text byte for byte. For a highlight variant (7 … 10; R03-G08-06): `header`, `#define PP_PROGRAM <base>`,
    /// `#define PRISM_HIGHLIGHT`, `shadingFunction`, `highlightFunction` and `partMain(highlight: true)`. For a clue
    /// variant (11 … 17; R03-G08-07, T-R03G0807-017): `header`, `#define PP_PROGRAM <base>`, `#define PRISM_HIGHLIGHT`
    /// for 15 … 17, `#define PRISM_CLUE`, `shadingFunction`, `highlightFunction` for 15 … 17 and
    /// `clueMain(highlight:)`; classes 0 … 10 keep their R03-G08-06 text. Cost: O(source length). Deterministic.
    static func fragment(program: Int) -> String {
        if isClueVariant(program) {
            let highlight: Bool = isHighlightVariant(program)
            return header + "#define PP_PROGRAM \(baseProgram(of: program))\n"
                + (highlight ? "#define PRISM_HIGHLIGHT\n" : "") + "#define PRISM_CLUE\n" + shadingFunction
                + (highlight ? highlightFunction : "") + clueMain(highlight: highlight)
        }
        guard isHighlightVariant(program) else {
            return header + "#define PP_PROGRAM \(program)\n" + shadingFunction + partMain(highlight: false)
        }
        return header + "#define PP_PROGRAM \(baseProgram(of: program))\n#define PRISM_HIGHLIGHT\n"
            + shadingFunction + highlightFunction + partMain(highlight: true)
    }

    /// The backdrop fragment program: `header`, `shadingFunction` and a `main` that writes `vec4(pp_backdrop(q), 1)`
    /// with q = `vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal)`.
    static var backdropFragment: String {
        header + shadingFunction + """
        uniform vec2 u_centre;
        uniform float u_halfDiagonal;
        out vec4 color;
        void main() {
            float q = vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal);
            color = vec4(pp_backdrop(q), 1.0);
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
    static let vertexName: String = "phase-prism-lit.vert"
    /// The shader-library name of the backdrop vertex stage (diagnostics only).
    static let backdropVertexName: String = "phase-prism-backdrop.vert"
    /// The shader-library name of the backdrop fragment program (diagnostics only).
    static let backdropFragmentName: String = "phase-prism-backdrop.frag"

    /// The shader-library name of program class `program`'s fragment (diagnostics only). Cost: O(1).
    static func fragmentName(program: Int) -> String {
        switch program {
        case frameProgram: return "phase-prism-frame.frag"
        case cagesProgram: return "phase-prism-cages.frag"
        case chambersProgram: return "phase-prism-chambers.frag"
        case sourcesProgram: return "phase-prism-sources.frag"
        case ringsProgram: return "phase-prism-rings.frag"
        case lightsProgram: return "phase-prism-lights.frag"
        case backdropProgram: return backdropFragmentName
        case cagesHighlightProgram: return "phase-prism-cages-highlight.frag"
        case chambersHighlightProgram: return "phase-prism-chambers-highlight.frag"
        case sourcesHighlightProgram: return "phase-prism-sources-highlight.frag"
        case ringsHighlightProgram: return "phase-prism-rings-highlight.frag"
        // T-R03G0807-017: the clue variants.
        case cagesClueProgram: return "phase-prism-cages-clue.frag"
        case sourcesClueProgram: return "phase-prism-sources-clue.frag"
        case ringsClueProgram: return "phase-prism-rings-clue.frag"
        case lightsClueProgram: return "phase-prism-lights-clue.frag"
        case cagesClueHighlightProgram: return "phase-prism-cages-clue-highlight.frag"
        case sourcesClueHighlightProgram: return "phase-prism-sources-clue-highlight.frag"
        case ringsClueHighlightProgram: return "phase-prism-rings-clue-highlight.frag"
        default: return "phase-prism-unknown.frag"
        }
    }

    /// The program of class `classIndex` for `LitPartDrawing`: the part vertex stage and the pre-expanded fragment for
    /// 0 … 5, (R03-G08-06) the highlight variants 7 … 10 and (R03-G08-07) the clue variants 11 … 17, the backdrop
    /// stages for 6. When the expansion fails the unexpanded fragment is returned, so the renderer build throws and the
    /// drawing falls back (fail closed); an index outside 0 … 17 gives a fragment with an `#error` line (fail closed).
    /// Cost: O(1) after the first use (cached). Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        if let source = programSources[classIndex] { return source }
        return LitProgramSource(vertex: vertex,
                                fragment: "#error unknown Phase Prism program class \(classIndex)\n",
                                vertexName: vertexName, fragmentName: fragmentName(program: classIndex))
    }

    /// The eighteen programs (six part classes, the backdrop, since R03-G08-06 the four highlight variants and, since
    /// R03-G08-07 T-R03G0807-017, the seven clue variants), expanded once.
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

    /// Writes the look uniforms of `look` into the bound `program` (call after `use()`): the `LitLight` terms, the
    /// bead gain (base, span, solved gain), the solved flag of `states`, the shimmer (length, amplitude, rhythm,
    /// period), the film thicknesses per dial, the film look (index, share), the cores (ring, source, pointer), the
    /// cage tint and the backdrop's `RadialGradient.uniforms` of `palette` (`PrismLook.backdrop(_:)`), each as Float.
    /// The `PrismShading` constants are part of the source. A uniform the compiler removed from this program is
    /// skipped. Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: PrismLook, states: PrismStateUniforms,
                                palette: PrismPalette) {
        LitProgramUniforms.setLight(program, look.light)
        program.setIfPresent(beadUniform, SIMD3<Double>(look.beadBase, look.beadSpan, look.solvedGain))
        setSolved(program, solved: states.solved)
        program.setIfPresent(waveUniform, SIMD4<Float>(Float(look.shimmerLength), Float(look.shimmerAmplitude),
                                                      Float(look.rhythmAmplitude), Float(look.beatPeriod)))
        setFloatArray(program, filmUniform, padded(look.filmThickness.map { Float($0) }, count: filmSlots))
        program.setIfPresent(filmLookUniform, SIMD2<Float>(Float(look.filmIndex), Float(look.filmShare)))
        program.setIfPresent(coreUniform, SIMD3<Double>(look.ringCore, look.sourceCore, look.pointerCore))
        program.setIfPresent(cageUniform, look.cageTint)
        RadialBackdropFrame.setGradient(program, look.backdrop(palette), inner: backdropInnerUniform,
                                        outer: backdropOuterUniform, shape: backdropShapeUniform)
    }

    /// Writes `u_solved`: 1 when `solved`, else 0 (the bead gain then multiplies by `PrismLook.solvedGain`).
    /// Cost: O(1).
    @MainActor
    static func setSolved(_ program: ShaderProgram, solved: Bool) {
        let flag: Double = solved ? 1 : 0
        program.setIfPresent(solvedUniform, flag)
    }

    /// Writes the level's grid `u_layers` (L, at least 1) and `u_lanes` (at least 1). Cost: O(1).
    @MainActor
    static func setGrid(_ program: ShaderProgram, layers: Int, lanes: Int) {
        program.setIfPresent(layersUniform, Double(max(layers, 1)))
        program.setIfPresent(lanesUniform, Double(max(lanes, 1)))
    }

    /// Writes `u_beat` as `beat` reduced into 0 … `look.beatPeriod` − 1 (research D4). Cost: O(1).
    @MainActor
    static func setBeat(_ program: ShaderProgram, beat: Int, look: PrismLook) {
        program.setIfPresent(beatUniform, Double(TravellingWave.reducedBeat(beat, period: look.beatPeriod)))
    }

    /// Writes `u_packet`, the linear colour of packet `packet` clamped into the look's colours (0 … 2), as the twin's
    /// `PrismShading.linear` clamps it; black only for a look without colours. Cost: O(1).
    @MainActor
    static func setPacket(_ program: ShaderProgram, look: PrismLook, packet: Int) {
        let colours: [SIMD3<Double>] = look.packetColours
        let colour: SIMD3<Double> = colours.isEmpty ? .zero : colours[min(max(packet, 0), colours.count - 1)]
        program.setIfPresent(packetUniform, colour)
    }

    /// Writes the drawn packet's facet intensities `u_intensity` (48 entries; missing or non-finite entries 0).
    /// Cost: O(1).
    @MainActor
    static func setIntensities(_ program: ShaderProgram, values: [Float]) {
        setFloatArray(program, intensityUniform, padded(values, count: facetSlots))
    }

    /// Writes the ring flags `u_rings` (24 entries; missing or non-finite entries 0, so an unknown ring draws dim,
    /// never a false glow). Cost: O(1).
    @MainActor
    static func setRings(_ program: ShaderProgram, flags: [Float]) {
        setFloatArray(program, ringsUniform, padded(flags, count: ringSlots))
    }

    /// Writes the cage flags `u_cages` (12 entries; missing or non-finite entries 0, so an unknown cage draws dark).
    /// Cost: O(1).
    @MainActor
    static func setCages(_ program: ShaderProgram, flags: [Float]) {
        setFloatArray(program, cagesUniform, padded(flags, count: cageSlots))
    }

    /// Writes `u_dial`, the drawn chamber's dial clamped to 0 … 3. Cost: O(1).
    @MainActor
    static func setDial(_ program: ShaderProgram, dial: Int) {
        program.setIfPresent(dialUniform, Double(min(max(dial, 0), filmSlots - 1)))
    }

    /// Writes the backdrop frame: `u_centre` (pixels) and `u_halfDiagonal` (pixels). Cost: O(1).
    @MainActor
    static func setBackdropFrame(_ program: ShaderProgram, centre: SIMD2<Float>, halfDiagonal: Float) {
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
    }

    /// Writes the highlight uniforms of one highlight-variant draw (R03-G08-06): `u_highlight` and `u_highlightCode`
    /// through `HighlightUniforms.set(_:strength:code:)` (strength reduced to 0 … 1; both written on every call, so
    /// no draw inherits a previous draw's highlight; skipped where the program lacks them, as in classes 0 … 6).
    /// Cost: O(1).
    @MainActor
    static func setHighlight(_ program: ShaderProgram, strength: Double, code: Int) {
        HighlightUniforms.set(program, strength: strength, code: code)
    }

    // T-R03G0807-017: the celebration and the clue writers.

    /// The solve celebration factor as written (R03-G08-07 plan §Celebration): a non-finite `factor` gives 1, others
    /// are clamped to 1 … 2. Cost: O(1). Deterministic.
    static func celebrationFactor(_ factor: Double) -> Double {
        factor.isFinite ? min(max(factor, 1), 2) : 1
    }

    /// Writes the light glow of a part draw scaled by the solve celebration `factor` (R03-G08-07 plan §Celebration;
    /// `GuideCelebration`), after `setLookUniforms`: the bead gain `u_bead` = (`look.beadBase`, `look.beadSpan`,
    /// `look.solvedGain` · f) and the cores `u_core` = (`look.ringCore` · f, `look.sourceCore`, `look.pointerCore`)
    /// with f = `celebrationFactor(factor)`, so the solved beads and the full rings brighten; factor 1 writes the
    /// look's unchanged values (the same Double product, hence the same Float bits). A uniform the program lacks is
    /// skipped. Cost: O(1). Deterministic.
    @MainActor
    static func setCelebration(_ program: ShaderProgram, look: PrismLook, factor: Double) {
        let scale: Double = celebrationFactor(factor)
        program.setIfPresent(beadUniform, SIMD3<Double>(look.beadBase, look.beadSpan, look.solvedGain * scale))
        program.setIfPresent(coreUniform, SIMD3<Double>(look.ringCore * scale, look.sourceCore, look.pointerCore))
    }

    /// Writes the clue uniforms of a clue-class draw (R03-G08-07 research D9): `SurfaceClueUniforms.write` with
    /// `kind`'s mark (`PrismClueSet.mark`) and cell (`PrismClueSet.cell`); nil writes the clue off (`u_clueOn` 0 and
    /// the other three 0, fail closed). Every clue draw writes all four, so none inherits another's. Cost: O(1).
    /// Deterministic.
    @MainActor
    static func setClue(_ program: ShaderProgram, kind: PrismClueKind?) {
        guard let kind else {
            SurfaceClueUniforms.write(program, shape: nil, pattern: .solid, cell: 0)
            return
        }
        let mark: SurfaceClueMark = PrismClueSet.mark(kind)
        SurfaceClueUniforms.write(program, shape: mark.shape, pattern: mark.pattern, cell: PrismClueSet.cell(kind))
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
