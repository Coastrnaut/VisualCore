// RippleClockworkReplay — feature R03-G02-02 T-R03G0202-005 (agent B) (FR-R03G0202-008, 009; SC-R03G0202-004 … 006;
// clarifications 3 and 5; contracts/ripple-clockwork-solver.md). The replay of a Ripple Clockwork play and the public
// check of a solver witness. `digest` plays a list of actions on a fresh `RippleClockworkPlay` and hashes, with SHA-256
// (`FingerprintChain`), the UTF-8 text of the initial state fingerprint and then the fingerprint after every action,
// accepted or refused, each as 64 lowercase hex characters followed by LF; a refused action changes nothing, so its
// line repeats the one before it, and the fingerprint excludes the last tick, so the ticks of accepted actions do not
// change the digest. `actions(for:in:)` turns a witness into play actions: move i at tick i, a dial move (control
// below the dial count) as `turn(dial: control, by: delta)` and a selector move as `shift(selector: control − dials,
// by: delta)`, followed by one commit at the next tick. `verify` plays those actions from the level's start settings:
// the witness holds exactly when the play accepts every action (a witness longer than the level's move budget is
// refused with budget exhausted), the commit leaves the status solved, the moves spent equal the witness's move count
// and the final settings equal the witness's target. Only the public play rules are used. Integers only; no clock, no
// random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests and witness checks for Ripple Clockwork, built only on ``RippleClockworkPlay``.
public enum RippleClockworkReplay {
    /// The SHA-256 lowercase hex (64 characters) over the lines: the initial state fingerprint, then the fingerprint
    /// after each action of `actions` in order (accepted or refused), each line 64 hex characters plus LF (UTF-8).
    /// Any action list is allowed (n ≥ 0 lines after the first). Deterministic: the same level and actions give the
    /// same digest on every platform. Cost O(n) play actions (a commit adds its judgement) plus O(n) hashing.
    public static func digest(_ level: RippleClockworkLevel, actions: [RippleClockworkAction]) -> String {
        var play: RippleClockworkPlay = RippleClockworkPlay(level: level)
        var chain: FingerprintChain = FingerprintChain()
        chain.append(play.state.fingerprint)
        for action in actions {
            _ = play.apply(action)
            chain.append(play.state.fingerprint)
        }
        return chain.digest
    }

    /// The witness moves as play actions: move i (witness order) at tick i, a move of a control below
    /// `level.dials.count` as `turn(dial: control, by: delta, tick: i)` and any other as
    /// `shift(selector: control − level.dials.count, by: delta, tick: i)`, then `commit(tick: moves)`; so moves + 1
    /// actions with increasing ticks (never stale). The moves are not checked here; the play refuses a bad one.
    /// Deterministic; cost O(moves).
    public static func actions(for witness: ClockWitness, in level: RippleClockworkLevel) -> [RippleClockworkAction] {
        var result: [RippleClockworkAction] = []
        result.reserveCapacity(witness.moves.count + 1)
        var tick: Int = 0
        for move in witness.moves {
            result.append(action(for: move, in: level, tick: tick))
            tick += 1
        }
        result.append(.commit(tick: tick))
        return result
    }

    /// Whether `witness` solves `level` under the public play rules, played from the level's start settings (a witness
    /// solved from another start is checked by the solver tests, not here): the actions of ``actions(for:in:)`` are
    /// played on a fresh play, and the result is true exactly when every action is accepted, the final status is
    /// solved, the moves spent equal `witness.moveCount` and the final settings equal `witness.target`. A witness with
    /// more moves than the level's budget is refused with budget exhausted, so it gives false. Deterministic; cost
    /// O(moves) plus one judgement.
    public static func verify(_ level: RippleClockworkLevel, witness: ClockWitness) -> Bool {
        var play: RippleClockworkPlay = RippleClockworkPlay(level: level)
        for action in actions(for: witness, in: level) {
            if case .failure = play.apply(action) { return false }
        }
        return play.state.status == .solved && play.state.movesSpent == witness.moveCount
            && play.state.settings == witness.target
    }

    /// One puzzle move as the play action at `tick`: a dial `turn` for a control below the dial count, else a
    /// selector `shift`. Exact; cost O(1).
    static func action(for move: ClockMove, in level: RippleClockworkLevel, tick: Int) -> RippleClockworkAction {
        let dials: Int = level.dials.count
        if move.control < dials { return .turn(dial: move.control, by: move.delta, tick: tick) }
        return .shift(selector: move.control - dials, by: move.delta, tick: tick)
    }
}
