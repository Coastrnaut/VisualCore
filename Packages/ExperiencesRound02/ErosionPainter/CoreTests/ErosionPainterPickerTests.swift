// ErosionPainterPickerTests — feature 524 (R02-G23-04) T-R02G2304-003 (FR-R02G2304-003, 004, 007, 010;
// SC-R02G2304-001; clarifications Q1, Q2, Q4; research R1, R2). The analytic picker against an independent pinhole
// projection written here (the camera's eye, target, field of view and aspect, with the up direction derived from the
// authored frame turned by the orbit in this file, never the picker's or the geometry's projection code) on 500 seeded
// cases (seed 2_524) over certified levels of several sizes (6 × 6 … 10 × 10: openings, with their certified actions
// applied, after the run and at epoch 0), the extreme snapshots of the geometry tests (16 × 16 checkerboard of mesas
// with eight fixed and six placed clouds; 4 × 4), a 4 × 4 board with one tall mesa and a 4 × 4 board with near-row
// clouds, seven view sizes (aspects 0.4 … 2.5) and orbits within bounds, corners included; the reverse painter's
// priorities (actions bars and pip row empty, gauge, clouds later-drawn first with their fixed flag, cells by their
// projected tops in reverse drawing order); a tall mesa hiding the cell behind it; the cast onto z = 0; the cell pick
// with the clouds skipped; the gauge's epoch formula with its clamps; non-finite input and unusable sizes as empty
// space. Host-run (`swift test`); explicit types, plain loops (CI type-check rule).
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreSimulation
@testable import ErosionPainterCore

/// An independent pinhole projection of a camera (see the file header).
private struct PickerIndependentView {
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

    /// The authored eye of R02-G23-03, written here.
    static let authoredEye: SIMD3<Double> = SIMD3(0, -2.3, 3.0)
    /// The authored look-at point, written here.
    static let authoredTarget: SIMD3<Double> = SIMD3(0, -0.2, 0.35)

    /// a · b.
    static func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }
    /// a × b.
    static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }
    /// `v` of unit length.
    static func normal(_ v: SIMD3<Double>) -> SIMD3<Double> { v / dot(v, v).squareRoot() }

    /// The view of `camera` (orbit `orbit`, clamped) in a view of `size` points.
    init(camera: ErosionPainterCamera, orbit: ErosionPainterViewOrbit, size: Vec2) {
        let o: ErosionPainterViewOrbit = orbit.clamped()
        let f0: SIMD3<Double> = Self.normal(Self.authoredTarget - Self.authoredEye)
        let r0: SIMD3<Double> = Self.normal(Self.cross(f0, SIMD3(0, 1, 0)))
        let u0: SIMD3<Double> = Self.cross(r0, f0)
        // Turn the authored up by −pitch about +x, then by the yaw about +z.
        let cp: Double = cos(-o.pitch)
        let sp: Double = sin(-o.pitch)
        let u1: SIMD3<Double> = SIMD3(u0.x, u0.y * cp - u0.z * sp, u0.y * sp + u0.z * cp)
        let cy: Double = cos(o.yaw)
        let sy: Double = sin(o.yaw)
        let u2: SIMD3<Double> = SIMD3(u1.x * cy - u1.y * sy, u1.x * sy + u1.y * cy, u1.z)
        eye = camera.eye
        forward = Self.normal(camera.target - camera.eye)
        right = Self.normal(Self.cross(forward, u2))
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

    /// The point of the plane z = 0 under view point `v`, or nil.
    func cast(_ v: Vec2) -> Vec2? {
        let x: Double = (2 * v.x / size.x - 1) * tanHalf * aspect
        let y: Double = (1 - 2 * v.y / size.y) * tanHalf
        let ray: SIMD3<Double> = forward + right * x + up * y
        guard ray.z < 0 else { return nil }
        let t: Double = -eye.z / ray.z
        return Vec2(eye.x + ray.x * t, eye.y + ray.y * t)
    }

    /// A world extent `e` at `c` in view points.
    func extent(_ e: Double, at c: SIMD3<Double>) -> Double {
        e / (Self.dot(c - eye, forward) * tanHalf) * size.y / 2
    }
}

/// The picker's tests (see the file header).
@Suite struct ErosionPainterPickerTests {
    /// The picker.
    typealias Picker = ErosionPainterPicker
    /// A pick target.
    typealias Target = ErosionPainterPickTarget
    /// A view orbit.
    typealias Orbit = ErosionPainterViewOrbit
    /// A scene snapshot.
    typealias Snapshot = ErosionPainterSceneSnapshot
    /// A cell.
    typealias Cell = ErosionPainterCell
    /// The geometry tests' snapshot builders (the extreme snapshots).
    typealias Builders = ErosionPainterSceneGeometryTests

    /// The seed of the seeded tests.
    static let seed: UInt64 = 2_524

    /// The certified levels checked (several sizes).
    static let levelNumbers: [Int] = [1, 25, 55, 70, 100]

    /// The view sizes checked (aspects 0.4 … 2.5).
    static let sizes: [Vec2] = [Vec2(390, 844), Vec2(844, 390), Vec2(768, 1024), Vec2(1024, 768), Vec2(320, 800),
                                Vec2(1000, 400), Vec2(600, 600)]

    /// The fit scale of `snapshot`'s level, written here: 1.9 / max(W, H).
    static func scale(_ snapshot: Snapshot) -> Double {
        1.9 / Double(max(snapshot.level.width, snapshot.level.height, 1))
    }

    /// The centre of `cell` on z = 0, written here: ((c + 0.5 − W/2)·s, 0.05 + (H/2 − r − 0.5)·s, 0).
    static func centre(_ cell: Cell, _ snapshot: Snapshot) -> SIMD3<Double> {
        let s: Double = scale(snapshot)
        return SIMD3((Double(cell.column) + 0.5 - Double(snapshot.level.width) / 2) * s,
                     0.05 + (Double(snapshot.level.height) / 2 - Double(cell.row) - 0.5) * s, 0)
    }

    /// The top z of `cell` at its shown height, written here: 0.02 + 0.02 · min(max(h − floor, 0), 64).
    static func topZ(_ cell: Cell, _ snapshot: Snapshot) -> Double {
        let h: Int = snapshot.shownHeights[cell.row][cell.column]
        return 0.02 + 0.02 * Double(min(max(h - snapshot.level.floor, 0), 64))
    }

    /// The top centre of `cell`, written here.
    static func top(_ cell: Cell, _ snapshot: Snapshot) -> SIMD3<Double> {
        let c: SIMD3<Double> = centre(cell, snapshot)
        return SIMD3(c.x, c.y, topZ(cell, snapshot))
    }

    /// The drawing order of the cells, written here: rows far (0) to near; within a row the outer columns first
    /// (descending |c + 0.5 − W/2|), ties west first.
    static func drawingOrder(_ snapshot: Snapshot) -> [Cell] {
        let w: Int = snapshot.level.width
        var columns: [Int] = []
        var distance: Int = w
        while distance >= 0 {
            // |c + 0.5 − W/2| · 2 = |2c + 1 − W|, an integer; west before east at equal distance.
            for column in 0..<w where abs(2 * column + 1 - w) == distance { columns.append(column) }
            distance -= 1
        }
        var cells: [Cell] = []
        for row in 0..<snapshot.level.height {
            for column in columns { cells.append(Cell(column: column, row: row)) }
        }
        return cells
    }

    /// The clouds in drawing order with their fixed flag, written here.
    static func clouds(_ snapshot: Snapshot) -> [(cell: Cell, fixed: Bool)] {
        var list: [(cell: Cell, fixed: Bool)] = []
        for cell in drawingOrder(snapshot) {
            let fixed: Bool = snapshot.level.fixedRain.contains(cell)
            if fixed || snapshot.arrangement.clouds.contains(cell) { list.append((cell, fixed)) }
        }
        return list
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

    /// Whether `point` lies on `cell`'s projected top square (half 0.5·s at its shown height), written here.
    fileprivate static func onTop(_ point: Vec2, _ cell: Cell, _ view: PickerIndependentView,
                                  _ snapshot: Snapshot) -> Bool {
        let t: SIMD3<Double> = top(cell, snapshot)
        let h: Double = 0.5 * scale(snapshot)
        guard let a = view.project(SIMD3(t.x - h, t.y - h, t.z)), let b = view.project(SIMD3(t.x + h, t.y - h, t.z)),
              let c = view.project(SIMD3(t.x + h, t.y + h, t.z)), let d = view.project(SIMD3(t.x - h, t.y + h, t.z))
        else { return false }
        return inTriangle(point, a, b, c) || inTriangle(point, a, c, d)
    }

    /// Whether `point` lies within the projected main dome radius 0.3·s + 12 points of the cloud over `cell`.
    fileprivate static func onCloud(_ point: Vec2, _ cell: Cell, _ view: PickerIndependentView,
                                    _ snapshot: Snapshot) -> Bool {
        let c: SIMD3<Double> = centre(cell, snapshot)
        let base: SIMD3<Double> = SIMD3(c.x, c.y, 1.42)
        guard let p = view.project(base) else { return false }
        let dx: Double = point.x - p.x
        let dy: Double = point.y - p.y
        return (dx * dx + dy * dy).squareRoot() <= view.extent(0.3 * scale(snapshot), at: base) + 12
    }

    /// Whether plane point `c` lies on an actions bar or a drawn pip of `snapshot`, written here.
    static func onEmptyRow(_ c: Vec2, _ snapshot: Snapshot) -> Bool {
        let slot: Double = 1.9 / Double(max(snapshot.budget, 1))
        for bar in 0..<max(snapshot.budget, 0) {
            let x: Double = -0.95 + (Double(bar) + 0.5) * slot
            if abs(c.x - x) <= 0.4 * slot && abs(c.y + 1.34) <= 0.0175 { return true }
        }
        // Pips: one per canyon cell, a gap, one per ridge, a gap and the drop.
        let canyon: Int = snapshot.level.canyon.count
        let ridges: Int = snapshot.level.ridges.count
        let slots: Int = canyon + ridges + 3
        var used: [Int] = []
        for k in 0..<canyon { used.append(k) }
        for k in 0..<ridges { used.append(canyon + 1 + k) }
        used.append(canyon + ridges + 2)
        let step: Double = min(0.06, 1.8 / Double(max(slots - 1, 1)))
        let half: Double = min(0.018, 0.3 * step)
        for k in used {
            let x: Double = (Double(k) - Double(slots - 1) / 2) * step
            if abs(c.x - x) <= half && abs(c.y + 1.24) <= half { return true }
        }
        return false
    }

    /// The pick of `point`, computed independently (clarification Q1); without the clouds when `clouds` is false.
    fileprivate static func expected(_ point: Vec2, _ view: PickerIndependentView, _ snapshot: Snapshot,
                                     clouds withClouds: Bool = true) -> Target {
        if let c = view.cast(point) {
            if onEmptyRow(c, snapshot) { return .empty }
            if c.x >= -0.95 && c.x <= 0.95 && abs(c.y + 1.12) <= 0.045 { return .gauge }
        }
        if withClouds {
            let list: [(cell: Cell, fixed: Bool)] = clouds(snapshot)
            for entry in list.reversed() where onCloud(point, entry.cell, view, snapshot) {
                return .cloud(entry.cell, fixed: entry.fixed)
            }
        }
        for cell in drawingOrder(snapshot).reversed() where onTop(point, cell, view, snapshot) { return .cell(cell) }
        return .empty
    }

    /// The certified snapshots: each level's opening, and with its certified actions applied (the epochs run shown
    /// after a run, and epoch 0 shown).
    static func certifiedSnapshots() throws -> [Snapshot] {
        var list: [Snapshot] = []
        for number in levelNumbers {
            let opening: ErosionPainterExperienceCore = try ErosionPainterExperienceCore.opening(number: number)
            list.append(opening.snapshotForRendering)
            var played: ErosionPainterExperienceCore = opening
            for action in ErosionPainterExperienceCore.certifiedActions(number) {
                _ = played.apply(Self.adapterAction(action))
            }
            list.append(played.snapshotForRendering)
            _ = played.apply(ExperienceAction(control: "erosion.run", values: [], step: 0))
            list.append(played.snapshotForRendering)
            _ = played.apply(ExperienceAction(control: "erosion.show", values: [0], step: 0))
            list.append(played.snapshotForRendering)
        }
        return list
    }

    /// The adapter action of kernel action `action`.
    static func adapterAction(_ action: ErosionPainterAction) -> ExperienceAction {
        /// The adapter action `control` on cell `c`.
        func cell(_ control: String, _ c: Cell) -> ExperienceAction {
            ExperienceAction(control: control, values: [Double(c.column), Double(c.row)], step: 0)
        }
        switch action {
        case .raise(let c): return cell("cell.raise", c)
        case .lower(let c): return cell("cell.lower", c)
        case .spillway(let c): return cell("cell.spillway", c)
        case .rain(let c): return cell("cell.rain", c)
        case .clearRain(let c): return cell("cell.clear", c)
        case .run: return ExperienceAction(control: "erosion.run", values: [], step: 0)
        }
    }

    /// A 4 × 4 board of `heights` (row-major [row][column], floor 0) with fixed rain `fixed` and placed clouds
    /// `placed`, built with the geometry tests' builders (one epoch; budget 3).
    static func board(_ heights: [[Int]], fixed: [Cell], placed: [Cell]) throws -> Snapshot {
        let w: Int = 4
        let level: ErosionPainterLevel = try Builders.level(
            width: w, height: w, heights: heights, outlets: [Cell(column: 3, row: 3)], ridges: [],
            basin: [], canyon: [ErosionPainterCanyonCell(cell: Cell(column: 1, row: 0), drain: .south,
                                                         targetHeight: 0)],
            editable: [Cell(column: 0, row: 0)], fixedRain: fixed, epochs: 1, budget: 3)
        let field: [[ErosionPainterDrain]] = Builders.drains(w, w) { c, r in
            if c == 3 && r == 3 { return .outlet(0) }
            return r == 3 ? .toward(.east) : .toward(.south)
        }
        let flow: [[Int]] = Builders.grid(w, w) { _, _ in 1 }
        let report: ErosionPainterReport = Builders.report(width: w, height: w, start: heights, final: heights,
                                                           drains: field, flow: flow, epochs: 1, failure: nil)
        return Builders.snapshot(level, ErosionPainterArrangement(edits: [], clouds: placed), report,
                                 actionsLeft: 3, shownEpoch: 0)
    }

    /// The flat 4 × 4 board with one mesa of height 60 at (1, 3), the near row (top z 1.22).
    static func mesaBoard() throws -> Snapshot {
        var heights: [[Int]] = Builders.grid(4, 4) { _, _ in 0 }
        heights[3][1] = 60
        return try board(heights, fixed: [], placed: [])
    }

    /// The flat 4 × 4 board with a fixed cloud at (0, 3) and placed clouds at (2, 3) and (1, 2).
    static func cloudBoard() throws -> Snapshot {
        let heights: [[Int]] = Builders.grid(4, 4) { c, r in (c + r) % 3 }
        return try board(heights, fixed: [Cell(column: 0, row: 3)],
                         placed: [Cell(column: 2, row: 3), Cell(column: 1, row: 2)])
    }

    /// Every snapshot of the seeded cases.
    static func snapshots() throws -> [Snapshot] {
        var list: [Snapshot] = try certifiedSnapshots()
        list.append(try Builders.large())
        list.append(try Builders.large(shownEpoch: 0))
        list.append(try Builders.small())
        list.append(try Self.mesaBoard())
        list.append(try Self.cloudBoard())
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
        case .gauge: return "gauge"
        case .cloud: return "cloud"
        case .cell: return "cell"
        }
    }

    /// 500 seeded cases: pick, cell and cast equal the independent projection.
    @Test func fiveHundredSeededCasesEqualAnIndependentProjection() throws {
        let snapshots: [Snapshot] = try Self.snapshots()
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var kinds: [String: Int] = [:]
        var cellChecks: Int = 0
        for index in 0..<500 {
            let snapshot: Snapshot = snapshots[random.int(0...(snapshots.count - 1))]
            let size: Vec2 = Self.sizes[random.int(0...(Self.sizes.count - 1))]
            let orbit: Orbit = Self.orbit(&random)
            let camera: ErosionPainterCamera = orbit.camera(aspect: size.x / size.y)
            let view: PickerIndependentView = PickerIndependentView(camera: camera, orbit: orbit, size: size)
            let s: Double = Self.scale(snapshot)
            var point: Vec2 = Vec2(random.double() * size.x, random.double() * size.y)
            switch random.int(0...6) {
            case 0, 1:
                let cell: Cell = Cell(column: random.int(0...(snapshot.level.width - 1)),
                                      row: random.int(0...(snapshot.level.height - 1)))
                let t: SIMD3<Double> = Self.top(cell, snapshot)
                if let p = view.project(t) { point = Self.jitter(p, 0.7 * view.extent(s, at: t), &random) }
            case 2:
                let list: [(cell: Cell, fixed: Bool)] = Self.clouds(snapshot)
                if !list.isEmpty {
                    let c: SIMD3<Double> = Self.centre(list[random.int(0...(list.count - 1))].cell, snapshot)
                    let base: SIMD3<Double> = SIMD3(c.x, c.y, 1.42)
                    if let p = view.project(base) {
                        point = Self.jitter(p, view.extent(0.3 * s, at: base) + 16, &random)
                    }
                }
            case 3:
                if let p = view.project(SIMD3(-0.95 + random.double() * 1.9, -1.12, 0)) {
                    point = Self.jitter(p, 8, &random)
                }
            case 4:
                let y: Double = random.int(0...1) == 0 ? -1.24 : -1.34
                if let p = view.project(SIMD3(-0.95 + random.double() * 1.9, y, 0)) {
                    point = Self.jitter(p, 4, &random)
                }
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
            var wantCell: Cell? = nil
            if case .cell(let c) = Self.expected(point, view, snapshot, clouds: false) { wantCell = c }
            let gotCell: Cell? = Picker.cell(point, viewSize: size, snapshot: snapshot, orbit: orbit)
            #expect(gotCell == wantCell, "case \(index) (clouds skipped)")
            if wantCell != nil { cellChecks += 1 }
            if let wantCast = view.cast(point), let gotCast = Picker.cast(point, viewSize: size, orbit: orbit) {
                #expect(abs(wantCast.x - gotCast.x) < 1e-9 && abs(wantCast.y - gotCast.y) < 1e-9)
            }
        }
        for name in ["empty", "gauge", "cloud", "cell"] {
            #expect((kinds[name] ?? 0) >= 20, "\(name): \(kinds[name] ?? 0)")
        }
        #expect(cellChecks >= 100)
    }

    /// Gauge, bars, pip row, clouds with their fixed flag and the 12-point allowance, cells under clouds.
    @Test func thePrioritiesFollowTheReversePaintersOrder() throws {
        let size: Vec2 = Vec2(1000, 1000)
        var cloudsOverCells: Int = 0
        for snapshot in [try Builders.large(), try Builders.small(), try Self.cloudBoard()] {
            for orbit in Orbit.corners + [Orbit.authored] {
                let camera: ErosionPainterCamera = orbit.camera(aspect: 1)
                let view: PickerIndependentView = PickerIndependentView(camera: camera, orbit: orbit, size: size)
                let s: Double = Self.scale(snapshot)
                // The gauge, the actions bars and a pip.
                let gauge: Vec2 = try #require(view.project(SIMD3(0.3, -1.12, 0)))
                #expect(Picker.pick(gauge, viewSize: size, snapshot: snapshot, orbit: orbit) == .gauge)
                #expect(Picker.cell(gauge, viewSize: size, snapshot: snapshot, orbit: orbit) == nil)
                let bar: Vec2 = try #require(view.project(ErosionPainterSceneGeometry.actionsBar(0, snapshot)))
                #expect(Picker.pick(bar, viewSize: size, snapshot: snapshot, orbit: orbit) == .empty)
                let slots: Int = snapshot.level.canyon.count + snapshot.level.ridges.count + 3
                let step: Double = min(0.06, 1.8 / Double(slots - 1))
                let pip: Vec2 = try #require(view.project(SIMD3(-Double(slots - 1) / 2 * step, -1.24, 0)))
                #expect(Picker.pick(pip, viewSize: size, snapshot: snapshot, orbit: orbit) == .empty)
                // Each cloud at its projected centre: that cloud with its fixed flag (the latest drawn of any that
                // overlap), over the cell drawn there, which the cloud-skipping pick returns.
                for entry in Self.clouds(snapshot) {
                    let c: SIMD3<Double> = Self.centre(entry.cell, snapshot)
                    let p: Vec2 = try #require(view.project(SIMD3(c.x, c.y, 1.42)))
                    let want: Target = Self.expected(p, view, snapshot)
                    #expect(Picker.pick(p, viewSize: size, snapshot: snapshot, orbit: orbit) == want)
                    guard case .cloud(let cell, let fixed) = want else {
                        #expect(Bool(false), "no cloud at its own centre: \(entry.cell)")
                        continue
                    }
                    #expect(fixed == snapshot.level.fixedRain.contains(cell))
                    if case .cell(let under) = Self.expected(p, view, snapshot, clouds: false) {
                        cloudsOverCells += 1
                        #expect(Picker.cell(p, viewSize: size, snapshot: snapshot, orbit: orbit) == under)
                    }
                    // Within the 12-point allowance beyond the projected radius, not beyond it, when alone.
                    let r: Double = view.extent(0.3 * s, at: SIMD3(c.x, c.y, 1.42))
                    let near: Vec2 = Vec2(p.x, p.y - r - 11)
                    let far: Vec2 = Vec2(p.x, p.y - r - 13)
                    #expect(Picker.pick(near, viewSize: size, snapshot: snapshot, orbit: orbit)
                            == Self.expected(near, view, snapshot))
                    #expect(Picker.pick(far, viewSize: size, snapshot: snapshot, orbit: orbit)
                            == Self.expected(far, view, snapshot))
                }
            }
        }
        #expect(cloudsOverCells >= 20)
        // The fixed flag: the 4 × 4 cloud board's fixed cloud at (0, 3) and placed cloud at (2, 3), authored view.
        let board: Snapshot = try Self.cloudBoard()
        let view: PickerIndependentView = PickerIndependentView(camera: Orbit.authored.camera(aspect: 1),
                                                                orbit: .authored, size: size)
        let fixedCentre: SIMD3<Double> = Self.centre(Cell(column: 0, row: 3), board)
        let placedCentre: SIMD3<Double> = Self.centre(Cell(column: 2, row: 3), board)
        let fixedPoint: Vec2 = try #require(view.project(SIMD3(fixedCentre.x, fixedCentre.y, 1.42)))
        let placedPoint: Vec2 = try #require(view.project(SIMD3(placedCentre.x, placedCentre.y, 1.42)))
        #expect(Picker.pick(fixedPoint, viewSize: size, snapshot: board, orbit: .authored)
                == .cloud(Cell(column: 0, row: 3), fixed: true))
        #expect(Picker.pick(placedPoint, viewSize: size, snapshot: board, orbit: .authored)
                == .cloud(Cell(column: 2, row: 3), fixed: false))
    }

    /// Overlapping clouds or cell tops: the later drawn wins; the gauge outranks both.
    @Test func laterDrawnCloudsAndCellsWinWhereTheyOverlap() throws {
        // Over seeded points on three snapshots at every orbit corner and the authored view: wherever two clouds or two
        // cell tops overlap, the one drawn later wins; wherever the gauge overlaps a cloud or a cell, the gauge wins.
        var random: SeededRandom = SeededRandom(seed: Self.seed + 1)
        var cloudOverlaps: Int = 0
        var cellOverlaps: Int = 0
        var gaugeOverlaps: Int = 0
        for snapshot in [try Builders.large(), try Self.mesaBoard(), try Self.cloudBoard()] {
            for orbit in Orbit.corners + [Orbit.authored] {
                let size: Vec2 = Self.sizes[random.int(0...(Self.sizes.count - 1))]
                let camera: ErosionPainterCamera = orbit.camera(aspect: size.x / size.y)
                let view: PickerIndependentView = PickerIndependentView(camera: camera, orbit: orbit, size: size)
                let cloudList: [(cell: Cell, fixed: Bool)] = Self.clouds(snapshot)
                let order: [Cell] = Self.drawingOrder(snapshot)
                var tall: [Cell] = []
                for cell in order where Self.topZ(cell, snapshot) > 0.5 { tall.append(cell) }
                for _ in 0..<60 {
                    // Near a cloud or a tall top (where overlaps are), else anywhere.
                    var point: Vec2 = Vec2(random.double() * size.x, random.double() * size.y)
                    let roll: Int = random.int(0...2)
                    if roll == 0, !cloudList.isEmpty {
                        let c: SIMD3<Double> = Self.centre(cloudList[random.int(0...(cloudList.count - 1))].cell,
                                                           snapshot)
                        if let p = view.project(SIMD3(c.x, c.y, 1.42)) { point = Self.jitter(p, 24, &random) }
                    } else if roll == 1, !tall.isEmpty {
                        let t: SIMD3<Double> = Self.top(tall[random.int(0...(tall.count - 1))], snapshot)
                        if let p = view.project(t) {
                            point = Self.jitter(p, view.extent(0.6 * Self.scale(snapshot), at: t), &random)
                        }
                    }
                    let got: Target = Picker.pick(point, viewSize: size, snapshot: snapshot, orbit: orbit)
                    var hitClouds: [Cell] = []
                    for entry in cloudList where Self.onCloud(point, entry.cell, view, snapshot) {
                        hitClouds.append(entry.cell)
                    }
                    var hitCells: [Cell] = []
                    for cell in order where Self.onTop(point, cell, view, snapshot) { hitCells.append(cell) }
                    if let c = view.cast(point) {
                        if Self.onEmptyRow(c, snapshot) { continue }
                        if Self.onGaugePlate(c) {
                            if !hitClouds.isEmpty || !hitCells.isEmpty { gaugeOverlaps += 1 }
                            #expect(got == .gauge)
                            continue
                        }
                    }
                    if hitClouds.count >= 2, let last = hitClouds.last {
                        cloudOverlaps += 1
                        #expect(got == .cloud(last, fixed: snapshot.level.fixedRain.contains(last)))
                    } else if hitClouds.isEmpty, hitCells.count >= 2, let last = hitCells.last {
                        cellOverlaps += 1
                        #expect(got == .cell(last))
                    }
                }
            }
        }
        #expect(cellOverlaps >= 20, "cells \(cellOverlaps)")
        #expect(cloudOverlaps >= 5, "clouds \(cloudOverlaps)")
        #expect(gaugeOverlaps >= 1, "gauge \(gaugeOverlaps)")
    }

    /// The gauge outranks clouds and cell tops projected over its plate.
    @Test func theGaugeOutranksTheCloudsAndCellsDrawnOverIt() throws {
        // Points on the projected plate (21 × 3 plane points) of three snapshots at three view sizes (aspects 0.4, 1
        // and 2.5), every orbit corner and the authored view: always the gauge, also where a cloud or a cell top is
        // projected over the same point.
        var overlaps: Int = 0
        for snapshot in [try Builders.large(), try Self.mesaBoard(), try Self.cloudBoard()] {
            for orbit in Orbit.corners + [Orbit.authored] {
                for size in [Vec2(320, 800), Vec2(600, 600), Vec2(1000, 400)] {
                    let camera: ErosionPainterCamera = orbit.camera(aspect: size.x / size.y)
                    let view: PickerIndependentView = PickerIndependentView(camera: camera, orbit: orbit, size: size)
                    for i in 0...20 {
                        for j in 0...2 {
                            let x: Double = -0.94 + Double(i) / 20 * 1.88
                            let y: Double = -1.12 - 0.04 + Double(j) / 2 * 0.08
                            let p: Vec2 = try #require(view.project(SIMD3(x, y, 0)))
                            if Self.expected(p, view, snapshot) != .gauge { continue }
                            #expect(Picker.pick(p, viewSize: size, snapshot: snapshot, orbit: orbit) == .gauge)
                            #expect(Picker.cell(p, viewSize: size, snapshot: snapshot, orbit: orbit) == nil)
                            var under: Bool = false
                            for entry in Self.clouds(snapshot) where Self.onCloud(p, entry.cell, view, snapshot) {
                                under = true
                            }
                            for cell in Self.drawingOrder(snapshot) where Self.onTop(p, cell, view, snapshot) {
                                under = true
                            }
                            if under { overlaps += 1 }
                        }
                    }
                }
            }
        }
        #expect(overlaps >= 50, "overlaps \(overlaps)")
    }

    /// Whether plane point `c` lies on the gauge plate, written here.
    static func onGaugePlate(_ c: Vec2) -> Bool { c.x >= -0.95 && c.x <= 0.95 && abs(c.y + 1.12) <= 0.045 }

    /// A tall mesa in front hides the cell behind it, as drawn (research R2).
    @Test func aTallMesaInFrontHidesTheCellBehindIt() throws {
        let snapshot: Snapshot = try Self.mesaBoard()
        let mesa: Cell = Cell(column: 1, row: 3)
        var hidden: Int = 0
        for orbit in Orbit.corners + [Orbit.authored, Orbit(yaw: 0.2, pitch: 0.1)] {
            for size in Self.sizes {
                let camera: ErosionPainterCamera = orbit.camera(aspect: size.x / size.y)
                let view: PickerIndependentView = PickerIndependentView(camera: camera, orbit: orbit, size: size)
                // The mesa's top centre: the mesa, though the finger's ray reaches the ground behind it.
                let p: Vec2 = try #require(view.project(Self.top(mesa, snapshot)))
                #expect(Picker.pick(p, viewSize: size, snapshot: snapshot, orbit: orbit) == .cell(mesa))
                #expect(Picker.cell(p, viewSize: size, snapshot: snapshot, orbit: orbit) == mesa)
                // Which flat cell's top the same point also covers (drawn earlier, so hidden by the mesa).
                for cell in Self.drawingOrder(snapshot) where cell != mesa && Self.onTop(p, cell, view, snapshot) {
                    hidden += 1
                    #expect(cell.row < mesa.row, "\(cell) at \(orbit)")
                }
            }
        }
        // At the authored view the mesa's top centre covers cell (1, 1) two rows behind it.
        let size: Vec2 = Vec2(600, 900)
        let view: PickerIndependentView = PickerIndependentView(camera: Orbit.authored.camera(aspect: size.x / size.y),
                                                                orbit: .authored, size: size)
        let p: Vec2 = try #require(view.project(Self.top(mesa, snapshot)))
        #expect(Self.onTop(p, Cell(column: 1, row: 1), view, snapshot))
        let cast: Vec2 = try #require(Picker.cast(p, viewSize: size, orbit: .authored))
        #expect(cast.y > Self.centre(Cell(column: 1, row: 2), snapshot).y)
        #expect(hidden >= 10, "hidden \(hidden)")
        // Lower the mesa to the plain: the same point picks the cell behind.
        let flat: [[Int]] = Builders.grid(4, 4) { _, _ in 0 }
        let plain: Snapshot = try Self.board(flat, fixed: [], placed: [])
        #expect(Picker.pick(p, viewSize: size, snapshot: plain, orbit: .authored) == .cell(Cell(column: 1, row: 1)))
    }

    /// Non-finite points and unusable sizes are empty space; wild orbits are clamped.
    @Test func nonFiniteInputAndUnusableSizesAreEmptySpace() throws {
        let snapshot: Snapshot = try Self.cloudBoard()
        let good: Vec2 = Vec2(300, 400)
        let size: Vec2 = Vec2(600, 900)
        let bad: [Vec2] = [Vec2(Double.nan, 400), Vec2(300, Double.infinity), Vec2(-Double.infinity, Double.nan)]
        for point in bad {
            #expect(Picker.pick(point, viewSize: size, snapshot: snapshot, orbit: .authored) == .empty)
            #expect(Picker.cell(point, viewSize: size, snapshot: snapshot, orbit: .authored) == nil)
            #expect(Picker.cast(point, viewSize: size, orbit: .authored) == nil)
        }
        let sizes: [Vec2] = [Vec2(0, 900), Vec2(600, 0), Vec2(-600, 900), Vec2(600, -1), Vec2(Double.nan, 900),
                             Vec2(600, Double.infinity), Vec2(0, 0)]
        for unusable in sizes {
            #expect(Picker.pick(good, viewSize: unusable, snapshot: snapshot, orbit: .authored) == .empty)
            #expect(Picker.cell(good, viewSize: unusable, snapshot: snapshot, orbit: .authored) == nil)
            #expect(Picker.cast(good, viewSize: unusable, orbit: .authored) == nil)
        }
        // Far outside the view: empty space; a wild orbit is clamped, so picking stays defined.
        #expect(Picker.pick(Vec2(-5000, -5000), viewSize: size, snapshot: snapshot, orbit: .authored) == .empty)
        let wild: Orbit = Orbit(yaw: Double.nan, pitch: 40)
        #expect(Picker.pick(good, viewSize: size, snapshot: snapshot, orbit: wild)
                == Picker.pick(good, viewSize: size, snapshot: snapshot, orbit: wild.clamped()))
        #expect(Picker.cast(good, viewSize: size, orbit: wild) == Picker.cast(good, viewSize: size,
                                                                              orbit: wild.clamped()))
        #expect(Picker.allowance == 12)
        // Deterministic: the same input twice gives the same pick.
        #expect(Picker.pick(good, viewSize: size, snapshot: snapshot, orbit: .authored)
                == Picker.pick(good, viewSize: size, snapshot: snapshot, orbit: .authored))
    }

    /// The epoch formula with its rounding and clamps (clarification Q2).
    @Test func theGaugeMapsPlaneXToTheShownEpoch() {
        #expect(Picker.epoch(atPlaneX: -0.95, epochsRun: 40) == 0)
        #expect(Picker.epoch(atPlaneX: 0.95, epochsRun: 40) == 40)
        #expect(Picker.epoch(atPlaneX: -2, epochsRun: 40) == 0 && Picker.epoch(atPlaneX: 2, epochsRun: 40) == 40)
        #expect(Picker.epoch(atPlaneX: 0, epochsRun: 5) == 3)       // 2.5 rounds away from zero
        #expect(Picker.epoch(atPlaneX: 0, epochsRun: 4) == 2)
        #expect(Picker.epoch(atPlaneX: Double.nan, epochsRun: 5) == 0)
        #expect(Picker.epoch(atPlaneX: Double.infinity, epochsRun: 5) == 0)
        #expect(Picker.epoch(atPlaneX: 0.5, epochsRun: 0) == 0)
        #expect(Picker.epoch(atPlaneX: 0.5, epochsRun: -3) == 0)
        var random: SeededRandom = SeededRandom(seed: Self.seed + 2)
        for _ in 0..<200 {
            let x: Double = -1.2 + random.double() * 2.4
            let run: Int = random.int(1...64)
            let raw: Double = ((x + 0.95) / 1.9 * Double(run)).rounded(.toNearestOrAwayFromZero)
            let want: Int = Int(min(max(raw, 0), Double(run)))
            #expect(Picker.epoch(atPlaneX: x, epochsRun: run) == want)
        }
    }

    /// A finger on the gauge casts to its plane x and epoch at every orbit corner.
    @Test func theGaugeCastGivesTheEpochUnderTheFingerAtEveryOrbit() throws {
        let size: Vec2 = Vec2(700, 900)
        for orbit in Orbit.corners + [Orbit.authored] {
            let camera: ErosionPainterCamera = orbit.camera(aspect: size.x / size.y)
            let view: PickerIndependentView = PickerIndependentView(camera: camera, orbit: orbit, size: size)
            for k in 0...8 {
                let x: Double = -0.95 + Double(k) / 8 * 1.9
                let p: Vec2 = try #require(view.project(SIMD3(x, -1.12, 0)))
                let c: Vec2 = try #require(Picker.cast(p, viewSize: size, orbit: orbit))
                #expect(abs(c.x - x) < 1e-9 && abs(c.y + 1.12) < 1e-9)
                #expect(Picker.epoch(atPlaneX: c.x, epochsRun: 8) == k)
            }
        }
    }
}
