// SpectrumGardenCurriculum+Authored — feature R03-G13-03 (agent E) (spec "Ideas", band table, clarification Q5
// "Which recipe fields does an authored level take"; research D6; contracts/curriculum.md). The 10 authored teaching
// recipes of Spectrum Garden, the first 2 of each band in band order, which the standard manifest
// (`GardenCurriculumManifest.standard`) reads. Each is a fixed recipe: the board, its lamps, flowers and pinned lamps
// (sorted beds), one transfer per pane in `CellGrid.pairs` order, the hidden target (one hue per lamp, pinned lamps at
// their start hue), the blooms of the unmarked flowers (flower order), the marked pattern (sorted), the start hues
// (the level's lampHues), the band's slack, the idea it introduces and a teaching note of at most 80 characters.
//
// Every recipe uses only ideas introduced by its band or an earlier one (spec "Ideas"): band 1 `bloom`, `wrap`;
// band 2 `shared`, `stray`; band 3 `pane`, `pinned`; band 4 `triple`, `hub`; band 5 `aimed`, `crowd`. While
// drafting, each was checked on an independent Python model of the committed rules: the solver finds exactly one
// solving setting, the target, and brute force over every setting agrees (1 solution, the same fewest turns); the
// certificate is present; the turn count equals the stated one and lies inside the band; a contrast exists; the
// witness replays; no twin and no inert flower; the 10 geometry keys differ. Level 9 (`aimed`) stores the
// pre-repair bloom 0 of its unmarked flower 7: with it the draft has 2 solutions (the competitor, target + 6 on every
// turnable lamp, is only 12 turns from the start); the compiler's repair aims flower 7 at the competitor's mix
// (bloom 5) in exactly one round, after which the level is unique at 18 turns. The compiler's authored check (moves
// 1 … 56, the recipe's own slack, the repair loop, the idea check against its band, the seen check) is the proof; a
// failing recipe refuses the whole compilation. No recipe is copied from another game.
//
// Per band (authored first, second), from the model:
//   solver work: 13, 25 | 25, 25 | 37, 37 | 313, 49 | 589, 325
//   certificate entries: 12, 23 | 23, 23 | 34, 34 | 287, 45 | 540, 298
//   turns (budget = turns + slack): 3, 3 | 7, 8 | 10, 10 | 15, 13 | 18, 18

extension GardenCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Ideas", research D6): `bloom`, `wrap` | `shared`,
    /// `stray` | `pane`, `pinned` | `triple`, `hub` | `aimed`, `crowd`.
    ///
    /// Beds are row-major (bed = row · columns + column, row 0 north). `target` and `start` hold one hue 0 … 11 per
    /// lamp in the order of `lamps`; `unmarkedBlooms` hold one bloom per flower outside `pattern`, in flower order;
    /// `panes` hold one transfer per pane in `CellGrid.pairs` order. Recipe 9 carries its pre-repair bloom (0) for
    /// flower 7. Turns 3, 3 | 7, 8 | 10, 10 | 15, 13 | 18, 18; slack 4 | 4 | 3 | 3 | 2. Built once; deterministic.
    static let standardAuthored: [GardenRecipe] = authoredBandOne() + authoredBandTwo() + authoredBandThree()
        + authoredBandFour() + authoredBandFive()

    /// Band 1: `bloom`, `wrap`. Cost: O(1).
    private static func authoredBandOne() -> [GardenRecipe] {
        // Authored 0 (bloom, band 1): 3 × 3, one lamp at bed 0 lighting flowers 1 and 3, both marked; 3 turns
        // (b0 +1 × 3).
        let a01: GardenRecipe = GardenRecipe(
            rows: 3, columns: 3, lamps: [0], flowers: [1, 3], pinned: [],
            panes: [0, 0],
            target: GardenSetting(hues: [5]),
            unmarkedBlooms: [], pattern: [1, 3],
            start: GardenSetting(hues: [2]),
            slack: 4, idea: .bloom,
            note: "Turn the lamp until both flowers glow in the colour the pattern asks for.")
        // Authored 1 (wrap, band 1): 3 × 3, lamps 0 and 8, flowers 1 and 7, both marked; the plan turns down through
        // hue 0; 3 turns (b0 −1 × 2, b8 −1).
        let a02: GardenRecipe = GardenRecipe(
            rows: 3, columns: 3, lamps: [0, 8], flowers: [1, 7], pinned: [],
            panes: [0, 0],
            target: GardenSetting(hues: [11, 1]),
            unmarkedBlooms: [], pattern: [1, 7],
            start: GardenSetting(hues: [1, 2]),
            slack: 4, idea: .wrap,
            note: "Hues run in a ring. Turning down past hue zero wraps round to the top.")
        return [a01, a02]
    }

    /// Band 2: `shared`, `stray`. Cost: O(1).
    private static func authoredBandTwo() -> [GardenRecipe] {
        // Authored 2 (shared, band 2): 3 × 4, lamps 1 and 6, flowers 0, 2, 7, all marked; flower 2 is lit by both
        // lamps; 7 turns (b1 +1 × 3, b6 +1 × 4).
        let a03: GardenRecipe = GardenRecipe(
            rows: 3, columns: 4, lamps: [1, 6], flowers: [0, 2, 7], pinned: [],
            panes: [0, 0, 0, 0],
            target: GardenSetting(hues: [3, 9]),
            unmarkedBlooms: [], pattern: [0, 2, 7],
            start: GardenSetting(hues: [0, 5]),
            slack: 4, idea: .shared,
            note: "One flower drinks light from two lamps. Its colour is the mix of both.")
        // Authored 3 (stray, band 2): 3 × 4, lamps 5 and 10, flowers 4, 6, 9, 11; 4 and 11 marked, 6 and 9 unmarked;
        // stray 6 blooms midway and closes again; 8 turns (b5 +1 × 4, b10 +1 × 4).
        let a04: GardenRecipe = GardenRecipe(
            rows: 3, columns: 4, lamps: [5, 10], flowers: [4, 6, 9, 11], pinned: [],
            panes: [0, 0, 0, 0, 0, 0],
            target: GardenSetting(hues: [2, 7]),
            unmarkedBlooms: [5, 1], pattern: [4, 11],
            start: GardenSetting(hues: [10, 3]),
            slack: 4, idea: .stray,
            note: "Flowers off the pattern must stay closed. Keep their light off their bloom.")
        return [a03, a04]
    }

    /// Band 3: `pane`, `pinned`. Cost: O(1).
    private static func authoredBandThree() -> [GardenRecipe] {
        // Authored 4 (pane, band 3): 4 × 4, lamps 0, 6, 10, 13 (10 pinned), flowers 1, 2, 9, 14 (14 unmarked); six
        // panes shift the light; 10 turns (b0 +1 × 3, b6 +1 × 3, b13 +1 × 4).
        let a05: GardenRecipe = GardenRecipe(
            rows: 4, columns: 4, lamps: [0, 6, 10, 13], flowers: [1, 2, 9, 14], pinned: [10],
            panes: [4, 7, 2, 9, 5, 3],
            target: GardenSetting(hues: [3, 8, 4, 5]),
            unmarkedBlooms: [0], pattern: [1, 2, 9],
            start: GardenSetting(hues: [0, 5, 4, 1]),
            slack: 3, idea: .pane,
            note: "Glass between a lamp and a flower shifts the colour of the light it carries.")
        // Authored 5 (pinned, band 3): 4 × 4, lamps 1, 5, 7, 10, 13 (5 and 10 pinned), flowers 0, 2, 6, 9 (0 unmarked);
        // 10 turns (b1 +1 × 3, b7 +1 × 3, b13 +1 × 4).
        let a06: GardenRecipe = GardenRecipe(
            rows: 4, columns: 4, lamps: [1, 5, 7, 10, 13], flowers: [0, 2, 6, 9], pinned: [5, 10],
            panes: [5, 1, 2, 6, 9, 4, 10, 0],
            target: GardenSetting(hues: [6, 3, 2, 8, 9]),
            unmarkedBlooms: [6], pattern: [2, 6, 9],
            start: GardenSetting(hues: [3, 3, 11, 8, 5]),
            slack: 3, idea: .pinned,
            note: "A pinned lamp never turns. Set the other lamps around the light it gives.")
        return [a05, a06]
    }

    /// Band 4: `triple`, `hub`. Cost: O(1).
    private static func authoredBandFour() -> [GardenRecipe] {
        // Authored 6 (triple, band 4): 4 × 5, lamps 2, 6, 8, 12, 16 (12 pinned), flowers 1, 3, 7, 11, 17 (11
        // unmarked); flower 7 is lit by three turnable lamps; 15 turns (b2 +1 × 5, b6 −1 × 3, b8 +1 × 4, b16 +1 × 3).
        let a07: GardenRecipe = GardenRecipe(
            rows: 4, columns: 5, lamps: [2, 6, 8, 12, 16], flowers: [1, 3, 7, 11, 17], pinned: [12],
            panes: [5, 11, 3, 8, 1, 2, 4, 6, 9, 7, 2, 5, 10],
            target: GardenSetting(hues: [7, 1, 10, 6, 4]),
            unmarkedBlooms: [8], pattern: [1, 3, 7, 17],
            start: GardenSetting(hues: [2, 4, 6, 6, 1]),
            slack: 3, idea: .triple,
            note: "Three lamps meet on one flower. Balance all three to make it bloom.")
        // Authored 7 (hub, band 4): 5 × 5, lamps 0, 6, 8, 12, 16, 18, 24 (0, 12, 24 pinned; 12 at the heart with
        // four panes), flowers 1, 7, 11, 13, 17, 23 (17, 23 unmarked); 13 turns (b6 +1 × 4, b8, b16, b18 −1 × 3).
        let a08: GardenRecipe = GardenRecipe(
            rows: 5, columns: 5, lamps: [0, 6, 8, 12, 16, 18, 24], flowers: [1, 7, 11, 13, 17, 23],
            pinned: [0, 12, 24],
            panes: [3, 6, 1, 7, 10, 4, 2, 8, 5, 11, 9, 6, 0, 4, 7, 2],
            target: GardenSetting(hues: [2, 9, 4, 7, 0, 10, 5]),
            unmarkedBlooms: [3, 9], pattern: [1, 7, 11, 13],
            start: GardenSetting(hues: [2, 5, 7, 7, 3, 1, 5]),
            slack: 3, idea: .hub,
            note: "A pinned lamp at the heart feeds many flowers. Work the other lamps around it.")
        return [a07, a08]
    }

    /// Band 5: `aimed`, `crowd`. Cost: O(1).
    private static func authoredBandFive() -> [GardenRecipe] {
        // Authored 8 (aimed, band 5): 5 × 5, lamps 0, 2, 8, 10, 12, 14, 16 (14, 16 pinned), flowers 1, 3, 5, 7, 11,
        // 13 (7 unmarked, lit by lamps 2, 8, 12). Pre-repair bloom 0 for flower 7: 2 solutions, the twin target + 6
        // only 12 turns away; one repair round aims flower 7 at bloom 5 and leaves 1 solution; 18 turns
        // (b0 +1 × 4, b2 +1 × 4, b8 −1 × 3, b10 −1 × 4, b12 +1 × 3).
        let a09: GardenRecipe = GardenRecipe(
            rows: 5, columns: 5, lamps: [0, 2, 8, 10, 12, 14, 16], flowers: [1, 3, 5, 7, 11, 13],
            pinned: [14, 16],
            panes: [2, 9, 7, 5, 1, 4, 11, 6, 3, 8, 0, 10, 5, 2, 7],
            target: GardenSetting(hues: [4, 9, 1, 7, 3, 6, 10]),
            unmarkedBlooms: [0], pattern: [1, 3, 5, 11, 13],
            start: GardenSetting(hues: [0, 5, 4, 11, 0, 6, 10]),
            slack: 2, idea: .aimed,
            note: "A closed flower rules out the easy mix. Only the true colours open them all.")
        // Authored 9 (crowd, band 5): 6 × 6, lamps 3, 7, 10, 14, 21, 25, 28, 33 (3, 21, 33 pinned; five turnable),
        // flowers 8, 9, 13, 15, 20, 26, 27, 34 (13, 20, 34 unmarked); 18 turns (b7 +1 × 5, b10 +1 × 5, b14 +1 × 4,
        // b25 +1 × 3, b28 +1).
        let a10: GardenRecipe = GardenRecipe(
            rows: 6, columns: 6, lamps: [3, 7, 10, 14, 21, 25, 28, 33], flowers: [8, 9, 13, 15, 20, 26, 27, 34],
            pinned: [3, 21, 33],
            panes: [3, 9, 10, 8, 4, 0, 8, 6, 4, 8, 10, 9, 3, 7, 11, 2],
            target: GardenSetting(hues: [5, 2, 9, 6, 3, 11, 7, 8]),
            unmarkedBlooms: [4, 10, 0], pattern: [8, 9, 15, 26, 27],
            start: GardenSetting(hues: [5, 9, 4, 2, 3, 8, 6, 8]),
            slack: 2, idea: .crowd,
            note: "Five lamps to turn. Settle the flowers one at a time and keep strays closed.")
        return [a09, a10]
    }
}
