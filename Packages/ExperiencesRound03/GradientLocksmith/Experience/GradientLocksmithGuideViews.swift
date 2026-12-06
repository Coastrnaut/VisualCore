// GradientLocksmithGuideViews — feature R03-G06-07 T-R03G0607-022 (agent F) (plan §Project Structure;
// contracts/guide.md §GradientLocksmithExperience (iOS); owner reuse ruling of 2026-12-03). Gradient Locksmith's
// level list and guide panel are the shared `VisualCoreUI` views, in the shape of Color Alchemy Spires' R03-G05-07
// file, so nothing is copied from another game:
// - `GradientLocksmithLevelListView(list:progress:)` is `LevelListView<LockLevelRules>`: 5 band sections of
//   44-point cells scaled with `HUDScale`, scrolled to the last opened level; a locked cell reports the typed refusal
//   through `onRefused`; identifiers default to `LockLevelRules.idPrefix` without its "-" ("gl.levels",
//   "gl.band.b", "gl.level.023"); the all-solved header is `LockLevelRules.completeHeader`.
// - `GradientLocksmithGuideView()` is `GuidePanelView` with the identifier prefix "gl" ("gl.guide",
//   "gl.guide.text", "gl.guide.acknowledge", "gl.guide.hint", "gl.guide.note"): instruction, idea card or
//   feedback, "Got it", a "Hint" button whose accessibility value is the hint ladder level, and the note line for the
//   clue-fallback notice; each new sentence is announced. The argument-free initialiser is module-internal, so it
//   never meets another game's (each is internal to its own Experience module).
#if os(iOS)
import GradientLocksmithCore
import VisualCoreUI

/// The level list of Gradient Locksmith: the shared level list over Locksmith's rules (5 bands of 20 levels).
/// Cost and determinism are the shared view's: O(levels) to build, no clock or random source.
public typealias GradientLocksmithLevelListView = LevelListView<LockLevelRules>

/// The guide panel of Gradient Locksmith: the shared guide panel with the identifier prefix "gl".
public typealias GradientLocksmithGuideView = GuidePanelView

extension GuidePanelView {
    /// Gradient Locksmith's guide panel: empty, hint level 0, no note, identifiers "gl.guide…". Cost: O(1).
    /// Deterministic.
    convenience init() {
        self.init(identifierPrefix: "gl")
    }
}
#endif
