// AuroraGeodeCurriculum+Authored — feature R03-G23-03 T-R03G2303-009 (agent A) (FR-R03G2303-002, -003, -009; spec
// §Band shapes, §Ideas, §Authored levels). The standard manifest of Aurora Geode: its id and seed, the five band
// shapes and the ten authored teaching recipes, the first two levels of each band in band order. A recipe stores its
// band, its position (0 or 1), the idea it teaches, a note of at most 80 characters and the search index k; the level
// itself is not stored: `AuroraGeodeCompiler.checkAuthored` builds it from the one candidate drawn from
// `derive(derive(S, 1000 + i), k)`, i = 2 · band + position, and refuses the whole compilation when the candidate is
// rejected, lacks the recipe's idea or, at position 0, uses the idea of the band's position-1 recipe.
//
// Search indices (found by the lead's model, k from 0): 149, 3 | 39, 7 | 4, 66 | 47, 100 | 657, 3. Moves 2, 1 | 2, 3 |
// 3, 3 | 4, 4 | 5, 5; budgets 5, 4 | 5, 6 | 6, 6 | 6, 6 | 7, 7. Each note is true of its level (spec checklist); a new
// wording is checked against the level and its witness first. The digest does not cover the notes, the stored bytes do.

extension AuroraGeodeCurriculumManifest {
    /// The standard catalog id: "aurora-geode" (the only id the decoder accepts).
    static let standardID: String = "aurora-geode"

    /// The standard seed: 0x0000_c05b_e896_f1c7, the archived manifest's first-row seed c05be896f1c7 read as a UInt64
    /// (round3.md, row 25353). Never changed after the digest pin.
    static let standardSeed: UInt64 = 0x0000_c05b_e896_f1c7

    /// The standard curriculum: id "aurora-geode", its fixed seed, the five band shapes of the spec and the ten
    /// authored teaching recipes.
    ///
    /// Range: one fixed value. Built and checked once per process; a refusal would be a programming error (a test
    /// proves the manifest valid). Cost: the manifest checks once, O(shapes + recipes). Deterministic.
    public static let standard: AuroraGeodeCurriculumManifest = {
        do {
            return try AuroraGeodeCurriculumManifest(id: standardID, seed: standardSeed, shapes: standardShapes,
                                                     authored: standardAuthored)
        } catch {
            preconditionFailure("the standard manifest is valid: \(error)")
        }
    }()

    /// The five band shapes of spec §Band shapes: first-light, two-lights, bevels, triad, deep-geode. Free sources
    /// (sources − locks) stay at most 2 in every band. Fixed by the model: any change moves later draws. Cost: O(1).
    static let standardShapes: [AuroraGeodeBandShape] = {
        var shapes: [AuroraGeodeBandShape] = []
        shapes.append(AuroraGeodeBandShape(
            name: "first-light", sides: 4...7, mostCut: 0, sources: 1...1, prelocked: 0...0, mostLocked: 0,
            walk: 1...3, moves: 1...2, slack: 3, attempts: 4_000, ideas: standardIdeas[0]))
        shapes.append(AuroraGeodeBandShape(
            name: "two-lights", sides: 4...6, mostCut: 0, sources: 2...2, prelocked: 0...0, mostLocked: 1,
            walk: 2...4, moves: 2...3, slack: 3, attempts: 4_000, ideas: standardIdeas[1]))
        shapes.append(AuroraGeodeBandShape(
            name: "bevels", sides: 5...7, mostCut: 2, sources: 2...2, prelocked: 0...0, mostLocked: 1,
            walk: 3...5, moves: 3...4, slack: 3, attempts: 6_000, ideas: standardIdeas[2]))
        shapes.append(AuroraGeodeBandShape(
            name: "triad", sides: 4...6, mostCut: 2, sources: 3...3, prelocked: 1...1, mostLocked: 2,
            walk: 4...7, moves: 4...5, slack: 2, attempts: 8_000, ideas: standardIdeas[3]))
        shapes.append(AuroraGeodeBandShape(
            name: "deep-geode", sides: 5...8, mostCut: 2, sources: 3...3, prelocked: 1...1, mostLocked: 2,
            walk: 5...9, moves: 5...6, slack: 2, attempts: 10_000, ideas: standardIdeas[4]))
        return shapes
    }()

    /// The ideas of each band, cumulative (spec §Band shapes, column "Ideas"): `turn`, `spill`; then also `twin`,
    /// `anchor`; `bevel`, `prism`; `trio`, `overlap`; `wide`, `trek`. The label of the band only: the idea gate reads
    /// `AuroraGeodeCompiler.introduction(of:)`. Cost: O(ideas).
    private static let standardIdeas: [Set<AuroraGeodeIdea>] = {
        let added: [[AuroraGeodeIdea]] = [[.turn, .spill], [.twin, .anchor], [.bevel, .prism], [.trio, .overlap],
                                          [.wide, .trek]]
        var result: [Set<AuroraGeodeIdea>] = []
        var current: Set<AuroraGeodeIdea> = []
        for ideas in added {
            for idea in ideas { current.insert(idea) }
            result.append(current)
        }
        return result
    }()

    /// The ten authored recipes, two per band in band order (spec §Authored levels). Cost: O(1). Deterministic.
    static let standardAuthored: [AuroraGeodeRecipe] = [
        // ag-001: turn without spill; moves 2, budget 5.
        AuroraGeodeRecipe(band: 0, position: 0, idea: .turn,
                          note: "Aim the light west: all three bands must reach the west face.", search: 149),
        // ag-002: spill; moves 1, budget 4.
        AuroraGeodeRecipe(band: 0, position: 1, idea: .spill,
                          note: "A band that meets a corner lights both faces at once.", search: 3),
        // ag-021: twin without anchor; moves 2, budget 5.
        AuroraGeodeRecipe(band: 1, position: 0, idea: .twin,
                          note: "Two free lights: either one may paint either half of the aurora.", search: 39),
        // ag-022: anchor; moves 3, budget 6.
        AuroraGeodeRecipe(band: 1, position: 1, idea: .anchor,
                          note: "A locked light stays put: work the other light around it.", search: 7),
        // ag-041: bevel without prism; moves 3, budget 6.
        AuroraGeodeRecipe(band: 2, position: 0, idea: .bevel,
                          note: "Cut corners are faces too: each of the three bevels wants one band.", search: 4),
        // ag-042: prism; moves 3, budget 6.
        AuroraGeodeRecipe(band: 2, position: 1, idea: .prism,
                          note: "All four corners cut: the crystal now has eight faces.", search: 66),
        // ag-061: trio without overlap; moves 4, budget 6.
        AuroraGeodeRecipe(band: 3, position: 0, idea: .trio,
                          note: "Three lights, one locked: the free two light all that it leaves dark.", search: 47),
        // ag-062: overlap; moves 4, budget 6.
        AuroraGeodeRecipe(band: 3, position: 1, idea: .overlap,
                          note: "Two lights may paint the same band; it still counts once.", search: 100),
        // ag-081: wide without trek; moves 5, budget 7.
        AuroraGeodeRecipe(band: 4, position: 0, idea: .wide,
                          note: "Eight wide, the widest crystal yet: both free lights must turn and walk.",
                          search: 657),
        // ag-082: trek; moves 5, budget 7.
        AuroraGeodeRecipe(band: 4, position: 1, idea: .trek,
                          note: "One light must cross the crystal: four steps before it settles.", search: 3)
    ]
}
