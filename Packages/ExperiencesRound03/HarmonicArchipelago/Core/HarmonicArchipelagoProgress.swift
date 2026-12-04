// HarmonicArchipelagoProgress — feature R03-G04-07 T-R03G0407-011 (agent C) (FR-R03G0407-002 … 004, 011; US2; research
// D3; data-model.md; contract specs/r03-g04-07-onboarding-progression-and-accessib/contracts/guide.md §Harmonic
// Archipelago Core). Harmonic Archipelago's configuration of the shared VisualCore progression (`LevelProgressRules`,
// `LevelProgress`, `LevelList` in VisualCoreSimulation): level ids "ha-001" … "ha-100" in 5 bands of 20 (the
// R03-G04-03 curriculum order), band b + 1 opened by 10 solved levels of band b, a 4-step tutorial, the 8 idea-card
// levels (the authored levels whose idea is not `oneBridge` or `tuneBack`), the reason code "r3-g04.progress" and the
// complete header "Every bridge holds".
//
// No logic lives here: the opening rule, the canonical encoding, the decode refusals and the level list are the shared
// ones (owner reuse ruling 2026-12-03), so Archipelago, Prism, Ripple and Harmonic Helix cannot drift apart. Constants
// only; no clock, no random source.
import VisualCoreSimulation

/// The progression constants of Harmonic Archipelago (spec FR-R03G0407-002 … 004, 011; research D3).
///
/// Range: fixed values (see each member). Cost: O(1) per read. Deterministic.
public enum ArchipelagoLevelRules: LevelProgressRules {
    /// The id prefix: "ha-" (ids "ha-001" … "ha-100", R03-G04-03 curriculum order).
    public static var idPrefix: String { "ha-" }
    /// The curriculum's level count: 100.
    public static var levelCount: Int { 100 }
    /// Levels per band: 20 (5 bands).
    public static var perBand: Int { 20 }
    /// Solved levels of band b that open the first level of band b + 1: 10.
    public static var bandOpening: Int { 10 }
    /// The finished tutorial step: 4 (the steps `tune`, `check`, `back`, `free`).
    public static var finishedStep: Int { 4 }
    /// The 8 idea-card levels, sorted: ha-021, ha-022, ha-041, ha-042, ha-061, ha-062, ha-081, ha-082 (the authored
    /// levels of bands 2 … 5; band 1's `oneBridge` and `tuneBack` levels are taught by the tutorial instead).
    public static var cardIDs: [String] {
        ["ha-021", "ha-022", "ha-041", "ha-042", "ha-061", "ha-062", "ha-081", "ha-082"]
    }
    /// The stable reason code of every progress decode refusal: "r3-g04.progress".
    public static var reasonCode: String { "r3-g04.progress" }
    /// The level-list header once every level is solved: "Every bridge holds".
    public static var completeHeader: String { "Every bridge holds" }
}

/// The Harmonic Archipelago player progress: the shared `LevelProgress` under ``ArchipelagoLevelRules`` (schema 1,
/// canonical encoding at most 16,384 bytes, below 4 KB for 100 levels). Deterministic.
public typealias ArchipelagoProgress = LevelProgress<ArchipelagoLevelRules>

/// The Harmonic Archipelago level list: the shared `LevelList` under ``ArchipelagoLevelRules`` (100 entries in 5 bands
/// of 20). Cost: O(100 · solved) to build. Deterministic.
public typealias ArchipelagoLevelList = LevelList<ArchipelagoLevelRules>
