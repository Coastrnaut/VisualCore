// PolarWaveglassExperienceCore — feature R03-G09-08 T-R03G0908-013 (agent D) (spec clarifications; research D6, D7;
// data-model.md §PolarWaveglassExperienceCore; contract
// specs/r03-g09-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The adapter of the Polar Waveglass
// kernel to the shared experience contract. All of its game state and rules are the shared
// `PuzzleSession<PolarWaveglassGame>`, and every contract member (preparation, actions, reset, outcome, digest,
// snapshot, restore, migrations and the read-only views) is a default of the shared `PuzzleExperienceCore`
// (VisualCore); this core adds only its constants, its three dial controls, the play actions, the catalog failure
// texts' name and first level, and the quality tier (Phase Prism's thin form). The hint ladder is the session's
// (`hint.next`); the hint sentence of a ladder level (`PolarGuideFeedback.hint(level:play:ladderLevel:budget:)`) is
// searched by the presenter, as Phase Prism's is, never by this core. It never draws and reads no clock; the game is
// turn-based.
//
// Preparation: the bundled catalog (once per process, `PolarCatalogCache`), level pw-001 at its start setting, a fresh
// `PolarProgress`, a new hint ladder, not aided, the standard settings, no kept solutions. Every seed prepares the
// same state; reset returns to it and keeps the quality tier.
//
// Actions (the list of research D6; the engine refuses an undeclared control, a wrong value count, a non-finite or
// out-of-range value before the core sees it):
//   polar.petals [0…3, -1…1]      step lens i's petals dial one allowed place in direction dir;
//   polar.amplitude [0…3, -1…1]   step lens i's amplitude dial one allowed place in direction dir;
//   polar.twist [0…3, -1…1]       turn lens i's twist dial one step in direction dir
//                                 (the level format's most lenses is 4; the play refuses a lens its level lacks as
//                                 `unknownControl`, a dial that cannot turn as `fixedDial`, direction 0 as
//                                 `badDirection` and a step past the budget as `budgetExhausted`);
//   then the shared tail `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)` (11 ids): play.undo,
//   play.redo, play.restart, play.commit, level.open [1…100], hint.next, watch.start [1…100], watch.step, watch.stop,
//   settings.tutorial [0…1], settings.clues [0…2].
// The play's refusals are `r03-g09.<ActionRejected.Reason raw value>` (for example `r03-g09.fixedDial`,
// `r03-g09.budgetExhausted`); the session's are `r03-g09.locked`, `r03-g09.not-whole`, `r03-g09.watching`,
// `r03-g09.no-solution` and `r03-g09.watch-end`. A refused action changes nothing.
//
// Digest "r03-g09.polar-waveglass.v2" (research D7): the level id, the play fingerprint, the aided flag, the progress
// digest and the kept solutions; never the tick, the settings, the ladder level, watching, the trace, the dropped
// count or the quality tier. Snapshot: `PolarWaveglassSave` (payload schema 2, at most 65,536 bytes). Integers only.
import Foundation
import PolarWaveglassCore
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// Polar Waveglass's experience core: play, hints, progress, kept solutions, watching and settings over the bundled
/// catalog, all through the shared `PuzzleExperienceCore` defaults (see the file header for the actions, the digest
/// and the snapshot).
///
/// Cost: O(lenses) per action except a commit (one judgement), a solving commit (plus one replay of the kept
/// solution) and a level lookup (O(levels)). Deterministic.
public struct PolarWaveglassExperienceCore: PuzzleExperienceCore {
    /// The shared puzzle game the session plays.
    public typealias Game = PolarWaveglassGame

    /// The digest domain: "r03-g09.polar-waveglass.v2".
    public static let digestDomain: String = "r03-g09.polar-waveglass.v2"
    /// The payload schema of the snapshot: ``PolarWaveglassSave``'s schema (2).
    public static let schemaVersion: Int = PolarWaveglassSave.schema
    /// The catalog numbers a level control accepts: 1 … 100.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The lenses the three dial controls accept: 0 … 3 (the level format's most lenses is 4).
    public static let lensRange: ClosedRange<Int> = 0...3
    /// The directions the three dial controls accept: −1 … 1 (the play refuses 0 as `badDirection`).
    public static let directionRange: ClosedRange<Int> = -1...1
    /// The control ids, in declaration order (research D6): the three dial controls, then the shared tail (14 ids).
    public static let actionIDs: [String] = ["polar.petals", "polar.amplitude", "polar.twist", "play.undo",
                                             "play.redo", "play.restart", "play.commit", "level.open", "hint.next",
                                             "watch.start", "watch.step", "watch.stop", "settings.tutorial",
                                             "settings.clues"]
    /// The game's name in the catalog failure texts: "Polar Waveglass".
    public static let displayName: String = "Polar Waveglass"
    /// The level every preparation and reset opens: "pw-001".
    public static let firstLevelID: String = "pw-001"

    /// The game state and its rules: the shared session over ``PolarWaveglassGame``.
    public var session: PuzzleSession<PolarWaveglassGame>
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    /// A core over `session` at quality tier 0. Cost: O(1).
    public init(session: PuzzleSession<PolarWaveglassGame>) {
        self.session = session
    }

    /// The three dial controls, before the shared tail (research D6): `polar.petals`, `polar.amplitude` and
    /// `polar.twist`, each `[lens 0…3, direction −1…1]`. Cost: O(1).
    public static var gameControls: [ExperienceControl] {
        [ExperienceControl(id: "polar.petals", wholeRanges: [lensRange, directionRange]),
         ExperienceControl(id: "polar.amplitude", wholeRanges: [lensRange, directionRange]),
         ExperienceControl(id: "polar.twist", wholeRanges: [lensRange, directionRange])]
    }

    /// The play action of a dial or play control at `tick`, or nil for another control: `polar.petals [i, dir]` →
    /// `step(control: "lens<i>.petals", direction: dir, tick:)`, `polar.amplitude [i, dir]` → `step(control:
    /// "lens<i>.amplitude", …)`, `polar.twist [i, dir]` → `step(control: "lens<i>.twist", …)`, and the play's undo,
    /// redo, restart and commit. `values` has the control's declared count (the session checks it first).
    /// Cost: O(1). Deterministic.
    public static func playAction(_ control: String, _ values: [Int], tick: Int) -> PolarWaveglassAction? {
        switch control {
        case "polar.petals": step(lens: values[0], dial: "petals", direction: values[1], tick: tick)
        case "polar.amplitude": step(lens: values[0], dial: "amplitude", direction: values[1], tick: tick)
        case "polar.twist": step(lens: values[0], dial: "twist", direction: values[1], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }

    /// The dial step of `dial` ("petals", "amplitude" or "twist") on lens `lens` in direction `direction` at `tick`:
    /// the play's control id "lens<lens>.<dial>" (decimal, no sign, no leading zero). Cost: O(1). Deterministic.
    static func step(lens: Int, dial: String, direction: Int, tick: Int) -> PolarWaveglassAction {
        .step(control: "lens" + String(lens) + "." + dial, direction: direction, tick: tick)
    }

    /// The quality tiers of the game: 4, one per look of the R03-G09-05 look table (`WaveglassLookTable`).
    ///
    /// Cost: O(1). Deterministic.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest. Cost: O(1).
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }
}
