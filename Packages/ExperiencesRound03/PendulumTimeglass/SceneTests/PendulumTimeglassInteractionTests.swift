// PendulumTimeglassInteractionTests — feature R03-G19-06 T-R03G1906-014, 016, 019, 023, 028, 034, 039 (agent E)
// (FR-R03G1906-001 … 005, 007 … 012; SC-R03G1906-001 … 005, 008; spec US1 … US5, Edge Cases, Counterexamples;
// research D9, D10, D12, D13; contract specs/r03-g19-06-touch-and-spatial-interaction/contracts/interaction.md). Host
// tests of the pure input controller, the picker and the texts of Pendulum Timeglass.
//
// The expected side never asks the controller or the picker:
//   - rules and readings: `PendulumTimeglassRun` and `PendulumTimeglassPlay` of the Core, and words of the spec;
//   - `Oracle`: a two-sided ray test over the triangles of the drawn snapshot (`SceneTestGeometry`), nearest in depth,
//     else the piece whose projected triangles come nearest within 22 points. A triangle belongs to a slot by its angle
//     round the dial, to a mark by its x and to an echo by its z; part codes are not used. The time field is written
//     again: at the bed's top (y 0.10), half a tick beyond both ends, as wide as the line. It never wins a near miss.
//   - camera: π ÷ 600 rad per point, and the limits of the shared framing written out.
//
// Fixture: Fixtures/interaction-transcripts.json (version 1, sorted keys), 61 transcripts. Actions and ticks are stated
// from the spec, fingerprints and the replay digest come from a separate Python reading of the rules. A step names a
// part, never a pixel; `Rig.point` finds the pixel. Steps:
//   - {"tap": part}; {"press": slot} on the strip; {"button": "undo"} of the screen; {"key": name};
//   - {"access": [element, action]}: element "pendulum-k", "time" or "scene" (the container);
//   - {"drag": [part, dx, dy]}, with "end": "second-finger" or "cancel" (else the finger lifts), or with "during": a
//     press, key or access step that arrives while the finger is down; the finger then moves on and lifts.
// Parts: "slot-k-s", "badge-k", "pendulum-k", "mark-k", "echo-k-t", "time", "time-t", "empty". `times` holds the
// synthetic start of every step in seconds, `ticks` the wanted tick after it.
//
// Actions are text without their tick: "toggle p0 1", "undo", "redo", "restart", "commit".
import Foundation
import PendulumTimeglassCore
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreSimulation
@testable import PendulumTimeglassScene

@Suite("PendulumTimeglassInteraction")
struct PendulumTimeglassInteractionTests {
    typealias Level = PendulumTimeglassLevel
    typealias Snapshot = TimeglassSceneSnapshot
    typealias Action = PendulumTimeglassAction
    typealias Play = PendulumTimeglassPlay
    typealias Output = TimeglassInteractionOutput
    typealias Picking = PendulumTimeglassPicking
    typealias Map = PendulumTimeglassInputMap
    typealias Control = TimeglassControl
    typealias Run = PendulumTimeglassRun

    // MARK: Constants

    /// The interaction digest. "RECORD" prints the value as `PROBE pt-interaction-digest <hex>` and passes; the lead
    /// writes the value here after two equal host runs, and the test then asserts it.
    static let pinnedInteractionDigest: String =
        "d00feb3e630deedcf57c48100f4b6e7f9891a53240c2ce97674ce629d1c83ecd"
    static let phone: Vec2 = Vec2(390, 844)
    static let wide: Vec2 = Vec2(844, 390)
    static let perPoint: Double = Double.pi / 600
    static let touchRadius: Double = 22
    static let methods: [String] = ["touch", "key", "accessibility"]
    static let finished: String = "Solved \u{2014} this level is finished"
    static let impossible: String = "No schedule synchronizes this machine"
    static let notSolved: String = "Not solved yet \u{2014} "
    static let selectFirst: String = "Select a pendulum first"

    enum FixtureError: Error { case missing(String), unknown(String), refused(String) }

    // MARK: Levels

    static let entries: Result<[TimeglassCurriculumEntry], any Error> = loadEntries()

    static func loadEntries() -> Result<[TimeglassCurriculumEntry], any Error> {
        do { return .success(try PendulumTimeglassCurriculum.load().entries) } catch { return .failure(error) }
    }

    static func entry(_ id: String) throws -> TimeglassCurriculumEntry {
        for entry in try entries.get() where entry.level.id == id { return entry }
        throw FixtureError.missing(id)
    }

    /// Counterexample 1 of R03-G19-01, rebuilt (a test target cannot import another): no schedule synchronizes it.
    static func swapLevel() throws -> Level {
        try Level(id: "r03-g19-cx-swap", width: 6, pivots: [3, 2], amplitudes: [2, 2], offsets: [0, 2],
                  directions: [-1, -1], marks: [2, 1], loop: 2, startHolds: [[], []], horizon: 7, window: [4, 7],
                  budget: 4, certifiedImpossible: true)
    }

    static func level(_ id: String) throws -> Level {
        id == "r03-g19-cx-swap" ? try swapLevel() : try entry(id).level
    }

    /// A play of `id` after `texts`, every one accepted, on ticks 1, 2, …
    static func played(_ id: String, _ texts: [String]) throws -> Play {
        var play: Play = Play(level: try level(id))
        for (index, text) in texts.enumerated() {
            guard case .success = play.apply(try action(text, tick: index + 1)) else {
                throw FixtureError.refused("\(id): \(text)")
            }
        }
        return play
    }

    /// The stored witness of `id` as action texts.
    static func witness(_ id: String) throws -> [String] {
        var out: [String] = []
        for move in try entry(id).moves { out.append("toggle p\(move.pendulum) \(move.slot)") }
        return out
    }

    // MARK: Text forms

    static func text(_ action: Action) -> String {
        switch action {
        case .toggle(let pendulum, let slot, _): return "toggle \(pendulum) \(slot)"
        case .undo: return "undo"
        case .redo: return "redo"
        case .restart: return "restart"
        case .commit: return "commit"
        }
    }

    static func action(_ text: String, tick: Int) throws -> Action {
        var words: [String] = []
        for word in text.split(separator: " ") { words.append(String(word)) }
        switch words.first ?? "" {
        case "toggle":
            try #require(words.count == 3, "action \(text)")
            return .toggle(pendulum: words[1], slot: try #require(Int(words[2])), tick: tick)
        case "undo": return .undo(tick: tick)
        case "redo": return .redo(tick: tick)
        case "restart": return .restart(tick: tick)
        case "commit": return .commit(tick: tick)
        default: throw FixtureError.unknown("action \(text)")
        }
    }

    static func spoken(_ feedback: [TimeglassFeedback]) -> [String] {
        var out: [String] = []
        for case .announce(let text) in feedback { out.append(text) }
        return out
    }

    /// The visible cues: a refusal without one carries `none`.
    static func cues(_ feedback: [TimeglassFeedback]) -> [ActionRejected.Cue] {
        var out: [ActionRejected.Cue] = []
        for case .cue(let cue) in feedback where cue != .none { out.append(cue) }
        return out
    }

    static func joined(_ feedback: [TimeglassFeedback]) -> String { spoken(feedback).joined(separator: " | ") }

    // MARK: The layout, written again

    static func x(_ level: Level, _ position: Int) -> Double { Double(position) - Double(level.width - 1) / 2 }
    static func z(_ tick: Int) -> Double { 0.20 - 0.5 * Double(tick) }
    static func bob(_ level: Level, _ position: Double) -> Vec3 {
        Vec3(position - Double(level.width - 1) / 2, 0.62, 1.0)
    }

    /// The control of a part name; nil for a name of another form.
    static func control(_ name: String) -> Control? {
        let words: [Substring] = name.split(separator: "-")
        var numbers: [Int] = []
        for word in words.dropFirst() {
            guard let number = Int(word) else { return nil }
            numbers.append(number)
        }
        switch (words.first ?? "", numbers.count) {
        case ("slot", 2): return .slot(pendulum: numbers[0], slot: numbers[1])
        case ("badge", 1): return .badge(numbers[0])
        case ("pendulum", 1): return .pendulum(numbers[0])
        case ("mark", 1): return .mark(numbers[0])
        case ("echo", 2): return .echo(pendulum: numbers[0], tick: numbers[1])
        case ("time", 0), ("time", 1): return .time
        default: return nil
        }
    }

    /// The pick id of a control by the table of data-model.md §Pick ids.
    static func id(_ control: Control) -> Int {
        switch control {
        case .slot(let k, let s): return Picking.slotBase + 8 * k + s
        case .badge(let k): return Picking.badgeBase + k
        case .pendulum(let k): return Picking.pendulumBase + k
        case .mark(let k): return Picking.markBase + k
        case .echo(let k, let t): return Picking.echoBase + 128 * k + t
        case .time: return Picking.timeID
        }
    }

    /// Every control of a level.
    static func controls(_ level: Level) -> Set<Control> {
        var out: Set<Control> = [.time]
        for k in 0..<level.pendulumCount {
            out.formUnion([.badge(k), .pendulum(k), .mark(k)])
            for s in 0..<level.loop { out.insert(.slot(pendulum: k, slot: s)) }
            for t in 0...level.horizon { out.insert(.echo(pendulum: k, tick: t)) }
        }
        return out
    }

    // MARK: The ray test

    /// A camera and viewport with the matrix kept.
    struct View {
        let camera: OrbitCamera
        let viewport: Vec2
        let matrix: Mat4

        init(_ camera: OrbitCamera, _ viewport: Vec2) {
            self.camera = camera
            self.viewport = viewport
            matrix = SceneTestGeometry.viewProjection(camera, viewport)
        }

        func screen(_ p: Vec3) -> Vec2? {
            ScreenProjection.project(p, viewProjection: matrix, viewport: viewport)?.point
        }

        func ray(_ p: Vec2) -> (origin: Vec3, direction: Vec3) {
            let ndc: Vec2 = Vec2(2 * p.x / viewport.x - 1, 1 - 2 * p.y / viewport.y)
            return camera.ray(ndc: ndc, aspect: viewport.x / viewport.y)
        }

        func holds(_ p: Vec2) -> Bool { SceneTestGeometry.inside(p, viewport, margin: 2) }
    }

    /// The triangles of one part, boxed.
    struct Piece {
        var corners: [Vec3] = []
        var low: Vec3 = Vec3(1e9, 1e9, 1e9)
        var high: Vec3 = Vec3(-1e9, -1e9, -1e9)

        mutating func add(_ p: Vec3) {
            corners.append(p)
            low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
            high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
        }

        func entry(_ o: Vec3, _ d: Vec3) -> Double? {
            let pad: Vec3 = Vec3(1e-6, 1e-6, 1e-6)
            guard SceneTestGeometry.rayHitsBox(o, d, low - pad, high + pad) else { return nil }
            var best: Double?
            for k in stride(from: 0, to: corners.count, by: 3) {
                let t: Double? = SceneTestGeometry.triangleEntry(o, d, corners[k], corners[k + 1], corners[k + 2])
                if let t, t < best ?? Double.infinity { best = t }
            }
            return best
        }

        /// The distance from `p`, a point outside all of them, to the nearest projected triangle.
        func screenDistance(_ p: Vec2, _ view: View) -> Double {
            var best: Double = Double.infinity
            for k in stride(from: 0, to: corners.count, by: 3) {
                guard let a = view.screen(corners[k]), let b = view.screen(corners[k + 1]),
                      let c = view.screen(corners[k + 2]) else { continue }
                best = min(best, Self.segment(p, a, b))
                best = min(best, Self.segment(p, b, c))
                best = min(best, Self.segment(p, c, a))
            }
            return best
        }

        static func segment(_ p: Vec2, _ a: Vec2, _ b: Vec2) -> Double {
            let span: Vec2 = b - a
            let square: Double = span.dot(span)
            let u: Double = square > 0 ? min(1, max(0, (p - a).dot(span) / square)) : 0
            return (p - (a + span * u)).length
        }
    }

    /// The parts a touch may name, cut from a snapshot at rest by position alone.
    struct Oracle {
        typealias Tests = PendulumTimeglassInteractionTests
        var pieces: [Control: Piece] = [:]

        init(_ snapshot: Snapshot, _ level: Level) throws {
            for part in snapshot.parts {
                let mesh: Mesh = part.mesh
                for i in stride(from: 0, to: mesh.indices.count, by: 3) {
                    let a: Vec3 = mesh.positions[Int(mesh.indices[i])]
                    let b: Vec3 = mesh.positions[Int(mesh.indices[i + 1])]
                    let c: Vec3 = mesh.positions[Int(mesh.indices[i + 2])]
                    guard let owner = try Self.owner(part, (a + b + c) / 3, level) else { continue }
                    add([a, b, c], to: owner)
                }
            }
            // One cell per position and tick, so a point can be asked for in the band of a tick.
            let half: Double = Double(level.width) / 2
            for t in 0...level.horizon {
                let near: Double = Tests.z(t) + 0.25
                let far: Double = Tests.z(t) - 0.25
                for i in 0..<level.width {
                    let left: Double = Double(i) - half
                    let corners: [Vec3] = [Vec3(left, 0.10, near), Vec3(left + 1, 0.10, near),
                                           Vec3(left + 1, 0.10, far), Vec3(left, 0.10, far)]
                    add([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]], to: .time)
                }
            }
        }

        private mutating func add(_ corners: [Vec3], to owner: Control) {
            for p in corners { pieces[owner, default: Piece()].add(p) }
        }

        /// The part a triangle with centroid `m` belongs to; nil for bed, beam, rails, cursor and verdict.
        static func owner(_ part: TimeglassScenePart, _ m: Vec3, _ level: Level) throws -> Control? {
            let k: Int = part.index
            switch part.kind {
            case .ground, .frame, .window, .cursor, .verdict: return nil
            case .pendulum: return .pendulum(k)
            case .echoes:
                let t: Int = Int(((0.20 - m.z) / 0.5).rounded())
                try #require(t >= 0 && t <= level.horizon && abs(m.z - Tests.z(t)) < 0.13, "an echo between ticks")
                return .echo(pendulum: k, tick: t)
            case .marks:
                for j in 0..<level.pendulumCount where abs(m.x - Tests.x(level, level.marks[j])) < 0.31 {
                    return .mark(j)
                }
                throw FixtureError.missing("the mark of a badge triangle")
            case .dial:
                let dx: Double = m.x - (Double(k) - Double(level.pendulumCount - 1) / 2)
                let dz: Double = m.z - 2.40
                if (dx * dx + dz * dz).squareRoot() < 0.17 { return .badge(k) }
                let turn: Double = atan2(dx, -dz) / (2 * Double.pi) * Double(level.loop)
                return .slot(pendulum: k, slot: (Int(turn.rounded()) + level.loop) % level.loop)
            }
        }

        /// The nearest surface under `p`.
        func surface(_ p: Vec2, _ view: View) -> Control? {
            let ray: (origin: Vec3, direction: Vec3) = view.ray(p)
            var best: (control: Control, distance: Double)?
            for (control, piece) in pieces {
                guard let t = piece.entry(ray.origin, ray.direction) else { continue }
                if t < best?.distance ?? Double.infinity { best = (control, t) }
            }
            return best?.control
        }

        /// What a touch at `p` names: the nearest surface, else the nearest piece but the field within `radius` points.
        func answer(_ p: Vec2, _ view: View, radius: Double = Tests.touchRadius) -> Control? {
            if let hit = surface(p, view) { return hit }
            var best: (control: Control, distance: Double)?
            for (control, piece) in pieces where control != .time {
                let d: Double = piece.screenDistance(p, view)
                if d <= radius, d < best?.distance ?? Double.infinity { best = (control, d) }
            }
            return best?.control
        }
    }

    // MARK: Rig — the presenter's side

    struct Rig {
        typealias Tests = PendulumTimeglassInteractionTests

        let level: Level
        let cache: TimeglassSceneCache
        let tier: Int
        var play: Play
        var snapshot: Snapshot
        var present: TimeglassPresent
        var interaction: PendulumTimeglassInteraction
        var viewport: Vec2
        /// The next action tick.
        var tick: Int
        var clock: Double = 0
        var sent: [Action] = []
        var refusals: [ActionRejected.Reason] = []
        var feedback: [TimeglassFeedback] = []
        var outputs: [Output] = []
        /// Breaches of the output contract; every test that plays ends with `check()`.
        var problems: [String] = []
        private var kept: Oracle?

        init(_ id: String, after setup: [String] = [], viewport: Vec2 = Tests.phone, tier: Int = 3) throws {
            try self.init(play: try Tests.played(id, setup), viewport: viewport, tier: tier)
        }

        init(play: Play, viewport: Vec2 = Tests.phone, tier: Int = 3) throws {
            self.play = play
            self.viewport = viewport
            self.tier = tier
            level = play.level
            cache = TimeglassSceneCache(level: play.level)
            let focus: Int = PendulumTimeglassSceneCompiler.focusTick(play.level, play.schedule)
            snapshot = try cache.snapshot(schedule: play.schedule, tick: focus, tier: tier)
            present = TimeglassPresent(tick: focus)
            interaction = PendulumTimeglassInteraction(level: play.level, snapshot: snapshot, play: play,
                                                       aspect: viewport.x / viewport.y)
            tick = (play.tick ?? 0) + 1
            try #require(interaction.wantedTick == focus && interaction.selection == nil
                         && interaction.pending == nil, "\(play.level.id): the first state")
        }

        var state: TimeglassInputState { TimeglassInputState(play: play, present: present) }
        var view: View { View(interaction.camera, viewport) }
        var wanted: Int { interaction.wantedTick }
        var selected: [Int] { interaction.selection.map { [$0.pendulum, $0.slot] } ?? [] }
        var spoken: [String] { Tests.spoken(feedback) }
        var spokenText: String { Tests.joined(feedback) }

        func check(_ sourceLocation: SourceLocation = #_sourceLocation) {
            #expect(problems.isEmpty, "\(level.id): \(problems)", sourceLocation: sourceLocation)
        }

        /// Draws the play at the wanted tick, at rest.
        mutating func draw() throws {
            guard snapshot.schedule != play.schedule || snapshot.tick != wanted || present.share != 0 else { return }
            snapshot = try cache.snapshot(schedule: play.schedule, tick: wanted, tier: tier)
            present = TimeglassPresent(tick: wanted)
            kept = nil
        }

        mutating func oracle() throws -> Oracle {
            if let kept { return kept }
            let made: Oracle = try Oracle(snapshot, level)
            kept = made
            return made
        }

        // MARK: Points

        /// A visible point of `name`: the projected triangle centre nearest the middle of the part that the ray test
        /// names as the part, with the point `room` away inside the view too.
        mutating func point(_ name: String, room: Vec2 = Vec2(0, 0)) throws -> Vec2 {
            if name == "empty" { return try emptyPoint(room: room) }
            let oracle: Oracle = try self.oracle()
            let view: View = self.view
            guard let control = Tests.control(name) else { throw FixtureError.unknown("part \(name)") }
            let piece: Piece = try #require(oracle.pieces[control], "\(level.id): no part \(name)")
            let words: [Substring] = name.split(separator: "-")
            let band: Int? = control == .time && words.count == 2 ? Int(words[1]) : nil
            let middle: Vec2 = view.screen((piece.low + piece.high) / 2) ?? Vec2(0, 0)
            var found: [(point: Vec2, away: Double)] = []
            for i in stride(from: 0, to: piece.corners.count, by: 3) {
                let centre: Vec3 = (piece.corners[i] + piece.corners[i + 1] + piece.corners[i + 2]) / 3
                if let band, abs(centre.z - Tests.z(band)) > 0.25 { continue }
                guard let p = view.screen(centre), view.holds(p), view.holds(p + room) else { continue }
                found.append((p, (p - middle).length))
            }
            found.sort { $0.away < $1.away }
            for candidate in found where oracle.surface(candidate.point, view) == control { return candidate.point }
            throw FixtureError.missing("\(level.id): a visible point of \(name)")
        }

        /// A point more than 24 points from every part and off the field, with room for a drag of `room`.
        mutating func emptyPoint(room: Vec2 = Vec2(0, 0)) throws -> Vec2 {
            let oracle: Oracle = try self.oracle()
            let view: View = self.view
            for i in 0..<289 {
                let p: Vec2 = Vec2(20 + (viewport.x - 40) * Double(i % 17) / 16,
                                   20 + (viewport.y - 40) * Double(i / 17) / 16)
                if view.holds(p + room), oracle.answer(p, view, radius: 24) == nil { return p }
            }
            throw FixtureError.missing("\(level.id): an empty point")
        }

        // MARK: Input

        @discardableResult
        mutating func touch(_ phase: PointerPhase, _ p: Vec2, id: Int = 1, gap: Double = 0.02) throws -> Output {
            clock += gap
            let event: PointerEvent = PointerEvent(id: id, phase: phase, location: p, timestamp: clock)
            let output: Output = interaction.handle(event, viewport: viewport, snapshot: snapshot, state: state,
                                                    tick: tick)
            if !output.actions.isEmpty { problems.append("a touch sent \(output.actions)") }
            return try settle(output)
        }

        mutating func tap(_ p: Vec2, gap: Double = 1) throws {
            try touch(.began, p, gap: gap)
            try touch(.ended, p, gap: 0.05)
        }

        mutating func tap(_ name: String) throws { try tap(try point(name)) }

        /// Moves the finger from `from` by `delta` in moves of at most 12 points.
        mutating func move(_ from: Vec2, by delta: Vec2, id: Int = 1) throws {
            let count: Int = max(1, Int((delta.length / 12).rounded(.up)))
            for i in 1...count { try touch(.moved, from + delta * (Double(i) / Double(count)), id: id) }
        }

        /// A drag of one finger; `release` false leaves it down.
        mutating func drag(_ from: Vec2, by delta: Vec2, release: Bool = true, gap: Double = 1) throws {
            try touch(.began, from, gap: gap)
            try move(from, by: delta)
            if release { try touch(.ended, from + delta) }
        }

        @discardableResult
        mutating func command(_ command: TimeglassKeyCommand) throws -> Output {
            try settle(interaction.command(command, state: state, tick: tick))
        }

        @discardableResult
        mutating func access(_ action: ControlAction, _ id: Int) throws -> Output {
            try settle(interaction.accessibility(action, control: id, state: state, tick: tick))
        }

        @discardableResult
        mutating func settle(_ output: Output) throws -> Output {
            outputs.append(output)
            feedback += output.feedback
            if output.actions.count > 1 { problems.append("\(output.actions.count) actions") }
            if output.selection != interaction.selection || output.pending != interaction.pending
                || output.wantedTick != interaction.wantedTick {
                problems.append("output \(outputs.count) is not the controller's state")
            }
            if wanted < 0 || wanted > level.horizon { problems.append("tick \(wanted)") }
            for action in output.actions { try send(action) }
            try draw()
            return output
        }

        /// Applies `action` once and reports the outcome to the controller.
        mutating func send(_ action: Action) throws {
            if action.tick != tick { problems.append("an action at tick \(action.tick), not \(tick)") }
            sent.append(action)
            tick += 1
            switch play.apply(action) {
            case .success: feedback += interaction.accepted(action, play: play)
            case .failure(let rejection):
                refusals.append(rejection.reason)
                feedback += interaction.rejected(rejection, action: action, play: play)
            }
        }

        mutating func select(_ k: Int) throws {
            for _ in 0..<level.pendulumCount where interaction.selection?.pendulum != k { try command(.nextPendulum) }
            try #require(interaction.selection?.pendulum == k, "\(level.id): pendulum \(k)")
        }

        mutating func show(_ t: Int) throws {
            for _ in 0..<level.horizon where wanted != t { try command(.moveTick(t > wanted ? 1 : -1)) }
            try #require(wanted == t && snapshot.tick == t, "\(level.id): tick \(t)")
        }

        // MARK: Fixture steps

        mutating func run(_ step: Step) throws {
            switch step {
            case .tap(let part): try tap(try point(part), gap: 0)
            case .press(let slot): try command(.toggleSlot(slot))
            case .button(let name):
                try #require(name == "undo", "button \(name)")
                try command(Map.history.undo)
            case .key(let name):
                let key: Tests.Key = try #require(Tests.keys[name], "key \(name)")
                let found: TimeglassKeyCommand? = SceneKeyBinding<TimeglassKeyCommand>.command(
                    in: Map.bindings, input: key.input, modifiers: key.modifiers)
                try command(try #require(found, "no command for \(name)"))
            case .access(let element, let name): try run(access: name, on: element)
            case .drag(let part, let by, let end, let during):
                let from: Vec2 = try point(part, room: by)
                try drag(from, by: by, release: false, gap: 0)
                var last: Vec2 = from + by
                if let during {
                    try run(during.step)
                    let more: Vec2 = by * 0.5
                    try move(last, by: more)
                    last = last + more
                }
                switch end {
                case .lift: try touch(.ended, last)
                case .cancel: try settle(interaction.cancel())
                case .secondFinger:
                    let other: Vec2 = Vec2(viewport.x - last.x, last.y + 60)
                    try touch(.began, other, id: 2)
                    try touch(.moved, last + Vec2(1, 0))
                    try touch(.ended, last)
                    try touch(.ended, other, id: 2)
                }
            }
        }

        mutating func run(access name: String, on element: String) throws {
            if element == "scene" {
                // The container's custom action: `SceneInteractionView` sends it as the reset command.
                try #require(name == SceneHistoryCommand.resetViewTitle, "scene action \(name)")
                try command(Map.history.resetView)
                return
            }
            let control: Control = try #require(Tests.control(element), "element \(element)")
            switch name {
            case "activate": try access(.activate, Tests.id(control))
            case "increment": try access(.increment, Tests.id(control))
            case "decrement": try access(.decrement, Tests.id(control))
            default:
                // Only an action that the element offers now can be chosen.
                let offered: [ObjectControl] = Map.controls(level: level, play: play, selection: interaction.selection,
                                                            wantedTick: wanted)
                let own: ObjectControl? = offered.first { $0.id == Tests.id(control) }
                try #require(own?.actions.contains(name) == true, "\(element) does not offer \(name)")
                try access(.named(name), Tests.id(control))
            }
        }
    }

    // MARK: The fixture

    struct Key: Sendable {
        let input: String
        let modifiers: SceneKeyModifiers
    }

    static let keys: [String: Key] = [
        "tab": Key(input: "\t", modifiers: []), "shift-tab": Key(input: "\t", modifiers: [.shift]),
        "up": Key(input: SceneKeyInput.upArrow, modifiers: []),
        "down": Key(input: SceneKeyInput.downArrow, modifiers: []),
        "right": Key(input: SceneKeyInput.rightArrow, modifiers: []),
        "left": Key(input: SceneKeyInput.leftArrow, modifiers: []),
        "shift-right": Key(input: SceneKeyInput.rightArrow, modifiers: [.shift]),
        "shift-left": Key(input: SceneKeyInput.leftArrow, modifiers: [.shift]),
        "return": Key(input: "\r", modifiers: []), "escape": Key(input: SceneKeyInput.escape, modifiers: []),
        "undo": Key(input: "z", modifiers: [.command]), "redo": Key(input: "z", modifiers: [.shift, .command]),
        "restart": Key(input: "r", modifiers: [.command]), "space": Key(input: " ", modifiers: []),
        "0": Key(input: "0", modifiers: []),
    ]

    enum DragEnd: String, Sendable { case lift, cancel, secondFinger = "second-finger" }

    /// Holds a step inside another one.
    final class StepBox: Sendable {
        let step: Step
        init(_ step: Step) { self.step = step }
    }

    enum Step: Decodable, Sendable {
        case tap(String), press(Int), button(String), key(String)
        case access(String, String)
        case drag(String, Vec2, DragEnd, StepBox?)

        struct AnyKey: CodingKey {
            let stringValue: String
            var intValue: Int? { nil }
            init(stringValue: String) { self.stringValue = stringValue }
            init?(intValue: Int) { nil }
        }

        init(from decoder: any Decoder) throws {
            let box: KeyedDecodingContainer<AnyKey> = try decoder.container(keyedBy: AnyKey.self)
            var names: [String] = []
            for key in box.allKeys { names.append(key.stringValue) }
            names.sort()
            func key(_ name: String) -> AnyKey { AnyKey(stringValue: name) }
            switch names {
            case ["tap"]: self = .tap(try box.decode(String.self, forKey: key("tap")))
            case ["press"]: self = .press(try box.decode(Int.self, forKey: key("press")))
            case ["button"]: self = .button(try box.decode(String.self, forKey: key("button")))
            case ["key"]: self = .key(try box.decode(String.self, forKey: key("key")))
            case ["access"]:
                let words: [String] = try box.decode([String].self, forKey: key("access"))
                guard words.count == 2 else { throw FixtureError.unknown("access \(words)") }
                self = .access(words[0], words[1])
            case ["drag"], ["drag", "end"], ["drag", "during"]:
                var list: any UnkeyedDecodingContainer = try box.nestedUnkeyedContainer(forKey: key("drag"))
                let part: String = try list.decode(String.self)
                let dx: Double = try list.decode(Double.self)
                let dy: Double = try list.decode(Double.self)
                let word: String = try box.decodeIfPresent(String.self, forKey: key("end")) ?? "lift"
                guard list.isAtEnd, let end = DragEnd(rawValue: word) else {
                    throw FixtureError.unknown("drag \(word)")
                }
                let inner: Step? = try box.decodeIfPresent(Step.self, forKey: key("during"))
                if case .drag? = inner { throw FixtureError.unknown("a drag inside a drag") }
                if case .tap? = inner { throw FixtureError.unknown("a tap inside a drag") }
                self = .drag(part, Vec2(dx, dy), end, inner.map { StepBox($0) })
            default: throw FixtureError.unknown("step \(names)")
            }
        }
    }

    struct Transcript: Decodable, Sendable {
        let id: String
        let method: String
        let level: String
        let viewport: [Double]
        let steps: [Step]
        let times: [Double]
        let actions: [String]
        let ticks: [Int]
        let fingerprint: String
    }

    struct Fixture: Decodable, Sendable {
        let version: Int
        let transcripts: [Transcript]
        let digest: String
    }

    static let fixture: Result<Fixture, any Error> = loadFixture()

    static func loadFixture() -> Result<Fixture, any Error> {
        guard let url = Bundle.module.url(forResource: "interaction-transcripts", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            return .failure(FixtureError.missing("interaction-transcripts.json"))
        }
        do {
            let made: Fixture = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
            guard made.version == 1 else { throw FixtureError.unknown("version \(made.version)") }
            return .success(made)
        } catch { return .failure(error) }
    }

    static func transcripts(_ method: String) throws -> [Transcript] {
        try fixture.get().transcripts.filter { $0.method == method }
    }

    struct Played {
        let rig: Rig
        let ticks: [Int]
        var actions: [String] {
            var out: [String] = []
            for action in rig.sent { out.append(PendulumTimeglassInteractionTests.text(action)) }
            return out
        }
    }

    /// Plays a transcript from the level's start in the authored view.
    static func play(_ spec: Transcript) throws -> Played {
        try #require(spec.viewport.count == 2 && spec.steps.count == spec.times.count)
        var rig: Rig = try Rig(spec.level, viewport: Vec2(spec.viewport[0], spec.viewport[1]))
        var ticks: [Int] = []
        for (step, time) in zip(spec.steps, spec.times) {
            try #require(time > rig.clock + 0.5, "\(spec.id): the times of two steps overlap")
            rig.clock = time
            try rig.run(step)
            ticks.append(rig.wanted)
        }
        return Played(rig: rig, ticks: ticks)
    }

    /// Plays `spec` and compares it with its own expected lists.
    @discardableResult
    static func verify(_ spec: Transcript) throws -> Played {
        let played: Played = try play(spec)
        let tag: String = "\(spec.id) \(spec.method)"
        #expect(played.actions == spec.actions, "\(tag)")
        #expect(played.ticks == spec.ticks, "\(tag)")
        #expect(played.rig.play.fingerprint == spec.fingerprint, "\(tag)")
        #expect(played.rig.refusals.isEmpty && played.rig.interaction.pending == nil, "\(tag)")
        played.rig.check()
        return played
    }

    // MARK: - T-014 The frame

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.version == 1 && fixture.transcripts.count == 61)
        var counts: [String: Int] = [:]
        var names: Set<String> = []
        var ids: [String: Set<String>] = [:]
        for spec in fixture.transcripts {
            counts[spec.method, default: 0] += 1
            #expect(names.insert(spec.id + " " + spec.method).inserted, "\(spec.id) twice")
            ids[spec.method, default: []].insert(spec.id)
            #expect(spec.viewport == [390, 844] && spec.id.hasPrefix(spec.level + "/"), "\(spec.id)")
            #expect(!spec.steps.isEmpty && spec.steps.count == spec.times.count, "\(spec.id)")
            #expect(spec.steps.count == spec.ticks.count, "\(spec.id)")
            for (index, time) in spec.times.enumerated() where index > 0 {
                #expect(time > spec.times[index - 1], "\(spec.id): times rise")
            }
            let horizon: Int = try Self.level(spec.level).horizon
            for tick in spec.ticks { #expect((0...horizon).contains(tick), "\(spec.id)") }
            // The stated fingerprint is that of the stated actions, by the Core alone.
            #expect(try Self.played(spec.level, spec.actions).fingerprint == spec.fingerprint, "\(spec.id)")
        }
        #expect(counts == ["touch": 20, "key": 20, "accessibility": 20, "mixed": 1])
        #expect(ids["touch"] == ids["key"] && ids["touch"] == ids["accessibility"])
        let bad: [String] = ["{\"swipe\":\"time\"}", "{\"tap\":\"time\",\"key\":\"tab\"}", "{\"drag\":[\"time\",1]}",
                             "{\"drag\":[\"time\",1,0],\"end\":\"later\"}", "{}"]
        for text in bad {
            #expect(throws: (any Error).self) { try JSONDecoder().decode(Step.self, from: Data(text.utf8)) }
        }
        #expect(throws: FixtureError.self) { try Self.level("pt-999") }
    }

    struct Facts {
        let id: String
        let counts: [Int]
        let window: [Int]
        let budget: Int
        let locked: [Int]
        let first: Int
        let holds: [[Int]]
        let moves: [[Int]]
    }

    /// The table of tasks.md §Fixtures; pt-081 has 9 toggles, not listed there.
    static let facts: [Facts] = [
        Facts(id: "pt-001", counts: [1, 2, 10], window: [10, 10], budget: 6, locked: [], first: 10, holds: [[], []],
              moves: [[0, 0], [0, 1]]),
        Facts(id: "pt-003", counts: [1, 3, 10], window: [10, 10], budget: 5, locked: [], first: 10,
              holds: [[0], [], [0]], moves: [[0, 1]]),
        Facts(id: "pt-013", counts: [1, 2, 6], window: [6, 6], budget: 5, locked: [], first: 6, holds: [[0], []],
              moves: [[0, 1]]),
        Facts(id: "pt-021", counts: [2, 4, 5], window: [5, 5], budget: 6, locked: [1], first: 5,
              holds: [[0, 1], [], [0], [1]], moves: [[0, 1], [0, 3]]),
        Facts(id: "pt-032", counts: [2, 3, 5], window: [5, 5], budget: 6, locked: [0], first: 4,
              holds: [[1], [1], []], moves: [[1, 0], [1, 1]]),
        Facts(id: "pt-033", counts: [2, 3, 5], window: [5, 5], budget: 6, locked: [0], first: 5,
              holds: [[0], [0], []], moves: [[1, 0], [1, 1]]),
        Facts(id: "pt-041", counts: [2, 3, 10], window: [10, 10], budget: 6, locked: [], first: 10,
              holds: [[1], [0, 1], [0, 1]], moves: [[0, 1], [0, 2], [1, 0]]),
        Facts(id: "pt-049", counts: [2, 4, 8], window: [7, 8], budget: 6, locked: [], first: 7,
              holds: [[], [0, 1], [0, 1], [0, 1]], moves: [[0, 0], [1, 0], [1, 3]]),
        Facts(id: "pt-053", counts: [2, 3, 5], window: [3, 5], budget: 6, locked: [], first: 3,
              holds: [[0], [1], [0]], moves: [[0, 1], [1, 0], [1, 2]]),
        Facts(id: "pt-058", counts: [2, 3, 6], window: [5, 6], budget: 7, locked: [], first: 1,
              holds: [[], [0, 1], []], moves: [[0, 0], [0, 2], [1, 0], [1, 2]]),
        Facts(id: "pt-081", counts: [4, 4, 5], window: [5, 5], budget: 11, locked: [3], first: 5,
              holds: [[0, 1], [0, 3], [2], [0, 3]], moves: []),
    ]

    @Test func levelFactsMatchTheFixture() throws {
        for facts in Self.facts {
            let entry: TimeglassCurriculumEntry = try Self.entry(facts.id)
            let level: Level = entry.level
            #expect([level.pendulumCount, level.loop, level.horizon] == facts.counts, "\(facts.id)")
            #expect(level.window == facts.window && level.budget == facts.budget, "\(facts.id)")
            #expect(level.locked == facts.locked && level.startHolds == facts.holds, "\(facts.id)")
            #expect(PendulumTimeglassSceneCompiler.focusTick(level, level.startSchedule) == facts.first, "\(facts.id)")
            var moves: [[Int]] = []
            for move in entry.moves { moves.append([move.pendulum, move.slot]) }
            if facts.moves.isEmpty { #expect(moves.count == 9, "\(facts.id)") } else {
                #expect(moves == facts.moves, "\(facts.id)")
            }
        }
        #expect(Run.physicalJudge(try Self.level("pt-032"), try Self.level("pt-032").startSchedule)
                == .contact(tick: 4, first: 0, second: 1))
        let swap: Level = try Self.swapLevel()
        #expect(swap.certifiedImpossible && Run.judge(swap, swap.startSchedule) == .impossible)
    }

    static let settingNames: [String] = ["stepTravel", "touchRadius", "highlightGain", "contrastGain", "turnRest",
                                         "cutGap"]
    static let standardValues: [Double] = [24, 22, 0.2, 0.8, 6, 10]

    static func settings(_ v: [Double]) throws -> TimeglassInputSettings {
        try TimeglassInputSettings(stepTravel: v[0], touchRadius: v[1], highlightGain: v[2], contrastGain: v[3],
                                   turnRest: Int(v[4]), cutGap: Int(v[5]))
    }

    /// The refusal of `v`, nil when it is accepted.
    static func refusal(_ v: [Double]) throws -> TimeglassInputError? {
        do {
            _ = try settings(v)
            return nil
        } catch {
            return try #require(error as? TimeglassInputError)
        }
    }

    @Test func inputSettingsRefuseOutOfRange() throws {
        let standard: TimeglassInputSettings = TimeglassInputSettings.standard
        #expect(try Self.settings(Self.standardValues) == standard)
        #expect(standard.twist.stepTravel == 24 && standard.twist.touchRadius == 22)
        #expect(standard.twist.highlightGain == 0.2 && standard.contrastGain == 0.8)
        #expect(standard.turnRest == 6 && standard.cutGap == 10)
        let low: [Double] = [7.999, 21.999, -0.001, 0.199, 5, 9]
        let high: [Double] = [64.001, 44.001, 1.001, 1.001, 61, 61]
        for i in 0..<6 {
            var values: [Double] = [low[i], high[i]]
            if i < 4 { values += [Double.infinity, -Double.infinity, Double.nan] }
            for value in values {
                var v: [Double] = Self.standardValues
                v[i] = value
                let refused: TimeglassInputError = try #require(try Self.refusal(v),
                                                                "\(Self.settingNames[i]) \(value) accepted")
                #expect(refused.reasonCode == "r3-g19.input")
                guard case .setting(let name, let found) = refused else { continue }
                #expect(name == Self.settingNames[i], "\(name)")
                #expect(value.isNaN ? found.isNaN : found == value, "\(name) \(found)")
            }
            // With a later bad value too, the first one is named.
            for later in (i + 1)..<max(6, i + 1) {
                var v: [Double] = Self.standardValues
                v[i] = high[i]
                v[later] = high[later]
                #expect(try Self.refusal(v) == .setting(name: Self.settingNames[i], value: high[i]))
            }
        }
        // The ends of the ranges are allowed; the contrast gain may equal the gain.
        #expect(try Self.refusal([8, 22, 0, 0, 6, 10]) == nil)
        #expect(try Self.refusal([64, 44, 1, 1, 60, 60]) == nil)
        #expect(try Self.refusal([24, 22, 0.6, 0.5, 6, 10]) == .setting(name: "contrastGain", value: 0.5))
    }

    @Test func gainFollowsIncreaseContrast() throws {
        #expect(TimeglassInputSettings.standard.gain(increaseContrast: false) == 0.2)
        #expect(TimeglassInputSettings.standard.gain(increaseContrast: true) == 0.8)
        let other: TimeglassInputSettings = try Self.settings([24, 22, 0.3, 0.6, 6, 10])
        #expect(other.gain(increaseContrast: false) == 0.3 && other.gain(increaseContrast: true) == 0.6)
    }

    // MARK: - T-016 Pickables and targets

    @Test func pickIdsAreDisjoint() {
        var slots: [Int] = []
        var echoes: [Int] = []
        var badges: [Int] = []
        var pendulums: [Int] = []
        var marks: [Int] = []
        for k in 0..<4 {
            for s in 0..<8 { slots.append(Picking.slotBase + 8 * k + s) }
            for t in 0...120 { echoes.append(Picking.echoBase + 128 * k + t) }
            badges.append(Picking.badgeBase + k)
            pendulums.append(Picking.pendulumBase + k)
            marks.append(Picking.markBase + k)
        }
        let sizes: [Int] = [slots.count, badges.count, pendulums.count, marks.count, echoes.count]
        #expect(sizes == [32, 4, 4, 4, 484])
        var all: [Int] = [Picking.timeID, Picking.blockerID]
        for block in [slots, badges, pendulums, marks, echoes] { all += block }
        #expect(all.count == 530 && Set(all).count == all.count, "two blocks share an id")
        #expect(all.allSatisfy { $0 >= 0 })
    }

    /// The box and the number of the vertices that a triangle of a mesh pickable uses, and its triangles.
    static func used(_ pickable: Pickable) throws -> (piece: Piece, vertices: Int) {
        guard case .mesh(let mesh) = pickable.shape else { throw FixtureError.unknown("shape of \(pickable.id)") }
        var piece: Piece = Piece()
        for index in mesh.indices { piece.add(mesh.positions[Int(index)]) }
        return (piece, Set(mesh.indices).count)
    }

    @Test func pickablesCoverEveryPiece() throws {
        var most: Int = 0
        var bytes: Int = 0
        for entry in try Self.entries.get() {
            let rig: Rig = try Rig(play: Play(level: entry.level))
            let oracle: Oracle = try Oracle(rig.snapshot, rig.level)
            let pickables: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level, present: rig.present)
            var expected: [Int: Control] = [:]
            for control in Self.controls(rig.level) { expected[Self.id(control)] = control }
            var ids: [Int] = []
            var vertices: Int = 0
            for pickable in pickables {
                ids.append(pickable.id)
                let own: (piece: Piece, vertices: Int) = try Self.used(pickable)
                vertices += own.vertices
                guard let control = expected[pickable.id], let piece = oracle.pieces[control] else {
                    Issue.record("\(rig.level.id): pickable \(pickable.id) names no part")
                    continue
                }
                let gap: Double = max((own.piece.low - piece.low).length, (own.piece.high - piece.high).length)
                #expect(gap < 1e-6, "\(rig.level.id) \(control): off by \(gap)")
                if control != .time {
                    #expect(own.piece.corners.count == piece.corners.count, "\(rig.level.id) \(control): triangles")
                }
            }
            #expect(ids == expected.keys.sorted(), "\(rig.level.id): every part once, in id order")
            most = max(most, ids.count)
            bytes = max(bytes, vertices * MemoryLayout<Vec3>.stride)
        }
        print("PROBE pt-pickables most \(most) vertex-bytes \(bytes)")
        #expect(most <= 77)
    }

    @Test func failedCodesGiveAWholePart() throws {
        var rig: Rig = try Rig("pt-041")
        let slot: Vec2 = try rig.point("slot-0-1")
        let real: Snapshot = rig.snapshot
        var parts: [TimeglassScenePart] = []
        for part in real.parts {
            let isForged: Bool = part.kind == .dial && part.index == 0
            parts.append(isForged ? TimeglassScenePart(kind: .dial, index: 0, role: part.role, mesh: part.mesh,
                                                       records: "forged") : part)
        }
        let forged: Snapshot = Snapshot(
            levelFingerprint: real.levelFingerprint, schedule: real.schedule, tick: real.tick, tier: real.tier,
            detailTier: real.detailTier, parts: parts, echoes: real.echoes, pendulums: real.pendulums,
            verdict: real.verdict, readout: real.readout, judgement: real.judgement, vertexCount: real.vertexCount,
            drawCalls: real.drawCalls, boundsCentre: real.boundsCentre, boundsRadius: real.boundsRadius)
        let pickables: [Pickable] = Picking.pickables(forged, level: rig.level, present: rig.present)
        let ids: [Int] = pickables.map(\.id)
        #expect(Set(ids).count == ids.count, "an id twice makes the picker refuse")
        for s in 0..<rig.level.loop {
            #expect(!ids.contains(Picking.slotBase + s) && ids.contains(Picking.slotBase + 8 + s), "slot \(s)")
        }
        let pick: TimeglassPick = Picking.pick(at: slot, viewport: rig.viewport, camera: rig.interaction.camera,
                                               pickables: pickables, level: rig.level, touchRadius: Self.touchRadius)
        guard case .control(let control, _) = pick else {
            Issue.record("the dial is not picked: \(pick)")
            return
        }
        #expect(control == .badge(0) || control == .pendulum(0), "\(control)")
        rig.snapshot = forged
        try rig.tap(slot)
        #expect(rig.selected == [0, 0] && rig.sent.isEmpty, "the pendulum, no slot chosen")
        rig.check()
    }

    @Test func targetsOfEveryPick() throws {
        for id in ["pt-001", "pt-021", "pt-081"] {
            let level: Level = try Self.level(id)
            for control in Self.controls(level) {
                let target: TwistTarget<Control> = Picking.target(.control(control, point: Vec3(0, 0, 0)), level: level)
                switch control {
                case .time, .echo: #expect(target == .control(control, twist: nil, limit: level.horizon), "\(control)")
                case .slot, .badge, .pendulum, .mark: #expect(target == .selectable(control), "\(control)")
                }
            }
            #expect(Picking.target(.blocker, level: level) == .blocker)
            #expect(Picking.target(.none, level: level) == .empty)
        }
    }

    // MARK: - T-019 US1: toggles and the strip

    @Test func touchTranscripts() throws {
        let specs: [Transcript] = try Self.transcripts("touch")
        try #require(specs.count == 20)
        for spec in specs { try Self.verify(spec) }
    }

    @Test func stripPressSendsOneToggle() throws {
        var rig: Rig = try Rig("pt-001")
        let start: Play = rig.play
        try rig.tap("pendulum-0")
        #expect(rig.sent.isEmpty && rig.selected == [0, 0])
        let output: Output = try rig.command(.toggleSlot(0))
        #expect(output.actions == [.toggle(pendulum: "p0", slot: 0, tick: 1)])
        let toggle: TimeglassToggle = TimeglassToggle(pendulum: 0, slot: 0)
        let after: TimeglassSchedule = try #require(Run.applied(rig.level, start.schedule, toggle))
        #expect(rig.play.schedule == after && rig.play.edits == 1 && after.holds == [[0], []])
        #expect(rig.snapshot.schedule == after)
        let once: Rig = rig
        try rig.command(.toggleSlot(0))
        #expect(rig.play.schedule == start.schedule && rig.play.edits == 2, "pressed again")
        rig.check()
        rig = once
        try rig.command(.undo)
        #expect(rig.play.schedule == start.schedule && rig.play.edits == 0, "undone")
        #expect(rig.play.fingerprint == start.fingerprint)
        rig.check()
    }

    @Test func toggleKeepsTheShownTick() throws {
        for id in ["pt-001", "pt-021", "pt-041", "pt-081"] {
            var rig: Rig = try Rig(id)
            try rig.select(0)
            for t in [0, 2, rig.level.horizon] {
                try rig.show(t)
                for command in [TimeglassKeyCommand.toggleSlot(1), .undo, .redo, .restart] {
                    try rig.command(command)
                    #expect(rig.wanted == t, "\(id): \(command) at tick \(t)")
                }
            }
            #expect(rig.sent.count == 12 && rig.refusals.isEmpty)
            rig.check()
        }
    }

    @Test func witnessesEndSolved() throws {
        for (id, count) in [("pt-001", 2), ("pt-021", 2), ("pt-041", 3), ("pt-081", 9)] {
            var rig: Rig = try Rig(id)
            let entry: TimeglassCurriculumEntry = try Self.entry(id)
            for move in entry.moves {
                try rig.select(move.pendulum)
                try rig.command(.toggleSlot(move.slot))
                #expect(rig.selected == [move.pendulum, move.slot], "\(id): the pressed slot is chosen")
            }
            #expect(rig.play.edits == count && rig.sent.count == count, "\(id)")
            #expect(rig.play.schedule == entry.target && rig.play.outcome == .open, "\(id)")
            try rig.command(.check)
            #expect(rig.play.outcome == .solved && rig.refusals.isEmpty, "\(id)")
            rig.check()
        }
    }

    @Test func stripContentOfEveryLevel() throws {
        var pendulums: Int = 0
        var slots: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            let play: Play = Play(level: level)
            #expect(Map.strip(level: level, play: play, selection: nil, wantedTick: 0) == nil)
            for k in 0..<level.pendulumCount {
                pendulums += 1
                slots += level.loop
                for t in 0...level.horizon {
                    let chosen: Int = t % level.loop
                    let strip: TimeglassStrip = try #require(Map.strip(
                        level: level, play: play, selection: TimeglassSelection(pendulum: k, slot: chosen),
                        wantedTick: t))
                    var expected: [[Int]] = []
                    var found: [[Int]] = []
                    for s in 0..<level.loop {
                        let held: Bool = level.startHolds[s].contains(k)
                        let next: Bool = t < level.horizon && s == t % level.loop
                        expected.append([s, held ? 1 : 0, next ? 1 : 0, s == chosen ? 1 : 0])
                    }
                    for slot in strip.slots {
                        found.append([slot.slot, slot.isHeld ? 1 : 0, slot.isNext ? 1 : 0, slot.isChosen ? 1 : 0])
                    }
                    #expect(found == expected, "\(level.id) pendulum \(k) tick \(t)")
                    let title: String = "Pendulum \(k)" + (level.locked.contains(k) ? ", locked" : "")
                    #expect(strip.title == title && strip.hasEarlier == (t > 0), "\(level.id) \(k) \(t)")
                    #expect(strip.hasLater == (t < level.horizon), "\(level.id) \(k) \(t)")
                }
            }
        }
        #expect(pendulums == 236 && slots == 881)
    }

    // MARK: - T-023 US2: the scrub

    @Test func scrubFollowsTheFinger() throws {
        let names: [String] = ["time", "echo-0-2"]
        for name in names {
            var rig: Rig = try Rig("pt-021")
            try rig.show(2)
            let print: String = rig.play.fingerprint
            let from: Vec2 = try rig.point(name)
            // (total points from the touch-down, tick)
            let path: [(Double, Int)] = [(48, 4), (0, 2), (72, 5), (400, 5), (48, 4), (-48, 0), (-300, 0), (24, 3)]
            try rig.touch(.began, from, gap: 1)
            #expect(rig.wanted == 2 && rig.interaction.pending == nil, "\(name): touch-down")
            var last: Double = 0
            for (offset, tick) in path {
                try rig.move(from + Vec2(last, 0), by: Vec2(offset - last, 0))
                last = offset
                #expect(rig.wanted == tick, "\(name): \(offset) points")
                #expect(rig.interaction.pending?.start == 2 && rig.interaction.pending?.tick == tick, "\(name)")
            }
            try rig.touch(.ended, from + Vec2(last, 0))
            #expect(rig.wanted == 3 && rig.interaction.pending == nil && rig.selected.isEmpty, "\(name): let go")
            #expect(rig.sent.isEmpty && rig.play.fingerprint == print, "\(name)")
            rig.check()
        }
        // Behind the machine later still lies to the right.
        var rig: Rig = try Rig("pt-021")
        try rig.show(2)
        try rig.drag(try rig.emptyPoint(), by: Vec2(500, 0))
        let yaw: Double = rig.interaction.orbit.yaw
        #expect(yaw > 2.9, "yaw \(yaw)")
        let start: Vec2 = try #require(rig.view.screen(Vec3(0, 0.10, Self.z(0))))
        let end: Vec2 = try #require(rig.view.screen(Vec3(0, 0.10, Self.z(5))))
        #expect(end.x < start.x, "the time axis runs to the left here")
        try rig.drag(try rig.point("time"), by: Vec2(48, 0))
        #expect(rig.wanted == 4 && rig.interaction.orbit.yaw == yaw)
        rig.check()
    }

    @Test func discardedScrubReturns() throws {
        for end in [DragEnd.secondFinger, DragEnd.cancel] {
            var rig: Rig = try Rig("pt-041")
            let away: Vec2 = Vec2(-72, 0)
            let from: Vec2 = try rig.point("time", room: away)
            try rig.drag(from, by: away, release: false)
            #expect(rig.wanted == 7 && rig.interaction.pending?.steps == -3, "\(end)")
            let before: Int = rig.feedback.count
            switch end {
            case .cancel: try rig.settle(rig.interaction.cancel())
            default: try rig.touch(.began, from + Vec2(20, 80), id: 2)
            }
            #expect(rig.wanted == 10 && rig.interaction.pending == nil, "\(end)")
            if end == .secondFinger {
                try rig.touch(.moved, from + away - Vec2(24, 0))
                try rig.touch(.ended, from + away - Vec2(24, 0))
                try rig.touch(.ended, from + Vec2(20, 80), id: 2)
            }
            #expect(rig.wanted == 10 && rig.sent.isEmpty && rig.feedback.count == before, "\(end)")
            // The next touch is a new one.
            try rig.drag(try rig.point("time", room: Vec2(-24, 0)), by: Vec2(-24, 0))
            #expect(rig.wanted == 9, "\(end)")
            rig.check()
        }
    }

    /// The command of each way in: a key, a press on the strip and an element's action, on pt-041.
    static func give(_ way: String, to rig: inout Rig) throws {
        switch way {
        case "key": try rig.run(.key("left"))
        case "strip": try rig.command(.toggleSlot(1))
        case "accessibility": try rig.access(.increment, Picking.pendulumBase)
        default: throw FixtureError.unknown(way)
        }
    }

    @Test func commandEndsTheTouch() throws {
        let mixed: [Transcript] = try Self.transcripts("mixed")
        try #require(mixed.count == 1)
        try Self.verify(mixed[0])

        for way in ["key", "strip", "accessibility"] {
            // What the command gives with no finger down.
            var alone: Rig = try Rig("pt-041")
            try alone.select(0)
            let base: Rig = alone
            try Self.give(way, to: &alone)
            let expected: [Int] = alone.selected + [alone.wanted, alone.sent.count]
            #expect(expected != base.selected + [base.wanted, base.sent.count], "\(way) does something")

            for start in ["scrub", "part", "empty"] {
                let tag: String = "\(way) during \(start)"
                var rig: Rig = base
                let from: Vec2
                switch start {
                case "scrub":
                    from = try rig.point("time", room: Vec2(-72, 0))
                    try rig.drag(from, by: Vec2(-72, 0), release: false)
                    #expect(rig.wanted == 7, "\(tag)")
                case "part":
                    from = try rig.point("pendulum-1")
                    try rig.touch(.began, from, gap: 1)
                default:
                    from = try rig.emptyPoint()
                    try rig.touch(.began, from, gap: 1)
                }
                try Self.give(way, to: &rig)
                #expect(rig.interaction.pending == nil, "\(tag)")
                #expect(rig.selected + [rig.wanted, rig.sent.count] == expected, "\(tag)")
                #expect(rig.play == alone.play, "\(tag)")
                // Lifted at once this would be a tap; moved on it would be a drag.
                let settled: Int = rig.feedback.count
                if start == "scrub" { try rig.move(from + Vec2(-72, 0), by: Vec2(-48, 0)) }
                try rig.touch(.ended, start == "scrub" ? from + Vec2(-120, 0) : from)
                #expect(rig.selected + [rig.wanted, rig.sent.count] == expected, "\(tag): after the lift")
                #expect(rig.play == alone.play && rig.feedback.count == settled, "\(tag): after the lift")
                // The next touch works again.
                try rig.tap("pendulum-1")
                #expect(rig.selected == [1, 0], "\(tag): the next tap")
                rig.check()
            }
        }

        // An orbit goes on, and moves only the camera.
        var rig: Rig = try Rig("pt-041")
        let from: Vec2 = try rig.emptyPoint(room: Vec2(60, 0))
        try rig.drag(from, by: Vec2(24, 0), release: false)
        try rig.command(.nextPendulum)
        let yaw: Double = rig.interaction.orbit.yaw
        try rig.move(from + Vec2(24, 0), by: Vec2(36, 0))
        #expect(abs(rig.interaction.orbit.yaw - yaw - 36 * Self.perPoint) < 1e-9)
        try rig.touch(.ended, from + Vec2(60, 0))
        #expect(rig.selected == [0, 0] && rig.wanted == 10 && rig.sent.isEmpty)
        rig.check()
    }

    @Test func scrubLetGoAtItsStart() throws {
        var rig: Rig = try Rig("pt-041")
        try rig.show(5)
        let from: Vec2 = try rig.point("time")
        let before: Int = rig.feedback.count
        try rig.drag(from, by: Vec2(48, 0), release: false)
        #expect(rig.wanted == 7)
        try rig.move(from + Vec2(48, 0), by: Vec2(-48, 0))
        #expect(rig.wanted == 5 && rig.interaction.pending != nil, "still scrubbing at 0 steps")
        let moving: Int = rig.feedback.count
        try rig.touch(.ended, from)
        #expect(rig.wanted == 5 && rig.interaction.pending == nil)
        #expect(rig.feedback.count == moving && moving == before, "nothing announced: \(rig.spoken)")
        try rig.command(.moveTick(1))
        #expect(rig.wanted == 6)
        // A command long after a scrub that ended elsewhere does not go back either.
        try rig.drag(try rig.point("time", room: Vec2(-48, 0)), by: Vec2(-48, 0))
        #expect(rig.wanted == 4)
        #expect(Self.joined(rig.outputs[rig.outputs.count - 1].feedback)
            .contains(Map.timeValue(4, level: rig.level, schedule: rig.play.schedule)), "a scrub's end is read")
        try rig.command(.nextPendulum)
        #expect(rig.wanted == 4 && rig.sent.isEmpty)
        rig.check()
    }

    @Test func scrubWorksAfterTheEnd() throws {
        let solved: Rig = try Rig("pt-001", after: try Self.witness("pt-001") + ["commit"])
        let impossible: Rig = try Rig("r03-g19-cx-swap", after: ["commit"])
        #expect(solved.play.outcome == .solved && impossible.play.outcome == .impossible)
        for start in [solved, impossible] {
            var rig: Rig = start
            try rig.show(3)
            let print: String = rig.play.fingerprint
            try rig.drag(try rig.point("time", room: Vec2(48, 0)), by: Vec2(48, 0))
            #expect(rig.wanted == 5, "\(rig.level.id)")
            try rig.drag(try rig.point("time", room: Vec2(-72, 0)), by: Vec2(-72, 0))
            #expect(rig.wanted == 2 && rig.sent.isEmpty && rig.play.fingerprint == print, "\(rig.level.id)")
            rig.check()
        }
    }

    @Test func pressOnTheBed() throws {
        for id in ["pt-001", "pt-041"] {
            var rig: Rig = try Rig(id)
            try rig.select(0)
            for t in [0, 3, rig.level.horizon - 1] {
                try rig.tap("time-\(t)")
                #expect(rig.wanted == t && rig.selected == [0, 0], "\(id) tick \(t)")
                #expect(rig.spoken.last?.contains(Map.timeValue(t, level: rig.level, schedule: rig.play.schedule))
                        == true, "\(id) tick \(t): \(rig.spokenText)")
            }
            // Held longer than 0.3 s it does nothing.
            let far: Vec2 = try rig.point("time-2")
            let before: Int = rig.feedback.count
            try rig.touch(.began, far, gap: 1)
            #expect(rig.wanted == rig.level.horizon - 1, "\(id): a touch-down never jumps")
            try rig.settle(rig.interaction.time(now: rig.clock + 0.4))
            try rig.touch(.ended, far, gap: 0.5)
            #expect(rig.wanted == rig.level.horizon - 1 && rig.feedback.count == before, "\(id): a long press")
            // A drag counts from the shown tick, not from the tick under the finger.
            try rig.drag(try rig.point("time-2", room: Vec2(-24, 0)), by: Vec2(-24, 0))
            #expect(rig.wanted == rig.level.horizon - 2 && rig.sent.isEmpty, "\(id): a drag")
            rig.check()
        }
    }

    // MARK: - T-028 US3: picks, readings and the camera

    @Test func echoIsReachedByTheSlotBefore() throws {
        let level: Level = try Self.level("pt-033")
        let play: Play = Play(level: level)
        func reading(_ tick: Int) -> String { Map.timeValue(tick, level: level, schedule: play.schedule).lowercased() }
        #expect(level.loop == 3 && level.horizon == 5)
        #expect(reading(3).contains("tick 3 of 5, reached by slot 2, next slot 0"), "\(reading(3))")
        #expect(!reading(0).contains("reached by") && reading(0).contains("next slot 0"), "\(reading(0))")
        #expect(reading(5).contains("reached by slot 1") && !reading(5).contains("next"), "\(reading(5))")
        let strip: TimeglassStrip = try #require(Map.strip(level: level, play: play,
                                                           selection: TimeglassSelection(pendulum: 1, slot: 2),
                                                           wantedTick: 3))
        #expect(strip.slots.filter(\.isNext).map(\.slot) == [0])
        // The slot named as the one before really acts into tick 3, the marked one does not.
        let base: [[Int]] = Run.positions(level, play.schedule)
        for (slot, acts) in [(2, true), (0, false)] {
            let toggled: TimeglassSchedule = try #require(Run.applied(level, play.schedule,
                                                                      TimeglassToggle(pendulum: 1, slot: slot)))
            let moved: [[Int]] = Run.positions(level, toggled)
            if acts { #expect(moved[2] == base[2] && moved[3] != base[3]) } else { #expect(moved[1] != base[1]) }
        }
    }

    static func text(_ pick: TimeglassPick) -> String {
        switch pick {
        case .control(let control, _): return "\(control)"
        case .blocker: return "blocker"
        case .none: return "none"
        }
    }

    @Test func pickingAgreesWithTheRayTest() throws {
        for id in ["pt-001", "pt-049", "pt-081"] {
            var rig: Rig = try Rig(id, tier: 0)
            let oracle: Oracle = try rig.oracle()
            let view: View = rig.view
            var low: Vec2 = Vec2(1e9, 1e9)
            var high: Vec2 = Vec2(-1e9, -1e9)
            for part in rig.snapshot.parts {
                for index in Set(part.mesh.indices) {
                    let p: Vec2 = try #require(view.screen(part.mesh.positions[Int(index)]))
                    low = Vec2(min(low.x, p.x), min(low.y, p.y))
                    high = Vec2(max(high.x, p.x), max(high.y, p.y))
                }
            }
            let pickables: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level, present: rig.present)
            var right: Int = 0
            var kinds: Set<String> = []
            for i in 0..<64 {
                let p: Vec2 = Vec2(low.x + (high.x - low.x) * (Double(i % 8) + 0.5) / 8,
                                   low.y + (high.y - low.y) * (Double(i / 8) + 0.5) / 8)
                let pick: TimeglassPick = Picking.pick(at: p, viewport: rig.viewport, camera: rig.interaction.camera,
                                                       pickables: pickables, level: rig.level,
                                                       touchRadius: Self.touchRadius)
                let expected: String = oracle.answer(p, view).map { "\($0)" } ?? "none"
                kinds.insert(String(expected.prefix(4)))
                if Self.text(pick) == expected { right += 1 } else {
                    Issue.record("\(id) point \(i): \(Self.text(pick)), the ray test names \(expected)")
                }
                var other: Rig = rig
                try other.tap(p)
                #expect(other.sent.isEmpty, "\(id) point \(i): a tap sent an action")
                other.check()
            }
            print("PROBE pt-picks \(id) \(right) of 64")
            #expect(right == 64 && kinds.count >= 3, "\(id): \(kinds)")
        }
    }

    @Test func orbitedBobHidesItsEcho() throws {
        var rig: Rig = try Rig("pt-049")
        try rig.show(1)
        // Yaw 0.6 to 0 and pitch 0.35 to 0.20: a drag of 0.6 rad to the left and 0.15 rad down.
        try rig.drag(try rig.emptyPoint(), by: Vec2(-0.6 / Self.perPoint, 0.15 / Self.perPoint))
        #expect(abs(rig.interaction.orbit.yaw) < 1e-9 && abs(rig.interaction.orbit.pitch - 0.20) < 1e-9)
        let position: Int = Run.positions(rig.level, rig.play.schedule)[1][0]
        let bob: Vec3 = Self.bob(rig.level, Double(position))
        let echo: Vec3 = Vec3(Self.x(rig.level, position), 0.30, Self.z(1))
        let at: Vec2 = try #require(rig.view.screen(bob))
        let behind: Vec2 = try #require(rig.view.screen(echo))
        let rim: Vec2 = try #require(rig.view.screen(bob + Vec3(0.22, 0, 0)))
        #expect((at - behind).length < 0.1 * (at - rim).length, "the bob covers its echo")
        let eye: Vec3 = rig.interaction.camera.eye
        #expect((bob - eye).length < (echo - eye).length)
        let before: Int = rig.feedback.count
        try rig.tap(at)
        #expect(rig.selected == [0, 0] && rig.wanted == 1 && rig.sent.isEmpty)
        let heard: String = Self.joined(Array(rig.feedback[before...]))
        #expect(heard.contains(Map.pendulumValue(0, level: rig.level, schedule: rig.play.schedule)), "\(heard)")
        rig.check()
    }

    @Test func dragBesideTheFieldOrbits() throws {
        for id in ["pt-001", "pt-049", "pt-081"] {
            let start: Rig = try Rig(id)
            var rig: Rig = start
            let oracle: Oracle = try rig.oracle()
            let field: Piece = try #require(oracle.pieces[.time])
            var beside: [Vec2] = []
            for i in 0..<(65 * 141) {
                let p: Vec2 = Vec2(6 * Double(i % 65) + 3, 6 * Double(i / 65) + 3)
                let away: Double = oracle.surface(p, rig.view) == nil ? field.screenDistance(p, rig.view) : 0
                guard away >= 18, away <= 22, oracle.answer(p, rig.view) == nil else { continue }
                beside.append(p)
            }
            try #require(!beside.isEmpty, "\(id): no point beside the field")
            for p in [beside[0], beside[beside.count / 2], beside[beside.count - 1]] {
                rig = start
                try rig.drag(p, by: Vec2(30, 0))
                #expect(abs(rig.interaction.orbit.yaw - 0.6 - 30 * Self.perPoint) < 1e-9, "\(id) at \(p)")
                #expect(rig.wanted == start.wanted && rig.selected.isEmpty && rig.sent.isEmpty, "\(id) at \(p)")
                rig.check()
            }
            for name in ["slot-0-0", "badge-0", "pendulum-0", "mark-0", "empty"] {
                rig = start
                try rig.drag(try rig.point(name), by: Vec2(30, -24))
                #expect(abs(rig.interaction.orbit.yaw - 0.6 - 30 * Self.perPoint) < 1e-9, "\(id) from \(name)")
                #expect(abs(rig.interaction.orbit.pitch - 0.35 - 24 * Self.perPoint) < 1e-9, "\(id) from \(name)")
                #expect(rig.wanted == start.wanted && rig.selected.isEmpty, "\(id) from \(name)")
                #expect(rig.sent.isEmpty && rig.feedback.isEmpty, "\(id) from \(name)")
                rig.check()
            }
        }
    }

    @Test func tapDuringAStepHitsTheDrawnBob() throws {
        var rig: Rig = try Rig("pt-001")
        let rows: [[Int]] = Run.positions(rig.level, rig.play.schedule)
        let from: Int = try #require((0..<rig.level.horizon).first { rows[$0][0] != rows[$0 + 1][0] })
        try rig.show(from)
        let half: TimeglassPresent = TimeglassPresent(blend: try #require(TickBlend(from: from, to: from + 1, frame: 10,
                                                                                    length: 20)))
        #expect(abs(half.share - 0.5) < 1e-9)
        let centre: Vec3 = Self.bob(rig.level, Double(rows[from][0] + rows[from + 1][0]) / 2)
        let p: Vec2 = try #require(rig.view.screen(centre))
        // How far from the drawn bob's centre the pick lies; nil when no pendulum is hit.
        func away(_ present: TimeglassPresent) -> Double? {
            let pickables: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level, present: present)
            let pick: TimeglassPick = Picking.pick(at: p, viewport: rig.viewport, camera: rig.interaction.camera,
                                                   pickables: pickables, level: rig.level,
                                                   touchRadius: Self.touchRadius)
            guard case .control(.pendulum(0), let point) = pick else { return nil }
            return (point - centre).length
        }
        let drawn: Double = try #require(away(half), "the drawn bob is not hit")
        #expect(drawn < 0.23, "hit \(drawn) from the centre")
        #expect((away(TimeglassPresent(tick: from)) ?? 1) > 0.23, "at rest the bob is elsewhere")
        rig.present = half
        try rig.touch(.began, p, gap: 1)
        rig.present = half
        try rig.touch(.ended, p, gap: 0.05)
        #expect(rig.selected == [0, 0] && rig.wanted == from)
        rig.check()
    }

    @Test func tapsSelectAndRead() throws {
        var rig: Rig = try Rig("pt-041")
        let level: Level = rig.level
        let schedule: TimeglassSchedule = rig.play.schedule
        // Part, selection after it, wanted tick after it.
        let rows: [(String, [Int], Int)] = [
            ("badge-0", [0, 0], 10), ("slot-0-2", [0, 2], 10), ("pendulum-0", [0, 2], 10), ("pendulum-1", [1, 0], 10),
            ("slot-1-1", [1, 1], 10), ("mark-1", [1, 1], 10), ("mark-0", [0, 0], 10), ("echo-0-4", [0, 0], 4),
            ("slot-0-1", [0, 1], 4), ("echo-0-7", [0, 1], 7), ("time-2", [0, 1], 2), ("pendulum-1", [1, 0], 2),
        ]
        for (name, selected, tick) in rows {
            let before: Int = rig.feedback.count
            try rig.tap(name)
            #expect(rig.selected == selected && rig.wanted == tick, "\(name): \(rig.selected) tick \(rig.wanted)")
            let heard: String = Self.joined(Array(rig.feedback[before...]))
            let isTime: Bool = name.hasPrefix("echo") || name.hasPrefix("time")
            let reading: String = isTime ? Map.timeValue(tick, level: level, schedule: schedule)
                : Map.pendulumValue(selected[0], level: level, schedule: schedule)
            #expect(heard.contains(reading), "\(name): \(heard)")
            if !isTime { #expect(heard.contains("Pendulum \(selected[0])"), "\(name): \(heard)") }
        }
        #expect(rig.sent.isEmpty)
        rig.check()
        // The whole pendulum reading: number, mark, and how it is held, by the Core's own sentence.
        for id in ["pt-021", "pt-041", "pt-081"] {
            let level: Level = try Self.level(id)
            for k in 0..<level.pendulumCount {
                let value: String = Map.pendulumValue(k, level: level, schedule: level.startSchedule)
                #expect(Map.pendulumLabel(k) == "Pendulum \(k)")
                #expect(value.contains("mark \(level.marks[k])"), "\(id): \(value)")
                #expect(value.contains("locked") == level.locked.contains(k), "\(id): \(value)")
                #expect(!value.contains("p\(k)"), "\(id): \(value)")
            }
        }
    }

    /// The disagreements of `timeValue` at one tick with the Core's `describe`.
    static func disagreements(_ level: Level, _ schedule: TimeglassSchedule, _ tick: Int) -> [String] {
        let words: String = Map.timeValue(tick, level: level, schedule: schedule).lowercased()
        var truth: [String] = []
        let sentence: String = Run.describe(level, schedule, tick: tick)
        for part in sentence.dropFirst("tick \(tick): ".count).components(separatedBy: "; ") { truth.append(part) }
        let parts: [String] = words.components(separatedBy: "; ")
        let count: Int = level.pendulumCount
        guard parts.count == count + 2, truth.count == count + 1 else { return ["\(level.id) \(tick): \(words)"] }
        var out: [String] = []
        if !parts[0].hasPrefix("tick \(tick) of \(level.horizon)") { out.append(parts[0]) }
        for k in 0..<count {
            // "p0 at 3 (mark 4), held, on mark"
            let numbers: [String] = truth[k].components(separatedBy: CharacterSet.decimalDigits.inverted)
                .filter { !$0.isEmpty }
            guard numbers.count == 3 else { return ["describe: \(truth[k])"] }
            let own: [String] = parts[k + 1].components(separatedBy: ", ")
            var isRight: Bool = own[0] == "pendulum \(k) at \(numbers[1])"
            isRight = isRight && own.contains { $0.hasSuffix("mark \(numbers[2])") }
            isRight = isRight && own.contains("held") == truth[k].contains(", held")
            if !isRight { out.append("\(truth[k]) / \(parts[k + 1])") }
        }
        let contact: String = parts[count + 1]
        let real: String = truth[count]
        if real == "no contact" {
            if contact != "no contact" { out.append(contact) }
        } else {
            let numbers: [String] = real.components(separatedBy: CharacterSet.decimalDigits.inverted)
                .filter { !$0.isEmpty }
            let isSwap: Bool = real.contains("swap places")
            if contact.contains("swap places") != isSwap || contact.contains("share") == isSwap { out.append(contact) }
            for number in numbers.prefix(2) where !contact.contains(number) { out.append(contact) }
        }
        // Nothing is told by colour alone.
        for colour in ["blue", "green", "gold", "colour"] where words.contains(colour) { out.append(words) }
        return out
    }

    @Test func readingsAgreeWithDescribe() throws {
        var bad: [String] = []
        var ticks: Int = 0
        for entry in try Self.entries.get() {
            for schedule in [entry.level.startSchedule, entry.target] {
                for tick in 0...entry.level.horizon {
                    ticks += 1
                    for line in Self.disagreements(entry.level, schedule, tick) {
                        bad.append("\(entry.level.id) tick \(tick): \(line)")
                    }
                }
            }
        }
        #expect(bad.isEmpty, "\(bad.count): \(bad.prefix(5))")
        #expect(ticks > 1_000)
        let swap: Level = try Self.level("pt-058")
        #expect(Map.timeValue(1, level: swap, schedule: swap.startSchedule).contains("swap places"))
        let shared: TimeglassCurriculumEntry = try Self.entry("pt-049")
        #expect(Run.judge(shared.level, shared.target) == .synced(tick: 7))
        let last: String = Map.timeValue(8, level: shared.level, schedule: shared.target)
        #expect(last.contains("share"), "\(last)")
        // The check still solves it: the fact of tick 8 is no verdict.
        var rig: Rig = try Rig("pt-049", after: try Self.witness("pt-049"))
        try rig.command(.lastTick)
        try rig.command(.check)
        #expect(rig.play.outcome == .solved && rig.wanted == 8)
        rig.check()
    }

    @Test func emptyTapClears() throws {
        var rig: Rig = try Rig("pt-041")
        let authored: BoundedOrbit = rig.interaction.orbit
        try rig.tap("slot-0-1")
        #expect(rig.selected == [0, 1])
        try rig.tap("empty")
        #expect(rig.selected.isEmpty && rig.wanted == 10)
        #expect(Map.strip(level: rig.level, play: rig.play, selection: rig.interaction.selection,
                          wantedTick: 10) == nil)
        for way in ["double", "command"] {
            try rig.select(1)
            try rig.drag(try rig.emptyPoint(), by: Vec2(70, -40))
            #expect(rig.interaction.orbit.isMoved && rig.selected == [1, 0], "\(way)")
            if way == "double" {
                let p: Vec2 = try rig.emptyPoint()
                try rig.tap(p)
                try rig.tap(p, gap: 0.1)
            } else {
                let output: Output = try rig.command(.resetView)
                #expect(output.cameraChanged && rig.selected == [1, 0])
            }
            #expect(rig.interaction.orbit == authored, "\(way)")
        }
        #expect(rig.sent.isEmpty && rig.wanted == 10)
        rig.check()
    }

    @Test func cameraStaysWithinLimits() throws {
        for viewport in [Self.phone, Self.wide] {
            var rig: Rig = try Rig("pt-041", viewport: viewport)
            try rig.select(1)
            let authored: BoundedOrbit = rig.interaction.orbit
            let radius: Double = rig.snapshot.boundsRadius
            let aspect: Double = viewport.x / viewport.y
            var first: Double = 2.2 * radius
            if aspect < 1 { first *= 0.5 / sin(atan(tan(Double.pi / 6) * aspect)) }
            let near: Double = 1.2 * radius
            let far: Double = max(4 * radius, first * 4 / 2.2)
            #expect(abs(authored.distance - first) < 1e-6 * first && authored.yaw == 0.6 && authored.pitch == 0.35)
            let print: String = rig.play.fingerprint
            var reached: Set<String> = []
            func note(_ name: String, _ value: Double, _ low: Double, _ high: Double) {
                let slack: Double = 1e-6 * max(1, abs(high))
                #expect(value >= low - slack && value <= high + slack, "\(viewport) \(name) \(value)")
                if abs(value - low) <= slack { reached.insert(name + " low") }
                if abs(value - high) <= slack { reached.insert(name + " high") }
            }
            func checkOrbit(_ rig: Rig) {
                note("yaw", rig.interaction.orbit.yaw, 0.6 - Double.pi, 0.6 + Double.pi)
                note("pitch", rig.interaction.orbit.pitch, -1.2, 1.2)
                note("distance", rig.interaction.orbit.distance, near, far)
                #expect(rig.selected == [1, 0] && rig.wanted == 10 && rig.play.fingerprint == print)
            }
            // One finger: every event moves by its own points, held at the limits.
            let moves: [Vec2] = [Vec2(50, 0), Vec2(0, 40), Vec2(900, 0), Vec2(-1_500, 0), Vec2(0, 700), Vec2(0, -900)]
            for delta in moves {
                try rig.command(.resetView)
                var yaw: Double = 0.6
                var pitch: Double = 0.35
                let from: Vec2 = try rig.emptyPoint()
                try rig.touch(.began, from, gap: 1)
                var last: Vec2 = Vec2(0, 0)
                for i in 1...20 {
                    let total: Vec2 = delta * (Double(i) / 20)
                    try rig.touch(.moved, from + total)
                    if total.length > 10 {
                        yaw = min(max(yaw + (total.x - last.x) * Self.perPoint, 0.6 - Double.pi), 0.6 + Double.pi)
                        pitch = min(max(pitch - (total.y - last.y) * Self.perPoint, -1.2), 1.2)
                        last = total
                    }
                    #expect(abs(rig.interaction.orbit.yaw - yaw) < 1e-9, "\(viewport) \(delta) event \(i)")
                    #expect(abs(rig.interaction.orbit.pitch - pitch) < 1e-9, "\(viewport) \(delta) event \(i)")
                    checkOrbit(rig)
                }
                try rig.touch(.ended, from + delta)
            }
            // Two fingers: the distance is the first one divided by the scale.
            for factor in [8.0, 0.1] {
                try rig.command(.resetView)
                let hand: Vec2 = try rig.emptyPoint()
                let span: Double = factor > 1 ? 40 : 300
                try rig.touch(.began, hand, gap: 1)
                try rig.touch(.began, hand + Vec2(0, span), id: 2)
                for i in 1...20 {
                    let scale: Double = 1 + (factor - 1) * Double(i) / 20
                    try rig.touch(.moved, hand + Vec2(0, span * scale), id: 2)
                    let wanted: Double = min(max(first / scale, near), far)
                    let off: Double = abs(rig.interaction.orbit.distance - wanted) / wanted
                    #expect(off < 1e-6, "\(viewport) scale \(scale)")
                    checkOrbit(rig)
                }
                try rig.touch(.ended, hand + Vec2(0, span * factor), id: 2)
                try rig.touch(.ended, hand)
            }
            #expect(reached.count == 6, "\(viewport): \(reached)")
            try rig.command(.resetView)
            #expect(rig.interaction.orbit == authored)

            // A resize waits for the finger.
            let other: Vec2 = Vec2(viewport.y, viewport.x)
            let fresh: BoundedOrbit = try Rig("pt-041", viewport: other).interaction.orbit
            #expect(fresh != authored)
            try rig.touch(.began, try rig.emptyPoint(), gap: 1)
            let down: Vec2 = Vec2(20, 20)
            rig.viewport = other
            try rig.touch(.moved, down)
            #expect(rig.interaction.orbit.limits == authored.limits, "\(viewport): not while a finger is down")
            try rig.touch(.ended, down)
            try rig.command(.resetView)
            try rig.touch(.began, try rig.emptyPoint(), gap: 1)
            #expect(rig.interaction.orbit == fresh, "\(viewport): at the next touch-down")
            try rig.settle(rig.interaction.cancel())
            #expect(rig.sent.isEmpty)
            rig.check()
        }
    }

    @Test func anotherLevelClears() throws {
        for id in ["pt-001", "pt-081"] {
            // Every new controller starts afresh.
            let rig: Rig = try Rig(id, after: try Self.witness(id))
            let focus: Int = PendulumTimeglassSceneCompiler.focusTick(rig.level, rig.play.schedule)
            #expect(rig.selected.isEmpty && rig.interaction.pending == nil && rig.wanted == focus, "\(id)")
        }
        let other: Rig = try Rig("pt-001")
        for foreign in ["snapshot", "play", "both"] {
            var rig: Rig = try Rig("pt-041")
            try rig.select(1)
            let from: Vec2 = try rig.point("time", room: Vec2(-72, 0))
            try rig.drag(from, by: Vec2(-72, 0), release: false)
            #expect(rig.wanted == 7 && rig.interaction.pending != nil, "\(foreign)")
            let snapshot: Snapshot = foreign == "play" ? rig.snapshot : other.snapshot
            let state: TimeglassInputState = foreign == "snapshot" ? rig.state : other.state
            func give(_ phase: PointerPhase, _ p: Vec2, _ time: Double) -> Output {
                rig.interaction.handle(PointerEvent(id: 1, phase: phase, location: p, timestamp: time),
                                       viewport: rig.viewport, snapshot: snapshot, state: state, tick: 1)
            }
            let moved: Output = give(.moved, from + Vec2(-96, 0), rig.clock + 0.02)
            #expect(moved.actions.isEmpty && moved.selection == nil, "\(foreign)")
            #expect(moved.pending == nil && moved.wantedTick == 10, "\(foreign): the scrub's start")
            let lifted: Output = give(.ended, from + Vec2(-96, 0), rig.clock + 0.04)
            #expect(lifted.actions.isEmpty && lifted.wantedTick == 10, "\(foreign)")
            // Every part only blocks: a tap selects nothing and a drag never scrubs.
            for (index, name) in ["pendulum-0", "slot-0-1", "echo-0-4", "time"].enumerated() {
                var own: Rig = try Rig("pt-041")
                let p: Vec2 = try own.point(name)
                let time: Double = 20 + 4 * Double(index)
                let away: Vec2 = p + Vec2(-48, 0)
                var outputs: [Output] = [give(.began, p, time), give(.ended, p, time + 0.05)]
                outputs.append(give(.began, p, time + 2))
                outputs.append(give(.moved, away, time + 2.02))
                outputs.append(give(.ended, away, time + 2.04))
                for output in outputs {
                    #expect(output.actions.isEmpty && output.selection == nil, "\(foreign) \(name)")
                    #expect(output.pending == nil && output.wantedTick == 10, "\(foreign) \(name)")
                }
            }
        }
    }

    // MARK: - T-034 US4: keys and elements

    @Test func keyAndAccessibilityMatchTouch() throws {
        var touch: [String: Played] = [:]
        for spec in try Self.transcripts("touch") { touch[spec.id] = try Self.play(spec) }
        try #require(touch.count == 20)
        for method in ["key", "accessibility"] {
            var right: Int = 0
            for spec in try Self.transcripts(method) {
                let own: Played = try Self.verify(spec)
                let same: Played = try #require(touch[spec.id], "\(spec.id)")
                #expect(own.actions == same.actions, "\(spec.id) \(method)")
                #expect(own.rig.play.edits == same.rig.play.edits, "\(spec.id) \(method)")
                #expect(own.rig.play.fingerprint == same.rig.play.fingerprint, "\(spec.id) \(method)")
                #expect(own.ticks.last == same.ticks.last, "\(spec.id) \(method)")
                right += own.actions == same.actions ? 1 : 0
            }
            #expect(right == 20, "\(method)")
        }
    }

    @Test func keyTable() throws {
        let rows: [(String, TimeglassKeyCommand)] = [
            ("tab", .nextPendulum), ("shift-tab", .previousPendulum), ("up", .moveSlot(1)), ("down", .moveSlot(-1)),
            ("return", .toggleChosen), ("right", .moveTick(1)), ("left", .moveTick(-1)), ("shift-right", .lastTick),
            ("shift-left", .firstTick), ("escape", .clearSelection), ("undo", .undo), ("redo", .redo),
            ("restart", .restart), ("space", .check), ("0", .resetView),
        ]
        for (name, command) in rows {
            let key: Key = try #require(Self.keys[name])
            let found: TimeglassKeyCommand? = SceneKeyBinding<TimeglassKeyCommand>.command(
                in: Map.bindings, input: key.input, modifiers: key.modifiers)
            #expect(found == command, "\(name)")
        }
        #expect(Map.bindings.count == rows.count, "no other row")
        // Each history key sends one action at the caller's tick, whatever tick is shown.
        for (name, action) in [("undo", Action.undo(tick: 41)), ("redo", .redo(tick: 41)),
                               ("restart", .restart(tick: 41)), ("space", .commit(tick: 41))] {
            var rig: Rig = try Rig("pt-041")
            rig.tick = 41
            try rig.run(.key(name))
            #expect(rig.sent == [action], "\(name)")
            rig.check()
        }
        var rig: Rig = try Rig("pt-041")
        for (name, tick) in [("left", 9), ("shift-left", 0), ("left", 0), ("right", 1), ("shift-right", 10),
                             ("right", 10)] {
            let before: Int = rig.feedback.count
            try rig.run(.key(name))
            #expect(rig.wanted == tick, "\(name)")
            if name.hasPrefix("shift") || tick == 9 || tick == 1 {
                #expect(Self.joined(Array(rig.feedback[before...]))
                    .contains(Map.timeValue(tick, level: rig.level, schedule: rig.play.schedule)), "\(name)")
            }
        }
        try rig.run(.key("tab"))
        #expect(rig.selected == [0, 0])
        try rig.run(.key("escape"))
        #expect(rig.selected.isEmpty && rig.sent.isEmpty)
        rig.check()
    }

    @Test func selectionCyclesWrap() throws {
        for id in ["pt-021", "pt-081"] {
            let count: Int = try Self.level(id).pendulumCount
            var tapped: [[String]] = []
            for k in 0..<count {
                var rig: Rig = try Rig(id)
                try rig.tap("badge-\(k)")
                #expect(rig.selected == [k, 0] && !rig.spoken.isEmpty, "\(id) badge \(k)")
                tapped.append(rig.spoken)
            }
            for (command, first, step) in [(TimeglassKeyCommand.nextPendulum, 0, 1),
                                           (.previousPendulum, count - 1, count - 1)] {
                var rig: Rig = try Rig(id)
                var k: Int = first
                for _ in 0...count {
                    let output: Output = try rig.command(command)
                    #expect(rig.selected == [k, 0], "\(id) \(command)")
                    #expect(Self.spoken(output.feedback) == tapped[k], "\(id) \(command): as a tap reads it")
                    k = (k + step) % count
                }
                rig.check()
            }
            let k: Int = count - 1
            var rig: Rig = try Rig(id)
            try rig.command(.previousPendulum)
            #expect(rig.level.locked.contains(k), "\(id): the last pendulum is locked")
            var slot: Int = 0
            for step in [1, 1, 1, 1, 1, -1, -1, -1, -1, -1, -1] {
                let output: Output = try rig.command(.moveSlot(step))
                slot = (slot + step + rig.level.loop) % rig.level.loop
                #expect(rig.selected == [k, slot], "\(id) \(slot)")
                let text: String = "Slot \(slot) " + (rig.level.startHolds[slot].contains(k) ? "held" : "free")
                #expect(Self.joined(output.feedback).contains(text), "\(id): \(Self.joined(output.feedback))")
            }
            #expect(rig.sent.isEmpty)
            rig.check()
        }
    }

    @Test func nothingSelectedAnnounces() throws {
        #expect(Map.selectPendulumFirst == Self.selectFirst)
        for command in [TimeglassKeyCommand.moveSlot(1), .moveSlot(-1), .toggleChosen, .toggleSlot(0)] {
            var rig: Rig = try Rig("pt-041")
            let output: Output = try rig.command(command)
            #expect(output.actions.isEmpty && output.selection == nil, "\(command)")
            #expect(output.feedback == [.announce(Self.selectFirst)], "\(command)")
            rig.check()
        }
    }

    @Test func everySlotByKey() throws {
        var reached: Int = 0
        for entry in try Self.entries.get() {
            var rig: Rig = try Rig(play: Play(level: entry.level))
            for k in 0..<rig.level.pendulumCount {
                try rig.run(.key("tab"))
                var slots: Set<Int> = []
                for _ in 0..<rig.level.loop {
                    try rig.run(.key("down"))
                    let selection: TimeglassSelection = try #require(rig.interaction.selection)
                    #expect(selection.pendulum == k, "\(rig.level.id)")
                    slots.insert(selection.slot)
                }
                #expect(slots == Set(0..<rig.level.loop), "\(rig.level.id) pendulum \(k)")
                reached += slots.count
            }
            #expect(rig.sent.isEmpty)
            rig.check()
        }
        #expect(reached == 881)
    }

    @Test func accessibilityControls() throws {
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            let rig: Rig = try Rig(play: Play(level: level))
            let last: Int = level.pendulumCount - 1
            for selection in [nil, TimeglassSelection(pendulum: last, slot: level.loop - 1)] {
                let controls: [ObjectControl] = Map.controls(level: level, play: rig.play, selection: selection,
                                                             wantedTick: 1)
                var ids: [Int] = []
                for k in 0...last { ids.append(Picking.pendulumBase + k) }
                #expect(controls.map(\.id) == ids + [Picking.timeID] && last <= 3, "\(level.id)")
                guard controls.count == last + 2 else { continue }
                for k in 0...last {
                    let slot: Int = selection?.pendulum == k ? level.loop - 1 : 0
                    let own: ObjectControl = controls[k]
                    let state: String = "Slot \(slot) " + (level.startHolds[slot].contains(k) ? "held" : "free")
                    #expect(own.label == "Pendulum \(k)" && own.kind == .adjustable, "\(level.id) \(k)")
                    let reading: String = Map.pendulumValue(k, level: level, schedule: rig.play.schedule)
                    #expect(own.value.contains(reading), "\(level.id) \(k): \(own.value)")
                    #expect(own.value.lowercased().contains(state.lowercased()), "\(level.id) \(k): \(own.value)")
                    #expect(own.actions == ["Hold or free slot \(slot)", "Undo", "Redo", "Restart", "Check"],
                            "\(level.id) \(k)")
                }
                let time: ObjectControl = controls[last + 1]
                #expect(time.label == "Time" && time.kind == .adjustable, "\(level.id)")
                #expect(time.value == Map.timeValue(1, level: level, schedule: rig.play.schedule), "\(level.id)")
                for control in controls {
                    let names: [String] = [control.label] + control.actions
                    #expect(!names.contains(SceneHistoryCommand.resetViewTitle), "\(level.id)")
                }
            }
            let frames: [Pickable] = Picking.elementPickables(rig.snapshot, level: level, present: rig.present)
            let controls: [ObjectControl] = Map.controls(level: level, play: rig.play, selection: nil, wantedTick: 1)
            #expect(frames.count == controls.count, "\(level.id)")
            #expect(Set(frames.map(\.id)) == Set(controls.map(\.id)), "\(level.id): every control has a frame")
        }
    }

    @Test func accessibilitySelectsFirst() throws {
        var tapped: Rig = try Rig("pt-041")
        // The held slot 1 of pendulum 1 hides its badge in the authored view; the pendulum itself is as good.
        try tapped.tap("pendulum-1")
        var rig: Rig = try Rig("pt-041")
        let start: Play = rig.play
        let activated: Output = try rig.access(.activate, Picking.pendulumBase + 1)
        #expect(rig.selected == [1, 0] && activated.actions.isEmpty)
        #expect(Self.spoken(activated.feedback) == tapped.spoken, "activate reads as a tap does")
        // An adjustment of another pendulum selects it at slot 0 and moves on from there.
        try rig.access(.increment, Picking.pendulumBase + 1)
        try rig.access(.increment, Picking.pendulumBase + 1)
        #expect(rig.selected == [1, 2])
        let moved: Output = try rig.access(.increment, Picking.pendulumBase)
        #expect(rig.selected == [0, 1])
        #expect(Self.joined(moved.feedback).contains("Slot 1 held"), "\(Self.joined(moved.feedback))")
        try rig.access(.decrement, Picking.pendulumBase + 1)
        #expect(rig.selected == [1, 2], "0 - 1 wraps to the last slot")
        #expect(rig.sent.isEmpty && rig.play == start)
        // The named action selects its pendulum and sends one toggle.
        let toggled: Output = try rig.access(.named("Hold or free slot 0"), Picking.pendulumBase)
        #expect(toggled.actions == [.toggle(pendulum: "p0", slot: 0, tick: 1)] && rig.selected == [0, 0])
        try rig.access(.named("Undo"), Picking.pendulumBase)
        #expect(rig.play.fingerprint == start.fingerprint && rig.sent.count == 2)
        // The time element.
        let before: Int = rig.wanted
        let again: Output = try rig.access(.activate, Picking.timeID)
        let reading: String = Map.timeValue(before, level: rig.level, schedule: rig.play.schedule)
        #expect(rig.wanted == before && Self.joined(again.feedback).contains(reading))
        #expect(rig.selected == [0, 0] && again.actions.isEmpty)
        try rig.access(.decrement, Picking.timeID)
        #expect(rig.wanted == before - 1)
        try rig.access(.increment, Picking.timeID)
        try rig.access(.increment, Picking.timeID)
        #expect(rig.wanted == rig.level.horizon)
        // An id that is no element's changes nothing.
        for id in [Picking.slotBase, Picking.blockerID, Picking.pendulumBase + 2, -1] {
            let output: Output = try rig.access(.activate, id)
            #expect(output.actions.isEmpty && output.feedback.isEmpty && rig.selected == [0, 0], "id \(id)")
        }
        rig.check()
        // On a locked pendulum the action answers and sends nothing. Focus alone has no call: reading the controls
        // selects nothing.
        var locked: Rig = try Rig("pt-021")
        _ = Map.controls(level: locked.level, play: locked.play, selection: nil, wantedTick: 0)
        #expect(locked.selected.isEmpty)
        let refused: Output = try locked.access(.named("Hold or free slot 0"), Picking.pendulumBase + 1)
        #expect(refused.actions.isEmpty && locked.selected == [1, 0])
        #expect(Self.spoken(refused.feedback).contains("Pendulum 1 is locked"))
        locked.check()
    }

    // MARK: - T-039 US5: answers

    struct Refusal {
        let name: String
        let id: String
        let setup: [String]
        let action: Action?
        let reason: ActionRejected.Reason?
        let cue: ActionRejected.Cue
        let text: String?
    }

    static func refusals() throws -> [Refusal] {
        let solved: [String] = try witness("pt-001") + ["commit"]
        let five: [String] = Array(repeating: "toggle p0 0", count: 5)
        return [
            Refusal(name: "solved", id: "pt-001", setup: solved, action: .toggle(pendulum: "p0", slot: 0, tick: 9),
                    reason: .levelEnded, cue: .none, text: finished),
            Refusal(name: "impossible", id: "r03-g19-cx-swap", setup: ["commit"],
                    action: .toggle(pendulum: "p0", slot: 0, tick: 9), reason: .levelEnded, cue: .none,
                    text: impossible),
            Refusal(name: "stale", id: "pt-001", setup: ["toggle p0 0"],
                    action: .toggle(pendulum: "p0", slot: 0, tick: 1), reason: .staleTick, cue: .none, text: nil),
            Refusal(name: "unknown", id: "pt-001", setup: [], action: .toggle(pendulum: "p1", slot: 0, tick: 1),
                    reason: .unknownPendulum, cue: .shakePendulum, text: SceneAnnouncements.notPossible),
            Refusal(name: "slot", id: "pt-001", setup: [], action: .toggle(pendulum: "p0", slot: 2, tick: 1),
                    reason: .badSlot, cue: .shakePendulum, text: SceneAnnouncements.notPossible),
            Refusal(name: "locked", id: "pt-021", setup: [], action: .toggle(pendulum: "p1", slot: 0, tick: 1),
                    reason: .lockedPendulum, cue: .lockPendulum, text: "Pendulum 1 is locked"),
            Refusal(name: "locked press", id: "pt-021", setup: [], action: nil, reason: nil, cue: .lockPendulum,
                    text: "Pendulum 1 is locked"),
            Refusal(name: "budget", id: "pt-003", setup: five, action: .toggle(pendulum: "p0", slot: 0, tick: 9),
                    reason: .budgetExhausted, cue: .flashBudget, text: SceneAnnouncements.noMovesLeft),
            Refusal(name: "undo", id: "pt-001", setup: [], action: .undo(tick: 1), reason: .nothingToUndo, cue: .none,
                    text: SceneAnnouncements.nothingToUndo),
            Refusal(name: "redo", id: "pt-001", setup: [], action: .redo(tick: 1), reason: .nothingToRedo, cue: .none,
                    text: SceneAnnouncements.nothingToRedo),
        ]
    }

    @Test func refusalsAnswerAndKeepTheState() throws {
        let cases: [Refusal] = try Self.refusals()
        #expect(cases.count == 10)
        var reasons: Set<ActionRejected.Reason> = []
        for refusal in cases {
            var rig: Rig = try Rig(refusal.id, after: refusal.setup)
            let before: Play = rig.play
            let feedback: [TimeglassFeedback]
            if let action = refusal.action {
                guard case .failure(let rejection) = rig.play.apply(action) else {
                    Issue.record("\(refusal.name): accepted")
                    continue
                }
                #expect(rejection.reason == refusal.reason, "\(refusal.name)")
                reasons.insert(rejection.reason)
                feedback = rig.interaction.rejected(rejection, action: action, play: rig.play)
            } else {
                try rig.select(1)
                let output: Output = try rig.command(.toggleSlot(0))
                #expect(output.actions.isEmpty && rig.sent.isEmpty, "\(refusal.name)")
                feedback = output.feedback
            }
            #expect(Self.cues(feedback) == (refusal.cue == .none ? [] : [refusal.cue]), "\(refusal.name)")
            #expect(Self.spoken(feedback) == (refusal.text.map { [$0] } ?? []), "\(refusal.name)")
            #expect(rig.play == before && rig.play.fingerprint == before.fingerprint, "\(refusal.name)")
            rig.check()
        }
        #expect(reasons == Set(ActionRejected.Reason.allCases), "all eight reasons")
        // Those a hand can cause go the whole way: one action, one refusal, no retry.
        for (id, setup, command, reason) in [
            ("pt-001", try Self.witness("pt-001") + ["commit"], TimeglassKeyCommand.toggleSlot(0),
             ActionRejected.Reason.levelEnded),
            ("pt-003", Array(repeating: "toggle p0 0", count: 5), .toggleSlot(1), .budgetExhausted),
            ("pt-001", [], .undo, .nothingToUndo), ("pt-001", [], .redo, .nothingToRedo),
        ] {
            var rig: Rig = try Rig(id, after: setup)
            try rig.select(0)
            let print: String = rig.play.fingerprint
            try rig.command(command)
            #expect(rig.sent.count == 1 && rig.refusals == [reason], "\(id) \(command)")
            #expect(rig.play.fingerprint == print, "\(id) \(command)")
            rig.check()
        }
    }

    @Test func lockedPressAfterTheEndIsLevelEnded() throws {
        var rig: Rig = try Rig("pt-021", after: try Self.witness("pt-021") + ["commit"])
        #expect(rig.play.outcome == .solved)
        try rig.select(1)
        let before: Int = rig.feedback.count
        let print: String = rig.play.fingerprint
        try rig.command(.toggleSlot(0))
        #expect(rig.sent.count == 1 && rig.refusals == [.levelEnded])
        let heard: [TimeglassFeedback] = Array(rig.feedback[before...])
        #expect(Self.spoken(heard) == [Self.finished] && Self.cues(heard).isEmpty, "\(heard)")
        #expect(rig.play.fingerprint == print)
        rig.check()
    }

    @Test func acceptedTexts() throws {
        for isSelected in [true, false] {
            var rig: Rig = try Rig("pt-041")
            if isSelected { try rig.select(0) }
            // Slot 1 of pendulum 0 is held at the start.
            let steps: [(Action, String)] = [
                (.toggle(pendulum: "p0", slot: 1, tick: 1), "Slot 1 free"), (.undo(tick: 2), "Undone"),
                (.redo(tick: 3), "Redone"), (.toggle(pendulum: "p0", slot: 1, tick: 4), "Slot 1 held"),
                (.restart(tick: 5), "Restarted"),
            ]
            for (action, text) in steps {
                guard case .success = rig.play.apply(action) else {
                    Issue.record("\(action) refused")
                    continue
                }
                let heard: [TimeglassFeedback] = rig.interaction.accepted(action, play: rig.play)
                let reading: String = Map.pendulumValue(0, level: rig.level, schedule: rig.play.schedule)
                #expect(Self.cues(heard).isEmpty)
                if case .toggle = action {
                    #expect(Self.joined(heard).hasPrefix(text), "\(Self.joined(heard))")
                    #expect(Self.joined(heard).contains(reading), "\(Self.joined(heard))")
                } else if isSelected {
                    #expect(Self.joined(heard).contains(reading), "\(action): \(Self.joined(heard))")
                } else {
                    #expect(Self.spoken(heard) == [text], "\(action)")
                }
            }
            #expect(rig.interaction.selection == (isSelected ? TimeglassSelection(pendulum: 0, slot: 0) : nil))
        }
        #expect(Map.slotText(3, held: true) == "Slot 3 held" && Map.slotText(0, held: false) == "Slot 0 free")
        #expect(Map.toggleAction(2) == "Hold or free slot 2" && Map.lockedText(3) == "Pendulum 3 is locked")
    }

    @Test func commitTexts() throws {
        // Level, setup, text after the check, tick after it when a contact was found.
        var rows: [(String, [String], String, Int?)] = [
            ("pt-001", try Self.witness("pt-001"), Self.finished, nil),
            ("pt-058", [], Self.notSolved + "pendulums 0 and 1 swap places at tick 1", 1),
            ("pt-001", [], Self.notSolved + "no tick of the window has every bob on its mark", nil),
            ("r03-g19-cx-swap", [], Self.impossible, nil),
        ]
        // A start whose first contact is a shared position, by the Core.
        for entry in try Self.entries.get() where rows.count == 4 {
            let level: Level = entry.level
            guard case .contact(let tick, let a, let b) = Run.physicalJudge(level, level.startSchedule),
                  Run.readout(level, level.startSchedule).ticks[tick].contact?.swapped == false else { continue }
            rows.append((level.id, [], Self.notSolved + "pendulums \(a) and \(b) share a position at tick \(tick)",
                         tick))
        }
        try #require(rows.count == 5)
        for (id, setup, text, contact) in rows {
            var rig: Rig = try Rig(id, after: setup)
            let away: Int = contact == 0 ? 1 : 0
            try rig.show(away)
            let before: Int = rig.feedback.count
            try rig.command(.check)
            #expect(rig.refusals.isEmpty && rig.play.outcome != .open, "\(id)")
            let heard: [TimeglassFeedback] = Array(rig.feedback[before...])
            #expect(Self.spoken(heard) == [text] && Self.cues(heard).isEmpty, "\(id): \(heard)")
            #expect(rig.wanted == contact ?? away, "\(id): tick \(rig.wanted)")
            #expect(Map.commitText(rig.play.outcome, level: rig.level, schedule: rig.play.schedule) == text, "\(id)")
            rig.check()
        }
        let open: Play = Play(level: try Self.level("pt-001"))
        #expect(Map.commitText(open.outcome, level: open.level, schedule: open.schedule) == nil)
        #expect(Map.impossibleText == Self.impossible && SceneAnnouncements.finished == Self.finished)
    }

    @Test func nonFiniteEventsChangeNothing() throws {
        var rig: Rig = try Rig("pt-041")
        try rig.select(1)
        let from: Vec2 = try rig.point("time", room: Vec2(-48, 0))
        for isDown in [false, true] {
            if isDown { try rig.drag(from, by: Vec2(-48, 0), release: false) }
            let selected: [Int] = rig.selected
            let wanted: Int = rig.wanted
            let pending: TickScrub? = rig.interaction.pending
            let orbit: BoundedOrbit = rig.interaction.orbit
            #expect((pending != nil) == isDown && wanted == (isDown ? 8 : 10))
            var events: [PointerEvent] = []
            for phase in [PointerPhase.began, .moved, .ended] {
                events.append(PointerEvent(id: 1, phase: phase, location: Vec2(Double.nan, 1), timestamp: 30))
                events.append(PointerEvent(id: 1, phase: phase, location: Vec2(1, Double.infinity), timestamp: 30))
                events.append(PointerEvent(id: 1, phase: phase, location: from, timestamp: Double.nan))
            }
            for event in events {
                let output: Output = try rig.settle(rig.interaction.handle(
                    event, viewport: rig.viewport, snapshot: rig.snapshot, state: rig.state, tick: rig.tick))
                #expect(output.actions.isEmpty && output.feedback.isEmpty && !output.cameraChanged, "\(event)")
            }
            for now in [Double.nan, Double.infinity] { try rig.settle(rig.interaction.time(now: now)) }
            #expect(rig.selected == selected && rig.wanted == wanted && rig.interaction.pending == pending)
            #expect(rig.interaction.orbit == orbit)
        }
        try rig.touch(.ended, from + Vec2(-48, 0))
        #expect(rig.wanted == 8 && rig.interaction.pending == nil && rig.sent.isEmpty, "the drag goes on and ends")
        rig.check()
    }

    @Test func interactionIsDeterministic() throws {
        let specs: [Transcript] = try Self.transcripts("touch") + (try Self.transcripts("mixed"))
        try #require(specs.count == 21)
        for spec in specs {
            let first: Rig = try Self.play(spec).rig
            let second: Rig = try Self.play(spec).rig
            #expect(first.outputs == second.outputs && first.feedback == second.feedback, "\(spec.id)")
            #expect(first.interaction.orbit == second.interaction.orbit && first.play == second.play, "\(spec.id)")
            #expect(first.outputs.count > spec.steps.count - 1, "\(spec.id)")
        }
    }

    /// The lines of a played transcript that the digest covers: outputs and results, no mesh and no camera number.
    static func lines(_ spec: Transcript, _ played: Played) -> String {
        var out: String = "\(spec.id) \(spec.method)\n"
        for output in played.rig.outputs {
            var words: [String] = []
            for action in output.actions { words.append(text(action) + " @\(action.tick)") }
            let selection: String = output.selection.map { "\($0.pendulum),\($0.slot)" } ?? "-"
            let pending: String = output.pending.map { "\($0.start)+\($0.steps)" } ?? "-"
            out += "\(words.joined(separator: ";")) \(selection) \(pending) \(output.wantedTick)"
            out += output.cameraChanged ? " camera\n" : "\n"
        }
        for item in played.rig.feedback {
            switch item {
            case .cue(let cue): out += "cue \(cue.rawValue)\n"
            case .announce(let text): out += "say \(text)\n"
            }
        }
        return out + played.rig.play.fingerprint + "\n"
    }

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        let fixture: Fixture = try Self.fixture.get()
        try #require(fixture.transcripts.count == 61)
        var text: String = ""
        var replays: FingerprintChain = FingerprintChain()
        for spec in fixture.transcripts {
            let tag: String = "\(spec.id) \(spec.method)"
            let first: Played = try Self.verify(spec)
            let second: Played = try Self.play(spec)
            #expect(first.rig.outputs == second.rig.outputs, "\(tag)")
            let own: String = Self.lines(spec, first)
            #expect(own == Self.lines(spec, second), "\(tag)")
            text += own
            // The Core alone replays the stated list to the same end.
            var stated: [Action] = []
            for (index, line) in spec.actions.enumerated() { stated.append(try Self.action(line, tick: index + 1)) }
            #expect(stated == first.rig.sent, "\(tag): the ticks count up from 1")
            let replay: String = PendulumTimeglassReplay.digest(first.rig.level, actions: first.rig.sent)
            #expect(replay == PendulumTimeglassReplay.digest(first.rig.level, actions: stated), "\(tag)")
            replays.append(replay)
        }
        #expect(replays.digest == fixture.digest, "the replay digest of the fixture")
        let hex: String = StableHash.sha256Hex(Array(text.utf8))
        if Self.pinnedInteractionDigest == "RECORD" {
            print("PROBE pt-interaction-digest \(hex)")
        } else {
            #expect(hex == Self.pinnedInteractionDigest)
        }
    }
}
