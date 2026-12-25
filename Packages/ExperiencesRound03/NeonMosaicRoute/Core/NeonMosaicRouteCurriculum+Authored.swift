// NeonMosaicRouteCurriculum+Authored — feature R03-G12-03 T-R03G1203-019 (agent E) (US4; spec "Ideas", band table,
// clarification "Which levels are authored"; research D6; contracts/curriculum.md). The 10 authored teaching recipes
// of Neon Mosaic Route, the first 2 of each band in band order, which the standard manifest
// (`MosaicCurriculumManifest.standard`) reads. Each is a fixed recipe: the board, its walls, the transfer δ, the
// source, the hidden target (one hue per open square in row-major order of the open squares, the wave's route lit
// from the source with hue + δ per step), the pinned squares (sorted, holding the source), the start hues (the
// target's movable tiles permuted by adjacent swaps; pinned hues unchanged), the band's slack, the idea it
// introduces and a teaching note of at most 80 characters.
//
// Every recipe uses only ideas introduced by its band or an earlier one (spec "Ideas", use rules): band 1 has no
// wall, δ 1 and distinct hues; band 2 adds walls (at most 2) and δ 5, still with distinct hues; band 3 repeats hues
// and runs backwards (δ above 6) on fewer than 16 open squares with at most 6 movable tiles; band 4 has 16 or more
// open squares and 7 movable tiles with at most 2 walls; band 5 has 3 or more walls. While drafting, each was
// checked on the exact Python model of the committed rules (the wave of `NeonMosaicRouteWave`, the swaps of
// `NeonMosaicRoutePuzzle` and the planned solver): an enumeration of every arrangement of the movable tiles found
// exactly one solving arrangement, the target; the start is not the target and does not solve; the product search's
// certificate re-checks to 1 within 65,536 entries; the fewest-swap distance from the start (breadth-first over the
// legal swaps) equals the solver's swap count; a legal swap from the target fails (a contrast); the 10 geometry keys
// differ. The compiler's authored check (`NeonMosaicRouteCompiler.checkAuthored`: solver count 1 with a certificate,
// moves 1 … 60, the recipe's own slack, no repair, the idea check against its band, the seen check) is the proof; a
// failing recipe refuses the whole compilation. No recipe is copied from another game.
//
// Per band (authored first, second), from the model:
//   arrangements (at most 40,320): 6, 24 | 120, 120 | 60, 360 | 360, 2,520 | 5,040, 10,080
//   certificate entries (at most 65,536): 21, 124 | 169, 297 | 107, 89 | 193, 22,466 | 51,961, 5,341
//   swaps (budget = swaps + slack): 1, 2 | 3, 4 | 4, 5 | 6, 7 | 8, 10

extension MosaicCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Ideas", research D6): `swap`, `pin` | `wall`,
    /// `stride` | `echo`, `backward` | `bigBoard`, `crowd` | `maze`, `practice`.
    ///
    /// Squares are row-major (square = row · columns + column, row 0 north). `target` and `start` hold one hue
    /// 0 … 11 per open square in row-major order of the open squares; `walls` and `pinned` are sorted square indices.
    /// Swap counts 1, 2 | 3, 4 | 4, 5 | 6, 7 | 8, 10. Built once; deterministic.
    static let standardAuthored: [MosaicRecipe] = [
        // Authored 0 (swap, band 1): 2 × 3, no wall, δ 1, source 0; the wave runs east along the top row and back west
        // along the bottom row, whose three tiles are free. 3 movable tiles, 6 arrangements, 1 solving; 1 swap.
        MosaicRecipe(rows: 2, columns: 3, walls: [], delta: 1, source: 0,
                     target: MosaicArrangement(hues: [3, 4, 5, 8, 7, 6]),
                     pinned: [0, 1, 2],
                     start: MosaicArrangement(hues: [3, 4, 5, 8, 6, 7]),
                     slack: 4, idea: .swap,
                     note: "Swap two neighbouring tiles so each colour steps one hue on from the last."),
        // Authored 1 (pin, band 1): 3 × 3, no wall, δ 1, source 4; the wave spirals out from the centre; five pins
        // (the source among them) hold their hues. 4 movable tiles, 24 arrangements, 1 solving; 2 swaps.
        MosaicRecipe(rows: 3, columns: 3, walls: [], delta: 1, source: 4,
                     target: MosaicArrangement(hues: [9, 8, 3, 10, 7, 2, 11, 0, 1]),
                     pinned: [1, 2, 4, 5, 8],
                     start: MosaicArrangement(hues: [10, 8, 3, 9, 7, 2, 0, 11, 1]),
                     slack: 4, idea: .pin,
                     note: "Pinned tiles never move. Arrange the free tiles around them to carry the wave."),
        // Authored 2 (wall, band 2): 3 × 4, walls 5, 6, δ 1, source 0; two walls in the middle row leave a ring of ten
        // squares that the wave walks round. 5 movable tiles, 120 arrangements, 1 solving; 3 swaps.
        MosaicRecipe(rows: 3, columns: 4, walls: [5, 6], delta: 1, source: 0,
                     target: MosaicArrangement(hues: [10, 11, 0, 1, 7, 2, 6, 5, 4, 3]),
                     pinned: [0, 1, 2, 3, 4],
                     start: MosaicArrangement(hues: [10, 11, 0, 1, 7, 3, 5, 4, 6, 2]),
                     slack: 3, idea: .wall,
                     note: "Walls block the wave. Lead the colours around the gap to light every square."),
        // Authored 3 (stride, band 2): 3 × 3, no wall, δ 5, source 0; the wave climbs five hues per step along an
        // S-shaped path down the columns. 5 movable tiles, 120 arrangements, 1 solving; 4 swaps.
        MosaicRecipe(rows: 3, columns: 3, walls: [], delta: 5, source: 0,
                     target: MosaicArrangement(hues: [0, 1, 6, 5, 8, 11, 10, 3, 4]),
                     pinned: [0, 5, 6, 8],
                     start: MosaicArrangement(hues: [0, 5, 6, 3, 8, 11, 10, 1, 4]),
                     slack: 3, idea: .stride,
                     note: "Each step now jumps five hues, not one. Follow the stride from tile to tile."),
        // Authored 4 (echo, band 3): 3 × 4, no wall, δ 4, source 5; δ 4 gives only three hues, each on four squares,
        // so the six free tiles share hues. 6 movable tiles, 60 arrangements, 1 solving; 4 swaps.
        MosaicRecipe(rows: 3, columns: 4, walls: [], delta: 4, source: 5,
                     target: MosaicArrangement(hues: [9, 5, 5, 1, 1, 1, 9, 9, 5, 9, 1, 5]),
                     pinned: [3, 4, 5, 7, 8, 9],
                     start: MosaicArrangement(hues: [5, 9, 1, 1, 1, 1, 5, 9, 5, 9, 5, 9]),
                     slack: 3, idea: .echo,
                     note: "Colours repeat. Keep echoes apart so the wave never has two tiles to choose."),
        // Authored 5 (backward, band 3): 4 × 4, wall 12, δ 11, source 0; δ 11 counts down one hue per step; a corner
        // wall leaves 15 squares, so hues repeat. 6 movable tiles, 360 arrangements, 1 solving; 5 swaps.
        MosaicRecipe(rows: 4, columns: 4, walls: [12], delta: 11, source: 0,
                     target: MosaicArrangement(hues: [5, 4, 3, 2, 10, 11, 0, 1, 9, 8, 3, 4, 7, 6, 5]),
                     pinned: [0, 3, 4, 8, 9, 11, 13, 14, 15],
                     start: MosaicArrangement(hues: [5, 3, 1, 2, 10, 0, 4, 3, 9, 8, 11, 4, 7, 6, 5]),
                     slack: 3, idea: .backward,
                     note: "The wave runs backwards: every next tile is one hue lower than the last."),
        // Authored 6 (bigBoard, band 4): 4 × 5, no wall, δ 5, source 0; the wave weaves through twenty open squares;
        // the six free tiles lie in the north. 6 movable tiles, 360 arrangements, 1 solving; 6 swaps.
        MosaicRecipe(rows: 4, columns: 5, walls: [], delta: 5, source: 0,
                     target: MosaicArrangement(hues: [2, 7, 0, 1, 6, 3, 8, 5, 8, 11, 10, 1, 10, 3, 4, 5, 0, 7, 2, 9]),
                     pinned: [0, 4, 5, 8, 9, 10, 12, 13, 14, 15, 16, 17, 18, 19],
                     start: MosaicArrangement(hues: [2, 1, 8, 1, 6, 3, 5, 7, 8, 11, 10, 0, 10, 3, 4, 5, 0, 7, 2, 9]),
                     slack: 2, idea: .bigBoard,
                     note: "A bigger board, twenty squares and one wave. Mend the stretch where it breaks."),
        // Authored 7 (crowd, band 4): 4 × 4, no wall, δ 7, source 5; seven free tiles fill the north half; δ 7 strides
        // seven hues per step. 7 movable tiles, 2,520 arrangements, 1 solving; 7 swaps.
        MosaicRecipe(rows: 4, columns: 4, walls: [], delta: 7, source: 5,
                     target: MosaicArrangement(hues: [3, 8, 1, 6, 10, 9, 6, 11, 5, 4, 11, 4, 0, 7, 2, 9]),
                     pinned: [5, 7, 9, 10, 11, 12, 13, 14, 15],
                     start: MosaicArrangement(hues: [5, 10, 8, 1, 3, 9, 6, 11, 6, 4, 11, 4, 0, 7, 2, 9]),
                     slack: 2, idea: .crowd,
                     note: "Seven tiles move at once. Settle them one at a time along the wave's path."),
        // Authored 8 (maze, band 5): 5 × 5, walls 6, 7, 8, 16, δ 5, source 5; four walls make a corridor maze that the
        // wave winds through from the west edge. 7 movable tiles, 5,040 arrangements, 1 solving; 8 swaps.
        MosaicRecipe(rows: 5, columns: 5, walls: [6, 7, 8, 16], delta: 5, source: 5,
                     target: MosaicArrangement(hues: [9, 2, 7, 0, 5, 4, 10, 3, 8, 9, 4, 3, 10, 2, 11, 8, 5, 0, 7, 6,
                                                      1]),
                     pinned: [0, 1, 2, 3, 4, 5, 9, 10, 13, 14, 15, 19, 20, 21],
                     start: MosaicArrangement(hues: [9, 2, 7, 0, 5, 4, 10, 3, 7, 6, 4, 3, 10, 9, 11, 8, 5, 0, 8, 1, 2]),
                     slack: 2, idea: .maze,
                     note: "Walls make a maze. The wave must wind through every corridor exactly once."),
        // Authored 9 (practice, band 5): 5 × 6, walls 8, 15, 21, δ 7, source 0; three scattered walls and eight free
        // tiles on 27 squares: every earlier idea at once. 8 movable tiles, 10,080 arrangements, 1 solving; 10 swaps.
        MosaicRecipe(rows: 5, columns: 6, walls: [8, 15, 21], delta: 7, source: 0,
                     target: MosaicArrangement(hues: [3, 10, 5, 0, 9, 4, 6, 11, 7, 2, 11, 1, 4, 9, 1, 6, 8, 5, 2, 8, 3,
                                                      3, 10, 7, 0, 5, 10]),
                     pinned: [0, 3, 4, 5, 6, 9, 10, 11, 16, 17, 18, 20, 22, 23, 24, 26, 27, 28, 29],
                     start: MosaicArrangement(hues: [3, 9, 10, 0, 9, 4, 6, 4, 7, 2, 11, 10, 5, 5, 1, 6, 8, 11, 2, 8, 3,
                                                     3, 1, 7, 0, 5, 10]),
                     slack: 2, idea: .practice,
                     note: "Practice: walls, strides and echoes together, from a well-scrambled start."),
    ]
}
