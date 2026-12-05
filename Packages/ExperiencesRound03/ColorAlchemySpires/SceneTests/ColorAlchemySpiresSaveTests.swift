// ColorAlchemySpiresSaveTests — feature R03-G05-08 tasks (agent H): T-R03G0508-012 and T-R03G0508-016
// (FR-R03G0508-001, 002, 003, 011; SC-R03G0508-001, 002, 003; US1, US2; clarifications 1 … 4 and 8; counterexamples 1
// and 2; research D3, D4, D5; data-model §ColorAlchemySpiresSave; contracts/persistence.md). Written before the code
// it proves. Mirrors Harmonic Archipelago's R03-G04-08 save tests.
// - The 12 saved states of US1 are built by driving `ColorAlchemySpiresExperienceCore` with its own controls on the
//   bundled catalog, never by writing stacks: each state is a list of steps in `Fixtures/save-fixtures.json` under
//   `saves` (run n = the witnesses of cas-001 … cas-n played in order; open n; the first m witness moves of a level;
//   a control with values). They are: fresh (cas-001 start); mid-level cas-081 after its first 3 witness moves;
//   after a place (cas-001's witness place, not committed); after a lift (cas-002's witness lift); a two-high stack
//   (cas-061's first 5 witness moves, the fifth stacking on a one-disc stack); out of moves (cas-001, 5 wrong moves
//   and a commit); blocked by a wrong hue (cas-001, place 1 kind 0 and the wrong place 4 kind 0: "blocked hue 1");
//   blocked by a conflict (cas-001, lift 5, place 4 kind 0, place 1 kind 0: "blocked conflict 1 4 0"); solved
//   (cas-001's witness and a commit); all 100 solved; aided by hint level 3; settings changed (tutorial off, clues
//   off). Each encodes canonically (keys exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly
//   `aided`, `lastTick`, `movesSpent`, `stacks`, `status`; sorted, compact; stacks bottom to top, never sorted),
//   decodes equal and re-encodes byte for byte; the SHA-256 of each save is printed `PROBE save-digest <name> <hex>`
//   and compared with the fixture's `sha256` (pinned by the lead after two agreeing host runs; an empty pin fails).
// - The 6 schema 1 progress fixtures of R03-G05-07 (copied into the fixture under `migrations`) migrate through the
//   core's `migrations` and through `ColorAlchemySpiresSave.migrateOneToTwo` to schema 2 with every solved, unaided,
//   card and tutorial fact kept, the level `last` (or cas-001) at its start stacks, unaided, default settings and no
//   kept solutions; a schema 3 save is refused as newer; a schema 1 progress that fails its own decode fails the step.
// - The malformed saves of the fixture (raw bodies, edits of built saves and a 65,537-byte padding) give their typed
//   refusals, one or more per refusal reason; the size limit is checked on the raw bytes (65,536 accepted, 65,537
//   refused as too large before parsing).
// The shared builder (`SpireSaveStates`, `SpireCoreDriver`) is used by `ColorAlchemySpiresExperienceCoreTests` too.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
import VisualCoreTestSupport
@testable import ColorAlchemySpiresCore
@testable import ColorAlchemySpiresScene

/// Why building or reading a test state failed (a refused action is the shared `CoreDriverError.refused`).
enum SpireStateError: Error, Sendable {
    case missing(String)
    case unexpected(String)
}

/// A core and the tick of the next action (the shared `CoreDriver`).
typealias SpireCoreDriver = CoreDriver<ColorAlchemySpiresExperienceCore>

/// The game's own steps on the shared driver: witness moves and solves sent as core controls.
extension CoreDriver where Core == ColorAlchemySpiresExperienceCore {
    /// Sends one catalog move as its core control: `spire.place [cell, kind]` or `spire.lift [cell]`.
    mutating func send(_ move: SpireMove) throws {
        switch move {
        case .place(let cell, let kind): try must("spire.place", [Double(cell), Double(kind)])
        case .lift(let cell): try must("spire.lift", [Double(cell)])
        }
    }

    /// Sends the first `count` witness moves of `entry` on the open level (all of them when nil), without a commit.
    mutating func playWitnessMoves(_ entry: SpireCurriculumEntry, count: Int? = nil) throws {
        let moves: [SpireMove] = entry.moves
        let limit: Int = min(count ?? moves.count, moves.count)
        for index in 0..<limit { try send(moves[index]) }
    }

    /// Opens the level of `entry`, plays its witness moves and commits; throws unless the play ends solved.
    mutating func solve(_ entry: SpireCurriculumEntry) throws {
        try must("level.open", [Double(entry.index + 1)])
        try playWitnessMoves(entry)
        try must("play.commit")
        guard core.save.play.status == .solved else {
            throw SpireStateError.unexpected("\(entry.level.id) ended \(core.save.play.status.canonicalText)")
        }
    }
}

/// One step of a saved state's recipe in the fixture (exactly one of the groups is set).
struct SpireSaveStep: Decodable, Sendable {
    /// The witness run through level `run` (first step only; 0 is a fresh prepare).
    let run: Int?
    /// `level.open` of this level number.
    let open: Int?
    /// The level number whose first `moves` witness moves are sent.
    let witness: Int?
    /// The number of witness moves sent.
    let moves: Int?
    /// A core control sent with `values`.
    let control: String?
    /// The control's values.
    let values: [Double]?
}

/// One named saved state of the fixture: its recipe, its expected facts and its pinned digests.
struct SpireSaveSpec: Decodable, Sendable {
    /// The state's name.
    let name: String
    /// What the recipe does.
    let description: String
    /// True for a base of the malformed saves beyond the 12 states.
    let extra: Bool
    /// The recipe.
    let steps: [SpireSaveStep]
    /// The open level id.
    let level: String
    /// The canonical status text of the play.
    let status: String
    /// The moves spent.
    let moves: Int
    /// The number of solved levels.
    let solved: Int
    /// The pinned SHA-256 of the save bytes (empty until pinned).
    let sha256: String
    /// The pinned state digest (empty until pinned).
    let stateDigest: String
}

/// The part of the fixture the builder reads.
struct SpireSaveFixture: Decodable, Sendable {
    /// The saved states in build order.
    let saves: [SpireSaveSpec]
}

/// One named saved state.
struct SpireNamedState: Sendable {
    /// The state's name, used in the probes and the pinned digests.
    let name: String
    /// Its fixture entry.
    let spec: SpireSaveSpec
    /// The driver holding the core in that state.
    let driver: SpireCoreDriver
}

/// The 12 saved states of US1 and the two malformed-save bases, built once per process by driving the core on the
/// bundled catalog along one witness run.
enum SpireSaveStates {
    /// The experience id used as the digest builder's domain (the engine's convention).
    static let experienceID: String = "r03-g05.color-alchemy-spires"
    /// The names of the 12 states, in build order.
    static let names: [String] = ["fresh", "mid-cas-081", "after-place", "after-lift", "two-high-stack",
                                  "out-of-moves", "blocked-hue", "blocked-conflict", "solved", "all-100", "aided",
                                  "settings-changed"]
    /// Bases of the malformed saves beyond the 12.
    static let extraNames: [String] = ["cas-002-start", "cas-041-start"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<SpireCurriculum, SpireCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<SpireCurriculum, SpireCurriculumError> {
        do {
            return .success(try SpireCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum.
    static func catalog() throws -> SpireCurriculum {
        try loaded.get()
    }

    /// The catalog the save decodes against (the game's own cache).
    static func gameCatalog() throws -> ColorAlchemySpiresGame.Catalog {
        try ColorAlchemySpiresGame.loadCatalog()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> SpireCurriculumEntry {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        throw SpireStateError.missing("level \(id)")
    }

    /// The catalog entry of level `number` (1 … 100).
    static func entry(number: Int) throws -> SpireCurriculumEntry {
        try entry(id(number))
    }

    /// The id of level `number`: "cas-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "cas-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The witness of `entry` as play actions: its moves on ticks 1 … n, then the commit at n + 1 (the form a kept
    /// solution of the witness has).
    static func witnessActions(_ entry: SpireCurriculumEntry) -> [ColorAlchemySpiresAction] {
        var result: [ColorAlchemySpiresAction] = []
        var tick: Int = 1
        for move in entry.moves {
            switch move {
            case .place(let cell, let kind): result.append(.place(cell: cell, kind: kind, tick: tick))
            case .lift(let cell): result.append(.lift(cell: cell, tick: tick))
            }
            tick += 1
        }
        result.append(.commit(tick: tick))
        return result
    }

    /// The state digest of `core` as the engine computes it (domain the experience id): the shared
    /// `CoreDriver.digest(_:domain:)`.
    static func digest(_ core: ColorAlchemySpiresExperienceCore) throws -> String {
        try SpireCoreDriver.digest(core, domain: experienceID)
    }

    /// The bytes of Fixtures/save-fixtures.json in the test bundle.
    static func fixtureData() throws -> Data {
        guard let url = Bundle.module.url(forResource: "save-fixtures", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            throw SpireStateError.missing("Fixtures/save-fixtures.json")
        }
        return try Data(contentsOf: url)
    }

    /// The fixture's saved-state specs in build order.
    static func specs() throws -> [SpireSaveSpec] {
        try JSONDecoder().decode(SpireSaveFixture.self, from: try fixtureData()).saves
    }

    /// The build, started once per process.
    static let built: Task<[SpireNamedState], any Error> = Task { () async throws -> [SpireNamedState] in
        try await build()
    }

    /// The 12 states in the order of `names`, then the extra bases in the order of `extraNames`.
    static func everything() async throws -> [SpireNamedState] {
        try await built.value
    }

    /// The 12 states in the order of `names`.
    static func states() async throws -> [SpireNamedState] {
        Array(try await everything().prefix(names.count))
    }

    /// The state or extra base named `name`.
    static func state(_ name: String) async throws -> SpireNamedState {
        for named in try await everything() where named.name == name { return named }
        throw SpireStateError.missing("state \(name)")
    }

    /// The core after the witness run through each level: index n holds the run through cas-n (0 is fresh).
    static func witnessRun() async throws -> [SpireCoreDriver] {
        var driver: SpireCoreDriver = SpireCoreDriver(core: try await ColorAlchemySpiresExperienceCore.prepare(seed: 0))
        var runs: [SpireCoreDriver] = [driver]
        for entry in try catalog().entries {
            try driver.solve(entry)
            runs.append(driver)
        }
        return runs
    }

    /// Carries out one recipe step after the first.
    static func apply(_ step: SpireSaveStep, to driver: inout SpireCoreDriver) throws {
        if let number = step.open {
            try driver.must("level.open", [Double(number)])
        } else if let number = step.witness {
            try driver.playWitnessMoves(try entry(number: number), count: step.moves)
        } else if let control = step.control {
            try driver.must(control, step.values ?? [])
        } else {
            throw SpireStateError.unexpected("a recipe step without open, witness or control")
        }
    }

    /// Builds every state of the fixture from the witness run (research D9) and checks the names.
    static func build() async throws -> [SpireNamedState] {
        let list: [SpireSaveSpec] = try specs()
        var specNames: [String] = []
        for spec in list { specNames.append(spec.name) }
        guard specNames == names + extraNames else {
            throw SpireStateError.unexpected("fixture saves \(specNames)")
        }
        let runs: [SpireCoreDriver] = try await witnessRun()
        var states: [SpireNamedState] = []
        for spec in list {
            guard let first = spec.steps.first, let through = first.run, through >= 0, through < runs.count else {
                throw SpireStateError.unexpected("\(spec.name) does not start with a run")
            }
            var driver: SpireCoreDriver = runs[through]
            for step in spec.steps.dropFirst() { try apply(step, to: &driver) }
            states.append(SpireNamedState(name: spec.name, spec: spec, driver: driver))
        }
        return states
    }
}

@Suite struct ColorAlchemySpiresSaveTests {
    typealias Core = ColorAlchemySpiresExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The top-level keys of a save, sorted.
    static let saveKeys: [String] = ["kept", "level", "play", "progress", "settings"]
    /// The keys of a save's play object, sorted.
    static let playKeys: [String] = ["aided", "lastTick", "movesSpent", "stacks", "status"]

    /// The fixture file, parsed on each use (a small file; a stored static would not be Sendable).
    static var fixture: Result<[String: Any], SpireStateError> { loadFixture() }

    /// Loads Fixtures/save-fixtures.json from the test bundle as a plain JSON object.
    static func loadFixture() -> Result<[String: Any], SpireStateError> {
        do {
            let data: Data = try SpireSaveStates.fixtureData()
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
            throw SpireStateError.missing("fixture \(key)")
        }
        return list
    }

    /// Decodes `data` against the catalog (strict decode).
    static func decoded(_ data: Data,
                        _ catalog: ColorAlchemySpiresGame.Catalog) -> Result<ColorAlchemySpiresSave, SpireSaveRefusal> {
        do {
            return .success(try ColorAlchemySpiresSave.decode(data, catalog: catalog))
        } catch {
            return .failure(error)
        }
    }

    /// The refusal a fixture names, or nil for an unknown name.
    static func refusal(_ name: String, _ value: String) -> SpireSaveRefusal? {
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
        throw SpireStateError.missing("edit path \(Array(path))")
    }

    /// The JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw SpireStateError.unexpected("not a JSON object")
        }
        return object
    }

    /// `object` as compact JSON with sorted keys.
    static func serialized(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
    }

    /// The encoded save of state `name`, parsed, edited at `path` to `value` and re-serialized.
    static func editedSave(_ name: String, path: [String], value: Any) async throws -> Data {
        let base: Any = try object(try await SpireSaveStates.state(name).driver.core.save.encoded())
        return try serialized(try edited(base, path: path[...], op: "set", newValue: value))
    }

    /// The start play state of `level` (its start stacks, tick 0, no move, playing).
    static func startState(_ level: ColorAlchemySpiresLevel) -> ColorAlchemySpiresState {
        ColorAlchemySpiresPlay(level: level).state
    }

    // MARK: - US1: the 12 states (T-012)

    /// One case per state (as in Harmonic Archipelago, R03-G04-08): the time allowance applies to each case.
    @Test(arguments: SpireSaveStates.names)
    func twelveStatesEncodeCanonicallyAndRoundTrip(_ name: String) async throws {
        let catalog: ColorAlchemySpiresGame.Catalog = try SpireSaveStates.gameCatalog()
        #expect(try await SpireSaveStates.states().count == 12)
        #expect(ColorAlchemySpiresSave.schema == 2 && ColorAlchemySpiresSave.maxBytes == 65_536)
        #expect(ColorAlchemySpiresSave.keys == Set(Self.saveKeys))
        let named: SpireNamedState = try await SpireSaveStates.state(name)
        let save: ColorAlchemySpiresSave = named.driver.core.save
        let data: Data = save.encoded()
        #expect(data.count <= ColorAlchemySpiresSave.maxBytes, "\(name) size \(data.count)")
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text.hasPrefix("{\"kept\":["), "\(name) starts with the first sorted key")
        #expect(!text.contains("\n") && !text.contains(": "), "\(name) is compact")
        let object: [String: Any] = try Self.object(data)
        #expect(object.keys.sorted() == Self.saveKeys, "\(name) keys")
        let play: [String: Any] = try #require(object["play"] as? [String: Any])
        #expect(play.keys.sorted() == Self.playKeys, "\(name) play keys")
        #expect((play["aided"] as? Bool) == save.aided, "\(name) play.aided")
        #expect((play["status"] as? String) == save.play.status.canonicalText, "\(name) canonical status text")
        #expect((play["stacks"] as? [[Int]]) == save.play.stacks.cells, "\(name) stacks bottom to top, unsorted")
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
        #expect(named.spec.sha256 == hex, "\(name) pinned save digest")
    }

    @Test func theStatesHoldTheirFixtureFacts() async throws {
        for named in try await SpireSaveStates.everything() {
            let save: ColorAlchemySpiresSave = named.driver.core.save
            let spec: SpireSaveSpec = named.spec
            #expect(save.level == spec.level, "\(named.name) level")
            #expect(save.play.status.canonicalText == spec.status, "\(named.name): \(save.play.status.canonicalText)")
            #expect(save.play.movesSpent == spec.moves, "\(named.name) moves")
            #expect(save.progress.solved.count == spec.solved, "\(named.name) solved")
            #expect(save.kept.count == spec.solved, "\(named.name): one kept solution per witness solve")
            let level: ColorAlchemySpiresLevel = try SpireSaveStates.entry(save.level).level
            #expect(save.play.movesSpent <= level.budget, "\(named.name) within the budget")
            #expect(save.play.trayLeft == ColorAlchemySpiresField.trayLeft(level, stacks: save.play.stacks))
        }
    }

    @Test func theStatesHoldTheirFacts() async throws {
        let first: SpireCurriculumEntry = try SpireSaveStates.entry("cas-001")
        let one: ColorAlchemySpiresLevel = first.level
        let fresh: ColorAlchemySpiresSave = try await SpireSaveStates.state("fresh").driver.core.save
        #expect(fresh.level == "cas-001" && fresh.play == Self.startState(one) && !fresh.aided)
        #expect(fresh.progress.solved.isEmpty && fresh.progress.unaided.isEmpty && fresh.progress.cards.isEmpty)
        #expect(fresh.kept.isEmpty && fresh.settings == GuideSettings.standard)
        // Mid-level cas-081 (4 × 4, height 2, budget 8, a 6-move witness): the first 3 witness moves.
        let mid: ColorAlchemySpiresSave = try await SpireSaveStates.state("mid-cas-081").driver.core.save
        let eightyOne: SpireCurriculumEntry = try SpireSaveStates.entry("cas-081")
        #expect(eightyOne.level.rows == 4 && eightyOne.level.columns == 4 && eightyOne.level.heights == 2)
        #expect(eightyOne.level.budget == 8 && eightyOne.moves.count == 6, "cas-081 facts (the catalog)")
        var midStacks: SpireStacks = eightyOne.level.startStacks
        for index in 0..<3 {
            midStacks = try #require(ColorAlchemySpiresField.apply(eightyOne.moves[index], to: midStacks,
                                                                   in: eightyOne.level))
        }
        #expect(mid.play.stacks == midStacks, "the first 3 witness moves, in order")
        #expect(mid.play.movesSpent == 3 && mid.play.status == .playing && !mid.aided)
        #expect(mid.progress.solved.count == 80 && mid.kept.count == 80)
        // After a place: cas-001's witness is one place.
        let place: ColorAlchemySpiresSave = try await SpireSaveStates.state("after-place").driver.core.save
        guard case .place(let placeCell, let placeKind) = try #require(first.moves.first) else {
            Issue.record("cas-001's witness starts with a place")
            return
        }
        #expect(place.play.stacks.cells[placeCell] == one.startStacks.cells[placeCell] + [placeKind])
        #expect(place.play.movesSpent == 1 && place.play.status == .playing)
        // After a lift: cas-002's witness starts with a lift.
        let lift: ColorAlchemySpiresSave = try await SpireSaveStates.state("after-lift").driver.core.save
        let two: SpireCurriculumEntry = try SpireSaveStates.entry("cas-002")
        guard case .lift(let liftCell) = try #require(two.moves.first) else {
            Issue.record("cas-002's witness starts with a lift")
            return
        }
        #expect(lift.play.stacks.cells[liftCell] == Array(two.level.startStacks.cells[liftCell].dropLast()))
        #expect(lift.play.movesSpent == 1 && lift.level == "cas-002")
        // A two-high stack: cas-061's fifth witness move places on a one-disc stack.
        let tall: ColorAlchemySpiresSave = try await SpireSaveStates.state("two-high-stack").driver.core.save
        let sixtyOne: SpireCurriculumEntry = try SpireSaveStates.entry("cas-061")
        #expect(sixtyOne.level.heights == 2)
        guard case .place(let tallCell, let tallKind) = sixtyOne.moves[4] else {
            Issue.record("cas-061's fifth witness move is a place")
            return
        }
        let column: [Int] = tall.play.stacks.cells[tallCell]
        #expect(column.count == 2 && column.last == tallKind, "a two-high stack, top last: \(column)")
        #expect(sixtyOne.level.cells[tallCell].kind == .plinth)
        // Out of moves: the whole budget spent, the commit fails.
        let out: ColorAlchemySpiresSave = try await SpireSaveStates.state("out-of-moves").driver.core.save
        #expect(out.play.status == .failed(.noMovesLeft) && out.play.movesSpent == one.budget)
        #expect(!ColorAlchemySpiresField.judge(one, stacks: out.play.stacks).isSolved)
        // The blocked states: the judge's one reason at those stacks, moves left.
        let hue: ColorAlchemySpiresSave = try await SpireSaveStates.state("blocked-hue").driver.core.save
        let hueReason: SpireBlock? = ColorAlchemySpiresField.judge(one, stacks: hue.play.stacks).reason
        #expect(hue.play.status == .blocked(.wrongHue(beam: 1)) && hueReason == .wrongHue(beam: 1))
        #expect(hue.play.movesSpent < one.budget)
        let conflict: ColorAlchemySpiresSave = try await SpireSaveStates.state("blocked-conflict").driver.core.save
        let pair: SpireConflict = SpireConflict(pair: CellPair(first: 1, second: 4), height: 0)
        #expect(conflict.play.status == .blocked(.conflict(pair)))
        let judged: SpireJudgement = ColorAlchemySpiresField.judge(one, stacks: conflict.play.stacks)
        #expect(judged.matches.allSatisfy { (match: Bool) -> Bool in match }, "every beam arrives")
        #expect(judged.reason == .conflict(pair) && conflict.play.movesSpent < one.budget)
        print("PROBE blocked-states hue=\(hue.play.status.canonicalText)",
              "conflict=\(conflict.play.status.canonicalText)")
        // Solved: kept with its ticks renumbered 1 … n and a commit last.
        let solved: ColorAlchemySpiresSave = try await SpireSaveStates.state("solved").driver.core.save
        #expect(solved.play.status == .solved && solved.progress.solved == ["cas-001"])
        #expect(solved.progress.unaided == ["cas-001"], "a solve without hints is unaided")
        let kept: SpireKeptSolution = try #require(solved.kept.first)
        #expect(solved.kept.count == 1 && kept.level == "cas-001")
        #expect(kept.actions == SpireSaveStates.witnessActions(first), "the witness place and one commit")
        #expect(kept.moves == first.moveCount)
        let all: ColorAlchemySpiresSave = try await SpireSaveStates.state("all-100").driver.core.save
        #expect(all.progress.solved.count == 100 && all.kept.count == 100 && all.level == "cas-100")
        #expect(all.progress.unaided.count == 100)
        #expect(SpireLevelList(progress: all.progress).allSolved)
        var sortedLevels: [String] = []
        for solution in all.kept { sortedLevels.append(solution.level) }
        #expect(sortedLevels == sortedLevels.sorted(), "kept sorted by level")
        let aided: ColorAlchemySpiresSave = try await SpireSaveStates.state("aided").driver.core.save
        #expect(aided.aided && aided.play == fresh.play && aided.level == fresh.level)
        #expect(aided.encoded() != fresh.encoded(), "the aided flag is in the save")
        let changed: ColorAlchemySpiresSave = try await SpireSaveStates.state("settings-changed").driver.core.save
        #expect(!changed.settings.tutorial && changed.settings.clues == Choice.off)
        #expect(changed.play == fresh.play && changed.progress == fresh.progress)
    }

    @Test func theFixtureNamesTheTwelveStates() throws {
        let specs: [SpireSaveSpec] = try SpireSaveStates.specs()
        var names: [String] = []
        var extras: [String] = []
        for spec in specs {
            #expect(spec.steps.first?.run != nil, "\(spec.name) starts with a run")
            // The two extra bases only seed the malformed cases; only the twelve states carry pins.
            if spec.extra {
                extras.append(spec.name)
                continue
            }
            names.append(spec.name)
            #expect(spec.sha256.count == 64 && spec.sha256.allSatisfy(\.isHexDigit), "\(spec.name) sha256 pinned")
            #expect(spec.stateDigest.count == 64 && spec.stateDigest.allSatisfy(\.isHexDigit),
                    "\(spec.name) state digest pinned")
        }
        #expect(names == SpireSaveStates.names && extras == SpireSaveStates.extraNames)
    }

    // MARK: - US2: migration (T-016)

    @Test func schemaOneProgressMigratesToSchemaTwo() throws {
        let catalog: ColorAlchemySpiresGame.Catalog = try SpireSaveStates.gameCatalog()
        let fixtures: [[String: Any]] = try Self.fixtureList("migrations")
        #expect(fixtures.count == 6)
        #expect(Core.migrations.currentVersion == 2 && ColorAlchemySpiresSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        for spec in fixtures {
            let name: String = try #require(spec["name"] as? String)
            let canonical: String = try #require(spec["canonical"] as? String)
            let progress: SpireProgress = try SpireProgress.decode(Data(canonical.utf8))
            let pinned: String = try #require(spec["sha256"] as? String)
            #expect(progress.digest == pinned, "\(name): the copied fixture is the R03-G05-07 one")
            let input: [String: Any] = try Self.object(Data(canonical.utf8))
            let chained: [String: Any] = try Core.migrations.migrate(input, from: 1)
            let direct: [String: Any] = try ColorAlchemySpiresSave.migrateOneToTwo(input)
            let data: Data = try Self.serialized(chained)
            #expect(data == (try Self.serialized(direct)), "\(name): the chain runs the one step")
            switch Self.decoded(data, catalog) {
            case .success(let save):
                let levelID: String = progress.last ?? "cas-001"
                let level: ColorAlchemySpiresLevel = try SpireSaveStates.entry(levelID).level
                #expect(save.progress == progress, "\(name) progress kept")
                #expect(save.progress.solved == progress.solved && save.progress.unaided == progress.unaided)
                #expect(save.progress.cards == progress.cards && save.progress.tutorialStep == progress.tutorialStep)
                #expect(save.progress.encoded() == Data(canonical.utf8), "\(name) progress bytes kept")
                #expect(save.level == levelID, "\(name) level")
                #expect(save.play == Self.startState(level), "\(name) play at the level's start stacks")
                #expect(save.play.stacks == level.startStacks && save.play.movesSpent == 0 && save.play.lastTick == 0)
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
        let duplicate: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"cas-001\",\"cas-001\"],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let bad: [String: Any] = try Self.object(Data(duplicate.utf8))
        #expect(throws: (any Error).self) { _ = try ColorAlchemySpiresSave.migrateOneToTwo(bad) }
        #expect(throws: (any Error).self) { _ = try Core.migrations.migrate(bad, from: 1) }
        // A progress whose unaided level is not solved fails the step too.
        let unaided: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0,"
            + "\"unaided\":[\"cas-002\"]}"
        let notSolved: [String: Any] = try Self.object(Data(unaided.utf8))
        #expect(throws: (any Error).self) { _ = try ColorAlchemySpiresSave.migrateOneToTwo(notSolved) }
    }

    // MARK: - US2: malformed saves (T-016)

    @Test func malformedSavesAreRefusedWithTheirReasons() async throws {
        let catalog: ColorAlchemySpiresGame.Catalog = try SpireSaveStates.gameCatalog()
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
            let expected: SpireSaveRefusal = try #require(Self.refusal(refusalName, value), "\(name) refusal")
            var data: Data
            if let raw = spec["raw"] as? String {
                data = Data(raw.utf8)
            } else {
                let base: String = try #require(spec["base"] as? String)
                let edits: [[String: Any]] = (spec["edits"] as? [[String: Any]]) ?? []
                let saved: Data = try await SpireSaveStates.state(base).driver.core.save.encoded()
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
                #expect(refusal.code == "r03-g05.save." + refusalName, "\(name) code")
                seen.insert(refusalName)
            }
        }
        let reasons: Set<String> = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay",
                                    "statusMismatch", "badSolution", "badSettings"]
        #expect(seen == reasons, "one or more malformed saves per refusal reason")
    }

    @Test func theMalformedBasesHoldTheFactsTheirEditsAssume() async throws {
        // Counterexample 1: cas-002 at its start does not solve; a beam arrives with the wrong hue.
        let two: SpireCurriculumEntry = try SpireSaveStates.entry("cas-002")
        let twoReason: SpireBlock? = ColorAlchemySpiresField.judge(two.level, stacks: two.level.startStacks).reason
        if case .wrongHue = twoReason {} else {
            Issue.record("cas-002's start is not a wrong hue: \(String(describing: twoReason))")
        }
        // Counterexample 2 and the fixed spire (cas-041, height 1): cell 8 a rock, cell 1 a fixed spire whose stack
        // is not [0], cell 3 an empty plinth, every disc of kind 1 already on a plinth.
        let fortyOne: ColorAlchemySpiresLevel = try SpireSaveStates.entry("cas-041").level
        #expect(fortyOne.heights == 1 && fortyOne.cells[8].kind == .rock)
        #expect(fortyOne.cells[1].kind == .fixed && fortyOne.cells[1].stack != [0])
        #expect(fortyOne.cells[3].kind == .plinth && fortyOne.cells[3].stack.isEmpty)
        #expect(ColorAlchemySpiresField.trayLeft(fortyOne, stacks: fortyOne.startStacks)[1] == 0)
        // cas-001: 2 tray kinds, 6 cells, budget 5; the out-of-moves stacks judge to "hue 0".
        let one: ColorAlchemySpiresLevel = try SpireSaveStates.entry("cas-001").level
        #expect(one.tray.count == 2 && one.cells.count == 6 && one.budget == 5 && one.beams.count == 2)
        let out: ColorAlchemySpiresSave = try await SpireSaveStates.state("out-of-moves").driver.core.save
        #expect(ColorAlchemySpiresField.judge(one, stacks: out.play.stacks).reason == .wrongHue(beam: 0))
        // cas-001 is a 2 × 3 board: cells 0 and 5 are not neighbours.
        #expect(!one.grid.pairs.contains(CellPair(first: 0, second: 5)))
    }

    @Test func aKeptSolutionAboveSixtyFourActionsIsRefusedStrictlyAndDroppedOnReconcile() async throws {
        let catalog: ColorAlchemySpiresGame.Catalog = try SpireSaveStates.gameCatalog()
        // 32 place-then-lift pairs on cell 4 (64 moves), the witness place and a commit: 66 actions.
        var long: [Any] = []
        var tick: Int = 1
        for _ in 0..<32 {
            long.append(["place": ["cell": 4, "kind": 0, "tick": tick]])
            long.append(["lift": ["cell": 4, "tick": tick + 1]])
            tick += 2
        }
        long.append(["place": ["cell": 1, "kind": 0, "tick": tick]])
        long.append(["commit": ["tick": tick + 1]])
        #expect(long.count == 66)
        let longData: Data = try await Self.editedSave("solved", path: ["kept", "0", "actions"], value: long)
        #expect(Self.decoded(longData, catalog) == .failure(.badSolution("cas-001")), "66 actions")
        // A duplicate kept level is a bad solution.
        let solved: Any = try Self.object(try await SpireSaveStates.state("solved").driver.core.save.encoded())
        let solvedKept: [Any] = try #require((solved as? [String: Any])?["kept"] as? [Any])
        let twice: Data = try Self.serialized(try Self.edited(solved, path: ["kept"], op: "set",
                                                              newValue: solvedKept + solvedKept))
        #expect(Self.decoded(twice, catalog) == .failure(.badSolution("cas-001")), "a duplicate kept level")
        // An unsorted kept list (the first two of mid-cas-081's 80 swapped) is a bad solution.
        let mid: Any = try Self.object(try await SpireSaveStates.state("mid-cas-081").driver.core.save.encoded())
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
        let reconciled: (save: ColorAlchemySpiresSave, dropped: Int) =
            try ColorAlchemySpiresSave.decodeReconciling(longData, catalog: catalog)
        #expect(reconciled.dropped == 1 && reconciled.save.kept.isEmpty)
        #expect(reconciled.save.progress.solved == ["cas-001"], "the level stays solved")
    }

    @Test func theSizeLimitIsCheckedOnRawBytes() async throws {
        let catalog: ColorAlchemySpiresGame.Catalog = try SpireSaveStates.gameCatalog()
        #expect(ColorAlchemySpiresSave.maxBytes == 65_536)
        let save: ColorAlchemySpiresSave = try await SpireSaveStates.state("fresh").driver.core.save
        // A valid save padded with trailing spaces to exactly 64 KiB is accepted (edge case); one byte more is not.
        var exact: Data = save.encoded()
        exact.append(Data(repeating: 0x20, count: ColorAlchemySpiresSave.maxBytes - exact.count))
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
        #expect(SpireSaveRefusal.tooLarge.code == "r03-g05.save.tooLarge")
    }

    @Test func refusalCodesAreStable() {
        #expect(SpireCodes.codePrefix == "r03-g05")
        let refusals: [SpireSaveRefusal] = [.damaged, .tooLarge, .unknownLevel("cas-101"), .lockedLevel("cas-005"),
                                            .invalidPlay, .statusMismatch, .badSolution("cas-001"), .badSettings]
        let names: [String] = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                               "badSolution", "badSettings"]
        for index in 0..<refusals.count { #expect(refusals[index].code == "r03-g05.save." + names[index]) }
    }
}
