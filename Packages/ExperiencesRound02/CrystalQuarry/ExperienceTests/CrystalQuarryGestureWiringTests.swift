// CrystalQuarryGestureWiringTests — feature 534 (R02-G24-04) T-R02G2404-006 (FR-R02G2404-001 … 006, 008, 009, 011,
// 012, 013, 014; SC-R02G2404-001 … 003, 006; clarifications Q1–Q5). On the simulator, through the one app's session
// host: twelve scripted cases send touches to the experience's pointer entry, the shell's `handlePointer(_:viewSize:)`
// (the presenter's `pointer(_:viewSize:port:)` with the shell's own port, while the experience is active), at a
// 1,200 × 800-point view (aspect 1.5), or press the panel's new buttons through the presenter. Targets are projected
// through the drawn camera of the presenter's orbit (`CrystalQuarryPicker.camera(viewSize:orbit:)` and `viewPoint` of a
// cell's front-face centre at its drawn height, a gem's centre or a lattice point on the front face) on the
// presenter's `lastSnapshot`, and each is confirmed with `CrystalQuarryPicker.pick` at the same view size before any
// touch. Levels are chosen at run time from bare opening cores (seed n − 1 opens level n); the kernel's verdict is the
// one a bare core gives for the same actions, and a stroke's expected actions are the gesture controller's own
// classification of the same view points (the independent computation is the host tests' job). Modelled on
// ErosionPainterGestureWiringTests (feature 524, T-R02G2304-006).
// Checked:
//    1. a stroke across a piece previews its select and split (nothing sent, no digest change) and the release sends
//       exactly `plane.select` (when the plane changes) and `cell.split` with the kernel's verdict;
//    2. a stroke the change rule refuses previews the refusal, sends nothing at release, explains the refusal with
//       its reason code and logs the code with the level number;
//    3. a tap on a plain cell of a loose piece sends exactly one `cell.lift`;
//    4. a tap on a lifted piece sends exactly one `cell.unlift`;
//    5. a tap on a gem inspects its cell (ring drawn, words described, nothing sent) and a second tap clears it;
//    6. a press on a loose piece previews its lift (the kernel's preview, drawn and in words, nothing sent) and the
//       release over the same piece sends exactly one `cell.lift` and drops the preview;
//    7. a second finger cancels a press and orbits the drawn camera (scene and snapshot), never the digest; a double
//       tap on empty space returns to the authored view; nothing is sent;
//    8. on a won level a tap on a cell inspects it and a stroke sends nothing, both saying the play is over;
//    9. the panel's "Inspect at cursor" rings and describes the cursor's cell and sends nothing;
//   10. the panel's "Inspect: none" clears an inspection made by a tap and sends nothing;
//   11. the panel's "Reset view" returns an orbited camera to the authored view and sends nothing;
//   12. a tap lift the kernel refuses (no action left) is sent once, its refusal shown in words and logged with its
//       bare reason code and the level number.
// Explicit synthetic timestamps (no clock, no sleep, no wall-clock assertion). Explicit types and plain loops (CI
// type-check rule); no nested closure literals. Synthetic data only. Each test well under 10 s.
// Since feature 536 (R02-G24-06, T-R02G2406-005, FR-R02G2406-009) the refusal line of 12. is the feedback plan's
// sentence ("No actions are left: take back a split or a lift, or commit.").
#if os(iOS)
import CoreGraphics
@testable import CrystalQuarryCore
@testable import CrystalQuarryExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes

/// Scripted touches on Crystal Quarry, placed through the drawn camera (feature 534).
@MainActor
enum CrystalQuarryGestureScript {
    /// The experience's shell.
    typealias Shell = CrystalQuarryTest.Shell
    /// The scene snapshot.
    typealias Snapshot = CrystalQuarrySceneSnapshot
    /// The scene geometry.
    typealias Geometry = CrystalQuarrySceneGeometry
    /// The adapter.
    typealias Core = CrystalQuarryExperienceCore
    /// The picker.
    typealias Picker = CrystalQuarryPicker
    /// A picked target.
    typealias Pick = CrystalQuarryPickTarget
    /// The view orbit.
    typealias ViewOrbit = CrystalQuarryViewOrbit
    /// A kernel action.
    typealias Action = CrystalQuarryAction
    /// A lattice cell.
    typealias Cell = CrystalQuarryCell
    /// The gesture controller.
    typealias Controller = CrystalQuarryGestureController
    /// The shared experience test helpers.
    typealias T = CrystalQuarryTest

    /// The view's width in points (aspect 1.5).
    nonisolated static let viewWidth: Double = 1_200
    /// The view's height in points.
    nonisolated static let viewHeight: Double = 800
    /// The view size handed with every event.
    static var viewSize: Vec2 { Vec2(viewWidth, viewHeight) }
    /// The first synthetic timestamp, seconds (the controller only compares timestamps).
    nonisolated static let start: Double = 100
    /// The time between scripted events in seconds (synthetic).
    nonisolated static let frame: Double = 1.0 / 60
    /// The pause between the two taps of a double tap, seconds (inside the 0.35 s window).
    nonisolated static let tapGap: Double = 0.1
    /// The pause between two separate gestures, seconds (outside every double-tap window).
    nonisolated static let gesturePause: Double = 1
    /// How long a press is held before its deciding move, seconds (past the controller's 0.5 s).
    nonisolated static let pressHold: Double = 0.6
    /// How far inside the view a touch point must lie, points.
    nonisolated static let inset: Double = 8
    /// The radii in points around a projected centre at which a touch point is tried.
    nonisolated static let radii: [Double] = [0, 3, 6]
    /// The directions tried at each radius.
    nonisolated static let directions: Int = 8
    /// The grid step of the empty-space search, points.
    nonisolated static let gridStep: Double = 12
    /// The smallest length of a scripted stroke, points (well past the 16-point drag distance).
    nonisolated static let dragReach: Double = 40
    /// The moves of a scripted drag between its touch-down and its release.
    nonisolated static let dragSteps: Int = 4
    /// The stroke's reach on the lattice, cells.
    nonisolated static let strokeCells: Double = 1.5
    /// The lattice steps (Δcolumn, Δrow) of the scripted strokes: the centres of the four direction sectors, both
    /// ways (rows run downward, so Δrow −1 is up the slab).
    nonisolated static let strokeSteps: [(dc: Double, dr: Double)] = [
        (1, 0), (-1, 0), (0, -1), (0, 1), (1, -1), (-1, 1), (-1, -1), (1, 1),
    ]
    /// The candidate levels; the first that fits is used.
    nonisolated static let candidateLevels: [Int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
                                                     20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30]
    /// The kernel's budget refusal code.
    nonisolated static let budgetCode: String = "r02-g24.budget"

    /// What the engine has counted so far: accepted and rejected actions.
    struct Sent: Equatable {
        /// The accepted actions.
        let accepted: Int
        /// The rejected actions.
        let rejected: Int
    }

    /// A level, its set-up actions and a cell with the touch point that picks it at the authored orbit.
    struct CellTarget {
        /// The level number.
        let number: Int
        /// The actions issued before the gesture.
        let setUp: [Action]
        /// The cell.
        let cell: Cell
        /// The touch point at the authored orbit.
        let point: Vec2
    }

    /// A level with a gem and the point that picks it at the authored orbit.
    struct GemTarget {
        /// The level number.
        let number: Int
        /// The gem's node index.
        let node: Int
        /// The gem's cell.
        let cell: Cell
        /// The touch point at the authored orbit.
        let point: Vec2
    }

    /// A level with a stroke from a cell: its touch-down and release points and the actions it makes.
    struct StrokeTarget {
        /// The level number.
        let number: Int
        /// The start cell (picked at touch-down; the split cell).
        let cell: Cell
        /// The touch-down point at the authored orbit.
        let from: Vec2
        /// The release point at the authored orbit.
        let to: Vec2
        /// The kernel actions of the stroke (the select omitted when its plane is selected).
        let actions: [Action]
        /// The kernel's refusal of the actions; nil when accepted.
        let refusal: CrystalQuarryError?
    }

    /// Opens level `number` (seed `number − 1`) at the scripted view size, issues `setUp` and draws a frame so
    /// `lastSnapshot` is current; the experience is active, so its pointer entry takes events.
    static func open(_ session: ExperienceSession, number: Int, setUp: [Action] = []) async throws -> Shell {
        let shell: Shell = try await T.open(session, seed: UInt64(number - 1), setUp: setUp,
                                            size: CGSize(width: viewWidth, height: viewHeight))
        try T.draw(session)
        #expect(shell.state == .active, "the pointer entry takes events only while active")
        return shell
    }

    /// The engine's action counters of `shell`.
    static func sent(_ shell: Shell) -> Sent {
        Sent(accepted: shell.engine.acceptedActions, rejected: shell.engine.rejectedActions)
    }

    /// The snapshot the presenter drew last (with the presentation state applied since).
    static func drawn(_ shell: Shell) throws -> Snapshot {
        try #require(shell.presenter.lastSnapshot)
    }

    /// Sends one pointer event through the experience's pointer entry; the synthetic clock advances one frame.
    static func touch(_ shell: Shell, id: Int, _ phase: PointerPhase, at location: Vec2, time: inout Double) {
        let event: PointerEvent = PointerEvent(id: id, phase: phase, location: location, timestamp: time)
        shell.handlePointer(event, viewSize: viewSize)
        time += frame
    }

    /// A tap (down and up at `location`, one frame apart) with finger `id`.
    static func tap(_ shell: Shell, id: Int, at location: Vec2, time: inout Double) {
        touch(shell, id: id, .began, at: location, time: &time)
        touch(shell, id: id, .ended, at: location, time: &time)
    }

    /// The moves of a one-finger drag with finger `id` from `a` to `b` in ``dragSteps`` steps (no release); the last
    /// move lands on `b` exactly, so its preview and the release read the same point.
    static func moves(_ shell: Shell, id: Int, from a: Vec2, to b: Vec2, time: inout Double) {
        for step in 1...dragSteps {
            let t: Double = Double(step) / Double(dragSteps)
            let location: Vec2 = step == dragSteps ? b : a + (b - a) * t
            touch(shell, id: id, .moved, at: location, time: &time)
        }
    }

    /// A one-finger drag with finger `id` from `a` to `b` in ``dragSteps`` moves, then lifting at `b`.
    static func drag(_ shell: Shell, id: Int, from a: Vec2, to b: Vec2, time: inout Double) {
        touch(shell, id: id, .began, at: a, time: &time)
        moves(shell, id: id, from: a, to: b, time: &time)
        touch(shell, id: id, .ended, at: b, time: &time)
    }

    /// A two-finger orbit with fingers `first` and `second` from `a` and `b`, both moving by `shift` in three steps,
    /// then lifting.
    static func orbit(_ shell: Shell, ids first: Int, _ second: Int, from a: Vec2, _ b: Vec2, by shift: Vec2,
                      time: inout Double) {
        touch(shell, id: first, .began, at: a, time: &time)
        touch(shell, id: second, .began, at: b, time: &time)
        for step in 1...3 {
            let t: Double = Double(step) / 3
            touch(shell, id: first, .moved, at: a + shift * t, time: &time)
            touch(shell, id: second, .moved, at: b + shift * t, time: &time)
        }
        touch(shell, id: first, .ended, at: a + shift, time: &time)
        touch(shell, id: second, .ended, at: b + shift, time: &time)
    }

    /// Whether `location` lies inside the view with a margin of ``inset`` points.
    static func inside(_ location: Vec2) -> Bool {
        location.x >= inset && location.x <= viewWidth - inset && location.y >= inset
            && location.y <= viewHeight - inset
    }

    /// What the picker gives for `location` on `snapshot` at `orbit`.
    static func pick(_ location: Vec2, _ snapshot: Snapshot, orbit: ViewOrbit) -> Pick {
        Picker.pick(location, viewSize: viewSize, snapshot: snapshot, orbit: orbit)
    }

    /// World `point` in view points through the drawn camera at `orbit`; nil when it does not project.
    static func project(_ point: SIMD3<Double>, orbit: ViewOrbit) -> Vec2? {
        guard let camera: CrystalQuarryCamera = Picker.camera(viewSize: viewSize, orbit: orbit) else { return nil }
        return Picker.viewPoint(point, viewSize: viewSize, camera: camera)
    }

    /// The touch points tried about view point `c`: `c` itself, then rings of ``radii`` in ``directions`` directions,
    /// inside the view only.
    static func candidates(around c: Vec2) -> [Vec2] {
        var points: [Vec2] = []
        for radius in radii {
            let count: Int = radius == 0 ? 1 : directions
            for k in 0..<count {
                let a: Double = -Double.pi / 2 + Double(k) * 2 * Double.pi / Double(directions)
                let p: Vec2 = c + Vec2(cos(a), sin(a)) * radius
                if inside(p) { points.append(p) }
            }
        }
        return points
    }

    /// A point inside the view near world `centre` where the picker gives `wanted`; nil when none.
    static func point(near centre: SIMD3<Double>, _ snapshot: Snapshot, orbit: ViewOrbit, wanted: Pick) -> Vec2? {
        guard let c: Vec2 = project(centre, orbit: orbit) else { return nil }
        for p in candidates(around: c) where pick(p, snapshot, orbit: orbit) == wanted { return p }
        return nil
    }

    /// A point that picks remaining cell `cell` (near its front-face centre); nil when none.
    static func cellPoint(_ cell: Cell, _ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        let layout: Geometry.Layout = Geometry.Layout(snapshot)
        return point(near: layout.front(cell), snapshot, orbit: orbit, wanted: .cell(cell))
    }

    /// A point that picks cell `cell` of a lifted piece (near its front-face centre at its drawn height); nil when
    /// none.
    static func liftedPoint(_ cell: Cell, _ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        let layout: Geometry.Layout = Geometry.Layout(snapshot)
        return point(near: layout.front(cell), snapshot, orbit: orbit, wanted: .lifted(cell))
    }

    /// A point that picks the gem of node `node`; nil when none.
    static func gemPoint(_ node: Int, _ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        let nodes: [CrystalQuarryNode] = snapshot.level.nodes
        guard nodes.indices.contains(node) else { return nil }
        let layout: Geometry.Layout = Geometry.Layout(snapshot)
        return point(near: layout.gemCentre(node), snapshot, orbit: orbit,
                     wanted: .gem(node: node, cell: nodes[node].cell))
    }

    /// A point on a grid of ``gridStep`` points that picks empty space, at least `minimum` points from `away` when
    /// given, scanned row by row from the top; nil when none.
    static func emptyPoint(_ snapshot: Snapshot, orbit: ViewOrbit, away: Vec2? = nil,
                           minimum: Double = 0) -> Vec2? {
        var y: Double = inset + gridStep
        while y <= viewHeight - inset {
            var x: Double = inset + gridStep
            while x <= viewWidth - inset {
                let p: Vec2 = Vec2(x, y)
                var far: Bool = true
                if let other = away { far = (p - other).length >= minimum }
                if far && pick(p, snapshot, orbit: orbit) == .empty { return p }
                x += gridStep
            }
            y += gridStep
        }
        return nil
    }

    /// Every cell of `snapshot`'s level, row by row.
    static func cells(_ snapshot: Snapshot) -> [Cell] {
        var all: [Cell] = []
        for row in 0..<snapshot.level.height {
            for column in 0..<snapshot.level.width { all.append(Cell(column: column, row: row)) }
        }
        return all
    }

    /// Whether `cell` is a plain cell of a loose piece in `snapshot`: on the lattice, its chunk not bedrock and no gem
    /// on it.
    static func isPlainLoose(_ cell: Cell, _ snapshot: Snapshot) -> Bool {
        let chunks: [[Int]] = snapshot.report.chunks
        guard chunks.indices.contains(cell.row), chunks[cell.row].indices.contains(cell.column) else { return false }
        if snapshot.level.isBedrock(chunk: chunks[cell.row][cell.column]) { return false }
        for node in snapshot.level.nodes where node.cell == cell { return false }
        return true
    }

    /// The core `before` after the kernel action `action`, and the adapter's answer.
    static func applied(_ before: Core, _ action: Action) -> (core: Core, result: ActionResult) {
        var copy: Core = before
        let result: ActionResult = copy.apply(T.experienceAction(action, level: before.play.level))
        return (copy, result)
    }

    /// The opening core of level `number` with `actions` applied; nil when the kernel refuses one of them.
    static func bare(_ number: Int, _ actions: [Action]) throws -> Core? {
        var core: Core = try Core.opening(number: number)
        for action in actions {
            let result: ActionResult = core.apply(T.experienceAction(action, level: core.play.level))
            if result != .accepted { return nil }
        }
        return core
    }

    /// The snapshot of `core` while planning (lift fraction 0) or, with `settled`, after the rise (lift fraction 1).
    static func snapshot(_ core: Core, settled: Bool = false) -> Snapshot {
        core.snapshot(time: 0, reduceMotion: settled)
    }

    // MARK: Level choice (from bare cores; the caller's `#require` records an issue when none fits)

    /// The first candidate opening, playing with an action left, after `setUp`, with a plain loose cell whose `lift`
    /// the kernel accepts and that picks at the authored orbit; with `lifted`, that cell's piece lifted by the set-up
    /// and picking as a lifted piece.
    static func pieceTarget(lifted: Bool) throws -> CellTarget? {
        for number in candidateLevels {
            guard let core: Core = try bare(number, []), core.play.stage == .playing, core.play.actionsLeft >= 1 else {
                continue
            }
            let opening: Snapshot = snapshot(core)
            for cell in cells(opening) where isPlainLoose(cell, opening) {
                let lift: (core: Core, result: ActionResult) = applied(core, .lift(cell))
                guard lift.result == .accepted else { continue }
                if !lifted {
                    if let point = cellPoint(cell, opening, orbit: .authored) {
                        return CellTarget(number: number, setUp: [], cell: cell, point: point)
                    }
                    continue
                }
                if let point = liftedPoint(cell, snapshot(lift.core), orbit: .authored) {
                    return CellTarget(number: number, setUp: [.lift(cell)], cell: cell, point: point)
                }
            }
        }
        return nil
    }

    /// The first candidate opening with a gem that picks at the authored orbit.
    static func gemTarget() throws -> GemTarget? {
        for number in candidateLevels {
            guard let core: Core = try bare(number, []), core.play.stage == .playing else { continue }
            let opening: Snapshot = snapshot(core)
            for node in opening.level.nodes.indices {
                if let point = gemPoint(node, opening, orbit: .authored) {
                    return GemTarget(number: number, node: node, cell: opening.level.nodes[node].cell, point: point)
                }
            }
        }
        return nil
    }

    /// The release point of a stroke from `cell` along lattice step `step`, ``strokeCells`` cells on the front face;
    /// nil when it does not project inside the view or lies nearer than ``dragReach`` points to `from`.
    static func strokeEnd(_ cell: Cell, step: (dc: Double, dr: Double), from: Vec2, _ snapshot: Snapshot) -> Vec2? {
        let s: Double = snapshot.fitScale
        let centre: SIMD3<Double> = Geometry.centre(cell, width: snapshot.level.width, height: snapshot.level.height,
                                                    scale: s)
        let end: SIMD3<Double> = centre + SIMD3(step.dc * strokeCells * s, 0, -step.dr * strokeCells * s)
        guard let to: Vec2 = project(end, orbit: .authored), inside(to), (to - from).length >= dragReach else {
            return nil
        }
        return to
    }

    /// The first candidate opening, playing with an action left, with a stroke from a cell that picks as a remaining
    /// cell to a release point whose plane the gesture controller snaps to, whose actions the kernel accepts
    /// (`accepted`) or refuses (not `accepted`).
    static func strokeTarget(accepted: Bool) throws -> StrokeTarget? {
        for number in candidateLevels {
            guard let core: Core = try bare(number, []), core.play.stage == .playing, core.play.actionsLeft >= 1 else {
                continue
            }
            let opening: Snapshot = snapshot(core)
            for cell in cells(opening) {
                guard let from: Vec2 = cellPoint(cell, opening, orbit: .authored),
                      let start = Picker.lattice(from, viewSize: viewSize, snapshot: opening,
                                                 orbit: .authored) else { continue }
                for step in strokeSteps {
                    guard let to: Vec2 = strokeEnd(cell, step: step, from: from, opening),
                          let end = Picker.lattice(to, viewSize: viewSize, snapshot: opening, orbit: .authored),
                          let stroke = CrystalQuarryStroke.classify(from: start, to: end, start: cell,
                                                                    level: opening.level),
                          let plane = stroke.plane else { continue }
                    let actions: [Action] = Controller.strokeActions(plane, cell: cell, snapshot: opening)
                    let refusal: CrystalQuarryError? = Controller.refusal(of: actions, snapshot: opening)
                    if (refusal == nil) == accepted {
                        return StrokeTarget(number: number, cell: cell, from: from, to: to, actions: actions,
                                            refusal: refusal)
                    }
                }
            }
        }
        return nil
    }

    /// The first candidate level won by its certified plan and commit with a plain cell of a remaining loose piece
    /// that picks at the authored orbit both during the rise (lift fraction 0) and after it (lift fraction 1).
    static func wonTarget() throws -> CellTarget? {
        for number in candidateLevels {
            let setUp: [Action] = try T.committedPlan(number)
            guard let core: Core = try bare(number, setUp), core.play.stage == .won else { continue }
            let rising: Snapshot = snapshot(core)
            let settled: Snapshot = snapshot(core, settled: true)
            for cell in cells(rising) where isPlainLoose(cell, rising) && !rising.isLifted(rising.pieceOf(cell)) {
                guard let point = cellPoint(cell, rising, orbit: .authored),
                      pick(point, settled, orbit: .authored) == .cell(cell) else { continue }
                return CellTarget(number: number, setUp: setUp, cell: cell, point: point)
            }
        }
        return nil
    }

    /// The first candidate level whose budget is spent by splits from its opening (each select and split the kernel
    /// accepts, planes in ascending order, cells row by row), leaving a plain loose cell that picks at the authored
    /// orbit: a tap there sends a lift the kernel refuses with `r02-g24.budget`.
    static func exhaustedTarget() throws -> CellTarget? {
        for number in candidateLevels {
            guard var core: Core = try bare(number, []), core.play.stage == .playing else { continue }
            var setUp: [Action] = []
            for plane in core.play.level.planes {
                for cell in cells(snapshot(core)) where core.play.actionsLeft > 0 {
                    var actions: [Action] = [.split(cell)]
                    if plane != core.play.selected { actions = [.select(plane), .split(cell)] }
                    var copy: Core = core
                    var accepted: Bool = true
                    for action in actions where accepted {
                        let result: (core: Core, result: ActionResult) = applied(copy, action)
                        accepted = result.result == .accepted
                        copy = result.core
                    }
                    guard accepted else { continue }
                    core = copy
                    setUp += actions
                }
            }
            // Splits alone rarely spend the whole budget: lift spare loose pieces (all but the last, so a plain
            // loose cell stays to tap) until no action is left.
            if core.play.actionsLeft > 0 {
                let planned: Snapshot = snapshot(core)
                var pieces: [CrystalQuarryCell] = []
                for cell in cells(planned) where isPlainLoose(cell, planned) {
                    let piece: CrystalQuarryCell = planned.pieceOf(cell)
                    if !planned.isLifted(piece) && !pieces.contains(piece) { pieces.append(piece) }
                }
                for piece in pieces.dropLast() where core.play.actionsLeft > 0 {
                    let result: (core: Core, result: ActionResult) = applied(core, .lift(piece))
                    if result.result == .accepted {
                        core = result.core
                        setUp.append(.lift(piece))
                    }
                }
            }
            guard core.play.actionsLeft == 0 else { continue }
            let spent: Snapshot = snapshot(core)
            for cell in cells(spent) where isPlainLoose(cell, spent) && !spent.isLifted(spent.pieceOf(cell)) {
                if let point = cellPoint(cell, spent, orbit: .authored) {
                    return CellTarget(number: number, setUp: setUp, cell: cell, point: point)
                }
            }
        }
        return nil
    }
}

@MainActor
@Suite(.serialized) struct CrystalQuarryGestureWiringTests {
    /// The scripted touches.
    typealias Script = CrystalQuarryGestureScript
    /// The adapter.
    typealias Core = CrystalQuarryExperienceCore
    /// The scene snapshot.
    typealias Snapshot = CrystalQuarrySceneSnapshot
    /// The panel's mirror.
    typealias Mirror = CrystalQuarryMirror
    /// The view orbit.
    typealias ViewOrbit = CrystalQuarryViewOrbit
    /// A kernel action.
    typealias Action = CrystalQuarryAction
    /// The gesture controller.
    typealias Controller = CrystalQuarryGestureController
    /// The shared experience test helpers.
    typealias T = CrystalQuarryTest

    /// 1. A stroke previews its select and split and the release sends exactly those, with the kernel's verdict.
    @Test func aStrokeSplitsThePiece() async throws {
        let target: Script.StrokeTarget = try #require(try Script.strokeTarget(accepted: true), "an accepted stroke")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let ready: Core = try T.core(shell)
        let snapshot: Snapshot = try Script.drawn(shell)
        try #require(Script.pick(target.from, snapshot, orbit: .authored) == .cell(target.cell))
        let expected: Core = try #require(try Script.bare(target.number, target.actions), "the kernel accepts")
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.touch(shell, id: 1, .began, at: target.from, time: &time)
        Script.moves(shell, id: 1, from: target.from, to: target.to, time: &time)
        #expect(shell.presenter.gestureState == .stroke, "the touch became a stroke")
        #expect(shell.presenter.previewChange == target.actions, "the stroke previews its select and split")
        #expect(Script.sent(shell) == sentBefore, "nothing is sent before the release")
        #expect(try T.digest(shell) == digest, "a preview never changes the digest")
        let previewing: Snapshot = try Script.drawn(shell)
        let preview: CrystalQuarryPreview = try #require(previewing.preview, "the stroke is previewed")
        #expect(preview == ready.preview(target.actions), "the ghost is the kernel's preview")
        #expect(preview.step != nil, "the preview carries the split's record")
        #expect(shell.presenter.mirror.previewLabel?.hasPrefix("Preview: split ") == true,
                "\(shell.presenter.mirror.previewLabel ?? "")")
        try T.draw(session)
        #expect(shell.presenter.fallbackReason == nil)

        Script.touch(shell, id: 1, .ended, at: target.to, time: &time)
        let after: Core = try T.core(shell)
        #expect(after.play == expected.play, "the kernel's verdict of the stroke")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + target.actions.count,
                "exactly \(target.actions.count) actions")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(after.play.records.count == ready.play.records.count + target.actions.count)
        #expect(shell.presenter.previewChange == nil, "the release drops the preview")
        #expect(shell.presenter.gestureState == .idle)
        #expect(shell.presenter.refusalLog.isEmpty)
        try T.draw(session)
        #expect(try Script.drawn(shell).preview == nil, "the next frame draws no ghost")
        let gestures: Set<String> = ["plane.select", "cell.split", "cell.lift", "cell.unlift"]
        #expect(shell.presenter.gestureActions == gestures)
        #expect(shell.presenter.gestureActions.isSubset(of: shell.presenter.nativeActions))
        #expect(shell.presenter.nativeActions == Set(Core.actionIDs))
    }

    /// 2. A stroke the change rule refuses sends nothing, explains the refusal and logs its code with the level.
    @Test func aRefusedStrokeIsExplainedAndLogged() async throws {
        let target: Script.StrokeTarget = try #require(try Script.strokeTarget(accepted: false), "a refused stroke")
        let refusal: CrystalQuarryError = try #require(target.refusal)
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let ready: Core = try T.core(shell)
        try #require(Script.pick(target.from, try Script.drawn(shell), orbit: .authored) == .cell(target.cell))
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.touch(shell, id: 1, .began, at: target.from, time: &time)
        Script.moves(shell, id: 1, from: target.from, to: target.to, time: &time)
        #expect(shell.presenter.previewChange == target.actions)
        let preview: CrystalQuarryPreview = try #require(try Script.drawn(shell).preview)
        #expect(preview.refusal == refusal, "the preview names the kernel's refusal")
        #expect(shell.presenter.mirror.previewLabel?.hasPrefix("Preview refused (" + refusal.reasonCode) == true,
                "\(shell.presenter.mirror.previewLabel ?? "")")
        Script.touch(shell, id: 1, .ended, at: target.to, time: &time)

        let reason: String = Controller.refusalReason(refusal)
        #expect(shell.presenter.mirror.message == reason, "the refusal is explained with its reason code")
        #expect(shell.presenter.describe(try T.core(shell)).contains(reason))
        #expect(Script.sent(shell) == sentBefore, "a refused stroke sends nothing")
        #expect(try T.core(shell).play == ready.play)
        #expect(try T.digest(shell) == digest)
        #expect(shell.presenter.previewChange == nil)
        let entry: CrystalQuarryRefusalEntry = CrystalQuarryRefusalEntry(code: refusal.reasonCode,
                                                                         levelNumber: target.number)
        #expect(shell.presenter.refusalLog == [entry], "the code is logged once with the level number")
        #expect(Mirror.strokeRefusalCode(reason) == refusal.reasonCode)
    }

    /// 3. A tap on a plain cell of a loose piece sends exactly one `cell.lift`.
    @Test func aTapLiftsALoosePiece() async throws {
        let target: Script.CellTarget = try #require(try Script.pieceTarget(lifted: false), "a loose plain cell")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let ready: Core = try T.core(shell)
        try #require(Script.pick(target.point, try Script.drawn(shell), orbit: .authored) == .cell(target.cell))
        let expected: (core: Core, result: ActionResult) = Script.applied(ready, .lift(target.cell))
        #expect(expected.result == .accepted)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.tap(shell, id: 1, at: target.point, time: &time)
        let after: Core = try T.core(shell)
        #expect(after.play == expected.core.play, "the kernel's verdict of cell.lift")
        #expect(after.play.report.lifted.contains(after.play.report.pieces[target.cell.row][target.cell.column]))
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "exactly one cell.lift")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(shell.presenter.inspectedCell == nil, "a tap on a loose piece does not inspect")
        #expect(shell.presenter.gestureState == .idle)
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// 4. A tap on a lifted piece sends exactly one `cell.unlift`.
    @Test func aTapUnliftsALiftedPiece() async throws {
        let target: Script.CellTarget = try #require(try Script.pieceTarget(lifted: true), "a lifted piece")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number, setUp: target.setUp)
        let lifted: Core = try T.core(shell)
        try #require(Script.pick(target.point, try Script.drawn(shell), orbit: .authored) == .lifted(target.cell))
        let expected: (core: Core, result: ActionResult) = Script.applied(lifted, .unlift(target.cell))
        #expect(expected.result == .accepted)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.tap(shell, id: 1, at: target.point, time: &time)
        let after: Core = try T.core(shell)
        #expect(after.play == expected.core.play, "the kernel's verdict of cell.unlift")
        #expect(after.play.report.lifted.isEmpty, "the piece is back")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "exactly one cell.unlift")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// 5. A tap on a gem inspects its cell and a second tap clears it; nothing is sent.
    @Test func aGemTapInspects() async throws {
        let target: Script.GemTarget = try #require(try Script.gemTarget(), "a gem that picks")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let ready: Core = try T.core(shell)
        let wanted: CrystalQuarryPickTarget = .gem(node: target.node, cell: target.cell)
        try #require(Script.pick(target.point, try Script.drawn(shell), orbit: .authored) == wanted)
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.tap(shell, id: 1, at: target.point, time: &time)
        #expect(shell.presenter.inspectedCell == target.cell, "a gem tap inspects its cell")
        try T.draw(session)
        #expect(try Script.drawn(shell).inspected == target.cell, "the drawn snapshot rings the cell")
        let words: String = try #require(shell.presenter.mirror.inspectedLabel)
        #expect(words == ready.play.level.cellDescription(target.cell, plan: ready.play.plan,
                                                          report: ready.play.report))
        #expect(shell.presenter.describe(try T.core(shell)).contains("Inspected " + words))
        time += Script.gesturePause
        Script.tap(shell, id: 2, at: target.point, time: &time)
        #expect(shell.presenter.inspectedCell == nil, "a second tap clears the inspection")
        try T.draw(session)
        #expect(try Script.drawn(shell).inspected == nil)
        #expect(Script.sent(shell) == sentBefore, "inspecting sends nothing")
        #expect(try T.digest(shell) == digest)
    }

    /// 6. A press previews the lift and nothing is sent; the release over the same piece sends exactly one lift.
    @Test func aPressPreviewsTheLiftAndTheReleaseCommits() async throws {
        let target: Script.CellTarget = try #require(try Script.pieceTarget(lifted: false), "a loose plain cell")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let ready: Core = try T.core(shell)
        try #require(Script.pick(target.point, try Script.drawn(shell), orbit: .authored) == .cell(target.cell))
        let change: Action = .lift(target.cell)
        let expected: (core: Core, result: ActionResult) = Script.applied(ready, change)
        #expect(expected.result == .accepted)
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.touch(shell, id: 1, .began, at: target.point, time: &time)
        #expect(shell.presenter.gestureState == .piecePress, "the touch reached the controller")
        #expect(shell.presenter.previewChange == nil, "nothing is previewed before the press is held")
        time += Script.pressHold
        Script.touch(shell, id: 1, .moved, at: target.point, time: &time)
        #expect(shell.presenter.previewChange == [change], "the press previews the lift")
        #expect(Script.sent(shell) == sentBefore, "nothing is sent before the release")
        #expect(try T.digest(shell) == digest, "a preview never changes the digest")
        let wanted: CrystalQuarryPreview = ready.preview([change])
        #expect(try Script.drawn(shell).preview == wanted, "the ghost is the kernel's preview")
        let left: Int = ready.play.actionsLeft - 1
        #expect(shell.presenter.mirror.previewLabel == Mirror.previewText(wanted, level: ready.play.level,
                                                                           actionsLeft: left))
        #expect(shell.presenter.describe(try T.core(shell)).contains("Preview"))
        try T.draw(session)
        #expect(shell.presenter.fallbackReason == nil)
        #expect(try T.digest(shell) == digest)

        Script.touch(shell, id: 1, .ended, at: target.point, time: &time)
        #expect(try T.core(shell).play == expected.core.play, "the kernel's verdict")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "exactly one cell.lift")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(shell.presenter.previewChange == nil, "the release drops the preview")
        #expect(shell.presenter.mirror.previewLabel == nil)
        #expect(shell.presenter.gestureState == .idle)
        try T.draw(session)
        #expect(try Script.drawn(shell).preview == nil, "the next frame draws no ghost")
    }

    /// 7. A second finger cancels a press and orbits the drawn camera without changing the digest; a double tap on
    /// empty space returns to the authored view.
    @Test func aSecondFingerOrbitsAndADoubleTapResets() async throws {
        let target: Script.CellTarget = try #require(try Script.pieceTarget(lifted: false), "a loose plain cell")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let before: Core = try T.core(shell)
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        #expect(shell.presenter.orbit == .authored)
        let snapshot: Snapshot = try Script.drawn(shell)
        try #require(Script.pick(target.point, snapshot, orbit: .authored) == .cell(target.cell))
        let second: Vec2 = try #require(Script.emptyPoint(snapshot, orbit: .authored, away: target.point,
                                                          minimum: 200), "empty space far from the press")
        let shift: Vec2 = Vec2(100, 0)
        var time: Double = Script.start

        Script.orbit(shell, ids: 1, 2, from: target.point, second, by: shift, time: &time)
        let orbit: ViewOrbit = shell.presenter.orbit
        #expect(orbit != .authored, "two fingers orbit the camera")
        #expect(orbit == orbit.clamped(), "the orbit stays within its bounds")
        #expect(shell.presenter.gestureState == .idle, "every finger lifted")
        #expect(shell.presenter.mirror.orbited)
        #expect(Script.sent(shell) == sentBefore, "the cancelled press and the orbit send nothing")
        #expect(try T.digest(shell) == digest, "an orbit never changes the digest")
        try T.draw(session)
        #expect(shell.presenter.scene.orbit == orbit, "the scene draws the orbit")
        #expect(try Script.drawn(shell).orbit == orbit, "the drawn snapshot carries the orbit")
        #expect(shell.presenter.fallbackReason == nil, "\(shell.presenter.fallbackReason ?? "")")

        let drawn: Snapshot = try Script.drawn(shell)
        let empty: Vec2 = try #require(Script.emptyPoint(drawn, orbit: orbit), "empty space picks at the orbit")
        time += Script.gesturePause
        Script.tap(shell, id: 3, at: empty, time: &time)
        #expect(shell.presenter.orbit == orbit, "a single tap on empty space keeps the orbit")
        time += Script.tapGap
        Script.tap(shell, id: 4, at: empty, time: &time)
        #expect(shell.presenter.orbit == .authored, "a double tap on empty space resets the view")
        #expect(!shell.presenter.mirror.orbited)
        try T.draw(session)
        #expect(shell.presenter.scene.orbit == .authored)
        #expect(try Script.drawn(shell).orbit == .authored)
        #expect(Script.sent(shell) == sentBefore, "no kernel action")
        #expect(try T.digest(shell) == digest)
        #expect(try T.core(shell).play == before.play)
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// 8. On a won level a tap on a cell inspects it and a stroke sends nothing, both saying the play is over.
    @Test func aFinishedPlaySendsNothing() async throws {
        let won: Script.CellTarget = try #require(try Script.wonTarget(), "a won level with a plain cell")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: won.number, setUp: won.setUp)
        try #require(try T.core(shell).play.stage == .won)
        try #require(Script.pick(won.point, try Script.drawn(shell), orbit: .authored) == .cell(won.cell))
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.tap(shell, id: 1, at: won.point, time: &time)
        #expect(shell.presenter.inspectedCell == won.cell, "a tap outside playing inspects")
        #expect(shell.presenter.mirror.message == Controller.finishedReason, "the play is over")
        #expect(shell.presenter.describe(try T.core(shell)).contains(Controller.finishedReason))
        time += Script.gesturePause
        let far: Vec2 = won.point + Vec2(Script.dragReach, 0)
        Script.drag(shell, id: 2, from: won.point, to: far, time: &time)
        #expect(shell.presenter.mirror.message == Controller.finishedReason, "a stroke outside playing says why")
        #expect(shell.presenter.previewChange == nil, "nothing is previewed outside playing")
        #expect(Script.sent(shell) == sentBefore, "nothing is sent outside playing")
        #expect(try T.digest(shell) == digest)
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// 9. "Inspect at cursor" rings and describes the cursor's cell and sends nothing.
    @Test func inspectAtCursorInspectsTheCursorCell() async throws {
        let target: Script.CellTarget = try #require(try Script.pieceTarget(lifted: false), "a loose plain cell")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let ready: Core = try T.core(shell)
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        shell.presenter.mirror.column = target.cell.column
        shell.presenter.mirror.row = target.cell.row
        #expect(shell.presenter.mirror.cursor == target.cell)

        shell.presenter.inspectAtCursor()
        #expect(shell.presenter.inspectedCell == target.cell, "Inspect at cursor inspects the cursor's cell")
        try T.draw(session)
        #expect(try Script.drawn(shell).inspected == target.cell, "the drawn snapshot rings the cell")
        let words: String = try #require(shell.presenter.mirror.inspectedLabel)
        #expect(words == ready.play.level.cellDescription(target.cell, plan: ready.play.plan,
                                                          report: ready.play.report))
        #expect(shell.presenter.describe(try T.core(shell)).contains("Inspected " + words))
        #expect(Script.sent(shell) == sentBefore, "inspecting sends nothing")
        #expect(try T.digest(shell) == digest, "an inspection never changes the digest")
        let names: [String] = ["inspect-cursor", "inspect-none", "inspect-detail", "reset-view", "preview"]
        for name in names {
            #expect(CrystalQuarryControls.identifierNames.contains(name), "\(name)")
        }
    }

    /// 10. "Inspect: none" clears an inspection made by a tap and sends nothing.
    @Test func inspectNoneClearsTheInspection() async throws {
        let target: Script.GemTarget = try #require(try Script.gemTarget(), "a gem that picks")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let wanted: CrystalQuarryPickTarget = .gem(node: target.node, cell: target.cell)
        try #require(Script.pick(target.point, try Script.drawn(shell), orbit: .authored) == wanted)
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start
        Script.tap(shell, id: 1, at: target.point, time: &time)
        try #require(shell.presenter.inspectedCell == target.cell)

        shell.presenter.inspect(nil)
        #expect(shell.presenter.inspectedCell == nil, "Inspect: none clears the inspection")
        #expect(shell.presenter.mirror.inspectedLabel == nil)
        try T.draw(session)
        #expect(try Script.drawn(shell).inspected == nil, "the ring is gone")
        #expect(!shell.presenter.describe(try T.core(shell)).contains("Inspected "))
        #expect(Script.sent(shell) == sentBefore, "Inspect: none sends nothing")
        #expect(try T.digest(shell) == digest)
    }

    /// 11. "Reset view" returns an orbited camera to the authored view and sends nothing.
    @Test func resetViewRestoresTheAuthoredCamera() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: Script.candidateLevels[0])
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        let snapshot: Snapshot = try Script.drawn(shell)
        let first: Vec2 = try #require(Script.emptyPoint(snapshot, orbit: .authored), "empty space picks")
        let second: Vec2 = try #require(Script.emptyPoint(snapshot, orbit: .authored, away: first, minimum: 200),
                                        "a second empty point picks")
        var time: Double = Script.start
        Script.orbit(shell, ids: 1, 2, from: first, second, by: Vec2(0, 80), time: &time)
        try T.draw(session)
        try #require(shell.presenter.orbit != .authored, "two fingers orbit")
        #expect(shell.presenter.scene.orbit == shell.presenter.orbit)

        shell.presenter.resetView()
        #expect(shell.presenter.orbit == .authored, "Reset view restores the authored view")
        #expect(!shell.presenter.mirror.orbited)
        #expect(try Script.drawn(shell).orbit == .authored)
        try T.draw(session)
        #expect(shell.presenter.scene.orbit == .authored, "the scene draws the authored camera")
        #expect(Script.sent(shell) == sentBefore, "Reset view sends nothing")
        #expect(try T.digest(shell) == digest)
    }

    /// 12. A tap lift the kernel refuses (no action left) is sent once, shown in words and logged with its bare code
    /// and the level number.
    @Test func aRefusedTapIsShownAndLogged() async throws {
        let target: Script.CellTarget = try #require(try Script.exhaustedTarget(), "a spent budget and a loose cell")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number, setUp: target.setUp)
        let spent: Core = try T.core(shell)
        try #require(spent.play.actionsLeft == 0)
        try #require(Script.pick(target.point, try Script.drawn(shell), orbit: .authored) == .cell(target.cell))
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.tap(shell, id: 1, at: target.point, time: &time)
        #expect(Script.sent(shell).rejected == sentBefore.rejected + 1, "the refused lift is sent once")
        #expect(Script.sent(shell).accepted == sentBefore.accepted)
        #expect(try T.core(shell).play == spent.play, "a refused action changes nothing")
        #expect(try T.digest(shell) == digest)
        let entry: CrystalQuarryRefusalEntry = CrystalQuarryRefusalEntry(code: Script.budgetCode,
                                                                         levelNumber: target.number)
        #expect(shell.presenter.refusalLog == [entry], "the bare code is logged once with the level number")
        #expect(entry.words == Script.budgetCode + " on level \(target.number)")
        let message: String = try #require(shell.presenter.mirror.message, "the refusal is shown")
        #expect(message == Mirror.refusalMessage(code: Script.budgetCode))
        // Since feature 536 (R02-G24-06, FR-R02G2406-009) the panel shows the feedback plan's sentence alone.
        #expect(message == CrystalQuarryFeedbackPlan.refusalText(code: Script.budgetCode))
        #expect(message == "No actions are left: take back a split or a lift, or commit.")
        #expect(shell.presenter.describe(try T.core(shell)).contains(message))
        #expect(CrystalQuarryPresenter.refusalLogLimit == 64)
    }
}
#endif
