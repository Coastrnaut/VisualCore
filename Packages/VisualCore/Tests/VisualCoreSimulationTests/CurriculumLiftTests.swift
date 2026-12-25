// CurriculumLiftTests — feature R03-G10-03 T-R03G1003-004 (US5; research D1; contracts/curriculum-lifts.md §Tests).
// The six steps lifted from Polar Waveglass's compiler and curriculum: the repair loop settles in 0, 1 and 3 rounds,
// refuses "ambiguous" at the round limit, without a competitor and without a repair, passes a probe failure through
// and treats a negative round limit as 0; the domain vector; the witness acceptance with its replay called once and
// only last, and the non-solved kinds and a missing witness decided without the summary; the least fingerprint,
// independent of image order; the band join summing rejections and refusing a repeated key at the later entry; the
// stored catalog decode in the order resource, schema, build, digest. Test data uses explicit types and plain loops
// (CI type-check rule).
import Foundation
import Testing
import VisualCoreSimulation

/// The error enum shape of the curriculum games, conforming to both lifted failure protocols through its cases.
private enum LiftTestError: CurriculumFillFailure, CurriculumStoreFailure, Equatable {
    case manifest(String)
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    case resource
    case schema(Int)
    case digest
    case build(String)
}

// MARK: Repair helpers

/// The probe closure shape the repair tests pass.
private typealias RepairProbe = (Int) -> Result<CurriculumProbe, CurriculumRejection>

/// A probe over `Int` recipes: settled from `settleAt` on, else ambiguous with goal [0] and the given solutions.
private func ambiguousBelow(_ settleAt: Int, solutions: [[Int]]) -> RepairProbe {
    { (recipe: Int) -> Result<CurriculumProbe, CurriculumRejection> in
        if recipe >= settleAt { return .success(.settled) }
        let goal: [Int] = [0]
        return .success(.ambiguous(goal: goal, solutions: solutions))
    }
}

/// The certificate solutions the repair tests use: the goal first, then one competitor [1].
private func goalThenRival() -> [[Int]] {
    var solutions: [[Int]] = []
    solutions.append([0])
    solutions.append([1])
    return solutions
}

/// The rejection reason of a repair result; nil on success.
private func reason(_ result: Result<Int, CurriculumRejection>) -> String? {
    if case .failure(let rejection) = result { return rejection.reason }
    return nil
}

// MARK: Acceptance helpers

/// One acceptance case: the summary, the replay's answer and the expected rejection (nil: accepted).
private struct AcceptCase {
    let summary: CurriculumSolveSummary
    let replayAnswer: Bool
    let expected: String?
    let replayCalls: Int
}

/// A solved summary with the given fields; every field defaults to the value that passes.
private func solvedSummary(certified: Bool? = true, unique: Bool = true, targetMatches: Bool? = true,
                           moveCount: Int = 5, hasContrast: Bool = true) -> CurriculumSolveSummary {
    CurriculumSolveSummary(kind: .solved, certified: certified, unique: unique, targetMatches: targetMatches,
                           moveCount: moveCount, hasContrast: hasContrast)
}

/// The acceptance cases in verdict order (moves 3 … 12, slack 2, largest budget 10), then the accepted one.
private func acceptCases() -> [AcceptCase] {
    var cases: [AcceptCase] = []
    cases.append(AcceptCase(summary: solvedSummary(certified: false), replayAnswer: true, expected: "uncertified",
                            replayCalls: 0))
    cases.append(AcceptCase(summary: solvedSummary(unique: false), replayAnswer: true, expected: "ambiguous",
                            replayCalls: 0))
    cases.append(AcceptCase(summary: solvedSummary(targetMatches: false), replayAnswer: true,
                            expected: "targetFails", replayCalls: 0))
    cases.append(AcceptCase(summary: solvedSummary(moveCount: 2), replayAnswer: true, expected: "outOfBand",
                            replayCalls: 0))
    cases.append(AcceptCase(summary: solvedSummary(moveCount: 9), replayAnswer: true, expected: "overBudget",
                            replayCalls: 0))
    cases.append(AcceptCase(summary: solvedSummary(hasContrast: false), replayAnswer: true, expected: "noContrast",
                            replayCalls: 0))
    cases.append(AcceptCase(summary: solvedSummary(), replayAnswer: false, expected: "unverified", replayCalls: 1))
    cases.append(AcceptCase(summary: solvedSummary(), replayAnswer: true, expected: nil, replayCalls: 1))
    cases.append(AcceptCase(summary: solvedSummary(certified: nil, targetMatches: nil), replayAnswer: true,
                            expected: nil, replayCalls: 1))
    return cases
}

// MARK: Fingerprint helpers

/// A small encodable image.
private struct LiftImage: Encodable {
    let spoke: Int
    let name: String
}

/// Three distinct images.
private func threeImages() -> [LiftImage] {
    var images: [LiftImage] = []
    for spoke in 0..<3 { images.append(LiftImage(spoke: spoke, name: "image\(spoke)")) }
    return images
}

// MARK: Join helpers

/// One joined entry: its band, global level and key.
private struct JoinEntry: Equatable {
    let band: Int
    let level: Int
    let key: String
}

/// The joined entries and summed rejections of a successful join.
private struct Joined {
    let entries: [JoinEntry]
    let rejections: [String: Int]
}

/// The band closure shape the join tests pass.
private typealias JoinBand = (Int) throws(LiftTestError) -> (entries: [JoinEntry], rejections: [String: Int])

/// Two entries per band, levels 2b and 2b + 1 with keys "k<level>", and rejections a: b + 1, b: 1.
private func twoPerBand(_ band: Int) -> (entries: [JoinEntry], rejections: [String: Int]) {
    var entries: [JoinEntry] = []
    for offset in 0..<2 {
        let level: Int = 2 * band + offset
        entries.append(JoinEntry(band: band, level: level, key: "k\(level)"))
    }
    var rejections: [String: Int] = [:]
    rejections["a"] = band + 1
    rejections["b"] = 1
    return (entries: entries, rejections: rejections)
}

/// Runs the join and returns its result or its refusal.
private func join(bandCount: Int, band: JoinBand) -> Result<Joined, LiftTestError> {
    do throws(LiftTestError) {
        let part: (entries: [JoinEntry], rejections: [String: Int]) = try CurriculumBandAssembly.joinBands(
            bandCount: bandCount, as: LiftTestError.self, band: band,
            key: { (entry: JoinEntry) -> String in entry.key },
            position: { (entry: JoinEntry) -> (band: Int, level: Int) in (band: entry.band, level: entry.level) })
        return .success(Joined(entries: part.entries, rejections: part.rejections))
    } catch {
        return .failure(error)
    }
}

// MARK: Store helpers

/// A small stored entry for the decode tests.
private struct StoreEntry: Codable, Sendable, Equatable {
    let level: Int
    let name: String
}

/// The catalog the decode tests build: the entry names in order.
private struct StoreCatalog: Equatable {
    let names: [String]

    /// The test digest: the names joined by commas.
    var digest: String { names.joined(separator: ",") }
}

/// The stored bytes of a document with entries "a" and "b" and the given schema and digest.
private func storedBytes(schema: Int, digest: String) -> Data {
    var entries: [StoreEntry] = []
    entries.append(StoreEntry(level: 0, name: "a"))
    entries.append(StoreEntry(level: 1, name: "b"))
    let empty: [String: Int] = [:]
    let document: CurriculumDocument<StoreEntry> = CurriculumDocument<StoreEntry>(
        schema: schema, id: "lift", seed: 7, entries: entries, rejections: empty, digest: digest)
    return document.encoded(using: CanonicalJSON.encoder)
}

/// The build closure shape the decode tests pass.
private typealias StoreBuild = (CurriculumDocument<StoreEntry>) throws(LiftTestError) -> StoreCatalog

/// The refusal of a join; nil on success.
private func joinRefusal(_ result: Result<Joined, LiftTestError>) -> LiftTestError? {
    if case .failure(let error) = result { return error }
    return nil
}

/// Runs the decode with schema 1 and returns its catalog or its refusal; counts the digest calls.
private func decodeStored(_ data: Data, build: StoreBuild, digestCalls: inout Int) -> Result<StoreCatalog,
                                                                                             LiftTestError> {
    var calls: Int = 0
    defer { digestCalls = calls }
    do throws(LiftTestError) {
        let catalog: StoreCatalog = try CurriculumDocument<StoreEntry>.decodeCatalog(
            data, schema: 1, as: LiftTestError.self, build: build,
            digest: { (catalog: StoreCatalog) -> String in
                calls += 1
                return catalog.digest
            })
        return .success(catalog)
    } catch {
        return .failure(error)
    }
}

/// The refusal of a decode; nil on success.
private func refusal(_ result: Result<StoreCatalog, LiftTestError>) -> LiftTestError? {
    if case .failure(let error) = result { return error }
    return nil
}

@Suite("CurriculumLifts")
struct CurriculumLiftTests {
    // MARK: CurriculumRepair

    @Test("repaired settles in 0, 1 and 3 rounds, passing the first other solution as the competitor")
    func repairRounds() {
        let starts: [Int] = [5, 4, 2]
        let expectedRepairs: [Int] = [0, 1, 3]
        for index in 0..<starts.count {
            var repairs: Int = 0
            var probes: Int = 0
            let probe: RepairProbe = ambiguousBelow(5, solutions: goalThenRival())
            let result: Result<Int, CurriculumRejection> = CurriculumRepair.repaired(
                starts[index], maxRounds: 3,
                probe: { (recipe: Int) -> Result<CurriculumProbe, CurriculumRejection> in
                    probes += 1
                    return probe(recipe)
                },
                repair: { (recipe: Int, competitor: [Int]) -> Int? in
                    let rival: [Int] = [1]
                    #expect(competitor == rival)
                    repairs += 1
                    return recipe + 1
                })
            #expect(result == .success(5))
            #expect(repairs == expectedRepairs[index])
            #expect(probes == expectedRepairs[index] + 1)
        }
    }

    @Test("repaired refuses ambiguous once the rounds are spent, without another repair")
    func repairRoundLimit() {
        var repairs: Int = 0
        var probes: Int = 0
        let probe: RepairProbe = ambiguousBelow(5, solutions: goalThenRival())
        let result: Result<Int, CurriculumRejection> = CurriculumRepair.repaired(
            1, maxRounds: 3,
            probe: { (recipe: Int) -> Result<CurriculumProbe, CurriculumRejection> in
                probes += 1
                return probe(recipe)
            },
            repair: { (recipe: Int, _: [Int]) -> Int? in
                repairs += 1
                return recipe + 1
            })
        #expect(reason(result) == "ambiguous")
        #expect(repairs == 3)
        #expect(probes == 4)
    }

    @Test("repaired refuses ambiguous when every solution is the goal, without calling repair")
    func repairNoCompetitor() {
        var solutions: [[Int]] = []
        for _ in 0..<2 { solutions.append([0]) }
        var repairs: Int = 0
        let result: Result<Int, CurriculumRejection> = CurriculumRepair.repaired(
            1, maxRounds: 3, probe: ambiguousBelow(5, solutions: solutions),
            repair: { (recipe: Int, _: [Int]) -> Int? in
                repairs += 1
                return recipe + 1
            })
        #expect(reason(result) == "ambiguous")
        #expect(repairs == 0)
    }

    @Test("repaired refuses ambiguous when the repair finds no separator")
    func repairNil() {
        var repairs: Int = 0
        let result: Result<Int, CurriculumRejection> = CurriculumRepair.repaired(
            1, maxRounds: 3, probe: ambiguousBelow(5, solutions: goalThenRival()),
            repair: { (_: Int, _: [Int]) -> Int? in
                repairs += 1
                return nil
            })
        #expect(reason(result) == "ambiguous")
        #expect(repairs == 1)
    }

    @Test("repaired passes a probe failure through unchanged, also after a repair")
    func repairProbeFailure() {
        var repairs: Int = 0
        let result: Result<Int, CurriculumRejection> = CurriculumRepair.repaired(
            1, maxRounds: 3,
            probe: { (recipe: Int) -> Result<CurriculumProbe, CurriculumRejection> in
                if recipe >= 2 { return .failure(CurriculumRejection(reason: "invalidLevel")) }
                let goal: [Int] = [0]
                return .success(.ambiguous(goal: goal, solutions: goalThenRival()))
            },
            repair: { (recipe: Int, _: [Int]) -> Int? in
                repairs += 1
                return recipe + 1
            })
        #expect(reason(result) == "invalidLevel")
        #expect(repairs == 1)
    }

    @Test("repaired treats a negative round limit as 0")
    func repairNegativeLimit() {
        var repairs: Int = 0
        let ambiguous: Result<Int, CurriculumRejection> = CurriculumRepair.repaired(
            4, maxRounds: -1, probe: ambiguousBelow(5, solutions: goalThenRival()),
            repair: { (recipe: Int, _: [Int]) -> Int? in
                repairs += 1
                return recipe + 1
            })
        #expect(reason(ambiguous) == "ambiguous")
        #expect(repairs == 0)
        let settled: Result<Int, CurriculumRejection> = CurriculumRepair.repaired(
            5, maxRounds: -1, probe: ambiguousBelow(5, solutions: goalThenRival()),
            repair: { (recipe: Int, _: [Int]) -> Int? in recipe + 1 })
        #expect(settled == .success(5))
    }

    // MARK: CurriculumDraw.indices

    @Test("indices gives each value's position in its domain, nil for a missing value or mismatched counts")
    func domainIndices() {
        var domains: [[Int]] = []
        domains.append([3, 4, 5])
        domains.append([-2, 0, 2, 4])
        domains.append([7])
        let values: [Int] = [5, 0, 7]
        let expected: [Int] = [2, 1, 0]
        #expect(CurriculumDraw.indices(values: values, domains: domains) == expected)
        let missing: [Int] = [5, 1, 7]
        #expect(CurriculumDraw.indices(values: missing, domains: domains) == nil)
        let short: [Int] = [5, 0]
        #expect(CurriculumDraw.indices(values: short, domains: domains) == nil)
        let empty: [Int] = []
        let noDomains: [[Int]] = []
        #expect(CurriculumDraw.indices(values: empty, domains: noDomains) == empty)
    }

    // MARK: CurriculumAcceptance.accept

    @Test("accept gives each verdict reason in order and replays once, only after every other check")
    func acceptVerdicts() {
        let cases: [AcceptCase] = acceptCases()
        for index in 0..<cases.count {
            let item: AcceptCase = cases[index]
            var replayCalls: Int = 0
            var summaryCalls: Int = 0
            let result: Result<Int, CurriculumRejection> = CurriculumAcceptance.accept(
                index, kind: .solved,
                summary: { (witness: Int) -> CurriculumSolveSummary in
                    #expect(witness == index)
                    summaryCalls += 1
                    return item.summary
                },
                moves: 3...12, slack: 2, largestBudget: 10,
                replays: { (witness: Int) -> Bool in
                    #expect(witness == index)
                    replayCalls += 1
                    return item.replayAnswer
                })
            if let expected = item.expected {
                #expect(result == .failure(CurriculumRejection(reason: expected)))
            } else {
                #expect(result == .success(index))
            }
            #expect(summaryCalls == 1)
            #expect(replayCalls == item.replayCalls)
        }
    }

    @Test("accept decides the non-solved kinds by their raw value without the summary or the replay")
    func acceptOtherKinds() {
        for kind in CurriculumSolveKind.allCases where kind != .solved {
            var calls: Int = 0
            let result: Result<Int, CurriculumRejection> = CurriculumAcceptance.accept(
                7, kind: kind,
                summary: { (_: Int) -> CurriculumSolveSummary in
                    calls += 1
                    return solvedSummary()
                },
                moves: 3...12, slack: 2, largestBudget: 10,
                replays: { (_: Int) -> Bool in
                    calls += 1
                    return true
                })
            #expect(result == .failure(CurriculumRejection(reason: kind.rawValue)))
            #expect(calls == 0)
        }
    }

    @Test("accept refuses a solved answer without a witness as unverified, calling nothing")
    func acceptMissingWitness() {
        var calls: Int = 0
        let missing: Int? = nil
        let result: Result<Int, CurriculumRejection> = CurriculumAcceptance.accept(
            missing, kind: .solved,
            summary: { (_: Int) -> CurriculumSolveSummary in
                calls += 1
                return solvedSummary()
            },
            moves: 3...12, slack: 2, largestBudget: 10,
            replays: { (_: Int) -> Bool in
                calls += 1
                return true
            })
        #expect(result == .failure(CurriculumRejection(reason: "unverified")))
        #expect(calls == 0)
    }

    // MARK: CanonicalJSON.leastFingerprint

    @Test("leastFingerprint is nil for no image, the fingerprint of one, and the order-free minimum of three")
    func leastFingerprints() {
        let none: [LiftImage] = []
        #expect(CanonicalJSON.leastFingerprint(none) == nil)
        let images: [LiftImage] = threeImages()
        let single: [LiftImage] = [images[1]]
        #expect(CanonicalJSON.leastFingerprint(single) == CanonicalJSON.fingerprint(images[1]))
        var smallest: String = CanonicalJSON.fingerprint(images[0])
        for image in images {
            let text: String = CanonicalJSON.fingerprint(image)
            if text < smallest { smallest = text }
        }
        #expect(CanonicalJSON.leastFingerprint(images) == smallest)
        var rotated: [LiftImage] = []
        for offset in 0..<images.count { rotated.append(images[(offset + 2) % images.count]) }
        #expect(CanonicalJSON.leastFingerprint(rotated) == smallest)
        let reversed: [LiftImage] = Array(images.reversed())
        #expect(CanonicalJSON.leastFingerprint(reversed) == smallest)
    }

    // MARK: CurriculumBandAssembly.joinBands

    @Test("joinBands concatenates the bands in order and sums their rejections")
    func joinSums() {
        var calledBands: [Int] = []
        let result: Result<Joined, LiftTestError> = join(bandCount: 3) {
            (band: Int) throws(LiftTestError) -> (entries: [JoinEntry], rejections: [String: Int]) in
            calledBands.append(band)
            return twoPerBand(band)
        }
        let expectedBands: [Int] = [0, 1, 2]
        #expect(calledBands == expectedBands)
        guard case .success(let joined) = result else {
            Issue.record("unexpected refusal")
            return
        }
        var levels: [Int] = []
        for entry in joined.entries { levels.append(entry.level) }
        let expectedLevels: [Int] = [0, 1, 2, 3, 4, 5]
        #expect(levels == expectedLevels)
        var expectedRejections: [String: Int] = [:]
        expectedRejections["a"] = 6
        expectedRejections["b"] = 3
        #expect(joined.rejections == expectedRejections)
    }

    @Test("joinBands refuses a repeated key at the later entry with one duplicate")
    func joinDuplicate() {
        let result: Result<Joined, LiftTestError> = join(bandCount: 3) {
            (band: Int) throws(LiftTestError) -> (entries: [JoinEntry], rejections: [String: Int]) in
            var part: (entries: [JoinEntry], rejections: [String: Int]) = twoPerBand(band)
            if band == 2 { part.entries[1] = JoinEntry(band: 2, level: 5, key: "k1") }
            return part
        }
        let duplicate: [String: Int] = ["duplicate": 1]
        #expect(joinRefusal(result) == .exhausted(band: 2, level: 5, rejections: duplicate))
    }

    @Test("joinBands passes a band's error through and stops; a negative band count joins nothing")
    func joinErrorAndEmpty() {
        var calledBands: [Int] = []
        let failed: Result<Joined, LiftTestError> = join(bandCount: 3) {
            (band: Int) throws(LiftTestError) -> (entries: [JoinEntry], rejections: [String: Int]) in
            calledBands.append(band)
            if band == 1 { throw LiftTestError.shape(band: 1, reason: "band") }
            return twoPerBand(band)
        }
        #expect(joinRefusal(failed) == .shape(band: 1, reason: "band"))
        let expectedBands: [Int] = [0, 1]
        #expect(calledBands == expectedBands)
        var calls: Int = 0
        let empty: Result<Joined, LiftTestError> = join(bandCount: -1) {
            (band: Int) throws(LiftTestError) -> (entries: [JoinEntry], rejections: [String: Int]) in
            calls += 1
            return twoPerBand(band)
        }
        guard case .success(let joined) = empty else {
            Issue.record("unexpected refusal")
            return
        }
        #expect(joined.entries.isEmpty)
        #expect(joined.rejections.isEmpty)
        #expect(calls == 0)
    }

    // MARK: CurriculumDocument.decodeCatalog

    @Test("decodeCatalog refuses unreadable bytes and another schema before building")
    func decodeDocumentRefusals() {
        var builds: Int = 0
        var digestCalls: Int = 0
        let build: StoreBuild = { (_: CurriculumDocument<StoreEntry>) throws(LiftTestError) -> StoreCatalog in
            builds += 1
            let names: [String] = []
            return StoreCatalog(names: names)
        }
        let unreadable: Result<StoreCatalog, LiftTestError> = decodeStored(
            Data("not json".utf8), build: build, digestCalls: &digestCalls)
        #expect(refusal(unreadable) == .resource)
        let otherSchema: Result<StoreCatalog, LiftTestError> = decodeStored(
            storedBytes(schema: 2, digest: "a,b"), build: build, digestCalls: &digestCalls)
        #expect(refusal(otherSchema) == .schema(2))
        #expect(builds == 0)
        #expect(digestCalls == 0)
    }

    @Test("decodeCatalog passes a build error through before the digest check")
    func decodeBuildError() {
        var digestCalls: Int = 0
        let result: Result<StoreCatalog, LiftTestError> = decodeStored(
            storedBytes(schema: 1, digest: "wrong"),
            build: { (_: CurriculumDocument<StoreEntry>) throws(LiftTestError) -> StoreCatalog in
                throw LiftTestError.build("entry")
            },
            digestCalls: &digestCalls)
        #expect(refusal(result) == .build("entry"))
        #expect(digestCalls == 0)
    }

    @Test("decodeCatalog refuses a digest mismatch last and returns the built catalog otherwise")
    func decodeDigestAndSuccess() {
        let build: StoreBuild = { (document: CurriculumDocument<StoreEntry>) throws(LiftTestError) -> StoreCatalog in
            var names: [String] = []
            for entry in document.entries { names.append(entry.name) }
            return StoreCatalog(names: names)
        }
        var digestCalls: Int = 0
        let mismatch: Result<StoreCatalog, LiftTestError> = decodeStored(
            storedBytes(schema: 1, digest: "a,c"), build: build, digestCalls: &digestCalls)
        #expect(refusal(mismatch) == .digest)
        #expect(digestCalls == 1)
        let accepted: Result<StoreCatalog, LiftTestError> = decodeStored(
            storedBytes(schema: 1, digest: "a,b"), build: build, digestCalls: &digestCalls)
        let names: [String] = ["a", "b"]
        #expect(accepted == .success(StoreCatalog(names: names)))
        #expect(digestCalls == 1)
    }
}

