// WavefrontWeaverCurriculum+Authored — feature R03-G18-03 T-R03G1803-015 (agent B) (FR-R03G1803-008; spec
// "Authored recipes", "Ideas", band table; research D10; contracts/curriculum.md). The 10 authored teaching recipes of
// Wavefront Weaver, the first 2 of each band in band order, which the standard manifest
// (`WeaveCurriculumManifest.standard`) reads. Each is a fixed recipe: the lattice size (x, y, z); the wavelength; the
// anchored and locked sources (from the roles: glider locked, dial anchored, beacon both); the rocks, targets and
// forbidden cells; the hidden placement (`target`: every source's hidden cell and phase, in source order s0, s1, …)
// and the start (`start`: every source's start cell and phase; anchored sources keep their cell, locked sources their
// phase); the slack (budget − moves: 4, 4 | 4, 4 | 3, 3 | 3, 3 | 2, 2); the idea it introduces and a teaching note of
// at most 80 characters.
//
// Every recipe uses only ideas introduced by its band or an earlier one (spec "Ideas"): band index 0 `tune`, `slide`;
// 1 `rock`, `detour`; 2 `shadow`, `duet`; 3 `depth`, `beacon`; 4 `trio`, `stride`. The recipes were found on an exact
// model of the committed rules by the lead's scripts (`authored.json`, drawn with each band's generator from
// `SeededRandom(derive(derive(S, 1000 + i), k))`): each has exactly one weaving placement, the hidden one, at the
// stated fewest moves, and as written its probe is settled, so the compiler's authored check runs 0 repair rounds. The
// compiler's authored check (the twin test, the repair loop with 0 rounds, the "ww-key" level, acceptance with moves
// 1 … 12 and the recipe's own slack, the idea check against its band, the seen check) is the proof; a failing recipe
// refuses the whole compilation. No recipe is copied from another game.
//
// Per band (authored first, second): moves 1, 2 | 3, 4 | 3, 3 | 5, 5 | 7, 8; budget = moves + slack 5, 6 | 7, 8 |
// 6, 6 | 8, 8 | 9, 10; contrasts s0 +1, s0 x | s0 x, s0 x | s0 y, s0 Y | s0 x, s1 x | s0 +1, s0 +1 (spec table).

import VisualCoreMath

extension WeaveCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Authored recipes"): `tune`, `slide` | `rock`, `detour`
    /// | `shadow`, `duet` | `depth`, `beacon` | `trio`, `stride`.
    ///
    /// `target` and `start` hold one cell and one phase (0 … 11) per source in source order. Moves 1, 2 | 3, 4 | 3, 3 |
    /// 5, 5 | 7, 8; slack 4 | 4 | 3 | 3 | 2. Built once; deterministic. Cost: O(1).
    static let standardAuthored: [WeaveRecipe] = authoredBandOne() + authoredBandTwo() + authoredBandThree()
        + authoredBandFour() + authoredBandFive()

    /// The weave state of `cells` (each [x, y, z]) and `phases`, in source order. Cost: O(sources).
    static func authoredState(_ cells: [[Int]], _ phases: [Int]) -> WeaveState {
        var positions: [GridPoint] = []
        for cell in cells { positions.append(WavefrontWeaverLevel.point(cell)) }
        return WeaveState(positions: positions, phases: phases)
    }

    /// Band index 0: `tune`, `slide`. Cost: O(1).
    private static func authoredBandOne() -> [WeaveRecipe] {
        // Authored 1 (tune): 3 × 3 × 1, λ 12; s0 dial hidden (0,0,0) p10; targets (2,0,0), (1,1,0); start (0,0,0)
        // p11; 1 move (s0 −1), budget 5; contrast s0 +1 "unwoven:0,1:".
        let a01: WeaveRecipe = WeaveRecipe(
            size: [3, 3, 1], wavelength: 12, anchored: [0], locked: [],
            rockCells: [], targetCells: [[2, 0, 0], [1, 1, 0]], forbiddenCells: [],
            target: authoredState([[0, 0, 0]], [10]),
            start: authoredState([[0, 0, 0]], [11]),
            slack: 4, idea: .tune,
            note: "Turn the dial until the waves meet in phase on the marked cell.")
        // Authored 2 (slide): 4 × 3 × 1, λ 12; s0 glider hidden (1,2,0) p10; targets (3,2,0), (0,1,0), (2,1,0); start
        // (0,1,0) p10; 2 moves (s0 x, s0 y), budget 6; contrast s0 x "unwoven:0,1,2:".
        let a02: WeaveRecipe = WeaveRecipe(
            size: [4, 3, 1], wavelength: 12, anchored: [], locked: [0],
            rockCells: [], targetCells: [[3, 2, 0], [0, 1, 0], [2, 1, 0]], forbiddenCells: [],
            target: authoredState([[1, 2, 0]], [10]),
            start: authoredState([[0, 1, 0]], [10]),
            slack: 4, idea: .slide,
            note: "Slide the source: its distance sets when its crest arrives.")
        return [a01, a02]
    }

    /// Band index 1: `rock`, `detour`. Cost: O(1).
    private static func authoredBandTwo() -> [WeaveRecipe] {
        // Authored 3 (rock): 4 × 3 × 1, λ 12; s0 glider hidden (1,1,0) p11; rock (0,2,0); targets (1,2,0), (1,0,0);
        // start (3,2,0) p11; 3 moves (s0 X ×2, s0 Y), budget 7; contrast s0 x "unwoven:0,1:".
        let a03: WeaveRecipe = WeaveRecipe(
            size: [4, 3, 1], wavelength: 12, anchored: [], locked: [0],
            rockCells: [[0, 2, 0]], targetCells: [[1, 2, 0], [1, 0, 0]], forbiddenCells: [],
            target: authoredState([[1, 1, 0]], [11]),
            start: authoredState([[3, 2, 0]], [11]),
            slack: 4, idea: .rock,
            note: "Rocks block a source's path; waves pass over them.")
        // Authored 4 (detour): 4 × 3 × 1, λ 12; s0 glider hidden (2,2,0) p9; rocks (3,1,0), (0,2,0), (2,1,0); targets
        // (3,0,0), (0,1,0); start (2,0,0) p9; 4 moves (s0 X, s0 y ×2, s0 x: the rock at (2,1,0) stands between start
        // and target, 4 steps for a distance of 2), budget 8; contrast s0 x "unwoven:0,1:".
        let a04: WeaveRecipe = WeaveRecipe(
            size: [4, 3, 1], wavelength: 12, anchored: [], locked: [0],
            rockCells: [[3, 1, 0], [0, 2, 0], [2, 1, 0]], targetCells: [[3, 0, 0], [0, 1, 0]], forbiddenCells: [],
            target: authoredState([[2, 2, 0]], [9]),
            start: authoredState([[2, 0, 0]], [9]),
            slack: 4, idea: .detour,
            note: "When a rock stands in line, walk around it.")
        return [a03, a04]
    }

    /// Band index 2: `shadow`, `duet`. Cost: O(1).
    private static func authoredBandThree() -> [WeaveRecipe] {
        // Authored 5 (shadow): 4 × 4 × 1, λ 12; s0 glider hidden (3,0,0) p7; target (1,3,0); forbidden (1,0,0); start
        // (0,0,0) p7; 3 moves (s0 x ×3), budget 6; contrast s0 y "unwoven:0:".
        let a05: WeaveRecipe = WeaveRecipe(
            size: [4, 4, 1], wavelength: 12, anchored: [], locked: [0],
            rockCells: [], targetCells: [[1, 3, 0]], forbiddenCells: [[1, 0, 0]],
            target: authoredState([[3, 0, 0]], [7]),
            start: authoredState([[0, 0, 0]], [7]),
            slack: 3, idea: .shadow,
            note: "A forbidden cell must stay dark: no bright node may land there.")
        // Authored 6 (duet): 4 × 3 × 1, λ 12; s0 glider hidden (0,2,0) p0 (on its own target), s1 dial hidden (2,1,0)
        // p9; rocks (2,0,0), (1,2,0); target (0,2,0); start (0,1,0) p0, (2,1,0) p7; 3 moves (s0 y, s1 +1 ×2), budget 6;
        // contrast s0 Y "unwoven:0:".
        let a06: WeaveRecipe = WeaveRecipe(
            size: [4, 3, 1], wavelength: 12, anchored: [1], locked: [0],
            rockCells: [[2, 0, 0], [1, 2, 0]], targetCells: [[0, 2, 0]], forbiddenCells: [],
            target: authoredState([[0, 2, 0], [2, 1, 0]], [0, 9]),
            start: authoredState([[0, 1, 0], [2, 1, 0]], [0, 7]),
            slack: 3, idea: .duet,
            note: "Two sources: the contour lights only where both crests arrive.")
        return [a05, a06]
    }

    /// Band index 3: `depth`, `beacon`. Cost: O(1).
    private static func authoredBandFour() -> [WeaveRecipe] {
        // Authored 7 (depth): 4 × 3 × 2, λ 12; s0 glider hidden (0,2,0) p8; rocks (1,1,1), (1,0,1); targets (3,1,0),
        // (2,1,1), (2,0,0); forbidden (3,2,0); start (3,1,1) p8; 5 moves (s0 y, s0 X ×3, s0 Z), budget 8; contrast s0 x
        // "unwoven:0,1,2:".
        let a07: WeaveRecipe = WeaveRecipe(
            size: [4, 3, 2], wavelength: 12, anchored: [], locked: [0],
            rockCells: [[1, 1, 1], [1, 0, 1]], targetCells: [[3, 1, 0], [2, 1, 1], [2, 0, 0]],
            forbiddenCells: [[3, 2, 0]],
            target: authoredState([[0, 2, 0]], [8]),
            start: authoredState([[3, 1, 1]], [8]),
            slack: 3, idea: .depth,
            note: "The lattice has layers: waves travel up and down too.")
        // Authored 8 (beacon): 4 × 4 × 2, λ 12; s0 beacon (3,0,1) p8, s1 glider hidden (0,2,0) p10; targets (2,2,0),
        // (0,0,0), (1,1,0), (0,1,1); forbidden (1,0,1), (3,3,0); start (3,0,1) p8, (3,3,1) p10; 5 moves (s1 X ×3, s1 Y,
        // s1 Z), budget 8; contrast s1 x "unwoven:0,1,2,3:".
        let a08: WeaveRecipe = WeaveRecipe(
            size: [4, 4, 2], wavelength: 12, anchored: [0], locked: [0, 1],
            rockCells: [], targetCells: [[2, 2, 0], [0, 0, 0], [1, 1, 0], [0, 1, 1]],
            forbiddenCells: [[1, 0, 1], [3, 3, 0]],
            target: authoredState([[3, 0, 1], [0, 2, 0]], [8, 10]),
            start: authoredState([[3, 0, 1], [3, 3, 1]], [8, 10]),
            slack: 3, idea: .beacon,
            note: "A beacon never moves or turns; tune the others to it.")
        return [a07, a08]
    }

    /// Band index 4: `trio`, `stride`. Cost: O(1).
    private static func authoredBandFive() -> [WeaveRecipe] {
        // Authored 9 (trio): 4 × 4 × 2, λ 12; s0 dial hidden (3,3,1) p7, s1 glider hidden (3,0,1) p8, s2 dial hidden
        // (3,1,1) p9; rocks (2,1,0), (0,0,0), (2,3,1); targets (1,1,0), (0,1,1); forbidden (0,2,0), (0,1,0), (2,0,0);
        // start (3,3,1) p3, (3,1,0) p8, (3,1,1) p10; 7 moves (s0 +1 ×4, s1 Y, s1 z, s2 −1), budget 9; contrast s0 +1
        // "unwoven:0,1:".
        let a09: WeaveRecipe = WeaveRecipe(
            size: [4, 4, 2], wavelength: 12, anchored: [0, 2], locked: [1],
            rockCells: [[2, 1, 0], [0, 0, 0], [2, 3, 1]], targetCells: [[1, 1, 0], [0, 1, 1]],
            forbiddenCells: [[0, 2, 0], [0, 1, 0], [2, 0, 0]],
            target: authoredState([[3, 3, 1], [3, 0, 1], [3, 1, 1]], [7, 8, 9]),
            start: authoredState([[3, 3, 1], [3, 1, 0], [3, 1, 1]], [3, 8, 10]),
            slack: 2, idea: .trio,
            note: "Three sources, one contour.")
        // Authored 10 (stride): 4 × 4 × 3, λ 6; s0 dial hidden (1,1,1) p10, s1 glider hidden (3,3,0) p0, s2 beacon
        // (0,3,0) p2; rocks (2,3,2), (0,0,1); targets (1,1,2), (1,0,1); forbidden (2,2,2); start (1,1,1) p6,
        // (3,1,2) p0, (0,3,0) p2; 8 moves (s0 +1 ×4, s1 y ×2, s1 Z ×2), budget 10; contrast s0 +1 "unwoven:0,1:".
        let a10: WeaveRecipe = WeaveRecipe(
            size: [4, 4, 3], wavelength: 6, anchored: [0, 2], locked: [1, 2],
            rockCells: [[2, 3, 2], [0, 0, 1]], targetCells: [[1, 1, 2], [1, 0, 1]], forbiddenCells: [[2, 2, 2]],
            target: authoredState([[1, 1, 1], [3, 3, 0], [0, 3, 0]], [10, 0, 2]),
            start: authoredState([[1, 1, 1], [3, 1, 2], [0, 3, 0]], [6, 0, 2]),
            slack: 2, idea: .stride,
            note: "Shorter waves: bright rings repeat every few cells.")
        return [a09, a10]
    }
}
