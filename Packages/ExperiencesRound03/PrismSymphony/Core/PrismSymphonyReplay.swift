// PrismSymphonyReplay — feature R03-G03-02 T-R03G0302-010 (agent C) (FR-R03G0302-007, 009, 010, 012;
// SC-R03G0302-004 … 007; clarifications 3, 8 and 9; research D5, D8, D9; contracts/prism-symphony-solver.md). The
// replay digest of a Prism Symphony play and the public checks of a solver witness and of a refutation certificate.
//
// `digest` plays a list of actions on a fresh `PrismSymphonyPlay` and hashes, through the shared `FingerprintChain`,
// the state fingerprint before the first action and after every action, accepted or refused (a refused action
// changes nothing, so its line repeats the one before it; the fingerprint excludes the last tick).
//
// A witness is checked twice (research D9): its turns, applied by `PrismSymphonyPuzzle.apply` from the level's start
// settings, must be single ±1 moves whose count equals the turn distance (the sum over the prisms of the shorter way
// round the allowed list from the start index to the target index) and must reach the target; and the target's sets
// (`setActions`: one `set` per prism whose target index differs from the start, prism order, then a commit), played
// on a fresh play, must all be accepted and leave the status `solved`. A target needing more sets than the level's
// budget is refused by the play (budget exhausted), so the check gives false.
//
// A certificate is checked from the level alone (research D5), sharing no code with the solver beyond the public
// rules: the variables are the adjustable prisms in level order (domain = allowed count); constraints are numbered
// junctions (level order), then listed neighbour pairs, then implied pairs; a constraint depends on the adjustable
// prisms on its voices' paths before its positions (junction j: path[0 ..< at[v]] of every voice v; pair (a, b):
// path[0 ..< a.k] of a's voice and path[0 ..< b.k] of b's voice). A dead end is accepted only when every dependency of
// its constraint is assigned by its prefix and the constraint fails under `PrismSymphonyField.judge` with the
// unassigned prisms at index 0 (they cannot change a decided constraint); a listed solution must be solved by the
// judge. The tiling is confirmed by the shared `RefutationChecker`. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Prism Symphony, built only on
/// ``PrismSymphonyPlay``, ``PrismSymphonyPuzzle`` and ``PrismSymphonyField``.
public enum PrismSymphonyReplay {
    /// The SHA-256 lowercase hex (64 characters, ``FingerprintChain``) of the state fingerprint of a fresh play of
    /// `level`, then the fingerprint after each action of `actions` in order (accepted or refused), each fingerprint
    /// followed by LF. Any action list is allowed. Deterministic: the same level and actions give the same digest in
    /// every process and on every platform. Cost O(n) play actions (a commit adds its judgement) plus O(n) hashing.
    public static func digest(_ level: PrismSymphonyLevel, actions: [PrismSymphonyAction]) -> String {
        var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
        var chain: FingerprintChain = FingerprintChain()
        chain.append(play.state.fingerprint)
        for action in actions {
            _ = play.apply(action)
            chain.append(play.state.fingerprint)
        }
        return chain.digest
    }

    /// The witness turns as play actions: turn i (witness order) as `turn(prism:by:tick: i)`, then `commit` at the
    /// next tick; so turns + 1 actions with increasing ticks. The turns are not checked here; the play refuses a bad
    /// one (and a witness of more turns than the budget). Deterministic; cost O(turns).
    public static func turnActions(for witness: PrismWitness) -> [PrismSymphonyAction] {
        var result: [PrismSymphonyAction] = []
        result.reserveCapacity(witness.turns.count + 1)
        var tick: Int = 0
        for move in witness.turns {
            result.append(.turn(prism: move.prism, by: move.delta, tick: tick))
            tick += 1
        }
        result.append(.commit(tick: tick))
        return result
    }

    /// The witness target as play actions: for each prism in level order whose target index differs from the level's
    /// start index, `set(prism:index:tick:)` at ticks 0, 1, …, then `commit` at the next tick. Prisms past the end of
    /// the target's indices are skipped (``verify(_:witness:)`` refuses such a target first). Deterministic; cost
    /// O(prisms).
    public static func setActions(_ level: PrismSymphonyLevel, witness: PrismWitness) -> [PrismSymphonyAction] {
        let start: [Int] = level.startSettings.indices
        let target: [Int] = witness.target.indices
        var result: [PrismSymphonyAction] = []
        var tick: Int = 0
        for prism in 0..<level.prisms.count where prism < target.count && target[prism] != start[prism] {
            result.append(.set(prism: prism, index: target[prism], tick: tick))
            tick += 1
        }
        result.append(.commit(tick: tick))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start settings: true exactly when
    /// the target holds one in-range index per prism; the turns are ±1 moves whose count equals the turn distance from
    /// the start to the target (per prism the shorter way round its allowed list) and equals `turnCount`; the turns
    /// applied by ``PrismSymphonyPuzzle/apply(_:to:)`` from the start reach the target; and the actions of
    /// ``setActions(_:witness:)``, played on a fresh ``PrismSymphonyPlay``, are all accepted and leave the status
    /// solved at the target. A target needing more sets than the budget, or a level marked impossible, gives false.
    /// Deterministic; cost O(prisms + turns · prisms) plus one judgement.
    public static func verify(_ level: PrismSymphonyLevel, witness: PrismWitness) -> Bool {
        let start: [Int] = level.startSettings.indices
        let target: [Int] = witness.target.indices
        guard target.count == level.prisms.count else { return false }
        var distance: Int = 0
        for prism in 0..<level.prisms.count {
            let count: Int = level.prisms[prism].allowed.count
            guard target[prism] >= 0 && target[prism] < count else { return false }
            let forward: Int = ((target[prism] - start[prism]) % count + count) % count
            distance += min(forward, count - forward)
        }
        guard witness.turns.count == distance && witness.turnCount == witness.turns.count else { return false }
        let puzzle: PrismSymphonyPuzzle = PrismSymphonyPuzzle(level: level)
        var state: PrismSettings = level.startSettings
        for move in witness.turns {
            guard move.delta == 1 || move.delta == -1, let next = puzzle.apply(move, to: state) else { return false }
            state = next
        }
        guard state == witness.target else { return false }
        var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
        for action in setActions(level, witness: witness) {
            if case .failure = play.apply(action) { return false }
        }
        return play.state.status == .solved && play.state.settings == witness.target
    }

    /// Re-verifies a refutation certificate of `level` from the level alone (research D5) and returns the proven
    /// number of solving settings (0 for an unsolvable level, 1 for a unique one). The domain sizes must be the
    /// allowed counts of the adjustable prisms in level order; every dead end must name a constraint (junctions,
    /// then listed pairs, then implied pairs) whose adjustable dependencies its prefix assigns and which fails under
    /// ``PrismSymphonyField/judge(_:_:)`` with the unassigned prisms at index 0; every listed solution must solve; and
    /// the entries must tile the setting space (``RefutationChecker``).
    ///
    /// Cost: O(entries · judgement) plus the tiling check. Deterministic.
    /// - Throws: ``RefutationError/size(_:)`` for domain sizes that do not match the level, else the checker's
    ///   refusal (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: PrismSymphonyLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let adjustable: [Int] = level.adjustablePrisms
        var sizes: [Int] = []
        for prism in adjustable { sizes.append(level.prisms[prism].allowed.count) }
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let depends: [[Int]] = dependencies(level)
        let pairs: [NeighbourPair] = level.neighbours + level.impliedPairs
        let junctionCount: Int = level.junctions.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard constraint >= 0 && constraint < depends.count else { return false }
            guard let assigned = settings(level, adjustable: adjustable, sizes: sizes, values: prefix) else {
                return false
            }
            for variable in depends[constraint] where variable >= prefix.count { return false }
            let judgement: PrismJudgement = PrismSymphonyField.judge(level, assigned)
            if constraint < junctionCount { return judgement.junctionRoots[constraint].isEmpty }
            let pair: NeighbourPair = pairs[constraint - junctionCount]
            return judgement.hues[pair.a.voice][pair.a.k] == judgement.hues[pair.b.voice][pair.b.k]
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == adjustable.count,
                  let assigned = settings(level, adjustable: adjustable, sizes: sizes, values: setting) else {
                return false
            }
            return PrismSymphonyField.judge(level, assigned).isSolved
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness: the turns as the solution, the turn count as the shortest length and the work
    /// as the explored count. Exact; cost O(turns).
    public static func pipelineParts(_ witness: PrismWitness) -> (solution: [PrismMove], shortest: Int, explored: Int) {
        (witness.turns, witness.turnCount, witness.work)
    }

    // MARK: - Independent dependency computation (research D5)

    /// Per constraint (junctions in level order, then listed pairs, then implied pairs), the sorted variable numbers
    /// (positions in `level.adjustablePrisms`) of the adjustable prisms its hues depend on: for a junction, the prisms
    /// of every voice's path before its position; for a pair, those of both positions. Fixed prisms are left out, so a
    /// constraint on fixed prisms only has no dependency. Deterministic; cost O(constraints · path).
    static func dependencies(_ level: PrismSymphonyLevel) -> [[Int]] {
        var variable: [Int] = Array(repeating: -1, count: level.prisms.count)
        let adjustable: [Int] = level.adjustablePrisms
        for position in 0..<adjustable.count { variable[adjustable[position]] = position }
        var result: [[Int]] = []
        for junction in level.junctions {
            var positions: [VoicePosition] = []
            for voice in 0..<PrismSymphonyLevel.voiceCount {
                positions.append(VoicePosition(voice: voice, k: junction.at[voice]))
            }
            result.append(variables(level, positions: positions, variable: variable))
        }
        for pair in level.neighbours + level.impliedPairs {
            result.append(variables(level, positions: [pair.a, pair.b], variable: variable))
        }
        return result
    }

    /// The sorted, distinct variable numbers of the adjustable prisms on each position's voice path before it.
    private static func variables(_ level: PrismSymphonyLevel, positions: [VoicePosition],
                                  variable: [Int]) -> [Int] {
        var found: Set<Int> = []
        for position in positions {
            let path: [Int] = level.voices[position.voice].path
            for step in 0..<min(position.k, path.count) where variable[path[step]] >= 0 {
                found.insert(variable[path[step]])
            }
        }
        return found.sorted()
    }

    /// The full settings with the first `values.count` adjustable prisms at `values` and every other prism at index 0;
    /// nil when `values` is longer than the variables or holds an index outside its domain.
    private static func settings(_ level: PrismSymphonyLevel, adjustable: [Int], sizes: [Int],
                                 values: [Int]) -> PrismSettings? {
        guard values.count <= adjustable.count else { return nil }
        var indices: [Int] = Array(repeating: 0, count: level.prisms.count)
        for position in 0..<values.count {
            guard values[position] >= 0 && values[position] < sizes[position] else { return nil }
            indices[adjustable[position]] = values[position]
        }
        return PrismSettings(indices: indices)
    }
}
