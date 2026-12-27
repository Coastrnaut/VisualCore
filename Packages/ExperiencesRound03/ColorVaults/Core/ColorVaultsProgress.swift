// ColorVaultsProgress — feature R03-G16-07 T-R03G1607-005 (agent A) (FR-R03G1607-003, 004, 011; US2; research D3;
// data-model.md §Core values; contracts/core.md). Color Vaults' configuration of the shared VisualCore progression
// (`LevelProgressRules`, `LevelProgress`, `LevelList` in VisualCoreSimulation): level ids "cv-001" … "cv-100" in 5
// bands of 20 (the R03-G16-03 curriculum order), band b + 1 opened by 10 solved levels of band b, a 4-step tutorial,
// the 8 idea-card levels, the reason code "r3-g16.progress" and the complete header "Every vault is open".
//
// No logic lives here: the opening rule, the canonical encoding, the decode refusals, the level list and the hint
// ladder are the shared ones. Constants only; no clock, no random source.
import VisualCoreSimulation

/// The progression constants of Color Vaults (FR-R03G1607-003, 004, 011).
///
/// Range: fixed values (see each member). Cost: O(1) per read. Deterministic.
public enum VaultLevelRules: LevelProgressRules {
    /// The id prefix: "cv-" (ids "cv-001" … "cv-100", curriculum order). Range: fixed. Cost: O(1). Deterministic.
    public static var idPrefix: String { "cv-" }
    /// The curriculum's level count: 100. Range: fixed. Cost: O(1). Deterministic.
    public static var levelCount: Int { 100 }
    /// Levels per band: 20 (5 bands). Range: fixed. Cost: O(1). Deterministic.
    public static var perBand: Int { 20 }
    /// Solved levels of band b that open the first level of band b + 1: 10. Range: fixed. Cost: O(1). Deterministic.
    public static var bandOpening: Int { 10 }
    /// The finished tutorial step: 4 (after the steps `turn`, `check`, `ring`, `free`). Range: fixed. Cost: O(1).
    /// Deterministic.
    public static var finishedStep: Int { 4 }
    /// The 8 idea-card levels, sorted: the two authored levels of each of the bands 2 … 5.
    ///
    /// Range: fixed; unique catalog ids. Cost: O(8). Deterministic.
    public static var cardIDs: [String] {
        ["cv-021", "cv-022", "cv-041", "cv-042", "cv-061", "cv-062", "cv-081", "cv-082"]
    }
    /// The stable reason code of every progress error: "r3-g16.progress". Range: fixed. Cost: O(1). Deterministic.
    public static var reasonCode: String { "r3-g16.progress" }
    /// The level list's header once every level is solved: "Every vault is open". Range: fixed. Cost: O(1).
    /// Deterministic.
    public static var completeHeader: String { "Every vault is open" }
}

/// The Color Vaults player progress: the shared `LevelProgress` under ``VaultLevelRules``.
///
/// Range: schema 1; canonical encoding at most 16,384 bytes. Cost: the shared type's. Deterministic.
public typealias VaultProgress = LevelProgress<VaultLevelRules>

/// The Color Vaults level list: the shared `LevelList` under ``VaultLevelRules``.
///
/// Range: 100 entries in 5 bands of 20. Cost: O(100 · solved) to build. Deterministic.
public typealias VaultLevelList = LevelList<VaultLevelRules>
