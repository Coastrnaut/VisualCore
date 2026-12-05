// TallyPuzzle — feature R03-G05-09 (agent H) (research D9 M3, M6): a tiny test-only level puzzle for the host tests
// of `PuzzleSaveAlteration`, `CoreDriver.witnessRun` and `PuzzleSessionScript` (the adder game of
// VisualCoreExperienceTests' `PuzzleSaveTests`, declared again here because test targets cannot share sources).
// Levels "tl-001" … "tl-003" with a target sum and a move budget, code prefix "tt-h09"; a play action is refused
// `staleTick` unless its tick is above the play's last tick. `TallyCore` is the game as a `PuzzleExperienceCore`
// with one game control `tally.add [1…9]`. Nothing here is a shipped game's. No clock, no random source.
import Foundation
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreTestSupport

/// The test prefix.
enum TallyCodes: PuzzleCodePrefix {
    static var codePrefix: String { "tt-h09" }
}

/// The test progression: "tl-001" … "tl-003", one band of 3; level n opens when level n − 1 is solved.
enum TallyRules: LevelProgressRules {
    static var idPrefix: String { "tl-" }
    static var levelCount: Int { 3 }
    static var perBand: Int { 3 }
    static var bandOpening: Int { 2 }
    static var finishedStep: Int { 2 }
    static var cardIDs: [String] { [] }
    static var reasonCode: String { "test.tally-progress" }
    static var completeHeader: String { "Every tally level done" }
}

/// A test action: add an amount (1 … 9), undo, redo, restart and commit, each at a tick.
enum TallyAction: TraceableAction {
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

    func renumbered(tick: Int) -> TallyAction {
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
struct TallyLevel: Sendable, Equatable {
    let id: String
    let target: Int
    let budget: Int
}

/// The test catalog: "tl-001" (3 in 3), "tl-002" (5 in 3), "tl-003" (4 in 2).
struct TallyCatalog: Sendable, Equatable {
    let levels: [TallyLevel]

    static let standard: TallyCatalog = TallyCatalog(levels: [
        TallyLevel(id: "tl-001", target: 3, budget: 3),
        TallyLevel(id: "tl-002", target: 5, budget: 3),
        TallyLevel(id: "tl-003", target: 4, budget: 2),
    ])
}

/// The status of a test play.
enum TallyStatus: String, Sendable, Equatable {
    case playing
    case solved
    case failed
}

/// The saved part of a test play.
struct TallyState: Sendable, Equatable {
    var level: String
    var value: Int
    var moves: Int
    var tick: Int
    var status: TallyStatus
}

/// A test play: its level and its current state. No history: undo and redo are refused.
struct TallyPlay: Sendable, Equatable {
    let level: TallyLevel
    var state: TallyState
}

/// The test game.
enum TallyGame: PuzzleSessionGame {
    typealias Codes = TallyCodes
    typealias Rules = TallyRules
    typealias Action = TallyAction
    typealias Level = TallyLevel
    typealias Catalog = TallyCatalog
    typealias Play = TallyPlay
    typealias State = TallyState

    static var playKeys: Set<String> { ["aided", "moves", "status", "tick", "value"] }

    static func loadCatalog() throws -> TallyCatalog {
        TallyCatalog.standard
    }

    static func level(_ id: String, in catalog: TallyCatalog) -> TallyLevel? {
        for level in catalog.levels where level.id == id {
            return level
        }
        return nil
    }

    static func playObject(_ state: TallyState, aided: Bool) -> [String: Any] {
        ["aided": aided, "moves": state.moves, "status": state.status.rawValue, "tick": state.tick,
         "value": state.value]
    }

    static func state(from object: [String: Any], level: TallyLevel)
        throws(PuzzleSaveRefusal<TallyCodes>) -> TallyState {
        guard let value = StrictJSON.integer(object["value"]), let moves = StrictJSON.integer(object["moves"]),
              let tick = StrictJSON.integer(object["tick"]), let text = object["status"] as? String else {
            throw .damaged
        }
        guard value >= 0, value <= 99, moves >= 0, moves <= level.budget, tick >= 0,
              let status = TallyStatus(rawValue: text) else {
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
        return TallyState(level: level.id, value: value, moves: moves, tick: tick, status: status)
    }

    static func freshPlay(_ level: TallyLevel) -> TallyPlay {
        TallyPlay(level: level, state: TallyState(level: level.id, value: 0, moves: 0, tick: 0, status: .playing))
    }

    static func restoredPlay(_ level: TallyLevel, _ state: TallyState) -> TallyPlay? {
        guard state.level == level.id, state.moves <= level.budget else { return nil }
        return TallyPlay(level: level, state: state)
    }

    static func state(of play: TallyPlay) -> TallyState {
        play.state
    }

    static func level(of play: TallyPlay) -> TallyLevel {
        play.level
    }

    static func verifies(_ solution: KeptSolution<TallyAction>, level: TallyLevel) -> Bool {
        guard solution.level == level.id, let last = solution.actions.last, last.traceKind == .commit else {
            return false
        }
        var play: TallyPlay = freshPlay(level)
        for action in solution.actions {
            let result: PuzzleMoveResult = perform(action, on: &play)
            if case .rejected = result { return false }
        }
        return play.state.status == .solved && play.state.moves == solution.moves
    }

    static func reconcile(_ kept: [KeptSolution<TallyAction>], catalog: TallyCatalog)
        -> (kept: [KeptSolution<TallyAction>], dropped: Int) {
        KeptSolutions.reconcile(kept, verifies: { (solution: KeptSolution<TallyAction>) -> Bool in
            guard let level = TallyGame.level(solution.level, in: catalog) else { return false }
            return TallyGame.verifies(solution, level: level)
        })
    }

    static func perform(_ action: TallyAction, on play: inout TallyPlay) -> PuzzleMoveResult {
        guard action.tick > play.state.tick else { return .rejected("staleTick") }
        guard play.state.status == .playing else { return .rejected("finished") }
        var next: TallyState = play.state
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

    static func end(of state: TallyState) -> PuzzleEnd? {
        switch state.status {
        case .playing: nil
        case .solved: .solved
        case .failed: .failed
        }
    }

    static func movesSpent(_ state: TallyState) -> Int {
        state.moves
    }

    static func fingerprint(_ state: TallyState) -> String {
        "\(state.level)|\(state.value)|\(state.moves)|\(state.tick)|\(state.status.rawValue)"
    }
}

/// The tally game as a `PuzzleExperienceCore`: one game control `tally.add [1…9]`, then the shared tail.
struct TallyCore: PuzzleExperienceCore {
    typealias Game = TallyGame

    var session: PuzzleSession<TallyGame>
    /// The quality tier, always 0 (one tier).
    private(set) var qualityTier: Int = 0

    init(session: PuzzleSession<TallyGame>) {
        self.session = session
    }

    static var digestDomain: String { "tt-h09.tally.v2" }
    static var gameControls: [ExperienceControl] { [ExperienceControl(id: "tally.add", ranges: [1...9])] }
    static var displayName: String { "Tally" }
    static var firstLevelID: String { "tl-001" }

    static func playAction(_ control: String, _ values: [Int], tick: Int) -> TallyAction? {
        switch control {
        case "tally.add": .add(amount: values[0], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }
}

/// Shared steps of the tally tests.
enum TallyFixture {
    /// The experience id used as the digest builder's domain.
    static let experienceID: String = "tt-h09.tally"

    /// A prepared core with "tl-001" solved by adding 1 then 2 (kept: add, add, commit) and, when `second` is true,
    /// "tl-002" opened and solved by adding 5 (kept: add, commit); every action must be accepted.
    static func solved(second: Bool) async throws -> CoreDriver<TallyCore> {
        var driver: CoreDriver<TallyCore> = CoreDriver<TallyCore>(core: try await TallyCore.prepare(seed: 0))
        try driver.must("tally.add", [1])
        try driver.must("tally.add", [2])
        try driver.must("play.commit")
        if second {
            try driver.must("level.open", [2])
            try driver.must("tally.add", [5])
            try driver.must("play.commit")
        }
        return driver
    }
}
