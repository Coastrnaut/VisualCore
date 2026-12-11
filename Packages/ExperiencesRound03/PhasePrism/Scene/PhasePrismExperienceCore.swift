// PhasePrismExperienceCore — feature R03-G08-08 T-R03G0808-013 (agent D) (spec clarifications; research D6, D7;
// data-model.md §PhasePrismExperienceCore; contract
// specs/r03-g08-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The adapter of the Phase Prism
// kernel to the shared experience contract. All of its game state and rules are the shared
// `PuzzleSession<PhasePrismGame>`, and every contract member (preparation, actions, reset, outcome, digest, snapshot,
// restore, migrations and the read-only views) is a default of the shared `PuzzleExperienceCore` (VisualCore); this
// core adds only its constants, its two prism controls, the play actions, the catalog failure texts' name and first
// level, and the quality tier (Bessel Fountain's thin form). It never draws and reads no clock; the game is
// turn-based.
//
// Preparation: the bundled catalog (once per process, `PrismCatalogCache`), level pp-001 at its start setting, a fresh
// `PrismProgress`, a new hint ladder, not aided, the standard settings, no kept solutions. Every seed prepares the
// same state; reset returns to it and keeps the quality tier.
//
// Actions (the list of research D6; the engine refuses an undeclared control, a wrong value count, a non-finite or
// out-of-range value before the core sees it):
//   prism.phase [0…23, -1…1]      turn chamber c's phase dial one quarter in direction dir (the level format's most
//                                 chambers is 24; the play refuses a chamber its level lacks as `unknownControl`, a
//                                 fixed chamber as `fixedChamber` and direction 0 as `badDirection`);
//   prism.harmonic [0…2, -1…1]    step packet p's harmonic dial one place in direction dir (the level format's most
//                                 packets is 3; the play refuses a packet its level lacks as `unknownControl`, a
//                                 one-harmonic packet as `harmonicLocked` and direction 0 as `badDirection`);
//   then the shared tail `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`: play.undo, play.redo,
//   play.restart, play.commit, level.open [1…100], hint.next, watch.start [1…100], watch.step, watch.stop,
//   settings.tutorial [0…1], settings.clues [0…2].
// The play's refusals are `r03-g08.<PrismRejectReason raw value>` (for example `r03-g08.fixedChamber`,
// `r03-g08.harmonicLocked`); the session's are `r03-g08.locked`, `r03-g08.not-whole`, `r03-g08.watching`,
// `r03-g08.no-solution` and `r03-g08.watch-end`. A refused action changes nothing.
//
// Digest "r03-g08.phase-prism.v2" (research D7): the level id, the play fingerprint, the aided flag, the progress
// digest and the kept solutions; never the settings, the ladder level, watching, the trace, the dropped count or the
// quality tier. Snapshot: `PhasePrismSave` (payload schema 2, at most 65,536 bytes). Integers only.
import Foundation
import PhasePrismCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// Phase Prism's experience core: play, hints, progress, kept solutions, watching and settings over the bundled
/// catalog, all through the shared `PuzzleExperienceCore` defaults (see the file header for the actions, the digest
/// and the snapshot).
///
/// Cost: O(chambers + packets) per action except a commit (one judgement), a solving commit (plus one replay of the
/// kept solution) and a level lookup (O(levels)). Deterministic.
public struct PhasePrismExperienceCore: PuzzleExperienceCore {
    /// The shared puzzle game the session plays.
    public typealias Game = PhasePrismGame

    /// The digest domain: "r03-g08.phase-prism.v2".
    public static let digestDomain: String = "r03-g08.phase-prism.v2"
    /// The payload schema of the snapshot: ``PhasePrismSave``'s schema (2).
    public static let schemaVersion: Int = PhasePrismSave.schema
    /// The catalog numbers a level control accepts: 1 … 100.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The chambers `prism.phase` accepts: 0 … 23 (the level format's most chambers is 24).
    public static let chamberRange: ClosedRange<Int> = 0...23
    /// The packets `prism.harmonic` accepts: 0 … 2 (the level format's most packets is 3).
    public static let packetRange: ClosedRange<Int> = 0...2
    /// The directions both prism controls accept: −1 … 1 (the play refuses 0 as `badDirection`).
    public static let directionRange: ClosedRange<Int> = -1...1
    /// The control ids, in declaration order (research D6): the two prism controls, then the shared tail.
    public static let actionIDs: [String] = ["prism.phase", "prism.harmonic", "play.undo", "play.redo",
                                             "play.restart", "play.commit", "level.open", "hint.next", "watch.start",
                                             "watch.step", "watch.stop", "settings.tutorial", "settings.clues"]
    /// The game's name in the catalog failure texts: "Phase Prism".
    public static let displayName: String = "Phase Prism"
    /// The level every preparation and reset opens: "pp-001".
    public static let firstLevelID: String = "pp-001"

    /// The game state and its rules: the shared session over ``PhasePrismGame``.
    public var session: PuzzleSession<PhasePrismGame>
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    /// A core over `session` at quality tier 0. Cost: O(1).
    public init(session: PuzzleSession<PhasePrismGame>) {
        self.session = session
    }

    /// The two prism controls, before the shared tail (research D6): `prism.phase [chamber 0…23, direction −1…1]`
    /// and `prism.harmonic [packet 0…2, direction −1…1]`. Cost: O(1).
    public static var gameControls: [ExperienceControl] {
        [ExperienceControl(id: "prism.phase", wholeRanges: [chamberRange, directionRange]),
         ExperienceControl(id: "prism.harmonic", wholeRanges: [packetRange, directionRange])]
    }

    /// The play action of a prism or play control at `tick`, or nil for another control: `prism.phase [c, dir]` →
    /// `phase(chamber: c, direction: dir, tick:)`, `prism.harmonic [p, dir]` → `harmonic(packet: p, direction: dir,
    /// tick:)`, and the play's undo, redo, restart and commit (the action's own control ids are "chamber.<c>",
    /// "harmonic.<p>", "undo", "redo", "restart" and "commit"). `values` has the control's declared count (the session
    /// checks it first). Cost: O(1). Deterministic.
    public static func playAction(_ control: String, _ values: [Int], tick: Int) -> PhasePrismAction? {
        switch control {
        case "prism.phase": .phase(chamber: values[0], direction: values[1], tick: tick)
        case "prism.harmonic": .harmonic(packet: values[0], direction: values[1], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }

    /// The quality tiers of the game: 4, one per look of the R03-G08-05 look table.
    ///
    /// Cost: O(1). Deterministic.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest. Cost: O(1).
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }
}
