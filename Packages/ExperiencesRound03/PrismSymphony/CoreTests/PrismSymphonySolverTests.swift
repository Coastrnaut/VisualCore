// PrismSymphonySolverTests — feature R03-G03-02 T-R03G0302-007 (agent B) (FR-R03G0302-001 … 006, 008, 011;
// SC-R03G0302-001 … 003, 007; clarifications 1 … 7 and 10; research D2, D3, D7;
// contracts/prism-symphony-solver.md). The solver against an in-test brute force that judges every setting with the
// public `PrismSymphonyField.judge` only (odometer order over all prisms, the last prism fastest; turn distance
// Σ min(d, n − d), ties by changed prisms, then by the first setting met, which is the lexicographically least): every
// R03-G03-01 fixture with at most 4,096 settings (nine of the ten plus the puzzle-test fixture) and 22 small levels
// built here give the same result kind, target, turn count, fewest sets and solving count, and the certificate lists
// exactly the brute force's solving settings. The propagating search equals plain enumeration (the internal
// `checkAtFullDepth` variant) on all of them, including ps-s05, whose only solution depends on the shared prism set
// last, and plain enumeration's work is exactly the node count 1 + d₀ + d₀d₁ + …. Decision depths are hand-worked on
// three levels. Budget: `undecided(work: budget)` below the need, the full result with an ample budget, a level where
// every setting solves has work equal to its node count, a level whose fixed part fails ends at the root with one
// dead end. A certified-impossible level is `unsolvable`; a start that solves is `trivial`. Seven refusals carry
// "r3-g03.solver". The contrast is the first breaking puzzle move with the block recomputed here.
//
// The 22 small levels (budget 10, at most 32 settings each; outcomes from an independent enumeration of the rules):
// s01 unique (any start cost 2); s02 three solutions; s03 unsolvable (even hues only, a major chord needs an odd
// step); s04 trivial (A minor at root 9 at the start); s05 the only solution needs the shared last prism P2 (A and
// C); s06 two junctions around a fixed prism; s07 a listed pair; s08 a junction at the sources 0, 0, 0 that fixed
// prisms alone decide (unsolvable at the root); s09 a junction at the sources that holds (C major); s10 one prism on
// all three voices plus private prisms, four solutions, three implied pairs; s11 diminished at root 1 with a listed
// pair; s12 augmented at any root; s13 quartal with a turn tie broken by the indices; s14 suspended at root 2; s15
// a shared prism first in order, a turn tie broken by the changed prisms; s16 the cheaper way wraps round (−1 on a
// 7-list, +1 on an exact half); s17 three junctions; s18 four listed pairs that cut five solutions to three; s19 a
// shared prism at different path depths; s20 certified impossible (A and B share their only prism and source); s21
// a turn and changed tie broken by the indices; s22 an 11-transfer prism whose witness turns −1 five times.
// Explicit types, plain loops over data, no wall-clock asserts.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PrismSymphonyCore

@Suite struct PrismSymphonySolverTests {
    typealias Level = PrismSymphonyLevel
    typealias Solver = PrismSymphonySolver
    typealias Fixtures = PrismSymphonyLevelTests

    /// The largest settings product compared with the brute force.
    static let settingsCap: Int = 4_096

    // MARK: Builders

    /// A prism over `allowed` from index `start`.
    static func prism(_ allowed: [Int], _ start: Int = 0) -> SpectralPrism {
        SpectralPrism(allowed: allowed, start: start)
    }

    /// A voice from `source` along `path`.
    static func voice(_ source: Int, _ path: [Int]) -> SpectralVoice {
        SpectralVoice(source: source, path: path)
    }

    /// A junction at `at` sounding `kind` at `root` (nil: any root).
    static func junction(_ at: [Int], _ kind: ChordKind, _ root: Int?) -> ChordJunction {
        ChordJunction(at: at, kind: kind, root: root)
    }

    /// The pair of positions (va, ka) and (vb, kb).
    static func pair(_ va: Int, _ ka: Int, _ vb: Int, _ kb: Int) -> NeighbourPair {
        NeighbourPair(a: VoicePosition(voice: va, k: ka), b: VoicePosition(voice: vb, k: kb))
    }

    /// A small level of budget 10.
    static func small(_ id: String, _ prisms: [SpectralPrism], _ voices: [SpectralVoice],
                      _ junctions: [ChordJunction], pairs: [NeighbourPair] = [],
                      impossible: Bool = false) throws -> Level {
        try Level(id: id, prisms: prisms, voices: voices, junctions: junctions, neighbours: pairs, budget: 10,
                  certifiedImpossible: impossible)
    }

    /// The small level `id` of ``smallLevels()``.
    static func small(_ id: String) throws -> Level {
        for level in try smallLevels() where level.id == id { return level }
        Issue.record("no small level \(id)")
        return try Fixtures.minimal()
    }

    /// The 22 small levels (see the file header).
    static func smallLevels() throws -> [Level] {
        var levels: [Level] = []
        levels.append(try small("ps-s01-unique", [prism([1, 2, 4]), prism([3, 5, 7]), prism([2, 6, 7])],
                                [voice(11, [0]), voice(11, [1]), voice(1, [2])], [junction([1, 1, 1], .major, 0)]))
        levels.append(try small("ps-s02-multi", [prism([1, 2, 3, 4]), prism([2, 4, 6], 1), prism([3, 7])],
                                [voice(0, [0]), voice(2, [1]), voice(2, [2])], [junction([1, 1, 1], .major, nil)]))
        levels.append(try small("ps-s03-unsolvable", [prism([2, 4]), prism([2, 6]), prism([4, 8], 1)],
                                [voice(0, [0]), voice(2, [1]), voice(4, [2])], [junction([1, 1, 1], .major, nil)]))
        levels.append(try small("ps-s04-trivial", [prism([1, 4], 1), prism([2, 3]), prism([5, 9])],
                                [voice(5, [0]), voice(10, [1]), voice(11, [2])], [junction([1, 1, 1], .minor, 9)]))
        levels.append(try small("ps-s05-shared-last", [prism([1, 2, 3]), prism([2, 5]), prism([1, 3, 4, 6])],
                                [voice(0, [0, 2]), voice(0, [1]), voice(0, [2])],
                                [junction([2, 1, 1], .major, nil)]))
        levels.append(try small("ps-s06-two-junctions",
                                [prism([1, 2, 3]), prism([4]), prism([2, 5], 1), prism([3, 4, 5], 2)],
                                [voice(0, [0, 1]), voice(5, [2]), voice(10, [3])],
                                [junction([1, 0, 0], .major, nil), junction([2, 1, 1], .minor, nil)]))
        levels.append(try small("ps-s07-listed-pair", [prism([1, 5]), prism([3, 4]), prism([7])],
                                [voice(0, [0]), voice(4, [1]), voice(6, [2])], [junction([1, 1, 1], .major, nil)],
                                pairs: [pair(0, 1, 1, 0)]))
        levels.append(try small("ps-s08-fixed-fails", [prism([1, 2]), prism([3]), prism([4])],
                                [voice(0, [1]), voice(0, [2]), voice(0, [0])],
                                [junction([0, 0, 0], .major, nil), junction([1, 1, 1], .major, nil)]))
        levels.append(try small("ps-s09-source-chord", [prism([1, 2, 3], 1), prism([3, 4, 5]), prism([5])],
                                [voice(0, [0]), voice(4, [1]), voice(7, [2])],
                                [junction([0, 0, 0], .major, 0), junction([1, 1, 1], .minor, nil)]))
        levels.append(try small("ps-s10-all-shared", [prism([1, 2, 3, 4]), prism([1, 2]), prism([3, 6])],
                                [voice(0, [0, 1]), voice(7, [0]), voice(4, [0, 2])],
                                [junction([1, 1, 1], .major, nil), junction([2, 1, 2], .minor, nil)]))
        levels.append(try small("ps-s11-diminished", [prism([1, 2, 3], 2), prism([1, 2, 3]), prism([1, 2, 3], 1)],
                                [voice(0, [0]), voice(2, [1]), voice(4, [2])], [junction([1, 1, 1], .diminished, 1)],
                                pairs: [pair(0, 0, 2, 1)]))
        levels.append(try small("ps-s12-augmented", [prism([2, 4, 6]), prism([1, 4]), prism([4])],
                                [voice(0, [0]), voice(1, [1]), voice(6, [2])],
                                [junction([1, 1, 1], .augmented, nil)]))
        levels.append(try small("ps-s13-quartal", [prism([1, 2]), prism([3, 5, 7]), prism([2, 4], 1), prism([1, 6])],
                                [voice(0, [0]), voice(3, [1]), voice(1, [2, 3])],
                                [junction([1, 1, 2], .quartal, nil)]))
        levels.append(try small("ps-s14-suspended", [prism([2, 5, 7]), prism([1, 4], 1), prism([3, 6, 9])],
                                [voice(0, [0]), voice(1, [1]), voice(0, [2])], [junction([1, 1, 1], .suspended, 2)]))
        levels.append(try small("ps-s15-shared-first", [prism([1, 2, 3, 4, 5]), prism([2, 3]), prism([4, 7])],
                                [voice(0, [1]), voice(1, [0]), voice(2, [0, 2])],
                                [junction([1, 1, 2], .major, nil)]))
        levels.append(try small("ps-s16-wrap", [prism([1, 2, 3, 4, 5, 6, 7]), prism([4]), prism([3, 7], 1)],
                                [voice(0, [0]), voice(0, [1]), voice(9, [2])], [junction([1, 1, 1], .major, 0)]))
        levels.append(try small("ps-s17-three-junctions",
                                [prism([1, 2]), prism([3, 4], 1), prism([1, 5]), prism([2, 3]), prism([7]),
                                 prism([4, 6])],
                                [voice(0, [0, 3]), voice(7, [1, 4]), voice(4, [2, 5])],
                                [junction([0, 0, 0], .major, nil), junction([1, 1, 1], .diminished, nil),
                                 junction([2, 2, 2], .suspended, nil)]))
        levels.append(try small("ps-s18-many-pairs", [prism([1, 2, 3]), prism([1, 2, 3]), prism([1, 2, 3]), prism([5])],
                                [voice(0, [0, 3]), voice(0, [1]), voice(8, [2])], [junction([2, 1, 1], .major, nil)],
                                pairs: [pair(0, 1, 1, 1), pair(0, 1, 2, 1), pair(1, 0, 2, 0), pair(0, 0, 2, 1)]))
        levels.append(try small("ps-s19-offset-shared", [prism([2, 3]), prism([1, 2, 4]), prism([5, 6])],
                                [voice(0, [0, 1]), voice(0, [1]), voice(2, [2])], [junction([2, 1, 1], .minor, nil)]))
        levels.append(try small("ps-s20-certified", [prism([1, 2, 3]), prism([6])],
                                [voice(0, [0]), voice(0, [0]), voice(6, [1])], [junction([1, 1, 1], .major, nil)],
                                impossible: true))
        levels.append(try small("ps-s21-tie", [prism([1, 2, 3], 1), prism([1, 2, 3], 1), prism([4])],
                                [voice(0, [0]), voice(4, [1]), voice(6, [2])], [junction([1, 1, 1], .major, nil)]))
        levels.append(try small("ps-s22-big-list",
                                [prism([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 6), prism([3]), prism([2, 9])],
                                [voice(0, [0]), voice(2, [1]), voice(4, [1, 2])], [junction([1, 1, 2], .minor, 2)]))
        return levels
    }

    /// The R03-G03-01 fixtures with at most ``settingsCap`` settings, plus the puzzle-test fixture.
    static func fixtureLevels() throws -> [Level] {
        var levels: [Level] = []
        for level in try Fixtures.fixtures() where settingsCount(level) <= settingsCap { levels.append(level) }
        levels.append(try PrismPuzzleFixture.level(id: "puzzle-small", budget: 10))
        return levels
    }

    /// Every level compared with the brute force.
    static func allLevels() throws -> [Level] {
        try fixtureLevels() + smallLevels()
    }

    // MARK: Brute force

    /// What the brute force over every setting finds.
    struct Brute {
        /// The solving setting of least turn distance (fewest changed, then least indices); nil when none solves.
        let target: [Int]?
        /// Its turn distance from the start (0 when none solves).
        let turns: Int
        /// The fewest changed prisms over the solving settings (0 when none solves).
        let fewestSets: Int
        /// Every solving setting (all prisms), in odometer order.
        let solving: [[Int]]
    }

    /// The number of settings: the product of the allowed-list lengths, capped just above ``settingsCap``.
    static func settingsCount(_ level: Level) -> Int {
        var product: Int = 1
        for prism in level.prisms {
            product *= prism.allowed.count
            if product > settingsCap { return settingsCap + 1 }
        }
        return product
    }

    /// The turn distance, written independently of the solver: Σ over all prisms of min(d, n − d) (0 for a fixed
    /// prism, whose n is 1).
    static func distance(_ level: Level, from a: [Int], to b: [Int]) -> Int {
        var total: Int = 0
        for p in 0..<level.prisms.count {
            let n: Int = level.prisms[p].allowed.count
            let d: Int = ((b[p] - a[p]) % n + n) % n
            total += min(d, n - d)
        }
        return total
    }

    /// The number of prisms whose index differs.
    static func changed(_ a: [Int], _ b: [Int]) -> Int {
        var count: Int = 0
        for p in 0..<a.count where a[p] != b[p] { count += 1 }
        return count
    }

    /// Every setting judged with `PrismSymphonyField.judge` only, in odometer order (the last prism fastest), from
    /// `start`. The first setting met wins a tie of (turns, changed), so the target is the lexicographically least.
    static func brute(_ level: Level, start: [Int]) -> Brute {
        var indices: [Int] = Array(repeating: 0, count: level.prisms.count)
        var solving: [[Int]] = []
        var target: [Int]? = nil
        var bestTurns: Int = 0
        var bestChanged: Int = 0
        var fewest: Int = 0
        for _ in 0..<settingsCount(level) {
            if PrismSymphonyField.judge(level, PrismSettings(indices: indices)).isSolved {
                let turns: Int = distance(level, from: start, to: indices)
                let moved: Int = changed(start, indices)
                if target == nil {
                    fewest = moved
                } else {
                    fewest = min(fewest, moved)
                }
                if target == nil || turns < bestTurns || (turns == bestTurns && moved < bestChanged) {
                    target = indices
                    bestTurns = turns
                    bestChanged = moved
                }
                solving.append(indices)
            }
            var p: Int = level.prisms.count - 1
            while p >= 0 {
                indices[p] += 1
                if indices[p] < level.prisms[p].allowed.count { break }
                indices[p] = 0
                p -= 1
            }
        }
        return Brute(target: target, turns: bestTurns, fewestSets: fewest, solving: solving)
    }

    /// The adjustable prisms' indices of a full setting (the certificate's variable values).
    static func variables(_ level: Level, _ indices: [Int]) -> [Int] {
        var result: [Int] = []
        for p in level.adjustablePrisms { result.append(indices[p]) }
        return result
    }

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: PrismSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: PrismSolverResult) -> PrismWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: PrismSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: PrismSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The parts of a result both search modes must agree on (not work, not the certificate).
    struct Summary: Equatable {
        let kind: String
        let target: [Int]
        let turns: [PrismMove]
        let fewestSets: Int
        let solving: Int
        let contrast: PrismContrast?
    }

    /// The summary of `result`.
    static func summary(_ result: PrismSolverResult) -> Summary {
        guard let w = witness(result) else {
            return Summary(kind: kind(result), target: [], turns: [], fewestSets: -1, solving: 0, contrast: nil)
        }
        return Summary(kind: kind(result), target: w.target.indices, turns: w.turns, fewestSets: w.fewestSets,
                       solving: w.solvingSettings, contrast: w.contrast)
    }

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: PrismSettings?, budget: Int) -> PrismSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Witness against the brute force

    @Test func levelCountsCoverTheTask() throws {
        let fixtures: [Level] = try Self.fixtureLevels()
        let small: [Level] = try Self.smallLevels()
        #expect(fixtures.count == 10)
        #expect(small.count == 22)
        for level in small { #expect(Self.settingsCount(level) <= 32) }
    }

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try Self.allLevels() {
            let start: [Int] = level.startSettings.indices
            let brute: Brute = Self.brute(level, start: start)
            let result: PrismSolverResult = try Solver.solve(level)
            guard let target = brute.target else {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
                continue
            }
            let expectedKind: String = brute.turns == 0 ? "trivial" : "solved"
            #expect(Self.kind(result) == expectedKind, "\(level.id)")
            guard let w = Self.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            #expect(w.target.indices == target, "\(level.id)")
            #expect(w.turnCount == brute.turns, "\(level.id)")
            #expect(w.fewestSets == brute.fewestSets, "\(level.id)")
            #expect(w.solvingSettings == brute.solving.count, "\(level.id)")
            #expect(w.isUnique == (brute.solving.count == 1), "\(level.id)")
            #expect(w.work >= 1 && w.work <= Solver.defaultBudget, "\(level.id)")
        }
    }

    @Test func turnsAreShortestSingleStepsInPrismOrder() throws {
        for level in try Self.allLevels() {
            guard let w = Self.witness(try Solver.solve(level)) else { continue }
            let puzzle: PrismSymphonyPuzzle = PrismSymphonyPuzzle(level: level)
            var state: PrismSettings = level.startSettings
            var lastPrism: Int = -1
            for turn in w.turns {
                #expect(turn.delta == 1 || turn.delta == -1, "\(level.id)")
                #expect(turn.prism >= lastPrism, "\(level.id): prism order")
                lastPrism = turn.prism
                guard let next = puzzle.apply(turn, to: state) else {
                    Issue.record("\(level.id): turn refused")
                    break
                }
                state = next
            }
            #expect(state == w.target, "\(level.id)")
            #expect(w.turnCount == Self.distance(level, from: level.startSettings.indices, to: w.target.indices))
            for p in level.adjustablePrisms {
                let n: Int = level.prisms[p].allowed.count
                let d: Int = ((w.target.indices[p] - level.startSettings.indices[p]) % n + n) % n
                var plus: Int = 0
                var minus: Int = 0
                for turn in w.turns where turn.prism == p {
                    if turn.delta == 1 { plus += 1 } else { minus += 1 }
                }
                if d <= n - d {
                    #expect(plus == d && minus == 0, "\(level.id) prism \(p)")
                } else {
                    #expect(minus == n - d && plus == 0, "\(level.id) prism \(p)")
                }
            }
        }
    }

    @Test func certificatesListTheBruteForceSolutions() throws {
        for level in try Self.allLevels() {
            let result: PrismSolverResult = try Solver.solve(level)
            guard let certificate = Self.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            var sizes: [Int] = []
            for p in level.adjustablePrisms { sizes.append(level.prisms[p].allowed.count) }
            #expect(certificate.domainSizes == sizes, "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            var expected: [[Int]] = []
            for setting in Self.brute(level, start: level.startSettings.indices).solving {
                expected.append(Self.variables(level, setting))
            }
            #expect(certificate.solutions == expected, "\(level.id)")
        }
    }

    @Test func otherStartsMatchBruteForce() throws {
        for level in try Self.smallLevels() {
            let zeros: [Int] = Array(repeating: 0, count: level.prisms.count)
            let brute: Brute = Self.brute(level, start: zeros)
            let result: PrismSolverResult = try Solver.solve(level, start: PrismSettings(indices: zeros))
            guard let target = brute.target else {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
                continue
            }
            let w: PrismWitness? = Self.witness(result)
            #expect(w?.target.indices == target, "\(level.id)")
            #expect(w?.turnCount == brute.turns, "\(level.id)")
            #expect(w?.fewestSets == brute.fewestSets, "\(level.id)")
            let fromTarget: PrismSolverResult = try Solver.solve(level, start: PrismSettings(indices: target))
            #expect(Self.kind(fromTarget) == "trivial", "\(level.id)")
            #expect(Self.witness(fromTarget)?.target.indices == target, "\(level.id)")
            #expect(Self.witness(fromTarget)?.turns.isEmpty == true, "\(level.id)")
            #expect(Self.witness(fromTarget)?.fewestSets == 0, "\(level.id)")
            #expect(Self.witness(fromTarget)?.solvingSettings == brute.solving.count, "\(level.id)")
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try Self.allLevels() {
            let first: PrismSolverResult = try Solver.solve(level)
            let second: PrismSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Propagation

    @Test func propagatingEqualsPlainEnumeration() throws {
        for level in try Self.allLevels() {
            let propagating: PrismSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                                  checkAtFullDepth: false)
            let plain: PrismSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                            checkAtFullDepth: true)
            #expect(Self.summary(propagating) == Self.summary(plain), "\(level.id)")
            #expect(propagating == (try Solver.solve(level)), "\(level.id)")
            var nodes: Int = 1
            var layer: Int = 1
            for p in level.adjustablePrisms {
                layer *= level.prisms[p].allowed.count
                nodes += layer
            }
            #expect(Self.work(plain) == nodes, "\(level.id)")
            #expect(Self.work(propagating) <= nodes, "\(level.id)")
            let plainSolutions: [[Int]]? = Self.certificate(plain)?.solutions
            let propagatingSolutions: [[Int]]? = Self.certificate(propagating)?.solutions
            #expect(plainSolutions == propagatingSolutions, "\(level.id)")
        }
    }

    @Test func onlySolutionNeedsTheSharedPrismSetLast() throws {
        let level: Level = try Self.small("ps-s05-shared-last")
        let variables: [Int] = level.adjustablePrisms
        let expectedVariables: [Int] = [0, 1, 2]
        #expect(variables == expectedVariables)
        let depths: [Int] = Solver.decisionDepths(level)
        let expectedDepths: [Int] = [3, 3]
        #expect(depths == expectedDepths)
        let w: PrismWitness? = Self.witness(try Solver.solve(level))
        let target: [Int] = [2, 0, 3]
        #expect(w?.target.indices == target)
        #expect(w?.isUnique == true)
        let turns: [PrismMove] = [PrismMove(prism: 0, delta: -1), PrismMove(prism: 2, delta: -1)]
        #expect(w?.turns == turns)
    }

    @Test func decisionDepthsHandWorked() throws {
        // ps-s06: variables P0, P2, P3 (P1 fixed). Junction 0 at [1, 0, 0] reads A's P0 → 1; junction 1 at
        // [2, 1, 1] reads P0, P1, P2, P3 → P3 is variable 2 → 3. No pairs.
        // ps-s10: variables P0, P1, P2. Junction 0 at [1, 1, 1] reads P0 on every voice → 1; junction 1 at
        // [2, 1, 2] reads P0, P1 (A), P0 (B), P0, P2 (C) → 3; P0 implies (A1, B1), (A1, C1), (B1, C1), each → 1.
        // ps-s18: variables P0, P1, P2 (P3 fixed). Junction at [2, 1, 1] reads P0, P3, P1, P2 → 3; listed pairs
        // (A1, B1) P0, P1 → 2; (A1, C1) P0, P2 → 3; (B0, C0) nothing → 0; (A0, C1) P2 → 3.
        let ids: [String] = ["ps-s06-two-junctions", "ps-s10-all-shared", "ps-s18-many-pairs"]
        let expected: [[Int]] = [[1, 3], [1, 3, 1, 1, 1], [3, 2, 3, 0, 3]]
        for index in 0..<ids.count {
            let level: Level = try Self.small(ids[index])
            let depths: [Int] = Solver.decisionDepths(level)
            #expect(depths == expected[index], "\(ids[index])")
            #expect(Solver.constraintCount(level) == expected[index].count, "\(ids[index])")
        }
    }

    // MARK: Named outcomes

    @Test func namedLevelsHaveTheirOutcomes() throws {
        let ids: [String] = [
            "ps-s01-unique", "ps-s02-multi", "ps-s13-quartal", "ps-s15-shared-first", "ps-s16-wrap",
            "ps-s18-many-pairs", "ps-s21-tie", "ps-s22-big-list",
        ]
        let targets: [[Int]] = [[0, 1, 1], [0, 2, 0], [0, 0, 1, 1], [3, 0, 0], [6, 0, 0], [0, 1, 0, 0], [0, 1, 0],
                                [1, 0, 0]]
        let counts: [Int] = [1, 3, 2, 2, 1, 3, 3, 1]
        let turnCounts: [Int] = [2, 1, 1, 2, 2, 1, 1, 5]
        for index in 0..<ids.count {
            let result: PrismSolverResult = try Solver.solve(try Self.small(ids[index]))
            #expect(Self.kind(result) == "solved", "\(ids[index])")
            let w: PrismWitness? = Self.witness(result)
            #expect(w?.target.indices == targets[index], "\(ids[index])")
            #expect(w?.solvingSettings == counts[index], "\(ids[index])")
            #expect(w?.turnCount == turnCounts[index], "\(ids[index])")
        }
        let wrap: PrismWitness? = Self.witness(try Solver.solve(try Self.small("ps-s16-wrap")))
        let wrapTurns: [PrismMove] = [PrismMove(prism: 0, delta: -1), PrismMove(prism: 2, delta: 1)]
        #expect(wrap?.turns == wrapTurns)
        let big: PrismWitness? = Self.witness(try Solver.solve(try Self.small("ps-s22-big-list")))
        let bigTurns: [PrismMove] = Array(repeating: PrismMove(prism: 0, delta: -1), count: 5)
        #expect(big?.turns == bigTurns)
        let tie: PrismWitness? = Self.witness(try Solver.solve(try Self.small("ps-s15-shared-first")))
        #expect(tie?.fewestSets == 1)
        #expect(Self.witness(try Solver.solve(try Self.small("ps-s01-unique")))?.isUnique == true)
        #expect(Self.witness(try Solver.solve(try Self.small("ps-s02-multi")))?.isUnique == false)
    }

    @Test func trivialAndUnsolvableLevels() throws {
        let trivial: PrismSolverResult = try Solver.solve(try Self.small("ps-s04-trivial"))
        #expect(Self.kind(trivial) == "trivial")
        let start: [Int] = [1, 0, 0]
        #expect(Self.witness(trivial)?.target.indices == start)
        #expect(Self.witness(trivial)?.turns.isEmpty == true)
        #expect(Self.witness(trivial)?.fewestSets == 0)
        for id in ["ps-s03-unsolvable", "ps-s08-fixed-fails", "ps-s20-certified"] {
            let result: PrismSolverResult = try Solver.solve(try Self.small(id))
            #expect(Self.kind(result) == "unsolvable", "\(id)")
            #expect(Self.certificate(result)?.solutions.isEmpty == true, "\(id)")
        }
    }

    @Test func fixedPartFailingEndsAtTheRoot() throws {
        let level: Level = try Self.small("ps-s08-fixed-fails")
        let depths: [Int] = Solver.decisionDepths(level)
        let expectedDepths: [Int] = [0, 1]
        #expect(depths == expectedDepths)
        let expected: ProductRefutation = ProductRefutation(domainSizes: [2],
                                                            entries: [.deadEnd(prefix: [], constraint: 0)])
        let result: PrismSolverResult = try Solver.solve(level)
        #expect(result == .unsolvable(work: 1, certificate: expected))
    }

    @Test func certifiedImpossibleLevelsAreJudgedLikeAnyLevel() throws {
        let certified: Level = try Self.small("ps-s20-certified")
        #expect(certified.certifiedImpossible)
        let result: PrismSolverResult = try Solver.solve(certified)
        #expect(Self.kind(result) == "unsolvable")
        // ps-08-impossible (R03-G03-01) sets the flag on the solvable triad to test the play's failed(.impossible)
        // status; the solver does not read the flag, so it finds the triad's witness (a level defect for curricula).
        let flagged: Level = try Fixtures.base(id: "ps-08-impossible", impossible: true)
        let witness: PrismWitness? = Self.witness(try Solver.solve(flagged))
        let triad: [Int] = [1, 1, 1, 0, 0, 0]
        #expect(witness?.target.indices == triad)
    }

    // MARK: Contrast

    @Test func contrastIsTheFirstBreakingMove() throws {
        for level in try Self.allLevels() {
            guard let w = Self.witness(try Solver.solve(level)) else { continue }
            var expected: PrismContrast? = nil
            search: for p in level.adjustablePrisms {
                for delta in [-1, 1] {
                    let n: Int = level.prisms[p].allowed.count
                    var indices: [Int] = w.target.indices
                    indices[p] = ((indices[p] + delta) % n + n) % n
                    let judgement: PrismJudgement = PrismSymphonyField.judge(level, PrismSettings(indices: indices))
                    if judgement.isSolved { continue }
                    let block: PrismBlock
                    if let junction = judgement.firstUnsounded {
                        block = .unsoundedChord(junction: junction)
                    } else if let conflict = judgement.conflicts.first {
                        block = .conflict(conflict)
                    } else {
                        Issue.record("\(level.id): a judgement that neither solves nor blocks")
                        continue
                    }
                    expected = PrismContrast(move: PrismMove(prism: p, delta: delta), block: block)
                    break search
                }
            }
            #expect(w.contrast == expected, "\(level.id)")
        }
    }

    @Test func everySettingSolvingGivesNoContrast() throws {
        // minimal (R03-G03-01): one prism on all three voices transposes a major chord, so both settings solve.
        let result: PrismSolverResult = try Solver.solve(try Fixtures.minimal())
        #expect(Self.kind(result) == "trivial")
        #expect(Self.witness(result)?.contrast == nil)
        #expect(Self.witness(result)?.solvingSettings == 2)
    }

    // MARK: Budget and refusals

    @Test func budgetIsHonoured() throws {
        let level: Level = try Self.small("ps-s10-all-shared")
        #expect(try Solver.solve(level, budget: 1) == .undecided(work: 1))
        #expect(try Solver.solve(level, budget: 2) == .undecided(work: 2))
        let ample: PrismSolverResult = try Solver.solve(level, budget: 10_000)
        #expect(ample == (try Solver.solve(level)))
        #expect(Self.kind(ample) == "solved")
        let needed: Int = Self.work(ample)
        #expect(try Solver.solve(level, budget: needed) == ample)
        #expect(try Solver.solve(level, budget: needed - 1) == .undecided(work: needed - 1))
        // minimal: no constraint cuts a branch (both settings solve), so the work is the root and two assignments.
        #expect(Self.work(try Solver.solve(try Fixtures.minimal())) == 3)
        #expect(Self.kind(try Solver.solve(try Fixtures.minimal(), budget: Solver.maxBudget)) == "trivial")
    }

    @Test func refusalsCarryTheReasonCode() throws {
        let level: Level = try PrismPuzzleFixture.level(id: "puzzle-small", budget: 10)
        let starts: [PrismSettings?] = [
            nil, nil, nil,
            PrismSettings(indices: [0, 0]),
            PrismSettings(indices: [7, 0, 1]),
            PrismSettings(indices: [0, 0, -1]),
            PrismSettings(indices: [0, 1, 1]),
        ]
        let budgets: [Int] = [0, -1, Solver.maxBudget + 1, 100, 100, 100, 100]
        let errors: [PrismSolverError] = [
            .budget(0), .budget(-1), .budget(100_000_001), .start("count"), .start("prism 0"), .start("prism 2"),
            .start("prism 1"),
        ]
        for index in 0..<errors.count {
            let error: PrismSolverError? = Self.refusal(level, start: starts[index], budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g03.solver", "refusal \(index)")
        }
        // The budget is checked before the start.
        #expect(Self.refusal(level, start: PrismSettings(indices: []), budget: 0) == .budget(0))
        #expect(Self.refusal(level, start: PrismSettings(indices: [3, 0, 1]), budget: 1) == nil)
    }
}
