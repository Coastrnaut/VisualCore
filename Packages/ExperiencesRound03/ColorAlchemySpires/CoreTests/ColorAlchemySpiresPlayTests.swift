// ColorAlchemySpiresPlayTests — feature R03-G05-01 T-R03G0501-011 (agent C) (FR-R03G0501-008, 009, 011; User
// Stories 2, 3 and 4; SC-R03G0501-003, 005; spec §Invalid action, edge cases "Stale actions" and "Ended level";
// analysis amendment A1; contracts/color-alchemy-spires-core.md). The play of a Color Alchemy Spires level: a fixed
// script of 63 actions gives exactly the expected states and rejections (all 12 rejection reasons, each with its cue
// of spec §Invalid action, and every rejection leaves the state and its fingerprint unchanged; cells −1 and the cell
// count are `unknownControl`); the validation order (ended, stale, control, cell, kind, tray, stack, budget); US2
// AS1–AS4 and US3 AS1–AS2 exactly as written; a commit gives solved, blocked(.wrongHue), blocked(.conflict),
// failed(.noMovesLeft) and, on a certifiedImpossible level, failed(.impossible); place and lift cost 1 move, the
// others none; undo, redo and restart restore exact fingerprints (12 cases: undo from failed and from solved, an
// undone restart, redo cleared by a new place); the fingerprint ignores the last tick only. The SHA-256 of the
// script's state fingerprints, each followed by LF, is pinned (FR-R03G0501-011 replay).
//
// Pinning rule (tasks.md T-R03G0501-011): a pinned value "RECORD" prints the computed value and records an issue;
// the lead pins the value after two host runs agree.
//
// The script level (`SpirePlayFixture.scriptLevel`), built from the contract only: 2 rows × 3 columns, 3 heights.
//   row 0: c0 plinth, c1 plinth, c2 rock
//   row 1: c3 fixed [kind 2], c4 plinth, c5 plinth
// Tray: kind 0 δ 1 × 2, kind 1 δ 4 × 3, kind 2 δ 11 × 1 (the fixed disc does not draw on it). Budget 14.
// Beams: 0 row 0 at height 0, 0 → 5; 1 row 1 at height 0, 1 → 0; 2 column 1 at height 1, 2 → 6.
// - Start (all plinths empty): arrivals 0, 1 + 11 = 0, 2 → beam 0 wrong (`wrongHue(beam: 0)`).
// - Witness c0 [1], c1 [0, 1]: beam 0 0 + 4 + 1 = 5, beam 1 0, beam 2 2 + 4 = 6; height 0 pairs (0, 1) 4 ≠ 1 and
//   (0, 3) 4 ≠ 11; nothing else at height 1 → solved.
// - Conflict board c0 [1, 1], c1 [0, 1]: every beam on target, but δ 4 at height 1 on c0 and c1 (US3 AS2) →
//   conflict(pair (0, 1), height 1).
// - Failing board c0 [1], c1 [0, 1], c4 [2]: beam 1 1 + 11 + 11 = 11 → wrongHue(beam: 1) (and pair (3, 4) at height 0
//   conflicts, 11 = 11, reported only in the list).
// `fixtureJudgementsAreAsTheScriptAssumes` checks these through the field and an independent recomputation first.
// The impossible level (`SpirePlayFixture.impossibleLevel`): 2 × 2, 1 height, c0 c1 plinths, c2 c3 rocks, tray δ 1 × 1,
// one beam row 0 at height 0, 0 → 6: arrivals 0 or 1 only, so no stacking solves; certifiedImpossible.
// Explicit types, plain loops, data-driven script.
import Foundation
import Testing
import VisualCoreMath
@testable import ColorAlchemySpiresCore

/// The fixture levels of the play and puzzle tests (see the file header of `ColorAlchemySpiresPlayTests`).
enum SpirePlayFixture {
    /// An empty buildable plinth.
    static let plinth: SpireCell = SpireCell(kind: .plinth, stack: [])
    /// A rock.
    static let rock: SpireCell = SpireCell(kind: .rock, stack: [])

    /// A beam along `axis` line `index` at `height`, from hue `source` to hue `target` (both 0 … 11).
    static func beam(_ axis: BeamAxis, _ index: Int, _ height: Int, _ source: Int, _ target: Int) -> SpireBeam {
        SpireBeam(axis: axis, index: index, height: height, source: HueStep(wrapping: source),
                  target: HueStep(wrapping: target))
    }

    /// The script level (file header) with the given id, budget and impossibility flag.
    static func scriptLevel(id: String, budget: Int = 14,
                            impossible: Bool = false) throws -> ColorAlchemySpiresLevel {
        let cells: [SpireCell] = [plinth, plinth, rock, SpireCell(kind: .fixed, stack: [2]), plinth, plinth]
        let tray: [DiscKind] = [
            DiscKind(transfer: 1, count: 2), DiscKind(transfer: 4, count: 3), DiscKind(transfer: 11, count: 1),
        ]
        let beams: [SpireBeam] = [beam(.row, 0, 0, 0, 5), beam(.row, 1, 0, 1, 0), beam(.column, 1, 1, 2, 6)]
        return try ColorAlchemySpiresLevel(id: id, rows: 2, columns: 3, heights: 3, cells: cells, tray: tray,
                                           beams: beams, budget: budget, certifiedImpossible: impossible)
    }

    /// The impossible level (file header): no stacking reaches the beam's target.
    static func impossibleLevel(id: String) throws -> ColorAlchemySpiresLevel {
        let cells: [SpireCell] = [plinth, plinth, rock, rock]
        let tray: [DiscKind] = [DiscKind(transfer: 1, count: 1)]
        return try ColorAlchemySpiresLevel(id: id, rows: 2, columns: 2, heights: 1, cells: cells, tray: tray,
                                           beams: [beam(.row, 0, 0, 0, 6)], budget: 5, certifiedImpossible: true)
    }

    /// The script level's board with plinths c0, c1, c4, c5 holding the given stacks (rock and fixed spire as at the
    /// start).
    static func board(_ level: ColorAlchemySpiresLevel, _ c0: [Int], _ c1: [Int], _ c4: [Int],
                      _ c5: [Int]) -> SpireStacks {
        var stacks: SpireStacks = level.startStacks
        stacks.cells[0] = c0
        stacks.cells[1] = c1
        stacks.cells[4] = c4
        stacks.cells[5] = c5
        return stacks
    }

    /// The status of a commit on the start board: beam 0 misses its target.
    static let wrongHue0: SpireStatus = .blocked(.wrongHue(beam: 0))
    /// The status of a commit on the conflict board: δ 4 twice at height 1 on c0 and c1.
    static let conflict01: SpireStatus = .blocked(.conflict(SpireConflict(pair: CellPair(first: 0, second: 1),
                                                                          height: 1)))
}

/// An independent evaluation of a board with plain integer arithmetic modulo 12 (no field code).
enum SpireRecompute {
    /// The cells of `beam`'s line in travel order: a row west to east, a column north to south.
    static func line(_ level: ColorAlchemySpiresLevel, _ beam: SpireBeam) -> [Int] {
        var cells: [Int] = []
        if beam.axis == .row {
            for column in 0..<level.columns { cells.append(beam.index * level.columns + column) }
        } else {
            for row in 0..<level.rows { cells.append(row * level.columns + beam.index) }
        }
        return cells
    }

    /// Every beam's arrival hue: its source plus the δ of the disc at its height on every cell it crosses.
    static func arrivals(_ level: ColorAlchemySpiresLevel, _ stacks: SpireStacks) -> [Int] {
        var result: [Int] = []
        for beam in level.beams {
            var hue: Int = beam.source.rawValue
            for cell in line(level, beam) {
                let stack: [Int] = stacks.cells[cell]
                if stack.count > beam.height {
                    hue = (hue + level.tray[stack[beam.height]].transfer) % 12
                }
            }
            result.append(hue)
        }
        return result
    }

    /// Every conflict as [first, second, height], by brute force over all cell pairs (orthogonal neighbours only),
    /// sorted by first, second, height (the shared grid's pair order, then height).
    static func conflicts(_ level: ColorAlchemySpiresLevel, _ stacks: SpireStacks) -> [[Int]] {
        var result: [[Int]] = []
        let count: Int = level.rows * level.columns
        for first in 0..<count {
            for second in (first + 1)..<count {
                let rowGap: Int = abs(first / level.columns - second / level.columns)
                let columnGap: Int = abs(first % level.columns - second % level.columns)
                if rowGap + columnGap != 1 { continue }
                let a: [Int] = stacks.cells[first]
                let b: [Int] = stacks.cells[second]
                for height in 0..<level.heights where height < a.count && height < b.count {
                    if level.tray[a[height]].transfer == level.tray[b[height]].transfer {
                        result.append([first, second, height])
                    }
                }
            }
        }
        return result
    }

    /// The field's conflicts as [first, second, height].
    static func flatten(_ conflicts: [SpireConflict]) -> [[Int]] {
        var result: [[Int]] = []
        for conflict in conflicts { result.append([conflict.pair.first, conflict.pair.second, conflict.height]) }
        return result
    }

    /// The field's arrivals as integers.
    static func raw(_ hues: [HueStep]) -> [Int] {
        var result: [Int] = []
        for hue in hues { result.append(hue.rawValue) }
        return result
    }
}

@Suite struct ColorAlchemySpiresPlayTests {
    /// The SHA-256 of the fixed script's state fingerprints, each followed by LF (T-R03G0501-011, FR-R03G0501-011):
    /// one value that the host and both simulators must reproduce. "RECORD" until two host runs agree; it prints the
    /// value and records an issue.
    static let pinnedScriptChain: String =
        "7b5384e8cb5f0137071d9e6dff94606795d5fb314bd94e819cf461aeb99ae931"

    typealias Action = ColorAlchemySpiresAction
    typealias Play = ColorAlchemySpiresPlay
    typealias State = ColorAlchemySpiresState
    typealias Level = ColorAlchemySpiresLevel
    typealias Fixture = SpirePlayFixture

    /// What one scripted action must give.
    enum Expected: Sendable, Equatable {
        /// Accepted, with the stacks of c0, c1, c4, c5, the tray left, moves spent, status and last tick.
        case state(plinths: [[Int]], tray: [Int], moves: Int, status: SpireStatus, tick: Int)
        /// Refused with this reason and cue.
        case rejected(SpireRejectReason, SpireCue)
    }

    /// One scripted action and what it must give.
    struct ScriptStep: Sendable {
        let action: Action
        let expected: Expected
    }

    /// An accepted scripted action.
    static func accept(_ action: Action, _ c0: [Int], _ c1: [Int], _ c4: [Int], _ c5: [Int], _ tray: [Int],
                       _ moves: Int, _ status: SpireStatus, _ tick: Int) -> ScriptStep {
        ScriptStep(action: action, expected: .state(plinths: [c0, c1, c4, c5], tray: tray, moves: moves,
                                                    status: status, tick: tick))
    }

    /// A refused scripted action.
    static func reject(_ action: Action, _ reason: SpireRejectReason, _ cue: SpireCue) -> ScriptStep {
        ScriptStep(action: action, expected: .rejected(reason, cue))
    }

    /// The fixed script on the script level of budget 14 (start: plinths empty, tray [2, 3, 1]).
    static func script() -> [ScriptStep] {
        let hue0: SpireStatus = Fixture.wrongHue0
        let conflict: SpireStatus = Fixture.conflict01
        let failed: SpireStatus = .failed(.noMovesLeft)
        var s: [ScriptStep] = []
        s.append(reject(.undo(tick: 0), .nothingToUndo, .none))
        s.append(reject(.redo(tick: 0), .nothingToRedo, .none))
        s.append(accept(.commit(tick: 0), [], [], [], [], [2, 3, 1], 0, hue0, 0))
        // US2 AS1: two discs of kind 0 land at heights 0 and 1; the third place finds the tray empty.
        s.append(accept(.place(cell: 0, kind: 0, tick: 1), [0], [], [], [], [1, 3, 1], 1, .playing, 1))
        s.append(accept(.place(cell: 0, kind: 0, tick: 1), [0, 0], [], [], [], [0, 3, 1], 2, .playing, 1))
        s.append(reject(.place(cell: 0, kind: 0, tick: 2), .trayEmpty, .flashTray))
        // US2 AS2: a full stack refuses a place; a lift returns the top disc to the tray.
        s.append(accept(.place(cell: 0, kind: 1, tick: 2), [0, 0, 1], [], [], [], [0, 2, 1], 3, .playing, 2))
        s.append(reject(.place(cell: 0, kind: 1, tick: 2), .stackFull, .shakeSpire))
        s.append(reject(.place(cell: 0, kind: 0, tick: 2), .trayEmpty, .flashTray))
        s.append(accept(.lift(cell: 0, tick: 3), [0, 0], [], [], [], [0, 3, 1], 4, .playing, 3))
        // US2 AS3: a fixed spire refuses a place and a lift.
        s.append(reject(.place(cell: 3, kind: 1, tick: 3), .fixedSpire, .lockSpire))
        s.append(reject(.lift(cell: 3, tick: 3), .fixedSpire, .lockSpire))
        s.append(reject(.place(cell: 2, kind: 1, tick: 3), .rock, .shakeSpire))
        s.append(reject(.lift(cell: 2, tick: 3), .rock, .shakeSpire))
        s.append(reject(.place(cell: -1, kind: 0, tick: 3), .unknownControl, .shakeSpire))
        s.append(reject(.place(cell: 6, kind: 0, tick: 3), .unknownControl, .shakeSpire))
        s.append(reject(.lift(cell: 6, tick: 3), .unknownControl, .shakeSpire))
        s.append(reject(.lift(cell: -1, tick: 3), .unknownControl, .shakeSpire))
        s.append(reject(.place(cell: 1, kind: 3, tick: 3), .unknownKind, .flashTray))
        s.append(reject(.place(cell: 1, kind: -1, tick: 3), .unknownKind, .flashTray))
        s.append(reject(.lift(cell: 1, tick: 3), .stackEmpty, .shakeSpire))
        s.append(reject(.place(cell: 1, kind: 1, tick: 2), .staleTick, .none))
        s.append(reject(.lift(cell: 0, tick: 2), .staleTick, .none))
        s.append(reject(.undo(tick: 2), .staleTick, .none))
        // Order: control before kind, cell before kind, stale before control.
        s.append(reject(.place(cell: 7, kind: 9, tick: 3), .unknownControl, .shakeSpire))
        s.append(reject(.place(cell: 2, kind: 9, tick: 3), .rock, .shakeSpire))
        s.append(reject(.place(cell: 3, kind: -1, tick: 3), .fixedSpire, .lockSpire))
        s.append(reject(.place(cell: 1, kind: 9, tick: 2), .staleTick, .none))
        s.append(accept(.lift(cell: 0, tick: 4), [0], [], [], [], [1, 3, 1], 5, .playing, 4))
        s.append(accept(.lift(cell: 0, tick: 4), [], [], [], [], [2, 3, 1], 6, .playing, 4))
        s.append(accept(.place(cell: 0, kind: 1, tick: 5), [1], [], [], [], [2, 2, 1], 7, .playing, 5))
        s.append(accept(.place(cell: 0, kind: 1, tick: 5), [1, 1], [], [], [], [2, 1, 1], 8, .playing, 5))
        s.append(accept(.place(cell: 1, kind: 0, tick: 6), [1, 1], [0], [], [], [1, 1, 1], 9, .playing, 6))
        s.append(accept(.place(cell: 1, kind: 1, tick: 6), [1, 1], [0, 1], [], [], [1, 0, 1], 10, .playing, 6))
        // US3 AS2: every beam on target, δ 4 twice at height 1 on neighbours c0, c1: blocked, play goes on.
        s.append(accept(.commit(tick: 7), [1, 1], [0, 1], [], [], [1, 0, 1], 10, conflict, 7))
        s.append(reject(.place(cell: 1, kind: 1, tick: 7), .trayEmpty, .flashTray))
        s.append(accept(.lift(cell: 0, tick: 8), [1], [0, 1], [], [], [1, 1, 1], 11, .playing, 8))
        // US3 AS1: the witness solves.
        s.append(accept(.commit(tick: 8), [1], [0, 1], [], [], [1, 1, 1], 11, .solved, 8))
        s.append(reject(.place(cell: 4, kind: 0, tick: 9), .levelEnded, .none))
        s.append(reject(.lift(cell: 0, tick: 9), .levelEnded, .none))
        s.append(reject(.commit(tick: 9), .levelEnded, .none))
        s.append(reject(.place(cell: -1, kind: 0, tick: 0), .levelEnded, .none))
        // Undo from solved returns to the stacks before the solving commit, then to the blocked board.
        s.append(accept(.undo(tick: 9), [1], [0, 1], [], [], [1, 1, 1], 11, .playing, 9))
        s.append(accept(.undo(tick: 9), [1, 1], [0, 1], [], [], [1, 0, 1], 10, conflict, 9))
        s.append(accept(.redo(tick: 10), [1], [0, 1], [], [], [1, 1, 1], 11, .playing, 10))
        // A new place clears redo.
        s.append(accept(.place(cell: 4, kind: 2, tick: 10), [1], [0, 1], [2], [], [1, 1, 0], 12, .playing, 10))
        s.append(reject(.redo(tick: 10), .nothingToRedo, .none))
        s.append(accept(.place(cell: 5, kind: 1, tick: 11), [1], [0, 1], [2], [1], [1, 0, 0], 13, .playing, 11))
        s.append(accept(.lift(cell: 5, tick: 11), [1], [0, 1], [2], [], [1, 1, 0], 14, .playing, 11))
        // US2 AS4: 14 of 14 moves spent.
        s.append(reject(.place(cell: 5, kind: 0, tick: 12), .budgetExhausted, .flashBudget))
        s.append(reject(.lift(cell: 4, tick: 12), .budgetExhausted, .flashBudget))
        s.append(reject(.place(cell: 3, kind: 0, tick: 12), .fixedSpire, .lockSpire))
        s.append(accept(.commit(tick: 12), [1], [0, 1], [2], [], [1, 1, 0], 14, failed, 12))
        s.append(reject(.place(cell: 4, kind: 0, tick: 13), .levelEnded, .none))
        s.append(reject(.lift(cell: 4, tick: 13), .levelEnded, .none))
        s.append(reject(.commit(tick: 13), .levelEnded, .none))
        // Undo from failed, redo back, then an undone restart.
        s.append(accept(.undo(tick: 13), [1], [0, 1], [2], [], [1, 1, 0], 14, .playing, 13))
        s.append(accept(.redo(tick: 13), [1], [0, 1], [2], [], [1, 1, 0], 14, failed, 13))
        s.append(accept(.restart(tick: 14), [], [], [], [], [2, 3, 1], 0, .playing, 14))
        s.append(accept(.undo(tick: 14), [1], [0, 1], [2], [], [1, 1, 0], 14, failed, 14))
        s.append(accept(.redo(tick: 14), [], [], [], [], [2, 3, 1], 0, .playing, 14))
        s.append(reject(.redo(tick: 14), .nothingToRedo, .none))
        s.append(reject(.undo(tick: 3), .staleTick, .none))
        return s
    }

    @Test func fixtureJudgementsAreAsTheScriptAssumes() throws {
        let level: Level = try Fixture.scriptLevel(id: "spires-play-fixture")
        let boards: [SpireStacks] = [
            level.startStacks,
            Fixture.board(level, [1], [0, 1], [], []),
            Fixture.board(level, [1, 1], [0, 1], [], []),
            Fixture.board(level, [1], [0, 1], [2], []),
        ]
        let arrivals: [[Int]] = [[0, 0, 2], [5, 0, 6], [5, 0, 6], [5, 11, 6]]
        let conflicts: [[[Int]]] = [[], [], [[0, 1, 1]], [[3, 4, 0]]]
        let reasons: [SpireBlock?] = [
            .wrongHue(beam: 0), nil,
            .conflict(SpireConflict(pair: CellPair(first: 0, second: 1), height: 1)), .wrongHue(beam: 1),
        ]
        for index in 0..<boards.count {
            let board: SpireStacks = boards[index]
            let judgement: SpireJudgement = ColorAlchemySpiresField.judge(level, stacks: board)
            #expect(SpireRecompute.arrivals(level, board) == arrivals[index], "board \(index)")
            #expect(SpireRecompute.raw(judgement.arrivals) == arrivals[index], "board \(index)")
            #expect(SpireRecompute.conflicts(level, board) == conflicts[index], "board \(index)")
            #expect(SpireRecompute.flatten(judgement.conflicts) == conflicts[index], "board \(index)")
            #expect(judgement.reason == reasons[index], "board \(index)")
            #expect(judgement.isSolved == (reasons[index] == nil), "board \(index)")
            var matches: [Bool] = []
            for beam in 0..<level.beams.count {
                matches.append(arrivals[index][beam] == level.beams[beam].target.rawValue)
            }
            #expect(judgement.matches == matches, "board \(index)")
        }
        #expect(level.startStacks.cells.count == 6)
        #expect(level.startStacks.cells[3] == [2])
        #expect(ColorAlchemySpiresField.trayLeft(level, stacks: level.startStacks) == [2, 3, 1])

        let impossible: Level = try Fixture.impossibleLevel(id: "spires-play-impossible")
        let stacks: [[Int]] = [[], [0]]
        for c0 in stacks {
            for c1 in stacks {
                var board: SpireStacks = impossible.startStacks
                board.cells[0] = c0
                board.cells[1] = c1
                let judgement: SpireJudgement = ColorAlchemySpiresField.judge(impossible, stacks: board)
                #expect(!judgement.isSolved, "impossible board \(c0) \(c1)")
            }
        }
    }

    @Test func startState() throws {
        let level: Level = try Fixture.scriptLevel(id: "spires-play-start")
        let play: Play = Play(level: level)
        #expect(play.level == level)
        #expect(play.state.levelFingerprint == level.fingerprint)
        #expect(play.state.stacks == level.startStacks)
        #expect(play.state.trayLeft == [2, 3, 1])
        #expect(play.state.movesSpent == 0)
        #expect(play.state.lastTick == 0)
        #expect(play.state.status == .playing)
        #expect(play.state.fingerprint.count == 64)
        #expect(play.judgement == ColorAlchemySpiresField.judge(level, stacks: level.startStacks))
    }

    @Test func fixedScriptGivesExactStatesAndRejections() throws {
        let level: Level = try Fixture.scriptLevel(id: "spires-play-script")
        let script: [ScriptStep] = Self.script()
        #expect(script.count >= 40)
        var play: Play = Play(level: level)
        var reasons: Set<SpireRejectReason> = []
        var rejections: Int = 0
        for index in 0..<script.count {
            let step: ScriptStep = script[index]
            let before: State = play.state
            let beforePrint: String = play.state.fingerprint
            let result: Result<State, ActionRejected> = play.apply(step.action)
            switch step.expected {
            case .state(let plinths, let tray, let moves, let status, let tick):
                let accepted: State? = try? result.get()
                #expect(accepted == play.state, "action \(index)")
                let board: SpireStacks = Fixture.board(level, plinths[0], plinths[1], plinths[2], plinths[3])
                #expect(play.state.stacks == board, "action \(index)")
                #expect(play.state.trayLeft == tray, "action \(index)")
                #expect(play.state.trayLeft == ColorAlchemySpiresField.trayLeft(level, stacks: board),
                        "action \(index)")
                #expect(play.state.movesSpent == moves, "action \(index)")
                #expect(play.state.status == status, "action \(index)")
                #expect(play.state.lastTick == tick, "action \(index)")
                #expect(play.state.levelFingerprint == level.fingerprint, "action \(index)")
            case .rejected(let reason, let cue):
                let expected: Result<State, ActionRejected> = .failure(ActionRejected(reason: reason, cue: cue))
                #expect(result == expected, "action \(index)")
                #expect(play.state == before, "action \(index)")
                #expect(play.state.fingerprint == beforePrint, "action \(index)")
                reasons.insert(reason)
                rejections += 1
            }
        }
        #expect(rejections == 37)
        let all: Set<SpireRejectReason> = [
            .levelEnded, .staleTick, .unknownControl, .rock, .fixedSpire, .unknownKind, .trayEmpty, .stackFull,
            .stackEmpty, .budgetExhausted, .nothingToUndo, .nothingToRedo,
        ]
        #expect(reasons == all)
        #expect(play.level == level)
    }

    @Test func fixedScriptReplaysToTheSameFingerprints() throws {
        let level: Level = try Fixture.scriptLevel(id: "spires-play-script")
        let script: [ScriptStep] = Self.script()
        var first: Play = Play(level: level)
        var second: Play = Play(level: level)
        var prints: [String] = []
        for step in script {
            let a: Result<State, ActionRejected> = first.apply(step.action)
            let b: Result<State, ActionRejected> = second.apply(step.action)
            #expect(a == b)
            let fa: String = first.state.fingerprint
            let fb: String = second.state.fingerprint
            #expect(fa == fb)
            prints.append(fa)
        }
        #expect(prints.count == script.count)
        #expect(first == second)
        var chain: String = ""
        for value in prints { chain += value + "\n" }
        let digest: String = StableHash.sha256Hex(Array(chain.utf8))
        if Self.pinnedScriptChain == "RECORD" {
            print("ColorAlchemySpiresPlayTests script chain: \(digest)")
            Issue.record("script chain not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedScriptChain, "the replay's fingerprints are those of every platform")
        }
    }

    // MARK: Acceptance scenarios

    @Test func us2AS1TwoDiscsOfKindZeroThenTrayEmpty() throws {
        var play: Play = Play(level: try Fixture.scriptLevel(id: "spires-us2-as1"))
        #expect(play.level.heights == 3)
        #expect(play.state.stacks.cells[0].isEmpty)
        #expect(play.state.trayLeft[0] == 2)
        let first: Result<State, ActionRejected> = play.apply(.place(cell: 0, kind: 0, tick: 0))
        #expect((try? first.get())?.stacks.cells[0] == [0])
        let second: Result<State, ActionRejected> = play.apply(.place(cell: 0, kind: 0, tick: 0))
        #expect((try? second.get())?.stacks.cells[0] == [0, 0])
        let before: State = play.state
        let third: Result<State, ActionRejected> = play.apply(.place(cell: 0, kind: 0, tick: 0))
        #expect(third == .failure(ActionRejected(reason: .trayEmpty, cue: .flashTray)))
        #expect(play.state == before)
    }

    @Test func us2AS2FullStackRefusesAndLiftReturnsTheTopDisc() throws {
        var play: Play = Play(level: try Fixture.scriptLevel(id: "spires-us2-as2"))
        let builds: [Action] = [
            .place(cell: 4, kind: 0, tick: 0), .place(cell: 4, kind: 1, tick: 0), .place(cell: 4, kind: 2, tick: 0),
        ]
        for action in builds {
            let result: Result<State, ActionRejected> = play.apply(action)
            #expect((try? result.get()) != nil, "\(action)")
        }
        #expect(play.state.stacks.cells[4] == [0, 1, 2])
        #expect(play.state.trayLeft == [1, 2, 0])
        let before: State = play.state
        let full: Result<State, ActionRejected> = play.apply(.place(cell: 4, kind: 1, tick: 0))
        #expect(full == .failure(ActionRejected(reason: .stackFull, cue: .shakeSpire)))
        #expect(play.state == before)
        let lifted: Result<State, ActionRejected> = play.apply(.lift(cell: 4, tick: 0))
        #expect((try? lifted.get()) != nil)
        #expect(play.state.stacks.cells[4] == [0, 1])
        #expect(play.state.trayLeft == [1, 2, 1])
        #expect(play.state.movesSpent == 4)
    }

    @Test func us2AS3FixedSpireRefusesPlaceAndLift() throws {
        var play: Play = Play(level: try Fixture.scriptLevel(id: "spires-us2-as3"))
        let before: State = play.state
        let fixed: ActionRejected = ActionRejected(reason: .fixedSpire, cue: .lockSpire)
        let actions: [Action] = [
            .place(cell: 3, kind: 0, tick: 0), .place(cell: 3, kind: 1, tick: 0), .lift(cell: 3, tick: 0),
        ]
        for action in actions {
            #expect(play.apply(action) == .failure(fixed), "\(action)")
            #expect(play.state == before, "\(action)")
        }
    }

    @Test func us2AS4BudgetExhaustedThenUndoAndRestartStillWork() throws {
        let level: Level = try Fixture.scriptLevel(id: "spires-us2-as4")
        #expect(level.budget == 14)
        var play: Play = Play(level: level)
        let startPrint: String = play.state.fingerprint
        var prints: [String] = [startPrint]
        for _ in 0..<7 {
            _ = play.apply(.place(cell: 5, kind: 1, tick: 0))
            prints.append(play.state.fingerprint)
            _ = play.apply(.lift(cell: 5, tick: 0))
            prints.append(play.state.fingerprint)
        }
        #expect(play.state.movesSpent == 14)
        let before: State = play.state
        let over: Result<State, ActionRejected> = play.apply(.place(cell: 5, kind: 1, tick: 0))
        #expect(over == .failure(ActionRejected(reason: .budgetExhausted, cue: .flashBudget)))
        #expect(play.state == before)
        let undone: Result<State, ActionRejected> = play.apply(.undo(tick: 0))
        #expect((try? undone.get())?.movesSpent == 13)
        #expect(play.state.fingerprint == prints[13])
        #expect(play.state.stacks.cells[5] == [1])
        let restarted: Result<State, ActionRejected> = play.apply(.restart(tick: 0))
        #expect((try? restarted.get())?.movesSpent == 0)
        #expect(play.state.fingerprint == startPrint)
        #expect(play.state.trayLeft == [2, 3, 1])
    }

    @Test func us3AS1WitnessCommitSolvesWithEveryArrivalReported() throws {
        let level: Level = try Fixture.scriptLevel(id: "spires-us3-as1")
        var play: Play = Play(level: level)
        let witness: [Action] = [
            .place(cell: 0, kind: 1, tick: 0), .place(cell: 1, kind: 0, tick: 0), .place(cell: 1, kind: 1, tick: 0),
        ]
        for action in witness { _ = play.apply(action) }
        let committed: Result<State, ActionRejected> = play.apply(.commit(tick: 1))
        #expect((try? committed.get())?.status == .solved)
        let judgement: SpireJudgement = play.judgement
        #expect(judgement.isSolved)
        #expect(SpireRecompute.raw(judgement.arrivals) == [5, 0, 6])
        #expect(SpireRecompute.raw(judgement.arrivals) == SpireRecompute.arrivals(level, play.state.stacks))
        #expect(judgement.matches == [true, true, true])
        #expect(judgement.conflicts.isEmpty)
    }

    @Test func us3AS2NeighbourConflictAtHeightOneIsBlockedNeverSolved() throws {
        let level: Level = try Fixture.scriptLevel(id: "spires-us3-as2")
        var play: Play = Play(level: level)
        let board: [Action] = [
            .place(cell: 0, kind: 1, tick: 0), .place(cell: 0, kind: 1, tick: 0), .place(cell: 1, kind: 0, tick: 0),
            .place(cell: 1, kind: 1, tick: 0),
        ]
        for action in board { _ = play.apply(action) }
        #expect(level.tray[1].transfer == 4)
        #expect(play.state.stacks.cells[0] == [1, 1])
        #expect(play.state.stacks.cells[1] == [0, 1])
        let judgement: SpireJudgement = play.judgement
        #expect(judgement.matches == [true, true, true])
        #expect(SpireRecompute.flatten(judgement.conflicts) == [[0, 1, 1]])
        #expect(SpireRecompute.conflicts(level, play.state.stacks) == [[0, 1, 1]])
        let committed: Result<State, ActionRejected> = play.apply(.commit(tick: 0))
        #expect((try? committed.get())?.status == Fixture.conflict01)
        #expect(play.state.status != .solved)
    }

    // MARK: Commit outcomes and costs

    @Test func commitOutcomesAndMoveCosts() throws {
        let level: Level = try Fixture.scriptLevel(id: "spires-play-commit")
        var play: Play = Play(level: level)
        let free: [Action] = [.commit(tick: 0), .undo(tick: 0), .redo(tick: 0), .restart(tick: 0)]
        for action in free {
            let spent: Int = play.state.movesSpent
            _ = play.apply(action)
            #expect(play.state.movesSpent == spent, "\(action) is free")
        }
        _ = play.apply(.place(cell: 0, kind: 1, tick: 0))
        #expect(play.state.movesSpent == 1)
        _ = play.apply(.lift(cell: 0, tick: 0))
        #expect(play.state.movesSpent == 2)
        _ = play.apply(.restart(tick: 0))
        #expect(play.state.movesSpent == 0)

        let commit: Result<State, ActionRejected> = play.apply(.commit(tick: 0))
        #expect((try? commit.get())?.status == Fixture.wrongHue0)
        _ = play.apply(.place(cell: 0, kind: 1, tick: 0))
        #expect(play.state.status == .playing)

        // Every move spent on an unsolved board: the commit fails with noMovesLeft.
        let short: Level = try Fixture.scriptLevel(id: "spires-play-short", budget: 1)
        var shortPlay: Play = Play(level: short)
        _ = shortPlay.apply(.place(cell: 0, kind: 1, tick: 0))
        let failed: Result<State, ActionRejected> = shortPlay.apply(.commit(tick: 0))
        #expect((try? failed.get())?.status == .failed(.noMovesLeft))

        // A solving commit with every move spent still solves.
        let tight: Level = try Fixture.scriptLevel(id: "spires-play-tight", budget: 3)
        var tightPlay: Play = Play(level: tight)
        let witness: [Action] = [
            .place(cell: 0, kind: 1, tick: 0), .place(cell: 1, kind: 0, tick: 0), .place(cell: 1, kind: 1, tick: 0),
        ]
        for action in witness { _ = tightPlay.apply(action) }
        let solved: Result<State, ActionRejected> = tightPlay.apply(.commit(tick: 0))
        #expect((try? solved.get())?.status == .solved)
    }

    @Test func certifiedImpossibleLevelFailsWithImpossible() throws {
        let level: Level = try Fixture.impossibleLevel(id: "spires-play-impossible")
        #expect(level.certifiedImpossible)
        var play: Play = Play(level: level)
        let startPrint: String = play.state.fingerprint
        let committed: Result<State, ActionRejected> = play.apply(.commit(tick: 0))
        #expect((try? committed.get())?.status == .failed(.impossible))
        let ended: Result<State, ActionRejected> = play.apply(.place(cell: 0, kind: 0, tick: 0))
        #expect(ended == .failure(ActionRejected(reason: .levelEnded, cue: .none)))
        _ = play.apply(.undo(tick: 0))
        #expect(play.state.fingerprint == startPrint)
        _ = play.apply(.place(cell: 0, kind: 0, tick: 0))
        let again: Result<State, ActionRejected> = play.apply(.commit(tick: 0))
        #expect((try? again.get())?.status == .failed(.impossible))

        // The flag wins over a solving board: the script level's witness fails when the level is so marked.
        let marked: Level = try Fixture.scriptLevel(id: "spires-play-marked", impossible: true)
        var markedPlay: Play = Play(level: marked)
        let witness: [Action] = [
            .place(cell: 0, kind: 1, tick: 0), .place(cell: 1, kind: 0, tick: 0), .place(cell: 1, kind: 1, tick: 0),
        ]
        for action in witness { _ = markedPlay.apply(action) }
        #expect(markedPlay.judgement.isSolved)
        let markedCommit: Result<State, ActionRejected> = markedPlay.apply(.commit(tick: 0))
        #expect((try? markedCommit.get())?.status == .failed(.impossible))
    }

    // MARK: Undo, redo and restart

    @Test func undoRedoAndRestartRestoreExactFingerprints() throws {
        let level: Level = try Fixture.scriptLevel(id: "spires-play-undo")
        var play: Play = Play(level: level)
        let start: String = play.state.fingerprint
        var cases: Int = 0

        _ = play.apply(.place(cell: 0, kind: 1, tick: 1))
        let placed: String = play.state.fingerprint
        _ = play.apply(.undo(tick: 2))
        #expect(play.state.fingerprint == start)  // 1: undo of a place
        cases += 1
        _ = play.apply(.redo(tick: 3))
        #expect(play.state.fingerprint == placed)  // 2: redo of a place
        cases += 1
        _ = play.apply(.lift(cell: 0, tick: 4))
        #expect(play.state.trayLeft == [2, 3, 1])
        #expect(play.state.movesSpent == 2)
        _ = play.apply(.undo(tick: 5))
        #expect(play.state.fingerprint == placed)  // 3: undo of a lift restores tray and moves
        #expect(play.state.trayLeft == [2, 2, 1])
        #expect(play.state.movesSpent == 1)
        cases += 1
        _ = play.apply(.commit(tick: 6))
        let blocked: String = play.state.fingerprint
        #expect(blocked != placed)
        _ = play.apply(.undo(tick: 6))
        #expect(play.state.fingerprint == placed)  // 4: undo of a blocked commit
        cases += 1
        _ = play.apply(.place(cell: 1, kind: 0, tick: 7))
        _ = play.apply(.place(cell: 1, kind: 1, tick: 7))
        let witness: String = play.state.fingerprint
        _ = play.apply(.commit(tick: 8))
        #expect(play.state.status == .solved)
        let solved: String = play.state.fingerprint
        _ = play.apply(.undo(tick: 9))
        #expect(play.state.fingerprint == witness)  // 5: undo from solved
        cases += 1
        _ = play.apply(.redo(tick: 9))
        #expect(play.state.fingerprint == solved)  // 6: redo back to solved
        cases += 1
        _ = play.apply(.restart(tick: 10))
        #expect(play.state.fingerprint == start)  // 7: restart from solved
        cases += 1
        _ = play.apply(.undo(tick: 10))
        #expect(play.state.fingerprint == solved)  // 8: an undone restart returns
        cases += 1
        _ = play.apply(.redo(tick: 11))
        #expect(play.state.fingerprint == start)  // 9: redo of a restart
        cases += 1
        _ = play.apply(.undo(tick: 11))
        _ = play.apply(.undo(tick: 11))
        #expect(play.state.fingerprint == witness)
        _ = play.apply(.place(cell: 4, kind: 0, tick: 12))
        let cleared: Result<State, ActionRejected> = play.apply(.redo(tick: 12))
        #expect(cleared == .failure(ActionRejected(reason: .nothingToRedo, cue: .none)))  // 10: redo cleared
        cases += 1

        let short: Level = try Fixture.scriptLevel(id: "spires-play-undo-failed", budget: 2)
        var failing: Play = Play(level: short)
        let shortStart: String = failing.state.fingerprint
        _ = failing.apply(.place(cell: 0, kind: 0, tick: 0))
        _ = failing.apply(.place(cell: 1, kind: 0, tick: 0))
        let spent: String = failing.state.fingerprint
        _ = failing.apply(.commit(tick: 0))
        #expect(failing.state.status == .failed(.noMovesLeft))
        _ = failing.apply(.undo(tick: 0))
        #expect(failing.state.fingerprint == spent)  // 11: undo from failed
        #expect(failing.state.movesSpent == 2)
        #expect(failing.state.trayLeft == [0, 3, 1])
        cases += 1
        _ = failing.apply(.undo(tick: 0))
        _ = failing.apply(.undo(tick: 0))
        #expect(failing.state.fingerprint == shortStart)  // 12: undo all the way to the start
        let empty: Result<State, ActionRejected> = failing.apply(.undo(tick: 0))
        #expect(empty == .failure(ActionRejected(reason: .nothingToUndo, cue: .none)))
        #expect(failing.state.fingerprint == shortStart)
        cases += 1
        #expect(cases >= 10)
    }

    @Test func fingerprintIgnoresTheLastTickOnly() throws {
        let level: Level = try Fixture.scriptLevel(id: "spires-play-tick")
        var early: Play = Play(level: level)
        var late: Play = Play(level: level)
        _ = early.apply(.place(cell: 0, kind: 1, tick: 1))
        _ = late.apply(.place(cell: 0, kind: 1, tick: 900))
        #expect(early.state.lastTick != late.state.lastTick)
        #expect(early.state.fingerprint == late.state.fingerprint)
        let base: State = early.state
        let other: [State] = [
            State(levelFingerprint: base.levelFingerprint, stacks: base.stacks, trayLeft: base.trayLeft,
                  movesSpent: base.movesSpent + 1, lastTick: base.lastTick, status: base.status),
            State(levelFingerprint: base.levelFingerprint, stacks: base.stacks, trayLeft: base.trayLeft,
                  movesSpent: base.movesSpent, lastTick: base.lastTick, status: .solved),
            State(levelFingerprint: base.levelFingerprint, stacks: base.stacks, trayLeft: [2, 3, 1],
                  movesSpent: base.movesSpent, lastTick: base.lastTick, status: base.status),
            State(levelFingerprint: base.levelFingerprint, stacks: level.startStacks, trayLeft: base.trayLeft,
                  movesSpent: base.movesSpent, lastTick: base.lastTick, status: base.status),
            State(levelFingerprint: String(repeating: "0", count: 64), stacks: base.stacks, trayLeft: base.trayLeft,
                  movesSpent: base.movesSpent, lastTick: base.lastTick, status: base.status),
        ]
        var seen: Set<String> = [base.fingerprint]
        for state in other { seen.insert(state.fingerprint) }
        #expect(seen.count == 6)

        // Stacking order is kept: [0, 1] and [1, 0] differ.
        var ab: Play = Play(level: level)
        var ba: Play = Play(level: level)
        _ = ab.apply(.place(cell: 0, kind: 0, tick: 0))
        _ = ab.apply(.place(cell: 0, kind: 1, tick: 0))
        _ = ba.apply(.place(cell: 0, kind: 1, tick: 0))
        _ = ba.apply(.place(cell: 0, kind: 0, tick: 0))
        #expect(ab.state.trayLeft == ba.state.trayLeft)
        #expect(ab.state.fingerprint != ba.state.fingerprint)
    }

    @Test func statusTextsAreDistinct() throws {
        let statuses: [SpireStatus] = [
            .playing, .solved, .blocked(.wrongHue(beam: 0)), .blocked(.wrongHue(beam: 1)),
            .blocked(.conflict(SpireConflict(pair: CellPair(first: 0, second: 1), height: 1))),
            .blocked(.conflict(SpireConflict(pair: CellPair(first: 0, second: 1), height: 2))),
            .failed(.noMovesLeft), .failed(.impossible),
        ]
        let texts: [String] = [
            "playing", "solved", "blocked hue 0", "blocked hue 1", "blocked conflict 0 1 1", "blocked conflict 0 1 2",
            "failed noMovesLeft", "failed impossible",
        ]
        for index in 0..<statuses.count {
            #expect(statuses[index].canonicalText == texts[index])
        }
    }

    @Test func controlIDsAndTicks() {
        let actions: [Action] = [
            .place(cell: 4, kind: 1, tick: 3), .lift(cell: 4, tick: 4), .undo(tick: 5), .redo(tick: 6),
            .restart(tick: 7), .commit(tick: 8), .place(cell: -1, kind: 0, tick: 9),
        ]
        let ids: [String] = ["cell.4.place.1", "cell.4.lift", "undo", "redo", "restart", "commit", "cell.-1.place.0"]
        let ticks: [Int] = [3, 4, 5, 6, 7, 8, 9]
        for index in 0..<actions.count {
            #expect(actions[index].controlID == ids[index])
            #expect(actions[index].tick == ticks[index])
        }
    }
}
