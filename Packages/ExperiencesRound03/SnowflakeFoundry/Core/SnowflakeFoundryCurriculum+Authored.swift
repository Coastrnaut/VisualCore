// SnowflakeFoundryCurriculum+Authored — feature R03-G24-03 T-R03G2403-017 (agent C) (FR-R03G2403-002, -008; contract
// specs/r03-g24-03-procedural-level-compiler-and-autho/contracts/compiler.md §Standard manifest). The standard manifest
// of Snowflake Foundry: id, seed, the five band shapes and the ten authored teaching recipes, two at the start of each
// band. A recipe stores a search index k, not a level: the compiler draws one candidate from
// `derive(derive(S, 1000 + i), k)`, i = 2 · band + position, and refuses the whole compilation when the level fails
// acceptance, lacks the recipe's idea or, at position 0, uses the idea of the band's second recipe. The indices are the
// least that pass in the lead's independent model (research D6): 7, 0 | 67, 9 | 28, 8 | 39, 31 | 36, 12. Every note is
// true of its level. The one trap on an invalid manifest stands here, behind the manifest tests.

extension SnowflakeFoundryCurriculumManifest {
    /// The standard catalog id: "snowflake-foundry" (the only id the decoder accepts).
    static let standardID: String = "snowflake-foundry"

    /// The standard seed: the archived manifest's first-row seed 9189efbd1b22 read as a UInt64 (round3.md, first row of
    /// R03-G24). Never changed after the digest pin.
    static let standardSeed: UInt64 = 0x0000_9189_efbd_1b22

    /// The standard curriculum: id "snowflake-foundry", seed 0x0000_9189_efbd_1b22, the five band shapes and the ten
    /// authored recipes.
    ///
    /// Range: one fixed value, built once per process. Cost: the manifest checks once, O(shapes + recipes).
    /// Deterministic.
    public static let standard: SnowflakeFoundryCurriculumManifest = {
        do {
            return try SnowflakeFoundryCurriculumManifest(id: standardID, seed: standardSeed, shapes: standardShapes,
                                                          authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The five band shapes in band order: first-frost, twin-seeds, facet-walls, long-growth, full-dendrite.
    /// Cost: built once. Deterministic.
    static let standardShapes: [SnowflakeFoundryBandShape] = {
        var shapes: [SnowflakeFoundryBandShape] = []
        shapes.append(SnowflakeFoundryBandShape(
            name: "first-frost", bounds: 2...3, regular: true, seeds: 1...1, ticks: 1...3, growth: 3,
            prelocked: [3, 4, 5], mostLocked: 5, walk: 1...2, moves: 1...2, slack: 4, attempts: 2_000,
            ideas: [.lock, .freeze]))
        shapes.append(SnowflakeFoundryBandShape(
            name: "twin-seeds", bounds: 2...4, regular: true, seeds: 1...2, ticks: 2...4, growth: 4,
            prelocked: [3, 4, 5], mostLocked: 4, walk: 2...3, moves: 2...3, slack: 4, attempts: 2_000,
            ideas: [.twin, .thaw]))
        shapes.append(SnowflakeFoundryBandShape(
            name: "facet-walls", bounds: 2...4, regular: false, seeds: 1...2, ticks: 3...5, growth: 5,
            prelocked: [5], mostLocked: 3, walk: 3...4, moves: 3...4, slack: 3, attempts: 4_000,
            ideas: [.facet, .crowd]))
        shapes.append(SnowflakeFoundryBandShape(
            name: "long-growth", bounds: 3...4, regular: false, seeds: 1...3, ticks: 4...7, growth: 6,
            prelocked: [5], mostLocked: 2, walk: 4...5, moves: 4...5, slack: 3, attempts: 6_000,
            ideas: [.long, .trio]))
        shapes.append(SnowflakeFoundryBandShape(
            name: "full-dendrite", bounds: 3...6, regular: false, seeds: 1...3, ticks: 4...8, growth: 8,
            prelocked: [], mostLocked: 1, walk: 5...6, moves: 5...6, slack: 2, attempts: 10_000,
            ideas: [.wide, .hexad]))
        return shapes
    }()

    /// The ten authored recipes, two per band in band order. Cost: built once. Deterministic.
    static let standardAuthored: [SnowflakeFoundryRecipe] = [
        // sf-001: locks 2, 3, 4, 5; the witness sets dial 1 to 0 (inert). 1 move, budget 5.
        SnowflakeFoundryRecipe(band: 0, position: 0, idea: .lock,
                               note: "A locked dial cannot change: turn a free one to inert.", search: 7),
        // sf-002: the witness sets dial 0 to 1 (freeze). 1 move, budget 5.
        SnowflakeFoundryRecipe(band: 0, position: 1, idea: .freeze,
                               note: "Set a dial to freeze so frost spreads where that many neighbours touch.",
                               search: 0),
        // sf-021: seeds 1.1 and 0.2. 2 moves, budget 6.
        SnowflakeFoundryRecipe(band: 1, position: 0, idea: .twin,
                               note: "Two seeds now: their frost meets and counts more neighbours.", search: 67),
        // sf-022: the witness sets dial 2 to 2 (thaw). 2 moves, budget 6.
        SnowflakeFoundryRecipe(band: 1, position: 1, idea: .thaw,
                               note: "A thaw dial melts grown ice back; seeds never melt.", search: 9),
        // sf-041: mould 4,2,3,4,4,4. 3 moves, budget 6.
        SnowflakeFoundryRecipe(band: 2, position: 0, idea: .facet,
                               note: "The mould is uneven: its walls stop the frost on some sides first.",
                               search: 28),
        // sf-042: dial 3 (four neighbours) is free, dials 4 and 5 are locked. 3 moves, budget 6.
        SnowflakeFoundryRecipe(band: 2, position: 1, idea: .crowd,
                               note: "The four-neighbour dial is free now: crowded cells can freeze or thaw.",
                               search: 8),
        // sf-061: 6 ticks. 4 moves, budget 7.
        SnowflakeFoundryRecipe(band: 3, position: 0, idea: .long,
                               note: "Six ticks or more: early choices echo through a longer growth.", search: 39),
        // sf-062: seeds 1.-1, 2.-1 and 1.2. 4 moves, budget 7.
        SnowflakeFoundryRecipe(band: 3, position: 1, idea: .trio,
                               note: "Three seeds grow at once; find the one rule all three obey.", search: 31),
        // sf-081: mould 5,5,6,4,4,6. 5 moves, budget 7.
        SnowflakeFoundryRecipe(band: 4, position: 0, idea: .wide,
                               note: "A wide mould gives long arms room to branch.", search: 36),
        // sf-082: no dial is locked. 6 moves, budget 8.
        SnowflakeFoundryRecipe(band: 4, position: 1, idea: .hexad,
                               note: "The sixth dial is free: a cell ringed by ice can freeze or thaw.", search: 12)
    ]
}
