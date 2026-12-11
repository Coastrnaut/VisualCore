// PhasePrismSolutions — feature R03-G08-08 T-R03G0808-019 (agent C) (research D2; contracts/persistence.md). Phase
// Prism's kept solutions over the shared rules of VisualCoreSimulation (`KeptSolution`, `ActionTrace`,
// `KeptSolutions`): a kept solution is the effective dial steps of a winning play since its last restart, not undone,
// in order, then the solving commit, with ticks renumbered 1 … n. The action's trace roles mirror the play's undo and
// redo lists: a phase step and a harmonic step are moves (one move each), an undo and a redo move one entry, a restart
// returns the start setting with no move spent, a commit judges. A kept action is stored in the action's own Codable
// form (for example {"phase":{"chamber":0,"direction":1,"tick":1}}). A stored solution is verified by replay on a
// fresh play of its level (`KeptSolutions.verifies`); a stored list is reconciled against the catalog
// (`KeptSolutions.reconcile(_:levels:verifies:)`: unknown level, failed replay, over-long or a duplicate level:
// dropped and counted). Honest kept solutions of this catalog hold at most 13 actions (budget ≤ 12, then the commit),
// within the shared limit of 64. Integers only; no clock, no random source.
import Foundation
import VisualCoreSimulation

extension PhasePrismAction: TraceableAction {
    /// The role of the action in the play's undo and redo lists: a phase step and a harmonic step are moves; undo,
    /// redo, restart and commit are themselves. Exact; cost O(1).
    public var traceKind: TraceKind {
        switch self {
        case .phase, .harmonic: .move
        case .undo: .undo
        case .redo: .redo
        case .restart: .restart
        case .commit: .commit
        }
    }

    /// The same action at tick `tick`: every field but the tick (chamber or packet and direction) unchanged.
    /// Exact; cost O(1).
    public func renumbered(tick: Int) -> PhasePrismAction {
        switch self {
        case .phase(let chamber, let direction, _): .phase(chamber: chamber, direction: direction, tick: tick)
        case .harmonic(let packet, let direction, _): .harmonic(packet: packet, direction: direction, tick: tick)
        case .undo: .undo(tick: tick)
        case .redo: .redo(tick: tick)
        case .restart: .restart(tick: tick)
        case .commit: .commit(tick: tick)
        }
    }
    // `static func commit(tick:)` is met by the enum case `commit(tick:)`.

    /// False: Phase Prism's play records nothing for a commit (R03-G08-01 clarification 1), so an undo after a failed
    /// check pops the last dial step and the trace must not push the commit (R03-G08-08 L2). Cost: O(1).
    public static var commitEntersHistory: Bool { false }
}

/// A kept solution of one Phase Prism level: the effective dial steps of a winning play, then the solving commit,
/// ticks 1 … n; `moves` is the winning state's moves spent. Encoded with the keys `level`, `actions` and `moves`.
/// Deterministic; cost O(actions) to compare or encode.
public typealias PrismKeptSolution = KeptSolution<PhasePrismAction>

/// The trace of one Phase Prism play: feed it every accepted action; it builds the kept solution on a solve (nil
/// after a restore, whose history it never saw). Deterministic; cost O(1) amortized per action.
public typealias PrismTrace = ActionTrace<PhasePrismAction>

/// Verifying and reconciling Phase Prism's kept solutions (research D2). Deterministic.
public enum PrismSolutions {
    /// Whether `solution` is a valid solution of `level`
    /// (``KeptSolutions/verifies(_:levelID:fresh:apply:solvedMoves:)``): its level id is the level's id, it holds
    /// 1 … ``KeptSolutions/maxActions`` actions, a fresh play of the level accepts every action in order, and the
    /// final outcome is solved with exactly `solution.moves` moves spent. A certified-impossible level never verifies
    /// (its commit gives `impossible`, not `solved`). Deterministic; cost O(actions · (chambers + packets)) plus the
    /// level fingerprint and the commits' judgements.
    public static func verifies(_ solution: PrismKeptSolution, level: PhasePrismLevel) -> Bool {
        KeptSolutions.verifies(
            solution, levelID: level.id,
            fresh: { () -> PhasePrismPlay in PhasePrismPlay(level: level) },
            apply: { (play: inout PhasePrismPlay, action: PhasePrismAction) -> Bool in
                if case .failure = play.apply(action) { return false }
                return true
            },
            solvedMoves: { (play: PhasePrismPlay) -> Int? in
                play.state.outcome == .solved ? play.state.moves : nil
            })
    }

    /// The solutions of `kept` that name a level of `catalog` and verify against it, one per level, sorted by level
    /// id, and the number dropped (``KeptSolutions/reconcile(_:levels:verifies:)``, catalog order, first id wins). A
    /// solution is dropped when it holds more than ``KeptSolutions/maxActions`` actions, when its level id is not in
    /// the catalog, when it does not verify, or when an earlier solution of the same level was kept.
    /// Deterministic; cost O(catalog entries + Σ verification + k log k).
    public static func reconcile(_ kept: [PrismKeptSolution], catalog: PrismCurriculum)
        -> (kept: [PrismKeptSolution], dropped: Int) {
        let levels: [(id: String, level: PhasePrismLevel)] = catalog.entries.map {
            (entry: PrismCurriculumEntry) -> (id: String, level: PhasePrismLevel) in
            (id: entry.level.id, level: entry.level)
        }
        return KeptSolutions.reconcile(kept, levels: levels) {
            (solution: PrismKeptSolution, level: PhasePrismLevel) -> Bool in
            verifies(solution, level: level)
        }
    }
}
