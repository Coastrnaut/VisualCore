// StandingWaveGardenCurriculum+Authored — feature R03-G10-03 T-R03G1003-019 (agent E) (FR-R03G1003-008; US4;
// SC-R03G1003-005; spec "Ideas", clarification 3; research D9; contracts/curriculum.md). The 10 authored teaching
// recipes of Standing Wave Garden, the first 2 of each band in band order, which the standard manifest
// (`GardenCurriculumManifest.standard`) reads. Each is a fixed recipe: the width, the walls with their start positions
// and allowed lists, the beds with their start modes, allowed lists and amplitudes, the seeds with their sockets, the
// thorns, the hidden target, the band's slack, the idea it introduces and a teaching note of at most 80 characters.
//
// Every recipe uses only ideas introduced by its band or an earlier one (contract "Idea use"): bands 1 and 2 keep
// every socket clear of 0 and no seed within an adjustable wall's span, band 3 adds resting seeds and two moving
// walls, band 4 seeds a wall can cross and two mode dials, band 5 four walls. Authored levels are checked against
// moves 1 … 60 only (spec), so two keep a band-shape value apart on purpose: authored 3 and 4 have no thorn, so the
// trough and the resting seed come alone. Every thorn refutes on its own a setting that the sockets accept.
// While drafting, each was checked on a plain model of the committed field (`StandingWaveGardenField`): an exhaustive
// enumeration of the setting space found exactly one solving setting, the target; the start is not the target and does
// not solve; a single dial step from the target fails (a contrast). Setting spaces 3, 3 | 8, 12 | 25, 60 | 75, 60 |
// 324, 540 (at most 3,072); moves 1, 1 | 2, 3 | 3, 5 | 5, 5 | 5, 7; budgets (moves + slack) 5, 5 | 5, 6 | 6, 8 | 7, 7 |
// 7, 9. The compiler's authored check (`StandingWaveGardenCompiler.checkAuthored`: solver count 1 with a certificate,
// moves 1 … 60, the recipe's own slack, no repair, the idea check against its band) is the proof; a failing recipe
// refuses the whole compilation. No recipe is copied from another game.

extension GardenCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Ideas", research D9): `wallDial`, `modeDial` |
    /// `thorn`, `trough` | `restingSeed`, `twoWalls` | `bedChange`, `twoModes` | `fourWalls`, `practice`.
    ///
    /// Rows: `seeds` hold `[position, lo, hi]` in increasing position order and `thorns` `[seed, lo, hi]` sorted by
    /// (seed, lo, hi); `target` gives every wall's position and every bed's mode (a fixed dial keeps its start value).
    /// Each wall is `wall(position, of: allowed positions)` and each bed `bed(mode, of: allowed modes, amplitude:)`
    /// with its start values. Built once; deterministic.
    static let standardAuthored: [GardenRecipe] = [
        // Authored 0 (wallDial): one wall over 4, 5, 6; the seed at 7 lies in the second bed, ringing in mode 2. At
        // wall 4 it rises 45 and at wall 5 39; only wall 6 sets it at 24, inside 22 … 26. One +1 step.
        recipe(width: 19,
               walls: [wall(5, of: [4, 5, 6])],
               beds: [bed(1, of: [1], amplitude: 3), bed(2, of: [2], amplitude: 3)],
               seeds: [[7, 22, 26]], thorns: [],
               targetWalls: [6], targetModes: [1, 2], slack: 4, idea: .wallDial,
               note: "Slide the wall to stretch or squeeze the bed until the seed sits in its socket."),
        // Authored 1 (modeDial): the wall stays at 4; the second bed turns over modes 1, 4 and 6. Mode 4 sinks the
        // seed at 12 to −32 and mode 6 to −28; only mode 1 lifts it to 12, inside 12 … 14. One −1 turn.
        recipe(width: 13,
               walls: [wall(4, of: [4])],
               beds: [bed(1, of: [1], amplitude: 2), bed(4, of: [1, 4, 6], amplitude: 2)],
               seeds: [[12, 12, 14]], thorns: [],
               targetWalls: [4], targetModes: [1, 1], slack: 4, idea: .modeDial,
               note: "Turn the mode dial: each mode moves the crests. Find one that lifts the seed."),
        // Authored 2 (thorn): a wall over 12 … 15 and a first bed of mode 1 or 3. Without the thorn three settings fill
        // both sockets; the thorn at 23 … 29 on the first seed snags the two that raise it to 26. Two steps.
        recipe(width: 20,
               walls: [wall(14, of: [12, 13, 14, 15])],
               beds: [bed(3, of: [1, 3], amplitude: 2), bed(3, of: [3], amplitude: 2)],
               seeds: [[4, 18, 26], [5, 24, 30]], thorns: [[0, 23, 29]],
               targetWalls: [15], targetModes: [1, 3], slack: 3, idea: .thorn,
               note: "Several gardens fill the sockets, but a tall rise brushes the thorn: stay below."),
        // Authored 3 (trough): a wall over 2 … 5 and a second bed of mode 3, 4 or 5; the seed at 15 must dip into
        // −29 … −26 while the seed at 6 stays high. Two wall steps and one mode turn.
        recipe(width: 16,
               walls: [wall(2, of: [2, 3, 4, 5])],
               beds: [bed(3, of: [3], amplitude: 3), bed(3, of: [3, 4, 5], amplitude: 2)],
               seeds: [[6, 25, 30], [15, -29, -26]], thorns: [],
               targetWalls: [4], targetModes: [3, 4], slack: 3, idea: .trough,
               note: "A socket below the ground asks for a trough: dip that seed down into it."),
        // Authored 4 (restingSeed): two walls over 13 … 17 and 21 … 25, fixed modes 4, 1, 2; the seed at 7 must rest in
        // −2 … 2, so the first bed's middle node must land on it (wall 14, bed length 14). Three steps.
        recipe(width: 35,
               walls: [wall(15, of: [13, 14, 15, 16, 17]), wall(22, of: [21, 22, 23, 24, 25])],
               beds: [bed(4, of: [4], amplitude: 2), bed(1, of: [1], amplitude: 3), bed(2, of: [2], amplitude: 2)],
               seeds: [[7, -2, 2], [26, 27, 31], [27, 29, 35]], thorns: [],
               targetWalls: [14, 24], targetModes: [4, 1, 2], slack: 3, idea: .restingSeed,
               note: "A socket around zero wants a resting seed: bring a still node right under it."),
        // Authored 5 (twoWalls): two walls over 3 … 7 and 25 … 30 and a middle bed of mode 1 or 3; four seeds in the
        // middle bed, the thorn at 58 … 63 on the third refutes the one other setting the sockets accept. Five steps.
        recipe(width: 34,
               walls: [wall(4, of: [3, 4, 5, 6, 7]), wall(28, of: [25, 26, 27, 28, 29, 30])],
               beds: [bed(1, of: [1], amplitude: 3), bed(3, of: [1, 3], amplitude: 4), bed(1, of: [1], amplitude: 3)],
               seeds: [[14, 57, 64], [17, 63, 64], [19, 55, 60], [21, 43, 46]], thorns: [[2, 58, 63]],
               targetWalls: [6, 26], targetModes: [1, 1, 1], slack: 3, idea: .twoWalls,
               note: "Two walls frame one bed: move each in turn and watch the whole bed change."),
        // Authored 6 (bedChange): the second wall runs over 24 … 28 past the seed at 27, which rises 40 in the third
        // bed at the start (wall 26) and must dip to −30 in the second bed (wall 28). A thorn guards the first seed.
        // Five steps.
        recipe(width: 40,
               walls: [wall(8, of: [6, 7, 8, 9, 10]), wall(26, of: [24, 25, 26, 27, 28])],
               beds: [bed(2, of: [2, 3, 5], amplitude: 3), bed(4, of: [4], amplitude: 3),
                      bed(3, of: [3], amplitude: 4)],
               seeds: [[1, 38, 43], [21, 46, 49], [27, -33, -26], [38, 61, 64]], thorns: [[0, 42, 44]],
               targetWalls: [10, 28], targetModes: [3, 4, 3], slack: 2, idea: .bedChange,
               note: "Move a wall past a seed and the seed joins the next bed's wave."),
        // Authored 7 (twoModes): the first and last beds turn their modes (1, 2, 4 and 2 … 5), the second wall runs
        // over 26 … 30; the thorn at −28 on the third seed refutes the one other setting the sockets accept. Five
        // steps.
        recipe(width: 38,
               walls: [wall(17, of: [17]), wall(30, of: [26, 27, 28, 29, 30])],
               beds: [bed(2, of: [1, 2, 4], amplitude: 2), bed(1, of: [1], amplitude: 4),
                      bed(3, of: [2, 3, 4, 5], amplitude: 2)],
               seeds: [[11, 28, 32], [15, -33, -29], [36, -28, -23], [37, -32, -27]], thorns: [[2, -28, -28]],
               targetWalls: [17, 27], targetModes: [4, 1, 4], slack: 2, idea: .twoModes,
               note: "Two mode dials: settle the bed you can read first, then tune the other one."),
        // Authored 8 (fourWalls): four walls, the middle two over 33 … 38 and 48 … 53, the end beds turning over 1, 4
        // and 6; six seeds and two thorns (41 … 42 and 46 … 51). Without the thorns 4 settings solve; each thorn
        // alone leaves 2. 324 settings, five steps.
        recipe(width: 79,
               walls: [wall(27, of: [27]), wall(37, of: [33, 34, 35, 36, 37, 38]),
                       wall(50, of: [48, 49, 50, 51, 52, 53]), wall(66, of: [66])],
               beds: [bed(6, of: [1, 4, 6], amplitude: 2), bed(2, of: [2], amplitude: 3), bed(1, of: [1], amplitude: 3),
                      bed(2, of: [2], amplitude: 4), bed(4, of: [1, 4, 6], amplitude: 3)],
               seeds: [[1, 1, 6], [23, 12, 20], [26, 2, 5], [41, 28, 32], [48, 37, 42], [74, 44, 49]],
               thorns: [[4, 41, 42], [5, 46, 51]],
               targetWalls: [27, 38, 52, 66], targetModes: [1, 2, 1, 2, 1], slack: 2, idea: .fourWalls,
               note: "Four walls, five beds: work along the garden from one end to the other."),
        // Authored 9 (practice): four walls, three of them moving, and a second bed of mode 3, 5 or 6; six seeds, two
        // thorns. Without the thorns 3 settings solve; each thorn alone leaves 2. 540 settings, seven steps, the most
        // of the authored.
        recipe(width: 70,
               walls: [wall(8, of: [6, 7, 8, 9, 10, 11]), wall(28, of: [28]),
                       wall(43, of: [40, 41, 42, 43, 44, 45]), wall(58, of: [57, 58, 59, 60, 61])],
               beds: [bed(3, of: [3], amplitude: 2), bed(5, of: [3, 5, 6], amplitude: 3), bed(4, of: [4], amplitude: 4),
                      bed(4, of: [4], amplitude: 2), bed(1, of: [1], amplitude: 4)],
               seeds: [[1, 22, 29], [19, -49, -43], [26, 38, 45], [44, 28, 33], [50, -24, -16], [59, -23, -16]],
               thorns: [[0, 27, 31], [1, -50, -46]],
               targetWalls: [11, 28, 42, 60], targetModes: [3, 3, 4, 4, 1], slack: 2, idea: .practice,
               note: "A far start across four walls: plan each dial's turns before the first move."),
    ]

    /// An authored recipe; `seeds` rows are `[position, lo, hi]` and `thorns` rows `[seed, lo, hi]`; the target is
    /// `targetWalls` (one position per wall) and `targetModes` (one mode per bed). Cost: O(walls + seeds + thorns).
    private static func recipe(width: Int, walls: [StandingWaveGardenLevel.Wall], beds: [StandingWaveGardenLevel.Bed],
                               seeds: [[Int]], thorns: [[Int]], targetWalls: [Int], targetModes: [Int], slack: Int,
                               idea: GardenIdea, note: String) -> GardenRecipe {
        var seedList: [StandingWaveGardenLevel.Seed] = []
        for row in seeds {
            precondition(row.count == 3, "an authored seed row is [position, lo, hi]")
            seedList.append(StandingWaveGardenLevel.Seed(position: row[0], lo: row[1], hi: row[2]))
        }
        var thornList: [StandingWaveGardenLevel.Thorn] = []
        for row in thorns {
            precondition(row.count == 3, "an authored thorn row is [seed, lo, hi]")
            thornList.append(StandingWaveGardenLevel.Thorn(seed: row[0], lo: row[1], hi: row[2]))
        }
        return GardenRecipe(width: width, walls: walls, beds: beds, seeds: seedList, thorns: thornList,
                            target: GardenSetting(walls: targetWalls, modes: targetModes),
                            slack: slack, idea: idea, note: note)
    }

    /// An authored wall with start `position` over `allowed` positions. Cost: O(|allowed|).
    private static func wall(_ position: Int, of allowed: [Int]) -> StandingWaveGardenLevel.Wall {
        StandingWaveGardenLevel.Wall(position: position, allowedPositions: allowed)
    }

    /// An authored bed with start `mode` over `allowed` modes and `amplitude`. Cost: O(|allowed|).
    private static func bed(_ mode: Int, of allowed: [Int], amplitude: Int) -> StandingWaveGardenLevel.Bed {
        StandingWaveGardenLevel.Bed(mode: mode, allowedModes: allowed, amplitude: amplitude)
    }
}
