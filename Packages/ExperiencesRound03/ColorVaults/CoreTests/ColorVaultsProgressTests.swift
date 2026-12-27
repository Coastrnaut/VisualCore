// ColorVaultsProgressTests — feature R03-G16-07 T-R03G1607-009 (agent B) (FR-R03G1607-003, 004, 011;
// SC-R03G1607-002, 007; US2 scenarios 1 … 6; contracts/core.md; data-model.md §Core values, §Progress fixture). The
// progress of Color Vaults is the shared `LevelProgress` with `VaultLevelRules`: the eight constants; the card levels
// against the curriculum's ideas; the opening rule after every prefix of the 6 solve sequences of
// `Fixtures/progress-fixtures.json`, against the pinned open sets and a reference rule written here; the canonical
// bytes of 6 progresses, reached by decoding and by operations, with their lengths and digests; 6 malformed inputs
// with their typed errors; the level list; the reasons of locked and unknown levels.
//
// Digest pins: `PROBE cv-progress-digest <name> <hex>` is always printed. A fixture "sha256" of 64 zeros is unpinned:
// the computed digest is then only checked for its form, and the lead pins it after two agreeing host runs.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

@Suite struct ColorVaultsProgressTests {
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    /// The digest field of a progress that is not pinned yet.
    static let unpinned: String = String(repeating: "0", count: 64)
    /// The 8 idea-card levels (FR-R03G1607-002).
    static let cardIDs: [String] = ["cv-021", "cv-022", "cv-041", "cv-042", "cv-061", "cv-062", "cv-081", "cv-082"]

    // MARK: Fixture

    /// The progress fixture, schema 1.
    struct Fixture: Decodable, Sendable {
        let schema: Int
        let sequences: [SequenceSpec]
        let progresses: [ProgressSpec]
        let malformed: [MalformedSpec]
    }

    /// One solve sequence: ids opened then solved in order, and what the rule gives.
    struct SequenceSpec: Decodable, Sendable {
        let name: String
        let solves: [String]
        /// The unaided flag of each solve (absent: every solve aided).
        let unaided: [Bool]?
        let checks: [Check]
        let solved: [String]
        let unaidedSet: [String]
    }

    /// The pinned open level numbers after the first `after` solves.
    struct Check: Decodable, Sendable {
        let after: Int
        let open: [Int]
    }

    /// One valid progress: its canonical bytes and SHA-256 (64 zeros until pinned).
    struct ProgressSpec: Decodable, Sendable {
        let name: String
        let canonical: String
        let sha256: String
    }

    /// One malformed input and the error its decode must throw.
    struct MalformedSpec: Decodable, Sendable {
        let input: String
        let error: String
        let value: String
    }

    /// Loads Fixtures/progress-fixtures.json from the test bundle.
    static func fixture() throws -> Fixture {
        guard let url = Bundle.module.url(forResource: "progress-fixtures", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            throw FixtureError.missing("Fixtures/progress-fixtures.json")
        }
        return try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    }

    // MARK: Helpers

    /// The id of level `number`: "cv-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "cv-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The reference opening rule (FR-R03G1607-003): level 1; the level after a solved one; the first level of band
    /// b + 1 with 10 solved levels in band b.
    static func referenceOpen(_ solved: Set<Int>) -> [Int] {
        var open: Set<Int> = [1]
        var perBand: [Int] = [0, 0, 0, 0, 0]
        for level in solved {
            if level < 100 { open.insert(level + 1) }
            perBand[(level - 1) / 20] += 1
        }
        for band in 0..<4 where perBand[band] >= 10 { open.insert(20 * (band + 1) + 1) }
        return open.sorted()
    }

    /// The levels `progress` opens, ascending.
    static func openLevels(_ progress: VaultProgress) -> [Int] {
        var open: [Int] = []
        for level in 1...100 where progress.isOpen(level) { open.append(level) }
        return open
    }

    /// The decode of `data` as a result.
    static func decoded(_ data: Data) -> Result<VaultProgress, LevelProgressError> {
        do {
            return .success(try VaultProgress.decode(data))
        } catch {
            return .failure(error)
        }
    }

    /// The decoded fixture progress `name`.
    static func progress(_ name: String, in fixture: Fixture) throws -> VaultProgress {
        for spec in fixture.progresses where spec.name == name {
            return try VaultProgress.decode(Data(spec.canonical.utf8))
        }
        throw FixtureError.missing("progress \(name)")
    }

    /// `progress` with level `id` opened; a refusal is recorded as an issue.
    static func opened(_ progress: VaultProgress, _ id: String) -> VaultProgress {
        switch progress.open(id) {
        case .success(let next):
            #expect(next.last == id, "opening \(id) makes it the last level")
            return next
        case .failure(let refusal):
            Issue.record("\(id) refused: \(refusal)")
            return progress
        }
    }

    /// `progress` with the levels `numbers` opened and solved in order, unaided for those in `unaided`.
    static func solving(_ numbers: [Int], unaided: Set<Int>, from progress: VaultProgress) -> VaultProgress {
        var next: VaultProgress = progress
        for number in numbers {
            next = opened(next, id(number)).recordSolve(id(number), unaided: unaided.contains(number))
        }
        return next
    }

    /// The error a malformed fixture names, or nil for a name this test does not know.
    static func expectedError(_ spec: MalformedSpec) -> LevelProgressError? {
        switch spec.error {
        case "schema":
            guard let value = Int(spec.value) else { return nil }
            return .schema(value)
        case "unknownLevel": return .unknownLevel(spec.value)
        case "duplicate": return .duplicate(spec.value)
        case "unaidedNotSolved": return .unaidedNotSolved(spec.value)
        case "cardNotAuthored": return .cardNotAuthored(spec.value)
        case "tutorialStep":
            guard let value = Int(spec.value) else { return nil }
            return .tutorialStep(value)
        default: return nil
        }
    }

    // MARK: Rules

    @Test func rulesCarryVaultValues() {
        #expect(VaultLevelRules.idPrefix == "cv-")
        #expect(VaultLevelRules.levelCount == 100)
        #expect(VaultLevelRules.perBand == 20)
        #expect(VaultLevelRules.bandOpening == 10)
        #expect(VaultLevelRules.finishedStep == 4)
        #expect(VaultLevelRules.cardIDs == Self.cardIDs)
        #expect(VaultLevelRules.reasonCode == "r3-g16.progress")
        #expect(VaultLevelRules.completeHeader == "Every vault is open")
        // The typealiases carry these rules.
        #expect(VaultProgress.id(of: 42) == "cv-042")
        #expect(VaultProgress.number(of: "cv-100") == 100)
        #expect(VaultProgress.number(of: "pw-001") == nil)
        #expect(VaultLevelList.completeHeader == "Every vault is open")
    }

    /// The spec's lesson table shows eight ideas by card and leaves `hue` and `wrap` to the tutorial steps.
    @Test func cardIDsAreTheIdeaLevels() throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        var cardLevels: [String] = []
        var cardIdeas: [VaultIdea] = []
        var stepLevels: [String] = []
        for index in 0..<curriculum.entries.count {
            let entry: VaultCurriculumEntry = curriculum.entries[index]
            #expect(entry.level.id == Self.id(index + 1), "the catalog holds the ids of the rules in order")
            guard let idea = entry.idea else { continue }
            if idea == .hue || idea == .wrap {
                stepLevels.append(entry.level.id)
            } else {
                cardLevels.append(entry.level.id)
                cardIdeas.append(idea)
            }
        }
        let ideas: [VaultIdea] = [.nest, .pinned, .pair, .shade, .clash, .leak, .trio, .crowd]
        #expect(curriculum.entries.count == VaultLevelRules.levelCount)
        #expect(VaultLevelRules.cardIDs == cardLevels)
        #expect(cardIdeas == ideas)
        #expect(stepLevels == ["cv-001", "cv-002"])
    }

    // MARK: Opening rule (SC-R03G1607-002)

    @Test func openingRuleHoldsOverEveryPrefix() throws {
        let fixture: Fixture = try Self.fixture()
        var names: [String] = []
        var prefixes: Int = 0
        for sequence in fixture.sequences {
            names.append(sequence.name)
            if let flags = sequence.unaided { try #require(flags.count == sequence.solves.count, "\(sequence.name)") }
            var pinned: [Int: [Int]] = [:]
            for check in sequence.checks { pinned[check.after] = check.open }
            var compared: Int = 0
            var progress: VaultProgress = VaultProgress.fresh
            var solved: Set<Int> = []
            for prefix in 0...sequence.solves.count {
                if prefix > 0 {
                    let id: String = sequence.solves[prefix - 1]
                    let number: Int = try #require(VaultProgress.number(of: id), "\(sequence.name): \(id)")
                    let unaided: Bool = sequence.unaided?[prefix - 1] ?? false
                    progress = Self.opened(progress, id).recordSolve(id, unaided: unaided)
                    solved.insert(number)
                }
                let open: [Int] = Self.openLevels(progress)
                #expect(open == Self.referenceOpen(solved), "\(sequence.name) after \(prefix)")
                if let expected = pinned[prefix] {
                    #expect(open == expected, "\(sequence.name) pinned after \(prefix)")
                    compared += 1
                }
                prefixes += 1
            }
            #expect(compared == sequence.checks.count, "\(sequence.name): every pinned open set was compared")
            #expect(progress.solved == sequence.solved, "\(sequence.name) solved")
            #expect(progress.unaided == sequence.unaidedSet, "\(sequence.name) unaided")
        }
        #expect(names == ["fresh", "chain-1-5", "band1-ten-skipping-020", "all-100", "band4-skip", "unaided-marks"])
        #expect(prefixes == 1 + 6 + 13 + 101 + 42 + 6)
        // Both sides of the band rule: 9 levels of band 1 keep level 21 shut, 10 open it.
        let nine: VaultProgress = Self.solving(Array(1...9), unaided: [], from: VaultProgress.fresh)
        #expect(!nine.isOpen(21))
        #expect(Self.solving([10], unaided: [], from: nine).isOpen(21))
        #expect(!nine.isOpen(0) && !nine.isOpen(101), "a number outside the catalog is never open")
    }

    // MARK: Canonical bytes and digests (SC-R03G1607-007)

    /// The six progresses reached by operations, in fixture order.
    static func builtProgresses() -> [VaultProgress] {
        let fresh: VaultProgress = VaultProgress.fresh
        let first: VaultProgress = solving([1], unaided: [1], from: fresh).setTutorialStep(2)
        let chainSolves: VaultProgress = solving(Array(1...5), unaided: [2, 4], from: fresh)
        let chain: VaultProgress = opened(chainSolves, "cv-006").setTutorialStep(4)
        let skipSolves: VaultProgress = solving(Array(1...10) + [21], unaided: [21], from: fresh)
        let skip: VaultProgress = skipSolves.markCardSeen("cv-021").setTutorialStep(4)
        var four: VaultProgress = fresh
        for band in 0..<4 { four = solving(Array((20 * band + 1)...(20 * band + 10)), unaided: [], from: four) }
        four = opened(four, "cv-081").setTutorialStep(4)
        // Cards seen out of order are stored sorted.
        for card in ["cv-081", "cv-021", "cv-061", "cv-041", "cv-021"] { four = four.markCardSeen(card) }
        var all: VaultProgress = solving(Array(1...100), unaided: Set(1...100), from: fresh).setTutorialStep(4)
        for card in cardIDs { all = all.markCardSeen(card) }
        return [fresh, first, chain, skip, four, all]
    }

    @Test func canonicalBytesAndDigests() throws {
        let fixture: Fixture = try Self.fixture()
        let names: [String] = ["fresh", "first-solve", "chain-1-5", "band1-skip-card", "band4-skip", "all-100"]
        let lengths: [Int] = [77, 97, 142, 195, 475, 1_950]
        let built: [VaultProgress] = Self.builtProgresses()
        let hexDigits: Set<Character> = Set("0123456789abcdef")
        #expect(fixture.schema == 1)
        #expect(VaultProgress.schema == 1)
        #expect(VaultProgress.maxBytes == 16_384)
        try #require(fixture.progresses.count == names.count)
        for index in 0..<names.count {
            let spec: ProgressSpec = fixture.progresses[index]
            #expect(spec.name == names[index])
            let bytes: Data = Data(spec.canonical.utf8)
            #expect(bytes.count == lengths[index], "\(spec.name) length")
            #expect(bytes.count <= 4_096, "\(spec.name) stays within 4 KB")
            let progress: VaultProgress = try VaultProgress.decode(bytes)
            #expect(progress.encoded() == bytes, "\(spec.name) encodes again byte for byte")
            #expect(built[index].encoded() == bytes, "\(spec.name) built by operations")
            #expect(built[index] == progress, "\(spec.name) decoded equals built")
            let hex: String = progress.digest
            print("PROBE cv-progress-digest \(spec.name) \(hex)")
            #expect(hex == StableHash.sha256Hex(Array(bytes)), "\(spec.name) digest is the SHA-256 of the bytes")
            #expect(hex.count == 64 && Set(hex).isSubset(of: hexDigits), "\(spec.name) digest form")
            if spec.sha256 != Self.unpinned { #expect(hex == spec.sha256, "\(spec.name) pinned digest") }
        }
        // The cap: a valid progress padded with spaces to one byte more is refused, at the cap it is read.
        let fresh: Data = VaultProgress.fresh.encoded()
        var padded: Data = fresh
        padded.append(Data(repeating: 0x20, count: VaultProgress.maxBytes - fresh.count))
        #expect(Self.decoded(padded) == .success(VaultProgress.fresh))
        padded.append(0x20)
        #expect(Self.decoded(padded) == .failure(.tooLarge))
    }

    @Test func malformedFixturesAreRefused() throws {
        let fixture: Fixture = try Self.fixture()
        var names: [String] = []
        var refused: Int = 0
        for spec in fixture.malformed {
            names.append(spec.error)
            let expected: LevelProgressError = try #require(Self.expectedError(spec), "known error \(spec.error)")
            switch Self.decoded(Data(spec.input.utf8)) {
            case .success:
                Issue.record("\(spec.error) input accepted")
            case .failure(let error):
                #expect(error == expected, "\(spec.error) \(spec.value)")
                if error == expected { refused += 1 }
            }
        }
        #expect(names == ["schema", "unknownLevel", "duplicate", "unaidedNotSolved", "cardNotAuthored",
                          "tutorialStep"])
        #expect(refused == 6)
    }

    // MARK: Level list (FR-R03G1607-004)

    @Test func listShowsBandsStatesAndLastLevel() throws {
        // Levels 1 … 36 solved, only level 23 of them unaided; level 37 opened last.
        let solved: VaultProgress = Self.solving(Array(1...36), unaided: [23], from: VaultProgress.fresh)
        let progress: VaultProgress = Self.opened(solved, "cv-037")
        let list: VaultLevelList = VaultLevelList(progress: progress)
        try #require(list.entries.count == 100)
        #expect(list.bands.count == 5)
        for band in 0..<list.bands.count {
            #expect(list.bands[band].count == 20, "band \(band + 1)")
            for index in 0..<list.bands[band].count {
                let entry: LevelListEntry = list.bands[band][index]
                let number: Int = 20 * band + index + 1
                #expect(entry.number == number && entry.band == band + 1 && entry.id == Self.id(number))
            }
        }
        for entry in list.entries {
            let state: LevelState
            if entry.number <= 36 {
                state = .solved
            } else if entry.number == 37 || entry.number == 41 {
                // 16 levels of band 2 are solved, so the first level of band 3 is open too.
                state = .open
            } else {
                state = .locked
            }
            #expect(entry.state == state, "\(entry.id)")
            #expect(entry.unaided == (entry.number == 23), "\(entry.id) unaided")
        }
        #expect(list.entries[22].accessibilityLabel == "Level 23, band 2, solved, unaided")
        #expect(list.entries[21].accessibilityLabel == "Level 22, band 2, solved")
        #expect(list.entries[36].accessibilityLabel == "Level 37, band 2, open")
        #expect(list.entries[37].accessibilityLabel == "Level 38, band 2, locked")
        #expect(!list.allSolved)

        // The list opens at the stored last level, which survives storing.
        let restored: VaultProgress = try VaultProgress.decode(progress.encoded())
        #expect(restored.last == "cv-037")
        #expect(VaultLevelList(progress: restored) == list)

        // A solved level opens again and keeps its marks; an aided solve later keeps the unaided mark.
        let again: VaultProgress = Self.opened(progress, "cv-023")
        #expect(again.last == "cv-023")
        #expect(again.solved == progress.solved && again.unaided == ["cv-023"])
        #expect(again.recordSolve("cv-023", unaided: false).unaided == ["cv-023"])

        // All solved: the complete header.
        let all: VaultProgress = try Self.progress("all-100", in: Self.fixture())
        let full: VaultLevelList = VaultLevelList(progress: all)
        #expect(full.allSolved)
        #expect(VaultLevelList.completeHeader == "Every vault is open")
        for entry in full.entries { #expect(entry.state == .solved && entry.unaided, "\(entry.id)") }
    }

    // MARK: Refusals (US2 scenario 4)

    /// Tries every level `progress` keeps locked: each gives its typed reason and sentence and changes nothing.
    /// Returns the number of locked levels.
    static func checkLocked(_ progress: VaultProgress, name: String) -> Int {
        let before: Data = progress.encoded()
        var locked: Int = 0
        for number in 1...100 where !progress.isOpen(number) {
            locked += 1
            let previous: Int = number - 1
            var expected: LevelOpenRefusal = .locked(previous: previous)
            var text: String = "Locked: solve level \(previous) first."
            if previous % 20 == 0 {
                expected = .lockedBand(previous: previous, band: previous / 20)
                text = "Locked: solve level \(previous) or 10 levels of band \(previous / 20)."
            }
            switch progress.open(id(number)) {
            case .success:
                Issue.record("\(name): locked level \(number) opened")
            case .failure(let refusal):
                #expect(refusal == expected, "\(name) level \(number)")
                #expect(refusal.text(bandOpening: VaultLevelRules.bandOpening) == text, "\(name) level \(number)")
            }
            #expect(progress.encoded() == before, "\(name): refusing level \(number) changes nothing")
        }
        return locked
    }

    @Test func lockedLevelsGiveTheirReason() {
        let fresh: VaultProgress = VaultProgress.fresh
        #expect(Self.checkLocked(fresh, name: "fresh") == 99)
        let some: VaultProgress = Self.solving(Array(1...10) + [21], unaided: [], from: fresh)
        // Open: 1 … 11, 21 and 22.
        #expect(Self.checkLocked(some, name: "band1-skip") == 87)
        // Two sentences written out.
        #expect(fresh.open("cv-002") == .failure(.locked(previous: 1)))
        #expect(LevelOpenRefusal.locked(previous: 1).text == "Locked: solve level 1 first.")
        #expect(fresh.open("cv-021") == .failure(.lockedBand(previous: 20, band: 1)))
        #expect(LevelOpenRefusal.lockedBand(previous: 20, band: 1).text
                == "Locked: solve level 20 or 10 levels of band 1.")
        let unknown: [String] = ["cv-000", "cv-101", "cv-1", "pw-001", ""]
        let before: Data = some.encoded()
        for id in unknown {
            #expect(some.open(id) == .failure(.unknownLevel(id)), "\(id)")
            #expect(LevelOpenRefusal.unknownLevel(id).text == "No such level.")
            #expect(some.encoded() == before)
        }
    }
}
