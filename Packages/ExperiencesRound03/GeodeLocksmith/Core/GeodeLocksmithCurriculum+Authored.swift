// GeodeLocksmithCurriculum+Authored — feature R03-G25-03 T-R03G2503-017 (agent A) (FR-R03G2503-002, -008; spec
// §Authored levels; contract specs/r03-g25-03-procedural-level-compiler-and-autho/contracts/compiler.md §Authored
// check). The ten authored teaching recipes of Geode Locksmith, two at the start of each band. A recipe stores a search
// index k, not a level: the compiler draws one candidate from `derive(derive(S, 1000 + i), k)`, i = 2 · band +
// position, and refuses the whole compilation when that level fails acceptance, lacks the recipe's idea or, at
// position 0, uses the idea of the band's second recipe. The indices are the least that pass in the lead's independent
// model: 0, 0 | 10, 7 | 12, 5 | 1, 1 | 0, 20. Every note is true of its level. Edits below: g1 … g3 a ring by its
// number, cut the direction, shift the offset, each by one step.

extension GeodeLocksmithCurriculumManifest {
    /// The ten authored recipes, two per band in band order. Cost: built once. Deterministic.
    static let standardAuthored: [GeodeLocksmithRecipe] = [
        // gl-001: witness g1-; 1 move, budget 5.
        GeodeLocksmithRecipe(band: 0, position: 0, idea: .turn,
                             note: "Turn one ring a single step until the key matches the target.", search: 0),
        // gl-002: witness shift- g2+; 2 moves, budget 6.
        GeodeLocksmithRecipe(band: 0, position: 1, idea: .shift,
                             note: "Slide the cut one step, then turn the outer ring.", search: 0),
        // gl-021: witness cut+ shift+ g1-; 3 moves, budget 7.
        GeodeLocksmithRecipe(band: 1, position: 0, idea: .tilt,
                             note: "The cut can tilt: turn its direction, then slide it and turn a ring.",
                             search: 10),
        // gl-022: ring index 0 locked; witness cut- shift+ g2+; 3 moves, budget 7.
        GeodeLocksmithRecipe(band: 1, position: 1, idea: .lock,
                             note: "The inner ring is locked: only the cut and the outer ring can move.",
                             search: 7),
        // gl-041: witness cut- g1- g2- g2-; 4 moves, budget 7.
        GeodeLocksmithRecipe(band: 2, position: 0, idea: .pair,
                             note: "Both rings must turn this time, and the cut tilts once.", search: 12),
        // gl-042: target offset -1; witness cut+ cut+ g2- g2-; 4 moves, budget 7.
        GeodeLocksmithRecipe(band: 2, position: 1, idea: .thin,
                             note: "A thin cut: only two crystals stay on its side.", search: 5),
        // gl-061: 3 rings, 11 crystals; witness shift- g1+ g1+ g2+; 4 moves, budget 7.
        GeodeLocksmithRecipe(band: 3, position: 0, idea: .shell,
                             note: "A third shell surrounds the geode: three rings now hold crystals.", search: 1),
        // gl-062: 14 crystals, 9 target cells; witness cut- g1+ g2+ g2+; 4 moves, budget 7.
        GeodeLocksmithRecipe(band: 3, position: 1, idea: .crowd,
                             note: "Fourteen crystals crowd the shells; the key keeps nine of them.", search: 1),
        // gl-081: witness cut+ shift+ g2+ g2+ g2+ g3+; 6 moves, budget 8.
        GeodeLocksmithRecipe(band: 4, position: 0, idea: .halfturn,
                             note: "The middle ring must make a half turn: three steps either way.", search: 0),
        // gl-082: ring index 0 off the target cut's side; witness cut+ cut+ cut+ g3+ g3+ g3+; 6 moves, budget 8.
        GeodeLocksmithRecipe(band: 4, position: 1, idea: .hollow,
                             note: "No inner crystal is in the key: tilt the cut until none lies on its side.",
                             search: 20)
    ]
}
