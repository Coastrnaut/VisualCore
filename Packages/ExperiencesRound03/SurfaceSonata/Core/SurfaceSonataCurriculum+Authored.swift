// SurfaceSonataCurriculum+Authored — feature R03-G14-03 (agent E) (spec clarify Q5, "Session 2026-12-25"; spec
// "Ideas", band table; contracts/curriculum.md). The 10 authored teaching recipes of Surface Sonata, the first 2 of
// each band in band order, which the standard manifest (`SonataCurriculumManifest.standard`) reads. Each is a fixed
// recipe: the amplitudes (one per patch), the pinned patches (sorted), the hidden target (one frequency 1 … 4 and one
// phase 0 … 11 per patch, pinned patches at their start), the beads (ascending samples of the 24-sample ring) with
// one cradle each (start sample, length), the start setting (the level's frequencies and phases), the band's slack,
// the idea it introduces and a teaching note of at most 80 characters.
//
// Every recipe uses only ideas introduced by its band or an earlier one (spec "Ideas"): band 1 `settle`, `wrap`;
// band 2 `stop`, `pinned`; band 3 `pair`, `chorus`; band 4 `wide`, `teeter`; band 5 `trio`, `clash`. The recipes were
// found on an exact model of the committed rules by the lead's scripts (.autonomy lead scripts g1403/auth.py): each
// has exactly one solving setting, the target, at the stated fewest moves. Authored 8's contrast teeters and the
// contrasts of authored 9 and 10 collide, so each contrast idea is shown by the band that introduces it. The
// compiler's authored check (the recipe's own slack, the repair loop, the idea check against its band, the seen
// check) is the proof; a failing recipe refuses the whole compilation. No recipe is copied from another game.
//
// Per band (authored first, second): moves 2, 3 | 4, 3 | 6, 5 | 8, 9 | 10, 12; budget = moves + slack
// 6, 7 | 8, 7 | 9, 8 | 11, 12 | 12, 14.

extension SonataCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec clarify Q5): `settle`, `wrap` | `stop`, `pinned` |
    /// `pair`, `chorus` | `wide`, `teeter` | `trio`, `clash`.
    ///
    /// `target` and `start` hold one frequency (1 … 4) and one phase (0 … 11) per patch in patch order; pinned
    /// patches keep their start in the target. Beads are ascending ring samples 0 … 23, each with its cradle's
    /// start sample and length (1 or 2). Moves 2, 3 | 4, 3 | 6, 5 | 8, 9 | 10, 12; slack 4 | 4 | 3 | 3 | 2.
    /// Built once; deterministic. Cost: O(1).
    static let standardAuthored: [SonataRecipe] = authoredBandOne() + authoredBandTwo() + authoredBandThree()
        + authoredBandFour() + authoredBandFive()

    /// One authored recipe from flat arguments (keeps each call simple for the type checker). `beads` lists
    /// (bead, cradle start, cradle length) triples in bead order. Cost: O(beads). Deterministic.
    private static func authored(
        amplitudes: [Int], targetFrequencies: [Int], targetPhases: [Int], pinned: [Int],
        beads: [(Int, Int, Int)], startFrequencies: [Int], startPhases: [Int],
        slack: Int, idea: SonataIdea, note: String
    ) -> SonataRecipe {
        var beadSamples: [Int] = []
        var cradleStarts: [Int] = []
        var cradleLengths: [Int] = []
        for bead in beads {
            beadSamples.append(bead.0)
            cradleStarts.append(bead.1)
            cradleLengths.append(bead.2)
        }
        return SonataRecipe(
            amplitudes: amplitudes, pinned: pinned,
            target: SonataSetting(frequencies: targetFrequencies, phases: targetPhases),
            beads: beadSamples, cradleStarts: cradleStarts, cradleLengths: cradleLengths,
            start: SonataSetting(frequencies: startFrequencies, phases: startPhases),
            slack: slack, idea: idea, note: note)
    }

    /// Band 1: `settle`, `wrap`. Cost: O(1).
    private static func authoredBandOne() -> [SonataRecipe] {
        // Authored 1 (settle): one patch, one bead; 2 moves (phase 10 → 8), budget 6.
        let a01: SonataRecipe = authored(
            amplitudes: [1], targetFrequencies: [1], targetPhases: [8], pinned: [],
            beads: [(3, 20, 1)], startFrequencies: [1], startPhases: [10],
            slack: 4, idea: .settle,
            note: "Turn the phase until the bead rolls into its cradle.")
        // Authored 2 (wrap): one patch, two beads; 3 moves (phase 9 → 0 through 11), budget 7.
        let a02: SonataRecipe = authored(
            amplitudes: [3], targetFrequencies: [2], targetPhases: [0], pinned: [],
            beads: [(7, 6, 1), (13, 18, 1)], startFrequencies: [2], startPhases: [9],
            slack: 4, idea: .wrap,
            note: "Phases wrap: turning past 11 comes back to 0.")
        return [a01, a02]
    }

    /// Band 2: `stop`, `pinned`. Cost: O(1).
    private static func authoredBandTwo() -> [SonataRecipe] {
        // Authored 3 (stop): patch 1 pinned; 4 moves (f0 3 → 4, p0 1 → 10 down through 0), budget 8.
        let a03: SonataRecipe = authored(
            amplitudes: [2, 1], targetFrequencies: [4, 1], targetPhases: [10, 3], pinned: [1],
            beads: [(11, 10, 1), (23, 22, 1)], startFrequencies: [3, 1], startPhases: [1, 3],
            slack: 4, idea: .stop,
            note: "The frequency dial stops at 1 and at 4.")
        // Authored 4 (pinned): patch 1 pinned; 3 moves (p0 9 → 6), budget 7.
        let a04: SonataRecipe = authored(
            amplitudes: [1, 1], targetFrequencies: [4, 2], targetPhases: [6, 2], pinned: [1],
            beads: [(14, 13, 1), (23, 0, 1)], startFrequencies: [4, 2], startPhases: [9, 2],
            slack: 4, idea: .pinned,
            note: "A pinned patch cannot be turned; tune the other around it.")
        return [a03, a04]
    }

    /// Band 3: `pair`, `chorus`. Cost: O(1).
    private static func authoredBandThree() -> [SonataRecipe] {
        // Authored 5 (pair): patch 2 pinned, two free patches; 6 moves (p0 10 → 2, f1 4 → 3, p1 0 → 11),
        // budget 9.
        let a05: SonataRecipe = authored(
            amplitudes: [4, 3, 2], targetFrequencies: [2, 3, 3], targetPhases: [2, 11, 4], pinned: [2],
            beads: [(5, 4, 1), (10, 17, 1)], startFrequencies: [2, 4, 3], startPhases: [10, 0, 4],
            slack: 3, idea: .pair,
            note: "Two free patches: both shape where the beads come to rest.")
        // Authored 6 (chorus): three beads; 5 moves (f0 2 → 3, f1 3 → 4, p1 7 → 4), budget 8.
        let a06: SonataRecipe = authored(
            amplitudes: [3, 2], targetFrequencies: [3, 4], targetPhases: [6, 4], pinned: [],
            beads: [(3, 1, 1), (5, 7, 1), (17, 17, 1)], startFrequencies: [2, 3], startPhases: [6, 7],
            slack: 3, idea: .chorus,
            note: "Three beads, three cradles, one setting.")
        return [a05, a06]
    }

    /// Band 4: `wide`, `teeter`. Cost: O(1).
    private static func authoredBandFour() -> [SonataRecipe] {
        // Authored 7 (wide): patch 2 pinned, cradle of bead 7 two samples wide; 8 moves (f0 2 → 3, p0 7 → 10,
        // f1 3 → 4, p1 0 → 3), budget 11.
        let a07: SonataRecipe = authored(
            amplitudes: [2, 3, 2], targetFrequencies: [3, 4, 3], targetPhases: [10, 3, 5], pinned: [2],
            beads: [(0, 1, 1), (7, 6, 2), (17, 20, 1)], startFrequencies: [2, 3, 3], startPhases: [7, 0, 5],
            slack: 3, idea: .wide,
            note: "A wide cradle holds a bead anywhere inside it.")
        // Authored 8 (teeter): patch 2 pinned, four beads; 9 moves (f0 4 → 3, p0 3 → 10 down through 0,
        // p1 0 → 3), budget 12. Its contrast teeters ("unsettled:0:2,3:").
        let a08: SonataRecipe = authored(
            amplitudes: [3, 1, 2], targetFrequencies: [3, 3, 1], targetPhases: [10, 3, 8], pinned: [2],
            beads: [(1, 21, 1), (4, 4, 2), (11, 12, 2), (14, 14, 1)],
            startFrequencies: [4, 3, 1], startPhases: [3, 0, 8],
            slack: 3, idea: .teeter,
            note: "A bead on a crest teeters; move the crest off it.")
        return [a07, a08]
    }

    /// Band 5: `trio`, `clash`. Cost: O(1).
    private static func authoredBandFive() -> [SonataRecipe] {
        // Authored 9 (trio): three free patches, four beads; 10 moves (p0 10 → 9, f1 4 → 1, f2 4 → 3, p2 0 → 5),
        // budget 12. Its contrast collides ("unsettled::0,1,2,3:2,3").
        let a09: SonataRecipe = authored(
            amplitudes: [2, 3, 1], targetFrequencies: [2, 1, 3], targetPhases: [9, 2, 5], pinned: [],
            beads: [(1, 0, 1), (8, 9, 1), (16, 17, 1), (18, 19, 1)],
            startFrequencies: [2, 4, 4], startPhases: [10, 2, 0],
            slack: 2, idea: .trio,
            note: "Three free patches, one membrane.")
        // Authored 10 (clash): three free patches, four beads; 12 moves (f0 3 → 4, f1 1 → 3,
        // p1 11 → 2 through 0, f2 1 → 4, p2 6 → 9), budget 14. Its contrast collides ("unsettled::0,1,2,3:2,3").
        let a10: SonataRecipe = authored(
            amplitudes: [3, 4, 1], targetFrequencies: [4, 3, 4], targetPhases: [11, 2, 9], pinned: [],
            beads: [(4, 3, 1), (8, 10, 1), (18, 17, 1), (19, 21, 1)],
            startFrequencies: [3, 1, 1], startPhases: [11, 11, 6],
            slack: 2, idea: .clash,
            note: "Beads that meet collide; give each its own valley.")
        return [a09, a10]
    }
}
