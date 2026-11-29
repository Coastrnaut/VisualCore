// CrystalQuarryWitnessTests — feature 532 (R02-G24-02) T-R02G2402-006 (FR-R02G2402-004; SC-R02G2402-003;
// clarification Q5), on the rule kernel of feature 531 (R02-G24-01), modelled on ErosionPainterWitnessTests (feature
// 522). Witnesses of generated levels 1 (band 1, with a tutorial), 21 (band 2) and 41 (band 3), each generated with no
// previous level, built once per process. The stored form round-trips byte for byte with sorted keys and one trailing
// newline, the level nested in its own stored form; encoding is deterministic; verify passes; the state digest is the
// first 16 hex characters of SHA-256 over the canonical splits, lifts, selected plane and actions-spent text (checked
// against known values); digests, fingerprints and the terminal commit report (reachable exposed seam count, targets
// exposed of all, chunk grid and chunk adjacency of the seeds, pieces, supported pieces, support graph, energy spent
// and left, outcome) agree with an independent replay; the counterexample is the solver's count at the depth one below
// the plan with its nearest miss, which fails as stored; damaged JSON, a newer or older schema, a missing key, one
// changed character, chunks that no longer match the seeds, an edited report, an edited action and a swapped digest
// are refused with their named reasons. Explicit types, plain loops (CI type-check rule), short runs, no wall-clock
// asserts.
import Foundation
import Testing
import VisualCoreMath
@testable import CrystalQuarryCore

/// The generated levels and witnesses the tests share, built once.
struct CrystalQuarryWitnessFixtures: Sendable {
    /// Generated levels with their witnesses: levels 1, 21 and 41, each generated with no previous level.
    let cases: [(generated: CrystalQuarryGeneratedLevel, witness: CrystalQuarryWitness)]

    /// The fixtures, built on first use.
    static let shared: CrystalQuarryWitnessFixtures = make()

    /// The generated level (with no previous level) and witness of manifest entry `index` (0-based).
    static func pair(_ index: Int) -> (generated: CrystalQuarryGeneratedLevel, witness: CrystalQuarryWitness) {
        let entry: CrystalQuarryManifestEntry = CrystalQuarryManifest.entries[index]
        let generated: CrystalQuarryGeneratedLevel
        do { generated = try CrystalQuarryGenerator.generate(entry, previous: nil) } catch {
            preconditionFailure("level \(entry.number) does not generate: \(error)")
        }
        return (generated, CrystalQuarryWitness(generated: generated))
    }

    private static func make() -> CrystalQuarryWitnessFixtures {
        var cases: [(generated: CrystalQuarryGeneratedLevel, witness: CrystalQuarryWitness)] = []
        for index in [0, 20, 40] { cases.append(pair(index)) }
        return CrystalQuarryWitnessFixtures(cases: cases)
    }
}

@Suite struct CrystalQuarryWitnessTests {
    let fixtures: CrystalQuarryWitnessFixtures = .shared

    /// The refusal `decode` raises for `data`, or nil when it decodes.
    func refusal(_ data: Data) -> CrystalQuarryError? {
        do {
            _ = try CrystalQuarryWitness.decode(data)
            return nil
        } catch {
            return error
        }
    }

    /// The payload of a `.witness` refusal, or nil for any other outcome.
    func witnessReason(_ error: CrystalQuarryError?) -> String? {
        if case .witness(let reason) = error { return reason }
        return nil
    }

    /// `w` with other actions, digests, fingerprints, report, skipped count or number, through the unchecked
    /// initializer.
    func edited(_ w: CrystalQuarryWitness, actions: [CrystalQuarryAction]? = nil, digests: [String]? = nil,
                fingerprints: [String]? = nil, report: CrystalQuarryWitnessReport? = nil,
                counterexample: CrystalQuarryCounterexample? = nil, skipped: Int? = nil,
                number: Int? = nil) -> CrystalQuarryWitness {
        CrystalQuarryWitness(number: number ?? w.number, level: w.level, actions: actions ?? w.actions,
                             digests: digests ?? w.digests, fingerprints: fingerprints ?? w.fingerprints,
                             report: report ?? w.report, counterexample: counterexample ?? w.counterexample,
                             difficulty: w.difficulty, skipped: skipped ?? w.skipped)
    }

    /// `r` with other chunk rows, chunk adjacency, exposed seam count, supported count or energy spent.
    func reported(_ r: CrystalQuarryWitnessReport, chunks: [String]? = nil, chunkAdjacency: [[Int]]? = nil,
                  exposedSeams: Int? = nil, supported: Int? = nil, energySpent: Int? = nil,
                  supportGraph: [[CrystalQuarryCell]]? = nil) -> CrystalQuarryWitnessReport {
        CrystalQuarryWitnessReport(exposedSeams: exposedSeams ?? r.exposedSeams, targetsExposed: r.targetsExposed,
                                   targets: r.targets, chunks: chunks ?? r.chunks,
                                   chunkAdjacency: chunkAdjacency ?? r.chunkAdjacency, pieces: r.pieces,
                                   supported: supported ?? r.supported, supportGraph: supportGraph ?? r.supportGraph,
                                   energySpent: energySpent ?? r.energySpent, energyLeft: r.energyLeft,
                                   outcome: r.outcome)
    }

    /// The stored form of `w` with one character changed: the last digit of the first number after `marker` (a
    /// JSON value preceded by a space, or any digit inside a string when `inString`) becomes the next digit mod 10.
    func oneCharacterChanged(_ w: CrystalQuarryWitness, after marker: String, inString: Bool) -> Data? {
        var bytes: [UInt8] = Array(w.encoded())
        let needle: [UInt8] = Array(marker.utf8)
        var start: Int?
        var i: Int = 0
        while start == nil && i + needle.count <= bytes.count {
            if Array(bytes[i..<(i + needle.count)]) == needle { start = i + needle.count }
            i += 1
        }
        guard var j = start else { return nil }
        while j < bytes.count {
            let byte: UInt8 = bytes[j]
            if byte >= 0x30, byte <= 0x39, inString || bytes[j - 1] == 0x20 {
                while !inString && j + 1 < bytes.count && bytes[j + 1] >= 0x30 && bytes[j + 1] <= 0x39 { j += 1 }
                bytes[j] = 0x30 + (bytes[j] - 0x30 + 1) % 10
                return Data(bytes)
            }
            j += 1
        }
        return nil
    }

    /// A cell of `level`'s bedrock chunk (its seed).
    func bedrockCell(_ level: CrystalQuarryLevel) -> CrystalQuarryCell {
        level.seeds[level.bedrock[0]]
    }

    @Test("the fixtures cover bands 1, 2 and 3 and a tutorial level; verify passes")
    func fixturesCoverAndVerify() throws {
        #expect(fixtures.cases.count == 3)
        var bands: [Int] = []
        for (generated, witness) in fixtures.cases {
            bands.append(generated.entry.band)
            try witness.verify()
        }
        #expect(bands == [1, 2, 3])
        #expect(fixtures.cases[0].witness.level.tutorial)
        #expect(!fixtures.cases[1].witness.level.tutorial)
        #expect(CrystalQuarryWitness.schema == 1)
    }

    @Test("the stored form round-trips byte for byte with sorted keys and one trailing newline")
    func roundTripByteForByte() throws {
        let keys: [String] = ["actions", "counterexample", "difficulty", "digests", "fingerprints", "level", "number",
                              "report", "schema", "skipped"]
        for (_, witness) in fixtures.cases {
            let data: Data = witness.encoded()
            #expect(data == witness.encoded())
            #expect(data.last == 0x0A)
            #expect(data.dropLast().last != 0x0A)
            let decoded: CrystalQuarryWitness = try CrystalQuarryWitness.decode(data)
            #expect(decoded == witness)
            #expect(decoded.encoded() == data)
            let text: String = String(decoding: data, as: UTF8.self)
            #expect(text.hasPrefix("{\n  \"actions\" : "))
            #expect(text.contains("\n  \"schema\" : 1,\n"))
            var found: [String] = []
            for line in text.components(separatedBy: "\n") where line.hasPrefix("  \"") {
                found.append(String(line.dropFirst(3).prefix { $0 != "\"" }))
            }
            #expect(found == keys)
            // The nested level is the level's own stored form, fingerprint included.
            #expect(text.contains("\"fingerprint\" : \"\(witness.level.fingerprint)\""))
            #expect(text.contains("\"commit\" : {"))
            #expect(text.contains("\"plans\" : \(witness.counterexample.plans)"))
            #expect(text.contains("\"failureWords\" : \""))
            #expect(text.contains("\"chunkAdjacency\" : ["))
            #expect(text.contains("\"exposedSeams\" : \(witness.report.exposedSeams)"))
            #expect(text.contains("\"outcome\" : \"won\""))
        }
    }

    @Test("encoding is deterministic: a witness built again gives the same bytes")
    func encodingIsDeterministic() {
        for (generated, witness) in fixtures.cases {
            let again = CrystalQuarryWitness(generated: generated)
            #expect(again == witness)
            #expect(again.encoded() == witness.encoded())
        }
    }

    @Test("the counterexample, difficulty and provenance are the solver's and the generator's")
    func partsAreTheSolutions() throws {
        for (generated, witness) in fixtures.cases {
            let solution: CrystalQuarrySolution = generated.solution
            let level: CrystalQuarryLevel = witness.level
            #expect(witness.number == generated.entry.number)
            #expect(level == generated.level)
            #expect(witness.actions == solution.actions)
            #expect(witness.actions.last == .commit)
            #expect(solution.length <= level.budget)
            let length: Int = solution.length
            let c: CrystalQuarryCounterexample = witness.counterexample
            #expect(c.depth == length - 1)
            #expect(c.plans == solution.countsByDepth[length - 1])
            #expect(c.plans >= 1)
            #expect(c.nearestMiss == solution.nearestMissLoss)
            #expect(c.plan == solution.nearestMiss)
            let missReport: CrystalQuarryReport = CrystalQuarryRock.report(level, plan: c.plan)
            #expect(!missReport.wins)
            #expect(missReport.failure == c.failure)
            #expect(CrystalQuarrySolver.loss(level, missReport) == c.nearestMiss)
            #expect(c.failureWords == level.failureDescription(c.failure))
            #expect(witness.difficulty == generated.difficulty)
            #expect(witness.difficulty.nearestMiss == c.nearestMiss)
            #expect(witness.difficulty.witnessLength == length)
            #expect(witness.skipped == generated.skipped)
        }
    }

    @Test("the canonical text lists splits, lifts, the selected plane and spent; the digest has known values")
    func digestDefinition() {
        let start = CrystalQuarryPlan(splits: [], lifts: [])
        let one = CrystalQuarryPlan(splits: [CrystalQuarrySplit(piece: CrystalQuarryCell(column: 2, row: 1),
                                                                plane: CrystalQuarryPlane(direction: .vertical,
                                                                                          offset: 3))],
                                    lifts: [CrystalQuarryCell(column: 0, row: 0)])
        let falling = CrystalQuarryPlane(direction: .falling, offset: -1)
        let two = CrystalQuarryPlan(splits: [CrystalQuarrySplit(piece: CrystalQuarryCell(column: 0, row: 3),
                                                                plane: falling),
                                             CrystalQuarrySplit(piece: CrystalQuarryCell(column: 5, row: 1),
                                                                plane: CrystalQuarryPlane(direction: .rising,
                                                                                          offset: 4))],
                                    lifts: [CrystalQuarryCell(column: 4, row: 2), CrystalQuarryCell(column: 1, row: 0)])
        let horizontal = CrystalQuarryPlane(direction: .horizontal, offset: 2)
        let vertical = CrystalQuarryPlane(direction: .vertical, offset: 3)
        #expect(CrystalQuarryWitness.canonicalText(plan: start, selected: horizontal, spent: 0)
                == "splits=;lifts=;selected=[0,2];spent=0")
        #expect(CrystalQuarryWitness.canonicalText(plan: one, selected: vertical, spent: 2)
                == "splits=[2,1,1,3];lifts=[0,0];selected=[1,3];spent=2")
        #expect(CrystalQuarryWitness.canonicalText(plan: two, selected: falling, spent: 4)
                == "splits=[0,3,3,-1],[5,1,2,4];lifts=[1,0],[4,2];selected=[3,-1];spent=4")
        // Known values: `printf '<text>' | shasum -a 256`, first 16 characters.
        #expect(CrystalQuarryWitness.digest(plan: start, selected: horizontal, spent: 0) == "831516f80b98cf72")
        #expect(CrystalQuarryWitness.digest(plan: one, selected: vertical, spent: 2) == "d48cf438246d1d4c")
        #expect(CrystalQuarryWitness.digest(plan: two, selected: falling, spent: 4) == "ba5e2ab0569c6303")
        for (_, witness) in fixtures.cases {
            #expect(witness.digests.count == witness.actions.count)
            for value in witness.digests { #expect(value.count == 16) }
        }
    }

    @Test("chunk codes, rows and adjacency follow the chunk grid of the seeds")
    func chunkGridAndAdjacency() {
        #expect(CrystalQuarryWitnessReport.chunkCode(0) == "0")
        #expect(CrystalQuarryWitnessReport.chunkCode(9) == "9")
        #expect(CrystalQuarryWitnessReport.chunkCode(10) == "a")
        #expect(CrystalQuarryWitnessReport.chunkCode(11) == "b")
        #expect(CrystalQuarryWitnessReport.chunkCode(-1) == "?")
        // A 3 × 2 hand grid: row 0 "001", row 1 "221" — chunks 0–1, 0–2 and 1–2 touch.
        let grid: [[Int]] = [[0, 0, 1], [2, 2, 1]]
        #expect(CrystalQuarryWitnessReport.chunkRows(grid) == ["001", "221"])
        #expect(CrystalQuarryWitnessReport.chunkAdjacency(grid) == [[0, 1], [0, 2], [1, 2]])
        for (_, witness) in fixtures.cases {
            let level: CrystalQuarryLevel = witness.level
            let chunks: [[Int]] = CrystalQuarryRock.chunks(level)
            #expect(witness.report.chunks.count == level.height)
            #expect(witness.report.chunks == CrystalQuarryWitnessReport.chunkRows(chunks))
            #expect(witness.report.chunkAdjacency == CrystalQuarryWitnessReport.chunkAdjacency(chunks))
            for (index, seed) in level.seeds.enumerated() {
                let row: [Character] = Array(witness.report.chunks[seed.row])
                #expect(row.count == level.width)
                #expect(String(row[seed.column]) == CrystalQuarryWitnessReport.chunkCode(index))
            }
            // Every chunk is edge-connected to the rest: each one appears in some pair.
            for index in 0..<level.seeds.count {
                var touches: Bool = false
                for pair in witness.report.chunkAdjacency where pair[0] == index || pair[1] == index { touches = true }
                #expect(touches)
            }
        }
    }

    @Test("state digests, fingerprints and the terminal commit report agree with an independent replay")
    func partsAgreeWithReplay() throws {
        for (_, witness) in fixtures.cases {
            let level: CrystalQuarryLevel = witness.level
            var play = CrystalQuarryPlay(level: level)
            try play.handle(.begin)
            var fingerprints: [String] = [play.fingerprint]
            if level.tutorial {
                try play.handle(.dismissTutorial)
                fingerprints.append(play.fingerprint)
            }
            var digests: [String] = []
            for action in witness.actions {
                try play.apply(action, expecting: play.fingerprint)
                fingerprints.append(play.fingerprint)
                let text: String = CrystalQuarryWitness.canonicalText(plan: play.plan, selected: play.selected,
                                                                      spent: play.actionsSpent)
                digests.append(String(StableHash.sha256Hex(Array(text.utf8)).prefix(16)))
            }
            #expect(play.stage == .won)
            #expect(fingerprints == witness.fingerprints)
            #expect(fingerprints.count == witness.actions.count + (level.tutorial ? 2 : 1))
            #expect(digests == witness.digests)
            // The commit spends nothing: the last two digests are equal.
            #expect(witness.digests[witness.digests.count - 1] == witness.digests[witness.digests.count - 2])
            let r: CrystalQuarryReport = play.report
            let stored: CrystalQuarryWitnessReport = witness.report
            #expect(stored == CrystalQuarryWitnessReport(level: level, report: r))
            #expect(stored.outcome == "won")
            #expect(stored.exposedSeams == r.exposedSeams.count)
            #expect(stored.targetsExposed == stored.targets)
            #expect(stored.targets == witness.difficulty.targets)
            #expect(stored.pieces == r.pieceNames.count)
            #expect(stored.supported == r.supported.count)
            #expect(stored.supported + r.lifted.count == stored.pieces)
            #expect(stored.supportGraph == r.supportGraph)
            #expect(stored.energySpent + stored.energyLeft == level.energy)
            #expect(stored.energyLeft == witness.difficulty.energySlack)
            #expect(stored.energyLeft >= 0)
        }
    }

    @Test("damaged JSON, a newer or older schema and a missing key are refused")
    func damagedBodiesRefused() {
        let w: CrystalQuarryWitness = fixtures.cases[0].witness
        let data: Data = w.encoded()
        let text: String = String(decoding: data, as: UTF8.self)
        let bytes: [UInt8] = Array(data)
        #expect(refusal(Data(bytes.prefix(bytes.count / 2))) == .malformed("unreadable"))
        #expect(refusal(Data(bytes.prefix(bytes.count - 3))) == .malformed("unreadable"))
        #expect(refusal(Data("not json".utf8)) == .malformed("unreadable"))
        let newer: String = text.replacingOccurrences(of: "\n  \"schema\" : 1,\n", with: "\n  \"schema\" : 2,\n")
        #expect(newer != text)
        #expect(refusal(Data(newer.utf8)) == .newerSchema(2))
        #expect(refusal(Data(newer.utf8))?.reasonCode == "r02-g24.newer-schema")
        let zero: String = text.replacingOccurrences(of: "\n  \"schema\" : 1,\n", with: "\n  \"schema\" : 0,\n")
        #expect(refusal(Data(zero.utf8)) == .malformed("schema 0"))
        let missing: String = text.replacingOccurrences(of: "\n  \"skipped\" : \(w.skipped)\n", with: "\n")
            .replacingOccurrences(of: ",\n}", with: "\n}")
        #expect(missing != text)
        #expect(refusal(Data(missing.utf8)) == .malformed("unreadable"))
        #expect(refusal(Data(missing.utf8))?.reasonCode == "r02-g24.malformed")
    }

    @Test("chunks or a chunk adjacency that no longer match the seeds are refused")
    func chunksOffTheSeedsRefused() throws {
        let w: CrystalQuarryWitness = fixtures.cases[1].witness
        let r: CrystalQuarryWitnessReport = w.report
        var rows: [String] = r.chunks
        var first: [Character] = Array(rows[0])
        first[0] = first[0] == "0" ? "1" : "0"
        rows[0] = String(first)
        #expect(refusal(edited(w, report: reported(r, chunks: rows)).encoded()) == .witness("chunks"))
        #expect(refusal(edited(w, report: reported(r, chunks: rows)).encoded())?.reasonCode == "r02-g24.witness")
        #expect(refusal(edited(w, report: reported(r, chunks: Array(r.chunks.dropLast()))).encoded())
                == .witness("chunks"))
        var adjacency: [[Int]] = r.chunkAdjacency
        adjacency.removeLast()
        #expect(refusal(edited(w, report: reported(r, chunkAdjacency: adjacency)).encoded()) == .witness("chunks"))
        let extra: [[Int]] = r.chunkAdjacency + [[0, 99]]
        #expect(refusal(edited(w, report: reported(r, chunkAdjacency: extra)).encoded()) == .witness("chunks"))
        // One changed character in the stored chunk grid.
        let gridEdit: Data = try #require(oneCharacterChanged(w, after: "\"chunks\" : [", inString: true))
        #expect(refusal(gridEdit) == .witness("chunks"))
    }

    @Test("an edited terminal report is refused")
    func editedReportRefused() {
        let w: CrystalQuarryWitness = fixtures.cases[1].witness
        let r: CrystalQuarryWitnessReport = w.report
        #expect(refusal(edited(w, report: reported(r, exposedSeams: r.exposedSeams + 1)).encoded())
                == .witness("report"))
        #expect(refusal(edited(w, report: reported(r, supported: r.supported - 1)).encoded()) == .witness("report"))
        #expect(refusal(edited(w, report: reported(r, energySpent: r.energySpent + 1)).encoded())
                == .witness("report"))
        if !r.supportGraph.isEmpty {
            let graph: [[CrystalQuarryCell]] = Array(r.supportGraph.dropLast())
            #expect(refusal(edited(w, report: reported(r, supportGraph: graph)).encoded()) == .witness("report"))
        }
    }

    @Test("one changed character in a digest, the level, the report, the counterexample or the difficulty is refused")
    func oneCharacterRefused() throws {
        let w: CrystalQuarryWitness = fixtures.cases[1].witness
        let digestEdit: Data = try #require(oneCharacterChanged(w, after: "\"digests\" : [", inString: true))
        #expect(refusal(digestEdit) == .witness("digests"))
        #expect(refusal(digestEdit)?.reasonCode == "r02-g24.witness")
        let fingerprintEdit: Data = try #require(oneCharacterChanged(w, after: "\"fingerprints\" : [",
                                                                     inString: true))
        #expect(refusal(fingerprintEdit) == .witness("fingerprints"))
        let levelEdit: Data = try #require(oneCharacterChanged(w, after: "\"energy\" :", inString: false))
        #expect(refusal(levelEdit) == .malformed("level"))
        let seamsEdit: Data = try #require(oneCharacterChanged(w, after: "\"exposedSeams\" :", inString: false))
        #expect(refusal(seamsEdit) == .witness("report"))
        let leftEdit: Data = try #require(oneCharacterChanged(w, after: "\"energyLeft\" :", inString: false))
        #expect(refusal(leftEdit) == .witness("report"))
        let piecesEdit: Data = try #require(oneCharacterChanged(w, after: "\"pieces\" :", inString: false))
        #expect(refusal(piecesEdit) == .witness("report"))
        let plansEdit: Data = try #require(oneCharacterChanged(w, after: "\"plans\" :", inString: false))
        #expect(refusal(plansEdit) == .witness("counterexample"))
        let lossEdit: Data = try #require(oneCharacterChanged(w, after: "\"nearestMiss\" :", inString: false))
        let lossReason: String = try #require(witnessReason(refusal(lossEdit)))
        #expect(lossReason == "counterexample" || lossReason == "difficulty")
        let workEdit: Data = try #require(oneCharacterChanged(w, after: "\"work\" :", inString: false))
        #expect(refusal(workEdit) == .witness("difficulty"))
        let moveEdit: Data = try #require(oneCharacterChanged(w, after: "\"moveSpace\" :", inString: false))
        #expect(refusal(moveEdit) == .witness("difficulty"))
    }

    @Test("a counterexample with other words or another failure is refused")
    func editedCounterexampleRefused() {
        let w: CrystalQuarryWitness = fixtures.cases[2].witness
        let c: CrystalQuarryCounterexample = w.counterexample
        let words = CrystalQuarryCounterexample(depth: c.depth, plans: c.plans, nearestMiss: c.nearestMiss,
                                                plan: c.plan, failure: c.failure, failureWords: c.failureWords + ".")
        #expect(refusal(edited(w, counterexample: words).encoded()) == .witness("counterexample"))
        let other: CrystalQuarryFailure = c.failure == .buried(node: 0) ? .buried(node: 1) : .buried(node: 0)
        let failure = CrystalQuarryCounterexample(depth: c.depth, plans: c.plans, nearestMiss: c.nearestMiss,
                                                  plan: c.plan, failure: other,
                                                  failureWords: w.level.failureDescription(other))
        #expect(refusal(edited(w, counterexample: failure).encoded()) == .witness("counterexample"))
        let deeper = CrystalQuarryCounterexample(depth: c.depth + 1, plans: c.plans, nearestMiss: c.nearestMiss,
                                                 plan: c.plan, failure: c.failure, failureWords: c.failureWords)
        #expect(refusal(edited(w, counterexample: deeper).encoded()) == .witness("counterexample"))
    }

    @Test("a swapped digest, an edited fingerprint and another provenance are refused")
    func swappedDigestAndProvenanceRefused() {
        let w: CrystalQuarryWitness = fixtures.cases[1].witness
        var swapped: [String] = w.digests
        swapped.swapAt(0, swapped.count - 1)
        if swapped != w.digests {
            #expect(refusal(edited(w, digests: swapped).encoded()) == .witness("digests"))
        }
        var stale: [String] = w.digests
        stale[0] = "0000000000000000"
        #expect(refusal(edited(w, digests: stale).encoded()) == .witness("digests"))
        #expect(refusal(edited(w, digests: Array(w.digests.dropLast())).encoded()) == .witness("digests"))
        var other: [String] = w.fingerprints
        other[0] = other[1]
        #expect(refusal(edited(w, fingerprints: other).encoded()) == .witness("fingerprints"))
        #expect(refusal(edited(w, number: w.number + 1).encoded()) == .witness("number"))
        #expect(refusal(edited(w, number: 0).encoded()) == .witness("number"))
        #expect(refusal(edited(w, number: 101).encoded()) == .witness("number"))
        #expect(refusal(edited(w, skipped: CrystalQuarryGenerator.candidateBound).encoded()) == .witness("skipped"))
        #expect(refusal(edited(w, skipped: -1).encoded()) == .witness("skipped"))
        let otherCandidate: Int = w.skipped == 0 ? 1 : 0
        #expect(refusal(edited(w, skipped: otherCandidate).encoded()) == .witness("candidate"))
    }

    @Test("an edited action, or actions that no longer replay, are refused")
    func editedActionsRefused() throws {
        let w: CrystalQuarryWitness = fixtures.cases[1].witness
        let level: CrystalQuarryLevel = w.level
        let planActions: [CrystalQuarryAction] = Array(w.actions.dropLast())
        // One planning action fewer plays without winning (the counterexample says nothing one action short wins).
        var shorter: [CrystalQuarryAction] = planActions
        while let last = shorter.last {
            shorter.removeLast()
            if case .select = last { continue }
            break
        }
        #expect(refusal(edited(w, actions: shorter + [.commit]).encoded()) == .witness("replay not won"))
        // A lift of the bedrock piece is refused by the play.
        let refused: [CrystalQuarryAction] = [.lift(bedrockCell(level))] + w.actions
        #expect(refusal(edited(w, actions: refused).encoded()) == .witness("replay r02-g24.action"))
        // Shape refusals before the replay: no planning action, no commit, a commit inside, a rotate, too many.
        #expect(refusal(edited(w, actions: [.commit]).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: [.select(level.planes[1]), .commit]).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: planActions).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: [.commit] + w.actions).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: [.rotate] + w.actions).encoded()) == .witness("actions"))
        let unlift: CrystalQuarryAction = .unlift(bedrockCell(level))
        #expect(refusal(edited(w, actions: [unlift] + w.actions).encoded()) == .witness("actions"))
        var tooMany: [CrystalQuarryAction] = []
        for _ in 0...level.budget { tooMany.append(.lift(bedrockCell(level))) }
        #expect(refusal(edited(w, actions: tooMany + [.commit]).encoded()) == .witness("actions"))
        // The plan's actions in another order may win but are not the solver's plan.
        var reordered: [CrystalQuarryAction] = planActions
        reordered.reverse()
        if reordered != planActions {
            let reason: String = try #require(witnessReason(refusal(edited(w, actions: reordered + [.commit])
                                                                        .encoded())))
            #expect(reason == "solution" || reason == "digests" || reason.hasPrefix("replay "))
        }
    }
}
