// HarmonicHelixProgressTests — feature R03-G01-07 T-R03G0107-008 (agent B) (FR-R03G0107-003, 004, 011;
// SC-R03G0107-002, 007; clarification 5; research D5, D9, D11; data-model §HelixProgress, §HelixLevelList;
// contracts/guide.md). The progress value of Harmonic Helix: the opening rule over every prefix of the 6 solve
// sequences of `Fixtures/progress-fixtures.json` (each prefix against a reference of research D5, and the pinned open
// sets of the fixture's checks); every locked level refuses to open with `locked(previous:)` or
// `lockedBand(previous:band:)` and the texts of US2 scenario 4; the canonical bytes of clarification 5, built both by
// operations and by decode, re-encode byte for byte; the 6 digests (`PROBE progress-digest <index> <hex>` while the
// fixture's digest is still "", else equality) and one combined `PROBE progress-digest <hex>`; the 5 malformed fixtures
// and the other decode rules (`cardNotAuthored`, `damaged`, `tooLarge`); the solved and unaided sets only grow; the
// level list's 5 bands of 20, its labels ("Level 23, band 2, solved, unaided") and `allSolved`.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixProgressTests {
    typealias Progress = HelixProgress

    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: Fixture

    /// The progress fixture (schema 1; research D11).
    struct Fixture: Decodable, Sendable {
        let schema: Int
        let sequences: [SequenceSpec]
        let progresses: [ProgressSpec]
        let malformed: [MalformedSpec]
    }

    /// One solve sequence: ids opened then solved in order, and what the rule gives.
    struct SequenceSpec: Decodable, Sendable {
        let name: String
        /// The ids opened and solved, in order.
        let solves: [String]
        /// The unaided flag of each solve (absent: every solve aided).
        let unaided: [Bool]?
        /// The open level numbers after the first `after` solves.
        let checks: [Check]
        /// The final solved ids, sorted.
        let solved: [String]
        /// The final unaided ids, sorted.
        let unaidedSet: [String]
    }

    /// The pinned open set after a prefix of a sequence.
    struct Check: Decodable, Sendable {
        let after: Int
        let open: [Int]
    }

    /// One valid progress: its canonical bytes and pinned digest ("" until the lead pins it).
    struct ProgressSpec: Decodable, Sendable {
        let name: String
        let canonical: String
        let digest: String
    }

    /// One malformed input and the error its decode must throw.
    struct MalformedSpec: Decodable, Sendable {
        let input: String
        let error: String
        let value: String
    }

    /// The fixture, loaded once per process.
    static let fixture: Result<Fixture, FixtureError> = loadFixture()

    /// Loads Fixtures/progress-fixtures.json from the test bundle.
    static func loadFixture() -> Result<Fixture, FixtureError> {
        guard let url = Bundle.module.url(forResource: "progress-fixtures", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            return .failure(.missing("Fixtures/progress-fixtures.json"))
        }
        do {
            let data: Data = try Data(contentsOf: url)
            return .success(try JSONDecoder().decode(Fixture.self, from: data))
        } catch {
            return .failure(.missing("unreadable fixture: \(error)"))
        }
    }

    // MARK: Helpers

    /// The id of level `number`: "hh-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "hh-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The number of a level id "hh-NNN".
    static func number(_ id: String) -> Int {
        Int(id.dropFirst(3)) ?? -1
    }

    /// The reference opening rule of research D5: n = 1, or n − 1 solved, or n = 20b + 1 (b ≥ 1) with at least 10
    /// solved levels in band b (levels 20(b − 1) + 1 … 20b).
    static func referenceOpen(_ solved: Set<Int>) -> [Int] {
        var open: [Int] = []
        for n in 1...100 {
            if n == 1 || solved.contains(n - 1) {
                open.append(n)
                continue
            }
            if (n - 1) % 20 == 0 {
                let band: Int = (n - 1) / 20
                var count: Int = 0
                for k in (20 * (band - 1) + 1)...(20 * band) where solved.contains(k) { count += 1 }
                if count >= 10 { open.append(n) }
            }
        }
        return open
    }

    /// The decode of `data` as a result.
    static func decoded(_ data: Data) -> Result<Progress, HelixProgressError> {
        do {
            return .success(try Progress.decode(data))
        } catch {
            return .failure(error)
        }
    }

    /// The error a malformed fixture names, or nil when the name is not one this test knows.
    static func expectedError(_ spec: MalformedSpec) -> HelixProgressError? {
        switch spec.error {
        case "schema": return Int(spec.value).map { (n: Int) -> HelixProgressError in .schema(n) }
        case "unknownLevel": return .unknownLevel(spec.value)
        case "duplicate": return .duplicate(spec.value)
        case "unaidedNotSolved": return .unaidedNotSolved(spec.value)
        case "cardNotAuthored": return .cardNotAuthored(spec.value)
        case "tutorialStep": return Int(spec.value).map { (n: Int) -> HelixProgressError in .tutorialStep(n) }
        case "damaged": return .damaged
        case "tooLarge": return .tooLarge
        default: return nil
        }
    }

    /// Opens `id` (which must open) and records its solve.
    static func openAndSolve(_ progress: Progress, _ id: String, unaided: Bool) -> Progress? {
        switch progress.open(id) {
        case .success(let opened):
            #expect(opened.last == id, "open(\(id)) sets last")
            return opened.recordSolve(id, unaided: unaided)
        case .failure(let refusal):
            Issue.record("open(\(id)) refused: \(refusal)")
            return nil
        }
    }

    // MARK: Fixture shape

    @Test func fixtureIsWellFormedAndAgreesWithTheRule() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1)
        #expect(fixture.sequences.count == 6)
        #expect(fixture.progresses.count == 6)
        #expect(fixture.malformed.count == 5)
        for sequence in fixture.sequences {
            if let flags = sequence.unaided { #expect(flags.count == sequence.solves.count, "\(sequence.name)") }
            #expect(!sequence.checks.isEmpty, "\(sequence.name) has checks")
            for check in sequence.checks {
                #expect(check.after >= 0 && check.after <= sequence.solves.count, "\(sequence.name)")
                var solved: Set<Int> = []
                for index in 0..<check.after { solved.insert(Self.number(sequence.solves[index])) }
                #expect(check.open == Self.referenceOpen(solved), "\(sequence.name) after \(check.after)")
            }
        }
        for spec in fixture.malformed {
            #expect(Self.expectedError(spec) != nil, "known error name \(spec.error)")
        }
    }

    // MARK: Opening rule (SC-R03G0107-002)

    @Test func openingRuleHoldsOverEveryPrefixOfTheSequences() throws {
        let fixture: Fixture = try Self.fixture.get()
        for sequence in fixture.sequences {
            var progress: Progress = Progress.fresh
            var solved: Set<Int> = []
            var checksByPrefix: [Int: [Int]] = [:]
            for check in sequence.checks { checksByPrefix[check.after] = check.open }
            for prefix in 0...sequence.solves.count {
                if prefix > 0 {
                    let id: String = sequence.solves[prefix - 1]
                    let unaided: Bool = sequence.unaided?[prefix - 1] ?? false
                    guard let next = Self.openAndSolve(progress, id, unaided: unaided) else { break }
                    progress = next
                    solved.insert(Self.number(id))
                }
                let reference: [Int] = Self.referenceOpen(solved)
                var open: [Int] = []
                for n in 1...100 where progress.isOpen(n) { open.append(n) }
                #expect(open == reference, "\(sequence.name) after \(prefix)")
                if let pinned = checksByPrefix[prefix] {
                    #expect(open == pinned, "\(sequence.name) pinned open set after \(prefix)")
                }
            }
            #expect(progress.solved == sequence.solved, "\(sequence.name) solved")
            #expect(progress.unaided == sequence.unaidedSet, "\(sequence.name) unaided")
            // Every level the rule keeps locked refuses to open, with the previous level and, for a band opener, the
            // band; nothing changes.
            for n in 1...100 where !progress.isOpen(n) {
                switch progress.open(Self.id(n)) {
                case .success:
                    Issue.record("\(sequence.name): locked level \(n) opened")
                case .failure(let refusal):
                    if n > 1 && (n - 1) % 20 == 0 {
                        #expect(refusal == .lockedBand(previous: n - 1, band: (n - 1) / 20), "\(sequence.name) \(n)")
                    } else {
                        #expect(refusal == .locked(previous: n - 1), "\(sequence.name) \(n)")
                    }
                }
            }
            // The level list agrees with the progress.
            let list: HelixLevelList = HelixLevelList(progress: progress)
            #expect(list.entries.count == 100)
            for entry in list.entries {
                if progress.solved.contains(entry.id) {
                    #expect(entry.state == .solved, "\(sequence.name) \(entry.id)")
                } else if progress.isOpen(entry.number) {
                    #expect(entry.state == .open, "\(sequence.name) \(entry.id)")
                } else {
                    #expect(entry.state == .locked, "\(sequence.name) \(entry.id)")
                }
                #expect(entry.unaided == progress.unaided.contains(entry.id), "\(sequence.name) \(entry.id)")
            }
        }
    }

    @Test func refusalsCarryTheTextsOfUS2() {
        let fresh: Progress = Progress.fresh
        #expect(fresh.isOpen(1))
        #expect(!fresh.isOpen(2))
        switch fresh.open("hh-002") {
        case .success: Issue.record("hh-002 opened on a fresh progress")
        case .failure(let refusal):
            #expect(refusal == .locked(previous: 1))
            #expect(refusal.text == "Locked: solve level 1 first.")
        }
        switch fresh.open("hh-021") {
        case .success: Issue.record("hh-021 opened on a fresh progress")
        case .failure(let refusal):
            #expect(refusal == .lockedBand(previous: 20, band: 1))
            #expect(refusal.text == "Locked: solve level 20 or 10 levels of band 1.")
        }
        switch fresh.open("hh-041") {
        case .success: Issue.record("hh-041 opened on a fresh progress")
        case .failure(let refusal):
            #expect(refusal == .lockedBand(previous: 40, band: 2))
            #expect(refusal.text == "Locked: solve level 40 or 10 levels of band 2.")
        }
        let unknownIDs: [String] = ["hh-101", "hh-000", "level-1", ""]
        for unknown in unknownIDs {
            switch fresh.open(unknown) {
            case .success: Issue.record("\(unknown) opened")
            case .failure(let refusal):
                #expect(refusal == .unknownLevel(unknown))
                #expect(refusal.text == "No such level.")
            }
        }
        // A refusal changes nothing: the fresh progress still encodes as fresh.
        #expect(fresh == Progress.fresh)
        #expect(fresh.last == nil)
        // A solved level opens again and keeps its solved mark (US2 scenario 5).
        let once: Progress = Self.openAndSolve(fresh, "hh-001", unaided: true) ?? fresh
        switch once.open("hh-001") {
        case .success(let again):
            #expect(again.solved == ["hh-001"])
            #expect(again.unaided == ["hh-001"])
        case .failure(let refusal):
            Issue.record("solved hh-001 refused: \(refusal)")
        }
    }

    // MARK: Growth rules (data-model §HelixProgress)

    @Test func solvedAndUnaidedOnlyGrowAndCardsAndStepAreKept() {
        var progress: Progress = Progress.fresh
        progress = progress.recordSolve("hh-001", unaided: true)
        progress = progress.recordSolve("hh-001", unaided: false)
        #expect(progress.solved == ["hh-001"], "a second solve adds nothing")
        #expect(progress.unaided == ["hh-001"], "an aided re-solve keeps the unaided mark")
        progress = progress.recordSolve("hh-002", unaided: false)
        progress = progress.recordSolve("hh-002", unaided: true)
        #expect(progress.solved == ["hh-001", "hh-002"])
        #expect(progress.unaided == ["hh-001", "hh-002"], "an unaided re-solve adds the mark")
        progress = progress.markCardSeen("hh-041")
        progress = progress.markCardSeen("hh-021")
        progress = progress.markCardSeen("hh-041")
        #expect(progress.cards == ["hh-021", "hh-041"], "cards sorted and unique")
        for step in 0...4 {
            #expect(progress.setTutorialStep(step).tutorialStep == step)
        }
        #expect(Progress.fresh.tutorialStep == 0)
        #expect(Progress.fresh.solved.isEmpty && Progress.fresh.unaided.isEmpty && Progress.fresh.cards.isEmpty)
    }

    // MARK: Canonical bytes and digests (SC-R03G0107-007)

    @Test func canonicalBytesAndDigests() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(Progress.schema == 1)
        #expect(Progress.maxBytes == 16_384)
        let freshText: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        #expect(Progress.fresh.encoded() == Data(freshText.utf8), "the fresh progress's canonical bytes")
        var digests: [String] = []
        for index in 0..<fixture.progresses.count {
            let spec: ProgressSpec = fixture.progresses[index]
            let bytes: Data = Data(spec.canonical.utf8)
            switch Self.decoded(bytes) {
            case .failure(let error):
                Issue.record("\(spec.name) refused: \(error)")
                digests.append("")
            case .success(let progress):
                #expect(progress.encoded() == bytes, "\(spec.name) re-encodes byte for byte")
                let hex: String = progress.digest
                #expect(hex == StableHash.sha256Hex(Array(bytes)), "\(spec.name) digest is the SHA-256 of the bytes")
                #expect(hex.count == 64)
                if spec.digest.isEmpty {
                    print("PROBE progress-digest \(index) \(hex)")
                } else {
                    #expect(hex == spec.digest, "\(spec.name) pinned digest")
                }
                digests.append(hex)
            }
        }
        let combined: String = StableHash.sha256Hex(Array(digests.joined(separator: "\n").utf8))
        print("PROBE progress-digest \(combined)")
        #expect(fixture.progresses[0].canonical == freshText, "fixture progress 0 is the fresh progress")
    }

    @Test func operationsBuildTheCanonicalFixtureProgresses() throws {
        let fixture: Fixture = try Self.fixture.get()
        // "first-solve": hh-001 opened and solved unaided, tutorial at step 2.
        var first: Progress = Self.openAndSolve(Progress.fresh, "hh-001", unaided: true) ?? Progress.fresh
        first = first.setTutorialStep(2)
        #expect(first.encoded() == Data(fixture.progresses[1].canonical.utf8), "first-solve")
        // "chain-1-5": hh-001 … hh-005 solved (hh-002 and hh-004 unaided), hh-006 opened, tutorial finished.
        var chain: Progress = Progress.fresh
        for n in 1...5 {
            chain = Self.openAndSolve(chain, Self.id(n), unaided: n == 2 || n == 4) ?? chain
        }
        switch chain.open("hh-006") {
        case .success(let opened): chain = opened
        case .failure(let refusal): Issue.record("hh-006 refused: \(refusal)")
        }
        chain = chain.setTutorialStep(4)
        #expect(chain.encoded() == Data(fixture.progresses[2].canonical.utf8), "chain-1-5")
        // "band1-skip-card": hh-001 … hh-010 and hh-021 (unaided), its card seen.
        var skip: Progress = Progress.fresh
        for n in 1...10 { skip = Self.openAndSolve(skip, Self.id(n), unaided: false) ?? skip }
        skip = Self.openAndSolve(skip, "hh-021", unaided: true) ?? skip
        skip = skip.markCardSeen("hh-021").setTutorialStep(4)
        #expect(skip.encoded() == Data(fixture.progresses[3].canonical.utf8), "band1-skip-card")
    }

    // MARK: Refusals (SC-R03G0107-007)

    @Test func malformedFixturesAreRefusedWithTheirErrors() throws {
        let fixture: Fixture = try Self.fixture.get()
        for spec in fixture.malformed {
            guard let expected = Self.expectedError(spec) else {
                Issue.record("unknown error name \(spec.error)")
                continue
            }
            switch Self.decoded(Data(spec.input.utf8)) {
            case .success: Issue.record("\(spec.error) input accepted")
            case .failure(let error): #expect(error == expected, "\(spec.error) \(spec.value)")
            }
        }
    }

    @Test func otherDecodeRules() {
        let cases: [(String, HelixProgressError)] = [
            ("{\"cards\":[\"hh-023\"],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0,\"unaided\":[]}",
             .cardNotAuthored("hh-023")),
            ("{\"cards\":[],\"last\":\"hh-101\",\"schema\":1,\"solved\":[],\"tutorialStep\":0,\"unaided\":[]}",
             .unknownLevel("hh-101")),
            ("{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":-1,\"unaided\":[]}",
             .tutorialStep(-1)),
            ("not json", .damaged),
            ("[]", .damaged),
            ("{}", .damaged),
        ]
        for (input, expected) in cases {
            switch Self.decoded(Data(input.utf8)) {
            case .success: Issue.record("accepted: \(input)")
            case .failure(let error): #expect(error == expected, "\(input)")
            }
        }
        // An input over 16 KiB is refused even when it is otherwise a valid progress padded with spaces.
        var large: Data = Progress.fresh.encoded()
        large.append(Data(repeating: 0x20, count: Progress.maxBytes + 1 - large.count))
        #expect(large.count == Progress.maxBytes + 1)
        switch Self.decoded(large) {
        case .success: Issue.record("an input of \(large.count) bytes was accepted")
        case .failure(let error): #expect(error == .tooLarge)
        }
        // The largest canonical progress stays far below the limit and under the 4 KB memory guardrail.
        var all: Progress = Progress.fresh
        for n in 1...100 { all = all.recordSolve(Self.id(n), unaided: true) }
        for id in ["hh-021", "hh-022", "hh-041", "hh-042", "hh-061", "hh-062", "hh-081", "hh-082"] {
            all = all.markCardSeen(id)
        }
        #expect(all.encoded().count < 4_096)
        #expect(Self.decoded(all.encoded()) == .success(all))
    }

    // MARK: Level list (FR-R03G0107-004)

    @Test func levelListBandsLabelsAndAllSolved() throws {
        var progress: Progress = Progress.fresh
        for n in 1...23 { progress = progress.recordSolve(Self.id(n), unaided: n == 23) }
        let list: HelixLevelList = HelixLevelList(progress: progress)
        #expect(list.entries.count == 100)
        #expect(list.bands.count == 5)
        for band in 0..<list.bands.count {
            #expect(list.bands[band].count == 20, "band \(band + 1)")
            for index in 0..<list.bands[band].count {
                let entry: HelixLevelEntry = list.bands[band][index]
                #expect(entry.band == band + 1)
                #expect(entry.number == band * 20 + index + 1)
                #expect(entry.id == Self.id(entry.number))
            }
        }
        for index in 0..<list.entries.count { #expect(list.entries[index].number == index + 1) }
        #expect(list.entries[22].accessibilityLabel == "Level 23, band 2, solved, unaided")
        #expect(list.entries[21].accessibilityLabel == "Level 22, band 2, solved")
        #expect(list.entries[23].accessibilityLabel == "Level 24, band 2, open")
        #expect(list.entries[24].accessibilityLabel == "Level 25, band 2, locked")
        #expect(!list.allSolved)
        #expect(!HelixLevelList(progress: Progress.fresh).allSolved)

        let fixture: Fixture = try Self.fixture.get()
        guard let last = fixture.progresses.last else { return }
        switch Self.decoded(Data(last.canonical.utf8)) {
        case .failure(let error):
            Issue.record("all-100 refused: \(error)")
        case .success(let everything):
            let full: HelixLevelList = HelixLevelList(progress: everything)
            #expect(full.allSolved)
            for entry in full.entries { #expect(entry.state == .solved, "\(entry.id)") }
            for n in 1...100 { #expect(everything.isOpen(n), "level \(n) open when all are solved") }
        }
    }
}
