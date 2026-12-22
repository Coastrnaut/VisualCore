// PolarWaveglassProgress — feature R03-G09-07 T-R03G0907-011 (agent B) (FR-R03G0907-002 … 004, 011; US2; research
// D3; data-model.md; contracts/guide.md §PolarWaveglassCore). Polar Waveglass's configuration of the shared VisualCore
// progression (`LevelProgressRules`, `LevelProgress`, `LevelList` in VisualCoreSimulation): level ids "pw-001" …
// "pw-100" in 5 bands of 20 (the R03-G09-03 curriculum order), band b + 1 opened by 10 solved levels of band b, a
// 4-step tutorial, the 8 idea-card levels (the authored levels whose idea is not `twistDial` or `amplitudeDial`), the
// reason code "r3-g09.progress" and the complete header "Every iris blooms".
//
// No logic lives here: the opening rule, the canonical encoding, the decode refusals and the level list are the shared
// ones (owner reuse ruling 2026-12-03), so Polar Waveglass, Phase Prism, Fountain, Locksmith, Spires, Archipelago,
// Prism Symphony, Ripple and Harmonic Helix cannot drift apart. Constants only; no clock, no random source.
import VisualCoreSimulation

/// The progression constants of Polar Waveglass (spec FR-R03G0907-002 … 004, 011; research D3).
///
/// Range: fixed values (see each member). Cost: O(1) per read. Deterministic.
public enum PolarLevelRules: LevelProgressRules {
    /// The id prefix: "pw-" (ids "pw-001" … "pw-100", R03-G09-03 curriculum order).
    public static var idPrefix: String { "pw-" }
    /// The curriculum's level count: 100.
    public static var levelCount: Int { 100 }
    /// Levels per band: 20 (5 bands).
    public static var perBand: Int { 20 }
    /// Solved levels of band b that open the first level of band b + 1: 10.
    public static var bandOpening: Int { 10 }
    /// The finished tutorial step: 4 (the steps `turn`, `check`, `back`, `free`).
    public static var finishedStep: Int { 4 }
    /// The 8 idea-card levels, sorted: pw-021, pw-022, pw-041, pw-042, pw-061, pw-062, pw-081, pw-082 (the authored
    /// levels of bands 2 … 5; band 1's `twistDial` and `amplitudeDial` levels are taught by the tutorial instead).
    public static var cardIDs: [String] {
        ["pw-021", "pw-022", "pw-041", "pw-042", "pw-061", "pw-062", "pw-081", "pw-082"]
    }
    /// The stable reason code of every progress decode refusal: "r3-g09.progress".
    public static var reasonCode: String { "r3-g09.progress" }
    /// The level-list header once every level is solved: "Every iris blooms".
    public static var completeHeader: String { "Every iris blooms" }
}

/// The Polar Waveglass player progress: the shared `LevelProgress` under ``PolarLevelRules`` (schema 1, canonical
/// encoding at most 16,384 bytes, below 4 KB for 100 levels). Deterministic.
public typealias PolarProgress = LevelProgress<PolarLevelRules>

/// The Polar Waveglass level list: the shared `LevelList` under ``PolarLevelRules`` (100 entries in 5 bands of 20).
/// Cost: O(100 · solved) to build. Deterministic.
public typealias PolarLevelList = LevelList<PolarLevelRules>
