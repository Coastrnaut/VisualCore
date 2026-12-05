// ArchivedScenarioBuilder+Puzzle — feature R03-G05-10 T-R03G0510-004 (agent C) (FR-R03G0510-012; research R2 P5;
// contract specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). The members of an
// `ArchivedScenarioGame` that Harmonic Helix (HH), Ripple Clockwork (RC), Prism Symphony (PS) and Harmonic Archipelago
// (HA) still wrote word for word after R03-G04-10's L2, lifted with identical values and the same entries in the same
// order, so every committed `scenario-manifest.json` regenerates byte-identical:
//
//   builder constants   manifestSeed 0, manifestRound 3, playthroughLevels [1, 2, 3], idleSteps 30,
//                       reentryCycles 5, and the games' `inputGap` 10 (not a requirement; their scripts read it)
//                       — all four games;
//   puzzle defaults     (Core: PuzzleExperienceCore) solvedCode "level-solved", keptActionCount from the core's kept
//                       solution (its commit included) and the Accessibility prelude `settings.clues [1]`, `hint.next`
//                       — RC, PS, HA (HH's core is no puzzle core and its prelude has no hint);
//   move forwarders     ``ArchivedScenarioMoving``: the six moves `win`, `playInput`, `playRejections`, `fail`,
//                       `sweep` and `setToTarget` forwarded to a game's ``ArchivedScenarioMoves`` table — all four
//                       games (each forwarded to its own script extension, which a generic default cannot name);
//   shared refusals     ``ScenarioScript/refuseShared(_:)``: the rejection rows on the shared control tail, in the
//                       blocks the games wrote them (see ``SharedRefusalRows`` for which game writes which block).
//
// A game that declares a member itself keeps its own. Compiles only under DEBUG or VISUALCORE_AUTOMATION, as the
// manifest types do.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation

// MARK: - Builder constants (every round-three game)

extension ArchivedScenarioGame {
    /// The seed of every scenario: 0 (every round-three game so far; each seed opens level 1 fresh).
    ///
    /// Cost: O(1).
    public static var manifestSeed: UInt64 { 0 }

    /// The round of the game in the manifest: 3.
    ///
    /// Cost: O(1).
    public static var manifestRound: Int { 3 }

    /// The levels `full-playthrough` wins in order: 1, 2 and 3.
    ///
    /// Cost: O(1).
    public static var playthroughLevels: [Int] { [1, 2, 3] }

    /// The idle steps of an analog that proves the digest does not move without an action: 30.
    ///
    /// Cost: O(1).
    public static var idleSteps: Int { 30 }

    /// The teardown and reentry cycles of `teardown-reentry`: 5.
    ///
    /// Cost: O(1).
    public static var reentryCycles: Int { 5 }

    /// The steps between the input actions of input-response, save-restore and reset: 10. Not a protocol
    /// requirement: the games' own `playInput` reads it as `<Game>Scenarios.inputGap`.
    ///
    /// Cost: O(1).
    public static var inputGap: Int { 10 }
}

// MARK: - Puzzle-core defaults (Ripple Clockwork, Prism Symphony, Harmonic Archipelago)

extension ArchivedScenarioGame where Core: PuzzleExperienceCore {
    /// The outcome code of a solved play: ``PuzzleCoreParts/solvedCode`` ("level-solved").
    ///
    /// Cost: O(1).
    public static var solvedCode: String { PuzzleCoreParts.solvedCode }

    /// The action count of the kept solution of the level whose catalog id is `id` on `core`, its commit included
    /// (`core.keptSolution(level:)?.actions.count`); nil when none is kept. The default `watch` steps through it.
    ///
    /// Cost: O(kept solutions).
    public static func keptActionCount(_ core: Core, level id: String) -> Int? {
        core.keptSolution(level: id)?.actions.count
    }

    /// The entries before the Accessibility win, each accepted after one step: `settings.clues [1]` and `hint.next`
    /// (neither is digested; one hint does not make the play aided).
    ///
    /// Cost: O(1).
    public static func accessibilityPrelude(_ script: ScenarioScript<Core>) -> [Command] {
        [("settings.clues", [1]), ("hint.next", [])]
    }
}

// MARK: - Move forwarders

/// The six moves of an ``ArchivedScenarioGame`` that every round-three game writes as an extension of its own
/// ``ScenarioScript`` (constrained to its core, so no generic default can call it): a table of closures that call
/// them, kept once per game in ``ArchivedScenarioMoving/moves``.
///
/// Each closure must do exactly what the game's protocol member did (call the script's own move with the same
/// arguments), so the manifest stays byte-identical. Cost: as the moves. Deterministic.
public struct ArchivedScenarioMoves<Core: ExperienceCore>: Sendable {
    /// Wins the open level `number` (script, number, first steps, gap).
    public let win: @Sendable (inout ScenarioScript<Core>, Int, Int, Int) -> Void
    /// The input entries on the opening.
    public let playInput: @Sendable (inout ScenarioScript<Core>) -> Void
    /// The rejection entries on the opening.
    public let playRejections: @Sendable (inout ScenarioScript<Core>) -> Void
    /// Plays the open level to a failed commit.
    public let fail: @Sendable (inout ScenarioScript<Core>) -> Void
    /// The longest legal sweep of the open level (script, first steps).
    public let sweep: @Sendable (inout ScenarioScript<Core>, Int) -> Void
    /// Sets the open level `number` to its target and commits (script, number).
    public let setToTarget: @Sendable (inout ScenarioScript<Core>, Int) -> Void

    /// A table of the six moves.
    ///
    /// Cost: O(1).
    public init(win: @escaping @Sendable (inout ScenarioScript<Core>, Int, Int, Int) -> Void,
                playInput: @escaping @Sendable (inout ScenarioScript<Core>) -> Void,
                playRejections: @escaping @Sendable (inout ScenarioScript<Core>) -> Void,
                fail: @escaping @Sendable (inout ScenarioScript<Core>) -> Void,
                sweep: @escaping @Sendable (inout ScenarioScript<Core>, Int) -> Void,
                setToTarget: @escaping @Sendable (inout ScenarioScript<Core>, Int) -> Void) {
        self.win = win
        self.playInput = playInput
        self.playRejections = playRejections
        self.fail = fail
        self.sweep = sweep
        self.setToTarget = setToTarget
    }
}

/// An ``ArchivedScenarioGame`` whose six moves are forwarded to a table (``moves``) instead of six static members.
///
/// Cost: as the moves. Deterministic.
public protocol ArchivedScenarioMoving: ArchivedScenarioGame {
    /// The game's six moves (each calls the game's own script move).
    static var moves: ArchivedScenarioMoves<Core> { get }
}

extension ArchivedScenarioMoving {
    /// Wins the open level `number` by ``moves``' `win` (first move after `firstSteps` steps, the others `gap`
    /// apart).
    ///
    /// Cost: as the game's win.
    public static func win(_ script: inout ScenarioScript<Core>, _ number: Int, firstSteps: Int, gap: Int) {
        moves.win(&script, number, firstSteps, gap)
    }

    /// The input entries on the opening, by ``moves``' `playInput`.
    ///
    /// Cost: as the game's input entries.
    public static func playInput(_ script: inout ScenarioScript<Core>) {
        moves.playInput(&script)
    }

    /// The rejection entries on the opening, by ``moves``' `playRejections`.
    ///
    /// Cost: as the game's rejection entries.
    public static func playRejections(_ script: inout ScenarioScript<Core>) {
        moves.playRejections(&script)
    }

    /// Plays the open level to a failed commit, by ``moves``' `fail`.
    ///
    /// Cost: as the game's failure.
    public static func fail(_ script: inout ScenarioScript<Core>) {
        moves.fail(&script)
    }

    /// The longest legal sweep of the open level, by ``moves``' `sweep`.
    ///
    /// Cost: as the game's sweep.
    public static func sweep(_ script: inout ScenarioScript<Core>, firstSteps: Int) {
        moves.sweep(&script, firstSteps)
    }

    /// Sets the open level `number` to its target and commits, by ``moves``' `setToTarget`.
    ///
    /// Cost: as the game's sets.
    public static func setToTarget(_ script: inout ScenarioScript<Core>, _ number: Int) {
        moves.setToTarget(&script, number)
    }
}

// MARK: - Shared refusal rows

/// A block of rejection rows on the shared control tail (`level.open`, `watch.*`, `settings.*`, `play.*`,
/// `hint.next`) that the round-three games write identically and at the same place in their `playRejections`.
/// Each block is adopted only where its rows are the game's rows in the same order (manifests stay byte-identical).
///
/// Cost: O(1). Deterministic.
public enum SharedRefusalRows: Sendable, Equatable {
    /// Values outside the declared ranges: `level.open [0]`, `[101]`, `watch.start [0]`, `[101]`,
    /// `settings.tutorial [2]`, (`[-1]` when `negativeSettings`), `settings.clues [3]`, (`[-1]` when
    /// `negativeSettings`). PS and HA: with; HH and RC: without.
    case tailRanges(negativeSettings: Bool)
    /// Fractional values inside the ranges: `level.open [1.5]`, `watch.start [1.5]`, `settings.tutorial [0.5]`,
    /// `settings.clues [1.5]`. All four games.
    case tailFractions
    /// Nothing to undo or redo: `play.undo`, `play.redo`. All four games.
    case emptyHistory
    /// The adapter's refusals: `level.open [2]`, (`level.open [100]` when `lastLevel`), `watch.start [1]`,
    /// `watch.step`, `watch.stop`. PS and HA: with; HH and RC: without.
    case adapter(lastLevel: Bool)
    /// Wrong value counts of the tail: `play.undo [1]`, `play.redo [1]`, `play.restart [1]`, `play.commit [1]`,
    /// `level.open`, `level.open [1, 1]`, (`hint.next [1]` when `hint`), `watch.start`, `watch.step [1]`,
    /// `watch.stop [1]`, `settings.tutorial`, `settings.clues`, `settings.clues [1, 1]`. RC, PS and HA: with;
    /// HH: without.
    case tailValueCounts(hint: Bool)

    /// The rows of the block, in order: control and values.
    ///
    /// Cost: O(rows), at most 13. Deterministic.
    public var rows: [ScriptedAction] {
        switch self {
        case .tailRanges(let negativeSettings):
            var rows: [ScriptedAction] = [
                ScriptedAction("level.open", [0]), ScriptedAction("level.open", [101]),
                ScriptedAction("watch.start", [0]), ScriptedAction("watch.start", [101]),
                ScriptedAction("settings.tutorial", [2]),
            ]
            if negativeSettings { rows.append(ScriptedAction("settings.tutorial", [-1])) }
            rows.append(ScriptedAction("settings.clues", [3]))
            if negativeSettings { rows.append(ScriptedAction("settings.clues", [-1])) }
            return rows
        case .tailFractions:
            return [ScriptedAction("level.open", [1.5]), ScriptedAction("watch.start", [1.5]),
                    ScriptedAction("settings.tutorial", [0.5]), ScriptedAction("settings.clues", [1.5])]
        case .emptyHistory:
            return [ScriptedAction("play.undo"), ScriptedAction("play.redo")]
        case .adapter(let lastLevel):
            var rows: [ScriptedAction] = [ScriptedAction("level.open", [2])]
            if lastLevel { rows.append(ScriptedAction("level.open", [100])) }
            rows += [ScriptedAction("watch.start", [1]), ScriptedAction("watch.step"), ScriptedAction("watch.stop")]
            return rows
        case .tailValueCounts(let hint):
            var rows: [ScriptedAction] = [
                ScriptedAction("play.undo", [1]), ScriptedAction("play.redo", [1]),
                ScriptedAction("play.restart", [1]), ScriptedAction("play.commit", [1]),
                ScriptedAction("level.open"), ScriptedAction("level.open", [1, 1]),
            ]
            if hint { rows.append(ScriptedAction("hint.next", [1])) }
            rows += [ScriptedAction("watch.start"), ScriptedAction("watch.step", [1]),
                     ScriptedAction("watch.stop", [1]), ScriptedAction("settings.tutorial"),
                     ScriptedAction("settings.clues"),
                     ScriptedAction("settings.clues", [1, 1])]
            return rows
        }
    }
}

extension ScenarioScript {
    /// The rejection rows of `block` (``SharedRefusalRows/rows``), each sent by ``refuse(_:_:)`` (0 steps, must be
    /// refused) in order.
    ///
    /// Cost: as one ``refuse(_:_:)`` per row, at most 13.
    public mutating func refuseShared(_ block: SharedRefusalRows) {
        for row in block.rows {
            refuse(row.control, row.values)
        }
    }
}
#endif
