// PrismSymphonySaveTests — feature R03-G03-08 tasks (agent I): T-R03G0308-013 and T-R03G0308-017 (FR-R03G0308-001,
// 002, 003, 011; SC-R03G0308-001, 002, 003; US1, US2; clarifications 1, 2, 3, 4; counterexamples 1 and 2; research
// D3, D4, D5; data-model §PrismSymphonySave; contracts/persistence.md). Written before the code it proves.
// - The 12 saved states of US1 are built here by driving `PrismSymphonyExperienceCore` with its own actions on the
//   bundled catalog (fresh; mid-level ps-023 with 3 moves; a turned prism; a set prism; out of moves; blocked by an
//   unsounded chord; blocked by a linked conflict; solved; all 100 solved; aided by hint level 3; tutorial off; clues
//   off). The witnesses are played as `PrismSymphonyReplay.setActions` sent as `prism.set` and `play.commit`. Each
//   state encodes canonically (keys exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly `aided`,
//   `indices`, `lastTick`, `movesSpent`, `status`; sorted, compact), decodes equal and re-encodes byte for byte; the
//   SHA-256 of each save is printed as `PROBE save-digest <name> <hex>` and compared with `pinnedDigests` for the
//   names it holds (empty until the lead pins them after two agreeing host runs, T-R03G0308-025).
// - The 6 schema 1 progress fixtures of R03-G03-07 (copied into `Fixtures/save-fixtures.json`) migrate through the
//   core's `migrations` and through `PrismSymphonySave.migrateOneToTwo` to schema 2 with every progress fact kept, the
//   level `last` (or ps-001) at its start, unaided, default settings and no kept solutions; a schema 3 save is refused
//   as newer; a schema 1 progress that fails its own decode fails the step.
// - The malformed saves of the fixture (raw bodies and edits of built saves) and a few generated in code (a fixed
//   prism at index 1, a kept solution above 64 actions, a duplicate and an unsorted kept list) give their typed
//   refusals; the size limit is checked on the raw bytes (65,536 accepted, 65,537 refused as too large before
//   parsing); an index at the end of its allowed list is accepted.
// The shared builder of the states (`PrismSaveStates`, `PrismCoreDriver`) is used by
// `PrismSymphonyExperienceCoreTests` too. Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreDiagnostics
@testable import PrismSymphonyCore
@testable import PrismSymphonyScene

/// Why building or reading a test state failed.
enum PrismStateError: Error, Sendable {
    case missing(String)
    case refused(String)
    case unexpected(String)
}

/// A core and the tick of the next action: every action carries a tick one above the one before, so the play never
/// refuses it as stale.
struct PrismCoreDriver: Sendable {
    /// The core being driven.
    var core: PrismSymphonyExperienceCore
    /// The tick of the last action sent.
    var tick: Int

    /// A driver of `core` whose next action is at `tick` + 1.
    init(core: PrismSymphonyExperienceCore, tick: Int = 0) {
        self.core = core
        self.tick = tick
    }

    /// Sends `control` with `values` at the next tick.
    mutating func act(_ control: String, _ values: [Double] = []) -> ActionResult {
        tick += 1
        return core.apply(ExperienceAction(control: control, values: values, step: tick))
    }

    /// Sends `control` with `values`; throws when it is refused.
    mutating func must(_ control: String, _ values: [Double] = []) throws {
        let result: ActionResult = act(control, values)
        guard result == .accepted else {
            throw PrismStateError.refused("\(control) \(values): \(result.code)")
        }
    }

    /// Sends one play action as its core control (`prism.turn`, `prism.set` or `play.*`); the action's own tick is
    /// replaced by the driver's next tick.
    mutating func send(_ action: PrismSymphonyAction) throws {
        switch action {
        case .turn(let prism, let by, _): try must("prism.turn", [Double(prism), Double(by)])
        case .set(let prism, let index, _): try must("prism.set", [Double(prism), Double(index)])
        case .undo: try must("play.undo")
        case .redo: try must("play.redo")
        case .restart: try must("play.restart")
        case .commit: try must("play.commit")
        }
    }

    /// Plays the committed `PrismSymphonyReplay.setActions` of `entry`'s witness on the open level: one set per prism
    /// whose target differs from its start, in prism order, then the commit (research D9).
    mutating func playWitness(_ entry: PrismCurriculumEntry) throws {
        for action in PrismSaveStates.witnessActions(entry) { try send(action) }
    }

    /// Opens the level of `entry`, plays its witness sets and commits; throws unless the play ends solved.
    mutating func solve(_ entry: PrismCurriculumEntry) throws {
        try must("level.open", [Double(entry.index + 1)])
        try playWitness(entry)
        guard core.save.play.status == .solved else {
            throw PrismStateError.unexpected("\(entry.level.id) ended \(core.save.play.status)")
        }
    }

    /// Sets prism `prism` to `index` for each change, in order.
    mutating func apply(_ changes: [PrismChange]) throws {
        for change in changes { try must("prism.set", [Double(change.prism), Double(change.index)]) }
    }
}

/// One prism set: the prism and the allowed-list index it is set to.
struct PrismChange: Sendable, Equatable {
    /// The prism index.
    let prism: Int
    /// The allowed-list index.
    let index: Int
}

/// The kind of blocked commit a probe looks for.
enum PrismBlockWanted: Sendable {
    /// A junction does not sound (`blocked chord <j>`).
    case chord
    /// Every junction sounds and a neighbour pair carries one hue twice (`blocked conflict …`).
    case conflict
}

/// A level and the fewest sets from its start whose commit is blocked in the wanted way.
struct PrismBlockProbe: Sendable {
    /// The catalog index of the level.
    let index: Int
    /// The sets to make from the level's start (empty when the start itself is blocked that way).
    let changes: [PrismChange]
}

/// One named saved state.
struct PrismNamedState: Sendable {
    /// The state's name, used in the probes and the pinned digests.
    let name: String
    /// The driver holding the core in that state.
    let driver: PrismCoreDriver
}

/// The 12 saved states of US1 (and two extra bases for the counterexamples), built once per process by driving the
/// core on the bundled catalog.
enum PrismSaveStates {
    /// The experience id used as the digest builder's domain (the engine's convention).
    static let experienceID: String = "r03-g03.prism-symphony"
    /// The names of the 12 states, in build order.
    static let names: [String] = ["fresh", "mid-ps-023", "turned-prism", "set-prism", "out-of-moves",
                                  "blocked-chord", "blocked-conflict", "solved", "all-100", "aided", "tutorial-off",
                                  "clues-off"]
    /// Bases of the malformed saves beyond the 12: ps-002 and ps-082 opened at their start along the witness run.
    static let extraNames: [String] = ["ps-002-start", "ps-082-start"]
    /// The most sets a block probe tries from a level's start.
    static let probeDepth: Int = 3

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PrismCurriculum, PrismCurriculumError> {
        do {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum.
    static func catalog() throws -> PrismCurriculum {
        try loaded.get()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> PrismCurriculumEntry {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        throw PrismStateError.missing("level \(id)")
    }

    /// The id of level `number`: "ps-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "ps-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The catalog witness of `entry` as a `PrismWitness` (only its target is read by `setActions`).
    static func witness(_ entry: PrismCurriculumEntry) -> PrismWitness {
        PrismWitness(target: entry.target, turns: entry.turns, fewestSets: entry.fewestSets,
                     solvingSettings: entry.solvingSettings, work: 1, contrast: entry.contrast, certificate: nil)
    }

    /// The committed witness actions of `entry`: `PrismSymphonyReplay.setActions` (constitution XIII reuse).
    static func witnessActions(_ entry: PrismCurriculumEntry) -> [PrismSymphonyAction] {
        PrismSymphonyReplay.setActions(entry.level, witness: witness(entry))
    }

    /// The state digest of `core` as the engine computes it (domain the experience id).
    static func digest(_ core: PrismSymphonyExperienceCore) throws -> String {
        var builder: DigestBuilder = DigestBuilder(domain: experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish().hex
    }

    /// The first adjustable prism of `level`.
    static func firstAdjustable(_ level: PrismSymphonyLevel) throws -> Int {
        guard let prism = level.adjustablePrisms.first else {
            throw PrismStateError.missing("\(level.id) has no adjustable prism")
        }
        return prism
    }

    /// Whether `judgement` blocks a commit in the `wanted` way.
    static func matches(_ judgement: PrismJudgement, _ wanted: PrismBlockWanted) -> Bool {
        switch wanted {
        case .chord: return judgement.firstUnsounded != nil
        case .conflict: return judgement.firstUnsounded == nil && !judgement.conflicts.isEmpty
        }
    }

    /// Exactly `left` more sets of adjustable prisms at or after list position `from` (each to an index other than
    /// its start) that make `settings` match `wanted`, or nil.
    static func search(_ level: PrismSymphonyLevel, _ settings: PrismSettings, adjustable: [Int], from: Int,
                       left: Int, wanted: PrismBlockWanted) -> [PrismChange]? {
        if left == 0 {
            return matches(PrismSymphonyField.judge(level, settings), wanted) ? [] : nil
        }
        guard from < adjustable.count else { return nil }
        for position in from..<adjustable.count {
            let prism: Int = adjustable[position]
            let start: Int = level.startSettings.indices[prism]
            for index in 0..<level.prisms[prism].allowed.count where index != start {
                var next: PrismSettings = settings
                next.indices[prism] = index
                if let rest = search(level, next, adjustable: adjustable, from: position + 1, left: left - 1,
                                     wanted: wanted) {
                    return [PrismChange(prism: prism, index: index)] + rest
                }
            }
        }
        return nil
    }

    /// The first catalog level (in order) whose start, or the fewest sets (at most `probeDepth`, fewer than the
    /// budget) from it, block a commit in the `wanted` way. Throws when the catalog has none.
    static func blockProbe(_ curriculum: PrismCurriculum, _ wanted: PrismBlockWanted) throws -> PrismBlockProbe {
        for entry in curriculum.entries where !entry.level.certifiedImpossible {
            let level: PrismSymphonyLevel = entry.level
            for depth in 0...probeDepth where depth < level.budget {
                if let changes = search(level, level.startSettings, adjustable: level.adjustablePrisms, from: 0,
                                        left: depth, wanted: wanted) {
                    return PrismBlockProbe(index: entry.index, changes: changes)
                }
            }
        }
        throw PrismStateError.missing("a level blocked by \(wanted) within \(probeDepth) sets of its start")
    }

    /// The build, started once per process.
    static let built: Task<[PrismNamedState], any Error> = Task { () async throws -> [PrismNamedState] in
        try await build()
    }

    /// The 12 states in the order of `names`, then the extra bases in the order of `extraNames`.
    static func everything() async throws -> [PrismNamedState] {
        try await built.value
    }

    /// The 12 states in the order of `names`.
    static func states() async throws -> [PrismNamedState] {
        Array(try await everything().prefix(names.count))
    }

    /// The state or extra base named `name`.
    static func state(_ name: String) async throws -> PrismNamedState {
        for named in try await everything() where named.name == name { return named }
        throw PrismStateError.missing("state \(name)")
    }

    /// Builds the states: the settings, aided, turned, set and out-of-moves states from a fresh core on ps-001; the
    /// others along one run that solves the 100 catalog witnesses in order (research D9).
    static func build() async throws -> [PrismNamedState] {
        let curriculum: PrismCurriculum = try catalog()
        let one: PrismSymphonyLevel = try entry("ps-001").level
        if PrismSymphonyField.judge(one, one.startSettings).isSolved {
            throw PrismStateError.unexpected("ps-001 solves at its start; pick other states")
        }
        let prism: Int = try firstAdjustable(one)
        let start: Int = one.startSettings.indices[prism]
        let fresh: PrismCoreDriver = PrismCoreDriver(core: try await PrismSymphonyExperienceCore.prepare(seed: 0))
        var tutorialOff: PrismCoreDriver = fresh
        try tutorialOff.must("settings.tutorial", [0])
        var cluesOff: PrismCoreDriver = fresh
        try cluesOff.must("settings.clues", [2])
        var aided: PrismCoreDriver = fresh
        for _ in 0..<3 { try aided.must("hint.next") }
        var turned: PrismCoreDriver = fresh
        try turned.must("prism.turn", [Double(prism), 1])
        // The last index of the prism's allowed list (or 0 when that is its start): a set to another index.
        var setPrism: PrismCoreDriver = fresh
        let last: Int = one.prisms[prism].allowed.count - 1
        try setPrism.must("prism.set", [Double(prism), Double(last != start ? last : 0)])
        // A set to the current index costs one move and changes nothing: the budget of them, then a commit, fails.
        var outOfMoves: PrismCoreDriver = fresh
        for _ in 0..<one.budget { try outOfMoves.must("prism.set", [Double(prism), Double(start)]) }
        try outOfMoves.must("play.commit")
        let chord: PrismBlockProbe = try blockProbe(curriculum, .chord)
        let conflict: PrismBlockProbe = try blockProbe(curriculum, .conflict)
        var run: PrismCoreDriver = fresh
        var solved: PrismCoreDriver? = nil
        var blockedChord: PrismCoreDriver? = nil
        var blockedConflict: PrismCoreDriver? = nil
        var mid: PrismCoreDriver? = nil
        var twoStart: PrismCoreDriver? = nil
        var eightyTwoStart: PrismCoreDriver? = nil
        for entry in curriculum.entries {
            // Captured while the level is open and before it is solved.
            if entry.index == chord.index {
                var copy: PrismCoreDriver = run
                try copy.must("level.open", [Double(entry.index + 1)])
                try copy.apply(chord.changes)
                try copy.must("play.commit")
                blockedChord = copy
            }
            if entry.index == conflict.index {
                var copy: PrismCoreDriver = run
                try copy.must("level.open", [Double(entry.index + 1)])
                try copy.apply(conflict.changes)
                try copy.must("play.commit")
                blockedConflict = copy
            }
            if entry.index == 22 {
                // ps-023 (4 prisms, 1 fixed, budget 6): turns of its adjustable prisms, 3 moves, still playing.
                let adjustable: [Int] = entry.level.adjustablePrisms
                guard let first = adjustable.first else { throw PrismStateError.unexpected("ps-023 is all fixed") }
                let second: Int = adjustable.count > 1 ? adjustable[1] : first
                var copy: PrismCoreDriver = run
                try copy.must("level.open", [23])
                try copy.must("prism.turn", [Double(first), 1])
                try copy.must("prism.turn", [Double(second), 1])
                try copy.must("prism.turn", [Double(first), 1])
                mid = copy
            }
            if entry.index == 1 || entry.index == 81 {
                var copy: PrismCoreDriver = run
                try copy.must("level.open", [Double(entry.index + 1)])
                if entry.index == 1 { twoStart = copy } else { eightyTwoStart = copy }
            }
            try run.solve(entry)
            if entry.index == 0 { solved = run }
        }
        guard let solved, let blockedChord, let blockedConflict, let mid, let twoStart, let eightyTwoStart else {
            throw PrismStateError.missing("a state along the witness run")
        }
        let drivers: [PrismCoreDriver] = [fresh, mid, turned, setPrism, outOfMoves, blockedChord, blockedConflict,
                                          solved, run, aided, tutorialOff, cluesOff, twoStart, eightyTwoStart]
        let all: [String] = names + extraNames
        var states: [PrismNamedState] = []
        for index in 0..<all.count { states.append(PrismNamedState(name: all[index], driver: drivers[index])) }
        return states
    }
}

@Suite struct PrismSymphonySaveTests {
    typealias Core = PrismSymphonyExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The SHA-256 of each state's save bytes, pinned by the lead after two agreeing host runs (prism-host and
    /// prism-host-2, 2026-12-04); every run prints `PROBE save-digest <name> <hex>` for all 12.
    static let pinnedDigests: [String: String] = [
        "aided":
            "1337bc5f6f43680fd0cdf5f799e60626cfd07356b1420e24ac1d4d1712429450",
        "all-100":
            "332574504d79f1eae97264e43f340c43b0e1d042d6afb39e283eeb362283d572",
        "blocked-chord":
            "d342f2fd14746045bff47aeccc008ee5c413beea7d00c3696bb1712c0df64c16",
        "blocked-conflict":
            "86c2ca7cbed0604c282b22ae2d42e0df0491b20ccaaf4cdec1bad95e4694a1e8",
        "clues-off":
            "0446b3b60b2c5b7495b9cd72072e3c76f075e15f1fe4a38c4ee6892fc540cc86",
        "fresh":
            "e18129c929aab4ae891450b50c122b372c5fcaf0fbebe53fc5313172397f7e5e",
        "mid-ps-023":
            "813e491729a40489d0fb61ac09b5034e40c750d9898c3399369aa351c6225c6b",
        "out-of-moves":
            "244afd6b0931e8bb61f3371816680effe0f56701385857a1b2e4032102716b57",
        "set-prism":
            "55045269a8b9205275fe185e0e2f1e4a3cdfff65e476e0ff90d464cd030f9c58",
        "solved":
            "b402141673d3ac417638fc43ae8635335621fd398f58b57798b4a0fdb328f504",
        "turned-prism":
            "b39309e0fc866ac3760ecfa93fe0bfc307b955d6274f77562c5ae468bf86709d",
        "tutorial-off":
            "47b9d3ec670d362e229c73ed86ee94615f9725bef8d4f337e2656f6af86b328d",
    ]

    /// The top-level keys of a save, sorted.
    static let saveKeys: [String] = ["kept", "level", "play", "progress", "settings"]
    /// The keys of a save's play object, sorted.
    static let playKeys: [String] = ["aided", "indices", "lastTick", "movesSpent", "status"]

    /// The fixture file, parsed on each use (a small file; a stored static would not be Sendable).
    static var fixture: Result<[String: Any], PrismStateError> { loadFixture() }

    /// Loads Fixtures/save-fixtures.json from the test bundle as a plain JSON object.
    static func loadFixture() -> Result<[String: Any], PrismStateError> {
        guard let url = Bundle.module.url(forResource: "save-fixtures", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            return .failure(.missing("Fixtures/save-fixtures.json"))
        }
        do {
            let data: Data = try Data(contentsOf: url)
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return .failure(.missing("the fixture is not a JSON object"))
            }
            return .success(object)
        } catch {
            return .failure(.missing("unreadable fixture: \(error)"))
        }
    }

    /// The fixture's array `key` of objects.
    static func fixtureList(_ key: String) throws -> [[String: Any]] {
        let object: [String: Any] = try fixture.get()
        guard let list = object[key] as? [[String: Any]] else { throw PrismStateError.missing("fixture \(key)") }
        return list
    }

    /// Decodes `data` against the catalog (strict decode).
    static func decoded(_ data: Data, _ catalog: PrismCurriculum) -> Result<PrismSymphonySave, PrismSaveRefusal> {
        do {
            return .success(try PrismSymphonySave.decode(data, catalog: catalog))
        } catch {
            return .failure(error)
        }
    }

    /// The refusal a fixture names, or nil for an unknown name.
    static func refusal(_ name: String, _ value: String) -> PrismSaveRefusal? {
        switch name {
        case "damaged": return .damaged
        case "tooLarge": return .tooLarge
        case "unknownLevel": return .unknownLevel(value)
        case "lockedLevel": return .lockedLevel(value)
        case "invalidPlay": return .invalidPlay
        case "statusMismatch": return .statusMismatch
        case "badSolution": return .badSolution(value)
        case "badSettings": return .badSettings
        default: return nil
        }
    }

    /// `value` with the edit at `path` applied: `set` puts `newValue` there (adding a key when missing), `remove`
    /// deletes the key or array element. An array index is a decimal string.
    static func edited(_ value: Any, path: ArraySlice<String>, op: String, newValue: Any?) throws -> Any {
        guard let key = path.first else { return newValue ?? NSNull() }
        let rest: ArraySlice<String> = path.dropFirst()
        if var object = value as? [String: Any] {
            if rest.isEmpty && op == "remove" {
                object[key] = nil
                return object
            }
            let child: Any = object[key] ?? NSNull()
            object[key] = try edited(child, path: rest, op: op, newValue: newValue)
            return object
        }
        if var array = value as? [Any], let index = Int(key), index >= 0, index < array.count {
            if rest.isEmpty && op == "remove" {
                array.remove(at: index)
                return array
            }
            array[index] = try edited(array[index], path: rest, op: op, newValue: newValue)
            return array
        }
        throw PrismStateError.missing("edit path \(Array(path))")
    }

    /// The JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PrismStateError.unexpected("not a JSON object")
        }
        return object
    }

    /// `object` as compact JSON with sorted keys.
    static func serialized(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
    }

    /// The encoded save of state `name`, parsed, edited at `path` to `value` and re-serialized.
    static func editedSave(_ name: String, path: [String], value: Any) async throws -> Data {
        let base: Any = try object(try await PrismSaveStates.state(name).driver.core.save.encoded())
        return try serialized(try edited(base, path: path[...], op: "set", newValue: value))
    }

    /// The JSON form of an action: its own synthesized JSON, parsed back into plain values.
    static func actionObject(_ action: PrismSymphonyAction) throws -> Any {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try JSONSerialization.jsonObject(with: try encoder.encode(action))
    }

    /// The start play state of `level` (its start settings, tick 0, no move, playing).
    static func startState(_ level: PrismSymphonyLevel) -> PrismSymphonyState {
        PrismSymphonyPlay(level: level).state
    }

    // MARK: - US1: the 12 states (T-013)

    /// One case per state (as in Ripple Clockwork, X-R03-G02): the time allowance applies to each case.
    @Test(arguments: PrismSaveStates.names)
    func twelveStatesEncodeCanonicallyAndRoundTrip(_ name: String) async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        #expect(try await PrismSaveStates.states().count == 12)
        #expect(PrismSymphonySave.schema == 2 && PrismSymphonySave.maxBytes == 65_536)
        let named: PrismNamedState = try await PrismSaveStates.state(name)
        let save: PrismSymphonySave = named.driver.core.save
        let data: Data = save.encoded()
        #expect(data.count <= PrismSymphonySave.maxBytes, "\(name) size \(data.count)")
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text.hasPrefix("{\"kept\":["), "\(name) starts with the first sorted key")
        #expect(!text.contains("\n") && !text.contains(": "), "\(name) is compact")
        let object: [String: Any] = try Self.object(data)
        #expect(object.keys.sorted() == Self.saveKeys, "\(name) keys")
        let play: [String: Any] = try #require(object["play"] as? [String: Any])
        #expect(play.keys.sorted() == Self.playKeys, "\(name) play keys")
        #expect((play["aided"] as? Bool) == save.aided, "\(name) play.aided")
        #expect((play["status"] as? String) == save.play.status.canonicalText, "\(name) canonical status text")
        #expect((play["indices"] as? [Int]) == save.play.settings.indices, "\(name) indices")
        #expect((play["movesSpent"] as? Int) == save.play.movesSpent, "\(name) moves")
        #expect((play["lastTick"] as? Int) == save.play.lastTick, "\(name) last tick")
        #expect((object["level"] as? String) == save.level, "\(name) level")
        let settings: [String: Any] = try #require(object["settings"] as? [String: Any])
        #expect(settings.keys.sorted() == ["clues", "tutorial"], "\(name) settings keys")
        let progress: [String: Any] = try #require(object["progress"] as? [String: Any])
        #expect(try Self.serialized(progress) == save.progress.encoded(), "\(name) embeds the progress bytes")
        #expect(try Self.serialized(object) == data, "\(name) is sorted-key JSON")
        switch Self.decoded(data, catalog) {
        case .success(let decoded):
            #expect(decoded == save, "\(name) decodes equal")
            #expect(decoded.encoded() == data, "\(name) re-encodes byte for byte")
        case .failure(let refusal):
            Issue.record("\(name) refused: \(refusal.code)")
        }
        let hex: String = StableHash.sha256Hex(Array(data))
        print("PROBE save-digest \(name) \(hex)")
        if let pinned = Self.pinnedDigests[name] {
            #expect(pinned == hex, "\(name) pinned save digest")
        }
    }

    @Test func theStatesHoldTheirFacts() async throws {
        let first: PrismCurriculumEntry = try PrismSaveStates.entry("ps-001")
        let one: PrismSymphonyLevel = first.level
        let prism: Int = try PrismSaveStates.firstAdjustable(one)
        let fresh: PrismSymphonySave = try await PrismSaveStates.state("fresh").driver.core.save
        #expect(fresh.level == "ps-001" && fresh.play == Self.startState(one) && !fresh.aided)
        #expect(fresh.progress.solved.isEmpty && fresh.progress.unaided.isEmpty && fresh.progress.cards.isEmpty)
        #expect(fresh.kept.isEmpty && fresh.settings == GuideSettings.standard)
        let mid: PrismSymphonySave = try await PrismSaveStates.state("mid-ps-023").driver.core.save
        let midLevel: PrismSymphonyLevel = try PrismSaveStates.entry("ps-023").level
        #expect(midLevel.prisms.count == 4 && midLevel.budget == 6, "ps-023 facts (research §0)")
        #expect(mid.level == "ps-023" && mid.play.movesSpent == 3 && mid.play.status == .playing)
        #expect(mid.progress.solved.count == 22 && mid.kept.count == 22 && !mid.aided)
        let turned: PrismSymphonySave = try await PrismSaveStates.state("turned-prism").driver.core.save
        #expect(turned.play.movesSpent == 1 && turned.play.status == .playing)
        #expect(turned.play.settings.indices[prism] != one.startSettings.indices[prism], "a prism was turned")
        let set: PrismSymphonySave = try await PrismSaveStates.state("set-prism").driver.core.save
        #expect(set.play.movesSpent == 1 && set.play.settings.indices[prism] != one.startSettings.indices[prism])
        let out: PrismSymphonySave = try await PrismSaveStates.state("out-of-moves").driver.core.save
        #expect(out.play.status == .failed(.noMovesLeft) && out.play.movesSpent == one.budget)
        #expect(out.play.settings == one.startSettings)
        let chord: PrismSymphonySave = try await PrismSaveStates.state("blocked-chord").driver.core.save
        if case .blocked(.unsoundedChord) = chord.play.status {} else {
            Issue.record("blocked-chord: \(chord.play.status)")
        }
        #expect(chord.play.status.canonicalText.hasPrefix("blocked chord "))
        let conflict: PrismSymphonySave = try await PrismSaveStates.state("blocked-conflict").driver.core.save
        if case .blocked(.conflict) = conflict.play.status {} else {
            Issue.record("blocked-conflict: \(conflict.play.status)")
        }
        #expect(conflict.play.status.canonicalText.hasPrefix("blocked conflict "))
        print("PROBE blocked-states chord=\(chord.level) conflict=\(conflict.level)",
              "text=\(conflict.play.status.canonicalText)")
        let solved: PrismSymphonySave = try await PrismSaveStates.state("solved").driver.core.save
        #expect(solved.play.status == .solved && solved.progress.solved == ["ps-001"])
        #expect(solved.progress.unaided == ["ps-001"], "a solve without hints is unaided")
        let kept: PrismKeptSolution = try #require(solved.kept.first)
        #expect(solved.kept.count == 1 && kept.level == "ps-001")
        let witness: [PrismSymphonyAction] = PrismSaveStates.witnessActions(first)
        #expect(kept.moves == witness.count - 1 && kept.moves == first.fewestSets, "one set per changed prism")
        #expect(kept.actions.count == witness.count, "the witness sets and one commit")
        var ticks: [Int] = []
        for action in kept.actions { ticks.append(action.tick) }
        #expect(ticks == Array(1...kept.actions.count), "kept ticks renumbered 1 … n")
        if case .commit = kept.actions[kept.actions.count - 1] {} else { Issue.record("the last kept is a commit") }
        let all: PrismSymphonySave = try await PrismSaveStates.state("all-100").driver.core.save
        #expect(all.progress.solved.count == 100 && all.kept.count == 100 && all.level == "ps-100")
        #expect(all.progress.unaided.count == 100)
        #expect(PrismLevelList(progress: all.progress).allSolved)
        let aided: PrismSymphonySave = try await PrismSaveStates.state("aided").driver.core.save
        #expect(aided.aided && aided.play == fresh.play && aided.level == fresh.level)
        #expect(aided.encoded() != fresh.encoded(), "the aided flag is in the save")
        let tutorial: PrismSymphonySave = try await PrismSaveStates.state("tutorial-off").driver.core.save
        #expect(!tutorial.settings.tutorial && tutorial.settings.clues == Choice.system)
        let off: PrismSymphonySave = try await PrismSaveStates.state("clues-off").driver.core.save
        #expect(off.settings.clues == Choice.off && off.settings.tutorial)
        var sortedLevels: [String] = []
        for solution in all.kept { sortedLevels.append(solution.level) }
        #expect(sortedLevels == sortedLevels.sorted(), "kept sorted by level")
    }

    @Test func theFixtureNamesTheTwelveStates() throws {
        let specs: [[String: Any]] = try Self.fixtureList("states")
        var names: [String] = []
        for spec in specs { names.append(try #require(spec["name"] as? String)) }
        #expect(names == PrismSaveStates.names)
    }

    // MARK: - US2: migration (T-017)

    @Test func schemaOneProgressMigratesToSchemaTwo() throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        let fixtures: [[String: Any]] = try Self.fixtureList("schema1Progress")
        #expect(fixtures.count == 6)
        #expect(Core.migrations.currentVersion == 2 && PrismSymphonySave.schema == 2)
        for spec in fixtures {
            let name: String = try #require(spec["name"] as? String)
            let canonical: String = try #require(spec["canonical"] as? String)
            let progress: PrismProgress = try PrismProgress.decode(Data(canonical.utf8))
            if let pinned = spec["digest"] as? String, pinned.count == 64 {
                #expect(progress.digest == pinned, "\(name): the copied fixture is the R03-G03-07 one")
            }
            let input: [String: Any] = try Self.object(Data(canonical.utf8))
            let chained: [String: Any] = try Core.migrations.migrate(input, from: 1)
            let direct: [String: Any] = try PrismSymphonySave.migrateOneToTwo(input)
            let data: Data = try Self.serialized(chained)
            #expect(data == (try Self.serialized(direct)), "\(name): the chain runs the one step")
            switch Self.decoded(data, catalog) {
            case .success(let save):
                let levelID: String = progress.last ?? "ps-001"
                let level: PrismSymphonyLevel = try PrismSaveStates.entry(levelID).level
                #expect(save.progress == progress, "\(name) progress kept")
                #expect(save.progress.solved == progress.solved && save.progress.unaided == progress.unaided)
                #expect(save.progress.cards == progress.cards && save.progress.tutorialStep == progress.tutorialStep)
                #expect(save.progress.encoded() == Data(canonical.utf8), "\(name) progress bytes kept")
                #expect(save.level == levelID, "\(name) level")
                #expect(save.play == Self.startState(level), "\(name) play at the level start")
                #expect(!save.aided, "\(name) unaided")
                #expect(save.kept.isEmpty && save.settings == GuideSettings.standard, "\(name) defaults")
                #expect(save.encoded() == data, "\(name) the migrated object is the canonical save")
            case .failure(let refusal):
                Issue.record("\(name) migrated save refused: \(refusal.code)")
            }
        }
    }

    @Test func newerAndDamagedSchemasAreRefused() throws {
        let fresh: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0,\"unaided\":[]}"
        let input: [String: Any] = try Self.object(Data(fresh.utf8))
        #expect(throws: MigrationError.newerVersion(3)) {
            _ = try Core.migrations.migrate(input, from: 3)
        }
        // A schema 1 progress that fails its own decode (a duplicate level) fails the step.
        let duplicate: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"ps-001\",\"ps-001\"],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let bad: [String: Any] = try Self.object(Data(duplicate.utf8))
        #expect(throws: (any Error).self) { _ = try PrismSymphonySave.migrateOneToTwo(bad) }
        #expect(throws: (any Error).self) { _ = try Core.migrations.migrate(bad, from: 1) }
    }

    // MARK: - US2: malformed saves (T-017)

    @Test func malformedSavesAreRefusedWithTheirReasons() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        let specs: [[String: Any]] = try Self.fixtureList("malformed")
        #expect(specs.count >= 10)
        var seen: Set<String> = []
        for spec in specs {
            let name: String = try #require(spec["name"] as? String)
            let refusalName: String = try #require(spec["refusal"] as? String)
            let value: String = (spec["value"] as? String) ?? ""
            let expected: PrismSaveRefusal = try #require(Self.refusal(refusalName, value), "\(name) refusal")
            let data: Data
            if let raw = spec["raw"] as? String {
                data = Data(raw.utf8)
            } else {
                let base: String = try #require(spec["base"] as? String)
                let edits: [[String: Any]] = try #require(spec["edits"] as? [[String: Any]])
                var object: Any = try Self.object(try await PrismSaveStates.state(base).driver.core.save.encoded())
                for edit in edits {
                    let op: String = try #require(edit["op"] as? String)
                    let path: [String] = try #require(edit["path"] as? [String])
                    object = try Self.edited(object, path: path[...], op: op, newValue: edit["value"])
                }
                data = try Self.serialized(object)
            }
            switch Self.decoded(data, catalog) {
            case .success:
                Issue.record("\(name) was accepted")
            case .failure(let refusal):
                #expect(refusal == expected, "\(name)")
                #expect(refusal.code == "r03-g03.save." + refusalName, "\(name) code")
                seen.insert(refusalName)
            }
        }
        // One per refusal reason except the size limit, which is generated below.
        let reasons: Set<String> = ["damaged", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                                    "badSolution", "badSettings"]
        #expect(seen == reasons)
    }

    @Test func counterexamplesOneAndTwoUseTheirNamedLevels() throws {
        // Counterexample 1 claims ps-002 solved; counterexample 2 spends 15 moves on ps-082 (budget 14).
        #expect(try PrismSaveStates.entry("ps-002").level.budget == 7)
        #expect(try PrismSaveStates.entry("ps-082").level.budget == 14)
        let specs: [[String: Any]] = try Self.fixtureList("malformed")
        var bases: [String: String] = [:]
        for spec in specs {
            if let name = spec["name"] as? String, let base = spec["base"] as? String { bases[name] = base }
        }
        #expect(bases["counterexample-1-ps-002-solved"] == "ps-002-start")
        #expect(bases["counterexample-2-ps-082-over-budget"] == "ps-082-start")
    }

    @Test func generatedMalformedSavesAreRefused() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        // A fixed prism at index 1 (ps-023 has one fixed prism) is an invalid play.
        let midLevel: PrismSymphonyLevel = try PrismSaveStates.entry("ps-023").level
        var fixed: Int? = nil
        for prism in 0..<midLevel.prisms.count where !midLevel.prisms[prism].isAdjustable && fixed == nil {
            fixed = prism
        }
        let fixedPrism: Int = try #require(fixed, "ps-023 has a fixed prism")
        let fixedData: Data = try await Self.editedSave("mid-ps-023", path: ["play", "indices", String(fixedPrism)],
                                                        value: 1)
        #expect(Self.decoded(fixedData, catalog) == .failure(.invalidPlay), "a fixed prism at index 1")
        // An index at the end of its allowed list is accepted.
        let one: PrismSymphonyLevel = try PrismSaveStates.entry("ps-001").level
        let prism: Int = try PrismSaveStates.firstAdjustable(one)
        let end: Int = one.prisms[prism].allowed.count - 1
        let endData: Data = try await Self.editedSave("fresh", path: ["play", "indices", String(prism)], value: end)
        switch Self.decoded(endData, catalog) {
        case .success(let save): #expect(save.play.settings.indices[prism] == end)
        case .failure(let refusal): Issue.record("an index at the end of its list was refused: \(refusal.code)")
        }
        // A kept solution above 64 actions (64 sets and a commit) is a bad solution in the strict decode.
        let start: Int = one.startSettings.indices[prism]
        var long: [Any] = []
        for tick in 1...64 {
            long.append(try Self.actionObject(.set(prism: prism, index: start, tick: tick)))
        }
        long.append(try Self.actionObject(.commit(tick: 65)))
        let longData: Data = try await Self.editedSave("solved", path: ["kept", "0", "actions"], value: long)
        #expect(Self.decoded(longData, catalog) == .failure(.badSolution("ps-001")), "65 actions")
        // A duplicate kept level is a bad solution.
        let solved: Any = try Self.object(try await PrismSaveStates.state("solved").driver.core.save.encoded())
        let solvedKept: [Any] = try #require((solved as? [String: Any])?["kept"] as? [Any])
        let twice: Data = try Self.serialized(try Self.edited(solved, path: ["kept"], op: "set",
                                                              newValue: solvedKept + solvedKept))
        #expect(Self.decoded(twice, catalog) == .failure(.badSolution("ps-001")), "a duplicate kept level")
        // An unsorted kept list (the first two of mid-ps-023's 22 swapped) is a bad solution.
        let mid: Any = try Self.object(try await PrismSaveStates.state("mid-ps-023").driver.core.save.encoded())
        var midKept: [Any] = try #require((mid as? [String: Any])?["kept"] as? [Any])
        #expect(midKept.count >= 2)
        midKept.swapAt(0, 1)
        let unsorted: Data = try Self.serialized(try Self.edited(mid, path: ["kept"], op: "set", newValue: midKept))
        switch Self.decoded(unsorted, catalog) {
        case .failure(.badSolution): break
        case .failure(let refusal): Issue.record("an unsorted kept list gave \(refusal.code)")
        case .success: Issue.record("an unsorted kept list was accepted")
        }
        // The reconciling decode drops the bad entries instead and keeps the rest.
        let reconciled: (save: PrismSymphonySave, dropped: Int) =
            try PrismSymphonySave.decodeReconciling(longData, catalog: catalog)
        #expect(reconciled.dropped == 1 && reconciled.save.kept.isEmpty)
        #expect(reconciled.save.progress.solved == ["ps-001"], "the level stays solved")
    }

    @Test func theSizeLimitIsCheckedOnRawBytes() async throws {
        let catalog: PrismCurriculum = try PrismSaveStates.catalog()
        #expect(PrismSymphonySave.maxBytes == 65_536)
        let save: PrismSymphonySave = try await PrismSaveStates.state("fresh").driver.core.save
        // A valid save padded with trailing spaces to exactly 64 KiB is accepted (edge case); one byte more is not.
        var exact: Data = save.encoded()
        exact.append(Data(repeating: 0x20, count: PrismSymphonySave.maxBytes - exact.count))
        #expect(exact.count == 65_536)
        switch Self.decoded(exact, catalog) {
        case .success(let decoded): #expect(decoded == save)
        case .failure(let refusal): Issue.record("a save of exactly 65,536 bytes was refused: \(refusal.code)")
        }
        var over: Data = exact
        over.append(0x20)
        #expect(over.count == 65_537)
        #expect(Self.decoded(over, catalog) == .failure(.tooLarge))
        // Too large is decided before parsing: 65,537 bytes of garbage are too large, not damaged.
        let garbage: Data = Data(repeating: 0x7B, count: 65_537)
        #expect(Self.decoded(garbage, catalog) == .failure(.tooLarge))
        #expect(PrismSaveRefusal.tooLarge.code == "r03-g03.save.tooLarge")
    }

    @Test func refusalCodesAreStable() {
        #expect(PrismCodes.codePrefix == "r03-g03")
        let cases: [(PrismSaveRefusal, String)] = [
            (.damaged, "damaged"), (.tooLarge, "tooLarge"), (.unknownLevel("ps-101"), "unknownLevel"),
            (.lockedLevel("ps-005"), "lockedLevel"), (.invalidPlay, "invalidPlay"),
            (.statusMismatch, "statusMismatch"), (.badSolution("ps-001"), "badSolution"),
            (.badSettings, "badSettings"),
        ]
        for (refusal, name) in cases { #expect(refusal.code == "r03-g03.save." + name) }
    }
}
