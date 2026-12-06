// BesselFountainExperienceCore — feature R03-G07-08 T-R03G0708-012 (agent D) (spec clarifications; research D6, D7;
// data-model.md §BesselFountainExperienceCore; contract
// specs/r03-g07-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The adapter of the Bessel Fountain
// kernel to the shared experience contract. All of its game state and rules are the shared
// `PuzzleSession<BesselFountainGame>`, and every contract member (preparation, actions, reset, outcome, digest,
// snapshot, restore, migrations and the read-only views) is a default of the shared `PuzzleExperienceCore`
// (VisualCore); this core adds only its constants, its one fountain control, the play actions, the catalog failure
// texts' name and first level, and the quality tier (Gradient Locksmith's thin form). It never draws and reads no
// clock; the game is turn-based.
//
// Preparation: the bundled catalog (once per process, `FountainCatalogCache`), level bf-001 at its start setting, a
// fresh `FountainProgress`, a new hint ladder, not aided, the standard settings, no kept solutions. Every seed
// prepares the same state; reset returns to it and keeps the quality tier.
//
// Actions (the list of research D6; the engine refuses an undeclared control, a wrong value count, a non-finite or
// out-of-range value before the core sees it):
//   fountain.step [0…3, 0…1, -1…1]   step slot s's dial d (0 the mode dial, 1 the level dial) one place in direction
//                                    dir (the level format's maxima: 4 slots; the play refuses a slot its level lacks
//                                    as `unknownControl`, a fixed slot as `fixedSlot`, an amplitude slot's mode dial
//                                    as `modeLocked` and direction 0 as `badDirection`);
//   then the shared tail `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`: play.undo, play.redo,
//   play.restart, play.commit, level.open [1…100], hint.next, watch.start [1…100], watch.step, watch.stop,
//   settings.tutorial [0…1], settings.clues [0…2].
// The play's refusals are `r03-g07.<FountainRejectReason raw value>` (for example `r03-g07.fixedSlot`,
// `r03-g07.modeLocked`); the session's are `r03-g07.locked`, `r03-g07.not-whole`, `r03-g07.watching`,
// `r03-g07.no-solution` and `r03-g07.watch-end`. A refused action changes nothing.
//
// Digest "r03-g07.bessel-fountain.v2" (research D7): the level id, the play fingerprint, the aided flag, the progress
// digest and the kept solutions; never the settings, the ladder level, watching, the trace, the dropped count or the
// quality tier. Snapshot: `BesselFountainSave` (payload schema 2, at most 131,072 bytes). Integers only.
import Foundation
import BesselFountainCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// Bessel Fountain's experience core: play, hints, progress, kept solutions, watching and settings over the bundled
/// catalog, all through the shared `PuzzleExperienceCore` defaults (see the file header for the actions, the digest
/// and the snapshot).
///
/// Cost: O(slots) per action except a commit (one judgement), a solving commit (plus one replay of the kept solution)
/// and a level lookup (O(levels)). Deterministic.
public struct BesselFountainExperienceCore: PuzzleExperienceCore {
    /// The shared puzzle game the session plays.
    public typealias Game = BesselFountainGame

    /// The digest domain: "r03-g07.bessel-fountain.v2".
    public static let digestDomain: String = "r03-g07.bessel-fountain.v2"
    /// The payload schema of the snapshot: ``BesselFountainSave``'s schema (2).
    public static let schemaVersion: Int = BesselFountainSave.schema
    /// The catalog numbers a level control accepts: 1 … 100.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The slots `fountain.step` accepts: 0 … 3 (the level format's most slots is 4).
    public static let slotRange: ClosedRange<Int> = 0...3
    /// The dials `fountain.step` accepts: 0 (the mode dial) and 1 (the level dial).
    public static let dialRange: ClosedRange<Int> = 0...1
    /// The directions `fountain.step` accepts: −1 … 1 (the play refuses 0 as `badDirection`).
    public static let directionRange: ClosedRange<Int> = -1...1
    /// The control ids, in declaration order (research D6): the fountain control, then the shared tail.
    public static let actionIDs: [String] = ["fountain.step", "play.undo", "play.redo", "play.restart", "play.commit",
                                             "level.open", "hint.next", "watch.start", "watch.step", "watch.stop",
                                             "settings.tutorial", "settings.clues"]
    /// The game's name in the catalog failure texts: "Bessel Fountain".
    public static let displayName: String = "Bessel Fountain"
    /// The level every preparation and reset opens: "bf-001".
    public static let firstLevelID: String = "bf-001"

    /// The game state and its rules: the shared session over ``BesselFountainGame``.
    public var session: PuzzleSession<BesselFountainGame>
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    /// A core over `session` at quality tier 0. Cost: O(1).
    public init(session: PuzzleSession<BesselFountainGame>) {
        self.session = session
    }

    /// The one fountain control, before the shared tail (research D6):
    /// `fountain.step [slot 0…3, dial 0…1, direction −1…1]`. Cost: O(1).
    public static var gameControls: [ExperienceControl] {
        [ExperienceControl(id: "fountain.step", wholeRanges: [slotRange, dialRange, directionRange])]
    }

    /// The play action of the fountain or a play control at `tick`, or nil for another control, each with its
    /// canonical control id: `fountain.step [s, d, dir]` → `step(slot: s, dial: d == 0 ? .mode : .level,
    /// direction: dir, control: "slot.<s>.<dial>")` (`BesselFountainAction.controlID(slot:dial:)`), and the play's
    /// undo, redo, restart and commit with the controls "undo", "redo", "restart" and "commit". `values` has the
    /// control's declared count (the session checks it first). Cost: O(digits).
    public static func playAction(_ control: String, _ values: [Int], tick: Int) -> BesselFountainAction? {
        switch control {
        case "fountain.step":
            stepAction(slot: values[0], dial: values[1] == 0 ? FountainDial.mode : FountainDial.level,
                       direction: values[2], tick: tick)
        case "play.undo": .undo(control: "undo", tick: tick)
        case "play.redo": .redo(control: "redo", tick: tick)
        case "play.restart": .restart(control: "restart", tick: tick)
        case "play.commit": .commit(control: "commit", tick: tick)
        default: nil
        }
    }

    /// The step of `slot`'s `dial` in `direction` at `tick` with its canonical control id. Cost: O(digits).
    private static func stepAction(slot: Int, dial: FountainDial, direction: Int, tick: Int) -> BesselFountainAction {
        .step(slot: slot, dial: dial, direction: direction,
              control: BesselFountainAction.controlID(slot: slot, dial: dial), tick: tick)
    }

    /// The quality tiers of the game: 4, one per look of the R03-G07-05 look table.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest. Cost: O(1).
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }
}
