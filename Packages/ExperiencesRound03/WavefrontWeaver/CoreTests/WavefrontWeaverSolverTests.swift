// WavefrontWeaverSolverTests — feature R03-G18-02 T-R03G1802-003 (agent A) (FR-R03G1802-001 … 008, 011;
// SC-R03G1802-001 … 003, 008; spec clarifications 1 … 6, clarify Q1 … Q4, §Model predictions, §Counterexamples 1 … 3
// and Edge Cases; research S1 … S7; analyze amendments U4, S1, S2; contracts/wavefront-weaver-solver.md). The solver
// against the independent model's notes and against two in-test oracles written without the solver: a plain
// enumeration (`WeaveSolverFixtures.plainCount`) of every full value vector of `WavefrontWeaverField.domainSizes`
// whose `state(_:values:)` exists, with no source on a rock, every cell distinct and R03-G18-01's independent plain
// judgement `WeaverFixtures.plainJudge` equal to "woven" (amendment U4), and the plain breadth-first depth of the
// nearest woven state (`WeaverFixtures.plainDepths`, its own moves and transitions). Every R03-G18-01 fixture, the
// three counterexample levels of this feature (r03-g18-cx-strand, -cx-flag, -cx-tight) and the 20 seeded small levels
// r03-g18-sf-01 … 20 give the model's result kind, moves, target, solution count, enumeration work, discovered states,
// certificate entries, contrast and flag; the solution count equals the plain count on every small level (at most
// 65,536 placements: every level but r03-g18-cube, 589,824); the move count equals the plain breadth-first depth; the
// moves are accepted one by one by `WavefrontWeaverPuzzle.apply` from the start and end at a target that weaves. Also:
// the board rule `isBoard` (accepted on every reachable state of fx-small, refused for each broken rule), the budget
// boundaries of User Story 2, a trivial start, the refusals with "r3-g18.solver" (the budget checked first), the flag
// contradiction and the internal packed puzzle against `WavefrontWeaverPuzzle`.
//
// Expected values: spec §Model predictions, §Counterexamples and research S7's seeded table come from the independent
// Python model of the R03-G18-01 rules and the two steps (lead scripts g1802: solver.py, cx.py, gen.py with seed 1802,
// sf.py; 2026-12-25). Agent A re-ran the model on 2026-12-25 and transcribed every level below from its printed level
// objects (sizes, wavelength, source cells, phases, anchored, locked, targets, forbidden cells, rocks, budget 30 for
// the seeded levels); every value of the model agrees with the spec and research tables. The budget cases (fx-small
// undecided at 100, 253, 254 and 479, solved with work 480 at 480; cx-parity undecided at 39, unsolvable at 40;
// cx-strand undecided at 4, stranded at 5; duo undecided at 4,916, solved at 4,917) and the trivial start were read
// from the same model. Every other expectation is derived from the oracles. Explicit types, plain loops, fixed values;
// no random source, no clock.
//
// Names the replay tests (WavefrontWeaverReplayTests, agent B) may use, all in ``WeaveSolverFixtures``:
// - levels `cxStrand()`, `cxFlag()`, `cxTight()`, `counterexamples()`, `seeded()` (r03-g18-sf-01 … 20 in order),
//   `sfIDs`, `levels()` (`WeaverFixtures.fixtures()` + the counterexamples + the seeded levels: 33), `smallLevels()`
//   (every level of `levels()` with at most ``WeaveSolverFixtures/plainLimit`` placements: 32);
// - oracles `placements(_:)`, `isSmall(_:)`, `isLegal(_:_:)`, `plainCount(_:)`, `plainNearest(_:)`;
// - moves `step(_:_:)`, `turn(_:_:)`, `text(_:)` ("s1 y", "s0 -1"), `texts(_:)`, `contrastText(_:)`, `replay(_:_:)`;
// - result access `kind(_:)`, `witness(_:)`, `certificate(_:)`, `work(_:)`;
// - the model's notes `WeaveNote`, `notes()` (in `levels()` order).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

/// One note of the independent model on a level, solved from its start with the default budget: the result kind
/// ("solved", "trivial", "stranded", "unsolvable", "undecided"), the moves in text form, the target (nil without a
/// witness), the solution count, the enumeration work, the discovered states (the reachable count of a stranded
/// result, 0 for an unsolvable one), the certificate entries, the contrast text (nil for none) and the flag.
struct WeaveNote: Sendable {
    /// The level id.
    let id: String
    /// The result kind.
    let kind: String
    /// The witness moves in text form (``WeaveSolverFixtures/text(_:)``); empty without a witness.
    let moves: [String]
    /// The witness target; nil without a witness.
    let target: WeaveState?
    /// The number of weaving placements.
    let solutions: Int
    /// The enumeration nodes.
    let searchWork: Int
    /// The states the breadth-first step discovered (the reachable count of a stranded result); 0 when it did not run.
    let states: Int
    /// The certificate entries.
    let entries: Int
    /// The contrast as "<move> <judgement>", for example "s0 x unwoven:0,1,2:"; nil for none.
    let contrast: String?
    /// The witness's `contradictsFlag`.
    let flag: Bool

    /// The total work: enumeration nodes plus discovered states.
    var work: Int { searchWork + states }
}

/// The shared solver-test fixtures: the counterexample and seeded levels, the plain oracles, the move builders and
/// texts, the result accessors and the independent model's notes. Internal so that the replay tests reuse them.
enum WeaveSolverFixtures {
    typealias Level = WavefrontWeaverLevel
    typealias E = WavefrontWeaverError
    typealias F = WeaverFixtures
    typealias Field = WavefrontWeaverField
    typealias Puzzle = WavefrontWeaverPuzzle

    /// The most placements a small level may have (SC-R03G1802-002): 65,536.
    static let plainLimit: Int = 65_536

    /// The axis letters of move texts by `LatticeAxis` raw value: +x x, +y y, +z z, −x X, −y Y, −z Z.
    static let axisLetters: [String] = ["x", "y", "z", "X", "Y", "Z"]

    // MARK: Counterexample levels (spec §Counterexamples)

    /// r03-g18-cx-strand (counterexample 1): 3 × 1 × 1, λ 12; source 0 at (0, 0, 0) phase 0, movable, locked; rock
    /// (1, 0, 0); target (2, 0, 0); budget 10. The only weaving placement (the source on the target) lies behind the
    /// rock: stranded with 1 solution, 1 reachable state, work 4 + 1 and a 3-entry certificate.
    static func cxStrand() throws(E) -> Level {
        try Level(id: "r03-g18-cx-strand", size: [3, 1, 1], wavelength: 12, sourceCells: [[0, 0, 0]],
                  sourcePhases: [0], locked: [0], rockCells: [[1, 0, 0]], targetCells: [[2, 0, 0]], budget: 10)
    }

    /// r03-g18-cx-flag (counterexample 2): r03-g18-cx-wrap's data with `certifiedImpossible` true. The play's commit
    /// says `impossible`, but the physical search solves it in 1 turn (s0 −1) with `contradictsFlag` true.
    static func cxFlag() throws(E) -> Level {
        try Level(id: "r03-g18-cx-flag", size: [2, 1, 1], wavelength: 12, sourceCells: [[0, 0, 0]],
                  sourcePhases: [0], anchored: [0], targetCells: [[1, 0, 0]], budget: 5, certifiedImpossible: true)
    }

    /// r03-g18-cx-tight (counterexample 3): r03-g18-line's data with budget 3, so its 4-turn witness (s0 +1 ×4) does
    /// not fit the level budget.
    static func cxTight() throws(E) -> Level {
        try Level(id: "r03-g18-cx-tight", size: [3, 1, 1], wavelength: 3, sourceCells: [[0, 0, 0]],
                  sourcePhases: [0], anchored: [0], targetCells: [[2, 0, 0]], budget: 3)
    }

    /// The three counterexample levels of this feature, in spec order.
    static func counterexamples() throws(E) -> [Level] {
        [try cxStrand(), try cxFlag(), try cxTight()]
    }

    // MARK: Seeded small levels (research S7, seed 1802)

    /// The ids r03-g18-sf-01 … 20, in order.
    static let sfIDs: [String] = makeIDs()

    /// "r03-g18-sf-" and the two-digit `number`.
    static func sfID(_ number: Int) -> String {
        "r03-g18-sf-" + (number < 10 ? "0" : "") + String(number)
    }

    /// The 20 seeded ids.
    static func makeIDs() -> [String] {
        var result: [String] = []
        for number in 1...20 { result.append(sfID(number)) }
        return result
    }

    /// Seeded level `number` through the level initializer, with budget 30 (research S7).
    static func make(_ number: Int, size: [Int], lambda: Int, sources: [[Int]], phases: [Int], anchored: [Int] = [],
                     locked: [Int] = [], targets: [[Int]], forbidden: [[Int]] = [],
                     rocks: [[Int]] = []) throws(E) -> Level {
        try Level(id: sfID(number), size: size, wavelength: lambda, sourceCells: sources, sourcePhases: phases,
                  anchored: anchored, locked: locked, rockCells: rocks, targetCells: targets,
                  forbiddenCells: forbidden, budget: 30)
    }

    /// The 20 seeded small levels r03-g18-sf-01 … 20 (research S7), in order: 8 unsolvable, 5 unique (sf-12, 17, 18,
    /// 19, 20) and 7 with several placements (sf-02, 07, 11, 13, 14, 15, 16); each at most 1,728 placements.
    static func seeded() throws(E) -> [Level] {
        var r: [Level] = []
        r.append(try make(1, size: [4, 1, 1], lambda: 6, sources: [[3, 0, 0], [2, 0, 0]], phases: [1, 11],
                          anchored: [0], targets: [[0, 0, 0], [2, 0, 0]]))
        r.append(try make(2, size: [3, 2, 2], lambda: 12, sources: [[2, 1, 1], [1, 1, 0]], phases: [4, 6],
                          anchored: [1], targets: [[1, 1, 1]]))
        r.append(try make(3, size: [3, 2, 2], lambda: 3, sources: [[2, 1, 1]], phases: [11],
                          targets: [[1, 1, 0], [0, 1, 0]], rocks: [[0, 0, 0]]))
        r.append(try make(4, size: [2, 2, 2], lambda: 2, sources: [[1, 0, 1]], phases: [0],
                          targets: [[0, 0, 0], [0, 0, 1]], rocks: [[1, 1, 0], [0, 1, 1]]))
        r.append(try make(5, size: [3, 2, 2], lambda: 2, sources: [[1, 0, 1]], phases: [0], targets: [[1, 1, 1]],
                          forbidden: [[2, 0, 1]]))
        r.append(try make(6, size: [3, 2, 2], lambda: 4, sources: [[0, 1, 0]], phases: [8], locked: [0],
                          targets: [[1, 1, 1], [0, 1, 1]]))
        r.append(try make(7, size: [3, 2, 2], lambda: 12, sources: [[2, 0, 0]], phases: [0], targets: [[2, 0, 1]]))
        r.append(try make(8, size: [2, 2, 1], lambda: 6, sources: [[0, 1, 0]], phases: [11],
                          targets: [[1, 0, 0], [1, 1, 0]], forbidden: [[0, 1, 0]]))
        r.append(try make(9, size: [3, 2, 1], lambda: 12, sources: [[1, 1, 0]], phases: [7], anchored: [0],
                          targets: [[0, 0, 0], [0, 1, 0]], forbidden: [[2, 0, 0]], rocks: [[2, 1, 0], [1, 0, 0]]))
        r.append(try make(10, size: [3, 2, 1], lambda: 2, sources: [[0, 1, 0], [1, 0, 0]], phases: [5, 2],
                          anchored: [1], locked: [0], targets: [[2, 1, 0]], rocks: [[1, 1, 0]]))
        r.append(try make(11, size: [2, 2, 2], lambda: 12, sources: [[1, 0, 0]], phases: [3], targets: [[0, 1, 0]],
                          rocks: [[0, 0, 1], [0, 0, 0]]))
        r.append(try make(12, size: [3, 3, 1], lambda: 2, sources: [[0, 2, 0], [0, 1, 0]], phases: [9, 5],
                          anchored: [0, 1], targets: [[2, 0, 0]], forbidden: [[2, 1, 0]],
                          rocks: [[1, 0, 0], [1, 1, 0]]))
        r.append(try make(13, size: [3, 2, 1], lambda: 4, sources: [[2, 1, 0]], phases: [1], targets: [[2, 1, 0]],
                          forbidden: [[1, 0, 0]]))
        r.append(try make(14, size: [3, 3, 1], lambda: 4, sources: [[1, 1, 0]], phases: [5], targets: [[2, 1, 0]]))
        r.append(try make(15, size: [2, 2, 1], lambda: 4, sources: [[0, 1, 0]], phases: [9], locked: [0],
                          targets: [[0, 1, 0]]))
        r.append(try make(16, size: [2, 2, 2], lambda: 2, sources: [[1, 0, 0]], phases: [7],
                          targets: [[1, 1, 1], [1, 0, 0]], forbidden: [[1, 1, 0]], rocks: [[0, 0, 1], [0, 0, 0]]))
        r.append(try make(17, size: [2, 2, 2], lambda: 2, sources: [[0, 0, 0]], phases: [8], anchored: [0],
                          targets: [[1, 1, 1], [0, 0, 1]], forbidden: [[0, 1, 1]], rocks: [[1, 0, 1], [1, 1, 0]]))
        r.append(try make(18, size: [3, 2, 2], lambda: 12, sources: [[2, 0, 1]], phases: [6], anchored: [0],
                          targets: [[1, 1, 1], [0, 0, 1]]))
        r.append(try make(19, size: [3, 2, 2], lambda: 12, sources: [[0, 1, 1]], phases: [1], anchored: [0],
                          targets: [[2, 0, 1]], forbidden: [[2, 0, 0]], rocks: [[1, 1, 1], [2, 1, 1]]))
        r.append(try make(20, size: [2, 2, 2], lambda: 6, sources: [[0, 0, 1]], phases: [10], anchored: [0],
                          targets: [[0, 1, 0]], forbidden: [[0, 1, 1]]))
        return r
    }

    /// Every level of the solver tests: the ten R03-G18-01 fixtures, the three counterexamples and the 20 seeded
    /// levels (33), in that order.
    static func levels() throws(E) -> [Level] {
        try F.fixtures() + counterexamples() + seeded()
    }

    /// Every level of ``levels()`` with at most ``plainLimit`` placements (all but r03-g18-cube: 32).
    static func smallLevels() throws(E) -> [Level] {
        var result: [Level] = []
        for level in try levels() where isSmall(level) { result.append(level) }
        return result
    }

    // MARK: Plain oracles

    /// The number of full value vectors of `level` (the product of ``WavefrontWeaverField/domainSizes(_:)``), capped
    /// at ``plainLimit`` + 1 so it never overflows.
    static func placements(_ level: Level) -> Int {
        var product: Int = 1
        for size in Field.domainSizes(level) {
            product *= size
            if product > plainLimit { return plainLimit + 1 }
        }
        return product
    }

    /// Whether `level` is small: at most ``plainLimit`` placements.
    static func isSmall(_ level: Level) -> Bool {
        placements(level) <= plainLimit
    }

    /// Whether every source of `state` stands on no rock (plain comparison of the stored rock cells) and on a cell of
    /// its own (plain pairwise comparison).
    static func isLegal(_ level: Level, _ state: WeaveState) -> Bool {
        for index in 0..<state.positions.count {
            let cell: [Int] = F.plainTriple(state.positions[index])
            for rock in level.rockCells where rock == cell { return false }
            for other in 0..<index where state.positions[other] == state.positions[index] { return false }
        }
        return true
    }

    /// The plain count of weaving placements (analyze amendment U4): every full value vector of the domain sizes in
    /// odometer order whose `state(_:values:)` exists, is legal (``isLegal(_:_:)``) and whose plain judgement is
    /// "woven". Small levels only (at most ``plainLimit`` vectors).
    static func plainCount(_ level: Level) -> Int {
        precondition(isSmall(level), "\(level.id): too many placements for the plain count")
        let sizes: [Int] = Field.domainSizes(level)
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        var count: Int = 0
        while true {
            if let state = Field.state(level, values: values), isLegal(level, state),
               F.plainJudge(level, state) == "woven" {
                count += 1
            }
            var position: Int = sizes.count - 1
            while position >= 0 && values[position] + 1 >= sizes[position] {
                values[position] = 0
                position -= 1
            }
            if position < 0 { break }
            values[position] += 1
        }
        return count
    }

    /// The plain breadth-first walk of `level` from its start (``WeaverFixtures/plainDepths(_:)``): the fewest steps
    /// to a state whose plain judgement is "woven" (nil when none is reachable) and the reachable count. Meant for
    /// levels of at most a few tens of thousands of reachable states (r03-g18-duo has 34,560).
    static func plainNearest(_ level: Level) -> (depth: Int?, reachable: Int) {
        let depths: [WeaveState: Int] = F.plainDepths(level)
        var best: Int? = nil
        for (state, depth) in depths where F.plainJudge(level, state) == "woven" {
            if best == nil || depth < (best ?? 0) { best = depth }
        }
        return (best, depths.count)
    }

    // MARK: Moves and texts

    /// Source `source` stepped along the axis of raw value `axis` (0 … 5: +x, +y, +z, −x, −y, −z); traps on another.
    static func step(_ source: Int, _ axis: Int) -> WeaveMove {
        guard let direction = LatticeAxis(rawValue: axis) else { preconditionFailure("axis \(axis)") }
        return .move(source: source, axis: direction)
    }

    /// The phase dial of source `source` turned by `direction` (+1 or −1); traps on any other direction.
    static func turn(_ source: Int, _ direction: Int) -> WeaveMove {
        guard let dial = DialTurn(control: source, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return .turn(dial)
    }

    /// The model's text of a move: "s<k> " and the axis letter (x y z X Y Z) or "+1" / "-1".
    static func text(_ move: WeaveMove) -> String {
        switch move {
        case let .move(source, axis):
            return "s" + String(source) + " " + axisLetters[axis.rawValue]
        case let .turn(dial):
            return "s" + String(dial.control) + " " + (dial.direction == 1 ? "+1" : "-1")
        }
    }

    /// The texts of `moves`, in order.
    static func texts(_ moves: [WeaveMove]) -> [String] {
        var result: [String] = []
        for move in moves { result.append(text(move)) }
        return result
    }

    /// The contrast as "<move> <judgement>" (for example "s0 x unwoven:0,1,2:"); nil for none.
    static func contrastText(_ contrast: WeaveContrast?) -> String? {
        guard let contrast else { return nil }
        return text(contrast.move) + " " + contrast.reason.canonicalText
    }

    /// `count` copies of `text`, for runs of equal moves in the notes.
    static func run(_ text: String, _ count: Int) -> [String] {
        Array(repeating: text, count: count)
    }

    /// The state `WavefrontWeaverPuzzle.apply` reaches from the level's start by `moves`, nil at the first refusal.
    static func replay(_ level: Level, _ moves: [WeaveMove]) -> WeaveState? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: WeaveState = level.startState
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Result access

    /// The result kind: "solved", "trivial", "stranded", "unsolvable" or "undecided".
    static func kind(_ result: WeaveSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .stranded: return "stranded"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: WeaveSolverResult) -> WeaveWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .stranded, .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: WeaveSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .stranded(_, _, _, let certificate), .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: WeaveSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .stranded(_, _, let work, _), .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    // MARK: The model's notes

    /// A note with a witness.
    static func solvedNote(_ id: String, kind: String = "solved", moves: [String], target: WeaveState,
                           solutions: Int, searchWork: Int, states: Int, entries: Int, contrast: String,
                           flag: Bool = false) -> WeaveNote {
        WeaveNote(id: id, kind: kind, moves: moves, target: target, solutions: solutions, searchWork: searchWork,
                  states: states, entries: entries, contrast: contrast, flag: flag)
    }

    /// A note without a witness (unsolvable): `work` enumeration nodes.
    static func unsolvableNote(_ id: String, work: Int, entries: Int) -> WeaveNote {
        WeaveNote(id: id, kind: "unsolvable", moves: [], target: nil, solutions: 0, searchWork: work, states: 0,
                  entries: entries, contrast: nil, flag: false)
    }

    /// The model's notes on every level of ``levels()``, in that order (spec §Model predictions, §Counterexamples,
    /// research S7; re-run by agent A on 2026-12-25).
    static func notes() -> [WeaveNote] {
        var n: [WeaveNote] = []
        let one: String = "s0 +1 unwoven:0:"
        let lineMoves: [String] = run("s0 +1", 4)
        let lineTarget: WeaveState = F.state([[0, 0, 0]], [4])
        let wrapTarget: WeaveState = F.state([[0, 0, 0]], [11])
        // The ten R03-G18-01 fixtures (spec §Model predictions).
        n.append(solvedNote("r03-g18-fx-small", moves: ["s1 y", "s1 y", "s1 +1", "s1 +1"], target: F.fxSolution,
                            solutions: 1, searchWork: 253, states: 227, entries: 233, contrast: "s0 x unwoven:0,1,2:"))
        n.append(unsolvableNote("r03-g18-cx-parity", work: 40, entries: 36))
        n.append(solvedNote("r03-g18-cx-coherence", moves: ["s1 -1"],
                            target: F.state([[0, 0, 0], [2, 0, 0]], [11, 11]), solutions: 1, searchWork: 25, states: 5,
                            entries: 23, contrast: one))
        n.append(solvedNote("r03-g18-cx-wrap", moves: ["s0 -1"], target: wrapTarget, solutions: 1, searchWork: 13,
                            states: 3, entries: 12, contrast: one))
        n.append(solvedNote("r03-g18-line", moves: lineMoves, target: lineTarget, solutions: 1, searchWork: 13,
                            states: 8, entries: 12, contrast: one))
        n.append(unsolvableNote("r03-g18-tall", work: 5, entries: 4))
        n.append(unsolvableNote("r03-g18-slab", work: 157, entries: 144))
        n.append(solvedNote("r03-g18-duo", moves: ["s0 y", "s0 +1", "s0 +1", "s0 +1", "s1 X", "s1 Z", "s1 +1"],
                            target: F.state([[0, 1, 0], [1, 2, 0]], [8, 8]), solutions: 14, searchWork: 1_405,
                            states: 3_512, entries: 1_291, contrast: "s0 x unwoven:0,1:"))
        n.append(unsolvableNote("r03-g18-cube", work: 13, entries: 12))
        n.append(solvedNote("r03-g18-line-long", moves: lineMoves, target: lineTarget, solutions: 1, searchWork: 13,
                            states: 8, entries: 12, contrast: one))
        // The counterexamples (spec §Counterexamples 1 … 3).
        n.append(WeaveNote(id: "r03-g18-cx-strand", kind: "stranded", moves: [], target: nil, solutions: 1,
                           searchWork: 4, states: 1, entries: 3, contrast: nil, flag: false))
        n.append(solvedNote("r03-g18-cx-flag", moves: ["s0 -1"], target: wrapTarget, solutions: 1, searchWork: 13,
                            states: 3, entries: 12, contrast: one, flag: true))
        n.append(solvedNote("r03-g18-cx-tight", moves: lineMoves, target: lineTarget, solutions: 1, searchWork: 13,
                            states: 8, entries: 12, contrast: one))
        // The seeded levels (research S7).
        n.append(unsolvableNote(sfID(1), work: 13, entries: 12))
        let sf02: [String] = ["s0 X", "s0 -1", "s0 -1", "s0 -1", "s0 -1", "s1 +1", "s1 +1", "s1 +1", "s1 +1", "s1 +1"]
        n.append(solvedNote(sfID(2), moves: sf02,
                            target: F.state([[1, 1, 1], [1, 1, 0]], [0, 11]), solutions: 11, searchWork: 301,
                            states: 1_231, entries: 276, contrast: "s0 x unwoven:0:"))
        n.append(unsolvableNote(sfID(3), work: 157, entries: 144))
        n.append(unsolvableNote(sfID(4), work: 105, entries: 96))
        n.append(unsolvableNote(sfID(5), work: 157, entries: 144))
        n.append(unsolvableNote(sfID(6), work: 13, entries: 12))
        n.append(solvedNote(sfID(7), moves: ["s0 z"], target: F.state([[2, 0, 1]], [0]), solutions: 12,
                            searchWork: 157, states: 3, entries: 144, contrast: "s0 y unwoven:0:"))
        n.append(unsolvableNote(sfID(8), work: 53, entries: 48))
        n.append(unsolvableNote(sfID(9), work: 13, entries: 12))
        n.append(unsolvableNote(sfID(10), work: 7, entries: 6))
        n.append(solvedNote(sfID(11), moves: ["s0 y", "s0 X", "s0 -1", "s0 -1", "s0 -1"],
                            target: F.state([[0, 1, 0]], [0]), solutions: 6, searchWork: 105, states: 42, entries: 96,
                            contrast: "s0 x unwoven:0:"))
        n.append(solvedNote(sfID(12), moves: ["s0 +1", "s0 +1", "s0 +1", "s1 +1"],
                            target: F.state([[0, 2, 0], [0, 1, 0]], [0, 6]), solutions: 1, searchWork: 25,
                            states: 27, entries: 23, contrast: one))
        n.append(solvedNote(sfID(13), moves: ["s0 -1"], target: F.state([[2, 1, 0]], [0]), solutions: 3,
                            searchWork: 79, states: 5, entries: 72, contrast: "s0 X unwoven:0:"))
        n.append(solvedNote(sfID(14), moves: ["s0 y", "s0 +1"], target: F.state([[1, 2, 0]], [6]), solutions: 9,
                            searchWork: 118, states: 13, entries: 108, contrast: "s0 x unwoven:0:"))
        n.append(solvedNote(sfID(15), moves: ["s0 x"], target: F.state([[1, 1, 0]], [9]), solutions: 2,
                            searchWork: 5, states: 2, entries: 4, contrast: "s0 X unwoven:0:"))
        n.append(solvedNote(sfID(16), moves: ["s0 y", "s0 -1"], target: F.state([[1, 1, 0]], [6]), solutions: 6,
                            searchWork: 105, states: 9, entries: 96, contrast: "s0 z unwoven:0,1:0"))
        n.append(solvedNote(sfID(17), moves: run("s0 -1", 2), target: F.state([[0, 0, 0]], [6]), solutions: 1,
                            searchWork: 13, states: 5, entries: 12, contrast: "s0 +1 unwoven:0,1:"))
        n.append(solvedNote(sfID(18), moves: run("s0 +1", 4), target: F.state([[2, 0, 1]], [10]), solutions: 1,
                            searchWork: 13, states: 8, entries: 12, contrast: "s0 +1 unwoven:0,1:"))
        n.append(solvedNote(sfID(19), moves: run("s0 -1", 4), target: F.state([[0, 1, 1]], [9]), solutions: 1,
                            searchWork: 13, states: 9, entries: 12, contrast: one))
        n.append(solvedNote(sfID(20), moves: run("s0 -1", 2), target: F.state([[0, 0, 1]], [8]), solutions: 1,
                            searchWork: 13, states: 5, entries: 12, contrast: one))
        return n
    }
}

/// The Wavefront Weaver solver against the independent model's notes, the plain enumeration and breadth-first
/// oracles, the counterexamples, the board rule, the budget, the refusals and the impossibility flag
/// (T-R03G1802-003).
@Suite struct WavefrontWeaverSolverTests {
    typealias Level = WavefrontWeaverLevel
    typealias Solver = WavefrontWeaverSolver
    typealias Field = WavefrontWeaverField
    typealias Puzzle = WavefrontWeaverPuzzle
    typealias F = WeaverFixtures
    typealias X = WeaveSolverFixtures

    // MARK: Helpers

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: WeaveState?, budget: Int) -> WeaveSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// Checks one level's default solve against one model note: kind, work, certificate size, domain sizes and
    /// solutions, and for a witness its moves, target, counts, contrast and flag; for a stranded result its counts.
    static func check(_ level: Level, _ note: WeaveNote) throws {
        #expect(level.id == note.id)
        let result: WeaveSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == note.kind, "\(note.id)")
        #expect(X.work(result) == note.work, "\(note.id)")
        let proof: ProductRefutation? = X.certificate(result)
        #expect(proof?.entries.count == note.entries, "\(note.id)")
        #expect(proof?.domainSizes == Field.domainSizes(level), "\(note.id)")
        #expect(proof?.solutions.count == note.solutions, "\(note.id)")
        if case let .stranded(solutionCount, reachable, _, _) = result {
            #expect(solutionCount == note.solutions, "\(note.id)")
            #expect(reachable == note.states, "\(note.id)")
        }
        guard let w = X.witness(result) else {
            #expect(note.target == nil && note.moves.isEmpty && note.contrast == nil, "\(note.id)")
            return
        }
        #expect(X.texts(w.moves) == note.moves, "\(note.id)")
        #expect(w.moveCount == note.moves.count, "\(note.id)")
        #expect(w.target == note.target, "\(note.id)")
        #expect(w.solutionCount == note.solutions, "\(note.id)")
        #expect(w.isUnique == (note.solutions == 1), "\(note.id)")
        #expect(w.searchWork == note.searchWork, "\(note.id)")
        #expect(w.states == note.states, "\(note.id)")
        #expect(w.work == note.work, "\(note.id)")
        #expect(w.certificate == proof, "\(note.id)")
        #expect(X.contrastText(w.contrast) == note.contrast, "\(note.id)")
        #expect(w.contradictsFlag == note.flag, "\(note.id)")
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
        #expect(WeaveSolverError.budget(0).reasonCode == "r3-g18.solver")
        #expect(WeaveSolverError.start("board").reasonCode == "r3-g18.solver")
    }

    @Test func levelsCoverTheTask() throws {
        let levels: [Level] = try X.levels()
        #expect(levels.count == 33)
        var ids: [String] = []
        for level in levels { ids.append(level.id) }
        var expected: [String] = F.ids
        expected.append("r03-g18-cx-strand")
        expected.append("r03-g18-cx-flag")
        expected.append("r03-g18-cx-tight")
        expected.append(contentsOf: X.sfIDs)
        #expect(ids == expected)
        #expect(Set(ids).count == ids.count)
        let notes: [WeaveNote] = X.notes()
        #expect(notes.count == levels.count)
        for index in 0..<min(notes.count, levels.count) { #expect(notes[index].id == levels[index].id) }
        // Every level but r03-g18-cube is small (SC-R03G1802-002); cube has 589,824 placements.
        let small: [Level] = try X.smallLevels()
        #expect(small.count == 32)
        #expect(X.placements(try F.cube()) == X.plainLimit + 1)
        #expect(X.placements(try F.duo()) == 46_656)
        #expect(X.placements(try F.fxSmall()) == 3_888)
        // Research S7: every seeded level at most 1,728 placements, budget 30; 8 unsolvable, 5 unique, 7 several.
        var unsolvable: Int = 0
        var unique: Int = 0
        var several: Int = 0
        for note in notes where note.id.hasPrefix("r03-g18-sf-") {
            if note.solutions == 0 { unsolvable += 1 } else if note.solutions == 1 { unique += 1 } else { several += 1 }
        }
        #expect(unsolvable == 8)
        #expect(unique == 5)
        #expect(several == 7)
        for level in try X.seeded() {
            #expect(X.placements(level) <= 1_728, "\(level.id)")
            #expect(level.budget == 30, "\(level.id)")
            #expect(!level.certifiedImpossible, "\(level.id)")
        }
    }

    // MARK: The board rule (FR-R03G1802-007)

    @Test func boardRuleAcceptsEveryReachableStateOfFxSmall() throws {
        let level: Level = try F.fxSmall()
        let puzzle: Puzzle = Puzzle(level: level)
        #expect(puzzle.isBoard(level.startState))
        #expect(puzzle.isBoard(F.fxSolution))
        let reachable: [WeaveState] = F.plainReachable(level, limit: 4_096) ?? []
        #expect(reachable.count == 3_264)
        var refused: Int = 0
        for state in reachable where !puzzle.isBoard(state) { refused += 1 }
        #expect(refused == 0)
        // A board need not be reachable: s0 moved and s1 turned anywhere free.
        #expect(puzzle.isBoard(F.state([[1, 1, 0], [2, 2, 1]], [4, 3])))
    }

    @Test func boardRuleRefusesEveryBrokenRule() throws {
        let level: Level = try F.fxSmall()
        let puzzle: Puzzle = Puzzle(level: level)
        // fx-small: s0 at (0, 0, 1) phase 4, movable, locked; s1 at (2, 0, 0) phase 10, free; rock (0, 1, 1).
        let refused: [WeaveState] = [
            F.state([[0, 0, 1]], [4, 10]),
            F.state([[0, 0, 1], [2, 0, 0]], [4]),
            F.state([[0, 0, 1], [2, 0, 0], [1, 1, 0]], [4, 10, 0]),
            F.state([[0, 0, 1], [3, 0, 0]], [4, 10]),
            F.state([[0, 0, 2], [2, 0, 0]], [4, 10]),
            F.state([[0, 0, 1], [2, -1, 0]], [4, 10]),
            F.state([[0, 0, 1], [2, 0]], [4, 10]),
            F.state([[0, 1, 1], [2, 0, 0]], [4, 10]),
            F.state([[2, 0, 0], [2, 0, 0]], [4, 10]),
            F.state([[0, 0, 1], [2, 0, 0]], [4, -1]),
            F.state([[0, 0, 1], [2, 0, 0]], [4, 12]),
            F.state([[0, 0, 1], [2, 0, 0]], [5, 10]),
        ]
        for index in 0..<refused.count { #expect(!puzzle.isBoard(refused[index]), "probe \(index)") }
        // An anchored source moved: r03-g18-line (s0 anchored, tunable) and r03-g18-cx-coherence (both anchored).
        let line: Level = try F.line()
        #expect(!Puzzle(level: line).isBoard(F.state([[1, 0, 0]], [0])))
        #expect(Puzzle(level: line).isBoard(F.state([[0, 0, 0]], [7])))
        let coherence: Level = try F.cxCoherence()
        #expect(!Puzzle(level: coherence).isBoard(F.state([[0, 0, 0], [1, 0, 0]], [11, 0])))
        #expect(Puzzle(level: coherence).isBoard(F.state([[0, 0, 0], [2, 0, 0]], [3, 9])))
    }

    // MARK: The model's table and the oracles (SC-R03G1802-001, -002)

    @Test func everyLevelGivesTheModelNotes() throws {
        let levels: [Level] = try X.levels()
        let notes: [WeaveNote] = X.notes()
        #expect(levels.count == notes.count)
        for index in 0..<min(levels.count, notes.count) { try Self.check(levels[index], notes[index]) }
    }

    @Test func solutionCountEqualsThePlainCountOnEverySmallLevel() throws {
        var checked: Int = 0
        for level in try X.smallLevels() {
            let result: WeaveSolverResult = try Solver.solve(level)
            let plain: Int = X.plainCount(level)
            switch result {
            case .solved(let w), .trivial(let w):
                #expect(w.solutionCount == plain, "\(level.id)")
                #expect(w.certificate?.solutions.count == plain, "\(level.id)")
            case let .stranded(solutionCount, _, _, certificate):
                #expect(solutionCount == plain, "\(level.id)")
                #expect(certificate?.solutions.count == plain, "\(level.id)")
            case let .unsolvable(_, certificate):
                #expect(plain == 0, "\(level.id)")
                #expect(certificate?.solutions.count == 0, "\(level.id)")
            case .undecided:
                Issue.record("\(level.id): undecided at the default budget")
            }
            checked += 1
        }
        #expect(checked == 32)
        // Spot values of spec §Model predictions: duo 14, fx-small 1, slab and tall 0.
        #expect(X.plainCount(try F.duo()) == 14)
        #expect(X.plainCount(try F.fxSmall()) == 1)
        #expect(X.plainCount(try F.slab()) == 0)
        #expect(X.plainCount(try F.tall()) == 0)
    }

    @Test func moveCountEqualsThePlainBreadthFirstDepth() throws {
        // Every level but cube (no witness; too many reachable states for the plain walk).
        for level in try X.smallLevels() {
            let result: WeaveSolverResult = try Solver.solve(level)
            let plain: (depth: Int?, reachable: Int) = X.plainNearest(level)
            if let w = X.witness(result) {
                #expect(plain.depth == w.moveCount, "\(level.id)")
                #expect(w.states <= plain.reachable, "\(level.id)")
            } else {
                #expect(plain.depth == nil, "\(level.id)")
            }
            if case let .stranded(_, reachable, _, _) = result {
                #expect(reachable == plain.reachable, "\(level.id)")
            }
        }
    }

    @Test func witnessMovesAreAcceptedOneByOneAndEndAtAWovenTarget() throws {
        var witnesses: Int = 0
        for level in try X.levels() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            var state: WeaveState = level.startState
            var accepted: Int = 0
            for move in w.moves {
                #expect(puzzle.moves(in: state).contains(move), "\(level.id) move \(accepted)")
                guard let next = puzzle.apply(move, to: state) else { break }
                state = next
                accepted += 1
            }
            #expect(accepted == w.moves.count, "\(level.id)")
            #expect(state == w.target, "\(level.id)")
            #expect(X.replay(level, w.moves) == w.target, "\(level.id)")
            #expect(Field.physicalJudge(level, w.target) == .woven, "\(level.id)")
            #expect(F.plainJudge(level, w.target) == "woven", "\(level.id)")
            #expect(puzzle.isBoard(w.target), "\(level.id)")
            #expect(w.states >= 1, "\(level.id)")
            witnesses += 1
        }
        // 6 fixtures (fx-small, cx-coherence, cx-wrap, line, duo, line-long), cx-flag and cx-tight, 12 seeded levels.
        #expect(witnesses == 20)
    }

    @Test func contrastIsTheFirstListedMoveAndUnweaves() throws {
        for level in try X.levels() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            let listed: [WeaveMove] = puzzle.moves(in: w.target)
            guard let contrast = w.contrast else {
                #expect(listed.isEmpty, "\(level.id)")
                continue
            }
            #expect(listed.first == contrast.move, "\(level.id)")
            guard let moved = puzzle.apply(contrast.move, to: w.target) else {
                Issue.record("\(level.id): contrast move refused")
                continue
            }
            #expect(Field.physicalJudge(level, moved) == contrast.reason, "\(level.id)")
            #expect(contrast.reason != .woven, "\(level.id)")
            #expect(F.plainJudge(level, moved) == contrast.reason.canonicalText, "\(level.id)")
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in [try F.fxSmall(), try F.duo(), try X.seeded()[1], try X.cxStrand()] {
            let first: WeaveSolverResult = try Solver.solve(level)
            let second: WeaveSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Acceptance scenarios (User Story 1)

    @Test func acceptanceScenarioFxSmall() throws {
        let level: Level = try F.fxSmall()
        let result: WeaveSolverResult = try Solver.solve(level)
        guard case let .solved(w) = result else {
            Issue.record("fx-small: \(X.kind(result))")
            return
        }
        let expected: [WeaveMove] = [X.step(1, 1), X.step(1, 1), X.turn(1, 1), X.turn(1, 1)]
        #expect(w.moves == expected)
        #expect(w.target == F.fxSolution)
        #expect(w.target.line == "0,0,1p4;2,2,0p0")
        #expect(w.solutionCount == 1)
        #expect(w.isUnique)
        #expect(w.searchWork == 253)
        #expect(w.states == 227)
        #expect(w.work == 480)
        #expect(w.certificate?.entries.count == 233)
        #expect(w.contrast == WeaveContrast(move: X.step(0, 0), reason: .unwoven(missing: [0, 1, 2], burning: [])))
        #expect(!w.contradictsFlag)
    }

    @Test func acceptanceScenarioLineAndDuo() throws {
        let line: WeaveWitness? = X.witness(try Solver.solve(try F.line()))
        #expect(line?.moves == [X.turn(0, 1), X.turn(0, 1), X.turn(0, 1), X.turn(0, 1)])
        #expect(line?.target == F.state([[0, 0, 0]], [4]))
        let duo: WeaveWitness? = X.witness(try Solver.solve(try F.duo()))
        let duoMoves: [WeaveMove] = [X.step(0, 1), X.turn(0, 1), X.turn(0, 1), X.turn(0, 1), X.step(1, 3),
                                     X.step(1, 5), X.turn(1, 1)]
        #expect(duo?.moves == duoMoves)
        #expect(duo?.moveCount == 7)
        #expect(duo?.solutionCount == 14)
        #expect(duo?.isUnique == false)
        #expect(duo?.target == F.state([[0, 1, 0], [1, 2, 0]], [8, 8]))
    }

    // MARK: Counterexamples (SC-R03G1802-008)

    @Test func strandedPlacementIsNeitherSolvedNorImpossible() throws {
        let level: Level = try X.cxStrand()
        let result: WeaveSolverResult = try Solver.solve(level)
        guard case let .stranded(solutionCount, reachable, work, certificate) = result else {
            Issue.record("cx-strand: \(X.kind(result))")
            return
        }
        #expect(solutionCount == 1)
        #expect(reachable == 1)
        #expect(work == 5)
        #expect(certificate?.entries.count == 3)
        #expect(certificate?.domainSizes == [3])
        #expect(certificate?.solutions == [[2]])
        #expect(X.plainCount(level) == 1)
        #expect(Puzzle(level: level).moves(in: level.startState).isEmpty)
        // The enumeration alone needs 4 nodes; the walk needs 1 more.
        #expect(try Solver.solve(level, budget: 4) == .undecided(work: 4))
        #expect(try Solver.solve(level, budget: 5) == result)
    }

    @Test func dishonestFlagIsContradicted() throws {
        let level: Level = try X.cxFlag()
        #expect(level.certifiedImpossible)
        #expect(Field.judge(level, level.startState) == .impossible)
        let result: WeaveSolverResult = try Solver.solve(level)
        guard case let .solved(w) = result else {
            Issue.record("cx-flag: \(X.kind(result))")
            return
        }
        #expect(w.moves == [X.turn(0, -1)])
        #expect(w.target == F.state([[0, 0, 0]], [11]))
        #expect(w.contradictsFlag)
        // The same data without the flag (cx-wrap) gives the same witness with the flag false.
        let wrap: WeaveWitness? = X.witness(try Solver.solve(try F.cxWrap()))
        #expect(wrap?.moves == w.moves)
        #expect(wrap?.target == w.target)
        #expect(wrap?.contradictsFlag == false)
    }

    @Test func tightWitnessExceedsItsLevelBudget() throws {
        let level: Level = try X.cxTight()
        #expect(level.budget == 3)
        let result: WeaveSolverResult = try Solver.solve(level)
        guard case let .solved(w) = result else {
            Issue.record("cx-tight: \(X.kind(result))")
            return
        }
        // The solver reports the 4-turn witness; it does not fit the level's 3 steps (the replay checker refuses it).
        #expect(w.moves == [X.turn(0, 1), X.turn(0, 1), X.turn(0, 1), X.turn(0, 1)])
        #expect(w.moveCount > level.budget)
        #expect(X.witness(try Solver.solve(try F.line()))?.moves == w.moves)
    }

    // MARK: Budget (SC-R03G1802-003, User Story 2)

    @Test func budgetBoundariesOfFxSmall() throws {
        // fx-small: 253 enumeration nodes, then 227 discovered states (480 in all).
        let level: Level = try F.fxSmall()
        for budget in [1, 100, 253, 254, 479] {
            #expect(try Solver.solve(level, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        let atNeed: WeaveSolverResult = try Solver.solve(level, budget: 480)
        let full: WeaveSolverResult = try Solver.solve(level)
        #expect(X.kind(atNeed) == "solved")
        #expect(X.work(atNeed) == 480)
        #expect(atNeed == full)
        #expect(try Solver.solve(level, budget: 481) == full)
    }

    @Test func budgetBoundariesOfOtherLevels() throws {
        // cx-parity: 40 enumeration nodes, no walk. duo: 1,405 nodes and 3,512 states (4,917 in all).
        let parity: Level = try F.cxParity()
        #expect(try Solver.solve(parity, budget: 39) == .undecided(work: 39))
        #expect(X.kind(try Solver.solve(parity, budget: 40)) == "unsolvable")
        #expect(X.work(try Solver.solve(parity, budget: 40)) == 40)
        let duo: Level = try F.duo()
        #expect(try Solver.solve(duo, budget: 1_405) == .undecided(work: 1_405))
        #expect(try Solver.solve(duo, budget: 4_916) == .undecided(work: 4_916))
        let atNeed: WeaveSolverResult = try Solver.solve(duo, budget: 4_917)
        let full: WeaveSolverResult = try Solver.solve(duo)
        #expect(X.kind(atNeed) == "solved")
        #expect(atNeed == full)
    }

    @Test func wovenStartIsTrivial() throws {
        let level: Level = try F.fxSmall()
        let result: WeaveSolverResult = try Solver.solve(level, start: F.fxSolution)
        guard case let .trivial(w) = result else {
            Issue.record("fx-small from its solution: \(X.kind(result))")
            return
        }
        #expect(w.moves.isEmpty)
        #expect(w.moveCount == 0)
        #expect(w.target == F.fxSolution)
        #expect(w.states == 1)
        #expect(w.searchWork == 253)
        #expect(w.work == 254)
        #expect(w.solutionCount == 1)
        #expect(w.certificate?.entries.count == 233)
        #expect(X.contrastText(w.contrast) == "s0 x unwoven:0,1,2:")
        #expect(!w.contradictsFlag)
        // The trivial result needs the enumeration and the one start state.
        #expect(try Solver.solve(level, start: F.fxSolution, budget: 253) == .undecided(work: 253))
        #expect(try Solver.solve(level, start: F.fxSolution, budget: 254) == result)
    }

    // MARK: Refusals (FR-R03G1802-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let level: Level = try F.fxSmall()
        let short: WeaveState = F.state([[0, 0, 1]], [4])
        let outside: WeaveState = F.state([[0, 0, 1], [3, 0, 0]], [4, 10])
        let rock: WeaveState = F.state([[0, 1, 1], [2, 0, 0]], [4, 10])
        let wide: WeaveState = F.state([[0, 0, 1], [2, 0, 0]], [4, 12])
        let line: Level = try F.line()
        let anchoredMoved: WeaveState = F.state([[1, 0, 0]], [0])
        #expect(Self.refusal(level, start: nil, budget: 0) == .budget(0))
        #expect(Self.refusal(level, start: nil, budget: -1) == .budget(-1))
        #expect(Self.refusal(level, start: nil, budget: 100_000_001) == .budget(100_000_001))
        #expect(Self.refusal(level, start: short, budget: Solver.defaultBudget) == .start("board"))
        #expect(Self.refusal(level, start: outside, budget: Solver.defaultBudget) == .start("board"))
        #expect(Self.refusal(level, start: rock, budget: Solver.defaultBudget) == .start("board"))
        #expect(Self.refusal(level, start: wide, budget: Solver.defaultBudget) == .start("board"))
        #expect(Self.refusal(line, start: anchoredMoved, budget: Solver.defaultBudget) == .start("board"))
        // The budget is checked first when both are wrong.
        #expect(Self.refusal(line, start: anchoredMoved, budget: 0) == .budget(0))
        #expect(Self.refusal(level, start: short, budget: 100_000_001) == .budget(100_000_001))
        var refusals: [WeaveSolverError] = []
        for budget in [0, -1, 100_000_001] {
            if let error = Self.refusal(level, start: nil, budget: budget) { refusals.append(error) }
        }
        for start in [short, outside, rock, wide] {
            if let error = Self.refusal(level, start: start, budget: Solver.defaultBudget) { refusals.append(error) }
        }
        if let error = Self.refusal(line, start: anchoredMoved, budget: Solver.defaultBudget) {
            refusals.append(error)
        }
        #expect(refusals.count == 8)
        for error in refusals { #expect(error.reasonCode == "r3-g18.solver") }
        // The ends of the range are accepted.
        #expect(Self.refusal(level, start: nil, budget: 1) == nil)
        #expect(Self.refusal(line, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(level, start: F.fxSolution, budget: 1) == nil)
    }

    // MARK: The impossibility flag

    @Test func flagContradictionOnlyOnFlaggedLevels() throws {
        // contradictsFlag is false for every witness of a level not flagged certifiedImpossible and true for the
        // witness of the flagged, solvable cx-flag; the other flagged levels (cx-parity, tall, slab, cube) have none.
        var flagged: [String] = []
        for level in try X.levels() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            if !level.certifiedImpossible { #expect(!w.contradictsFlag, "\(level.id)") }
            if w.contradictsFlag { flagged.append(level.id) }
        }
        #expect(flagged == ["r03-g18-cx-flag"])
    }

    // MARK: The packed puzzle (clarify Q2)

    @Test func packedPuzzleMatchesThePuzzleOnEveryReachableStateOfFxSmall() throws {
        let level: Level = try F.fxSmall()
        let puzzle: Puzzle = Puzzle(level: level)
        let packed: PackedWeavePuzzle = PackedWeavePuzzle(level: level)
        #expect(packed.rulesID != puzzle.rulesID)
        let reachable: [WeaveState] = F.plainReachable(level, limit: 4_096) ?? []
        #expect(reachable.count == 3_264)
        var codes: Set<UInt64> = []
        for state in reachable {
            guard let code = packed.code(state) else {
                Issue.record("\(state.line) does not pack")
                continue
            }
            codes.insert(code)
            #expect(code < (UInt64(1) << 20), "\(state.line)")
            #expect(packed.state(code) == state, "\(state.line)")
            let moves: [WeaveMove] = packed.moves(in: code)
            #expect(moves == puzzle.moves(in: state), "\(state.line)")
            for move in moves {
                let expected: WeaveState? = puzzle.apply(move, to: state)
                var actual: WeaveState? = nil
                if let next = packed.apply(move, to: code) { actual = packed.state(next) }
                #expect(actual == expected, "\(state.line) \(X.text(move))")
            }
            #expect(packed.isSolved(code) == puzzle.isSolved(state), "\(state.line)")
        }
        #expect(codes.count == 3_264)
        // A refused move is refused packed too: s0 is locked, and (0, 1, 1) holds a rock.
        if let start = packed.code(level.startState) {
            #expect(packed.apply(X.turn(0, 1), to: start) == nil)
            #expect(packed.apply(X.step(0, 1), to: start) == nil)
        } else {
            Issue.record("the start does not pack")
        }
    }

    @Test func packedCodesOfMalformedStatesAreNilAndTheCubeFits() throws {
        let level: Level = try F.fxSmall()
        let packed: PackedWeavePuzzle = PackedWeavePuzzle(level: level)
        #expect(packed.code(F.state([[0, 0, 1]], [4, 10])) == nil)
        #expect(packed.code(F.state([[0, 0, 1], [2, 0, 0]], [4])) == nil)
        #expect(packed.code(F.state([[0, 0, 1], [3, 0, 0]], [4, 10])) == nil)
        #expect(packed.code(F.state([[0, 0, 1], [2, 0, 0]], [4, 12])) == nil)
        #expect(packed.code(F.state([[0, 0, 1], [2, 0, 0]], [-1, 10])) == nil)
        // The cube: 4 sources on 64 cells, 40 bits; its last cell (3, 3, 3) is index 63.
        let cube: Level = try F.cube()
        let wide: PackedWeavePuzzle = PackedWeavePuzzle(level: cube)
        let start: WeaveState = cube.startState
        guard let code = wide.code(start) else {
            Issue.record("the cube's start does not pack")
            return
        }
        #expect(code < (UInt64(1) << 40))
        #expect(wide.state(code) == start)
        #expect((code >> 10) & 0x3F == 63)
        #expect(wide.moves(in: code) == Puzzle(level: cube).moves(in: start))
    }
}
