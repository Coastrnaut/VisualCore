// HarmonicHelixSaveTests — feature R03-G01-08 T-R03G0108-004 and T-R03G0108-009 (agent C) (FR-R03G0108-001, 002, 003,
// 011; SC-R03G0108-001, 002, 003; US1, US2; clarifications 2 and 3; research D3, D4; data-model §HelixSave;
// contracts/persistence.md). Written before the code it proves.
// - The 12 saved states of US1 are built here by driving `HarmonicHelixExperienceCore` with its own actions on the
//   bundled catalog (fresh; mid-level hh-023 with 4 moves and its second dial at step 7; out of moves; blocked;
//   solved; restarted; five levels with kept solutions; all 100 solved; tutorial off; clues on; clues off; a save
//   made while watching). Each encodes canonically (keys exactly `kept`, `level`, `play`, `progress`, `settings`,
//   sorted, compact), decodes equal and re-encodes byte for byte; the SHA-256 of each save is printed as
//   `PROBE save-digest <name> <hex>` and compared with `pinnedDigests` once the lead pins them.
// - The 6 schema 1 progress fixtures of R03-G01-07 (copied into `Fixtures/save-fixtures.json`) migrate through the
//   core's `migrations` and through `HelixSave.migrateOneToTwo` to schema 2 with every progress fact kept, the level
//   `last` (or hh-001) at its start, default settings and no kept solutions; a schema 3 save is refused as newer; a
//   schema 1 progress that fails its own decode fails the step.
// - The malformed saves of the fixture (raw bodies and edits of built saves) give their typed refusals; the size
//   limit is checked on the raw bytes (65,536 accepted, 65,537 refused as too large before parsing).
// The shared builder of the 12 states (`HelixSaveStates`, `HelixCoreDriver`) is used by
// `HarmonicHelixExperienceCoreTests` too. Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreDiagnostics
@testable import HarmonicHelixCore
@testable import HarmonicHelixScene

/// Why building or reading a test state failed.
enum HelixStateError: Error, Sendable {
    case missing(String)
    case refused(String)
    case unexpected(String)
}

/// A core and the tick of the next action: every action carries a tick one above the one before, so the play never
/// refuses it as stale.
struct HelixCoreDriver: Sendable {
    /// The core being driven.
    var core: HarmonicHelixExperienceCore
    /// The tick of the last action sent.
    var tick: Int

    /// A driver of `core` whose next action is at `tick` + 1.
    init(core: HarmonicHelixExperienceCore, tick: Int = 0) {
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
            throw HelixStateError.refused("\(control) \(values): \(result.code)")
        }
    }

    /// Opens the level of `entry`, sets every dial whose target differs from its start and commits; throws unless
    /// the play ends solved.
    mutating func solve(_ entry: HelixCurriculumEntry) throws {
        try must("level.open", [Double(entry.index + 1)])
        for index in 0..<entry.level.dials.count where entry.target[index] != entry.level.dials[index].start {
            try must("dial.set", [Double(index), Double(entry.target[index])])
        }
        try must("play.commit")
        guard core.save.play.status == .solved else {
            throw HelixStateError.unexpected("\(entry.level.id) ended \(core.save.play.status)")
        }
    }
}

/// One named saved state of US1.
struct HelixNamedState: Sendable {
    /// The state's name, used in the probes and the pinned digests.
    let name: String
    /// The driver holding the core in that state.
    let driver: HelixCoreDriver
}

/// The 12 saved states of US1, built once per process by driving the core on the bundled catalog.
enum HelixSaveStates {
    /// The experience id used as the digest builder's domain (the engine's convention).
    static let experienceID: String = "r03-g01.harmonic-helix"
    /// The names of the 12 states, in build order.
    static let names: [String] = ["fresh", "mid-hh-023", "out-of-moves", "blocked", "solved", "restarted",
                                  "kept-five", "all-100", "tutorial-off", "clues-on", "clues-off", "watch-left"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<HelixCurriculum, HelixCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<HelixCurriculum, HelixCurriculumError> {
        do {
            return .success(try HelixCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum.
    static func catalog() throws -> HelixCurriculum {
        try loaded.get()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> HelixCurriculumEntry {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        throw HelixStateError.missing("level \(id)")
    }

    /// The build, started once per process.
    static let built: Task<[HelixNamedState], any Error> = Task { () async throws -> [HelixNamedState] in
        try await build()
    }

    /// The 12 states in the order of `names`.
    static func states() async throws -> [HelixNamedState] {
        try await built.value
    }

    /// The state named `name`.
    static func state(_ name: String) async throws -> HelixNamedState {
        for named in try await states() where named.name == name { return named }
        throw HelixStateError.missing("state \(name)")
    }

    /// The state digest of `core` as the engine computes it (domain the experience id).
    static func digest(_ core: HarmonicHelixExperienceCore) throws -> String {
        var builder: DigestBuilder = DigestBuilder(domain: experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish().hex
    }

    /// The id of level `number`: "hh-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "hh-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// Builds the 12 states: the settings, blocked and out-of-moves states from a fresh core; the others along one
    /// run that solves the 100 catalog witnesses in order (as dial sets, research D9).
    static func build() async throws -> [HelixNamedState] {
        let curriculum: HelixCurriculum = try catalog()
        let one: HarmonicHelixLevel = try entry("hh-001").level
        if HarmonicHelixField.judge(one, steps: [8]).isSolved || HarmonicHelixField.judge(one, steps: [9]).isSolved {
            throw HelixStateError.unexpected("hh-001 solves at step 8 or 9; pick other steps")
        }
        let fresh: HelixCoreDriver = HelixCoreDriver(core: try await HarmonicHelixExperienceCore.prepare(seed: 0))
        var tutorialOff: HelixCoreDriver = fresh
        try tutorialOff.must("settings.tutorial", [0])
        var cluesOn: HelixCoreDriver = fresh
        try cluesOn.must("settings.clues", [1])
        var cluesOff: HelixCoreDriver = fresh
        try cluesOff.must("settings.clues", [2])
        var blocked: HelixCoreDriver = fresh
        try blocked.must("dial.turn", [0, 1])
        try blocked.must("play.commit")
        var outOfMoves: HelixCoreDriver = fresh
        for _ in 0..<one.budget { try outOfMoves.must("dial.set", [0, 8]) }
        try outOfMoves.must("play.commit")
        var run: HelixCoreDriver = fresh
        var solved: HelixCoreDriver? = nil
        var restarted: HelixCoreDriver? = nil
        var keptFive: HelixCoreDriver? = nil
        var watchLeft: HelixCoreDriver? = nil
        var mid: HelixCoreDriver? = nil
        for entry in curriculum.entries {
            try run.solve(entry)
            switch entry.index + 1 {
            case 1:
                solved = run
                var copy: HelixCoreDriver = run
                try copy.must("play.restart")
                restarted = copy
            case 5:
                keptFive = run
                var copy: HelixCoreDriver = run
                try copy.must("watch.start", [3])
                try copy.must("watch.step")
                watchLeft = copy
            case 22:
                // "Dial 2" of the spec is the second dial (index 1); hh-023 has two dials of 16 steps.
                var copy: HelixCoreDriver = run
                try copy.must("level.open", [23])
                try copy.must("dial.turn", [0, 1])
                try copy.must("dial.turn", [0, 1])
                try copy.must("dial.set", [1, 7])
                try copy.must("dial.turn", [0, -1])
                mid = copy
            default:
                break
            }
        }
        guard let solved, let restarted, let keptFive, let watchLeft, let mid else {
            throw HelixStateError.missing("a state along the witness run")
        }
        let drivers: [HelixCoreDriver] = [fresh, mid, outOfMoves, blocked, solved, restarted, keptFive, run,
                                          tutorialOff, cluesOn, cluesOff, watchLeft]
        var states: [HelixNamedState] = []
        for index in 0..<names.count { states.append(HelixNamedState(name: names[index], driver: drivers[index])) }
        return states
    }
}

@Suite struct HarmonicHelixSaveTests {
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The SHA-256 of each state's save bytes, pinned 2026-12-03 after two agreeing host runs (R03-G01-08).
    static let pinnedDigests: [String: String] = [
        "fresh": "e7aec3b442ebe224c18cdbcc8b5007d7fbbd7999b2c18baacdabf2837bb2b8ab",
        "mid-hh-023": "c97079dba4fab05ef141c80c871cba98960c5938ff6e513381e05cbefb90c57a",
        "out-of-moves": "219625d8a8f3cdd137095de316f192dfe2ad9beef7485b55f2a7c572dbd57539",
        "blocked": "93a8b2d37de3978b06aa73c1029c59d5262e217bb9c0b05608fa64660293ebc8",
        "solved": "ad2e7beb74bac897d149cca91662518b789e8acce823b76fa4143432ff6112cf",
        "restarted": "def9cd6969b3db99a7b71b9078112bb5bdd7839adec2398492d836d9ae66c46e",
        "kept-five": "e67e48d21ec561bba114f8c3b5b22b3addc1b2138ed2e74e9c33c6021aa2745a",
        "all-100": "9217a7cd631699606a0c3f1a2535bb9a8fbedc80a19c583f19840480ff0d86f8",
        "tutorial-off": "09f3d5d0427164bd8a25ce803841322840f62500e04e3c744904a8e6d23ffe8d",
        "clues-on": "fcc4b8626c738133e042b637a7be86e9c5956b4d343c525b320a77f1964b142b",
        "clues-off": "084f206409387ba95065010e4547b65a477675eb13e93983b0f3d9051af58e30",
        "watch-left": "e67e48d21ec561bba114f8c3b5b22b3addc1b2138ed2e74e9c33c6021aa2745a",
    ]

    /// The top-level keys of a save, sorted.
    static let saveKeys: [String] = ["kept", "level", "play", "progress", "settings"]

    /// The fixture file, parsed on each use (a small file; a stored static would not be Sendable).
    static var fixture: Result<[String: Any], HelixStateError> { loadFixture() }

    /// Loads Fixtures/save-fixtures.json from the test bundle as a plain JSON object.
    static func loadFixture() -> Result<[String: Any], HelixStateError> {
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
        guard let list = object[key] as? [[String: Any]] else { throw HelixStateError.missing("fixture \(key)") }
        return list
    }

    /// Decodes `data` against the catalog.
    static func decoded(_ data: Data, _ catalog: HelixCurriculum) -> Result<HelixSave, HelixSaveRefusal> {
        do {
            return .success(try HelixSave.decode(data, catalog: catalog))
        } catch {
            return .failure(error)
        }
    }

    /// The refusal a fixture names, or nil for an unknown name.
    static func refusal(_ name: String, _ value: String) -> HelixSaveRefusal? {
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
        throw HelixStateError.missing("edit path \(Array(path))")
    }

    /// The JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw HelixStateError.unexpected("not a JSON object")
        }
        return object
    }

    /// `object` as compact JSON with sorted keys.
    static func serialized(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
    }

    /// The start play state of `level` (tick 0, no move, playing).
    static func startState(_ level: HarmonicHelixLevel) -> HarmonicHelixState {
        HarmonicHelixPlay(level: level).state
    }

    // MARK: - US1: the 12 states (T-004)

    @Test func twelveStatesEncodeCanonicallyAndRoundTrip() async throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        let states: [HelixNamedState] = try await HelixSaveStates.states()
        #expect(states.count == 12)
        for named in states {
            let save: HelixSave = named.driver.core.save
            let data: Data = save.encoded()
            #expect(data.count <= HelixSave.maxBytes, "\(named.name) size \(data.count)")
            let text: String = String(decoding: data, as: UTF8.self)
            #expect(text.hasPrefix("{\"kept\":["), "\(named.name) starts with the first sorted key")
            #expect(!text.contains("\n") && !text.contains(": "), "\(named.name) is compact")
            let object: [String: Any] = try Self.object(data)
            #expect(object.keys.sorted() == Self.saveKeys, "\(named.name) keys")
            let play: [String: Any] = try #require(object["play"] as? [String: Any])
            #expect(play.keys.sorted() == ["lastTick", "movesSpent", "status", "steps"], "\(named.name) play keys")
            let settings: [String: Any] = try #require(object["settings"] as? [String: Any])
            #expect(settings.keys.sorted() == ["clues", "tutorial"], "\(named.name) settings keys")
            #expect(try Self.serialized(object) == data, "\(named.name) is sorted-key JSON")
            switch Self.decoded(data, catalog) {
            case .success(let decoded):
                #expect(decoded == save, "\(named.name) decodes equal")
                #expect(decoded.encoded() == data, "\(named.name) re-encodes byte for byte")
            case .failure(let refusal):
                Issue.record("\(named.name) refused: \(refusal.code)")
            }
            let hex: String = StableHash.sha256Hex(Array(data))
            print("PROBE save-digest \(named.name) \(hex)")
            if !Self.pinnedDigests.isEmpty {
                #expect(Self.pinnedDigests[named.name] == hex, "\(named.name) pinned save digest")
            }
        }
    }

    @Test func theStatesHoldTheirFacts() async throws {
        let one: HarmonicHelixLevel = try HelixSaveStates.entry("hh-001").level
        let fresh: HelixSave = try await HelixSaveStates.state("fresh").driver.core.save
        #expect(fresh.level == "hh-001" && fresh.play == Self.startState(one))
        #expect(fresh.progress.solved.isEmpty && fresh.progress.unaided.isEmpty && fresh.progress.cards.isEmpty)
        #expect(fresh.kept.isEmpty && fresh.settings == HelixGuideSettings.standard)
        let mid: HelixSave = try await HelixSaveStates.state("mid-hh-023").driver.core.save
        #expect(mid.level == "hh-023" && mid.play.movesSpent == 4 && mid.play.steps[1] == 7)
        #expect(mid.play.status == .playing && mid.progress.solved.count == 22 && mid.kept.count == 22)
        let out: HelixSave = try await HelixSaveStates.state("out-of-moves").driver.core.save
        #expect(out.play.status == .failed(.noMovesLeft) && out.play.movesSpent == one.budget)
        let blocked: HelixSave = try await HelixSaveStates.state("blocked").driver.core.save
        if case .blocked = blocked.play.status {} else { Issue.record("blocked: \(blocked.play.status)") }
        let solved: HelixSave = try await HelixSaveStates.state("solved").driver.core.save
        #expect(solved.play.status == .solved && solved.progress.solved == ["hh-001"])
        #expect(solved.kept.count == 1 && solved.kept.first?.level == "hh-001")
        let restarted: HelixSave = try await HelixSaveStates.state("restarted").driver.core.save
        #expect(restarted.play.status == .playing && restarted.play.movesSpent == 0)
        #expect(restarted.play.steps == Self.startState(one).steps && restarted.kept == solved.kept)
        let five: HelixSave = try await HelixSaveStates.state("kept-five").driver.core.save
        #expect(five.kept.count == 5 && five.level == "hh-005")
        var sortedLevels: [String] = []
        for kept in five.kept { sortedLevels.append(kept.level) }
        #expect(sortedLevels == ["hh-001", "hh-002", "hh-003", "hh-004", "hh-005"], "kept sorted by level")
        let all: HelixSave = try await HelixSaveStates.state("all-100").driver.core.save
        #expect(all.progress.solved.count == 100 && all.kept.count == 100 && all.level == "hh-100")
        #expect(HelixLevelList(progress: all.progress).allSolved)
        let tutorial: HelixSave = try await HelixSaveStates.state("tutorial-off").driver.core.save
        #expect(!tutorial.settings.tutorial && tutorial.settings.clues == Choice.system)
        let on: HelixSave = try await HelixSaveStates.state("clues-on").driver.core.save
        #expect(on.settings.clues == Choice.on && on.settings.tutorial)
        let off: HelixSave = try await HelixSaveStates.state("clues-off").driver.core.save
        #expect(off.settings.clues == Choice.off)
        // A save made while watching records the play the player left (clarification 3).
        let watch: HelixSave = try await HelixSaveStates.state("watch-left").driver.core.save
        #expect(watch == five && watch.encoded() == five.encoded())
    }

    // MARK: - US2: migration (T-009)

    @Test func schemaOneProgressMigratesToSchemaTwo() throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        let fixtures: [[String: Any]] = try Self.fixtureList("progressSchemaOne")
        #expect(fixtures.count == 6)
        #expect(HarmonicHelixExperienceCore.migrations.currentVersion == 2 && HelixSave.schema == 2)
        for spec in fixtures {
            let name: String = try #require(spec["name"] as? String)
            let canonical: String = try #require(spec["canonical"] as? String)
            let progress: HelixProgress = try HelixProgress.decode(Data(canonical.utf8))
            let input: [String: Any] = try Self.object(Data(canonical.utf8))
            let chained: [String: Any] = try HarmonicHelixExperienceCore.migrations.migrate(input, from: 1)
            let direct: [String: Any] = try HelixSave.migrateOneToTwo(input)
            let data: Data = try Self.serialized(chained)
            #expect(data == (try Self.serialized(direct)), "\(name): the chain runs the one step")
            switch Self.decoded(data, catalog) {
            case .success(let save):
                let levelID: String = progress.last ?? "hh-001"
                let level: HarmonicHelixLevel = try HelixSaveStates.entry(levelID).level
                #expect(save.progress == progress, "\(name) progress kept")
                #expect(save.progress.solved == progress.solved && save.progress.unaided == progress.unaided)
                #expect(save.progress.cards == progress.cards && save.progress.tutorialStep == progress.tutorialStep)
                #expect(save.progress.encoded() == Data(canonical.utf8), "\(name) progress bytes kept")
                #expect(save.level == levelID, "\(name) level")
                #expect(save.play == Self.startState(level), "\(name) play at the level start")
                #expect(save.kept.isEmpty && save.settings == HelixGuideSettings.standard, "\(name) defaults")
            case .failure(let refusal):
                Issue.record("\(name) migrated save refused: \(refusal.code)")
            }
        }
    }

    @Test func newerAndDamagedSchemasAreRefused() throws {
        let fresh: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0,\"unaided\":[]}"
        let input: [String: Any] = try Self.object(Data(fresh.utf8))
        #expect(throws: MigrationError.newerVersion(3)) {
            _ = try HarmonicHelixExperienceCore.migrations.migrate(input, from: 3)
        }
        // A schema 1 progress that fails its own decode (a duplicate level) fails the step.
        let duplicate: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"hh-001\",\"hh-001\"],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let bad: [String: Any] = try Self.object(Data(duplicate.utf8))
        #expect(throws: (any Error).self) { _ = try HelixSave.migrateOneToTwo(bad) }
        #expect(throws: (any Error).self) { _ = try HarmonicHelixExperienceCore.migrations.migrate(bad, from: 1) }
    }

    // MARK: - US2: malformed saves (T-009)

    @Test func malformedSavesAreRefusedWithTheirReasons() async throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        let specs: [[String: Any]] = try Self.fixtureList("malformed")
        #expect(specs.count >= 10)
        var seen: Set<String> = []
        for spec in specs {
            let name: String = try #require(spec["name"] as? String)
            let refusalName: String = try #require(spec["refusal"] as? String)
            let value: String = (spec["value"] as? String) ?? ""
            let expected: HelixSaveRefusal = try #require(Self.refusal(refusalName, value), "\(name) refusal")
            let data: Data
            if let raw = spec["raw"] as? String {
                data = Data(raw.utf8)
            } else {
                let base: String = try #require(spec["base"] as? String)
                let edits: [[String: Any]] = try #require(spec["edits"] as? [[String: Any]])
                var object: Any = try Self.object(try await HelixSaveStates.state(base).driver.core.save.encoded())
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
                #expect(refusal.code == "r03-g01.save." + refusalName, "\(name) code")
                seen.insert(refusalName)
            }
        }
        // One per refusal reason except the size limit, which is generated below.
        let reasons: Set<String> = ["damaged", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                                    "badSolution", "badSettings"]
        #expect(seen == reasons)
    }

    @Test func theSizeLimitIsCheckedOnRawBytes() async throws {
        let catalog: HelixCurriculum = try HelixSaveStates.catalog()
        #expect(HelixSave.maxBytes == 65_536)
        let save: HelixSave = try await HelixSaveStates.state("fresh").driver.core.save
        // A valid save padded with trailing spaces to exactly 64 KiB is accepted (edge case); one byte more is not.
        var exact: Data = save.encoded()
        exact.append(Data(repeating: 0x20, count: HelixSave.maxBytes - exact.count))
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
        #expect(HelixSaveRefusal.tooLarge.code == "r03-g01.save.tooLarge")
    }

    @Test func refusalCodesAreStable() {
        let cases: [(HelixSaveRefusal, String)] = [
            (.damaged, "damaged"), (.tooLarge, "tooLarge"), (.unknownLevel("hh-101"), "unknownLevel"),
            (.lockedLevel("hh-005"), "lockedLevel"), (.invalidPlay, "invalidPlay"),
            (.statusMismatch, "statusMismatch"), (.badSolution("hh-001"), "badSolution"),
            (.badSettings, "badSettings"),
        ]
        for (refusal, name) in cases { #expect(refusal.code == "r03-g01.save." + name) }
    }
}
