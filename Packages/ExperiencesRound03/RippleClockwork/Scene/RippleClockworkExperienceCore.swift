// RippleClockworkExperienceCore — feature R03-G02-08 T-R03G0208-016 (agent G) (FR-R03G0208-001 … 008, 012;
// SC-R03G0208-001 … 004, 007; clarifications 1 … 4, 9; research D7, D8; data-model.md
// §RippleClockworkExperienceCore; contract specs/r03-g02-08-persistence-privacy-and-offline-pai/contracts/
// persistence.md). The adapter of the Ripple Clockwork kernel to the shared experience contract: the open level, its
// play, the trace of the play's effective actions (not saved), the hint ladder (its level not saved), the play's
// aided flag, the progress, the kept solutions, the guide settings, the watching mode and the count of kept solutions
// dropped at the last restore. It never draws and reads no clock; the game is turn-based, so `update(step:)` does
// nothing. The Ripple twin of Harmonic Helix's experience core.
//
// Preparation: the bundled catalog (once per process, `ClockCatalogCache`), level rc-001 fresh, `ClockProgress.fresh`,
// a new hint ladder, not aided, the standard settings, no kept solutions. Every seed prepares the same state; reset
// returns to it.
//
// Actions (14 controls, research D7; the engine refuses an undeclared control, a wrong value count, a non-finite or
// out-of-range value before the core sees it; called directly, the core refuses them itself with the same reasons):
//   dial.turn [0…2, −63…63]      turn dial d by n steps; dial.set [0…2, 0…63] set dial d to step s;
//   selector.shift [0…1, −1…1]   shift ratio selector r by n places;
//   play.undo, play.redo, play.restart, play.commit — the play's own actions; the action's `step` is the play tick;
//   level.open [1…100]           a fresh, unaided play of an open level (trace and ladder new); `r03-g02.locked`
//                                otherwise;
//   hint.next                    the hint ladder one level up, capped at 3 (accepted on an ended play too); reaching
//                                3 makes the play aided;
//   watch.start [1…100]          a fresh copy of that level at position 0 (`r03-g02.no-solution` without a kept
//                                solution); while watching it restarts watching at that level;
//   watch.step                   the next action of the kept solution on the copy (`r03-g02.watch-end` past the end;
//                                `r03-g02.no-solution` when not watching);
//   watch.stop                   back to the play left, unchanged (`r03-g02.no-solution` when not watching);
//   settings.tutorial [0…1]      1 on, 0 off; settings.clues [0…2] 0 system, 1 on, 2 off (allowed while watching).
// A value that is not a whole number (finite, |v| ≤ 2³¹, v = round(v)) is refused `r03-g02.not-whole`; a play action,
// `level.open` or `hint.next` while watching is refused `r03-g02.watching`; the play's own refusals are
// `r03-g02.<RejectReason raw value>` (for example `r03-g02.staleTick`). A refused action changes nothing.
//
// Hints (clarification 9): the core owns the shared `HintLadder`. An accepted turn, set, shift, undo, redo or restart
// resets the ladder's level to 0 (a commit does not); the core's own `aided` flag is the saved `play.aided` or-ed with
// the ladder's aided mark after each `hint.next`, and only `level.open` clears it. A commit that solves records the
// solve in the progress with `unaided: !aided` and offers the trace's solution for keeping: it is kept when
// `ClockSolutions.verifies` replays it on a fresh play of the level and `KeptSolutions.keeps` prefers it to the kept
// one (fewer moves; a tie keeps the old one). A solve whose trace began at a restore (the trace starts empty there) is
// kept only if that trace replays from the level's start. Only an accepted `play.commit` records a solve. Watching
// records nothing.
//
// Digest "r03-g02.ripple-clockwork.v2" (research D8): the level id, the play fingerprint (not the last tick, not the
// undo history), the aided flag, the progress digest, the kept solutions' count and each one's level, moves, action
// count and each action's canonical JSON. Never the settings, the ladder level, the watching state, the trace, the
// dropped count or the quality tier. Snapshot: `RippleClockworkSave.encoded()` (payload schema 2; the play left when
// watching). Restore: `RippleClockworkSave.decodeReconciling` (failing kept solutions dropped and counted in
// `dropped`), then `RippleClockworkPlay(level:restoring:)` with empty undo and redo, an empty trace, the ladder at
// level 0 and the saved aided flag; watching is never restored. Migration 1 → 2: `RippleClockworkSave.migrateOneToTwo`;
// a newer schema is refused by the shared chain. Outcome: `level-solved` while the play is solved, `level-failed`
// while it has failed, else nil. Integers only.
import Foundation
import RippleClockworkCore
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The watching mode: a kept solution played action by action on a fresh copy of its level (FR-R03G0208-007).
///
/// Cost: O(1) to read. Deterministic.
public struct ClockWatching: Sendable {
    /// The kept solution being watched and the number of its actions applied.
    public internal(set) var watch: SolutionWatch<RippleClockworkAction>
    /// The copy of the level the solution is applied to.
    public internal(set) var play: RippleClockworkPlay

    /// The watched level id.
    public var level: String { watch.solution.level }
    /// The number of actions applied so far (0 … ``count``).
    public var index: Int { watch.index }
    /// The solution's action count.
    public var count: Int { watch.count }
}

/// Ripple Clockwork's experience core: play, hints, progress, kept solutions, watching and settings over the bundled
/// catalog (see the file header for the actions, the digest and the snapshot).
///
/// Cost: O(1) per action except a solving commit (one replay of at most 64 actions) and a level lookup (O(levels)).
public struct RippleClockworkExperienceCore: ExperienceCore {
    /// The digest domain: "r03-g02.ripple-clockwork.v2".
    public static let digestDomain: String = "r03-g02.ripple-clockwork.v2"
    /// The payload schema of the snapshot: ``RippleClockworkSave/schema`` (2).
    public static let schemaVersion: Int = RippleClockworkSave.schema
    /// The catalog numbers a level control accepts: 1 … 100.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The dials a dial control accepts: 0 … 2 (the catalog's most dials is 3).
    public static let dialRange: ClosedRange<Int> = 0...2
    /// The amounts `dial.turn` accepts: −63 … 63 (the play refuses 0 and more than the dial's steps).
    public static let turnRange: ClosedRange<Int> = -63...63
    /// The steps `dial.set` accepts: 0 … 63 (the play refuses a step beyond the dial's own).
    public static let setRange: ClosedRange<Int> = 0...63
    /// The selectors `selector.shift` accepts: 0 … 1 (the catalog's most selectors is 2).
    public static let selectorRange: ClosedRange<Int> = 0...1
    /// The amounts `selector.shift` accepts: −1 … 1 (the play refuses 0).
    public static let shiftRange: ClosedRange<Int> = -1...1
    /// The values of `settings.tutorial`: 0 off, 1 on.
    public static let tutorialRange: ClosedRange<Int> = 0...1
    /// The values of `settings.clues`: 0 system, 1 on, 2 off.
    public static let cluesRange: ClosedRange<Int> = 0...2
    /// The largest magnitude of a whole action value: 2³¹.
    public static let wholeLimit: Double = 2_147_483_648
    /// The outcome code of a solved play.
    public static let solvedCode: String = "level-solved"
    /// The outcome code of a failed play.
    public static let failedCode: String = "level-failed"
    /// The control ids, in declaration order.
    public static let actionIDs: [String] = ["dial.turn", "dial.set", "selector.shift", "play.undo", "play.redo",
                                             "play.restart", "play.commit", "level.open", "hint.next", "watch.start",
                                             "watch.step", "watch.stop", "settings.tutorial", "settings.clues"]

    /// The rule refusal codes of the game (`r03-g02.<code>`).
    typealias Rule = PuzzleRuleCode<ClockCodes>

    /// The bundled catalog (shared per process).
    let catalog: ClockCurriculum
    /// The open level id.
    public private(set) var levelID: String
    /// The play of the open level.
    public private(set) var play: RippleClockworkPlay
    /// The progress (R03-G02-07).
    public private(set) var progress: ClockProgress
    /// The kept solutions, sorted by level id.
    public private(set) var kept: [ClockKeptSolution]
    /// The tutorial and clue settings.
    public private(set) var settings: GuideSettings
    /// Whether the current play is aided: the saved flag or-ed with the ladder's mark after each `hint.next`; cleared
    /// only by `level.open` (clarification 9). Saved as `play.aided` and digested.
    public private(set) var aided: Bool
    /// The hint ladder of the current play (its level is presentation: not saved, not digested, 0 after a restore).
    public private(set) var ladder: HintLadder
    /// The watching mode, or nil in play mode.
    public private(set) var watchState: ClockWatching?
    /// The kept solutions dropped by the restore that made this core (diagnostics; not digested, not saved).
    public private(set) var dropped: Int
    /// The effective actions of the current play since its opening or restore (not saved).
    var trace: ClockTrace
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    init(catalog: ClockCurriculum, levelID: String, play: RippleClockworkPlay, aided: Bool, progress: ClockProgress,
         kept: [ClockKeptSolution], settings: GuideSettings, dropped: Int) {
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
        self.trace = ClockTrace()
    }

    /// The opening of every preparation and reset: rc-001 fresh, fresh progress, standard settings, not aided; nil
    /// only when the catalog has no rc-001 (a damaged catalog, refused by its own decode first).
    static func opening(catalog: ClockCurriculum) -> RippleClockworkExperienceCore? {
        let id: String = ClockCatalogCache.id(number: 1)
        guard let level = ClockCatalogCache.level(id, in: catalog) else { return nil }
        return RippleClockworkExperienceCore(catalog: catalog, levelID: id, play: RippleClockworkPlay(level: level),
                                             aided: false, progress: ClockProgress.fresh, kept: [],
                                             settings: GuideSettings.standard, dropped: 0)
    }

    // MARK: Read-only views

    /// The saved state of this core: the play left when watching, never the watching position or the ladder level.
    public var save: RippleClockworkSave {
        RippleClockworkSave(level: levelID, play: play.state, aided: aided, progress: progress, kept: kept,
                            settings: settings)
    }

    /// The current play state.
    public var playState: RippleClockworkState { play.state }

    /// The hint ladder's level, 0 … 3 (0 after an opening, a restore and every accepted turn, set, shift, undo, redo
    /// or restart).
    public var hintLevel: Int { ladder.level }

    /// The watching position: actions applied and the solution's action count ("Step p of n"), or nil.
    public var watchPosition: (step: Int, count: Int)? {
        guard let watching = watchState else { return nil }
        return (step: watching.index, count: watching.count)
    }

    /// The watching value the UI shows and VoiceOver reads, "Step p of n" (p actions applied of the solution's n), or
    /// nil when not watching (SC-R03G0208-007).
    public var watchText: String? {
        watchState?.watch.text
    }

    /// The kept solution of level `id`, or nil. Cost: O(kept).
    public func keptSolution(level id: String) -> ClockKeptSolution? {
        kept.first { (solution: ClockKeptSolution) -> Bool in solution.level == id }
    }

    // MARK: Contract

    /// The migration chain: version 2, step 1 → 2 ``RippleClockworkSave/migrateOneToTwo(_:)``.
    public static var migrations: MigrationChain {
        MigrationChain(currentVersion: schemaVersion,
                       steps: [1: { (payload: [String: Any]) throws -> [String: Any] in
                                   try RippleClockworkSave.migrateOneToTwo(payload)
                               }])
    }

    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    private static let declaredControls: [ExperienceControl] = [
        ExperienceControl(id: "dial.turn", ranges: [declared(dialRange), declared(turnRange)]),
        ExperienceControl(id: "dial.set", ranges: [declared(dialRange), declared(setRange)]),
        ExperienceControl(id: "selector.shift", ranges: [declared(selectorRange), declared(shiftRange)]),
        ExperienceControl(id: "play.undo"),
        ExperienceControl(id: "play.redo"),
        ExperienceControl(id: "play.restart"),
        ExperienceControl(id: "play.commit"),
        ExperienceControl(id: "level.open", ranges: [declared(levelNumbers)]),
        ExperienceControl(id: "hint.next"),
        ExperienceControl(id: "watch.start", ranges: [declared(levelNumbers)]),
        ExperienceControl(id: "watch.step"),
        ExperienceControl(id: "watch.stop"),
        ExperienceControl(id: "settings.tutorial", ranges: [declared(tutorialRange)]),
        ExperienceControl(id: "settings.clues", ranges: [declared(cluesRange)]),
    ]

    /// The 14 controls (research D7), in ``actionIDs`` order.
    public static var controls: [ExperienceControl] { declaredControls }

    /// Prepares rc-001 fresh over the bundled catalog; every seed prepares the same state.
    ///
    /// - Throws: `CancellationError`, or an `ExperienceFailure` when the bundled catalog does not load.
    public static func prepare(seed: UInt64) async throws -> RippleClockworkExperienceCore {
        try Task.checkCancellation()
        let catalog: ClockCurriculum
        do throws(ClockCurriculumError) {
            catalog = try ClockCatalogCache.catalog()
        } catch {
            throw ExperienceFailure(code: error.reasonCode, message: "Ripple Clockwork catalog: \(error)")
        }
        guard let core = opening(catalog: catalog) else {
            throw ExperienceFailure(code: "r03-g02.catalog", message: "Ripple Clockwork catalog has no level rc-001")
        }
        return core
    }

    /// Does nothing: Ripple Clockwork is turn-based and its state changes only by actions.
    public mutating func update(step: Int) {}

    /// The quality tiers of the game: 4, one per look of the Ripple Clockwork look table.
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
            guard let whole = Self.whole(value) else { return Self.refuse(Rule.notWhole) }
            values.append(whole)
        }
        if let move = Self.playAction(action.control, values, tick: action.step) {
            guard watchState == nil else { return Self.refuse(Rule.watching) }
            return applyPlay(move)
        }
        switch action.control {
        case "level.open":
            guard watchState == nil else { return Self.refuse(Rule.watching) }
            return openLevel(number: values[0])
        case "hint.next":
            guard watchState == nil else { return Self.refuse(Rule.watching) }
            ladder = ladder.advanced()
            aided = aided || ladder.aided
            return .accepted
        case "watch.start":
            return startWatching(number: values[0])
        case "watch.step":
            return stepWatching()
        case "watch.stop":
            guard watchState != nil else { return Self.refuse(Rule.noSolution) }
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

    /// Returns to the preparation: rc-001 fresh, fresh progress, no kept solutions, standard settings, a new ladder,
    /// not aided, not watching, no dropped count. The quality tier is kept.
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

    /// Writes the digest fields (research D8): the domain, the level id, the play fingerprint, the aided flag, the
    /// progress digest and the kept solutions (count, then per solution its level, moves, action count and each
    /// action's JSON).
    public func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(Self.digestDomain)
        builder.add(levelID)
        builder.add(play.state.fingerprint)
        builder.add(aided)
        builder.add(progress.digest)
        builder.add(count: kept.count)
        for solution in kept {
            builder.add(solution.level)
            builder.add(solution.moves)
            builder.add(count: solution.actions.count)
            for action in solution.actions { builder.add(RippleClockworkSave.actionText(action)) }
        }
    }

    /// The canonical save bytes, ``RippleClockworkSave/encoded()`` (the play left when watching).
    public func snapshotPayload() throws -> Data {
        save.encoded()
    }

    /// Restores a schema 2 payload through ``RippleClockworkSave/decodeReconciling(_:catalog:)``; kept solutions
    /// that fail their checks are dropped and counted in ``dropped``. The undo history and the trace start empty, the
    /// ladder at level 0 with the saved aided flag kept by the core, and watching is off.
    ///
    /// - Throws: `ClockSaveRefusal` for a refused save, or the catalog's `ClockCurriculumError`.
    public static func restore(payload: Data, seed: UInt64) throws -> RippleClockworkExperienceCore {
        let catalog: ClockCurriculum = try ClockCatalogCache.catalog()
        let decoded: (save: RippleClockworkSave, dropped: Int) =
            try RippleClockworkSave.decodeReconciling(payload, catalog: catalog)
        let save: RippleClockworkSave = decoded.save
        guard let level = ClockCatalogCache.level(save.level, in: catalog) else {
            throw ClockSaveRefusal.unknownLevel(save.level)
        }
        guard let play = RippleClockworkPlay(level: level, restoring: save.play) else {
            throw ClockSaveRefusal.invalidPlay
        }
        return RippleClockworkExperienceCore(catalog: catalog, levelID: save.level, play: play, aided: save.aided,
                                             progress: save.progress, kept: save.kept, settings: save.settings,
                                             dropped: decoded.dropped)
    }

    // MARK: Actions

    /// `value` as an integer when it is a whole finite number of magnitude at most 2³¹, else nil.
    static func whole(_ value: Double) -> Int? {
        guard value.isFinite, abs(value) <= wholeLimit, value == value.rounded() else { return nil }
        return Int(value)
    }

    /// A rule refusal with `code`.
    static func refuse(_ code: String) -> ActionResult {
        .rejected(.rule(code: code))
    }

    /// The play action of a dial, selector or play control at `tick`, or nil for another control.
    static func playAction(_ control: String, _ values: [Int], tick: Int) -> RippleClockworkAction? {
        switch control {
        case "dial.turn": .turn(dial: values[0], by: values[1], tick: tick)
        case "dial.set": .set(dial: values[0], step: values[1], tick: tick)
        case "selector.shift": .shift(selector: values[0], by: values[1], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }

    /// Applies a play action; an accepted action other than a commit resets the ladder's level, and a solving commit
    /// records the solve and may keep its solution.
    private mutating func applyPlay(_ move: RippleClockworkAction) -> ActionResult {
        switch play.apply(move) {
        case .failure(let rejected):
            return Self.refuse(Rule.play(rejected.reason.rawValue))
        case .success(let state):
            trace.record(move)
            if case .commit = move {
                if state.status == .solved { recordSolve(state) }
            } else {
                ladder = ladder.reset()
            }
            return .accepted
        }
    }

    /// Records the solve of the open level (unaided only when the play is not aided) and keeps the trace's solution
    /// when it verifies and is better.
    private mutating func recordSolve(_ state: RippleClockworkState) {
        progress = progress.recordSolve(levelID, unaided: !aided)
        guard let solution = trace.solution(level: levelID, movesSpent: state.movesSpent),
              ClockSolutions.verifies(solution, level: play.level) else { return }
        let index: Int? = kept.firstIndex { (other: ClockKeptSolution) -> Bool in other.level == levelID }
        let old: ClockKeptSolution? = index.map { (position: Int) -> ClockKeptSolution in kept[position] }
        guard KeptSolutions.keeps(solution, over: old) else { return }
        if let index {
            kept[index] = solution
        } else {
            kept.append(solution)
            kept.sort { (lhs: ClockKeptSolution, rhs: ClockKeptSolution) -> Bool in lhs.level < rhs.level }
        }
    }

    /// Opens catalog level `number` with a fresh, unaided play (new trace and ladder) when the progress opens it.
    private mutating func openLevel(number: Int) -> ActionResult {
        let id: String = ClockCatalogCache.id(number: number)
        guard let level = ClockCatalogCache.level(id, in: catalog),
              case .success(let opened) = progress.open(id) else {
            return Self.refuse(Rule.locked)
        }
        progress = opened
        levelID = id
        play = RippleClockworkPlay(level: level)
        trace = ClockTrace()
        ladder = HintLadder()
        aided = false
        return .accepted
    }

    /// Starts (or restarts) watching the kept solution of catalog level `number` on a fresh copy of the level.
    private mutating func startWatching(number: Int) -> ActionResult {
        let id: String = ClockCatalogCache.id(number: number)
        guard let solution = keptSolution(level: id), let level = ClockCatalogCache.level(id, in: catalog) else {
            return Self.refuse(Rule.noSolution)
        }
        watchState = ClockWatching(watch: SolutionWatch(solution: solution), play: RippleClockworkPlay(level: level))
        return .accepted
    }

    /// Applies the next action of the watched solution to the copy.
    private mutating func stepWatching() -> ActionResult {
        guard var watching = watchState else { return Self.refuse(Rule.noSolution) }
        guard let next = watching.watch.next, let advanced = watching.watch.advanced() else {
            return Self.refuse(Rule.watchEnd)
        }
        switch watching.play.apply(next) {
        case .failure(let rejected):
            return Self.refuse(Rule.play(rejected.reason.rawValue))
        case .success:
            watching.watch = advanced
            watchState = watching
            return .accepted
        }
    }
}
