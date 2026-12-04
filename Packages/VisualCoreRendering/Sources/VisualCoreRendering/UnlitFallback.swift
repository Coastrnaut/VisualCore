// UnlitFallback — feature R03-G04-05 T-R03G0405-037 (CLAUDE.md rule 13). The lit-to-unlit hand-over that Harmonic
// Archipelago's and Prism Symphony's lit drawings each kept in `startFallback`, lifted with its reason text.
import Foundation

/// Sets up the unlit scene a lit drawing falls back to when its lit path fails.
@MainActor
public enum UnlitFallback {
    /// Sets up `unlit` (when given) in `context` and returns it with the fallback reason.
    ///
    /// - Returns: `(unlit, reason)` when setup succeeds; `(nil, reason + "; unlit: <error>")` when it throws;
    ///   `(nil, reason)` when `unlit` is nil (nothing to draw yet). The caller releases its lit objects first.
    /// Cost: one `setup` of `unlit`. Deterministic.
    public static func start<Scene: RenderScene>(_ unlit: Scene?, reason: String,
                                                 context: RenderContext) -> (scene: Scene?, reason: String) {
        guard let unlit else { return (nil, reason) }
        do {
            try unlit.setup(context)
            return (unlit, reason)
        } catch {
            return (nil, reason + "; unlit: \(error)")
        }
    }
}
