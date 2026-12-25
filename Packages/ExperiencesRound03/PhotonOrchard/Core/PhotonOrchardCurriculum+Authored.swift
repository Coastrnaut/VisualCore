// PhotonOrchardCurriculum+Authored — feature R03-G17-03 T-R03G1703-019 (agent B) (spec "Authored recipes", "Ideas",
// band table; contracts/curriculum.md). The 10 authored teaching recipes of Photon Orchard, the first 2 of each band
// in band order, which the standard manifest (`PhotonCurriculumManifest.standard`) reads. Each is a fixed recipe: the
// lattice size (x, y, z); every emitter as cell, direction raw value (0 +x, 1 +y, 2 +z, 3 −x, 4 −y, 5 −z) and hue
// 0 … 11; every prism as cell and hue shift 0 … 11, in prism order p0, p1, …; the pinned prisms (sorted); every fruit
// as cell and target hue; the leaves; the hidden target (one direction per prism, the prism's target direction of the
// spec table) and the start (the level's prism directions; pinned prisms equal to the target); the slack
// (budget − moves: the band's slack); the idea it introduces and a teaching note of at most 80 characters.
//
// Every recipe uses only ideas introduced by its band or an earlier one (spec "Ideas"): band index 0 `aim`, `wrap`;
// 1 `tint`, `pinned`; 2 `pair`, `leaf`; 3 `lift`, `bruise`; 4 `trio`, `grove`. The recipes were found on an exact
// model of the committed rules by the lead's scripts (`authored.json`, drawn with each band's generator from the
// manifest seed): each has exactly one solving setting, the target, at the stated fewest moves, and none needed a
// repair round, so the compiler's authored check runs 0 rounds. The compiler's authored check (the twin test, the
// repair loop with 0 rounds, the "po-key" level, acceptance with moves 1 … 12 and the recipe's own slack, the idea
// check against its band, the seen check) is the proof; a failing recipe refuses the whole compilation. No recipe is
// copied from another game.
//
// Per band (authored first, second): moves 1, 2 | 3, 3 | 5, 5 | 5, 6 | 7, 7; budget = moves + slack 5, 6 | 7, 7 |
// 8, 8 | 8, 9 | 9, 9; contrasts p0 +1 `unripe:0::0` except authored 8 (p1 +1 `unripe:0:1:`) and authored 9 (p1 +1
// `unripe:0::0`) (spec table).

extension PhotonCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Authored recipes"): `aim`, `wrap` | `tint`,
    /// `pinned` | `pair`, `leaf` | `lift`, `bruise` | `trio`, `grove`.
    ///
    /// `target` and `start` hold one direction (0 … 5) per prism in prism order; pinned prisms keep their target in
    /// the start. Moves 1, 2 | 3, 3 | 5, 5 | 5, 6 | 7, 7; slack 4 | 4 | 3 | 3 | 2. Built once; deterministic.
    /// Cost: O(1).
    static let standardAuthored: [PhotonRecipe] = authoredBandOne() + authoredBandTwo() + authoredBandThree()
        + authoredBandFour() + authoredBandFive()

    /// Band index 0: `aim`, `wrap`. Cost: O(1).
    private static func authoredBandOne() -> [PhotonRecipe] {
        // Authored 1 (aim): 3 × 3 × 1, one emitter (1,1,0) −y h7, one prism (1,0,0) s0 −x, fruit (0,0,0) h7; 1 move
        // (p0 +1), budget 5; contrast p0 +1 "unripe:0::0".
        let a01: PhotonRecipe = PhotonRecipe(
            size: [3, 3, 1],
            emitterCells: [[1, 1, 0]], emitterDirections: [4], emitterHues: [7],
            prismCells: [[1, 0, 0]], prismShifts: [0], pinned: [],
            fruitCells: [[0, 0, 0]], fruitHues: [7],
            leafCells: [],
            target: PhotonSetting(directions: [3]),
            start: PhotonSetting(directions: [2]),
            slack: 4, idea: .aim,
            note: "Turn the prism until its beam lands on the fruit.")
        // Authored 2 (wrap): 3 × 3 × 1, emitter (1,0,0) +y h1, prism (1,2,0) s0 +x, fruit (2,2,0) h1; 2 moves (p0 +1
        // ×2, 5 → 0, the wrap), budget 6; contrast p0 +1 "unripe:0::0".
        let a02: PhotonRecipe = PhotonRecipe(
            size: [3, 3, 1],
            emitterCells: [[1, 0, 0]], emitterDirections: [1], emitterHues: [1],
            prismCells: [[1, 2, 0]], prismShifts: [0], pinned: [],
            fruitCells: [[2, 2, 0]], fruitHues: [1],
            leafCells: [],
            target: PhotonSetting(directions: [0]),
            start: PhotonSetting(directions: [4]),
            slack: 4, idea: .wrap,
            note: "Directions wrap: one more turn past down-z points along +x again.")
        return [a01, a02]
    }

    /// Band index 1: `tint`, `pinned`. Cost: O(1).
    private static func authoredBandTwo() -> [PhotonRecipe] {
        // Authored 3 (tint): 4 × 3 × 1, emitter (2,1,0) −x h11; prisms (0,1,0) s10 −y, (0,0,0) s7 +x pinned, (1,0,0)
        // s1 +x pinned, (3,2,0) s4 −z pinned; fruit (3,0,0) h5; 3 moves (p0 +1 ×3), budget 7; contrast p0 +1
        // "unripe:0::0".
        let a03: PhotonRecipe = PhotonRecipe(
            size: [4, 3, 1],
            emitterCells: [[2, 1, 0]], emitterDirections: [3], emitterHues: [11],
            prismCells: [[0, 1, 0], [0, 0, 0], [1, 0, 0], [3, 2, 0]], prismShifts: [10, 7, 1, 4], pinned: [1, 2, 3],
            fruitCells: [[3, 0, 0]], fruitHues: [5],
            leafCells: [],
            target: PhotonSetting(directions: [4, 0, 0, 5]),
            start: PhotonSetting(directions: [1, 0, 0, 5]),
            slack: 4, idea: .tint,
            note: "Glass shifts the colour; a fruit ripens only in its own hue.")
        // Authored 4 (pinned): 5 × 4 × 1, emitter (1,3,0) −x h6; prisms (0,3,0) s8 −y, (0,1,0) s10 −y pinned, (0,0,0)
        // s6 +x pinned, (1,1,0) s4 −z pinned; fruit (1,0,0) h6; 3 moves (p0 +1 ×3), budget 7; contrast p0 +1
        // "unripe:0::0".
        let a04: PhotonRecipe = PhotonRecipe(
            size: [5, 4, 1],
            emitterCells: [[1, 3, 0]], emitterDirections: [3], emitterHues: [6],
            prismCells: [[0, 3, 0], [0, 1, 0], [0, 0, 0], [1, 1, 0]], prismShifts: [8, 10, 6, 4], pinned: [1, 2, 3],
            fruitCells: [[1, 0, 0]], fruitHues: [6],
            leafCells: [],
            target: PhotonSetting(directions: [4, 4, 0, 5]),
            start: PhotonSetting(directions: [1, 4, 0, 5]),
            slack: 4, idea: .pinned,
            note: "A pinned prism cannot be turned; route the light around it.")
        return [a03, a04]
    }

    /// Band index 2: `pair`, `leaf`. Cost: O(1).
    private static func authoredBandThree() -> [PhotonRecipe] {
        // Authored 5 (pair): 5 × 5 × 1, emitter (1,1,0) +x h11; prisms (2,1,0) s0 −y, (2,0,0) s5 −x, (1,3,0) s6 +z
        // pinned; fruit (0,0,0) h4; 5 moves (p0 +1 ×2, p1 +1 ×3), budget 8; contrast p0 +1 "unripe:0::0".
        let a05: PhotonRecipe = PhotonRecipe(
            size: [5, 5, 1],
            emitterCells: [[1, 1, 0]], emitterDirections: [0], emitterHues: [11],
            prismCells: [[2, 1, 0], [2, 0, 0], [1, 3, 0]], prismShifts: [0, 5, 6], pinned: [2],
            fruitCells: [[0, 0, 0]], fruitHues: [4],
            leafCells: [],
            target: PhotonSetting(directions: [4, 3, 2]),
            start: PhotonSetting(directions: [2, 0, 2]),
            slack: 3, idea: .pair,
            note: "Two free prisms: set the first, then follow the beam to the second.")
        // Authored 6 (leaf): 5 × 5 × 1, emitter (1,0,0) +y h6; prisms (1,3,0) s6 +x, (4,3,0) s7 −y, (3,4,0) s10 +y
        // pinned; fruit (4,2,0) h7; leaves (2,1,0), (1,4,0); 5 moves (p0 +1 ×3, p1 −1 ×2), budget 8; contrast p0 +1
        // "unripe:0::0" (the turned beam ends in the leaf at (2,1,0)).
        let a06: PhotonRecipe = PhotonRecipe(
            size: [5, 5, 1],
            emitterCells: [[1, 0, 0]], emitterDirections: [1], emitterHues: [6],
            prismCells: [[1, 3, 0], [4, 3, 0], [3, 4, 0]], prismShifts: [6, 7, 10], pinned: [2],
            fruitCells: [[4, 2, 0]], fruitHues: [7],
            leafCells: [[2, 1, 0], [1, 4, 0]],
            target: PhotonSetting(directions: [0, 4, 1]),
            start: PhotonSetting(directions: [3, 0, 1]),
            slack: 3, idea: .leaf,
            note: "Leaves swallow light: a beam that touches foliage is lost.")
        return [a05, a06]
    }

    /// Band index 3: `lift`, `bruise`. Cost: O(1).
    private static func authoredBandFour() -> [PhotonRecipe] {
        // Authored 7 (lift): 4 × 3 × 2, emitters (1,0,0) +z h4, (0,2,1) −z h0; prisms (1,0,1) s6 +y, (1,1,1) s10 +y,
        // (0,2,0) s3 +x pinned, (3,0,0) s9 +y pinned; fruits (1,2,1) h8, (1,2,0) h3; leaves (2,2,0), (0,0,0), (2,1,1);
        // 5 moves (p0 +1 ×2, p1 +1 ×3), budget 8; contrast p0 +1 "unripe:0::0".
        let a07: PhotonRecipe = PhotonRecipe(
            size: [4, 3, 2],
            emitterCells: [[1, 0, 0], [0, 2, 1]], emitterDirections: [2, 5], emitterHues: [4, 0],
            prismCells: [[1, 0, 1], [1, 1, 1], [0, 2, 0], [3, 0, 0]], prismShifts: [6, 10, 3, 9], pinned: [2, 3],
            fruitCells: [[1, 2, 1], [1, 2, 0]], fruitHues: [8, 3],
            leafCells: [[2, 2, 0], [0, 0, 0], [2, 1, 1]],
            target: PhotonSetting(directions: [1, 1, 0, 1]),
            start: PhotonSetting(directions: [5, 4, 0, 1]),
            slack: 3, idea: .lift,
            note: "The orchard has height: beams climb and fall between layers.")
        // Authored 8 (bruise): 3 × 3 × 3, emitters (2,2,1) +z h6, (1,1,1) +x h11; prisms (2,2,2) s5 −y pinned,
        // (2,1,2) s2 −y, (2,1,1) s9 −z, (1,0,1) s10 +z pinned; fruits (2,0,2) h1, (2,1,0) h8; leaves (0,2,2), (0,0,0);
        // 6 moves (p1 +1 ×3, p2 +1 ×3), budget 9; contrast p1 +1 "unripe:0:1:" (beam 1 lands on fruit 0).
        let a08: PhotonRecipe = PhotonRecipe(
            size: [3, 3, 3],
            emitterCells: [[2, 2, 1], [1, 1, 1]], emitterDirections: [2, 0], emitterHues: [6, 11],
            prismCells: [[2, 2, 2], [2, 1, 2], [2, 1, 1], [1, 0, 1]], prismShifts: [5, 2, 9, 10], pinned: [0, 3],
            fruitCells: [[2, 0, 2], [2, 1, 0]], fruitHues: [1, 8],
            leafCells: [[0, 2, 2], [0, 0, 0]],
            target: PhotonSetting(directions: [4, 4, 5, 2]),
            start: PhotonSetting(directions: [4, 1, 2, 2]),
            slack: 3, idea: .bruise,
            note: "A beam that lands on the wrong fruit bruises it.")
        return [a07, a08]
    }

    /// Band index 4: `trio`, `grove`. Cost: O(1).
    private static func authoredBandFive() -> [PhotonRecipe] {
        // Authored 9 (trio): 5 × 4 × 3, emitters (3,0,0) +y h2, (0,2,2) −z h6; prisms (3,3,0) s0 +x pinned, (4,3,0)
        // s2 +z, (0,2,0) s1 +x, (1,2,0) s3 +z; fruits (4,3,1) h4, (1,2,2) h10; leaves (4,2,1), (1,0,0), (2,0,0),
        // (2,1,2); 7 moves (p1 +1 ×3, p2 +1 ×3, p3 +1), budget 9; contrast p1 +1 "unripe:0::0".
        let a09: PhotonRecipe = PhotonRecipe(
            size: [5, 4, 3],
            emitterCells: [[3, 0, 0], [0, 2, 2]], emitterDirections: [1, 5], emitterHues: [2, 6],
            prismCells: [[3, 3, 0], [4, 3, 0], [0, 2, 0], [1, 2, 0]], prismShifts: [0, 2, 1, 3], pinned: [0],
            fruitCells: [[4, 3, 1], [1, 2, 2]], fruitHues: [4, 10],
            leafCells: [[4, 2, 1], [1, 0, 0], [2, 0, 0], [2, 1, 2]],
            target: PhotonSetting(directions: [0, 2, 0, 2]),
            start: PhotonSetting(directions: [0, 5, 3, 1]),
            slack: 2, idea: .trio,
            note: "Three free prisms, one orchard.")
        // Authored 10 (grove): 5 × 4 × 3, emitters (1,3,1) −z h9, (2,2,1) −y h5, (0,2,2) +y h1; prisms (1,3,0) s0 −x,
        // (2,0,1) s11 +z, (0,3,2) s2 −z; fruits (0,3,0) h9, (2,0,2) h4, (0,3,1) h3; leaves (1,2,2), (0,0,2), (4,1,1),
        // (2,3,0); 7 moves (p0 +1 ×3, p1 −1 ×2, p2 −1 ×2), budget 9; contrast p0 +1 "unripe:0::0".
        let a10: PhotonRecipe = PhotonRecipe(
            size: [5, 4, 3],
            emitterCells: [[1, 3, 1], [2, 2, 1], [0, 2, 2]], emitterDirections: [5, 4, 1], emitterHues: [9, 5, 1],
            prismCells: [[1, 3, 0], [2, 0, 1], [0, 3, 2]], prismShifts: [0, 11, 2], pinned: [],
            fruitCells: [[0, 3, 0], [2, 0, 2], [0, 3, 1]], fruitHues: [9, 4, 3],
            leafCells: [[1, 2, 2], [0, 0, 2], [4, 1, 1], [2, 3, 0]],
            target: PhotonSetting(directions: [3, 2, 5]),
            start: PhotonSetting(directions: [0, 4, 1]),
            slack: 2, idea: .grove,
            note: "Three beams, three fruits: every one must ripen at once.")
        return [a09, a10]
    }
}
