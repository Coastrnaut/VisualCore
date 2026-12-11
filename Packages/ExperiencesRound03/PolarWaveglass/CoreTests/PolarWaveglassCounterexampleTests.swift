// PolarWaveglassCounterexampleTests — feature R03-G09-01 T-R03G0901-014 (agent D) (User Stories 3 and 5;
// FR-R03G0901-007, -010; SC-R03G0901-006, -007, -008; spec §Certified fixture, §Counterexamples 1–3;
// contracts/polar-waveglass-core.md; analyze amendment A1). The certified fixture and the three counterexamples, each
// checked twice: by the kernel (rim, play, puzzle, `PuzzleValidator`, `ProductSearch`, `RefutationChecker`) and by a
// plain-integer model in this file that never calls the kernel (`PlainDisk`):
//
// - r(j) = base + Σ amplitude · C[(petals · j − twist) mod 24] with the pinned table C of decision 2;
// - crests are strict cyclic maxima; a shard on sector s is crossed when min … max of r(s), r(s + 1 mod 24) meets
//   its band (bounds inclusive);
// - the first failure: per gate in order a missing crest, then a crest outside the window; then the first stray
//   crest by spoke; then the first crossed shard in stored order. Constraints: gate g → g, stray crest → gates,
//   shard s → gates + 1 + s.
//
// `r03-g09-fx-small`: base 72, budget 6; lens 0 petals {2, 3, 4} from 4, amplitude {1, 2, 3} from 2, twist
// adjustable from 10; lens 1 fixed at petals 1, amplitude 1, twist 23; gates (3, 94 … 98), (11, 70 … 74),
// (19, 94 … 98); shard (6, 60 … 64). Of 216 settings only (3, 1, 9) solves; the start fails gateMissed(0) with crests
// 2, 8, 15, 21; fewest moves 3 (petals −1, amplitude −1, twist −1); the smallest radius of all settings is 8.
// Counterexample 1: base 64, one lens petals 2 (fixed), amplitude {1, 2} from 1, twist adjustable from 0; gates
// (1, 90 … 94), (11, 68 … 72). All 48 settings fail on gate 0; with a second lens (petals 1, amplitude 1, twist
// adjustable from 0) only the start with that twist at 3 solves, of 1,152 settings, 3 moves away.
// Counterexample 2: the fixture at (3, 2, 9) has crests 3, 11, 19 and fails crestOutsideWindow(0, 112).
// Counterexample 3: the fixture with a second shard (1, 88 … 92) fails shardCrossed(1, 86, 94) at (3, 1, 9); all 216
// settings are refuted.
// Every number was confirmed by an independent exact enumeration on 2026-12-11. Explicit types, plain loops; every
// case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

/// A disk in plain integers, judged without the kernel (see the file header). Lenses, gates and shards are rows of
/// integers: lens (petals, amplitude, twist), gate (spoke, lo, hi), shard (sector, lo, hi).
fileprivate struct PlainDisk {
    static let table: [Int] = [16, 15, 14, 11, 8, 4, 0, -4, -8, -11, -14, -15,
                               -16, -15, -14, -11, -8, -4, 0, 4, 8, 11, 14, 15]
    let base: Int
    let gates: [[Int]]
    let shards: [[Int]]

    func radii(_ lenses: [[Int]]) -> [Int] {
        var result: [Int] = []
        for spoke in 0..<24 {
            var radius: Int = base
            for lens in lenses {
                let index: Int = ((lens[0] * spoke - lens[2]) % 24 + 24) % 24
                radius += lens[1] * Self.table[index]
            }
            result.append(radius)
        }
        return result
    }

    func crests(_ radii: [Int]) -> [Int] {
        var result: [Int] = []
        for spoke in 0..<24 where radii[spoke] > radii[(spoke + 23) % 24] && radii[spoke] > radii[(spoke + 1) % 24] {
            result.append(spoke)
        }
        return result
    }

    /// The first failure as text and its constraint number (nil when solved).
    func judgement(_ lenses: [[Int]]) -> (text: String, constraint: Int?) {
        let radii: [Int] = radii(lenses)
        let crests: [Int] = crests(radii)
        for index in 0..<gates.count {
            let gate: [Int] = gates[index]
            if !crests.contains(gate[0]) { return ("gateMissed:\(index)", index) }
            let radius: Int = radii[gate[0]]
            if radius < gate[1] || radius > gate[2] { return ("crestOutsideWindow:\(index),\(radius)", index) }
        }
        var gateSpokes: [Int] = []
        for gate in gates { gateSpokes.append(gate[0]) }
        for spoke in crests where !gateSpokes.contains(spoke) {
            return ("strayCrest:\(spoke),\(radii[spoke])", gates.count)
        }
        for index in 0..<shards.count {
            let shard: [Int] = shards[index]
            let a: Int = radii[shard[0]]
            let b: Int = radii[(shard[0] + 1) % 24]
            let low: Int = min(a, b)
            let high: Int = max(a, b)
            if low <= shard[2] && shard[1] <= high {
                return ("shardCrossed:\(index),\(low),\(high)", gates.count + 1 + index)
            }
        }
        return ("solved", nil)
    }
}

/// The certified fixture and the counterexamples (file header) as kernel levels and plain disks.
enum PolarWaveglassCounterexampleFixture {
    typealias Level = PolarWaveglassLevel

    static let fixedLens: Level.Lens = Level.Lens(petals: 1, allowedPetals: [1], amplitude: 1, allowedAmplitudes: [1],
                                                  twist: 23, twistAdjustable: false)
    static let smallGates: [Level.Gate] = [Level.Gate(spoke: 3, lo: 94, hi: 98), Level.Gate(spoke: 11, lo: 70, hi: 74),
                                           Level.Gate(spoke: 19, lo: 94, hi: 98)]

    /// `r03-g09-fx-small` (spec §Certified fixture) started at lens 0 = (`petals`, `amplitude`, `twist`);
    /// `sweptShard` adds counterexample 3's shard (sector 1, 88 … 92) after the fixture's own.
    static func small(petals: Int = 4, amplitude: Int = 2, twist: Int = 10,
                      sweptShard: Bool = false) throws -> Level {
        let lens: Level.Lens = Level.Lens(petals: petals, allowedPetals: [2, 3, 4], amplitude: amplitude,
                                          allowedAmplitudes: [1, 2, 3], twist: twist, twistAdjustable: true)
        var shards: [Level.Shard] = [Level.Shard(sector: 6, lo: 60, hi: 64)]
        if sweptShard { shards.append(Level.Shard(sector: 1, lo: 88, hi: 92)) }
        return try Level(id: sweptShard ? "r03-g09-cx-swept-shard" : "r03-g09-fx-small", base: 72,
                         lenses: [lens, fixedLens], gates: smallGates, shards: shards, budget: 6)
    }

    /// Counterexample 1 (one lens cannot bloom unevenly); `secondLens` adds the adjustable 1-petal lens.
    static func oneLens(certifiedImpossible: Bool = false, secondLens: Bool = false) throws -> Level {
        var lenses: [Level.Lens] = [Level.Lens(petals: 2, allowedPetals: [2], amplitude: 1, allowedAmplitudes: [1, 2],
                                               twist: 0, twistAdjustable: true)]
        if secondLens {
            lenses.append(Level.Lens(petals: 1, allowedPetals: [1], amplitude: 1, allowedAmplitudes: [1], twist: 0,
                                     twistAdjustable: true))
        }
        let gates: [Level.Gate] = [Level.Gate(spoke: 1, lo: 90, hi: 94), Level.Gate(spoke: 11, lo: 68, hi: 72)]
        return try Level(id: secondLens ? "r03-g09-cx-two-lenses" : "r03-g09-cx-one-lens", base: 64, lenses: lenses,
                         gates: gates, shards: [], budget: 6, certifiedImpossible: certifiedImpossible)
    }

    fileprivate static let smallPlain: PlainDisk = PlainDisk(
        base: 72, gates: [[3, 94, 98], [11, 70, 74], [19, 94, 98]], shards: [[6, 60, 64]])
    fileprivate static let sweptPlain: PlainDisk = PlainDisk(
        base: 72, gates: [[3, 94, 98], [11, 70, 74], [19, 94, 98]], shards: [[6, 60, 64], [1, 88, 92]])
    fileprivate static let oneLensPlain: PlainDisk = PlainDisk(base: 64, gates: [[1, 90, 94], [11, 68, 72]],
                                                               shards: [])
}

@Suite struct PolarWaveglassCounterexampleTests {
    typealias Fixture = PolarWaveglassCounterexampleFixture
    typealias Rim = PolarWaveglassRim
    typealias Puzzle = PolarWaveglassPuzzle

    /// One setting of a level with its domain indices in `Rim.variables` order.
    struct Enumerated {
        let values: [Int]
        let setting: PolarSetting
    }

    /// Every setting of `level` in odometer order of `Rim.variables` (first variable slowest), built from the start
    /// setting by writing each variable's domain value.
    static func allSettings(_ level: PolarWaveglassLevel) -> [Enumerated] {
        let variables: [PolarVariable] = Rim.variables(level)
        var domains: [[Int]] = []
        for variable in variables { domains.append(Rim.domain(level, variable)) }
        var products: [[Int]] = [[]]
        for domain in domains {
            var next: [[Int]] = []
            for prefix in products {
                for index in 0..<domain.count { next.append(prefix + [index]) }
            }
            products = next
        }
        let start: PolarSetting = level.startSetting
        var result: [Enumerated] = []
        for values in products {
            var petals: [Int] = start.petals
            var amplitudes: [Int] = start.amplitudes
            var twists: [Int] = start.twists
            for position in 0..<variables.count {
                let variable: PolarVariable = variables[position]
                let value: Int = domains[position][values[position]]
                switch variable.dial {
                case .petals: petals[variable.lens] = value
                case .amplitude: amplitudes[variable.lens] = value
                case .twist: twists[variable.lens] = value
                }
            }
            result.append(Enumerated(values: values,
                                     setting: PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists)))
        }
        return result
    }

    /// A setting as plain lens rows (petals, amplitude, twist).
    static func rows(_ setting: PolarSetting) -> [[Int]] {
        var result: [[Int]] = []
        for lens in 0..<setting.petals.count {
            result.append([setting.petals[lens], setting.amplitudes[lens], setting.twists[lens]])
        }
        return result
    }

    /// The kernel judgement in the plain model's text form.
    static func text(_ judgement: PolarJudgement) -> String {
        switch judgement {
        case .solved: "solved"
        case .gateMissed(let gate): "gateMissed:\(gate)"
        case .crestOutsideWindow(let gate, let radius): "crestOutsideWindow:\(gate),\(radius)"
        case .strayCrest(let spoke, let radius): "strayCrest:\(spoke),\(radius)"
        case .shardCrossed(let shard, let low, let high): "shardCrossed:\(shard),\(low),\(high)"
        case .impossible: "impossible"
        }
    }

    /// The settings `judge` calls solved. Every readout and judgement must agree with the plain disk, and on every
    /// full prefix `firstViolation` must give the plain first failure's constraint (nil exactly when solving) and
    /// `violates` must confirm it (amendment A1).
    fileprivate static func solvingSettings(_ level: PolarWaveglassLevel, _ plain: PlainDisk) -> [PolarSetting] {
        var result: [PolarSetting] = []
        for entry in Self.allSettings(level) {
            let lenses: [[Int]] = Self.rows(entry.setting)
            let expected: (text: String, constraint: Int?) = plain.judgement(lenses)
            let radii: [Int] = plain.radii(lenses)
            #expect(Rim.radii(level, entry.setting) == radii, "\(entry.setting.line)")
            #expect(Rim.readout(level, entry.setting).crests == plain.crests(radii), "\(entry.setting.line)")
            let judgement: PolarJudgement = Rim.judge(level, entry.setting)
            #expect(Self.text(judgement) == expected.text, "\(entry.setting.line)")
            let violation: Int? = Rim.firstViolation(level, prefix: entry.values)
            #expect(violation == expected.constraint, "\(entry.setting.line)")
            if let constraint = violation {
                #expect(Rim.violates(level, prefix: entry.values, constraint: constraint), "\(entry.setting.line)")
            }
            if judgement == .solved { result.append(entry.setting) }
        }
        return result
    }

    /// A proper prefix that `firstViolation` refutes names a gate constraint and has no solving completion.
    static func checkPrefixSoundness(_ level: PolarWaveglassLevel) {
        let settings: [Enumerated] = Self.allSettings(level)
        let variableCount: Int = Rim.variables(level).count
        guard variableCount > 1 else { return }
        for length in 1..<variableCount {
            var checked: Set<[Int]> = []
            for entry in settings {
                let prefix: [Int] = Array(entry.values.prefix(length))
                guard !checked.contains(prefix) else { continue }
                checked.insert(prefix)
                guard let constraint = Rim.firstViolation(level, prefix: prefix) else { continue }
                #expect(constraint >= 0 && constraint < level.gates.count, "prefix \(prefix)")
                #expect(Rim.violates(level, prefix: prefix, constraint: constraint), "prefix \(prefix)")
                for other in settings where Array(other.values.prefix(length)) == prefix {
                    #expect(Rim.judge(level, other.setting) != .solved, "prefix \(prefix) has a solution")
                }
            }
        }
    }

    /// The fewest puzzle moves from the start to a solved setting by breadth-first search over `Puzzle.moves`,
    /// with the solved setting reached; nil when none is reachable.
    static func fewestMoves(_ level: PolarWaveglassLevel) -> (depth: Int, setting: PolarSetting)? {
        let puzzle: Puzzle = Puzzle(level: level)
        var queue: [PolarSetting] = [puzzle.start]
        var depths: [Int] = [0]
        var seen: Set<PolarSetting> = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: PolarSetting = queue[head]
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
    /// against `violates` and the kernel's solved judgement; returns the solutions found as domain indices.
    static func searchAndVerify(_ level: PolarWaveglassLevel) throws -> [[Int]] {
        var sizes: [Int] = []
        for variable in Rim.variables(level) { sizes.append(Rim.domain(level, variable).count) }
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Rim.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == found.count)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return found
        }
        #expect(refutation.solutions == found)
        var byValues: [[Int]: PolarSetting] = [:]
        for entry in Self.allSettings(level) { byValues[entry.values] = entry.setting }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Rim.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (setting: [Int]) -> Bool in
                guard let polar = byValues[setting] else { return false }
                return Rim.judge(level, polar) == .solved
            })
        #expect(solutions == found.count)
        return found
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: PolarWaveglassLevel, _ actions: [PolarWaveglassAction]) -> PolarWaveglassPlay {
        var play: PolarWaveglassPlay = PolarWaveglassPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    // MARK: - r03-g09-fx-small (SC-R03G0901-006)

    @Test func smallFixtureSolvesAtExactlyOneOfTwoHundredSixteenSettings() throws {
        let level: PolarWaveglassLevel = try Fixture.small()
        let variables: [PolarVariable] = Rim.variables(level)
        #expect(variables == [PolarVariable(lens: 0, dial: .petals), PolarVariable(lens: 0, dial: .amplitude),
                              PolarVariable(lens: 0, dial: .twist)])
        var controls: [String] = []
        for variable in variables { controls.append(variable.controlID) }
        #expect(controls == ["lens0.petals", "lens0.amplitude", "lens0.twist"])
        #expect(Rim.domain(level, variables[0]) == [2, 3, 4])
        #expect(Rim.domain(level, variables[1]) == [1, 2, 3])
        #expect(Rim.domain(level, variables[2]) == Array(0..<24))
        #expect(level.settingCount == 216)
        #expect(Self.allSettings(level).count == 216)
        let expected: PolarSetting = PolarSetting(petals: [3, 1], amplitudes: [1, 1], twists: [9, 23])
        #expect(Self.solvingSettings(level, Fixture.smallPlain) == [expected])
        let rim: [Int] = [76, 86, 94, 96, 87, 72, 57, 48, 50, 58, 68, 72, 68, 58, 50, 48, 57, 72, 87, 96, 94, 86,
                          76, 72]
        #expect(Fixture.smallPlain.radii(Self.rows(expected)) == rim)
        let readout: PolarReadout = Rim.readout(level, expected)
        #expect(readout.radii == rim)
        #expect(readout.crests == [3, 11, 19])
        #expect(readout.sweeps == [48...57])
        Self.checkPrefixSoundness(level)
    }

    @Test func smallFixtureStartFailsOnGateZeroWithFourCrests() throws {
        let level: PolarWaveglassLevel = try Fixture.small()
        #expect(level.startSetting == PolarSetting(petals: [4, 1], amplitudes: [2, 1], twists: [10, 23]))
        let rim: [Int] = [59, 86, 111, 108, 76, 44, 40, 64, 89, 86, 57, 28, 29, 58, 89, 92, 68, 44, 48, 80, 111, 114,
                          87, 60]
        let readout: PolarReadout = Rim.readout(level, level.startSetting)
        #expect(readout.radii == rim)
        #expect(readout.crests == [2, 8, 15, 21])
        var crestRadii: [Int] = []
        for spoke in readout.crests { crestRadii.append(readout.radii[spoke]) }
        #expect(crestRadii == [111, 89, 92, 114])
        #expect(Rim.judge(level, level.startSetting) == .gateMissed(gate: 0))
        #expect(Fixture.smallPlain.judgement(Self.rows(level.startSetting)).text == "gateMissed:0")
        let play: PolarWaveglassPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .failedCommit(.gateMissed(gate: 0)))
    }

    @Test func smallFixtureSmallestRadiusIsEight() throws {
        let level: PolarWaveglassLevel = try Fixture.small()
        var smallest: Int = Int.max
        var plainSmallest: Int = Int.max
        for entry in Self.allSettings(level) {
            for radius in Rim.radii(level, entry.setting) { smallest = min(smallest, radius) }
            for radius in Fixture.smallPlain.radii(Self.rows(entry.setting)) {
                plainSmallest = min(plainSmallest, radius)
            }
        }
        #expect(smallest == 8)
        #expect(plainSmallest == 8)
    }

    @Test func smallFixtureFewestMovesIsThreeAndTheWitnessSolves() throws {
        let level: PolarWaveglassLevel = try Fixture.small()
        let solution: PolarSetting = PolarSetting(petals: [3, 1], amplitudes: [1, 1], twists: [9, 23])
        let found: (depth: Int, setting: PolarSetting)? = Self.fewestMoves(level)
        #expect(found?.depth == 3)
        #expect(found?.setting == solution)
        #expect(Rim.dialSteps(level, from: level.startSetting, to: solution) == 3)
        let witness: [Puzzle.Move] = [Puzzle.Move(variable: PolarVariable(lens: 0, dial: .petals), direction: -1),
                                      Puzzle.Move(variable: PolarVariable(lens: 0, dial: .amplitude), direction: -1),
                                      Puzzle.Move(variable: PolarVariable(lens: 0, dial: .twist), direction: -1)]
        let puzzle: Puzzle = Puzzle(level: level)
        var state: PolarSetting = puzzle.start
        for move in witness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness move refused: \(move)")
                return
            }
            state = next
        }
        #expect(state == solution)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 8)
        let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: witness, uniqueness: .goal,
                                                                  budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: puzzle)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 3)
        #expect(certificate.solvedStates == 1)
        // The witness played through `PolarWaveglassPlay` and committed solves the level.
        let play: PolarWaveglassPlay = Self.played(level, [.step(control: "lens0.petals", direction: -1, tick: 1),
                                                           .step(control: "lens0.amplitude", direction: -1, tick: 2),
                                                           .step(control: "lens0.twist", direction: -1, tick: 3),
                                                           .commit(tick: 4)])
        #expect(play.setting == solution)
        #expect(play.moves == 3)
        #expect(play.outcome == .solved)
    }

    @Test func smallFixtureProductSearchFindsTheOneSolution() throws {
        let level: PolarWaveglassLevel = try Fixture.small()
        // Domain indices: petals 3 is index 1, amplitude 1 index 0, twist 9 index 9.
        #expect(try Self.searchAndVerify(level) == [[1, 0, 9]])
    }

    // MARK: - Counterexample 1: impossibility certificate (SC-R03G0901-007)

    @Test func oneLensRefutesEverySetting() throws {
        let level: PolarWaveglassLevel = try Fixture.oneLens()
        #expect(Rim.variables(level) == [PolarVariable(lens: 0, dial: .amplitude),
                                         PolarVariable(lens: 0, dial: .twist)])
        #expect(level.settingCount == 48)
        #expect(Self.allSettings(level).count == 48)
        #expect(Self.solvingSettings(level, Fixture.oneLensPlain).isEmpty)
        // Every setting fails on gate 0: 46 miss it, 2 put a crest there outside 90 … 94.
        var missed: Int = 0
        var outside: [String] = []
        for entry in Self.allSettings(level) {
            switch Rim.judge(level, entry.setting) {
            case .gateMissed(let gate):
                #expect(gate == 0)
                missed += 1
            case .crestOutsideWindow:
                outside.append(Self.text(Rim.judge(level, entry.setting)) + "@" + entry.setting.line)
            default:
                Issue.record("unexpected judgement at \(entry.setting.line)")
            }
        }
        #expect(missed == 46)
        #expect(outside.count == 2)
        let low: PolarSetting = PolarSetting(petals: [2], amplitudes: [1], twists: [2])
        let high: PolarSetting = PolarSetting(petals: [2], amplitudes: [2], twists: [2])
        #expect(Rim.judge(level, low) == .crestOutsideWindow(gate: 0, radius: 80))
        #expect(Rim.judge(level, high) == .crestOutsideWindow(gate: 0, radius: 96))
    }

    @Test func oneLensProductSearchRefutesEverySetting() throws {
        let level: PolarWaveglassLevel = try Fixture.oneLens()
        var sizes: [Int] = []
        for variable in Rim.variables(level) { sizes.append(Rim.domain(level, variable).count) }
        #expect(sizes == [2, 24])
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 1_000, keepLimit: 1_000,
            violated: { (prefix: [Int]) -> Int? in Rim.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == 0)
        #expect(found.isEmpty)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return
        }
        #expect(refutation.solutions.isEmpty)
        // Whether a prefix prunes early is the kernel's choice; every dead end names gate 0 (the only failure).
        for entry in refutation.entries {
            switch entry {
            case .deadEnd(let prefix, let constraint): #expect(constraint == 0, "prefix \(prefix)")
            case .solution(let setting): Issue.record("solution \(setting) in an impossible level")
            }
        }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Rim.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (_: [Int]) -> Bool in false })
        #expect(solutions == 0)
    }

    @Test func oneLensCertifiedImpossibleCommitReportsImpossible() throws {
        let level: PolarWaveglassLevel = try Fixture.oneLens(certifiedImpossible: true)
        #expect(level.certifiedImpossible)
        #expect(Rim.judge(level, level.startSetting) == .impossible)
        let play: PolarWaveglassPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .impossible)
        // `certifiedImpossible` is not a constraint: the prefix judgement still names gate 0.
        #expect(Rim.firstViolation(level, prefix: [0, 0]) == 0)
    }

    @Test func oneLensWithSecondLensSolvesUniquelyThreeMovesAway() throws {
        let level: PolarWaveglassLevel = try Fixture.oneLens(secondLens: true)
        #expect(Rim.variables(level) == [PolarVariable(lens: 0, dial: .amplitude),
                                         PolarVariable(lens: 0, dial: .twist),
                                         PolarVariable(lens: 1, dial: .twist)])
        #expect(level.settingCount == 1_152)
        let expected: PolarSetting = PolarSetting(petals: [2, 1], amplitudes: [1, 1], twists: [0, 3])
        #expect(Self.solvingSettings(level, Fixture.oneLensPlain) == [expected])
        #expect(Rim.readout(level, expected).crests == [1, 11])
        let found: (depth: Int, setting: PolarSetting)? = Self.fewestMoves(level)
        #expect(found?.depth == 3)
        #expect(found?.setting == expected)
        #expect(try Self.searchAndVerify(level) == [[0, 0, 3]])
        Self.checkPrefixSoundness(level)
    }

    // MARK: - Counterexample 2: a petal at the gate is not a petal in the window (SC-R03G0901-008)

    @Test func petalAtTheGateIsNotAPetalInTheWindow() throws {
        let stepped: PolarWaveglassLevel = try Fixture.small(petals: 3, amplitude: 2, twist: 9)
        let expected: PolarJudgement = .crestOutsideWindow(gate: 0, radius: 112)
        #expect(Rim.readout(stepped, stepped.startSetting).crests == [3, 11, 19])
        #expect(Rim.radii(stepped, stepped.startSetting)[3] == 112)
        #expect(Rim.judge(stepped, stepped.startSetting) == expected)
        #expect(Fixture.smallPlain.judgement(Self.rows(stepped.startSetting)).text == "crestOutsideWindow:0,112")
        // The same board reached by play from the fixture: petals −1 and twist −1, then commit; play stays open.
        let level: PolarWaveglassLevel = try Fixture.small()
        let play: PolarWaveglassPlay = Self.played(level, [.step(control: "lens0.petals", direction: -1, tick: 1),
                                                           .step(control: "lens0.twist", direction: -1, tick: 2),
                                                           .commit(tick: 3)])
        #expect(play.setting == stepped.startSetting)
        #expect(play.moves == 2)
        #expect(play.outcome == .failedCommit(expected))
    }

    // MARK: - Counterexample 3: a rim that passes a shard between two spokes still crossed it (SC-R03G0901-008)

    @Test func rimBetweenTwoSpokesStillCrossesTheShard() throws {
        let level: PolarWaveglassLevel = try Fixture.small(sweptShard: true)
        let solution: PolarSetting = PolarSetting(petals: [3, 1], amplitudes: [1, 1], twists: [9, 23])
        let readout: PolarReadout = Rim.readout(level, solution)
        // Neither spoke lies in 88 … 92, but the segment sweeps 86 … 94.
        #expect(readout.radii[1] == 86)
        #expect(readout.radii[2] == 94)
        #expect(readout.sweeps == [48...57, 86...94])
        let expected: PolarJudgement = .shardCrossed(shard: 1, low: 86, high: 94)
        #expect(Rim.judge(level, solution) == expected)
        #expect(Fixture.sweptPlain.judgement(Self.rows(solution)).text == "shardCrossed:1,86,94")
        // Constraint numbering (amendment A1): shard 1 of 3 gates is 3 + 1 + 1 = 5.
        #expect(Rim.firstViolation(level, prefix: [1, 0, 9]) == 5)
        #expect(Rim.violates(level, prefix: [1, 0, 9], constraint: 5))
        let play: PolarWaveglassPlay = Self.played(level, [.step(control: "lens0.petals", direction: -1, tick: 1),
                                                           .step(control: "lens0.amplitude", direction: -1, tick: 2),
                                                           .step(control: "lens0.twist", direction: -1, tick: 3),
                                                           .commit(tick: 4)])
        #expect(play.outcome == .failedCommit(expected))
    }

    @Test func sweptShardRefutesAllTwoHundredSixteenSettings() throws {
        let level: PolarWaveglassLevel = try Fixture.small(sweptShard: true)
        #expect(level.settingCount == 216)
        #expect(Self.solvingSettings(level, Fixture.sweptPlain).isEmpty)
        #expect(try Self.searchAndVerify(level).isEmpty)
    }
}
