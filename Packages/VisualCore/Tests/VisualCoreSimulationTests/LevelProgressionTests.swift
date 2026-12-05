// LevelProgressionTests — feature R03-G02-07 T-R03G0207-003 (agent B) (FR-R03G0207-002 … 004; clarification
// "shared error and reason codes"; research D1, D4; data-model §Shared (VisualCoreSimulation); contract
// specs/r03-g02-07-onboarding-progression-and-accessib/contracts/guide.md §VisualCoreSimulation). The shared level
// progression of VisualCoreSimulation, driven through a private test rules type (prefix "tt-", 40 levels, bands of 10,
// opening 5, 3 tutorial steps, 2 idea cards) so that nothing here is Helix's or Ripple's:
// - the opening rule over every prefix of 4 solve sequences against a reference written here; every locked level
//   refuses with `locked(previous:)` or `lockedBand(previous:band:)`; the refusal texts ("Locked: solve level k
//   first.", "Locked: solve level k or 5 levels of band b." through `text(bandOpening:)`, the 10-level `text`, "No
//   such level.");
// - the canonical bytes (sorted keys, no spaces, sorted lists, `null` last), built by operations and by decode, and the
//   digest as the SHA-256 of exactly those bytes;
// - the decode refusals in the order of data-model (size, JSON, schema, keys, types, solved, unaided, cards, step,
//   last), each order step checked with an input that also breaks a later rule; `tooLarge` at 16,385 bytes;
// - `unaided` ⊆ `solved`, the sets only grow; the id and number functions reject foreign ids;
// - `LevelList` entries, 4 bands of 10, labels ("Level 23, band 3, solved, unaided"), `allSolved`, the header;
// - `HintLadder`: 0 → 1 → 2 → 3 (stays 3), `aided` set at 3, `reset()` → level 0 with `aided` kept.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation

/// The rules of the test progression: "tt-001" … "tt-040", 4 bands of 10, 5 solved levels open the next band.
private enum TestRules: LevelProgressRules {
    static var idPrefix: String { "tt-" }
    static var levelCount: Int { 40 }
    static var perBand: Int { 10 }
    static var bandOpening: Int { 5 }
    static var finishedStep: Int { 3 }
    static var cardIDs: [String] { ["tt-011", "tt-021"] }
    static var reasonCode: String { "test.progress" }
    static var completeHeader: String { "All done" }
}

@Suite struct LevelProgressionTests {

    /// R03-G05-07: the idea card the five round-three tutorials share — shown once per card level, only when enabled.
    @Test func ideaCardShowsEachCardNoteOnce() {
        let notes: [String: String] = ["tt-011": "Note eleven.", "tt-021": "Note twenty-one.", "tt-012": "Not a card."]
        let fresh: Progress = Progress.fresh
        #expect(fresh.ideaCard(levelID: "tt-011", notes: notes, enabled: true) == "Note eleven.")
        #expect(fresh.ideaCard(levelID: "tt-021", notes: notes, enabled: true) == "Note twenty-one.")
        #expect(fresh.ideaCard(levelID: "tt-011", notes: notes, enabled: false) == nil)
        #expect(fresh.ideaCard(levelID: "tt-012", notes: notes, enabled: true) == nil)
        #expect(fresh.ideaCard(levelID: "tt-011", notes: [:], enabled: true) == nil)
        let seen: Progress = fresh.markCardSeen("tt-011")
        #expect(seen.ideaCard(levelID: "tt-011", notes: notes, enabled: true) == nil)
        #expect(seen.ideaCard(levelID: "tt-021", notes: notes, enabled: true) == "Note twenty-one.")
    }
    fileprivate typealias Progress = LevelProgress<TestRules>
    fileprivate typealias List = LevelList<TestRules>

    // MARK: Helpers

    /// The id of level `number`: "tt-" and three digits (written here, not taken from the code under test).
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "tt-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The number of a level id "tt-NNN".
    static func number(_ id: String) -> Int {
        Int(id.dropFirst(3)) ?? -1
    }

    /// The reference opening rule: n = 1, or n − 1 solved, or n = 10b + 1 (b ≥ 1) with at least 5 solved levels in
    /// band b (levels 10(b − 1) + 1 … 10b).
    static func referenceOpen(_ solved: Set<Int>) -> [Int] {
        var open: [Int] = []
        for n in 1...40 {
            if n == 1 || solved.contains(n - 1) {
                open.append(n)
                continue
            }
            if (n - 1) % 10 == 0 {
                let band: Int = (n - 1) / 10
                var count: Int = 0
                for k in (10 * (band - 1) + 1)...(10 * band) where solved.contains(k) { count += 1 }
                if count >= 5 { open.append(n) }
            }
        }
        return open
    }

    /// The decode of `data` as a result.
    fileprivate static func decoded(_ data: Data) -> Result<Progress, LevelProgressError> {
        do {
            return .success(try Progress.decode(data))
        } catch {
            return .failure(error)
        }
    }

    /// The decode of the UTF-8 text `text`.
    fileprivate static func decoded(_ text: String) -> Result<Progress, LevelProgressError> {
        decoded(Data(text.utf8))
    }

    /// A stored form of the given fields (values are JSON fragments, written verbatim, keys in canonical order).
    static func stored(cards: String = "[]", last: String = "null", schema: String = "1", solved: String = "[]",
                       step: String = "0", unaided: String = "[]") -> String {
        "{\"cards\":" + cards + ",\"last\":" + last + ",\"schema\":" + schema + ",\"solved\":" + solved
            + ",\"tutorialStep\":" + step + ",\"unaided\":" + unaided + "}"
    }

    /// Opens `id` (which must open) and records its solve.
    fileprivate static func openAndSolve(_ progress: Progress, _ id: String, unaided: Bool) -> Progress? {
        switch progress.open(id) {
        case .success(let opened):
            #expect(opened.last == id, "open(\(id)) sets last")
            return opened.recordSolve(id, unaided: unaided)
        case .failure(let refusal):
            Issue.record("open(\(id)) refused: \(refusal)")
            return nil
        }
    }

    /// The four solve sequences (level numbers in order): straight through band 1, a band skip after 5 levels, two
    /// band skips, and every level in order.
    static func sequences() -> [(name: String, solves: [Int])] {
        var all: [Int] = []
        for n in 1...40 { all.append(n) }
        return [
            ("band-1", [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]),
            ("skip-after-5", [1, 2, 3, 4, 5, 11, 12]),
            ("two-skips", [1, 2, 3, 4, 5, 11, 12, 13, 14, 15, 21]),
            ("all-40", all),
        ]
    }

    // MARK: Rules and ids

    @Test func rulesAndStaticsHold() {
        #expect(Progress.schema == 1)
        #expect(Progress.maxBytes == 16_384)
        #expect(TestRules.reasonCode == "test.progress")
        #expect(List.completeHeader == "All done")
        #expect(Progress.id(of: 1) == "tt-001")
        #expect(Progress.id(of: 7) == "tt-007")
        #expect(Progress.id(of: 23) == "tt-023")
        #expect(Progress.id(of: 40) == "tt-040")
        for n in 1...40 {
            #expect(Progress.number(of: Self.id(n)) == n, "number of \(Self.id(n))")
            #expect(Progress.id(of: n) == Self.id(n))
            #expect(Progress.band(of: n) == (n - 1) / 10 + 1, "band of \(n)")
        }
        let foreign: [String] = ["tt-041", "tt-00", "tt-0001", "xx-001", "tt-000", "TT-001", "tt-01a", " tt-001", ""]
        for id in foreign {
            #expect(Progress.number(of: id) == nil, "number(of: \"\(id)\") is nil")
        }
        #expect(!Progress.fresh.isOpen(0))
        #expect(!Progress.fresh.isOpen(41))
        #expect(!Progress.fresh.isOpen(-1))
    }

    // MARK: Opening rule

    @Test func openingRuleHoldsOverEveryPrefixOfTheSequences() {
        for sequence in Self.sequences() {
            var progress: Progress = Progress.fresh
            var solved: Set<Int> = []
            for prefix in 0...sequence.solves.count {
                if prefix > 0 {
                    let n: Int = sequence.solves[prefix - 1]
                    guard let next = Self.openAndSolve(progress, Self.id(n), unaided: n % 3 == 0) else { break }
                    progress = next
                    solved.insert(n)
                }
                let reference: [Int] = Self.referenceOpen(solved)
                var open: [Int] = []
                for n in 1...40 where progress.isOpen(n) { open.append(n) }
                #expect(open == reference, "\(sequence.name) after \(prefix)")
                // Every level the rule keeps locked refuses, with the previous level and, for a band opener, the band;
                // nothing changes.
                for n in 1...40 where !progress.isOpen(n) {
                    switch progress.open(Self.id(n)) {
                    case .success:
                        Issue.record("\(sequence.name) after \(prefix): locked level \(n) opened")
                    case .failure(let refusal):
                        if n > 1 && (n - 1) % 10 == 0 {
                            #expect(refusal == .lockedBand(previous: n - 1, band: (n - 1) / 10),
                                    "\(sequence.name) \(n)")
                        } else {
                            #expect(refusal == .locked(previous: n - 1), "\(sequence.name) \(n)")
                        }
                    }
                }
            }
            var expectedSolved: [String] = []
            var expectedUnaided: [String] = []
            for n in sequence.solves.sorted() {
                expectedSolved.append(Self.id(n))
                if n % 3 == 0 { expectedUnaided.append(Self.id(n)) }
            }
            #expect(progress.solved == expectedSolved, "\(sequence.name) solved")
            #expect(progress.unaided == expectedUnaided, "\(sequence.name) unaided")
        }
    }

    @Test func bandOpenerNeedsFiveLevelsOfTheBand() {
        var progress: Progress = Progress.fresh
        for n in 1...4 { progress = progress.recordSolve(Self.id(n), unaided: false) }
        #expect(!progress.isOpen(11), "4 levels of band 1 do not open level 11")
        #expect(progress.open("tt-011") == .failure(.lockedBand(previous: 10, band: 1)))
        progress = progress.recordSolve("tt-005", unaided: false)
        #expect(progress.isOpen(11), "5 levels of band 1 open level 11")
        #expect(!progress.isOpen(21), "band 2 has nothing solved")
        // Five levels of band 1 solved out of order (none consecutive with 10) also open level 11.
        var scattered: Progress = Progress.fresh
        for n in [1, 3, 5, 7, 9] { scattered = scattered.recordSolve(Self.id(n), unaided: false) }
        #expect(scattered.isOpen(11))
        #expect(scattered.isOpen(4), "level 4 opens after level 3")
        #expect(scattered.isOpen(10), "level 10 opens after level 9")
        #expect(scattered.isOpen(6), "level 6 opens after level 5")
        #expect(scattered.isOpen(2), "level 2 opens after level 1")
        #expect(!scattered.isOpen(12), "level 12 stays locked: level 11 is not solved")
    }

    @Test func refusalsCarryTheirTexts() {
        let fresh: Progress = Progress.fresh
        #expect(fresh.isOpen(1))
        #expect(!fresh.isOpen(2))
        switch fresh.open("tt-002") {
        case .success: Issue.record("tt-002 opened on a fresh progress")
        case .failure(let refusal):
            #expect(refusal == .locked(previous: 1))
            #expect(refusal.text == "Locked: solve level 1 first.")
            #expect(refusal.text(bandOpening: 5) == "Locked: solve level 1 first.")
        }
        switch fresh.open("tt-011") {
        case .success: Issue.record("tt-011 opened on a fresh progress")
        case .failure(let refusal):
            #expect(refusal == .lockedBand(previous: 10, band: 1))
            #expect(refusal.text(bandOpening: 5) == "Locked: solve level 10 or 5 levels of band 1.")
            #expect(refusal.text == "Locked: solve level 10 or 10 levels of band 1.")
        }
        switch fresh.open("tt-031") {
        case .success: Issue.record("tt-031 opened on a fresh progress")
        case .failure(let refusal):
            #expect(refusal == .lockedBand(previous: 30, band: 3))
            #expect(refusal.text(bandOpening: 5) == "Locked: solve level 30 or 5 levels of band 3.")
        }
        let unknownIDs: [String] = ["tt-041", "tt-000", "tt-00", "tt-0001", "xx-001", "level-1", ""]
        for unknown in unknownIDs {
            switch fresh.open(unknown) {
            case .success: Issue.record("\(unknown) opened")
            case .failure(let refusal):
                #expect(refusal == .unknownLevel(unknown))
                #expect(refusal.text == "No such level.")
                #expect(refusal.text(bandOpening: 5) == "No such level.")
            }
        }
        // A refusal changes nothing.
        #expect(fresh == Progress.fresh)
        #expect(fresh.last == nil)
        // A solved level opens again and keeps its solved mark.
        let once: Progress = Self.openAndSolve(fresh, "tt-001", unaided: true) ?? fresh
        switch once.open("tt-001") {
        case .success(let again):
            #expect(again.solved == ["tt-001"])
            #expect(again.unaided == ["tt-001"])
            #expect(again.last == "tt-001")
        case .failure(let refusal):
            Issue.record("solved tt-001 refused: \(refusal)")
        }
    }

    // MARK: Growth rules

    @Test func solvedAndUnaidedOnlyGrowAndCardsAndStepAreChecked() {
        var progress: Progress = Progress.fresh
        progress = progress.recordSolve("tt-001", unaided: true)
        progress = progress.recordSolve("tt-001", unaided: false)
        #expect(progress.solved == ["tt-001"], "a second solve adds nothing")
        #expect(progress.unaided == ["tt-001"], "an aided re-solve keeps the unaided mark")
        progress = progress.recordSolve("tt-002", unaided: false)
        progress = progress.recordSolve("tt-002", unaided: true)
        #expect(progress.solved == ["tt-001", "tt-002"])
        #expect(progress.unaided == ["tt-001", "tt-002"], "an unaided re-solve adds the mark")
        let before: Progress = progress
        #expect(progress.recordSolve("tt-041", unaided: true) == before, "a foreign id changes nothing")
        #expect(progress.recordSolve("xx-001", unaided: true) == before, "a foreign prefix changes nothing")
        progress = progress.markCardSeen("tt-021")
        progress = progress.markCardSeen("tt-011")
        progress = progress.markCardSeen("tt-021")
        #expect(progress.cards == ["tt-011", "tt-021"], "cards sorted and unique")
        #expect(progress.markCardSeen("tt-012") == progress, "a level without a card changes nothing")
        for step in 0...3 {
            #expect(progress.setTutorialStep(step).tutorialStep == step)
        }
        #expect(progress.setTutorialStep(4) == progress, "a step past finishedStep changes nothing")
        #expect(progress.setTutorialStep(-1) == progress, "a negative step changes nothing")
        // unaided ⊆ solved after every operation.
        for id in progress.unaided { #expect(progress.solved.contains(id), "\(id) unaided but not solved") }
        #expect(Progress.fresh.tutorialStep == 0)
        #expect(Progress.fresh.solved.isEmpty && Progress.fresh.unaided.isEmpty && Progress.fresh.cards.isEmpty)
        #expect(Progress.fresh.last == nil)
    }

    // MARK: Canonical bytes and digest

    @Test func canonicalBytesAndDigest() {
        let freshText: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        #expect(Progress.fresh.encoded() == Data(freshText.utf8), "the fresh progress's canonical bytes")
        #expect(Self.stored() == freshText, "the helper writes the canonical form")
        #expect(Progress.fresh.digest == StableHash.sha256Hex(Array(Data(freshText.utf8))))
        #expect(Progress.fresh.digest.count == 64)

        // Built by operations, in an order that is not sorted.
        var built: Progress = Progress.fresh
        for n in 1...3 { built = Self.openAndSolve(built, Self.id(n), unaided: n != 2) ?? built }
        built = built.markCardSeen("tt-021").markCardSeen("tt-011").setTutorialStep(3)
        switch built.open("tt-002") {
        case .success(let opened): built = opened
        case .failure(let refusal): Issue.record("tt-002 refused: \(refusal)")
        }
        let builtText: String = "{\"cards\":[\"tt-011\",\"tt-021\"],\"last\":\"tt-002\",\"schema\":1,"
            + "\"solved\":[\"tt-001\",\"tt-002\",\"tt-003\"],\"tutorialStep\":3,\"unaided\":[\"tt-001\",\"tt-003\"]}"
        #expect(built.encoded() == Data(builtText.utf8), "operations give the canonical bytes")
        #expect(built.digest == StableHash.sha256Hex(Array(Data(builtText.utf8))))
        #expect(built.digest != Progress.fresh.digest)

        // Decoded from the canonical bytes: equal value, byte-for-byte re-encoding.
        #expect(Self.decoded(builtText) == .success(built))
        #expect(Self.decoded(freshText) == .success(Progress.fresh))

        // Unique but unsorted lists are accepted and sorted, so the value re-encodes canonically.
        let unsorted: String = Self.stored(cards: "[\"tt-021\",\"tt-011\"]", last: "\"tt-002\"",
                                           solved: "[\"tt-003\",\"tt-001\",\"tt-002\"]", step: "3",
                                           unaided: "[\"tt-003\",\"tt-001\"]")
        switch Self.decoded(unsorted) {
        case .success(let progress): #expect(progress.encoded() == Data(builtText.utf8), "sorted on decode")
        case .failure(let error): Issue.record("unsorted lists refused: \(error)")
        }
    }

    // MARK: Decode refusals in order (data-model)

    @Test func decodeRefusesInTheDataModelOrder() {
        let extraKey: String = "{\"cards\":[],\"extra\":0,\"last\":null,\"schema\":1,\"solved\":[],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let cases: [(name: String, input: String, error: LevelProgressError)] = [
            // JSON before schema.
            ("not json", "not json", .damaged),
            ("array", "[]", .damaged),
            ("empty object", "{}", .damaged),
            ("schema string", Self.stored(schema: "\"1\""), .damaged),
            ("schema bool", Self.stored(schema: "true"), .damaged),
            ("schema fraction", Self.stored(schema: "1.5"), .damaged),
            // Schema before keys and before every later rule.
            ("schema 2 alone", "{\"schema\":2}", .schema(2)),
            ("schema 2 over unknown", Self.stored(schema: "2", solved: "[\"tt-041\"]"), .schema(2)),
            // Keys and types before the lists.
            ("missing key", "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0}", .damaged),
            ("extra key", extraKey, .damaged),
            ("solved not strings", Self.stored(solved: "[1]"), .damaged),
            ("cards not a list", Self.stored(cards: "\"tt-011\"", solved: "[\"tt-041\"]"), .damaged),
            ("step string", Self.stored(solved: "[\"tt-041\"]", step: "\"1\""), .damaged),
            ("step fraction", Self.stored(step: "1.5"), .damaged),
            ("last number", Self.stored(last: "5", solved: "[\"tt-041\"]"), .damaged),
            // Solved: unknown id, then duplicate; both before unaided.
            ("solved unknown", Self.stored(solved: "[\"tt-041\"]", unaided: "[\"tt-099\"]"), .unknownLevel("tt-041")),
            ("solved foreign", Self.stored(solved: "[\"xx-001\"]"), .unknownLevel("xx-001")),
            ("solved duplicate", Self.stored(solved: "[\"tt-001\",\"tt-001\"]", unaided: "[\"tt-041\"]"),
             .duplicate("tt-001")),
            // Unaided: unknown, duplicate, not solved; all before cards.
            ("unaided unknown", Self.stored(cards: "[\"tt-012\"]", unaided: "[\"tt-041\"]"),
             .unknownLevel("tt-041")),
            ("unaided duplicate", Self.stored(unaided: "[\"tt-002\",\"tt-002\"]"), .duplicate("tt-002")),
            ("unaided not solved", Self.stored(cards: "[\"tt-012\"]", solved: "[\"tt-001\"]",
                                               unaided: "[\"tt-002\"]"), .unaidedNotSolved("tt-002")),
            // Cards: not authored, duplicate; both before the step.
            ("card not authored", Self.stored(cards: "[\"tt-012\"]", step: "9"), .cardNotAuthored("tt-012")),
            ("card foreign", Self.stored(cards: "[\"tt-041\"]"), .cardNotAuthored("tt-041")),
            ("card duplicate", Self.stored(cards: "[\"tt-011\",\"tt-011\"]", step: "9"), .duplicate("tt-011")),
            // Step before last.
            ("step 4", Self.stored(last: "\"tt-041\"", step: "4"), .tutorialStep(4)),
            ("step -1", Self.stored(step: "-1"), .tutorialStep(-1)),
            // Last.
            ("last unknown", Self.stored(last: "\"tt-041\""), .unknownLevel("tt-041")),
            ("last foreign", Self.stored(last: "\"xx-001\""), .unknownLevel("xx-001")),
        ]
        for testCase in cases {
            switch Self.decoded(testCase.input) {
            case .success: Issue.record("\(testCase.name) accepted: \(testCase.input)")
            case .failure(let error): #expect(error == testCase.error, "\(testCase.name)")
            }
        }
        // Step 3 (finishedStep) and a last level that is not solved are valid.
        switch Self.decoded(Self.stored(last: "\"tt-040\"", step: "3")) {
        case .success(let progress):
            #expect(progress.tutorialStep == 3)
            #expect(progress.last == "tt-040")
        case .failure(let error): Issue.record("step 3 refused: \(error)")
        }
    }

    @Test func sizeIsCheckedFirst() {
        // 16,384 bytes: the canonical fresh form padded with spaces is accepted.
        var limit: Data = Progress.fresh.encoded()
        limit.append(Data(repeating: 0x20, count: Progress.maxBytes - limit.count))
        #expect(limit.count == 16_384)
        #expect(Self.decoded(limit) == .success(Progress.fresh))
        // 16,385 bytes: refused even though it is otherwise a valid progress.
        var large: Data = Progress.fresh.encoded()
        large.append(Data(repeating: 0x20, count: Progress.maxBytes + 1 - large.count))
        #expect(large.count == 16_385)
        #expect(Self.decoded(large) == .failure(.tooLarge))
        // Size before JSON: 16,385 bytes of garbage are tooLarge, not damaged.
        let garbage: Data = Data(repeating: 0x7A, count: 16_385)
        #expect(Self.decoded(garbage) == .failure(.tooLarge))
        // The largest canonical progress stays far below the limit and round-trips.
        var all: Progress = Progress.fresh
        for n in 1...40 { all = all.recordSolve(Self.id(n), unaided: true) }
        all = all.markCardSeen("tt-011").markCardSeen("tt-021").setTutorialStep(3)
        #expect(all.encoded().count < 4_096)
        #expect(Self.decoded(all.encoded()) == .success(all))
    }

    // MARK: Level list

    @Test func levelListBandsLabelsAndAllSolved() {
        var progress: Progress = Progress.fresh
        for n in 1...23 { progress = progress.recordSolve(Self.id(n), unaided: n == 23) }
        let list: List = List(progress: progress)
        #expect(list.entries.count == 40)
        #expect(list.bands.count == 4)
        for band in 0..<list.bands.count {
            #expect(list.bands[band].count == 10, "band \(band + 1)")
            for index in 0..<list.bands[band].count {
                let entry: LevelListEntry = list.bands[band][index]
                #expect(entry.band == band + 1)
                #expect(entry.number == band * 10 + index + 1)
                #expect(entry.id == Self.id(entry.number))
            }
        }
        for index in 0..<list.entries.count {
            let entry: LevelListEntry = list.entries[index]
            #expect(entry.number == index + 1)
            if progress.solved.contains(entry.id) {
                #expect(entry.state == .solved, "\(entry.id)")
            } else if progress.isOpen(entry.number) {
                #expect(entry.state == .open, "\(entry.id)")
            } else {
                #expect(entry.state == .locked, "\(entry.id)")
            }
            #expect(entry.unaided == progress.unaided.contains(entry.id), "\(entry.id)")
        }
        #expect(list.entries[22].accessibilityLabel == "Level 23, band 3, solved, unaided")
        #expect(list.entries[21].accessibilityLabel == "Level 22, band 3, solved")
        #expect(list.entries[23].accessibilityLabel == "Level 24, band 3, open")
        #expect(list.entries[24].accessibilityLabel == "Level 25, band 3, locked")
        #expect(list.entries[30].accessibilityLabel == "Level 31, band 4, locked", "3 of band 3 do not open 31")
        #expect(list.entries[0].accessibilityLabel == "Level 1, band 1, solved")
        #expect(LevelState.locked.rawValue == "locked")
        #expect(LevelState.open.rawValue == "open")
        #expect(LevelState.solved.rawValue == "solved")
        #expect(!list.allSolved)

        let freshList: List = List(progress: Progress.fresh)
        #expect(!freshList.allSolved)
        #expect(freshList.entries[0].state == .open)
        #expect(freshList.entries[0].accessibilityLabel == "Level 1, band 1, open")
        for index in 1..<40 { #expect(freshList.entries[index].state == .locked, "fresh level \(index + 1)") }

        // All 40 solved, aided: every entry solved, no unaided suffix, allSolved true.
        var everything: Progress = Progress.fresh
        for n in 1...40 { everything = everything.recordSolve(Self.id(n), unaided: false) }
        let full: List = List(progress: everything)
        #expect(full.allSolved)
        for entry in full.entries {
            #expect(entry.state == .solved, "\(entry.id)")
            #expect(!entry.unaided)
        }
        #expect(full.entries[39].accessibilityLabel == "Level 40, band 4, solved")
        for n in 1...40 { #expect(everything.isOpen(n), "level \(n) open when all are solved") }
        // 39 of 40 is not all solved.
        var almost: Progress = Progress.fresh
        for n in 1...39 { almost = almost.recordSolve(Self.id(n), unaided: false) }
        #expect(!List(progress: almost).allSolved)
    }

    // MARK: Hint ladder (research D4)

    @Test func hintLadderClimbsHoldsAndResets() {
        #expect(HintLadder.maximumLevel == 3)
        let start: HintLadder = HintLadder()
        #expect(start.level == 0)
        #expect(!start.aided)
        let expected: [(level: Int, aided: Bool)] = [(1, false), (2, false), (3, true), (3, true), (3, true)]
        var ladder: HintLadder = start
        for index in 0..<expected.count {
            ladder = ladder.advanced()
            #expect(ladder.level == expected[index].level, "advance \(index + 1)")
            #expect(ladder.aided == expected[index].aided, "aided after advance \(index + 1)")
        }
        #expect(start == HintLadder(), "advancing returns a new value; the start is unchanged")
        let reset: HintLadder = ladder.reset()
        #expect(reset.level == 0)
        #expect(reset.aided, "reset keeps aided")
        let again: HintLadder = reset.advanced()
        #expect(again.level == 1)
        #expect(again.aided)
        // Reset before level 3: aided stays false.
        let early: HintLadder = HintLadder().advanced().advanced().reset()
        #expect(early.level == 0)
        #expect(!early.aided)
        #expect(early == HintLadder())
        #expect(HintLadder().reset() == HintLadder())
        // A new play is a new ladder.
        #expect(HintLadder() != reset)
    }
}
