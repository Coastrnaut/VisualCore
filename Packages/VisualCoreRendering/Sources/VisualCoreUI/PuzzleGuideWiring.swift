// PuzzleGuideWiring — feature R03-G06-10 (T-R03G0610-002, research R2 Q8; contracts/api.md §VisualCoreUI). The guide
// and level-list wiring that Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy
// Spires each wrote in their presenter's `init`:
//
//     guideView.onAcknowledge = { [weak self] in self?.acknowledge() }
//     guideView.onHint = { [weak self] in self?.requestHint() }
//     levelListView.onOpen = { [weak self] (id: String) in
//         guard let self, let port = self.port, let number = Core.levelNumber(of: id) else { return }
//         self.send("level.open", [Double(number)], port: port)
//     }
//     levelListView.onRefused = { [weak self] refusal in self?.say(refusal.text) }
//
// The four closures hold the owner (the presenter) weakly, as before: once it is gone a press or tap does nothing.
// The game keeps its own actions (the owner's `acknowledge`, hint request, level opening with its port guard and the
// refusal sentence), passed as closures that receive the owner; a refusal is handed over as its `text`, the only part
// the games used.
#if os(iOS)
import VisualCoreSimulation

/// Wires a puzzle game's guide panel buttons and level list choices to its presenter, holding the presenter weakly.
///
/// Cost: O(1) per wiring and per forwarded press. Deterministic.
@MainActor
public enum PuzzleGuideWiring {
    /// Sets `guide.onAcknowledge`, `guide.onHint`, `levels.onOpen` and `levels.onRefused` to forward to `owner`,
    /// held weakly: acknowledge → `acknowledge(owner)`, hint → `hint(owner)`, an open level id → `open(owner, id)`,
    /// a refused level → `refused(owner, refusal.text)`. After `owner` is released nothing is forwarded. Earlier
    /// closures on the panel and the list are replaced.
    ///
    /// Cost: O(1). Deterministic.
    public static func wire<Owner: AnyObject, Rules: LevelProgressRules>(
        _ owner: Owner, guide: GuidePanelView, levels: LevelListView<Rules>,
        acknowledge: @escaping @MainActor (Owner) -> Void, hint: @escaping @MainActor (Owner) -> Void,
        open: @escaping @MainActor (Owner, String) -> Void, refused: @escaping @MainActor (Owner, String) -> Void
    ) {
        guide.onAcknowledge = { [weak owner] in
            guard let owner else { return }
            acknowledge(owner)
        }
        guide.onHint = { [weak owner] in
            guard let owner else { return }
            hint(owner)
        }
        levels.onOpen = { [weak owner] (id: String) in
            guard let owner else { return }
            open(owner, id)
        }
        levels.onRefused = { [weak owner] (refusal: LevelOpenRefusal) in
            guard let owner else { return }
            refused(owner, refusal.text)
        }
    }
}
#endif
