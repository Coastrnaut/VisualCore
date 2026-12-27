// PlayRestoreCheckTests — feature R03-G05-08 T-R03G0508-003 (agent B) (research D1 L3; contract
// specs/r03-g05-08-persistence-privacy-and-offline-pai/contracts/persistence.md §PlayRestoreCheck). The shared verdict
// of a restored play's check, lifted from Prism's, Ripple's and Archipelago's identical enums. Written before the code
// it proves.
// - `PlayRestoreCheck` has exactly `valid`, `invalidPlay` and `statusMismatch`: the switch below has no default, so a
//   fourth case fails to compile; the three are pairwise unequal and each equals itself.
// - R03-G06-08 T-R03G0608-030: `countersInRange` holds exactly for 0 ≤ moves ≤ budget and tick ≥ 0; `status` gives
//   `valid` for `playing` without calling `committed`, `valid` for a stored status equal to the commit, else
//   `statusMismatch`.
// - R03-G16-08 T-R03G1608-003: `tickIsPossible` accepts an absent tick only at 0 moves in an open play, a tick ≥ 0 and
//   ≥ moves − 1 in an open play, and a tick ≥ 0 and ≥ moves in a judged one; no integer traps.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreSimulation

@Suite struct PlayRestoreCheckTests {
    /// The case name of `check`, by an exhaustive switch (no default).
    fileprivate static func name(_ check: PlayRestoreCheck) -> String {
        switch check {
        case .valid: "valid"
        case .invalidPlay: "invalidPlay"
        case .statusMismatch: "statusMismatch"
        }
    }

    /// The three verdicts, in declaration order.
    fileprivate static let all: [PlayRestoreCheck] = [.valid, .invalidPlay, .statusMismatch]

    @Test func exactlyTheThreeCases() {
        var names: [String] = []
        for check in Self.all {
            names.append(Self.name(check))
        }
        #expect(names == ["valid", "invalidPlay", "statusMismatch"])
    }

    @Test func theCasesArePairwiseDistinct() {
        for (leftIndex, left) in Self.all.enumerated() {
            for (rightIndex, right) in Self.all.enumerated() {
                #expect((left == right) == (leftIndex == rightIndex))
            }
        }
    }

    @Test func aVerdictCrossesConcurrencyDomains() async {
        let verdict: PlayRestoreCheck = .statusMismatch
        let task: Task<PlayRestoreCheck, Never> = Task.detached { () -> PlayRestoreCheck in verdict }
        let returned: PlayRestoreCheck = await task.value
        #expect(returned == .statusMismatch)
    }

    /// A small status for the `status` verdict tests.
    fileprivate enum Phase: Equatable {
        case playing
        case solved
        case failed
    }

    @Test func countersInRangeAtTheMoveBounds() {
        let budget: Int = 12
        #expect(PlayRestoreCheck.countersInRange(movesSpent: 0, budget: budget, lastTick: 5))
        #expect(PlayRestoreCheck.countersInRange(movesSpent: budget, budget: budget, lastTick: 5))
        #expect(!PlayRestoreCheck.countersInRange(movesSpent: budget + 1, budget: budget, lastTick: 5))
        #expect(!PlayRestoreCheck.countersInRange(movesSpent: -1, budget: budget, lastTick: 5))
    }

    @Test func countersInRangeAtTheTickBound() {
        #expect(PlayRestoreCheck.countersInRange(movesSpent: 3, budget: 12, lastTick: 0))
        #expect(!PlayRestoreCheck.countersInRange(movesSpent: 3, budget: 12, lastTick: -1))
    }

    @Test func countersInRangeWithAZeroBudget() {
        #expect(PlayRestoreCheck.countersInRange(movesSpent: 0, budget: 0, lastTick: 0))
    }

    @Test func statusPlayingIsValidWithoutCallingCommitted() {
        var calls: Int = 0
        let verdict: PlayRestoreCheck = PlayRestoreCheck.status(Phase.playing, playing: Phase.playing) { () -> Phase in
            calls += 1
            return Phase.solved
        }
        #expect(verdict == .valid)
        #expect(calls == 0)
    }

    @Test func statusEqualToTheCommitIsValid() {
        var calls: Int = 0
        let verdict: PlayRestoreCheck = PlayRestoreCheck.status(Phase.solved, playing: Phase.playing) { () -> Phase in
            calls += 1
            return Phase.solved
        }
        #expect(verdict == .valid)
        #expect(calls == 1)
    }

    @Test func statusDifferentFromTheCommitIsAMismatch() {
        let verdict: PlayRestoreCheck = PlayRestoreCheck.status(Phase.failed, playing: Phase.playing) { () -> Phase in
            Phase.solved
        }
        #expect(verdict == .statusMismatch)
    }

    // MARK: tickIsPossible (T-R03G1608-003)

    @Test func anAbsentTickNeedsNoMovesAndAnOpenPlay() {
        #expect(PlayRestoreCheck.tickIsPossible(nil, movesSpent: 0, isOpen: true))
        #expect(!PlayRestoreCheck.tickIsPossible(nil, movesSpent: 0, isOpen: false))
        for moves in 1...3 {
            #expect(!PlayRestoreCheck.tickIsPossible(nil, movesSpent: moves, isOpen: true), "open, \(moves) moves")
            #expect(!PlayRestoreCheck.tickIsPossible(nil, movesSpent: moves, isOpen: false), "judged, \(moves) moves")
        }
    }

    @Test func anOpenPlaysTickIsAtLeastItsMovesLessOne() {
        for moves in 0...4 {
            for tick in -2...6 {
                let expected: Bool = tick >= 0 && tick >= moves - 1
                let possible: Bool = PlayRestoreCheck.tickIsPossible(tick, movesSpent: moves, isOpen: true)
                #expect(possible == expected, "tick \(tick), \(moves) moves")
            }
        }
        // The first action may carry tick 0.
        #expect(PlayRestoreCheck.tickIsPossible(0, movesSpent: 1, isOpen: true))
        #expect(!PlayRestoreCheck.tickIsPossible(5, movesSpent: 7, isOpen: true))
    }

    @Test func aJudgedPlaysTickIsAtLeastItsMoves() {
        for moves in 0...4 {
            for tick in -2...6 {
                let expected: Bool = tick >= 0 && tick >= moves
                let possible: Bool = PlayRestoreCheck.tickIsPossible(tick, movesSpent: moves, isOpen: false)
                #expect(possible == expected, "tick \(tick), \(moves) moves")
            }
        }
        #expect(PlayRestoreCheck.tickIsPossible(0, movesSpent: 0, isOpen: false), "a check as the first action")
        #expect(!PlayRestoreCheck.tickIsPossible(3, movesSpent: 4, isOpen: false))
    }

    @Test func extremeTicksAndMovesNeverTrap() {
        for isOpen in [true, false] {
            // A negative number of moves is never possible, whatever the tick.
            for moves in [-1, Int.min] {
                #expect(!PlayRestoreCheck.tickIsPossible(nil, movesSpent: moves, isOpen: isOpen), "nil, \(moves)")
                for tick in [Int.min, -1, 0, Int.max] {
                    let possible: Bool = PlayRestoreCheck.tickIsPossible(tick, movesSpent: moves, isOpen: isOpen)
                    #expect(!possible, "tick \(tick), \(moves) moves")
                }
            }
            for moves in [0, 1, Int.max] {
                #expect(!PlayRestoreCheck.tickIsPossible(-1, movesSpent: moves, isOpen: isOpen))
                #expect(!PlayRestoreCheck.tickIsPossible(Int.min, movesSpent: moves, isOpen: isOpen))
                #expect(PlayRestoreCheck.tickIsPossible(Int.max, movesSpent: moves, isOpen: isOpen))
            }
        }
        #expect(PlayRestoreCheck.tickIsPossible(Int.max - 1, movesSpent: Int.max, isOpen: true))
        #expect(!PlayRestoreCheck.tickIsPossible(Int.max - 1, movesSpent: Int.max, isOpen: false))
    }
}
