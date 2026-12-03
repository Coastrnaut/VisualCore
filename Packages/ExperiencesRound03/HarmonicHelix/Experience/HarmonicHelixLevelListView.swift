// HarmonicHelixLevelListView — feature R03-G01-07 T-R03G0107-017 (agent C), moved to the shared
// `VisualCoreUI.LevelListView` by R03-G02-07 T-R03G0207-024 (agent J; research "Implement amendments" item 1, owner
// reuse ruling). Harmonic Helix keeps its names as typealiases; behaviour, layout, labels and accessibility
// identifiers are unchanged: the identifier prefix defaults to `HelixLevelRules.idPrefix` without its "-", so the
// view is still "hh.levels", band b "hh.band.b" and level 23 "hh.level.023"; the all-solved header is
// `HelixLevelRules.completeHeader` ("Every braid threaded").
#if os(iOS)
import HarmonicHelixCore
import VisualCoreUI

/// The level list of Harmonic Helix: the shared level list over Helix's rules (5 bands of 20 levels).
public typealias HarmonicHelixLevelListView = LevelListView<HelixLevelRules>

/// One level cell of `HarmonicHelixLevelListView`: the shared level cell.
public typealias HarmonicHelixLevelCell = LevelListCell
#endif
