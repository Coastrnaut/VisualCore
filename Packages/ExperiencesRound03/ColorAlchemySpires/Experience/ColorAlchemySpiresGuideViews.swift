// ColorAlchemySpiresGuideViews — feature R03-G05-07 T-R03G0507-018 (agent F) (plan §Project Structure;
// contracts/guide.md §ColorAlchemySpiresExperience (iOS); owner reuse ruling of 2026-12-03). Color Alchemy Spires'
// level list and guide panel are the shared `VisualCoreUI` views, in the shape of Prism Symphony's R03-G03-07 and
// Harmonic Archipelago's R03-G04-07 files, so nothing is copied from another game:
// - `ColorAlchemySpiresLevelListView(list:progress:)` is `LevelListView<SpireLevelRules>`: 5 band sections of
//   44-point cells scaled with `HUDScale`, scrolled to the last opened level; a locked cell reports the typed refusal
//   through `onRefused`; identifiers default to `SpireLevelRules.idPrefix` without its "-" ("cas.levels",
//   "cas.band.b", "cas.level.023"); the all-solved header is `SpireLevelRules.completeHeader`.
// - `ColorAlchemySpiresGuideView()` is `GuidePanelView` with the identifier prefix "cas" ("cas.guide",
//   "cas.guide.text", "cas.guide.acknowledge", "cas.guide.hint", "cas.guide.note"): instruction, idea card or
//   feedback, "Got it", a "Hint" button whose accessibility value is the hint ladder level, and the note line for the
//   clue-fallback notice; each new sentence is announced. The argument-free initialiser is module-internal, so it
//   never meets another game's (each is internal to its own Experience module).
#if os(iOS)
import ColorAlchemySpiresCore
import VisualCoreUI

/// The level list of Color Alchemy Spires: the shared level list over Spires' rules (5 bands of 20 levels).
/// Cost and determinism are the shared view's: O(levels) to build, no clock or random source.
public typealias ColorAlchemySpiresLevelListView = LevelListView<SpireLevelRules>

/// The guide panel of Color Alchemy Spires: the shared guide panel with the identifier prefix "cas".
public typealias ColorAlchemySpiresGuideView = GuidePanelView

extension GuidePanelView {
    /// Color Alchemy Spires' guide panel: empty, hint level 0, no note, identifiers "cas.guide…". Cost: O(1).
    /// Deterministic.
    convenience init() {
        self.init(identifierPrefix: "cas")
    }
}
#endif
