// PrismSymphonyGuideViews — feature R03-G03-07 T-R03G0307-020 (agent G; contracts/guide.md §iOS (Prism); owner reuse
// ruling). Prism Symphony's level list and guide panel are the shared `VisualCoreUI` views, so nothing is copied
// from Ripple Clockwork or Harmonic Helix:
// - `PrismSymphonyLevelListView(list:progress:)` is `LevelListView<PrismLevelRules>`: 5 band sections of 44-point
//   cells scaled with `HUDScale`, scrolled to the last opened level; a locked cell reports the typed refusal through
//   `onRefused`; identifiers default to `PrismLevelRules.idPrefix` without its "-" ("ps.levels", "ps.band.b",
//   "ps.level.023"); the all-solved header is `PrismLevelRules.completeHeader`.
// - `PrismSymphonyGuideView()` is `GuidePanelView` with the identifier prefix "ps" ("ps.guide", "ps.guide.text",
//   "ps.guide.acknowledge", "ps.guide.hint", "ps.guide.note"): instruction, idea card or feedback, "Got it", a "Hint"
//   button whose accessibility value is the hint ladder level, and the note line for the clue-fallback notice; each
//   new sentence is announced. The argument-free initialiser is module-internal, so it never meets Ripple
//   Clockwork's (also module-internal, in RippleClockworkExperience).
#if os(iOS)
import PrismSymphonyCore
import VisualCoreUI

/// The level list of Prism Symphony: the shared level list over Prism's rules (5 bands of 20 levels).
public typealias PrismSymphonyLevelListView = LevelListView<PrismLevelRules>

/// The guide panel of Prism Symphony: the shared guide panel with the identifier prefix "ps".
public typealias PrismSymphonyGuideView = GuidePanelView

extension GuidePanelView {
    /// Prism Symphony's guide panel: empty, hint level 0, no note, identifiers "ps.guide…". Cost: O(1).
    convenience init() {
        self.init(identifierPrefix: "ps")
    }
}
#endif
