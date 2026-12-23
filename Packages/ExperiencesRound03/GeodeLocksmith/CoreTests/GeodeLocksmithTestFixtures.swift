// GeodeLocksmithTestFixtures — feature R03-G25-01 T-R03G2501-006 (agent A). The fixed levels shared by every test file
// of `GeodeLocksmithCoreTests` (level, geode, play, puzzle and counterexample tests), the pin check, a small
// deterministic linear congruential sequence (seed 1), the enumeration of every state and an independent plain
// evaluation of the rules: a literal normal table, its own sixth-turn arithmetic ((q, r) → (−r, q + r) applied t mod 6
// times), its own inequality a·q + b·r ≤ offset, its own row-major order and its own judgement — written without
// `HalfSpace`, `RingTurns`, `HexCell` members other than `init(q:r:)`, `q` and `r`, or any `GeodeLocksmithGeode`
// function, so the tests compare two separate evaluations.
//
// Public names (binding for agents B, C and D, brief of R03-G25-01):
// - Levels (each `static func <name>() throws(GeodeLocksmithError) -> GeodeLocksmithLevel`):
//   `GeodeLocksmithFixtures.fxSmall()`, `cxMass()`, `cxShape()`, `cxCleave()`, `solo()`, `locked()`, `plain()`,
//   `deep()`, `wide()`, `tight()`; `all()` (all ten, in the order of data-model.md §Fixed levels);
//   `variant(_:target:start:)` (a re-validated copy, id + "-v", `certifiedImpossible: false`; throws like the
//   initializer); `allStates(_:)` (every state, normal outermost, then the offset, then the free rings inside out);
//   `state(_:)` (a state from a model line such as "51/1/1"); `cells(_:)` (cells from a text "q.r q.r …").
// - `GeodeLocksmithPlain` (`placed`, `key`, `judgeText`); `GeodeLocksmithLCG` (`init(seed:)`, `next(below:)`);
//   `checkPin(_:_:_:sourceLocation:)`.
//
// The ten fixed levels (data-model.md §Fixed levels): every crystal list (all rings, row-major) and every target list
// below is the literal list printed by the independent Python model (`LEVELS`, `allcrystals`, 2026-12-23); every level
// passes the model's `validate`, no start is solved, only the three `cx` levels are `certifiedImpossible`, and only
// `r03-g25-solo` (ring index 0) and `r03-g25-locked` (ring index 1) lock a ring.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

/// Compares `actual` with the pinned value; a pin "RECORD" prints the value and records an Issue instead.
func checkPin(_ label: String, _ actual: String, _ pinned: String,
              sourceLocation: SourceLocation = #_sourceLocation) {
    if pinned == "RECORD" {
        print("GeodeLocksmithCoreTests pin \(label): \(actual)")
        Issue.record("pin \(label) not pinned yet: \(actual)", sourceLocation: sourceLocation)
    } else {
        #expect(actual == pinned, "pinned \(label)", sourceLocation: sourceLocation)
    }
}

enum GeodeLocksmithFixtures {
    typealias Level = GeodeLocksmithLevel
    typealias E = GeodeLocksmithError
    typealias State = GeodeLocksmithState

    /// The parallel q and r lists of `cells`, in the given order.
    static func columns(_ cells: [HexCell]) -> (q: [Int], r: [Int]) {
        var qs: [Int] = []
        var rs: [Int] = []
        for cell in cells {
            qs.append(cell.q)
            rs.append(cell.r)
        }
        return (q: qs, r: rs)
    }

    /// The cells of a text "q.r q.r …" (for example "2.-2 0.-1"), in the given order; an unreadable number reads as 0.
    static func cells(_ text: String) -> [HexCell] {
        var result: [HexCell] = []
        for part in text.split(separator: " ") {
            let halves: [Substring] = part.split(separator: ".", omittingEmptySubsequences: false)
            let q: Int = halves.count > 0 ? Int(halves[0]) ?? 0 : 0
            let r: Int = halves.count > 1 ? Int(halves[1]) ?? 0 : 0
            result.append(HexCell(q: q, r: r))
        }
        return result
    }

    /// A level from literal texts: `crystals` (all rings, row-major) and `target` (row-major) as "q.r" lists, the start
    /// `line` (as ``state(_:)`` reads it).
    static func level(_ name: String, rings: Int, crystals: String, start: String, locked: [Int] = [],
                      target: String, budget: Int, certified: Bool = false) throws(E) -> Level {
        let stored: (q: [Int], r: [Int]) = columns(cells(crystals))
        let wanted: (q: [Int], r: [Int]) = columns(cells(target))
        let first: State = state(start)
        return try Level(id: "r03-g25-" + name, rings: rings, crystalQ: stored.q, crystalR: stored.r,
                         turns: first.turns, cutNormal: first.cutNormal, cutOffset: first.cutOffset, locked: locked,
                         targetQ: wanted.q, targetR: wanted.r, budget: budget, certifiedImpossible: certified)
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g25-fx-small (the certified fixture): R = 2, ring 1 `0.-1 1.-1`, ring 2 `2.-2 2.0 -2.1`, start `51/1/1`,
    /// target `2.-1 -2.0 -1.0 -1.1`, budget 6. The start reads missing:2.-1 with 8 moves; the only solving state is
    /// `43/2/1` (4 edits, 12 shortest sequences).
    static func fxSmall() throws(E) -> Level {
        try level("fx-small", rings: 2, crystals: "2.-2 0.-1 1.-1 2.0 -2.1", start: "51/1/1",
                  target: "2.-1 -2.0 -1.0 -1.1", budget: 6)
    }

    /// r03-g25-cx-mass (counterexample 1): the fixture's rings and start, target `1.0 -1.1 0.1` (three ring-1 cells,
    /// ring 1 holds two crystals), budget 4; `certifiedImpossible`. 864 states missing:1.0, 216 missing:-1.1.
    static func cxMass() throws(E) -> Level {
        try level("cx-mass", rings: 2, crystals: "2.-2 0.-1 1.-1 2.0 -2.1", start: "51/1/1",
                  target: "1.0 -1.1 0.1", budget: 4, certified: true)
    }

    /// r03-g25-cx-shape (counterexample 2): ring 1 `1.0`, ring 2 `2.-2 2.-1` (neighbours under every turn), start
    /// `00/0/0`, target `2.-2 0.2` (four apart), budget 4; `certifiedImpossible`. All 1,080 states read missing.
    static func cxShape() throws(E) -> Level {
        try level("cx-shape", rings: 2, crystals: "2.-2 2.-1 1.0", start: "00/0/0", target: "2.-2 0.2", budget: 4,
                  certified: true)
    }

    /// r03-g25-cx-cleave (counterexample 3): ring 1 `0.-1 -1.0 1.0 0.1`, ring 2 `2.-2 -2.2`, start `01/0/0`, target
    /// `2.-2 -2.2`, budget 6; `certifiedImpossible`. 960 missing, 120 excess.
    static func cxCleave() throws(E) -> Level {
        try level("cx-cleave", rings: 2, crystals: "2.-2 0.-1 -1.0 1.0 0.1 -2.2", start: "01/0/0",
                  target: "2.-2 -2.2", budget: 6, certified: true)
    }

    // MARK: Further levels

    /// r03-g25-solo: ring 1 `1.-1 0.1` (locked, ring index 0), ring 2 `2.0 1.1 -1.2`, start `20/5/-1`, target
    /// `2.0 0.1 1.1`, budget 5. 180 states; the solving state `20/3/0` is 3 edits away.
    static func solo() throws(E) -> Level {
        try level("solo", rings: 2, crystals: "1.-1 2.0 0.1 1.1 -1.2", start: "20/5/-1", locked: [0],
                  target: "2.0 0.1 1.1", budget: 5)
    }

    /// r03-g25-locked: ring 1 `0.-1 -1.0 -1.1`, ring 2 `2.-2 -2.0 -2.2 0.2` (locked, ring index 1), start `00/2/0`,
    /// target `2.-2 1.-1 -2.2 0.2`, budget 5. 180 states; the solving state `10/4/0` is 3 edits away.
    static func locked() throws(E) -> Level {
        try level("locked", rings: 2, crystals: "2.-2 0.-1 -2.0 -1.0 -1.1 -2.2 0.2", start: "00/2/0", locked: [1],
                  target: "2.-2 1.-1 -2.2 0.2", budget: 5)
    }

    /// r03-g25-plain: ring 1 `1.-1 1.0 0.1`, ring 2 `0.-2 2.-2 2.0 -2.1 1.1`, start `04/3/-1`, target
    /// `0.-2 1.-2 -2.0 -1.0 -1.1 -2.2`, budget 8. The start reads missing:0.-2; the solving state is `24/1/0`.
    static func plain() throws(E) -> Level {
        try level("plain", rings: 2, crystals: "0.-2 2.-2 1.-1 1.0 2.0 -2.1 0.1 1.1", start: "04/3/-1",
                  target: "0.-2 1.-2 -2.0 -1.0 -1.1 -2.2", budget: 8)
    }

    /// r03-g25-deep: R = 3, ring 1 `0.-1 1.-1`, ring 2 `2.-2 2.-1 -2.1`, ring 3 `1.-3 1.2 -3.3 0.3`, start `315/5/0`,
    /// target `2.-1 3.-1 3.0 -1.1 0.1 0.3`, budget 8. 9,072 states; the solving state is `335/3/1`.
    static func deep() throws(E) -> Level {
        try level("deep", rings: 3, crystals: "1.-3 2.-2 0.-1 1.-1 2.-1 -2.1 1.2 -3.3 0.3", start: "315/5/0",
                  target: "2.-1 3.-1 3.0 -1.1 0.1 0.3", budget: 8)
    }

    /// r03-g25-wide: R = 3, ring 1 `0.-1 -1.0 0.1`, ring 2 `1.-2 2.-2 -1.-1 -2.0 -2.2 0.2`, ring 3 `0.-3 1.-3 2.-3
    /// -1.-2 -3.1 2.1 -3.3 -2.3`, start `341/5/3` (offset at the rim), a 12-cell target, budget 12. The solving state
    /// is `440/3/1`.
    static func wide() throws(E) -> Level {
        try level("wide", rings: 3,
                  crystals: "0.-3 1.-3 2.-3 -1.-2 1.-2 2.-2 -1.-1 0.-1 -2.0 -1.0 -3.1 0.1 2.1 -2.2 0.2 -3.3 -2.3",
                  start: "341/5/3", target: "0.-3 1.-3 2.-3 -1.-2 2.-2 1.-1 2.0 -1.1 0.1 2.1 -1.2 0.2", budget: 12)
    }

    /// r03-g25-tight: ring 1 `-1.0 0.1`, ring 2 `-2.0 1.1 -2.2 -1.2`, start `13/0/1`, target
    /// `0.-2 -1.-1 0.-1 -2.1 -1.1`, budget 1. Two solving states: `12/0/1` (1 edit) and `12/0/0` (2 edits).
    static func tight() throws(E) -> Level {
        try level("tight", rings: 2, crystals: "-2.0 -1.0 0.1 1.1 -2.2 -1.2", start: "13/0/1",
                  target: "0.-2 -1.-1 0.-1 -2.1 -1.1", budget: 1)
    }

    /// The ten fixed levels, in the order of data-model.md §Fixed levels.
    static func all() throws(E) -> [Level] {
        try [fxSmall(), cxMass(), cxShape(), cxCleave(), solo(), locked(), plain(), deep(), wide(), tight()]
    }

    /// Rebuilds `level` with another target (any order; sorted row-major inside) and start; certifiedImpossible false;
    /// id = level.id + "-v". Rings, crystals, locked rings and budget as stored.
    /// - Throws: the first ``GeodeLocksmithError`` of the copy (for example `startSolved` when `start` solves it).
    static func variant(_ level: Level, target: [HexCell], start: State) throws(E) -> Level {
        var sorted: [HexCell] = target
        sorted.sort { (lhs: HexCell, rhs: HexCell) -> Bool in lhs.r != rhs.r ? lhs.r < rhs.r : lhs.q < rhs.q }
        let lists: (q: [Int], r: [Int]) = columns(sorted)
        return try Level(id: level.id + "-v", rings: level.rings, crystalQ: level.crystalQ, crystalR: level.crystalR,
                         turns: start.turns, cutNormal: start.cutNormal, cutOffset: start.cutOffset,
                         locked: level.locked, targetQ: lists.q, targetR: lists.r, budget: level.budget,
                         certifiedImpossible: false)
    }

    /// Every state: free ring turns (0 … 5, lower ring index most significant), locked rings as stored, then normal
    /// 0 … 5, then offset −R … R; nested with the normal outermost, then the offset, then the free rings inside out
    /// (the constraint form's order); count = 6 · (2R + 1) · 6^free (1,080 for the fixture, 180 for `r03-g25-solo`
    /// and `r03-g25-locked`, 9,072 for `r03-g25-deep` and `r03-g25-wide`). Written without the kernel.
    static func allStates(_ level: Level) -> [State] {
        var free: [Int] = []
        for ring in 0..<level.rings {
            var isLocked: Bool = false
            for entry in level.locked where entry == ring { isLocked = true }
            if !isLocked { free.append(ring) }
        }
        var turnLists: [[Int]] = [level.turns]
        for ring in free {
            var next: [[Int]] = []
            for turns in turnLists {
                for value in 0..<6 {
                    var changed: [Int] = turns
                    changed[ring] = value
                    next.append(changed)
                }
            }
            turnLists = next
        }
        var result: [State] = []
        for normal in 0..<6 {
            var offset: Int = -level.rings
            while offset <= level.rings {
                for turns in turnLists { result.append(State(turns: turns, cutNormal: normal, cutOffset: offset)) }
                offset += 1
            }
        }
        return result
    }

    /// Builds a state from a model line like "51/1/1", "315/5/0" or "20/5/-1": single-digit turns (innermost first),
    /// then "/<normal>/<offset>". An unreadable number reads as 0.
    static func state(_ line: String) -> State {
        let parts: [Substring] = line.split(separator: "/", omittingEmptySubsequences: false)
        var turns: [Int] = []
        if parts.count > 0 {
            for character in parts[0] { turns.append(Int(String(character)) ?? 0) }
        }
        let normal: Int = parts.count > 1 ? Int(parts[1]) ?? 0 : 0
        let offset: Int = parts.count > 2 ? Int(parts[2]) ?? 0 : 0
        return State(turns: turns, cutNormal: normal, cutOffset: offset)
    }
}

/// Linear congruential sequence: x = x &* 6364136223846793005 &+ 1442695040888963407; next = Int((x >> 33) % bound).
struct GeodeLocksmithLCG {
    /// The current state.
    var state: UInt64

    /// A sequence starting at `seed` (the tests use seed 1).
    init(seed: UInt64 = 1) {
        self.state = seed
    }

    /// The next value in 0 ..< `bound` (a bound below 1 reads as 1), from the state shifted right by 33 bits.
    mutating func next(below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(max(bound, 1)))
    }
}

/// The independent plain evaluation (see the file header): a literal normal table, its own sixth-turn arithmetic, its
/// own inequality a·q + b·r ≤ offset, its own row-major order and judgement. Reads only the level's raw fields and the
/// state; never uses `HalfSpace`, `RingTurns`, `HexCell` members beyond `init(q:r:)`, `q` and `r`, or
/// `GeodeLocksmithGeode`. A missing turn counts as 0; a normal outside 0 … 5 holds no cell.
enum GeodeLocksmithPlain {
    /// The literal cut normals: (1, 0) (1, 1) (0, 1) (−1, 0) (−1, −1) (0, −1).
    static let normalA: [Int] = [1, 1, 0, -1, -1, 0]
    /// The second components of the literal cut normals.
    static let normalB: [Int] = [0, 1, 1, 0, -1, -1]

    /// max(|q|, |r|, |q + r|), written out.
    static func ringDistance(_ q: Int, _ r: Int) -> Int {
        let a: Int = q < 0 ? -q : q
        let b: Int = r < 0 ? -r : r
        let s: Int = q + r < 0 ? -(q + r) : q + r
        var best: Int = a
        if b > best { best = b }
        if s > best { best = s }
        return best
    }

    /// `cells` sorted by r, then q (its own comparison, not `HexCell`'s `<`).
    static func rowMajor(_ cells: [HexCell]) -> [HexCell] {
        var result: [HexCell] = cells
        result.sort { (lhs: HexCell, rhs: HexCell) -> Bool in lhs.r != rhs.r ? lhs.r < rhs.r : lhs.q < rhs.q }
        return result
    }

    /// Whether `cells` holds (q, r), compared coordinate by coordinate.
    static func holds(_ cells: [HexCell], _ q: Int, _ r: Int) -> Bool {
        for cell in cells where cell.q == q && cell.r == r { return true }
        return false
    }

    /// The turn of ring index `ring` in `state` taken to 0 … 5 by hand; 0 when missing.
    static func turn(_ state: GeodeLocksmithState, ring: Int) -> Int {
        if ring < 0 || ring >= state.turns.count { return 0 }
        let value: Int = state.turns[ring] % 6
        return value < 0 ? value + 6 : value
    }

    /// The placed crystals of ring index `ring`: each raw crystal at distance ring + 1 turned (q, r) → (−r, q + r)
    /// t times, row-major; [] for a ring outside 0 … R − 1.
    static func placed(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState, ring: Int) -> [HexCell] {
        if ring < 0 || ring >= level.rings { return [] }
        let times: Int = turn(state, ring: ring)
        var result: [HexCell] = []
        var index: Int = 0
        while index < level.crystalQ.count && index < level.crystalR.count {
            var q: Int = level.crystalQ[index]
            var r: Int = level.crystalR[index]
            if ringDistance(q, r) == ring + 1 {
                var step: Int = 0
                while step < times {
                    let turnedQ: Int = -r
                    let turnedR: Int = q + r
                    q = turnedQ
                    r = turnedR
                    step += 1
                }
                result.append(HexCell(q: q, r: r))
            }
            index += 1
        }
        return rowMajor(result)
    }

    /// The key: every placed crystal with a·q + b·r ≤ offset for the literal normal (a, b), row-major; [] for a
    /// normal outside 0 … 5.
    static func key(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> [HexCell] {
        if state.cutNormal < 0 || state.cutNormal >= 6 { return [] }
        let a: Int = normalA[state.cutNormal]
        let b: Int = normalB[state.cutNormal]
        var result: [HexCell] = []
        for ring in 0..<level.rings {
            for cell in placed(level, state, ring: ring) where a * cell.q + b * cell.r <= state.cutOffset {
                result.append(cell)
            }
        }
        return rowMajor(result)
    }

    /// The physical judgement text: the first target cell (row-major) not in the key ("missing:q.r"), else the first
    /// key cell not in the target ("excess:q.r"), else "solved".
    static func judgeText(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> String {
        var target: [HexCell] = []
        var index: Int = 0
        while index < level.targetQ.count && index < level.targetR.count {
            target.append(HexCell(q: level.targetQ[index], r: level.targetR[index]))
            index += 1
        }
        target = rowMajor(target)
        let opened: [HexCell] = key(level, state)
        for cell in target where !holds(opened, cell.q, cell.r) { return "missing:\(cell.q).\(cell.r)" }
        for cell in opened where !holds(target, cell.q, cell.r) { return "excess:\(cell.q).\(cell.r)" }
        return "solved"
    }
}
