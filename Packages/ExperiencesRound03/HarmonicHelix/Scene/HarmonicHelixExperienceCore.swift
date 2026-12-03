// HarmonicHelixExperienceCore — feature R03-G01-08 T-R03G0108-008 (agent B) (FR-R03G0108-001 … 008, 012;
// SC-R03G0108-001 … 004; clarifications 1 … 4; research D5 … D7; data-model.md §HarmonicHelixExperienceCore; contract
// specs/r03-g01-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The adapter of the Harmonic Helix
// kernel to the shared experience contract: the open level, its play, the trace of the play's effective actions (not
// saved), the progress, the kept solutions, the guide settings, the watching mode and the count of kept solutions
// dropped at the last restore. It never draws and reads no clock; the game is turn-based, so `update(step:)` does
// nothing.
//
// Preparation: the bundled catalog (once per process, `HelixCatalogCache`), level hh-001 fresh, `HelixProgress.fresh`,
// the standard settings, no kept solutions. Every seed prepares the same state; reset returns to it.
//
// Actions (12 controls, research D6; the engine refuses an undeclared control, a wrong value count, a non-finite or
// out-of-range value before the core sees it; called directly, the core refuses them itself with the same reasons):
//   dial.turn [0…5, −32…32]  turn dial d by n steps; dial.set [0…5, 0…63] set dial d to step s;
//   play.undo, play.redo, play.restart, play.commit — the play's own actions; the action's `step` is the play tick;
//   level.open [1…100]       a fresh play of an open level (the trace cleared); `r03-g01.locked` otherwise;
//   watch.start [1…100]      a fresh copy of that level at position 0 (`r03-g01.no-solution` without a kept solution);
//                            while watching it restarts watching at that level;
//   watch.step               the next action of the kept solution on the copy (`r03-g01.watch-end` past the end;
//                            `r03-g01.no-solution` when not watching);
//   watch.stop               back to the play left, unchanged (`r03-g01.no-solution` when not watching);
//   settings.tutorial [0…1]  1 on, 0 off; settings.clues [0…2] 0 system, 1 on, 2 off (allowed while watching).
// A value that is not a whole number is refused `r03-g01.not-whole`; a play action or `level.open` while watching is
// refused `r03-g01.watching`; the play's own refusals are `r03-g01.<RejectReason raw value>` (for example
// `r03-g01.staleTick`). A refused action changes nothing.
//
// A commit that solves records the solve in the progress as unaided (this core has no hint system; the shell's hints
// of R03-G01-07 are not actions of the core) and offers the trace's solution for keeping: it is kept when
// `HelixSolutions.verifies` replays it on a fresh play of the level and `HelixSolutions.keeps` prefers it to the kept
// one (fewer moves; a tie keeps the old one). A solve whose trace began at a restore (the trace starts empty there)
// is kept only if that trace replays from the level's start. Only an accepted `play.commit` records a solve.
// Watching records nothing.
//
// Digest "r03-g01.harmonic-helix.v2" (research D7): the level id, the play fingerprint (not the last tick, not the
// undo history), the progress digest, the kept solutions' count and each one's level, moves, action count and each
// action's canonical JSON. Never the settings, the watching state, the trace, the dropped count or the quality tier.
// Snapshot: `HelixSave.encoded()` (payload schema 2; the play left when watching). Restore:
// `HelixSave.decodeReconciling` (failing kept solutions dropped and counted in `dropped`), then
// `HarmonicHelixPlay(level:restoring:)` with empty undo and redo; watching is never restored. Migration 1 → 2:
// `HelixSave.migrateOneToTwo`; a newer schema is refused by the shared chain. Outcome: `level-solved` while the play
// is solved, `level-failed` while it has failed, else nil. Integers only.
//
// Since R03-G02-08 (research D3, D5) the rule codes come from the shared `PuzzleRuleCode` under `HelixCodes`, the
// watching position is the shared `SolutionWatch` ("Step p of n") and the trace is the shared `ActionTrace`; every
// code, text and digest is unchanged.
import Foundation
import HarmonicHelixCore
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// The refusal codes of the Harmonic Helix experience core (FR-R03G0108-008; research D6): the shared
/// ``PuzzleRuleCode`` under ``HelixCodes``.
public enum HarmonicHelixExperienceRule {
    /// The rule codes of the game.
    typealias Codes = PuzzleRuleCode<HelixCodes>
    /// The prefix of every code, and of the play's own refusals (`r03-g01.<RejectReason raw value>`): "r03-g01.".
    public static let prefix: String = HelixCodes.codePrefix + "."
    /// Opening a level the progress does not open: "r03-g01.locked".
    public static let locked: String = Codes.locked
    /// Watching a level without a kept solution, or stepping or stopping when not watching: "r03-g01.no-solution".
    public static let noSolution: String = Codes.noSolution
    /// A watching step past the last action: "r03-g01.watch-end".
    public static let watchEnd: String = Codes.watchEnd
    /// A play action or a level opening while watching: "r03-g01.watching".
    public static let watching: String = Codes.watching
    /// A value that is not a whole number: "r03-g01.not-whole".
    public static let notWhole: String = Codes.notWhole

    /// The code of a play refusal: the prefix and the reason's raw value. Cost: O(1).
    public static func play(_ reason: RejectReason) -> String {
        Codes.play(reason.rawValue)
    }
}

/// The watching mode: a kept solution played action by action on a fresh copy of its level (FR-R03G0108-007).
///
/// Cost: O(1) to read. Deterministic.
public struct HelixWatching: Sendable {
    /// The watching position: the kept solution and the number of its actions applied (the shared watch).
    public internal(set) var watch: HelixSolutionWatch
    /// The copy of the level the solution is applied to.
    public internal(set) var play: HarmonicHelixPlay

    /// A watch of `solution` at position 0 on `play`, a fresh copy of its level.
    init(solution: HelixKeptSolution, play: HarmonicHelixPlay) {
        self.watch = HelixSolutionWatch(solution: solution)
        self.play = play
    }

    /// The kept solution being watched.
    public var solution: HelixKeptSolution { watch.solution }
    /// The number of actions applied so far (0 … the solution's action count).
    public var index: Int { watch.index }
    /// The watched level id.
    public var level: String { solution.level }
    /// The solution's action count.
    public var count: Int { watch.count }
}

/// Harmonic Helix's experience core: play, progress, kept solutions, watching and settings over the bundled catalog
/// (see the file header for the actions, the digest and the snapshot).
///
/// Cost: O(1) per action except a solving commit (one replay of at most 64 actions) and a level lookup (O(levels)).
public struct HarmonicHelixExperienceCore: ExperienceCore {
    /// The digest domain: "r03-g01.harmonic-helix.v2".
    public static let digestDomain: String = "r03-g01.harmonic-helix.v2"
    /// The payload schema of the snapshot: ``HelixSave/schema`` (2).
    public static let schemaVersion: Int = HelixSave.schema
    /// The catalog numbers a level control accepts: 1 … 100.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The dials a dial control accepts: 0 … 5.
    public static let dialRange: ClosedRange<Int> = 0...5
    /// The amounts `dial.turn` accepts: −32 … 32 (the play refuses 0 and more than the dial's steps).
    public static let turnRange: ClosedRange<Int> = -32...32
    /// The steps `dial.set` accepts: 0 … 63 (the play refuses a step beyond the dial's own).
    public static let setRange: ClosedRange<Int> = 0...63
    /// The values of `settings.tutorial`: 0 off, 1 on.
    public static let tutorialRange: ClosedRange<Int> = 0...1
    /// The values of `settings.clues`: 0 system, 1 on, 2 off.
    public static let cluesRange: ClosedRange<Int> = 0...2
    /// The outcome code of a solved play.
    public static let solvedCode: String = "level-solved"
    /// The outcome code of a failed play.
    public static let failedCode: String = "level-failed"
    /// The control ids, in declaration order.
    public static let actionIDs: [String] = ["dial.turn", "dial.set", "play.undo", "play.redo", "play.restart",
                                             "play.commit", "level.open", "watch.start", "watch.step", "watch.stop",
                                             "settings.tutorial", "settings.clues"]

    /// The bundled catalog (shared per process).
    let catalog: HelixCurriculum
    /// The open level id.
    public private(set) var levelID: String
    /// The play of the open level.
    public private(set) var play: HarmonicHelixPlay
    /// The progress (R03-G01-07).
    public private(set) var progress: HelixProgress
    /// The kept solutions, sorted by level id.
    public private(set) var kept: [HelixKeptSolution]
    /// The tutorial and clue settings.
    public private(set) var settings: HelixGuideSettings
    /// The watching mode, or nil in play mode.
    public private(set) var watchState: HelixWatching?
    /// The kept solutions dropped by the restore that made this core (diagnostics; not digested, not saved).
    public private(set) var dropped: Int
    /// The effective actions of the current play since its opening, restart or restore (research D5; not saved).
    var recorder: HelixTraceRecorder
    /// The quality tier, 0 … 3 (0 is the richest look, `HelixLookTable.standard.tiers[qualityTier]`); set by the shell
    /// through `setQualityTier(_:)` (R03-G01-09 T-R03G0109-003). Presentation only: not digested, not saved, kept by
    /// `reset()`.
    public private(set) var qualityTier: Int = 0

    init(catalog: HelixCurriculum, levelID: String, play: HarmonicHelixPlay, progress: HelixProgress,
         kept: [HelixKeptSolution], settings: HelixGuideSettings, dropped: Int) {
        self.catalog = catalog
        self.levelID = levelID
        self.play = play
        self.progress = progress
        self.kept = kept
        self.settings = settings
        self.watchState = nil
        self.dropped = dropped
        self.recorder = HelixTraceRecorder()
    }

    /// The opening of every preparation and reset: hh-001 fresh, fresh progress, standard settings; nil only when
    /// the catalog has no hh-001 (a damaged catalog, refused by its own decode first).
    static func opening(catalog: HelixCurriculum) -> HarmonicHelixExperienceCore? {
        let id: String = HelixCatalogCache.id(number: 1)
        guard let level = HelixCatalogCache.level(id, in: catalog) else { return nil }
        return HarmonicHelixExperienceCore(catalog: catalog, levelID: id, play: HarmonicHelixPlay(level: level),
                                           progress: HelixProgress.fresh, kept: [],
                                           settings: HelixGuideSettings.standard, dropped: 0)
    }

    // MARK: Read-only views

    /// The saved state of this core: the play left when watching, never the watching position.
    public var save: HelixSave {
        HelixSave(level: levelID, play: play.state, progress: progress, kept: kept, settings: settings)
    }

    /// The current play state.
    public var playState: HarmonicHelixState { play.state }

    /// The watching position: actions applied and the solution's action count ("Step p of n"), or nil.
    public var watchPosition: (step: Int, count: Int)? {
        guard let watching = watchState else { return nil }
        return (step: watching.index, count: watching.count)
    }

    /// The watching value the UI shows and VoiceOver reads, "Step p of n" (p actions applied of the solution's n), or
    /// nil when not watching (T-R03G0108-027, SC-R03G0108-007).
    public var watchText: String? {
        watchState?.watch.text
    }

    /// The kept solution of level `id`, or nil. Cost: O(kept).
    public func keptSolution(level id: String) -> HelixKeptSolution? {
        kept.first { (solution: HelixKeptSolution) -> Bool in solution.level == id }
    }

    // MARK: Contract

    /// The migration chain: version 2, step 1 → 2 ``HelixSave/migrateOneToTwo(_:)``.
    public static var migrations: MigrationChain {
        MigrationChain(currentVersion: schemaVersion,
                       steps: [1: { (payload: [String: Any]) throws -> [String: Any] in
                                   try HelixSave.migrateOneToTwo(payload)
                               }])
    }

    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    private static let declaredControls: [ExperienceControl] = [
        ExperienceControl(id: "dial.turn", ranges: [declared(dialRange), declared(turnRange)]),
        ExperienceControl(id: "dial.set", ranges: [declared(dialRange), declared(setRange)]),
        ExperienceControl(id: "play.undo"),
        ExperienceControl(id: "play.redo"),
        ExperienceControl(id: "play.restart"),
        ExperienceControl(id: "play.commit"),
        ExperienceControl(id: "level.open", ranges: [declared(levelNumbers)]),
        ExperienceControl(id: "watch.start", ranges: [declared(levelNumbers)]),
        ExperienceControl(id: "watch.step"),
        ExperienceControl(id: "watch.stop"),
        ExperienceControl(id: "settings.tutorial", ranges: [declared(tutorialRange)]),
        ExperienceControl(id: "settings.clues", ranges: [declared(cluesRange)]),
    ]

    /// The 12 controls (research D6), in ``actionIDs`` order.
    public static var controls: [ExperienceControl] { declaredControls }

    /// Prepares hh-001 fresh over the bundled catalog; every seed prepares the same state.
    ///
    /// - Throws: `CancellationError`, or an `ExperienceFailure` when the bundled catalog does not load.
    public static func prepare(seed: UInt64) async throws -> HarmonicHelixExperienceCore {
        try Task.checkCancellation()
        let catalog: HelixCurriculum
        do throws(HelixCurriculumError) {
            catalog = try HelixCatalogCache.catalog()
        } catch {
            throw ExperienceFailure(code: error.reasonCode, message: "Harmonic Helix catalog: \(error)")
        }
        guard let core = opening(catalog: catalog) else {
            throw ExperienceFailure(code: "r03-g01.catalog", message: "Harmonic Helix catalog has no level hh-001")
        }
        return core
    }

    /// Does nothing: Harmonic Helix is turn-based and its state changes only by actions.
    public mutating func update(step: Int) {}

    /// The quality tiers of the game: 4, one per look of `HelixLookTable.standard` (FR-R03G0109-008).
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest.
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }

    /// Applies one action (see the file header). Cost: O(1) except a solving commit and a level lookup.
    public mutating func apply(_ action: ExperienceAction) -> ActionResult {
        if let refusal = ExperienceInput.validate(control: action.control, values: action.values,
                                                  controls: Self.declaredControls) {
            return .rejected(refusal)
        }
        var values: [Int] = []
        for value in action.values {
            guard let whole = Self.whole(value) else { return Self.refuse(HarmonicHelixExperienceRule.notWhole) }
            values.append(whole)
        }
        if let move = Self.playAction(action.control, values, tick: action.step) {
            guard watchState == nil else { return Self.refuse(HarmonicHelixExperienceRule.watching) }
            return applyPlay(move)
        }
        switch action.control {
        case "level.open":
            guard watchState == nil else { return Self.refuse(HarmonicHelixExperienceRule.watching) }
            return openLevel(number: values[0])
        case "watch.start":
            return startWatching(number: values[0])
        case "watch.step":
            return stepWatching()
        case "watch.stop":
            guard watchState != nil else { return Self.refuse(HarmonicHelixExperienceRule.noSolution) }
            watchState = nil
            return .accepted
        case "settings.tutorial":
            settings.tutorial = values[0] == 1
            return .accepted
        case "settings.clues":
            switch values[0] {
            case 1: settings.clues = .on
            case 2: settings.clues = .off
            default: settings.clues = .system
            }
            return .accepted
        default:
            return .rejected(.unknownControl(action.control))
        }
    }

    /// Returns to the preparation: hh-001 fresh, fresh progress, no kept solutions, standard settings, not watching,
    /// no dropped count.
    public mutating func reset() {
        guard var fresh = Self.opening(catalog: catalog) else { return }
        fresh.qualityTier = qualityTier
        self = fresh
    }

    /// `level-solved` while the play is solved, `level-failed` while it has failed, else nil.
    public var outcome: ExperienceOutcome? {
        switch play.state.status {
        case .solved: ExperienceOutcome(code: Self.solvedCode)
        case .failed: ExperienceOutcome(code: Self.failedCode)
        case .playing, .blocked: nil
        }
    }

    /// Writes the digest fields (research D7): the domain, the level id, the play fingerprint, the progress digest
    /// and the kept solutions (count, then per solution its level, moves, action count and each action's JSON).
    public func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(Self.digestDomain)
        builder.add(levelID)
        builder.add(play.state.fingerprint)
        builder.add(progress.digest)
        builder.add(count: kept.count)
        for solution in kept {
            builder.add(solution.level)
            builder.add(solution.moves)
            builder.add(count: solution.actions.count)
            for action in solution.actions { builder.add(HelixSave.actionText(action)) }
        }
    }

    /// The canonical save bytes, ``HelixSave/encoded()`` (the play left when watching).
    public func snapshotPayload() throws -> Data {
        save.encoded()
    }

    /// Restores a schema 2 payload through ``HelixSave/decodeReconciling(_:catalog:)``; kept solutions that fail
    /// their checks are dropped and counted in ``dropped``. The undo history starts empty and watching is off.
    ///
    /// - Throws: ``HelixSaveRefusal`` for a refused save, or the catalog's `HelixCurriculumError`.
    public static func restore(payload: Data, seed: UInt64) throws -> HarmonicHelixExperienceCore {
        let catalog: HelixCurriculum = try HelixCatalogCache.catalog()
        let decoded: (save: HelixSave, dropped: Int) = try HelixSave.decodeReconciling(payload, catalog: catalog)
        let save: HelixSave = decoded.save
        guard let level = HelixCatalogCache.level(save.level, in: catalog) else {
            throw HelixSaveRefusal.unknownLevel(save.level)
        }
        guard let play = HarmonicHelixPlay(level: level, restoring: save.play) else {
            throw HelixSaveRefusal.invalidPlay
        }
        return HarmonicHelixExperienceCore(catalog: catalog, levelID: save.level, play: play, progress: save.progress,
                                           kept: save.kept, settings: save.settings, dropped: decoded.dropped)
    }

    // MARK: Actions

    /// `value` as an integer when it is a whole finite number in `Int`'s range, else nil.
    static func whole(_ value: Double) -> Int? {
        guard value.isFinite, value == value.rounded(), abs(value) < 9.0e15 else { return nil }
        return Int(value)
    }

    /// A rule refusal with `code`.
    static func refuse(_ code: String) -> ActionResult {
        .rejected(.rule(code: code))
    }

    /// The play action of a dial or play control at `tick`, or nil for another control.
    static func playAction(_ control: String, _ values: [Int], tick: Int) -> HarmonicHelixAction? {
        switch control {
        case "dial.turn": .turn(dial: values[0], by: values[1], tick: tick)
        case "dial.set": .set(dial: values[0], step: values[1], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }

    /// Applies a play action; a solving commit records the solve and may keep its solution.
    private mutating func applyPlay(_ move: HarmonicHelixAction) -> ActionResult {
        switch play.apply(move) {
        case .failure(let rejected):
            return Self.refuse(HarmonicHelixExperienceRule.play(rejected.reason))
        case .success(let state):
            recorder.record(move, accepted: state)
            if case .commit = move, state.status == .solved { recordSolve(state) }
            return .accepted
        }
    }

    /// Records the solve of the open level as unaided and keeps the trace's solution when it verifies and is better.
    private mutating func recordSolve(_ state: HarmonicHelixState) {
        progress = progress.recordSolve(levelID, unaided: true)
        guard let solution = recorder.solution(level: levelID, solved: state),
              HelixSolutions.verifies(solution, level: play.level) else { return }
        let index: Int? = kept.firstIndex { (other: HelixKeptSolution) -> Bool in other.level == levelID }
        let old: HelixKeptSolution? = index.map { (position: Int) -> HelixKeptSolution in kept[position] }
        guard HelixSolutions.keeps(solution, over: old) else { return }
        if let index {
            kept[index] = solution
        } else {
            kept.append(solution)
            kept.sort { (lhs: HelixKeptSolution, rhs: HelixKeptSolution) -> Bool in lhs.level < rhs.level }
        }
    }

    /// Opens catalog level `number` with a fresh play when the progress opens it.
    private mutating func openLevel(number: Int) -> ActionResult {
        let id: String = HelixCatalogCache.id(number: number)
        guard let level = HelixCatalogCache.level(id, in: catalog),
              case .success(let opened) = progress.open(id) else {
            return Self.refuse(HarmonicHelixExperienceRule.locked)
        }
        progress = opened
        levelID = id
        play = HarmonicHelixPlay(level: level)
        recorder = HelixTraceRecorder()
        return .accepted
    }

    /// Starts (or restarts) watching the kept solution of catalog level `number` on a fresh copy of the level.
    private mutating func startWatching(number: Int) -> ActionResult {
        let id: String = HelixCatalogCache.id(number: number)
        guard let solution = keptSolution(level: id), let level = HelixCatalogCache.level(id, in: catalog) else {
            return Self.refuse(HarmonicHelixExperienceRule.noSolution)
        }
        watchState = HelixWatching(solution: solution, play: HarmonicHelixPlay(level: level))
        return .accepted
    }

    /// Applies the next action of the watched solution to the copy.
    private mutating func stepWatching() -> ActionResult {
        guard var watching = watchState else { return Self.refuse(HarmonicHelixExperienceRule.noSolution) }
        guard let next = watching.watch.next, let advanced = watching.watch.advanced() else {
            return Self.refuse(HarmonicHelixExperienceRule.watchEnd)
        }
        switch watching.play.apply(next) {
        case .failure(let rejected):
            return Self.refuse(HarmonicHelixExperienceRule.play(rejected.reason))
        case .success:
            watching.watch = advanced
            watchState = watching
            return .accepted
        }
    }
}
