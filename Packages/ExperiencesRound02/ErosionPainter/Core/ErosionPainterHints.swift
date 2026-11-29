// ErosionPainterHints — feature 525 (R02-G23-05) T-R02G2305-002 (FR-R02G2305-002, 003, 009; SC-R02G2305-002, 003;
// clarifications Q1, Q5; research R1 … R3). Progressive hints computed from the current state of a play, and the
// plain-English explanation of a failed run of the erosion.
//
// While a play is `playing`, the plan is empty when the current arrangement already wins (the play's report wins).
// Otherwise, while the current arrangement equals the arrangement after the first k of the certified witness's
// arrangement actions (k = 0 … m − 1; edits summed per cell, clouds as a sorted set — the arrangement's own normal
// form, so the order of raises and lowers on one cell does not matter), each witness action applied with the kernel's
// check (`ErosionPainterPlay.changed`, the one `ErosionPainterPuzzle.apply` uses), and the actions left cover the
// remaining m − k, the plan is the remaining witness actions k + 1 … m. Exact hints from a level's start therefore
// replay its certified witness of 1 … 4 actions with no search at all. This is a prefix test on the summed
// arrangement, not feature 515's set test: a cell raised twice then lowered once is not on the way to a single raise
// of another cell.
//
// Otherwise a bounded breadth-first search from the current arrangement looks for a winning arrangement within
// min(actions left, 2) actions, an action being any legal move of `ErosionPainterPuzzle.moves(in:)` in its fixed order
// (raises, lowers and spillways on the editable cells ascending (row, column), rain on the rain sites ascending, clears
// of the placed clouds ascending). One action is tried before two. Each reached arrangement is judged with the lean
// judge `ErosionPainterJudge.outcome` (a fast equal of `ErosionPainterErosion.report`'s verdict; a report depends only
// on the arrangement); an arrangement already judged (or the current one) is not judged again, and the work is the
// number of arrangements judged, bounded at 2,000 (above any catalog level's two-action space: at most 6 editable
// cells, 4 rain sites and 5 clouds, 27 + 27 × 27 = 756). The plan is the first winning sequence found; nil when none is
// found within those actions or the bound would be exceeded.
//
// The first action of the plan is the hint: level 1 names the kind of change ("Raise the ground", "Lower the ground",
// "Cut a spillway", "Place a rain cloud" or "Clear a rain cloud"); level 2 adds where — the cell's part of the board
// ("in the upper left", "in the upper right", "in the lower left" or "in the lower right": a column below W / 2 is
// left, a row below H / 2 upper, rows counted from the top, compared exactly as 2 · column < W and 2 · row < H);
// level 3 the exact action (the level-1 words, then "at" and the level's words for the cell, "Raise the ground at
// (3, 4)"). With an empty plan the hint is the run ("The water carves the target canyon: run the erosion"); with no
// plan it is `stuck`. A failed play (or one in `result` after a failure) gets `retry`, the advice to undo or retry;
// loading, tutorial, paused, won and `result` after a win have no hint. Hints never change a play, are unlimited and do
// not affect stars; the hint level is presentation.
//
// The failure explanation is the level's own `failureDescription` (flood, ridge, drainage or depth with its cell,
// epoch, heights, flows, targets and tolerances, numbers grouped as the level groups them), its first letter
// capitalised, then ". " and "Undo the last action or retry the level.". Integers and strings only; no clock, no
// random source; work is counted, never measured. Modelled on `MyceliumArchitectHints` (feature 515).
import Foundation

/// The plan of a play from its current arrangement (clarification Q1): the certified witness's actions still to do, or
/// a shortest winning completion's raise, lower, spillway, rain and clearRain actions. The first action is the hint;
/// an empty plan means the current arrangement already wins.
public struct ErosionPainterHintPlan: Sendable, Equatable {
    /// The arrangement actions in order; the run is not part of it.
    public let actions: [ErosionPainterAction]

    /// A plan of the given actions (not checked).
    public init(actions: [ErosionPainterAction]) {
        self.actions = actions
    }
}

/// What a hint suggests (clarification Q1).
public enum ErosionPainterHintKind: String, Sendable, Codable {
    /// Raise the ground of an editable cell by 1.
    case raise
    /// Lower the ground of an editable cell by 1.
    case lower
    /// Cut a spillway (lower by 2) into an editable cell.
    case spillway
    /// Place a rain cloud.
    case rain
    /// Clear a placed rain cloud.
    case clearRain
    /// The water carves the target canyon: run the erosion.
    case run
    /// No way to win was found in the actions left: undo or retry.
    case stuck
    /// The run failed: undo or retry.
    case retry
}

/// One hint of a play (clarification Q1). The suggested action is the same at every level; only the text reveals more.
public struct ErosionPainterHint: Sendable, Equatable {
    /// The hint level, 1 … 3: 1 names the kind of change, 2 adds where, 3 the exact action.
    public let level: Int
    /// What the hint suggests.
    public let kind: ErosionPainterHintKind
    /// The suggested action: a raise, lower, spillway, rain or clearRain action, `.run` for `run`, nil for `stuck` and
    /// `retry`.
    public let action: ErosionPainterAction?
    /// The hint in plain English.
    public var text: String

    /// The text of the hint when the current arrangement already wins, at every level.
    public static let runText: String = "The water carves the target canyon: run the erosion"
    /// The text of a failed play's hint, at every level.
    public static let failedText: String = "Undo the last action or retry the level."
    /// The text shown when no way to win was found in the actions left, at every level.
    public static let stuckText: String =
        "No way to win was found in the actions left: undo the last action or retry the level."

    /// A hint of the given values (`level` clamped to 1 … 3) and text.
    init(level: Int, kind: ErosionPainterHintKind, action: ErosionPainterAction?, text: String) {
        self.level = min(3, max(1, level))
        self.kind = kind
        self.action = action
        self.text = text
    }

    /// The kind of `action`: `raise`, `lower`, `spillway`, `rain`, `clearRain` or `run`.
    public static func kind(of action: ErosionPainterAction) -> ErosionPainterHintKind {
        switch action {
        case .raise: .raise
        case .lower: .lower
        case .spillway: .spillway
        case .rain: .rain
        case .clearRain: .clearRain
        case .run: .run
        }
    }

    /// The part of `board` that holds `cell`: "in the upper left", "in the upper right", "in the lower left" or "in the
    /// lower right" — a column below W / 2 is left (2 · column < W), a row below H / 2 upper (2 · row < H), rows
    /// counted from the top.
    public static func quadrantWords(_ cell: ErosionPainterCell, on board: ErosionPainterLevel) -> String {
        let vertical: String = 2 * cell.row < board.height ? "upper" : "lower"
        let horizontal: String = 2 * cell.column < board.width ? "left" : "right"
        return "in the " + vertical + " " + horizontal
    }

    /// The level-1 words of a raise, lower, spillway, rain or clearRain action: "Raise the ground", "Lower the
    /// ground", "Cut a spillway", "Place a rain cloud" or "Clear a rain cloud"; nil for the run.
    public static func kindWords(_ action: ErosionPainterAction) -> String? {
        switch action {
        case .raise: "Raise the ground"
        case .lower: "Lower the ground"
        case .spillway: "Cut a spillway"
        case .rain: "Place a rain cloud"
        case .clearRain: "Clear a rain cloud"
        case .run: nil
        }
    }

    /// The cell a raise, lower, spillway, rain or clearRain action changes; nil for the run.
    public static func cell(of action: ErosionPainterAction) -> ErosionPainterCell? {
        switch action {
        case .raise(let cell), .lower(let cell), .spillway(let cell), .rain(let cell), .clearRain(let cell): cell
        case .run: nil
        }
    }

    /// The text of a raise, lower, spillway, rain or clearRain hint at `level` (clamped to 1 … 3) on `board`; nil for
    /// the run and for a cell off the board. Level 1 is ``kindWords(_:)`` ("Cut a spillway"); level 2 adds
    /// ``quadrantWords(_:on:)`` ("Cut a spillway in the upper left"); level 3 adds "at" and the cell's words
    /// (`ErosionPainterCell.words`, "Cut a spillway at (2, 1)").
    public static func actionText(level: Int, action: ErosionPainterAction, on board: ErosionPainterLevel) -> String? {
        guard let words = kindWords(action), let cell = cell(of: action), board.contains(cell) else { return nil }
        switch min(3, max(1, level)) {
        case 1: return words
        case 2: return words + " " + quadrantWords(cell, on: board)
        default: return words + " at " + cell.words
        }
    }
}

/// The hint engine of Erosion Painter (clarification Q1).
public enum ErosionPainterHints {
    /// The bound on arrangements judged per plan.
    public static let workBound: Int = 2_000

    /// The most actions a searched plan holds.
    static let maxActions: Int = 2

    /// The arrangements after the first k of `certified`'s arrangement actions (a run among them is skipped) from
    /// `level`'s start, k = 0 … m, each action applied with the kernel's check; nil when the kernel refuses one.
    static func prefixArrangements(_ level: ErosionPainterLevel,
                                   certified: [ErosionPainterAction]) -> (arrangements: [ErosionPainterArrangement],
                                                                          actions: [ErosionPainterAction])? {
        var current: ErosionPainterArrangement = level.start
        var arrangements: [ErosionPainterArrangement] = [current]
        var actions: [ErosionPainterAction] = []
        for action in certified {
            if case .run = action { continue }
            guard let next = try? ErosionPainterPlay.changed(level, current, by: action) else { return nil }
            actions.append(action)
            arrangements.append(next)
            current = next
        }
        return (arrangements, actions)
    }

    /// The certified witness's actions still to do from `arrangement`: when it equals the arrangement after the first
    /// k of the witness's m arrangement actions, k = 0 … m − 1 (the largest such k), the actions k + 1 … m; nil when
    /// it equals none of them or the kernel refuses a witness action. The budget is not checked here.
    static func remainingCertified(_ arrangement: ErosionPainterArrangement, level: ErosionPainterLevel,
                                   certified: [ErosionPainterAction]) -> [ErosionPainterAction]? {
        guard let prefixes = prefixArrangements(level, certified: certified) else { return nil }
        let m: Int = prefixes.actions.count
        guard m >= 1 else { return nil }
        var k: Int = m - 1
        while k >= 0 {
            if prefixes.arrangements[k] == arrangement { return Array(prefixes.actions[k...]) }
            k -= 1
        }
        return nil
    }

    /// Whether `arrangement` wins on `level`, by the lean judge (a fast equal of the report's verdict).
    static func wins(_ level: ErosionPainterLevel, _ arrangement: ErosionPainterArrangement) -> Bool {
        ErosionPainterJudge.outcome(level, arrangement: arrangement).wins
    }

    /// The bounded breadth-first search of ``plan(_:certified:workBound:)`` from `play`'s arrangement: the first
    /// winning sequence of one, else two, legal moves within `min(actions left, 2)`, each new arrangement judged once
    /// (the current one never), and the arrangements judged. The legal moves of an arrangement are exactly
    /// `ErosionPainterPuzzle.moves(in:)`'s, in its order, each applied with the kernel's check. The plan is nil when no
    /// winning sequence is found or more than `workBound` arrangements would be judged (the work then stops at the
    /// bound).
    static func search(_ play: ErosionPainterPlay, workBound: Int) -> (plan: ErosionPainterHintPlan?, work: Int) {
        let level: ErosionPainterLevel = play.level
        let cap: Int = min(maxActions, play.actionsLeft)
        guard cap >= 1 else { return (nil, 0) }
        let puzzle: ErosionPainterPuzzle = ErosionPainterPuzzle(level: level)
        let current: ErosionPainterPuzzle.Position =
            ErosionPainterPuzzle.Position(arrangement: play.arrangement, actionsSpent: play.actionsSpent)
        var seen: Set<ErosionPainterArrangement> = [play.arrangement]
        var work: Int = 0
        var middles: [(action: ErosionPainterAction, arrangement: ErosionPainterArrangement)] = []
        for first in puzzle.moves(in: current) {
            guard let next = try? ErosionPainterPlay.changed(level, play.arrangement, by: first) else { continue }
            middles.append((first, next))
            if seen.contains(next) { continue }
            guard work < workBound else { return (nil, work) }
            work += 1
            seen.insert(next)
            if wins(level, next) { return (ErosionPainterHintPlan(actions: [first]), work) }
        }
        guard cap >= 2 else { return (nil, work) }
        for middle in middles {
            let position: ErosionPainterPuzzle.Position =
                ErosionPainterPuzzle.Position(arrangement: middle.arrangement, actionsSpent: play.actionsSpent + 1)
            for second in puzzle.moves(in: position) {
                guard let next = try? ErosionPainterPlay.changed(level, middle.arrangement, by: second) else {
                    continue
                }
                if seen.contains(next) { continue }
                guard work < workBound else { return (nil, work) }
                work += 1
                seen.insert(next)
                if wins(level, next) { return (ErosionPainterHintPlan(actions: [middle.action, second]), work) }
            }
        }
        return (nil, work)
    }

    /// The plan of `play` while `playing`: empty when the current arrangement already wins (the play's report wins);
    /// else the certified witness's remaining actions while the arrangement equals a prefix arrangement of the witness
    /// (`certified`: the certified plan's arrangement actions, without the run; edits summed per cell, clouds sorted)
    /// and the actions left cover them; else the first winning sequence of a breadth-first search within
    /// `min(actions left, 2)` legal moves of `ErosionPainterPuzzle.moves(in:)`, one action before two, each new
    /// arrangement judged once. Nil in every other stage, when no winning arrangement is reachable within those
    /// actions, and when more than `workBound` arrangements would be judged. The play is not changed.
    public static func plan(_ play: ErosionPainterPlay, certified: [ErosionPainterAction]?,
                            workBound: Int = workBound) -> ErosionPainterHintPlan? {
        guard play.stage == .playing else { return nil }
        if play.report.wins { return ErosionPainterHintPlan(actions: []) }
        if let certified,
           let remaining = remainingCertified(play.arrangement, level: play.level, certified: certified),
           !remaining.isEmpty, remaining.count <= play.actionsLeft {
            return ErosionPainterHintPlan(actions: remaining)
        }
        return search(play, workBound: workBound).plan
    }

    /// The hint of `level` (clamped to 1 … 3) for `play` with the certified plan's arrangement actions `certified`:
    /// while `playing`, `run` with ``ErosionPainterHint/runText`` when the plan is empty, the plan's first action
    /// (`raise`, `lower`, `spillway`, `rain` or `clearRain`, text per
    /// ``ErosionPainterHint/actionText(level:action:on:)``), or `stuck` with ``ErosionPainterHint/stuckText`` when
    /// there is no plan; when `failed` (or `result` after a failure), `retry` with ``ErosionPainterHint/failedText``;
    /// nil in every other stage (loading, tutorial, paused, won, result after a win). The same action is returned at
    /// every level; the play is not changed.
    public static func hint(level: Int, play: ErosionPainterPlay,
                            certified: [ErosionPainterAction]?) -> ErosionPainterHint? {
        switch play.stage {
        case .playing:
            break
        case .failed:
            return ErosionPainterHint(level: level, kind: .retry, action: nil, text: ErosionPainterHint.failedText)
        case .result:
            guard play.failure != nil else { return nil }
            return ErosionPainterHint(level: level, kind: .retry, action: nil, text: ErosionPainterHint.failedText)
        case .loading, .tutorial, .paused, .won:
            return nil
        }
        guard let found = plan(play, certified: certified) else {
            return ErosionPainterHint(level: level, kind: .stuck, action: nil, text: ErosionPainterHint.stuckText)
        }
        guard let first = found.actions.first else {
            return ErosionPainterHint(level: level, kind: .run, action: .run, text: ErosionPainterHint.runText)
        }
        guard let text = ErosionPainterHint.actionText(level: level, action: first, on: play.level) else {
            return ErosionPainterHint(level: level, kind: .stuck, action: nil, text: ErosionPainterHint.stuckText)
        }
        return ErosionPainterHint(level: level, kind: ErosionPainterHint.kind(of: first), action: first, text: text)
    }
}

/// The plain-English explanation of a failed run of the erosion (FR-R02G2305-003; clarification Q5), from the play's
/// failure.
public struct ErosionPainterFailureExplanation: Sendable, Equatable {
    /// Why the run failed.
    public let failure: ErosionPainterFailure
    /// The explanation: the sentence, one space and ``advice``.
    public var text: String

    /// The advice that ends every explanation.
    public static let advice: String = "Undo the last action or retry the level."

    /// The explanation of `play`'s failure, or nil unless the play is `failed` (or `result` after a failure): the
    /// level's words for it (``sentence(_:level:)``), one space and ``advice``.
    public init?(play: ErosionPainterPlay) {
        guard play.stage == .failed || play.stage == .result, let failure = play.failure else { return nil }
        guard let sentence = Self.sentence(failure, level: play.level) else { return nil }
        self.failure = failure
        text = sentence + " " + Self.advice
    }

    /// The sentence of `failure` on `level`: the level's `failureDescription`, its first letter capitalised, then a
    /// full stop — flood "Flood basin (c, r) floods with flow F on epoch e."; ridge "Ridge (c, r) worn to H, below its
    /// guard G, on epoch e."; drainage "Canyon (c, r) pools here instead of draining south; 2 canyon cells off the
    /// target drainage, tolerance t."; depth "Canyon (c, r) depth H of target T, tolerance t." (numbers grouped as the
    /// level groups them). Nil only for empty words, which the level never gives.
    public static func sentence(_ failure: ErosionPainterFailure, level: ErosionPainterLevel) -> String? {
        let words: String = level.failureDescription(failure)
        guard let first = words.first else { return nil }
        return String(first).uppercased() + String(words.dropFirst()) + "."
    }
}
