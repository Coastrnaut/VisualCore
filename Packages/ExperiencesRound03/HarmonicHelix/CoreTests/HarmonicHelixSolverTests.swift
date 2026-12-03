// HarmonicHelixSolverTests — feature R03-G01-02 T-R03G0102-003 (agent A) (FR-R03G0102-001 … 007, 010, 011;
// SC-R03G0102-001 … 004, 006, 007; clarifications 1, 2, 3 and 5; research D2, D4; contracts/solver.md). The solver
// against an in-test brute force that uses only `judge`: every R03-G01-01 fixture level with at most 65,536 settings
// and 24 small levels drawn from the fixed seed 0x52303347303102 (1–3 spirals, 1–4 dials of 4, 8 or 16 steps, at most
// 512 settings, rings centred on the samples of a drawn setting so most are solvable, some with a sphere volume or a
// spin) give the same target, move count and solving count; `judge` equals the AND of `spiralHolds` on every setting;
// turns are in dial order, the shorter way round, + on a half; the budget cut, `unsolvable` and `trivial` with exact
// work; the contrast is the first failing candidate and its reason is the block a commit reports; the no-contrast
// path (internal `contrast` on a level where every setting solves: a solved result always has a contrast, because the
// turn back towards the start is closer and so cannot solve); six refusals with "r3-g01.solver"; and
// `PuzzleValidator.certify` agrees (valid, shortest == moves) on at least 5 small levels. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixSolverTests {
    typealias Level = HarmonicHelixLevel
    typealias Solver = HarmonicHelixSolver

    /// The fixed seed of the small levels.
    static let seed: UInt64 = 0x52303347303102
    /// The number of small seeded levels.
    static let seededCount: Int = 24
    /// The largest settings product of a seeded level.
    static let seededCap: Int = 512

    // MARK: Brute force

    /// What the brute force over every level setting finds.
    struct Brute {
        /// The solving setting of least circular distance, lexicographically least on a tie; nil when none solves.
        let target: [Int]?
        /// Its circular distance from the start.
        let moves: Int
        /// The number of solving settings.
        let count: Int
        /// Whether the start solves.
        let startSolves: Bool
        /// Settings where `judge` and the AND of `spiralHolds` disagree.
        let mismatches: Int
    }

    /// The product of all dial steps, or nil beyond `Int`.
    static func settingsCount(_ level: Level) -> Int? {
        var product: Int = 1
        for dial in level.dials {
            let (next, overflow): (Int, Bool) = product.multipliedReportingOverflow(by: dial.steps)
            if overflow { return nil }
            product = next
        }
        return product
    }

    /// The dials' start steps.
    static func starts(_ level: Level) -> [Int] {
        var result: [Int] = []
        for dial in level.dials { result.append(dial.start) }
        return result
    }

    /// Σ min(d, steps − d) over the dials.
    static func distance(_ level: Level, from a: [Int], to b: [Int]) -> Int {
        var total: Int = 0
        for d in 0..<level.dials.count {
            let steps: Int = level.dials[d].steps
            let forward: Int = ((b[d] - a[d]) % steps + steps) % steps
            total += min(forward, steps - forward)
        }
        return total
    }

    /// Enumerates every level setting lexicographically (first dial slowest) with `judge` only.
    static func bruteForce(_ level: Level) -> Brute {
        let start: [Int] = starts(level)
        let total: Int = settingsCount(level) ?? 0
        var setting: [Int] = Array(repeating: 0, count: level.dials.count)
        var target: [Int]? = nil
        var best: Int = Int.max
        var count: Int = 0
        var mismatches: Int = 0
        for _ in 0..<total {
            let solved: Bool = HarmonicHelixField.judge(level, steps: setting).isSolved
            var all: Bool = true
            for spiral in 0..<level.spirals.count
            where !HarmonicHelixField.spiralHolds(level, spiral: spiral, steps: setting) {
                all = false
            }
            if all != solved { mismatches += 1 }
            if solved {
                count += 1
                let d: Int = distance(level, from: start, to: setting)
                if d < best {
                    best = d
                    target = setting
                }
            }
            var i: Int = level.dials.count - 1
            while i >= 0 {
                setting[i] += 1
                if setting[i] < level.dials[i].steps { break }
                setting[i] = 0
                i -= 1
            }
        }
        let startSolves: Bool = HarmonicHelixField.judge(level, steps: start).isSolved
        return Brute(target: target, moves: target == nil ? 0 : best, count: count, startSolves: startSolves,
                     mismatches: mismatches)
    }

    /// The work of a full search: one unit per spiral plus each spiral's settings product.
    static func fullWork(_ level: Level) -> Int {
        var work: Int = level.spirals.count
        for spiral in 0..<level.spirals.count {
            var product: Int = 1
            for dial in level.dials where dial.spiral == spiral { product *= dial.steps }
            work += product
        }
        return work
    }

    // MARK: Checks

    /// The contrast by the contract: the first ±1 candidate from `target` (dial order, +1 then −1) that fails.
    static func expectedContrast(_ level: Level, target: [Int]) -> HelixContrast? {
        for dial in 0..<level.dials.count {
            let steps: Int = level.dials[dial].steps
            let deltas: [Int] = [1, -1]
            for delta in deltas {
                var setting: [Int] = target
                setting[dial] = ((target[dial] + delta) % steps + steps) % steps
                let judgement: HelixJudgement = HarmonicHelixField.judge(level, steps: setting)
                if !judgement.isSolved {
                    return HelixContrast(move: HelixMove(dial: dial, delta: delta),
                                         reason: HarmonicHelixPlay.block(of: judgement))
                }
            }
        }
        return nil
    }

    /// Turns in dial order, all of one sign per dial, as many as the circular distance, + exactly when d ≤ steps − d.
    static func checkTurns(_ level: Level, witness: HelixWitness, label: String) {
        let start: [Int] = starts(level)
        #expect(witness.moves == witness.turns.count, "\(label)")
        var previousDial: Int = -1
        for turn in witness.turns {
            #expect(turn.dial >= previousDial, "\(label): dial order")
            previousDial = turn.dial
        }
        for d in 0..<level.dials.count {
            let steps: Int = level.dials[d].steps
            let forward: Int = ((witness.target[d] - start[d]) % steps + steps) % steps
            var plus: Int = 0
            var minus: Int = 0
            for turn in witness.turns where turn.dial == d {
                if turn.delta == 1 { plus += 1 } else if turn.delta == -1 { minus += 1 }
            }
            if forward == 0 {
                #expect(plus == 0 && minus == 0, "\(label): dial \(d) unturned")
            } else if forward <= steps - forward {
                #expect(plus == forward && minus == 0, "\(label): dial \(d) goes + \(forward)")
            } else {
                #expect(minus == steps - forward && plus == 0, "\(label): dial \(d) goes − \(steps - forward)")
            }
        }
        let puzzle: HarmonicHelixPuzzle = HarmonicHelixPuzzle(level: level)
        var state: [Int] = start
        for turn in witness.turns {
            guard let next = puzzle.apply(turn, to: state) else {
                Issue.record("\(label): turn refused")
                return
            }
            state = next
        }
        #expect(state == witness.target, "\(label): turns reach the target")
    }

    /// The contrast is the first failing candidate; its reason is the block a commit of it reports.
    static func checkContrast(_ level: Level, witness: HelixWitness, label: String) {
        let expected: HelixContrast? = expectedContrast(level, target: witness.target)
        #expect(witness.contrast == expected, "\(label): contrast")
        #expect(witness.noContrast == (witness.contrast == nil), "\(label): noContrast flag")
        // The turn back towards the start is one move closer, so it cannot solve: a solved witness has a contrast.
        #expect(witness.contrast != nil, "\(label): a solved witness has a contrast")
        guard let contrast = witness.contrast else { return }
        let steps: Int = level.dials[contrast.move.dial].steps
        var setting: [Int] = witness.target
        setting[contrast.move.dial] = ((setting[contrast.move.dial] + contrast.move.delta) % steps + steps) % steps
        let judgement: HelixJudgement = HarmonicHelixField.judge(level, steps: setting)
        #expect(!judgement.isSolved, "\(label): contrast does not solve")
        #expect(contrast.reason == HarmonicHelixPlay.block(of: judgement), "\(label): block rule")
        if level.certifiedImpossible || witness.moves + 1 >= level.budget { return }
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: level)
        var tick: Int = 0
        for turn in witness.turns {
            _ = play.apply(.turn(dial: turn.dial, by: turn.delta, tick: tick))
            tick += 1
        }
        #expect(play.state.steps == witness.target, "\(label): play reaches the target")
        _ = play.apply(.turn(dial: contrast.move.dial, by: contrast.move.delta, tick: tick))
        _ = play.apply(.commit(tick: tick + 1))
        #expect(play.state.status == .blocked(contrast.reason), "\(label): commit reports the contrast reason")
    }

    /// Solves `level` from its starts with the default budget and compares with the brute force.
    static func check(_ level: Level, label: String) throws -> HelixSolveResult {
        let brute: Brute = bruteForce(level)
        #expect(brute.mismatches == 0, "\(label): judge equals the AND of spiralHolds")
        let result: HelixSolveResult = try Solver.solve(level)
        switch result {
        case .trivial(let work):
            #expect(brute.startSolves, "\(label): trivial")
            #expect(work == level.spirals.count, "\(label): trivial work")
        case .unsolvable(let work):
            #expect(brute.count == 0, "\(label): unsolvable")
            #expect(work > level.spirals.count && work <= fullWork(level), "\(label): unsolvable work")
        case .undecided(let work):
            Issue.record("\(label): undecided with work \(work)")
        case .solved(let witness):
            #expect(!brute.startSolves, "\(label): start does not solve")
            #expect(witness.target == brute.target, "\(label): target")
            #expect(witness.moves == brute.moves, "\(label): moves")
            #expect(witness.solvingSettings == UInt64(brute.count), "\(label): solving settings")
            #expect(witness.work == fullWork(level), "\(label): work")
            checkTurns(level, witness: witness, label: label)
            checkContrast(level, witness: witness, label: label)
        }
        return result
    }

    // MARK: Levels

    /// A deterministic draw from `SplitMix64`.
    struct Draw {
        var generator: SplitMix64
        /// 0 … n − 1.
        mutating func int(_ n: Int) -> Int { Int(generator.next() % UInt64(n)) }
    }

    /// The 24 small seeded levels.
    static func seededLevels() throws -> [Level] {
        var draw: Draw = Draw(generator: SplitMix64(seed: seed))
        let stepChoices: [Int] = [4, 8, 16]
        var levels: [Level] = []
        for index in 0..<seededCount {
            let spiralCount: Int = 1 + draw.int(3)
            var spirals: [HelixSpiral] = []
            for _ in 0..<spiralCount {
                let amplitude: Int32 = Int32(2_048 + 1_024 * draw.int(3))
                let frequency: Int32 = draw.int(2) == 0 ? 512 : 1_024
                let samples: Int = 16 + 8 * draw.int(3)
                spirals.append(HelixSpiral(x: [Harmonic(amplitude: amplitude, frequency: frequency, phase: 16_384)],
                                           y: [Harmonic(amplitude: amplitude, frequency: frequency, phase: 0)],
                                           rise: 32, samples: samples))
            }
            let dialCount: Int = 1 + draw.int(4)
            var dials: [HelixDial] = []
            var product: Int = 1
            for d in 0..<dialCount {
                var steps: Int = stepChoices[draw.int(3)]
                var reserve: Int = 1
                for _ in (d + 1)..<dialCount { reserve *= 4 }
                while steps > 4 && product * steps * reserve > seededCap { steps /= 2 }
                product *= steps
                let axis: HelixAxis = draw.int(2) == 0 ? .x : .y
                dials.append(HelixDial(spiral: draw.int(spiralCount), axis: axis, harmonic: 0, steps: steps,
                                       start: draw.int(steps)))
            }
            var chosen: [Int] = []
            var other: [Int] = []
            for dial in dials {
                chosen.append(draw.int(dial.steps))
                other.append(draw.int(dial.steps))
            }
            let probeRing: HelixRing = HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 0, y: 0, z: 0), radius: 1)
            let probe: Level = try Level(id: "seed-probe", spirals: spirals, dials: dials, rings: [probeRing],
                                         volumes: [], budget: 50, spin: 0)
            var rings: [HelixRing] = []
            for s in 0..<spiralCount {
                let points: [GridPoint] = HarmonicHelixField.samples(probe, spiral: s, steps: chosen, spinTick: 0)
                let samples: Int = spirals[s].samples
                let first: Int = 2 + draw.int(samples / 2 - 2)
                rings.append(HelixRing(spiral: s, order: 0, centre: points[first], radius: 64))
                if draw.int(2) == 0 {
                    let second: Int = first + samples / 4
                    rings.append(HelixRing(spiral: s, order: 1, centre: points[second], radius: 64))
                }
            }
            var volumes: [HelixVolume] = []
            if index % 4 == 3 {
                let points: [GridPoint] = HarmonicHelixField.samples(probe, spiral: 0, steps: other, spinTick: 0)
                let p: GridPoint = points[spirals[0].samples / 2]
                volumes.append(HelixVolume(a: p, b: p, radius: 48))
            }
            let spin: Int = index % 6 == 5 ? 64 : 0
            levels.append(try Level(id: "seed-\(index)", spirals: spirals, dials: dials, rings: rings,
                                    volumes: volumes, budget: 50, spin: spin))
        }
        return levels
    }

    /// The puzzle tests' small level (two dials of 8 steps; exactly [3, 0], [3, 4], [5, 0], [5, 4] solve).
    static func small() throws -> Level {
        try HarmonicHelixPuzzleTests.level(id: "solver-small")
    }

    /// Two copies of the small level's spiral, each with its two dials and the same ring: 2 · 64 spiral settings.
    static func twoSpirals() throws -> Level {
        let one: Level = try small()
        var dials: [HelixDial] = one.dials
        for dial in one.dials {
            dials.append(HelixDial(spiral: 1, axis: dial.axis, harmonic: dial.harmonic, steps: dial.steps,
                                   start: dial.start))
        }
        let ring: HelixRing = one.rings[0]
        let rings: [HelixRing] = [ring, HelixRing(spiral: 1, order: 0, centre: ring.centre, radius: ring.radius)]
        return try Level(id: "solver-two", spirals: [one.spirals[0], one.spirals[0]], dials: dials, rings: rings,
                         volumes: [], budget: 20, spin: 0)
    }

    /// The refusal of a solve, or nil when it succeeds.
    static func refusal(_ level: Level, start: [Int]?, budget: Int) -> HarmonicHelixSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Tests

    @Test func constants() {
        #expect(Solver.defaultBudget == 1_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.solvingCap == 1 << 62)
    }

    @Test func fixtureLevelsMatchBruteForce() throws {
        let levels: [Level] = try HarmonicHelixLevelTests.fixtures()
        var checked: Int = 0
        for level in levels {
            guard let count = Self.settingsCount(level), count <= 65_536 else { continue }
            _ = try Self.check(level, label: level.id)
            checked += 1
        }
        // Fixtures 5 (262,144 settings) and 6 (the maximal level) are beyond 65,536; the other eight are checked.
        #expect(checked == 8)
    }

    @Test func seededLevelsMatchBruteForce() throws {
        let levels: [Level] = try Self.seededLevels()
        #expect(levels.count == Self.seededCount)
        var solved: Int = 0
        for level in levels {
            #expect((Self.settingsCount(level) ?? Int.max) <= Self.seededCap, "\(level.id): small")
            let result: HelixSolveResult = try Self.check(level, label: level.id)
            if case .solved = result { solved += 1 }
        }
        // Rings sit on the samples of a drawn setting, so most levels are solvable.
        #expect(solved >= 8, "solved \(solved) of \(levels.count)")
    }

    @Test func smallLevelWitness() throws {
        let level: Level = try Self.small()
        let result: HelixSolveResult = try Solver.solve(level)
        guard case .solved(let witness) = result else {
            Issue.record("expected solved, got \(result)")
            return
        }
        let up: HelixMove = HelixMove(dial: 0, delta: 1)
        #expect(witness.target == [3, 0])
        #expect(witness.turns == [up, up, up])
        #expect(witness.moves == 3)
        #expect(witness.solvingSettings == 4)
        #expect(witness.work == 1 + 64)
        #expect(witness.contrast == HelixContrast(move: up, reason: .ringMissed(spiral: 0, order: 0)))
        #expect(!witness.noContrast)
        Self.checkContrast(level, witness: witness, label: "small")
    }

    @Test func shorterWayRoundAndHalf() throws {
        let level: Level = try Self.small()
        // From [7, 0]: dial 0 to 5 is 2 back (−), the closer of 3 (4 forward) and 5.
        let back: HelixSolveResult = try Solver.solve(level, start: [7, 0])
        guard case .solved(let witnessBack) = back else {
            Issue.record("expected solved, got \(back)")
            return
        }
        let down: HelixMove = HelixMove(dial: 0, delta: -1)
        #expect(witnessBack.target == [5, 0])
        #expect(witnessBack.turns == [down, down])
        // From [3, 2]: dial 1 to 0 or 4 is 2 either way; the lexicographic tie-break takes 0, reached by −.
        let tie: HelixSolveResult = try Solver.solve(level, start: [3, 2])
        guard case .solved(let witnessTie) = tie else {
            Issue.record("expected solved, got \(tie)")
            return
        }
        let downY: HelixMove = HelixMove(dial: 1, delta: -1)
        #expect(witnessTie.target == [3, 0])
        #expect(witnessTie.turns == [downY, downY])
        // An exact half goes +: the turns between [1, 0] and [5, 0] on 8 steps are four + turns.
        let half: [HelixMove] = Solver.turnsBetween(level, from: [1, 0], to: [5, 0])
        let up: HelixMove = HelixMove(dial: 0, delta: 1)
        #expect(half == [up, up, up, up])
        let halfBack: [HelixMove] = Solver.turnsBetween(level, from: [5, 0], to: [1, 0])
        #expect(halfBack == [up, up, up, up])
    }

    @Test func budgetCutIsExact() throws {
        let level: Level = try Self.twoSpirals()
        // 2 units for the start judgement, 64 for spiral 0; spiral 1 needs 64 more.
        let cut: HelixSolveResult = try Solver.solve(level, budget: 2 + 64 + 63)
        #expect(cut == .undecided(work: 66))
        let ample: HelixSolveResult = try Solver.solve(level, budget: 2 + 64 + 64)
        guard case .solved(let witness) = ample else {
            Issue.record("expected solved, got \(ample)")
            return
        }
        #expect(witness.work == 130)
        #expect(witness.target == [3, 0, 3, 0])
        #expect(witness.moves == 6)
        #expect(witness.solvingSettings == 16)
        let byDefault: HelixSolveResult = try Solver.solve(level)
        #expect(byDefault == ample)
        // One spiral: the start judgement costs 1, the 64 settings do not fit in the remaining 63.
        let one: HelixSolveResult = try Solver.solve(try Self.small(), budget: 64)
        #expect(one == .undecided(work: 1))
        // A budget below the spiral count stops before any judgement.
        let none: HelixSolveResult = try Solver.solve(level, budget: 1)
        #expect(none == .undecided(work: 0))
    }

    @Test func unsolvableLevel() throws {
        let far: HelixRing = HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 900_000, y: 0, z: 0), radius: 1)
        let level: Level = try HarmonicHelixLevelTests.base(id: "solver-unsolvable", rings: [far])
        let result: HelixSolveResult = try Solver.solve(level)
        #expect(result == .unsolvable(work: 1 + 64))
        let brute: Brute = Self.bruteForce(level)
        #expect(brute.count == 0)
    }

    @Test func trivialStart() throws {
        let level: Level = try Self.small()
        let result: HelixSolveResult = try Solver.solve(level, start: [3, 0])
        #expect(result == .trivial(work: 1))
        let two: HelixSolveResult = try Solver.solve(try Self.twoSpirals(), start: [5, 4, 3, 0])
        #expect(two == .trivial(work: 2))
    }

    @Test func noContrastWhenEveryNeighbourSolves() throws {
        // One ring of the largest radius around the whole short spiral: every setting passes it, nothing touches.
        let ring: HelixRing = HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 0, y: 0, z: 256), radius: 262_144)
        let dial: HelixDial = HarmonicHelixLevelTests.dial(steps: 8)
        let level: Level = try HarmonicHelixLevelTests.base(id: "solver-open", dials: [dial], rings: [ring])
        for step in 0..<8 {
            let solved: Bool = HarmonicHelixField.judge(level, steps: [step]).isSolved
            #expect(solved, "step \(step)")
        }
        let none: HelixContrast? = Solver.contrast(level, target: [2])
        #expect(none == nil)
        let result: HelixSolveResult = try Solver.solve(level)
        #expect(result == .trivial(work: 1))
    }

    @Test func refusalsCarryTheReasonCode() throws {
        let level: Level = try Self.small()
        var refusals: [HarmonicHelixSolverError?] = []
        refusals.append(Self.refusal(level, start: nil, budget: 0))
        refusals.append(Self.refusal(level, start: nil, budget: -1))
        refusals.append(Self.refusal(level, start: nil, budget: 100_000_001))
        refusals.append(Self.refusal(level, start: [0], budget: 1_000))
        refusals.append(Self.refusal(level, start: [8, 0], budget: 1_000))
        refusals.append(Self.refusal(level, start: [0, -1], budget: 1_000))
        let expected: [HarmonicHelixSolverError] = [
            .budget(0), .budget(-1), .budget(100_000_001), .start("count"), .start("dial 0"), .start("dial 1"),
        ]
        #expect(refusals.count == expected.count)
        for index in 0..<expected.count {
            #expect(refusals[index] == expected[index], "refusal \(index)")
            #expect(refusals[index]?.reasonCode == "r3-g01.solver", "refusal \(index)")
        }
        // The budget is checked before the start; the largest budget is accepted.
        let both: HarmonicHelixSolverError? = Self.refusal(level, start: [0], budget: 0)
        #expect(both == .budget(0))
        let largest: HarmonicHelixSolverError? = Self.refusal(level, start: nil, budget: Solver.maxBudget)
        #expect(largest == nil)
    }

    @Test func certifyAgreesWithTheWitness() throws {
        var levels: [Level] = [try Self.small(), try Self.twoSpirals()]
        levels.append(contentsOf: try Self.seededLevels())
        var certified: Int = 0
        for level in levels {
            if certified >= 6 { break }
            let result: HelixSolveResult = try Solver.solve(level)
            guard case .solved(let witness) = result else { continue }
            let puzzle: HarmonicHelixPuzzle = HarmonicHelixPuzzle(level: level)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: witness.moves)
            let puzzleLevel: PuzzleLevel<HarmonicHelixPuzzle> = try PuzzleLevel<HarmonicHelixPuzzle>(
                rulesID: puzzle.rulesID, start: Self.starts(level), solution: witness.turns, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
            #expect(certificate.verdict == .valid, "\(level.id)")
            #expect(certificate.shortest == witness.moves, "\(level.id)")
            certified += 1
        }
        #expect(certified >= 5)
    }
}
