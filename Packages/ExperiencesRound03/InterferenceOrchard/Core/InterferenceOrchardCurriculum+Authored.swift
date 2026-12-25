// InterferenceOrchardCurriculum+Authored — feature R03-G15-03 (agent E) (spec "Authored recipes", "Ideas", band
// table; contracts/curriculum.md). The 10 authored teaching recipes of Interference Orchard, the first 2 of each band
// in band order, which the standard manifest (`OrchardCurriculumManifest.standard`) reads. Each is a fixed recipe:
// the grid (width × height), the wave number k, the light threshold T and scorch cap S, the emitter cells ([x, y]),
// the pinned emitters (sorted), the hidden target (one power 0 … 3 and one phase 0 … 11 per emitter, pinned emitters
// at their start), the spots ([x, y], in row order: y, then x, the order the judgement indices refer to) with one
// growth flag each (true: growth, must light; false: dormant, must stay dark), the start setting, the band's slack,
// the idea it introduces and a teaching note of at most 80 characters.
//
// Every recipe uses only ideas introduced by its band or an earlier one (spec "Ideas"): band 1 `light`, `wrap`;
// band 2 `power`, `pinned`; band 3 `pair`, `dormant`; band 4 `scorch`, `wake`; band 5 `trio`, `crowd`. The recipes
// were found on an exact model of the committed rules by the lead's scripts: each has exactly one solving setting,
// the target, at the stated fewest moves, and they are the levels after the model's repair rounds, so the compiler's
// authored check runs 0 rounds. The compiler's authored check (the recipe's own slack, the repair loop, the idea check
// against its band, the seen check) is the proof; a failing recipe refuses the whole compilation. No recipe is
// copied from another game.
//
// Per band (authored first, second): moves 4, 3 | 4, 4 | 8, 5 | 8, 7 | 11, 16; budget = moves + slack
// 8, 7 | 8, 8 | 11, 8 | 11, 10 | 13, 18.

extension OrchardCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Authored recipes"): `light`, `wrap` | `power`,
    /// `pinned` | `pair`, `dormant` | `scorch`, `wake` | `trio`, `crowd`.
    ///
    /// `target` and `start` hold one power (0 … 3) and one phase (0 … 11) per emitter in emitter order; pinned
    /// emitters keep their start in the target. Cells are [x, y]; spots are in row order (y, then x) with one growth
    /// flag each. Moves 4, 3 | 4, 4 | 8, 5 | 8, 7 | 11, 16; slack 4 | 4 | 3 | 3 | 2. Built once; deterministic.
    /// Cost: O(1).
    static let standardAuthored: [OrchardRecipe] = authoredBandOne() + authoredBandTwo() + authoredBandThree()
        + authoredBandFour() + authoredBandFive()

    /// Band 1: `light`, `wrap`. Cost: O(1).
    private static func authoredBandOne() -> [OrchardRecipe] {
        // Authored 1 (light): 2×4, k 1, T/S 48/48; 4 moves, budget 8; contrast a0−1 "unripe::0:".
        let a01 = OrchardRecipe(
            width: 2, height: 4, waveNumber: 1, lightThreshold: 48, scorchCap: 48,
            emitterCells: [[0, 3]], pinned: [],
            target: OrchardSetting(powers: [3], phases: [11]),
            spotCells: [[1, 2]],
            growth: [true],
            start: OrchardSetting(powers: [3], phases: [7]),
            slack: 4, idea: .light,
            note: "Turn the phase until the tree's spot lights up.")
        // Authored 2 (wrap): 4×4, k 2, T/S 48/48; 3 moves, budget 7; contrast a0−1 "unripe::0:".
        let a02 = OrchardRecipe(
            width: 4, height: 4, waveNumber: 2, lightThreshold: 48, scorchCap: 48,
            emitterCells: [[2, 0]], pinned: [],
            target: OrchardSetting(powers: [3], phases: [9]),
            spotCells: [[3, 2]],
            growth: [true],
            start: OrchardSetting(powers: [3], phases: [0]),
            slack: 4, idea: .wrap,
            note: "Phases wrap: turning past 11 comes back to 0.")
        return [a01, a02]
    }

    /// Band 2: `power`, `pinned`. Cost: O(1).
    private static func authoredBandTwo() -> [OrchardRecipe] {
        // Authored 3 (power): 3×4, k 2, T/S 50/50; 4 moves, budget 8; contrast a0−1 "unripe::0,1:".
        let a03 = OrchardRecipe(
            width: 3, height: 4, waveNumber: 2, lightThreshold: 50, scorchCap: 50,
            emitterCells: [[0, 3], [2, 3]], pinned: [1],
            target: OrchardSetting(powers: [3, 1], phases: [10, 9]),
            spotCells: [[2, 2], [1, 3]],
            growth: [true, true],
            start: OrchardSetting(powers: [1, 1], phases: [8, 9]),
            slack: 4, idea: .power,
            note: "Power stops at 0 and 3; turn it up to reach the far tree.")
        // Authored 4 (pinned): 4×5, k 4, T/S 42/42; 4 moves, budget 8; contrast a0−1 "unripe::0,1:".
        let a04 = OrchardRecipe(
            width: 4, height: 5, waveNumber: 4, lightThreshold: 42, scorchCap: 42,
            emitterCells: [[3, 4], [3, 2]], pinned: [1],
            target: OrchardSetting(powers: [3, 2], phases: [9, 11]),
            spotCells: [[0, 0], [2, 3]],
            growth: [true, true],
            start: OrchardSetting(powers: [3, 2], phases: [5, 11]),
            slack: 4, idea: .pinned,
            note: "A pinned emitter cannot be turned; tune the other around it.")
        return [a03, a04]
    }

    /// Band 3: `pair`, `dormant`. Cost: O(1).
    private static func authoredBandThree() -> [OrchardRecipe] {
        // Authored 5 (pair): 6×4, k 4, T/S 50/78; 8 moves, budget 11; contrast a0−1 "unripe::1,2,3:".
        let a05 = OrchardRecipe(
            width: 6, height: 4, waveNumber: 4, lightThreshold: 50, scorchCap: 78,
            emitterCells: [[0, 3], [0, 2], [1, 0]], pinned: [2],
            target: OrchardSetting(powers: [3, 2, 1], phases: [5, 7, 0]),
            spotCells: [[0, 0], [2, 2], [3, 2], [3, 3]],
            growth: [true, true, true, true],
            start: OrchardSetting(powers: [3, 0, 1], phases: [5, 1, 0]),
            slack: 3, idea: .pair,
            note: "Two free emitters: their waves add at every tree.")
        // Authored 6 (dormant): 4×6, k 1, T/S 24/24; 5 moves, budget 8; contrast a0−1 "unripe::1:".
        let a06 = OrchardRecipe(
            width: 4, height: 6, waveNumber: 1, lightThreshold: 24, scorchCap: 24,
            emitterCells: [[1, 0], [1, 2]], pinned: [],
            target: OrchardSetting(powers: [3, 3], phases: [6, 7]),
            spotCells: [[0, 5], [3, 5]],
            growth: [false, true],
            start: OrchardSetting(powers: [3, 3], phases: [5, 3]),
            slack: 3, idea: .dormant,
            note: "A dormant tree must stay dark while the others light.")
        return [a05, a06]
    }

    /// Band 4: `scorch`, `wake`. Cost: O(1).
    private static func authoredBandFour() -> [OrchardRecipe] {
        // Authored 7 (scorch): 6×7, k 1, T/S 17/18; 8 moves, budget 11; contrast a0+1 "unripe:1,2::".
        let a07 = OrchardRecipe(
            width: 6, height: 7, waveNumber: 1, lightThreshold: 17, scorchCap: 18,
            emitterCells: [[2, 0], [1, 5], [5, 6]], pinned: [2],
            target: OrchardSetting(powers: [2, 1, 2], phases: [8, 9, 2]),
            spotCells: [[0, 1], [3, 4], [0, 6]],
            growth: [false, true, true],
            start: OrchardSetting(powers: [3, 1, 2], phases: [9, 3, 2]),
            slack: 3, idea: .scorch,
            note: "Too much light scorches a tree; hold the sum under the cap.")
        // Authored 8 (wake): 7×5, k 2, T/S 16/16; 7 moves, budget 10; contrast a0+1 "unripe::0:2".
        let a08 = OrchardRecipe(
            width: 7, height: 5, waveNumber: 2, lightThreshold: 16, scorchCap: 16,
            emitterCells: [[6, 4], [0, 1], [5, 3]], pinned: [2],
            target: OrchardSetting(powers: [1, 3, 3], phases: [3, 2, 9]),
            spotCells: [[5, 0], [6, 1], [1, 2]],
            growth: [true, false, false],
            start: OrchardSetting(powers: [2, 3, 3], phases: [7, 4, 9]),
            slack: 3, idea: .wake,
            note: "Light that wakes a dormant tree is light in the wrong place.")
        return [a07, a08]
    }

    /// Band 5: `trio`, `crowd`. Cost: O(1).
    private static func authoredBandFive() -> [OrchardRecipe] {
        // Authored 9 (trio): 7×7, k 5, T/S 86/86; 11 moves, budget 13; contrast a0−1 "unripe::0,1:".
        let a09 = OrchardRecipe(
            width: 7, height: 7, waveNumber: 5, lightThreshold: 86, scorchCap: 86,
            emitterCells: [[2, 3], [0, 5], [1, 0]], pinned: [],
            target: OrchardSetting(powers: [3, 3, 1], phases: [5, 7, 1]),
            spotCells: [[2, 0], [0, 3], [5, 3], [0, 4]],
            growth: [true, true, false, false],
            start: OrchardSetting(powers: [3, 3, 2], phases: [2, 3, 10]),
            slack: 2, idea: .trio,
            note: "Three free emitters, one orchard.")
        // Authored 10 (crowd): 6×8, k 3, T/S 18/20; 16 moves, budget 18; contrast a0+1 "unripe:3,4,7::".
        let a10 = OrchardRecipe(
            width: 6, height: 8, waveNumber: 3, lightThreshold: 18, scorchCap: 20,
            emitterCells: [[5, 1], [4, 2], [0, 2], [1, 7]], pinned: [3],
            target: OrchardSetting(powers: [2, 1, 2, 2], phases: [11, 8, 10, 10]),
            spotCells: [[0, 1], [1, 2], [4, 3], [5, 3], [1, 4], [3, 4], [2, 5], [0, 6], [0, 7]],
            growth: [false, false, false, true, true, false, false, true, false],
            start: OrchardSetting(powers: [3, 0, 3, 2], phases: [1, 2, 5, 10]),
            slack: 2, idea: .crowd,
            note: "A crowded orchard: every tree must be just right.")
        return [a09, a10]
    }
}
