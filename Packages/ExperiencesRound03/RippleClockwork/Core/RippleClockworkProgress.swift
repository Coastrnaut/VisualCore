// RippleClockworkProgress — feature R03-G02-07 T-R03G0207-014 (agent D) (FR-R03G0207-002 … 004, 011, 012;
// SC-R03G0207-002, 007; clarification 5; research D1; data-model.md; contract
// specs/r03-g02-07-onboarding-progression-and-accessib/contracts/guide.md §Ripple Clockwork). Ripple Clockwork's
// configuration of the shared VisualCore progression (`LevelProgressRules`, `LevelProgress`, `LevelList` in
// VisualCoreSimulation): level ids "rc-001" … "rc-100" in 5 bands of 20, band b + 1 opened by 10 solved levels of band
// b, a 4-step tutorial, the 8 idea-card levels (the authored levels whose idea is not `oneDial` or `nodeOrder`), the
// reason code "r3-g02.progress" and the complete header "Every clockwork in time".
//
// No logic lives here: the opening rule, the canonical encoding, the decode refusals and the level list are the shared
// ones (owner reuse ruling 2026-12-03), so Ripple and Harmonic Helix cannot drift apart. Constants only; no clock, no
// random source.
import VisualCoreSimulation

/// The progression constants of Ripple Clockwork (spec FR-R03G0207-003, 004, 011).
///
/// Range: fixed values (see each member). Cost: O(1) per read. Deterministic.
public enum ClockLevelRules: LevelProgressRules {
    /// The id prefix: "rc-" (ids "rc-001" … "rc-100", R03-G02-03 catalog order).
    public static var idPrefix: String { "rc-" }
    /// The catalog's level count: 100.
    public static var levelCount: Int { 100 }
    /// Levels per band: 20 (5 bands).
    public static var perBand: Int { 20 }
    /// Solved levels of band b that open the first level of band b + 1: 10.
    public static var bandOpening: Int { 10 }
    /// The finished tutorial step: 4 (the steps `turn`, `check`, `order`, `free`).
    public static var finishedStep: Int { 4 }
    /// The 8 idea-card levels, sorted: rc-021, rc-022, rc-041, rc-042, rc-061, rc-062, rc-081, rc-082 (the authored
    /// levels of bands 2 … 5; band 1's `oneDial` and `nodeOrder` levels are taught by the tutorial instead).
    public static var cardIDs: [String] {
        ["rc-021", "rc-022", "rc-041", "rc-042", "rc-061", "rc-062", "rc-081", "rc-082"]
    }
    /// The stable reason code of every progress decode refusal: "r3-g02.progress".
    public static var reasonCode: String { "r3-g02.progress" }
    /// The level-list header once every level is solved: "Every clockwork in time".
    public static var completeHeader: String { "Every clockwork in time" }
}

/// The Ripple Clockwork player progress: the shared `LevelProgress` under ``ClockLevelRules`` (schema 1, canonical
/// encoding at most 16,384 bytes, below 4 KB for 100 levels). Deterministic.
public typealias ClockProgress = LevelProgress<ClockLevelRules>

/// The Ripple Clockwork level list: the shared `LevelList` under ``ClockLevelRules`` (100 entries in 5 bands of 20).
/// Cost: O(100 · solved) to build. Deterministic.
public typealias ClockLevelList = LevelList<ClockLevelRules>
