// PolarWaveglassSaveTests — feature R03-G09-08 tasks (agent F): T-R03G0908-010 and T-R03G0908-014
// (FR-R03G0908-001, 002, 003, 011; SC-R03G0908-001, 002, 003; US1, US2; spec Session 2026-12-22 Q1, Q3, Q5;
// counterexamples 1, 2, 4; research D3, D4, D5, D8, D10; data-model §PolarWaveglassSave; contracts/persistence.md).
// Written before the code it proves. Mirrors Phase Prism's R03-G08-08 save tests.
// - The 14 saved states of US1 (spec Session 2026-12-22 Q3) are built by driving `PolarWaveglassExperienceCore` with
//   its own controls on the bundled catalog, never by writing settings: each state is a list of steps in
//   `Fixtures/save-fixtures.json` under `saves` (run n = the witnesses of pw-001 … pw-n played in order; open n; the
//   first m witness steps of a level; the fixture's stray step; a control with values). They are: fresh (pw-001, no
//   action yet); mid-level pw-081 after the first 3 steps of its witness (lens 0 twist +1 three times); pw-021 after
//   its first witness step (lens 0 petals −1); pw-002 after its first witness step (lens 0 amplitude +1); pw-090
//   after 4 witness steps (4 lenses, 6 gates, 6 shards); out of moves (pw-001, lens 0 twist −1 six times: 6 of 6
//   moves, open); a missed gate (pw-001, twist −1 and a commit: "failedCommit gateMissed:0"); a crest outside its
//   window (pw-002's witness, amplitude +1 and a commit: "failedCommit crestOutsideWindow:0,144"); a crossed shard
//   (pw-022's witness, amplitude +1 and a commit: "failedCommit shardCrossed:0,16,22"); a stray crest (the fixture's
//   `stray` entry, the first of R03-G09-07's `firstStray` scan: pw-025's witness, lens 0 petals −1 and a commit:
//   "failedCommit strayCrest:1,135"); solved (pw-021's witness and a commit); all 100 solved; aided (hint.next three
//   times on pw-021, then its witness steps, no commit); settings changed (tutorial off, clues on). Each outcome kind
//   is asserted before its save is read. Each encodes canonically (keys exactly `kept`, `level`, `play`, `progress`,
//   `settings`; `play` exactly `aided`, `amplitudes`, `lastTick`, `moves`, `outcome`, `petals`, `twists`; sorted,
//   compact; the three lists integer arrays in lens order; the fresh state's `"lastTick":null`), decodes equal and
//   re-encodes byte for byte; the SHA-256 of each save is printed `PROBE save-digest <name> <hex>` and compared with
//   `pinnedSaveDigests` (pinned after two agreeing host runs; a "PIN" placeholder fails the pins test).
// - The 6 schema 1 progress fixtures of R03-G09-07 (copied into the fixture under `migrations`) migrate through the
//   core's `migrations` and through `PolarWaveglassSave.migrateOneToTwo` to schema 2 with every solved, unaided, card
//   and tutorial fact kept, the level `last` (or pw-001) at its start setting, `lastTick` null, unaided, default
//   settings and no kept solutions; a schema 3 save is refused as newer; a schema 1 progress that fails its own decode
//   fails the step.
// - The malformed saves of the fixture (raw bodies, edits of built saves and a 65,537-byte padding) give their typed
//   refusals, one or more per refusal reason, among them counterexamples 1, 2 and 4 of the spec, the parity cases
//   (pw-001 at twist 0 with 3 moves; pw-021 at its start with 1 move) and the last-tick cases; the size limit (the
//   shared 65,536; Polar Waveglass declares none, research D8) is checked on the raw bytes; the closed-form edges the
//   spec names valid (twist 23; pw-001 at twist 0 with 2 or 4 moves; pw-021 at its start with 3 moves; pw-081 at its
//   target with its witness's 9 moves, and with 10 through its odd amplitude ring; an open tick of moves − 1) decode.
// The shared builder (`PolarSaveStates`, `PolarCoreDriver`) is used by `PolarWaveglassExperienceCoreTests` too.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import PolarWaveglassCore
@testable import PolarWaveglassScene

/// Why building or reading a test state failed (a refused action is the shared `CoreDriverError.refused`).
enum PolarStateError: Error, Sendable {
    case missing(String)
    case unexpected(String)
}

/// A core and the tick of the next action (the shared `CoreDriver`).
typealias PolarCoreDriver = CoreDriver<PolarWaveglassExperienceCore>

/// The game's own steps on the shared driver: witness steps and solves sent as core controls.
extension CoreDriver where Core == PolarWaveglassExperienceCore {
    /// Sends one catalog move as its core control: `["lens<i>.<dial>", d]` as `polar.<dial> [i, d]` (research D6).
    mutating func send(_ move: PolarWaveglassPuzzle.Move) throws {
        try must(PolarSaveStates.control(move.variable), [Double(move.variable.lens), Double(move.direction)])
    }

    /// Sends the first `count` witness moves of `entry` on the open level (all of them when nil), without a commit.
    mutating func playWitnessMoves(_ entry: PolarCurriculumEntry, count: Int? = nil) throws {
        let moves: [PolarWaveglassPuzzle.Move] = entry.moves
        let limit: Int = min(count ?? moves.count, moves.count)
        for index in 0..<limit { try send(moves[index]) }
    }

    /// Opens the level of `entry`, plays its witness moves and commits; throws unless the play ends solved.
    mutating func solve(_ entry: PolarCurriculumEntry) throws {
        try must("level.open", [Double(entry.index + 1)])
        try playWitnessMoves(entry)
        try must("play.commit")
        guard core.save.play.outcome == .solved else {
            throw PolarStateError.unexpected("\(entry.level.id) ended \(core.save.play.outcome.canonicalText)")
        }
    }
}

/// One step of a saved state's recipe in the fixture (exactly one of the groups is set).
struct PolarSaveStep: Decodable, Sendable {
    /// The witness run through level `run` (first step only; 0 is a fresh prepare).
    let run: Int?
    /// `level.open` of this level number.
    let open: Int?
    /// The level number whose first `count` witness moves are sent (all of them when `count` is nil).
    let witness: Int?
    /// The number of witness moves sent.
    let count: Int?
    /// True: the fixture's `stray` step is sent.
    let stray: Bool?
    /// A core control sent with `values`.
    let control: String?
    /// The control's values.
    let values: [Double]?
}

/// One named saved state of the fixture: its recipe and its expected facts.
struct PolarSaveSpec: Decodable, Sendable {
    /// The state's name.
    let name: String
    /// What the recipe does.
    let description: String
    /// True for a base of the malformed saves beyond the 14 states.
    let extra: Bool
    /// The recipe.
    let steps: [PolarSaveStep]
    /// The open level id.
    let level: String
    /// The canonical outcome text of the play.
    let outcome: String
    /// The moves spent.
    let moves: Int
    /// The number of solved levels.
    let solved: Int
}

/// The stray-crest step of the fixture: the first `strayCrest` of R03-G09-07's `firstStray` scan, stored as data
/// (the CoreTests restore test checks it against the scan; SceneTests hold no copy of the scan).
struct PolarStrayStep: Decodable, Sendable {
    /// The level id.
    let level: String
    /// The play's control id "lens<i>.<dial>".
    let control: String
    /// The step's direction, ±1.
    let direction: Int
}

/// The part of the fixture the builder reads.
struct PolarSaveFixture: Decodable, Sendable {
    /// The stray-crest step.
    let stray: PolarStrayStep
    /// The saved states in build order.
    let saves: [PolarSaveSpec]
}

/// One named saved state.
struct PolarNamedState: Sendable {
    /// The state's name, used in the probes and the pinned digests.
    let name: String
    /// Its fixture entry.
    let spec: PolarSaveSpec
    /// The driver holding the core in that state.
    let driver: PolarCoreDriver
}

/// The 14 saved states of US1 and the five malformed-save bases, built once per process by driving the core on the
/// bundled catalog along one witness run.
enum PolarSaveStates {
    /// The experience id used as the digest builder's domain (the engine's convention).
    static let experienceID: String = "r03-g09.polar-waveglass"
    /// The placeholder of a digest the lead has not pinned yet (compared only once replaced by 64 hex digits).
    static let unpinned: String = "PIN"
    /// The names of the 14 states, in build order.
    static let names: [String] = ["fresh", "mid-pw-081", "pw-021-petal", "pw-002-amplitude", "mid-pw-090",
                                  "out-of-moves", "failed-gate", "failed-crest", "failed-shard", "failed-stray",
                                  "solved", "all-100", "aided", "settings-changed"]
    /// Bases of the malformed saves beyond the 14.
    static let extraNames: [String] = ["pw-001-solved", "pw-002-start", "pw-021-start", "pw-041-start",
                                       "pw-081-start"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PolarCurriculum, PolarCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PolarCurriculum, PolarCurriculumError> {
        do {
            return .success(try PolarCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum.
    static func catalog() throws -> PolarCurriculum {
        try loaded.get()
    }

    /// The catalog the save decodes against (the game's own cache).
    static func gameCatalog() throws -> PolarWaveglassGame.Catalog {
        try PolarWaveglassGame.loadCatalog()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> PolarCurriculumEntry {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        throw PolarStateError.missing("level \(id)")
    }

    /// The catalog entry of level `number` (1 … 100).
    static func entry(number: Int) throws -> PolarCurriculumEntry {
        try entry(id(number))
    }

    /// The id of level `number`: "pw-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "pw-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The core control of `variable`'s dial: `polar.petals`, `polar.amplitude` or `polar.twist` (research D6).
    static func control(_ variable: PolarVariable) -> String {
        "polar." + variable.dial.rawValue
    }

    /// The play action of `move` at `tick`.
    static func action(_ move: PolarWaveglassPuzzle.Move, tick: Int) -> PolarWaveglassAction {
        .step(control: move.variable.controlID, direction: move.direction, tick: tick)
    }

    /// `moves` as play actions on ticks `firstTick` ….
    static func moveActions(_ moves: [PolarWaveglassPuzzle.Move], firstTick: Int = 1) -> [PolarWaveglassAction] {
        var result: [PolarWaveglassAction] = []
        var tick: Int = firstTick
        for move in moves {
            result.append(action(move, tick: tick))
            tick += 1
        }
        return result
    }

    /// The witness of `entry` as play actions: its moves on ticks 1 … n, then the commit at n + 1 (the form a kept
    /// solution of the witness has).
    static func witnessActions(_ entry: PolarCurriculumEntry) -> [PolarWaveglassAction] {
        var result: [PolarWaveglassAction] = moveActions(entry.moves)
        result.append(.commit(tick: entry.moves.count + 1))
        return result
    }

    /// The setting a fresh play of `level` reaches after `moves` (the rim's own step rule); throws on a refusal.
    static func setting(after moves: [PolarWaveglassPuzzle.Move],
                        on level: PolarWaveglassLevel) throws -> PolarSetting {
        var setting: PolarSetting = level.startSetting
        for move in moves {
            guard let next = PolarWaveglassRim.stepped(level, setting, variable: move.variable,
                                                       direction: move.direction) else {
                throw PolarStateError.unexpected("\(level.id) refuses \(move.variable.controlID) by \(move.direction)")
            }
            setting = next
        }
        return setting
    }

    /// The state digest of `core` as the engine computes it (domain the experience id): the shared
    /// `CoreDriver.digest(_:domain:)`.
    static func digest(_ core: PolarWaveglassExperienceCore) throws -> String {
        try PolarCoreDriver.digest(core, domain: experienceID)
    }

    /// The bytes of Fixtures/save-fixtures.json in the test bundle.
    static func fixtureData() throws -> Data {
        guard let url = Bundle.module.url(forResource: "save-fixtures", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            throw PolarStateError.missing("Fixtures/save-fixtures.json")
        }
        return try Data(contentsOf: url)
    }

    /// The fixture's part the builder reads.
    static func fixture() throws -> PolarSaveFixture {
        try JSONDecoder().decode(PolarSaveFixture.self, from: try fixtureData())
    }

    /// The fixture's saved-state specs in build order.
    static func specs() throws -> [PolarSaveSpec] {
        try fixture().saves
    }

    /// The fixture's stray-crest step.
    static func stray() throws -> PolarStrayStep {
        try fixture().stray
    }

    /// The build, started once per process.
    static let built: Task<[PolarNamedState], any Error> = Task { () async throws -> [PolarNamedState] in
        try await build()
    }

    /// The 14 states in the order of `names`, then the extra bases in the order of `extraNames`.
    static func everything() async throws -> [PolarNamedState] {
        try await built.value
    }

    /// The 14 states in the order of `names`.
    static func states() async throws -> [PolarNamedState] {
        Array(try await everything().prefix(names.count))
    }

    /// The state or extra base named `name`.
    static func state(_ name: String) async throws -> PolarNamedState {
        for named in try await everything() where named.name == name { return named }
        throw PolarStateError.missing("state \(name)")
    }

    /// The core after the witness run through each level: index n holds the run through pw-n (0 is fresh).
    static func witnessRun() async throws -> [PolarCoreDriver] {
        var driver: PolarCoreDriver = PolarCoreDriver(core: try await PolarWaveglassExperienceCore.prepare(seed: 0))
        var runs: [PolarCoreDriver] = [driver]
        for entry in try catalog().entries {
            try driver.solve(entry)
            runs.append(driver)
        }
        return runs
    }

    /// Carries out one recipe step after the first.
    static func apply(_ step: PolarSaveStep, stray: PolarStrayStep, to driver: inout PolarCoreDriver) throws {
        if let number = step.open {
            try driver.must("level.open", [Double(number)])
        } else if let number = step.witness {
            try driver.playWitnessMoves(try entry(number: number), count: step.count)
        } else if step.stray == true {
            guard let variable = PolarVariable(controlID: stray.control) else {
                throw PolarStateError.unexpected("the stray control \(stray.control)")
            }
            try driver.must(control(variable), [Double(variable.lens), Double(stray.direction)])
        } else if let control = step.control {
            try driver.must(control, step.values ?? [])
        } else {
            throw PolarStateError.unexpected("a recipe step without open, witness, stray or control")
        }
    }

    /// Builds every state of the fixture from the witness run (spec Session 2026-12-22 Q3) and checks the names.
    static func build() async throws -> [PolarNamedState] {
        let parsed: PolarSaveFixture = try fixture()
        let list: [PolarSaveSpec] = parsed.saves
        var specNames: [String] = []
        for spec in list { specNames.append(spec.name) }
        guard specNames == names + extraNames else {
            throw PolarStateError.unexpected("fixture saves \(specNames)")
        }
        let runs: [PolarCoreDriver] = try await witnessRun()
        var states: [PolarNamedState] = []
        for spec in list {
            guard let first = spec.steps.first, let through = first.run, through >= 0, through < runs.count else {
                throw PolarStateError.unexpected("\(spec.name) does not start with a run")
            }
            var driver: PolarCoreDriver = runs[through]
            for step in spec.steps.dropFirst() { try apply(step, stray: parsed.stray, to: &driver) }
            states.append(PolarNamedState(name: spec.name, spec: spec, driver: driver))
        }
        return states
    }
}

@Suite struct PolarWaveglassSaveTests {
    typealias Core = PolarWaveglassExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The top-level keys of a save, sorted.
    static let saveKeys: [String] = ["kept", "level", "play", "progress", "settings"]
    /// The keys of a save's play object, sorted.
    static let playKeys: [String] = ["aided", "amplitudes", "lastTick", "moves", "outcome", "petals", "twists"]

    /// The pinned SHA-256 of each state's save bytes, from two agreeing host runs (every run prints
    /// `PROBE save-digest <name> <hex>`). `theDigestPinsAreWellFormed` fails on a "PIN" placeholder, so no comparison
    /// is skipped once the lead has pinned them.
    static let pinnedSaveDigests: [String: String] = [
        "fresh": "6823f4a714378b7aa295dc85a9f16a2f91eddcab15de7b68d31255c453a77b20",
        "mid-pw-081": "cfbe63f11e5a35c22bb25caad6c50777505d8cdf28bfc1b266fa633ec00287b6",
        "pw-021-petal": "40e331459538cd9ba7747b895d4c0c235f15c381cc8960fd8dddaae5cf7179a3",
        "pw-002-amplitude": "265e6958d35fb0145c68f6d64309983df7a3e4c81003488e57d3c8afb3283424",
        "mid-pw-090": "b61eafc7685f2a5537ae957de17023e56bad184badb8ff26d402a48d507cf16f",
        "out-of-moves": "1af14cc4802b9b07b490e14dfb638e4e9b636e8be53918b569c28378de1fa642",
        "failed-gate": "d95febd038d5583ad038afd92c0fd64e1dd793069dad8204889a822257ae7fc2",
        "failed-crest": "22fd01ffe2906267c829b2cacaf9ba4da9d825314eb429f5b2ab5820af9cbb45",
        "failed-shard": "337e0ce2602cff995d4f69432645ad0f129454c9c0214b1060f44ec3d2b6cf83",
        "failed-stray": "adc1d88f972fd29a309cdab61701a0dd5d2d7965d3b4b5ff5cd45e5bffa20a71",
        "solved": "7986de9868f4f7f02ad05b6698be054b619e25ee89a052360c906e2ee7c938e9",
        "all-100": "a83488371f1807ce0e5a75f483aa298bfb8e48f88bcb326d59b944bf3e074da1",
        "aided": "9842d97bfcaaeec60b9f30142316ee89891fba08996dd907820bd3de23785e76",
        "settings-changed": "9b0a1d60a0187b9f7756782f5e2b09fb59ff89411573c7fb74d235faf612f66f",
    ]

    /// The fixture file, parsed on each use (a small file; a stored static would not be Sendable).
    static var fixture: Result<[String: Any], PolarStateError> { loadFixture() }

    /// Loads Fixtures/save-fixtures.json from the test bundle as a plain JSON object.
    static func loadFixture() -> Result<[String: Any], PolarStateError> {
        do {
            let data: Data = try PolarSaveStates.fixtureData()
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
            throw PolarStateError.missing("fixture \(key)")
        }
        return list
    }

    /// Decodes `data` against the catalog (strict decode).
    static func decoded(_ data: Data,
                        _ catalog: PolarWaveglassGame.Catalog) -> Result<PolarWaveglassSave, PolarSaveRefusal> {
        do {
            return .success(try PolarWaveglassSave.decode(data, catalog: catalog))
        } catch {
            return .failure(error)
        }
    }

    /// The refusal a fixture names, or nil for an unknown name.
    static func refusal(_ name: String, _ value: String) -> PolarSaveRefusal? {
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

    /// `value` with the edit at `path` applied: `set` puts `newValue` there (adding a key when missing; nil or JSON
    /// null puts `NSNull`), `remove` deletes the key or array element. An array index is a decimal string.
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
        throw PolarStateError.missing("edit path \(Array(path))")
    }

    /// The JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PolarStateError.unexpected("not a JSON object")
        }
        return object
    }

    /// `object` as compact JSON with sorted keys.
    static func serialized(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
    }

    /// The encoded save of state `name`, parsed, edited at `path` to `value` and re-serialized.
    static func editedSave(_ name: String, path: [String], value: Any) async throws -> Data {
        let base: Any = try object(try await PolarSaveStates.state(name).driver.core.save.encoded())
        return try serialized(try edited(base, path: path[...], op: "set", newValue: value))
    }

    /// The encoded save of state `name` with every `(path, value)` set in order.
    static func editedSave(_ name: String, sets: [(path: [String], value: Any)]) async throws -> Data {
        var base: Any = try object(try await PolarSaveStates.state(name).driver.core.save.encoded())
        for item in sets { base = try edited(base, path: item.path[...], op: "set", newValue: item.value) }
        return try serialized(base)
    }

    /// The JSON object of a dial step action: `{"step":{"control":…,"direction":…,"tick":…}}`.
    static func stepObject(_ control: String, _ direction: Int, tick: Int) -> [String: Any] {
        let body: [String: Any] = ["control": control, "direction": direction, "tick": tick]
        return ["step": body]
    }

    /// The JSON object of a commit action: `{"commit":{"tick":…}}`.
    static func commitObject(tick: Int) -> [String: Any] {
        let body: [String: Any] = ["tick": tick]
        return ["commit": body]
    }

    /// The start play state of `level` (its start setting, no tick, no move, open).
    static func startState(_ level: PolarWaveglassLevel) -> PolarPlayState {
        PolarWaveglassPlay(level: level).state
    }

    // MARK: - US1: the 14 states (T-010)

    /// One case per state: the time allowance applies to each case.
    @Test(arguments: PolarSaveStates.names)
    func fourteenStatesEncodeCanonicallyAndRoundTrip(_ name: String) async throws {
        let catalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        #expect(try await PolarSaveStates.states().count == 14)
        #expect(PolarWaveglassSave.schema == 2 && PolarWaveglassSave.maxBytes == 65_536)
        #expect(PolarWaveglassGame.maxSaveBytes == 65_536, "the shared default; Polar declares none (research D8)")
        #expect(PolarWaveglassSave.keys == Set(Self.saveKeys))
        #expect(PolarWaveglassGame.playKeys == Set(Self.playKeys))
        let named: PolarNamedState = try await PolarSaveStates.state(name)
        let save: PolarWaveglassSave = named.driver.core.save
        // The outcome kind is asserted before the save is read (spec Session 2026-12-22 Q3).
        #expect(save.play.outcome.canonicalText == named.spec.outcome, "\(name) outcome before saving")
        let data: Data = save.encoded()
        #expect(data.count <= PolarWaveglassSave.maxBytes, "\(name) size \(data.count)")
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text.hasPrefix("{\"kept\":["), "\(name) starts with the first sorted key")
        #expect(!text.contains("\n") && !text.contains(": "), "\(name) is compact")
        let object: [String: Any] = try Self.object(data)
        #expect(object.keys.sorted() == Self.saveKeys, "\(name) keys")
        let play: [String: Any] = try #require(object["play"] as? [String: Any])
        #expect(play.keys.sorted() == Self.playKeys, "\(name) play keys")
        #expect((play["aided"] as? Bool) == save.aided, "\(name) play.aided")
        #expect((play["outcome"] as? String) == save.play.outcome.canonicalText, "\(name) canonical outcome text")
        #expect((play["petals"] as? [Int]) == save.play.setting.petals, "\(name) petals in lens order")
        #expect((play["amplitudes"] as? [Int]) == save.play.setting.amplitudes, "\(name) amplitudes in lens order")
        #expect((play["twists"] as? [Int]) == save.play.setting.twists, "\(name) twists in lens order")
        #expect(StrictJSON.integer(play["moves"]) == save.play.moves, "\(name) moves")
        if let tick = save.play.lastTick {
            #expect(StrictJSON.integer(play["lastTick"]) == tick, "\(name) last tick")
        } else {
            #expect(play["lastTick"] is NSNull, "\(name): no action yet is a JSON null")
            #expect(text.contains("\"lastTick\":null"), "\(name) writes lastTick null")
        }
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
        // A filled pin must match; a placeholder fails `theDigestPinsAreWellFormed` instead.
        let pinned: String = Self.pinnedSaveDigests[name] ?? PolarSaveStates.unpinned
        if pinned != PolarSaveStates.unpinned { #expect(pinned == hex, "\(name) pinned save digest") }
    }

    @Test func theDigestPinsAreWellFormed() {
        var placeholders: [String] = []
        for name in PolarSaveStates.names {
            let pin: String = Self.pinnedSaveDigests[name] ?? ""
            if pin == PolarSaveStates.unpinned {
                placeholders.append(name)
                Issue.record("\(name) is not pinned")
            } else {
                #expect(pin.count == 64 && pin.allSatisfy(\.isHexDigit), "\(name) pin is 64 hex digits")
            }
        }
        #expect(Self.pinnedSaveDigests.count == PolarSaveStates.names.count, "one pin slot per state")
        // Every state is pinned after two agreeing host runs; a placeholder fails, so nothing is skipped.
        print("PROBE save-digest-pins placeholders=\(placeholders.count) \(placeholders.joined(separator: ","))")
    }

    @Test func theStatesHoldTheirFixtureFacts() async throws {
        for named in try await PolarSaveStates.everything() {
            let save: PolarWaveglassSave = named.driver.core.save
            let spec: PolarSaveSpec = named.spec
            #expect(save.level == spec.level, "\(named.name) level")
            let text: String = save.play.outcome.canonicalText
            #expect(text == spec.outcome, "\(named.name): \(text)")
            #expect(save.play.moves == spec.moves, "\(named.name) moves")
            #expect(save.progress.solved.count == spec.solved, "\(named.name) solved")
            #expect(save.kept.count == spec.solved, "\(named.name): one kept solution per witness solve")
            let level: PolarWaveglassLevel = try PolarSaveStates.entry(save.level).level
            let lenses: Int = level.lenses.count
            #expect(save.play.moves <= level.budget, "\(named.name) within the budget")
            #expect(save.play.setting.petals.count == lenses, "\(named.name) one petal count per lens")
            #expect(save.play.setting.amplitudes.count == lenses, "\(named.name) one amplitude per lens")
            #expect(save.play.setting.twists.count == lenses, "\(named.name) one twist per lens")
            #expect(save.play.levelFingerprint == level.fingerprint, "\(named.name) level fingerprint")
            let parsed: PolarWaveglassPlay.Outcome? = PolarWaveglassPlay.Outcome(canonicalText: spec.outcome)
            #expect(parsed == save.play.outcome, "\(named.name) outcome parses")
            #expect(PolarWaveglassPlay.restoreCheck(level: level, state: save.play) == .valid,
                    "\(named.name) passes the restore check")
            // Every state at 0 moves and open in this fixture is a fresh play of its level (no action yet).
            if spec.moves == 0 && spec.outcome == "open" {
                #expect(save.play.lastTick == nil, "\(named.name): a fresh play has no tick")
            } else {
                #expect(save.play.lastTick != nil, "\(named.name): an action was accepted")
            }
        }
    }

    @Test func theStatesHoldTheirFacts() async throws {
        let first: PolarCurriculumEntry = try PolarSaveStates.entry("pw-001")
        let one: PolarWaveglassLevel = first.level
        let fresh: PolarWaveglassSave = try await PolarSaveStates.state("fresh").driver.core.save
        #expect(fresh.level == "pw-001" && fresh.play == Self.startState(one) && !fresh.aided)
        #expect(fresh.play.lastTick == nil && fresh.play.moves == 0 && fresh.play.outcome == .open)
        #expect(fresh.progress.solved.isEmpty && fresh.progress.unaided.isEmpty && fresh.progress.cards.isEmpty)
        #expect(fresh.kept.isEmpty && fresh.settings == GuideSettings.standard)
        // pw-001 (the catalog): one lens, petals [1] and amplitude [2] fixed, twist 2 adjustable, budget 6; the
        // witness turns the twist −1 twice to 0.
        #expect(one.lenses.count == 1 && one.lenses[0].allowedPetals == [1] && one.lenses[0].allowedAmplitudes == [2])
        #expect(one.lenses[0].twistAdjustable && one.lenses[0].twist == 2 && one.budget == 6)
        let twist0: PolarVariable = PolarVariable(lens: 0, dial: .twist)
        let twistBack: PolarWaveglassPuzzle.Move = PolarWaveglassPuzzle.Move(variable: twist0, direction: -1)
        #expect(first.moves == [twistBack, twistBack])
        // Mid-level pw-081: the first 3 witness steps, lens 0 twist +1 three times (3 to 6).
        let eightyOne: PolarCurriculumEntry = try PolarSaveStates.entry("pw-081")
        let mid: PolarWaveglassSave = try await PolarSaveStates.state("mid-pw-081").driver.core.save
        let firstThree: [PolarWaveglassPuzzle.Move] = Array(eightyOne.moves.prefix(3))
        let twistOn: PolarWaveglassPuzzle.Move = PolarWaveglassPuzzle.Move(variable: twist0, direction: 1)
        #expect(firstThree == [twistOn, twistOn, twistOn], "the catalog checked 2026-12-22")
        #expect(mid.play.setting == (try PolarSaveStates.setting(after: firstThree, on: eightyOne.level)))
        #expect(mid.play.setting.twists[0] == 6)
        #expect(mid.play.moves == 3 && mid.play.outcome == .open && !mid.aided)
        #expect(mid.progress.solved.count == 80 && mid.kept.count == 80)
        // pw-021: the first witness step moves lens 0's petals from 1 to 3 (allowed [1, 2, 3], −1 wraps).
        let twentyOne: PolarCurriculumEntry = try PolarSaveStates.entry("pw-021")
        let petal: PolarWaveglassSave = try await PolarSaveStates.state("pw-021-petal").driver.core.save
        let petalsBack: PolarWaveglassPuzzle.Move =
            PolarWaveglassPuzzle.Move(variable: PolarVariable(lens: 0, dial: .petals), direction: -1)
        #expect(twentyOne.moves.first == petalsBack)
        #expect(twentyOne.level.lenses[0].allowedPetals == [1, 2, 3] && twentyOne.level.startSetting.petals == [1])
        #expect(petal.play.setting.petals == [3] && petal.play.moves == 1)
        #expect(petal.play.setting.twists == twentyOne.level.startSetting.twists)
        // pw-002: the first witness step moves lens 0's amplitude from 1 to 2 (allowed [1, 2, 3, 4]; twist fixed 5).
        let two: PolarCurriculumEntry = try PolarSaveStates.entry("pw-002")
        let amp: PolarWaveglassSave = try await PolarSaveStates.state("pw-002-amplitude").driver.core.save
        let ampOn: PolarWaveglassPuzzle.Move =
            PolarWaveglassPuzzle.Move(variable: PolarVariable(lens: 0, dial: .amplitude), direction: 1)
        #expect(two.moves.first == ampOn)
        #expect(two.level.lenses[0].allowedAmplitudes == [1, 2, 3, 4] && !two.level.lenses[0].twistAdjustable)
        #expect(amp.play.setting.amplitudes == [2] && amp.play.setting.twists == [5] && amp.play.moves == 1)
        // pw-090 after 4 witness steps: 4 lenses, 6 gates, 6 shards; its fixed twists keep their start values.
        let ninety: PolarCurriculumEntry = try PolarSaveStates.entry("pw-090")
        let deep: PolarWaveglassSave = try await PolarSaveStates.state("mid-pw-090").driver.core.save
        #expect(ninety.level.lenses.count == 4 && ninety.level.gates.count == 6 && ninety.level.shards.count == 6)
        #expect(deep.play.setting == (try PolarSaveStates.setting(after: Array(ninety.moves.prefix(4)),
                                                                  on: ninety.level)))
        for (index, lens) in ninety.level.lenses.enumerated() where !lens.twistAdjustable {
            #expect(deep.play.setting.twists[index] == lens.twist, "pw-090 fixed twist \(index) untouched")
        }
        // Out of moves: twist −1 six times (2, 1, 0, 23, 22, 21, 20): 6 of 6 moves, open.
        let out: PolarWaveglassSave = try await PolarSaveStates.state("out-of-moves").driver.core.save
        #expect(out.play.outcome == .open && out.play.moves == one.budget && out.play.setting.twists == [20])
        // A missed gate: twist 1, pw-001's catalog contrast setting (the target stepped +1).
        let gate: PolarWaveglassSave = try await PolarSaveStates.state("failed-gate").driver.core.save
        #expect(gate.play.outcome == .failedCommit(.gateMissed(gate: 0)) && gate.play.setting.twists == [1])
        let firstContrast: PolarContrast = try #require(first.contrast)
        #expect(firstContrast.reason == .gateMissed(gate: 0), "the catalog contrast of pw-001")
        let contrastSetting: PolarSetting? = PolarWaveglassRim.stepped(one, first.target,
                                                                       variable: firstContrast.move.variable,
                                                                       direction: firstContrast.move.direction)
        #expect(contrastSetting == gate.play.setting, "pw-001's contrast setting")
        // A crest outside its window: pw-002's contrast (amplitude 4).
        let crest: PolarWaveglassSave = try await PolarSaveStates.state("failed-crest").driver.core.save
        let outside: PolarJudgement = .crestOutsideWindow(gate: 0, radius: 144)
        #expect(crest.play.outcome == .failedCommit(outside) && crest.play.setting.amplitudes == [4])
        #expect(two.contrast?.reason == outside, "the catalog contrast of pw-002")
        // A crossed shard: pw-022's contrast.
        let shard: PolarWaveglassSave = try await PolarSaveStates.state("failed-shard").driver.core.save
        let crossed: PolarJudgement = .shardCrossed(shard: 0, low: 16, high: 22)
        #expect(shard.play.outcome == .failedCommit(crossed))
        let shardEntry: PolarCurriculumEntry = try PolarSaveStates.entry("pw-022")
        #expect(shardEntry.contrast?.reason == crossed, "the catalog contrast of pw-022")
        // A stray crest: the fixture's stray step on pw-025's target (R03-G09-07 pinned it as spoke 1, radius 135).
        let strayState: PolarWaveglassSave = try await PolarSaveStates.state("failed-stray").driver.core.save
        #expect(strayState.play.outcome == .failedCommit(.strayCrest(spoke: 1, radius: 135)))
        let strayStep: PolarStrayStep = try PolarSaveStates.stray()
        #expect(strayState.level == strayStep.level)
        // Solved: pw-021's witness and a commit, kept with ticks 1 … n and a commit last.
        let solved: PolarWaveglassSave = try await PolarSaveStates.state("solved").driver.core.save
        #expect(solved.play.outcome == .solved && solved.level == "pw-021")
        #expect(solved.progress.solved.count == 21 && solved.progress.unaided.contains("pw-021"))
        let kept: PolarKeptSolution = try #require(solved.kept.last)
        #expect(kept.level == "pw-021" && kept.actions == PolarSaveStates.witnessActions(twentyOne))
        #expect(kept.moves == twentyOne.moves.count)
        let all: PolarWaveglassSave = try await PolarSaveStates.state("all-100").driver.core.save
        #expect(all.progress.solved.count == 100 && all.kept.count == 100 && all.level == "pw-100")
        #expect(all.progress.unaided.count == 100)
        #expect(PolarLevelList(progress: all.progress).allSolved)
        var sortedLevels: [String] = []
        for solution in all.kept { sortedLevels.append(solution.level) }
        #expect(sortedLevels == sortedLevels.sorted(), "kept sorted by level")
        let aided: PolarWaveglassSave = try await PolarSaveStates.state("aided").driver.core.save
        #expect(aided.aided && aided.level == "pw-021" && aided.play.outcome == .open)
        #expect(aided.play.setting == (try PolarSaveStates.setting(after: twentyOne.moves, on: twentyOne.level)))
        #expect(!aided.progress.solved.contains("pw-021"))
        let changed: PolarWaveglassSave = try await PolarSaveStates.state("settings-changed").driver.core.save
        #expect(!changed.settings.tutorial && changed.settings.clues == Choice.on)
        #expect(changed.play == fresh.play && changed.progress == fresh.progress)
    }

    @Test func theFixtureNamesTheStatesAndTheStrayStep() throws {
        let specs: [PolarSaveSpec] = try PolarSaveStates.specs()
        var names: [String] = []
        var extras: [String] = []
        var strayLevels: [String] = []
        for spec in specs {
            #expect(spec.steps.first?.run != nil, "\(spec.name) starts with a run")
            if spec.extra { extras.append(spec.name) } else { names.append(spec.name) }
            for step in spec.steps where step.stray == true { strayLevels.append(spec.level) }
        }
        #expect(names == PolarSaveStates.names && extras == PolarSaveStates.extraNames)
        // The stray step is data (its source is R03-G09-07's scan, checked in CoreTests): a dial step of the
        // fixture's level that turns its target into a stray crest within the budget.
        let stray: PolarStrayStep = try PolarSaveStates.stray()
        #expect(strayLevels == [stray.level], "only the failed-stray state sends the stray step")
        let entry: PolarCurriculumEntry = try PolarSaveStates.entry(stray.level)
        let variable: PolarVariable = try #require(PolarVariable(controlID: stray.control), "\(stray.control)")
        #expect(stray.direction == 1 || stray.direction == -1)
        let moved: PolarSetting = try #require(PolarWaveglassRim.stepped(entry.level, entry.target, variable: variable,
                                                                         direction: stray.direction))
        if case .strayCrest = PolarWaveglassRim.judge(entry.level, moved) {} else {
            Issue.record("\(stray.level) \(stray.control) \(stray.direction) is not a stray crest")
        }
        #expect(entry.moves.count + 1 <= entry.level.budget, "the stray step fits the budget")
    }

    // MARK: - US2: migration (T-014)

    @Test func schemaOneProgressMigratesToSchemaTwo() throws {
        let catalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        let fixtures: [[String: Any]] = try Self.fixtureList("migrations")
        #expect(fixtures.count == 6)
        #expect(Core.migrations.currentVersion == 2 && PolarWaveglassSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        for spec in fixtures {
            let name: String = try #require(spec["name"] as? String)
            let canonical: String = try #require(spec["canonical"] as? String)
            let progress: PolarProgress = try PolarProgress.decode(Data(canonical.utf8))
            let pinned: String = try #require(spec["sha256"] as? String)
            #expect(progress.digest == pinned, "\(name): the copied fixture is the R03-G09-07 one")
            let input: [String: Any] = try Self.object(Data(canonical.utf8))
            let chained: [String: Any] = try Core.migrations.migrate(input, from: 1)
            let direct: [String: Any] = try PolarWaveglassSave.migrateOneToTwo(input)
            let data: Data = try Self.serialized(chained)
            #expect(data == (try Self.serialized(direct)), "\(name): the chain runs the one step")
            #expect(String(decoding: data, as: UTF8.self).contains("\"lastTick\":null"), "\(name): no tick yet")
            switch Self.decoded(data, catalog) {
            case .success(let save):
                let levelID: String = progress.last ?? "pw-001"
                let level: PolarWaveglassLevel = try PolarSaveStates.entry(levelID).level
                #expect(save.progress == progress, "\(name) progress kept")
                #expect(save.progress.solved == progress.solved && save.progress.unaided == progress.unaided)
                #expect(save.progress.cards == progress.cards && save.progress.tutorialStep == progress.tutorialStep)
                #expect(save.progress.encoded() == Data(canonical.utf8), "\(name) progress bytes kept")
                #expect(save.level == levelID, "\(name) level")
                #expect(save.play == Self.startState(level), "\(name) play at the level's start setting")
                #expect(save.play.setting == level.startSetting && save.play.moves == 0)
                #expect(save.play.lastTick == nil && save.play.outcome == .open)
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
        let duplicate: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"pw-001\",\"pw-001\"],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let bad: [String: Any] = try Self.object(Data(duplicate.utf8))
        #expect(throws: (any Error).self) { _ = try PolarWaveglassSave.migrateOneToTwo(bad) }
        #expect(throws: (any Error).self) { _ = try Core.migrations.migrate(bad, from: 1) }
        // A progress whose unaided level is not solved fails the step too.
        let unaided: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0,"
            + "\"unaided\":[\"pw-002\"]}"
        let notSolved: [String: Any] = try Self.object(Data(unaided.utf8))
        #expect(throws: (any Error).self) { _ = try PolarWaveglassSave.migrateOneToTwo(notSolved) }
        // A progress of another game's prefix fails the step.
        let foreign: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"pp-001\"],\"tutorialStep\":0,"
            + "\"unaided\":[]}"
        let other: [String: Any] = try Self.object(Data(foreign.utf8))
        #expect(throws: (any Error).self) { _ = try PolarWaveglassSave.migrateOneToTwo(other) }
    }

    // MARK: - US2: malformed saves (T-014)

    @Test func malformedSavesAreRefusedWithTheirReasons() async throws {
        let catalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        let specs: [[String: Any]] = try Self.fixtureList("malformed")
        #expect(specs.count >= 14)
        var seen: Set<String> = []
        var names: Set<String> = []
        for spec in specs {
            let name: String = try #require(spec["name"] as? String)
            #expect(!names.contains(name), "\(name) is unique")
            names.insert(name)
            let refusalName: String = try #require(spec["refusal"] as? String)
            let value: String = (spec["value"] as? String) ?? ""
            let expected: PolarSaveRefusal = try #require(Self.refusal(refusalName, value), "\(name) refusal")
            var data: Data
            if let raw = spec["raw"] as? String {
                data = Data(raw.utf8)
            } else {
                let base: String = try #require(spec["base"] as? String)
                let edits: [[String: Any]] = (spec["edits"] as? [[String: Any]]) ?? []
                let saved: Data = try await PolarSaveStates.state(base).driver.core.save.encoded()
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
                #expect(refusal.code == "r03-g09.save." + refusalName, "\(name) code")
                seen.insert(refusalName)
            }
        }
        let reasons: Set<String> = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay",
                                    "statusMismatch", "badSolution", "badSettings"]
        #expect(seen == reasons, "one or more malformed saves per refusal reason")
        // The cases the task names (T-R03G0908-014), the spec's counterexamples and edge cases are in the fixture.
        let named: [String] = ["too-large-65537-bytes", "extra-key", "missing-key", "locked-level",
                               "bad-settings-clues", "unknown-outcome-text", "non-string-outcome",
                               "petals-not-array", "petals-string-element", "tick-string",
                               "counterexample-1-pw-002-solved", "counterexample-2-fixed-twist-turned",
                               "counterexample-2-petal-off-list", "counterexample-4-pw-081-target-one-move",
                               "pw-081-target-eight-moves", "parity-pw-001-twist-0-three-moves",
                               "parity-pw-021-start-one-move", "twist-24", "twist-minus-one", "petal-count",
                               "moves-over-budget", "tick-null-with-moves", "tick-null-with-failed-commit",
                               "open-tick-below-moves-minus-one", "failed-commit-tick-moves-minus-one",
                               "negative-tick", "impossible-not-certified", "unknown-level"]
        for required in named { #expect(names.contains(required), "the fixture has \(required)") }
    }

    @Test func theMalformedBasesHoldTheFactsTheirEditsAssume() async throws {
        // Counterexample 1: pw-002 at its start (amplitude 1); its witness needs two amplitude steps to 3, so a commit
        // there is never solved; no catalog level is certified impossible.
        let two: PolarWaveglassLevel = try PolarSaveStates.entry("pw-002").level
        #expect(two.startSetting.amplitudes == [1] && two.startSetting.twists == [5])
        #expect(PolarWaveglassRim.judge(two, two.startSetting) != .solved)
        for entry in try PolarSaveStates.catalog().entries {
            #expect(!entry.level.certifiedImpossible, "\(entry.level.id) is not certified impossible")
        }
        // Counterexample 2 (pw-041): lens 0 petals [1] fixed, twist 15 adjustable; lens 1 petals 3 of [2, 3],
        // amplitude 1 of [1, 2], twist 0 fixed; budget 7.
        let fortyOne: PolarWaveglassLevel = try PolarSaveStates.entry("pw-041").level
        #expect(fortyOne.lenses.count == 2 && fortyOne.lenses[0].allowedPetals == [1])
        #expect(fortyOne.lenses[0].twistAdjustable && fortyOne.lenses[0].twist == 15)
        #expect(!fortyOne.lenses[1].twistAdjustable && fortyOne.lenses[1].twist == 0)
        #expect(fortyOne.lenses[1].allowedPetals == [2, 3] && fortyOne.lenses[1].allowedAmplitudes == [1, 2])
        #expect(fortyOne.budget == 7)
        // Counterexample 4 (pw-081): its target lies 9 dial steps from the start; budget 11; lens 1's amplitude list
        // [1, 2, 3] is the only odd ring, and the target lies 1 step from its start on it.
        let eightyOne: PolarCurriculumEntry = try PolarSaveStates.entry("pw-081")
        let target: PolarSetting = PolarSetting(petals: [1, 2, 3, 4], amplitudes: [2, 2, 1, 1], twists: [8, 0, 0, 0])
        #expect(eightyOne.target == target && eightyOne.moves.count == 9 && eightyOne.level.budget == 11)
        #expect(PolarWaveglassRim.dialSteps(eightyOne.level, from: eightyOne.level.startSetting, to: target) == 9)
        #expect(eightyOne.level.lenses[1].allowedAmplitudes == [1, 2, 3])
        #expect(eightyOne.level.startSetting.amplitudes[1] == 3)
        // pw-001: one adjustable dial (the twist on the ring of 24, an even ring), twist 2, budget 6; twist 0 lies 2
        // steps away (an odd excess with 3 moves: the parity case).
        let one: PolarWaveglassLevel = try PolarSaveStates.entry("pw-001").level
        #expect(PolarWaveglassRim.variables(one) == [PolarVariable(lens: 0, dial: .twist)] && one.budget == 6)
        let atZero: PolarSetting = PolarSetting(petals: [1], amplitudes: [2], twists: [0])
        #expect(PolarWaveglassRim.dialSteps(one, from: one.startSetting, to: atZero) == 2)
        // pw-021: petals 1 of [1, 2, 3] (an odd ring), twist 22 adjustable, budget 6.
        let twentyOne: PolarWaveglassLevel = try PolarSaveStates.entry("pw-021").level
        #expect(twentyOne.lenses[0].allowedPetals == [1, 2, 3] && twentyOne.startSetting.petals == [1])
        // The failed-gate state's commit gives gateMissed:0, so another gate, a stray or a solve is a mismatch; its
        // last tick is its moves + 1 (the commit came after the step), so moves − 1 is below the commit's.
        let gate: PolarWaveglassSave = try await PolarSaveStates.state("failed-gate").driver.core.save
        #expect(PolarWaveglassRim.judge(one, gate.play.setting) == .gateMissed(gate: 0))
        #expect(gate.play.moves == 1 && gate.play.lastTick == 2)
        // The solved state's setting solves pw-021, so a failed check there is a mismatch.
        let solved: PolarWaveglassSave = try await PolarSaveStates.state("solved").driver.core.save
        #expect(PolarWaveglassRim.judge(twentyOne, solved.play.setting) == .solved)
        // Bases at a level's start have no tick yet (a fresh play of the opened level).
        let starts: [String] = ["pw-002-start", "pw-021-start", "pw-041-start", "pw-081-start"]
        for name in starts {
            #expect(try await PolarSaveStates.state(name).driver.core.save.play.lastTick == nil, "\(name) no tick")
        }
    }

    @Test func theClosedFormEdgesTheSpecNamesValidDecode() async throws {
        // Spec Edge Cases: a twist of exactly 23 is valid (3 steps from 2); pw-001 at twist 0 with 2 or 4 moves is
        // valid (3 is not, in the malformed list); pw-021 at its start with 3 moves is valid (its petal dial goes once
        // round; 1 is not); pw-081 at its target with its witness's 9 moves is valid (8 is not), and with 10 through
        // lens 1's amplitude ring of 3 at distance 1 (3 − 2 = 1); an open play with last tick moves − 1 is valid.
        let catalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        let target: [[Int]] = [[1, 2, 3, 4], [2, 2, 1, 1], [8, 0, 0, 0]]
        let cases: [(base: String, setting: [[Int]]?, twists: [Int]?, moves: Int, tick: Int)] = [
            ("fresh", nil, [23], 3, 3), ("fresh", nil, [0], 2, 2), ("fresh", nil, [0], 4, 4),
            ("fresh", nil, [1], 1, 0), ("fresh", nil, [2], 2, 1), ("pw-021-start", nil, nil, 3, 3),
            ("pw-081-start", target, nil, 9, 9), ("pw-081-start", target, nil, 10, 10),
        ]
        for item in cases {
            var sets: [(path: [String], value: Any)] = [(path: ["play", "moves"], value: item.moves),
                                                        (path: ["play", "lastTick"], value: item.tick)]
            if let twists = item.twists { sets.append((path: ["play", "twists"], value: twists)) }
            if let setting = item.setting {
                sets.append((path: ["play", "petals"], value: setting[0]))
                sets.append((path: ["play", "amplitudes"], value: setting[1]))
                sets.append((path: ["play", "twists"], value: setting[2]))
            }
            let data: Data = try await Self.editedSave(item.base, sets: sets)
            let label: String = "\(item.base) moves \(item.moves) tick \(item.tick)"
            switch Self.decoded(data, catalog) {
            case .success(let save):
                #expect(save.play.moves == item.moves && save.play.lastTick == item.tick, "\(label)")
                if let twists = item.twists { #expect(save.play.setting.twists == twists, "\(label)") }
                #expect(save.play.outcome == .open && save.encoded() == data, "\(label)")
            case .failure(let refusal):
                Issue.record("\(label) refused: \(refusal.code)")
            }
        }
        // `lastTick` null with 0 moves and `open` is the fresh state itself: valid.
        let fresh: PolarWaveglassSave = try await PolarSaveStates.state("fresh").driver.core.save
        #expect(fresh.play.lastTick == nil && Self.decoded(fresh.encoded(), catalog) == .success(fresh))
    }

    @Test func aKeptSolutionAboveSixtyFourActionsIsRefusedStrictlyAndDroppedOnReconcile() async throws {
        let catalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        // 33 pairs of twist steps (+1, −1), the 2 witness steps and a commit: 69 actions (over the budget too).
        var long: [Any] = []
        var tick: Int = 1
        for _ in 0..<33 {
            long.append(Self.stepObject("lens0.twist", 1, tick: tick))
            long.append(Self.stepObject("lens0.twist", -1, tick: tick + 1))
            tick += 2
        }
        long.append(Self.stepObject("lens0.twist", -1, tick: tick))
        long.append(Self.stepObject("lens0.twist", -1, tick: tick + 1))
        long.append(Self.commitObject(tick: tick + 2))
        #expect(long.count == 69)
        let longData: Data = try await Self.editedSave("pw-001-solved", path: ["kept", "0", "actions"], value: long)
        #expect(Self.decoded(longData, catalog) == .failure(.badSolution("pw-001")), "69 actions")
        // A duplicate kept level is a bad solution.
        let solved: Any = try Self.object(try await PolarSaveStates.state("pw-001-solved").driver.core.save
            .encoded())
        let solvedKept: [Any] = try #require((solved as? [String: Any])?["kept"] as? [Any])
        let twice: Data = try Self.serialized(try Self.edited(solved, path: ["kept"], op: "set",
                                                              newValue: solvedKept + solvedKept))
        #expect(Self.decoded(twice, catalog) == .failure(.badSolution("pw-001")), "a duplicate kept level")
        // An unsorted kept list (the first two of mid-pw-081's 80 swapped) is a bad solution.
        let mid: Any = try Self.object(try await PolarSaveStates.state("mid-pw-081").driver.core.save.encoded())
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
        let reconciled: (save: PolarWaveglassSave, dropped: Int) =
            try PolarWaveglassSave.decodeReconciling(longData, catalog: catalog)
        #expect(reconciled.dropped == 1 && reconciled.save.kept.isEmpty)
        #expect(reconciled.save.progress.solved == ["pw-001"], "the level stays solved")
    }

    @Test func counterexampleThreeIsDroppedOnReconcile() async throws {
        // Counterexample 3: a kept solution for pw-001 that is pw-002's witness: its first action, a step of
        // `lens0.amplitude`, is refused `fixedDial` on pw-001 (one allowed amplitude), so it is dropped on restore,
        // the level stays solved and the count is 1.
        let catalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        let two: PolarCurriculumEntry = try PolarSaveStates.entry("pw-002")
        let one: PolarWaveglassLevel = try PolarSaveStates.entry("pw-001").level
        var play: PolarWaveglassPlay = PolarWaveglassPlay(level: one)
        let witness: [PolarWaveglassAction] = PolarSaveStates.witnessActions(two)
        #expect(play.apply(witness[0]) == .failure(ActionRejected(reason: .fixedDial)))
        var actions: [Any] = []
        for action in witness {
            let encoded: Data = try JSONEncoder().encode(action)
            actions.append(try JSONSerialization.jsonObject(with: encoded))
        }
        var object: Any = try Self.object(try await PolarSaveStates.state("pw-001-solved").driver.core.save
            .encoded())
        object = try Self.edited(object, path: ["kept", "0", "actions"], op: "set", newValue: actions)
        object = try Self.edited(object, path: ["kept", "0", "moves"], op: "set", newValue: two.moves.count)
        let data: Data = try Self.serialized(object)
        #expect(Self.decoded(data, catalog) == .failure(.badSolution("pw-001")))
        let reconciled: (save: PolarWaveglassSave, dropped: Int) =
            try PolarWaveglassSave.decodeReconciling(data, catalog: catalog)
        #expect(reconciled.dropped == 1 && reconciled.save.kept.isEmpty)
        #expect(reconciled.save.progress.solved == ["pw-001"], "the level stays solved")
    }

    @Test func theSizeLimitIsCheckedOnRawBytes() async throws {
        let catalog: PolarWaveglassGame.Catalog = try PolarSaveStates.gameCatalog()
        #expect(PolarWaveglassSave.maxBytes == 65_536)
        let save: PolarWaveglassSave = try await PolarSaveStates.state("fresh").driver.core.save
        // A valid save padded with trailing spaces to exactly 64 KiB is accepted (edge case); one byte more is not.
        var exact: Data = save.encoded()
        exact.append(Data(repeating: 0x20, count: PolarWaveglassSave.maxBytes - exact.count))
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
        #expect(PolarSaveRefusal.tooLarge.code == "r03-g09.save.tooLarge")
    }

    @Test func refusalCodesAreStable() {
        #expect(PolarCodes.codePrefix == "r03-g09")
        let refusals: [PolarSaveRefusal] = [.damaged, .tooLarge, .unknownLevel("pw-101"), .lockedLevel("pw-005"),
                                            .invalidPlay, .statusMismatch, .badSolution("pw-001"), .badSettings]
        let names: [String] = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                               "badSolution", "badSettings"]
        for index in 0..<refusals.count { #expect(refusals[index].code == "r03-g09.save." + names[index]) }
    }
}
