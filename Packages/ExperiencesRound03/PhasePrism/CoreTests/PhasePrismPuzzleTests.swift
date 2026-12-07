// PhasePrismPuzzleTests — feature R03-G08-01 T-R03G0801-012 (agent C) (FR-R03G0801-010; User Story 5;
// SC-R03G0801-006; clarifications 4 and 5; spec decision 8; contracts/phase-prism-core.md). Phase Prism as a puzzle
// contract: the rules id and start; the moves in their fixed order (adjustable harmonics in packet order, then
// adjustable chambers by layer, then lane, each +1 before −1), the same list on every state, no move for a fixed
// chamber or a locked harmonic and none for a setting of another length; `apply` returns nil exactly where the play
// refuses the dial step for its variable or direction (a fixed chamber, a locked harmonic, an index outside the
// level, a direction other than ±1) and otherwise `PhasePrismCrystal.stepped`'s setting, which is the play's;
// `isSolved` equals the judgement on all 192 settings of `r03-g08-fx-small` (every one reachable), exactly one of
// which solves; `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal` gives `valid` with shortest 3
// and one solved setting on fx-small for the witness phase(c0, +1), phase(c1, −1), harmonic(B, −1)
// (SC-R03G0801-006), names an illegal move and refuses a witness that does not solve; a `certifiedImpossible` level
// is never solved.
//
// Fixture levels (`PrismPuzzleFixture`), built from API.md §Fixtures only: fx-small (3 lanes, 3 layers; c0 lane 0
// layer 1 arm 2 phase 3, c1 lane 1 layer 2 arm 1 phase 2, c2 lane 0 layer 3 arm 3 phase 3, all adjustable; A source 0
// harmonic 1 [1] bead (3, 2); B source 2 harmonic 2 [1, 2, 3] bead (3, 0); trap (2, 0); 4³ · 3 = 192 settings, the
// only solution phases (0, 1, 3) with harmonics (1, 1), 3 moves from the start), fx-small with c2 fixed (48
// settings), counterexample 1 (certified impossible; with B over [1, 2, 3, 4] solved only at phase 3, B at 3) and
// counterexample 3 with its two chambers listed layer 2 first (so the chamber order of the moves differs from the
// index order). Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

/// The fixture levels of the puzzle tests (file header).
private enum PrismPuzzleFixture {
    /// A chamber joining lanes `lane` and `lane + 1` in `layer`, with its arm, start phase and adjustability.
    static func chamber(_ lane: Int, _ layer: Int, _ arm: Int, _ phase: Int,
                        adjustable: Bool = true) -> PrismChamber {
        PrismChamber(lane: lane, layer: layer, arm: arm, phase: phase, adjustable: adjustable)
    }

    /// The facet at (`layer`, `lane`).
    static func facet(_ layer: Int, _ lane: Int) -> PrismFacet {
        PrismFacet(layer: layer, lane: lane)
    }

    /// A packet from `source` at `harmonic` over `allowed` with its beads.
    static func packet(_ source: Int, _ harmonic: Int, _ allowed: [Int], _ beads: [PrismFacet]) -> PrismPacket {
        PrismPacket(source: source, harmonic: harmonic, allowed: allowed, beads: beads)
    }

    /// `r03-g08-fx-small` with the given id and budget; c2 fixed when `fixedThird`.
    static func small(id: String = "r03-g08-fx-small", budget: Int = 6,
                      fixedThird: Bool = false) throws -> PhasePrismLevel {
        let chambers: [PrismChamber] = [
            chamber(0, 1, 2, 3), chamber(1, 2, 1, 2), chamber(0, 3, 3, 3, adjustable: !fixedThird),
        ]
        let packets: [PrismPacket] = [packet(0, 1, [1], [facet(3, 2)]), packet(2, 2, [1, 2, 3], [facet(3, 0)])]
        return try PhasePrismLevel(id: id, lanes: 3, layers: 3, chambers: chambers, packets: packets,
                                   traps: [facet(2, 0)], budget: budget)
    }

    /// Counterexample 1 with its impossibility certificate, or with B over [1, 2, 3, 4] (then not certified).
    static func counterexample1(id: String = "r03-g08-cx-one-harmonic",
                                adjustableB: Bool = false) throws -> PhasePrismLevel {
        let allowedB: [Int] = adjustableB ? [1, 2, 3, 4] : [1]
        let packets: [PrismPacket] = [packet(0, 1, [1], [facet(1, 0)]), packet(0, 1, allowedB, [facet(1, 1)])]
        return try PhasePrismLevel(id: id, lanes: 2, layers: 1, chambers: [chamber(0, 1, 1, 0)], packets: packets,
                                   traps: [], budget: 6, certifiedImpossible: !adjustableB)
    }

    /// Counterexample 3 (`r03-g08-cx-recombine`) with its chambers listed layer 2 first: chamber 0 is the layer-2
    /// chamber, chamber 1 the layer-1 chamber (both lane 0, arm 0, phase 1).
    static func counterexample3Reversed(id: String = "r03-g08-cx-recombine-rev") throws -> PhasePrismLevel {
        let chambers: [PrismChamber] = [chamber(0, 2, 0, 1), chamber(0, 1, 0, 1)]
        return try PhasePrismLevel(id: id, lanes: 2, layers: 2, chambers: chambers,
                                   packets: [packet(0, 1, [1], [facet(2, 1)])], traps: [facet(1, 0)], budget: 6)
    }
}

@Suite struct PhasePrismPuzzleTests {
    typealias Puzzle = PhasePrismPuzzle
    typealias Level = PhasePrismLevel
    private typealias Fixture = PrismPuzzleFixture

    /// A move of chamber `index` by `direction`.
    static func c(_ index: Int, _ direction: Int) -> PrismMove {
        PrismMove(variable: .chamber(index), direction: direction)
    }

    /// A move of the harmonic of packet `packet` by `direction`.
    static func h(_ packet: Int, _ direction: Int) -> PrismMove {
        PrismMove(variable: .harmonic(packet: packet), direction: direction)
    }

    /// The setting of the given phases and harmonics.
    static func setting(_ phases: [Int], _ harmonics: [Int]) -> PrismSetting {
        PrismSetting(phases: phases, harmonics: harmonics)
    }

    /// The moves of fx-small in their fixed order: B's harmonic, then c0, c1, c2 (layers 1, 2, 3).
    static let smallMoves: [PrismMove] = [
        h(1, 1), h(1, -1), c(0, 1), c(0, -1), c(1, 1), c(1, -1), c(2, 1), c(2, -1),
    ]

    /// The fx-small witness in the spec's order: phase(c0, +1), phase(c1, −1), harmonic(B, −1).
    static let witness: [PrismMove] = [c(0, 1), c(1, -1), h(1, -1)]

    /// The unique solution of fx-small.
    static let solution: PrismSetting = PrismSetting(phases: [0, 1, 3], harmonics: [1, 1])

    /// Every state reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [PrismSetting] {
        var seen: Set<PrismSetting> = [puzzle.start]
        var queue: [PrismSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: PrismSetting = queue[head]
            head += 1
            for candidate in puzzle.moves(in: state) {
                guard let next = puzzle.apply(candidate, to: state) else { continue }
                if !seen.contains(next) {
                    seen.insert(next)
                    queue.append(next)
                }
            }
        }
        return queue
    }

    /// All 192 settings of fx-small: phases 0 … 3 for c0, c1, c2 (c0 slowest), A at 1, B over 1, 2, 3 (fastest).
    static func smallSettings() -> [PrismSetting] {
        var result: [PrismSetting] = []
        for a in 0..<4 {
            for b in 0..<4 {
                for d in 0..<4 {
                    for harmonic in 1...3 { result.append(Self.setting([a, b, d], [1, harmonic])) }
                }
            }
        }
        return result
    }

    /// The play action of `move` on `tick`.
    static func action(_ move: PrismMove, tick: Int) -> PhasePrismAction {
        switch move.variable {
        case .chamber(let index): .phase(chamber: index, direction: move.direction, tick: tick)
        case .harmonic(let packet): .harmonic(packet: packet, direction: move.direction, tick: tick)
        }
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        #expect(puzzle.rulesID == "r03-g08-phase-prism")
        #expect(puzzle.start == Self.setting([3, 2, 3], [1, 2]))
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(!puzzle.isSolved(puzzle.start))
        let fixed: Puzzle = Puzzle(level: try Fixture.small(id: "r03-g08-puzzle-fixed", fixedThird: true))
        #expect(fixed.rulesID == puzzle.rulesID)
        #expect(fixed.start == puzzle.start)
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        #expect(Self.smallMoves.count == 8)
        for state in Self.reachable(small) {
            #expect(small.moves(in: state) == Self.smallMoves, "state \(state.canonicalLine)")
        }
        // A setting of another length has no moves.
        #expect(small.moves(in: Self.setting([3, 2], [1, 2])).isEmpty)
        #expect(small.moves(in: Self.setting([3, 2, 3], [1])).isEmpty)

        // The fixed chamber has no moves.
        let fixed: Puzzle = Puzzle(level: try Fixture.small(id: "r03-g08-puzzle-order", fixedThird: true))
        let fixedMoves: [PrismMove] = [Self.h(1, 1), Self.h(1, -1), Self.c(0, 1), Self.c(0, -1), Self.c(1, 1),
                                       Self.c(1, -1)]
        #expect(fixed.moves(in: fixed.start) == fixedMoves)

        // Chambers by layer, then lane, not by index: the layer-1 chamber (index 1) comes first.
        let reversed: Puzzle = Puzzle(level: try Fixture.counterexample3Reversed())
        let reversedMoves: [PrismMove] = [Self.c(1, 1), Self.c(1, -1), Self.c(0, 1), Self.c(0, -1)]
        #expect(reversed.moves(in: reversed.start) == reversedMoves)

        // Locked harmonics have no moves; an adjustable one comes before the chambers.
        let locked: Puzzle = Puzzle(level: try Fixture.counterexample1())
        #expect(locked.moves(in: locked.start) == [Self.c(0, 1), Self.c(0, -1)])
        let open: Puzzle = Puzzle(level: try Fixture.counterexample1(id: "r03-g08-cx-one-harmonic-b",
                                                                      adjustableB: true))
        #expect(open.moves(in: open.start) == [Self.h(1, 1), Self.h(1, -1), Self.c(0, 1), Self.c(0, -1)])
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.small())
        let fixed: Puzzle = Puzzle(level: try Fixture.small(id: "r03-g08-puzzle-apply", fixedThird: true))
        let start: PrismSetting = small.start
        // Explicit refusals: locked harmonic, outside indices, bad directions, another length; the fixed chamber.
        let refused: [(PrismMove, PrismSetting)] = [
            (Self.h(0, 1), start), (Self.h(0, -1), start), (Self.h(2, 1), start), (Self.h(-1, 1), start),
            (Self.c(3, 1), start), (Self.c(-1, -1), start), (Self.c(0, 0), start), (Self.c(0, 2), start),
            (Self.h(1, -2), start), (Self.c(0, 1), Self.setting([3, 2], [1, 2])),
            (Self.h(1, 1), Self.setting([3, 2, 3], [1])),
        ]
        for item in refused {
            #expect(small.apply(item.0, to: item.1) == nil, "\(item.0) on \(item.1.canonicalLine)")
        }
        #expect(fixed.apply(Self.c(2, 1), to: fixed.start) == nil)
        #expect(fixed.apply(Self.c(2, -1), to: fixed.start) == nil)
        // Accepted steps wrap: c0 3 → 0, c1 2 → 1, B 2 → 3 and 2 → 1, then 1 → 3 and 3 → 1.
        let accepted: [(PrismMove, PrismSetting, PrismSetting)] = [
            (Self.c(0, 1), start, Self.setting([0, 2, 3], [1, 2])),
            (Self.c(1, -1), start, Self.setting([3, 1, 3], [1, 2])),
            (Self.h(1, 1), start, Self.setting([3, 2, 3], [1, 3])),
            (Self.h(1, -1), start, Self.setting([3, 2, 3], [1, 1])),
            (Self.h(1, -1), Self.setting([3, 2, 3], [1, 1]), Self.setting([3, 2, 3], [1, 3])),
            (Self.h(1, 1), Self.setting([3, 2, 3], [1, 3]), Self.setting([3, 2, 3], [1, 1])),
        ]
        for item in accepted {
            #expect(small.apply(item.0, to: item.1) == item.2, "\(item.0) on \(item.1.canonicalLine)")
        }

        // On every reachable state, every probe (listed or not) gives the shared step rule's setting or nil.
        var probes: [PrismMove] = Self.smallMoves
        let extra: [PrismMove] = [Self.h(0, 1), Self.h(0, -1), Self.h(2, 1), Self.c(3, -1), Self.c(1, 0)]
        for candidate in extra { probes.append(candidate) }
        let puzzles: [Puzzle] = [small, fixed]
        var refusedCount: Int = 0
        var acceptedCount: Int = 0
        for puzzle in puzzles {
            for state in Self.reachable(puzzle) {
                for candidate in probes {
                    let applied: PrismSetting? = puzzle.apply(candidate, to: state)
                    let stepped: PrismSetting? = PhasePrismCrystal.stepped(puzzle.level, state,
                                                                           variable: candidate.variable,
                                                                           direction: candidate.direction)
                    #expect(applied == stepped, "\(candidate) on \(state.canonicalLine)")
                    if applied == nil { refusedCount += 1 } else { acceptedCount += 1 }
                }
            }
        }
        #expect(refusedCount > 0)
        #expect(acceptedCount > 0)
    }

    @Test func movesMatchPlaySteps() throws {
        let level: Level = try Fixture.small(id: "r03-g08-puzzle-play", budget: 60, fixedThird: true)
        let puzzle: Puzzle = Puzzle(level: level)
        var probes: [PrismMove] = Self.smallMoves
        let extra: [PrismMove] = [Self.h(0, 1), Self.h(0, -1), Self.h(2, 1), Self.c(3, 1), Self.c(0, 2)]
        for candidate in extra { probes.append(candidate) }
        let prefixes: [[PrismMove]] = [
            [], [Self.c(0, 1)], [Self.c(0, 1), Self.h(1, 1), Self.h(1, 1)], [Self.c(1, -1), Self.c(1, -1)],
        ]
        for prefix in prefixes {
            var base: PhasePrismPlay = PhasePrismPlay(level: level)
            var tick: Int = 1
            for candidate in prefix {
                _ = base.apply(Self.action(candidate, tick: tick))
                tick += 1
            }
            #expect(base.state.moves == prefix.count)
            let state: PrismSetting = base.state.setting
            for candidate in probes {
                var play: PhasePrismPlay = base
                let result: Result<PrismPlayState, PrismRejection> = play.apply(Self.action(candidate, tick: tick))
                let applied: PrismSetting? = puzzle.apply(candidate, to: state)
                switch result {
                case .success(let accepted):
                    #expect(accepted.setting == applied, "prefix \(prefix.count) move \(candidate)")
                    #expect(accepted.moves == prefix.count + 1, "prefix \(prefix.count) move \(candidate)")
                case .failure(let rejection):
                    #expect(applied == nil, "prefix \(prefix.count) move \(candidate)")
                    let reasons: Set<PrismRejectReason> = [
                        .unknownControl, .badDirection, .fixedChamber, .harmonicLocked,
                    ]
                    #expect(reasons.contains(rejection.reason), "prefix \(prefix.count) move \(candidate)")
                }
            }
        }
    }

    @Test func isSolvedEqualsJudgementOnEverySetting() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let settings: [PrismSetting] = Self.smallSettings()
        #expect(settings.count == 192)
        #expect(Set(settings).count == 192)
        let states: [PrismSetting] = Self.reachable(puzzle)
        #expect(states.count == 192)
        #expect(Set(states) == Set(settings))
        var solved: [PrismSetting] = []
        for state in settings {
            let judged: Bool = PhasePrismCrystal.judge(puzzle.level, state) == .solved
            #expect(puzzle.isSolved(state) == judged, "state \(state.canonicalLine)")
            if puzzle.isSolved(state) { solved.append(state) }
        }
        #expect(solved == [Self.solution])

        // A certified-impossible level is never solved.
        let impossible: Puzzle = Puzzle(level: try Fixture.counterexample1())
        for phase in 0..<4 {
            #expect(!impossible.isSolved(Self.setting([phase], [1, 1])), "phase \(phase)")
        }
        let open: Puzzle = Puzzle(level: try Fixture.counterexample1(id: "r03-g08-cx-one-harmonic-b",
                                                                      adjustableB: true))
        var openSolved: [PrismSetting] = []
        for state in Self.reachable(open) where open.isSolved(state) { openSolved.append(state) }
        #expect(openSolved == [Self.setting([3], [1, 3])])
    }

    @Test func certifyValidWithShortestThree() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 8)
        let promises: [PuzzleUniqueness] = [.goal, .none]
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: Self.witness, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
            #expect(certificate.shortest == 3, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.maxBranching == 8, "promise \(promise)")
            #expect(certificate.explored == 192, "promise \(promise)")
        }
        // The three witness moves commute: several shortest orders, so no unique solution path.
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: Self.witness, uniqueness: .solution,
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(unique, rules: puzzle).verdict == .notUnique)
        // Another order of the same moves certifies too.
        let reordered: [PrismMove] = [Self.witness[2], Self.witness[0], Self.witness[1]]
        let other: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: reordered, uniqueness: .goal,
                                                                  budget: budget)
        #expect(PuzzleValidator.certify(other, rules: puzzle).verdict == .valid)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.small())
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 8)
        // A locked harmonic is not a move of the level.
        let locked: [PrismMove] = [Self.h(0, 1), Self.witness[0], Self.witness[1], Self.witness[2]]
        let lockedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                        solution: locked, budget: budget)
        #expect(PuzzleValidator.certify(lockedLevel, rules: puzzle).verdict == .illegalMove(0))
        let bad: [PrismMove] = [Self.witness[0], Self.c(1, 2)]
        let badLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: bad, budget: budget)
        #expect(PuzzleValidator.certify(badLevel, rules: puzzle).verdict == .illegalMove(1))
        // Counterexample 2's single step leaves A's bead at 32/64: not solved.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: [Self.witness[0]], uniqueness: .goal,
                                                                    budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // A certified-impossible level certifies no witness.
        let impossible: Puzzle = Puzzle(level: try Fixture.counterexample1())
        let route: [PrismMove] = [Self.c(0, -1)]
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: impossible.rulesID,
                                                                    start: impossible.start, solution: route,
                                                                    budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: impossible).verdict == .notSolved)
    }
}
