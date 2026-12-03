// HarmonicHelixPuzzleTests — feature R03-G01-01 T-R03G0101-009 (agent B) (FR-R03G0101-010; SC-R03G0101-006; research
// D6; contracts/harmonic-helix-core.md). Harmonic Helix as a puzzle contract: the rules id; the moves in their fixed
// order (+1 then −1 for each dial); `apply` wraps both ways and refuses a state of the wrong size, an unknown dial, a
// zero delta and a step out of range; `isSolved` equals the field's judgement on every state of a small level; and
// `PuzzleValidator.certify` gives `valid` with shortest 3 on that level with a 3-move solution, and refuses a stated
// solution that does not solve. The small level is built here from the contract only: one nearly straight spiral (x
// and y harmonics of amplitude 4,096 and frequency 1), dial 0 of 8 steps on x, dial 1 of 8 steps on y, and one ring of
// radius 200 centred on sample 32 of the spiral at steps [3, 0]. Dial 0 puts the spiral at x ≈ 4,096 · cos(2π s / 8)
// and dial 1 at y ≈ 4,096 · sin(2π s / 8), so exactly [3, 0], [5, 0], [3, 4] and [5, 4] solve (checked through the
// judgement), and the nearest of them is 3 moves from the start [0, 0]. Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixPuzzleTests {
    typealias Puzzle = HarmonicHelixPuzzle
    typealias Level = HarmonicHelixLevel

    /// The small level: two dials of 8 steps, one ring passed at steps [3, 0].
    static func level(id: String = "puzzle-small") throws -> Level {
        let x: [Harmonic] = [Harmonic(amplitude: 4_096, frequency: 1, phase: 16_384)]
        let y: [Harmonic] = [Harmonic(amplitude: 4_096, frequency: 1, phase: 0)]
        let spirals: [HelixSpiral] = [HelixSpiral(x: x, y: y, rise: 64, samples: 64)]
        let dials: [HelixDial] = [
            HelixDial(spiral: 0, axis: .x, harmonic: 0, steps: 8, start: 0),
            HelixDial(spiral: 0, axis: .y, harmonic: 0, steps: 8, start: 0),
        ]
        let probeRing: HelixRing = HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 0, y: 0, z: 0), radius: 1)
        let probe: Level = try Level(id: id, spirals: spirals, dials: dials, rings: [probeRing], volumes: [],
                                     budget: 10, spin: 0)
        let points: [GridPoint] = HarmonicHelixField.samples(probe, spiral: 0, steps: [3, 0], spinTick: 0)
        let ring: HelixRing = HelixRing(spiral: 0, order: 0, centre: points[32], radius: 200)
        return try Level(id: id, spirals: spirals, dials: dials, rings: [ring], volumes: [], budget: 10, spin: 0)
    }

    @Test func rulesID() throws {
        let puzzle: Puzzle = Puzzle(level: try Self.level())
        #expect(puzzle.rulesID == "r03-g01-harmonic-helix")
    }

    @Test func movesComeInFixedOrder() throws {
        let puzzle: Puzzle = Puzzle(level: try Self.level())
        let expected: [HelixMove] = [
            HelixMove(dial: 0, delta: 1), HelixMove(dial: 0, delta: -1),
            HelixMove(dial: 1, delta: 1), HelixMove(dial: 1, delta: -1),
        ]
        let states: [[Int]] = [[0, 0], [3, 7], [7, 7], [5, 4]]
        for state in states {
            let moves: [HelixMove] = puzzle.moves(in: state)
            #expect(moves == expected, "state \(state)")
        }
        let wrongSize: [HelixMove] = puzzle.moves(in: [0])
        #expect(wrongSize.isEmpty)
    }

    @Test func applyWrapsAndRefuses() throws {
        let puzzle: Puzzle = Puzzle(level: try Self.level())
        let down: [Int]? = puzzle.apply(HelixMove(dial: 0, delta: -1), to: [0, 0])
        #expect(down == [7, 0])
        let up: [Int]? = puzzle.apply(HelixMove(dial: 0, delta: 1), to: [7, 0])
        #expect(up == [0, 0])
        let upY: [Int]? = puzzle.apply(HelixMove(dial: 1, delta: 1), to: [2, 7])
        #expect(upY == [2, 0])
        let downY: [Int]? = puzzle.apply(HelixMove(dial: 1, delta: -1), to: [2, 0])
        #expect(downY == [2, 7])
        let plain: [Int]? = puzzle.apply(HelixMove(dial: 0, delta: 1), to: [2, 5])
        #expect(plain == [3, 5])

        let wrongSize: [Int]? = puzzle.apply(HelixMove(dial: 0, delta: 1), to: [0])
        #expect(wrongSize == nil)
        let tooLong: [Int]? = puzzle.apply(HelixMove(dial: 0, delta: 1), to: [0, 0, 0])
        #expect(tooLong == nil)
        let unknown: [Int]? = puzzle.apply(HelixMove(dial: 2, delta: 1), to: [0, 0])
        #expect(unknown == nil)
        let zero: [Int]? = puzzle.apply(HelixMove(dial: 0, delta: 0), to: [0, 0])
        #expect(zero == nil)
        let outOfRange: [Int]? = puzzle.apply(HelixMove(dial: 0, delta: 1), to: [8, 0])
        #expect(outOfRange == nil)
    }

    @Test func movesMatchPlayTurns() throws {
        let level: Level = try Self.level()
        let puzzle: Puzzle = Puzzle(level: level)
        let start: [Int] = [0, 0]
        for move in puzzle.moves(in: start) {
            var play: HarmonicHelixPlay = HarmonicHelixPlay(level: level)
            let result: Result<HarmonicHelixState, ActionRejected> =
                play.apply(.turn(dial: move.dial, by: move.delta, tick: 0))
            let state: HarmonicHelixState? = try? result.get()
            let applied: [Int]? = puzzle.apply(move, to: start)
            #expect(state?.steps == applied)
        }
    }

    @Test func isSolvedEqualsJudgement() throws {
        let puzzle: Puzzle = Puzzle(level: try Self.level())
        var solved: [[Int]] = []
        for a in 0..<8 {
            for b in 0..<8 {
                let state: [Int] = [a, b]
                let judged: Bool = HarmonicHelixField.judge(puzzle.level, steps: state).isSolved
                let ruled: Bool = puzzle.isSolved(state)
                #expect(ruled == judged, "state \(state)")
                if ruled { solved.append(state) }
            }
        }
        #expect(solved == [[3, 0], [3, 4], [5, 0], [5, 4]])
        let wrongSize: Bool = puzzle.isSolved([3])
        #expect(!wrongSize)
    }

    @Test func certifyValidWithShortestThree() throws {
        let puzzle: Puzzle = Puzzle(level: try Self.level())
        let up: HelixMove = HelixMove(dial: 0, delta: 1)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: [0, 0],
                                                                  solution: [up, up, up], budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 3)
        #expect(certificate.isValid)
    }

    @Test func certifyRefusesNonSolvingSolution() throws {
        let puzzle: Puzzle = Puzzle(level: try Self.level())
        let up: HelixMove = HelixMove(dial: 0, delta: 1)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: [0, 0],
                                                                  solution: [up, up], budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
        #expect(certificate.verdict == .notSolved)
        #expect(!certificate.isValid)
    }
}
