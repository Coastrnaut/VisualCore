// CrystalQuarryReconciliation — feature 537 (R02-G24-07) T-R02G2407-002 (FR-R02G2407-002, 003; SC-R02G2407-003;
// clarifications Q2, Q3; research R2, R3, R6, R7). The trace a win stores and the check of restored scores.
// The trace (``winningTrace(_:)``) is the winning plan, not the net records: the splits and lifts still in the play's
// final plan, in the order they were accepted, each written with its piece's name cell (`split(name)`, `lift(name)`),
// a `select(plane)` before each split whose plane is not the one then selected (from the level's first plane), then
// the one `.commit`; it holds no rotate, unsplit, unlift, undo or redo, so an honest trace holds at most 24 splits and
// lifts (the largest budget), 24 selects and the commit, 49 actions, and the certified ones 3 … 7. Restored scores are
// checked before they count: each result that carries a trace (or claims to be verified) is replayed on a fresh play
// of its certified level (campaign budget, begun with its tutorial dismissed, ``CrystalQuarryExperienceCore/
// freshPlay(of:)``) and kept only when the trace holds 1 … 64 actions, every action is accepted while the play is
// playing, the last is the only `commit` and the play ends won, the trace equals ``winningTrace(_:)`` of the replayed
// play (so a rotate, an unsplit, an unlift, a select the split does not need or a cell that is not a piece's name never
// verifies), the replayed play's actions spent are at most the result's `actionsSpent` (535's count includes undone
// splits and lifts, so an honest play spent at least what its plan spends; `actionsSpent` is not bounded by the budget,
// research R7) and the stars are 535's stars rule for `actionsSpent` against the certified length
// (`solution.moves.count`). A result marked verified with an empty trace, or of a level that cannot be generated, never
// verifies. Results without a trace that are not marked verified (snapshot schemas 1 and 2) are kept, unverified. The
// frontier is kept as saved: dropping a result never closes a level (research R4). Pure and deterministic: integers
// only, no clock, no random source; the certified levels come from the per-process cache of
// ``CrystalQuarryExperienceCore/generated(number:)``. Modelled on feature 527's ErosionPainterReconciliation.
import Foundation

/// The trace of a winning Crystal Quarry play and the check of restored scores (see the file header).
public enum CrystalQuarryReconciliation {
    /// The longest trace that can verify: 64 actions (bounded restore work; an honest trace holds at most 49).
    public static let maxTraceLength: Int = 64

    /// One accepted planning action or commit of the net list of ``winningTrace(_:)``, tagged with what the play gave
    /// it when it was accepted.
    private enum Entry {
        /// A select or a rotate (changes only the selection; dropped from the trace).
        case selection
        /// A split of the piece named `name` by `plane` (the plane then selected).
        case split(name: CrystalQuarryCell, plane: CrystalQuarryPlane)
        /// The removal of the last planned split.
        case unsplit
        /// A lift of the piece named `name`.
        case lift(name: CrystalQuarryCell)
        /// The removal of the lift of the piece named `name`.
        case unlift(name: CrystalQuarryCell)
        /// A commit (dropped; the trace ends with its own commit).
        case commit
    }

    /// One split or lift still in the plan, in the order accepted.
    private enum Kept {
        /// A split of the piece named `name` by `plane`.
        case split(name: CrystalQuarryCell, plane: CrystalQuarryPlane)
        /// A lift of the piece named `name`.
        case lift(name: CrystalQuarryCell)
    }

    /// The winning plan of `play`: one pass over `play.records` on a fresh play of `play.level`.
    ///
    /// Each accepted select, rotate, split, unsplit, lift, unlift or commit record appends an entry to a net list and
    /// clears the redo list; each undo moves the last net entry to the redo list and each redo moves it back; event
    /// records (begin, dismissTutorial, pause, resume, showResult) are skipped. A split entry carries the name of the
    /// piece the tapped cell lay in and the plane then selected, a lift or unlift entry the name of its piece (all read
    /// from the fresh play before the record is applied). Then, in order, an unsplit removes the latest kept split and
    /// an unlift the latest kept lift of its name; select, rotate and commit entries are dropped. The result is the
    /// kept splits and lifts as `split(name)` and `lift(name)`, a `select(plane)` before each split whose plane is not
    /// the one then selected (starting from the level's first plane), then `.commit`.
    ///
    /// The trace always ends with `.commit`; it is the stored trace when `play` is won. Replayed on a fresh play of the
    /// same level it reaches the same plan (and so the same report and outcome) spending exactly its splits and lifts.
    /// A record the fresh play refuses (never for a play's own records) ends the pass.
    public static func winningTrace(_ play: CrystalQuarryPlay) -> [CrystalQuarryAction] {
        let level: CrystalQuarryLevel = play.level
        var shadow: CrystalQuarryPlay = CrystalQuarryPlay(level: level)
        var net: [Entry] = []
        var redo: [Entry] = []
        for record in play.records {
            do throws(CrystalQuarryError) {
                switch record.kind {
                case .select, .rotate, .split, .unsplit, .lift, .unlift, .commit:
                    guard let action = record.action else { return trace(of: net, level: level) }
                    let entry: Entry = Self.entry(action, in: shadow)
                    try shadow.apply(action, expecting: shadow.fingerprint)
                    net.append(entry)
                    redo.removeAll()
                case .undo:
                    try shadow.undo()
                    if let last = net.popLast() { redo.append(last) }
                case .redo:
                    try shadow.redo()
                    if let again = redo.popLast() { net.append(again) }
                case .begin: try shadow.handle(.begin)
                case .dismissTutorial: try shadow.handle(.dismissTutorial)
                case .pause: try shadow.handle(.pause)
                case .resume: try shadow.handle(.resume)
                case .showResult: try shadow.handle(.showResult)
                }
            } catch {
                return trace(of: net, level: level)
            }
        }
        return trace(of: net, level: level)
    }

    /// The net-list entry of `action` about to be applied to `play`: piece names read from the play's current splits.
    private static func entry(_ action: CrystalQuarryAction, in play: CrystalQuarryPlay) -> Entry {
        switch action {
        case .select, .rotate: return .selection
        case .split(let cell): return .split(name: name(of: cell, in: play), plane: play.selected)
        case .unsplit: return .unsplit
        case .lift(let cell): return .lift(name: name(of: cell, in: play))
        case .unlift(let cell): return .unlift(name: name(of: cell, in: play))
        case .commit: return .commit
        }
    }

    /// The name of the piece holding `cell` in `play`'s current plan, or `cell` itself when it lies off the lattice
    /// (the play then refuses the action).
    private static func name(of cell: CrystalQuarryCell, in play: CrystalQuarryPlay) -> CrystalQuarryCell {
        guard play.level.contains(cell) else { return cell }
        let pieces: [[CrystalQuarryCell]] = CrystalQuarryRock.pieces(play.level, splits: play.plan.splits)
        return pieces[cell.row][cell.column]
    }

    /// The trace of a net list on `level`: take-backs applied, selects inserted, the commit appended.
    private static func trace(of net: [Entry], level: CrystalQuarryLevel) -> [CrystalQuarryAction] {
        var kept: [Kept] = []
        for entry in net {
            switch entry {
            case .selection, .commit:
                continue
            case .split(let name, let plane):
                kept.append(.split(name: name, plane: plane))
            case .lift(let name):
                kept.append(.lift(name: name))
            case .unsplit:
                var index: Int = kept.count - 1
                while index >= 0 {
                    if case .split = kept[index] {
                        kept.remove(at: index)
                        break
                    }
                    index -= 1
                }
            case .unlift(let name):
                var index: Int = kept.count - 1
                while index >= 0 {
                    if case .lift(let lifted) = kept[index], lifted == name {
                        kept.remove(at: index)
                        break
                    }
                    index -= 1
                }
            }
        }
        var selected: CrystalQuarryPlane = level.planes[0]
        var actions: [CrystalQuarryAction] = []
        for item in kept {
            switch item {
            case .split(let name, let plane):
                if plane != selected {
                    actions.append(.select(plane))
                    selected = plane
                }
                actions.append(.split(name))
            case .lift(let name):
                actions.append(.lift(name))
            }
        }
        actions.append(.commit)
        return actions
    }

    /// Whether `result` of `level` replays (see the file header): its trace holds 1 … ``maxTraceLength`` actions, every
    /// action is accepted on a fresh play of certified level `level` (1 … 100, campaign budget, tutorial dismissed)
    /// while the play is still playing, the last action is the only commit and the play ends won, the trace equals
    /// ``winningTrace(_:)`` of the replayed play, the replayed play's actions spent are at most `actionsSpent`, and
    /// `stars` is ``CrystalQuarryProgress/stars(actionsSpent:certified:)`` for `actionsSpent` against the certified
    /// length (`solution.moves.count`). False for anything else, including an empty trace, a trace with an action the
    /// kernel refuses, an action after the commit, a failing commit, no final commit, or a level that cannot be
    /// generated.
    public static func verifies(level: Int, result: CrystalQuarryProgress.Result) -> Bool {
        guard !result.trace.isEmpty, result.trace.count <= maxTraceLength else { return false }
        guard result.trace.last == .commit else { return false }
        guard CrystalQuarryExperienceCore.levelNumbers.contains(level) else { return false }
        do throws(CrystalQuarryError) {
            let certified: CrystalQuarryGeneratedLevel = try CrystalQuarryExperienceCore.generated(number: level)
            var play: CrystalQuarryPlay = try CrystalQuarryExperienceCore.freshPlay(of: certified.level)
            for action in result.trace {
                guard play.stage == .playing else { return false }
                try play.apply(action, expecting: play.fingerprint)
            }
            guard play.stage == .won else { return false }
            guard winningTrace(play) == result.trace else { return false }
            guard play.actionsSpent <= result.actionsSpent else { return false }
            let length: Int = certified.solution.moves.count
            return result.stars == CrystalQuarryProgress.stars(actionsSpent: result.actionsSpent, certified: length)
        } catch {
            return false
        }
    }

    /// `progress` with every result that carries a trace or is marked verified but does not replay
    /// (``verifies(level:result:)``) removed (``CrystalQuarryProgress/drop(level:)``), and the number removed. Results
    /// without a trace that are not marked verified are kept (unverified). The frontier is the saved one.
    public static func reconcile(
        _ progress: CrystalQuarryProgress
    ) -> (progress: CrystalQuarryProgress, dropped: Int) {
        var kept: CrystalQuarryProgress = progress
        var dropped: Int = 0
        for level in progress.solved.keys.sorted() {
            guard let result = progress.solved[level], result.verified || !result.trace.isEmpty else { continue }
            if !verifies(level: level, result: result) {
                kept.drop(level: level)
                dropped += 1
            }
        }
        return (kept, dropped)
    }
}
