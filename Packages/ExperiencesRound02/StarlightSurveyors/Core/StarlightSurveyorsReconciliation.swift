// StarlightSurveyorsReconciliation — feature 547 (R02-G25-07) T-R02G2507-002 (FR-R02G2507-003; SC-R02G2507-003;
// clarifications Q2, Q3; research R2, R3, R6, R7). The trace a win stores and the check of restored scores.
// The trace (``winningTrace(_:)``) is the winning play's effective actions, not its net records: the turns, zooms and
// locks not undone and not taken back by an unlock (that unlock left out too), in the order played, with no failed
// commit, then the one `.commit`. It is read from `play.records` alone: an action names an axis and a step, never a
// piece, so no shadow replay is needed to name it. An honest trace holds at most 31 actions (24 turns and zooms, the
// largest budget; 6 locks, one per checkpoint; the commit), and the certified ones 5 … 12. Restored scores are checked
// before they count: each result that carries a trace (or claims to be verified) is replayed on a fresh play of its
// certified level (campaign budget, begun with its tutorial dismissed, ``StarlightSurveyorsExperienceCore/
// freshPlay(of:)``) and kept only when the trace holds 1 … 64 actions, every action is accepted while the play is
// playing, the last is the only `commit` and the play ends won, the trace equals ``winningTrace(_:)`` of the replayed
// play (so an unlock, a take-back or an early commit never verifies), the replayed play's turns and zooms are at most
// the result's `actionsSpent` (545's count includes undone turns and zooms, so an honest play spent at least what its
// trace spends; `actionsSpent` is not bounded by the budget, research R7) and the stars are 545's stars rule for
// `actionsSpent` against the certified length (`certifiedLength(solution.moves)`). A result marked verified with an
// empty trace, or of a level that cannot be generated, never verifies. Results without a trace that are not marked
// verified (snapshot schemas 1 and 2) are kept, unverified. The frontier is kept as saved: dropping a result never
// closes a level (research R4). Pure and deterministic: integers only, no clock, no random source; the certified levels
// come from the per-process cache of ``StarlightSurveyorsExperienceCore/generated(number:)``. Modelled on feature 537's
// CrystalQuarryReconciliation.
import Foundation

/// The trace of a winning Starlight Surveyors play and the check of restored scores (see the file header).
public enum StarlightSurveyorsReconciliation {
    /// The longest trace that can verify: 64 actions (bounded restore work; an honest trace holds at most 31).
    public static let maxTraceLength: Int = 64

    /// The winning effective actions of `play`: one pass over `play.records`, no kernel step.
    ///
    /// Each accepted turn, zoom, lock, unlock or commit record appends its action to a net list and clears the redo
    /// list; each undo moves the last net entry to the redo list and each redo moves it back; event records (begin,
    /// dismissTutorial, pause, resume, showResult) are skipped. The net list mirrors the kernel's undo stack, so it is
    /// the play's live history. Then, in order, each unlock removes the latest kept lock before it (the kernel's lock
    /// stack) and every commit entry is dropped. The result is the kept turns, zooms and locks, then one `.commit`.
    ///
    /// The trace always ends with `.commit`; it is the stored trace when `play` is won. Replayed on a fresh play of
    /// the same level it reaches the same pose, locks and outcome, spending exactly its turns and zooms.
    public static func winningTrace(_ play: StarlightSurveyorsPlay) -> [StarlightSurveyorsAction] {
        var net: [StarlightSurveyorsAction] = []
        var redo: [StarlightSurveyorsAction] = []
        for record in play.records {
            switch record.kind {
            case .turn, .zoom, .lock, .unlock, .commit:
                guard let action = record.action else { continue }
                net.append(action)
                redo.removeAll()
            case .undo:
                if let last = net.popLast() { redo.append(last) }
            case .redo:
                if let again = redo.popLast() { net.append(again) }
            case .begin, .dismissTutorial, .pause, .resume, .showResult:
                continue
            }
        }
        var kept: [StarlightSurveyorsAction] = []
        for action in net {
            switch action {
            case .turn, .zoom, .lock:
                kept.append(action)
            case .unlock:
                var index: Int = kept.count - 1
                while index >= 0 {
                    if kept[index] == .lock {
                        kept.remove(at: index)
                        break
                    }
                    index -= 1
                }
            case .commit:
                continue
            }
        }
        kept.append(.commit)
        return kept
    }

    /// The turns and zooms of `trace` (the actions it spends).
    static func spends(_ trace: [StarlightSurveyorsAction]) -> Int {
        var count: Int = 0
        for action in trace {
            switch action {
            case .turn, .zoom: count += 1
            case .lock, .unlock, .commit: break
            }
        }
        return count
    }

    /// Whether `result` of `level` replays (see the file header): its trace holds 1 … ``maxTraceLength`` actions, every
    /// action is accepted on a fresh play of certified level `level` (1 … 100, campaign budget, tutorial dismissed)
    /// while the play is still playing, the last action is the only commit and the play ends won, the trace equals
    /// ``winningTrace(_:)`` of the replayed play, the replayed play's turns and zooms are at most `actionsSpent`, and
    /// `stars` is ``StarlightSurveyorsProgress/stars(actionsSpent:certified:)`` for `actionsSpent` against the
    /// certified length (``StarlightSurveyorsProgress/certifiedLength(_:)`` of the solution's moves). False for
    /// anything else, including an empty trace, a trace with an action the kernel refuses, an action after the commit,
    /// a failing commit, no final commit, an unlock, or a level that cannot be generated.
    public static func verifies(level: Int, result: StarlightSurveyorsProgress.Result) -> Bool {
        guard !result.trace.isEmpty, result.trace.count <= maxTraceLength else { return false }
        guard result.trace.last == .commit else { return false }
        guard StarlightSurveyorsExperienceCore.levelNumbers.contains(level) else { return false }
        do throws(StarlightSurveyorsError) {
            let certified: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsExperienceCore.generated(
                number: level)
            var play: StarlightSurveyorsPlay = try StarlightSurveyorsExperienceCore.freshPlay(of: certified.level)
            for action in result.trace {
                guard play.stage == .playing else { return false }
                try play.apply(action, expecting: play.fingerprint)
            }
            guard play.stage == .won else { return false }
            guard winningTrace(play) == result.trace else { return false }
            guard play.actionsSpent <= result.actionsSpent else { return false }
            let length: Int = StarlightSurveyorsProgress.certifiedLength(certified.solution.moves)
            return result.stars == StarlightSurveyorsProgress.stars(actionsSpent: result.actionsSpent,
                                                                    certified: length)
        } catch {
            return false
        }
    }

    /// `progress` with every result that carries a trace or is marked verified but does not replay
    /// (``verifies(level:result:)``) removed (``StarlightSurveyorsProgress/drop(level:)``), and the number removed.
    /// Results without a trace that are not marked verified are kept (unverified). The frontier is the saved one.
    public static func reconcile(
        _ progress: StarlightSurveyorsProgress
    ) -> (progress: StarlightSurveyorsProgress, dropped: Int) {
        var kept: StarlightSurveyorsProgress = progress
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
