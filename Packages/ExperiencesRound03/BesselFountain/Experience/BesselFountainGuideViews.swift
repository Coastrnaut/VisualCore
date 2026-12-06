// BesselFountainGuideViews — feature R03-G07-07 T-R03G0707-020 (agent F) (plan §Project Structure;
// contracts/guide.md §BesselFountainExperience (iOS); owner reuse ruling of 2026-12-03). Bessel Fountain's level list
// and guide panel are the shared `VisualCoreUI` views, in the shape of Gradient Locksmith's R03-G06-07 file, so
// nothing is copied from another game:
// - `BesselFountainLevelListView(list:progress:)` is `LevelListView<FountainLevelRules>`: 5 band sections of 44-point
//   cells scaled with `HUDScale`, scrolled to the last opened level; a locked cell reports the typed refusal through
//   `onRefused`; identifiers default to `FountainLevelRules.idPrefix` without its "-" ("bf.levels", "bf.band.b",
//   "bf.level.023"); the all-solved header is `FountainLevelRules.completeHeader`.
// - `BesselFountainGuideView()` is `GuidePanelView` with the identifier prefix "bf" ("bf.guide", "bf.guide.text",
//   "bf.guide.acknowledge", "bf.guide.hint", "bf.guide.note"): instruction, idea card or feedback, "Got it", a "Hint"
//   button whose accessibility value is the hint ladder level, and the note line for the clue-fallback notice; each
//   new sentence is announced. The argument-free initialiser is module-internal, so it never meets another game's
//   (each is internal to its own Experience module).
#if os(iOS)
import BesselFountainCore
import VisualCoreUI

/// The level list of Bessel Fountain: the shared level list over Bessel Fountain's rules (5 bands of 20 levels).
/// Cost and determinism are the shared view's: O(levels) to build, no clock or random source.
public typealias BesselFountainLevelListView = LevelListView<FountainLevelRules>

/// The guide panel of Bessel Fountain: the shared guide panel with the identifier prefix "bf".
public typealias BesselFountainGuideView = GuidePanelView

extension GuidePanelView {
    /// Bessel Fountain's guide panel: empty, hint level 0, no note, identifiers "bf.guide…". Cost: O(1).
    /// Deterministic.
    convenience init() {
        self.init(identifierPrefix: "bf")
    }
}
#endif
