// HarmonicHelixFeedback — feature R03-G01-07 T-R03G0107-011 (agent A) (FR-R03G0107-005 … 007, 012; SC-R03G0107-003,
// 004; US3; research D6, D7; data-model.md §HelixFeedback; contract
// specs/r03-g01-07-onboarding-progression-and-accessib/contracts/guide.md). The sentence for every play status and the
// three-level hints of Harmonic Helix.
//
// Sentences (research D7): one fixed sentence per status kind, numbers shown to the player from 1 (spirals, rings by
// ordinal "first" … "twelfth", spheres); `playing` has nothing to report (""). Hints (research D6): a solved play
// gives `.none` ("The braid is solved."); a failed play gives `.failed` with its failure's sentence; otherwise one
// `HarmonicHelixSolver.solve(level, start: current steps)` with the default budget: `trivial` → `.ready`;
// `unsolvable` → `.noAnswer`; `undecided` → `.notFound`; `solved(witness)` → `.notEnoughMoves` when the dials whose
// step differs from the witness target outnumber the moves left (budget − moves spent), else by hint level the first
// turn's spiral (1), its dial and direction (2) or that dial's target step (3). Dials are named "dial k of spiral s"
// with k counted within the spiral, as in the R03-G01-06 controls; steps are shown from 1, as in the dial values
// ("step 5 of 16"), while the hint carries the raw step for a `set`. The texts carry numbers only: the spiral's clue
// shape name is presentation (HarmonicHelixScene) and the Core cannot see it; the caller may append it.
// A hint never changes the play. Integers and fixed strings only; no clock, no random source.
//
// R03-G06-07 T-R03G0607-006 (agent H1) (research D2; contracts/guide.md §L1): the hint dispatch is the shared
// `GuideHintRoute.route` (VisualCoreSimulation) with ladder level max(level, 1) (this ladder starts at 1, so the route
// never answers "no hint") and the change count as the cost; the route's `solvedAlready` maps to `.none`, `undecided`
// (or a solver refusal) to `.notFound` and `unsolvable` to `.noAnswer`. Every hint is unchanged.
import Foundation
import VisualCoreSimulation

/// A hint for the current play (research D6). Spirals and dials are 0-based indices; `dialNumber` is the dial's
/// 1-based number within its spiral and `step` the raw target step (0 … steps − 1) for a `set`.
///
/// Cost: O(1). Deterministic.
public enum HelixHint: Sendable, Equatable {
    /// Level 1: work on spiral `spiral`.
    case spiral(Int)
    /// Level 2: turn dial `dial` (number `dialNumber` within spiral `spiral`) up (step increases) or down.
    case direction(spiral: Int, dial: Int, dialNumber: Int, up: Bool)
    /// Level 3: set dial `dial` (number `dialNumber` within spiral `spiral`) to step `step`.
    case step(spiral: Int, dial: Int, dialNumber: Int, step: Int)
    /// The current steps already solve the level.
    case ready
    /// The dials that must change outnumber the moves left.
    case notEnoughMoves
    /// No setting solves the level (solver `unsolvable`).
    case noAnswer
    /// The solver's budget ran out first (solver `undecided`).
    case notFound
    /// The play failed with this failure.
    case failed(HelixFailure)
    /// The play is solved; there is nothing to hint.
    case none

    /// The sentence shown and announced. Cost: O(1).
    public var text: String {
        switch self {
        case .spiral(let spiral):
            "Work on spiral \(spiral + 1)."
        case .direction(let spiral, _, let dialNumber, let up):
            "Turn dial \(dialNumber) of spiral \(spiral + 1) \(up ? "up" : "down")."
        case .step(let spiral, _, let dialNumber, let step):
            "Set dial \(dialNumber) of spiral \(spiral + 1) to step \(step + 1)."
        case .ready:
            "The braid is ready: press Check."
        case .notEnoughMoves:
            GuideSentences.notEnoughMoves
        case .noAnswer:
            HelixFeedback.impossibleSentence
        case .notFound:
            GuideSentences.noAnswerInTime
        case .failed(let failure):
            HelixFeedback.sentence(for: .failed(failure))
        case .none:
            "The braid is solved."
        }
    }

    /// True only for the level-3 hint (`.step`): showing it clears the play's unaided mark (FR-R03G0107-004).
    public var clearsUnaided: Bool {
        if case .step = self { return true }
        return false
    }
}

/// The status sentences and hints of Harmonic Helix. Deterministic.
public enum HelixFeedback {
    /// The sentence of a solved check (FR-R03G0107-005).
    static let solvedSentence: String = "Every spiral threads its rings: solved."
    /// The sentence of an impossible braid (FR-R03G0107-005, FR-R03G0107-007).
    static let impossibleSentence: String = "This braid has no answer."
    /// The R03-G01-06 level-ended text for a failed level (U+2014 dash, no final stop).
    static let noMovesSentence: String = GuideSentences.outOfMoves
    /// Ring ordinals for orders 0 … 11 (a level has at most 12 rings).
    static let ordinals: [String] = ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth",
                                     "ninth", "tenth", "eleventh", "twelfth"]

    /// The one sentence of `status` (spec US3 scenarios 1 … 5, FR-R03G0107-005; research D7):
    /// - `playing` → "";
    /// - `solved` → "Every spiral threads its rings: solved.";
    /// - `ringMissed(s, o)` → "Spiral <s+1> misses its <ordinal o> ring." (an order beyond 11 → "ring <o+1>");
    /// - `outOfOrder(s)` → "Spiral <s+1> threads its rings out of order: bottom ring first.";
    /// - `volume(contact)` → "Spiral <spiral+1> touches sphere <volume+1>.";
    /// - `heldOnly(t)` → "The braid held for <t> of 6 ticks: it must hold for 6.";
    /// - `failed(noMovesLeft)` → "Out of moves — undo or restart to keep playing";
    /// - `failed(impossible)` → "This braid has no answer.".
    ///
    /// Cost: O(1). Deterministic; never depends on colour.
    public static func sentence(for status: HelixStatus) -> String {
        switch status {
        case .playing:
            return ""
        case .solved:
            return solvedSentence
        case .blocked(.ringMissed(let spiral, let order)):
            let ring: String = order >= 0 && order < ordinals.count ? "\(ordinals[order]) ring" : "ring \(order + 1)"
            return "Spiral \(spiral + 1) misses its \(ring)."
        case .blocked(.outOfOrder(let spiral)):
            return "Spiral \(spiral + 1) threads its rings out of order: bottom ring first."
        case .blocked(.volume(let contact)):
            return "Spiral \(contact.spiral + 1) touches sphere \(contact.volume + 1)."
        case .blocked(.heldOnly(let ticks)):
            let hold: Int = HarmonicHelixLevel.hold
            return "The braid held for \(ticks) of \(hold) ticks: it must hold for \(hold)."
        case .failed(.noMovesLeft):
            return noMovesSentence
        case .failed(.impossible):
            return impossibleSentence
        }
    }

    /// The hint of hint level `level` for `play` (research D6; see the file header). Levels below 1 are taken as 1
    /// and above 3 as 3. The play is not changed.
    ///
    /// Cost: one `HarmonicHelixSolver.solve` within the default budget (1,000,000 spiral checks) plus O(dials).
    /// Deterministic.
    public static func hint(level: Int, play: HarmonicHelixPlay) -> HelixHint {
        let rules: HarmonicHelixLevel = play.level
        let steps: [Int] = play.state.steps
        let ended: GuidePlayEnd<HelixFailure>? = switch play.state.status {
        case .solved: .solved
        case .failed(let failure): .failed(failure)
        case .playing, .blocked: nil
        }
        // A play's steps always hold one in-range entry per dial and the default budget is valid, so the solver
        // cannot refuse; were it to, the route answers `undecided` (`.notFound`) and no answer is claimed.
        let route: GuideHintRoute<HelixWitness, HelixFailure> = GuideHintRoute.route(
            ladderLevel: max(level, 1), ended: ended, movesLeft: rules.budget - play.state.movesSpent,
            cost: { changeCount($0, steps: steps) },
            solve: { () throws -> GuideSolveOutcome<HelixWitness> in
                switch try HarmonicHelixSolver.solve(rules, start: steps) {
                case .solved(let witness): return .solved(witness)
                case .trivial: return .trivial
                case .unsolvable: return .unsolvable
                case .undecided: return .undecided
                }
            })
        switch route {
        case .none, .solvedAlready: return .none
        case .failed(let failure): return .failed(failure)
        case .ready: return .ready
        case .unsolvable: return .noAnswer
        case .undecided: return .notFound
        case .notEnoughMoves: return .notEnoughMoves
        case .witness(let witness, _):
            guard let first = witness.turns.first, first.dial >= 0, first.dial < rules.dials.count else {
                return .ready
            }
            let dial: Int = first.dial
            let spiral: Int = rules.dials[dial].spiral
            var dialNumber: Int = 1
            for other in 0..<dial where rules.dials[other].spiral == spiral { dialNumber += 1 }
            switch min(max(level, 1), 3) {
            case 1: return .spiral(spiral)
            case 2: return .direction(spiral: spiral, dial: dial, dialNumber: dialNumber, up: first.delta > 0)
            default: return .step(spiral: spiral, dial: dial, dialNumber: dialNumber, step: witness.target[dial])
            }
        }
    }

    /// The hint route's cost of `witness`: the dials whose step in `steps` differs from the witness target, over the
    /// witness's dials (one `set` each). Range: `steps` holds at least one entry per witness dial, as a play's steps
    /// always do. Cost: O(dials). Exact and deterministic.
    static func changeCount(_ witness: HelixWitness, steps: [Int]) -> Int {
        var changes: Int = 0
        for dial in 0..<witness.target.count where witness.target[dial] != steps[dial] { changes += 1 }
        return changes
    }
}
