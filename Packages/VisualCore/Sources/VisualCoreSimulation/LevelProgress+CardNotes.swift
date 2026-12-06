// LevelProgress+CardNotes — feature R03-G06-07 T-R03G0607-004 (agent A) (research D2; contracts/guide.md §L2). The
// idea-card notes loader that the five round-three tutorials each held as their own copy: the catalog note of every
// card level, by id, where entry n − 1 of the catalog belongs to level n. A game loads its curriculum, passes the
// entries' notes in catalog order and hands the result to ``LevelProgress/ideaCard(levelID:notes:enabled:)``; an
// unreadable catalog stays the game's case (it passes no notes and so shows no card). Pure; no clock, no random source.

extension LevelProgress {
    /// The idea-card notes by level id: for each id of `Rules.cardIDs`, the note `catalogNotes[number(of: id)! − 1]`
    /// when that index exists and the note is not nil. Card ids past the end of `catalogNotes` and cards without a
    /// note have no key, so no card is shown rather than a wrong one.
    ///
    /// Range: any notes array (empty gives `[:]`); keys ⊆ `Rules.cardIDs`. Cost: O(cards). Deterministic.
    public static func cardNotes(catalogNotes: [String?]) -> [String: String] {
        var notes: [String: String] = [:]
        for id in Rules.cardIDs {
            guard let number = Self.number(of: id), number - 1 < catalogNotes.count,
                  let note = catalogNotes[number - 1] else { continue }
            notes[id] = note
        }
        return notes
    }
}
