// HarmonicHelixGuideView — feature R03-G01-07 T-R03G0107-017 (agent C), moved to the shared
// `VisualCoreUI.GuidePanelView` by R03-G02-07 T-R03G0207-024 (agent J; research "Implement amendments" item 1, owner
// reuse ruling). Harmonic Helix keeps its name as a typealias and its argument-free initialiser as a module-internal
// convenience initialiser (internal, so it never meets another game's); behaviour, titles, the hint value and the
// accessibility identifiers ("hh.guide", "hh.guide.text", "hh.guide.acknowledge", "hh.guide.hint") are unchanged.
#if os(iOS)
import VisualCoreUI

/// The guide panel of Harmonic Helix: the shared guide panel with the identifier prefix "hh".
public typealias HarmonicHelixGuideView = GuidePanelView

extension GuidePanelView {
    /// Harmonic Helix's guide panel: empty, hint level 0, identifiers "hh.guide…". Cost: O(1).
    convenience init() {
        self.init(identifierPrefix: "hh")
    }
}
#endif
