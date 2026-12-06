// GradientLocksmithSaveTests — feature R03-G06-08 tasks (agent H): T-R03G0608-011 and T-R03G0608-015
// (FR-R03G0608-001, 002, 003; SC-R03G0608-001, 002, 003; US1, US2; clarifications Q1, Q3, Q4; counterexamples 1 and
// 2; research D3, D4, D5, D10; data-model §GradientLocksmithSave; contracts/persistence.md). Written before the code
// it proves. Mirrors Color Alchemy Spires' R03-G05-08 save tests.
// - The 12 saved states of US1 (research D10) are built by driving `GradientLocksmithExperienceCore` with its own
//   controls on the bundled catalog, never by writing offsets: each state is a list of steps in
//   `Fixtures/save-fixtures.json` under `saves` (run n = the witnesses of gl-001 … gl-n played in order; open n; the
//   first m witness turns of a level; a control with values). They are: fresh (gl-001 start); mid-level gl-081 after
//   its first 3 witness turns; gl-041 after its first witness turn (wheel 1 drags geared wheel 2); gl-002 after its
//   first witness turn (direction −1); gl-082 after 5 witness turns; out of moves (gl-001, five turns of wheel 1 by
//   −1 and a commit: "failed noMovesLeft"); blocked by an unmet pin (gl-001, one turn by −1 and a commit: "blocked
//   pinUnmet 0 0"); blocked by a conflict (the level the rule of clarification Q3 finds: gl-021, the first 2 of its 3
//   witness turns and a commit: "blocked conflict 1 0"; the test searches the catalog by the rule and prints
//   `PROBE conflict-state <id> <turns>`); solved (gl-021's witness and a commit); all 100 solved; aided (hint.next
//   three times on gl-021, then its witness turns, no commit); settings changed (tutorial off, clues on). Each
//   encodes canonically (keys exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly `aided`,
//   `lastTick`, `movesSpent`, `offsets`, `status`; sorted, compact; offsets in wheel order), decodes equal and
//   re-encodes byte for byte; the SHA-256 of each save is printed `PROBE save-digest <name> <hex>` and compared with
//   `pinnedSaveDigests` (filled from two agreeing host runs on 2026-12-06).
// - The 6 schema 1 progress fixtures of R03-G06-07 (copied into the fixture under `migrations`) migrate through the
//   core's `migrations` and through `GradientLocksmithSave.migrateOneToTwo` to schema 2 with every solved, unaided,
//   card and tutorial fact kept, the level `last` (or gl-001) at its start offsets, unaided, default settings and no
//   kept solutions; a schema 3 save is refused as newer; a schema 1 progress that fails its own decode fails the step.
// - The malformed saves of the fixture (raw bodies, edits of built saves and a 65,537-byte padding) give their typed
//   refusals, one or more per refusal reason; the size limit is checked on the raw bytes.
// The shared builder (`LockSaveStates`, `LockCoreDriver`) is used by `GradientLocksmithExperienceCoreTests` too.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import GradientLocksmithCore
@testable import GradientLocksmithScene

/// Why building or reading a test state failed (a refused action is the shared `CoreDriverError.refused`).
enum LockStateError: Error, Sendable {
    case missing(String)
    case unexpected(String)
}

/// A core and the tick of the next action (the shared `CoreDriver`).
typealias LockCoreDriver = CoreDriver<GradientLocksmithExperienceCore>

/// The game's own steps on the shared driver: witness turns and solves sent as core controls.
extension CoreDriver where Core == GradientLocksmithExperienceCore {
    /// Sends one catalog move as its core control `lock.turn [wheel, direction]`.
    mutating func send(_ move: LockMove) throws {
        try must("lock.turn", [Double(move.wheel), Double(move.direction)])
    }

    /// Sends the first `count` witness turns of `entry` on the open level (all of them when nil), without a commit.
    mutating func playWitnessTurns(_ entry: LockCurriculumEntry, count: Int? = nil) throws {
        let turns: [LockMove] = entry.turns
        let limit: Int = min(count ?? turns.count, turns.count)
        for index in 0..<limit { try send(turns[index]) }
    }

    /// Opens the level of `entry`, plays its witness turns and commits; throws unless the play ends solved.
    mutating func solve(_ entry: LockCurriculumEntry) throws {
        try must("level.open", [Double(entry.index + 1)])
        try playWitnessTurns(entry)
        try must("play.commit")
        guard core.save.play.status == .solved else {
            throw LockStateError.unexpected("\(entry.level.id) ended \(core.save.play.status.canonicalText)")
        }
    }
}

/// One step of a saved state's recipe in the fixture (exactly one of the groups is set).
struct LockSaveStep: Decodable, Sendable {
    /// The witness run through level `run` (first step only; 0 is a fresh prepare).
    let run: Int?
    /// `level.open` of this level number.
    let open: Int?
    /// The level number whose first `turns` witness turns are sent (all of them when `turns` is nil).
    let witness: Int?
    /// The number of witness turns sent.
    let turns: Int?
    /// A core control sent with `values`.
    let control: String?
    /// The control's values.
    let values: [Double]?
}

/// One named saved state of the fixture: its recipe and its expected facts.
struct LockSaveSpec: Decodable, Sendable {
    /// The state's name.
    let name: String
    /// What the recipe does.
    let description: String
    /// True for a base of the malformed saves beyond the 12 states.
    let extra: Bool
    /// The recipe.
    let steps: [LockSaveStep]
    /// The open level id.
    let level: String
    /// The canonical status text of the play.
    let status: String
    /// The moves spent.
    let moves: Int
    /// The number of solved levels.
    let solved: Int
}

/// The part of the fixture the builder reads.
struct LockSaveFixture: Decodable, Sendable {
    /// The saved states in build order.
    let saves: [LockSaveSpec]
}

/// One named saved state.
struct LockNamedState: Sendable {
    /// The state's name, used in the probes and the pinned digests.
    let name: String
    /// Its fixture entry.
    let spec: LockSaveSpec
    /// The driver holding the core in that state.
    let driver: LockCoreDriver
}

/// The 12 saved states of US1 and the three malformed-save bases, built once per process by driving the core on the
/// bundled catalog along one witness run.
enum LockSaveStates {
    /// The experience id used as the digest builder's domain (the engine's convention).
    static let experienceID: String = "r03-g06.gradient-locksmith"
    /// The names of the 12 states, in build order.
    static let names: [String] = ["fresh", "mid-gl-081", "gl-041-first-turn", "gl-002-first-turn", "mid-gl-082",
                                  "out-of-moves", "blocked-pin", "blocked-conflict", "solved", "all-100", "aided",
                                  "settings-changed"]
    /// Bases of the malformed saves beyond the 12.
    static let extraNames: [String] = ["gl-001-solved", "gl-002-start", "gl-041-start"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<LockCurriculum, LockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<LockCurriculum, LockCurriculumError> {
        do {
            return .success(try LockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum.
    static func catalog() throws -> LockCurriculum {
        try loaded.get()
    }

    /// The catalog the save decodes against (the game's own cache).
    static func gameCatalog() throws -> GradientLocksmithGame.Catalog {
        try GradientLocksmithGame.loadCatalog()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> LockCurriculumEntry {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        throw LockStateError.missing("level \(id)")
    }

    /// The catalog entry of level `number` (1 … 100).
    static func entry(number: Int) throws -> LockCurriculumEntry {
        try entry(id(number))
    }

    /// The id of level `number`: "gl-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "gl-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// `moves` as play actions on ticks `firstTick` … with their canonical controls ("wheel.<w>").
    static func turnActions(_ moves: [LockMove], firstTick: Int = 1) -> [GradientLocksmithAction] {
        var result: [GradientLocksmithAction] = []
        var tick: Int = firstTick
        for move in moves {
            result.append(.turn(wheel: move.wheel, direction: move.direction,
                                control: GradientLocksmithAction.controlID(wheel: move.wheel), tick: tick))
            tick += 1
        }
        return result
    }

    /// The witness of `entry` as play actions: its turns on ticks 1 … n, then the commit at n + 1 (the form a kept
    /// solution of the witness has).
    static func witnessActions(_ entry: LockCurriculumEntry) -> [GradientLocksmithAction] {
        var result: [GradientLocksmithAction] = turnActions(entry.turns)
        result.append(.commit(control: "commit", tick: entry.turns.count + 1))
        return result
    }

    /// The offsets a fresh play of `level` reaches after `moves` (the play's own turn rule).
    static func offsets(after moves: [LockMove], on level: GradientLocksmithLevel) -> LockOffsets {
        var offsets: LockOffsets = level.startOffsets
        for move in moves {
            offsets = GradientLocksmithLock.turned(level, offsets: offsets, wheel: move.wheel, by: move.direction)
        }
        return offsets
    }

    /// The state digest of `core` as the engine computes it (domain the experience id): the shared
    /// `CoreDriver.digest(_:domain:)`.
    static func digest(_ core: GradientLocksmithExperienceCore) throws -> String {
        try LockCoreDriver.digest(core, domain: experienceID)
    }

    /// The bytes of Fixtures/save-fixtures.json in the test bundle.
    static func fixtureData() throws -> Data {
        guard let url = Bundle.module.url(forResource: "save-fixtures", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            throw LockStateError.missing("Fixtures/save-fixtures.json")
        }
        return try Data(contentsOf: url)
    }

    /// The fixture's saved-state specs in build order.
    static func specs() throws -> [LockSaveSpec] {
        try JSONDecoder().decode(LockSaveFixture.self, from: try fixtureData()).saves
    }

    /// The build, started once per process.
    static let built: Task<[LockNamedState], any Error> = Task { () async throws -> [LockNamedState] in
        try await build()
    }

    /// The 12 states in the order of `names`, then the extra bases in the order of `extraNames`.
    static func everything() async throws -> [LockNamedState] {
        try await built.value
    }

    /// The 12 states in the order of `names`.
    static func states() async throws -> [LockNamedState] {
        Array(try await everything().prefix(names.count))
    }

    /// The state or extra base named `name`.
    static func state(_ name: String) async throws -> LockNamedState {
        for named in try await everything() where named.name == name { return named }
        throw LockStateError.missing("state \(name)")
    }

    /// The core after the witness run through each level: index n holds the run through gl-n (0 is fresh).
    static func witnessRun() async throws -> [LockCoreDriver] {
        var driver: LockCoreDriver = LockCoreDriver(core: try await GradientLocksmithExperienceCore.prepare(seed: 0))
        var runs: [LockCoreDriver] = [driver]
        for entry in try catalog().entries {
            try driver.solve(entry)
            runs.append(driver)
        }
        return runs
    }

    /// Carries out one recipe step after the first.
    static func apply(_ step: LockSaveStep, to driver: inout LockCoreDriver) throws {
        if let number = step.open {
            try driver.must("level.open", [Double(number)])
        } else if let number = step.witness {
            try driver.playWitnessTurns(try entry(number: number), count: step.turns)
        } else if let control = step.control {
            try driver.must(control, step.values ?? [])
        } else {
            throw LockStateError.unexpected("a recipe step without open, witness or control")
        }
    }

    /// Builds every state of the fixture from the witness run (research D10) and checks the names.
    static func build() async throws -> [LockNamedState] {
        let list: [LockSaveSpec] = try specs()
        var specNames: [String] = []
        for spec in list { specNames.append(spec.name) }
        guard specNames == names + extraNames else {
            throw LockStateError.unexpected("fixture saves \(specNames)")
        }
        let runs: [LockCoreDriver] = try await witnessRun()
        var states: [LockNamedState] = []
        for spec in list {
            guard let first = spec.steps.first, let through = first.run, through >= 0, through < runs.count else {
                throw LockStateError.unexpected("\(spec.name) does not start with a run")
            }
            var driver: LockCoreDriver = runs[through]
            for step in spec.steps.dropFirst() { try apply(step, to: &driver) }
            states.append(LockNamedState(name: spec.name, spec: spec, driver: driver))
        }
        return states
    }

    /// The conflict state of clarification Q3: the first catalog level, in catalog order, whose witness minus its
    /// last turn, then a commit, judges `blocked conflict`; else the first level where one extra turn of the
    /// witness's last wheel (same direction), then a commit, does. Returns the level id and the turns, or nil.
    static func conflictRule() throws -> (id: String, turns: [LockMove])? {
        let entries: [LockCurriculumEntry] = try catalog().entries
        for entry in entries where !entry.turns.isEmpty {
            let turns: [LockMove] = Array(entry.turns.dropLast())
            if judgesConflict(entry.level, turns) { return (id: entry.level.id, turns: turns) }
        }
        for entry in entries {
            guard let last = entry.turns.last else { continue }
            let turns: [LockMove] = entry.turns + [last]
            if judgesConflict(entry.level, turns) { return (id: entry.level.id, turns: turns) }
        }
        return nil
    }

    /// Whether a fresh play of `level` after `turns` and a commit is blocked by a conflict (refused turns fail it).
    static func judgesConflict(_ level: GradientLocksmithLevel, _ turns: [LockMove]) -> Bool {
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        for action in turnActions(turns) {
            guard case .success = play.apply(action) else { return false }
        }
        guard case .success(let state) = play.apply(.commit(control: "commit", tick: turns.count + 1)) else {
            return false
        }
        if case .blocked(.conflict) = state.status { return true }
        return false
    }
}

@Suite struct GradientLocksmithSaveTests {
    typealias Core = GradientLocksmithExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The top-level keys of a save, sorted.
    static let saveKeys: [String] = ["kept", "level", "play", "progress", "settings"]
    /// The keys of a save's play object, sorted.
    static let playKeys: [String] = ["aided", "lastTick", "movesSpent", "offsets", "status"]

    /// The pinned SHA-256 of each state's save bytes. The lead fills these after two agreeing host runs (every run
    /// prints `PROBE save-digest <name> <hex>`). Until a name's pin is filled, its comparison is skipped (the empty
    /// string means "not pinned yet"); `theDigestPinsAreFilled` reports how many are still empty.
    static let pinnedSaveDigests: [String: String] = [
        "fresh": "0e48880725dc916ac0674d8f2c439f92871086e829d830414407537b7a9705b5",
        "mid-gl-081": "cc852327809734da2f748f6587b75c5c623358a2a6334455c834c0301a336769",
        "gl-041-first-turn": "fcbe14913d57b55d7a0d289aad98c4c05848d10ad511835e4d93ccda18388edc",
        "gl-002-first-turn": "c69c619bd35ecac97a022d2b0415d82ccf04dbb947ac49bb8b64c970a9aaa95e",
        "mid-gl-082": "7db960efe3bf8ee084a4ecaacff6bc96c0ee263510f50cb4a9afaed8185425d6",
        "out-of-moves": "177ea8de11d6a0a794403286d38e5bc92fde85390de74d744201b2fb731579a2",
        "blocked-pin": "54b68a924ef978c6b0e7d0910cef294abfd5000a3bcb43fbe26b41134dd7e141",
        "blocked-conflict": "b78b44c06d9ba6fb27dcb54fe6455cd082ed5275a64e6c9aa0a03bb01807b3ee",
        "solved": "d2669c1b59b4d590290759c12362c64a5ab6ba1f9913febb4917a65a6c7a95fb",
        "all-100": "e5233717986ccc112aee7f7815eee676f5b7e131d6aef54bb8acab7b8f419016",
        "aided": "905b404f9cf56910298f112b0ebf7e67cd8be290eca6a394a15821f7dede8c4a",
        "settings-changed": "6c062da4a2c3aea4d841d835cf40882eff29db063fb842e76c42ddb435e704c0",
    ]

    /// The fixture file, parsed on each use (a small file; a stored static would not be Sendable).
    static var fixture: Result<[String: Any], LockStateError> { loadFixture() }

    /// Loads Fixtures/save-fixtures.json from the test bundle as a plain JSON object.
    static func loadFixture() -> Result<[String: Any], LockStateError> {
        do {
            let data: Data = try LockSaveStates.fixtureData()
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
        guard let list = object[key] as? [[String: Any]] else {
            throw LockStateError.missing("fixture \(key)")
        }
        return list
    }

    /// Decodes `data` against the catalog (strict decode).
    static func decoded(_ data: Data,
                        _ catalog: GradientLocksmithGame.Catalog) -> Result<GradientLocksmithSave, LockSaveRefusal> {
        do {
            return .success(try GradientLocksmithSave.decode(data, catalog: catalog))
        } catch {
            return .failure(error)
        }
    }

    /// The refusal a fixture names, or nil for an unknown name.
    static func refusal(_ name: String, _ value: String) -> LockSaveRefusal? {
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
        throw LockStateError.missing("edit path \(Array(path))")
    }

    /// The JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw LockStateError.unexpected("not a JSON object")
        }
        return object
    }

    /// `object` as compact JSON with sorted keys.
    static func serialized(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
    }

    /// The encoded save of state `name`, parsed, edited at `path` to `value` and re-serialized.
    static func editedSave(_ name: String, path: [String], value: Any) async throws -> Data {
        let base: Any = try object(try await LockSaveStates.state(name).driver.core.save.encoded())
        return try serialized(try edited(base, path: path[...], op: "set", newValue: value))
    }

    /// The start play state of `level` (its start offsets, tick 0, no move, playing).
    static func startState(_ level: GradientLocksmithLevel) -> GradientLocksmithState {
        GradientLocksmithPlay(level: level).state
    }

    // MARK: - US1: the 12 states (T-011)

    /// One case per state: the time allowance applies to each case.
    @Test(arguments: LockSaveStates.names)
    func twelveStatesEncodeCanonicallyAndRoundTrip(_ name: String) async throws {
        let catalog: GradientLocksmithGame.Catalog = try LockSaveStates.gameCatalog()
        #expect(try await LockSaveStates.states().count == 12)
        #expect(GradientLocksmithSave.schema == 2 && GradientLocksmithSave.maxBytes == 65_536)
        #expect(GradientLocksmithSave.keys == Set(Self.saveKeys))
        #expect(GradientLocksmithGame.playKeys == Set(Self.playKeys))
        let named: LockNamedState = try await LockSaveStates.state(name)
        let save: GradientLocksmithSave = named.driver.core.save
        let data: Data = save.encoded()
        #expect(data.count <= GradientLocksmithSave.maxBytes, "\(name) size \(data.count)")
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text.hasPrefix("{\"kept\":["), "\(name) starts with the first sorted key")
        #expect(!text.contains("\n") && !text.contains(": "), "\(name) is compact")
        let object: [String: Any] = try Self.object(data)
        #expect(object.keys.sorted() == Self.saveKeys, "\(name) keys")
        let play: [String: Any] = try #require(object["play"] as? [String: Any])
        #expect(play.keys.sorted() == Self.playKeys, "\(name) play keys")
        #expect((play["aided"] as? Bool) == save.aided, "\(name) play.aided")
        #expect((play["status"] as? String) == save.play.status.canonicalText, "\(name) canonical status text")
        #expect((play["offsets"] as? [Int]) == save.play.offsets.wheels, "\(name) offsets in wheel order")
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
        // Every pin is filled (two agreeing host runs, 2026-12-06); an empty pin would fail the pins test below.
        let pinned: String = Self.pinnedSaveDigests[name] ?? ""
        if !pinned.isEmpty { #expect(pinned == hex, "\(name) pinned save digest") }
    }

    @Test func theDigestPinsAreFilled() {
        var empty: [String] = []
        for name in LockSaveStates.names {
            let pin: String = Self.pinnedSaveDigests[name] ?? ""
            if pin.isEmpty {
                empty.append(name)
            } else {
                #expect(pin.count == 64 && pin.allSatisfy(\.isHexDigit), "\(name) pin is 64 hex digits")
            }
        }
        #expect(Self.pinnedSaveDigests.count == LockSaveStates.names.count, "one pin slot per state")
        // Every pin is set (two agreeing host runs, 2026-12-06): none may be empty.
        #expect(empty.isEmpty, "unpinned: \(empty)")
        print("PROBE save-digest-pins empty=\(empty.count) \(empty.joined(separator: ","))")
    }

    @Test func theStatesHoldTheirFixtureFacts() async throws {
        for named in try await LockSaveStates.everything() {
            let save: GradientLocksmithSave = named.driver.core.save
            let spec: LockSaveSpec = named.spec
            #expect(save.level == spec.level, "\(named.name) level")
            #expect(save.play.status.canonicalText == spec.status, "\(named.name): \(save.play.status.canonicalText)")
            #expect(save.play.movesSpent == spec.moves, "\(named.name) moves")
            #expect(save.progress.solved.count == spec.solved, "\(named.name) solved")
            #expect(save.kept.count == spec.solved, "\(named.name): one kept solution per witness solve")
            let level: GradientLocksmithLevel = try LockSaveStates.entry(save.level).level
            #expect(save.play.movesSpent <= level.budget, "\(named.name) within the budget")
            #expect(save.play.offsets.wheels.count == level.wheels.count, "\(named.name) one offset per wheel")
            #expect(save.play.levelFingerprint == level.fingerprint, "\(named.name) level fingerprint")
        }
    }

    @Test func theStatesHoldTheirFacts() async throws {
        let first: LockCurriculumEntry = try LockSaveStates.entry("gl-001")
        let one: GradientLocksmithLevel = first.level
        let fresh: GradientLocksmithSave = try await LockSaveStates.state("fresh").driver.core.save
        #expect(fresh.level == "gl-001" && fresh.play == Self.startState(one) && !fresh.aided)
        #expect(fresh.progress.solved.isEmpty && fresh.progress.unaided.isEmpty && fresh.progress.cards.isEmpty)
        #expect(fresh.kept.isEmpty && fresh.settings == GuideSettings.standard)
        // gl-001 (the catalog): S 4, wheel 0 fixed, wheel 1 free at 0, budget 5, witness one turn of wheel 1 by +1.
        #expect(one.sectors == 4 && one.wheels.count == 2 && one.budget == 5)
        #expect(one.wheels[0].kind == .fixed && one.wheels[1].kind == .free && one.wheels[1].start == 0)
        #expect(first.turns == [LockMove(wheel: 1, direction: 1)])
        // Mid-level gl-081: the first 3 witness turns, in order.
        let eightyOne: LockCurriculumEntry = try LockSaveStates.entry("gl-081")
        let mid: GradientLocksmithSave = try await LockSaveStates.state("mid-gl-081").driver.core.save
        let midOffsets: LockOffsets = LockSaveStates.offsets(after: Array(eightyOne.turns.prefix(3)),
                                                             on: eightyOne.level)
        #expect(mid.play.offsets == midOffsets, "the first 3 witness turns of gl-081")
        #expect(mid.play.movesSpent == 3 && mid.play.status == .playing && !mid.aided)
        #expect(mid.progress.solved.count == 80 && mid.kept.count == 80)
        // gl-041: wheel 2 is geared on wheel 1, so the first witness turn of wheel 1 drags it.
        let fortyOne: LockCurriculumEntry = try LockSaveStates.entry("gl-041")
        let geared: GradientLocksmithSave = try await LockSaveStates.state("gl-041-first-turn").driver.core.save
        #expect(fortyOne.level.wheels[2].kind == .geared && fortyOne.level.wheels[2].driver == 1)
        let firstTurn: LockMove = try #require(fortyOne.turns.first)
        #expect(firstTurn.wheel == 1, "gl-041's witness starts on wheel 1")
        let start41: [Int] = fortyOne.level.startOffsets.wheels
        #expect(geared.play.offsets.wheels[1] != start41[1] && geared.play.offsets.wheels[2] != start41[2],
                "the driver and its geared follower both moved")
        #expect(geared.play.offsets == LockSaveStates.offsets(after: [firstTurn], on: fortyOne.level))
        // gl-002: the first witness turn has direction −1.
        let two: LockCurriculumEntry = try LockSaveStates.entry("gl-002")
        let back: GradientLocksmithSave = try await LockSaveStates.state("gl-002-first-turn").driver.core.save
        #expect(two.turns.first?.direction == -1)
        #expect(back.play.offsets == LockSaveStates.offsets(after: Array(two.turns.prefix(1)), on: two.level))
        #expect(back.level == "gl-002" && back.play.movesSpent == 1)
        // gl-082 after 5 witness turns.
        let eightyTwo: LockCurriculumEntry = try LockSaveStates.entry("gl-082")
        let deep: GradientLocksmithSave = try await LockSaveStates.state("mid-gl-082").driver.core.save
        #expect(eightyTwo.turns.count >= 5)
        #expect(deep.play.offsets == LockSaveStates.offsets(after: Array(eightyTwo.turns.prefix(5)),
                                                           on: eightyTwo.level))
        // Out of moves: wheel 1 at offset 3 with 5 of 5 moves; the commit fails.
        let out: GradientLocksmithSave = try await LockSaveStates.state("out-of-moves").driver.core.save
        #expect(out.play.status == .failed(.noMovesLeft) && out.play.movesSpent == one.budget)
        #expect(out.play.offsets.wheels == [0, 3])
        // Blocked by an unmet pin: one turn by −1, then a commit.
        let pin: GradientLocksmithSave = try await LockSaveStates.state("blocked-pin").driver.core.save
        #expect(pin.play.status == .blocked(.pinUnmet(seam: 0, spoke: 0)) && pin.play.movesSpent == 1)
        // Blocked by a conflict: the level the rule of clarification Q3 finds.
        let conflict: GradientLocksmithSave = try await LockSaveStates.state("blocked-conflict").driver.core.save
        if case .blocked(.conflict) = conflict.play.status {} else {
            Issue.record("the conflict state is \(conflict.play.status.canonicalText)")
        }
        #expect(conflict.play.movesSpent < (try LockSaveStates.entry(conflict.level).level.budget))
        // Solved: gl-021's witness and a commit, kept with ticks 1 … n and a commit last.
        let twentyOne: LockCurriculumEntry = try LockSaveStates.entry("gl-021")
        let solved: GradientLocksmithSave = try await LockSaveStates.state("solved").driver.core.save
        #expect(solved.play.status == .solved && solved.level == "gl-021")
        #expect(solved.progress.solved.count == 21 && solved.progress.unaided.contains("gl-021"))
        let kept: LockKeptSolution = try #require(solved.kept.last)
        #expect(kept.level == "gl-021" && kept.actions == LockSaveStates.witnessActions(twentyOne))
        #expect(kept.moves == twentyOne.turns.count)
        let all: GradientLocksmithSave = try await LockSaveStates.state("all-100").driver.core.save
        #expect(all.progress.solved.count == 100 && all.kept.count == 100 && all.level == "gl-100")
        #expect(all.progress.unaided.count == 100)
        #expect(LockLevelList(progress: all.progress).allSolved)
        var sortedLevels: [String] = []
        for solution in all.kept { sortedLevels.append(solution.level) }
        #expect(sortedLevels == sortedLevels.sorted(), "kept sorted by level")
        let aided: GradientLocksmithSave = try await LockSaveStates.state("aided").driver.core.save
        #expect(aided.aided && aided.level == "gl-021" && aided.play.status == .playing)
        #expect(aided.play.offsets == LockSaveStates.offsets(after: twentyOne.turns, on: twentyOne.level))
        #expect(!aided.progress.solved.contains("gl-021"))
        let changed: GradientLocksmithSave = try await LockSaveStates.state("settings-changed").driver.core.save
        #expect(!changed.settings.tutorial && changed.settings.clues == Choice.on)
        #expect(changed.play == fresh.play && changed.progress == fresh.progress)
    }

    @Test func theConflictStateFollowsTheClarifiedRule() async throws {
        let found: (id: String, turns: [LockMove]) = try #require(try LockSaveStates.conflictRule(),
                                                                  "neither rule of clarification Q3 finds a level")
        var texts: [String] = []
        for move in found.turns { texts.append("\(move.wheel):\(move.direction)") }
        print("PROBE conflict-state \(found.id) \(found.turns.count) turns=\(texts.joined(separator: ","))")
        let named: LockNamedState = try await LockSaveStates.state("blocked-conflict")
        let save: GradientLocksmithSave = named.driver.core.save
        #expect(save.level == found.id, "the fixture's conflict level is the rule's: \(found.id)")
        #expect(save.play.movesSpent == found.turns.count, "the fixture's conflict turns are the rule's")
        let level: GradientLocksmithLevel = try LockSaveStates.entry(found.id).level
        #expect(save.play.offsets == LockSaveStates.offsets(after: found.turns, on: level))
        let committed: LockStatus = GradientLocksmithPlay.committedStatus(level: level, offsets: save.play.offsets,
                                                                          movesSpent: save.play.movesSpent)
        #expect(save.play.status == committed)
    }

    @Test func theFixtureNamesTheStates() throws {
        let specs: [LockSaveSpec] = try LockSaveStates.specs()
        var names: [String] = []
        var extras: [String] = []
        for spec in specs {
            #expect(spec.steps.first?.run != nil, "\(spec.name) starts with a run")
            if spec.extra { extras.append(spec.name) } else { names.append(spec.name) }
        }
        #expect(names == LockSaveStates.names && extras == LockSaveStates.extraNames)
    }

    // MARK: - US2: migration (T-015)

    @Test func schemaOneProgressMigratesToSchemaTwo() throws {
        let catalog: GradientLocksmithGame.Catalog = try LockSaveStates.gameCatalog()
        let fixtures: [[String: Any]] = try Self.fixtureList("migrations")
        #expect(fixtures.count == 6)
        #expect(Core.migrations.currentVersion == 2 && GradientLocksmithSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        for spec in fixtures {
            let name: String = try #require(spec["name"] as? String)
            let canonical: String = try #require(spec["canonical"] as? String)
            let progress: LockProgress = try LockProgress.decode(Data(canonical.utf8))
            let pinned: String = try #require(spec["sha256"] as? String)
            #expect(progress.digest == pinned, "\(name): the copied fixture is the R03-G06-07 one")
            let input: [String: Any] = try Self.object(Data(canonical.utf8))
            let chained: [String: Any] = try Core.migrations.migrate(input, from: 1)
            let direct: [String: Any] = try GradientLocksmithSave.migrateOneToTwo(input)
            let data: Data = try Self.serialized(chained)
            #expect(data == (try Self.serialized(direct)), "\(name): the chain runs the one step")
            switch Self.decoded(data, catalog) {
            case .success(let save):
                let levelID: String = progress.last ?? "gl-001"
                let level: GradientLocksmithLevel = try LockSaveStates.entry(levelID).level
                #expect(save.progress == progress, "\(name) progress kept")
                #expect(save.progress.solved == progress.solved && save.progress.unaided == progress.unaided)
                #expect(save.progress.cards == progress.cards && save.progress.tutorialStep == progress.tutorialStep)
                #expect(save.progress.encoded() == Data(canonical.utf8), "\(name) progress bytes kept")
                #expect(save.level == levelID, "\(name) level")
                #expect(save.play == Self.startState(level), "\(name) play at the level's start offsets")
                #expect(save.play.offsets == level.startOffsets && save.play.movesSpent == 0)
                #expect(save.play.lastTick == 0 && save.play.status == .playing)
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
        let duplicate: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"gl-001\",\"gl-001\"],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let bad: [String: Any] = try Self.object(Data(duplicate.utf8))
        #expect(throws: (any Error).self) { _ = try GradientLocksmithSave.migrateOneToTwo(bad) }
        #expect(throws: (any Error).self) { _ = try Core.migrations.migrate(bad, from: 1) }
        // A progress whose unaided level is not solved fails the step too.
        let unaided: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0,"
            + "\"unaided\":[\"gl-002\"]}"
        let notSolved: [String: Any] = try Self.object(Data(unaided.utf8))
        #expect(throws: (any Error).self) { _ = try GradientLocksmithSave.migrateOneToTwo(notSolved) }
    }

    // MARK: - US2: malformed saves (T-015)

    @Test func malformedSavesAreRefusedWithTheirReasons() async throws {
        let catalog: GradientLocksmithGame.Catalog = try LockSaveStates.gameCatalog()
        let specs: [[String: Any]] = try Self.fixtureList("malformed")
        #expect(specs.count >= 10)
        var seen: Set<String> = []
        var names: Set<String> = []
        for spec in specs {
            let name: String = try #require(spec["name"] as? String)
            #expect(!names.contains(name), "\(name) is unique")
            names.insert(name)
            let refusalName: String = try #require(spec["refusal"] as? String)
            let value: String = (spec["value"] as? String) ?? ""
            let expected: LockSaveRefusal = try #require(Self.refusal(refusalName, value), "\(name) refusal")
            var data: Data
            if let raw = spec["raw"] as? String {
                data = Data(raw.utf8)
            } else {
                let base: String = try #require(spec["base"] as? String)
                let edits: [[String: Any]] = (spec["edits"] as? [[String: Any]]) ?? []
                let saved: Data = try await LockSaveStates.state(base).driver.core.save.encoded()
                var object: Any = try Self.object(saved)
                for edit in edits {
                    let op: String = try #require(edit["op"] as? String)
                    let path: [String] = try #require(edit["path"] as? [String])
                    object = try Self.edited(object, path: path[...], op: op, newValue: edit["value"])
                }
                data = try Self.serialized(object)
            }
            if let pad = spec["pad"] as? Int {
                #expect(pad > data.count, "\(name) pads upward")
                data.append(Data(repeating: 0x20, count: max(0, pad - data.count)))
                #expect(data.count == pad, "\(name) padded to \(pad) bytes")
            }
            switch Self.decoded(data, catalog) {
            case .success:
                Issue.record("\(name) was accepted")
            case .failure(let refusal):
                #expect(refusal == expected, "\(name): \(refusal.code)")
                #expect(refusal.code == "r03-g06.save." + refusalName, "\(name) code")
                seen.insert(refusalName)
            }
        }
        let reasons: Set<String> = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay",
                                    "statusMismatch", "badSolution", "badSettings"]
        #expect(seen == reasons, "one or more malformed saves per refusal reason")
    }

    @Test func theMalformedBasesHoldTheFactsTheirEditsAssume() async throws {
        // Counterexample 1: gl-002 at its start offsets does not open; a commit there is blocked, never solved.
        let two: GradientLocksmithLevel = try LockSaveStates.entry("gl-002").level
        let twoStatus: LockStatus = GradientLocksmithPlay.committedStatus(level: two, offsets: two.startOffsets,
                                                                          movesSpent: 0)
        #expect(twoStatus != .solved, "gl-002's start: \(twoStatus.canonicalText)")
        // Counterexample 2 (gl-041, S 7): wheel 0 fixed at 0; wheel 2 geared on free wheel 1 with sign +1.
        let fortyOne: GradientLocksmithLevel = try LockSaveStates.entry("gl-041").level
        #expect(fortyOne.sectors == 7 && fortyOne.wheels.count == 4)
        #expect(fortyOne.wheels[0].kind == .fixed && fortyOne.wheels[1].kind == .free)
        #expect(fortyOne.wheels[2].kind == .geared && fortyOne.wheels[2].driver == 1 && fortyOne.wheels[2].sign == 1)
        #expect(fortyOne.startOffsets.wheels == [0, 6, 2, 0], "the edits set wheel 0 to 1 and wheel 2 to 3")
        // gl-001: S 4 (offset 4 is out of range), budget 5, one pin at seam 0, spoke 0.
        let one: GradientLocksmithLevel = try LockSaveStates.entry("gl-001").level
        #expect(one.sectors == 4 && one.budget == 5 && one.pins.count == 1)
        #expect(one.pins[0].seam == 0 && one.pins[0].spoke == 0 && !one.certifiedImpossible)
        // The blocked-pin state's commit gives "blocked pinUnmet 0 0", so "blocked conflict 0 1" is a mismatch.
        let pin: GradientLocksmithSave = try await LockSaveStates.state("blocked-pin").driver.core.save
        let judged: LockStatus = GradientLocksmithPlay.committedStatus(level: one, offsets: pin.play.offsets,
                                                                       movesSpent: pin.play.movesSpent)
        #expect(judged == .blocked(.pinUnmet(seam: 0, spoke: 0)))
    }

    @Test func aKeptSolutionAboveSixtyFourActionsIsRefusedStrictlyAndDroppedOnReconcile() async throws {
        let catalog: GradientLocksmithGame.Catalog = try LockSaveStates.gameCatalog()
        // 32 pairs of wheel-1 turns (+1, −1), the witness turn and a commit: 66 actions (over the budget too).
        var long: [Any] = []
        var tick: Int = 1
        for _ in 0..<32 {
            long.append(["turn": ["control": "wheel.1", "direction": 1, "tick": tick, "wheel": 1]])
            long.append(["turn": ["control": "wheel.1", "direction": -1, "tick": tick + 1, "wheel": 1]])
            tick += 2
        }
        long.append(["turn": ["control": "wheel.1", "direction": 1, "tick": tick, "wheel": 1]])
        long.append(["commit": ["control": "commit", "tick": tick + 1]])
        #expect(long.count == 66)
        let longData: Data = try await Self.editedSave("gl-001-solved", path: ["kept", "0", "actions"], value: long)
        #expect(Self.decoded(longData, catalog) == .failure(.badSolution("gl-001")), "66 actions")
        // A duplicate kept level is a bad solution.
        let solved: Any = try Self.object(try await LockSaveStates.state("gl-001-solved").driver.core.save.encoded())
        let solvedKept: [Any] = try #require((solved as? [String: Any])?["kept"] as? [Any])
        let twice: Data = try Self.serialized(try Self.edited(solved, path: ["kept"], op: "set",
                                                              newValue: solvedKept + solvedKept))
        #expect(Self.decoded(twice, catalog) == .failure(.badSolution("gl-001")), "a duplicate kept level")
        // An unsorted kept list (the first two of mid-gl-081's 80 swapped) is a bad solution.
        let mid: Any = try Self.object(try await LockSaveStates.state("mid-gl-081").driver.core.save.encoded())
        var midKept: [Any] = try #require((mid as? [String: Any])?["kept"] as? [Any])
        #expect(midKept.count >= 2)
        midKept.swapAt(0, 1)
        let unsorted: Data = try Self.serialized(try Self.edited(mid, path: ["kept"], op: "set", newValue: midKept))
        switch Self.decoded(unsorted, catalog) {
        case .failure(.badSolution): break
        case .failure(let refusal): Issue.record("an unsorted kept list gave \(refusal.code)")
        case .success: Issue.record("an unsorted kept list was accepted")
        }
        // The reconciling decode drops the bad entry instead and keeps the level solved.
        let reconciled: (save: GradientLocksmithSave, dropped: Int) =
            try GradientLocksmithSave.decodeReconciling(longData, catalog: catalog)
        #expect(reconciled.dropped == 1 && reconciled.save.kept.isEmpty)
        #expect(reconciled.save.progress.solved == ["gl-001"], "the level stays solved")
    }

    @Test func theSizeLimitIsCheckedOnRawBytes() async throws {
        let catalog: GradientLocksmithGame.Catalog = try LockSaveStates.gameCatalog()
        #expect(GradientLocksmithSave.maxBytes == 65_536)
        let save: GradientLocksmithSave = try await LockSaveStates.state("fresh").driver.core.save
        // A valid save padded with trailing spaces to exactly 64 KiB is accepted (edge case); one byte more is not.
        var exact: Data = save.encoded()
        exact.append(Data(repeating: 0x20, count: GradientLocksmithSave.maxBytes - exact.count))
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
        #expect(LockSaveRefusal.tooLarge.code == "r03-g06.save.tooLarge")
    }

    @Test func refusalCodesAreStable() {
        #expect(LockCodes.codePrefix == "r03-g06")
        let refusals: [LockSaveRefusal] = [.damaged, .tooLarge, .unknownLevel("gl-101"), .lockedLevel("gl-005"),
                                           .invalidPlay, .statusMismatch, .badSolution("gl-001"), .badSettings]
        let names: [String] = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                               "badSolution", "badSettings"]
        for index in 0..<refusals.count { #expect(refusals[index].code == "r03-g06.save." + names[index]) }
    }
}
