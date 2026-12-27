// ColorVaultsSaveTests — feature R03-G16-08 T-R03G1608-014, 020, 021, 024, 027 (agent B) (FR-R03G1608-001 … 005, 008,
// 011; SC-R03G1608-001, 002, 003, 006; spec US1, US2, US3, US5; data-model.md; contracts/persistence.md). Written from
// the contract, before the code it proves. Form of the Polar Waveglass save tests (R03-G09-08).
// - `ColorVaultsSaveStates` builds the 14 states of data-model.md and four bases of the malformed saves by driving
//   `ColorVaultsExperienceCore` with its own controls along one witness run; no setting is written by hand. The recipes
//   and the facts they are compared with stand in Fixtures/save-fixtures.json. `ColorVaultsExperienceCoreTests` uses
//   the same builder.
// - Each of the 14 saves decodes to an equal save and encodes to the same bytes. The SHA-256 is printed as
//   `PROBE save-digest <name> <hex>` and compared with its pin. A pin that is still "PIN" fails only
//   `theSaveDigestPinsAreWellFormed`.
// - The six schema 1 progresses of R03-G16-07 become schema 2 saves with every fact kept; schema 3, a damaged progress
//   and a last level that is locked are refused.
// - The 57 malformed saves are refused for their reasons; their valid neighbours decode; the size limit is checked on
//   the raw bytes; no flipped bit crashes the decode.
// - The saves hold only the fields of the form. A save built from long solutions and the computed upper bound fit into
//   65,536 bytes (`PROBE save-size`, `PROBE save-time`).
// - Faults of a kept entry are dropped and counted when reconciling; an entry of a wrong form is damaged either way.
// Explicit types, plain loops; no random source; the only clock is that of the printed save time, never asserted.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import ColorVaultsCore
@testable import ColorVaultsScene

/// Why building or reading a test state failed (a refused action is the shared `CoreDriverError.refused`).
enum ColorVaultsStateError: Error, Sendable {
    case missing(String)
    case unexpected(String)
}

/// One step of a saved state's recipe (exactly one of `run`, `open`, `witness` and `control` is set).
struct ColorVaultsSaveStep: Decodable, Sendable {
    /// The witness run through this level (first step only; 0 is a fresh prepare).
    let run: Int?
    /// `level.open` of this level number.
    let open: Int?
    /// The level number whose first `count` witness turns are sent (all of them when `count` is nil).
    let witness: Int?
    /// The number of witness turns sent.
    let count: Int?
    /// A core control sent with `values`.
    let control: String?
    /// The control's values.
    let values: [Double]?
}

/// What a built state is compared with; the builder never reads it.
struct ColorVaultsSaveFacts: Decodable, Sendable {
    let level: String
    let shifts: [Int]
    let moves: Int
    /// The last tick, or nil for JSON null.
    let lastTick: Int?
    /// The canonical outcome text.
    let outcome: String
    let aided: Bool
    /// The number of solved levels.
    let solved: Int
    let cards: [String]
    let tutorialStep: Int
    let tutorial: Bool
    /// The clue choice: "system", "on" or "off".
    let clues: String
}

/// One named state of the fixture: its recipe and its facts.
struct ColorVaultsSaveSpec: Decodable, Sendable {
    let name: String
    /// True for a base of the malformed saves beyond the 14 states.
    let extra: Bool
    let steps: [ColorVaultsSaveStep]
    let facts: ColorVaultsSaveFacts
}

/// The part of the fixture the builder reads.
struct ColorVaultsSaveFixture: Decodable, Sendable {
    /// The states in build order.
    let saves: [ColorVaultsSaveSpec]
}

/// One named saved state.
struct ColorVaultsNamedState: Sendable {
    /// The state's name, used in the probes and the pinned digests.
    let name: String
    /// The driver holding the core in that state.
    let driver: CoreDriver<ColorVaultsExperienceCore>
    /// True for a base of the malformed saves beyond the 14 states.
    let isExtra: Bool
}

/// The 14 saved states and the four extra bases, built once per process by playing.
enum ColorVaultsSaveStates {
    typealias Driver = CoreDriver<ColorVaultsExperienceCore>

    /// The placeholder of a digest that is not pinned yet.
    static let unpinned: String = "PIN"
    /// The names of the 14 states, in the order of data-model.md.
    static let names: [String] = ["fresh", "back-at-start", "wrapped-shift", "mid-cv-081", "largest-cv-096",
                                  "out-of-moves", "failed-hue", "failed-leak", "failed-hue-and-leak",
                                  "failed-hue-and-clash", "solved", "all-100", "aided", "guide-facts"]
    /// The bases of the malformed saves beyond the 14.
    static let extraNames: [String] = ["cv-001-solved", "cv-002-start", "cv-021-start", "cv-081-start"]

    /// The bundled curriculum (the game's own cache).
    static func catalog() throws -> ColorVaultsCurriculum {
        try ColorVaultsGame.loadCatalog()
    }

    /// The catalog entry of level `number` (1 … 100).
    static func entry(_ number: Int) throws -> VaultCurriculumEntry {
        let entries: [VaultCurriculumEntry] = try catalog().entries
        guard number >= 1, number <= entries.count else { throw ColorVaultsStateError.missing("level \(number)") }
        return entries[number - 1]
    }

    /// `turns` on ticks 1 … n and a commit at n + 1 as a kept solution of `level`: the form a solve leaves.
    static func solution(_ level: String, _ turns: [DialTurn]) -> VaultKeptSolution {
        var actions: [ColorVaultsAction] = []
        for turn in turns {
            actions.append(.turn(gate: "g\(turn.control)", direction: turn.direction, tick: actions.count + 1))
        }
        actions.append(.commit(tick: actions.count + 1))
        return VaultKeptSolution(level: level, actions: actions, moves: turns.count)
    }

    /// `turn` repeated `count` times.
    static func turns(gate: Int, _ direction: Int, count: Int) throws -> [DialTurn] {
        guard let turn = DialTurn(control: gate, direction: direction) else {
            throw ColorVaultsStateError.unexpected("direction \(direction)")
        }
        return Array(repeating: turn, count: count)
    }

    /// The bytes of Fixtures/save-fixtures.json in the test bundle.
    static func fixtureData() throws -> Data {
        guard let url = Bundle.module.url(forResource: "save-fixtures", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            throw ColorVaultsStateError.missing("Fixtures/save-fixtures.json")
        }
        return try Data(contentsOf: url)
    }

    /// The fixture's states in build order.
    static func specs() throws -> [ColorVaultsSaveSpec] {
        try JSONDecoder().decode(ColorVaultsSaveFixture.self, from: try fixtureData()).saves
    }

    // MARK: Building

    /// The build, started once per process.
    static let built: Task<[ColorVaultsNamedState], any Error> = Task { () async throws -> [ColorVaultsNamedState] in
        try await build()
    }

    /// The 14 states in the order of `names`, then the bases in the order of `extraNames`.
    static func everything() async throws -> [ColorVaultsNamedState] {
        try await built.value
    }

    /// The 14 states in the order of `names`.
    static func states() async throws -> [ColorVaultsNamedState] {
        var list: [ColorVaultsNamedState] = []
        for named in try await everything() where !named.isExtra { list.append(named) }
        return list
    }

    /// The state or base named `name`.
    static func state(_ name: String) async throws -> ColorVaultsNamedState {
        for named in try await everything() where named.name == name { return named }
        throw ColorVaultsStateError.missing("state \(name)")
    }

    /// Sends the first `count` witness turns of level `number` (all of them when nil), without a commit.
    static func playWitness(_ number: Int, count: Int?, on driver: inout Driver) throws {
        for turn in try entry(number).turns.prefix(count ?? Int.max) {
            try driver.must("vault.turn", [Double(turn.control), Double(turn.direction)])
        }
    }

    /// The driver after the witness run through each level: index n holds the run through level n (0 is fresh).
    static func witnessRun() async throws -> [Driver] {
        var driver: Driver = Driver(core: try await ColorVaultsExperienceCore.prepare(seed: 0))
        var runs: [Driver] = [driver]
        for number in 1...(try catalog().entries.count) {
            try driver.must("level.open", [Double(number)])
            try playWitness(number, count: nil, on: &driver)
            try driver.must("play.commit")
            let text: String = driver.core.session.save.play.outcome.canonicalText
            guard text == "solved" else { throw ColorVaultsStateError.unexpected("level \(number) ended \(text)") }
            runs.append(driver)
        }
        return runs
    }

    /// Carries out one recipe step after the first.
    static func apply(_ step: ColorVaultsSaveStep, to driver: inout Driver) throws {
        if let number = step.open {
            try driver.must("level.open", [Double(number)])
        } else if let number = step.witness {
            try playWitness(number, count: step.count, on: &driver)
        } else if let control = step.control {
            try driver.must(control, step.values ?? [])
        } else {
            throw ColorVaultsStateError.unexpected("a recipe step without open, witness or control")
        }
    }

    /// Builds every state of the fixture and checks their names.
    static func build() async throws -> [ColorVaultsNamedState] {
        let list: [ColorVaultsSaveSpec] = try specs()
        var found: [String] = []
        for spec in list { found.append(spec.name) }
        guard found == names + extraNames else { throw ColorVaultsStateError.unexpected("fixture saves \(found)") }
        let runs: [Driver] = try await witnessRun()
        var states: [ColorVaultsNamedState] = []
        for spec in list {
            guard let first = spec.steps.first, let through = first.run, runs.indices.contains(through) else {
                throw ColorVaultsStateError.unexpected("\(spec.name) does not start with a run")
            }
            var driver: Driver = runs[through]
            for step in spec.steps.dropFirst() { try apply(step, to: &driver) }
            states.append(ColorVaultsNamedState(name: spec.name, driver: driver, isExtra: spec.extra))
        }
        return states
    }

    // MARK: Editing

    /// `value` with the edit at `path` applied: "set" puts `newValue` there (adding a missing key), "remove" deletes
    /// the key or the array element. An array index is a decimal string.
    static func edited(_ value: Any, path: ArraySlice<String>, op: String, newValue: Any?) throws -> Any {
        guard let key = path.first else { return newValue ?? NSNull() }
        let rest: ArraySlice<String> = path.dropFirst()
        if var object = value as? [String: Any] {
            if rest.isEmpty && op == "remove" {
                object[key] = nil
            } else {
                object[key] = try edited(object[key] ?? NSNull(), path: rest, op: op, newValue: newValue)
            }
            return object
        }
        if var array = value as? [Any], let index = Int(key), array.indices.contains(index) {
            if rest.isEmpty && op == "remove" {
                array.remove(at: index)
            } else {
                array[index] = try edited(array[index], path: rest, op: op, newValue: newValue)
            }
            return array
        }
        throw ColorVaultsStateError.missing("edit path \(Array(path))")
    }

    /// The JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ColorVaultsStateError.unexpected("not a JSON object")
        }
        return object
    }

    /// The save of state `name` with every `(path, value)` set in order, written again as canonical JSON.
    static func editedSave(_ name: String, sets: [(path: [String], value: Any)]) async throws -> Data {
        var base: Any = try object(try await state(name).driver.core.session.save.encoded())
        for item in sets { base = try edited(base, path: item.path[...], op: "set", newValue: item.value) }
        return StrictJSON.canonical(base)
    }
}

@Suite struct ColorVaultsSaveTests {
    typealias Core = ColorVaultsExperienceCore
    typealias States = ColorVaultsSaveStates

    /// The pinned SHA-256 of each state's save bytes. The lead replaces "PIN" by the printed values after two agreeing
    /// host runs on one tree; a value of the planning model is never copied in.
    static let pinnedSaveDigests: [String: String] = [
        "fresh": "ac36ebaa6dbcb4357e51d3b5fab8ff916db225fd6d50607bf6c773a4b8fafd29",
        "back-at-start": "0b58abb517976971cab8142c95a97e5f31ef8e954ad31e92a808ab2593121fa1",
        "wrapped-shift": "a8e6ac038a7549a5bba3a16a15fe625edb36973bfa4a9008969756e0ea0274b5",
        "mid-cv-081": "8c37041394a9eaaa0a4e8fe5c52a40510e97dfeb26d10f027a58445ddaf81692",
        "largest-cv-096": "b199bc14bcf9b5d1f0ed311ee9d27e7f2452892037363f2fdf4f2871dde72ac1",
        "out-of-moves": "fa4c4246cea13e8efd8e54ae91be1fe946a6de9acb0fa0e9c4f67cc05d7c6a3b",
        "failed-hue": "52bb15c4bedfab7a27831fd03a0a5e839178b16821adfa5e6b291cb65b75ae78",
        "failed-leak": "4790320192a79c1a3055b68832df3a61dc3f7087a09dcbaf94f99994219d4822",
        "failed-hue-and-leak": "f4b5556825e07fbdffa0d3fc3b8576ffeb8c564bec0a79536e926d398cab0755",
        "failed-hue-and-clash": "0235dd6e453964bea42a56085c1bf170906535fe28396b1f4f9e72a1b0ce387a",
        "solved": "680b11df06d898c97889321f73aaaa384bc43aaa5d01ac9ee565785f1dbf4d35",
        "all-100": "bf0bbdc14b96aef4efc025c1c0e0ce50cd4a7037f4a85a12c35fdc7d0243d9a8",
        "aided": "0e189ed23eccc870d3f323364b7d2337b1f4652ecf5864ac479ee95e454d7a2c",
        "guide-facts": "e06d0ea95b4d4dae89c9c84b497ef8be041afc4ec21771f8afba74d4ba681bdd",
    ]

    /// The numbers of malformed saves per refusal (data-model.md §Malformed saves); 57 in all.
    static let refusalCounts: [String: Int] = ["damaged": 19, "tooLarge": 1, "unknownLevel": 2, "lockedLevel": 1,
                                               "invalidPlay": 22, "statusMismatch": 5, "badSolution": 5,
                                               "badSettings": 2]

    // MARK: Helpers

    /// The fixture's array `key` of objects.
    static func fixtureList(_ key: String) throws -> [[String: Any]] {
        guard let list = try States.object(try States.fixtureData())[key] as? [[String: Any]] else {
            throw ColorVaultsStateError.missing("fixture \(key)")
        }
        return list
    }

    /// The strict decode of `data` against the bundled catalog.
    static func decoded(_ data: Data) throws -> Result<ColorVaultsSave, VaultSaveRefusal> {
        let catalog: ColorVaultsCurriculum = try States.catalog()
        do {
            return .success(try ColorVaultsSave.decode(data, catalog: catalog))
        } catch {
            return .failure(error)
        }
    }

    /// The reconciling decode's refusal of `data`, or nil when it decodes.
    static func reconcilingRefusal(_ data: Data) throws -> VaultSaveRefusal? {
        let catalog: ColorVaultsCurriculum = try States.catalog()
        do {
            _ = try ColorVaultsSave.decodeReconciling(data, catalog: catalog)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal a fixture names, or nil for an unknown name.
    static func refusal(_ name: String, _ value: String) -> VaultSaveRefusal? {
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

    /// A schema 1 progress with nothing solved and the given last level, solved list and unaided list (JSON texts).
    static func progressText(last: String = "null", solved: String = "[]", unaided: String = "[]") -> String {
        "{\"cards\":[],\"last\":" + last + ",\"schema\":1,\"solved\":" + solved + ",\"tutorialStep\":0,\"unaided\":"
            + unaided + "}"
    }

    // MARK: The 14 states (T-R03G1608-014)

    @Test func theFixtureIsWellFormed() throws {
        let object: [String: Any] = try States.object(try States.fixtureData())
        #expect(object.keys.sorted() == ["format", "malformed", "migrations", "saves", "schema"])
        #expect(StrictJSON.integer(object["schema"]) == 1)
        var names: [String] = []
        var extras: [String] = []
        for spec in try States.specs() {
            #expect(spec.steps.first?.run != nil, "\(spec.name) starts with a run")
            for step in spec.steps.dropFirst() { #expect(step.run == nil, "\(spec.name) runs once") }
            if spec.extra { extras.append(spec.name) } else { names.append(spec.name) }
        }
        #expect(names == States.names && names.count == 14)
        #expect(extras == States.extraNames && extras.count == 4)
        let migrations: [[String: Any]] = try Self.fixtureList("migrations")
        #expect(migrations.count == 6)
        for item in migrations {
            let name: String = try #require(item["name"] as? String)
            let text: String = try #require(item["canonical"] as? String)
            #expect(StableHash.sha256Hex(Array(text.utf8)) == item["sha256"] as? String, "\(name) is copied whole")
        }
        let known: Set<String> = Set(names + extras)
        var rows: Set<String> = []
        var counts: [String: Int] = [:]
        for item in try Self.fixtureList("malformed") {
            let name: String = try #require(item["name"] as? String)
            #expect(rows.insert(name).inserted, "\(name) is unique")
            let refusal: String = try #require(item["refusal"] as? String)
            counts[refusal, default: 0] += 1
            #expect((item["raw"] is String) != (item["base"] is String), "\(name) has one source")
            if let base = item["base"] as? String {
                #expect(known.contains(base), "\(name): \(base)")
                #expect((item["edits"] != nil) != (item["pad"] != nil), "\(name) is edited or padded")
            }
        }
        #expect(rows.count == 57)
        #expect(counts == Self.refusalCounts)
    }

    @Test func theStatesHoldTheirFixtureFacts() async throws {
        let specs: [ColorVaultsSaveSpec] = try States.specs()
        let built: [ColorVaultsNamedState] = try await States.everything()
        #expect(built.count == specs.count)
        for (named, spec) in zip(built, specs) {
            let save: ColorVaultsSave = named.driver.core.session.save
            let facts: ColorVaultsSaveFacts = spec.facts
            let name: String = named.name
            #expect(name == spec.name && named.isExtra == spec.extra)
            #expect(save.level == facts.level, "\(name) level")
            #expect(save.play.setting.shifts == facts.shifts, "\(name) shifts \(save.play.setting.shifts)")
            #expect(save.play.moves == facts.moves, "\(name) moves \(save.play.moves)")
            let tick: String = save.play.lastTick.map { (value: Int) -> String in String(value) } ?? "null"
            #expect(save.play.lastTick == facts.lastTick, "\(name) tick \(tick)")
            #expect(save.play.outcome.canonicalText == facts.outcome, "\(name) \(save.play.outcome.canonicalText)")
            #expect(save.aided == facts.aided, "\(name) aided")
            #expect(save.progress.solved.count == facts.solved, "\(name) solved")
            #expect(save.kept.count == facts.solved, "\(name): one kept solution per witness solve")
            #expect(save.progress.cards == facts.cards, "\(name) cards")
            #expect(save.progress.tutorialStep == facts.tutorialStep, "\(name) tutorial step")
            #expect(save.settings.tutorial == facts.tutorial, "\(name) tutorial")
            #expect(save.settings.clues.rawValue == facts.clues, "\(name) clues")
            let level: ColorVaultsLevel = try #require(ColorVaultsGame.level(save.level, in: try States.catalog()))
            #expect(save.play.levelFingerprint == level.fingerprint, "\(name) level fingerprint")
            #expect(ColorVaultsPlay.restoreCheck(level: level, state: save.play) == .valid, "\(name) restore check")
        }
        // A solve keeps its witness with ticks 1 … n and the commit last.
        let solved: ColorVaultsSave = try await States.state("solved").driver.core.session.save
        #expect(solved.kept.last == States.solution("cv-021", try States.entry(21).turns))
        #expect(solved.progress.unaided.count == 21)
        // The states 1 and 2 differ only in the last tick.
        let fresh: ColorVaultsSave = try await States.state("fresh").driver.core.session.save
        var back: VaultPlayState = try await States.state("back-at-start").driver.core.session.save.play
        #expect(back != fresh.play)
        back.lastTick = nil
        #expect(back == fresh.play)
    }

    @Test func theStatesRoundTripByteForByte() async throws {
        #expect(ColorVaultsSave.schema == 2 && ColorVaultsSave.maxBytes == 65_536)
        var digests: Set<String> = []
        for named in try await States.states() {
            let save: ColorVaultsSave = named.driver.core.session.save
            let data: Data = save.encoded()
            #expect(StrictJSON.canonical(try States.object(data)) == data, "\(named.name) is canonical JSON")
            #expect(try named.driver.core.snapshotPayload() == data, "\(named.name) is the core's payload")
            switch try Self.decoded(data) {
            case .success(let read):
                #expect(read == save, "\(named.name) decodes equal")
                #expect(read.encoded() == data, "\(named.name) encodes to the same bytes")
            case .failure(let refusal):
                Issue.record("\(named.name) refused: \(refusal.code)")
            }
            let hex: String = StableHash.sha256Hex(Array(data))
            print("PROBE save-digest \(named.name) \(hex)")
            digests.insert(hex)
            // A placeholder fails `theSaveDigestPinsAreWellFormed` instead.
            let pinned: String = Self.pinnedSaveDigests[named.name] ?? States.unpinned
            if pinned != States.unpinned { #expect(pinned == hex, "\(named.name) pinned save digest") }
        }
        #expect(digests.count == 14, "14 different saves")
        // The exact form of the smallest save (contract §Bytes).
        let expected: String = "{\"kept\":[],\"level\":\"cv-001\",\"play\":{\"aided\":false,\"lastTick\":null,"
            + "\"moves\":0,\"outcome\":\"open\",\"shifts\":[0,0]},\"progress\":" + Self.progressText()
            + ",\"settings\":{\"clues\":\"system\",\"tutorial\":true}}"
        let fresh: Data = try await States.state("fresh").driver.core.session.save.encoded()
        #expect(String(decoding: fresh, as: UTF8.self) == expected)
    }

    @Test func theSaveDigestPinsAreWellFormed() {
        #expect(Self.pinnedSaveDigests.count == States.names.count, "one pin per state")
        for name in States.names {
            let pin: String = Self.pinnedSaveDigests[name] ?? ""
            #expect(pin.count == 64 && pin.allSatisfy(\.isHexDigit), "\(name) is not pinned: \(pin)")
        }
    }

    @Test func refusalCodesAreStable() {
        #expect(VaultCodes.codePrefix == "r03-g16")
        let names: [String] = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                               "badSolution", "badSettings"]
        for name in names {
            #expect(Self.refusal(name, "cv-001")?.code == "r03-g16.save." + name)
        }
    }

    // MARK: Migration (T-R03G1608-020)

    @Test func schemaOneProgressMigratesToSchemaTwo() throws {
        #expect(Core.migrations.currentVersion == 2 && Core.schemaVersion == 2)
        for item in try Self.fixtureList("migrations") {
            let name: String = try #require(item["name"] as? String)
            let text: String = try #require(item["canonical"] as? String)
            let progress: VaultProgress = try VaultProgress.decode(Data(text.utf8))
            let input: [String: Any] = try States.object(Data(text.utf8))
            let data: Data = StrictJSON.canonical(try Core.migrations.migrate(input, from: 1))
            switch try Self.decoded(data) {
            case .success(let save):
                let id: String = progress.last ?? "cv-001"
                let level: ColorVaultsLevel = try #require(ColorVaultsGame.level(id, in: try States.catalog()))
                #expect(save.progress == progress, "\(name) keeps every fact")
                #expect(save.progress.encoded() == Data(text.utf8), "\(name) keeps the progress bytes")
                #expect(save.level == id, "\(name) level")
                #expect(save.play == ColorVaultsPlay(level: level).state, "\(name) starts its level")
                #expect(save.play.setting == level.startSetting && save.play.moves == 0, "\(name) start setting")
                #expect(save.play.lastTick == nil && save.play.outcome == .open, "\(name) no action yet")
                #expect(!save.aided && save.kept.isEmpty, "\(name) not aided, nothing kept")
                #expect(save.settings == GuideSettings.standard, "\(name) default settings")
                #expect(save.encoded() == data, "\(name) is the canonical save")
            case .failure(let refusal):
                Issue.record("\(name) refused: \(refusal.code)")
            }
        }
    }

    @Test func newerAndDamagedSchemasAreRefused() throws {
        let fresh: [String: Any] = try States.object(Data(Self.progressText().utf8))
        #expect(throws: MigrationError.newerVersion(3)) {
            _ = try Core.migrations.migrate(fresh, from: 3)
        }
        let damaged: [String] = [Self.progressText(solved: "[\"cv-001\",\"cv-001\"]"),
                                 Self.progressText(unaided: "[\"cv-002\"]"),
                                 Self.progressText(solved: "[\"pw-001\"]"),
                                 Self.progressText(last: "\"cv-101\""), "{\"schema\":1}"]
        for text in damaged {
            let input: [String: Any] = try States.object(Data(text.utf8))
            #expect(throws: (any Error).self, "\(text)") { _ = try Core.migrations.migrate(input, from: 1) }
        }
    }

    @Test func aSchemaOneProgressOnALockedLevelIsRefused() throws {
        let text: String = Self.progressText(last: "\"cv-050\"")
        let input: [String: Any] = try States.object(Data(text.utf8))
        let migrated: [String: Any] = try Core.migrations.migrate(input, from: 1)
        #expect(migrated["level"] as? String == "cv-050", "the step itself passes")
        let read: Result<ColorVaultsSave, VaultSaveRefusal> = try Self.decoded(StrictJSON.canonical(migrated))
        #expect(read == .failure(.lockedLevel("cv-050")))
    }

    // MARK: Malformed saves (T-R03G1608-021)

    @Test func malformedSavesAreRefusedWithTheirReasons() async throws {
        var counts: [String: Int] = [:]
        for item in try Self.fixtureList("malformed") {
            let name: String = try #require(item["name"] as? String)
            let reason: String = try #require(item["refusal"] as? String)
            let value: String = try #require(item["value"] as? String)
            let expected: VaultSaveRefusal = try #require(Self.refusal(reason, value), "\(name) refusal")
            var data: Data
            if let raw = item["raw"] as? String {
                data = Data(raw.utf8)
            } else {
                let base: String = try #require(item["base"] as? String)
                let saved: Data = try await States.state(base).driver.core.session.save.encoded()
                var object: Any = try States.object(saved)
                for edit in (item["edits"] as? [[String: Any]]) ?? [] {
                    let op: String = try #require(edit["op"] as? String)
                    let path: [String] = try #require(edit["path"] as? [String])
                    object = try States.edited(object, path: path[...], op: op, newValue: edit["value"])
                }
                data = StrictJSON.canonical(object)
                if let pad = StrictJSON.integer(item["pad"]) {
                    data.append(Data(repeating: 0x20, count: max(0, pad - data.count)))
                    #expect(data.count == pad, "\(name) is padded to \(pad) bytes")
                } else {
                    #expect(data != saved, "\(name) changes the save")
                }
            }
            switch try Self.decoded(data) {
            case .success:
                Issue.record("\(name) was accepted")
            case .failure(let refusal):
                #expect(refusal == expected, "\(name): \(refusal)")
                #expect(refusal.code == "r03-g16.save." + reason, "\(name) code")
                if refusal == expected { counts[reason, default: 0] += 1 }
            }
        }
        #expect(counts == Self.refusalCounts)
    }

    /// A valid play next to a malformed one.
    struct Neighbour {
        let base: String
        let shifts: [Int]
        let moves: Int
        let tick: Int
        let outcome: String
    }

    @Test func acceptedNeighboursDecode() async throws {
        let goal: [Int] = try States.entry(81).target.shifts
        #expect(try States.entry(81).moveCount == 12 && States.entry(81).level.budget == 14)
        var cases: [Neighbour] = []
        cases.append(Neighbour(base: "cv-081-start", shifts: goal, moves: 12, tick: 11, outcome: "open"))
        cases.append(Neighbour(base: "cv-081-start", shifts: goal, moves: 14, tick: 14, outcome: "open"))
        // cv-002 the long way round, and its whole budget.
        cases.append(Neighbour(base: "cv-002-start", shifts: [0, 3], moves: 8, tick: 8, outcome: "solved"))
        // Back at the start by moves, one step down through 0, and a first turn at tick 0.
        cases.append(Neighbour(base: "fresh", shifts: [0, 0], moves: 4, tick: 3, outcome: "open"))
        cases.append(Neighbour(base: "fresh", shifts: [0, 11], moves: 1, tick: 1, outcome: "open"))
        cases.append(Neighbour(base: "fresh", shifts: [0, 1], moves: 1, tick: 0, outcome: "open"))
        for item in cases {
            var sets: [(path: [String], value: Any)] = []
            sets.append((path: ["play", "shifts"], value: item.shifts))
            sets.append((path: ["play", "moves"], value: item.moves))
            sets.append((path: ["play", "lastTick"], value: item.tick))
            sets.append((path: ["play", "outcome"], value: item.outcome))
            let data: Data = try await States.editedSave(item.base, sets: sets)
            let label: String = "\(item.base) \(item.shifts) moves \(item.moves) tick \(item.tick)"
            switch try Self.decoded(data) {
            case .success(let save):
                #expect(save.play.setting.shifts == item.shifts && save.play.moves == item.moves, "\(label)")
                #expect(save.play.lastTick == item.tick && save.play.outcome.canonicalText == item.outcome, "\(label)")
                #expect(save.encoded() == data, "\(label)")
            case .failure(let refusal):
                Issue.record("\(label) refused: \(refusal.code)")
            }
        }
    }

    @Test func theSizeLimitIsCheckedOnRawBytes() async throws {
        let save: ColorVaultsSave = try await States.state("fresh").driver.core.session.save
        var data: Data = save.encoded()
        data.append(Data(repeating: 0x20, count: 65_536 - data.count))
        #expect(data.count == 65_536)
        #expect(try Self.decoded(data) == .success(save), "65,536 bytes are accepted")
        data.append(0x20)
        #expect(try Self.decoded(data) == .failure(.tooLarge), "65,537 bytes are not")
        // The size comes before any parsing: bytes that are no JSON are too large, not damaged.
        let garbage: Data = Data(repeating: 0x7B, count: 65_537)
        #expect(try Self.decoded(garbage) == .failure(.tooLarge))
        #expect(try Self.decoded(Data(garbage.dropLast())) == .failure(.damaged))
    }

    @Test func flippedBytesNeverCrash() async throws {
        let catalog: ColorVaultsCurriculum = try States.catalog()
        for named in try await States.states() {
            let data: Data = named.driver.core.session.save.encoded()
            let problems: [String] = PuzzleSaveAlteration.flippedByteProblems(data, name: named.name, catalog: catalog,
                                                                              as: ColorVaultsSave.self)
            #expect(problems.isEmpty, "\(problems)")
        }
        // Every single bit of two small saves: the decode returns, and what it accepts is a save it reads again.
        for name in ["failed-hue", "cv-001-solved"] {
            let bytes: [UInt8] = Array(try await States.state(name).driver.core.session.save.encoded())
            var refused: Int = 0
            for index in bytes.indices {
                for bit in 0..<8 {
                    var changed: [UInt8] = bytes
                    changed[index] ^= UInt8(1) << UInt8(bit)
                    switch try Self.decoded(Data(changed)) {
                    case .success(let save):
                        #expect(try Self.decoded(save.encoded()) == .success(save), "\(name) byte \(index) bit \(bit)")
                    case .failure:
                        refused += 1
                    }
                }
            }
            #expect(refused > bytes.count, "\(name): most flipped bits are refused")
        }
    }

    // MARK: The closed form and the sizes (T-R03G1608-024)

    /// Adds the path of every key of `value` to `paths`: "play.moves", "kept[].actions[].turn.gate".
    static func collectPaths(_ value: Any, at prefix: String, into paths: inout Set<String>) {
        if let object = value as? [String: Any] {
            for (key, child) in object {
                let path: String = prefix.isEmpty ? key : prefix + "." + key
                paths.insert(path)
                collectPaths(child, at: path, into: &paths)
            }
        } else if let array = value as? [Any] {
            for child in array { collectPaths(child, at: prefix + "[]", into: &paths) }
        }
    }

    @Test func savesHoldOnlyTheFieldsOfTheForm() async throws {
        let always: Set<String> = [
            "kept", "level", "play", "progress", "settings",
            "play.aided", "play.lastTick", "play.moves", "play.outcome", "play.shifts",
            "progress.cards", "progress.last", "progress.schema", "progress.solved", "progress.tutorialStep",
            "progress.unaided", "settings.clues", "settings.tutorial",
        ]
        let solution: Set<String> = [
            "kept[].actions", "kept[].level", "kept[].moves",
            "kept[].actions[].turn", "kept[].actions[].turn.direction", "kept[].actions[].turn.gate",
            "kept[].actions[].turn.tick", "kept[].actions[].commit", "kept[].actions[].commit.tick",
        ]
        #expect(ColorVaultsSave.keys == ["kept", "level", "play", "progress", "settings"])
        #expect(ColorVaultsGame.playKeys == ["aided", "lastTick", "moves", "outcome", "shifts"])
        for named in try await States.states() {
            let save: ColorVaultsSave = named.driver.core.session.save
            let data: Data = save.encoded()
            #expect(data.count <= 65_536, "\(named.name): \(data.count) bytes")
            var paths: Set<String> = []
            Self.collectPaths(try States.object(data), at: "", into: &paths)
            let expected: Set<String> = save.kept.isEmpty ? always : always.union(solution)
            #expect(paths == expected, "\(named.name): \(paths.symmetricDifference(expected).sorted())")
        }
    }

    /// The bytes of `kept` as a save holds them.
    static func keptBytes(_ kept: [VaultKeptSolution]) -> Int {
        StrictJSON.canonical(PuzzleSaveParts.keptList(kept)).count
    }

    /// The characters of a play object that depend on the play: the shifts with their commas, the moves and the
    /// outcome of a check there. Key names, the fingerprint and the largest tick have one length in every play.
    static func playText(level: ColorVaultsLevel, setting: VaultSetting, moves: Int) -> Int {
        var count: Int = setting.shifts.count + String(moves).utf8.count
        for shift in setting.shifts { count += shift < 10 ? 1 : 2 }
        return count + ColorVaultsPlay.committedOutcome(level: level, setting: setting).canonicalText.utf8.count
    }

    /// Every board of every level (each turnable gate at 0 … 11), with the whole budget spent: the number of boards
    /// and the longest `playText`.
    static func longestPlayText(_ catalog: ColorVaultsCurriculum) throws -> (boards: Int, longest: Int) {
        var boards: Int = 0
        var longest: Int = 0
        for entry in catalog.entries {
            let level: ColorVaultsLevel = entry.level
            let gates: [Int] = level.turnableGates
            let puzzle: ColorVaultsPuzzle = ColorVaultsPuzzle(level: level)
            var count: Int = 1
            for _ in gates { count *= 12 }
            for index in 0..<count {
                var shifts: [Int] = level.shifts
                var rest: Int = index
                for gate in gates {
                    shifts[gate] = rest % 12
                    rest /= 12
                }
                let setting: VaultSetting = VaultSetting(shifts: shifts)
                if index == count - 1 { #expect(puzzle.isBoard(setting), "\(level.id): the last setting is a board") }
                longest = max(longest, playText(level: level, setting: setting, moves: level.budget))
            }
            boards += count
        }
        return (boards, longest)
    }

    @Test func theBuiltSaveAndTheBoundFit() throws {
        let catalog: ColorVaultsCurriculum = try States.catalog()
        var kept: [VaultKeptSolution] = []
        var longest: [VaultKeptSolution] = []
        for entry in catalog.entries {
            let level: ColorVaultsLevel = entry.level
            let gate: Int = try #require(level.turnableGates.max())
            // The witness preceded by −1, +1 pairs on the highest turnable gate, as many as the budget allows.
            let down: [DialTurn] = try States.turns(gate: gate, -1, count: 1)
            let up: [DialTurn] = try States.turns(gate: gate, 1, count: 1)
            var turns: [DialTurn] = []
            for _ in 0..<((level.budget - entry.moveCount) / 2) { turns += down + up }
            turns += entry.turns
            let solution: VaultKeptSolution = States.solution(level.id, turns)
            #expect(ColorVaultsGame.verifies(solution, level: level), "\(level.id) replays")
            kept.append(solution)
            // The bound: the whole budget in the longest turn of the level (it need not solve).
            let most: Int = PuzzleSaveParts.actionText(ColorVaultsAction.turn(gate: "g\(gate)", direction: -1, tick: 1))
                .utf8.count
            for other in level.turnableGates {
                for direction in [-1, 1] {
                    let turn: ColorVaultsAction = .turn(gate: "g\(other)", direction: direction, tick: 1)
                    #expect(PuzzleSaveParts.actionText(turn).utf8.count <= most, "\(level.id) g\(other)")
                }
            }
            longest.append(States.solution(level.id, try States.turns(gate: gate, -1, count: level.budget)))
        }
        // The rest of the save at its longest: everything solved and seen, the longest play object of the catalog
        // (a board of cv-094; the search below proves that no board of the catalog is longer) and the largest tick.
        let item: [String: Any] = try #require(try Self.fixtureList("migrations").last)
        let text: String = try #require(item["canonical"] as? String)
        let complete: VaultProgress = try VaultProgress.decode(Data(text.utf8))
        #expect(complete.solved.count == 100 && complete.unaided.count == 100 && complete.cards.count == 8)
        guard case .success(let progress) = complete.open("cv-094") else {
            throw ColorVaultsStateError.unexpected("cv-094 is locked")
        }
        let level: ColorVaultsLevel = try States.entry(94).level
        let setting: VaultSetting = VaultSetting(shifts: [0, 3, 10, 10, 3, 0, 11, 2, 10, 11, 9, 0])
        let play: VaultPlayState = VaultPlayState(
            levelFingerprint: level.fingerprint, setting: setting, moves: 15, lastTick: Int.max,
            outcome: ColorVaultsPlay.committedOutcome(level: level, setting: setting))
        let used: Int = Self.playText(level: level, setting: setting, moves: play.moves)
        let (boards, most): (Int, Int) = try Self.longestPlayText(catalog)
        #expect(boards == 40_800 && most == used, "\(boards) boards, longest \(most), used \(used)")
        let save: ColorVaultsSave = ColorVaultsSave(level: "cv-094", play: play, aided: false, progress: progress,
                                                    kept: kept,
                                                    settings: GuideSettings(tutorial: false, clues: .system))
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let data: Data = save.encoded()
        let read: Result<ColorVaultsSave, VaultSaveRefusal> = try Self.decoded(data)
        let restored: Core = try Core.restore(payload: data, seed: 1)
        let spent: Duration = clock.now - start
        #expect(read == .success(save))
        #expect(restored.session.save == save && restored.session.dropped == 0)
        #expect(try restored.snapshotPayload() == data)
        let bound: Int = data.count - Self.keptBytes(kept) + Self.keptBytes(longest)
        #expect(data.count <= bound && bound <= 65_536, "\(data.count) and \(bound) bytes")
        let milliseconds: Double = Double(spent.components.seconds) * 1_000
            + Double(spent.components.attoseconds) / 1e15
        print("PROBE save-size built=\(data.count) bound=\(bound) limit=65536")
        print("PROBE save-time milliseconds=\(String(format: "%.1f", milliseconds))")
    }

    // MARK: Faults of a kept entry (T-R03G1608-027)

    /// One kept list with faults: the state it is put into, the entries, and how many are dropped and stay.
    struct KeptFault {
        let name: String
        let base: String
        let kept: [VaultKeptSolution]
        let level: String
        let dropped: Int
    }

    @Test func keptFaultsAreDroppedOnReconcile() async throws {
        let catalog: ColorVaultsCurriculum = try States.catalog()
        let one: VaultKeptSolution = States.solution("cv-001", try States.entry(1).turns)
        let commit: ColorVaultsAction = .commit(tick: 1)
        let empty: VaultKeptSolution = VaultKeptSolution(level: "cv-001", actions: [], moves: 0)
        let long: VaultKeptSolution = States.solution("cv-001", try States.turns(gate: 1, 1, count: 64))
        #expect(long.actions.count == 65)
        let negative: VaultKeptSolution = VaultKeptSolution(level: "cv-001", actions: [commit], moves: -1)
        let foreign: VaultKeptSolution = States.solution("cv-001", try States.entry(2).turns)
        let unsolved: VaultKeptSolution = States.solution("cv-003", try States.entry(3).turns)
        let solved: String = "cv-001-solved"
        var cases: [KeptFault] = []
        cases.append(KeptFault(name: "unsolved", base: "fresh", kept: [one], level: "cv-001", dropped: 1))
        cases.append(KeptFault(name: "twice", base: solved, kept: [one, one], level: "cv-001", dropped: 1))
        cases.append(KeptFault(name: "no action", base: solved, kept: [empty], level: "cv-001", dropped: 1))
        cases.append(KeptFault(name: "65 actions", base: solved, kept: [long], level: "cv-001", dropped: 1))
        cases.append(KeptFault(name: "negative moves", base: solved, kept: [negative], level: "cv-001", dropped: 1))
        cases.append(KeptFault(name: "failed replay", base: solved, kept: [foreign], level: "cv-001", dropped: 1))
        cases.append(KeptFault(name: "two faults", base: solved, kept: [one, one, unsolved], level: "cv-001",
                               dropped: 2))
        for item in cases {
            let list: [Any] = PuzzleSaveParts.keptList(item.kept)
            let data: Data = try await States.editedSave(item.base, sets: [(path: ["kept"], value: list)])
            #expect(try Self.decoded(data) == .failure(.badSolution(item.level)), "\(item.name) is refused strictly")
            let before: ColorVaultsSave = try await States.state(item.base).driver.core.session.save
            let read: (save: ColorVaultsSave, dropped: Int) =
                try ColorVaultsSave.decodeReconciling(data, catalog: catalog)
            #expect(read.dropped == item.dropped, "\(item.name) dropped \(read.dropped)")
            let left: [VaultKeptSolution] = item.kept.count > item.dropped ? [one] : []
            #expect(read.save.kept == left, "\(item.name) keeps the rest")
            #expect(read.save.progress == before.progress && read.save.play == before.play, "\(item.name)")
        }
        // An entry of a wrong form is damaged in both readings.
        let jump: [String: Any] = ["jump": ["tick": 1]]
        var damaged: [(path: [String], value: Any)] = []
        damaged.append((path: ["kept", "0", "actions"], value: [jump]))
        damaged.append((path: ["kept", "0", "moves"], value: "3"))
        damaged.append((path: ["kept", "0", "level"], value: 1))
        damaged.append((path: ["kept", "0", "note"], value: 1))
        for edit in damaged {
            let data: Data = try await States.editedSave(solved, sets: [edit])
            #expect(try Self.decoded(data) == .failure(.damaged), "\(edit.path)")
            #expect(try Self.reconcilingRefusal(data) == .damaged, "\(edit.path)")
        }
    }
}
