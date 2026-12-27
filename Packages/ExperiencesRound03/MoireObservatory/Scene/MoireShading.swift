// MoireShading — feature R03-G22-05 T-R03G2205-006, 012, 016, 020, 024 (agent A) (FR-R03G2205-001 … 009; spec §Surface
// classes; contracts/look.md §The CPU twin and contracts/shaders.md §Vertex rules of
// specs/r03-g22-05-glsl-lighting-and-post-processing-v). The CPU twin of the Moire Observatory programs, built on the
// shared terms only: `LitShading` (base, specular, lamp, levelled, luminance cap, fit, encode), `GlassShading.tint`,
// `ClueReference.smoothstep`, `TravellingWave` and `RadialGradient`. The GLSL mirrors it term by term (parity 2/255
// per channel, placed vertices within 0.5 px) and reads its constants from here: one owner per value.
//
// The fringe is a picture of the lattices and never read back: no star, count or verdict comes from it. Sizes of the
// scene are read from the compiler, whose statics are internal, and given out for the writer of the GLSL in the other
// module. Of the sizes used here only the edge radii of the vertex rules, the inset of a flattened ball and half a cell
// are literals; none of these sizes is part of the look's encoding.
import Foundation
import MoireObservatoryCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The shaded classes in the order of the spec's table; the backdrop has its own function.
///
/// Range: 24 cases, 0 … 23; the raw values number the parity grids. Cost: O(1). Deterministic.
public enum MoireSurface: Int, Sendable, CaseIterable {
    /// Board, console and frame; marks and field; bar, ball and tag; the console's shapes; the stars; the tally; the
    /// verdict. `consoleGlyph` is a needle or a dial's glyph.
    case sky = 0, console, frame, ring, redMark, post, bar, ball, tag, consoleGlyph, raised, sector, lockBall,
         lockCube, mast, star, stray, fault, freePip, usedPip, diamond, rod, hoop, redHoop
}

/// The view of one frame as the vertex stage sees it: a camera and the size in pixels.
///
/// Range: a size or focal length below 1 or not finite counts as 1. Cost: one clip matrix to make. Deterministic.
public struct MoireView: Sendable, Equatable {
    /// The camera of the frame.
    public let camera: OrbitCamera
    /// The width in pixels, ≥ 1.
    public let width: Int
    /// The height in pixels, ≥ 1.
    public let height: Int
    /// projection · view for the size: `u_mvp` of a world-space part.
    let clip: Mat4

    /// The view of `camera` at `width` × `height` pixels. Range: any size (below 1 counts as 1). Cost: one clip matrix.
    /// Deterministic.
    public init(camera: OrbitCamera, width: Int, height: Int) {
        self.camera = camera
        self.width = max(width, 1)
        self.height = max(height, 1)
        self.clip = camera.viewProjection(aspect: Double(max(width, 1)) / Double(max(height, 1)))
    }

    /// The authored view of `snapshot` for the aspect of the size: `SphereFraming.authoredCamera(centre:radius:
    /// aspect:)` of its bounds. Range: any snapshot and size. Cost: one clip matrix. Deterministic.
    public init(snapshot: MoireSceneSnapshot, width: Int, height: Int) {
        let aspect: Double = Double(max(width, 1)) / Double(max(height, 1))
        self.init(camera: SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius,
                                                       aspect: aspect), width: width, height: height)
    }

    /// The focal length in pixels: height ÷ 2 ÷ tan(fovY ÷ 2). Range: ≥ 1. Cost: one tangent. Deterministic.
    public var focal: Double {
        let length: Double = Double(height) / 2 / tan(camera.fovY / 2)
        return length.isFinite ? max(length, 1) : 1
    }

    /// The shorter side in pixels. Range: ≥ 1. Cost: O(1). Deterministic.
    public var shortSide: Double { Double(min(width, height)) }

    /// The world units of one pixel at `position`, facing the eye: clip w ÷ `focal`. Range: > 0 in front of the eye.
    /// Cost: O(1). Deterministic.
    public func pixel(at position: Vec3) -> Double {
        (clip * Vec4(position, 1)).w / focal
    }

    /// The world units of one pixel across the unit direction (`nx`, `ny`) of the plane z = `position`.z:
    /// `MoireLineRule.unitsPerPixel`. Range: > 0 in front of the eye. Cost: O(1). Deterministic.
    public func unitsPerPixel(at position: Vec3, nx: Double, ny: Double) -> Double {
        MoireLineRule.unitsPerPixel(clip: clip, halfWidth: Double(width) / 2, halfHeight: Double(height) / 2,
                                    position: position, nx: nx, ny: ny)
    }
}

/// The scalars of one shaded point; every field has the neutral default named with it, and a class reads only its own.
///
/// Range: unchecked. Cost: O(1). Deterministic.
public struct MoireShadeInputs: Sendable, Equatable {
    /// `LitShading.base`, linear RGB; 0.
    public var base: SIMD3<Double> = .zero
    /// `LitShading.specular` on every channel; 0.
    public var specular: SIMD3<Double> = .zero
    /// The linear colour of the part's layer; 1.
    public var colour: SIMD3<Double> = SIMD3<Double>(repeating: 1)
    /// The linear colour of layer 0, for the stray; 1.
    public var firstColour: SIMD3<Double> = SIMD3<Double>(repeating: 1)
    /// The linear star light; 1.
    public var starLight: SIMD3<Double> = SIMD3<Double>(repeating: 1)
    /// The luminance of the fringe, weight · fringeLevel · fringeGlow; 0.
    public var fringe: Double = 0
    /// The share c ÷ n of the layers that light a field post, 0 … 1; 0.
    public var postShare: Double = 0
    /// The shine along a bar, `MoireShading.shine`; 1.
    public var shine: Double = 1
    /// The breath of a star, `MoireShading.breath`; 1.
    public var breath: Double = 1
    /// The share of a coming or going star or verdict, 0 … 1; 1.
    public var share: Double = 1

    /// The neutral inputs. Range: the defaults. Cost: O(1). Deterministic.
    public init() {}

    /// The neutral inputs with `base` and `specular` of a normal and a direction to the viewer under `light`.
    ///
    /// Range: vectors of any length; a zero normal takes the shared guard. Cost: O(1). Deterministic.
    public init(normal: SIMD3<Double>, toViewer: SIMD3<Double>, light: LitLight) {
        base = LitShading.base(normal: normal, toViewer: toViewer, light: light)
        specular = SIMD3<Double>(repeating: LitShading.specular(normal: normal, toViewer: toViewer, light: light))
    }
}

/// The CPU twin of the Moire Observatory GLSL, term by term in Double, and the one owner of the look's constants.
///
/// Range: any finite inputs. Cost: O(1) per call unless named. Deterministic: pure functions.
public enum MoireShading {
    // MARK: Encoded constants

    /// Linear frosted glass: field posts, masts, pips, the round hoop and the white of two tints.
    public static let frosted: SIMD3<Double> = SIMD3<Double>(0.90, 0.92, 0.95)
    /// Linear steel: low dial sectors and the lock cube.
    public static let steel: SIMD3<Double> = SIMD3<Double>(0.78, 0.80, 0.85)
    /// Linear slate: the boards and the foot.
    public static let slate: SIMD3<Double> = SIMD3<Double>(0.10, 0.11, 0.13)
    /// Linear warning red: forbidden marks and stars, the four-cornered hoop and the diamond, nothing else.
    public static let red: SIMD3<Double> = SIMD3<Double>(1.0, 0.20, 0.15)
    /// Linear brass: posts and rails of the frame.
    public static let brass: SIMD3<Double> = SIMD3<Double>(0.72, 0.58, 0.36)
    /// The albedo of every lamp but the boards and the lock cube, 0.30.
    public static let lampAlbedo: Double = 0.30
    /// The albedo of the lock cube, 0.40.
    public static let lockAlbedo: Double = 0.40
    /// The core of a target's ring, 0.10.
    public static let ringCore: Double = 0.10
    /// The core of a forbidden point's frame, 0.50.
    public static let redCore: Double = 0.50
    /// The core of tags, needles and dial glyphs, 0.50.
    public static let glyphCore: Double = 0.50
    /// The core of a raised sector, 0.10.
    public static let raisedCore: Double = 0.10
    /// The share of the layer's colour in a raised sector, 0.35.
    public static let raisedTint: Double = 0.35
    /// The core of a free layer's lock ball, 0.50.
    public static let lockBallCore: Double = 0.50
    /// The core of a locked layer's cube, 0.03.
    public static let lockCubeCore: Double = 0.03
    /// The core of a mast, 0.20.
    public static let mastCore: Double = 0.20
    /// The share of layer 0's colour in a stray, 0.20.
    public static let strayTint: Double = 0.20
    /// The core of a forbidden star, 0.90.
    public static let faultCore: Double = 0.90
    /// The core of a free pip, 0.10.
    public static let freeCore: Double = 0.10
    /// The core of a used pip and of the diamond, 0.30.
    public static let usedCore: Double = 0.30
    /// The core of both hoops, 0.50.
    public static let hoopCore: Double = 0.50
    /// The largest width in world units to which a mark's band is widened, 0.16.
    public static let ringLimit: Double = 0.16
    /// The largest radius in world units to which a ball is widened, 0.15.
    public static let ballLimit: Double = 0.15
    /// The least radius of a ball in pixels, 0.90.
    public static let ballPixels: Double = 0.90
    /// The factor of the size rule for a ball or cube cap, 0.75.
    public static let capSmall: Double = 0.75
    /// The length of the shimmer in longer sides of the sky, 0.50.
    public static let shimmerLength: Double = 0.50
    /// The share of a star or verdict below which it is not drawn, 0.02.
    public static let leastShare: Double = 0.02
    /// The glow threshold of tiers 0 … 2, 0.55.
    public static let glowThreshold: Double = 0.55

    /// The 5 colours and 22 numbers of the constants line in encoding order, for `LookEncoding.constantsLine`: 38
    /// values with its first word. Range: one list. Cost: O(1). Deterministic.
    public static var constants: [LookConstant] {
        let colours: [SIMD3<Double>] = [frosted, steel, slate, red, brass]
        let first: [Double] = [lampAlbedo, lockAlbedo, ringCore, redCore, glyphCore, raisedCore, raisedTint,
                               lockBallCore, lockCubeCore, mastCore, strayTint]
        let second: [Double] = [faultCore, freeCore, usedCore, hoopCore, ringLimit, ballLimit, ballPixels, capSmall,
                                shimmerLength, leastShare, glowThreshold]
        return colours.map { LookConstant.color($0) } + (first + second).map { LookConstant.scalar($0) }
    }

    // MARK: Sizes of the scene (not encoded)

    /// The outer radius of a compiled star cap, 0.26.
    public static let starOuter: Double = MoireObservatorySceneCompiler.starOuter
    /// The radius of a compiled ball cap and half the edge of a cube cap, 0.13.
    public static let ballCapRadius: Double = MoireObservatorySceneCompiler.capRadius
    /// The inner radius of a dial ring in pitches, 0.24.
    public static let dialInner: Double = MoireObservatorySceneCompiler.dialInner
    /// The outer radius of a dial ring in pitches, 0.40.
    public static let dialOuter: Double = MoireObservatorySceneCompiler.dialOuter
    /// The inner radius of both marks, 0.30.
    public static let markInner: Double = MoireObservatorySceneCompiler.markInner
    /// The outer radius of a target's ring, 0.38.
    public static let ringOuter: Double = MoireObservatorySceneCompiler.ringOuter
    /// The corner reach of a forbidden point's frame, 0.40.
    public static let squareOuter: Double = MoireObservatorySceneCompiler.squareOuter
    /// The width of a compiled bar, 0.09.
    public static let barWidth: Double = MoireObservatorySceneCompiler.barWidth
    /// The depth of a bar, 0.04.
    public static let barDepth: Double = MoireObservatorySceneCompiler.barDepth
    /// The radius of a compiled ball on a lit point, 0.07.
    public static let ballRadius: Double = MoireObservatorySceneCompiler.ballRadius
    /// The radius of a compiled mast, 0.035.
    public static let mastRadius: Double = MoireObservatorySceneCompiler.mastRadius
    /// The z of layer 0, 0.28.
    public static let planeBase: Double = MoireObservatorySceneCompiler.planeBase
    /// The z step from one layer to the next, 0.16.
    public static let planeStep: Double = MoireObservatorySceneCompiler.planeStep
    /// The radius that parts the inner from the outer vertices of a ring, 0.34.
    public static let ringEdge: Double = (markInner + ringOuter) / 2
    /// The radius that parts the inner from the outer vertices of a four-cornered frame, 0.306.
    public static let squareEdge: Double = 1.02 * markInner
    /// The radius that parts the inner from the outer vertices of a dial sector in pitches, 0.32.
    public static let toothEdge: Double = (dialInner + dialOuter) / 2
    /// The least reach of a flattened ball's outline in ball radii, 0.84: its vertices are placed 1 ÷ 0.84 farther out.
    public static let ballInset: Double = 0.84
    /// Half a cell of the sky, 0.5: how far the fringe reaches past the outermost sky points.
    public static let halfCell: Double = 0.5

    // MARK: Fringe

    /// Per layer a, b, o, p of `setting`: the layer's normal, offset and period.
    ///
    /// Range: exactly four rows, (0, 0, 0, 1) past the layer count and for a layer without a normal. Cost: O(layers).
    /// Deterministic.
    public static func phases(level: MoireObservatoryLevel, setting: MoireSetting) -> [SIMD4<Double>] {
        (0..<MoireObservatoryLevel.maxLayers).map { phase(level: level, setting: setting, layer: $0) }
    }

    /// One row of `phases`. Range: any layer; (0, 0, 0, 1) for one that the level or the setting lacks. Cost: O(1).
    static func phase(level: MoireObservatoryLevel, setting: MoireSetting, layer: Int) -> SIMD4<Double> {
        guard layer >= 0, layer < level.periods.count, layer < setting.rotations.count,
              layer < setting.offsets.count, level.periods[layer] >= 1,
              MoireObservatorySky.normals.indices.contains(setting.rotations[layer]) else {
            return SIMD4<Double>(0, 0, 0, 1)
        }
        let normal: (a: Int, b: Int) = MoireObservatorySky.normals[setting.rotations[layer]]
        return SIMD4<Double>(Double(normal.a), Double(normal.b), Double(setting.offsets[layer]),
                             Double(level.periods[layer]))
    }

    /// F(x, y) = Π (0.5 + 0.5 cos(2π fract((a x + b y + o) ÷ p))) over the layers of `setting`, (x, y) in sky points.
    ///
    /// Range: 0 … 1; exactly 1 at a point that every layer lights. Cost: one cosine per layer. Deterministic.
    public static func product(level: MoireObservatoryLevel, setting: MoireSetting, x: Double, y: Double) -> Double {
        var result: Double = 1
        for layer in 0..<level.periods.count {
            let row: SIMD4<Double> = phase(level: level, setting: setting, layer: layer)
            let turns: Double = (row.x * x + row.y * y + row.z) / row.w
            result *= 0.5 + 0.5 * cos(2 * Double.pi * (turns - turns.rounded(.down)))
        }
        return result
    }

    /// The fringe weight at (x, y) in sky points: veil · F(x, y) + (1 − veil) · F(q)^power · W(|(x, y) − q|), q the
    /// nearest whole point and W = 1 − smoothstep(windowInner, windowOuter).
    ///
    /// Range: 0 … 1; 0 for x outside −0.5 … W − 0.5 or y outside −0.5 … H − 0.5, so no pool lies off the sky. Cost: at
    /// most two products. Deterministic.
    public static func fringe(level: MoireObservatoryLevel, setting: MoireSetting, x: Double, y: Double,
                              look: MoireLook) -> Double {
        guard x >= -halfCell, x <= Double(level.width) - halfCell, y >= -halfCell,
              y <= Double(level.height) - halfCell else { return 0 }
        let qx: Double = nearest(x)
        let qy: Double = nearest(y)
        let distance: Double = ((x - qx) * (x - qx) + (y - qy) * (y - qy)).squareRoot()
        let window: Double = 1 - ClueReference.smoothstep(look.windowInner, look.windowOuter, distance)
        var clue: Double = 0
        if window > 0 {
            clue = pow(product(level: level, setting: setting, x: qx, y: qy), Double(look.fringePower)) * window
        }
        return look.fringeVeil * product(level: level, setting: setting, x: x, y: y) + (1 - look.fringeVeil) * clue
    }

    /// floor(v + 0.5), the rounding of the GLSL. Cost: O(1). Deterministic.
    private static func nearest(_ v: Double) -> Double { (v + 0.5).rounded(.down) }

    // MARK: Beat

    /// The breath of the stars: `TravellingWave.gain`(1, 0, 1, rhythmAmplitude, 0, beat, period).
    ///
    /// Range: 1 ± rhythmAmplitude; 1 at beat 0 or for a period below 1. Cost: O(1). Deterministic.
    public static func breath(look: MoireLook, beat: Int, period: Int) -> Double {
        TravellingWave.gain(core: 1, wave: 0, length: 1, rhythm: look.rhythmAmplitude, position: 0, beat: beat,
                            period: period)
    }

    /// The shine along a bar at `place`, the way along it in longer sides of the sky: `TravellingWave.gain`(1 ÷ (1 +
    /// w), w, shimmerLength, 0, place, beat, period) with w = shimmerAmplitude · shimmer.
    ///
    /// Range: (1 − w) ÷ (1 + w) … 1, so it only dims. Cost: O(1). Deterministic.
    public static func shine(look: MoireLook, variety: MoireVariety, place: Double, beat: Int,
                             period: Int) -> Double {
        let wave: Double = look.shimmerAmplitude * variety.shimmer
        return TravellingWave.gain(core: 1 / (1 + wave), wave: wave, length: shimmerLength, rhythm: 0, position: place,
                                   beat: beat, period: period)
    }

    // MARK: Colour

    /// The class of a vertex of a part from its `code`; an uncoded part has the dim class of the contract's last
    /// column. Range: any code; one that the part does not use counts as its dim class. Cost: O(1). Deterministic.
    public static func surface(code: Int, state: MoirePartState) -> MoireSurface {
        switch state.kind {
        case .board: return state.coded && code == 0 ? .sky : .console
        case .frame: return .frame
        case .marks: return state.coded && code == 1 ? .redMark : .ring
        case .field: return .post
        case .grating:
            guard state.coded else { return .bar }
            return code == 1 ? .ball : (code == 2 ? .tag : .bar)
        case .dial:
            guard state.coded else { return .sector }
            switch code {
            case MoirePartCodes.needleCode, MoirePartCodes.glyphCode: return .consoleGlyph
            case MoirePartCodes.lockCode: return state.locked ? .lockCube : .lockBall
            default: return code == state.raisedRotation || code == state.raisedOffset ? .raised : .sector
            }
        case .stars:
            guard state.coded else { return .mast }
            switch code % MoirePartCodes.changingCode {
            case 1: return .star
            case 2: return .stray
            case 3: return .fault
            default: return .mast
            }
        case .tally:
            guard state.coded else { return .freePip }
            return code == 1 ? .usedPip : (code == 2 ? .diamond : .freePip)
        case .verdict:
            switch state.verdict {
            case .rods: return .rod
            case .squareHoop: return .redHoop
            case .none, .roundHoop: return .hoop
            }
        }
    }

    /// The linear colour of a class before fit and encode: one row of the spec's surface table. During a change a class
    /// with a set level (star, stray, rod) takes its level times the share, a capped one (mast, forbidden star, hoops)
    /// its cap times the share.
    ///
    /// Range: channels ≥ 0, a capped class at or below its cap. Cost: O(1). Deterministic.
    public static func colour(_ surface: MoireSurface, inputs: MoireShadeInputs, look: MoireLook,
                              levels: MoireLevels) -> SIMD3<Double> {
        func lamp(_ colour: SIMD3<Double>, _ core: Double, cap: Double,
                  albedo: Double = lampAlbedo) -> SIMD3<Double> {
            LitShading.capLuminance(LitShading.lamp(colour: colour, albedo: albedo, base: inputs.base,
                                                    specular: inputs.specular, core: core), cap: cap)
        }
        let share: Double = inputs.share
        switch surface {
        case .sky:
            let own: SIMD3<Double> = lamp(slate, 0, cap: levels.boardCap, albedo: look.boardAlbedo)
            guard inputs.fringe > 0 else { return own }
            return LitShading.capLuminance(own + LitShading.levelled(inputs.starLight, luminance: inputs.fringe),
                                           cap: levels.skyCap)
        case .console: return lamp(slate, 0, cap: levels.boardCap, albedo: look.boardAlbedo)
        case .frame: return lamp(brass, 0, cap: levels.frameCap)
        case .ring: return lamp(inputs.starLight, ringCore, cap: levels.skyCap)
        case .redMark: return lamp(red, redCore, cap: levels.skyCap)
        case .post:
            let rise: Double = (levels.postCap - levels.boardCap) * (inputs.postShare * inputs.postShare)
            return lamp(frosted, 0, cap: levels.boardCap + rise)
        case .bar: return LitShading.levelled(inputs.colour, luminance: levels.barLevel * inputs.shine)
        case .ball: return LitShading.levelled(inputs.colour, luminance: levels.ballLevel)
        case .tag: return lamp(inputs.colour, glyphCore, cap: levels.skyCap)
        case .consoleGlyph: return lamp(inputs.colour, glyphCore, cap: levels.consoleCap)
        case .raised:
            return lamp(GlassShading.tint(white: frosted, colour: inputs.colour, share: raisedTint), raisedCore,
                        cap: levels.consoleCap)
        case .sector: return lamp(steel, 0, cap: levels.sectorLow)
        case .lockBall: return lamp(frosted, lockBallCore, cap: levels.consoleCap)
        case .lockCube: return lamp(steel, lockCubeCore, cap: levels.consoleCap, albedo: lockAlbedo)
        case .mast: return lamp(frosted, mastCore, cap: levels.mastCap * share)
        case .star: return LitShading.levelled(inputs.starLight, luminance: levels.starLevel * inputs.breath * share)
        case .stray:
            return LitShading.levelled(GlassShading.tint(white: frosted, colour: inputs.firstColour, share: strayTint),
                                       luminance: levels.strayLevel * share)
        case .fault: return lamp(red, faultCore, cap: levels.faultCap * share)
        case .freePip: return lamp(frosted, freeCore, cap: levels.sectorLow)
        case .usedPip: return lamp(frosted, usedCore, cap: levels.consoleCap)
        case .diamond: return lamp(red, usedCore, cap: levels.consoleCap)
        case .rod: return LitShading.levelled(inputs.starLight, luminance: levels.rodLevel * share)
        case .hoop: return lamp(frosted, hoopCore, cap: levels.skyCap * share)
        case .redHoop: return lamp(red, hoopCore, cap: levels.skyCap * share)
        }
    }

    /// The shared fit and sRGB encode of a linear colour. Range: channels 0 … 1. Cost: O(1). Deterministic.
    public static func encoded(_ linear: SIMD3<Double>) -> SIMD3<Double> {
        LitShading.encode(LitShading.fitted(linear))
    }

    /// The linear backdrop at `q`, the distance from its centre in half diagonals: `RadialGradient.color(at:)`; black
    /// with increased contrast. Range: channels 0 … 0.05, any `q`. Cost: O(1). Deterministic.
    public static func backdropColour(q: Double, look: MoireLook, palette: MoirePalette,
                                      increasedContrast: Bool) -> SIMD3<Double> {
        look.backdrop(palette, increasedContrast: increasedContrast).color(at: q)
    }

    // MARK: Vertex rules

    /// The drawn circumradius of a cap: max(compiled, f · min(capLimit, capShare · short side · units per pixel)), f 1
    /// for a star and 0.75 for a ball or cube, whose compiled radii are 0.26, 0.13 and 0.13 √2.
    ///
    /// Range: at least the compiled radius, at most `capLimit` for a star; 0 for a class that is no cap. Cost: O(1).
    /// Deterministic.
    public static func capRadius(_ surface: MoireSurface, unitsPerPixel: Double, shortSide: Double,
                                 look: MoireLook) -> Double {
        let compiled: Double
        switch surface {
        case .star: compiled = starOuter
        case .stray: compiled = ballCapRadius
        case .fault: compiled = ballCapRadius * 2.0.squareRoot()
        default: return 0
        }
        guard unitsPerPixel > 0 else { return compiled }
        let factor: Double = surface == .star ? 1 : capSmall
        return max(compiled, factor * min(look.capLimit, look.capShare * shortSide * unitsPerPixel))
    }

    /// The compiled vertex as `mo_vertex` places it: marks, masts, caps, bars and balls keep their least size, the
    /// chosen offset sector gets its tooth, a changing grating turns or slides, and changing stars and hoops take their
    /// share. An uncoded part and every other shape stay as compiled.
    ///
    /// Range: a vertex of the part of `state`. At rest every rule only widens. Cost: O(1). Deterministic.
    public static func moved(_ position: Vec3, code: Int, state: MoirePartState, view: MoireView,
                             look: MoireLook) -> Vec3 {
        switch state.kind {
        case .verdict:
            guard state.verdict == .roundHoop || state.verdict == .squareHoop else { return position }
            return scaled(position, x: state.verdictCentre.x, y: state.verdictCentre.y, by: state.share)
        case .marks where state.coded: return movedMark(position, code: code, state: state, view: view, look: look)
        case .dial where state.coded:
            let dx: Double = position.x - state.offsetCentre.x
            let dy: Double = position.y - state.offsetCentre.y
            guard code == state.raisedOffset,
                  (dx * dx + dy * dy).squareRoot() < toothEdge * state.pitch else { return position }
            return scaled(position, x: state.offsetCentre.x, y: state.offsetCentre.y, by: look.toothInner / dialInner)
        case .stars where state.coded: return movedStar(position, code: code, state: state, view: view, look: look)
        case .grating where state.coded:
            return placed(position, code: code, state: state, view: view, look: look).position
        default: return position
        }
    }

    /// The twin of `v_line`: for a bar (signed offset from its middle, 0, units per pixel, place along it), for a ball
    /// (x and y from its centre, units per pixel, place), place in longer sides of the sky.
    ///
    /// Range: (0, 0, 1, 0) for a tag, an uncoded grating and every other part. Cost: O(1). Deterministic.
    public static func lineValues(_ position: Vec3, code: Int, state: MoirePartState, view: MoireView,
                                  look: MoireLook) -> SIMD4<Double> {
        placed(position, code: code, state: state, view: view, look: look).line
    }

    /// The opacity of a bar, ball or tag at `line`: barAlpha · weight · fade · edge for a bar, the same without the
    /// fade for a ball, the tag's weight for a tag, and barAlpha · weight for an uncoded grating.
    ///
    /// Range: 0 … 1. Cost: O(1). Deterministic.
    public static func gratingOpacity(code: Int, line: SIMD4<Double>, state: MoirePartState,
                                      look: MoireLook) -> Double {
        let full: Double = look.barAlpha * state.weight
        guard state.coded else { return full }
        let g: Double = line.z
        switch code {
        case 2: return state.tagWeight
        case 1:
            let distance: Double = (line.x * line.x + line.y * line.y).squareRoot()
            return full * MoireLineRule.edge(width: 2 * ballDrawn(g), distance: distance, unitsPerPixel: g)
        default:
            let rule: MoireLineRule = look.lineRule
            let width: Double = rule.width(world: barWidth, unitsPerPixel: g)
            return full * rule.fade(world: barWidth, unitsPerPixel: g)
                * MoireLineRule.edge(width: width, distance: abs(line.x), unitsPerPixel: g)
        }
    }

    /// The drawn radius of a ball: max(0.07, min(0.15, 0.9 g)). Range: 0.07 … 0.15. Cost: O(1). Deterministic.
    static func ballDrawn(_ g: Double) -> Double {
        g > 0 ? max(ballRadius, min(ballLimit, ballPixels * g)) : ballRadius
    }

    /// `p` scaled about (x, y) in its plane. Cost: O(1). Deterministic.
    private static func scaled(_ p: Vec3, x: Double, y: Double, by factor: Double) -> Vec3 {
        Vec3(x + (p.x - x) * factor, y + (p.y - y) * factor, p.z)
    }

    /// The world place of the sky point nearest to `p`, as (x, y). Cost: O(1). Deterministic.
    private static func pointCentre(_ p: Vec3, _ state: MoirePartState) -> SIMD2<Double> {
        SIMD2<Double>(nearest(p.x + state.halfSize.x) - state.halfSize.x,
                      nearest(p.y + state.halfSize.y) - state.halfSize.y)
    }

    /// A mark whose band grows inward to at least `linePixels` pixels, at most 0.16 wide. The pixel is taken at the
    /// mark's centre on the board, z = 0. Cost: O(1). Deterministic.
    private static func movedMark(_ p: Vec3, code: Int, state: MoirePartState, view: MoireView,
                                  look: MoireLook) -> Vec3 {
        let centre: SIMD2<Double> = pointCentre(p, state)
        let outer: Double = code == 1 ? squareOuter : ringOuter
        let edge: Double = code == 1 ? squareEdge : ringEdge
        let dx: Double = p.x - centre.x
        let dy: Double = p.y - centre.y
        guard (dx * dx + dy * dy).squareRoot() < edge else { return p }
        let pixel: Double = view.pixel(at: Vec3(centre.x, centre.y, 0))
        let width: Double = max(outer - markInner, min(ringLimit, look.linePixels * pixel))
        return scaled(p, x: centre.x, y: centre.y, by: (outer - width) / markInner)
    }

    /// A mast or cap at its least size in the plane of the sky; the codes 4 … 7 times the share. The pixel is taken at
    /// the star's place in the vertex's own plane. Cost: O(1). Deterministic.
    private static func movedStar(_ p: Vec3, code: Int, state: MoirePartState, view: MoireView,
                                  look: MoireLook) -> Vec3 {
        let centre: SIMD2<Double> = pointCentre(p, state)
        let pixel: Double = view.pixel(at: Vec3(centre.x, centre.y, p.z))
        let shape: MoireSurface = surface(code: code, state: state)
        var factor: Double
        if shape == .mast {
            factor = max(1, look.linePixels * pixel / 2 / mastRadius)
        } else {
            factor = capRadius(shape, unitsPerPixel: pixel, shortSide: view.shortSide, look: look)
                / capRadius(shape, unitsPerPixel: 0, shortSide: 1, look: look)
        }
        if code >= MoirePartCodes.changingCode { factor *= state.share }
        return scaled(p, x: centre.x, y: centre.y, by: factor)
    }

    /// `v` turned by the angle with the given cosine and sine. Cost: O(1). Deterministic.
    private static func turned(_ v: SIMD2<Double>, cos c: Double, sin s: Double) -> SIMD2<Double> {
        SIMD2<Double>(v.x * c - v.y * s, v.x * s + v.y * c)
    }

    /// The place and the line values of a grating vertex (contracts/shaders.md §Vertex rules, steps 1 … 5); a tag, an
    /// uncoded grating and every other part keep their place. Range: a vertex of the part. Cost: O(1). Deterministic.
    private static func placed(_ p: Vec3, code: Int, state: MoirePartState, view: MoireView,
                               look: MoireLook) -> (position: Vec3, line: SIMD4<Double>) {
        guard state.kind == .grating, state.coded, code == 0 || code == 1 else {
            return (p, SIMD4<Double>(0, 0, 1, 0))
        }
        let n: SIMD2<Double> = state.normal
        let length: Double = (n.x * n.x + n.y * n.y).squareRoot()
        let m: SIMD2<Double> = n / length
        let flat: SIMD2<Double> = SIMD2<Double>(p.x, p.y)
        // 1. The bar's own middle line, or the ball's sky point.
        var side: Double = 0
        var c: SIMD2<Double>
        if code == 0 {
            let value: Double = n.x * (p.x + state.halfSize.x) + n.y * (p.y + state.halfSize.y)
            side = (value - nearest(value)) / length
            c = flat - side * m
        } else {
            c = pointCentre(p, state)
        }
        let place: Double = (c.y * m.x - c.x * m.y) / state.longerSide
        // 2. The motion of a change.
        let cosine: Double = cos(state.turn)
        let sine: Double = sin(state.turn)
        let centre: SIMD2<Double> = turned(c + state.slide * m, cos: cosine, sin: sine)
        let across: SIMD2<Double> = turned(m, cos: cosine, sin: sine)
        // 3. The pixel across the bar on its middle plane.
        let plane: Double = planeBase + planeStep * Double(state.index)
        let g: Double = view.unitsPerPixel(at: Vec3(centre.x, centre.y, plane), nx: across.x, ny: across.y)
        if code == 0 {
            // 4. Half the drawn width and half a pixel of soft edge to each side.
            let half: Double = (look.lineRule.width(world: barWidth, unitsPerPixel: g) + g) / 2
            let offset: Double = side < 0 ? -half : (side > 0 ? half : 0)
            let q: SIMD2<Double> = centre + offset * across
            return (Vec3(q.x, q.y, p.z), SIMD4<Double>(offset, 0, g, place))
        }
        // 5. A flat disc on the front plane of the bars whose outline holds the drawn radius and the soft edge.
        let reach: Double = (ballDrawn(g) + g / 2) / (ballRadius * ballInset)
        let offset: SIMD2<Double> = turned(flat - c, cos: cosine, sin: sine) * reach
        let q: SIMD2<Double> = centre + offset
        return (Vec3(q.x, q.y, plane + barDepth / 2), SIMD4<Double>(offset.x, offset.y, g, place))
    }
}
