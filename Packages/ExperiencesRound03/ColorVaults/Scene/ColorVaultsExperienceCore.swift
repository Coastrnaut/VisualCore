// ColorVaultsExperienceCore — feature R03-G16-08 T-R03G1608-018 (agent C) (FR-R03G1608-001, 004, 006, 008, 012;
// research D1, D3; contract specs/r03-g16-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The adapter
// of the Color Vaults kernel to the shared experience contract. All of its game state and rules are the shared
// `PuzzleSession<ColorVaultsGame>`, and every contract member (preparation, actions, reset, outcome, digest, snapshot,
// restore, migrations and the read-only views) is a default of the shared `PuzzleExperienceCore` (VisualCore); this
// core adds only its constants, its one gate control, the play actions, the opt-in to the guide records, the catalog
// failure texts' name and first level, and the quality tier. The hint ladder is the session's (`hint.next`); the hint
// sentence of a ladder level is searched by the presenter, never by this core. It never draws and reads no clock; the
// game is turn-based.
//
// Preparation: the bundled catalog (once per process, `VaultCatalogCache`), level cv-001 at its start setting, a fresh
// `VaultProgress`, a new hint ladder, not aided, the standard settings, no kept solutions. Every seed prepares the same
// state; reset returns to it and keeps the quality tier.
//
// Actions (the engine refuses an undeclared control, a wrong value count, a non-finite or out-of-range value before the
// core sees it):
//   vault.turn [1…11, -1…1]       turn the gate into chamber k one hue step in direction d (the level format's most
//                                 chambers is 12; the play refuses a gate its level lacks as `unknownGate`, direction 0
//                                 as `badDirection`, a pinned gate as `pinnedGate` and a turn past the budget as
//                                 `budgetExhausted`);
//   then the shared tail `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)` (11 ids): play.undo,
//   play.redo, play.restart, play.commit, level.open [1…100], hint.next, watch.start [1…100], watch.step, watch.stop,
//   settings.tutorial [0…1], settings.clues [0…2];
//   then the shared guide records `PuzzleCoreParts.guideControls(finishedStep: 4)`, because `recordsGuide` is true:
//   guide.card (the open level's idea card was seen) and guide.step [0…4] (the tutorial step reached; it only grows).
// The play's refusals are `r03-g16.<ActionRejected.Reason raw value>` (for example `r03-g16.pinnedGate`,
// `r03-g16.budgetExhausted`); the session's are `r03-g16.locked`, `r03-g16.not-whole`, `r03-g16.watching`,
// `r03-g16.no-solution` and `r03-g16.watch-end`. A refused action changes nothing.
//
// Digest "r03-g16.color-vaults.v2": the level id, the play fingerprint, the aided flag, the progress digest and the
// kept solutions; never the tick, the settings, the ladder level, watching, the trace, the dropped count or the quality
// tier. Snapshot: `ColorVaultsSave` (payload schema 2, at most 65,536 bytes). Integers only.
import ColorVaultsCore
import Foundation
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// Color Vaults' experience core: play, hints, progress, guide records, kept solutions, watching and settings over the
/// bundled catalog, all through the shared `PuzzleExperienceCore` defaults (see the file header for the actions, the
/// digest and the snapshot).
///
/// Range: see each member. Cost: O(chambers) per action except a commit (one judgement), a solving commit (plus one
/// replay of the kept solution) and a level lookup (O(levels)). Deterministic.
public struct ColorVaultsExperienceCore: PuzzleExperienceCore {
    /// The shared puzzle game the session plays.
    public typealias Game = ColorVaultsGame

    /// The digest domain: "r03-g16.color-vaults.v2". Range: fixed. Cost: O(1). Deterministic.
    public static let digestDomain: String = "r03-g16.color-vaults.v2"
    /// The payload schema of the snapshot: ``ColorVaultsSave``'s schema (2). Range: fixed. Cost: O(1). Deterministic.
    public static let schemaVersion: Int = ColorVaultsSave.schema
    /// The catalog numbers a level control accepts: 1 … 100. Range: fixed. Cost: O(1). Deterministic.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The gates `vault.turn` accepts: 1 … 11 (gate k leads into chamber k; the level format's most chambers is 12).
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let gateRange: ClosedRange<Int> = 1...11
    /// The directions `vault.turn` accepts: −1 … 1 (the play refuses 0 as `badDirection`). Range: fixed. Cost: O(1).
    /// Deterministic.
    public static let directionRange: ClosedRange<Int> = -1...1
    /// The control ids, in declaration order: the gate control, the shared tail, the two guide records (14 ids).
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let actionIDs: [String] = ["vault.turn", "play.undo", "play.redo", "play.restart", "play.commit",
                                             "level.open", "hint.next", "watch.start", "watch.step", "watch.stop",
                                             "settings.tutorial", "settings.clues", "guide.card", "guide.step"]
    /// The game's name in the catalog failure texts: "Color Vaults". Range: fixed. Cost: O(1). Deterministic.
    public static let displayName: String = "Color Vaults"
    /// The level every preparation and reset opens: "cv-001". Range: fixed. Cost: O(1). Deterministic.
    public static let firstLevelID: String = "cv-001"

    /// True: the core declares `guide.card` and `guide.step`, so the progress, and with it the save, stores the seen
    /// idea cards and the tutorial step. Range: fixed. Cost: O(1). Deterministic.
    public static var recordsGuide: Bool { true }

    /// The game state and its rules: the shared session over ``ColorVaultsGame``. Cost: O(1). Deterministic.
    public var session: PuzzleSession<ColorVaultsGame>
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`. Cost: O(1). Deterministic.
    public private(set) var qualityTier: Int = 0

    /// A core over `session` (any session) at quality tier 0. Cost: O(1). Deterministic.
    public init(session: PuzzleSession<ColorVaultsGame>) {
        self.session = session
    }

    /// The gate control, before the shared tail: `vault.turn` `[gate 1…11, direction −1…1]`. Range: fixed. Cost: O(1).
    /// Deterministic.
    public static var gameControls: [ExperienceControl] {
        [ExperienceControl(id: "vault.turn", wholeRanges: [gateRange, directionRange])]
    }

    /// The play action of a play control at `tick`, or nil for another control: `vault.turn [k, d]` →
    /// `turn(gate: "g<k>", direction: d, tick:)` (k in decimal, no sign, no leading zero), and the play's undo, redo,
    /// restart and commit. `values` has the control's declared count (the session checks it first).
    ///
    /// Range: values inside the control's declared ranges; the play judges the gate and the direction. Cost: O(1).
    /// Deterministic.
    public static func playAction(_ control: String, _ values: [Int], tick: Int) -> ColorVaultsAction? {
        switch control {
        case "vault.turn": .turn(gate: "g" + String(values[0]), direction: values[1], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }

    /// The quality tiers of the game: 4, one per look of the R03-G16-05 look table (`VaultLookTable`).
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier (any integer), clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest.
    /// Cost: O(1). Deterministic.
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }
}
