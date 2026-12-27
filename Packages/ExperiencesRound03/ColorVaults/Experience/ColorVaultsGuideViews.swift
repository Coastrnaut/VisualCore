// ColorVaultsGuideViews — feature R03-G16-07 T-R03G1607-010 (agent C) (FR-R03G1607-004, 009; contracts/experience.md
// §ColorVaultsExperience additions; owner reuse ruling of 2026-12-03). Color Vaults' level list and guide panel are
// the shared `VisualCoreUI` views over the vault rules, so no view body is written or copied here:
// - `ColorVaultsLevelListView(list:progress:)` is `LevelListView<VaultLevelRules>`: 5 band sections of 20 cells, each
//   at least 44 points and scaled with `HUDScale`, scrolled to the last opened level; a locked cell reports the typed
//   refusal through `onRefused`; identifiers default to `VaultLevelRules.idPrefix` without its "-" ("cv.levels",
//   "cv.band.b", "cv.level.023"); the all-solved header is `VaultLevelRules.completeHeader`.
// - `ColorVaultsGuideView()` is `GuidePanelView` with the identifier prefix "cv" ("cv.guide", "cv.guide.text",
//   "cv.guide.acknowledge", "cv.guide.hint", "cv.guide.note"): instruction, idea card or check sentence, "Got it", a
//   "Hint" button whose accessibility value is the hint ladder level, and the note line for the clue-fallback notice
//   (`VaultComfortMapping.notice`); each new sentence is announced. The argument-free initialiser is internal to this
//   module, so it never meets another game's.
#if os(iOS)
import ColorVaultsCore
import VisualCoreUI

/// The level list of Color Vaults: the shared level list over the vault rules (5 bands of 20 levels).
///
/// Range: any list and progress of `VaultLevelRules`. Cost and determinism are the shared view's: O(levels) to build,
/// no clock or random source.
public typealias ColorVaultsLevelListView = LevelListView<VaultLevelRules>

/// The guide panel of Color Vaults: the shared guide panel, made with the identifier prefix "cv".
///
/// Range: any sentence, hint level 0 … 3. Cost and determinism are the shared view's: O(text) per change, no clock or
/// random source.
public typealias ColorVaultsGuideView = GuidePanelView

extension GuidePanelView {
    /// Color Vaults' guide panel: empty, hint level 0, no note, identifiers "cv.guide…". Cost: O(1). Deterministic.
    convenience init() {
        self.init(identifierPrefix: "cv")
    }
}
#endif
