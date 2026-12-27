// RippleClockworkInteractionTests — feature R03-G02-06 T-R03G0206-009, 011, 013, 014, 016, 018 and 020 (agent D)
// (FR-R03G0206-001 … 011; SC-R03G0206-001 … 006; spec US1 … US5, Edge Cases and Counterexamples; research D2 … D10;
// data-model.md; contracts/interaction.md). Host tests of the pure Ripple Clockwork input controller, modelled on
// HarmonicHelixInteractionTests. The transcripts are defined in Fixtures/interaction-transcripts.json (schema 1, sorted
// keys): level, kind, gear, signed arc travel in points, sub-steps, finish, presses, camera offsets and the expected
// actions, moves, pending turn, final state fingerprint and R03-G02-02 replay digest. Pointer locations are computed,
// never stored: gear ring samples (A cos θ, A sin θ, V sin θ) ÷ 1,024 about the chain position of the gears before
// it, node and volume centres, path samples and the particle are projected with the controller's camera into the
// fixed viewport, and the first candidate that an independent brute-force ray test names as the wanted part is used.
// A twist moves the finger on a screen circle about the projected gear centre c, so its tangential travel is the
// fixture's arc: the finger turns by sense · arc ÷ ρ radians (ρ = |p − c|, perp(x, y) = (y, −x) is anticlockwise on
// the y-down screen, sense = sign(n · (eye − centre)) with n = normalize(0, −V, A)), in steps of at most 0.1 rad.
// The harness plays the presenter: it applies every returned action to `RippleClockworkPlay` at a tick that starts at
// 1 and grows by 1 per sent action, recompiles the snapshot when the settings change, and reports refusals with
// `rejected(_:action:state:)`. Expected fingerprints come both from the fixture (computed independently) and from
// applying the expected actions to a fresh play.
// Checked: 12 touch transcripts (4 levels × twist forward +2, twist back −1, cancelled twist) give exactly their
// actions, one per gesture and only on release, with the pending turn and preview before it; a 0-step twist, a system
// cancel, ±5,000-point twists (clamped to ±(steps − 1)), a second finger (cancels and pinches), a viewport change
// mid-twist, a ring seen from behind (yaw at its limit, the opposite sense, the rider still moves with the finger),
// an exactly edge-on ring (no ring twist, screen +x travel) and a snapshot of another level; the controller's ring
// twist has the independent centre and sense; Faster and Slower on rc-042 and rc-081 shift by ±1, refuse past either
// end with `lockGear` and "No faster ratio" / "No slower ratio", and do nothing on a dial-only gear; picking of rc-021,
// rc-042 and rc-081 agrees on an 8 × 8 lattice with a brute force (ring and path tubes as capsule chains, volumes as
// capsules, nodes and the particle as spheres, nearest in depth, then the 22-point centre-line fallback) and drags from
// everything but a controllable gear never turn or shift (`PROBE picking <level> <agree>/64`); a point 15 points off
// a ring's centre line selects it; camera transcripts stay within `orbitLimits` at every event and the double tap
// resets exactly; keyboard and accessibility transcripts equal the 16 touch and shift intents in actions and moves;
// the command set and `controls(state:)`; 9 refusals (one per `RejectReason`) with their cue and announcement and an
// unchanged fingerprint; every transcript replayed twice, fed to the replay digest and hashed into
// `PROBE interaction-digest <hex>` (fails while the pin is "RECORD").
// Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
// R03-G08-06 T-R03G0806-007 (research D8, lift M6): projection and the on-screen test are the shared
// `SceneTestGeometry` oracles (byte-equal bodies); the local copies are gone.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import RippleClockworkCore
@testable import RippleClockworkScene

@Suite struct RippleClockworkInteractionTests {
    typealias Compiler = RippleClockworkSceneCompiler
    typealias Level = RippleClockworkLevel
    typealias Snapshot = ClockSceneSnapshot
    typealias Action = RippleClockworkAction
    typealias Output = ClockInteractionOutput

    /// The pinned interaction digest (T-R03G0206-020: the lead pins it after two agreeing host runs).
    static let pinnedInteractionDigest: String = "354cec8a26c1629a4d6a01a942921669d3d3e877cdcc5dac8ed5a781ea34b06b"
    /// The shared picker's minimum touch radius, points.
    static let touchRadius: Double = 22
    /// The levels of the picking lattice.
    static let pickingLevels: [String] = ["rc-021", "rc-042", "rc-081"]
    /// The levels of the transcripts, the camera and the control checks.
    static let transcriptLevels: [String] = ["rc-001", "rc-021", "rc-042", "rc-081"]
    /// Lattice points per axis.
    static let latticeSize: Int = 8
    /// The distance a gesture's start keeps from the viewport edge, points.
    static let edgeMargin: Double = 30
    /// The smallest distance of a twist's start from the projected gear centre, points (above the 22-point radius).
    static let twistClearance: Double = 40
    /// The largest finger turn per moved event of a twist, radians (chord error below 0.2 %).
    static let twistAngleStep: Double = 0.1
    /// The ring samples searched for a twist start.
    static let ringCandidates: Int = 64
    /// The named actions of every gear control after Faster and Slower.
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The shift refusal texts (research D9).
    static let noFasterText: String = "No faster ratio"
    static let noSlowerText: String = "No slower ratio"
    /// The fixture's transcript kinds.
    static let touchKinds: Set<String> = ["twist", "secondFinger", "viewportChange", "behind", "edgeOn", "otherLevel"]
    static let cameraKinds: Set<String> = ["cameraDrag", "pinch", "doubleTapReset"]
    static let allKinds: Set<String> = touchKinds.union(cameraKinds).union(["shift", "surfaceDrag"])

    /// A missing level, fixture or geometric precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: Fixture

    /// The transcript fixture (schema 1).
    struct Fixture: Decodable, Sendable {
        let schema: Int
        let stepTravel: Double
        let viewport: [Double]
        let transcripts: [Spec]
    }

    /// One transcript definition; the fields used depend on `kind`.
    struct Spec: Decodable, Sendable {
        let name: String
        let kind: String
        let level: String
        let tick: Int
        let expect: Expect
        let gear: Int?
        /// Signed arc travel in points: positive asks for +steps (the finger follows the ring's sense).
        let arc: Double?
        /// A second, signed arc travelled after `arc` (the 0-step twist goes forward, then back).
        let returnArc: Double?
        let substeps: Int?
        let finish: String?
        let parity: Bool?
        let presses: [String]?
        let secondOffset: [Double]?
        let pinchScale: Double?
        let startSpan: Double?
        let viewport2: [Double]?
        let otherLevel: String?
        let surface: String?
        let surfaceIndex: Int?
        let deltaPoints: [Double]?
        let cameraDelta: [Double]?
    }

    /// What a transcript must give.
    struct Expect: Decodable, Sendable {
        /// "turn <dial> <by> <tick>", "set <dial> <step> <tick>", "shift <selector> <by> <tick>",
        /// "undo|redo|restart|commit <tick>".
        let actions: [String]
        let moves: Int
        /// The SHA-256 state fingerprint after the transcript (computed independently of the play).
        let fingerprint: String
        /// The R03-G02-02 replay digest of the actions sent (computed independently of the play).
        let replayDigest: String
        /// The pending steps just before the finishing event (0: none).
        let pending: Int?
        let cameraMoved: Bool?
        /// "yawMax", "yawMin", "pitchMax", "pitchMin", "distanceMax", "distanceMin" or "authored".
        let orbitEnd: String?
        /// The reasons of the refused actions, in order (none when absent).
        let refusals: [String]?
    }

    /// The fixture, loaded once per process.
    static let fixture: Result<Fixture, FixtureError> = loadFixture()

    /// Loads Fixtures/interaction-transcripts.json from the test bundle.
    static func loadFixture() -> Result<Fixture, FixtureError> {
        guard let url = Bundle.module.url(forResource: "interaction-transcripts", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            return .failure(.missing("Fixtures/interaction-transcripts.json"))
        }
        do {
            let data: Data = try Data(contentsOf: url)
            return .success(try JSONDecoder().decode(Fixture.self, from: data))
        } catch {
            return .failure(.missing("unreadable fixture: \(error)"))
        }
    }

    // MARK: Catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ClockCurriculum, ClockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ClockCurriculum, ClockCurriculumError> {
        do {
            return .success(try ClockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> ClockCurriculumEntry {
        let curriculum: ClockCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The witness moves of `entry` as actions at ticks 1, 2, …, then a commit at the next tick.
    static func witnessActions(_ entry: ClockCurriculumEntry) -> [Action] {
        var actions: [Action] = []
        var tick: Int = 1
        let dials: Int = entry.level.dials.count
        for move in entry.moves {
            if move.control < dials {
                actions.append(.turn(dial: move.control, by: move.delta, tick: tick))
            } else {
                actions.append(.shift(selector: move.control - dials, by: move.delta, tick: tick))
            }
            tick += 1
        }
        actions.append(.commit(tick: tick))
        return actions
    }

    // MARK: Level controls

    /// The dial on gear `gear`, or nil.
    static func dial(of gear: Int, in level: Level) -> Int? {
        for index in 0..<level.dials.count where level.dials[index].gear == gear { return index }
        return nil
    }

    /// The ratio selector on gear `gear`, or nil.
    static func selector(of gear: Int, in level: Level) -> Int? {
        for index in 0..<level.ratios.count where level.ratios[index].gear == gear { return index }
        return nil
    }

    /// The gears with a dial or a selector, in gear order (the Tab order and the accessibility elements).
    static func controllableGears(_ level: Level) -> [Int] {
        var gears: [Int] = []
        for gear in 0..<level.gears.count {
            if dial(of: gear, in: level) != nil || selector(of: gear, in: level) != nil { gears.append(gear) }
        }
        return gears
    }

    // MARK: Actions as text

    /// The action of a fixture text, or nil.
    static func parseAction(_ text: String) -> Action? {
        let words: [Substring] = text.split(separator: " ")
        guard let head = words.first else { return nil }
        var numbers: [Int] = []
        for word in words.dropFirst() {
            guard let number = Int(word) else { return nil }
            numbers.append(number)
        }
        switch (String(head), numbers.count) {
        case ("turn", 3): return .turn(dial: numbers[0], by: numbers[1], tick: numbers[2])
        case ("set", 3): return .set(dial: numbers[0], step: numbers[1], tick: numbers[2])
        case ("shift", 3): return .shift(selector: numbers[0], by: numbers[1], tick: numbers[2])
        case ("undo", 1): return .undo(tick: numbers[0])
        case ("redo", 1): return .redo(tick: numbers[0])
        case ("restart", 1): return .restart(tick: numbers[0])
        case ("commit", 1): return .commit(tick: numbers[0])
        default: return nil
        }
    }

    /// The fixture text of an action.
    static func describe(_ action: Action) -> String {
        switch action {
        case .turn(let dial, let by, let tick): return "turn \(dial) \(by) \(tick)"
        case .set(let dial, let step, let tick): return "set \(dial) \(step) \(tick)"
        case .shift(let selector, let by, let tick): return "shift \(selector) \(by) \(tick)"
        case .undo(let tick): return "undo \(tick)"
        case .redo(let tick): return "redo \(tick)"
        case .restart(let tick): return "restart \(tick)"
        case .commit(let tick): return "commit \(tick)"
        }
    }

    /// The fixture texts of actions.
    static func describe(_ actions: [Action]) -> [String] {
        var texts: [String] = []
        for action in actions { texts.append(describe(action)) }
        return texts
    }

    /// The parsed expected actions of a spec (unparsable texts are reported).
    static func expectedActions(_ spec: Spec) -> [Action] {
        var actions: [Action] = []
        for text in spec.expect.actions {
            if let action = parseAction(text) { actions.append(action) } else { Issue.record("\(spec.name): \(text)") }
        }
        return actions
    }

    /// The fingerprint and moves after applying `actions` to a fresh play (independent of the controller).
    static func expectedEnd(_ level: Level, _ actions: [Action]) -> (fingerprint: String, moves: Int) {
        var play: RippleClockworkPlay = RippleClockworkPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return (play.state.fingerprint, play.state.movesSpent)
    }

    // MARK: Small helpers

    /// A 2-vector from a fixture pair.
    static func vec(_ values: [Double]) -> Vec2 {
        values.count >= 2 ? Vec2(values[0], values[1]) : Vec2(0, 0)
    }

    /// "(x, y)" with one decimal.
    static func text(_ point: Vec2) -> String {
        String(format: "(%.1f, %.1f)", point.x, point.y)
    }

    /// The sign (−1, 0, +1) of the screen turn from `a` to `b` about the origin (z of the 2-D cross product).
    static func turnSign(_ a: Vec2, _ b: Vec2) -> Double {
        let z: Double = a.x * b.y - a.y * b.x
        return z > 0 ? 1 : (z < 0 ? -1 : 0)
    }

    /// `v` turned by `angle` radians so that a positive angle starts along perp(v) = (v.y, −v.x), anticlockwise on
    /// the y-down screen.
    static func rotate(_ v: Vec2, _ angle: Double) -> Vec2 {
        let c: Double = cos(angle)
        let s: Double = sin(angle)
        return Vec2(v.x * c + v.y * s, -v.x * s + v.y * c)
    }

    /// The cues of an output's feedback.
    static func cues(_ output: Output) -> [RejectCue] {
        var result: [RejectCue] = []
        for item in output.feedback {
            if case .cue(let cue, _) = item { result.append(cue) }
        }
        return result
    }

    /// The gears named by an output's cues.
    static func cueGears(_ output: Output) -> [Int?] {
        var result: [Int?] = []
        for item in output.feedback {
            if case .cue(_, let gear) = item { result.append(gear) }
        }
        return result
    }

    /// The announcements of an output's feedback.
    static func spoken(_ output: Output) -> [String] {
        var result: [String] = []
        for item in output.feedback {
            if case .announce(let text) = item { result.append(text) }
        }
        return result
    }

    /// Whether `pending` matches `steps` on `dial` (0 or nil: nothing pending).
    static func pendingMatches(_ pending: ClockPendingTurn?, dial: Int?, steps: Int?) -> Bool {
        let wanted: Int = steps ?? 0
        guard let pending else { return wanted == 0 }
        if wanted == 0 { return pending.steps == 0 }
        return pending.dial == dial && pending.steps == wanted
    }

    /// `settings` with `steps` added to dial `dial` (mod its steps).
    static func turned(_ settings: ClockSettings, dial: Int, steps: Int, level: Level) -> ClockSettings {
        var result: ClockSettings = settings
        let count: Int = level.dials[dial].steps
        result.dialSteps[dial] = ((result.dialSteps[dial] + steps) % count + count) % count
        return result
    }

    // MARK: Ring geometry (research D3, written independently)

    /// The world centre of gear `gear`'s ring (the chain position of the gears before it at the snapshot's tick) and
    /// its plane normal n = normalize(0, −V, A).
    static func ringFrame(_ level: Level, snapshot: Snapshot, gear: Int) -> (centre: Vec3, normal: Vec3) {
        let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, snapshot.settings)
        let chain: [Vec3] = Compiler.chain(gears, tick: snapshot.tick)
        let item: ClockGear = level.gears[gear]
        return (chain[gear], Vec3(0, -Double(item.lift), Double(item.radius)).normalized)
    }

    /// The ring's sense seen from `camera`: sign(n · (eye − centre)).
    static func sense(normal: Vec3, centre: Vec3, camera: OrbitCamera) -> Double {
        let d: Double = normal.dot(camera.eye - centre)
        return d > 0 ? 1 : (d < 0 ? -1 : 0)
    }

    /// The world point of gear `gear`'s ring centre line at angle `angle` about `centre`.
    static func ringPoint(_ level: Level, gear: Int, centre: Vec3, angle: Double) -> Vec3 {
        let item: ClockGear = level.gears[gear]
        let a: Double = Double(item.radius) / Compiler.gridPerWorld
        let v: Double = Double(item.lift) / Compiler.gridPerWorld
        let s: Double = sin(angle)
        return Vec3(a * cos(angle), a * s, v * s) + centre
    }

    /// The rider of gear `gear` (the next ring's centre or the particle) at `settings` and the snapshot's tick.
    static func rider(_ level: Level, settings: ClockSettings, tick: Int, gear: Int) -> Vec3 {
        let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, settings)
        return Compiler.chain(gears, tick: tick)[gear + 1]
    }

    // MARK: Brute-force depth picking (independent of ScenePicker)

    /// One pickable of the brute force: a chain of capsules (segment i from `starts[i]` to `ends[i]`) or a sphere
    /// (`starts[0]`), with the pick id of research D4.
    struct Shape {
        let id: Int
        let starts: [Vec3]
        let ends: [Vec3]
        let radius: Double
        /// A sphere instead of capsules.
        let sphere: Bool
        /// A candidate of the screen fallback (tubes and capsules).
        let thin: Bool
    }

    /// The pickables of a snapshot in ascending id order: rings 0 …, nodes 100 + i, volumes 200 + i, path 300,
    /// particle 400. The ripple sheet is not pickable.
    struct Geometry {
        let shapes: [Shape]

        init(level: Level, snapshot: Snapshot) {
            let reach: Double = Compiler.reach(level)
            let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, snapshot.settings)
            let chain: [Vec3] = Compiler.chain(gears, tick: snapshot.tick)
            let detail: ClockDetail = ClockDetail.table[snapshot.detailTier]
            var shapes: [Shape] = []
            for gear in 0..<level.gears.count {
                let item: ClockGear = level.gears[gear]
                let a: Double = Double(item.radius) / Compiler.gridPerWorld
                let v: Double = Double(item.lift) / Compiler.gridPerWorld
                let radius: Double = min(Compiler.ringReachFraction * reach, Compiler.ringRadiusFraction * a)
                var points: [Vec3] = []
                for k in 0..<detail.ringSegments {
                    let angle: Double = 2 * Double.pi * Double(k) / Double(detail.ringSegments)
                    let s: Double = sin(angle)
                    points.append(Vec3(a * cos(angle), a * s, v * s) + chain[gear])
                }
                shapes.append(Geometry.closedChain(id: gear, points: points, radius: radius))
            }
            for index in 0..<level.nodes.count {
                let node: ClockNode = level.nodes[index]
                shapes.append(Shape(id: 100 + index, starts: [Compiler.world(node.centre)], ends: [],
                                    radius: Double(node.radius) / Compiler.gridPerWorld, sphere: true, thin: false))
            }
            for index in 0..<level.volumes.count {
                let volume: ClockVolume = level.volumes[index]
                shapes.append(Shape(id: 200 + index, starts: [Compiler.world(volume.a)],
                                    ends: [Compiler.world(volume.b)],
                                    radius: Double(volume.radius) / Compiler.gridPerWorld, sphere: false, thin: true))
            }
            var degenerate: Bool = false
            for part in snapshot.parts where part.kind == .path { degenerate = part.degenerate }
            let cycle: [Vec3] = Compiler.worldCycle(level, settings: snapshot.settings)
            if degenerate || cycle.count < 2 {
                shapes.append(Shape(id: 300, starts: [cycle.first ?? Vec3(0, 0, 0)], ends: [],
                                    radius: Compiler.particleRadius(reach: reach), sphere: true, thin: false))
            } else {
                shapes.append(Geometry.closedChain(id: 300, points: cycle, radius: Compiler.pathRadius(reach: reach)))
            }
            shapes.append(Shape(id: 400, starts: [chain[chain.count - 1]], ends: [],
                                radius: Compiler.particleRadius(reach: reach), sphere: true, thin: false))
            self.shapes = shapes
        }

        /// The capsules over consecutive points of a closed loop (the last joins the first).
        static func closedChain(id: Int, points: [Vec3], radius: Double) -> Shape {
            var starts: [Vec3] = []
            var ends: [Vec3] = []
            for i in 0..<points.count {
                starts.append(points[i])
                ends.append(points[(i + 1) % points.count])
            }
            return Shape(id: id, starts: starts, ends: ends, radius: radius, sphere: false, thin: true)
        }
    }

    /// The brute-force answer: the target and whether it was a surface hit.
    struct BruteHit: Equatable {
        let target: ClockPickTarget
        let geometric: Bool
    }

    /// The entry distance of a ray (unit `d`) into a sphere, or nil.
    static func sphereEntry(_ o: Vec3, _ d: Vec3, _ centre: Vec3, _ r: Double) -> Double? {
        let oc: Vec3 = o - centre
        let b: Double = d.dot(oc)
        let c: Double = oc.dot(oc) - r * r
        let h: Double = b * b - c
        guard h >= 0 else { return nil }
        let t: Double = -b - h.squareRoot()
        return t >= 0 ? t : nil
    }

    /// The entry distance of a ray (unit `d`) into the capsule a–b of radius r: the finite cylinder or an end sphere.
    static func capsuleEntry(_ o: Vec3, _ d: Vec3, _ a: Vec3, _ b: Vec3, _ r: Double) -> Double? {
        var best: Double? = sphereEntry(o, d, a, r)
        if let t = sphereEntry(o, d, b, r), best == nil || t < best! { best = t }
        let ba: Vec3 = b - a
        let oa: Vec3 = o - a
        let baba: Double = ba.dot(ba)
        let bard: Double = ba.dot(d)
        let baoa: Double = ba.dot(oa)
        let k2: Double = baba - bard * bard
        guard baba > 0, k2 > 1e-12 * baba else { return best }
        let k1: Double = baba * d.dot(oa) - baoa * bard
        let k0: Double = baba * oa.dot(oa) - baoa * baoa - r * r * baba
        let h: Double = k1 * k1 - k2 * k0
        guard h >= 0 else { return best }
        let t: Double = (-k1 - h.squareRoot()) / k2
        let y: Double = baoa + t * bard
        if t >= 0, y > 0, y < baba, best == nil || t < best! { best = t }
        return best
    }

    /// The pick target of a pick id (research D4).
    static func target(of id: Int) -> ClockPickTarget {
        if id < 100 { return .gear(id) }
        if id < 200 { return .blocker(.node, id - 100) }
        if id < 300 { return .blocker(.volume, id - 200) }
        if id < 400 { return .blocker(.path, 0) }
        return .blocker(.particle, 0)
    }

    /// The nearer of `best` and (id, t); equal within 1e-9 · max(1, d) keeps `best` (ids come in ascending order).
    static func nearer(_ best: (id: Int, t: Double)?, _ id: Int, _ t: Double) -> (id: Int, t: Double) {
        guard let current = best else { return (id, t) }
        let tolerance: Double = 1e-9 * max(1, max(t, current.t))
        return t < current.t - tolerance ? (id, t) : current
    }

    /// The brute-force pick at `touch`: the nearest surface along the ray among the capsules and spheres; without a
    /// surface hit, the thin shape whose projected centre line passes nearest the touch within 22 points (segments
    /// with an endpoint behind the camera skipped; ties: the lower id); else empty.
    static func bruteForce(_ touch: Vec2, viewport: Vec2, camera: OrbitCamera, geometry: Geometry) -> BruteHit {
        let vp: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
        guard let inverse = vp.inverse,
              let ray = ScreenProjection.ray(through: touch, viewport: viewport, inverseViewProjection: inverse) else {
            return BruteHit(target: .empty, geometric: false)
        }
        let o: Vec3 = ray.origin
        let d: Vec3 = ray.direction.normalized
        var best: (id: Int, t: Double)? = nil
        for shape in geometry.shapes {
            var own: Double? = nil
            if shape.sphere {
                own = sphereEntry(o, d, shape.starts[0], shape.radius)
            } else {
                for i in 0..<shape.starts.count {
                    let t: Double? = capsuleEntry(o, d, shape.starts[i], shape.ends[i], shape.radius)
                    if let t, own == nil || t < own! { own = t }
                }
            }
            if let t = own { best = nearer(best, shape.id, t) }
        }
        if let hit = best { return BruteHit(target: target(of: hit.id), geometric: true) }
        var fallback: (id: Int, screen: Double)? = nil
        for shape in geometry.shapes where shape.thin {
            var own: Double? = nil
            for i in 0..<shape.starts.count {
                guard let pa = ScreenProjection.project(shape.starts[i], viewProjection: vp, viewport: viewport)?.point,
                      let pb = ScreenProjection.project(shape.ends[i], viewProjection: vp, viewport: viewport)?.point
                else { continue }
                let span: Vec2 = pb - pa
                let length2: Double = span.dot(span)
                let u: Double = length2 > 0 ? min(1, max(0, (touch - pa).dot(span) / length2)) : 0
                let distance: Double = (touch - (pa + span * u)).length
                guard distance.isFinite, distance <= touchRadius else { continue }
                if own == nil || distance < own! { own = distance }
            }
            guard let distance = own else { continue }
            if let current = fallback {
                let tolerance: Double = 1e-9 * max(1, max(distance, current.screen))
                if distance < current.screen - tolerance { fallback = (shape.id, distance) }
            } else {
                fallback = (shape.id, distance)
            }
        }
        if let winner = fallback { return BruteHit(target: target(of: winner.id), geometric: false) }
        return BruteHit(target: .empty, geometric: false)
    }

    /// The 8 × 8 lattice of cell centres over the screen rectangle of the projected scene box (inside the viewport).
    static func lattice(_ snapshot: Snapshot, camera: OrbitCamera, viewport: Vec2) -> [Vec2] {
        var low: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var high: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        for part in snapshot.parts {
            for p in part.mesh.positions {
                low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
                high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
            }
        }
        var minX: Double = viewport.x
        var minY: Double = viewport.y
        var maxX: Double = 0
        var maxY: Double = 0
        for corner in 0..<8 {
            let c: Vec3 = Vec3(corner & 1 == 0 ? low.x : high.x, corner & 2 == 0 ? low.y : high.y,
                               corner & 4 == 0 ? low.z : high.z)
            guard let s = SceneTestGeometry.screen(c, camera, viewport) else { continue }
            minX = min(minX, s.x)
            minY = min(minY, s.y)
            maxX = max(maxX, s.x)
            maxY = max(maxY, s.y)
        }
        minX = max(minX, 1)
        minY = max(minY, 1)
        maxX = min(maxX, viewport.x - 1)
        maxY = min(maxY, viewport.y - 1)
        var points: [Vec2] = []
        let n: Double = Double(latticeSize)
        for row in 0..<latticeSize {
            for column in 0..<latticeSize {
                let x: Double = minX + (Double(column) + 0.5) / n * (maxX - minX)
                let y: Double = minY + (Double(row) + 0.5) / n * (maxY - minY)
                points.append(Vec2(x, y))
            }
        }
        return points
    }

    // MARK: Harness

    /// A refusal the play gave and the controller's feedback for it.
    struct Refusal {
        let rejection: ActionRejected
        let action: Action
        let feedback: Output
    }

    /// The snapshot and state of another level, for `Step.foreign`.
    struct Foreign {
        let snapshot: Snapshot
        let state: RippleClockworkState
    }

    /// The presenter's side: the play, the scene cache and the controller; every returned action is applied at the
    /// rig's tick (1, then one more per sent action) and every refusal reported back with `rejected(_:action:state:)`.
    struct Rig {
        let level: Level
        var play: RippleClockworkPlay
        var cache: ClockSceneCache
        var snapshot: Snapshot
        var interaction: RippleClockworkInteraction
        /// The tick of the next action.
        var tick: Int
        /// Every output in order, refusal feedback included.
        var outputs: [Output] = []
        /// Every action sent to the play (accepted or refused).
        var sent: [Action] = []
        /// The refusals and their feedback.
        var refusals: [Refusal] = []
        /// Contract breaches seen (more than one action per call, a retried refusal).
        var problems: [String] = []
        /// The snapshot and state of another level.
        var foreign: Foreign? = nil

        /// A rig at the level's start after `setup` (applied to the play only), with the controller built on the
        /// resulting snapshot at tick 0, tier 0.
        init(level: Level, setup: [Action] = []) throws {
            self.level = level
            var play: RippleClockworkPlay = RippleClockworkPlay(level: level)
            for action in setup {
                if case .failure(let rejection) = play.apply(action) {
                    throw FixtureError.missing("setup \(action) refused: \(rejection.reason)")
                }
            }
            var cache: ClockSceneCache = ClockSceneCache(level: level)
            let snapshot: Snapshot = try cache.snapshot(settings: play.state.settings, tick: 0, tier: 0)
            self.play = play
            self.cache = cache
            self.snapshot = snapshot
            self.interaction = RippleClockworkInteraction(level: level, snapshot: snapshot)
            self.tick = play.state.lastTick + 1
        }

        mutating func pointer(_ event: PointerEvent, viewport: Vec2) throws -> Output {
            let output: Output = interaction.handle(event, viewport: viewport, snapshot: snapshot, state: play.state,
                                                    tick: tick)
            try settle(output)
            return output
        }

        mutating func key(_ command: ClockKeyCommand) throws -> Output {
            let output: Output = interaction.handle(command, state: play.state, tick: tick)
            try settle(output)
            return output
        }

        mutating func focus(_ gear: Int?) throws -> Output {
            let output: Output = interaction.select(gear: gear, state: play.state)
            try settle(output)
            return output
        }

        mutating func perform(_ step: Step) throws -> Output {
            switch step {
            case .pointer(let event, let viewport):
                return try pointer(event, viewport: viewport)
            case .foreign(let event, let viewport):
                guard let foreign else { throw FixtureError.missing("no foreign snapshot") }
                let output: Output = interaction.handle(event, viewport: viewport, snapshot: foreign.snapshot,
                                                        state: foreign.state, tick: tick)
                try settle(output)
                return output
            case .systemCancel:
                let output: Output = interaction.cancel()
                try settle(output)
                return output
            case .focus(let gear):
                return try focus(gear)
            case .key(let command):
                return try key(command)
            }
        }

        /// Sends an action no input produced (a forged or late action) as the presenter would; returns the refusal
        /// feedback, or nil when the play accepted it.
        mutating func forge(_ action: Action) throws -> Output? {
            sent.append(action)
            tick += 1
            return try apply(action)
        }

        /// Records `output` and applies its actions.
        mutating func settle(_ output: Output) throws {
            outputs.append(output)
            if output.actions.count > 1 { problems.append("\(output.actions.count) actions in one output") }
            for action in output.actions {
                sent.append(action)
                tick += 1
                _ = try apply(action)
            }
        }

        /// Applies `action`; changed settings recompile the snapshot, a refusal is reported back.
        private mutating func apply(_ action: Action) throws -> Output? {
            switch play.apply(action) {
            case .success(let state):
                if state.settings != snapshot.settings {
                    snapshot = try cache.snapshot(settings: state.settings, tick: 0, tier: 0)
                }
                return nil
            case .failure(let rejection):
                let feedback: Output = interaction.rejected(rejection, action: action, state: play.state)
                refusals.append(Refusal(rejection: rejection, action: action, feedback: feedback))
                outputs.append(feedback)
                if !feedback.actions.isEmpty { problems.append("refusal of \(action) retried \(feedback.actions)") }
                return feedback
            }
        }
    }

    /// One input of a transcript.
    enum Step {
        case pointer(PointerEvent, Vec2)
        case foreign(PointerEvent, Vec2)
        case systemCancel
        case focus(Int?)
        case key(ClockKeyCommand)
    }

    /// The screen geometry of a twist: the projected centre, the independent sense, the camera at touch-down and the
    /// finger's first and last points.
    struct TwistGeometry {
        let centre: Vec2
        let sense: Double
        let camera: OrbitCamera
        let start: Vec2
        var end: Vec2
    }

    /// A transcript's inputs, its marked step indices and the part its first touch must pick.
    struct Plan {
        var steps: [Step] = []
        var marks: [String: Int] = [:]
        /// The steps allowed to send an action (empty: only the `finish` mark).
        var actionSteps: Set<Int> = []
        var start: Vec2? = nil
        var startTarget: ClockPickTarget? = nil
        /// The camera the start was chosen with (the authored one unless the plan moved it first).
        var startCamera: OrbitCamera? = nil
        var twist: TwistGeometry? = nil
        var foreign: Foreign? = nil
    }

    /// Synthetic event timestamps.
    struct Clock {
        var now: Double = 1
        mutating func next(_ gap: Double) -> Double {
            now += gap
            return now
        }
    }

    /// A pointer event at the next synthetic time.
    static func event(_ id: Int, _ phase: PointerPhase, _ at: Vec2, _ clock: inout Clock,
                      gap: Double = 0.02) -> PointerEvent {
        PointerEvent(id: id, phase: phase, location: at, timestamp: clock.next(gap))
    }

    /// The finger points of a twist from `start` about `centre`: `arcs` travelled one after the other, each turning
    /// the finger by sense · arc ÷ ρ radians in moves of at most `twistAngleStep` (at least `substeps` per arc).
    static func twistPath(start: Vec2, centre: Vec2, sense: Double, arcs: [Double], substeps: Int) -> [Vec2] {
        let offset: Vec2 = start - centre
        let rho: Double = offset.length
        var points: [Vec2] = []
        var angle: Double = 0
        for arc in arcs where arc != 0 {
            let total: Double = sense * arc / rho
            let count: Int = max(substeps, Int((abs(total) / twistAngleStep).rounded(.up)))
            let begin: Double = angle
            for i in 1...count {
                angle = begin + total * Double(i) / Double(count)
                points.append(centre + rotate(offset, angle))
            }
        }
        return points
    }

    /// The first ring sample of `gear` (farthest from the projected centre first) whose screen point the brute force
    /// picks as that gear, at least `twistClearance` from the centre, with the whole finger path inside the viewport
    /// (unless `offscreen`); nil when none qualifies or the ring centre is behind the camera.
    static func twistStart(_ rig: Rig, gear: Int, camera: OrbitCamera, viewport: Vec2, arcs: [Double],
                           substeps: Int, offscreen: Bool) -> TwistGeometry? {
        let frame: (centre: Vec3, normal: Vec3) = ringFrame(rig.level, snapshot: rig.snapshot, gear: gear)
        guard let c = SceneTestGeometry.screen(frame.centre, camera, viewport) else { return nil }
        let s: Double = sense(normal: frame.normal, centre: frame.centre, camera: camera)
        guard s != 0 else { return nil }
        let geometry: Geometry = Geometry(level: rig.level, snapshot: rig.snapshot)
        var candidates: [(point: Vec2, distance: Double)] = []
        for j in 0..<ringCandidates {
            let angle: Double = 2 * Double.pi * Double(j) / Double(ringCandidates)
            let world: Vec3 = ringPoint(rig.level, gear: gear, centre: frame.centre, angle: angle)
            guard let p = SceneTestGeometry.screen(world, camera, viewport),
                  SceneTestGeometry.inside(p, viewport, margin: edgeMargin) else { continue }
            let distance: Double = (p - c).length
            guard distance >= twistClearance else { continue }
            candidates.append((p, distance))
        }
        candidates.sort { (a: (point: Vec2, distance: Double), b: (point: Vec2, distance: Double)) -> Bool in
            a.distance > b.distance
        }
        for candidate in candidates {
            let path: [Vec2] = twistPath(start: candidate.point, centre: c, sense: s, arcs: arcs, substeps: substeps)
            if !offscreen {
                var fits: Bool = true
                for p in path where !SceneTestGeometry.inside(p, viewport, margin: 2) { fits = false }
                guard fits else { continue }
            }
            let hit: BruteHit = bruteForce(candidate.point, viewport: viewport, camera: camera, geometry: geometry)
            guard hit.target == .gear(gear), hit.geometric else { continue }
            return TwistGeometry(centre: c, sense: s, camera: camera, start: candidate.point,
                                 end: path.last ?? candidate.point)
        }
        return nil
    }

    /// The first point of a coarse scan of the viewport that the brute force names empty.
    static func emptyPoint(_ geometry: Geometry, camera: OrbitCamera, viewport: Vec2) -> Vec2? {
        for row in 0..<20 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + 25 * Double(column), 40 + 38 * Double(row))
                guard SceneTestGeometry.inside(p, viewport, margin: 20) else { continue }
                if bruteForce(p, viewport: viewport, camera: camera, geometry: geometry).target == .empty { return p }
            }
        }
        return nil
    }

    /// A screen point the brute force names as part `surface` ("node", "volume", "path", "particle", "gear") with
    /// index `index`, or an empty point.
    static func surfacePoint(_ surface: String, index: Int, rig: Rig, camera: OrbitCamera,
                             viewport: Vec2) -> (Vec2, ClockPickTarget)? {
        let geometry: Geometry = Geometry(level: rig.level, snapshot: rig.snapshot)
        var candidates: [Vec3] = []
        let wanted: ClockPickTarget
        switch surface {
        case "node":
            guard index < rig.level.nodes.count else { return nil }
            let node: ClockNode = rig.level.nodes[index]
            let centre: Vec3 = Compiler.world(node.centre)
            let r: Double = 0.5 * Double(node.radius) / Compiler.gridPerWorld
            candidates = [centre, centre + Vec3(r, 0, 0), centre - Vec3(r, 0, 0), centre + Vec3(0, r, 0),
                          centre - Vec3(0, r, 0), centre + Vec3(0, 0, r), centre - Vec3(0, 0, r)]
            wanted = .blocker(.node, index)
        case "volume":
            // The first volume from `index` on with a visible point: a volume may lie off screen at the authored
            // camera (rc-042's volume 0 projects right of a 390-pt viewport). Dense samples along the axis and half
            // a radius off it, since rings and the path cover much of a volume.
            guard index < rig.level.volumes.count else { return nil }
            for candidate in index..<rig.level.volumes.count {
                let volume: ClockVolume = rig.level.volumes[candidate]
                let a: Vec3 = Compiler.world(volume.a)
                let b: Vec3 = Compiler.world(volume.b)
                let r: Double = 0.5 * Double(volume.radius) / Compiler.gridPerWorld
                let offsets: [Vec3] = [Vec3(0, 0, 0), Vec3(r, 0, 0), Vec3(-r, 0, 0), Vec3(0, r, 0), Vec3(0, -r, 0),
                                       Vec3(0, 0, r), Vec3(0, 0, -r)]
                let target: ClockPickTarget = .blocker(.volume, candidate)
                for offset in offsets {
                    for k in 0...16 {
                        let world: Vec3 = a + (b - a) * (Double(k) / 16) + offset
                        guard let p = SceneTestGeometry.screen(world, camera, viewport),
                              SceneTestGeometry.inside(p, viewport, margin: edgeMargin)
                        else { continue }
                        if bruteForce(p, viewport: viewport, camera: camera, geometry: geometry).target == target {
                            return (p, target)
                        }
                    }
                }
            }
            return nil
        case "path":
            let cycle: [Vec3] = Compiler.worldCycle(rig.level, settings: rig.snapshot.settings)
            var i: Int = 0
            while i < cycle.count {
                candidates.append(cycle[i])
                i += 8
            }
            wanted = .blocker(.path, 0)
        case "particle":
            candidates = [rider(rig.level, settings: rig.snapshot.settings, tick: rig.snapshot.tick,
                                gear: rig.level.gears.count - 1)]
            wanted = .blocker(.particle, 0)
        case "gear":
            guard index < rig.level.gears.count else { return nil }
            let frame: (centre: Vec3, normal: Vec3) = ringFrame(rig.level, snapshot: rig.snapshot, gear: index)
            for j in 0..<ringCandidates {
                let angle: Double = 2 * Double.pi * Double(j) / Double(ringCandidates)
                candidates.append(ringPoint(rig.level, gear: index, centre: frame.centre, angle: angle))
            }
            wanted = .gear(index)
        default:
            guard let p = emptyPoint(geometry, camera: camera, viewport: viewport) else { return nil }
            return (p, .empty)
        }
        for world in candidates {
            guard let p = SceneTestGeometry.screen(world, camera, viewport),
                  SceneTestGeometry.inside(p, viewport, margin: edgeMargin) else { continue }
            if bruteForce(p, viewport: viewport, camera: camera, geometry: geometry).target == wanted {
                return (p, wanted)
            }
        }
        return nil
    }

    /// The camera drag steps of `delta` from an empty point in `substeps` moved events, ended at the last point.
    static func cameraDragSteps(_ rig: Rig, delta: Vec2, viewport: Vec2, substeps: Int,
                                clock: inout Clock) -> [Step]? {
        guard let found = surfacePoint("empty", index: 0, rig: rig, camera: rig.interaction.camera,
                                       viewport: viewport) else { return nil }
        var steps: [Step] = [.pointer(event(1, .began, found.0, &clock), viewport)]
        for i in 1...max(1, substeps) {
            let f: Double = Double(i) / Double(max(1, substeps))
            steps.append(.pointer(event(1, .moved, found.0 + delta * f, &clock), viewport))
        }
        steps.append(.pointer(event(1, .ended, found.0 + delta, &clock), viewport))
        return steps
    }

    /// The yaw within the orbit limits at which gear `gear`'s ring is seen exactly edge-on from the authored pitch
    /// and distance (n · (eye − centre) = 0), by bisection; nil when no sign change lies within the limits.
    static func edgeOnYaw(_ rig: Rig, gear: Int) -> Double? {
        let limits: OrbitLimits = ClockSceneFraming.orbitLimits(rig.snapshot)
        let frame: (centre: Vec3, normal: Vec3) = ringFrame(rig.level, snapshot: rig.snapshot, gear: gear)
        let authored: Double = limits.authoredYaw
        let ranges: [(Double, Double)] = [(authored, min(authored + Double.pi, limits.yaw.upperBound)),
                                          (max(authored - Double.pi, limits.yaw.lowerBound), authored)]
        for range in ranges {
            var low: Double = range.0
            var high: Double = range.1
            let fLow: Double = edgeOnValue(limits, frame, yaw: low)
            let fHigh: Double = edgeOnValue(limits, frame, yaw: high)
            guard fLow * fHigh < 0 else { continue }
            for _ in 0..<200 {
                let mid: Double = 0.5 * (low + high)
                if (edgeOnValue(limits, frame, yaw: mid) > 0) == (fLow > 0) { low = mid } else { high = mid }
            }
            return 0.5 * (low + high)
        }
        return nil
    }

    /// n · (eye − centre) for an orbit camera at `yaw` with the authored pitch and distance.
    static func edgeOnValue(_ limits: OrbitLimits, _ frame: (centre: Vec3, normal: Vec3), yaw: Double) -> Double {
        let camera: OrbitCamera = OrbitCamera(target: limits.target, distance: limits.authoredDistance, yaw: yaw,
                                              pitch: limits.authoredPitch, fovY: limits.fovY)
        return frame.normal.dot(camera.eye - frame.centre)
    }

    /// The inputs of a fixture transcript on `rig`.
    static func makePlan(_ spec: Spec, rig: Rig, fixture: Fixture) throws -> Plan {
        let viewport: Vec2 = vec(fixture.viewport)
        let substeps: Int = max(1, spec.substeps ?? 4)
        var clock: Clock = Clock()
        var plan: Plan = Plan()
        switch spec.kind {
        case "twist", "viewportChange", "secondFinger", "behind", "edgeOn":
            guard let gear = spec.gear else { throw FixtureError.missing("\(spec.name): gear") }
            let arcs: [Double] = [spec.arc ?? 0, spec.returnArc ?? 0]
            // Behind and edge-on twists first move the camera, on a copy of the rig, to choose the start there.
            var probe: Rig = rig
            if spec.kind == "behind" || spec.kind == "edgeOn" {
                let delta: Vec2
                if spec.kind == "behind" {
                    delta = vec(spec.cameraDelta ?? [2000, 0])
                } else {
                    guard let yaw = edgeOnYaw(rig, gear: gear) else {
                        throw FixtureError.missing("\(spec.name): no edge-on yaw within the limits")
                    }
                    let limits: OrbitLimits = ClockSceneFraming.orbitLimits(rig.snapshot)
                    delta = Vec2((yaw - limits.authoredYaw) / CameraGestureMap.defaultRadiansPerPoint, 0)
                }
                let count: Int = spec.kind == "behind" ? 20 : 1
                guard let drag = cameraDragSteps(rig, delta: delta, viewport: viewport, substeps: count,
                                                 clock: &clock) else {
                    throw FixtureError.missing("\(spec.name): no empty point for the camera drag")
                }
                for step in drag {
                    plan.steps.append(step)
                    _ = try probe.perform(step)
                }
                plan.marks["camera"] = plan.steps.count - 1
                _ = clock.next(1.0)
            }
            let camera: OrbitCamera = probe.interaction.camera
            plan.startCamera = camera
            var path: [Vec2] = []
            if spec.kind == "edgeOn" {
                // Edge-on: no ring twist; the finger moves along screen +x (research D3).
                guard let found = surfacePoint("gear", index: gear, rig: probe, camera: camera, viewport: viewport)
                else { throw FixtureError.missing("\(spec.name): no visible point of the edge-on ring") }
                plan.start = found.0
                for i in 1...substeps {
                    path.append(found.0 + Vec2((spec.arc ?? 0) * Double(i) / Double(substeps), 0))
                }
            } else {
                let offscreen: Bool = abs(spec.arc ?? 0) > 1000
                guard let twist = twistStart(probe, gear: gear, camera: camera, viewport: viewport, arcs: arcs,
                                             substeps: substeps, offscreen: offscreen) else {
                    throw FixtureError.missing("\(spec.name): no visible, unoccluded sample of gear \(gear)'s ring")
                }
                plan.twist = twist
                plan.start = twist.start
                path = twistPath(start: twist.start, centre: twist.centre, sense: twist.sense, arcs: arcs,
                                 substeps: substeps)
            }
            plan.startTarget = .gear(gear)
            guard let start = plan.start else { throw FixtureError.missing("\(spec.name): start") }
            let late: Vec2 = spec.kind == "viewportChange" ? vec(spec.viewport2 ?? fixture.viewport) : viewport
            plan.steps.append(.pointer(event(1, .began, start, &clock), viewport))
            for i in 0..<path.count {
                let size: Vec2 = 2 * (i + 1) > path.count ? late : viewport
                plan.steps.append(.pointer(event(1, .moved, path[i], &clock), size))
            }
            let last: Vec2 = path.last ?? start
            if spec.kind == "secondFinger" {
                let offset: Vec2 = vec(spec.secondOffset ?? [0, 120])
                let scale: Double = spec.pinchScale ?? 0.5
                plan.marks["second"] = plan.steps.count
                plan.steps.append(.pointer(event(2, .began, last + offset, &clock), viewport))
                for i in 1...substeps {
                    let f: Double = Double(i) / Double(substeps)
                    plan.steps.append(.pointer(event(2, .moved, last + offset * (1 + (scale - 1) * f), &clock),
                                               viewport))
                }
                plan.steps.append(.pointer(event(2, .ended, last + offset * scale, &clock), viewport))
                plan.marks["finish"] = plan.steps.count
                plan.steps.append(.pointer(event(1, .ended, last, &clock), viewport))
            } else {
                plan.marks["finish"] = plan.steps.count
                switch spec.finish ?? "ended" {
                case "cancelled":
                    plan.steps.append(.pointer(event(1, .cancelled, last, &clock), late))
                case "systemCancel":
                    plan.steps.append(.systemCancel)
                    plan.steps.append(.pointer(event(1, .ended, last, &clock), late))
                default:
                    plan.steps.append(.pointer(event(1, .ended, last, &clock), late))
                }
            }
        case "shift":
            // A tap on the selector gear's ring selects it; then each press is one HUD Faster or Slower.
            guard let gear = spec.gear,
                  let found = surfacePoint("gear", index: gear, rig: rig, camera: rig.interaction.camera,
                                           viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no screen point on gear \(spec.gear ?? -1)'s ring")
            }
            plan.start = found.0
            plan.startTarget = found.1
            plan.startCamera = rig.interaction.camera
            plan.steps.append(.pointer(event(1, .began, found.0, &clock), viewport))
            plan.steps.append(.pointer(event(1, .ended, found.0, &clock, gap: 0.05), viewport))
            plan.marks["selected"] = plan.steps.count - 1
            for press in spec.presses ?? [] {
                guard let command = ClockKeyCommand(rawValue: press) else {
                    throw FixtureError.missing("\(spec.name): unknown press \(press)")
                }
                plan.actionSteps.insert(plan.steps.count)
                plan.steps.append(.key(command))
            }
            plan.marks["finish"] = plan.steps.count - 1
        case "surfaceDrag", "cameraDrag":
            let camera: OrbitCamera = rig.interaction.camera
            guard let found = surfacePoint(spec.surface ?? "empty", index: spec.surfaceIndex ?? 0, rig: rig,
                                           camera: camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no screen point on the \(spec.surface ?? "empty") part")
            }
            plan.start = found.0
            plan.startTarget = found.1
            plan.startCamera = camera
            let delta: Vec2 = vec(spec.deltaPoints ?? [0, 0])
            plan.steps.append(.pointer(event(1, .began, found.0, &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                plan.steps.append(.pointer(event(1, .moved, found.0 + delta * f, &clock), viewport))
            }
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, found.0 + delta, &clock), viewport))
        case "pinch":
            let camera: OrbitCamera = rig.interaction.camera
            guard let found = surfacePoint("empty", index: 0, rig: rig, camera: camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point")
            }
            plan.start = found.0
            plan.startTarget = .empty
            plan.startCamera = camera
            let span: Double = spec.startSpan ?? 100
            let scale: Double = spec.pinchScale ?? 1
            plan.steps.append(.pointer(event(1, .began, found.0, &clock), viewport))
            plan.steps.append(.pointer(event(2, .began, found.0 + Vec2(0, span), &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                let at: Vec2 = found.0 + Vec2(0, span * (1 + (scale - 1) * f))
                plan.steps.append(.pointer(event(2, .moved, at, &clock), viewport))
            }
            plan.steps.append(.pointer(event(2, .ended, found.0 + Vec2(0, span * scale), &clock), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, found.0, &clock), viewport))
        case "doubleTapReset":
            let camera: OrbitCamera = rig.interaction.camera
            guard let found = surfacePoint("empty", index: 0, rig: rig, camera: camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point")
            }
            plan.start = found.0
            plan.startTarget = .empty
            plan.startCamera = camera
            let delta: Vec2 = vec(spec.deltaPoints ?? [0, 0])
            plan.steps.append(.pointer(event(1, .began, found.0, &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                plan.steps.append(.pointer(event(1, .moved, found.0 + delta * f, &clock), viewport))
            }
            plan.steps.append(.pointer(event(1, .ended, found.0 + delta, &clock), viewport))
            plan.marks["moved"] = plan.steps.count - 1
            plan.steps.append(.pointer(event(1, .began, found.0, &clock, gap: 1.0), viewport))
            plan.steps.append(.pointer(event(1, .ended, found.0, &clock, gap: 0.05), viewport))
            plan.steps.append(.pointer(event(1, .began, found.0, &clock, gap: 0.08), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, found.0, &clock, gap: 0.05), viewport))
        case "otherLevel":
            guard let otherID = spec.otherLevel else { throw FixtureError.missing("\(spec.name): otherLevel") }
            let other: Rig = try Rig(level: try entry(otherID).level)
            guard let found = surfacePoint("empty", index: 0, rig: other, camera: other.interaction.camera,
                                           viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point in \(otherID)")
            }
            plan.foreign = Foreign(snapshot: other.snapshot, state: other.play.state)
            plan.steps.append(.focus(spec.gear ?? 0))
            plan.steps.append(.key(.pendingUp))
            plan.marks["foreign"] = plan.steps.count
            plan.steps.append(.foreign(event(1, .began, found.0, &clock), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.foreign(event(1, .ended, found.0, &clock), viewport))
        default:
            throw FixtureError.missing("\(spec.name): unknown kind \(spec.kind)")
        }
        return plan
    }

    /// What a transcript run gave, per step and at its end. Equal inputs must give equal results.
    struct RunResult: Equatable {
        var outputs: [Output] = []
        var actionCounts: [Int] = []
        var pendings: [ClockPendingTurn?] = []
        var selections: [Int?] = []
        var orbits: [BoundedOrbit] = []
        var changed: [Bool] = []
        var previews: [ClockSettings] = []
        var states: [ClockSettings] = []
        var sent: [Action] = []
        var refusals: [String] = []
        var fingerprint: String = ""
        var moves: Int = 0
        var problems: [String] = []
    }

    /// A run with its plan, level, the limits and settings of its first snapshot.
    struct Run {
        let level: Level
        let plan: Plan
        let limits: OrbitLimits
        let initialFingerprint: String
        let initialSettings: ClockSettings
        let snapshotTick: Int
        let result: RunResult
    }

    /// Plays a fixture transcript on a fresh rig.
    static func run(_ spec: Spec, fixture: Fixture) throws -> Run {
        let level: Level = try entry(spec.level).level
        var rig: Rig = try Rig(level: level)
        rig.tick = spec.tick
        let limits: OrbitLimits = ClockSceneFraming.orbitLimits(rig.snapshot)
        let initial: String = rig.play.state.fingerprint
        let settings: ClockSettings = rig.play.state.settings
        let plan: Plan = try makePlan(spec, rig: rig, fixture: fixture)
        rig.foreign = plan.foreign
        var result: RunResult = RunResult()
        for step in plan.steps {
            let output: Output = try rig.perform(step)
            result.actionCounts.append(output.actions.count)
            result.pendings.append(rig.interaction.pending)
            result.selections.append(rig.interaction.selection)
            result.orbits.append(rig.interaction.orbit)
            result.changed.append(output.cameraChanged)
            result.previews.append(rig.interaction.previewSettings(rig.play.state))
            result.states.append(rig.play.state.settings)
        }
        result.outputs = rig.outputs
        result.sent = rig.sent
        for refusal in rig.refusals { result.refusals.append(refusal.rejection.reason.rawValue) }
        result.fingerprint = rig.play.state.fingerprint
        result.moves = rig.play.state.movesSpent
        result.problems = rig.problems
        return Run(level: level, plan: plan, limits: limits, initialFingerprint: initial, initialSettings: settings,
                   snapshotTick: rig.snapshot.tick, result: result)
    }

    /// The checks every transcript shares: actions, fingerprint (fixture and fresh play), moves, refusals, one action
    /// per call and only on the finishing (or press) steps, nothing pending at the end, the orbit inside its limits at
    /// every step, and the camera expectations.
    static func checkCommon(_ spec: Spec, _ run: Run) {
        let label: String = spec.name
        let result: RunResult = run.result
        let expected: [Action] = expectedActions(spec)
        #expect(describe(result.sent) == spec.expect.actions, "\(label): the actions sent")
        let end: (fingerprint: String, moves: Int) = expectedEnd(run.level, expected)
        #expect(result.fingerprint == end.fingerprint, "\(label): the final fingerprint")
        #expect(result.fingerprint == spec.expect.fingerprint, "\(label): the fixture's fingerprint")
        #expect(result.moves == spec.expect.moves && end.moves == spec.expect.moves, "\(label): the moves spent")
        #expect(result.refusals == (spec.expect.refusals ?? []), "\(label): refusals \(result.refusals)")
        #expect(result.problems.isEmpty, "\(label): \(result.problems)")
        let finish: Int = run.plan.marks["finish"] ?? -1
        let allowed: Set<Int> = run.plan.actionSteps.isEmpty ? [finish] : run.plan.actionSteps
        for i in 0..<result.actionCounts.count where !allowed.contains(i) {
            #expect(result.actionCounts[i] == 0, "\(label): no action at step \(i), only on release or a press")
        }
        #expect((result.pendings.last ?? nil) == nil, "\(label): nothing pending at the end")
        // A snapshot of another level may rebuild the orbit for that level, so its limits are not compared there.
        let ownLevel: Bool = spec.kind != "otherLevel"
        for i in 0..<result.orbits.count where ownLevel {
            let orbit: BoundedOrbit = result.orbits[i]
            let within: Bool = run.limits.yaw.contains(orbit.yaw) && run.limits.pitch.contains(orbit.pitch)
                && run.limits.distance.contains(orbit.distance)
            #expect(within, "\(label): step \(i) orbit within the limits")
            #expect(orbit.limits == run.limits, "\(label): step \(i) the orbit limits are the snapshot's")
        }
        guard let last = result.orbits.last else { return }
        if let moved = spec.expect.cameraMoved {
            #expect(last.isMoved == moved, "\(label): camera moved \(moved)")
            if moved { #expect(result.changed.contains(true), "\(label): cameraChanged reported") }
        }
        if let orbitEnd = spec.expect.orbitEnd {
            let limits: OrbitLimits = run.limits
            switch orbitEnd {
            case "yawMax": #expect(last.yaw == limits.yaw.upperBound, "\(label): yaw clamps at its maximum")
            case "yawMin": #expect(last.yaw == limits.yaw.lowerBound, "\(label): yaw clamps at its minimum")
            case "pitchMax": #expect(last.pitch == limits.pitch.upperBound, "\(label): pitch clamps at its maximum")
            case "pitchMin": #expect(last.pitch == limits.pitch.lowerBound, "\(label): pitch clamps at its minimum")
            case "distanceMax":
                #expect(last.distance == limits.distance.upperBound, "\(label): distance clamps at its maximum")
            case "distanceMin":
                #expect(last.distance == limits.distance.lowerBound, "\(label): distance clamps at its minimum")
            default:
                let authored: Bool = last.yaw == limits.authoredYaw && last.pitch == limits.authoredPitch
                    && last.distance == limits.authoredDistance
                #expect(authored && !last.isMoved, "\(label): the authored view exactly")
            }
        }
    }

    /// The controller's own pick at the transcript's first touch names the expected part.
    static func checkStartPick(_ spec: Spec, _ run: Run, fixture: Fixture) throws {
        guard let start = run.plan.start, let wanted = run.plan.startTarget, let camera = run.plan.startCamera else {
            return
        }
        let rig: Rig = try Rig(level: run.level)
        let viewport: Vec2 = vec(fixture.viewport)
        let pickables: [Pickable] = RippleClockworkPicking.pickables(level: rig.level, snapshot: rig.snapshot)
        let picked: (target: ClockPickTarget, point: Vec3?) = RippleClockworkPicking.target(
            at: start, viewport: viewport, camera: camera, pickables: pickables, touchRadius: touchRadius)
        #expect(picked.target == wanted, "\(spec.name): the touch at \(text(start)) picks \(wanted)")
    }

    /// The controller's ring twist at the transcript's touch-down camera has the independent centre and sense
    /// (research D3), and its extent is at least the touch radius.
    static func checkTwist(_ spec: Spec, _ run: Run, fixture: Fixture) throws {
        guard let twist = run.plan.twist, let gear = spec.gear else { return }
        let rig: Rig = try Rig(level: run.level)
        let viewport: Vec2 = vec(fixture.viewport)
        let ring: RingTwist? = RippleClockworkPicking.twist(gear: gear, level: rig.level, snapshot: rig.snapshot,
                                                            viewport: viewport, camera: twist.camera,
                                                            minimumExtent: touchRadius)
        guard let ring else {
            Issue.record("\(spec.name): no ring twist for gear \(gear)")
            return
        }
        let tolerance: Double = 1e-6 * (1 + twist.centre.length)
        #expect((ring.centre - twist.centre).length <= tolerance,
                "\(spec.name): twist centre \(text(ring.centre)) equals D3's \(text(twist.centre))")
        #expect(ring.sense == twist.sense, "\(spec.name): twist sense \(ring.sense) equals D3's \(twist.sense)")
        #expect(ring.extent >= touchRadius, "\(spec.name): extent \(ring.extent)")
    }

    /// The rider (the next ring or the particle) turns about the projected gear centre the way the finger did
    /// (counterexample 3): the screen turn from the rider before to the rider after has the finger's sign.
    static func checkRiderFollowsFinger(_ spec: Spec, _ run: Run, fixture: Fixture) {
        guard let twist = run.plan.twist, let gear = spec.gear, let dial = Self.dial(of: gear, in: run.level),
              let after = run.result.states.last else { return }
        let viewport: Vec2 = vec(fixture.viewport)
        let before: Vec3 = rider(run.level, settings: run.initialSettings, tick: run.snapshotTick, gear: gear)
        let moved: Vec3 = rider(run.level, settings: after, tick: run.snapshotTick, gear: gear)
        guard let r0 = SceneTestGeometry.screen(before, twist.camera, viewport),
              let r1 = SceneTestGeometry.screen(moved, twist.camera, viewport) else {
            Issue.record("\(spec.name): the rider is behind the camera")
            return
        }
        let finger: Double = turnSign(twist.start - twist.centre, twist.end - twist.centre)
        let riderTurn: Double = turnSign(r0 - twist.centre, r1 - twist.centre)
        #expect(after.dialSteps[dial] != run.initialSettings.dialSteps[dial], "\(spec.name): the dial turned")
        #expect(finger != 0 && riderTurn == finger,
                "\(spec.name): the rider turns \(riderTurn) with the finger \(finger)")
    }

    // MARK: Fixture shape and settings

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1)
        #expect(fixture.stepTravel == RippleClockworkInputSettings.standard.stepTravel, "the standard step travel")
        #expect(fixture.viewport == [390, 844])
        var names: Set<String> = []
        var twistParity: Int = 0
        var shiftParity: Int = 0
        for spec in fixture.transcripts {
            #expect(!names.contains(spec.name), "\(spec.name): unique")
            names.insert(spec.name)
            if spec.parity == true && spec.kind == "twist" { twistParity += 1 }
            if spec.parity == true && spec.kind == "shift" { shiftParity += 1 }
            #expect(Self.allKinds.contains(spec.kind), "\(spec.name): kind \(spec.kind)")
            #expect(Self.transcriptLevels.contains(spec.level), "\(spec.name): level \(spec.level)")
            #expect(spec.tick == 1, "\(spec.name): ticks start at 1")
            #expect(spec.expect.fingerprint.count == 64 && spec.expect.replayDigest.count == 64, "\(spec.name): hex")
            for text in spec.expect.actions { #expect(Self.parseAction(text) != nil, "\(spec.name): \(text)") }
        }
        #expect(fixture.transcripts.count == 39)
        #expect(twistParity == 12, "4 levels × twist forward, twist back and cancelled twist")
        #expect(shiftParity == 4, "4 shift intents on rc-042 and rc-081")
    }

    @Test func inputSettingsRefuseOutOfRange() throws {
        let standard: RippleClockworkInputSettings = RippleClockworkInputSettings.standard
        #expect(standard.stepTravel == 24 && standard.touchRadius == 22 && standard.highlightGain == 0.5)
        _ = try RippleClockworkInputSettings(stepTravel: 8, touchRadius: 44, highlightGain: 0.0)
        _ = try RippleClockworkInputSettings(stepTravel: 64, touchRadius: 22, highlightGain: 1.0)
        let cases: [(name: String, values: [Double], bad: Double)] = [
            ("stepTravel", [7.9, 22, 0.5], 7.9), ("stepTravel", [64.5, 22, 0.5], 64.5),
            ("touchRadius", [24, 21.9, 0.5], 21.9), ("touchRadius", [24, 44.5, 0.5], 44.5),
            ("highlightGain", [24, 22, -0.1], -0.1), ("highlightGain", [24, 22, 1.1], 1.1),
            ("stepTravel", [Double.infinity, 22, 0.5], Double.infinity),
        ]
        for item in cases {
            do {
                _ = try RippleClockworkInputSettings(stepTravel: item.values[0], touchRadius: item.values[1],
                                                     highlightGain: item.values[2])
                Issue.record("\(item.name) \(item.bad) was accepted")
            } catch {
                // Typed throws: `error` is a RippleClockworkInputError (an `as` pattern crashed the CI compiler).
                #expect(error == .setting(name: item.name, value: item.bad), "\(item.name) \(item.bad)")
                #expect(error.reasonCode == "r3-g02.input")
            }
        }
    }

    // MARK: T-R03G0206-009 — twist a gear to turn its phase dial (US1, edge cases)

    @Test func touchTranscripts() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var count: Int = 0
        for spec in fixture.transcripts where Self.touchKinds.contains(spec.kind) {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            try Self.checkTwist(spec, run, fixture: fixture)
            let result: RunResult = run.result
            let finish: Int = run.plan.marks["finish"] ?? 0
            let gear: Int = spec.gear ?? 0
            let dial: Int? = Self.dial(of: gear, in: run.level)
            switch spec.kind {
            case "twist", "viewportChange", "behind", "edgeOn":
                let before: ClockPendingTurn? = result.pendings[finish - 1]
                #expect(Self.pendingMatches(before, dial: dial, steps: spec.expect.pending),
                        "\(spec.name): pending \(String(describing: before)) before release")
                var preview: ClockSettings = result.states[finish - 1]
                if let dial, let k = spec.expect.pending, k != 0 {
                    preview = Self.turned(preview, dial: dial, steps: k, level: run.level)
                }
                #expect(result.previews[finish - 1] == preview, "\(spec.name): the preview shows the pending turn")
                if !spec.expect.actions.isEmpty {
                    #expect((result.selections.last ?? nil) == gear, "\(spec.name): the twisted gear is selected")
                }
                if !spec.expect.actions.isEmpty, spec.kind != "edgeOn", let k = spec.expect.pending, let dial,
                   4 * abs(k) <= run.level.dials[dial].steps {
                    Self.checkRiderFollowsFinger(spec, run, fixture: fixture)
                }
            case "secondFinger":
                let second: Int = run.plan.marks["second"] ?? 1
                #expect(Self.pendingMatches(result.pendings[second - 1], dial: dial, steps: spec.expect.pending),
                        "\(spec.name): pending before the second finger")
                #expect(result.pendings[second] == nil, "\(spec.name): the second finger cancels the twist")
            case "otherLevel":
                let foreign: Int = run.plan.marks["foreign"] ?? 2
                #expect(Self.pendingMatches(result.pendings[foreign - 1], dial: dial, steps: 1),
                        "\(spec.name): a turn was pending before the other level's snapshot")
                #expect(result.selections[foreign] == nil, "\(spec.name): the selection clears")
                #expect(result.pendings[foreign] == nil, "\(spec.name): the pending turn clears")
            default:
                break
            }
            if spec.kind == "behind", let twist = run.plan.twist {
                // Seen from behind: the yaw sits at a limit and the ring's sense is the opposite of the authored one.
                let rig: Rig = try Rig(level: run.level)
                let frame: (centre: Vec3, normal: Vec3) = Self.ringFrame(run.level, snapshot: rig.snapshot,
                                                                         gear: gear)
                let authored: Double = Self.sense(normal: frame.normal, centre: frame.centre,
                                                  camera: rig.interaction.camera)
                let yaw: Double = result.orbits[run.plan.marks["camera"] ?? 0].yaw
                #expect(yaw == run.limits.yaw.upperBound || yaw == run.limits.yaw.lowerBound,
                        "\(spec.name): the camera drag ends at a yaw limit")
                #expect(twist.sense == -authored, "\(spec.name): the ring is seen from its other side")
            }
            if spec.kind == "edgeOn", let camera = run.plan.startCamera {
                let rig: Rig = try Rig(level: run.level)
                let frame: (centre: Vec3, normal: Vec3) = Self.ringFrame(run.level, snapshot: rig.snapshot,
                                                                         gear: gear)
                let toEye: Vec3 = camera.eye - frame.centre
                let cosine: Double = abs(frame.normal.dot(toEye)) / toEye.length
                #expect(cosine <= 1e-12, "\(spec.name): the ring is seen edge-on (|cos| \(cosine))")
                let edgeOn: RingTwist? = RippleClockworkPicking.twist(
                    gear: gear, level: rig.level, snapshot: rig.snapshot, viewport: viewport, camera: camera,
                    minimumExtent: Self.touchRadius)
                #expect(edgeOn == nil, "\(spec.name): no ring twist edge-on; screen +x travel instead")
                let authored: RingTwist? = RippleClockworkPicking.twist(
                    gear: gear, level: rig.level, snapshot: rig.snapshot, viewport: viewport,
                    camera: rig.interaction.camera, minimumExtent: Self.touchRadius)
                #expect(authored != nil, "\(spec.name): the authored view has a ring twist")
            }
            print("PROBE interaction-transcript \(spec.name) \(result.fingerprint)")
            count += 1
        }
        #expect(count == 22)
    }

    // MARK: T-R03G0206-011 — shift a gear's ratio (US2)

    @Test func shiftTranscripts() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        for spec in fixture.transcripts where spec.kind == "shift" {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            let selected: Int = run.plan.marks["selected"] ?? 0
            #expect(run.result.selections[selected] == spec.gear, "\(spec.name): the tap selects the selector gear")
            #expect(run.result.pendings[selected] == nil, "\(spec.name): nothing pending after a tap")
            for step in run.plan.actionSteps {
                #expect(run.result.actionCounts[step] == 1, "\(spec.name): one shift per press at step \(step)")
            }
            print("PROBE interaction-transcript \(spec.name) \(run.result.fingerprint)")
            count += 1
        }
        #expect(count == 4)
        // The refusal at either end: Faster at rc-042's last ratio and Slower at rc-081 gear 3's first ratio.
        let ends: [(level: String, gear: Int, command: ClockKeyCommand, text: String)] = [
            ("rc-042", 2, .faster, Self.noFasterText), ("rc-081", 3, .slower, Self.noSlowerText),
        ]
        for end in ends {
            var rig: Rig = try Rig(level: try Self.entry(end.level).level)
            _ = try rig.focus(end.gear)
            let before: String = rig.play.state.fingerprint
            _ = try rig.key(end.command)
            let label: String = "\(end.level) gear \(end.gear) \(end.command.rawValue)"
            Self.checkRefusal(label, rig, before: before, sentBefore: 0, reason: .ratioOutOfRange, cue: .lockGear,
                              text: end.text)
            let gears: [Int?] = rig.refusals.last.map { (r: Refusal) -> [Int?] in Self.cueGears(r.feedback) } ?? []
            #expect(gears == [end.gear], "\(label): the cue names the gear")
        }
        // A dial-only gear: no Faster or Slower control, and ↑ and ↓ do nothing.
        var rig: Rig = try Rig(level: try Self.entry("rc-021").level)
        _ = try rig.focus(0)
        #expect(rig.interaction.selection == 0, "rc-021: gear 1 is selected")
        let faster: Output = try rig.key(.faster)
        let slower: Output = try rig.key(.slower)
        #expect(faster.actions.isEmpty && slower.actions.isEmpty, "rc-021: ↑ and ↓ do nothing on a dial-only gear")
        #expect(rig.sent.isEmpty && rig.play.state.movesSpent == 0, "rc-021: no move spent")
        for control in rig.interaction.controls(state: rig.play.state).controls {
            #expect(!control.actions.contains("Faster") && !control.actions.contains("Slower"),
                    "rc-021 control \(control.id): no Faster or Slower without a selector")
        }
    }

    // MARK: T-R03G0206-013 — pick the right gear in depth (US3)

    @Test func pickingAgreesWithBruteForce() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        for id in Self.pickingLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let camera: OrbitCamera = rig.interaction.camera
            let geometry: Geometry = Geometry(level: rig.level, snapshot: rig.snapshot)
            let pickables: [Pickable] = RippleClockworkPicking.pickables(level: rig.level, snapshot: rig.snapshot)
            let controllable: [Int] = Self.controllableGears(rig.level)
            var agree: Int = 0
            var mismatches: [String] = []
            var turned: [String] = []
            let points: [Vec2] = Self.lattice(rig.snapshot, camera: camera, viewport: viewport)
            for index in 0..<points.count {
                let point: Vec2 = points[index]
                let expected: ClockPickTarget = Self.bruteForce(point, viewport: viewport, camera: camera,
                                                                geometry: geometry).target
                let actual: ClockPickTarget = RippleClockworkPicking.target(
                    at: point, viewport: viewport, camera: camera, pickables: pickables,
                    touchRadius: Self.touchRadius).target
                if actual == expected {
                    agree += 1
                } else {
                    mismatches.append("\(index) \(Self.text(point)): brute force \(expected), picked \(actual)")
                }
                if case .gear(let gear) = expected, controllable.contains(gear) { continue }
                var probe: Rig = rig
                var clock: Clock = Clock()
                _ = try probe.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
                _ = try probe.pointer(Self.event(1, .moved, point + Vec2(36, 0), &clock), viewport: viewport)
                _ = try probe.pointer(Self.event(1, .moved, point + Vec2(72, 0), &clock), viewport: viewport)
                _ = try probe.pointer(Self.event(1, .ended, point + Vec2(72, 0), &clock), viewport: viewport)
                if !probe.sent.isEmpty { turned.append("\(index) \(expected): \(Self.describe(probe.sent))") }
            }
            print("PROBE picking \(id) \(agree)/\(points.count)")
            #expect(points.count == 64)
            #expect(agree == points.count, "\(id): \(mismatches.prefix(5))")
            #expect(turned.isEmpty, "\(id): drags off controllable gears acted \(turned.prefix(5))")
        }
    }

    @Test func surfaceDragsNeverTurnOrShift() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        for spec in fixture.transcripts where spec.kind == "surfaceDrag" {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            #expect(run.result.sent.isEmpty, "\(spec.name): a drag from \(spec.surface ?? "?") sends nothing")
            #expect(run.result.fingerprint == run.initialFingerprint, "\(spec.name): the play state is unchanged")
            print("PROBE interaction-transcript \(spec.name) \(run.result.fingerprint)")
            count += 1
        }
        #expect(count == 6)
    }

    @Test func touchFifteenPointsOffRingSelectsIt() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.entry("rc-001").level)
        let camera: OrbitCamera = rig.interaction.camera
        let geometry: Geometry = Geometry(level: rig.level, snapshot: rig.snapshot)
        let frame: (centre: Vec3, normal: Vec3) = Self.ringFrame(rig.level, snapshot: rig.snapshot, gear: 0)
        var found: Vec2? = nil
        for j in 0..<Self.ringCandidates where found == nil {
            let a0: Double = 2 * Double.pi * Double(j) / Double(Self.ringCandidates)
            let a1: Double = 2 * Double.pi * (Double(j) + 0.5) / Double(Self.ringCandidates)
            guard let pa = SceneTestGeometry.screen(Self.ringPoint(rig.level, gear: 0, centre: frame.centre, angle: a0),
                                                    camera, viewport),
                  let pb = SceneTestGeometry.screen(Self.ringPoint(rig.level, gear: 0, centre: frame.centre, angle: a1),
                                                    camera, viewport) else { continue }
            let span: Vec2 = pb - pa
            guard span.length > 1 else { continue }
            let normal: Vec2 = Vec2(-span.y, span.x).normalized
            for side in [1.0, -1.0] where found == nil {
                let q: Vec2 = pa + normal * (15 * side)
                guard SceneTestGeometry.inside(q, viewport, margin: Self.edgeMargin) else { continue }
                let hit: BruteHit = Self.bruteForce(q, viewport: viewport, camera: camera, geometry: geometry)
                if hit.target == .gear(0) && !hit.geometric { found = q }
            }
        }
        guard let q = found else {
            Issue.record("rc-001: no point 15 points off gear 1's centre line outside every surface")
            return
        }
        let pickables: [Pickable] = RippleClockworkPicking.pickables(level: rig.level, snapshot: rig.snapshot)
        let picked: (target: ClockPickTarget, point: Vec3?) = RippleClockworkPicking.target(
            at: q, viewport: viewport, camera: camera, pickables: pickables, touchRadius: Self.touchRadius)
        #expect(picked.target == .gear(0), "the 22-point fallback picks the ring at \(Self.text(q))")
        #expect(picked.point != nil, "the fallback gives the centre-line point")
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, q, &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .ended, q, &clock, gap: 0.05), viewport: viewport)
        #expect(rig.interaction.selection == 0, "a tap 15 points off the ring selects its gear")
        #expect(rig.sent.isEmpty, "a tap sends no action")
        print("PROBE picking-fallback rc-001 \(Self.text(q)) \(picked.target)")
    }

    // MARK: T-R03G0206-014 — look around (US3)

    @Test func cameraTranscripts() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        for spec in fixture.transcripts where Self.cameraKinds.contains(spec.kind) {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            #expect(run.result.sent.isEmpty, "\(spec.name): the camera sends no action")
            #expect(run.result.fingerprint == run.initialFingerprint, "\(spec.name): the play state is unchanged")
            if spec.kind == "doubleTapReset" {
                let moved: Int = run.plan.marks["moved"] ?? 0
                #expect(run.result.orbits[moved].isMoved, "\(spec.name): the drag moved the camera first")
                #expect(run.result.changed.last == true, "\(spec.name): the reset reports a camera change")
            }
            print("PROBE interaction-transcript \(spec.name) \(run.result.fingerprint)")
            count += 1
        }
        #expect(count == 7)
    }

    @Test func authoredOrbitCameraEqualsStillCamera() throws {
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let still: OrbitCamera = ClockSceneFraming.camera(rig.snapshot)
            let limits: OrbitLimits = ClockSceneFraming.orbitLimits(rig.snapshot)
            let orbit: BoundedOrbit = BoundedOrbit(limits: limits)
            let drawn: OrbitCamera = ClockSceneFraming.camera(rig.snapshot, orbit: orbit)
            #expect(drawn.target == still.target && drawn.yaw == still.yaw, "\(id): target and yaw")
            #expect(drawn.pitch == still.pitch && drawn.distance == still.distance, "\(id): pitch and distance")
            #expect(drawn.fovY == still.fovY, "\(id): field of view")
            #expect(rig.interaction.orbit == orbit && !rig.interaction.orbit.isMoved,
                    "\(id): starts at the authored view")
            let own: OrbitCamera = rig.interaction.camera
            #expect(own.target == still.target && own.yaw == still.yaw && own.pitch == still.pitch
                    && own.distance == still.distance, "\(id): the controller's camera is the authored one")
        }
    }

    // MARK: T-R03G0206-016 — play without touch (US4)

    /// Drives a keyboard (`viaFocus` false: Tab until the gear is selected) or accessibility (`select(gear:)`)
    /// transcript of the intent: for a twist, k pending steps (→/←, increment/decrement) then Return / activate, or
    /// Escape for a cancelled twist; for a shift, each press as ↑/↓ (the Faster and Slower custom actions).
    static func nonTouch(_ spec: Spec, level: Level, viaFocus: Bool, stepTravel: Double) throws -> Rig {
        var rig: Rig = try Rig(level: level)
        rig.tick = spec.tick
        let gear: Int = spec.gear ?? 0
        if viaFocus {
            _ = try rig.focus(gear)
        } else {
            var presses: Int = 0
            while rig.interaction.selection != gear && presses <= level.gears.count {
                _ = try rig.key(.nextGear)
                presses += 1
            }
        }
        #expect(rig.interaction.selection == gear, "\(spec.name): gear \(gear) is selected")
        if spec.kind == "shift" {
            for press in spec.presses ?? [] {
                guard let command = ClockKeyCommand(rawValue: press) else {
                    throw FixtureError.missing("\(spec.name): unknown press \(press)")
                }
                _ = try rig.key(command)
            }
            return rig
        }
        let dial: Int? = Self.dial(of: gear, in: level)
        let k: Int = Int(((spec.arc ?? 0) / stepTravel).rounded(.toNearestOrAwayFromZero))
        for _ in 0..<abs(k) { _ = try rig.key(k > 0 ? .pendingUp : .pendingDown) }
        #expect(Self.pendingMatches(rig.interaction.pending, dial: dial, steps: k), "\(spec.name): pending \(k)")
        let controls: SceneControls = rig.interaction.controls(state: rig.play.state)
        for control in controls.controls where control.id == gear {
            #expect(control.value.contains("pending") && control.value.contains("\(abs(k))"),
                    "\(spec.name): the value reads the pending turn: \(control.value)")
        }
        _ = try rig.key(spec.finish == "ended" ? .apply : .clearPending)
        #expect(rig.interaction.pending == nil, "\(spec.name): nothing pending afterwards")
        return rig
    }

    @Test func keyboardAndAccessibilityMatchTouch() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        for spec in fixture.transcripts where spec.parity == true {
            let touch: Run = try Self.run(spec, fixture: fixture)
            let keyboard: Rig = try Self.nonTouch(spec, level: touch.level, viaFocus: false,
                                                  stepTravel: fixture.stepTravel)
            let access: Rig = try Self.nonTouch(spec, level: touch.level, viaFocus: true,
                                                stepTravel: fixture.stepTravel)
            let touchActions: [String] = Self.describe(touch.result.sent)
            #expect(touchActions == spec.expect.actions, "\(spec.name): touch actions")
            #expect(Self.describe(keyboard.sent) == touchActions, "\(spec.name): keyboard actions equal touch")
            #expect(Self.describe(access.sent) == touchActions, "\(spec.name): accessibility actions equal touch")
            #expect(keyboard.play.state.movesSpent == touch.result.moves, "\(spec.name): keyboard moves")
            #expect(access.play.state.movesSpent == touch.result.moves, "\(spec.name): accessibility moves")
            #expect(keyboard.play.state.fingerprint == touch.result.fingerprint, "\(spec.name): keyboard fingerprint")
            #expect(access.play.state.fingerprint == touch.result.fingerprint,
                    "\(spec.name): accessibility fingerprint")
            #expect(keyboard.problems.isEmpty && access.problems.isEmpty, "\(spec.name): one action per call")
            count += 1
        }
        #expect(count == 16, "12 twist intents and 4 shift intents")
    }

    @Test func commandsAndControls() throws {
        #expect(ClockKeyCommand.allCases.count == 13)
        let names: [String] = ["nextGear", "previousGear", "pendingUp", "pendingDown", "apply", "clearPending",
                               "faster", "slower", "undo", "redo", "restart", "check", "resetView"]
        for name in names { #expect(ClockKeyCommand(rawValue: name) != nil, "command \(name)") }
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let level: Level = rig.level
            let gears: [Int] = Self.controllableGears(level)
            let controls: [ObjectControl] = rig.interaction.controls(state: rig.play.state).controls
            #expect(controls.count == gears.count, "\(id): one control per controllable gear")
            for index in 0..<min(controls.count, gears.count) {
                let control: ObjectControl = controls[index]
                let gear: Int = gears[index]
                let dial: Int? = Self.dial(of: gear, in: level)
                let selector: Int? = Self.selector(of: gear, in: level)
                let label: String = "\(id) control \(index)"
                #expect(control.id == gear, "\(label): id is the gear index")
                #expect(control.kind == .adjustable, "\(label): adjustable")
                // R03-G02-07 T-R03G0207-021: the control numbers and the dial's clue shape (spec US4 scenario 3).
                var kind: String
                switch (dial, selector) {
                case (let d?, let k?): kind = "phase dial \(d + 1) and ratio selector \(k + 1)"
                case (let d?, nil): kind = "phase dial \(d + 1)"
                case (nil, let k?): kind = "ratio selector \(k + 1)"
                case (nil, nil): kind = ""
                }
                if let d = dial, let clue = ClockClueSet.gear(dial: d) { kind += ", " + clue.name }
                #expect(control.label == "Gear \(gear + 1), \(kind)", "\(label): label \(control.label)")
                if let dial {
                    let steps: Int = level.dials[dial].steps
                    #expect(control.value.hasPrefix("phase step ") && control.value.contains(" of \(steps)"),
                            "\(label): value \(control.value)")
                }
                if let selector {
                    let ratio: Int = level.ratios[selector].allowed[rig.play.state.settings.ratioIndices[selector]]
                    #expect(control.value.contains("ratio \(ratio)"), "\(label): value \(control.value)")
                    if dial == nil { #expect(control.value == "ratio \(ratio)", "\(label): value \(control.value)") }
                }
                #expect(!control.value.contains("pending"), "\(label): nothing pending")
                let actions: [String] = selector != nil ? ["Faster", "Slower"] + Self.commonActions : Self.commonActions
                #expect(control.actions == actions, "\(label): actions \(control.actions)")
            }
        }
        // ⌘Z, ⇧⌘Z, ⌘R, Space and 0 on rc-001 after one keyboard turn.
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.entry("rc-001").level)
        _ = try rig.focus(0)
        _ = try rig.key(.pendingUp)
        _ = try rig.key(.pendingUp)
        _ = try rig.key(.apply)
        let undo: Output = try rig.key(.undo)
        #expect(Self.describe(undo.actions) == ["undo 2"])
        let redo: Output = try rig.key(.redo)
        #expect(Self.describe(redo.actions) == ["redo 3"])
        _ = try rig.key(.pendingUp)
        let restart: Output = try rig.key(.restart)
        #expect(Self.describe(restart.actions) == ["restart 4"])
        #expect(restart.pending == nil && rig.interaction.pending == nil, "restart clears the pending turn")
        let check: Output = try rig.key(.check)
        #expect(Self.describe(check.actions) == ["commit 5"])
        #expect(Self.describe(rig.sent) == ["turn 0 2 1", "undo 2", "redo 3", "restart 4", "commit 5"])
        #expect(rig.refusals.isEmpty, "every command was accepted")
        guard let start = Self.surfacePoint("empty", index: 0, rig: rig, camera: rig.interaction.camera,
                                            viewport: viewport)?.0 else {
            Issue.record("rc-001: no empty point")
            return
        }
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, start, &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .moved, start + Vec2(60, 40), &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .ended, start + Vec2(60, 40), &clock), viewport: viewport)
        #expect(rig.interaction.orbit.isMoved, "the drag on empty space moved the camera")
        let before: String = rig.play.state.fingerprint
        let reset: Output = try rig.key(.resetView)
        #expect(reset.actions.isEmpty && reset.cameraChanged, "0 resets the view and sends no action")
        #expect(!rig.interaction.orbit.isMoved, "the authored view again")
        #expect(rig.play.state.fingerprint == before, "the camera never touches the play")
        // A pending turn reads in the gear's value and previews; Tab to another gear discards it without a move.
        var tab: Rig = try Rig(level: try Self.entry("rc-021").level)
        _ = try tab.focus(0)
        _ = try tab.key(.pendingDown)
        let value: String = tab.interaction.controls(state: tab.play.state).controls.first?.value ?? ""
        #expect(value.contains("pending") && value.hasSuffix("1"), "rc-021: the value reads pending −1: \(value)")
        #expect(tab.interaction.previewSettings(tab.play.state).dialSteps[0] == 15, "rc-021: the preview turns back")
        _ = try tab.key(.nextGear)
        #expect(tab.interaction.selection == 1 && tab.interaction.pending == nil, "rc-021: Tab discards the turn")
        #expect(tab.sent.isEmpty && tab.play.state.movesSpent == 0, "rc-021: choosing costs no move")
    }

    // MARK: T-R03G0206-018 — clear answers to impossible moves (US5)

    /// The checks of one refusal: its reason and cue, the table's announcement (none for `text == nil`), no retry,
    /// exactly one action sent for the intent and the fingerprint unchanged.
    static func checkRefusal(_ label: String, _ rig: Rig, before: String, sentBefore: Int, reason: RejectReason,
                             cue: RejectCue, text: String?) {
        #expect(rig.refusals.count == 1, "\(label): one refusal")
        guard let refusal = rig.refusals.last else { return }
        #expect(refusal.rejection.reason == reason, "\(label): reason \(refusal.rejection.reason)")
        #expect(refusal.rejection.cue == cue, "\(label): cue \(refusal.rejection.cue)")
        let feedbackCues: [RejectCue] = cues(refusal.feedback)
        let texts: [String] = spoken(refusal.feedback)
        if cue == .none {
            #expect(feedbackCues.allSatisfy { (c: RejectCue) -> Bool in c == .none }, "\(label): no visible cue")
        } else {
            #expect(feedbackCues.contains(cue), "\(label): the feedback carries \(cue)")
        }
        if let text {
            #expect(texts == [text], "\(label): announces \(texts)")
        } else {
            #expect(texts.isEmpty, "\(label): announces nothing")
        }
        #expect(refusal.feedback.actions.isEmpty, "\(label): never retried")
        #expect(rig.sent.count == sentBefore + 1, "\(label): one action for the intent")
        #expect(rig.play.state.fingerprint == before, "\(label): the fingerprint is unchanged")
    }

    @Test func refusalsAnnounceAndKeepTheState() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var reasons: Set<RejectReason> = []
        // 1. Budget exhausted: rc-001 (budget 8), eight keyboard turns, then a ninth.
        do {
            var rig: Rig = try Rig(level: try Self.entry("rc-001").level)
            _ = try rig.focus(0)
            for _ in 0..<rig.level.budget {
                _ = try rig.key(.pendingUp)
                _ = try rig.key(.apply)
            }
            #expect(rig.play.state.movesSpent == rig.level.budget && rig.refusals.isEmpty, "budget spent")
            let before: String = rig.play.state.fingerprint
            let sent: Int = rig.sent.count
            _ = try rig.key(.pendingUp)
            _ = try rig.key(.apply)
            Self.checkRefusal("budgetExhausted", rig, before: before, sentBefore: sent, reason: .budgetExhausted,
                              cue: .flashBudget, text: SceneAnnouncements.noMovesLeft)
            let gears: [Int?] = rig.refusals.last.map { (r: Refusal) -> [Int?] in Self.cueGears(r.feedback) } ?? []
            #expect(gears == [0], "budgetExhausted: the cue names gear 1")
            reasons.insert(.budgetExhausted)
        }
        // 2. Level ended: a twist on a solved level explains once; a late turn is refused (solved and failed texts).
        do {
            let entry: ClockCurriculumEntry = try Self.entry("rc-001")
            var rig: Rig = try Rig(level: entry.level, setup: Self.witnessActions(entry))
            #expect(rig.play.state.status == .solved, "rc-001's witness solves")
            let camera: OrbitCamera = rig.interaction.camera
            guard let twist = Self.twistStart(rig, gear: 0, camera: camera, viewport: viewport, arcs: [52],
                                              substeps: 8, offscreen: false) else {
                Issue.record("rc-001 solved: no visible ring sample")
                return
            }
            var clock: Clock = Clock()
            var texts: [String] = []
            let path: [Vec2] = Self.twistPath(start: twist.start, centre: twist.centre, sense: twist.sense,
                                              arcs: [52], substeps: 8)
            texts += Self.spoken(try rig.pointer(Self.event(1, .began, twist.start, &clock), viewport: viewport))
            for point in path {
                texts += Self.spoken(try rig.pointer(Self.event(1, .moved, point, &clock), viewport: viewport))
                #expect(rig.interaction.pending == nil, "no preview on a solved level")
            }
            let last: Vec2 = path.last ?? twist.start
            texts += Self.spoken(try rig.pointer(Self.event(1, .ended, last, &clock), viewport: viewport))
            #expect(texts == [SceneAnnouncements.solved], "the twist explains once: \(texts)")
            #expect(rig.sent.isEmpty, "the twist sends nothing")
            let before: String = rig.play.state.fingerprint
            _ = try rig.forge(.turn(dial: 0, by: 1, tick: rig.tick))
            Self.checkRefusal("levelEnded solved", rig, before: before, sentBefore: 0, reason: .levelEnded,
                              cue: .none, text: SceneAnnouncements.solved)
            // rc-001 (budget 8): eight turns that end on the start step, then a commit, fail with no moves left.
            var setup: [Action] = []
            for tick in 1...8 { setup.append(.turn(dial: 0, by: tick % 2 == 1 ? 1 : -1, tick: tick)) }
            setup.append(.commit(tick: 9))
            var ended: Rig = try Rig(level: entry.level, setup: setup)
            #expect(ended.play.state.status == .failed(.noMovesLeft), "rc-001 fails with no moves left")
            let failedBefore: String = ended.play.state.fingerprint
            _ = try ended.forge(.turn(dial: 0, by: 1, tick: ended.tick))
            Self.checkRefusal("levelEnded failed", ended, before: failedBefore, sentBefore: 0, reason: .levelEnded,
                              cue: .none, text: SceneAnnouncements.outOfMoves)
            reasons.insert(.levelEnded)
        }
        // 3, 4. Nothing to undo, nothing to redo (keyboard on a fresh rc-001).
        let empties: [(ClockKeyCommand, RejectReason, String)] = [
            (.undo, .nothingToUndo, SceneAnnouncements.nothingToUndo),
            (.redo, .nothingToRedo, SceneAnnouncements.nothingToRedo),
        ]
        for (command, reason, text) in empties {
            var rig: Rig = try Rig(level: try Self.entry("rc-001").level)
            let before: String = rig.play.state.fingerprint
            _ = try rig.key(command)
            Self.checkRefusal(reason.rawValue, rig, before: before, sentBefore: 0, reason: reason, cue: .none,
                              text: text)
            reasons.insert(reason)
        }
        // 5. Stale tick: a keyboard turn at tick 10, then one at tick 5 (the caller's timing fault).
        do {
            var rig: Rig = try Rig(level: try Self.entry("rc-001").level)
            _ = try rig.focus(0)
            rig.tick = 10
            _ = try rig.key(.pendingUp)
            _ = try rig.key(.apply)
            #expect(rig.refusals.isEmpty && rig.play.state.movesSpent == 1, "the first turn is accepted")
            let before: String = rig.play.state.fingerprint
            let sent: Int = rig.sent.count
            rig.tick = 5
            _ = try rig.key(.pendingUp)
            _ = try rig.key(.apply)
            Self.checkRefusal("staleTick", rig, before: before, sentBefore: sent, reason: .staleTick, cue: .none,
                              text: nil)
            reasons.insert(.staleTick)
        }
        // 6. Ratio out of range: Faster at rc-042's last ratio.
        do {
            var rig: Rig = try Rig(level: try Self.entry("rc-042").level)
            _ = try rig.focus(2)
            let before: String = rig.play.state.fingerprint
            _ = try rig.key(.faster)
            Self.checkRefusal("ratioOutOfRange", rig, before: before, sentBefore: 0, reason: .ratioOutOfRange,
                              cue: .lockGear, text: Self.noFasterText)
            reasons.insert(.ratioOutOfRange)
        }
        // 7, 8, 9. Forged actions: an unknown dial, a set out of range, a turn by 0.
        let forged: [(Action, RejectReason)] = [(.turn(dial: 7, by: 1, tick: 1), .unknownControl),
                                                (.set(dial: 0, step: 99, tick: 1), .stepOutOfRange),
                                                (.turn(dial: 0, by: 0, tick: 1), .invalidAmount)]
        for (action, reason) in forged {
            var rig: Rig = try Rig(level: try Self.entry("rc-001").level)
            let before: String = rig.play.state.fingerprint
            _ = try rig.forge(action)
            Self.checkRefusal(reason.rawValue, rig, before: before, sentBefore: 0, reason: reason, cue: .shakeDial,
                              text: SceneAnnouncements.notPossible)
            reasons.insert(reason)
        }
        #expect(reasons.count == 9, "one case per RejectReason: \(reasons.count)")
    }

    // MARK: T-R03G0206-020 — replay and the interaction digest

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        let fixture: Fixture = try Self.fixture.get()
        var lines: String = ""
        for spec in fixture.transcripts {
            let first: Run = try Self.run(spec, fixture: fixture)
            let second: Run = try Self.run(spec, fixture: fixture)
            #expect(first.result == second.result, "\(spec.name): the same outputs twice")
            let digest: String = RippleClockworkReplay.digest(first.level, actions: first.result.sent)
            let expected: [Action] = Self.expectedActions(spec)
            #expect(digest == RippleClockworkReplay.digest(first.level, actions: expected),
                    "\(spec.name): the replay digest of the expected actions")
            #expect(digest == spec.expect.replayDigest, "\(spec.name): the fixture's replay digest")
            #expect(first.result.fingerprint == spec.expect.fingerprint, "\(spec.name): the fixture's fingerprint")
            lines += "\(spec.name) \(first.result.fingerprint) \(digest)\n"
        }
        let hex: String = StableHash.sha256Hex(Array(lines.utf8))
        print("PROBE interaction-digest \(hex)")
        #expect(hex.count == 64)
        if Self.pinnedInteractionDigest == "RECORD" {
            Issue.record("interaction digest not pinned yet: \(hex)")
        } else {
            #expect(hex == Self.pinnedInteractionDigest, "pinned interaction digest")
        }
    }

    // MARK: R03-G17-06 T-R03G1706-019 — a command ends a sweep

    /// Twists gear 0's ring by 30 points of arc (one step at 24 points per step) without a lift and returns the
    /// finger's release. No visible ring point, an action before the release or a count other than +1 throws, so no
    /// caller passes by accident.
    static func holdTwist(_ rig: inout Rig, viewport: Vec2, clock: inout Clock) throws -> PointerEvent {
        guard let twist = twistStart(rig, gear: 0, camera: rig.interaction.camera, viewport: viewport, arcs: [30],
                                     substeps: 8, offscreen: false) else {
            throw FixtureError.missing("\(rig.level.id): no visible sample of gear 0's ring")
        }
        let path: [Vec2] = twistPath(start: twist.start, centre: twist.centre, sense: twist.sense, arcs: [30],
                                     substeps: 8)
        var outputs: [Output] = []
        outputs.append(try rig.pointer(event(1, .began, twist.start, &clock, gap: 1.0), viewport: viewport))
        for point in path { outputs.append(try rig.pointer(event(1, .moved, point, &clock), viewport: viewport)) }
        for output in outputs where !output.actions.isEmpty {
            throw FixtureError.missing("\(rig.level.id): an action before the release")
        }
        guard rig.interaction.pending == ClockPendingTurn(dial: 0, steps: 1) else {
            throw FixtureError.missing("held at \(String(describing: rig.interaction.pending)), not at +1")
        }
        return event(1, .ended, twist.end, &clock)
    }

    /// Undo while a finger holds a twist at +1: the undo is the only action, nothing stays pending, the release costs
    /// no move and the next twist acts again.
    @Test func undoDuringASweepSendsNoTurnOnRelease() throws {
        let viewport: Vec2 = Self.vec(try Self.fixture.get().viewport)
        var rig: Rig = try Rig(level: try Self.entry("rc-001").level)
        var clock: Clock = Clock()
        // One accepted turn, so the undo has something to take back.
        let first: PointerEvent = try Self.holdTwist(&rig, viewport: viewport, clock: &clock)
        _ = try rig.pointer(first, viewport: viewport)
        try #require(Self.describe(rig.sent) == ["turn 0 1 1"], "one turn sent: \(Self.describe(rig.sent))")
        try #require(rig.refusals.isEmpty, "the first turn was accepted")
        // A second twist, held at +1.
        let release: PointerEvent = try Self.holdTwist(&rig, viewport: viewport, clock: &clock)
        let undo: Output = try rig.key(.undo)
        #expect(Self.describe(undo.actions) == ["undo 2"], "the undo is the only action")
        #expect(rig.interaction.pending == nil, "nothing is pending after the undo")
        try #require(rig.refusals.isEmpty, "the undo was accepted")
        let after: String = rig.play.state.fingerprint
        let lifted: Output = try rig.pointer(release, viewport: viewport)
        #expect(lifted.actions.isEmpty, "the release after an undo sends no turn: \(Self.describe(lifted.actions))")
        #expect(rig.play.state.fingerprint == after, "the release changes nothing in the play")
        #expect(rig.interaction.pending == nil, "nothing is pending after the release")
        // The next touch turns again.
        let again: PointerEvent = try Self.holdTwist(&rig, viewport: viewport, clock: &clock)
        _ = try rig.pointer(again, viewport: viewport)
        #expect(Self.describe(rig.sent) == ["turn 0 1 1", "undo 2", "turn 0 1 3"],
                "the next twist acts: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
    }

    /// A turn set by key stays while a finger rests on another gear, Return sends it exactly once and the finger's
    /// release sends nothing.
    @Test func keyboardPendingSurvivesACommandAndApplies() throws {
        let viewport: Vec2 = Self.vec(try Self.fixture.get().viewport)
        var rig: Rig = try Rig(level: try Self.entry("rc-021").level)
        var clock: Clock = Clock()
        _ = try rig.focus(0)
        _ = try rig.key(.pendingUp)
        _ = try rig.key(.pendingUp)
        _ = try rig.key(.pendingDown)
        let set: ClockPendingTurn = ClockPendingTurn(dial: 0, steps: 1)
        try #require(rig.interaction.pending == set, "→ → ← set +1 on dial 0")
        let rest: TwistGeometry? = Self.twistStart(rig, gear: 1, camera: rig.interaction.camera, viewport: viewport,
                                                   arcs: [30], substeps: 8, offscreen: false)
        let point: Vec2 = try #require(rest?.start, "a visible point of gear 1's ring")
        _ = try rig.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
        #expect(rig.interaction.pending == set, "a resting finger keeps the turn")
        let sent: Output = try rig.key(.apply)
        #expect(Self.describe(sent.actions) == ["turn 0 1 1"], "Return sends the turn set by key")
        #expect(rig.interaction.pending == nil, "nothing is pending after Return")
        let lifted: Output = try rig.pointer(Self.event(1, .ended, point, &clock, gap: 0.05),
                                    viewport: viewport)
        #expect(lifted.actions.isEmpty, "the finger's release sends nothing")
        let empty: Output = try rig.key(.apply)
        #expect(empty.actions.isEmpty, "a second Return has nothing to send")
        #expect(Self.describe(rig.sent) == ["turn 0 1 1"], "exactly one turn: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
    }

    /// Reset view while a finger holds a twist at +1 ends the twist and keeps its count as a visible, spoken pending
    /// turn, like one set by key: the release sends nothing and Return then sends exactly one turn with that count.
    @Test func resetViewEndsTheSweepAndKeepsItsCount() throws {
        let viewport: Vec2 = Self.vec(try Self.fixture.get().viewport)
        var rig: Rig = try Rig(level: try Self.entry("rc-001").level)
        var clock: Clock = Clock()
        let release: PointerEvent = try Self.holdTwist(&rig, viewport: viewport, clock: &clock)
        let reset: Output = try rig.key(.resetView)
        #expect(reset.actions.isEmpty, "Reset view sends no action")
        let lifted: Output = try rig.pointer(release, viewport: viewport)
        #expect(lifted.actions.isEmpty, "the release sends nothing: \(Self.describe(lifted.actions))")
        #expect(rig.interaction.pending == ClockPendingTurn(dial: 0, steps: 1), "the count stays pending")
        let value: String = rig.interaction.controls(state: rig.play.state).controls.first?.value ?? ""
        #expect(value.hasSuffix(", pending +1"), "the element reads the pending turn: \(value)")
        let sent: Output = try rig.key(.apply)
        #expect(Self.describe(sent.actions) == ["turn 0 1 1"], "Return sends the count: \(Self.describe(sent.actions))")
        let empty: Output = try rig.key(.apply)
        #expect(empty.actions.isEmpty, "a second Return has nothing to send")
        #expect(Self.describe(rig.sent) == ["turn 0 1 1"], "exactly one turn: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
    }
}
