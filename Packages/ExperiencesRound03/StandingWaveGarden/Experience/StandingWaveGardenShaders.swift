// StandingWaveGardenShaders — feature R03-G10-05 T-R03G1005-009 (agent C) (FR-R03G1005-001 … 008; research D1 … D6;
// plan §Boundary APIs, §Numeric stability; contracts/look.md §Standing Wave Garden (iOS)). The GLSL ES 3.00 sources of
// the lit Standing Wave Garden drawing: the shared vertex stage `LitProgramUniforms.vertex` (world-space meshes;
// `v_normal`, `v_toViewer`, `v_uv`, `v_world`), the height rule `swg_eta` (research D4, twin
// `GardenPartCodes.eta(x:heights:left:)`), one shading function `swg_shade` that mirrors the CPU twin `GardenShading`
// term by term, one fragment program per program class chosen by `#define SWG_PROGRAM` (0 frame, 1 walls, 2 sockets,
// 3 thorns, 4 membranes, 5 seeds) and the backdrop (class 6): a full-screen quad shaded by `swg_backdrop` (the radial
// gradient of `vc/radial.glsl` around the projected bounds centre, `RadialBackdropFrame`, with the palette's inner
// colour). Look values, the bed's heights, the seed and thorn states, the solved gain, the variety and the pulse are
// uniforms, never defines, so a tier change, a beat or a setting change recompiles nothing.
//
// Names: GLSL ES 3.00 reserves every identifier that starts with "gl_" and every macro that starts with "GL_", so the
// game prefix is `swg_` / `SWG_`.
//
// The shading, in linear light (base = vc_litBase(n, v, key, keyI, sky, ground), spec = vc_litSpecular(n, v, key,
// specPow, specI) as a grey vector, lit = albedo · base; class numbers are `GardenPartClass.rawValue`; research D3;
// twin `GardenShading.linear`; probe T-002):
// - metal (frame posts and ground line, wall locks, fixed mode marks, dark sockets, codes past a count):
//   capLuminance(steel · lit + spec, metalCap);
// - membrane: capLuminance(vc_glassColour(paleGlass, albedo, base, spec, n, v, rimPower, rimIntensity, film of
//   thickness filmMin + (filmMax − filmMin) · η at filmIndex with strength filmShare, edge power
//   `GardenShading.filmEdgePower`), glassCap) + crestColour · gain, gain = (crestBase + crestSpan · η · p) · (solved ?
//   solvedGain : 1) (`GardenLook.crestGain(eta:pulse:solved:)`; the solved factor is applied on the CPU into
//   `u_crest.z`, the pulse p into `u_pulse`); the emission is uncapped (the solved membrane feeds the glow);
// - paleGlass (adjustable walls, mode marks of a turning dial): capLuminance(vc_glassColour(paleGlass, …, no film),
//   glassCap);
// - wallMark: capLuminance(white · (lit + markCore) + spec, markCap);
// - seedPlaced: gold · (lit + seedCore · seedSize) + spec (uncapped; the seedSize product is formed on the CPU in
//   Double, then written as Float into `u_core.x`);
// - seedUnplaced: capLuminance(amber · lit + spec, cap) (no emission);
// - socketLit: green · (lit + socketCore) + spec (uncapped);
// - thornSnagged: capLuminance(vc_glassTint(steel, red, warnTint) · lit + spec, cap) (twin `GardenShading.warnColour`);
// - thornFrost: capLuminance(frost · lit + spec, metalCap);
// - then the shared fit `vc_fitLuminance` (twin `LitShading.fitted`) and the sRGB encoding `vc_srgbEncode` (twin
//   `LitShading.encode`);
// - backdrop: vc_radialGradient(q, inner, outer, radius, falloff) of the palette's gradient (twin
//   `RadialGradient.color(at:)`), then the sRGB encoding only (twin `GardenShading.backdrop(q:look:palette:)`);
//   q = `vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal)`.
// Constants have one owner, `GardenShading`: every colour, the albedo, every cap and the glass rim are interpolated
// into the source from its static lets; the code scales come from `GardenPartCodes`, the array sizes from
// `GardenStateUniforms`, the cell and height scales from `StandingWaveGardenSceneCompiler.cellsPerWorld` and
// `StandingWaveGardenLevel.heightRange`; the look's values are uniforms written by `setLookUniforms`. The file holds no
// shading literal of its own.
//
// The height rule (research D4): X = cellsPerWorld · x of the world position; a = `u_bed.x` (the bed's left wall);
// n = `u_bed.y` (the bed's length, at least 1 in the source); k = clamp(⌊X − a⌋, 0, n − 1); t = clamp(X − a − k, 0, 1);
// h = (1 − t) · heights[k] + t · heights[k + 1]; η = clamp(|h| ÷ 64, 0, 1). k + 1 ≤ n ≤ 96, and every index is clamped
// into the 97 slots again. A vertex a little outside the bed (the strip's caps) reads the end value 0.
//
// The pulse (research D5): p = `GardenShading.pulse(look:variety:beat:)`, the shared `TravellingWave.gain` at wave 0
// (one factor per frame for every membrane), computed on the CPU and written as `u_pulse`; no wave include is needed.
//
// Film: the edge power is `GardenShading.filmEdgePower` (0 today). GLSL ES leaves pow(0, 0) undefined (a face-on
// fragment has 1 − cosθ = 0), so while that constant is 0 `vc_glassColour` is called without its film (strength 0,
// edge power 1: its sheen term is exactly 0) and the film is added here with the edge factor 1, the value Foundation's
// pow(x, 0) gives for every x: the same sum, term by term, with no undefined power. For any other value the shared
// glass applies the film with that edge power itself. Only shared terms are used (`vc_litNormalize`, `vc_thinFilm`).
//
// Decoding (research D1, D2): frame `vc_vertexCode(v_uv.x, frameScale)` 1 is a wall mark (wallMark), every other code
// metal; walls are uncoded: paleGlass while `u_adjustable` is 1, else metal (the lock); sockets
// `vc_vertexCode(v_uv.x, socketScale)` s + 1 is socket s (1 ≤ code ≤ seed count), socketLit while `u_placed[s]` is 1,
// else metal; thorns `vc_vertexCode(v_uv.x, thornScale)` t + 1 is thorn t (1 ≤ code ≤ thorn count), thornSnagged while
// `u_snagged[t]` is 1, else thornFrost; membranes `vc_vertexCode(v_uv.x, membraneScale)` 0 the strip (membrane, η of
// `swg_eta(v_world)`), 1 the mode marks (paleGlass while `u_adjustable` is 1, else metal); seeds
// `vc_vertexCode(v_uv.x, seedScale)` s + 1 is seed s's bead and rise (1 ≤ code ≤ seed count), seedPlaced while
// `u_placed[s]` is 1, else seedUnplaced. A code 0 of the sockets, thorns or seeds, and any code past its count
// (`u_counts`: seeds, thorns of the drawn snapshot), is metal. An uncoded part (`VertexCode.uncoded`, all code 0) draws
// the frame all metal, a membrane all strip, the seeds, sockets and thorns all metal: never a false seed or socket
// glow.
//
// `shadingFunction` carries no precision statement and no include: a full-screen parity test concatenates `header`,
// `etaFunction`, `shadingFunction` and its own `main` and expands the result with `expanded(_:named:)`; `swg_shade`
// takes η as an argument, so a parity test passes literals while the membrane program passes `swg_eta(v_world)`. No
// `#version` line: the shader library adds it. The programs are handed to `LitPartDrawing` pre-expanded against
// `ShaderBundle.visualCoreIncludes`, because `ShaderMeshRenderer` expands with an empty library; a program whose
// expansion fails keeps its include lines, so its build throws and the drawing falls back to the flat picture.
//
// Numeric guards (plan §Numeric stability): vectors are normalised by the shared `vc_litNormalize` and
// `vc_rimEmission`; the luminance cap divides by max(Y, 1e-5) inside `vc_capLuminance`; the backdrop divides by
// max(u_halfDiagonal, 1e-6); codes are clamped by the shared decode and every array index into its array; η is clamped
// to 0 … 1; the colour is clamped to 0 … 1 by the encoding.
//
// Uniform budget (spec §Portability): the three state arrays are 97 + 12 + 12 = 121 float vectors at worst packing
// beyond the shared ones; with the six light uniforms, `u_bed`, `u_crestColour`, `u_crest`, `u_pulse`, `u_film`,
// `u_core`, `u_warn`, `u_counts`, `u_adjustable` and the five backdrop uniforms a part program declares at most 140
// fragment vectors, inside the ES 3.0 minimum of 224 (the vertex stage adds `u_mvp` and `u_eye`, 5 vectors).
#if os(iOS)
import StandingWaveGardenCore
import StandingWaveGardenScene
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource

/// The GLSL sources and uniform names of the lit Standing Wave Garden drawing (see the file header).
///
/// Cost: the sources are built once (cached); every writer is O(1) or O(array size). Deterministic: no time,
/// randomness or global state is read.
enum StandingWaveGardenShaders {
    // MARK: Program classes

    /// Program class of the frame part (`SWG_PROGRAM` 0): lit steel posts and ground line, soft white wall marks.
    static let frameProgram: Int = 0
    /// Program class of wall parts (`SWG_PROGRAM` 1): pale glass when the wall moves, a metal lock otherwise.
    static let wallsProgram: Int = 1
    /// Program class of the sockets part (`SWG_PROGRAM` 2): pale green emissive where the seed is placed, metal
    /// otherwise.
    static let socketsProgram: Int = 2
    /// Program class of the thorns part (`SWG_PROGRAM` 3): red where the rise brushes the band, dark frost otherwise.
    static let thornsProgram: Int = 3
    /// Program class of membrane parts (`SWG_PROGRAM` 4): glass with the film of η and the crest glow by height; the
    /// mode marks pale glass or metal by dial.
    static let membranesProgram: Int = 4
    /// Program class of the seeds part (`SWG_PROGRAM` 5): gold emissive where placed, dim amber otherwise.
    static let seedsProgram: Int = 5
    /// Program class of the full-screen backdrop quad (its own vertex and fragment stage).
    static let backdropProgram: Int = 6

    /// The part program classes 0 … 5 in `SWG_PROGRAM` order.
    static let partPrograms: [Int] = [frameProgram, wallsProgram, socketsProgram, thornsProgram, membranesProgram,
                                      seedsProgram]

    /// The draw order of the program classes (plan §Context lifecycle): the backdrop first (depth writes off), then
    /// frame, walls, sockets, thorns, membranes and seeds (every part is opaque and depth tested).
    static let programOrder: [Int] = [backdropProgram, frameProgram, wallsProgram, socketsProgram, thornsProgram,
                                      membranesProgram, seedsProgram]

    /// The program class of a part kind: frame → frame, wall → walls, sockets → sockets, thorns → thorns,
    /// membrane → membranes, seeds → seeds. Cost: O(1). Deterministic.
    static func program(of kind: GardenPartKind) -> Int {
        switch kind {
        case .frame: return frameProgram
        case .wall: return wallsProgram
        case .sockets: return socketsProgram
        case .thorns: return thornsProgram
        case .membrane: return membranesProgram
        case .seeds: return seedsProgram
        }
    }

    // MARK: Uniform names

    /// `mat4` projection · view (world-space meshes: the model is the identity), `LitProgramUniforms.mvpUniform`.
    static let mvpUniform: String = LitProgramUniforms.mvpUniform
    /// `vec3` world position of the camera, `LitProgramUniforms.eyeUniform`.
    static let eyeUniform: String = LitProgramUniforms.eyeUniform
    /// `float[97]` the drawn bed's cell heights in height units (`GardenStateUniforms.heights[bed]`, padding 0); per
    /// membrane draw.
    static let heightsUniform: String = "u_heights"
    /// `vec2` the drawn bed's (left wall in cells, length in cells) (`GardenStateUniforms.lefts[bed]`, heights count
    /// − 1); per membrane draw.
    static let bedUniform: String = "u_bed"
    /// `vec3` the linear crest colour of the palette (`GardenLook.crestColour(_:)`).
    static let crestColourUniform: String = "u_crestColour"
    /// `vec3` the crest gain (`GardenLook.crestBase`, `crestSpan`, and `solvedGain` when solved, else 1).
    static let crestUniform: String = "u_crest"
    /// `float` the standing pulse p of the drawn beat (`GardenShading.pulse(look:variety:beat:)`; 1 at beat 0).
    static let pulseUniform: String = "u_pulse"
    /// `float[12]` the placed flags (`GardenStateUniforms.placed`: 1 in its socket, 0 otherwise and padding).
    static let placedUniform: String = "u_placed"
    /// `float[12]` the snagged flags (`GardenStateUniforms.snagged`: 1 snagged, 0 otherwise and padding).
    static let snaggedUniform: String = "u_snagged"
    /// `vec2` the drawn snapshot's counts (seeds, thorns): a code past its count draws metal.
    static let countsUniform: String = "u_counts"
    /// `vec4` the film (`GardenLook.filmMin`, `filmMax` in nm, `filmIndex`, `filmShare`).
    static let filmUniform: String = "u_film"
    /// `vec3` the emissive cores (`GardenLook.seedCore` · seedSize variety, `socketCore`, `markCore`).
    static let coreUniform: String = "u_core"
    /// `float` the red share of a snagged thorn (`GardenLook.warnTint`).
    static let warnUniform: String = "u_warn"
    /// `float` the drawn wall's or bed's dial flag (`GardenStateUniforms.wallAdjustable[wall]` per wall draw,
    /// `modeAdjustable[bed]` per membrane draw: 1 turns, else 0).
    static let adjustableUniform: String = "u_adjustable"
    /// `vec2` the backdrop centre in framebuffer pixels: the projected bounds centre of the snapshot.
    static let centreUniform: String = RadialBackdropFrame.centreUniform
    /// `float` half the framebuffer diagonal in pixels (q = 1 there).
    static let halfDiagonalUniform: String = RadialBackdropFrame.halfDiagonalUniform
    /// `vec3` linear inner colour of the palette's backdrop, `RadialGradient.uniforms.inner`.
    static let backdropInnerUniform: String = "u_inner"
    /// `vec3` linear outer colour of the backdrop, `RadialGradient.uniforms.outer`.
    static let backdropOuterUniform: String = "u_outer"
    /// `vec2` the backdrop's (radius, falloff), `RadialGradient.uniforms.shape`.
    static let backdropShapeUniform: String = "u_radial"

    /// The look uniforms `setLookUniforms` writes, in declaration order (the six light uniforms first).
    static let lookUniforms: [String] = [
        LitProgramUniforms.keyUniform, LitProgramUniforms.keyIntensityUniform, LitProgramUniforms.skyUniform,
        LitProgramUniforms.groundUniform, LitProgramUniforms.specularPowerUniform,
        LitProgramUniforms.specularIntensityUniform, crestColourUniform, crestUniform, filmUniform, coreUniform,
        warnUniform, backdropInnerUniform, backdropOuterUniform, backdropShapeUniform,
    ]

    /// The size of `u_heights`: one bed of the widest garden plus one, `GardenStateUniforms.maxHeights` (97).
    static let heightSlots: Int = GardenStateUniforms.maxHeights
    /// The size of `u_placed`: the rules maximum of seeds, `GardenStateUniforms.maxSeeds` (12).
    static let placedSlots: Int = GardenStateUniforms.maxSeeds
    /// The size of `u_snagged`: the rules maximum of thorns, `GardenStateUniforms.maxThorns` (12).
    static let snaggedSlots: Int = GardenStateUniforms.maxThorns

    // MARK: Constants (one owner: `GardenShading`, `GardenPartCodes`, the compiler and the level)

    /// The albedo of every lit class's base term (`GardenShading.albedo`).
    private static var albedo: Double { GardenShading.albedo }
    /// The luminance cap of unplaced seeds and snagged thorns (`GardenShading.cap`, 0.25).
    private static var warnCap: Double { GardenShading.cap }
    /// The luminance cap of metal and frosted thorns (`GardenShading.metalCap`, 0.07).
    private static var metalCap: Double { GardenShading.metalCap }
    /// The luminance cap of the membrane and pale glass (`GardenShading.glassCap`, 0.12).
    private static var glassCap: Double { GardenShading.glassCap }
    /// The luminance cap of the wall marks (`GardenShading.markCap`, 0.10).
    private static var markCap: Double { GardenShading.markCap }
    /// The rim falloff exponent of the glass (`GardenShading.rimPower`).
    private static var rimPower: Double { GardenShading.rimPower }
    /// The rim-emission intensity of the glass (`GardenShading.rimIntensity`).
    private static var rimIntensity: Double { GardenShading.rimIntensity }
    /// The film edge power of the membrane (`GardenShading.filmEdgePower`, 0).
    private static var filmEdgePower: Double { GardenShading.filmEdgePower }
    /// The code scale of the frame part (`GardenPartCodes.frameScale`, 4).
    private static var frameScale: Int { GardenPartCodes.frameScale }
    /// The code scale of membrane parts (`GardenPartCodes.membraneScale`, 4).
    private static var membraneScale: Int { GardenPartCodes.membraneScale }
    /// The code scale of the seeds part (`GardenPartCodes.seedScale`, 16).
    private static var seedScale: Int { GardenPartCodes.seedScale }
    /// The code scale of the sockets part (`GardenPartCodes.socketScale`, 16).
    private static var socketScale: Int { GardenPartCodes.socketScale }
    /// The code scale of the thorns part (`GardenPartCodes.thornScale`, 16).
    private static var thornScale: Int { GardenPartCodes.thornScale }
    /// Cells per world unit along x (`StandingWaveGardenSceneCompiler.cellsPerWorld`, 8).
    private static var cellsPerWorld: Double { StandingWaveGardenSceneCompiler.cellsPerWorld }
    /// The garden's peak height in height units (`StandingWaveGardenLevel.heightRange.upperBound`, 64).
    private static var heightPeak: Double { Double(StandingWaveGardenLevel.heightRange.upperBound) }

    // MARK: Sources

    /// The fragment header: the float precision and the shared terms (`vc/lighting.glsl`, `vc/surface.glsl`,
    /// `vc/glass.glsl`, `vc/code.glsl`, `vc/radial.glsl`, `vc/fit.glsl`, `vc/color.glsl`).
    static let header: String = """
    precision highp float;
    #include "vc/lighting.glsl"
    #include "vc/surface.glsl"
    #include "vc/glass.glsl"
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

    /// The GLSL class number of `cls` (`GardenPartClass.rawValue`) as source text. Cost: O(1).
    private static func cls(_ cls: GardenPartClass) -> String {
        "\(cls.rawValue)"
    }

    /// A `GardenShading` scalar as a GLSL float literal. Cost: O(1).
    private static func lit(_ value: Double) -> String {
        GLSLLiteral.float(value)
    }

    /// A `GardenShading` colour as a GLSL vec3 literal. Cost: O(1).
    private static func lit(_ value: SIMD3<Double>) -> String {
        GLSLLiteral.vec3(value)
    }

    /// Whether `GardenShading.filmEdgePower` is 0: the film's edge factor (1 − cosθ)^0 is then 1 for every cosθ,
    /// which the source writes as 1 because GLSL ES leaves pow(0, 0) undefined (see "Film" in the file header).
    private static var filmEdgeIsZero: Bool { filmEdgePower == 0 }

    /// The film strength handed to `vc_glassColour` for the membrane: 0 when the film is added by `filmTerm` (edge
    /// power 0), else `u_film.w` (the shared glass then applies the edge power itself). Cost: O(1).
    private static var filmStrengthInGlass: String { filmEdgeIsZero ? "0.0" : "u_film.w" }

    /// The edge power handed to `vc_glassColour` for the membrane: 1 (unused, the strength is 0) when the edge power
    /// is 0, else `GardenShading.filmEdgePower`. Cost: O(1).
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

    /// The height rule (research D4): `float swg_eta(vec3 world)` (twin `GardenPartCodes.eta(x:heights:left:)`).
    /// Declares `u_heights` and `u_bed`. Needs `header` before it. Cost: O(1) per fragment: one floor, two reads.
    static var etaFunction: String {
        """
        uniform float u_heights[\(heightSlots)];
        uniform vec2 u_bed;
        // η = clamp(|h| ÷ peak, 0, 1), h linear in x between the bed's cell heights (the strip's rule).
        float swg_eta(vec3 world) {
            int n = max(int(u_bed.y + 0.5), 1);
            float offset = \(lit(cellsPerWorld)) * world.x - u_bed.x;
            int k = clamp(int(floor(offset)), 0, n - 1);
            float t = clamp(offset - float(k), 0.0, 1.0);
            float h = (1.0 - t) * u_heights[clamp(k, 0, \(heightSlots - 1))]
                + t * u_heights[clamp(k + 1, 0, \(heightSlots - 1))];
            return clamp(abs(h) / \(lit(heightPeak)), 0.0, 1.0);
        }

        """
    }

    /// The look uniforms shared by every part program, `vec3 swg_shadeLinear(int cls, vec3 n, vec3 v, float eta)`
    /// (the linear colour of class `cls`, `GardenShading.linear` term by term as the file header; the solved factor is
    /// in `u_crest.z`, the pulse in `u_pulse`), `vec3 swg_fitEncode(vec3 linear)`, `vec3 swg_shade(…)` with the same
    /// arguments as `swg_shadeLinear` (the sRGB-encoded colour 0 … 1, `GardenShading.color`) and
    /// `vec3 swg_backdrop(float q)` (`GardenShading.backdrop(q:look:palette:)`). η is an argument, so a parity test
    /// passes literals; the membrane program passes `swg_eta(v_world)`. Needs `header` before it. Cost: O(source
    /// length) to build. Deterministic.
    static var shadingFunction: String {
        let steel: String = lit(GardenShading.steel)
        let paleGlass: String = lit(GardenShading.paleGlass)
        return """
        \(LitProgramUniforms.lightDeclarations)\
        uniform vec3 u_crestColour;
        uniform vec3 u_crest;
        uniform float u_pulse;
        uniform vec4 u_film;
        uniform vec3 u_core;
        uniform float u_warn;
        uniform vec3 u_inner;
        uniform vec3 u_outer;
        uniform vec2 u_radial;
        // The membrane: glass with the film of η capped at glassCap, plus the crest emission (see the Swift header).
        vec3 swg_membrane(vec3 base, vec3 spec, vec3 n, vec3 v, float eta) {
            float e = clamp(eta, 0.0, 1.0);
            float thickness = u_film.x + (u_film.y - u_film.x) * e;
            vec3 glass = vc_glassColour(\(paleGlass), \(lit(albedo)), base, spec, n, v, \(lit(rimPower)),
                \(lit(rimIntensity)), vec3(thickness, u_film.z, \(filmStrengthInGlass)), \(filmEdgeInGlass));
        \(filmTerm)\
            float gain = (u_crest.x + u_crest.y * e * u_pulse) * u_crest.z;
            return vc_capLuminance(glass, \(lit(glassCap))) + u_crestColour * gain;
        }
        // The linear colour of class cls before the fit (`GardenShading.linear`, term by term).
        vec3 swg_shadeLinear(int cls, vec3 n, vec3 v, float eta) {
            vec3 base = vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
            vec3 spec = vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
            vec3 lit = \(lit(albedo)) * base;
            if (cls == \(cls(.membrane))) {
                return swg_membrane(base, spec, n, v, eta);
            }
            if (cls == \(cls(.paleGlass))) {
                vec3 glass = vc_glassColour(\(paleGlass), \(lit(albedo)), base, spec, n, v, \(lit(rimPower)),
                    \(lit(rimIntensity)), vec3(0.0, u_film.z, 0.0), 1.0);
                return vc_capLuminance(glass, \(lit(glassCap)));
            }
            if (cls == \(cls(.wallMark))) {
                return vc_capLuminance(\(lit(GardenShading.white)) * (lit + vec3(u_core.z)) + spec,
                    \(lit(markCap)));
            }
            if (cls == \(cls(.seedPlaced))) {
                return \(lit(GardenShading.gold)) * (lit + vec3(u_core.x)) + spec;
            }
            if (cls == \(cls(.seedUnplaced))) {
                return vc_capLuminance(\(lit(GardenShading.amber)) * lit + spec, \(lit(warnCap)));
            }
            if (cls == \(cls(.socketLit))) {
                return \(lit(GardenShading.green)) * (lit + vec3(u_core.y)) + spec;
            }
            if (cls == \(cls(.thornSnagged))) {
                vec3 tint = vc_glassTint(\(steel), \(lit(GardenShading.red)), u_warn);
                return vc_capLuminance(tint * lit + spec, \(lit(warnCap)));
            }
            if (cls == \(cls(.thornFrost))) {
                return vc_capLuminance(\(lit(GardenShading.frost)) * lit + spec, \(lit(metalCap)));
            }
            return vc_capLuminance(\(steel) * lit + spec, \(lit(metalCap)));
        }
        // A linear colour fitted (the shared `vc_fitLuminance`, twin of `LitShading.fitted`) and sRGB-encoded.
        vec3 swg_fitEncode(vec3 linear) {
            return vc_srgbEncode(vc_fitLuminance(linear));
        }
        // The sRGB-encoded colour 0 … 1 (`GardenShading.color`).
        vec3 swg_shade(int cls, vec3 n, vec3 v, float eta) {
            return swg_fitEncode(swg_shadeLinear(cls, n, v, eta));
        }
        // The sRGB-encoded backdrop 0 … 1 at distance q (`GardenShading.backdrop(q:look:palette:)`: no fit).
        vec3 swg_backdrop(float q) {
            return vc_srgbEncode(vc_radialGradient(q, u_inner, u_outer, u_radial.x, u_radial.y));
        }

        """
    }

    /// The `main` of each part program (after `header`, the define, `etaFunction` and `shadingFunction`): declares the
    /// per-draw state uniforms, decodes the class and η for `SWG_PROGRAM` (see the file header) and writes
    /// `vec4(swg_shade(…), 1)` (opaque). Cost: O(source length) to build. Deterministic.
    static var partMain: String {
        """
        uniform float u_placed[\(placedSlots)];
        uniform float u_snagged[\(snaggedSlots)];
        uniform vec2 u_counts;
        uniform float u_adjustable;
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            int cls = \(cls(.metal));
            float eta = 0.0;
        #if SWG_PROGRAM == 0
            int code = vc_vertexCode(v_uv.x, \(frameScale));
            if (code == 1) {
                cls = \(cls(.wallMark));
            }
        #elif SWG_PROGRAM == 1
            cls = u_adjustable > 0.5 ? \(cls(.paleGlass)) : \(cls(.metal));
        #elif SWG_PROGRAM == 2
            int code = vc_vertexCode(v_uv.x, \(socketScale));
            int count = int(u_counts.x + 0.5);
            if (code > 0 && code <= count && u_placed[clamp(code - 1, 0, \(placedSlots - 1))] > 0.5) {
                cls = \(cls(.socketLit));
            }
        #elif SWG_PROGRAM == 3
            int code = vc_vertexCode(v_uv.x, \(thornScale));
            int count = int(u_counts.y + 0.5);
            if (code > 0 && code <= count) {
                bool snagged = u_snagged[clamp(code - 1, 0, \(snaggedSlots - 1))] > 0.5;
                cls = snagged ? \(cls(.thornSnagged)) : \(cls(.thornFrost));
            }
        #elif SWG_PROGRAM == 4
            int code = vc_vertexCode(v_uv.x, \(membraneScale));
            if (code == 0) {
                cls = \(cls(.membrane));
                eta = swg_eta(v_world);
            } else if (code == 1) {
                cls = u_adjustable > 0.5 ? \(cls(.paleGlass)) : \(cls(.metal));
            }
        #elif SWG_PROGRAM == 5
            int code = vc_vertexCode(v_uv.x, \(seedScale));
            int count = int(u_counts.x + 0.5);
            if (code > 0 && code <= count) {
                bool placed = u_placed[clamp(code - 1, 0, \(placedSlots - 1))] > 0.5;
                cls = placed ? \(cls(.seedPlaced)) : \(cls(.seedUnplaced));
            }
        #endif
            color = vec4(swg_shade(cls, v_normal, v_toViewer, eta), 1.0);
        }

        """
    }

    /// The fragment program of program class `program` (0 frame, 1 walls, 2 sockets, 3 thorns, 4 membranes, 5 seeds):
    /// `header`, `#define SWG_PROGRAM <program>`, `etaFunction`, `shadingFunction` and `partMain`. Cost: O(source
    /// length). Deterministic.
    static func fragment(program: Int) -> String {
        header + "#define SWG_PROGRAM \(program)\n" + etaFunction + shadingFunction + partMain
    }

    /// The backdrop fragment program: `header`, `etaFunction`, `shadingFunction` and a `main` that writes
    /// `vec4(swg_backdrop(q), 1)` with q = `vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal)`.
    static var backdropFragment: String {
        header + etaFunction + shadingFunction + """
        uniform vec2 u_centre;
        uniform float u_halfDiagonal;
        out vec4 color;
        void main() {
            float q = vc_radialBackdropQ(gl_FragCoord.xy, u_centre, u_halfDiagonal);
            color = vec4(swg_backdrop(q), 1.0);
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
    static let vertexName: String = "standing-wave-garden-lit.vert"
    /// The shader-library name of the backdrop vertex stage (diagnostics only).
    static let backdropVertexName: String = "standing-wave-garden-backdrop.vert"
    /// The shader-library name of the backdrop fragment program (diagnostics only).
    static let backdropFragmentName: String = "standing-wave-garden-backdrop.frag"

    /// The shader-library name of program class `program`'s fragment (diagnostics only). Cost: O(1).
    static func fragmentName(program: Int) -> String {
        switch program {
        case frameProgram: return "standing-wave-garden-frame.frag"
        case wallsProgram: return "standing-wave-garden-walls.frag"
        case socketsProgram: return "standing-wave-garden-sockets.frag"
        case thornsProgram: return "standing-wave-garden-thorns.frag"
        case membranesProgram: return "standing-wave-garden-membranes.frag"
        case seedsProgram: return "standing-wave-garden-seeds.frag"
        case backdropProgram: return backdropFragmentName
        default: return "standing-wave-garden-unknown.frag"
        }
    }

    /// The program of class `classIndex` for `LitPartDrawing`: the part vertex stage and the pre-expanded fragment for
    /// 0 … 5, the backdrop stages for 6. When the expansion fails the unexpanded fragment is returned, so the renderer
    /// build throws and the drawing falls back (fail closed); an index outside 0 … 6 gives a fragment with an `#error`
    /// line (fail closed). Cost: O(1) after the first use (cached). Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        if let source = programSources[classIndex] { return source }
        return LitProgramSource(vertex: vertex,
                                fragment: "#error unknown Standing Wave Garden program class \(classIndex)\n",
                                vertexName: vertexName, fragmentName: fragmentName(program: classIndex))
    }

    /// The seven programs (six part classes and the backdrop), expanded once.
    private static let programSources: [Int: LitProgramSource] = {
        var table: [Int: LitProgramSource] = [:]
        for program in partPrograms {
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

    /// The crest gain uniform `u_crest`: (crestBase, crestSpan, solvedGain when `solved`, else 1), so the shader's
    /// (x + y · η · p) · z equals `GardenLook.crestGain(eta:pulse:solved:)`. Range: a checked look. Cost: O(1).
    /// Deterministic.
    static func crest(look: GardenLook, solved: Bool) -> SIMD3<Double> {
        SIMD3<Double>(look.crestBase, look.crestSpan, solved ? look.solvedGain : 1)
    }

    /// The emissive cores `u_core`: (seedCore · seedSize, socketCore, markCore), the product formed in Double as the
    /// twin `GardenShading` forms it. Range: a checked look and variety. Cost: O(1). Deterministic.
    static func core(look: GardenLook, variety: GardenVariety) -> SIMD3<Double> {
        SIMD3<Double>(look.seedCore * variety.seedSize, look.socketCore, look.markCore)
    }

    /// The bed uniform `u_bed` of bed `bed` under `states`: (the bed's left wall, its heights count − 1); (0, 0) for a
    /// bed the states have no heights of (the bed then draws η 0 everywhere). Cost: O(1). Deterministic.
    static func bed(_ bed: Int, states: GardenStateUniforms) -> SIMD2<Float> {
        guard bed >= 0, bed < states.heights.count, bed < states.lefts.count else { return SIMD2<Float>(0, 0) }
        return SIMD2<Float>(states.lefts[bed], Float(max(states.heights[bed].count - 1, 0)))
    }

    /// Writes the look uniforms of `look` into the bound `program` (call after `use()`): the `LitLight` terms, the
    /// palette's crest colour (`GardenLook.crestColour(_:)`), the crest gain with the solved factor of `states`, the
    /// film (min, max, index, share), the cores (seed · seedSize of `states.variety`, socket, mark), the warn tint and
    /// the backdrop's `RadialGradient.uniforms` of `states.palette` (`GardenLook.backdrop(_:)`), each as Float. The
    /// `GardenShading` constants are part of the source. A uniform the compiler removed from this program is skipped.
    /// Cost: O(1).
    @MainActor
    static func setLookUniforms(_ program: ShaderProgram, look: GardenLook, states: GardenStateUniforms) {
        LitProgramUniforms.setLight(program, look.light)
        program.setIfPresent(crestColourUniform, look.crestColour(states.palette))
        program.setIfPresent(crestUniform, crest(look: look, solved: states.solved))
        program.setIfPresent(filmUniform, SIMD4<Float>(Float(look.filmMin), Float(look.filmMax),
                                                      Float(look.filmIndex), Float(look.filmShare)))
        program.setIfPresent(coreUniform, core(look: look, variety: states.variety))
        program.setIfPresent(warnUniform, look.warnTint)
        RadialBackdropFrame.setGradient(program, look.backdrop(states.palette), inner: backdropInnerUniform,
                                        outer: backdropOuterUniform, shape: backdropShapeUniform)
    }

    /// Writes the per-membrane-draw uniforms of bed `bed` (research D2, D4): `u_heights` (97, the bed's profile padded
    /// with 0 through the shared `UniformArrayPadding.padded`), `u_bed` (left, length; `bed(_:states:)`) and
    /// `u_adjustable` (1 when the bed's mode dial turns, else 0; an unknown bed 0, its marks metal). Cost: O(97).
    @MainActor
    static func setBed(_ program: ShaderProgram, states: GardenStateUniforms, bed: Int) {
        let heights: [Float] = bed >= 0 && bed < states.heights.count ? states.heights[bed] : []
        setFloatArray(program, heightsUniform, UniformArrayPadding.padded(heights, count: heightSlots))
        program.setIfPresent(bedUniform, Self.bed(bed, states: states))
        let turns: Bool = bed >= 0 && bed < states.modeAdjustable.count && states.modeAdjustable[bed]
        program.setIfPresent(adjustableUniform, Float(turns ? 1 : 0))
    }

    /// Writes the per-wall-draw uniform `u_adjustable` of wall `wall` (1 when the wall moves, else 0; an unknown wall
    /// 0, a metal lock). Cost: O(1).
    @MainActor
    static func setWall(_ program: ShaderProgram, states: GardenStateUniforms, wall: Int) {
        let moves: Bool = wall >= 0 && wall < states.wallAdjustable.count && states.wallAdjustable[wall]
        program.setIfPresent(adjustableUniform, Float(moves ? 1 : 0))
    }

    /// Writes the state uniforms of `states` (research D2): `u_placed` (12) and `u_snagged` (12), each padded with 0
    /// through the shared `UniformArrayPadding.padded` (non-finite entries 0, so an unknown slot draws unplaced or
    /// unswept; a code past the count draws metal through `u_counts`), and `u_counts` (seeds, thorns).
    /// Cost: O(24).
    @MainActor
    static func setStates(_ program: ShaderProgram, states: GardenStateUniforms) {
        setFloatArray(program, placedUniform, UniformArrayPadding.padded(states.placed, count: placedSlots))
        setFloatArray(program, snaggedUniform, UniformArrayPadding.padded(states.snagged, count: snaggedSlots))
        program.setIfPresent(countsUniform, SIMD2<Float>(Float(max(states.seedCount, 0)),
                                                        Float(max(states.thornCount, 0))))
    }

    /// Writes `u_pulse`, the standing pulse of the drawn beat (`GardenShading.pulse(look:variety:beat:)`); a
    /// non-finite value writes 1 (no pulse). Cost: O(1).
    @MainActor
    static func setPulse(_ program: ShaderProgram, pulse: Double) {
        program.setIfPresent(pulseUniform, pulse.isFinite ? pulse : 1)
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
