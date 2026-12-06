// BesselFountainProgress — feature R03-G07-07 T-R03G0707-011 (agent B) (FR-R03G0707-002 … 004, 011; US2; research
// D3; data-model.md; contracts/guide.md §BesselFountainCore). Bessel Fountain's configuration of the shared VisualCore
// progression (`LevelProgressRules`, `LevelProgress`, `LevelList` in VisualCoreSimulation): level ids "bf-001" …
// "bf-100" in 5 bands of 20 (the R03-G07-03 curriculum order), band b + 1 opened by 10 solved levels of band b, a
// 4-step tutorial, the 8 idea-card levels (the authored levels whose idea is not `oneCrown` or `lower`), the reason
// code "r3-g07.progress" and the complete header "Every fountain rises".
//
// No logic lives here: the opening rule, the canonical encoding, the decode refusals and the level list are the shared
// ones (owner reuse ruling 2026-12-03), so Fountain, Locksmith, Spires, Archipelago, Prism, Ripple and Harmonic Helix
// cannot drift apart. Constants only; no clock, no random source.
import VisualCoreSimulation

/// The progression constants of Bessel Fountain (spec FR-R03G0707-002 … 004, 011; research D3).
///
/// Range: fixed values (see each member). Cost: O(1) per read. Deterministic.
public enum FountainLevelRules: LevelProgressRules {
    /// The id prefix: "bf-" (ids "bf-001" … "bf-100", R03-G07-03 curriculum order).
    public static var idPrefix: String { "bf-" }
    /// The curriculum's level count: 100.
    public static var levelCount: Int { 100 }
    /// Levels per band: 20 (5 bands).
    public static var perBand: Int { 20 }
    /// Solved levels of band b that open the first level of band b + 1: 10.
    public static var bandOpening: Int { 10 }
    /// The finished tutorial step: 4 (the steps `step`, `check`, `lower`, `free`).
    public static var finishedStep: Int { 4 }
    /// The 8 idea-card levels, sorted: bf-021, bf-022, bf-041, bf-042, bf-061, bf-062, bf-081, bf-082 (the authored
    /// levels of bands 2 … 5; band 1's `oneCrown` and `lower` levels are taught by the tutorial instead).
    public static var cardIDs: [String] {
        ["bf-021", "bf-022", "bf-041", "bf-042", "bf-061", "bf-062", "bf-081", "bf-082"]
    }
    /// The stable reason code of every progress decode refusal: "r3-g07.progress".
    public static var reasonCode: String { "r3-g07.progress" }
    /// The level-list header once every level is solved: "Every fountain rises".
    public static var completeHeader: String { "Every fountain rises" }
}

/// The Bessel Fountain player progress: the shared `LevelProgress` under ``FountainLevelRules`` (schema 1, canonical
/// encoding at most 16,384 bytes, below 4 KB for 100 levels). Deterministic.
public typealias FountainProgress = LevelProgress<FountainLevelRules>

/// The Bessel Fountain level list: the shared `LevelList` under ``FountainLevelRules`` (100 entries in 5 bands of 20).
/// Cost: O(100 · solved) to build. Deterministic.
public typealias FountainLevelList = LevelList<FountainLevelRules>
