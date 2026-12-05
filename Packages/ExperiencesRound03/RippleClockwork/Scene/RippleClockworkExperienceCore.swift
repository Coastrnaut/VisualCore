// RippleClockworkExperienceCore — feature R03-G02-08 T-R03G0208-016 (agent G) (FR-R03G0208-001 … 008, 012;
// SC-R03G0208-001 … 004, 007; clarifications 1 … 4, 9; research D7, D8; data-model.md
// §RippleClockworkExperienceCore; contract specs/r03-g02-08-persistence-privacy-and-offline-pai/contracts/
// persistence.md). The adapter of the Ripple Clockwork kernel to the shared experience contract: the open level, its
// play, the trace of the play's effective actions (not saved), the hint ladder (its level not saved), the play's
// aided flag, the progress, the kept solutions, the guide settings, the watching mode and the count of kept solutions
// dropped at the last restore. It never draws and reads no clock; the game is turn-based, so `update(step:)` does
// nothing. The Ripple twin of Harmonic Helix's experience core.
// Adoption — feature R03-G03-08 T-R03G0308-008 (agent D): the watching mode is the shared `PuzzleWatching`, the kept
// digest tail `DigestBuilder.addKept` and the keep-and-merge `KeptSolutions.merge`, with the same digest and kept list.
// Adoption — feature R03-G04-08 T-R03G0408-006 (agent C): the whole-number check, the rule refusal, the outcome codes,
// the controls after the dial and selector controls and the two guide settings are the shared `PuzzleCoreParts`, with
// the same codes, control list and order, and the same settings.
// Adoption — feature R03-G04-08 T-R03G0408-031 (agent N): the state and the rules after the whole-number check are
// the shared `PuzzleSession` over ``ClockGame`` (`session`); the core forwards its views, with the same codes, refusal
// order, control list and order, digest and snapshot bytes.
// Adoption — feature R03-G05-08 T-R03G0508-007 (agent C): the core conforms to VisualCore's `PuzzleExperienceCore`;
// the contract members (controls, migrations, prepare, update, apply, reset, outcome, digest, snapshot, restore) and
// the read-only views are its defaults, with the same control list and order, failure codes and texts, digest and
// save bytes. This core keeps its constants, its three dial and selector controls, `playAction`, the two catalog
// texts and the quality tier.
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
/// The shared ``PuzzleWatching`` over Ripple Clockwork's action and play: `watch` (the kept solution and the number of
/// its actions applied) and `play` (the copy of the level the solution is applied to), with `level`, `index` and
/// `count` as before.
///
/// Cost: O(1) to read. Deterministic.
public typealias ClockWatching = PuzzleWatching<RippleClockworkAction, RippleClockworkPlay>

/// Ripple Clockwork's experience core: play, hints, progress, kept solutions, watching and settings over the bundled
/// catalog (see the file header for the actions, the digest and the snapshot). The contract members and the read-only
/// views (`levelID`, `play`, `progress`, `kept`, `settings`, `aided`, `ladder`, `watchState`, `shown`, `dropped`,
/// `save`, `playState`, `hintLevel`, `watchPosition`, `watchText`, `keptSolution(level:)`) are the shared defaults of
/// ``PuzzleExperienceCore``.
///
/// Cost: O(1) per action except a solving commit (one replay of at most 64 actions) and a level lookup (O(levels)).
public struct RippleClockworkExperienceCore: PuzzleExperienceCore {
    /// The game the shared session plays: ``ClockGame``.
    public typealias Game = ClockGame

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
    /// The largest magnitude of a whole action value: 2³¹ (the shared ``PuzzleCoreParts/wholeLimit``).
    public static let wholeLimit: Double = PuzzleCoreParts.wholeLimit
    /// The outcome code of a solved play: "level-solved" (the shared ``PuzzleCoreParts/solvedCode``).
    public static let solvedCode: String = PuzzleCoreParts.solvedCode
    /// The outcome code of a failed play: "level-failed" (the shared ``PuzzleCoreParts/failedCode``).
    public static let failedCode: String = PuzzleCoreParts.failedCode
    /// The control ids, in declaration order.
    public static let actionIDs: [String] = ["dial.turn", "dial.set", "selector.shift", "play.undo", "play.redo",
                                             "play.restart", "play.commit", "level.open", "hint.next", "watch.start",
                                             "watch.step", "watch.stop", "settings.tutorial", "settings.clues"]
    /// The game's name in the catalog failure texts: "Ripple Clockwork".
    public static let displayName: String = "Ripple Clockwork"
    /// The level every preparation and reset opens: "rc-001".
    public static let firstLevelID: String = "rc-001"

    /// The rule refusal codes of the game (`r03-g02.<code>`).
    typealias Rule = PuzzleRuleCode<ClockCodes>

    /// The shared state and rules: open level, play, progress, kept solutions, settings, aided flag, hint ladder,
    /// watching, dropped count and trace.
    public var session: PuzzleSession<ClockGame>
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    /// A core over `session` at quality tier 0. Cost: O(1).
    public init(session: PuzzleSession<ClockGame>) {
        self.session = session
    }

    /// The opening of every preparation and reset: rc-001 fresh, fresh progress, standard settings, not aided; nil
    /// only when the catalog has no rc-001 (a damaged catalog, refused by its own decode first).
    static func opening(catalog: ClockCurriculum) -> RippleClockworkExperienceCore? {
        guard let session = PuzzleSession<ClockGame>.opening(catalog: catalog) else { return nil }
        return RippleClockworkExperienceCore(session: session)
    }

    /// The bundled catalog (shared per process).
    var catalog: ClockCurriculum { session.catalog }
    /// The effective actions of the current play since its opening or restore (not saved).
    var trace: ClockTrace { session.trace }

    // MARK: Contract

    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    /// The dial and selector controls (`selector.shift` third), before the shared tail
    /// (`PuzzleCoreParts.tailControls`, with `hint.next`); the default ``controls`` are these and the tail, the 14
    /// controls of research D7 in ``actionIDs`` order.
    public static let gameControls: [ExperienceControl] = [
        ExperienceControl(id: "dial.turn", ranges: [declared(dialRange), declared(turnRange)]),
        ExperienceControl(id: "dial.set", ranges: [declared(dialRange), declared(setRange)]),
        ExperienceControl(id: "selector.shift", ranges: [declared(selectorRange), declared(shiftRange)]),
    ]

    /// The quality tiers of the game: 4, one per look of the Ripple Clockwork look table.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest.
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }

    // MARK: Actions

    /// The play action of a dial, selector or play control at `tick`, or nil for another control.
    public static func playAction(_ control: String, _ values: [Int], tick: Int) -> RippleClockworkAction? {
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
}
