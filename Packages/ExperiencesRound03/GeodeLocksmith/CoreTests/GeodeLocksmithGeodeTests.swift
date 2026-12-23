// GeodeLocksmithGeodeTests — feature R03-G25-01 T-R03G2501-009 (US3; contract §Game kernel, §Constraint form,
// §Malformed states, §Texts; data-model.md §Geode and cut, §Judgement, §Edits). The ring ids; the six normals, the
// cut plane and `onCutSide` against an independent inequality; every ring's placed crystals, the key and the
// judgement against the independent evaluation of `GeodeLocksmithPlain` (its own normal table, turn arithmetic,
// inequality and row-major judgement) on every state of r03-g25-fx-small, the three counterexamples, r03-g25-solo,
// r03-g25-locked and r03-g25-tight and on 200 states of r03-g25-deep and r03-g25-wide from the linear congruential
// sequence (seed 1); the named judgements; the constraint form (exact on every full assignment of every fixed level,
// sound against a brute-force check written in this file on every prefix of seven levels); the moves and their
// application; malformed states; the readout hash; the judgement digest and the descriptions.
//
// Predictions of the independent model (research S7, .autonomy/private/lead-scripts/g2501, 2026-12-23):
// - fx-small: 1,080 states, physical judgements 1,071 missing / 8 excess / 1 solved (43/2/1); its start 51/1/1
//   places ring 1 at 0.-1 -1.0, ring 2 at -1.-1 2.0 0.2 and lays open -1.-1 0.-1 -1.0 (missing:2.-1); reachable
//   within 0 … 12 edits: 1, 9, 40, 118, 260, 457, 671, 855, 980, 1,046, 1,072, 1,079, 1,080.
// - Prefixes / refuted prefixes of the constraint form: fx-small 1,297 / 1,271; cx-mass 1,297 / 1,276; cx-shape
//   1,297 / 1,276; cx-cleave 1,297 / 1,280; solo 217 / 206; locked 217 / 207; tight 1,297 / 1,266 (plain 1,279, deep
//   10,850 and wide 10,856 of 10,885 refuted; not enumerated here). No prefix of length 0 or 1 is refuted.
// - The 200 LCG states (seed 1; turns inside out, then the normal, then the offset index) are the same on deep and
//   wide: 199 distinct, all 200 missing; the first three 230/0/2, 524/3/1, 340/0/-2.
// - Readout hashes: 51/1/1 dce7103b…59011aac, 43/2/1 c28f5afb…58a01c34, 43/1/1 b8d0269b…a0e0ad7a; judgement digests
//   fx-small 2a673e0a…, cx-mass fb6f05cd…, cx-shape 19f5e159…, cx-cleave 4dd8f673…, solo 06822090…, locked
//   000fb1b6…, plain 5008cffd…, deep d67d2b0d…, wide c2aec793…, tight 0c9f5d98….
//
// Pinning rule (tasks.md): a pinned value "RECORD" records an Issue through `checkPin`; the lead pins the value after
// two agreeing host runs, each compared with the prediction of research S7. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
@testable import GeodeLocksmithCore

@Suite struct GeodeLocksmithGeodeTests {
    typealias Level = GeodeLocksmithLevel
    typealias Geode = GeodeLocksmithGeode
    typealias F = GeodeLocksmithFixtures
    typealias Plain = GeodeLocksmithPlain
    typealias Cell = HexCell
    typealias State = GeodeLocksmithState
    typealias Edit = GeodeLocksmithEdit
    typealias Judgement = GeodeLocksmithJudgement

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g25-fx-small start 51/1/1. "RECORD" until the lead pins the value printed
    /// by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedStartReadout: String =
        "dce7103bb007c354bd868c463e7c080069806ad05a8551816a56cafe59011aac"

    /// The pinned readout hash of the r03-g25-fx-small solution 43/2/1. "RECORD" likewise.
    static let pinnedSolutionReadout: String =
        "c28f5afb0eb0482150ce7ad7a7349ab590f57436c3ea3aaf000cb3eb98a01c34"

    /// The pinned readout hash of the r03-g25-fx-small excess state 43/1/1. "RECORD" likewise.
    static let pinnedExcessReadout: String =
        "b8d0269b325177e769608f872c281782b9deab2daf5cc60f6ad01f0a58e0ad7a"

    /// The pinned judgement digests of every fixed level, by level id. "RECORD" likewise.
    static let pinnedDigests: [String: String] = [
        "r03-g25-fx-small": "2a673e0a83bdc96766318ad705fef6f60ed085a894f8d712c254d539eccae97b",
        "r03-g25-cx-mass": "fb6f05cdc0b0e159a4a1d458484fd639ea411c608a3ab5ca558ff0bbeadf24c4",
        "r03-g25-cx-shape": "19f5e159dac144f786778b8e20d2aebd076e69b0343b0f6e70cfa453f977b682",
        "r03-g25-cx-cleave": "4dd8f6731dba03600f5868047cebec8e510fb2d082df818ce4370b5a1285b5c1",
        "r03-g25-solo": "068220903c52d1f12bacba17ca8c1296fd99fdea78301c94348800de6b1e9b00",
        "r03-g25-locked": "000fb1b691f1772ee5c6c02d6ba6a91d8edc1faa788728c96ad6f5382554b8f7",
        "r03-g25-plain": "5008cffd15f34aa81067c45e9378eacb3ceb9a1850c13f6236a121f67883e0fc",
        "r03-g25-deep": "d67d2b0daec170ef7dcc8cb61dc6491b1b99f82ac307686eecb086ac69b1a41a",
        "r03-g25-wide": "c2aec7930eb4778aac740422e763e8db94868c895837fed8a7d9e3eb24b33825",
        "r03-g25-tight": "0c9f5d98a39afdd6bda36760e5d680fc61655dfc6c0739b9b781b174d407b1f3",
    ]

    /// The readout text of the fixture's start 51/1/1, exactly as the independent model prints it.
    static let startText: String = "rings 2\n"
        + "crystals 2.-2;0.-1;1.-1;2.0;-2.1\n"
        + "state 51/1/1\n"
        + "ring 1 0.-1;-1.0\n"
        + "ring 2 -1.-1;2.0;0.2\n"
        + "cut 1 1\n"
        + "key -1.-1;0.-1;-1.0\n"
        + "target 2.-1;-2.0;-1.0;-1.1\n"
        + "judgement missing:2.-1\n"

    /// The readout text of the fixture's excess state 43/1/1, exactly as the independent model prints it.
    static let excessText: String = "rings 2\n"
        + "crystals 2.-2;0.-1;1.-1;2.0;-2.1\n"
        + "state 43/1/1\n"
        + "ring 1 -1.0;-1.1\n"
        + "ring 2 2.-1;-2.0;-2.2\n"
        + "cut 1 1\n"
        + "key 2.-1;-2.0;-1.0;-1.1;-2.2\n"
        + "target 2.-1;-2.0;-1.0;-1.1\n"
        + "judgement excess:-2.2\n"

    /// The ids of the ten fixed levels, in data-model order.
    static let levelIDs: [String] = ["r03-g25-fx-small", "r03-g25-cx-mass", "r03-g25-cx-shape", "r03-g25-cx-cleave",
                                     "r03-g25-solo", "r03-g25-locked", "r03-g25-plain", "r03-g25-deep",
                                     "r03-g25-wide", "r03-g25-tight"]

    /// The state count and physical judgement kinds (missing, excess, solved) of every fixed level, from the model
    /// (data-model.md §Fixed levels).
    static let everyStateKinds: [String: [Int]] = [
        "r03-g25-fx-small": [1_080, 1_071, 8, 1], "r03-g25-cx-mass": [1_080, 1_080, 0, 0],
        "r03-g25-cx-shape": [1_080, 1_080, 0, 0], "r03-g25-cx-cleave": [1_080, 960, 120, 0],
        "r03-g25-solo": [180, 166, 13, 1], "r03-g25-locked": [180, 156, 23, 1],
        "r03-g25-plain": [1_080, 1_062, 17, 1], "r03-g25-deep": [9_072, 9_046, 25, 1],
        "r03-g25-wide": [9_072, 9_062, 9, 1], "r03-g25-tight": [1_080, 1_069, 9, 2],
    ]

    /// The solving states of every fixed level, sorted by line, from the model (none on the three counterexamples).
    static let solutions: [String: [String]] = [
        "r03-g25-fx-small": ["43/2/1"], "r03-g25-cx-mass": [], "r03-g25-cx-shape": [], "r03-g25-cx-cleave": [],
        "r03-g25-solo": ["20/3/0"], "r03-g25-locked": ["10/4/0"], "r03-g25-plain": ["24/1/0"],
        "r03-g25-deep": ["335/3/1"], "r03-g25-wide": ["440/3/1"], "r03-g25-tight": ["12/0/0", "12/0/1"],
    ]

    /// Prefixes and refuted prefixes of the constraint form on the seven enumerated levels, from the model.
    static let prefixCounts: [String: [Int]] = [
        "r03-g25-fx-small": [1_297, 1_271], "r03-g25-cx-mass": [1_297, 1_276], "r03-g25-cx-shape": [1_297, 1_276],
        "r03-g25-cx-cleave": [1_297, 1_280], "r03-g25-solo": [217, 206], "r03-g25-locked": [217, 207],
        "r03-g25-tight": [1_297, 1_266],
    ]

    /// The start line and start judgement of every fixed level, from the model.
    static let starts: [String: [String]] = [
        "r03-g25-fx-small": ["51/1/1", "missing:2.-1"], "r03-g25-cx-mass": ["51/1/1", "missing:1.0"],
        "r03-g25-cx-shape": ["00/0/0", "missing:2.-2"], "r03-g25-cx-cleave": ["01/0/0", "missing:2.-2"],
        "r03-g25-solo": ["20/5/-1", "missing:2.0"], "r03-g25-locked": ["00/2/0", "missing:1.-1"],
        "r03-g25-plain": ["04/3/-1", "missing:0.-2"], "r03-g25-deep": ["315/5/0", "missing:2.-1"],
        "r03-g25-wide": ["341/5/3", "missing:0.-3"], "r03-g25-tight": ["13/0/1", "missing:0.-2"],
    ]

    /// The literal normal table (1, 0) (1, 1) (0, 1) (−1, 0) (−1, −1) (0, −1), written here.
    static let literalNormals: [(Int, Int)] = [(1, 0), (1, 1), (0, 1), (-1, 0), (-1, -1), (0, -1)]

    /// Colour words that must never appear as whole words in a description.
    static let colours: [String] = ["red", "green", "blue", "yellow", "orange", "purple", "cyan", "magenta", "white",
                                    "black", "gold", "silver", "amber", "violet", "pink", "grey", "gray", "indigo"]

    // MARK: Independent helpers

    /// The fixed level with `id`, from the fixtures.
    static func level(_ id: String) throws -> Level {
        for level in try F.all() where level.id == id { return level }
        Issue.record("no fixed level \(id)")
        return try F.fxSmall()
    }

    /// The cell written as "q.r".
    static func cell(_ text: String) -> Cell {
        let parts: [Substring] = text.split(separator: ".")
        let q: Int = parts.count == 2 ? Int(parts[0]) ?? 0 : 0
        let r: Int = parts.count == 2 ? Int(parts[1]) ?? 0 : 0
        return Cell(q: q, r: r)
    }

    /// The cells written as "q.r" joined by ";" ("" for none).
    static func cells(_ text: String) -> [Cell] {
        var result: [Cell] = []
        for part in text.split(separator: ";") { result.append(Self.cell(String(part))) }
        return result
    }

    /// The cells as "q.r" joined by ";", written here.
    static func cellsText(_ cells: [Cell]) -> String {
        var parts: [String] = []
        for cell in cells { parts.append(String(cell.q) + "." + String(cell.r)) }
        return parts.joined(separator: ";")
    }

    /// The state line written here: the turns as digits innermost first, then "/normal/offset".
    static func lineText(_ state: State) -> String {
        var text: String = ""
        for turn in state.turns { text += String(turn) }
        return text + "/" + String(state.cutNormal) + "/" + String(state.cutOffset)
    }

    /// The distance of (q, r) from the core, written here: max(|q|, |r|, |q + r|).
    static func distance(_ q: Int, _ r: Int) -> Int {
        max(abs(q), max(abs(r), abs(q + r)))
    }

    /// Every cell at distance 1 … `radius` (the core excluded), row-major, built here from the box −radius … radius.
    static func disc(_ radius: Int) -> [Cell] {
        var result: [Cell] = []
        guard radius >= 1 else { return result }
        for r in -radius...radius {
            for q in -radius...radius where Self.distance(q, r) >= 1 && Self.distance(q, r) <= radius {
                result.append(Cell(q: q, r: r))
            }
        }
        return result
    }

    /// `cell` turned `turns` sixth-turns about the core, written here ((q, r) → (−r, q + r) each, turns modulo 6).
    static func turned(_ cell: Cell, _ turns: Int) -> Cell {
        var q: Int = cell.q
        var r: Int = cell.r
        let count: Int = ((turns % 6) + 6) % 6
        for _ in 0..<count {
            let next: Int = q + r
            q = -r
            r = next
        }
        return Cell(q: q, r: r)
    }

    /// The free ring indices of `level` written here: 0 … R − 1 not locked, inside out.
    static func plainFree(_ level: Level) -> [Int] {
        var free: [Int] = []
        for ring in 0..<level.rings where !level.locked.contains(ring) { free.append(ring) }
        return free
    }

    /// The domain sizes written here: 6 for the normal, 2R + 1 for the offset, 6 per free ring.
    static func plainSizes(_ level: Level) -> [Int] {
        var sizes: [Int] = [6, 2 * level.rings + 1]
        for _ in Self.plainFree(level) { sizes.append(6) }
        return sizes
    }

    /// The full state of raw `values` (normal, offset index, free rings inside out), locked rings as stored.
    static func full(_ level: Level, _ values: [Int]) -> State {
        var turns: [Int] = level.turns
        let free: [Int] = Self.plainFree(level)
        for index in 0..<free.count where index + 2 < values.count { turns[free[index]] = values[index + 2] }
        let normal: Int = values.count > 0 ? values[0] : level.cutNormal
        let offset: Int = values.count > 1 ? values[1] - level.rings : level.cutOffset
        return State(turns: turns, cutNormal: normal, cutOffset: offset)
    }

    /// Every vector with entry i in 0 … sizes[i] − 1, lexicographic (the last entry fastest); one empty vector for [].
    static func vectors(_ sizes: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        for size in sizes where size < 1 { return result }
        var current: [Int] = Array(repeating: 0, count: sizes.count)
        while true {
            result.append(current)
            var position: Int = sizes.count - 1
            while position >= 0 && current[position] == sizes[position] - 1 {
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            current[position] += 1
        }
    }

    /// The judgement `judge` gives in the independent evaluation: "impossible" on a certified level, else physical.
    static func plainVerdict(_ level: Level, _ state: State) -> String {
        level.certifiedImpossible ? "impossible" : Plain.judgeText(level, state)
    }

    /// The constraint flags (missing, excess) of a full state from the independent key: some target cell not in the
    /// key; some key cell not a target cell.
    static func plainFlags(_ level: Level, _ state: State) -> (missing: Bool, excess: Bool) {
        let key: Set<Cell> = Set(Plain.key(level, state))
        let target: Set<Cell> = Set(level.target)
        var missing: Bool = false
        var excess: Bool = false
        for cell in target where !key.contains(cell) { missing = true }
        for cell in key where !target.contains(cell) { excess = true }
        return (missing, excess)
    }

    /// The moves written here: each free ring inside out (+1, −1), the normal (+1, −1), the offset (+1, −1) where it
    /// stays within −R … R.
    static func plainMoves(_ level: Level, _ state: State) -> [Edit] {
        var moves: [Edit] = []
        for ring in Self.plainFree(level) {
            moves.append(.turnRing(ring: ring, step: 1))
            moves.append(.turnRing(ring: ring, step: -1))
        }
        moves.append(.turnCut(step: 1))
        moves.append(.turnCut(step: -1))
        if state.cutOffset + 1 <= level.rings { moves.append(.shiftCut(step: 1)) }
        if state.cutOffset - 1 >= -level.rings { moves.append(.shiftCut(step: -1)) }
        return moves
    }

    /// `state` with a plain `edit` applied, written here (turns and the normal wrap modulo 6).
    static func plainApplied(_ state: State, _ edit: Edit) -> State {
        var turns: [Int] = state.turns
        var normal: Int = state.cutNormal
        var offset: Int = state.cutOffset
        switch edit {
        case let .turnRing(ring, step):
            turns[ring] = ((turns[ring] + step) % 6 + 6) % 6
        case let .turnCut(step):
            normal = ((normal + step) % 6 + 6) % 6
        case let .shiftCut(step):
            offset += step
        }
        return State(turns: turns, cutNormal: normal, cutOffset: offset)
    }

    /// The readout text of contract §Texts written from the independent placement, key and judgement.
    static func readoutText(_ level: Level, _ state: State) -> String {
        var text: String = "rings " + String(level.rings) + "\n"
        text += "crystals " + Self.cellsText(level.crystals) + "\n"
        text += "state " + Self.lineText(state) + "\n"
        for ring in 0..<level.rings {
            text += "ring " + String(ring + 1) + " " + Self.cellsText(Plain.placed(level, state, ring: ring)) + "\n"
        }
        text += "cut " + String(state.cutNormal) + " " + String(state.cutOffset) + "\n"
        text += "key " + Self.cellsText(Plain.key(level, state)) + "\n"
        text += "target " + Self.cellsText(level.target) + "\n"
        text += "judgement " + Plain.judgeText(level, state) + "\n"
        return text
    }

    /// The digest text of a plain breadth-first walk from the start ("<line> <physical judgement>" + LF per state,
    /// successors the plain moves in order), the count of states and the count within each distance 0 … 12.
    static func plainDigestText(_ level: Level) -> (text: String, states: Int, within: [Int]) {
        let start: State = level.startState
        var distance: [State: Int] = [start: 0]
        var queue: [State] = [start]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let state: State = queue[head]
            head += 1
            text += Self.lineText(state) + " " + Plain.judgeText(level, state) + "\n"
            for edit in Self.plainMoves(level, state) {
                let next: State = Self.plainApplied(state, edit)
                guard distance[next] == nil else { continue }
                distance[next] = (distance[state] ?? 0) + 1
                queue.append(next)
            }
        }
        var within: [Int] = []
        for limit in 0...12 {
            var count: Int = 0
            for value in distance.values where value <= limit { count += 1 }
            within.append(count)
        }
        return (text, queue.count, within)
    }

    /// The number of differences between the kernel and the independent evaluation at a well-formed `state`: every
    /// ring's placed crystals (`placed` and the readout), the key (`key` and the readout), the readout's target and
    /// judgement, `physicalJudge` and `judge`.
    static func mismatches(_ level: Level, _ state: State) -> Int {
        var count: Int = 0
        let readout: GeodeLocksmithReadout = Geode.readout(level, state)
        if readout.placed.count != level.rings { count += 1 }
        for ring in 0..<level.rings {
            let plain: [Cell] = Plain.placed(level, state, ring: ring)
            if Geode.placed(level, state, ring: ring) != plain { count += 1 }
            if ring < readout.placed.count && readout.placed[ring] != plain { count += 1 }
        }
        let key: [Cell] = Plain.key(level, state)
        if Geode.key(level, state) != key { count += 1 }
        if readout.key != key { count += 1 }
        if readout.target != level.target { count += 1 }
        let physical: String = Plain.judgeText(level, state)
        if readout.judgement.canonicalText != physical { count += 1 }
        if Geode.physicalJudge(level, state).canonicalText != physical { count += 1 }
        if Geode.judge(level, state).canonicalText != Self.plainVerdict(level, state) { count += 1 }
        return count
    }

    /// The whole words of `text` (split on every non-letter).
    static func words(_ text: String) -> [String] {
        text.split(whereSeparator: { !$0.isLetter }).map { String($0) }
    }

    /// The non-negative integers written in `text` (split on every non-digit; a sign is dropped).
    static func numbers(_ text: String) -> [Int] {
        var result: [Int] = []
        for part in text.split(whereSeparator: { !$0.isNumber }) {
            if let value = Int(part) { result.append(value) }
        }
        return result
    }

    // MARK: Ids

    @Test func ringIDsRoundTripAndRefuseNonCanonicalText() {
        for rings in 2...3 {
            for ring in 0..<rings {
                let expected: String = "g" + String(ring + 1)
                #expect(Geode.ringID(ring, rings: rings) == expected, "ring \(ring) of \(rings)")
                #expect(Geode.ring(id: expected, rings: rings) == ring, "\(expected) round-trips on \(rings)")
            }
            #expect(Geode.ringID(rings, rings: rings) == nil, "ring \(rings) of \(rings)")
            #expect(Geode.ringID(-1, rings: rings) == nil, "ring −1 of \(rings)")
            let refused: [String] = ["g0", "g01", "G1", "g", "g-1", "x", "", " g1", "g1 ", "gg1", "g+1"]
            for text in refused { #expect(Geode.ring(id: text, rings: rings) == nil, "\(text) on \(rings)") }
        }
        #expect(Geode.ring(id: "g3", rings: 2) == nil, "g3 on R = 2")
        #expect(Geode.ring(id: "g4", rings: 3) == nil, "g4 on R = 3")
    }

    // MARK: Normals and the cut

    @Test func normalsAndCutPlaneEqualTheLiteralTable() {
        #expect(Geode.normals.count == 6, "six normals")
        for index in 0..<min(Geode.normals.count, 6) {
            let normal: (a: Int, b: Int) = Geode.normals[index]
            let literal: (Int, Int) = Self.literalNormals[index]
            #expect(normal.a == literal.0 && normal.b == literal.1, "normal \(index)")
        }
        let plane: HalfSpace? = Geode.cutPlane(normal: 1, offset: 1)
        #expect(plane != nil, "normal 1, offset 1")
        if let plane {
            let fields: [Int64] = [Int64(plane.a), Int64(plane.b), Int64(plane.c), plane.d]
            #expect(fields == [1, 1, 0, 2], "(a, b, c, d) = (1, 1, 0, 2): d is the offset + 1")
        }
        for normal in 0..<6 {
            for offset in -3...3 {
                let literal: (Int, Int) = Self.literalNormals[normal]
                guard let cut = Geode.cutPlane(normal: normal, offset: offset) else {
                    Issue.record("normal \(normal), offset \(offset): no plane")
                    continue
                }
                let fields: [Int64] = [Int64(cut.a), Int64(cut.b), Int64(cut.c), cut.d]
                let expected: [Int64] = [Int64(literal.0), Int64(literal.1), 0, Int64(offset + 1)]
                #expect(fields == expected, "normal \(normal), offset \(offset)")
            }
        }
        for normal in [6, -1, 7, Int.max, Int.min] {
            #expect(Geode.cutPlane(normal: normal, offset: 0) == nil, "normal \(normal) has no plane")
        }
    }

    @Test func onCutSideEqualsTheIndependentInequality() {
        let cells: [Cell] = [Cell(q: 0, r: 0)] + Self.disc(3)
        #expect(cells.count == 37, "the core and rings 1 … 3")
        var different: Int = 0
        var inside: Int = 0
        for normal in 0..<6 {
            let literal: (Int, Int) = Self.literalNormals[normal]
            for offset in -3...3 {
                let state: State = State(turns: [0, 0, 0], cutNormal: normal, cutOffset: offset)
                for cell in cells {
                    let expected: Bool = literal.0 * cell.q + literal.1 * cell.r <= offset
                    if Geode.onCutSide(state, cell) != expected { different += 1 }
                    if expected { inside += 1 }
                }
            }
        }
        #expect(different == 0, "onCutSide is a·q + b·r ≤ offset on 37 cells, 6 normals, offsets −3 … 3")
        #expect(inside > 0 && inside < 37 * 42, "both sides occur")
        for normal in [-1, 6] {
            let state: State = State(turns: [0, 0], cutNormal: normal, cutOffset: 3)
            var on: Int = 0
            for cell in cells where Geode.onCutSide(state, cell) { on += 1 }
            #expect(on == 0, "a normal \(normal) puts no cell on the cut's side")
        }
    }

    // MARK: Placement and keys

    /// Every state of `id` (from `allStates`) against the independent evaluation, with the judgement kinds.
    @Test(arguments: ["r03-g25-fx-small", "r03-g25-cx-mass", "r03-g25-cx-shape", "r03-g25-cx-cleave",
                      "r03-g25-solo", "r03-g25-locked", "r03-g25-tight"])
    func everyStateMatchesTheIndependentEvaluation(id: String) throws {
        let level: Level = try Self.level(id)
        let expected: [Int] = Self.everyStateKinds[id] ?? [0, 0, 0, 0]
        let every: [State] = F.allStates(level)
        #expect(every.count == expected[0], "\(id) states")
        #expect(Set(every).count == every.count, "\(id) states are distinct")
        var count: Int = 0
        var tally: [Int] = [0, 0, 0]
        var lines: [String] = []
        for state in every {
            count += Self.mismatches(level, state)
            if state.line != Self.lineText(state) { count += 1 }
            let text: String = Geode.physicalJudge(level, state).canonicalText
            if text.hasPrefix("missing:") { tally[0] += 1 }
            if text.hasPrefix("excess:") { tally[1] += 1 }
            if text == "solved" {
                tally[2] += 1
                lines.append(Self.lineText(state))
            }
        }
        #expect(count == 0, "\(id): placement, keys and judgements equal the independent evaluation")
        #expect(tally == Array(expected[1...]), "\(id) judgement kinds")
        #expect(lines.sorted() == (Self.solutions[id] ?? []), "\(id) solving states")
    }

    @Test func pseudoRandomStatesOfDeepAndWideMatchTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.deep(), try F.wide()]
        for level in levels {
            #expect(level.rings == 3 && level.locked.isEmpty, "\(level.id): three free rings")
            var generator: GeodeLocksmithLCG = GeodeLocksmithLCG(seed: 1)
            var count: Int = 0
            var distinct: Set<State> = []
            var tally: [Int] = [0, 0, 0]
            var first: [String] = []
            for _ in 0..<200 {
                var turns: [Int] = []
                for _ in 0..<3 { turns.append(generator.next(below: 6)) }
                let normal: Int = generator.next(below: 6)
                let offset: Int = generator.next(below: 7) - 3
                let state: State = State(turns: turns, cutNormal: normal, cutOffset: offset)
                distinct.insert(state)
                if first.count < 3 { first.append(Self.lineText(state)) }
                count += Self.mismatches(level, state)
                let text: String = Plain.judgeText(level, state)
                if text.hasPrefix("missing:") { tally[0] += 1 }
                if text.hasPrefix("excess:") { tally[1] += 1 }
                if text == "solved" { tally[2] += 1 }
            }
            #expect(first == ["230/0/2", "524/3/1", "340/0/-2"], "\(level.id): the sequence (seed 1)")
            #expect(count == 0, "\(level.id): 200 states from the LCG (seed 1)")
            #expect(distinct.count == 199, "\(level.id): 199 distinct states (the model)")
            #expect(tally == [200, 0, 0], "\(level.id) judgement kinds (the model)")
            for line in Self.solutions[level.id] ?? [] {
                #expect(Self.mismatches(level, F.state(line)) == 0, "\(level.id) solution \(line)")
            }
        }
        for level in try F.all() {
            let start: [String] = Self.starts[level.id] ?? ["", ""]
            #expect(level.startState.line == start[0], "\(level.id) start line")
            #expect(Self.lineText(level.startState) == start[0], "\(level.id) start written here")
            #expect(Geode.physicalJudge(level, level.startState).canonicalText == start[1], "\(level.id) start")
            #expect(Self.mismatches(level, level.startState) == 0, "\(level.id) start")
        }
    }

    @Test func theFixtureStartPlacesAndLaysOpenTheModelCells() throws {
        let small: Level = try F.fxSmall()
        let start: State = small.startState
        #expect(start == F.state("51/1/1") && start.line == "51/1/1")
        #expect(start.turns == [5, 1] && start.cutNormal == 1 && start.cutOffset == 1)
        #expect(Self.cellsText(Geode.placed(small, start, ring: 0)) == "0.-1;-1.0", "ring 1 at turn 5")
        #expect(Self.cellsText(Geode.placed(small, start, ring: 1)) == "-1.-1;2.0;0.2", "ring 2 at turn 1")
        #expect(Self.cellsText(Geode.key(small, start)) == "-1.-1;0.-1;-1.0", "the start's key")
        #expect(Geode.placed(small, start, ring: 2).isEmpty && Geode.placed(small, start, ring: -1).isEmpty)
        #expect(Self.cellsText(small.crystals(ring: 0)) == "0.-1;1.-1", "ring 1 at turn 0")
        #expect(Self.cellsText(small.crystals(ring: 1)) == "2.-2;2.0;-2.1", "ring 2 at turn 0")
        #expect(Self.cellsText(small.target) == "2.-1;-2.0;-1.0;-1.1", "the target")
        let readout: GeodeLocksmithReadout = Geode.readout(small, start)
        #expect(readout.placed.count == 2 && readout.key == Self.cells("-1.-1;0.-1;-1.0"))
        #expect(readout.judgement == .missing(Cell(q: 2, r: -1)), "the start: missing:2.-1")
        let solved: GeodeLocksmithReadout = Geode.readout(small, F.state("43/2/1"))
        #expect(solved.key == small.target && solved.judgement == .solved, "the solution lays open the target")
        // Every key cell is a placed crystal on the cut's side, and every such crystal is in the key.
        for state in F.allStates(small) {
            var expected: [Cell] = []
            for ring in 0..<small.rings {
                for cell in Geode.placed(small, state, ring: ring) where Geode.onCutSide(state, cell) {
                    expected.append(cell)
                }
            }
            #expect(Set(Geode.key(small, state)) == Set(expected), "\(state.line): key = placed on the cut's side")
        }
    }

    // MARK: Judgements

    @Test func namedJudgementsMatchTheIndependentEvaluation() throws {
        let small: Level = try F.fxSmall()
        let tight: Level = try F.tight()
        let deep: Level = try F.deep()
        let shape: Level = try F.cxShape()
        let plain: Level = try F.plain()
        let named: [(level: Level, line: String, text: String, key: String)] = [
            (small, "43/2/1", "solved", "2.-1;-2.0;-1.0;-1.1"),
            (tight, "12/0/1", "solved", "0.-2;-1.-1;0.-1;-2.1;-1.1"),
            (tight, "12/0/0", "solved", "0.-2;-1.-1;0.-1;-2.1;-1.1"),
            (deep, "335/3/1", "solved", "2.-1;3.-1;3.0;-1.1;0.1;0.3"),
            (small, "51/1/1", "missing:2.-1", "-1.-1;0.-1;-1.0"),
            (small, "41/1/1", "missing:2.-1", "-1.-1;-1.0;-1.1"),
            (small, "00/0/-2", "missing:2.-1", "-2.1"),
            (small, "43/2/0", "missing:-1.1", "2.-1;-2.0;-1.0"),
            (small, "43/1/1", "excess:-2.2", "2.-1;-2.0;-1.0;-1.1;-2.2"),
            (small, "43/2/2", "excess:-2.2", "2.-1;-2.0;-1.0;-1.1;-2.2"),
            (small, "43/0/2", "excess:-2.2", "2.-1;-2.0;-1.0;-1.1;-2.2"),
            (shape, "00/0/0", "missing:2.-2", ""),
            (plain, "04/3/-1", "missing:0.-2", "1.-2;1.-1;1.0;1.1"),
        ]
        #expect(named.count >= 8, "at least 8 fixed states")
        for entry in named {
            let state: State = F.state(entry.line)
            let label: String = entry.level.id + " " + entry.line
            #expect(Geode.physicalJudge(entry.level, state).canonicalText == entry.text, "\(label)")
            #expect(Plain.judgeText(entry.level, state) == entry.text, "\(label): the independent evaluation")
            #expect(Self.cellsText(Geode.key(entry.level, state)) == entry.key, "\(label): key")
            #expect(Self.mismatches(entry.level, state) == 0, "\(label)")
        }
        #expect(Geode.key(shape, shape.startState).isEmpty, "cx-shape's start: an empty key")
        #expect(plain.startState == F.state("04/3/-1"), "plain's start")
        // A certified level answers impossible first; physicalJudge still evaluates the geometry.
        let certified: [(level: Level, physical: Judgement)] = [
            (try F.cxMass(), .missing(Cell(q: 1, r: 0))), (shape, .missing(Cell(q: 2, r: -2))),
            (try F.cxCleave(), .missing(Cell(q: 2, r: -2))),
        ]
        for entry in certified {
            let start: State = entry.level.startState
            #expect(entry.level.certifiedImpossible, "\(entry.level.id) is certified")
            #expect(Geode.judge(entry.level, start) == .impossible, "\(entry.level.id): certified")
            #expect(Geode.physicalJudge(entry.level, start) == entry.physical, "\(entry.level.id): physical")
            #expect(Geode.readout(entry.level, start).judgement == entry.physical, "\(entry.level.id): readout")
        }
        #expect(Geode.judge(small, F.state("43/2/1")) == .solved, "an uncertified level judges")
        #expect(Geode.judge(small, small.startState) == .missing(Cell(q: 2, r: -1)))
        let texts: [String] = [Judgement.solved.canonicalText, Judgement.missing(Cell(q: 2, r: -1)).canonicalText,
                               Judgement.excess(Cell(q: -2, r: 2)).canonicalText, Judgement.impossible.canonicalText]
        #expect(texts == ["solved", "missing:2.-1", "excess:-2.2", "impossible"])
    }

    // MARK: Constraint form

    @Test func domainSizesAndStateFromValues() throws {
        let small: Level = try F.fxSmall()
        let solo: Level = try F.solo()
        let locked: Level = try F.locked()
        #expect(Geode.constraintCount(small) == 2)
        #expect(Geode.domainSizes(small) == [6, 5, 6, 6], "the fixture")
        #expect(Geode.domainSizes(solo) == [6, 5, 6], "solo: ring 1 locked")
        #expect(Geode.domainSizes(locked) == [6, 5, 6], "locked: ring 2 locked")
        #expect(Geode.domainSizes(try F.deep()) == [6, 7, 6, 6, 6], "deep")
        for level in try F.all() {
            #expect(Geode.domainSizes(level) == Self.plainSizes(level), "\(level.id): [6, 2R + 1] + 6 per free ring")
            #expect(Geode.constraintCount(level) == 2, "\(level.id): two constraints")
        }
        #expect(Geode.state(small, values: [2, 3, 4, 3]) == F.state("43/2/1"), "the solution")
        #expect(Geode.state(small, values: [1, 3, 5, 1]) == small.startState, "the start")
        #expect(Geode.state(locked, values: [4, 2, 1]) == F.state("10/4/0"), "locked's solution, ring 2 as stored")
        #expect(Geode.state(solo, values: [3, 2, 0]) == F.state("20/3/0"), "solo's solution, ring 1 as stored")
        #expect(Geode.state(locked, values: [0, 0, 5])?.turns == [5, 0], "locked ring keeps its stored turn")
        let levels: [Level] = [small, locked]
        for level in levels {
            var different: Int = 0
            for values in Self.vectors(Self.plainSizes(level))
            where Geode.state(level, values: values) != Self.full(level, values) {
                different += 1
            }
            #expect(different == 0, "\(level.id): state(values:) on every full assignment")
        }
        let refused: [[Int]] = [[6, 3, 4, 3], [-1, 3, 4, 3], [2, 5, 4, 3], [2, -1, 4, 3], [2, 3, 6, 3],
                                [2, 3, 4, -1], [2, 3, 4], [2, 3, 4, 3, 0], []]
        for values in refused { #expect(Geode.state(small, values: values) == nil, "\(values) is refused") }
        let lockedRefused: [[Int]] = [[4, 2], [4, 2, 1, 0], [4, 2, 6], [4, 5, 1]]
        for values in lockedRefused { #expect(Geode.state(locked, values: values) == nil, "locked \(values)") }
    }

    /// Every full assignment of `id`: nil exactly when solved, constraint 0 exactly when a target cell is missing,
    /// constraint 1 exactly when a key cell is excess.
    @Test(arguments: ["r03-g25-fx-small", "r03-g25-cx-mass", "r03-g25-cx-shape", "r03-g25-cx-cleave",
                      "r03-g25-solo", "r03-g25-locked", "r03-g25-plain", "r03-g25-deep", "r03-g25-wide",
                      "r03-g25-tight"])
    func constraintFormIsExactOnEveryFullAssignment(id: String) throws {
        let level: Level = try Self.level(id)
        var solving: [String] = []
        var inexact: Int = 0
        var assignments: Int = 0
        for values in Self.vectors(Self.plainSizes(level)) {
            assignments += 1
            let state: State = Self.full(level, values)
            let flags: (missing: Bool, excess: Bool) = Self.plainFlags(level, state)
            let first: Int? = Geode.firstViolation(level, prefix: values)
            let expected: Int? = flags.missing ? 0 : (flags.excess ? 1 : nil)
            if first != expected { inexact += 1 }
            if Geode.violates(level, prefix: values, constraint: 0) != flags.missing { inexact += 1 }
            if Geode.violates(level, prefix: values, constraint: 1) != flags.excess { inexact += 1 }
            if first == nil { solving.append(Self.lineText(state)) }
        }
        #expect(assignments == (Self.everyStateKinds[id] ?? [0])[0], "\(id) full assignments")
        #expect(inexact == 0, "\(id): exact on every full assignment")
        #expect(solving.sorted() == (Self.solutions[id] ?? []), "\(id): nil exactly on the solutions")
    }

    /// Every prefix of `id`: `firstViolation` agrees with `violates`, and is sound against brute force (no refuted
    /// prefix has a solving completion).
    @Test(arguments: ["r03-g25-fx-small", "r03-g25-cx-mass", "r03-g25-cx-shape", "r03-g25-cx-cleave",
                      "r03-g25-solo", "r03-g25-locked", "r03-g25-tight"])
    func constraintFormIsSoundOnEveryPrefix(id: String) throws {
        let level: Level = try Self.level(id)
        let expected: [Int] = Self.prefixCounts[id] ?? [0, 0]
        let sizes: [Int] = Self.plainSizes(level)
        #expect(Geode.domainSizes(level) == sizes, "\(id) domains")
        // The solving full assignments, by the independent evaluation of every completion.
        var solving: Set<[Int]> = []
        for values in Self.vectors(sizes) where Plain.judgeText(level, Self.full(level, values)) == "solved" {
            solving.insert(values)
        }
        #expect(solving.count == (Self.solutions[id] ?? []).count, "\(id) solutions")
        var prefixes: Int = 0
        var refuted: Int = 0
        var shortRefuted: Int = 0
        var different: Int = 0
        var unsound: Int = 0
        for cut in 0...sizes.count {
            let rest: [[Int]] = Self.vectors(Array(sizes[cut...]))
            for prefix in Self.vectors(Array(sizes[0..<cut])) {
                prefixes += 1
                let first: Int? = Geode.firstViolation(level, prefix: prefix)
                let missing: Bool = Geode.violates(level, prefix: prefix, constraint: 0)
                let excess: Bool = Geode.violates(level, prefix: prefix, constraint: 1)
                let smallest: Int? = missing ? 0 : (excess ? 1 : nil)
                if first != smallest { different += 1 }
                guard first != nil else { continue }
                refuted += 1
                if cut < 2 { shortRefuted += 1 }
                // Brute force: every completion of the refuted prefix, none of which may solve.
                for tail in rest where solving.contains(prefix + tail) { unsound += 1 }
            }
        }
        #expect(prefixes == expected[0], "\(id) prefixes")
        #expect(refuted == expected[1], "\(id) refuted prefixes")
        #expect(shortRefuted == 0, "\(id): prefixes of length 0 and 1 violate nothing")
        #expect(different == 0, "\(id): firstViolation is the smallest violated constraint")
        #expect(unsound == 0, "\(id): no refuted prefix has a solving completion")
    }

    @Test func constraintFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Geode.firstViolation(small, prefix: [2, 3, 4, 3]) == nil, "the solution 43/2/1")
        #expect(Geode.firstViolation(small, prefix: [1, 3, 5, 1]) == 0, "the start: missing:2.-1")
        #expect(Geode.firstViolation(small, prefix: [1, 3, 4, 3]) == 1, "43/1/1: excess:-2.2")
        #expect(Geode.violates(small, prefix: [1, 3, 4, 3], constraint: 1))
        #expect(!Geode.violates(small, prefix: [1, 3, 4, 3], constraint: 0))
        #expect(Geode.firstViolation(small, prefix: [2, 3, 4, 3, 0]) == nil, "too long: nothing violated")
        #expect(Geode.firstViolation(small, prefix: [6, 3]) == nil, "a normal 6 violates nothing")
        #expect(Geode.firstViolation(small, prefix: [1, 5]) == nil, "an offset index 5 violates nothing")
        #expect(Geode.firstViolation(small, prefix: [1, 3, -1]) == nil, "a turn −1 violates nothing")
        #expect(!Geode.violates(small, prefix: [1, 3, 5, 1], constraint: 2), "no constraint 2")
        #expect(!Geode.violates(small, prefix: [1, 3, 5, 1], constraint: -1), "no constraint −1")
        // No prefix of a solution is refuted, and prefixes of length 0 and 1 violate nothing, on every level.
        for level in try F.all() {
            for line in Self.solutions[level.id] ?? [] {
                let state: State = F.state(line)
                var values: [Int] = [state.cutNormal, state.cutOffset + level.rings]
                for ring in Self.plainFree(level) { values.append(state.turns[ring]) }
                #expect(Self.full(level, values) == state, "\(level.id) \(line) as values")
                for cut in 0...values.count {
                    let prefix: [Int] = Array(values[0..<cut])
                    #expect(Geode.firstViolation(level, prefix: prefix) == nil, "\(level.id) \(line) \(prefix)")
                }
            }
            #expect(Geode.firstViolation(level, prefix: []) == nil, "\(level.id): the empty prefix")
            for normal in 0..<6 {
                #expect(Geode.firstViolation(level, prefix: [normal]) == nil, "\(level.id): [\(normal)]")
            }
        }
    }

    // MARK: Moves

    @Test func movesAtTheStartsAndApplied() throws {
        let cases: [(level: Level, lines: [String])] = [
            (try F.fxSmall(), ["01/1/1", "41/1/1", "52/1/1", "50/1/1", "51/2/1", "51/0/1", "51/1/2", "51/1/0"]),
            (try F.locked(), ["10/2/0", "50/2/0", "00/3/0", "00/1/0", "00/2/1", "00/2/-1"]),
            (try F.solo(), ["21/5/-1", "25/5/-1", "20/0/-1", "20/4/-1", "20/5/0", "20/5/-2"]),
            (try F.wide(), ["441/5/3", "241/5/3", "351/5/3", "331/5/3", "342/5/3", "340/5/3", "341/0/3",
                            "341/4/3", "341/5/2"]),
        ]
        for entry in cases {
            let start: State = entry.level.startState
            let moves: [Edit] = Geode.moves(entry.level, start)
            #expect(moves == Self.plainMoves(entry.level, start), "\(entry.level.id): the moves in order")
            var reached: [String] = []
            for move in moves { reached.append(Geode.applied(entry.level, start, move)?.line ?? "nil") }
            #expect(reached == entry.lines, "\(entry.level.id): the start's successors in order")
        }
        let small: Level = try F.fxSmall()
        let locked: Level = try F.locked()
        let solo: Level = try F.solo()
        let wide: Level = try F.wide()
        let rim: State = F.state("00/0/-2")
        let refused: [(level: Level, state: State, edit: Edit, label: String)] = [
            (small, small.startState, .turnRing(ring: 2, step: 1), "ring R"),
            (small, small.startState, .turnRing(ring: -1, step: 1), "ring −1"),
            (small, small.startState, .turnRing(ring: 0, step: 0), "ring step 0"),
            (small, small.startState, .turnRing(ring: 0, step: 2), "ring step 2"),
            (small, small.startState, .turnRing(ring: 1, step: -2), "ring step −2"),
            (small, small.startState, .turnCut(step: 0), "normal step 0"),
            (small, small.startState, .turnCut(step: 2), "normal step 2"),
            (small, small.startState, .shiftCut(step: 0), "offset step 0"),
            (small, small.startState, .shiftCut(step: 2), "offset step 2"),
            (locked, locked.startState, .turnRing(ring: 1, step: 1), "locked's ring 2"),
            (locked, locked.startState, .turnRing(ring: 1, step: -1), "locked's ring 2 back"),
            (solo, solo.startState, .turnRing(ring: 0, step: 1), "solo's ring 1"),
            (wide, wide.startState, .shiftCut(step: 1), "wide's offset past 3"),
            (small, rim, .shiftCut(step: -1), "the fixture's offset past −2"),
        ]
        for entry in refused {
            #expect(Geode.applied(entry.level, entry.state, entry.edit) == nil, "\(entry.label)")
        }
        #expect(Geode.applied(small, rim, .shiftCut(step: 1))?.line == "00/0/-1", "back from the rim")
    }

    @Test func movesAndAppliedEqualThePlainEditsOnEveryState() throws {
        let levels: [Level] = [try F.fxSmall(), try F.locked(), try F.solo()]
        for level in levels {
            var different: Int = 0
            var counts: Set<Int> = []
            for state in F.allStates(level) {
                let plain: [Edit] = Self.plainMoves(level, state)
                let moves: [Edit] = Geode.moves(level, state)
                counts.insert(moves.count)
                if moves != plain {
                    different += 1
                    continue
                }
                for move in moves where Geode.applied(level, state, move) != Self.plainApplied(state, move) {
                    different += 1
                }
            }
            let free: Int = Self.plainFree(level).count
            #expect(different == 0, "\(level.id): moves and applied equal the plain edits")
            #expect(counts == [2 * free + 3, 2 * free + 4], "\(level.id): 2 · free + 2 + (1 or 2) moves")
        }
    }

    // MARK: Malformed states (contract §Malformed states)

    @Test func malformedStatesNeverTrap() throws {
        let small: Level = try F.fxSmall()
        // Each malformed state, the turns it acts with, its key and its physical judgement, from the model.
        let cases: [(state: State, acts: [Int], key: String, text: String, label: String)] = [
            (State(turns: [], cutNormal: 1, cutOffset: 1), [0, 0], "2.-2;0.-1;1.-1;-2.1", "missing:2.-1", "0 turns"),
            (State(turns: [5], cutNormal: 1, cutOffset: 1), [5, 0], "2.-2;0.-1;-1.0;-2.1", "missing:2.-1", "1 turn"),
            (State(turns: [5, 1, 0, 0], cutNormal: 1, cutOffset: 1), [5, 1], "-1.-1;0.-1;-1.0", "missing:2.-1",
             "4 turns"),
            (State(turns: [-1, 1], cutNormal: 1, cutOffset: 1), [5, 1], "-1.-1;0.-1;-1.0", "missing:2.-1",
             "turn −1"),
            (State(turns: [7, 1], cutNormal: 1, cutOffset: 1), [1, 1], "-1.-1;1.-1;1.0", "missing:2.-1", "turn 7"),
            (State(turns: [Int.max, Int.min], cutNormal: 1, cutOffset: 1), [1, 4], "0.-2;1.-1;-2.0;1.0",
             "missing:2.-1", "extreme turns"),
            (State(turns: [5, 1], cutNormal: -1, cutOffset: 1), [5, 1], "", "missing:2.-1", "normal −1"),
            (State(turns: [5, 1], cutNormal: 6, cutOffset: 1), [5, 1], "", "missing:2.-1", "normal 6"),
            (State(turns: [5, 1], cutNormal: 1, cutOffset: 9), [5, 1], "-1.-1;0.-1;-1.0;2.0;0.2", "missing:2.-1",
             "offset 9"),
            (State(turns: [4, 3], cutNormal: 2, cutOffset: 9), [4, 3], "2.-1;-2.0;-1.0;-1.1;-2.2", "excess:-2.2",
             "offset 9, turned"),
            (State(turns: [4, 3], cutNormal: 1, cutOffset: -9), [4, 3], "", "missing:2.-1", "offset −9"),
        ]
        let cells: [Cell] = [Cell(q: 0, r: 0)] + Self.disc(3)
        for entry in cases {
            let odd: State = entry.state
            let normalValid: Bool = odd.cutNormal >= 0 && odd.cutNormal <= 5
            // The well-formed state it acts as (a bad normal replaced by 0 for the placement only).
            let acting: State = State(turns: entry.acts, cutNormal: normalValid ? odd.cutNormal : 0,
                                      cutOffset: odd.cutOffset)
            for ring in 0..<small.rings {
                let placed: [Cell] = Geode.placed(small, odd, ring: ring)
                #expect(placed == Plain.placed(small, acting, ring: ring), "\(entry.label): ring \(ring)")
            }
            #expect(Self.cellsText(Geode.key(small, odd)) == entry.key, "\(entry.label): key")
            if normalValid {
                #expect(Geode.key(small, odd) == Plain.key(small, acting), "\(entry.label): the independent key")
            }
            let readout: GeodeLocksmithReadout = Geode.readout(small, odd)
            #expect(Self.cellsText(readout.key) == entry.key, "\(entry.label): readout key")
            #expect(readout.judgement.canonicalText == entry.text, "\(entry.label): readout")
            #expect(Geode.judge(small, odd).canonicalText == entry.text, "\(entry.label): judge")
            #expect(Geode.physicalJudge(small, odd).canonicalText == entry.text, "\(entry.label): physicalJudge")
            #expect(Geode.readoutHash(small, odd).count == 64, "\(entry.label): a hash")
            var on: Int = 0
            for cell in cells {
                if Geode.onCutSide(odd, cell) { on += 1 }
                _ = Geode.describe(small, odd, cell: cell)
            }
            if !normalValid { #expect(on == 0, "\(entry.label): no cell on the cut's side") }
            for ring in 0..<small.rings { _ = Geode.describe(small, odd, ring: ring) }
            _ = Geode.describeCut(small, odd)
            #expect(Geode.describe(small, odd, ring: 2).isEmpty, "\(entry.label): no ring 2")
            #expect(Geode.describe(small, odd, ring: -1).isEmpty, "\(entry.label): no ring −1")
            #expect(Geode.describe(small, odd, cell: Cell(q: 0, r: 0)).isEmpty, "\(entry.label): the core")
        }
        let certified: Level = try F.cxMass()
        let empty: State = State(turns: [], cutNormal: 1, cutOffset: 1)
        #expect(Geode.judge(certified, empty) == .impossible, "certified")
        let inert: String = Plain.judgeText(certified, State(turns: [0, 0], cutNormal: 1, cutOffset: 1))
        #expect(Geode.physicalJudge(certified, empty).canonicalText == inert, "missing turns count as 0")
    }

    // MARK: Hashes

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let solution: State = F.state("43/2/1")
        let excess: State = F.state("43/1/1")
        #expect(Self.readoutText(small, small.startState) == Self.startText, "the independent start text")
        #expect(Self.readoutText(small, excess) == Self.excessText, "the independent excess text")
        let start: String = Geode.readoutHash(small, small.startState)
        let solved: String = Geode.readoutHash(small, solution)
        let over: String = Geode.readoutHash(small, excess)
        #expect(start == StableHash.sha256Hex(Array(Self.startText.utf8)), "the hash of the model's start text")
        #expect(over == StableHash.sha256Hex(Array(Self.excessText.utf8)), "the hash of the model's excess text")
        let solutionText: String = Self.readoutText(small, solution)
        #expect(solutionText.hasSuffix("\nkey 2.-1;-2.0;-1.0;-1.1\ntarget 2.-1;-2.0;-1.0;-1.1\njudgement solved\n"))
        #expect(solved == StableHash.sha256Hex(Array(solutionText.utf8)), "the hash of the solution text")
        #expect(Set([start, solved, over]).count == 3 && start.count == 64 && solved.count == 64)
        let levels: [Level] = [small, try F.cxMass(), try F.locked()]
        for level in levels {
            var different: Int = 0
            for state in F.allStates(level) {
                let plain: String = Self.readoutText(level, state)
                if Geode.readoutHash(level, state) != StableHash.sha256Hex(Array(plain.utf8)) { different += 1 }
            }
            #expect(different == 0, "\(level.id): every readout hash equals the independent text's")
        }
        let mass: Level = try F.cxMass()
        let massText: String = Self.readoutText(mass, mass.startState)
        #expect(massText.hasSuffix("\njudgement missing:1.0\n"), "the readout hash uses the physical judgement")
        checkPin("readout.51/1/1", start, Self.pinnedStartReadout)
        checkPin("readout.43/2/1", solved, Self.pinnedSolutionReadout)
        checkPin("readout.43/1/1", over, Self.pinnedExcessReadout)
    }

    @Test(arguments: ["r03-g25-fx-small", "r03-g25-cx-mass", "r03-g25-cx-shape", "r03-g25-cx-cleave",
                      "r03-g25-solo", "r03-g25-locked", "r03-g25-plain", "r03-g25-deep", "r03-g25-wide",
                      "r03-g25-tight"])
    func judgementDigestIsPinnedAndCoversEveryReachableState(id: String) throws {
        let level: Level = try Self.level(id)
        let walk: (text: String, states: Int, within: [Int]) = Self.plainDigestText(level)
        #expect(walk.states == (Self.everyStateKinds[id] ?? [0])[0], "\(id): every state is reachable")
        #expect(walk.states <= Level.digestLimit, "\(id): within the digest limit")
        let digest: String? = Geode.judgementDigest(level)
        #expect(digest == StableHash.sha256Hex(Array(walk.text.utf8)), "\(id): the digest hashes the plain text")
        #expect(digest?.count == 64, "\(id) digest")
        let suffix: String = String(id.dropFirst("r03-g25-".count))
        checkPin("digest." + suffix, digest ?? "nil", Self.pinnedDigests[id] ?? "RECORD")
        switch id {
        case "r03-g25-fx-small":
            let head: String = "51/1/1 missing:2.-1\n01/1/1 missing:2.-1\n41/1/1 missing:2.-1\n"
            #expect(walk.text.hasPrefix(head), "the start, then ring 1 turned +1 and −1")
            #expect(walk.text.contains("\n43/2/1 solved\n"), "the solution is reached")
            let within: [Int] = [1, 9, 40, 118, 260, 457, 671, 855, 980, 1_046, 1_072, 1_079, 1_080]
            #expect(walk.within == within, "reachable within 0 … 12 edits")
        case "r03-g25-cx-mass", "r03-g25-cx-shape", "r03-g25-cx-cleave":
            #expect(!walk.text.contains("impossible"), "the digest uses the physical judgement")
            #expect(walk.text.hasPrefix(level.startState.line + " missing:"), "the start first")
        default:
            break
        }
    }

    // MARK: Descriptions

    @Test func descriptionsNameCellsRingsTurnsAndTheCut() throws {
        for level in try F.all() {
            var texts: [String] = []
            var states: [State] = [level.startState]
            for line in Self.solutions[level.id] ?? [] { states.append(F.state(line)) }
            let target: Set<Cell> = Set(level.target)
            for state in states {
                let key: Set<Cell> = Set(Plain.key(level, state))
                // Which stored crystal sits on each cell now, written here.
                var stored: [Cell: Cell] = [:]
                for ring in 0..<level.rings {
                    for crystal in level.crystals(ring: ring) {
                        stored[Self.turned(crystal, state.turns[ring])] = crystal
                    }
                }
                for cell in Self.disc(level.rings) {
                    let text: String = Geode.describe(level, state, cell: cell)
                    let found: [Int] = Self.numbers(text)
                    let lower: String = text.lowercased()
                    let label: String = level.id + " " + Self.lineText(state) + " " + Self.cellsText([cell])
                    #expect(!text.isEmpty, "\(label): described")
                    #expect(found.contains(abs(cell.q)) && found.contains(abs(cell.r)), "\(label): its cell")
                    let ring: Int = Self.distance(cell.q, cell.r)
                    #expect(found.contains(ring), "\(label): its ring \(ring)")
                    if let crystal = stored[cell] {
                        #expect(lower.contains("crystal"), "\(label): a crystal sits here")
                        let named: Bool = found.contains(abs(crystal.q)) && found.contains(abs(crystal.r))
                        #expect(named, "\(label): the stored crystal \(Self.cellsText([crystal]))")
                    }
                    if key.contains(cell) { #expect(lower.contains("key"), "\(label): in the key") }
                    if target.contains(cell) { #expect(lower.contains("target"), "\(label): a target cell") }
                    texts.append(text)
                }
                for ring in 0..<level.rings {
                    let text: String = Geode.describe(level, state, ring: ring)
                    let found: [Int] = Self.numbers(text)
                    let label: String = level.id + " " + Self.lineText(state) + " ring " + String(ring)
                    #expect(text.contains(Geode.ringID(ring, rings: level.rings) ?? "?"), "\(label): its id")
                    #expect(found.contains(state.turns[ring]), "\(label): its turn \(state.turns[ring])")
                    let crystals: Int = level.crystals(ring: ring).count
                    #expect(found.contains(crystals), "\(label): \(crystals) crystals")
                    if level.locked.contains(ring) { #expect(text.lowercased().contains("lock"), "\(label)") }
                    texts.append(text)
                }
                let cut: String = Geode.describeCut(level, state)
                let found: [Int] = Self.numbers(cut)
                let label: String = level.id + " " + Self.lineText(state) + " cut"
                let direction: Bool = found.contains(state.cutNormal) || found.contains(state.cutNormal + 1)
                #expect(direction, "\(label): the normal as a direction number")
                #expect(found.contains(abs(state.cutOffset)), "\(label): the offset \(state.cutOffset)")
                texts.append(cut)
                // "" for the core, a cell farther than R and a ring outside 0 … R − 1.
                let far: Int = level.rings + 1
                let outside: [Cell] = [Cell(q: 0, r: 0), Cell(q: far, r: 0), Cell(q: 0, r: -far),
                                       Cell(q: -far, r: far)]
                for cell in outside {
                    #expect(Geode.describe(level, state, cell: cell) == "", "\(level.id): \(cell.q).\(cell.r)")
                }
                #expect(Geode.describe(level, state, ring: level.rings) == "", "\(level.id): ring R")
                #expect(Geode.describe(level, state, ring: -1) == "", "\(level.id): ring −1")
            }
            for text in texts {
                // Whole words only: a colour word inside a longer word does not count.
                let found: [String] = Self.words(text.lowercased())
                for colour in Self.colours where found.contains(colour) {
                    Issue.record("\(level.id): the colour word \(colour) in \(text)")
                }
            }
        }
    }
}
