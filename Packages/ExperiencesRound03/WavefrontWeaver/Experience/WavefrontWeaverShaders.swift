// WavefrontWeaverShaders — feature R03-G18-05 T-R03G1805-010, 014, 018, 022 (agent C) (FR-R03G1805-001 … 005, 007, 008;
// research D4, D5, D6, D8, D9; contracts/shaders.md; contracts/look.md §WeaveShading). The GLSL ES 3.00 sources of the
// lit Wavefront Weaver drawing: the shared vertex stage `LitProgramUniforms.vertex` (world-space meshes; `v_normal`,
// `v_toViewer`, `v_uv`, `v_world`), one fragment program per `WeaveProgram` chosen by `#define WW_PROGRAM` (0 ground,
// 1 marks, 2 source, 3 shells, 4 nodes) and the backdrop (program 5): a full-screen quad of
// `RadialBackdropFrame.vertexSource` shaded by the palette's radial gradient around the projected bounds centre.
// Look values, states and the beat are uniforms, never defines, so a tier change, a move or a beat recompiles nothing.
//
// Every part program defines `vec3 ww_colour(int cls, vec3 n, vec3 v, float value, float gain)`, the GPU twin of
// `WeaveShading.colour` for its own classes (class numbers are `WeavePartClass.rawValue`), operation for operation, in
// linear light before the fit. With base = the shared lit base, spec = the shared specular as a grey, h = the source's
// wheel hue, lamp(c, a, k) = the shared lamp and glass(t) = the shared glass of tint t without a film:
// - bed, rock, frameQuiet, handLocked, bodyBlock: cap(c * albedo * base + spec, metalCap) with c = seabed, stone,
//   steel, steel, tint(steel, h, blockTint);
// - ringLit cap(lamp(pearl, albedo, ringDim), cap); ringBlaze lamp(pearl, albedo, ringCore), uncapped; ringDark as
//   ringLit with metalCap;
// - frameBurning, nodeFault: cap(lamp(tint(steel, red, warnTint), albedo, ringDim), cap);
// - bodyBall cap(glass(tint(frosted, h, bodyTint)), glassCap); oscillator cap(lamp(h, lampAlbedo, oscCore * gain),
//   cap); handTurn cap(lamp(frosted, albedo, handCore), cap);
// - shell cap(glass(tint(ramp(value), h, shellHueShare)) + ramp(value) * (shellGlow * w * gain), cap), w = (value + 1)
//   / 2 with value clamped to -1 ... 1;
// - nodeBead lamp(pearl, lampAlbedo, nodeCore * nodeGlow * gain), uncapped.
// `ww_encode` then applies the shared fit and the sRGB encoding; opaque classes write alpha 1, a shell writes its
// encoded colour times its opacity and the opacity (`ww_opacity`, twin `WeaveShading.opacity`).
//
// Decoding (research D1, D2): source and shells parts carry the part code of `WeavePartCodes` in uv.x; marks, nodes and
// shells find their cell from the world position by `ww_cell`, the twin of `WeaveShading.cell(at:size:)` (its index in
// cells order, x fastest), and read `u_marks` or `u_field` there. The class rules are the twin's
// `WeaveShading.partClass`: a mark fragment on a cell without a mark takes ringDark; a source code at or past the count
// `u_centre.w` takes the body, so an uncoded part (count 0) is all body; an uncoded shells part (count 0) has gain 1.
//
// Constants have one owner: every colour, albedo, cap and power is interpolated from `WeaveShading` through
// `GLSLLiteral`, the code scale and the pulse unit from `WeavePartCodes`, the lift from the scene compiler. The game
// source defines only `ww_` functions; every shared function comes from an include. No version directive: the shared
// `ShaderLibrary` writes it. The hues are not levelled (spec clarify Q5), so `vc/level.glsl` is not included.
//
// Numeric guards: vectors are normalised by the shared guards; theta is 0 at the source's centre, where atan is
// undefined; cell indices are clamped into the lattice; phases are reduced by the shared gain before a sine; the beat
// is reduced on the CPU. Float and int are highp in every fragment.
//
// Uniform budget (vectors, arrays times size, without `u_mvp`; limit 32): each part program has `u_eye` (vertex stage)
// and the six light uniforms, 7 in all; ground adds `u_class` (8); marks `u_lattice`, `u_marks[16]`, `u_markLook` (25);
// source `u_wheel`, `u_source`, `u_centre`, `u_sourceLook`, `u_beat` (12); shells `u_wheel`, `u_lattice`,
// `u_field[16]`, `u_shell`, `u_shellLook`, `u_shellWave` (28); nodes `u_lattice`, `u_marks[16]`, `u_nodeLook`, `u_beat`
// (26); the backdrop `u_centre`, `u_halfDiagonal`, `u_inner`, `u_outer`, `u_radial` (5). A program declares only its
// own.
//
// Highlight — feature R03-G18-06 T-R03G1806-036 (US3; FR-R03G1806-007; research D7; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md §Highlight, §iOS drawing): two more program
// classes draw the part that holds the selection, 6 the marks and 7 one source. Each is the source of its base class
// 1 or 2 with `#define WW_HIGHLIGHT` after `WW_PROGRAM`, then `highlightFunctions(program:)` (the includes
// `vc/highlight.glsl` and `vc/saturate.glsl`, the three `HighlightUniforms` declarations and `ww_highlightRole`,
// `ww_raisedCap`, `ww_highlighted`, twins of `WeaveShading.highlightRole` and of the highlight of
// `WeaveShading.colour`) and its own `main` (`highlightMain`), which decodes as `partMain` does and lights the
// fragments whose code is covered: the vertex code of a source, the cell index of a mark. A fragment outside the
// covered codes has strength 0 and keeps its plain colour. The texts of classes 0 … 5 are those of R03-G18-05 byte
// for byte, and `WeaveProgram` has no case for a variant. The three scalars raise the vectors of the bases (25, 12)
// to 28 and 15.
//
// Thread affinity: the sources are pure strings built once per process on any thread; every uniform writer touches a
// `ShaderProgram` and is `@MainActor`, called inside a draw with the context current.
#if os(iOS)
import Foundation
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import WavefrontWeaverCore
import WavefrontWeaverScene

/// The GLSL ES 3.00 sources and uniform writers of the lit Wavefront Weaver drawing (see the file header; internal:
/// tests use `@testable import`).
///
/// Cost: the sources are built once (cached in `table`); every writer is O(1) or O(64). Deterministic: no time,
/// randomness or global state is read.
enum WavefrontWeaverShaders {
    // MARK: Uniform names

    /// The uniform names of the Wavefront Weaver programs (contracts/shaders.md §Uniforms).
    enum Uniform {
        /// `mat4` projection · view (world-space meshes), `LitProgramUniforms.mvpUniform` (vertex stage only).
        static let mvp: String = LitProgramUniforms.mvpUniform
        /// `vec3` world position of the camera, `LitProgramUniforms.eyeUniform` (vertex stage only).
        static let eye: String = LitProgramUniforms.eyeUniform
        /// `vec4` the hue wheel (steps, lightness, chroma, start radians), `HueWheel.z12.uniforms`.
        static let wheel: String = "u_wheel"
        /// `vec4` (sizeX, sizeY, sizeZ, source count).
        static let lattice: String = "u_lattice"
        /// `vec4[16]` the interference value of cell i in component i mod 4 of vector i ÷ 4.
        static let field: String = "u_field"
        /// `vec4[16]` the mark code 0 … 4 of every cell, packed as `field`.
        static let marks: String = "u_marks"
        /// `float` 0 bed, 1 rock.
        static let groundClass: String = "u_class"
        /// `vec4` (ringCore, ringDim, warnTint, woven 0/1).
        static let markLook: String = "u_markLook"
        /// `vec4` (hue step, phase, anchored 0/1, locked 0/1) of the drawn source.
        static let source: String = "u_source"
        /// Program 2: `vec4` the source's world centre and its piece count. Backdrop: `vec2` the centre in pixels,
        /// `RadialBackdropFrame.centreUniform`.
        static let centre: String = RadialBackdropFrame.centreUniform
        /// `vec4` (oscCore, handCore, bodyTint, chaseAmplitude).
        static let sourceLook: String = "u_sourceLook"
        /// `vec4` (beat, beat period, shellRim, rhythmAmplitude); programs 2 and 4.
        static let beat: String = "u_beat"
        /// `vec4` (hue step, drawn radius count or 0, beat, beat period).
        static let shell: String = "u_shell"
        /// `vec4` (shellAlpha · shellOpacity, alphaFloor, shellHueShare, shellGlow).
        static let shellLook: String = "u_shellLook"
        /// `vec4` (shellRim, pulseAmplitude, pulseLength · wavePace, 0).
        static let shellWave: String = "u_shellWave"
        /// `vec4` (nodeCore · nodeGlow, ringDim, warnTint, 0).
        static let nodeLook: String = "u_nodeLook"
        /// `float` half the framebuffer diagonal in pixels, `RadialBackdropFrame.halfDiagonalUniform`.
        static let halfDiagonal: String = RadialBackdropFrame.halfDiagonalUniform
        /// `vec3` linear inner colour of the palette's backdrop.
        static let backdropInner: String = "u_inner"
        /// `vec3` linear outer colour of the backdrop.
        static let backdropOuter: String = "u_outer"
        /// `vec2` the backdrop's (radius, falloff).
        static let backdropShape: String = "u_radial"
    }

    // MARK: Programs and sizes

    /// The part program classes 0 … 4 in `WW_PROGRAM` order.
    static let partPrograms: [Int] = [WeaveProgram.ground.rawValue, WeaveProgram.marks.rawValue,
                                      WeaveProgram.source.rawValue, WeaveProgram.shells.rawValue,
                                      WeaveProgram.nodes.rawValue]

    /// The program class of the full-screen backdrop quad, 5.
    static let backdropProgram: Int = WeaveProgram.backdrop.rawValue

    // MARK: Highlight variants (R03-G18-06)

    /// The marks program with `WW_HIGHLIGHT` (`WW_PROGRAM` 1): the marks part while a mark is selected.
    static let marksHighlightProgram: Int = 6
    /// The source program with `WW_HIGHLIGHT` (`WW_PROGRAM` 2): the source part of the selected source.
    static let sourceHighlightProgram: Int = 7
    /// The highlight variant classes 6 and 7.
    static let highlightPrograms: [Int] = [marksHighlightProgram, sourceHighlightProgram]

    /// The class order of a frame: `WeaveProgram.drawOrder` with each variant right after its base class, so a selected
    /// source still lies behind its shells and a selected mark still follows them: 5, 0, 2, 7, 3, 1, 6, 4.
    ///
    /// Range: every class once. Cost: built once. Deterministic.
    static let drawOrder: [Int] = {
        var order: [Int] = []
        for program in WeaveProgram.drawOrder {
            order.append(program)
            if let variant = highlightVariant(of: program) { order.append(variant) }
        }
        return order
    }()

    /// The highlight variant of `classIndex`: marks 1 → 6, source 2 → 7; nil when it has none (the variants included).
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    static func highlightVariant(of classIndex: Int) -> Int? {
        switch classIndex {
        case WeaveProgram.marks.rawValue: return marksHighlightProgram
        case WeaveProgram.source.rawValue: return sourceHighlightProgram
        default: return nil
        }
    }

    /// The program a highlight variant shades as: 6 → marks, 7 → source; nil for every other class.
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    static func highlightBase(of classIndex: Int) -> WeaveProgram? {
        switch classIndex {
        case marksHighlightProgram: return .marks
        case sourceHighlightProgram: return .source
        default: return nil
        }
    }

    /// The number of cells `u_field` and `u_marks` hold: 64, four per vector.
    static let cellSlots: Int = 64

    /// The coded pieces of a source part: body, oscillator, hand.
    static let sourcePieces: Int = 3

    // MARK: Literals (one owner: `WeaveShading`)

    /// A scalar as a GLSL float literal. Cost: O(1). Deterministic.
    private static func lit(_ value: Double) -> String {
        GLSLLiteral.float(value)
    }

    /// A colour as a GLSL vec3 literal. Cost: O(1). Deterministic.
    private static func lit(_ value: SIMD3<Double>) -> String {
        GLSLLiteral.vec3(value)
    }

    /// The GLSL class number of `partClass` (`WeavePartClass.rawValue`) as source text. Cost: O(1).
    private static func cls(_ partClass: WeavePartClass) -> String {
        "\(partClass.rawValue)"
    }

    // MARK: Sources

    /// The fragment header: highp precision and the shared includes. No version directive (the shared library writes
    /// it).
    static let header: String = """
    precision highp float;
    precision highp int;
    #include "vc/lighting.glsl"
    #include "vc/glass.glsl"
    #include "vc/hue.glsl"
    #include "vc/wave.glsl"
    #include "vc/radial.glsl"
    #include "vc/code.glsl"
    #include "vc/lamp.glsl"
    #include "vc/fit.glsl"
    #include "vc/color.glsl"

    """

    /// The shared vertex stage `LitProgramUniforms.vertex`: position, normal and uv in world space (locations 0 … 2);
    /// outputs `v_normal`, `v_toViewer`, `v_uv` and `v_world`.
    static let vertex: String = LitProgramUniforms.vertex

    /// The backdrop vertex stage `RadialBackdropFrame.vertexSource`; no varyings.
    static let backdropVertex: String = RadialBackdropFrame.vertexSource

    /// The terms every part program shares: the light uniforms, `ww_base`, `ww_spec`, `ww_matte` and `ww_encode`.
    /// Cost: O(source length) to build. Deterministic.
    private static let commonFunctions: String = {
        let albedo: String = lit(WeaveShading.albedo)
        let metalCap: String = lit(WeaveShading.metalCap)
        return """
        \(LitProgramUniforms.lightDeclarations)\
        // The shared lit base term.
        vec3 ww_base(vec3 n, vec3 v) {
            return vc_litBase(n, v, u_key, u_keyI, u_sky, u_ground);
        }
        // The shared specular term as a grey.
        vec3 ww_spec(vec3 n, vec3 v) {
            return vec3(vc_litSpecular(n, v, u_key, u_specPow, u_specI));
        }
        // A dark lit surface of colour c, capped at metalCap.
        vec3 ww_matte(vec3 c, vec3 base, vec3 spec) {
            return vc_capLuminance(c * \(albedo) * base + spec, \(metalCap));
        }
        // A linear colour fitted and sRGB-encoded.
        vec3 ww_encode(vec3 linear) {
            return vc_srgbEncode(vc_fitLuminance(linear));
        }

        """
    }()

    /// The cell lookup of the marks, shells and nodes programs: `u_lattice` and `ww_cell`, the index in cells order of
    /// the cell a world point lies in (twin `WeaveShading.cell(at:size:)`: half up, clamped). Cost: O(source length).
    private static let cellFunctions: String = {
        let lift: String = lit(WavefrontWeaverSceneCompiler.layerLift)
        return """
        uniform vec4 u_lattice;
        // The cell index of a world point.
        int ww_cell(vec3 p) {
            vec3 s = u_lattice.xyz;
            vec3 q = vec3(p.x + (s.x - 1.0) * 0.5, (s.y - 1.0) * 0.5 - p.z, p.y - \(lift));
            vec3 c = clamp(floor(q + 0.5), vec3(0.0), s - 1.0);
            return int(c.x + s.x * (c.y + s.y * c.z) + 0.5);
        }

        """
    }()

    /// The mark lookup and the warn lamp of the marks and nodes programs: `u_marks`, `ww_mark` (the code 0 … 4 of cell
    /// i) and `ww_warn` (twin `WeaveShading.warnColour` as a lamp capped at `cap`). Cost: O(source length).
    private static let markFunctions: String = {
        let albedo: String = lit(WeaveShading.albedo)
        let steel: String = lit(WeaveShading.steel)
        let red: String = lit(WeaveShading.red)
        let cap: String = lit(WeaveShading.cap)
        return """
        uniform vec4 u_marks[\(cellSlots / 4)];
        // The mark code of cell i.
        int ww_mark(int i) {
            return int(u_marks[i >> 2][i & 3] + 0.5);
        }
        // The warning lamp: steel towards red by warnTint, never emitting.
        vec3 ww_warn(vec3 base, vec3 spec, float warnTint, float core) {
            vec3 warn = vc_glassTint(\(steel), \(red), warnTint);
            return vc_capLuminance(vc_litLamp(warn, \(albedo), base, spec, core), \(cap));
        }

        """
    }()

    /// Program 0, bed and rock: `ww_groundClass()` and `ww_colour`. Cost: O(source length).
    private static let groundFunctions: String = {
        let seabed: String = lit(WeaveShading.seabed)
        let stone: String = lit(WeaveShading.stone)
        return """
        uniform float u_class;
        // The class of the drawn part.
        int ww_groundClass() {
            return u_class > 0.5 ? \(cls(.rock)) : \(cls(.bed));
        }
        // The linear colour of bed or rock; value and gain are not read.
        vec3 ww_colour(int cls, vec3 n, vec3 v, float value, float gain) {
            vec3 base = ww_base(n, v);
            vec3 spec = ww_spec(n, v);
            return ww_matte(cls == \(cls(.rock)) ? \(stone) : \(seabed), base, spec);
        }

        """
    }()

    /// Program 1, rings and frames: `ww_markClass(int mark)` and `ww_colour`. Cost: O(source length).
    private static let marksFunctions: String = {
        let albedo: String = lit(WeaveShading.albedo)
        let steel: String = lit(WeaveShading.steel)
        let pearl: String = lit(WeaveShading.pearl)
        let cap: String = lit(WeaveShading.cap)
        let metalCap: String = lit(WeaveShading.metalCap)
        return """
        uniform vec4 u_markLook;
        // The class of a mark code; a cell without a mark takes ringDark.
        int ww_markClass(int mark) {
            if (mark == 1) {
                return u_markLook.w > 0.5 ? \(cls(.ringBlaze)) : \(cls(.ringLit));
            }
            if (mark == 3) {
                return \(cls(.frameQuiet));
            }
            if (mark == 4) {
                return \(cls(.frameBurning));
            }
            return \(cls(.ringDark));
        }
        // The linear colour of a ring or frame; value and gain are not read.
        vec3 ww_colour(int cls, vec3 n, vec3 v, float value, float gain) {
            vec3 base = ww_base(n, v);
            vec3 spec = ww_spec(n, v);
            if (cls == \(cls(.frameQuiet))) {
                return ww_matte(\(steel), base, spec);
            }
            if (cls == \(cls(.frameBurning))) {
                return ww_warn(base, spec, u_markLook.z, u_markLook.y);
            }
            if (cls == \(cls(.ringBlaze))) {
                return vc_litLamp(\(pearl), \(albedo), base, spec, u_markLook.x);
            }
            vec3 dim = vc_litLamp(\(pearl), \(albedo), base, spec, u_markLook.y);
            return vc_capLuminance(dim, cls == \(cls(.ringLit)) ? \(cap) : \(metalCap));
        }

        """
    }()

    /// Program 2, one source: `ww_sourceClass(int code)`, `ww_chaseGain(float theta)`, `ww_theta(vec3 p)` and
    /// `ww_colour`. Cost: O(source length).
    private static let sourceFunctions: String = {
        let albedo: String = lit(WeaveShading.albedo)
        let lampAlbedo: String = lit(WeaveShading.lampAlbedo)
        let steel: String = lit(WeaveShading.steel)
        let frosted: String = lit(WeaveShading.frosted)
        let cap: String = lit(WeaveShading.cap)
        let glassCap: String = lit(WeaveShading.glassCap)
        let blockTint: String = lit(WeaveShading.blockTint)
        let rimPower: String = lit(WeaveShading.rimPower)
        let steps: String = lit(Double(WavefrontWeaverLevel.steps))
        return """
        uniform vec4 u_wheel;
        uniform vec4 u_source;
        uniform vec4 u_centre;
        uniform vec4 u_sourceLook;
        uniform vec4 u_beat;
        // The class of a piece code; a code at or past the piece count takes the body.
        int ww_sourceClass(int code) {
            if (code < int(u_centre.w + 0.5)) {
                if (code == 1) {
                    return \(cls(.oscillator));
                }
                if (code == 2) {
                    return u_source.w > 0.5 ? \(cls(.handLocked)) : \(cls(.handTurn));
                }
            }
            return u_source.z > 0.5 ? \(cls(.bodyBlock)) : \(cls(.bodyBall));
        }
        // The mesh angle of a world point about the source: (sin, -cos) in world x and z; 0 at the centre.
        float ww_theta(vec3 p) {
            vec2 d = p.xz - u_centre.xz;
            return d.x == 0.0 && d.y == 0.0 ? 0.0 : atan(d.x, -d.y);
        }
        // The chase's gain at angle theta (twin WeaveShading.chaseGain).
        float ww_chaseGain(float theta) {
            float position = theta / 6.283185307179586 - u_source.y / \(steps) + 0.25;
            return vc_travellingGain(1.0, u_sourceLook.w, 1.0, 0.0, position, u_beat.x, u_beat.y);
        }
        // The linear colour of a source piece; gain is the oscillator's, value is not read.
        vec3 ww_colour(int cls, vec3 n, vec3 v, float value, float gain) {
            vec3 base = ww_base(n, v);
            vec3 spec = ww_spec(n, v);
            if (cls == \(cls(.handLocked))) {
                return ww_matte(\(steel), base, spec);
            }
            if (cls == \(cls(.handTurn))) {
                return vc_capLuminance(vc_litLamp(\(frosted), \(albedo), base, spec, u_sourceLook.y), \(cap));
            }
            vec3 h = vc_hueWheel(u_source.x, u_wheel.x, u_wheel.y, u_wheel.z, u_wheel.w);
            if (cls == \(cls(.oscillator))) {
                return vc_capLuminance(vc_litLamp(h, \(lampAlbedo), base, spec, u_sourceLook.x * gain), \(cap));
            }
            if (cls == \(cls(.bodyBlock))) {
                return ww_matte(vc_glassTint(\(steel), h, \(blockTint)), base, spec);
            }
            vec3 tint = vc_glassTint(\(frosted), h, u_sourceLook.z);
            vec3 glass = vc_glassColour(tint, \(albedo), base, spec, n, v, \(rimPower), u_beat.z, vec3(0.0), 1.0);
            return vc_capLuminance(glass, \(glassCap));
        }

        """
    }()

    /// Program 3, one source's shells: `ww_field(int i)`, `ww_ramp(float value)`, `ww_pulseGain(int code)`,
    /// `ww_opacity(float value)` and `ww_colour`. Cost: O(source length).
    private static let shellsFunctions: String = {
        let albedo: String = lit(WeaveShading.albedo)
        let trough: String = lit(WeaveShading.trough)
        let still: String = lit(WeaveShading.still)
        let crest: String = lit(WeaveShading.crest)
        let cap: String = lit(WeaveShading.cap)
        let rimPower: String = lit(WeaveShading.rimPower)
        let radii: String = lit(Double(WeavePartCodes.maxRadii))
        return """
        uniform vec4 u_wheel;
        uniform vec4 u_field[\(cellSlots / 4)];
        uniform vec4 u_shell;
        uniform vec4 u_shellLook;
        uniform vec4 u_shellWave;
        // The interference value of cell i.
        float ww_field(int i) {
            return u_field[i >> 2][i & 3];
        }
        // The 3-stop ramp trough, still, crest at value (twin WeaveShading.ramp).
        vec3 ww_ramp(float value) {
            float x = clamp(value, -1.0, 1.0);
            vec3 low = \(trough);
            vec3 mid = \(still);
            vec3 high = \(crest);
            return x < 0.0 ? low + (mid - low) * (x + 1.0) : mid + (high - mid) * x;
        }
        // The outward pulse's gain on radius code (twin WeaveShading.pulseGain); 1 for an uncoded part.
        float ww_pulseGain(int code) {
            if (u_shell.y < 0.5) {
                return 1.0;
            }
            float position = (float(code) + 0.5) / \(radii);
            return vc_travellingGain(1.0, u_shellWave.y, u_shellWave.z, 0.0, position, u_shell.z, u_shell.w);
        }
        // 0 at a trough, 1 at a crest (twin WeaveShading.crestWeight).
        float ww_crestWeight(float value) {
            return (clamp(value, -1.0, 1.0) + 1.0) / 2.0;
        }
        // The opacity at value (twin WeaveShading.opacity).
        float ww_opacity(float value) {
            float share = u_shellLook.y + (1.0 - u_shellLook.y) * ww_crestWeight(value);
            return min(1.0, u_shellLook.x * share);
        }
        // The linear colour of a shell at value with the pulse's gain; cls is always shell.
        vec3 ww_colour(int cls, vec3 n, vec3 v, float value, float gain) {
            vec3 base = ww_base(n, v);
            vec3 spec = ww_spec(n, v);
            vec3 h = vc_hueWheel(u_shell.x, u_wheel.x, u_wheel.y, u_wheel.z, u_wheel.w);
            vec3 ramp = ww_ramp(value);
            vec3 tint = vc_glassTint(ramp, h, u_shellLook.z);
            vec3 glass = vc_glassColour(tint, \(albedo), base, spec, n, v, \(rimPower), u_shellWave.x, vec3(0.0), 1.0);
            return vc_capLuminance(glass + ramp * (u_shellLook.w * ww_crestWeight(value) * gain), \(cap));
        }

        """
    }()

    /// Program 4, the beads: `ww_nodeClass(int mark)`, `ww_beadGain()` and `ww_colour`. Cost: O(source length).
    private static let nodesFunctions: String = {
        let lampAlbedo: String = lit(WeaveShading.lampAlbedo)
        let pearl: String = lit(WeaveShading.pearl)
        return """
        uniform vec4 u_nodeLook;
        uniform vec4 u_beat;
        // The class of a bead on a cell of this mark code; a burning forbidden cell is the fault.
        int ww_nodeClass(int mark) {
            return mark == 4 ? \(cls(.nodeFault)) : \(cls(.nodeBead));
        }
        // The beads' breathing gain (twin WeaveShading.beadGain).
        float ww_beadGain() {
            return vc_travellingGain(1.0, 0.0, 1.0, u_beat.w, 0.0, u_beat.x, u_beat.y);
        }
        // The linear colour of a bead with its breathing gain; value is not read.
        vec3 ww_colour(int cls, vec3 n, vec3 v, float value, float gain) {
            vec3 base = ww_base(n, v);
            vec3 spec = ww_spec(n, v);
            if (cls == \(cls(.nodeFault))) {
                return ww_warn(base, spec, u_nodeLook.z, u_nodeLook.y);
            }
            return vc_litLamp(\(pearl), \(lampAlbedo), base, spec, u_nodeLook.x * gain);
        }

        """
    }()

    /// The functions and uniforms of part program `program` (after `header`): the shared terms, then the program's own
    /// lookups, class rule and `ww_colour`; empty for the backdrop. It declares no varying, output or `main`, so a
    /// parity test can append its own. Cost: O(source length). Deterministic.
    static func functions(program: WeaveProgram) -> String {
        switch program {
        case .ground: return commonFunctions + groundFunctions
        case .marks: return commonFunctions + cellFunctions + markFunctions + marksFunctions
        case .source: return commonFunctions + sourceFunctions
        case .shells: return commonFunctions + cellFunctions + shellsFunctions
        case .nodes: return commonFunctions + cellFunctions + markFunctions + nodesFunctions
        case .backdrop: return ""
        }
    }

    /// The varyings, the output and the one `main` that `WW_PROGRAM` selects: decodes the class, value and gain and
    /// writes the encoded colour, opaque or (shells) times its opacity with the opacity. Cost: O(source length).
    static let partMain: String = {
        let scale: Int = WeavePartCodes.scale
        return """
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        #if WW_PROGRAM == \(WeaveProgram.ground.rawValue)
        void main() {
            color = vec4(ww_encode(ww_colour(ww_groundClass(), v_normal, v_toViewer, 0.0, 1.0)), 1.0);
        }
        #elif WW_PROGRAM == \(WeaveProgram.marks.rawValue)
        void main() {
            int cls = ww_markClass(ww_mark(ww_cell(v_world)));
            color = vec4(ww_encode(ww_colour(cls, v_normal, v_toViewer, 0.0, 1.0)), 1.0);
        }
        #elif WW_PROGRAM == \(WeaveProgram.source.rawValue)
        void main() {
            int cls = ww_sourceClass(vc_vertexCode(v_uv.x, \(scale)));
            float gain = cls == \(cls(.oscillator)) ? ww_chaseGain(ww_theta(v_world)) : 1.0;
            color = vec4(ww_encode(ww_colour(cls, v_normal, v_toViewer, 0.0, gain)), 1.0);
        }
        #elif WW_PROGRAM == \(WeaveProgram.shells.rawValue)
        void main() {
            float value = ww_field(ww_cell(v_world));
            float gain = ww_pulseGain(vc_vertexCode(v_uv.x, \(scale)));
            float a = ww_opacity(value);
            color = vec4(ww_encode(ww_colour(\(cls(.shell)), v_normal, v_toViewer, value, gain)) * a, a);
        }
        #elif WW_PROGRAM == \(WeaveProgram.nodes.rawValue)
        void main() {
            int cls = ww_nodeClass(ww_mark(ww_cell(v_world)));
            color = vec4(ww_encode(ww_colour(cls, v_normal, v_toViewer, 0.0, ww_beadGain())), 1.0);
        }
        #endif

        """
    }()

    // MARK: Highlight sources (R03-G18-06)

    /// `SelectionHighlight.raisedCap` of `cap` as a GLSL float literal. Cost: O(1). Deterministic.
    private static func raised(_ cap: Double) -> String {
        lit(SelectionHighlight<Int>.raisedCap(cap))
    }

    /// The role and the raised cap of the marks classes: `ww_highlightRole(int cls)`, `ww_raisedCap(int cls)`.
    /// Cost: O(source length). Deterministic.
    private static let marksHighlightRoles: String = {
        let steel: String = lit(WeaveShading.steel)
        let red: String = lit(WeaveShading.red)
        return """
        // The role colour a highlight adds to a ring or frame (twin WeaveShading.highlightRole).
        vec3 ww_highlightRole(int cls) {
            if (cls == \(cls(.frameQuiet))) {
                return \(steel);
            }
            if (cls == \(cls(.frameBurning))) {
                return vc_glassTint(\(steel), \(red), u_markLook.z);
            }
            return \(lit(WeaveShading.pearl));
        }
        // The raised cap of a capped class.
        float ww_raisedCap(int cls) {
            return cls == \(cls(.ringLit)) || cls == \(cls(.frameBurning)) ? \(raised(WeaveShading.cap))
                : \(raised(WeaveShading.metalCap));
        }

        """
    }()

    /// The role and the raised cap of the source classes: `ww_highlightRole(int cls)`, `ww_raisedCap(int cls)`.
    /// Cost: O(source length). Deterministic.
    private static let sourceHighlightRoles: String = {
        let steel: String = lit(WeaveShading.steel)
        let frosted: String = lit(WeaveShading.frosted)
        return """
        // The role colour a highlight adds to a source piece (twin WeaveShading.highlightRole).
        vec3 ww_highlightRole(int cls) {
            if (cls == \(cls(.handLocked))) {
                return \(steel);
            }
            if (cls == \(cls(.handTurn))) {
                return \(frosted);
            }
            vec3 h = vc_hueWheel(u_source.x, u_wheel.x, u_wheel.y, u_wheel.z, u_wheel.w);
            if (cls == \(cls(.oscillator))) {
                return h;
            }
            if (cls == \(cls(.bodyBlock))) {
                return vc_glassTint(\(steel), h, \(lit(WeaveShading.blockTint)));
            }
            return vc_glassTint(\(frosted), h, u_sourceLook.z);
        }
        // The raised cap of a capped class.
        float ww_raisedCap(int cls) {
            if (cls == \(cls(.bodyBall))) {
                return \(raised(WeaveShading.glassCap));
            }
            return cls == \(cls(.oscillator)) || cls == \(cls(.handTurn)) ? \(raised(WeaveShading.cap))
                : \(raised(WeaveShading.metalCap));
        }

        """
    }()

    /// The highlight block of a variant of `program` (after `functions(program:)`): the includes `vc/highlight.glsl`
    /// and `vc/saturate.glsl`, the uniforms of `HighlightUniforms`, the program's role and cap and
    /// `vec3 ww_highlighted(int cls, vec3 plain, float highlight)`, the highlight of `WeaveShading.colour` on the plain
    /// linear colour; empty for a program without a variant. Cost: O(source length). Deterministic.
    static func highlightFunctions(program: WeaveProgram) -> String {
        let roles: String
        switch program {
        case .marks: roles = marksHighlightRoles
        case .source: roles = sourceHighlightRoles
        case .ground, .shells, .nodes, .backdrop: return ""
        }
        return """
        #include "vc/highlight.glsl"
        #include "vc/saturate.glsl"
        uniform float \(HighlightUniforms.strength);
        uniform float \(HighlightUniforms.code);
        uniform float \(HighlightUniforms.codeHigh);

        """ + roles + """
        // The plain colour of class cls lit with strength highlight; 0 keeps it.
        vec3 ww_highlighted(int cls, vec3 plain, float highlight) {
            if (!(highlight > 0.0)) {
                return plain;
            }
            vec3 role = ww_highlightRole(cls);
            vec3 added = plain + role * min(highlight, 1.0);
            if (cls == \(cls(.ringBlaze))) {
                return vc_saturatedIfWhite(added, role);
            }
            return vc_capLuminance(added, ww_raisedCap(cls));
        }

        """
    }

    /// The varyings, the output and the `main` of the variants: decodes the class and gain as `partMain` does, takes
    /// the covered strength of the fragment's code and writes the highlighted colour, opaque. Cost: O(source length).
    static let highlightMain: String = {
        let scale: Int = WeavePartCodes.scale
        return """
        in vec3 v_normal;
        in vec3 v_toViewer;
        in vec2 v_uv;
        in vec3 v_world;
        out vec4 color;
        void main() {
            #if WW_PROGRAM == \(WeaveProgram.marks.rawValue)
            int code = ww_cell(v_world);
            int cls = ww_markClass(ww_mark(code));
            float gain = 1.0;
            #else
            int code = vc_vertexCode(v_uv.x, \(scale));
            int cls = ww_sourceClass(code);
            float gain = cls == \(cls(.oscillator)) ? ww_chaseGain(ww_theta(v_world)) : 1.0;
            #endif
            float covered = vc_highlightCoveredRange(\(HighlightUniforms.strength), \(HighlightUniforms.code),
                \(HighlightUniforms.codeHigh), code);
            vec3 plain = ww_colour(cls, v_normal, v_toViewer, 0.0, gain);
            color = vec4(ww_encode(ww_highlighted(cls, plain, covered)), 1.0);
        }

        """
    }()

    /// The start of variant `classIndex`'s fragment without varyings and `main` (a parity test appends its own, as with
    /// `prelude(program:)`): `WW_PROGRAM` of its base, `WW_HIGHLIGHT`, `header`, the base's functions and the highlight
    /// block; empty for a class that is no variant. Cost: O(source length). Deterministic.
    static func highlightPrelude(classIndex: Int) -> String {
        guard let base = highlightBase(of: classIndex) else { return "" }
        return "#define WW_PROGRAM \(base.rawValue)\n#define WW_HIGHLIGHT\n" + header + functions(program: base)
            + highlightFunctions(program: base)
    }

    /// The backdrop's gradient uniforms (after `header`): `u_inner`, `u_outer`, `u_radial`.
    static let backdropDeclarations: String = """
    uniform vec3 u_inner;
    uniform vec3 u_outer;
    uniform vec2 u_radial;

    """

    /// The sRGB-encoded backdrop at distance `q` (a GLSL float expression): the palette's gradient, fitted and encoded
    /// (`WeaveShading.backdrop(q:palette:look:)` through the fit). Needs `header` and `backdropDeclarations`.
    /// Cost: O(1). Deterministic.
    static func backdropColour(q: String) -> String {
        "vc_srgbEncode(vc_fitLuminance(vc_radialGradient(\(q), u_inner, u_outer, u_radial.x, u_radial.y)))"
    }

    /// The start of `program`'s fragment without varyings and `main`: the `#define WW_PROGRAM` line, `header` and the
    /// program's functions (the gradient uniforms for the backdrop). A parity test's own fragment starts with it and is
    /// expanded with `expanded(_:named:)`. Cost: O(source length). Deterministic.
    static func prelude(program: WeaveProgram) -> String {
        let own: String = program == .backdrop ? backdropDeclarations : functions(program: program)
        return "#define WW_PROGRAM \(program.rawValue)\n" + header + own
    }

    /// The fragment source of `program` (unexpanded): `prelude` and `partMain`, or for the backdrop the shared
    /// `RadialBackdropFrame` fragment that writes `vec4(backdropColour(q), 1)`. Cost: O(source length). Deterministic.
    static func fragment(program: WeaveProgram) -> String {
        guard program == .backdrop else { return prelude(program: program) + partMain }
        return RadialBackdropFrame.fragmentSource(prefix: prelude(program: program), colour: backdropColour(q: "q"))
    }

    /// The fragment source of class `classIndex` (unexpanded): `fragment(program:)` for 0 … 5, `highlightPrelude` and
    /// `highlightMain` for the variants 6 and 7, empty for any other. Cost: O(source length). Deterministic.
    static func fragment(classIndex: Int) -> String {
        if let program = WeaveProgram(rawValue: classIndex) { return fragment(program: program) }
        guard highlightBase(of: classIndex) != nil else { return "" }
        return highlightPrelude(classIndex: classIndex) + highlightMain
    }

    /// The shader-library name of `program`'s fragment, "wavefront-weaver-<program>.frag" (diagnostics only).
    /// Cost: O(1).
    static func fragmentName(program: WeaveProgram) -> String {
        "wavefront-weaver-\(program).frag"
    }

    /// The shader-library name of class `classIndex`'s fragment: `fragmentName(program:)` for 0 … 5,
    /// "wavefront-weaver-<base>-highlight.frag" for the variants 6 and 7, else `unknownFragmentName`. Cost: O(1).
    static func fragmentName(classIndex: Int) -> String {
        if let base = highlightBase(of: classIndex) { return "wavefront-weaver-\(base)-highlight.frag" }
        guard let program = WeaveProgram(rawValue: classIndex) else { return unknownFragmentName }
        return fragmentName(program: program)
    }

    /// The shader-library name of the shared part vertex stage (diagnostics only).
    static let vertexName: String = "wavefront-weaver-lit.vert"
    /// The shader-library name of the backdrop vertex stage (diagnostics only).
    static let backdropVertexName: String = "wavefront-weaver-backdrop.vert"
    /// The shader-library name of an unknown program class's fragment (diagnostics only).
    static let unknownFragmentName: String = "wavefront-weaver-unknown.frag"

    /// The backdrop quad in normalised device coordinates: the shared `Mesh.screenQuad`. Cost: O(1). Deterministic.
    static let backdropMesh: Mesh = Mesh.screenQuad

    /// `source` with its `#include "vc/…"` lines resolved against `ShaderBundle.visualCoreIncludes` (the parity tests'
    /// own programs). The expanded text has no includes left, so a second expansion is a no-op.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expanded(_ source: String, named name: String) throws -> String {
        try LitProgramSource.expandIncludes(source, named: name)
    }

    /// The six programs and the two highlight variants, expanded once by the shared `LitProgramSource.table`. A program
    /// is compiled only when a part of its class is first drawn. Cost: one expansion per program, once per process.
    /// Deterministic.
    static let table: [Int: LitProgramSource] = LitProgramSource.table(
        programs: partPrograms + highlightPrograms, vertex: vertex, vertexName: vertexName,
        fragment: { (program: Int) -> String in fragment(classIndex: program) },
        fragmentName: { (program: Int) -> String in fragmentName(classIndex: program) },
        backdrop: LitBackdropProgram(program: backdropProgram, vertex: backdropVertex, vertexName: backdropVertexName,
                                     fragment: fragment(program: .backdrop),
                                     fragmentName: fragmentName(program: .backdrop)))

    /// The program of class `classIndex` for `LitPartDrawing`. When an expansion failed the unexpanded fragment is
    /// returned, so the renderer build throws and the drawing falls back; an index outside 0 … 7 gives the shared
    /// `#error` fragment naming "Wavefront Weaver" (both fail closed). Never throws. Cost: O(1) after the first use.
    /// Deterministic.
    static func programSource(classIndex: Int) -> LitProgramSource {
        LitProgramSource.lookup(table, classIndex: classIndex, game: "Wavefront Weaver", vertex: vertex,
                                vertexName: vertexName, fragmentName: fragmentName(classIndex: classIndex))
    }

    // MARK: Uniform values (pure; products formed in Double, each value rounded once)

    /// `value` with every component rounded to Float; a non-finite component becomes 0. Cost: O(1). Deterministic.
    private static func rounded(_ value: SIMD4<Double>) -> SIMD4<Float> {
        var result: SIMD4<Float> = .zero
        for index in 0..<4 {
            let component: Float = Float(value[index])
            result[index] = component.isFinite ? component : 0
        }
        return result
    }

    /// `u_lattice`: (sizeX, sizeY, sizeZ, source count). Cost: O(1). Deterministic.
    static func lattice(_ states: WeaveStateUniforms) -> SIMD4<Float> {
        rounded(states.lattice)
    }

    /// `u_markLook`: (ringCore, ringDim, warnTint, woven 0/1). Cost: O(1). Deterministic.
    static func markLook(_ look: WeaveLook, woven: Bool) -> SIMD4<Float> {
        rounded(SIMD4<Double>(look.ringCore, look.ringDim, look.warnTint, woven ? 1 : 0))
    }

    /// `u_source` of source `index`: (hue step, phase, anchored, locked); zeros for a source the states do not hold.
    /// Cost: O(1). Deterministic.
    static func source(_ states: WeaveStateUniforms, index: Int) -> SIMD4<Float> {
        states.sources.indices.contains(index) ? rounded(states.sources[index]) : .zero
    }

    /// `u_centre` of source `index` (program 2): its world centre and the piece count, 3, or 0 for an uncoded part;
    /// the origin for a source the states do not hold. Cost: O(1). Deterministic.
    static func centre(_ states: WeaveStateUniforms, index: Int, uncoded: Bool) -> SIMD4<Float> {
        let point: SIMD3<Double> = states.centres.indices.contains(index) ? states.centres[index] : .zero
        return rounded(SIMD4<Double>(point.x, point.y, point.z, uncoded ? 0 : Double(sourcePieces)))
    }

    /// `u_sourceLook`: (oscCore, handCore, bodyTint, chaseAmplitude). Cost: O(1). Deterministic.
    static func sourceLook(_ look: WeaveLook) -> SIMD4<Float> {
        rounded(SIMD4<Double>(look.oscCore, look.handCore, look.bodyTint, look.chaseAmplitude))
    }

    /// `u_beat`: (reduced beat, beat period, shellRim, rhythmAmplitude). Cost: O(1). Deterministic.
    static func beat(_ look: WeaveLook, beat: Int) -> SIMD4<Float> {
        rounded(SIMD4<Double>(Double(reducedBeat(beat, look: look)), Double(look.beatPeriod), look.shellRim,
                              look.rhythmAmplitude))
    }

    /// `u_shell` of source `index`: (hue step, drawn radius count, reduced beat, beat period); the count is 0 for an
    /// uncoded part. Cost: O(1). Deterministic.
    static func shell(_ states: WeaveStateUniforms, index: Int, uncoded: Bool, look: WeaveLook,
                      beat: Int) -> SIMD4<Float> {
        let hue: Double = states.sources.indices.contains(index) ? states.sources[index].x : 0
        let count: Int = !uncoded && states.radii.indices.contains(index) ? states.radii[index] : 0
        return rounded(SIMD4<Double>(hue, Double(count), Double(reducedBeat(beat, look: look)),
                                     Double(look.beatPeriod)))
    }

    /// `u_shellLook`: (shellAlpha · shellOpacity, alphaFloor, shellHueShare, shellGlow). Cost: O(1). Deterministic.
    static func shellLook(_ look: WeaveLook, variety: WeaveVariety) -> SIMD4<Float> {
        rounded(SIMD4<Double>(look.crestOpacity(variety: variety), look.alphaFloor, look.shellHueShare,
                              look.shellGlow))
    }

    /// `u_shellWave`: (shellRim, pulseAmplitude, pulseLength · wavePace, 0). Cost: O(1). Deterministic.
    static func shellWave(_ look: WeaveLook, variety: WeaveVariety) -> SIMD4<Float> {
        rounded(SIMD4<Double>(look.shellRim, look.pulseAmplitude, look.pulseLength(variety: variety), 0))
    }

    /// `u_nodeLook`: (nodeCore · nodeGlow, ringDim, warnTint, 0). Cost: O(1). Deterministic.
    static func nodeLook(_ look: WeaveLook, variety: WeaveVariety) -> SIMD4<Float> {
        rounded(SIMD4<Double>(look.nodeLevel(variety: variety), look.ringDim, look.warnTint, 0))
    }

    /// The drawn beat: `beat` reduced into 0 … beatPeriod − 1 by the shared `TravellingWave.reducedBeat`.
    /// Cost: O(1). Deterministic.
    static func reducedBeat(_ beat: Int, look: WeaveLook) -> Int {
        TravellingWave.reducedBeat(beat, period: look.beatPeriod)
    }

    // MARK: Uniform upload (main actor: `ShaderProgram` is @MainActor)

    /// Writes every uniform but the camera of a part of `kind` and `index` into the bound `program` (call after
    /// `use()`): the light, the hue wheel, the look and state vectors, the cell arrays of `uploads`
    /// (`WeaveStateUniforms.uploads`) and the beat (0 under Reduce Motion, the caller's rule). `uncoded` writes the
    /// count of this draw as 0. A uniform that this program does not hold is skipped. A highlight variant takes the
    /// same values as its base; its highlight is written by `HighlightUniforms`. Cost: O(64).
    @MainActor
    static func setPart(_ program: ShaderProgram, kind: WavefrontPartKind, index: Int, states: WeaveStateUniforms,
                        uploads: [String: [Float]], look: WeaveLook, beat frame: Int, uncoded: Bool = false) {
        let variety: WeaveVariety = states.variety
        LitProgramUniforms.setLight(program, look.light)
        switch WeaveProgram(kind: kind) {
        case .ground:
            program.setIfPresent(Uniform.groundClass, Float(kind == .rocks ? 1 : 0))
        case .marks:
            program.setIfPresent(Uniform.lattice, lattice(states))
            program.setIfPresent(Uniform.marks, vec4Floats: uploads[Uniform.marks] ?? [])
            program.setIfPresent(Uniform.markLook, markLook(look, woven: states.woven))
        case .source:
            program.setIfPresent(Uniform.wheel, HueWheel.z12.uniforms)
            program.setIfPresent(Uniform.source, source(states, index: index))
            program.setIfPresent(Uniform.centre, centre(states, index: index, uncoded: uncoded))
            program.setIfPresent(Uniform.sourceLook, sourceLook(look))
            program.setIfPresent(Uniform.beat, beat(look, beat: frame))
        case .shells:
            program.setIfPresent(Uniform.wheel, HueWheel.z12.uniforms)
            program.setIfPresent(Uniform.lattice, lattice(states))
            program.setIfPresent(Uniform.field, vec4Floats: uploads[Uniform.field] ?? [])
            program.setIfPresent(Uniform.shell, shell(states, index: index, uncoded: uncoded, look: look, beat: frame))
            program.setIfPresent(Uniform.shellLook, shellLook(look, variety: variety))
            program.setIfPresent(Uniform.shellWave, shellWave(look, variety: variety))
        case .nodes:
            program.setIfPresent(Uniform.lattice, lattice(states))
            program.setIfPresent(Uniform.marks, vec4Floats: uploads[Uniform.marks] ?? [])
            program.setIfPresent(Uniform.nodeLook, nodeLook(look, variety: variety))
            program.setIfPresent(Uniform.beat, beat(look, beat: frame))
        case .backdrop:
            break
        }
    }

    /// Writes the backdrop program's uniforms: the palette's gradient (`WeaveLook.backdrop(_:)`), the centre and half
    /// the diagonal in pixels, through the shared `RadialBackdropFrame`. Cost: O(1).
    @MainActor
    static func setBackdrop(_ program: ShaderProgram, look: WeaveLook, palette: WeavePalette, centre: SIMD2<Float>,
                            halfDiagonal: Float) {
        RadialBackdropFrame.setGradient(program, look.backdrop(palette), inner: Uniform.backdropInner,
                                        outer: Uniform.backdropOuter, shape: Uniform.backdropShape)
        RadialBackdropFrame.setFrame(program, centre: centre, halfDiagonal: halfDiagonal)
    }
}
#endif
