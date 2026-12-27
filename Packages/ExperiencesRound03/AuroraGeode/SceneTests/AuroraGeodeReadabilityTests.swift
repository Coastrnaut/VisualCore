// AuroraGeodeReadabilityTests — feature R03-G23-05 T-R03G2305-012 and 019 (agent C) (FR-R03G2305-001 … 006;
// SC-R03G2305-002, 003, 006, 007; spec US1-1, US2-1, US2-4, edge cases, counterexample 1; contracts/look.md §Expected
// values; research D8, D9, D12). Host tests of the CPU twin `AuroraGeodeShading`: caps, caustic lines, glow ranges and
// red share of every class, and the contrast of every wanted badge of the 200 start and target scenes.
//
// The sight study: points on the top of a badge (height 0.14) are looked at from the eye: nine on the disc of band 0
// and the square of band 2 (centre and eight at 0.072), 64 of equal area on the triangle of band 1, whose inner radius
// of 0.06 is less than that ring (ruling R12). Every opaque piece but the bed, the badges and the ring is an exact occluder (ball, capsule, prism or hollow
// square; no raster, no bevels); a hidden point counts as 1 : 1. A point in sight has the contrast (L1 + 0.05) ÷ (L2 +
// 0.05) between the badge and the bed, both seen through the same curtains, composited far to near in encoded colour.
// The pieces stand where the scene compiler builds them and where `AuroraGeodeShading.moved` then puts them, so a mark
// that is not lifted or a frame that is not lowered fails here.
//
// Expected numbers are those of the g2305 model (`.autonomy/private/lead-scripts/g2305`: run_all.py and its modules) or
// of the spec, never the Swift output. The least values over a beat are the model's with the shimmer at each curtain's
// own lane position (band + 0.5) ÷ 3, as contracts/look.md fixes it: 3.4633 and 2.5021 in the authored view, 3.4675 and
// 2.5036 with the level camera. The study runs once per process, one job per level.
//
// Explicit types, plain loops, no random source, no clock, no rendering.
import AuroraGeodeCore
import Dispatch
import Foundation
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
@testable import AuroraGeodeScene

// MARK: - Exact solids

/// One opaque piece as an exact convex solid, or the hollow frame.
struct AuroraGeodeSightSolid: Sendable {
    /// What the piece is.
    enum Role: Int, Sendable, CaseIterable {
        case mark, frame, plate, other
    }

    /// The exact shape beside the bounding sphere.
    enum Shape: Sendable {
        /// The bounding sphere itself.
        case ball
        /// A capsule between two points.
        case capsule(Vec3, Vec3, Double)
        /// A convex outline (half-planes a x + c z ≤ d) between two heights.
        case prism([SIMD3<Double>], Double, Double)
        /// An outline less an inner outline between two heights.
        case hollow([SIMD3<Double>], [SIMD3<Double>], Double, Double)
    }

    /// The piece's role in the study.
    let role: Role
    /// The bounding sphere's centre.
    let centre: Vec3
    /// The bounding sphere's radius.
    let radius: Double
    /// The exact shape.
    let shape: Shape

    /// A ball.
    static func ball(_ role: Role, _ centre: Vec3, _ radius: Double) -> AuroraGeodeSightSolid {
        AuroraGeodeSightSolid(role: role, centre: centre, radius: radius, shape: .ball)
    }

    /// A capsule from `a` to `b`.
    static func capsule(_ role: Role, _ a: Vec3, _ b: Vec3, _ radius: Double) -> AuroraGeodeSightSolid {
        AuroraGeodeSightSolid(role: role, centre: (a + b) * 0.5, radius: (b - a).length / 2 + radius,
                              shape: .capsule(a, b, radius))
    }

    /// The prism over the convex outline `points` (x, z) between the heights `low` and `high`.
    static func prism(_ role: Role, _ points: [SIMD2<Double>], _ low: Double, _ high: Double)
        -> AuroraGeodeSightSolid {
        let bound: (centre: Vec3, radius: Double) = bounds(points, low, high)
        return AuroraGeodeSightSolid(role: role, centre: bound.centre, radius: bound.radius,
                                     shape: .prism(sides(points), low, high))
    }

    /// The square `outer` less the square `inner` between the heights `low` and `high`.
    static func hollow(_ role: Role, outer: [SIMD2<Double>], inner: [SIMD2<Double>], _ low: Double, _ high: Double)
        -> AuroraGeodeSightSolid {
        let bound: (centre: Vec3, radius: Double) = bounds(outer, low, high)
        return AuroraGeodeSightSolid(role: role, centre: bound.centre, radius: bound.radius,
                                     shape: .hollow(sides(outer), sides(inner), low, high))
    }

    /// A sphere around a prism, centred on its box.
    private static func bounds(_ points: [SIMD2<Double>], _ low: Double, _ high: Double)
        -> (centre: Vec3, radius: Double) {
        var least: SIMD2<Double> = points[0]
        var most: SIMD2<Double> = points[0]
        for point in points {
            least = SIMD2<Double>(min(least.x, point.x), min(least.y, point.y))
            most = SIMD2<Double>(max(most.x, point.x), max(most.y, point.y))
        }
        let centre: Vec3 = Vec3((least.x + most.x) / 2, (low + high) / 2, (least.y + most.y) / 2)
        var radius: Double = 0
        for point in points { radius = max(radius, (Vec3(point.x, low, point.y) - centre).length) }
        return (centre, radius + 1e-12)
    }

    /// The outward half-planes (a, c, d) of a convex outline of either orientation.
    private static func sides(_ points: [SIMD2<Double>]) -> [SIMD3<Double>] {
        var middle: SIMD2<Double> = .zero
        for point in points { middle += point / Double(points.count) }
        var result: [SIMD3<Double>] = []
        for index in points.indices {
            let from: SIMD2<Double> = points[index]
            let to: SIMD2<Double> = points[(index + 1) % points.count]
            var plane: SIMD3<Double> = SIMD3<Double>(to.y - from.y, from.x - to.x, 0)
            plane.z = plane.x * from.x + plane.y * from.y
            result.append(plane.x * middle.x + plane.y * middle.y > plane.z ? -plane : plane)
        }
        return result
    }

    /// The shares in and out of the segment `eye` + t · `way`, 0 ≤ t ≤ 1, inside the prism; nil when it misses.
    static func clip(_ eye: Vec3, _ way: Vec3, _ planes: [SIMD3<Double>], _ low: Double, _ high: Double)
        -> (enter: Double, leave: Double)? {
        var enter: Double = 0
        var leave: Double = 1
        for index in 0..<(planes.count + 2) {
            let slack: Double
            let rate: Double
            if index < planes.count {
                let plane: SIMD3<Double> = planes[index]
                slack = plane.z - plane.x * eye.x - plane.y * eye.z
                rate = plane.x * way.x + plane.y * way.z
            } else if index == planes.count {
                slack = high - eye.y
                rate = way.y
            } else {
                slack = eye.y - low
                rate = -way.y
            }
            if abs(rate) < 1e-15 {
                if slack < 0 { return nil }
            } else if rate > 0 {
                leave = min(leave, slack / rate)
            } else {
                enter = max(enter, slack / rate)
            }
            if enter >= leave { return nil }
        }
        return (enter, leave)
    }

    /// Whether the open segment from `eye` to `eye` + `way` meets the solid.
    func blocks(_ eye: Vec3, _ way: Vec3) -> Bool {
        let x: Double = centre.x - eye.x
        let y: Double = centre.y - eye.y
        let z: Double = centre.z - eye.z
        let square: Double = way.x * way.x + way.y * way.y + way.z * way.z
        let t: Double = min(max((x * way.x + y * way.y + z * way.z) / square, 0), 1)
        let u: Double = x - t * way.x
        let v: Double = y - t * way.y
        let w: Double = z - t * way.z
        guard u * u + v * v + w * w < radius * radius else { return false }
        switch shape {
        case .ball: return true
        case let .capsule(a, b, thick): return Self.gap(eye, way, a, b) < thick
        case let .prism(planes, low, high):
            guard let hit = Self.clip(eye, way, planes, low, high) else { return false }
            return hit.enter < 1 - 1e-9
        case let .hollow(outer, inner, low, high):
            guard let whole = Self.clip(eye, way, outer, low, high) else { return false }
            guard let hole = Self.clip(eye, way, inner, low, high) else { return true }
            return hole.enter > whole.enter + 1e-9 || hole.leave < whole.leave - 1e-9
        }
    }

    /// The least distance of the segment `eye` + t · `way` and the segment `a` … `b`.
    private static func gap(_ eye: Vec3, _ way: Vec3, _ a: Vec3, _ b: Vec3) -> Double {
        let rod: Vec3 = b - a
        let from: Vec3 = eye - a
        let uu: Double = way.dot(way)
        let vv: Double = rod.dot(rod)
        let uv: Double = way.dot(rod)
        let uw: Double = way.dot(from)
        let vw: Double = rod.dot(from)
        let det: Double = uu * vv - uv * uv
        var s: Double = det > 1e-12 ? min(max((uv * vw - vv * uw) / det, 0), 1) : 0
        let t: Double = min(max((uv * s + vw) / vv, 0), 1)
        s = min(max((uv * t - uw) / uu, 0), 1)
        return (from + way * s - rod * t).length
    }
}

// MARK: - The sight study

/// The geometry of the sight study: the sample points, the opaque pieces of a scene and its curtains.
enum AuroraGeodeSight {
    typealias Compiler = AuroraGeodeSceneCompiler
    typealias Shading = AuroraGeodeShading
    typealias Solid = AuroraGeodeSightSolid
    typealias Level = AuroraGeodeLevel
    typealias Setting = AuroraGeodeSetting

    /// The top of a badge.
    static let badgeTop: Double = 0.14
    /// The sample points about the centre of a badge of `band`.
    static func samples(band: Int) -> [SIMD2<Double>] { band == 1 ? triangle : nine }
    /// The centres of the 64 equal triangles of the band 1 badge, whose vertex points towards −z: equal areas.
    static let triangle: [SIMD2<Double>] = {
        let corners: [SIMD2<Double>] = outline(1, radius: 0.12, x: 0, z: 0)
        let across: SIMD2<Double> = (corners[1] - corners[0]) / 8
        let down: SIMD2<Double> = (corners[2] - corners[0]) / 8
        var points: [SIMD2<Double>] = []
        for i in 0..<8 {
            for j in 0..<(8 - i) {
                let low: SIMD2<Double> = corners[0] + across * Double(i) + down * Double(j)
                points.append(low + (across + down) / 3)
                if i + j < 7 { points.append(low + (across + down) * 2 / 3) }
            }
        }
        return points
    }()
    /// The nine sample points of a disc or square badge.
    static let nine: [SIMD2<Double>] = {
        var points: [SIMD2<Double>] = [.zero]
        for index in 0..<8 {
            let angle: Double = Double(index) * Double.pi / 4
            points.append(SIMD2<Double>(0.072 * cos(angle), 0.072 * sin(angle)))
        }
        return points
    }()

    /// The lanes of the masks, by rising code.
    static func lanes(_ masks: [Int]) -> [AuroraGeodeLane] {
        var result: [AuroraGeodeLane] = []
        for facet in 0..<8 {
            for band in 0..<3 where (masks[facet] >> band) & 1 == 1 {
                result.append(AuroraGeodeLane(facet: facet, band: band))
            }
        }
        return result
    }

    /// The outline of glyph `shape` (0 a 12-gon, 1 triangle, 2 square, 3 diamond) about (`x`, `z`).
    static func outline(_ shape: Int, radius: Double, x: Double, z: Double) -> [SIMD2<Double>] {
        let counts: [Int] = [12, 3, 4, 4]
        let starts: [Double] = [90, 90, 45, 90]
        var points: [SIMD2<Double>] = []
        for index in 0..<counts[shape] {
            let degrees: Double = starts[shape] + 360 * Double(index) / Double(counts[shape])
            let angle: Double = degrees * Double.pi / 180
            points.append(SIMD2<Double>(x + radius * cos(angle), z - radius * sin(angle)))
        }
        return points
    }

    /// A box standing on facet `facet`: `along` and `out` its middle, `wide` and `thick` its half sizes.
    static func box(_ role: Solid.Role, _ level: Level, facet: Int, along: Double, out: Double, wide: Double,
                    thick: Double, _ low: Double, _ high: Double) -> Solid {
        let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = Compiler.facetFrame(level, facet: facet)
        let corners: [(Double, Double)] = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        var points: [SIMD2<Double>] = []
        for (u, w) in corners {
            let place: Vec3 = frame.middle + frame.outward * (out + w * thick) + frame.along * (along + u * wide)
            points.append(SIMD2<Double>(place.x, place.z))
        }
        return .prism(role, points, low, high)
    }

    /// The curtain of `lane`: 0.22 × 0.90 × 0.05, y 0.12 … 1.02, 0.36 outward.
    static func curtain(_ level: Level, _ lane: AuroraGeodeLane) -> Solid {
        box(.other, level, facet: lane.facet, along: Double(lane.band - 1) * 0.30, out: 0.36, wide: 0.11, thick: 0.025,
            0.12, 1.02)
    }

    /// `points` at the heights `low` and `high` after the vertex stage: the outline and the two heights.
    private static func moved(_ points: [SIMD2<Double>], _ low: Double, _ high: Double, _ kind: AuroraGeodeDrawKind,
                              code: Int, _ states: AuroraGeodeStateUniforms)
        -> (points: [SIMD2<Double>], low: Double, high: Double) {
        var result: [SIMD2<Double>] = []
        var bottom: Double = 0
        var top: Double = 0
        for point in points {
            let foot: SIMD3<Double> = Shading.moved(position: SIMD3<Double>(point.x, low, point.y), kind: kind,
                                                    index: 0, code: code, states: states)
            let head: SIMD3<Double> = Shading.moved(position: SIMD3<Double>(point.x, high, point.y), kind: kind,
                                                    index: 0, code: code, states: states)
            result.append(SIMD2<Double>(foot.x, foot.z))
            bottom = foot.y
            top = head.y
        }
        return (result, bottom, top)
    }

    /// Every opaque piece of `scene` at rest but the bed, the badges and the ring. With `drawn` false the marks and the
    /// verdict stand at their built heights, which is the picture of counterexample 1.
    static func solids(_ level: Level, _ scene: AuroraGeodeSceneSnapshot, drawn: Bool = true) -> [Solid] {
        let states: AuroraGeodeStateUniforms = AuroraGeodeStateUniforms(older: scene, newer: scene, level: level,
                                                                        step: nil, showsVerdict: true)
        var result: [Solid] = []
        var rim: [SIMD2<Double>] = []
        for (facet, _) in AuroraGeodeCrystal.facets(level) {
            let frame: (middle: Vec3, outward: Vec3, along: Vec3, length: Double) = Compiler.facetFrame(level,
                                                                                                        facet: facet)
            let corner: Vec3 = frame.middle - frame.along * (frame.length / 2)
            rim.append(SIMD2<Double>(corner.x, corner.z))
            result.append(box(.other, level, facet: facet, along: 0, out: 0.09, wide: (frame.length - 0.08) / 2,
                              thick: 0.04, 0.10, 0.55))
        }
        result.append(.prism(.other, rim, 0.10, 0.35))
        for point in AuroraGeodeCrystal.interior(level) {
            result.append(.ball(.other, Compiler.latticePoint(level, x: point.x, y: point.y, height: 0.35), 0.05))
        }
        for source in scene.sources { result += light(level, source, states) }
        for lane in lanes(AuroraGeodeCrystal.aurora(level, scene.setting)) {
            let place: Vec3 = Compiler.lanePoint(level, facet: lane.facet, band: lane.band, outward: 0.36, y: 0)
            let shape: [SIMD2<Double>] = outline(lane.band, radius: 0.12, x: place.x, z: place.z)
            let at: (points: [SIMD2<Double>], low: Double, high: Double) = drawn
                ? moved(shape, 1.035, 1.065, .marks, code: 3 * lane.facet + lane.band, states) : (shape, 1.035, 1.065)
            result.append(.prism(.mark, at.points, at.low, at.high))
        }
        return result + verdict(level, scene, states, drawn: drawn)
    }

    /// The light, dots, rods, rod marks and corner beads of `source`.
    private static func light(_ level: Level, _ source: AuroraGeodeSceneSource,
                              _ states: AuroraGeodeStateUniforms) -> [Solid] {
        var result: [Solid] = []
        let centre: Vec3 = Compiler.lightPoint(level, x: source.x, y: source.y)
        if source.locked {
            let square: [SIMD2<Double>] = [SIMD2<Double>(centre.x - 0.16, centre.z - 0.16),
                                           SIMD2<Double>(centre.x + 0.16, centre.z - 0.16),
                                           SIMD2<Double>(centre.x + 0.16, centre.z + 0.16),
                                           SIMD2<Double>(centre.x - 0.16, centre.z + 0.16)]
            result.append(.prism(.other, square, 0.49, 0.81))
        } else {
            result.append(.ball(.other, centre, 0.20))
        }
        for dot in 0...source.index {
            let pip: SIMD3<Double> = SIMD3<Double>(centre.x, 0.95 + 0.10 * Double(dot), centre.z)
            let at: SIMD3<Double> = Shading.moved(position: pip, kind: .source, index: source.index, code: 1 + dot,
                                                  states: states)
            let rim: SIMD3<Double> = Shading.moved(position: pip + SIMD3<Double>(0.04, 0, 0), kind: .source,
                                                   index: source.index, code: 1 + dot, states: states)
            result.append(.ball(.other, Vec3(at.x, at.y, at.z), rim.x - at.x))
        }
        let light: AuroraGeodeSource = AuroraGeodeSource(x: source.x, y: source.y, aim: source.aim)
        for band in 0..<3 {
            let direction: Int = Compiler.bandDirection(aim: source.aim, band: band)
            let facets: [Int] = AuroraGeodeCrystal.exits(level, x: source.x, y: source.y, direction: direction)
            guard let facet = facets.first else { continue }
            let start: Vec3 = centre + Compiler.compassVector(direction) * 0.28
            let exit: Vec3 = Compiler.exitPoint(level, source: light, band: band, facet: facet)
            result.append(.capsule(.other, start, exit, 0.03))
            result.append(.prism(.other, outline(band, radius: 0.10, x: (start.x + exit.x) / 2,
                                                 z: (start.z + exit.z) / 2), 0.695, 0.725))
            if facets.count > 1 { result.append(.ball(.other, exit, 0.07)) }
        }
        return result
    }

    /// The frame or the plate of `scene`; nothing for a solved one.
    private static func verdict(_ level: Level, _ scene: AuroraGeodeSceneSnapshot, _ states: AuroraGeodeStateUniforms,
                                drawn: Bool) -> [Solid] {
        switch AuroraGeodeCrystal.physicalJudge(level, scene.setting) {
        case .solved, .impossible: return []
        case let .dark(facet, band):
            let place: Vec3 = Compiler.lanePoint(level, facet: facet, band: band, outward: 0.70, y: 0)
            // Four segments: the corners lie on the axes, as those of the diamond do.
            var outer: (points: [SIMD2<Double>], low: Double, high: Double) = (
                outline(3, radius: 0.24, x: place.x, z: place.z), 0.20, 0.26)
            var inner: (points: [SIMD2<Double>], low: Double, high: Double) = (
                outline(3, radius: 0.18, x: place.x, z: place.z), 0.20, 0.26)
            if drawn {
                outer = moved(outer.points, outer.low, outer.high, .verdict, code: 0, states)
                inner = moved(inner.points, inner.low, inner.high, .verdict, code: 0, states)
            }
            return [.hollow(.frame, outer: outer.points, inner: inner.points, outer.low, outer.high)]
        case let .stray(facet, band):
            let place: Vec3 = Compiler.lanePoint(level, facet: facet, band: band, outward: 0.36, y: 0)
            let shape: [SIMD2<Double>] = outline(3, radius: 0.16, x: place.x, z: place.z)
            let at: (points: [SIMD2<Double>], low: Double, high: Double) = drawn
                ? moved(shape, 1.175, 1.225, .verdict, code: 0, states) : (shape, 1.175, 1.225)
            return [.prism(.plate, at.points, at.low, at.high)]
        }
    }
}

/// What the study found for one wanted badge.
struct AuroraGeodeBadgeSight: Sendable {
    /// A camera of the study.
    enum View: Int, Sendable, CaseIterable {
        case authored, level, phone
    }

    /// The level's id.
    let id: String
    /// Whether the scene is the target, not the start.
    let target: Bool
    /// The badge.
    let lane: AuroraGeodeLane
    /// Whether its curtain stands.
    let lit: Bool
    /// Per view and occluder role the number of hidden sample points.
    var hidden: [[Int]] = []
    /// Per view whether nothing at all, curtain or piece, stands before any sample point.
    var open: [Bool] = []
    /// Authored view, calm: the least mean contrast per tier over causticGlow 0.8 and 1.2.
    var calm: [Double] = []
    /// Tier 0 over 12 phases of a beat at causticGlow 0.8 and 1.2, per view.
    var beat: [Double] = []
    /// Tier 0, calm, at causticGlow 0.8 and 1.2, per view.
    var still: [Double] = []
    /// Tier 0, calm, authored view, at the level's own variety.
    var own: Double = 0

    /// The hidden points of `view` behind `role`, in ninths of the badge (a point behind two roles counts for both).
    func hiddenBy(_ role: AuroraGeodeSightSolid.Role, _ view: View) -> Double {
        Double(9 * hidden[view.rawValue][role.rawValue]) / Double(AuroraGeodeSight.samples(band: lane.band).count)
    }
}

extension AuroraGeodeSight {
    /// One curtain on a line of sight.
    struct Veil {
        /// The band of the curtain.
        let band: Int
        /// Whether its facet wants the band.
        let matched: Bool
        /// The height share where the line of sight enters it.
        let height: Double
        /// Where on the line of sight it is entered.
        let place: Double
    }

    /// One sample point: whether a piece hides it, the way to the eye and its curtains, far to near.
    struct Point {
        /// Whether an opaque piece hides it.
        let blocked: Bool
        /// From the point to the eye.
        let toEye: SIMD3<Double>
        /// The curtains before it.
        let veils: [Veil]
    }

    /// `look` with shimmer and rhythm 0. Throws only for a look that its own initialiser refuses.
    static func calm(_ look: AuroraGeodeLook) throws -> AuroraGeodeLook {
        try AuroraGeodeLook(
            tier: look.tier, light: look.light, bedAlbedo: look.bedAlbedo, bedCore: look.bedCore,
            slabTint: look.slabTint, traceCore: look.traceCore, traceWidth: look.traceWidth,
            causticPitch: look.causticPitch, causticSharp: look.causticSharp, causticShare: look.causticShare,
            filmMin: look.filmMin, filmMax: look.filmMax, filmIndex: look.filmIndex, filmShare: look.filmShare,
            signLevel: look.signLevel, rodLevel: look.rodLevel, strayLevel: look.strayLevel,
            badgeLevel: look.badgeLevel, sourceLevel: look.sourceLevel, beadLevel: look.beadLevel,
            ringLevel: look.ringLevel, auroraLevel: look.auroraLevel, alphaFoot: look.alphaFoot,
            alphaTop: look.alphaTop, alphaPower: look.alphaPower, strayBars: look.strayBars, barShare: look.barShare,
            shimmer: 0, rhythm: 0, beatPeriod: look.beatPeriod, transitionFrames: look.transitionFrames,
            palettes: look.palettes, backdrops: look.backdrops, glow: look.glow)
    }

    /// The inputs of a class: the bed's upward normal, the authored line of sight, `palette`, `glow` and `beat`.
    static func inputs(_ look: AuroraGeodeLook, _ palette: AuroraGeodePalette, glow: Double = 1,
                       beat: Int = 0) throws -> AuroraGeodeShadeInputs {
        AuroraGeodeShadeInputs(normal: SIMD3<Double>(0, 1, 0), toViewer: SIMD3<Double>(0, sin(1.0), cos(1.0)),
                               look: look, palette: palette,
                               variety: try AuroraGeodeVariety(causticGlow: glow, facetSheen: 1, shimmerPace: 1),
                               beat: beat)
    }

    /// The linear luminance of an encoded colour.
    static func luminance(encoded colour: SIMD3<Double>) -> Double {
        LitShading.luminance(SIMD3<Double>(Palette.linear(fromSRGB: colour.x), Palette.linear(fromSRGB: colour.y),
                                           Palette.linear(fromSRGB: colour.z)))
    }

    /// The sample points of a badge of `band` seen from `eye`, and the hidden points per role.
    static func look(at badge: Vec3, band: Int, from eye: Vec3, _ solids: [Solid],
                     _ curtains: [(lane: AuroraGeodeLane, matched: Bool, solid: Solid)])
        -> (points: [Point], hidden: [Int]) {
        var points: [Point] = []
        var hidden: [Int] = Array(repeating: 0, count: Solid.Role.allCases.count)
        for offset in samples(band: band) {
            let spot: Vec3 = Vec3(badge.x + offset.x, badgeTop, badge.z + offset.y)
            let way: Vec3 = spot - eye
            var roles: Set<Int> = []
            for solid in solids where solid.blocks(eye, way) { roles.insert(solid.role.rawValue) }
            for role in roles { hidden[role] += 1 }
            var veils: [Veil] = []
            for curtain in curtains {
                guard case let .prism(planes, low, high) = curtain.solid.shape,
                      let hit = Solid.clip(eye, way, planes, low, high) else { continue }
                let height: Double = (eye.y + way.y * hit.enter - 0.12) / 0.90
                veils.append(Veil(band: curtain.lane.band, matched: curtain.matched, height: min(max(height, 0), 1),
                                  place: hit.enter))
            }
            veils.sort { (a: Veil, b: Veil) -> Bool in a.place > b.place }
            points.append(Point(blocked: !roles.isEmpty, toEye: SIMD3<Double>(-way.x, -way.y, -way.z), veils: veils))
        }
        return (points, hidden)
    }

    /// The mean contrast of a badge of `band` over its sample points under `inputs`.
    static func contrast(_ points: [Point], band: Int, lit: Bool, _ inputs: AuroraGeodeShadeInputs) -> Double {
        let badge: SIMD3<Double> = Shading.encoded(Shading.badge(band: band, weight: lit ? 1 : 0, inputs: inputs))
        var sum: Double = 0
        for point in points {
            guard !point.blocked else {
                sum += 1
                continue
            }
            var here: AuroraGeodeShadeInputs = inputs
            here.toViewer = point.toEye
            var front: SIMD3<Double> = badge
            var back: SIMD3<Double> = Shading.encoded(Shading.bed(position: SIMD3<Double>(0, 0.10, 0), inputs: here))
            for veil in point.veils {
                let glass: (colour: SIMD3<Double>, opacity: Double) = Shading.curtain(
                    band: veil.band, height: veil.height, matched: veil.matched, weight: 1, inputs: inputs)
                front = Shading.over(front: glass.colour, opacity: glass.opacity, back: front)
                back = Shading.over(front: glass.colour, opacity: glass.opacity, back: back)
            }
            sum += (luminance(encoded: front) + 0.05) / (luminance(encoded: back) + 0.05)
        }
        return sum / Double(points.count)
    }

    /// The study of the 200 start and target scenes, catalog order, start then target: 1,632 badges. Empty when the
    /// catalog does not load or a scene is refused, which every count check then reports.
    static let badges: [AuroraGeodeBadgeSight] = {
        let entries: [AuroraGeodeCurriculumEntry] = AuroraGeodeSceneFixtures.entries
        let box: AuroraGeodeIndexBox<[AuroraGeodeBadgeSight]> = AuroraGeodeIndexBox(count: entries.count)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            do {
                box.set(index, try study(entries[index]))
            } catch {
                print("PROBE error \(entries[index].level.id) \(error)")
            }
        }
        return box.all().flatMap { $0 }
    }()

    /// The badges of one level's start and target.
    private static func study(_ entry: AuroraGeodeCurriculumEntry) throws -> [AuroraGeodeBadgeSight] {
        let level: Level = entry.level
        let palette: AuroraGeodePalette = AuroraGeodePalette(name: entry.palette)
        var calm: [[AuroraGeodeShadeInputs]] = []
        var beat: [AuroraGeodeShadeInputs] = []
        for look in AuroraGeodeLookTable.standard.looks {
            let still: AuroraGeodeLook = try Self.calm(look)
            calm.append([try inputs(still, palette, glow: 0.8), try inputs(still, palette, glow: 1.2)])
        }
        for phase in 0..<12 {
            for glow in [0.8, 1.2] {
                beat.append(try inputs(AuroraGeodeLookTable.standard.looks[0], palette, glow: glow, beat: 20 * phase))
            }
        }
        var own: AuroraGeodeShadeInputs = calm[0][0]
        own.variety = AuroraGeodeVariety(entry: entry)
        let cache: AuroraGeodeSceneCache = AuroraGeodeSceneCache(level: level)
        var result: [AuroraGeodeBadgeSight] = []
        for target in [false, true] {
            let scene: AuroraGeodeSceneSnapshot = try cache.snapshot(
                setting: target ? entry.target : level.startSetting, tier: 3)
            let solids: [Solid] = Self.solids(level, scene)
            let aurora: [Int] = AuroraGeodeCrystal.aurora(level, scene.setting)
            var curtains: [(lane: AuroraGeodeLane, matched: Bool, solid: Solid)] = []
            for lane in lanes(aurora) {
                curtains.append((lane, (level.targets[lane.facet] >> lane.band) & 1 == 1, curtain(level, lane)))
            }
            let eyes: [Vec3] = [Compiler.camera(scene).eye, AuroraGeodeStep.levelCamera(level).eye,
                                Compiler.camera(scene, aspect: 390.0 / 844.0).eye]
            for lane in lanes(level.targets) {
                let lit: Bool = (aurora[lane.facet] >> lane.band) & 1 == 1
                let place: Vec3 = Compiler.lanePoint(level, facet: lane.facet, band: lane.band, outward: 0.70, y: 0)
                var badge: AuroraGeodeBadgeSight = AuroraGeodeBadgeSight(id: level.id, target: target, lane: lane,
                                                                         lit: lit)
                for (view, eye) in eyes.enumerated() {
                    let seen: (points: [Point], hidden: [Int]) = Self.look(at: place, band: lane.band, from: eye,
                                                                              solids, curtains)
                    func least(_ all: [AuroraGeodeShadeInputs]) -> Double {
                        var value: Double = Double.greatestFiniteMagnitude
                        for one in all { value = min(value, contrast(seen.points, band: lane.band, lit: lit, one)) }
                        return value
                    }
                    var open: Bool = true
                    for point in seen.points where point.blocked || !point.veils.isEmpty { open = false }
                    badge.hidden.append(seen.hidden)
                    badge.open.append(open)
                    badge.beat.append(least(beat))
                    badge.still.append(least(calm[0]))
                    if view == 0 {
                        badge.calm = calm.map(least)
                        badge.own = least([own])
                    }
                }
                result.append(badge)
            }
        }
        return result
    }

    /// The least value and the count of the badges that are `lit`.
    static func least(lit: Bool, _ value: (AuroraGeodeBadgeSight) -> Double) -> (value: Double, count: Int) {
        var least: Double = Double.greatestFiniteMagnitude
        var count: Int = 0
        for badge in badges where badge.lit == lit {
            least = min(least, value(badge))
            count += 1
        }
        return (least, count)
    }

    // MARK: Red share

    /// The linear red share R ÷ (R + G + B) after the fit.
    static func redShare(_ colour: SIMD3<Double>) -> Double {
        let shown: SIMD3<Double> = LitShading.fitted(colour)
        return shown.x / max(shown.sum(), 1e-12)
    }

    /// The largest red share of the coloured classes (badges, signs, rods, beads, curtains, light, ring) over tiers,
    /// palettes, varieties and phases of a beat.
    static func largestRedShare() throws -> Double {
        var largest: Double = 0
        for look in AuroraGeodeLookTable.standard.looks {
            for palette in AuroraGeodePalette.allCases {
                for glow in [0.8, 1.0, 1.2] {
                    for beat in [0, 60, 180] {
                        let one: AuroraGeodeShadeInputs = try inputs(look, palette, glow: glow, beat: beat)
                        largest = max(largest, redShare(Shading.source(inputs: one)))
                        for band in 0..<3 {
                            largest = max(largest, redShare(Shading.sign(band: band, inputs: one)))
                            largest = max(largest, redShare(Shading.stray(band: band, inputs: one)))
                            largest = max(largest, redShare(Shading.bead(band: band, inputs: one)))
                            for step in 0...4 {
                                let share: Double = Double(step) / 4
                                largest = max(largest, redShare(Shading.badge(band: band, weight: share, inputs: one)))
                                largest = max(largest, redShare(Shading.rod(band: band, share: share, inputs: one)))
                                largest = max(largest, redShare(Shading.aurora(band: band, height: share, inputs: one)))
                                largest = max(largest, redShare(Shading.ring(share: share, inputs: one)))
                            }
                        }
                    }
                }
            }
        }
        return largest
    }
}

// MARK: - The tests

/// The readability, cap, glow and red-share tests of the Aurora Geode twin (see the file header).
@Suite struct AuroraGeodeReadabilityTests {
    typealias Shading = AuroraGeodeShading
    typealias Sight = AuroraGeodeSight
    typealias RGB = SIMD3<Double>
    typealias Inputs = AuroraGeodeShadeInputs

    /// The wanted badges of the 200 scenes: matched and dark (spec, C).
    static let matchedCount: Int = 1_289
    static let darkCount: Int = 343
    /// How far a least contrast may lie from the model's four decimals.
    static let near: Double = 5e-4
    /// The same for a figure that the model prints with two decimals.
    static let rough: Double = 0.006

    // MARK: Readability

    /// Every matched badge at least 3 : 1 in the authored view on every tier; the model's least values.
    @Test func matchedBadgesReachThree() {
        for tier in 0...3 {
            let found: (value: Double, count: Int) = Sight.least(lit: true) { $0.calm[tier] }
            #expect(found.count == Self.matchedCount)
            #expect(found.value >= 3.0)
            #expect(abs(found.value - 3.4917) <= Self.near, "tier \(tier): \(found.value)")
        }
        let beat: Double = Sight.least(lit: true) { $0.beat[0] }.value
        #expect(beat >= 3.0)
        #expect(abs(beat - 3.4633) <= Self.near, "beat: \(beat)")
        // The check scenes at their own variety (model).
        let scenes: [(id: String, target: Bool, count: Int, least: Double)] = [
            ("ag-021", true, 9, 4.15), ("ag-061", true, 14, 4.05), ("ag-081", true, 13, 4.33),
            ("ag-082", false, 9, 3.93),
        ]
        for scene in scenes {
            var count: Int = 0
            var least: Double = Double.greatestFiniteMagnitude
            for badge in Sight.badges where badge.id == scene.id && badge.target == scene.target && badge.lit {
                count += 1
                least = min(least, badge.own)
            }
            #expect(count == scene.count, "\(scene.id)")
            #expect(abs(least - scene.least) <= Self.rough, "\(scene.id): \(least)")
        }
    }

    /// Every dark badge at least 2.4 : 1 on every tier and over a beat, and exactly 3 : 1 with nothing before it.
    @Test func darkBadgesReachTwoPointFour() {
        for tier in 0...3 {
            let found: (value: Double, count: Int) = Sight.least(lit: false) { $0.calm[tier] }
            #expect(found.count == Self.darkCount)
            #expect(found.value >= 2.4)
            #expect(abs(found.value - 2.5008) <= Self.near, "tier \(tier): \(found.value)")
        }
        let beat: Double = Sight.least(lit: false) { $0.beat[0] }.value
        #expect(beat >= 2.4)
        #expect(abs(beat - 2.5021) <= Self.near, "beat: \(beat)")
        var open: Int = 0
        var firstLevel: Double = Double.greatestFiniteMagnitude
        for badge in Sight.badges where !badge.lit {
            if badge.id == "ag-001", !badge.target { firstLevel = min(firstLevel, badge.own) }
            guard badge.open[0] else { continue }
            open += 1
            for value in badge.calm { #expect(abs(value - 3) <= 1e-9, "\(badge.id) \(badge.lane)") }
            #expect(abs(badge.beat[0] - 3) <= 1e-9, "\(badge.id) \(badge.lane)")
        }
        #expect(open > 0)
        #expect(abs(firstLevel - 2.87) <= Self.rough, "ag-001 start: \(firstLevel)")
    }

    /// Counterexample 1: no mark hides a badge on more than 4 ninths in any view; in ag-001's target the three marks
    /// are counted, and at their built height one of them covers all nine points of badge 0 on W.
    @Test func marksHideNoBadge() throws {
        #expect(Sight.badges.count == Self.matchedCount + Self.darkCount)
        for badge in Sight.badges {
            for view in AuroraGeodeBadgeSight.View.allCases {
                #expect(badge.hiddenBy(.mark, view) <= 4, "\(badge.id) \(badge.lane) \(view)")
            }
        }
        let entry: AuroraGeodeCurriculumEntry = try #require(AuroraGeodeSceneFixtures.entries.first)
        #expect(entry.level.id == "ag-001")
        let scene: AuroraGeodeSceneSnapshot = try AuroraGeodeSceneCompiler.compile(entry.level, setting: entry.target,
                                                                                   tier: 3)
        let eye: Vec3 = AuroraGeodeSceneCompiler.camera(scene).eye
        let place: Vec3 = AuroraGeodeSceneCompiler.lanePoint(entry.level, facet: 4, band: 0, outward: 0.70, y: 0)
        for (drawn, hidden) in [(true, 0), (false, 9)] {
            let solids: [AuroraGeodeSightSolid] = Sight.solids(entry.level, scene, drawn: drawn)
            var marks: Int = 0
            for solid in solids where solid.role == .mark { marks += 1 }
            #expect(marks == 3)
            #expect(Sight.look(at: place, band: 0, from: eye, solids, []).hidden[AuroraGeodeSightSolid.Role.mark.rawValue]
                == hidden, "marks drawn \(drawn)")
        }
    }

    /// Neither the frame nor the plate of the 200 scenes covers a badge on more than 4 ninths in any view, and no other
    /// piece hides any point; the frame at its built height would cover three points of ag-001's named badge.
    @Test func verdictHidesNoBadge() throws {
        #expect(Sight.badges.count == Self.matchedCount + Self.darkCount)
        for badge in Sight.badges {
            for view in AuroraGeodeBadgeSight.View.allCases {
                #expect(badge.hiddenBy(.frame, view) <= 4, "\(badge.id) \(badge.lane) \(view)")
                #expect(badge.hiddenBy(.plate, view) <= 4, "\(badge.id) \(badge.lane) \(view)")
                #expect(badge.hiddenBy(.other, view) == 0, "\(badge.id) \(badge.lane) \(view)")
            }
        }
        let level: AuroraGeodeLevel = try #require(AuroraGeodeSceneFixtures.entries.first).level
        let scene: AuroraGeodeSceneSnapshot = try AuroraGeodeSceneCompiler.compile(level, setting: level.startSetting,
                                                                                   tier: 3)
        #expect(scene.verdict == "dark:4.0")
        let eye: Vec3 = AuroraGeodeSceneCompiler.camera(scene).eye
        let place: Vec3 = AuroraGeodeSceneCompiler.lanePoint(level, facet: 4, band: 0, outward: 0.70, y: 0)
        for (drawn, hidden) in [(true, 0), (false, 3)] {
            let solids: [AuroraGeodeSightSolid] = Sight.solids(level, scene, drawn: drawn)
            #expect(Sight.look(at: place, band: 0, from: eye, solids, []).hidden[AuroraGeodeSightSolid.Role.frame.rawValue]
                == hidden, "frame drawn \(drawn)")
        }
    }

    /// The same limits in a view of 390 × 844: least 4.08 and 2.53.
    @Test func phoneViewHolds() {
        let phone: Int = AuroraGeodeBadgeSight.View.phone.rawValue
        let matched: (value: Double, count: Int) = Sight.least(lit: true) { $0.still[phone] }
        let dark: (value: Double, count: Int) = Sight.least(lit: false) { $0.still[phone] }
        #expect(matched.count == Self.matchedCount)
        #expect(dark.count == Self.darkCount)
        #expect(matched.value >= 3.0)
        #expect(dark.value >= 2.4)
        #expect(abs(matched.value - 4.0809) <= Self.near, "\(matched.value)")
        #expect(abs(dark.value - 2.5319) <= Self.near, "\(dark.value)")
        // Over a beat too, where the model gives 4.0211 and 2.5318.
        #expect(Sight.least(lit: true) { $0.beat[phone] }.value >= 3.0)
        #expect(Sight.least(lit: false) { $0.beat[phone] }.value >= 2.4)
    }

    /// The same limits with the level camera of play and steps, calm and over a beat.
    @Test func levelCameraHolds() {
        let view: Int = AuroraGeodeBadgeSight.View.level.rawValue
        let expected: [(lit: Bool, limit: Double, calm: Double, beat: Double)] = [(true, 3.0, 3.4961, 3.4675),
                                                                                 (false, 2.4, 2.5029, 2.5036)]
        for row in expected {
            let calm: (value: Double, count: Int) = Sight.least(lit: row.lit) { $0.still[view] }
            let beat: Double = Sight.least(lit: row.lit) { $0.beat[view] }.value
            #expect(calm.count == (row.lit ? Self.matchedCount : Self.darkCount))
            #expect(min(calm.value, beat) >= row.limit)
            #expect(abs(calm.value - row.calm) <= Self.near, "\(calm.value)")
            #expect(abs(beat - row.beat) <= Self.near, "\(beat)")
        }
    }

    // MARK: Caps, glow and red

    /// Every capped class stays at or below its cap for 5 palettes, 4 tiers, normals with a zero one, views and
    /// variety; no channel is NaN or negative; the traces, the facet distance and the line contrast of FR-003.
    @Test func capsHold() throws {
        let slack: Double = 1e-12
        let normals: [RGB] = [RGB(0, 1, 0), RGB(0, 0, 0), RGB(1, 0, 0), RGB(0, 0, -1), RGB(0, -1, 0),
                              RGB(0.35, 0.82, 0.45), RGB(-0.6, 0.2, 0.7), RGB(1e-12, 0, 0)]
        let views: [RGB] = [RGB(0, sin(1.0), cos(1.0)), RGB(0, 0, 0), RGB(0.7, 0.3, -0.6), RGB(-2, 5, 1)]
        var bedTop: Double = 0
        var pane: Double = 0
        for look in AuroraGeodeLookTable.standard.looks {
            for palette in AuroraGeodePalette.allCases {
                for (glow, sheen, pace, beat) in [(0.8, 0.85, 0.9, 0), (1.0, 1.0, 1.0, 60), (1.2, 1.15, 1.1, -7)] {
                    let variety: AuroraGeodeVariety = try AuroraGeodeVariety(causticGlow: glow, facetSheen: sheen,
                                                                             shimmerPace: pace)
                    for normal in normals {
                        for view in views {
                            let one: Inputs = Inputs(normal: normal, toViewer: view, look: look, palette: palette,
                                                     variety: variety, beat: beat)
                            var rows: [(name: String, colour: RGB, cap: Double)] = [
                                ("bed top", Shading.bed(position: RGB(1, 0.10, 2), inputs: one), 0.05),
                                ("bed side", Shading.bed(position: RGB(3, 0.05, -2), inputs: one), 0.05),
                                ("bed axis", Shading.bed(position: RGB(0, 0, 0), inputs: one), 0.05),
                                ("pin", Shading.pin(inputs: one), 0.12), ("dark", Shading.dark(inputs: one), 0.04),
                            ]
                            bedTop = max(bedTop, LitShading.luminance(rows[0].colour))
                            for facet in 0..<8 {
                                let colour: RGB = Shading.pane(facet: facet, inputs: one)
                                pane = max(pane, LitShading.luminance(colour))
                                rows.append(("pane \(facet)", colour, 0.15))
                            }
                            let ray: RGB = Shading.rod(band: 1, share: 0.5, inputs: one)
                            for distance in [0.0, 0.04, 0.08, 1.3] {
                                rows.append(("slab", Shading.slab(trace: 0, colour: ray, facetDistance: distance,
                                                                  inputs: one), 0.04))
                                rows.append(("slab under a band", Shading.slab(
                                    trace: 1, colour: ray, facetDistance: distance, inputs: one), 0.10))
                            }
                            for row in rows {
                                let sound: Bool = row.colour.min() >= 0 && row.colour.max().isFinite
                                let level: Double = LitShading.luminance(row.colour)
                                if !sound || level > row.cap + slack {
                                    Issue.record("\(row.name) \(palette) tier \(look.tier) \(normal) \(view): \(level)")
                                }
                            }
                        }
                    }
                    let one: Inputs = Inputs(normal: normals[0], toViewer: views[0], look: look, palette: palette,
                                             variety: variety, beat: beat)
                    var signs: [RGB] = [Shading.frame(inputs: one), Shading.plate(inputs: one)]
                    for band in 0..<3 {
                        signs.append(Shading.sign(band: band, inputs: one))
                        signs.append(Shading.badge(band: band, weight: 0, inputs: one))
                        for share in [0.0, 0.3, 1.0] {
                            signs.append(Shading.rod(band: band, share: share, inputs: one))
                        }
                    }
                    for sign in signs { #expect(abs(LitShading.luminance(sign) - 0.25) <= slack) }
                }
            }
        }
        // The caps are reached, so the checks above have something to hold (research D5).
        #expect(abs(bedTop - 0.05) <= slack)
        #expect(abs(pane - 0.15) <= slack)
        try Self.checkLines()
        try Self.checkTraces()
    }

    /// The contrast of a line's brightest and darkest point at a trace's centre, seen from the authored view (model).
    private static func checkLines() throws {
        let expected: [[Double]] = [[1.2376, 1.3158, 1.4045], [1.2376, 1.3158, 1.4045], [1.1468, 1.1905, 1.2376],
                                    [1, 1, 1]]
        let limits: [Double] = [1.2, 1.2, 1.1, 1]
        for look in AuroraGeodeLookTable.standard.looks {
            for palette in AuroraGeodePalette.allCases {
                for (index, glow) in [0.8, 1.0, 1.2].enumerated() {
                    let one: Inputs = try Sight.inputs(look, palette, glow: glow)
                    var low: Double = Double.greatestFiniteMagnitude
                    var high: Double = 0
                    for step in 0...16 {
                        let colour: RGB = Shading.slab(trace: 1, colour: Shading.rod(band: 0, share: 0.5, inputs: one),
                                                       facetDistance: Double(step) / 100, inputs: one)
                        low = min(low, LitShading.luminance(colour))
                        high = max(high, LitShading.luminance(colour))
                    }
                    let contrast: Double = (high + 0.05) / (low + 0.05)
                    #expect(contrast >= limits[look.tier])
                    #expect(abs(contrast - expected[look.tier][index]) <= 1e-4, "tier \(look.tier) \(palette) \(glow)")
                    // A bare slab shows no line at any distance.
                    #expect(Shading.slab(trace: 0, colour: .zero, facetDistance: 0, inputs: one)
                        == Shading.slab(trace: 0, colour: .zero, facetDistance: 0.08, inputs: one))
                }
            }
        }
    }

    /// Traces and facet distances of ag-001's target: 1 on a path with the rod's own colour there, a quarter half a
    /// width beside it, 0 outside; the crystal's middle is half a side from its nearest facet.
    private static func checkTraces() throws {
        let entry: AuroraGeodeCurriculumEntry = try #require(AuroraGeodeSceneFixtures.entries.first)
        let level: AuroraGeodeLevel = entry.level
        let scene: AuroraGeodeSceneSnapshot = try AuroraGeodeSceneCompiler.compile(level, setting: entry.target,
                                                                                   tier: 3)
        let states: AuroraGeodeStateUniforms = AuroraGeodeStateUniforms(older: scene, newer: scene, level: level,
                                                                        step: nil, showsVerdict: true)
        let one: Inputs = try Sight.inputs(AuroraGeodeLookTable.standard.looks[0],
                                           AuroraGeodePalette(name: entry.palette))
        // Light 0 at (1, 2) with aim 4: band 1 runs west along z = H ÷ 2 − 2 to x = −W ÷ 2.
        let half: Double = Double(level.width) / 2
        let z: Double = Double(level.height) / 2 - 2
        let middle: Double = 0.5 - half
        let on: (weight: Double, colour: RGB) = Shading.trace(x: middle, z: z, states: states, inputs: one)
        #expect(abs(on.weight - 1) <= 1e-6)
        let ray: RGB = Shading.rod(band: 1, share: 0.5, inputs: one)
        #expect((on.colour - ray).max() <= 1e-6 && (on.colour - ray).min() >= -1e-6)
        let exit: Double = Shading.trace(x: -half, z: z - 0.09, states: states, inputs: one).weight
        #expect(abs(exit - 0.25) <= 1e-6)
        let off: (weight: Double, colour: RGB) = Shading.trace(x: half - 0.1, z: z, states: states, inputs: one)
        #expect(off.weight == 0 && off.colour == .zero)
        #expect(level.cuts == [0, 0, 0, 0])
        let side: Double = Double(min(level.width, level.height)) / 2
        #expect(abs(Shading.facetDistance(x: 0, z: 0, states: states) - side) <= 1e-6)
        #expect(abs(Shading.facetDistance(x: 0.2 - half, z: 0.1, states: states) - 0.2) <= 1e-6)
    }

    /// The five glowing classes over one beat lie in the ranges of the spec's glow table and above the soft start;
    /// every other class stays at or below 0.25.
    @Test func emittersStandAboveTheSoftStart() throws {
        let expected: [(name: String, low: Double, high: Double)] = [
            ("curtain", 0.5624, 0.9324), ("badge", 0.665, 0.735), ("light", 0.589, 0.651), ("bead", 0.589, 0.651),
            ("ring", 0.627, 0.693),
        ]
        for look in AuroraGeodeLookTable.standard.looks {
            var low: [Double] = Array(repeating: Double.greatestFiniteMagnitude, count: 5)
            var high: [Double] = Array(repeating: 0, count: 5)
            var dim: Double = 0
            for palette in AuroraGeodePalette.allCases {
                for glow in [0.8, 1.2] {
                    for beat in stride(from: 0, to: 240, by: 20) {
                        let one: Inputs = try Sight.inputs(look, palette, glow: glow, beat: beat)
                        for band in 0..<3 {
                            for height in [0.0, 0.5, 1.0] {
                                let lit: [RGB] = [
                                    Shading.aurora(band: band, height: height, inputs: one),
                                    Shading.badge(band: band, weight: 1, inputs: one), Shading.source(inputs: one),
                                    Shading.bead(band: band, inputs: one), Shading.ring(share: 1, inputs: one),
                                ]
                                for (index, colour) in lit.enumerated() {
                                    // The fit keeps the luminance, which is what the glow pass reads.
                                    let level: Double = LitShading.luminance(LitShading.fitted(colour))
                                    low[index] = min(low[index], level)
                                    high[index] = max(high[index], level)
                                }
                                let veil: RGB = Shading.curtain(band: band, height: height, matched: false, weight: 1,
                                                                inputs: one).colour
                                dim = max(dim, Sight.luminance(encoded: veil))
                                dim = max(dim, LitShading.luminance(Shading.stray(band: band, inputs: one)))
                                dim = max(dim, LitShading.luminance(Shading.rod(band: band, share: height,
                                                                                inputs: one)))
                            }
                            dim = max(dim, LitShading.luminance(Shading.badge(band: band, weight: 0, inputs: one)))
                            dim = max(dim, LitShading.luminance(Shading.sign(band: band, inputs: one)))
                        }
                        for colour in [Shading.frame(inputs: one), Shading.plate(inputs: one),
                                       Shading.pin(inputs: one), Shading.pane(facet: 3, inputs: one)] {
                            dim = max(dim, LitShading.luminance(colour))
                        }
                        #expect(abs(LitShading.luminance(Shading.ring(share: 0, inputs: one)) - 0.05) <= 1e-12)
                    }
                }
            }
            for (index, row) in expected.enumerated() {
                #expect(abs(low[index] - row.low) <= 5e-4, "\(row.name) tier \(look.tier): \(low[index])")
                #expect(abs(high[index] - row.high) <= 5e-4, "\(row.name) tier \(look.tier): \(high[index])")
                #expect(low[index] > 0.275)
            }
            #expect(dim <= 0.25 + 1e-12)
            try Self.checkHues(look)
        }
    }

    /// The hues that no luminance shows: a curtain's top has 0.35 of the light's colour, a bead half of the band's, a
    /// rod goes from the light to the band; the light and the full ring have the light's own (spec, class table).
    private static func checkHues(_ look: AuroraGeodeLook) throws {
        func isHue(_ colour: RGB, _ from: RGB, _ to: RGB, _ share: Double) -> Bool {
            let mix: RGB = from * (1 - share) + to * share
            let gap: RGB = colour / LitShading.luminance(colour) - mix / LitShading.luminance(mix)
            return gap.max() <= 1e-9 && gap.min() >= -1e-9
        }
        for palette in AuroraGeodePalette.allCases {
            let stops: [RGB] = look.colours(palette)
            let one: Inputs = try Sight.inputs(look, palette)
            for band in 0..<3 {
                #expect(isHue(Shading.aurora(band: band, height: 0, inputs: one), stops[band], stops[3], 0))
                #expect(isHue(Shading.aurora(band: band, height: 1, inputs: one), stops[band], stops[3], 0.35))
                #expect(isHue(Shading.bead(band: band, inputs: one), stops[3], stops[band], 0.5))
                for share in [0.0, 0.4, 1.0] {
                    #expect(isHue(Shading.rod(band: band, share: share, inputs: one), stops[3], stops[band], share))
                }
            }
            #expect(isHue(Shading.source(inputs: one), stops[3], stops[3], 0))
            #expect(isHue(Shading.ring(share: 1, inputs: one), stops[3], stops[3], 0))
        }
    }

    /// No class reaches the red share 0.80: 0.682 at most over the coloured classes, 0.610 for the warning tint; lit
    /// surfaces and backdrops stay below too.
    @Test func noColourIsSaturatedRed() throws {
        let largest: Double = try Sight.largestRedShare()
        #expect(abs(largest - 0.682) <= 1e-3, "\(largest)")
        #expect(largest < 0.80)
        for look in AuroraGeodeLookTable.standard.looks {
            for palette in AuroraGeodePalette.allCases {
                var one: Inputs = try Sight.inputs(look, palette)
                #expect(abs(Sight.redShare(Shading.plate(inputs: one)) - 0.6105) <= 1e-3)
                #expect(Sight.redShare(Shading.frame(inputs: one)) < 0.80)
                for q in [0.0, 0.5, 1.0] { #expect(Sight.redShare(Shading.backdrop(at: q, inputs: one)) < 0.80) }
                one.variety = try AuroraGeodeVariety(causticGlow: 1, facetSheen: 1.15, shimmerPace: 1)
                for tilt in 0..<10 {
                    let angle: Double = Double(tilt) * Double.pi / 20
                    one.normal = SIMD3<Double>(0, cos(angle), sin(angle))
                    one.toViewer = SIMD3<Double>(0, 1, 0)
                    for facet in 0..<8 { #expect(Sight.redShare(Shading.pane(facet: facet, inputs: one)) < 0.80) }
                    #expect(Sight.redShare(Shading.pin(inputs: one)) < 0.80)
                    #expect(Sight.redShare(Shading.dark(inputs: one)) < 0.80)
                    #expect(Sight.redShare(Shading.slab(trace: 0, colour: .zero, facetDistance: 0, inputs: one)) < 0.80)
                }
            }
        }
    }
}
