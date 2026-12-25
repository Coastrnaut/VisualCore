// PhotonOrchardSolverTests — feature R03-G17-02 T-R03G1702-003 (agent A) (FR-R03G1702-001 … 008, 011;
// SC-R03G1702-001 … 003, 008; clarifications of the specify and clarify sessions; spec §Model predictions,
// §Counterexamples 1 … 3, Edge Cases; research S2, S4, S6, S7, S8, S9; contracts/photon-orchard-solver.md). The solver
// against one in-test brute force (`PhotonSolverFixtures.brute`) over every setting of the turnable prisms
// (`OrchardFixtures.allSettings`, odometer order with the first turnable prism slowest), judged with R03-G17-01's
// independent plain judgement only (`OrchardFixtures.plainJudge == "solved"`, the physical judgement written without
// the kernel) and costed by Σ ring distance min(d, 6 − d) per turnable prism, ties by the changed prisms, then by the
// first direction vector met (odometer order). Every R03-G17-01 fixture, the model levels of this feature
// (r03-g17-cx-flag, -cx-tight, -cx-spare, -cx-still) and the 20 seeded small levels r03-g17-sf-01 … 20 give the same
// result kind, target, move count, changed entries and solution count; the move count also equals a breadth-first
// count over `PhotonOrchardPuzzle.moves(in:)` / `apply`; the turns run prism by prism in prism order, each prism by its
// ring plan (+1 on the tie at 3), and are accepted one by one by `PhotonOrchardPuzzle.apply` from the start, ending at
// the target. `isBoard` accepts every start and every brute-forced setting and refuses a moved pinned prism, a
// direction of −1 or 6 and a wrong direction count; budgets below the need give `undecided(work: budget)`; a solving
// start gives `trivial` with 0 turns; refusals carry "r3-g17.solver", the budget checked first; `contradictsFlag` is
// true exactly for a witness on a `certifiedImpossible` level.
//
// Expected values: the §Model predictions table (verdict, turns, solutions, work, certificate entries with the dead
// ends per constraint, target, turns and contrast) for the ten fixed levels, §Counterexamples 1 … 3 (r03-g17-cx-loop,
// -cx-flag, -cx-spare, -cx-still from its start and from its solving start +x), Edge Cases (r03-g17-cx-tight) and
// research S7's 20 seeded levels (seed 1702: verdict, moves, solutions, work, certificate entries) come from the
// independent model of the R03-G17-01 rules and the shared search (lead scripts g1702: model.py, solver.py, cx2.py,
// gen.py, sf.py, 2026-12-25). The seeded levels' literals were printed from sf.py's levels (identical to research S7's
// table); their changed entries, dead ends per constraint [0 lost, 1 wrong hue, 2 dark], targets, turns and contrasts
// were read from the same model's `search` (agent A, 2026-12-25), which agrees with every value of research S7's
// table. Every other expectation is derived from the brute force or the breadth-first count. Every level is at most
// 1,296 settings (`cube`, `sf-05`, `sf-07`, `sf-11`, `sf-14`, `sf-17`; research S8); each level is enumerated once per
// test process. Explicit types, plain loops, fixed values; no random source, no clock.
//
// Names the replay tests (PhotonOrchardReplayTests) may use, all in ``PhotonSolverFixtures`` (typealias X there), with
// ``PhotonBrute`` at the top level:
// - levels `cxFlag()`, `cxTight()`, `cxSpare()`, `cxStill()`, `cxStillSolvingStart`, `seeded()` (r03-g17-sf-01 … 20
//   in order), `sfIDs`, `small()` (`OrchardFixtures.fixtures()` + cx-flag + cx-tight + cx-spare + cx-still + seeded:
//   34 levels);
// - brute force `ring`, `ringCost(_:_:)`, `forward(_:_:)`, `cost(from:to:)`, `values(_:_:)`, `setting(_:values:)`,
//   `solutions(_:)`, `brute(_:start:) -> PhotonBrute` (`solutions`, `minCost`, `best`);
// - breadth first `bfsMoves(_:from:) -> Int?`;
// - turns `turn(_:_:)`, `turns(_:_:_:)`, `text(_:)` ("p2-1"), `runs(_:)`, `contrastText(_:)`;
// - expectations `expectedMoves(_:from:to:)`, `expectedContrastText(_:target:)`, `replay(_:from:_:) -> PhotonSetting?`;
// - result access `kind(_:)`, `witness(_:)`, `certificate(_:)`, `work(_:)`, `deadEnds(_:)`, `sizes(_:)`;
// - model notes `Note`, `fixedNotes()`, `modelNotes()`, `sfNotes()`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

/// What the brute force found from one start.
struct PhotonBrute: Equatable, Sendable {
    /// The solving value vectors of the turnable prisms (their directions in prism order), in odometer order.
    let solutions: [[Int]]
    /// The fewest ring moves from the start to a solving setting; nil when none solves.
    let minCost: Int?
    /// The cheapest solving value vector: the least ring cost, then the fewest changed entries, then the first in
    /// odometer order; nil when none solves.
    let best: [Int]?
}

/// The shared solver-test fixtures: the model levels, the 20 seeded small levels, the brute force (each level
/// enumerated once per test process), the breadth-first count, the turn builders, the result accessors and the
/// independent model's notes. Internal so that the replay tests reuse them.
enum PhotonSolverFixtures {
    typealias Level = PhotonOrchardLevel
    typealias E = PhotonOrchardError
    typealias F = OrchardFixtures
    typealias Field = PhotonOrchardField
    typealias Puzzle = PhotonOrchardPuzzle
    typealias Solver = PhotonOrchardSolver

    /// The directions of the ring: 6.
    static let ring: Int = 6

    // MARK: Model levels

    /// r03-g17-cx-flag (§Counterexamples 2): the data of r03-g17-cx-stop with `certifiedImpossible` true. The play's
    /// commit says `impossible` at every setting, but prism 0 at direction 4 (−y) solves physically.
    static func cxFlag() throws(E) -> Level {
        try Level(id: "r03-g17-cx-flag", size: [3, 2, 1], emitterCells: [[0, 0, 0], [0, 1, 0]],
                  emitterDirections: [0, 0], emitterHues: [0, 4], prismCells: [[2, 1, 0]], prismShifts: [3],
                  prismDirections: [1], fruitCells: [[1, 0, 0], [2, 0, 0]], fruitHues: [0, 7], budget: 6,
                  certifiedImpossible: true)
    }

    /// r03-g17-cx-tight (Edge Cases): the data of r03-g17-cx-stop with budget 2, so its 3-turn witness (p0 +1 ×3)
    /// exceeds the level budget.
    static func cxTight() throws(E) -> Level {
        try Level(id: "r03-g17-cx-tight", size: [3, 2, 1], emitterCells: [[0, 0, 0], [0, 1, 0]],
                  emitterDirections: [0, 0], emitterHues: [0, 4], prismCells: [[2, 1, 0]], prismShifts: [3],
                  prismDirections: [1], fruitCells: [[1, 0, 0], [2, 0, 0]], fruitHues: [0, 7], budget: 2)
    }

    /// r03-g17-cx-spare (§Counterexamples 3): 4 × 3 × 1; emitter (2, 1, 0) +y hue 8; prism 0 at (0, 0, 0) shift 2
    /// start 3 (−x) turnable, off every beam; prism 1 at (2, 2, 0) shift 11 start −z turnable; prism 2 at (1, 0, 0)
    /// shift 0 +z pinned; fruit (1, 2, 0) hue 7; leaf (3, 1, 0); budget 8. The start reads unripe:0::0; prism 1 at −x
    /// solves whatever prism 0 shows (6 solutions). Prism 0's start is the model's (cx2.py: direction 3); the spec's
    /// prose names +z, which changes no value but the target's prism 0 entry.
    static func cxSpare() throws(E) -> Level {
        try Level(id: "r03-g17-cx-spare", size: [4, 3, 1], emitterCells: [[2, 1, 0]], emitterDirections: [1],
                  emitterHues: [8], prismCells: [[0, 0, 0], [2, 2, 0], [1, 0, 0]], prismShifts: [2, 11, 0],
                  prismDirections: [3, 5, 2], pinned: [2], fruitCells: [[1, 2, 0]], fruitHues: [7],
                  leafCells: [[3, 1, 0]], budget: 8)
    }

    /// r03-g17-cx-still (§Counterexamples 3): 3 × 3 × 2; emitter (0, 1, 1) +x hue 0; prism 0 at (1, 1, 1) turnable
    /// (start −x); four pinned prisms (1, 2, 1) +x, (2, 2, 1) −y, (1, 1, 0) +x, (2, 1, 0) +z, every shift 0; fruit
    /// (2, 1, 1) hue 0; budget 8. The start reads unripe:0::0; directions +x, +y and −z solve.
    static func cxStill() throws(E) -> Level {
        try Level(id: "r03-g17-cx-still", size: [3, 3, 2], emitterCells: [[0, 1, 1]], emitterDirections: [0],
                  emitterHues: [0], prismCells: [[1, 1, 1], [1, 2, 1], [2, 2, 1], [1, 1, 0], [2, 1, 0]],
                  prismShifts: [0, 0, 0, 0, 0], prismDirections: [3, 0, 4, 0, 2], pinned: [1, 2, 3, 4],
                  fruitCells: [[2, 1, 1]], fruitHues: [0], budget: 8)
    }

    /// The solving start of r03-g17-cx-still: prism 0 at +x (directions +y and −z also solve, so no contrast).
    static let cxStillSolvingStart: PhotonSetting = PhotonSetting(directions: [0, 0, 4, 0, 2])

    // MARK: Seeded small levels (research S7, seed 1702)

    /// The ids r03-g17-sf-01 … 20, in order.
    static let sfIDs: [String] = makeIDs()

    /// "r03-g17-sf-" and the two-digit `number`.
    static func sfID(_ number: Int) -> String {
        "r03-g17-sf-" + (number < 10 ? "0" : "") + String(number)
    }

    /// The 20 seeded ids.
    static func makeIDs() -> [String] {
        var result: [String] = []
        for number in 1...20 { result.append(sfID(number)) }
        return result
    }

    /// A seeded level through the level initializer, in research S7's row shapes: emitters [x, y, z, direction, hue],
    /// prisms [x, y, z, shift, start direction], fruits [x, y, z, target hue], leaves [x, y, z].
    static func make(_ number: Int, size: [Int], e: [[Int]], p: [[Int]], pin: [Int], f: [[Int]], l: [[Int]],
                     budget: Int) throws(E) -> Level {
        var emitterCells: [[Int]] = []
        var emitterDirections: [Int] = []
        var emitterHues: [Int] = []
        for row in e where row.count == 5 {
            emitterCells.append([row[0], row[1], row[2]])
            emitterDirections.append(row[3])
            emitterHues.append(row[4])
        }
        var prismCells: [[Int]] = []
        var prismShifts: [Int] = []
        var prismDirections: [Int] = []
        for row in p where row.count == 5 {
            prismCells.append([row[0], row[1], row[2]])
            prismShifts.append(row[3])
            prismDirections.append(row[4])
        }
        var fruitCells: [[Int]] = []
        var fruitHues: [Int] = []
        for row in f where row.count == 4 {
            fruitCells.append([row[0], row[1], row[2]])
            fruitHues.append(row[3])
        }
        return try Level(id: sfID(number), size: size, emitterCells: emitterCells,
                         emitterDirections: emitterDirections, emitterHues: emitterHues, prismCells: prismCells,
                         prismShifts: prismShifts, prismDirections: prismDirections, pinned: pin,
                         fruitCells: fruitCells, fruitHues: fruitHues, leafCells: l, budget: budget)
    }

    /// The 20 seeded small levels r03-g17-sf-01 … 20 (research S7), in order: 5 unsolvable, 6 with several
    /// solutions, 9 unique; each at most 1,296 settings.
    static func seeded() throws(E) -> [Level] {
        var r: [Level] = []
        r.append(try make(1, size: [3, 3, 1], e: [[0, 2, 0, 4, 4]], p: [[0, 1, 0, 4, 5], [1, 1, 0, 7, 3]],
                          pin: [1], f: [[0, 0, 0, 8]], l: [[2, 2, 0]], budget: 7))
        r.append(try make(2, size: [4, 2, 1], e: [[3, 0, 0, 3, 9]], p: [[3, 1, 0, 3, 3], [1, 0, 0, 2, 3]],
                          pin: [0], f: [[1, 1, 0, 11]], l: [], budget: 5))
        r.append(try make(3, size: [3, 2, 1], e: [[1, 1, 0, 4, 11]],
                          p: [[2, 0, 0, 8, 5], [0, 1, 0, 11, 4], [1, 0, 0, 0, 2]],
                          pin: [0, 1], f: [[0, 0, 0, 11]], l: [[2, 1, 0]], budget: 5))
        r.append(try make(4, size: [3, 3, 2], e: [[1, 1, 1, 3, 6]],
                          p: [[0, 0, 1, 8, 4], [2, 1, 1, 7, 3], [1, 0, 0, 7, 3], [1, 2, 1, 0, 3], [2, 0, 1, 2, 5]],
                          pin: [1, 3], f: [[0, 2, 0, 8], [2, 1, 0, 9]], l: [[1, 1, 0]], budget: 14))
        r.append(try make(5, size: [3, 2, 2], e: [[2, 0, 0, 3, 11]],
                          p: [[2, 1, 1, 6, 3], [0, 1, 0, 8, 0], [2, 1, 0, 5, 4], [1, 0, 0, 10, 3],
                              [1, 0, 1, 11, 3], [0, 0, 1, 9, 2]],
                          pin: [0, 4], f: [[0, 1, 1, 5]], l: [[1, 1, 0]], budget: 7))
        r.append(try make(6, size: [4, 3, 1], e: [[0, 1, 0, 0, 10]], p: [[2, 1, 0, 0, 2]],
                          pin: [], f: [[3, 1, 0, 10]], l: [[1, 0, 0]], budget: 4))
        r.append(try make(7, size: [4, 3, 1], e: [[1, 2, 0, 4, 5], [3, 2, 0, 4, 4]],
                          p: [[2, 0, 0, 10, 3], [0, 1, 0, 0, 5], [3, 0, 0, 6, 4], [1, 1, 0, 11, 4]],
                          pin: [], f: [[3, 1, 0, 4]], l: [], budget: 4))
        r.append(try make(8, size: [5, 2, 1], e: [[4, 1, 0, 1, 7]],
                          p: [[1, 0, 0, 3, 0], [1, 1, 0, 4, 5], [0, 1, 0, 11, 0]],
                          pin: [], f: [[3, 1, 0, 1]], l: [], budget: 19))
        r.append(try make(9, size: [3, 2, 2], e: [[2, 1, 0, 2, 4], [0, 0, 0, 2, 9]],
                          p: [[0, 0, 1, 6, 5], [0, 1, 0, 11, 4]],
                          pin: [1], f: [[2, 1, 1, 4], [2, 0, 1, 3]], l: [], budget: 5))
        r.append(try make(10, size: [4, 2, 1], e: [[2, 1, 0, 0, 9], [1, 0, 0, 1, 2]], p: [[3, 1, 0, 6, 5]],
                          pin: [], f: [[1, 1, 0, 2], [3, 0, 0, 3]], l: [[2, 0, 0]], budget: 4))
        r.append(try make(11, size: [2, 2, 2], e: [[1, 1, 1, 3, 8], [0, 0, 0, 2, 11]],
                          p: [[1, 0, 0, 11, 2], [0, 0, 1, 9, 1], [1, 1, 0, 1, 3], [0, 1, 1, 10, 3]],
                          pin: [], f: [[0, 1, 0, 6]], l: [[1, 0, 1]], budget: 2))
        r.append(try make(12, size: [2, 2, 2], e: [[1, 1, 1, 4, 1]],
                          p: [[1, 0, 0, 0, 2], [0, 0, 1, 7, 1], [1, 0, 1, 9, 5], [1, 1, 0, 10, 4]],
                          pin: [1, 2], f: [[0, 1, 0, 0]], l: [], budget: 5))
        r.append(try make(13, size: [5, 2, 1], e: [[4, 1, 0, 3, 6]],
                          p: [[4, 0, 0, 9, 4], [3, 1, 0, 10, 4], [3, 0, 0, 2, 5]],
                          pin: [0], f: [[0, 0, 0, 6]], l: [], budget: 8))
        r.append(try make(14, size: [2, 2, 2], e: [[0, 0, 0, 0, 1]],
                          p: [[1, 0, 0, 0, 5], [1, 1, 0, 7, 3], [0, 1, 1, 10, 5], [1, 0, 1, 2, 2]],
                          pin: [], f: [[1, 1, 1, 8]], l: [[0, 1, 0], [0, 0, 1]], budget: 5))
        r.append(try make(15, size: [3, 2, 2], e: [[0, 0, 1, 0, 6]],
                          p: [[2, 0, 0, 8, 5], [2, 0, 1, 3, 5], [0, 0, 0, 5, 2], [1, 1, 1, 8, 4], [1, 0, 1, 5, 3]],
                          pin: [0, 1], f: [[0, 1, 1, 7]], l: [], budget: 8))
        r.append(try make(16, size: [4, 3, 2], e: [[2, 2, 0, 1, 10], [0, 0, 1, 5, 5]],
                          p: [[0, 2, 0, 4, 4], [2, 0, 1, 10, 2], [1, 1, 1, 7, 2]],
                          pin: [1], f: [[0, 0, 0, 7], [3, 0, 0, 10]], l: [[3, 2, 1], [1, 0, 0]], budget: 5))
        r.append(try make(17, size: [4, 2, 1], e: [[3, 1, 0, 3, 8]],
                          p: [[1, 1, 0, 11, 3], [2, 1, 0, 5, 4], [0, 1, 0, 2, 2], [2, 0, 0, 9, 4], [1, 0, 0, 6, 3]],
                          pin: [0], f: [[3, 0, 0, 10]], l: [], budget: 2))
        r.append(try make(18, size: [4, 2, 1], e: [[0, 0, 0, 1, 6]],
                          p: [[2, 1, 0, 11, 1], [1, 1, 0, 5, 4], [0, 1, 0, 11, 5]],
                          pin: [], f: [[3, 1, 0, 9]], l: [[3, 0, 0]], budget: 4))
        r.append(try make(19, size: [5, 2, 1], e: [[0, 1, 0, 4, 9]],
                          p: [[2, 0, 0, 10, 4], [0, 0, 0, 9, 4], [2, 1, 0, 1, 4]],
                          pin: [0, 2], f: [[1, 0, 0, 6]], l: [[3, 1, 0], [3, 0, 0]], budget: 3))
        r.append(try make(20, size: [4, 3, 2], e: [[0, 0, 0, 1, 0], [1, 0, 1, 0, 6]],
                          p: [[0, 2, 1, 10, 1], [3, 2, 1, 7, 3], [1, 2, 1, 11, 4]],
                          pin: [0, 1], f: [[1, 1, 1, 10], [2, 2, 1, 1]], l: [], budget: 11))
        return r
    }

    /// Every level of the solver tests: R03-G17-01's ten fixtures, cx-flag, cx-tight, cx-spare, cx-still and the 20
    /// seeded levels (34).
    static func small() throws(E) -> [Level] {
        var result: [Level] = try F.fixtures()
        result.append(try cxFlag())
        result.append(try cxTight())
        result.append(try cxSpare())
        result.append(try cxStill())
        result.append(contentsOf: try seeded())
        return result
    }

    // MARK: Turns

    /// The turn of prism `control` by `direction` (+1 or −1).
    static func turn(_ control: Int, _ direction: Int) -> DialTurn {
        guard let result = DialTurn(control: control, direction: direction) else {
            preconditionFailure("direction \(direction) is not +1 or -1")
        }
        return result
    }

    /// `count` turns of prism `control` by `direction`.
    static func turns(_ control: Int, _ direction: Int, _ count: Int) -> [DialTurn] {
        var result: [DialTurn] = []
        for _ in 0..<max(0, count) { result.append(turn(control, direction)) }
        return result
    }

    /// The model's text of a turn: "p", the prism and "+1" or "-1" (for example "p2-1").
    static func text(_ move: DialTurn) -> String {
        "p" + String(move.control) + (move.direction > 0 ? "+1" : "-1")
    }

    /// The model's run form of turns: each run of equal turns as its text, with " x<count>" when longer than one
    /// (for example ["p0-1 x2", "p1+1 x2", "p2-1"]).
    static func runs(_ moves: [DialTurn]) -> [String] {
        var result: [String] = []
        var index: Int = 0
        while index < moves.count {
            var count: Int = 1
            while index + count < moves.count && moves[index + count] == moves[index] { count += 1 }
            result.append(text(moves[index]) + (count > 1 ? " x" + String(count) : ""))
            index += count
        }
        return result
    }

    /// The model's text of a contrast: the turn's text, " -> " and the reason's canonical text; nil for none.
    static func contrastText(_ contrast: PhotonContrast?) -> String? {
        guard let contrast = contrast else { return nil }
        return text(contrast.move) + " -> " + contrast.reason.canonicalText
    }

    // MARK: Values, settings and costs

    /// The directions of the turnable prisms of `setting` (``OrchardFixtures/plainTurnable(_:)`` order); a missing
    /// direction (never for a board) is left out.
    static func values(_ level: Level, _ setting: PhotonSetting) -> [Int] {
        var result: [Int] = []
        for prism in F.plainTurnable(level) where prism < setting.directions.count {
            result.append(setting.directions[prism])
        }
        return result
    }

    /// The level's start setting with the turnable prisms at `values` (one per turnable prism, in order).
    static func setting(_ level: Level, values: [Int]) -> PhotonSetting {
        var result: PhotonSetting = PhotonSetting(directions: level.prismDirections)
        let prisms: [Int] = F.plainTurnable(level)
        for slot in 0..<min(prisms.count, values.count) { result.directions[prisms[slot]] = values[slot] }
        return result
    }

    /// The forward ring distance ((to − from) mod 6 + 6) mod 6, written here without `RingTurns`.
    static func forward(_ from: Int, _ to: Int) -> Int {
        ((to - from) % ring + ring) % ring
    }

    /// The ring cost min(d, 6 − d) of one prism, d the forward distance.
    static func ringCost(_ from: Int, _ to: Int) -> Int {
        let d: Int = forward(from, to)
        return min(d, ring - d)
    }

    /// The ring cost sum and the changed entries from value vector `from` to `to`.
    static func cost(from: [Int], to: [Int]) -> (turns: Int, changed: Int) {
        var turns: Int = 0
        var changed: Int = 0
        for index in 0..<min(from.count, to.count) {
            turns += ringCost(from[index], to[index])
            if from[index] != to[index] { changed += 1 }
        }
        return (turns, changed)
    }

    // MARK: Enumeration and brute force

    /// One enumeration of every setting of a level: the solving value vectors in odometer order.
    struct Enumerated: Sendable {
        let level: Level
        let solutions: [[Int]]
    }

    /// Every setting of `level` (``OrchardFixtures/allSettings(_:)``) judged with ``OrchardFixtures/plainJudge(_:_:)``
    /// only. At most 1,296 judgements.
    static func enumerate(_ level: Level) -> Enumerated {
        var solutions: [[Int]] = []
        for candidate in F.allSettings(level) where F.plainJudge(level, candidate) == "solved" {
            solutions.append(values(level, candidate))
        }
        return Enumerated(level: level, solutions: solutions)
    }

    /// The enumerations of every level of ``small()``, keyed by id, computed once per test process.
    static let enumerated: [String: Enumerated] = makeEnumerated()

    /// Builds ``enumerated``.
    static func makeEnumerated() -> [String: Enumerated] {
        var result: [String: Enumerated] = [:]
        do {
            for level in try small() { result[level.id] = enumerate(level) }
        } catch {
            preconditionFailure("a solver fixture does not load: \(error)")
        }
        return result
    }

    /// The solving value vectors of `level` in odometer order: the cached ones when the same level is cached, a fresh
    /// enumeration otherwise.
    static func solutions(_ level: Level) -> [[Int]] {
        if let cached = enumerated[level.id], cached.level == level { return cached.solutions }
        return enumerate(level).solutions
    }

    /// Every setting of `level` judged with the plain judgement only; the best is the least (ring cost from `start`
    /// (default the level's start), changed entries), the first met (odometer order) on a tie.
    static func brute(_ level: Level, start: PhotonSetting? = nil) -> PhotonBrute {
        let origin: [Int] = values(level, start ?? level.startSetting)
        let found: [[Int]] = solutions(level)
        var best: [Int]? = nil
        var bestCost: Int = 0
        var bestChanged: Int = 0
        for candidate in found {
            let c: (turns: Int, changed: Int) = cost(from: origin, to: candidate)
            let better: Bool = c.turns < bestCost || (c.turns == bestCost && c.changed < bestChanged)
            if best == nil || better {
                best = candidate
                bestCost = c.turns
                bestChanged = c.changed
            }
        }
        return PhotonBrute(solutions: found, minCost: best == nil ? nil : bestCost, best: best)
    }

    // MARK: Breadth-first count

    /// The fewest puzzle moves from `from` to a setting the plain judgement solves, by a breadth-first walk over
    /// `PhotonOrchardPuzzle.moves(in:)` and `apply` (at most 1,296 settings); nil when none is reachable.
    static func bfsMoves(_ level: Level, from: PhotonSetting) -> Int? {
        let puzzle: Puzzle = Puzzle(level: level)
        var depth: [PhotonSetting: Int] = [from: 0]
        var queue: [PhotonSetting] = [from]
        var head: Int = 0
        while head < queue.count {
            let current: PhotonSetting = queue[head]
            head += 1
            let reached: Int = depth[current] ?? 0
            if F.plainJudge(level, current) == "solved" { return reached }
            for move in puzzle.moves(in: current) {
                guard let next = puzzle.apply(move, to: current), depth[next] == nil else { continue }
                depth[next] = reached + 1
                queue.append(next)
            }
        }
        return nil
    }

    // MARK: Expected turns and contrast

    /// The turns of clarification 4 from `start` to `target`: prism by prism in prism order, +1 repeated d times
    /// when the forward distance d ≤ 6 − d (a tie at 3 turning +1), otherwise −1 repeated 6 − d times.
    static func expectedMoves(_ level: Level, from start: PhotonSetting, to target: PhotonSetting) -> [DialTurn] {
        var result: [DialTurn] = []
        for prism in F.plainTurnable(level) {
            let d: Int = forward(start.directions[prism], target.directions[prism])
            if d <= ring - d {
                result.append(contentsOf: turns(prism, 1, d))
            } else {
                result.append(contentsOf: turns(prism, -1, ring - d))
            }
        }
        return result
    }

    /// The text of the first plain turn from `target` (``OrchardFixtures/plainTurns(_:_:)`` order) whose setting the
    /// plain judgement does not solve, with that judgement ("p0+1 -> unripe:0::0"); nil when every turn still solves.
    static func expectedContrastText(_ level: Level, target: PhotonSetting) -> String? {
        for pair in F.plainTurns(level, target) {
            let next: PhotonSetting = F.plainTurned(target, control: pair.control, direction: pair.direction)
            let judgement: String = F.plainJudge(level, next)
            if judgement != "solved" {
                return "p" + String(pair.control) + (pair.direction > 0 ? "+1" : "-1") + " -> " + judgement
            }
        }
        return nil
    }

    /// The moves applied one by one through `PhotonOrchardPuzzle.apply` from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: PhotonSetting, _ moves: [DialTurn]) -> PhotonSetting? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: PhotonSetting = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: PhotonSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: PhotonSolverResult) -> PhotonWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: PhotonSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: PhotonSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The dead ends of `certificate` per constraint: [0 lost beam, 1 wrong hue, 2 dark fruit].
    static func deadEnds(_ certificate: ProductRefutation) -> [Int] {
        var result: [Int] = [0, 0, 0]
        for entry in certificate.entries {
            if case .deadEnd(_, let constraint) = entry, constraint >= 0, constraint < 3 { result[constraint] += 1 }
        }
        return result
    }

    /// The certificate's domain sizes for `level`: 6 once per turnable prism.
    static func sizes(_ level: Level) -> [Int] {
        Array(repeating: ring, count: F.plainTurnable(level).count)
    }

    // MARK: The model's notes

    /// One note of the independent model on a level (default budget): the solver start (nil: the level's start),
    /// result kind, solution count, move count, changed entries, work, certificate entries, dead ends per constraint
    /// [0, 1, 2], target values of the turnable prisms (nil for none), the turns in run form, the contrast's text
    /// (nil for none) and `contradictsFlag`.
    struct Note: Sendable {
        let id: String
        let start: PhotonSetting?
        let kind: String
        let solutions: Int
        let moves: Int
        let changed: Int
        let work: Int
        let entries: Int
        let deadEnds: [Int]
        let target: [Int]?
        let steps: [String]
        let contrast: String?
        let flag: Bool
    }

    /// A note with a witness.
    static func solvedNote(_ id: String, start: PhotonSetting? = nil, kind: String = "solved", solutions: Int,
                           moves: Int, changed: Int, work: Int, entries: Int, deadEnds: [Int], target: [Int],
                           steps: [String], contrast: String?, flag: Bool = false) -> Note {
        Note(id: id, start: start, kind: kind, solutions: solutions, moves: moves, changed: changed, work: work,
             entries: entries, deadEnds: deadEnds, target: target, steps: steps, contrast: contrast, flag: flag)
    }

    /// A note without a witness (unsolvable).
    static func unsolvableNote(_ id: String, work: Int, entries: Int, deadEnds: [Int]) -> Note {
        Note(id: id, start: nil, kind: "unsolvable", solutions: 0, moves: 0, changed: 0, work: work, entries: entries,
             deadEnds: deadEnds, target: nil, steps: [], contrast: nil, flag: false)
    }

    /// The model's notes on the ten fixed levels (spec §Model predictions), in ``OrchardFixtures/ids`` order.
    static func fixedNotes() -> [Note] {
        var n: [Note] = []
        let zero: String = "p0+1 -> unripe:0::0"
        n.append(solvedNote("r03-g17-fx-small", solutions: 1, moves: 5, changed: 3, work: 19, entries: 16,
                            deadEnds: [13, 2, 0], target: [1, 2, 5], steps: ["p0-1 x2", "p1+1 x2", "p2-1"],
                            contrast: zero))
        n.append(unsolvableNote("r03-g17-cx-twin", work: 7, entries: 6, deadEnds: [5, 1, 0]))
        n.append(solvedNote("r03-g17-cx-stop", solutions: 1, moves: 3, changed: 1, work: 7, entries: 6,
                            deadEnds: [5, 0, 0], target: [4], steps: ["p0+1 x3"], contrast: "p0+1 -> unripe:1::1"))
        n.append(solvedNote("r03-g17-cx-loop", solutions: 1, moves: 2, changed: 1, work: 7, entries: 6,
                            deadEnds: [5, 0, 0], target: [0], steps: ["p0+1 x2"], contrast: "p0+1 -> unripe:::0"))
        n.append(solvedNote("r03-g17-line", solutions: 1, moves: 1, changed: 1, work: 7, entries: 6,
                            deadEnds: [5, 0, 0], target: [0], steps: ["p0-1"], contrast: zero))
        n.append(unsolvableNote("r03-g17-tall", work: 1, entries: 1, deadEnds: [0, 1, 0]))
        n.append(unsolvableNote("r03-g17-slab", work: 1, entries: 1, deadEnds: [1, 0, 0]))
        n.append(unsolvableNote("r03-g17-duo", work: 1, entries: 1, deadEnds: [1, 0, 0]))
        n.append(unsolvableNote("r03-g17-cube", work: 1, entries: 1, deadEnds: [1, 0, 0]))
        n.append(solvedNote("r03-g17-line-long", solutions: 1, moves: 1, changed: 1, work: 7, entries: 6,
                            deadEnds: [5, 0, 0], target: [0], steps: ["p0-1"], contrast: zero))
        return n
    }

    /// The model's notes on the model levels: cx-flag, cx-tight, cx-spare, cx-still from its start, then cx-still from
    /// ``cxStillSolvingStart`` (§Counterexamples 2 and 3, Edge Cases; cx2.py, solver.py on cx-stop's data).
    static func modelNotes() -> [Note] {
        var n: [Note] = []
        n.append(solvedNote("r03-g17-cx-flag", solutions: 1, moves: 3, changed: 1, work: 7, entries: 6,
                            deadEnds: [5, 0, 0], target: [4], steps: ["p0+1 x3"], contrast: "p0+1 -> unripe:1::1",
                            flag: true))
        n.append(solvedNote("r03-g17-cx-tight", solutions: 1, moves: 3, changed: 1, work: 7, entries: 6,
                            deadEnds: [5, 0, 0], target: [4], steps: ["p0+1 x3"], contrast: "p0+1 -> unripe:1::1"))
        n.append(solvedNote("r03-g17-cx-spare", solutions: 6, moves: 2, changed: 1, work: 43, entries: 36,
                            deadEnds: [30, 0, 0], target: [3, 3], steps: ["p1-1 x2"],
                            contrast: "p1+1 -> unripe:0::0"))
        n.append(solvedNote("r03-g17-cx-still", solutions: 3, moves: 2, changed: 1, work: 7, entries: 6,
                            deadEnds: [3, 0, 0], target: [1], steps: ["p0-1 x2"], contrast: "p0+1 -> unripe:0::0"))
        n.append(solvedNote("r03-g17-cx-still", start: cxStillSolvingStart, kind: "trivial", solutions: 3, moves: 0,
                            changed: 0, work: 7, entries: 6, deadEnds: [3, 0, 0], target: [0], steps: [],
                            contrast: nil))
        return n
    }

    /// The model's notes on the 20 seeded levels, in ``sfIDs`` order (research S7; changed entries, dead ends,
    /// targets, turns and contrasts from the model's `search`).
    static func sfNotes() -> [Note] {
        var n: [Note] = []
        let zero: String = "unripe:0::0"
        let one: [Int] = [5, 0, 0]
        n.append(solvedNote(sfID(1), solutions: 1, moves: 1, changed: 1, work: 7, entries: 6, deadEnds: one,
                            target: [4], steps: ["p0-1"], contrast: "p0+1 -> " + zero))
        n.append(solvedNote(sfID(2), solutions: 1, moves: 2, changed: 1, work: 7, entries: 6, deadEnds: one,
                            target: [1], steps: ["p1-1 x2"], contrast: "p1+1 -> " + zero))
        n.append(solvedNote(sfID(3), solutions: 1, moves: 1, changed: 1, work: 7, entries: 6, deadEnds: one,
                            target: [3], steps: ["p2+1"], contrast: "p2+1 -> " + zero))
        n.append(unsolvableNote(sfID(4), work: 1, entries: 1, deadEnds: [1, 0, 0]))
        n.append(solvedNote(sfID(5), solutions: 36, moves: 2, changed: 2, work: 475, entries: 396,
                            deadEnds: [360, 0, 0], target: [0, 4, 2, 1], steps: ["p3-1", "p5-1"],
                            contrast: "p3+1 -> " + zero))
        n.append(solvedNote(sfID(6), solutions: 1, moves: 2, changed: 1, work: 7, entries: 6, deadEnds: one,
                            target: [0], steps: ["p0-1 x2"], contrast: "p0+1 -> " + zero))
        n.append(solvedNote(sfID(7), solutions: 216, moves: 2, changed: 1, work: 1_555, entries: 1_296,
                            deadEnds: [1_080, 0, 0], target: [3, 5, 4, 0], steps: ["p3+1 x2"],
                            contrast: "p3+1 -> unripe:::0"))
        n.append(unsolvableNote(sfID(8), work: 1, entries: 1, deadEnds: [1, 0, 0]))
        n.append(solvedNote(sfID(9), solutions: 1, moves: 1, changed: 1, work: 7, entries: 6, deadEnds: one,
                            target: [0], steps: ["p0+1"], contrast: "p0+1 -> unripe:1::1"))
        n.append(solvedNote(sfID(10), solutions: 1, moves: 1, changed: 1, work: 7, entries: 6, deadEnds: one,
                            target: [4], steps: ["p0-1"], contrast: "p0+1 -> unripe:1::0"))
        n.append(solvedNote(sfID(11), solutions: 36, moves: 2, changed: 1, work: 295, entries: 246,
                            deadEnds: [210, 0, 0], target: [2, 1, 3, 5], steps: ["p3+1 x2"],
                            contrast: "p1+1 -> unripe:::1"))
        n.append(unsolvableNote(sfID(12), work: 13, entries: 11, deadEnds: [10, 1, 0]))
        n.append(solvedNote(sfID(13), solutions: 1, moves: 2, changed: 1, work: 13, entries: 11,
                            deadEnds: [10, 0, 0], target: [4, 3], steps: ["p2-1 x2"], contrast: "p1+1 -> " + zero))
        n.append(solvedNote(sfID(14), solutions: 36, moves: 3, changed: 2, work: 313, entries: 261,
                            deadEnds: [189, 36, 0], target: [1, 2, 5, 2], steps: ["p0+1 x2", "p1-1"],
                            contrast: "p0+1 -> " + zero))
        n.append(solvedNote(sfID(15), solutions: 6, moves: 3, changed: 2, work: 259, entries: 216,
                            deadEnds: [210, 0, 0], target: [2, 3, 1], steps: ["p3-1", "p4-1 x2"],
                            contrast: "p3+1 -> " + zero))
        n.append(unsolvableNote(sfID(16), work: 1, entries: 1, deadEnds: [1, 0, 0]))
        n.append(solvedNote(sfID(17), solutions: 36, moves: 2, changed: 1, work: 127, entries: 106,
                            deadEnds: [70, 0, 0], target: [4, 2, 0, 3], steps: ["p3+1 x2"],
                            contrast: "p1+1 -> " + zero))
        n.append(solvedNote(sfID(18), solutions: 1, moves: 4, changed: 3, work: 259, entries: 216,
                            deadEnds: [215, 0, 0], target: [0, 0, 0], steps: ["p0-1", "p1+1 x2", "p2+1"],
                            contrast: "p0+1 -> " + zero))
        n.append(solvedNote(sfID(19), solutions: 1, moves: 2, changed: 1, work: 7, entries: 6, deadEnds: one,
                            target: [0], steps: ["p1+1 x2"], contrast: "p1+1 -> " + zero))
        n.append(unsolvableNote(sfID(20), work: 1, entries: 1, deadEnds: [1, 0, 0]))
        return n
    }
}

/// The Photon Orchard solver against the brute force, the breadth-first count, the independent model's notes, the
/// counterexamples, the budget, the refusals and the impossibility flag (T-R03G1702-003).
@Suite struct PhotonOrchardSolverTests {
    typealias Level = PhotonOrchardLevel
    typealias Solver = PhotonOrchardSolver
    typealias Field = PhotonOrchardField
    typealias Puzzle = PhotonOrchardPuzzle
    typealias F = OrchardFixtures
    typealias X = PhotonSolverFixtures

    // MARK: Helpers

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: PhotonSetting?, budget: Int) -> PhotonSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// Checks one level against one model note: kind, work, certificate size, dead ends and domain sizes, the brute
    /// force's count, and for a witness its target, turns, changed entries, contrast and flag.
    static func check(_ level: Level, _ note: X.Note) throws {
        #expect(level.id == note.id)
        let start: PhotonSetting = note.start ?? level.startSetting
        let result: PhotonSolverResult = try Solver.solve(level, start: note.start)
        #expect(X.kind(result) == note.kind, "\(note.id)")
        #expect(X.work(result) == note.work, "\(note.id)")
        let proof: ProductRefutation? = X.certificate(result)
        #expect(proof?.entries.count == note.entries, "\(note.id)")
        #expect(proof?.domainSizes == X.sizes(level), "\(note.id)")
        #expect(proof.map { X.deadEnds($0) } == note.deadEnds, "\(note.id)")
        #expect(proof?.solutions.count == note.solutions, "\(note.id)")
        #expect(X.brute(level, start: start).solutions.count == note.solutions, "\(note.id)")
        guard let w = X.witness(result) else {
            #expect(note.solutions == 0 && note.target == nil && note.steps.isEmpty, "\(note.id)")
            return
        }
        #expect(w.solutionCount == note.solutions, "\(note.id)")
        #expect(w.isUnique == (note.solutions == 1), "\(note.id)")
        #expect(w.moveCount == note.moves, "\(note.id)")
        #expect(w.moves.count == note.moves, "\(note.id)")
        #expect(w.changedEntries == note.changed, "\(note.id)")
        #expect(X.values(level, w.target) == note.target, "\(note.id)")
        #expect(w.work == note.work, "\(note.id)")
        #expect(X.runs(w.moves) == note.steps, "\(note.id)")
        #expect(X.contrastText(w.contrast) == note.contrast, "\(note.id)")
        #expect(w.contradictsFlag == note.flag, "\(note.id)")
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 2_048)
        #expect(PhotonSolverError.budget(0).reasonCode == "r3-g17.solver")
        #expect(PhotonSolverError.start("board").reasonCode == "r3-g17.solver")
    }

    @Test func levelsCoverTheTask() throws {
        let levels: [Level] = try X.small()
        #expect(levels.count == 34)
        var ids: [String] = []
        for level in levels { ids.append(level.id) }
        var expected: [String] = F.ids
        expected.append("r03-g17-cx-flag")
        expected.append("r03-g17-cx-tight")
        expected.append("r03-g17-cx-spare")
        expected.append("r03-g17-cx-still")
        expected.append(contentsOf: X.sfIDs)
        #expect(ids == expected)
        #expect(Set(ids).count == ids.count)
        #expect(X.fixedNotes().count == F.ids.count)
        #expect(X.modelNotes().count == 5)
        #expect(X.sfNotes().count == 20)
        let fixtures: [Level] = try F.fixtures()
        for index in 0..<min(fixtures.count, X.fixedNotes().count) {
            #expect(X.fixedNotes()[index].id == fixtures[index].id)
        }
        #expect(try X.cxFlag().settingCount == 6)
        #expect(try X.cxTight().settingCount == 6)
        #expect(try X.cxSpare().settingCount == 36)
        #expect(try X.cxStill().settingCount == 6)
        // Research S7: 5 unsolvable, 6 with several solutions, 9 unique; every witness fits its budget.
        let small: [Level] = try X.seeded()
        #expect(small.count == 20)
        var unsolvable: Int = 0
        var unique: Int = 0
        var several: Int = 0
        var over: [String] = []
        for index in 0..<small.count {
            let level: Level = small[index]
            #expect(level.id == X.sfIDs[index])
            #expect(X.sfNotes()[index].id == level.id)
            #expect(level.settingCount <= 1_296, "\(level.id)")
            let brute: PhotonBrute = X.brute(level)
            if brute.solutions.isEmpty { unsolvable += 1 }
            if brute.solutions.count == 1 { unique += 1 }
            if brute.solutions.count >= 2 { several += 1 }
            if let cost = brute.minCost, cost > level.budget { over.append(level.id) }
        }
        #expect(unsolvable == 5)
        #expect(unique == 9)
        #expect(several == 6)
        #expect(over.isEmpty)
    }

    // MARK: The board rule (FR-R03G1702-007)

    /// Settings that are not boards of `level`: a direction too few or too many, nothing, every prism at −1 and 6,
    /// and every pinned prism moved by one direction step.
    static func nonBoards(_ level: Level) -> [PhotonSetting] {
        let start: PhotonSetting = level.startSetting
        var probes: [PhotonSetting] = []
        probes.append(PhotonSetting(directions: Array(start.directions.dropLast())))
        probes.append(PhotonSetting(directions: start.directions + [0]))
        probes.append(PhotonSetting(directions: []))
        for prism in 0..<level.prismCells.count {
            for direction in [-1, 6] {
                var bad: PhotonSetting = start
                bad.directions[prism] = direction
                probes.append(bad)
            }
            if level.pinned.contains(prism) {
                var moved: PhotonSetting = start
                moved.directions[prism] = (start.directions[prism] + 1) % X.ring
                probes.append(moved)
            }
        }
        return probes
    }

    @Test func boardRuleAcceptsStartsAndEverySettingAndRefusesTheRest() throws {
        for level in try X.small() {
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(puzzle.isBoard(level.startSetting), "\(level.id)")
            var refused: Int = 0
            for setting in F.allSettings(level) where !puzzle.isBoard(setting) { refused += 1 }
            #expect(refused == 0, "\(level.id)")
            for probe in Self.nonBoards(level) {
                #expect(!puzzle.isBoard(probe), "\(level.id) \(probe.directions)")
            }
        }
        #expect(Puzzle(level: try X.cxStill()).isBoard(X.cxStillSolvingStart))
    }

    @Test func boardRuleHandProbes() throws {
        // r03-g17-fx-small: directions 3, 0, 0, 3; prism 3 pinned.
        let puzzle: Puzzle = Puzzle(level: try F.fxSmall())
        #expect(puzzle.isBoard(PhotonSetting(directions: [3, 0, 0, 3])))      // the start
        #expect(puzzle.isBoard(F.fxSolution))                                  // the solution
        #expect(puzzle.isBoard(PhotonSetting(directions: [0, 0, 0, 3])))      // turnable prisms at +x
        #expect(puzzle.isBoard(PhotonSetting(directions: [5, 5, 5, 3])))      // turnable prisms at −z
        #expect(!puzzle.isBoard(PhotonSetting(directions: [3, 0, 0, 4])))     // pinned prism 3 moved
        #expect(!puzzle.isBoard(PhotonSetting(directions: [3, 0, 0, 2])))     // pinned prism 3 moved back
        #expect(!puzzle.isBoard(PhotonSetting(directions: [-1, 0, 0, 3])))    // direction −1
        #expect(!puzzle.isBoard(PhotonSetting(directions: [3, 6, 0, 3])))     // direction 6
        #expect(!puzzle.isBoard(PhotonSetting(directions: [3, 0, 0, 9])))     // pinned prism at 9 (3 modulo 6)
        #expect(!puzzle.isBoard(PhotonSetting(directions: [3, 0, 0])))        // three directions for four prisms
        #expect(!puzzle.isBoard(PhotonSetting(directions: [3, 0, 0, 3, 0])))  // five directions
        #expect(!puzzle.isBoard(PhotonSetting(directions: [])))               // nothing
    }

    // MARK: Witness against the brute force (FR-R03G1702-001 … 004, SC-R03G1702-001, -002)

    @Test func everyLevelMatchesBruteForceAndBreadthFirstCount() throws {
        for level in try X.small() {
            let start: PhotonSetting = level.startSetting
            let brute: PhotonBrute = X.brute(level, start: start)
            let result: PhotonSolverResult = try Solver.solve(level)
            let fewest: Int? = X.bfsMoves(level, from: start)
            #expect(X.work(result) >= 1 && X.work(result) <= Solver.defaultBudget, "\(level.id)")
            guard let best = brute.best, let minCost = brute.minCost else {
                #expect(X.kind(result) == "unsolvable", "\(level.id)")
                #expect(X.certificate(result) != nil, "\(level.id)")
                #expect(fewest == nil, "\(level.id)")
                continue
            }
            #expect(X.kind(result) == (minCost == 0 ? "trivial" : "solved"), "\(level.id)")
            guard let w = X.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            let origin: [Int] = X.values(level, start)
            #expect(X.values(level, w.target) == best, "\(level.id)")
            #expect(w.target == X.setting(level, values: best), "\(level.id)")
            #expect(w.moveCount == minCost, "\(level.id)")
            #expect(w.moves.count == w.moveCount, "\(level.id)")
            #expect(w.changedEntries == X.cost(from: origin, to: best).changed, "\(level.id)")
            #expect(w.solutionCount == brute.solutions.count, "\(level.id)")
            #expect(w.isUnique == (brute.solutions.count == 1), "\(level.id)")
            #expect(w.work == X.work(result), "\(level.id)")
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            #expect(w.moves == X.expectedMoves(level, from: start, to: w.target), "\(level.id)")
            #expect(X.contrastText(w.contrast) == X.expectedContrastText(level, target: w.target), "\(level.id)")
            // The ring cost is the breadth-first distance, and no solving setting is nearer.
            #expect(fewest == w.moveCount, "\(level.id)")
            #expect(Field.firstViolation(level, prefix: best) == nil, "\(level.id)")
            #expect(Field.physicalJudge(level, w.target) == .solved, "\(level.id)")
            if let contrast = w.contrast {
                let next: PhotonSetting? = Puzzle(level: level).apply(contrast.move, to: w.target)
                #expect(next.map { Field.physicalJudge(level, $0) } == contrast.reason, "\(level.id)")
                #expect(contrast.reason != .solved && contrast.reason != .impossible, "\(level.id)")
            }
        }
    }

    @Test func fixedLevelsGiveTheModelTable() throws {
        // Spec §Model predictions: verdict, turns, solutions, work, certificate entries and dead ends, target, turns
        // and contrast for the ten R03-G17-01 fixtures (default start and budget).
        let levels: [Level] = try F.fixtures()
        let notes: [X.Note] = X.fixedNotes()
        #expect(levels.count == notes.count)
        for index in 0..<min(levels.count, notes.count) {
            try Self.check(levels[index], notes[index])
        }
        // Every witness of a fixed level fits its level budget; every unsolvable one is flagged.
        for level in levels {
            let result: PhotonSolverResult = try Solver.solve(level)
            guard let w = X.witness(result) else {
                #expect(level.certifiedImpossible, "\(level.id)")
                continue
            }
            #expect(w.moveCount <= level.budget, "\(level.id)")
        }
    }

    @Test func modelAndSeededLevelsGiveTheModelNotes() throws {
        let models: [X.Note] = X.modelNotes()
        try Self.check(try X.cxFlag(), models[0])
        try Self.check(try X.cxTight(), models[1])
        try Self.check(try X.cxSpare(), models[2])
        try Self.check(try X.cxStill(), models[3])
        try Self.check(try X.cxStill(), models[4])
        let seeded: [Level] = try X.seeded()
        let notes: [X.Note] = X.sfNotes()
        #expect(seeded.count == notes.count)
        for index in 0..<min(seeded.count, notes.count) {
            try Self.check(seeded[index], notes[index])
        }
    }

    @Test func certificatesTileTheSpaceAndListTheBruteForceSolutions() throws {
        for level in try X.small() {
            let result: PhotonSolverResult = try Solver.solve(level)
            guard let certificate = X.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let prismCount: Int = X.sizes(level).count
            #expect(certificate.domainSizes == X.sizes(level), "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            #expect(certificate.solutions == X.brute(level).solutions, "\(level.id)")
            // Each dead end covers 6^(prisms − prefix length) settings; with the solutions they tile the space. Each
            // dead end's constraint is the plain decided-beam judgement's first failure of its prefix.
            var covered: Int = 0
            for entry in certificate.entries {
                switch entry {
                case .deadEnd(let prefix, let constraint):
                    var block: Int = 1
                    for _ in prefix.count..<max(prismCount, prefix.count) { block *= X.ring }
                    covered += block
                    #expect(F.plainFirstViolation(level, prefix: prefix) == constraint, "\(level.id) \(prefix)")
                case .solution(let values):
                    covered += 1
                    #expect(F.plainJudge(level, X.setting(level, values: values)) == "solved", "\(level.id)")
                }
            }
            #expect(covered == level.settingCount, "\(level.id)")
        }
    }

    @Test func movesAreAcceptedOneByOnePrismByPrism() throws {
        // FR-R03G1702-004: each turn is accepted from the setting before it, the last setting is the target, and the
        // turns run prism by prism in prism order, one direction per prism, each prism's count its ring cost.
        for level in try X.small() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            let prisms: [Int] = F.plainTurnable(level)
            var state: PhotonSetting = level.startSetting
            var accepted: Int = 0
            var lastControl: Int = -1
            var lastDirection: Int = 0
            for move in w.moves {
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("\(level.id): \(X.text(move)) refused")
                    break
                }
                state = next
                accepted += 1
                #expect(prisms.contains(move.control), "\(level.id)")
                #expect(move.control >= lastControl, "\(level.id)")
                if move.control == lastControl { #expect(move.direction == lastDirection, "\(level.id)") }
                lastControl = move.control
                lastDirection = move.direction
            }
            #expect(accepted == w.moves.count, "\(level.id)")
            #expect(state == w.target, "\(level.id)")
            #expect(X.replay(level, from: level.startSetting, w.moves) == w.target, "\(level.id)")
            for prism in prisms {
                var count: Int = 0
                for move in w.moves where move.control == prism { count += 1 }
                let expected: Int = X.ringCost(level.startSetting.directions[prism], w.target.directions[prism])
                #expect(count == expected, "\(level.id) prism \(prism)")
            }
        }
        // The tie at 3 turns +1: r03-g17-cx-stop from +y (1) to −y (4), and r03-g17-line from −x (3) to +x (0).
        #expect(X.forward(1, 4) == 3)
        #expect(X.forward(3, 0) == 3)
        let stop: PhotonWitness? = X.witness(try Solver.solve(try F.cxStop()))
        #expect(stop?.moves == X.turns(0, 1, 3))
        let line: Level = try F.line()
        let tieStart: PhotonSetting = PhotonSetting(directions: [3])
        let tie: PhotonWitness? = X.witness(try Solver.solve(line, start: tieStart))
        #expect(tie?.moves == X.turns(0, 1, 3))
        #expect(tie?.target == PhotonSetting(directions: [0]))
        #expect(X.replay(line, from: tieStart, tie?.moves ?? []) == PhotonSetting(directions: [0]))
        // The wrap-around of Edge Cases: from +y to +x is p0 −1 once, never +1 five times; from −z (5) p0 +1 once.
        let fromStart: PhotonWitness? = X.witness(try Solver.solve(line))
        #expect(fromStart?.moves == X.turns(0, -1, 1))
        let fromLast: PhotonWitness? = X.witness(try Solver.solve(line, start: PhotonSetting(directions: [5])))
        #expect(fromLast?.moves == X.turns(0, 1, 1))
    }

    @Test func everyBoardAsStartMatchesBruteForce() throws {
        // A solve from every board of each level of at most 36 settings: a solving board is trivial with 0 turns;
        // otherwise the witness is the brute force's from that board. The search does not depend on the start
        // (research S2), so neither do the solution count, the work and the certificate.
        var levels: [Level] = []
        for level in try X.small() where level.settingCount <= 36 { levels.append(level) }
        #expect(levels.count == 22)
        for level in levels {
            let base: PhotonSolverResult = try Solver.solve(level)
            for start in F.allSettings(level) {
                let brute: PhotonBrute = X.brute(level, start: start)
                let result: PhotonSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) \(start.directions)"
                #expect(X.work(result) == X.work(base), "\(label)")
                #expect(X.certificate(result) == X.certificate(base), "\(label)")
                guard let best = brute.best, let minCost = brute.minCost else {
                    #expect(X.kind(result) == "unsolvable", "\(label)")
                    continue
                }
                #expect(X.kind(result) == (minCost == 0 ? "trivial" : "solved"), "\(label)")
                let w: PhotonWitness? = X.witness(result)
                let target: PhotonSetting = X.setting(level, values: best)
                #expect(w?.target == target, "\(label)")
                #expect(w?.moveCount == minCost, "\(label)")
                #expect(w?.changedEntries == X.cost(from: X.values(level, start), to: best).changed, "\(label)")
                #expect(w?.solutionCount == brute.solutions.count, "\(label)")
                #expect(w?.moves == X.expectedMoves(level, from: start, to: target), "\(label)")
                #expect(X.replay(level, from: start, w?.moves ?? []) == target, "\(label)")
                #expect(X.contrastText(w?.contrast) == X.expectedContrastText(level, target: target), "\(label)")
                #expect(X.bfsMoves(level, from: start) == minCost, "\(label)")
            }
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try X.small() {
            let first: PhotonSolverResult = try Solver.solve(level)
            let second: PhotonSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Named outcomes (acceptance scenarios, counterexamples 1 … 3; SC-R03G1702-008)

    @Test func acceptanceScenarioFxSmall() throws {
        // r03-g17-fx-small: p0 −1 ×2, p1 +1 ×2, p2 −1 (R03-G17-01's fxWitness) to prisms 0, 1, 2 = 1, 2, 5; unique;
        // work 19; 16 certificate entries (13 lost-beam and 2 wrong-hue dead ends and the solution).
        let level: Level = try F.fxSmall()
        #expect(Field.variables(level) == [0, 1, 2])
        let expectedMoves: [DialTurn] = X.turns(0, -1, 2) + X.turns(1, 1, 2) + X.turns(2, -1, 1)
        #expect(expectedMoves == F.fxWitness)
        let result: PhotonSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: PhotonWitness? = X.witness(result)
        #expect(w?.target == F.fxSolution)
        #expect(w?.moves == F.fxWitness)
        #expect(w?.moveCount == 5)
        #expect(w?.changedEntries == 3)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.work == 19)
        #expect(w?.contradictsFlag == false)
        #expect(w?.certificate?.domainSizes == [6, 6, 6])
        #expect(w?.certificate?.solutions == [[1, 2, 5]])
        #expect(w?.certificate?.entries.count == 16)
        let proof: ProductRefutation? = w?.certificate
        #expect(proof.map { X.deadEnds($0) } == [13, 2, 0])
        let reason: PhotonJudgement = .unripe(dark: [0], bruised: [], lost: [0])
        #expect(w?.contrast == PhotonContrast(move: X.turn(0, 1), reason: reason))
        #expect(w?.contrast?.reason.canonicalText == "unripe:0::0")
        #expect(X.replay(level, from: level.startSetting, F.fxWitness) == F.fxSolution)
        #expect(X.bfsMoves(level, from: level.startSetting) == 5)
    }

    @Test func acceptanceScenarioCxStop() throws {
        // r03-g17-cx-stop: p0 +1 ×3 from +y to −y (distance 3, the tie turns +1); 1 solution; work 7; 6 entries.
        let level: Level = try F.cxStop()
        let result: PhotonSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: PhotonWitness? = X.witness(result)
        #expect(w?.moves == X.turns(0, 1, 3))
        #expect(w?.target == PhotonSetting(directions: [4]))
        #expect(w?.solutionCount == 1)
        #expect(w?.work == 7)
        #expect(w?.certificate?.entries.count == 6)
        #expect(X.contrastText(w?.contrast) == "p0+1 -> unripe:1::1")
        #expect(X.brute(level).solutions == [[4]])
    }

    @Test func pruningJudgesDecidedBeamsOnly() throws {
        // Counterexample 1 (r03-g17-cx-loop): at the start beam 0 runs round a loop through prism 0 (unripe:::0). A
        // root judged at the start direction would end the search; the decided-beam rule judges nothing failing at
        // the root, since beam 0 enters the unfixed prism 0.
        let level: Level = try F.cxLoop()
        #expect(F.plainJudge(level, level.startSetting) == "unripe:::0")
        #expect(Field.firstViolation(level, prefix: []) == nil)
        #expect(F.plainFirstViolation(level, prefix: []) == nil)
        let result: PhotonSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: PhotonWitness? = X.witness(result)
        #expect(w?.moves == X.turns(0, 1, 2))
        #expect(w?.target == PhotonSetting(directions: [0, 4]))
        #expect(w?.solutionCount == 1)
        #expect(w?.work == 7)
        #expect(w?.certificate?.entries.count == 6)
        #expect(X.contrastText(w?.contrast) == "p0+1 -> unripe:::0")
    }

    @Test func dishonestFlagIsContradicted() throws {
        // Counterexample 2 (r03-g17-cx-flag): cx-stop's data flagged impossible. Every commit judgement says
        // impossible, but the physical search solves it by p0 +1 ×3 (direction 4) and says the witness contradicts
        // the flag; the honest twin cx-twin is unsolvable with a 6-entry certificate (5 lost, 1 wrong hue).
        let level: Level = try X.cxFlag()
        #expect(level.certifiedImpossible)
        let puzzle: Puzzle = Puzzle(level: level)
        for setting in F.allSettings(level) {
            #expect(Field.judge(level, setting) == .impossible)
            #expect(!puzzle.isSolved(setting))
        }
        let result: PhotonSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: PhotonWitness? = X.witness(result)
        #expect(w?.moves == X.turns(0, 1, 3))
        #expect(w?.target == PhotonSetting(directions: [4]))
        #expect(w?.solutionCount == 1)
        #expect(w?.work == 7)
        #expect(w?.contradictsFlag == true)
        let stop: PhotonWitness? = X.witness(try Solver.solve(try F.cxStop()))
        #expect(stop?.moves == w?.moves)
        #expect(stop?.target == w?.target)
        #expect(stop?.contradictsFlag == false)
        let twin: Level = try F.cxTwin()
        let honest: PhotonSolverResult = try Solver.solve(twin)
        #expect(X.kind(honest) == "unsolvable")
        #expect(X.work(honest) == 7)
        let proof: ProductRefutation? = X.certificate(honest)
        #expect(proof?.entries.count == 6)
        #expect(proof?.domainSizes == [6])
        #expect(proof?.solutions.isEmpty == true)
        #expect(proof.map { X.deadEnds($0) } == [5, 1, 0])
        #expect(X.brute(twin).solutions.isEmpty)
        #expect(X.bfsMoves(twin, from: twin.startSetting) == nil)
    }

    @Test func contrastSkipsATurnThatStillSolves() throws {
        // Counterexample 3 (r03-g17-cx-spare): p1 −1 ×2 to −x (6 solutions: prism 1 at −x, prism 0 anywhere); at the
        // target p0 +1 and p0 −1 still solve (prism 0 is off every beam), so the contrast is p1 +1 with unripe:0::0
        // (the beam turned −y runs back into its emitter).
        let level: Level = try X.cxSpare()
        #expect(F.plainJudge(level, level.startSetting) == "unripe:0::0")
        let all: [[Int]] = [[0, 3], [1, 3], [2, 3], [3, 3], [4, 3], [5, 3]]
        #expect(X.brute(level).solutions == all)
        let result: PhotonSolverResult = try Solver.solve(level)
        #expect(X.kind(result) == "solved")
        let w: PhotonWitness? = X.witness(result)
        #expect(w?.moves == X.turns(1, -1, 2))
        let target: PhotonSetting = PhotonSetting(directions: [3, 3, 2])
        #expect(w?.target == target)
        #expect(w?.solutionCount == 6)
        #expect(w?.isUnique == false)
        #expect(w?.work == 43)
        #expect(w?.certificate?.entries.count == 36)
        #expect(Puzzle(level: level).moves(in: target).first == X.turn(0, 1))
        #expect(F.plainJudge(level, PhotonSetting(directions: [4, 3, 2])) == "solved")
        #expect(F.plainJudge(level, PhotonSetting(directions: [2, 3, 2])) == "solved")
        let reason: PhotonJudgement = .unripe(dark: [0], bruised: [], lost: [0])
        #expect(w?.contrast == PhotonContrast(move: X.turn(1, 1), reason: reason))
        #expect(w?.contrast?.reason.canonicalText == "unripe:0::0")
    }

    @Test func stillLevelTiesAndHasNoContrastFromItsSolvingStart() throws {
        // r03-g17-cx-still: directions +x, +y and −z solve. From the start −x, +y (p0 −1 ×2) and −z (p0 +1 ×2) both
        // cost 2 turns and change 1 prism; +y comes first in odometer order. From the solving start +x the result is
        // trivial with 0 turns and no contrast (+y and −z both still solve); the count, work and certificate are
        // those of the whole space.
        let level: Level = try X.cxStill()
        #expect(F.plainJudge(level, level.startSetting) == "unripe:0::0")
        #expect(X.brute(level).solutions == [[0], [1], [5]])
        #expect(X.cost(from: [3], to: [1]).turns == 2 && X.cost(from: [3], to: [5]).turns == 2)
        let base: PhotonSolverResult = try Solver.solve(level)
        let moved: PhotonWitness? = X.witness(base)
        #expect(moved?.moves == X.turns(0, -1, 2))
        #expect(moved?.target == PhotonSetting(directions: [1, 0, 4, 0, 2]))
        #expect(moved?.solutionCount == 3)
        #expect(X.contrastText(moved?.contrast) == "p0+1 -> unripe:0::0")
        let result: PhotonSolverResult = try Solver.solve(level, start: X.cxStillSolvingStart)
        #expect(X.kind(result) == "trivial")
        let w: PhotonWitness? = X.witness(result)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.moveCount == 0)
        #expect(w?.changedEntries == 0)
        #expect(w?.target == X.cxStillSolvingStart)
        #expect(w?.contrast == nil)
        #expect(w?.solutionCount == 3)
        #expect(w?.work == 7)
        #expect(X.certificate(result) == X.certificate(base))
        #expect(F.plainJudge(level, PhotonSetting(directions: [1, 0, 4, 0, 2])) == "solved")
        #expect(F.plainJudge(level, PhotonSetting(directions: [5, 0, 4, 0, 2])) == "solved")
    }

    @Test func rootDeadEndEndsAfterOneNode() throws {
        // r03-g17-tall (a wrong hue), -slab, -duo, -cube and r03-g17-sf-04, -08, -16, -20 (a lost beam): a beam over
        // pinned prisms only fails at the root, so the search ends after one node with a one-entry certificate, even
        // at budget 1.
        let tall: Level = try F.tall()
        let slab: Level = try F.slab()
        let duo: Level = try F.duo()
        let cube: Level = try F.cube()
        var levels: [(level: Level, constraint: Int)] = [(tall, 1), (slab, 0), (duo, 0), (cube, 0)]
        let seeded: [Level] = try X.seeded()
        for index in [3, 7, 15, 19] { levels.append((seeded[index], 0)) }
        #expect(levels.count == 8)
        for pair in levels {
            let level: Level = pair.level
            let root: RefutationEntry = RefutationEntry.deadEnd(prefix: [], constraint: pair.constraint)
            let proof: ProductRefutation = ProductRefutation(domainSizes: X.sizes(level), entries: [root])
            let expected: PhotonSolverResult = .unsolvable(work: 1, certificate: proof)
            #expect(try Solver.solve(level, budget: 1) == expected, "\(level.id)")
            #expect(try Solver.solve(level) == expected, "\(level.id)")
            #expect(F.plainFirstViolation(level, prefix: []) == pair.constraint, "\(level.id)")
        }
    }

    @Test func tightWitnessExceedsItsLevelBudget() throws {
        // r03-g17-cx-tight (budget 2) needs 3 turns: p0 +1 ×3, 1 solution. The solver reports the true minimum; the
        // puzzle check of the moves passes.
        let level: Level = try X.cxTight()
        #expect(level.budget == 2)
        let w: PhotonWitness? = X.witness(try Solver.solve(level))
        #expect(w?.moveCount == 3)
        #expect(w?.moves == X.turns(0, 1, 3))
        #expect(w?.solutionCount == 1)
        #expect(w?.target == PhotonSetting(directions: [4]))
        #expect(w?.contradictsFlag == false)
        #expect(X.replay(level, from: level.startSetting, w?.moves ?? []) == w?.target)
        #expect(w.map { Field.physicalJudge(level, $0.target) } == .solved)
        #expect(X.bfsMoves(level, from: level.startSetting) == 3)
        #expect((w?.moveCount ?? 0) > level.budget)
    }

    // MARK: Budget (FR-R03G1702-005, SC-R03G1702-003)

    @Test func budgetBelowTheNeedIsUndecided() throws {
        // r03-g17-fx-small needs 19 nodes: budgets 1, 2 and 18 give undecided with the budget's work; 19 and the
        // default give the same result. r03-g17-sf-07 visits every node of four prisms: 1,555.
        let level: Level = try F.fxSmall()
        let full: PhotonSolverResult = try Solver.solve(level)
        for budget in [1, 2, 18] {
            let partial: PhotonSolverResult = try Solver.solve(level, budget: budget)
            #expect(partial == .undecided(work: budget), "budget \(budget)")
        }
        let atNeed: PhotonSolverResult = try Solver.solve(level, budget: 19)
        #expect(atNeed == full)
        #expect(X.kind(full) == "solved")
        #expect(X.work(full) == 19)
        let wide: Level = try X.seeded()[6]
        let wideFull: PhotonSolverResult = try Solver.solve(wide)
        let wideAtNeed: PhotonSolverResult = try Solver.solve(wide, budget: 1_555)
        let wideShort: PhotonSolverResult = try Solver.solve(wide, budget: 1_554)
        #expect(wideShort == .undecided(work: 1_554))
        #expect(wideAtNeed == wideFull)
        #expect(X.work(wideFull) == 1_555)
    }

    // MARK: Refusals (FR-R03G1702-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let level: Level = try F.fxSmall()
        let short: PhotonSetting = PhotonSetting(directions: [3, 0, 0])
        let moved: PhotonSetting = PhotonSetting(directions: [3, 0, 0, 4])
        let wide: PhotonSetting = PhotonSetting(directions: [3, 6, 0, 3])
        let negative: PhotonSetting = PhotonSetting(directions: [-1, 0, 0, 3])
        var refusals: [PhotonSolverError] = []
        #expect(Self.refusal(level, start: nil, budget: 0) == .budget(0))
        #expect(Self.refusal(level, start: nil, budget: -1) == .budget(-1))
        #expect(Self.refusal(level, start: nil, budget: 100_000_001) == .budget(100_000_001))
        #expect(Self.refusal(level, start: short, budget: Solver.defaultBudget) == .start("board"))
        #expect(Self.refusal(level, start: moved, budget: Solver.defaultBudget) == .start("board"))
        #expect(Self.refusal(level, start: wide, budget: Solver.defaultBudget) == .start("board"))
        #expect(Self.refusal(level, start: negative, budget: Solver.defaultBudget) == .start("board"))
        // The budget is checked first when both are wrong.
        #expect(Self.refusal(level, start: moved, budget: 0) == .budget(0))
        #expect(Self.refusal(level, start: short, budget: 100_000_001) == .budget(100_000_001))
        for budget in [0, -1, 100_000_001] {
            if let error = Self.refusal(level, start: nil, budget: budget) { refusals.append(error) }
        }
        for start in [short, moved, wide, negative] {
            if let error = Self.refusal(level, start: start, budget: Solver.defaultBudget) { refusals.append(error) }
        }
        #expect(refusals.count == 7)
        for error in refusals { #expect(error.reasonCode == "r3-g17.solver") }
        // The ends of the range are accepted.
        #expect(Self.refusal(level, start: nil, budget: 1) == nil)
        #expect(Self.refusal(level, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(level, start: F.fxSolution, budget: 1) == nil)
    }

    // MARK: The impossibility flag

    @Test func flagContradictionOnlyOnFlaggedLevels() throws {
        // contradictsFlag is false for every witness of a level not flagged certifiedImpossible and true for the
        // witness of the flagged, solvable cx-flag; the other flagged levels (cx-twin, tall, slab, duo, cube) have no
        // witness.
        var flagged: [String] = []
        for level in try X.small() {
            guard let w = X.witness(try Solver.solve(level)) else { continue }
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            if !level.certifiedImpossible { #expect(!w.contradictsFlag, "\(level.id)") }
            if w.contradictsFlag { flagged.append(level.id) }
        }
        #expect(flagged == ["r03-g17-cx-flag"])
    }
}
