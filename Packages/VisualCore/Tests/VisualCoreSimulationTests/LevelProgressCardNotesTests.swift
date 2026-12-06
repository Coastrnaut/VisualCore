// LevelProgressCardNotesTests — feature R03-G06-07 T-R03G0607-004 (agent A) (research D2; contracts/guide.md §L2).
// The shared idea-card notes loader, driven through a private test rules type (prefix "cn-", 30 levels, card levels
// cn-003, cn-005, cn-012 and cn-025):
// - the keys are exactly the card ids whose catalog index exists and whose note is not nil;
// - a short catalog drops the cards past its end; an empty catalog gives `[:]`;
// - the values are the notes at `number(of:) − 1`.
// Explicit types, plain loops; no clock, no random source.
import Testing
import VisualCoreSimulation

/// The rules of the card-notes test progression: "cn-001" … "cn-030", 3 bands of 10, four card levels.
private enum CardNotesRules: LevelProgressRules {
    static var idPrefix: String { "cn-" }
    static var levelCount: Int { 30 }
    static var perBand: Int { 10 }
    static var bandOpening: Int { 5 }
    static var finishedStep: Int { 4 }
    static var cardIDs: [String] { ["cn-003", "cn-005", "cn-012", "cn-025"] }
    static var reasonCode: String { "test.cardnotes" }
    static var completeHeader: String { "Every card read" }
}

@Suite struct LevelProgressCardNotesTests {
    fileprivate typealias Progress = LevelProgress<CardNotesRules>

    /// A catalog of `count` entries whose entry i holds "Note i+1." (level i + 1's note), except the indices in
    /// `missing`, which hold nil.
    private static func catalog(count: Int, missing: Set<Int> = []) -> [String?] {
        var notes: [String?] = []
        for index in 0..<count {
            notes.append(missing.contains(index) ? nil : "Note \(index + 1).")
        }
        return notes
    }

    /// A full catalog gives every card its note at `number(of:) − 1`, and only the cards.
    @Test func fullCatalogGivesEveryCardItsNote() {
        let notes: [String: String] = Progress.cardNotes(catalogNotes: Self.catalog(count: 30))
        #expect(notes == ["cn-003": "Note 3.", "cn-005": "Note 5.", "cn-012": "Note 12.", "cn-025": "Note 25."])
        for id in CardNotesRules.cardIDs {
            let number: Int? = Progress.number(of: id)
            #expect(number != nil)
            if let number { #expect(notes[id] == "Note \(number).") }
        }
    }

    /// A card whose note is nil has no key; non-card notes never appear.
    @Test func nilNotesHaveNoKey() {
        let notes: [String: String] = Progress.cardNotes(catalogNotes: Self.catalog(count: 30, missing: [4, 24]))
        #expect(notes == ["cn-003": "Note 3.", "cn-012": "Note 12."])
        #expect(Set(notes.keys).isSubset(of: Set(CardNotesRules.cardIDs)))
    }

    /// A short catalog drops the cards past its end; the last index that exists still counts.
    @Test func shortCatalogDropsCardsPastItsEnd() {
        let twelve: [String: String] = Progress.cardNotes(catalogNotes: Self.catalog(count: 12))
        #expect(twelve == ["cn-003": "Note 3.", "cn-005": "Note 5.", "cn-012": "Note 12."])
        let eleven: [String: String] = Progress.cardNotes(catalogNotes: Self.catalog(count: 11))
        #expect(eleven == ["cn-003": "Note 3.", "cn-005": "Note 5."])
        let two: [String: String] = Progress.cardNotes(catalogNotes: Self.catalog(count: 2))
        #expect(two.isEmpty)
    }

    /// An empty catalog gives no notes.
    @Test func emptyCatalogGivesNoNotes() {
        #expect(Progress.cardNotes(catalogNotes: []) == [:])
    }
}
