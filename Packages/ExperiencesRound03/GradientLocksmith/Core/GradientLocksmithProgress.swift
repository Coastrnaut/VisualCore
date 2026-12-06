// GradientLocksmithProgress — feature R03-G06-07 T-R03G0607-013 (agent B) (FR-R03G0607-002 … 004, 011; US2; research
// D3; data-model.md; contracts/guide.md §GradientLocksmithCore). Gradient Locksmith's configuration of the shared
// VisualCore progression (`LevelProgressRules`, `LevelProgress`, `LevelList` in VisualCoreSimulation): level ids
// "gl-001" … "gl-100" in 5 bands of 20 (the R03-G06-03 curriculum order), band b + 1 opened by 10 solved levels of
// band b, a 4-step tutorial, the 8 idea-card levels (the authored levels whose idea is not `onePin` or `turnBack`), the
// reason code "r3-g06.progress" and the complete header "Every lock is open".
//
// No logic lives here: the opening rule, the canonical encoding, the decode refusals and the level list are the shared
// ones (owner reuse ruling 2026-12-03), so Locksmith, Spires, Archipelago, Prism, Ripple and Harmonic Helix cannot
// drift apart. Constants only; no clock, no random source.
import VisualCoreSimulation

/// The progression constants of Gradient Locksmith (spec FR-R03G0607-002 … 004, 011; research D3).
///
/// Range: fixed values (see each member). Cost: O(1) per read. Deterministic.
public enum LockLevelRules: LevelProgressRules {
    /// The id prefix: "gl-" (ids "gl-001" … "gl-100", R03-G06-03 curriculum order).
    public static var idPrefix: String { "gl-" }
    /// The curriculum's level count: 100.
    public static var levelCount: Int { 100 }
    /// Levels per band: 20 (5 bands).
    public static var perBand: Int { 20 }
    /// Solved levels of band b that open the first level of band b + 1: 10.
    public static var bandOpening: Int { 10 }
    /// The finished tutorial step: 4 (the steps `turn`, `check`, `back`, `free`).
    public static var finishedStep: Int { 4 }
    /// The 8 idea-card levels, sorted: gl-021, gl-022, gl-041, gl-042, gl-061, gl-062, gl-081, gl-082 (the authored
    /// levels of bands 2 … 5; band 1's `onePin` and `turnBack` levels are taught by the tutorial instead).
    public static var cardIDs: [String] {
        ["gl-021", "gl-022", "gl-041", "gl-042", "gl-061", "gl-062", "gl-081", "gl-082"]
    }
    /// The stable reason code of every progress decode refusal: "r3-g06.progress".
    public static var reasonCode: String { "r3-g06.progress" }
    /// The level-list header once every level is solved: "Every lock is open".
    public static var completeHeader: String { "Every lock is open" }
}

/// The Gradient Locksmith player progress: the shared `LevelProgress` under ``LockLevelRules`` (schema 1, canonical
/// encoding at most 16,384 bytes, below 4 KB for 100 levels). Deterministic.
public typealias LockProgress = LevelProgress<LockLevelRules>

/// The Gradient Locksmith level list: the shared `LevelList` under ``LockLevelRules`` (100 entries in 5 bands of 20).
/// Cost: O(100 · solved) to build. Deterministic.
public typealias LockLevelList = LevelList<LockLevelRules>
