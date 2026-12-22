// StandingWaveGardenCounterexampleTests — feature R03-G10-01 T-R03G1001-014 (agent D) (User Stories 3 and 5;
// FR-R03G1001-007, -010; SC-R03G1001-006, -007, -008; spec §Certified fixture, §Counterexamples 1–3;
// contracts/standing-wave-garden-core.md). The certified fixture and the three counterexamples, each checked twice: by
// the kernel (field, play, puzzle, `ProductSearch`, `RefutationChecker`) and by a plain-integer model in this file that
// never calls the kernel (`PlainGarden`):
//
// - a seed at X on a wall has height 0; in bed b (a < X < e, L = e − a, mode m, amplitude A) its height is
//   A · S[q mod 48] with q = floor((48 · m · (X − a) + L) / (2 · L)) (24 · m · (X − a) / L rounded half away from
//   zero; the numerator is positive) and the pinned table S of decision 2;
// - the first failure: per seed in position order a height outside lo … hi (constraint s); then the first thorn in
//   stored order whose band meets min(0, h) … max(0, h) of its seed, bounds inclusive (constraint seeds + t).
//
// `r03-g10-fx-small`: width 24, budget 6; walls 6 … 10 from 8 and 14 … 18 from 16; beds modes {1, 2, 3} from 1,
// amplitudes 3, 2, 4; seeds (1, 40 … 44), (11, 20 … 24), (12, 28 … 32), (18, 50 … 54). The start heights are 18, 30,
// 32, 44 (fails on seed 0); of 675 settings only walls 9, 17 with modes 3, 1, 2 solves (heights 42, 22, 30, 52), 4
// moves away; every height of every setting lies in −40 … 64 (both ends reached).
// Counterexample 1: width 12, wall 4 … 8 from 6, bed 0 mode 1 (fixed), bed 1 modes {1, 2} from 1, amplitudes 4, 4,
// seeds (2, 62 … 64), (10, 62 … 64): all 10 settings fail (8 on seed 0, 2 on seed 1). With bed 0's modes {1, 2} only
// wall 8 with modes 2, 1 solves, of 20 settings, 3 moves away.
// Counterexample 2: the fixture at walls 9, 18 and modes 3, 1, 2 has heights 42, 20, 28, 0 (seed 3 on wall 1, beside
// bed 2's crest of 56 at position 19) and fails seedOutsideSocket(3, 0).
// Counterexample 3: the fixture with a thorn (seed 1, 8 … 12) fails thornSnagged(0, 0, 22) at the fixture's solution;
// all 675 settings are refuted (585 on seed 0, 78 on seed 1, 6 on seed 2, 5 on seed 3, 1 on the thorn).
// Every number was confirmed by an independent exact enumeration (agent D's model) on 2026-12-22. Explicit types,
// plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import StandingWaveGardenCore

/// A garden in plain integers, judged without the kernel (see the file header). Seeds are rows (position, lo, hi),
/// thorns rows (seed, lo, hi).
fileprivate struct PlainGarden {
    static let table: [Int] = [0, 2, 4, 6, 8, 10, 11, 13, 14, 15, 15, 16, 16, 16, 15, 15, 14, 13, 11, 10, 8, 6, 4, 2,
                               0, -2, -4, -6, -8, -10, -11, -13, -14, -15, -15, -16, -16, -16, -15, -15, -14, -13,
                               -11, -10, -8, -6, -4, -2]
    let width: Int
    let amplitudes: [Int]
    let seeds: [[Int]]
    let thorns: [[Int]]

    /// The height at garden position `position` (1 … width − 1) for wall positions `walls` and bed modes `modes`.
    func height(at position: Int, walls: [Int], modes: [Int]) -> Int {
        if walls.contains(position) { return 0 }
        var bounds: [Int] = [0]
        bounds.append(contentsOf: walls)
        bounds.append(width)
        var bed: Int = 0
        while bounds[bed + 1] < position { bed += 1 }
        let left: Int = bounds[bed]
        let length: Int = bounds[bed + 1] - left
        let q: Int = (48 * modes[bed] * (position - left) + length) / (2 * length)
        return amplitudes[bed] * Self.table[q % 48]
    }

    func heights(walls: [Int], modes: [Int]) -> [Int] {
        var result: [Int] = []
        for seed in seeds { result.append(height(at: seed[0], walls: walls, modes: modes)) }
        return result
    }

    /// The first failure as text and its constraint number (nil when solved).
    func judgement(walls: [Int], modes: [Int]) -> (text: String, constraint: Int?) {
        let heights: [Int] = heights(walls: walls, modes: modes)
        for index in 0..<seeds.count where heights[index] < seeds[index][1] || heights[index] > seeds[index][2] {
            return ("seedOutsideSocket:\(index),\(heights[index])", index)
        }
        for index in 0..<thorns.count {
            let thorn: [Int] = thorns[index]
            let low: Int = min(0, heights[thorn[0]])
            let high: Int = max(0, heights[thorn[0]])
            if low <= thorn[2] && thorn[1] <= high {
                return ("thornSnagged:\(index),\(low),\(high)", seeds.count + index)
            }
        }
        return ("solved", nil)
    }
}

/// The plain twins of the shared fixtures (`GardenFixtures`, defined in StandingWaveGardenLevelTests.swift).
fileprivate enum PlainFixtures {
    static let smallSeeds: [[Int]] = [[1, 40, 44], [11, 20, 24], [12, 28, 32], [18, 50, 54]]
    static let small: PlainGarden = PlainGarden(width: 24, amplitudes: [3, 2, 4], seeds: smallSeeds, thorns: [])
    static let thorn: PlainGarden = PlainGarden(width: 24, amplitudes: [3, 2, 4], seeds: smallSeeds,
                                                thorns: [[1, 8, 12]])
    static let oneMode: PlainGarden = PlainGarden(width: 12, amplitudes: [4, 4], seeds: [[2, 62, 64], [10, 62, 64]],
                                                  thorns: [])
}

@Suite struct StandingWaveGardenCounterexampleTests {
    typealias Field = StandingWaveGardenField
    typealias Puzzle = StandingWaveGardenPuzzle
    typealias Level = StandingWaveGardenLevel

    /// The fixture's unique solution: walls 9, 17; modes 3, 1, 2.
    static let solution: GardenSetting = GardenSetting(walls: [9, 17], modes: [3, 1, 2])

    /// One setting of a level with its domain indices in `Field.variables` order.
    struct Enumerated {
        let values: [Int]
        let setting: GardenSetting
    }

    /// Every setting of `level` in odometer order of `Field.variables` (first variable slowest), built from the start
    /// setting by writing each variable's domain value.
    static func allSettings(_ level: Level) -> [Enumerated] {
        let variables: [GardenDial] = Field.variables(level)
        var domains: [[Int]] = []
        for variable in variables { domains.append(Field.domain(level, variable)) }
        var products: [[Int]] = [[]]
        for domain in domains {
            var next: [[Int]] = []
            for prefix in products {
                for index in 0..<domain.count { next.append(prefix + [index]) }
            }
            products = next
        }
        let start: GardenSetting = level.startSetting
        var result: [Enumerated] = []
        for values in products {
            var walls: [Int] = start.walls
            var modes: [Int] = start.modes
            for position in 0..<variables.count {
                let value: Int = domains[position][values[position]]
                switch variables[position] {
                case .wall(let index): walls[index] = value
                case .mode(let bed): modes[bed] = value
                }
            }
            result.append(Enumerated(values: values, setting: GardenSetting(walls: walls, modes: modes)))
        }
        return result
    }

    /// The kernel judgement in the plain model's text form.
    static func text(_ judgement: GardenJudgement) -> String {
        switch judgement {
        case .solved: "solved"
        case .seedOutsideSocket(let seed, let height): "seedOutsideSocket:\(seed),\(height)"
        case .thornSnagged(let thorn, let low, let high): "thornSnagged:\(thorn),\(low),\(high)"
        case .impossible: "impossible"
        }
    }

    /// The settings `physicalJudge` calls solved. Every readout height and physical judgement must agree with the
    /// plain garden; on every full prefix `firstViolation` must give the plain first failure's constraint (seed s → s,
    /// thorn t → seeds + t; nil exactly when solving) and `violates` must confirm it. `judge` equals `physicalJudge`
    /// except on a certified-impossible level, where it is `impossible`.
    fileprivate static func solvingSettings(_ level: Level, _ plain: PlainGarden) -> [GardenSetting] {
        var result: [GardenSetting] = []
        for entry in Self.allSettings(level) {
            let line: String = entry.setting.line
            let walls: [Int] = entry.setting.walls
            let modes: [Int] = entry.setting.modes
            let expected: (text: String, constraint: Int?) = plain.judgement(walls: walls, modes: modes)
            #expect(Field.readout(level, entry.setting).heights == plain.heights(walls: walls, modes: modes), "\(line)")
            let physical: GardenJudgement = Field.physicalJudge(level, entry.setting)
            #expect(Self.text(physical) == expected.text, "\(line)")
            let judged: GardenJudgement = Field.judge(level, entry.setting)
            #expect(judged == (level.certifiedImpossible ? GardenJudgement.impossible : physical), "\(line)")
            let violation: Int? = Field.firstViolation(level, prefix: entry.values)
            #expect(violation == expected.constraint, "\(line)")
            if let constraint = violation {
                #expect(Field.violates(level, prefix: entry.values, constraint: constraint), "\(line)")
            }
            if physical == .solved { result.append(entry.setting) }
        }
        return result
    }

    /// A proper prefix that `firstViolation` refutes names a real constraint, is confirmed by `violates` and has no
    /// solving completion.
    static func checkPrefixSoundness(_ level: Level) {
        let settings: [Enumerated] = Self.allSettings(level)
        let variableCount: Int = Field.variables(level).count
        guard variableCount > 1 else { return }
        for length in 0..<variableCount {
            var checked: Set<[Int]> = []
            for entry in settings {
                let prefix: [Int] = Array(entry.values.prefix(length))
                guard !checked.contains(prefix) else { continue }
                checked.insert(prefix)
                guard let constraint = Field.firstViolation(level, prefix: prefix) else { continue }
                #expect(constraint >= 0 && constraint < Field.constraintCount(level), "prefix \(prefix)")
                #expect(Field.violates(level, prefix: prefix, constraint: constraint), "prefix \(prefix)")
                for other in settings where Array(other.values.prefix(length)) == prefix {
                    #expect(Field.physicalJudge(level, other.setting) != .solved, "prefix \(prefix) has a solution")
                }
            }
        }
    }

    /// The fewest puzzle moves from the start to a solved setting by breadth-first search over `Puzzle.moves`,
    /// with the solved setting reached; nil when none is reachable.
    static func fewestMoves(_ level: Level) -> (depth: Int, setting: GardenSetting)? {
        let puzzle: Puzzle = Puzzle(level: level)
        var queue: [GardenSetting] = [puzzle.start]
        var depths: [Int] = [0]
        var seen: Set<GardenSetting> = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: GardenSetting = queue[head]
            let depth: Int = depths[head]
            head += 1
            if puzzle.isSolved(state) { return (depth, state) }
            for move in puzzle.moves(in: state) {
                guard let next = puzzle.apply(move, to: state), !seen.contains(next) else { continue }
                seen.insert(next)
                queue.append(next)
                depths.append(depth + 1)
            }
        }
        return nil
    }

    /// An exhaustive `ProductSearch` with the prefix judgement, its refutation checked by `RefutationChecker`
    /// against `violates` and the kernel's physical judgement; returns the solutions found as domain indices.
    static func searchAndVerify(_ level: Level) throws -> [[Int]] {
        var sizes: [Int] = []
        for variable in Field.variables(level) { sizes.append(Field.domain(level, variable).count) }
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Field.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == found.count)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return found
        }
        #expect(refutation.solutions == found)
        var byValues: [[Int]: GardenSetting] = [:]
        for entry in Self.allSettings(level) { byValues[entry.values] = entry.setting }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Field.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (setting: [Int]) -> Bool in
                guard let garden = byValues[setting] else { return false }
                return Field.physicalJudge(level, garden) == .solved
            })
        #expect(solutions == found.count)
        return found
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [StandingWaveGardenAction]) -> StandingWaveGardenPlay {
        var play: StandingWaveGardenPlay = StandingWaveGardenPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    /// The fixture's 4-move witness as play actions on ticks 1 … 4, then a commit on tick 5.
    static let witnessActions: [StandingWaveGardenAction] = [.step(control: "wall0.position", direction: 1, tick: 1),
                                                             .step(control: "wall1.position", direction: 1, tick: 2),
                                                             .step(control: "bed0.mode", direction: -1, tick: 3),
                                                             .step(control: "bed2.mode", direction: 1, tick: 4),
                                                             .commit(tick: 5)]

    // MARK: - r03-g10-fx-small (SC-R03G1001-006)

    @Test func smallFixtureSolvesAtExactlyOneOfSixHundredSeventyFiveSettings() throws {
        let level: Level = try GardenFixtures.fxSmall()
        #expect(level.id == "r03-g10-fx-small")
        let variables: [GardenDial] = Field.variables(level)
        #expect(variables == [.mode(bed: 0), .wall(index: 0), .mode(bed: 1), .wall(index: 1), .mode(bed: 2)])
        var controls: [String] = []
        for variable in variables { controls.append(variable.controlID) }
        #expect(controls == ["bed0.mode", "wall0.position", "bed1.mode", "wall1.position", "bed2.mode"])
        #expect(Field.domain(level, .wall(index: 0)) == [6, 7, 8, 9, 10])
        #expect(Field.domain(level, .wall(index: 1)) == [14, 15, 16, 17, 18])
        for bed in 0..<3 { #expect(Field.domain(level, .mode(bed: bed)) == [1, 2, 3]) }
        #expect(level.settingCount == 675)
        #expect(Self.allSettings(level).count == 675)
        #expect(Self.solvingSettings(level, PlainFixtures.small) == [Self.solution])
        let readout: GardenReadout = Field.readout(level, Self.solution)
        #expect(readout.heights == [42, 22, 30, 52])
        #expect(readout.places == [.bed(0), .bed(1), .bed(1), .bed(2)])
        var lengths: [Int] = []
        for bed in readout.beds { lengths.append(bed.length) }
        #expect(lengths == [9, 8, 7])
        // The whole garden at the solution (positions 1 … 23; 9 and 17 are the walls), plain model only.
        let garden: [Int] = [42, 42, 0, -42, -42, 0, 42, 42, 0, 12, 22, 30, 32, 30, 22, 12, 0, 52, 60, 24, -24, -60,
                             -52]
        var plainGarden: [Int] = []
        for position in 1..<24 {
            plainGarden.append(PlainFixtures.small.height(at: position, walls: [9, 17], modes: [3, 1, 2]))
        }
        #expect(plainGarden == garden)
    }

    @Test func smallFixtureStartFailsOnSeedZeroAtHeightEighteen() throws {
        let level: Level = try GardenFixtures.fxSmall()
        #expect(level.startSetting == GardenSetting(walls: [8, 16], modes: [1, 1, 1]))
        #expect(Field.readout(level, level.startSetting).heights == [18, 30, 32, 44])
        #expect(PlainFixtures.small.heights(walls: [8, 16], modes: [1, 1, 1]) == [18, 30, 32, 44])
        let expected: GardenJudgement = .seedOutsideSocket(seed: 0, height: 18)
        #expect(Field.judge(level, level.startSetting) == expected)
        #expect(PlainFixtures.small.judgement(walls: [8, 16], modes: [1, 1, 1]).text == "seedOutsideSocket:0,18")
        let play: StandingWaveGardenPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .failedCommit(expected))
    }

    @Test func smallFixtureHeightsStayWithinMinusFortyAndSixtyFour() throws {
        let level: Level = try GardenFixtures.fxSmall()
        var lowest: Int = Int.max
        var highest: Int = Int.min
        var plainLowest: Int = Int.max
        var plainHighest: Int = Int.min
        for entry in Self.allSettings(level) {
            for height in Field.readout(level, entry.setting).heights {
                lowest = min(lowest, height)
                highest = max(highest, height)
            }
            let plain: [Int] = PlainFixtures.small.heights(walls: entry.setting.walls, modes: entry.setting.modes)
            for height in plain {
                plainLowest = min(plainLowest, height)
                plainHighest = max(plainHighest, height)
            }
        }
        #expect(lowest == -40)
        #expect(highest == 64)
        #expect(plainLowest == -40)
        #expect(plainHighest == 64)
    }

    @Test func smallFixtureFewestMovesIsFourAndTheWitnessSolves() throws {
        let level: Level = try GardenFixtures.fxSmall()
        let found: (depth: Int, setting: GardenSetting)? = Self.fewestMoves(level)
        #expect(found?.depth == 4)
        #expect(found?.setting == Self.solution)
        #expect(Field.dialSteps(level, from: level.startSetting, to: Self.solution) == 4)
        let witness: [Puzzle.Move] = [Puzzle.Move(dial: .wall(index: 0), direction: 1),
                                      Puzzle.Move(dial: .wall(index: 1), direction: 1),
                                      Puzzle.Move(dial: .mode(bed: 0), direction: -1),
                                      Puzzle.Move(dial: .mode(bed: 2), direction: 1)]
        let puzzle: Puzzle = Puzzle(level: level)
        var state: GardenSetting = puzzle.start
        for move in witness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness move refused: \(move)")
                return
            }
            state = next
        }
        #expect(state == Self.solution)
        #expect(puzzle.isSolved(state))
        // The witness played through `StandingWaveGardenPlay` and committed solves the level (bed 0: 1 → 3 on the
        // ring).
        let play: StandingWaveGardenPlay = Self.played(level, Self.witnessActions)
        #expect(play.setting == Self.solution)
        #expect(play.moves == 4)
        #expect(play.outcome == .solved)
    }

    @Test func smallFixtureProductSearchFindsTheOneSolution() throws {
        let level: Level = try GardenFixtures.fxSmall()
        // Domain indices: bed 0 mode 3 is 2, wall 0 at 9 is 3, bed 1 mode 1 is 0, wall 1 at 17 is 3, bed 2 mode 2 is 1.
        #expect(try Self.searchAndVerify(level) == [[2, 3, 0, 3, 1]])
    }

    // MARK: - Counterexample 1: one ringing mode cannot crest at both ends (SC-R03G1001-007)

    @Test func oneModeRefutesEverySetting() throws {
        let level: Level = try GardenFixtures.cxOneMode()
        #expect(level.id == "r03-g10-cx-one-mode")
        #expect(level.certifiedImpossible)
        #expect(Field.variables(level) == [.wall(index: 0), .mode(bed: 1)])
        #expect(level.settingCount == 10)
        #expect(Self.allSettings(level).count == 10)
        #expect(Self.solvingSettings(level, PlainFixtures.oneMode).isEmpty)
        // Seed 0 crests (64) only at wall 4, where seed 1 sits at 44 (mode 1) or −64 (mode 2).
        var onSeedZero: Int = 0
        var onSeedOne: [String] = []
        for entry in Self.allSettings(level) {
            switch Field.physicalJudge(level, entry.setting) {
            case .seedOutsideSocket(let seed, let height):
                if seed == 0 { onSeedZero += 1 } else { onSeedOne.append("\(seed),\(height) at \(entry.setting.line)") }
            default:
                Issue.record("unexpected judgement at \(entry.setting.line)")
            }
        }
        #expect(onSeedZero == 8)
        #expect(onSeedOne.count == 2)
        let modeOne: GardenSetting = GardenSetting(walls: [4], modes: [1, 1])
        let modeTwo: GardenSetting = GardenSetting(walls: [4], modes: [1, 2])
        #expect(Field.physicalJudge(level, modeOne) == .seedOutsideSocket(seed: 1, height: 44))
        #expect(Field.physicalJudge(level, modeTwo) == .seedOutsideSocket(seed: 1, height: -64))
        Self.checkPrefixSoundness(level)
    }

    @Test func oneModeProductSearchRefutesEverySetting() throws {
        let level: Level = try GardenFixtures.cxOneMode()
        var sizes: [Int] = []
        for variable in Field.variables(level) { sizes.append(Field.domain(level, variable).count) }
        #expect(sizes == [5, 2])
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 1_000, keepLimit: 1_000,
            violated: { (prefix: [Int]) -> Int? in Field.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == 0)
        #expect(found.isEmpty)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return
        }
        #expect(refutation.solutions.isEmpty)
        // Whether a prefix prunes early is the kernel's choice; every dead end names one of the two seeds.
        for entry in refutation.entries {
            switch entry {
            case .deadEnd(let prefix, let constraint): #expect(constraint == 0 || constraint == 1, "prefix \(prefix)")
            case .solution(let setting): Issue.record("solution \(setting) in an impossible level")
            }
        }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Field.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (_: [Int]) -> Bool in false })
        #expect(solutions == 0)
    }

    @Test func oneModeCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try GardenFixtures.cxOneMode()
        #expect(Field.judge(level, level.startSetting) == .impossible)
        let play: StandingWaveGardenPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .impossible)
        // `certifiedImpossible` is not a constraint: at the start (wall 6, index 2; mode 1, index 0) seed 0 is at 56.
        #expect(Field.physicalJudge(level, level.startSetting) == .seedOutsideSocket(seed: 0, height: 56))
        #expect(Field.firstViolation(level, prefix: [2, 0]) == 0)
    }

    @Test func oneModeTunedSolvesUniquelyThreeMovesAway() throws {
        let level: Level = try GardenFixtures.cxOneModeTuned()
        #expect(level.id == "r03-g10-cx-one-mode-tuned")
        #expect(!level.certifiedImpossible)
        #expect(Field.variables(level) == [.mode(bed: 0), .wall(index: 0), .mode(bed: 1)])
        #expect(level.settingCount == 20)
        let expected: GardenSetting = GardenSetting(walls: [8], modes: [2, 1])
        #expect(Self.solvingSettings(level, PlainFixtures.oneMode) == [expected])
        #expect(Field.readout(level, expected).heights == [64, 64])
        let found: (depth: Int, setting: GardenSetting)? = Self.fewestMoves(level)
        #expect(found?.depth == 3)
        #expect(found?.setting == expected)
        #expect(Field.dialSteps(level, from: level.startSetting, to: expected) == 3)
        // Domain indices: bed 0 mode 2 is 1, wall at 8 is 4, bed 1 mode 1 is 0.
        #expect(try Self.searchAndVerify(level) == [[1, 4, 0]])
        Self.checkPrefixSoundness(level)
    }

    // MARK: - Counterexample 2: a seed on a wall rests (SC-R03G1001-008)

    @Test func seedOnAWallRestsBesideATallCrest() throws {
        let level: Level = try GardenFixtures.fxSmall()
        let setting: GardenSetting = GardenSetting(walls: [9, 18], modes: [3, 1, 2])
        let readout: GardenReadout = Field.readout(level, setting)
        #expect(readout.heights == [42, 20, 28, 0])
        #expect(readout.places == [.bed(0), .bed(1), .bed(1), .wall(1)])
        #expect(readout.places[3] == .wall(1))
        // Bed 2 (18 … 24, mode 2, amplitude 4) crests at 56 one cell right of the seed (plain model).
        #expect(PlainFixtures.small.height(at: 19, walls: [9, 18], modes: [3, 1, 2]) == 56)
        let expected: GardenJudgement = .seedOutsideSocket(seed: 3, height: 0)
        #expect(Field.judge(level, setting) == expected)
        #expect(PlainFixtures.small.judgement(walls: [9, 18], modes: [3, 1, 2]).text == "seedOutsideSocket:3,0")
        // Constraint numbering: seed 3 is constraint 3 (indices bed 0 mode 3 → 2, wall 9 → 3, mode 1 → 0,
        // wall 18 → 4, mode 2 → 1).
        #expect(Field.firstViolation(level, prefix: [2, 3, 0, 4, 1]) == 3)
        #expect(Field.violates(level, prefix: [2, 3, 0, 4, 1], constraint: 3))
        // The same board reached by play: 5 dial steps within the budget of 6; play stays open.
        let play: StandingWaveGardenPlay = Self.played(level, [.step(control: "wall0.position", direction: 1, tick: 1),
                                                               .step(control: "wall1.position", direction: 1, tick: 2),
                                                               .step(control: "wall1.position", direction: 1, tick: 3),
                                                               .step(control: "bed0.mode", direction: -1, tick: 4),
                                                               .step(control: "bed2.mode", direction: 1, tick: 5),
                                                               .commit(tick: 6)])
        #expect(play.setting == setting)
        #expect(play.moves == 5)
        #expect(play.outcome == .failedCommit(expected))
    }

    // MARK: - Counterexample 3: a seed that rises through a thorn brushed it (SC-R03G1001-008)

    @Test func riseThroughAThornBrushesIt() throws {
        let level: Level = try GardenFixtures.cxThorn()
        #expect(level.id == "r03-g10-cx-thorn")
        #expect(level.certifiedImpossible)
        let readout: GardenReadout = Field.readout(level, Self.solution)
        // Seed 1 ends at 22, clear of 8 … 12, but its rise sweeps 0 … 22.
        #expect(readout.heights[1] == 22)
        #expect(readout.sweeps == [0...22])
        let expected: GardenJudgement = .thornSnagged(thorn: 0, low: 0, high: 22)
        #expect(Field.physicalJudge(level, Self.solution) == expected)
        #expect(Field.judge(level, Self.solution) == .impossible)
        #expect(PlainFixtures.thorn.judgement(walls: [9, 17], modes: [3, 1, 2]).text == "thornSnagged:0,0,22")
        // Constraint numbering: thorn 0 of 4 seeds is 4 + 0 = 4.
        #expect(Field.constraintCount(level) == 5)
        #expect(Field.firstViolation(level, prefix: [2, 3, 0, 3, 1]) == 4)
        #expect(Field.violates(level, prefix: [2, 3, 0, 3, 1], constraint: 4))
        // Committing the fixture's witness on the certified level reports `impossible`.
        let play: StandingWaveGardenPlay = Self.played(level, Self.witnessActions)
        #expect(play.setting == Self.solution)
        #expect(play.outcome == .impossible)
    }

    @Test func thornRefutesAllSixHundredSeventyFiveSettings() throws {
        let level: Level = try GardenFixtures.cxThorn()
        #expect(level.settingCount == 675)
        #expect(Self.solvingSettings(level, PlainFixtures.thorn).isEmpty)
        var counts: [Int] = [0, 0, 0, 0, 0]
        for entry in Self.allSettings(level) {
            guard let constraint = Field.firstViolation(level, prefix: entry.values) else {
                Issue.record("no violation at \(entry.setting.line)")
                continue
            }
            guard constraint >= 0 && constraint < counts.count else {
                Issue.record("constraint \(constraint) at \(entry.setting.line)")
                continue
            }
            counts[constraint] += 1
        }
        #expect(counts == [585, 78, 6, 5, 1])
        #expect(try Self.searchAndVerify(level).isEmpty)
    }
}
