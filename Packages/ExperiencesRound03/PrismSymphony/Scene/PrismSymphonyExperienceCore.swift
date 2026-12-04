// PrismSymphonyExperienceCore — feature R03-G03-08 T-R03G0308-016 (agent G) (clarifications 1 … 5; research D1,
// D6, D7; data-model.md §PrismSymphonyExperienceCore; contract specs/r03-g03-08-persistence-privacy-and-offline-pai/
// contracts/persistence.md; plan.md §Fail-closed paths, §Numeric stability). The adapter of the Prism Symphony
// kernel to the shared experience contract: the open level, its play, the trace of the play's effective actions (not
// saved), the hint ladder (its level not saved), the play's aided flag, the progress, the kept solutions, the guide
// settings, the watching mode and the count of kept solutions dropped at the last restore. It never draws and reads
// no clock; the game is turn-based, so `update(step:)` does nothing. The Prism twin of Ripple Clockwork's experience
// core, over the shared `PuzzleWatching`, `KeptSolutions.merge` and `DigestBuilder.addKept`.
// Adoption — feature R03-G04-08 T-R03G0408-006 (agent C): the whole-number check, the rule refusal, the outcome codes,
// the controls after the two prism controls and the two guide settings are the shared `PuzzleCoreParts`, with the
// same codes, control list and order, and the same settings.
// Adoption — feature R03-G04-08 T-R03G0408-031 (agent J): the state and the rules after the whole-number check are
// VisualCore's `PuzzleSession` over `PrismSymphonyGame` (lifted from this core), with the same refusal order, codes,
// digest fields and save bytes; this core keeps the controls, the input checks, the quality tier and the forwarding.
//
// Preparation: the bundled catalog (once per process, `PrismCatalogCache`), level ps-001 fresh, `PrismProgress.fresh`,
// a new hint ladder, not aided, the standard settings, no kept solutions. Every seed prepares the same state; reset
// returns to it.
//
// Actions (13 controls, the list of research D6; the engine refuses an undeclared control, a wrong value count, a
// non-finite or out-of-range value before the core sees it; called directly, the core refuses them itself with the
// same reasons):
//   prism.turn [0…23, −1…1]      turn prism p by n places; prism.set [0…23, 0…10] set prism p to index i (the
//                                level format's maxima; the play refuses values its level lacks);
//   play.undo, play.redo, play.restart, play.commit — the play's own actions; the action's `step` is the play tick;
//   level.open [1…100]           a fresh, unaided play of an open level (trace and ladder new); `r03-g03.locked`
//                                otherwise;
//   hint.next                    the hint ladder one level up, capped at 3 (accepted on an ended play too); reaching
//                                3 makes the play aided;
//   watch.start [1…100]          a fresh copy of that level at position 0 (`r03-g03.no-solution` without a kept
//                                solution); while watching it restarts watching at that level;
//   watch.step                   the next action of the kept solution on the copy (`r03-g03.watch-end` past the end;
//                                `r03-g03.no-solution` when not watching);
//   watch.stop                   back to the play left, unchanged (`r03-g03.no-solution` when not watching);
//   settings.tutorial [0…1]      1 on, 0 off; settings.clues [0…2] 0 system, 1 on, 2 off (allowed while watching).
// A value that is not a whole number (finite, |v| ≤ 2³¹, v = round(v)) is refused `r03-g03.not-whole`; a play action,
// `level.open` or `hint.next` while watching is refused `r03-g03.watching`; the play's own refusals are
// `r03-g03.<RejectReason raw value>` (for example `r03-g03.fixedPrism`). A refused action changes nothing.
//
// Hints (clarification 5): the core owns the shared `HintLadder`. An accepted turn, set, undo, redo or restart resets
// the ladder's level to 0 (a commit does not); the core's own `aided` flag is the saved `play.aided` or-ed with the
// ladder's aided mark after each `hint.next`, and only `level.open` clears it. A commit that solves records the solve
// in the progress with `unaided: !aided` and offers the trace's solution for keeping: it is kept when
// `PrismSolutions.verifies` replays it on a fresh play of the level and `KeptSolutions.merge` prefers it to the kept
// one (fewer moves; a tie keeps the old one). A solve whose trace began at a restore (the trace starts empty there) is
// kept only if that trace replays from the level's start. Only an accepted `play.commit` records a solve. Watching
// records nothing.
//
// Digest "r03-g03.prism-symphony.v2" (research D7): the level id, the play fingerprint (not the last tick, not the
// undo history), the aided flag, the progress digest and the kept solutions (`DigestBuilder.addKept`: count, then
// each one's level, moves, action count and each action's canonical JSON). Never the settings, the ladder level, the
// watching state, the trace, the dropped count or the quality tier. Snapshot: `PrismSymphonySave.encoded()` (payload
// schema 2; the play left when watching). Restore: `PrismSymphonySave.decodeReconciling` (failing kept solutions
// dropped and counted in `dropped`), then `PrismSymphonyPlay(level:restoring:)` with empty undo and redo, an empty
// trace, the ladder at level 0 and the saved aided flag; watching is never restored. Migration 1 → 2:
// `PrismSymphonySave.migrateOneToTwo`; a newer schema is refused by the shared chain. Outcome: `level-solved` while the
// play is solved, `level-failed` while it has failed, else nil. Integers only.
import Foundation
import PrismSymphonyCore
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// The watching mode of Prism Symphony: a kept solution played action by action on a fresh copy of its level (the
/// shared `PuzzleWatching`, as `PuzzleSession` holds it).
public typealias PrismWatching = PuzzleSession<PrismSymphonyGame>.Watching

/// Prism Symphony's experience core: play, hints, progress, kept solutions, watching and settings over the bundled
/// catalog (see the file header for the actions, the digest and the snapshot).
///
/// Cost: O(prisms) per action except a solving commit (one replay of at most 64 actions) and a level lookup
/// (O(levels)).
public struct PrismSymphonyExperienceCore: ExperienceCore {
    /// The digest domain: "r03-g03.prism-symphony.v2".
    public static let digestDomain: String = "r03-g03.prism-symphony.v2"
    /// The payload schema of the snapshot: ``PrismSymphonySave/schema`` (2).
    public static let schemaVersion: Int = PrismSymphonySave.schema
    /// The catalog numbers a level control accepts: 1 … 100.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The prisms a prism control accepts: 0 … 23 (the level format's most prisms is 24).
    public static let prismRange: ClosedRange<Int> = 0...23
    /// The amounts `prism.turn` accepts: −1 … 1 (the play refuses 0).
    public static let turnRange: ClosedRange<Int> = -1...1
    /// The indices `prism.set` accepts: 0 … 10 (the level format's most transfers per prism is 11).
    public static let setRange: ClosedRange<Int> = 0...10
    /// The values of `settings.tutorial`: 0 off, 1 on.
    public static let tutorialRange: ClosedRange<Int> = 0...1
    /// The values of `settings.clues`: 0 system, 1 on, 2 off.
    public static let cluesRange: ClosedRange<Int> = 0...2
    /// The largest magnitude of a whole action value: 2³¹ (the shared ``PuzzleCoreParts/wholeLimit``).
    public static let wholeLimit: Double = PuzzleCoreParts.wholeLimit
    /// The outcome code of a solved play: "level-solved" (the shared ``PuzzleCoreParts/solvedCode``).
    public static let solvedCode: String = PuzzleCoreParts.solvedCode
    /// The outcome code of a failed play: "level-failed" (the shared ``PuzzleCoreParts/failedCode``).
    public static let failedCode: String = PuzzleCoreParts.failedCode
    /// The control ids, in declaration order.
    public static let actionIDs: [String] = ["prism.turn", "prism.set", "play.undo", "play.redo", "play.restart",
                                             "play.commit", "level.open", "hint.next", "watch.start", "watch.step",
                                             "watch.stop", "settings.tutorial", "settings.clues"]

    /// The rule refusal codes of the game (`r03-g03.<code>`).
    typealias Rule = PuzzleRuleCode<PrismCodes>

    /// The shared session: level, play, progress, kept solutions, settings, aided flag, hint ladder, watching state,
    /// dropped count and trace.
    var session: PuzzleSession<PrismSymphonyGame>
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    /// A core over `session` at quality tier 0. Cost: O(1).
    init(session: PuzzleSession<PrismSymphonyGame>) {
        self.session = session
    }

    /// The opening of every preparation and reset: ps-001 fresh, fresh progress, standard settings, not aided; nil
    /// only when the catalog has no ps-001 (a damaged catalog, refused by its own decode first).
    static func opening(catalog: PrismCurriculum) -> PrismSymphonyExperienceCore? {
        PuzzleSession<PrismSymphonyGame>.opening(catalog: catalog).map {
            (session: PuzzleSession<PrismSymphonyGame>) -> PrismSymphonyExperienceCore in
            PrismSymphonyExperienceCore(session: session)
        }
    }

    // MARK: Read-only views

    /// The bundled catalog (shared per process).
    var catalog: PrismCurriculum { session.catalog }
    /// The open level id.
    public var levelID: String { session.levelID }
    /// The play of the open level.
    public var play: PrismSymphonyPlay { session.play }
    /// The progress (R03-G03-07).
    public var progress: PrismProgress { session.progress }
    /// The kept solutions, sorted by level id.
    public var kept: [PrismKeptSolution] { session.kept }
    /// The tutorial and clue settings.
    public var settings: GuideSettings { session.settings }
    /// Whether the current play is aided: the saved flag or-ed with the ladder's mark after each `hint.next`; cleared
    /// only by `level.open` (clarification 5). Saved as `play.aided` and digested.
    public var aided: Bool { session.aided }
    /// The hint ladder of the current play (its level is presentation: not saved, not digested, 0 after a restore).
    public var ladder: HintLadder { session.ladder }
    /// The watching mode, or nil in play mode.
    public var watchState: PrismWatching? { session.watchState }
    /// The kept solutions dropped by the restore that made this core (diagnostics; not digested, not saved).
    public var dropped: Int { session.dropped }
    /// The effective actions of the current play since its opening or restore (not saved).
    var trace: PrismTrace { session.trace }

    /// The saved state of this core: the play left when watching, never the watching position or the ladder level.
    public var save: PrismSymphonySave { session.save }

    /// The current play state.
    public var playState: PrismSymphonyState { session.playState }

    /// The hint ladder's level, 0 … 3 (0 after an opening, a restore and every accepted turn, set, undo, redo or
    /// restart).
    public var hintLevel: Int { session.hintLevel }

    /// The watching position: actions applied and the solution's action count ("Step p of n"), or nil.
    public var watchPosition: (step: Int, count: Int)? { session.watchPosition }

    /// The watching value the UI shows and VoiceOver reads, "Step p of n" (p actions applied of the solution's n), or
    /// nil when not watching.
    public var watchText: String? { session.watchText }

    /// The kept solution of level `id`, or nil. Cost: O(kept).
    public func keptSolution(level id: String) -> PrismKeptSolution? {
        session.keptSolution(level: id)
    }

    // MARK: Contract

    /// The migration chain: version 2, step 1 → 2 ``PrismSymphonySave/migrateOneToTwo(_:)``.
    public static var migrations: MigrationChain {
        MigrationChain(currentVersion: schemaVersion,
                       steps: [1: { (payload: [String: Any]) throws -> [String: Any] in
                                   try PrismSymphonySave.migrateOneToTwo(payload)
                               }])
    }

    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    /// The two prism controls, then the shared tail (`PuzzleCoreParts.tailControls`, with `hint.next`).
    private static let declaredControls: [ExperienceControl] = [
        ExperienceControl(id: "prism.turn", ranges: [declared(prismRange), declared(turnRange)]),
        ExperienceControl(id: "prism.set", ranges: [declared(prismRange), declared(setRange)]),
    ] + PuzzleCoreParts.tailControls(levelNumbers: levelNumbers, hints: true)

    /// The controls of research D6, in ``actionIDs`` order.
    public static var controls: [ExperienceControl] { declaredControls }

    /// Prepares ps-001 fresh over the bundled catalog; every seed prepares the same state.
    ///
    /// - Throws: `CancellationError`, or an `ExperienceFailure` when the bundled catalog does not load.
    public static func prepare(seed: UInt64) async throws -> PrismSymphonyExperienceCore {
        try Task.checkCancellation()
        let catalog: PrismCurriculum
        do throws(PrismCurriculumError) {
            catalog = try PrismCatalogCache.catalog()
        } catch {
            throw ExperienceFailure(code: error.reasonCode, message: "Prism Symphony catalog: \(error)")
        }
        guard let core = opening(catalog: catalog) else {
            throw ExperienceFailure(code: "r03-g03.catalog", message: "Prism Symphony catalog has no level ps-001")
        }
        return core
    }

    /// Does nothing: Prism Symphony is turn-based and its state changes only by actions.
    public mutating func update(step: Int) {}

    /// The quality tiers of the game: 4, one per look of the Prism Symphony look table.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest.
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }

    /// Applies one action (see the file header): the declared-control check, the whole-number check, then the shared
    /// session (`PuzzleSession.apply`). Cost: O(prisms) except a solving commit and a level lookup.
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
        let move: PrismSymphonyAction? = Self.playAction(action.control, values, tick: action.step)
        return session.apply(control: action.control, values: values, move: move)
            ?? .rejected(.unknownControl(action.control))
    }

    /// Returns to the preparation: ps-001 fresh, fresh progress, no kept solutions, standard settings, a new ladder,
    /// not aided, not watching, no dropped count. The quality tier is kept.
    public mutating func reset() {
        guard var fresh = Self.opening(catalog: catalog) else { return }
        fresh.qualityTier = qualityTier
        self = fresh
    }

    /// `level-solved` while the play is solved, `level-failed` while it has failed, else nil.
    public var outcome: ExperienceOutcome? { session.outcome }

    /// Writes the digest fields (research D7): the domain, the level id, the play fingerprint, the aided flag, the
    /// progress digest and the kept solutions (`addKept`: count, then per solution its level, moves, action count and
    /// each action's JSON).
    public func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        session.writeDigest(domain: Self.digestDomain, into: &builder)
    }

    /// The canonical save bytes, ``PrismSymphonySave/encoded()`` (the play left when watching).
    public func snapshotPayload() throws -> Data {
        save.encoded()
    }

    /// Restores a schema 2 payload through ``PrismSymphonySave/decodeReconciling(_:catalog:)``; kept solutions that
    /// fail their checks are dropped and counted in ``dropped``. The undo history and the trace start empty, the
    /// ladder at level 0 with the saved aided flag kept by the core, and watching is off.
    ///
    /// - Throws: `PrismSaveRefusal` for a refused save, or the catalog's `PrismCurriculumError`.
    public static func restore(payload: Data, seed: UInt64) throws -> PrismSymphonyExperienceCore {
        let session: PuzzleSession<PrismSymphonyGame> = try PuzzleSession<PrismSymphonyGame>.restore(payload: payload)
        return PrismSymphonyExperienceCore(session: session)
    }

    // MARK: Actions

    /// The play action of a prism or play control at `tick`, or nil for another control.
    static func playAction(_ control: String, _ values: [Int], tick: Int) -> PrismSymphonyAction? {
        switch control {
        case "prism.turn": .turn(prism: values[0], by: values[1], tick: tick)
        case "prism.set": .set(prism: values[0], index: values[1], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }
}
