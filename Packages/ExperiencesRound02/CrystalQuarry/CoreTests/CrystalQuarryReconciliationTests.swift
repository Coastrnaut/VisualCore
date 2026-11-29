// CrystalQuarryReconciliationTests — feature 537 (R02-G24-07) T-R02G2407-002 (FR-R02G2407-002, 003; SC-R02G2407-003;
// clarifications Q2, Q3; research R2, R3, R6, R7). Every certified level's stored witness
// (docs/games/crystal-quarry/levels/NNN.witness.json: its selects, splits and lifts, then the commit) equals the
// certified plan's actions, holds 3 … 7 actions, is the `winningTrace` of the play it wins and verifies as a trace
// (ten groups of ten levels; each level is certified once per process, which dominates the time); `winningTrace` of a
// play that took back a failed commit, rotated, selected and undid, lifted, undid, redid and unlifted a spare piece,
// split and unsplit a spare piece and played the witness with other cells of the same pieces, an undo and a redo after
// every action, equals the witness, and its result (actions spent above the trace's) verifies; 200 seeded
// (SeededRandom seed 5_370) select, rotate, split, unsplit, lift, unlift, undo, redo and commit walks give traces of at
// most 49 actions without rotate, unsplit or unlift that replay on a fresh play to the same plan, spend exactly their
// splits and lifts (at most the walk's) and are their own `winningTrace`; edited stars, actions spent below the trace's
// spent actions, a changed trace step (a non-name cell of the same piece, a removed step), and an illegal, failing,
// commit-less, after-commit, rotate-, unsplit-, unlift- or unneeded-select-carrying or overlong (65-action) trace never
// verify and are dropped and counted, as is a verified empty trace and a level that cannot be generated, while honest
// results with undone actions are kept, untraced results are kept unverified and the frontier is unchanged. Modelled on
// feature 527's ErosionPainterReconciliationTests. Test data uses explicit types and plain loops (CI type-check rule);
// each test under 10 s. No clock, no random source but the seeded generator.
import Foundation
import Testing
import VisualCoreSimulation
@testable import CrystalQuarryCore

/// The repository's witness directory, found from this file (five levels up: CoreTests, CrystalQuarry, the package,
/// Packages).
private let reconciliationWitnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/crystal-quarry/levels", isDirectory: true)

/// The number and actions of a stored witness (the other fields are ignored by the plain decoder).
private struct StoredWitnessActions: Decodable {
    /// The manifest number of the level.
    let number: Int
    /// The witness actions: the plan's selects, splits and lifts, then `commit`.
    let actions: [CrystalQuarryAction]
}

@Suite struct CrystalQuarryReconciliationTests {
    typealias Reconciliation = CrystalQuarryReconciliation
    typealias Progress = CrystalQuarryProgress
    typealias Result = CrystalQuarryProgress.Result
    typealias Play = CrystalQuarryPlay
    typealias Action = CrystalQuarryAction
    typealias Cell = CrystalQuarryCell
    typealias Plane = CrystalQuarryPlane
    typealias Level = CrystalQuarryLevel
    typealias Core = CrystalQuarryExperienceCore
    typealias Generated = CrystalQuarryGeneratedLevel

    /// The seed of the seeded walks.
    static let seed: UInt64 = 5_370

    /// The levels of the edit and detour checks: a tutorial level with a select, a band-2 level, the longest witness.
    static let editLevels: [Int] = [3, 25, 82]

    /// The stored witness actions of level `number`, read with the plain decoder.
    fileprivate static func storedWitness(_ number: Int) throws -> StoredWitnessActions {
        let name: String = String(format: "%03d.witness.json", number)
        let data: Data = try Data(contentsOf: reconciliationWitnessDirectory.appendingPathComponent(name))
        return try JSONDecoder().decode(StoredWitnessActions.self, from: data)
    }

    /// The witness trace of certified level `number`: the certified plan's actions (selects, splits, lifts, commit).
    static func witnessTrace(_ number: Int) throws -> [Action] {
        try Core.generated(number: number).solution.actions
    }

    /// The certified length of level `number` (the stars' reference: the solution's puzzle moves).
    static func certified(_ number: Int) throws -> Int {
        try Core.generated(number: number).solution.moves.count
    }

    /// The splits and lifts of `trace` (the actions it spends).
    static func spends(_ trace: [Action]) -> Int {
        var count: Int = 0
        for action in trace {
            switch action {
            case .split, .lift: count += 1
            case .select, .rotate, .unsplit, .unlift, .commit: break
            }
        }
        return count
    }

    /// The verified result of level `number` for `trace` with `actionsSpent` actions spent and the honest stars.
    static func result(_ number: Int, trace: [Action], actionsSpent: Int) throws -> Result {
        let stars: Int = Progress.stars(actionsSpent: actionsSpent, certified: try certified(number))
        return Result(actionsSpent: actionsSpent, stars: stars, trace: trace, verified: true)
    }

    /// The honest result of level `number`'s witness trace.
    static func honest(_ number: Int) throws -> Result {
        let trace: [Action] = try witnessTrace(number)
        return try result(number, trace: trace, actionsSpent: spends(trace))
    }

    /// The certified level `number` played fresh (campaign budget, begun, tutorial dismissed).
    static func fresh(_ number: Int) throws -> Play {
        try Core.freshPlay(of: try Core.generated(number: number).level)
    }

    /// Applies `actions` to `play` in order; false at the first refusal (the play keeps what was accepted).
    static func apply(_ actions: [Action], to play: inout Play) -> Bool {
        for action in actions {
            do { try play.apply(action, expecting: play.fingerprint) } catch { return false }
        }
        return true
    }

    /// Another cell of the piece holding `cell` in `play`'s current plan (the last in row order that is not the
    /// piece's name), or `cell` itself for a one-cell piece.
    static func otherCell(of cell: Cell, in play: Play) -> Cell {
        let level: Level = play.level
        let pieces: [[Cell]] = CrystalQuarryRock.pieces(level, splits: play.plan.splits)
        let name: Cell = pieces[cell.row][cell.column]
        var other: Cell = cell
        for row in 0..<level.height {
            for column in 0..<level.width where pieces[row][column] == name {
                let candidate: Cell = Cell(column: column, row: row)
                if candidate != name { other = candidate }
            }
        }
        return other
    }

    /// Progress holding `results` by level, built by decoding a schema 3 encoding so that edited (dishonest) results
    /// are stored exactly; the frontier is `frontier`.
    static func progress(_ results: [Int: Result], frontier: Int) throws -> Progress {
        var entries: [String] = []
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        for level in results.keys.sorted() {
            guard let result = results[level] else { continue }
            let trace: String = String(decoding: try encoder.encode(result.trace), as: UTF8.self)
            entries.append("{\"actionsSpent\":\(result.actionsSpent),\"level\":\(level),\"stars\":\(result.stars),"
                + "\"trace\":\(trace),\"verified\":\(result.verified)}")
        }
        let text: String = "{\"frontier\":\(frontier),\"solved\":[" + entries.joined(separator: ",") + "]}"
        return try JSONDecoder().decode(Progress.self, from: Data(text.utf8))
    }

    // MARK: Witness traces verify

    @Test(arguments: Array(0..<10))
    func witnessTracesVerify(group: Int) throws {
        let first: Int = group * 10 + 1
        var results: [Int: Result] = [:]
        for number in first...(first + 9) {
            let witness: StoredWitnessActions = try Self.storedWitness(number)
            let trace: [Action] = try Self.witnessTrace(number)
            #expect(witness.number == number)
            #expect(witness.actions == trace, "level \(number)")
            #expect(trace.count >= 3 && trace.count <= 7 && trace.count <= Reconciliation.maxTraceLength)
            #expect(Self.spends(trace) == (try Self.certified(number)))
            var play: Play = try Self.fresh(number)
            #expect(Self.apply(trace, to: &play) && play.stage == .won, "level \(number)")
            #expect(Reconciliation.winningTrace(play) == trace, "level \(number)")
            let result: Result = try Self.honest(number)
            #expect(result.stars == 3 && result.trace.last == .commit)
            #expect(Reconciliation.verifies(level: number, result: result), "level \(number)")
            results[number] = result
        }
        let saved: Progress = try Self.progress(results, frontier: first)
        let reconciled: (progress: Progress, dropped: Int) = Reconciliation.reconcile(saved)
        #expect(reconciled.dropped == 0 && reconciled.progress == saved && reconciled.progress.frontier == first)
    }

    // MARK: The winning trace

    /// A won play of level `number` with every kind of detour (see the file header) and the number of spare splits
    /// and lifts it took back with unsplit and unlift (each spends an action, so only while the budget leaves room).
    static func detouredPlay(_ number: Int) throws -> (play: Play, spare: Int) {
        let generated: Generated = try Core.generated(number: number)
        let level: Level = generated.level
        let firstPlane: Plane = level.planes[0]
        var play: Play = try Core.freshPlay(of: level)
        // A failed commit taken back (the start never wins).
        try play.apply(.commit, expecting: play.fingerprint)
        try play.undo()
        // A rotate (when the set has two directions) and the selection put back; a select of another plane undone.
        _ = apply([.rotate], to: &play)
        if play.selected != firstPlane { try play.apply(.select(firstPlane), expecting: play.fingerprint) }
        for plane in level.planes where plane != firstPlane {
            try play.apply(.select(plane), expecting: play.fingerprint)
            try play.undo()
            break
        }
        // Spare lifts and splits, taken back, while the budget leaves room for the witness.
        var room: Int = level.budget - generated.solution.moves.count
        var spare: Int = 0
        let puzzle: CrystalQuarryPuzzle = CrystalQuarryPuzzle(level: level)
        let start: CrystalQuarryPuzzle.Position = CrystalQuarryPuzzle.Position(plan: play.plan, actionsSpent: 0)
        let moves: [CrystalQuarryMove] = puzzle.moves(in: start)
        for move in moves where room > 0 {
            guard case .lift(let cell) = move else { continue }
            try play.apply(.lift(cell), expecting: play.fingerprint)
            try play.undo()
            try play.redo()
            try play.apply(.unlift(otherCell(of: cell, in: play)), expecting: play.fingerprint)
            room -= 1
            spare += 1
            break
        }
        for move in moves where room > 0 {
            guard case .split(let cell, let plane) = move else { continue }
            if play.selected != plane { try play.apply(.select(plane), expecting: play.fingerprint) }
            try play.apply(.split(cell), expecting: play.fingerprint)
            try play.apply(.unsplit, expecting: play.fingerprint)
            if play.selected != firstPlane { try play.apply(.select(firstPlane), expecting: play.fingerprint) }
            room -= 1
            spare += 1
            break
        }
        // The witness with other cells of the same pieces, an undo and a redo after every action.
        for action in generated.solution.actions where action != .commit {
            var played: Action = action
            switch action {
            case .split(let cell): played = .split(otherCell(of: cell, in: play))
            case .lift(let cell): played = .lift(otherCell(of: cell, in: play))
            case .select, .rotate, .unsplit, .unlift, .commit: break
            }
            try play.apply(played, expecting: play.fingerprint)
            try play.undo()
            try play.redo()
        }
        try play.apply(.commit, expecting: play.fingerprint)
        return (play, spare)
    }

    @Test func winningTraceLeavesOutTakeBacksHistoryAndSelections() throws {
        let numbers: [Int] = [1, 3, 25, 50, 82]
        var spareTotal: Int = 0
        for number in numbers {
            let detoured: (play: Play, spare: Int) = try Self.detouredPlay(number)
            let play: Play = detoured.play
            spareTotal += detoured.spare
            let witness: [Action] = try Self.witnessTrace(number)
            #expect(play.stage == .won, "level \(number)")
            let trace: [Action] = Reconciliation.winningTrace(play)
            #expect(trace == witness, "level \(number)")
            let spent: Int = Progress.actionsSpent(play)
            #expect(spent == Self.spends(witness) + detoured.spare)
            // The records replay to the same play (the trace was read from a real, consistent record chain).
            let replayed: Play = try Play.replay(level: play.level, records: play.records)
            #expect(replayed.fingerprint == play.fingerprint)
            let result: Result = try Self.result(number, trace: trace, actionsSpent: spent)
            #expect(Reconciliation.verifies(level: number, result: result), "level \(number)")
        }
        #expect(spareTotal > 0)
    }

    @Test func winningTraceOfAnUnfinishedPlayIsItsPlanThenTheCommit() throws {
        var play: Play = try Self.fresh(3)
        #expect(Reconciliation.winningTrace(play) == [.commit])
        let witness: [Action] = try Self.witnessTrace(3)
        let planning: [Action] = Array(witness.dropLast())
        #expect(Self.apply(planning, to: &play) && play.stage == .playing)
        #expect(Reconciliation.winningTrace(play) == witness)
        try play.undo()
        var expected: [Action] = Array(planning.dropLast())
        expected.append(.commit)
        #expect(Reconciliation.winningTrace(play) == expected)
        try play.redo()
        #expect(Reconciliation.winningTrace(play) == witness)
        try play.handle(.pause)
        try play.handle(.resume)
        #expect(Reconciliation.winningTrace(play) == witness)
    }

    /// A random planning action on `play`'s level chosen by `roll` (0 … 8; it may be refused): a select, a rotate, a
    /// split, an unsplit, a lift or an unlift (of a lifted piece when there is one).
    static func randomAction(_ play: Play, roll: Int, _ random: inout SeededRandom) -> Action {
        let level: Level = play.level
        let cell: Cell = Cell(column: random.int(0...(level.width - 1)), row: random.int(0...(level.height - 1)))
        switch roll {
        case 0: return .select(level.planes[random.int(0...(level.planes.count - 1))])
        case 1: return .rotate
        case 2, 3, 4: return .split(cell)
        case 5: return .unsplit
        case 6, 7: return .lift(cell)
        default:
            let lifts: [Cell] = play.plan.lifts
            if lifts.isEmpty { return .unlift(cell) }
            return .unlift(lifts[random.int(0...(lifts.count - 1))])
        }
    }

    @Test func seededWalksReplayToTheSamePlan() throws {
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var walks: Int = 0
        for number in 1...10 {
            let fresh: Play = try Self.fresh(number)
            for _ in 0..<20 {
                var play: Play = fresh
                for _ in 0..<40 where play.stage != .won {
                    let roll: Int = random.int(0...11)
                    if roll == 9 {
                        try? play.undo()
                    } else if roll == 10 {
                        try? play.redo()
                    } else if roll == 11 {
                        if random.int(0...3) == 0 { try? play.apply(.commit, expecting: play.fingerprint) }
                    } else {
                        let action: Action = Self.randomAction(play, roll: roll, &random)
                        try? play.apply(action, expecting: play.fingerprint)
                    }
                }
                walks += 1
                let trace: [Action] = Reconciliation.winningTrace(play)
                #expect(trace.last == .commit && trace.count <= 49)
                var takeBacks: Int = 0
                for action in trace {
                    switch action {
                    case .rotate, .unsplit, .unlift: takeBacks += 1
                    case .select, .split, .lift, .commit: break
                    }
                }
                #expect(takeBacks == 0)
                var replay: Play = fresh
                #expect(Self.apply(Array(trace.dropLast()), to: &replay), "level \(number)")
                #expect(replay.plan == play.plan, "level \(number)")
                #expect(replay.actionsSpent == Self.spends(trace))
                #expect(replay.actionsSpent <= Progress.actionsSpent(play))
                #expect(Reconciliation.winningTrace(replay) == trace)
                if play.stage == .won {
                    #expect(Self.apply([.commit], to: &replay) && replay.stage == .won)
                }
            }
        }
        #expect(walks == 200)
    }

    // MARK: Edited results are dropped

    /// The edited traces of level `number` that never verify, by name.
    static func editedTraces(_ number: Int) throws -> [(name: String, trace: [Action])] {
        let level: Level = try Core.generated(number: number).level
        let witness: [Action] = try witnessTrace(number)
        let firstPlane: Plane = level.planes[0]
        var other: Plane = firstPlane
        for plane in level.planes where plane != firstPlane {
            other = plane
            break
        }
        var edited: [(name: String, trace: [Action])] = []
        // A non-name cell of the same piece for the first split or lift (accepted, same plan, not the winning trace).
        var play: Play = try fresh(number)
        var renamed: [Action] = []
        var changed: Bool = false
        for action in witness {
            var step: Action = action
            if !changed {
                switch action {
                case .split(let cell):
                    step = .split(otherCell(of: cell, in: play))
                    changed = step != action
                case .lift(let cell):
                    step = .lift(otherCell(of: cell, in: play))
                    changed = step != action
                case .select, .rotate, .unsplit, .unlift, .commit: break
                }
            }
            renamed.append(step)
            _ = apply([action], to: &play)
        }
        if changed { edited.append(("non-name cell", renamed)) }
        // A removed step: the witness is minimal, so one split or lift fewer never wins.
        var removed: [Action] = []
        var dropped: Bool = false
        for action in witness {
            if !dropped, case .lift = action {
                dropped = true
                continue
            }
            removed.append(action)
        }
        edited.append(("removed step", removed))
        var illegal: [Action] = [.lift(Cell(column: level.width, row: 0))]
        illegal.append(contentsOf: witness)
        edited.append(("illegal", illegal))
        edited.append(("failing", [.commit]))
        edited.append(("commit-less", Array(witness.dropLast())))
        var after: [Action] = witness
        after.append(.commit)
        edited.append(("after commit", after))
        let corner: Cell = Cell(column: 0, row: level.height - 1)
        var lifted: [Action] = [.lift(corner), .unlift(corner)]
        lifted.append(contentsOf: witness)
        edited.append(("unlift", lifted))
        var unsplit: [Action] = Array(witness.dropLast())
        unsplit.append(.unsplit)
        unsplit.append(contentsOf: witness)
        edited.append(("unsplit", unsplit))
        var rotated: [Action] = [.rotate, .select(firstPlane)]
        rotated.append(contentsOf: witness)
        edited.append(("rotate", rotated))
        if other != firstPlane {
            var unneeded: [Action] = [.select(other), .select(firstPlane)]
            unneeded.append(contentsOf: witness)
            edited.append(("unneeded select", unneeded))
        }
        var overlong: [Action] = []
        var toggle: Bool = true
        while overlong.count + witness.count < Reconciliation.maxTraceLength + 1 {
            overlong.append(.select(toggle ? other : firstPlane))
            toggle.toggle()
        }
        overlong.append(contentsOf: witness)
        #expect(overlong.count == Reconciliation.maxTraceLength + 1)
        edited.append(("overlong", overlong))
        return edited
    }

    @Test func editedResultsNeverVerify() throws {
        for number in Self.editLevels {
            let honest: Result = try Self.honest(number)
            let spent: Int = honest.actionsSpent
            #expect(Reconciliation.verifies(level: number, result: honest))
            // Undone splits and lifts raise the actions spent above the trace's; the honest stars keep it.
            let undone: Result = try Self.result(number, trace: honest.trace, actionsSpent: spent + 3)
            #expect(undone.stars == 1 && Reconciliation.verifies(level: number, result: undone))
            // Edited stars.
            let stars: Int = honest.stars == 3 ? 2 : 3
            let starred: Result = Result(actionsSpent: spent, stars: stars, trace: honest.trace, verified: true)
            #expect(!Reconciliation.verifies(level: number, result: starred))
            // Actions spent below what the trace spends (stars honest for that count).
            let below: Result = try Self.result(number, trace: honest.trace, actionsSpent: spent - 1)
            #expect(spent - 1 >= 1 && !Reconciliation.verifies(level: number, result: below))
            // Edited traces.
            for edit in try Self.editedTraces(number) {
                let edited: Result = try Self.result(number, trace: edit.trace, actionsSpent: max(spent, 1))
                #expect(!Reconciliation.verifies(level: number, result: edited), "level \(number) \(edit.name)")
            }
            // A verified empty trace; a level that cannot be generated.
            let empty: Result = Result(actionsSpent: spent, stars: honest.stars, trace: [], verified: true)
            #expect(!Reconciliation.verifies(level: number, result: empty))
            #expect(!Reconciliation.verifies(level: 0, result: honest))
            #expect(!Reconciliation.verifies(level: 101, result: honest))
        }
        #expect(Reconciliation.maxTraceLength == 64)
    }

    @Test func reconcileDropsAndCountsKeepsUntracedAndTheFrontier() throws {
        let honest3: Result = try Self.honest(3)
        let honest82: Result = try Self.honest(82)
        let edited25: Result = Result(actionsSpent: try Self.honest(25).actionsSpent, stars: 2,
                                      trace: try Self.witnessTrace(25), verified: true)
        let commitless82: Result = try Self.result(82, trace: Array(honest82.trace.dropLast()),
                                                   actionsSpent: honest82.actionsSpent)
        let untraced: Result = Result(actionsSpent: 4, stars: 2)
        let emptyVerified: Result = Result(actionsSpent: 2, stars: 3, trace: [], verified: true)
        let tracedUnverified: Result = Result(actionsSpent: honest82.actionsSpent, stars: 3,
                                              trace: Array(honest82.trace.dropLast()), verified: false)
        var results: [Int: Result] = [:]
        results[3] = honest3
        results[25] = edited25
        results[50] = untraced
        results[60] = emptyVerified
        results[81] = tracedUnverified
        results[82] = commitless82
        let saved: Progress = try Self.progress(results, frontier: 40)
        #expect(saved.solved.count == 6 && saved.frontier == 40)
        let reconciled: (progress: Progress, dropped: Int) = Reconciliation.reconcile(saved)
        #expect(reconciled.dropped == 4)
        #expect(reconciled.progress.frontier == 40)
        #expect(reconciled.progress.solved[3] == honest3)
        #expect(reconciled.progress.solved[50] == untraced && reconciled.progress.solved[50]?.verified == false)
        #expect(reconciled.progress.solved[25] == nil && reconciled.progress.solved[60] == nil)
        #expect(reconciled.progress.solved[81] == nil && reconciled.progress.solved[82] == nil)
        #expect(reconciled.progress.solved.count == 2 && reconciled.progress.isValid)
        // Reconciling again changes nothing; empty progress drops nothing.
        let again: (progress: Progress, dropped: Int) = Reconciliation.reconcile(reconciled.progress)
        #expect(again.dropped == 0 && again.progress == reconciled.progress)
        let none: (progress: Progress, dropped: Int) = Reconciliation.reconcile(Progress())
        #expect(none.dropped == 0 && none.progress == Progress())
    }
}
