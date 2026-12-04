// HarmonicArchipelagoExperienceCore — feature R03-G04-08 T-R03G0408-014 (agent F) (clarifications 1 … 5; research
// D1, D6, D7; data-model.md §HarmonicArchipelagoExperienceCore; contract specs/r03-g04-08-persistence-privacy-and-
// offline-pai/contracts/persistence.md; plan.md §Fail-closed paths, §Numeric stability). The adapter of the Harmonic
// Archipelago kernel to the shared experience contract: the open level, its play, the trace of the play's effective
// actions (not saved), the hint ladder (its level not saved), the play's aided flag, the progress, the kept
// solutions, the guide settings, the watching mode and the count of kept solutions dropped at the last restore. It
// never draws and reads no clock; the game is turn-based, so `update(step:)` does nothing (the membrane tick is the
// scene's presentation, not game state). The Archipelago twin of Prism Symphony's experience core, over the shared
// `PuzzleWatching`, `KeptSolutions.merge`, `DigestBuilder.addKept` and `PuzzleCoreParts` (whole values, refusals,
// outcome codes, the control tail and the guide-setting switch) instead of private copies.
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
public struct HarmonicArchipelagoExperienceCore: ExperienceCore {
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

    /// The rule refusal codes of the game (`r03-g04.<code>`).
    typealias Rule = PuzzleRuleCode<ArchipelagoCodes>

    /// The bundled catalog (shared per process).
    let catalog: ArchipelagoCurriculum
    /// The open level id.
    public private(set) var levelID: String
    /// The play of the open level.
    public private(set) var play: HarmonicArchipelagoPlay
    /// The progress (R03-G04-07).
    public private(set) var progress: ArchipelagoProgress
    /// The kept solutions, sorted by level id.
    public private(set) var kept: [ArchipelagoKeptSolution]
    /// The tutorial and clue settings.
    public private(set) var settings: GuideSettings
    /// Whether the current play is aided: the saved flag or-ed with the ladder's mark after each `hint.next`; cleared
    /// only by `level.open` (clarification 5). Saved as `play.aided` and digested.
    public private(set) var aided: Bool
    /// The hint ladder of the current play (its level is presentation: not saved, not digested, 0 after a restore).
    public private(set) var ladder: HintLadder
    /// The watching mode, or nil in play mode.
    public private(set) var watchState: ArchipelagoWatching?
    /// The kept solutions dropped by the restore that made this core (diagnostics; not digested, not saved).
    public private(set) var dropped: Int
    /// The effective actions of the current play since its opening or restore (not saved).
    var trace: ArchipelagoTrace
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    /// A core of the given values with a new ladder, an empty trace and no watching. Cost: O(1).
    init(catalog: ArchipelagoCurriculum, levelID: String, play: HarmonicArchipelagoPlay, aided: Bool,
         progress: ArchipelagoProgress, kept: [ArchipelagoKeptSolution], settings: GuideSettings, dropped: Int) {
        self.catalog = catalog
        self.levelID = levelID
        self.play = play
        self.progress = progress
        self.kept = kept
        self.settings = settings
        self.aided = aided
        self.ladder = HintLadder()
        self.watchState = nil
        self.dropped = dropped
        self.trace = ArchipelagoTrace()
    }

    /// The opening of every preparation and reset: ha-001 fresh, fresh progress, standard settings, not aided; nil
    /// only when the catalog has no ha-001 (a damaged catalog, refused by its own decode first). Cost: O(levels).
    static func opening(catalog: ArchipelagoCurriculum) -> HarmonicArchipelagoExperienceCore? {
        let id: String = ArchipelagoCatalogCache.id(number: 1)
        guard let level = ArchipelagoCatalogCache.level(id, in: catalog) else { return nil }
        return HarmonicArchipelagoExperienceCore(catalog: catalog, levelID: id,
                                                 play: HarmonicArchipelagoPlay(level: level), aided: false,
                                                 progress: ArchipelagoProgress.fresh, kept: [],
                                                 settings: GuideSettings.standard, dropped: 0)
    }

    // MARK: Read-only views

    /// The saved state of this core: the play left when watching, never the watching position or the ladder level.
    /// Cost: O(k log k) for k kept solutions.
    public var save: HarmonicArchipelagoSave {
        HarmonicArchipelagoSave(level: levelID, play: play.state, aided: aided, progress: progress, kept: kept,
                                settings: settings)
    }

    /// The current play state. Cost: O(1).
    public var playState: HarmonicArchipelagoState { play.state }

    /// The hint ladder's level, 0 … 3 (0 after an opening, a restore and every accepted tune, set, undo, redo or
    /// restart). Cost: O(1).
    public var hintLevel: Int { ladder.level }

    /// The watching position: actions applied and the solution's action count ("Step p of n"), or nil. Cost: O(1).
    public var watchPosition: (step: Int, count: Int)? {
        guard let watching = watchState else { return nil }
        return (step: watching.index, count: watching.count)
    }

    /// The watching value the UI shows and VoiceOver reads, "Step p of n" (p actions applied of the solution's n), or
    /// nil when not watching. Cost: O(1).
    public var watchText: String? {
        watchState?.text
    }

    /// The kept solution of level `id`, or nil. Cost: O(kept).
    public func keptSolution(level id: String) -> ArchipelagoKeptSolution? {
        kept.first { (solution: ArchipelagoKeptSolution) -> Bool in solution.level == id }
    }

    // MARK: Contract

    /// The migration chain: version 2, step 1 → 2 ``HarmonicArchipelagoSave/migrateOneToTwo(_:)``. Cost: O(1).
    public static var migrations: MigrationChain {
        MigrationChain(currentVersion: schemaVersion,
                       steps: [1: { (payload: [String: Any]) throws -> [String: Any] in
                                   try HarmonicArchipelagoSave.migrateOneToTwo(payload)
                               }])
    }

    /// `range` as the declared value range of a control. Cost: O(1).
    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    /// The four island controls, then the shared tail (research D6).
    private static let declaredControls: [ExperienceControl] = [
        ExperienceControl(id: "island.tuneMode", ranges: [declared(islandRange), declared(tuneRange)]),
        ExperienceControl(id: "island.tunePhase", ranges: [declared(islandRange), declared(tuneRange)]),
        ExperienceControl(id: "island.setMode", ranges: [declared(islandRange), declared(modeRange)]),
        ExperienceControl(id: "island.setPhase", ranges: [declared(islandRange), declared(stepRange)]),
    ] + PuzzleCoreParts.tailControls(levelNumbers: levelNumbers, hints: true)

    /// The controls of research D6, in ``actionIDs`` order. Cost: O(1).
    public static var controls: [ExperienceControl] { declaredControls }

    /// Prepares ha-001 fresh over the bundled catalog; every seed prepares the same state.
    ///
    /// Cost: the first call loads the catalog; later calls O(levels). Deterministic.
    /// - Throws: `CancellationError`, or an `ExperienceFailure` when the bundled catalog does not load.
    public static func prepare(seed: UInt64) async throws -> HarmonicArchipelagoExperienceCore {
        try Task.checkCancellation()
        let catalog: ArchipelagoCurriculum
        do throws(ArchipelagoCurriculumError) {
            catalog = try ArchipelagoCatalogCache.catalog()
        } catch {
            throw ExperienceFailure(code: error.reasonCode, message: "Harmonic Archipelago catalog: \(error)")
        }
        guard let core = opening(catalog: catalog) else {
            throw ExperienceFailure(code: "r03-g04.catalog",
                                    message: "Harmonic Archipelago catalog has no level ha-001")
        }
        return core
    }

    /// Does nothing: Harmonic Archipelago is turn-based and its state changes only by actions. Cost: O(1).
    public mutating func update(step: Int) {}

    /// The quality tiers of the game: 4, one per look of the R03-G04-05 look table.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest. Cost: O(1).
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }

    /// Applies one action (see the file header). Cost: O(islands) except a commit's judgement, a solving commit's
    /// replay and a level lookup.
    public mutating func apply(_ action: ExperienceAction) -> ActionResult {
        if let refusal = ExperienceInput.validate(control: action.control, values: action.values,
                                                  controls: Self.declaredControls) {
            return .rejected(refusal)
        }
        var values: [Int] = []
        for value in action.values {
            guard let whole = PuzzleCoreParts.whole(value) else { return PuzzleCoreParts.refuse(Rule.notWhole) }
            values.append(whole)
        }
        if let move = Self.playAction(action.control, values, tick: action.step) {
            guard watchState == nil else { return PuzzleCoreParts.refuse(Rule.watching) }
            return applyPlay(move)
        }
        if let value = values.first,
           PuzzleCoreParts.applyGuideSetting(control: action.control, value: value, to: &settings) {
            return .accepted
        }
        switch action.control {
        case "level.open":
            guard watchState == nil else { return PuzzleCoreParts.refuse(Rule.watching) }
            return openLevel(number: values[0])
        case "hint.next":
            guard watchState == nil else { return PuzzleCoreParts.refuse(Rule.watching) }
            ladder = ladder.advanced()
            aided = aided || ladder.aided
            return .accepted
        case "watch.start":
            return startWatching(number: values[0])
        case "watch.step":
            return stepWatching()
        case "watch.stop":
            guard watchState != nil else { return PuzzleCoreParts.refuse(Rule.noSolution) }
            watchState = nil
            return .accepted
        default:
            return .rejected(.unknownControl(action.control))
        }
    }

    /// Returns to the preparation: ha-001 fresh, fresh progress, no kept solutions, standard settings, a new ladder,
    /// not aided, not watching, no dropped count. The quality tier is kept. Cost: O(levels).
    public mutating func reset() {
        guard var fresh = Self.opening(catalog: catalog) else { return }
        fresh.qualityTier = qualityTier
        self = fresh
    }

    /// `level-solved` while the play is solved, `level-failed` while it has failed, else nil. Cost: O(1).
    public var outcome: ExperienceOutcome? {
        switch play.state.status {
        case .solved: ExperienceOutcome(code: Self.solvedCode)
        case .failed: ExperienceOutcome(code: Self.failedCode)
        case .playing, .blocked: nil
        }
    }

    /// Writes the digest fields (research D7): the domain, the level id, the play fingerprint, the aided flag, the
    /// progress digest and the kept solutions (`addKept`: count, then per solution its level, moves, action count and
    /// each action's JSON). Cost: O(islands + kept actions).
    public func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(Self.digestDomain)
        builder.add(levelID)
        builder.add(play.state.fingerprint)
        builder.add(aided)
        builder.add(progress.digest)
        builder.addKept(kept)
    }

    /// The canonical save bytes, ``HarmonicArchipelagoSave/encoded()`` (the play left when watching). Cost: O(save
    /// size).
    public func snapshotPayload() throws -> Data {
        save.encoded()
    }

    /// Restores a schema 2 payload through ``HarmonicArchipelagoSave/decodeReconciling(_:catalog:)``; kept solutions
    /// that fail their checks are dropped and counted in ``dropped``. The undo history and the trace start empty, the
    /// ladder at level 0 with the saved aided flag kept by the core, and watching is off.
    ///
    /// Cost: as the reconciling decode. Deterministic.
    /// - Throws: `ArchipelagoSaveRefusal` for a refused save, or the catalog's `ArchipelagoCurriculumError`.
    public static func restore(payload: Data, seed: UInt64) throws -> HarmonicArchipelagoExperienceCore {
        let catalog: ArchipelagoCurriculum = try ArchipelagoCatalogCache.catalog()
        let decoded: (save: HarmonicArchipelagoSave, dropped: Int) =
            try HarmonicArchipelagoSave.decodeReconciling(payload, catalog: catalog)
        let save: HarmonicArchipelagoSave = decoded.save
        guard let level = ArchipelagoCatalogCache.level(save.level, in: catalog) else {
            throw ArchipelagoSaveRefusal.unknownLevel(save.level)
        }
        guard let play = HarmonicArchipelagoPlay(level: level, restoring: save.play) else {
            throw ArchipelagoSaveRefusal.invalidPlay
        }
        return HarmonicArchipelagoExperienceCore(catalog: catalog, levelID: save.level, play: play,
                                                 aided: save.aided, progress: save.progress, kept: save.kept,
                                                 settings: save.settings, dropped: decoded.dropped)
    }

    // MARK: Actions

    /// The play action of an island or play control at `tick`, or nil for another control. Cost: O(1).
    static func playAction(_ control: String, _ values: [Int], tick: Int) -> HarmonicArchipelagoAction? {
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

    /// Applies a play action; an accepted action other than a commit resets the ladder's level, and a solving commit
    /// records the solve and may keep its solution. Cost: O(islands) plus a commit's judgement.
    private mutating func applyPlay(_ move: HarmonicArchipelagoAction) -> ActionResult {
        switch play.apply(move) {
        case .failure(let rejected):
            return PuzzleCoreParts.refuse(Rule.play(rejected.reason.rawValue))
        case .success(let status):
            trace.record(move)
            if case .commit = move {
                if status == .solved { recordSolve(play.state) }
            } else {
                ladder = ladder.reset()
            }
            return .accepted
        }
    }

    /// Records the solve of the open level (unaided only when the play is not aided) and keeps the trace's solution
    /// when it verifies and is better. Cost: one replay of at most 64 actions.
    private mutating func recordSolve(_ state: HarmonicArchipelagoState) {
        progress = progress.recordSolve(levelID, unaided: !aided)
        guard let solution = trace.solution(level: levelID, movesSpent: state.movesSpent),
              ArchipelagoSolutions.verifies(solution, level: play.level) else { return }
        KeptSolutions.merge(solution, into: &kept)
    }

    /// Opens catalog level `number` with a fresh, unaided play (new trace and ladder) when the progress opens it.
    /// Cost: O(levels).
    private mutating func openLevel(number: Int) -> ActionResult {
        let id: String = ArchipelagoCatalogCache.id(number: number)
        guard let level = ArchipelagoCatalogCache.level(id, in: catalog),
              case .success(let opened) = progress.open(id) else {
            return PuzzleCoreParts.refuse(Rule.locked)
        }
        progress = opened
        levelID = id
        play = HarmonicArchipelagoPlay(level: level)
        trace = ArchipelagoTrace()
        ladder = HintLadder()
        aided = false
        return .accepted
    }

    /// Starts (or restarts) watching the kept solution of catalog level `number` on a fresh copy of the level.
    /// Cost: O(levels + kept).
    private mutating func startWatching(number: Int) -> ActionResult {
        let id: String = ArchipelagoCatalogCache.id(number: number)
        guard let solution = keptSolution(level: id), let level = ArchipelagoCatalogCache.level(id, in: catalog) else {
            return PuzzleCoreParts.refuse(Rule.noSolution)
        }
        watchState = ArchipelagoWatching(watch: SolutionWatch(solution: solution),
                                         play: HarmonicArchipelagoPlay(level: level))
        return .accepted
    }

    /// Applies the next action of the watched solution to the copy (`PuzzleWatching.stepped`). Cost: O(islands)
    /// plus a commit's judgement.
    private mutating func stepWatching() -> ActionResult {
        guard let watching = watchState else { return PuzzleCoreParts.refuse(Rule.noSolution) }
        do throws(ActionRejected) {
            let stepped: ArchipelagoWatching? = try watching.stepped {
                (copy: inout HarmonicArchipelagoPlay, next: HarmonicArchipelagoAction) throws(ActionRejected) -> Void in
                if case .failure(let rejected) = copy.apply(next) { throw rejected }
            }
            guard let stepped else { return PuzzleCoreParts.refuse(Rule.watchEnd) }
            watchState = stepped
            return .accepted
        } catch {
            return PuzzleCoreParts.refuse(Rule.play(error.reason.rawValue))
        }
    }
}
