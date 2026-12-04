// PrismSymphonyProgress — feature R03-G03-07 T-R03G0307-012 (agent D) (FR-R03G0307-002 … 004; US2; research D4;
// data-model.md; contract specs/r03-g03-07-onboarding-progression-and-accessib/contracts/guide.md §Prism Symphony
// Core). Prism Symphony's configuration of the shared VisualCore progression (`LevelProgressRules`, `LevelProgress`,
// `LevelList` in VisualCoreSimulation): level ids "ps-001" … "ps-100" in 5 bands of 20, band b + 1 opened by 10
// solved levels of band b, a 4-step tutorial, the 8 idea-card levels (the authored levels whose idea is not
// `oneChord` or `turnBack`), the reason code "r3-g03.progress" and the complete header "Every chord in tune".
//
// No logic lives here: the opening rule, the canonical encoding, the decode refusals and the level list are the shared
// ones (owner reuse ruling 2026-12-03), so Prism, Ripple and Harmonic Helix cannot drift apart. Constants only; no
// clock, no random source.
import VisualCoreSimulation

/// The progression constants of Prism Symphony (spec FR-R03G0307-002 … 004; research D4).
///
/// Range: fixed values (see each member). Cost: O(1) per read. Deterministic.
public enum PrismLevelRules: LevelProgressRules {
    /// The id prefix: "ps-" (ids "ps-001" … "ps-100", R03-G03-03 catalog order).
    public static var idPrefix: String { "ps-" }
    /// The catalog's level count: 100.
    public static var levelCount: Int { 100 }
    /// Levels per band: 20 (5 bands).
    public static var perBand: Int { 20 }
    /// Solved levels of band b that open the first level of band b + 1: 10.
    public static var bandOpening: Int { 10 }
    /// The finished tutorial step: 4 (the steps `turn`, `check`, `back`, `free`).
    public static var finishedStep: Int { 4 }
    /// The 8 idea-card levels, sorted: ps-021, ps-022, ps-041, ps-042, ps-061, ps-062, ps-081, ps-082 (the authored
    /// levels of bands 2 … 5; band 1's `oneChord` and `turnBack` levels are taught by the tutorial instead).
    public static var cardIDs: [String] {
        ["ps-021", "ps-022", "ps-041", "ps-042", "ps-061", "ps-062", "ps-081", "ps-082"]
    }
    /// The stable reason code of every progress decode refusal: "r3-g03.progress".
    public static var reasonCode: String { "r3-g03.progress" }
    /// The level-list header once every level is solved: "Every chord in tune".
    public static var completeHeader: String { "Every chord in tune" }
}

/// The Prism Symphony player progress: the shared `LevelProgress` under ``PrismLevelRules`` (schema 1, canonical
/// encoding at most 16,384 bytes, below 4 KB for 100 levels). Deterministic.
public typealias PrismProgress = LevelProgress<PrismLevelRules>

/// The Prism Symphony level list: the shared `LevelList` under ``PrismLevelRules`` (100 entries in 5 bands of 20).
/// Cost: O(100 · solved) to build. Deterministic.
public typealias PrismLevelList = LevelList<PrismLevelRules>
