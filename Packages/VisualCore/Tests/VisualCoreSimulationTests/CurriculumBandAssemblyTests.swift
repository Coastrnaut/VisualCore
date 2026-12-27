// CurriculumBandAssemblyTests — feature R03-G07-03 T-R03G0703-003 (FR-R03G0703-012; research D1). The shared band
// assembly checks the band index, then the authored count, before any authored check; calls the authored checks with
// global indices in written order on one seen set; hands that set to the filler; returns the authored values first,
// then the generated ones in the filler's order; and carries the check's error and the filler's refusals unchanged.
// Fixed seeds; test data uses explicit types and plain loops (CI type-check rule).
// R03-G24-04 T-R03G2404-004 (contracts/lift.md L1) adds the stamped form: slot and attempt of every generated value,
// everything else equal to the plain form, and checked values left alone.
import Testing
import VisualCoreSimulation

/// The error enum shape of the curriculum games, conforming through its cases.
private enum AssemblyTestError: CurriculumFillFailure, Equatable {
    case manifest(String)
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
}

/// The authored check shape the tests pass, with `Int` values.
private typealias AssemblyCheck = (_ index: Int, _ seen: inout Set<String>) throws(AssemblyTestError) -> Int

/// The candidate closure shape the tests pass, with `Int` values.
private typealias AssemblyStep = (_ random: inout SeededRandom, _ seen: Set<String>)
    -> Result<CurriculumCandidate<Int>, CurriculumRejection>

/// Runs the assembly and returns its band or its refusal.
private func assemble(band: Int, shapeCount: Int = 5, perBand: Int = 4, authored: Int = 2, authoredCount: Int = 10,
                      attempts: Int = 3, seed: UInt64 = 0x5EED_0703, check: AssemblyCheck,
                      candidate: AssemblyStep) -> Result<CurriculumBandAssembled<Int>, AssemblyTestError> {
    Result<CurriculumBandAssembled<Int>, AssemblyTestError> {
        () throws(AssemblyTestError) -> CurriculumBandAssembled<Int> in
        try CurriculumBandAssembly.assemble(band: band, shapeCount: shapeCount, perBand: perBand, authored: authored,
                                            authoredCount: authoredCount, attempts: attempts, seed: seed,
                                            as: AssemblyTestError.self, check: check, candidate: candidate)
    }
}

/// The band of a successful run; records an issue and returns nil on a refusal.
private func assembled(_ result: Result<CurriculumBandAssembled<Int>, AssemblyTestError>)
    -> CurriculumBandAssembled<Int>? {
    switch result {
    case let .success(value): return value
    case let .failure(error):
        Issue.record("unexpected refusal \(error)")
        return nil
    }
}

/// The refusal of a run; nil when it succeeded.
private func refused(_ result: Result<CurriculumBandAssembled<Int>, AssemblyTestError>) -> AssemblyTestError? {
    if case let .failure(error) = result { return error }
    return nil
}

/// An accepted candidate with value `n`, key "k`n`" and fingerprint "f`n`".
private func acceptStep(_ n: Int, order: Int) -> Result<CurriculumCandidate<Int>, CurriculumRejection> {
    .success(CurriculumCandidate<Int>(value: n, order: order, fingerprint: "f\(n)", key: "k\(n)"))
}

/// A value that remembers its stamp; −1 and −1 before it has one.
private struct StampedValue: Sendable, Equatable {
    let n: Int
    var slot: Int = -1
    var attempt: Int = -1
}

/// One line of a script: the reason of a rejection, or nil for an accepted candidate.
private typealias StampScript = [String?]

/// The outcome of a stamped run and the number of `stamped` calls.
private struct StampedRun {
    let result: Result<CurriculumBandAssembled<StampedValue>, AssemblyTestError>
    let stamps: Int
    let candidates: Int
}

/// Runs the stamped assembly of band 1 on a script read one line per candidate call (its end repeats "end"). The
/// checked values are 100 + index; the generated ones count the calls and are ordered against the call order.
private func stampedRun(script: StampScript, perBand: Int, authored: Int, attempts: Int) -> StampedRun {
    var calls: Int = 0
    var stamps: Int = 0
    let result = Result<CurriculumBandAssembled<StampedValue>, AssemblyTestError> {
        () throws(AssemblyTestError) -> CurriculumBandAssembled<StampedValue> in
        try CurriculumBandAssembly.assemble(
            band: 1, shapeCount: 2, perBand: perBand, authored: authored, authoredCount: 2 * authored,
            attempts: attempts, seed: 0x5EED_2404, as: AssemblyTestError.self,
            check: { (index: Int, seen: inout Set<String>) throws(AssemblyTestError) -> StampedValue in
                seen.insert("a\(index)")
                return StampedValue(n: 100 + index)
            },
            candidate: { (_: inout SeededRandom, _: Set<String>) -> Result<CurriculumCandidate<StampedValue>,
                                                                           CurriculumRejection> in
                let line: String? = calls < script.count ? script[calls] : "end"
                calls += 1
                if let line { return .failure(CurriculumRejection(reason: line)) }
                return .success(CurriculumCandidate<StampedValue>(value: StampedValue(n: calls), order: 100 - calls,
                                                                  fingerprint: "f\(calls)", key: "k\(calls)"))
            },
            stamped: { (value: StampedValue, slot: Int, attempt: Int) -> StampedValue in
                stamps += 1
                return StampedValue(n: value.n, slot: slot, attempt: attempt)
            })
    }
    return StampedRun(result: result, stamps: stamps, candidates: calls)
}

/// A seeded candidate that rejects about one draw in three.
private func seededStep(_ random: inout SeededRandom) -> Result<CurriculumCandidate<StampedValue>,
                                                                CurriculumRejection> {
    let draw: UInt64 = random.next()
    if draw % 3 == 0 { return .failure(CurriculumRejection(reason: "third")) }
    return .success(CurriculumCandidate<StampedValue>(value: StampedValue(n: Int(draw % 1_000)), order: Int(draw % 7),
                                                      fingerprint: "f\(draw)", key: "k\(draw)"))
}

@Suite("CurriculumBandAssembly")
struct CurriculumBandAssemblyTests {
    @Test("authored values come first in global index order, then the generated ones in the filler's order")
    func authoredThenGenerated() {
        var checkedIndices: [Int] = []
        var calls: Int = 0
        let result = assemble(band: 1) { (index: Int, seen: inout Set<String>) throws(AssemblyTestError) -> Int in
            checkedIndices.append(index)
            seen.insert("a\(index)")
            return 100 + index
        } candidate: { (_: inout SeededRandom, _: Set<String>) -> Result<CurriculumCandidate<Int>,
                                                                         CurriculumRejection> in
            calls += 1
            // Descending order values, so the filler's sort reverses the call order.
            return acceptStep(calls, order: 10 - calls)
        }
        let expectedIndices: [Int] = [2, 3]
        #expect(checkedIndices == expectedIndices)
        let band: CurriculumBandAssembled<Int>? = assembled(result)
        let expectedValues: [Int] = [102, 103, 2, 1]
        #expect(band?.values == expectedValues)
        let empty: [String: Int] = [:]
        #expect(band?.rejections == empty)
        #expect(calls == 2)
    }

    @Test("the candidate closure sees the keys the authored checks inserted")
    func seenIsPassedOn() {
        var observed: [Set<String>] = []
        let result = assemble(band: 2) { (index: Int, seen: inout Set<String>) throws(AssemblyTestError) -> Int in
            seen.insert("key\(index)")
            seen.insert("print\(index)")
            return index
        } candidate: { (_: inout SeededRandom, seen: Set<String>) -> Result<CurriculumCandidate<Int>,
                                                                            CurriculumRejection> in
            observed.append(seen)
            return acceptStep(observed.count, order: observed.count)
        }
        #expect(assembled(result) != nil)
        let first: Set<String> = ["key4", "print4", "key5", "print5"]
        let second: Set<String> = ["key4", "print4", "key5", "print5", "k1", "f1"]
        let expected: [Set<String>] = [first, second]
        #expect(observed == expected)
    }

    @Test("a band outside 0 ..< shapeCount is refused before any check, even with too few authored")
    func bandRefusedFirst() {
        let bands: [Int] = [-1, 5, 7]
        for band in bands {
            var checks: Int = 0
            var calls: Int = 0
            let result = assemble(band: band, authoredCount: 0) {
                (index: Int, _: inout Set<String>) throws(AssemblyTestError) -> Int in
                checks += 1
                return index
            } candidate: { (_: inout SeededRandom, _: Set<String>) -> Result<CurriculumCandidate<Int>,
                                                                             CurriculumRejection> in
                calls += 1
                return acceptStep(calls, order: 0)
            }
            let expected: AssemblyTestError = .shape(band: band, reason: "band")
            #expect(refused(result) == expected)
            #expect(checks == 0)
            #expect(calls == 0)
        }
    }

    @Test("an authored count below (band + 1) · authored is refused before any check")
    func authoredCountRefused() {
        let counts: [Int] = [0, 3, 5]
        for count in counts {
            var checks: Int = 0
            let result = assemble(band: 2, authoredCount: count) {
                (index: Int, _: inout Set<String>) throws(AssemblyTestError) -> Int in
                checks += 1
                return index
            } candidate: { (_: inout SeededRandom, _: Set<String>) -> Result<CurriculumCandidate<Int>,
                                                                             CurriculumRejection> in
                acceptStep(1, order: 0)
            }
            let expected: AssemblyTestError = .manifest("authored")
            #expect(refused(result) == expected)
            #expect(checks == 0)
        }
        // Exactly (band + 1) · authored is enough.
        let exact = assemble(band: 2, authoredCount: 6) {
            (index: Int, seen: inout Set<String>) throws(AssemblyTestError) -> Int in
            seen.insert("a\(index)")
            return index
        } candidate: { (_: inout SeededRandom, seen: Set<String>) -> Result<CurriculumCandidate<Int>,
                                                                            CurriculumRejection> in
            acceptStep(seen.count, order: 0)
        }
        #expect(assembled(exact)?.values.count == 4)
    }

    @Test("a throwing check propagates its own error and stops the assembly")
    func checkErrorPropagates() {
        var checkedIndices: [Int] = []
        var calls: Int = 0
        let result = assemble(band: 1, perBand: 5, authored: 3) {
            (index: Int, _: inout Set<String>) throws(AssemblyTestError) -> Int in
            checkedIndices.append(index)
            if index == 4 { throw AssemblyTestError.recipe(index: index, reason: "duplicate") }
            return index
        } candidate: { (_: inout SeededRandom, _: Set<String>) -> Result<CurriculumCandidate<Int>,
                                                                         CurriculumRejection> in
            calls += 1
            return acceptStep(calls, order: 0)
        }
        let expected: AssemblyTestError = .recipe(index: 4, reason: "duplicate")
        #expect(refused(result) == expected)
        let expectedIndices: [Int] = [3, 4]
        #expect(checkedIndices == expectedIndices)
        #expect(calls == 0)
    }

    @Test("a candidate that always rejects exhausts the first generated level with its own counts")
    func exhaustedCarried() {
        var calls: Int = 0
        let result = assemble(band: 1, perBand: 4, authored: 2, attempts: 3) {
            (index: Int, _: inout Set<String>) throws(AssemblyTestError) -> Int in
            index
        } candidate: { (_: inout SeededRandom, _: Set<String>) -> Result<CurriculumCandidate<Int>,
                                                                         CurriculumRejection> in
            calls += 1
            return .failure(CurriculumRejection(reason: calls % 2 == 1 ? "odd" : "even"))
        }
        let counts: [String: Int] = ["odd": 2, "even": 1]
        let expected: AssemblyTestError = .exhausted(band: 1, level: 6, rejections: counts)
        #expect(refused(result) == expected)
        #expect(calls == 3)
    }

    @Test("the filler's shape refusals are carried with the caller's band, after the authored checks")
    func fillerShapeCarried() {
        let perBands: [Int] = [0, 2]
        let authoreds: [Int] = [0, 3]
        let reasons: [String] = ["perBand", "authored"]
        for i in 0..<reasons.count {
            var checks: Int = 0
            var calls: Int = 0
            let result = assemble(band: 1, perBand: perBands[i], authored: authoreds[i], authoredCount: 20) {
                (index: Int, _: inout Set<String>) throws(AssemblyTestError) -> Int in
                checks += 1
                return index
            } candidate: { (_: inout SeededRandom, _: Set<String>) -> Result<CurriculumCandidate<Int>,
                                                                             CurriculumRejection> in
                calls += 1
                return acceptStep(calls, order: 0)
            }
            let expected: AssemblyTestError = .shape(band: 1, reason: reasons[i])
            #expect(refused(result) == expected)
            #expect(checks == authoreds[i])
            #expect(calls == 0)
        }
    }

    @Test("the same inputs give the same values and rejections, equal to the filler's on the authored seen set")
    func deterministic() {
        var bands: [CurriculumBandAssembled<Int>] = []
        for _ in 0..<2 {
            let result = assemble(band: 3, perBand: 6, authored: 2, attempts: 40) {
                (index: Int, seen: inout Set<String>) throws(AssemblyTestError) -> Int in
                seen.insert("a\(index)")
                return -index
            } candidate: { (random: inout SeededRandom, seen: Set<String>) -> Result<CurriculumCandidate<Int>,
                                                                                     CurriculumRejection> in
                let draw: UInt64 = random.next()
                if draw % 3 == 0 { return .failure(CurriculumRejection(reason: "third")) }
                let value: Int = Int(draw % 1_000)
                return .success(CurriculumCandidate<Int>(value: value, order: Int(draw % 7),
                                                         fingerprint: "f\(draw)-\(seen.count)", key: "k\(draw)"))
            }
            if let band = assembled(result) { bands.append(band) }
        }
        #expect(bands.count == 2)
        guard bands.count == 2 else { return }
        #expect(bands[0].values == bands[1].values)
        #expect(bands[0].rejections == bands[1].rejections)
        #expect(bands[0].values.count == 6)
        let authoredValues: [Int] = [-6, -7]
        #expect(Array(bands[0].values.prefix(2)) == authoredValues)
        let start: Set<String> = ["a6", "a7"]
        let direct: CurriculumBandFill<Int>? = try? CurriculumBandFiller.fill(
            band: 3, perBand: 6, authored: 2, attempts: 40, seed: 0x5EED_0703, seen: start
        ) { (random: inout SeededRandom, seen: Set<String>) -> Result<CurriculumCandidate<Int>,
                                                                      CurriculumRejection> in
            let draw: UInt64 = random.next()
            if draw % 3 == 0 { return .failure(CurriculumRejection(reason: "third")) }
            let value: Int = Int(draw % 1_000)
            return .success(CurriculumCandidate<Int>(value: value, order: Int(draw % 7),
                                                     fingerprint: "f\(draw)-\(seen.count)", key: "k\(draw)"))
        }
        var directValues: [Int] = []
        for candidate in direct?.generated ?? [] { directValues.append(candidate.value) }
        #expect(Array(bands[0].values.dropFirst(2)) == directValues)
        #expect(bands[0].rejections == direct?.rejections)
    }

    // MARK: The stamped form (R03-G24-04 lift L1)

    @Test("every generated value carries its slot and the attempt that was accepted")
    func stampedValuesCarrySlotAndAttempt() {
        let script: StampScript = ["x", "y", nil, nil, "x", nil]
        let run: StampedRun = stampedRun(script: script, perBand: 5, authored: 2, attempts: 3)
        guard case .success(let band) = run.result else {
            Issue.record("unexpected refusal")
            return
        }
        // The filler sorts by order, which falls with the call number, so the last slot comes first.
        var expected: [StampedValue] = [StampedValue(n: 102), StampedValue(n: 103)]
        expected.append(StampedValue(n: 6, slot: 4, attempt: 1))
        expected.append(StampedValue(n: 4, slot: 3, attempt: 0))
        expected.append(StampedValue(n: 3, slot: 2, attempt: 2))
        #expect(band.values == expected)
        let counts: [String: Int] = ["x": 2, "y": 1]
        #expect(band.rejections == counts)
        #expect(run.stamps == 3)
        #expect(run.candidates == 6)
        // Without authored levels the slots start at 0.
        let bare: StampScript = [nil, "x", nil]
        let unauthored: StampedRun = stampedRun(script: bare, perBand: 2, authored: 0, attempts: 2)
        guard case .success(let plain) = unauthored.result else {
            Issue.record("unexpected refusal")
            return
        }
        var slots: [StampedValue] = [StampedValue(n: 3, slot: 1, attempt: 1)]
        slots.append(StampedValue(n: 1, slot: 0, attempt: 0))
        #expect(plain.values == slots)
    }

    @Test("apart from the stamp the band equals the plain form's, and a refusal is the same")
    func stampedEqualsPlainApartFromTheStamp() {
        let attempts: [Int] = [40, 0]
        for limit in attempts {
            var values: [[Int]] = []
            var rejections: [[String: Int]] = []
            var refusals: [AssemblyTestError] = []
            var slots: Set<Int> = []
            for isStamped in [false, true] {
                let check = { (index: Int, seen: inout Set<String>) throws(AssemblyTestError) -> StampedValue in
                    seen.insert("a\(index)")
                    return StampedValue(n: -index)
                }
                let candidate = { (random: inout SeededRandom, _: Set<String>)
                    -> Result<CurriculumCandidate<StampedValue>, CurriculumRejection> in seededStep(&random) }
                let result = Result<CurriculumBandAssembled<StampedValue>, AssemblyTestError> {
                    () throws(AssemblyTestError) -> CurriculumBandAssembled<StampedValue> in
                    if !isStamped {
                        return try CurriculumBandAssembly.assemble(
                            band: 3, shapeCount: 5, perBand: 8, authored: 2, authoredCount: 10, attempts: limit,
                            seed: 0x5EED_2404, as: AssemblyTestError.self, check: check, candidate: candidate)
                    }
                    return try CurriculumBandAssembly.assemble(
                        band: 3, shapeCount: 5, perBand: 8, authored: 2, authoredCount: 10, attempts: limit,
                        seed: 0x5EED_2404, as: AssemblyTestError.self, check: check, candidate: candidate,
                        stamped: { (value: StampedValue, slot: Int, attempt: Int) -> StampedValue in
                            StampedValue(n: value.n, slot: slot, attempt: attempt)
                        })
                }
                switch result {
                case .success(let band):
                    var numbers: [Int] = []
                    for value in band.values {
                        numbers.append(value.n)
                        if isStamped { slots.insert(value.slot) }
                    }
                    values.append(numbers)
                    rejections.append(band.rejections)
                case .failure(let error): refusals.append(error)
                }
            }
            if limit == 0 {
                let empty: [String: Int] = [:]
                let refusal: AssemblyTestError = .exhausted(band: 3, level: 26, rejections: empty)
                #expect(refusals == [refusal, refusal])
                continue
            }
            #expect(values.count == 2)
            guard values.count == 2 else { continue }
            #expect(values[0].count == 8)
            #expect(values[0] == values[1])
            #expect(rejections[0] == rejections[1])
            #expect(!rejections[0].isEmpty)
            let expectedSlots: Set<Int> = [-1, 2, 3, 4, 5, 6, 7]
            #expect(slots == expectedSlots)
        }
    }

    @Test("checked values are never stamped")
    func checkedValuesAreNotStamped() {
        let none: StampScript = []
        let run: StampedRun = stampedRun(script: none, perBand: 3, authored: 3, attempts: 2)
        guard case .success(let band) = run.result else {
            Issue.record("unexpected refusal")
            return
        }
        let expected: [StampedValue] = [StampedValue(n: 103), StampedValue(n: 104), StampedValue(n: 105)]
        #expect(band.values == expected)
        #expect(run.stamps == 0)
        #expect(run.candidates == 0)
    }
}
