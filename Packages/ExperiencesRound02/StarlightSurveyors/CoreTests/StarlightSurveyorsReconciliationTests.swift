// StarlightSurveyorsReconciliationTests — feature 547 (R02-G25-07) T-R02G2507-002 (agent B) (FR-R02G2507-003;
// SC-R02G2507-003; clarifications Q2, Q3; research R2, R3, R6, R7). Every certified level's stored witness
// (docs/games/starlight-surveyors/levels/NNN.witness.json: its turns, zooms and locks, then the commit) equals the
// certified plan's actions, holds 5 … 12 actions, is the `winningTrace` of the play it wins and verifies as a trace
// (ten groups of ten levels; each level is certified once per process, which dominates the time); `winningTrace` of a
// play that took back a failed commit, undid a turn, locked, turned and unlocked (the lock taken back after a later
// turn), paused and resumed, and played the witness with an undo and a redo after every action equals the effective
// actions, and its result (turns and zooms spent above the trace's) verifies; hand-made histories (an unlock of the
// latest of two locks, an undone and a redone unlock, an undone failed commit) give their effective actions; 200
// seeded (SplitMix64 seed 5_470) turn, zoom, lock, unlock, undo, redo and commit walks give traces of at most 31
// actions without an unlock that replay on a fresh play to the same pose and locks, spend exactly the play's own turns
// and zooms and are their own `winningTrace`; edited stars, actions spent below the trace's turns and zooms, a changed
// trace step (a turn's direction flipped, a turn removed), and an illegal, failing, commit-less, after-commit,
// unlock-holding or overlong (65-action) trace never verify and are dropped and counted, as is a verified empty trace
// and a level that cannot be generated, while honest results with undone turns are kept, untraced results are kept
// unverified and the frontier is unchanged. Modelled on feature 537's CrystalQuarryReconciliationTests. Test data
// uses explicit types and plain loops (CI type-check rule); each test well under 10 s, no wall-clock assertion. No
// clock, no random source but the seeded generator.
import Foundation
import Testing
@testable import StarlightSurveyorsCore

/// The repository's witness directory, found from this file (five levels up: CoreTests, StarlightSurveyors, the
/// package, Packages).
private let reconciliationWitnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/starlight-surveyors/levels", isDirectory: true)

/// The number and actions of a stored witness (the other fields are ignored by the plain decoder).
private struct StoredWitnessActions: Decodable {
    /// The manifest number of the level.
    let number: Int
    /// The witness actions: the plan's turns, zooms and locks, then `commit`.
    let actions: [StarlightSurveyorsAction]
}

/// A deterministic SplitMix64 generator for the seeded walks (one per test file, research R15).
private struct ReconciliationRandom {
    /// The generator state.
    var state: UInt64

    /// The next 64 random bits.
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z: UInt64 = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A whole number 0 ..< `bound` (`bound` > 0).
    mutating func below(_ bound: Int) -> Int { Int(next() % UInt64(bound)) }
}

@Suite struct StarlightSurveyorsReconciliationTests {
    typealias Reconciliation = StarlightSurveyorsReconciliation
    typealias Progress = StarlightSurveyorsProgress
    typealias Result = StarlightSurveyorsProgress.Result
    typealias Play = StarlightSurveyorsPlay
    typealias Action = StarlightSurveyorsAction
    typealias Axis = StarlightSurveyorsAxis
    typealias Level = StarlightSurveyorsLevel
    typealias Core = StarlightSurveyorsExperienceCore
    typealias Generated = StarlightSurveyorsGeneratedLevel

    /// The seed of the seeded walks.
    static let seed: UInt64 = 5_470

    /// The levels of the edit checks: a tutorial level, a band-2 level, a band-5 level.
    static let editLevels: [Int] = [3, 25, 82]

    /// The stored witness actions of level `number`, read with the plain decoder.
    fileprivate static func storedWitness(_ number: Int) throws -> StoredWitnessActions {
        let name: String = String(format: "%03d.witness.json", number)
        let data: Data = try Data(contentsOf: reconciliationWitnessDirectory.appendingPathComponent(name))
        return try JSONDecoder().decode(StoredWitnessActions.self, from: data)
    }

    /// The witness trace of certified level `number`: the certified plan's actions (turns, zooms, locks, commit).
    static func witnessTrace(_ number: Int) throws -> [Action] {
        try Core.generated(number: number).solution.actions
    }

    /// The certified length of level `number` (the stars' reference: the solution's turns and zooms).
    static func certified(_ number: Int) throws -> Int {
        Progress.certifiedLength(try Core.generated(number: number).solution.moves)
    }

    /// The verified result of level `number` for `trace` with `actionsSpent` turns and zooms and the honest stars.
    static func result(_ number: Int, trace: [Action], actionsSpent: Int) throws -> Result {
        let stars: Int = Progress.stars(actionsSpent: actionsSpent, certified: try certified(number))
        return Result(actionsSpent: actionsSpent, stars: stars, trace: trace, verified: true)
    }

    /// The honest result of level `number`'s witness trace.
    static func honest(_ number: Int) throws -> Result {
        let trace: [Action] = try witnessTrace(number)
        return try result(number, trace: trace, actionsSpent: Reconciliation.spends(trace))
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
            #expect(trace.count >= 5 && trace.count <= 12 && trace.count <= Reconciliation.maxTraceLength)
            #expect(Reconciliation.spends(trace) == (try Self.certified(number)))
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

    /// A turn of `play`'s level that the play accepts now (the first turnable axis, up then down), or nil.
    static func acceptedTurn(_ play: Play) -> Action? {
        for axis in play.level.turnable {
            let candidates: [Action] = [.turn(axis, .up), .turn(axis, .down)]
            for candidate in candidates {
                var probe: Play = play
                if apply([candidate], to: &probe) { return candidate }
            }
        }
        return nil
    }

    /// The opposite turn of `action` (the same axis, the other step), or `action` itself when it is not a turn.
    static func opposite(_ action: Action) -> Action {
        switch action {
        case .turn(let axis, let step): return .turn(axis, step == .up ? .down : .up)
        case .zoom, .lock, .unlock, .commit: return action
        }
    }

    /// A won play of level `number` with every kind of detour (see the file header), and its expected effective
    /// actions (the lock-turn-unlock detour keeps its turn, followed by the opposite turn, when the budget leaves room
    /// for both).
    static func detouredPlay(_ number: Int) throws -> (play: Play, expected: [Action]) {
        let generated: Generated = try Core.generated(number: number)
        let level: Level = generated.level
        var play: Play = try Core.freshPlay(of: level)
        var expected: [Action] = []
        // A failed commit taken back (the start never wins).
        try play.apply(.commit, expecting: play.fingerprint)
        #expect(play.stage == .failed)
        try play.undo()
        // A turn undone (spends no budget: the undo restores the kernel's count), a pause and a resume.
        if let turn = acceptedTurn(play) {
            try play.apply(turn, expecting: play.fingerprint)
            try play.undo()
        }
        try play.handle(.pause)
        try play.handle(.resume)
        // A lock taken back by an unlock after a later turn, the turn then turned back, while the budget has room.
        let room: Int = level.budget - Progress.certifiedLength(generated.solution.moves)
        if room >= 2, let turn = acceptedTurn(play) {
            try play.apply(.lock, expecting: play.fingerprint)
            try play.apply(turn, expecting: play.fingerprint)
            try play.apply(.unlock, expecting: play.fingerprint)
            try play.apply(opposite(turn), expecting: play.fingerprint)
            expected.append(turn)
            expected.append(opposite(turn))
        }
        // The witness with an undo and a redo after every action.
        for action in generated.solution.actions where action != .commit {
            try play.apply(action, expecting: play.fingerprint)
            try play.undo()
            try play.redo()
            expected.append(action)
        }
        try play.apply(.commit, expecting: play.fingerprint)
        expected.append(.commit)
        return (play, expected)
    }

    @Test func winningTraceLeavesOutTakeBacksAndHistory() throws {
        let numbers: [Int] = [1, 2, 3, 25, 50, 82]
        var detours: Int = 0
        for number in numbers {
            let detoured: (play: Play, expected: [Action]) = try Self.detouredPlay(number)
            let play: Play = detoured.play
            let witness: [Action] = try Self.witnessTrace(number)
            #expect(play.stage == .won, "level \(number)")
            let trace: [Action] = Reconciliation.winningTrace(play)
            #expect(trace == detoured.expected, "level \(number)")
            if trace != witness { detours += 1 }
            #expect(Reconciliation.spends(trace) == play.actionsSpent)
            let spent: Int = Progress.actionsSpent(play)
            #expect(spent > Reconciliation.spends(trace), "level \(number)")
            // The records replay to the same play (the trace was read from a real, consistent record chain).
            let replayed: Play = try Play.replay(level: play.level, records: play.records)
            #expect(replayed.fingerprint == play.fingerprint)
            let result: Result = try Self.result(number, trace: trace, actionsSpent: spent)
            #expect(Reconciliation.verifies(level: number, result: result), "level \(number)")
        }
        #expect(detours > 0)
    }

    @Test func winningTraceOfHandMadeHistories() throws {
        // Level 2 has two checkpoints; its witness is turn y +1, turn z −1, lock, zoom −1, lock.
        let base: Play = try Self.fresh(2)
        #expect(base.level.checkpoints.count == 2)
        #expect(Reconciliation.winningTrace(base) == [.commit])
        let turn: Action = .turn(.z, .down)
        // A lock taken back after a later turn: the turn stays, the lock and the unlock leave.
        var play: Play = base
        #expect(Self.apply([.lock, turn, .unlock], to: &play))
        #expect(Reconciliation.winningTrace(play) == [turn, .commit])
        // An unlock takes back the latest of two locks.
        play = base
        #expect(Self.apply([.lock, turn, .lock, .unlock], to: &play))
        #expect(Reconciliation.winningTrace(play) == [.lock, turn, .commit])
        // An undone unlock keeps the lock; a redone unlock takes it back again.
        play = base
        #expect(Self.apply([.lock, .unlock], to: &play))
        try play.undo()
        #expect(Reconciliation.winningTrace(play) == [.lock, .commit])
        try play.redo()
        #expect(Reconciliation.winningTrace(play) == [.commit])
        // An undone failed commit never enters; a new action clears the redo list.
        play = base
        #expect(Self.apply([turn, .commit], to: &play) && play.stage == .failed)
        #expect(Reconciliation.winningTrace(play) == [turn, .commit])
        try play.undo()
        #expect(Self.apply([.lock], to: &play))
        #expect(Reconciliation.winningTrace(play) == [turn, .lock, .commit])
        #expect(!play.canRedo)
        // Undo of everything leaves only the commit.
        try play.undo()
        try play.undo()
        #expect(Reconciliation.winningTrace(play) == [.commit])
    }

    /// A random play action on `play`'s level chosen by `roll` (0 … 5; it may be refused): a turn of a random axis, a
    /// zoom, a lock or an unlock.
    fileprivate static func randomAction(roll: Int, _ random: inout ReconciliationRandom) -> Action {
        let step: StarlightSurveyorsStep = random.below(2) == 0 ? .down : .up
        switch roll {
        case 0, 1, 2:
            let axes: [Axis] = Axis.allCases
            return .turn(axes[random.below(axes.count)], step)
        case 3: return .zoom(step)
        case 4: return .lock
        default: return .unlock
        }
    }

    @Test func seededWalksReplayToTheSamePoseAndLocks() throws {
        var random: ReconciliationRandom = ReconciliationRandom(state: Self.seed)
        var walks: Int = 0
        var won: Int = 0
        for number in 1...10 {
            let fresh: Play = try Self.fresh(number)
            let witness: [Action] = try Self.witnessTrace(number)
            for walk in 0..<20 {
                var play: Play = fresh
                // Some walks start with part of the witness after a detour, every fourth wins with it at once.
                if walk % 4 == 1 { _ = Self.apply(Array(witness.dropLast(1 + random.below(2))), to: &play) }
                if walk % 4 == 3 {
                    try play.apply(.lock, expecting: play.fingerprint)
                    try play.apply(.unlock, expecting: play.fingerprint)
                    try play.undo()
                    try play.undo()
                    #expect(Self.apply(witness, to: &play) && play.stage == .won)
                }
                for _ in 0..<40 where play.stage != .won {
                    let roll: Int = random.below(9)
                    if roll == 6 {
                        try? play.undo()
                    } else if roll == 7 {
                        try? play.redo()
                    } else if roll == 8 {
                        if random.below(3) == 0 { try? play.apply(.commit, expecting: play.fingerprint) }
                    } else {
                        let action: Action = Self.randomAction(roll: roll, &random)
                        try? play.apply(action, expecting: play.fingerprint)
                    }
                }
                walks += 1
                let trace: [Action] = Reconciliation.winningTrace(play)
                #expect(trace.last == .commit && trace.count <= 31)
                var unlocks: Int = 0
                var commits: Int = 0
                for action in trace {
                    if action == .unlock { unlocks += 1 }
                    if action == .commit { commits += 1 }
                }
                #expect(unlocks == 0 && commits == 1)
                var replay: Play = fresh
                #expect(Self.apply(Array(trace.dropLast()), to: &replay), "level \(number)")
                #expect(replay.pose == play.pose && replay.locks == play.locks, "level \(number)")
                #expect(replay.actionsSpent == Reconciliation.spends(trace))
                #expect(replay.actionsSpent == play.actionsSpent)
                #expect(replay.actionsSpent <= Progress.actionsSpent(play))
                #expect(Reconciliation.winningTrace(replay) == trace)
                if play.stage == .won {
                    won += 1
                    #expect(Self.apply([.commit], to: &replay) && replay.stage == .won)
                    let result: Result = try Self.result(number, trace: trace,
                                                         actionsSpent: Progress.actionsSpent(play))
                    #expect(Reconciliation.verifies(level: number, result: result), "level \(number)")
                }
            }
        }
        #expect(walks == 200 && won > 0)
    }

    // MARK: Edited results are dropped

    /// The edited traces of level `number` that never verify, by name.
    static func editedTraces(_ number: Int) throws -> [(name: String, trace: [Action])] {
        let witness: [Action] = try witnessTrace(number)
        var edited: [(name: String, trace: [Action])] = []
        // A turn's direction flipped, and a turn removed (the witness is minimal, so one turn fewer never wins).
        var flipped: [Action] = []
        var removed: [Action] = []
        var changed: Bool = false
        for action in witness {
            if !changed, case .turn = action {
                flipped.append(opposite(action))
                changed = true
                continue
            }
            flipped.append(action)
            removed.append(action)
        }
        #expect(changed)
        edited.append(("flipped step", flipped))
        edited.append(("removed step", removed))
        var illegal: [Action] = [.unlock]
        illegal.append(contentsOf: witness)
        edited.append(("illegal", illegal))
        edited.append(("failing", [.commit]))
        edited.append(("commit-less", Array(witness.dropLast())))
        var after: [Action] = witness
        after.append(.commit)
        edited.append(("after commit", after))
        var holding: [Action] = [.lock, .unlock]
        holding.append(contentsOf: witness)
        edited.append(("unlock-holding", holding))
        var overlong: [Action] = []
        while overlong.count + witness.count < Reconciliation.maxTraceLength + 1 {
            overlong.append(overlong.count % 2 == 0 ? .lock : .unlock)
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
            // Undone turns and zooms raise the actions spent above the trace's; the honest stars keep it.
            let undone: Result = try Self.result(number, trace: honest.trace, actionsSpent: spent + 3)
            #expect(undone.stars == 1 && Reconciliation.verifies(level: number, result: undone))
            // No budget bound on actions spent (repeated turn-and-undo records exceed it).
            let many: Result = try Self.result(number, trace: honest.trace, actionsSpent: 200)
            #expect(Reconciliation.verifies(level: number, result: many))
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
        #expect(reconciled.progress.solved.count == 2)
        // Reconciling again changes nothing; empty progress drops nothing.
        let again: (progress: Progress, dropped: Int) = Reconciliation.reconcile(reconciled.progress)
        #expect(again.dropped == 0 && again.progress == reconciled.progress)
        let none: (progress: Progress, dropped: Int) = Reconciliation.reconcile(Progress())
        #expect(none.dropped == 0 && none.progress == Progress())
    }
}
