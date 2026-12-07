// PhasePrismCounterexampleTests — feature R03-G08-01 T-R03G0801-014 (agent D) (User Stories 3 and 5;
// SC-R03G0801-006, -007, -008; spec §Certified fixture, §Counterexamples 1–3; contracts/phase-prism-core.md). The
// certified fixture and the three counterexamples, each checked twice: by the kernel (crystal, play, puzzle,
// `PuzzleValidator`, `ProductSearch`, `RefutationChecker`) and by a plain-integer model in this file that never calls
// the kernel (`PlainPrism`):
//
// - layer 0: amplitude 1 at the packet's source; every layer doubles each lane, and a chamber on lanes l, l + 1 seen
//   at phase s replaces (a, b) by ((1 + q)a + (1 − q)b, (1 − q)a + (1 + q)b) with q = i^s, so layer k is over 2^k and
//   its intensities are |amplitude|² over 4^k;
// - the phase a packet of harmonic h sees in a chamber of arm m and dial phase φ is (h · m + φ) mod 4;
// - per packet in order: the first bead not full fails `beadDim`, then the first trap not dark fails `trapLit`.
//
// `r03-g08-fx-small`: 3 lanes, 3 layers; chambers c0 (lane 0, layer 1, arm 2, phase 3), c1 (1, 2, 1, 2), c2 (0, 3, 3,
// 3); packet A from 0, harmonic 1, bead (3, 2); packet B from 2, harmonic 2 of 1 … 3, bead (3, 0); trap (2, 0). Of
// 192 settings only phases (0, 1, 3) with B at 1 solves; the start is beadDim(A, 3, 2, 16/64); fewest moves 3.
// Counterexample 1: 2 lanes, 1 layer; one chamber arm 1 phase 0; A and B from 0 at harmonic 1, beads (1, 0) and
// (1, 1). All 4 settings are refuted; with B over 1 … 4 only phase 3, B = 3 solves, 3 moves away.
// Counterexample 2: fx-small after phase(c0, +1) is beadDim(A, 3, 2, 32/64).
// Counterexample 3: 2 lanes, 2 layers; chambers arm 0 phase 1 in layers 1 and 2; a packet from 0, bead (2, 1), trap
// (1, 0). The start arrives whole but lit the trap at 2/4; only phases (2, 0) solve, 2 moves away.
// Every number was confirmed by an independent exact enumeration on 2026-12-06. Explicit types, plain loops; every
// case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

/// A Gaussian integer in plain integers, independent of `GaussianInt`.
fileprivate struct PlainComplex: Hashable {
    let re: Int
    let im: Int

    static func + (lhs: PlainComplex, rhs: PlainComplex) -> PlainComplex {
        PlainComplex(re: lhs.re + rhs.re, im: lhs.im + rhs.im)
    }

    static func * (lhs: PlainComplex, rhs: PlainComplex) -> PlainComplex {
        PlainComplex(re: lhs.re * rhs.re - lhs.im * rhs.im, im: lhs.re * rhs.im + lhs.im * rhs.re)
    }

    /// i^power for power 0 … 3.
    static func iPower(_ power: Int) -> PlainComplex {
        let table: [PlainComplex] = [PlainComplex(re: 1, im: 0), PlainComplex(re: 0, im: 1),
                                     PlainComplex(re: -1, im: 0), PlainComplex(re: 0, im: -1)]
        return table[((power % 4) + 4) % 4]
    }
}

/// A chamber in plain integers.
fileprivate struct PlainChamber {
    let lane: Int
    let layer: Int
    let arm: Int
}

/// A packet in plain integers; beads as (layer, lane).
fileprivate struct PlainPacket {
    let source: Int
    let beads: [[Int]]
}

/// A crystal in plain integers, judged without the kernel (see the file header).
fileprivate struct PlainPrism {
    let lanes: Int
    let layers: Int
    let chambers: [PlainChamber]
    let packets: [PlainPacket]
    /// Traps as (layer, lane).
    let traps: [[Int]]

    /// Intensity numerators per layer 1 … layers (over 4^layer) of `packet` under `phases` and `harmonics`.
    func intensities(packet: Int, phases: [Int], harmonics: [Int]) -> [[Int]] {
        let zero: PlainComplex = PlainComplex(re: 0, im: 0)
        var amplitudes: [PlainComplex] = Array(repeating: zero, count: lanes)
        amplitudes[packets[packet].source] = PlainComplex(re: 1, im: 0)
        var result: [[Int]] = []
        for layer in 1...max(layers, 1) {
            var next: [PlainComplex] = []
            for amplitude in amplitudes { next.append(amplitude + amplitude) }
            for index in 0..<chambers.count where chambers[index].layer == layer {
                let chamber: PlainChamber = chambers[index]
                let q: PlainComplex = PlainComplex.iPower(harmonics[packet] * chamber.arm + phases[index])
                let plus: PlainComplex = PlainComplex(re: 1 + q.re, im: q.im)
                let minus: PlainComplex = PlainComplex(re: 1 - q.re, im: -q.im)
                let a: PlainComplex = amplitudes[chamber.lane]
                let b: PlainComplex = amplitudes[chamber.lane + 1]
                next[chamber.lane] = plus * a + minus * b
                next[chamber.lane + 1] = minus * a + plus * b
            }
            amplitudes = next
            var row: [Int] = []
            for amplitude in amplitudes { row.append(amplitude.re * amplitude.re + amplitude.im * amplitude.im) }
            result.append(row)
        }
        return result
    }

    /// 4^layer.
    static func denominator(_ layer: Int) -> Int {
        var value: Int = 1
        for _ in 0..<layer { value *= 4 }
        return value
    }

    /// The physical judgement's canonical text ("solved", "beadDim:p,layer,lane,n/d", "trapLit:t,p,n/d").
    func judgementText(phases: [Int], harmonics: [Int]) -> String {
        for packet in 0..<packets.count {
            let rows: [[Int]] = intensities(packet: packet, phases: phases, harmonics: harmonics)
            for bead in packets[packet].beads {
                let numerator: Int = rows[bead[0] - 1][bead[1]]
                let denominator: Int = Self.denominator(bead[0])
                if numerator != denominator {
                    return "beadDim:\(packet),\(bead[0]),\(bead[1]),\(numerator)/\(denominator)"
                }
            }
            for trap in 0..<traps.count {
                let numerator: Int = rows[traps[trap][0] - 1][traps[trap][1]]
                if numerator != 0 {
                    return "trapLit:\(trap),\(packet),\(numerator)/\(Self.denominator(traps[trap][0]))"
                }
            }
        }
        return "solved"
    }
}

/// The certified fixture and the three counterexamples (file header), each as a kernel level and a plain crystal.
/// Internal so that later features may reuse the levels; members typed by the file's private types stay
/// `fileprivate`.
enum PrismCounterexampleFixture {
    /// `r03-g08-fx-small` (spec §Certified fixture); `phases`/`harmonic` override the chamber start phases and B's
    /// start harmonic (counterexample 2 builds the same crystal at another start).
    static func small(phases: [Int] = [3, 2, 3], harmonic: Int = 2) throws -> PhasePrismLevel {
        let chambers: [PrismChamber] = [
            PrismChamber(lane: 0, layer: 1, arm: 2, phase: phases[0], adjustable: true),
            PrismChamber(lane: 1, layer: 2, arm: 1, phase: phases[1], adjustable: true),
            PrismChamber(lane: 0, layer: 3, arm: 3, phase: phases[2], adjustable: true),
        ]
        let packets: [PrismPacket] = [
            PrismPacket(source: 0, harmonic: 1, allowed: [1], beads: [PrismFacet(layer: 3, lane: 2)]),
            PrismPacket(source: 2, harmonic: harmonic, allowed: [1, 2, 3], beads: [PrismFacet(layer: 3, lane: 0)]),
        ]
        return try PhasePrismLevel(id: "r03-g08-fx-small", lanes: 3, layers: 3, chambers: chambers,
                                   packets: packets, traps: [PrismFacet(layer: 2, lane: 0)], budget: 6)
    }

    /// Counterexample 1 (two packets of one harmonic cannot part); `allowedB` widens B's harmonics (start 1).
    static func oneHarmonic(certifiedImpossible: Bool = false, allowedB: [Int] = [1]) throws -> PhasePrismLevel {
        let chambers: [PrismChamber] = [PrismChamber(lane: 0, layer: 1, arm: 1, phase: 0, adjustable: true)]
        let packets: [PrismPacket] = [
            PrismPacket(source: 0, harmonic: 1, allowed: [1], beads: [PrismFacet(layer: 1, lane: 0)]),
            PrismPacket(source: 0, harmonic: 1, allowed: allowedB, beads: [PrismFacet(layer: 1, lane: 1)]),
        ]
        return try PhasePrismLevel(id: "r03-g08-cx-one-harmonic", lanes: 2, layers: 1, chambers: chambers,
                                   packets: packets, traps: [], budget: 6, certifiedImpossible: certifiedImpossible)
    }

    /// Counterexample 3 (a recombined packet still lit the trap on its way).
    static func recombine() throws -> PhasePrismLevel {
        let chambers: [PrismChamber] = [PrismChamber(lane: 0, layer: 1, arm: 0, phase: 1, adjustable: true),
                                        PrismChamber(lane: 0, layer: 2, arm: 0, phase: 1, adjustable: true)]
        let packets: [PrismPacket] = [PrismPacket(source: 0, harmonic: 1, allowed: [1],
                                                  beads: [PrismFacet(layer: 2, lane: 1)])]
        return try PhasePrismLevel(id: "r03-g08-cx-recombine", lanes: 2, layers: 2, chambers: chambers,
                                   packets: packets, traps: [PrismFacet(layer: 1, lane: 0)], budget: 6)
    }

    fileprivate static let smallPlain: PlainPrism = PlainPrism(
        lanes: 3, layers: 3,
        chambers: [PlainChamber(lane: 0, layer: 1, arm: 2), PlainChamber(lane: 1, layer: 2, arm: 1),
                   PlainChamber(lane: 0, layer: 3, arm: 3)],
        packets: [PlainPacket(source: 0, beads: [[3, 2]]), PlainPacket(source: 2, beads: [[3, 0]])],
        traps: [[2, 0]])
    fileprivate static let oneHarmonicPlain: PlainPrism = PlainPrism(
        lanes: 2, layers: 1, chambers: [PlainChamber(lane: 0, layer: 1, arm: 1)],
        packets: [PlainPacket(source: 0, beads: [[1, 0]]), PlainPacket(source: 0, beads: [[1, 1]])], traps: [])
    fileprivate static let recombinePlain: PlainPrism = PlainPrism(
        lanes: 2, layers: 2,
        chambers: [PlainChamber(lane: 0, layer: 1, arm: 0), PlainChamber(lane: 0, layer: 2, arm: 0)],
        packets: [PlainPacket(source: 0, beads: [[2, 1]])], traps: [[1, 0]])
}

@Suite struct PhasePrismCounterexampleTests {
    typealias Fixture = PrismCounterexampleFixture
    typealias Crystal = PhasePrismCrystal
    typealias Puzzle = PhasePrismPuzzle

    /// Every setting of `level` in odometer order of `Crystal.variables` (first variable slowest), built by
    /// `Crystal.setting(values:)` from domain indices.
    static func allSettings(_ level: PhasePrismLevel) -> [PrismSetting] {
        var sizes: [Int] = []
        for variable in Crystal.variables(level) { sizes.append(Crystal.domain(level, variable).count) }
        var products: [[Int]] = [[]]
        for size in sizes {
            var next: [[Int]] = []
            for prefix in products {
                for value in 0..<size { next.append(prefix + [value]) }
            }
            products = next
        }
        var result: [PrismSetting] = []
        for values in products {
            guard let setting = Crystal.setting(level, values: values) else {
                Issue.record("no setting for values \(values)")
                continue
            }
            result.append(setting)
        }
        return result
    }

    /// The settings `judge` calls solved; each judgement must agree with the plain crystal (physical judgement).
    fileprivate static func solvingSettings(_ level: PhasePrismLevel, _ plain: PlainPrism) -> [PrismSetting] {
        var result: [PrismSetting] = []
        for setting in Self.allSettings(level) {
            let physical: PrismJudgement = Crystal.physicalJudge(level, setting)
            let expected: String = plain.judgementText(phases: setting.phases, harmonics: setting.harmonics)
            #expect(physical.canonicalText == expected, "setting \(setting.canonicalLine)")
            if Crystal.judge(level, setting) == .solved { result.append(setting) }
        }
        return result
    }

    /// The fewest puzzle moves from the start to a solved setting by breadth-first search over
    /// `PhasePrismPuzzle.moves`, with the solved setting reached; nil when none is reachable.
    static func fewestMoves(_ level: PhasePrismLevel) -> (depth: Int, setting: PrismSetting)? {
        let puzzle: Puzzle = Puzzle(level: level)
        var queue: [PrismSetting] = [puzzle.start]
        var depths: [Int] = [0]
        var seen: Set<PrismSetting> = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: PrismSetting = queue[head]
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

    /// The setting reached from the start by `moves`; nil when a move is refused.
    static func reached(_ level: PhasePrismLevel, by moves: [PrismMove]) -> PrismSetting? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: PrismSetting = puzzle.start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    /// The outcome of a commit at the start of `level`.
    static func commitAtStart(_ level: PhasePrismLevel) -> PrismOutcome {
        var play: PhasePrismPlay = PhasePrismPlay(level: level)
        _ = play.apply(.commit(tick: 1))
        return play.state.outcome
    }

    /// The physical solved check of a full setting of domain indices (RefutationChecker's `solves`).
    static func physicallySolves(_ level: PhasePrismLevel, values: [Int]) -> Bool {
        guard let setting = Crystal.setting(level, values: values) else { return false }
        return Crystal.physicalJudge(level, setting) == .solved
    }

    // MARK: - r03-g08-fx-small (SC-R03G0801-006)

    @Test func smallFixtureSolvesAtExactlyOneOfOneHundredNinetyTwoSettings() throws {
        let level: PhasePrismLevel = try Fixture.small()
        let variables: [PrismVariable] = Crystal.variables(level)
        #expect(variables == [.harmonic(packet: 1), .chamber(0), .chamber(1), .chamber(2)])
        #expect(level.settingCount == 192)
        #expect(Self.allSettings(level).count == 192)
        let solving: [PrismSetting] = Self.solvingSettings(level, Fixture.smallPlain)
        let expected: PrismSetting = PrismSetting(phases: [0, 1, 3], harmonics: [1, 1])
        #expect(solving == [expected])
        #expect(Fixture.smallPlain.judgementText(phases: [0, 1, 3], harmonics: [1, 1]) == "solved")
    }

    @Test func smallFixtureStartFailsOnPacketABeadAtSixteenSixtyFourths() throws {
        let level: PhasePrismLevel = try Fixture.small()
        #expect(level.startSetting == PrismSetting(phases: [3, 2, 3], harmonics: [1, 2]))
        let expected: PrismJudgement = .beadDim(packet: 0, layer: 3, lane: 2, numerator: 16, denominator: 64)
        #expect(Crystal.judge(level, level.startSetting) == expected)
        #expect(Fixture.smallPlain.judgementText(phases: [3, 2, 3], harmonics: [1, 2]) == "beadDim:0,3,2,16/64")
        let readout: OpticsReadout = Crystal.readout(level, level.startSetting, packet: 0)
        #expect(readout.numerators == [[2, 2, 0], [8, 4, 4], [16, 32, 16]])
        #expect(Self.commitAtStart(level) == .failedCommit(expected))
    }

    @Test func smallFixtureFewestMovesIsThreeAndTheWitnessSolves() throws {
        let level: PhasePrismLevel = try Fixture.small()
        let solution: PrismSetting = PrismSetting(phases: [0, 1, 3], harmonics: [1, 1])
        let found: (depth: Int, setting: PrismSetting)? = Self.fewestMoves(level)
        #expect(found?.depth == 3)
        #expect(found?.setting == solution)
        let witness: [PrismMove] = [PrismMove(variable: .chamber(0), direction: 1),
                                    PrismMove(variable: .chamber(1), direction: -1),
                                    PrismMove(variable: .harmonic(packet: 1), direction: -1)]
        #expect(Self.reached(level, by: witness) == solution)
        let puzzle: Puzzle = Puzzle(level: level)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 8)
        let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: witness, uniqueness: .goal,
                                                                  budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: puzzle)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 3)
        #expect(certificate.solvedStates == 1)
        // The witness played through `PhasePrismPlay` and committed solves the level.
        var play: PhasePrismPlay = PhasePrismPlay(level: level)
        let actions: [PhasePrismAction] = [.phase(chamber: 0, direction: 1, tick: 1),
                                           .phase(chamber: 1, direction: -1, tick: 2),
                                           .harmonic(packet: 1, direction: -1, tick: 3), .commit(tick: 4)]
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action.control) rejected: \(rejection.reason)")
            }
        }
        #expect(play.state.setting == solution)
        #expect(play.state.moves == 3)
        #expect(play.state.outcome == .solved)
    }

    // MARK: - Counterexample 1: impossibility certificate (SC-R03G0801-007)

    @Test func oneHarmonicRefutesEverySettingPhysically() throws {
        let level: PhasePrismLevel = try Fixture.oneHarmonic()
        #expect(Crystal.variables(level) == [.chamber(0)])
        let settings: [PrismSetting] = Self.allSettings(level)
        #expect(settings.count == 4)
        // Plain: phases 0, 1, 2 leave A off its bead; phase 3 keeps A whole on lane 0 and B with it, off (1, 1).
        let expectedTexts: [String] = ["beadDim:0,1,0,2/4", "beadDim:0,1,0,0/4", "beadDim:0,1,0,2/4",
                                       "beadDim:1,1,1,0/4"]
        for index in 0..<settings.count {
            let setting: PrismSetting = settings[index]
            #expect(setting.phases == [index])
            #expect(Crystal.physicalJudge(level, setting) != .solved, "phase \(index)")
            let text: String = Fixture.oneHarmonicPlain.judgementText(phases: setting.phases,
                                                                      harmonics: setting.harmonics)
            #expect(text == expectedTexts[index])
            #expect(Crystal.physicalJudge(level, setting).canonicalText == text)
        }
        #expect(Self.solvingSettings(level, Fixture.oneHarmonicPlain).isEmpty)
    }

    @Test func oneHarmonicProductSearchRefutesEverySetting() throws {
        let level: PhasePrismLevel = try Fixture.oneHarmonic()
        var sizes: [Int] = []
        for variable in Crystal.variables(level) { sizes.append(Crystal.domain(level, variable).count) }
        #expect(sizes == [4])
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 1_000, keepLimit: 100,
            violated: { (prefix: [Int]) -> Int? in Crystal.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == 0)
        #expect(found.isEmpty)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return
        }
        #expect(refutation.solutions.isEmpty)
        // The empty prefix judges nothing (the only chamber lies in both cones); each phase is a dead end.
        let expectedEntries: [RefutationEntry] = [.deadEnd(prefix: [0], constraint: 0),
                                                  .deadEnd(prefix: [1], constraint: 0),
                                                  .deadEnd(prefix: [2], constraint: 0),
                                                  .deadEnd(prefix: [3], constraint: 1)]
        #expect(refutation.entries == expectedEntries)
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Crystal.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (setting: [Int]) -> Bool in Self.physicallySolves(level, values: setting) })
        #expect(solutions == 0)
    }

    @Test func oneHarmonicCertifiedImpossibleCommitReportsImpossible() throws {
        let level: PhasePrismLevel = try Fixture.oneHarmonic(certifiedImpossible: true)
        #expect(level.certifiedImpossible)
        for setting in Self.allSettings(level) {
            #expect(Crystal.judge(level, setting) == .impossible, "\(setting.canonicalLine)")
        }
        #expect(Self.commitAtStart(level) == .impossible)
        #expect(Self.commitAtStart(level).hasEnded)
    }

    @Test func oneHarmonicWithAdjustableBSolvesUniquelyThreeMovesAway() throws {
        let level: PhasePrismLevel = try Fixture.oneHarmonic(allowedB: [1, 2, 3, 4])
        #expect(Crystal.variables(level) == [.harmonic(packet: 1), .chamber(0)])
        #expect(level.settingCount == 16)
        let solving: [PrismSetting] = Self.solvingSettings(level, Fixture.oneHarmonicPlain)
        let expected: PrismSetting = PrismSetting(phases: [3], harmonics: [1, 3])
        #expect(solving == [expected])
        // A sees phase 3 + 1 · 1 = 0 and stays; B sees 3 + 3 · 1 = 2 and crosses.
        #expect(Crystal.seenPhase(level, expected, chamber: 0, packet: 0) == 0)
        #expect(Crystal.seenPhase(level, expected, chamber: 0, packet: 1) == 2)
        let found: (depth: Int, setting: PrismSetting)? = Self.fewestMoves(level)
        #expect(found?.depth == 3)
        #expect(found?.setting == expected)
    }

    // MARK: - Counterexample 2: a half-lit bead is not a delivery (SC-R03G0801-008)

    @Test func halfLitBeadIsNotADelivery() throws {
        let stepped: PhasePrismLevel = try Fixture.small(phases: [0, 2, 3], harmonic: 2)
        let expected: PrismJudgement = .beadDim(packet: 0, layer: 3, lane: 2, numerator: 32, denominator: 64)
        #expect(Crystal.judge(stepped, stepped.startSetting) == expected)
        #expect(Fixture.smallPlain.judgementText(phases: [0, 2, 3], harmonics: [1, 2]) == "beadDim:0,3,2,32/64")
        let readout: OpticsReadout = Crystal.readout(stepped, stepped.startSetting, packet: 0)
        #expect(readout.isDark(layer: 2, lane: 0))
        #expect(!readout.isFull(layer: 3, lane: 2))
        let level: PhasePrismLevel = try Fixture.small()
        var play: PhasePrismPlay = PhasePrismPlay(level: level)
        let step: Result<PrismPlayState, PrismRejection> = play.apply(.phase(chamber: 0, direction: 1, tick: 1))
        if case let .failure(rejection) = step { Issue.record("phase(c0, +1) rejected: \(rejection.reason)") }
        #expect(play.state.setting == PrismSetting(phases: [0, 2, 3], harmonics: [1, 2]))
        _ = play.apply(.commit(tick: 2))
        #expect(play.state.outcome == .failedCommit(expected))
        #expect(!play.state.outcome.hasEnded)
    }

    // MARK: - Counterexample 3: a recombined packet still lit the trap (SC-R03G0801-008)

    @Test func recombinedPacketStillLitTheTrap() throws {
        let level: PhasePrismLevel = try Fixture.recombine()
        let expected: PrismJudgement = .trapLit(trap: 0, packet: 0, numerator: 2, denominator: 4)
        #expect(Crystal.judge(level, level.startSetting) == expected)
        #expect(Fixture.recombinePlain.judgementText(phases: [1, 1], harmonics: [1]) == "trapLit:0,0,2/4")
        // The bead itself is full: the packet arrives whole at (2, 1).
        let readout: OpticsReadout = Crystal.readout(level, level.startSetting, packet: 0)
        #expect(readout.numerator(layer: 2, lane: 1) == 16)
        #expect(readout.denominator(layer: 2) == 16)
        #expect(readout.isFull(layer: 2, lane: 1))
        #expect(readout.numerators == [[2, 2], [0, 16]])
        #expect(Self.commitAtStart(level) == .failedCommit(expected))
    }

    @Test func recombineSolvesUniquelyTwoMovesAway() throws {
        let level: PhasePrismLevel = try Fixture.recombine()
        #expect(level.settingCount == 16)
        let solving: [PrismSetting] = Self.solvingSettings(level, Fixture.recombinePlain)
        let expected: PrismSetting = PrismSetting(phases: [2, 0], harmonics: [1])
        #expect(solving == [expected])
        let found: (depth: Int, setting: PrismSetting)? = Self.fewestMoves(level)
        #expect(found?.depth == 2)
        #expect(found?.setting == expected)
    }
}
