// PhotonOrchardTestFixtures — feature R03-G17-01 T-R03G1701-007 (agent B). The fixed levels shared by every test file
// of `PhotonOrchardCoreTests` (level, field, play, puzzle and counterexample tests), the pin check, a small
// deterministic LCG (seed 1) and an independent plain evaluation of the rules (its own offset triples, its own box
// test, its own modulo 12 and modulo 6, its own object search, its own loop set, its own judgement text, its own
// decided-beam rule and its own enumeration and breadth-first walk of every setting), written without `LatticeAxis`,
// `GridPoint.stepped`, `GridPoint.isInside`, `HueStep`, `RingTurns` or the kernel's helpers so the tests compare two
// separate evaluations.
//
// Public names (binding for agents C and D, contract and brief of R03-G17-01):
// - Levels (each `static func <name>() throws(PhotonOrchardError) -> PhotonOrchardLevel`): `OrchardFixtures.fxSmall()`,
//   `cxTwin()`, `cxStop()`, `cxLoop()`, `line()`, `tall()`, `slab()`, `duo()`, `cube()`, `lineLong()`; `fixtures()`
//   (all ten, in that order) and `ids`.
// - Settings: `fxSolution` (directions 1, 2, 5, 3), `fxWitness` (5 `DialTurn`s).
// - Helpers: `checkPin(_ label: String, _ actual: String, _ pinned: String)`, `turns(_:_:)`, `LCG` (`init(seed:)`,
//   `next(below:)`), `PlainBeam`, `plainTrace(_:_:emitter:)`, `plainJudge(_:_:)`, `plainVerdict(_:_:)`,
//   `plainTurnable(_:)`, `plainLine(_:)`, `plainTurns(_:_:)`, `plainTurned(_:control:direction:)`, `allSettings(_:)`,
//   `plainReachable(_:limit:)`, `plainFlags(_:prefix:)`, `plainFirstViolation(_:prefix:)`.
//
// The ten fixed levels (directions 0 +x, 1 +y, 2 +z, 3 −x, 4 −y, 5 −z; every one valid under data-model.md, its start
// not solved — checked with the independent Python model, 2026-12-23):
// - r03-g17-fx-small, the certified fixture of the spec (4 × 3 × 2, prisms 0, 1, 2 turnable, prism 3 pinned; 216
//   settings, one solves: 1, 2, 5, 3);
// - r03-g17-cx-twin, counterexample 1 (`certifiedImpossible`; 6 settings, none solves);
// - r03-g17-cx-stop, counterexample 2 (only direction 4 solves);
// - r03-g17-cx-loop, counterexample 3 (prism 1 pinned; only direction 0 solves);
// - r03-g17-line (3 × 1 × 1, the smallest valid lattice; only direction 0 solves);
// - r03-g17-tall (1 × 1 × 5; `certifiedImpossible`, 36 settings, none solves);
// - r03-g17-slab (5 × 3 × 1, prisms 1 and 2 pinned; `certifiedImpossible`, 36 settings, none solves);
// - r03-g17-duo (3 × 3 × 2, three turnable prisms; `certifiedImpossible`, 216 settings, none solves);
// - r03-g17-cube (4 × 4 × 4: 4 emitters, 8 prisms with 4 turnable, 6 fruits, 16 leaves, 64 cells;
//   `certifiedImpossible`, 1,296 settings, none solves);
// - r03-g17-line-long (r03-g17-line with budget 60, the budget's maximum).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

/// The fixed levels and the independent evaluation shared by every test file of `PhotonOrchardCoreTests`.
enum OrchardFixtures {
    typealias Level = PhotonOrchardLevel
    typealias E = PhotonOrchardError

    /// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and records an Issue, so no
    /// placeholder can pass.
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("PhotonOrchardCoreTests pin \(label): \(actual)")
            Issue.record("pin \(label) not pinned yet: \(actual)")
        } else {
            #expect(actual == pinned, "pinned \(label)")
        }
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g17-fx-small (the certified fixture, spec §Certified fixture): a 4 × 3 × 2 lattice, budget 10; emitter 0
    /// at (0, 0, 0) +x hue 0, emitter 1 at (1, 2, 1) −y hue 5; prisms (2, 0, 0) shift 3 −x, (2, 1, 0) shift 5 +x,
    /// (1, 1, 1) shift 2 +x, (1, 1, 0) shift 1 −x pinned; fruits (2, 1, 1) hue 8, (0, 1, 0) hue 8; leaves (3, 0, 0),
    /// (1, 0, 1). The start reads unripe:1:0:0; only ``fxSolution`` solves.
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g17-fx-small", size: [4, 3, 2], emitterCells: [[0, 0, 0], [1, 2, 1]],
                  emitterDirections: [0, 4], emitterHues: [0, 5],
                  prismCells: [[2, 0, 0], [2, 1, 0], [1, 1, 1], [1, 1, 0]], prismShifts: [3, 5, 2, 1],
                  prismDirections: [3, 0, 0, 3], pinned: [3], fruitCells: [[2, 1, 1], [0, 1, 0]], fruitHues: [8, 8],
                  leafCells: [[3, 0, 0], [1, 0, 1]], budget: 10)
    }

    /// The unique solution of r03-g17-fx-small: prisms 0, 1, 2 = +y, +z, −z (prism 3 stays −x).
    static let fxSolution: PhotonSetting = PhotonSetting(directions: [1, 2, 5, 3])

    /// The 5-step witness of r03-g17-fx-small: prism 0 −1 twice, prism 1 +1 twice, prism 2 −1 once.
    static let fxWitness: [DialTurn] = turns([0, 0, 1, 1, 2], [-1, -1, 1, 1, -1])

    /// r03-g17-cx-twin (counterexample 1): 3 × 2 × 1; emitter 0 at (0, 0, 0) +x hue 0, emitter 1 at (2, 1, 0) −y
    /// hue 3; prism 0 at (1, 0, 0) shift 0 start +x; fruit 0 at (2, 0, 0) hue 3; budget 6; `certifiedImpossible`.
    /// All 6 settings fail; the start reads unripe::0: physically.
    static func cxTwin() throws(E) -> Level {
        try Level(id: "r03-g17-cx-twin", size: [3, 2, 1], emitterCells: [[0, 0, 0], [2, 1, 0]],
                  emitterDirections: [0, 4], emitterHues: [0, 3], prismCells: [[1, 0, 0]], prismShifts: [0],
                  prismDirections: [0], fruitCells: [[2, 0, 0]], fruitHues: [3], budget: 6,
                  certifiedImpossible: true)
    }

    /// r03-g17-cx-stop (counterexample 2): 3 × 2 × 1; emitter 0 at (0, 0, 0) +x hue 0, emitter 1 at (0, 1, 0) +x
    /// hue 4; prism 0 at (2, 1, 0) shift 3 start +y; fruits (1, 0, 0) hue 0, (2, 0, 0) hue 7; budget 6. The start
    /// reads unripe:1::1; only direction 4 (−y) solves.
    static func cxStop() throws(E) -> Level {
        try Level(id: "r03-g17-cx-stop", size: [3, 2, 1], emitterCells: [[0, 0, 0], [0, 1, 0]],
                  emitterDirections: [0, 0], emitterHues: [0, 4], prismCells: [[2, 1, 0]], prismShifts: [3],
                  prismDirections: [1], fruitCells: [[1, 0, 0], [2, 0, 0]], fruitHues: [0, 7], budget: 6)
    }

    /// r03-g17-cx-loop (counterexample 3): 4 × 2 × 1; emitter 0 at (0, 0, 0) +x hue 0, emitter 1 at (3, 0, 0) −x
    /// hue 1; prism 0 at (1, 0, 0) shift 1 start −y, prism 1 at (1, 1, 0) shift 2 pinned −y; fruit (2, 0, 0) hue 1;
    /// budget 6. The start reads unripe:::0; only direction 0 (+x) solves; at +y beam 0 loops.
    static func cxLoop() throws(E) -> Level {
        try Level(id: "r03-g17-cx-loop", size: [4, 2, 1], emitterCells: [[0, 0, 0], [3, 0, 0]],
                  emitterDirections: [0, 3], emitterHues: [0, 1], prismCells: [[1, 0, 0], [1, 1, 0]],
                  prismShifts: [1, 2], prismDirections: [4, 4], pinned: [1], fruitCells: [[2, 0, 0]], fruitHues: [1],
                  budget: 6)
    }

    // MARK: Further levels

    /// r03-g17-line: 3 × 1 × 1 (the smallest valid lattice); emitter (0, 0, 0) +x hue 0; prism (1, 0, 0) shift 4
    /// start +y; fruit (2, 0, 0) hue 4; budget 5. The start reads unripe:0::0; only direction 0 solves.
    static func line() throws(E) -> Level {
        try Level(id: "r03-g17-line", size: [3, 1, 1], emitterCells: [[0, 0, 0]], emitterDirections: [0],
                  emitterHues: [0], prismCells: [[1, 0, 0]], prismShifts: [4], prismDirections: [1],
                  fruitCells: [[2, 0, 0]], fruitHues: [4], budget: 5)
    }

    /// r03-g17-tall: 1 × 1 × 5; emitter (0, 0, 0) +z hue 3; prisms (0, 0, 2) shift 5 −z, (0, 0, 4) shift 2 −z; fruits
    /// (0, 0, 1) hue 8, (0, 0, 3) hue 3; budget 8; `certifiedImpossible` (36 settings, none solves). The start reads
    /// unripe:1:0: physically.
    static func tall() throws(E) -> Level {
        try Level(id: "r03-g17-tall", size: [1, 1, 5], emitterCells: [[0, 0, 0]], emitterDirections: [2],
                  emitterHues: [3], prismCells: [[0, 0, 2], [0, 0, 4]], prismShifts: [5, 2], prismDirections: [5, 5],
                  fruitCells: [[0, 0, 1], [0, 0, 3]], fruitHues: [8, 3], budget: 8, certifiedImpossible: true)
    }

    /// r03-g17-slab: 5 × 3 × 1; emitters (3, 0, 0) −x hue 10, (1, 0, 0) −x hue 11; prisms (2, 0, 0) 8/+z,
    /// (4, 0, 0) 8/−x, (3, 1, 0) 8/+z, (2, 1, 0) 0/+x (shift/direction), prisms 1 and 2 pinned; fruits (2, 2, 0) hue 5,
    /// (1, 1, 0) hue 7; leaves (0, 2, 0), (1, 2, 0), (3, 2, 0); budget 12; `certifiedImpossible` (36 settings, none
    /// solves). The start reads unripe:0,1::0,1 physically.
    static func slab() throws(E) -> Level {
        try Level(id: "r03-g17-slab", size: [5, 3, 1], emitterCells: [[3, 0, 0], [1, 0, 0]],
                  emitterDirections: [3, 3], emitterHues: [10, 11],
                  prismCells: [[2, 0, 0], [4, 0, 0], [3, 1, 0], [2, 1, 0]], prismShifts: [8, 8, 8, 0],
                  prismDirections: [2, 3, 2, 0], pinned: [1, 2], fruitCells: [[2, 2, 0], [1, 1, 0]],
                  fruitHues: [5, 7], leafCells: [[0, 2, 0], [1, 2, 0], [3, 2, 0]], budget: 12,
                  certifiedImpossible: true)
    }

    /// r03-g17-duo: 3 × 3 × 2; emitters (1, 1, 0) −y hue 8, (0, 1, 1) −x hue 6; prisms (1, 0, 0) 10/+y,
    /// (0, 2, 1) 3/−z, (2, 1, 1) 2/−y, all turnable; fruits (2, 2, 0) hue 6, (0, 1, 0) hue 11; leaves (2, 0, 0),
    /// (0, 0, 0); budget 20; `certifiedImpossible` (216 settings, none solves). The start reads unripe:0,1::0,1.
    static func duo() throws(E) -> Level {
        try Level(id: "r03-g17-duo", size: [3, 3, 2], emitterCells: [[1, 1, 0], [0, 1, 1]], emitterDirections: [4, 3],
                  emitterHues: [8, 6], prismCells: [[1, 0, 0], [0, 2, 1], [2, 1, 1]], prismShifts: [10, 3, 2],
                  prismDirections: [1, 5, 4], fruitCells: [[2, 2, 0], [0, 1, 0]], fruitHues: [6, 11],
                  leafCells: [[2, 0, 0], [0, 0, 0]], budget: 20, certifiedImpossible: true)
    }

    /// The 16 leaves of r03-g17-cube, in stored order.
    static let cubeLeaves: [[Int]] = [
        [3, 3, 2], [0, 2, 3], [2, 3, 3], [2, 2, 0], [0, 3, 3], [2, 1, 3], [3, 2, 0], [3, 2, 1],
        [2, 0, 0], [1, 1, 3], [3, 0, 1], [2, 2, 3], [1, 1, 1], [2, 3, 1], [2, 2, 2], [2, 0, 2],
    ]

    /// r03-g17-cube (every maximum but the budget's at once): 4 × 4 × 4 = 64 cells; emitters (1, 1, 2) +z hue 4,
    /// (0, 3, 0) −y hue 7, (3, 1, 0) −y hue 6, (0, 0, 3) −y hue 0; prisms (1, 0, 3) 7/+y, (0, 1, 1) 11/−x,
    /// (3, 3, 0) 6/−z, (3, 2, 2) 2/+z, (0, 0, 2) 8/−z, (2, 0, 1) 10/−z, (0, 2, 2) 5/+x, (0, 2, 0) 7/−z
    /// (shift/direction), prisms 0, 3, 5 and 7 pinned; fruits (1, 3, 1) 8, (1, 2, 2) 1, (1, 2, 1) 2, (0, 2, 1) 8,
    /// (2, 3, 0) 6, (1, 0, 2) 5; 16 leaves (``cubeLeaves``); budget 60; `certifiedImpossible` (1,296 settings, none
    /// solves). The start reads unripe:0,1,2,3,4,5::0,1,2,3 physically.
    static func cube() throws(E) -> Level {
        let emitters: [[Int]] = [[1, 1, 2], [0, 3, 0], [3, 1, 0], [0, 0, 3]]
        let prisms: [[Int]] = [[1, 0, 3], [0, 1, 1], [3, 3, 0], [3, 2, 2], [0, 0, 2], [2, 0, 1], [0, 2, 2], [0, 2, 0]]
        let fruits: [[Int]] = [[1, 3, 1], [1, 2, 2], [1, 2, 1], [0, 2, 1], [2, 3, 0], [1, 0, 2]]
        return try Level(id: "r03-g17-cube", size: [4, 4, 4], emitterCells: emitters, emitterDirections: [2, 4, 4, 4],
                         emitterHues: [4, 7, 6, 0], prismCells: prisms, prismShifts: [7, 11, 6, 2, 8, 10, 5, 7],
                         prismDirections: [1, 3, 5, 2, 5, 5, 0, 5], pinned: [0, 3, 5, 7], fruitCells: fruits,
                         fruitHues: [8, 1, 2, 8, 6, 5], leafCells: cubeLeaves, budget: 60, certifiedImpossible: true)
    }

    /// r03-g17-line-long: r03-g17-line with budget 60 (the budget's maximum).
    static func lineLong() throws(E) -> Level {
        try Level(id: "r03-g17-line-long", size: [3, 1, 1], emitterCells: [[0, 0, 0]], emitterDirections: [0],
                  emitterHues: [0], prismCells: [[1, 0, 0]], prismShifts: [4], prismDirections: [1],
                  fruitCells: [[2, 0, 0]], fruitHues: [4], budget: 60)
    }

    /// The ten fixed levels, in pin order (the four named levels first).
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxTwin(), cxStop(), cxLoop(), line(), tall(), slab(), duo(), cube(), lineLong()]
    }

    /// The ids of ``fixtures()``, in order.
    static let ids: [String] = ["r03-g17-fx-small", "r03-g17-cx-twin", "r03-g17-cx-stop", "r03-g17-cx-loop",
                                "r03-g17-line", "r03-g17-tall", "r03-g17-slab", "r03-g17-duo", "r03-g17-cube",
                                "r03-g17-line-long"]

    /// The dial turns of `controls` and `directions` (equal lengths; every direction +1 or −1).
    static func turns(_ controls: [Int], _ directions: [Int]) -> [DialTurn] {
        var result: [DialTurn] = []
        for index in 0..<min(controls.count, directions.count) {
            if let turn = DialTurn(control: controls[index], direction: directions[index]) { result.append(turn) }
        }
        return result
    }

    // MARK: A deterministic generator

    /// A 64-bit linear congruential generator (Knuth's MMIX constants), for reproducible test sequences only.
    struct LCG {
        /// The current state.
        var state: UInt64

        /// A generator starting at `seed` (the tests use seed 1).
        init(seed: UInt64) {
            self.state = seed
        }

        /// The next value in 0 ..< `bound` (bound ≥ 1), from the high 32 bits of the next state.
        mutating func next(below bound: Int) -> Int {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((state >> 32) % UInt64(bound))
        }
    }

    // MARK: Independent evaluation

    /// The one-cell offsets of directions 0 … 5 as literal triples: +x, +y, +z, −x, −y, −z.
    static let plainOffsets: [[Int]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [-1, 0, 0], [0, -1, 0], [0, 0, -1]]

    /// The trace of one beam by plain loops: its cells entered, its hue after each prism, its final hue and its end
    /// ("f<i>", "out", "leaf", "emitter", "loop"; "undecided" only inside ``plainFlags(_:prefix:)``).
    struct PlainBeam: Equatable {
        var cells: [[Int]]
        var hues: [Int]
        var finalHue: Int
        var end: String
    }

    /// Whether `cell` lies in the box of `size`, by six plain comparisons.
    static func plainInside(_ cell: [Int], _ size: [Int]) -> Bool {
        cell[0] >= 0 && cell[0] < size[0] && cell[1] >= 0 && cell[1] < size[1] && cell[2] >= 0 && cell[2] < size[2]
    }

    /// The object in `cell` by a plain search of the lists: ("e", i), ("p", i), ("f", i), ("l", i), or nil.
    static func plainObject(_ level: Level, _ cell: [Int]) -> (kind: String, index: Int)? {
        for index in 0..<level.emitterCells.count where level.emitterCells[index] == cell { return ("e", index) }
        for index in 0..<level.prismCells.count where level.prismCells[index] == cell { return ("p", index) }
        for index in 0..<level.fruitCells.count where level.fruitCells[index] == cell { return ("f", index) }
        for index in 0..<level.leafCells.count where level.leafCells[index] == cell { return ("l", index) }
        return nil
    }

    /// The plain trace of emitter `emitter` with the prisms at `directions`; a prism whose `decided` entry is false
    /// stops the beam as "undecided" (nil `decided` follows every prism).
    static func plainWalk(_ level: Level, _ directions: [Int], emitter: Int, decided: [Bool]?) -> PlainBeam {
        var cell: [Int] = level.emitterCells[emitter]
        var direction: Int = level.emitterDirections[emitter]
        var hue: Int = level.emitterHues[emitter]
        var beam: PlainBeam = PlainBeam(cells: [], hues: [], finalHue: hue, end: "out")
        var seen: Set<[Int]> = []
        while true {
            let offset: [Int] = plainOffsets[direction]
            cell = [cell[0] + offset[0], cell[1] + offset[1], cell[2] + offset[2]]
            if !plainInside(cell, level.size) {
                beam.end = "out"
                break
            }
            beam.cells.append(cell)
            guard let object = plainObject(level, cell) else { continue }
            if object.kind == "l" {
                beam.end = "leaf"
                break
            }
            if object.kind == "e" {
                beam.end = "emitter"
                break
            }
            if object.kind == "f" {
                beam.end = "f\(object.index)"
                break
            }
            if let mask = decided, !mask[object.index] {
                beam.end = "undecided"
                break
            }
            hue = (hue + level.prismShifts[object.index]) % 12
            direction = directions[object.index]
            beam.hues.append(hue)
            let key: [Int] = [object.index, direction, hue]
            if seen.contains(key) {
                beam.end = "loop"
                break
            }
            seen.insert(key)
        }
        beam.finalHue = hue
        return beam
    }

    /// The plain trace of emitter `emitter`'s beam at `setting` (directions read from the setting as given).
    static func plainTrace(_ level: Level, _ setting: PhotonSetting, emitter: Int) -> PlainBeam {
        plainWalk(level, setting.directions, emitter: emitter, decided: nil)
    }

    /// The arriving hues of every fruit at `setting`, in emitter order, by plain traces.
    static func plainArrivals(_ level: Level, _ setting: PhotonSetting) -> [[Int]] {
        var result: [[Int]] = Array(repeating: [], count: level.fruitCells.count)
        for emitter in 0..<level.emitterCells.count {
            let beam: PlainBeam = plainTrace(level, setting, emitter: emitter)
            for fruit in 0..<level.fruitCells.count where beam.end == "f\(fruit)" {
                result[fruit].append(beam.finalHue)
            }
        }
        return result
    }

    /// The plain state letter of a fruit: "d" dark (no arrival), "r" ripe (all of the target hue), "b" bruised.
    static func plainState(_ target: Int, _ arrivals: [Int]) -> String {
        if arrivals.isEmpty { return "d" }
        for hue in arrivals where hue != target { return "b" }
        return "r"
    }

    /// The plain judgement text, ignoring the certified flag: "solved" or "unripe:" + dark + ":" + bruised + ":" +
    /// lost, each joined by ",".
    static func plainJudge(_ level: Level, _ setting: PhotonSetting) -> String {
        let arrivals: [[Int]] = plainArrivals(level, setting)
        var dark: [String] = []
        var bruised: [String] = []
        var lost: [String] = []
        for fruit in 0..<level.fruitCells.count {
            let state: String = plainState(level.fruitHues[fruit], arrivals[fruit])
            if state == "d" { dark.append(String(fruit)) }
            if state == "b" { bruised.append(String(fruit)) }
        }
        for emitter in 0..<level.emitterCells.count {
            let end: String = plainTrace(level, setting, emitter: emitter).end
            if !end.hasPrefix("f") { lost.append(String(emitter)) }
        }
        if dark.isEmpty && bruised.isEmpty && lost.isEmpty { return "solved" }
        let head: String = "unripe:" + dark.joined(separator: ",") + ":" + bruised.joined(separator: ",")
        return head + ":" + lost.joined(separator: ",")
    }

    /// The plain verdict text: "impossible" on a certified level, otherwise ``plainJudge(_:_:)``.
    static func plainVerdict(_ level: Level, _ setting: PhotonSetting) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, setting)
    }

    /// The prisms that are not pinned, ascending.
    static func plainTurnable(_ level: Level) -> [Int] {
        var result: [Int] = []
        for prism in 0..<level.prismCells.count where !level.pinned.contains(prism) { result.append(prism) }
        return result
    }

    /// The plain setting line: every direction joined by ",".
    static func plainLine(_ setting: PhotonSetting) -> String {
        var parts: [String] = []
        for direction in setting.directions { parts.append(String(direction)) }
        return parts.joined(separator: ",")
    }

    /// The plain turns at `setting` as (control, direction) pairs: per turnable prism k, (k, +1) then (k, −1).
    static func plainTurns(_ level: Level, _ setting: PhotonSetting) -> [(control: Int, direction: Int)] {
        var result: [(control: Int, direction: Int)] = []
        for prism in plainTurnable(level) {
            result.append((prism, 1))
            result.append((prism, -1))
        }
        return result
    }

    /// `setting` after the plain turn (`control`, `direction`): direction (d + direction + 6) % 6.
    static func plainTurned(_ setting: PhotonSetting, control: Int, direction: Int) -> PhotonSetting {
        var result: PhotonSetting = setting
        result.directions[control] = (setting.directions[control] + direction + 6) % 6
        return result
    }

    /// Every setting of the level: every direction 0 … 5 of each turnable prism, the first turnable prism slowest (an
    /// odometer); pinned prisms at their level values. 6^turnable entries.
    static func allSettings(_ level: Level) -> [PhotonSetting] {
        let prisms: [Int] = plainTurnable(level)
        var values: [Int] = Array(repeating: 0, count: prisms.count)
        var result: [PhotonSetting] = []
        while true {
            var setting: PhotonSetting = PhotonSetting(directions: level.prismDirections)
            for slot in 0..<prisms.count { setting.directions[prisms[slot]] = values[slot] }
            result.append(setting)
            var slot: Int = values.count - 1
            while slot >= 0 && values[slot] == 5 {
                values[slot] = 0
                slot -= 1
            }
            if slot < 0 { return result }
            values[slot] += 1
        }
    }

    /// The plain breadth-first walk from the start: every reachable setting in visit order (successors in
    /// ``plainTurns(_:_:)`` order), or nil when more than `limit` are reached.
    static func plainReachable(_ level: Level, limit: Int) -> [PhotonSetting]? {
        let start: PhotonSetting = PhotonSetting(directions: level.prismDirections)
        var seen: Set<PhotonSetting> = [start]
        var queue: [PhotonSetting] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: PhotonSetting = queue[head]
            head += 1
            for turn in plainTurns(level, current) {
                let next: PhotonSetting = plainTurned(current, control: turn.control, direction: turn.direction)
                if seen.contains(next) { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return queue
    }

    /// The three plain constraint flags (lost, wrong hue, dark) of the beams a search prefix decides: the prefix
    /// fixes one direction per turnable prism in order (a value outside 0 … 5 or a missing entry leaves the prism
    /// undecided); a beam stopping at an undecided prism is undecided; flag 2 only when every beam is decided.
    static func plainFlags(_ level: Level, prefix: [Int]) -> [Bool] {
        let prisms: [Int] = plainTurnable(level)
        var directions: [Int] = level.prismDirections
        var decided: [Bool] = Array(repeating: true, count: level.prismCells.count)
        for position in 0..<prisms.count {
            if position < prefix.count && prefix[position] >= 0 && prefix[position] <= 5 {
                directions[prisms[position]] = prefix[position]
            } else {
                decided[prisms[position]] = false
            }
        }
        var flags: [Bool] = [false, false, false]
        var reached: [Bool] = Array(repeating: false, count: level.fruitCells.count)
        var everyBeamDecided: Bool = true
        for emitter in 0..<level.emitterCells.count {
            let beam: PlainBeam = plainWalk(level, directions, emitter: emitter, decided: decided)
            if beam.end == "undecided" {
                everyBeamDecided = false
                continue
            }
            var arrived: Bool = false
            for fruit in 0..<level.fruitCells.count where beam.end == "f\(fruit)" {
                arrived = true
                reached[fruit] = true
                if beam.finalHue != level.fruitHues[fruit] { flags[1] = true }
            }
            if !arrived { flags[0] = true }
        }
        if everyBeamDecided && reached.contains(false) { flags[2] = true }
        return flags
    }

    /// The smallest constraint the decided beams of `prefix` violate, by plain loops: 0 a decided lost beam, 1 a
    /// decided beam arriving with another hue than its fruit's target, 2 a dark fruit once every beam is decided; nil
    /// when none fails.
    static func plainFirstViolation(_ level: Level, prefix: [Int]) -> Int? {
        let flags: [Bool] = plainFlags(level, prefix: prefix)
        for constraint in 0..<3 where flags[constraint] { return constraint }
        return nil
    }
}
