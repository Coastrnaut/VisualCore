// ColorVaultsCurriculum+Authored — feature R03-G16-03 T-R03G1603-015 (agent B) (spec "Authored recipes", "Ideas",
// band table; contracts/curriculum.md). The 10 authored teaching recipes of Color Vaults, the first 2 of each band in
// band order, which the standard manifest (`VaultCurriculumManifest.standard`) reads. Each is a fixed recipe: the
// parent of every chamber (−1 for the outer vault 0), the source hue, the filter start and width of every gate (0/0
// for chamber 0, start 0 for width 0), the pinned gates (sorted), the hidden target (one shift 0 … 11 per chamber,
// entry 0 equal to 0, pinned gates at their start), the target of every chamber (−1 none, 0 … 11 a hue, 12 dark), the
// start shifts, the band's slack, the idea it introduces and a teaching note of at most 80 characters.
//
// Every recipe uses only ideas introduced by its band or an earlier one (spec "Ideas"): band index 0 `hue`, `wrap`;
// 1 `nest`, `pinned`; 2 `pair`, `shade`; 3 `clash`, `leak`; 4 `trio`, `crowd`. The recipes were found on an exact
// model of the committed rules by the lead's scripts (`authored.json`): each has exactly one solving setting, the
// target, at the stated fewest moves, and they are the levels after the model's repair rounds, so the compiler's
// authored check runs 0 rounds. The compiler's authored check (twin test, the "cv-key" level, the repair loop with 0
// rounds, acceptance with moves 1 … 24 and the recipe's own slack, the idea check against its band, the seen check)
// is the proof; a failing recipe refuses the whole compilation. No recipe is copied from another game.
//
// Per band (authored first, second): moves 3, 4 | 5, 5 | 9, 8 | 11, 8 | 12, 14; budget = moves + slack 7, 8 | 9, 9 |
// 12, 11 | 14, 11 | 14, 16; every contrast turns g1 +1 (spec table).

extension VaultCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Authored recipes"): `hue`, `wrap` | `nest`,
    /// `pinned` | `pair`, `shade` | `clash`, `leak` | `trio`, `crowd`.
    ///
    /// `target` and `start` hold one shift (0 … 11) per chamber in chamber order, entry 0 equal to 0; pinned gates
    /// keep their start in the target. Moves 3, 4 | 5, 5 | 9, 8 | 11, 8 | 12, 14; slack 4 | 4 | 3 | 3 | 2. Built once;
    /// deterministic. Cost: O(1).
    static let standardAuthored: [VaultRecipe] = authoredBandOne() + authoredBandTwo() + authoredBandThree()
        + authoredBandFour() + authoredBandFive()

    /// Band index 0: `hue`, `wrap`. Cost: O(1).
    private static func authoredBandOne() -> [VaultRecipe] {
        // Authored 1 (hue): 2 chambers; 3 moves (g1 +1 ×3), budget 7; contrast g1+1 "unmatched:1::".
        let a01: VaultRecipe = VaultRecipe(
            parents: [-1, 0], source: 3,
            filterStarts: [0, 11], filterWidths: [0, 3],
            pinned: [],
            target: VaultSetting(shifts: [0, 3]),
            targets: [-1, 6],
            start: VaultSetting(shifts: [0, 0]),
            slack: 4, idea: .hue,
            note: "Turn the gate until its chamber shows the marked hue.")
        // Authored 2 (wrap): 2 chambers; 4 moves (g1 +1 ×4, 11 → 3 across 0), budget 8; contrast g1+1
        // "unmatched:1::".
        let a02: VaultRecipe = VaultRecipe(
            parents: [-1, 0], source: 8,
            filterStarts: [0, 5], filterWidths: [0, 2],
            pinned: [],
            target: VaultSetting(shifts: [0, 3]),
            targets: [-1, 11],
            start: VaultSetting(shifts: [0, 11]),
            slack: 4, idea: .wrap,
            note: "Shifts wrap: turning past 11 comes back to 0.")
        return [a01, a02]
    }

    /// Band index 1: `nest`, `pinned`. Cost: O(1).
    private static func authoredBandTwo() -> [VaultRecipe] {
        // Authored 3 (nest): 5 chambers, gates 2, 3, 4 pinned; 5 moves (g1 −1 ×5), budget 9; contrast g1+1
        // "unmatched:1,3::".
        let a03: VaultRecipe = VaultRecipe(
            parents: [-1, 0, 1, 1, 3], source: 5,
            filterStarts: [0, 0, 0, 0, 3], filterWidths: [0, 0, 2, 0, 2],
            pinned: [2, 3, 4],
            target: VaultSetting(shifts: [0, 4, 6, 7, 2]),
            targets: [-1, 9, -1, 4, -1],
            start: VaultSetting(shifts: [0, 9, 6, 7, 2]),
            slack: 4, idea: .nest,
            note: "A gate recolours every chamber nested behind it.")
        // Authored 4 (pinned): 3 chambers, gate 2 pinned; 5 moves (g1 −1 ×5), budget 9; contrast g1+1
        // "unmatched:1::".
        let a04: VaultRecipe = VaultRecipe(
            parents: [-1, 0, 0], source: 9,
            filterStarts: [0, 0, 5], filterWidths: [0, 0, 3],
            pinned: [2],
            target: VaultSetting(shifts: [0, 1, 11]),
            targets: [-1, 10, 8],
            start: VaultSetting(shifts: [0, 6, 11]),
            slack: 4, idea: .pinned,
            note: "A pinned gate cannot be turned; work around its colour.")
        return [a03, a04]
    }

    /// Band index 2: `pair`, `shade`. Cost: O(1).
    private static func authoredBandThree() -> [VaultRecipe] {
        // Authored 5 (pair): 5 chambers, gates 2 and 4 pinned; 9 moves (g1 −1 ×5, g3 −1 ×4), budget 12; contrast
        // g1+1 "unmatched:1,3::".
        let a05: VaultRecipe = VaultRecipe(
            parents: [-1, 0, 0, 1, 1], source: 8,
            filterStarts: [0, 3, 10, 0, 10], filterWidths: [0, 3, 3, 0, 4],
            pinned: [2, 4],
            target: VaultSetting(shifts: [0, 10, 1, 9, 11]),
            targets: [-1, 6, -1, 3, -1],
            start: VaultSetting(shifts: [0, 3, 1, 1, 11]),
            slack: 3, idea: .pair,
            note: "Two free gates: the inner chamber adds both shifts.")
        // Authored 6 (shade): 4 chambers, gate 2 pinned; 8 moves (g1 +1 ×2, g3 +1 ×6), budget 11; contrast g1+1
        // "unmatched:1::".
        let a06: VaultRecipe = VaultRecipe(
            parents: [-1, 0, 0, 0], source: 5,
            filterStarts: [0, 10, 11, 0], filterWidths: [0, 3, 3, 1],
            pinned: [2],
            target: VaultSetting(shifts: [0, 4, 8, 7]),
            targets: [-1, 9, -1, 12],
            start: VaultSetting(shifts: [0, 2, 8, 1]),
            slack: 3, idea: .shade,
            note: "A filter can darken a chamber; a dark mark must stay dark.")
        return [a05, a06]
    }

    /// Band index 3: `clash`, `leak`. Cost: O(1).
    private static func authoredBandFour() -> [VaultRecipe] {
        // Authored 7 (clash): 5 chambers, gates 2 and 3 pinned; 11 moves (g1 +1 ×6, g4 +1 ×5), budget 14; contrast
        // g1+1 "unmatched:1,4::1-2".
        let a07: VaultRecipe = VaultRecipe(
            parents: [-1, 0, 0, 2, 1], source: 7,
            filterStarts: [0, 0, 2, 8, 6], filterWidths: [0, 0, 4, 3, 1],
            pinned: [2, 3],
            target: VaultSetting(shifts: [0, 10, 11, 9, 3]),
            targets: [-1, 5, 6, -1, 8],
            start: VaultSetting(shifts: [0, 4, 11, 9, 10]),
            slack: 3, idea: .clash,
            note: "Neighbouring lit chambers may never share a hue.")
        // Authored 8 (leak): 6 chambers, gates 3, 4 and 5 pinned; 8 moves (g1 +1 ×2, g2 +1 ×6), budget 11; contrast
        // g1+1 "unmatched:4:5:".
        let a08: VaultRecipe = VaultRecipe(
            parents: [-1, 0, 0, 0, 1, 4], source: 5,
            filterStarts: [0, 4, 2, 10, 2, 6], filterWidths: [0, 4, 1, 4, 1, 2],
            pinned: [3, 4, 5],
            target: VaultSetting(shifts: [0, 5, 1, 6, 11, 10]),
            targets: [-1, -1, 6, -1, 9, 12],
            start: VaultSetting(shifts: [0, 3, 7, 6, 11, 10]),
            slack: 3, idea: .leak,
            note: "Light that reaches a dark mark is light in the wrong place.")
        return [a07, a08]
    }

    /// Band index 4: `trio`, `crowd`. Cost: O(1).
    private static func authoredBandFive() -> [VaultRecipe] {
        // Authored 9 (trio): 9 chambers, gates 2, 3, 4, 5 and 8 pinned; 12 moves (g1 +1 ×6, g6 +1, g7 +1 ×5),
        // budget 14; contrast g1+1 "unmatched:4,6::".
        let a09: VaultRecipe = VaultRecipe(
            parents: [-1, 0, 1, 2, 1, 4, 4, 0, 4], source: 3,
            filterStarts: [0, 0, 3, 3, 11, 1, 2, 0, 2], filterWidths: [0, 0, 4, 4, 1, 5, 5, 0, 1],
            pinned: [2, 3, 4, 5, 8],
            target: VaultSetting(shifts: [0, 4, 9, 9, 11, 11, 4, 10, 8]),
            targets: [-1, -1, -1, 12, 6, -1, 10, 1, -1],
            start: VaultSetting(shifts: [0, 10, 9, 9, 11, 11, 3, 5, 8]),
            slack: 2, idea: .trio,
            note: "Three free gates, one vault.")
        // Authored 10 (crowd): 11 chambers, gates 2, 3, 4, 5, 6, 9 and 10 pinned; 14 moves (g1 +1 ×4, g7 +1 ×6,
        // g8 −1 ×4), budget 16; contrast g1+1 "unmatched:5::". Written as repaired (2 model rounds).
        let a10: VaultRecipe = VaultRecipe(
            parents: [-1, 0, 0, 0, 1, 1, 4, 3, 7, 2, 4], source: 0,
            filterStarts: [0, 3, 8, 0, 3, 2, 0, 0, 4, 4, 8], filterWidths: [0, 2, 6, 0, 6, 3, 4, 1, 1, 4, 3],
            pinned: [2, 3, 4, 5, 6, 9, 10],
            target: VaultSetting(shifts: [0, 10, 7, 3, 5, 7, 2, 11, 11, 6, 6]),
            targets: [-1, -1, -1, 3, -1, 5, 12, 2, 1, 1, -1],
            start: VaultSetting(shifts: [0, 6, 7, 3, 5, 7, 2, 5, 3, 6, 6]),
            slack: 2, idea: .crowd,
            note: "A crowded vault: every marked chamber must be just right.")
        return [a09, a10]
    }
}
