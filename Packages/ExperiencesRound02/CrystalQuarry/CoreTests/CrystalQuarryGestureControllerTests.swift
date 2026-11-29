// CrystalQuarryGestureControllerTests — feature 534 (R02-G24-04) T-R02G2404-004 (FR-R02G2404-001 … 005, 008 … 010,
// 012; SC-R02G2404-001, 002, 006; clarifications Q2–Q4). The gesture controller driven by scripted pointer sequences on
// certified levels at several orbits: strokes in every direction (both senses of the four sectors) preview and send
// `plane.select` (only when another plane is selected) then `cell.split` exactly when the kernel accepts them, and
// undo takes back the split, then the selection, one record at a time; refused strokes (bedrock, lifted, no action
// left) send nothing and name the refusal with its reason code; ambiguous strokes, strokes in a direction the level
// lacks and strokes from empty space send nothing and say why; taps lift plain cells, put lifted pieces back and
// inspect gems and bedrock (a second tap clears); presses preview the lift or unlift and send it on release over the
// same piece, say "Bedrock stays" on bedrock, and send nothing elsewhere, without a ghost or after a 10 … 16 point
// slide; second fingers cancel and orbit; cancels clear the preview; gestures outside playing send no kernel action
// and give the stage's reason; a double tap on empty space resets the view; unusable input is empty space. Touch
// points come from the slab's front face (y = −0.2, the spec's cell formula restated) through the orbit's camera and
// are confirmed with the picker's contract (`pick`), so the tests hold for any picker satisfying it; the expected
// direction and plane are computed independently (θ = atan2(−Δr, Δc) folded, nearest k − 0.5 at the midpoint) and the
// expected sends by applying them to a copy of the experience core. Host-run (`swift test`); explicit types, plain
// loops (CI type-check rule). Modelled on `ErosionPainterGestureControllerTests` (feature 524).
import Foundation
@testable import CrystalQuarryCore
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreScenes

/// A deterministic SplitMix64 generator for the seeded cases.
private struct GestureRandom {
    /// The generator state.
    var state: UInt64

    /// The next 64 random bits.
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z: UInt64 = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A whole number 0 ..< `bound` (`bound` > 0).
    mutating func below(_ bound: Int) -> Int { Int(next() % UInt64(bound)) }
}

/// A scripted pointer sequence against one controller.
private struct GestureScript {
    /// The controller under test.
    var controller: CrystalQuarryGestureController = CrystalQuarryGestureController()
    /// The current event timestamp in seconds.
    var time: Double = 100
    /// The drawn snapshot passed with every event.
    var snapshot: CrystalQuarrySceneSnapshot
    /// The view size in points.
    var viewSize: Vec2
    /// The orbit passed with every event.
    var orbit: CrystalQuarryViewOrbit

    /// A script for `snapshot` in a view of `viewSize` at `orbit`.
    init(snapshot: CrystalQuarrySceneSnapshot, viewSize: Vec2, orbit: CrystalQuarryViewOrbit = .authored) {
        self.snapshot = snapshot
        self.viewSize = viewSize
        self.orbit = orbit
    }

    /// Sends one event of pointer `id` in `phase` at `point`, `dt` seconds after the previous one.
    mutating func event(_ id: Int, _ phase: PointerPhase, _ point: Vec2,
                        dt: Double = 0.02) -> [CrystalQuarryGestureAction] {
        time += dt
        let e: PointerEvent = PointerEvent(id: id, phase: phase, location: point, timestamp: time)
        let actions: [CrystalQuarryGestureAction] = controller.handle(e, viewSize: viewSize, snapshot: snapshot,
                                                                      orbit: orbit)
        // As the presenter does: a turned orbit is stored and passed with the next event.
        for action in actions {
            if case .orbit(let turned) = action { orbit = turned }
        }
        return actions
    }

    /// A tap at `point` held `held` seconds.
    mutating func tap(_ point: Vec2, held: Double = 0.1) -> [CrystalQuarryGestureAction] {
        let down: [CrystalQuarryGestureAction] = event(1, .began, point, dt: 0.6)
        return down + event(1, .ended, point, dt: held)
    }

    /// A press at `point`: down, a 1-point move 0.6 s later (the press is decided), released at `release` (default
    /// the press point) 0.05 s after that.
    mutating func press(_ point: Vec2, release: Vec2? = nil) -> [CrystalQuarryGestureAction] {
        var actions: [CrystalQuarryGestureAction] = event(1, .began, point, dt: 0.6)
        actions += event(1, .moved, Vec2(point.x + 1, point.y), dt: 0.6)
        actions += event(1, .ended, release ?? point, dt: 0.05)
        return actions
    }

    /// A drag of pointer 1 from `from` to `to` in `steps` moves, released at `to`.
    mutating func drag(_ from: Vec2, _ to: Vec2, steps: Int = 8) -> [CrystalQuarryGestureAction] {
        var actions: [CrystalQuarryGestureAction] = event(1, .began, from, dt: 0.6)
        for step in 1...steps {
            let t: Double = Double(step) / Double(steps)
            let p: Vec2 = Vec2(from.x + (to.x - from.x) * t, from.y + (to.y - from.y) * t)
            actions += event(1, .moved, p)
        }
        actions += event(1, .ended, to)
        return actions
    }
}

@Suite struct CrystalQuarryGestureControllerTests {
    typealias Controller = CrystalQuarryGestureController
    typealias Action = CrystalQuarryGestureAction
    typealias Core = CrystalQuarryExperienceCore
    typealias Cell = CrystalQuarryCell
    typealias Snapshot = CrystalQuarrySceneSnapshot
    typealias Orbit = CrystalQuarryViewOrbit
    typealias Pick = CrystalQuarryPickTarget

    /// The seed of every seeded test of this feature.
    static let seed: UInt64 = 2_524
    /// A phone-sized portrait view.
    static let phone: Vec2 = Vec2(390, 844)
    /// The orbits the tests use: authored and two turned ones within bounds.
    static let orbits: [Orbit] = [.authored, Orbit(yaw: 0.45, pitch: 0.3), Orbit(yaw: -0.6, pitch: -0.2)]
    /// Certified levels whose candidates certify quickly, of lattices 5 × 4 … 7 × 6, with bedrock and different
    /// cleavage sets (directions missing in most).
    static let numbers: [Int] = [4, 9, 20, 36, 61, 72, 74]
    /// Stroke deltas (Δc, Δr) in lattice units: both senses of horizontal, vertical, rising and falling.
    static let deltas: [(Double, Double)] = [(1.5, 0), (-1.5, 0), (0, -1.5), (0, 1.5), (1.2, -1.2), (-1.2, 1.2),
                                             (1.2, 1.2), (-1.2, -1.2)]
    /// Where a stroke starts inside its cell, in lattice units from the centre (no stroke midpoint ties).
    static let startOffset: (Double, Double) = (0.2, 0.1)

    // MARK: Helpers

    /// The opening of level `number`.
    static func core(_ number: Int) throws -> Core { try Core.opening(number: number) }

    /// `core` after `control` with `values`, which must be accepted.
    static func accepted(_ core: Core, _ control: String, _ values: [Double] = []) -> Core {
        var next: Core = core
        let result: ActionResult = next.apply(ExperienceAction(control: control, values: values, step: 0))
        #expect(result.isAccepted, "\(control) \(values): \(result.code)")
        return next
    }

    /// The point of lattice coordinates (u, v) on the slab's front face, raised by `lift`:
    /// ((u + 0.5 − W/2)·s, −0.2, 0.1 + (H − v − 0.5)·s + lift).
    static func world(_ u: Double, _ v: Double, _ snapshot: Snapshot, lift: Double = 0) -> SIMD3<Double> {
        let s: Double = snapshot.fitScale
        let w: Double = Double(snapshot.level.width)
        let h: Double = Double(snapshot.level.height)
        return SIMD3((u + 0.5 - w / 2) * s, -0.2, 0.1 + (h - v - 0.5) * s + lift)
    }

    /// `world` in view points of a `viewSize` view at `orbit`.
    static func viewPoint(_ world: SIMD3<Double>, viewSize: Vec2, orbit: Orbit) -> Vec2? {
        let camera: CrystalQuarryCamera = orbit.camera(aspect: viewSize.x / viewSize.y)
        guard let p = CrystalQuarrySceneGeometry.project(world, camera: camera) else { return nil }
        return Vec2(p.x * viewSize.x, p.y * viewSize.y)
    }

    /// The picker's target at `point`.
    static func pick(_ point: Vec2, _ snapshot: Snapshot, viewSize: Vec2, orbit: Orbit) -> Pick {
        CrystalQuarryPicker.pick(point, viewSize: viewSize, snapshot: snapshot, orbit: orbit)
    }

    /// A view point inside `cell` (its centre or an offset of a quarter cell) raised by `lift` where the picker gives
    /// `want`; nil when none does.
    static func point(_ cell: Cell, picking want: Pick, _ snapshot: Snapshot, viewSize: Vec2, orbit: Orbit,
                      lift: Double = 0) -> Vec2? {
        let offsets: [(Double, Double)] = [(0, 0), (0.25, 0), (-0.25, 0), (0, 0.25), (0, -0.25), (0.3, 0.3),
                                           (-0.3, -0.3)]
        for offset in offsets {
            let w: SIMD3<Double> = world(Double(cell.column) + offset.0, Double(cell.row) + offset.1, snapshot,
                                         lift: lift)
            guard let p = viewPoint(w, viewSize: viewSize, orbit: orbit) else { continue }
            if pick(p, snapshot, viewSize: viewSize, orbit: orbit) == want { return p }
        }
        return nil
    }

    /// Every cell of `snapshot`'s level in row order.
    static func allCells(_ snapshot: Snapshot) -> [Cell] {
        var cells: [Cell] = []
        for row in 0..<snapshot.level.height {
            for column in 0..<snapshot.level.width { cells.append(Cell(column: column, row: row)) }
        }
        return cells
    }

    /// Whether `cell` lies in a bedrock chunk.
    static func isBedrock(_ cell: Cell, _ snapshot: Snapshot) -> Bool {
        snapshot.level.isBedrock(chunk: snapshot.report.chunks[cell.row][cell.column])
    }

    /// Whether a node sits on `cell`.
    static func hasNode(_ cell: Cell, _ snapshot: Snapshot) -> Bool {
        for node in snapshot.level.nodes where node.cell == cell { return true }
        return false
    }

    /// Whether `cell`'s piece is lifted.
    static func isLifted(_ cell: Cell, _ snapshot: Snapshot) -> Bool {
        snapshot.report.lifted.contains(snapshot.report.pieces[cell.row][cell.column])
    }

    /// The cells of remaining loose pieces without a node (a tap lifts them while playing).
    static func plainCells(_ snapshot: Snapshot) -> [Cell] {
        var cells: [Cell] = []
        for cell in allCells(snapshot)
        where !isBedrock(cell, snapshot) && !hasNode(cell, snapshot) && !isLifted(cell, snapshot) {
            cells.append(cell)
        }
        return cells
    }

    /// The bedrock cells without a node.
    static func bedrockCells(_ snapshot: Snapshot) -> [Cell] {
        var cells: [Cell] = []
        for cell in allCells(snapshot) where isBedrock(cell, snapshot) && !hasNode(cell, snapshot) {
            cells.append(cell)
        }
        return cells
    }

    /// The first cell of `cells` with a point picking `.cell(cell)`.
    static func visible(_ cells: [Cell], _ snapshot: Snapshot, viewSize: Vec2,
                        orbit: Orbit) -> (cell: Cell, point: Vec2)? {
        for cell in cells {
            if let p = point(cell, picking: .cell(cell), snapshot, viewSize: viewSize, orbit: orbit) {
                return (cell, p)
            }
        }
        return nil
    }

    /// The first gem of a loose piece (not lifted) with a point picking it.
    static func visibleGem(_ snapshot: Snapshot, viewSize: Vec2, orbit: Orbit) -> (cell: Cell, point: Vec2)? {
        for (index, node) in snapshot.level.nodes.enumerated()
        where !isBedrock(node.cell, snapshot) && !isLifted(node.cell, snapshot) {
            if let p = point(node.cell, picking: .gem(node: index, cell: node.cell), snapshot, viewSize: viewSize,
                             orbit: orbit) {
                return (node.cell, p)
            }
        }
        return nil
    }

    /// A point that picks empty space in `snapshot` at `orbit`.
    static func emptyPoint(_ snapshot: Snapshot, viewSize: Vec2, orbit: Orbit) -> Vec2? {
        let candidates: [Vec2] = [Vec2(8, 8), Vec2(viewSize.x - 8, 8), Vec2(8, viewSize.y - 8),
                                  Vec2(viewSize.x - 8, viewSize.y - 8)]
        for p in candidates where pick(p, snapshot, viewSize: viewSize, orbit: orbit) == .empty { return p }
        return nil
    }

    /// The `.send` actions of `actions` as controls and values.
    static func sends(_ actions: [Action]) -> [Action] {
        var result: [Action] = []
        for action in actions {
            if case .send = action { result.append(action) }
        }
        return result
    }

    /// The previews of `actions`.
    static func previews(_ actions: [Action]) -> [[CrystalQuarryAction]] {
        var result: [[CrystalQuarryAction]] = []
        for action in actions {
            if case .preview(let change) = action { result.append(change) }
        }
        return result
    }

    /// The explanations of `actions`.
    static func explanations(_ actions: [Action]) -> [String] {
        var result: [String] = []
        for action in actions {
            if case .explain(let text) = action { result.append(text) }
        }
        return result
    }

    /// The values of `cell`.
    static func values(_ cell: Cell) -> [Double] { [Double(cell.column), Double(cell.row)] }

    /// The direction of a stroke of lattice delta (Δc, Δr), computed independently: θ = atan2(−Δr, Δc) folded into
    /// [0°, 180°), sectors 45° wide centred on 0°, 45°, 90° and 135°.
    static func direction(_ delta: (Double, Double)) -> CrystalQuarryCleavage {
        var theta: Double = atan2(-delta.1, delta.0) * 180 / Double.pi
        if theta < 0 { theta += 180 }
        if theta >= 180 { theta -= 180 }
        if theta < 22.5 || theta >= 157.5 { return .horizontal }
        if theta < 67.5 { return .rising }
        if theta < 112.5 { return .vertical }
        return .falling
    }

    /// The level plane of `direction` whose k − 0.5 is nearest to the midpoint's r, c, c + r or c − r, ties to the
    /// lower k; nil when the level has none of that direction.
    static func plane(_ direction: CrystalQuarryCleavage, midpoint: (Double, Double),
                      level: CrystalQuarryLevel) -> CrystalQuarryPlane? {
        let value: Double
        switch direction {
        case .horizontal: value = midpoint.1
        case .vertical: value = midpoint.0
        case .rising: value = midpoint.0 + midpoint.1
        case .falling: value = midpoint.0 - midpoint.1
        }
        var best: CrystalQuarryPlane? = nil
        var bestDistance: Double = Double.infinity
        for plane in level.planes where plane.direction == direction {
            let distance: Double = abs(Double(plane.offset) - 0.5 - value)
            if distance < bestDistance - 1e-9 {
                best = plane
                bestDistance = distance
            }
        }
        return best
    }

    /// A stroke from `cell` (started at ``startOffset`` inside it) by `delta` in view points, when the start picks
    /// the cell, the end stays inside the slab and the stroke is at least 20 points long; with its lattice midpoint.
    static func stroke(_ cell: Cell, _ delta: (Double, Double), _ snapshot: Snapshot, viewSize: Vec2,
                       orbit: Orbit) -> (from: Vec2, to: Vec2, midpoint: (Double, Double))? {
        let u: Double = Double(cell.column) + startOffset.0
        let v: Double = Double(cell.row) + startOffset.1
        let eu: Double = u + delta.0
        let ev: Double = v + delta.1
        guard eu >= -0.5, eu <= Double(snapshot.level.width) - 0.5, ev >= -0.5,
              ev <= Double(snapshot.level.height) - 0.5,
              let from = viewPoint(world(u, v, snapshot), viewSize: viewSize, orbit: orbit),
              let to = viewPoint(world(eu, ev, snapshot), viewSize: viewSize, orbit: orbit),
              pick(from, snapshot, viewSize: viewSize, orbit: orbit) == .cell(cell),
              (to - from).length >= 20 else { return nil }
        return (from, to, (u + delta.0 / 2, v + delta.1 / 2))
    }

    /// The expected sends of a stroke snapped to `plane` from `cell` on `core`, judged by applying them to a copy of
    /// the core: the sends when every action is accepted, else nil with the refusal's code.
    /// The kernel's reason code inside an adapter rejection code (`action.rule.<code>` for a rule refusal).
    static func kernelCode(_ code: String) -> String {
        code.hasPrefix("action.rule.") ? String(code.dropFirst("action.rule.".count)) : code
    }

    static func expectedStroke(_ plane: CrystalQuarryPlane, _ cell: Cell,
                               _ core: Core) -> (sends: [Action]?, code: String) {
        var copy: Core = core
        var sends: [Action] = []
        if plane != core.play.selected {
            let index: Int = core.play.level.planes.firstIndex(of: plane) ?? -1
            let result: ActionResult = copy.apply(ExperienceAction(control: "plane.select",
                                                                   values: [Double(index)], step: 0))
            if !result.isAccepted { return (nil, kernelCode(result.code)) }
            sends.append(.send("plane.select", [Double(index)]))
        }
        let split: ActionResult = copy.apply(ExperienceAction(control: "cell.split", values: values(cell), step: 0))
        if !split.isAccepted { return (nil, kernelCode(split.code)) }
        sends.append(.send("cell.split", values(cell)))
        return (sends, "")
    }

    /// The delta of `deltas` in `direction` keeping a stroke from `cell` inside the slab, if any.
    static func delta(_ direction: CrystalQuarryCleavage, from cell: Cell, _ snapshot: Snapshot,
                      viewSize: Vec2, orbit: Orbit) -> (from: Vec2, to: Vec2)? {
        for d in deltas where Self.direction(d) == direction {
            if let s = stroke(cell, d, snapshot, viewSize: viewSize, orbit: orbit) { return (s.from, s.to) }
        }
        return nil
    }

    // MARK: Constants (FR-010)

    @Test func constantsEqualFeature524() {
        #expect(Controller.tapDistance == 10)
        #expect(Controller.dragDistance == 16)
        #expect(Controller.tapDuration == 0.5)
        #expect(Controller.doubleTapWindow == 0.35)
        #expect(Controller.doubleTapDistance == 22)
        #expect(abs(Controller.yawPerViewWidth - Double.pi / 2) < 1e-15)
        #expect(abs(Controller.pitchPerViewHeight - Double.pi / 3) < 1e-15)
        #expect(Controller.finishedReason == "The play is over: undo or go to the next level")
        #expect(Controller.notRunningReason == "The level is not being played")
        #expect(Controller.bedrockReason == "Bedrock stays")
        #expect(Controller.offSlabReason == "Start the stroke on the slab")
        #expect(Controller.ambiguousReason == "Ambiguous direction")
        #expect(Controller.missingPlaneReason(.rising) == "No rising plane in this level")
        #expect(Controller.missingPlaneReason(.horizontal) == "No horizontal plane in this level")
        let stopped: [CrystalQuarryStage] = [.won, .failed, .result]
        for stage in stopped { #expect(Controller.stageReason(stage) == Controller.finishedReason) }
        let idle: [CrystalQuarryStage] = [.loading, .tutorial, .paused]
        for stage in idle { #expect(Controller.stageReason(stage) == Controller.notRunningReason) }
        #expect(Controller.refusalReason(.budget) == "The stroke cannot split here (r02-g24.budget)")
        #expect(Controller.refusalReason(.action("bedrock"))
            == "The stroke cannot split here (r02-g24.action: bedrock)")
    }

    @Test func sendsNameTheAdapterControls() throws {
        let level: CrystalQuarryLevel = try Core.level(number: 4)
        let cell: Cell = Cell(column: 2, row: 3)
        #expect(Controller.send(.split(cell), level: level) == .send("cell.split", [2, 3]))
        #expect(Controller.send(.lift(cell), level: level) == .send("cell.lift", [2, 3]))
        #expect(Controller.send(.unlift(cell), level: level) == .send("cell.unlift", [2, 3]))
        #expect(Controller.send(.rotate, level: level) == nil)
        #expect(Controller.send(.unsplit, level: level) == nil)
        #expect(Controller.send(.commit, level: level) == nil)
        for index in level.planes.indices {
            #expect(Controller.send(.select(level.planes[index]), level: level)
                == .send("plane.select", [Double(index)]))
        }
        #expect(Controller.send(.select(CrystalQuarryPlane(direction: .horizontal, offset: 99)), level: level) == nil)
        let ids: [String] = ["plane.select", "cell.split", "cell.lift", "cell.unlift"]
        for id in ids { #expect(Core.actionIDs.contains(id)) }
    }

    // MARK: Strokes (FR-001, 002, 009; SC-001, 006)

    @Test func strokesInEveryDirectionSendWhatTheKernelAccepts() throws {
        var sent: Int = 0
        var refused: Int = 0
        var missing: Int = 0
        var seen: Set<CrystalQuarryCleavage> = []
        for number in Self.numbers {
            let core: Core = try Self.core(number)
            let snapshot: Snapshot = core.snapshotForRendering
            for orbit in Self.orbits {
                var cellsUsed: Int = 0
                for cell in Self.plainCells(snapshot) where cellsUsed < 2 {
                    var used: Bool = false
                    for d in Self.deltas {
                        guard let s = Self.stroke(cell, d, snapshot, viewSize: Self.phone, orbit: orbit) else {
                            continue
                        }
                        used = true
                        let direction: CrystalQuarryCleavage = Self.direction(d)
                        var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone,
                                                                  orbit: orbit)
                        let actions: [Action] = script.drag(s.from, s.to)
                        #expect(script.controller.state == .idle)
                        guard let plane = Self.plane(direction, midpoint: s.midpoint, level: snapshot.level) else {
                            #expect(actions == [.explain(Controller.missingPlaneReason(direction))])
                            missing += 1
                            continue
                        }
                        seen.insert(direction)
                        let kernel: [CrystalQuarryAction] = plane == snapshot.selected
                            ? [.split(cell)] : [.select(plane), .split(cell)]
                        #expect(Self.previews(actions).last == kernel, "level \(number) \(cell) \(d)")
                        let expected: (sends: [Action]?, code: String) = Self.expectedStroke(plane, cell, core)
                        if let sends = expected.sends {
                            #expect(Self.sends(actions) == sends, "level \(number) \(cell) \(d)")
                            #expect(actions.last == .clearPreview)
                            sent += 1
                        } else {
                            #expect(Self.sends(actions).isEmpty)
                            #expect(actions.contains(.clearPreview))
                            let words: [String] = Self.explanations(actions)
                            #expect(words.count == 1, "\(words)")
                            if let first = words.first { #expect(first.contains(expected.code), "\(words)") }
                            refused += 1
                        }
                    }
                    if used { cellsUsed += 1 }
                }
            }
        }
        #expect(sent > 0)
        #expect(refused > 0)
        #expect(missing > 0)
        #expect(seen.count == 4)
    }

    @Test func undoTakesBackAStrokeOneRecordAtATime() throws {
        var checked: Bool = false
        for number in Self.numbers where !checked {
            let core: Core = try Self.core(number)
            let snapshot: Snapshot = core.snapshotForRendering
            for cell in Self.plainCells(snapshot) where !checked {
                for d in Self.deltas where !checked {
                    guard let s = Self.stroke(cell, d, snapshot, viewSize: Self.phone, orbit: .authored),
                          let plane = Self.plane(Self.direction(d), midpoint: s.midpoint, level: snapshot.level),
                          plane != snapshot.selected, Self.expectedStroke(plane, cell, core).sends != nil else {
                        continue
                    }
                    var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
                    let sends: [Action] = Self.sends(script.drag(s.from, s.to))
                    #expect(sends.count == 2)
                    var played: Core = core
                    for send in sends {
                        guard case .send(let control, let values) = send else { continue }
                        played = Self.accepted(played, control, values)
                    }
                    #expect(played.play.selected == plane)
                    #expect(played.play.plan.splits.count == core.play.plan.splits.count + 1)
                    let records: Int = played.play.records.count
                    // The first undo takes back the split only; the selection stays.
                    played = Self.accepted(played, "play.undo")
                    #expect(played.play.plan == core.play.plan)
                    #expect(played.play.selected == plane)
                    #expect(played.play.records.count == records + 1)
                    // The second takes back the selection.
                    played = Self.accepted(played, "play.undo")
                    #expect(played.play.selected == core.play.selected)
                    #expect(played.play.fingerprint == core.play.fingerprint)
                    #expect(played.play.records.count == records + 2)
                    let third: ActionResult = played.apply(ExperienceAction(control: "play.undo", values: [], step: 0))
                    #expect(!third.isAccepted)
                    checked = true
                }
            }
        }
        #expect(checked)
    }

    @Test func refusedStrokesSendNothingAndNameTheRefusal() throws {
        var bedrock: Int = 0
        var lifted: Int = 0
        var budget: Int = 0
        for number in Self.numbers {
            let core: Core = try Self.core(number)
            let snapshot: Snapshot = core.snapshotForRendering
            let direction: CrystalQuarryCleavage = snapshot.level.planes[0].direction
            // A stroke starting on bedrock.
            for cell in Self.bedrockCells(snapshot) {
                guard let s = Self.delta(direction, from: cell, snapshot, viewSize: Self.phone, orbit: .authored)
                else { continue }
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
                let actions: [Action] = script.drag(s.from, s.to)
                #expect(Self.sends(actions).isEmpty)
                #expect(Self.explanations(actions).last == Controller.refusalReason(.action("bedrock")))
                bedrock += 1
                break
            }
            // A stroke starting on a lifted piece.
            if let first = Self.plainCells(snapshot).first {
                let liftedCore: Core = Self.accepted(core, "cell.lift", Self.values(first))
                let raised: Snapshot = liftedCore.snapshotForRendering
                let height: Double = CrystalQuarrySceneGeometry.lift(raised)
                for cell in Self.allCells(raised) where Self.isLifted(cell, raised) {
                    guard let p = Self.point(cell, picking: .lifted(cell), raised, viewSize: Self.phone,
                                             orbit: .authored, lift: height) else { continue }
                    var found: Bool = false
                    for d in Self.deltas where Self.direction(d) == direction {
                        let end: SIMD3<Double> = Self.world(Double(cell.column) + d.0, Double(cell.row) + d.1,
                                                            raised)
                        guard let q = Self.viewPoint(end, viewSize: Self.phone, orbit: .authored),
                              (q - p).length >= 20 else { continue }
                        var script: GestureScript = GestureScript(snapshot: raised, viewSize: Self.phone)
                        let actions: [Action] = script.drag(p, q)
                        #expect(Self.sends(actions).isEmpty)
                        let words: [String] = Self.explanations(actions)
                        if words.last == Controller.refusalReason(.action("lifted")) { found = true }
                        break
                    }
                    if found {
                        lifted += 1
                        break
                    }
                }
            }
            // No action left: strokes are refused (the change rule first, then the budget); a lift-back still goes.
            let spent: Snapshot = Snapshot(level: snapshot.level, stage: snapshot.stage, plan: snapshot.plan,
                                           selected: snapshot.selected, report: snapshot.report,
                                           failure: snapshot.failure, actionsLeft: 0, liftFraction: 0,
                                           levelNumber: number, time: 0)
            for cell in Self.plainCells(spent) {
                guard let s = Self.delta(direction, from: cell, spent, viewSize: Self.phone, orbit: .authored)
                else { continue }
                var script: GestureScript = GestureScript(snapshot: spent, viewSize: Self.phone)
                let actions: [Action] = script.drag(s.from, s.to)
                #expect(Self.sends(actions).isEmpty)
                let words: [String] = Self.explanations(actions)
                #expect(words.count == 1)
                if let first = words.first { #expect(first.hasPrefix("The stroke cannot split here (")) }
                if words == [Controller.refusalReason(.budget)] { budget += 1 }
            }
        }
        #expect(bedrock > 0)
        #expect(lifted > 0)
        #expect(budget > 0)
    }

    @Test func ambiguousAndOffSlabStrokesSendNothingAndSayWhy() throws {
        let angles: [Double] = [20, 24, 66, 70, 111, 114, 156, 159]
        var ambiguous: Int = 0
        for number in Self.numbers {
            let snapshot: Snapshot = try Self.core(number).snapshotForRendering
            guard let cell = Self.plainCells(snapshot).first else { continue }
            for angle in angles {
                let radians: Double = angle * Double.pi / 180
                let d: (Double, Double) = (1.4 * cos(radians), -1.4 * sin(radians))
                let flipped: (Double, Double) = (-d.0, -d.1)
                let s: (from: Vec2, to: Vec2, midpoint: (Double, Double))? =
                    Self.stroke(cell, d, snapshot, viewSize: Self.phone, orbit: .authored)
                    ?? Self.stroke(cell, flipped, snapshot, viewSize: Self.phone, orbit: .authored)
                guard let stroke = s else { continue }
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
                #expect(script.drag(stroke.from, stroke.to) == [.explain(Controller.ambiguousReason)])
                ambiguous += 1
            }
            if let empty = Self.emptyPoint(snapshot, viewSize: Self.phone, orbit: .authored) {
                let to: Vec2 = Vec2(empty.x < 100 ? empty.x + 60 : empty.x - 60, empty.y)
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
                #expect(script.drag(empty, to) == [.explain(Controller.offSlabReason)])
            }
        }
        #expect(ambiguous > 0)
    }

    @Test func aStrokeFromAGemSplitsItsNodesCell() throws {
        var checked: Int = 0
        for number in Self.numbers {
            let core: Core = try Self.core(number)
            let snapshot: Snapshot = core.snapshotForRendering
            guard let gem = Self.visibleGem(snapshot, viewSize: Self.phone, orbit: .authored) else { continue }
            let direction: CrystalQuarryCleavage = snapshot.level.planes[0].direction
            // Start on the gem itself; end by a delta of the level's first direction that stays on the slab.
            var end: Vec2? = nil
            for d in Self.deltas where Self.direction(d) == direction && end == nil {
                let u: Double = Double(gem.cell.column) + d.0
                let v: Double = Double(gem.cell.row) + d.1
                guard u >= -0.5, u <= Double(snapshot.level.width) - 0.5, v >= -0.5,
                      v <= Double(snapshot.level.height) - 0.5,
                      let q = Self.viewPoint(Self.world(u, v, snapshot), viewSize: Self.phone, orbit: .authored),
                      (q - gem.point).length >= 20 else { continue }
                end = q
            }
            guard let to = end else { continue }
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
            let actions: [Action] = script.drag(gem.point, to)
            #expect(!Self.previews(actions).isEmpty)
            for preview in Self.previews(actions) { #expect(preview.last == .split(gem.cell)) }
            for send in Self.sends(actions) {
                if case .send(let control, let values) = send, control == "cell.split" {
                    #expect(values == Self.values(gem.cell))
                }
            }
            checked += 1
        }
        #expect(checked > 0)
    }

    // MARK: Taps and presses (FR-003, 004, 005)

    @Test func tapsLiftPlainCellsAndPutLiftedPiecesBack() throws {
        for number in Self.numbers {
            let core: Core = try Self.core(number)
            let snapshot: Snapshot = core.snapshotForRendering
            for orbit in Self.orbits {
                guard let plain = Self.visible(Self.plainCells(snapshot), snapshot, viewSize: Self.phone,
                                               orbit: orbit) else { continue }
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: orbit)
                let down: [Action] = script.event(1, .began, plain.point, dt: 1)
                #expect(down.isEmpty)
                #expect(script.controller.state == .piecePress)
                let up: [Action] = script.event(1, .ended, plain.point, dt: 0.1)
                #expect(up == [.send("cell.lift", Self.values(plain.cell))])
                // A 12-point slide (a tap no more, never a stroke) sends nothing.
                let slid: [Action] = script.event(1, .began, plain.point, dt: 1)
                    + script.event(1, .moved, Vec2(plain.point.x + 12, plain.point.y))
                    + script.event(1, .ended, Vec2(plain.point.x + 12, plain.point.y))
                #expect(slid.isEmpty)
                // The lifted piece: a tap anywhere on it sends its unlift.
                let raised: Snapshot = Self.accepted(core, "cell.lift", Self.values(plain.cell)).snapshotForRendering
                let height: Double = CrystalQuarrySceneGeometry.lift(raised)
                var unlifted: Bool = false
                for cell in Self.allCells(raised) where Self.isLifted(cell, raised) && !unlifted {
                    guard let p = Self.point(cell, picking: .lifted(cell), raised, viewSize: Self.phone,
                                             orbit: orbit, lift: height) else { continue }
                    var again: GestureScript = GestureScript(snapshot: raised, viewSize: Self.phone, orbit: orbit)
                    #expect(again.tap(p) == [.send("cell.unlift", Self.values(cell))])
                    unlifted = true
                }
                #expect(unlifted, "level \(number)")
            }
        }
    }

    @Test func tapsOnGemsAndBedrockInspectAndASecondTapClears() throws {
        var gems: Int = 0
        var bedrock: Int = 0
        for number in Self.numbers {
            let snapshot: Snapshot = try Self.core(number).snapshotForRendering
            if let gem = Self.visibleGem(snapshot, viewSize: Self.phone, orbit: .authored) {
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
                _ = script.event(1, .began, gem.point, dt: 1)
                #expect(script.controller.state == .gemPress)
                #expect(script.event(1, .ended, gem.point, dt: 0.1) == [.inspect(gem.cell)])
                script.snapshot = snapshot.inspecting(gem.cell)
                #expect(script.tap(gem.point) == [.inspect(nil)])
                gems += 1
            }
            if let rock = Self.visible(Self.bedrockCells(snapshot), snapshot, viewSize: Self.phone,
                                       orbit: .authored) {
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
                _ = script.event(1, .began, rock.point, dt: 1)
                #expect(script.controller.state == .bedrockPress)
                #expect(script.event(1, .ended, rock.point, dt: 0.1) == [.inspect(rock.cell)])
                script.snapshot = snapshot.inspecting(rock.cell)
                #expect(script.tap(rock.point) == [.inspect(nil)])
                bedrock += 1
            }
        }
        #expect(gems > 0)
        #expect(bedrock > 0)
    }

    @Test func pressesPreviewTheLiftAndSendItOverTheSamePiece() throws {
        var gems: Int = 0
        var elsewhere: Int = 0
        for number in Self.numbers {
            let core: Core = try Self.core(number)
            let snapshot: Snapshot = core.snapshotForRendering
            guard let plain = Self.visible(Self.plainCells(snapshot), snapshot, viewSize: Self.phone,
                                           orbit: .authored) else { continue }
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
            let lift: [CrystalQuarryAction] = [.lift(plain.cell)]
            _ = script.event(1, .began, plain.point, dt: 1)
            #expect(script.event(1, .moved, Vec2(plain.point.x + 1, plain.point.y), dt: 0.3).isEmpty)
            #expect(script.event(1, .moved, Vec2(plain.point.x + 2, plain.point.y), dt: 0.3) == [.preview(lift)])
            #expect(script.event(1, .moved, Vec2(plain.point.x + 3, plain.point.y), dt: 0.3).isEmpty)
            #expect(script.event(1, .ended, plain.point, dt: 0.05)
                == [.send("cell.lift", Self.values(plain.cell)), .clearPreview])
            // Held without a move after 0.5 s: no ghost was shown, nothing is sent.
            let still: [Action] = script.event(1, .began, plain.point, dt: 1) + script.event(1, .ended, plain.point,
                                                                                               dt: 0.7)
            #expect(still.isEmpty)
            // A gem previews and sends its piece's lift.
            if let gem = Self.visibleGem(snapshot, viewSize: Self.phone, orbit: .authored) {
                #expect(script.press(gem.point)
                    == [.preview([.lift(gem.cell)]), .send("cell.lift", Self.values(gem.cell)), .clearPreview])
                gems += 1
            }
            // Released over a neighbouring cell of another piece (a few points across the border): nothing.
            for cell in Self.plainCells(snapshot) {
                let east: Cell = Cell(column: cell.column + 1, row: cell.row)
                guard east.column < snapshot.level.width, snapshot.pieceOf(east) != snapshot.pieceOf(cell) else {
                    continue
                }
                let u: Double = Double(cell.column)
                let v: Double = Double(cell.row)
                guard let from = Self.viewPoint(Self.world(u + 0.4, v, snapshot), viewSize: Self.phone,
                                                orbit: .authored),
                      let to = Self.viewPoint(Self.world(u + 0.6, v, snapshot), viewSize: Self.phone,
                                              orbit: .authored),
                      (to - from).length < 15,
                      Self.pick(from, snapshot, viewSize: Self.phone, orbit: .authored) == .cell(cell),
                      Self.pick(to, snapshot, viewSize: Self.phone, orbit: .authored) == .cell(east) else { continue }
                #expect(script.press(from, release: to) == [.preview([.lift(cell)]), .clearPreview])
                elsewhere += 1
                break
            }
        }
        #expect(gems > 0)
        #expect(elsewhere > 0)
    }

    @Test func aPressOnBedrockSaysBedrockStays() throws {
        var checked: Int = 0
        for number in Self.numbers {
            let snapshot: Snapshot = try Self.core(number).snapshotForRendering
            guard let rock = Self.visible(Self.bedrockCells(snapshot), snapshot, viewSize: Self.phone,
                                          orbit: .authored) else { continue }
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
            #expect(script.press(rock.point) == [.explain(Controller.bedrockReason)])
            // Held without a move: said at the release.
            let still: [Action] = script.event(1, .began, rock.point, dt: 1) + script.event(1, .ended, rock.point,
                                                                                             dt: 0.7)
            #expect(still == [.explain(Controller.bedrockReason)])
            checked += 1
        }
        #expect(checked > 0)
    }

    // MARK: Second fingers, cancels, outside playing, view reset (FR-008, 009; SC-002)

    @Test func secondFingerCancelsAndOrbits() throws {
        let snapshot: Snapshot = try Self.core(4).snapshotForRendering
        let plain: (cell: Cell, point: Vec2) = try #require(
            Self.visible(Self.plainCells(snapshot), snapshot, viewSize: Self.phone, orbit: .authored))
        var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
        _ = script.event(1, .began, plain.point, dt: 1)
        #expect(script.event(1, .moved, plain.point, dt: 0.6) == [.preview([.lift(plain.cell)])])
        let second: Vec2 = Vec2(plain.point.x + 80, plain.point.y)
        #expect(script.event(2, .began, second) == [.clearPreview])
        #expect(script.controller.state == .orbiting)
        let start: Orbit = script.orbit
        // Both fingers right by a tenth of the width, then up by a twentieth of the height.
        let turn: [Action] = script.event(1, .moved, Vec2(plain.point.x + 39, plain.point.y))
            + script.event(2, .moved, Vec2(second.x + 39, second.y))
        #expect(turn.count == 2)
        #expect(abs(script.orbit.yaw - (start.yaw + 0.1 * Double.pi / 2)) < 1e-9)
        #expect(abs(script.orbit.pitch - start.pitch) < 1e-12)
        let yawed: Orbit = script.orbit
        let up: [Action] = script.event(1, .moved, Vec2(plain.point.x + 39, plain.point.y - 42.2))
            + script.event(2, .moved, Vec2(second.x + 39, second.y - 42.2))
        #expect(up.count == 2)
        #expect(abs(script.orbit.pitch - (yawed.pitch + 0.05 * Double.pi / 3)) < 1e-9)
        let lifted: [Action] = script.event(1, .ended, plain.point) + script.event(2, .ended, second)
        #expect(lifted.isEmpty)
        #expect(script.controller.state == .idle)
        // The orbit stays within bounds however far the fingers go; nothing is ever sent.
        var far: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
        let first: [Action] = far.event(1, .began, plain.point, dt: 1) + far.event(2, .began, Vec2(200, 100))
        let wild: [Action] = far.event(1, .moved, Vec2(5000, -9000)) + far.event(2, .moved, Vec2(5100, -9000))
        #expect(Self.sends(first + wild).isEmpty)
        var turned: Int = 0
        for action in wild {
            guard case .orbit(let orbit) = action else { continue }
            #expect(orbit == orbit.clamped())
            #expect(Orbit.yawRange.contains(orbit.yaw) && Orbit.pitchRange.contains(orbit.pitch))
            turned += 1
        }
        #expect(turned >= 1)
        #expect(far.orbit.yaw == Orbit.yawRange.upperBound)
    }

    @Test func cancelledTouchesClearThePreviewAndSendNothing() throws {
        let core: Core = try Self.core(4)
        let snapshot: Snapshot = core.snapshotForRendering
        let plain: (cell: Cell, point: Vec2) = try #require(
            Self.visible(Self.plainCells(snapshot), snapshot, viewSize: Self.phone, orbit: .authored))
        var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
        var actions: [Action] = script.event(1, .began, plain.point, dt: 1)
        actions += script.event(1, .moved, plain.point, dt: 0.6)
        actions += script.event(1, .cancelled, plain.point)
        #expect(actions == [.preview([.lift(plain.cell)]), .clearPreview])
        #expect(script.controller.state == .idle)
        // A stroke with a plane, cancelled: its preview clears and nothing is sent.
        let direction: CrystalQuarryCleavage = snapshot.level.planes[0].direction
        if let s = Self.delta(direction, from: plain.cell, snapshot, viewSize: Self.phone, orbit: .authored) {
            actions = script.event(1, .began, s.from, dt: 1)
            actions += script.event(1, .moved, s.to)
            #expect(script.controller.state == .stroke)
            actions += script.event(1, .cancelled, s.to)
            #expect(Self.sends(actions).isEmpty)
            #expect(actions.last == .clearPreview)
            // A second finger during a stroke cancels it too.
            actions = script.event(1, .began, s.from, dt: 1) + script.event(1, .moved, s.to)
                + script.event(2, .began, Vec2(20, 20)) + script.event(1, .ended, s.to) + script.event(2, .ended, s.to)
            #expect(Self.sends(actions).isEmpty)
            #expect(actions.contains(.clearPreview))
        }
        _ = script.event(1, .began, plain.point, dt: 1)
        script.controller.cancel()
        #expect(script.controller.state == .idle)
        #expect(script.event(1, .ended, plain.point).isEmpty)
    }

    @Test func gesturesOutsidePlayingSendNoKernelAction() throws {
        let core: Core = try Self.core(4)
        var pausedPlay: CrystalQuarryPlay = core.play
        try pausedPlay.handle(.pause)
        let paused: Snapshot = Snapshot(play: pausedPlay, liftFraction: 0, levelNumber: 4, time: 0)
        let committed: Core = Self.accepted(core, "quarry.commit")
        let cases: [Snapshot] = [paused, committed.snapshotForRendering]
        var random: GestureRandom = GestureRandom(state: Self.seed)
        for snapshot in cases {
            #expect(snapshot.stage != .playing)
            let reason: String = Controller.stageReason(snapshot.stage)
            let plain: (cell: Cell, point: Vec2) = try #require(
                Self.visible(Self.plainCells(snapshot), snapshot, viewSize: Self.phone, orbit: .authored))
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
            #expect(script.tap(plain.point) == [.inspect(plain.cell), .explain(reason)])
            #expect(script.press(plain.point) == [.explain(reason)])
            if let s = Self.delta(snapshot.level.planes[0].direction, from: plain.cell, snapshot,
                                  viewSize: Self.phone, orbit: .authored) {
                #expect(script.drag(s.from, s.to) == [.explain(reason)])
            }
            var targets: [Vec2] = [plain.point, Vec2(8, 8)]
            if let gem = Self.visibleGem(snapshot, viewSize: Self.phone, orbit: .authored) {
                #expect(script.tap(gem.point) == [.inspect(gem.cell)])
                targets.append(gem.point)
            }
            if let rock = Self.visible(Self.bedrockCells(snapshot), snapshot, viewSize: Self.phone,
                                       orbit: .authored) {
                #expect(script.tap(rock.point) == [.inspect(rock.cell)])
                targets.append(rock.point)
            }
            for cell in Self.allCells(snapshot) {
                if let p = Self.point(cell, picking: .cell(cell), snapshot, viewSize: Self.phone, orbit: .authored) {
                    targets.append(p)
                }
            }
            // 60 seeded gestures between the targets: never a kernel action, never a preview.
            for _ in 0..<60 {
                let from: Vec2 = targets[random.below(targets.count)]
                let to: Vec2 = targets[random.below(targets.count)]
                let kind: Int = random.below(4)
                var actions: [Action] = []
                if kind == 0 {
                    actions = script.tap(from)
                } else if kind == 1 {
                    actions = script.drag(from, to)
                } else if kind == 2 {
                    actions = script.press(from, release: to)
                } else {
                    actions = script.event(1, .began, from, dt: 1) + script.event(2, .began, to)
                        + script.event(2, .moved, Vec2(to.x + 30, to.y)) + script.event(1, .ended, from)
                        + script.event(2, .ended, to)
                }
                #expect(Self.sends(actions).isEmpty)
                #expect(Self.previews(actions).isEmpty)
            }
        }
    }

    @Test func doubleTapOnEmptySpaceResetsTheView() throws {
        let snapshot: Snapshot = try Self.core(4).snapshotForRendering
        let turned: Orbit = Orbit(yaw: 0.3, pitch: 0.1)
        let empty: Vec2 = try #require(Self.emptyPoint(snapshot, viewSize: Self.phone, orbit: turned))
        let near: Vec2 = Vec2(empty.x + (empty.x < 100 ? 5 : -5), empty.y)
        #expect(Self.pick(near, snapshot, viewSize: Self.phone, orbit: turned) == .empty)
        var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: turned)
        var actions: [Action] = script.event(1, .began, empty, dt: 1)
        #expect(script.controller.state == .emptyPress)
        actions += script.event(1, .ended, empty, dt: 0.05)
        #expect(actions.isEmpty)
        actions = script.event(1, .began, near, dt: 0.1) + script.event(1, .ended, near, dt: 0.05)
        #expect(actions == [.resetView])
        // A completed double tap starts no new one; a slow second tap does nothing.
        actions = script.event(1, .began, empty, dt: 0.05) + script.event(1, .ended, empty, dt: 0.05)
        #expect(actions.isEmpty)
        actions = script.event(1, .began, empty, dt: 0.4) + script.event(1, .ended, empty, dt: 0.05)
        #expect(actions.isEmpty)
    }

    @Test func unusableInputIsEmptySpace() throws {
        let snapshot: Snapshot = try Self.core(4).snapshotForRendering
        let sizes: [Vec2] = [Vec2(0, 0), Vec2(Double.nan, 800), Vec2(390, Double.infinity), Vec2(-10, 50)]
        for size in sizes {
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: size)
            #expect(script.tap(Vec2(100, 100)).isEmpty)
            #expect(script.drag(Vec2(100, 100), Vec2(300, 400)) == [.explain(Controller.offSlabReason)])
        }
        var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
        #expect(script.tap(Vec2(Double.nan, 10)).isEmpty)
        #expect(script.tap(Vec2(10, Double.infinity)).isEmpty)
    }
}
