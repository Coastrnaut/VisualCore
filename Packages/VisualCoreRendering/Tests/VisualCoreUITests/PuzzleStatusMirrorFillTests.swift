// PuzzleStatusMirrorFillTests — feature R03-G05-10 (T-R03G0510-005, research R2 P6 UI part): the shared
// `PuzzleStatusMirror.fill(core:levelCount:budget:sentence:message:)` writes exactly what the twelve-line status block
// of Ripple Clockwork, Prism Symphony and Harmonic Archipelago wrote. Each case drives a tiny test puzzle core
// (`FillCore`, levels "mf-001" … "mf-003") to a state (opening, moved, blocked, solved, failed, settings changed,
// hinted, watching), fills one mirror with the games' block copied verbatim (`legacyFill`, game types replaced by
// the fixture's) and one with `fill`, and compares every field; the words are also checked literally. Prism's
// `Self.statusText` forwards to `PuzzleCoreParts.statusText`, so one verbatim copy stands for all three games.
// Nothing here is a shipped game's. No clock, no random source.
import VisualCoreExperience
import VisualCoreSimulation
import XCTest
@testable import VisualCoreUI

@MainActor
final class PuzzleStatusMirrorFillTests: XCTestCase {
    /// The fixture's level count (the games pass their `levelCount`, 100).
    private static let levelCount: Int = 3

    // MARK: Equivalence with the games' block

    func testOpeningMatchesTheGamesBlock() async throws {
        let driver: FillDriver = try await FillDriver.opening()
        let rows: FillRows = assertSame(driver.core, sentence: nil, message: nil)
        XCTAssertEqual(rows, FillRows(levelNumber: 1, levelText: "Level 1 of 3", movesText: "Moves 0 of 3",
                                      solved: false, statusText: "Playing", message: nil, watchText: nil,
                                      hasKept: false, tutorialOn: true, hintLevel: 0, clues: 0))
    }

    func testMovedStateWithSentenceAndMessage() async throws {
        var driver: FillDriver = try await FillDriver.opening()
        try driver.must("fill.add", [1])
        let rows: FillRows = assertSame(driver.core, sentence: "Two more to go.", message: "Turned.")
        XCTAssertEqual(rows.movesText, "Moves 1 of 3")
        XCTAssertEqual(rows.statusText, "Two more to go.")
        XCTAssertEqual(rows.message, "Turned.")
        XCTAssertFalse(rows.solved)
        _ = assertSame(driver.core, sentence: "", message: nil)
    }

    func testBlockedStateIsNotSolved() async throws {
        var driver: FillDriver = try await FillDriver.opening()
        try driver.must("fill.add", [9])
        let rows: FillRows = assertSame(driver.core, sentence: "Too far.", message: nil)
        XCTAssertFalse(rows.solved)
        XCTAssertEqual(rows.statusText, "Too far.")
    }

    func testSolvedStateEverySentenceForm() async throws {
        let driver: FillDriver = try await FillDriver.solvedFirst()
        XCTAssertEqual(assertSame(driver.core, sentence: "All in tune.", message: nil).statusText,
                       "Solved. All in tune.")
        XCTAssertEqual(assertSame(driver.core, sentence: nil, message: nil).statusText, "Solved")
        XCTAssertEqual(assertSame(driver.core, sentence: "", message: nil).statusText, "Solved")
        let rows: FillRows = assertSame(driver.core, sentence: nil, message: "Level solved.")
        XCTAssertTrue(rows.solved)
        XCTAssertTrue(rows.hasKept)
        XCTAssertEqual(rows.movesText, "Moves 2 of 3")
    }

    func testFailedStateIsNotSolved() async throws {
        var driver: FillDriver = try await FillDriver.solvedFirst()
        try driver.must("level.open", [2])
        try driver.must("fill.add", [5])
        try driver.must("play.commit")
        try driver.must("level.open", [3])
        try driver.must("fill.add", [1])
        try driver.must("fill.add", [1])
        try driver.must("play.commit")
        let rows: FillRows = assertSame(driver.core, sentence: "Out of moves.", message: nil)
        XCTAssertEqual(rows.levelNumber, 3)
        XCTAssertEqual(rows.levelText, "Level 3 of 3")
        XCTAssertEqual(rows.movesText, "Moves 2 of 2")
        XCTAssertFalse(rows.solved)
        XCTAssertFalse(rows.hasKept)
    }

    func testSettingsAndHintLevel() async throws {
        var driver: FillDriver = try await FillDriver.opening()
        try driver.must("settings.tutorial", [0])
        try driver.must("settings.clues", [1])
        try driver.must("hint.next")
        var rows: FillRows = assertSame(driver.core, sentence: nil, message: nil)
        XCTAssertFalse(rows.tutorialOn)
        XCTAssertEqual(rows.clues, 1)
        XCTAssertEqual(rows.hintLevel, 1)
        try driver.must("settings.clues", [2])
        try driver.must("hint.next")
        rows = assertSame(driver.core, sentence: nil, message: nil)
        XCTAssertEqual(rows.clues, 2)
        XCTAssertEqual(rows.hintLevel, 2)
    }

    func testWatchingDescribesTheWatchedCopy() async throws {
        var driver: FillDriver = try await FillDriver.solvedFirst()
        try driver.must("level.open", [2])
        try driver.must("watch.start", [1])
        try driver.must("watch.step")
        let rows: FillRows = assertSame(driver.core, sentence: nil, message: nil)
        XCTAssertEqual(rows.levelNumber, 2, "the open level, not the watched one")
        XCTAssertNotNil(rows.watchText)
        XCTAssertEqual(rows.watchText, driver.core.watchText)
        XCTAssertEqual(rows.movesText, "Moves 1 of 3", "the watched copy's moves and budget")
        XCTAssertFalse(rows.hasKept, "level 2 has no kept solution yet")
    }

    func testFillLeavesTheSummaryAlone() async throws {
        let driver: FillDriver = try await FillDriver.opening()
        let mirror: PuzzleStatusMirror = PuzzleStatusMirror()
        mirror.summary = "kept"
        mirror.fill(core: driver.core, levelCount: Self.levelCount, budget: driver.core.shown.level.budget,
                    sentence: nil, message: nil)
        XCTAssertEqual(mirror.summary, "kept")
    }

    // MARK: Helpers

    /// Fills one mirror with the games' block and one with `fill` (both from a mirror already holding other values,
    /// so a field `fill` forgot to write shows) and asserts every field is equal; returns the rows.
    @discardableResult
    private func assertSame(_ core: FillCore, sentence: String?, message: String?,
                            file: StaticString = #filePath, line: UInt = #line) -> FillRows {
        let legacy: PuzzleStatusMirror = Self.stale()
        Self.legacyFill(legacy, core: core, sentence: sentence, message: message)
        let shared: PuzzleStatusMirror = Self.stale()
        shared.fill(core: core, levelCount: Self.levelCount, budget: core.shown.level.budget, sentence: sentence,
                    message: message)
        let expected: FillRows = FillRows(legacy)
        XCTAssertEqual(FillRows(shared), expected, file: file, line: line)
        return expected
    }

    /// A mirror whose every shared field differs from anything the fixture produces.
    private static func stale() -> PuzzleStatusMirror {
        let mirror: PuzzleStatusMirror = PuzzleStatusMirror()
        mirror.levelNumber = 99
        mirror.levelText = "stale"
        mirror.movesText = "stale"
        mirror.solved = true
        mirror.statusText = "stale"
        mirror.message = "stale"
        mirror.watchText = "stale"
        mirror.hasKept = true
        mirror.tutorialOn = false
        mirror.hintLevel = 3
        mirror.clues = 2
        return mirror
    }

    /// The block of Ripple Clockwork's, Prism Symphony's and Harmonic Archipelago's `describe`, copied verbatim with
    /// the game's progress, `isSolved` and level count replaced by the fixture's.
    private static func legacyFill(_ status: PuzzleStatusMirror, core: FillCore, sentence: String?,
                                   message: String?) {
        let shown = core.shown
        let number: Int = FillProgress.number(of: core.levelID) ?? 0
        let solved: Bool = Self.isSolved(shown.state.status)
        status.levelNumber = number
        status.levelText = "Level \(number) of \(Self.levelCount)"
        status.movesText = "Moves \(shown.state.movesSpent) of \(shown.level.budget)"
        status.solved = solved
        status.statusText = PuzzleCoreParts.statusText(sentence: sentence, solved: solved)
        status.message = message
        status.watchText = core.watchText
        status.hasKept = core.keptSolution(level: core.levelID) != nil
        status.tutorialOn = core.settings.tutorial
        status.hintLevel = core.hintLevel
        status.clues = PuzzleCoreParts.cluesIndex(core.settings.clues)
    }

    /// The games' `isSolved`: true only for the solved status.
    private static func isSolved(_ status: FillStatus) -> Bool {
        if case .solved = status { return true }
        return false
    }
}

/// The shared fields of a mirror, for comparison.
private struct FillRows: Equatable {
    var levelNumber: Int
    var levelText: String
    var movesText: String
    var solved: Bool
    var statusText: String
    var message: String?
    var watchText: String?
    var hasKept: Bool
    var tutorialOn: Bool
    var hintLevel: Int
    var clues: Int

    init(levelNumber: Int, levelText: String, movesText: String, solved: Bool, statusText: String, message: String?,
         watchText: String?, hasKept: Bool, tutorialOn: Bool, hintLevel: Int, clues: Int) {
        self.levelNumber = levelNumber
        self.levelText = levelText
        self.movesText = movesText
        self.solved = solved
        self.statusText = statusText
        self.message = message
        self.watchText = watchText
        self.hasKept = hasKept
        self.tutorialOn = tutorialOn
        self.hintLevel = hintLevel
        self.clues = clues
    }

    @MainActor
    init(_ mirror: PuzzleStatusMirror) {
        self.init(levelNumber: mirror.levelNumber, levelText: mirror.levelText, movesText: mirror.movesText,
                  solved: mirror.solved, statusText: mirror.statusText, message: mirror.message,
                  watchText: mirror.watchText, hasKept: mirror.hasKept, tutorialOn: mirror.tutorialOn,
                  hintLevel: mirror.hintLevel, clues: mirror.clues)
    }
}

// MARK: Fixture puzzle

/// The fixture's code prefix.
private enum FillCodes: PuzzleCodePrefix {
    static var codePrefix: String { "tt-d10" }
}

/// "mf-001" … "mf-003", one band of 3; level n opens when level n − 1 is solved.
private enum FillRules: LevelProgressRules {
    static var idPrefix: String { "mf-" }
    static var levelCount: Int { 3 }
    static var perBand: Int { 3 }
    static var bandOpening: Int { 2 }
    static var finishedStep: Int { 2 }
    static var cardIDs: [String] { [] }
    static var reasonCode: String { "test.fill-progress" }
    static var completeHeader: String { "Every fill level done" }
}

/// The fixture's progress, as each game names its own (`ClockProgress`, `PrismProgress`, `ArchipelagoProgress`).
private typealias FillProgress = LevelProgress<FillRules>

/// Add an amount (1 … 9), undo, redo, restart or commit, each at a tick.
private enum FillAction: TraceableAction {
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

    var tick: Int {
        switch self {
        case .add(_, let tick), .undo(let tick), .redo(let tick), .restart(let tick), .commit(let tick): tick
        }
    }

    func renumbered(tick: Int) -> FillAction {
        switch self {
        case .add(let amount, _): .add(amount: amount, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
}

/// Reach `target` by adding, within `budget` moves.
private struct FillLevel: Sendable, Equatable {
    let id: String
    let target: Int
    let budget: Int
}

/// "mf-001" (3 in 3), "mf-002" (5 in 3), "mf-003" (4 in 2).
private struct FillCatalog: Sendable, Equatable {
    let levels: [FillLevel]
}

/// The status of a fixture play, with the games' four cases.
private enum FillStatus: String, Sendable, Equatable {
    case playing
    case blocked
    case solved
    case failed
}

/// The saved part of a fixture play.
private struct FillState: Sendable, Equatable {
    var level: String
    var value: Int
    var movesSpent: Int
    var tick: Int
    var status: FillStatus
}

/// A fixture play: its level and its state. No history.
private struct FillPlay: Sendable, Equatable {
    let level: FillLevel
    var state: FillState
}

/// The fixture game. A value above the target blocks the play until a restart.
private enum FillGame: PuzzleSessionGame {
    typealias Codes = FillCodes
    typealias Rules = FillRules
    typealias Action = FillAction
    typealias Level = FillLevel
    typealias Catalog = FillCatalog
    typealias Play = FillPlay
    typealias State = FillState

    static var playKeys: Set<String> { ["aided", "moves", "status", "tick", "value"] }

    static func loadCatalog() throws -> FillCatalog {
        FillCatalog(levels: [FillLevel(id: "mf-001", target: 3, budget: 3),
                             FillLevel(id: "mf-002", target: 5, budget: 3),
                             FillLevel(id: "mf-003", target: 4, budget: 2)])
    }

    static func level(_ id: String, in catalog: FillCatalog) -> FillLevel? {
        catalog.levels.first { (level: FillLevel) -> Bool in level.id == id }
    }

    static func playObject(_ state: FillState, aided: Bool) -> [String: Any] {
        ["aided": aided, "moves": state.movesSpent, "status": state.status.rawValue, "tick": state.tick,
         "value": state.value]
    }

    /// Restoring is not exercised here: every stored play is refused.
    static func state(from object: [String: Any], level: FillLevel)
        throws(PuzzleSaveRefusal<FillCodes>) -> FillState {
        throw .damaged
    }

    static func freshPlay(_ level: FillLevel) -> FillPlay {
        FillPlay(level: level, state: FillState(level: level.id, value: 0, movesSpent: 0, tick: 0, status: .playing))
    }

    static func restoredPlay(_ level: FillLevel, _ state: FillState) -> FillPlay? {
        state.level == level.id ? FillPlay(level: level, state: state) : nil
    }

    static func state(of play: FillPlay) -> FillState {
        play.state
    }

    static func level(of play: FillPlay) -> FillLevel {
        play.level
    }

    static func verifies(_ solution: KeptSolution<FillAction>, level: FillLevel) -> Bool {
        guard solution.level == level.id else { return false }
        var play: FillPlay = freshPlay(level)
        for action in solution.actions {
            if case .rejected = perform(action, on: &play) { return false }
        }
        return play.state.status == .solved && play.state.movesSpent == solution.moves
    }

    static func reconcile(_ kept: [KeptSolution<FillAction>], catalog: FillCatalog)
        -> (kept: [KeptSolution<FillAction>], dropped: Int) {
        KeptSolutions.reconcile(kept, verifies: { (solution: KeptSolution<FillAction>) -> Bool in
            guard let level = FillGame.level(solution.level, in: catalog) else { return false }
            return FillGame.verifies(solution, level: level)
        })
    }

    static func perform(_ action: FillAction, on play: inout FillPlay) -> PuzzleMoveResult {
        guard action.tick > play.state.tick else { return .rejected("staleTick") }
        var next: FillState = play.state
        next.tick = action.tick
        switch action {
        case .add(let amount, _):
            guard next.status == .playing else { return .rejected("finished") }
            guard next.movesSpent < play.level.budget else { return .rejected("noMoves") }
            next.value += amount
            next.movesSpent += 1
            if next.value > play.level.target { next.status = .blocked }
        case .restart:
            next = FillState(level: next.level, value: 0, movesSpent: 0, tick: next.tick, status: .playing)
        case .undo, .redo:
            return .rejected("noHistory")
        case .commit:
            guard next.status == .playing else { return .rejected("finished") }
            if next.value == play.level.target {
                next.status = .solved
            } else if next.movesSpent >= play.level.budget {
                next.status = .failed
            }
            play.state = next
            return .committed(solved: next.status == .solved)
        }
        play.state = next
        return .moved
    }

    static func end(of state: FillState) -> PuzzleEnd? {
        switch state.status {
        case .solved: .solved
        case .failed: .failed
        case .playing, .blocked: nil
        }
    }

    static func movesSpent(_ state: FillState) -> Int {
        state.movesSpent
    }

    static func fingerprint(_ state: FillState) -> String {
        "\(state.level)|\(state.value)|\(state.movesSpent)|\(state.tick)|\(state.status.rawValue)"
    }
}

/// The fixture game as a `PuzzleExperienceCore`: one game control `fill.add [1…9]`, then the shared tail.
private struct FillCore: PuzzleExperienceCore {
    typealias Game = FillGame

    var session: PuzzleSession<FillGame>

    init(session: PuzzleSession<FillGame>) {
        self.session = session
    }

    static var digestDomain: String { "tt-d10.fill.v2" }
    static var gameControls: [ExperienceControl] { [ExperienceControl(id: "fill.add", wholeRanges: [1...9])] }
    static var displayName: String { "Fill" }
    static var firstLevelID: String { "mf-001" }

    static func playAction(_ control: String, _ values: [Int], tick: Int) -> FillAction? {
        switch control {
        case "fill.add": .add(amount: values[0], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }
}

/// Drives a fixture core with rising steps; every action must be accepted.
private struct FillDriver {
    var core: FillCore
    var step: Int = 0

    static func opening() async throws -> FillDriver {
        FillDriver(core: try await FillCore.prepare(seed: 0))
    }

    /// "mf-001" solved by adding 1 then 2 and committing (kept: add, add, commit).
    static func solvedFirst() async throws -> FillDriver {
        var driver: FillDriver = try await opening()
        try driver.must("fill.add", [1])
        try driver.must("fill.add", [2])
        try driver.must("play.commit")
        return driver
    }

    mutating func must(_ control: String, _ values: [Double] = []) throws {
        step += 1
        let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: step))
        guard result.isAccepted else {
            throw FillDriverRefusal(text: "\(control) \(values): \(result.code)")
        }
    }
}

/// A refused fixture action.
private struct FillDriverRefusal: Error {
    let text: String
}
