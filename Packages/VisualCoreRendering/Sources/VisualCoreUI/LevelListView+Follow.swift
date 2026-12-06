// LevelListView+Follow — feature R03-G06-10 (T-R03G0610-002, research R2 Q7; contracts/api.md §VisualCoreUI). The
// list part of `follow(core)` that Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color
// Alchemy Spires each wrote with a private `listedProgress` copy:
//
//     if listedProgress != core.progress {
//         listedProgress = core.progress
//         levelListView.update(<Game>LevelList(progress: core.progress), progress: core.progress)
//     }
//
// The list already keeps the progress it shows (`progress`, `.fresh` when made with `.fresh`, changed only by
// `update`), so it compares against that and the presenter's copy goes away. A list made with `.fresh` behaves as the
// games' `listedProgress = .fresh` start: the first fresh core updates nothing.
#if os(iOS)
import VisualCoreSimulation

extension LevelListView {
    /// Shows the list of `progress` when it differs from the progress shown, and returns whether it updated; an equal
    /// progress changes nothing (the cells and the scroll position stay).
    ///
    /// Cost: one progress comparison (O(solved + cards)), plus ``update(_:progress:)``'s O(levels) when it differs.
    /// Deterministic.
    @discardableResult
    public func follow(_ progress: LevelProgress<Rules>) -> Bool {
        guard self.progress != progress else { return false }
        update(LevelList(progress: progress), progress: progress)
        return true
    }
}
#endif
