// PendulumTimeglassCurriculum+Authored — feature R03-G19-03 T-R03G1903-015 (agent B) (FR-R03G1903-008; spec "Authored
// recipes", "Ideas", band table; research D10; contracts/curriculum.md). The 10 authored teaching recipes of Pendulum
// Timeglass, the first 2 of each band in band order, which the standard manifest
// (`TimeglassCurriculumManifest.standard`) reads. Each is a fixed recipe: the line width; the pendulums as rows
// (pivot, amplitude, start offset, start direction, mark) in index order; the loop; the window [first, last] (the
// horizon is its last tick); the locked pendulums (the spec table's L marks); the hidden schedule (`hidden`: the one
// synchronizing schedule, slots in order, each its held pendulums) and the start holds (`start`; a locked pendulum is
// held in the same slots in both); the slack (budget − moves: 4, 4 | 4, 4 | 3, 3 | 3, 3 | 2, 2); the idea it
// introduces and a teaching note of at most 80 characters.
//
// Every recipe uses only ideas introduced by its band or an earlier one (spec "Ideas"): band index 0 `hold`,
// `release`; 1 `lock`, `dodge`; 2 `duet`, `window`; 3 `trio`, `reach`; 4 `quartet`, `cycle`. The recipes were found on
// an exact model of the committed rules by the lead's scripts (`authored.json`, drawn with each band's generator from
// `SeededRandom(derive(derive(S, 1000 + i), k))`, k = 1, 13, 4, 14, 54, 24, 113, 1, 59, 13): each has exactly one
// synchronizing schedule, the hidden one, at the stated fewest toggles, and as written its probe is settled, so the
// compiler's authored check runs 0 repair rounds. The compiler's authored check (the repair loop with 0 rounds, the
// "pt-key" level, acceptance with moves 1 … 12 and the recipe's own slack, the idea check against its band, the seen
// check) is the proof; a failing recipe refuses the whole compilation. No recipe is copied from another game.
//
// Per band (authored first, second): moves 2, 2 | 2, 2 | 3, 3 | 4, 4 | 9, 6; budget = moves + slack 6, 6 | 6, 6 |
// 6, 6 | 7, 7 | 11, 8; contrasts p0 s0 unsynced, p0 s0 unsynced | p0 s0 unsynced, p0 s0 unsynced | p0 s0
// contact:10:0,1, p0 s0 unsynced | p2 s0 contact:3:1,2, p1 s0 contact:1:1,2 | p0 s0 unsynced, p0 s0 unsynced (spec
// table); solver work 7, 7 | 31, 15 | 29, 91 | 31, 151 | 181, 125; certificate entries 4, 4 | 16, 8 | 15, 46 | 16, 76 |
// 91, 63.

extension TimeglassCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Authored recipes"): `hold`, `release` | `lock`,
    /// `dodge` | `duet`, `window` | `trio`, `reach` | `quartet`, `cycle`.
    ///
    /// Moves 2, 2 | 2, 2 | 3, 3 | 4, 4 | 9, 6; slack 4 | 4 | 3 | 3 | 2. Built once; deterministic. Cost: O(1).
    static let standardAuthored: [TimeglassRecipe] = authoredBandOne() + authoredBandTwo() + authoredBandThree()
        + authoredBandFour() + authoredBandFive()

    /// The recipe of `width`, the pendulum `rows` (pivot, amplitude, offset, direction, mark; index order), `loop`,
    /// `window`, `locked`, the `hidden` and `start` holds (one list per slot), `slack`, `idea` and `note`. A row of
    /// another length is a programming error. Cost: O(pendulums + slots).
    static func authoredRecipe(width: Int, rows: [[Int]], loop: Int, window: [Int], locked: [Int], hidden: [[Int]],
                               start: [[Int]], slack: Int, idea: TimeglassIdea, note: String) -> TimeglassRecipe {
        var pivots: [Int] = []
        var amplitudes: [Int] = []
        var offsets: [Int] = []
        var directions: [Int] = []
        var marks: [Int] = []
        for row in rows {
            precondition(row.count == 5, "a pendulum row has pivot, amplitude, offset, direction and mark")
            pivots.append(row[0])
            amplitudes.append(row[1])
            offsets.append(row[2])
            directions.append(row[3])
            marks.append(row[4])
        }
        return TimeglassRecipe(width: width, pivots: pivots, amplitudes: amplitudes, offsets: offsets,
                               directions: directions, marks: marks, loop: loop, window: window, locked: locked,
                               hidden: TimeglassSchedule(holds: hidden), start: TimeglassSchedule(holds: start),
                               slack: slack, idea: idea, note: note)
    }

    /// Band index 0: `hold`, `release`. Cost: O(1).
    private static func authoredBandOne() -> [TimeglassRecipe] {
        // Authored 1 (hold): width 4, loop 2; p0 (2,1,−1,+1,1); window 10 … 10; hidden "0|0", start "-|-"; 2 toggles
        // (p0 s0 +, p0 s1 +), budget 6; contrast p0 s0 "unsynced"; work 7, certificate 4.
        let p01: [Int] = [2, 1, -1, 1, 1]
        let hidden01: [[Int]] = [[0], [0]]
        let start01: [[Int]] = [[], []]
        let a01: TimeglassRecipe = authoredRecipe(
            width: 4, rows: [p01], loop: 2, window: [10, 10], locked: [], hidden: hidden01, start: start01,
            slack: 4, idea: .hold,
            note: "A hold makes the pendulum wait one tick in its slot, every time round.")
        // Authored 2 (release): width 6, loop 2; p0 (2,2,+1,−1,1); window 10 … 10; hidden "-|-", start "0|0"; 2
        // toggles (p0 s0 −, p0 s1 −), budget 6; contrast p0 s0 "unsynced"; work 7, certificate 4.
        let p02: [Int] = [2, 2, 1, -1, 1]
        let hidden02: [[Int]] = [[], []]
        let start02: [[Int]] = [[0], [0]]
        let a02: TimeglassRecipe = authoredRecipe(
            width: 6, rows: [p02], loop: 2, window: [10, 10], locked: [], hidden: hidden02, start: start02,
            slack: 4, idea: .release,
            note: "Release a hold and the pendulum swings on toward its mark.")
        return [a01, a02]
    }

    /// Band index 1: `lock`, `dodge`. Cost: O(1).
    private static func authoredBandTwo() -> [TimeglassRecipe] {
        // Authored 3 (lock): width 11, loop 4; p0 (3,2,−2,+1,1), p1 (7,2,+1,−1,6) locked; window 5 … 5; hidden
        // "0,1|0|0|0,1", start "0,1|-|0|1"; 2 toggles (p0 s1 +, p0 s3 +), budget 6; contrast p0 s0 "unsynced"; work 31,
        // certificate 16.
        let p03a: [Int] = [3, 2, -2, 1, 1]
        let p03b: [Int] = [7, 2, 1, -1, 6]
        let hidden03: [[Int]] = [[0, 1], [0], [0], [0, 1]]
        let start03: [[Int]] = [[0, 1], [], [0], [1]]
        let a03: TimeglassRecipe = authoredRecipe(
            width: 11, rows: [p03a, p03b], loop: 4, window: [5, 5], locked: [1], hidden: hidden03, start: start03,
            slack: 4, idea: .lock,
            note: "A locked pendulum keeps its holds: time the free one around it.")
        // Authored 4 (dodge): width 8, loop 3; p0 (2,2,−2,+1,0), p1 (5,1,−1,+1,5) locked; window 11 … 11; hidden
        // "0|0,1|0", start "-|0,1|-" (its run meets a contact); 2 toggles (p0 s0 +, p0 s2 +), budget 6; contrast p0 s0
        // "unsynced"; work 15, certificate 8.
        let p04a: [Int] = [2, 2, -2, 1, 0]
        let p04b: [Int] = [5, 1, -1, 1, 5]
        let hidden04: [[Int]] = [[0], [0, 1], [0]]
        let start04: [[Int]] = [[], [0, 1], []]
        let a04: TimeglassRecipe = authoredRecipe(
            width: 8, rows: [p04a, p04b], loop: 3, window: [11, 11], locked: [1], hidden: hidden04, start: start04,
            slack: 4, idea: .dodge,
            note: "Bobs may never touch or pass through each other before the alignment.")
        return [a03, a04]
    }

    /// Band index 2: `duet`, `window`. Cost: O(1).
    private static func authoredBandThree() -> [TimeglassRecipe] {
        // Authored 5 (duet): width 10, loop 3; p0 (3,2,0,−1,1), p1 (6,2,+1,+1,5); window 10 … 10; hidden "-|1|1",
        // start "1|0,1|0,1"; 3 toggles (p0 s1 −, p0 s2 −, p1 s0 −), budget 6; contrast p0 s0 "contact:10:0,1"; work
        // 29, certificate 15.
        let p05a: [Int] = [3, 2, 0, -1, 1]
        let p05b: [Int] = [6, 2, 1, 1, 5]
        let hidden05: [[Int]] = [[], [1], [1]]
        let start05: [[Int]] = [[1], [0, 1], [0, 1]]
        let a05: TimeglassRecipe = authoredRecipe(
            width: 10, rows: [p05a, p05b], loop: 3, window: [10, 10], locked: [], hidden: hidden05, start: start05,
            slack: 3, idea: .duet,
            note: "Two free pendulums: both shadows must land on their marks at once.")
        // Authored 6 (window): width 10, loop 4; p0 (3,2,+1,−1,4), p1 (7,2,−2,+1,9); window 3 … 4; hidden "0|0|0|0",
        // start "0,1|-|0|-"; 3 toggles (p0 s1 +, p0 s3 +, p1 s0 −), budget 6; contrast p0 s0 "unsynced"; work 91,
        // certificate 46.
        let p06a: [Int] = [3, 2, 1, -1, 4]
        let p06b: [Int] = [7, 2, -2, 1, 9]
        let hidden06: [[Int]] = [[0], [0], [0], [0]]
        let start06: [[Int]] = [[0, 1], [], [0], []]
        let a06: TimeglassRecipe = authoredRecipe(
            width: 10, rows: [p06a, p06b], loop: 4, window: [3, 4], locked: [], hidden: hidden06, start: start06,
            slack: 3, idea: .window,
            note: "The target window spans several ticks; the first aligned tick counts.")
        return [a05, a06]
    }

    /// Band index 3: `trio`, `reach`. Cost: O(1).
    private static func authoredBandFour() -> [TimeglassRecipe] {
        // Authored 7 (trio): width 11, loop 4; p0 (2,2,−2,+1,2) locked, p1 (5,2,−2,+1,6) locked, p2 (8,2,0,−1,9);
        // window 4 … 5; hidden "-|0|0|0", start "2|0,2|0,2|0,2"; 4 toggles (p2 s0 … s3 −), budget 7; contrast p2 s0
        // "contact:3:1,2"; work 31, certificate 16.
        let p07a: [Int] = [2, 2, -2, 1, 2]
        let p07b: [Int] = [5, 2, -2, 1, 6]
        let p07c: [Int] = [8, 2, 0, -1, 9]
        let hidden07: [[Int]] = [[], [0], [0], [0]]
        let start07: [[Int]] = [[2], [0, 2], [0, 2], [0, 2]]
        let a07: TimeglassRecipe = authoredRecipe(
            width: 11, rows: [p07a, p07b, p07c], loop: 4, window: [4, 5], locked: [0, 1], hidden: hidden07,
            start: start07, slack: 3, idea: .trio,
            note: "Three shadows, one moment: every bob on its mark together.")
        // Authored 8 (reach): width 16, loop 4; p0 (3,3,+1,−1,2) locked, p1 (9,3,+1,+1,10), p2 (13,2,−2,+1,11);
        // window 6 … 7; hidden "0,1,2|0,1,2|1,2|1,2", start "0,1|0,1|1|1"; 4 toggles (p2 s0 … s3 +), budget 7;
        // contrast p1 s0 "contact:1:1,2"; work 151, certificate 76.
        let p08a: [Int] = [3, 3, 1, -1, 2]
        let p08b: [Int] = [9, 3, 1, 1, 10]
        let p08c: [Int] = [13, 2, -2, 1, 11]
        let hidden08: [[Int]] = [[0, 1, 2], [0, 1, 2], [1, 2], [1, 2]]
        let start08: [[Int]] = [[0, 1], [0, 1], [1], [1]]
        let a08: TimeglassRecipe = authoredRecipe(
            width: 16, rows: [p08a, p08b, p08c], loop: 4, window: [6, 7], locked: [0], hidden: hidden08,
            start: start08, slack: 3, idea: .reach,
            note: "A wide swing takes longer to come back: count its ticks.")
        return [a07, a08]
    }

    /// Band index 4: `quartet`, `cycle`. Cost: O(1).
    private static func authoredBandFive() -> [TimeglassRecipe] {
        // Authored 9 (quartet): width 19, loop 4; p0 (4,3,+2,−1,1), p1 (8,2,0,+1,8), p2 (11,2,−2,+1,9),
        // p3 (15,2,0,+1,16) locked; window 5 … 5; hidden "1,2|1,2,3|1,2|1,2,3", start "0,1|0,3|2|0,3"; 9 toggles
        // (p0 s0 −, p0 s1 −, p0 s3 −, p1 s1 +, p1 s2 +, p1 s3 +, p2 s0 +, p2 s1 +, p2 s3 +), budget 11; contrast p0 s0
        // "unsynced"; work 181, certificate 91.
        let p09a: [Int] = [4, 3, 2, -1, 1]
        let p09b: [Int] = [8, 2, 0, 1, 8]
        let p09c: [Int] = [11, 2, -2, 1, 9]
        let p09d: [Int] = [15, 2, 0, 1, 16]
        let hidden09: [[Int]] = [[1, 2], [1, 2, 3], [1, 2], [1, 2, 3]]
        let start09: [[Int]] = [[0, 1], [0, 3], [2], [0, 3]]
        let a09: TimeglassRecipe = authoredRecipe(
            width: 19, rows: [p09a, p09b, p09c, p09d], loop: 4, window: [5, 5], locked: [3], hidden: hidden09,
            start: start09, slack: 2, idea: .quartet,
            note: "Four pendulums share the line; one of them is locked.")
        // Authored 10 (cycle): width 18, loop 5; p0 (3,3,+3,−1,6), p1 (8,3,0,+1,8) locked, p2 (14,3,0,−1,14); window
        // 8 … 8; hidden "0,2|0,2|0,2|0,1,2|0,1,2", start "0|0|-|1|0,1,2"; 6 toggles (p0 s2 +, p0 s3 +, p2 s0 … s3 +),
        // budget 8; contrast p0 s0 "unsynced"; work 125, certificate 63.
        let p10a: [Int] = [3, 3, 3, -1, 6]
        let p10b: [Int] = [8, 3, 0, 1, 8]
        let p10c: [Int] = [14, 3, 0, -1, 14]
        let hidden10: [[Int]] = [[0, 2], [0, 2], [0, 2], [0, 1, 2], [0, 1, 2]]
        let start10: [[Int]] = [[0], [0], [], [1], [0, 1, 2]]
        let a10: TimeglassRecipe = authoredRecipe(
            width: 18, rows: [p10a, p10b, p10c], loop: 5, window: [8, 8], locked: [1], hidden: hidden10,
            start: start10, slack: 2, idea: .cycle,
            note: "A five-slot loop: each hold repeats every five ticks.")
        return [a09, a10]
    }
}
