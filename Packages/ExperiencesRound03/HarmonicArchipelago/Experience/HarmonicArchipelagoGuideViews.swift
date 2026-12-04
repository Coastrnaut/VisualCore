// HarmonicArchipelagoGuideViews — feature R03-G04-07 T-R03G0407-021 (agent G) (FR-R03G0407-004, 005; plan
// §Project Structure; contracts/guide.md §HarmonicArchipelagoExperience; owner reuse ruling of 2026-12-03). Harmonic
// Archipelago's level list and guide panel are the shared `VisualCoreUI` views, in the shape of Prism Symphony's
// R03-G03-07 file, so nothing is copied from another game:
// - `HarmonicArchipelagoLevelListView(list:progress:)` is `LevelListView<ArchipelagoLevelRules>`: 5 band sections of
//   44-point cells scaled with `HUDScale`, scrolled to the last opened level; a locked cell reports the typed refusal
//   through `onRefused`; identifiers default to `ArchipelagoLevelRules.idPrefix` without its "-" ("ha.levels",
//   "ha.band.b", "ha.level.023"); the all-solved header is `ArchipelagoLevelRules.completeHeader`.
// - `HarmonicArchipelagoGuideView()` is `GuidePanelView` with the identifier prefix "ha" ("ha.guide",
//   "ha.guide.text", "ha.guide.acknowledge", "ha.guide.hint", "ha.guide.note"): instruction, idea card or feedback,
//   "Got it", a "Hint" button whose accessibility value is the hint ladder level, and the note line for the
//   clue-fallback notice; each new sentence is announced. The argument-free initialiser is module-internal, so it
//   never meets another game's (each is internal to its own Experience module).
#if os(iOS)
import HarmonicArchipelagoCore
import VisualCoreUI

/// The level list of Harmonic Archipelago: the shared level list over Archipelago's rules (5 bands of 20 levels).
/// Cost and determinism are the shared view's: O(levels) to build, no clock or random source.
public typealias HarmonicArchipelagoLevelListView = LevelListView<ArchipelagoLevelRules>

/// The guide panel of Harmonic Archipelago: the shared guide panel with the identifier prefix "ha".
public typealias HarmonicArchipelagoGuideView = GuidePanelView

extension GuidePanelView {
    /// Harmonic Archipelago's guide panel: empty, hint level 0, no note, identifiers "ha.guide…". Cost: O(1).
    /// Deterministic.
    convenience init() {
        self.init(identifierPrefix: "ha")
    }
}
#endif
