// CurriculumDrawTests — feature R03-G09-03 T-R03G0903-004 (US5; research D1; contracts/curriculum-draw.md §Tests).
// The shared start draw refuses bad inputs before any random call, gives a pinned draw and generator state for a fixed
// seed, skips in the order equal → solves → distance, wraps indices cyclically, and agrees with a hand-written loop of
// Phase Prism's pre-lift form on 1,000 seeded cases (results, generator states and random-call counts). The competitor
// pick returns the first solution other than the goal. Test data uses explicit types and plain loops (CI type-check
// rule).
import Testing
import VisualCoreSimulation

/// The cyclic distance between `draw` and `target`: per variable the shorter way round its domain, summed.
fileprivate func cyclicDistance(_ draw: [Int], _ target: [Int], sizes: [Int]) -> Int {
    var total: Int = 0
    for index in 0..<draw.count {
        let gap: Int = abs(draw[index] - target[index])
        total += min(gap, sizes[index] - gap)
    }
    return total
}

/// A deterministic hash of an index vector, used by the equivalence closures.
fileprivate func vectorHash(_ vector: [Int]) -> Int {
    var hash: Int = 17
    for value in vector { hash = (hash &* 31 &+ value) & 0x7FFF_FFFF }
    return hash
}

/// The outcome of the Phase Prism–form reference loop: its result, the generator afterwards and its random calls.
fileprivate struct ReferenceOutcome {
    let result: [Int]?
    let random: SeededRandom
    let randomCalls: Int
}

/// Phase Prism's pre-lift `drawStart` loop, written over plain value domains: per try and per variable in order, the
/// position of the target value in its options (`firstIndex ?? 0`), one `random.int((-half)...half)`, the option at
/// `((position + shift) % count + count) % count`; then skip equal, skip solving, check the distance in `moves`.
fileprivate func referenceDraw(domains: [[Int]], target: [Int], halfWidths: [Int], moves: ClosedRange<Int>,
                               tries: Int, random: SeededRandom, distance: ([Int]) -> Int?,
                               solves: ([Int]) -> Bool) -> ReferenceOutcome {
    var generator: SeededRandom = random
    var calls: Int = 0
    for _ in 0..<tries {
        var start: [Int] = target
        for variable in 0..<domains.count {
            let options: [Int] = domains[variable]
            let count: Int = options.count
            let position: Int = options.firstIndex(of: target[variable]) ?? 0
            let half: Int = halfWidths[variable]
            let shift: Int = generator.int((-half)...half)
            calls += 1
            start[variable] = options[((position + shift) % count + count) % count]
        }
        guard start != target else { continue }
        guard !solves(start) else { continue }
        guard let steps = distance(start), moves.contains(steps) else { continue }
        return ReferenceOutcome(result: start, random: generator, randomCalls: calls)
    }
    return ReferenceOutcome(result: nil, random: generator, randomCalls: calls)
}

/// The index of each value of `values` in its domain; the equivalence maps the reference's values back with it.
fileprivate func indices(of values: [Int], in domains: [[Int]]) -> [Int] {
    var result: [Int] = []
    for variable in 0..<values.count {
        result.append(domains[variable].firstIndex(of: values[variable]) ?? -1)
    }
    return result
}

@Suite("CurriculumDraw")
struct CurriculumDrawTests {
    // MARK: Refusals

    @Test("each refused input returns nil and leaves the generator unchanged")
    func refusalsConsumeNothing() {
        let original: SeededRandom = SeededRandom(seed: 0x0903)
        var targets: [[Int]] = []
        var sizeLists: [[Int]] = []
        var halfLists: [[Int]] = []
        var tryCounts: [Int] = []
        // Mismatched sizes length.
        targets.append([0, 1]); sizeLists.append([3]); halfLists.append([1, 1]); tryCounts.append(4)
        // Mismatched half widths length.
        targets.append([0, 1]); sizeLists.append([3, 3]); halfLists.append([1]); tryCounts.append(4)
        // A size 0.
        targets.append([0, 0]); sizeLists.append([3, 0]); halfLists.append([1, 1]); tryCounts.append(4)
        // A half width −1.
        targets.append([0, 1]); sizeLists.append([3, 3]); halfLists.append([1, -1]); tryCounts.append(4)
        // A target index equal to its size.
        targets.append([0, 3]); sizeLists.append([3, 3]); halfLists.append([1, 1]); tryCounts.append(4)
        // A negative target index.
        targets.append([-1, 0]); sizeLists.append([3, 3]); halfLists.append([1, 1]); tryCounts.append(4)
        // Tries 0.
        targets.append([0, 1]); sizeLists.append([3, 3]); halfLists.append([1, 1]); tryCounts.append(0)
        for entry in 0..<targets.count {
            var random: SeededRandom = original
            var closureCalls: Int = 0
            let result: [Int]? = CurriculumDraw.start(
                target: targets[entry], sizes: sizeLists[entry], halfWidths: halfLists[entry], moves: 0...10,
                tries: tryCounts[entry], random: &random,
                distance: { _ in closureCalls += 1; return 1 },
                solves: { _ in closureCalls += 1; return false })
            #expect(result == nil, "case \(entry)")
            #expect(random == original, "case \(entry)")
            #expect(closureCalls == 0, "case \(entry)")
        }
    }

    @Test("an empty vector gives nil after the tries without a random call")
    func emptyVectorDrawsNothing() {
        let original: SeededRandom = SeededRandom(seed: 11)
        var random: SeededRandom = original
        var solvesCalls: Int = 0
        let result: [Int]? = CurriculumDraw.start(target: [], sizes: [], halfWidths: [], moves: 0...10, tries: 8,
                                                  random: &random, distance: { _ in 1 },
                                                  solves: { _ in solvesCalls += 1; return false })
        #expect(result == nil)
        #expect(random == original)
        #expect(solvesCalls == 0)
    }

    // MARK: Pinned draw

    @Test("a fixed seed gives a pinned draw and a pinned generator state; the same inputs twice agree")
    func pinnedDraw() {
        let target: [Int] = [1, 0, 3, 2]
        let sizes: [Int] = [4, 3, 5, 6]
        let halfWidths: [Int] = [2, 1, 2, 3]
        var results: [[Int]?] = []
        var states: [SeededRandom] = []
        for _ in 0..<2 {
            var random: SeededRandom = SeededRandom(seed: 0x0903)
            let result: [Int]? = CurriculumDraw.start(
                target: target, sizes: sizes, halfWidths: halfWidths, moves: 3...4, tries: 64, random: &random,
                distance: { draw in cyclicDistance(draw, target, sizes: sizes) },
                solves: { draw in draw == [2, 0, 3, 2] })
            results.append(result)
            states.append(random)
        }
        #expect(results[0] == [3, 0, 4, 1])
        let words: [String] = ["a84c54c8248dd4a0", "de5e96e9e59dedc7", "922f1e040b483301", "1a67e8055f14924e"]
        #expect(states[0].state.words == words)
        #expect(results[0] == results[1])
        #expect(states[0] == states[1])
    }

    // MARK: Skip order

    @Test("solves is never called for a draw equal to the target; distance never for a solving draw")
    func solvesSkippedForTargetAndDistanceForSolving() {
        let target: [Int] = [2]
        let tries: Int = 40
        let original: SeededRandom = SeededRandom(seed: 77)
        // Replay the shifts to count the draws equal to the target.
        var replay: SeededRandom = original
        var equalDraws: Int = 0
        for _ in 0..<tries {
            if replay.int(-1...1) == 0 { equalDraws += 1 }
        }
        var random: SeededRandom = original
        var solvesCalls: Int = 0
        var distanceCalls: Int = 0
        var sawTarget: Bool = false
        let result: [Int]? = CurriculumDraw.start(
            target: target, sizes: [5], halfWidths: [1], moves: 0...10, tries: tries, random: &random,
            distance: { _ in distanceCalls += 1; return 1 },
            solves: { draw in
                solvesCalls += 1
                if draw == target { sawTarget = true }
                return true
            })
        #expect(result == nil)
        #expect(!sawTarget)
        #expect(distanceCalls == 0)
        #expect(equalDraws > 0)
        #expect(solvesCalls + equalDraws == tries)
        #expect(random == replay)
    }

    @Test("a draw whose distance is outside moves or nil is skipped; nil after the tries")
    func distanceOutsideMovesIsSkipped() {
        let tries: Int = 30
        let original: SeededRandom = SeededRandom(seed: 5)
        var replay: SeededRandom = original
        var equalDraws: Int = 0
        for _ in 0..<tries {
            if replay.int(-1...1) == 0 { equalDraws += 1 }
        }
        let answers: [Int?] = [99, nil]
        for answer in answers {
            var random: SeededRandom = original
            var solvesCalls: Int = 0
            var distanceCalls: Int = 0
            let result: [Int]? = CurriculumDraw.start(
                target: [0], sizes: [4], halfWidths: [1], moves: 1...3, tries: tries, random: &random,
                distance: { _ in distanceCalls += 1; return answer },
                solves: { _ in solvesCalls += 1; return false })
            #expect(result == nil)
            #expect(solvesCalls == distanceCalls)
            #expect(distanceCalls + equalDraws == tries)
            #expect(random == replay)
        }
    }

    @Test("the first draw that passes every skip is returned at once")
    func firstPassingDrawReturned() {
        var random: SeededRandom = SeededRandom(seed: 21)
        var distanceCalls: Int = 0
        let result: [Int]? = CurriculumDraw.start(
            target: [3, 3], sizes: [7, 7], halfWidths: [3, 3], moves: 0...100, tries: 64, random: &random,
            distance: { _ in distanceCalls += 1; return 1 }, solves: { _ in false })
        #expect(result != nil)
        #expect(result != [3, 3])
        #expect(distanceCalls == 1)
    }

    // MARK: Cyclic wrap

    @Test("target index 0 with shift −1 gives size − 1; half width 0 keeps the index and still draws")
    func cyclicWrapAndZeroHalfWidth() {
        // Find a seed whose first shift in −1 … 1 is −1.
        var seed: UInt64 = 0
        var found: Bool = false
        while seed < 1_000 && !found {
            var probe: SeededRandom = SeededRandom(seed: seed)
            if probe.int(-1...1) == -1 { found = true } else { seed += 1 }
        }
        #expect(found)
        let original: SeededRandom = SeededRandom(seed: seed)
        var random: SeededRandom = original
        let result: [Int]? = CurriculumDraw.start(
            target: [0, 2], sizes: [5, 5], halfWidths: [1, 0], moves: 1...1, tries: 1, random: &random,
            distance: { _ in 1 }, solves: { _ in false })
        #expect(result == [4, 2])
        // Both variables drew: two calls of int, the second over 0 … 0.
        var expected: SeededRandom = original
        _ = expected.int(-1...1)
        _ = expected.int(0...0)
        #expect(random == expected)
        // A lone half width 0 always equals the target, yet each try still draws.
        var still: SeededRandom = original
        let none: [Int]? = CurriculumDraw.start(
            target: [2], sizes: [5], halfWidths: [0], moves: 0...10, tries: 3, random: &still,
            distance: { _ in 1 }, solves: { _ in false })
        var advanced: SeededRandom = original
        for _ in 0..<3 { _ = advanced.int(0...0) }
        #expect(none == nil)
        #expect(still != original)
        #expect(still == advanced)
    }

    // MARK: Equivalence with Phase Prism's loop

    @Test("1,000 seeded cases agree with Phase Prism's pre-lift loop: results, states and random calls")
    func equivalenceWithPhasePrismLoop() {
        let base: UInt64 = 0x0903_0005
        var found: Int = 0
        var exhausted: Int = 0
        for number in 0..<1_000 {
            var setup: SeededRandom = SeededRandom(seed: base, index: UInt64(number))
            let variables: Int = setup.int(1...5)
            var sizes: [Int] = []
            var halfWidths: [Int] = []
            var targetIndices: [Int] = []
            var domains: [[Int]] = []
            for variable in 0..<variables {
                let size: Int = setup.int(2...24)
                sizes.append(size)
                halfWidths.append(setup.int(0...6))
                targetIndices.append(setup.int(0...(size - 1)))
                // Distinct, non-contiguous option values, so the reference works on values, not indices.
                var options: [Int] = []
                for option in 0..<size { options.append(option * 7 + variable * 3 + 1) }
                domains.append(options)
            }
            var targetValues: [Int] = []
            for variable in 0..<variables { targetValues.append(domains[variable][targetIndices[variable]]) }
            let low: Int = setup.int(0...4)
            let moves: ClosedRange<Int> = low...(low + setup.int(0...6))
            let tries: Int = setup.int(1...64)
            let fixedSizes: [Int] = sizes
            let fixedTarget: [Int] = targetIndices
            let fixedDomains: [[Int]] = domains
            let drawSeed: UInt64 = SeedDerivation.derive(base, label: "draw-\(number)")
            let original: SeededRandom = SeededRandom(seed: drawSeed)

            // The game closures, judged on indices for the lifted draw and on values for the reference.
            let solvesIndices: ([Int]) -> Bool = { draw in vectorHash(draw) % 5 == 0 }
            let distanceIndices: ([Int]) -> Int? = { draw in
                vectorHash(draw) % 11 == 0 ? nil : cyclicDistance(draw, fixedTarget, sizes: fixedSizes)
            }
            var liftedSolves: Int = 0
            var liftedDistances: Int = 0
            var random: SeededRandom = original
            let lifted: [Int]? = CurriculumDraw.start(
                target: targetIndices, sizes: sizes, halfWidths: halfWidths, moves: moves, tries: tries,
                random: &random,
                distance: { draw in liftedDistances += 1; return distanceIndices(draw) },
                solves: { draw in liftedSolves += 1; return solvesIndices(draw) })

            var referenceSolves: Int = 0
            var referenceDistances: Int = 0
            let reference: ReferenceOutcome = referenceDraw(
                domains: domains, target: targetValues, halfWidths: halfWidths, moves: moves, tries: tries,
                random: original,
                distance: { values in
                    referenceDistances += 1
                    return distanceIndices(indices(of: values, in: fixedDomains))
                },
                solves: { values in
                    referenceSolves += 1
                    return solvesIndices(indices(of: values, in: fixedDomains))
                })

            let referenceIndices: [Int]? = reference.result.map { indices(of: $0, in: domains) }
            #expect(lifted == referenceIndices, "case \(number)")
            #expect(random == reference.random, "case \(number)")
            #expect(liftedSolves == referenceSolves, "case \(number)")
            #expect(liftedDistances == referenceDistances, "case \(number)")
            // The same number of random calls: replaying the reference's call count reaches the same state.
            var replay: SeededRandom = original
            var call: Int = 0
            for _ in 0..<tries {
                for variable in 0..<variables where call < reference.randomCalls {
                    _ = replay.int((-halfWidths[variable])...halfWidths[variable])
                    call += 1
                }
            }
            #expect(replay == random, "case \(number)")
            #expect(reference.randomCalls <= tries * variables, "case \(number)")
            if lifted == nil {
                exhausted += 1
                #expect(reference.randomCalls == tries * variables, "case \(number)")
            } else {
                found += 1
            }
        }
        // Both outcomes occur, so the comparison covers returns and exhaustion.
        #expect(found > 100)
        #expect(exhausted > 10)
    }

    // MARK: Competitor

    @Test("competitor returns the first other solution in order; nil for all-goal and for empty")
    func competitorPick() {
        let goal: [Int] = [1, 2, 3]
        #expect(CurriculumDraw.competitor(goal: goal, solutions: [goal, [1, 2, 4], [0, 0, 0]]) == [1, 2, 4])
        #expect(CurriculumDraw.competitor(goal: goal, solutions: [[0, 0, 0], [1, 2, 4]]) == [0, 0, 0])
        #expect(CurriculumDraw.competitor(goal: goal, solutions: [goal, goal]) == nil)
        #expect(CurriculumDraw.competitor(goal: goal, solutions: []) == nil)
        #expect(CurriculumDraw.competitor(goal: goal, solutions: [goal, [1, 2]]) == [1, 2])
    }
}
