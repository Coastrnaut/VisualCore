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

    /// The draw order of the program classes (plan §Context lifecycle): the backdrop first (depth writes off), then
    /// frame, cages, chambers, sources, rings and lights.
    static let programOrder: [Int] = [backdropProgram, frameProgram, cagesProgram, chambersProgram, sourcesProgram,
                                      ringsProgram, lightsProgram]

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

    /// The `main` of each part program (after `header`, the define and `shadingFunction`): decodes the class, the
    /// intensity, the dial and the layer for `PP_PROGRAM` (see the file header) and writes `vec4(pp_shade(…), 1)`
    /// (opaque).
    private static var partMain: String {
        """
        uniform float u_lanes;
        uniform float u_dial;
        uniform float u_intensity[\(facetSlots)];
        uniform float u_rings[\(ringSlots)];
        uniform float u_cages[\(cageSlots)];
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
            color = vec4(pp_shade(cls, v_normal, v_toViewer, intensity, dial, layer), 1.0);
        }

        """
    }

    /// The fragment program of part program class `program` (0 frame, 1 cages, 2 chambers, 3 sources, 4 rings,
    /// 5 lights): `header`, `#define PP_PROGRAM <program>`, `shadingFunction` and the decoding `main`.
    /// Cost: O(source length). Deterministic.
    static func fragment(program: Int) -> String {
        header + "#define PP_PROGRAM \(program)\n" + shadingFunction + partMain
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
        default: return "phase-prism-unknown.frag"
        }
    }

    /// The program of class `classIndex` for `LitPartDrawing`: the part vertex stage and the pre-expanded fragment for
    /// 0 … 5, the backdrop stages for 6. When the expansion fails the unexpanded fragment is returned, so the renderer
    /// build throws and the drawing falls back (fail closed); an index outside 0 … 6 gives a fragment with an `#error`
    /// line (fail closed). Cost: O(1) after the first use (cached). Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        if let source = programSources[classIndex] { return source }
        return LitProgramSource(vertex: vertex,
                                fragment: "#error unknown Phase Prism program class \(classIndex)\n",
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
