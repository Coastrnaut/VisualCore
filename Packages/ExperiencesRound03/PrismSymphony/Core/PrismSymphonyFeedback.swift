// PrismSymphonyFeedback — feature R03-G03-07 T-R03G0307-014 (agent D) (FR-R03G0307-005 … 007; SC-R03G0307-004; US3;
// edge cases "hint on a solved or failed play", "hint past the solver budget", "unsolvable", "a hint on a fixed
// prism", "a two-place prism"; clarification 3; research D6, D7; contract
// specs/r03-g03-07-onboarding-progression-and-accessib/contracts/guide.md §Prism Symphony Core). The sentence for every
// check outcome and the three-level hints of Prism Symphony.
//
// Sentences (research D6): one fixed sentence per status kind; rings (junctions) and prisms are numbered from 1 for the
// player and voices are A, B and C; a chord kind reads its lower-case `ChordKind` name and a hue its `HueStep.name`
// ("hue 4 (triangle, two marks)"), so no sentence depends on colour. A conflict position k reads "after prism k" (the
// k-th prism on that voice's path) for k > 0 and "at its source" for k = 0; the hue it names is the one both positions
// carry at the given settings, read from `PrismSymphonyField.hues` (the rule's own hue table, not a second copy).
// `playing` has nothing to report (nil). The out-of-moves sentence is the literal of `SceneAnnouncements.outOfMoves`
// (VisualCoreScenes, R03-G02-06), which this Core target does not depend on; a test pins the two as equal.
//
// Hints (research D7, clarification 3): hint level 0 (none shown) gives `.none`; a solved play gives `.solvedAlready`;
// a failed play gives `.failed` with its failure; otherwise one `PrismSymphonySolver.solve(level, start: current
// settings)` with the default budget: `trivial` → `.ready`; `undecided` → `.noAnswer`; `unsolvable` → `.notFound`; a
// solver refusal → `.noAnswer`; `solved(witness)` → `.notEnoughMoves` when the cost of following the hints (one `set`
// per prism whose witness target differs from the current setting) exceeds the moves left (budget − moves spent), else
// by hint level (1 … 3, higher taken as 3) the prism of the witness's first turn (1), that prism and its direction
// (+1 "forward", −1 "back") (2) or its exact target (3): the place (the target index + 1 of the allowed count) and the
// number of that prism's turns in the witness, the shorter way round. The witness turns adjustable prisms only, so no
// hint names a fixed prism; on a two-place prism the witness turns +1 (an exact half), so the hint says "forward" and
// "1 turn". A hint never changes the play, its move count or its fingerprint. Integers and fixed strings only; no
// clock, no random source.
//
// R03-G06-07 T-R03G0607-006 (agent H1) (research D2; contracts/guide.md §L1): the hint dispatch is the shared
// `GuideHintRoute.route` (VisualCoreSimulation) with `answerCost` as the cost; the route's `undecided` (or a solver
// refusal) maps to `.noAnswer` and `unsolvable` to `.notFound`, and `witnessHint` keeps its body after the cost check,
// which the route now makes. Every hint is unchanged.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// A hint for the current play (research D7). `prism` is 0-based (the texts count from 1); `place` is 1-based in the
/// prism's allowed list (1 … `of`), `of` the allowed count (2 … 11), `turns` the witness's turns of that prism (≥ 1)
/// and `forward` the sign of those turns (+1 forward, −1 back).
///
/// Cost: O(1). Deterministic.
public enum PrismHint: Sendable, Equatable {
    /// Level 1: work on this prism (0-based).
    case prism(Int)
    /// Level 2: turn this prism (0-based) forward (+1) or back (−1).
    case direction(prism: Int, forward: Bool)
    /// Level 3: set this prism (0-based) to place `place` of `of` (1-based), `turns` turns forward or back away.
    case target(prism: Int, place: Int, of: Int, turns: Int, forward: Bool)
    /// The current settings already solve the level.
    case ready
    /// Following the hints costs more moves than are left.
    case notEnoughMoves
    /// The solver's budget ran out first (solver `undecided`) or the solver refused the request.
    case noAnswer
    /// No setting solves the level (solver `unsolvable`).
    case notFound
    /// The play is solved; there is nothing to hint.
    case solvedAlready
    /// The play failed with this failure.
    case failed(PrismFailure)
    /// No hint is shown (hint level 0).
    case none

    /// The sentence shown and announced (contract §Prism Symphony Core; "" for `.none`):
    /// - prism: "Work on prism p.";
    /// - direction: "Turn prism p forward." / "Turn prism p back.";
    /// - target: "Set prism p to place i of n (t turns forward)." ("(1 turn back)" for one turn);
    /// - ready "The chords are ready: press Check."; notEnoughMoves "Not enough moves left to reach an answer: undo
    ///   or restart."; noAnswer "No answer was found in time: try undo or restart."; notFound "These chords have no
    ///   answer."; solvedAlready "The chords are solved."; failed the failure's status sentence.
    ///
    /// Cost: O(1). Deterministic; never names a colour.
    public var text: String {
        switch self {
        case .prism(let prism):
            "Work on prism \(prism + 1)."
        case .direction(let prism, let forward):
            "Turn prism \(prism + 1) \(forward ? "forward" : "back")."
        case .target(let prism, let place, let count, let turns, let forward):
            "Set prism \(prism + 1) to place \(place) of \(count) "
                + "(\(turns) \(turns == 1 ? "turn" : "turns") \(forward ? "forward" : "back"))."
        case .ready:
            "The chords are ready: press Check."
        case .notEnoughMoves:
            GuideSentences.notEnoughMoves
        case .noAnswer:
            GuideSentences.noAnswerInTime
        case .notFound:
            PrismGuideFeedback.impossibleSentence
        case .solvedAlready:
            "The chords are solved."
        case .failed(let failure):
            PrismGuideFeedback.failureSentence(failure)
        case .none:
            ""
        }
    }
}

/// The status sentences and hints of Prism Symphony. Deterministic.
public enum PrismGuideFeedback {
    /// The sentence of a solved check (FR-R03G0307-005).
    static let solvedSentence: String = "Every ring sounds its chord: solved."
    /// The sentence of an impossible level (FR-R03G0307-005, 007).
    static let impossibleSentence: String = "These chords have no answer."
    /// The voice letters in voice order.
    static let voiceLetters: [String] = ["A", "B", "C"]
    /// The out-of-moves sentence: the literal of `SceneAnnouncements.outOfMoves` (VisualCoreScenes, R03-G02-06; U+2014
    /// dash, no final stop). Repeated here because the Core target does not depend on VisualCoreScenes; a test checks
    /// equality.
    public static let outOfMovesSentence: String = GuideSentences.outOfMoves
    /// The sentence of the acknowledge control when no acknowledge step is shown (spec "Invalid actions").
    public static let nothingToAcknowledge: String = GuideSentences.nothingToAcknowledge

    /// The one sentence of `status` for a play of `level` at `settings` (spec US3 scenarios 1 … 4, FR-R03G0307-005;
    /// research D6):
    /// - `playing` → nil;
    /// - `solved` → "Every ring sounds its chord: solved.";
    /// - `blocked(unsoundedChord(junction: j))` → "Ring <j+1> does not sound its <kind> chord." or, for a ring with a
    ///   fixed root, "Ring <j+1> does not sound its <kind> chord on <HueStep.name of the root>.";
    /// - `blocked(conflict(pair))` → "Linked voices <X> (<pos>) and <Y> (<pos>) both carry <HueStep.name>.", the hue
    ///   both positions carry at `settings`, a position reading "after prism k" (k > 0) or "at its source" (k = 0);
    /// - `failed(noMovesLeft)` → "Out of moves — undo or restart to keep playing";
    /// - `failed(impossible)` → "These chords have no answer.".
    ///
    /// Range: `status` a status of a play of `level` (a junction or position outside the level, which no such play
    /// reports, reads "Ring <j+1> does not sound its chord." or "… both carry one hue." instead of trapping).
    /// Cost: O(1), plus one hue table (O(prisms + 3 · 13)) for a conflict. Deterministic; never depends on colour.
    public static func sentence(for status: PrismStatus, level: PrismSymphonyLevel,
                                settings: PrismSettings) -> String? {
        switch status {
        case .playing:
            return nil
        case .solved:
            return solvedSentence
        case .blocked(.unsoundedChord(let junction)):
            return chordSentence(junction: junction, level: level)
        case .blocked(.conflict(let pair)):
            return conflictSentence(pair: pair, level: level, settings: settings)
        case .failed(let failure):
            return failureSentence(failure)
        }
    }

    /// The sentence of a failure: the shared out-of-moves text or "These chords have no answer.". Cost: O(1).
    static func failureSentence(_ failure: PrismFailure) -> String {
        switch failure {
        case .noMovesLeft: outOfMovesSentence
        case .impossible: impossibleSentence
        }
    }

    /// The unsounded-chord sentence of junction `junction` (0-based) of `level`. Cost: O(1).
    static func chordSentence(junction: Int, level: PrismSymphonyLevel) -> String {
        let ring: Int = junction + 1
        guard junction >= 0 && junction < level.junctions.count else {
            return "Ring \(ring) does not sound its chord."
        }
        let target: ChordJunction = level.junctions[junction]
        let kind: String = target.kind.rawValue
        guard let root = target.root else { return "Ring \(ring) does not sound its \(kind) chord." }
        return "Ring \(ring) does not sound its \(kind) chord on \(HueStep(wrapping: root).name)."
    }

    /// The conflict sentence of `pair` of `level` at `settings`, the hue read from `PrismSymphonyField.hues`.
    /// Cost: O(prisms + 3 · 13).
    static func conflictSentence(pair: NeighbourPair, level: PrismSymphonyLevel, settings: PrismSettings) -> String {
        let table: [[HueStep]] = PrismSymphonyField.hues(level, settings)
        let head: String = "Linked voices \(describe(pair.a)) and \(describe(pair.b)) both carry "
        guard let carried = hue(at: pair.a, in: table) ?? hue(at: pair.b, in: table) else { return head + "one hue." }
        return head + carried.name + "."
    }

    /// "<voice letter> (after prism k)" or "<voice letter> (at its source)". Cost: O(1).
    static func describe(_ position: VoicePosition) -> String {
        let letter: String = position.voice >= 0 && position.voice < voiceLetters.count
            ? voiceLetters[position.voice] : "\(position.voice + 1)"
        let place: String = position.k > 0 ? "after prism \(position.k)" : "at its source"
        return "\(letter) (\(place))"
    }

    /// The hue at `position` in `table`, or nil outside it. Cost: O(1).
    static func hue(at position: VoicePosition, in table: [[HueStep]]) -> HueStep? {
        guard position.voice >= 0 && position.voice < table.count else { return nil }
        let row: [HueStep] = table[position.voice]
        guard position.k >= 0 && position.k < row.count else { return nil }
        return row[position.k]
    }

    /// The hint of hint level `ladderLevel` (the shared `HintLadder.level`, 0 … 3) for `play` of `level` (research
    /// D7; see the file header). Level 0 or below gives `.none`; above 3 is taken as 3. The play is not changed.
    ///
    /// Range: `play` a play of `level` (other settings shapes make the solver refuse, giving `.noAnswer`).
    /// Cost: at most one `PrismSymphonySolver.solve` within the default budget (1,000,000 visited search nodes) plus
    /// O(prisms + turns). Deterministic.
    public static func hint(level: PrismSymphonyLevel, play: PrismSymphonyPlay, ladderLevel: Int) -> PrismHint {
        let current: PrismSettings = play.state.settings
        let ended: GuidePlayEnd<PrismFailure>? = switch play.state.status {
        case .solved: .solved
        case .failed(let failure): .failed(failure)
        case .playing, .blocked: nil
        }
        // A play's settings always hold one in-range value per control and the default budget is valid, so the
        // solver cannot refuse a play of this level; were it to, the route answers `undecided` (`.noAnswer`).
        let route: GuideHintRoute<PrismWitness, PrismFailure> = GuideHintRoute.route(
            ladderLevel: ladderLevel, ended: ended, movesLeft: level.budget - play.state.movesSpent,
            cost: { answerCost(current: current, target: $0.target) },
            solve: { () throws -> GuideSolveOutcome<PrismWitness> in
                switch try PrismSymphonySolver.solve(level, start: current) {
                case .solved(let witness): return .solved(witness)
                case .trivial: return .trivial
                case .unsolvable: return .unsolvable
                case .undecided: return .undecided
                }
            })
        switch route {
        case .none: return .none
        case .solvedAlready: return .solvedAlready
        case .failed(let failure): return .failed(failure)
        case .ready: return .ready
        case .undecided: return .noAnswer
        case .unsolvable: return .notFound
        case .notEnoughMoves: return .notEnoughMoves
        case .witness(let witness, let ladder):
            return witnessHint(level: level, current: current, movesSpent: play.state.movesSpent, witness: witness,
                               ladderLevel: ladder)
        }
    }

    /// The hint of a solving witness at hint level `ladderLevel` (1 … 3): the first turn's prism, direction or target
    /// (`.ready` for a witness without a valid first turn). The answer's cost was checked against the moves left by
    /// the hint route before this is called; `movesSpent` is kept in the signature and no longer read.
    /// Cost: O(prisms + turns). Deterministic.
    static func witnessHint(level: PrismSymphonyLevel, current: PrismSettings, movesSpent: Int,
                            witness: PrismWitness, ladderLevel: Int) -> PrismHint {
        guard let first = witness.turns.first, first.prism >= 0, first.prism < level.prisms.count,
              first.prism < witness.target.indices.count else { return .ready }
        let prism: Int = first.prism
        let forward: Bool = first.delta > 0
        switch ladderLevel {
        case 1: return .prism(prism)
        case 2: return .direction(prism: prism, forward: forward)
        default:
            var turns: Int = 0
            for move in witness.turns where move.prism == prism { turns += 1 }
            return .target(prism: prism, place: witness.target.indices[prism] + 1,
                           of: level.prisms[prism].allowed.count, turns: turns, forward: forward)
        }
    }

    /// The moves following the hints costs from `current` to `target`: one `set` per prism whose index differs
    /// (clarification 3). Range: both settings of one level. Cost: O(prisms). Exact.
    static func answerCost(current: PrismSettings, target: PrismSettings) -> Int {
        var cost: Int = 0
        for prism in 0..<min(current.indices.count, target.indices.count)
        where current.indices[prism] != target.indices[prism] {
            cost += 1
        }
        return cost
    }
}
