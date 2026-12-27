// TimeLockLabyrinthInteractionTests — feature R03-G20-06 T-R03G2006-005, 010, 015, 024, 027, 032 (FR-R03G2006-001
// … 005, 007 … 012; SC-R03G2006-001 … 005, 008; spec US1 … US5, Edge Cases, Counterexamples; research D1,
// D9 … D13; contract specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md). Host tests of the
// pure input controller, the strip's content, the key table, the elements and the texts of Time-Lock Labyrinth.
//
// The expected side never asks the controller or the picker:
//   - rules and readings: `TimeLockLabyrinthRun` and `TimeLockLabyrinthPlay` of the Core, and words of the spec;
//   - screen points: `LabyrinthRays` of `TimeLockLabyrinthPickingTests.swift`, a ray test over the drawn triangles;
//   - camera: π ÷ 600 rad per point, and the limits of the shared framing written out;
//   - orbit touches: the shared `TwistControlGesture` alone, without the quarter turn.
//
// Fixture: Fixtures/interaction-transcripts.json (version 1), 61 transcripts. Actions and ticks are stated by hand from
// the spec; `fingerprint` and `digest` read "RECORD" until two equal host runs. A step names a part, never a pixel;
// `Rig.point` finds the pixel. Steps:
//   - {"tap": part}; {"press": slot} on the strip; {"key": name}; {"access": [element, action]}, the element "gate-k",
//     "time" or "view" (the container, whose one action is "reset");
//   - {"drag": [part, dx, dy]} with "end": "second-finger" or "cancel" (else the finger lifts), or with "during": a
//     list of press, key and access steps that arrive while the finger is down; the finger then moves on and lifts.
// Parts: "gate-k" (hub, frame or pane), "hub-k", "frame-k", "pane-k", "slot-k-s", "echo-body-tick", "traveler",
// "sentinel-j", "rail", "empty". A covered part is asked at the nearest of its triangles that the ray test sees.
// `ticks` holds the wanted tick after each step. Actions are text without their tick: "toggle g0 1", "undo", "redo",
// "restart", "commit".
//
// Pin: `pinnedInteractionDigest` is "RECORD" until two agreeing host runs have printed the digest.
import Foundation
import Testing
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import TimeLockLabyrinthScene

@Suite("TimeLockLabyrinthInteraction")
struct TimeLockLabyrinthInteractionTests {
    typealias Level = TimeLockLabyrinthLevel
    typealias Snapshot = LabyrinthSceneSnapshot
    typealias Action = TimeLockLabyrinthAction
    typealias Play = TimeLockLabyrinthPlay
    typealias Output = LabyrinthInteractionOutput
    typealias Map = TimeLockLabyrinthInputMap
    typealias Run = TimeLockLabyrinthRun

    // MARK: Constants

    /// The interaction digest. "RECORD" prints the value as `PROBE tl-interaction-digest <hex>` and passes; the lead
    /// writes the value here after two equal host runs, and the test then asserts it.
    static let pinnedInteractionDigest: String = 
        "f3d27344676bf1345145fb9328e2fcbd3c1e874150d257592e446abda90b79f2"
    static let phone: Vec2 = Vec2(390, 844)
    static let wide: Vec2 = Vec2(844, 390)
    static let perPoint: Double = Double.pi / 600
    static let timeElement: Int = 16
    /// The id of the scene container, whose custom action is "Reset view".
    static let container: Int = -1
    static let four: [String] = ["tl-001", "tl-021", "tl-041", "tl-081"]
    static let finished: String = "Solved \u{2014} this level is finished"
    static let impossible: String = "No schedule leads out of this labyrinth"
    static let notSolved: String = "Not solved yet \u{2014} "
    static let selectFirst: String = "Select a gate first"
    static let unchanged: String = "the run is unchanged"

    enum FixtureError: Error { case missing(String), unknown(String), refused(String) }

    // MARK: Levels

    static let entries: Result<[LabyrinthCurriculumEntry], any Error> = loadEntries()

    static func loadEntries() -> Result<[LabyrinthCurriculumEntry], any Error> {
        do { return .success(try TimeLockLabyrinthCurriculum.load().entries) } catch { return .failure(error) }
    }

    static func entry(_ id: String) throws -> LabyrinthCurriculumEntry {
        for entry in try entries.get() where entry.level.id == id { return entry }
        throw FixtureError.missing(id)
    }

    static func level(_ id: String) throws -> Level {
        switch id {
        case "r03-g20-cx-swap": return try LabyrinthSceneFixtures.cxSwap()
        case "r03-g20-cx-after": return try LabyrinthSceneFixtures.cxAfter()
        default: return try entry(id).level
        }
    }

    /// tl-001 with horizon 5: its target reaches the exit at tick 5, one tick too late for the hold of 1.
    static func lateLevel() throws -> Level {
        let l: Level = try level("tl-001")
        return try Level(id: "r03-g20-late", columns: l.columns, rows: l.rows, route: l.route,
                         gateIndices: l.gateIndices, gatePatterns: l.gatePatterns, loop: l.loop, locked: l.locked,
                         sentinelPivots: l.sentinelPivots, sentinelAxes: l.sentinelAxes,
                         sentinelAmplitudes: l.sentinelAmplitudes, sentinelOffsets: l.sentinelOffsets,
                         sentinelDirections: l.sentinelDirections, hold: l.hold, horizon: 5, budget: l.budget)
    }

    /// A play of `level` after `texts`, every one accepted, on ticks 1, 2, …
    static func played(_ level: Level, _ texts: [String]) throws -> Play {
        var play: Play = Play(level: level)
        for (index, text) in texts.enumerated() {
            guard case .success = play.apply(try action(text, tick: index + 1)) else {
                throw FixtureError.refused("\(level.id): \(text)")
            }
        }
        return play
    }

    static func played(_ id: String, _ texts: [String]) throws -> Play { try played(try level(id), texts) }

    /// The stored witness of `id` as action texts.
    static func witness(_ id: String) throws -> [String] {
        var out: [String] = []
        for move in try entry(id).moves { out.append("toggle g\(move.gate) \(move.slot)") }
        return out
    }

    // MARK: Text forms

    static func text(_ action: Action) -> String {
        switch action {
        case .toggle(let gate, let slot, _): return "toggle \(gate) \(slot)"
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
            return .toggle(gate: words[1], slot: try #require(Int(words[2])), tick: tick)
        case "undo": return .undo(tick: tick)
        case "redo": return .redo(tick: tick)
        case "restart": return .restart(tick: tick)
        case "commit": return .commit(tick: tick)
        default: throw FixtureError.unknown("action \(text)")
        }
    }

    static func spoken(_ feedback: [LabyrinthFeedback]) -> [String] {
        var out: [String] = []
        for case .announce(let text) in feedback { out.append(text) }
        return out
    }

    /// Every cue, `none` included.
    static func cues(_ feedback: [LabyrinthFeedback]) -> [ActionRejected.Cue] {
        var out: [ActionRejected.Cue] = []
        for case .cue(let cue) in feedback { out.append(cue) }
        return out
    }

    static func joined(_ feedback: [LabyrinthFeedback]) -> String { spoken(feedback).joined(separator: " | ") }

    /// Slots of `patterns` at `gate` as "1" and "0".
    static func isOpen(_ patterns: LabyrinthPatterns, _ gate: Int, _ slot: Int) -> Bool {
        patterns.gates[gate][slot] == 1
    }

    /// The part names of the fixture; empty for a name of another form.
    static func parts(_ name: String) -> [LabyrinthPart] {
        let words: [Substring] = name.split(separator: "-")
        var numbers: [Int] = []
        for word in words.dropFirst() {
            guard let number = Int(word) else { return [] }
            numbers.append(number)
        }
        switch (words.first ?? "", numbers.count) {
        case ("gate", 1): return [.hub(numbers[0]), .frame(numbers[0]), .pane(numbers[0])]
        case ("hub", 1): return [.hub(numbers[0])]
        case ("frame", 1): return [.frame(numbers[0])]
        case ("pane", 1): return [.pane(numbers[0])]
        case ("slot", 2): return [.slot(numbers[0], numbers[1])]
        case ("echo", 2): return [.echo(numbers[0], numbers[1])]
        case ("sentinel", 1): return [.sentinel(numbers[0])]
        case ("traveler", 0): return [.traveler]
        case ("rail", 0): return [.rail]
        default: return []
        }
    }

    // MARK: Rig — the presenter's side

    struct Rig {
        typealias Tests = TimeLockLabyrinthInteractionTests

        let level: Level
        let cache: LabyrinthSceneCache
        let tier: Int
        var play: Play
        var snapshot: Snapshot
        /// The upper picture of a drawn step; nil at rest.
        var upper: Snapshot?
        var present: LabyrinthPresent
        var interaction: TimeLockLabyrinthInteraction
        var viewport: Vec2
        /// The next action tick.
        var tick: Int
        var clock: Double = 0
        var sent: [Action] = []
        var refusals: [ActionRejected.Reason] = []
        var feedback: [LabyrinthFeedback] = []
        var outputs: [Output] = []
        /// Breaches of the output contract; every test that plays ends with `check()`.
        var problems: [String] = []
        private var kept: LabyrinthRays?

        init(_ id: String, after setup: [String] = [], viewport: Vec2 = Tests.phone, tier: Int = 3) throws {
            try self.init(play: try Tests.played(id, setup), viewport: viewport, tier: tier)
        }

        init(play: Play, viewport: Vec2 = Tests.phone, tier: Int = 3) throws {
            self.play = play
            self.viewport = viewport
            self.tier = tier
            level = play.level
            cache = LabyrinthSceneCache(level: play.level)
            let focus: Int = TimeLockLabyrinthSceneCompiler.focusTick(play.level, play.patterns)
            snapshot = try cache.snapshot(patterns: play.patterns, tick: focus, tier: tier)
            present = LabyrinthPresent(tick: focus)
            interaction = TimeLockLabyrinthInteraction(level: play.level, snapshot: snapshot, play: play,
                                                       aspect: viewport.x / viewport.y)
            tick = (play.tick ?? 0) + 1
            try #require(interaction.wantedTick == focus && interaction.selection == nil
                         && interaction.pending == nil, "\(play.level.id): the first state")
        }

        var state: LabyrinthInputState { LabyrinthInputState(play: play, present: present) }
        var scene: LabyrinthDrawnScene { LabyrinthDrawnScene(lower: snapshot, upper: upper) }
        var view: LabyrinthView { LabyrinthView(interaction.camera, viewport) }
        var wanted: Int { interaction.wantedTick }
        var selected: [Int] { interaction.selection.map { [$0.gate, $0.slot] } ?? [] }
        var spoken: [String] { Tests.spoken(feedback) }
        var strip: LabyrinthStrip {
            Map.strip(level: level, play: play, selection: interaction.selection, wantedTick: wanted)
        }
        /// The reading of the wanted tick.
        var reading: String { Map.timeValue(wanted, level: level, patterns: play.patterns) }

        /// What was said and cued from item `start` on.
        func heard(from start: Int) -> [LabyrinthFeedback] { Array(feedback[start...]) }

        func check(_ sourceLocation: SourceLocation = #_sourceLocation) {
            #expect(problems.isEmpty, "\(level.id): \(problems)", sourceLocation: sourceLocation)
        }

        /// Draws the play at the wanted tick, at rest.
        mutating func draw() throws {
            guard snapshot.patterns != play.patterns || snapshot.tick != wanted || upper != nil else { return }
            snapshot = try cache.snapshot(patterns: play.patterns, tick: wanted, tier: tier)
            upper = nil
            present = LabyrinthPresent(tick: wanted)
            kept = nil
        }

        mutating func rays() throws -> LabyrinthRays {
            if let kept { return kept }
            let made: LabyrinthRays = try LabyrinthRays(snapshot, level)
            kept = made
            return made
        }

        // MARK: Points

        /// A visible point of `name`: the projected triangle centre nearest the middle of the part that the ray test
        /// names as the part; nil when every triangle is covered or outside the window.
        mutating func visiblePoint(_ name: String, room: Vec2 = Vec2(0, 0)) throws -> Vec2? {
            let rays: LabyrinthRays = try self.rays()
            let view: LabyrinthView = self.view
            let parts: [LabyrinthPart] = Tests.parts(name)
            guard !parts.isEmpty else { throw FixtureError.unknown("part \(name)") }
            for part in parts {
                guard let piece = rays.pieces[part] else { continue }
                let middle: Vec2 = view.screen((piece.low + piece.high) / 2) ?? Vec2(0, 0)
                var found: [(point: Vec2, away: Double)] = []
                for i in stride(from: 0, to: piece.corners.count, by: 3) {
                    let centre: Vec3 = (piece.corners[i] + piece.corners[i + 1] + piece.corners[i + 2]) / 3
                    guard let p = view.screen(centre), view.holds(p), view.holds(p + room) else { continue }
                    found.append((p, (p - middle).length))
                }
                found.sort { $0.away < $1.away }
                for candidate in found where rays.surface(candidate.point, view) == part { return candidate.point }
            }
            return nil
        }

        mutating func point(_ name: String, room: Vec2 = Vec2(0, 0)) throws -> Vec2 {
            if name == "empty" { return try emptyPoint(room: room) }
            return try #require(try visiblePoint(name, room: room), "\(level.id): a visible point of \(name)")
        }

        /// A point more than 24 points from every part, with room for a drag of `room`.
        mutating func emptyPoint(room: Vec2 = Vec2(0, 0)) throws -> Vec2 {
            let rays: LabyrinthRays = try self.rays()
            let view: LabyrinthView = self.view
            let outlines: [LabyrinthPart: LabyrinthOutline] = rays.outlines(view)
            for i in 0..<289 {
                let p: Vec2 = Vec2(20 + (viewport.x - 40) * Double(i % 17) / 16,
                                   20 + (viewport.y - 40) * Double(i / 17) / 16)
                if view.holds(p + room), rays.answer(p, view, outlines, radius: 24) == nil { return p }
            }
            throw FixtureError.missing("\(level.id): an empty point")
        }

        // MARK: Input

        @discardableResult
        mutating func touch(_ phase: PointerPhase, _ p: Vec2, id: Int = 1, gap: Double = 0.02) throws -> Output {
            clock += gap
            let event: PointerEvent = PointerEvent(id: id, phase: phase, location: p, timestamp: clock)
            let output: Output = interaction.handle(event, viewport: viewport, snapshot: scene, state: state,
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
        mutating func command(_ command: LabyrinthKeyCommand) throws -> Output {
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
            let before: LabyrinthPatterns = play.patterns
            switch play.apply(action) {
            case .success: feedback += interaction.accepted(action, before: before, play: play)
            case .failure(let rejection):
                refusals.append(rejection.reason)
                feedback += interaction.rejected(rejection, action: action, play: play)
            }
        }

        mutating func select(_ k: Int) throws {
            for _ in 0..<level.gateCount where interaction.selection?.gate != k { try command(.nextGate) }
            try #require(interaction.selection?.gate == k, "\(level.id): gate \(k)")
        }

        mutating func show(_ t: Int) throws {
            for _ in 0..<level.horizon where wanted != t { try command(.moveTick(t > wanted ? 1 : -1)) }
            try #require(wanted == t && snapshot.tick == t, "\(level.id): tick \(t)")
        }

        // MARK: Fixture steps

        mutating func run(_ step: Step) throws {
            switch step {
            case .tap(let part): try tap(part)
            case .press(let slot): try command(.toggleSlot(slot))
            case .key(let name):
                let key: Tests.Key = try #require(Tests.keys[name], "key \(name)")
                let found: LabyrinthKeyCommand? = SceneKeyBinding<LabyrinthKeyCommand>.command(
                    in: Map.bindings, input: key.input, modifiers: key.modifiers)
                try command(try #require(found, "no command for \(name)"))
            case .access(let element, let name): try run(access: name, on: element)
            case .drag(let part, let by, let end, let during):
                let from: Vec2 = try point(part, room: by)
                try drag(from, by: by, release: false)
                var last: Vec2 = from + by
                if !during.isEmpty {
                    for box in during { try run(box.step) }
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
                    try touch(.moved, last + Vec2(0, 1))
                    try touch(.ended, last)
                    try touch(.ended, other, id: 2)
                }
            }
        }

        mutating func run(access name: String, on element: String) throws {
            if element == "view" {
                try #require(name == "reset", "view action \(name)")
                try access(.resetView, Tests.container)
                return
            }
            let id: Int
            if element == "time" { id = Tests.timeElement } else {
                guard case .hub(let k)? = Tests.parts(element).first else {
                    throw FixtureError.unknown("element \(element)")
                }
                id = k
            }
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
        case tap(String), press(Int), key(String)
        case access(String, String)
        case drag(String, Vec2, DragEnd, [StepBox])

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
                var inner: [StepBox] = []
                for step in try box.decodeIfPresent([Step].self, forKey: key("during")) ?? [] {
                    if case .drag = step { throw FixtureError.unknown("a drag inside a drag") }
                    if case .tap = step { throw FixtureError.unknown("a tap inside a drag") }
                    inner.append(StepBox(step))
                }
                self = .drag(part, Vec2(dx, dy), end, inner)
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

    static func loadFixture() -> Result<Fixture, any Error> {
        guard let url = Bundle.module.url(forResource: "interaction-transcripts", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            return .failure(FixtureError.missing("interaction-transcripts.json"))
        }
        do { return .success(try decode(try Data(contentsOf: url))) } catch { return .failure(error) }
    }

    static func decode(_ data: Data) throws -> Fixture {
        let made: Fixture = try JSONDecoder().decode(Fixture.self, from: data)
        guard made.version == 1 else { throw FixtureError.unknown("version \(made.version)") }
        for spec in made.transcripts where !["touch", "key", "access", "mixed"].contains(spec.method) {
            throw FixtureError.unknown("method \(spec.method)")
        }
        return made
    }

    static func transcripts(_ method: String) throws -> [Transcript] {
        var out: [Transcript] = []
        for spec in try fixture.get().transcripts where spec.method == method { out.append(spec) }
        return out
    }

    /// The end of a played transcript, without its scenes.
    struct Played: Sendable {
        let ticks: [Int]
        let level: Level
        let play: Play
        let interaction: TimeLockLabyrinthInteraction
        let sent: [Action]
        let outputs: [Output]
        let feedback: [LabyrinthFeedback]
        let refusals: [ActionRejected.Reason]
        let problems: [String]

        init(_ rig: Rig, ticks: [Int]) {
            self.ticks = ticks
            level = rig.level
            play = rig.play
            interaction = rig.interaction
            sent = rig.sent
            outputs = rig.outputs
            feedback = rig.feedback
            refusals = rig.refusals
            problems = rig.problems
        }

        var actions: [String] {
            var out: [String] = []
            for action in sent { out.append(TimeLockLabyrinthInteractionTests.text(action)) }
            return out
        }
    }

    /// Plays a transcript from the level's start in the authored view.
    static func play(_ spec: Transcript) throws -> Played {
        try #require(spec.viewport.count == 2)
        var rig: Rig = try Rig(spec.level, viewport: Vec2(spec.viewport[0], spec.viewport[1]))
        var ticks: [Int] = []
        for step in spec.steps {
            try rig.run(step)
            ticks.append(rig.wanted)
        }
        return Played(rig, ticks: ticks)
    }

    /// Every transcript of the fixture played once, by "id method"; the tests that ask for a repeat play it again.
    static let playedOnce: Result<[String: Played], any Error> = playAll()

    static func playAll() -> Result<[String: Played], any Error> {
        do {
            var out: [String: Played] = [:]
            for spec in try fixture.get().transcripts { out[spec.id + " " + spec.method] = try play(spec) }
            return .success(out)
        } catch { return .failure(error) }
    }

    /// The one shared play of `spec`.
    static func once(_ spec: Transcript) throws -> Played {
        try #require(try playedOnce.get()[spec.id + " " + spec.method], "\(spec.id) \(spec.method)")
    }

    /// Takes the shared play of `spec` and compares it with its own expected lists, and its end with the Core's replay of the stated
    /// actions.
    @discardableResult
    static func verify(_ spec: Transcript) throws -> Played {
        let own: Played = try once(spec)
        let tag: String = "\(spec.id) \(spec.method)"
        #expect(own.actions == spec.actions, "\(tag)")
        #expect(own.ticks == spec.ticks, "\(tag)")
        #expect(own.play.fingerprint == (try played(spec.level, spec.actions).fingerprint), "\(tag)")
        if spec.fingerprint != "RECORD" { #expect(own.play.fingerprint == spec.fingerprint, "\(tag)") }
        #expect(own.refusals.isEmpty && own.interaction.pending == nil, "\(tag)")
        #expect(own.problems.isEmpty, "\(tag): \(own.problems)")
        return own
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
        }
        #expect(counts == ["touch": 20, "key": 20, "access": 20, "mixed": 1])
        #expect(ids["touch"] == ids["key"] && ids["touch"] == ids["access"])
        #expect(ids["mixed"] == ["tl-041/command-during-scrub"])
        let bad: [String] = ["{\"swipe\":\"rail\"}", "{\"tap\":\"rail\",\"key\":\"tab\"}", "{\"drag\":[\"rail\",1]}",
                             "{\"drag\":[\"rail\",1,0],\"end\":\"later\"}", "{}",
                             "{\"drag\":[\"rail\",1,0],\"during\":[{\"tap\":\"rail\"}]}"]
        for text in bad {
            #expect(throws: (any Error).self) { try JSONDecoder().decode(Step.self, from: Data(text.utf8)) }
        }
        #expect(throws: FixtureError.self) {
            try Self.decode(Data("{\"version\":2,\"transcripts\":[],\"digest\":\"\"}".utf8))
        }
        let row: String = "{\"id\":\"a\",\"method\":\"pen\",\"level\":\"tl-001\",\"viewport\":[1,1],\"steps\":[],"
            + "\"actions\":[],\"ticks\":[],\"fingerprint\":\"\"}"
        #expect(throws: FixtureError.self) {
            try Self.decode(Data(("{\"version\":1,\"transcripts\":[" + row + "],\"digest\":\"\"}").utf8))
        }
        #expect(throws: FixtureError.self) { try Self.level("tl-999") }
    }

    struct Facts {
        let id: String
        /// Columns, rows, gates, loop, horizon, sentinels, budget.
        let counts: [Int]
        let locked: [Int]
        /// `focusTick` of the start and of the target.
        let focus: [Int]
        let start: String
        let moves: String
    }

    /// The table of tasks.md §Fixtures; moves as "gate:slot".
    static let facts: [Facts] = [
        Facts(id: "tl-001", counts: [4, 4, 1, 3, 6, 1, 6], locked: [], focus: [4, 5], start: "111", moves: "0:0,0:2"),
        Facts(id: "tl-015", counts: [4, 3, 1, 2, 5, 1, 6], locked: [], focus: [1, 4], start: "10", moves: "0:0,0:1"),
        Facts(id: "tl-019", counts: [4, 3, 1, 2, 4, 1, 6], locked: [], focus: [3, 4], start: "10", moves: "0:0,0:1"),
        Facts(id: "tl-021", counts: [8, 4, 2, 3, 9, 1, 6], locked: [1], focus: [6, 9], start: "001,110",
              moves: "0:0,0:2"),
        Facts(id: "tl-026", counts: [7, 4, 2, 3, 8, 1, 6], locked: [1], focus: [4, 8], start: "100,011",
              moves: "0:0,0:1"),
        Facts(id: "tl-027", counts: [8, 3, 2, 3, 11, 1, 6], locked: [1], focus: [6, 9], start: "010,011",
              moves: "0:0,0:1"),
        Facts(id: "tl-041", counts: [8, 5, 2, 3, 12, 1, 6], locked: [], focus: [8, 11], start: "011,111",
              moves: "0:2,1:0,1:1"),
        Facts(id: "tl-043", counts: [6, 3, 2, 2, 7, 2, 6], locked: [], focus: [1, 7], start: "10,00",
              moves: "0:0,0:1,1:1"),
        Facts(id: "tl-061", counts: [7, 4, 3, 3, 17, 2, 7], locked: [0], focus: [9, 15], start: "010,001,010",
              moves: "1:1,1:2,2:1,2:2"),
        Facts(id: "tl-071", counts: [6, 5, 2, 3, 15, 1, 7], locked: [], focus: [10, 14], start: "010,001",
              moves: "0:1,0:2,1:1,1:2"),
        Facts(id: "tl-076", counts: [5, 4, 3, 3, 19, 2, 8], locked: [0], focus: [10, 17], start: "111,001,101",
              moves: "1:1,1:2,2:0,2:1,2:2"),
        Facts(id: "tl-078", counts: [7, 4, 3, 3, 14, 1, 8], locked: [2], focus: [9, 12], start: "110,100,001",
              moves: "0:0,0:1,0:2,1:0,1:2"),
        Facts(id: "tl-081", counts: [6, 6, 3, 4, 26, 3, 8], locked: [], focus: [4, 24], start: "1000,1101,1011",
              moves: "0:0,0:3,1:1,1:3,2:0,2:3"),
        Facts(id: "tl-098", counts: [8, 7, 4, 5, 30, 3, 10], locked: [3], focus: [14, 28],
              start: "11011,01111,10000,00100", moves: "0:1,0:3,0:4,1:1,1:3,1:4,2:0,2:2"),
    ]

    @Test func levelFactsMatchTheFixture() throws {
        for facts in Self.facts {
            let entry: LabyrinthCurriculumEntry = try Self.entry(facts.id)
            let level: Level = entry.level
            let counts: [Int] = [level.columns, level.rows, level.gateCount, level.loop, level.horizon,
                                 level.sentinelCount, level.budget]
            #expect(counts == facts.counts && level.locked == facts.locked, "\(facts.id): \(counts)")
            let focus: [Int] = [TimeLockLabyrinthSceneCompiler.focusTick(level, level.startPatterns),
                                TimeLockLabyrinthSceneCompiler.focusTick(level, entry.target)]
            #expect(focus == facts.focus, "\(facts.id): \(focus)")
            var start: [String] = []
            for gate in level.gatePatterns { start.append(gate.map { String($0) }.joined()) }
            #expect(start.joined(separator: ",") == facts.start, "\(facts.id): \(start)")
            var moves: [String] = []
            for move in entry.moves { moves.append("\(move.gate):\(move.slot)") }
            #expect(moves.joined(separator: ",") == facts.moves, "\(facts.id): \(moves)")
        }
        let swap: Level = try LabyrinthSceneFixtures.cxSwap()
        #expect(swap.certifiedImpossible && Run.judge(swap, swap.startPatterns) == .impossible)
        let late: Level = try Self.lateLevel()
        let target: LabyrinthPatterns = try Self.entry("tl-001").target
        #expect(Run.judge(late, target) == .stranded && late.hold == 1)
        #expect(Run.readout(late, target).ticks[5].routeIndex == late.route.count - 1)
    }

    static let settingNames: [String] = ["stepTravel", "touchRadius", "highlightGain", "contrastGain", "turnRest",
                                         "cutGap"]
    static let standardValues: [Double] = [24, 22, 0.16, 0.8, 16, 16]

    static func settings(_ v: [Double]) throws -> LabyrinthInputSettings {
        try LabyrinthInputSettings(stepTravel: v[0], touchRadius: v[1], highlightGain: v[2], contrastGain: v[3],
                                   turnRest: Int(v[4]), cutGap: Int(v[5]))
    }

    /// The refusal of `v`, nil when it is accepted.
    static func refusal(_ v: [Double]) throws -> LabyrinthInputError? {
        do {
            _ = try settings(v)
            return nil
        } catch {
            return try #require(error as? LabyrinthInputError)
        }
    }

    @Test func inputSettingsRefuseOutOfRange() throws {
        let standard: LabyrinthInputSettings = LabyrinthInputSettings.standard
        #expect(try Self.settings(Self.standardValues) == standard)
        #expect(standard.twist.stepTravel == 24 && standard.twist.touchRadius == 22)
        #expect(standard.twist.highlightGain == 0.16 && standard.contrastGain == 0.8)
        #expect(standard.turnRest == 16 && standard.cutGap == 16)
        let low: [Double] = [7.999, 21.999, -0.001, 0.159, 5, 9]
        let high: [Double] = [64.001, 44.001, 1.001, 1.001, 61, 61]
        for i in 0..<6 {
            var values: [Double] = [low[i], high[i]]
            if i < 4 { values += [Double.infinity, -Double.infinity, Double.nan] }
            for value in values {
                var v: [Double] = Self.standardValues
                v[i] = value
                let refused: LabyrinthInputError = try #require(try Self.refusal(v),
                                                                "\(Self.settingNames[i]) \(value) accepted")
                #expect(refused.reasonCode == "r3-g20.input")
                guard case .setting(let name, let found) = refused else {
                    Issue.record("\(refused)")
                    continue
                }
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
        // The ends of the ranges are allowed; the contrast gain may equal the gain, but not lie below it.
        #expect(try Self.refusal([8, 22, 0, 0, 6, 10]) == nil)
        #expect(try Self.refusal([64, 44, 1, 1, 60, 60]) == nil)
        #expect(try Self.refusal([24, 22, 0.6, 0.5, 16, 16]) == .setting(name: "contrastGain", value: 0.5))
    }

    @Test func gainFollowsIncreaseContrast() throws {
        #expect(LabyrinthInputSettings.standard.gain(increaseContrast: false) == 0.16)
        #expect(LabyrinthInputSettings.standard.gain(increaseContrast: true) == 0.8)
        let other: LabyrinthInputSettings = try Self.settings([24, 22, 0.3, 0.6, 16, 16])
        #expect(other.gain(increaseContrast: false) == 0.3 && other.gain(increaseContrast: true) == 0.6)
    }

    // MARK: - T-010 US1: toggles and the strip

    @Test func touchTranscripts() throws {
        let specs: [Transcript] = try Self.transcripts("touch")
        try #require(specs.count == 20)
        for spec in specs { try Self.verify(spec) }
    }

    @Test func slotPressSendsOneToggle() throws {
        var rig: Rig = try Rig("tl-001")
        let start: Play = rig.play
        try rig.tap("gate-0")
        #expect(rig.sent.isEmpty && rig.selected == [0, 0])
        let output: Output = try rig.command(.toggleSlot(2))
        #expect(output.actions == [.toggle(gate: "g0", slot: 2, tick: 1)] && rig.selected == [0, 2])
        let after: LabyrinthPatterns = try #require(Run.applied(rig.level, start.patterns,
                                                                LabyrinthToggle(gate: 0, slot: 2)))
        #expect(rig.play.patterns == after && rig.play.edits == 1 && after.gates == [[1, 1, 0]])
        #expect(rig.snapshot.patterns == after)
        let once: Rig = rig
        try rig.command(.toggleSlot(2))
        #expect(rig.play.patterns == start.patterns && rig.play.edits == 2, "pressed again")
        rig.check()
        rig = once
        try rig.command(.undo)
        #expect(rig.play.patterns == start.patterns && rig.play.edits == 0, "undone")
        #expect(rig.play.fingerprint == start.fingerprint)
        rig.check()
    }

    @Test func pressWithoutEffectSaysSo() throws {
        for (slot, isSame) in [(0, true), (2, false)] {
            var rig: Rig = try Rig("tl-001")
            let before: LabyrinthReadout = Run.readout(rig.level, rig.play.patterns)
            try rig.tap("gate-0")
            let start: Int = rig.feedback.count
            try rig.command(.toggleSlot(slot))
            #expect(rig.play.edits == 1 && rig.play.patterns.gates[0][slot] == 0, "slot \(slot)")
            let after: LabyrinthReadout = Run.readout(rig.level, rig.play.patterns)
            #expect((before.ticks == after.ticks) == isSame, "slot \(slot): the Core's run")
            let heard: String = Self.joined(rig.heard(from: start))
            #expect(heard.hasPrefix("Slot \(slot) closed"), "\(heard)")
            #expect(heard.hasSuffix(Self.unchanged) == isSame, "\(heard)")
            #expect(heard.contains(Self.unchanged) == isSame, "\(heard)")
            rig.check()
        }
    }

    @Test func onlySlotPressesSendActions() throws {
        for id in ["tl-001", "tl-041", "tl-061"] {
            var rig: Rig = try Rig(id)
            let print: String = rig.play.fingerprint
            var names: [String] = ["traveler", "rail", "empty"]
            for k in 0..<rig.level.gateCount {
                names += ["hub-\(k)", "frame-\(k)", "pane-\(k)"]
                for s in 0..<rig.level.loop { names.append("slot-\(k)-\(s)") }
            }
            for body in 0...rig.level.sentinelCount { names += ["echo-\(body)-0", "echo-\(body)-3"] }
            for j in 0..<rig.level.sentinelCount { names.append("sentinel-\(j)") }
            var kinds: Set<Substring> = []
            for name in names {
                let found: Vec2? = name == "empty" ? try rig.emptyPoint() : try rig.visiblePoint(name)
                guard let p = found else { continue }
                kinds.insert(name.prefix(4))
                try rig.tap(p)
                #expect(rig.sent.isEmpty, "\(id): a tap on \(name)")
            }
            #expect(kinds.isSuperset(of: ["trav", "rail", "empt", "fram", "slot", "echo", "sent"]), "\(id): \(kinds)")
            try rig.drag(try rig.point("rail", room: Vec2(0, -48)), by: Vec2(0, -48))
            try rig.drag(try rig.emptyPoint(room: Vec2(60, 0)), by: Vec2(60, 0))
            for command in [LabyrinthKeyCommand.nextGate, .previousGate, .moveSlot(1), .moveSlot(-1), .moveTick(-1),
                            .firstTick, .lastTick, .clearSelection, .resetView] {
                try rig.command(command)
            }
            #expect(rig.sent.isEmpty && rig.play.fingerprint == print && rig.play.edits == 0, "\(id)")
            // The same rig still sends when a slot is pressed.
            try rig.select(rig.level.freeGates[0])
            try rig.command(.toggleChosen)
            #expect(rig.sent.count == 1, "\(id)")
            rig.check()
        }
    }

    @Test func toggleKeepsTheShownTick() throws {
        for id in Self.four {
            var rig: Rig = try Rig(id)
            try rig.select(0)
            for t in [0, 2, rig.level.horizon] {
                try rig.show(t)
                for command in [LabyrinthKeyCommand.toggleSlot(1), .undo, .redo, .restart] {
                    try rig.command(command)
                    #expect(rig.wanted == t, "\(id): \(command) at tick \(t)")
                }
            }
            #expect(rig.sent.count == 12 && rig.refusals.isEmpty, "\(id)")
            rig.check()
        }
    }

    @Test func witnessesEndSolved() throws {
        for (id, count) in [("tl-001", 2), ("tl-021", 2), ("tl-041", 3), ("tl-081", 6)] {
            var rig: Rig = try Rig(id)
            let entry: LabyrinthCurriculumEntry = try Self.entry(id)
            for move in entry.moves {
                try rig.select(move.gate)
                try rig.command(.toggleSlot(move.slot))
                #expect(rig.selected == [move.gate, move.slot], "\(id): the pressed slot is chosen")
            }
            #expect(rig.play.edits == count && rig.sent.count == count, "\(id)")
            #expect(rig.play.patterns == entry.target && rig.play.outcome == .open, "\(id)")
            try rig.command(.check)
            #expect(rig.play.outcome == .solved && rig.refusals.isEmpty, "\(id)")
            rig.check()
        }
    }

    @Test func stripContentOfEveryLevel() throws {
        var gates: Int = 0
        var slots: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            let play: Play = Play(level: level)
            for t in [0, 1, level.horizon] {
                let none: LabyrinthStrip = Map.strip(level: level, play: play, selection: nil, wantedTick: t)
                #expect(none.title == nil && none.slots.isEmpty, "\(level.id)")
                #expect(none.hasEarlier == (t > 0) && none.hasLater == (t < level.horizon), "\(level.id) \(t)")
            }
            for k in 0..<level.gateCount {
                gates += 1
                slots += level.loop
                for t in 0...level.horizon {
                    let chosen: Int = (t + 1) % level.loop
                    let strip: LabyrinthStrip = Map.strip(level: level, play: play,
                                                          selection: LabyrinthSelection(gate: k, slot: chosen),
                                                          wantedTick: t)
                    var expected: [[Int]] = []
                    var found: [[Int]] = []
                    for s in 0..<level.loop {
                        let next: Bool = t < level.horizon && s == t % level.loop
                        expected.append([s, level.gatePatterns[k][s], next ? 1 : 0, s == chosen ? 1 : 0])
                    }
                    for slot in strip.slots {
                        found.append([slot.slot, slot.isOpen ? 1 : 0, slot.isNext ? 1 : 0, slot.isChosen ? 1 : 0])
                    }
                    #expect(found == expected, "\(level.id) gate \(k) tick \(t)")
                    let title: String = "Gate \(k)" + (level.locked.contains(k) ? ", locked" : "")
                    #expect(strip.title == title && strip.hasEarlier == (t > 0), "\(level.id) \(k) \(t)")
                    #expect(strip.hasLater == (t < level.horizon), "\(level.id) \(k) \(t)")
                }
            }
        }
        #expect(gates == 225 && slots == 760)
    }

    // MARK: - T-015 US2: the scrub

    @Test func orbitTouchesAreNotTurned() throws {
        var rig: Rig = try Rig("tl-041")
        let authored: BoundedOrbit = rig.interaction.orbit
        var starts: [(point: Vec2, target: TwistTarget<LabyrinthControl>)] = [(try rig.emptyPoint(), .empty)]
        for (name, control) in [("frame-0", LabyrinthControl.gate(0)), ("traveler", .traveler),
                                ("sentinel-0", .sentinel(0))] {
            starts.append((try rig.point(name), .selectable(control)))
        }
        for i in 0..<100 {
            try rig.command(.resetView)
            // Every tenth orbit is the first one after a scrub.
            if i % 10 == 0 {
                try rig.drag(try rig.point("echo-0-4", room: Vec2(0, -24)), by: Vec2(0, -24))
                try rig.drag(try rig.point("echo-0-4", room: Vec2(0, 24)), by: Vec2(0, 24))
                try #require(rig.wanted == 8 && rig.interaction.orbit == authored)
            }
            var plain: TwistControlGesture<LabyrinthControl> = TwistControlGesture<LabyrinthControl>(
                orbit: authored, stepTravel: 24)
            let start: (point: Vec2, target: TwistTarget<LabyrinthControl>) = starts[i % starts.count]
            var end: Vec2 = Vec2(Double((i * 37) % 160) - 79.5, Double((i * 53) % 140) - 69.25)
            // Within 10 points it would be a tap.
            if end.length < 20 { end = end + Vec2(40, 0) }
            var events: [PointerEvent] = []
            var time: Double = rig.clock + 1
            events.append(PointerEvent(id: 1, phase: .began, location: start.point, timestamp: time))
            for j in 1...6 {
                time += 0.02
                let along: Vec2 = start.point + end * (Double(j) / 6)
                events.append(PointerEvent(id: 1, phase: .moved, location: along, timestamp: time))
                // Every third touch goes on with two fingers.
                if i % 3 == 0, j == 4 {
                    events.append(PointerEvent(id: 2, phase: .began, location: Vec2(300, 700), timestamp: time))
                    events.append(PointerEvent(id: 2, phase: .moved, location: Vec2(320, 760), timestamp: time))
                }
            }
            if i % 3 == 0 {
                events.append(PointerEvent(id: 2, phase: .ended, location: Vec2(320, 760), timestamp: time))
            }
            events.append(PointerEvent(id: 1, phase: .ended, location: start.point + end, timestamp: time + 0.02))
            var moved: Bool = false
            for (j, event) in events.enumerated() {
                rig.clock = event.timestamp
                let own: Output = try rig.settle(rig.interaction.handle(event, viewport: rig.viewport,
                                                                        snapshot: rig.scene, state: rig.state,
                                                                        tick: rig.tick))
                let shared: TwistGestureOutput<LabyrinthControl> = plain.handle(event, viewport: rig.viewport,
                                                                                target: { start.target }, ended: false)
                #expect(rig.interaction.orbit == plain.orbit, "touch \(i) event \(j)")
                #expect(own.cameraChanged == shared.cameraChanged, "touch \(i) event \(j)")
                #expect(own.wantedTick == 8 && own.pending == nil && own.feedback.isEmpty, "touch \(i) event \(j)")
                moved = moved || shared.cameraChanged
            }
            #expect(moved, "touch \(i) moves the camera")
        }
        #expect(rig.sent.isEmpty && rig.selected.isEmpty)
        rig.check()
    }

    @Test func turnMapsUpToLater() {
        var turn: ScrubTurn = ScrubTurn()
        let down: Vec2 = Vec2(120, 400)
        #expect(turn.pivot == nil && turn.turned(Vec2(7, 9)) == Vec2(7, 9))
        turn.begin(at: down)
        #expect(turn.pivot == down && turn.turned(down) == down)
        for (delta, turned) in [(Vec2(0, -48), Vec2(48, 0)), (Vec2(0, 24), Vec2(-24, 0)), (Vec2(10, 0), Vec2(0, 10)),
                                (Vec2(-6, 30), Vec2(-30, -6)), (Vec2(200, -150), Vec2(150, 200))] {
            // Any finger is turned about the same touch-down, so a distance between two fingers stays.
            #expect(turn.turned(down + delta) == down + turned, "\(delta)")
        }
        #expect(!turn.turned(Vec2(Double.nan, 1)).isFinite && !turn.turned(Vec2(1, Double.infinity)).isFinite)
        turn.end()
        #expect(turn == ScrubTurn() && turn.turned(Vec2(7, 9)) == Vec2(7, 9))
    }

    @Test func scrubFollowsTheFinger() throws {
        for name in ["echo-0-4", "echo-1-3", "rail", "from below"] {
            var rig: Rig = try Rig("tl-001")
            try rig.show(2)
            if name == "from below" {
                // Pitch 0.35 to -0.6: the eye is under the board, and later is still up.
                let down: Vec2 = Vec2(0, 0.95 / Self.perPoint)
                try rig.drag(try rig.emptyPoint(room: down), by: down)
                #expect(abs(rig.interaction.orbit.pitch + 0.6) < 1e-9)
            }
            let orbit: BoundedOrbit = rig.interaction.orbit
            let print: String = rig.play.fingerprint
            let from: Vec2 = try rig.point(name == "from below" ? "echo-0-4" : name)
            // Points up from the touch-down, tick.
            let path: [(Double, Int)] = [(48, 4), (0, 2), (96, 6), (300, 6), (48, 4), (-48, 0), (-300, 0), (24, 3)]
            try rig.touch(.began, from, gap: 1)
            #expect(rig.wanted == 2 && rig.interaction.pending == nil, "\(name): touch-down")
            var last: Double = 0
            for (up, tick) in path {
                try rig.move(from - Vec2(0, last), by: Vec2(0, last - up))
                last = up
                #expect(rig.wanted == tick, "\(name): \(up) points up")
                #expect(rig.interaction.pending?.start == 2 && rig.interaction.pending?.tick == tick, "\(name)")
            }
            try rig.touch(.ended, from - Vec2(0, last))
            #expect(rig.wanted == 3 && rig.interaction.pending == nil && rig.selected.isEmpty, "\(name): let go")
            #expect(rig.sent.isEmpty && rig.play.fingerprint == print, "\(name)")
            #expect(rig.interaction.orbit == orbit, "\(name): the camera stands")
            rig.check()
        }
        // The nearest whole tick; an exact half is not asked for.
        for (points, ticks) in [(11.9, 0), (12.1, 1), (35.9, 1), (36.1, 2)] {
            for sign in [1.0, -1.0] {
                var rig: Rig = try Rig("tl-001")
                try rig.show(3)
                try rig.touch(.began, try rig.point("echo-0-4"), gap: 1)
                let from: Vec2 = try rig.point("echo-0-4")
                try rig.touch(.moved, from - Vec2(0, sign * points))
                #expect(rig.wanted == 3 + Int(sign) * ticks, "\(points) points, \(sign)")
                try rig.settle(rig.interaction.cancel())
                rig.check()
            }
        }
        // Sideways it scrubs nothing and turns nothing.
        for across in [60.0, -60.0] {
            var rig: Rig = try Rig("tl-001")
            let orbit: BoundedOrbit = rig.interaction.orbit
            try rig.drag(try rig.point("echo-0-4", room: Vec2(across, 0)), by: Vec2(across, 0))
            #expect(rig.wanted == 4 && rig.interaction.orbit == orbit && rig.feedback.isEmpty, "\(across)")
            rig.check()
        }
    }

    @Test func discardedScrubReturns() throws {
        for id in Self.four {
            for end in [DragEnd.secondFinger, DragEnd.cancel] {
                var rig: Rig = try Rig(id)
                let start: Int = rig.wanted
                let up: Vec2 = Vec2(0, -48)
                let from: Vec2 = try rig.point("echo-0-4", room: up)
                try rig.drag(from, by: up, release: false)
                #expect(rig.wanted == start + 2 && rig.interaction.pending?.steps == 2, "\(id) \(end)")
                let before: Int = rig.feedback.count
                switch end {
                case .cancel: try rig.settle(rig.interaction.cancel())
                default: try rig.touch(.began, from + Vec2(40, 80), id: 2)
                }
                #expect(rig.wanted == start && rig.interaction.pending == nil, "\(id) \(end)")
                if end == .secondFinger {
                    // The first finger goes on: a pinch, never a scrub.
                    try rig.touch(.moved, from + up * 2)
                    try rig.touch(.ended, from + up * 2)
                    try rig.touch(.ended, from + Vec2(40, 80), id: 2)
                }
                #expect(rig.wanted == start && rig.sent.isEmpty && rig.feedback.count == before, "\(id) \(end)")
                // The next touch is a new one.
                try rig.command(.resetView)
                try rig.drag(try rig.point("echo-0-4", room: Vec2(0, -24)), by: Vec2(0, -24))
                #expect(rig.wanted == start + 1, "\(id) \(end)")
                rig.check()
            }
        }
    }

    /// The command of each way in: a key, a press on the strip and an element's action, on tl-041.
    static func give(_ way: String, to rig: inout Rig) throws {
        switch way {
        case "key": try rig.run(.key("right"))
        case "strip": try rig.command(.toggleSlot(1))
        case "access": try rig.access(.increment, 0)
        default: throw FixtureError.unknown(way)
        }
    }

    @Test func commandEndsTheTouch() throws {
        let mixed: [Transcript] = try Self.transcripts("mixed")
        try #require(mixed.count == 1)
        try Self.verify(mixed[0])

        for way in ["key", "strip", "access"] {
            // What the command gives with no finger down.
            var alone: Rig = try Rig("tl-041")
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
                    from = try rig.point("echo-0-4", room: Vec2(0, -72))
                    try rig.drag(from, by: Vec2(0, -72), release: false)
                    #expect(rig.wanted == 11, "\(tag)")
                case "part":
                    from = try rig.point("gate-1")
                    try rig.touch(.began, from, gap: 1)
                default:
                    from = try rig.emptyPoint()
                    try rig.touch(.began, from, gap: 1)
                }
                try Self.give(way, to: &rig)
                #expect(rig.interaction.pending == nil, "\(tag)")
                #expect(rig.selected + [rig.wanted, rig.sent.count] == expected, "\(tag)")
                #expect(rig.play == alone.play, "\(tag)")
                // Lifted at once this would be a tap; moved on it would be a scrub.
                let settled: Int = rig.feedback.count
                if start == "scrub" { try rig.move(from + Vec2(0, -72), by: Vec2(0, -48)) }
                try rig.touch(.ended, start == "scrub" ? from + Vec2(0, -120) : from)
                #expect(rig.selected + [rig.wanted, rig.sent.count] == expected, "\(tag): after the lift")
                #expect(rig.play == alone.play && rig.feedback.count == settled, "\(tag): after the lift")
                // The next touch works again.
                try rig.tap("gate-1")
                #expect(rig.selected == [1, 0], "\(tag): the next tap")
                rig.check()
            }
        }

        // An orbit goes on, and so does a pinch; both move only the camera.
        var rig: Rig = try Rig("tl-041")
        let from: Vec2 = try rig.emptyPoint(room: Vec2(60, 0))
        try rig.drag(from, by: Vec2(24, 0), release: false)
        try rig.command(.nextGate)
        let yaw: Double = rig.interaction.orbit.yaw
        try rig.move(from + Vec2(24, 0), by: Vec2(36, 0))
        #expect(abs(rig.interaction.orbit.yaw - yaw - 36 * Self.perPoint) < 1e-9)
        try rig.touch(.ended, from + Vec2(60, 0))
        #expect(rig.selected == [0, 0] && rig.wanted == 8 && rig.sent.isEmpty)
        try rig.touch(.began, from, gap: 1)
        try rig.touch(.began, from + Vec2(0, 100), id: 2)
        try rig.touch(.moved, from + Vec2(0, 120), id: 2)
        let distance: Double = rig.interaction.orbit.distance
        try rig.command(.nextGate)
        try rig.touch(.moved, from + Vec2(0, 150), id: 2)
        #expect(rig.interaction.orbit.distance < distance, "the pinch goes on")
        try rig.touch(.ended, from + Vec2(0, 150), id: 2)
        try rig.touch(.ended, from)
        #expect(rig.selected == [1, 0] && rig.wanted == 8 && rig.sent.isEmpty)
        rig.check()
    }

    @Test func unknownElementChangesNothing() throws {
        let calls: [(String, ControlAction, Int)] = [
            ("no gate", .activate, 2), ("no gate", .increment, 5), ("no element", .activate, 99),
            ("no element", .resetView, 99), ("container", .activate, Self.container),
            ("container", .increment, Self.container), ("container", .named("Undo"), Self.container),
            ("Time", .named("Open or close slot 0"), Self.timeElement), ("Time", .named("Undo"), Self.timeElement),
            ("gate", .named("Dance"), 0),
        ]
        var rig: Rig = try Rig("tl-041", after: ["toggle g0 1"])
        try rig.select(1)
        let start: Int = rig.wanted
        try rig.show(6)
        let from: Vec2 = try rig.point("echo-0-4", room: Vec2(0, -48))
        try rig.drag(from, by: Vec2(0, -24), release: false)
        try #require(rig.wanted == 7 && rig.interaction.pending != nil, "from tick \(start)")
        for (name, action, id) in calls {
            let play: Play = rig.play
            let orbit: BoundedOrbit = rig.interaction.orbit
            let output: Output = try rig.access(action, id)
            #expect(output.actions.isEmpty && output.feedback.isEmpty && !output.cameraChanged, "\(name) \(action)")
            #expect(rig.selected == [1, 0] && rig.wanted == 7 && rig.play == play, "\(name) \(action)")
            #expect(rig.interaction.pending?.start == 6 && rig.interaction.pending?.steps == 1, "\(name) \(action)")
            #expect(rig.interaction.orbit == orbit, "\(name) \(action)")
        }
        // The scrub goes on and is kept.
        try rig.move(from + Vec2(0, -24), by: Vec2(0, -24))
        #expect(rig.wanted == 8)
        try rig.touch(.ended, from + Vec2(0, -48))
        #expect(rig.wanted == 8 && rig.interaction.pending == nil && rig.sent.isEmpty)
        rig.check()
    }

    @Test func scrubLetGoAtItsStart() throws {
        var rig: Rig = try Rig("tl-041")
        try rig.show(5)
        let from: Vec2 = try rig.point("echo-0-4", room: Vec2(0, -48))
        let before: Int = rig.feedback.count
        try rig.drag(from, by: Vec2(0, -48), release: false)
        #expect(rig.wanted == 7)
        try rig.move(from + Vec2(0, -48), by: Vec2(0, 48))
        #expect(rig.wanted == 5 && rig.interaction.pending != nil, "still scrubbing at 0 steps")
        try rig.touch(.ended, from)
        #expect(rig.wanted == 5 && rig.interaction.pending == nil)
        #expect(rig.feedback.count == before, "nothing announced: \(rig.spoken)")
        try rig.command(.moveTick(1))
        #expect(rig.wanted == 6)
        // A command after a scrub that ended elsewhere does not go back either; that end is read once.
        let start: Int = rig.feedback.count
        try rig.drag(try rig.point("echo-0-4", room: Vec2(0, 48)), by: Vec2(0, 48))
        #expect(rig.wanted == 4 && Self.spoken(rig.heard(from: start)) == [rig.reading], "\(rig.spoken)")
        try rig.command(.nextGate)
        #expect(rig.wanted == 4 && rig.sent.isEmpty)
        rig.check()
    }

    @Test func scrubWorksAfterTheEnd() throws {
        let solved: Rig = try Rig("tl-001", after: try Self.witness("tl-001") + ["commit"])
        let impossible: Rig = try Rig("r03-g20-cx-swap", after: ["commit"])
        #expect(solved.play.outcome == .solved && impossible.play.outcome == .impossible)
        for start in [solved, impossible] {
            var rig: Rig = start
            try rig.show(3)
            let print: String = rig.play.fingerprint
            try rig.drag(try rig.point("echo-0-4", room: Vec2(0, -48)), by: Vec2(0, -48))
            #expect(rig.wanted == 5, "\(rig.level.id)")
            try rig.drag(try rig.point("echo-0-4", room: Vec2(0, 72)), by: Vec2(0, 72))
            #expect(rig.wanted == 2 && rig.sent.isEmpty && rig.play.fingerprint == print, "\(rig.level.id)")
            #expect(rig.spoken.last == rig.reading, "\(rig.level.id)")
            rig.check()
        }
    }

    @Test func pressLengthDecides() throws {
        var rig: Rig = try Rig("tl-001")
        try rig.command(.nextGate)
        let echo: Vec2 = try rig.point("echo-0-2")
        try rig.touch(.began, echo, gap: 1)
        #expect(rig.wanted == 4, "a touch-down never jumps")
        try rig.touch(.ended, echo, gap: 0.29)
        #expect(rig.wanted == 2 && rig.selected == [0, 0], "lifted within 0.3 s")
        // Held longer it does nothing, on every part.
        for name in ["echo-0-6", "gate-0", "traveler", "sentinel-0", "rail", "empty"] {
            let p: Vec2 = try rig.point(name)
            let before: Int = rig.feedback.count
            let orbit: BoundedOrbit = rig.interaction.orbit
            try rig.touch(.began, p, gap: 1)
            try rig.settle(rig.interaction.time(now: rig.clock + 0.4))
            try rig.touch(.ended, p, gap: 0.5)
            #expect(rig.wanted == 2 && rig.selected == [0, 0] && rig.feedback.count == before, "\(name): held")
            #expect(rig.interaction.orbit == orbit, "\(name): held")
        }
        // A drag counts from the shown tick, not from the tick under the finger.
        try rig.drag(try rig.point("echo-0-6", room: Vec2(0, -24)), by: Vec2(0, -24))
        #expect(rig.wanted == 3 && rig.sent.isEmpty)
        rig.check()
    }

    // MARK: - T-024 US3: readings, taps and the camera

    @Test func enteredSlotIsNotTheNextSlot() throws {
        var rig: Rig = try Rig("tl-001", after: try Self.witness("tl-001"))
        try rig.select(0)
        try rig.show(5)
        #expect(rig.play.patterns == (try Self.entry("tl-001").target))
        let words: String = rig.reading.lowercased()
        #expect(words.contains("tick 5, entered gate 0 through slot 1, next slot 2"), "\(words)")
        var next: [Int] = []
        for slot in rig.strip.slots where slot.isNext { next.append(slot.slot) }
        #expect(next == [2])
        // The entry by the Core: with slot 1 closed it never comes. Slot 2 acted on the step 2 to 3, where the traveler
        // waited; opened, it lets the traveler in at tick 3, so it is not the slot of the entry at tick 5.
        for (slot, entry) in [(nil, 5), (1, nil), (2, 3)] as [(Int?, Int?)] {
            var patterns: LabyrinthPatterns = rig.play.patterns
            if let slot {
                patterns = try #require(Run.applied(rig.level, patterns, LabyrinthToggle(gate: 0, slot: slot)))
            }
            let ticks: [LabyrinthTick] = Run.readout(rig.level, patterns).ticks
            let found: Int? = ticks.firstIndex { $0.routeIndex == rig.level.gateIndices[0] }
            #expect(found == entry, "toggled \(String(describing: slot)): \(String(describing: found))")
        }
        rig.check()
    }

    @Test func echoTapKeepsTheGate() throws {
        var rig: Rig = try Rig("tl-001")
        try rig.tap("gate-0")
        #expect(rig.selected == [0, 0] && rig.wanted == 4)
        let row: LabyrinthTick = Run.readout(rig.level, rig.play.patterns).ticks[2]
        let centre: Vec3 = LabyrinthRays.centre(rig.level, row.cells[0], 1.60 + 0.25 * 2)
        let start: Int = rig.feedback.count
        try rig.tap(try #require(rig.view.screen(centre)))
        #expect(rig.wanted == 2 && rig.selected == [0, 0] && rig.sent.isEmpty)
        #expect(Self.spoken(rig.heard(from: start)) == [rig.reading])
        #expect(Self.disagreements(rig.level, rig.play.patterns, Run.readout(rig.level, rig.play.patterns), 2).isEmpty)
        rig.check()
    }

    @Test func drawnTravelerIsRead() throws {
        var rig: Rig = try Rig("tl-026", after: try Self.witness("tl-026"), tier: 0)
        try rig.show(5)
        try rig.select(1)
        let half: LabyrinthPresent = LabyrinthPresent(blend: try #require(TickBlend(from: 5, to: 6, frame: 9,
                                                                                    length: 18)))
        let later: Snapshot = try rig.cache.snapshot(patterns: rig.play.patterns, tick: 6, tier: 0)
        let p: Vec2 = Vec2(236, 456)
        let atRest: Rig = rig
        let start: Int = rig.feedback.count
        for phase in [PointerPhase.began, .ended] {
            rig.upper = later
            rig.present = half
            try rig.touch(phase, p, gap: phase == .began ? 1 : 0.05)
        }
        let heard: String = Self.joined(rig.heard(from: start))
        #expect(heard.contains(Map.bodyValue(0, tick: 5, level: rig.level, patterns: rig.play.patterns)), "\(heard)")
        #expect(rig.selected == [1, 0] && rig.wanted == 5 && rig.sent.isEmpty)
        rig.check()
        // The picture at rest gives gate 0 at the same point.
        var resting: Rig = atRest
        try resting.tap(p)
        #expect(resting.selected.first == 0 && resting.wanted == 5)
        resting.check()
    }

    @Test func latticeTapsSendNothing() throws {
        var taps: Int = 0
        for id in ["tl-001", "tl-026", "tl-081"] {
            var rig: Rig = try Rig(id, tier: 0)
            try rig.command(.previousGate)
            let first: [Int] = rig.selected
            let rays: LabyrinthRays = try rig.rays()
            let view: LabyrinthView = rig.view
            let outlines: [LabyrinthPart: LabyrinthOutline] = rays.outlines(view)
            for p in try rays.lattice(view) {
                taps += 1
                var own: Rig = rig
                let start: Int = own.feedback.count
                try own.tap(p)
                #expect(own.sent.isEmpty && own.play == rig.play, "\(id) \(p)")
                var selected: [Int] = first
                var tick: Int = rig.wanted
                let part: LabyrinthPart? = rays.answer(p, view, outlines)
                switch part?.control {
                case .gate(let k)?: selected = [k, k == first[0] ? first[1] : 0]
                case .slot(gate: let k, slot: let s)?: selected = [k, s]
                case .echo(body: _, tick: let t)?: tick = t
                case .rail?, .traveler?, .sentinel?: break
                case nil: selected = []
                }
                #expect(own.selected == selected && own.wanted == tick, "\(id) \(p): \(String(describing: part))")
                #expect(own.heard(from: start).isEmpty == (part == nil), "\(id) \(p): every part is read")
                own.check()
            }
        }
        #expect(taps == 192)
    }

    @Test func tapsSelectAndRead() throws {
        var kinds: [String: Int] = [:]
        for id in ["tl-001", "tl-041", "tl-061"] {
            var rig: Rig = try Rig(id)
            let level: Level = rig.level
            var names: [String] = []
            for k in 0..<level.gateCount {
                names += ["slot-\(k)-1", "hub-\(k)", "slot-\(k)-2", "frame-\(k)", "pane-\(k)"]
            }
            names += ["traveler", "echo-0-2", "echo-1-3", "rail", "sentinel-0", "echo-0-5", "traveler"]
            for name in names {
                guard let p = try rig.visiblePoint(name) else { continue }
                let part: LabyrinthPart = try #require(Self.parts(name).first)
                let selected: [Int] = rig.selected
                let tick: Int = rig.wanted
                let start: Int = rig.feedback.count
                try rig.tap(p)
                let heard: String = Self.joined(rig.heard(from: start))
                kinds[String(name.prefix(while: { $0 != "-" })), default: 0] += 1
                switch part {
                case .slot(let k, let s): #expect(rig.selected == [k, s] && rig.wanted == tick, "\(id) \(name)")
                case .hub(let k), .frame(let k), .pane(let k):
                    let slot: Int = selected.first == k ? selected[1] : 0
                    #expect(rig.selected == [k, slot] && rig.wanted == tick, "\(id) \(name)")
                case .echo(_, let t): #expect(rig.selected == selected && rig.wanted == t, "\(id) \(name)")
                case .rail, .traveler, .sentinel:
                    #expect(rig.selected == selected && rig.wanted == tick, "\(id) \(name)")
                }
                let reading: String
                switch part {
                case .slot(let k, _), .hub(let k), .frame(let k), .pane(let k):
                    #expect(heard.contains("Gate \(k)"), "\(id) \(name): \(heard)")
                    reading = Map.gateValue(k, level: level, patterns: rig.play.patterns)
                case .echo, .rail: reading = rig.reading
                case .traveler: reading = Map.bodyValue(0, tick: tick, level: level, patterns: rig.play.patterns)
                case .sentinel(let j):
                    reading = Map.bodyValue(1 + j, tick: tick, level: level, patterns: rig.play.patterns)
                }
                #expect(!reading.isEmpty && heard.contains(reading), "\(id) \(name): \(heard)")
            }
            // The tag above a sentinel is the sentinel.
            let tag: LabyrinthPiece = try #require(try rig.rays().pieces[.sentinel(0)])
            let top: Vec3 = Vec3((tag.low.x + tag.high.x) / 2, tag.high.y - 0.04, (tag.low.z + tag.high.z) / 2)
            if let p = rig.view.screen(top), try rig.rays().surface(p, rig.view) == .sentinel(0) {
                kinds["tag", default: 0] += 1
                let start: Int = rig.feedback.count
                try rig.tap(p)
                let reading: String = Map.bodyValue(1, tick: rig.wanted, level: level, patterns: rig.play.patterns)
                #expect(Self.joined(rig.heard(from: start)).contains(reading), "\(id): the tag")
            }
            #expect(rig.sent.isEmpty)
            rig.check()
        }
        #expect(Set(kinds.keys) == ["slot", "hub", "frame", "pane", "traveler", "echo", "rail", "sentinel", "tag"],
                "\(kinds)")
    }

    /// The disagreements of `timeValue` and `bodyValue` at one tick with the Core's `describe` and `readout`.
    static func disagreements(_ level: Level, _ patterns: LabyrinthPatterns, _ readout: LabyrinthReadout,
                              _ tick: Int) -> [String] {
        let words: String = Map.timeValue(tick, level: level, patterns: patterns)
        let shown: LabyrinthTick = readout.ticks[tick]
        var out: [String] = []
        func demand(_ isRight: Bool, _ what: String) { if !isRight { out.append("\(what): \(words)") } }
        demand(words.hasPrefix("tick \(tick),") || words.hasPrefix("tick \(tick);"), "the tick")
        // The step into the tick and the slot that acts next.
        var entered: Int?
        if tick > 0, shown.routeIndex != readout.ticks[tick - 1].routeIndex {
            entered = level.gateIndices.firstIndex(of: shown.routeIndex)
        }
        if let k = entered {
            demand(words.contains("entered gate \(k) through slot \((tick - 1) % level.loop)"), "the entry")
        } else { demand(!words.contains("entered"), "no entry") }
        if tick < level.horizon { demand(words.contains("next slot \(tick % level.loop)"), "the next slot") } else {
            demand(!words.contains("next"), "no next slot")
        }
        // Every body on the cell that the Core's sentence names.
        let truth: [String] = Run.describe(level, patterns, tick: tick).components(separatedBy: "; ")
        for body in 0...level.sentinelCount {
            let own: String = Map.bodyValue(body, tick: tick, level: level, patterns: patterns)
            guard let from = truth[body].range(of: "cell "), let to = truth[body].range(of: ")") else {
                return ["describe: \(truth[body])"]
            }
            demand(own.contains(String(truth[body][from.lowerBound..<to.upperBound])), "body \(body), \(own)")
            demand(own.lowercased().contains(body == 0 ? "traveler" : "sentinel \(body - 1)"), "body \(body), \(own)")
            demand(words.contains(own), "body \(body) in the reading of the tick")
        }
        let traveler: String = Map.bodyValue(0, tick: tick, level: level, patterns: patterns)
        for k in 0..<level.gateCount {
            demand(traveler.contains("at gate \(k)") == (level.gateIndices[k] == shown.routeIndex), "at gate \(k)")
        }
        demand(traveler.contains("waited") == shown.waited, "waited")
        demand(!words.contains("blocked") || shown.waited, "blocked")
        demand(traveler.contains("on the exit") == (shown.routeIndex == level.route.count - 1), "the exit")
        // Contact and verdict.
        if let contact = shown.contact {
            demand(words.contains("traveler and sentinel \(contact.second - 1)"), "the contact")
            demand(words.contains("swap") == contact.swapped && words.contains("share") != contact.swapped, "its kind")
        } else {
            demand(words.contains("no contact") && !words.contains("swap") && !words.contains("share"), "no contact")
        }
        var decided: Int?
        switch readout.judgement {
        case .escaped(let arrival): decided = arrival + level.hold
        case .caught(let at, _): decided = at
        case .stranded, .impossible: break
        }
        if tick != decided { demand(words.contains("decided") == (tick > decided ?? Int.max), "the verdict") }
        // Numbers, not the ids of the Core, and nothing told by colour.
        var tokens: Set<String> = []
        for token in words.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }) {
            tokens.insert(String(token))
        }
        for id in ["g0", "g1", "g2", "g3", "s0", "s1", "s2", "red", "blue", "green", "gold", "amber", "colour",
                   "color", "bright", "dark"] where tokens.contains(id) { out.append("\(id): \(words)") }
        return out
    }

    /// The disagreements of `gateValue` with the level and the schedule.
    static func disagreements(_ level: Level, _ patterns: LabyrinthPatterns, gate k: Int) -> [String] {
        let words: String = Map.gateValue(k, level: level, patterns: patterns)
        var out: [String] = []
        if words.contains("locked") != level.locked.contains(k) { out.append("locked: \(words)") }
        let cell: Int = level.route[level.gateIndices[k]]
        if !words.contains("cell \(cell) (") { out.append("cell \(cell): \(words)") }
        var open: [String] = []
        for s in 0..<level.loop where isOpen(patterns, k, s) { open.append(String(s)) }
        let slots: String = open.isEmpty ? "open in no slot" : "slots " + open.joined(separator: ", ")
        if !words.hasSuffix(slots) { out.append("\(slots): \(words)") }
        if words.contains("g\(k)") { out.append("an id: \(words)") }
        return out
    }

    @Test func readingsAgreeWithDescribe() throws {
        var bad: [String] = []
        var ticks: Int = 0
        var waits: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            for patterns in [level.startPatterns, entry.target] {
                let readout: LabyrinthReadout = Run.readout(level, patterns)
                for tick in 0...level.horizon {
                    ticks += 1
                    waits += readout.ticks[tick].waited ? 1 : 0
                    for line in Self.disagreements(level, patterns, readout, tick) {
                        bad.append("\(level.id) tick \(tick), \(line)")
                    }
                }
                for k in 0..<level.gateCount {
                    #expect(Map.gateLabel(k) == "Gate \(k)")
                    for line in Self.disagreements(level, patterns, gate: k) { bad.append("\(level.id) \(line)") }
                }
            }
        }
        #expect(bad.isEmpty, "\(bad.count): \(bad.prefix(5))")
        #expect(ticks == 2_930 && waits > 100, "\(ticks) ticks, \(waits) waits")
        // Outside the run there is nothing to read.
        let level: Level = try Self.level("tl-001")
        let start: LabyrinthPatterns = level.startPatterns
        #expect(Map.timeValue(-1, level: level, patterns: start).isEmpty)
        #expect(Map.timeValue(7, level: level, patterns: start).isEmpty)
        #expect(Map.bodyValue(2, tick: 0, level: level, patterns: start).isEmpty)
        #expect(Map.gateValue(1, level: level, patterns: start).isEmpty)
    }

    @Test func lateAndDecidedReadings() throws {
        let after: Level = try LabyrinthSceneFixtures.cxAfter()
        let solution: LabyrinthPatterns = LabyrinthSceneFixtures.cxAfterSolution
        let readout: LabyrinthReadout = Run.readout(after, solution)
        // Arrival 7 and a hold of 2: decided at tick 9; the sentinel comes onto the exit at tick 10.
        try #require(readout.judgement == .escaped(tick: 7) && after.hold == 2 && after.horizon == 10)
        try #require(readout.ticks[10].contact != nil)
        let last: String = Map.timeValue(10, level: after, patterns: solution)
        #expect(last.contains("decided") && last.contains("traveler and sentinel 0"), "\(last)")
        #expect(last.contains("escaped"), "\(last)")
        for tick in 0...8 {
            let words: String = Map.timeValue(tick, level: after, patterns: solution)
            #expect(!words.contains("decided") && !words.contains("escaped"), "\(words)")
        }
        for tick in 0...10 {
            #expect(Self.disagreements(after, solution, readout, tick).isEmpty, "tick \(tick)")
        }
        var rig: Rig = try Rig("r03-g20-cx-after", after: ["toggle g0 2"])
        try rig.command(.lastTick)
        #expect(rig.spoken.last == last)
        // The contact after the hold does not count: the check still solves it.
        try rig.command(.check)
        #expect(rig.play.outcome == .solved && rig.wanted == 10)
        rig.check()
        // An arrival too late for the hold is no escape.
        let late: Level = try Self.lateLevel()
        let words: String = Map.timeValue(5, level: late, patterns: try Self.entry("tl-001").target)
        #expect(words.contains("on the exit") && !words.contains("escaped"), "\(words)")
    }

    @Test func emptyTapClears() throws {
        var rig: Rig = try Rig("tl-041")
        let authored: BoundedOrbit = rig.interaction.orbit
        try rig.tap("slot-0-1")
        #expect(rig.selected == [0, 1] && rig.strip.slots.count == 3)
        try rig.tap("empty")
        #expect(rig.selected.isEmpty && rig.wanted == 8)
        #expect(rig.strip.title == nil && rig.strip.slots.isEmpty)
        #expect(rig.strip.hasEarlier && rig.strip.hasLater, "the tick buttons stay")
        try rig.select(1)
        try rig.drag(try rig.emptyPoint(), by: Vec2(70, -40))
        #expect(rig.interaction.orbit.isMoved && rig.selected == [1, 0])
        let moved: BoundedOrbit = rig.interaction.orbit
        let p: Vec2 = try rig.emptyPoint()
        try rig.tap(p)
        #expect(rig.selected.isEmpty && rig.interaction.orbit == moved, "the first tap clears")
        try rig.touch(.began, p, gap: 0.1)
        let output: Output = try rig.touch(.ended, p, gap: 0.05)
        #expect(output.cameraChanged && rig.interaction.orbit == authored, "the second resets the view")
        // Two slow taps reset nothing.
        try rig.drag(try rig.emptyPoint(), by: Vec2(70, -40))
        let again: Vec2 = try rig.emptyPoint()
        try rig.tap(again)
        try rig.tap(again, gap: 0.6)
        #expect(rig.interaction.orbit == moved)
        #expect(rig.sent.isEmpty && rig.wanted == 8)
        rig.check()
    }

    @Test func cameraStaysWithinLimits() throws {
        for viewport in [Self.phone, Self.wide] {
            var rig: Rig = try Rig("tl-041", viewport: viewport)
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
                #expect(rig.selected == [1, 0] && rig.wanted == 8 && rig.play.fingerprint == print)
            }
            let hand: Vec2 = try rig.emptyPoint()
            // One finger: every event moves by its own points, held at the limits.
            let moves: [Vec2] = [Vec2(50, 0), Vec2(0, 40), Vec2(900, 0), Vec2(-1_500, 0), Vec2(0, 700), Vec2(0, -900)]
            for delta in moves {
                try rig.command(.resetView)
                var yaw: Double = 0.6
                var pitch: Double = 0.35
                try rig.touch(.began, hand, gap: 1)
                var last: Vec2 = Vec2(0, 0)
                for i in 1...20 {
                    let total: Vec2 = delta * (Double(i) / 20)
                    try rig.touch(.moved, hand + total)
                    if total.length > 10 {
                        yaw = min(max(yaw + (total.x - last.x) * Self.perPoint, 0.6 - Double.pi), 0.6 + Double.pi)
                        pitch = min(max(pitch - (total.y - last.y) * Self.perPoint, -1.2), 1.2)
                        last = total
                    }
                    #expect(abs(rig.interaction.orbit.yaw - yaw) < 1e-9, "\(viewport) \(delta) event \(i)")
                    #expect(abs(rig.interaction.orbit.pitch - pitch) < 1e-9, "\(viewport) \(delta) event \(i)")
                    checkOrbit(rig)
                }
                try rig.touch(.ended, hand + delta)
            }
            // Two fingers: the distance is the first one divided by the scale.
            for factor in [8.0, 0.1] {
                try rig.command(.resetView)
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
            try Self.resizeWaits(rig, authored)
        }
        // An edit moves the bounds of the picture, never the camera.
        var rig: Rig = try Rig("tl-001")
        let orbit: BoundedOrbit = rig.interaction.orbit
        let centre: Vec3 = rig.snapshot.boundsCentre
        try rig.select(0)
        try rig.command(.toggleSlot(2))
        try rig.command(.toggleSlot(1))
        try rig.tap("echo-0-2")
        #expect(rig.interaction.orbit == orbit, "bounds \(centre) to \(rig.snapshot.boundsCentre)")
        rig.check()
    }

    /// A new window size with a finger down waits for the next touch-down.
    static func resizeWaits(_ start: Rig, _ authored: BoundedOrbit) throws {
        var rig: Rig = start
        let other: Vec2 = Vec2(rig.viewport.y, rig.viewport.x)
        let fresh: BoundedOrbit = try Rig("tl-041", viewport: other).interaction.orbit
        #expect(fresh != authored)
        try rig.touch(.began, try rig.emptyPoint(), gap: 1)
        let down: Vec2 = Vec2(20, 20)
        rig.viewport = other
        try rig.touch(.moved, down)
        #expect(rig.interaction.orbit.limits == authored.limits, "not while a finger is down")
        try rig.touch(.ended, down)
        try rig.command(.resetView)
        #expect(rig.interaction.orbit.limits == authored.limits)
        try rig.touch(.began, Vec2(20, 20), gap: 1)
        #expect(rig.interaction.orbit == fresh, "at the next touch-down")
        try rig.settle(rig.interaction.cancel())
        #expect(rig.sent.isEmpty)
        rig.check()
    }

    @Test func dragsElsewhereOrbit() throws {
        for id in ["tl-001", "tl-041", "tl-081"] {
            let start: Rig = try Rig(id)
            var from: Set<String> = []
            for name in ["empty", "frame-0", "slot-0-0", "slot-0-1", "hub-0", "pane-0", "traveler", "sentinel-0"] {
                var rig: Rig = start
                let found: Vec2? = name == "empty" ? try rig.emptyPoint() : try rig.visiblePoint(name)
                guard let p = found else { continue }
                from.insert(name)
                try rig.drag(p, by: Vec2(30, -24))
                #expect(abs(rig.interaction.orbit.yaw - 0.6 - 30 * Self.perPoint) < 1e-9, "\(id) from \(name)")
                #expect(abs(rig.interaction.orbit.pitch - 0.35 - 24 * Self.perPoint) < 1e-9, "\(id) from \(name)")
                #expect(rig.wanted == start.wanted && rig.selected.isEmpty, "\(id) from \(name)")
                #expect(rig.play == start.play && rig.sent.isEmpty && rig.feedback.isEmpty, "\(id) from \(name)")
                rig.check()
            }
            #expect(from.isSuperset(of: ["empty", "frame-0", "traveler", "sentinel-0"]), "\(id): \(from)")
        }
    }

    @Test func anotherLevelClears() throws {
        for id in ["tl-001", "tl-041"] {
            // Every new controller starts afresh, at the focus tick of its own play.
            let rig: Rig = try Rig(id, after: try Self.witness(id))
            #expect(rig.selected.isEmpty && rig.interaction.pending == nil, "\(id)")
            #expect(rig.wanted == (id == "tl-001" ? 5 : 11), "\(id): the target's focus tick")
        }
        let other: Rig = try Rig("tl-001")
        for foreign in ["snapshot", "play", "both"] {
            var rig: Rig = try Rig("tl-041")
            try rig.select(1)
            let from: Vec2 = try rig.point("echo-0-4", room: Vec2(0, -48))
            try rig.drag(from, by: Vec2(0, -48), release: false)
            #expect(rig.wanted == 10 && rig.interaction.pending != nil, "\(foreign)")
            let scene: LabyrinthDrawnScene = foreign == "play" ? rig.scene : other.scene
            let state: LabyrinthInputState = foreign == "snapshot" ? rig.state : other.state
            func give(_ phase: PointerPhase, _ p: Vec2, _ time: Double) -> Output {
                rig.interaction.handle(PointerEvent(id: 1, phase: phase, location: p, timestamp: time),
                                       viewport: rig.viewport, snapshot: scene, state: state, tick: 1)
            }
            let moved: Output = give(.moved, from + Vec2(0, -72), rig.clock + 0.02)
            #expect(moved.actions.isEmpty && moved.selection == nil, "\(foreign)")
            #expect(moved.pending == nil && moved.wantedTick == 8, "\(foreign): the scrub's start")
            let lifted: Output = give(.ended, from + Vec2(0, -72), rig.clock + 0.04)
            #expect(lifted.actions.isEmpty && lifted.wantedTick == 8, "\(foreign)")
            // Every part only blocks: a tap selects nothing and a drag never scrubs.
            for (index, name) in ["gate-0", "slot-0-1", "echo-0-4", "rail", "traveler"].enumerated() {
                var own: Rig = foreign == "play" ? try Rig("tl-041") : other
                guard let p = try own.visiblePoint(name) else { continue }
                let time: Double = 20 + 4 * Double(index)
                let away: Vec2 = p + Vec2(0, -48)
                var outputs: [Output] = [give(.began, p, time), give(.ended, p, time + 0.05)]
                outputs.append(give(.began, p, time + 2))
                outputs.append(give(.moved, away, time + 2.02))
                outputs.append(give(.ended, away, time + 2.04))
                for output in outputs {
                    #expect(output.actions.isEmpty && output.selection == nil, "\(foreign) \(name)")
                    #expect(output.pending == nil && output.wantedTick == 8, "\(foreign) \(name)")
                    #expect(output.feedback.isEmpty, "\(foreign) \(name)")
                }
                _ = rig.interaction.command(.resetView, state: rig.state, tick: 1)
            }
        }
    }

    // MARK: - T-027 US4: keys and elements

    @Test func keyAndAccessibilityMatchTouch() throws {
        var touch: [String: Played] = [:]
        for spec in try Self.transcripts("touch") { touch[spec.id] = try Self.once(spec) }
        try #require(touch.count == 20)
        for method in ["key", "access"] {
            var right: Int = 0
            for spec in try Self.transcripts(method) {
                let own: Played = try Self.verify(spec)
                let same: Played = try #require(touch[spec.id], "\(spec.id)")
                #expect(own.actions == same.actions, "\(spec.id) \(method)")
                #expect(own.play.edits == same.play.edits, "\(spec.id) \(method)")
                #expect(own.play.fingerprint == same.play.fingerprint, "\(spec.id) \(method)")
                #expect(own.ticks.last == same.ticks.last, "\(spec.id) \(method)")
                right += own.actions == same.actions ? 1 : 0
            }
            #expect(right == 20, "\(method)")
        }
    }

    @Test func keyTable() throws {
        let rows: [(String, LabyrinthKeyCommand)] = [
            ("tab", .nextGate), ("shift-tab", .previousGate), ("up", .moveSlot(1)), ("down", .moveSlot(-1)),
            ("return", .toggleChosen), ("right", .moveTick(1)), ("left", .moveTick(-1)), ("shift-right", .lastTick),
            ("shift-left", .firstTick), ("escape", .clearSelection), ("undo", .undo), ("redo", .redo),
            ("restart", .restart), ("space", .check), ("0", .resetView),
        ]
        for (name, command) in rows {
            let key: Key = try #require(Self.keys[name])
            let found: LabyrinthKeyCommand? = SceneKeyBinding<LabyrinthKeyCommand>.command(
                in: Map.bindings, input: key.input, modifiers: key.modifiers)
            #expect(found == command, "\(name)")
        }
        #expect(Map.bindings.count == rows.count, "no other row")
        #expect(Map.history == SceneHistoryCommandMap<LabyrinthKeyCommand>(undo: .undo, redo: .redo, restart: .restart,
                                                                           check: .check, resetView: .resetView))
        // Each history key sends one action at the caller's tick, whatever tick is shown.
        for (name, action) in [("undo", Action.undo(tick: 41)), ("redo", .redo(tick: 41)),
                               ("restart", .restart(tick: 41)), ("space", .commit(tick: 41))] {
            var rig: Rig = try Rig("tl-041")
            rig.tick = 41
            try rig.run(.key(name))
            #expect(rig.sent == [action], "\(name)")
            rig.check()
        }
        var rig: Rig = try Rig("tl-041")
        for (name, tick) in [("left", 7), ("shift-left", 0), ("left", 0), ("shift-left", 0), ("right", 1),
                             ("shift-right", 12), ("right", 12), ("shift-right", 12)] {
            let before: Int = rig.feedback.count
            try rig.run(.key(name))
            #expect(rig.wanted == tick, "\(name)")
            #expect(Self.spoken(rig.heard(from: before)) == [rig.reading], "\(name): read again when nothing changes")
        }
        try rig.run(.key("tab"))
        #expect(rig.selected == [0, 0])
        try rig.run(.key("escape"))
        #expect(rig.selected.isEmpty && rig.sent.isEmpty)
        rig.check()
    }

    @Test func gateCycleWraps() throws {
        for id in ["tl-001", "tl-021", "tl-061", "tl-081"] {
            let count: Int = try Self.level(id).gateCount
            var tapped: [[String]] = []
            for k in 0..<count {
                var rig: Rig = try Rig(id)
                try rig.tap("gate-\(k)")
                #expect(rig.selected == [k, 0] && rig.spoken.count == 1, "\(id) gate \(k): \(rig.spoken)")
                tapped.append(rig.spoken)
            }
            for (command, first, step) in [(LabyrinthKeyCommand.nextGate, 0, 1),
                                           (.previousGate, count - 1, count - 1)] {
                var rig: Rig = try Rig(id)
                var k: Int = first
                for _ in 0...count {
                    let output: Output = try rig.command(command)
                    #expect(rig.selected == [k, 0], "\(id) \(command)")
                    #expect(Self.spoken(output.feedback) == tapped[k], "\(id) \(command): as a tap reads it")
                    k = (k + step) % count
                }
                #expect(rig.sent.isEmpty)
                rig.check()
            }
        }
    }

    @Test func slotMovesAreFree() throws {
        for (id, k) in [("tl-021", 1), ("tl-081", 1), ("tl-098", 0)] {
            var rig: Rig = try Rig(id)
            try rig.select(k)
            let loop: Int = rig.level.loop
            let start: Play = rig.play
            var slot: Int = 0
            var moves: [Int] = Array(repeating: 1, count: loop + 2)
            moves += Array(repeating: -1, count: loop + 3)
            for step in moves {
                let output: Output = try rig.command(.moveSlot(step))
                slot = (slot + step + loop) % loop
                #expect(rig.selected == [k, slot], "\(id) \(slot)")
                let text: String = "Slot \(slot) " + (rig.level.gatePatterns[k][slot] == 1 ? "open" : "closed")
                #expect(Self.joined(output.feedback).contains(text), "\(id): \(Self.joined(output.feedback))")
            }
            #expect(slot == loop - 1 && rig.sent.isEmpty && rig.play == start, "\(id)")
            guard !rig.level.locked.contains(k) else { continue }
            let toggled: Output = try rig.command(.toggleChosen)
            #expect(toggled.actions == [.toggle(gate: "g\(k)", slot: slot, tick: 1)] && rig.play.edits == 1, "\(id)")
            #expect(rig.selected == [k, slot], "\(id)")
            rig.check()
        }
    }

    @Test func nothingSelectedAnnounces() throws {
        #expect(Map.selectGateFirst == Self.selectFirst)
        for command in [LabyrinthKeyCommand.moveSlot(1), .moveSlot(-1), .toggleChosen, .toggleSlot(0)] {
            var rig: Rig = try Rig("tl-041")
            let output: Output = try rig.command(command)
            #expect(output.actions.isEmpty && output.selection == nil, "\(command)")
            #expect(output.feedback == [.announce(Self.selectFirst)], "\(command)")
            rig.check()
        }
    }

    @Test func everySlotByStripAndKey() throws {
        var reached: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            var rig: Rig = try Rig(play: Play(level: level))
            for k in 0..<level.gateCount {
                try rig.run(.key("tab"))
                let fresh: TimeLockLabyrinthInteraction = try Rig.controller(rig, gate: k)
                var slots: Set<Int> = []
                for _ in 0..<level.loop {
                    try rig.run(.key("down"))
                    let chosen: LabyrinthSelection = try #require(rig.interaction.selection)
                    slots.insert(chosen.slot)
                    // Return on the chosen slot, and its button on the strip from slot 0.
                    var byKey: TimeLockLabyrinthInteraction = rig.interaction
                    let keyed: Output = byKey.command(.toggleChosen, state: rig.state, tick: 1)
                    var byStrip: TimeLockLabyrinthInteraction = fresh
                    let pressed: Output = byStrip.command(.toggleSlot(chosen.slot), state: rig.state, tick: 1)
                    let isLocked: Bool = level.locked.contains(k)
                    let expected: [Action] = isLocked ? [] : [.toggle(gate: "g\(k)", slot: chosen.slot, tick: 1)]
                    #expect(keyed.actions == expected && pressed.actions == expected, "\(level.id) \(chosen)")
                    #expect(chosen.gate == k && keyed.selection == chosen, "\(level.id) \(chosen)")
                    #expect(isLocked || pressed.selection == chosen, "\(level.id) \(chosen)")
                }
                #expect(slots == Set(0..<level.loop), "\(level.id) gate \(k)")
                reached += slots.count
            }
            #expect(rig.sent.isEmpty)
            rig.check()
        }
        #expect(reached == 760)
    }

    @Test func accessibilityControls() throws {
        var levels: [Level] = [try LabyrinthSceneFixtures.wide()]
        for entry in try Self.entries.get() { levels.append(entry.level) }
        var most: Int = 0
        for level in levels {
            let play: Play = Play(level: level)
            let last: Int = level.gateCount - 1
            for selection in [nil, LabyrinthSelection(gate: last, slot: level.loop - 1)] {
                let controls: [ObjectControl] = Map.controls(level: level, play: play, selection: selection,
                                                             wantedTick: 1)
                #expect(controls.map(\.id) == Array(0...last) + [Self.timeElement], "\(level.id)")
                #expect(controls.count <= (level.id.hasPrefix("tl-") ? 5 : 7), "\(level.id)")
                most = max(most, controls.count)
                guard controls.count == last + 2 else { continue }
                for k in 0...last {
                    let slot: Int = selection?.gate == k ? level.loop - 1 : 0
                    let own: ObjectControl = controls[k]
                    #expect(own.label == "Gate \(k)" && own.kind == .adjustable, "\(level.id) \(k)")
                    let reading: String = Map.gateValue(k, level: level, patterns: play.patterns)
                    #expect(own.value.contains(reading), "\(level.id) \(k): \(own.value)")
                    let state: String = "slot \(slot) " + (level.gatePatterns[k][slot] == 1 ? "open" : "closed")
                    #expect(own.value.lowercased().contains(state), "\(level.id) \(k): \(own.value)")
                    #expect(own.actions == ["Open or close slot \(slot)", "Undo", "Redo", "Restart", "Check"],
                            "\(level.id) \(k)")
                }
                let time: ObjectControl = controls[last + 1]
                #expect(time.label == "Time" && time.kind == .adjustable && time.actions.isEmpty, "\(level.id)")
                #expect(time.value == Map.timeValue(1, level: level, patterns: play.patterns), "\(level.id)")
                for control in controls {
                    let names: [String] = [control.label] + control.actions
                    #expect(!names.contains(SceneHistoryCommand.resetViewTitle), "\(level.id)")
                }
            }
        }
        #expect(most == 7)
    }

    @Test func accessibilityActionsFollowTheTable() throws {
        var tapped: Rig = try Rig("tl-041")
        try tapped.tap("gate-1")
        var rig: Rig = try Rig("tl-041")
        let start: Play = rig.play
        let activated: Output = try rig.access(.activate, 1)
        #expect(rig.selected == [1, 0] && activated.actions.isEmpty)
        #expect(Self.spoken(activated.feedback) == tapped.spoken, "activate reads as a tap does")
        try rig.access(.increment, 1)
        #expect(rig.selected == [1, 1])
        try rig.access(.activate, 1)
        #expect(rig.selected == [1, 1], "the chosen slot is kept, as by a tap")
        // A gate that is not selected is selected at slot 0 first and moves on from there.
        let moved: Output = try rig.access(.increment, 0)
        #expect(rig.selected == [0, 1] && Self.joined(moved.feedback).contains("Slot 1 open"), "\(moved.feedback)")
        try rig.access(.decrement, 1)
        #expect(rig.selected == [1, 2], "0 - 1 wraps to the last slot")
        #expect(rig.sent.isEmpty && rig.play == start)
        // The named action selects its gate and sends one toggle; the history names are the commands.
        let toggled: Output = try rig.access(.named("Open or close slot 0"), 0)
        #expect(toggled.actions == [.toggle(gate: "g0", slot: 0, tick: 1)] && rig.selected == [0, 0])
        for (name, action) in [("Undo", Action.undo(tick: 2)), ("Redo", .redo(tick: 3)), ("Restart", .restart(tick: 4)),
                               ("Check", .commit(tick: 5))] {
            let output: Output = try rig.access(.named(name), 1)
            #expect(output.actions == [action] && rig.selected == [0, 0], "\(name)")
        }
        #expect(rig.refusals.isEmpty && rig.play.outcome != .open)
        // Time.
        var time: Rig = try Rig("tl-041")
        let again: Output = try time.access(.activate, Self.timeElement)
        #expect(time.wanted == 8 && Self.spoken(again.feedback) == [time.reading] && again.actions.isEmpty)
        for (action, tick) in [(ControlAction.decrement, 7), (.increment, 8), (.increment, 9)] {
            let output: Output = try time.access(action, Self.timeElement)
            #expect(time.wanted == tick && Self.spoken(output.feedback) == [time.reading], "\(action)")
        }
        try time.command(.lastTick)
        try time.access(.increment, Self.timeElement)
        #expect(time.wanted == 12 && time.selected.isEmpty && time.sent.isEmpty)
        time.check()
        rig.check()
        // On a locked gate the action answers and sends nothing. Focus alone has no call: reading the controls selects
        // nothing.
        var locked: Rig = try Rig("tl-021")
        _ = Map.controls(level: locked.level, play: locked.play, selection: nil, wantedTick: 0)
        #expect(locked.selected.isEmpty)
        let refused: Output = try locked.access(.named("Open or close slot 0"), 1)
        #expect(refused.actions.isEmpty && locked.selected == [1, 0])
        #expect(Self.spoken(refused.feedback).contains("Gate 1 is locked"), "\(refused.feedback)")
        locked.check()
    }

    @Test func resetViewIsTheContainersAction() throws {
        var moved: Rig = try Rig("tl-041")
        let authored: BoundedOrbit = moved.interaction.orbit
        try moved.select(1)
        try moved.drag(try moved.emptyPoint(), by: Vec2(70, -40))
        #expect(moved.interaction.orbit != authored)
        var plain: Rig = moved
        let expected: Output = try plain.command(.resetView)
        #expect(expected.cameraChanged && expected.actions.isEmpty && plain.interaction.orbit == authored)
        for id in [Self.container, 0, 1, Self.timeElement] {
            var rig: Rig = moved
            #expect(try rig.access(.resetView, id) == expected, "id \(id)")
            #expect(rig.interaction.orbit == authored && rig.selected == [1, 0] && rig.wanted == 8, "id \(id)")
            rig.check()
        }
    }

    @Test func outputsCarryTheNewSelection() throws {
        // Command, selection and tick that the output itself must hold, one after the other on tl-041.
        let rows: [(LabyrinthKeyCommand, [Int], Int)] = [
            (.nextGate, [0, 0], 8), (.moveSlot(1), [0, 1], 8), (.moveTick(1), [0, 1], 9), (.nextGate, [1, 0], 9),
            (.moveSlot(-1), [1, 2], 9), (.toggleSlot(0), [1, 0], 9), (.toggleChosen, [1, 0], 9),
            (.firstTick, [1, 0], 0), (.lastTick, [1, 0], 12), (.moveTick(-1), [1, 0], 11), (.previousGate, [0, 0], 11),
            (.undo, [0, 0], 11), (.clearSelection, [], 11), (.previousGate, [1, 0], 11),
        ]
        var rig: Rig = try Rig("tl-041")
        for (index, row) in rows.enumerated() {
            // A scrub before every command: the output must not hold it any more.
            try rig.drag(try rig.point("echo-0-4", room: Vec2(0, 24)), by: Vec2(0, 24), release: false)
            try #require(rig.interaction.pending != nil)
            let output: Output = rig.interaction.command(row.0, state: rig.state, tick: rig.tick)
            let selection: [Int] = output.selection.map { [$0.gate, $0.slot] } ?? []
            #expect(selection == row.1 && output.wantedTick == row.2, "\(index) \(row.0): \(selection)")
            #expect(output.pending == nil, "\(index) \(row.0)")
            try rig.settle(output)
            try rig.settle(rig.interaction.cancel())
            #expect(rig.selected == row.1 && rig.wanted == row.2, "\(index) \(row.0)")
        }
        // The same for the elements' actions.
        for (action, id, selected, tick) in [(ControlAction.activate, 0, [0, 0], 11), (.increment, 1, [1, 1], 11),
                                             (.decrement, Self.timeElement, [1, 1], 10),
                                             (.named("Open or close slot 2"), 0, [0, 2], 10)] {
            let output: Output = rig.interaction.accessibility(action, control: id, state: rig.state, tick: rig.tick)
            let selection: [Int] = output.selection.map { [$0.gate, $0.slot] } ?? []
            #expect(selection == selected && output.wantedTick == tick, "\(action) \(id): \(selection)")
            try rig.settle(output)
        }
        rig.check()
    }

    // MARK: - T-032 US5: answers

    struct Refusal {
        let name: String
        let id: String
        let setup: [String]
        /// The raw action; nil for a press of slot 0 on the strip of gate 1.
        let action: Action?
        let reason: ActionRejected.Reason?
        let cue: ActionRejected.Cue
        let text: String?
    }

    /// The table of SC-R03G2006-005.
    static func refusals() throws -> [Refusal] {
        let solved: [String] = try witness("tl-001") + ["commit"]
        let six: [String] = Array(repeating: "toggle g0 0", count: 6)
        let press: Action = .toggle(gate: "g0", slot: 0, tick: 9)
        return [
            Refusal(name: "solved", id: "tl-001", setup: solved, action: press, reason: .levelEnded, cue: .none,
                    text: finished),
            Refusal(name: "impossible", id: "r03-g20-cx-swap", setup: ["commit"], action: press, reason: .levelEnded,
                    cue: .none, text: impossible),
            Refusal(name: "stale", id: "tl-001", setup: ["toggle g0 0"],
                    action: .toggle(gate: "g0", slot: 0, tick: 1), reason: .staleTick, cue: .none, text: nil),
            Refusal(name: "unknown", id: "tl-001", setup: [], action: .toggle(gate: "g1", slot: 0, tick: 1),
                    reason: .unknownGate, cue: .shakeGate, text: SceneAnnouncements.notPossible),
            Refusal(name: "slot", id: "tl-001", setup: [], action: .toggle(gate: "g0", slot: 3, tick: 1),
                    reason: .badSlot, cue: .shakeGate, text: SceneAnnouncements.notPossible),
            Refusal(name: "locked", id: "tl-021", setup: [], action: .toggle(gate: "g1", slot: 0, tick: 1),
                    reason: .lockedGate, cue: .lockGate, text: "Gate 1 is locked"),
            Refusal(name: "locked press", id: "tl-021", setup: [], action: nil, reason: nil, cue: .lockGate,
                    text: "Gate 1 is locked"),
            Refusal(name: "budget", id: "tl-001", setup: six, action: press, reason: .budgetExhausted,
                    cue: .flashBudget, text: SceneAnnouncements.noMovesLeft),
            Refusal(name: "undo", id: "tl-001", setup: [], action: .undo(tick: 1), reason: .nothingToUndo, cue: .none,
                    text: SceneAnnouncements.nothingToUndo),
            Refusal(name: "redo", id: "tl-001", setup: [], action: .redo(tick: 1), reason: .nothingToRedo, cue: .none,
                    text: SceneAnnouncements.nothingToRedo),
            Refusal(name: "undo after the end", id: "tl-001", setup: solved, action: .undo(tick: 9),
                    reason: .levelEnded, cue: .none, text: finished),
        ]
    }

    @Test func refusalsAnswerAndKeepTheState() throws {
        let cases: [Refusal] = try Self.refusals()
        #expect(cases.count == 11)
        var reasons: Set<ActionRejected.Reason> = []
        for refusal in cases {
            var rig: Rig = try Rig(refusal.id, after: refusal.setup)
            let before: Play = rig.play
            var feedback: [LabyrinthFeedback]
            if let action = refusal.action {
                guard case .failure(let rejection) = rig.play.apply(action) else {
                    Issue.record("\(refusal.name): accepted")
                    continue
                }
                #expect(rejection.reason == refusal.reason && rejection.cue == refusal.cue, "\(refusal.name)")
                reasons.insert(rejection.reason)
                feedback = rig.interaction.rejected(rejection, action: action, play: rig.play)
            } else {
                try rig.select(1)
                let output: Output = try rig.command(.toggleSlot(0))
                #expect(output.actions.isEmpty && rig.sent.isEmpty, "\(refusal.name)")
                feedback = output.feedback
            }
            #expect(Self.cues(feedback) == [refusal.cue], "\(refusal.name): the cue, none included")
            #expect(Self.spoken(feedback) == (refusal.text.map { [$0] } ?? []), "\(refusal.name)")
            #expect(rig.play == before && rig.play.fingerprint == before.fingerprint, "\(refusal.name)")
            #expect(rig.play.edits == before.edits, "\(refusal.name)")
            rig.check()
        }
        #expect(reasons == Set(ActionRejected.Reason.allCases), "all eight reasons")
        // Those a hand can cause go the whole way: one action, one refusal, no retry.
        let solved: [String] = try Self.witness("tl-001") + ["commit"]
        let six: [String] = Array(repeating: "toggle g0 0", count: 6)
        for (setup, command, reason) in [
            (solved, LabyrinthKeyCommand.toggleSlot(0), ActionRejected.Reason.levelEnded), (solved, .undo, .levelEnded),
            (six, .toggleSlot(1), .budgetExhausted), ([], .undo, .nothingToUndo), ([], .redo, .nothingToRedo),
        ] {
            var rig: Rig = try Rig("tl-001", after: setup)
            try rig.select(0)
            let print: String = rig.play.fingerprint
            try rig.command(command)
            #expect(rig.sent.count == 1 && rig.refusals == [reason], "\(command)")
            #expect(rig.play.fingerprint == print, "\(command)")
            rig.check()
        }
    }

    @Test func lockedStripPress() throws {
        var open: Rig = try Rig("tl-021")
        try open.select(1)
        for command in [LabyrinthKeyCommand.toggleSlot(2), .toggleChosen] {
            let output: Output = try open.command(command)
            #expect(output.feedback == [.cue(.lockGate), .announce("Gate 1 is locked")], "\(output.feedback)")
            #expect(output.actions.isEmpty && open.sent.isEmpty && open.play.edits == 0, "\(command)")
        }
        open.check()
        // After the end the toggle is sent, and the rules answer.
        var ended: Rig = try Rig("tl-021", after: try Self.witness("tl-021") + ["commit"])
        #expect(ended.play.outcome == .solved)
        try ended.select(1)
        let print: String = ended.play.fingerprint
        let start: Int = ended.feedback.count
        try ended.command(.toggleSlot(0))
        #expect(ended.sent.count == 1 && ended.refusals == [.levelEnded])
        #expect(ended.heard(from: start) == [.cue(.none), .announce(Self.finished)], "\(ended.heard(from: start))")
        #expect(ended.play.fingerprint == print)
        ended.check()
    }

    @Test func acceptedTexts() throws {
        for isSelected in [true, false] {
            var rig: Rig = try Rig("tl-041")
            if isSelected { try rig.select(1) }
            // Slot 1 of gate 0 is open at the start.
            let steps: [(Action, String)] = [
                (.toggle(gate: "g0", slot: 1, tick: 1), "Slot 1 closed"), (.undo(tick: 2), "Undone"),
                (.redo(tick: 3), "Redone"), (.toggle(gate: "g0", slot: 1, tick: 4), "Slot 1 open"),
                (.restart(tick: 5), "Restarted"),
            ]
            for (action, text) in steps {
                let before: LabyrinthPatterns = rig.play.patterns
                guard case .success = rig.play.apply(action) else {
                    Issue.record("\(action) refused")
                    continue
                }
                let after: LabyrinthPatterns = rig.play.patterns
                let feedback: [LabyrinthFeedback] = rig.interaction.accepted(action, before: before, play: rig.play)
                let heard: String = Self.joined(feedback)
                #expect(Self.cues(feedback).isEmpty)
                if case .toggle = action {
                    // The toggled gate is read, whatever is selected.
                    let reading: String = Map.gateValue(0, level: rig.level, patterns: after)
                    #expect(heard.hasPrefix(text) && heard.contains(reading), "\(heard)")
                    let isSame: Bool = Run.readout(rig.level, before).ticks == Run.readout(rig.level, after).ticks
                    #expect(heard.contains(Self.unchanged) == isSame, "\(heard)")
                } else if isSelected {
                    #expect(heard.contains(Map.gateValue(1, level: rig.level, patterns: after)), "\(action): \(heard)")
                } else {
                    #expect(Self.spoken(feedback) == [text], "\(action)")
                }
                #expect(rig.wanted == 8 && rig.interaction.pending == nil, "\(action)")
            }
            #expect(rig.interaction.selection == (isSelected ? LabyrinthSelection(gate: 1, slot: 0) : nil))
        }
        #expect(Map.slotText(3, open: true) == "Slot 3 open" && Map.slotText(0, open: false) == "Slot 0 closed")
        #expect(Map.toggleAction(2) == "Open or close slot 2" && Map.lockedText(3) == "Gate 3 is locked")
    }

    /// A row of `checkTexts`: the play before the check, the text after it, the tick of a contact.
    struct Check {
        let play: Play
        let text: String
        let contact: Int?
    }

    static func checks() throws -> [Check] {
        let late: Level = try lateLevel()
        var out: [Check] = [
            Check(play: try played("tl-001", try witness("tl-001")), text: finished, contact: nil),
            Check(play: try played("r03-g20-cx-swap", []), text: impossible, contact: nil),
            Check(play: try played(late, try witness("tl-001")),
                  text: notSolved + "the traveler reaches the exit at tick 5, too late to hold it", contact: nil),
        ]
        // Starts whose first contact is a shared cell and a swap, and one that never arrives, all by the Core.
        var found: Set<String> = []
        for entry in try entries.get() {
            let level: Level = entry.level
            let readout: LabyrinthReadout = Run.readout(level, level.startPatterns)
            switch readout.judgement {
            case .caught(let tick, let sentinel):
                let isSwap: Bool = readout.ticks[tick].contact?.swapped == true
                guard found.insert(isSwap ? "swap" : "share").inserted else { continue }
                let what: String = isSwap ? "swap places" : "share a cell"
                out.append(Check(play: Play(level: level), text: notSolved
                                 + "the traveler and sentinel \(sentinel) \(what) at tick \(tick)", contact: tick))
            case .stranded:
                guard readout.ticks[level.horizon].routeIndex < level.route.count - 1,
                      found.insert("stranded").inserted else { continue }
                out.append(Check(play: Play(level: level), text: notSolved
                                 + "the traveler does not reach the exit by tick \(level.horizon)", contact: nil))
            case .escaped, .impossible: continue
            }
        }
        try #require(found == ["swap", "share", "stranded"], "\(found)")
        return out
    }

    @Test func checkTexts() throws {
        for check in try Self.checks() {
            var rig: Rig = try Rig(play: check.play)
            let id: String = rig.level.id
            let away: Int = check.contact == 0 ? 1 : 0
            try rig.show(away)
            let before: Int = rig.feedback.count
            try rig.command(.check)
            #expect(rig.refusals.isEmpty && rig.play.outcome != .open, "\(id)")
            #expect(rig.heard(from: before) == [.announce(check.text)], "\(id): \(rig.heard(from: before))")
            #expect(rig.wanted == check.contact ?? away, "\(id): tick \(rig.wanted)")
            #expect(Map.commitText(rig.play.outcome, level: rig.level, patterns: rig.play.patterns) == check.text,
                    "\(id)")
            rig.check()
        }
        let open: Play = Play(level: try Self.level("tl-001"))
        #expect(Map.commitText(open.outcome, level: open.level, patterns: open.patterns) == nil)
        #expect(Map.impossibleText == Self.impossible && SceneAnnouncements.finished == Self.finished)
    }

    @Test func nonFiniteEventsChangeNothing() throws {
        var rig: Rig = try Rig("tl-041")
        try rig.select(1)
        let from: Vec2 = try rig.point("echo-0-4", room: Vec2(0, -48))
        for isDown in [false, true] {
            if isDown { try rig.drag(from, by: Vec2(0, -48), release: false) }
            let selected: [Int] = rig.selected
            let wanted: Int = rig.wanted
            let pending: TickScrub? = rig.interaction.pending
            let orbit: BoundedOrbit = rig.interaction.orbit
            #expect((pending != nil) == isDown && wanted == (isDown ? 10 : 8))
            var events: [PointerEvent] = []
            for phase in [PointerPhase.began, .moved, .ended] {
                events.append(PointerEvent(id: 1, phase: phase, location: Vec2(Double.nan, 1), timestamp: 30))
                events.append(PointerEvent(id: 1, phase: phase, location: Vec2(1, Double.infinity), timestamp: 30))
                events.append(PointerEvent(id: 1, phase: phase, location: from, timestamp: Double.nan))
            }
            for event in events {
                let output: Output = try rig.settle(rig.interaction.handle(
                    event, viewport: rig.viewport, snapshot: rig.scene, state: rig.state, tick: rig.tick))
                #expect(output.actions.isEmpty && output.feedback.isEmpty && !output.cameraChanged, "\(event)")
            }
            for now in [Double.nan, Double.infinity] { try rig.settle(rig.interaction.time(now: now)) }
            #expect(rig.selected == selected && rig.wanted == wanted && rig.interaction.pending == pending)
            #expect(rig.interaction.orbit == orbit)
        }
        try rig.move(from + Vec2(0, -48), by: Vec2(0, 24))
        #expect(rig.wanted == 9, "the turn keeps its pivot")
        try rig.touch(.ended, from + Vec2(0, -24))
        #expect(rig.wanted == 9 && rig.interaction.pending == nil && rig.sent.isEmpty, "the drag goes on and ends")
        rig.check()
    }

    @Test func interactionIsDeterministic() throws {
        let specs: [Transcript] = try Self.transcripts("touch") + (try Self.transcripts("mixed"))
        try #require(specs.count == 21)
        for spec in specs {
            let first: Played = try Self.once(spec)
            let second: Played = try Self.play(spec)
            #expect(first.outputs == second.outputs && first.feedback == second.feedback, "\(spec.id)")
            #expect(first.interaction.orbit == second.interaction.orbit && first.play == second.play, "\(spec.id)")
            #expect(first.outputs.count >= spec.steps.count, "\(spec.id)")
        }
    }

    /// The lines of a played transcript that the digest covers: outputs and results, no mesh and no camera number.
    static func lines(_ spec: Transcript, _ played: Played) -> String {
        var out: String = "\(spec.id) \(spec.method)\n"
        for output in played.outputs {
            var words: [String] = []
            for action in output.actions { words.append(text(action) + " @\(action.tick)") }
            let selection: String = output.selection.map { "\($0.gate),\($0.slot)" } ?? "-"
            let pending: String = output.pending.map { "\($0.start)+\($0.steps)" } ?? "-"
            out += "\(words.joined(separator: ";")) \(selection) \(pending) \(output.wantedTick)"
            out += output.cameraChanged ? " camera\n" : "\n"
        }
        for item in played.feedback {
            switch item {
            case .cue(let cue): out += "cue \(cue.rawValue)\n"
            case .announce(let text): out += "say \(text)\n"
            }
        }
        return out + played.play.fingerprint + "\n"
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
            #expect(first.outputs == second.outputs, "\(tag)")
            let own: String = Self.lines(spec, first)
            #expect(own == Self.lines(spec, second), "\(tag)")
            text += own
            // The Core alone replays the stated list to the same end.
            var stated: [Action] = []
            for (index, line) in spec.actions.enumerated() { stated.append(try Self.action(line, tick: index + 1)) }
            #expect(stated == first.sent, "\(tag): the ticks count up from 1")
            let replay: String = TimeLockLabyrinthReplay.digest(first.level, actions: first.sent)
            #expect(replay == TimeLockLabyrinthReplay.digest(first.level, actions: stated), "\(tag)")
            replays.append(replay)
            if spec.fingerprint == "RECORD" {
                print("PROBE tl-fingerprint \(spec.id) \(spec.method) \(first.play.fingerprint)")
            }
        }
        if fixture.digest == "RECORD" { print("PROBE tl-replay-digest \(replays.digest)") } else {
            #expect(replays.digest == fixture.digest, "the replay digest of the fixture")
        }
        let hex: String = StableHash.sha256Hex(Array(text.utf8))
        if Self.pinnedInteractionDigest == "RECORD" { print("PROBE tl-interaction-digest \(hex)") } else {
            #expect(hex == Self.pinnedInteractionDigest)
        }
    }
}

extension TimeLockLabyrinthInteractionTests.Rig {
    /// A fresh controller of the level of `rig` with gate `k` selected at slot 0.
    static func controller(_ rig: Self, gate k: Int) throws -> TimeLockLabyrinthInteraction {
        var out: TimeLockLabyrinthInteraction = TimeLockLabyrinthInteraction(level: rig.level, snapshot: rig.snapshot,
                                                                             play: rig.play)
        for _ in 0...k { _ = out.command(.nextGate, state: rig.state, tick: 1) }
        try #require(out.selection == LabyrinthSelection(gate: k, slot: 0))
        return out
    }
}
