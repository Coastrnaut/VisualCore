// CrystalQuarryHints — feature 535 (R02-G24-05) T-R02G2405-002 (FR-R02G2405-002, 003, 008, 009, 010; SC-R02G2405-002,
// 003; clarifications Q1, Q3; research R1 … R3). Progressive hints computed from the current state of a play, and the
// plain-English explanation of a failed commit.
//
// While a play is `playing`, the plan is empty when the current plan already wins (the play's report wins). Otherwise,
// while the current plan equals the plan after the first k of the certified witness's m planning moves (k = 0 … m − 1;
// splits compared in order, lifts as a set — `CrystalQuarryPlan`'s own normal form; the selected plane ignored), each
// witness move applied with the puzzle contract's check (`CrystalQuarryPuzzle.changed`, the one `apply(_:to:)` uses),
// and the actions left cover the remaining m − k, the plan is the remaining witness moves k + 1 … m. Exact hints from
// a level's start therefore replay its certified witness of 2 … 4 moves with no search, and, as a split on a plane
// that is not selected is hinted as `select(plane)` first, they replay the witness's action list (selects, splits and
// lifts) exactly.
//
// Otherwise a bounded breadth-first search from the current plan looks for a winning plan within min(actions left, 2)
// planning actions, an action being any legal move of `CrystalQuarryPuzzle.moves(in:)` in its fixed order (for each
// plane ascending a split of each piece by name, then a lift of each piece by name; never select, rotate, unsplit,
// unlift or a refused step). One action is tried before two. Each reached plan is judged with
// `CrystalQuarryRock.report(level, plan:)` (a commit's verdict depends only on the plan); a plan already judged (or the
// current one) is not judged again, and the work is the number of plans judged, bounded at 2,000 (above 17 + 17 × 17 =
// 306, the two-action space at the most legal moves counted on any catalog plan). The plan is the first winning
// sequence found; nil when none is found within those actions or the bound would be exceeded.
//
// The first move of the plan gives the hint: a split whose plane is not the selected one gives `select(plane)`; level 1
// names the kind of step ("Choose another cleavage plane", "Split a piece" or "Lift a piece"); level 2 adds where
// ("Choose a falling plane"; "Split a piece in the upper left along a falling plane"; "Lift a piece in the lower right"
// — the piece's name cell: a column below W / 2 is left, a row below H / 2 upper, compared exactly as 2 · column < W
// and 2 · row < H); level 3 the exact step with the level's words ("Choose falling plane 3", "Split piece (2, 1) along
// falling plane 3", "Lift piece (4, 2)"). With an empty plan the hint is the commit; with no plan it is `stuck`. A
// failed play (or one in `result` after a failure) gets `retry`; loading, tutorial, paused, won and `result` after a
// win have no hint. Hints never change a play, are unlimited and do not affect stars; the hint level is presentation.
//
// The failure explanation is the level's own `failureDescription` (energy, cleaved, carried, collapse or buried with
// its step, plane, piece, seam, node, cost and energy left, numbers written by `crystalQuarryNumber`), its first letter
// capitalised, then ". " and "Undo the last action or retry the level.". Integers and strings only; no clock, no
// random source; work is counted, never measured. Modelled on `ErosionPainterHints` (feature 525).
import Foundation

/// The plan of a play from its current plan (clarification Q1): the certified witness's moves still to do, or a
/// shortest winning completion's splits (planes named) and lifts. The first move gives the hint; an empty plan means
/// the current plan already wins.
public struct CrystalQuarryHintPlan: Sendable, Equatable {
    /// The planning moves in order; selects and the commit are not part of it.
    public let moves: [CrystalQuarryMove]

    /// A plan of the given moves (not checked).
    public init(moves: [CrystalQuarryMove]) {
        self.moves = moves
    }
}

/// What a hint suggests (clarification Q1).
public enum CrystalQuarryHintKind: String, Sendable, Codable {
    /// Choose another cleavage plane (the next split needs it).
    case select
    /// Turn to the next cleavage direction; never hinted (a hint names the plane with `select`), kept as the kind of
    /// the play's `rotate` action.
    case rotate
    /// Split a piece along the selected plane.
    case split
    /// Lift a piece.
    case lift
    /// Every target is exposed, the gems are whole and the rock stands: commit the plan.
    case commit
    /// No way to win was found in the actions left: undo or retry.
    case stuck
    /// The commit failed: undo or retry.
    case retry
}

/// One hint of a play (clarification Q1). The suggested action is the same at every level; only the text reveals more.
public struct CrystalQuarryHint: Sendable, Equatable {
    /// The hint level, 1 … 3: 1 names the kind of step, 2 adds where, 3 the exact step.
    public let level: Int
    /// What the hint suggests.
    public let kind: CrystalQuarryHintKind
    /// The suggested action: a select, split or lift action, `.commit` for `commit`, nil for `stuck` and `retry`.
    public let action: CrystalQuarryAction?
    /// The hint in plain English.
    public var text: String

    /// The text of the hint when the current plan already wins, at every level.
    public static let commitText: String =
        "Every target is exposed, the gems are whole and the rock stands: commit the plan"
    /// The text of a failed play's hint, at every level.
    public static let failedText: String = "Undo the last action or retry the level."
    /// The text shown when no way to win was found in the actions left, at every level.
    public static let stuckText: String =
        "No way to win was found in the actions left: undo the last action or retry the level."

    /// A hint of the given values (`level` clamped to 1 … 3) and text.
    init(level: Int, kind: CrystalQuarryHintKind, action: CrystalQuarryAction?, text: String) {
        self.level = min(3, max(1, level))
        self.kind = kind
        self.action = action
        self.text = text
    }

    /// The kind of `action`: `select`, `rotate`, `split`, `lift` or `commit`; nil for unsplit and unlift, which a hint
    /// never suggests.
    public static func kind(of action: CrystalQuarryAction) -> CrystalQuarryHintKind? {
        switch action {
        case .select: .select
        case .rotate: .rotate
        case .split: .split
        case .lift: .lift
        case .commit: .commit
        case .unsplit, .unlift: nil
        }
    }

    /// The part of `board` that holds `cell`: "in the upper left", "in the upper right", "in the lower left" or "in the
    /// lower right" — a column below W / 2 is left (2 · column < W), a row below H / 2 upper (2 · row < H), rows
    /// counted from the top.
    public static func quadrantWords(_ cell: CrystalQuarryCell, on board: CrystalQuarryLevel) -> String {
        let vertical: String = 2 * cell.row < board.height ? "upper" : "lower"
        let horizontal: String = 2 * cell.column < board.width ? "left" : "right"
        return "in the " + vertical + " " + horizontal
    }

    /// The text of a select hint at `level` (clamped to 1 … 3): "Choose another cleavage plane", "Choose a falling
    /// plane" (the plane's direction words) or "Choose falling plane 3" (`CrystalQuarryPlane.words`).
    public static func selectText(level: Int, plane: CrystalQuarryPlane) -> String {
        switch min(3, max(1, level)) {
        case 1: return "Choose another cleavage plane"
        case 2: return "Choose a " + plane.direction.words + " plane"
        default: return "Choose " + plane.words
        }
    }

    /// The text of a split or lift hint at `level` (clamped to 1 … 3) on `board`; nil for a cell off the lattice.
    /// Split: "Split a piece", "Split a piece in the upper left along a falling plane", "Split piece (2, 1) along
    /// falling plane 3"; lift: "Lift a piece", "Lift a piece in the lower right", "Lift piece (4, 2)" (the cell's
    /// words, `CrystalQuarryCell.words`).
    public static func moveText(level: Int, move: CrystalQuarryMove, on board: CrystalQuarryLevel) -> String? {
        switch move {
        case .split(let cell, let plane):
            guard board.contains(cell) else { return nil }
            switch min(3, max(1, level)) {
            case 1: return "Split a piece"
            case 2:
                return "Split a piece " + quadrantWords(cell, on: board) + " along a " + plane.direction.words
                    + " plane"
            default: return "Split piece " + cell.words + " along " + plane.words
            }
        case .lift(let cell):
            guard board.contains(cell) else { return nil }
            switch min(3, max(1, level)) {
            case 1: return "Lift a piece"
            case 2: return "Lift a piece " + quadrantWords(cell, on: board)
            default: return "Lift piece " + cell.words
            }
        }
    }
}

/// The hint engine of Crystal Quarry (clarification Q1).
public enum CrystalQuarryHints {
    /// The bound on plans judged per hint plan.
    public static let workBound: Int = 2_000

    /// The most planning actions a searched plan holds.
    static let maxActions: Int = 2

    /// The plans after the first k of `certified`'s moves from `level`'s start, k = 0 … m, each move applied with the
    /// puzzle contract's check; nil when it refuses one (the budget is not checked here).
    static func prefixPlans(_ level: CrystalQuarryLevel, certified: [CrystalQuarryMove]) -> [CrystalQuarryPlan]? {
        let puzzle: CrystalQuarryPuzzle = CrystalQuarryPuzzle(level: level)
        var current: CrystalQuarryPlan = level.start
        var plans: [CrystalQuarryPlan] = [current]
        for move in certified {
            guard let next = puzzle.changed(current, by: move) else { return nil }
            plans.append(next)
            current = next
        }
        return plans
    }

    /// The certified witness's moves still to do from `plan`: when it equals the plan after the first k of the
    /// witness's m moves, k = 0 … m − 1 (the largest such k), the moves k + 1 … m; nil when it equals none of them,
    /// the witness is empty or the puzzle contract refuses a witness move. The budget is not checked here.
    static func remainingCertified(_ plan: CrystalQuarryPlan, level: CrystalQuarryLevel,
                                   certified: [CrystalQuarryMove]) -> [CrystalQuarryMove]? {
        guard let prefixes = prefixPlans(level, certified: certified) else { return nil }
        let m: Int = certified.count
        guard m >= 1 else { return nil }
        var k: Int = m - 1
        while k >= 0 {
            if prefixes[k] == plan { return Array(certified[k...]) }
            k -= 1
        }
        return nil
    }

    /// Whether a commit of `plan` wins on `level`: its report has no failure.
    static func wins(_ level: CrystalQuarryLevel, _ plan: CrystalQuarryPlan) -> Bool {
        CrystalQuarryRock.report(level, plan: plan).wins
    }

    /// The bounded breadth-first search of ``plan(_:certified:workBound:)`` from `play`'s plan: the first winning
    /// sequence of one, else two, legal moves within `min(actions left, 2)`, each new plan judged once (the current one
    /// never), and the plans judged. The legal moves of a plan are exactly `CrystalQuarryPuzzle.moves(in:)`'s, in its
    /// order, each applied with the puzzle contract's check. The plan is nil when no winning sequence is found or more
    /// than `workBound` plans would be judged (the work then stops at the bound).
    static func search(_ play: CrystalQuarryPlay, workBound: Int) -> (plan: CrystalQuarryHintPlan?, work: Int) {
        let level: CrystalQuarryLevel = play.level
        let cap: Int = min(maxActions, play.actionsLeft)
        guard cap >= 1 else { return (nil, 0) }
        let puzzle: CrystalQuarryPuzzle = CrystalQuarryPuzzle(level: level)
        let current: CrystalQuarryPuzzle.Position =
            CrystalQuarryPuzzle.Position(plan: play.plan, actionsSpent: play.actionsSpent)
        var seen: Set<CrystalQuarryPlan> = [play.plan]
        var work: Int = 0
        var middles: [(move: CrystalQuarryMove, plan: CrystalQuarryPlan)] = []
        for first in puzzle.moves(in: current) {
            guard let next = puzzle.changed(play.plan, by: first) else { continue }
            middles.append((first, next))
            if seen.contains(next) { continue }
            guard work < workBound else { return (nil, work) }
            work += 1
            seen.insert(next)
            if wins(level, next) { return (CrystalQuarryHintPlan(moves: [first]), work) }
        }
        guard cap >= 2 else { return (nil, work) }
        for middle in middles {
            let position: CrystalQuarryPuzzle.Position =
                CrystalQuarryPuzzle.Position(plan: middle.plan, actionsSpent: play.actionsSpent + 1)
            for second in puzzle.moves(in: position) {
                guard let next = puzzle.changed(middle.plan, by: second) else { continue }
                if seen.contains(next) { continue }
                guard work < workBound else { return (nil, work) }
                work += 1
                seen.insert(next)
                if wins(level, next) { return (CrystalQuarryHintPlan(moves: [middle.move, second]), work) }
            }
        }
        return (nil, work)
    }

    /// The plan of `play` while `playing`: empty when the current plan already wins (the play's report wins); else the
    /// certified witness's remaining moves while the plan equals a prefix plan of the witness (`certified`: the
    /// certified plan's puzzle moves, `solution.moves`, no select, no commit; splits in order, lifts as a set, the
    /// selected plane ignored) and the actions left cover them; else the first winning sequence of a breadth-first
    /// search within `min(actions left, 2)` legal moves of `CrystalQuarryPuzzle.moves(in:)`, one action before two,
    /// each new plan judged once. Nil in every other stage, when no winning plan is reachable within those actions,
    /// and when more than `workBound` plans would be judged. The play is not changed.
    public static func plan(_ play: CrystalQuarryPlay, certified: [CrystalQuarryMove]?,
                            workBound: Int = workBound) -> CrystalQuarryHintPlan? {
        guard play.stage == .playing else { return nil }
        if play.report.wins { return CrystalQuarryHintPlan(moves: []) }
        if let certified,
           let remaining = remainingCertified(play.plan, level: play.level, certified: certified),
           !remaining.isEmpty, remaining.count <= play.actionsLeft {
            return CrystalQuarryHintPlan(moves: remaining)
        }
        return search(play, workBound: workBound).plan
    }

    /// The hint of `level` (clamped to 1 … 3) for `play` with the certified plan's puzzle moves `certified`: while
    /// `playing`, `commit` with ``CrystalQuarryHint/commitText`` when the plan is empty; for the plan's first move a
    /// `select` of its plane (text per ``CrystalQuarryHint/selectText(level:plane:)``) when it is a split whose plane
    /// is not the selected one, else `split` or `lift` (text per ``CrystalQuarryHint/moveText(level:move:on:)``); or
    /// `stuck` with ``CrystalQuarryHint/stuckText`` when there is no plan; when `failed` (or `result` after a failure),
    /// `retry` with ``CrystalQuarryHint/failedText``; nil in every other stage (loading, tutorial, paused, won, result
    /// after a win). The same action is returned at every level; the play is not changed.
    public static func hint(level: Int, play: CrystalQuarryPlay,
                            certified: [CrystalQuarryMove]?) -> CrystalQuarryHint? {
        switch play.stage {
        case .playing:
            break
        case .failed:
            return CrystalQuarryHint(level: level, kind: .retry, action: nil, text: CrystalQuarryHint.failedText)
        case .result:
            guard play.failure != nil else { return nil }
            return CrystalQuarryHint(level: level, kind: .retry, action: nil, text: CrystalQuarryHint.failedText)
        case .loading, .tutorial, .paused, .won:
            return nil
        }
        guard let found = plan(play, certified: certified) else {
            return CrystalQuarryHint(level: level, kind: .stuck, action: nil, text: CrystalQuarryHint.stuckText)
        }
        guard let first = found.moves.first else {
            return CrystalQuarryHint(level: level, kind: .commit, action: .commit, text: CrystalQuarryHint.commitText)
        }
        if case .split(_, let plane) = first, plane != play.selected, play.level.planes.contains(plane) {
            let text: String = CrystalQuarryHint.selectText(level: level, plane: plane)
            return CrystalQuarryHint(level: level, kind: .select, action: .select(plane), text: text)
        }
        guard let text = CrystalQuarryHint.moveText(level: level, move: first, on: play.level) else {
            return CrystalQuarryHint(level: level, kind: .stuck, action: nil, text: CrystalQuarryHint.stuckText)
        }
        switch first {
        case .split(let cell, _):
            return CrystalQuarryHint(level: level, kind: .split, action: .split(cell), text: text)
        case .lift(let cell):
            return CrystalQuarryHint(level: level, kind: .lift, action: .lift(cell), text: text)
        }
    }
}

/// The plain-English explanation of a failed commit (FR-R02G2405-003; clarification Q3), from the play's failure.
public struct CrystalQuarryFailureExplanation: Sendable, Equatable {
    /// Why the commit failed.
    public let failure: CrystalQuarryFailure
    /// The explanation: the sentence, one space and ``advice``.
    public var text: String

    /// The advice that ends every explanation.
    public static let advice: String = "Undo the last action or retry the level."

    /// The explanation of `play`'s failure, or nil unless the play is `failed` (or `result` after a failure): the
    /// level's words for it (``sentence(_:level:)``), one space and ``advice``.
    public init?(play: CrystalQuarryPlay) {
        guard play.stage == .failed || play.stage == .result, let failure = play.failure else { return nil }
        guard let sentence = Self.sentence(failure, level: play.level) else { return nil }
        self.failure = failure
        text = sentence + " " + Self.advice
    }

    /// The sentence of `failure` on `level`: the level's `failureDescription`, its first letter capitalised, then a
    /// full stop — energy "Split 2: falling plane 3 across piece (2, 1) costs 12, above the 9 energy left."; cleaved
    /// "Split 1 crosses critical seam (3, 2) to (4, 2)."; carried "Lifting piece (2, 1) carries critical gem (3, 2)
    /// away."; collapse "Piece (0, 4) unsupported."; buried "Target (5, 3) buried." (numbers written by
    /// `crystalQuarryNumber`). Nil only for empty words, which the level never gives.
    public static func sentence(_ failure: CrystalQuarryFailure, level: CrystalQuarryLevel) -> String? {
        let words: String = level.failureDescription(failure)
        guard let first = words.first else { return nil }
        return String(first).uppercased() + String(words.dropFirst()) + "."
    }
}
