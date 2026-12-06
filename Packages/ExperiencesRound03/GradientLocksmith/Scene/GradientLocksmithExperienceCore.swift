// GradientLocksmithExperienceCore — feature R03-G06-08 T-R03G0608-014 (agent F) (spec clarifications; research D1,
// D6, D7; data-model.md §GradientLocksmithExperienceCore; contract
// specs/r03-g06-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The adapter of the Gradient
// Locksmith kernel to the shared experience contract. All of its game state and rules are the shared
// `PuzzleSession<GradientLocksmithGame>`, and every contract member (preparation, actions, reset, outcome, digest,
// snapshot, restore, migrations and the read-only views) is a default of the shared `PuzzleExperienceCore`
// (VisualCore); this core adds only its constants, its one lock control, the play actions, the catalog failure texts'
// name and first level, and the quality tier (Color Alchemy Spires' thin form). It never draws and reads no clock;
// the game is turn-based.
//
// Preparation: the bundled catalog (once per process, `LockCatalogCache`), level gl-001 at its start offsets, a fresh
// `LockProgress`, a new hint ladder, not aided, the standard settings, no kept solutions. Every seed prepares the same
// state; reset returns to it and keeps the quality tier.
//
// Actions (the list of research D6; the engine refuses an undeclared control, a wrong value count, a non-finite or
// out-of-range value before the core sees it):
//   lock.turn [0…5, -1…1]   turn wheel w one sector in direction d (the level format's maxima: 6 wheels; the play
//                           refuses a wheel its level lacks as `unknownControl`, a fixed wheel as `fixedWheel`, a
//                           geared wheel as `gearedWheel` and direction 0 as `badDirection`);
//   then the shared tail `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`: play.undo, play.redo,
//   play.restart, play.commit, level.open [1…100], hint.next, watch.start [1…100], watch.step, watch.stop,
//   settings.tutorial [0…1], settings.clues [0…2].
// The play's refusals are `r03-g06.<LockRejectReason raw value>` (for example `r03-g06.fixedWheel`,
// `r03-g06.badDirection`); the session's are `r03-g06.locked`, `r03-g06.not-whole`, `r03-g06.watching`,
// `r03-g06.no-solution` and `r03-g06.watch-end`. A refused action changes nothing.
//
// Digest "r03-g06.gradient-locksmith.v2" (research D7): the level id, the play fingerprint, the aided flag, the
// progress digest and the kept solutions; never the settings, the ladder level, watching, the trace, the dropped count
// or the quality tier. Snapshot: `GradientLocksmithSave` (payload schema 2). Integers only.
import Foundation
import GradientLocksmithCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// Gradient Locksmith's experience core: play, hints, progress, kept solutions, watching and settings over the bundled
/// catalog, all through the shared `PuzzleExperienceCore` defaults (see the file header for the actions, the digest
/// and the snapshot).
///
/// Cost: O(wheels · depth) per action except a commit (one judgement), a solving commit (plus one replay of at most
/// 64 actions) and a level lookup (O(levels)). Deterministic.
public struct GradientLocksmithExperienceCore: PuzzleExperienceCore {
    /// The shared puzzle game the session plays.
    public typealias Game = GradientLocksmithGame

    /// The digest domain: "r03-g06.gradient-locksmith.v2".
    public static let digestDomain: String = "r03-g06.gradient-locksmith.v2"
    /// The payload schema of the snapshot: ``GradientLocksmithSave``'s schema (2).
    public static let schemaVersion: Int = GradientLocksmithSave.schema
    /// The catalog numbers a level control accepts: 1 … 100.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The wheels `lock.turn` accepts: 0 … 5 (the level format's most wheels is 6).
    public static let wheelRange: ClosedRange<Int> = 0...5
    /// The directions `lock.turn` accepts: −1 … 1 (the play refuses 0 as `badDirection`).
    public static let directionRange: ClosedRange<Int> = -1...1
    /// The control ids, in declaration order (research D6): the lock control, then the shared tail.
    public static let actionIDs: [String] = ["lock.turn", "play.undo", "play.redo", "play.restart", "play.commit",
                                             "level.open", "hint.next", "watch.start", "watch.step", "watch.stop",
                                             "settings.tutorial", "settings.clues"]
    /// The game's name in the catalog failure texts: "Gradient Locksmith".
    public static let displayName: String = "Gradient Locksmith"
    /// The level every preparation and reset opens: "gl-001".
    public static let firstLevelID: String = "gl-001"

    /// The game state and its rules: the shared session over ``GradientLocksmithGame``.
    public var session: PuzzleSession<GradientLocksmithGame>
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    /// A core over `session` at quality tier 0. Cost: O(1).
    public init(session: PuzzleSession<GradientLocksmithGame>) {
        self.session = session
    }

    /// The one lock control, before the shared tail (research D6): `lock.turn [wheel 0…5, direction −1…1]`.
    /// Cost: O(1).
    public static var gameControls: [ExperienceControl] {
        [ExperienceControl(id: "lock.turn", wholeRanges: [wheelRange, directionRange])]
    }

    /// The play action of the lock or a play control at `tick`, or nil for another control, each with its canonical
    /// control id: `lock.turn [w, d]` → `turn(wheel: w, direction: d, control: "wheel.<w>")`
    /// (`GradientLocksmithAction.controlID(wheel:)`), and the play's undo, redo, restart and commit with the controls
    /// "undo", "redo", "restart" and "commit". `values` has the control's declared count (the session checks it
    /// first). Cost: O(digits).
    public static func playAction(_ control: String, _ values: [Int], tick: Int) -> GradientLocksmithAction? {
        switch control {
        case "lock.turn":
            .turn(wheel: values[0], direction: values[1],
                  control: GradientLocksmithAction.controlID(wheel: values[0]), tick: tick)
        case "play.undo": .undo(control: "undo", tick: tick)
        case "play.redo": .redo(control: "redo", tick: tick)
        case "play.restart": .restart(control: "restart", tick: tick)
        case "play.commit": .commit(control: "commit", tick: tick)
        default: nil
        }
    }

    /// The quality tiers of the game: 4, one per look of the R03-G06-05 look table.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest. Cost: O(1).
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }
}
