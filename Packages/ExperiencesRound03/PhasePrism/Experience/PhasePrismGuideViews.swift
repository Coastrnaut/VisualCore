// PhasePrismGuideViews — feature R03-G08-07 T-R03G0807-020 (agent F) (plan §Project Structure;
// contracts/guide.md §PhasePrismExperience (iOS); owner reuse ruling of 2026-12-03). Phase Prism's level list and
// guide panel are the shared `VisualCoreUI` views, in the shape of Bessel Fountain's R03-G07-07 file, so nothing is
// copied from another game:
// - `PhasePrismLevelListView(list:progress:)` is `LevelListView<PrismLevelRules>`: 5 band sections of 44-point cells
//   scaled with `HUDScale`, scrolled to the last opened level; a locked cell reports the typed refusal through
//   `onRefused`; identifiers default to `PrismLevelRules.idPrefix` without its "-" ("pp.levels", "pp.band.b",
//   "pp.level.023"); the all-solved header is `PrismLevelRules.completeHeader` ("Every crystal shines").
// - `PhasePrismGuideView()` is `GuidePanelView` with the identifier prefix "pp" ("pp.guide", "pp.guide.text",
//   "pp.guide.acknowledge", "pp.guide.hint", "pp.guide.note"): instruction, idea card or feedback, "Got it", a "Hint"
//   button whose accessibility value is the hint ladder level, and the note line for the clue-fallback notice; each
//   new sentence is announced. The argument-free initialiser is module-internal, so it never meets another game's
//   (each is internal to its own Experience module).
#if os(iOS)
import PhasePrismCore
import VisualCoreUI

/// The level list of Phase Prism: the shared level list over Phase Prism's rules (5 bands of 20 levels).
/// Cost and determinism are the shared view's: O(levels) to build, no clock or random source.
public typealias PhasePrismLevelListView = LevelListView<PrismLevelRules>

/// The guide panel of Phase Prism: the shared guide panel with the identifier prefix "pp".
public typealias PhasePrismGuideView = GuidePanelView

extension GuidePanelView {
    /// Phase Prism's guide panel: empty, hint level 0, no note, identifiers "pp.guide…". Cost: O(1).
    /// Deterministic.
    convenience init() {
        self.init(identifierPrefix: "pp")
    }
}
#endif
