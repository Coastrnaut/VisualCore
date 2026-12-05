// HarmonicArchipelagoExperienceCore — feature R03-G04-08 T-R03G0408-014 (agent F), T-R03G0408-031 (convergence)
// (clarifications 1 … 5; research D1, D6, D7; data-model.md §HarmonicArchipelagoExperienceCore; contract
// specs/r03-g04-08-persistence-privacy-and-offline-pai/contracts/persistence.md; plan.md §Fail-closed paths,
// §Numeric stability). The adapter of the Harmonic Archipelago kernel to the shared experience contract: the open
// level, its play, the trace of the play's effective actions (not saved), the hint ladder (its level not saved), the
// play's aided flag, the progress, the kept solutions, the guide settings, the watching mode and the count of kept
// solutions dropped at the last restore. It never draws and reads no clock; the game is turn-based, so
// `update(step:)` does nothing (the membrane tick is the scene's presentation, not game state). All of that state and
// its rules are the shared `PuzzleSession<HarmonicArchipelagoGame>` (VisualCore, lifted from Prism Symphony's core);
// this core adds the four island controls, the control validation, the quality tier and the preparation.
//
// Preparation: the bundled catalog (once per process, `ArchipelagoCatalogCache`), level ha-001 fresh,
// `ArchipelagoProgress.fresh`, a new hint ladder, not aided, the standard settings, no kept solutions. Every seed
// prepares the same state; reset returns to it.
//
// Actions (15 controls, the list of research D6; the engine refuses an undeclared control, a wrong value count, a
// non-finite or out-of-range value before the core sees it; called directly, the core refuses them itself with the
// same reasons):
//   island.tuneMode [0…7, −1…1]   tune island i's mode by n places; island.tunePhase [0…7, −1…1] tune its phase by n
//                                 steps (the play refuses 0 and wraps within the island's list or ring);
//   island.setMode [0…7, 0…5]     set island i's mode index; island.setPhase [0…7, 0…15] set its phase step (the
//                                 level format's maxima: 8 islands, 6 modes, 16 steps; the play refuses values its
//                                 level lacks);
//   play.undo, play.redo, play.restart, play.commit — the play's own actions; the action's `step` is the play tick;
//   level.open [1…100]            a fresh, unaided play of an open level (trace and ladder new); `r03-g04.locked`
//                                 otherwise;
//   hint.next                     the hint ladder one level up, capped at 3 (accepted on an ended play too);
//                                 reaching 3 makes the play aided;
//   watch.start [1…100]           a fresh copy of that level at position 0 (`r03-g04.no-solution` without a kept
//                                 solution); while watching it restarts watching at that level;
//   watch.step                    the next action of the kept solution on the copy (`r03-g04.watch-end` past the
//                                 end; `r03-g04.no-solution` when not watching);
//   watch.stop                    back to the play left, unchanged (`r03-g04.no-solution` when not watching);
//   settings.tutorial [0…1]       1 on, 0 off; settings.clues [0…2] 0 system, 1 on, 2 off (allowed while watching).
// The last eleven are `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`. A value that is not a whole
// number (finite, |v| ≤ 2³¹, v = round(v)) is refused `r03-g04.not-whole`; a play action, `level.open` or `hint.next`
// while watching is refused `r03-g04.watching`; the play's own refusals are `r03-g04.<ArchipelagoRejection raw
// value>` (for example `r03-g04.fixedIsland`, `r03-g04.staleTick`). A refused action changes nothing.
//
// Hints (clarification 5): the core owns the shared `HintLadder`. An accepted tune, set, undo, redo or restart resets
// the ladder's level to 0 (a commit does not); the core's own `aided` flag is the saved `play.aided` or-ed with the
// ladder's aided mark after each `hint.next`, and only `level.open` clears it (a restart keeps it). A commit that
// solves records the solve in the progress with `unaided: !aided` and offers the trace's solution for keeping: it is
// kept when `ArchipelagoSolutions.verifies` replays it on a fresh play of the level and `KeptSolutions.merge` prefers
// it to the kept one (fewer moves; a tie keeps the old one). A solve whose trace began at a restore (the trace starts
// empty there) is kept only if that trace replays from the level's start. Only an accepted `play.commit` records a
// solve. Watching records nothing.
//
// Digest "r03-g04.harmonic-archipelago.v2" (research D7): the level id, the play fingerprint (not the last tick, not
// the undo history), the aided flag, the progress digest and the kept solutions (`DigestBuilder.addKept`: count, then
// each one's level, moves, action count and each action's canonical JSON). Never the settings, the ladder level, the
// watching state, the trace, the dropped count, the membrane tick, the camera, the selection or the quality tier.
// Snapshot: `HarmonicArchipelagoSave.encoded()` (payload schema 2; the play left when watching). Restore:
// `HarmonicArchipelagoSave.decodeReconciling` (failing kept solutions dropped and counted in `dropped`), then
// `HarmonicArchipelagoPlay(level:restoring:)` with empty undo and redo, an empty trace, the ladder at level 0 and the
// saved aided flag; watching is never restored. Migration 1 → 2: `HarmonicArchipelagoSave.migrateOneToTwo`; a newer
// schema is refused by the shared chain. Outcome: `level-solved` while the play is solved, `level-failed` while it
// has failed, else nil. Integers only.
//
// R03-G05-08 T-R03G0508-008 (agent D; research D1 L1): the core conforms to the shared `PuzzleExperienceCore`, whose
// defaults supply the controls (``gameControls`` then the shared tail), the migrations, the preparation (failure texts
// from ``displayName`` and ``firstLevelID``), `update(step:)`, `apply`, `reset` (only the session is replaced, so the
// quality tier is kept), the outcome, the digest, the snapshot, the restore and the read-only views. This file keeps
// the constants, the four island controls, the play actions, the two texts and the quality tier.
import Foundation
import HarmonicArchipelagoCore
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The watching mode of Harmonic Archipelago: a kept solution played action by action on a fresh copy of its level
/// (the shared `PuzzleWatching`).
public typealias ArchipelagoWatching = PuzzleWatching<HarmonicArchipelagoAction, HarmonicArchipelagoPlay>

/// Harmonic Archipelago's experience core: play, hints, progress, kept solutions, watching and settings over the
/// bundled catalog (see the file header for the actions, the digest and the snapshot).
///
/// Cost: O(islands) per action except a commit (one judgement), a solving commit (plus one replay of at most 64
/// actions) and a level lookup (O(levels)).
public struct HarmonicArchipelagoExperienceCore: PuzzleExperienceCore {
    /// The shared puzzle session game of this core.
    public typealias Game = HarmonicArchipelagoGame

    /// The digest domain: "r03-g04.harmonic-archipelago.v2".
    public static let digestDomain: String = "r03-g04.harmonic-archipelago.v2"
    /// The payload schema of the snapshot: ``HarmonicArchipelagoSave/schema`` (2).
    public static let schemaVersion: Int = HarmonicArchipelagoSave.schema
    /// The catalog numbers a level control accepts: 1 … 100.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The islands an island control accepts: 0 … 7 (the level format's most islands is 8).
    public static let islandRange: ClosedRange<Int> = 0...7
    /// The amounts `island.tuneMode` and `island.tunePhase` accept: −1 … 1 (the play refuses 0).
    public static let tuneRange: ClosedRange<Int> = -1...1
    /// The indices `island.setMode` accepts: 0 … 5 (the level format's most modes per island is 6).
    public static let modeRange: ClosedRange<Int> = 0...5
    /// The steps `island.setPhase` accepts: 0 … 15 (the level format's largest phase ring is 16 steps).
    public static let stepRange: ClosedRange<Int> = 0...15
    /// The values of `settings.tutorial`: 0 off, 1 on.
    public static let tutorialRange: ClosedRange<Int> = 0...1
    /// The values of `settings.clues`: 0 system, 1 on, 2 off.
    public static let cluesRange: ClosedRange<Int> = 0...2
    /// The largest magnitude of a whole action value: 2³¹ (``PuzzleCoreParts/wholeLimit``).
    public static let wholeLimit: Double = PuzzleCoreParts.wholeLimit
    /// The outcome code of a solved play (``PuzzleCoreParts/solvedCode``, "level-solved").
    public static let solvedCode: String = PuzzleCoreParts.solvedCode
    /// The outcome code of a failed play (``PuzzleCoreParts/failedCode``, "level-failed").
    public static let failedCode: String = PuzzleCoreParts.failedCode
    /// The control ids, in declaration order.
    public static let actionIDs: [String] = ["island.tuneMode", "island.tunePhase", "island.setMode",
                                             "island.setPhase", "play.undo", "play.redo", "play.restart",
                                             "play.commit", "level.open", "hint.next", "watch.start", "watch.step",
                                             "watch.stop", "settings.tutorial", "settings.clues"]
    /// The game's name in the catalog failure texts: "Harmonic Archipelago".
    public static let displayName: String = "Harmonic Archipelago"
    /// The opening level, named by the failure text of a catalog without it: "ha-001".
    public static let firstLevelID: String = "ha-001"

    /// The rule refusal codes of the game (`r03-g04.<code>`).
    typealias Rule = PuzzleRuleCode<ArchipelagoCodes>

    /// The game state and its rules: the shared session over ``HarmonicArchipelagoGame``.
    public var session: PuzzleSession<HarmonicArchipelagoGame>
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    /// A core over `session` at quality tier 0. Cost: O(1).
    public init(session: PuzzleSession<HarmonicArchipelagoGame>) {
        self.session = session
    }

    /// A core of the given values with a new ladder, an empty trace and no watching. Cost: O(1).
    init(catalog: ArchipelagoCurriculum, levelID: String, play: HarmonicArchipelagoPlay, aided: Bool,
         progress: ArchipelagoProgress, kept: [ArchipelagoKeptSolution], settings: GuideSettings, dropped: Int) {
        self.init(session: PuzzleSession<HarmonicArchipelagoGame>(
            catalog: catalog, levelID: levelID, play: play, aided: aided, progress: progress, kept: kept,
            settings: settings, dropped: dropped))
    }

    /// The opening of every preparation and reset: ha-001 fresh, fresh progress, standard settings, not aided; nil
    /// only when the catalog has no ha-001 (a damaged catalog, refused by its own decode first). Cost: O(levels).
    static func opening(catalog: ArchipelagoCurriculum) -> HarmonicArchipelagoExperienceCore? {
        PuzzleSession<HarmonicArchipelagoGame>.opening(catalog: catalog).map {
            (session: PuzzleSession<HarmonicArchipelagoGame>) -> HarmonicArchipelagoExperienceCore in
            HarmonicArchipelagoExperienceCore(session: session)
        }
    }

    // MARK: Views the shared defaults do not supply

    /// The bundled catalog (shared per process).
    var catalog: ArchipelagoCurriculum { session.catalog }
    /// The effective actions of the current play since its opening or restore (not saved).
    var trace: ArchipelagoTrace { session.trace }

    // MARK: Controls

    /// `range` as the declared value range of a control. Cost: O(1).
    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    /// The four island controls of research D6; the shared default `controls` appends the tail
    /// (`PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`), in ``actionIDs`` order. Cost: O(1).
    public static let gameControls: [ExperienceControl] = [
        ExperienceControl(id: "island.tuneMode", ranges: [declared(islandRange), declared(tuneRange)]),
        ExperienceControl(id: "island.tunePhase", ranges: [declared(islandRange), declared(tuneRange)]),
        ExperienceControl(id: "island.setMode", ranges: [declared(islandRange), declared(modeRange)]),
        ExperienceControl(id: "island.setPhase", ranges: [declared(islandRange), declared(stepRange)]),
    ]

    // MARK: Quality tier

    /// The quality tiers of the game: 4, one per look of the R03-G04-05 look table.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest. Cost: O(1).
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }

    // MARK: Actions

    /// The play action of an island or play control at `tick`, or nil for another control. Cost: O(1).
    public static func playAction(_ control: String, _ values: [Int], tick: Int) -> HarmonicArchipelagoAction? {
        switch control {
        case "island.tuneMode": .tuneMode(island: values[0], by: values[1], tick: tick)
        case "island.tunePhase": .tunePhase(island: values[0], by: values[1], tick: tick)
        case "island.setMode": .setMode(island: values[0], index: values[1], tick: tick)
        case "island.setPhase": .setPhase(island: values[0], step: values[1], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }
}
