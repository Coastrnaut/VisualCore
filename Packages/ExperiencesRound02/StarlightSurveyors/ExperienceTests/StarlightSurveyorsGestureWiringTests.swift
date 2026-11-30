// StarlightSurveyorsGestureWiringTests — feature 544 (R02-G25-04) T-R02G2504-006 (agent C; FR-R02G2504-001 … 005,
// 008, 009, 011, 012, 013, 015; SC-R02G2504-001 … 003, 006, 007; clarifications Q2–Q4). On the simulator, through the
// one app's session host: twelve scripted cases send touches to the experience's pointer entry, the shell's
// `handlePointer(_:viewSize:)` (the presenter's `pointer(_:viewSize:port:)` with the shell's own port, while the
// experience is active), at a 1,200 × 800-point view (aspect 1.5), or press the panel's new buttons through the
// presenter. Targets are projected through the drawn camera of the presenter's orbit (`orbit.camera(aspect:)` and
// `StarlightSurveyorsSceneGeometry.project`) from the drawn geometry (ring centre circles, pip and dial centres, star
// marks) on the presenter's `lastSnapshot`, and each is confirmed with `StarlightSurveyorsPicker.pick` at the same
// view size before any touch. Levels are chosen at run time from bare opening cores (seed n − 1 opens level n); the
// kernel's verdict is the one a bare core gives for the same single steps, and a ring sweep is n + ½ detents around
// the projected centre P, so its step count is n (the independent computation is the host tests' job). Modelled on
// CrystalQuarryGestureWiringTests (feature 534, T-R02G2404-006).
// Checked:
//    1. a ring drag grabs the ring and previews its turns (nothing sent, no digest change) and the release sends
//       exactly one `gimbal.turn` per detent with the kernel's verdict;
//    2. a drag on a fixed gimbal's ring previews the refusal, sends nothing at release, explains it with its reason
//       code and logs the code with the level number;
//    3. a two-finger pinch previews one zoom step and the first lift sends exactly one `zoom.step`;
//    4. a tap on a zoom dial segment sends the `zoom.step` actions from the current setting to that segment;
//    5. a tap on the lock pip sends exactly one `checkpoint.lock` and a tap on the unlock pip one `checkpoint.unlock`;
//    6. a tap on a star inspects it (outlined in the drawn snapshot, words described, nothing sent) and a second tap
//       clears it;
//    7. a press on the lock pip previews the lock (the kernel's preview, drawn and in words, nothing sent) and the
//       release over the same pip sends exactly one `checkpoint.lock` and drops the preview;
//    8. two fingers orbit the drawn camera (scene and snapshot), never the digest; a double tap on empty space returns
//       to the authored view; nothing is sent;
//    9. on a won level a ring drag sends nothing and says the play is over, and a ring tap still inspects the gimbal;
//   10. the panel's Inspect buttons (next star, next lens, gimbal x, y, z, checkpoint) outline and describe their
//       targets and send nothing, and every panel identifier is used once;
//   11. the panel's "Inspect: none" clears an inspection made by a tap and sends nothing;
//   12. the panel's "Reset view" returns an orbited camera to the authored view and sends nothing.
// Explicit synthetic timestamps (no clock, no sleep, no wall-clock assertion). Explicit types and plain loops (CI
// type-check rule); no nested closure literals. Synthetic data only. Each test well under 10 s.
#if os(iOS)
import CoreGraphics
import Foundation
@testable import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes

/// Scripted touches on Starlight Surveyors, placed through the drawn camera (feature 544).
@MainActor
enum StarlightSurveyorsGestureScript {
    /// The experience's shell.
    typealias Shell = StarlightSurveyorsTest.Shell
    /// The scene snapshot.
    typealias Snapshot = StarlightSurveyorsSceneSnapshot
    /// The scene geometry.
    typealias Geometry = StarlightSurveyorsSceneGeometry
    /// The adapter.
    typealias Core = StarlightSurveyorsExperienceCore
    /// A picked target.
    typealias Pick = StarlightSurveyorsPickTarget
    /// The view orbit.
    typealias ViewOrbit = StarlightSurveyorsViewOrbit
    /// A kernel action.
    typealias Action = StarlightSurveyorsAction
    /// A gimbal axis.
    typealias Axis = StarlightSurveyorsAxis
    /// The shared experience test helpers.
    typealias T = StarlightSurveyorsTest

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
    /// The 15° detent in degrees.
    nonisolated static let detentDegrees: Double = 15
    /// The candidate levels; the first that fits is used.
    nonisolated static let candidateLevels: [Int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 21, 22, 41, 61, 81]
    /// The kernel's action refusal code.
    nonisolated static let actionCode: String = "r02-g25.action"

    /// What the engine has counted so far: accepted and rejected actions.
    struct Sent: Equatable {
        /// The accepted actions.
        let accepted: Int
        /// The rejected actions.
        let rejected: Int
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

    /// Finger `id` down at the first point, moved through the others (no release).
    static func moves(_ shell: Shell, id: Int, along points: [Vec2], time: inout Double) {
        touch(shell, id: id, .began, at: points[0], time: &time)
        for index in 1..<points.count { touch(shell, id: id, .moved, at: points[index], time: &time) }
    }

    /// Finger `id` down at the first point, moved through the others, lifted at the last.
    static func path(_ shell: Shell, id: Int, along points: [Vec2], time: inout Double) {
        moves(shell, id: id, along: points, time: &time)
        touch(shell, id: id, .ended, at: points[points.count - 1], time: &time)
    }

    /// A two-finger orbit with fingers `first` and `second` from `a` and `b`, both moving by `shift` in ten steps
    /// (each finger's step a twentieth of the start distance at most, so the distance ratio stays in the pinch band),
    /// then lifting.
    static func orbit(_ shell: Shell, ids first: Int, _ second: Int, from a: Vec2, _ b: Vec2, by shift: Vec2,
                      time: inout Double) {
        touch(shell, id: first, .began, at: a, time: &time)
        touch(shell, id: second, .began, at: b, time: &time)
        for step in 1...10 {
            let t: Double = Double(step) / 10
            touch(shell, id: first, .moved, at: a + shift * t, time: &time)
            touch(shell, id: second, .moved, at: b + shift * t, time: &time)
        }
        touch(shell, id: first, .ended, at: a + shift, time: &time)
        touch(shell, id: second, .ended, at: b + shift, time: &time)
    }

    /// The finger positions of a symmetric pinch about `c` from distance `d0` to `d0`·`ratio` in `m` moves.
    static func pinchMoves(_ c: Vec2, d0: Double, ratio: Double, m: Int) -> [(Vec2, Vec2)] {
        var list: [(Vec2, Vec2)] = []
        for k in 1...m {
            let d: Double = d0 * (1 + (ratio - 1) * Double(k) / Double(m))
            list.append((Vec2(c.x - d / 2, c.y), Vec2(c.x + d / 2, c.y)))
        }
        return list
    }

    /// Whether `p` lies inside the view with a margin of 8 points.
    static func inside(_ p: Vec2) -> Bool {
        p.x > 8 && p.y > 8 && p.x < viewWidth - 8 && p.y < viewHeight - 8
    }

    /// What the picker gives for `location` on `snapshot` at `orbit`.
    static func pick(_ location: Vec2, _ snapshot: Snapshot, orbit: ViewOrbit) -> Pick {
        StarlightSurveyorsPicker.pick(location, viewSize: viewSize, snapshot: snapshot, orbit: orbit)
    }

    /// World `point` in view points through the drawn camera at `orbit`; nil when it does not project.
    static func project(_ point: SIMD3<Double>, orbit: ViewOrbit) -> Vec2? {
        let camera: StarlightSurveyorsViewCamera = orbit.camera(aspect: viewWidth / viewHeight)
        guard let p: SIMD2<Double> = Geometry.project(point, camera: camera) else { return nil }
        return Vec2(p.x * viewWidth, p.y * viewHeight)
    }

    /// The first of `worlds` whose view point is inside the view and picks `wanted`; nil when none.
    static func point(of worlds: [SIMD3<Double>], _ snapshot: Snapshot, orbit: ViewOrbit, wanted: Pick) -> Vec2? {
        for world in worlds {
            guard let p: Vec2 = project(world, orbit: orbit), inside(p) else { continue }
            if pick(p, snapshot, orbit: orbit) == wanted { return p }
        }
        return nil
    }

    /// P: the instrument centre O = (0, 0, 1.0) in view points.
    static func centre(orbit: ViewOrbit) -> Vec2? {
        project(Geometry.centre, orbit: orbit)
    }

    /// The ring index of an axis: z outer 0, y middle 1, x inner 2.
    static func ring(_ axis: Axis) -> Int {
        switch axis {
        case .z: return 0
        case .y: return 1
        case .x: return 2
        }
    }

    /// A point on ring `axis`'s centre circle at least `reach` points from P that picks that ring (48 angles tried).
    static func ringPoint(_ axis: Axis, _ snapshot: Snapshot, orbit: ViewOrbit, reach: Double = 80) -> Vec2? {
        guard let p: Vec2 = centre(orbit: orbit) else { return nil }
        let r: Int = ring(axis)
        let m: [[Double]] = Geometry.ringRotation(r, pose: snapshot.pose)
        for j in 0..<48 {
            let a: Double = Double(j) * 2 * Double.pi / 48 + 0.03
            let local: SIMD3<Double> = SIMD3(Geometry.ringRadii[r] * cos(a), Geometry.ringRadii[r] * sin(a), 0)
            guard let q: Vec2 = project(Geometry.ringPoint(m, local), orbit: orbit), inside(q),
                  (q - p).length >= reach else { continue }
            if pick(q, snapshot, orbit: orbit) == .ring(axis) { return q }
        }
        return nil
    }

    /// A point of dial segment `segment`; nil when none.
    static func dialPoint(_ segment: Int, _ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        point(of: [Geometry.zoomCentre(segment, snapshot)], snapshot, orbit: orbit, wanted: .dial(segment))
    }

    /// A point of pip `index`; nil when none.
    static func pipPoint(_ index: Int, _ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        point(of: [Geometry.pip(index, snapshot)], snapshot, orbit: orbit, wanted: .pip(index))
    }

    /// A point of one of star `index`'s drawn marks (its drawn pair's plate point, its sky position, its anchor);
    /// nil when none picks that star.
    static func starPoint(_ index: Int, _ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        var worlds: [SIMD3<Double>] = []
        for pair in snapshot.drawnPairs where pair.star == index && pair.insideViewport {
            if let u = pair.u, let v = pair.v { worlds.append(Geometry.platePoint(u: u, v: v)) }
        }
        if let p = snapshot.skyPosition(star: index) { worlds.append(Geometry.platePoint(u: p.u, v: p.v)) }
        worlds.append(Geometry.anchor(snapshot.level.stars[index]))
        for world in worlds {
            guard let p: Vec2 = project(world, orbit: orbit), inside(p) else { continue }
            if case .star(let picked, _) = pick(p, snapshot, orbit: orbit), picked == index { return p }
        }
        return nil
    }

    /// A point of empty space near the view's corners and edges; nil when none.
    static func emptyPoint(_ snapshot: Snapshot, orbit: ViewOrbit) -> Vec2? {
        let fractions: [(Double, Double)] = [(0.04, 0.04), (0.96, 0.04), (0.04, 0.5), (0.96, 0.5), (0.5, 0.03),
                                             (0.04, 0.96), (0.96, 0.96), (0.5, 0.97)]
        for f in fractions {
            let p: Vec2 = Vec2(viewWidth * f.0, viewHeight * f.1)
            if pick(p, snapshot, orbit: orbit) == .empty { return p }
        }
        return nil
    }

    /// The smallest prime ≥ `low`.
    static func prime(atLeast low: Int) -> Int {
        var n: Int = max(low, 2)
        while true {
            var composite: Bool = false
            var d: Int = 2
            while d * d <= n {
                if n % d == 0 { composite = true }
                d += 1
            }
            if !composite { return n }
            n += 1
        }
    }

    /// A ring sweep from `start` about `p`: `n` + ½ detents (sign of `n`, counter-clockwise positive) in m moves on
    /// the circle through `start`; m is a prime above 2|n| + 1, so no intermediate angle falls on a detent.
    static func sweepPath(from start: Vec2, about p: Vec2, n: Int) -> [Vec2] {
        let rho: Double = (start - p).length
        let alpha: Double = atan2(-(start.y - p.y), start.x - p.x)
        let halves: Int = 2 * abs(n) + 1
        let theta: Double = Double(n >= 0 ? 1 : -1) * Double(halves) * detentDegrees / 2 * Double.pi / 180
        let m: Int = prime(atLeast: max(11, 2 * abs(n) + 3, Int(abs(theta) * 180 / Double.pi / 5) + 1))
        var points: [Vec2] = [start]
        for k in 1...m {
            let a: Double = alpha + theta * Double(k) / Double(m)
            points.append(Vec2(p.x + rho * cos(a), p.y - rho * sin(a)))
        }
        return points
    }

    /// |`n`| single turns of `axis` (sign of `n`).
    static func turns(_ axis: Axis, _ n: Int) -> [Action] {
        var list: [Action] = []
        for _ in 0..<abs(n) { list.append(.turn(axis, n > 0 ? .up : .down)) }
        return list
    }

    /// |`n`| single zooms (sign of `n`).
    static func zooms(_ n: Int) -> [Action] {
        var list: [Action] = []
        for _ in 0..<abs(n) { list.append(.zoom(n > 0 ? .up : .down)) }
        return list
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

    /// The position of the snapshot's zoom in its level's list (0 when unlisted).
    static func zoomIndex(_ snapshot: Snapshot) -> Int {
        snapshot.level.zooms.firstIndex(of: snapshot.pose.zoom) ?? 0
    }
}

@MainActor
@Suite(.serialized) struct StarlightSurveyorsGestureWiringTests {
    /// The scripted touches.
    typealias Script = StarlightSurveyorsGestureScript
    /// The adapter.
    typealias Core = StarlightSurveyorsExperienceCore
    /// The scene snapshot.
    typealias Snapshot = StarlightSurveyorsSceneSnapshot
    /// The panel's mirror.
    typealias Mirror = StarlightSurveyorsMirror
    /// The view orbit.
    typealias ViewOrbit = StarlightSurveyorsViewOrbit
    /// A kernel action.
    typealias Action = StarlightSurveyorsAction
    /// A gimbal axis.
    typealias Axis = StarlightSurveyorsAxis
    /// An inspected target.
    typealias Inspection = StarlightSurveyorsInspection
    /// The gesture controller.
    typealias Controller = StarlightSurveyorsGestureController
    /// The presenter.
    typealias Presenter = StarlightSurveyorsPresenter
    /// The shared experience test helpers.
    typealias T = StarlightSurveyorsTest

    /// 1. A ring drag grabs and previews its turns; the release sends exactly one `gimbal.turn` per detent.
    @Test func aRingDragTurnsTheGimbal() async throws {
        let number: Int = Script.candidateLevels[0]
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: number)
        let ready: Core = try T.core(shell)
        let axis: Axis = try #require(ready.play.level.turnable.last, "a turnable gimbal")
        let snapshot: Snapshot = try Script.drawn(shell)
        let start: Vec2 = try #require(Script.ringPoint(axis, snapshot, orbit: .authored), "the ring picks")
        let p: Vec2 = try #require(Script.centre(orbit: .authored))
        let points: [Vec2] = Script.sweepPath(from: start, about: p, n: 2)
        let steps: [Action] = Script.turns(axis, 2)
        let expected: Core = try #require(try Script.bare(number, steps), "the kernel accepts two turns")
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.moves(shell, id: 1, along: points, time: &time)
        #expect(shell.presenter.gestureState == .turning, "the touch became a turn")
        #expect(shell.presenter.grabbedRing == axis && shell.presenter.mirror.grabbed == axis)
        #expect(shell.presenter.gestureSteps == 2)
        #expect(shell.presenter.previewChange == steps, "the turn previews its single steps")
        #expect(Script.sent(shell) == sentBefore, "nothing is sent before the release")
        #expect(try T.digest(shell) == digest, "a preview never changes the digest")
        let previewing: Snapshot = try Script.drawn(shell)
        #expect(previewing.grabbed == axis, "the drawn snapshot outlines the grabbed ring")
        let preview: StarlightSurveyorsPreview = try #require(previewing.preview, "the turn is previewed")
        #expect(preview == ready.preview(steps), "the ghost is the kernel's preview")
        #expect(preview.refusal == nil && preview.accepted == 2)
        #expect(shell.presenter.mirror.previewLabel == Mirror.previewText(preview, level: ready.play.level))
        try T.draw(session)
        #expect(shell.presenter.fallbackReason == nil)

        Script.touch(shell, id: 1, .ended, at: points[points.count - 1], time: &time)
        let after: Core = try T.core(shell)
        #expect(after.play == expected.play, "the kernel's verdict of the two turns")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 2, "one action per detent")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(after.play.records.count == ready.play.records.count + 2, "one record per step")
        #expect(shell.presenter.previewChange == nil, "the release drops the preview")
        #expect(shell.presenter.mirror.grabbed == nil && shell.presenter.grabbedRing == nil)
        #expect(shell.presenter.gestureState == .idle)
        #expect(shell.presenter.refusalLog.isEmpty)
        try T.draw(session)
        let released: Snapshot = try Script.drawn(shell)
        #expect(released.preview == nil && released.grabbed == nil, "the next frame draws no ghost and no outline")
        let gestures: Set<String> = ["gimbal.turn", "zoom.step", "checkpoint.lock", "checkpoint.unlock"]
        #expect(shell.presenter.gestureActions == gestures)
        #expect(shell.presenter.gestureActions.isSubset(of: shell.presenter.nativeActions))
        #expect(shell.presenter.nativeActions == Set(Core.actionIDs))
    }

    /// 2. A drag on a fixed gimbal's ring sends nothing, explains the refusal and logs its code with the level.
    @Test func aRefusedDragIsExplainedAndLogged() async throws {
        let number: Int = Script.candidateLevels[0]
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: number)
        let ready: Core = try T.core(shell)
        var fixedAxis: Axis? = nil
        for axis in Axis.allCases where fixedAxis == nil && !ready.play.level.turnable.contains(axis) {
            fixedAxis = axis
        }
        let axis: Axis = try #require(fixedAxis, "a level with a fixed gimbal")
        let snapshot: Snapshot = try Script.drawn(shell)
        let start: Vec2 = try #require(Script.ringPoint(axis, snapshot, orbit: .authored), "the fixed ring picks")
        let p: Vec2 = try #require(Script.centre(orbit: .authored))
        let points: [Vec2] = Script.sweepPath(from: start, about: p, n: 2)
        let steps: [Action] = Script.turns(axis, 2)
        let wanted: StarlightSurveyorsPreview = ready.preview(steps)
        let refusal: StarlightSurveyorsError = try #require(wanted.refusal, "the kernel refuses a fixed gimbal")
        #expect(wanted.accepted == 0)
        let reason: String = Controller.refusalReason(refusal, action: steps[0])
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.moves(shell, id: 1, along: points, time: &time)
        #expect(shell.presenter.previewChange == steps)
        #expect(try Script.drawn(shell).preview == wanted, "the preview names the kernel's refusal")
        let label: String = try #require(shell.presenter.mirror.previewLabel)
        #expect(label.contains("refused: " + reason), "\(label)")
        Script.touch(shell, id: 1, .ended, at: points[points.count - 1], time: &time)

        #expect(shell.presenter.mirror.message == reason, "the refusal is explained with its reason code")
        #expect(reason.hasSuffix("(" + Script.actionCode + ")"))
        #expect(shell.presenter.describe(try T.core(shell)).contains(reason))
        #expect(Script.sent(shell) == sentBefore, "a refused drag sends nothing")
        #expect(try T.core(shell).play == ready.play)
        #expect(try T.digest(shell) == digest)
        #expect(shell.presenter.previewChange == nil && shell.presenter.mirror.grabbed == nil)
        let entry: StarlightSurveyorsRefusalEntry = StarlightSurveyorsRefusalEntry(code: Script.actionCode,
                                                                                   levelNumber: number)
        #expect(shell.presenter.refusalLog == [entry], "the code is logged once with the level number")
        #expect(entry.words == Script.actionCode + " on level \(number)")
        #expect(Mirror.explainedRefusalCode(reason) == Script.actionCode)
        #expect(Presenter.refusalLogLimit == 64)
    }

    /// 3. A two-finger pinch previews one zoom step; the first lift sends exactly one `zoom.step`.
    @Test func aPinchStepsTheZoom() async throws {
        let number: Int = Script.candidateLevels[0]
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: number)
        let ready: Core = try T.core(shell)
        try #require(ready.play.level.zooms.count >= 2, "a level with two zooms")
        let opening: Snapshot = try Script.drawn(shell)
        let down: Bool = Script.zoomIndex(opening) > 0
        let step: [Action] = Script.zooms(down ? -1 : 1)
        let expected: Core = try #require(try Script.bare(number, step), "the kernel accepts the zoom")
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        let c: Vec2 = Vec2(Script.viewWidth / 2, Script.viewHeight / 2)
        let a: Vec2 = Vec2(c.x - 40, c.y)
        let b: Vec2 = Vec2(c.x + 40, c.y)
        let list: [(Vec2, Vec2)] = Script.pinchMoves(c, d0: 80, ratio: pow(1.25, down ? -1.5 : 1.5), m: 40)
        var time: Double = Script.start

        Script.touch(shell, id: 1, .began, at: a, time: &time)
        Script.touch(shell, id: 2, .began, at: b, time: &time)
        for move in list {
            Script.touch(shell, id: 1, .moved, at: move.0, time: &time)
            Script.touch(shell, id: 2, .moved, at: move.1, time: &time)
        }
        #expect(shell.presenter.gestureState == .pinching, "the two fingers pinch")
        #expect(shell.presenter.previewChange == step, "the pinch previews one zoom step")
        #expect(try Script.drawn(shell).preview == ready.preview(step))
        #expect(Script.sent(shell) == sentBefore, "nothing is sent while the fingers are down")
        #expect(try T.digest(shell) == digest)
        let last: (Vec2, Vec2) = list[list.count - 1]
        Script.touch(shell, id: 1, .ended, at: last.0, time: &time)
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "exactly one zoom.step")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(try T.core(shell).play == expected.play, "the kernel's verdict of the zoom")
        #expect(shell.presenter.previewChange == nil, "the first lift drops the preview")
        Script.touch(shell, id: 2, .ended, at: last.1, time: &time)
        #expect(shell.presenter.gestureState == .idle)
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "the second lift sends nothing")
        #expect(shell.presenter.orbit == .authored, "a pinch is the instrument's zoom, not the camera's")
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// 4. A tap on a zoom dial segment sends the `zoom.step` actions from the current setting to that segment.
    @Test func aDialTapStepsTheZoomToTheSegment() async throws {
        var found: (number: Int, segment: Int, steps: [Action])? = nil
        for number in Script.candidateLevels where found == nil {
            guard let core: Core = try Script.bare(number, []), core.play.stage == .playing else { continue }
            let snapshot: Snapshot = core.snapshot(time: 0, reduceMotion: true)
            let current: Int = Script.zoomIndex(snapshot)
            for segment in core.play.level.zooms.indices where found == nil && segment != current {
                let steps: [Action] = Script.zooms(segment - current)
                guard steps.count <= core.play.actionsLeft, try Script.bare(number, steps) != nil,
                      Script.dialPoint(segment, snapshot, orbit: .authored) != nil else { continue }
                found = (number, segment, steps)
            }
        }
        let target: (number: Int, segment: Int, steps: [Action]) = try #require(found, "a dial segment that picks")
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: target.number)
        let ready: Core = try T.core(shell)
        let snapshot: Snapshot = try Script.drawn(shell)
        let point: Vec2 = try #require(Script.dialPoint(target.segment, snapshot, orbit: .authored))
        let expected: Core = try #require(try Script.bare(target.number, target.steps))
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.tap(shell, id: 1, at: point, time: &time)
        let after: Core = try T.core(shell)
        #expect(after.play == expected.play, "the kernel's verdict of the zoom steps")
        #expect(after.play.pose.zoom == ready.play.level.zooms[target.segment], "the zoom of the segment")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + target.steps.count, "one action per step")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(after.play.records.count == ready.play.records.count + target.steps.count)
        #expect(shell.presenter.gestureState == .idle)
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// 5. A tap on the lock pip sends exactly one `checkpoint.lock`; a tap on the unlock pip one `checkpoint.unlock`.
    @Test func pipTapsLockAndUnlock() async throws {
        let number: Int = Script.candidateLevels[0]
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: number)
        let ready: Core = try T.core(shell)
        try #require(ready.play.locks.isEmpty && !ready.play.level.checkpoints.isEmpty)
        let lockPoint: Vec2 = try #require(Script.pipPoint(0, try Script.drawn(shell), orbit: .authored),
                                           "the first pip picks")
        let locked: Core = try #require(try Script.bare(number, [.lock]), "the kernel accepts the lock")
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.tap(shell, id: 1, at: lockPoint, time: &time)
        #expect(try T.core(shell).play == locked.play, "the kernel's verdict of checkpoint.lock")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "exactly one checkpoint.lock")
        #expect(try T.core(shell).play.actionsLeft == ready.play.actionsLeft, "a lock spends nothing")
        try T.draw(session)
        let drawn: Snapshot = try Script.drawn(shell)
        #expect(Controller.unlockTarget(drawn) == 0, "the first pip is now the unlock target")
        let unlockPoint: Vec2 = try #require(Script.pipPoint(0, drawn, orbit: .authored))
        time += Script.gesturePause
        Script.tap(shell, id: 2, at: unlockPoint, time: &time)
        let after: Core = try T.core(shell)
        #expect(after.play.locks.isEmpty, "the lock is removed")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 2, "exactly one checkpoint.unlock")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(after.play.records.count == ready.play.records.count + 2)
        #expect(shell.presenter.inspected == nil, "a lock or unlock pip tap does not inspect while playing")
        #expect(shell.presenter.refusalLog.isEmpty)
    }

    /// 6. A tap on a star inspects it and a second tap clears it; nothing is sent.
    @Test func aStarTapInspects() async throws {
        let number: Int = Script.candidateLevels[0]
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: number)
        let snapshot: Snapshot = try Script.drawn(shell)
        var found: (index: Int, point: Vec2)? = nil
        for index in snapshot.level.stars.indices where found == nil {
            if let point = Script.starPoint(index, snapshot, orbit: .authored) { found = (index, point) }
        }
        let star: (index: Int, point: Vec2) = try #require(found, "a star that picks")
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.tap(shell, id: 1, at: star.point, time: &time)
        let target: Inspection = .star(star.index)
        #expect(shell.presenter.inspected == target, "a star tap inspects the star")
        try T.draw(session)
        let drawn: Snapshot = try Script.drawn(shell)
        #expect(drawn.inspected == target, "the drawn snapshot outlines the star")
        let words: String = try #require(shell.presenter.mirror.inspectedLabel)
        #expect(words == target.words(in: drawn), "the kernel's star description")
        #expect(shell.presenter.describe(try T.core(shell)).contains("Inspected " + words))
        time += Script.gesturePause
        Script.tap(shell, id: 2, at: star.point, time: &time)
        #expect(shell.presenter.inspected == nil, "a second tap clears the inspection")
        try T.draw(session)
        #expect(try Script.drawn(shell).inspected == nil)
        #expect(Script.sent(shell) == sentBefore, "inspecting sends nothing")
        #expect(try T.digest(shell) == digest)
    }

    /// 7. A press on the lock pip previews the lock and nothing is sent; the release over the pip sends one lock.
    @Test func aPressPreviewsTheLockAndTheReleaseSendsIt() async throws {
        let number: Int = Script.candidateLevels[0]
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: number)
        let ready: Core = try T.core(shell)
        let snapshot: Snapshot = try Script.drawn(shell)
        let point: Vec2 = try #require(Script.pipPoint(0, snapshot, orbit: .authored), "the lock pip picks")
        let held: Vec2 = Vec2(point.x + 1, point.y)
        try #require(Script.pick(held, snapshot, orbit: .authored) == .pip(0), "the held point is on the pip")
        let locked: Core = try #require(try Script.bare(number, [.lock]))
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.touch(shell, id: 1, .began, at: point, time: &time)
        #expect(shell.presenter.gestureState == .pipPress, "the touch reached the controller")
        #expect(shell.presenter.previewChange == nil, "nothing is previewed before the press is held")
        time += Script.pressHold
        Script.touch(shell, id: 1, .moved, at: held, time: &time)
        #expect(shell.presenter.previewChange == [.lock], "the press previews the lock")
        #expect(Script.sent(shell) == sentBefore, "nothing is sent before the release")
        #expect(try T.digest(shell) == digest, "a preview never changes the digest")
        let wanted: StarlightSurveyorsPreview = ready.preview([.lock])
        #expect(try Script.drawn(shell).preview == wanted, "the ghost is the kernel's preview")
        #expect(shell.presenter.mirror.previewLabel == Mirror.previewText(wanted, level: ready.play.level))
        #expect(shell.presenter.describe(try T.core(shell)).contains("Preview: "))
        try T.draw(session)
        #expect(shell.presenter.fallbackReason == nil)

        Script.touch(shell, id: 1, .ended, at: held, time: &time)
        #expect(try T.core(shell).play == locked.play, "the kernel's verdict")
        #expect(Script.sent(shell).accepted == sentBefore.accepted + 1, "exactly one checkpoint.lock")
        #expect(Script.sent(shell).rejected == sentBefore.rejected)
        #expect(shell.presenter.previewChange == nil, "the release drops the preview")
        #expect(shell.presenter.mirror.previewLabel == nil)
        #expect(shell.presenter.gestureState == .idle)
        try T.draw(session)
        #expect(try Script.drawn(shell).preview == nil, "the next frame draws no ghost")
    }

    /// 8. Two fingers orbit the drawn camera without changing the digest; a double tap on empty space resets it.
    @Test func twoFingersOrbitAndADoubleTapResets() async throws {
        let number: Int = Script.candidateLevels[0]
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: number)
        let before: Core = try T.core(shell)
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        #expect(shell.presenter.orbit == .authored)
        let a: Vec2 = Vec2(Script.viewWidth * 0.3, Script.viewHeight * 0.5)
        let b: Vec2 = Vec2(Script.viewWidth * 0.7, Script.viewHeight * 0.5)
        var time: Double = Script.start

        Script.orbit(shell, ids: 1, 2, from: a, b, by: Vec2(100, 0), time: &time)
        let orbit: ViewOrbit = shell.presenter.orbit
        #expect(orbit != .authored, "two fingers orbit the camera")
        #expect(orbit == orbit.clamped(), "the orbit stays within its bounds")
        // 100 points across a 1,200-point view: a twelfth of 90°.
        #expect(abs(orbit.yaw - Double.pi / 24) < 1e-9 && orbit.pitch == 0)
        #expect(shell.presenter.gestureState == .idle, "every finger lifted")
        #expect(shell.presenter.mirror.orbited)
        #expect(Script.sent(shell) == sentBefore, "an orbit sends nothing")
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

    /// 9. On a won level a ring drag sends nothing and says the play is over; a ring tap still inspects the gimbal.
    @Test func aFinishedPlaySendsNothing() async throws {
        let number: Int = Script.candidateLevels[0]
        let setUp: [Action] = try T.committedPlan(number)
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: number, setUp: setUp)
        try #require(try T.core(shell).play.stage == .won)
        let won: Core = try T.core(shell)
        let axis: Axis = try #require(won.play.level.turnable.last)
        let snapshot: Snapshot = try Script.drawn(shell)
        let start: Vec2 = try #require(Script.ringPoint(axis, snapshot, orbit: .authored), "the ring picks")
        let p: Vec2 = try #require(Script.centre(orbit: .authored))
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start

        Script.path(shell, id: 1, along: Script.sweepPath(from: start, about: p, n: 2), time: &time)
        #expect(shell.presenter.mirror.message == Controller.finishedReason, "a drag outside playing says why")
        #expect(shell.presenter.describe(try T.core(shell)).contains(Controller.finishedReason))
        #expect(shell.presenter.previewChange == nil, "nothing is previewed outside playing")
        #expect(shell.presenter.mirror.grabbed == nil, "no ring is grabbed outside playing")
        time += Script.gesturePause
        Script.tap(shell, id: 2, at: start, time: &time)
        #expect(shell.presenter.inspected == .gimbal(axis), "a tap outside playing inspects")
        #expect(Script.sent(shell) == sentBefore, "nothing is sent outside playing")
        #expect(try T.digest(shell) == digest)
        #expect(try T.core(shell).play == won.play)
        #expect(shell.presenter.refusalLog.isEmpty, "a stage reason is not a refusal")
    }

    /// 10. The panel's Inspect buttons outline and describe their targets and send nothing.
    @Test func inspectButtonsInspectTheirTargets() async throws {
        let number: Int = Script.candidateLevels[0]
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: number)
        let ready: Core = try T.core(shell)
        let level: StarlightSurveyorsLevel = ready.play.level
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        let presenter: Presenter = shell.presenter

        var targets: [Inspection] = []
        let star: Inspection = try #require(Presenter.nextStar(after: presenter.inspected, count: level.stars.count))
        #expect(star == .star(0), "the first star without a star inspected")
        targets.append(star)
        let secondStar: Inspection? = Presenter.nextStar(after: star, count: level.stars.count)
        #expect(secondStar == .star(level.stars.count > 1 ? 1 : 0), "the next star")
        let lens: Inspection = try #require(Presenter.nextLens(after: star, count: level.lenses.count))
        #expect(lens == .lens(0))
        targets.append(lens)
        targets.append(.gimbal(.x))
        targets.append(.gimbal(.y))
        targets.append(.gimbal(.z))
        let checkpoint: Inspection = try #require(Presenter.nextCheckpoint(after: nil,
                                                                           count: level.checkpoints.count,
                                                                           locked: ready.play.locks.count))
        #expect(checkpoint == .checkpoint(0), "the next checkpoint to lock")
        targets.append(checkpoint)
        for target in targets {
            presenter.inspect(target)
            #expect(presenter.inspected == target, "\(target)")
            try T.draw(session)
            let drawn: Snapshot = try Script.drawn(shell)
            #expect(drawn.inspected == target, "the drawn snapshot outlines \(target)")
            #expect(presenter.mirror.inspectedLabel == target.words(in: drawn), "\(target) in the kernel's words")
        }
        #expect(Script.sent(shell) == sentBefore, "inspecting sends nothing")
        #expect(try T.digest(shell) == digest, "an inspection never changes the digest")
        let names: [String] = ["inspect-next-star", "inspect-next-lens", "inspect-gimbal-x", "inspect-gimbal-y",
                               "inspect-gimbal-z", "inspect-checkpoint", "inspect-none", "reset-view", "preview",
                               "inspect-detail", "turn-x-minus", "zoom-plus", "lock", "unlock", "commit", "next-level"]
        for name in names {
            #expect(StarlightSurveyorsControls.identifierNames.contains(name), "\(name)")
        }
        let unique: Set<String> = Set(StarlightSurveyorsControls.identifierNames)
        #expect(unique.count == StarlightSurveyorsControls.identifierNames.count, "every identifier is used once")
    }

    /// 11. "Inspect: none" clears an inspection made by a tap and sends nothing.
    @Test func inspectNoneClearsTheInspection() async throws {
        let number: Int = Script.candidateLevels[0]
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: number)
        let snapshot: Snapshot = try Script.drawn(shell)
        let point: Vec2 = try #require(Script.ringPoint(.z, snapshot, orbit: .authored, reach: 30), "ring z picks")
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        var time: Double = Script.start
        Script.tap(shell, id: 1, at: point, time: &time)
        try #require(shell.presenter.inspected == .gimbal(.z), "a ring tap inspects the gimbal")
        #expect(shell.presenter.mirror.inspectedLabel != nil)

        shell.presenter.inspect(nil)
        #expect(shell.presenter.inspected == nil, "Inspect: none clears the inspection")
        #expect(shell.presenter.mirror.inspectedLabel == nil)
        try T.draw(session)
        #expect(try Script.drawn(shell).inspected == nil, "the outline is gone")
        #expect(!shell.presenter.describe(try T.core(shell)).contains("Inspected "))
        #expect(Script.sent(shell) == sentBefore, "Inspect: none sends nothing")
        #expect(try T.digest(shell) == digest)
    }

    /// 12. "Reset view" returns an orbited camera to the authored view and sends nothing.
    @Test func resetViewRestoresTheAuthoredCamera() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Script.open(session, number: Script.candidateLevels[0])
        let digest: String = try T.digest(shell)
        let sentBefore: Script.Sent = Script.sent(shell)
        let a: Vec2 = Vec2(Script.viewWidth * 0.3, Script.viewHeight * 0.5)
        let b: Vec2 = Vec2(Script.viewWidth * 0.7, Script.viewHeight * 0.5)
        var time: Double = Script.start
        Script.orbit(shell, ids: 1, 2, from: a, b, by: Vec2(0, 80), time: &time)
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
}
#endif
