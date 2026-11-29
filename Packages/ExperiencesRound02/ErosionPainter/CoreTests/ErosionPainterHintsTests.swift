// ErosionPainterHintsTests — feature 525 (R02-G23-05) T-R02G2305-002 (FR-R02G2305-002, 003, 009; SC-R02G2305-002,
// 003; clarifications Q1, Q5; research R1 … R3). Hints and failure explanations of Erosion Painter. The 100 certified
// levels and their certified plans are read from the stored witnesses
// (docs/games/erosion-painter/levels/NNN.witness.json: the level's stored form and the solver's plan, then the run;
// byte-identical to the regenerated witnesses by `ErosionPainterCatalogTests`), once per test process; levels 1 … 3
// are compared with `ErosionPainterExperienceCore.generated(number:)`.
//
// Per band of 20 levels: the hint plan from every opening is the certified witness; the level 1, 2 and 3 texts of the
// first hint match texts written here; following exact (level 3) hints, re-asked after every action, then the hinted
// run wins spending exactly the witness's actions within the budget, and no hint changes the play. 200 seeded reachable
// states (seed 2_525 plus the group, 8 × 25: 0 … 4 random legal moves from a random certified opening, sometimes one
// undone) get a hint the kernel accepts (the run only when the arrangement already wins; stuck only when an independent
// brute force finds no win within min(actions left, 2)), the hint is the plan's first action and the plan then the run
// wins within the actions left, and no hint changes the play. 500 seeded failures (seed 2_525 + 100 plus the quarter, 4
// × 125: random legal moves from a certified opening, some undone and redone, then the run, some shown as a result,
// drawn until the run fails; every fifth failure aimed at one cause in turn by one move — or, failing that, two — from
// the opening, a witness prefix or the certified arrangement, the levels searched from the quarter's onwards until the
// cause appears) cover all four causes in every quarter and are explained with their true cell, epoch, heights, flows,
// targets and tolerances: the failure equals the one judged before the run, its values agree with the report and the
// level, and the text equals the one written here. Off the witness prefix (the certified arrangement or an opening,
// each followed by a legal move to an arrangement that is no prefix arrangement), an independent brute force over every
// arrangement reachable within min(actions left, 2) decides whether a win exists and its shortest length; the plan
// exists exactly then, has that length, wins through the kernel and does not change the play; from the certified
// arrangement plus one off move a plan always exists (10 groups of 10 levels); the search equals a reference search on
// the puzzle contract (same sequence, same work) and a work bound below the arrangements it judges returns nil. Hand
// cases check the stages, the stuck text with no action left, the summed-edit prefix rule, the hint texts and every
// failure wording. No clock; deterministic, explicit types, plain loops (CI type-check rule).
import Foundation
import Testing
import VisualCoreSimulation
@testable import ErosionPainterCore

/// The repository's witness directory, found from this file (five levels up: CoreTests, ErosionPainter, the package,
/// Packages).
private let hintWitnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/erosion-painter/levels", isDirectory: true)

/// The parts of a stored witness these tests use: the manifest number, the level and the plan (then the run).
fileprivate struct HintWitness: Decodable {
    /// The manifest number.
    let number: Int
    /// The certified level (decoded under the level's own rules).
    let level: ErosionPainterLevel
    /// The solver's plan, then `run`.
    let actions: [ErosionPainterAction]
}

/// A certified level with its plan's arrangement actions.
fileprivate struct HintCertified: Sendable {
    /// The manifest number.
    let number: Int
    /// The level.
    let level: ErosionPainterLevel
    /// The plan's arrangement actions, without the run.
    let changes: [ErosionPainterAction]
}

/// The certified level `number` read from its stored witness.
private func readCertified(_ number: Int) throws -> HintCertified {
    let name: String = String(format: "%03d.witness.json", number)
    let data: Data = try Data(contentsOf: hintWitnessDirectory.appendingPathComponent(name))
    let witness: HintWitness = try JSONDecoder().decode(HintWitness.self, from: data)
    var changes: [ErosionPainterAction] = []
    for action in witness.actions where action != .run { changes.append(action) }
    return HintCertified(number: witness.number, level: witness.level, changes: changes)
}

/// The 100 certified levels in manifest order, read once per process.
private let hintCatalog: Result<[HintCertified], any Error> = Result {
    var result: [HintCertified] = []
    for number in 1...100 { result.append(try readCertified(number)) }
    return result
}

/// The 100 certified levels in manifest order.
private func hintLevels() throws -> [HintCertified] { try hintCatalog.get() }

/// The opening play of `level`: begun, past its tutorial.
private func hintOpening(_ level: ErosionPainterLevel) throws -> ErosionPainterPlay {
    var play: ErosionPainterPlay = ErosionPainterPlay(level: level)
    try play.handle(.begin)
    if play.stage == .tutorial { try play.handle(.dismissTutorial) }
    return play
}

/// The board part of `cell`, written here: a column below W / 2 is left, a row below H / 2 upper.
private func expectedQuadrant(_ cell: ErosionPainterCell, level: ErosionPainterLevel) -> String {
    let upper: Bool = Double(cell.row) < Double(level.height) / 2.0
    let left: Bool = Double(cell.column) < Double(level.width) / 2.0
    return "in the " + (upper ? "upper" : "lower") + " " + (left ? "left" : "right")
}

/// The texts of a raise, lower, spillway, rain or clearRain hint at levels 1, 2 and 3 on `level`, written here
/// independently of the hint engine; empty for the run.
private func expectedHintTexts(_ action: ErosionPainterAction, level: ErosionPainterLevel) -> [String] {
    let words: String
    let cell: ErosionPainterCell
    switch action {
    case .raise(let c):
        words = "Raise the ground"
        cell = c
    case .lower(let c):
        words = "Lower the ground"
        cell = c
    case .spillway(let c):
        words = "Cut a spillway"
        cell = c
    case .rain(let c):
        words = "Place a rain cloud"
        cell = c
    case .clearRain(let c):
        words = "Clear a rain cloud"
        cell = c
    case .run:
        return []
    }
    return [words, words + " " + expectedQuadrant(cell, level: level),
            words + " at (\(cell.column), \(cell.row))"]
}

/// A number grouped in threes with spaces, written here.
private func expectedGrouped(_ value: Int) -> String {
    let digits: [Character] = Array(String(abs(value)))
    var out: String = ""
    for index in digits.indices {
        if index > 0 && (digits.count - index) % 3 == 0 { out += " " }
        out.append(digits[index])
    }
    return value < 0 ? "−" + out : out
}

/// The compass name of `direction`, written here.
private func expectedCompass(_ direction: ErosionPainterDirection) -> String {
    switch direction {
    case .north: return "north"
    case .east: return "east"
    case .south: return "south"
    case .west: return "west"
    }
}

/// The words of `drain`, written here.
private func expectedDrain(_ drain: ErosionPainterDrain) -> String {
    switch drain {
    case .toward(let direction): return "drains " + expectedCompass(direction)
    case .outlet(let index): return "drains off the land at outlet \(index + 1)"
    case .pit: return "pools here"
    }
}

/// The explanation of `failure`, written here independently of the explanation and of the level's words.
private func expectedExplanation(_ failure: ErosionPainterFailure) -> String {
    let sentence: String
    switch failure {
    case let .flood(epoch, cell, flow):
        sentence = "Flood basin (\(cell.column), \(cell.row)) floods with flow \(expectedGrouped(flow)) on epoch "
            + "\(epoch)."
    case let .ridge(epoch, cell, height, guardHeight):
        sentence = "Ridge (\(cell.column), \(cell.row)) worn to \(expectedGrouped(height)), below its guard "
            + "\(expectedGrouped(guardHeight)), on epoch \(epoch)."
    case let .drainage(cell, drain, target, mismatches, tolerance):
        let count: String = mismatches == 1 ? "1 canyon cell" : "\(mismatches) canyon cells"
        sentence = "Canyon (\(cell.column), \(cell.row)) " + expectedDrain(drain) + " instead of draining "
            + expectedCompass(target) + "; " + count + " off the target drainage, tolerance \(tolerance)."
    case let .depth(cell, height, target, tolerance):
        sentence = "Canyon (\(cell.column), \(cell.row)) depth \(expectedGrouped(height)) of target "
            + "\(expectedGrouped(target)), tolerance \(tolerance)."
    }
    return sentence + " Undo the last action or retry the level."
}

/// The problems of `failure` against the report of the arrangement it was judged on and the level (empty: every value
/// is true): the failing epoch is the last one run, the cell is the level's basin cell, ridge or canyon cell, and the
/// flows, heights, drains, targets, counts and tolerances are the report's and the level's.
private func untrueValues(_ failure: ErosionPainterFailure, report: ErosionPainterReport,
                          level: ErosionPainterLevel) -> [String] {
    var problems: [String] = []
    switch failure {
    case let .flood(epoch, cell, flow):
        if !level.basin.contains(cell) { problems.append("flood cell not in the basin") }
        if epoch != report.epochs.count || epoch < 1 { problems.append("flood epoch \(epoch)") }
        if let last = report.epochs.last {
            if last.index != epoch { problems.append("flood epoch index") }
            if last.flow[cell.row][cell.column] != flow || flow <= 0 { problems.append("flood flow \(flow)") }
            if last.drains[cell.row][cell.column] != .pit { problems.append("flood cell not a pit") }
        }
    case let .ridge(epoch, cell, height, guardHeight):
        var guarded: Int? = nil
        for ridge in level.ridges where ridge.cell == cell { guarded = ridge.guardHeight }
        if guarded != guardHeight { problems.append("ridge guard \(guardHeight)") }
        if epoch != report.epochs.count || epoch < 1 { problems.append("ridge epoch \(epoch)") }
        if report.finalHeights[cell.row][cell.column] != height { problems.append("ridge height \(height)") }
        if height >= guardHeight { problems.append("ridge not below its guard") }
    case let .drainage(cell, drain, target, mismatches, tolerance):
        var count: Int = 0
        var first: ErosionPainterCanyonCell? = nil
        for canyon in level.canyon
            where report.finalDrains[canyon.cell.row][canyon.cell.column] != .toward(canyon.drain) {
            count += 1
            if first == nil { first = canyon }
        }
        if first?.cell != cell { problems.append("drainage cell") }
        if first?.drain != target { problems.append("drainage target") }
        if report.finalDrains[cell.row][cell.column] != drain { problems.append("drainage drain") }
        if count != mismatches { problems.append("drainage mismatches \(mismatches) of \(count)") }
        if tolerance != level.drainageTolerance || mismatches <= tolerance { problems.append("drainage tolerance") }
        if report.epochs.count != level.epochs { problems.append("drainage before the last epoch") }
    case let .depth(cell, height, target, tolerance):
        var first: ErosionPainterCanyonCell? = nil
        for canyon in level.canyon where first == nil {
            let value: Int = report.finalHeights[canyon.cell.row][canyon.cell.column]
            if abs(value - canyon.targetHeight) > level.depthTolerance { first = canyon }
        }
        if first?.cell != cell { problems.append("depth cell") }
        if first?.targetHeight != target { problems.append("depth target") }
        if report.finalHeights[cell.row][cell.column] != height { problems.append("depth height") }
        if tolerance != level.depthTolerance || abs(height - target) <= tolerance { problems.append("depth tolerance") }
        if report.epochs.count != level.epochs { problems.append("depth before the last epoch") }
    }
    return problems
}

/// The legal moves of `play` (the puzzle contract's, in its order).
private func legalMoves(_ play: ErosionPainterPlay) -> [ErosionPainterAction] {
    let position: ErosionPainterPuzzle.Position =
        ErosionPainterPuzzle.Position(arrangement: play.arrangement, actionsSpent: play.actionsSpent)
    return ErosionPainterPuzzle(level: play.level).moves(in: position)
}

/// Applies a random legal move to `play`; false when none is legal.
private func applyRandomMove(_ play: inout ErosionPainterPlay, _ random: inout SeededRandom) throws -> Bool {
    let moves: [ErosionPainterAction] = legalMoves(play)
    guard !moves.isEmpty else { return false }
    try play.apply(moves[random.int(0...(moves.count - 1))], expecting: play.fingerprint)
    return true
}

/// Every arrangement action of `level`, legal or not, written here: a raise, a lower, a spillway, a rain and a clear
/// on every board cell.
private func bruteCandidates(_ level: ErosionPainterLevel) -> [ErosionPainterAction] {
    var result: [ErosionPainterAction] = []
    for row in 0..<level.height {
        for column in 0..<level.width {
            let cell: ErosionPainterCell = ErosionPainterCell(column: column, row: row)
            result.append(.raise(cell))
            result.append(.lower(cell))
            result.append(.spillway(cell))
            result.append(.rain(cell))
            result.append(.clearRain(cell))
        }
    }
    return result
}

/// The independent brute force: every arrangement reachable from `arrangement` within min(`actionsLeft`, 2) actions
/// the kernel accepts, judged with the full report; the length of the shortest winning sequence (nil: none).
private func bruteShortest(_ level: ErosionPainterLevel, from arrangement: ErosionPainterArrangement,
                           actionsLeft: Int) -> Int? {
    let cap: Int = min(2, actionsLeft)
    guard cap >= 1 else { return nil }
    let candidates: [ErosionPainterAction] = bruteCandidates(level)
    var reached: Set<ErosionPainterArrangement> = [arrangement]
    var firsts: [ErosionPainterArrangement] = []
    var found: Bool = false
    for action in candidates {
        guard let next = try? ErosionPainterPlay.changed(level, arrangement, by: action) else { continue }
        firsts.append(next)
        if reached.contains(next) { continue }
        reached.insert(next)
        if !found && ErosionPainterErosion.report(level, arrangement: next).wins { found = true }
    }
    if found { return 1 }
    guard cap >= 2 else { return nil }
    for middle in firsts {
        for action in candidates {
            guard let next = try? ErosionPainterPlay.changed(level, middle, by: action) else { continue }
            if reached.contains(next) { continue }
            reached.insert(next)
            if ErosionPainterErosion.report(level, arrangement: next).wins { return 2 }
        }
    }
    return nil
}

/// The search of clarification Q1 written here on the puzzle contract (`moves(in:)`, `apply(_:to:)` and
/// `isSolved(_:)`): the first winning sequence of one, else two, legal moves within min(actions left, 2), each new
/// arrangement judged once (the current one never), and the arrangements judged; no bound.
private func referenceSearch(_ play: ErosionPainterPlay) -> (actions: [ErosionPainterAction]?, work: Int) {
    let puzzle: ErosionPainterPuzzle = ErosionPainterPuzzle(level: play.level)
    let current: ErosionPainterPuzzle.Position =
        ErosionPainterPuzzle.Position(arrangement: play.arrangement, actionsSpent: play.actionsSpent)
    var seen: Set<ErosionPainterArrangement> = [play.arrangement]
    var work: Int = 0
    if play.actionsLeft < 1 { return (nil, 0) }
    let firsts: [ErosionPainterAction] = puzzle.moves(in: current)
    for first in firsts {
        guard let next = puzzle.apply(first, to: current), !seen.contains(next.arrangement) else { continue }
        seen.insert(next.arrangement)
        work += 1
        if puzzle.isSolved(next) { return ([first], work) }
    }
    if play.actionsLeft < 2 { return (nil, work) }
    for first in firsts {
        guard let middle = puzzle.apply(first, to: current) else { continue }
        for second in puzzle.moves(in: middle) {
            guard let next = puzzle.apply(second, to: middle), !seen.contains(next.arrangement) else { continue }
            seen.insert(next.arrangement)
            work += 1
            if puzzle.isSolved(next) { return ([first, second], work) }
        }
    }
    return (nil, work)
}

/// The arrangements after the first k of `certified`'s actions, k = 0 … m, written here by playing them.
private func prefixArrangements(_ certified: HintCertified) throws -> [ErosionPainterArrangement] {
    var play: ErosionPainterPlay = try hintOpening(certified.level)
    var result: [ErosionPainterArrangement] = [play.arrangement]
    for action in certified.changes {
        try play.apply(action, expecting: play.fingerprint)
        result.append(play.arrangement)
    }
    return result
}

/// The play of `certified` brought to the arrangement after its first `k` witness actions.
private func playAtPrefix(_ certified: HintCertified, _ k: Int) throws -> ErosionPainterPlay {
    var play: ErosionPainterPlay = try hintOpening(certified.level)
    for index in 0..<k { try play.apply(certified.changes[index], expecting: play.fingerprint) }
    return play
}

/// A random legal move of `play` to an arrangement that is none of `prefixes` and does not win, or nil.
private func offMove(_ play: ErosionPainterPlay, prefixes: [ErosionPainterArrangement],
                     _ random: inout SeededRandom) -> ErosionPainterAction? {
    var off: [ErosionPainterAction] = []
    for move in legalMoves(play) {
        guard let next = try? ErosionPainterPlay.changed(play.level, play.arrangement, by: move) else { continue }
        if prefixes.contains(next) { continue }
        if ErosionPainterErosion.report(play.level, arrangement: next).wins { continue }
        off.append(move)
    }
    guard !off.isEmpty else { return nil }
    return off[random.int(0...(off.count - 1))]
}

/// Follows exact (level 3) hints from `start` until the play ends, running the erosion when hinted; the problems found
/// (empty: won, every hinted action accepted, every text as written here, the play unchanged by every hint) and the
/// actions spent following them.
private func followHints(_ start: ErosionPainterPlay, certified: [ErosionPainterAction]?,
                         label: String) -> (problems: [String], spent: Int) {
    var play: ErosionPainterPlay = start
    let spentBefore: Int = play.actionsSpent
    for _ in 0..<30 {
        if play.stage == .won { return ([], play.actionsSpent - spentBefore) }
        let before: ErosionPainterPlay = play
        guard let hint = ErosionPainterHints.hint(level: 3, play: play, certified: certified) else {
            return (["\(label): no hint in \(play.stage)"], play.actionsSpent - spentBefore)
        }
        guard play == before else { return (["\(label): the hint changed the play"], play.actionsSpent - spentBefore) }
        guard let action = hint.action else {
            return (["\(label): \(hint.kind) with \(play.actionsLeft) actions left"], play.actionsSpent - spentBefore)
        }
        if action == .run {
            if hint.text != ErosionPainterHint.runText || !play.report.wins {
                return (["\(label): run hint \(hint.text)"], play.actionsSpent - spentBefore)
            }
        } else {
            let texts: [String] = expectedHintTexts(action, level: play.level)
            if texts.count != 3 || hint.text != texts[2] {
                return (["\(label): text \(hint.text)"], play.actionsSpent - spentBefore)
            }
        }
        do {
            try play.apply(action, expecting: play.fingerprint)
        } catch {
            return (["\(label): hinted \(action) refused: \(error)"], play.actionsSpent - spentBefore)
        }
    }
    if play.stage == .won { return ([], play.actionsSpent - spentBefore) }
    return (["\(label): not won after following hints (\(play.stage))"], play.actionsSpent - spentBefore)
}

/// The failure codes in the order the aimed draws use them.
private let hintCauseCodes: [String] = ["flood", "ridge", "drainage", "depth"]

/// A spot of the catalog where one legal move fails with a cause: the level (0-based index), the witness prefix k
/// (0: the opening, m: the certified arrangement), the cause and the moves that fail with it.
fileprivate struct AimedSpot: Sendable {
    /// The level's 0-based index in manifest order.
    let levelIndex: Int
    /// The witness prefix the move starts from.
    let prefix: Int
    /// The failure code.
    let cause: String
    /// The legal moves from that prefix whose arrangement fails with the cause, in the puzzle contract's order.
    let moves: [ErosionPainterAction]
}

/// Every spot of the catalog (one legal move from the opening, a witness prefix or the certified arrangement, judged
/// with the lean judge, a fast equal of the report's verdict), computed once per process.
private let aimedSpots: Result<[AimedSpot], any Error> = Result {
    let levels: [HintCertified] = try hintLevels()
    var result: [AimedSpot] = []
    for index in levels.indices {
        let certified: HintCertified = levels[index]
        let level: ErosionPainterLevel = certified.level
        let puzzle: ErosionPainterPuzzle = ErosionPainterPuzzle(level: level)
        var arrangement: ErosionPainterArrangement = level.start
        for k in 0...certified.changes.count {
            if k > 0 { arrangement = try ErosionPainterPlay.changed(level, arrangement, by: certified.changes[k - 1]) }
            let position: ErosionPainterPuzzle.Position =
                ErosionPainterPuzzle.Position(arrangement: arrangement, actionsSpent: k)
            var byCause: [String: [ErosionPainterAction]] = [:]
            for move in puzzle.moves(in: position) {
                let next: ErosionPainterArrangement = try ErosionPainterPlay.changed(level, arrangement, by: move)
                guard let code = ErosionPainterJudge.outcome(level, arrangement: next).failure?.code else { continue }
                byCause[code, default: []].append(move)
            }
            for code in hintCauseCodes {
                guard let moves = byCause[code] else { continue }
                result.append(AimedSpot(levelIndex: index, prefix: k, cause: code, moves: moves))
            }
        }
    }
    return result
}

/// The legal moves of `play` whose arrangement fails with `cause` (by the lean judge).
private func aimedMoves(_ play: ErosionPainterPlay, cause: String) -> [ErosionPainterAction] {
    var aimed: [ErosionPainterAction] = []
    for move in legalMoves(play) {
        guard let next = try? ErosionPainterPlay.changed(play.level, play.arrangement, by: move) else { continue }
        if ErosionPainterJudge.outcome(play.level, arrangement: next).failure?.code == cause { aimed.append(move) }
    }
    return aimed
}

/// A play of the catalog brought to an arrangement that fails with `cause`, the levels searched from `startIndex`
/// (0-based, wrapping over the catalog): one aimed move from the opening, a witness prefix or the certified
/// arrangement of the first level that has one, else two moves from an opening; nil when no level has either.
private func aimedPlay(_ levels: [HintCertified], cause: String, startIndex: Int,
                       _ random: inout SeededRandom) throws -> ErosionPainterPlay? {
    let spots: [AimedSpot] = try aimedSpots.get()
    for offset in 0..<levels.count {
        let index: Int = (startIndex + offset) % levels.count
        for spot in spots where spot.levelIndex == index && spot.cause == cause {
            var play: ErosionPainterPlay = try playAtPrefix(levels[index], spot.prefix)
            try play.apply(spot.moves[random.int(0...(spot.moves.count - 1))], expecting: play.fingerprint)
            return play
        }
    }
    for offset in 0..<levels.count {
        let opening: ErosionPainterPlay = try hintOpening(levels[(startIndex + offset) % levels.count].level)
        for first in legalMoves(opening) {
            var play: ErosionPainterPlay = opening
            try play.apply(first, expecting: play.fingerprint)
            let aimed: [ErosionPainterAction] = aimedMoves(play, cause: cause)
            if aimed.isEmpty { continue }
            try play.apply(aimed[random.int(0...(aimed.count - 1))], expecting: play.fingerprint)
            return play
        }
    }
    return nil
}

@Suite struct ErosionPainterHintsTests {
    /// The seed of this feature's draws.
    static let seed: UInt64 = 2_525

    // MARK: Certified plans

    @Test func storedWitnessesAreTheCertifiedPlansOfLevels1To3() throws {
        for number in 1...3 {
            let generated: ErosionPainterGeneratedLevel = try ErosionPainterExperienceCore.generated(number: number)
            let stored: HintCertified = try hintLevels()[number - 1]
            #expect(stored.number == number)
            #expect(stored.level == generated.level, "level \(number)")
            var changes: [ErosionPainterAction] = []
            for action in generated.solution.actions where action != .run { changes.append(action) }
            #expect(stored.changes == changes, "level \(number)")
            #expect(generated.solution.actions.last == .run)
        }
    }

    // MARK: Exact hints from every opening

    /// Exact hints from every opening of band `band` (levels 20 · band + 1 … 20 · band + 20) replay the certified
    /// witness and win within the certified count.
    @Test(arguments: [0, 1, 2, 3, 4])
    func exactHintsFromTheOpeningWin(band: Int) throws {
        let all: [HintCertified] = try hintLevels()
        #expect(all.count == 100)
        for certified in all[(band * 20)..<(band * 20 + 20)] {
            let number: Int = certified.number
            let opening: ErosionPainterPlay = try hintOpening(certified.level)
            let plan: ErosionPainterHintPlan? = ErosionPainterHints.plan(opening, certified: certified.changes)
            #expect(plan == ErosionPainterHintPlan(actions: certified.changes), "level \(number): plan")
            #expect(certified.changes.count >= 1 && certified.changes.count <= 4, "level \(number): witness length")
            guard let first = certified.changes.first else { continue }
            let texts: [String] = expectedHintTexts(first, level: certified.level)
            for hintLevel in 1...3 {
                let hint: ErosionPainterHint? =
                    ErosionPainterHints.hint(level: hintLevel, play: opening, certified: certified.changes)
                #expect(hint?.level == hintLevel, "level \(number)")
                #expect(hint?.action == first, "level \(number)")
                #expect(hint?.kind == ErosionPainterHint.kind(of: first), "level \(number)")
                #expect(hint?.text == texts[hintLevel - 1], "level \(number) hint level \(hintLevel)")
            }
            let followed: (problems: [String], spent: Int) =
                followHints(opening, certified: certified.changes, label: "level \(number)")
            #expect(followed.problems.isEmpty, "\(followed.problems)")
            #expect(followed.spent == certified.changes.count, "level \(number): spent \(followed.spent)")
            #expect(followed.spent <= certified.level.budget, "level \(number)")
        }
    }

    // MARK: Seeded reachable states

    /// 25 seeded reachable states of group `group` (seed 2_525 + group): every hint is accepted by the kernel.
    @Test(arguments: [0, 1, 2, 3, 4, 5, 6, 7])
    func hintsOfReachableStatesAreAccepted(group: Int) throws {
        let all: [HintCertified] = try hintLevels()
        var random: SeededRandom = SeededRandom(seed: Self.seed + UInt64(group))
        for index in 0..<25 {
            let certified: HintCertified = all[random.int(0...99)]
            let label: String = "group \(group) state \(index) level \(certified.number)"
            var play: ErosionPainterPlay = try hintOpening(certified.level)
            let steps: Int = random.int(0...4)
            for _ in 0..<steps {
                if !(try applyRandomMove(&play, &random)) { break }
            }
            if play.canUndo && random.int(0...3) == 0 { try play.undo() }
            let before: ErosionPainterPlay = play
            let hintLevel: Int = random.int(1...3)
            guard let hint = ErosionPainterHints.hint(level: hintLevel, play: play, certified: certified.changes) else {
                Issue.record("\(label): no hint while playing")
                continue
            }
            #expect(play == before, "\(label): the hint changed the play")
            switch hint.kind {
            case .run:
                #expect(play.report.wins, "\(label): run hinted on a losing arrangement")
                #expect(hint.text == ErosionPainterHint.runText, "\(label)")
                var running: ErosionPainterPlay = play
                try running.apply(.run, expecting: running.fingerprint)
                #expect(running.stage == .won, "\(label)")
            case .stuck:
                #expect(hint.action == nil && hint.text == ErosionPainterHint.stuckText, "\(label)")
                let brute: Int? = bruteShortest(play.level, from: play.arrangement, actionsLeft: play.actionsLeft)
                #expect(brute == nil, "\(label): stuck, yet a win in \(brute ?? 0)")
            case .retry:
                Issue.record("\(label): retry while playing")
            case .raise, .lower, .spillway, .rain, .clearRain:
                guard let action = hint.action else {
                    Issue.record("\(label): no action")
                    continue
                }
                #expect(hint.text == expectedHintTexts(action, level: play.level)[hintLevel - 1], "\(label)")
                guard let plan = ErosionPainterHints.plan(play, certified: certified.changes) else {
                    Issue.record("\(label): no plan behind the hint")
                    continue
                }
                #expect(plan.actions.first == action, "\(label)")
                #expect(plan.actions.count <= play.actionsLeft, "\(label)")
                var following: ErosionPainterPlay = play
                do {
                    for step in plan.actions { try following.apply(step, expecting: following.fingerprint) }
                    try following.apply(.run, expecting: following.fingerprint)
                } catch {
                    Issue.record("\(label): plan refused: \(error)")
                }
                #expect(following.stage == .won, "\(label): plan did not win")
            }
            #expect(play == before, "\(label): the play changed")
        }
    }

    // MARK: Seeded failures

    /// 125 seeded failures of quarter `quarter` (seed 2_525 + 100 + quarter) cover all four causes and are explained
    /// with their true values.
    @Test(arguments: [0, 1, 2, 3])
    func failuresAreExplainedWithTrueValues(quarter: Int) throws {
        let all: [HintCertified] = try hintLevels()
        var random: SeededRandom = SeededRandom(seed: Self.seed + 100 + UInt64(quarter))
        var causes: Set<String> = []
        var explained: Int = 0
        for index in 0..<125 {
            var failing: ErosionPainterPlay? = nil
            if index % 5 == 4 {
                let cause: String = hintCauseCodes[(index / 5) % 4]
                failing = try aimedPlay(all, cause: cause, startIndex: quarter * 25 + (index / 5) % 25, &random)
                #expect(failing != nil, "quarter \(quarter): no level fails with \(cause)")
            } else {
                for _ in 0..<60 {
                    let certified: HintCertified = all[quarter * 25 + random.int(0...24)]
                    var play: ErosionPainterPlay = try hintOpening(certified.level)
                    let steps: Int = random.int(1...4)
                    for _ in 0..<steps {
                        if !(try applyRandomMove(&play, &random)) { break }
                    }
                    if play.canUndo && random.int(0...3) == 0 {
                        try play.undo()
                        if random.int(0...1) == 0 { try play.redo() }
                    }
                    if !play.report.wins {
                        failing = play
                        break
                    }
                }
            }
            guard var play = failing else {
                Issue.record("quarter \(quarter) failure \(index): none drawn")
                continue
            }
            let judged: ErosionPainterReport = ErosionPainterErosion.report(play.level, arrangement: play.arrangement)
            try play.apply(.run, expecting: play.fingerprint)
            if random.int(0...2) == 0 { try play.handle(.showResult) }
            let label: String = "quarter \(quarter) failure \(index)"
            guard let failure = play.failure, let expected = judged.failure else {
                Issue.record("\(label): no failure (\(play.stage))")
                continue
            }
            #expect(failure == expected, "\(label)")
            let problems: [String] = untrueValues(failure, report: judged, level: play.level)
            #expect(problems.isEmpty, "\(label): \(problems)")
            let explanation: ErosionPainterFailureExplanation? = ErosionPainterFailureExplanation(play: play)
            #expect(explanation?.failure == failure, "\(label)")
            #expect(explanation?.text == expectedExplanation(failure), "\(label): \(explanation?.text ?? "nil")")
            let before: ErosionPainterPlay = play
            let hint: ErosionPainterHint? =
                ErosionPainterHints.hint(level: random.int(1...3), play: play, certified: nil)
            #expect(hint?.kind == .retry && hint?.action == nil, "\(label)")
            #expect(hint?.text == ErosionPainterHint.failedText, "\(label)")
            #expect(play == before, "\(label): the hint changed the play")
            causes.insert(failure.code)
            explained += 1
        }
        #expect(explained == 125)
        #expect(causes == Set(hintCauseCodes), "quarter \(quarter): causes \(causes.sorted())")
    }

    // MARK: Off the witness prefix

    /// From the certified arrangement and from the opening of every level of group `group` (levels 10 · group + 1 … 10
    /// · group + 10), each followed by a legal move off the witness prefix: the plan exists exactly when a brute force
    /// finds a win within min(actions left, 2), with that length; it wins through the kernel; the search equals the
    /// reference search; a work bound below its work returns nil.
    @Test(arguments: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9])
    func searchOffTheWitnessPrefixFindsTheShortestWin(group: Int) throws {
        let all: [HintCertified] = try hintLevels()
        var random: SeededRandom = SeededRandom(seed: Self.seed + 200 + UInt64(group))
        var bounded: Int = 0
        var checked: Int = 0
        for certified in all[(group * 10)..<(group * 10 + 10)] {
            let prefixes: [ErosionPainterArrangement] = try prefixArrangements(certified)
            for base in [certified.changes.count, 0] {
                var play: ErosionPainterPlay = try playAtPrefix(certified, base)
                let label: String = "level \(certified.number) from prefix \(base)"
                // From a certified arrangement every legal move may win or return to a prefix: then nothing to check.
                guard let move = offMove(play, prefixes: prefixes, &random) else {
                    #expect(base != 0, "\(label): no off move from the opening")
                    continue
                }
                checked += 1
                try play.apply(move, expecting: play.fingerprint)
                #expect(ErosionPainterHints.remainingCertified(play.arrangement, level: play.level,
                                                               certified: certified.changes) == nil, "\(label)")
                let before: ErosionPainterPlay = play
                let plan: ErosionPainterHintPlan? = ErosionPainterHints.plan(play, certified: certified.changes)
                #expect(play == before, "\(label): the plan changed the play")
                let brute: Int? = bruteShortest(play.level, from: play.arrangement, actionsLeft: play.actionsLeft)
                if base == certified.changes.count { #expect(brute != nil, "\(label): no win near the certified") }
                #expect(plan?.actions.count == brute, "\(label): plan \(String(describing: plan)), brute \(brute ?? 0)")
                if let plan {
                    var following: ErosionPainterPlay = play
                    do {
                        for step in plan.actions { try following.apply(step, expecting: following.fingerprint) }
                        try following.apply(.run, expecting: following.fingerprint)
                    } catch {
                        Issue.record("\(label): plan refused: \(error)")
                    }
                    #expect(following.stage == .won, "\(label): plan did not win")
                }
                let searched: (plan: ErosionPainterHintPlan?, work: Int) =
                    ErosionPainterHints.search(play, workBound: ErosionPainterHints.workBound)
                let reference: (actions: [ErosionPainterAction]?, work: Int) = referenceSearch(play)
                #expect(searched.plan?.actions == reference.actions, "\(label): search sequence")
                #expect(searched.work == reference.work, "\(label): search work")
                #expect(searched.plan == plan, "\(label)")
                #expect(searched.work <= 756, "\(label): work \(searched.work)")
                if searched.work >= 1 {
                    let refused: ErosionPainterHintPlan? =
                        ErosionPainterHints.plan(play, certified: certified.changes, workBound: searched.work - 1)
                    #expect(refused == nil, "\(label): a bound below the work still found a plan")
                    #expect(ErosionPainterHints.search(play, workBound: searched.work - 1).work == searched.work - 1)
                    bounded += 1
                }
            }
        }
        #expect(checked >= 15, "group \(group): \(checked) states off the prefix")
        #expect(bounded >= 10)
    }

    // MARK: Hand cases

    @Test func stagesWithoutAHintAndTheRetryHint() throws {
        let all: [HintCertified] = try hintLevels()
        let tutorial: HintCertified = all[0]
        #expect(tutorial.level.tutorial)
        var loading: ErosionPainterPlay = ErosionPainterPlay(level: tutorial.level)
        #expect(ErosionPainterHints.hint(level: 1, play: loading, certified: tutorial.changes) == nil)
        #expect(ErosionPainterHints.plan(loading, certified: tutorial.changes) == nil)
        try loading.handle(.begin)
        #expect(loading.stage == .tutorial)
        #expect(ErosionPainterHints.hint(level: 2, play: loading, certified: tutorial.changes) == nil)
        var paused: ErosionPainterPlay = try hintOpening(tutorial.level)
        try paused.handle(.pause)
        #expect(ErosionPainterHints.hint(level: 3, play: paused, certified: tutorial.changes) == nil)
        var won: ErosionPainterPlay = try playAtPrefix(tutorial, tutorial.changes.count)
        let runHint: ErosionPainterHint? = ErosionPainterHints.hint(level: 2, play: won, certified: tutorial.changes)
        #expect(runHint?.kind == .run && runHint?.action == .run && runHint?.text == ErosionPainterHint.runText)
        #expect(ErosionPainterHints.plan(won, certified: tutorial.changes) == ErosionPainterHintPlan(actions: []))
        try won.apply(.run, expecting: won.fingerprint)
        #expect(won.stage == .won)
        #expect(ErosionPainterHints.hint(level: 1, play: won, certified: tutorial.changes) == nil)
        #expect(ErosionPainterFailureExplanation(play: won) == nil)
        try won.handle(.showResult)
        #expect(ErosionPainterHints.hint(level: 1, play: won, certified: tutorial.changes) == nil)
        #expect(ErosionPainterFailureExplanation(play: won) == nil)
        var failed: ErosionPainterPlay = try hintOpening(tutorial.level)
        #expect(ErosionPainterFailureExplanation(play: failed) == nil)
        try failed.apply(.run, expecting: failed.fingerprint)
        #expect(failed.stage == .failed)
        let retry: ErosionPainterHint? = ErosionPainterHints.hint(level: 9, play: failed, certified: nil)
        #expect(retry == ErosionPainterHint(level: 3, kind: .retry, action: nil,
                                            text: "Undo the last action or retry the level."))
        try failed.undo()
        #expect(failed.stage == .playing)
        #expect(ErosionPainterHints.hint(level: 1, play: failed, certified: tutorial.changes)?.action
            == tutorial.changes.first)
    }

    @Test func stuckWithNoActionLeft() throws {
        let all: [HintCertified] = try hintLevels()
        var found: Bool = false
        for certified in all {
            var play: ErosionPainterPlay = try hintOpening(certified.level)
            guard let cell = certified.level.editable.first else { continue }
            var ok: Bool = true
            while play.actionsLeft > 0 && ok {
                let up: Bool = play.arrangement.delta(at: cell) == 0
                do {
                    try play.apply(up ? .raise(cell) : .lower(cell), expecting: play.fingerprint)
                } catch {
                    ok = false
                }
            }
            guard ok, play.actionsLeft == 0, !play.report.wins else { continue }
            let hint: ErosionPainterHint? = ErosionPainterHints.hint(level: 3, play: play, certified: certified.changes)
            #expect(hint?.kind == .stuck && hint?.action == nil, "level \(certified.number)")
            #expect(hint?.text
                == "No way to win was found in the actions left: undo the last action or retry the level.")
            #expect(ErosionPainterHints.plan(play, certified: certified.changes) == nil)
            found = true
            break
        }
        #expect(found)
    }

    @Test func prefixRuleSumsEditsPerCell() throws {
        let all: [HintCertified] = try hintLevels()
        var checked: Int = 0
        for certified in all where certified.changes.count >= 2 {
            var play: ErosionPainterPlay = try playAtPrefix(certified, 1)
            // A raise then a lower of one editable cell returns to the same summed arrangement: still on the prefix.
            var detoured: Bool = false
            for cell in certified.level.editable {
                var trial: ErosionPainterPlay = play
                do {
                    try trial.apply(.raise(cell), expecting: trial.fingerprint)
                    try trial.apply(.lower(cell), expecting: trial.fingerprint)
                } catch {
                    continue
                }
                if trial.actionsLeft < certified.changes.count - 1 { continue }
                play = trial
                detoured = true
                break
            }
            guard detoured else { continue }
            let plan: ErosionPainterHintPlan? = ErosionPainterHints.plan(play, certified: certified.changes)
            #expect(plan == ErosionPainterHintPlan(actions: Array(certified.changes[1...])),
                    "level \(certified.number)")
            checked += 1
            if checked >= 10 { break }
        }
        #expect(checked >= 10)
        // A certified plan the kernel refuses carries no prefix; actions left below the remainder fall to the search.
        let first: HintCertified = all[0]
        let opening: ErosionPainterPlay = try hintOpening(first.level)
        let refused: [ErosionPainterAction] = [.clearRain(ErosionPainterCell(column: 0, row: 0))]
        #expect(ErosionPainterHints.remainingCertified(opening.arrangement, level: first.level,
                                                       certified: refused) == nil)
        #expect(ErosionPainterHints.remainingCertified(opening.arrangement, level: first.level,
                                                       certified: first.changes + [.run]) == first.changes)
    }

    @Test func hintTextsOfEveryKind() throws {
        let level: ErosionPainterLevel = try hintLevels()[40].level
        let corners: [ErosionPainterCell] = [
            ErosionPainterCell(column: 0, row: 0), ErosionPainterCell(column: level.width - 1, row: 0),
            ErosionPainterCell(column: 0, row: level.height - 1),
            ErosionPainterCell(column: level.width - 1, row: level.height - 1)
        ]
        let parts: [String] = ["in the upper left", "in the upper right", "in the lower left", "in the lower right"]
        for index in 0..<4 {
            let cell: ErosionPainterCell = corners[index]
            #expect(ErosionPainterHint.quadrantWords(cell, on: level) == parts[index])
            let actions: [ErosionPainterAction] = [.raise(cell), .lower(cell), .spillway(cell), .rain(cell),
                                                   .clearRain(cell)]
            for action in actions {
                let texts: [String] = expectedHintTexts(action, level: level)
                #expect(ErosionPainterHint.actionText(level: 0, action: action, on: level) == texts[0])
                #expect(ErosionPainterHint.actionText(level: 1, action: action, on: level) == texts[0])
                #expect(ErosionPainterHint.actionText(level: 2, action: action, on: level) == texts[1])
                #expect(ErosionPainterHint.actionText(level: 3, action: action, on: level) == texts[2])
                #expect(ErosionPainterHint.actionText(level: 7, action: action, on: level) == texts[2])
            }
        }
        #expect(ErosionPainterHint.actionText(level: 3, action: .run, on: level) == nil)
        let off: ErosionPainterCell = ErosionPainterCell(column: level.width, row: 0)
        #expect(ErosionPainterHint.actionText(level: 1, action: .raise(off), on: level) == nil)
        #expect(ErosionPainterHint.actionText(level: 2, action: .spillway(ErosionPainterCell(column: 1, row: 1)),
                                              on: level) == "Cut a spillway " + expectedQuadrant(
                                                ErosionPainterCell(column: 1, row: 1), level: level))
        #expect(ErosionPainterHint.actionText(level: 3, action: .rain(ErosionPainterCell(column: 3, row: 4)),
                                              on: level) == "Place a rain cloud at (3, 4)")
        #expect(ErosionPainterHint.kind(of: .clearRain(off)) == .clearRain)
        #expect(ErosionPainterHint.kind(of: .run) == .run)
        #expect(ErosionPainterHints.workBound == 2_000)
    }

    @Test func failureWordingOfEveryCause() throws {
        let level: ErosionPainterLevel = try hintLevels()[0].level
        let cell: ErosionPainterCell = ErosionPainterCell(column: 3, row: 4)
        let cases: [(ErosionPainterFailure, String)] = [
            (.flood(epoch: 5, cell: cell, flow: 12), "Flood basin (3, 4) floods with flow 12 on epoch 5."),
            (.flood(epoch: 1, cell: cell, flow: 1_234), "Flood basin (3, 4) floods with flow 1 234 on epoch 1."),
            (.ridge(epoch: 2, cell: cell, height: 7, guardHeight: 9),
             "Ridge (3, 4) worn to 7, below its guard 9, on epoch 2."),
            (.drainage(cell: cell, drain: .pit, target: .south, mismatches: 1, tolerance: 0),
             "Canyon (3, 4) pools here instead of draining south; 1 canyon cell off the target drainage, tolerance 0."),
            (.drainage(cell: cell, drain: .toward(.east), target: .west, mismatches: 3, tolerance: 2),
             "Canyon (3, 4) drains east instead of draining west; 3 canyon cells off the target drainage, "
                + "tolerance 2."),
            (.drainage(cell: cell, drain: .outlet(0), target: .north, mismatches: 2, tolerance: 1),
             "Canyon (3, 4) drains off the land at outlet 1 instead of draining north; 2 canyon cells off the target "
                + "drainage, tolerance 1."),
            (.depth(cell: cell, height: 14, target: 9, tolerance: 2),
             "Canyon (3, 4) depth 14 of target 9, tolerance 2.")
        ]
        for (failure, sentence) in cases {
            #expect(ErosionPainterFailureExplanation.sentence(failure, level: level) == sentence)
            #expect(expectedExplanation(failure) == sentence + " " + ErosionPainterFailureExplanation.advice)
        }
        #expect(ErosionPainterFailureExplanation.advice == "Undo the last action or retry the level.")
    }
}
