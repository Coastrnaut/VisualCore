// PhasePrismProgress — feature R03-G08-07 T-R03G0807-011 (agent B) (FR-R03G0807-002 … 004, 011; US2; research
// D3; data-model.md; contracts/guide.md §PhasePrismCore). Phase Prism's configuration of the shared VisualCore
// progression (`LevelProgressRules`, `LevelProgress`, `LevelList` in VisualCoreSimulation): level ids "pp-001" …
// "pp-100" in 5 bands of 20 (the R03-G08-03 curriculum order), band b + 1 opened by 10 solved levels of band b, a
// 4-step tutorial, the 8 idea-card levels (the authored levels whose idea is not `beads` or `turnBack`), the reason
// code "r3-g08.progress" and the complete header "Every crystal shines".
//
// No logic lives here: the opening rule, the canonical encoding, the decode refusals and the level list are the shared
// ones (owner reuse ruling 2026-12-03), so Prism, Fountain, Locksmith, Spires, Archipelago, Prism Symphony, Ripple and
// Harmonic Helix cannot drift apart. Constants only; no clock, no random source.
import VisualCoreSimulation

/// The progression constants of Phase Prism (spec FR-R03G0807-002 … 004, 011; research D3).
///
/// Range: fixed values (see each member). Cost: O(1) per read. Deterministic.
public enum PrismLevelRules: LevelProgressRules {
    /// The id prefix: "pp-" (ids "pp-001" … "pp-100", R03-G08-03 curriculum order).
    public static var idPrefix: String { "pp-" }
    /// The curriculum's level count: 100.
    public static var levelCount: Int { 100 }
    /// Levels per band: 20 (5 bands).
    public static var perBand: Int { 20 }
    /// Solved levels of band b that open the first level of band b + 1: 10.
    public static var bandOpening: Int { 10 }
    /// The finished tutorial step: 4 (the steps `turn`, `check`, `back`, `free`).
    public static var finishedStep: Int { 4 }
    /// The 8 idea-card levels, sorted: pp-021, pp-022, pp-041, pp-042, pp-061, pp-062, pp-081, pp-082 (the authored
    /// levels of bands 2 … 5; band 1's `beads` and `turnBack` levels are taught by the tutorial instead).
    public static var cardIDs: [String] {
        ["pp-021", "pp-022", "pp-041", "pp-042", "pp-061", "pp-062", "pp-081", "pp-082"]
    }
    /// The stable reason code of every progress decode refusal: "r3-g08.progress".
    public static var reasonCode: String { "r3-g08.progress" }
    /// The level-list header once every level is solved: "Every crystal shines".
    public static var completeHeader: String { "Every crystal shines" }
}

/// The Phase Prism player progress: the shared `LevelProgress` under ``PrismLevelRules`` (schema 1, canonical
/// encoding at most 16,384 bytes, below 4 KB for 100 levels). Deterministic.
public typealias PrismProgress = LevelProgress<PrismLevelRules>

/// The Phase Prism level list: the shared `LevelList` under ``PrismLevelRules`` (100 entries in 5 bands of 20).
/// Cost: O(100 · solved) to build. Deterministic.
public typealias PrismLevelList = LevelList<PrismLevelRules>
