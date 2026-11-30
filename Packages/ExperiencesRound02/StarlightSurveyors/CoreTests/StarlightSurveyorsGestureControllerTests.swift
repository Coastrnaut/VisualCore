// StarlightSurveyorsGestureControllerTests — feature 544 (R02-G25-04) T-R02G2504-004 (FR-R02G2504-001 … 005, 008 …
// 010, 012, 015; SC-R02G2504-001, 002, 006, 007; clarifications Q2–Q4; research R7 … R13, R15, R19, R21). The gesture
// controller driven by scripted pointer sequences: 500 taps, presses, drags and pinches drawn from seed 2_544 over
// certified levels of every difficulty band (two and three turnable gimbals), orbits within bounds including the four
// corners and aspects 0.4 … 2.5, compared with an independent computation of the actions and inspected targets (the
// sweep restated as an exact angle walk around P, the pinch and orbit restated from the finger positions, the accepted
// steps from a copy of the experience core); the named state-machine paths; every refusal path through gestures
// (stage, axis, range, zoom, budget); second and third fingers, cancels, net-zero sweeps and pinches and every stage
// outside playing sending nothing; a send refused after an accepted preview dropping the remaining steps; no preview or
// grabbed ring left after the fingers lift; undo of an n-step drag one record at a time; the digest unchanged by the
// controller's presentation actions. Touch points come from the drawn geometry (ring centre circles, pip and dial
// centres, star marks, lens compass points) through the orbit camera and are confirmed with the picker's contract
// (`StarlightSurveyorsPicker.pick`), so the tests hold for any picker satisfying it. Host-run (`swift test`); explicit
// types, plain loops (CI type-check rule); no wall-clock assertion. Modelled on `CrystalQuarryGestureControllerTests`
// (feature 534).
import Foundation
@testable import StarlightSurveyorsCore
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCoreMath
import VisualCoreScenes

/// The id of the experience.
private let gestureCoreID: ExperienceID = ExperienceID(rawValue: StarlightSurveyorsExperienceCore.experienceID)!

/// The digest of `core` as the engine writes it.
private func gestureDigest(of core: StarlightSurveyorsExperienceCore) throws -> String {
    var builder: DigestBuilder = DigestBuilder(domain: gestureCoreID.rawValue)
    try core.writeDigest(into: &builder)
    return builder.finish().hex
}

/// A deterministic SplitMix64 generator for the seeded cases.
struct SurveyorsGestureRandom {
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

    /// A number in 0 ..< 1.
    mutating func unit() -> Double { Double(next() >> 11) / 9_007_199_254_740_992.0 }

    /// A number in `low` ..< `high`.
    mutating func within(_ low: Double, _ high: Double) -> Double { low + (high - low) * unit() }
}

/// A scripted pointer sequence against one controller, applying the presentation actions as the presenter does.
struct SurveyorsGestureScript {
    /// The controller under test.
    var controller: StarlightSurveyorsGestureController = StarlightSurveyorsGestureController()
    /// The current event timestamp in seconds.
    var time: Double = 100
    /// The drawn snapshot passed with every event.
    var snapshot: StarlightSurveyorsSceneSnapshot
    /// The view size in points.
    var viewSize: Vec2
    /// The orbit passed with every event.
    var orbit: StarlightSurveyorsViewOrbit
    /// Whether the presenter shows a preview.
    var previewShown: Bool = false
    /// The presenter's grabbed ring.
    var grabbed: StarlightSurveyorsAxis? = nil

    /// A script for `snapshot` in a view of `viewSize` at `orbit`.
    init(snapshot: StarlightSurveyorsSceneSnapshot, viewSize: Vec2, orbit: StarlightSurveyorsViewOrbit) {
        self.snapshot = snapshot
        self.viewSize = viewSize
        self.orbit = orbit
    }

    /// Sends one event of pointer `id` in `phase` at `point`, `dt` seconds after the previous one.
    mutating func event(_ id: Int, _ phase: PointerPhase, _ point: Vec2,
                        dt: Double = 0.02) -> [StarlightSurveyorsGestureAction] {
        time += dt
        let e: PointerEvent = PointerEvent(id: id, phase: phase, location: point, timestamp: time)
        let actions: [StarlightSurveyorsGestureAction] = controller.handle(e, viewSize: viewSize, snapshot: snapshot,
                                                                           orbit: orbit)
        for action in actions {
            switch action {
            case .orbit(let turned): orbit = turned
            case .resetView: orbit = .authored
            case .preview: previewShown = true
            case .clearPreview: previewShown = false
            case .grab(let axis): grabbed = axis
            default: break
            }
        }
        return actions
    }

    /// A tap at `point` held `held` seconds.
    mutating func tap(_ point: Vec2, held: Double = 0.1) -> [StarlightSurveyorsGestureAction] {
        let down: [StarlightSurveyorsGestureAction] = event(1, .began, point, dt: 0.6)
        return down + event(1, .ended, point, dt: held)
    }

    /// A press at `point`: down, a 1-point move 0.6 s later (the press is decided), released at `release` (default
    /// the press point) 0.05 s after that.
    mutating func press(_ point: Vec2, release: Vec2? = nil) -> [StarlightSurveyorsGestureAction] {
        var actions: [StarlightSurveyorsGestureAction] = event(1, .began, point, dt: 0.6)
        actions += event(1, .moved, Vec2(point.x + 1, point.y), dt: 0.6)
        actions += event(1, .ended, release ?? point, dt: 0.05)
        return actions
    }

    /// Pointer 1 down at the first point, moved through the others, lifted at the last.
    mutating func path(_ points: [Vec2]) -> [StarlightSurveyorsGestureAction] {
        var actions: [StarlightSurveyorsGestureAction] = event(1, .began, points[0], dt: 0.6)
        for index in 1..<points.count { actions += event(1, .moved, points[index]) }
        actions += event(1, .ended, points[points.count - 1])
        return actions
    }

    /// Two fingers down at `a` and `b`, then moved alternately through `moves` (finger 1, finger 2 per entry), then
    /// finger 1 and finger 2 lifted at their last points.
    mutating func twoFingers(_ a: Vec2, _ b: Vec2, moves: [(Vec2, Vec2)]) -> [StarlightSurveyorsGestureAction] {
        var actions: [StarlightSurveyorsGestureAction] = event(1, .began, a, dt: 0.6)
        actions += event(2, .began, b)
        var last: (Vec2, Vec2) = (a, b)
        for move in moves {
            actions += event(1, .moved, move.0)
            actions += event(2, .moved, move.1)
            last = move
        }
        actions += event(1, .ended, last.0)
        actions += event(2, .ended, last.1)
        return actions
    }
}

/// One seeded setting: a core, its drawn snapshot (stage possibly replaced), a view and an orbit.
struct SurveyorsGestureSetting {
    /// The core the snapshot comes from (always playing).
    let core: StarlightSurveyorsExperienceCore
    /// The drawn snapshot.
    let snapshot: StarlightSurveyorsSceneSnapshot
    /// The view size.
    let viewSize: Vec2
    /// The orbit.
    let orbit: StarlightSurveyorsViewOrbit

    /// Whether the snapshot is playing.
    var playing: Bool { snapshot.stage == .playing }
}

@Suite struct StarlightSurveyorsGestureControllerTests {
    typealias Controller = StarlightSurveyorsGestureController
    typealias Action = StarlightSurveyorsGestureAction
    typealias Core = StarlightSurveyorsExperienceCore
    typealias Snapshot = StarlightSurveyorsSceneSnapshot
    typealias Orbit = StarlightSurveyorsViewOrbit
    typealias Pick = StarlightSurveyorsPickTarget
    typealias Axis = StarlightSurveyorsAxis
    typealias Kernel = StarlightSurveyorsAction
    typealias G = StarlightSurveyorsSceneGeometry
    typealias Script = SurveyorsGestureScript
    typealias Setting = SurveyorsGestureSetting
    typealias Random = SurveyorsGestureRandom

    /// The seed of every seeded test of this feature.
    static let seed: UInt64 = 2_544
    /// A phone-sized portrait view.
    static let phone: Vec2 = Vec2(390, 844)
    /// Certified levels of every difficulty band (1 … 5), with two and three turnable gimbals and 1 … 3 checkpoints.
    static let numbers: [Int] = [1, 2, 12, 21, 22, 41, 61, 81]
    /// The 15° detent in degrees.
    static let detentDegrees: Double = 15
    /// The stages other than playing.
    static let otherStages: [StarlightSurveyorsStage] = [.loading, .tutorial, .paused, .won, .failed, .result]

    /// The openings of ``numbers``, opened once per process.
    static let openings: [Core] = {
        var cores: [Core] = []
        for number in StarlightSurveyorsGestureControllerTests.numbers {
            if let core = try? Core.opening(number: number) { cores.append(core) }
        }
        return cores
    }()

    // MARK: Helpers

    /// `core` after `control` with `values`, which must be accepted.
    static func accepted(_ core: Core, _ control: String, _ values: [Double] = []) -> Core {
        var next: Core = core
        let result: ActionResult = next.apply(ExperienceAction(control: control, values: values, step: 0))
        #expect(result.isAccepted, "\(control) \(values): \(result.code)")
        return next
    }

    /// The adapter control and values of a kernel action, restated (no commit).
    static func control(_ action: Kernel) -> (String, [Double]) {
        switch action {
        case .turn(let axis, let step): return ("gimbal.turn", [Double(axis.rawValue), Double(step.rawValue)])
        case .zoom(let step): return ("zoom.step", [Double(step.rawValue)])
        case .lock: return ("checkpoint.lock", [])
        case .unlock: return ("checkpoint.unlock", [])
        case .commit: return ("alignment.commit", [])
        }
    }

    /// The expected `.send` of a kernel action.
    static func sendOf(_ action: Kernel) -> Action {
        let c: (String, [Double]) = control(action)
        return .send(c.0, c.1)
    }

    /// The drawn snapshot of `core` at `orbit`.
    static func snapshot(_ core: Core, orbit: Orbit = .authored) -> Snapshot {
        core.snapshot(time: 0, reduceMotion: true).orbiting(orbit)
    }

    /// `core`'s snapshot with its stage replaced by `stage` (an unchecked presentation variant).
    static func staged(_ core: Core, _ stage: StarlightSurveyorsStage, orbit: Orbit = .authored) -> Snapshot {
        let play: StarlightSurveyorsPlay = core.play
        return Snapshot(level: play.level, stage: stage, pose: play.pose, locks: play.locks, report: play.report,
                        failure: play.failure ?? play.report.failure, actionsLeft: play.actionsLeft,
                        crystalFraction: 0, levelNumber: core.levelNumber, time: 0).orbiting(orbit)
    }

    /// `actions` as single steps of `n` (sign) of the given kind.
    static func turns(_ axis: Axis, _ n: Int) -> [Kernel] {
        var list: [Kernel] = []
        for _ in 0..<abs(n) { list.append(.turn(axis, n > 0 ? .up : .down)) }
        return list
    }

    /// |`n`| single zooms.
    static func zooms(_ n: Int) -> [Kernel] {
        var list: [Kernel] = []
        for _ in 0..<abs(n) { list.append(.zoom(n > 0 ? .up : .down)) }
        return list
    }

    /// The independent expectation of sending `actions` one at a time to `core`: the sends the core accepts in order
    /// and, after the first refusal, its explanation (the refusal from the kernel's own preview).
    static func expectedSends(_ actions: [Kernel], core: Core) -> (sends: [Action], explain: [Action]) {
        var copy: Core = core
        var sends: [Action] = []
        var refusedAt: Int? = nil
        for index in actions.indices {
            let c: (String, [Double]) = control(actions[index])
            let result: ActionResult = copy.apply(ExperienceAction(control: c.0, values: c.1, step: 0))
            if !result.isAccepted {
                refusedAt = index
                break
            }
            sends.append(sendOf(actions[index]))
        }
        guard let at = refusedAt else { return (sends, []) }
        let preview: StarlightSurveyorsPreview = StarlightSurveyorsPreview.of(actions, play: core.play)
        #expect(preview.accepted == at)
        guard let refusal = preview.refusal else { return (sends, []) }
        return (sends, [.explain(Controller.refusalReason(refusal, action: actions[at]))])
    }

    /// `world` in view points of a `viewSize` view at `orbit`.
    static func viewPoint(_ world: SIMD3<Double>, viewSize: Vec2, orbit: Orbit) -> Vec2? {
        let camera: StarlightSurveyorsViewCamera = orbit.camera(aspect: viewSize.x / viewSize.y)
        guard let p = G.project(world, camera: camera) else { return nil }
        return Vec2(p.x * viewSize.x, p.y * viewSize.y)
    }

    /// The picker's target at `point`.
    static func pick(_ point: Vec2, _ setting: Setting) -> Pick {
        StarlightSurveyorsPicker.pick(point, viewSize: setting.viewSize, snapshot: setting.snapshot,
                                      orbit: setting.orbit)
    }

    /// Whether `p` lies inside the view.
    static func inside(_ p: Vec2, _ size: Vec2) -> Bool { p.x > 2 && p.y > 2 && p.x < size.x - 2 && p.y < size.y - 2 }

    /// The first of `worlds` whose view point is inside the view and picks `want`.
    static func point(of worlds: [SIMD3<Double>], picking want: Pick, _ setting: Setting) -> Vec2? {
        for world in worlds {
            guard let p = viewPoint(world, viewSize: setting.viewSize, orbit: setting.orbit),
                  inside(p, setting.viewSize) else { continue }
            if pick(p, setting) == want { return p }
        }
        return nil
    }

    /// P: O = (0, 0, 1.0) in view points.
    static func centre(_ setting: Setting) -> Vec2? {
        viewPoint(G.centre, viewSize: setting.viewSize, orbit: setting.orbit)
    }

    /// The ring index of an axis: z outer 0, y middle 1, x inner 2.
    static func ring(_ axis: Axis) -> Int {
        switch axis {
        case .z: return 0
        case .y: return 1
        case .x: return 2
        }
    }

    /// A point on ring `axis`'s centre circle at least `reach` points from P that picks that ring, scanning 48 angles
    /// from `offset`.
    static func ringPoint(_ axis: Axis, _ setting: Setting, offset: Int = 0, reach: Double = 80) -> Vec2? {
        guard let p = centre(setting) else { return nil }
        let r: Int = ring(axis)
        let m: [[Double]] = G.ringRotation(r, pose: setting.snapshot.pose)
        for j in 0..<48 {
            let a: Double = Double((j + offset) % 48) * 2 * Double.pi / 48 + 0.03
            let local: SIMD3<Double> = SIMD3(G.ringRadii[r] * cos(a), G.ringRadii[r] * sin(a), 0)
            guard let q = viewPoint(G.ringPoint(m, local), viewSize: setting.viewSize, orbit: setting.orbit),
                  inside(q, setting.viewSize), (q - p).length >= reach else { continue }
            if pick(q, setting) == .ring(axis) { return q }
        }
        return nil
    }

    /// A point of dial segment `segment`.
    static func dialPoint(_ segment: Int, _ setting: Setting) -> Vec2? {
        point(of: [G.zoomCentre(segment, setting.snapshot)], picking: .dial(segment), setting)
    }

    /// A point of pip `index`.
    static func pipPoint(_ index: Int, _ setting: Setting) -> Vec2? {
        point(of: [G.pip(index, setting.snapshot)], picking: .pip(index), setting)
    }

    /// A point of one of star `index`'s marks and the mark picked.
    static func starPoint(_ index: Int, _ setting: Setting) -> Vec2? {
        var worlds: [SIMD3<Double>] = []
        for pair in setting.snapshot.drawnPairs where pair.star == index && pair.insideViewport {
            if let u = pair.u, let v = pair.v { worlds.append(G.platePoint(u: u, v: v)) }
        }
        if let p = setting.snapshot.skyPosition(star: index) { worlds.append(G.platePoint(u: p.u, v: p.v)) }
        worlds.append(G.anchor(setting.snapshot.level.stars[index]))
        for world in worlds {
            guard let p = viewPoint(world, viewSize: setting.viewSize, orbit: setting.orbit),
                  inside(p, setting.viewSize) else { continue }
            if case .star(let picked, _) = pick(p, setting), picked == index { return p }
        }
        return nil
    }

    /// A point of lens `index`'s ring (16 around it).
    static func lensPoint(_ index: Int, _ setting: Setting) -> Vec2? {
        let lens: StarlightSurveyorsLens = setting.snapshot.level.lenses[index]
        let c: SIMD3<Double> = G.lensCentre(lens)
        let r: Double = G.lensRadius(lens)
        var worlds: [SIMD3<Double>] = []
        for k in 0..<16 {
            let a: Double = Double(k) * Double.pi / 8
            worlds.append(SIMD3(c.x + r * cos(a), c.y, c.z + r * sin(a)))
        }
        return point(of: worlds, picking: .lens(index), setting)
    }

    /// A point of empty space near the view's corners and edges.
    static func emptyPoint(_ setting: Setting) -> Vec2? {
        let w: Double = setting.viewSize.x
        let h: Double = setting.viewSize.y
        let fractions: [(Double, Double)] = [(0.04, 0.04), (0.96, 0.04), (0.04, 0.5), (0.96, 0.5), (0.5, 0.03),
                                             (0.04, 0.96), (0.96, 0.96), (0.5, 0.97)]
        for f in fractions {
            let p: Vec2 = Vec2(w * f.0, h * f.1)
            if pick(p, setting) == .empty { return p }
        }
        return nil
    }

    /// Whether two action lists are equal, orbits compared within 1e-12 radians (the restated orbit arithmetic may
    /// round differently).
    static func same(_ a: [Action], _ b: [Action]) -> Bool {
        guard a.count == b.count else { return false }
        for index in a.indices {
            if case .orbit(let x) = a[index], case .orbit(let y) = b[index] {
                if abs(x.yaw - y.yaw) > 1e-12 || abs(x.pitch - y.pitch) > 1e-12 { return false }
            } else if a[index] != b[index] {
                return false
            }
        }
        return true
    }

    /// `inspected` toggled against the snapshot's inspection.
    static func inspect(_ target: StarlightSurveyorsInspection, _ snapshot: Snapshot) -> Action {
        .inspect(snapshot.inspected == target ? nil : target)
    }

    /// The zoom in words, restated: "2.5×".
    static func zoomWords(_ quarters: Int) -> String {
        let parts: [String] = ["", ".25", ".5", ".75"]
        return "\(quarters / 4)\(parts[quarters % 4])×"
    }

    /// The position of the snapshot's zoom in its level's list (0 when unlisted).
    static func zoomIndex(_ snapshot: Snapshot) -> Int { snapshot.level.zooms.firstIndex(of: snapshot.pose.zoom) ?? 0 }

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

    /// A ring sweep from `start` about `p`: `n` + ½ detents (sign of `n`) in `m` moves on the circle through `start`;
    /// `m` is a prime above 2|n| + 1, so no intermediate angle falls on a detent.
    static func sweepPath(from start: Vec2, about p: Vec2, n: Int) -> (points: [Vec2], m: Int) {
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
        return (points, m)
    }

    /// The independent expectation of a ring sweep of `n` + ½ detents from `start` (its path `points`, `m` moves) on
    /// ring `axis` in `setting`.
    static func expectedSweep(_ axis: Axis, n: Int, points: [Vec2], m: Int, _ setting: Setting) -> [Action] {
        var k0: Int? = nil
        var travel: Double = 0
        for k in 1...m {
            travel = max(travel, (points[k] - points[0]).length)
            if travel >= Controller.dragDistance && k0 == nil { k0 = k }
        }
        guard let first = k0 else { return [] }
        guard setting.playing else { return [.explain(Controller.stageReason(setting.snapshot.stage))] }
        var actions: [Action] = [.grab(axis)]
        var shown: Int = 0
        let halves: Int = 2 * abs(n) + 1
        let sign: Int = n >= 0 ? 1 : -1
        for k in first...m {
            // φ_k / 15° = (2|n| + 1)·k / (2m), exact in integers.
            let steps: Int = sign * ((halves * k) / (2 * m))
            if steps != shown {
                shown = steps
                actions.append(steps == 0 ? .clearPreview : .preview(turns(axis, steps)))
            }
        }
        let expected: (sends: [Action], explain: [Action]) = expectedSends(turns(axis, n), core: setting.core)
        actions += expected.sends
        if shown != 0 { actions.append(.clearPreview) }
        actions.append(.grab(nil))
        return actions + expected.explain
    }

    /// The finger positions of a symmetric pinch about `c` from distance `d0` to `d0`·`ratio` in `m` moves.
    static func pinchMoves(_ c: Vec2, d0: Double, ratio: Double, m: Int) -> [(Vec2, Vec2)] {
        var moves: [(Vec2, Vec2)] = []
        for k in 1...m {
            let d: Double = d0 * (1 + (ratio - 1) * Double(k) / Double(m))
            moves.append((Vec2(c.x - d / 2, c.y), Vec2(c.x + d / 2, c.y)))
        }
        return moves
    }

    /// The independent expectation of a two-finger gesture from `a`, `b` through `moves` (alternate events),
    /// restating the arbitration (start distance ≥ 10, mean travel 16, band 0.8 … 1.25), the pinch steps
    /// trunc(ln ratio / ln 1.25), the orbit rates and the sends on the first lift.
    static func expectedTwoFingers(_ a: Vec2, _ b: Vec2, moves: [(Vec2, Vec2)], _ setting: Setting)
        -> [Action] {
        var actions: [Action] = []
        let d0: Double = (a - b).length
        var p1: Vec2 = a
        var p2: Vec2 = b
        var decision: Int = 0   // 0 undecided, 1 pinch, 2 orbit
        var shown: Int = 0
        var orbit: Orbit = setting.orbit
        var events: [(Int, Vec2)] = []
        for move in moves {
            events.append((1, move.0))
            events.append((2, move.1))
        }
        for e in events {
            if e.0 == 1 { p1 = e.1 } else { p2 = e.1 }
            let travel: Double = ((p1 - a).length + (p2 - b).length) / 2
            let d: Double = (p1 - p2).length
            if decision == 0 {
                if d0 < 10 || travel >= 16 {
                    decision = 2
                } else if d / d0 < 0.8 || d / d0 > 1.25 {
                    decision = 1
                    if !setting.playing { actions.append(.explain(Controller.stageReason(setting.snapshot.stage))) }
                }
            }
            if decision == 1 && setting.playing {
                let raw: Double = log(d / d0) / log(1.25)
                let steps: Int = Int(raw.rounded(.towardZero))
                if steps != shown {
                    actions.append(steps == 0 ? .clearPreview : .preview(zooms(steps)))
                    shown = steps
                }
            }
            if decision == 2 {
                let dx: Double = ((p1.x - a.x) + (p2.x - b.x)) / 2
                let dy: Double = ((p1.y - a.y) + (p2.y - b.y)) / 2
                let turned: Orbit = Orbit(yaw: setting.orbit.yaw + dx / setting.viewSize.x * Double.pi / 2,
                                          pitch: setting.orbit.pitch - dy / setting.viewSize.y * Double.pi / 3)
                    .clamped()
                if turned != orbit {
                    actions.append(.orbit(turned))
                    orbit = turned
                }
            }
        }
        if decision == 1 && setting.playing {
            let expected: (sends: [Action], explain: [Action]) = expectedSends(zooms(shown), core: setting.core)
            actions += expected.sends
            if shown != 0 { actions.append(.clearPreview) }
            actions += expected.explain
        }
        return actions
    }

    /// A seeded setting: a level, 0 … 3 random accepted actions, a stage (playing 85 %), an inspection (30 %), an
    /// orbit (authored, a corner or random within bounds) and an aspect 0.4 … 2.5.
    static func setting(_ random: inout Random, allowStages: Bool = true) -> Setting {
        var core: Core = openings[random.below(openings.count)]
        let extra: Int = random.below(4)
        for _ in 0..<extra {
            let level: StarlightSurveyorsLevel = core.play.level
            var candidates: [Kernel] = [.zoom(.up), .zoom(.down), .lock, .lock, .unlock]
            for axis in level.turnable {
                candidates.append(.turn(axis, .up))
                candidates.append(.turn(axis, .down))
            }
            let c: (String, [Double]) = control(candidates[random.below(candidates.count)])
            var next: Core = core
            if next.apply(ExperienceAction(control: c.0, values: c.1, step: 0)).isAccepted { core = next }
        }
        let orbit: Orbit
        switch random.below(4) {
        case 0: orbit = .authored
        case 1: orbit = Orbit.corners[random.below(4)]
        default:
            orbit = Orbit(yaw: random.within(Orbit.yawRange.lowerBound, Orbit.yawRange.upperBound),
                          pitch: random.within(Orbit.pitchRange.lowerBound, Orbit.pitchRange.upperBound))
        }
        let height: Double = random.within(700, 900)
        let viewSize: Vec2 = Vec2((height * random.within(0.4, 2.5)).rounded(), height.rounded())
        var drawn: Snapshot = snapshot(core, orbit: orbit)
        if allowStages && random.below(100) < 15 {
            drawn = staged(core, otherStages[random.below(otherStages.count)], orbit: orbit)
        }
        if random.below(100) < 30 {
            let level: StarlightSurveyorsLevel = core.play.level
            let targets: [StarlightSurveyorsInspection] = [.star(random.below(level.stars.count)),
                                                           .lens(random.below(level.lenses.count)),
                                                           .gimbal(Axis.allCases[random.below(3)]),
                                                           .checkpoint(random.below(level.checkpoints.count))]
            drawn = drawn.inspecting(targets[random.below(targets.count)])
        }
        return Setting(core: core, snapshot: drawn, viewSize: viewSize, orbit: orbit)
    }

    /// One seeded case of kind `kind` in `setting`: the actions produced and the independent expectation, or nil when
    /// no touch point for the drawn target picks it (the case is redrawn). The script must end with no preview and no
    /// grabbed ring.
    static func run(kind: Int, _ setting: Setting,
                    _ random: inout Random) -> (got: [Action], want: [Action], script: Script)? {
        var script: Script = Script(snapshot: setting.snapshot, viewSize: setting.viewSize,
                                    orbit: setting.orbit)
        let snapshot: Snapshot = setting.snapshot
        let level: StarlightSurveyorsLevel = snapshot.level
        let playing: Bool = setting.playing
        let stageReason: Action = .explain(Controller.stageReason(snapshot.stage))
        switch kind {
        case 0, 1, 2:   // ring drag of n + ½ detents (any ring, fixed ones included)
            let axis: Axis = Axis.allCases[random.below(3)]
            guard let start = ringPoint(axis, setting, offset: random.below(48)), let p = centre(setting) else {
                return nil
            }
            let magnitude: Int = random.below(10) == 0 ? 13 + random.below(14) : 1 + random.below(8)
            let n: Int = random.below(2) == 0 ? magnitude : -magnitude
            let sweep: (points: [Vec2], m: Int) = sweepPath(from: start, about: p, n: n)
            let got: [Action] = script.path(sweep.points)
            return (got, expectedSweep(axis, n: n, points: sweep.points, m: sweep.m, setting), script)
        case 3:   // ring tap
            let axis: Axis = Axis.allCases[random.below(3)]
            guard let point = ringPoint(axis, setting, offset: random.below(48), reach: 30) else { return nil }
            return (script.tap(point), [inspect(.gimbal(axis), snapshot)], script)
        case 4, 5:   // dial tap or press
            let segment: Int = random.below(level.zooms.count)
            guard let point = dialPoint(segment, setting) else { return nil }
            let steps: Int = segment - zoomIndex(snapshot)
            let already: Action = .explain(Controller.zoomAlreadyReason(snapshot.pose.zoom))
            if kind == 4 {
                let got: [Action] = script.tap(point)
                guard playing else { return (got, [stageReason], script) }
                guard steps != 0 else { return (got, [already], script) }
                let expected: (sends: [Action], explain: [Action]) = expectedSends(zooms(steps), core: setting.core)
                return (got, expected.sends + expected.explain, script)
            }
            let got: [Action] = script.press(point)
            guard playing else { return (got, [stageReason], script) }
            guard steps != 0 else { return (got, [already], script) }
            let expected: (sends: [Action], explain: [Action]) = expectedSends(zooms(steps), core: setting.core)
            return (got, [.preview(zooms(steps))] + expected.sends + [.clearPreview] + expected.explain, script)
        case 6, 7:   // pip tap or press
            let index: Int = random.below(level.checkpoints.count)
            guard let point = pipPoint(index, setting) else { return nil }
            let locked: Int = snapshot.locks.count
            var action: Kernel? = nil
            if index == locked && locked < level.checkpoints.count { action = .lock }
            if index == locked - 1 { action = .unlock }
            if kind == 6 {
                let got: [Action] = script.tap(point)
                guard let kernel = action else { return (got, [inspect(.checkpoint(index), snapshot)], script) }
                guard playing else { return (got, [inspect(.checkpoint(index), snapshot), stageReason], script) }
                return (got, [sendOf(kernel)], script)
            }
            let got: [Action] = script.press(point)
            guard let kernel = action else { return (got, [], script) }
            guard playing else { return (got, [stageReason], script) }
            return (got, [.preview([kernel]), sendOf(kernel), .clearPreview], script)
        case 8:   // star tap
            let index: Int = random.below(level.stars.count)
            guard let point = starPoint(index, setting) else { return nil }
            return (script.tap(point), [inspect(.star(index), snapshot)], script)
        case 9:   // lens tap
            let index: Int = random.below(level.lenses.count)
            guard let point = lensPoint(index, setting) else { return nil }
            return (script.tap(point), [inspect(.lens(index), snapshot)], script)
        case 10, 11:   // pinch of n + ½ steps, spreading or pinching
            let c: Vec2 = Vec2(setting.viewSize.x / 2, setting.viewSize.y / 2)
            let d0: Double = random.within(60, 100)
            let halves: Double = Double(1 + 2 * random.below(3)) / 2
            let ratio: Double = random.below(2) == 0 ? pow(1.25, halves) : pow(1.25, -halves)
            let a: Vec2 = Vec2(c.x - d0 / 2, c.y)
            let b: Vec2 = Vec2(c.x + d0 / 2, c.y)
            let moves: [(Vec2, Vec2)] = pinchMoves(c, d0: d0, ratio: ratio, m: 40)
            return (script.twoFingers(a, b, moves: moves), expectedTwoFingers(a, b, moves: moves, setting), script)
        case 12:   // orbit
            let c: Vec2 = Vec2(setting.viewSize.x / 2, setting.viewSize.y / 2)
            let a: Vec2 = Vec2(c.x - 60, c.y)
            let b: Vec2 = Vec2(c.x + 60, c.y)
            let dx: Double = random.within(-100, 100)
            let dy: Double = random.within(-100, 100)
            var moves: [(Vec2, Vec2)] = []
            for k in 1...12 {
                let t: Double = Double(k) / 12
                moves.append((Vec2(a.x + dx * t, a.y + dy * t), Vec2(b.x + dx * t, b.y + dy * t)))
            }
            return (script.twoFingers(a, b, moves: moves), expectedTwoFingers(a, b, moves: moves, setting), script)
        case 13:   // empty tap
            guard let point = emptyPoint(setting) else { return nil }
            return (script.tap(point), [], script)
        default:   // a drag that does not start on a ring (dial, pip, star, lens or empty space)
            var start: Vec2? = nil
            switch random.below(4) {
            case 0: start = dialPoint(random.below(level.zooms.count), setting)
            case 1: start = pipPoint(random.below(level.checkpoints.count), setting)
            case 2: start = lensPoint(random.below(level.lenses.count), setting)
            default: start = emptyPoint(setting)
            }
            guard let from = start else { return nil }
            let angle: Double = random.within(0, 2 * Double.pi)
            var points: [Vec2] = [from]
            for k in 1...6 {
                points.append(Vec2(from.x + 8 * Double(k) * cos(angle), from.y + 8 * Double(k) * sin(angle)))
            }
            let reason: Action = playing ? .explain(Controller.emptyDragReason) : stageReason
            return (script.path(points), [reason], script)
        }
    }

    // MARK: Constants, words and sends

    @Test func constantsEqualFeature534AndReasonsAreInWords() {
        #expect(Controller.tapDistance == 10 && Controller.dragDistance == 16 && Controller.tapDuration == 0.5)
        #expect(Controller.doubleTapWindow == 0.35 && Controller.doubleTapDistance == 22)
        #expect(Controller.yawPerViewWidth == Double.pi / 2 && Controller.pitchPerViewHeight == Double.pi / 3)
        #expect(Controller.stageReason(.failed) == "The commit failed: undo it or go to the next level")
        #expect(Controller.stageReason(.won) == "The play is over: go to the next level")
        #expect(Controller.stageReason(.result) == Controller.finishedReason)
        for stage in [StarlightSurveyorsStage.loading, .tutorial, .paused] {
            #expect(Controller.stageReason(stage) == "The level is not being played")
        }
        #expect(Controller.emptyDragReason == "Start on a gimbal ring to turn it")
        #expect(Controller.refusalReason(.action("axis"), action: .turn(.x, .up))
            == "Gimbal x is fixed in this level (r02-g25.action)")
        #expect(Controller.refusalReason(.action("range"), action: .turn(.y, .up))
            == "Gimbal y stops at ±85° (r02-g25.action)")
        #expect(Controller.refusalReason(.action("zoom"), action: .zoom(.up))
            == "No higher zoom in this level (r02-g25.action)")
        #expect(Controller.refusalReason(.action("zoom"), action: .zoom(.down))
            == "No lower zoom in this level (r02-g25.action)")
        #expect(Controller.refusalReason(.budget, action: .turn(.z, .down)) == "No actions are left (r02-g25.budget)")
        #expect(Controller.refusalReason(.stage, action: .lock).hasSuffix("(r02-g25.stage)"))
        #expect(Controller.zoomAlreadyReason(10) == "The zoom is already at 2.5×")
        #expect(Controller.zoomAlreadyReason(4) == "The zoom is already at 1×")
    }

    @Test func sendsNameTheAdapterControlsAndStepsAreSingle() throws {
        #expect(Controller.send(.turn(.x, .up)) == .send("gimbal.turn", [0, 1]))
        #expect(Controller.send(.turn(.z, .down)) == .send("gimbal.turn", [2, -1]))
        #expect(Controller.send(.zoom(.up)) == .send("zoom.step", [1]))
        #expect(Controller.send(.lock) == .send("checkpoint.lock", []))
        #expect(Controller.send(.unlock) == .send("checkpoint.unlock", []))
        #expect(Controller.send(.commit) == nil)
        #expect(Controller.turnActions(.y, steps: -3) == Self.turns(.y, -3))
        #expect(Controller.turnActions(.y, steps: 0).isEmpty && Controller.zoomActions(steps: 0).isEmpty)
        #expect(Controller.zoomActions(steps: 2) == [.zoom(.up), .zoom(.up)])
        let core: Core = try #require(Self.openings.first)
        let axis: Axis = core.play.level.turnable[0]
        guard case .send(let name, let values)? = Controller.send(.turn(axis, .up)) else {
            Issue.record("no send")
            return
        }
        _ = Self.accepted(core, name, values)
        // Lock and unlock targets follow the locks.
        let s0: Snapshot = Self.snapshot(core)
        #expect(Controller.lockTarget(s0) == 0 && Controller.unlockTarget(s0) == nil)
        let s1: Snapshot = Self.snapshot(Self.accepted(core, "checkpoint.lock"))
        #expect(Controller.unlockTarget(s1) == 0)
        #expect(Controller.lockTarget(s1) == (core.play.level.checkpoints.count > 1 ? 1 : nil))
    }

    @Test func acceptedStepsAgreeWithTheKernelsPreview() {
        var random: Random = Random(state: Self.seed &+ 7)
        for _ in 0..<200 {
            let setting: Setting = Self.setting(&random, allowStages: false)
            let kind: Int = random.below(3)
            var actions: [Kernel] = []
            let n: Int = random.below(30) - 15
            switch kind {
            case 0: actions = Self.turns(Axis.allCases[random.below(3)], n)
            case 1: actions = Self.zooms(n / 3)
            default: actions = random.below(2) == 0 ? [.lock] : [.unlock]
            }
            let got: (accepted: Int, refusal: StarlightSurveyorsError?) =
                Controller.acceptedSteps(actions, snapshot: setting.snapshot)
            let want: StarlightSurveyorsPreview = setting.core.preview(actions)
            #expect(got.accepted == want.accepted && got.refusal == want.refusal, "\(actions)")
        }
    }

    // MARK: Seeded gestures

    @Test func fiveHundredSeededGesturesMatchAnIndependentComputation() {
        #expect(Self.openings.count == Self.numbers.count)
        var random: Random = Random(state: Self.seed)
        var produced: Int = 0
        var attempts: Int = 0
        var kinds: [Int] = Array(repeating: 0, count: 15)
        var corners: Int = 0
        while produced < 500 && attempts < 5_000 {
            attempts += 1
            let setting: Setting = Self.setting(&random)
            let kind: Int = random.below(15)
            guard let result = Self.run(kind: kind, setting, &random) else { continue }
            produced += 1
            kinds[kind] += 1
            if Orbit.corners.contains(setting.orbit) { corners += 1 }
            #expect(Self.same(result.got, result.want),
                    "case \(produced) kind \(kind) level \(setting.core.levelNumber)")
            // No preview and no grabbed ring are left after the fingers lift; the controller is idle again.
            #expect(!result.script.previewShown && result.script.grabbed == nil, "case \(produced) kind \(kind)")
            #expect(result.script.controller.state == .idle, "case \(produced) kind \(kind)")
            // No kernel action and no preview outside playing.
            if !setting.playing {
                for action in result.got {
                    if case .send = action { Issue.record("send outside playing, case \(produced)") }
                    if case .preview = action { Issue.record("preview outside playing, case \(produced)") }
                }
            }
        }
        #expect(produced == 500)
        for kind in 0..<15 { #expect(kinds[kind] >= 10, "kind \(kind): \(kinds[kind])") }
        #expect(corners >= 40)
    }

    // MARK: Named paths

    @Test func aRingDragGrabsPreviewsAndSendsOneStepPerDetent() throws {
        let core: Core = try #require(Self.openings.first)
        let setting: Setting = Setting(core: core, snapshot: Self.snapshot(core), viewSize: Self.phone,
                                       orbit: .authored)
        let axis: Axis = core.play.level.turnable.last ?? .z
        let start: Vec2 = try #require(Self.ringPoint(axis, setting))
        let p: Vec2 = try #require(Self.centre(setting))
        let sweep: (points: [Vec2], m: Int) = Self.sweepPath(from: start, about: p, n: 3)
        var script: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        #expect(script.controller.state == .idle)
        _ = script.event(1, .began, sweep.points[0], dt: 0.6)
        #expect(script.controller.state == .ringPress && script.controller.grabbed == nil)
        var seen: [Action] = []
        for k in 1...sweep.m {
            seen += script.event(1, .moved, sweep.points[k])
            if script.controller.state == .turning {
                #expect(script.controller.grabbed == axis)
                #expect(script.controller.steps == Int(script.controller.sweptAngle * 180 / Double.pi / 15))
            }
        }
        #expect(script.controller.state == .turning && script.controller.steps == 3)
        #expect(abs(script.controller.sweptAngle - 52.5 * Double.pi / 180) < 1e-9)
        #expect(seen.first == .grab(axis) && seen.last == .preview(Self.turns(axis, 3)))
        let released: [Action] = script.event(1, .ended, sweep.points[sweep.m])
        let three: [Action] = [Self.sendOf(.turn(axis, .up)), Self.sendOf(.turn(axis, .up)),
                               Self.sendOf(.turn(axis, .up))]
        #expect(released == three + [.clearPreview, .grab(nil)])
        #expect(script.controller.state == .idle && script.controller.grabbed == nil && script.controller.steps == 0)
        // Clockwise is −1 per detent.
        let back: (points: [Vec2], m: Int) = Self.sweepPath(from: start, about: p, n: -2)
        var other: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        let got: [Action] = other.path(back.points)
        #expect(got.suffix(4) == [Self.sendOf(.turn(axis, .down)), Self.sendOf(.turn(axis, .down)), .clearPreview,
                                  .grab(nil)])
    }

    @Test func undoTakesBackAnNStepDragOneRecordAtATime() throws {
        let core: Core = try #require(Self.openings.first)
        let setting: Setting = Setting(core: core, snapshot: Self.snapshot(core), viewSize: Self.phone,
                                       orbit: .authored)
        let axis: Axis = core.play.level.turnable.last ?? .z
        let start: Vec2 = try #require(Self.ringPoint(axis, setting))
        let p: Vec2 = try #require(Self.centre(setting))
        let sweep: (points: [Vec2], m: Int) = Self.sweepPath(from: start, about: p, n: 4)
        var script: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        let actions: [Action] = script.path(sweep.points)
        var played: Core = core
        var poses: [StarlightSurveyorsPose] = [core.play.pose]
        for action in actions {
            guard case .send(let name, let values) = action else { continue }
            played = Self.accepted(played, name, values)
            poses.append(played.play.pose)
        }
        #expect(played.play.records.count == core.play.records.count + 4)
        #expect(played.play.actionsSpent == core.play.actionsSpent + 4)
        for index in stride(from: 3, through: 0, by: -1) {
            played = Self.accepted(played, "play.undo")
            #expect(played.play.pose == poses[index])
        }
        #expect(try gestureDigest(of: played) == gestureDigest(of: core))
    }

    @Test func everyRefusalPathThroughGesturesIsNamed() throws {
        // Axis: level 1 turns x and z only; dragging the middle ring (y) sends nothing and names the fixed gimbal.
        let first: Core = try #require(Self.openings.first)
        #expect(!first.play.level.turnable.contains(.y))
        let s1: Setting = Setting(core: first, snapshot: Self.snapshot(first), viewSize: Self.phone,
                                  orbit: .authored)
        let yStart: Vec2 = try #require(Self.ringPoint(.y, s1))
        let p: Vec2 = try #require(Self.centre(s1))
        var axisScript: Script = Script(snapshot: s1.snapshot, viewSize: Self.phone, orbit: .authored)
        let axisGot: [Action] = axisScript.path(Self.sweepPath(from: yStart, about: p, n: 2).points)
        let fixed: Action = .explain("Gimbal y is fixed in this level (r02-g25.action)")
        #expect(axisGot.suffix(3) == [.clearPreview, .grab(nil), fixed])
        for action in axisGot { if case .send = action { Issue.record("axis refusal sent") } }
        // Budget: a sweep of more detents than actions left sends the actions left and names the budget.
        let left: Int = first.play.actionsLeft
        let zStart: Vec2 = try #require(Self.ringPoint(.z, s1))
        var budgetScript: Script = Script(snapshot: s1.snapshot, viewSize: Self.phone, orbit: .authored)
        let budgetGot: [Action] = budgetScript.path(Self.sweepPath(from: zStart, about: p, n: left + 1).points)
        var sends: Int = 0
        for action in budgetGot { if case .send = action { sends += 1 } }
        #expect(sends == left && budgetGot.last == .explain("No actions are left (r02-g25.budget)"))
        // Range: level 81 turned to y = +17, one more y detent is refused.
        let index81: Int = try #require(Self.numbers.firstIndex(of: 81))
        var high: Core = Self.openings[index81]
        while high.play.pose.y < 17 { high = Self.accepted(high, "gimbal.turn", [1, 1]) }
        let s81: Setting = Setting(core: high, snapshot: Self.snapshot(high), viewSize: Self.phone,
                                   orbit: .authored)
        let y81: Vec2 = try #require(Self.ringPoint(.y, s81))
        let p81: Vec2 = try #require(Self.centre(s81))
        var rangeScript: Script = Script(snapshot: s81.snapshot, viewSize: Self.phone, orbit: .authored)
        let rangeGot: [Action] = rangeScript.path(Self.sweepPath(from: y81, about: p81, n: 1).points)
        #expect(rangeGot.last == .explain("Gimbal y stops at ±85° (r02-g25.action)"))
        for action in rangeGot { if case .send = action { Issue.record("range refusal sent") } }
        // Zoom: a pinch one step past the top of the list sends up to the top and names the zoom.
        let top: Int = first.play.level.zooms.count - 1 - Self.zoomIndex(s1.snapshot)
        let c: Vec2 = Vec2(Self.phone.x / 2, Self.phone.y / 2)
        let ratio: Double = pow(1.25, Double(top + 1) + 0.5)
        let a: Vec2 = Vec2(c.x - 40, c.y)
        let b: Vec2 = Vec2(c.x + 40, c.y)
        var zoomScript: Script = Script(snapshot: s1.snapshot, viewSize: Self.phone, orbit: .authored)
        let zoomGot: [Action] = zoomScript.twoFingers(a, b, moves: Self.pinchMoves(c, d0: 80, ratio: ratio, m: 60))
        var zoomSends: Int = 0
        for action in zoomGot { if case .send = action { zoomSends += 1 } }
        #expect(zoomSends == top && zoomGot.last == .explain("No higher zoom in this level (r02-g25.action)"))
        // Stage: the same sweep in failed, won and paused sends nothing and says why.
        let reasons: [(StarlightSurveyorsStage, String)] = [(.failed, Controller.failedReason),
                                                            (.won, Controller.finishedReason),
                                                            (.paused, Controller.notRunningReason)]
        for entry in reasons {
            var staged: Script = Script(snapshot: Self.staged(first, entry.0), viewSize: Self.phone,
                                        orbit: .authored)
            let got: [Action] = staged.path(Self.sweepPath(from: zStart, about: p, n: 2).points)
            #expect(got == [.explain(entry.1)], "\(entry.0)")
        }
        // The kernel's lock and unlock refusals are not reachable from pips: with none locked no pip unlocks.
        #expect(Controller.unlockTarget(s1.snapshot) == nil)
    }

    @Test func aSendRefusedAfterAnAcceptedPreviewDropsTheRemainingSteps() throws {
        let core: Core = try #require(Self.openings.first)
        let axis: Axis = core.play.level.turnable.last ?? .z
        let other: Axis = core.play.level.turnable[0]
        let setting: Setting = Setting(core: core, snapshot: Self.snapshot(core), viewSize: Self.phone,
                                       orbit: .authored)
        let start: Vec2 = try #require(Self.ringPoint(axis, setting))
        let p: Vec2 = try #require(Self.centre(setting))
        // Spend all but two actions meanwhile: the preview of 4 steps was accepted on the touch-down snapshot.
        var spent: Core = core
        while spent.play.actionsLeft > 2 {
            spent = Self.accepted(spent, "gimbal.turn", [Double(other.rawValue), 1])
        }
        let sweep: (points: [Vec2], m: Int) = Self.sweepPath(from: start, about: p, n: 4)
        var script: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        var got: [Action] = script.event(1, .began, sweep.points[0], dt: 0.6)
        for k in 1...sweep.m { got += script.event(1, .moved, sweep.points[k]) }
        #expect(got.last == .preview(Self.turns(axis, 4)))
        #expect(core.preview(Self.turns(axis, 4)).refusal == nil)
        script.snapshot = Self.snapshot(spent)
        let released: [Action] = script.event(1, .ended, sweep.points[sweep.m])
        let two: [Action] = [Self.sendOf(.turn(axis, .up)), Self.sendOf(.turn(axis, .up))]
        #expect(released == two + [.clearPreview, .grab(nil), .explain("No actions are left (r02-g25.budget)")])
        // As the presenter does: sends one at a time, the first refused send drops the rest.
        var engine: Core = spent
        var applied: Int = 0
        let planned: [Action] = two + [Self.sendOf(.turn(axis, .up))]
        for action in planned {
            guard case .send(let name, let values) = action else { continue }
            let result: ActionResult = engine.apply(ExperienceAction(control: name, values: values, step: 0))
            guard result.isAccepted else {
                #expect(result.code.hasSuffix("r02-g25.budget"))
                break
            }
            applied += 1
        }
        #expect(applied == 2 && engine.play.actionsLeft == 0)
    }

    @Test func pipTapsLockAndUnlockAndPressesPreviewThem() throws {
        let index: Int = try #require(Self.numbers.firstIndex(of: 2))
        let core: Core = Self.openings[index]
        #expect(core.play.level.checkpoints.count == 2)
        let setting: Setting = Setting(core: core, snapshot: Self.snapshot(core), viewSize: Self.phone,
                                       orbit: .authored)
        let pip0: Vec2 = try #require(Self.pipPoint(0, setting))
        let pip1: Vec2 = try #require(Self.pipPoint(1, setting))
        var tap: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        #expect(tap.tap(pip0) == [.send("checkpoint.lock", [])])
        #expect(tap.tap(pip1) == [.inspect(.checkpoint(1))])
        let locked: Core = Self.accepted(core, "checkpoint.lock")
        var after: Script = Script(snapshot: Self.snapshot(locked), viewSize: Self.phone,
                                   orbit: .authored)
        #expect(after.tap(pip0) == [.send("checkpoint.unlock", [])])
        #expect(after.tap(pip1) == [.send("checkpoint.lock", [])])
        #expect(after.press(pip1) == [.preview([.lock]), .send("checkpoint.lock", []), .clearPreview])
        #expect(after.press(pip0) == [.preview([.unlock]), .send("checkpoint.unlock", []), .clearPreview])
        #expect(after.controller.state == .idle)
        // A press released elsewhere sends nothing and clears its preview.
        let away: Vec2 = Vec2(pip0.x, pip0.y - 200)
        // (The release point counts as a last move: 16 points or more of travel also says why.)
        let elsewhere: [Action] = after.press(pip0, release: away)
        #expect(elsewhere == [.preview([.unlock]), .clearPreview, .explain(Controller.emptyDragReason)])
        // A press that slides 16 points: the preview clears, and the drag says why.
        var slide: Script = Script(snapshot: Self.snapshot(locked), viewSize: Self.phone,
                                   orbit: .authored)
        var got: [Action] = slide.event(1, .began, pip1, dt: 0.6)
        got += slide.event(1, .moved, Vec2(pip1.x + 1, pip1.y), dt: 0.6)
        got += slide.event(1, .moved, Vec2(pip1.x + 20, pip1.y))
        got += slide.event(1, .ended, Vec2(pip1.x + 20, pip1.y))
        #expect(got == [.preview([.lock]), .clearPreview, .explain(Controller.emptyDragReason)])
        // A tap that moves 10 … 16 points sends nothing.
        var nudge: Script = Script(snapshot: Self.snapshot(locked), viewSize: Self.phone,
                                   orbit: .authored)
        var nudged: [Action] = nudge.event(1, .began, pip1, dt: 0.6)
        nudged += nudge.event(1, .moved, Vec2(pip1.x + 12, pip1.y))
        nudged += nudge.event(1, .ended, pip1)
        #expect(nudged.isEmpty)
        // Outside playing a tap on the lock pip inspects that checkpoint and says why.
        var stopped: Script = Script(snapshot: Self.staged(core, .won), viewSize: Self.phone,
                                     orbit: .authored)
        #expect(stopped.tap(pip0) == [.inspect(.checkpoint(0)), .explain(Controller.finishedReason)])
    }

    @Test func dialTapsAndPressesStepTheZoom() throws {
        let index: Int = try #require(Self.numbers.firstIndex(of: 81))
        let core: Core = Self.openings[index]
        let setting: Setting = Setting(core: core, snapshot: Self.snapshot(core), viewSize: Self.phone,
                                       orbit: .authored)
        let current: Int = Self.zoomIndex(setting.snapshot)
        let count: Int = core.play.level.zooms.count
        for segment in 0..<count {
            let point: Vec2 = try #require(Self.dialPoint(segment, setting))
            var script: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone,
                                        orbit: .authored)
            let steps: Int = segment - current
            if steps == 0 {
                let words: String = "The zoom is already at " + Self.zoomWords(core.play.pose.zoom)
                #expect(script.tap(point) == [.explain(words)])
                #expect(script.press(point) == [.explain(words)])
                continue
            }
            var want: [Action] = []
            for action in Self.zooms(steps) { want.append(Self.sendOf(action)) }
            #expect(script.tap(point) == want, "segment \(segment)")
            #expect(script.press(point) == [.preview(Self.zooms(steps))] + want + [.clearPreview])
        }
        // Outside playing a dial tap says why.
        let point: Vec2 = try #require(Self.dialPoint(0, setting))
        var paused: Script = Script(snapshot: Self.staged(core, .paused), viewSize: Self.phone,
                                    orbit: .authored)
        #expect(paused.tap(point) == [.explain(Controller.notRunningReason)])
    }

    @Test func tapsInspectAndASecondTapClearsWhilePressesOnlyShow() throws {
        let core: Core = try #require(Self.openings.first)
        let setting: Setting = Setting(core: core, snapshot: Self.snapshot(core), viewSize: Self.phone,
                                       orbit: .authored)
        let ringTap: Vec2 = try #require(Self.ringPoint(.z, setting, reach: 30))
        var script: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        #expect(script.tap(ringTap) == [.inspect(.gimbal(.z))])
        #expect(script.press(ringTap).isEmpty)
        // A lens ring of the first level (in order) whose ring is not covered by a star mark.
        var lensFound: (Setting, Int, Vec2)? = nil
        for opening in Self.openings where lensFound == nil {
            let candidate: Setting = Setting(core: opening, snapshot: Self.snapshot(opening), viewSize: Self.phone,
                                             orbit: .authored)
            for index in opening.play.level.lenses.indices where lensFound == nil {
                if let point = Self.lensPoint(index, candidate) { lensFound = (candidate, index, point) }
            }
        }
        let lens: (Setting, Int, Vec2) = try #require(lensFound)
        var lensScript: Script = Script(snapshot: lens.0.snapshot, viewSize: Self.phone, orbit: .authored)
        #expect(lensScript.tap(lens.2) == [.inspect(.lens(lens.1))])
        lensScript.snapshot = lens.0.snapshot.inspecting(.lens(lens.1))
        #expect(lensScript.tap(lens.2) == [.inspect(nil)])
        #expect(lensScript.press(lens.2).isEmpty)
        // A single empty tap keeps the inspection; inspection works in every stage.
        let empty: Vec2 = try #require(Self.emptyPoint(setting))
        #expect(script.tap(empty).isEmpty)
        for stage in Self.otherStages {
            var staged: Script = Script(snapshot: Self.staged(core, stage), viewSize: Self.phone,
                                        orbit: .authored)
            #expect(staged.tap(ringTap) == [.inspect(.gimbal(.z))], "\(stage)")
        }
    }

    @Test func secondAndThirdFingersCancelOrAreIgnored() throws {
        let core: Core = try #require(Self.openings.first)
        let setting: Setting = Setting(core: core, snapshot: Self.snapshot(core), viewSize: Self.phone,
                                       orbit: .authored)
        let axis: Axis = core.play.level.turnable.last ?? .z
        let start: Vec2 = try #require(Self.ringPoint(axis, setting))
        let p: Vec2 = try #require(Self.centre(setting))
        let sweep: (points: [Vec2], m: Int) = Self.sweepPath(from: start, about: p, n: 2)
        var script: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        _ = script.event(1, .began, sweep.points[0], dt: 0.6)
        for k in 1...sweep.m { _ = script.event(1, .moved, sweep.points[k]) }
        #expect(script.previewShown && script.grabbed == axis)
        // A second finger cancels the turn: preview and grab cleared, nothing sent.
        #expect(script.event(2, .began, Vec2(30, 30)) == [.clearPreview, .grab(nil)])
        var rest: [Action] = script.event(1, .moved, sweep.points[1])
        rest += script.event(1, .ended, sweep.points[1])
        rest += script.event(2, .ended, Vec2(30, 30))
        for action in rest { if case .send = action { Issue.record("sent after a second finger") } }
        #expect(script.controller.state == .idle)
        // A third finger during a pinch is ignored: the pinch sends the same steps.
        let c: Vec2 = Vec2(Self.phone.x / 2, Self.phone.y / 2)
        let down: Bool = Self.zoomIndex(setting.snapshot) > 0
        let moves: [(Vec2, Vec2)] = Self.pinchMoves(c, d0: 80, ratio: pow(1.25, down ? -1.5 : 1.5), m: 40)
        var plain: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        let want: [Action] = plain.twoFingers(Vec2(c.x - 40, c.y), Vec2(c.x + 40, c.y), moves: moves)
        var three: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        var got: [Action] = three.event(1, .began, Vec2(c.x - 40, c.y), dt: 0.6)
        got += three.event(2, .began, Vec2(c.x + 40, c.y))
        for index in moves.indices {
            got += three.event(1, .moved, moves[index].0)
            got += three.event(3, index == 0 ? .began : .moved, Vec2(20, 20 + Double(index) * 9))
            got += three.event(2, .moved, moves[index].1)
        }
        got += three.event(3, .ended, Vec2(20, 400))
        got += three.event(1, .ended, moves[moves.count - 1].0)
        got += three.event(2, .ended, moves[moves.count - 1].1)
        #expect(got == want && want.contains(.send("zoom.step", [down ? -1 : 1])))
        #expect(three.controller.state == .idle)
    }

    @Test func cancelsSendNothingAndClearThePreview() throws {
        let core: Core = try #require(Self.openings.first)
        let setting: Setting = Setting(core: core, snapshot: Self.snapshot(core), viewSize: Self.phone,
                                       orbit: .authored)
        let axis: Axis = core.play.level.turnable.last ?? .z
        let start: Vec2 = try #require(Self.ringPoint(axis, setting))
        let p: Vec2 = try #require(Self.centre(setting))
        let sweep: (points: [Vec2], m: Int) = Self.sweepPath(from: start, about: p, n: 2)
        var script: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        _ = script.event(1, .began, sweep.points[0], dt: 0.6)
        for k in 1...sweep.m { _ = script.event(1, .moved, sweep.points[k]) }
        #expect(script.event(1, .cancelled, sweep.points[sweep.m]) == [.clearPreview, .grab(nil)])
        #expect(script.controller.state == .idle)
        // A system cancel mid-gesture sends nothing; the next touch is fresh.
        _ = script.event(1, .began, sweep.points[0], dt: 0.6)
        for k in 1...sweep.m { _ = script.event(1, .moved, sweep.points[k]) }
        script.controller.cancel()
        #expect(script.controller.state == .idle && script.controller.grabbed == nil)
        #expect(script.event(1, .ended, sweep.points[sweep.m]).isEmpty)
        let ringTap: Vec2 = try #require(Self.ringPoint(.z, setting, reach: 30))
        #expect(script.tap(ringTap) == [.inspect(.gimbal(.z))])
        // A cancelled pinch sends nothing.
        let c: Vec2 = Vec2(Self.phone.x / 2, Self.phone.y / 2)
        var pinch: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        _ = pinch.event(1, .began, Vec2(c.x - 40, c.y), dt: 0.6)
        _ = pinch.event(2, .began, Vec2(c.x + 40, c.y))
        for move in Self.pinchMoves(c, d0: 80, ratio: 1.6, m: 30) {
            _ = pinch.event(1, .moved, move.0)
            _ = pinch.event(2, .moved, move.1)
        }
        #expect(pinch.previewShown)
        #expect(pinch.event(1, .cancelled, c) == [.clearPreview])
        #expect(pinch.event(2, .ended, c).isEmpty && pinch.controller.state == .idle)
    }

    @Test func netZeroSweepsAndPinchesSendNothing() throws {
        let core: Core = try #require(Self.openings.first)
        let setting: Setting = Setting(core: core, snapshot: Self.snapshot(core), viewSize: Self.phone,
                                       orbit: .authored)
        let axis: Axis = core.play.level.turnable.last ?? .z
        let start: Vec2 = try #require(Self.ringPoint(axis, setting))
        let p: Vec2 = try #require(Self.centre(setting))
        let out: (points: [Vec2], m: Int) = Self.sweepPath(from: start, about: p, n: 2)
        var points: [Vec2] = out.points
        for k in stride(from: out.m - 1, through: 0, by: -1) { points.append(out.points[k]) }
        var script: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        let got: [Action] = script.path(points)
        for action in got { if case .send = action { Issue.record("net-zero sweep sent") } }
        #expect(got.last == .grab(nil) && !script.previewShown)
        // A pinch out and back in.
        let c: Vec2 = Vec2(Self.phone.x / 2, Self.phone.y / 2)
        var moves: [(Vec2, Vec2)] = Self.pinchMoves(c, d0: 80, ratio: 1.5, m: 30)
        let back: [(Vec2, Vec2)] = Self.pinchMoves(c, d0: 120, ratio: 80.0 / 120.0 * 1.02, m: 30)
        moves += back
        var pinch: Script = Script(snapshot: setting.snapshot, viewSize: Self.phone, orbit: .authored)
        let pinched: [Action] = pinch.twoFingers(Vec2(c.x - 40, c.y), Vec2(c.x + 40, c.y), moves: moves)
        for action in pinched { if case .send = action { Issue.record("net-zero pinch sent") } }
        #expect(pinched.contains(.preview([.zoom(.up)])) && !pinch.previewShown)
    }

    @Test func everyStageOutsidePlayingSendsNothing() throws {
        var random: Random = Random(state: Self.seed &+ 1)
        var produced: Int = 0
        var attempts: Int = 0
        while produced < 120 && attempts < 1_200 {
            attempts += 1
            let base: Setting = Self.setting(&random, allowStages: false)
            let stage: StarlightSurveyorsStage = Self.otherStages[produced % Self.otherStages.count]
            let setting: Setting = Setting(core: base.core,
                                           snapshot: Self.staged(base.core, stage, orbit: base.orbit),
                                                         viewSize: base.viewSize, orbit: base.orbit)
            guard let result = Self.run(kind: random.below(15), setting, &random) else { continue }
            produced += 1
            #expect(Self.same(result.got, result.want))
            for action in result.got {
                if case .send = action { Issue.record("send in \(stage)") }
                if case .preview = action { Issue.record("preview in \(stage)") }
                if case .grab = action { Issue.record("grab in \(stage)") }
            }
        }
        #expect(produced == 120)
    }

    @Test func presentationActionsLeaveTheDigestUnchanged() throws {
        var random: Random = Random(state: Self.seed &+ 2)
        var produced: Int = 0
        var attempts: Int = 0
        while produced < 80 && attempts < 800 {
            attempts += 1
            let setting: Setting = Self.setting(&random)
            guard let result = Self.run(kind: random.below(15), setting, &random) else { continue }
            produced += 1
            var core: Core = setting.core
            let before: String = try gestureDigest(of: core)
            for action in result.got {
                switch action {
                case .preview(let actions): core.setPreview(actions)
                case .clearPreview: core.clearPreview()
                case .grab(let axis): core.grab(axis)
                case .inspect(let target): core.inspect(target)
                case .orbit(let orbit): core.setOrbit(orbit)
                case .resetView: core.resetView()
                case .send, .explain: break
                }
                #expect(try gestureDigest(of: core) == before)
            }
            #expect(core == setting.core)
        }
        #expect(produced == 80)
    }

    @Test func orbitTurnsTheCameraInEveryStageAndADoubleTapResetsIt() throws {
        let core: Core = try #require(Self.openings.first)
        let c: Vec2 = Vec2(Self.phone.x / 2, Self.phone.y / 2)
        for stage in [StarlightSurveyorsStage.playing, .won, .paused] {
            let snapshot: Snapshot = stage == .playing ? Self.snapshot(core) : Self.staged(core, stage)
            var script: Script = Script(snapshot: snapshot, viewSize: Self.phone, orbit: .authored)
            var moves: [(Vec2, Vec2)] = []
            for k in 1...10 {
                let dx: Double = 9.75 * Double(k)
                moves.append((Vec2(c.x - 60 + dx, c.y), Vec2(c.x + 60 + dx, c.y)))
            }
            let got: [Action] = script.twoFingers(Vec2(c.x - 60, c.y), Vec2(c.x + 60, c.y), moves: moves)
            // 97.5 points across a 390-point view: a quarter of 90°.
            #expect(abs(script.orbit.yaw - Double.pi / 8) < 1e-9 && script.orbit.pitch == 0, "\(stage)")
            for action in got { if case .send = action { Issue.record("orbit sent") } }
            // Far beyond the bounds the orbit is clamped.
            var far: Script = Script(snapshot: snapshot, viewSize: Self.phone,
                                     orbit: .authored)
            var farMoves: [(Vec2, Vec2)] = []
            for k in 1...150 {
                let d: Double = 6 * Double(k)
                farMoves.append((Vec2(c.x - 60 + d, c.y - d), Vec2(c.x + 60 + d, c.y - d)))
            }
            _ = far.twoFingers(Vec2(c.x - 60, c.y), Vec2(c.x + 60, c.y), moves: farMoves)
            #expect(far.orbit == Orbit(yaw: Orbit.yawLimit, pitch: Orbit.pitchRange.upperBound))
            // Two taps on empty space within 0.35 s and 22 points reset the view.
            let setting: Setting = Setting(core: core, snapshot: snapshot, viewSize: Self.phone,
                                           orbit: script.orbit)
            let empty: Vec2 = try #require(Self.emptyPoint(setting))
            _ = script.event(1, .began, empty, dt: 0.6)
            #expect(script.event(1, .ended, empty, dt: 0.05).isEmpty)
            _ = script.event(1, .began, Vec2(empty.x + 5, empty.y), dt: 0.1)
            #expect(script.event(1, .ended, Vec2(empty.x + 5, empty.y), dt: 0.05) == [.resetView])
            #expect(script.orbit == .authored)
            // Too slow: no reset.
            let authored: Setting = Setting(core: core, snapshot: snapshot,
                                            viewSize: Self.phone, orbit: .authored)
            let still: Vec2 = try #require(Self.emptyPoint(authored))
            #expect(script.tap(still).isEmpty && script.tap(still).isEmpty)
        }
    }

    @Test func unusableInputIsEmptySpace() throws {
        let core: Core = try #require(Self.openings.first)
        let snapshot: Snapshot = Self.snapshot(core)
        let sizes: [Vec2] = [Vec2(Double.nan, 800), Vec2(0, 800), Vec2(390, -1), Vec2(Double.infinity, 800)]
        for size in sizes {
            var script: Script = Script(snapshot: snapshot, viewSize: size, orbit: .authored)
            _ = script.event(1, .began, Vec2(200, 400), dt: 0.6)
            #expect(script.controller.state == .emptyPress)
            let moved: [Action] = script.event(1, .moved, Vec2(240, 400))
            #expect(moved == [.explain(Controller.emptyDragReason)])
            #expect(script.event(1, .ended, Vec2(240, 400)).isEmpty)
        }
        // A non-finite location and an unknown pointer are ignored.
        var script: Script = Script(snapshot: snapshot, viewSize: Self.phone, orbit: .authored)
        #expect(script.event(1, .began, Vec2(Double.nan, 10)).isEmpty && script.controller.state == .idle)
        #expect(script.event(7, .moved, Vec2(10, 10)).isEmpty && script.event(7, .ended, Vec2(10, 10)).isEmpty)
        #expect(script.controller.state == .idle)
    }
}
