// GradientLocksmithPuzzleTests — feature R03-G06-01 T-R03G0601-013 (agent C) (FR-R03G0601-010; User Story 5;
// SC-R03G0601-006; clarification 5; spec decision "Puzzle contract"; contracts/gradient-locksmith-core.md). Gradient
// Locksmith as a puzzle contract: the rules id and start; the moves in their fixed order (free wheels in wheel order,
// each +1 then −1), the same list on every state and empty for offsets of another lock size; `apply` returns nil for
// a wheel that is not free (fixed, geared or outside the lock), a direction other than ±1 and offsets of another lock
// size, and drags geared wheels exactly as `GradientLocksmithLock.turned`; every listed move equals the play's turn;
// `isSolved` equals the judgement and an independent recomputation on every one of the 16 reachable states of
// `r03-g06-fx-small`; `PuzzleValidator.certify` gives `valid` with shortest 3 and one solved state on fx-small and on
// counterexample 3's lock, refuses a stated solution that does not open the lock (`notSolved`) and names an illegal
// move.
//
// The fixtures are those of `GradientLocksmithPlayTests` (`LocksmithPlayFixture`): fx-small (two free wheels of 4
// sectors, 16 settings, only (0, 1, 2) open, 3 moves from the start: wheel 1 +1 once, wheel 2 twice either way) and
// counterexample 3 (free wheels 1 and 2 of 6 sectors, wheel 3 geared on wheel 1 with sign −1, 36 settings, only
// (0, 3, 0, 3) open, 3 turns of wheel 1 either way). Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithPuzzleTests {
    typealias Puzzle = GradientLocksmithPuzzle
    typealias Level = GradientLocksmithLevel
    typealias Fixture = LocksmithPlayFixture

    /// The rules of fx-small.
    static func small() throws -> Puzzle {
        Puzzle(level: try Fixture.small())
    }

    /// The rules of counterexample 3.
    static func geared(id: String = "gl-puzzle-cx3") throws -> Puzzle {
        Puzzle(level: try Fixture.counterexample3(id: id))
    }

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [LockOffsets] {
        var seen: Set<LockOffsets> = [puzzle.start]
        var queue: [LockOffsets] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: LockOffsets = queue[head]
            head += 1
            for move in puzzle.moves(in: state) {
                guard let next = puzzle.apply(move, to: state) else { continue }
                if !seen.contains(next) {
                    seen.insert(next)
                    queue.append(next)
                }
            }
        }
        return queue
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = try Self.small()
        #expect(puzzle.rulesID == "r03-g06-gradient-locksmith")
        #expect(puzzle.start == Fixture.offsets([0, 0, 0]))
        #expect(puzzle.start == puzzle.level.startOffsets)
        #expect(!puzzle.isSolved(puzzle.start))
        let geared: Puzzle = try Self.geared()
        #expect(geared.rulesID == puzzle.rulesID)
        #expect(geared.start == Fixture.offsets([0, 0, 0, 0]))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = try Self.small()
        let smallMoves: [LockMove] = [
            LockMove(wheel: 1, direction: 1), LockMove(wheel: 1, direction: -1),
            LockMove(wheel: 2, direction: 1), LockMove(wheel: 2, direction: -1),
        ]
        for a in 0..<4 {
            for b in 0..<4 {
                #expect(small.moves(in: Fixture.offsets([0, a, b])) == smallMoves, "state \(a) \(b)")
            }
        }
        #expect(small.moves(in: Fixture.offsets([0, 0])).isEmpty)
        #expect(small.moves(in: Fixture.offsets([0, 0, 0, 0])).isEmpty)

        // The geared wheel and the fixed core have no moves.
        let geared: Puzzle = try Self.geared()
        let gearedMoves: [LockMove] = smallMoves
        #expect(geared.moves(in: geared.start) == gearedMoves)
        #expect(geared.moves(in: Fixture.offsets([0, 3, 5, 3])) == gearedMoves)
        #expect(geared.level.freeWheels == [1, 2])

        // One free wheel between two fixed wheels and a geared one.
        let script: Puzzle = Puzzle(level: try Fixture.script(id: "gl-puzzle-script"))
        let scriptMoves: [LockMove] = [LockMove(wheel: 1, direction: 1), LockMove(wheel: 1, direction: -1)]
        #expect(script.moves(in: script.start) == scriptMoves)
    }

    @Test func applyRefusesMovesOfWheelsThatAreNotFree() throws {
        let geared: Puzzle = try Self.geared(id: "gl-puzzle-refuse")
        let start: LockOffsets = geared.start
        let refused: [LockMove] = [
            LockMove(wheel: 0, direction: 1), LockMove(wheel: 0, direction: -1), LockMove(wheel: 3, direction: 1),
            LockMove(wheel: 3, direction: -1), LockMove(wheel: -1, direction: 1), LockMove(wheel: 4, direction: 1),
            LockMove(wheel: 1, direction: 0), LockMove(wheel: 1, direction: 2), LockMove(wheel: 2, direction: -2),
        ]
        for move in refused {
            #expect(geared.apply(move, to: start) == nil, "\(move)")
        }
        let wrongSizes: [LockOffsets] = [Fixture.offsets([]), Fixture.offsets([0, 0, 0]),
                                         Fixture.offsets([0, 0, 0, 0, 0])]
        for state in wrongSizes {
            #expect(geared.apply(LockMove(wheel: 1, direction: 1), to: state) == nil, "\(state.wheels)")
            #expect(geared.moves(in: state).isEmpty, "\(state.wheels)")
            #expect(!geared.isSolved(state), "\(state.wheels)")
        }
        let script: Puzzle = Puzzle(level: try Fixture.script(id: "gl-puzzle-refuse-fixed"))
        #expect(script.apply(LockMove(wheel: 2, direction: 1), to: script.start) == nil)
        #expect(script.apply(LockMove(wheel: 3, direction: -1), to: script.start) == nil)
    }

    @Test func applyDragsGearedWheels() throws {
        let geared: Puzzle = try Self.geared(id: "gl-puzzle-drag")
        let up: LockOffsets? = geared.apply(LockMove(wheel: 1, direction: 1), to: geared.start)
        #expect(up == Fixture.offsets([0, 1, 0, 5]))
        let down: LockOffsets? = geared.apply(LockMove(wheel: 1, direction: -1), to: geared.start)
        #expect(down == Fixture.offsets([0, 5, 0, 1]))
        let other: LockOffsets? = geared.apply(LockMove(wheel: 2, direction: 1), to: geared.start)
        #expect(other == Fixture.offsets([0, 0, 1, 0]))
        var state: LockOffsets = geared.start
        for _ in 0..<3 {
            guard let next = geared.apply(LockMove(wheel: 1, direction: 1), to: state) else {
                Issue.record("a free wheel's move was refused")
                return
            }
            state = next
        }
        #expect(state == Fixture.offsets([0, 3, 0, 3]))
        #expect(geared.isSolved(state))
        for move in geared.moves(in: geared.start) {
            let ruled: LockOffsets? = geared.apply(move, to: geared.start)
            let turned: LockOffsets = GradientLocksmithLock.turned(geared.level, offsets: geared.start,
                                                                   wheel: move.wheel, by: move.direction)
            #expect(ruled == turned, "\(move)")
        }
    }

    @Test func movesMatchPlayTurns() throws {
        let level: Level = try Fixture.counterexample3(id: "gl-puzzle-play", budget: 60)
        let puzzle: Puzzle = Puzzle(level: level)
        let prefixes: [[GradientLocksmithAction]] = [
            [],
            [.turn(wheel: 1, direction: 1, control: "wheel.1", tick: 0)],
            [.turn(wheel: 2, direction: -1, control: "wheel.2", tick: 0),
             .turn(wheel: 1, direction: -1, control: "wheel.1", tick: 0)],
        ]
        for prefix in prefixes {
            var base: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
            for action in prefix { _ = base.apply(action) }
            let state: LockOffsets = base.state.offsets
            for move in puzzle.moves(in: state) {
                var play: GradientLocksmithPlay = base
                let control: String = GradientLocksmithAction.controlID(wheel: move.wheel)
                let action: GradientLocksmithAction = .turn(wheel: move.wheel, direction: move.direction,
                                                            control: control, tick: 0)
                let result: Result<GradientLocksmithState, ActionRejected> = play.apply(action)
                let accepted: GradientLocksmithState? = try? result.get()
                #expect(accepted?.offsets == puzzle.apply(move, to: state), "prefix \(prefix.count) move \(move)")
            }
        }
    }

    @Test func isSolvedEqualsJudgementOnEveryReachableState() throws {
        let puzzle: Puzzle = try Self.small()
        let states: [LockOffsets] = Self.reachable(puzzle)
        var expected: Set<LockOffsets> = []
        for a in 0..<4 {
            for b in 0..<4 { expected.insert(Fixture.offsets([0, a, b])) }
        }
        #expect(states.count == 16)
        #expect(Set(states) == expected)
        var solved: [LockOffsets] = []
        for state in states {
            let judged: Bool = GradientLocksmithLock.judge(puzzle.level, offsets: state).isOpen
            let explicit: Bool = LocksmithPlayRecompute.reason(puzzle.level, state.wheels) == nil
            let ruled: Bool = puzzle.isSolved(state)
            #expect(ruled == judged, "state \(state.wheels)")
            #expect(ruled == explicit, "state \(state.wheels)")
            if ruled { solved.append(state) }
        }
        #expect(solved == [Fixture.offsets([0, 1, 2])])

        let geared: Puzzle = try Self.geared(id: "gl-puzzle-reach")
        let gearedStates: [LockOffsets] = Self.reachable(geared)
        #expect(gearedStates.count == 36)
        var gearedSolved: [LockOffsets] = []
        for state in gearedStates {
            #expect(state.wheels[3] == (6 - state.wheels[1]) % 6, "state \(state.wheels)")
            let explicit: Bool = LocksmithPlayRecompute.reason(geared.level, state.wheels) == nil
            #expect(geared.isSolved(state) == explicit, "state \(state.wheels)")
            if geared.isSolved(state) { gearedSolved.append(state) }
        }
        #expect(gearedSolved == [Fixture.offsets([0, 3, 0, 3])])
    }

    @Test func certifyValidWithShortestThree() throws {
        let puzzle: Puzzle = try Self.small()
        let solution: [LockMove] = [
            LockMove(wheel: 1, direction: 1), LockMove(wheel: 2, direction: 1), LockMove(wheel: 2, direction: 1),
        ]
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let promises: [PuzzleUniqueness] = [.none, .goal]
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
            #expect(certificate.shortest == 3, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.maxBranching == 4, "promise \(promise)")
            #expect(certificate.explored == 16, "promise \(promise)")
        }
        // Several orders (and wheel 2 either way) reach the one open setting in 3 moves: no unique solution path.
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: solution, uniqueness: .solution,
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(unique, rules: puzzle).verdict == .notUnique)

        let geared: Puzzle = try Self.geared(id: "gl-puzzle-certify")
        let turns: [LockMove] = [
            LockMove(wheel: 1, direction: 1), LockMove(wheel: 1, direction: 1), LockMove(wheel: 1, direction: 1),
        ]
        let gearedBudget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 6)
        let gearedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: geared.rulesID, start: geared.start,
                                                                        solution: turns, uniqueness: .goal,
                                                                        budget: gearedBudget)
        let gearedCertificate: PuzzleCertificate = PuzzleValidator.certify(gearedLevel, rules: geared)
        #expect(gearedCertificate.verdict == .valid)
        #expect(gearedCertificate.shortest == 3)
        #expect(gearedCertificate.solvedStates == 1)
        #expect(gearedCertificate.explored == 36)
    }

    @Test func certifyRefusesASolutionThatDoesNotOpenTheLock() throws {
        let puzzle: Puzzle = try Self.small()
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        // (0, 1, 1): pin (1, 2) needs 5 + 6 = 11 but wheel 2 shows 3.
        let solution: [LockMove] = [LockMove(wheel: 1, direction: 1), LockMove(wheel: 2, direction: 1)]
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: solution, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
        #expect(certificate.verdict == .notSolved)
        #expect(!certificate.isValid)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
    }

    @Test func certifyNamesAnIllegalMove() throws {
        let puzzle: Puzzle = try Self.small()
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let up1: LockMove = LockMove(wheel: 1, direction: 1)
        let up2: LockMove = LockMove(wheel: 2, direction: 1)
        let core: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                 solution: [LockMove(wheel: 0, direction: 1), up1,
                                                                            up2, up2],
                                                                 budget: budget)
        #expect(PuzzleValidator.certify(core, rules: puzzle).verdict == .illegalMove(0))
        let twice: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [up1, LockMove(wheel: 2, direction: 2)],
                                                                  budget: budget)
        #expect(PuzzleValidator.certify(twice, rules: puzzle).verdict == .illegalMove(1))
        let outside: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: [up1, up2, LockMove(wheel: 3,
                                                                                                  direction: 1)],
                                                                    budget: budget)
        #expect(PuzzleValidator.certify(outside, rules: puzzle).verdict == .illegalMove(2))
    }
}
