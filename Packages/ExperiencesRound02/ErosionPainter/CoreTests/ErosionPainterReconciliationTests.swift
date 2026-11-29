// ErosionPainterReconciliationTests — feature 527 (R02-G23-07) T-R02G2307-002 (FR-R02G2307-003; SC-R02G2307-003;
// clarifications Q1 … Q3; research R2 … R4, R6, R7). Every certified level's stored witness
// (docs/games/erosion-painter/levels/NNN.witness.json: its raise, lower, spillway and rain actions, then the run)
// verifies as a trace (twenty groups of five levels; each level is certified once per process, which dominates the
// time); recorded traces with undone actions (actions spent above the trace's) and an effective detour trace (a witness
// action, its reversal, then the witness) are kept; edited stars, actions spent below the trace's actions, a removed
// trace step, and an illegal, failing, run-less, after-the-run or overlong (over 64 actions) trace are dropped and
// counted, while untraced results are kept unverified, a claimed-verified empty trace is dropped and the frontier is
// unchanged; a changed trace step (another cell, another height action or another rain site) verifies exactly when the
// kernel still wins with it; `netTrace` over undo and redo sequences of a real play (a failed run undone included)
// equals the witness and replays to the same arrangement, fingerprint and stage, and 200 seeded (SeededRandom seed
// 2_527) random raise, lower, spillway, rain, clearRain, undo, redo and run walks agree with an independent net list
// and replay to the same fingerprint. Modelled on feature 517's MyceliumArchitectReconciliationTests. Test data uses
// explicit types and plain loops (CI type-check rule); each test under 10 s. No clock, no random source but the seeded
// generator.
import Foundation
import Testing
import VisualCoreSimulation
@testable import ErosionPainterCore

/// The repository's witness directory, found from this file (five levels up: CoreTests, ErosionPainter, the package,
/// Packages).
private let reconciliationWitnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/erosion-painter/levels", isDirectory: true)

@Suite struct ErosionPainterReconciliationTests {
    typealias Reconciliation = ErosionPainterReconciliation
    typealias Progress = ErosionPainterProgress
    typealias Result = ErosionPainterProgress.Result
    typealias Play = ErosionPainterPlay
    typealias Action = ErosionPainterAction
    typealias Cell = ErosionPainterCell
    typealias Level = ErosionPainterLevel
    typealias Core = ErosionPainterExperienceCore
    typealias Generated = ErosionPainterGeneratedLevel

    /// The seed of the seeded walks and edits.
    static let seed: UInt64 = 2_527

    /// The stored witness of level `number`, read with the plain decoder.
    static func storedWitness(_ number: Int) throws -> ErosionPainterWitness {
        let name: String = String(format: "%03d.witness.json", number)
        let data: Data = try Data(contentsOf: reconciliationWitnessDirectory.appendingPathComponent(name))
        return try JSONDecoder().decode(ErosionPainterWitness.self, from: data)
    }

    /// The witness trace of certified level `number`: the certified plan's arrangement actions, then the run (the
    /// stored witness's actions, which equal them).
    static func witnessTrace(_ number: Int) throws -> [Action] {
        let generated: Generated = try Core.generated(number: number)
        var trace: [Action] = Core.arrangementPlan(of: generated)
        trace.append(.run)
        return trace
    }

    /// The certified plan's action count of level `number` (the stars' reference).
    static func certified(_ number: Int) throws -> Int {
        Core.arrangementPlan(of: try Core.generated(number: number)).count
    }

    /// The raise, lower, spillway, rain and clearRain actions of `trace` (every action but the run).
    static func spends(_ trace: [Action]) -> Int {
        var count: Int = 0
        for action in trace where action != .run { count += 1 }
        return count
    }

    /// The honest verified result of level `number` for `trace` with `actionsSpent` actions spent.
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

    /// `trace` applied to a fresh play of level `number`; nil when the kernel refuses an action.
    static func replayed(_ number: Int, _ trace: [Action]) throws -> Play? {
        var play: Play = try fresh(number)
        for action in trace {
            do { try play.apply(action, expecting: play.fingerprint) } catch { return nil }
        }
        return play
    }

    /// The single action that reverses `move`: a lower for a raise, a raise for a lower, a clearRain for a rain and a
    /// rain for a clearRain; nil for a spillway (−2 has no single reversal) and the run.
    static func reversal(of move: Action) -> Action? {
        switch move {
        case .raise(let cell): return .lower(cell)
        case .lower(let cell): return .raise(cell)
        case .rain(let cell): return .clearRain(cell)
        case .clearRain(let cell): return .rain(cell)
        case .spillway, .run: return nil
        }
    }

    /// The first reversible action of `trace` with its reversal, or nil when every arrangement action is a spillway.
    static func reversible(_ trace: [Action]) -> (move: Action, back: Action)? {
        for action in trace {
            if let back = reversal(of: action) { return (action, back) }
        }
        return nil
    }

    /// The cells of `level` that may take a cloud: its rain sites, or every board cell when it has none.
    static func rainCells(_ level: Level) -> [Cell] {
        if let sites = level.rainSites { return sites }
        return boardCells(level)
    }

    /// Every board cell of `level`, row by row.
    static func boardCells(_ level: Level) -> [Cell] {
        var cells: [Cell] = []
        for row in 0..<level.height {
            for column in 0..<level.width { cells.append(Cell(column: column, row: row)) }
        }
        return cells
    }

    /// Progress holding `results` by level, built by decoding a snapshot-schema-3 encoding so that edited (dishonest)
    /// results are stored exactly; the frontier is `frontier`.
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

    /// An arrangement action on the certified level `number` the kernel refuses whatever the arrangement: a raise of
    /// a board cell that is not editable, else a clearRain of a cell no witness action rains on.
    static func illegalAction(_ number: Int) throws -> Action {
        let level: Level = try Core.generated(number: number).level
        for cell in boardCells(level) where !level.editable.contains(cell) { return .raise(cell) }
        let trace: [Action] = try witnessTrace(number)
        for cell in boardCells(level) where !trace.contains(.rain(cell)) { return .clearRain(cell) }
        return .clearRain(Cell(column: level.width, row: level.height))
    }

    // MARK: Witness traces verify

    /// Checks that every certified level of `numbers` verifies its stored witness's actions as a trace and reconciles
    /// with nothing dropped.
    static func check(_ numbers: ClosedRange<Int>) throws {
        let first: Int = numbers.lowerBound
        var results: [Int: Result] = [:]
        for number in numbers {
            let witness: ErosionPainterWitness = try storedWitness(number)
            #expect(witness.number == number)
            #expect(witness.actions == (try witnessTrace(number)), "level \(number)")
            let result: Result = try Self.result(number, trace: witness.actions,
                                                 actionsSpent: spends(witness.actions))
            #expect(result.trace.count <= Reconciliation.maxTraceLength)
            #expect(result.trace.last == .run && result.stars == 3)
            #expect(Reconciliation.verifies(level: number, result: result), "level \(number)")
            results[number] = result
        }
        let saved: Progress = try progress(results, frontier: first)
        let reconciled: (progress: Progress, dropped: Int) = Reconciliation.reconcile(saved)
        #expect(reconciled.dropped == 0 && reconciled.progress == saved && reconciled.progress.frontier == first)
    }

    @Test func levels1To5WitnessTracesVerify() throws { try Self.check(1...5) }
    @Test func levels6To10WitnessTracesVerify() throws { try Self.check(6...10) }
    @Test func levels11To15WitnessTracesVerify() throws { try Self.check(11...15) }
    @Test func levels16To20WitnessTracesVerify() throws { try Self.check(16...20) }
    @Test func levels21To25WitnessTracesVerify() throws { try Self.check(21...25) }
    @Test func levels26To30WitnessTracesVerify() throws { try Self.check(26...30) }
    @Test func levels31To35WitnessTracesVerify() throws { try Self.check(31...35) }
    @Test func levels36To40WitnessTracesVerify() throws { try Self.check(36...40) }
    @Test func levels41To45WitnessTracesVerify() throws { try Self.check(41...45) }
    @Test func levels46To50WitnessTracesVerify() throws { try Self.check(46...50) }
    @Test func levels51To55WitnessTracesVerify() throws { try Self.check(51...55) }
    @Test func levels56To60WitnessTracesVerify() throws { try Self.check(56...60) }
    @Test func levels61To65WitnessTracesVerify() throws { try Self.check(61...65) }
    @Test func levels66To70WitnessTracesVerify() throws { try Self.check(66...70) }
    @Test func levels71To75WitnessTracesVerify() throws { try Self.check(71...75) }
    @Test func levels76To80WitnessTracesVerify() throws { try Self.check(76...80) }
    @Test func levels81To85WitnessTracesVerify() throws { try Self.check(81...85) }
    @Test func levels86To90WitnessTracesVerify() throws { try Self.check(86...90) }
    @Test func levels91To95WitnessTracesVerify() throws { try Self.check(91...95) }
    @Test func levels96To100WitnessTracesVerify() throws { try Self.check(96...100) }

    @Test func recordedTracesRoundTripAndVerify() throws {
        var progress: Progress = Progress()
        let numbers: [Int] = [1, 2, 3, 37, 64, 100]
        for number in numbers {
            let trace: [Action] = try Self.witnessTrace(number)
            // Two undone actions on top of the trace: two more actions spent, two stars.
            let spent: Int = Self.spends(trace) + 2
            progress.record(level: number, actionsSpent: spent, certified: try Self.certified(number), trace: trace)
        }
        let decoded: Progress = try JSONDecoder().decode(Progress.self, from: try progress.encoded())
        #expect(decoded == progress)
        let reconciled: (progress: Progress, dropped: Int) = Reconciliation.reconcile(decoded)
        #expect(reconciled.dropped == 0 && reconciled.progress == progress)
        for number in numbers {
            #expect(reconciled.progress.solved[number]?.verified == true)
            #expect(reconciled.progress.stars(of: number) == 2)
        }
    }

    @Test func honestDetourTraceVerifies() throws {
        // A detour that stays effective: a reversible witness action and its reversal, then the witness; the trace
        // spends two more actions than the witness and verifies with that many spent. Levels whose budget allows two
        // extra actions and whose witness holds a reversible action are used.
        var checked: Int = 0
        for number in [21, 30, 45, 60, 75, 90] {
            let witness: [Action] = try Self.witnessTrace(number)
            guard let pair = Self.reversible(witness) else { continue }
            var trace: [Action] = [pair.move, pair.back]
            for action in witness { trace.append(action) }
            let budget: Int = try Core.generated(number: number).level.budget
            guard Self.spends(trace) <= budget else { continue }
            let replay: Play? = try Self.replayed(number, trace)
            #expect(replay?.stage == .won, "level \(number)")
            let spent: Int = Self.spends(trace)
            let kept: Result = try Self.result(number, trace: trace, actionsSpent: spent)
            #expect(Reconciliation.verifies(level: number, result: kept))
            #expect(kept.stars == 2)
            #expect(!Reconciliation.verifies(level: number,
                                             result: try Self.result(number, trace: trace, actionsSpent: spent - 1)))
            checked += 1
        }
        #expect(checked > 0)
    }

    // MARK: Edited results are dropped

    @Test func editedResultsAreDroppedAndCounted() throws {
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var results: [Int: Result] = [:]
        var expectedDropped: [Int] = []
        // Two honest results and two of each kind of edit, on levels chosen by the seeded generator.
        var levels: [Int] = []
        while levels.count < 18 {
            let number: Int = random.int(1...100)
            if !levels.contains(number) { levels.append(number) }
        }
        for index in 0..<levels.count {
            let number: Int = levels[index]
            let honest: Result = try Self.honest(number)
            let trace: [Action] = honest.trace
            let spent: Int = honest.actionsSpent
            let certified: Int = try Self.certified(number)
            var edited: Result = honest
            switch index / 2 {
            case 0:
                edited = honest
            case 1:
                // Stars changed against the stars rule.
                let stars: Int = honest.stars == 3 ? 2 : 3
                edited = Result(actionsSpent: spent, stars: stars, trace: trace, verified: true)
            case 2:
                // Actions spent below the trace's arrangement actions (stars claimed by the rule for them); a
                // one-action plan pads the trace with a raise and lower of an editable cell instead.
                if spent >= 2 {
                    let lowered: Int = spent - 1
                    let claimed: Int = Progress.stars(actionsSpent: lowered, certified: certified)
                    edited = Result(actionsSpent: lowered, stars: claimed, trace: trace, verified: true)
                } else {
                    let level: Level = try Core.generated(number: number).level
                    let cell: Cell = level.editable[0]
                    var detour: [Action] = [.raise(cell), .lower(cell)]
                    for action in trace { detour.append(action) }
                    edited = Result(actionsSpent: spent, stars: honest.stars, trace: detour, verified: true)
                }
            case 3:
                // A trace step removed: an action left out (the certified plan is minimal, so this cannot win).
                var shorter: [Action] = trace
                shorter.remove(at: random.int(0...(trace.count - 2)))
                edited = Result(actionsSpent: spent, stars: honest.stars, trace: shorter, verified: true)
            case 4:
                // An illegal step: an action the kernel refuses, before the run.
                var illegal: [Action] = trace
                illegal.insert(try Self.illegalAction(number), at: trace.count - 1)
                edited = Result(actionsSpent: spent + 1, stars: honest.stars, trace: illegal, verified: true)
            case 5:
                // A failing trace: the run alone fails (a certified start never wins).
                edited = Result(actionsSpent: spent, stars: honest.stars, trace: [.run], verified: true)
            case 6:
                // A run-less trace: the arrangement actions without the closing run.
                var runless: [Action] = trace
                runless.removeLast()
                edited = Result(actionsSpent: spent, stars: honest.stars, trace: runless, verified: true)
            case 7:
                // An action after the run.
                var after: [Action] = trace
                after.append(.run)
                edited = Result(actionsSpent: spent, stars: honest.stars, trace: after, verified: true)
            default:
                // An overlong trace: over 64 actions (the witness padded with raise and lower pairs on an editable
                // cell, before its run).
                let level: Level = try Core.generated(number: number).level
                let cell: Cell = level.editable[0]
                var long: [Action] = trace
                long.removeLast()
                while long.count < Reconciliation.maxTraceLength {
                    long.append(.raise(cell))
                    long.append(.lower(cell))
                }
                long.append(.run)
                edited = Result(actionsSpent: Self.spends(long), stars: 1, trace: long, verified: true)
                #expect(edited.trace.count > Reconciliation.maxTraceLength)
            }
            results[number] = edited
            if index >= 2 { expectedDropped.append(number) }
        }
        // A failing run is really a failure, not a refusal.
        let failing: Play? = try Self.replayed(levels[10], [.run])
        #expect(failing?.stage == .failed)
        let saved: Progress = try Self.progress(results, frontier: 37)
        let reconciled: (progress: Progress, dropped: Int) = Reconciliation.reconcile(saved)
        #expect(reconciled.dropped == expectedDropped.count)
        #expect(reconciled.progress.frontier == 37)
        for number in levels {
            let kept: Bool = !expectedDropped.contains(number)
            #expect((reconciled.progress.solved[number] != nil) == kept, "level \(number)")
            if kept { #expect(reconciled.progress.solved[number] == saved.solved[number]) }
        }
    }

    /// The edits of one trace step on `level`: a raise, lower or spillway turned into the other two height actions on
    /// the same cell or moved to every other editable cell; a rain moved to every other rain cell.
    static func stepEdits(_ action: Action, level: Level) -> [Action] {
        var edits: [Action] = []
        switch action {
        case .raise(let cell):
            edits.append(.lower(cell))
            edits.append(.spillway(cell))
            for other in level.editable where other != cell { edits.append(.raise(other)) }
        case .lower(let cell):
            edits.append(.raise(cell))
            edits.append(.spillway(cell))
            for other in level.editable where other != cell { edits.append(.lower(other)) }
        case .spillway(let cell):
            edits.append(.raise(cell))
            edits.append(.lower(cell))
            for other in level.editable where other != cell { edits.append(.spillway(other)) }
        case .rain(let cell):
            for other in rainCells(level) where other != cell { edits.append(.rain(other)) }
        case .clearRain, .run:
            break
        }
        return edits
    }

    @Test func editedTraceStepIsDropped() throws {
        // A witness step changed to another cell, another height action or another rain site: it verifies exactly
        // when the kernel still wins with it (checked through the kernel).
        var dropped: Int = 0
        for number in [5, 25, 45, 65, 85] {
            let honest: Result = try Self.honest(number)
            let level: Level = try Core.generated(number: number).level
            for index in 0..<(honest.trace.count - 1) {
                for changed in Self.stepEdits(honest.trace[index], level: level) {
                    var trace: [Action] = honest.trace
                    trace[index] = changed
                    let replay: Play? = try Self.replayed(number, trace)
                    let wins: Bool = replay?.stage == .won
                    let edited: Result = Result(actionsSpent: honest.actionsSpent, stars: honest.stars, trace: trace,
                                                verified: true)
                    #expect(Reconciliation.verifies(level: number, result: edited) == wins, "level \(number)")
                    if !wins { dropped += 1 }
                }
            }
        }
        #expect(dropped > 0)
    }

    @Test func untracedResultsAreKeptAndClaimedVerifiedEmptyTracesDropped() throws {
        var progress: Progress = Progress()
        for level in 1...20 {
            progress.record(level: level, actionsSpent: 30, certified: 1, opens: true)
        }
        let reconciled: (progress: Progress, dropped: Int) = Reconciliation.reconcile(progress)
        #expect(reconciled.dropped == 0 && reconciled.progress == progress && reconciled.progress.frontier == 21)
        for level in 1...20 { #expect(reconciled.progress.solved[level]?.verified == false) }
        // A result that claims to be verified without a trace is dropped; the frontier stays.
        var claimed: [Int: Result] = [:]
        claimed[4] = Result(actionsSpent: 1, stars: 3, trace: [], verified: true)
        claimed[5] = Result(actionsSpent: 1, stars: 3, trace: [], verified: false)
        let saved: Progress = try Self.progress(claimed, frontier: 90)
        let checked: (progress: Progress, dropped: Int) = Reconciliation.reconcile(saved)
        #expect(checked.dropped == 1 && checked.progress.solved[4] == nil && checked.progress.solved[5] != nil)
        #expect(checked.progress.frontier == 90)
        // A traced but unverified result is still checked: an honest trace stays, an edited one goes.
        var unflagged: [Int: Result] = [:]
        let honest: Result = try Self.honest(7)
        unflagged[7] = Result(actionsSpent: honest.actionsSpent, stars: honest.stars, trace: honest.trace,
                              verified: false)
        unflagged[8] = Result(actionsSpent: 1, stars: 3, trace: [.run], verified: false)
        let mixed: (progress: Progress, dropped: Int) = Reconciliation.reconcile(try Self.progress(unflagged,
                                                                                                   frontier: 9))
        #expect(mixed.dropped == 1 && mixed.progress.solved[7] != nil && mixed.progress.solved[8] == nil)
        #expect(mixed.progress.frontier == 9)
        #expect(!Reconciliation.verifies(level: 0, result: try Self.honest(1)))
        #expect(!Reconciliation.verifies(level: 101, result: try Self.honest(1)))
        #expect(Reconciliation.maxTraceLength == 64)
    }

    // MARK: Net trace

    @Test func netTraceDropsUndoneActionsAndRestoresRedoneOnes() throws {
        let number: Int = 42
        let witness: [Action] = try Self.witnessTrace(number)
        try #require(witness.count >= 3)
        var play: Play = try Self.fresh(number)
        // A detour action (the witness's first action, so the kernel accepts it) undone, redone and undone again, then
        // the witness with an undo and redo of its first step.
        let detour: Action = witness[0]
        try play.apply(detour, expecting: play.fingerprint)
        try play.undo()
        try play.redo()
        try play.undo()
        try play.apply(witness[0], expecting: play.fingerprint)
        try play.undo()
        try play.redo()
        for index in 1..<(witness.count - 1) { try play.apply(witness[index], expecting: play.fingerprint) }
        // A failed run undone is left out: undo the last action (a minimal plan without it fails), run (fails), undo
        // the run, then apply the last action again and run.
        let last: Action = witness[witness.count - 2]
        try play.undo()
        try play.apply(.run, expecting: play.fingerprint)
        #expect(play.stage == .failed)
        try play.undo()
        try play.apply(last, expecting: play.fingerprint)
        try play.apply(.run, expecting: play.fingerprint)
        #expect(play.stage == .won)
        let net: [Action] = Reconciliation.netTrace(play.records)
        #expect(net == witness)
        // Two actions spent on top of the witness: the undone detour and the last action applied twice.
        #expect(Progress.actionsSpent(play) == Self.spends(witness) + 2)
        let replay: Play? = try Self.replayed(number, net)
        #expect(replay?.stage == .won && replay?.arrangement == play.arrangement)
        #expect(replay?.fingerprint == play.fingerprint)
        #expect(Reconciliation.verifies(level: number,
                                        result: try Self.result(number, trace: net,
                                                                actionsSpent: Progress.actionsSpent(play))))
        #expect(Reconciliation.netTrace([]) == [])
        // Event records alone give an empty trace.
        let begun: Play = try Self.fresh(1)
        #expect(Reconciliation.netTrace(begun.records) == [])
    }

    /// One random arrangement action for the seeded walks: a raise (3 in 10), a lower (2 in 10) or a spillway (1 in
    /// 10) on an editable cell, a rain (3 in 10) or a clearRain (1 in 10) on a rain cell; the kernel may refuse it.
    static func randomAction(_ editable: [Cell], _ rain: [Cell], _ random: inout SeededRandom) -> Action {
        let roll: Int = random.int(0...9)
        let cell: Cell = editable[random.int(0...(editable.count - 1))]
        let site: Cell = rain[random.int(0...(rain.count - 1))]
        switch roll {
        case 0, 1, 2: return .raise(cell)
        case 3, 4: return .lower(cell)
        case 5: return .spillway(cell)
        case 6, 7, 8: return .rain(site)
        default: return .clearRain(site)
        }
    }

    @Test func seededWalksAgreeWithAnIndependentNetList() throws {
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        let numbers: [Int] = [1, 12, 33, 58, 77, 99]
        for walk in 0..<200 {
            let number: Int = numbers[walk % numbers.count]
            let level: Level = try Core.generated(number: number).level
            let editable: [Cell] = level.editable
            let rain: [Cell] = Self.rainCells(level)
            var play: Play = try Self.fresh(number)
            // The independent net list: the effective moments as plain arrays.
            var net: [Action] = []
            var redo: [Action] = []
            for _ in 0..<12 {
                let choice: Int = random.int(0...9)
                if choice <= 4 {
                    let action: Action = Self.randomAction(editable, rain, &random)
                    do {
                        try play.apply(action, expecting: play.fingerprint)
                        net.append(action)
                        redo.removeAll()
                    } catch {
                        continue
                    }
                } else if choice <= 6 {
                    do {
                        try play.undo()
                        if let last = net.popLast() { redo.append(last) }
                    } catch {
                        continue
                    }
                } else if choice <= 8 {
                    do {
                        try play.redo()
                        if let again = redo.popLast() { net.append(again) }
                    } catch {
                        continue
                    }
                } else {
                    do {
                        try play.apply(.run, expecting: play.fingerprint)
                        net.append(.run)
                        redo.removeAll()
                    } catch {
                        continue
                    }
                }
            }
            let computed: [Action] = Reconciliation.netTrace(play.records)
            #expect(computed == net, "walk \(walk)")
            let replay: Play? = try Self.replayed(number, computed)
            #expect(replay?.fingerprint == play.fingerprint, "walk \(walk)")
            #expect(replay?.stage == play.stage && replay?.actionsSpent == play.actionsSpent)
            #expect(Self.spends(computed) <= Progress.actionsSpent(play))
        }
    }
}
