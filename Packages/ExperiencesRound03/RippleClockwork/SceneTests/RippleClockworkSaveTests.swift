// RippleClockworkSaveTests — feature R03-G02-08 T-R03G0208-013 and T-R03G0208-017 (agent I) (FR-R03G0208-001, 002,
// 003, 011; SC-R03G0208-001, 002, 003; US1, US2; clarifications 1, 2, 6, 7, 9; research D5, D6; data-model
// §RippleClockworkSave; contracts/persistence.md). Written before the code it proves.
// - The 12 saved states of US1 are built here by driving `RippleClockworkExperienceCore` with its own actions on the
//   bundled catalog (fresh; mid-level rc-081 with 2 moves, one a selector shift; out of moves; blocked by a missed
//   node; blocked by a touched volume; solved; all 100 solved; tutorial off; clues on; clues off; aided by the hint
//   ladder; five levels with kept solutions). Each encodes canonically (keys exactly `kept`, `level`, `play`,
//   `progress`, `settings`; `play` exactly `aided`, `lastTick`, `movesSpent`, `ratioIndices`, `status`, `steps`;
//   sorted, compact), decodes equal and re-encodes byte for byte; the SHA-256 of each save is printed as
//   `PROBE save-digest <name> <hex>` and compared with `pinnedDigests` (all 12 pinned).
// - The 6 schema 1 progress fixtures of R03-G02-07 (copied into `Fixtures/save-fixtures.json`) migrate through the
//   core's `migrations` and through `RippleClockworkSave.migrateOneToTwo` to schema 2 with every progress fact kept,
//   the level `last` (or rc-001) at its start, unaided, default settings and no kept solutions; a schema 3 save is
//   refused as newer; a schema 1 progress that fails its own decode fails the step.
// - The malformed saves of the fixture (raw bodies and edits of built saves) give their typed refusals; the size
//   limit is checked on the raw bytes (65,536 accepted, 65,537 refused as too large before parsing).
// The shared builder of the 12 states (`ClockSaveStates`, `ClockCoreDriver`) is used by
// `RippleClockworkExperienceCoreTests` too. Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreDiagnostics
@testable import RippleClockworkCore
@testable import RippleClockworkScene

/// Why building or reading a test state failed.
enum ClockStateError: Error, Sendable {
    case missing(String)
    case refused(String)
    case unexpected(String)
}

/// A core and the tick of the next action: every action carries a tick one above the one before, so the play never
/// refuses it as stale.
struct ClockCoreDriver: Sendable {
    /// The core being driven.
    var core: RippleClockworkExperienceCore
    /// The tick of the last action sent.
    var tick: Int

    /// A driver of `core` whose next action is at `tick` + 1.
    init(core: RippleClockworkExperienceCore, tick: Int = 0) {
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
            throw ClockStateError.refused("\(control) \(values): \(result.code)")
        }
    }

    /// Plays the catalog witness of `entry` on the open level: each `[control, delta]` move is a `dial.turn` of a
    /// dial (control below the dial count) or a `selector.shift` of selector `control − dials` (research D10).
    mutating func playWitness(_ entry: ClockCurriculumEntry) throws {
        let dials: Int = entry.level.dials.count
        for move in entry.moves {
            if move.control < dials {
                try must("dial.turn", [Double(move.control), Double(move.delta)])
            } else {
                try must("selector.shift", [Double(move.control - dials), Double(move.delta)])
            }
        }
    }

    /// Opens the level of `entry`, plays its witness and commits; throws unless the play ends solved.
    mutating func solve(_ entry: ClockCurriculumEntry) throws {
        try must("level.open", [Double(entry.index + 1)])
        try playWitness(entry)
        try must("play.commit")
        guard core.save.play.status == .solved else {
            throw ClockStateError.unexpected("\(entry.level.id) ended \(core.save.play.status)")
        }
    }
}

/// One named saved state of US1.
struct ClockNamedState: Sendable {
    /// The state's name, used in the probes and the pinned digests.
    let name: String
    /// The driver holding the core in that state.
    let driver: ClockCoreDriver
}

/// A level and at most one move from its start whose commit is blocked by a touched volume (every node held).
struct ClockVolumeProbe: Sendable {
    /// The catalog index of the level.
    let index: Int
    /// The control and values of the move, or nil when the start settings already touch a volume.
    let control: String?
    /// The values of the move.
    let values: [Double]
}

/// The 12 saved states of US1, built once per process by driving the core on the bundled catalog.
enum ClockSaveStates {
    /// The experience id used as the digest builder's domain (the engine's convention).
    static let experienceID: String = "r03-g02.ripple-clockwork"
    /// The names of the 12 states, in build order.
    static let names: [String] = ["fresh", "mid-rc-081", "out-of-moves", "blocked-node", "blocked-volume", "solved",
                                  "all-100", "tutorial-off", "clues-on", "clues-off", "aided", "kept-five"]

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ClockCurriculum, ClockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ClockCurriculum, ClockCurriculumError> {
        do {
            return .success(try ClockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum.
    static func catalog() throws -> ClockCurriculum {
        try loaded.get()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> ClockCurriculumEntry {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        throw ClockStateError.missing("level \(id)")
    }

    /// The build, started once per process.
    static let built: Task<[ClockNamedState], any Error> = Task { () async throws -> [ClockNamedState] in
        try await build()
    }

    /// The 12 states in the order of `names`.
    static func states() async throws -> [ClockNamedState] {
        try await built.value
    }

    /// The state named `name`.
    static func state(_ name: String) async throws -> ClockNamedState {
        for named in try await states() where named.name == name { return named }
        throw ClockStateError.missing("state \(name)")
    }

    /// The state digest of `core` as the engine computes it (domain the experience id).
    static func digest(_ core: RippleClockworkExperienceCore) throws -> String {
        var builder: DigestBuilder = DigestBuilder(domain: experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish().hex
    }

    /// The id of level `number`: "rc-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "rc-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// Whether `settings` hold every node of `level` and touch a volume (a commit there is blocked by the volume).
    static func touchesVolumeOnly(_ level: RippleClockworkLevel, _ settings: ClockSettings) -> Bool {
        let judgement: ClockJudgement = RippleClockworkField.judge(level, settings)
        return judgement.firstMiss == nil && judgement.contact != nil
    }

    /// The first catalog level (in order) with volumes whose start settings, or one set or shift from them, hold every
    /// node and touch a volume. Throws when the catalog has none (the blocked-volume state cannot be built).
    static func volumeProbe(_ curriculum: ClockCurriculum) throws -> ClockVolumeProbe {
        for entry in curriculum.entries where !entry.level.volumes.isEmpty && !entry.level.certifiedImpossible {
            let level: RippleClockworkLevel = entry.level
            let start: ClockSettings = level.startSettings
            if touchesVolumeOnly(level, start) {
                return ClockVolumeProbe(index: entry.index, control: nil, values: [])
            }
            for dial in 0..<level.dials.count {
                for step in 0..<level.dials[dial].steps where step != start.dialSteps[dial] {
                    var settings: ClockSettings = start
                    settings.dialSteps[dial] = step
                    if touchesVolumeOnly(level, settings) {
                        return ClockVolumeProbe(index: entry.index, control: "dial.set",
                                                values: [Double(dial), Double(step)])
                    }
                }
            }
            for selector in 0..<level.ratios.count {
                let shifts: [Int] = [-1, 1]
                for by in shifts {
                    let next: Int = start.ratioIndices[selector] + by
                    guard next >= 0 && next < level.ratios[selector].allowed.count else { continue }
                    var settings: ClockSettings = start
                    settings.ratioIndices[selector] = next
                    if touchesVolumeOnly(level, settings) {
                        return ClockVolumeProbe(index: entry.index, control: "selector.shift",
                                                values: [Double(selector), Double(by)])
                    }
                }
            }
        }
        throw ClockStateError.missing("a level blocked by a volume within one move of its start")
    }

    /// Builds the 12 states: the settings, aided, blocked-node and out-of-moves states from a fresh core; the others
    /// along one run that solves the 100 catalog witnesses in order (research D10).
    static func build() async throws -> [ClockNamedState] {
        let curriculum: ClockCurriculum = try catalog()
        let one: RippleClockworkLevel = try entry("rc-001").level
        if !one.volumes.isEmpty || RippleClockworkField.judge(one, one.startSettings).isSolved {
            throw ClockStateError.unexpected("rc-001 has volumes or solves at its start; pick other states")
        }
        let fresh: ClockCoreDriver = ClockCoreDriver(core: try await RippleClockworkExperienceCore.prepare(seed: 0))
        var tutorialOff: ClockCoreDriver = fresh
        try tutorialOff.must("settings.tutorial", [0])
        var cluesOn: ClockCoreDriver = fresh
        try cluesOn.must("settings.clues", [1])
        var cluesOff: ClockCoreDriver = fresh
        try cluesOff.must("settings.clues", [2])
        var aided: ClockCoreDriver = fresh
        for _ in 0..<3 { try aided.must("hint.next") }
        // rc-001 has no volume and its start does not solve: a commit there is blocked by a missed node.
        var blockedNode: ClockCoreDriver = fresh
        try blockedNode.must("play.commit")
        // A whole turn of a dial is a no-op that costs one move; the budget of them, then a commit, fails.
        var outOfMoves: ClockCoreDriver = fresh
        let fullTurn: Double = Double(one.dials[0].steps)
        for _ in 0..<one.budget { try outOfMoves.must("dial.turn", [0, fullTurn]) }
        try outOfMoves.must("play.commit")
        let volume: ClockVolumeProbe = try volumeProbe(curriculum)
        var run: ClockCoreDriver = fresh
        var solved: ClockCoreDriver? = nil
        var keptFive: ClockCoreDriver? = nil
        var blockedVolume: ClockCoreDriver? = nil
        var mid: ClockCoreDriver? = nil
        for entry in curriculum.entries {
            // Captured while the level is open and before it is solved.
            if entry.index == volume.index {
                var copy: ClockCoreDriver = run
                try copy.must("level.open", [Double(entry.index + 1)])
                if let control = volume.control { try copy.must(control, volume.values) }
                try copy.must("play.commit")
                blockedVolume = copy
            }
            if entry.index == 80 {
                // rc-081: a turn of dial 0 and a shift of selector 0 away from its start (2 moves).
                guard !entry.level.ratios.isEmpty else { throw ClockStateError.unexpected("rc-081 has no selector") }
                var copy: ClockCoreDriver = run
                try copy.must("level.open", [81])
                try copy.must("dial.turn", [0, 1])
                let by: Double = entry.level.ratios[0].start > 0 ? -1 : 1
                try copy.must("selector.shift", [0, by])
                mid = copy
            }
            try run.solve(entry)
            switch entry.index + 1 {
            case 1: solved = run
            case 5: keptFive = run
            default: break
            }
        }
        guard let solved, let keptFive, let blockedVolume, let mid else {
            throw ClockStateError.missing("a state along the witness run")
        }
        let drivers: [ClockCoreDriver] = [fresh, mid, outOfMoves, blockedNode, blockedVolume, solved, run,
                                          tutorialOff, cluesOn, cluesOff, aided, keptFive]
        var states: [ClockNamedState] = []
        for index in 0..<names.count { states.append(ClockNamedState(name: names[index], driver: drivers[index])) }
        return states
    }
}

@Suite struct RippleClockworkSaveTests {
    typealias Core = RippleClockworkExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The SHA-256 of each state's save bytes, pinned 2026-12-03 after two agreeing host runs (ripple-host and
    /// ripple-host-2, T-R03G0208-025); every state must match its pin.
    static let pinnedDigests: [String: String] = [
        "aided": "2c6b5f390a12fc4aa71a2944c950a31fa9679489d4f8f145e64bb356688deca3",
        "all-100": "6e1ab16a380a36e5ce4f38caff79b96778b83fbd512574017fb513387fda30ae",
        "blocked-node": "1e742db609d6a35946be9ad651dfb2ed3af7c91828125162f83fb941ebe18ba1",
        "blocked-volume": "903789061d6fcd25670df00b7067a97b57aff7686c952841b85e63e4dbbbe866",
        "clues-off": "e0886ff433a0c94baf9790bc97ef346d6a203141350cd193e66c08d256a36ee8",
        "clues-on": "3fd6d996d88e6a3bb16fd55ae21bdd73819e26169b17dfda955ef13d8c49b6d3",
        "fresh": "527e996fc013205a14fbef27744d30b2941b6970f392857ecd49b7cab5fdc859",
        "kept-five": "51140e43b140a65acb54ce1cf023012388b9f0e462aa26ddf49b2b17109c8db7",
        "mid-rc-081": "93906e10fb85a33d1a79dc016016b6ea0bf2ccdb4122488aec2002591f8c0cb3",
        "out-of-moves": "5ea2c492b525a3ea19b4357dd5c8558821e87c2378504827481615a14d808276",
        "solved": "175a689e5f70fb6681f11d51bf8bb89dfda73749b6bb26146e509e413c68a662",
        "tutorial-off": "7b0fe17c29029cd2c74b322fdd46acf16026f00882663e5a1f27894e5c51a4d6",
    ]

    /// The top-level keys of a save, sorted.
    static let saveKeys: [String] = ["kept", "level", "play", "progress", "settings"]
    /// The keys of a save's play object, sorted.
    static let playKeys: [String] = ["aided", "lastTick", "movesSpent", "ratioIndices", "status", "steps"]

    /// The fixture file, parsed on each use (a small file; a stored static would not be Sendable).
    static var fixture: Result<[String: Any], ClockStateError> { loadFixture() }

    /// Loads Fixtures/save-fixtures.json from the test bundle as a plain JSON object.
    static func loadFixture() -> Result<[String: Any], ClockStateError> {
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
        guard let list = object[key] as? [[String: Any]] else { throw ClockStateError.missing("fixture \(key)") }
        return list
    }

    /// Decodes `data` against the catalog (strict decode).
    static func decoded(_ data: Data, _ catalog: ClockCurriculum) -> Result<RippleClockworkSave, ClockSaveRefusal> {
        do {
            return .success(try RippleClockworkSave.decode(data, catalog: catalog))
        } catch {
            return .failure(error)
        }
    }

    /// The refusal a fixture names, or nil for an unknown name.
    static func refusal(_ name: String, _ value: String) -> ClockSaveRefusal? {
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
        throw ClockStateError.missing("edit path \(Array(path))")
    }

    /// The JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ClockStateError.unexpected("not a JSON object")
        }
        return object
    }

    /// `object` as compact JSON with sorted keys.
    static func serialized(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
    }

    /// The start play state of `level` (its start settings, tick 0, no move, playing).
    static func startState(_ level: RippleClockworkLevel) -> RippleClockworkState {
        RippleClockworkPlay(level: level).state
    }

    // MARK: - US1: the 12 states (T-013)

    /// One case per state (X-R03-G02, 2026-12-03): a case's restore and decode checks cost up to about 2 s in a debug
    /// build, and the time allowance applies to each case, so one loop over all twelve no longer meets it under the
    /// load of a full parallel simulator run.
    @Test(arguments: ClockSaveStates.names)
    func twelveStatesEncodeCanonicallyAndRoundTrip(_ name: String) async throws {
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        #expect(try await ClockSaveStates.states().count == 12)
        #expect(RippleClockworkSave.schema == 2 && RippleClockworkSave.maxBytes == 65_536)
        do {
            let named: ClockNamedState = try await ClockSaveStates.state(name)
            let save: RippleClockworkSave = named.driver.core.save
            let data: Data = save.encoded()
            #expect(data.count <= RippleClockworkSave.maxBytes, "\(named.name) size \(data.count)")
            let text: String = String(decoding: data, as: UTF8.self)
            #expect(text.hasPrefix("{\"kept\":["), "\(named.name) starts with the first sorted key")
            #expect(!text.contains("\n") && !text.contains(": "), "\(named.name) is compact")
            let object: [String: Any] = try Self.object(data)
            #expect(object.keys.sorted() == Self.saveKeys, "\(named.name) keys")
            let play: [String: Any] = try #require(object["play"] as? [String: Any])
            #expect(play.keys.sorted() == Self.playKeys, "\(named.name) play keys")
            #expect((play["aided"] as? Bool) == save.aided, "\(named.name) play.aided")
            #expect((play["status"] as? String) == save.play.status.text, "\(named.name) canonical status text")
            #expect((play["steps"] as? [Int]) == save.play.settings.dialSteps, "\(named.name) steps")
            #expect((play["ratioIndices"] as? [Int]) == save.play.settings.ratioIndices, "\(named.name) ratios")
            #expect((play["movesSpent"] as? Int) == save.play.movesSpent, "\(named.name) moves")
            #expect((play["lastTick"] as? Int) == save.play.lastTick, "\(named.name) last tick")
            #expect((object["level"] as? String) == save.level, "\(named.name) level")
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
            #expect(Self.pinnedDigests[named.name] == hex, "\(named.name) pinned save digest")
        }
    }

    @Test func theStatesHoldTheirFacts() async throws {
        let first: ClockCurriculumEntry = try ClockSaveStates.entry("rc-001")
        let one: RippleClockworkLevel = first.level
        let fresh: RippleClockworkSave = try await ClockSaveStates.state("fresh").driver.core.save
        #expect(fresh.level == "rc-001" && fresh.play == Self.startState(one) && !fresh.aided)
        #expect(fresh.progress.solved.isEmpty && fresh.progress.unaided.isEmpty && fresh.progress.cards.isEmpty)
        #expect(fresh.kept.isEmpty && fresh.settings == GuideSettings.standard)
        let midEntry: ClockCurriculumEntry = try ClockSaveStates.entry("rc-081")
        let mid: RippleClockworkSave = try await ClockSaveStates.state("mid-rc-081").driver.core.save
        #expect(mid.level == "rc-081" && mid.play.movesSpent == 2 && mid.play.status == .playing)
        #expect(mid.play.settings.ratioIndices[0] != midEntry.level.ratios[0].start, "a selector was shifted")
        #expect(mid.play.settings.dialSteps[0] != midEntry.level.dials[0].start, "a dial was turned")
        #expect(mid.progress.solved.count == 80 && mid.kept.count == 80 && !mid.aided)
        let out: RippleClockworkSave = try await ClockSaveStates.state("out-of-moves").driver.core.save
        #expect(out.play.status == .failed(.noMovesLeft) && out.play.movesSpent == one.budget)
        #expect(out.play.settings == one.startSettings)
        let node: RippleClockworkSave = try await ClockSaveStates.state("blocked-node").driver.core.save
        if case .blocked(.missedNode) = node.play.status {} else { Issue.record("blocked-node: \(node.play.status)") }
        #expect(node.play.movesSpent == 0 && node.play.status.text.hasPrefix("blocked node "))
        let volume: RippleClockworkSave = try await ClockSaveStates.state("blocked-volume").driver.core.save
        if case .blocked(.touchedVolume) = volume.play.status {} else {
            Issue.record("blocked-volume: \(volume.play.status)")
        }
        #expect(volume.play.status.text.hasPrefix("blocked volume ") && volume.play.movesSpent <= 1)
        let solved: RippleClockworkSave = try await ClockSaveStates.state("solved").driver.core.save
        #expect(solved.play.status == .solved && solved.progress.solved == ["rc-001"])
        #expect(solved.progress.unaided == ["rc-001"], "a solve without hints is unaided")
        #expect(solved.kept.count == 1 && solved.kept.first?.level == "rc-001")
        #expect(solved.kept.first?.moves == first.moveCount)
        #expect(solved.kept.first?.actions.count == first.moveCount + 1, "the witness moves and one commit")
        let all: RippleClockworkSave = try await ClockSaveStates.state("all-100").driver.core.save
        #expect(all.progress.solved.count == 100 && all.kept.count == 100 && all.level == "rc-100")
        #expect(all.progress.unaided.count == 100)
        #expect(ClockLevelList(progress: all.progress).allSolved)
        let tutorial: RippleClockworkSave = try await ClockSaveStates.state("tutorial-off").driver.core.save
        #expect(!tutorial.settings.tutorial && tutorial.settings.clues == Choice.system)
        let on: RippleClockworkSave = try await ClockSaveStates.state("clues-on").driver.core.save
        #expect(on.settings.clues == Choice.on && on.settings.tutorial)
        let off: RippleClockworkSave = try await ClockSaveStates.state("clues-off").driver.core.save
        #expect(off.settings.clues == Choice.off)
        // The aided flag is saved with the play (clarification 9) and is part of the save's bytes.
        let aided: RippleClockworkSave = try await ClockSaveStates.state("aided").driver.core.save
        #expect(aided.aided && aided.play == fresh.play && aided.level == fresh.level)
        #expect(aided.encoded() != fresh.encoded())
        let five: RippleClockworkSave = try await ClockSaveStates.state("kept-five").driver.core.save
        #expect(five.kept.count == 5 && five.level == "rc-005")
        var sortedLevels: [String] = []
        for kept in five.kept { sortedLevels.append(kept.level) }
        #expect(sortedLevels == ["rc-001", "rc-002", "rc-003", "rc-004", "rc-005"], "kept sorted by level")
    }

    // MARK: - US2: migration (T-017)

    @Test func schemaOneProgressMigratesToSchemaTwo() throws {
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        let fixtures: [[String: Any]] = try Self.fixtureList("schema1Progress")
        #expect(fixtures.count == 6)
        #expect(Core.migrations.currentVersion == 2 && RippleClockworkSave.schema == 2)
        for spec in fixtures {
            let name: String = try #require(spec["name"] as? String)
            let canonical: String = try #require(spec["canonical"] as? String)
            let progress: ClockProgress = try ClockProgress.decode(Data(canonical.utf8))
            if let pinned = spec["digest"] as? String, pinned.count == 64 {
                #expect(progress.digest == pinned, "\(name): the copied fixture is the R03-G02-07 one")
            }
            let input: [String: Any] = try Self.object(Data(canonical.utf8))
            let chained: [String: Any] = try Core.migrations.migrate(input, from: 1)
            let direct: [String: Any] = try RippleClockworkSave.migrateOneToTwo(input)
            let data: Data = try Self.serialized(chained)
            #expect(data == (try Self.serialized(direct)), "\(name): the chain runs the one step")
            switch Self.decoded(data, catalog) {
            case .success(let save):
                let levelID: String = progress.last ?? "rc-001"
                let level: RippleClockworkLevel = try ClockSaveStates.entry(levelID).level
                #expect(save.progress == progress, "\(name) progress kept")
                #expect(save.progress.solved == progress.solved && save.progress.unaided == progress.unaided)
                #expect(save.progress.cards == progress.cards && save.progress.tutorialStep == progress.tutorialStep)
                #expect(save.progress.encoded() == Data(canonical.utf8), "\(name) progress bytes kept")
                #expect(save.level == levelID, "\(name) level")
                #expect(save.play == Self.startState(level), "\(name) play at the level start")
                #expect(!save.aided, "\(name) unaided")
                #expect(save.kept.isEmpty && save.settings == GuideSettings.standard, "\(name) defaults")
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
        let duplicate: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"rc-001\",\"rc-001\"],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let bad: [String: Any] = try Self.object(Data(duplicate.utf8))
        #expect(throws: (any Error).self) { _ = try RippleClockworkSave.migrateOneToTwo(bad) }
        #expect(throws: (any Error).self) { _ = try Core.migrations.migrate(bad, from: 1) }
    }

    // MARK: - US2: malformed saves (T-017)

    @Test func malformedSavesAreRefusedWithTheirReasons() async throws {
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        let specs: [[String: Any]] = try Self.fixtureList("malformed")
        #expect(specs.count >= 10)
        var seen: Set<String> = []
        for spec in specs {
            let name: String = try #require(spec["name"] as? String)
            let refusalName: String = try #require(spec["refusal"] as? String)
            let value: String = (spec["value"] as? String) ?? ""
            let expected: ClockSaveRefusal = try #require(Self.refusal(refusalName, value), "\(name) refusal")
            let data: Data
            if let raw = spec["raw"] as? String {
                data = Data(raw.utf8)
            } else {
                let base: String = try #require(spec["base"] as? String)
                let edits: [[String: Any]] = try #require(spec["edits"] as? [[String: Any]])
                var object: Any = try Self.object(try await ClockSaveStates.state(base).driver.core.save.encoded())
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
                #expect(refusal.code == "r03-g02.save." + refusalName, "\(name) code")
                seen.insert(refusalName)
            }
        }
        // One per refusal reason except the size limit, which is generated below.
        let reasons: Set<String> = ["damaged", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                                    "badSolution", "badSettings"]
        #expect(seen == reasons)
    }

    @Test func theSizeLimitIsCheckedOnRawBytes() async throws {
        let catalog: ClockCurriculum = try ClockSaveStates.catalog()
        #expect(RippleClockworkSave.maxBytes == 65_536)
        let save: RippleClockworkSave = try await ClockSaveStates.state("fresh").driver.core.save
        // A valid save padded with trailing spaces to exactly 64 KiB is accepted (edge case); one byte more is not.
        var exact: Data = save.encoded()
        exact.append(Data(repeating: 0x20, count: RippleClockworkSave.maxBytes - exact.count))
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
        #expect(ClockSaveRefusal.tooLarge.code == "r03-g02.save.tooLarge")
    }

    @Test func refusalCodesAreStable() {
        let cases: [(ClockSaveRefusal, String)] = [
            (.damaged, "damaged"), (.tooLarge, "tooLarge"), (.unknownLevel("rc-101"), "unknownLevel"),
            (.lockedLevel("rc-005"), "lockedLevel"), (.invalidPlay, "invalidPlay"),
            (.statusMismatch, "statusMismatch"), (.badSolution("rc-001"), "badSolution"),
            (.badSettings, "badSettings"),
        ]
        for (refusal, name) in cases { #expect(refusal.code == "r03-g02.save." + name) }
    }
}
