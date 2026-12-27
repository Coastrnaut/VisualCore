// PhaseGardenInteractionTests — feature R03-G21-06 T-R03G2106-005, 007, 010, 015, 023, 026, 031 (agent D)
// (FR-R03G2106-001 … 005, 007 … 012; SC-R03G2106-001 … 005, 008; spec US1 … US5, Edge Cases, Counterexamples;
// research D9 … D12; contract specs/r03-g21-06-touch-and-spatial-interaction/contracts/interaction.md). Host tests of
// the pure input controller, the picker and the texts of Phase Garden.
//
// The expected side never asks the controller or the picker:
//   - rules and readings: `PhaseGardenRun` and `PhaseGardenPlay` of the Core, and words of the spec (`Words`);
//   - `Oracle`: a two-sided ray test over the triangles of the drawn snapshot (`SceneTestGeometry`), nearest in depth,
//     else the piece whose projected triangles come nearest within 22 points. A triangle belongs to a slot or a flower
//     by its angle round the axis, to a bead by its distance from it, to a badge by its height; part codes are not
//     used. The trail field is written again: at the bed's top (y 0.10), from radius 2.20 to 0.20 beyond the last
//     tick. Field and cursor ring never win a near miss.
//   - camera: π ÷ 600 rad per point, and the limits of the shared framing written out.
//
// Fixture: Fixtures/interaction-transcripts.json (version 1, sorted keys), 61 transcripts. Actions and ticks are stated
// from the spec; fingerprints and the replay digest come from a separate Python reading of the rules. A step names a
// part, never a pixel; `Rig.point` finds the pixel. Steps:
//   - {"tap": part}; {"press": button}, a button of the rows or the screen: "slot-s", "wind-w" (0 calm, k + 1 flower
//     k), "undo"; {"key": name};
//   - {"access": [element, action]}: element "loop", "time", "flower-k", "view" (the container, action "reset") or
//     "nobody", an id that names no element;
//   - {"drag": [part, dx, dy]}, with "end": "second-finger" or "cancel" (else the finger lifts), or with "during": a
//     press, key or access step that arrives while the finger is down; the finger then moves on and lifts.
// Parts: "sector-s", "badge-s", "mark-s", "pointer", "flower-k", "bead-k-t", "ring", "field", "field-t", "empty".
// `ticks` holds the wanted tick after every step. Step i starts at 4 · i + 1 synthetic seconds.
//
// Actions are text without their tick: "setGust s0 f1", "setGust s0 calm", "undo", "redo", "restart", "commit".
import Foundation
import PhaseGardenCore
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreSimulation
@testable import PhaseGardenScene

@Suite("PhaseGardenInteraction")
struct PhaseGardenInteractionTests {
    typealias Level = PhaseGardenLevel
    typealias Snapshot = BloomSceneSnapshot
    typealias Action = PhaseGardenAction
    typealias Play = PhaseGardenPlay
    typealias Output = BloomInteractionOutput
    typealias Picking = PhaseGardenPicking
    typealias Map = PhaseGardenInputMap
    typealias Control = BloomControl
    typealias Run = PhaseGardenRun

    // MARK: Constants

    /// The interaction digest. "RECORD" prints the value as `PROBE pg-interaction-digest <hex>` and passes; the lead
    /// writes the value here after two equal host runs, and the test then asserts it.
    static let pinnedInteractionDigest: String =
        "2129aab69369d4e7b03987457122e71ff50abfd6f603a1489c25ec5f0b65479f"
    static let phone: Vec2 = Vec2(390, 844)
    static let wide: Vec2 = Vec2(844, 390)
    static let perPoint: Double = Double.pi / 600
    static let touchRadius: Double = 22
    static let finished: String = "Solved \u{2014} this level is finished"
    static let impossible: String = "No wind loop makes this garden bloom together"
    static let notSolved: String = "Not solved yet"
    static let selectFirst: String = "Select a slot first"
    static let wiltID: String = "r03-g21-cx-wilt"
    static let four: [String] = ["pg-001", "pg-021", "pg-041", "pg-081"]

    enum FixtureError: Error { case missing(String), unknown(String), refused(String) }

    // MARK: Levels

    static let entries: Result<[PhaseGardenCurriculumEntry], any Error> = loadEntries()

    static func loadEntries() -> Result<[PhaseGardenCurriculumEntry], any Error> {
        do { return .success(try PhaseGardenCurriculum.load().entries) } catch { return .failure(error) }
    }

    static func entry(_ id: String) throws -> PhaseGardenCurriculumEntry {
        for entry in try entries.get() where entry.level.id == id { return entry }
        throw FixtureError.missing(id)
    }

    /// Counterexample 2 of R03-G21-01, rebuilt (a test target cannot import another): no loop syncs it.
    static func wiltLevel() throws -> Level {
        try Level(id: wiltID, periods: [3, 3], phases: [0, 2], stamina: [1, 0], linkFrom: [0], linkTo: [1],
                  linkNudge: [1], loop: 2, gusts: [0, 0], locked: [], hold: 2, horizon: 8, budget: 3,
                  certifiedImpossible: true)
    }

    static func level(_ id: String) throws -> Level { id == wiltID ? try wiltLevel() : try entry(id).level }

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
        for move in try entry(id).moves { out.append("setGust s\(move.slot) \(flowerID(move.value))") }
        return out
    }

    // MARK: Text forms

    /// The rules' name of wind `wind`.
    static func flowerID(_ wind: Int) -> String { wind == 0 ? "calm" : "f\(wind - 1)" }

    static func text(_ action: Action) -> String {
        switch action {
        case .setGust(let slot, let flower, _): return "setGust \(slot) \(flower)"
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
        case "setGust":
            try #require(words.count == 3, "action \(text)")
            return .setGust(slot: words[1], flower: words[2], tick: tick)
        case "undo": return .undo(tick: tick)
        case "redo": return .redo(tick: tick)
        case "restart": return .restart(tick: tick)
        case "commit": return .commit(tick: tick)
        default: throw FixtureError.unknown("action \(text)")
        }
    }

    static func spoken(_ feedback: [BloomFeedback]) -> [String] {
        var out: [String] = []
        for case .announce(let text) in feedback { out.append(text) }
        return out
    }

    static func cues(_ feedback: [BloomFeedback]) -> [ActionRejected.Cue] {
        var out: [ActionRejected.Cue] = []
        for case .cue(let cue) in feedback { out.append(cue) }
        return out
    }

    static func joined(_ feedback: [BloomFeedback]) -> String { spoken(feedback).joined(separator: " | ") }

    /// The sentences of the spec, written again.
    enum Words {
        static func wind(_ wind: Int) -> String { wind == 0 ? "Calm" : "Blow on flower \(wind - 1)" }

        static func edit(_ slot: Int, _ wind: Int) -> String {
            wind == 0 ? "Slot \(slot) is calm" : "Slot \(slot) blows on flower \(wind - 1)"
        }

        /// The verdict the picture shows.
        static func verdict(_ level: Level, _ gusts: GustLoop) -> String {
            switch Run.physicalJudge(level, gusts) {
            case .synced(let tick): return "All flowers bloom together at tick \(tick)"
            case .wilted(let tick, let flower): return "Flower \(flower) wilts at tick \(tick)"
            case .unsynced, .impossible: return "The flowers do not bloom together and hold in time"
            }
        }

        /// The first part of a reading: the tick, the slot before it and the slot after it.
        static func moment(_ tick: Int, _ level: Level) -> String {
            var text: String = "tick \(tick) of \(level.horizon)"
            if tick > 0 { text += ", reached by slot \((tick - 1) % level.loop)" }
            return text + (tick < level.horizon ? ", next slot \(tick % level.loop)" : ", no slot acts next")
        }
    }

    // MARK: Parts, written again

    /// A piece a touch can meet. The pointer and the ring are pieces of their own.
    enum Part: Hashable, Sendable {
        case sector(Int), badge(Int), mark(Int), pointer, flower(Int), bead(Int, Int), ring, field
    }

    static func part(_ name: String) throws -> Part {
        let words: [Substring] = name.split(separator: "-")
        var numbers: [Int] = []
        for word in words.dropFirst() {
            guard let number = Int(word) else { throw FixtureError.unknown("part \(name)") }
            numbers.append(number)
        }
        switch (words.first ?? "", numbers.count) {
        case ("sector", 1): return .sector(numbers[0])
        case ("badge", 1): return .badge(numbers[0])
        case ("mark", 1): return .mark(numbers[0])
        case ("pointer", 0): return .pointer
        case ("flower", 1): return .flower(numbers[0])
        case ("bead", 2): return .bead(numbers[0], numbers[1])
        case ("ring", 0): return .ring
        case ("field", 0), ("field", 1): return .field
        default: throw FixtureError.unknown("part \(name)")
        }
    }

    /// The pick id of a part by the table of data-model.md §Pick ids.
    static func id(_ part: Part) -> Int {
        switch part {
        case .sector(let s): return Picking.dialBase + s
        case .badge(let s): return Picking.dialBase + 8 + s
        case .mark(let s): return Picking.dialBase + 16 + s
        case .flower(let k): return Picking.flowerBase + k
        case .bead(let k, let t): return Picking.beadBase + 128 * k + t
        case .pointer: return Picking.pointerID
        case .ring: return Picking.ringID
        case .field: return Picking.fieldID
        }
    }

    /// The control a part stands for while the picture rests at `tick`.
    static func control(_ part: Part, _ level: Level, tick: Int) -> Control {
        switch part {
        case .sector(let s), .badge(let s), .mark(let s): return .slot(s)
        case .pointer: return .slot(tick % level.loop)
        case .flower(let k): return .flower(k)
        case .bead(let k, let t): return .bead(flower: k, tick: t)
        case .ring, .field: return .time
        }
    }

    /// Every part of a level with the loop `gusts`.
    static func parts(_ level: Level, _ gusts: GustLoop) -> Set<Part> {
        var out: Set<Part> = [.pointer, .ring, .field]
        for s in 0..<level.loop {
            out.formUnion([.sector(s), .mark(s)])
            if gusts.values[s] > 0 { out.insert(.badge(s)) }
        }
        for k in 0..<level.flowerCount {
            out.insert(.flower(k))
            for t in 0...level.horizon { out.insert(.bead(k, t)) }
        }
        return out
    }

    /// The place on spoke `spoke` of `count`, clockwise from the far side.
    static func place(_ radius: Double, _ spoke: Double, _ count: Int, _ y: Double) -> Vec3 {
        let angle: Double = 2 * Double.pi * spoke / Double(count)
        return Vec3(radius * sin(angle), y, -radius * cos(angle))
    }

    static func ringRadius(_ tick: Double) -> Double { 2.40 + 0.40 * tick }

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

        /// Whether the projected box, and so every triangle, lies farther than `limit` from `p`.
        func isFar(_ p: Vec2, _ view: View, limit: Double) -> Bool {
            var least: Vec2 = Vec2(1e9, 1e9)
            var most: Vec2 = Vec2(-1e9, -1e9)
            for i in 0..<8 {
                let corner: Vec3 = Vec3(i & 1 == 0 ? low.x : high.x, i & 2 == 0 ? low.y : high.y,
                                        i & 4 == 0 ? low.z : high.z)
                guard let q = view.screen(corner) else { return false }
                least = Vec2(min(least.x, q.x), min(least.y, q.y))
                most = Vec2(max(most.x, q.x), max(most.y, q.y))
            }
            return max(least.x - p.x, p.x - most.x, least.y - p.y, p.y - most.y) > limit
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
        typealias Tests = PhaseGardenInteractionTests
        var pieces: [Part: Piece] = [:]

        init(_ snapshot: Snapshot, _ level: Level) throws {
            for part in snapshot.parts {
                let mesh: Mesh = part.mesh
                for i in stride(from: 0, to: mesh.indices.count, by: 3) {
                    let a: Vec3 = mesh.positions[Int(mesh.indices[i])]
                    let b: Vec3 = mesh.positions[Int(mesh.indices[i + 1])]
                    let c: Vec3 = mesh.positions[Int(mesh.indices[i + 2])]
                    guard let owner = try Self.owner(part, (a + b + c) / 3, level) else { continue }
                    for p in [a, b, c] { pieces[owner, default: Piece()].add(p) }
                }
            }
            // One band per tick, so a point can be asked for in the band of a tick.
            for t in 0...level.horizon {
                let inner: Double = Tests.ringRadius(Double(t)) - 0.20
                for i in 0..<72 {
                    let a: Vec3 = Tests.place(inner, Double(i), 72, 0.10)
                    let b: Vec3 = Tests.place(inner, Double(i + 1), 72, 0.10)
                    let c: Vec3 = Tests.place(inner + 0.40, Double(i + 1), 72, 0.10)
                    let d: Vec3 = Tests.place(inner + 0.40, Double(i), 72, 0.10)
                    for p in [a, b, c, a, c, d] { pieces[.field, default: Piece()].add(p) }
                }
            }
        }

        /// The part a triangle with centroid `m` belongs to; nil for bed, links and verdict.
        static func owner(_ part: BloomScenePart, _ m: Vec3, _ level: Level) throws -> Part? {
            let radius: Double = (m.x * m.x + m.z * m.z).squareRoot()
            switch part.kind {
            case .ground, .pollen, .verdict: return nil
            case .flower: return .flower(part.index)
            case .cursor: return radius < 1.5 ? .pointer : .ring
            case .trail:
                let t: Int = Int(((radius - 2.40) / 0.40).rounded())
                let isNear: Bool = abs(radius - Tests.ringRadius(Double(t))) < 0.17
                try #require(t >= 0 && t <= level.horizon && isNear, "a bead between ticks")
                return .bead(part.index, t)
            case .loop:
                let turn: Double = atan2(m.x, -m.z) / (2 * Double.pi) * Double(level.loop)
                let s: Int = (Int(turn.rounded()) + level.loop) % level.loop
                if radius > 0.75 { return .mark(s) }
                return m.y > 0.2801 ? .badge(s) : .sector(s)
            }
        }

        /// The nearest surface under `p`.
        func surface(_ p: Vec2, _ view: View) -> Part? {
            let ray: (origin: Vec3, direction: Vec3) = view.ray(p)
            var best: (part: Part, distance: Double)?
            for (part, piece) in pieces {
                guard let t = piece.entry(ray.origin, ray.direction) else { continue }
                if t < best?.distance ?? Double.infinity { best = (part, t) }
            }
            return best?.part
        }

        /// What a touch at `p` names: the nearest surface, else the nearest piece but field and ring within `radius`.
        func answer(_ p: Vec2, _ view: View, radius: Double = Tests.touchRadius) -> Part? {
            if let hit = surface(p, view) { return hit }
            var best: (part: Part, distance: Double)?
            for (part, piece) in pieces where part != .field && part != .ring {
                if piece.isFar(p, view, limit: radius) { continue }
                let d: Double = piece.screenDistance(p, view)
                if d <= radius, d < best?.distance ?? Double.infinity { best = (part, d) }
            }
            return best?.part
        }
    }

    // MARK: Rig — the presenter's side

    /// Every level at its start, drawn once for the tests that go through the whole curriculum.
    private static let drawn: Result<[(level: Level, snapshot: Snapshot)], any Error> = Result {
        var out: [(level: Level, snapshot: Snapshot)] = []
        for entry in try entries.get() { out.append((entry.level, try Rig(play: Play(level: entry.level)).snapshot)) }
        try #require(out.count == 100)
        return out
    }

    static func starts() throws -> [Rig] {
        var out: [Rig] = []
        for start in try drawn.get() { out.append(try Rig(play: Play(level: start.level), drawn: start.snapshot)) }
        return out
    }

    struct Rig {
        typealias Tests = PhaseGardenInteractionTests

        let level: Level
        let cache: BloomSceneCache
        let tier: Int
        var play: Play
        var snapshot: Snapshot
        var present: BloomPresent
        var upper: Snapshot?
        var interaction: PhaseGardenInteraction
        var viewport: Vec2
        /// The next action tick.
        var tick: Int
        var clock: Double = 0
        var sent: [Action] = []
        var refusals: [ActionRejected.Reason] = []
        var feedback: [BloomFeedback] = []
        var outputs: [Output] = []
        /// Breaches of the output contract; every test that plays ends with `check()`.
        var problems: [String] = []
        private var kept: Oracle?

        init(_ id: String, after setup: [String] = [], viewport: Vec2 = Tests.phone, tier: Int = 3) throws {
            try self.init(play: try Tests.played(id, setup), viewport: viewport, tier: tier)
        }

        /// `drawn` is the snapshot of the first state when a caller has it already.
        init(play: Play, viewport: Vec2 = Tests.phone, tier: Int = 3, drawn: Snapshot? = nil) throws {
            self.play = play
            self.viewport = viewport
            self.tier = tier
            level = play.level
            cache = BloomSceneCache(level: play.level)
            let focus: Int = PhaseGardenSceneCompiler.focusTick(play.level, gusts: play.gusts)
            snapshot = try drawn ?? cache.snapshot(gusts: play.gusts, tick: focus, tier: tier)
            try #require(snapshot.tick == focus && snapshot.gusts == play.gusts && snapshot.tier == tier)
            present = BloomPresent(tick: focus)
            interaction = PhaseGardenInteraction(level: play.level, snapshot: snapshot, play: play,
                                                 aspect: viewport.x / viewport.y)
            tick = (play.tick ?? 0) + 1
            try #require(interaction.wantedTick == focus && interaction.selection == nil
                         && interaction.pending == nil, "\(play.level.id): the first state")
        }

        var state: BloomInputState { BloomInputState(play: play, present: present, upper: upper) }
        var view: View { View(interaction.camera, viewport) }
        var wanted: Int { interaction.wantedTick }
        /// [0, slot, candidate], [1, flower] or nothing.
        var selected: [Int] { Tests.numbers(interaction.selection) }
        var spoken: [String] { Tests.spoken(feedback) }
        /// The reading of tick `t` as the map gives it; `readingsAgreeWithDescribe` proves it against the rules.
        func reading(_ t: Int) -> String { Map.timeValue(t, level: level, gusts: play.gusts) }

        func check(_ sourceLocation: SourceLocation = #_sourceLocation) {
            #expect(problems.isEmpty, "\(level.id): \(problems)", sourceLocation: sourceLocation)
        }

        /// Draws the play at the wanted tick, at rest.
        mutating func draw() throws {
            guard snapshot.gusts != play.gusts || snapshot.tick != wanted || present.share != 0 || upper != nil else {
                return
            }
            snapshot = try cache.snapshot(gusts: play.gusts, tick: wanted, tier: tier)
            present = BloomPresent(tick: wanted)
            upper = nil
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
            guard let p = try visible(name, room: room) else {
                throw FixtureError.missing("\(level.id): a visible point of \(name)")
            }
            return p
        }

        /// As `point`; nil for a part that is hidden or outside the view.
        mutating func visible(_ name: String, room: Vec2 = Vec2(0, 0)) throws -> Vec2? {
            let oracle: Oracle = try self.oracle()
            let view: View = self.view
            let part: Part = try Tests.part(name)
            let piece: Piece = try #require(oracle.pieces[part], "\(level.id): no part \(name)")
            let words: [Substring] = name.split(separator: "-")
            let band: Double? = part == .field && words.count == 2 ? Double(words[1]) : nil
            let middle: Vec2 = view.screen((piece.low + piece.high) / 2) ?? Vec2(0, 0)
            var found: [(point: Vec2, away: Double)] = []
            for i in stride(from: 0, to: piece.corners.count, by: 3) {
                let centre: Vec3 = (piece.corners[i] + piece.corners[i + 1] + piece.corners[i + 2]) / 3
                let radius: Double = (centre.x * centre.x + centre.z * centre.z).squareRoot()
                if let band, abs(radius - Tests.ringRadius(band)) > 0.17 { continue }
                guard let p = view.screen(centre), view.holds(p), view.holds(p + room) else { continue }
                found.append((p, (p - middle).length))
            }
            found.sort { $0.away < $1.away }
            for candidate in found where oracle.surface(candidate.point, view) == part { return candidate.point }
            return nil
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
        mutating func command(_ command: BloomKeyCommand) throws -> Output {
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

        mutating func select(_ s: Int) throws {
            try command(.selectSlot(s))
            try #require(selected == [0, s, play.gusts.values[s]], "\(level.id): slot \(s)")
        }

        mutating func show(_ t: Int) throws {
            for _ in 0..<level.horizon where wanted != t { try command(.moveTick(t > wanted ? 1 : -1)) }
            try #require(wanted == t && snapshot.tick == t, "\(level.id): tick \(t)")
        }

        // MARK: Fixture steps

        mutating func run(_ step: Step) throws {
            switch step {
            case .tap(let part): try tap(try point(part), gap: 0)
            case .press(let name): try command(try Tests.button(name))
            case .key(let name):
                let key: Tests.Key = try #require(Tests.keys[name], "key \(name)")
                let found: BloomKeyCommand? = SceneKeyBinding<BloomKeyCommand>.command(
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
            if element == "view" {
                // The container's custom action.
                try #require(name == "reset", "view action \(name)")
                try access(.resetView, -1)
                return
            }
            let id: Int = try Tests.elementID(element, level)
            switch name {
            case "activate": try access(.activate, id)
            case "increment": try access(.increment, id)
            case "decrement": try access(.decrement, id)
            default:
                // Only an action that the element offers now can be chosen.
                let offered: [ObjectControl] = Map.controls(level: level, play: play, selection: interaction.selection,
                                                            wantedTick: wanted)
                let own: ObjectControl? = offered.first { $0.id == id }
                try #require(own?.actions.contains(name) == true, "\(element) does not offer \(name)")
                try access(.named(name), id)
            }
        }
    }

    static func numbers(_ selection: BloomSelection?) -> [Int] {
        switch selection {
        case .slot(let s, let candidate)?: return [0, s, candidate]
        case .flower(let k)?: return [1, k]
        case nil: return []
        }
    }

    /// The command behind a button of the rows or of the screen.
    static func button(_ name: String) throws -> BloomKeyCommand {
        let words: [Substring] = name.split(separator: "-")
        let number: Int? = words.count == 2 ? Int(words[1]) : nil
        switch (words.first ?? "", number) {
        case ("slot", let slot?): return .selectSlot(slot)
        case ("wind", let wind?): return .setWind(wind)
        case ("undo", nil): return .undo
        default: throw FixtureError.unknown("button \(name)")
        }
    }

    static func elementID(_ name: String, _ level: Level) throws -> Int {
        switch name {
        case "loop": return Map.loopElementID
        case "time": return Map.timeElementID
        // Beyond every element: flowers have their own numbers.
        case "nobody": return max(Map.loopElementID, Map.timeElementID, level.flowerCount) + 1
        default:
            guard case .flower(let k) = try part(name) else { throw FixtureError.unknown("element \(name)") }
            return k
        }
    }

    // MARK: The fixture

    struct Key: Sendable {
        let input: String
        let modifiers: SceneKeyModifiers
    }

    static let keys: [String: Key] = [
        "tab": Key(input: "\t", modifiers: []), "shift-tab": Key(input: "\t", modifiers: [.shift]),
        "f": Key(input: "f", modifiers: []), "shift-f": Key(input: "f", modifiers: [.shift]),
        "up": Key(input: SceneKeyInput.upArrow, modifiers: []),
        "down": Key(input: SceneKeyInput.downArrow, modifiers: []),
        "right": Key(input: SceneKeyInput.rightArrow, modifiers: []),
        "left": Key(input: SceneKeyInput.leftArrow, modifiers: []),
        "shift-right": Key(input: SceneKeyInput.rightArrow, modifiers: [.shift]),
        "shift-left": Key(input: SceneKeyInput.leftArrow, modifiers: [.shift]),
        "return": Key(input: "\r", modifiers: []), "escape": Key(input: SceneKeyInput.escape, modifiers: []),
        "cmd-z": Key(input: "z", modifiers: [.command]), "shift-cmd-z": Key(input: "z", modifiers: [.shift, .command]),
        "cmd-r": Key(input: "r", modifiers: [.command]), "space": Key(input: " ", modifiers: []),
        "0": Key(input: "0", modifiers: []),
    ]

    enum DragEnd: String, Sendable { case lift, cancel, secondFinger = "second-finger" }

    /// Holds a step inside another one.
    final class StepBox: Sendable {
        let step: Step
        init(_ step: Step) { self.step = step }
    }

    enum Step: Decodable, Sendable {
        case tap(String), press(String), key(String)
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
            case ["press"]:
                let name: String = try box.decode(String.self, forKey: key("press"))
                _ = try PhaseGardenInteractionTests.button(name)
                self = .press(name)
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

    static func decoded(_ data: Data) throws -> Fixture {
        let made: Fixture = try JSONDecoder().decode(Fixture.self, from: data)
        guard made.version == 1 else { throw FixtureError.unknown("version \(made.version)") }
        for spec in made.transcripts where !["touch", "key", "accessibility", "mixed"].contains(spec.method) {
            throw FixtureError.unknown("method \(spec.method)")
        }
        return made
    }

    static func loadFixture() -> Result<Fixture, any Error> {
        guard let url = Bundle.module.url(forResource: "interaction-transcripts", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            return .failure(FixtureError.missing("interaction-transcripts.json"))
        }
        do { return .success(try decoded(try Data(contentsOf: url))) } catch { return .failure(error) }
    }

    static func transcripts(_ method: String) throws -> [Transcript] {
        try fixture.get().transcripts.filter { $0.method == method }
    }

    struct Played {
        let rig: Rig
        let ticks: [Int]
        var actions: [String] {
            var out: [String] = []
            for action in rig.sent { out.append(PhaseGardenInteractionTests.text(action)) }
            return out
        }
    }

    /// Plays a transcript from the level's start in the authored view.
    static func play(_ spec: Transcript, tier: Int = 3) throws -> Played {
        try #require(spec.viewport.count == 2)
        var rig: Rig = try Rig(spec.level, viewport: Vec2(spec.viewport[0], spec.viewport[1]), tier: tier)
        var ticks: [Int] = []
        for (index, step) in spec.steps.enumerated() {
            let time: Double = 4 * Double(index) + 1
            try #require(time > rig.clock + 0.5, "\(spec.id): two steps overlap")
            rig.clock = time
            try rig.run(step)
            ticks.append(rig.wanted)
        }
        return Played(rig: rig, ticks: ticks)
    }

    /// Plays `spec` and compares it with its own expected lists.
    @discardableResult
    static func verify(_ spec: Transcript, tier: Int = 3) throws -> Played {
        let played: Played = try play(spec, tier: tier)
        let tag: String = "\(spec.id) \(spec.method)"
        #expect(played.actions == spec.actions, "\(tag)")
        #expect(played.ticks == spec.ticks, "\(tag)")
        #expect(played.rig.play.fingerprint == spec.fingerprint, "\(tag)")
        #expect(played.rig.refusals.isEmpty && played.rig.interaction.pending == nil, "\(tag)")
        played.rig.check()
        return played
    }

    // MARK: - T-005 The frame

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
            #expect(!spec.steps.isEmpty && spec.steps.count == spec.ticks.count, "\(spec.id)")
            let horizon: Int = try Self.level(spec.level).horizon
            for tick in spec.ticks { #expect((0...horizon).contains(tick), "\(spec.id)") }
            // The stated fingerprint is that of the stated actions, by the Core alone.
            #expect(try Self.played(spec.level, spec.actions).fingerprint == spec.fingerprint, "\(spec.id)")
        }
        #expect(counts == ["touch": 20, "key": 20, "accessibility": 20, "mixed": 1])
        #expect(ids["touch"] == ids["key"] && ids["touch"] == ids["accessibility"])
        let bad: [String] = ["{\"swipe\":\"field\"}", "{\"tap\":\"field\",\"key\":\"tab\"}", "{\"drag\":[\"field\",1]}",
                             "{\"drag\":[\"field\",1,0],\"end\":\"later\"}", "{\"press\":\"petal-1\"}", "{}"]
        for text in bad {
            #expect(throws: (any Error).self) { try JSONDecoder().decode(Step.self, from: Data(text.utf8)) }
        }
        let head: String = "{\"digest\":\"\",\"transcripts\":[{\"actions\":[],\"fingerprint\":\"\",\"id\":\"a\","
        let tail: String = "\"level\":\"pg-001\",\"steps\":[],\"ticks\":[],\"viewport\":[1,1],\"method\":"
        for (method, version, isGood) in [("touch", 1, true), ("pencil", 1, false), ("touch", 2, false)] {
            let data: Data = Data((head + tail + "\"\(method)\"}],\"version\":\(version)}").utf8)
            if isGood { #expect(try Self.decoded(data).transcripts.count == 1) } else {
                #expect(throws: FixtureError.self, "\(method) \(version)") { try Self.decoded(data) }
            }
        }
        #expect(throws: FixtureError.self) { try Self.level("pg-999") }
    }

    struct Facts {
        let id: String
        /// Flowers, slots, horizon, budget.
        let counts: [Int]
        let locked: [Int]
        let start: [Int]
        let first: Int
        let moves: [[Int]]
    }

    /// The table of tasks.md §Fixtures.
    static let facts: [Facts] = [
        Facts(id: "pg-001", counts: [2, 3, 4, 5], locked: [], start: [0, 2, 2], first: 3, moves: [[0, 2]]),
        Facts(id: "pg-002", counts: [2, 3, 4, 5], locked: [0], start: [1, 2, 1], first: 3, moves: [[2, 2]]),
        Facts(id: "pg-019", counts: [2, 3, 3, 6], locked: [0], start: [2, 0, 0], first: 3, moves: [[1, 1], [2, 1]]),
        Facts(id: "pg-021", counts: [3, 4, 5, 6], locked: [0, 3], start: [0, 3, 1, 3], first: 3,
              moves: [[1, 2], [2, 2]]),
        Facts(id: "pg-041", counts: [3, 5, 7, 6], locked: [1, 2], start: [1, 0, 3, 3, 2], first: 5,
              moves: [[0, 3], [3, 1], [4, 1]]),
        Facts(id: "pg-061", counts: [3, 7, 13, 7], locked: [0, 3], start: [2, 3, 3, 3, 0, 2, 1], first: 6,
              moves: [[1, 1], [2, 1], [4, 1], [5, 1]]),
        Facts(id: "pg-081", counts: [3, 8, 11, 7], locked: [1, 4], start: [1, 2, 1, 2, 3, 3, 2, 1], first: 6,
              moves: [[0, 3], [2, 3], [3, 3], [6, 3], [7, 3]]),
        Facts(id: "pg-096", counts: [3, 8, 16, 7], locked: [0, 2, 3], start: [2, 1, 2, 2, 1, 2, 2, 1], first: 16,
              moves: [[1, 2], [4, 2], [5, 1], [6, 1], [7, 3]]),
    ]

    @Test func levelFactsMatchTheFixture() throws {
        #expect(try Self.entries.get().count == 100)
        for facts in Self.facts {
            let entry: PhaseGardenCurriculumEntry = try Self.entry(facts.id)
            let level: Level = entry.level
            #expect([level.flowerCount, level.loop, level.horizon, level.budget] == facts.counts, "\(facts.id)")
            #expect(level.locked == facts.locked && level.gusts == facts.start, "\(facts.id)")
            #expect(PhaseGardenSceneCompiler.focusTick(level, gusts: level.startGusts) == facts.first, "\(facts.id)")
            var moves: [[Int]] = []
            var loop: GustLoop = level.startGusts
            for move in entry.moves {
                moves.append([move.slot, move.value])
                loop = try #require(Run.applied(level, loop, move), "\(facts.id)")
            }
            #expect(moves == facts.moves && loop == entry.target, "\(facts.id)")
        }
        let wilt: Level = try Self.wiltLevel()
        #expect(wilt.certifiedImpossible && Run.judge(wilt, wilt.startGusts) == .impossible)
        #expect(Run.physicalJudge(wilt, wilt.startGusts) == .wilted(tick: 1, flower: 1))
    }

    static let settingNames: [String] = ["stepTravel", "touchRadius", "highlightGain", "contrastGain", "turnRest",
                                         "cutGap"]
    static let standardValues: [Double] = [24, 22, 0.2, 0.8, 6, 10]

    static func settings(_ v: [Double]) throws -> BloomInputSettings {
        try BloomInputSettings(stepTravel: v[0], touchRadius: v[1], highlightGain: v[2], contrastGain: v[3],
                               turnRest: Int(v[4]), cutGap: Int(v[5]))
    }

    /// The refusal of `v`, nil when it is accepted.
    static func refusal(_ v: [Double]) throws -> BloomInputError? {
        do {
            _ = try settings(v)
            return nil
        } catch {
            return try #require(error as? BloomInputError)
        }
    }

    @Test func inputSettingsRefuseOutOfRange() throws {
        let standard: BloomInputSettings = BloomInputSettings.standard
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
                let refused: BloomInputError = try #require(try Self.refusal(v),
                                                            "\(Self.settingNames[i]) \(value) accepted")
                #expect(refused.reasonCode == "r3-g21.input")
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
        // The ends of the ranges are allowed; the contrast gain may equal the gain, not lie below it.
        #expect(try Self.refusal([8, 22, 0, 0, 6, 10]) == nil)
        #expect(try Self.refusal([64, 44, 1, 1, 60, 60]) == nil)
        #expect(try Self.refusal([24, 22, 0.6, 0.5, 6, 10]) == .setting(name: "contrastGain", value: 0.5))
    }

    @Test func gainFollowsIncreaseContrast() throws {
        #expect(BloomInputSettings.standard.gain(increaseContrast: false) == 0.2)
        #expect(BloomInputSettings.standard.gain(increaseContrast: true) == 0.8)
        let other: BloomInputSettings = try Self.settings([24, 22, 0.3, 0.6, 6, 10])
        #expect(other.gain(increaseContrast: false) == 0.3 && other.gain(increaseContrast: true) == 0.6)
    }

    // MARK: - T-007 Pickables and targets

    @Test func pickIdsAreDisjoint() {
        var dial: [Int] = []
        var flowers: [Int] = []
        var beads: [Int] = []
        for s in 0..<8 { dial += [Self.id(.sector(s)), Self.id(.badge(s)), Self.id(.mark(s))] }
        for k in 0..<4 {
            flowers.append(Self.id(.flower(k)))
            for t in 0...120 { beads.append(Self.id(.bead(k, t))) }
        }
        let single: [Int] = [Picking.pointerID, Picking.ringID, Picking.fieldID]
        let sizes: [Int] = [dial.count, flowers.count, single.count, beads.count]
        #expect(sizes == [24, 4, 3, 484])
        let all: [Int] = dial + flowers + single + beads + [Picking.blockerID]
        #expect(all.count == 516 && Set(all).count == all.count, "two blocks share an id")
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
        var mostLevel: String = ""
        var bytes: Int = 0
        for rig in try Self.starts() {
            let oracle: Oracle = try Oracle(rig.snapshot, rig.level)
            let pickables: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level, state: rig.state)
            var expected: [Int: Part] = [:]
            for part in Self.parts(rig.level, rig.play.gusts) { expected[Self.id(part)] = part }
            var ids: [Int] = []
            var vertices: Int = 0
            for pickable in pickables {
                ids.append(pickable.id)
                guard let part = expected[pickable.id], let piece = oracle.pieces[part] else {
                    Issue.record("\(rig.level.id): pickable \(pickable.id) names no part")
                    continue
                }
                let own: (piece: Piece, vertices: Int) = try Self.used(pickable)
                vertices += own.vertices
                let low: Vec3 = own.piece.low - piece.low
                let high: Vec3 = own.piece.high - piece.high
                // The field is one flat ring of any segment count; every other pickable is the drawn piece itself.
                let gap: Double = part == .field ? max(Vec2(low.x, low.z).length, Vec2(high.x, high.z).length)
                    : max(low.length, high.length)
                #expect(gap < 1e-6, "\(rig.level.id) \(part): off by \(gap)")
                if part == .field {
                    #expect(abs(low.y) < 0.02 && abs(high.y) < 0.02, "\(rig.level.id): the field")
                } else {
                    #expect(own.piece.corners.count == piece.corners.count, "\(rig.level.id) \(part): triangles")
                }
            }
            #expect(ids == expected.keys.sorted(), "\(rig.level.id): every part once, in id order")
            if ids.count > most { (most, mostLevel) = (ids.count, rig.level.id) }
            bytes = max(bytes, vertices * MemoryLayout<Vec3>.stride)
        }
        print("PROBE pg-pickables most \(most) \(mostLevel) vertex-bytes \(bytes)")
        #expect(most == 81 && bytes < 1_000_000)
        #expect(try Self.level("pg-096").loop == 8)

        // A corolla that has not opened yet is no surface: pg-001 opens flower 0 on the step from tick 2 to 3.
        let step: Moving = try Moving("pg-001", from: 2)
        let head: Vec3 = Self.place(1.60, 0, 2, 0.86)
        for (frame, isOpen) in [(1, false), (step.length - 1, true)] {
            let state: BloomInputState = try step.state(frame)
            let pickables: [Pickable] = Picking.pickables(step.lower, level: step.level, state: state)
            let flower: Pickable = try #require(pickables.first { $0.id == Picking.flowerBase })
            var reach: Double = 0
            for corner in try Self.used(flower).piece.corners {
                reach = max(reach, Vec2(corner.x - head.x, corner.z - head.z).length)
            }
            // Petals end at 0.42, the corolla at 0.52.
            #expect((reach > 0.45) == isOpen, "frame \(frame): \(reach)")
        }
    }

    /// The step of `id` at its start from tick `from` to the next, as the lit drawing plays it.
    struct Moving {
        let level: Level
        let play: Play
        let lower: Snapshot
        let upper: Snapshot
        let length: Int
        let look: BloomLook

        init(_ id: String, from tick: Int, tier: Int = 0) throws {
            let entry: PhaseGardenCurriculumEntry = try PhaseGardenInteractionTests.entry(id)
            level = entry.level
            play = Play(level: level)
            let cache: BloomSceneCache = BloomSceneCache(level: level)
            lower = try cache.snapshot(gusts: play.gusts, tick: tick, tier: tier)
            upper = try cache.snapshot(gusts: play.gusts, tick: tick + 1, tier: tier)
            look = BloomLookTable.standard.looks[tier]
            length = look.stepLength(variety: BloomVariety(entry: entry))
        }

        func present(_ frame: Int) throws -> BloomPresent {
            BloomPresent(blend: try #require(TickBlend(from: lower.tick, to: upper.tick, frame: frame, length: length)))
        }

        func state(_ frame: Int) throws -> BloomInputState {
            BloomInputState(play: play, present: try present(frame), upper: upper)
        }
    }

    @Test func elementFramesUseTheElementIds() throws {
        for rig in try Self.starts() {
            let oracle: Oracle = try Oracle(rig.snapshot, rig.level)
            let frames: [Pickable] = Picking.elementPickables(rig.snapshot, level: rig.level, state: rig.state)
            let controls: [ObjectControl] = Map.controls(level: rig.level, play: rig.play, selection: nil,
                                                         wantedTick: rig.wanted)
            #expect(frames.count == controls.count, "\(rig.level.id)")
            #expect(Set(frames.map(\.id)) == Set(controls.map(\.id)), "\(rig.level.id): every control has a frame")
            var ids: Set<Int> = [Map.loopElementID, Map.timeElementID]
            for k in 0..<rig.level.flowerCount {
                ids.insert(k)
                let frame: Pickable = try #require(frames.first { $0.id == k }, "\(rig.level.id): flower \(k)")
                let piece: Piece = try #require(oracle.pieces[.flower(k)])
                // The contract leaves the shape open: a mesh, or the box of what is drawn.
                let low: Vec3
                let high: Vec3
                if case .box(let least, let most) = frame.shape { (low, high) = (least, most) } else {
                    let own: Piece = try Self.used(frame).piece
                    (low, high) = (own.low, own.high)
                }
                #expect((low - piece.low).length < 1e-6 && (high - piece.high).length < 1e-6,
                        "\(rig.level.id): flower \(k)")
            }
            #expect(ids.count == rig.level.flowerCount + 2 && Set(frames.map(\.id)) == ids, "\(rig.level.id)")
        }
    }

    /// `rig`'s snapshot with one part whose vertices no longer fit its codes: a small ball inside the part is merged
    /// into it, so nothing is seen of it.
    static func forged(_ real: Snapshot, _ kind: BloomPartKind, at place: Vec3) throws -> Snapshot {
        var parts: [BloomScenePart] = []
        for part in real.parts {
            guard part.kind == kind, part.index == 0 else {
                parts.append(part)
                continue
            }
            let ball: Mesh = try Mesh.sphere(centre: place, radius: 0.01, segments: 4)
            parts.append(BloomScenePart(kind: kind, index: 0, mesh: try Mesh.merged([part.mesh, ball]),
                                        records: part.records, role: part.role))
        }
        return Snapshot(fingerprint: real.fingerprint, gusts: real.gusts, tick: real.tick, tier: real.tier,
                        detailTier: real.detailTier, parts: parts, trails: real.trails, flowers: real.flowers,
                        verdict: real.verdict, readout: real.readout, judgement: real.judgement,
                        vertexCount: real.vertexCount, drawCalls: real.drawCalls, boundsCentre: real.boundsCentre,
                        boundsRadius: real.boundsRadius)
    }

    @Test func failedCodesOnlyBlock() throws {
        // The dial.
        var rig: Rig = try Rig("pg-041")
        var names: [String] = []
        for s in 0..<rig.level.loop { names += ["sector-\(s)", "mark-\(s)"] }
        var points: [Vec2] = []
        for name in names { if let p = try rig.visible(name) { points.append(p) } }
        try #require(points.count >= 3, "visible pieces of the dial")
        rig.snapshot = try Self.forged(rig.snapshot, .loop, at: Self.place(0.5, 0, rig.level.loop, 0.15))
        let pickables: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level, state: rig.state)
        let ids: [Int] = pickables.map(\.id)
        #expect(Set(ids).count == ids.count && ids.contains(Picking.blockerID))
        for i in 0..<24 { #expect(!ids.contains(Picking.dialBase + i), "piece \(i)") }
        try rig.command(.selectSlot(0))
        let selected: [Int] = rig.selected
        for p in points {
            let pick: BloomPick = Picking.pick(at: p, viewport: rig.viewport, camera: rig.interaction.camera,
                                               pickables: pickables, level: rig.level, state: rig.state,
                                               touchRadius: Self.touchRadius)
            #expect(pick == .blocker, "\(p): \(pick)")
            let before: Int = rig.feedback.count
            try rig.tap(p)
            #expect(rig.selected == selected && rig.sent.isEmpty && rig.feedback.count == before, "a tap on the dial")
        }
        try rig.command(.setWind(3))
        #expect(rig.sent == [.setGust(slot: "s0", flower: "f2", tick: 1)] && rig.refusals.isEmpty, "the rows work")
        rig.check()

        // A flower: whole, as drawn at rest.
        rig = try Rig("pg-041")
        let stem: Vec2 = try rig.point("flower-0")
        let oracle: Oracle = try rig.oracle()
        rig.snapshot = try Self.forged(rig.snapshot, .flower, at: Self.place(1.60, 0, 3, 0.5))
        let whole: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level, state: rig.state)
        #expect(whole.map(\.id) == Self.parts(rig.level, rig.play.gusts).map { Self.id($0) }.sorted())
        let flower: Pickable = try #require(whole.first { $0.id == Picking.flowerBase })
        let own: Piece = try Self.used(flower).piece
        let piece: Piece = try #require(oracle.pieces[.flower(0)])
        #expect((own.low - piece.low).length < 1e-6 && (own.high - piece.high).length < 1e-6)
        #expect(own.corners.count > piece.corners.count, "the ball is in it too")
        try rig.tap(stem)
        #expect(rig.selected == [1, 0] && rig.sent.isEmpty)
        rig.check()
    }

    @Test func targetsOfEveryPick() throws {
        for id in Self.four {
            let level: Level = try Self.level(id)
            for part in Self.parts(level, level.startGusts) {
                let control: Control = Self.control(part, level, tick: 0)
                let target: TwistTarget<Control> = Picking.target(.control(control, point: Vec3(0, 0, 0)), level: level)
                switch part {
                case .field, .ring, .bead:
                    #expect(target == .control(control, twist: nil, limit: level.horizon), "\(part)")
                case .sector, .badge, .mark, .pointer, .flower: #expect(target == .selectable(control), "\(part)")
                }
            }
            #expect(Picking.target(.blocker, level: level) == .blocker)
            #expect(Picking.target(.none, level: level) == .empty)
        }
    }

    // MARK: - T-010 US1: the wind of a slot

    @Test func touchTranscripts() throws {
        let specs: [Transcript] = try Self.transcripts("touch")
        try #require(specs.count == 20)
        for spec in specs { try Self.verify(spec) }
    }

    @Test func windPressSendsOneGust() throws {
        var rig: Rig = try Rig("pg-001")
        let start: Play = rig.play
        try rig.command(.selectSlot(0))
        #expect(rig.sent.isEmpty && rig.selected == [0, 0, 0] && rig.wanted == 3)
        let output: Output = try rig.command(.setWind(2))
        #expect(output.actions == [.setGust(slot: "s0", flower: "f1", tick: 1)])
        #expect(rig.sent.count == 1 && rig.play.edits == 1 && rig.play.gusts.values == [2, 2, 2])
        #expect(Run.judge(rig.level, rig.play.gusts) == .synced(tick: 3))
        #expect(rig.spoken.last?.contains("All flowers bloom together at tick 3") == true, "\(rig.spoken)")
        #expect(rig.snapshot.gusts == rig.play.gusts)
        let once: Rig = rig
        try rig.command(.undo)
        #expect(rig.play.gusts == start.gusts && rig.play.edits == 0, "undone")
        #expect(rig.play.fingerprint == start.fingerprint && rig.sent.count == 2)
        rig.check()
        rig = once
        try rig.command(.setWind(0))
        #expect(rig.play.gusts == start.gusts && rig.play.edits == 2 && rig.refusals.isEmpty, "calm instead")
        rig.check()
    }

    @Test func onlyWindsSendActions() throws {
        var kinds: Set<String> = []
        for id in ["pg-001", "pg-041"] {
            var rig: Rig = try Rig(id)
            let print: String = rig.play.fingerprint
            for t in 0...rig.level.horizon {
                try rig.show(t)
                for part in Self.parts(rig.level, rig.play.gusts) {
                    let name: String = Self.name(part)
                    let kind: String = String(name.prefix { $0 != "-" })
                    // One visible part of each kind is enough.
                    guard !kinds.contains(id + kind), let p = try rig.visible(name) else { continue }
                    kinds.insert(id + kind)
                    try rig.tap(p)
                    #expect(rig.sent.isEmpty, "\(id): a tap on \(name)")
                    try rig.show(t)
                }
            }
            try rig.tap("empty")
            for command in [BloomKeyCommand.selectSlot(0), .moveWind(1), .moveWind(-1), .moveWind(1), .nextSlot,
                            .previousSlot, .nextFlower, .previousFlower, .moveTick(-1), .firstTick, .lastTick,
                            .resetView, .clearSelection] {
                try rig.command(command)
                #expect(rig.sent.isEmpty, "\(id): \(command)")
            }
            try rig.drag(try rig.point("field", room: Vec2(-48, 0)), by: Vec2(-48, 0))
            try rig.drag(try rig.emptyPoint(room: Vec2(60, 30)), by: Vec2(60, 30))
            #expect(rig.interaction.orbit.isMoved && rig.sent.isEmpty && rig.play.fingerprint == print, "\(id)")
            rig.check()
        }
        #expect(kinds.count == 16, "every kind of part on both levels: \(kinds.sorted())")
    }

    static func name(_ part: Part) -> String {
        switch part {
        case .sector(let s): return "sector-\(s)"
        case .badge(let s): return "badge-\(s)"
        case .mark(let s): return "mark-\(s)"
        case .flower(let k): return "flower-\(k)"
        case .bead(let k, let t): return "bead-\(k)-\(t)"
        case .pointer: return "pointer"
        case .ring: return "ring"
        case .field: return "field"
        }
    }

    @Test func editKeepsTheShownTick() throws {
        for id in Self.four {
            var rig: Rig = try Rig(id)
            // The first stored move, back again, and the history.
            let move: GustEdit = try #require(try Self.entry(id).moves.first)
            let start: Int = rig.level.gusts[move.slot]
            for t in [0, 2, rig.level.horizon] {
                try rig.show(t)
                try rig.select(move.slot)
                let steps: [(BloomKeyCommand, Int)] = [(.setWind(move.value), move.value), (.undo, start),
                                                       (.redo, move.value), (.restart, start)]
                for (command, wind) in steps {
                    // Another candidate first: it must not survive the change.
                    try rig.command(.moveWind(1))
                    try rig.command(command)
                    #expect(rig.wanted == t && rig.snapshot.tick == t, "\(id): \(command) at tick \(t)")
                    #expect(rig.play.gusts.values[move.slot] == wind, "\(id): \(command)")
                    #expect(rig.selected == [0, move.slot, wind], "\(id): \(command) leaves the slot's wind")
                }
            }
            #expect(rig.sent.count == 12 && rig.refusals.isEmpty, "\(id)")
            rig.check()
        }
    }

    @Test func witnessesEndSolved() throws {
        for (id, count) in [("pg-001", 1), ("pg-021", 2), ("pg-041", 3), ("pg-081", 5)] {
            var rig: Rig = try Rig(id)
            let entry: PhaseGardenCurriculumEntry = try Self.entry(id)
            for move in entry.moves {
                try rig.command(.selectSlot(move.slot))
                try rig.command(.setWind(move.value))
                #expect(rig.selected == [0, move.slot, move.value], "\(id): the slot stays chosen")
            }
            #expect(rig.play.edits == count && rig.sent.count == count, "\(id)")
            #expect(rig.play.gusts == entry.target && rig.play.outcome == .open, "\(id)")
            try rig.command(.check)
            guard case .solved = rig.play.outcome else {
                Issue.record("\(id): \(rig.play.outcome)")
                continue
            }
            #expect(rig.refusals.isEmpty && rig.spoken.last == Self.finished, "\(id)")
            rig.check()
        }
    }

    static let shapes: [String] = ["circle.fill", "triangle.fill", "square.fill", "diamond.fill"]

    /// The disagreements of the slot row with the level and the loop.
    static func slotRowFaults(_ row: [BloomStripButton], _ level: Level, _ gusts: GustLoop, tick: Int,
                              chosen: Int?) -> [String] {
        guard row.map(\.id) == Array(0..<level.loop) else { return ["ids \(row.map(\.id))"] }
        var out: [String] = []
        for (s, button) in row.enumerated() {
            let wind: Int = gusts.values[s]
            let isLocked: Bool = level.locked.contains(s)
            let isNext: Bool = tick < level.horizon && s == tick % level.loop
            var symbols: [String] = wind > 0 ? [shapes[wind - 1]] : []
            if isLocked { symbols.append("lock.fill") }
            var isRight: Bool = button.title == "\(s)" && button.symbols == symbols
            isRight = isRight && button.state == (wind > 0 ? "f \(wind - 1)" : "calm")
            isRight = isRight && button.isOn == (wind > 0) && button.isMarked == isNext
            isRight = isRight && button.isFocused == (s == chosen) && button.label == "Slot \(s)"
            // The words carry every fact of the symbols.
            let words: String = button.value.lowercased()
            isRight = isRight && words.contains(wind > 0 ? "flower \(wind - 1)" : "calm")
            isRight = isRight && words.contains("calm") == (wind == 0)
            isRight = isRight && words.contains("locked") == isLocked && words.contains("next") == isNext
            if !isRight { out.append("\(level.id) slot \(s) at tick \(tick): \(button)") }
        }
        return out
    }

    @Test func rowContentOfEveryLevel() throws {
        var slots: Int = 0
        var winds: Int = 0
        var faults: [String] = []
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            let play: Play = Play(level: level)
            func strip(_ selection: BloomSelection?, _ tick: Int) -> BloomLoopStrip {
                Map.strip(level: level, play: play, selection: selection, wantedTick: tick)
            }
            for tick in 0...level.horizon {
                for selection in [nil, BloomSelection.flower(0)] {
                    let row: BloomLoopStrip = strip(selection, tick)
                    faults += Self.slotRowFaults(row.slots, level, play.gusts, tick: tick, chosen: nil)
                    #expect(row.winds == nil, "\(level.id): no wind row without a slot")
                    #expect(row.hasEarlier == (tick > 0) && row.hasLater == (tick < level.horizon), "\(level.id)")
                }
            }
            for s in 0..<level.loop {
                slots += 1
                for candidate in 0...level.flowerCount {
                    winds += 1
                    let row: BloomLoopStrip = strip(.slot(s, candidate: candidate), 1)
                    faults += Self.slotRowFaults(row.slots, level, play.gusts, tick: 1, chosen: s)
                    let buttons: [BloomStripButton] = try #require(row.winds, "\(level.id): the wind row")
                    #expect(buttons.map(\.id) == Array(0...level.flowerCount), "\(level.id)")
                    for (w, button) in buttons.enumerated() {
                        let isSet: Bool = play.gusts.values[s] == w
                        var isRight: Bool = button.title == (w > 0 ? "f \(w - 1)" : "calm")
                        isRight = isRight && button.symbols == (w > 0 ? [Self.shapes[w - 1]] : [])
                        isRight = isRight && button.state == (isSet ? "set" : "") && button.isOn == isSet
                        isRight = isRight && !button.isMarked && button.isFocused == (w == candidate)
                        isRight = isRight && button.label == Self.Words.wind(w) && button.value == (isSet ? "set" : "")
                        if !isRight { faults.append("\(level.id) slot \(s) wind \(w): \(button)") }
                    }
                }
            }
        }
        #expect(faults.isEmpty, "\(faults.count): \(faults.prefix(3))")
        #expect(slots == 540 && winds > 3 * 540)
    }

    // MARK: - T-015 US2: the scrub

    @Test func scrubFollowsTheFinger() throws {
        for name in ["field", "bead", "ring"] {
            var rig: Rig = try Rig("pg-021")
            try rig.show(2)
            let print: String = rig.play.fingerprint
            var from: Vec2?
            if name == "bead" {
                for t in 0...5 where from == nil { from = try rig.visible("bead-0-\(t)") }
            } else { from = try rig.point(name) }
            let down: Vec2 = try #require(from, "a visible \(name)")
            // Total points from the touch-down, and the tick there.
            let path: [(Double, Int)] = [(12, 3), (11, 2), (48, 4), (0, 2), (72, 5), (400, 5), (48, 4), (-11, 2),
                                         (-12, 1), (-48, 0), (-300, 0), (24, 3)]
            try rig.touch(.began, down, gap: 1)
            #expect(rig.wanted == 2 && rig.interaction.pending == nil, "\(name): touch-down")
            var last: Double = 0
            for (offset, tick) in path {
                try rig.move(down + Vec2(last, 0), by: Vec2(offset - last, 0))
                last = offset
                #expect(rig.wanted == tick, "\(name): \(offset) points")
                #expect(rig.interaction.pending?.start == 2 && rig.interaction.pending?.tick == tick, "\(name)")
            }
            try rig.touch(.ended, down + Vec2(last, 0))
            #expect(rig.wanted == 3 && rig.interaction.pending == nil && rig.selected.isEmpty, "\(name): let go")
            #expect(rig.sent.isEmpty && rig.play.fingerprint == print, "\(name)")
            rig.check()
        }
        // From behind the garden later still lies to the right.
        var rig: Rig = try Rig("pg-021")
        try rig.show(2)
        try rig.drag(try rig.emptyPoint(), by: Vec2(500, 0))
        let yaw: Double = rig.interaction.orbit.yaw
        #expect(yaw > 2.9, "yaw \(yaw)")
        try rig.drag(try rig.point("field"), by: Vec2(48, 0))
        #expect(rig.wanted == 4 && rig.interaction.orbit.yaw == yaw && rig.sent.isEmpty)
        rig.check()
    }

    @Test func discardedScrubReturns() throws {
        for id in Self.four {
            for end in [DragEnd.secondFinger, DragEnd.cancel] {
                let tag: String = "\(id) \(end)"
                var rig: Rig = try Rig(id)
                let first: Int = rig.wanted
                let away: Vec2 = Vec2(-48, 0)
                let from: Vec2 = try rig.point("field", room: away)
                try rig.drag(from, by: away, release: false)
                #expect(rig.wanted == first - 2 && rig.interaction.pending?.steps == -2, "\(tag)")
                let before: Int = rig.feedback.count
                let other: Vec2 = from + Vec2(20, 80)
                if end == .cancel { try rig.settle(rig.interaction.cancel()) } else {
                    try rig.touch(.began, other, id: 2)
                }
                #expect(rig.wanted == first && rig.interaction.pending == nil, "\(tag)")
                if end == .secondFinger {
                    try rig.touch(.moved, from + away - Vec2(24, 0))
                    try rig.touch(.ended, from + away - Vec2(24, 0))
                    try rig.touch(.ended, other, id: 2)
                }
                #expect(rig.wanted == first && rig.sent.isEmpty && rig.feedback.count == before, "\(tag)")
                // The next touch is a new one.
                try rig.command(.resetView)
                try rig.drag(try rig.point("field", room: Vec2(-24, 0)), by: Vec2(-24, 0))
                #expect(rig.wanted == first - 1, "\(tag)")
                rig.check()
            }
        }
    }

    /// The command of each way in: a key, a wind button and an element's action, on pg-041 with slot 0 chosen.
    static func give(_ way: String, to rig: inout Rig) throws {
        switch way {
        case "key": try rig.run(.key("left"))
        case "row": try rig.command(.setWind(3))
        case "accessibility": try rig.access(.increment, Map.loopElementID)
        default: throw FixtureError.unknown(way)
        }
    }

    @Test func commandEndsTheTouch() throws {
        let mixed: [Transcript] = try Self.transcripts("mixed")
        try #require(mixed.count == 1)
        try Self.verify(mixed[0])

        for way in ["key", "row", "accessibility"] {
            // What the command gives with no finger down.
            var alone: Rig = try Rig("pg-041")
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
                    from = try rig.point("field", room: Vec2(-48, 0))
                    try rig.drag(from, by: Vec2(-48, 0), release: false)
                    #expect(rig.wanted == 3, "\(tag)")
                case "part":
                    from = try rig.point("flower-1")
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
                if start == "scrub" { try rig.move(from + Vec2(-48, 0), by: Vec2(-48, 0)) }
                try rig.touch(.ended, start == "scrub" ? from + Vec2(-96, 0) : from)
                #expect(rig.selected + [rig.wanted, rig.sent.count] == expected, "\(tag): after the lift")
                #expect(rig.play == alone.play && rig.feedback.count == settled, "\(tag): after the lift")
                // The next touch works again.
                try rig.tap("flower-1")
                #expect(rig.selected == [1, 1], "\(tag): the next tap")
                rig.check()
            }
        }

        // An orbit goes on, and moves only the camera.
        var rig: Rig = try Rig("pg-041")
        let from: Vec2 = try rig.emptyPoint(room: Vec2(60, 0))
        try rig.drag(from, by: Vec2(24, 0), release: false)
        try rig.command(.nextSlot)
        let yaw: Double = rig.interaction.orbit.yaw
        try rig.move(from + Vec2(24, 0), by: Vec2(36, 0))
        #expect(abs(rig.interaction.orbit.yaw - yaw - 36 * Self.perPoint) < 1e-9)
        try rig.touch(.ended, from + Vec2(60, 0))
        #expect(rig.selected == [0, 0, 1] && rig.wanted == 5 && rig.sent.isEmpty)
        // So does a pinch.
        let hand: Vec2 = Vec2(150, 400)
        try rig.touch(.began, hand, gap: 1)
        try rig.touch(.began, hand + Vec2(0, 80), id: 2)
        try rig.touch(.moved, hand + Vec2(0, 100), id: 2)
        try rig.command(.nextSlot)
        let distance: Double = rig.interaction.orbit.distance
        try rig.touch(.moved, hand + Vec2(0, 125), id: 2)
        #expect(rig.interaction.orbit.distance < 0.95 * distance, "the pinch goes on")
        try rig.touch(.ended, hand + Vec2(0, 125), id: 2)
        try rig.touch(.ended, hand)
        #expect(rig.selected == [0, 1, 0] && rig.wanted == 5 && rig.sent.isEmpty)
        rig.check()
    }

    @Test func unknownElementChangesNothing() throws {
        var rig: Rig = try Rig("pg-041")
        try rig.select(0)
        let nobody: Int = try Self.elementID("nobody", rig.level)
        let ids: [Int] = [nobody, rig.level.flowerCount, Picking.blockerID + 1_000_000, -1, -2]
            .filter { $0 != Map.loopElementID && $0 != Map.timeElementID }
        try #require(ids.count >= 4)
        let actions: [ControlAction] = [.activate, .increment, .decrement, .named("Undo"), .named("Calm"), .resetView]
        let from: Vec2 = try rig.point("field", room: Vec2(-72, 0))
        for isDown in [false, true] {
            if isDown { try rig.drag(from, by: Vec2(-48, 0), release: false) }
            let selection: BloomSelection? = rig.interaction.selection
            let pending: TickScrub? = rig.interaction.pending
            let wanted: Int = rig.wanted
            #expect(wanted == (isDown ? 3 : 5) && (pending != nil) == isDown)
            for id in ids {
                // −1 is the container; its one action is "Reset view".
                for action in actions where !(id == -1 && action == .resetView) {
                    let output: Output = try rig.access(action, id)
                    #expect(output == Output(selection: selection, pending: pending, wantedTick: wanted),
                            "id \(id) \(action)")
                }
            }
        }
        // The scrub goes on from where it was.
        try rig.move(from + Vec2(-48, 0), by: Vec2(-24, 0))
        #expect(rig.wanted == 2 && rig.interaction.pending?.start == 5)
        try rig.touch(.ended, from + Vec2(-72, 0))
        #expect(rig.wanted == 2 && rig.interaction.pending == nil && rig.sent.isEmpty)
        rig.check()
    }

    @Test func scrubLetGoAtItsStart() throws {
        var rig: Rig = try Rig("pg-041")
        let from: Vec2 = try rig.point("field")
        let before: Int = rig.feedback.count
        try rig.drag(from, by: Vec2(48, 0), release: false)
        #expect(rig.wanted == 7)
        try rig.move(from + Vec2(48, 0), by: Vec2(-48, 0))
        #expect(rig.wanted == 5 && rig.interaction.pending != nil, "still scrubbing at 0 steps")
        try rig.touch(.ended, from)
        #expect(rig.wanted == 5 && rig.interaction.pending == nil)
        #expect(rig.feedback.count == before, "nothing announced: \(rig.spoken)")
        try rig.command(.moveTick(1))
        #expect(rig.wanted == 6)
        // A scrub that ends elsewhere is read once, and a command long after it does not go back either.
        let quiet: Int = rig.feedback.count
        try rig.drag(try rig.point("field", room: Vec2(-48, 0)), by: Vec2(-48, 0))
        #expect(rig.wanted == 4)
        #expect(Self.spoken(Array(rig.feedback[quiet...])).filter { $0.contains(rig.reading(4)) }.count == 1,
                "a scrub's end is read once")
        try rig.command(.nextSlot)
        #expect(rig.wanted == 4 && rig.sent.isEmpty)
        rig.check()
    }

    @Test func scrubWorksAfterTheEnd() throws {
        let solved: Rig = try Rig("pg-001", after: try Self.witness("pg-001") + ["commit"])
        let impossible: Rig = try Rig(Self.wiltID, after: ["commit"])
        #expect(solved.play.outcome.hasEnded && impossible.play.outcome == .impossible)
        for start in [solved, impossible] {
            var rig: Rig = start
            try rig.show(1)
            let print: String = rig.play.fingerprint
            try rig.drag(try rig.point("field", room: Vec2(48, 0)), by: Vec2(48, 0))
            #expect(rig.wanted == 3, "\(rig.level.id)")
            try rig.drag(try rig.point("field", room: Vec2(-72, 0)), by: Vec2(-72, 0))
            #expect(rig.wanted == 0 && rig.sent.isEmpty && rig.play.fingerprint == print, "\(rig.level.id)")
            rig.check()
        }
    }

    @Test func pressLengthDecides() throws {
        for id in ["pg-001", "pg-041"] {
            var rig: Rig = try Rig(id)
            try rig.select(0)
            let selected: [Int] = rig.selected
            for t in [0, 2, rig.level.horizon] {
                try rig.tap("field-\(t)")
                #expect(rig.wanted == t && rig.selected == selected, "\(id) tick \(t)")
                #expect(rig.spoken.last?.contains(rig.reading(t)) == true, "\(id) tick \(t): \(rig.spoken)")
            }
            // Held longer than 0.3 s a press does nothing, on any part.
            try rig.show(2)
            let before: Int = rig.feedback.count
            var kinds: Set<String> = []
            for part in Self.parts(rig.level, rig.play.gusts) {
                let name: String = Self.name(part)
                let kind: String = String(name.prefix { $0 != "-" })
                guard !kinds.contains(kind), let p = try rig.visible(name) else { continue }
                kinds.insert(kind)
                try rig.touch(.began, p, gap: 1)
                #expect(rig.wanted == 2, "\(id) \(name): a touch-down never jumps")
                try rig.settle(rig.interaction.time(now: rig.clock + 0.4))
                try rig.touch(.ended, p, gap: 0.5)
                #expect(rig.wanted == 2 && rig.selected == selected, "\(id) \(name): a long press")
            }
            let empty: Vec2 = try rig.emptyPoint()
            try rig.touch(.began, empty, gap: 1)
            try rig.touch(.ended, empty, gap: 0.5)
            #expect(rig.selected == selected && rig.feedback.count == before && rig.sent.isEmpty, "\(id): held")
            #expect(kinds.count >= 5 && kinds.isSuperset(of: ["field", "flower", "bead"]), "\(id): \(kinds)")
            // A drag counts from the shown tick, not from the tick under the finger.
            try rig.drag(try rig.point("field-4", room: Vec2(-24, 0)), by: Vec2(-24, 0))
            #expect(rig.wanted == 1 && rig.sent.isEmpty, "\(id): a drag")
            rig.check()
        }
    }

    // MARK: - T-023 US3: picks, readings and the camera

    @Test func beadIsReachedByTheSlotBefore() throws {
        let level: Level = try Self.level("pg-021")
        let play: Play = Play(level: level)
        func reading(_ tick: Int) -> String { Map.timeValue(tick, level: level, gusts: play.gusts).lowercased() }
        #expect(level.loop == 4 && level.horizon == 5 && level.locked == [0, 3])
        #expect(reading(3).contains("tick 3 of 5, reached by slot 2, next slot 3"), "\(reading(3))")
        #expect(!reading(0).contains("reached by") && reading(0).contains("next slot 0"), "\(reading(0))")
        #expect(reading(5).contains("reached by slot 0") && !reading(5).contains("next slot"), "\(reading(5))")
        #expect(Map.reachedBy(tick: 3, level: level) == 2 && Map.nextSlot(tick: 3, level: level) == 3)
        #expect(Map.reachedBy(tick: 0, level: level) == nil && Map.nextSlot(tick: 5, level: level) == nil)
        let row: BloomLoopStrip = Map.strip(level: level, play: play, selection: nil, wantedTick: 3)
        #expect(row.slots.filter(\.isMarked).map(\.id) == [3])
        // The slot named as the one before really acts into tick 3, the marked one only into tick 4.
        let base: [BloomTick] = Run.ticks(level, play.gusts)
        var values: [Int] = play.gusts.values
        values[2] = 0
        let without: [BloomTick] = Run.ticks(level, GustLoop(values: values))
        #expect(without[2].phases == base[2].phases && without[3].phases != base[3].phases)
        values = play.gusts.values
        values[3] = 1
        let later: [BloomTick] = Run.ticks(level, GustLoop(values: values))
        #expect(later[3].phases == base[3].phases && later[4].phases != base[4].phases)
    }

    static func text(_ pick: BloomPick) -> String {
        switch pick {
        case .control(let control, _): return "\(control)"
        case .blocker: return "blocker"
        case .none: return "none"
        }
    }

    @Test func pickingAgreesWithTheRayTest() throws {
        for id in ["pg-001", "pg-041", "pg-081"] {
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
            let pickables: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level, state: rig.state)
            var tapped: Rig = try Rig(id, tier: 0)
            var right: Int = 0
            var kinds: Set<String> = []
            for i in 0..<64 {
                let p: Vec2 = Vec2(low.x + (high.x - low.x) * (Double(i % 8) + 0.5) / 8,
                                   low.y + (high.y - low.y) * (Double(i / 8) + 0.5) / 8)
                let pick: BloomPick = Picking.pick(at: p, viewport: rig.viewport, camera: rig.interaction.camera,
                                                   pickables: pickables, level: rig.level, state: rig.state,
                                                   touchRadius: Self.touchRadius)
                let named: Part? = oracle.answer(p, view)
                let expected: String = named.map { "\(Self.control($0, rig.level, tick: rig.wanted))" } ?? "none"
                kinds.insert(String(expected.prefix(4)))
                if Self.text(pick) == expected { right += 1 } else {
                    Issue.record("\(id) point \(i): \(Self.text(pick)), the ray test names \(expected)")
                }
                let before: Int = tapped.outputs.count
                try tapped.tap(p)
                #expect(tapped.outputs.count > before && tapped.sent.isEmpty, "\(id) point \(i): a tap sent an action")
            }
            tapped.check()
            print("PROBE pg-picks \(id) \(right) of 64")
            #expect(right == 64 && kinds.count >= 3, "\(id): \(kinds)")
        }
    }

    @Test func orbitedPetalHidesTheBead() throws {
        var rig: Rig = try Rig("pg-002")
        #expect(rig.wanted == 3)
        // Yaw 0.6 to 0 and pitch 0.35 to 0.20: a drag of 0.6 rad to the left and 0.15 rad down.
        try rig.drag(try rig.emptyPoint(), by: Vec2(-0.6 / Self.perPoint, 0.15 / Self.perPoint))
        #expect(abs(rig.interaction.orbit.yaw) < 1e-9 && abs(rig.interaction.orbit.pitch - 0.20) < 1e-9)
        let phase: Int = Run.ticks(rig.level, rig.play.gusts)[0].phases[0]
        let bead: Vec3 = Self.place(2.40, 0, 2, 0.24 + 0.06 * Double(phase))
        let p: Vec2 = try #require(rig.view.screen(bead))
        #expect(try rig.oracle().surface(p, rig.view) == .flower(1), "the ray test too meets flower 1 first")
        let before: Int = rig.feedback.count
        try rig.tap(p)
        #expect(rig.selected == [1, 1] && rig.wanted == 3 && rig.sent.isEmpty)
        let heard: String = Self.joined(Array(rig.feedback[before...]))
        let reading: String = Map.flowerValue(1, level: rig.level, gusts: rig.play.gusts, wantedTick: 3)
        #expect(heard.contains("Flower 1") && heard.contains(reading), "\(heard)")
        rig.check()
    }

    /// The place 20 points outside the drawn rim of the trail field, 150 degrees clockwise from the far side.
    static func besideTheField(_ level: Level, _ view: View) throws -> Vec2 {
        let rim: Double = ringRadius(Double(level.horizon)) + 0.20
        var ring: [Vec2] = []
        var centre: Vec2 = Vec2(0, 0)
        for i in 0..<72 {
            let p: Vec2 = try #require(view.screen(place(rim, Double(i), 72, 0.10)))
            ring.append(p)
            centre = centre + p * (1.0 / 72)
        }
        let along: Vec2 = ring[31] - ring[29]
        var out: Vec2 = Vec2(along.y, -along.x) * (1 / along.length)
        if (ring[30] - centre).dot(out) < 0 { out = out * -1 }
        return ring[30] + out * 20
    }

    @Test func dragBesideTheFieldOrbits() throws {
        for start in try Self.starts() {
            var rig: Rig = start
            let id: String = rig.level.id
            let first: Int = rig.wanted
            let p: Vec2 = try Self.besideTheField(rig.level, rig.view)
            #expect(rig.view.holds(p), "\(id): \(p) is on the screen")
            try rig.drag(p, by: Vec2(30, 0))
            #expect(abs(rig.interaction.orbit.yaw - 0.6 - 30 * Self.perPoint) < 1e-9, "\(id) at \(p)")
            #expect(rig.wanted == first && rig.selected.isEmpty && rig.sent.isEmpty, "\(id) at \(p)")
            rig.check()
        }
        for id in ["pg-001", "pg-041", "pg-081"] {
            let start: Rig = try Rig(id)
            var starts: [String] = ["empty", "flower-0"]
            var probe: Rig = start
            for s in 0..<start.level.loop where starts.count == 2 {
                if try probe.visible("sector-\(s)") != nil { starts.append("sector-\(s)") }
            }
            try #require(starts.count == 3, "\(id): a visible sector")
            for name in starts {
                var rig: Rig = start
                try rig.drag(try rig.point(name), by: Vec2(30, -24))
                #expect(abs(rig.interaction.orbit.yaw - 0.6 - 30 * Self.perPoint) < 1e-9, "\(id) from \(name)")
                #expect(abs(rig.interaction.orbit.pitch - 0.35 - 24 * Self.perPoint) < 1e-9, "\(id) from \(name)")
                #expect(rig.wanted == start.wanted && rig.selected.isEmpty, "\(id) from \(name)")
                #expect(rig.sent.isEmpty && rig.feedback.isEmpty, "\(id) from \(name)")
                rig.check()
            }
        }
    }

    @Test func touchDuringAStepHitsTheDrawnParts() throws {
        let step: Moving = try Moving("pg-001", from: 2)
        #expect(step.length == 19)
        let present: BloomPresent = try step.present(10)
        #expect(abs(present.share - 0.54) < 0.005, "\(present.share)")
        let rig: Rig = try Rig("pg-001")
        let view: View = rig.view
        let moving: BloomInputState = try step.state(10)
        let rests: [(Snapshot, BloomInputState)] = [
            (step.lower, BloomInputState(play: step.play, present: BloomPresent(tick: 2))),
            (step.upper, BloomInputState(play: step.play, present: BloomPresent(tick: 3))),
        ]
        let inverse: Mat4 = try #require(view.matrix.inverse)
        // The id of the nearest surface under a place of the world, by the shared picker over the game's pickables.
        func surface(_ place: Vec3, _ snapshot: Snapshot, _ state: BloomInputState) throws -> Int? {
            let p: Vec2 = try #require(view.screen(place))
            let ray: Ray3 = try #require(ScreenProjection.ray(through: p, viewport: view.viewport,
                                                              inverseViewProjection: inverse))
            let pickables: [Pickable] = Picking.pickables(snapshot, level: step.level, state: state)
            return try ScenePicker.pick(ray: ray, among: pickables)?.id
        }
        func named(_ place: Vec3, _ snapshot: Snapshot, _ state: BloomInputState) throws -> String {
            let p: Vec2 = try #require(view.screen(place))
            return Self.text(Picking.pick(at: p, viewport: view.viewport, camera: view.camera,
                                          pickables: Picking.pickables(snapshot, level: step.level, state: state),
                                          level: step.level, state: state, touchRadius: Self.touchRadius))
        }
        // The pointer, on its way from slot 2 to slot 0.
        let pointer: Vec3 = Self.place(1.00, present.tau, 3, 0.16)
        #expect(try surface(pointer, step.lower, moving) == Picking.pointerID)
        #expect(try named(pointer, step.lower, moving) == "\(Control.slot(0))")
        let resting: Pickable = try #require(Picking.pickables(step.lower, level: step.level, state: rests[0].1)
            .first { $0.id == Picking.pointerID })
        let own: Piece = try Self.used(resting).piece
        #expect(((own.low + own.high) / 2 - Self.place(1.00, 2, 3, 0.16)).length < 1e-6, "at rest on slot 2")
        // The ring at 150 degrees: at rest there is only the field.
        let ring: Vec3 = Self.place(Self.ringRadius(present.tau), 150, 360, 0.189)
        #expect(try surface(ring, step.lower, moving) == Picking.ringID)
        #expect(try named(ring, step.lower, moving) == "\(Control.time)")
        // The tip of the opening petal 6 of flower 0: at rest there is the bed, which is no pickable.
        let states: BloomStateUniforms = BloomStateUniforms(lower: step.lower, upper: step.upper, level: step.level,
                                                            present: present, look: step.look)
        let head: Vec3 = Self.place(1.60, 0, 2, 0.86)
        let turn: Double = 2 * Double.pi * 6 / Double(step.level.periods[0])
        let height: Double = 0.04 * states.petalScales[0][6] - 0.002
        #expect(height > 0.05 && height < 0.118, "petal 6 is opening: \(height)")
        let tip: Vec3 = Vec3(head.x + 0.40 * sin(turn), head.y + height, head.z - 0.40 * cos(turn))
        #expect(try surface(tip, step.lower, moving) == Picking.flowerBase)
        #expect(try named(tip, step.lower, moving) == "\(Control.flower(0))")
        for (snapshot, state) in rests {
            #expect(try surface(ring, snapshot, state) == Picking.fieldID, "tick \(snapshot.tick): the ring")
            #expect(try surface(tip, snapshot, state) != Picking.flowerBase, "tick \(snapshot.tick): the tip")
        }
        // The controller picks on the same picture.
        for (place, selected) in [(pointer, [0, 0, 0]), (tip, [1, 0])] {
            var touched: Rig = rig
            let p: Vec2 = try #require(view.screen(place))
            for (phase, time) in [(PointerPhase.began, 1.0), (.ended, 1.05)] {
                _ = touched.interaction.handle(PointerEvent(id: 1, phase: phase, location: p, timestamp: time),
                                               viewport: view.viewport, snapshot: step.lower, state: moving, tick: 1)
            }
            #expect(touched.selected == selected && touched.wanted == 3)
        }
    }

    @Test func tapsSelectAndRead() throws {
        // US3, scenario 2: the bead of flower 0 at tick 3 in pg-001, at its centre.
        var rig: Rig = try Rig("pg-001")
        let phase: Int = Run.ticks(rig.level, rig.play.gusts)[3].phases[0]
        let bead: Vec3 = Self.place(3.60, 0, 2, 0.24 + 0.06 * Double(phase))
        try rig.tap(try #require(rig.view.screen(bead)))
        #expect(rig.selected == [1, 0] && rig.wanted == 3)
        let words: String = Self.joined(rig.feedback).lowercased()
        for fact in ["flower 0", "blooms alone", "reached by slot 2", "next slot 0", "wilts"] {
            #expect(words.contains(fact), "\(fact): \(words)")
        }
        rig.check()

        var seen: [String: Int] = [:]
        for id in ["pg-001", "pg-041"] {
            let base: Rig = try Rig(id)
            for t in 0...base.level.horizon {
                var shown: Rig = base
                try shown.show(t)
                for part in Self.parts(base.level, base.play.gusts) {
                    let name: String = Self.name(part)
                    let kind: String = String(name.prefix { $0 != "-" })
                    guard seen[id + kind, default: 0] < 3, let p = try shown.visible(name) else { continue }
                    seen[id + kind, default: 0] += 1
                    var rig: Rig = shown
                    try rig.select(1)
                    let kept: [Int] = rig.selected
                    let before: Int = rig.feedback.count
                    try rig.tap(p)
                    let heard: String = Self.joined(Array(rig.feedback[before...]))
                    let tag: String = "\(id) tick \(t) \(name): \(heard)"
                    let gusts: GustLoop = rig.play.gusts
                    switch Self.control(part, rig.level, tick: t) {
                    case .slot(let s):
                        #expect(rig.selected == [0, s, gusts.values[s]] && rig.wanted == t, "\(tag)")
                        let value: String = Map.slotValue(s, level: rig.level, gusts: gusts, wantedTick: t)
                        #expect(heard.contains("Slot \(s)") && heard.contains(value), "\(tag)")
                    case .flower(let k):
                        #expect(rig.selected == [1, k] && rig.wanted == t, "\(tag)")
                        let value: String = Map.flowerValue(k, level: rig.level, gusts: gusts, wantedTick: t)
                        #expect(heard.contains("Flower \(k)") && heard.contains(value), "\(tag)")
                    case .bead(let k, let own):
                        #expect(rig.selected == [1, k] && rig.wanted == own, "\(tag)")
                        #expect(heard.contains(Words.moment(own, rig.level)), "\(tag)")
                        let value: String = Map.flowerValue(k, level: rig.level, gusts: gusts, wantedTick: own)
                        #expect(heard.contains("Flower \(k)") && heard.contains(value), "\(tag)")
                    case .time:
                        #expect(rig.selected == kept && heard.contains(rig.reading(rig.wanted)), "\(tag)")
                        if part == .ring { #expect(rig.wanted == t, "\(tag)") }
                    }
                    #expect(rig.sent.isEmpty, "\(tag)")
                    rig.check()
                }
            }
        }
        for kind in ["sector", "badge", "mark", "pointer", "flower", "bead", "field", "ring"] {
            #expect(seen["pg-001" + kind, default: 0] + seen["pg-041" + kind, default: 0] > 0, "no visible \(kind)")
        }
    }

    /// The disagreements of the readings of one tick with the Core's run and its own sentence.
    static func disagreements(_ level: Level, _ gusts: GustLoop, _ tick: Int, _ readout: BloomReadout) -> [String] {
        var out: [String] = []
        let words: String = Map.timeValue(tick, level: level, gusts: gusts).lowercased()
        let truth: BloomTick = readout.ticks[tick]
        let parts: [String] = words.components(separatedBy: "; ")
        if parts[0] != Words.moment(tick, level) { out.append("moment: \(parts[0])") }
        // Which flowers bloom, and whether every flower does.
        let bloomed: [Int] = truth.bloomed.sorted()
        let names: String = bloomed.map { "\($0)" }.joined(separator: " and ")
        let all: String = "all flowers bloom together"
        switch bloomed.count {
        case 0: if words.contains("alone") || words.contains("together") { out.append("no bloom: \(words)") }
        case 1: if !parts.contains("flower \(names) blooms alone") { out.append("one bloom: \(words)") }
        case level.flowerCount: if !parts.contains(all) { out.append("all bloom: \(words)") }
        default:
            let some: String = "flowers \(names) bloom together, but not with every flower"
            if bloomed.count == 2, !parts.contains(some) { out.append("some bloom: \(words)") }
            if words.contains(all) || !words.contains("not with every flower") { out.append("some bloom: \(words)") }
        }
        // The wilt of the verdict, at its tick only.
        var wilting: [Int] = []
        if case .wilted(let at, let flower) = Run.physicalJudge(level, gusts), at == tick { wilting = [flower] }
        for k in 0..<level.flowerCount where parts.contains("flower \(k) wilts") != wilting.contains(k) {
            out.append("wilt of flower \(k): \(words)")
        }
        // The flowers: phase and lone blooms, as in `describe` too.
        let sentence: String = Run.describe(level, gusts, tick: tick)
        var spokenFlowers: String = ""
        for k in 0..<level.flowerCount {
            let value: String = Map.flowerValue(k, level: level, gusts: gusts, wantedTick: tick).lowercased()
            spokenFlowers += value + "\n"
            let phase: String = "phase \(truth.phases[k]) of \(level.periods[k])"
            let lone: String = "\(truth.lone[k]) of \(level.stamina[k])"
            if !value.contains(phase) || !value.contains(lone) { out.append("flower \(k): \(value)") }
            if !sentence.contains("f\(k) \(truth.phases[k])") || !sentence.contains("f\(k) \(lone)") {
                out.append("describe: \(sentence)")
            }
        }
        // Numbers, never the rules' own names, and nothing by colour alone.
        let everything: String = words + "\n" + spokenFlowers
        for k in 0..<4 where everything.contains("f\(k)") || everything.contains("s\(k)") { out.append(everything) }
        for colour in ["blue", "green", "gold", "red ", "violet", "colour", "color"] where everything.contains(colour) {
            out.append("\(colour): \(everything)")
        }
        return out
    }

    @Test func readingsAgreeWithDescribe() throws {
        var bad: [String] = []
        var ticks: Int = 0
        var pairs: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            for gusts in [level.startGusts, entry.target] {
                let readout: BloomReadout = Run.readout(level, gusts)
                for tick in 0...level.horizon {
                    ticks += 1
                    if readout.ticks[tick].bloomed.count == 2 && level.flowerCount > 2 { pairs += 1 }
                    for line in Self.disagreements(level, gusts, tick, readout) {
                        bad.append("\(level.id) tick \(tick): \(line)")
                    }
                }
                let verdict: String = Map.verdictText(Run.physicalJudge(level, gusts), level: level)
                if verdict != Self.Words.verdict(level, gusts) { bad.append("\(level.id): \(verdict)") }
            }
        }
        #expect(bad.isEmpty, "\(bad.count): \(bad.prefix(5))")
        #expect(ticks > 1_000 && pairs > 0)
        let late: PhaseGardenCurriculumEntry = try Self.entry("pg-061")
        #expect(Run.ticks(late.level, late.target)[3].bloomed.sorted() == [0, 2])
        let words: String = Map.timeValue(3, level: late.level, gusts: late.target)
        #expect(words.lowercased().contains("flowers 0 and 2 bloom together, but not with every flower"), "\(words)")
    }

    @Test func emptyTapClears() throws {
        var rig: Rig = try Rig("pg-041")
        let authored: BoundedOrbit = rig.interaction.orbit
        func row() -> BloomLoopStrip {
            Map.strip(level: rig.level, play: rig.play, selection: rig.interaction.selection, wantedTick: rig.wanted)
        }
        try rig.select(0)
        #expect(row().winds?.count == 4 && row().slots.count == 5)
        try rig.tap("empty")
        #expect(rig.selected.isEmpty && rig.wanted == 5)
        #expect(row().winds == nil && row().slots.count == 5, "the slot row stays")
        for way in ["double", "command", "container"] {
            try rig.select(1)
            try rig.drag(try rig.emptyPoint(), by: Vec2(70, -40))
            #expect(rig.interaction.orbit.isMoved && rig.selected == [0, 1, 0], "\(way)")
            if way == "double" {
                let p: Vec2 = try rig.emptyPoint()
                try rig.tap(p)
                #expect(rig.selected.isEmpty && rig.interaction.orbit.isMoved, "the first tap clears")
                try rig.tap(p, gap: 0.1)
            } else {
                let output: Output = way == "command" ? try rig.command(.resetView) : try rig.access(.resetView, -1)
                #expect(output.cameraChanged && rig.selected == [0, 1, 0], "\(way)")
            }
            #expect(rig.interaction.orbit == authored, "\(way)")
        }
        #expect(rig.sent.isEmpty && rig.wanted == 5)
        rig.check()
    }

    @Test func cameraStaysWithinLimits() throws {
        for viewport in [Self.phone, Self.wide] {
            var rig: Rig = try Rig("pg-041", viewport: viewport)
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
                #expect(rig.selected == [0, 1, 0] && rig.wanted == 5 && rig.play.fingerprint == print)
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
            let fresh: BoundedOrbit = try Rig("pg-041", viewport: other).interaction.orbit
            #expect(fresh != authored)
            try rig.touch(.began, try rig.emptyPoint(), gap: 1)
            let down: Vec2 = Vec2(20, 20)
            rig.viewport = other
            try rig.touch(.moved, down)
            rig.interaction.reframe(viewport: other)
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
        for id in ["pg-001", "pg-081"] {
            // Every new controller starts afresh, at the first tick of its play's loop.
            let rig: Rig = try Rig(id, after: try Self.witness(id))
            let focus: Int = PhaseGardenSceneCompiler.focusTick(rig.level, gusts: rig.play.gusts)
            #expect(rig.selected.isEmpty && rig.interaction.pending == nil && rig.wanted == focus, "\(id)")
        }
        let other: Rig = try Rig("pg-001")
        for foreign in ["snapshot", "play", "both"] {
            var rig: Rig = try Rig("pg-041")
            try rig.select(1)
            let from: Vec2 = try rig.point("field", room: Vec2(-72, 0))
            try rig.drag(from, by: Vec2(-48, 0), release: false)
            #expect(rig.wanted == 3 && rig.interaction.pending != nil, "\(foreign)")
            let snapshot: Snapshot = foreign == "play" ? rig.snapshot : other.snapshot
            let state: BloomInputState = foreign == "snapshot" ? rig.state : other.state
            func give(_ phase: PointerPhase, _ p: Vec2, _ time: Double) -> Output {
                rig.interaction.handle(PointerEvent(id: 1, phase: phase, location: p, timestamp: time),
                                       viewport: rig.viewport, snapshot: snapshot, state: state, tick: 1)
            }
            let moved: Output = give(.moved, from + Vec2(-72, 0), rig.clock + 0.02)
            #expect(moved.actions.isEmpty && moved.selection == nil, "\(foreign)")
            #expect(moved.pending == nil && moved.wantedTick == 5, "\(foreign): the scrub's start")
            let lifted: Output = give(.ended, from + Vec2(-72, 0), rig.clock + 0.04)
            #expect(lifted.actions.isEmpty && lifted.wantedTick == 5, "\(foreign)")
            // Every part only blocks: a tap selects nothing and a drag never scrubs.
            for (index, name) in ["flower-0", "flower-2", "field-2", "field"].enumerated() {
                var own: Rig = try Rig("pg-041")
                let p: Vec2 = try own.point(name)
                let time: Double = 20 + 4 * Double(index)
                let away: Vec2 = p + Vec2(-48, 0)
                var outputs: [Output] = [give(.began, p, time), give(.ended, p, time + 0.05)]
                outputs.append(give(.began, p, time + 2))
                outputs.append(give(.moved, away, time + 2.02))
                outputs.append(give(.ended, away, time + 2.04))
                for output in outputs {
                    #expect(output.actions.isEmpty && output.selection == nil, "\(foreign) \(name)")
                    #expect(output.pending == nil && output.wantedTick == 5, "\(foreign) \(name)")
                }
            }
        }
    }

    // MARK: - T-026 US4: keys and elements

    @Test func keyAndAccessibilityMatchTouch() throws {
        var touch: [String: Played] = [:]
        for spec in try Self.transcripts("touch") { touch[spec.id] = try Self.play(spec, tier: 0) }
        try #require(touch.count == 20)
        for method in ["key", "accessibility"] {
            var right: Int = 0
            for spec in try Self.transcripts(method) {
                let own: Played = try Self.verify(spec, tier: 0)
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
        let rows: [(String, BloomKeyCommand)] = [
            ("tab", .nextSlot), ("shift-tab", .previousSlot), ("f", .nextFlower), ("shift-f", .previousFlower),
            ("up", .moveWind(-1)), ("down", .moveWind(1)), ("return", .setChosen), ("right", .moveTick(1)),
            ("left", .moveTick(-1)), ("shift-right", .lastTick), ("shift-left", .firstTick),
            ("escape", .clearSelection), ("cmd-z", .undo), ("shift-cmd-z", .redo), ("cmd-r", .restart),
            ("space", .check), ("0", .resetView),
        ]
        for (name, command) in rows {
            let key: Key = try #require(Self.keys[name])
            let found: BloomKeyCommand? = SceneKeyBinding<BloomKeyCommand>.command(
                in: Map.bindings, input: key.input, modifiers: key.modifiers)
            #expect(found == command, "\(name)")
        }
        #expect(Map.bindings.count == rows.count && Self.keys.count == rows.count, "no other row")
        // Each history key sends one action at the caller's tick, whatever tick is shown.
        for (name, action) in [("cmd-z", Action.undo(tick: 41)), ("shift-cmd-z", .redo(tick: 41)),
                               ("cmd-r", .restart(tick: 41)), ("space", .commit(tick: 41))] {
            var rig: Rig = try Rig("pg-041")
            rig.tick = 41
            try rig.run(.key(name))
            #expect(rig.sent == [action], "\(name)")
            rig.check()
        }
        var rig: Rig = try Rig("pg-041")
        for (name, tick) in [("left", 4), ("shift-left", 0), ("left", 0), ("right", 1), ("shift-right", 7),
                             ("right", 7)] {
            let before: Int = rig.feedback.count
            let old: Int = rig.wanted
            try rig.run(.key(name))
            #expect(rig.wanted == tick, "\(name)")
            if tick != old {
                #expect(Self.joined(Array(rig.feedback[before...])).contains(rig.reading(tick)), "\(name)")
            }
        }
        try rig.run(.key("tab"))
        #expect(rig.selected == [0, 0, 1])
        try rig.run(.key("escape"))
        #expect(rig.selected.isEmpty && rig.sent.isEmpty)
        rig.check()
    }

    @Test func selectionCyclesWrap() throws {
        for id in ["pg-021", "pg-041"] {
            let base: Rig = try Rig(id)
            let gusts: [Int] = base.play.gusts.values
            // What a tap on each object says; a slot whose parts are all hidden is read by its button.
            var slots: [[String]] = []
            var tapped: Int = 0
            for s in 0..<base.level.loop {
                var rig: Rig = base
                let names: [String] = ["sector-\(s)", "mark-\(s)"] + (gusts[s] > 0 ? ["badge-\(s)"] : [])
                var place: Vec2?
                for name in names where place == nil { place = try rig.visible(name) }
                if let place {
                    try rig.tap(place)
                    tapped += 1
                } else { try rig.command(.selectSlot(s)) }
                #expect(rig.selected == [0, s, gusts[s]] && !rig.spoken.isEmpty, "\(id) slot \(s)")
                slots.append(rig.spoken)
            }
            #expect(tapped >= 3, "\(id): \(tapped) slots can be tapped")
            var flowers: [[String]] = []
            for k in 0..<base.level.flowerCount {
                var rig: Rig = base
                try rig.tap("flower-\(k)")
                #expect(rig.selected == [1, k] && !rig.spoken.isEmpty, "\(id) flower \(k)")
                flowers.append(rig.spoken)
            }
            let rows: [(key: String, isSlot: Bool, isForward: Bool)] = [
                ("tab", true, true), ("shift-tab", true, false), ("f", false, true), ("shift-f", false, false),
            ]
            for (key, isSlot, isForward) in rows {
                let texts: [[String]] = isSlot ? slots : flowers
                let count: Int = texts.count
                // From nothing, and from an object of the other kind.
                for isFresh in [true, false] {
                    var rig: Rig = base
                    if !isFresh { try rig.command(isSlot ? .nextFlower : .selectSlot(1)) }
                    var at: Int = isForward ? 0 : count - 1
                    for _ in 0...count {
                        let before: Int = rig.feedback.count
                        try rig.run(.key(key))
                        #expect(rig.selected == (isSlot ? [0, at, gusts[at]] : [1, at]), "\(id) \(key)")
                        let heard: [String] = Self.spoken(Array(rig.feedback[before...]))
                        #expect(heard == texts[at], "\(id) \(key): as a tap reads")
                        at = (at + (isForward ? 1 : count - 1)) % count
                    }
                    #expect(rig.sent.isEmpty)
                    rig.check()
                }
            }
        }
    }

    @Test func candidateMovesAreFree() throws {
        var rig: Rig = try Rig("pg-001")
        try rig.run(.key("tab"))
        #expect(rig.selected == [0, 0, 0])
        for (key, candidate, word) in [("down", 1, "flower 0"), ("down", 2, "flower 1"), ("down", 0, "calm"),
                                       ("up", 2, "flower 1"), ("up", 1, "flower 0"), ("up", 0, "calm"),
                                       ("down", 1, "flower 0"), ("down", 2, "flower 1")] {
            let before: Int = rig.feedback.count
            try rig.run(.key(key))
            #expect(rig.selected == [0, 0, candidate] && rig.sent.isEmpty && rig.play.edits == 0, "\(key)")
            let heard: String = Self.joined(Array(rig.feedback[before...])).lowercased()
            #expect(heard.contains(word), "\(key): \(heard)")
        }
        try rig.run(.key("return"))
        #expect(rig.sent == [.setGust(slot: "s0", flower: "f1", tick: 1)] && rig.play.edits == 1)
        rig.check()
    }

    @Test func noSlotSelectedAnnounces() throws {
        #expect(Map.selectSlotFirst == Self.selectFirst)
        for isFlower in [false, true] {
            for name in ["up", "down", "return", "wind", "Calm", "Blow on flower 1"] {
                var rig: Rig = try Rig("pg-041")
                if isFlower { try rig.command(.nextFlower) }
                let before: Int = rig.feedback.count
                let selected: [Int] = rig.selected
                switch name {
                case "up", "down", "return": try rig.run(.key(name))
                case "wind": try rig.command(.setWind(1))
                default: try rig.run(access: name, on: "loop")
                }
                #expect(rig.sent.isEmpty && rig.selected == selected && rig.wanted == 5, "\(name)")
                #expect(Array(rig.feedback[before...]) == [.announce(Self.selectFirst)], "\(name)")
                rig.check()
            }
        }
    }

    @Test func everySlotAndWindByRowAndKey() throws {
        var slots: Int = 0
        var winds: Int = 0
        var faults: [String] = []
        for rig in try Self.starts() {
            let level: Level = rig.level
            // Nothing is applied: every press is asked of the same start.
            var row: PhaseGardenInteraction = rig.interaction
            var keys: PhaseGardenInteraction = rig.interaction
            func press(_ name: String) throws -> Output {
                let key: Key = try #require(Self.keys[name])
                let found: BloomKeyCommand? = SceneKeyBinding<BloomKeyCommand>.command(
                    in: Map.bindings, input: key.input, modifiers: key.modifiers)
                return keys.command(try #require(found, "\(name)"), state: rig.state, tick: 9)
            }
            for s in 0..<level.loop {
                slots += 1
                let chosen: Output = row.command(.selectSlot(s), state: rig.state, tick: 9)
                let tabbed: Output = try press("tab")
                let start: [Int] = [0, s, level.gusts[s]]
                if Self.numbers(chosen.selection) != start || Self.numbers(tabbed.selection) != start {
                    faults.append("\(level.id) slot \(s)")
                }
                // Down through every wind and round to the first; each is set once.
                for step in 0...level.flowerCount {
                    winds += 1
                    let wind: Int = (level.gusts[s] + step) % (level.flowerCount + 1)
                    let gust: Action = .setGust(slot: "s\(s)", flower: Self.flowerID(wind), tick: 9)
                    let pressed: Output = row.command(.setWind(wind), state: rig.state, tick: 9)
                    let returned: Output = try press("return")
                    if pressed.actions != [gust] || returned.actions != [gust] {
                        faults.append("\(level.id) slot \(s) wind \(wind)")
                    }
                    if !(try press("down").actions.isEmpty) { faults.append("\(level.id): a candidate move") }
                }
            }
        }
        #expect(faults.isEmpty, "\(faults.count): \(faults.prefix(5))")
        #expect(slots == 540 && winds > 3 * 540)
    }

    @Test func accessibilityControls() throws {
        var most: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            let play: Play = Play(level: level)
            let last: Int = level.loop - 1
            for selection in [nil, BloomSelection.slot(last, candidate: 0), .flower(0)] {
                let controls: [ObjectControl] = Map.controls(level: level, play: play, selection: selection,
                                                             wantedTick: 1)
                most = max(most, controls.count)
                #expect(controls.count == level.flowerCount + 2 && Set(controls.map(\.id)).count == controls.count,
                        "\(level.id)")
                for k in 0..<level.flowerCount {
                    let own: ObjectControl = try #require(controls.first { $0.id == k }, "\(level.id): flower \(k)")
                    #expect(own.label == "Flower \(k)" && own.kind != .adjustable && own.actions.isEmpty, "\(level.id)")
                    #expect(own.value == Map.flowerValue(k, level: level, gusts: play.gusts, wantedTick: 1),
                            "\(level.id): \(own.value)")
                }
                let loop: ObjectControl = try #require(controls.first { $0.id == Map.loopElementID }, "\(level.id)")
                var names: [String] = []
                for wind in 0...level.flowerCount { names.append(Self.Words.wind(wind)) }
                #expect(loop.label == "Wind loop" && loop.kind == .adjustable, "\(level.id)")
                #expect(loop.actions == names + ["Undo", "Redo", "Restart", "Check"], "\(level.id): \(loop.actions)")
                if case .slot? = selection {
                    let value: String = Map.slotValue(last, level: level, gusts: play.gusts, wantedTick: 1)
                    #expect(loop.value.contains(value) && loop.value.lowercased().contains("slot \(last)"),
                            "\(level.id): \(loop.value)")
                } else {
                    #expect(!loop.value.isEmpty && !loop.value.contains { $0.isNumber }, "\(level.id): \(loop.value)")
                }
                let time: ObjectControl = try #require(controls.first { $0.id == Map.timeElementID }, "\(level.id)")
                #expect(time.label == "Time" && time.kind == .adjustable && time.actions.isEmpty, "\(level.id)")
                #expect(time.value == Map.timeValue(1, level: level, gusts: play.gusts), "\(level.id)")
                for control in controls {
                    let texts: [String] = [control.label] + control.actions
                    #expect(!texts.contains(SceneHistoryCommand.resetViewTitle), "\(level.id)")
                }
            }
        }
        #expect(most == 5, "at most 5 elements in the curriculum: \(most)")
        #expect(Level.maxFlowers + 2 == 6)
        #expect(Map.windAction(0) == "Calm" && Map.windAction(4) == "Blow on flower 3")
    }

    @Test func accessibilityActionsFollowTheTable() throws {
        var rig: Rig = try Rig("pg-041")
        let level: Level = rig.level
        let start: Play = rig.play
        // Focus alone has no call: reading the controls selects nothing.
        _ = Map.controls(level: level, play: rig.play, selection: nil, wantedTick: rig.wanted)
        #expect(rig.selected.isEmpty && rig.outputs.isEmpty)

        // Flowers.
        for k in 0..<level.flowerCount {
            var tapped: Rig = try Rig("pg-041")
            try tapped.tap("flower-\(k)")
            let output: Output = try rig.access(.activate, k)
            #expect(rig.selected == [1, k] && Self.spoken(output.feedback) == tapped.spoken, "flower \(k) as a tap")
            for action in [ControlAction.increment, .decrement, .named("Undo"), .named("Calm")] {
                let nothing: Output = try rig.access(action, k)
                #expect(nothing.feedback.isEmpty && rig.selected == [1, k] && rig.sent.isEmpty, "\(action)")
            }
        }

        // The loop: slot 0 first, from nothing and from a flower, in both directions.
        for action in [ControlAction.increment, .decrement] {
            for isFlower in [false, true] {
                var fresh: Rig = try Rig("pg-041")
                if isFlower { try fresh.access(.activate, 1) }
                try fresh.access(action, Map.loopElementID)
                #expect(fresh.selected == [0, 0, 1], "\(action)")
                fresh.check()
            }
        }
        try rig.access(.increment, Map.loopElementID)
        for (action, slot) in [(ControlAction.increment, 1), (.increment, 2), (.decrement, 1), (.decrement, 0),
                               (.decrement, 4), (.increment, 0)] {
            let output: Output = try rig.access(action, Map.loopElementID)
            #expect(rig.selected == [0, slot, level.gusts[slot]], "\(action) to \(slot)")
            let value: String = Map.slotValue(slot, level: level, gusts: rig.play.gusts, wantedTick: rig.wanted)
            #expect(Self.joined(output.feedback).contains(value), "\(action): \(Self.joined(output.feedback))")
        }
        let own: ObjectControl = try #require(Map.controls(level: level, play: rig.play,
                                                           selection: rig.interaction.selection, wantedTick: rig.wanted)
            .first { $0.id == Map.loopElementID })
        let value: Output = try rig.access(.activate, Map.loopElementID)
        #expect(Self.joined(value.feedback).contains(own.value) && rig.selected == [0, 0, 1] && rig.sent.isEmpty)
        // Its named actions, one action each.
        let named: [(String, Action)] = [
            ("Blow on flower 2", .setGust(slot: "s0", flower: "f2", tick: 1)), ("Undo", .undo(tick: 2)),
            ("Redo", .redo(tick: 3)), ("Calm", .setGust(slot: "s0", flower: "calm", tick: 4)),
            ("Restart", .restart(tick: 5)), ("Check", .commit(tick: 6)),
        ]
        for (index, (name, action)) in named.enumerated() {
            let output: Output = try rig.access(.named(name), Map.loopElementID)
            #expect(output.actions == [action] && rig.sent.count == index + 1, "\(name)")
        }
        #expect(rig.refusals.isEmpty && rig.play.gusts == start.gusts)
        let unknown: Output = try rig.access(.named("Water the garden"), Map.loopElementID)
        #expect(unknown.actions.isEmpty && rig.sent.count == 6)

        // Time.
        try rig.show(5)
        for (action, tick) in [(ControlAction.decrement, 4), (.increment, 5), (.increment, 6), (.increment, 7),
                               (.increment, 7), (.activate, 7), (.decrement, 6)] {
            let output: Output = try rig.access(action, Map.timeElementID)
            #expect(rig.wanted == tick && output.actions.isEmpty && rig.selected == [0, 0, 1], "\(action)")
            #expect(Self.joined(output.feedback).contains(rig.reading(tick)), "\(action) to \(tick)")
        }
        for name in ["Undo", "Calm"] {
            #expect(try rig.access(.named(name), Map.timeElementID).actions.isEmpty, "\(name) on time")
        }
        // "Reset view" from the container and from every element.
        for id in [-1, 0, Map.loopElementID, Map.timeElementID] {
            try rig.drag(try rig.emptyPoint(), by: Vec2(40, 0))
            #expect(rig.interaction.orbit.isMoved)
            let output: Output = try rig.access(.resetView, id)
            #expect(output.cameraChanged && !rig.interaction.orbit.isMoved && rig.selected == [0, 0, 1], "id \(id)")
        }
        #expect(rig.sent.count == 6)
        rig.check()
    }

    @Test func outputsCarryTheNewSelection() throws {
        // Command, selection and tick in its own output; pg-041 starts at tick 5 with the loop 1 0 3 3 2.
        let rows: [(BloomKeyCommand, [Int], Int)] = [
            (.selectSlot(2), [0, 2, 3], 5), (.nextSlot, [0, 3, 3], 5), (.previousSlot, [0, 2, 3], 5),
            (.moveWind(1), [0, 2, 0], 5), (.moveWind(-1), [0, 2, 3], 5), (.nextFlower, [1, 0], 5),
            (.previousFlower, [1, 2], 5), (.moveTick(-1), [1, 2], 4), (.firstTick, [1, 2], 0), (.lastTick, [1, 2], 7),
            (.clearSelection, [], 7), (.selectSlot(0), [0, 0, 1], 7), (.setWind(3), [0, 0, 1], 7),
        ]
        for isScrubbing in [false, true] {
            var rig: Rig = try Rig("pg-041")
            for (command, selection, tick) in rows {
                let tag: String = "\(command), scrub \(isScrubbing)"
                var from: Vec2 = Vec2(0, 0)
                if isScrubbing {
                    from = try rig.point("field", room: Vec2(-48, 0))
                    try rig.drag(from, by: Vec2(-48, 0), release: false)
                    #expect(rig.interaction.pending != nil, "\(tag)")
                }
                let output: Output = try rig.command(command)
                #expect(Self.numbers(output.selection) == selection, "\(tag): \(Self.numbers(output.selection))")
                #expect(output.wantedTick == tick && output.pending == nil, "\(tag): tick \(output.wantedTick)")
                if isScrubbing { try rig.touch(.ended, from + Vec2(-48, 0)) }
            }
            // The wind is accepted after the output: only then is it the candidate.
            #expect(rig.selected == [0, 0, 3] && rig.sent.count == 1)
            rig.check()
        }
    }

    // MARK: - T-031 US5: answers

    struct Refusal {
        let name: String
        let id: String
        let setup: [String]
        /// A press on the row after choosing a slot, or a raw action given to the play.
        let press: (slot: Int, wind: Int)?
        let action: Action?
        let reason: ActionRejected.Reason
        let cue: ActionRejected.Cue
        let text: String?
    }

    static func refusals() throws -> [Refusal] {
        let solved: [String] = try witness("pg-001") + ["commit"]
        let five: [String] = ["setGust s0 f0", "setGust s0 f1", "setGust s0 f0", "setGust s0 f1", "setGust s0 f0"]
        return [
            Refusal(name: "solved", id: "pg-001", setup: solved, press: (0, 0), action: nil, reason: .levelEnded,
                    cue: .none, text: finished),
            Refusal(name: "impossible", id: wiltID, setup: ["commit"], press: (0, 1), action: nil,
                    reason: .levelEnded, cue: .none, text: impossible),
            Refusal(name: "stale", id: "pg-001", setup: ["setGust s0 f0"], press: nil,
                    action: .setGust(slot: "s0", flower: "f1", tick: 1), reason: .staleTick, cue: .none, text: nil),
            Refusal(name: "slot", id: "pg-001", setup: [], press: nil,
                    action: .setGust(slot: "s3", flower: "f0", tick: 1), reason: .unknownSlot, cue: .shakeSlot,
                    text: SceneAnnouncements.notPossible),
            Refusal(name: "flower", id: "pg-001", setup: [], press: nil,
                    action: .setGust(slot: "s0", flower: "f2", tick: 1), reason: .unknownFlower, cue: .shakeSlot,
                    text: SceneAnnouncements.notPossible),
            Refusal(name: "locked", id: "pg-002", setup: [], press: (0, 2), action: nil, reason: .lockedSlot,
                    cue: .lockSlot, text: "Slot 0 is locked"),
            Refusal(name: "unchanged", id: "pg-001", setup: [], press: (0, 0), action: nil, reason: .unchanged,
                    cue: .none, text: "Slot 0 is already calm"),
            Refusal(name: "budget", id: "pg-001", setup: five, press: (0, 2), action: nil, reason: .budgetExhausted,
                    cue: .flashBudget, text: SceneAnnouncements.noMovesLeft),
            Refusal(name: "undo", id: "pg-001", setup: [], press: nil, action: .undo(tick: 1), reason: .nothingToUndo,
                    cue: .none, text: SceneAnnouncements.nothingToUndo),
            Refusal(name: "redo", id: "pg-001", setup: [], press: nil, action: .redo(tick: 1), reason: .nothingToRedo,
                    cue: .none, text: SceneAnnouncements.nothingToRedo),
        ]
    }

    @Test func refusalsAnswerAndKeepTheState() throws {
        let cases: [Refusal] = try Self.refusals()
        #expect(cases.count == 10)
        var reasons: Set<ActionRejected.Reason> = []
        for refusal in cases {
            let tag: String = refusal.name
            var rig: Rig = try Rig(refusal.id, after: refusal.setup)
            let before: Play = rig.play
            let tick: Int = rig.wanted
            let heard: [BloomFeedback]
            if let press = refusal.press {
                try rig.select(press.slot)
                let count: Int = rig.feedback.count
                let selected: [Int] = rig.selected
                try rig.command(.setWind(press.wind))
                #expect(rig.sent.count == 1 && rig.refusals == [refusal.reason], "\(tag): asked once, no retry")
                #expect(rig.selected == selected, "\(tag)")
                heard = Array(rig.feedback[count...])
            } else {
                let action: Action = try #require(refusal.action, "\(tag)")
                guard case .failure(let rejection) = rig.play.apply(action) else {
                    Issue.record("\(tag): accepted")
                    continue
                }
                #expect(rejection.reason == refusal.reason, "\(tag)")
                heard = rig.interaction.rejected(rejection, action: action, play: rig.play)
            }
            reasons.insert(refusal.reason)
            #expect(Self.cues(heard) == [refusal.cue], "\(tag): the cue, also none, once")
            #expect(Self.spoken(heard) == (refusal.text.map { [$0] } ?? []), "\(tag): \(heard)")
            #expect(rig.play == before && rig.play.fingerprint == before.fingerprint, "\(tag)")
            #expect(rig.play.edits == before.edits && rig.wanted == tick, "\(tag)")
            rig.check()
        }
        #expect(reasons == Set(ActionRejected.Reason.allCases) && reasons.count == 9, "all nine reasons")

        // The other form of "unchanged", and undo and redo by key.
        for (keys, text) in [(["shift-tab", "return"], "Slot 2 already blows on flower 1"),
                             (["cmd-z"], SceneAnnouncements.nothingToUndo),
                             (["shift-cmd-z"], SceneAnnouncements.nothingToRedo)] {
            var rig: Rig = try Rig("pg-001")
            for key in keys { try rig.run(.key(key)) }
            #expect(rig.spoken.last == text && rig.refusals.count == 1 && rig.sent.count == 1, "\(text)")
            rig.check()
        }
        // A wind that does not exist is never sent.
        for wind in [-1, 3, 99] {
            var rig: Rig = try Rig("pg-001")
            try rig.select(0)
            let output: Output = try rig.command(.setWind(wind))
            #expect(output.actions.isEmpty && Self.spoken(output.feedback) == [SceneAnnouncements.notPossible],
                    "wind \(wind)")
            rig.check()
        }
    }

    @Test func acceptedTexts() throws {
        for isSelected in [true, false] {
            var rig: Rig = try Rig("pg-041")
            if isSelected { try rig.select(0) }
            // The loop 1 0 3 3 2: slot 0 blows on flower 0.
            let steps: [(Action, String)] = [
                (.setGust(slot: "s0", flower: "calm", tick: 1), Words.edit(0, 0)), (.undo(tick: 2), "Undone"),
                (.redo(tick: 3), "Redone"), (.setGust(slot: "s0", flower: "f2", tick: 4), Words.edit(0, 3)),
                (.setGust(slot: "s3", flower: "f0", tick: 5), Words.edit(3, 1)),
                (.setGust(slot: "s4", flower: "f0", tick: 6), Words.edit(4, 1)), (.restart(tick: 7), "Restarted"),
            ]
            var verdicts: Set<String> = []
            for (action, text) in steps {
                guard case .success = rig.play.apply(action) else {
                    Issue.record("\(action) refused")
                    continue
                }
                let heard: [BloomFeedback] = rig.interaction.accepted(action, play: rig.play)
                let verdict: String = Words.verdict(rig.level, rig.play.gusts)
                verdicts.insert(verdict)
                #expect(Self.cues(heard).isEmpty, "\(action)")
                #expect(Self.joined(heard).hasPrefix(text), "\(action): \(Self.joined(heard))")
                #expect(Self.joined(heard).contains(verdict), "\(action): \(Self.joined(heard))")
                let candidate: Int = rig.play.gusts.values[0]
                #expect(rig.selected == (isSelected ? [0, 0, candidate] : []) && rig.wanted == 5, "\(action)")
            }
            #expect(verdicts.contains("All flowers bloom together at tick 6") && verdicts.count >= 2, "\(verdicts)")
        }
    }

    @Test func checkTexts() throws {
        // Level, setup, text of the end or verdict of a failed check, and the tick of a wilt.
        let rows: [(id: String, setup: [String], end: String?, wilt: Int?)] = [
            ("pg-001", try Self.witness("pg-001"), Self.finished, nil), (Self.wiltID, [], Self.impossible, nil),
            ("pg-001", [], nil, 3), ("pg-081", [], nil, 6), ("pg-096", [], nil, nil),
        ]
        for (id, setup, end, wilt) in rows {
            var rig: Rig = try Rig(id, after: setup)
            try rig.show(1)
            let before: Int = rig.feedback.count
            try rig.command(.check)
            #expect(rig.sent == [.commit(tick: setup.count + 1)] && rig.refusals.isEmpty, "\(id)")
            #expect(rig.play.outcome != .open && rig.play.outcome.hasEnded == (end != nil), "\(id)")
            let heard: [BloomFeedback] = Array(rig.feedback[before...])
            let words: String = Self.joined(heard)
            #expect(Self.cues(heard).isEmpty, "\(id)")
            if let end { #expect(Self.spoken(heard) == [end], "\(id): \(words)") } else {
                let verdict: String = Words.verdict(rig.level, rig.play.gusts)
                #expect(words.hasPrefix(Self.notSolved), "\(id): \(words)")
                #expect(words.lowercased().contains(verdict.lowercased()), "\(id): \(words)")
            }
            #expect(rig.wanted == wilt ?? 1 && rig.snapshot.tick == rig.wanted, "\(id): tick \(rig.wanted)")
            rig.check()
        }
        #expect(Map.impossibleText == Self.impossible && SceneAnnouncements.finished == Self.finished)
    }

    @Test func nonFiniteEventsChangeNothing() throws {
        var rig: Rig = try Rig("pg-041")
        try rig.select(1)
        let from: Vec2 = try rig.point("field", room: Vec2(-48, 0))
        for isDown in [false, true] {
            if isDown { try rig.drag(from, by: Vec2(-48, 0), release: false) }
            let selected: [Int] = rig.selected
            let wanted: Int = rig.wanted
            let pending: TickScrub? = rig.interaction.pending
            let orbit: BoundedOrbit = rig.interaction.orbit
            #expect((pending != nil) == isDown && wanted == (isDown ? 3 : 5))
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
        #expect(rig.wanted == 3 && rig.interaction.pending == nil && rig.sent.isEmpty, "the drag goes on and ends")
        rig.check()
    }

    @Test func interactionIsDeterministic() throws {
        let specs: [Transcript] = try Self.transcripts("touch") + (try Self.transcripts("mixed"))
        try #require(specs.count == 21)
        for spec in specs {
            let first: Rig = try Self.play(spec, tier: 0).rig
            let second: Rig = try Self.play(spec, tier: 0).rig
            #expect(first.outputs == second.outputs && first.feedback == second.feedback, "\(spec.id)")
            #expect(first.interaction.orbit == second.interaction.orbit && first.play == second.play, "\(spec.id)")
            #expect(first.outputs.count >= spec.steps.count, "\(spec.id)")
        }
    }

    /// The lines of a played transcript that the digest covers: outputs and results, no mesh and no camera number.
    static func lines(_ spec: Transcript, _ played: Played) -> String {
        var out: String = "\(spec.id) \(spec.method)\n"
        for output in played.rig.outputs {
            var words: [String] = []
            for action in output.actions { words.append(text(action) + " @\(action.tick)") }
            let chosen: String = numbers(output.selection).map { "\($0)" }.joined(separator: ",")
            let pending: String = output.pending.map { "\($0.start)+\($0.steps)" } ?? "-"
            out += "\(words.joined(separator: ";")) \(chosen.isEmpty ? "-" : chosen) \(pending) \(output.wantedTick)"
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
            // Once more at the smallest tier: the answers do not depend on the detail drawn.
            let second: Played = try Self.play(spec, tier: 0)
            #expect(first.rig.outputs == second.rig.outputs, "\(tag)")
            let own: String = Self.lines(spec, first)
            #expect(own == Self.lines(spec, second), "\(tag)")
            text += own
            // The Core alone replays the stated list to the same end.
            var stated: [Action] = []
            for (index, line) in spec.actions.enumerated() { stated.append(try Self.action(line, tick: index + 1)) }
            #expect(stated == first.rig.sent, "\(tag): the ticks count up from 1")
            let replay: String = PhaseGardenReplay.digest(first.rig.level, actions: first.rig.sent)
            #expect(replay == PhaseGardenReplay.digest(first.rig.level, actions: stated), "\(tag)")
            replays.append(replay)
        }
        #expect(replays.digest == fixture.digest, "the replay digest of the fixture")
        let hex: String = StableHash.sha256Hex(Array(text.utf8))
        if Self.pinnedInteractionDigest == "RECORD" {
            print("PROBE pg-interaction-digest \(hex)")
        } else {
            #expect(hex == Self.pinnedInteractionDigest)
        }
    }
}
