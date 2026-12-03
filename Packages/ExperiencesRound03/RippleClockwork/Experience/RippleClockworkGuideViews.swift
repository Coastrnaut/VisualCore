// RippleClockworkGuideViews — feature R03-G02-07 T-R03G0207-024 (agent J; research "Implement amendments" item 1,
// owner reuse ruling; contracts/guide.md §iOS (Ripple)). Ripple Clockwork's level list and guide panel are the shared
// `VisualCoreUI` views, so nothing is copied from Harmonic Helix:
// - `RippleClockworkLevelListView(list:progress:)` is `LevelListView<ClockLevelRules>`: 5 band sections of 44-point
//   cells scaled with `HUDScale`, scrolled to the last opened level; a locked cell reports the typed refusal through
//   `onRefused`; identifiers default to `ClockLevelRules.idPrefix` without its "-" ("rc.levels", "rc.band.b",
//   "rc.level.023"); the all-solved header is `ClockLevelRules.completeHeader`.
// - `RippleClockworkGuideView()` is `GuidePanelView` with the identifier prefix "rc" ("rc.guide", "rc.guide.text",
//   "rc.guide.acknowledge", "rc.guide.hint"): instruction, idea card or feedback, "Got it" and a "Hint" button whose
//   accessibility value is the hint ladder level; each new sentence is announced. The argument-free initialiser is
//   module-internal, so it never meets another game's.
#if os(iOS)
import RippleClockworkCore
import VisualCoreUI

/// The level list of Ripple Clockwork: the shared level list over Ripple's rules (5 bands of 20 levels).
public typealias RippleClockworkLevelListView = LevelListView<ClockLevelRules>

/// The guide panel of Ripple Clockwork: the shared guide panel with the identifier prefix "rc".
public typealias RippleClockworkGuideView = GuidePanelView

extension GuidePanelView {
    /// Ripple Clockwork's guide panel: empty, hint level 0, identifiers "rc.guide…". Cost: O(1).
    convenience init() {
        self.init(identifierPrefix: "rc")
    }
}
#endif
