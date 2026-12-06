// BesselFountainSaveTests — feature R03-G07-08 tasks (agent F): T-R03G0708-009 and T-R03G0708-013
// (FR-R03G0708-001, 002, 003, 011; SC-R03G0708-001, 002, 003; US1, US2; spec Session 2026-12-06 Q1, Q3, Q5;
// counterexamples 1 and 2; research D3, D4, D5, D10; data-model §BesselFountainSave; contracts/persistence.md).
// Written before the code it proves. Mirrors Gradient Locksmith's R03-G06-08 save tests.
// - The 12 saved states of US1 (research D10) are built by driving `BesselFountainExperienceCore` with its own
//   controls on the bundled catalog, never by writing settings: each state is a list of steps in
//   `Fixtures/save-fixtures.json` under `saves` (run n = the witnesses of bf-001 … bf-n played in order; open n; the
//   first m witness steps of a level; a control with values). They are: fresh (bf-001 start); mid-level bf-081 after
//   its first 3 witness steps; bf-041 after its first 2 witness steps (the second the mode step of full slot 1);
//   bf-002 after its first witness step (−1); bf-084 after 4 witness steps; out of moves (bf-001, level steps of slot
//   0 by −1, +1, −1, +1, −1 and a commit: "failed noMovesLeft"); blocked by an unmet crown (bf-001, one step by −1
//   and a commit: "blocked crownUnmet 3"); blocked by a lid contact (the level the rule of spec Session Q3 finds:
//   bf-082, the first 9 of its 10 witness steps and a commit: "blocked lidContact 0 0"; the test searches the catalog
//   by the rule and prints `PROBE lid-state <id> <steps>`); solved (bf-021's witness and a commit); all 100 solved;
//   aided (hint.next three times on bf-021, then its witness steps, no commit); settings changed (tutorial off, clues
//   on). Each encodes canonically (keys exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly
//   `aided`, `lastTick`, `movesSpent`, `setting`, `status`; sorted, compact; `setting` as `[mode, level]` pairs in
//   slot order), decodes equal and re-encodes byte for byte; the SHA-256 of each save is printed
//   `PROBE save-digest <name> <hex>` and compared with `pinnedSaveDigests` (pinned after two agreeing host runs;
//   a "PIN" placeholder fails).
// - The 6 schema 1 progress fixtures of R03-G07-07 (copied into the fixture under `migrations`) migrate through the
//   core's `migrations` and through `BesselFountainSave.migrateOneToTwo` to schema 2 with every solved, unaided,
//   card and tutorial fact kept, the level `last` (or bf-001) at its start setting, unaided, default settings and no
//   kept solutions; a schema 3 save is refused as newer; a schema 1 progress that fails its own decode fails the step.
// - The malformed saves of the fixture (raw bodies, edits of built saves and a 131,073-byte padding) give their typed
//   refusals, one or more per refusal reason; the size limit (131,072, the game's own, research D1 L1) is checked on
//   the raw bytes.
// The shared builder (`FountainSaveStates`, `FountainCoreDriver`) is used by `BesselFountainExperienceCoreTests` too.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import BesselFountainCore
@testable import BesselFountainScene

/// Why building or reading a test state failed (a refused action is the shared `CoreDriverError.refused`).
enum FountainStateError: Error, Sendable {
    case missing(String)
    case unexpected(String)
}

/// A core and the tick of the next action (the shared `CoreDriver`).
typealias FountainCoreDriver = CoreDriver<BesselFountainExperienceCore>

/// The game's own steps on the shared driver: witness steps and solves sent as core controls.
extension CoreDriver where Core == BesselFountainExperienceCore {
    /// Sends one catalog move as its core control `fountain.step [slot, dial (0 mode, 1 level), direction]`.
    mutating func send(_ move: FountainMove) throws {
        try must("fountain.step", [Double(move.slot), FountainSaveStates.dialValue(move.dial),
                                   Double(move.direction)])
    }

    /// Sends the first `count` witness steps of `entry` on the open level (all of them when nil), without a commit.
    mutating func playWitnessSteps(_ entry: FountainCurriculumEntry, count: Int? = nil) throws {
        let steps: [FountainMove] = entry.steps
        let limit: Int = min(count ?? steps.count, steps.count)
        for index in 0..<limit { try send(steps[index]) }
    }

    /// Opens the level of `entry`, plays its witness steps and commits; throws unless the play ends solved.
    mutating func solve(_ entry: FountainCurriculumEntry) throws {
        try must("level.open", [Double(entry.index + 1)])
        try playWitnessSteps(entry)
        try must("play.commit")
        guard core.save.play.status == .solved else {
            throw FountainStateError.unexpected("\(entry.level.id) ended \(core.save.play.status.canonicalText)")
        }
    }
}

/// One step of a saved state's recipe in the fixture (exactly one of the groups is set).
struct FountainSaveStep: Decodable, Sendable {
    /// The witness run through level `run` (first step only; 0 is a fresh prepare).
    let run: Int?
    /// `level.open` of this level number.
    let open: Int?
    /// The level number whose first `count` witness steps are sent (all of them when `count` is nil).
    let witness: Int?
    /// The number of witness steps sent.
    let count: Int?
    /// A core control sent with `values`.
    let control: String?
    /// The control's values.
    let values: [Double]?
}

/// One named saved state of the fixture: its recipe and its expected facts.
struct FountainSaveSpec: Decodable, Sendable {
    /// The state's name.
    let name: String
    /// What the recipe does.
    let description: String
    /// True for a base of the malformed saves beyond the 12 states.
    let extra: Bool
    /// The recipe.
    let steps: [FountainSaveStep]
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
struct FountainSaveFixture: Decodable, Sendable {
    /// The saved states in build order.
    let saves: [FountainSaveSpec]
}

/// One named saved state.
struct FountainNamedState: Sendable {
    /// The state's name, used in the probes and the pinned digests.
    let name: String
    /// Its fixture entry.
    let spec: FountainSaveSpec
    /// The driver holding the core in that state.
    let driver: FountainCoreDriver
}

/// The 12 saved states of US1 and the three malformed-save bases, built once per process by driving the core on the
/// bundled catalog along one witness run.
enum FountainSaveStates {
    /// The experience id used as the digest builder's domain (the engine's convention).
    static let experienceID: String = "r03-g07.bessel-fountain"
    /// The placeholder of a digest the lead has not pinned yet (compared only once replaced by 64 hex digits).
    static let unpinned: String = "PIN"
    /// The names of the 12 states, in build order.
    static let names: [String] = ["fresh", "mid-bf-081", "bf-041-mode-step", "bf-002-first-step", "mid-bf-084",
                                  "out-of-moves", "blocked-crown", "blocked-lid", "solved", "all-100", "aided",
                                  "settings-changed"]
    /// Bases of the malformed saves beyond the 12.
    static let extraNames: [String] = ["bf-001-solved", "bf-002-start", "bf-084-start"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<FountainCurriculum, FountainCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<FountainCurriculum, FountainCurriculumError> {
        do {
            return .success(try FountainCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum.
    static func catalog() throws -> FountainCurriculum {
        try loaded.get()
    }

    /// The catalog the save decodes against (the game's own cache).
    static func gameCatalog() throws -> BesselFountainGame.Catalog {
        try BesselFountainGame.loadCatalog()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> FountainCurriculumEntry {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        throw FountainStateError.missing("level \(id)")
    }

    /// The catalog entry of level `number` (1 … 100).
    static func entry(number: Int) throws -> FountainCurriculumEntry {
        try entry(id(number))
    }

    /// The id of level `number`: "bf-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "bf-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The core control value of `dial`: 0 for the mode dial, 1 for the level dial (research D6).
    static func dialValue(_ dial: FountainDial) -> Double {
        dial == .mode ? 0 : 1
    }

    /// `moves` as play actions on ticks `firstTick` … with their canonical controls ("slot.<s>.<dial>").
    static func stepActions(_ moves: [FountainMove], firstTick: Int = 1) -> [BesselFountainAction] {
        var result: [BesselFountainAction] = []
        var tick: Int = firstTick
        for move in moves {
            result.append(.step(slot: move.slot, dial: move.dial, direction: move.direction,
                                control: BesselFountainAction.controlID(slot: move.slot, dial: move.dial),
                                tick: tick))
            tick += 1
        }
        return result
    }

    /// The witness of `entry` as play actions: its steps on ticks 1 … n, then the commit at n + 1 (the form a kept
    /// solution of the witness has).
    static func witnessActions(_ entry: FountainCurriculumEntry) -> [BesselFountainAction] {
        var result: [BesselFountainAction] = stepActions(entry.steps)
        result.append(.commit(control: "commit", tick: entry.steps.count + 1))
        return result
    }

    /// The setting a fresh play of `level` reaches after `moves` (the play's own step rule); throws on a refusal.
    static func setting(after moves: [FountainMove], on level: BesselFountainLevel) throws -> FountainSetting {
        var setting: FountainSetting = level.startSetting
        for move in moves {
            setting = try BesselFountainPlay.stepped(level, setting: setting, slot: move.slot, dial: move.dial,
                                                     direction: move.direction).get()
        }
        return setting
    }

    /// `setting` as `[mode, level]` pairs in slot order (the save's form, research D4).
    static func pairs(_ setting: FountainSetting) -> [[Int]] {
        var result: [[Int]] = []
        for term in setting.slots { result.append([term.mode, term.level]) }
        return result
    }

    /// The state digest of `core` as the engine computes it (domain the experience id): the shared
    /// `CoreDriver.digest(_:domain:)`.
    static func digest(_ core: BesselFountainExperienceCore) throws -> String {
        try FountainCoreDriver.digest(core, domain: experienceID)
    }

    /// The bytes of Fixtures/save-fixtures.json in the test bundle.
    static func fixtureData() throws -> Data {
        guard let url = Bundle.module.url(forResource: "save-fixtures", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            throw FountainStateError.missing("Fixtures/save-fixtures.json")
        }
        return try Data(contentsOf: url)
    }

    /// The fixture's saved-state specs in build order.
    static func specs() throws -> [FountainSaveSpec] {
        try JSONDecoder().decode(FountainSaveFixture.self, from: try fixtureData()).saves
    }

    /// The build, started once per process.
    static let built: Task<[FountainNamedState], any Error> = Task { () async throws -> [FountainNamedState] in
        try await build()
    }

    /// The 12 states in the order of `names`, then the extra bases in the order of `extraNames`.
    static func everything() async throws -> [FountainNamedState] {
        try await built.value
    }

    /// The 12 states in the order of `names`.
    static func states() async throws -> [FountainNamedState] {
        Array(try await everything().prefix(names.count))
    }

    /// The state or extra base named `name`.
    static func state(_ name: String) async throws -> FountainNamedState {
        for named in try await everything() where named.name == name { return named }
        throw FountainStateError.missing("state \(name)")
    }

    /// The core after the witness run through each level: index n holds the run through bf-n (0 is fresh).
    static func witnessRun() async throws -> [FountainCoreDriver] {
        var driver: FountainCoreDriver = FountainCoreDriver(
            core: try await BesselFountainExperienceCore.prepare(seed: 0))
        var runs: [FountainCoreDriver] = [driver]
        for entry in try catalog().entries {
            try driver.solve(entry)
            runs.append(driver)
        }
        return runs
    }

    /// Carries out one recipe step after the first.
    static func apply(_ step: FountainSaveStep, to driver: inout FountainCoreDriver) throws {
        if let number = step.open {
            try driver.must("level.open", [Double(number)])
        } else if let number = step.witness {
            try driver.playWitnessSteps(try entry(number: number), count: step.count)
        } else if let control = step.control {
            try driver.must(control, step.values ?? [])
        } else {
            throw FountainStateError.unexpected("a recipe step without open, witness or control")
        }
    }

    /// Builds every state of the fixture from the witness run (research D10) and checks the names.
    static func build() async throws -> [FountainNamedState] {
        let list: [FountainSaveSpec] = try specs()
        var specNames: [String] = []
        for spec in list { specNames.append(spec.name) }
        guard specNames == names + extraNames else {
            throw FountainStateError.unexpected("fixture saves \(specNames)")
        }
        let runs: [FountainCoreDriver] = try await witnessRun()
        var states: [FountainNamedState] = []
        for spec in list {
            guard let first = spec.steps.first, let through = first.run, through >= 0, through < runs.count else {
                throw FountainStateError.unexpected("\(spec.name) does not start with a run")
            }
            var driver: FountainCoreDriver = runs[through]
            for step in spec.steps.dropFirst() { try apply(step, to: &driver) }
            states.append(FountainNamedState(name: spec.name, spec: spec, driver: driver))
        }
        return states
    }

    /// The lid-contact state of spec Session 2026-12-06 Q3: the first catalog level, in catalog order, whose witness
    /// minus its last step, then a commit, judges `blocked lidContact`; else the first level where, after its whole
    /// witness, one more accepted level step (slots in order, +1 before −1), then a commit, does. Returns the level
    /// id and the steps, or nil.
    static func lidRule() throws -> (id: String, steps: [FountainMove])? {
        let entries: [FountainCurriculumEntry] = try catalog().entries
        for entry in entries where !entry.steps.isEmpty {
            let steps: [FountainMove] = Array(entry.steps.dropLast())
            if judgesLid(entry.level, steps) { return (id: entry.level.id, steps: steps) }
        }
        let directions: [Int] = [1, -1]
        for entry in entries {
            for slot in 0..<entry.level.slots.count {
                for direction in directions {
                    let steps: [FountainMove] = entry.steps + [FountainMove(slot: slot, dial: .level,
                                                                            direction: direction)]
                    if judgesLid(entry.level, steps) { return (id: entry.level.id, steps: steps) }
                }
            }
        }
        return nil
    }

    /// Whether a fresh play of `level` after `steps` and a commit is blocked by a lid contact (a refused step fails
    /// it).
    static func judgesLid(_ level: BesselFountainLevel, _ steps: [FountainMove]) -> Bool {
        var play: BesselFountainPlay = BesselFountainPlay(level: level)
        for action in stepActions(steps) {
            guard case .success = play.apply(action) else { return false }
        }
        guard case .success(let state) = play.apply(.commit(control: "commit", tick: steps.count + 1)) else {
            return false
        }
        if case .blocked(.lidContact) = state.status { return true }
        return false
    }
}

@Suite struct BesselFountainSaveTests {
    typealias Core = BesselFountainExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The top-level keys of a save, sorted.
    static let saveKeys: [String] = ["kept", "level", "play", "progress", "settings"]
    /// The keys of a save's play object, sorted.
    static let playKeys: [String] = ["aided", "lastTick", "movesSpent", "setting", "status"]

    /// The pinned SHA-256 of each state's save bytes, from two agreeing host runs (every run prints
    /// `PROBE save-digest <name> <hex>`). `theDigestPinsAreWellFormed` fails on a "PIN" placeholder, so no comparison
    /// is skipped.
    static let pinnedSaveDigests: [String: String] = [
        "fresh":
            "d5806032830279e3911e965bff3492ab97b31edc003bca403d32da1d6f932a06",
        "mid-bf-081":
            "7188a2372b4404b22622bac4a738b8a55efaea38ddfb0adc95178f610af7a9ba",
        "bf-041-mode-step":
            "f53c5179477f0760603ef418851a4d86a28549e0b5f698bb584bb9f54fd3622f",
        "bf-002-first-step":
            "961de6b21c63fba884893502f52f8c232cc5aaefeba08ef7b959af02586909fa",
        "mid-bf-084":
            "30b452c4f4c9b20ef2052023ed5270e5847b52acab89c206499903ccf40e746e",
        "out-of-moves":
            "3d4cbfd501f52083462eee93a2f6273c2a2ebe3674770250bf55fa74a480281c",
        "blocked-crown":
            "de437c33733206999cb0d03a75d020567bf8a32e6f99e5c35111b63a40f3140e",
        "blocked-lid":
            "30d8528b42bf7da0b80ccc3b622f25a419e49efdf539cfd3306802bc359b15a2",
        "solved":
            "4b885797c534f789ab98aaa8749bf0ef22fcb200d58199d66163254f7dbe5c78",
        "all-100":
            "aa6d4a2be29e4ecbf9d5742387b2ecaeaf02e05ee7d6b246df6f9b741c7eddf1",
        "aided":
            "f33d334bf6cc8747b1481c3f24dbd746fb735d2dbc925c960c7c1f9a7f128766",
        "settings-changed":
            "32695d6a08bbd9e130c898e0938717288e737cbf8d4c74b51bf7c475062e9ae2",
    ]

    /// The fixture file, parsed on each use (a small file; a stored static would not be Sendable).
    static var fixture: Result<[String: Any], FountainStateError> { loadFixture() }

    /// Loads Fixtures/save-fixtures.json from the test bundle as a plain JSON object.
    static func loadFixture() -> Result<[String: Any], FountainStateError> {
        do {
            let data: Data = try FountainSaveStates.fixtureData()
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
            throw FountainStateError.missing("fixture \(key)")
        }
        return list
    }

    /// Decodes `data` against the catalog (strict decode).
    static func decoded(_ data: Data,
                        _ catalog: BesselFountainGame.Catalog) -> Result<BesselFountainSave, FountainSaveRefusal> {
        do {
            return .success(try BesselFountainSave.decode(data, catalog: catalog))
        } catch {
            return .failure(error)
        }
    }

    /// The refusal a fixture names, or nil for an unknown name.
    static func refusal(_ name: String, _ value: String) -> FountainSaveRefusal? {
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
        throw FountainStateError.missing("edit path \(Array(path))")
    }

    /// The JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw FountainStateError.unexpected("not a JSON object")
        }
        return object
    }

    /// `object` as compact JSON with sorted keys.
    static func serialized(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
    }

    /// The encoded save of state `name`, parsed, edited at `path` to `value` and re-serialized.
    static func editedSave(_ name: String, path: [String], value: Any) async throws -> Data {
        let base: Any = try object(try await FountainSaveStates.state(name).driver.core.save.encoded())
        return try serialized(try edited(base, path: path[...], op: "set", newValue: value))
    }

    /// The start play state of `level` (its start setting, tick 0, no move, playing).
    static func startState(_ level: BesselFountainLevel) -> BesselFountainState {
        BesselFountainPlay(level: level).state
    }

    // MARK: - US1: the 12 states (T-009)

    /// One case per state: the time allowance applies to each case.
    @Test(arguments: FountainSaveStates.names)
    func twelveStatesEncodeCanonicallyAndRoundTrip(_ name: String) async throws {
        let catalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
        #expect(try await FountainSaveStates.states().count == 12)
        #expect(BesselFountainSave.schema == 2 && BesselFountainSave.maxBytes == 131_072)
        #expect(BesselFountainGame.maxSaveBytes == 131_072, "the game's own limit (research D1 L1, D8)")
        #expect(BesselFountainSave.keys == Set(Self.saveKeys))
        #expect(BesselFountainGame.playKeys == Set(Self.playKeys))
        let named: FountainNamedState = try await FountainSaveStates.state(name)
        let save: BesselFountainSave = named.driver.core.save
        let data: Data = save.encoded()
        #expect(data.count <= BesselFountainSave.maxBytes, "\(name) size \(data.count)")
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text.hasPrefix("{\"kept\":["), "\(name) starts with the first sorted key")
        #expect(!text.contains("\n") && !text.contains(": "), "\(name) is compact")
        let object: [String: Any] = try Self.object(data)
        #expect(object.keys.sorted() == Self.saveKeys, "\(name) keys")
        let play: [String: Any] = try #require(object["play"] as? [String: Any])
        #expect(play.keys.sorted() == Self.playKeys, "\(name) play keys")
        #expect((play["aided"] as? Bool) == save.aided, "\(name) play.aided")
        #expect((play["status"] as? String) == save.play.status.canonicalText, "\(name) canonical status text")
        let expectedPairs: [[Int]] = FountainSaveStates.pairs(save.play.setting)
        #expect((play["setting"] as? [[Int]]) == expectedPairs, "\(name) setting as [mode, level] in slot order")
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
        // Every pin is filled (a placeholder fails the pins test) and must match.
        let pinned: String = Self.pinnedSaveDigests[name] ?? FountainSaveStates.unpinned
        if pinned != FountainSaveStates.unpinned { #expect(pinned == hex, "\(name) pinned save digest") }
    }

    @Test func theDigestPinsAreWellFormed() {
        var placeholders: [String] = []
        for name in FountainSaveStates.names {
            let pin: String = Self.pinnedSaveDigests[name] ?? ""
            if pin == FountainSaveStates.unpinned {
                placeholders.append(name)
                Issue.record("\(name) is not pinned")
            } else {
                #expect(pin.count == 64 && pin.allSatisfy(\.isHexDigit), "\(name) pin is 64 hex digits")
            }
        }
        #expect(Self.pinnedSaveDigests.count == FountainSaveStates.names.count, "one pin slot per state")
        // Every state is pinned (two agreeing host runs, 2026-12-06); a placeholder fails, so nothing is skipped.
        print("PROBE save-digest-pins placeholders=\(placeholders.count) \(placeholders.joined(separator: ","))")
    }

    @Test func theStatesHoldTheirFixtureFacts() async throws {
        for named in try await FountainSaveStates.everything() {
            let save: BesselFountainSave = named.driver.core.save
            let spec: FountainSaveSpec = named.spec
            #expect(save.level == spec.level, "\(named.name) level")
            #expect(save.play.status.canonicalText == spec.status, "\(named.name): \(save.play.status.canonicalText)")
            #expect(save.play.movesSpent == spec.moves, "\(named.name) moves")
            #expect(save.progress.solved.count == spec.solved, "\(named.name) solved")
            #expect(save.kept.count == spec.solved, "\(named.name): one kept solution per witness solve")
            let level: BesselFountainLevel = try FountainSaveStates.entry(save.level).level
            #expect(save.play.movesSpent <= level.budget, "\(named.name) within the budget")
            #expect(save.play.setting.slots.count == level.slots.count, "\(named.name) one term per slot")
            #expect(save.play.levelFingerprint == level.fingerprint, "\(named.name) level fingerprint")
            #expect(FountainStatus(canonicalText: spec.status) == save.play.status, "\(named.name) status parses")
            #expect(BesselFountainPlay.restoreCheck(level: level, state: save.play) == .valid,
                    "\(named.name) passes the restore check")
        }
    }

    @Test func theStatesHoldTheirFacts() async throws {
        let first: FountainCurriculumEntry = try FountainSaveStates.entry("bf-001")
        let one: BesselFountainLevel = first.level
        let fresh: BesselFountainSave = try await FountainSaveStates.state("fresh").driver.core.save
        #expect(fresh.level == "bf-001" && fresh.play == Self.startState(one) && !fresh.aided)
        #expect(fresh.progress.solved.isEmpty && fresh.progress.unaided.isEmpty && fresh.progress.cards.isEmpty)
        #expect(fresh.kept.isEmpty && fresh.settings == GuideSettings.standard)
        // bf-001 (the catalog): R 8, one amplitude slot at mode 1, level 0; L 1, P 1, budget 5; witness level +1.
        #expect(one.rings == 8 && one.slots.count == 1 && one.limit == 1 && one.pump == 1 && one.budget == 5)
        #expect(one.slots[0].kind == .amplitude && one.slots[0].mode == 1 && one.slots[0].level == 0)
        #expect(first.steps == [FountainMove(slot: 0, dial: .level, direction: 1)])
        // Mid-level bf-081: the first 3 witness steps, in order.
        let eightyOne: FountainCurriculumEntry = try FountainSaveStates.entry("bf-081")
        let mid: BesselFountainSave = try await FountainSaveStates.state("mid-bf-081").driver.core.save
        let midSetting: FountainSetting = try FountainSaveStates.setting(after: Array(eightyOne.steps.prefix(3)),
                                                                         on: eightyOne.level)
        #expect(mid.play.setting == midSetting, "the first 3 witness steps of bf-081")
        #expect(mid.play.movesSpent == 3 && mid.play.status == .playing && !mid.aided)
        #expect(mid.progress.solved.count == 80 && mid.kept.count == 80)
        // bf-041: the second witness step is the mode step of full slot 1 (modes [2, 4], from 4 it wraps to 2).
        let fortyOne: FountainCurriculumEntry = try FountainSaveStates.entry("bf-041")
        let moded: BesselFountainSave = try await FountainSaveStates.state("bf-041-mode-step").driver.core.save
        #expect(fortyOne.steps.count >= 2 && fortyOne.steps[1].dial == .mode, "bf-041's second witness step")
        #expect(fortyOne.level.slots[1].kind == .full)
        let start41: FountainSetting = fortyOne.level.startSetting
        #expect(moded.play.setting.slots[1].mode != start41.slots[1].mode, "the mode dial moved")
        #expect(moded.play.setting.slots[1].level == start41.slots[1].level, "a mode step keeps the level")
        #expect(moded.play.setting == (try FountainSaveStates.setting(after: Array(fortyOne.steps.prefix(2)),
                                                                      on: fortyOne.level)))
        #expect(FountainSaveStates.pairs(moded.play.setting) == [[1, 0], [2, 1]], "the catalog checked 2026-12-06")
        // bf-002: the first witness step has direction −1.
        let two: FountainCurriculumEntry = try FountainSaveStates.entry("bf-002")
        let back: BesselFountainSave = try await FountainSaveStates.state("bf-002-first-step").driver.core.save
        #expect(two.steps.first?.direction == -1)
        #expect(back.play.setting == (try FountainSaveStates.setting(after: Array(two.steps.prefix(1)),
                                                                     on: two.level)))
        #expect(back.level == "bf-002" && back.play.movesSpent == 1)
        // bf-084 after 4 witness steps; its fixed slot 2 keeps its start term.
        let eightyFour: FountainCurriculumEntry = try FountainSaveStates.entry("bf-084")
        let deep: BesselFountainSave = try await FountainSaveStates.state("mid-bf-084").driver.core.save
        #expect(eightyFour.steps.count >= 4 && eightyFour.level.slots[2].kind == .fixed)
        #expect(deep.play.setting == (try FountainSaveStates.setting(after: Array(eightyFour.steps.prefix(4)),
                                                                     on: eightyFour.level)))
        #expect(deep.play.setting.slots[2] == eightyFour.level.startSetting.slots[2], "the fixed slot is untouched")
        // Out of moves: level −1 with 5 of 5 moves; the commit fails.
        let out: BesselFountainSave = try await FountainSaveStates.state("out-of-moves").driver.core.save
        #expect(out.play.status == .failed(.noMovesLeft) && out.play.movesSpent == one.budget)
        #expect(FountainSaveStates.pairs(out.play.setting) == [[1, -1]])
        // Blocked by an unmet crown: one step by −1, then a commit.
        let crown: BesselFountainSave = try await FountainSaveStates.state("blocked-crown").driver.core.save
        #expect(crown.play.status == .blocked(.crownUnmet(ring: 3)) && crown.play.movesSpent == 1)
        // Blocked by a lid contact: the level the rule of spec Session Q3 finds.
        let lid: BesselFountainSave = try await FountainSaveStates.state("blocked-lid").driver.core.save
        if case .blocked(.lidContact) = lid.play.status {} else {
            Issue.record("the lid state is \(lid.play.status.canonicalText)")
        }
        #expect(lid.play.movesSpent < (try FountainSaveStates.entry(lid.level).level.budget))
        // Solved: bf-021's witness and a commit, kept with ticks 1 … n and a commit last.
        let twentyOne: FountainCurriculumEntry = try FountainSaveStates.entry("bf-021")
        let solved: BesselFountainSave = try await FountainSaveStates.state("solved").driver.core.save
        #expect(solved.play.status == .solved && solved.level == "bf-021")
        #expect(solved.progress.solved.count == 21 && solved.progress.unaided.contains("bf-021"))
        let kept: FountainKeptSolution = try #require(solved.kept.last)
        #expect(kept.level == "bf-021" && kept.actions == FountainSaveStates.witnessActions(twentyOne))
        #expect(kept.moves == twentyOne.steps.count)
        let all: BesselFountainSave = try await FountainSaveStates.state("all-100").driver.core.save
        #expect(all.progress.solved.count == 100 && all.kept.count == 100 && all.level == "bf-100")
        #expect(all.progress.unaided.count == 100)
        #expect(FountainLevelList(progress: all.progress).allSolved)
        var sortedLevels: [String] = []
        for solution in all.kept { sortedLevels.append(solution.level) }
        #expect(sortedLevels == sortedLevels.sorted(), "kept sorted by level")
        let aided: BesselFountainSave = try await FountainSaveStates.state("aided").driver.core.save
        #expect(aided.aided && aided.level == "bf-021" && aided.play.status == .playing)
        #expect(aided.play.setting == (try FountainSaveStates.setting(after: twentyOne.steps, on: twentyOne.level)))
        #expect(!aided.progress.solved.contains("bf-021"))
        let changed: BesselFountainSave = try await FountainSaveStates.state("settings-changed").driver.core.save
        #expect(!changed.settings.tutorial && changed.settings.clues == Choice.on)
        #expect(changed.play == fresh.play && changed.progress == fresh.progress)
    }

    @Test func theLidStateFollowsTheClarifiedRule() async throws {
        let found: (id: String, steps: [FountainMove]) = try #require(try FountainSaveStates.lidRule(),
                                                                      "neither rule of spec Session Q3 finds a level")
        var texts: [String] = []
        for move in found.steps { texts.append("\(move.slot):\(move.dial.rawValue):\(move.direction)") }
        print("PROBE lid-state \(found.id) \(found.steps.count) steps=\(texts.joined(separator: ","))")
        let named: FountainNamedState = try await FountainSaveStates.state("blocked-lid")
        let save: BesselFountainSave = named.driver.core.save
        #expect(save.level == found.id, "the fixture's lid level is the rule's: \(found.id)")
        #expect(save.play.movesSpent == found.steps.count, "the fixture's lid steps are the rule's")
        let level: BesselFountainLevel = try FountainSaveStates.entry(found.id).level
        #expect(save.play.setting == (try FountainSaveStates.setting(after: found.steps, on: level)))
        let committed: FountainStatus = BesselFountainPlay.committedStatus(level: level, setting: save.play.setting,
                                                                           movesSpent: save.play.movesSpent)
        #expect(save.play.status == committed)
    }

    @Test func theFixtureNamesTheStates() throws {
        let specs: [FountainSaveSpec] = try FountainSaveStates.specs()
        var names: [String] = []
        var extras: [String] = []
        for spec in specs {
            #expect(spec.steps.first?.run != nil, "\(spec.name) starts with a run")
            if spec.extra { extras.append(spec.name) } else { names.append(spec.name) }
        }
        #expect(names == FountainSaveStates.names && extras == FountainSaveStates.extraNames)
    }

    // MARK: - US2: migration (T-013)

    @Test func schemaOneProgressMigratesToSchemaTwo() throws {
        let catalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
        let fixtures: [[String: Any]] = try Self.fixtureList("migrations")
        #expect(fixtures.count == 6)
        #expect(Core.migrations.currentVersion == 2 && BesselFountainSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        for spec in fixtures {
            let name: String = try #require(spec["name"] as? String)
            let canonical: String = try #require(spec["canonical"] as? String)
            let progress: FountainProgress = try FountainProgress.decode(Data(canonical.utf8))
            let pinned: String = try #require(spec["sha256"] as? String)
            #expect(progress.digest == pinned, "\(name): the copied fixture is the R03-G07-07 one")
            let input: [String: Any] = try Self.object(Data(canonical.utf8))
            let chained: [String: Any] = try Core.migrations.migrate(input, from: 1)
            let direct: [String: Any] = try BesselFountainSave.migrateOneToTwo(input)
            let data: Data = try Self.serialized(chained)
            #expect(data == (try Self.serialized(direct)), "\(name): the chain runs the one step")
            switch Self.decoded(data, catalog) {
            case .success(let save):
                let levelID: String = progress.last ?? "bf-001"
                let level: BesselFountainLevel = try FountainSaveStates.entry(levelID).level
                #expect(save.progress == progress, "\(name) progress kept")
                #expect(save.progress.solved == progress.solved && save.progress.unaided == progress.unaided)
                #expect(save.progress.cards == progress.cards && save.progress.tutorialStep == progress.tutorialStep)
                #expect(save.progress.encoded() == Data(canonical.utf8), "\(name) progress bytes kept")
                #expect(save.level == levelID, "\(name) level")
                #expect(save.play == Self.startState(level), "\(name) play at the level's start setting")
                #expect(save.play.setting == level.startSetting && save.play.movesSpent == 0)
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
        let duplicate: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"bf-001\",\"bf-001\"],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let bad: [String: Any] = try Self.object(Data(duplicate.utf8))
        #expect(throws: (any Error).self) { _ = try BesselFountainSave.migrateOneToTwo(bad) }
        #expect(throws: (any Error).self) { _ = try Core.migrations.migrate(bad, from: 1) }
        // A progress whose unaided level is not solved fails the step too.
        let unaided: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0,"
            + "\"unaided\":[\"bf-002\"]}"
        let notSolved: [String: Any] = try Self.object(Data(unaided.utf8))
        #expect(throws: (any Error).self) { _ = try BesselFountainSave.migrateOneToTwo(notSolved) }
        // A progress of another game's prefix fails the step.
        let foreign: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"gl-001\"],\"tutorialStep\":0,"
            + "\"unaided\":[]}"
        let other: [String: Any] = try Self.object(Data(foreign.utf8))
        #expect(throws: (any Error).self) { _ = try BesselFountainSave.migrateOneToTwo(other) }
    }

    // MARK: - US2: malformed saves (T-013)

    @Test func malformedSavesAreRefusedWithTheirReasons() async throws {
        let catalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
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
            let expected: FountainSaveRefusal = try #require(Self.refusal(refusalName, value), "\(name) refusal")
            var data: Data
            if let raw = spec["raw"] as? String {
                data = Data(raw.utf8)
            } else {
                let base: String = try #require(spec["base"] as? String)
                let edits: [[String: Any]] = (spec["edits"] as? [[String: Any]]) ?? []
                let saved: Data = try await FountainSaveStates.state(base).driver.core.save.encoded()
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
                #expect(refusal.code == "r03-g07.save." + refusalName, "\(name) code")
                seen.insert(refusalName)
            }
        }
        let reasons: Set<String> = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay",
                                    "statusMismatch", "badSolution", "badSettings"]
        #expect(seen == reasons, "one or more malformed saves per refusal reason")
        // The cases the task names (T-R03G0708-013) are all in the fixture.
        let named: [String] = ["too-large-131073-bytes", "extra-key", "missing-key", "locked-level",
                               "bad-settings-clues", "unknown-status-text", "non-string-status",
                               "setting-not-array", "setting-flat-integers", "setting-triple",
                               "counterexample-1-bf-002-solved", "counterexample-2-fixed-slot-turned",
                               "counterexample-2-over-pump"]
        for required in named { #expect(names.contains(required), "the fixture has \(required)") }
    }

    @Test func theMalformedBasesHoldTheFactsTheirEditsAssume() async throws {
        // Counterexample 1: bf-002 at its start setting does not rise; a commit there is blocked, never solved.
        let two: BesselFountainLevel = try FountainSaveStates.entry("bf-002").level
        let twoStatus: FountainStatus = BesselFountainPlay.committedStatus(level: two, setting: two.startSetting,
                                                                           movesSpent: 0)
        #expect(twoStatus != .solved, "bf-002's start: \(twoStatus.canonicalText)")
        #expect(FountainSaveStates.pairs(two.startSetting) == [[2, 1]])
        // Counterexample 2 (bf-084): slot 0 full (modes [1, 3]) at [3, 0]; slot 1 amplitude at [4, 0]; slot 2 fixed
        // at [2, 1]; slot 3 amplitude at [2, -1]; L 2, P 6, budget 7.
        let eightyFour: BesselFountainLevel = try FountainSaveStates.entry("bf-084").level
        #expect(eightyFour.slots.count == 4 && eightyFour.limit == 2 && eightyFour.pump == 6)
        #expect(eightyFour.budget == 7)
        #expect(eightyFour.slots[0].kind == .full && eightyFour.slots[0].modes == [1, 3])
        #expect(eightyFour.slots[1].kind == .amplitude && eightyFour.slots[2].kind == .fixed)
        #expect(eightyFour.slots[3].kind == .amplitude)
        #expect(FountainSaveStates.pairs(eightyFour.startSetting) == [[3, 0], [4, 0], [2, 1], [2, -1]],
                "the edits set slot 2 to level 0, slot 0 to mode 2, slot 1 to level 3, or the levels to Σ 7")
        // The over-pump edit: each level within ±2, Σ |level| = 7 over the pump of 6.
        let overPump: [DrumTerm] = [DrumTerm(mode: 3, level: 2), DrumTerm(mode: 4, level: 2),
                                    DrumTerm(mode: 2, level: 1), DrumTerm(mode: 2, level: -2)]
        var total: Int = 0
        for term in overPump {
            #expect(abs(term.level) <= eightyFour.limit)
            total += abs(term.level)
        }
        #expect(total == 7 && total > eightyFour.pump)
        // bf-001: one crown at ring 3, no lids, budget 5, not certified impossible.
        let one: BesselFountainLevel = try FountainSaveStates.entry("bf-001").level
        #expect(one.budget == 5 && one.crowns.count == 1 && one.crowns[0].ring == 3 && one.lids.isEmpty)
        #expect(!one.certifiedImpossible)
        // The blocked-crown state's commit gives "blocked crownUnmet 3", so a lid contact there is a mismatch.
        let crown: BesselFountainSave = try await FountainSaveStates.state("blocked-crown").driver.core.save
        let judged: FountainStatus = BesselFountainPlay.committedStatus(level: one, setting: crown.play.setting,
                                                                        movesSpent: crown.play.movesSpent)
        #expect(judged == .blocked(.crownUnmet(ring: 3)))
        // The lid state's level has fewer than 4 lids, so "blocked lidContact 3 0" names a lid it lacks.
        let lidLevel: String = try await FountainSaveStates.state("blocked-lid").driver.core.save.level
        #expect(try FountainSaveStates.entry(lidLevel).level.lids.count < 4)
    }

    @Test func aKeptSolutionAboveSixtyFourActionsIsRefusedStrictlyAndDroppedOnReconcile() async throws {
        let catalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
        // 32 pairs of slot-0 level steps (−1, +1), the witness step and a commit: 66 actions (over the budget too).
        var long: [Any] = []
        var tick: Int = 1
        for _ in 0..<32 {
            long.append(["step": ["control": "slot.0.level", "dial": "level", "direction": -1, "slot": 0,
                                  "tick": tick]])
            long.append(["step": ["control": "slot.0.level", "dial": "level", "direction": 1, "slot": 0,
                                  "tick": tick + 1]])
            tick += 2
        }
        long.append(["step": ["control": "slot.0.level", "dial": "level", "direction": 1, "slot": 0, "tick": tick]])
        long.append(["commit": ["control": "commit", "tick": tick + 1]])
        #expect(long.count == 66)
        let longData: Data = try await Self.editedSave("bf-001-solved", path: ["kept", "0", "actions"], value: long)
        #expect(Self.decoded(longData, catalog) == .failure(.badSolution("bf-001")), "66 actions")
        // A duplicate kept level is a bad solution.
        let solved: Any = try Self.object(try await FountainSaveStates.state("bf-001-solved").driver.core.save
            .encoded())
        let solvedKept: [Any] = try #require((solved as? [String: Any])?["kept"] as? [Any])
        let twice: Data = try Self.serialized(try Self.edited(solved, path: ["kept"], op: "set",
                                                              newValue: solvedKept + solvedKept))
        #expect(Self.decoded(twice, catalog) == .failure(.badSolution("bf-001")), "a duplicate kept level")
        // An unsorted kept list (the first two of mid-bf-081's 80 swapped) is a bad solution.
        let mid: Any = try Self.object(try await FountainSaveStates.state("mid-bf-081").driver.core.save.encoded())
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
        let reconciled: (save: BesselFountainSave, dropped: Int) =
            try BesselFountainSave.decodeReconciling(longData, catalog: catalog)
        #expect(reconciled.dropped == 1 && reconciled.save.kept.isEmpty)
        #expect(reconciled.save.progress.solved == ["bf-001"], "the level stays solved")
    }

    @Test func counterexampleThreeIsDroppedOnReconcile() async throws {
        // Counterexample 3: a kept solution for bf-001 that is bf-041's witness: its mode step of slot 1 is refused
        // on bf-001's one-slot basin, so it is dropped on restore, the level stays solved and the count is 1.
        let catalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
        let fortyOne: FountainCurriculumEntry = try FountainSaveStates.entry("bf-041")
        var actions: [Any] = []
        for action in FountainSaveStates.witnessActions(fortyOne) {
            let encoded: Data = try JSONEncoder().encode(action)
            actions.append(try JSONSerialization.jsonObject(with: encoded))
        }
        var object: Any = try Self.object(try await FountainSaveStates.state("bf-001-solved").driver.core.save
            .encoded())
        object = try Self.edited(object, path: ["kept", "0", "actions"], op: "set", newValue: actions)
        object = try Self.edited(object, path: ["kept", "0", "moves"], op: "set", newValue: fortyOne.steps.count)
        let data: Data = try Self.serialized(object)
        #expect(Self.decoded(data, catalog) == .failure(.badSolution("bf-001")))
        let reconciled: (save: BesselFountainSave, dropped: Int) =
            try BesselFountainSave.decodeReconciling(data, catalog: catalog)
        #expect(reconciled.dropped == 1 && reconciled.save.kept.isEmpty)
        #expect(reconciled.save.progress.solved == ["bf-001"], "the level stays solved")
    }

    @Test func theSizeLimitIsCheckedOnRawBytes() async throws {
        let catalog: BesselFountainGame.Catalog = try FountainSaveStates.gameCatalog()
        #expect(BesselFountainSave.maxBytes == 131_072)
        let save: BesselFountainSave = try await FountainSaveStates.state("fresh").driver.core.save
        // Above the shared default of 65,536, a padded save is still accepted (the game's own limit, L1).
        var aboveDefault: Data = save.encoded()
        aboveDefault.append(Data(repeating: 0x20, count: 65_537 - aboveDefault.count))
        switch Self.decoded(aboveDefault, catalog) {
        case .success(let decoded): #expect(decoded == save)
        case .failure(let refusal): Issue.record("a save of 65,537 bytes was refused: \(refusal.code)")
        }
        // A valid save padded with trailing spaces to exactly 128 KiB is accepted (edge case); one byte more is not.
        var exact: Data = save.encoded()
        exact.append(Data(repeating: 0x20, count: BesselFountainSave.maxBytes - exact.count))
        #expect(exact.count == 131_072)
        switch Self.decoded(exact, catalog) {
        case .success(let decoded): #expect(decoded == save)
        case .failure(let refusal): Issue.record("a save of exactly 131,072 bytes was refused: \(refusal.code)")
        }
        var over: Data = exact
        over.append(0x20)
        #expect(over.count == 131_073)
        #expect(Self.decoded(over, catalog) == .failure(.tooLarge))
        // Too large is decided before parsing: 131,073 bytes of garbage are too large, not damaged.
        let garbage: Data = Data(repeating: 0x7B, count: 131_073)
        #expect(Self.decoded(garbage, catalog) == .failure(.tooLarge))
        #expect(FountainSaveRefusal.tooLarge.code == "r03-g07.save.tooLarge")
    }

    @Test func refusalCodesAreStable() {
        #expect(FountainCodes.codePrefix == "r03-g07")
        let refusals: [FountainSaveRefusal] = [.damaged, .tooLarge, .unknownLevel("bf-101"), .lockedLevel("bf-005"),
                                               .invalidPlay, .statusMismatch, .badSolution("bf-001"), .badSettings]
        let names: [String] = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                               "badSolution", "badSettings"]
        for index in 0..<refusals.count { #expect(refusals[index].code == "r03-g07.save." + names[index]) }
    }
}
