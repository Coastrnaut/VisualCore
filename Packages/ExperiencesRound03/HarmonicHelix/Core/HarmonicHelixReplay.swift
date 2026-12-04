// HarmonicHelixReplay — feature R03-G01-02 T-R03G0102-006 (agent B) (FR-R03G0102-008, 009; SC-R03G0102-005;
// clarification 4; research D3; contracts/solver.md). The replay of a Harmonic Helix play and the public check of a
// solver witness. `digest` plays a list of actions on a fresh `HarmonicHelixPlay` and hashes, with SHA-256
// (`FingerprintChain`), the UTF-8 text of the initial state fingerprint and then the fingerprint after every action,
// accepted or refused, each as 64 lowercase hex characters followed by LF; a refused action changes nothing, so its
// line repeats the one before it. `actions(for:)` turns a witness into its turns at ticks 0, 1, 2, … followed by one
// commit, and `verify` plays those actions: the witness holds exactly when its move count equals its turn count, the
// play accepts every action (a witness longer than the level's move budget is refused with budget exhausted) and the
// commit leaves the status solved. Only the public play rules are used. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests and witness checks for Harmonic Helix, built only on ``HarmonicHelixPlay``.
public enum HarmonicHelixReplay {
    /// The SHA-256 lowercase hex (64 characters) over the lines: the initial state fingerprint, then the fingerprint
    /// after each action of `actions` in order (accepted or refused), each line 64 hex characters plus LF (UTF-8).
    /// Any action list is allowed (n ≥ 0 lines after the first). Deterministic: the same level and actions give the
    /// same digest on every platform. Cost O(n) play actions (a commit adds its judgement) plus O(n) hashing.
    public static func digest(_ level: HarmonicHelixLevel, actions: [HarmonicHelixAction]) -> String {
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: level)
        var chain: FingerprintChain = FingerprintChain()
        chain.append(play.state.fingerprint)
        for action in actions {
            _ = play.apply(action)
            chain.append(play.state.fingerprint)
        }
        return chain.digest
    }

    /// Whether `witness` solves `level` under the public play rules: false when `witness.moves` differs from the
    /// number of turns; otherwise the actions of ``actions(for:)`` are played on a fresh play, and the result is true
    /// exactly when every action is accepted and the final status is solved (a witness with more turns than the
    /// level's move budget is refused with budget exhausted, so it gives false). Deterministic; cost O(turns) plus one
    /// judgement.
    public static func verify(_ level: HarmonicHelixLevel, witness: HelixWitness) -> Bool {
        guard witness.moves == witness.turns.count else { return false }
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: level)
        for action in actions(for: witness) {
            if case .failure = play.apply(action) { return false }
        }
        return play.state.status == .solved
    }

    /// The witness as play actions: `turn(dial:by:tick:)` for turn i at tick i (i = 0 … turns − 1, witness order),
    /// then `commit(tick: turns)`; so turns + 1 actions with increasing ticks (never stale). Deterministic;
    /// cost O(turns).
    public static func actions(for witness: HelixWitness) -> [HarmonicHelixAction] {
        var result: [HarmonicHelixAction] = []
        result.reserveCapacity(witness.turns.count + 1)
        var tick: Int = 0
        for move in witness.turns {
            result.append(.turn(dial: move.dial, by: move.delta, tick: tick))
            tick += 1
        }
        result.append(.commit(tick: tick))
        return result
    }
}
