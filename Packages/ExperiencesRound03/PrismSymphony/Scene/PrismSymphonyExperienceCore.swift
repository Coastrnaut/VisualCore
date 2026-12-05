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
// Adoption — feature R03-G05-08 T-R03G0508-007 (agent C): the core conforms to VisualCore's `PuzzleExperienceCore`;
// the contract members (controls, migrations, prepare, update, apply, reset, outcome, digest, snapshot, restore) and
// the read-only views are its defaults, with the same control list and order, failure codes and texts, digest and
// save bytes. This core keeps its constants, its two prism controls, `playAction`, the two catalog texts and the
// quality tier.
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
/// catalog (see the file header for the actions, the digest and the snapshot). The contract members and the read-only
/// views (`levelID`, `play`, `progress`, `kept`, `settings`, `aided`, `ladder`, `watchState`, `shown`, `dropped`,
/// `save`, `playState`, `hintLevel`, `watchPosition`, `watchText`, `keptSolution(level:)`) are the shared defaults of
/// ``PuzzleExperienceCore``.
///
/// Cost: O(prisms) per action except a solving commit (one replay of at most 64 actions) and a level lookup
/// (O(levels)).
public struct PrismSymphonyExperienceCore: PuzzleExperienceCore {
    /// The game the shared session plays: ``PrismSymphonyGame``.
    public typealias Game = PrismSymphonyGame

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
    /// The game's name in the catalog failure texts: "Prism Symphony".
    public static let displayName: String = "Prism Symphony"
    /// The level every preparation and reset opens: "ps-001".
    public static let firstLevelID: String = "ps-001"

    /// The rule refusal codes of the game (`r03-g03.<code>`).
    typealias Rule = PuzzleRuleCode<PrismCodes>

    /// The shared session: level, play, progress, kept solutions, settings, aided flag, hint ladder, watching state,
    /// dropped count and trace.
    public var session: PuzzleSession<PrismSymphonyGame>
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    /// A core over `session` at quality tier 0. Cost: O(1).
    public init(session: PuzzleSession<PrismSymphonyGame>) {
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

    /// The bundled catalog (shared per process).
    var catalog: PrismCurriculum { session.catalog }
    /// The effective actions of the current play since its opening or restore (not saved).
    var trace: PrismTrace { session.trace }

    // MARK: Contract

    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    /// The two prism controls, before the shared tail (`PuzzleCoreParts.tailControls`, with `hint.next`); the
    /// default ``controls`` are these and the tail, in ``actionIDs`` order (research D6).
    public static let gameControls: [ExperienceControl] = [
        ExperienceControl(id: "prism.turn", ranges: [declared(prismRange), declared(turnRange)]),
        ExperienceControl(id: "prism.set", ranges: [declared(prismRange), declared(setRange)]),
    ]

    /// The quality tiers of the game: 4, one per look of the Prism Symphony look table.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest.
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }

    // MARK: Actions

    /// The play action of a prism or play control at `tick`, or nil for another control.
    public static func playAction(_ control: String, _ values: [Int], tick: Int) -> PrismSymphonyAction? {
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
