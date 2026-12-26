// TimeLockLabyrinthCurriculum+Authored — feature R03-G20-03 T-R03G2003-024 (agent C) (FR-R03G2003-008; spec
// "Authored recipes", "Ideas", band table; contracts/curriculum.md). The 10 authored teaching recipes of Time-Lock
// Labyrinth, the first 2 of each band in band order, which the standard manifest (`LabyrinthCurriculumManifest
// .standard`) reads. Each is a fixed recipe: the grid (columns × rows); the route cells (row-major cell numbers, entry
// first); the gates as route indices, ascending; the locked gates (the spec table's L marks) by gate number with
// their stored pattern; the loop; the sentinels as rows (pivot, axis, amplitude, start offset, start direction) in
// index order; the hold; the start patterns of every gate (a locked gate's start is its stored pattern); the slack
// (budget − moves: 4, 4 | 4, 4 | 3, 3 | 3, 3 | 2, 2); the idea it introduces and a teaching note of at most 80
// characters. The hidden patterns and the horizon are not stored: the compiler derives them from the recipe.
//
// Every recipe uses only ideas introduced by its band or an earlier one (spec "Ideas"): band index 0 `wait`, `open`;
// 1 `lock`, `vigil`; 2 `relay`, `crossfire`; 3 `bend`, `reach`; 4 `trio`, `cycle`. The recipes were found on an exact
// model of the committed rules by the lead's scripts (drawn with each band's generator from
// `SeededRandom(derive(derive(S, 1000 + i), k))`, k = 4, 6, 29, 111, 40, 2, 13, 7, 264, 32): each solves uniquely in
// the stated moves with a certificate and a contrast, its start is `caught`, and as written its probe is `settled`, so
// the compiler's authored check runs 0 repair rounds. The compiler's authored check is the proof; a failing recipe
// refuses the whole compilation. No recipe is copied from another game.
//
// Per band (authored first, second): moves 2, 2 | 2, 2 | 3, 3 | 4, 4 | 6, 6; budget = moves + slack 6, 6 | 6, 6 |
// 6, 6 | 7, 7 | 8, 8; contrasts g0 s0 caught:4:0, g0 s0 caught:1:0 | g0 s0 stranded, g0 s0 caught:5:0 | g0 s0
// caught:8:0, g0 s0 caught:3:0 | g1 s0 caught:14:0, g1 s0 caught:6:0 | g0 s0 caught:14:2, g0 s0 caught:9:1 (spec
// table); solver work 15, 7 | 15, 15 | 113, 13 | 57, 61 | 511, 25,855; certificate entries 8, 4 | 8, 8 | 57, 7 |
// 29, 31 | 256, 12,928.

extension LabyrinthCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Authored recipes"): `wait`, `open` | `lock`, `vigil` |
    /// `relay`, `crossfire` | `bend`, `reach` | `trio`, `cycle`.
    ///
    /// Moves 2, 2 | 2, 2 | 3, 3 | 4, 4 | 6, 6; slack 4 | 4 | 3 | 3 | 2. Built once; deterministic. Cost: O(1).
    static let standardAuthored: [LabyrinthRecipe] = authoredBandOne() + authoredBandTwo() + authoredBandThree()
        + authoredBandFour() + authoredBandFive()

    /// The recipe of a `columns` × `rows` grid, the `route` cells (entry first), the `gates` (route indices,
    /// ascending), the `locked` gates (gate number → its stored pattern; every listed pattern equals that gate's
    /// `start` list), the `loop`, the `sentinels` (rows of pivot, axis, amplitude, start offset, start direction;
    /// index order), the `hold`, the `start` patterns (one list of `loop` values per gate), the `slack` (budget −
    /// moves), the `idea` and the `note`.
    ///
    /// The locked gates are stored ascending. A sentinel row of another length, or a locked pattern that differs from
    /// the gate's start, is a programming error (precondition). The values are otherwise unchecked: the compiler's
    /// authored check refuses a bad recipe. Cost: O(sentinels + gates · log gates). Deterministic.
    static func authoredRecipe(columns: Int, rows: Int, route: [Int], gates: [Int], locked: [Int: [Int]], loop: Int,
                               sentinels: [[Int]], hold: Int, start: [[Int]], slack: Int, idea: LabyrinthIdea,
                               note: String) -> LabyrinthRecipe {
        var pivots: [Int] = []
        var axes: [Int] = []
        var amplitudes: [Int] = []
        var offsets: [Int] = []
        var directions: [Int] = []
        for row in sentinels {
            precondition(row.count == 5, "a sentinel row has pivot, axis, amplitude, offset and direction")
            pivots.append(row[0])
            axes.append(row[1])
            amplitudes.append(row[2])
            offsets.append(row[3])
            directions.append(row[4])
        }
        let lockedGates: [Int] = locked.keys.sorted()
        for gate in lockedGates {
            precondition(gate >= 0 && gate < start.count && start[gate] == locked[gate],
                         "a locked gate's stored pattern is its start pattern")
        }
        return LabyrinthRecipe(columns: columns, rows: rows, route: route, gateIndices: gates, loop: loop,
                               locked: lockedGates, sentinelPivots: pivots, sentinelAxes: axes,
                               sentinelAmplitudes: amplitudes, sentinelOffsets: offsets,
                               sentinelDirections: directions, hold: hold, start: LabyrinthPatterns(gates: start),
                               slack: slack, idea: idea, note: note)
    }

    /// Band index 0: `wait`, `open`. Cost: O(1).
    private static func authoredBandOne() -> [LabyrinthRecipe] {
        // Authored 1 (wait, tl-001): 4×4, loop 3, hold 1, horizon 6; route 0,1,2,3; gate 3; sentinel (7,1,1,−1,+1);
        // hidden "010", start "111"; 2 toggles (g0 s0 −, g0 s2 −), budget 6; contrast g0 s0 "caught:4:0"; work 15,
        // certificate 8.
        let route01: [Int] = [0, 1, 2, 3]
        let s01: [Int] = [7, 1, 1, -1, 1]
        let start01: [[Int]] = [[1, 1, 1]]
        let a01: LabyrinthRecipe = authoredRecipe(
            columns: 4, rows: 4, route: route01, gates: [3], locked: [:], loop: 3, sentinels: [s01], hold: 1,
            start: start01, slack: 4, idea: .wait,
            note: "A closed slot holds the traveler at the door for one tick of the loop.")
        // Authored 2 (open, tl-002): 5×4, loop 2, hold 1, horizon 6; route 5 … 9; gate 1; sentinel (6,1,1,+1,−1);
        // hidden "01", start "10"; 2 toggles (g0 s0 −, g0 s1 +), budget 6; contrast g0 s0 "caught:1:0"; work 7,
        // certificate 4.
        let route02: [Int] = [5, 6, 7, 8, 9]
        let s02: [Int] = [6, 1, 1, 1, -1]
        let start02: [[Int]] = [[1, 0]]
        let a02: LabyrinthRecipe = authoredRecipe(
            columns: 5, rows: 4, route: route02, gates: [1], locked: [:], loop: 2, sentinels: [s02], hold: 1,
            start: start02, slack: 4, idea: .open,
            note: "Close the slot it arrives in, open the next: it waits a tick, then walks on.")
        return [a01, a02]
    }

    /// Band index 1: `lock`, `vigil`. Cost: O(1).
    private static func authoredBandTwo() -> [LabyrinthRecipe] {
        // Authored 3 (lock, tl-021): 8×4, loop 3, hold 0, horizon 9; route 0 … 7; gates 2, 6L; sentinel
        // (13,1,1,+1,−1); hidden "100|110", start "001|110"; 2 toggles (g0 s0 +, g0 s2 −), budget 6; contrast g0 s0
        // "stranded"; work 15, certificate 8.
        let route03: [Int] = [0, 1, 2, 3, 4, 5, 6, 7]
        let s03: [Int] = [13, 1, 1, 1, -1]
        let locked03: [Int: [Int]] = [1: [1, 1, 0]]
        let start03: [[Int]] = [[0, 0, 1], [1, 1, 0]]
        let a03: LabyrinthRecipe = authoredRecipe(
            columns: 8, rows: 4, route: route03, gates: [2, 6], locked: locked03, loop: 3, sentinels: [s03], hold: 0,
            start: start03, slack: 4, idea: .lock,
            note: "A locked door keeps its pattern: time the free door around it.")
        // Authored 4 (vigil, tl-022): 5×4, loop 3, hold 2, horizon 8; route 10 … 14; gates 3, 4L; sentinel
        // (9,1,1,0,+1); hidden "010|111", start "100|111"; 2 toggles (g0 s0 −, g0 s1 +), budget 6; contrast g0 s0
        // "caught:5:0"; work 15, certificate 8.
        let route04: [Int] = [10, 11, 12, 13, 14]
        let s04: [Int] = [9, 1, 1, 0, 1]
        let locked04: [Int: [Int]] = [1: [1, 1, 1]]
        let start04: [[Int]] = [[1, 0, 0], [1, 1, 1]]
        let a04: LabyrinthRecipe = authoredRecipe(
            columns: 5, rows: 4, route: route04, gates: [3, 4], locked: locked04, loop: 3, sentinels: [s04], hold: 2,
            start: start04, slack: 4, idea: .vigil,
            note: "The traveler must stand on the exit for two ticks, untouched.")
        return [a03, a04]
    }

    /// Band index 2: `relay`, `crossfire`. Cost: O(1).
    private static func authoredBandThree() -> [LabyrinthRecipe] {
        // Authored 5 (relay, tl-041): 8×5, loop 3, hold 1, horizon 12; route 24 … 31; gates 3, 5; sentinel
        // (23,1,2,+1,+1); hidden "010|001", start "011|111"; 3 toggles (g0 s2 −, g1 s0 −, g1 s1 −), budget 6;
        // contrast g0 s0 "caught:8:0"; work 113, certificate 57.
        let route05: [Int] = [24, 25, 26, 27, 28, 29, 30, 31]
        let s05: [Int] = [23, 1, 2, 1, 1]
        let start05: [[Int]] = [[0, 1, 1], [1, 1, 1]]
        let a05: LabyrinthRecipe = authoredRecipe(
            columns: 8, rows: 5, route: route05, gates: [3, 5], locked: [:], loop: 3, sentinels: [s05], hold: 1,
            start: start05, slack: 3, idea: .relay,
            note: "Two free doors: the wait at the first decides the arrival at the second.")
        // Authored 6 (crossfire, tl-042): 7×3, loop 2, hold 0, horizon 8; route 7 … 13; gates 1, 6; sentinels
        // (10,1,1,−1,+1), (13,1,1,−1,+1); hidden "01|01", start "10|11"; 3 toggles (g0 s0 −, g0 s1 +, g1 s0 −),
        // budget 6; contrast g0 s0 "caught:3:0"; work 13, certificate 7.
        let route06: [Int] = [7, 8, 9, 10, 11, 12, 13]
        let s06a: [Int] = [10, 1, 1, -1, 1]
        let s06b: [Int] = [13, 1, 1, -1, 1]
        let start06: [[Int]] = [[1, 0], [1, 1]]
        let a06: LabyrinthRecipe = authoredRecipe(
            columns: 7, rows: 3, route: route06, gates: [1, 6], locked: [:], loop: 2, sentinels: [s06a, s06b],
            hold: 0, start: start06, slack: 3, idea: .crossfire,
            note: "Two sentinels guard the hall; each catches a different early departure.")
        return [a05, a06]
    }

    /// Band index 3: `bend`, `reach`. Cost: O(1).
    private static func authoredBandFour() -> [LabyrinthRecipe] {
        // Authored 7 (bend, tl-061): 7×4, loop 3, hold 2, horizon 17; route 12,13,6,5,4,3,2,9,10,17,16,23; gates 8L,
        // 9, 11; sentinels (24,0,1,+1,−1), (18,0,1,0,−1); hidden "010|010|001", start "010|001|010"; 4 toggles
        // (g1 s1 +, g1 s2 −, g2 s1 −, g2 s2 +), budget 7; contrast g1 s0 "caught:14:0"; work 57, certificate 29.
        let route07: [Int] = [12, 13, 6, 5, 4, 3, 2, 9, 10, 17, 16, 23]
        let s07a: [Int] = [24, 0, 1, 1, -1]
        let s07b: [Int] = [18, 0, 1, 0, -1]
        let locked07: [Int: [Int]] = [0: [0, 1, 0]]
        let start07: [[Int]] = [[0, 1, 0], [0, 0, 1], [0, 1, 0]]
        let a07: LabyrinthRecipe = authoredRecipe(
            columns: 7, rows: 4, route: route07, gates: [8, 9, 11], locked: locked07, loop: 3,
            sentinels: [s07a, s07b], hold: 2, start: start07, slack: 3, idea: .bend,
            note: "The route winds: each sentinel sweeps a door just past a turn.")
        // Authored 8 (reach, tl-062): 7×5, loop 4, hold 0, horizon 19; route 25,24,17,16,23,22,29,30,31,32,33; gates
        // 1L, 2, 7; sentinels (17,0,3,+1,−1), (33,0,1,0,−1); hidden "0001|0001|0001", start "0001|1000|0111";
        // 4 toggles (g1 s0 −, g1 s3 +, g2 s1 −, g2 s2 −), budget 7; contrast g1 s0 "caught:6:0"; work 61,
        // certificate 31.
        let route08: [Int] = [25, 24, 17, 16, 23, 22, 29, 30, 31, 32, 33]
        let s08a: [Int] = [17, 0, 3, 1, -1]
        let s08b: [Int] = [33, 0, 1, 0, -1]
        let locked08: [Int: [Int]] = [0: [0, 0, 0, 1]]
        let start08: [[Int]] = [[0, 0, 0, 1], [1, 0, 0, 0], [0, 1, 1, 1]]
        let a08: LabyrinthRecipe = authoredRecipe(
            columns: 7, rows: 5, route: route08, gates: [1, 2, 7], locked: locked08, loop: 4,
            sentinels: [s08a, s08b], hold: 0, start: start08, slack: 3, idea: .reach,
            note: "A long swing returns late: count its ticks before you open.")
        return [a07, a08]
    }

    /// Band index 4: `trio`, `cycle`. Cost: O(1).
    private static func authoredBandFive() -> [LabyrinthRecipe] {
        // Authored 9 (trio, tl-081): 6×6, loop 4, hold 2, horizon 26; route 18,12,6,7,13,14,20,21,22,23,17,11,10,9,
        // 15,16; gates 1, 3, 14; sentinels (21,1,2,−1,−1), (7,1,1,0,−1), (22,1,2,0,+1); hidden "0001|1000|0010",
        // start "1000|1101|1011"; 6 toggles (g0 s0 −, g0 s3 +, g1 s1 −, g1 s3 −, g2 s0 −, g2 s3 −), budget 8;
        // contrast g0 s0 "caught:14:2"; work 511, certificate 256.
        let route09: [Int] = [18, 12, 6, 7, 13, 14, 20, 21, 22, 23, 17, 11, 10, 9, 15, 16]
        let s09a: [Int] = [21, 1, 2, -1, -1]
        let s09b: [Int] = [7, 1, 1, 0, -1]
        let s09c: [Int] = [22, 1, 2, 0, 1]
        let start09: [[Int]] = [[1, 0, 0, 0], [1, 1, 0, 1], [1, 0, 1, 1]]
        let a09: LabyrinthRecipe = authoredRecipe(
            columns: 6, rows: 6, route: route09, gates: [1, 3, 14], locked: [:], loop: 4,
            sentinels: [s09a, s09b, s09c], hold: 2, start: start09, slack: 2, idea: .trio,
            note: "Three sentinels sweep the maze; only one timing slips past all of them.")
        // Authored 10 (cycle, tl-082): 8×5, loop 5, hold 3, horizon 26; route 0,8,9,17,16,24,32,33,25,26,18; gates 5,
        // 6, 8, 10L; sentinels (27,0,3,0,−1), (35,0,3,0,+1), (20,0,3,0,+1); hidden "00010|00010|00001|10111", start
        // "11000|10110|00000|10111"; 6 toggles (g0 s0 −, g0 s1 −, g0 s3 +, g1 s0 −, g1 s2 −, g2 s4 +), budget 8;
        // contrast g0 s0 "caught:9:1"; work 25,855, certificate 12,928.
        let route10: [Int] = [0, 8, 9, 17, 16, 24, 32, 33, 25, 26, 18]
        let s10a: [Int] = [27, 0, 3, 0, -1]
        let s10b: [Int] = [35, 0, 3, 0, 1]
        let s10c: [Int] = [20, 0, 3, 0, 1]
        let locked10: [Int: [Int]] = [3: [1, 0, 1, 1, 1]]
        let start10: [[Int]] = [[1, 1, 0, 0, 0], [1, 0, 1, 1, 0], [0, 0, 0, 0, 0], [1, 0, 1, 1, 1]]
        let a10: LabyrinthRecipe = authoredRecipe(
            columns: 8, rows: 5, route: route10, gates: [5, 6, 8, 10], locked: locked10, loop: 5,
            sentinels: [s10a, s10b, s10c], hold: 3, start: start10, slack: 2, idea: .cycle,
            note: "A five-slot loop: each door repeats its pattern every five ticks.")
        return [a09, a10]
    }
}
