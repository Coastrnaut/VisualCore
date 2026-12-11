// CurriculumAcceptanceTests — feature R03-G08-03 (research D1). The shared acceptance verdict returns nil for a
// passing summary and calls the replay closure exactly once; returns each reason for its failure; gives every check
// precedence over the later ones; skips a nil certificate or target comparison; accepts both ends of the move band
// and a budget sum equal to the largest budget; never calls the replay closure after an earlier failure; and is
// deterministic. Test data uses explicit types and plain loops (CI type-check rule).
import Testing
import VisualCoreSimulation

/// The move band of every scenario.
private let band: ClosedRange<Int> = 3 ... 8
/// The slack of every scenario.
private let slack: Int = 2
/// The largest budget of a passing scenario (5 + 2 ≤ 10).
private let passingBudget: Int = 10

/// The checks after the kind, in verdict order, by their rejection reason.
private let laterReasons: [String] = [
    "uncertified", "ambiguous", "targetFails", "outOfBand", "overBudget", "noContrast", "unverified",
]

/// The non-solved kinds with their rejection reasons, in verdict order.
private let kindReasons: [(kind: CurriculumSolveKind, reason: String)] = [
    (kind: .trivial, reason: "trivial"), (kind: .unsolvable, reason: "unsolvable"),
    (kind: .undecided, reason: "undecided"),
]

/// One verdict input: the summary, the largest budget and the replay closure's answer.
private struct Scenario {
    let summary: CurriculumSolveSummary
    let largestBudget: Int
    let replayAnswer: Bool
}

/// A scenario that fails exactly the later checks named in `failing` (reasons from `laterReasons`).
private func scenario(kind: CurriculumSolveKind = .solved, failing: Set<String> = []) -> Scenario {
    // "outOfBand" moves the count above the band; "overBudget" lowers the budget below 5 + 2 instead.
    let moveCount: Int = failing.contains("outOfBand") ? 9 : 5
    let budget: Int = failing.contains("overBudget") ? 6 : max(passingBudget, moveCount + slack)
    let summary: CurriculumSolveSummary = CurriculumSolveSummary(
        kind: kind, certified: !failing.contains("uncertified"), unique: !failing.contains("ambiguous"),
        targetMatches: !failing.contains("targetFails"), moveCount: moveCount,
        hasContrast: !failing.contains("noContrast"))
    return Scenario(summary: summary, largestBudget: budget, replayAnswer: !failing.contains("unverified"))
}

/// The verdict of `input` and the number of replay calls it made.
private func run(_ input: Scenario, moves: ClosedRange<Int> = band) -> (reason: String?, replays: Int) {
    var calls: Int = 0
    let rejection: CurriculumRejection? = CurriculumAcceptance.verdict(
        input.summary, moves: moves, slack: slack, largestBudget: input.largestBudget) { () -> Bool in
        calls += 1
        return input.replayAnswer
    }
    return (reason: rejection?.reason, replays: calls)
}

@Suite("CurriculumAcceptance")
struct CurriculumAcceptanceTests {
    @Test("a passing summary gives nil and calls the replay closure exactly once")
    func passingSummary() {
        let outcome: (reason: String?, replays: Int) = run(scenario())
        #expect(outcome.reason == nil)
        #expect(outcome.replays == 1)
    }

    @Test("each non-solved kind gives its reason and never calls the replay closure")
    func nonSolvedKinds() {
        for entry in kindReasons {
            let outcome: (reason: String?, replays: Int) = run(scenario(kind: entry.kind))
            #expect(outcome.reason == entry.reason)
            #expect(outcome.replays == 0)
        }
    }

    @Test("a non-solved kind wins over every later failure at once")
    func kindBeforeEveryLaterCheck() {
        let all: Set<String> = Set<String>(laterReasons)
        for entry in kindReasons {
            let outcome: (reason: String?, replays: Int) = run(scenario(kind: entry.kind, failing: all))
            #expect(outcome.reason == entry.reason)
            #expect(outcome.replays == 0)
        }
    }

    @Test("a non-solved kind reads no later field: a nil certificate and target change nothing")
    func kindReadsNothingElse() {
        for entry in kindReasons {
            let summary: CurriculumSolveSummary = CurriculumSolveSummary(
                kind: entry.kind, certified: nil, unique: false, targetMatches: nil, moveCount: Int.max,
                hasContrast: false)
            var calls: Int = 0
            let rejection: CurriculumRejection? = CurriculumAcceptance.verdict(
                summary, moves: band, slack: Int.max, largestBudget: Int.min) { () -> Bool in
                calls += 1
                return true
            }
            #expect(rejection?.reason == entry.reason)
            #expect(calls == 0)
        }
    }

    @Test("each later check alone gives its reason; the replay runs only when every earlier check passed")
    func eachLaterCheck() {
        for reason in laterReasons {
            let outcome: (reason: String?, replays: Int) = run(scenario(failing: [reason]))
            #expect(outcome.reason == reason)
            let expectedReplays: Int = reason == "unverified" ? 1 : 0
            #expect(outcome.replays == expectedReplays)
        }
    }

    @Test("of two adjacent failures the earlier one is returned")
    func adjacentPrecedence() {
        let undecided: (reason: String?, replays: Int) = run(scenario(kind: .undecided, failing: ["uncertified"]))
        #expect(undecided.reason == "undecided")
        #expect(undecided.replays == 0)
        for index in 0 ..< laterReasons.count - 1 {
            let earlier: String = laterReasons[index]
            let later: String = laterReasons[index + 1]
            let outcome: (reason: String?, replays: Int) = run(scenario(failing: [earlier, later]))
            #expect(outcome.reason == earlier, "\(earlier) before \(later)")
            #expect(outcome.replays == 0)
        }
    }

    @Test("every check wins over every later one")
    func fullPrecedence() {
        for index in 0 ..< laterReasons.count {
            let failing: Set<String> = Set<String>(laterReasons[index...])
            let outcome: (reason: String?, replays: Int) = run(scenario(failing: failing))
            #expect(outcome.reason == laterReasons[index])
        }
    }

    @Test("a nil certificate and a nil target comparison skip their checks")
    func nilSkips() {
        let certifiedValues: [Bool?] = [nil, true]
        let targetValues: [Bool?] = [nil, true]
        for certified in certifiedValues {
            for targetMatches in targetValues {
                let summary: CurriculumSolveSummary = CurriculumSolveSummary(
                    kind: .solved, certified: certified, unique: true, targetMatches: targetMatches, moveCount: 5,
                    hasContrast: true)
                let outcome: (reason: String?, replays: Int) = run(
                    Scenario(summary: summary, largestBudget: passingBudget, replayAnswer: true))
                #expect(outcome.reason == nil)
                #expect(outcome.replays == 1)
            }
        }
        let skipped: CurriculumSolveSummary = CurriculumSolveSummary(
            kind: .solved, certified: nil, unique: false, targetMatches: nil, moveCount: 5, hasContrast: true)
        let ambiguous: (reason: String?, replays: Int) = run(
            Scenario(summary: skipped, largestBudget: passingBudget, replayAnswer: true))
        #expect(ambiguous.reason == "ambiguous")
        let noTarget: CurriculumSolveSummary = CurriculumSolveSummary(
            kind: .solved, certified: true, unique: true, targetMatches: nil, moveCount: 9, hasContrast: true)
        let outOfBand: (reason: String?, replays: Int) = run(
            Scenario(summary: noTarget, largestBudget: passingBudget + 10, replayAnswer: true))
        #expect(outOfBand.reason == "outOfBand")
    }

    @Test("both ends of the move band pass; one past either end is out of band")
    func moveBandBoundaries() {
        let counts: [Int] = [band.lowerBound - 1, band.lowerBound, band.upperBound, band.upperBound + 1]
        let expected: [String?] = ["outOfBand", nil, nil, "outOfBand"]
        for index in 0 ..< counts.count {
            let summary: CurriculumSolveSummary = CurriculumSolveSummary(
                kind: .solved, certified: true, unique: true, targetMatches: true, moveCount: counts[index],
                hasContrast: true)
            let outcome: (reason: String?, replays: Int) = run(
                Scenario(summary: summary, largestBudget: band.upperBound + slack, replayAnswer: true))
            #expect(outcome.reason == expected[index], "moveCount \(counts[index])")
        }
    }

    @Test("a budget sum equal to the largest budget passes; one more is over budget")
    func budgetBoundary() {
        let summary: CurriculumSolveSummary = CurriculumSolveSummary(
            kind: .solved, certified: true, unique: true, targetMatches: true, moveCount: 5, hasContrast: true)
        let equal: (reason: String?, replays: Int) = run(
            Scenario(summary: summary, largestBudget: 5 + slack, replayAnswer: true))
        #expect(equal.reason == nil)
        #expect(equal.replays == 1)
        let over: (reason: String?, replays: Int) = run(
            Scenario(summary: summary, largestBudget: 5 + slack - 1, replayAnswer: true))
        #expect(over.reason == "overBudget")
        #expect(over.replays == 0)
    }

    @Test("the same inputs give the same verdict twice")
    func determinism() {
        var inputs: [Scenario] = [scenario()]
        for entry in kindReasons {
            inputs.append(scenario(kind: entry.kind))
        }
        for reason in laterReasons {
            inputs.append(scenario(failing: [reason]))
        }
        for input in inputs {
            let first: (reason: String?, replays: Int) = run(input)
            let second: (reason: String?, replays: Int) = run(input)
            #expect(first.reason == second.reason)
            #expect(first.replays == second.replays)
        }
    }

    @Test("the kind's raw values and case order are stable")
    func kindCases() {
        let names: [String] = CurriculumSolveKind.allCases.map { (kind: CurriculumSolveKind) -> String in
            kind.rawValue
        }
        let expected: [String] = ["solved", "trivial", "unsolvable", "undecided"]
        #expect(names == expected)
    }
}
