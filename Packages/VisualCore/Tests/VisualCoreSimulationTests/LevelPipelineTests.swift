// LevelPipelineTests — R03-F07 T-R03F07-003 (FR-R03F07-001…004; SC-R03F07-001, 002; research D2, D3). A 5-band ×
// 4-level manifest of a small dial puzzle generates 20 certified levels with rising band lengths, twice identically,
// with a pinned digest; the maker sees the previous level; exhausted levels are reported with their rejections; the
// 20 witnesses encode canonically, decode and re-certify, and corrupted witnesses are refused with their case; invalid
// manifests and bands are refused with their reason codes.
import Foundation
import Testing
@testable import VisualCoreSimulation

/// Three dials in Z₁₂ (1,728 states). Move i turns dial i by +1 and its right neighbour (i + 1 mod 3) by +4; solved
/// when every dial shows 0. The move matrix has determinant 65 ≡ 5 (mod 12), a unit, so the move counts of any
/// solution are fixed mod 12: a solution of L ≤ 11 moves is always a shortest one, and the only solved state is 0.
struct PipelineDialRules: PuzzleRules {
    let rulesID: String

    init(rulesID: String = "pipeline-dials") {
        self.rulesID = rulesID
    }

    func moves(in state: [Int]) -> [Int] { state.count == 3 ? [0, 1, 2] : [] }

    func apply(_ move: Int, to state: [Int]) -> [Int]? {
        guard state.count == 3, move >= 0, move < 3 else { return nil }
        var next: [Int] = state
        next[move] = (next[move] + 1) % 12
        let right: Int = (move + 1) % 3
        next[right] = (next[right] + 4) % 12
        return next
    }

    func isSolved(_ state: [Int]) -> Bool { state == [0, 0, 0] }
}

/// The start that `solution` solves: the solved state with every move's turn taken back (moves commute).
private func dialStart(_ solution: [Int]) -> [Int] {
    var state: [Int] = [0, 0, 0]
    for move in solution {
        state[move] = (state[move] + 11) % 12
        let right: Int = (move + 1) % 3
        state[right] = (state[right] + 8) % 12
    }
    return state
}

/// A candidate of `length` random moves.
private func dialCandidate(_ rng: inout SeededRandom, length: Int) -> LevelCandidate<PipelineDialRules> {
    var solution: [Int] = []
    for _ in 0..<length { solution.append(rng.int(0...2)) }
    return LevelCandidate(start: dialStart(solution), solution: solution)
}

/// The reference maker: band b targets 2 + b moves but draws 1 + b or 2 + b, so some candidates are too short.
private func referenceMaker(_ rng: inout SeededRandom, _ band: Int, _ index: Int,
                            _ previous: PuzzleLevel<PipelineDialRules>?) -> LevelCandidate<PipelineDialRules>? {
    let length: Int = rng.int((1 + band)...(2 + band))
    return dialCandidate(&rng, length: length)
}

@Suite("LevelPipeline")
struct LevelPipelineTests {
    /// The reference catalog digest.
    // Recorded 2026-12-02 from the first host run after two runs agreed; equal on iOS 27.2 and 26.5 (sim-27, sim-26).
    static let pinnedDigest: String = "9ca1e94abe48e9e7a8b1194d7785bd65eaa895da119a7e8ca996c74f7be08154"

    private let rules: PipelineDialRules = PipelineDialRules()

    /// A band whose levels need exactly `length` moves.
    private func band(_ name: String, count: Int, attempts: Int = 100, length: Int) throws -> LevelBand {
        let budget: FairnessBudget = try FairnessBudget(minLength: length, maxLength: length, maxBranching: 3,
                                                        nodeBudget: 2_000)
        return try LevelBand(name: name, count: count, attempts: attempts, budget: budget, uniqueness: .goal)
    }

    /// The reference manifest: 5 bands × 4 levels, band b needing 2 + b moves.
    private func referenceManifest() throws -> LevelManifest {
        var bands: [LevelBand] = []
        for b in 0..<5 { bands.append(try band("band-\(b)", count: 4, length: 2 + b)) }
        return try LevelManifest(id: "pipeline-dials", seed: 2_026, bands: bands)
    }

    private func generateReference() throws -> LevelGeneration<PipelineDialRules> {
        try LevelPipeline.generate(try referenceManifest(), rules: rules, make: referenceMaker)
    }

    private func witnesses(_ generation: LevelGeneration<PipelineDialRules>) -> [LevelWitness<PipelineDialRules>] {
        var result: [LevelWitness<PipelineDialRules>] = []
        for generated in generation.levels {
            let outcomes: [AlterationOutcome] = [
                AlterationOutcome(name: "dropLast", result: .broken),
                AlterationOutcome(name: "replaceFirst", result: .broken),
                AlterationOutcome(name: "turnDial", result: .notApplicable),
            ]
            result.append(LevelWitness(generated: generated, counterexamples: outcomes,
                                       varietyHash: "variety-\(generated.index)"))
        }
        return result
    }

    /// The error a manifest or band request throws, or nil.
    private func caught(_ body: () throws(LevelPipelineError) -> Void) -> LevelPipelineError? {
        do {
            try body()
            return nil
        } catch {
            return error
        }
    }

    /// The error decoding `data` throws, or nil.
    private func witnessError(_ data: Data, rules: PipelineDialRules) -> LevelWitnessError? {
        do {
            _ = try LevelWitness<PipelineDialRules>.decode(data, rules: rules)
            return nil
        } catch {
            return error
        }
    }

    /// `text` with the first (or last) occurrence of `target` replaced.
    private func replacing(_ target: String, with replacement: String, in text: String, last: Bool = false) -> String {
        let options: String.CompareOptions = last ? [.backwards] : []
        guard let found = text.range(of: target, options: options) else {
            Issue.record("\(target) not found in the witness")
            return text
        }
        return text.replacingCharacters(in: found, with: replacement)
    }

    /// The JSON text of a move list as JSONEncoder writes it.
    private func movesText(_ moves: [Int]) throws -> String {
        String(decoding: try JSONEncoder().encode(moves), as: UTF8.self)
    }

    /// The keys of the outermost JSON object of `text`, in written order.
    private func topLevelKeys(_ text: String) -> [String] {
        let bytes: [UInt8] = Array(text.utf8)
        var keys: [String] = []
        var depth: Int = 0
        var inString: Bool = false
        var escaped: Bool = false
        var current: [UInt8] = []
        var expectKey: Bool = false
        for byte in bytes {
            if inString {
                if escaped {
                    escaped = false
                } else if byte == 0x5C {
                    escaped = true
                } else if byte == 0x22 {
                    inString = false
                    if expectKey && depth == 1 { keys.append(String(decoding: current, as: UTF8.self)) }
                    expectKey = false
                    continue
                }
                current.append(byte)
                continue
            }
            switch byte {
            case 0x22:
                inString = true
                current = []
            case 0x7B, 0x5B:
                depth += 1
                expectKey = byte == 0x7B
            case 0x7D, 0x5D:
                depth -= 1
            case 0x2C:
                expectKey = depth == 1
            default:
                break
            }
        }
        return keys
    }

    // MARK: Generation

    @Test("a 5-band × 4-level manifest generates 20 certified levels with rising band lengths")
    func referenceGeneration() throws {
        let manifest: LevelManifest = try referenceManifest()
        let generation: LevelGeneration<PipelineDialRules> = try generateReference()
        #expect(manifest.levelCount == 20)
        #expect(generation.levels.count == 20)
        #expect(generation.catalog.entries.count == 20)
        #expect(generation.catalog.id == "pipeline-dials")
        var rejected: Int = 0
        var bandSums: [Int] = [0, 0, 0, 0, 0]
        var keys: Set<String> = []
        for (i, generated) in generation.levels.enumerated() {
            #expect(generated.index == i)
            #expect(generated.band == i / 4)
            #expect(manifest.bandIndex(ofLevel: i) == i / 4)
            #expect(generated.level.seed == manifest.levelSeed(i))
            #expect(generated.certificate.isValid)
            #expect(PuzzleValidator.certify(generated.level, rules: rules) == generated.certificate)
            #expect(generated.certificate.shortest == 2 + generated.band)
            #expect(generated.attempts >= 1 && generated.attempts <= 100)
            #expect(generation.catalog.entries[i].level == generated.level)
            #expect(keys.insert(generated.level.contentKey).inserted)
            bandSums[generated.band] += generated.certificate.shortest ?? 0
            rejected += generated.attempts - 1
        }
        for b in 1..<5 { #expect(bandSums[b] > bandSums[b - 1]) }
        var total: Int = 0
        for (reason, count) in generation.rejections {
            #expect(reason == "tooShort" || reason == "duplicate")
            total += count
        }
        #expect(total == rejected)
    }

    @Test("two runs give equal generations and digests, and the digest is pinned")
    func deterministicWithPinnedDigest() throws {
        let first: LevelGeneration<PipelineDialRules> = try generateReference()
        let second: LevelGeneration<PipelineDialRules> = try generateReference()
        #expect(first == second)
        #expect(first.catalog.digest == second.catalog.digest)
        var identities: [String] = []
        for generated in first.levels { identities.append(generated.level.identity) }
        #expect(first.catalog.digest == PuzzleCatalog<PipelineDialRules>.digest(id: "pipeline-dials",
                                                                                identities: identities))
        let digest: String = first.catalog.digest
        if Self.pinnedDigest == "RECORD" {
            print("LevelPipelineTests reference digest: \(digest)")
            Issue.record("pinned digest not recorded yet; the reference digest is \(digest)")
        } else {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test("the maker receives the previously accepted level, nil only for level 0")
    func makerSeesPrevious() throws {
        var calls: [(index: Int, previous: String?)] = []
        let generation: LevelGeneration<PipelineDialRules> = try LevelPipeline.generate(
            try referenceManifest(), rules: rules,
            make: { (rng: inout SeededRandom, band: Int, index: Int,
                     previous: PuzzleLevel<PipelineDialRules>?) -> LevelCandidate<PipelineDialRules>? in
                calls.append((index: index, previous: previous?.identity))
                return referenceMaker(&rng, band, index, previous)
            })
        var expectedCalls: Int = 0
        for generated in generation.levels { expectedCalls += generated.attempts }
        #expect(calls.count == expectedCalls)
        var withPrevious: Int = 0
        for call in calls {
            if call.index == 0 {
                #expect(call.previous == nil)
            } else {
                #expect(call.previous == generation.levels[call.index - 1].level.identity)
                withPrevious += 1
            }
        }
        #expect(withPrevious == expectedCalls - generation.levels[0].attempts)
    }

    @Test("a maker that returns nil for level 3 exhausts it with every attempt counted as noCandidate")
    func exhaustedLevel() throws {
        let manifest: LevelManifest = try LevelManifest(id: "exhausted", seed: 7,
                                                        bands: [try band("only", count: 5, attempts: 7, length: 3)])
        let error: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelPipeline.generate(
                manifest, rules: rules,
                make: { (rng: inout SeededRandom, _: Int, index: Int,
                         _: PuzzleLevel<PipelineDialRules>?) -> LevelCandidate<PipelineDialRules>? in
                    index == 3 ? nil : dialCandidate(&rng, length: 3)
                })
        }
        #expect(error == .exhausted(index: 3, attempts: 7, rejections: ["noCandidate": 7]))
        #expect(error?.reasonCode == "r3-f07.exhausted")
    }

    @Test("a maker that repeats one candidate counts every later attempt as duplicate")
    func duplicateCounted() throws {
        let manifest: LevelManifest = try LevelManifest(id: "duplicate", seed: 7,
                                                        bands: [try band("only", count: 2, attempts: 7, length: 2)])
        let fixed: LevelCandidate<PipelineDialRules> = LevelCandidate(start: dialStart([0, 1]), solution: [0, 1])
        let error: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelPipeline.generate(
                manifest, rules: rules,
                make: { (_: inout SeededRandom, _: Int, _: Int,
                         _: PuzzleLevel<PipelineDialRules>?) -> LevelCandidate<PipelineDialRules>? in fixed })
        }
        #expect(error == .exhausted(index: 1, attempts: 7, rejections: ["duplicate": 7]))
    }

    @Test("a candidate PuzzleLevel refuses counts as invalidLevel")
    func invalidLevelCounted() throws {
        let manifest: LevelManifest = try LevelManifest(id: "invalid", seed: 7,
                                                        bands: [try band("only", count: 1, attempts: 3, length: 2)])
        let tooLong: [Int] = Array(repeating: 0, count: FairnessBudget.maxLength + 1)
        let error: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelPipeline.generate(
                manifest, rules: rules,
                make: { (_: inout SeededRandom, _: Int, _: Int,
                         _: PuzzleLevel<PipelineDialRules>?) -> LevelCandidate<PipelineDialRules>? in
                    LevelCandidate(start: [0, 0, 0], solution: tooLong)
                })
        }
        #expect(error == .exhausted(index: 0, attempts: 3, rejections: ["invalidLevel": 3]))
    }

    @Test("a manifest id that is not a slug is refused by the catalog")
    func catalogRefusal() throws {
        let manifest: LevelManifest = try LevelManifest(id: "Not A Slug", seed: 7,
                                                        bands: [try band("only", count: 1, length: 2)])
        let error: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelPipeline.generate(manifest, rules: rules, make: referenceMaker)
        }
        #expect(error == .catalog(.plan("id")))
        #expect(error?.reasonCode == "r3-f07.catalog")
    }

    // MARK: Witnesses

    @Test("20 witnesses encode canonically, decode to themselves and re-certify")
    func witnessRoundTrip() throws {
        let generation: LevelGeneration<PipelineDialRules> = try generateReference()
        let all: [LevelWitness<PipelineDialRules>] = witnesses(generation)
        #expect(all.count == 20)
        let expectedKeys: [String] = [
            "band", "counterexamples", "explored", "identity", "index", "level", "rulesID", "schema", "seed",
            "shortest", "solution", "varietyHash",
        ]
        for witness in all {
            let data: Data = witness.encoded()
            let bytes: [UInt8] = Array(data)
            #expect(bytes.last == 0x0A)
            #expect(bytes.count >= 2 && bytes[bytes.count - 2] != 0x0A)
            #expect(!bytes.contains(0x0D))
            var newlines: Int = 0
            for byte in bytes where byte == 0x0A { newlines += 1 }
            #expect(newlines == 1)
            let text: String = String(decoding: data, as: UTF8.self)
            #expect(topLevelKeys(text) == expectedKeys)
            let levelText: String = String(decoding: witness.level.encoded(), as: UTF8.self)
            #expect(text.contains("\"level\":" + levelText + ","))

            let decoded: LevelWitness<PipelineDialRules> = try LevelWitness<PipelineDialRules>.decode(
                data, rules: rules)
            #expect(decoded == witness)
            #expect(decoded.encoded() == data)
            #expect(decoded.identity == decoded.level.identity)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(decoded.level, rules: rules)
            #expect(certificate.isValid)
            #expect(certificate.shortest == decoded.shortest)
            #expect(certificate.explored == decoded.explored)
        }
    }

    @Test("corrupted witnesses are refused with their case")
    func corruptedWitnessesRefused() throws {
        let generation: LevelGeneration<PipelineDialRules> = try generateReference()
        let witness: LevelWitness<PipelineDialRules> = witnesses(generation)[7]
        let text: String = String(decoding: witness.encoded(), as: UTF8.self)
        let moves: String = try movesText(witness.solution)
        var changed: [Int] = witness.solution
        changed[0] = (changed[0] + 1) % 3
        let changedMoves: String = try movesText(changed)

        // The top-level solution is written after the nested level, so its occurrence is the last one.
        let topMove: String = replacing("\"solution\":" + moves, with: "\"solution\":" + changedMoves, in: text,
                                        last: true)
        #expect(witnessError(Data(topMove.utf8), rules: rules) == .identity)

        // The nested level's solution comes first; its stored identity no longer matches its content.
        let nestedMove: String = replacing("\"solution\":" + moves, with: "\"solution\":" + changedMoves, in: text)
        #expect(witnessError(Data(nestedMove.utf8), rules: rules) == .identity)

        // The top-level identity is written before the nested level, so its occurrence is the first one.
        let otherIdentity: String = String(repeating: "0", count: 64)
        let identity: String = replacing("\"identity\":\"" + witness.identity + "\"",
                                         with: "\"identity\":\"" + otherIdentity + "\"", in: text)
        #expect(witnessError(Data(identity.utf8), rules: rules) == .identity)

        // The top-level schema is written after the nested level, so its occurrence is the last one.
        let schema: String = replacing("\"schema\":1", with: "\"schema\":2", in: text, last: true)
        let schemaError: LevelWitnessError? = witnessError(Data(schema.utf8), rules: rules)
        #expect(schemaError == .schema(2))
        #expect(schemaError?.reasonCode == "r3-f07.witness.schema")

        let shortest: String = replacing("\"shortest\":\(witness.shortest)",
                                         with: "\"shortest\":\(witness.shortest + 1)", in: text)
        let shortestError: LevelWitnessError? = witnessError(Data(shortest.utf8), rules: rules)
        #expect(shortestError == .certificate("shortest"))
        #expect(shortestError?.reasonCode == "r3-f07.witness.certificate")

        let explored: String = replacing("\"explored\":\(witness.explored)",
                                         with: "\"explored\":\(witness.explored + 1)", in: text)
        #expect(witnessError(Data(explored.utf8), rules: rules) == .certificate("explored"))

        // The level names other rules than the ones it is checked against.
        let otherRules: PipelineDialRules = PipelineDialRules(rulesID: "other-dials")
        #expect(witnessError(witness.encoded(), rules: otherRules) == .certificate("wrongRules"))

        let identityError: LevelWitnessError? = witnessError(Data(identity.utf8), rules: rules)
        #expect(identityError?.reasonCode == "r3-f07.witness.identity")
    }

    @Test("malformed witness JSON is refused as malformed")
    func malformedWitness() throws {
        let samples: [String] = ["", "{", "not json", "{\"schema\":1}", "[1,2,3]"]
        for sample in samples {
            let error: LevelWitnessError? = witnessError(Data(sample.utf8), rules: rules)
            var isMalformed: Bool = false
            if case .malformed = error { isMalformed = true }
            #expect(isMalformed, "sample \(sample)")
            #expect(error?.reasonCode == "r3-f07.witness.malformed")
        }
    }

    // MARK: Refusals

    @Test("invalid manifests and bands are refused with their reason codes")
    func refusals() throws {
        let budget: FairnessBudget = try FairnessBudget(minLength: 2, maxLength: 2, maxBranching: 3)
        let one: LevelBand = try band("one", count: 1, length: 2)

        let empty: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelManifest(id: "empty", seed: 1, bands: [])
        }
        #expect(empty == .manifest("bands"))
        #expect(empty?.reasonCode == "r3-f07.manifest")

        let emptyID: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelManifest(id: "", seed: 1, bands: [one])
        }
        #expect(emptyID == .manifest("id"))
        #expect(emptyID?.reasonCode == "r3-f07.manifest")

        let sameName: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelManifest(id: "same", seed: 1, bands: [one, one])
        }
        #expect(sameName == .manifest("bandName"))
        #expect(sameName?.reasonCode == "r3-f07.manifest")

        let first: LevelBand = try band("first", count: 600, length: 2)
        let second: LevelBand = try band("second", count: 401, length: 2)
        let tooMany: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelManifest(id: "too-many", seed: 1, bands: [first, second])
        }
        #expect(tooMany == .manifest("levelCount"))
        #expect(tooMany?.reasonCode == "r3-f07.manifest")
        let atLimit: LevelBand = try band("second", count: 400, length: 2)
        let full: LevelManifest = try LevelManifest(id: "full", seed: 1, bands: [first, atLimit])
        #expect(full.levelCount == LevelPipeline.maxLevels)

        let countZero: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelBand(name: "zero", count: 0, budget: budget)
        }
        #expect(countZero == .band("count"))
        #expect(countZero?.reasonCode == "r3-f07.band")

        let attemptsLow: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelBand(name: "low", count: 1, attempts: 0, budget: budget)
        }
        #expect(attemptsLow == .band("attempts"))
        #expect(attemptsLow?.reasonCode == "r3-f07.band")

        let attemptsHigh: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelBand(name: "high", count: 1, attempts: 10_001, budget: budget)
        }
        #expect(attemptsHigh == .band("attempts"))
        let attemptsMax: LevelBand = try LevelBand(name: "max", count: 1, attempts: 10_000, budget: budget)
        #expect(attemptsMax.attempts == LevelPipeline.maxAttempts)

        let noName: LevelPipelineError? = caught { () throws(LevelPipelineError) -> Void in
            _ = try LevelBand(name: "", count: 1, budget: budget)
        }
        #expect(noName == .band("name"))
    }
}
