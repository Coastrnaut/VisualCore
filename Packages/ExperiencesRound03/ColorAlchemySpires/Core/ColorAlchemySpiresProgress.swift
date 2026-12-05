// ColorAlchemySpiresProgress — feature R03-G05-07 T-R03G0507-009 (agent B) (FR-R03G0507-002 … 004, 011; US2; research
// D3; data-model.md; contract specs/r03-g05-07-onboarding-progression-and-accessib/contracts/guide.md §Color Alchemy
// Spires Core). Color Alchemy Spires' configuration of the shared VisualCore progression (`LevelProgressRules`,
// `LevelProgress`, `LevelList` in VisualCoreSimulation): level ids "cas-001" … "cas-100" in 5 bands of 20 (the
// R03-G05-03 curriculum order), band b + 1 opened by 10 solved levels of band b, a 4-step tutorial, the 8 idea-card
// levels (the authored levels whose idea is not `oneBeam` or `liftFirst`), the reason code "r3-g05.progress" and the
// complete header "Every beam arrives".
//
// No logic lives here: the opening rule, the canonical encoding, the decode refusals and the level list are the shared
// ones (owner reuse ruling 2026-12-03), so Spires, Archipelago, Prism, Ripple and Harmonic Helix cannot drift apart.
// Constants only; no clock, no random source.
import VisualCoreSimulation

/// The progression constants of Color Alchemy Spires (spec FR-R03G0507-002 … 004, 011; research D3).
///
/// Range: fixed values (see each member). Cost: O(1) per read. Deterministic.
public enum SpireLevelRules: LevelProgressRules {
    /// The id prefix: "cas-" (ids "cas-001" … "cas-100", R03-G05-03 curriculum order).
    public static var idPrefix: String { "cas-" }
    /// The curriculum's level count: 100.
    public static var levelCount: Int { 100 }
    /// Levels per band: 20 (5 bands).
    public static var perBand: Int { 20 }
    /// Solved levels of band b that open the first level of band b + 1: 10.
    public static var bandOpening: Int { 10 }
    /// The finished tutorial step: 4 (the steps `place`, `check`, `lift`, `free`).
    public static var finishedStep: Int { 4 }
    /// The 8 idea-card levels, sorted: cas-021, cas-022, cas-041, cas-042, cas-061, cas-062, cas-081, cas-082 (the
    /// authored levels of bands 2 … 5; band 1's `oneBeam` and `liftFirst` levels are taught by the tutorial instead).
    public static var cardIDs: [String] {
        ["cas-021", "cas-022", "cas-041", "cas-042", "cas-061", "cas-062", "cas-081", "cas-082"]
    }
    /// The stable reason code of every progress decode refusal: "r3-g05.progress".
    public static var reasonCode: String { "r3-g05.progress" }
    /// The level-list header once every level is solved: "Every beam arrives".
    public static var completeHeader: String { "Every beam arrives" }
}

/// The Color Alchemy Spires player progress: the shared `LevelProgress` under ``SpireLevelRules`` (schema 1, canonical
/// encoding at most 16,384 bytes, below 4 KB for 100 levels). Deterministic.
public typealias SpireProgress = LevelProgress<SpireLevelRules>

/// The Color Alchemy Spires level list: the shared `LevelList` under ``SpireLevelRules`` (100 entries in 5 bands of
/// 20). Cost: O(100 · solved) to build. Deterministic.
public typealias SpireLevelList = LevelList<SpireLevelRules>
