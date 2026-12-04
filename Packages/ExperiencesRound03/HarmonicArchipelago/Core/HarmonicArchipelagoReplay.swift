// HarmonicArchipelagoReplay — feature R03-G04-02 T-R03G0402-011 (agent D), tested by T-R03G0402-010 and 012
// (FR-R03G0402-004, 009, 010; SC-R03G0402-001, 004 … 007; specify clarifications 1, 2, 4, 5 and the second pass;
// research D5, D6, D8; contracts/harmonic-archipelago-solver.md). The replay digest of a Harmonic Archipelago play and
// the public checks of a solver witness and of a refutation certificate.
//
// `digest` plays a list of actions on a fresh `HarmonicArchipelagoPlay` and hashes, through the shared
// `FingerprintChain`, the state fingerprint before the first action and after every action, accepted or refused (a
// refused action changes nothing, so its line repeats the one before it; the fingerprint excludes the last tick).
//
// A witness is checked twice (research D6), always from the level's start settings: its tunes, applied by
// `HarmonicArchipelagoPuzzle.apply` (no budget), must be single ±1 moves whose count equals the tune distance (the sum
// over the controls of the shorter way round the control's ring from the start value to the target value,
// `RingTurns.distance`) and must reach the target; and the target's sets (`setActions`: one `setMode` or `setPhase`
// per changed control, variable order, then a commit), played on a fresh play, must all be accepted and leave the
// status `solved`. A target needing more sets than the level's budget is refused by the play (budget exhausted), and
// a level marked `certifiedImpossible` fails its commit, so the check gives false for both.
//
// A certificate is checked from the level alone (research D5), sharing no code with the solver beyond the public
// rules. The variables are the controls in island order: for each island its mode control (more than one mode;
// domain the mode count) and then its phase control (more than one step; domain the step count). The constraints are
// numbered bridges (level order), then, when the clearance is above 0, the bridge pairs i < j in pair order. A bridge
// depends on the controls of its `from` and `to` islands, a pair on those of both bridges' islands; a constraint's
// decision depth is 1 + its largest variable number, or 0 when it depends on none. A dead end is accepted only when
// its prefix reaches the constraint's decision depth and the constraint fails (`HarmonicArchipelagoField.bridgeHolds`
// or `clearanceHolds` false) at the settings made of the prefix's values on their controls and the start values on
// the rest; a listed solution must be solved by `HarmonicArchipelagoField.judge`. The tiling is confirmed by the
// shared `RefutationChecker`. Integers only; no clock, no random source.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Replay digests, witness actions and the public witness and certificate checks of Harmonic Archipelago, built only
/// on ``HarmonicArchipelagoPlay``, ``HarmonicArchipelagoPuzzle`` and ``HarmonicArchipelagoField``.
public enum HarmonicArchipelagoReplay {
    /// One search variable of the independent certificate check: an island's mode control (`phase` false) or phase
    /// control (`phase` true), with its domain size (the mode count or the step count, at least 2).
    struct Control: Sendable, Equatable {
        /// The island index.
        let island: Int
        /// Whether this is the phase control (true) or the mode control (false).
        let phase: Bool
        /// The domain size, at least 2.
        let size: Int
    }

    /// The SHA-256 lowercase hex (64 characters, ``FingerprintChain``) of the state fingerprint of a fresh play of
    /// `level`, then the fingerprint after each action of `actions` in order (accepted or refused), each fingerprint
    /// followed by LF. Any action list is allowed. Deterministic: the same level and actions give the same digest in
    /// every process and on every platform. Cost O(n) play actions (a commit adds its judgement) plus O(n) hashing.
    public static func digest(_ level: HarmonicArchipelagoLevel, actions: [HarmonicArchipelagoAction]) -> String {
        var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
        var chain: FingerprintChain = FingerprintChain()
        chain.append(play.state.fingerprint)
        for action in actions {
            _ = play.apply(action)
            chain.append(play.state.fingerprint)
        }
        return chain.digest
    }

    /// The witness tunes as play actions: tune i (witness order, 0-based) as `tunePhase(island:by:tick: i + 1)` for a
    /// phase move or `tuneMode(island:by:tick: i + 1)` for a mode move, then `commit` at the next tick; so tunes + 1
    /// actions at ticks 1, 2, …. The tunes are not checked here; the play refuses a bad one (and every tune past the
    /// budget). Deterministic; cost O(tunes).
    public static func tuneActions(for witness: ArchipelagoWitness) -> [HarmonicArchipelagoAction] {
        var result: [HarmonicArchipelagoAction] = []
        result.reserveCapacity(witness.tunes.count + 1)
        var tick: Int = 1
        for move in witness.tunes {
            if move.phase {
                result.append(.tunePhase(island: move.island, by: move.by, tick: tick))
            } else {
                result.append(.tuneMode(island: move.island, by: move.by, tick: tick))
            }
            tick += 1
        }
        result.append(.commit(tick: tick))
        return result
    }

    /// The witness target as play actions: for each control in variable order (islands in level order; per island
    /// the mode control, when it has more than one mode, before the phase control, when it has more than one step)
    /// whose target value differs from the start value of ``HarmonicArchipelagoPlay/start(of:)``, a `setMode` or
    /// `setPhase` at ticks 1, 2, …, then `commit` at the next tick. Islands past the end of the target's lists are
    /// skipped (``verify(_:witness:)`` refuses such a target first). Deterministic; cost O(islands).
    public static func setActions(_ level: HarmonicArchipelagoLevel,
                                  witness: ArchipelagoWitness) -> [HarmonicArchipelagoAction] {
        let start: ArchipelagoSettings = HarmonicArchipelagoPlay.start(of: level)
        let target: ArchipelagoSettings = witness.target
        var result: [HarmonicArchipelagoAction] = []
        var tick: Int = 1
        for (index, island) in level.islands.enumerated() {
            if island.modes.count > 1 && index < target.modes.count && target.modes[index] != start.modes[index] {
                result.append(.setMode(island: index, index: target.modes[index], tick: tick))
                tick += 1
            }
            if island.steps > 1 && index < target.steps.count && target.steps[index] != start.steps[index] {
                result.append(.setPhase(island: index, step: target.steps[index], tick: tick))
                tick += 1
            }
        }
        result.append(.commit(tick: tick))
        return result
    }

    /// Whether `witness` solves `level` under the public rules, from the level's start settings: true exactly when
    /// the target holds one in-range mode index and phase step per island; the tunes are ±1 moves whose count equals
    /// the tune distance from the start to the target (per control `RingTurns.distance` round its domain) and equals
    /// `tuneCount`; the tunes applied by ``HarmonicArchipelagoPuzzle/apply(_:to:)`` from the start reach the target
    /// (a refused move gives false); and the actions of ``setActions(_:witness:)``, played on a fresh
    /// ``HarmonicArchipelagoPlay``, are all accepted and leave the status solved at the target. A target needing more
    /// sets than the budget, or a level marked impossible, gives false. Deterministic; cost O(islands + tunes ·
    /// islands) plus one judgement.
    public static func verify(_ level: HarmonicArchipelagoLevel, witness: ArchipelagoWitness) -> Bool {
        let start: ArchipelagoSettings = HarmonicArchipelagoPlay.start(of: level)
        let target: ArchipelagoSettings = witness.target
        let count: Int = level.islands.count
        guard target.modes.count == count && target.steps.count == count else { return false }
        var distance: Int = 0
        for (index, island) in level.islands.enumerated() {
            let modeCount: Int = island.modes.count
            guard target.modes[index] >= 0 && target.modes[index] < modeCount else { return false }
            guard target.steps[index] >= 0 && target.steps[index] < island.steps else { return false }
            distance += RingTurns.distance(from: start.modes[index], to: target.modes[index], count: modeCount)
            distance += RingTurns.distance(from: start.steps[index], to: target.steps[index], count: island.steps)
        }
        guard witness.tunes.count == distance && witness.tuneCount == witness.tunes.count else { return false }
        let puzzle: HarmonicArchipelagoPuzzle = HarmonicArchipelagoPuzzle(level: level)
        var state: ArchipelagoSettings = start
        for move in witness.tunes {
            guard move.by == 1 || move.by == -1, let next = puzzle.apply(move, to: state) else { return false }
            state = next
        }
        guard state == target else { return false }
        var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
        for action in setActions(level, witness: witness) {
            if case .failure = play.apply(action) { return false }
        }
        return play.state.status == .solved && play.state.settings == target
    }

    /// Re-verifies a refutation certificate of `level` from the level alone (research D5) and returns the proven
    /// number of solving settings (0 for an unsolvable level, 1 for a unique one). The domain sizes must be those of
    /// the controls in variable order; every dead end must name a constraint (bridges, then the clearance pairs
    /// i < j when the clearance is above 0) whose decision depth its prefix reaches and which fails under
    /// ``HarmonicArchipelagoField/bridgeHolds(_:bridge:settings:)`` or
    /// ``HarmonicArchipelagoField/clearanceHolds(_:first:second:settings:)`` with the unassigned controls at their
    /// start values (they cannot change a decided constraint); every listed solution must be solved by
    /// ``HarmonicArchipelagoField/judge(_:settings:)``; and the entries must tile the setting space
    /// (``RefutationChecker``). A constraint number outside the list, a prefix longer than the variables or a value
    /// outside its domain is judged not violated.
    ///
    /// Cost: O(entries · one constraint or one judgement) plus the tiling check. Deterministic.
    /// - Throws: ``RefutationError/size(_:)`` for domain sizes that do not match the level, else the checker's
    ///   refusal (`gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`, or its own `size`).
    public static func verifyCertificate(_ level: HarmonicArchipelagoLevel,
                                         _ certificate: ProductRefutation) throws(RefutationError) -> Int {
        let variables: [Control] = controls(level)
        var sizes: [Int] = []
        for control in variables { sizes.append(control.size) }
        guard certificate.domainSizes == sizes else {
            throw .size("domain sizes \(certificate.domainSizes) differ from the level's \(sizes)")
        }
        let start: ArchipelagoSettings = HarmonicArchipelagoPlay.start(of: level)
        let depths: [Int] = decisionDepths(level)
        let pairs: [(first: Int, second: Int)] = clearancePairs(level)
        let bridgeCount: Int = level.bridges.count
        let violates: (_ prefix: [Int], _ constraint: Int) -> Bool = { prefix, constraint in
            guard constraint >= 0 && constraint < depths.count else { return false }
            guard depths[constraint] <= prefix.count else { return false }
            guard let assigned = settings(start, controls: variables, values: prefix) else { return false }
            if constraint < bridgeCount {
                return !HarmonicArchipelagoField.bridgeHolds(level, bridge: constraint, settings: assigned)
            }
            let pair: (first: Int, second: Int) = pairs[constraint - bridgeCount]
            return !HarmonicArchipelagoField.clearanceHolds(level, first: pair.first, second: pair.second,
                                                            settings: assigned)
        }
        let solves: (_ setting: [Int]) -> Bool = { setting in
            guard setting.count == variables.count,
                  let assigned = settings(start, controls: variables, values: setting) else {
                return false
            }
            return HarmonicArchipelagoField.judge(level, settings: assigned).isSolved
        }
        return try RefutationChecker.verify(certificate, violates: violates, solves: solves)
    }

    /// The R03-F07 shape of a witness: the tunes as the solution, the tune count as the shortest length and the work
    /// as the explored count. Exact; cost O(tunes).
    public static func pipelineParts(_ witness: ArchipelagoWitness)
        -> (solution: [HarmonicArchipelagoPuzzle.Move], shortest: Int, explored: Int) {
        (witness.tunes, witness.tuneCount, witness.work)
    }

    // MARK: - Independent control and dependency computation (research D5)

    /// The controls of `level` in variable order: islands in level order; per island the mode control (more than one
    /// mode) before the phase control (more than one step). Fixed controls are left out. Deterministic; cost
    /// O(islands).
    static func controls(_ level: HarmonicArchipelagoLevel) -> [Control] {
        var result: [Control] = []
        for (index, island) in level.islands.enumerated() {
            if island.modes.count > 1 { result.append(Control(island: index, phase: false, size: island.modes.count)) }
            if island.steps > 1 { result.append(Control(island: index, phase: true, size: island.steps)) }
        }
        return result
    }

    /// The clearance pairs of `level`, bridges i < j in pair order (i ascending, then j), or none at clearance 0.
    /// Deterministic; cost O(bridges²).
    static func clearancePairs(_ level: HarmonicArchipelagoLevel) -> [(first: Int, second: Int)] {
        var result: [(first: Int, second: Int)] = []
        guard level.clearance > 0 else { return result }
        for first in 0..<level.bridges.count {
            for second in (first + 1)..<level.bridges.count {
                result.append((first: first, second: second))
            }
        }
        return result
    }

    /// Per constraint (bridges in level order, then the clearance pairs), the sorted, distinct variable numbers of
    /// the controls of the islands it reads: a bridge's `from` and `to` islands, a pair's four (or three, with a
    /// shared island) islands. A constraint on fixed islands only has no dependency. Deterministic; cost
    /// O(constraints · controls).
    static func dependencies(_ level: HarmonicArchipelagoLevel) -> [[Int]] {
        let variables: [Control] = controls(level)
        var byIsland: [[Int]] = Array(repeating: [], count: level.islands.count)
        for (number, control) in variables.enumerated() { byIsland[control.island].append(number) }
        var result: [[Int]] = []
        for bridge in level.bridges {
            result.append(variableNumbers(islands: [bridge.from, bridge.to], byIsland: byIsland))
        }
        for pair in clearancePairs(level) {
            let a: ArchipelagoBridge = level.bridges[pair.first]
            let b: ArchipelagoBridge = level.bridges[pair.second]
            result.append(variableNumbers(islands: [a.from, a.to, b.from, b.to], byIsland: byIsland))
        }
        return result
    }

    /// Per constraint, its decision depth: 1 + the largest variable number it depends on, or 0 when it depends on
    /// none (it is decided before any variable is set). Deterministic; cost O(constraints · controls).
    static func decisionDepths(_ level: HarmonicArchipelagoLevel) -> [Int] {
        var result: [Int] = []
        for numbers in dependencies(level) { result.append((numbers.last ?? -1) + 1) }
        return result
    }

    /// The sorted, distinct variable numbers of the controls of `islands`.
    private static func variableNumbers(islands: [Int], byIsland: [[Int]]) -> [Int] {
        var found: Set<Int> = []
        for island in islands where island >= 0 && island < byIsland.count {
            for number in byIsland[island] { found.insert(number) }
        }
        return found.sorted()
    }

    /// The settings `start` with the first `values.count` controls set to `values`; nil when `values` is longer than
    /// the controls or holds a value outside its domain.
    private static func settings(_ start: ArchipelagoSettings, controls: [Control],
                                 values: [Int]) -> ArchipelagoSettings? {
        guard values.count <= controls.count else { return nil }
        var modes: [Int] = start.modes
        var steps: [Int] = start.steps
        for position in 0..<values.count {
            let control: Control = controls[position]
            guard values[position] >= 0 && values[position] < control.size else { return nil }
            if control.phase {
                steps[control.island] = values[position]
            } else {
                modes[control.island] = values[position]
            }
        }
        return ArchipelagoSettings(modes: modes, steps: steps)
    }
}
