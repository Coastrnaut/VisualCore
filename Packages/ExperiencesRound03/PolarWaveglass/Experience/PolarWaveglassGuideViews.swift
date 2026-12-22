// PolarWaveglassGuideViews — feature R03-G09-07 T-R03G0907-020 (agent F) (plan §Project Structure;
// contracts/guide.md §PolarWaveglassExperience (iOS); owner reuse ruling of 2026-12-03). Polar Waveglass's level list
// and guide panel are the shared `VisualCoreUI` views, in the shape of Phase Prism's R03-G08-07 file, so nothing is
// copied from another game:
// - `PolarWaveglassLevelListView(list:progress:)` is `LevelListView<PolarLevelRules>`: 5 band sections of 44-point
//   cells scaled with `HUDScale`, scrolled to the last opened level; a locked cell reports the typed refusal through
//   `onRefused`; identifiers default to `PolarLevelRules.idPrefix` without its "-" ("pw.levels", "pw.band.b",
//   "pw.level.023"); the all-solved header is `PolarLevelRules.completeHeader`.
// - `PolarWaveglassGuideView()` is `GuidePanelView` with the identifier prefix "pw" ("pw.guide", "pw.guide.text",
//   "pw.guide.acknowledge", "pw.guide.hint", "pw.guide.note"): instruction, idea card or feedback, "Got it", a "Hint"
//   button whose accessibility value is the hint ladder level, and the note line for the clue-fallback notice; each
//   new sentence is announced. The argument-free initialiser is module-internal, so it never meets another game's
//   (each is internal to its own Experience module).
#if os(iOS)
import PolarWaveglassCore
import VisualCoreUI

/// The level list of Polar Waveglass: the shared level list over Polar Waveglass's rules (5 bands of 20 levels).
/// Cost and determinism are the shared view's: O(levels) to build, no clock or random source.
public typealias PolarWaveglassLevelListView = LevelListView<PolarLevelRules>

/// The guide panel of Polar Waveglass: the shared guide panel with the identifier prefix "pw".
public typealias PolarWaveglassGuideView = GuidePanelView

extension GuidePanelView {
    /// Polar Waveglass's guide panel: empty, hint level 0, no note, identifiers "pw.guide…". Cost: O(1).
    /// Deterministic.
    convenience init() {
        self.init(identifierPrefix: "pw")
    }
}
#endif
