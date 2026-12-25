// CurriculumBandFillerOneTests — feature R03-G14-03 T-R03G1403-006 (FR-R03G1403-012; research D5). One position of
// the shared band filler, `fillOne`, fills exactly what `fill` fills at that position given the seen set `fill` had
// there: the same candidate, counts that sum to `fill`'s tally, an attempt index equal to its rejections. It refuses a
// bad band, perBand or position before any work, exhausts with the global index, and its mapped overload maps like
// the mapped fill. Test data uses explicit types and plain loops (CI type-check rule).
import Testing
import VisualCoreSimulation

/// The closure shape the tests pass to the filler, with `UInt64` values.
fileprivate typealias OneStep = (_ random: inout SeededRandom, _ seen: Set<String>)
    -> Result<CurriculumCandidate<UInt64>, CurriculumRejection>

/// The toy candidate: accepts when the first draw is divisible by 5 and its key is unseen (value, key and fingerprint
/// from the draw, order draw mod 7); otherwise rejects with "seen", "even" or "odd".
fileprivate func toy(_ random: inout SeededRandom,
                     _ seen: Set<String>) -> Result<CurriculumCandidate<UInt64>, CurriculumRejection> {
    let draw: UInt64 = random.next()
    guard draw % 5 == 0 else { return .failure(CurriculumRejection(reason: draw % 2 == 0 ? "even" : "odd")) }
    let key: String = "k\(draw)"
    if seen.contains(key) { return .failure(CurriculumRejection(reason: "seen")) }
    return .success(CurriculumCandidate<UInt64>(value: draw, order: Int(draw % 7), fingerprint: "f\(draw)", key: key))
}

/// The first draw of attempt `attempt` of the level at global index `index`, as the filler seeds it.
fileprivate func firstDraw(seed: UInt64, index: Int, attempt: Int) -> UInt64 {
    let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
    var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
    return random.next()
}

/// Runs `fillOne` and returns its slot or its refusal.
fileprivate func one(band: Int, perBand: Int, position: Int, attempts: Int, seed: UInt64 = 42,
                     seen: Set<String> = [],
                     candidate: OneStep) -> Result<CurriculumSlotFill<UInt64>, CurriculumFillError> {
    Result<CurriculumSlotFill<UInt64>, CurriculumFillError> {
        () throws(CurriculumFillError) -> CurriculumSlotFill<UInt64> in
        try CurriculumBandFiller.fillOne(band: band, perBand: perBand, position: position, attempts: attempts,
                                         seed: seed, seen: seen, candidate: candidate)
    }
}

/// The refusal of a `fillOne` run; nil when it succeeded.
fileprivate func oneRefusal(_ result: Result<CurriculumSlotFill<UInt64>, CurriculumFillError>) -> CurriculumFillError? {
    if case let .failure(error) = result { return error }
    return nil
}

/// The sum of the counts of a tally.
fileprivate func total(_ counts: [String: Int]) -> Int {
    var sum: Int = 0
    for (_, count) in counts { sum += count }
    return sum
}

@Suite("CurriculumBandFiller.fillOne")
struct CurriculumBandFillerOneTests {
    @Test("fillOne at every position of 3 bands equals fill there, and its counts sum to fill's tally")
    func fillOneMatchesFill() throws {
        let seed: UInt64 = 0x5EED_1403
        let perBand: Int = 4
        let attempts: Int = 60
        var seenChain: Set<String> = ["authored-key", "authored-fingerprint"]
        for band in 0...2 {
            var acceptedInFill: [UInt64] = []
            let filled: CurriculumBandFill<UInt64> = try CurriculumBandFiller.fill(
                band: band, perBand: perBand, authored: 0, attempts: attempts, seed: seed, seen: seenChain
            ) { random, seen in
                let answer: Result<CurriculumCandidate<UInt64>, CurriculumRejection> = toy(&random, seen)
                if case let .success(accepted) = answer { acceptedInFill.append(accepted.value) }
                return answer
            }
            #expect(acceptedInFill.count == perBand)
            var seenOne: Set<String> = seenChain
            var tally: [String: Int] = [:]
            var slots: [CurriculumCandidate<UInt64>] = []
            for position in 0..<perBand {
                let slot: CurriculumSlotFill<UInt64> = try CurriculumBandFiller.fillOne(
                    band: band, perBand: perBand, position: position, attempts: attempts, seed: seed, seen: seenOne,
                    candidate: toy)
                if position < acceptedInFill.count { #expect(slot.candidate.value == acceptedInFill[position]) }
                for (reason, count) in slot.rejections { tally[reason, default: 0] += count }
                seenOne.insert(slot.candidate.key)
                seenOne.insert(slot.candidate.fingerprint)
                slots.append(slot.candidate)
            }
            slots.sort { (a: CurriculumCandidate<UInt64>, b: CurriculumCandidate<UInt64>) -> Bool in
                a.order != b.order ? a.order < b.order : a.fingerprint < b.fingerprint
            }
            #expect(slots.count == filled.generated.count)
            for i in 0..<min(slots.count, filled.generated.count) {
                #expect(slots[i].value == filled.generated[i].value)
                #expect(slots[i].order == filled.generated[i].order)
                #expect(slots[i].fingerprint == filled.generated[i].fingerprint)
                #expect(slots[i].key == filled.generated[i].key)
            }
            #expect(tally == filled.rejections)
            #expect(seenOne == filled.seen)
            seenChain = filled.seen
        }
    }

    @Test("the accepted attempt index equals the slot's rejections, and only that attempt's draw is accepted")
    func attemptIndexCountsRejections() throws {
        let seed: UInt64 = 0x0B0E
        var sawLaterAttempt: Bool = false
        for band in 0...2 {
            for position in 0..<4 {
                let slot: CurriculumSlotFill<UInt64> = try CurriculumBandFiller.fillOne(
                    band: band, perBand: 4, position: position, attempts: 60, seed: seed, seen: [], candidate: toy)
                let index: Int = band * 4 + position
                #expect(slot.attempt == total(slot.rejections))
                #expect(slot.candidate.value == firstDraw(seed: seed, index: index, attempt: slot.attempt))
                #expect(slot.candidate.value % 5 == 0)
                var expected: [String: Int] = [:]
                for attempt in 0..<slot.attempt {
                    let draw: UInt64 = firstDraw(seed: seed, index: index, attempt: attempt)
                    #expect(draw % 5 != 0)
                    expected[draw % 2 == 0 ? "even" : "odd", default: 0] += 1
                }
                #expect(slot.rejections == expected)
                if slot.attempt > 0 { sawLaterAttempt = true }
            }
        }
        #expect(sawLaterAttempt)
    }

    @Test("a bad band, perBand or position is refused before any closure call")
    func shapeRefusals() {
        let bands: [Int] = [-1, -1, 0, 0, 0, 2]
        let perBands: [Int] = [4, 0, 0, 4, 4, 4]
        let positions: [Int] = [0, 0, 0, -1, 4, 9]
        let names: [String] = ["band", "band", "perBand", "position", "position", "position"]
        for i in 0..<names.count {
            var calls: Int = 0
            let result = one(band: bands[i], perBand: perBands[i], position: positions[i], attempts: 3) { _, _ in
                calls += 1
                return toyAccept(UInt64(calls))
            }
            let expected: CurriculumFillError = .shape(names[i])
            #expect(oneRefusal(result) == expected)
            #expect(oneRefusal(result)?.reasonCode == "vc.curriculum.shape")
            #expect(calls == 0)
        }
    }

    @Test("zero or negative attempts exhaust at once with the global index and empty counts")
    func noAttemptsExhaust() {
        let attemptCounts: [Int] = [0, -3]
        for attempts in attemptCounts {
            var calls: Int = 0
            let result = one(band: 2, perBand: 4, position: 3, attempts: attempts) { _, _ in
                calls += 1
                return toyAccept(UInt64(calls))
            }
            let empty: [String: Int] = [:]
            let expected: CurriculumFillError = .exhausted(band: 2, level: 11, rejections: empty)
            #expect(oneRefusal(result) == expected)
            #expect(oneRefusal(result)?.reasonCode == "vc.curriculum.exhausted")
            #expect(calls == 0)
        }
    }

    @Test("a level that rejects every attempt exhausts with its own counts, as fill does")
    func everyAttemptRejected() {
        var calls: Int = 0
        let result = one(band: 1, perBand: 3, position: 2, attempts: 7) { _, _ in
            calls += 1
            return .failure(CurriculumRejection(reason: "no"))
        }
        let counts: [String: Int] = ["no": 7]
        let expected: CurriculumFillError = .exhausted(band: 1, level: 5, rejections: counts)
        #expect(oneRefusal(result) == expected)
        #expect(calls == 7)
        var fillCalls: Int = 0
        let filled = Result<CurriculumBandFill<UInt64>, CurriculumFillError> {
            () throws(CurriculumFillError) -> CurriculumBandFill<UInt64> in
            try CurriculumBandFiller.fill(band: 1, perBand: 3, authored: 2, attempts: 7, seed: 42,
                                          seen: []) { (_: inout SeededRandom, _: Set<String>)
                -> Result<CurriculumCandidate<UInt64>, CurriculumRejection> in
                fillCalls += 1
                return .failure(CurriculumRejection(reason: "no"))
            }
        }
        if case let .failure(error) = filled { #expect(error == expected) } else { Issue.record("fill succeeded") }
        #expect(fillCalls == 7)
    }

    @Test("every closure call of a position receives the given seen set unchanged")
    func seenPassedUnchanged() throws {
        let start: Set<String> = ["k-a", "f-a"]
        var observed: [Set<String>] = []
        var calls: Int = 0
        let slot: CurriculumSlotFill<UInt64> = try CurriculumBandFiller.fillOne(
            band: 0, perBand: 2, position: 1, attempts: 5, seed: 7, seen: start
        ) { (_: inout SeededRandom, seen: Set<String>) -> Result<CurriculumCandidate<UInt64>, CurriculumRejection> in
            observed.append(seen)
            calls += 1
            return calls == 3 ? toyAccept(3) : .failure(CurriculumRejection(reason: "early"))
        }
        #expect(observed.count == 3)
        for seen in observed { #expect(seen == start) }
        #expect(slot.attempt == 2)
        let counts: [String: Int] = ["early": 2]
        #expect(slot.rejections == counts)
    }
}

/// An accepted toy candidate with value `n`, key "k`n`" and fingerprint "f`n`".
fileprivate func toyAccept(_ n: UInt64) -> Result<CurriculumCandidate<UInt64>, CurriculumRejection> {
    .success(CurriculumCandidate<UInt64>(value: n, order: 0, fingerprint: "f\(n)", key: "k\(n)"))
}

/// The error enum shape of the curriculum games, conforming through its cases.
private enum OneFillTestError: CurriculumFillFailure, Equatable {
    case manifest(String)
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
}

/// Runs the mapped `fillOne` and returns its slot or its mapped refusal.
private func mappedOne(band: Int, perBand: Int, position: Int, attempts: Int,
                       candidate: OneStep) -> Result<CurriculumSlotFill<UInt64>, OneFillTestError> {
    Result<CurriculumSlotFill<UInt64>, OneFillTestError> {
        () throws(OneFillTestError) -> CurriculumSlotFill<UInt64> in
        try CurriculumBandFiller.fillOne(band: band, perBand: perBand, position: position, attempts: attempts,
                                         seed: 42, seen: [], as: OneFillTestError.self, candidate: candidate)
    }
}

/// The mapped refusal of a run; nil when it succeeded.
private func mappedOneRefusal(_ result: Result<CurriculumSlotFill<UInt64>, OneFillTestError>) -> OneFillTestError? {
    if case let .failure(error) = result { return error }
    return nil
}

@Suite("CurriculumBandFiller.fillOne mapped to a game error")
struct CurriculumBandFillerOneMappedTests {
    @Test("a success equals the unmapped fillOne")
    func successIsUnchanged() {
        let plain = one(band: 1, perBand: 4, position: 2, attempts: 60, candidate: toy)
        let mapped = mappedOne(band: 1, perBand: 4, position: 2, attempts: 60, candidate: toy)
        let plainSlot: CurriculumSlotFill<UInt64>? = try? plain.get()
        let mappedSlot: CurriculumSlotFill<UInt64>? = try? mapped.get()
        #expect(plainSlot != nil)
        #expect(mappedSlot?.candidate.value == plainSlot?.candidate.value)
        #expect(mappedSlot?.candidate.key == plainSlot?.candidate.key)
        #expect(mappedSlot?.attempt == plainSlot?.attempt)
        #expect(mappedSlot?.rejections == plainSlot?.rejections)
    }

    @Test("exhausted keeps its values; a shape refusal gains the caller's band")
    func failuresAreMapped() {
        let exhausted = mappedOne(band: 1, perBand: 5, position: 2, attempts: 0) { _, _ in toyAccept(1) }
        let empty: [String: Int] = [:]
        let expectedExhausted: OneFillTestError = .exhausted(band: 1, level: 7, rejections: empty)
        #expect(mappedOneRefusal(exhausted) == expectedExhausted)
        let position = mappedOne(band: 2, perBand: 4, position: 4, attempts: 1) { _, _ in toyAccept(1) }
        let expectedPosition: OneFillTestError = .shape(band: 2, reason: "position")
        #expect(mappedOneRefusal(position) == expectedPosition)
        let perBand = mappedOne(band: 3, perBand: 0, position: 0, attempts: 1) { _, _ in toyAccept(1) }
        let expectedPerBand: OneFillTestError = .shape(band: 3, reason: "perBand")
        #expect(mappedOneRefusal(perBand) == expectedPerBand)
        let band = mappedOne(band: -1, perBand: 4, position: 0, attempts: 1) { _, _ in toyAccept(1) }
        let expectedBand: OneFillTestError = .shape(band: -1, reason: "band")
        #expect(mappedOneRefusal(band) == expectedBand)
    }
}
