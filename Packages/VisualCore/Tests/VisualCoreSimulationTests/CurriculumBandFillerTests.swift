// CurriculumBandFillerTests — feature R03-G03-03 T-R03G0303-002 (FR-R03G0303-012; clarification 5; research D1).
// The shared band filler derives level and attempt seeds from global indices, stops at the first accepted attempt,
// tallies rejections per band, names the exhausted level with its own counts, grows the seen set, sorts by (order,
// fingerprint) and refuses bad shapes before any work. Test data uses explicit types and plain loops (CI type-check
// rule).
import Testing
import VisualCoreSimulation

/// The closure shape the tests pass to the filler, with `Int` values.
fileprivate typealias Step = (_ random: inout SeededRandom, _ seen: Set<String>)
    -> Result<CurriculumCandidate<Int>, CurriculumRejection>

/// Runs the filler and returns its fill or its refusal.
fileprivate func fill(band: Int, perBand: Int, authored: Int, attempts: Int, seed: UInt64 = 42,
                      seen: Set<String> = [], candidate: Step) -> Result<CurriculumBandFill<Int>, CurriculumFillError> {
    Result<CurriculumBandFill<Int>, CurriculumFillError> {
        () throws(CurriculumFillError) -> CurriculumBandFill<Int> in
        try CurriculumBandFiller.fill(band: band, perBand: perBand, authored: authored, attempts: attempts,
                                      seed: seed, seen: seen, candidate: candidate)
    }
}

/// An accepted candidate with key "k`n`" and fingerprint "f`n`" unless given.
fileprivate func accept(_ n: Int, order: Int = 0,
                        fingerprint: String? = nil) -> Result<CurriculumCandidate<Int>, CurriculumRejection> {
    .success(CurriculumCandidate<Int>(value: n, order: order, fingerprint: fingerprint ?? "f\(n)", key: "k\(n)"))
}

/// A rejected attempt with `reason`.
fileprivate func reject(_ reason: String) -> Result<CurriculumCandidate<Int>, CurriculumRejection> {
    .failure(CurriculumRejection(reason: reason))
}

/// The fill of a successful run; records an issue and returns nil on a refusal.
fileprivate func success(_ result: Result<CurriculumBandFill<Int>, CurriculumFillError>) -> CurriculumBandFill<Int>? {
    switch result {
    case let .success(value): return value
    case let .failure(error):
        Issue.record("unexpected refusal \(error.reasonCode)")
        return nil
    }
}

/// The refusal of a run; nil when it succeeded.
fileprivate func refusal(_ result: Result<CurriculumBandFill<Int>, CurriculumFillError>) -> CurriculumFillError? {
    if case let .failure(error) = result { return error }
    return nil
}

@Suite("CurriculumBandFiller")
struct CurriculumBandFillerTests {
    @Test("level and attempt seeds come from global indices; the third attempt of each level is accepted")
    func seedsFollowGlobalIndices() {
        let seed: UInt64 = 0xC0FFEE
        var observed: [UInt64] = []
        var call: Int = 0
        let result = fill(band: 1, perBand: 4, authored: 1, attempts: 5, seed: seed) { random, _ in
            observed.append(random.next())
            call += 1
            return call % 3 == 0 ? accept(call, order: call) : reject("early")
        }
        var expected: [UInt64] = []
        for position in 1..<4 {
            let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(1 * 4 + position))
            for attempt in 0..<3 {
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
                expected.append(random.next())
            }
        }
        #expect(observed == expected)
        let fillResult: CurriculumBandFill<Int>? = success(result)
        let tally: [String: Int] = ["early": 6]
        #expect(fillResult?.rejections == tally)
        #expect(fillResult?.generated.count == 3)
    }

    @Test("the first accepted attempt ends the level's attempts")
    func firstSuccessEndsAttempts() {
        var calls: Int = 0
        let result = fill(band: 0, perBand: 5, authored: 2, attempts: 10) { _, _ in
            calls += 1
            return accept(calls)
        }
        #expect(calls == 3)
        let fillResult: CurriculumBandFill<Int>? = success(result)
        let empty: [String: Int] = [:]
        #expect(fillResult?.rejections == empty)
        let values: [Int] = fillResult?.generated.map { (c: CurriculumCandidate<Int>) -> Int in c.value } ?? []
        let expectedValues: [Int] = [1, 2, 3]
        #expect(values == expectedValues)
    }

    @Test("rejections are counted per reason and summed over the band")
    func rejectionTallyPerBand() {
        var attempt: Int = 0
        var level: Int = 0
        let result = fill(band: 3, perBand: 3, authored: 0, attempts: 4) { _, _ in
            // Level n rejects n times ("a" first, then "b"), then accepts.
            if attempt < level {
                attempt += 1
                return reject(attempt % 2 == 1 ? "a" : "b")
            }
            let accepted = accept(level, order: level)
            attempt = 0
            level += 1
            return accepted
        }
        let fillResult: CurriculumBandFill<Int>? = success(result)
        let tally: [String: Int] = ["a": 2, "b": 1]
        #expect(fillResult?.rejections == tally)
    }

    @Test("an exhausted level names its band, global index and only its own counts")
    func exhaustedNamesLevel() {
        var call: Int = 0
        let result = fill(band: 2, perBand: 3, authored: 1, attempts: 3) { _, _ in
            defer { call += 1 }
            if call == 0 { return reject("early") }
            if call == 1 { return accept(1) }
            return reject(call % 2 == 0 ? "even" : "odd")
        }
        let counts: [String: Int] = ["even": 2, "odd": 1]
        let expected: CurriculumFillError = .exhausted(band: 2, level: 8, rejections: counts)
        #expect(refusal(result) == expected)
        #expect(refusal(result)?.reasonCode == "vc.curriculum.exhausted")
        #expect(call == 5)
    }

    @Test("accepted keys and fingerprints join seen, and later calls see them")
    func seenGrows() {
        var observedSeen: [Set<String>] = []
        var calls: Int = 0
        let start: Set<String> = ["authored-key"]
        let result = fill(band: 0, perBand: 3, authored: 1, attempts: 2, seen: start) { _, seen in
            observedSeen.append(seen)
            calls += 1
            return accept(calls)
        }
        let first: Set<String> = ["authored-key"]
        let second: Set<String> = ["authored-key", "k1", "f1"]
        let expectedSeen: [Set<String>] = [first, second]
        #expect(observedSeen == expectedSeen)
        let grown: Set<String> = ["authored-key", "k1", "f1", "k2", "f2"]
        #expect(success(result)?.seen == grown)
    }

    @Test("generated candidates are sorted by order, then fingerprint")
    func sortedByOrderThenFingerprint() {
        let orders: [Int] = [3, 1, 3, 1]
        let fingerprints: [String] = ["d", "c", "a", "b"]
        var calls: Int = 0
        let result = fill(band: 0, perBand: 4, authored: 0, attempts: 1) { _, _ in
            let n: Int = calls
            calls += 1
            return accept(n, order: orders[n], fingerprint: fingerprints[n])
        }
        let generated: [CurriculumCandidate<Int>] = success(result)?.generated ?? []
        let sortedFingerprints: [String] = generated.map { (c: CurriculumCandidate<Int>) -> String in c.fingerprint }
        let sortedValues: [Int] = generated.map { (c: CurriculumCandidate<Int>) -> Int in c.value }
        let expectedFingerprints: [String] = ["b", "c", "a", "d"]
        let expectedValues: [Int] = [3, 1, 2, 0]
        #expect(sortedFingerprints == expectedFingerprints)
        #expect(sortedValues == expectedValues)
    }

    @Test("zero or negative attempts exhaust the first generated level at once with empty counts")
    func noAttemptsExhaustAtOnce() {
        let attemptCounts: [Int] = [0, -2]
        for attempts in attemptCounts {
            var calls: Int = 0
            let result = fill(band: 1, perBand: 5, authored: 2, attempts: attempts) { _, _ in
                calls += 1
                return accept(calls)
            }
            let empty: [String: Int] = [:]
            let expected: CurriculumFillError = .exhausted(band: 1, level: 7, rejections: empty)
            #expect(refusal(result) == expected)
            #expect(calls == 0)
        }
    }

    @Test("bad shapes are refused before any closure call")
    func shapeRefusals() {
        let bands: [Int] = [-1, 0, 0, 0]
        let perBands: [Int] = [4, 0, 4, 4]
        let authoreds: [Int] = [0, 0, -1, 5]
        let names: [String] = ["band", "perBand", "authored", "authored"]
        for i in 0..<names.count {
            var calls: Int = 0
            let result = fill(band: bands[i], perBand: perBands[i], authored: authoreds[i], attempts: 3) { _, _ in
                calls += 1
                return accept(calls)
            }
            let expected: CurriculumFillError = .shape(names[i])
            #expect(refusal(result) == expected)
            #expect(refusal(result)?.reasonCode == "vc.curriculum.shape")
            #expect(calls == 0)
        }
    }

    @Test("a fully authored band returns an empty fill with seen unchanged")
    func fullyAuthoredBandIsEmpty() {
        var calls: Int = 0
        let start: Set<String> = ["k-a", "f-a"]
        let result = fill(band: 4, perBand: 2, authored: 2, attempts: 3, seen: start) { _, _ in
            calls += 1
            return accept(calls)
        }
        let fillResult: CurriculumBandFill<Int>? = success(result)
        let empty: [String: Int] = [:]
        #expect(fillResult?.generated.isEmpty == true)
        #expect(fillResult?.rejections == empty)
        #expect(fillResult?.seen == start)
        #expect(calls == 0)
    }
}

/// The error enum shape of the curriculum games, conforming through its cases (R03-G06-03 T-R03G0603-026).
private enum FillTestError: CurriculumFillFailure, Equatable {
    case manifest(String)
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
}

/// Runs the mapped filler and returns its fill or its mapped refusal.
private func mappedFill(band: Int, perBand: Int, authored: Int, attempts: Int,
                        candidate: Step) -> Result<CurriculumBandFill<Int>, FillTestError> {
    Result<CurriculumBandFill<Int>, FillTestError> {
        () throws(FillTestError) -> CurriculumBandFill<Int> in
        try CurriculumBandFiller.fill(band: band, perBand: perBand, authored: authored, attempts: attempts,
                                      seed: 42, seen: [], as: FillTestError.self, candidate: candidate)
    }
}

/// The mapped refusal of a run; nil when it succeeded.
private func mappedRefusal(_ result: Result<CurriculumBandFill<Int>, FillTestError>) -> FillTestError? {
    if case let .failure(error) = result { return error }
    return nil
}

@Suite("CurriculumBandFiller mapped to a game error")
struct CurriculumBandFillerMappedTests {
    @Test("a success equals the unmapped fill")
    func successIsUnchanged() {
        var a: Int = 0
        var b: Int = 0
        let plain = fill(band: 1, perBand: 4, authored: 1, attempts: 2) { _, _ in
            a += 1
            return a % 2 == 0 ? accept(a) : reject("odd")
        }
        let mapped = mappedFill(band: 1, perBand: 4, authored: 1, attempts: 2) { _, _ in
            b += 1
            return b % 2 == 0 ? accept(b) : reject("odd")
        }
        let mappedFill: CurriculumBandFill<Int>? = try? mapped.get()
        #expect(mappedFill != nil)
        var mappedValues: [Int] = []
        for candidate in mappedFill?.generated ?? [] { mappedValues.append(candidate.value) }
        var plainValues: [Int] = []
        for candidate in success(plain)?.generated ?? [] { plainValues.append(candidate.value) }
        #expect(!plainValues.isEmpty)
        #expect(mappedValues == plainValues)
        #expect(mappedFill?.rejections == success(plain)?.rejections)
        #expect(mappedFill?.seen == success(plain)?.seen)
    }

    @Test("exhausted keeps its values; a shape refusal gains the caller's band")
    func failuresAreMapped() {
        let exhausted = mappedFill(band: 1, perBand: 5, authored: 2, attempts: 0) { _, _ in accept(1) }
        let empty: [String: Int] = [:]
        let expectedExhausted: FillTestError = .exhausted(band: 1, level: 7, rejections: empty)
        #expect(mappedRefusal(exhausted) == expectedExhausted)
        let shape = mappedFill(band: 3, perBand: 0, authored: 0, attempts: 1) { _, _ in accept(1) }
        let expectedShape: FillTestError = .shape(band: 3, reason: "perBand")
        #expect(mappedRefusal(shape) == expectedShape)
    }
}
