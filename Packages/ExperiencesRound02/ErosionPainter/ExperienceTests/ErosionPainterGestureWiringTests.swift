// ErosionPainterGestureWiringTests — feature 524 (R02-G23-04) T-R02G2304-006 (FR-R02G2304-001 … 006, 008, 009, 011,
// 013, 014; SC-R02G2304-001 … 003, 005, 006; clarifications Q1–Q5). On the simulator, through the one app's session
// host: scripted touches go to the experience's pointer entry, the shell's `handlePointer(_:viewSize:)` (the
// presenter's `pointer(_:viewSize:port:)` with the shell's own port, while the experience is active) at a
// 1,200 × 800-point view (aspect 1.5). Targets are projected through the drawn camera of the presenter's orbit
// (`ErosionPainterPicker.camera(viewSize:orbit:)` and `viewPoint` of a cell's top centre, a cloud's dome base or a
// point of the ledger plate) on the presenter's `lastSnapshot`, and each is confirmed with `ErosionPainterPicker.pick`
// (or `cell` for a cloud's drop point) at the same view size before any touch. Levels are chosen at run time from bare
// opening cores (seed n − 1 opens level n); the kernel's verdict is the one a bare core gives for the same actions.
// Modelled on MyceliumArchitectGestureWiringTests (feature 514).
// Checked:
//   a. a tap with each tool (raise, lower, spillway, rain) on a cell the tool acts on sends exactly that change for
//      the cell with the kernel's verdict;
//   b. a press shows the ghost (the kernel's preview, in the drawn snapshot and in words, no digest change, nothing
//      sent) and the release commits exactly one change and drops the preview;
//   c. a drag from a placed cloud moves it (exactly a `cell.clear` and a `cell.rain`), and a tap on the moved cloud
//      sends exactly one `cell.clear`;
//   d. a scrub along the ledger gauge changes the shown epoch only (the digest and the play unchanged);
//   e. two fingers orbit the drawn camera (scene and snapshot) and never the digest; "Reset view" and a double tap on
//      empty space return to the authored view; nothing is sent;
//   f. outside playing a tap on an editable cell sends nothing, inspects the cell and says why;
//   g. the panel: a tool button sends nothing and "Apply at cursor" sends one change by the tool on the cursor's cell;
//      a tap inspects and "Inspect: none" clears; a refused action is shown in words and its bare code logged;
//   h. a reset returns the tool, the inspection and the orbit to their defaults;
//   i. the gesture actions are the six canvas controls and the native actions every declared control.
// Explicit synthetic timestamps (no clock, no sleep, no wall-clock assertion). Explicit types and plain loops (CI
// type-check rule); no nested closure literals. Synthetic data only. Each test well under 10 s.
// Since feature 526 (R02-G23-06, T-R02G2306-005, FR-R02G2306-009) the refusal line of g. is the feedback plan's
// sentence ("That cell cannot be changed that way …").
#if os(iOS)
import CoreGraphics
@testable import ErosionPainterCore
@testable import ErosionPainterExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes

/// Scripted touches on Erosion Painter, placed through the drawn camera (feature 524).
@MainActor
enum ErosionPainterGestureScript {
    /// The experience's shell.
    typealias Shell = ErosionPainterTest.Shell
    /// The scene snapshot.
    typealias Snapshot = ErosionPainterSceneSnapshot
    /// The scene geometry.
    typealias Geometry = ErosionPainterSceneGeometry
    /// The adapter.
    typealias Core = ErosionPainterExperienceCore
    /// The picker.
    typealias Picker = ErosionPainterPicker
    /// A picked target.
    typealias Pick = ErosionPainterPickTarget
    /// The view orbit.
    typealias ViewOrbit = ErosionPainterViewOrbit
    /// A kernel action.
    typealias Action = ErosionPainterAction
    /// A board cell.
    typealias Cell = ErosionPainterCell
    /// The gesture controller.
    typealias Controller = ErosionPainterGestureController
    /// The shared experience test helpers.
    typealias T = ErosionPainterTest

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
    /// How far inside the view a touch point must lie, points.
    nonisolated static let inset: Double = 8
    /// The radii in points around a projected centre at which a touch point is tried.
    nonisolated static let radii: [Double] = [0, 3, 6]
    /// The directions tried at each radius.
    nonisolated static let directions: Int = 8
    /// The grid step of the empty-space search, points.
    nonisolated static let gridStep: Double = 12
    /// The smallest distance between a cloud drag's start and drop points, points (well past the 16-point drag).
    nonisolated static let dragReach: Double = 40
    /// The moves of a scripted drag between its touch-down and its release.
    nonisolated static let dragSteps: Int = 4
    /// The candidate levels; the first that fits is used.
    nonisolated static let candidateLevels: [Int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,
                                                     20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30]
    /// The kernel's change-rule refusal code.
    nonisolated static let actionCode: String = "r02-g23.action"

    /// What the engine has counted so far: accepted and rejected actions.
    struct Sent: Equatable {
        /// The accepted actions.
        let accepted: Int
        /// The rejected actions.
        let rejected: Int
    }

    /// A level, its set-up actions and a cell with the tap point that picks it at the authored orbit.
    struct CellTarget {
        /// The level number.
        let number: Int
        /// The actions issued before the gesture.
        let setUp: [Action]
        /// The cell.
        let cell: Cell
        /// The tap point at the authored orbit.
        let point: Vec2
    }

    /// A level with a placed cloud and the cell it can move to.
    struct CloudTarget {
        /// The level number.
        let number: Int
        /// The cell of the placed cloud (placed by the set-up action `.rain(source)`).
        let source: Cell
        /// The cell the cloud moves to.
        let destination: Cell
        /// The touch-down point on the placed cloud at the authored orbit.
        let from: Vec2
        /// The drop point over the destination (picked as a cell, clouds skipped) at the authored orbit.
        let to: Vec2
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

    /// The snapshot the presenter drew last.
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

    /// A one-finger drag with finger `id` from `a` to `b` in ``dragSteps`` moves, then lifting at `b`.
    static func drag(_ shell: Shell, id: Int, from a: Vec2, to b: Vec2, time: inout Double) {
        touch(shell, id: id, .began, at: a, time: &time)
        for step in 1...dragSteps {
            let t: Double = Double(step) / Double(dragSteps)
            touch(shell, id: id, .moved, at: a + (b - a) * t, time: &time)
        }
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
        guard let camera: ErosionPainterCamera = Picker.camera(viewSize: viewSize, orbit: orbit) else { return nil }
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

    /// A point that picks cell `cell` (near its top centre at its shown height); nil when none.
    static func cellPoint(_ cell: Cell, _ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        point(near: Geometry.topCentre(cell, snapshot), snapshot, orbit: orbit, wanted: .cell(cell))
    }

    /// A point that picks the placed cloud over `cell`; nil when none.
    static func cloudPoint(_ cell: Cell, _ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        point(near: Geometry.cloudCentre(cell, snapshot), snapshot, orbit: orbit, wanted: .cloud(cell, fixed: false))
    }

    /// A point near cell `cell`'s top centre that the cloud drag's rule (`Picker.cell`, clouds skipped) gives as
    /// `cell`; nil when none.
    static func dropPoint(_ cell: Cell, _ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        guard let c: Vec2 = project(Geometry.topCentre(cell, snapshot), orbit: orbit) else { return nil }
        for p in candidates(around: c) {
            if Picker.cell(p, viewSize: viewSize, snapshot: snapshot, orbit: orbit) == cell { return p }
        }
        return nil
    }

    /// A point on the ledger plate's centre line at plane x `x` that picks the gauge; nil when none.
    static func gaugePoint(atPlaneX x: Double, _ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        point(near: SIMD3(x, Geometry.gaugeY, 0), snapshot, orbit: orbit, wanted: .gauge)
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

    /// The core `before` after the kernel action `change`, and the adapter's answer.
    static func applied(_ before: Core, _ change: Action) -> (core: Core, result: ActionResult) {
        var copy: Core = before
        let result: ActionResult = copy.apply(T.experienceAction(change))
        return (copy, result)
    }

    /// The opening core of level `number` with `actions` applied; nil when the kernel refuses one of them.
    static func bare(_ number: Int, _ actions: [Action]) throws -> Core? {
        var core: Core = try Core.opening(number: number)
        for action in actions {
            let result: ActionResult = core.apply(T.experienceAction(action))
            if result != .accepted { return nil }
        }
        return core
    }

    // MARK: Level choice (from bare cores; the caller's `#require` records an issue when none fits)

    /// The first candidate opening, playing with at least `minimumLeft` actions left, with a cell that picks at the
    /// authored orbit on which `tool`'s change (``Controller/change(_:snapshot:tool:)``) is accepted by the kernel.
    static func toolTarget(_ tool: ErosionPainterTool, minimumLeft: Int = 1) throws -> CellTarget? {
        for number in candidateLevels {
            guard let core: Core = try bare(number, []), core.play.stage == .playing,
                  core.play.actionsLeft >= minimumLeft else {
                continue
            }
            let snapshot: Snapshot = core.snapshot(time: 0)
            for cell in cells(snapshot) {
                guard let change: Action = Controller.change(cell, snapshot: snapshot, tool: tool),
                      applied(core, change).result == .accepted,
                      let point = cellPoint(cell, snapshot, orbit: .authored) else { continue }
                return CellTarget(number: number, setUp: [], cell: cell, point: point)
            }
        }
        return nil
    }

    /// The first candidate level with four actions left at its opening (the placing rain, the move's clear and rain,
    /// and the clearing tap), a cloud placed by `.rain(source)` that picks at the authored orbit and a destination the
    /// kernel accepts the move to (a clear then a rain), whose drop point lies ``dragReach`` points or more from the
    /// cloud.
    static func cloudTarget() throws -> CloudTarget? {
        for number in candidateLevels {
            guard let core: Core = try bare(number, []), core.play.stage == .playing, core.play.actionsLeft >= 4 else {
                continue
            }
            let opening: Snapshot = core.snapshot(time: 0)
            for source in cells(opening) {
                guard Controller.change(source, snapshot: opening, tool: .rain) != nil else { continue }
                let placed: (core: Core, result: ActionResult) = applied(core, .rain(source))
                guard placed.result == .accepted else { continue }
                let snapshot: Snapshot = placed.core.snapshot(time: 0)
                guard let from: Vec2 = cloudPoint(source, snapshot, orbit: .authored) else { continue }
                for destination in cells(snapshot) where destination != source {
                    guard let to: Vec2 = dropPoint(destination, snapshot, orbit: .authored),
                          (to - from).length >= dragReach else { continue }
                    let play: ErosionPainterPlay = placed.core.play
                    let move: ErosionPainterPreview = ErosionPainterPreview.of(
                        [.clearRain(source), .rain(destination)], level: play.level, arrangement: play.arrangement,
                        stage: play.stage, actionsLeft: play.actionsLeft)
                    if move.refusal == nil {
                        return CloudTarget(number: number, source: source, destination: destination, from: from,
                                           to: to)
                    }
                }
            }
        }
        return nil
    }

    /// The first candidate level won by its certified plan and the run whose won snapshot has an editable cell that
    /// picks at the authored orbit (a raise there would be a change while playing).
    static func wonTarget() throws -> CellTarget? {
        for number in candidateLevels {
            let setUp: [Action] = try T.certifiedPlan(number) + [.run]
            guard let core: Core = try bare(number, setUp), core.play.stage == .won else { continue }
            let snapshot: Snapshot = core.snapshot(time: 0)
            for cell in snapshot.level.editable {
                if let point = cellPoint(cell, snapshot, orbit: .authored) {
                    return CellTarget(number: number, setUp: setUp, cell: cell, point: point)
                }
            }
        }
        return nil
    }

    /// The first cell of `snapshot`, row by row, that the lower tool cannot change (not editable), without a cloud,
    /// that picks at the authored orbit: a tap inspects it; nil when none.
    static func inspectableCell(_ snapshot: Snapshot) -> Cell? {
        for cell in cells(snapshot) where Controller.change(cell, snapshot: snapshot, tool: .lower) == nil {
            if snapshot.arrangement.clouds.contains(cell) || snapshot.level.fixedRain.contains(cell) { continue }
            if cellPoint(cell, snapshot, orbit: .authored) != nil { return cell }
        }
        return nil
    }
}

@MainActor
@Suite(.serialized) struct ErosionPainterGestureWiringTests {
    /// The scripted touches.
    typealias Script = ErosionPainterGestureScript
    /// The adapter.
    typealias Core = ErosionPainterExperienceCore
    /// The scene snapshot.
    typealias Snapshot = ErosionPainterSceneSnapshot
    /// The panel's mirror.
    typealias Mirror = ErosionPainterMirror
    /// The view orbit.
    typealias ViewOrbit = ErosionPainterViewOrbit
    /// A kernel action.
    typealias Action = ErosionPainterAction
    /// The gesture controller.
    typealias Controller = ErosionPainterGestureController
    /// The shared experience test helpers.
    typealias T = ErosionPainterTest

    /// a. A tap with each tool on a cell the tool acts on sends exactly that change, with the kernel's verdict.
    @Test(arguments: ErosionPainterTool.allCases)
    func aTapWithEachToolSendsItsChange(_ tool: ErosionPainterTool) async throws {
        let target: Script.CellTarget = try #require(try Script.toolTarget(tool), "a cell the \(tool) tool acts on")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let ready: Core = try T.core(shell)
        #expect(shell.presenter.tool == .raise, "raise at an opening")
        shell.presenter.chooseTool(tool)
        #expect(shell.presenter.tool == tool)
        try T.draw(session)
        let snapshot: Snapshot = try Script.drawn(shell)
        #expect(snapshot.tool == tool, "the drawn snapshot carries the tool")
        try #require(Script.pick(target.point, snapshot, orbit: .authored) == .cell(target.cell))
        let change: Action = try #require(Controller.change(target.cell, snapshot: snapshot, tool: tool))
        let expected: (core: Core, result: ActionResult) = Script.applied(ready, change)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.tap(shell, id: 1, at: target.point, time: &time)
        let after: Core = try T.core(shell)
        #expect(after.play == expected.core.play, "the kernel's verdict of \(tool.controlID)")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "exactly one \(tool.controlID)")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(after.play.records.count == ready.play.records.count + 1)
        #expect(shell.presenter.previewChange == nil)
        #expect(shell.presenter.gestureState == .idle)
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// b. A press shows the ghost (the kernel's preview) and nothing is sent; the release commits exactly one change.
    @Test func aPressShowsTheGhostAndTheReleaseCommits() async throws {
        let target: Script.CellTarget = try #require(try Script.toolTarget(.raise), "an editable cell that picks")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let ready: Core = try T.core(shell)
        let change: Action = .raise(target.cell)
        let expected: (core: Core, result: ActionResult) = Script.applied(ready, change)
        #expect(expected.result == .accepted)
        let wanted: ErosionPainterPreview = ErosionPainterPreview.of(
            [change], level: ready.play.level, arrangement: ready.play.arrangement, stage: ready.play.stage,
            actionsLeft: ready.play.actionsLeft)
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.touch(shell, id: 1, .began, at: target.point, time: &time)
        #expect(shell.presenter.gestureState == .cellPress, "the touch reached the controller")
        #expect(shell.presenter.previewChange == [change], "the press previews the tool's change")
        #expect(Script.sent(shell) == sentBefore, "nothing is sent before the release")
        #expect(try T.digest(shell) == digest, "a preview never changes the digest")
        #expect(try T.core(shell).play == ready.play)
        #expect(shell.presenter.mirror.previewLabel == Mirror.previewText(wanted, level: ready.play.level))
        #expect(shell.presenter.describe(try T.core(shell)).contains("Preview"))
        try T.draw(session)
        let previewing: Snapshot = try Script.drawn(shell)
        let preview: ErosionPainterPreview = try #require(previewing.preview, "the press is previewed")
        #expect(preview == wanted, "the ghost is the kernel's preview")
        #expect(previewing.arrangement == ready.play.arrangement, "the committed arrangement is still drawn")
        #expect(shell.presenter.fallbackReason == nil)
        #expect(try T.digest(shell) == digest)

        Script.touch(shell, id: 1, .ended, at: target.point, time: &time)
        #expect(try T.core(shell).play == expected.core.play, "the kernel's verdict")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "exactly one cell.raise")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(try T.digest(shell) != digest)
        #expect(shell.presenter.previewChange == nil, "the release drops the preview")
        #expect(shell.presenter.mirror.previewLabel == nil)
        #expect(shell.presenter.gestureState == .idle)
        try T.draw(session)
        #expect(try Script.drawn(shell).preview == nil, "the next frame draws no ghost")
    }

    /// c. A drag from a placed cloud moves it; a tap on the moved cloud clears it.
    @Test func aCloudDragMovesTheCloudAndATapClearsIt() async throws {
        let target: Script.CloudTarget = try #require(try Script.cloudTarget(), "a placed cloud that can move")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number, setUp: [.rain(target.source)])
        let placed: Core = try T.core(shell)
        try #require(placed.play.arrangement.clouds.contains(target.source))
        let snapshot: Snapshot = try Script.drawn(shell)
        try #require(Script.pick(target.from, snapshot, orbit: .authored) == .cloud(target.source, fixed: false))
        let moved: Core = try #require(try Script.bare(target.number, [.rain(target.source),
                                                                      .clearRain(target.source),
                                                                      .rain(target.destination)]))
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.touch(shell, id: 1, .began, at: target.from, time: &time)
        #expect(shell.presenter.gestureState == .cloudPress)
        #expect(shell.presenter.previewChange == [.clearRain(target.source)], "the press previews the clear")
        for step in 1...Script.dragSteps {
            let t: Double = Double(step) / Double(Script.dragSteps)
            Script.touch(shell, id: 1, .moved, at: target.from + (target.to - target.from) * t, time: &time)
        }
        #expect(shell.presenter.gestureState == .cloudDrag)
        #expect(shell.presenter.previewChange == [.clearRain(target.source), .rain(target.destination)],
                "the drag previews the move")
        #expect(Script.sent(shell) == sentBefore, "nothing is sent before the release")
        Script.touch(shell, id: 1, .ended, at: target.to, time: &time)
        let after: Core = try T.core(shell)
        #expect(after.play == moved.play, "the kernel's verdict of the clear and the rain")
        #expect(after.play.arrangement.clouds.contains(target.destination), "the cloud moved")
        #expect(!after.play.arrangement.clouds.contains(target.source))
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 2, "exactly a cell.clear and a cell.rain")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(shell.presenter.previewChange == nil)

        try T.draw(session)
        let drawn: Snapshot = try Script.drawn(shell)
        let cloud: Vec2 = try #require(Script.cloudPoint(target.destination, drawn, orbit: .authored),
                                       "the moved cloud picks")
        time += Script.gesturePause
        Script.tap(shell, id: 2, at: cloud, time: &time)
        let cleared: Core = try T.core(shell)
        #expect(cleared.play == Script.applied(after, .clearRain(target.destination)).core.play)
        #expect(!cleared.play.arrangement.clouds.contains(target.destination), "the tap cleared the cloud")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 3, "exactly one cell.clear")
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// d. A scrub along the ledger gauge changes the shown epoch only.
    @Test func aGaugeScrubChangesTheShownEpochOnly() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: Script.candidateLevels[0])
        let before: Core = try T.core(shell)
        let run: Int = before.play.report.epochs.count
        try #require(run >= 2, "an opening that predicts two epochs or more")
        #expect(before.shownEpoch == run, "an opening shows the epochs run")
        let snapshot: Snapshot = try Script.drawn(shell)
        let right: Vec2 = try #require(Script.gaugePoint(atPlaneX: 0.9, snapshot, orbit: .authored), "the gauge picks")
        let left: Vec2 = try #require(Script.gaugePoint(atPlaneX: -0.9, snapshot, orbit: .authored))
        let cast: Vec2 = try #require(Script.Picker.cast(left, viewSize: Script.viewSize, orbit: .authored))
        let wanted: Int = Script.Picker.epoch(atPlaneX: cast.x, epochsRun: run)
        #expect(wanted < run)
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.drag(shell, id: 1, from: right, to: left, time: &time)
        let after: Core = try T.core(shell)
        #expect(after.shownEpoch == wanted, "the shown epoch follows the finger")
        #expect(after.play == before.play, "a scrub never changes the play")
        #expect(try T.digest(shell) == digest, "a scrub never changes the digest")
        #expect(Script.sent(shell).accepted > sentBefore.accepted, "erosion.show was sent")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(shell.presenter.mirror.shownEpoch == wanted)
        try T.draw(session)
        #expect(try Script.drawn(shell).shownEpoch == wanted, "the drawn snapshot shows the epoch")
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// e. Two fingers orbit the drawn camera and change no digest; "Reset view" and a double tap on empty space return
    /// to the authored view.
    @Test func anOrbitChangesTheViewButNotTheDigest() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: Script.candidateLevels[0])
        let before: Core = try T.core(shell)
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        #expect(shell.presenter.orbit == .authored)
        let snapshot: Snapshot = try Script.drawn(shell)
        let first: Vec2 = try #require(Script.emptyPoint(snapshot, orbit: .authored), "empty space picks")
        let second: Vec2 = try #require(Script.emptyPoint(snapshot, orbit: .authored, away: first, minimum: 200),
                                        "a second empty point picks")
        let shift: Vec2 = Vec2(100, 0)
        var time: Double = Script.start

        Script.orbit(shell, ids: 1, 2, from: first, second, by: shift, time: &time)
        let orbit: ViewOrbit = shell.presenter.orbit
        #expect(orbit != .authored, "two fingers orbit the camera")
        #expect(orbit == orbit.clamped(), "the orbit stays within its bounds")
        #expect(shell.presenter.gestureState == .idle, "every finger lifted")
        #expect(shell.presenter.mirror.orbited)
        #expect(Script.sent(shell) == sentBefore, "an orbit sends nothing")
        #expect(try T.digest(shell) == digest, "an orbit never changes the digest")
        try T.draw(session)
        #expect(shell.presenter.scene.orbit == orbit, "the scene draws the orbit")
        #expect(try Script.drawn(shell).orbit == orbit, "the drawn snapshot carries the orbit")
        #expect(shell.presenter.fallbackReason == nil, "\(shell.presenter.fallbackReason ?? "")")

        shell.presenter.resetView()
        #expect(shell.presenter.orbit == .authored, "Reset view restores the authored view")
        #expect(!shell.presenter.mirror.orbited)
        #expect(Script.sent(shell) == sentBefore, "Reset view sends nothing")
        try T.draw(session)
        #expect(shell.presenter.scene.orbit == .authored)
        #expect(try T.digest(shell) == digest)

        time += Script.gesturePause
        Script.orbit(shell, ids: 3, 4, from: first, second, by: shift, time: &time)
        let turned: ViewOrbit = shell.presenter.orbit
        #expect(turned != .authored)
        try T.draw(session)
        let drawn: Snapshot = try Script.drawn(shell)
        let empty: Vec2 = try #require(Script.emptyPoint(drawn, orbit: turned), "empty space picks at the orbit")
        time += Script.gesturePause
        Script.tap(shell, id: 5, at: empty, time: &time)
        #expect(shell.presenter.orbit == turned, "a single tap on empty space keeps the orbit")
        time += Script.tapGap
        Script.tap(shell, id: 6, at: empty, time: &time)
        #expect(shell.presenter.orbit == .authored, "a double tap on empty space resets the view")
        try T.draw(session)
        #expect(shell.presenter.scene.orbit == .authored)
        #expect(try Script.drawn(shell).orbit == .authored)
        #expect(Script.sent(shell) == sentBefore, "no kernel action and no epoch")
        #expect(try T.digest(shell) == digest)
        let after: Core = try T.core(shell)
        #expect(after.shownEpoch == before.shownEpoch)
        #expect(after.play == before.play)
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// f. Outside playing a tap on an editable cell sends nothing, inspects it and says the play is over.
    @Test func aTapOutsidePlayingSendsNothingAndExplains() async throws {
        let won: Script.CellTarget = try #require(try Script.wonTarget(), "a won level with an editable cell")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: won.number, setUp: won.setUp)
        try #require(try T.core(shell).play.stage == .won)
        try #require(Script.pick(won.point, try Script.drawn(shell), orbit: .authored) == .cell(won.cell))
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.touch(shell, id: 1, .began, at: won.point, time: &time)
        #expect(shell.presenter.previewChange == nil, "nothing is previewed outside playing")
        Script.touch(shell, id: 1, .ended, at: won.point, time: &time)
        #expect(shell.presenter.mirror.message == Controller.finishedReason, "the play is over")
        #expect(shell.presenter.describe(try T.core(shell)).contains(Controller.finishedReason))
        #expect(shell.presenter.inspectedCell == won.cell, "a tap outside playing inspects")
        #expect(Script.sent(shell) == sentBefore, "nothing is sent outside playing")
        #expect(try T.digest(shell) == digest)
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// g. The panel: a tool button and "Apply at cursor"; a tap inspects and "Inspect: none" clears; a refused action
    /// is shown in words and its bare code logged.
    @Test func thePanelButtonsBehave() async throws {
        let target: Script.CellTarget = try #require(try Script.toolTarget(.lower, minimumLeft: 2),
                                                         "a cell a lower is accepted on, two actions left")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let ready: Core = try T.core(shell)
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)

        shell.presenter.chooseTool(.lower)
        #expect(shell.presenter.mirror.tool == .lower, "the panel shows the tool")
        #expect(Script.sent(shell) == sentBefore, "choosing a tool sends nothing")
        #expect(try T.digest(shell) == digest, "the tool never changes the digest")
        shell.presenter.mirror.column = target.cell.column
        shell.presenter.mirror.row = target.cell.row
        #expect(shell.presenter.mirror.cursor == target.cell)
        let result: ActionResult = shell.presenter.applyAtCursor(port: shell.port)
        #expect(result == .accepted, "\(result.code)")
        let lowered: Core = try T.core(shell)
        #expect(lowered.play == Script.applied(ready, .lower(target.cell)).core.play, "Apply at cursor lowered")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "exactly one cell.lower")

        try T.draw(session)
        let drawn: Snapshot = try Script.drawn(shell)
        let cell: ErosionPainterCell = try #require(Script.inspectableCell(drawn),
                                                    "a cell the lower tool cannot change")
        let point: Vec2 = try #require(Script.cellPoint(cell, drawn, orbit: .authored))
        var time: Double = Script.start
        Script.tap(shell, id: 1, at: point, time: &time)
        #expect(shell.presenter.inspectedCell == cell, "a tap on a cell the tool cannot change inspects it")
        try T.draw(session)
        #expect(try Script.drawn(shell).inspected == cell, "the drawn snapshot rings the cell")
        let words: String = try #require(shell.presenter.mirror.inspectedLabel)
        #expect(words == lowered.play.level.cellDescription(cell, arrangement: lowered.play.arrangement,
                                                             report: lowered.play.report))
        #expect(shell.presenter.describe(try T.core(shell)).contains("Inspected " + words))
        shell.presenter.inspect(nil)
        #expect(shell.presenter.inspectedCell == nil, "Inspect: none clears the inspection")
        #expect(shell.presenter.mirror.inspectedLabel == nil)
        try T.draw(session)
        #expect(try Script.drawn(shell).inspected == nil)
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "inspecting sends nothing")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)

        let afterLower: String = try T.digest(shell)
        let refused: ActionResult = shell.presenter.send("cell.clear", [0, 0], port: shell.port)
        #expect(!refused.isAccepted, "no placed cloud to clear on (0, 0)")
        #expect(refused.code.hasSuffix(Script.actionCode), "\(refused.code)")
        #expect(shell.presenter.refusalLog == [Script.actionCode], "the bare code is logged once")
        #expect(shell.presenter.mirror.message == Mirror.refusalMessage(code: refused.code))
        // Since feature 526 (R02-G23-06, FR-R02G2306-009) the panel shows the feedback plan's sentence alone.
        #expect(shell.presenter.mirror.message == ErosionPainterFeedbackPlan.refusalText(code: refused.code))
        #expect(shell.presenter.mirror.message?.hasPrefix("That cell cannot be changed that way") == true)
        #expect(try T.digest(shell) == afterLower)
    }

    /// h. A reset returns the tool, the inspection and the orbit to their defaults.
    @Test func aResetClearsThePresentation() async throws {
        let target: Script.CellTarget = try #require(try Script.toolTarget(.raise), "an editable cell that picks")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let snapshot: Snapshot = try Script.drawn(shell)
        let first: Vec2 = try #require(Script.emptyPoint(snapshot, orbit: .authored), "empty space picks")
        let second: Vec2 = try #require(Script.emptyPoint(snapshot, orbit: .authored, away: first, minimum: 200),
                                        "a second empty point picks")
        var time: Double = Script.start
        Script.tap(shell, id: 1, at: target.point, time: &time)
        #expect(try T.core(shell).play.actionsSpent == 1, "one raise made")
        time += Script.gesturePause
        shell.presenter.chooseTool(.spillway)
        shell.presenter.inspect(target.cell)
        Script.orbit(shell, ids: 2, 3, from: first, second, by: Vec2(100, 0), time: &time)
        try T.draw(session)
        #expect(shell.presenter.tool == .spillway)
        #expect(shell.presenter.inspectedCell == target.cell)
        #expect(shell.presenter.orbit != .authored)

        try shell.reset()
        #expect(try T.core(shell).play.actionsSpent == 0, "a reset returns to the opening")
        #expect(shell.presenter.tool == .raise, "a reset returns the tool to raise")
        #expect(shell.presenter.inspectedCell == nil, "a reset clears the inspection")
        #expect(shell.presenter.previewChange == nil)
        #expect(shell.presenter.orbit == .authored, "a reset returns the camera to the authored view")
        try T.draw(session)
        #expect(try Script.drawn(shell).inspected == nil)
        #expect(try Script.drawn(shell).orbit == .authored)
        #expect(shell.presenter.scene.orbit == .authored)
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// i. The canvas gestures send the six canvas controls; the native controls every declared control.
    @Test func theGestureAndNativeActionSets() {
        let presenter: ErosionPainterPresenter = ErosionPainterPresenter(reduceMotion: false, reduceFlashing: false)
        let gestures: Set<String> = ["cell.raise", "cell.lower", "cell.spillway", "cell.rain", "cell.clear",
                                     "erosion.show"]
        #expect(presenter.gestureActions == gestures)
        #expect(presenter.nativeActions == Set(Core.actionIDs))
        #expect(presenter.gestureActions.isSubset(of: presenter.nativeActions), "the panel can do what a gesture can")
        #expect(presenter.orbit == .authored)
        #expect(presenter.gestureState == .idle)
        #expect(presenter.tool == .raise)
        #expect(presenter.previewChange == nil && presenter.inspectedCell == nil)
        #expect(presenter.refusalLog.isEmpty)
        #expect(ErosionPainterPresenter.refusalLogLimit == 64)
        let names: [String] = ["tool-raise", "tool-lower", "tool-spillway", "tool-rain", "apply", "inspect-none",
                               "reset-view", "preview"]
        for name in names {
            #expect(ErosionPainterControls.identifierNames.contains(name), "\(name)")
        }
    }
}
#endif
