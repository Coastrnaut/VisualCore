// ErosionPainterWitnessTests — feature 522 (R02-G23-02) T-R02G2302-006 (FR-R02G2302-004; SC-R02G2302-003;
// clarification Q5; research R6), on the rule kernel of feature 521 (R02-G23-01), modelled on
// MyceliumArchitectWitnessTests (feature 512). Witnesses of generated levels 1 (band 1), 21 (band 2) and 41 (band 3),
// each generated with no previous level, built once per process. The stored form round-trips byte for byte with
// sorted keys and one trailing newline, the level nested in its own stored form; encoding is deterministic; verify
// passes; the state digest is the first 16 hex characters of SHA-256 over the canonical edits, clouds and
// actions-spent text (checked against known values); digests, fingerprints and the terminal erosion report (ledger,
// outlet drainage graph, canyon depths, ridge heights, basin water, outcome) agree with an independent replay; the
// counterexample is the solver's count at the depth one below the plan with its nearest miss, which fails as stored;
// damaged JSON, a newer or older schema, one changed character, an unbalanced ledger, an edited action and a swapped
// digest are refused with their named reasons. Explicit types, plain loops (CI type-check rule), short runs, no
// wall-clock asserts.
import Foundation
import Testing
import VisualCoreMath
@testable import ErosionPainterCore

/// The generated levels and witnesses the tests share, built once.
struct ErosionPainterWitnessFixtures: Sendable {
    /// Generated levels with their witnesses: levels 1, 21 and 41, each generated with no previous level.
    let cases: [(generated: ErosionPainterGeneratedLevel, witness: ErosionPainterWitness)]

    static let shared: ErosionPainterWitnessFixtures = make()

    /// The generated level (with no previous level) and witness of manifest entry `index` (0-based).
    static func pair(_ index: Int) -> (generated: ErosionPainterGeneratedLevel, witness: ErosionPainterWitness) {
        let entry: ErosionPainterManifestEntry = ErosionPainterManifest.entries[index]
        let generated: ErosionPainterGeneratedLevel
        do { generated = try ErosionPainterGenerator.generate(entry, previous: nil) } catch {
            preconditionFailure("level \(entry.number) does not generate: \(error)")
        }
        return (generated, ErosionPainterWitness(generated: generated))
    }

    private static func make() -> ErosionPainterWitnessFixtures {
        var cases: [(generated: ErosionPainterGeneratedLevel, witness: ErosionPainterWitness)] = []
        for index in [0, 20, 40] { cases.append(pair(index)) }
        return ErosionPainterWitnessFixtures(cases: cases)
    }
}

@Suite struct ErosionPainterWitnessTests {
    let fixtures: ErosionPainterWitnessFixtures = .shared

    /// The refusal `decode` raises for `data`, or nil when it decodes.
    func refusal(_ data: Data) -> ErosionPainterError? {
        do {
            _ = try ErosionPainterWitness.decode(data)
            return nil
        } catch {
            return error
        }
    }

    /// The payload of a `.witness` refusal, or nil for any other outcome.
    func witnessReason(_ error: ErosionPainterError?) -> String? {
        if case .witness(let reason) = error { return reason }
        return nil
    }

    /// `w` with other actions, digests, fingerprints, report, skipped count or number, through the unchecked
    /// initializer.
    func edited(_ w: ErosionPainterWitness, actions: [ErosionPainterAction]? = nil, digests: [String]? = nil,
                fingerprints: [String]? = nil, report: ErosionPainterWitnessReport? = nil, skipped: Int? = nil,
                number: Int? = nil) -> ErosionPainterWitness {
        ErosionPainterWitness(number: number ?? w.number, level: w.level, actions: actions ?? w.actions,
                              digests: digests ?? w.digests, fingerprints: fingerprints ?? w.fingerprints,
                              report: report ?? w.report, counterexample: w.counterexample,
                              difficulty: w.difficulty, skipped: skipped ?? w.skipped)
    }

    /// `report` with another ledger.
    func withLedger(_ report: ErosionPainterWitnessReport,
                    _ ledger: ErosionPainterWitnessReport.Ledger) -> ErosionPainterWitnessReport {
        ErosionPainterWitnessReport(ledger: ledger, drains: report.drains, catchments: report.catchments,
                                    pooled: report.pooled, canyon: report.canyon, ridges: report.ridges,
                                    basinWater: report.basinWater, epochsRun: report.epochsRun,
                                    outcome: report.outcome)
    }

    /// The stored form of `w` with one character changed: the last digit of the first number after `marker` (a
    /// JSON value preceded by a space, or any digit inside a string when `inString`) becomes the next digit mod 10.
    func oneCharacterChanged(_ w: ErosionPainterWitness, after marker: String, inString: Bool) -> Data? {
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

    @Test("the fixtures cover bands 1, 2 and 3 and their plan lengths; verify passes")
    func fixturesCoverAndVerify() throws {
        #expect(fixtures.cases.count == 3)
        var bands: [Int] = []
        var lengths: [Int] = []
        for (generated, witness) in fixtures.cases {
            bands.append(generated.entry.band)
            lengths.append(witness.actions.count - 1)
            try witness.verify()
        }
        #expect(bands == [1, 2, 3])
        #expect(lengths == [1, 2, 3])
        #expect(ErosionPainterWitness.schema == 1)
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
            let decoded: ErosionPainterWitness = try ErosionPainterWitness.decode(data)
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
            #expect(text.contains("\"run\" : {"))
            #expect(text.contains("\"arrangements\" : \(witness.counterexample.arrangements)"))
            #expect(text.contains("\"failureWords\" : \""))
            #expect(text.contains("\"total\" : \(witness.level.materialTotal)"))
            #expect(text.contains("\"basinWater\" : 0"))
            #expect(text.contains("\"outcome\" : \"won\""))
        }
    }

    @Test("encoding is deterministic: a witness built again gives the same bytes")
    func encodingIsDeterministic() {
        for (generated, witness) in fixtures.cases {
            let again = ErosionPainterWitness(generated: generated)
            #expect(again == witness)
            #expect(again.encoded() == witness.encoded())
        }
    }

    @Test("the counterexample, difficulty and provenance are the solver's and the generator's")
    func partsAreTheSolutions() throws {
        for (generated, witness) in fixtures.cases {
            let solution: ErosionPainterSolution = generated.solution
            let level: ErosionPainterLevel = witness.level
            #expect(witness.number == generated.entry.number)
            #expect(level == generated.level)
            #expect(witness.actions == solution.actions)
            #expect(witness.actions.count - 1 <= level.budget)
            let length: Int = solution.actions.count - 1
            let c: ErosionPainterCounterexample = witness.counterexample
            #expect(c.depth == length - 1)
            #expect(c.arrangements == solution.countsByDepth[length - 1])
            #expect(c.arrangements >= 1)
            #expect(c.nearestMiss == solution.nearestMissLoss)
            #expect(c.arrangement == solution.nearestMiss)
            let missReport: ErosionPainterReport = ErosionPainterErosion.report(level, arrangement: c.arrangement)
            #expect(!missReport.wins)
            #expect(missReport.failure == c.failure)
            #expect(ErosionPainterSolver.loss(level, missReport) == c.nearestMiss)
            #expect(c.failureWords == level.failureDescription(c.failure))
            #expect(witness.difficulty == generated.difficulty)
            #expect(witness.difficulty.nearestMiss == c.nearestMiss)
            #expect(witness.difficulty.witnessLength == length)
            #expect(witness.skipped == generated.skipped)
        }
    }

    @Test("the canonical text lists edits, clouds and spent; the digest has known values")
    func digestDefinition() {
        let one = ErosionPainterArrangement(edits: [ErosionPainterEdit(cell: ErosionPainterCell(column: 3, row: 4),
                                                                       delta: 1)], clouds: [])
        let none = ErosionPainterArrangement(edits: [], clouds: [ErosionPainterCell(column: 2, row: 0)])
        let two = ErosionPainterArrangement(edits: [ErosionPainterEdit(cell: ErosionPainterCell(column: 5, row: 6),
                                                                       delta: 2),
                                                    ErosionPainterEdit(cell: ErosionPainterCell(column: 1, row: 2),
                                                                       delta: -2)],
                                            clouds: [ErosionPainterCell(column: 0, row: 3),
                                                     ErosionPainterCell(column: 7, row: 1)])
        #expect(ErosionPainterWitness.canonicalText(arrangement: one, spent: 1) == "edits=[3,4,1];clouds=;spent=1")
        #expect(ErosionPainterWitness.canonicalText(arrangement: none, spent: 1) == "edits=;clouds=[2,0];spent=1")
        #expect(ErosionPainterWitness.canonicalText(arrangement: two, spent: 4)
                == "edits=[1,2,-2],[5,6,2];clouds=[7,1],[0,3];spent=4")
        // Known values: `printf '<text>' | shasum -a 256`, first 16 characters.
        #expect(ErosionPainterWitness.digest(arrangement: one, spent: 1) == "18234c1c28ad13f0")
        #expect(ErosionPainterWitness.digest(arrangement: none, spent: 1) == "0d40ce72660db772")
        #expect(ErosionPainterWitness.digest(arrangement: two, spent: 4) == "804774e260a764ee")
        for (_, witness) in fixtures.cases {
            #expect(witness.digests.count == witness.actions.count)
            for value in witness.digests { #expect(value.count == 16) }
        }
    }

    @Test("the drain codes follow ErosionPainterDrain; catchments and pooled cells cover the board")
    func drainCodesAndCatchments() {
        #expect(ErosionPainterWitnessReport.drainCode(.toward(.north)) == "N")
        #expect(ErosionPainterWitnessReport.drainCode(.toward(.east)) == "E")
        #expect(ErosionPainterWitnessReport.drainCode(.toward(.south)) == "S")
        #expect(ErosionPainterWitnessReport.drainCode(.toward(.west)) == "W")
        #expect(ErosionPainterWitnessReport.drainCode(.outlet(0)) == "0")
        #expect(ErosionPainterWitnessReport.drainCode(.outlet(2)) == "2")
        #expect(ErosionPainterWitnessReport.drainCode(.pit) == ".")
        // A 3 × 2 hand graph: row 0 "EE0", row 1 "N.W" — four cells reach outlet 0, two end in the pit.
        let graph: [[ErosionPainterDrain]] = [[.toward(.east), .toward(.east), .outlet(0)],
                                              [.toward(.north), .pit, .toward(.west)]]
        let counted: (catchments: [Int], pooled: Int) = ErosionPainterWitnessReport.catchments(graph, outlets: 1)
        #expect(counted.catchments == [4])
        #expect(counted.pooled == 2)
        for (_, witness) in fixtures.cases {
            let level: ErosionPainterLevel = witness.level
            let stored: ErosionPainterWitnessReport = witness.report
            #expect(stored.drains.count == level.height)
            var total: Int = stored.pooled
            for count in stored.catchments { total += count }
            #expect(total == level.width * level.height)
            #expect(stored.catchments.count == level.outlets.count)
            for (index, outlet) in level.outlets.enumerated() {
                let row: [Character] = Array(stored.drains[outlet.row])
                #expect(row.count == level.width)
                #expect(String(row[outlet.column]) == String(index))
                #expect(stored.catchments[index] >= 1)
            }
        }
    }

    @Test("state digests, fingerprints and the terminal erosion report agree with an independent replay")
    func partsAgreeWithReplay() throws {
        for (_, witness) in fixtures.cases {
            let level: ErosionPainterLevel = witness.level
            var play = ErosionPainterPlay(level: level)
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
                let text: String = ErosionPainterWitness.canonicalText(arrangement: play.arrangement,
                                                                       spent: play.actionsSpent)
                digests.append(String(StableHash.sha256Hex(Array(text.utf8)).prefix(16)))
            }
            #expect(play.stage == .won)
            #expect(fingerprints == witness.fingerprints)
            #expect(fingerprints.count == witness.actions.count + (level.tutorial ? 2 : 1))
            #expect(digests == witness.digests)
            // The run spends nothing: the last two digests are equal.
            #expect(witness.digests[witness.digests.count - 1] == witness.digests[witness.digests.count - 2])
            let r: ErosionPainterReport = play.report
            let stored: ErosionPainterWitnessReport = witness.report
            #expect(stored == ErosionPainterWitnessReport(level: level, report: r))
            #expect(stored.outcome == "won")
            #expect(stored.basinWater == 0)
            #expect(stored.epochsRun == level.epochs)
            // The ledger balances: ground + reserve + exported = Σ start heights + reserve.
            #expect(stored.ledger.ground == r.ledger.ground)
            #expect(stored.ledger.reserve == r.ledger.reserve)
            #expect(stored.ledger.exported == r.ledger.exported)
            #expect(stored.ledger.ground + stored.ledger.reserve + stored.ledger.exported == stored.ledger.total)
            #expect(stored.ledger.total == level.materialTotal)
            #expect(stored.ledger.balances(on: level))
            for row in 0..<level.height {
                var line: String = ""
                for column in 0..<level.width {
                    line += ErosionPainterWitnessReport.drainCode(r.finalDrains[row][column])
                }
                #expect(stored.drains[row] == line)
            }
            #expect(stored.canyon.count == level.canyon.count)
            var offTarget: Int = 0
            for entry in stored.canyon {
                let target: ErosionPainterCanyonCell = level.canyon[entry.index]
                #expect(entry.cell == target.cell)
                #expect(entry.targetHeight == target.targetHeight)
                #expect(entry.finalHeight == r.finalHeights[target.cell.row][target.cell.column])
                #expect(abs(entry.finalHeight - entry.targetHeight) <= level.depthTolerance)
                if entry.drain != entry.targetDrain { offTarget += 1 }
            }
            #expect(offTarget <= level.drainageTolerance)
            #expect(stored.ridges.count == level.ridges.count)
            for (index, ridge) in stored.ridges.enumerated() {
                #expect(ridge.cell == level.ridges[index].cell)
                #expect(ridge.guardHeight == level.ridges[index].guardHeight)
                #expect(ridge.finalHeight >= ridge.guardHeight)
            }
        }
    }

    @Test("damaged JSON, a newer or older schema and a missing key are refused")
    func damagedBodiesRefused() {
        let w: ErosionPainterWitness = fixtures.cases[0].witness
        let data: Data = w.encoded()
        let text: String = String(decoding: data, as: UTF8.self)
        let bytes: [UInt8] = Array(data)
        #expect(refusal(Data(bytes.prefix(bytes.count / 2))) == .malformed("unreadable"))
        #expect(refusal(Data(bytes.prefix(bytes.count - 3))) == .malformed("unreadable"))
        #expect(refusal(Data("not json".utf8)) == .malformed("unreadable"))
        let newer: String = text.replacingOccurrences(of: "\n  \"schema\" : 1,\n", with: "\n  \"schema\" : 2,\n")
        #expect(newer != text)
        #expect(refusal(Data(newer.utf8)) == .newerSchema(2))
        #expect(refusal(Data(newer.utf8))?.reasonCode == "r02-g23.newer-schema")
        let zero: String = text.replacingOccurrences(of: "\n  \"schema\" : 1,\n", with: "\n  \"schema\" : 0,\n")
        #expect(refusal(Data(zero.utf8)) == .malformed("schema 0"))
        let missing: String = text.replacingOccurrences(of: "\n  \"skipped\" : \(w.skipped)\n", with: "\n")
            .replacingOccurrences(of: ",\n}", with: "\n}")
        #expect(missing != text)
        #expect(refusal(Data(missing.utf8)) == .malformed("unreadable"))
        #expect(refusal(Data(missing.utf8))?.reasonCode == "r02-g23.malformed")
    }

    @Test("an unbalanced ledger is refused as such; a balanced but edited ledger no longer matches the report")
    func unbalancedLedgerRefused() throws {
        let w: ErosionPainterWitness = fixtures.cases[1].witness
        let l: ErosionPainterWitnessReport.Ledger = w.report.ledger
        typealias Ledger = ErosionPainterWitnessReport.Ledger
        let moreGround = Ledger(ground: l.ground + 1, reserve: l.reserve, exported: l.exported, total: l.total)
        #expect(refusal(edited(w, report: withLedger(w.report, moreGround)).encoded()) == .witness("ledger"))
        #expect(refusal(edited(w, report: withLedger(w.report, moreGround)).encoded())?.reasonCode
                == "r02-g23.witness")
        let lessReserve = Ledger(ground: l.ground, reserve: l.reserve - 1, exported: l.exported, total: l.total)
        #expect(refusal(edited(w, report: withLedger(w.report, lessReserve)).encoded()) == .witness("ledger"))
        // A total that sums its parts but is not the level's material total.
        let inflated = Ledger(ground: l.ground + 1, reserve: l.reserve, exported: l.exported, total: l.total + 1)
        #expect(!inflated.balances(on: w.level))
        #expect(refusal(edited(w, report: withLedger(w.report, inflated)).encoded()) == .witness("ledger"))
        // Ground moved to the export: still balanced, but not what the replay gives.
        let moved = Ledger(ground: l.ground - 1, reserve: l.reserve, exported: l.exported + 1, total: l.total)
        #expect(moved.balances(on: w.level))
        #expect(refusal(edited(w, report: withLedger(w.report, moved)).encoded()) == .witness("report"))
        // One changed character in the stored ground or total.
        let groundEdit: Data = try #require(oneCharacterChanged(w, after: "\"ground\" :", inString: false))
        #expect(refusal(groundEdit) == .witness("ledger"))
        let totalEdit: Data = try #require(oneCharacterChanged(w, after: "\"total\" :", inString: false))
        #expect(refusal(totalEdit) == .witness("ledger"))
    }

    @Test("one changed character in a digest, the level, the report, the counterexample or the difficulty is refused")
    func oneCharacterRefused() throws {
        let w: ErosionPainterWitness = fixtures.cases[1].witness
        let digestEdit: Data = try #require(oneCharacterChanged(w, after: "\"digests\" : [", inString: true))
        #expect(refusal(digestEdit) == .witness("digests"))
        #expect(refusal(digestEdit)?.reasonCode == "r02-g23.witness")
        let fingerprintEdit: Data = try #require(oneCharacterChanged(w, after: "\"fingerprints\" : [",
                                                                     inString: true))
        #expect(refusal(fingerprintEdit) == .witness("fingerprints"))
        let levelEdit: Data = try #require(oneCharacterChanged(w, after: "\"erosionRate\" :", inString: false))
        #expect(refusal(levelEdit) == .malformed("level"))
        let heightEdit: Data = try #require(oneCharacterChanged(w, after: "\"finalHeight\" :", inString: false))
        #expect(refusal(heightEdit) == .witness("report"))
        let basinEdit: Data = try #require(oneCharacterChanged(w, after: "\"basinWater\" :", inString: false))
        #expect(refusal(basinEdit) == .witness("report"))
        let epochsEdit: Data = try #require(oneCharacterChanged(w, after: "\"epochsRun\" :", inString: false))
        #expect(refusal(epochsEdit) == .witness("report"))
        let missEdit: Data = try #require(oneCharacterChanged(w, after: "\"arrangements\" :", inString: false))
        #expect(refusal(missEdit) == .witness("counterexample"))
        let workEdit: Data = try #require(oneCharacterChanged(w, after: "\"work\" :", inString: false))
        #expect(refusal(workEdit) == .witness("difficulty"))
        let moveEdit: Data = try #require(oneCharacterChanged(w, after: "\"moveSpace\" :", inString: false))
        #expect(refusal(moveEdit) == .witness("difficulty"))
    }

    @Test("an edited drainage graph, a swapped digest, an edited fingerprint and another provenance are refused")
    func swappedDigestAndProvenanceRefused() {
        let w: ErosionPainterWitness = fixtures.cases[1].witness
        let r: ErosionPainterWitnessReport = w.report
        var rows: [String] = r.drains
        rows[0] = String(rows[0].reversed())
        if rows != r.drains {
            let graph = ErosionPainterWitnessReport(ledger: r.ledger, drains: rows, catchments: r.catchments,
                                                    pooled: r.pooled, canyon: r.canyon, ridges: r.ridges,
                                                    basinWater: r.basinWater, epochsRun: r.epochsRun,
                                                    outcome: r.outcome)
            #expect(refusal(edited(w, report: graph).encoded()) == .witness("report"))
        }
        var catchments: [Int] = r.catchments
        catchments[0] += 1
        let shifted = ErosionPainterWitnessReport(ledger: r.ledger, drains: r.drains, catchments: catchments,
                                                  pooled: r.pooled - 1, canyon: r.canyon, ridges: r.ridges,
                                                  basinWater: r.basinWater, epochsRun: r.epochsRun,
                                                  outcome: r.outcome)
        #expect(refusal(edited(w, report: shifted).encoded()) == .witness("report"))
        var swapped: [String] = w.digests
        swapped.swapAt(0, swapped.count - 1)
        #expect(swapped != w.digests)
        #expect(refusal(edited(w, digests: swapped).encoded()) == .witness("digests"))
        var stale: [String] = w.digests
        stale[0] = "0000000000000000"
        #expect(refusal(edited(w, digests: stale).encoded()) == .witness("digests"))
        var other: [String] = w.fingerprints
        other[0] = other[1]
        #expect(refusal(edited(w, fingerprints: other).encoded()) == .witness("fingerprints"))
        #expect(refusal(edited(w, number: w.number + 1).encoded()) == .witness("number"))
        #expect(refusal(edited(w, number: 0).encoded()) == .witness("number"))
        #expect(refusal(edited(w, skipped: ErosionPainterGenerator.candidateBound).encoded()) == .witness("skipped"))
        #expect(refusal(edited(w, skipped: -1).encoded()) == .witness("skipped"))
        let otherCandidate: Int = w.skipped == 0 ? 1 : 0
        #expect(refusal(edited(w, skipped: otherCandidate).encoded()) == .witness("candidate"))
    }

    @Test("an edited action, or actions that no longer replay, are refused")
    func editedActionsRefused() throws {
        let w: ErosionPainterWitness = fixtures.cases[1].witness
        let level: ErosionPainterLevel = w.level
        let arrangementActions: [ErosionPainterAction] = Array(w.actions.dropLast())
        #expect(arrangementActions.count == 2)
        // One action fewer plays without winning (the counterexample says nothing one action short wins).
        let shorter: [ErosionPainterAction] = Array(arrangementActions.dropLast()) + [.run]
        #expect(refusal(edited(w, actions: shorter).encoded()) == .witness("replay not won"))
        // A raise on an outlet (never editable) is refused by the play.
        let outlet: ErosionPainterCell = level.outlets[0]
        if w.actions.count <= level.budget {
            let refused: [ErosionPainterAction] = [.raise(outlet)] + w.actions
            #expect(refusal(edited(w, actions: refused).encoded()) == .witness("replay r02-g23.action"))
        }
        // Shape refusals before the replay: no arrangement action, no run, a run inside, a cleared cloud, too many.
        #expect(refusal(edited(w, actions: [.run]).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: arrangementActions).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: [.run] + w.actions).encoded()) == .witness("actions"))
        #expect(refusal(edited(w, actions: [.clearRain(outlet), .run]).encoded()) == .witness("actions"))
        let tooMany: [ErosionPainterAction] = Array(repeating: arrangementActions[0], count: level.budget + 1)
            + [.run]
        #expect(refusal(edited(w, actions: tooMany).encoded()) == .witness("actions"))
        // The same actions in the other order may win but are not the solver's plan; a refused order names the play.
        var reordered: [ErosionPainterAction] = arrangementActions
        reordered.swapAt(0, 1)
        if reordered != arrangementActions {
            let reason: String = try #require(witnessReason(refusal(edited(w, actions: reordered + [.run]).encoded())))
            #expect(reason == "solution" || reason == "digests" || reason.hasPrefix("replay "))
        }
    }
}
