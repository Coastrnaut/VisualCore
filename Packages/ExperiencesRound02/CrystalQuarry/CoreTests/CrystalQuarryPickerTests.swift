// CrystalQuarryPickerTests — feature 534 (R02-G24-04) T-R02G2404-003 (FR-R02G2404-001, 002, 007; SC-R02G2404-001;
// clarifications Q1, Q2; research R1–R5). The analytic picker and the stroke classifier against an independent
// computation written here (a pinhole view of the camera's eye, target, field of view and aspect with +z up, never the
// picker's or the geometry's projection code; the fit rule, cell centres, lift, drawing orders, gem radii, gauge plate,
// lattice conversion, clipping, angle sectors and nearest plane restated): 500 seeded cases (seed 2_524) over catalog
// levels of several sizes (opening, planned with lifts, committed at f = 0.4 and 1) and the geometry tests' 12 × 10
// extremes, seven view sizes (aspects 0.4 … 2.5) and orbits within bounds, corners included; lifted pieces and gems
// drawn over cells; the gem allowance of 12 points; the gauges as empty space; unusable input as empty space; the
// lattice conversion at every orbit; 500 seeded strokes; the 5° ambiguity bands; sector centres both ways; nearest
// planes with ties to the lower k; missing directions; segments off the slab and clipped. Host-run (`swift test`);
// explicit types, plain loops (CI type-check rule), short runs.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import CrystalQuarryCore

/// An independent pinhole view of a camera (see the file header).
private struct QuarryIndependentView {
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

    /// The view of `camera` in a view of `size` points (right horizontal, up toward +z).
    init(camera: CrystalQuarryCamera, size: Vec2) {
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

    /// A world extent `e` at `c` in view points.
    func extent(_ e: Double, at c: SIMD3<Double>) -> Double {
        e / (Self.dot(c - eye, forward) * tanHalf) * size.y / 2
    }
}

/// The picker's and the stroke classifier's tests (see the file header).
@Suite struct CrystalQuarryPickerTests {
    /// The picker.
    typealias Picker = CrystalQuarryPicker
    /// A pick target.
    typealias Target = CrystalQuarryPickTarget
    /// A view orbit.
    typealias Orbit = CrystalQuarryViewOrbit
    /// A scene snapshot.
    typealias Snapshot = CrystalQuarrySceneSnapshot
    /// A cell.
    typealias Cell = CrystalQuarryCell
    /// A stroke.
    typealias Stroke = CrystalQuarryStroke
    /// The geometry tests' builders (the extremes and the catalog plays).
    typealias Builders = CrystalQuarrySceneGeometryTests

    /// The seed of the seeded tests.
    static let seed: UInt64 = 2_524

    /// The catalog levels checked (several sizes).
    static let levelNumbers: [Int] = [1, 21, 41, 61, 81, 100]

    /// The view sizes checked (aspects 0.4 … 2.5).
    static let sizes: [Vec2] = [Vec2(390, 844), Vec2(844, 390), Vec2(768, 1024), Vec2(1024, 768), Vec2(320, 800),
                                Vec2(1000, 400), Vec2(600, 600)]

    // MARK: The independent computation

    /// The fit scale, written here: min(1.9 / W, 1.5 / H).
    static func scale(_ snapshot: Snapshot) -> Double {
        min(1.9 / Double(snapshot.level.width), 1.5 / Double(snapshot.level.height))
    }

    /// Whether `cell` lies in a lifted piece, written here from the report's pieces and lifted names.
    static func lifted(_ cell: Cell, _ snapshot: Snapshot) -> Bool {
        snapshot.report.lifted.contains(snapshot.report.pieces[cell.row][cell.column])
    }

    /// The lift, written here: 0.45 · f after a commit (won, failed, result), else 0.05.
    static func lift(_ snapshot: Snapshot) -> Double {
        let committed: Bool = snapshot.stage == .won || snapshot.stage == .failed || snapshot.stage == .result
        return committed ? 0.45 * snapshot.liftFraction : 0.05
    }

    /// `cell`'s front-face centre at its drawn height, written here:
    /// ((c + 0.5 − W/2)·s, −0.2, 0.1 + (H − r − 0.5)·s + lift when lifted).
    static func front(_ cell: Cell, _ snapshot: Snapshot) -> SIMD3<Double> {
        let s: Double = scale(snapshot)
        let w: Double = Double(snapshot.level.width)
        let h: Double = Double(snapshot.level.height)
        let raise: Double = lifted(cell, snapshot) ? lift(snapshot) : 0
        return SIMD3((Double(cell.column) + 0.5 - w / 2) * s, -0.2,
                     0.1 + (h - Double(cell.row) - 0.5) * s + raise)
    }

    /// Node `node`'s gem centre, written here: 0.006 in front of its cell's front face.
    static func gem(_ node: Int, _ snapshot: Snapshot) -> SIMD3<Double> {
        front(snapshot.level.nodes[node].cell, snapshot) + SIMD3(0, -0.006, 0)
    }

    /// Node `node`'s drawn gem radius, written here: 0.32·s (target), 0.3·s (critical ring), 0.14·s (plain).
    static func radius(_ node: Int, _ snapshot: Snapshot) -> Double {
        let share: Double
        switch snapshot.level.nodes[node].kind {
        case .target: share = 0.32
        case .critical: share = 0.3
        case .plain: share = 0.14
        }
        return share * scale(snapshot)
    }

    /// The drawing order of the cells, written here: rows H − 1 up to 0; within a row the outer columns first
    /// (descending |2c + 1 − W|), ties west first.
    static func drawingOrder(_ snapshot: Snapshot) -> [Cell] {
        let w: Int = snapshot.level.width
        var columns: [Int] = []
        var distance: Int = w
        while distance >= 0 {
            for column in 0..<w where abs(2 * column + 1 - w) == distance { columns.append(column) }
            distance -= 1
        }
        var cells: [Cell] = []
        var row: Int = snapshot.level.height - 1
        while row >= 0 {
            for column in columns { cells.append(Cell(column: column, row: row)) }
            row -= 1
        }
        return cells
    }

    /// The lifted piece names in drawing order, written here: lowest row (the largest) from H − 1 up, ties by name.
    static func liftedOrder(_ snapshot: Snapshot) -> [Cell] {
        var names: [(name: Cell, row: Int)] = []
        for name in snapshot.report.lifted {
            var lowest: Int = -1
            for row in 0..<snapshot.level.height {
                for column in 0..<snapshot.level.width where snapshot.report.pieces[row][column] == name {
                    lowest = max(lowest, row)
                }
            }
            if lowest >= 0 { names.append((name, lowest)) }
        }
        names.sort { a, b in a.row != b.row ? a.row > b.row : a.name < b.name }
        var result: [Cell] = []
        for entry in names { result.append(entry.name) }
        return result
    }

    /// Whether `p` lies inside the triangle `a`, `b`, `c` (edges included), written here by barycentric weights.
    static func inTriangle(_ p: Vec2, _ a: Vec2, _ b: Vec2, _ c: Vec2) -> Bool {
        let d: Double = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
        guard abs(d) > 1e-12 else { return false }
        let l1: Double = ((b.y - c.y) * (p.x - c.x) + (c.x - b.x) * (p.y - c.y)) / d
        let l2: Double = ((c.y - a.y) * (p.x - c.x) + (a.x - c.x) * (p.y - c.y)) / d
        let l3: Double = 1 - l1 - l2
        return l1 >= 0 && l2 >= 0 && l3 >= 0
    }

    /// Whether `point` lies on `cell`'s projected front-face square (half 0.5·s at its drawn height), written here.
    fileprivate static func onFace(_ point: Vec2, _ cell: Cell, _ view: QuarryIndependentView,
                                   _ snapshot: Snapshot) -> Bool {
        let f: SIMD3<Double> = front(cell, snapshot)
        let h: Double = 0.5 * scale(snapshot)
        guard let a = view.project(SIMD3(f.x - h, f.y, f.z - h)), let b = view.project(SIMD3(f.x + h, f.y, f.z - h)),
              let c = view.project(SIMD3(f.x + h, f.y, f.z + h)), let d = view.project(SIMD3(f.x - h, f.y, f.z + h))
        else { return false }
        return inTriangle(point, a, b, c) || inTriangle(point, a, c, d)
    }

    /// Whether `point` lies within node `node`'s projected gem radius + 12 points, written here.
    fileprivate static func onGem(_ point: Vec2, _ node: Int, _ view: QuarryIndependentView,
                                  _ snapshot: Snapshot) -> Bool {
        let c: SIMD3<Double> = gem(node, snapshot)
        guard let p = view.project(c) else { return false }
        let dx: Double = point.x - p.x
        let dy: Double = point.y - p.y
        return (dx * dx + dy * dy).squareRoot() <= view.extent(radius(node, snapshot), at: c) + 12
    }

    /// The pick of `point`, computed independently (clarification Q1).
    fileprivate static func expected(_ point: Vec2, _ view: QuarryIndependentView, _ snapshot: Snapshot) -> Target {
        if let c = view.cast(point, planeY: -0.34), c.x >= -0.95, c.x <= 0.95, c.y >= -0.36, c.y <= 0 {
            return .empty
        }
        let nodes: [CrystalQuarryNode] = snapshot.level.nodes
        let order: [Cell] = drawingOrder(snapshot)
        for name in liftedOrder(snapshot).reversed() {
            for node in nodes.indices.reversed() {
                let cell: Cell = nodes[node].cell
                if snapshot.report.pieces[cell.row][cell.column] == name && onGem(point, node, view, snapshot) {
                    return .gem(node: node, cell: cell)
                }
            }
            for cell in order.reversed() where snapshot.report.pieces[cell.row][cell.column] == name {
                if onFace(point, cell, view, snapshot) { return .lifted(cell) }
            }
        }
        for node in nodes.indices.reversed() where !lifted(nodes[node].cell, snapshot) {
            if onGem(point, node, view, snapshot) { return .gem(node: node, cell: nodes[node].cell) }
        }
        for cell in order.reversed() where !lifted(cell, snapshot) {
            if onFace(point, cell, view, snapshot) { return .cell(cell) }
        }
        return .empty
    }

    /// The lattice point of `point` on y = −0.2, written here: c = x / s + W/2 − 0.5, r = H − 0.5 − (z − 0.1) / s.
    fileprivate static func lattice(_ point: Vec2, _ view: QuarryIndependentView,
                                    _ snapshot: Snapshot) -> SIMD2<Double>? {
        guard let c = view.cast(point, planeY: -0.2) else { return nil }
        let s: Double = scale(snapshot)
        return SIMD2(c.x / s + Double(snapshot.level.width) / 2 - 0.5,
                     Double(snapshot.level.height) - 0.5 - (c.y - 0.1) / s)
    }

    // MARK: Fixtures

    /// Every snapshot of the seeded cases: each catalog level's opening, its certified plan without the commit (lifts
    /// planned, the ghost), its commit at f = 0.4 and 1; and the geometry tests' extremes.
    static func snapshots() throws -> [Snapshot] {
        var list: [Snapshot] = []
        for number in levelNumbers {
            let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryCatalog.levels()[number - 1]
            var play: CrystalQuarryPlay = CrystalQuarryPlay(level: generated.level)
            try play.handle(.begin)
            if play.stage == .tutorial { try play.handle(.dismissTutorial) }
            list.append(Builders.snapshot(play, f: 0))
            for action in generated.solution.actions where action != .commit {
                try play.apply(action, expecting: play.fingerprint)
            }
            list.append(Builders.snapshot(play, f: 0))
            try play.apply(.commit, expecting: play.fingerprint)
            list.append(Builders.snapshot(play, f: 0.4))
            list.append(Builders.snapshot(play, f: 1))
        }
        list.append(contentsOf: try Builders.extremes())
        return list
    }

    /// The four corner orbits of the bounds.
    static var corners: [Orbit] {
        [Orbit(yaw: Orbit.yawRange.lowerBound, pitch: Orbit.pitchRange.lowerBound),
         Orbit(yaw: Orbit.yawRange.upperBound, pitch: Orbit.pitchRange.lowerBound),
         Orbit(yaw: Orbit.yawRange.lowerBound, pitch: Orbit.pitchRange.upperBound),
         Orbit(yaw: Orbit.yawRange.upperBound, pitch: Orbit.pitchRange.upperBound)]
    }

    /// A random orbit within bounds (the authored view or a corner one time in ten each).
    static func orbit(_ random: inout SeededRandom) -> Orbit {
        let roll: Int = random.int(0...9)
        if roll == 0 { return .authored }
        if roll == 1 { return corners[random.int(0...3)] }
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
        case .lifted: return "lifted"
        case .gem: return "gem"
        case .cell: return "cell"
        }
    }

    /// The cells of `snapshot`'s lifted pieces.
    static func liftedCells(_ snapshot: Snapshot) -> [Cell] {
        var cells: [Cell] = []
        for cell in drawingOrder(snapshot) where lifted(cell, snapshot) { cells.append(cell) }
        return cells
    }

    // MARK: Picking

    /// 500 seeded cases: pick and lattice equal the independent computation.
    @Test func fiveHundredSeededCasesEqualAnIndependentComputation() throws {
        let snapshots: [Snapshot] = try Self.snapshots()
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var kinds: [String: Int] = [:]
        var sizesSeen: Set<Int> = []
        var latticeChecks: Int = 0
        for index in 0..<500 {
            let snapshot: Snapshot = snapshots[random.int(0...(snapshots.count - 1))]
            sizesSeen.insert(snapshot.level.width * 100 + snapshot.level.height)
            let size: Vec2 = Self.sizes[random.int(0...(Self.sizes.count - 1))]
            let orbit: Orbit = Self.orbit(&random)
            let camera: CrystalQuarryCamera = orbit.camera(aspect: size.x / size.y)
            let view: QuarryIndependentView = QuarryIndependentView(camera: camera, size: size)
            let s: Double = Self.scale(snapshot)
            var point: Vec2 = Vec2(random.double() * size.x, random.double() * size.y)
            switch random.int(0...6) {
            case 0, 1:
                let cell: Cell = Cell(column: random.int(0...(snapshot.level.width - 1)),
                                      row: random.int(0...(snapshot.level.height - 1)))
                let f: SIMD3<Double> = Self.front(cell, snapshot)
                if let p = view.project(f) { point = Self.jitter(p, 0.7 * view.extent(s, at: f), &random) }
            case 2:
                let nodes: Int = snapshot.level.nodes.count
                if nodes > 0 {
                    let node: Int = random.int(0...(nodes - 1))
                    let c: SIMD3<Double> = Self.gem(node, snapshot)
                    if let p = view.project(c) {
                        point = Self.jitter(p, view.extent(Self.radius(node, snapshot), at: c) + 16, &random)
                    }
                }
            case 3:
                let cells: [Cell] = Self.liftedCells(snapshot)
                if !cells.isEmpty {
                    let f: SIMD3<Double> = Self.front(cells[random.int(0...(cells.count - 1))], snapshot)
                    if let p = view.project(f) { point = Self.jitter(p, 0.7 * view.extent(s, at: f), &random) }
                }
            case 4:
                let plate: SIMD3<Double> = SIMD3(-0.95 + random.double() * 1.9, -0.34, -0.36 + random.double() * 0.36)
                if let p = view.project(plate) { point = Self.jitter(p, 6, &random) }
            case 5:
                point = Vec2(-0.2 * size.x + random.double() * 1.4 * size.x,
                             -0.2 * size.y + random.double() * 1.4 * size.y)
            default:
                break
            }
            let want: Target = Self.expected(point, view, snapshot)
            let got: Target = Picker.pick(point, viewSize: size, snapshot: snapshot, orbit: orbit)
            #expect(got == want, "case \(index): \(point) in \(size) at \(orbit)")
            kinds[Self.kind(want), default: 0] += 1
            if let wantLattice = Self.lattice(point, view, snapshot) {
                let gotLattice: SIMD2<Double>? = Picker.lattice(point, viewSize: size, snapshot: snapshot,
                                                                orbit: orbit)
                if let gotLattice {
                    #expect(abs(gotLattice.x - wantLattice.x) < 1e-6 && abs(gotLattice.y - wantLattice.y) < 1e-6,
                            "case \(index) lattice")
                    latticeChecks += 1
                } else {
                    Issue.record("case \(index): no lattice point")
                }
            }
        }
        for name in ["empty", "lifted", "gem", "cell"] {
            #expect((kinds[name] ?? 0) >= 15, "\(name): \(kinds[name] ?? 0)")
        }
        #expect(sizesSeen.count >= 3)
        #expect(latticeChecks >= 350)
    }

    /// Lifted pieces and gems are drawn over cells: a point on a lifted face that also lies on a remaining cell's face
    /// picks the lifted piece (or one of its gems), never the cell; a gem's allowance reaches 12 points.
    @Test func liftedPiecesAndGemsWinOverCells() throws {
        let snapshots: [Snapshot] = try Self.snapshots()
        let size: Vec2 = Vec2(844, 390)
        let orbits: [Orbit] = [Orbit.authored] + Self.corners
        var overlaps: Int = 0
        for snapshot in snapshots {
            let s: Double = Self.scale(snapshot)
            let lifted: [Cell] = Self.liftedCells(snapshot)
            if lifted.isEmpty { continue }
            var remaining: [Cell] = []
            for cell in Self.drawingOrder(snapshot) where !Self.lifted(cell, snapshot) { remaining.append(cell) }
            for orbit in orbits {
                let camera: CrystalQuarryCamera = orbit.camera(aspect: size.x / size.y)
                let view: QuarryIndependentView = QuarryIndependentView(camera: camera, size: size)
                for cell in lifted {
                    guard let p = view.project(Self.front(cell, snapshot) + SIMD3(0, 0, 0.4 * s)) else { continue }
                    var covers: Bool = false
                    for other in remaining where Self.onFace(p, other, view, snapshot) { covers = true }
                    guard covers else { continue }
                    overlaps += 1
                    let got: Target = Picker.pick(p, viewSize: size, snapshot: snapshot, orbit: orbit)
                    switch got {
                    case .lifted:
                        break
                    case .gem(_, let gemCell):
                        #expect(Self.lifted(gemCell, snapshot), "\(cell) at \(orbit): a remaining gem won")
                    default:
                        Issue.record("\(cell) at \(orbit): \(got)")
                    }
                }
            }
        }
        #expect(overlaps >= 4)
        let planning: Snapshot = try Builders.extremes()[0]
        for orbit in orbits {
            let camera: CrystalQuarryCamera = orbit.camera(aspect: size.x / size.y)
            let view: QuarryIndependentView = QuarryIndependentView(camera: camera, size: size)
            for node in planning.level.nodes.indices where !Self.lifted(planning.level.nodes[node].cell, planning) {
                let c: SIMD3<Double> = Self.gem(node, planning)
                guard let p = view.project(c) else { continue }
                let r: Double = view.extent(Self.radius(node, planning), at: c)
                let inside: Target = Picker.pick(Vec2(p.x + r + 11, p.y), viewSize: size, snapshot: planning,
                                                 orbit: orbit)
                #expect(Self.kind(inside) == "gem" || Self.kind(inside) == "lifted", "node \(node): \(inside)")
                let outside: Target = Picker.pick(Vec2(p.x + r + 13, p.y), viewSize: size, snapshot: planning,
                                                  orbit: orbit)
                #expect(outside != .gem(node: node, cell: planning.level.nodes[node].cell), "node \(node)")
            }
        }
    }

    /// The gauge plate (energy bar, pips, actions bars) is empty space, and so is unusable input; the lattice point of
    /// unusable input is nil.
    @Test func gaugesAndUnusableInputAreEmptySpace() throws {
        let snapshot: Snapshot = try Builders.extremes()[0]
        let orbits: [Orbit] = [Orbit.authored] + Self.corners
        for size in Self.sizes {
            for orbit in orbits {
                let camera: CrystalQuarryCamera = orbit.camera(aspect: size.x / size.y)
                let view: QuarryIndependentView = QuarryIndependentView(camera: camera, size: size)
                for x in [-0.9, -0.3, 0.0, 0.4, 0.9] {
                    for z in [-0.3, -0.2, -0.08] {
                        let p: Vec2 = try #require(view.project(SIMD3(x, -0.342, z)))
                        #expect(Picker.pick(p, viewSize: size, snapshot: snapshot, orbit: orbit) == .empty)
                    }
                }
            }
        }
        let good: Vec2 = Vec2(422, 195)
        let badPoints: [Vec2] = [Vec2(Double.nan, 10), Vec2(10, Double.infinity), Vec2(-Double.infinity, Double.nan)]
        for point in badPoints {
            #expect(Picker.pick(point, viewSize: Vec2(844, 390), snapshot: snapshot, orbit: .authored) == .empty)
            #expect(Picker.lattice(point, viewSize: Vec2(844, 390), snapshot: snapshot, orbit: .authored) == nil)
        }
        let badSizes: [Vec2] = [Vec2(0, 390), Vec2(844, 0), Vec2(-844, 390), Vec2(Double.infinity, 390),
                                Vec2(844, Double.nan)]
        for size in badSizes {
            #expect(Picker.pick(good, viewSize: size, snapshot: snapshot, orbit: .authored) == .empty)
            #expect(Picker.lattice(good, viewSize: size, snapshot: snapshot, orbit: .authored) == nil)
        }
        #expect(Picker.allowance == 12)
    }

    /// A projected cell centre reads back as that cell's lattice coordinates at every orbit and aspect.
    @Test func latticeReadsCellCentresAtEveryOrbit() throws {
        let snapshots: [Snapshot] = try Self.snapshots()
        let orbits: [Orbit] = [Orbit.authored] + Self.corners
        var checks: Int = 0
        for snapshot in [snapshots[0], snapshots[12], snapshots[snapshots.count - 1]] {
            let s: Double = Self.scale(snapshot)
            let w: Double = Double(snapshot.level.width)
            let h: Double = Double(snapshot.level.height)
            for size in Self.sizes {
                for orbit in orbits {
                    let camera: CrystalQuarryCamera = orbit.camera(aspect: size.x / size.y)
                    let view: QuarryIndependentView = QuarryIndependentView(camera: camera, size: size)
                    for cell in [Cell(column: 0, row: 0), Cell(column: snapshot.level.width - 1,
                                                               row: snapshot.level.height - 1)] {
                        let centre: SIMD3<Double> = SIMD3((Double(cell.column) + 0.5 - w / 2) * s, -0.2,
                                                          0.1 + (h - Double(cell.row) - 0.5) * s)
                        let p: Vec2 = try #require(view.project(centre))
                        let got: SIMD2<Double> = try #require(Picker.lattice(p, viewSize: size, snapshot: snapshot,
                                                                             orbit: orbit))
                        #expect(abs(got.x - Double(cell.column)) < 1e-6 && abs(got.y - Double(cell.row)) < 1e-6)
                        checks += 1
                    }
                }
            }
        }
        #expect(checks == 3 * 7 * 5 * 2)
    }

    // MARK: Strokes

    /// The segment clipped to the slab, written here axis by axis; nil when wholly outside.
    static func clipped(_ a: SIMD2<Double>, _ b: SIMD2<Double>, _ w: Int,
                        _ h: Int) -> (from: SIMD2<Double>, to: SIMD2<Double>)? {
        var enter: Double = 0
        var leave: Double = 1
        let starts: [Double] = [a.x, a.y]
        let steps: [Double] = [b.x - a.x, b.y - a.y]
        let highs: [Double] = [Double(w) - 0.5, Double(h) - 0.5]
        for axis in 0..<2 {
            if steps[axis] == 0 {
                if starts[axis] < -0.5 || starts[axis] > highs[axis] { return nil }
                continue
            }
            let t1: Double = (-0.5 - starts[axis]) / steps[axis]
            let t2: Double = (highs[axis] - starts[axis]) / steps[axis]
            enter = max(enter, min(t1, t2))
            leave = min(leave, max(t1, t2))
        }
        if enter > leave { return nil }
        let d: SIMD2<Double> = b - a
        return (a + d * enter, a + d * leave)
    }

    /// The direction of `d` (Δc, Δr), written here in degrees: θ = atan2(−Δr, Δc) folded to [0, 180); nil within 5° of
    /// 22.5, 67.5, 112.5 or 157.5, or for no length.
    static func expectedDirection(_ d: SIMD2<Double>) -> CrystalQuarryCleavage? {
        if d.x == 0 && d.y == 0 { return nil }
        var degrees: Double = atan2(-d.y, d.x) * 180 / Double.pi
        if degrees < 0 { degrees += 180 }
        if degrees >= 180 { degrees -= 180 }
        for boundary in [22.5, 67.5, 112.5, 157.5] where abs(degrees - boundary) <= 5 { return nil }
        if degrees < 22.5 || degrees >= 157.5 { return .horizontal }
        if degrees < 67.5 { return .rising }
        if degrees < 112.5 { return .vertical }
        return .falling
    }

    /// The nearest plane of `direction` at midpoint `m`, written here: planes in ascending offset, the first strictly
    /// nearest k − 0.5 to r, c, c + r or c − r.
    static func expectedPlane(_ direction: CrystalQuarryCleavage, _ m: SIMD2<Double>,
                              _ level: CrystalQuarryLevel) -> CrystalQuarryPlane? {
        let v: Double
        switch direction {
        case .horizontal: v = m.y
        case .vertical: v = m.x
        case .rising: v = m.x + m.y
        case .falling: v = m.x - m.y
        }
        var candidates: [CrystalQuarryPlane] = []
        for plane in level.planes where plane.direction == direction { candidates.append(plane) }
        candidates.sort { a, b in a.offset < b.offset }
        var best: CrystalQuarryPlane? = nil
        var distance: Double = Double.infinity
        for plane in candidates where abs(Double(plane.offset) - 0.5 - v) < distance {
            best = plane
            distance = abs(Double(plane.offset) - 0.5 - v)
        }
        return best
    }

    /// The catalog levels and the 12 × 10 extreme level.
    static func levels() throws -> [CrystalQuarryLevel] {
        var list: [CrystalQuarryLevel] = []
        for number in levelNumbers { list.append(try CrystalQuarryCatalog.levels()[number - 1].level) }
        list.append(try Builders.extremeLevel(energy: 99))
        return list
    }

    /// 500 seeded strokes equal the independent clipping, sector and nearest-plane rules.
    @Test func fiveHundredSeededStrokesEqualAnIndependentClassifier() throws {
        let levels: [CrystalQuarryLevel] = try Self.levels()
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var outcomes: [String: Int] = [:]
        for index in 0..<500 {
            let level: CrystalQuarryLevel = levels[random.int(0...(levels.count - 1))]
            let w: Double = Double(level.width)
            let h: Double = Double(level.height)
            let a: SIMD2<Double> = SIMD2(-2 + random.double() * (w + 3), -2 + random.double() * (h + 3))
            let b: SIMD2<Double> = SIMD2(-2 + random.double() * (w + 3), -2 + random.double() * (h + 3))
            let start: Cell = Cell(column: random.int(0...(level.width - 1)), row: random.int(0...(level.height - 1)))
            let got: Stroke? = Stroke.classify(from: a, to: b, start: start, level: level)
            guard let segment = Self.clipped(a, b, level.width, level.height) else {
                #expect(got == nil, "case \(index): \(a) → \(b)")
                outcomes["off", default: 0] += 1
                continue
            }
            let stroke: Stroke = try #require(got, "case \(index): \(a) → \(b)")
            #expect(stroke.start == start)
            #expect(abs(stroke.from.x - segment.from.x) < 1e-9 && abs(stroke.from.y - segment.from.y) < 1e-9)
            #expect(abs(stroke.to.x - segment.to.x) < 1e-9 && abs(stroke.to.y - segment.to.y) < 1e-9)
            let direction: CrystalQuarryCleavage? = Self.expectedDirection(segment.to - segment.from)
            #expect(stroke.direction == direction, "case \(index): \(a) → \(b)")
            #expect(stroke.isAmbiguous == (direction == nil))
            if let direction {
                let mid: SIMD2<Double> = (segment.from + segment.to) / 2
                #expect(stroke.plane == Self.expectedPlane(direction, mid, level), "case \(index)")
                outcomes[stroke.plane == nil ? "missing" : direction.words, default: 0] += 1
            } else {
                #expect(stroke.plane == nil)
                outcomes["ambiguous", default: 0] += 1
            }
        }
        for name in ["off", "ambiguous", "horizontal", "vertical", "rising", "falling"] {
            #expect((outcomes[name] ?? 0) >= 5, "\(name): \(outcomes[name] ?? 0)")
        }
    }

    /// A stroke of angle `degrees` (θ = atan2(−Δr, Δc)) and length 2 through the centre of `level`'s slab.
    static func stroke(degrees: Double, _ level: CrystalQuarryLevel) -> Stroke? {
        let theta: Double = degrees * Double.pi / 180
        let centre: SIMD2<Double> = SIMD2(Double(level.width) / 2 - 0.5, Double(level.height) / 2 - 0.5)
        let d: SIMD2<Double> = SIMD2(cos(theta), -sin(theta))
        return Stroke.classify(from: centre - d, to: centre + d, start: Cell(column: 0, row: 0), level: level)
    }

    /// Sector centres both ways, and the 5° bands around every boundary.
    @Test func sectorsAndAmbiguityBands() throws {
        let level: CrystalQuarryLevel = try Builders.extremeLevel(energy: 99)
        let centres: [(degrees: Double, direction: CrystalQuarryCleavage)] = [
            (0, .horizontal), (45, .rising), (90, .vertical), (135, .falling),
        ]
        for entry in centres {
            for turn in [0.0, 180.0, -180.0] {
                for offset in [-17.0, 0.0, 17.0] {
                    let stroke: Stroke = try #require(Self.stroke(degrees: entry.degrees + turn + offset, level))
                    #expect(stroke.direction == entry.direction, "\(entry.degrees + turn + offset)°")
                }
            }
        }
        let boundaries: [(degrees: Double, below: CrystalQuarryCleavage, above: CrystalQuarryCleavage)] = [
            (22.5, .horizontal, .rising), (67.5, .rising, .vertical), (112.5, .vertical, .falling),
            (157.5, .falling, .horizontal),
        ]
        for entry in boundaries {
            for turn in [0.0, 180.0] {
                for offset in [-4.9, -2.0, 0.0, 2.0, 4.9] {
                    let stroke: Stroke = try #require(Self.stroke(degrees: entry.degrees + turn + offset, level))
                    #expect(stroke.direction == nil && stroke.plane == nil && stroke.isAmbiguous)
                }
                let below: Stroke = try #require(Self.stroke(degrees: entry.degrees + turn - 5.1, level))
                #expect(below.direction == entry.below, "\(entry.degrees + turn - 5.1)°")
                let above: Stroke = try #require(Self.stroke(degrees: entry.degrees + turn + 5.1, level))
                #expect(above.direction == entry.above, "\(entry.degrees + turn + 5.1)°")
            }
        }
        #expect(abs(Stroke.ambiguityBand - 5 * Double.pi / 180) < 1e-15)
        let still: Stroke = try #require(Stroke.classify(from: SIMD2(3, 3), to: SIMD2(3, 3),
                                                         start: Cell(column: 3, row: 3), level: level))
        #expect(still.direction == nil && still.plane == nil)
    }

    /// Nearest planes with ties to the lower k (horizontal 2, 4, 6, 8; falling −4, 0, 4, 8 on the extreme level).
    @Test func nearestPlaneTiesToTheLowerOffset() throws {
        let level: CrystalQuarryLevel = try Builders.extremeLevel(energy: 99)
        let start: Cell = Cell(column: 5, row: 3)
        let near: Stroke = try #require(Stroke.classify(from: SIMD2(3, 3), to: SIMD2(7, 3), start: start,
                                                        level: level))
        #expect(near.plane == CrystalQuarryPlane(direction: .horizontal, offset: 4))
        let tie: Stroke = try #require(Stroke.classify(from: SIMD2(7, 2.5), to: SIMD2(3, 2.5), start: start,
                                                       level: level))
        #expect(tie.direction == .horizontal && tie.plane == CrystalQuarryPlane(direction: .horizontal, offset: 2))
        let falling: Stroke = try #require(Stroke.classify(from: SIMD2(6, 4.5), to: SIMD2(4, 2.5), start: start,
                                                           level: level))
        #expect(falling.direction == .falling)
        #expect(falling.plane == CrystalQuarryPlane(direction: .falling, offset: 0))
        let rising: Stroke = try #require(Stroke.classify(from: SIMD2(2, 8), to: SIMD2(8, 2), start: start,
                                                          level: level))
        #expect(rising.direction == .rising && rising.plane == CrystalQuarryPlane(direction: .rising, offset: 10))
        #expect(rising.start == start)
    }

    /// A direction the level has no plane of gives that direction and no plane.
    @Test func missingDirectionsGiveNoPlane() throws {
        var missing: Int = 0
        for level in try Self.levels() {
            let angles: [(degrees: Double, direction: CrystalQuarryCleavage)] = [
                (0, .horizontal), (45, .rising), (90, .vertical), (135, .falling),
            ]
            for entry in angles {
                var present: Bool = false
                for plane in level.planes where plane.direction == entry.direction { present = true }
                let stroke: Stroke = try #require(Self.stroke(degrees: entry.degrees, level))
                #expect(stroke.direction == entry.direction)
                #expect((stroke.plane != nil) == present)
                if let plane = stroke.plane { #expect(level.planes.contains(plane)) }
                if !present { missing += 1 }
            }
        }
        #expect(missing >= 1)
    }

    /// Whether `a` and `b` agree within 1e-9.
    static func near(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Bool {
        abs(a.x - b.x) < 1e-9 && abs(a.y - b.y) < 1e-9
    }

    /// Segments wholly off the slab give no stroke; partly off ones are clipped to the slab rectangle; non-finite ends
    /// give no stroke.
    @Test func segmentsOffTheSlabAndClipping() throws {
        let level: CrystalQuarryLevel = try Builders.extremeLevel(energy: 99)
        let start: Cell = Cell(column: 0, row: 0)
        let outside: [(SIMD2<Double>, SIMD2<Double>)] = [
            (SIMD2(-3, 1), SIMD2(-1, 4)), (SIMD2(12, 2), SIMD2(14, 8)), (SIMD2(2, -0.6), SIMD2(9, -3)),
            (SIMD2(3, 9.6), SIMD2(5, 12)), (SIMD2(-3, 1), SIMD2(1, -3)),
        ]
        for (a, b) in outside {
            #expect(Stroke.classify(from: a, to: b, start: start, level: level) == nil, "\(a) → \(b)")
        }
        let across: Stroke = try #require(Stroke.classify(from: SIMD2(-5, 3), to: SIMD2(20, 3), start: start,
                                                          level: level))
        #expect(Self.near(across.from, SIMD2(-0.5, 3)) && Self.near(across.to, SIMD2(11.5, 3)))
        #expect(across.direction == .horizontal)
        let down: Stroke = try #require(Stroke.classify(from: SIMD2(4, 12), to: SIMD2(4, -6), start: start,
                                                        level: level))
        #expect(Self.near(down.from, SIMD2(4, 9.5)) && Self.near(down.to, SIMD2(4, -0.5)))
        #expect(down.direction == .vertical && down.plane == CrystalQuarryPlane(direction: .vertical, offset: 4))
        let bad: [SIMD2<Double>] = [SIMD2(Double.nan, 1), SIMD2(1, Double.infinity)]
        for p in bad {
            #expect(Stroke.classify(from: p, to: SIMD2(3, 3), start: start, level: level) == nil)
            #expect(Stroke.classify(from: SIMD2(3, 3), to: p, start: start, level: level) == nil)
        }
    }
}
