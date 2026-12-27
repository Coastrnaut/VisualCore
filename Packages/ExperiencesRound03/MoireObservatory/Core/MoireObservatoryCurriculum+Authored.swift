// MoireObservatoryCurriculum+Authored — feature R03-G22-03 T-R03G2203-008 (agent B) (FR-R03G2203-002, -003, -008; spec
// "Band shapes", "Ideas"; data-model.md §Band shapes and §Authored; contract
// specs/r03-g22-03-procedural-level-compiler-and-autho/contracts/compiler.md). The standard manifest of Moire
// Observatory: the catalog id, the seed, the five band shapes and the ten authored teaching recipes, the first 2 of
// each band in band order.
//
// A recipe stores its band, its position (0 or 1), the idea it teaches, a note of at most 80 characters and the search
// index k; the level itself is not stored: the compiler's `checkAuthored` builds it with one candidate drawn from
// `derive(derive(S, 1000 + i), k)`, i = 2 · band + position, and refuses the whole compilation if the candidate is
// rejected, lacks the recipe's idea or, at position 0, uses the idea of the band's second recipe. The search indices
// were found by the lead's model (k from 0): 20, 19 | 0, 6 | 4, 7 | 263, 0 | 6, 7. Each note is true of its level (the
// lead's model, research D11). Moves of bands 3 … 5 hold one value (research D4). No recipe is copied from another
// game.

extension MoireObservatoryCurriculumManifest {
    /// The standard catalog id: "moire-observatory" (the only id the decoder accepts).
    static let standardID: String = "moire-observatory"

    /// The standard seed: 0x0000_2882_fa55_8351, the archived manifest's first-row seed 2882fa558351 read as a UInt64
    /// (round3.md line 24288). Never changed after the digest pin.
    static let standardSeed: UInt64 = 0x0000_2882_fa55_8351

    /// The standard curriculum: id "moire-observatory", seed 0x0000_2882_fa55_8351, the 5 band shapes of the spec and
    /// the 10 authored teaching recipes in band order.
    ///
    /// Range: one fixed value. Built once per process; a refusal would be a programming error (the manifest tests prove
    /// it valid). Cost: the manifest checks once, O(shapes + recipes). Deterministic.
    public static let standard: MoireObservatoryCurriculumManifest = {
        do {
            return try MoireObservatoryCurriculumManifest(id: standardID, seed: standardSeed, shapes: standardShapes,
                                                          authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The 5 band shapes of data-model.md §Band shapes: first-light, three-lattices, locked-sky, wide-field,
    /// full-observatory. Built once; deterministic. Cost: O(1).
    static let standardShapes: [MoireObservatoryBandShape] = [
        MoireObservatoryBandShape(name: "first-light", layers: 2, prelocked: 0, mostLocked: 0, sides: 4...6,
                                  periods: 3...4, targets: 1...4, mostAllowance: 0, mostForbidden: 0, moves: 1...2,
                                  slack: 3, attempts: 2_000, ideas: [.turn, .slide]),
        MoireObservatoryBandShape(name: "three-lattices", layers: 3, prelocked: 0, mostLocked: 0, sides: 5...7,
                                  periods: 3...4, targets: 1...4, mostAllowance: 0, mostForbidden: 3, moves: 2...3,
                                  slack: 3, attempts: 4_000, ideas: [.trio, .veil]),
        MoireObservatoryBandShape(name: "locked-sky", layers: 3, prelocked: 1, mostLocked: 1, sides: 6...8,
                                  periods: 3...4, targets: 2...4, mostAllowance: 2, mostForbidden: 4, moves: 4...4,
                                  slack: 3, attempts: 6_000, ideas: [.lock, .stray]),
        MoireObservatoryBandShape(name: "wide-field", layers: 3, prelocked: 0, mostLocked: 1, sides: 9...12,
                                  periods: 3...6, targets: 2...4, mostAllowance: 3, mostForbidden: 5, moves: 5...5,
                                  slack: 2, attempts: 8_000, ideas: [.wide, .fine]),
        MoireObservatoryBandShape(name: "full-observatory", layers: 4, prelocked: 1, mostLocked: 1, sides: 9...12,
                                  periods: 3...6, targets: 2...8, mostAllowance: 4, mostForbidden: 6, moves: 6...6,
                                  slack: 2, attempts: 10_000, ideas: [.quartet, .cluster])
    ]

    /// The 10 authored recipes, 2 per band in band order: `turn`, `slide` | `trio`, `veil` | `lock`, `stray` | `wide`,
    /// `fine` | `quartet`, `cluster`; search indices 20, 19 | 0, 6 | 4, 7 | 263, 0 | 6, 7 (stored as an authored
    /// entry's `attempt`). Built once; deterministic. Cost: O(1).
    static let standardAuthored: [MoireObservatoryRecipe] = [
        // mo-001: turn without slide; 5 × 6, 1 move.
        MoireObservatoryRecipe(band: 0, position: 0, idea: .turn,
                               note: "Turn a lattice until its lines cross on every marked star.", search: 20),
        // mo-002: slide; 5 × 5, 2 moves.
        MoireObservatoryRecipe(band: 0, position: 1, idea: .slide,
                               note: "Slide a lattice: its lines shift sideways without turning.", search: 19),
        // mo-021: trio without veil; 5 × 7, 3 moves.
        MoireObservatoryRecipe(band: 1, position: 0, idea: .trio,
                               note: "Three lattices now: a star shines only where all three cross.", search: 0),
        // mo-022: veil; 7 × 7, 3 moves.
        MoireObservatoryRecipe(band: 1, position: 1, idea: .veil,
                               note: "A veiled point must stay dark: no star may shine there.", search: 6),
        // mo-041: lock without stray; 8 × 8, 4 moves.
        MoireObservatoryRecipe(band: 2, position: 0, idea: .lock,
                               note: "A locked lattice never moves: tune the others around it.", search: 4),
        // mo-042: stray; 6 × 6, 4 moves.
        MoireObservatoryRecipe(band: 2, position: 1, idea: .stray,
                               note: "A few stray stars may shine, up to the allowance shown.", search: 7),
        // mo-061: wide without fine; 9 × 9, 5 moves.
        MoireObservatoryRecipe(band: 3, position: 0, idea: .wide,
                               note: "The sky is wider now: the same rules over more points.", search: 263),
        // mo-062: fine; 10 × 9, 5 moves.
        MoireObservatoryRecipe(band: 3, position: 1, idea: .fine,
                               note: "A period of five or six spaces a lattice's lines further apart.", search: 0),
        // mo-081: quartet without cluster; 12 × 10, 6 moves.
        MoireObservatoryRecipe(band: 4, position: 0, idea: .quartet,
                               note: "Four lattices: every one must cross on each marked star.", search: 6),
        // mo-082: cluster; 10 × 12, 6 moves.
        MoireObservatoryRecipe(band: 4, position: 1, idea: .cluster,
                               note: "Five or more marked stars: reveal the whole constellation.", search: 7)
    ]
}
