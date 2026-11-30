// StarlightSurveyorsPickerTests — feature 544 (R02-G25-04) T-R02G2504-003 (FR-R02G2504-007, 008, 012;
// SC-R02G2504-001; clarifications Q1, Q2; research R1–R8, R11, R12). The analytic picker, the ring sweep and the pinch
// rule against an independent computation written here (a pinhole view of the camera's eye, target, field of view and
// aspect with +z up, never the picker's or the geometry's projection code; the sprite half sizes, pip row, dial
// sectors, lens rule, plate, rim, bezel, gauge plate, ring rotations from the kernel's sine table, 1° ring sampling,
// tooth side and the reverse painter's order restated; the sprite centres read from the public
// `StarlightSurveyorsSceneGeometry.paintOrder(_:)` at the picked orbit): 500 seeded cases (seed 2_544) over certified
// levels of every difficulty band (2 and 3 turnable gimbals), seeded fixture levels with 1 turnable gimbal and posed
// levels with rings seen edge-on, each opened, walked and committed; seven view sizes (aspects 0.4 … 2.5) and orbits
// within bounds, the four corners included; overlapping targets (stars over lenses and the plate, the plate and bezel
// hiding rings); rings seen edge-on; the gaps between dial segments split between their neighbours; pip ties to the
// lower index; 500 seeded sweeps, unwrapping past a circle and the dead zone; pinch decisions and steps; unusable input
// as empty space; the ring-sampling cost measured once and bounded by arithmetic (no wall-clock assertion).
// Host-run (`swift test`); explicit types, plain loops (CI type-check rule), short runs.
import Foundation
@testable import StarlightSurveyorsCore
import Testing
import VisualCoreMath
import VisualCoreSimulation

/// An independent pinhole view of a camera (see the file header).
private struct SurveyorsIndependentView {
    /// The eye.
    let eye: SIMD3<Double>
    /// The unit view axis.
    let forward: SIMD3<Double>
    /// The unit right direction.
    let right: SIMD3<Double>
    /// The unit up direction.
    let up: SIMD3<Double>
    /// tan(fovY / 2).
    let tanHalf: Double
    /// Width / height.
    let aspect: Double
    /// The view size in points.
    let size: Vec2

    /// a · b.
    static func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }
    /// a × b.
    static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }
    /// `v` of unit length.
    static func normal(_ v: SIMD3<Double>) -> SIMD3<Double> { v / dot(v, v).squareRoot() }

    /// The view of `camera` in a view of `size` points (right horizontal, up toward +z; no orbit rolls).
    init(camera: StarlightSurveyorsViewCamera, size: Vec2) {
        eye = camera.eye
        forward = Self.normal(camera.target - camera.eye)
        right = Self.normal(Self.cross(forward, SIMD3(0, 0, 1)))
        up = Self.cross(right, forward)
        tanHalf = tan(camera.fovY / 2)
        aspect = size.x / size.y
        self.size = size
    }

    /// `p` in view points, or nil behind the eye.
    func project(_ p: SIMD3<Double>) -> Vec2? {
        let d: SIMD3<Double> = p - eye
        let depth: Double = Self.dot(d, forward)
        guard depth > 0 else { return nil }
        let x: Double = Self.dot(d, right) / (depth * tanHalf * aspect)
        let y: Double = Self.dot(d, up) / (depth * tanHalf)
        return Vec2((x + 1) / 2 * size.x, (1 - y) / 2 * size.y)
    }

    /// The point (x, z) of the plane y = `planeY` under view point `v`, or nil.
    func cast(_ v: Vec2, planeY: Double) -> SIMD2<Double>? {
        let x: Double = (2 * v.x / size.x - 1) * tanHalf * aspect
        let y: Double = (1 - 2 * v.y / size.y) * tanHalf
        let ray: SIMD3<Double> = forward + right * x + up * y
        guard ray.y != 0 else { return nil }
        let t: Double = (planeY - eye.y) / ray.y
        guard t > 0 else { return nil }
        return SIMD2(eye.x + ray.x * t, eye.z + ray.z * t)
    }

    /// View points per scene unit at `c`.
    func scale(at c: SIMD3<Double>) -> Double {
        size.y / (2 * Self.dot(c - eye, forward) * tanHalf)
    }
}

/// The picker's, the sweep's and the pinch rule's tests (see the file header).
@Suite struct StarlightSurveyorsPickerTests {
    /// The picker.
    typealias Picker = StarlightSurveyorsPicker
    /// A pick target.
    typealias Target = StarlightSurveyorsPickTarget
    /// A view orbit.
    typealias Orbit = StarlightSurveyorsViewOrbit
    /// A scene snapshot.
    typealias Snapshot = StarlightSurveyorsSceneSnapshot
    /// The adapter (its level helpers).
    typealias Core = StarlightSurveyorsExperienceCore
    /// A play.
    typealias Play = StarlightSurveyorsPlay
    /// A level.
    typealias Level = StarlightSurveyorsLevel
    /// A sweep.
    typealias Sweep = StarlightSurveyorsSweep
    /// The pinch rule.
    typealias Pinch = StarlightSurveyorsPinch
    /// An element kind of the painter's order.
    typealias Kind = StarlightSurveyorsElement.Kind

    /// The seed of the seeded tests.
    static let seed: UInt64 = 2_544

    /// The view sizes checked (aspects 0.4 … 2.5).
    static let sizes: [Vec2] = [Vec2(390, 844), Vec2(844, 390), Vec2(768, 1024), Vec2(1024, 768), Vec2(320, 800),
                                Vec2(1000, 400), Vec2(600, 600)]

    /// O, written here.
    static let centre: SIMD3<Double> = SIMD3(0, 0, 1.0)

    // MARK: The independent computation

    /// The picked mark and half size of a sprite kind, written here: tray 0.025, edge 0.03, designated 0.035, bright
    /// 0.058 (halo), plain 0.016, anchor 0.012; nil for kinds that are never targets.
    static func mark(_ kind: Kind) -> (mark: StarlightSurveyorsStarMark, half: Double)? {
        switch kind {
        case .trayMarker: return (.tray, 0.025)
        case .edgeMarker: return (.edge, 0.03)
        case .designatedStar: return (.designated, 0.035)
        case .brightStar: return (.bright, 0.058)
        case .plainStar: return (.plain, 0.016)
        case .anchor: return (.anchor, 0.012)
        default: return nil
        }
    }

    /// The distance between `a` and `b`.
    static func distance(_ a: Vec2, _ b: Vec2) -> Double {
        ((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot()
    }

    /// The star sprites of `snapshot` seen from `orbit`, in drawing order (from the public painter's order).
    static func stars(_ snapshot: Snapshot, _ orbit: Orbit) -> [StarlightSurveyorsElement] {
        var list: [StarlightSurveyorsElement] = []
        for element in StarlightSurveyorsSceneGeometry.paintOrder(snapshot.orbiting(orbit))
        where mark(element.kind) != nil {
            list.append(element)
        }
        return list
    }

    /// The star mark under `point`, written here: the last drawn within half size + 12 points.
    fileprivate static func expectedStar(_ point: Vec2, _ view: SurveyorsIndependentView,
                                         _ stars: [StarlightSurveyorsElement]) -> Target? {
        for element in stars.reversed() {
            guard let m = mark(element.kind), let p = view.project(element.centre) else { continue }
            if distance(point, p) <= m.half * view.scale(at: element.centre) + 12 { return .star(element.item, m.mark) }
        }
        return nil
    }

    /// Checkpoint `k`'s pip centre, written here: (−0.45 + (k + 0.5) · 1.4 / count, −0.002, −0.62).
    static func pipCentre(_ k: Int, _ snapshot: Snapshot) -> SIMD3<Double> {
        let count: Double = Double(snapshot.level.checkpoints.count)
        return SIMD3(-0.45 + (Double(k) + 0.5) * 1.4 / count, -0.002, -0.62)
    }

    /// A pip's radius, written here: min(0.06, 1.4 / (2 · count)) / 2.
    static func pipRadius(_ snapshot: Snapshot) -> Double {
        min(0.06, 1.4 / (2 * Double(snapshot.level.checkpoints.count))) / 2
    }

    /// The pip under `point`, written here: nearest hit centre, ties to the lower index.
    fileprivate static func expectedPip(_ point: Vec2, _ view: SurveyorsIndependentView,
                                        _ snapshot: Snapshot) -> Int? {
        var found: Int? = nil
        var nearest: Double = Double.infinity
        for k in 0..<snapshot.level.checkpoints.count {
            let c: SIMD3<Double> = pipCentre(k, snapshot)
            guard let p = view.project(c) else { continue }
            let d: Double = distance(point, p)
            if d <= pipRadius(snapshot) * view.scale(at: c) + 12 && d < nearest {
                nearest = d
                found = k
            }
        }
        return found
    }

    /// The dial segment under `point`, written here (research R3).
    fileprivate static func expectedDial(_ point: Vec2, _ view: SurveyorsIndependentView,
                                         _ snapshot: Snapshot) -> Int? {
        let n: Int = snapshot.level.zooms.count
        guard n > 0, let c = view.cast(point, planeY: -0.002) else { return nil }
        let w: Double = 12 / view.scale(at: SIMD3(-0.75, -0.002, -0.9))
        let r: Double = ((c.x + 0.75) * (c.x + 0.75) + (c.y + 0.9) * (c.y + 0.9)).squareRoot()
        guard r >= 0.14 - w && r <= 0.19 + w else { return nil }
        let degrees: Double = atan2(c.y + 0.9, c.x + 0.75) * 180 / Double.pi
        guard degrees >= 0 && degrees <= 180 else { return nil }
        let segment: Int = Int(((180 - degrees) / (180 / Double(n))).rounded(.down))
        return min(max(segment, 0), n - 1)
    }

    /// The lens under `point`, written here: later lenses first, within 0.004 + 12 points of the circle.
    fileprivate static func expectedLens(_ point: Vec2, _ view: SurveyorsIndependentView,
                                         _ snapshot: Snapshot) -> Int? {
        guard let c = view.cast(point, planeY: -0.002) else { return nil }
        let lenses: [StarlightSurveyorsLens] = snapshot.level.lenses
        var index: Int = lenses.count - 1
        while index >= 0 {
            let lens: StarlightSurveyorsLens = lenses[index]
            let lx: Double = 0.5 * Double(lens.x) / 256
            let lz: Double = 1.0 + 0.5 * Double(lens.y) / 256
            let radius: Double = 0.5 * Double(lens.radius) / 256
            let w: Double = 12 / view.scale(at: SIMD3(lx, -0.002, lz))
            let d: Double = ((c.x - lx) * (c.x - lx) + (c.y - lz) * (c.y - lz)).squareRoot()
            if abs(d - radius) <= 0.004 + w { return index }
            index -= 1
        }
        return nil
    }

    /// Whether `point` falls on the gauge plate (y = 0, x −1 … 1, z −1 … −0.5), written here.
    fileprivate static func onGauge(_ point: Vec2, _ view: SurveyorsIndependentView) -> Bool {
        guard let c = view.cast(point, planeY: 0) else { return false }
        return c.x >= -1 && c.x <= 1 && c.y >= -1 && c.y <= -0.5
    }

    /// Whether `point` falls on the plate with its rim or the bezel, written here.
    fileprivate static func onPlateOrBezel(_ point: Vec2, _ view: SurveyorsIndependentView) -> Bool {
        if let c = view.cast(point, planeY: 0), abs(c.x) <= 0.52, abs(c.y - 1) <= 0.52 { return true }
        if let c = view.cast(point, planeY: 0.002) {
            let r: Double = (c.x * c.x + (c.y - 1) * (c.y - 1)).squareRoot()
            if r >= 0.74 && r <= 0.80 { return true }
        }
        return false
    }

    /// Ring `ring`'s orientation at `pose`, written here from the kernel's sine table: Rz(z), Rz(z)·Ry(y),
    /// Rz(z)·Ry(y)·Rx(x).
    static func rotation(_ ring: Int, _ pose: StarlightSurveyorsPose) -> [[Double]] {
        let s: Double = Double(StarlightSurveyorsSky.scale)
        let cx: Double = Double(StarlightSurveyorsSky.cosine(pose.x)) / s
        let sx: Double = Double(StarlightSurveyorsSky.sine(pose.x)) / s
        let cy: Double = Double(StarlightSurveyorsSky.cosine(pose.y)) / s
        let sy: Double = Double(StarlightSurveyorsSky.sine(pose.y)) / s
        let cz: Double = Double(StarlightSurveyorsSky.cosine(pose.z)) / s
        let sz: Double = Double(StarlightSurveyorsSky.sine(pose.z)) / s
        var m: [[Double]] = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]
        if ring >= 1 { m = multiply(m, [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) }
        if ring >= 2 { m = multiply(m, [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) }
        return m
    }

    /// a · b for 3 × 3 matrices.
    static func multiply(_ a: [[Double]], _ b: [[Double]]) -> [[Double]] {
        var out: [[Double]] = [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
        for i in 0..<3 {
            for j in 0..<3 { out[i][j] = a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j] }
        }
        return out
    }

    /// Ring `ring`'s 360 centre-circle points at `pose` in the scene, written here: radius 1.06, 0.96, 0.86; the
    /// kernel vector m · (cos t, sin t, 0) · R mapped (x, y, z) → (x, z, y) around O.
    static func ringPoints(_ ring: Int, _ pose: StarlightSurveyorsPose) -> [SIMD3<Double>] {
        let radii: [Double] = [1.06, 0.96, 0.86]
        let m: [[Double]] = rotation(ring, pose)
        var points: [SIMD3<Double>] = []
        for k in 0..<360 {
            let t: Double = Double(k) * 2 * Double.pi / 360
            let lx: Double = cos(t) * radii[ring]
            let ly: Double = sin(t) * radii[ring]
            let kx: Double = m[0][0] * lx + m[0][1] * ly
            let ky: Double = m[1][0] * lx + m[1][1] * ly
            let kz: Double = m[2][0] * lx + m[2][1] * ly
            points.append(centre + SIMD3(kx, kz, ky))
        }
        return points
    }

    /// The distance from `point` to ring `ring`'s projected polyline and whether it is within reach, written here.
    fileprivate static func ringReach(_ ring: Int, _ point: Vec2, _ view: SurveyorsIndependentView,
                                      _ pose: StarlightSurveyorsPose) -> (distance: Double, hit: Bool)? {
        let world: [SIMD3<Double>] = ringPoints(ring, pose)
        var bestDistance: Double = Double.infinity
        var bestPoint: SIMD3<Double>? = nil
        for k in 0..<360 {
            let a3: SIMD3<Double> = world[k]
            let b3: SIMD3<Double> = world[(k + 1) % 360]
            guard let a = view.project(a3), let b = view.project(b3) else { continue }
            let ex: Double = b.x - a.x
            let ey: Double = b.y - a.y
            let l2: Double = ex * ex + ey * ey
            var u: Double = 0
            if l2 > 0 { u = min(max(((point.x - a.x) * ex + (point.y - a.y) * ey) / l2, 0), 1) }
            let d: Double = distance(point, Vec2(a.x + ex * u, a.y + ey * u))
            if d < bestDistance {
                bestDistance = d
                bestPoint = a3 + (b3 - a3) * u
            }
        }
        guard let q = bestPoint else { return nil }
        var tube: Double = 0.025
        if ring == 0, let q2 = view.project(q),
           let o2 = view.project(q + SurveyorsIndependentView.normal(q - centre) * 0.045) {
            if (point.x - q2.x) * (o2.x - q2.x) + (point.y - q2.y) * (o2.y - q2.y) > 0 { tube = 0.045 }
        }
        return (bestDistance, bestDistance <= tube * view.scale(at: q) + 12)
    }

    /// The ring under `point`, written here: nearest centre line, ties to the inner ring.
    fileprivate static func expectedRing(_ point: Vec2, _ view: SurveyorsIndependentView,
                                         _ pose: StarlightSurveyorsPose) -> StarlightSurveyorsAxis? {
        let axes: [StarlightSurveyorsAxis] = [.z, .y, .x]
        var found: StarlightSurveyorsAxis? = nil
        var nearest: Double = Double.infinity
        for ring in [2, 1, 0] {
            if let r = ringReach(ring, point, view, pose), r.hit, r.distance < nearest {
                nearest = r.distance
                found = axes[ring]
            }
        }
        return found
    }

    /// The pick of `point`, computed independently (clarification Q1).
    fileprivate static func expected(_ point: Vec2, _ view: SurveyorsIndependentView, _ snapshot: Snapshot,
                                     _ stars: [StarlightSurveyorsElement]) -> Target {
        if let star = expectedStar(point, view, stars) { return star }
        if let pip = expectedPip(point, view, snapshot) { return .pip(pip) }
        if let segment = expectedDial(point, view, snapshot) { return .dial(segment) }
        if onGauge(point, view) { return .empty }
        if let lens = expectedLens(point, view, snapshot) { return .lens(lens) }
        if onPlateOrBezel(point, view) { return .empty }
        if let axis = expectedRing(point, view, snapshot.pose) { return .ring(axis) }
        return .empty
    }

    // MARK: Fixtures

    /// The snapshot of `play` (crystal settled when won).
    static func snapshot(_ play: Play, number: Int) -> Snapshot {
        Snapshot(play: play, crystalFraction: play.stage == .won ? 1 : 0, levelNumber: number, time: 0)
    }

    /// `play` after each of `actions` the kernel accepts (refused ones skipped).
    static func applying(_ play: Play, _ actions: [StarlightSurveyorsAction]) -> Play {
        var current: Play = play
        for action in actions {
            if let next = Core.after(current, action) { current = next }
        }
        return current
    }

    /// `level` with its start pose moved to (x, y, z) (the "start wins" rule not applied).
    static func posed(_ level: Level, _ x: Int, _ y: Int, _ z: Int) throws -> Level {
        try Level(id: level.id, seed: level.seed, difficulty: level.difficulty, stars: level.stars,
                  lenses: level.lenses, near: level.near, zooms: level.zooms, zoom: level.zoom, start: (x, y, z),
                  turnable: level.turnable, checkpoints: level.checkpoints, budget: level.budget,
                  tutorial: level.tutorial, refusingStartWin: false)
    }

    /// The first manifest number of each difficulty band 1 … 5.
    static func bandNumbers() -> [Int] {
        var numbers: [Int] = []
        for band in 1...5 {
            for entry in StarlightSurveyorsManifest.entries where entry.band == band {
                numbers.append(entry.number)
                break
            }
        }
        return numbers
    }

    /// Every snapshot of the seeded cases: per band its opening, a seeded walk of legal actions and its committed
    /// solution; two seeded fixture levels with one turnable gimbal (opening and committed known sequence); posed
    /// levels with the inner ring edge-on (x = 90°), the middle ring nearly edge-on (y = 85°) and a tilted pose.
    static func snapshots() throws -> [Snapshot] {
        var list: [Snapshot] = []
        var random: SeededRandom = SeededRandom(seed: seed &+ 7)
        var first: Level? = nil
        for number in bandNumbers() {
            let level: Level = try Core.level(number: number)
            if first == nil { first = level }
            let opening: Play = try Core.freshPlay(of: level)
            list.append(snapshot(opening, number: number))
            var walk: Play = opening
            let moves: Int = random.int(2...6)
            for _ in 0..<moves {
                let legal: [StarlightSurveyorsAction] = Core.legalActions(walk)
                guard !legal.isEmpty else { break }
                walk = applying(walk, [legal[random.int(0...(legal.count - 1))]])
            }
            list.append(snapshot(walk, number: number))
            let solved: Play = applying(opening, try Core.generated(number: number).solution.actions + [.commit])
            list.append(snapshot(solved, number: number))
        }
        var single: Int = 0
        for fixture in StarlightSurveyorsFixture.all(count: 40) where fixture.level.turnable.count == 1 && single < 2 {
            single += 1
            let opening: Play = try Core.freshPlay(of: fixture.level)
            list.append(snapshot(opening, number: 1))
            var actions: [StarlightSurveyorsAction] = []
            for step in fixture.steps {
                switch step {
                case .turn(let axis, let s): actions.append(.turn(axis, s))
                case .zoom(let s): actions.append(.zoom(s))
                case .lock: actions.append(.lock)
                }
            }
            list.append(snapshot(applying(opening, actions + [.commit]), number: 1))
        }
        let base: Level = try #require(first)
        let poses: [(Int, Int, Int)] = [(18, 0, 0), (0, 17, 0), (9, -12, 30)]
        for pose in poses {
            list.append(snapshot(try Core.freshPlay(of: try posed(base, pose.0, pose.1, pose.2)), number: 1))
        }
        return list
    }

    /// A random orbit within bounds (the authored view or a corner one time in ten each).
    static func orbit(_ random: inout SeededRandom) -> Orbit {
        let roll: Int = random.int(0...9)
        if roll == 0 { return .authored }
        if roll == 1 { return Orbit.corners[random.int(0...3)] }
        let yaw: Double = Orbit.yawRange.lowerBound
            + random.double() * (Orbit.yawRange.upperBound - Orbit.yawRange.lowerBound)
        let pitch: Double = Orbit.pitchRange.lowerBound
            + random.double() * (Orbit.pitchRange.upperBound - Orbit.pitchRange.lowerBound)
        return Orbit(yaw: yaw, pitch: pitch)
    }

    /// `p` moved by up to `spread` points either way.
    static func jitter(_ p: Vec2, _ spread: Double, _ random: inout SeededRandom) -> Vec2 {
        Vec2(p.x + (random.double() * 2 - 1) * spread, p.y + (random.double() * 2 - 1) * spread)
    }

    /// The name of a target's kind.
    static func kind(_ target: Target) -> String {
        switch target {
        case .empty: return "empty"
        case .star: return "star"
        case .lens: return "lens"
        case .ring: return "ring"
        case .pip: return "pip"
        case .dial: return "dial"
        }
    }

    // MARK: Picking

    /// 500 seeded cases: pick, centre, gauge point and dial segment equal the independent computation.
    @Test func fiveHundredSeededCasesEqualAnIndependentComputation() throws {
        let snapshots: [Snapshot] = try Self.snapshots()
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var kinds: [String: Int] = [:]
        var marks: Set<String> = []
        var corners: Int = 0
        for index in 0..<500 {
            let snapshot: Snapshot = snapshots[random.int(0...(snapshots.count - 1))]
            let size: Vec2 = Self.sizes[random.int(0...(Self.sizes.count - 1))]
            let orbit: Orbit = Self.orbit(&random)
            if Orbit.corners.contains(orbit) { corners += 1 }
            let camera: StarlightSurveyorsViewCamera = orbit.camera(aspect: size.x / size.y)
            let view: SurveyorsIndependentView = SurveyorsIndependentView(camera: camera, size: size)
            let stars: [StarlightSurveyorsElement] = Self.stars(snapshot, orbit)
            var point: Vec2 = Vec2(random.double() * size.x, random.double() * size.y)
            switch random.int(0...7) {
            case 0:
                if !stars.isEmpty {
                    let element: StarlightSurveyorsElement = stars[random.int(0...(stars.count - 1))]
                    let half: Double = Self.mark(element.kind)?.half ?? 0
                    if let p = view.project(element.centre) {
                        point = Self.jitter(p, half * view.scale(at: element.centre) + 16, &random)
                    }
                }
            case 1:
                let k: Int = random.int(0...(snapshot.level.checkpoints.count - 1))
                let c: SIMD3<Double> = Self.pipCentre(k, snapshot)
                if let p = view.project(c) {
                    point = Self.jitter(p, Self.pipRadius(snapshot) * view.scale(at: c) + 16, &random)
                }
            case 2:
                let angle: Double = random.double() * Double.pi
                let r: Double = 0.12 + random.double() * 0.09
                let c: SIMD3<Double> = SIMD3(-0.75 + r * cos(angle), -0.002, -0.9 + r * sin(angle))
                if let p = view.project(c) { point = Self.jitter(p, 3, &random) }
            case 3:
                let lenses: [StarlightSurveyorsLens] = snapshot.level.lenses
                let lens: StarlightSurveyorsLens = lenses[random.int(0...(lenses.count - 1))]
                let angle: Double = random.double() * 2 * Double.pi
                let r: Double = 0.5 * Double(lens.radius) / 256 + (random.double() * 2 - 1) * 0.02
                let c: SIMD3<Double> = SIMD3(0.5 * Double(lens.x) / 256 + r * cos(angle), -0.002,
                                             1.0 + 0.5 * Double(lens.y) / 256 + r * sin(angle))
                if let p = view.project(c) { point = Self.jitter(p, 3, &random) }
            case 4, 5:
                let ring: Int = random.int(0...2)
                let points: [SIMD3<Double>] = Self.ringPoints(ring, snapshot.pose)
                if let p = view.project(points[random.int(0...359)]) { point = Self.jitter(p, 22, &random) }
            case 6:
                point = Vec2(-0.2 * size.x + random.double() * 1.4 * size.x,
                             -0.2 * size.y + random.double() * 1.4 * size.y)
            default:
                break
            }
            let want: Target = Self.expected(point, view, snapshot, stars)
            let got: Target = Picker.pick(point, viewSize: size, snapshot: snapshot, orbit: orbit)
            #expect(got == want, "case \(index): \(point) in \(size) at \(orbit), level \(snapshot.level.id)")
            kinds[Self.kind(want), default: 0] += 1
            if case .star(_, let m) = want { marks.insert("\(m)") }
            let p: Vec2 = try #require(view.project(Self.centre))
            let gotCentre: Vec2 = try #require(Picker.centre(viewSize: size, orbit: orbit))
            #expect(Self.distance(p, gotCentre) < 1e-6, "case \(index) centre")
            if let c = view.cast(point, planeY: -0.002) {
                let g: SIMD2<Double> = try #require(Picker.gaugePoint(point, viewSize: size, orbit: orbit))
                #expect(abs(g.x - c.x) < 1e-6 && abs(g.y - c.y) < 1e-6, "case \(index) gauge point")
            }
            let segment: Int? = Picker.dialSegment(point, viewSize: size, snapshot: snapshot, orbit: orbit)
            #expect(segment == Self.expectedDial(point, view, snapshot), "case \(index) dial segment")
        }
        for name in ["empty", "star", "lens", "ring", "pip", "dial"] {
            #expect((kinds[name] ?? 0) >= 10, "\(name): \(kinds[name] ?? 0)")
        }
        #expect(marks.count >= 3, "marks \(marks)")
        #expect(corners >= 10, "corner orbits: \(corners)")
    }

    /// Overlapping targets follow the reverse painter's order: a star drawn on a lens ring or the plate wins at its
    /// centre; a lens ring away from the stars wins over the plate; ring parts behind the plate and the bezel are
    /// hidden (empty space) although they lie within a ring's reach.
    @Test func overlappingTargetsFollowTheReversePaintersOrder() throws {
        let snapshots: [Snapshot] = try Self.snapshots()
        let size: Vec2 = Vec2(844, 390)
        let orbits: [Orbit] = [Orbit.authored] + Orbit.corners
        var starsOverPlate: Int = 0
        var lensesSeen: Int = 0
        var hidden: Int = 0
        for snapshot in snapshots {
            for orbit in orbits {
                let camera: StarlightSurveyorsViewCamera = orbit.camera(aspect: size.x / size.y)
                let view: SurveyorsIndependentView = SurveyorsIndependentView(camera: camera, size: size)
                let stars: [StarlightSurveyorsElement] = Self.stars(snapshot, orbit)
                for element in stars where element.kind != .anchor {
                    guard let p = view.project(element.centre), Self.onPlateOrBezel(p, view) else { continue }
                    let got: Target = Picker.pick(p, viewSize: size, snapshot: snapshot, orbit: orbit)
                    #expect(Self.kind(got) == "star", "\(snapshot.level.id) star \(element.item): \(got)")
                    #expect(got == Self.expectedStar(p, view, stars), "\(snapshot.level.id) topmost star")
                    starsOverPlate += 1
                }
                for (index, lens) in snapshot.level.lenses.enumerated() {
                    let r: Double = 0.5 * Double(lens.radius) / 256
                    for k in 0..<8 {
                        let t: Double = Double(k) * Double.pi / 4
                        let c: SIMD3<Double> = SIMD3(0.5 * Double(lens.x) / 256 + r * cos(t), -0.002,
                                                     1.0 + 0.5 * Double(lens.y) / 256 + r * sin(t))
                        guard let p = view.project(c), Self.expectedStar(p, view, stars) == nil else { continue }
                        let got: Target = Picker.pick(p, viewSize: size, snapshot: snapshot, orbit: orbit)
                        guard case .lens(let picked) = got else {
                            Issue.record("\(snapshot.level.id) lens \(index): \(got)")
                            continue
                        }
                        #expect(picked >= index, "a later lens or this one wins")
                        lensesSeen += 1
                    }
                }
                for ring in 0..<3 {
                    let points: [SIMD3<Double>] = Self.ringPoints(ring, snapshot.pose)
                    var k: Int = 0
                    while k < 360 {
                        defer { k += 5 }
                        guard let p = view.project(points[k]), Self.onPlateOrBezel(p, view),
                              Self.expectedStar(p, view, stars) == nil,
                              Self.expectedLens(p, view, snapshot) == nil else { continue }
                        let reach: (distance: Double, hit: Bool)? = Picker.ringDistance(
                            ring, p, viewSize: size, pose: snapshot.pose,
                            camera: try #require(Picker.camera(viewSize: size, orbit: orbit)))
                        #expect(reach?.hit == true, "on the centre line")
                        #expect(Picker.pick(p, viewSize: size, snapshot: snapshot, orbit: orbit) == .empty,
                                "\(snapshot.level.id) ring \(ring) sample \(k) is hidden")
                        hidden += 1
                    }
                }
            }
        }
        #expect(starsOverPlate >= 20, "stars over the plate: \(starsOverPlate)")
        #expect(lensesSeen >= 20, "lens ring points: \(lensesSeen)")
        #expect(hidden >= 20, "hidden ring samples: \(hidden)")
    }

    /// Rings seen edge-on (the inner ring at x = 90°, the middle ring at y = 85°) are still picked along their
    /// projected line; overlapping rings go to the nearest centre line.
    @Test func ringsSeenEdgeOnArePicked() throws {
        let base: Level = try Core.level(number: Self.bandNumbers()[0])
        let size: Vec2 = Vec2(844, 390)
        let orbits: [Orbit] = [Orbit.authored] + Orbit.corners
        var edgeOn: Int = 0
        for (ring, pose) in [(2, (18, 0, 0)), (1, (0, 17, 0))] {
            let snapshot: Snapshot = Self.snapshot(try Core.freshPlay(of: try Self.posed(base, pose.0, pose.1,
                                                                                          pose.2)), number: 1)
            let axis: StarlightSurveyorsAxis = ring == 2 ? .x : .y
            for orbit in orbits {
                let camera: StarlightSurveyorsViewCamera = orbit.camera(aspect: size.x / size.y)
                let view: SurveyorsIndependentView = SurveyorsIndependentView(camera: camera, size: size)
                let stars: [StarlightSurveyorsElement] = Self.stars(snapshot, orbit)
                let points: [SIMD3<Double>] = Self.ringPoints(ring, snapshot.pose)
                var k: Int = 0
                while k < 360 {
                    defer { k += 10 }
                    guard let p = view.project(points[k]) else { continue }
                    let want: Target = Self.expected(p, view, snapshot, stars)
                    let got: Target = Picker.pick(p, viewSize: size, snapshot: snapshot, orbit: orbit)
                    #expect(got == want, "ring \(ring) sample \(k) at \(orbit)")
                    if got == .ring(axis) { edgeOn += 1 }
                }
            }
        }
        #expect(edgeOn >= 20, "edge-on samples picked: \(edgeOn)")
        // Overlapping rings at the start pose (all in the plate's plane): a point between the outer and middle centre
        // lines goes to the nearer.
        let flat: Snapshot = Self.snapshot(try Core.freshPlay(of: try Self.posed(base, 0, 0, 0)), number: 1)
        let camera: StarlightSurveyorsViewCamera = Orbit.authored.camera(aspect: size.x / size.y)
        let view: SurveyorsIndependentView = SurveyorsIndependentView(camera: camera, size: size)
        for x in [-1.03, -0.99, 0.99, 1.03] {
            let p: Vec2 = try #require(view.project(SIMD3(x, 0, 1.0)))
            let got: Target = Picker.pick(p, viewSize: size, snapshot: flat, orbit: .authored)
            #expect(got == (abs(x) > 1.01 ? .ring(.z) : .ring(.y)), "x \(x): \(got)")
        }
    }

    /// The gaps between dial segments are split between their neighbours; the drawn segment centres pick their
    /// segment; the widened radii bound the dial.
    @Test func dialGapsAreSplitBetweenNeighbours() throws {
        let snapshots: [Snapshot] = try Self.snapshots()
        let orbits: [Orbit] = [Orbit.authored] + Orbit.corners
        var gaps: Int = 0
        for snapshot in snapshots {
            let n: Int = snapshot.level.zooms.count
            let step: Double = Double.pi / Double(n)
            for size in [Vec2(390, 844), Vec2(1000, 400)] {
                for orbit in orbits {
                    let camera: StarlightSurveyorsViewCamera = orbit.camera(aspect: size.x / size.y)
                    let view: SurveyorsIndependentView = SurveyorsIndependentView(camera: camera, size: size)
                    for i in 0..<max(n - 1, 0) {
                        let boundary: Double = Double.pi - Double(i + 1) * step
                        for side in [0.03, -0.03] {
                            let t: Double = boundary + side * step
                            let c: SIMD3<Double> = SIMD3(-0.75 + 0.165 * cos(t), -0.002, -0.9 + 0.165 * sin(t))
                            let p: Vec2 = try #require(view.project(c))
                            let segment: Int? = Picker.dialSegment(p, viewSize: size, snapshot: snapshot,
                                                                   orbit: orbit)
                            #expect(segment == (side > 0 ? i : i + 1), "gap \(i) side \(side) at \(orbit)")
                            gaps += 1
                        }
                    }
                    for i in 0..<n {
                        let c: SIMD3<Double> = StarlightSurveyorsSceneGeometry.zoomCentre(i, snapshot)
                        let p: Vec2 = try #require(view.project(c))
                        #expect(Picker.dialSegment(p, viewSize: size, snapshot: snapshot, orbit: orbit) == i)
                    }
                    let up: Double = Double.pi / 2
                    let far: Vec2 = try #require(view.project(SIMD3(-0.75 + 0.6 * cos(up), -0.002,
                                                                     -0.9 + 0.6 * sin(up))))
                    #expect(Picker.dialSegment(far, viewSize: size, snapshot: snapshot, orbit: orbit) == nil)
                    let below: Vec2 = try #require(view.project(SIMD3(-0.75, -0.002, -0.95)))
                    #expect(Picker.dialSegment(below, viewSize: size, snapshot: snapshot, orbit: orbit) == nil)
                }
            }
        }
        #expect(gaps >= 40, "gap points: \(gaps)")
    }

    /// Of several pips within reach the nearest centre wins, ties to the lower index (a small view makes the pips'
    /// reaches overlap).
    @Test func pipsGoToTheNearestCentreTiesToTheLowerIndex() throws {
        let snapshots: [Snapshot] = try Self.snapshots()
        let size: Vec2 = Vec2(120, 120)
        var overlaps: Int = 0
        var ties: Int = 0
        for snapshot in snapshots where snapshot.level.checkpoints.count >= 2 {
            for orbit in [Orbit.authored] + Orbit.corners {
                let camera: StarlightSurveyorsViewCamera = try #require(Picker.camera(viewSize: size, orbit: orbit))
                let view: SurveyorsIndependentView = SurveyorsIndependentView(camera: camera, size: size)
                for k in 0..<(snapshot.level.checkpoints.count - 1) {
                    let a: Vec2 = try #require(view.project(Self.pipCentre(k, snapshot)))
                    let b: Vec2 = try #require(view.project(Self.pipCentre(k + 1, snapshot)))
                    for share in [0.45, 0.55] {
                        let p: Vec2 = Vec2(a.x + (b.x - a.x) * share, a.y + (b.y - a.y) * share)
                        let got: Int? = Picker.pickPip(p, viewSize: size, snapshot: snapshot, camera: camera)
                        #expect(got == Self.expectedPip(p, view, snapshot), "pips \(k), \(k + 1) share \(share)")
                        if got != nil {
                            overlaps += 1
                            #expect(got == (share < 0.5 ? k : k + 1), "the nearer centre")
                        }
                    }
                    // The midpoint is a tie up to rounding: judged on the picker's own projected centres, an equal
                    // distance goes to the lower index.
                    let pa: Vec2 = try #require(Picker.viewPoint(Self.pipCentre(k, snapshot), viewSize: size,
                                                                 camera: camera))
                    let pb: Vec2 = try #require(Picker.viewPoint(Self.pipCentre(k + 1, snapshot), viewSize: size,
                                                                 camera: camera))
                    let middle: Vec2 = Vec2((pa.x + pb.x) / 2, (pa.y + pb.y) / 2)
                    let tie: Int? = Picker.pickPip(middle, viewSize: size, snapshot: snapshot, camera: camera)
                    let da: Double = Picker.distance(middle, pa)
                    let db: Double = Picker.distance(middle, pb)
                    if da == db { ties += 1 }
                    #expect(tie == (da <= db ? k : k + 1), "pips \(k), \(k + 1): ties to the lower index")
                }
            }
        }
        #expect(overlaps >= 10, "overlapping pip points: \(overlaps)")
        print("StarlightSurveyorsPicker: \(ties) exact pip ties")
    }

    /// Unusable input is empty space: non-finite points, sizes that are not finite and positive; the reading points
    /// are nil.
    @Test func unusableInputIsEmptySpace() throws {
        let snapshot: Snapshot = try Self.snapshots()[0]
        let good: Vec2 = Vec2(390, 844)
        let points: [Vec2] = [Vec2(Double.nan, 10), Vec2(10, Double.infinity), Vec2(-Double.infinity, Double.nan)]
        for point in points {
            #expect(Picker.pick(point, viewSize: good, snapshot: snapshot, orbit: .authored) == .empty)
            #expect(Picker.gaugePoint(point, viewSize: good, orbit: .authored) == nil)
            #expect(Picker.dialSegment(point, viewSize: good, snapshot: snapshot, orbit: .authored) == nil)
        }
        let sizes: [Vec2] = [Vec2(0, 844), Vec2(390, 0), Vec2(-390, 844), Vec2(Double.nan, 844),
                             Vec2(390, Double.infinity)]
        for size in sizes {
            #expect(Picker.pick(Vec2(195, 422), viewSize: size, snapshot: snapshot, orbit: .authored) == .empty)
            #expect(Picker.centre(viewSize: size, orbit: .authored) == nil)
            #expect(Picker.gaugePoint(Vec2(195, 422), viewSize: size, orbit: .authored) == nil)
            #expect(Picker.dialSegment(Vec2(195, 422), viewSize: size, snapshot: snapshot, orbit: .authored) == nil)
        }
        #expect(Picker.allowance == 12 && Picker.ringSamples == 360 && Picker.toothReach == 0.045)
    }

    /// The ring sampling cost, measured once: 60 picks of points on the rings (three rings of 360 chords each) are
    /// timed and the per-pick cost printed with the bound for 500 picks; nothing is asserted on time.
    @Test func ringSamplingCostIsMeasuredOnce() throws {
        let snapshot: Snapshot = try Self.snapshots()[0]
        let size: Vec2 = Vec2(844, 390)
        let camera: StarlightSurveyorsViewCamera = Orbit.authored.camera(aspect: size.x / size.y)
        let view: SurveyorsIndependentView = SurveyorsIndependentView(camera: camera, size: size)
        let points: [SIMD3<Double>] = Self.ringPoints(0, snapshot.pose)
        var targets: [Vec2] = []
        for k in 0..<60 { targets.append(try #require(view.project(points[k * 6]))) }
        let clock: ContinuousClock = ContinuousClock()
        var rings: Int = 0
        let elapsed: Duration = clock.measure {
            for p in targets {
                if case .ring = Picker.pick(p, viewSize: size, snapshot: snapshot, orbit: .authored) { rings += 1 }
            }
        }
        let seconds: Double = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) * 1e-18
        let perPick: Double = seconds / 60
        print("StarlightSurveyorsPicker: \(perPick * 1e6) µs per pick (1 080 chords); 500 picks ≈ \(perPick * 500) s")
        #expect(rings >= 30, "points on the outer ring pick a ring: \(rings)")
    }

    // MARK: Sweep

    /// The sweep's sum of folded bearing changes, written here: bearings by atan2 with y up, changes folded by adding
    /// or removing a whole turn, the dead zone restarting from the next outside point.
    static func expectedSwept(_ centre: Vec2, _ path: [Vec2]) -> Double {
        var total: Double = 0
        var last: Double? = nil
        for p in path {
            let dx: Double = p.x - centre.x
            let dy: Double = centre.y - p.y
            if (dx * dx + dy * dy).squareRoot() < 24 {
                last = nil
                continue
            }
            let now: Double = atan2(dy, dx)
            if let before = last {
                var change: Double = now - before
                if change > Double.pi { change -= 2 * Double.pi }
                if change <= -Double.pi { change += 2 * Double.pi }
                total += change
            }
            last = now
        }
        return total
    }

    /// 500 seeded sweeps equal the independent sum; the steps are trunc(swept / 15°).
    @Test func fiveHundredSeededSweepsEqualAnIndependentSum() {
        var random: SeededRandom = SeededRandom(seed: Self.seed &+ 1)
        var beyondCircle: Int = 0
        var throughDeadZone: Int = 0
        var negative: Int = 0
        for index in 0..<500 {
            let centre: Vec2 = Vec2(100 + random.double() * 600, 100 + random.double() * 600)
            var angle: Double = random.double() * 2 * Double.pi
            let rate: Double = (random.double() * 2 - 1) * 0.6
            var path: [Vec2] = []
            let count: Int = random.int(2...40)
            for _ in 0..<count {
                angle += rate + (random.double() * 2 - 1) * 0.2
                let radius: Double = random.int(0...9) == 0 ? random.double() * 23 : 30 + random.double() * 200
                path.append(Vec2(centre.x + radius * cos(angle), centre.y - radius * sin(angle)))
            }
            var sweep: Sweep = Sweep(centre: centre, start: path[0])
            var sawDead: Bool = false
            for p in path.dropFirst() {
                sweep = sweep.advanced(to: p)
                if Sweep.bearing(p, centre: centre) == nil { sawDead = true }
            }
            let want: Double = Self.expectedSwept(centre, path)
            #expect(abs(sweep.swept - want) < 1e-9, "sweep \(index)")
            #expect(sweep.steps == Int((want / (15 * Double.pi / 180)).rounded(.towardZero)), "sweep \(index) steps")
            if abs(want) > 2 * Double.pi { beyondCircle += 1 }
            if sawDead { throughDeadZone += 1 }
            if want < 0 { negative += 1 }
        }
        #expect(beyondCircle >= 10, "beyond one circle: \(beyondCircle)")
        #expect(throughDeadZone >= 50, "through the dead zone: \(throughDeadZone)")
        #expect(negative >= 100, "clockwise: \(negative)")
    }

    /// Bearings, unwrapping past a circle, the dead zone and truncation toward zero, by hand.
    @Test func sweepsUnwrapAndRespectTheDeadZone() {
        let centre: Vec2 = Vec2(200, 300)
        #expect(Sweep.detent == 15 * Double.pi / 180 && Sweep.deadZone == 24)
        #expect(Sweep.bearing(Vec2(300, 300), centre: centre) == 0)
        #expect(abs((Sweep.bearing(Vec2(200, 200), centre: centre) ?? 0) - Double.pi / 2) < 1e-12, "up is +90°")
        #expect(Sweep.bearing(Vec2(223, 300), centre: centre) == nil, "inside the dead zone")
        #expect(Sweep.bearing(Vec2(224, 300), centre: centre) != nil, "24 points out is outside")
        #expect(Sweep.bearing(Vec2(Double.nan, 0), centre: centre) == nil)
        // More than a turn counter-clockwise in 5° moves: 460° → 30 steps.
        var sweep: Sweep = Sweep(centre: centre, start: Vec2(300, 300))
        for k in 1...92 {
            let t: Double = Double(k) * 5 * Double.pi / 180
            sweep = sweep.advanced(to: Vec2(200 + 100 * cos(t), 300 - 100 * sin(t)))
        }
        #expect(abs(sweep.swept - 460 * Double.pi / 180) < 1e-9 && sweep.steps == 30, "\(sweep.swept)")
        // Clockwise 44°: −2 steps (toward zero), and 14° either way is 0 steps.
        var clockwise: Sweep = Sweep(centre: centre, start: Vec2(300, 300))
        for k in 1...4 {
            let t: Double = -Double(k) * 11 * Double.pi / 180
            clockwise = clockwise.advanced(to: Vec2(200 + 100 * cos(t), 300 - 100 * sin(t)))
        }
        #expect(clockwise.steps == -2, "\(clockwise.swept)")
        let small: Sweep = Sweep(centre: centre, start: Vec2(300, 300))
            .advanced(to: Vec2(200 + 100 * cos(-0.244), 300 - 100 * sin(-0.244)))
        #expect(small.steps == 0, "14° clockwise is no step")
        // Through the dead zone: the move into it adds nothing and the next outside point restarts from itself.
        let through: Sweep = Sweep(centre: centre, start: Vec2(300, 300))
            .advanced(to: Vec2(205, 300))
            .advanced(to: Vec2(200, 200))
        #expect(through.swept == 0, "a jump through the centre adds nothing")
        let after: Sweep = through.advanced(to: Vec2(100, 300))
        #expect(abs(after.swept - Double.pi / 2) < 1e-12, "then continues from its own bearing")
        // A start inside the dead zone counts from the first point outside.
        let late: Sweep = Sweep(centre: centre, start: Vec2(201, 301))
            .advanced(to: Vec2(300, 300))
            .advanced(to: Vec2(200, 200))
        #expect(abs(late.swept - Double.pi / 2) < 1e-12)
        #expect(Sweep(centre: centre, start: Vec2(300, 300)).advanced(to: Vec2(Double.nan, 1)).swept == 0)
        // A half turn folds to +180°, never −180°.
        let half: Sweep = Sweep(centre: centre, start: Vec2(300, 300)).advanced(to: Vec2(100, 300))
        #expect(half.swept == Double.pi, "\(half.swept)")
    }

    // MARK: Pinch

    /// Pinch decisions (band, mean travel, smallest start) and steps (trunc(ln ratio / ln 1.25)).
    @Test func pinchDecisionsAndSteps() {
        #expect(Pinch.factor == 1.25 && Pinch.band == 0.8...1.25 && Pinch.smallestStart == 10)
        typealias Case = (d0: Double, d: Double, travel: Double, want: Pinch.Decision)
        let cases: [Case] = [
            (100, 130, 5, .pinch), (100, 79, 15.9, .pinch), (100, 125, 0, .undecided), (100, 80, 0, .undecided),
            (100, 110, 5, .undecided), (100, 110, 16, .orbit), (100, 130, 16, .orbit), (100, 300, 40, .orbit),
            (9.9, 9.9, 0, .orbit), (5, 100, 0, .orbit), (10, 13, 0, .pinch), (10, 12, 0, .undecided),
            (Double.nan, 100, 0, .undecided), (100, Double.nan, 0, .undecided), (100, 130, Double.infinity, .undecided),
            (100, 130, -1, .undecided),
        ]
        for c in cases {
            #expect(Pinch.decide(startDistance: c.d0, distance: c.d, meanTravel: c.travel) == c.want, "\(c)")
        }
        let ratios: [(Double, Int)] = [(1.0, 0), (1.2, 0), (1.3, 1), (1.6, 2), (2.0, 3), (0.85, 0), (0.75, -1),
                                       (0.6, -2), (0.3, -5), (0, 0), (-1, 0), (Double.nan, 0), (Double.infinity, 0)]
        for (ratio, want) in ratios {
            #expect(Pinch.steps(ratio: ratio) == want, "ratio \(ratio)")
        }
        var random: SeededRandom = SeededRandom(seed: Self.seed &+ 2)
        for _ in 0..<200 {
            let ratio: Double = 0.2 + random.double() * 4
            let want: Int = Int((log(ratio) / log(1.25)).rounded(.towardZero))
            #expect(Pinch.steps(ratio: ratio) == want, "ratio \(ratio)")
        }
    }
}
