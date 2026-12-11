// PhasePrismSaveTests — feature R03-G08-08 tasks (agent F): T-R03G0808-010 and T-R03G0808-014
// (FR-R03G0808-001, 002, 003, 011; SC-R03G0808-001, 002, 003; US1, US2; spec Session 2026-12-11 Q1, Q3, Q5;
// counterexamples 1 … 4; research D3, D4, D5, D8, D10; data-model §PhasePrismSave; contracts/persistence.md).
// Written before the code it proves. Mirrors Bessel Fountain's R03-G07-08 save tests.
// - The 12 saved states of US1 (spec Session 2026-12-11 Q3) are built by driving `PhasePrismExperienceCore` with its
//   own controls on the bundled catalog, never by writing settings: each state is a list of steps in
//   `Fixtures/save-fixtures.json` under `saves` (run n = the witnesses of pp-001 … pp-n played in order; open n; the
//   first m witness turns of a level; a control with values). They are: fresh (pp-001 start); mid-level pp-081 after
//   the first 3 turns of its witness (a harmonic back, a chamber back, a chamber forward); pp-041 after its first
//   witness turn (harmonic forward); pp-002 after both witness turns (the second −1, not committed); pp-096 after 4
//   witness turns (8 chambers, 6 lanes, 8 layers); out of moves (pp-001, chamber 0 turned −1 five times: 5 of 5
//   moves, open); a failed check on a dim bead (pp-001's witness, one more chamber 0 +1 and a commit:
//   "failedCommit beadDim:0,2,0,8/16"); a failed check on a lit trap (pp-021, chamber 1 −1 and a commit:
//   "failedCommit trapLit:0,0,16/16"); solved (pp-021's witness and a commit); all 100 solved; aided (hint.next three
//   times on pp-021, then its witness turns, no commit); settings changed (tutorial off, clues on). Each outcome kind
//   is asserted before its save is read. Each encodes canonically (keys exactly `kept`, `level`, `play`, `progress`,
//   `settings`; `play` exactly `aided`, `harmonics`, `lastTick`, `moves`, `outcome`, `phases`; sorted, compact;
//   `phases` and `harmonics` integer arrays in chamber and packet order), decodes equal and re-encodes byte for byte;
//   the SHA-256 of each save is printed `PROBE save-digest <name> <hex>` and compared with `pinnedSaveDigests`
//   (pinned after two agreeing host runs; a "PIN" placeholder fails).
// - The 6 schema 1 progress fixtures of R03-G08-07 (copied into the fixture under `migrations`) migrate through the
//   core's `migrations` and through `PhasePrismSave.migrateOneToTwo` to schema 2 with every solved, unaided, card and
//   tutorial fact kept, the level `last` (or pp-001) at its start setting, unaided, default settings and no kept
//   solutions; a schema 3 save is refused as newer; a schema 1 progress that fails its own decode fails the step.
// - The malformed saves of the fixture (raw bodies, edits of built saves and a 65,537-byte padding) give their typed
//   refusals, one or more per refusal reason, among them the four counterexamples of the spec and the parity case
//   (pp-001 at phase 2 with 2 moves); the size limit (the shared 65,536; Phase Prism declares none, research D8) is
//   checked on the raw bytes; the closed-form edges the spec names valid (phase 3, phase 2 with 1 or 3 moves, pp-061
//   at its target with its witness's 6 moves) decode.
// The shared builder (`PrismSaveStates`, `PrismCoreDriver`) is used by `PhasePrismExperienceCoreTests` too.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import PhasePrismCore
@testable import PhasePrismScene

/// Why building or reading a test state failed (a refused action is the shared `CoreDriverError.refused`).
enum PrismStateError: Error, Sendable {
    case missing(String)
    case unexpected(String)
}

/// A core and the tick of the next action (the shared `CoreDriver`).
typealias PrismCoreDriver = CoreDriver<PhasePrismExperienceCore>

/// The game's own steps on the shared driver: witness turns and solves sent as core controls.
extension CoreDriver where Core == PhasePrismExperienceCore {
    /// Sends one catalog move as its core control: a chamber turn as `prism.phase [chamber, direction]`, a harmonic
    /// turn as `prism.harmonic [packet, direction]` (research D6).
    mutating func send(_ move: PrismMove) throws {
        let control: (id: String, index: Int) = PrismSaveStates.control(move.variable)
        try must(control.id, [Double(control.index), Double(move.direction)])
    }

    /// Sends the first `count` witness moves of `entry` on the open level (all of them when nil), without a commit.
    mutating func playWitnessMoves(_ entry: PrismCurriculumEntry, count: Int? = nil) throws {
        let moves: [PrismMove] = entry.moves
        let limit: Int = min(count ?? moves.count, moves.count)
        for index in 0..<limit { try send(moves[index]) }
    }

    /// Opens the level of `entry`, plays its witness moves and commits; throws unless the play ends solved.
    mutating func solve(_ entry: PrismCurriculumEntry) throws {
        try must("level.open", [Double(entry.index + 1)])
        try playWitnessMoves(entry)
        try must("play.commit")
        guard core.save.play.outcome == .solved else {
            throw PrismStateError.unexpected("\(entry.level.id) ended \(core.save.play.outcome.canonicalText)")
        }
    }
}

/// One step of a saved state's recipe in the fixture (exactly one of the groups is set).
struct PrismSaveStep: Decodable, Sendable {
    /// The witness run through level `run` (first step only; 0 is a fresh prepare).
    let run: Int?
    /// `level.open` of this level number.
    let open: Int?
    /// The level number whose first `count` witness moves are sent (all of them when `count` is nil).
    let witness: Int?
    /// The number of witness moves sent.
    let count: Int?
    /// A core control sent with `values`.
    let control: String?
    /// The control's values.
    let values: [Double]?
}

/// One named saved state of the fixture: its recipe and its expected facts.
struct PrismSaveSpec: Decodable, Sendable {
    /// The state's name.
    let name: String
    /// What the recipe does.
    let description: String
    /// True for a base of the malformed saves beyond the 12 states.
    let extra: Bool
    /// The recipe.
    let steps: [PrismSaveStep]
    /// The open level id.
    let level: String
    /// The canonical outcome text of the play.
    let outcome: String
    /// The moves spent.
    let moves: Int
    /// The number of solved levels.
    let solved: Int
}

/// The part of the fixture the builder reads.
struct PrismSaveFixture: Decodable, Sendable {
    /// The saved states in build order.
    let saves: [PrismSaveSpec]
}

/// One named saved state.
struct PrismNamedState: Sendable {
    /// The state's name, used in the probes and the pinned digests.
    let name: String
    /// Its fixture entry.
    let spec: PrismSaveSpec
    /// The driver holding the core in that state.
    let driver: PrismCoreDriver
}

/// The 12 saved states of US1 and the four malformed-save bases, built once per process by driving the core on the
/// bundled catalog along one witness run.
enum PrismSaveStates {
    /// The experience id used as the digest builder's domain (the engine's convention).
    static let experienceID: String = "r03-g08.phase-prism"
    /// The placeholder of a digest the lead has not pinned yet (compared only once replaced by 64 hex digits).
    static let unpinned: String = "PIN"
    /// The names of the 12 states, in build order.
    static let names: [String] = ["fresh", "mid-pp-081", "pp-041-harmonic", "pp-002-back-turn", "mid-pp-096",
                                  "out-of-moves", "failed-bead", "failed-trap", "solved", "all-100", "aided",
                                  "settings-changed"]
    /// Bases of the malformed saves beyond the 12.
    static let extraNames: [String] = ["pp-001-solved", "pp-002-start", "pp-041-start", "pp-061-start"]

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

    /// The catalog the save decodes against (the game's own cache).
    static func gameCatalog() throws -> PhasePrismGame.Catalog {
        try PhasePrismGame.loadCatalog()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> PrismCurriculumEntry {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        throw PrismStateError.missing("level \(id)")
    }

    /// The catalog entry of level `number` (1 … 100).
    static func entry(number: Int) throws -> PrismCurriculumEntry {
        try entry(id(number))
    }

    /// The id of level `number`: "pp-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "pp-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The core control of `variable` and its index value: `prism.phase` with the chamber, `prism.harmonic` with the
    /// packet (research D6).
    static func control(_ variable: PrismVariable) -> (id: String, index: Int) {
        switch variable {
        case .chamber(let chamber): return (id: "prism.phase", index: chamber)
        case .harmonic(let packet): return (id: "prism.harmonic", index: packet)
        }
    }

    /// The play action of `move` at `tick`.
    static func action(_ move: PrismMove, tick: Int) -> PhasePrismAction {
        switch move.variable {
        case .chamber(let chamber): return .phase(chamber: chamber, direction: move.direction, tick: tick)
        case .harmonic(let packet): return .harmonic(packet: packet, direction: move.direction, tick: tick)
        }
    }

    /// `moves` as play actions on ticks `firstTick` ….
    static func moveActions(_ moves: [PrismMove], firstTick: Int = 1) -> [PhasePrismAction] {
        var result: [PhasePrismAction] = []
        var tick: Int = firstTick
        for move in moves {
            result.append(action(move, tick: tick))
            tick += 1
        }
        return result
    }

    /// The witness of `entry` as play actions: its moves on ticks 1 … n, then the commit at n + 1 (the form a kept
    /// solution of the witness has).
    static func witnessActions(_ entry: PrismCurriculumEntry) -> [PhasePrismAction] {
        var result: [PhasePrismAction] = moveActions(entry.moves)
        result.append(.commit(tick: entry.moves.count + 1))
        return result
    }

    /// The setting a fresh play of `level` reaches after `moves` (the crystal's own step rule); throws on a refusal.
    static func setting(after moves: [PrismMove], on level: PhasePrismLevel) throws -> PrismSetting {
        var setting: PrismSetting = level.startSetting
        for move in moves {
            guard let next = PhasePrismCrystal.stepped(level, setting, variable: move.variable,
                                                       direction: move.direction) else {
                throw PrismStateError.unexpected("\(level.id) refuses \(move.variable) by \(move.direction)")
            }
            setting = next
        }
        return setting
    }

    /// The state digest of `core` as the engine computes it (domain the experience id): the shared
    /// `CoreDriver.digest(_:domain:)`.
    static func digest(_ core: PhasePrismExperienceCore) throws -> String {
        try PrismCoreDriver.digest(core, domain: experienceID)
    }

    /// The bytes of Fixtures/save-fixtures.json in the test bundle.
    static func fixtureData() throws -> Data {
        guard let url = Bundle.module.url(forResource: "save-fixtures", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            throw PrismStateError.missing("Fixtures/save-fixtures.json")
        }
        return try Data(contentsOf: url)
    }

    /// The fixture's saved-state specs in build order.
    static func specs() throws -> [PrismSaveSpec] {
        try JSONDecoder().decode(PrismSaveFixture.self, from: try fixtureData()).saves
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

    /// The core after the witness run through each level: index n holds the run through pp-n (0 is fresh).
    static func witnessRun() async throws -> [PrismCoreDriver] {
        var driver: PrismCoreDriver = PrismCoreDriver(core: try await PhasePrismExperienceCore.prepare(seed: 0))
        var runs: [PrismCoreDriver] = [driver]
        for entry in try catalog().entries {
            try driver.solve(entry)
            runs.append(driver)
        }
        return runs
    }

    /// Carries out one recipe step after the first.
    static func apply(_ step: PrismSaveStep, to driver: inout PrismCoreDriver) throws {
        if let number = step.open {
            try driver.must("level.open", [Double(number)])
        } else if let number = step.witness {
            try driver.playWitnessMoves(try entry(number: number), count: step.count)
        } else if let control = step.control {
            try driver.must(control, step.values ?? [])
        } else {
            throw PrismStateError.unexpected("a recipe step without open, witness or control")
        }
    }

    /// Builds every state of the fixture from the witness run (spec Session 2026-12-11 Q3) and checks the names.
    static func build() async throws -> [PrismNamedState] {
        let list: [PrismSaveSpec] = try specs()
        var specNames: [String] = []
        for spec in list { specNames.append(spec.name) }
        guard specNames == names + extraNames else {
            throw PrismStateError.unexpected("fixture saves \(specNames)")
        }
        let runs: [PrismCoreDriver] = try await witnessRun()
        var states: [PrismNamedState] = []
        for spec in list {
            guard let first = spec.steps.first, let through = first.run, through >= 0, through < runs.count else {
                throw PrismStateError.unexpected("\(spec.name) does not start with a run")
            }
            var driver: PrismCoreDriver = runs[through]
            for step in spec.steps.dropFirst() { try apply(step, to: &driver) }
            states.append(PrismNamedState(name: spec.name, spec: spec, driver: driver))
        }
        return states
    }
}

@Suite struct PhasePrismSaveTests {
    typealias Core = PhasePrismExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The top-level keys of a save, sorted.
    static let saveKeys: [String] = ["kept", "level", "play", "progress", "settings"]
    /// The keys of a save's play object, sorted.
    static let playKeys: [String] = ["aided", "harmonics", "lastTick", "moves", "outcome", "phases"]

    /// The pinned SHA-256 of each state's save bytes, from two agreeing host runs (every run prints
    /// `PROBE save-digest <name> <hex>`). `theDigestPinsAreWellFormed` fails on a "PIN" placeholder, so no comparison
    /// is skipped.
    static let pinnedSaveDigests: [String: String] = [
        "fresh": "be0615ccbcde374d21c62e7d728e5abbb3826d4000927d6729e68f94204676a6",
        "mid-pp-081": "981cfc17c7cc5668c48ea600ac3f52ff7cdfeaa5e78f443bbaa09912645933fa",
        "pp-041-harmonic": "ddd5311e1a130112ca928dee267d0a177c33110ab0de0cb7fd1e0821ecbdab2a",
        "pp-002-back-turn": "92463e10e931bd2cf256332fbd571e9c29e9197bc240e6df0960b93ccc76b300",
        "mid-pp-096": "f2edbfd25ca2ba28843302ef1b2a47a09c0a45592141d5a961977b981c8daa4d",
        "out-of-moves": "6067082d76f93536d87760d42e3ed03818de86a63d51100ab0d67975ad6ce3f6",
        "failed-bead": "f0f14a483685c5faad3ad3a71c2b59a67c16a588730450f4987fdd2f0bf321e1",
        "failed-trap": "9d52c74a3cbe872bee79d3d9694d724f0d2cfe33a7f0fb8cfaa6d75ccb41de45",
        "solved": "ab7c7d10de3c44b13684eefc96b99e40d8d92eb2c947aa592f06be0db58fbd0f",
        "all-100": "e540b1ed4ba6d354a9b9f45557544e628f7ba9b73a36be4e930d5325ac9ee1ab",
        "aided": "468f1ee3ca166165f2259880cc98d19535891b6e87be0a1e01bd4140fa05cec9",
        "settings-changed": "1284a83bbc658189c513fe1a21037bd2553cbf57905311a0fb0ebfe157f42b5e",
    ]

    /// The fixture file, parsed on each use (a small file; a stored static would not be Sendable).
    static var fixture: Result<[String: Any], PrismStateError> { loadFixture() }

    /// Loads Fixtures/save-fixtures.json from the test bundle as a plain JSON object.
    static func loadFixture() -> Result<[String: Any], PrismStateError> {
        do {
            let data: Data = try PrismSaveStates.fixtureData()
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
            throw PrismStateError.missing("fixture \(key)")
        }
        return list
    }

    /// Decodes `data` against the catalog (strict decode).
    static func decoded(_ data: Data,
                        _ catalog: PhasePrismGame.Catalog) -> Result<PhasePrismSave, PrismSaveRefusal> {
        do {
            return .success(try PhasePrismSave.decode(data, catalog: catalog))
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

    /// The encoded save of state `name` with every `(path, value)` set in order.
    static func editedSave(_ name: String, sets: [(path: [String], value: Any)]) async throws -> Data {
        var base: Any = try object(try await PrismSaveStates.state(name).driver.core.save.encoded())
        for item in sets { base = try edited(base, path: item.path[...], op: "set", newValue: item.value) }
        return try serialized(base)
    }

    /// The start play state of `level` (its start setting, tick 0, no move, open).
    static func startState(_ level: PhasePrismLevel) -> PrismPlayState {
        PhasePrismPlay(level: level).state
    }

    // MARK: - US1: the 12 states (T-010)

    /// One case per state: the time allowance applies to each case.
    @Test(arguments: PrismSaveStates.names)
    func twelveStatesEncodeCanonicallyAndRoundTrip(_ name: String) async throws {
        let catalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        #expect(try await PrismSaveStates.states().count == 12)
        #expect(PhasePrismSave.schema == 2 && PhasePrismSave.maxBytes == 65_536)
        #expect(PhasePrismGame.maxSaveBytes == 65_536, "the shared default; Phase Prism declares none (research D8)")
        #expect(PhasePrismSave.keys == Set(Self.saveKeys))
        #expect(PhasePrismGame.playKeys == Set(Self.playKeys))
        let named: PrismNamedState = try await PrismSaveStates.state(name)
        let save: PhasePrismSave = named.driver.core.save
        // The outcome kind is asserted before the save is read (spec Session 2026-12-11 Q3).
        #expect(save.play.outcome.canonicalText == named.spec.outcome, "\(name) outcome before saving")
        let data: Data = save.encoded()
        #expect(data.count <= PhasePrismSave.maxBytes, "\(name) size \(data.count)")
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text.hasPrefix("{\"kept\":["), "\(name) starts with the first sorted key")
        #expect(!text.contains("\n") && !text.contains(": "), "\(name) is compact")
        let object: [String: Any] = try Self.object(data)
        #expect(object.keys.sorted() == Self.saveKeys, "\(name) keys")
        let play: [String: Any] = try #require(object["play"] as? [String: Any])
        #expect(play.keys.sorted() == Self.playKeys, "\(name) play keys")
        #expect((play["aided"] as? Bool) == save.aided, "\(name) play.aided")
        #expect((play["outcome"] as? String) == save.play.outcome.canonicalText, "\(name) canonical outcome text")
        #expect((play["phases"] as? [Int]) == save.play.setting.phases, "\(name) phases in chamber order")
        #expect((play["harmonics"] as? [Int]) == save.play.setting.harmonics, "\(name) harmonics in packet order")
        #expect(StrictJSON.integer(play["moves"]) == save.play.moves, "\(name) moves")
        #expect(StrictJSON.integer(play["lastTick"]) == save.play.lastTick, "\(name) last tick")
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
        let pinned: String = Self.pinnedSaveDigests[name] ?? PrismSaveStates.unpinned
        if pinned != PrismSaveStates.unpinned { #expect(pinned == hex, "\(name) pinned save digest") }
    }

    @Test func theDigestPinsAreWellFormed() {
        var placeholders: [String] = []
        for name in PrismSaveStates.names {
            let pin: String = Self.pinnedSaveDigests[name] ?? ""
            if pin == PrismSaveStates.unpinned {
                placeholders.append(name)
                Issue.record("\(name) is not pinned")
            } else {
                #expect(pin.count == 64 && pin.allSatisfy(\.isHexDigit), "\(name) pin is 64 hex digits")
            }
        }
        #expect(Self.pinnedSaveDigests.count == PrismSaveStates.names.count, "one pin slot per state")
        // Every state is pinned after two agreeing host runs; a placeholder fails, so nothing is skipped.
        print("PROBE save-digest-pins placeholders=\(placeholders.count) \(placeholders.joined(separator: ","))")
    }

    @Test func theStatesHoldTheirFixtureFacts() async throws {
        for named in try await PrismSaveStates.everything() {
            let save: PhasePrismSave = named.driver.core.save
            let spec: PrismSaveSpec = named.spec
            #expect(save.level == spec.level, "\(named.name) level")
            let text: String = save.play.outcome.canonicalText
            #expect(text == spec.outcome, "\(named.name): \(text)")
            #expect(save.play.moves == spec.moves, "\(named.name) moves")
            #expect(save.progress.solved.count == spec.solved, "\(named.name) solved")
            #expect(save.kept.count == spec.solved, "\(named.name): one kept solution per witness solve")
            let level: PhasePrismLevel = try PrismSaveStates.entry(save.level).level
            #expect(save.play.moves <= level.budget, "\(named.name) within the budget")
            #expect(save.play.setting.phases.count == level.chambers.count, "\(named.name) one phase per chamber")
            #expect(save.play.setting.harmonics.count == level.packets.count, "\(named.name) one harmonic per packet")
            #expect(save.play.levelFingerprint == level.fingerprint, "\(named.name) level fingerprint")
            #expect(PrismOutcome(canonicalText: spec.outcome) == save.play.outcome, "\(named.name) outcome parses")
            #expect(PhasePrismPlay.restoreCheck(level: level, state: save.play) == .valid,
                    "\(named.name) passes the restore check")
        }
    }

    @Test func theStatesHoldTheirFacts() async throws {
        let first: PrismCurriculumEntry = try PrismSaveStates.entry("pp-001")
        let one: PhasePrismLevel = first.level
        let fresh: PhasePrismSave = try await PrismSaveStates.state("fresh").driver.core.save
        #expect(fresh.level == "pp-001" && fresh.play == Self.startState(one) && !fresh.aided)
        #expect(fresh.progress.solved.isEmpty && fresh.progress.unaided.isEmpty && fresh.progress.cards.isEmpty)
        #expect(fresh.kept.isEmpty && fresh.settings == GuideSettings.standard)
        // pp-001 (the catalog): one adjustable chamber at phase 1, one packet locked at harmonic 1, budget 5; the
        // witness turns chamber 0 by +1 to the target phase 2.
        #expect(one.chambers.count == 1 && one.chambers[0].adjustable && one.chambers[0].phase == 1)
        #expect(one.packets.count == 1 && one.packets[0].allowed == [1] && one.budget == 5)
        #expect(first.moves == [PrismMove(variable: .chamber(0), direction: 1)])
        // Mid-level pp-081: the first 3 witness turns, a harmonic back, a chamber back, a chamber forward.
        let eightyOne: PrismCurriculumEntry = try PrismSaveStates.entry("pp-081")
        let mid: PhasePrismSave = try await PrismSaveStates.state("mid-pp-081").driver.core.save
        let firstThree: [PrismMove] = Array(eightyOne.moves.prefix(3))
        #expect(firstThree == [PrismMove(variable: .harmonic(packet: 0), direction: -1),
                               PrismMove(variable: .chamber(0), direction: -1),
                               PrismMove(variable: .chamber(2), direction: 1)], "the catalog checked 2026-12-11")
        #expect(mid.play.setting == (try PrismSaveStates.setting(after: firstThree, on: eightyOne.level)))
        #expect(mid.play.moves == 3 && mid.play.outcome == .open && !mid.aided)
        #expect(mid.progress.solved.count == 80 && mid.kept.count == 80)
        // pp-041: the first witness turn moves packet 0's harmonic from 1 to 3 (allowed [1, 3]).
        let fortyOne: PrismCurriculumEntry = try PrismSaveStates.entry("pp-041")
        let tuned: PhasePrismSave = try await PrismSaveStates.state("pp-041-harmonic").driver.core.save
        #expect(fortyOne.moves.first == PrismMove(variable: .harmonic(packet: 0), direction: 1))
        #expect(fortyOne.level.packets[0].allowed == [1, 3] && fortyOne.level.startSetting.harmonics == [1])
        #expect(tuned.play.setting.harmonics == [3] && tuned.play.setting.phases == fortyOne.level.startSetting.phases)
        #expect(tuned.play.moves == 1)
        // pp-002: both witness turns, the second −1; at the target, not committed.
        let two: PrismCurriculumEntry = try PrismSaveStates.entry("pp-002")
        let back: PhasePrismSave = try await PrismSaveStates.state("pp-002-back-turn").driver.core.save
        #expect(two.moves.count == 2 && two.moves[1].direction == -1)
        #expect(back.play.setting == two.target && back.play.setting.phases == [2, 2])
        #expect(back.level == "pp-002" && back.play.moves == 2 && back.play.outcome == .open)
        // pp-096 after 4 witness turns: 8 chambers on 6 lanes and 8 layers; its fixed chambers keep their phases.
        let ninetySix: PrismCurriculumEntry = try PrismSaveStates.entry("pp-096")
        let deep: PhasePrismSave = try await PrismSaveStates.state("mid-pp-096").driver.core.save
        #expect(ninetySix.level.chambers.count == 8 && ninetySix.level.lanes == 6 && ninetySix.level.layers == 8)
        #expect(deep.play.setting == (try PrismSaveStates.setting(after: Array(ninetySix.moves.prefix(4)),
                                                                  on: ninetySix.level)))
        for (index, chamber) in ninetySix.level.chambers.enumerated() where !chamber.adjustable {
            #expect(deep.play.setting.phases[index] == chamber.phase, "pp-096 fixed chamber \(index) untouched")
        }
        // Out of moves: chamber 0 turned −1 five times (1, 0, 3, 2, 1, 0): 5 of 5 moves, open, not the target.
        let out: PhasePrismSave = try await PrismSaveStates.state("out-of-moves").driver.core.save
        #expect(out.play.outcome == .open && out.play.moves == one.budget && out.play.setting.phases == [0])
        // A failed check on a dim bead: the catalog contrast of pp-001.
        let dim: PhasePrismSave = try await PrismSaveStates.state("failed-bead").driver.core.save
        let dimJudgement: PrismJudgement = .beadDim(packet: 0, layer: 2, lane: 0, numerator: 8, denominator: 16)
        #expect(dim.play.outcome == .failedCommit(dimJudgement) && dim.play.setting.phases == [3])
        #expect(first.contrast?.reason == dimJudgement, "the catalog contrast of pp-001")
        // A failed check on a lit trap: pp-021 with chamber 1 turned back (R03-G08-07's feedback play).
        let trap: PhasePrismSave = try await PrismSaveStates.state("failed-trap").driver.core.save
        let trapJudgement: PrismJudgement = .trapLit(trap: 0, packet: 0, numerator: 16, denominator: 16)
        #expect(trap.play.outcome == .failedCommit(trapJudgement) && trap.play.moves == 1)
        // Solved: pp-021's witness and a commit, kept with ticks 1 … n and a commit last.
        let twentyOne: PrismCurriculumEntry = try PrismSaveStates.entry("pp-021")
        let solved: PhasePrismSave = try await PrismSaveStates.state("solved").driver.core.save
        #expect(solved.play.outcome == .solved && solved.level == "pp-021")
        #expect(solved.progress.solved.count == 21 && solved.progress.unaided.contains("pp-021"))
        let kept: PrismKeptSolution = try #require(solved.kept.last)
        #expect(kept.level == "pp-021" && kept.actions == PrismSaveStates.witnessActions(twentyOne))
        #expect(kept.moves == twentyOne.moves.count)
        let all: PhasePrismSave = try await PrismSaveStates.state("all-100").driver.core.save
        #expect(all.progress.solved.count == 100 && all.kept.count == 100 && all.level == "pp-100")
        #expect(all.progress.unaided.count == 100)
        #expect(PrismLevelList(progress: all.progress).allSolved)
        var sortedLevels: [String] = []
        for solution in all.kept { sortedLevels.append(solution.level) }
        #expect(sortedLevels == sortedLevels.sorted(), "kept sorted by level")
        let aided: PhasePrismSave = try await PrismSaveStates.state("aided").driver.core.save
        #expect(aided.aided && aided.level == "pp-021" && aided.play.outcome == .open)
        #expect(aided.play.setting == (try PrismSaveStates.setting(after: twentyOne.moves, on: twentyOne.level)))
        #expect(!aided.progress.solved.contains("pp-021"))
        let changed: PhasePrismSave = try await PrismSaveStates.state("settings-changed").driver.core.save
        #expect(!changed.settings.tutorial && changed.settings.clues == Choice.on)
        #expect(changed.play == fresh.play && changed.progress == fresh.progress)
    }

    @Test func theFixtureNamesTheStates() throws {
        let specs: [PrismSaveSpec] = try PrismSaveStates.specs()
        var names: [String] = []
        var extras: [String] = []
        for spec in specs {
            #expect(spec.steps.first?.run != nil, "\(spec.name) starts with a run")
            if spec.extra { extras.append(spec.name) } else { names.append(spec.name) }
        }
        #expect(names == PrismSaveStates.names && extras == PrismSaveStates.extraNames)
    }

    // MARK: - US2: migration (T-014)

    @Test func schemaOneProgressMigratesToSchemaTwo() throws {
        let catalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        let fixtures: [[String: Any]] = try Self.fixtureList("migrations")
        #expect(fixtures.count == 6)
        #expect(Core.migrations.currentVersion == 2 && PhasePrismSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        for spec in fixtures {
            let name: String = try #require(spec["name"] as? String)
            let canonical: String = try #require(spec["canonical"] as? String)
            let progress: PrismProgress = try PrismProgress.decode(Data(canonical.utf8))
            let pinned: String = try #require(spec["sha256"] as? String)
            #expect(progress.digest == pinned, "\(name): the copied fixture is the R03-G08-07 one")
            let input: [String: Any] = try Self.object(Data(canonical.utf8))
            let chained: [String: Any] = try Core.migrations.migrate(input, from: 1)
            let direct: [String: Any] = try PhasePrismSave.migrateOneToTwo(input)
            let data: Data = try Self.serialized(chained)
            #expect(data == (try Self.serialized(direct)), "\(name): the chain runs the one step")
            switch Self.decoded(data, catalog) {
            case .success(let save):
                let levelID: String = progress.last ?? "pp-001"
                let level: PhasePrismLevel = try PrismSaveStates.entry(levelID).level
                #expect(save.progress == progress, "\(name) progress kept")
                #expect(save.progress.solved == progress.solved && save.progress.unaided == progress.unaided)
                #expect(save.progress.cards == progress.cards && save.progress.tutorialStep == progress.tutorialStep)
                #expect(save.progress.encoded() == Data(canonical.utf8), "\(name) progress bytes kept")
                #expect(save.level == levelID, "\(name) level")
                #expect(save.play == Self.startState(level), "\(name) play at the level's start setting")
                #expect(save.play.setting == level.startSetting && save.play.moves == 0)
                #expect(save.play.lastTick == 0 && save.play.outcome == .open)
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
        let duplicate: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"pp-001\",\"pp-001\"],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let bad: [String: Any] = try Self.object(Data(duplicate.utf8))
        #expect(throws: (any Error).self) { _ = try PhasePrismSave.migrateOneToTwo(bad) }
        #expect(throws: (any Error).self) { _ = try Core.migrations.migrate(bad, from: 1) }
        // A progress whose unaided level is not solved fails the step too.
        let unaided: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0,"
            + "\"unaided\":[\"pp-002\"]}"
        let notSolved: [String: Any] = try Self.object(Data(unaided.utf8))
        #expect(throws: (any Error).self) { _ = try PhasePrismSave.migrateOneToTwo(notSolved) }
        // A progress of another game's prefix fails the step.
        let foreign: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"bf-001\"],\"tutorialStep\":0,"
            + "\"unaided\":[]}"
        let other: [String: Any] = try Self.object(Data(foreign.utf8))
        #expect(throws: (any Error).self) { _ = try PhasePrismSave.migrateOneToTwo(other) }
    }

    // MARK: - US2: malformed saves (T-014)

    @Test func malformedSavesAreRefusedWithTheirReasons() async throws {
        let catalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        let specs: [[String: Any]] = try Self.fixtureList("malformed")
        #expect(specs.count >= 12)
        var seen: Set<String> = []
        var names: Set<String> = []
        for spec in specs {
            let name: String = try #require(spec["name"] as? String)
            #expect(!names.contains(name), "\(name) is unique")
            names.insert(name)
            let refusalName: String = try #require(spec["refusal"] as? String)
            let value: String = (spec["value"] as? String) ?? ""
            let expected: PrismSaveRefusal = try #require(Self.refusal(refusalName, value), "\(name) refusal")
            var data: Data
            if let raw = spec["raw"] as? String {
                data = Data(raw.utf8)
            } else {
                let base: String = try #require(spec["base"] as? String)
                let edits: [[String: Any]] = (spec["edits"] as? [[String: Any]]) ?? []
                let saved: Data = try await PrismSaveStates.state(base).driver.core.save.encoded()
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
                #expect(refusal.code == "r03-g08.save." + refusalName, "\(name) code")
                seen.insert(refusalName)
            }
        }
        let reasons: Set<String> = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay",
                                    "statusMismatch", "badSolution", "badSettings"]
        #expect(seen == reasons, "one or more malformed saves per refusal reason")
        // The cases the task names (T-R03G0808-014) and the spec's counterexamples are all in the fixture.
        let named: [String] = ["too-large-65537-bytes", "extra-key", "missing-key", "locked-level",
                               "bad-settings-clues", "unknown-outcome-text", "non-string-outcome",
                               "phases-not-array", "phases-string-element", "harmonics-string-element",
                               "counterexample-1-pp-002-solved", "counterexample-2-fixed-chamber-turned",
                               "counterexample-2-harmonic-off-list", "counterexample-4-pp-061-target-one-move",
                               "parity-pp-001-phase-2-two-moves", "phase-four", "phase-minus-one",
                               "failed-commit-tick-equals-moves", "impossible-not-certified"]
        for required in named { #expect(names.contains(required), "the fixture has \(required)") }
    }

    @Test func theMalformedBasesHoldTheFactsTheirEditsAssume() async throws {
        // Counterexample 1: pp-002 at its start setting [1, 3]; its witness needs two turns to [2, 2], so a commit
        // there is never solved.
        let two: PhasePrismLevel = try PrismSaveStates.entry("pp-002").level
        #expect(two.startSetting.phases == [1, 3] && two.startSetting.harmonics == [1])
        #expect(PhasePrismCrystal.judge(two, two.startSetting) != .solved)
        #expect(!two.certifiedImpossible)
        // Counterexample 2 (pp-041): chamber 0 fixed at 2, chambers 1 and 2 adjustable, chamber 3 fixed at 3; packet
        // 0 at harmonic 1 of [1, 3]; budget 7.
        let fortyOne: PhasePrismLevel = try PrismSaveStates.entry("pp-041").level
        #expect(fortyOne.chambers.count == 4 && !fortyOne.chambers[0].adjustable && fortyOne.chambers[0].phase == 2)
        #expect(fortyOne.chambers[1].adjustable && fortyOne.chambers[2].adjustable)
        #expect(!fortyOne.chambers[3].adjustable && fortyOne.chambers[3].phase == 3)
        #expect(fortyOne.packets.count == 1 && fortyOne.packets[0].allowed == [1, 3] && fortyOne.budget == 7)
        #expect(!fortyOne.packets[0].allowed.contains(2), "harmonic 2 is off packet 0's list")
        // Counterexample 4 (pp-061): its target lies 6 turns from the start; budget 8.
        let sixtyOne: PrismCurriculumEntry = try PrismSaveStates.entry("pp-061")
        #expect(sixtyOne.level.startSetting.phases == [3, 0, 1, 2, 0, 3])
        #expect(sixtyOne.target.phases == [1, 0, 3, 2, 2, 3] && sixtyOne.moves.count == 6)
        #expect(PhasePrismCrystal.dialSteps(sixtyOne.level, from: sixtyOne.level.startSetting,
                                            to: sixtyOne.target) == 6)
        #expect(sixtyOne.level.budget == 8)
        // pp-001: one adjustable chamber at phase 1 (ring of 4), no trap, no adjustable packet, budget 5, not
        // certified impossible; phase 2 lies 1 turn away (an odd excess with 2 moves: the parity case).
        let one: PhasePrismLevel = try PrismSaveStates.entry("pp-001").level
        #expect(one.traps.isEmpty && one.budget == 5 && !one.certifiedImpossible && !one.packets[0].isAdjustable)
        #expect(PhasePrismCrystal.dialSteps(one, from: one.startSetting,
                                            to: PrismSetting(phases: [2], harmonics: [1])) == 1)
        // The failed-bead state's commit gives the dim bead, so another bead text or a trap is a mismatch; its last
        // tick is its moves + 1 (the commit came after the 2 turns).
        let dim: PhasePrismSave = try await PrismSaveStates.state("failed-bead").driver.core.save
        #expect(PhasePrismCrystal.judge(one, dim.play.setting)
                == .beadDim(packet: 0, layer: 2, lane: 0, numerator: 8, denominator: 16))
        #expect(dim.play.moves == 2 && dim.play.lastTick == 3)
        // The solved state's setting solves pp-021, so a failed check there is a mismatch.
        let solved: PhasePrismSave = try await PrismSaveStates.state("solved").driver.core.save
        let twentyOne: PhasePrismLevel = try PrismSaveStates.entry("pp-021").level
        #expect(PhasePrismCrystal.judge(twentyOne, solved.play.setting) == .solved)
        // Bases at a level's start keep tick 0.
        #expect(try await PrismSaveStates.state("pp-002-start").driver.core.save.play.lastTick == 0)
    }

    @Test func theClosedFormEdgesTheSpecNamesValidDecode() async throws {
        // Spec Edge Cases: a phase of exactly 3 is valid; pp-001 at phase 2 with 1 or 3 moves is valid (2 is not,
        // in the malformed list); pp-061 at its target with its witness's 6 moves is valid (5 is not).
        let catalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        let cases: [(base: String, phases: [Int], moves: Int)] = [("fresh", [3], 2), ("fresh", [2], 1),
                                                                  ("fresh", [2], 3),
                                                                  ("pp-061-start", [1, 0, 3, 2, 2, 3], 6)]
        for item in cases {
            let data: Data = try await Self.editedSave(item.base, sets: [(path: ["play", "phases"], value: item.phases),
                                                                       (path: ["play", "moves"], value: item.moves),
                                                                       (path: ["play", "lastTick"],
                                                                        value: item.moves)])
            switch Self.decoded(data, catalog) {
            case .success(let save):
                #expect(save.play.setting.phases == item.phases && save.play.moves == item.moves)
                #expect(save.play.outcome == .open && save.encoded() == data, "\(item.base) \(item.phases)")
            case .failure(let refusal):
                Issue.record("\(item.base) phases \(item.phases) with \(item.moves) moves refused: \(refusal.code)")
            }
        }
    }

    @Test func aKeptSolutionAboveSixtyFourActionsIsRefusedStrictlyAndDroppedOnReconcile() async throws {
        let catalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        // 32 pairs of chamber-0 turns (−1, +1), the witness turn and a commit: 66 actions (over the budget too).
        var long: [Any] = []
        var tick: Int = 1
        for _ in 0..<32 {
            long.append(["phase": ["chamber": 0, "direction": -1, "tick": tick]])
            long.append(["phase": ["chamber": 0, "direction": 1, "tick": tick + 1]])
            tick += 2
        }
        long.append(["phase": ["chamber": 0, "direction": 1, "tick": tick]])
        long.append(["commit": ["tick": tick + 1]])
        #expect(long.count == 66)
        let longData: Data = try await Self.editedSave("pp-001-solved", path: ["kept", "0", "actions"], value: long)
        #expect(Self.decoded(longData, catalog) == .failure(.badSolution("pp-001")), "66 actions")
        // A duplicate kept level is a bad solution.
        let solved: Any = try Self.object(try await PrismSaveStates.state("pp-001-solved").driver.core.save
            .encoded())
        let solvedKept: [Any] = try #require((solved as? [String: Any])?["kept"] as? [Any])
        let twice: Data = try Self.serialized(try Self.edited(solved, path: ["kept"], op: "set",
                                                              newValue: solvedKept + solvedKept))
        #expect(Self.decoded(twice, catalog) == .failure(.badSolution("pp-001")), "a duplicate kept level")
        // An unsorted kept list (the first two of mid-pp-081's 80 swapped) is a bad solution.
        let mid: Any = try Self.object(try await PrismSaveStates.state("mid-pp-081").driver.core.save.encoded())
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
        let reconciled: (save: PhasePrismSave, dropped: Int) =
            try PhasePrismSave.decodeReconciling(longData, catalog: catalog)
        #expect(reconciled.dropped == 1 && reconciled.save.kept.isEmpty)
        #expect(reconciled.save.progress.solved == ["pp-001"], "the level stays solved")
    }

    @Test func counterexampleThreeIsDroppedOnReconcile() async throws {
        // Counterexample 3: a kept solution for pp-001 that is pp-041's witness: its first action, a harmonic turn of
        // packet 0, is refused `harmonicLocked` on pp-001 (one allowed harmonic), so it is dropped on restore, the
        // level stays solved and the count is 1.
        let catalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        let fortyOne: PrismCurriculumEntry = try PrismSaveStates.entry("pp-041")
        let one: PhasePrismLevel = try PrismSaveStates.entry("pp-001").level
        var play: PhasePrismPlay = PhasePrismPlay(level: one)
        let witness: [PhasePrismAction] = PrismSaveStates.witnessActions(fortyOne)
        #expect(play.apply(witness[0]) == .failure(PrismRejection(reason: .harmonicLocked)))
        var actions: [Any] = []
        for action in witness {
            let encoded: Data = try JSONEncoder().encode(action)
            actions.append(try JSONSerialization.jsonObject(with: encoded))
        }
        var object: Any = try Self.object(try await PrismSaveStates.state("pp-001-solved").driver.core.save
            .encoded())
        object = try Self.edited(object, path: ["kept", "0", "actions"], op: "set", newValue: actions)
        object = try Self.edited(object, path: ["kept", "0", "moves"], op: "set", newValue: fortyOne.moves.count)
        let data: Data = try Self.serialized(object)
        #expect(Self.decoded(data, catalog) == .failure(.badSolution("pp-001")))
        let reconciled: (save: PhasePrismSave, dropped: Int) =
            try PhasePrismSave.decodeReconciling(data, catalog: catalog)
        #expect(reconciled.dropped == 1 && reconciled.save.kept.isEmpty)
        #expect(reconciled.save.progress.solved == ["pp-001"], "the level stays solved")
    }

    @Test func theSizeLimitIsCheckedOnRawBytes() async throws {
        let catalog: PhasePrismGame.Catalog = try PrismSaveStates.gameCatalog()
        #expect(PhasePrismSave.maxBytes == 65_536)
        let save: PhasePrismSave = try await PrismSaveStates.state("fresh").driver.core.save
        // A valid save padded with trailing spaces to exactly 64 KiB is accepted (edge case); one byte more is not.
        var exact: Data = save.encoded()
        exact.append(Data(repeating: 0x20, count: PhasePrismSave.maxBytes - exact.count))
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
        #expect(PrismSaveRefusal.tooLarge.code == "r03-g08.save.tooLarge")
    }

    @Test func refusalCodesAreStable() {
        #expect(PrismCodes.codePrefix == "r03-g08")
        let refusals: [PrismSaveRefusal] = [.damaged, .tooLarge, .unknownLevel("pp-101"), .lockedLevel("pp-005"),
                                            .invalidPlay, .statusMismatch, .badSolution("pp-001"), .badSettings]
        let names: [String] = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                               "badSolution", "badSettings"]
        for index in 0..<refusals.count { #expect(refusals[index].code == "r03-g08.save." + names[index]) }
    }
}
