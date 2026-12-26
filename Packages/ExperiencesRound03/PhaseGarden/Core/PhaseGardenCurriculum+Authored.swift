// PhaseGardenCurriculum+Authored — feature R03-G21-03 T-R03G2103-026 (agent C) (FR-R03G2103-008; spec "Authored
// levels", "Ideas"; data-model.md authored recipes; contracts/curriculum.md). The 10 authored teaching recipes of Phase
// Garden, the first 2 of each band in band order, which the standard manifest (`PhaseGardenCurriculumManifest
// .standard`) reads. A recipe stores its band, its position (0 or 1), the idea it teaches, a note of at most 80
// characters and the search index k; the level itself is not stored: the compiler's `checkAuthored` builds it with
// one candidate drawn from `derive(derive(S, 1000 + i), k)`, i = 2 · band + position, and refuses the whole
// compilation if the level fails acceptance, lacks the recipe's idea or, at position 0, has the band's second idea.
//
// Ideas per band index (spec "Ideas"): 0 `gust`, `lock`; 1 `trio`, `stamina`; 2 `pollen`, `cascade`; 3 `hold`,
// `endurance`; 4 `octave`, `swarm`. Position 0 uses the band's first idea and lacks its second; position 1 uses the
// second. The search indices were found by the lead's model (`catalog.py` `find_authored`, k from 0): 34, 4 | 26, 0 |
// 11, 41 | 72, 634 | 166, 921. Model values (out.txt §authored): moves 1, 1 | 2, 2 | 3, 3 | 4, 4 | 5, 5; budgets 5,
// 5 | 6, 6 | 6, 6 | 7, 7 | 7, 7; e.g. pg-001 start 022 target 222, witness s0=2, contrast s0=0 `wilted:3:0`, work 25,
// certificate 17. Each note is true of its level: pg-001 has two flowers, pg-061 hold 3, pg-062 a flower of stamina
// 2, pg-081 loop 8, pg-082 three links. No recipe is copied from another game.

extension PhaseGardenCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Authored levels"): `gust`, `lock` | `trio`, `stamina`
    /// | `pollen`, `cascade` | `hold`, `endurance` | `octave`, `swarm`.
    ///
    /// Search indices 34, 4 | 26, 0 | 11, 41 | 72, 634 | 166, 921 (the model's `attempt=k`, stored as an authored
    /// entry's `attempt`). Built once; deterministic. Cost: O(1).
    static let standardAuthored: [PhaseGardenRecipe] = [
        // pg-001 (band index 0, position 0): gust without lock; moves 1, budget 5.
        PhaseGardenRecipe(band: 0, position: 0, idea: .gust,
                          note: "Change one gust so both flowers bloom on the same tick.", search: 34),
        // pg-002 (band index 0, position 1): lock; moves 1, budget 5.
        PhaseGardenRecipe(band: 0, position: 1, idea: .lock,
                          note: "A locked slot cannot change: edit a free slot instead.", search: 4),
        // pg-021 (band index 1, position 0): trio without stamina; moves 2, budget 6.
        PhaseGardenRecipe(band: 1, position: 0, idea: .trio,
                          note: "Three flowers now: bring all three into bloom on one tick.", search: 26),
        // pg-022 (band index 1, position 1): stamina; moves 2, budget 6.
        PhaseGardenRecipe(band: 1, position: 1, idea: .stamina,
                          note: "A flower may bloom alone only as often as its stamina allows.", search: 0),
        // pg-041 (band index 2, position 0): pollen without cascade; moves 3, budget 6.
        PhaseGardenRecipe(band: 2, position: 0, idea: .pollen,
                          note: "Pollen: a blooming flower nudges its linked flower ahead.", search: 11),
        // pg-042 (band index 2, position 1): cascade; moves 3, budget 6.
        PhaseGardenRecipe(band: 2, position: 1, idea: .cascade,
                          note: "A nudge can tip a flower into bloom in the same tick.", search: 41),
        // pg-061 (band index 3, position 0): hold without endurance; moves 4, budget 7.
        PhaseGardenRecipe(band: 3, position: 0, idea: .hold,
                          note: "After the shared bloom, the garden must hold for 3 more ticks.", search: 72),
        // pg-062 (band index 3, position 1): endurance; moves 4, budget 7.
        PhaseGardenRecipe(band: 3, position: 1, idea: .endurance,
                          note: "One flower has stamina 2: it may bloom alone twice.", search: 634),
        // pg-081 (band index 4, position 0): octave without swarm; moves 5, budget 7.
        PhaseGardenRecipe(band: 4, position: 0, idea: .octave,
                          note: "The loop now has eight gust slots.", search: 166),
        // pg-082 (band index 4, position 1): swarm; moves 5, budget 7.
        PhaseGardenRecipe(band: 4, position: 1, idea: .swarm,
                          note: "Three pollen links: one bloom can nudge two flowers.", search: 921)
    ]
}
