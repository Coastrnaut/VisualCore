// PuzzleSaveTests — feature R03-G04-08 T-R03G0408-030 (agent L) (convergence; research D1, D4; contract
// specs/r03-g04-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The shared schema 2 save of the
// round-three level puzzles (`PuzzleSave`), lifted from Prism Symphony's save, over a tiny test-only game declared
// here (`AdderGame`: levels "ad-001" … "ad-003" with a target sum and a move budget, code prefix "tt-g08") so nothing
// here is Prism's, Ripple's, Helix's or Archipelago's. The game types are internal: `PuzzleSessionTests` reuses them.
// - `encoded()`: sorted keys, no whitespace, exactly the five keys, the play object holds the boolean `aided`; the
//   exact bytes of one save are pinned; decode gives the value back and re-encoding gives the same bytes.
// - Strict decode order: 65,537 raw bytes `tooLarge` (65,536 not); a non-object and wrong keys `damaged`; a level
//   that is not a string `damaged`; an unknown level `unknownLevel` before a damaged progress; a damaged progress;
//   a locked level `lockedLevel` before a damaged play; play keys and a non-boolean `aided` `damaged`; the game's
//   own `damaged`, `invalidPlay` and `statusMismatch`; damaged kept entries before settings; `badSettings` before
//   `badSolution`; `badSolution` for a kept solution that does not replay or whose level is not solved.
// - `decodeReconciling`: drops and counts the kept solution a strict decode refuses; a clean save drops nothing.
// - `migrateOneToTwo`: opens `last` (or level 1) at its start, not aided, standard settings, no kept solutions.
// The newer-schema refusal belongs to the shared migration chain and is not tested here.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

// MARK: - The test-only game

/// The test prefix, declared here.
enum AdderCodes: PuzzleCodePrefix {
    static var codePrefix: String { "tt-g08" }
}

/// The rules of the test progression: "ad-001" … "ad-003", one band of 3, 2 solved levels open the next band.
enum AdderRules: LevelProgressRules {
    static var idPrefix: String { "ad-" }
    static var levelCount: Int { 3 }
    static var perBand: Int { 3 }
    static var bandOpening: Int { 2 }
    static var finishedStep: Int { 2 }
    static var cardIDs: [String] { [] }
    static var reasonCode: String { "test.adder-progress" }
    static var completeHeader: String { "Every adder level done" }
}

/// A test-only action: add an amount (1 … 9), undo, redo, restart and commit, each at a tick.
enum AdderAction: TraceableAction {
    case add(amount: Int, tick: Int)
    case undo(tick: Int)
    case redo(tick: Int)
    case restart(tick: Int)
    case commit(tick: Int)

    var traceKind: TraceKind {
        switch self {
        case .add: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    /// The action's tick.
    var tick: Int {
        switch self {
        case .add(_, let tick): tick
        case .undo(let tick): tick
        case .redo(let tick): tick
        case .restart(let tick): tick
        case .commit(let tick): tick
        }
    }

    func renumbered(tick: Int) -> AdderAction {
        switch self {
        case .add(let amount, _): .add(amount: amount, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
}

/// One test level: reach `target` by adding, within `budget` moves.
struct AdderLevel: Sendable, Equatable {
    let id: String
    let target: Int
    let budget: Int
}

/// The test catalog.
struct AdderCatalog: Sendable, Equatable {
    let levels: [AdderLevel]

    /// "ad-001" (3 in 3), "ad-002" (5 in 3), "ad-003" (4 in 2).
    static let standard: AdderCatalog = AdderCatalog(levels: [
        AdderLevel(id: "ad-001", target: 3, budget: 3),
        AdderLevel(id: "ad-002", target: 5, budget: 3),
        AdderLevel(id: "ad-003", target: 4, budget: 2),
    ])

    /// A catalog without levels.
    static let empty: AdderCatalog = AdderCatalog(levels: [])
}

/// The status of a test play.
enum AdderStatus: String, Sendable, Equatable {
    case playing
    case solved
    case failed
}

/// The saved part of a test play.
struct AdderState: Sendable, Equatable {
    var level: String
    var value: Int
    var moves: Int
    var tick: Int
    var status: AdderStatus
}

/// A test play: its level and its current state. No history: undo and redo are refused; a restart zeroes the sum.
struct AdderPlay: Sendable, Equatable {
    let level: AdderLevel
    var state: AdderState
}

/// The test game.
enum AdderGame: PuzzleSessionGame {
    typealias Codes = AdderCodes
    typealias Rules = AdderRules
    typealias Action = AdderAction
    typealias Level = AdderLevel
    typealias Catalog = AdderCatalog
    typealias Play = AdderPlay
    typealias State = AdderState

    static var playKeys: Set<String> { ["aided", "moves", "status", "tick", "value"] }

    static func loadCatalog() throws -> AdderCatalog {
        AdderCatalog.standard
    }

    static func level(_ id: String, in catalog: AdderCatalog) -> AdderLevel? {
        for level in catalog.levels where level.id == id {
            return level
        }
        return nil
    }

    static func playObject(_ state: AdderState, aided: Bool) -> [String: Any] {
        ["aided": aided, "moves": state.moves, "status": state.status.rawValue, "tick": state.tick,
         "value": state.value]
    }

    static func state(from object: [String: Any], level: AdderLevel)
        throws(PuzzleSaveRefusal<AdderCodes>) -> AdderState {
        guard let value = StrictJSON.integer(object["value"]), let moves = StrictJSON.integer(object["moves"]),
              let tick = StrictJSON.integer(object["tick"]), let text = object["status"] as? String else {
            throw .damaged
        }
        guard value >= 0, value <= 99, moves >= 0, moves <= level.budget, tick >= 0,
              let status = AdderStatus(rawValue: text) else {
            throw .invalidPlay
        }
        switch status {
        case .playing:
            break
        case .solved:
            guard value == level.target else { throw .statusMismatch }
        case .failed:
            guard value != level.target, moves >= level.budget else { throw .statusMismatch }
        }
        return AdderState(level: level.id, value: value, moves: moves, tick: tick, status: status)
    }

    static func freshPlay(_ level: AdderLevel) -> AdderPlay {
        AdderPlay(level: level, state: AdderState(level: level.id, value: 0, moves: 0, tick: 0, status: .playing))
    }

    static func restoredPlay(_ level: AdderLevel, _ state: AdderState) -> AdderPlay? {
        guard state.level == level.id, state.moves <= level.budget else { return nil }
        return AdderPlay(level: level, state: state)
    }

    static func state(of play: AdderPlay) -> AdderState {
        play.state
    }

    static func level(of play: AdderPlay) -> AdderLevel {
        play.level
    }

    static func verifies(_ solution: KeptSolution<AdderAction>, level: AdderLevel) -> Bool {
        guard solution.level == level.id, let last = solution.actions.last, last.traceKind == .commit else {
            return false
        }
        var play: AdderPlay = freshPlay(level)
        for action in solution.actions {
            let result: PuzzleMoveResult = perform(action, on: &play)
            if case .rejected = result { return false }
        }
        return play.state.status == .solved && play.state.moves == solution.moves
    }

    static func reconcile(_ kept: [KeptSolution<AdderAction>], catalog: AdderCatalog)
        -> (kept: [KeptSolution<AdderAction>], dropped: Int) {
        KeptSolutions.reconcile(kept, verifies: { (solution: KeptSolution<AdderAction>) -> Bool in
            guard let level = AdderGame.level(solution.level, in: catalog) else { return false }
            return AdderGame.verifies(solution, level: level)
        })
    }

    static func perform(_ action: AdderAction, on play: inout AdderPlay) -> PuzzleMoveResult {
        guard action.tick == play.state.tick + 1 else { return .rejected("staleTick") }
        guard play.state.status == .playing else { return .rejected("finished") }
        var next: AdderState = play.state
        next.tick = action.tick
        switch action {
        case .add(let amount, _):
            guard amount >= 1, amount <= 9 else { return .rejected("badAmount") }
            guard next.moves < play.level.budget else { return .rejected("noMoves") }
            next.value += amount
            next.moves += 1
            play.state = next
            return .moved
        case .restart:
            next.value = 0
            next.moves = 0
            play.state = next
            return .moved
        case .undo, .redo:
            return .rejected("noHistory")
        case .commit:
            if next.value == play.level.target {
                next.status = .solved
            } else if next.moves >= play.level.budget {
                next.status = .failed
            }
            play.state = next
            return .committed(solved: next.status == .solved)
        }
    }

    static func end(of state: AdderState) -> PuzzleEnd? {
        switch state.status {
        case .playing: nil
        case .solved: .solved
        case .failed: .failed
        }
    }

    static func movesSpent(_ state: AdderState) -> Int {
        state.moves
    }

    static func fingerprint(_ state: AdderState) -> String {
        "\(state.level)|\(state.value)|\(state.moves)|\(state.tick)|\(state.status.rawValue)"
    }
}

/// Shared values of the adder tests (also used by `PuzzleSessionTests`).
enum AdderFixture {
    typealias Progress = LevelProgress<AdderRules>
    typealias Solution = KeptSolution<AdderAction>

    /// A solution of `level` adding `amounts` (ticks 1 … n), then one commit, stating `moves`.
    static func solution(_ level: String, amounts: [Int], moves: Int) -> Solution {
        var actions: [AdderAction] = []
        for amount in amounts {
            actions.append(.add(amount: amount, tick: actions.count + 1))
        }
        actions.append(.commit(tick: actions.count + 1))
        return Solution(level: level, actions: actions, moves: moves)
    }

    /// `progress` opened at `id` (records an issue when it does not open).
    static func opened(_ progress: Progress, _ id: String) -> Progress {
        switch progress.open(id) {
        case .success(let opened):
            return opened
        case .failure:
            Issue.record("\(id) should open")
            return progress
        }
    }

    /// "ad-001" solved unaided, "ad-002" opened last.
    static func firstSolved() -> Progress {
        opened(Progress.fresh.recordSolve("ad-001", unaided: true), "ad-002")
    }

    /// "ad-001" solved unaided and "ad-002" solved aided, "ad-002" opened last.
    static func twoSolved() -> Progress {
        let first: Progress = Progress.fresh.recordSolve("ad-001", unaided: true)
        let solved: Progress = first.recordSolve("ad-002", unaided: false)
        return opened(solved, "ad-002")
    }
}

// MARK: - Tests

@Suite struct PuzzleSaveTests {
    fileprivate typealias Save = PuzzleSave<AdderGame>
    fileprivate typealias Refusal = PuzzleSaveRefusal<AdderCodes>
    fileprivate typealias Progress = AdderFixture.Progress
    fileprivate typealias Solution = AdderFixture.Solution

    // MARK: Helpers

    /// The save whose bytes are pinned: level "ad-002" after adding 2 (aided), "ad-001" solved and kept.
    fileprivate static func base() -> Save {
        let play: AdderState = AdderState(level: "ad-002", value: 2, moves: 1, tick: 1, status: .playing)
        let kept: [Solution] = [AdderFixture.solution("ad-001", amounts: [3], moves: 1)]
        return Save(level: "ad-002", play: play, aided: true, progress: AdderFixture.firstSolved(), kept: kept,
                    settings: GuideSettings(tutorial: false, clues: .on))
    }

    /// The pinned bytes of ``base()``.
    static let baseText: String = "{\"kept\":[{\"actions\":[{\"add\":{\"amount\":3,\"tick\":1}},"
        + "{\"commit\":{\"tick\":2}}],\"level\":\"ad-001\",\"moves\":1}],\"level\":\"ad-002\","
        + "\"play\":{\"aided\":true,\"moves\":1,\"status\":\"playing\",\"tick\":1,\"value\":2},"
        + "\"progress\":{\"cards\":[],\"last\":\"ad-002\",\"schema\":1,\"solved\":[\"ad-001\"],"
        + "\"tutorialStep\":0,\"unaided\":[\"ad-001\"]},\"settings\":{\"clues\":\"on\",\"tutorial\":false}}"

    /// The canonical bytes of ``base()``'s object with each top-level change applied (a nil value removes the key).
    static func edited(_ changes: [(key: String, value: Any?)]) -> Data {
        var object: [String: Any] = base().jsonObject()
        for change in changes {
            object[change.key] = change.value
        }
        return StrictJSON.canonical(object)
    }

    /// The canonical bytes of ``base()``'s object with one play key changed (a nil value removes it).
    static func editedPlay(_ key: String, _ value: Any?) -> Data {
        var play: [String: Any] = AdderGame.playObject(base().play, aided: true)
        play[key] = value
        return edited([(key: "play", value: play)])
    }

    /// The refusal of a strict decode of `data`, or nil when it decodes.
    fileprivate static func refusal(_ data: Data) -> Refusal? {
        do {
            _ = try Save.decode(data, catalog: AdderCatalog.standard)
            return nil
        } catch {
            return error
        }
    }

    /// The UTF-8 text of `data`.
    static func text(_ data: Data) -> String {
        String(decoding: data, as: UTF8.self)
    }

    // MARK: Encoding

    @Test func constantsKeepTheirValues() {
        #expect(Save.schema == 2)
        #expect(Save.maxBytes == 65_536)
        #expect(Save.keys == ["kept", "level", "play", "progress", "settings"])
    }

    @Test func encodedBytesAreCanonical() throws {
        let data: Data = PuzzleSaveTests.base().encoded()
        #expect(PuzzleSaveTests.text(data) == PuzzleSaveTests.baseText)
        let parsed: Any = try JSONSerialization.jsonObject(with: data, options: [])
        let object: [String: Any] = try #require(parsed as? [String: Any])
        #expect(Set(object.keys) == Save.keys)
        let play: [String: Any] = try #require(object["play"] as? [String: Any])
        #expect(Set(play.keys) == AdderGame.playKeys)
        #expect(StrictJSON.boolean(play["aided"]) == true)
        #expect(!PuzzleSaveTests.text(data).contains(" "))
        #expect(!PuzzleSaveTests.text(data).contains("\n"))
    }

    @Test func jsonObjectHasExactlyTheFiveKeys() {
        let object: [String: Any] = PuzzleSaveTests.base().jsonObject()
        #expect(Set(object.keys) == Save.keys)
        #expect(StrictJSON.canonical(object) == PuzzleSaveTests.base().encoded())
    }

    @Test func roundTripDecodesTheValueAndReencodesTheSameBytes() throws {
        let save: Save = PuzzleSaveTests.base()
        let data: Data = save.encoded()
        let decoded: Save = try Save.decode(data, catalog: AdderCatalog.standard)
        #expect(decoded == save)
        #expect(decoded.encoded() == data)
        let reconciled: (save: Save, dropped: Int) = try Save.decodeReconciling(data, catalog: AdderCatalog.standard)
        #expect(reconciled.save == save)
        #expect(reconciled.dropped == 0)
    }

    @Test func keptSolutionsAreSortedByLevel() {
        let play: AdderState = AdderState(level: "ad-002", value: 0, moves: 0, tick: 0, status: .playing)
        let second: Solution = AdderFixture.solution("ad-002", amounts: [2, 3], moves: 2)
        let first: Solution = AdderFixture.solution("ad-001", amounts: [3], moves: 1)
        let save: Save = Save(level: "ad-002", play: play, aided: false, progress: AdderFixture.twoSolved(),
                              kept: [second, first], settings: GuideSettings.standard)
        #expect(save.kept == [first, second])
    }

    // MARK: Strict decode order

    @Test func sizeIsCheckedOnTheRawBytesFirst() {
        let tooLarge: Data = Data(repeating: 0x20, count: 65_537)
        #expect(PuzzleSaveTests.refusal(tooLarge) == .tooLarge)
        let atLimit: Data = Data(repeating: 0x20, count: 65_536)
        #expect(PuzzleSaveTests.refusal(atLimit) == .damaged)
        #expect(Refusal.tooLarge.code == "tt-g08.save.tooLarge")
    }

    @Test func aNonObjectOrWrongKeysAreDamaged() {
        #expect(PuzzleSaveTests.refusal(Data("[1,2]".utf8)) == .damaged)
        #expect(PuzzleSaveTests.refusal(Data("not json".utf8)) == .damaged)
        let extra: Data = PuzzleSaveTests.edited([(key: "clock", value: 1)])
        #expect(PuzzleSaveTests.refusal(extra) == .damaged)
        let missing: Data = PuzzleSaveTests.edited([(key: "kept", value: nil)])
        #expect(PuzzleSaveTests.refusal(missing) == .damaged)
    }

    @Test func aLevelThatIsNotAStringIsDamaged() {
        let data: Data = PuzzleSaveTests.edited([(key: "level", value: 7)])
        #expect(PuzzleSaveTests.refusal(data) == .damaged)
    }

    @Test func anUnknownLevelIsRefusedBeforeTheProgress() {
        let unknown: Data = PuzzleSaveTests.edited([(key: "level", value: "ad-004")])
        #expect(PuzzleSaveTests.refusal(unknown) == .unknownLevel("ad-004"))
        let both: Data = PuzzleSaveTests.edited([(key: "level", value: "ad-009"), (key: "progress", value: "x")])
        #expect(PuzzleSaveTests.refusal(both) == .unknownLevel("ad-009"))
        #expect(Refusal.unknownLevel("ad-009").code == "tt-g08.save.unknownLevel")
    }

    @Test func aDamagedProgressIsRefused() {
        let text: Data = PuzzleSaveTests.edited([(key: "progress", value: "x")])
        #expect(PuzzleSaveTests.refusal(text) == .damaged)
        let empty: Data = PuzzleSaveTests.edited([(key: "progress", value: [String: Any]())])
        #expect(PuzzleSaveTests.refusal(empty) == .damaged)
    }

    @Test func aLockedLevelIsRefusedBeforeThePlay() {
        let fresh: [String: Any] = PuzzleSaveParts.progressObject(Progress.fresh)
        let locked: Data = PuzzleSaveTests.edited([(key: "progress", value: fresh)])
        #expect(PuzzleSaveTests.refusal(locked) == .lockedLevel("ad-002"))
        let both: Data = PuzzleSaveTests.edited([(key: "progress", value: fresh), (key: "play", value: "x")])
        #expect(PuzzleSaveTests.refusal(both) == .lockedLevel("ad-002"))
    }

    @Test func playKeysAndANonBooleanAidedAreDamaged() {
        #expect(PuzzleSaveTests.refusal(PuzzleSaveTests.editedPlay("aided", nil)) == .damaged)
        #expect(PuzzleSaveTests.refusal(PuzzleSaveTests.editedPlay("clock", 3)) == .damaged)
        #expect(PuzzleSaveTests.refusal(PuzzleSaveTests.editedPlay("aided", 1)) == .damaged)
        #expect(PuzzleSaveTests.refusal(PuzzleSaveTests.editedPlay("aided", "true")) == .damaged)
        let notObject: Data = PuzzleSaveTests.edited([(key: "play", value: [1, 2])])
        #expect(PuzzleSaveTests.refusal(notObject) == .damaged)
    }

    @Test func theGamesOwnPlayRefusalsPassThrough() {
        #expect(PuzzleSaveTests.refusal(PuzzleSaveTests.editedPlay("value", "2")) == .damaged)
        #expect(PuzzleSaveTests.refusal(PuzzleSaveTests.editedPlay("moves", 9)) == .invalidPlay)
        #expect(PuzzleSaveTests.refusal(PuzzleSaveTests.editedPlay("status", "flying")) == .invalidPlay)
        #expect(PuzzleSaveTests.refusal(PuzzleSaveTests.editedPlay("status", "solved")) == .statusMismatch)
    }

    @Test func damagedKeptEntriesAreRefusedBeforeTheSettings() {
        let badSettings: [String: Any] = ["clues": "maybe", "tutorial": true]
        let kept: Data = PuzzleSaveTests.edited([(key: "kept", value: "x")])
        #expect(PuzzleSaveTests.refusal(kept) == .damaged)
        let both: Data = PuzzleSaveTests.edited([(key: "kept", value: "x"), (key: "settings", value: badSettings)])
        #expect(PuzzleSaveTests.refusal(both) == .damaged)
    }

    @Test func settingsAreRefusedAsBadSettingsOrDamaged() {
        let badValue: [String: Any] = ["clues": "maybe", "tutorial": true]
        let value: Data = PuzzleSaveTests.edited([(key: "settings", value: badValue)])
        #expect(PuzzleSaveTests.refusal(value) == .badSettings)
        let badShape: [String: Any] = ["clues": "on"]
        let shape: Data = PuzzleSaveTests.edited([(key: "settings", value: badShape)])
        #expect(PuzzleSaveTests.refusal(shape) == .damaged)
    }

    @Test func badSettingsAreRefusedBeforeABadSolution() {
        let badValue: [String: Any] = ["clues": "maybe", "tutorial": true]
        let bad: Solution = AdderFixture.solution("ad-001", amounts: [2], moves: 1)
        let kept: [Any] = PuzzleSaveParts.keptList([bad])
        let data: Data = PuzzleSaveTests.edited([(key: "kept", value: kept), (key: "settings", value: badValue)])
        #expect(PuzzleSaveTests.refusal(data) == .badSettings)
    }

    @Test func strictDecodeRefusesABadSolution() {
        let noReplay: Solution = AdderFixture.solution("ad-001", amounts: [2], moves: 1)
        let replay: Data = PuzzleSaveTests.edited([(key: "kept", value: PuzzleSaveParts.keptList([noReplay]))])
        #expect(PuzzleSaveTests.refusal(replay) == .badSolution("ad-001"))
        let unsolved: Solution = AdderFixture.solution("ad-002", amounts: [2, 3], moves: 2)
        let notSolved: Data = PuzzleSaveTests.edited([(key: "kept", value: PuzzleSaveParts.keptList([unsolved]))])
        #expect(PuzzleSaveTests.refusal(notSolved) == .badSolution("ad-002"))
        #expect(Refusal.badSolution("ad-002").code == "tt-g08.save.badSolution")
    }

    // MARK: Reconciling decode

    @Test func reconcilingDropsAndCountsABadKeptSolution() throws {
        let good: Solution = AdderFixture.solution("ad-001", amounts: [3], moves: 1)
        let bad: Solution = AdderFixture.solution("ad-002", amounts: [1], moves: 1)
        let progress: [String: Any] = PuzzleSaveParts.progressObject(AdderFixture.twoSolved())
        let data: Data = PuzzleSaveTests.edited([(key: "progress", value: progress),
                                                 (key: "kept", value: PuzzleSaveParts.keptList([good, bad]))])
        #expect(PuzzleSaveTests.refusal(data) == .badSolution("ad-002"))
        let decoded: (save: Save, dropped: Int) = try Save.decodeReconciling(data, catalog: AdderCatalog.standard)
        #expect(decoded.dropped == 1)
        #expect(decoded.save.kept == [good])
        #expect(decoded.save.progress == AdderFixture.twoSolved())
        #expect(decoded.save.level == "ad-002")
    }

    @Test func reconcilingStillRefusesEverythingButABadSolution() {
        let fresh: [String: Any] = PuzzleSaveParts.progressObject(Progress.fresh)
        let locked: Data = PuzzleSaveTests.edited([(key: "progress", value: fresh)])
        var refusal: Refusal? = nil
        do {
            let decoded: (save: Save, dropped: Int) = try Save.decodeReconciling(locked,
                                                                                catalog: AdderCatalog.standard)
            _ = decoded
        } catch {
            refusal = error
        }
        #expect(refusal == .lockedLevel("ad-002"))
    }

    // MARK: Migration 1 → 2

    @Test func migrationOpensTheLastLevelAtItsStart() throws {
        let progress: Progress = AdderFixture.firstSolved()
        let object: [String: Any] = try Save.migrateOneToTwo(PuzzleSaveParts.progressObject(progress))
        #expect(Set(object.keys) == Save.keys)
        let save: Save = try Save.decode(StrictJSON.canonical(object), catalog: AdderCatalog.standard)
        #expect(save.level == "ad-002")
        #expect(save.play == AdderState(level: "ad-002", value: 0, moves: 0, tick: 0, status: .playing))
        #expect(save.aided == false)
        #expect(save.progress == progress)
        #expect(save.kept.isEmpty)
        #expect(save.settings == GuideSettings.standard)
    }

    @Test func migrationOpensLevelOneWithoutALastLevel() throws {
        let progress: Progress = Progress.fresh.recordSolve("ad-001", unaided: false)
        #expect(progress.last == nil)
        let object: [String: Any] = try Save.migrateOneToTwo(PuzzleSaveParts.progressObject(progress))
        let save: Save = try Save.decode(StrictJSON.canonical(object), catalog: AdderCatalog.standard)
        #expect(save.level == "ad-001")
        #expect(save.play == AdderState(level: "ad-001", value: 0, moves: 0, tick: 0, status: .playing))
        #expect(save.aided == false)
        #expect(save.progress == progress)
        #expect(save.kept.isEmpty)
        #expect(save.settings == GuideSettings.standard)
    }

    @Test func theMigrationChainIsSchemaTwoWithTheOneStep() throws {
        let chain: MigrationChain = Save.migrations
        #expect(chain.currentVersion == Save.schema)
        let progress: Progress = AdderFixture.firstSolved()
        let migrated: [String: Any] = try chain.migrate(PuzzleSaveParts.progressObject(progress), from: 1)
        let direct: [String: Any] = try Save.migrateOneToTwo(PuzzleSaveParts.progressObject(progress))
        #expect(StrictJSON.canonical(migrated) == StrictJSON.canonical(direct))
        var refusal: MigrationError? = nil
        do {
            _ = try chain.migrate(direct, from: 3)
        } catch {
            refusal = error as? MigrationError
        }
        #expect(refusal == .newerVersion(3))
    }

    @Test func migrationRefusesADamagedProgress() {
        let empty: [String: Any] = [:]
        #expect(throws: (any Error).self) {
            _ = try Save.migrateOneToTwo(empty)
        }
        let notJSON: [String: Any] = ["schema": Data()]
        #expect(throws: (any Error).self) {
            _ = try Save.migrateOneToTwo(notJSON)
        }
    }
}
